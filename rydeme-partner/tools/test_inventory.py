"""Compare the reviewed package paths to source without generating an installer."""
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import build


def receipt(version):
    return json.loads((build.ROOT/"tools/baselines"/(version+".json")).read_bytes())


class Inventory(unittest.TestCase):
    def test_historical_migration(self):
        old, moved = receipt("0.5.2-dev.7"), receipt("0.5.2-dev.8")
        build.check_relocation(old, moved)
        self.assertEqual(sum(k.startswith("lib/rydeme/") for k in moved), 65)
        for name, digest in old.items():
            if not name.endswith(".luau"):
                self.assertEqual(moved[name], digest)

    def test_current_files(self):
        files = build.runtime_data()
        previous = receipt("0.5.4")
        self.assertEqual(set(files), set(previous) | {
            "lib/rydeme/career/allowance.luau",
            "lib/rydeme/vans/actors.luau",
            "lib/rydeme/vans/control.luau",
            "lib/rydeme/vans/fixtures.luau",
            "lib/rydeme/vans/plan.luau",
            "lib/rydeme/vans/trial.luau",
            "lib/rydeme/vans/vehicle.luau",
            "lib/rydeme/passengers/pilot.luau",
            "lib/rydeme/passengers/wardrobe.luau",
            "rydeme/media/rdyeme_labels.png",
            "licenses/rdyeme_Catalogue-LICENSE.txt",
            *("lib/rydeme/pilot/"+key+".luau" for key in
              ("context","selector","phase3_01","phase4_02","phase_one_69","phase_two","phase_five")),
        })
        self.assertEqual(sum(k.startswith("lib/rydeme/") for k in files), 81)
        # dev.11 adds four vector icons to unused cells in the existing sheet.
        previous["rydeme/media/icons/rdyeme_menu.png"] = "8828dc0675727418af82730ccef2ce8056c27eff5c317449d3a281ce123ef77e"
        for name, digest in previous.items():
            if not name.endswith(".luau"):
                self.assertEqual(build.digest(files[name]), digest, name)

    def test_reject_drift(self):
        # Empty stand-ins suffice. Inventory failures must precede payload reads.
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            manifest = root/"tools/runtime-files.txt"
            manifest.parent.mkdir()
            names = (build.ROOT/"tools/runtime-files.txt").read_text().splitlines()
            for name in names + ["rydeme/config/messages.json"]:
                path = root/build.source_file(name).relative_to(build.ROOT)
                path.parent.mkdir(parents=True, exist_ok=True)
                path.touch()
            with patch.object(build, "ROOT", root):
                for bad in [names[:-1], names[:-1] + [names[0].upper()],
                            names[:-1] + ["lib/rydeme/pilot/unreviewed.luau"]]:
                    manifest.write_text("\n".join(bad))
                    with self.assertRaisesRegex(ValueError, "inventory|package path"):
                        build.runtime_data()
                manifest.write_text("\n".join(names))
                build.source_file("rydeme/media/rdyeme_labels.png").unlink()
                with self.assertRaisesRegex(ValueError, "rdyeme_labels"):
                    build.runtime_data()
                build.source_file("rydeme/media/rdyeme_labels.png").touch()
                build.source_file("unreviewed.luau").touch()
                with self.assertRaisesRegex(ValueError, "unreviewed"):
                    build.runtime_data()


if __name__ == "__main__":
    unittest.main()
