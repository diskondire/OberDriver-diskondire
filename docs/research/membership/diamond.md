# Diamond cancellations and declines

[Membership](README.md) · [Earlier reset study](periods.md) · [Career allowances](../career-progression/allowances.md) · [Aggregate data](diamond.csv) · [Recalculate](compare_diamond.py)

26 December 2026 · v0.5.6 Career & Progression · Matched offline study and independent review complete · Owner decision open

**Membership and Career jointly recommend two protected cancellations per game day within five per game week, plus one optional protected decline each day.** The third cancellation helped drivers who compressed their driving into one session. Across full weeks it mostly shifted protection earlier, allowing repeated cancellations while keeping access to higher-rated work. A separate decline rewards making the choice before acceptance.

## Proposed player rules

- A voluntary cancellation before first arrival, the pickup deadline, boarding or meter start uses one from both cancellation balances. Waive the charged count and review. Keep a separate record, no earnings or ride credit, the usual failed-job wait and the streak break. Exclude timeouts, passenger, technical, occupied and safety events.
- Offer a deliberate protected decline only on a live, unaccepted request with a positive streak. Keep the existing streak and ordinary wait. Grant no immediate cash, ride, goal progress or extra streak step. A normal decline or expiry still breaks the streak. The decline can never waive a cancellation.
- Reset daily uses on a verified forward game date and weekly usage on the next verified Monday. Retain usage through promotions. No banking, shift refill, reload refill or profile transfer. These are proposals for testing. Actual persistence and calendar behavior remain unverified.

## Matched results

Four policies share five cancellations per week. The digit gives the daily cancellation limit. C means ordinary declines. D adds one independent protected decline each day. The two middle rows compare the proposals directly. All four use identical qualifying grace, trip preferences and wanted holds in this experiment.

| Policy | Pay per active minute | Weekly streak pay | Final rating | Protected / eligible | Coverage |
| --- | ---: | ---: | ---: | ---: | ---: |
| C2 | $29.8791 | $590.04 | 4.6481 | 2,481 / 4,118 | 60.25% |
| C3 · Career | $29.8791 | $590.04 | 4.6484 | 2,498 / 4,118 | 60.66% |
| **D2 · Membership** | **$29.9642** | **$623.44** | **4.6481** | **2,481 / 4,118** | **60.25%** |
| D3 | $29.9642 | $623.44 | 4.6484 | 2,498 / 4,118 | 60.66% |

Across 512 paired driver-weeks per policy, D2 earned **0.285% more per active minute** than C3 (paired 95% simulation interval +0.237% to +0.332%). All $33.40 of the mean weekly gain came from existing streak awards. Drivers used the decline in 192 weeks and earned more streak pay in 151. C3 used a third daily cancellation in 204 weeks, yet protected more cancellations by week-end in only 17.

All four averaged 71.82 completed bookings and 10.353 seconds of dispatch wait per offer. Plus and Plus XL combined accounted for 31.78% of offers and Pool for 3.90%. None reached High Priority from the 4.60 starting rating. Diamond already has zero additional Standard delay.

### Where the choice matters

| Scenario | C3 | D2 |
| --- | ---: | ---: |
| 14 offers on one day, cancellations covered | 93.82% | 82.63% |
| Frequent cancellations, 84 offers, covered | 24.81% | 24.81% |
| Executive at 4.80, share of offers at High Priority | 72.00% | 67.01% |
| Same Executive, frequent cancellations, High Priority | 24.75% | 18.86% |
| Same stress case, actual Black offers | 1.83% | 1.37% |
| Same stress case, earnings per minute | $26.8374 | $26.7794 |
| Five attempts on Sunday and five on Monday, protected | 6 | 4 |
| Five attempts on Monday and five on Tuesday, protected | 5 | 4 |

The one-day test favored C3 by 58 additional waivers across 384 runs. In the Executive stress case both ended near 4.58 stars and used all five waivers. C3 kept more offers above the eligibility threshold earlier in the week. Neither policy bypassed a rating gate. Raising cancellations to 25% while protected and returning to 10% afterward gave D2 a small, uncertain +0.048% earnings difference (−0.028% to +0.123%). Five cancellations daily for seven dates earned zero and protected five under either policy.

### Comparing the complete packages

With 256 identical seeds, the Membership package used current 30 s qualifying grace and ordinary purpose weights. Career used 40 s and Business at 2× in place of 1.4×. D2 averaged $29.8384/minute and 71.18 completions against C3's $29.8641 and 71.81. The D2 difference was **−0.086%** (−0.241% to +0.069%). The longer grace covered the full 70 s late-arrival range at a qualifying rating. Extending the range to 120 s changed the difference to +0.105%. At the Executive threshold the full D2 package earned 0.71% less at the regular cancellation rate. Keep grace and purpose choices separate from the joint cancellation recommendation.

## Streak and selection risks

The protected decline is valuable enough to influence offer choice.

- Completing nine bookings, declining once and completing one more on each of seven days produced $1,400 in streak awards with D2 and $350 with C3. Ten uninterrupted bookings per day also earned $1,400. The decline never repeated a milestone. Completing ten after that decline instead made D2 earn $50 less in streak awards in a single session because the ordinary reset allowed a fresh run. Keep the choice manual.
- Using cancellation protection first on every offer below $15 per estimated minute paid 0.66% less under D2 than directly declining those offers. Always accepting and cancelling them paid 2.23% less.
- A different strategy **did improve earnings**. Allow just one targeted decline per date in otherwise uninterrupted play. Across 20 rules, the largest D2 gain over accepting all was 1.275% at a $20/minute cutoff in 30-minute sessions. C3 gained 0.073% under that rule. The largest D2 advantage over C3 using the same selection rule was 4.403%, mostly from C3 losing streaks. In that case D2 beat accepting all by only 0.084%. These are observed maxima from a limited sweep.

## Evidence and reproduction

**Source.** Membership ran the Career fixture against `develop` at [`094c0369667fc12ec5788ec4215ec42659475779`](https://github.com/diskondire/RydeME-Partner/tree/094c0369667fc12ec5788ec4215ec42659475779). Career independently repeated it at the former `testing/v0.5.5-dev.14` checkpoint [`975a1103502b9b006243120f53b14f5d8d2e96c8`](https://github.com/diskondire/RydeME-Partner/tree/975a1103502b9b006243120f53b14f5d8d2e96c8). Simulated credit succeeded in memory. No native evidence was collected.

**Fixed offers.** Use 150 completed rides and reviews at 4.60, an XL vehicle, all eligible services, Group and Pool enabled, Any length, 36 s hold, 40 s grace at 4.50 and a 2× Business preference. Over seven dates, draw 12 offers daily, 5% declines, then 10% voluntary cancellations among acceptances or 25% in stress. Spend the pass at streak four or nine unless testing first use. Executive tests start at 4.80 over 100 reviews. Use the [prior seed formula, timing and delays](periods.md#methods-and-checks). Pair random inputs by seed, day and offer index. Different ratings can change which service is offered.

Membership used seeds 1–256, or 1–128 for concentrated and threshold cases. Career used fresh seeds 257–512. Exclude the 64 repeated seeds across four arms, whose common fields agreed within 0.001. Only combine matching cases. The two batches covered 12,032 and 8,192 paths respectively with zero search failures. The 3,072 full-package paths reuse controls and are reported separately. Coverage divides waived attempts by eligible early cancellations, including exhausted attempts. Earnings divide total net fares, tips and incentives by pooled active minutes. Intervals use 1.96 paired standard errors of the linearized rate ratio and measure seed uncertainty only.

**Timed checks.** Reuse the [earlier planner bank and assumptions](daily-simulation.md#method-and-reproducibility) with seed 560926. In 4,096 paired weeks starting at 4.80, D2 earned $25.283/minute against C3's $25.232. At 30% cancellations per visible offer, High Priority shares were 16.72% and 21.23% respectively. The timed and selection batches included 476 and 164 replayed search misses with retry time. For selection, use 1,024 paired seeds per rule, 30 or 60 minutes per date, cutoffs of $10 to $30 in $5 steps and either any positive streak or four and nine only. Estimate minutes from pickup metres / 17, service metres / 20 and 62 additional seconds.

**Check.** Run `python -B docs/research/membership/compare_diamond.py` from the repository root with Python 3.8+. It prints pooled rates and risk checks from totals, including summed final ratings and wait seconds. Raw paths and fixtures stay local. The public totals cannot reproduce routes or paired intervals.

**Before implementation.** Check actual play frequency, delay tails, offer selection, duplicate inputs, time skips and rollback, interrupted writes and existing save isolation. Keep the [accepted shared calculation and preview rules](../../ai/0.5.6-perks-integration.md). Developer Preview reads the current simulation and must never spend, reseed, grant rewards or change dispatch. The proposed values still require owner approval.
