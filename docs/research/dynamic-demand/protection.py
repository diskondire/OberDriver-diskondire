"""Check protected-search aggregates using Python 3.11 or later. No simulator imports."""
import csv
from pathlib import Path

with Path(__file__).with_suffix('.csv').open(newline='', encoding='utf-8') as f:
    rows = list(csv.DictReader(f))

if not __debug__:
    raise RuntimeError('Run with assertions enabled')

by_key = {(r['design'], r['arm'], r['profile'], r['strategy']): r for r in rows}
assert len(rows) == len(by_key) == 132


def rate(r):
    return 100 * int(r['empty6']) / int(r['windows6'])


evaluations = 0
for (design, arm, scope, policy), row in by_key.items():
    assert scope in ('all', 'Restricted') and arm in ('Balanced', 'Static')
    n = int(row['tries'])
    shown = int(row['offers'])
    assert n == 24 * int(row['sessions']) and shown <= n
    assert 0 <= int(row['empty6']) <= int(row['windows6']) <= shown
    assert 0 <= int(row['empty6']) <= int(row['guard_misses']) <= int(row['guards']) <= n
    assert 0 <= int(row['dest_misses']) <= int(row['guard_misses'])
    assert 0 <= float(row['mean_probes']) <= int(row['max_probes']) <= 36
    value = rate(row)
    change = value - rate(by_key[design, arm, scope, 'Control'])
    assert abs(value - float(row['gap_pct'])) < 1e-6
    assert abs(change - float(row['change_pp'])) < 1e-6
    assert 0 <= float(row['low_pct']) <= float(row['high_pct']) <= 100
    assert float(row['change_low_pp']) <= float(row['change_high_pp'])
    if '+' in policy:
        # This is a recombination, with no additional evaluated opportunities.
        assert scope == 'all'
        alt = policy.split('+')[1]
        for col in ('tries', 'sessions', 'offers', 'empty6', 'windows6', 'guards', 'guard_misses', 'dest_misses'):
            total = int(by_key[design, arm, 'all', 'Reserve1'][col])
            old = int(by_key[design, arm, 'Restricted', 'Reserve1'][col])
            new = int(by_key[design, arm, 'Restricted', alt][col])
            assert int(row[col]) == total - old + new
    elif scope == 'all' or policy.startswith('Local') or design in ('holdout', 'confirm') or policy == 'Advance':
        evaluations += n

assert evaluations == 1378944
print(f'{len(rows)} aggregates checked, {evaluations:,} simulated policy evaluations')
for design in ('archived', 'unseen', 'shifts', 'normal', 'extreme', 'holdout', 'confirm'):
    scope = 'Restricted' if design in ('holdout', 'confirm') else 'all'
    last = 'Advance' if scope == 'Restricted' else 'Reserve1+Advance'
    for arm in ('Balanced', 'Static'):
        values = [rate(by_key[design, arm, scope, name]) for name in ('Control', 'Reserve1', last)]
        print(design, scope, arm, *(f'{x:.4f}%' for x in values))
