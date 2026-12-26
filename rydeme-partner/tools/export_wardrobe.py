"""Build local Luau modules with python -B tools/export_wardrobe.py PATH_TO_NPC_WARDROBE --verify-all.

--pilot accepts a JSON file like city_six.json. Append individual 0xXXXXXXXX IDs after
"preferred" for approved alternatives. --verify-all only round-trips the larger pool in memory.
"""
import argparse
from collections import defaultdict
import csv
import json
from pathlib import Path
import re
import subprocess

from catalogues import style
from native_wardrobe import incompatible, expansion, STAGES
from validate_wardrobe import check, eligible, load_catalogue

TOOLS = Path(__file__).resolve().parent
LIMIT = 262_144
HEADER = "-- Local development only. NPC-Wardrobe, see NOTICES.md before distribution.\n"


def approved_looks(outfits, phases):
    approved = defaultdict(dict)
    for row in outfits:
        if row["key"] in phases and eligible(row):
            approved[row["key"]][row["outfit"]] = row["screen"]
    return approved


def requests(config, shortlist, phases, approved):
    """A named model always starts with its preferred ID. Additional IDs must be explicit."""
    by_name = {row["model"]: row for row in shortlist}
    enabled = config["phases"]
    check(enabled and all(type(p) is int and 1 <= p <= 5 for p in enabled), "pilot", "invalid phases")
    check(config["models"], "pilot", "empty allowlist")
    seen = set()
    for entry in config["models"]:
        check(isinstance(entry, list) and len(entry) >= 2, "pilot", "expected model and outfits")
        name, *ids = entry
        check(name in by_name and name not in seen, name, "unknown or duplicate pilot model")
        seen.add(name)
        row = by_name[name]
        key = row["key"]
        check(phases[key] in enabled, name, "disabled phase")
        ids = [row["preferred_id"] if oid == "preferred" else oid for oid in ids]
        check(ids[0] == row["preferred_id"], name, "preferred look must be first")
        check(len(set(ids)) == len(ids), name, "duplicate outfit")
        for oid in ids:
            check(not incompatible(key, oid), name, "native outfit mismatch")
            check(oid in approved[key], (key, oid), "excluded, missing or wrong-model outfit")
        yield row, ids


def resolve(selection, phases, approved, db, make_records):
    for row, ids in selection:
        key = row["key"]
        looks = []
        for oid in ids:
            record, = make_records(db, key, outfit=oid)
            check((record["model"], record["outfit"]) == (key, oid), (key, oid), "SDK identity mismatch")
            looks.append(dict(outfit=oid, screen=approved[key][oid], pairs=record["pairs"]))
        # Use only RydeME's naming rules for weighting. Candidate membership comes from the screen.
        tag = style(row["model"])
        yield dict(model=key, phase=phases[key], role=row["role"],
                   style="unknown" if tag == "excluded" else tag, preferred=row["preferred_id"], looks=looks)


def encode(model):
    key = model["model"]
    allow = f'["{key}"]={{' + ",".join(f'[{r["outfit"]}]=true' for r in model["looks"]) + "}, -- vise-validate: model-hash\n"
    lines = [f'{{model="{key}",phase={model["phase"]},role={json.dumps(model["role"])},'
             f'style="{model["style"]}",preferred={model["preferred"]},looks={{ -- vise-validate: model-hash\n']
    for look in model["looks"]:
        parts = ",".join(f'"{pair}"' for pair in look["pairs"])
        metadata = ""
        if "family" in look:
            metadata = f'family={json.dumps(look["family"])},'
        if look.get("verified") is True:
            jobs = ",".join(f'[{json.dumps(job)}]=true' for job in look["jobs"])
            metadata += f'verified=true,tag={json.dumps(look["tag"])},cue={json.dumps(look["cue"])},jobs={{{jobs}}},'
        lines.append(f'{{outfit={look["outfit"]},screen="{look["screen"]}",{metadata}pairs={{{parts}}}}}, -- vise-validate: ignore\n')
    return allow, "".join(lines) + "}},\n"


def modules(models, limit=LIMIT):
    """Keep a model intact so outfit count and file boundaries cannot affect its weight."""
    template = HEADER + "return {allow={\n%s},models={\n%s}}\n"
    overhead = len((template % ("", "")).encode())
    size = overhead
    group, permissions, data = [], [], []
    for model in sorted(models, key=lambda m: (m["phase"], m["model"])):
        allow, entry = encode(model)
        cost = len((allow + entry).encode())
        check(overhead + cost <= limit, model["model"], "model exceeds watcher limit")
        if group and (group[0]["phase"] != model["phase"] or size + cost > limit):
            yield group, template % ("".join(permissions), "".join(data))
            group, permissions, data = [], [], []
            size = overhead
        group.append(model)
        permissions.append(allow)
        data.append(entry)
        size += cost
    if group:
        yield group, template % ("".join(permissions), "".join(data))


def verify(batches):
    # Compare compiled Luau values directly with the SDK input, without saving the full catalogue.
    payload = json.dumps([dict(models=group, source=source) for group, source in batches])
    subprocess.run(["node", str(TOOLS / "test_wardrobe.mjs"), "--roundtrip"],
                   input=payload.encode(), check=True)


def build(root, config, verify_all):
    counts, phases, shortlist, outfits, db, make_records = load_catalogue(root)
    approved = approved_looks(outfits, phases)
    expanded = isinstance(config, str) and config in STAGES
    if expanded:
        selected = expansion(shortlist, phases, config)
        config = {"name": "expansion_" + config.lower(), "phases": list(STAGES[config]),
                  "models": [[r["model"], "preferred"] for r in shortlist if r["key"] in selected]}
    if config == "test34":
        candidates = [r for r in shortlist if phases[r["key"]] in (3, 4)]
        check(len(candidates) == 271, "test34", "unexpected source cohort")
        config = {"name": "developer34", "phases": [3, 4], "models": [
            [r["model"], "preferred"] for r in candidates
            if not incompatible(r["key"], r["preferred_id"])]}
        check(len(config["models"]) == 270, "test34", "expected 270 eligible preferred outfits")
    if config is None:
        config = {"name":"phase_one_69", "phases":[1], "models":[
            [r["model"], "preferred"] for r in shortlist if phases[r["key"]] == 1]}
        check(len(config["models"]) == 69, "phase one", "expected 69 preferred outfits")
    name = config["name"]
    check(re.fullmatch("[a-z][a-z0-9_]*", name), "pilot", "invalid name")
    pilot = requests(config, shortlist, phases, approved)
    batches = list(modules(resolve(pilot, phases, approved, db, make_records)))
    if verify_all:
        # Round-trip the original SDK data, including any locally incompatible looks.
        selections = ((r, [r["preferred_id"], *sorted(approved[r["key"]].keys() - {r["preferred_id"]})])
                      for r in shortlist)
        full = list(modules(resolve(selections, phases, approved, db, make_records)))
        check(sum(len(m["looks"]) for group, _ in full for m in group) == counts["eligible"],
              "round trip", "incomplete catalogue")
        verify(full)
    verify(batches)
    files = {f'phase{group[0]["phase"]}_{i:02}.luau': source.encode()
             for i, (group, source) in enumerate(batches, 1)}
    if expanded:
        names = {1:"phase_one_69", 3:"phase3_01", 4:"phase4_02"}
        if 2 in config["phases"]:
            names[2]="phase_two"
        if 5 in config["phases"]:
            names[5]="phase_five"
        check(len(files) == len(names), name, "unexpected shard count")
        files = {names[group[0]["phase"]] + ".luau": source.encode() for group, source in batches}
    files["selector.luau"] = (TOOLS / "wardrobe_selector.luau").read_bytes()
    folder = TOOLS.parent / "dist/wardrobe" / name
    check(folder.resolve() == folder, folder, "refusing redirected output")
    folder.mkdir(parents=True, exist_ok=True)
    check(not {f.name for f in folder.iterdir()} - files.keys(), folder, "unexpected or stale output files")
    for filename, content in files.items():
        path = folder / filename
        check(len(content) <= LIMIT, path, "watcher limit exceeded")
        check(not path.is_symlink() and (not path.exists() or path.read_bytes() == content),
              path, "different local output exists, choose a new pilot name")
    for filename, content in files.items():
        path = folder / filename
        if not path.exists():
            with path.open("xb") as stream:
                stream.write(content)
        check(path.read_bytes() == content, path, "write mismatch")
    print(f"Offline pilot {name}: {len(config['models'])} models, {sum(map(len, files.values()))} bytes in {folder}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("wardrobe", type=Path)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--expand", choices=STAGES)
    mode.add_argument("--test34", action="store_true")
    mode.add_argument("--phase-one", action="store_true")
    mode.add_argument("--pilot", type=Path, default=TOOLS / "city_six.json")
    parser.add_argument("--verify-all", action="store_true")
    args = parser.parse_args()
    try:
        config = args.expand or ("test34" if args.test34 else None if args.phase_one
                                 else json.loads(args.pilot.read_text(encoding="utf-8")))
        build(args.wardrobe.resolve(), config, args.verify_all)
    except (ValueError, OSError, KeyError, ImportError, csv.Error, subprocess.CalledProcessError) as error:
        raise SystemExit(f"Offline export failed: {error}") from error
