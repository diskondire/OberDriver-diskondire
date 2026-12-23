"""Only generated disposable inputs. No network or game access."""
import io
import json
from pathlib import Path
import runpy
import shutil
import tempfile
import unittest
from urllib.error import HTTPError

import build
from check_updates import check
import migrate_fixture as m
from sync import Sync, messages, SOURCE, MESSAGE_FIELDS


def files(folder):
    return {p.name:p.read_bytes() for p in folder.iterdir()}


class Foundation(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with tempfile.TemporaryDirectory() as tmp:
            installer=Path(tmp)/"fixture.py"
            build.build(installer)
            cls.api=runpy.run_path(str(installer))

    def setUp(self):
        folder=tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        root=Path(folder.name)
        self.src=root/"input"
        self.src.mkdir()
        self.out=root/"result"
        self.story=dict(m.empty(),rides=3,money=122,stars=12,reviews=3)
        self.jason=dict(m.empty(),rides=1,money=50,stars=5,reviews=1)
        self.store={"pro_history_count":{"n":1},"pro_trip_1":{"id":1,"status":"Completed","total":60},
                    "p2_0_pro_history_count":{"n":1},"p2_0_pro_trip_1":{"id":1,"status":"Completed","total":50},
                    "pro_settings_v1":{"length":"Long","group":False,"baseFare":42},
                    "rdyeme_second_preferences":{"shared":False},"rdyeme_safety_v1":{"left":37},
                    "pro_disabled":{"Comfort":True},"rdyeme_second_services":{"Moto":True},
                    "ober_session":5,m.SLOTS:{"created":True,"stats":m.stats(self.jason)}}
        self.snapshot=dict(version=1,Lucia=m.stats(self.story),Jason=m.stats(self.jason))
        self.write("story.json",self.story)
        self.write(m.STORE,self.store)
        self.write(m.SNAP,dict(drivers=self.snapshot))
        (self.src/"RydeME.ini").write_bytes(b"; keep")
        (self.src/"story.sav").write_bytes(b"disposable")

    def write(self,key,value):
        (self.src/key).write_bytes(m.encode(value))

    def test_backup_copy_repeat(self):
        before=files(self.src)
        output=m.migrate(self.src,self.out)
        self.assertEqual(before,files(self.src))
        self.assertEqual(before,files(self.out/"backup"))
        data=m.decode(output.read_bytes())
        self.assertEqual(m.decode(data[m.SLOTS]["lucia"]),self.story)
        for key,value in self.store.items():
            if key!=m.SLOTS:
                self.assertEqual(data[key],value)
        self.assertEqual(data[m.SLOTS]["stats"],m.stats(self.jason))
        target=self.out.parent/"copy"
        target.mkdir()
        shutil.copy(output,target/m.STORE)
        self.write("story.json",m.empty())
        self.assertEqual(m.migrate(self.src,target).read_bytes(),output.read_bytes())
        output.unlink()
        with self.assertRaises(ValueError):
            m.migrate(self.src,self.out)
        shutil.copytree(self.out/"backup",self.out/"restored")
        self.assertEqual(before,files(self.out/"restored"))

    def test_fresh_and_lucia(self):
        (self.src/m.STORE).unlink()
        (self.src/m.SNAP).unlink()
        for i,story in enumerate([None,self.story]):
            self.write("story.json",story)
            result=m.decode(m.migrate(self.src,self.out.with_name(str(i))).read_bytes())
            self.assertEqual(m.decode(result[m.SLOTS]["lucia"]),story or m.empty())
            self.assertNotIn("stats",result[m.SLOTS])

    def test_refusals(self):
        for name,bad in [
            (m.STORE,None),("story.json",None),("story.json",b"{"),("story.json",m.encode(m.empty())),
            ("story.json",m.encode(dict(self.story,stars=19))),
            (m.SNAP,b"{}"),(m.STORE,b'{"x":1,"x":2}'),(m.STORE,b""),
            (m.STORE,m.encode(dict(self.store,pro_history_count={"n":2}))),
            (m.STORE,m.encode(dict(self.store,pro_trip_1={"id":1,"status":"Completed","total":123}))),
            (m.STORE,m.encode(dict(self.store,rdyeme_safety_v1="bad"))),
            (m.STORE,m.encode(dict(self.store,**{str(i):i for i in range(256)}))),
            (m.SNAP,m.encode({"drivers":dict(self.snapshot,Jason=m.stats(m.empty()))}))]:
            with self.subTest(name=name):
                path=self.src/name
                original=path.read_bytes()
                if bad is None:
                    path.unlink()
                else:
                    path.write_bytes(bad)
                before=files(self.src)
                with self.assertRaises(ValueError):
                    m.migrate(self.src,self.out)
                self.assertEqual(files(self.src),before)
                self.assertFalse(self.out.exists())
                path.write_bytes(original)

    def test_interruption(self):
        before=files(self.src)
        def interrupt(stage,out):
            raise OSError("Interrupted before publication")
        with self.assertRaises(OSError):
            m.migrate(self.src,self.out,interrupt)
        self.assertFalse(self.out.exists())
        self.assertEqual(before,files(self.src))
        m.migrate(self.src,self.out)

    def test_installer_sync(self):
        scripts=self.src/"scripts"
        for name in ("lib","media",".data"):
            (scripts/name).mkdir(parents=True)
        for module in ("vise_helpers","game_ui"):
            (scripts/f"lib/{module}.luau").write_text("-- fixture")
        self.api["apply"](self.src,"1")
        path=scripts/".data"/m.STORE
        ini=scripts/"RydeME.ini"
        path.write_bytes(m.encode(self.store))
        ini.write_text("[Settings]\nbaseFare=44\n[LastSync]\nbaseFare=42\n")
        sync=self.api["sync_settings"]
        sync(self.src)
        self.assertEqual(m.decode(path.read_bytes())["pro_settings_v1"]["baseFare"],44)
        self.assertIn("[Pricing]",ini.read_text())
        baseline = scripts/self.api["BASELINE"]
        self.assertNotIn("[LastSync]", ini.read_text())
        self.assertEqual(len(self.api["parse_ini"](ini.read_bytes(),True,baseline.read_bytes())),27)
        with self.assertRaises(ValueError):
            self.api["parse_ini"](ini.read_bytes(),True)
        watch=Sync(scripts,self.api)
        watch.poll(lambda _:None)
        self.assertEqual(watch.cache["RydeME.ini"]["baseFare"],dict(old=44,value=44))
        (scripts/"rydeme/config").mkdir(parents=True,exist_ok=True)
        ini=ini.rename(scripts/"rydeme/config/RydeME.ini")
        self.assertEqual(self.api["config_path"](scripts,"RydeME.ini"),ini)
        ini.write_bytes(ini.read_bytes().replace(b"baseFare = 44",b"baseFare = 45"))
        prev=(ini.read_bytes(),baseline.read_bytes(),path.read_bytes())
        scope=sync.__globals__
        replace=scope["replace"]
        def interrupted(target,before,after):
            if target==ini:
                raise OSError("forced failure")
            replace(target,before,after)
        # Force normalization so the INI itself also needs a write.
        ini.write_bytes(prev[0]+b"\n")
        scope["replace"]=interrupted
        try:
            with self.assertRaises(OSError):
                sync(self.src)
        finally:
            scope["replace"]=replace
        self.assertEqual((ini.read_bytes(),baseline.read_bytes(),path.read_bytes()),(prev[0]+b"\n",*prev[1:]))
        sync(self.src)
        self.assertEqual(m.decode(path.read_bytes())["pro_settings_v1"]["baseFare"],45)
        original=ini.read_bytes()
        path.write_bytes(b'{"money":2,"money":1}')
        with self.assertRaises(ValueError):
            sync(self.src)
        self.assertEqual(ini.read_bytes(),original)
        self.assertEqual(path.read_bytes(),b'{"money":2,"money":1}')

    def test_config_upgrade(self):
        scripts=self.src/"scripts"
        for name in ("lib","media",".data","RydeME","config"):
            (scripts/name).mkdir(parents=True)
        for module in ("vise_helpers","game_ui"):
            (scripts/f"lib/{module}.luau").write_text("-- fixture")
        old=scripts/"RydeME/messages.json"
        new=scripts/"rydeme/config/messages.json"
        new.parent.mkdir(parents=True,exist_ok=True)
        old.write_bytes(b'{"door":["Hello"]}')
        new.write_bytes(b'{"door":["Different"]}')
        apply=self.api["apply"]
        with self.assertRaises(ValueError):
            apply(self.src,"1")
        self.assertEqual(old.read_bytes(),b'{"door":["Hello"]}')
        self.assertEqual(new.read_bytes(),b'{"door":["Different"]}')
        new.unlink()
        prior=scripts/".data/rydeme-ini.baseline"
        dest=scripts/self.api["BASELINE"]
        prior.write_bytes(self.api["HEADER"]+b"baseFare = 22\n")
        dest.write_bytes(prior.read_bytes())
        with self.assertRaises(ValueError):
            apply(self.src,"1")
        with self.assertRaises(ValueError):
            Sync(scripts,self.api).poll(lambda _:None)
        dest.unlink()
        apply(self.src,"1")
        self.assertFalse(prior.exists())
        self.assertEqual(dest.read_bytes(),self.api["HEADER"]+b"baseFare = 22\n")
        dest.write_bytes(self.api["HEADER"]+b"baseFare = 24\n")
        self.assertFalse(old.exists())
        self.assertEqual(new.read_bytes(),b'{"door":["Hello"]}')
        other=scripts/"config/messages.json"
        other.write_bytes(b'{"door":["Conflict"]}')
        with self.assertRaises(ValueError):
            Sync(scripts,self.api).poll(lambda _:None)
        with self.assertRaises(ValueError):
            apply(self.src,"3")
        self.assertEqual(new.read_bytes(),b'{"door":["Hello"]}')
        other.unlink()
        new.write_bytes(b'{"door":["New edit"]}')
        apply(self.src,"3")
        self.assertEqual(old.read_bytes(),b'{"door":["New edit"]}')
        self.assertFalse(dest.exists())
        self.assertEqual(prior.read_bytes(),self.api["HEADER"]+b"baseFare = 24\n")
        self.assertFalse(new.exists())

    def test_messages(self):
        self.assertEqual(set(messages((build.ROOT/"scripts/rydeme/config/messages.json").read_bytes())),set(MESSAGE_FIELDS))
        for bad in ["No amount","{bonus} {bonus}","{offer}"]:
            with self.assertRaises(ValueError):
                messages(m.encode({"payment_bonus":[bad]}))
        self.assertEqual(messages(b'{"waiting":["Hi {driver}"]}')["waiting"],["Hi {driver}"])
        for invalid in (["{passenger}"],["{driver"],["{driver}"*11],[],[""],["  "],["a","a"],["x"*97],list(range(13)),["é"],["x\n"],[1]):
            with self.assertRaises(ValueError):
                messages(m.encode({"waiting":invalid}))
        with self.assertRaises(ValueError):
            messages(b'{"vip":["X"]}')

    def test_watch(self):
        folder=self.src
        ini=folder/"RydeME.ini"
        ini.unlink()
        sync=Sync(folder,self.api)
        def poll():
            return sync.poll(lambda _:None)
        self.assertFalse(poll())
        (folder/"RydeME").mkdir()
        template=folder/"RydeME/messages.json"
        template.write_bytes(b'{"door":["Hi"],"_example":false}')
        self.assertTrue(poll())
        cache=folder/".data/rdyeme_sync.json"
        entry=folder/"rdyeme_sync.luau"
        self.assertEqual(m.decode(cache.read_bytes())["config"]["messages"],{"door":["Hi"]})
        self.assertTrue(entry.read_bytes().startswith(SOURCE))
        initial=cache.read_bytes()
        template.write_bytes(b"{")
        poll()
        self.assertFalse(poll())
        self.assertEqual(cache.read_bytes(),initial)
        template.unlink()
        poll()
        self.assertEqual(cache.read_bytes(),initial)
        template.write_bytes(b'{"door":["Changed"]}')
        self.assertFalse(sync.poll(lambda _:template.write_bytes(b'{"door":["Next"]}')))
        self.assertEqual(cache.read_bytes(),initial)
        poll()
        self.assertIn(b"Next",cache.read_bytes())
        rows="".join(f"{k}={rule[0]}\n" for k,rule in self.api["SCHEMA"].items())
        ini.write_text("[Settings]\n"+rows.replace("baseFare=24","baseFare=29")+"[LastSync]\n"+rows)
        poll()
        valid=cache.read_bytes()
        self.assertEqual(m.decode(valid)["config"]["settings"]["baseFare"],{"old":24,"value":29})
        ini.write_text("[Settings]\nbaseFare=80")
        poll()
        self.assertEqual(cache.read_bytes(),valid)
        self.assertEqual((folder/m.STORE).read_bytes(),m.encode(self.store))
        ini.unlink()
        template.unlink()
        Sync(folder,self.api).poll(lambda _:None)
        self.assertEqual(m.decode(cache.read_bytes())["config"],dict(settings={},messages={}))

    def test_updates(self):
        def fetch(data):
            return lambda req,timeout:io.BytesIO(data)
        def release(tag,pre=False):
            return dict(tag_name=tag,draft=False,prerelease=pre)
        data=m.encode([release("v0.5.1-R2"),release("v0.5.1-R10"),release("v0.6.0",True),release("v0.7.0-beta")])
        self.assertIn("Latest stable v0.5.1-R10. Compatibility unconfirmed",check(fetch(data),"0.5.1-R2"))
        match=dict(release("v0.5.2"),body="Target: GTA VI 1.0.2.1 / VISE 0.9.7")
        newer=dict(release("v0.6.0"),body="Requires GTA VI 1.0.2.1 / VISE 0.9.8")
        self.assertIn("Target match v0.5.2.",check(fetch(m.encode([newer,match])),"0.5.2-dev.9"))
        self.assertIn("No newer",check(fetch(m.encode([match])),"0.5.2"))
        self.assertIn("No newer",check(fetch(data)))
        self.assertIn("Invalid",check(fetch(b"[")))
        for code in (403,429,None):
            def offline(req,timeout):
                if code:
                    raise HTTPError(req.full_url,code,"fixture",{},None)
                raise OSError()
            self.assertIn("limit" if code else "Offline",check(offline))


if __name__=="__main__":
    unittest.main(verbosity=2)
