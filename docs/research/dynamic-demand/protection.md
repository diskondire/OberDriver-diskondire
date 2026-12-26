# Why protected Standard searches fail on longer routes

[Dynamic Demand](README.md) · [Prior moving experiment](moving.md) · [Counts and intervals](protection.csv) · [Arithmetic check](protection.py)

Offline experiment on local `develop` at `094c0369667fc12ec5788ec4215ec42659475779`. Results apply to proposed Balanced and Static protection. The existing Current model has no equivalent protected pass.

## Finding

**The main failure was the destination shortlist.** With the longer road proxy, 117 of the 119 failed mandatory destination searches in the original Balanced test had another feasible stop in the very same candidate sample. All twelve destinations sent for checking in each of those 117 searches were too far. Putting one alternative in the last slot reduced gaps from 83 of 10,536 windows to 10 of 10,583, with 47 more valid offers. Keep the first eleven choices and all eligibility checks.

**Recommendation for the next trial** — use Reserve1 for all protected Standard searches. For drivers with a rating-based pickup ceiling, start protection after four contextual offers. Keep five elsewhere. This combination had 9 gaps in 84,755 windows (0.0106%) on the fresh Balanced circuit. The independent 1.70× Restricted test had 18 in 9,620 (0.1871%). The earlier trigger increases the Restricted profile’s Standard share. This is a proposal only.

## What failed

After five consecutive visible contextual offers, the experimental guard tries Standard first, excluding airport and accommodation stops. If the checked route fails, ordinary contextual retries remain available. The guard stays due until a Standard card is shown.

In [dispatch/context.luau](../../../rydeme-partner/scripts/rydeme/lib/dispatch/context.luau), `add` ranks drop candidates by the difference between 1.25 times straight distance and the remaining length wish, with jitter and recency weighting. It keeps twelve. [locations/pick.luau](../../../rydeme-partner/scripts/rydeme/lib/locations/pick.luau) checks routes against the remaining permitted interval, endpoint accuracy and detour ratio.

With a 1.55× road multiplier, a candidate centered on the wish can cost roughly 1.55 / 1.25 = 1.24 times that wish in actual distance. Ignoring gate offsets, a target above about 80.6% of the remaining ceiling is at risk. In the archived Balanced run, 118 of 119 destination failures were above that approximate threshold. The ratio is an explanation for this fixture, never a new cutoff.

- Of 1,433 protected searches, 131 failed to produce an immediate Standard. Eight failed at the first pickup, four at intermediate pickups and 119 at the destination. Of the 119, one had no permitted candidate in the sample and another had only an overlong route. A different ranking cannot solve either case.
- Replay the original 1,421 destination samples while freezing history. One reserve recovered 73 that had produced contextual offers and 44 that had produced no card. No original success was lost on these samples. The corresponding Static replay recovered 110 of 110 destination failures. The actual reruns below let later histories change.
- The 131 misses produced 83 visible contextual offers and 48 no-offer outcomes. Only the former added six-offer gaps. This experiment stops at planning and display. Passenger selection, boarding and native route connectivity are outside its evidence.

## Compare the alternatives

For each protected mandatory destination, keep the same sample of up to 160, the same jitter draw, heat, checked-route budget and eligibility. The control uses the original rank. Clamp clips the rank target to the central 60% of the permitted interval. For reserves, estimate 1.25 × gate distance plus both access lengths. Score proximity to the midpoint of the remaining permitted interval, using the original noise and heat. Keep the original first eleven or eight, then fill the remaining slots from this second order without duplicates. Early4 places the four reserves second in a full three-batch search. No strategy sees the simulated road factor or route verdicts before ranking.

| Archived 1.55× | Balanced gaps | Static gaps | Balanced offers | Protected Standard mean absolute wish error |
|---|---:|---:|---:|---:|
| Control | 0.7878% | 0.7976% | 13,416 | 763 m |
| Clamp | 0.1513% | 0.2082% | 13,455 | 1,246 m |
| Reserve1 | 0.0945% | 0.1135% | 13,463 | 841 m |
| Reserve4 | 0.0945% | 0.1135% | 13,463 | 842 m |
| Early4 | 0.0945% | 0.1135% | 13,465 | 844 m |

Wish error compares the full ride with the original requested length, conditional on a successful protected Standard. The set of successes changes. Moving all the targets inward produced the largest error. One reserve leaves every initial choice through slot eleven intact and preserves the size of the list. If fewer than twelve candidates survive, or the probe budget is exhausted, that last slot cannot help.

## Where the remaining gaps came from

On 110,592 fresh Balanced opportunities, the original protection had 786 failed mandatory destinations, including 777 with twelve overlong routes. At fixed control inputs, one reserve recovered 772 without losing an original success. In the full reruns, Reserve1 left 56 empty windows and Reserve4 left 52, both out of 84,717. The incremental improvement from four slots was small.

Of 74 protected misses left by Reserve1, 53 failed at the first pickup, seven at intermediate pickups and 14 at the destination. The Restricted driver produced 51 of the 56 empty windows. This synthetic profile has a low rating, a long-ride preference and pickup ceilings of 1,500 m in dense areas or 3,000 m in sparse areas. The first pickup round itself allows just 1,000 route metres.

Two further options retain Reserve1 and act only for drivers with a rating-based pickup ceiling.

- **Local16 or Local32** keeps the five-offer trigger. If no first-round shortlist candidate after 144 or 128 draws has an estimated approach at or below 800 m, redirect up to the last 16 or 32 draws to nearby Standard pool positions. Rotate using the existing offset across the 500 m cell and its eight neighbours. Local32 skips empty cells. Keep the ordinary draw on unavailable or duplicate replacements. Submit every stop to the original filters. In the small 1.70× Restricted sample, Local16 still failed Balanced at 7/1,175 (0.596%). Local32 still failed Static at 6/1,163 (0.516%).
- **Advance** starts protection after four visible contextual offers for this profile. It uses the ordinary pickup sample. If the first attempt fails, an eligible fifth contextual card may still appear. Try again at the next scheduled search. The six-card metric is unchanged. There is no new spatial index or extra attempt within one search.

| Test | Balanced control | Reserve1 | Reserve1 with Advance | Static control | Static with Advance |
|---|---:|---:|---:|---:|---:|
| Normal 1.20× | 0.0091% | 0.0091% | 0.0000% | 0.0000% | 0.0000% |
| Archived 1.55× | 0.7878% | 0.0945% | 0.0472% | 0.7976% | 0.0189% |
| Fresh 1.55× | 0.6924% | 0.0661% | 0.0106% | 0.6725% | 0.0094% |
| Feedback shifts 1.55× | 0.6022% | 0.0520% | 0.0095% | 0.6014% | 0.0142% |
| Extreme 1.70× | 0.8819% | 0.1382% | 0.0197% | 0.8912% | 0.0197% |
| Restricted 1.70×, first seed | 1.8589% | 1.1975% | 0.1256% | 1.6177% | 0.1672% |
| Restricted 1.70×, confirmation | 2.0098% | 1.2279% | 0.1871% | 1.7200% | 0.1665% |

**What changed for the driver.** On the fresh circuit, Balanced went from 107,524 to 107,795 valid offers, 22.47% to 22.92% Standard, 1,052 to 1,053 m mean pickup and 1,772 to 1,773 m at p90. Mean quoted fare went from 155.61 to 155.72 in-game dollars. Mean probes fell from 9.08 to 8.98. Protected Standard wish error rose from 819 to 877 m. The paired reduction was 0.682 percentage points with a 95% block interval of 0.560 to 0.811 points.

**What remains difficult.** In the Restricted confirmation run, Local32 reached 0.395% for Balanced, with an interval of 0.260–0.540%. Advance reached 0.187% (0.094–0.292%). Standard share rose from 26.10% on Control to 28.68% on Advance. Valid offers rose from 89.94% to 90.42%, still below the earlier 94% mixed-detour goal if applied to this profile alone. Of 227 immediate protected misses on Advance, 87 yielded no card, 122 yielded a fifth contextual card and 18 extended a streak to at least six. All 18 came from first-pickup failures. Advance reduces visible gaps without fixing every route failure.

The preferred combination had no ten-offer gaps or whole sessions without Standard. Its longest gap was seven. The largest observed profile rate across 84 design, model and profile combinations was 0.231% on the archived Balanced no-donor profile. This is an observed maximum over profiles, with no guarantee for individual sites or future shifts.

## How to check the numbers

[Moving protocols and seeds](moving.md) define 12 starting sites, 24 steps, eight clock bands, six rain levels and eight synthetic driver profiles. Within one session, a run of seven displayed contextual cards counts as two empty six-offer windows. Misses neither reset nor extend the run. Divide by the sum of max(0, displayed cards − 5) over sessions. The strict target here is **less than 0.5%**. Count Standard by final purpose. Continue to count unsuccessful searches separately in offer fill.

| Design | Base seed | Road factor | Blocks | Opportunities per full policy |
|---|---:|---:|---:|---:|
| Archived circuits | 37000019 | 1.55 | 48 | 13,824 |
| Fresh circuits | 213000017 | 1.55 | 384 | 110,592 |
| Normal and extreme sensitivity, each | 213000017 | 1.20 or 1.70 | 48 | 13,824 |
| Feedback shifts | 313000049 | 1.55 | 96 | 27,648 |
| Restricted holdout | 421000037 | 1.70 | 48 | 13,824 |
| Restricted confirmation | 563000041 | 1.70 | 48 | 13,824 |

Index clock/rain pairs by k from 0 to 47 and profiles by j from 0 to 7. Block b = 8k + j uses seed base + 10007b. Mixed subsets take j = k mod 8. Shifts also take j = (k + 4) mod 8, with 75% independent simulated acceptance and departure from the last retained drop. Both Restricted tests use j = 1 only. Three scenarios share one seed for sensitivity analysis. They are correlated. Road length equals gate separation times the factor plus both access offsets.

There were 1,378,944 policy evaluations including matched reruns. Local16, Local32 and Advance cover only Restricted. Pooled alternatives reuse the seven unchanged profiles, adding no evaluations. The first Restricted seed informed the timing experiment. The confirmation seed was then run on Control, Reserve1, Local32 and Advance with the policies fixed. For each rate and change, resample entire paired blocks with replacement 3,000 times using seed 451939. The 2.5th and 97.5th percentiles describe sensitivity to this grid. Overlapping windows are dependent. In small mixed designs the Restricted profile has just six blocks.

Both archived controls reproduced all 42 original columns. An early offline diagnostic missed a 294 m endpoint gap in this study. The planner rejected the route correctly. The revised audit checks float32 endpoints and the existing 50 m gate tolerance, lengths, ratio, first successful rank and actual judge verdicts. It is evaluated after search. Checks covered matched inputs, visible outcomes, budgets, service eligibility and quote arithmetic. First, middle and last blocks across 74 ledgers replayed identically.

From this folder run `python -B protection.py` with Python 3.11 or later. Expect 132 aggregate rows and 1,378,944 evaluations followed by Control, Reserve1 and Reserve1 with Advance percentages. The script checks arithmetic and recombination. It cannot reconstruct candidate searches or resample raw blocks. The simulator, ledgers and private paths stay local. [Location credits](../../../rydeme-partner/README.md#credits) apply.

## Limits and remaining checks

The mandatory destination keeps the original floor, ceiling after intermediate travel, 2.2 ratio check above 200 m and 50 m endpoint test. The original stop, cooldown, previous-slot, rating, service, seat, donor, pickup and accessibility constraints still apply. No unchecked route, relabeling, delayed card or extra retry was used. A failed protected search may still yield a valid contextual offer. Do not cover a gap by withholding it.

Keep the original caps of 160 samples per leg, 16 per sampling tick, four simultaneous probes, 36 probes per search and the existing timeout. A second bounded ordering costs CPU and memory. Local16 and Local32 also need a pickup index. The 1,920-row diagnostic was exceeded in some control and alternative searches, within the structural 2,880 ceiling. Keep monitoring it. The normal and detour fixtures have different workloads. Do not infer frame cost from probe counts alone.

Treat this as an offline proposal. There is no native evidence here for path availability, endpoint behavior in real traffic, asynchronous timing, passenger selection, earnings or frame performance. Before considering runtime work, repeat with heterogeneous detours and unreachable routes, confirm performance for index creation and invalidation, and test scarce candidates, early cancellation, final-slot losses and stale driver state. Preserve the [existing regression plan](proposal.md), fare terms, service choices, notification policy and wait schedule.
