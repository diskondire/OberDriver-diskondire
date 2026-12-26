"""Check aggregate rates and exact fixed-tier coverage. Python 3.8+."""
import csv
from collections import defaultdict
from math import isclose
from pathlib import Path

TIERS = [("Bronze", 0, 0), ("Silver", 1, 1), ("Gold", 1, 2),
         ("Platinum", 2, 3), ("Diamond", 2, 5)]


def coverage(day_limit, week_limit, days, quit_rate, offers=12, gap=False):
    """Percent of voluntary cancellations covered within one game week."""
    # 5% decline first. Model every other outcome as cancellation or completion.
    cancel = 0.95 * quit_rate
    states = {(0, 0, False): 1.0}
    for day in range(days):
        start = defaultdict(float)
        for (spent, today, blocked), mass in states.items():
            start[spent, 0, blocked] += mass
        states = start
        for _ in range(offers):
            nxt = defaultdict(float)
            for (spent, today, blocked), mass in states.items():
                nxt[spent, today, blocked] += 0.05 * mass
                nxt[spent, today, False] += (0.95 - cancel) * mass
                if not blocked and spent < week_limit and today < day_limit:
                    nxt[spent + 1, today + 1, gap] += cancel * mass
                else:
                    nxt[spent, today, blocked] += cancel * mass
            states = nxt
    assert isclose(sum(states.values()), 1.0)
    expected = sum(k[0] * mass for k, mass in states.items())
    return 100 * expected / (days * offers * cancel)


def check_results():
    """Recompute pooled point estimates from per-driver means."""
    rows = {}
    with Path(__file__).with_name("periods.csv").open(encoding="ascii", newline="") as src:
        for r in csv.DictReader(src):
            key = r["model"], r["case"], r["arm"]
            assert key not in rows and int(r["n"]) > 0
            v = {k: float(x) for k, x in r.items() if k not in ("model", "case", "arm")}
            assert 0 <= v["waived"] <= v["eligible"]
            assert 0 <= v["seconds_to_150"] <= v["seconds"] and v["seconds"] > 0
            v["hourly"] = 3600 * v["cash"] / v["seconds"]
            rows[key] = v
    print("Model   Case       Policy     Pay/hour   Covered   Hours to 150")
    for key, v in rows.items():
        model, case, arm = key
        if case in ("career", "diamond", "heavy", "base", "growth"):
            cover = 100 * v["waived"] / v["eligible"]
            hours = f'{v["seconds_to_150"]/3600:.3f}' if v["seconds_to_150"] else "-"
            print(f"{model:7} {case:10} {arm:10} {v['hourly']:8.2f} {cover:8.2f}% {hours:9}")
    for arm, sunday, week in [("Daily", 4, 14), ("WeekD", 10, 5), ("Hybrid", 4, 5)]:
        assert rows["time", "sunday", arm]["waived"] == sunday
        idle = rows["time", "idle", arm]
        assert idle["waived"] == week and idle["cash"] == idle["completed"] == 0
    assert rows["time", "spendThenPass", "Hybrid"]["passes"] == 7
    for case in ("diamond", "immediate", "longAny"):
        base = rows["time", case, "WeekNo"]
        for arm in ("WeekD", "WeekPass"):
            v = rows["time", case, arm]
            for k in ("seconds", "completed", "waived", "eligible", "stars"):
                assert v[k] == base[k]
            assert isclose(v["cash"] - base["cash"], v["streak_cash"] - base["streak_cash"],
                           abs_tol=0.000003)
            print(f"{case} {arm} vs WeekNo: {100 * (v['hourly']/base['hourly'] - 1):+.3f}%")
    print(f"Checked {len(rows)} rows.\n")


def main():
    check_results()
    print("Days  Cancel  Tier          Daily  Weekly  Both  Both+gap")
    for days in (1, 3, 7):
        for q in (0.03, 0.10, 0.25):
            for name, d, w in TIERS:
                daily = coverage(d, d * days, days, q)
                weekly = coverage(w, w, days, q)
                both = coverage(d, w, days, q)
                gap = coverage(d, w, days, q, gap=True)
                assert 0 <= gap <= both + 1e-8 <= min(daily, weekly) + 2e-8
                if name == "Silver":
                    # One daily use covers the first cancellation that day.
                    p = 0.95 * q
                    assert isclose(daily, 100 * (1 - (1 - p)**12) / (12 * p))
                print(f"{days:4}  {q:6.0%}  {name:10} {daily:7.2f} {weekly:7.2f} "
                      f"{both:6.2f} {gap:8.2f}")


if __name__ == "__main__":
    main()
