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
from tempfile import TemporaryDirectory
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
DIST = ROOT / "dist"
NEW = DIST / "RdyeMePartner-0.3.4.7.py"
OLD = DIST / "RdyeMePartner-0.3.4.6.py"

def fixture(folder):
    game = folder / "fixture"
    scripts = game / "scripts"
    for d in ("lib", "media", ".data"):
        (scripts / d).mkdir(parents=True)
    (game / "vise-bundle.json").write_text('{"version":"0.9.1","target_build":"1.0.2.1"}')
    (scripts / "lib/vise_helpers.luau").write_bytes(b"fixture helpers")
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
    runpy.run_path(str(ROOT / "tools/build.py"))["build"](NEW)
    app = runpy.run_path(str(NEW))
    apply = app["apply"]
    manifests, files = app["package"]()
    assert len(files) == 69
    assert all((ROOT / "scripts" / k).read_bytes() == v for k,v in files.items())
    with TemporaryDirectory() as tmp:
        folder = Path(tmp)
        game = fixture(folder)
        scripts = game / "scripts"
        clean = snapshot(game)
        apply(game, "2")
        assert snapshot(game) == clean
        apply(game, "1")
        assert "0.3.4.7" in apply(game, "2")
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
        if OLD.exists():
            runpy.run_path(str(OLD))["apply"](game, "1")
            previous = snapshot(game)
            config = scripts / "lib/rdyeme_config.luau"
            config.write_bytes(b"-- local edit")
            expect_block(game, lambda: apply(game, "1"))
            config.write_bytes(previous[config.relative_to(game)])
            assert "0.3.4.6" in apply(game, "2")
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
            print("PASS 0.3.4.6 upgrade, local edit refusal, six interruptions and exact rollback")
        else:
            print("SKIP previous version fixture absent")
        # Packaging feasibility only. Never distribute this temporary archive.
        archive = folder / "dry-run.zip"
        with ZipFile(archive,"w") as z:
            for name,raw in files.items():
                z.writestr("scripts/"+name,raw)
            z.write(ROOT/"LICENSE","LICENSE")
            z.write(ROOT/"README.md","README.md")
        with ZipFile(archive) as z:
            assert z.testzip() is None
            for name,raw in files.items():
                assert z.read("scripts/"+name)==raw
            assert not any(n.endswith((".py",".log",".sav")) or ".data/" in n for n in z.namelist())
        print("PASS ZIP dry run, runtime payload, credits and exclusions")

if __name__ == "__main__":
    verify()
