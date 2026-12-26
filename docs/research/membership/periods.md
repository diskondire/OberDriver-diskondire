# Daily and weekly allowances for v0.5.6

[Membership audit](README.md) · [First daily study](daily-simulation.md) · [Career proposal](../career-progression/README.md) · [Means](periods.csv) · [Checks](limits.py)

26 December 2026 · `develop` at [`6872c28116b78c23337abf8daf023da16b013fd8`](https://github.com/diskondire/RydeME-Partner/tree/6872c28116b78c23337abf8daf023da16b013fd8) · Offline comparison complete · Owner decision pending

**Recommend a weekly budget with a daily limit.** Diamond keeps two protected cancellations per day within five per week, plus one separate streak-preserving decline per day. This preserves nearly all routine protection in the shorter sessions, limits repeated cancellations and prevents spending all five uses just before Monday. Silver and Gold lose the most flexibility. None of these amounts has owner approval.

## Recommended matrix

Keep existing unlocks cumulatively. The two limits apply to the same cancellation. The last three columns are proposals.

| Tier | Completed bookings | Existing benefit at this tier | Daily / weekly maximum | Post-wanted hold at 60 s | Other addition |
| --- | ---: | --- | ---: | ---: | --- |
| Bronze | 0–9 | Group control, full Pool weight | 0 / 0 | 60 s (0%) | Explain the ride-ten rating checks |
| Silver | 10–29 | Half Pool weight | 1 / 1 | 54 s (−10%) | Allow normal Pool weight as an option |
| Gold | 30–74 | Pool opt-out and length preference | 1 / 2 | 48 s (−20%) | None |
| Platinum | 75–149 | Higher rate of two eligible draws and conditional 1.4× purpose weights | 2 / 3 | 42 s (−30%) | None |
| Diamond | 150+ | Top badge, same dispatch benefits as Platinum | 2 / 5 | 36 s (−40%) | One separate decline per day and two saved preference sets |

Keep the [current rating and vehicle gates](README.md#confirmed-source-findings), Standard priority delays of 3/2/1/0/0 seconds, 30 s pickup grace at 4.50 or above with a review, fares, tips and rewards. The trials used the default Pool setting and identical manual selections. Preset convenience and the optional Silver choice carry no assumed income gain.

- **Cancellation.** Spend one from both balances on a voluntary cancellation before first pickup arrival, deadline, boarding or meter start. Record it separately. Waive the charged count and review only. Pay nothing, grant no progress, break the streak and retain the normal failed-job delay. Exclude timeouts, passenger, technical, occupied and safety events.
- **Decline.** Explicitly preserve a positive streak on an unaccepted offer. Keep the ordinary wait. It grants no instant reroll, direct award or ride credit. Expiry never qualifies. A decline cannot turn into a cancellation waiver.
- **Safety.** Fix the reduction at the incident tier. Round the configured reduced hold up to whole seconds with a 15 s floor. Apply only on confirmed clearance. Keep positive or unknown wanted states blocked and preserve longer holds, repeat incidents and other safety rules.

## Matched driving sessions

`Daily` is the earlier revised 0/1/1/2/2 daily schedule. `WeekD` uses Career's 0/1/2/3/5 weekly limits. `Hybrid` enforces both. Each has the same proposed hold reductions and separate daily decline. This isolates the schedule. `Current` retains 60 s and has neither protection.

| Policy | Hours to 150 | Pay/hour to 150 | Rating at 150 | Diamond pay/hour | Routine covered | Frequent covered |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Current | 15.129 | $1,461.64 | 4.635 | $1,506.16 | 0% | 0% |
| Daily | 15.263 | $1,467.64 | 4.769 | $1,517.04 | 97.61% | 57.06% |
| WeekD | 15.230 | $1,466.44 | 4.747 | $1,517.15 | 97.72% | 25.70% |
| Hybrid | 15.225 | $1,466.38 | 4.746 | $1,516.99 | 96.24% | 25.65% |

Coverage divides protected early cancellations by all eligible attempts, including those after exhaustion. Pay/hour divides total net fares, tips and awards by pooled active hours. Fresh careers stop at 150. Diamond columns use separate seven-date runs starting at 150 and 4.80.

Hybrid earned $22,326 through promotion, $212 above Current, taking 5.76 extra minutes. Higher ratings preserve longer trips. Compared with Daily, Hybrid reached 150 **2.23 minutes earlier** and earned 0.086% less per hour (paired 95% simulation interval −0.115% to −0.057%). At Diamond the hourly difference was −0.004% (−0.009% to +0.001%). At 60 minutes per date, routine coverage fell to 84.27% versus Daily's 93.33%.

**Lower tiers pay for the weekly limit.** At 12 offers per date for seven dates, 5% declines and 3% cancellations after acceptance, exact fixed-tier coverage changes from daily to combined as follows.

| Bronze | Silver | Gold | Platinum | Diamond |
| ---: | ---: | ---: | ---: | ---: |
| 0 → 0% | 85.72 → 38.09% | 85.72 → 65.49% | 98.69 → 84.92% | 98.69 → 97.19% |

These drivers stay at one tier. In careers with promotions, increasing weekly budgets to 0/2/3/4/5 (`Middle`) raised overall coverage from 70.37% to 80.36%, and from 13.39% to 18.20% under frequent cancellation. Keep the smaller budgets for the first trial. Revisit Silver first if genuine early mistakes cluster there.

## Diamond decline and abuse tests

- **Streaks.** With weekly cancellations fixed, a separate daily decline (`WeekD`) added $12.48 per week or 0.211% hourly over no pass (`WeekNo`). A weekly decline (`WeekPass`) added $11.06 or 0.187%. Saving it for streak four or nine changed only streak awards and total pay. Spending at the first positive streak instead raised the daily effect to 0.580%. At 90 minutes per date with 20% declines and 3% early cancellations it reached 0.944%. Keep use optional given the [earlier loss case](daily-simulation.md#diamond-abuse-tests).
- **Independence.** Each day, cancel twice, finish four, decline once and finish one. Hybrid protected five of 14 cancellations and all seven declines. Thirty-five actual completions earned $350 in streak bonuses versus $50 with a weekly decline. No decline advanced a goal.
- **Bursts.** Five cancellations on each of Sunday and Monday with full starting budgets protected 4/10/4 under Daily/WeekD/Hybrid. Monday and Tuesday protected 4/5/4. Five daily for an entire week with zero completions protected 14/5/5 and paid $0. Requiring a completion between uses within a week (`Spacing`) cut Hybrid's five to one but reduced routine coverage to 92.21% for just 0.02 percentage points less frequent coverage. Defer this restriction.
- **Adaptation.** Raising early cancellations from 5% to 25% while protected produced 10.70 per Diamond week on Daily versus 6.54 on Hybrid. Under Hybrid, targeting offers below $15 per estimated minute by consuming waivers then declining paid 0.66% less than declining directly. Always cancelling those offers paid 2.23% less. Other selection rules may differ.
- **Progression risk.** At 30% early cancellations, Hybrid reached 150 in 12.98 hours at 3.90 stars and $1,352/hour. Short route caps can speed up count-based promotion while cutting earnings. The current system already showed this effect at 12.92 hours. Track trip length and rating alongside promotion speed.

## Career's full package at fixed offer volume

Career adds qualifying Diamond grace of 40 s and a chosen purpose at 2×, replacing its 1.4× boost. It has no protected decline. `CareerD` adds the separate daily decline. Both assume the same preferences, with no time credit for saving two presets. Compare within this experiment because driver, route and timing assumptions differ.

| Diamond over 84 offers | Pay/hour | Completed | Covered | Final rating |
| --- | ---: | ---: | ---: | ---: |
| Current | $1,781.47 | 71.17 | 0% | 4.584 |
| Daily | $1,787.87 | 71.17 | 85.41% | 4.663 |
| WeekD | $1,787.87 | 71.17 | 60.57% | 4.639 |
| Hybrid | $1,787.87 | 71.17 | 60.05% | 4.639 |
| Career | $1,788.47 | 71.81 | 60.57% | 4.648 |
| CareerD | $1,793.09 | 71.81 | 60.57% | 4.648 |

Career versus Daily changed hourly pay by +0.033% (−0.146% to +0.213%). Adding the decline took the difference to +0.292% (+0.134% to +0.450%). In fresh 252-offer runs, Daily, Career and Hybrid reached 150 in 13.764, 13.709 and 13.708 hours. When cancellations rose from 10% to 25% while protected, Diamond completions per 84 offers averaged 63.95, 68.72 and 68.21 respectively.

**Defer the extra grace and purpose boost.** Relative to WeekD, 40 s alone (`Grace`) eliminated 0.65 timeouts per week because simulated lateness stopped at 70 s, exactly the extended timeout. With a 120 s tail, timeouts only fell from 2.16 to 1.77. Business weighting alone (`Focus`) raised Business labels from 14.17% to 17.99% of offers with an inconclusive hourly change of −0.075% (−0.205% to +0.055%).

## Methods and checks

- **Time model.** Reuse the [daily study design](daily-simulation.md#method-and-reproducibility) and its 121,600 planner searches including 137 misses with retry delay. All 70 input hashes matched the source above. Seed 560926 pairs drivers, dates and requests across Basic, XL, Executive and Bike. Each date targets 30 active minutes and finishes the last event. Early cancellations affect 5% of visible offers, 30% in stress tests. Each policy used 2,048 fresh, 4,096 routine Diamond and 2,048 frequent Diamond runs. Across sensitivities, 219,392 trajectories reused 17,971,076 opportunities. Existing Luau checks covered 54,444 rating states, 1,635 tip and fee samples, 360 settlements and four promotion boundaries.
- **Offer model.** Use 192 paired seeds per policy and case, XL at 150 rides and 4.60 or a fresh career, 12 offers per date over seven or 21 dates. Seed each offer from `110000 + 1200000 × run + 32000 × day + 1200 × request` with one-based indices. Mix dense and sparse starts across four times of day. Use a 1.2× road proxy, 5% declines then 10% early cancellations among acceptances, 25% in stress, 6% delayed pickups with uniform 0–70 s excess and a wanted cycle on day four each week. Luau settlement ran in memory. Across 7,680 trials and 838,656 offers, zero searches failed and 1,152 overlapping trajectories matched earlier Career controls.
- **Recalculation.** Run `python -B docs/research/membership/limits.py` from the repository root with Python 3.8+. It prints rates, checks boundary and pass comparisons and computes exact one-, three- and seven-date coverage by tracking probability over daily and weekly uses. CSV fields after `n` are per-run means. Zero seconds to 150 marks runs starting at Diamond. Raw trials and route fixtures stay local. The aggregates cannot regenerate routes or paired intervals. Intervals use the paired hourly ratio's linearized standard error times 1.96 and measure only seed variation conditional on the reused inputs.

## Before any implementation

**Native evidence — none recorded for these proposals.** Behavior frequencies, save identity and calendar reliability remain unverified. Test short and long play sessions, true lateness tails, deliberate time skips, backward clocks, reloads, duplicate events and interrupted writes. Preserve existing rides, ratings, quotes and holds. Never infer usage from historical cancellation totals. Count spent uses through promotion, apply higher limits to subsequent offers, reset only on a verified forward game date or Monday, and allow no carryover or shift refill.

Follow the [accepted integration plan](../../ai/0.5.6-perks-integration.md). Career → Perks & Rewards should show both balances, the smaller available count, next resets, eligibility reasons and independent decline. Keep saves, Lucia, Jason and simulated records separate. Developer Home → Driver → Preview Benefits uses the same calculation and renderer on the live simulation, visibly marked. Preserve immediate tier selection, normal gate descriptions and locks. Preview never reseeds, claims, spends, credits, changes progress, writes, polls wanted status or affects dispatch.
