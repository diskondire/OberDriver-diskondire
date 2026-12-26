"""Recheck the published paired comparisons. Python 3.11, standard library, read-only."""
import argparse
import csv
import math
from pathlib import Path
from random import Random
from types import SimpleNamespace

HERE = Path(__file__).resolve().parent
# Horizontal distance proxies in metres. Each appears twice for the two directions.
LENGTHS = (2915, 805, 2592, 5593, 6482, 6170, 6315, 3036, 556, 2350, 5266,
           6114, 5801, 5948, 3065, 745, 2498, 5547, 6507, 6198, 6331)
CASES = {
    'base': {}, 'quiet': dict(wait=(25, 45)), 'peak': dict(wait=(2, 6), surge=1.5),
    'surge cap': dict(wait=(2, 6), surge=2),
    'short': dict(m=800), 'medium': dict(m=3000), 'long': dict(m=6000),
    'near pickup': dict(m=6000, pickup=300), 'far pickup': dict(m=6000, pickup=3400),
    'fast boarding': dict(dwell=.6), 'slow boarding': dict(dwell=1.8), 'traffic': dict(speed=.8),
    'thin demand': dict(match=.2), 'immediate match': dict(match=1),
    'no returns': dict(dead=1), 'paired': dict(dead=0), 'reliable': dict(fail=0),
    '15% failure': dict(fail=.15), 'no tips': {}, '5% damage fee': {},
    'expense reserve': {}, 'excellent journey': {}, 'shift': {}, '25s window': dict(window=25),
    'best supply': dict(match=1, dead=0, fail=0),
    'thin and slow': dict(match=.2, dwell=1.8, dead=.5, fail=.15),
}


def read(name):
    with (HERE / name).open(encoding='utf-8-sig', newline='') as f:
        return list(csv.DictReader(f))


def draws():
    rng = Random(61055)
    for _ in range(10_000):
        band = rng.randrange(20)
        bounds = (500, 2000) if band < 7 else (2000, 4000) if band < 15 else (4000, 7000)
        yield (LENGTHS[rng.randrange(42) // 2], rng.randint(*bounds), rng.random(),
               rng.triangular(.76, 1.16, 1), rng.triangular(.72, 1.45, 1),
               *(rng.random() for _ in range(7)))


def cash(x):
    return math.floor(x + .5)


def plan(row):
    keys = 'rate party_add match dead fail speed stop exit pace award'.split()
    return SimpleNamespace(**{k: float(row[k]) for k in keys}, van=row['service'] == 'RydeVan',
                           shuttle=row['kind'] == 'Transfer',
                           extra=int(row['pax']) - 1 if row['kind'] == 'Pool' else 0)


def replay(plans, samples, case='base', ordinary_mix=False):
    # A single plan, or a weighted solo, group, two-pickup and three-pickup menu.
    c = CASES[case]
    lo, hi = c.get('wait', (12, 25))
    totals = dict.fromkeys(('wait_s', 'pickup_s', 'boarding_s', 'loaded_s', 'exit_recovery_s',
                            'empty_s', 'gross_offer', 'net_per_attempt', 'total_s'), 0.)
    completed = slower = streak = 0
    fare_total = block_pay = block_time = 0.
    blocks = []
    for i, sample in enumerate(samples, 1):
        m, mixed, approach, traffic, dwell, delay, search, empty, fail, roll, size, kind = sample
        if isinstance(plans, tuple):
            solo, menu = plans
            p = menu[0 if kind < solo else 1 if kind < .9 else 2 if kind < .9 + .1*2/3 else 3]
        else:
            p = plans
        shuttle = p.shuttle
        m = max(500 + 200*p.extra, c.get('m', mixed if ordinary_mix and not shuttle else m))
        # Inverse triangular CDF conditioned on pickup <= paid metres.
        span = 2500 if shuttle else 1750
        bound = min(1, (m-250)/span)
        u = approach * (bound**2/.35 if bound < .35 else 1-(1-bound)**2/.65)
        pickup = c.get('pickup', cash(250 + span*(math.sqrt(.35*u) if u < .35 else 1-math.sqrt(.65*(1-u)))))
        match = c.get('match', p.match) if shuttle else 1
        misses = math.floor(math.log1p(-search)/math.log1p(-match)) if match < 1 else 0
        wait = lo + math.floor(delay*(hi-lo+1)) + 5 + misses*((lo+hi)/2+15)
        speed = p.speed * traffic * c.get('speed', 1)
        approach_s = 8 + pickup/(speed*.9)
        board = p.stop * dwell * c.get('dwell', 1)
        drive = 15 + m/speed + 8*p.extra
        allowance = math.ceil(60+90*pickup/1000) + 30
        expired = approach_s >= allowance + 30
        window = c.get('window', 90)
        timeout = shuttle and board > window
        failed = expired or timeout or fail < (c.get('fail', p.fail) if shuttle else p.fail)
        gross = max(40, cash((24+14*m/1000)*(p.rate*c.get('surge', 1))))
        gross += cash(min(18, max(0, (pickup-500)*.006))) + p.party_add
        fare = tip = bonus = back = return_s = 0
        if failed:
            streak = 0
            drive = 0
            approach_s = min(approach_s, allowance+30)
            board = 0 if expired else window if timeout else min(window, 45) if shuttle else 45
            exit_s = 9 if expired else 21
        else:
            completed += 1
            streak += 1
            exit_s = p.exit*dwell
            if shuttle and empty < c.get('dead', p.dead):
                back, return_s = m, 10 + m/speed
            late, damage = approach_s > allowance, case == '5% damage fee'
            fare = gross - cash(gross*10/100)*late - cash(gross*5/100)*damage
            low = damage or drive + board*p.extra/(p.extra+1) > 1.5*(m/p.pace+15)
            slower += low
            chance, bottom, top = (.45, .05, .15) if low else (.75, .10, .25)
            if case != 'no tips' and roll < chance:
                tip = cash(gross*(bottom+(top-bottom)*size))
            if not late and not damage:
                bonus = p.award
                if case == 'excellent journey' and drive <= math.ceil(30+65*m/1000):
                    bonus += cash(fare*.10)
            if case == 'shift':
                bonus += {5: 50, 10: 150}.get(streak, 0)
        cost = 0
        if case == 'expense reserve':
            cost = (pickup + (0 if failed else m) + back) * (1 if p.van else 1.75 if shuttle else .5)/1000
        pay = fare+tip+bonus-cost
        times = (wait, approach_s, board, drive, exit_s, return_s)
        seconds = sum(times)
        for k, value in zip(totals, (*times, gross, pay, seconds), strict=True):
            totals[k] += value
        fare_total += fare-cost
        block_time += seconds
        block_pay += pay
        if i % 20 == 0:
            blocks.append(block_pay*60/block_time)
            block_time = block_pay = 0.
            streak = 0
    blocks.sort()
    result = {k: v/len(samples) for k, v in totals.items()}
    result.update(net_per_min=60*totals['net_per_attempt']/totals['total_s'],
                  base_net_per_min=60*fare_total/totals['total_s'], success_pct=100*completed/len(samples),
                  p10_block=blocks[49], p90_block=blocks[449], below_5_pct=100*slower/max(1, completed))
    return result


def check(row, field, actual):
    if round(actual, 4) != float(row[field]):
        raise ValueError(f"{row.get('service', row.get('case'))} {field}: {actual} vs {row[field]}")


def main(full):
    rows, stress = read('comparison.csv'), read('sensitivity.csv')
    samples = list(draws())
    plans = {(r['service'], r['pax'], r['plan']): plan(r) for r in rows if r['kind'] != 'Mixed'}
    for name, solo in [('RydeXL', .30), ('RydeGo', .65)]:
        picks = [(name, '1'), (name+' Group', '3'), ('RydePool / '+name, '2'), ('RydePool / '+name, '3')]
        plans[name+' mix', 'mix', 'current'] = solo, [plans[s, n, 'current'] for s, n in picks]
    if len(plans) != 62 or len(rows) != 62 or [r['case'] for r in stress] != list(CASES):
        raise ValueError('Incomplete comparison')
    reference = replay(plans['RydeXL Group', '3', 'current'], samples)['net_per_min']
    for row in rows:
        p = plans[row['service'], row['pax'], row['plan']]
        stats = replay(p, samples)
        rate = stats['net_per_min']
        gap = (reference-rate)*stats['total_s']/60/(stats['success_pct']/100)
        mixed = rate if row['kind'] == 'Transfer' else replay(p, samples, ordinary_mix=True)['net_per_min']
        stats.update(n=len(samples), xl_group_pct=100*rate/reference, to_xl_per_success=gap,
                     mix_km_net_per_min=mixed)
        for k, v in stats.items():
            check(row, k, v)
        if row['plan'] == 'capped':
            print(f"{row['service']} {row['pax']}   ${rate:.2f}/min   parity gap ${gap:.2f}/success")
    print('62 comparisons verified for matched and alternate distances.')
    if full:
        columns = {'Go': ('RydeGo', '1'), 'XL3': ('RydeXL Group', '3'),
                   'PlusXL3': ('RydePlus XL Group', '3'), 'Black': ('RydeBlack', '1')}
        controls = {k: plans[s, n, 'current'] for k, (s, n) in columns.items()}
        for prefix, option in [('', 'capped'), ('return_', 'return match'),
                               ('award_', 'completion'), ('both_', 'return + pace')]:
            for n in range(4, 9):
                vehicle = 'RydeVan' if n < 6 else 'RydeBus'
                controls[prefix+vehicle[4]+str(n)] = plans[vehicle, str(n), option]
        for row in stress:
            for col, p in controls.items():
                stats = replay(p, samples, row['case'])
                check(row, col, stats['net_per_min'])
                if col[0] in 'VB' and col[1:].isdigit():
                    check(row, 'success_pct_'+col, stats['success_pct'])
        print('26 cases verified across 24 rate columns and five completion columns.')


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('--full', action='store_true', help='Also check all sensitivity cases.')
    main(cli.parse_args().full)
