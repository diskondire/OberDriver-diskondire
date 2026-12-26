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


# Historical flat-to-grouped relocation only (0.5.2-dev.7 to dev.8).
MODULES = {
    "core": "config util",
    "career": "career profiles rating",
    "dispatch": "context demand group offer tiers",
    "driving": "condition journey",
    "economy": "pay pump services",
    "locations": "doors drops drops_1 drops_2 drops_3 drops_4 drops_all facilities index marks nav pick spot survey",
    "passengers": "clear donor exit fare inside mind net passers peds spawn voice walk",
    "rides": "party ride",
    "ui": "app cjk glyphs help line phone prompt screen text",
    "vehicles": "cabs seat vehicle_db",
}


def source_file(name):
    # VISE only resolves shared imports below scripts/lib. Keep one source copy.
    if name.startswith("lib/rydeme/"):
        name = "rydeme/lib/" + name.removeprefix("lib/rydeme/")
    return ROOT/"scripts"/name


def check_relocation(dev7, dev8):
    names = set(dev7)
    for group, modules in MODULES.items():
        for module in modules.split():
            names.remove(f"lib/rdyeme_{module}.luau")
            names.add(f"lib/rydeme/{group}/{module}.luau")
    if len({k.casefold() for k in names})!=79 or names != set(dev8):
        raise ValueError("Duplicate or incomplete historical relocation")


def runtime_data():
    """Read only reviewed runtime files. No installer, archive or game access."""
    names = (ROOT/"tools/runtime-files.txt").read_text(encoding="utf8").splitlines()
    if len(names) != 91 or len({k.casefold() for k in names}) != len(names):
        raise ValueError("Duplicate or incomplete runtime inventory")
    folder = ROOT/"scripts"
    # User-editable template embedded separately by the installer.
    expected = {"rydeme/config/messages.json"}
    for name in names:
        if not re.fullmatch(
            r"rdyeme_(?:partner|drivers)\.luau|lib/rydeme/(?!pilot/)[a-z]+/[a-z0-9_]+\.luau"
            r"|rydeme/media/(?:icons/|branding/)?rdyeme_[a-z]+\.png"
            r"|lib/rydeme/pilot/(?:context|selector|phase3_01|phase4_02|phase_one_69|phase_two|phase_five)\.luau"
            r"|licenses/rdyeme_(?:Inter|NotoSansCJK|Catalogue)-LICENSE\.txt", name
        ):
            raise ValueError(f"Unexpected package path: {name}")
        expected.add(source_file(name).relative_to(folder).as_posix())
    actual = set()
    for path in folder.rglob("*"):
        if path.is_symlink() or not path.resolve().is_relative_to(folder):
            raise ValueError("Unexpected runtime link")
        if path.is_file():
            actual.add(path.relative_to(folder).as_posix())
    if expected != actual:
        raise ValueError(f"Missing or unexpected source files: {sorted(expected ^ actual)}")
    data = {name: source_file(name).read_bytes() for name in names}
    pictures = {k for k in data if k.endswith(".png")}
    refs = set()
    for k,v in data.items():
        if k.startswith("lib/rydeme/pilot/") and len(v)>262144:
            raise ValueError(f"Catalogue exceeds module size limit: {k}")
        if k.endswith(".luau"):
            refs.update(re.findall(r'"([^"]*?\.png)"',v.decode()))
    if refs != pictures or len(pictures)!=11:
        raise ValueError(f"Missing or unused picture paths: {refs ^ pictures}")
    version = re.search(rb'(?m)^    version = "([^"]+)",', data["lib/rydeme/core/config.luau"])
    lock = json.loads((ROOT/"package-lock.json").read_bytes())
    if not version or version[1].decode() != VERSION or lock["version"] != VERSION or lock["packages"][""]["version"] != VERSION:
        raise ValueError("Runtime and package version mismatch")
    return data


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
    manifests[".rdyeme-0.4.0.json"] = json.loads((ROOT/"tools/baselines/0.4.0.json").read_bytes())
    manifests[".rdyeme-0.5.2-dev.1.json"] = json.loads((ROOT/"tools/baselines/0.5.2-dev.1.json").read_bytes())
    manifests[".rdyeme-0.5.2-dev.2.json"] = json.loads((ROOT/"tools/baselines/0.5.2-dev.2.json").read_bytes())
    manifests[".rdyeme-0.5.2-dev.3.json"] = json.loads((ROOT/"tools/baselines/0.5.2-dev.3.json").read_bytes())
    manifests[".rdyeme-0.5.2-dev.4.json"] = json.loads((ROOT/"tools/baselines/0.5.2-dev.4.json").read_bytes())
    manifests[".rdyeme-0.5.2-dev.5.json"] = json.loads((ROOT/"tools/baselines/0.5.2-dev.5.json").read_bytes())
    manifests[".rdyeme-0.5.2-dev.6.json"] = json.loads((ROOT/"tools/baselines/0.5.2-dev.6.json").read_bytes())
    manifests[".rdyeme-0.5.2-dev.7.json"] = json.loads((ROOT/"tools/baselines/0.5.2-dev.7.json").read_bytes())
    manifests[".rdyeme-0.5.2-dev.8.json"] = json.loads((ROOT/"tools/baselines/0.5.2-dev.8.json").read_bytes())
    manifests[".rdyeme-0.5.2-dev.9.json"] = json.loads((ROOT/"tools/baselines/0.5.2-dev.9.json").read_bytes())
    manifests[".rdyeme-0.5.2.json"] = json.loads((ROOT/"tools/baselines/0.5.2.json").read_bytes())
    manifests[".rdyeme-0.5.3-dev.1.json"] = json.loads((ROOT/"tools/baselines/0.5.3-dev.1.json").read_bytes())
    manifests[".rdyeme-0.5.4-dev.1.json"] = json.loads((ROOT/"tools/baselines/0.5.4-dev.1.json").read_bytes())
    manifests[".rdyeme-0.5.4-dev.2.json"] = json.loads((ROOT/"tools/baselines/0.5.4-dev.2.json").read_bytes())
    manifests[".rdyeme-0.5.4-dev.3.json"] = json.loads((ROOT/"tools/baselines/0.5.4-dev.3.json").read_bytes())
    manifests[".rdyeme-0.5.4-dev.4.json"] = json.loads((ROOT/"tools/baselines/0.5.4-dev.4.json").read_bytes())
    manifests[".rdyeme-0.5.4-dev.5.json"] = json.loads((ROOT/"tools/baselines/0.5.4-dev.5.json").read_bytes())
    manifests[".rdyeme-0.5.4-dev.6.json"] = json.loads((ROOT/"tools/baselines/0.5.4-dev.6.json").read_bytes())
    manifests[".rdyeme-0.5.4-dev.7.json"] = json.loads((ROOT/"tools/baselines/0.5.4-dev.7.json").read_bytes())
    check_relocation(manifests[".rdyeme-0.5.2-dev.7.json"], manifests[".rdyeme-0.5.2-dev.8.json"])
    manifests[".rdyeme-0.5.4.json"] = json.loads((ROOT/"tools/baselines/0.5.4.json").read_bytes())
    manifests[".rdyeme-0.5.5.json"] = json.loads((ROOT/"tools/baselines/0.5.5.json").read_bytes())
    data = runtime_data()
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
    rows = data["lib/rydeme/storage/preferences.luau"].decode().split("P.items={",1)[1].split("\n}",1)[0]
    schema, hints = {}, {}
    for line in rows.splitlines():
        if line.strip().startswith("{"):
            key, label, default, hint, *limits = json.loads("["+line.strip()[1:-2]+"]")
            hints[key] = (hint, limits[3] if limits else "true/false")
            schema[key] = (default, *limits[:2])
    if len(schema) != 27:
        raise ValueError("Incomplete INI settings")
    result = result.replace("@SCHEMA@",repr(schema)).replace("@HINTS@",repr(hints))
    result = result.replace("@MESSAGES@",repr((ROOT/"scripts/rydeme/config/messages.json").read_bytes()))
    payload = base64.b64encode(packed).decode()
    result = result.replace("@PACKAGE@", "\n".join(repr(payload[i:i+100]) for i in range(0,len(payload),100)))
    output.parent.mkdir(parents=True,exist_ok=True)
    output.write_bytes(result.encode())
    print(output.name, output.stat().st_size, digest(output.read_bytes()))


if __name__=="__main__":
    build(ROOT/f"dist/RydeME-Partner-{VERSION}.py")
