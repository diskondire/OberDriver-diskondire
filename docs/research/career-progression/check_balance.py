"""Recalculate published ratios and the independent allowance benchmark. Offline only."""
from csv import DictReader
from math import comb, isclose
from pathlib import Path

ROOT = Path(__file__).resolve().parent
CAPS = dict(Bronze=0, Silver=1, Gold=2, Platinum=3, Diamond=5)


def read(name):
    with (ROOT / name).open(encoding="utf-8", newline="") as stream:
        return list(DictReader(stream))


def coverage(offers, cap, p=0.95 * 0.10):
    """Expected share of voluntary cancellations covered for independent decisions."""
    expected = sum(min(k, cap) * comb(offers, k) * p**k * (1 - p)**(offers - k)
                   for k in range(offers + 1))
    return 100 * expected / (offers * p)


def check(actual, expected):
    if not isclose(float(actual), expected, abs_tol=0.00001):
        raise ValueError((actual, expected))


def main():
    rows = read("balance.csv")
    rates = {}
    for row in rows:
        key = row["scenario"], row["startingTier"], row["policy"]
        if key in rates:
            raise ValueError(key)
        rates[key] = float(row["totalPerPath"]) / float(row["minutesPerPath"])
        check(row["epm"], rates[key])
        check(row["protectionPct"], 100 * int(row["protected"]) / int(row["voluntary"]))
        for group in ("Lite Go XL Plus PlusXL Black", "solo group pool"):
            check(sum(float(row[k + "Pct"]) for k in group.split()), 100)
    choices = read("purposes.csv")
    for row in choices:
        check(row["pointChange"], float(row["focusedPct"]) - float(row["baselinePct"]))
        check(row["delta"], float(row["finishEpm"]) - float(row["startEpm"]))
    print("Checked", len(rows), "aggregate rows and", len(choices), "purpose comparisons")
    print("Tier       Expected weekly / daily / pooled 7x     Daily minus weekly $/min")
    for tier, cap in CAPS.items():
        delta = rates["base", tier, "daily"] - rates["base", tier, "weekly"]
        print(f"{tier:10} {coverage(84, cap):7.2f}% {coverage(12, cap):7.2f}% "
              f"{coverage(84, 7 * cap):7.2f}% {delta:+19.3f}")
    career = [rates["career", "Bronze", policy] for policy in ("weekly", "daily")]
    print(f"Career daily relative to weekly {100 * (career[1] / career[0] - 1):+.3f}%")


if __name__ == "__main__":
    main()
