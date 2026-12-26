"""Exercise 0.5.5 installation and rollback using disposable game roots."""
import json
from pathlib import Path
import runpy
import tempfile
from zipfile import ZipFile

import build


def snapshot(root):
    return {p.relative_to(root).as_posix(): build.digest(p.read_bytes())
            for p in root.rglob("*") if p.is_file()}


def check():
    root = build.ROOT
    base = root / "dist" / ("RydeME-Partner-" + build.VERSION)
    app = runpy.run_path(str(base) + ".py")
    receipts, files = app["package"]()
    assert files == build.runtime_data() and len(files) == 91
    with ZipFile(str(base) + ".zip") as z:
        assert z.testzip() is None and len(z.namelist()) == len(files)
        assert {k:z.read("scripts/" + k) for k in files} == files
    stable = root / "releases/v0.5.4/RydeME-Partner-0.5.4.zip"
    assert build.digest(stable.read_bytes()) == "ac477031a7fcc4a7c9d0defb4a5dd3817cd41aaf1c6e9220c72d6e093614c2b3"
    with tempfile.TemporaryDirectory() as tmp, ZipFile(stable) as z:
        old = runpy.run_path(z.extract("RydeME-Partner-0.5.4.py", tmp))
        prior = old["package"]()[1]
        assert receipts[".rdyeme-0.5.4.json"] == {k:build.digest(v) for k,v in prior.items()}
        for scenario in ("fresh", "manual", "managed", "collision", "0.9.8", "0.9.10", "wrong build", "edited"):
            game = Path(tmp)/scenario
            scripts = game/"scripts"
            def put(name, data):
                p = scripts/name
                p.parent.mkdir(parents=True, exist_ok=True)
                p.write_bytes(data)
            for module in ("vise_helpers.luau", "game_ui.luau", "phone_comms.luau"):
                put("lib/"+module, b"runner owned")
            put(".data/rdyeme_partner.json", b'{"existing":true}')
            put(".data/rdyeme_drivers.json", b'{"preserve":true}')
            if scenario == "managed":
                old["apply"](game, "1")
            if scenario in ("manual", "edited"):
                for k in prior:
                    put(k, z.read("Manual Installation/scripts/"+k))
                if scenario == "edited":
                    put("lib/rydeme/core/config.luau", b"local edit")
            if scenario == "collision":
                put("lib/rydeme/pilot/context.luau", b"unmanaged")
            (game/"vise-bundle.json").write_text(json.dumps({
                "version":scenario if scenario.startswith("0.9.") else "1.0.0",
                "target_build":"other" if scenario == "wrong build" else "1.0.2.1",
            }))
            original = snapshot(game)
            if scenario in ("collision", "0.9.8", "0.9.10", "wrong build", "edited"):
                try:
                    app["apply"](game, "1")
                except ValueError as exc:
                    assert any(msg in str(exc) for msg in ("File conflict", "Missing or edited", "targets VISE", "Unrecognised")), exc
                else:
                    raise AssertionError(scenario)
                assert snapshot(game) == original
                continue
            app["apply"](game, "1")
            assert all((scripts/k).read_bytes()==v for k,v in files.items())
            current = snapshot(game)
            assert all(current[k]==v for k,v in original.items() if k.startswith("scripts/.data/") or k.startswith("scripts/lib/") and k.count("/")==2)
            assert build.VERSION in app["apply"](game, "2")
            assert snapshot(game)==current
            app["apply"](game, "3")
            restored = snapshot(game)
            assert original == restored, (scenario, original.keys() ^ restored.keys(),
                [k for k in original.keys() & restored.keys() if original[k]!=restored[k]])
    print("PASS installer, manual payload, 0.5.4 manual and managed upgrades, rollback, conflict and compatibility guards")


if __name__ == "__main__":
    check()
