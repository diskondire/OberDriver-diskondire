"""Compare the published taxi controls with local copies of the two public catalogues."""
import argparse
import csv
import re
from collections import Counter
from pathlib import Path


def check(parts, factory):
    with Path(__file__).with_name("vehicle-controls.csv").open(encoding="utf-8") as f:
        expected = list(csv.DictReader(f))
    targets = {r["model"] for r in expected}
    models, kits, presets = set(), set(), Counter()
    selected = {}
    for line in parts.read_text(encoding="utf-8-sig").splitlines():
        if not line.startswith("K|"):
            continue
        _, model, kit, name, values = line.split("|")
        ids = [int(value, 16) for value in values.split(",") if value]
        if kit in kits:
            raise ValueError("Duplicate kit " + kit)
        models.add(model)
        kits.add(kit)
        presets.update(ids)
        if model in targets:
            label = name.casefold()
            fit = "taxi" if "taxi" in label else "police" if "police" in label else "civilian"
            selected[model, fit, kit] = ids
    totals = len(models), len(kits), sum(presets.values()), len(presets)
    if totals != (327, 365, 3344, 3344):
        raise ValueError(f"Unexpected models, kits, references or unique IDs {totals}")

    # Factory model entries index a shared list with a zero-based start and length.
    header = factory.read_text(encoding="utf-8-sig")
    ranges = re.findall(r'\{"([^"]+)", "[^"]+", (\d+)u, (\d+)u\}', header)
    versions = re.findall(r'\{0x([0-9a-fA-F]+)u, "([^"]+)"\}', header)
    actual = []
    for model in sorted(targets):
        [(offset, count)] = [(int(i), int(n)) for key, i, n in ranges if key == model]
        rows = versions[offset:offset + count]
        observed = Counter(int(h, 16) for h, _ in rows)
        wanted = Counter(h for (key, _, _), ids in selected.items() if key == model for h in ids)
        if observed != wanted or len(rows) != count:
            raise ValueError("Factory preset mismatch for " + model)
        for (key, fit, kit), ids in selected.items():
            if key == model:
                hits = sum(observed[h] for h in ids)
                actual.append(dict(model=key, fit=fit, kit=kit,
                                   presets=str(len(ids)), factory_matches=str(hits)))
    if actual != expected:
        raise ValueError(f"Control counts differ from the published CSV {actual}")
    taxis = sum(int(row["presets"]) for row in actual if row["fit"] == "taxi")
    matches = sum(int(row["factory_matches"]) for row in actual)
    print(f"{len(models)} models, {len(kits)} kits, {len(presets)} unique presets")
    print(f"{matches} factory matches, {taxis} taxi presets, {matches - taxis} controls")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("vehicle_parts", type=Path)
    parser.add_argument("factory_versions", type=Path)
    args = parser.parse_args()
    check(args.vehicle_parts, args.factory_versions)
