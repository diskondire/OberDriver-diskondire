"""Build the offline Windows installer using only source-controlled assets."""
import base64
import hashlib
import json
from pathlib import Path
import zlib
import re
import zipfile

ROOT = Path(__file__).resolve().parents[1]
VERSION = json.loads((ROOT/"package.json").read_bytes())["version"]
R1 = ROOT/"releases/v0.5.1/RydeME-Partner-0.5.1.zip"


def r1_archive():
    if digest(R1.read_bytes()) != "848146b065ba3dd724aab9f4eb6aec5cf0af838d7ba9ed75bddb0c815a77d819":
        raise ValueError("R1 archive mismatch")
    return zipfile.ZipFile(R1)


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
    # The R3 private installer used this receipt name. Verify the exact
    # published hashes, never infer a match from a 0.3.4.11 filename alone.
    baseline = json.loads((ROOT/"tools/baselines/0.3.4.11-r3.json").read_bytes())
    if len(baseline) != 70:
        raise ValueError("Incomplete R3 baseline")
    manifests[".rdyeme-0.3.4.11.json"] = baseline
    pickup = json.loads((ROOT/"tools/baselines/0.3.4.11-pickup-5685151.json").read_bytes())
    if set(pickup) != set(baseline) | {"lib/rdyeme_diagnostics.luau"}:
        raise ValueError("Incomplete pickup diagnostic baseline")
    manifests[".rdyeme-0.3.4.11-pickup-5685151.json"] = pickup
    manifests[".rdyeme-0.4.0-dev.1.json"] = json.loads((ROOT/"tools/baselines/0.4.0-dev.1.json").read_bytes())
    manifests[".rdyeme-0.4.0-dev.2.json"] = json.loads((ROOT/"tools/baselines/0.4.0-dev.2.json").read_bytes())
    manifests[".rdyeme-0.4.0-dev.3.json"] = json.loads((ROOT/"tools/baselines/0.4.0-dev.3.json").read_bytes())
    manifests[".rdyeme-0.4.0-dev.4.json"] = json.loads((ROOT/"tools/baselines/0.4.0-dev.4.json").read_bytes())
    manifests[".rdyeme-0.4.0-dev.5.json"] = json.loads((ROOT/"tools/baselines/0.4.0-dev.5.json").read_bytes())
    manifests[".rdyeme-0.4.0-dev.6.json"] = json.loads((ROOT/"tools/baselines/0.4.0-dev.6.json").read_bytes())
    manifests[".rdyeme-0.4.0-dev.7.json"] = json.loads((ROOT/"tools/baselines/0.4.0-dev.7.json").read_bytes())
    manifests[".rdyeme-0.4.0-dev.8.json"] = json.loads((ROOT/"tools/baselines/0.4.0-dev.8.json").read_bytes())
    manifests[".rdyeme-0.4.0-dev.9.json"] = json.loads((ROOT/"tools/baselines/0.4.0-dev.9.json").read_bytes())
    manifests[".rdyeme-0.4.0-dev.10.json"] = json.loads((ROOT/"tools/baselines/0.4.0-dev.10.json").read_bytes())
    manifests[".rdyeme-0.5.1-dev.1.json"] = json.loads((ROOT/"tools/baselines/0.5.1-dev.1.json").read_bytes())
    manifests[".rdyeme-0.5.1-dev.2.json"] = json.loads((ROOT/"tools/baselines/0.5.1-dev.2.json").read_bytes())
    manifests[".rdyeme-0.5.1.json"] = json.loads((ROOT/"tools/baselines/0.5.1.json").read_bytes())
    manifests[".rdyeme-0.5.0.json"] = json.loads((ROOT/"tools/baselines/0.5.0.json").read_bytes())
    folder = ROOT/"scripts"
    names = set(manifests[".rdyeme-0.2.1.json"]) | {"lib/rdyeme_career.luau","lib/rdyeme_group.luau","lib/rdyeme_party.luau","lib/rdyeme_spawn.luau","lib/rdyeme_cleanup.luau","lib/rdyeme_profiles.luau"}
    names.remove("lib/rdyeme_diagnostics.luau")
    names.update({"lib/rdyeme_help.luau", "media/rdyeme_mark.png", "media/rdyeme_menu.png"})
    manifests[".rdyeme-0.4.0.json"] = json.loads((ROOT/"tools/baselines/0.4.0.json").read_bytes())
    names.update({"lib/rdyeme_context.luau","lib/rdyeme_index.luau","lib/rdyeme_survey.luau"})
    names.add("rdyeme_drivers.luau")
    manifests[".rdyeme-0.5.2-dev.1.json"] = json.loads((ROOT/"tools/baselines/0.5.2-dev.1.json").read_bytes())
    manifests[".rdyeme-0.5.2-dev.2.json"] = json.loads((ROOT/"tools/baselines/0.5.2-dev.2.json").read_bytes())
    manifests[".rdyeme-0.5.2-dev.3.json"] = json.loads((ROOT/"tools/baselines/0.5.2-dev.3.json").read_bytes())
    names.update("lib/rdyeme_"+module+".luau" for module in ("passenger","behaviour","conversation"))
    if len(names)!=80 or not set(manifests[".rdyeme-0.4.0.json"]) <= names:
        raise ValueError("Incomplete 0.5 runtime")
    data = {name:(folder/name).read_bytes() for name in sorted(names)}
    if set(data) != {p.relative_to(folder).as_posix() for p in folder.rglob("rdyeme_*.luau")} | {k for k in names if not k.endswith(".luau")}:
        raise ValueError("Unpackaged or unexpected runtime module")
    version = re.search(rb'(?m)^    version = "([^"]+)",', data["lib/rdyeme_config.luau"])
    lock = json.loads((ROOT/"package-lock.json").read_bytes())
    if not version or version[1].decode() != VERSION or lock["version"] != VERSION or lock["packages"][""]["version"] != VERSION:
        raise ValueError("Runtime and package version mismatch")
    with r1_archive() as archive:
        manifests[".rdyeme-0.5.1-R1.json"] = {
            k:digest(archive.read("scripts/"+k)) for k in manifests[".rdyeme-0.5.1.json"]}
    manifests[f".rdyeme-{VERSION}.json"] = {k:digest(v) for k,v in data.items()}
    assets = {k:base64.b64encode(v).decode() for k,v in data.items()}
    packed = zlib.compress(json.dumps([manifests,assets],sort_keys=True).encode(),9)
    credits = (ROOT/"LICENSE").read_text(encoding="utf8")+"\n"+(ROOT/"README.md").read_text(encoding="utf8").split("## Credits\n")[1]
    template = (ROOT/"tools/update.py.in").read_text(encoding="utf8")
    result = template.replace("@VERSION@",VERSION).replace("@CREDITS@",repr(credits)).replace("@SHA@",digest(packed))
    # Preferences use JSON-compatible rows so the installer shares the phone defaults and bounds.
    rows = data["lib/rdyeme_preferences.luau"].decode().split("P.items={",1)[1].split("\n}",1)[0]
    schema, hints = {}, {}
    for line in rows.splitlines():
        if line.strip().startswith("{"):
            key, label, default, hint, *limits = json.loads("["+line.strip()[1:-2]+"]")
            hints[key] = (hint, limits[3] if limits else "true/false")
            schema[key] = (default, *limits[:2])
    if len(schema) != 27:
        raise ValueError("Incomplete INI settings")
    result = result.replace("@SCHEMA@",repr(schema)).replace("@HINTS@",repr(hints))
    payload = base64.b64encode(packed).decode()
    result = result.replace("@PACKAGE@", "\n".join(repr(payload[i:i+100]) for i in range(0,len(payload),100)))
    output.parent.mkdir(parents=True,exist_ok=True)
    output.write_bytes(result.encode())
    print(output.name, output.stat().st_size, digest(output.read_bytes()))


if __name__=="__main__":
    build(ROOT/f"dist/RydeME-Partner-{VERSION}.py")
