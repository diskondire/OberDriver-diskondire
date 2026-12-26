"""Compare moving driver aggregates using only the adjacent CSV and Python 3."""

import csv
from pathlib import Path


def percent(x, total):
    return f"{100*x/total:.2f}%" if total else "n/a"


def load():
    studies = {}
    with Path(__file__).with_name("moving.csv").open(encoding="utf-8", newline="") as f:
        for row in csv.DictReader(f):
            study, name = row.pop("study"), row.pop("policy")
            group = studies.setdefault(study, {})
            r = {key: int(value) for key, value in row.items()}
            if (name in group or min(r.values()) < 0 or r["tries"] != 24*r["sessions"]
                    or not 0 < r["offers"] <= r["tries"]
                    or max(r["no_standard"], r["no_nightlife"], r["no_connection"]) > r["sessions"]
                    or r["standard"] > r["offers"] or r["longest_gap"] > 24
                    or not r["matched"] <= r["contextual"] <= r["offers"]
                    or not r["failed"] <= r["guards"] <= r["tries"]
                    or not r["empty6"] <= r["windows6"] <= r["offers"]
                    or not r["empty10"] <= r["windows10"] <= r["windows6"]
                    or not r["useful_alert"] <= r["near_alert"] <= r["alerts"] <= r["tries"]
                    or not r["useful_place"] <= r["place_alerts"] <= r["tries"]
                    or not r["near_full"] <= r["full"] <= r["tries"]
                    or not r["near_place"] <= r["place"] <= r["tries"]):
                raise ValueError(f"Unexpected counts for {study} {name}")
            group[name] = r
    for study, group in studies.items():
        if set(group) != {"Current", "Static", "Balanced"} or len({r["tries"] for r in group.values()}) != 1:
            raise ValueError(f"Unmatched exposure in {study}")
    return studies


def main():
    for study, group in load().items():
        print(study)
        print("Policy      Mean m  P90 m   Std share  Sessions missing Standard  Aligned   Useful/alerts")
        for name, r in group.items():
            print(f"{name:9} {r['metres']/r['offers']:8.1f} {r['p90_m']:6}"
                  f" {percent(r['standard'], r['offers']):>10}"
                  f" {r['no_standard']:13} / {r['sessions']:<10}"
                  f" {percent(r['matched'], r['contextual']):>8}"
                  f" {r['useful_alert']:7} / {r['alerts']}")
        b = group["Balanced"]
        for name in ("Current", "Static"):
            r = group[name]
            change = (b["metres"]/b["offers"]) / (r["metres"]/r["offers"]) - 1
            alignment = b["matched"]/b["contextual"] - r["matched"]/r["contextual"]
            print(f"  Balanced vs {name}   pickup {change:+.2%}, alignment {100*alignment:+.2f} pp")
        print("  Balanced nearby at dispatch   full", percent(b["near_full"], b["full"]),
              "  location only", percent(b["near_place"], b["place"]))
        print("  Balanced useful among alerts  full", percent(b["useful_alert"], b["alerts"]),
              "  location only", percent(b["useful_place"], b["place_alerts"]))


if __name__ == "__main__":
    main()
