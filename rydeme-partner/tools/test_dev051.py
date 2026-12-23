"""Private development transition checks in disposable game folders."""
from pathlib import Path
import json, runpy, tempfile, zipfile
import build

def main():
    dev=runpy.run_path(str(build.ROOT/'dist'/f'RydeME-Partner-{build.VERSION}.py'))
    manifests,files=dev['package']()
    assert len(files)==77 and all((build.ROOT/'scripts'/k).read_bytes()==v for k,v in files.items())
    with tempfile.TemporaryDirectory() as tmp:
        root=Path(tmp)
        with zipfile.ZipFile(build.ROOT/'releases/v0.5.0/RydeME-Partner-0.5.0.zip') as z:
            public=runpy.run_path(z.extract('RydeME-Partner-0.5.0.py',root))
        for scenario in ['new','public','D2','R1']:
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
            elif scenario=='public':
                public['apply'](game,'1')
            elif scenario=='D2':
                for name,data in public['package']()[1].items():
                    if name=='rdyeme_partner.luau':
                        data=data.replace(b'v0.5.0 loaded',b'v0.5.0-dev.6d-hotel.1 Contextual Booking loaded').replace(b'\n',b'\r\n')
                    (scripts/name).write_bytes(data)
                (scripts/dev['DEV10']).write_text(json.dumps({'files':manifests[dev['DEV10']]}))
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
            for n in ['RydeME.ini','.data/rdyeme_partner.json']:
                assert before[Path(n)]==(scripts/n).read_bytes()
            dev['apply'](game,'3')
            assert snapshot()==before
            print(scenario,'install / verify / rollback passed')
if __name__=='__main__':
    main()
