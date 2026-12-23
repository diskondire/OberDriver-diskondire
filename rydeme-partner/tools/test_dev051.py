"""Private development transition checks in disposable game folders."""
from pathlib import Path
import json, runpy, tempfile, zipfile
import build

def main():
    dev=runpy.run_path(str(build.ROOT/'dist'/f'RydeME-Partner-{build.VERSION}.py'))
    manifests,files=dev['package']()
    assert len(files)== 79 and all(build.source_file(k).read_bytes()==v for k,v in files.items())
    previous=manifests[".rdyeme-0.5.2-dev.6.json"]
    assert set(previous)-set(files)=={"lib/rdyeme_area_pics.luau"}
    for name,data in files.items():
        if name not in {"lib/rdyeme_screen.luau","lib/rdyeme_config.luau","lib/rydeme/storage/preferences.luau"}:
            assert build.digest(data)==previous[name]
    with tempfile.TemporaryDirectory() as tmp:
        root=Path(tmp)
        with zipfile.ZipFile(build.ROOT/'releases/v0.5.0/RydeME-Partner-0.5.0.zip') as z:
            public=runpy.run_path(z.extract('RydeME-Partner-0.5.0.py',root))
        for scenario in ['new','public','D2','R1','dev1','manual-dev1','dev2','manual-dev2','dev3','manual-dev3','dev4','manual-dev4','dev5','manual-dev5','dev6','manual-dev6']:
            game=root/scenario
            scripts=game/'scripts'
            for d in ['lib','media','.data']:
                (scripts/d).mkdir(parents=True)
            (scripts/'lib/vise_helpers.luau').write_bytes(b'fixture')
            (scripts/'lib/game_ui.luau').write_bytes(b'fixture')
            (scripts/'.data/rdyeme_partner.json').write_bytes(b'{"history":37}')
            (scripts/'RydeME.ini').write_bytes(b'; preserve')
            if scenario=='R1':
                with build.r1_archive() as archive:
                    archive.extractall(game)
            elif scenario.endswith(('dev1','dev2','dev3','dev4','dev5','dev6')):
                import subprocess, io
                version = scenario[-1]
                commit = {"1":"5a62b293e68ea3fcc4590d787cfb0531bee8608b",
                          "2":"4291e850b7c6c315d7a1aa9b62fbf65bd969c0d7",
                          "3":"973286df22e40787bb2878ebfd2be7718fc253a2",
                          "4":"bc3ed84bc958fb6f636d0497acbf44c2e71fd232",
                          "5":"eaf2e2094cebdfd35f6ace87dbf525440c936ec0",
                          "6":"4f9d85844f6d4a6081d8f0e345edd6503e9b2e5f"}[version]
                archive = subprocess.check_output(["git","-C",str(build.ROOT.parent),"archive",commit,"rydeme-partner/scripts"])
                import tarfile
                with tarfile.open(fileobj=io.BytesIO(archive)) as tar:
                    key = f".rdyeme-0.5.2-dev.{version}.json"
                    for filename in manifests[key]:
                        (scripts/filename).parent.mkdir(parents=True,exist_ok=True)
                        source = build.source_file(filename).relative_to(build.ROOT/"scripts").as_posix() if version=="6" else filename
                        (scripts/filename).write_bytes(tar.extractfile("rydeme-partner/scripts/"+source).read())
                if not scenario.startswith('manual-'):
                    (scripts/key).write_text(json.dumps({"files":manifests[key],"from":""}))
            elif scenario=='public':
                public['apply'](game,'1')
            elif scenario=='D2':
                for name,data in public['package']()[1].items():
                    if name=='rdyeme_partner.luau':
                        data=data.replace(b'v0.5.0 loaded',b'v0.5.0-dev.6d-hotel.1 Contextual Booking loaded').replace(b'\n',b'\r\n')
                    (scripts/name).write_bytes(data)
                (scripts/dev['DEV10']).write_text(json.dumps({'files':manifests[dev['DEV10']]}))
            (scripts/".data/rdyeme_drivers.json").write_bytes(b'{"drivers":{"version":1}}')
            (scripts/"messages.json").write_bytes(b'{"door":["Hello"]}')
            legacy = "rydeme/config" if scenario.endswith("dev6") else "config" if scenario.endswith("dev5") else "RydeME" if scenario.endswith("dev4") else ""
            if legacy:
                (scripts/legacy).mkdir(parents=True,exist_ok=True)
                for n in ["RydeME.ini","messages.json"]:
                    (scripts/n).rename(scripts/legacy/n)
            def snapshot():
                return {p.relative_to(scripts):p.read_bytes() for p in scripts.rglob('*') if p.is_file()}
            before=snapshot()
            for version,target in [('0.9.8','1.0.2.1'),('0.9.7','other'),('0.9.7','1.0.2.1')]:
                (game/'vise-bundle.json').write_text(json.dumps(dict(version=version,target_build=target)))
                if version!='0.9.7' or target=='other':
                    try: dev['apply'](game,'1')
                    except ValueError as e: assert 'targets VISE' in str(e)
                    else: raise AssertionError('unsupported bundle allowed')
                    assert before==snapshot()
            dev['apply'](game,'1')
            assert build.VERSION in dev['apply'](game,'2')
            for n in ['RydeME.ini','messages.json']:
                if legacy!="rydeme/config": assert not (scripts/legacy/n).exists()
                assert before[Path(legacy)/n]==(scripts/'rydeme/config'/n).read_bytes()
            assert not (scripts/"lib/rdyeme_area_pics.luau").exists()
            assert not any((scripts/"media").glob("rdyeme_*"))
            assert before[Path('.data/rdyeme_partner.json')]==(scripts/'.data/rdyeme_partner.json').read_bytes()
            dev['apply'](game,'3')
            assert snapshot()==before
            print(scenario,'install / verify / rollback passed')
if __name__=='__main__':
    main()
