# NPC contextual intelligence and wardrobe

[Research register](../README.md) · Passenger and wardrobe research · **v0.5.5** · Strict integrated on develop · Installed for testing · Native acceptance pending

RydeME source · [`v0.5.5-dev.14`](https://github.com/diskondire/RydeME-Partner/tree/v0.5.5-dev.14) at [`975a1103502b9b006243120f53b14f5d8d2e96c8`](https://github.com/diskondire/RydeME-Partner/tree/975a1103502b9b006243120f53b14f5d8d2e96c8) · 26 December 2026

**[Native Strict checks across five purposes](strict-follow-up.md#native-strict-checks-across-five-purposes).** In the first seven accepted bookings on [`develop` at `8e61331fc873a9ca0f3786214690d6279507cf2a`](https://github.com/diskondire/RydeME-Partner/commit/8e61331fc873a9ca0f3786214690d6279507cf2a), all ten selected passengers passed the purpose and equipment checks and boarded. Nine had an in-ride outfit match. The sample includes the [first native booking](strict-follow-up.md#first-native-booking). Completed trips, cleanup and longer sessions still need review.

**[Completed Strict comparison](strict-follow-up.md).** Across 120,000 simulated bookings, strong contextual fit rose from 77.99% to 83.45% of passenger selections. All 207,556 Unrestricted choices stayed identical. Longer sessions exposed a tradeoff. Withholding distinctive equipment reduced unsupported appearances but increased repeat selections from 38.89% to 41.92%. The [integration handoff](strict-follow-up.md#integration-and-local-test-handoff) records offline checks, CI and a local installation. Gameplay acceptance and release remain open.

**Keep evidence by stage.** The [earlier passenger screening](historical-screening.md) explains how the shortlist changed before the trial. A matching outfit readback can establish component equality. It leaves appearance, safe boarding, retention in motion and eventual cleanup to be checked separately.

## Owner-approved decisions and confirmed source findings

[Developer Stages A–C](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/docs/testing/0.5.5-dev10-wardrobe.md) cover 521 preferred model–outfit pairs for testing. Two exclusions remain. The owner accepted the Group placement fix on the evidence from Session 50. The owner subsequently authorized a Strict-only improvement and comparison, preserving Unrestricted and Stage C. Broader adoption, scoring acceptance and stuck-passenger recovery remain open.

The [pilot](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/passengers/pilot.luau), [trial selector](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/tools/wardrobe_selector.luau) and [wardrobe checks](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/passengers/wardrobe.luau) distinguish technical eligibility, purpose and readback. Strict uses a purpose-specific pool. Unrestricted can draw from the original 467 while still enforcing the 54 later contextual restrictions. Previous use adds eight rank units, compared with a two-unit style range. Rotation can therefore outweigh style in longer sessions. The catalogue review covered 21,463 model–outfit combinations across 1,651 models. Those counts describe the inventory, far beyond the active trial.

## Original offline design and results

Generate 120,000 opportunities with seed 12,262,026, multiplier 48,271 and modulus 2,147,483,647. Half balance 10 purposes × 3 party types × 4 periods × 2 directions × 2 length classes × 125. The other half use weighted demand with uniform hours, a 0.45 repeat factor, 6% Standard branch, one-in-twelve direction reversal and Silver-style Pool weighting. Use periods 06–10, 11–16, 17–21 and 22–05. Group has two or three riders equally often in expectation. Pool has a third pickup with probability one third.

Start 100-booking sessions at 44,317 + 997 × zero-based session index. Use 521 plus the session value modulo one million for selection. Compare current, tie-weight, bounded-score, broad-guard and history-only methods under each policy. Reuse the same opportunities. Each condition selects 207,556 riders, giving 2,075,560 decisions. Both baseline sequences matched the offline Luau code on 415,112 of 415,112 choices. The main runs produced no empty choices or duplicate models within a booking. Preparation and usable seats were assumed.

**Weighted subset only · 60,000 opportunities, 90,777 seats per condition.** The rubric uses garment cues, trip type, direction and time. Strong fit denotes a research classification. It cannot measure a player's visual judgment.

| Policy | Strong fit | Unsupported | Distinct models | Repeat seats within session |
| --- | ---: | ---: | ---: | ---: |
| Strict current | 77.77% | 0% | 423 | 1.45% |
| Strict tie weights | 80.96% | 0% | 423 | 1.58% |
| Strict bounded score | 87.21% | 0% | 420 | 0.84% |
| Unrestricted current | 47.29% | 21.94% | 474 | 0% |

Bounded scoring uses a context score clipped to −3 through +3, adjusts rank and weights and penalizes recent use. The gain of 9.44 percentage points had an approximate paired session interval of 9.22–9.66. A more permissive rubric reduced the gain to 1.62 points. Hospitality uniforms rose from 152 to 1,625 of 9,103 seats. Scoring and evaluation share cues, limiting independence.

Regroup the weighted schedule into 120 sessions of 500. Under current Strict, work uniforms rose from zero to 4,973 selections (5.48%). Continuity, seed resets and history all change together. A narrow equipment guard reduced that share to 0.93% and life vests from 71 to zero, while repeats rose from 38.89% to 43.11%. These results describe the baseline study. The [follow-up](strict-follow-up.md) used a different weighting rule. See its [aggregate counts](strict-counts.csv) and [arithmetic check](check_strict.py).

## Historical native gameplay evidence

These counts cover distinct active pairs across earlier builds. They overlap and are not a sequential completion rate.

| Documented stage | Pairs |
| --- | ---: |
| Exact readback / still missing exact evidence | 410 / 111 |
| Placement and attachment / verified seat | 73 / 70 |
| In-ride match / linked settlement check | 64 / 44 |
| Confirmed exit, including other outcomes | 46 |
| Settled, exited, outfit released and disappearance confirmed | 39 |
| Explicit pair-specific visual acceptance located | 0 |

[Session 50](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/docs/testing/0.5.5-dev10-wardrobe.md#L93-L105) seated nine riders across three Groups. Each booking was cancelled after boarding. Those observations cannot establish completed fares. The original audit included no new native session. The later booking is recorded separately above.

## Hypotheses, unverified capabilities and next action

A positive endpoint requirement for distinctive equipment may improve long sessions at some cost to variety. A successful outfit call cannot establish persistent rendering, safe entry or confirmed disappearance. Review the 14 focused visual cases and four earlier technical issues first. Prioritize missing readbacks, then incomplete journeys. Preserve holds and the distinction between policies. Keep raw inventories, pair identifiers and per-attempt records private.
