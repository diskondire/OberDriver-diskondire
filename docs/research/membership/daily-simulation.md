# Daily membership protections

[Membership audit and ladder](README.md) · [Aggregate results](daily.csv) · [Recalculate comparisons](compare.py) · v0.5.6 planning

**Two protected cancellations and one dedicated decline merit a Diamond trial.** Relative to three interchangeable uses with a one-decline limit, this kept regular earnings within $0.14 per active hour and reduced protection for frequent cancellations by 17.5 percentage points. All values are proposals. Only the shared benefits architecture has owner approval.

## Progression and earnings

Each policy used the same 2,048 fresh career inputs through 150 completed bookings. The five numbers in each schedule run from Bronze to Diamond. The original planning figures specified counts only. All alternatives use the same early-cancellation conditions.

| Policy | Daily uses | Hours to Diamond | Mean total paid | Paid per active hour | Change vs current, 95% simulation interval | Final rating |
| --- | --- | ---: | ---: | ---: | --- | ---: |
| Current | 0/0/0/0/0 | 15.13 | $22,114 | $1,461.64 | Reference | 4.635 |
| TrelloOnly | 0/1/2/3/5 | 15.29 | $22,437 | $1,467.37 | +0.39% (+0.33 to +0.46%) | 4.779 |
| Proposed | 0/1/1/2/3 | 15.26 | $22,400 | $1,467.64 | +0.41% (+0.35 to +0.47%) | 4.769 |
| TrelloPlus | 0/1/2/3/5 | 15.28 | $22,438 | $1,468.21 | +0.45% (+0.39 to +0.51%) | 4.779 |

TrelloOnly retains current cooldowns and declines. Proposed and TrelloPlus include the [candidate cooldowns](README.md#owner-approved-decisions-and-open-proposals) and allow one Diamond decline from the daily balance. The decline cannot affect the journey **to** Diamond. Only the next offer can use it. Clean careers matched exactly.

Higher ratings preserved access to longer routes. Proposed drivers received 32.1% of offers at High Priority versus 8.5% today. They took eight extra minutes to reach Diamond. At 30% early cancellations, current drivers instead reached Diamond in 12.92 hours at 3.82 stars and $1,344/hour. Shorter distance limits can accelerate ride-count progression even as pay falls. The current ladder awards no extra fare for promotion.

## Diamond abuse tests

Each driver started at 150 completions and 4.80, deliberately close to the Black eligibility cutoff. Coverage is protected early cancellations divided by all eligible early cancellations. Reference weeks used a 5% early-cancellation probability per offer, frequent weeks 30%. Each policy used 4,096 reference and 2,048 frequent seven-date runs.

| Policy | Reference coverage | Reference pay/hour | Frequent coverage | Frequent final rating | Frequent offers at High Priority |
| --- | ---: | ---: | ---: | ---: | ---: |
| Current | 0% | $1,506.16 | 0% | 4.531 | 4.6% |
| TrelloOnly | 100% | $1,512.85 | 92.6% | 4.773 | 49.2% |
| Proposed | 99.6% | $1,517.18 | 74.5% | 4.723 | 28.6% |
| TrelloPlus | 100% | $1,517.25 | 92.6% | 4.773 | 49.0% |
| TwoUses, two shared | 97.4% | $1,516.94 | 56.9% | 4.675 | 17.9% |
| Reserved, two cancellations and a separate decline | 97.6% | $1,517.04 | 57.1% | 4.676 | 18.1% |

- **Reset risk.** Cancelling five times each day for seven dates with zero completions protected 35 of 35 under the original limits, 21 under Proposed and 14 under Reserved. All paid zero. Even Reserved permits two daily waivers indefinitely without completing work.
- **Offer selection.** Under Proposed, declining low-value requests paid $1,571.46/hour. Spending available protections first and then declining earned 1.13% less. Accepting and cancelling every low-value job earned 1.98% less. This strategy failed to increase hourly pay. Other thresholds remain untested.
- **Streaks.** A decline at nine consecutive rides followed by one completion gained $150 when protected. With ten subsequent completions the protected sequence earned $50 less in streak bonuses because resetting enabled a fresh five-ride award. Keep the choice explicit. The decline added 0.42% hourly on 60-minute days and 0.89% on a 90-minute high-decline sensitivity run versus the same policy without it.
- **Other perks.** Wanted relief alone added 0.08% hourly in reference Diamond weeks. Equivalent manual and preset settings produced identical payouts. The UI should distinguish selection preferences from fare increases. The [audit](README.md#offline-evidence-and-reproduction) also records a pending-offer conflict that can invalidate acceptance.

## Method and reproducibility

The offline study used the [dev.14 source](https://github.com/diskondire/RydeME-Partner/tree/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner) from the former `testing/v0.5.5-dev.14` branch. The planner generated 121,600 searches with 137 misses across 95 eligibility and preference combinations, four sites, two dry demand periods, four seed blocks and 40 sequential draws. Basic, XL, Executive and motorcycle inputs were equally represented in the main comparisons. The road proxy used 1.2× straight-line distance. Reuse of those offers yielded 359,424 trajectories across 48 scenarios, plus 231 fixed sequences. The CSV contains selected aggregates only.

Seed 560926 matched draws by driver, date and request order. Each reference date targeted 30 active minutes and finished the last event. Driver inputs per visible offer were 10% declines, 5% voluntary early cancellations, 1% expiries, 1% occupied cancellations, 0.5% pickup timeouts, 1% technical failures and 1% wanted interruptions. Remaining offers completed. Five, four and three stars occurred with assumed probabilities of 88%, 10% and 2%. Eligible early cancellations spent one available use before first arrival and the deadline. They still ended the streak and retained the failed-job delay. A protected decline was attempted at streak four or nine. Each later date refreshed the balance.

Times included demand and priority waits, approach at 17 m/s, service at 20 m/s, stops and holds. Gross quotes came from the planner. Settlements assumed readable saves, successful credit, existing tip odds and daily, weekly and streak awards. Three percent of completions ran 15 seconds late, subject to ordinary grace. The study checked 57,410 rating states, 1,954 tip and fee samples and 360 payout combinations against the existing Luau modules.

Run `python -B docs/research/membership/compare.py` from the repository root with Python 3.8 or later. It recalculates the published comparisons from totals without the game or private inputs. It cannot regenerate the underlying routes.

- `careerStress` changes the early-cancellation probability to 30%. `diamond`, `heavy` and `emptyReset` identify the two Diamond weeks and the no-completion case. CapsOnly and HoldOnly isolate each benefit. NoPass combines them without a protected decline.
- `longDay` uses 60 minutes. `activeAny` uses 90 minutes, 20% declines, 3% early cancellations and the first decline with a positive streak. The three offer-selection rows use a $15/minute cutoff based on quoted fare and estimated seconds of pickup metres / 17 + service metres / 20 + 62. Other interruptions are disabled there.
- Divide totals by `n` for per-run means. Hourly pay is 3,600 × total payout / total active seconds. `charged` includes onboard and timeout charges. Each scenario's first row is its control. For hourly ratio R, `paired_ss` sums squared paired differences in normalized payout minus normalized seconds, multiplied by (100 × R)². Normalize each quantity by its own policy mean. The interval half-width is 1.96 × √(paired_ss / (n × (n − 1))). This measures simulation variation conditional on the sampled routes and behavior.

**Native evidence and remaining checks.** No real income, date length, driver behavior or save durability was measured. Verify date and profile identity, duplicate inputs, rollback, interrupted storage, safety overlaps and Developer isolation before trialing protections. Keep unresolved wanted states blocked and retain longer holds. The [weekly proposal](../career-progression/README.md) was outside this comparison.
