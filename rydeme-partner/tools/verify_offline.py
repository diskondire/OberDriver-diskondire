"""Local packaging and installer regression. Run with python -I -S tools/verify_offline.py."""
import sys

def offline(event, args):
    if event.startswith(("socket.", "subprocess.", "os.spawn", "os.exec", "os.system", "os.startfile")):
        raise RuntimeError("Offline verification forbids network and child processes")

sys.addaudithook(offline)

import hashlib
import json
from pathlib import Path
import runpy
from zipfile import ZipFile
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[1]
DIST = ROOT / "dist"
BUILD = runpy.run_path(str(ROOT / "tools/build.py"))
VERSION = BUILD["VERSION"]
NEW = DIST / f"RydeME-Partner-{VERSION}.py"
OLD = DIST / "RdyeMePartner-0.3.4.10.py"

def fixture(folder):
    game = folder / "fixture"
    scripts = game / "scripts"
    for d in ("lib", "media", ".data"):
        (scripts / d).mkdir(parents=True)
    (game / "vise-bundle.json").write_text('{"version":"0.9.1","target_build":"1.0.2.1"}')
    (scripts / "lib/vise_helpers.luau").write_bytes(b"fixture helpers")
    (scripts / "lib/game_ui.luau").write_bytes(b"fixture helpers")
    (scripts / ".data/rdyeme_partner.json").write_bytes(b'{"pro_history_count":{"n":7}}')
    (scripts / "another_mod.luau").write_bytes(b"-- do not change")
    (game / "story.sav").write_bytes(b"dummy")
    return game

def snapshot(game):
    return {p.relative_to(game):p.read_bytes() for p in game.rglob("*") if p.is_file()}

def expect_block(game, action, error=ValueError):
    previous = snapshot(game)
    try:
        action()
    except error:
        assert snapshot(game) == previous
        return
    raise AssertionError("Operation should have been blocked")

def verify():
    if not sys.flags.isolated or not sys.flags.no_site or not __debug__:
        raise RuntimeError("Use python -I -S tools/verify_offline.py")
    BUILD["build"](NEW)
    app = runpy.run_path(str(NEW))
    apply = app["apply"]
    manifests, files = app["package"]()
    assert len(files) == 79
    assert all(BUILD["source_file"](k).read_bytes() == v for k,v in files.items())
    # Verify both pickup log variants without executing historical installers.
    key = "lib/rdyeme_spawn.luau"
    published = "7eb3e79df2f4e0d7760089987e4f8f5d92157373ae25ae0cf1fe9dc3d5a116ee"
    for version in (".rdyeme-0.4.0.json", ".rdyeme-0.4.0-dev.10.json"):
        if version not in manifests:
            continue
        expected = manifests[version]
        for digest in (published, "18f5e9a5e8cbc7de2328d1ba42369af56c305e5e357fefc8414dc903700f17d6"):
            candidate = {**expected, key: digest}
            assert app["checked_manifest"](version, {"files": candidate}, expected) == candidate
        try:
            app["checked_manifest"](version, {"files": {**expected, key: "0"*64}}, expected)
        except ValueError:
            pass
        else:
            raise AssertionError("Unexpected pickup file accepted")
    with TemporaryDirectory() as tmp:
        folder = Path(tmp)
        game = fixture(folder)
        scripts = game / "scripts"
        clean = snapshot(game)
        apply(game, "2")
        assert snapshot(game) == clean
        apply(game, "1")
        assert VERSION in apply(game, "2")
        expect_block(game, lambda: apply(game, "1"))
        assert all((scripts / k).read_bytes() == v for k,v in files.items())
        apply(game, "3")
        assert snapshot(game) == clean
        print("PASS fresh install, verify, duplicate refusal and uninstall")
        conflict = scripts / "ober_driver.luau"
        conflict.write_bytes(b"-- original")
        expect_block(game, lambda: apply(game, "1"))
        conflict.unlink()
        bundle = game / "vise-bundle.json"
        bundle.write_text('{"version":"0.9.0"}')
        expect_block(game, lambda: apply(game, "1"))
        bundle.write_bytes(clean[Path("vise-bundle.json")])
        print("PASS conflicting driver and incompatible manifest")
        bundle.write_text('{"version":"0.9.5","target_build":"1.0.2.1"}')
        apply(game,"1")
        assert VERSION in apply(game,"2")
        apply(game,"3")
        bundle.write_text('{"version":"0.9.5","target_build":"1.0.2.0"}')
        expect_block(game, lambda: apply(game,"1"))
        bundle.write_bytes(clean[Path("vise-bundle.json")])
        assert snapshot(game)==clean
        print("PASS VISE 0.9.5 install, rollback, wrong build blocked")
        if OLD.exists():
            runpy.run_path(str(OLD))["apply"](game, "1")
            previous = snapshot(game)
            config = scripts / "lib/rdyeme_config.luau"
            config.write_bytes(b"-- local edit")
            expect_block(game, lambda: apply(game, "1"))
            config.write_bytes(previous[config.relative_to(game)])
            assert "0.3.4.10" in apply(game, "2")
            assert snapshot(game) == previous
            for direction in ("1","3"):
                steps = app["plan"](game)[1]
                for i in (1, len(steps)//2, len(steps)):
                    namespace = apply.__globals__
                    replace = namespace["replace"]
                    calls = 0
                    def fail(*args):
                        nonlocal calls
                        calls += 1
                        if calls == i:
                            raise OSError("Injected fixture failure")
                        replace(*args)
                    namespace["replace"] = fail
                    try:
                        expect_block(game, lambda: apply(game, direction), OSError)
                    finally:
                        namespace["replace"] = replace
                apply(game, direction)
                for name,value in clean.items():
                    assert (game / name).read_bytes() == value
            assert snapshot(game) == previous
            print("PASS 0.3.4.10 upgrade, local edit refusal, six interruptions and exact rollback")
        else:
            print("SKIP previous version fixture absent")
    with TemporaryDirectory() as tmp:
        game = fixture(Path(tmp))
        for version in ("dev.8","dev.9","dev.10"):
            prior = DIST / f"RydeME-Partner-0.4.0-{version}.py"
            if not prior.exists():
                continue
            previous_installer = runpy.run_path(str(prior))
            previous_installer["apply"](game,"1")
            previous = snapshot(game)
            apply(game,"1")
            apply(game,"3")
            assert snapshot(game)==previous
            previous_installer["apply"](game,"3")
            print("PASS",version,"upgrade and exact rollback")
        apply(game,"1")
        sync = app["sync_settings"]
        ini = app["config_path"](game/"scripts","RydeME.ini")
        data = game / "scripts/.data/rdyeme_partner.json"
        original = data.read_bytes()
        sync(game)
        assert original==data.read_bytes()
        ini.write_bytes(ini.read_bytes().replace(b"baseFare = 24",b"baseFare = 9",1))
        sync(game)
        profile = json.loads(data.read_bytes())
        assert profile["pro_settings_v1"]["baseFare"]==9 and profile["pro_history_count"]=={"n":7}
        profile["pro_settings_v1"].update(baseFare=12,group=False)
        data.write_text(json.dumps(profile))
        sync(game)
        assert ini.read_bytes().count(b"baseFare = 12")==1
        profile["pro_settings_v1"]["baseFare"]=15
        data.write_text(json.dumps(profile))
        base = ini.read_bytes()
        for n in [b"999",b"x",b"14"]:
            ini.write_bytes(base.replace(b"baseFare = 12",b"baseFare = "+n,1))
            expect_block(game,lambda:sync(game))
        print("PASS two-way INI, conflict and invalid settings refusal")
    diagnostic = DIST / "RydeME-Pickup-Diagnostic-5685151.zip"
    if diagnostic.exists():
        with TemporaryDirectory() as tmp:
            game = fixture(Path(tmp))
            scripts = game / "scripts"
            with ZipFile(diagnostic) as archive:
                for name in manifests[".rdyeme-0.3.4.11-pickup-5685151.json"]:
                    (scripts/name).write_bytes(archive.read("scripts/"+name))
            initial = snapshot(game)
            assert "5685151" in apply(game,"2") and snapshot(game)==initial
            apply(game,"1")
            assert VERSION in apply(game,"2")
            assert not (scripts/"lib/rdyeme_diagnostics.luau").exists()
            apply(game,"3")
            assert snapshot(game)==initial
            print("PASS pickup diagnostic 5685151 upgrade and exact rollback")

    # Model the receipt-free copies in use without touching a game installation.
    for version in ("0.3.4.11", "0.3.4.7", "0.3.4.8"):
        with TemporaryDirectory() as tmp:
            game = fixture(Path(tmp))
            scripts = game / "scripts"
            if version=="0.3.4.11":
                archive=ROOT/"releases/v0.3.4.11-r3/RydeME-Partner-0.3.4.11-R3.zip"
                assert hashlib.sha256(archive.read_bytes()).hexdigest()=="4b6d5b8fb27691cd8e6882a4e443eb45197e7c21fc0015c43ffbd12368a4952d"
                with ZipFile(archive) as z:
                    previous={k[8:]:z.read(k) for k in z.namelist() if k.startswith("scripts/") and not k.endswith("/")}
                assert len(previous)==70
                (scripts/".data/rdyeme_partner.json").write_text(json.dumps({
                    "pro_disabled":{"Economy":True,"Comfort":False,"Saver":True},
                    "rdyeme_profiles_v1":{"name2":"Weekend","created":True},
                    "pro_history_count":{"n":1},
                    "pro_trip_1":{"id":1,"service":"Comfort","rate":1.6,"total":34,"stars":5,"status":"Completed"}
                }))
                (scripts/"RydeME.ini").write_bytes(b"[General]\nHumour=false\n")
            elif version=="0.3.4.7":
                archive=ROOT/"releases/v0.3.4.7/RdyeMePartner-0.3.4.7.zip"
                with ZipFile(archive) as z:
                    previous={k[8:]:z.read(k) for k in z.namelist() if k.startswith("scripts/") and not k.endswith("/")}
            else:
                installer=DIST / f"RdyeMePartner-{version}.py"
                manual = DIST / f"RdyeMePartner-{version}-Full.zip"
                if installer.exists():
                    previous = runpy.run_path(str(installer))["package"]()[1]
                elif manual.exists():
                    with ZipFile(manual) as archive:
                        previous = {k:archive.read("scripts/"+k) for k in manifests[f".rdyeme-{version}.json"]}
                else:
                    print("SKIP optional manual",version,"fixture absent")
                    continue
            assert {k:hashlib.sha256(v).hexdigest() for k,v in previous.items()}==manifests[f".rdyeme-{version}.json"]
            for name, raw in previous.items():
                (scripts / name).write_bytes(raw)
            initial = snapshot(game)
            assert version in apply(game, "2") and snapshot(game) == initial
            expect_block(game, lambda: apply(game, "3"))
            for name in ("rdyeme_partner.luau", "lib/rdyeme_config.luau"):
                for override in (None, b"-- user edit"):
                    path = scripts / name
                    if override is None:
                        path.unlink()
                    else:
                        path.write_bytes(override)
                    expect_block(game, lambda: apply(game, "1"))
                    path.write_bytes(previous[name])
            for art in ("rdyeme_mark.png","rdyeme_menu.png"):
                conflict = scripts / next(k for k in files if Path(k).name==art)
                conflict.parent.mkdir(parents=True,exist_ok=True)
                conflict.write_bytes(b"-- keep my file")
                expect_block(game, lambda: apply(game, "1"))
                conflict.unlink()
            injected = 0
            for action in ("1", "3"):
                steps = app["plan"](game)[1]
                namespace = apply.__globals__
                replace = namespace["replace"]
                for step in range(1, len(steps)+1):
                    count = 0
                    def interrupt(*args):
                        nonlocal count
                        count += 1
                        if count == step:
                            raise OSError("Interrupted manual transition")
                        replace(*args)
                    namespace["replace"] = interrupt
                    try:
                        expect_block(game, lambda: apply(game, action), OSError)
                    finally:
                        namespace["replace"] = replace
                    injected += 1
                apply(game, action)
                if action == "1":
                    assert all((scripts / k).read_bytes() == v for k,v in files.items())
                    for k,v in initial.items():
                        if k.as_posix().startswith("scripts/.data/") or k.suffix in (".sav",".ini"):
                            installed = scripts/"rydeme/config/RydeME.ini" if k.as_posix()=="scripts/RydeME.ini" else game/k
                            assert installed.read_bytes()==v
                    assert VERSION in apply(game, "2")
                    receipt = scripts / app["NEW"]
                    raw = receipt.read_bytes()
                    record = json.loads(raw)
                    assert record["manual"] and not record["receipt"]
                    record["backup"]["rdyeme_partner.luau"] = "AA=="
                    receipt.write_text(json.dumps(record))
                    expect_block(game, lambda: apply(game, "3"))
                    receipt.write_bytes(raw)
            assert snapshot(game) == initial
            assert version in apply(game, "2")
            print("PASS manual",version,"update, conflicts, backup corruption,",injected,"interruptions and exact rollback")


if __name__ == "__main__":
    verify()
