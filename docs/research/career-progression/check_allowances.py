"""Check the public cancellation aggregates and independently evaluate reset timing."""
from csv import DictReader
from math import comb, isclose
from pathlib import Path

# Daily limit, weekly limit
CAP = {"Bronze": (0, 0), "Silver": (1, 1), "Gold": (1, 2),
       "Platinum": (2, 3), "Diamond": (3, 5)}


def coverage(n, cap, p=0.095):
    """Expected protected cancellations divided by expected voluntary cancellations."""
    protected = sum(min(k, cap) * comb(n, k) * p**k * (1-p)**(n-k) for k in range(n+1))
    return 100 * protected / (n * p)


def check(test, message):
    if not test:
        raise ValueError(message)


def main():
    with Path(__file__).with_name("allowances.csv").open(encoding="utf8", newline="") as f:
        rows = list(DictReader(f))
    idx = {}
    for row in rows:
        key = row["scenario"], row["tier"], row["policy"]
        check(key not in idx, key)
        idx[key] = row
        duty = float(row["pooledMinutes"])
        check(isclose(int(row["pooledPay"]) / duty, float(row["epm"]), abs_tol=1e-6), key)
        fraction = 100 * int(row["shielded"]) / int(row["voluntary"])
        check(isclose(fraction, float(row["protectionPct"]), abs_tol=1e-6), key)
        check(0 <= fraction <= 100 and int(row["completed"]) <= int(row["offers"]), key)
        if key[0] != "career":
            day, week = CAP[key[1]]
            days = {"oneDay": 1, "twoDays": 2}.get(key[0], 7)
            limit = day * days if key[2] == "daily" else week
            check(int(row["shielded"]) <= limit * int(row["n"]), key)
    for (case, tier, policy), a in idx.items():
        b = idx[case, tier, "daily" if policy == "weekly" else "weekly"]
        check(a["offers"] == b["offers"] and a["n"] == b["n"], case)
        if case != "adaptive":
            check(a["voluntary"] == b["voluntary"], case)
        if case == "steady" or (tier == "Bronze" and case != "career"):
            for field in ("epm", "avgEndRating", "highPct", "avgWaitSec", "premiumPct"):
                check(a[field] == b[field], (case, tier, field))
    print("Validated groups, paths and offer observations:",
          len(rows), sum(int(r["n"]) for r in rows), sum(int(r["offers"]) for r in rows))
    print("Expected coverage at 12 offers/day and p=0.095. First day daily exceeds weekly.")
    for tier, (day, week) in CAP.items():
        first = next((d for d in range(1, 8)
                      if coverage(12, day) > coverage(12*d, week) + 1e-8), "-")
        print(f"{tier:9} daily {coverage(12, day):6.2f}% weekly {coverage(84, week):6.2f}% day {first}")
    for case, tier in [("base", t) for t in CAP] + [("career", "Bronze")]:
        a, b = (idx[case, tier, x] for x in ("weekly", "daily"))
        delta = float(b["epm"]) - float(a["epm"])
        print(f"{case:7} {tier:9} daily minus weekly earnings/min {delta:+.4f}")


if __name__ == "__main__":
    main()
