"""Recompute descriptive comparisons from seven public rows. Python 3, no game files."""

import csv
from pathlib import Path


def load(path):
    rows = {}
    with path.open(encoding="utf-8", newline="") as source:
        for row in csv.DictReader(source):
            key = row.pop("grid"), row.pop("arm")
            # Empty alignment cells are unmeasured. Preserve measured zeros.
            r = {name: int(value) for name, value in row.items() if value != ""}
            if key in rows or r["tries"] != 24 * r["sessions"]:
                raise ValueError(f"Duplicate or inconsistent grid row {key}")
            if not (0 < r["offers"] <= r["tries"] and 0 < r["base"] <= r["quote"]
                    and 0 <= r["absent"] <= r["sessions"]
                    and 0 <= r["standard"] <= r["offers"]
                    and 0 <= r.get("aligned", 0) <= r["contextual"] <= r["offers"]
                    and 0 <= r["immediate"] <= min(r["guards"], r["standard"])
                    and r["guards"] <= r["tries"]
                    and 0 < r["windows10"] and 0 <= r["empty6"] <= r["windows6"] <= r["offers"]
                    and 0 <= r["empty10"] <= r["windows10"] <= r["windows6"]):
                raise ValueError(f"Inconsistent counts or quote totals for {key}")
            rows[key] = r
    return rows


def change(value, reference):
    return 100 * (value / reference - 1)


def main():
    rows = load(Path(__file__).with_name("aggregates.csv"))
    print("Grid   Policy    Fill%   Std%  Absent   Gap6%  Gap10%  Mean_m  P90_m   Quote  Uplift%")
    for (grid, arm), r in rows.items():
        n = r["offers"]
        print(f"{grid:6} {arm:8} {100*n/r['tries']:6.2f} {100*r['standard']/n:6.2f}"
              f" {r['absent']:7} {100*r['empty6']/r['windows6']:7.4f}"
              f" {100*r['empty10']/r['windows10']:7.2f} {r['pickup_m']/n:7.1f}"
              f" {r['p90_m']:6} {r['quote']/n:7.2f} {change(r['quote'], r['base']):8.2f}")

    for grid in ("main", "detour"):
        b, c = rows[grid, "Balanced"], rows[grid, "Current"]
        if b["tries"] != c["tries"]:
            raise ValueError(f"Unequal exposure on {grid}")
        print(f"{grid} Balanced vs Current")
        for field, label in (("pickup_m", "pickup distance"), ("quote", "quote")):
            delta = change(b[field] / b["offers"], c[field] / c["offers"])
            print(f"  Mean {label} {delta:+.2f}%")
        print(f"  P90 distance {change(b['p90_m'], c['p90_m']):+.2f}%")
        print(f"  Protected searches missing Standard {b['guards']-b['immediate']} / {b['guards']}")

    print("Main grid activity matches by denominator")
    for arm in ("Current", "Static", "Balanced"):
        r = rows["main", arm]
        print(f"  {arm:8} {100*r['aligned']/r['contextual']:.2f}% of contextual rules,"
              f" {100*r['aligned']/r['offers']:.2f}% of all offers")


if __name__ == "__main__":
    main()
