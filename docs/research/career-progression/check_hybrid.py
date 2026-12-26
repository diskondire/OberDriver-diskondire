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
    with Path(__file__).with_name("hybrid.csv").open(encoding="utf8", newline="") as f:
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
        if policy != "hybrid":
            continue
        w, d = (idx[case, tier, p] for p in ("weekly", "daily"))
        check(a["offers"] == w["offers"] == d["offers"], case)
        check(int(a["voluntary"]) == sum(int(a[k]) for k in
              ("shielded", "deniedByDay", "deniedByWeek")), (case, tier))
        if case != "career":
            if case != "adaptive":
                check(a["voluntary"] == w["voluntary"] == d["voluntary"], case)
                check(int(a["shielded"]) <= min(int(w["shielded"]), int(d["shielded"])), case)
            if tier in ("Bronze", "Silver") or case in ("oneDay", "steady"):
                control = d if case == "oneDay" else w
                for key in ("epm", "highPct", "premiumPct", "avgWaitSec", "avgEndRating"):
                    check(a[key] == control[key], (case, tier, key))
    print("Groups, paths, offers", len(rows), sum(int(r["n"]) for r in rows),
          sum(int(r["offers"]) for r in rows))
    for tier, (day, week) in CAP.items():
        # Convolve seven independent days. The state is weekly uses spent.
        states = {0: 1.0}
        for _ in range(7):
            new = {}
            for spent, prob in states.items():
                for k in range(13):
                    used = min(week, spent + min(k, day))
                    mass = comb(12, k) * 0.095**k * 0.905**(12-k)
                    new[used] = new.get(used, 0) + prob * mass
            states = new
        hybrid = 100 * sum(k * p for k, p in states.items()) / (84 * 0.095)
        print(f"{tier:9} expected weekly / hybrid / daily coverage (%) "
              f"{coverage(84, week):.3f} / {hybrid:.3f} / {coverage(12, day):.3f}")


if __name__ == "__main__":
    main()
