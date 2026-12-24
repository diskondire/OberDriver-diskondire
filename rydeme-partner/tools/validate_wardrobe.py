"""Check the dev.10 passenger screen offline. Run with python -B tools/validate_wardrobe.py PATH_TO_NPC_WARDROBE."""
import argparse
from collections import Counter, defaultdict
import csv
from pathlib import Path
import re
import sys

EXACT = {"match", "forced match", "pilot match", "already matched"}
EVIDENCE = EXACT | {"table only", "hair color only", "differs"}
ACCEPT = {"everyday", "sport"}
SCREENS = ACCEPT | {"beach review", "work review", "gear review", "coverage review", "rebuild review"}
STAGES = {"1 General shortlist": ("1", "2"), "2 Context shortlist": ("3", "4")}
EXPECTED = dict(models=523, preferred=523, eligible=8413, excluded=3846,
                unrestricted=154, filtered=369, exact=395, preferred_pairs=15299,
                phase_1=69, phase_2=128, phase_3=198, phase_4=73, phase_5=55,
                pending_table=54, pending_hair=1)


def check(condition, where, message):
    if not condition:
        raise ValueError(f"{where}: {message}")


def boolean(value, where):
    check(value in ("True", "False"), where, f"invalid boolean {value!r}")
    return value == "True"


def eligible(look):
    where = (look["key"], look["outfit"])
    check(look["screen"] in SCREENS, where, f"unknown screen {look['screen']!r}")
    check(look["evidence"] in EVIDENCE, where, f"unknown evidence {look['evidence']!r}")
    return look["screen"] in ACCEPT and look["evidence"] != "differs"


def phase(stage, unrestricted):
    if stage == "1":
        return 1 if unrestricted else 2
    return {"3": 3, "2": 4, "4": 5}[stage]


def rows(path):
    with path.open(encoding="utf-8-sig", newline="") as stream:
        reader = csv.DictReader(stream)
        fields = reader.fieldnames or []
        check(fields and len(set(fields)) == len(fields), path, "missing or duplicate headers")
        for row in reader:
            check(None not in row and None not in row.values(), path, f"bad row {reader.line_num}")
            yield row


def models(records, source):
    result = {}
    names = set()
    for row in records:
        key, name = row["key"], row["model"]
        check(re.fullmatch(r"0x[A-F0-9]{16}", key) and name.strip(), source, f"invalid model {key!r}")
        check(key not in result and name not in names, source, f"duplicate model {key} {name}")
        result[key] = row
        names.add(name)
    return result


def same_keys(expected, actual, where):
    if expected != actual:
        raise ValueError(f"{where}: missing {sorted(expected - actual)[:3]}, extra {sorted(actual - expected)[:3]}")


def check_catalogue(db, make_records, key, name, group, oid):
    # Validate the whole shortlisted wardrobe, including excluded and non-preferred looks.
    seen = set()
    preferred_count = 0
    for look in db.looks(key):
        ident = look["outfit_id"]
        where = (key, ident)
        check(look["model_key"] == key and look["model"] == name, where, "wrong SDK model")
        check(ident not in seen and ident in group, where, "duplicate or unassessed SDK outfit")
        seen.add(ident)
        pairs = (look["pairs"] or "").split()
        check(pairs and all(re.fullmatch(r"[0-9A-F]{16}", pair) for pair in pairs), where, "malformed pairs")
        check(look["components"] == str(len(pairs)), where, "component count mismatch")
        parts = [part["pair"] for part in db.components(key, ident, include_all=True)]
        check(parts == pairs, where, "SDK component sequence mismatch")
        if ident == oid:
            expected = dict(model=key, outfit=oid, pairs=["0x" + pair for pair in pairs])
            check(make_records(db, key, outfit=oid) == [expected], where, "SDK preferred record mismatch")
            preferred_count = len(pairs)
    same_keys(group.keys(), seen, f"{key} SDK outfits")
    check(preferred_count, (key, oid), "missing SDK preferred outfit")
    return preferred_count


def validate(shortlist, offline, assessment, outfits, db, make_records):
    candidates = models(shortlist, "Ride-test-shortlist.csv")
    results = models(offline, "Offline-results.csv")
    reviewed = models(assessment, "Model-assessment.csv")
    same_keys(candidates.keys(), results.keys(), "Offline-results.csv")
    same_keys(candidates.keys(), {k for k, r in reviewed.items() if r["tier"] in STAGES},
              "Model-assessment.csv shortlist")

    looks = defaultdict(dict)
    for row in outfits:
        key, oid = row["key"], row["outfit"]
        check(key in reviewed, "Outfit-assessment.csv", f"missing or unknown model key {key!r}")
        if key not in candidates:
            continue
        check(row["model"] == candidates[key]["model"], (key, oid), "wrong assessment model")
        check(re.fullmatch(r"0x[A-F0-9]{8}", oid), key, f"invalid outfit {oid!r}")
        check(oid not in looks[key], (key, oid), "duplicate outfit")
        looks[key][oid] = row

    counts = Counter(models=len(candidates))
    assignments = {}
    for key, candidate in candidates.items():
        result, group = results[key], looks[key]
        oid = candidate["preferred_id"]
        check(candidate["role"].strip(), key, "missing role")
        check(result["model"] == candidate["model"], key, "wrong offline model")
        for field in ("model", "tier", "role", "preferred_id", "preferred_evidence", "exact_readback",
                      "all_looks_pass_screen", "looks"):
            check(candidate[field] == reviewed[key][field], key, f"Model-assessment.csv disagrees on {field}")
        check(oid == result["outfit"] and oid in group, (key, oid), "missing or mismatched preferred outfit")
        check(candidate["looks"] == str(len(group)), key, "outfit count mismatch")
        allowed = {ident for ident, look in group.items() if eligible(look)}
        check(oid in allowed, (key, oid), "excluded preferred outfit")
        prior = group[oid]["evidence"]
        check(prior == result["prior"] == candidate["preferred_evidence"], (key, oid), "preferred evidence mismatch")
        exact, unrestricted = prior in EXACT, len(allowed) == len(group)
        check(boolean(candidate["exact_readback"], key) == exact, key, "exact flag mismatch")
        check(boolean(result["all_outfits_pass"], key) == boolean(candidate["all_looks_pass_screen"], key)
              == unrestricted, key, "all-outfits flag mismatch")
        stage = result["stage"]
        check(candidate["tier"] in STAGES and stage == STAGES[candidate["tier"]][0 if exact else 1],
              key, f"stage {stage!r} disagrees with tier or evidence")
        check(stage != "2" or prior == "table only", key, "expected general table-only look")
        check(result["data_checks"] == "pass" and result["native_passenger_test"] == "not run"
              and candidate["ride_verification"] == "unverified", key, "review status changed")

        try:
            size = check_catalogue(db, make_records, key, candidate["model"], group, oid)
        except KeyError as error:
            raise ValueError(f"{key}: missing SDK key {error}") from error
        check(result["components"] == str(size), (key, oid), "preferred component count mismatch")
        counts["preferred"] += 1
        counts["preferred_pairs"] += size

        number = phase(stage, unrestricted)
        assignments[key] = number
        counts[f"phase_{number}"] += 1
        counts["eligible"] += len(allowed)
        counts["excluded"] += len(group) - len(allowed)
        counts["unrestricted" if unrestricted else "filtered"] += 1
        counts["exact"] += exact
        if number == 5:
            counts["pending_table" if prior == "table only" else "pending_hair"] += 1
    same_keys(candidates.keys(), assignments.keys(), "phase coverage")
    return assignments, counts


def verify_totals(counts):
    drift = [f"{name}={counts[name]} (expected {value})" for name, value in EXPECTED.items()
             if counts[name] != value]
    check(not drift, "catalogue drift", ", ".join(drift))


def load_catalogue(root):
    """Keep validation and export on the same SDK instance and input rows."""
    review = root / "local/passenger-review"
    sys.dont_write_bytecode = True
    sys.path.insert(0, str(root))
    for file in ("sdk/__init__.py", "sdk/wardrobe.py", "sdk/export.py", "sdk/_csv.py"):
        if not (root / file).is_file():
            raise FileNotFoundError(root / file)
    from sdk import Wardrobe
    from sdk.export import make_records
    db = Wardrobe(root / "local/combined")
    shortlist = list(rows(review / "Ride-test-shortlist.csv"))
    outfits = list(rows(review / "Outfit-assessment.csv"))
    assignments, counts = validate(shortlist, rows(review / "offline/Offline-results.csv"),
                                   rows(review / "Model-assessment.csv"), outfits, db, make_records)
    verify_totals(counts)
    return counts, assignments, shortlist, outfits, db, make_records


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("wardrobe", type=Path, help="read-only NPC-Wardrobe checkout with local exports")
    try:
        counts, *_ = load_catalogue(parser.parse_args().wardrobe.resolve())
    except (OSError, ValueError, KeyError, ImportError, csv.Error) as error:
        raise SystemExit(f"Offline validation failed: {error}") from error
    print("PASS offline only", " ".join(f"{key}={counts[key]}" for key in EXPECTED))


if __name__ == "__main__":
    main()
