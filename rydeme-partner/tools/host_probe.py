"""Linux/Ninja integration checks. Pass the v0.9.7 source and built host directories."""
import argparse
import json
from pathlib import Path
import runpy
import subprocess
import tempfile
import build
import migrate_fixture as migration
from sync import Sync


def fixture(root):
    installer=root/"fixture.py"
    build.build(installer)
    api=runpy.run_path(str(installer))
    for key,amount,msg in [('a','29','First'),('b','31','Second')]:
        folder=root/key
        folder.mkdir()
        rows="".join(f"{k}={rule[0]}\n" for k,rule in api['SCHEMA'].items())
        (folder/"RydeME.ini").write_text("[Settings]\n"+rows.replace("baseFare=24","baseFare="+amount)+"[LastSync]\n"+rows)
        (folder/'messages.json').write_text(json.dumps({'door':[msg]}))
        Sync(folder,api).poll(lambda _:None)
    source=root/"legacy"
    source.mkdir()
    (source/"story.json").write_bytes(migration.encode(dict(migration.empty(),rides=12,money=400)))
    migration.migrate(source,root/"career")


def run(source,host):
    plugin=host/"plugins/luau"
    objects=sorted((plugin/"CMakeFiles/vise_luau_ecosystem_tests.dir/src").glob("*.cpp.o"))
    with tempfile.TemporaryDirectory() as temp:
        root=Path(temp)
        fixture(root)
        includes=[plugin,*(source/d for d in ("plugins/luau/tests","core/include","sdk/include",
                  "compat/scripthookvi/include","compat/common","sdk/compat","plugins/luau/include"))]
        subprocess.run(["c++","-std=c++20",*["-I"+str(p) for p in includes],build.ROOT/"tools/vise_probe.cpp",
                        *objects,host/"core/libvise_offline_core.a","-ldl",host/"compat/libvise_compat_common.a",
                        "-o",root/"probe"],check=True)
        subprocess.run([root/"probe",build.ROOT/"scripts",root],check=True)


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source",type=Path)
    parser.add_argument("host",type=Path)
    args=parser.parse_args()
    run(args.source,args.host)
