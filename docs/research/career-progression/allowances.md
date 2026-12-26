# Smaller daily versus weekly cancellation protection

[Career & Progression](README.md) · [Earlier larger daily control](balance.md) · [Aggregates](allowances.csv) · [Arithmetic check](check_allowances.py)

**26 December 2026 · v0.5.6 discussion only.** The experiment uses historical `testing/v0.5.5-dev.14` at [`975a1103502b9b006243120f53b14f5d8d2e96c8`](https://github.com/diskondire/RydeME-Partner/commit/975a1103502b9b006243120f53b14f5d8d2e96c8). It retains the earlier Career fixture to isolate the change in limits. Only the shared [Perks architecture](../../ai/0.5.6-perks-integration.md) is accepted. No cancellation amount or reset policy has owner approval.

**Recommendation.** Test weekly first if consecutive promotions should each improve the allowance and frequent cancellations should still affect ratings. Smaller daily allowances suit frequent drivers who need help keeping rating-gated services. In 21-day careers the smaller daily plan lifted High Priority offers from 6.85% to 18.51% and earnings by 0.33%. Both reached Diamond at a median 178 offers.

## Which question this answers

This follow-up borrows only the **0 / 1 / 1 / 2 / 3 daily cancellation limits** from the [membership comparison](../membership/README.md). The weekly plan retains **0 / 1 / 2 / 3 / 5**. It replaces the earlier experiment’s daily limits while preserving that report. A seven-day player can receive up to 0 / 7 / 7 / 14 / 21 daily uses across the week. Silver and Gold have the same daily cap.

The first voluntary pre-boarding cancellations consume available protection. A protected event skips the review, breaks the streak, pays zero and adds no ride. Declines, automatic timeouts and safety events spend nothing. Reset daily or on the in-game Monday without rollover. Promotions retain usage. Neither arm protects a decline. Both retain current Pool weighting, the proposed post-clearance holds of 60 / 54 / 48 / 42 / 36 seconds, qualifying Diamond grace of 40 seconds and its Business preference of 2× ordinary weight.

## Matched offline results

Each pair reads **weekly → daily**. Each policy has 256 matched seeds per fixed tier. A week has 84 offers with an eligible Premium XL, all available services, Group and Pool on, Any length, 4.60 starting rating, 5% decline and 10% voluntary cancellation among acceptances. Protection is a share of voluntary cancellations. High Priority and service shares use all offered jobs. Earnings are pooled in-game dollars per simulated active minute.

| Tier | Limit per reset | Protected | End rating | High Priority offers | Earnings/min |
| --- | ---: | ---: | ---: | ---: | ---: |
| **Bronze** | 0 → 0 | 0.0% → 0.0% | 4.519 → 4.519 | 3.54% → 3.54% | $26.400 → $26.400 |
| **Silver** | 1 → 1 | 12.5% → 59.2% | 4.575 → 4.694 | 5.30% → 12.57% | $26.455 → $26.565 |
| **Gold** | 2 → 1 | 25.0% → 59.2% | 4.609 → 4.678 | 0.77% → 1.45% | $26.656 → $26.683 |
| **Platinum** | 3 → 2 | 37.4% → 86.0% | 4.627 → 4.696 | 0.00% → 0.00% | $29.751 → $29.753 |
| **Diamond** | 5 → 3 | 60.9% → 96.1% | 4.648 → 4.681 | 0.00% → 0.00% | $29.864 → $29.864 |

| Tier | Mean dispatch wait | Plus XL eligible | Plus or Plus XL offered | Pool offered | Pickup grace eligible |
| --- | ---: | ---: | ---: | ---: | ---: |
| **Bronze** | 13.47 s → 13.47 s | 100.00% → 100.00% | 17.54% → 17.54% | 11.96% → 11.96% | 62.83% → 62.83% |
| **Silver** | 12.35 s → 12.17 s | 82.45% → 94.99% | 16.83% → 17.33% | 6.14% → 6.10% | 82.45% → 94.99% |
| **Gold** | 11.40 s → 11.39 s | 94.81% → 98.06% | 17.25% → 17.45% | 6.10% → 6.08% | 94.81% → 98.06% |
| **Platinum** | 10.40 s → 10.40 s | 99.80% → 100.00% | 31.48% → 31.50% | 3.91% → 3.91% | 99.80% → 100.00% |
| **Diamond** | 10.34 s → 10.34 s | 100.00% → 100.00% | 31.50% → 31.50% | 3.92% → 3.92% | 100.00% → 100.00% |

- The [dispatch timer L314–330](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/storage/stats.luau#L314-L330) depends on rating. Platinum and Diamond already have zero extra Standard delay. The 4.60 snapshots at those tiers had longer review histories and stayed below 4.80 in the main case. With rating fixed at 4.60 the two policies had identical dispatch and earnings at every tier.
- Silver spent a greater share of offers at or above 4.50 under daily. Its eligibility for Plus XL improved by 12.54 percentage points. Its observed share of Plus and Plus XL rose only 0.50 points. The [service draw L199–247](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/dispatch/tiers.luau#L199-L247) still depends on which services are enabled. With a 4.85 starting rating and an Executive, Silver’s Black share went from 2.04% to 3.06% and its overall earnings rose $0.283/min in that comparison.
- Paired daily-minus-weekly earnings changes in the main case were $0 Bronze, +$0.110 Silver (95% interval $0.081 to $0.138), +$0.027 Gold ($0.012 to $0.042), +$0.002 Platinum (−$0.004 to $0.008) and $0 Diamond. Small changes can reverse. For example Platinum starting at 4.80 had more High Priority offers but unchanged timer, longer routes on average and $0.023/min lower earnings.

## Career and schedule effects

In a second experiment, 256 matched new careers per policy started with zero rides and reviews and advanced through 252 offers over 21 days.

| Policy | Protected | End rating | High Priority | Completed | Median offer reaching Diamond | Earnings/min |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| **Weekly** | 40.7% | 4.659 | 6.85% | 213.16 | 178 | $28.523 |
| **Daily** | 76.6% | 4.769 | 18.51% | 213.66 | 178 | $28.616 |

Daily changed rating by +0.110 and income by +$0.093/min (95% interval $0.062 to $0.124). The previous larger daily control had 32.97% High Priority offers. Cutting the daily caps reduced that share to 18.51% while changing earnings by less than $0.001/min. Mean active minutes to Diamond were 822.45 weekly and 825.59 daily. The rating-dependent [route limits L30–40](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/dispatch/group.luau#L30-L40) can permit longer work. Mean offered distance over the career was 3.322 km weekly and 3.358 km daily.

All three schedules below hold volume at 14 offers. Weekly and daily within each schedule share the same draws. Between schedules the shifts and draws change. These are observed coverage shares for 128 matched pairs per tier per schedule.

| Tier | 1 × 14 offers | 2 × 7 offers | 7 × 2 offers |
| --- | ---: | ---: | ---: |
| **Bronze** | 0.0% → 0.0% | 0.0% → 0.0% | 0.0% → 0.0% |
| **Silver** | 60.0% → 60.0% | 58.0% → 74.6% | 55.9% → 92.7% |
| **Gold** | 85.5% → 60.0% | 88.8% → 74.6% | 84.9% → 92.7% |
| **Platinum** | 95.8% → 85.5% | 96.4% → 93.5% | 96.1% → 100.0% |
| **Diamond** | 99.4% → 95.8% | 100.0% → 98.2% | 99.4% → 100.0% |

For independent decisions, expected Gold coverage at 14 offers is 85.88% weekly. The daily expectation is 56.60% on one day, 75.61% across two and 95.25% across seven. Concentrated play can favour weekly even when daily has the larger nominal budget.

**Stress cases.** At a fixed 25% cancellation rate daily Diamond protected 80.3% of voluntary events versus 25.0% weekly. If drivers cancel 25% of acceptances while protected and 10% after depletion, daily Diamond completes 62.2 versus 68.8 trips and earns $0.587/min less (95% interval −$0.657 to −$0.516). The behavioural response is hypothetical.

## Evidence, checks and limits

The [earlier fixture and pay method](balance.md#method-and-reproducibility) still apply. Use the same pinned mock roads, Luau gates and settlement, independent of real saves and Developer. Earnings count fares after deductions, tips and automatic rewards. Active time includes dispatch, responses, searches, pickups, boarding, failed attempts, travel, stops and wanted downtime. Intervals use the standard error of paired rate influences across seeds, multiplied by 1.96. This quantifies sampling noise within the fixture.

- Seeds 1–256 cover base, career, constant rating, 3% or 25% cancellation and adaptive behaviour. Fixed tiers hold rides at 5 / 10 / 30 / 75 / 150 with matching initial review counts. Bronze therefore stays below the ten-ride service gates. Use the career comparison to assess advancement.
- Seeds 1–128 cover 5 or 18 offers/day, the three 14-offer schedules without wanted incidents, Go only, Executive starting at 4.85 and starts at 4.10 / 4.50 / 4.80. Alternate starts use 100 reviews. All 2,560 repeated base controls agreed within 0.001 per measure. After removing those repeats, **26,112 paths, 2,001,664 offer observations and 152 groups** remained. Matched scenarios reuse events. Across all overlapping unchanged cases 9,856 weekly and 3,840 daily rows matched the earlier study.
- Run `python -B docs/research/career-progression/check_allowances.py` from the repository root with Python 3. It checks the aggregate counts, coverage, pooled rates and fixed-rating controls and prints the five tier deltas. It also evaluates expected coverage as E[min(K, cap)] / E[K] for binomial K with probability 0.095 per offer. The script checks the tables and independent probability model. Raw trials and the full simulator stay local.
- In [the export](allowances.csv), n counts paths. Counts, pay and minutes are pooled. End ratings are averages, epm is earnings per active minute and Pct fields are percentages. Premium combines Plus, Plus XL and Black where eligible. The career tier identifies the starting tier. A blank promotion field identifies a fixed tier.

**No new native evidence or confirmed runtime defect.** Real shift patterns, cancellation behaviour and travel times remain unknown. Measure these near the Silver transition. Test reload, Monday rollover, profile changes and longer safety holds separately. No new persistence API is established. Preserve existing rides and reviews. Keep Developer Preview read-only, driven by simulated progress and isolated from both normal profiles.
