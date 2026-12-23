"""Exercise the public ZIPs in isolated VISE folders."""
from pathlib import Path
import hashlib, json, runpy, tempfile, zipfile
root=Path(__file__).resolve().parents[2]

def load(version, folder):
    name='RydeME-Partner-'+version
    with zipfile.ZipFile(root/'rydeme-partner/releases'/('v'+version)/(name+'.zip')) as z:
        assert z.testzip() is None
        assert set(z.namelist())=={name+'.py','README.md','LICENSE'}
        return runpy.run_path(z.extract(name+'.py',folder))

def test():
    with tempfile.TemporaryDirectory() as tmp:
        t=Path(tmp)
        old,new=load('0.4.0',t),load('0.5.0',t)
        files=new['package']()[1]
        assert len(files)==76
        expected=json.loads((root/'rydeme-partner/tools/baselines/0.5.0.json').read_bytes())
        assert {n: hashlib.sha256(data).hexdigest() for n,data in files.items()} == expected
        for scenario in ('clean','upgrade','custom'):
            game=t/scenario
            s=game/'scripts'
            for name in ['lib','media','.data']:
                (s/name).mkdir(parents=True)
            (s/'lib/vise_helpers.luau').write_bytes(b'fixture')
            (game/'vise-bundle.json').write_text('{"version":"0.9.5","target_build":"1.0.2.1"}')
            profile=s/'.data/rdyeme_partner.json'
            settings=dict(baseFare=9 if scenario=='custom' else 5,perKm=8,minimum=8,tipMax=50,farePercent=100)
            if scenario!='clean':
                old['apply'](game,'1')
                profile.write_text(json.dumps(dict(rides=37,pro_settings_v1=settings)))
                old['sync_settings'](game)
            before={p.relative_to(s):p.read_bytes() for p in s.rglob('*') if p.is_file()}
            new['apply'](game,'1')
            assert '0.5.0' in new['apply'](game,'2')
            for n,data in files.items(): assert (s/n).read_bytes()==data
            new['apply'](game,'3')
            assert before=={p.relative_to(s):p.read_bytes() for p in s.rglob('*') if p.is_file()}
            new['apply'](game,'1')
            new['sync_settings'](game)
            if scenario!='clean':
                user=json.loads(profile.read_bytes())
                assert user['rides']==37
                assert user['pro_settings_v1']['baseFare']==(9 if scenario=='custom' else 24)
            print(scenario,'passed')
if __name__=='__main__':
    test()
