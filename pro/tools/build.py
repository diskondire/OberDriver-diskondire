"""Build the portable installer from the checked-out source and pinned predecessor."""
import base64
import hashlib
import json
from pathlib import Path
import subprocess
import textwrap
import zlib

ROOT = Path(__file__).resolve().parents[1]
BASE = "f6cebcecb847008792dc545e4385bcd391eceafb"


def git(*args):
    return subprocess.check_output(["git", "-C", str(ROOT.parent), *args])


def previous():
    ref = BASE + ":pro/scripts"
    paths = git("ls-tree", "-r", "--name-only", ref).decode().splitlines()
    return {p: git("cat-file", "blob", ref+"/"+p) for p in paths}


def digest(data):
    return hashlib.sha256(data).hexdigest()


def build(output):
    old = previous()
    folder = ROOT/"scripts"
    new = {}
    for path in old:
        name = path.replace("ober_driver_pro", "rdyeme_partner").replace("pro_ober_", "rdyeme_").replace("media/pro_", "media/rdyeme_")
        new[name] = (folder/name).read_bytes()
    assert len(old) == len(new) == 65 and not set(new).intersection(old)
    a, b = [{k: digest(v) for k,v in tree.items()} for tree in (old,new)]
    shared = set(a.values()) & set(b.values())
    content = {digest(v): base64.b64encode(v).decode() for v in [*old.values(), *new.values()] if digest(v) not in shared}
    packed = zlib.compress(json.dumps([a,b,content], sort_keys=True).encode(), 9)
    credits = (ROOT/"LICENSE").read_text(encoding="utf8")+"\n"+(ROOT/"README.md").read_text(encoding="utf8").split("## Credits\n")[1]
    template = (ROOT/"tools/update.py.in").read_text(encoding="utf8")
    result = template.replace("@CREDITS@", repr(credits)).replace("@SHA@", digest(packed))
    result = result.replace("@PACKAGE@", "\n".join(map(repr, textwrap.wrap(base64.b64encode(packed).decode(), 100))))
    output.parent.mkdir(parents=True,exist_ok=True)
    output.write_bytes(result.encode())
    print(output, output.stat().st_size, digest(output.read_bytes()))


if __name__ == "__main__":
    build(ROOT/"dist/RdyeMePartner-0.2.0.py")
