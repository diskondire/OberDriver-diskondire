"""Offline end-to-end update checks. All deployments use temporary directories."""
import base64
import json
from pathlib import Path
import tempfile
from types import ModuleType
import unittest
import build
import subprocess


class Update(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        def snapshot(commit,version):
            ref = commit+":pro/scripts/"
            paths = json.loads((build.ROOT/f"tools/baselines/{version}.json").read_bytes())
            return {n:subprocess.check_output(["git","-C",str(build.ROOT.parent),"show",ref+n]) for n in paths}
        cls.old = snapshot("f6cebcecb847008792dc545e4385bcd391eceafb","0.1.5.2")
        cls.base = snapshot("20a3920cfcbfe31b4a43ebf1aa8e9ced6c92413a","0.2.0")
        cls.files = {n:build.digest(data) for n,data in cls.old.items()}
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp)/"installer.py"
            build.build(path)
            cls.tool = ModuleType("installer")
            exec(compile(path.read_bytes(), str(path), "exec"),cls.tool.__dict__)

    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.s = self.root/"scripts"
        for name,data in self.old.items():
            p = self.s/name
            p.parent.mkdir(exist_ok=True,parents=True)
            p.write_bytes(data)
        (self.s/self.tool.OLD).write_bytes(json.dumps({"files":self.files,"original":"parked","priority_receipt":"retain"}).encode())
        (self.s/"ober_driver.luau.pro-off").write_bytes(b"upstream")
        (self.s/"lib/ober_app.luau").write_bytes(b"not managed")
        (self.s/"lib/vise_helpers.luau").write_bytes(b"stub")
        (self.s/"lib/game_ui.luau").write_bytes(b"stub")
        (self.root/"save.sav").write_bytes(b"untouched")
        self.a,self.b = self.s/self.tool.OLD_DATA,self.s/self.tool.NEW_DATA

    def snapshot(self):
        return {p:p.read_bytes() for p in self.root.rglob("*") if p.is_file()}

    def act(self,key):
        return self.tool.apply(self.root,key)

    def blocked(self,key):
        before = self.snapshot()
        with self.assertRaises(ValueError):
            self.act(key)
        self.assertEqual(before,self.snapshot())

    def test_wrong_bundle(self):
        (self.root/"vise-bundle.json").write_text('{"version":"0.9.0","target_build":"1.0.2.1"}')
        self.blocked("1")

    def test_full_cycle(self):
        initial = self.snapshot()
        self.act("2")
        self.assertEqual(initial,self.snapshot())
        self.blocked("3")
        self.act("1")
        self.assertFalse((self.s/"ober_driver_pro.luau").exists())
        manifest = json.loads((self.s/self.tool.NEW).read_bytes())
        for path in manifest["files"]:
            self.assertEqual((self.s/path).read_bytes(),build.source_file(path).read_bytes())
        self.blocked("1")
        self.act("2")
        self.act("3")
        self.assertEqual(initial,self.snapshot())

    def test_history(self):
        self.a.parent.mkdir()
        self.a.write_bytes(b'{"pro_settings_v1":{"speed":false},"pro_history_count":{"n":4}}')
        before = self.a.read_bytes()
        self.act("1")
        self.assertFalse(self.a.exists())
        self.assertEqual(self.b.read_bytes(),before)
        updated=b'{"pro_history_count":{"n":5}}'
        self.b.write_bytes(updated)
        self.act("3")
        self.assertEqual(self.a.read_bytes(),updated)
        self.assertFalse(self.b.exists())

    def test_new_profile(self):
        self.act("1")
        self.b.parent.mkdir()
        self.b.write_bytes(b'{"pro_history_count":{"n":1}}')
        self.act("3")
        self.assertTrue(self.a.exists())

    def test_conflicts(self):
        for name in ["ober_driver.luau","rdyeme_partner.luau","lib/rdyeme_ride.luau","lib/rydeme/rides/ride.luau",self.tool.NEW,self.tool.NEW_DATA,self.tool.OLD_DATA]:
            p = self.s/name
            p.parent.mkdir(parents=True,exist_ok=True)
            p.write_bytes(b"conflict")
            self.blocked("1")
            p.unlink()
        (self.s/"lib/pro_ober_pay.luau").write_bytes(b"local edit")
        self.blocked("1")

    def test_tamper(self):
        self.act("1")
        p = self.s/self.tool.NEW
        original=p.read_bytes()
        data=json.loads(original)
        data["receipt"]=base64.b64encode(b'{}').decode()
        p.write_text(json.dumps(data))
        self.blocked("3")
        p.write_bytes(original)
        (self.s/"rdyeme_partner.luau").write_bytes(b"local edit")
        self.blocked("3")

    def test_interrupted_upgrade_and_revert(self):
        self.a.parent.mkdir()
        self.a.write_bytes(b'{"n":42}')
        original = self.tool.replace
        for direction in ("1","3"):
            for position in (2,67,69,100,134):
                before = self.snapshot()
                calls=0
                def inject(*args):
                    nonlocal calls
                    calls+=1
                    if calls==position:
                        raise OSError("simulated write failure")
                    original(*args)
                self.tool.replace=inject
                with self.assertRaises(OSError):
                    self.act(direction)
                self.tool.replace=original
                self.assertEqual(before,self.snapshot())
            self.act(direction)

    def clear_fixture(self):
        for name in [*self.old,self.tool.OLD]:
            (self.s/name).unlink()

    def test_fresh(self):
        self.clear_fixture()
        initial=self.snapshot()
        self.act("1")
        self.act("2")
        self.act("3")
        self.assertEqual(initial,self.snapshot())

    def test_overlapping_install(self):
        self.clear_fixture()
        for name,data in self.base.items():
            (self.s/name).write_bytes(data)
        hashes={n:build.digest(d) for n,d in self.base.items()}
        (self.s/".rdyeme-0.2.0.json").write_bytes(json.dumps({"files":hashes}).encode())
        self.b.parent.mkdir()
        self.b.write_bytes(b'{"pro_history_count":{"n":14}}')
        initial=self.snapshot()
        self.act("1")
        self.act("2")
        self.act("3")
        self.assertEqual(initial,self.snapshot())

    def test_reparse_guard(self):
        from unittest.mock import patch
        import stat
        from types import SimpleNamespace
        info=SimpleNamespace(st_mode=stat.S_IFDIR,st_file_attributes=stat.FILE_ATTRIBUTE_REPARSE_POINT)
        with patch.object(Path,"lstat",return_value=info):
            with self.assertRaises(ValueError):
                self.tool.inspect(self.s)

    def test_link_refusal(self):
        try:
            (self.s/".data").symlink_to(self.root,target_is_directory=True)
        except OSError:
            self.skipTest("Links unavailable")
        self.blocked("1")


if __name__ == "__main__":
    unittest.main(verbosity=2)
