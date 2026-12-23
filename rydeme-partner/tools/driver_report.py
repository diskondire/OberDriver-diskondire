"""Print a private, read-only report from a closed game's .data directory."""
import argparse
import json
from pathlib import Path


def unique(pairs):
    result = dict(pairs)
    if len(result) != len(pairs):
        raise ValueError("Duplicate key")
    return result


def count(value):
    if type(value) is not int or value < 0:
        raise ValueError("Invalid receipt counter")
    return value


def report(snapshot, partner):
    drivers = snapshot["drivers"]
    if drivers.get("version") != 2:
        raise ValueError("Expected a version 2 snapshot after loading a readable story")
    slots = partner.get("rdyeme_profiles_v1", {})
    result = {"version": 2, "scope": "Stored receipts may span story saves. Never add to career totals."}
    for index, name in enumerate(("Lucia", "Jason"), 1):
        if index == 2 and name not in drivers and not slots.get("created"):
            continue
        row = drivers[name]
        rev = count(slots.get(f"rev{index}", 0))
        if (row["id"], row["name"], row["revision"]) != (index, name, rev) or (index == 2 and not slots.get("created")):
            raise ValueError("Stale profile revision")
        prefix = "" if index == 1 and not rev else f"p{index}_{rev}_"
        total = count(partner.get(prefix+"pro_history_count", {"n": 0})["n"])
        if total > 256:
            raise ValueError("History exceeds VISE key limit")
        completed = tips = fees = 0
        for n in range(1, total+1):
            receipt = partner[prefix+"pro_trip_"+str(n)]
            if receipt["id"] != n:
                raise ValueError("Mismatched receipt")
            if receipt["status"] == "Completed":
                completed += 1
                tips += count(receipt["tip"])
                fees += count(receipt["late"]) + count(receipt["damage"]) + count(receipt.get("fuel", 0))
        result[name] = {**row, "storedReceipts": {"completed": completed, "tipsDollars": tips, "penaltiesDollars": fees}}
    return result


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("data", type=Path)
    args = parser.parse_args()
    try:
        stores = [json.loads((args.data/f"rdyeme_{name}.json").read_bytes(), object_pairs_hook=unique)
                  for name in ("drivers", "partner")]
        print(json.dumps(report(*stores), indent=2, allow_nan=False))
    except (OSError, KeyError, ValueError, TypeError, AttributeError, RecursionError):
        parser.error("Missing, incomplete or incompatible data. Original files unchanged.")
