"""Check the published aggregate Strict comparison with Python 3, offline."""

import csv
from pathlib import Path


def read_counts():
    rows = {}
    with Path(__file__).with_name("strict-counts.csv").open(encoding="utf-8-sig", newline="") as stream:
        for row in csv.DictReader(stream):
            key = row.pop("schedule"), row.pop("policy_version")
            counts = {name: int(value) for name, value in row.items()}
            if key in rows or min(counts.values()) < 0:
                raise ValueError(f"Duplicate or negative row {key}")
            if not (counts["strong"] <= counts["permissive"] <= counts["seats"]
                    and counts["life_vest"] <= counts["equipment"] <= counts["seats"]
                    and counts["models_seen"] <= (521 if key[1] == "baseline" else 462)
                    and counts["repeated"] <= counts["seats"]
                    and counts["work_uniform"] <= counts["seats"]):
                raise ValueError(f"Inconsistent counts {key}")
            rows[key] = counts
    return rows


def main():
    rows = read_counts()
    versions = ("baseline", "revised")
    schedules = {"balanced": (100, 116779), "weighted": (100, 90777), "weighted_long": (500, 90777)}
    if set(rows) != {(s, v) for s in schedules for v in versions}:
        raise ValueError("Expected three paired workloads")
    for (schedule, version), row in rows.items():
        if row["bookings"] != 60000 or (row["session_size"], row["seats"]) != schedules[schedule]:
            raise ValueError(f"Unexpected workload {schedule} {version}")
        if version == "revised" and row["equipment"]:
            raise ValueError(f"Equipment hold violated in {schedule}")

    # Add seats and events across the two main halves. Never sum unique model counts
    # or treat the longer replay of the weighted half as additional observations.
    for version in versions:
        rows["combined", version] = {
            name: rows["balanced", version][name] + rows["weighted", version][name]
            for name in ("seats", "strong", "permissive", "repeated")
        }
    for schedule in ("combined", *schedules):
        before, after = (rows[schedule, v] for v in versions)
        n = before["seats"]
        print(f"{schedule}  {n:,} seats")
        for name in ("strong", "permissive", "repeated"):
            left, right = before[name], after[name]
            delta = 100 * (right - left) / n
            print(f"  {name:12} {100 * left / n:6.2f}% -> {100 * right / n:6.2f}%  {delta:+.2f} pp")


if __name__ == "__main__":
    main()
