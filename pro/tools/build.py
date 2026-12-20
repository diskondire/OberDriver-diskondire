"""Build the offline Windows installer using only source-controlled assets."""
import base64
import hashlib
import json
from pathlib import Path
import zlib

ROOT = Path(__file__).resolve().parents[1]
VERSION = "0.2.3"


def digest(data):
    return hashlib.sha256(data).hexdigest()


def build(output):
    manifests = {}
    for version in ("0.1.5.2","0.2.0","0.2.1"):
        prefix = ".ober-pro-" if version=="0.1.5.2" else ".rdyeme-"
        files = json.loads((ROOT/"tools/baselines"/(version+".json")).read_bytes())
        if len(files)!=65:
            raise ValueError("Missing baseline files")
        manifests[prefix+version+".json"] = files
    folder = ROOT/"scripts"
    names = set(manifests[".rdyeme-0.2.1.json"]) | {"lib/rdyeme_career.luau"}
    data = {name:(folder/name).read_bytes() for name in sorted(names)}
    manifests[f".rdyeme-{VERSION}.json"] = {k:digest(v) for k,v in data.items()}
    assets = {k:base64.b64encode(v).decode() for k,v in data.items()}
    packed = zlib.compress(json.dumps([manifests,assets],sort_keys=True).encode(),9)
    credits = (ROOT/"LICENSE").read_text(encoding="utf8")+"\n"+(ROOT/"README.md").read_text(encoding="utf8").split("## Credits\n")[1]
    template = (ROOT/"tools/update.py.in").read_text(encoding="utf8")
    result = template.replace("@CREDITS@",repr(credits)).replace("@SHA@",digest(packed))
    payload = base64.b64encode(packed).decode()
    result = result.replace("@PACKAGE@", "\n".join(repr(payload[i:i+100]) for i in range(0,len(payload),100)))
    output.parent.mkdir(parents=True,exist_ok=True)
    output.write_bytes(result.encode())
    print(output.name, output.stat().st_size, digest(output.read_bytes()))


if __name__=="__main__":
    build(ROOT/f"dist/RdyeMePartner-{VERSION}.py")
