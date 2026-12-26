"""Recalculate the published daily membership comparisons with Python 3.8+."""
import csv
from math import sqrt
from pathlib import Path


def hourly(row):
    return 3600 * row["payout"] / row["active_seconds"]


def coverage(row):
    return 100 * row["waived"] / row["early"] if row["early"] else None


def main():
    with Path(__file__).with_name("daily.csv").open(encoding="utf-8", newline="") as stream:
        rows = list(csv.DictReader(stream))

    values = {}
    controls = {}
    print("Scenario        Policy       N     Hours  Paid/hour  Rating  Covered    Hourly change [95% interval]")
    for row in rows:
        case, policy = row.pop("scenario"), row.pop("policy")
        r = {k: float(v) for k, v in row.items() if v}
        n = r["n"]
        base = controls.setdefault(case, r)
        assert n == base["n"] and n > 1 and r["active_seconds"] > 0
        assert 0 <= r["waived"] <= r["early"] <= r["offers"]
        assert r["charged"] >= r["early"] - r["waived"]
        assert 0 <= r["streak_payout"] <= r["payout"]
        if case in ("career", "careerStress"):
            assert r["completed"] == 150 * n and r["decline_passes"] == 0
        if case == "emptyReset":
            assert r["early"] == 35 * n and r["completed"] == r["payout"] == 0
        change = ""
        if base is not r and hourly(base):
            pct = 100 * (hourly(r) / hourly(base) - 1)
            half = 1.96 * sqrt(r["paired_ss"] / (n * (n - 1)))
            change = f"{pct:+.3f}% [{pct-half:+.3f}, {pct+half:+.3f}]"
        covered = "-" if coverage(r) is None else f"{coverage(r):.1f}%"
        print(f"{case:15} {policy:10} {n:5.0f} {r['active_seconds']/n/3600:8.3f} "
              f"{hourly(r):10.2f} {r['rating_sum']/n:7.3f} {covered:>8}    {change}")
        assert (case, policy) not in values
        values[case, policy] = r

    print("\nDedicated decline versus three shared uses")
    for case in ("diamond", "heavy"):
        alt, old = values[case, "Reserved"], values[case, "Proposed"]
        print(f"{case:12} {hourly(alt)-hourly(old):+.2f} dollars/hour, "
              f"{coverage(alt)-coverage(old):+.2f} percentage points covered")
    print("\nAgainst declining low-value offers")
    baseline = hourly(values["declineCheap", "Proposed"])
    for case in ("useThenDecline", "cancelCheap"):
        print(f"{case:15} {100*(hourly(values[case, 'Proposed'])/baseline-1):+.2f}% hourly")


if __name__ == "__main__":
    main()
