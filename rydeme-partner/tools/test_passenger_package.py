"""Run against an extracted, official VISE runner. Use disposable copies only."""
import hashlib
import json
from pathlib import Path
import runpy
import shutil
import subprocess
import sys
import tempfile
from zipfile import ZipFile

import build


def snapshot(root):
    return {p.relative_to(root): build.digest(p.read_bytes()) for p in root.rglob("*") if p.is_file()}


def verify(runner, prior=None):
    assert json.loads((runner/"vise-bundle.json").read_bytes())["version"] == "0.9.8"
    base = build.ROOT / "dist" / ("RydeME-Partner-" + build.VERSION)
    installer = Path(str(base)+".py")
    candidate = runpy.run_path(str(installer))
    managed = candidate["package"]()[1]
    assert managed == build.runtime_data()
    with ZipFile(str(base)+".zip") as z:
        assert z.testzip() is None
        assert len(set(n.casefold() for n in z.namelist())) == len(z.namelist()) == len(managed) + 47
        assert all(n.startswith("scripts/") and ".." not in n and "\\" not in n for n in z.namelist())
        files = {n[8:]: z.read(n) for n in z.namelist()}
    shared = {p.relative_to(runner/"scripts").as_posix(): p.read_bytes()
              for p in (runner/"scripts/lib").rglob("*") if p.is_file()}
    assert len(shared) == 45 and managed.items() <= files.items() and shared.items() <= files.items()
    assert files["licenses/VISE.txt"] == (runner/"licenses/VISE.txt").read_bytes()
    assert set(files) == set(shared) | set(managed) | {"licenses/VISE.txt", "licenses/RydeME-Partner.txt"}
    stable = build.ROOT/"releases/v0.5.2/RydeME-Partner-0.5.2.zip"
    assert hashlib.sha256(stable.read_bytes()).hexdigest() == "32fa508e79c05910ead8af841246be2774762faf276864c2155181f09cb30316"

    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        with ZipFile(stable) as z:
            old = runpy.run_path(z.extract("RydeME-Partner-0.5.2.py", root))
        version = "0.5.2"
        if prior:
            assert build.digest(prior.read_bytes())=="afe2f209a3147057a6fb5be512ee1df182bb1923329d4e2668fc4e558e7ac901"
            old=runpy.run_path(str(prior))
            version="0.5.3-dev.1"
        old_files = old["package"]()[1]
        assert {k:build.digest(v) for k,v in old_files.items()} == candidate["package"]()[0][f".rdyeme-{version}.json"]

        def menu(action, expected):
            result = subprocess.run([sys.executable, "-I", str(installer)], cwd=root,
                                    input=f"f\n{game}\n{action}\n\n", capture_output=True, text=True, check=True)
            assert expected in result.stdout and "Stopped." not in result.stdout, result.stdout[-450:]

        for scenario in ("fresh", "manual", "upgrade", "manual-upgrade"):
            game = root / ("Runner " + scenario)
            shutil.copytree(runner,game)
            scripts = game/"scripts"
            if scenario.endswith("upgrade"):
                if scenario == "upgrade":
                    # Stage stable with its supported manifest before changing runners.
                    manifest = game/"vise-bundle.json"
                    original = manifest.read_bytes()
                    if not prior: manifest.write_text('{"version":"0.9.7","target_build":"1.0.2.1"}')
                    old["apply"](game,"1")
                    manifest.write_bytes(original)
                else:
                    for name,data in old_files.items():
                        dest = scripts/name
                        dest.parent.mkdir(parents=True,exist_ok=True)
                        dest.write_bytes(data)
                for name in ("rdyeme_partner","rdyeme_drivers","rdyeme_sync"):
                    (scripts/".data").mkdir(exist_ok=True)
                    (scripts/".data"/(name+".json")).write_bytes(b'{"unknown":7,"pro_history_count":{"n":8}}')
                cfg = scripts/"rydeme/config"
                cfg.mkdir(parents=True,exist_ok=True)
                (cfg/"RydeME.ini").write_bytes(b"; Driver settings\n")
                (cfg/"messages.json").write_bytes(b'{"group":["Welcome"]}')
                (game/"story.sav").write_bytes(b"fixture")
                assert version in candidate["apply"](game,"2")
            before = snapshot(game)
            if scenario == "manual":
                for name,data in files.items():
                    dest = scripts/name
                    if dest.exists():
                        assert dest.read_bytes() == data
                        continue
                    dest.parent.mkdir(parents=True,exist_ok=True)
                    dest.write_bytes(data)
            else:
                menu(1,"Installed and verified")
            installed = snapshot(game)
            menu(2,"Verified RydeME Partner "+build.VERSION)
            assert snapshot(game) == installed
            for name,data in managed.items():
                assert (scripts/name).read_bytes()==data
            for path,digest in before.items():
                if path.as_posix().removeprefix("scripts/") not in old_files and not path.name.startswith(".rdyeme-"):
                    assert installed[path]==digest
            if scenario == "manual":
                for name in files:
                    dest=scripts/name
                    if dest.relative_to(game) not in before:
                        dest.unlink()
            else:
                menu(3, "Uninstalled" if scenario=="fresh" else "Restored")
            assert snapshot(game)==before
            if scenario.endswith("upgrade"):
                assert version in old["apply"](game,"2")
            print(scenario, "verified, byte-exact rollback")


if __name__ == "__main__":
    verify(Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve() if len(sys.argv)>2 else None)
