"""Build the offline Windows installer using only source-controlled assets."""
import base64
import hashlib
import json
from pathlib import Path
import zlib

ROOT = Path(__file__).resolve().parents[1]
VERSION = "0.3.4.11"


def digest(data):
    return hashlib.sha256(data).hexdigest()


def build(output):
    manifests = {}
    for version in ("0.1.5.2","0.2.0","0.2.1","0.2.3","0.2.4","0.3.0","0.3.1","0.3.2","0.3.3","0.3.4","0.3.4.1","0.3.4.2","0.3.4.3","0.3.4.4","0.3.4.5","0.3.4.6","0.3.4.7","0.3.4.8","0.3.4.9","0.3.4.10"):
        prefix = ".ober-pro-" if version=="0.1.5.2" else ".rdyeme-"
        files = json.loads((ROOT/"tools/baselines"/(version+".json")).read_bytes())
        if len(files) != (70 if version in ("0.3.4.9","0.3.4.10") else 69 if version in ("0.3.3","0.3.4","0.3.4.1","0.3.4.2","0.3.4.3","0.3.4.4","0.3.4.5","0.3.4.6","0.3.4.7","0.3.4.8") else 68 if version in ("0.3.1","0.3.2") else 67 if version=="0.3.0" else 66 if version in ("0.2.3", "0.2.4") else 65):
            raise ValueError("Missing baseline files")
        manifests[prefix+version+".json"] = files
    folder = ROOT/"scripts"
    names = set(manifests[".rdyeme-0.2.1.json"]) | {"lib/rdyeme_career.luau","lib/rdyeme_group.luau","lib/rdyeme_party.luau","lib/rdyeme_spawn.luau","lib/rdyeme_cleanup.luau","lib/rdyeme_profiles.luau"}
    names.remove("lib/rdyeme_diagnostics.luau")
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
