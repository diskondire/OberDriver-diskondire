"""Recalculate the matched Diamond point estimates from diamond.csv. Python 3.8+."""
import csv
from collections import Counter
from pathlib import Path


def read():
    data = {}
    with Path(__file__).with_name("diamond.csv").open(encoding="ascii", newline="") as f:
        for row in csv.DictReader(f):
            model, case, arm = (row.pop(k) for k in ("model", "case", "arm"))
            key = model, case, arm
            assert key not in data and arm in ("C3", "D2", "C2", "D3")
            v = Counter({k: float(x) for k, x in row.items()})
            assert 0 <= v["cover"] <= v["cancel"] <= v["offers"]
            assert 0 <= v["passUse"] <= min(v["declinedTotal"], 7 * v["n"])
            assert not v["passUse"] or arm.startswith("D")
            assert not v["third"] or arm.endswith("3")
            assert v["cash"] >= v["streak"] >= 0 and v["sec"] > 0
            assert v["rating"] <= 5 * v["n"] and v["high"] <= v["offers"]
            data[key] = v
    # Only identical scenarios with distinct seed sets are combined.
    for case in ("base", "oneDay", "adaptive", "frequent", "edge", "edgeStress"):
        arms = ("C2", "C3", "D2", "D3") if case == "base" else ("C3", "D2")
        for arm in arms:
            data["combined", case, arm] = data["offers", case, arm] + data["replica", case, arm]
    return data


def rate(v):
    return 60 * v["cash"] / v["sec"]


def change(a, b):
    return 100 * (rate(b) / rate(a) - 1)


def main():
    data = read()
    print("Model      Case         Arm    n    $/min   Stars    Wait    High   Black  Covered")
    for model, case, arm in sorted(data):
        if model == "choice":
            continue
        v = data[model, case, arm]
        n, offers = v["n"], v["offers"]
        pct = 100 * v["cover"] / v["cancel"] if v["cancel"] else None
        label = "-" if pct is None else f"{pct:.2f}%"
        print(f"{model:10} {case:12} {arm:3} {n:4.0f} {rate(v):8.4f} {v['rating']/n:7.4f} "
              f"{v['wait']/offers:7.3f} {100*v['high']/offers:6.2f}% "
              f"{100*v['black']/offers:6.2f}% {label:>8}")
    c2, c3, d2, d3 = (data["combined", "base", a] for a in ("C2", "C3", "D2", "D3"))
    for x, y in ((c2, d2), (c3, d3)):
        assert all(x[k] == y[k] for k in x if k not in ("cash", "passUse", "streak"))
        assert y["cash"] - x["cash"] == y["streak"] - x["streak"]
    assert c3["n"] == d2["n"] == 512 and c3["cover"] - d2["cover"] == 17
    print(f"Base D2 vs C3 {change(c3, d2):+.3f}% per minute, "
          f"${(d2['streak']-c3['streak'])/512:.2f} streak difference per week")
    for arm, sunday, monday in (("D2", 4, 4), ("C3", 6, 5)):
        for case, count in (("sunday", sunday), ("monTue", monday), ("idle", 5)):
            v = data["time", case, arm]
            assert v["cover"] == count * v["n"] and v["done"] == v["cash"] == 0
    for k in (5, 10):
        v = data["choice", "pass" + str(k), "D2"]
        intact = data["choice", "intact" + str(k), "D2"]
        assert v["streak"] == intact["streak"] and v["done"] == intact["done"]
    for style in ("any", "milestone"):
        gains, gaps = [], []
        for length in ("30", "60"):
            direct = data["choice", "all" + length, "D2"]
            for cut in (10, 15, 20, 25, 30):
                key = style + length + "x" + str(cut)
                d, c = (data["choice", key, a] for a in ("D2", "C3"))
                assert d["n"] == c["n"] == direct["n"] == 1024
                gains.append((change(direct, d), key))
                gaps.append((change(c, d), key))
        gain, title = max(gains)
        gap, code = max(gaps)
        print(f"{title} best observed D2 vs accepting all {gain:+.3f}%")
        print(f"{code} largest D2 vs C3 gap {gap:+.3f}%")
    print("Aggregate checks passed.")


if __name__ == "__main__":
    main()
