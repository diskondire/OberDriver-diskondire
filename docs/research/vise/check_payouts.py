"""Cross-check the published offline payout counts. No game or VM dependencies."""

import csv
from pathlib import Path

PATHS = ("cash", "swap", "guard")
CASES = tuple(f"O{n:02}" for n in range(1, 17))


def load(file):
    with file.open(encoding="utf-8-sig", newline="") as stream:
        reader = csv.DictReader(stream)
        columns = ["case", "path", "variants", "runs", "pass", "early_only", "other_flags"]
        if reader.fieldnames != columns:
            raise ValueError("Unexpected columns")
        result = {}
        for row in reader:
            key = row["case"], row["path"]
            if None in row or key in result:
                raise ValueError(f"Malformed or duplicate row {key}")
            variants, runs, passed, early, other = (int(row[k]) for k in columns[2:])
            if min(passed, early, other) < 0 or not 0 < variants <= runs:
                raise ValueError(f"Invalid count in {key}")
            if passed + early + other != runs:
                raise ValueError(f"Unbalanced outcomes in {key}")
            result[key] = variants, runs, passed, early, other
    if set(result) != {(c, a) for c in CASES for a in PATHS}:
        raise ValueError("Expected one row per case and path")
    for case in CASES:
        if len({result[case, arm][:2] for arm in PATHS}) != 1:
            raise ValueError(f"Unequal population in {case}")
    return result


def main():
    data = load(Path(__file__).with_name("payout-cases.csv"))
    print("path  variants runs pass early_only other_flags affected_cases")
    for arm in PATHS:
        rows = [data[c, arm] for c in CASES]
        affected = sum(passed < runs for _, runs, passed, _, _ in rows)
        print(arm, *map(sum, zip(*rows)), affected)


if __name__ == "__main__":
    main()
