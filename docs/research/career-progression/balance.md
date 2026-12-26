# Career membership balance study

[Career & Progression](README.md) · [Aggregate results](balance.csv) · [Purpose comparisons](purposes.csv) · [Independent arithmetic check](check_balance.py)

**v0.5.6 discussion only · 26 December 2026.** Historical source `testing/v0.5.5-dev.14` at [`975a1103502b9b006243120f53b14f5d8d2e96c8`](https://github.com/diskondire/RydeME-Partner/commit/975a1103502b9b006243120f53b14f5d8d2e96c8). The accepted [Perks handoff](../../ai/0.5.6-perks-integration.md) covers the shared calculation and read-only preview. Benefit amounts, resets and interface design remain proposals.

**Recommendation for discussion.** Test **0 / 1 / 2 / 3 / 5 protected cancellations per in-game week** first. Giving those counts every day removed nearly all cancellation reviews at Platinum and Diamond. Across new careers the daily schedule raised High Priority offers from 6.85% to 32.97% while earnings increased just 0.33% over weekly. Keep Diamond distinct through preferred work and qualifying pickup grace. The largest observed earnings step already occurs at Platinum.

## Rules compared

The [membership audit](../membership/README.md) covers current behaviour and a separate **0 / 1 / 1 / 2 / 3 daily** proposal. **This experiment does not test that package.** Its daily control renews the Career count every day, allowing up to seven times the weekly uses. Current means no membership waiver, no cooldown discount and no additional Diamond effect.

| Proposed rule | Bronze | Silver | Gold | Platinum | Diamond |
| --- | ---: | ---: | ---: | ---: | ---: |
| Completed bookings required, unchanged | 0 | 10 | 30 | 75 | 150 |
| Extra Standard delay in seconds, unchanged | 3 | 2 | 1 | 0 | 0 |
| Voluntary cancellations protected per reset | 0 | 1 | 2 | 3 | 5 |
| Post-clearance hold in seconds at the 60 s default | 60 | 54 | 48 | 42 | 36 |
| Pickup grace in seconds with a review and rating ≥4.50 | 30 | 30 | 30 | 30 | 40 |

- Spend protection on the first voluntary pre-boarding cancellations. Skip the review only. Pay zero, end the streak and add no completed ride. Declines, deadlines and safety events consume none. Reset on Monday or each game day with no rollover. On promotion retain usage and apply the new cap. Do not change the active wanted restriction or longer safety holds.
- Keep the Silver Pool reduction, Gold controls and Platinum draws. Proposed Diamond adds two saved presets and one preferred specialty at 2× ordinary weight on eligible routes. Replace any existing 1.4× for that purpose. No direct fare or tip increase. The main selection is Business. Preset storage or menu time is unpriced.

## Offline results

Each fixed tier and policy represents 256 matched weeks of 84 offers in an eligible Premium XL with all eligible services, Group and Pool on, Any length and a 4.60 starting rating. Protection is the share of voluntary cancellations avoiding a review. Rates are simulated dollars per active minute. All shares below use offered jobs except protection.

| Tier | Current $/min | Weekly $/min | Daily $/min | Protected weekly | Protected daily |
| --- | ---: | ---: | ---: | ---: | ---: |
| **Bronze** | $26.40 | $26.40 | $26.40 | 0.0% | 0.0% |
| **Silver** | $26.31 | $26.46 | $26.57 | 12.5% | 59.2% |
| **Gold** | $26.52 | $26.66 | $26.70 | 25.0% | 86.0% |
| **Platinum** | $29.65 | $29.75 | $29.75 | 37.4% | 96.1% |
| **Diamond** | $29.73 | $29.86 | $29.86 | 60.9% | 100.0% |

| Tier | Pool weekly | Group weekly | Plus and Plus XL weekly | Plus and Plus XL daily | Business rule weekly | Mean wait weekly |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| **Bronze** | 11.96% | 29.67% | 17.54% | 17.54% | 12.73% | 13.47 s |
| **Silver** | 6.14% | 35.62% | 16.83% | 17.33% | 12.70% | 12.35 s |
| **Gold** | 6.10% | 35.85% | 17.25% | 17.53% | 12.69% | 11.40 s |
| **Platinum** | 3.91% | 39.46% | 31.48% | 31.50% | 14.80% | 10.40 s |
| **Diamond** | 3.92% | 39.26% | 31.50% | 31.50% | 18.87% | 10.34 s |

**Dispatch.** The [existing second service draw L199–247](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/dispatch/tiers.luau#L199-L247) raises the odds of a higher-rate eligible job. Weekly Gold to Platinum added $3.095/min (95% simulation interval $2.991 to $3.199), or 11.61%. With only Go enabled that step was about $0.08/min. Silver can dip below Bronze when rating gates become active at ten rides. With a constant 4.60 rating, daily and weekly gave identical dispatch and earnings at every tier. At a 4.85 start on an Executive, daily Platinum raised Black offers from 5.50% to 6.89% and earnings from $28.41 to $28.69/min.

**Diamond.** Weekly Platinum to Diamond added $0.113/min ($0.072 to $0.155). All eight [purpose selections L12–69](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/dispatch/context.luau#L12-L69) increased their target share by 3.52–8.42 percentage points in 128 matched weeks. Business moved from 15.04% to 19.10% against the same Diamond with no selection. Earnings changed by $0.003/min (−$0.044 to +$0.050). Purpose rules can be relabelled. In the 256-week comparison the displayed Business share rose from 14.08% current to 17.99% weekly.

**Grace and cooldown.** With pickup overruns capped at 70 seconds, extra Diamond grace eliminated the 0.609 automatic cancellations per week in the matched 128-week control. This ceiling coincides with the extended deadline. With overruns up to 120 seconds, timeouts fell from 2.125 to 1.727 and earnings rose $0.039/min ($0.017 to $0.062). Shortening the hold alone saved 24 seconds and added $0.030/min at Diamond with one incident a week.

### A new career and changing behaviour

All 256 drivers per policy started at zero and reached Diamond over 21 days. Each had 252 offers. The median promotion offer was 179 under current rules and 178 under both proposals.

| Policy | Protected | End rating | High Priority offers | Mean completions | $/min |
| --- | ---: | ---: | ---: | ---: | ---: |
| current | 0.0% | 4.527 | 2.41% | 211.23 | $28.124 |
| weekly | 40.7% | 4.659 | 6.85% | 213.16 | $28.523 |
| daily | 87.3% | 4.802 | 32.97% | 213.72 | $28.617 |

Daily added $0.094/min over weekly ($0.058 to $0.130). At Platinum and Diamond both Standard and High have zero extra [rating delay L314–330](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/storage/stats.luau#L314-L330). This limits the earnings impact. At 25% fixed cancellation, daily Diamond still protected 96.6% against 25.0% weekly. With five offers a day and 10% cancellations, weekly Diamond already covered 95.2%. With 18 offers a day it covered 42.0%.

**Behavioural hypothesis.** If cancellation rises from 10% to 25% while protection is available, daily Diamond completes 60.2 rides per week versus 68.8 weekly and earns $0.659/min less (−$0.734 to −$0.584). Player responses and deliberate rejection of low fares are unmeasured.

## Method and reproducibility

1. Exercise the pinned [service gates L103–149](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/dispatch/tiers.luau#L103-L149), [party rules L16–71](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/dispatch/group.luau#L16-L71), purpose planner, [pickup clock L260–349](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/notifications/journal.luau#L260-L349) and [settlement L163–207](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/economy/pay.luau#L163-L207) with [mock roads L1–42](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/tests/context/roads.luau#L1-L42), synthetic normal records and memory-only credits. Use paired seeds 1–256 for main comparisons and 1–128 for sensitivity tests. Align events by seed, day and offer. Isolate planner state, carry the prior purpose and endpoints within a shift and retry failed routes. Use 5 dense and 2 sparse origins per week. Rotate 08:30, 11:30, 18:30 and 23:30 shifts, with one rainy shift.
2. Hold ride counts at 5, 10, 30, 75 and 150 for tier comparisons, starting with matching review counts. Allow ratings to change. This artificially keeps Bronze below the service gates. Use 100 reviews in constant-rating and alternate-start cases. The 21-day study advances normally. Decline 5%, cancel 10% of acceptances after 18 seconds and respond in 3 seconds. Events are independent of quoted fare.
3. Model pickups at 14 m/s plus 6 seconds. On 6% of legs substitute the allowance plus a uniform 0–70 seconds, or 0–120 for stress. Board in 9 seconds plus 5 per extra Group rider. Use uniform 12–24 m/s on remaining service distance, plus 12 seconds, 10 per extra drop and 5 per exit stop. Apply a five-point impact on 7% of completions. Reset condition each job. Interrupt the fourth shift once with 60 seconds to clear stars, the hold and 5 seconds to sign in.
4. Divide pooled [fares after deductions, tips and automatic incentives L163–207](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/economy/pay.luau#L163-L207) by active minutes including searches, waits, unpaid attempts, pickups, travel and downtime. Exclude business expenses and repositioning to the next fixture origin. For each arm compute the per-seed influence as `(pay − pooled rate × minutes) / mean minutes`. Use the paired difference ±1.96 times the standard error of paired influences. Intervals measure simulation noise only.
5. A preliminary run exposed retained planner state. The final run used [planner isolation L719–726](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/locations/pick.luau#L719-L726) and reset the clock. All 4,736 repeated control rows agreed within 0.001 per field. Excluding duplicates left **36,096 scenario and seed paths, 3,152,128 offer observations and 214 groups**. These reuse events across policies.

Run `python docs/research/career-progression/check_balance.py` with standard Python 3. The script checks the 98 selected [aggregate rows](balance.csv) and [eight purpose contrasts](purposes.csv). It independently computes `E[min(K, cap)] / E[K]` with binomial K, probability 0.095 per offer and 12 daily or 84 weekly offers. Diamond expectations are 60.91% weekly and 99.96% daily. Pooling seven daily Silver uses on Monday raises expected coverage from 61.24% to 79.92%. The daily limit restricts clustering even as the larger budget increases coverage. Observed rates vary from this independent model.

In the CSV, counts are pooled, `n` counts paths, `PerPath` gives means, `epm` is earnings per minute and `Pct` fields are percentages. Blank promotion medians mean fixed tiers. Cases cover the main schedule, advancement, adaptive and 25% cancellation, constant rating, Go only, Executive, 4.10 start and short or long workloads. The check reproduces aggregate arithmetic and allowance expectations. The full Luau replay and raw trials remain local.

## Limits and next checks

**No new native evidence or confirmed runtime defect.** The retained state was an experiment issue. Native traffic, boarding, actual shift speeds, long delays and player choices remain unverified. Test these before tuning rewards. Verify Monday rollover, reload, profile changes and overlapping holds. No new persistence or atomic-grant API was established. Preserve existing rides, reviews and claims. Keep Developer Preview read-only, based on current simulated eligibility and isolated from normal profiles. The study never loaded a real save or entered Developer mode.
