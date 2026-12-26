# Hybrid cancellation limits across five tiers

**RydeME Partner · v0.5.6 Career & Progression · Discussion only · 26 December 2026**

**I recommend the weekly allowance for general progression.** In the main week the hybrid blocked a second same-day cancellation for Gold drivers in 45.3% of weeks, yet protected just as many cancellations by week’s end. Its earnings differed from weekly by less than one cent per minute at every tier. The case for hybrid is specifically to limit how quickly drivers can spend protection. It can reduce flexibility for players who concentrate their driving in a single day.

[Career index](README.md) · [Earlier two-policy study](allowances.md) · [Aggregate evidence](hybrid.csv) · [Reproduction check](check_hybrid.py)

## Policies tested

| Game period | Bronze | Silver | Gold | Platinum | Diamond |
| --- | ---: | ---: | ---: | ---: | ---: |
| Weekly only | 0 | 1 | 2 | 3 | 5 |
| Hybrid, daily maximum within weekly total | 0 of 0 | 1 of 1 | 1 of 2 | 2 of 3 | 3 of 5 |
| Daily only | 0 | 1 | 1 | 2 | 3 |

Hybrid spends one use from both limits only if both have room. The next game day restores daily capacity within the remaining weekly total. Monday resets the weekly total. No rollover applies. Each eligible voluntary pre-boarding cancellation automatically consumes protection when available and skips its two-star review. It still pays zero, ends the streak and adds no ride. **Declines always break the streak and never spend protection.** Automatic deadlines and safety incidents are excluded. Other perks, service gates, fare rules and wanted holds are identical in all three arms.

The [Membership periods study](../membership/periods.md) uses two Diamond cancellations per day plus a separate protected decline. Its timed populations and incentives differ. This Career trial uses three cancellations per day and no protected decline.

## Tier comparison

Every cell with three values reads **weekly / hybrid / daily**. The standard week includes 84 offers over seven days. Each tier has 256 matched driver histories per plan. The driver starts at 4.60 with an eligible Premium XL, all eligible services enabled, Group and Pool on and Any length. The driver declines 5% of offers and voluntarily cancels 10% of acceptances before boarding. Each tier had 2,049 voluntary cancellations per policy over 256 weeks.

| Tier | Reviews waived (%) | Mean end rating | High Priority offers (%) | Earnings per active minute ($) |
| --- | ---: | ---: | ---: | ---: |
| Bronze | 0.00 / 0.00 / 0.00 | 4.5192 / 4.5192 / 4.5192 | 3.54 / 3.54 / 3.54 | 26.400 / 26.400 / 26.400 |
| Silver | 12.49 / 12.49 / 59.25 | 4.5746 / 4.5746 / 4.6942 | 5.30 / 5.30 / 12.57 | 26.455 / 26.455 / 26.565 |
| Gold | 24.99 / 24.99 / 59.25 | 4.6086 / 4.6084 / 4.6779 | 0.77 / 0.72 / 1.45 | 26.656 / 26.648 / 26.683 |
| Platinum | 37.38 / 37.38 / 85.99 | 4.6269 / 4.6269 / 4.6958 | 0.00 / 0.00 / 0.00 | 29.751 / 29.751 / 29.753 |
| Diamond | 60.91 / 60.86 / 96.10 | 4.6483 / 4.6482 / 4.6815 | 0.00 / 0.00 / 0.00 | 29.864 / 29.864 / 29.864 |

Coverage is the share of voluntary cancellations for which the driver avoided a review. High Priority is measured across offers throughout the week. The last rating alone cannot tell us how many jobs were offered at High Priority.

## Dispatch and service access

| Tier | Mean wait (s) | Plus XL eligible (%) | Plus and Plus XL offered (%) | Pool offered (%) |
| --- | ---: | ---: | ---: | ---: |
| Bronze | 13.472 / 13.472 / 13.472 | 100.00 / 100.00 / 100.00 | 17.54 / 17.54 / 17.54 | 11.96 / 11.96 / 11.96 |
| Silver | 12.348 / 12.348 / 12.173 | 82.45 / 82.45 / 94.99 | 16.83 / 16.83 / 17.33 | 6.14 / 6.14 / 6.10 |
| Gold | 11.400 / 11.402 / 11.390 | 94.81 / 94.38 / 98.06 | 17.25 / 17.24 / 17.45 | 6.10 / 6.10 / 6.08 |
| Platinum | 10.399 / 10.399 / 10.398 | 99.80 / 99.80 / 100.00 | 31.48 / 31.48 / 31.50 | 3.91 / 3.91 / 3.91 |
| Diamond | 10.338 / 10.338 / 10.338 | 100.00 / 100.00 / 100.00 | 31.50 / 31.50 / 31.50 | 3.92 / 3.92 / 3.92 |

- **Bronze and Silver.** Weekly and hybrid are identical by construction. Bronze has no allowance. Silver can spend only one per week under both policies. Silver benefits most from daily-only protection here. Its additional 12.54 percentage points of Plus XL eligibility produced an increase of 0.50 points in the combined premium offer share.
- **Gold.** The hybrid protected 512 cancellations across 256 weeks, exactly as many as weekly. Its timing reduced Plus XL eligibility by 0.43 points. The difference in earnings was −$0.0072/min relative to weekly (95% simulation interval −$0.0142 to −$0.0002), or −0.027%. Compared with daily the gap was −$0.0342/min.
- **Platinum and Diamond.** The main snapshots had longer review histories and never reached the 4.80 High Priority threshold. Standard Priority already adds zero delay at these tiers. The hybrid matched weekly earnings at both tiers. With an Executive vehicle and a 4.85 starting rating, Platinum earned $28.409 / $28.391 / $28.618 per minute and Black offers were 5.50% / 5.44% / 6.68%.
- **Control.** Holding rating at 4.60 made all three policies identical on dispatch and earnings at every fixed tier. The plans affect earnings indirectly through the timing of low reviews and eligibility. There is no direct cancellation payment.

## When both caps matter

The daily cap can block protection even when the weekly balance is positive. For example, a Gold driver who cancels twice on Monday and once on Tuesday gets the first two cancellations protected under weekly. Hybrid protects the first Monday cancellation and the Tuesday cancellation. The second Monday cancellation affects the rating immediately.

| Tier | Weeks with a daily block while weekly uses remained | Such cancellations | Protected by weekly | Protected by hybrid | Protected by daily |
| --- | ---: | ---: | ---: | ---: | ---: |
| Bronze | 0 / 256 (0.0%) | 0 | 0 | 0 | 0 |
| Silver | 0 / 256 (0.0%) | 0 | 256 | 256 | 1214 |
| Gold | 116 / 256 (45.3%) | 179 | 512 | 512 | 1214 |
| Platinum | 43 / 256 (16.8%) | 63 | 766 | 766 | 1762 |
| Diamond | 23 / 256 (9.0%) | 30 | 1248 | 1247 | 1969 |

In the main comparison 272 cancellations hit the daily limit with weekly room. The final number of protections fell by just one across the five fixed-tier samples combined. The timing of protection changed much more than its total. The simulated weeks share inputs across tiers.

**Concentrated play is different.** With all 14 offers in a single in-game day, hybrid and daily always matched. Weekly could use its higher total immediately. In two sessions of seven offers each, Platinum hybrid covered 92.90%, slightly below both standalone options. Different schedules use different draws. Compare plans within each row.

| Tier | Coverage for 14 offers in one day (%) | Coverage for 7 offers on each of two days (%) | Coverage at 25% cancellation over 84 offers (%) |
| --- | ---: | ---: | ---: |
| Bronze | 0.00 / 0.00 / 0.00 | 0.00 / 0.00 / 0.00 | 0.00 / 0.00 / 0.00 |
| Silver | 60.00 / 60.00 / 60.00 | 57.99 / 57.99 / 74.56 | 4.99 / 4.99 / 33.66 |
| Gold | 85.45 / 60.00 / 60.00 | 88.76 / 74.56 / 74.56 | 9.98 / 9.98 / 33.66 |
| Platinum | 95.76 / 85.45 / 85.45 | 96.45 / 92.90 / 93.49 | 14.98 / 14.98 / 61.47 |
| Diamond | 99.39 / 95.76 / 95.76 | 100.00 / 98.22 / 98.22 | 24.96 / 24.96 / 80.28 |

## New career over 21 days

All 256 drivers per policy started at zero rides with no reviews. Each received 252 offers and reached Diamond. Usage carries through promotion within the current period. The new cap applies on the next offer.

| Policy | Protected (%) | End rating | High Priority (%) | Mean wait (s) | Mean rides | Median Diamond offer | $/min |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| weekly | 40.68 | 4.6586 | 6.85 | 10.918 | 213.16 | 178 | 28.523 |
| hybrid | 40.64 | 4.6583 | 6.69 | 10.920 | 213.14 | 178 | 28.519 |
| daily | 76.57 | 4.7690 | 18.51 | 10.887 | 213.66 | 178 | 28.616 |

Hybrid protected **2,508** of 6,172 voluntary cancellations. Weekly protected 2,511 and daily protected 4,726. Across 106 careers the hybrid daily cap blocked at least one cancellation with weekly uses left. In 253 of 256 careers the final protected count matched weekly.

- Hybrid minus weekly was **−$0.0043/min** (−0.015%, 95% interval −$0.0091 to +$0.0005). The interval includes zero.
- Hybrid minus daily was **−$0.0973/min** (−0.34%, −$0.1300 to −$0.0645). High Priority was 11.83 percentage points lower. The average dispatch timer differed by only 0.033 seconds.
- Mean active minutes to Diamond were 822.45 / 822.37 / 825.59. All three policies reached it at a median of 178 offers.

## Behavioural stress test

If drivers cancel 25% of accepted jobs while protection remains and 10% afterwards, the number of voluntary cancellations itself changes. The following figures are hypothetical responses to the rules, with no assumptions about cherry-picking specific fares.

| Tier | Voluntary cancellations | Completed rides | End rating | $/min |
| --- | ---: | ---: | ---: | ---: |
| Bronze | 8.00 / 8.00 / 8.00 | 70.41 / 70.41 / 70.41 | 4.519 / 4.519 / 4.519 | 26.400 / 26.400 / 26.400 |
| Silver | 8.61 / 8.61 / 11.91 | 70.11 / 70.11 / 67.07 | 4.551 / 4.551 / 4.622 | 26.305 / 26.305 / 26.107 |
| Gold | 9.20 / 9.18 / 11.91 | 69.78 / 69.78 / 67.18 | 4.574 / 4.575 / 4.621 | 26.505 / 26.479 / 26.266 |
| Platinum | 9.76 / 9.78 / 15.32 | 69.41 / 69.39 / 63.93 | 4.594 / 4.594 / 4.653 | 29.604 / 29.567 / 29.084 |
| Diamond | 11.02 / 10.95 / 17.63 | 68.79 / 68.86 / 62.19 | 4.611 / 4.612 / 4.658 | 29.670 / 29.642 / 29.083 |

Daily Diamond retained a higher rating than hybrid despite completing 6.68 fewer bookings per 84 offers. Hybrid earned $0.558/min more than daily in this scenario. Its gain over daily depends on the assumed change in behaviour. There is no demonstrated player response or reliable earnings advantage over weekly.

## Evidence and interpretation

The offline fixture uses historical `testing/v0.5.5-dev.14` at [`975a1103502b9b006243120f53b14f5d8d2e96c8`](https://github.com/diskondire/RydeME-Partner/commit/975a1103502b9b006243120f53b14f5d8d2e96c8). It exercises the [priority rule L314–330](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/storage/stats.luau#L314-L330), [enabled service draw L199–247](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/dispatch/tiers.luau#L199-L247), [rating distance bands L30–40](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/dispatch/group.luau#L30-L40) and [settlement L163–207](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/economy/pay.luau#L163-L207) on synthetic records with mock roads and credits. One confirmed simulated receipt is counted per success. These earnings describe recorded awards. Native bank and wallet balance changes are outside the trial.

The full rerun used **39,168 driver paths and 3,002,496 offered jobs across 228 groups**. Each seed aligns inputs across three policies, so these are repeated observations across alternatives. The 26,112 weekly and daily controls reproduced every overlapping measure from the previous study within 0.001. There were 152 paired comparisons. Intervals quantify sampling variability within the model. Traffic, player choices, real shift patterns and safety behaviour require native evidence.

**Owner decision.** Choose weekly for flexibility and distinct promotion benefits, or hybrid if same-day clustering itself should carry a penalty. Daily-only favours frequent players who want more rating forgiveness. Before imposing both limits, measure how often drivers actually cancel twice in a day with weekly protection remaining. If both limits are adopted, show both remaining counts and their reset times. Preserve earned progress and the read-only, isolated Developer Preview. No gameplay or persistence change is approved by these results.

## Reproduction and remaining checks

Use the [matched workload and travel assumptions](balance.md#method-and-reproducibility) and [previous cases](allowances.md). Seeds 1–256 cover the main week, 21-day career, adaptive cancellation, 3% and 25% cancellation and fixed 4.60 control. Seeds 1–128 cover one, two or seven days sharing 14 offers without wanted incidents, five and 18 offers a day, Go only, Executive at 4.85 and starts at 4.10, 4.50 or 4.80. Fixed tiers maintain 5, 10, 30, 75 and 150 completed rides with matching initial reviews, except alternate ratings and constant rating start with 100 reviews. This holds Bronze below the ten-ride service gates. The career case advances normally.

For fixed tiers the number protected is the smaller of the weekly cap and the sum of each day’s cancellations clipped to the daily cap. The analysis checked every row against that identity. If both limits bind, the denial counts against weekly first. Pooled pay after deductions, tips and automatic incentives is divided by total active minutes, including waits, search, responses, unpaid failures, travel, stops and wanted downtime. Income intervals use paired per-seed influences as in the earlier study.

Run `python -B docs/research/career-progression/check_hybrid.py` from the repository root with Python 3. It checks aggregate arithmetic, control equality and counts, then independently calculates expected coverage by combining seven daily binomial distributions capped at the weekly total. At 12 offers a day and 9.5% unconditional cancellation probability, expected Gold coverage is 25.032% weekly, 25.011% hybrid and 61.242% daily. This calculation assumes fixed behaviour. It does not replay the private Luau trials.

In [the aggregate export](hybrid.csv), n counts driver paths. Counts, money and minutes are pooled. Fields ending in Pct are percentages. Premium includes Plus, Plus XL and Black when eligible. DayBindsPct is the share of paths with a daily block while weekly room remained. The two denial counts apply to hybrid only. The career tier identifies the starting tier. See [technical payment evidence](../technical-review/develop-verification.md#payment-investigation) and [offline payout work](../vise/offline-payouts.md) for separate settlement risks. No new native, payment-failure or persistence experiment was conducted.
