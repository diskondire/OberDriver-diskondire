# Strict passenger selection follow-up

[Wardrobe report](README.md) · 26 December 2026 · Offline verification complete · Native acceptance pending

**Strict produced 11,318 additional strong matches in 207,556 simulated seats.** Unrestricted returned the same ordered choices as the baseline for every seat. In longer sessions the smaller Strict pool increased repeats by 3.03 percentage points. Test that tradeoff in game before adopting the change more widely.

## Scope and provenance

The owner authorized a Strict-only comparison with unchanged Unrestricted and Stage C permissions. The experiment compared [`v0.5.5-dev.14`](https://github.com/diskondire/RydeME-Partner/commit/975a1103502b9b006243120f53b14f5d8d2e96c8) at `975a1103502b9b006243120f53b14f5d8d2e96c8` with detached local revision `0ac38d7999dce67fa217995d6b2cd624a528a670`. The publication base is [`develop` at `68e9c25612670279e050dd6ba8ca034f6a60628d`](https://github.com/diskondire/RydeME-Partner/commit/68e9c25612670279e050dd6ba8ca034f6a60628d). This report publishes aggregate evidence only. The comparison predates the integration recorded below.

The planner cannot confirm a specific worksite or water access. Strict therefore withheld five life vests and 54 outfits with explicit protective cues before rotating candidates. This left 462 possible looks. Ordinary shirts and job labels alone did not trigger a hold. The revision used clothing, endpoint categories, travel direction and period to weight guests, staff and other riders. All 54 Stage C additions retained their existing single-purpose restrictions, including 24 further withheld in Strict.

## Paired results

| Workload | Seats per version | Strong fit before → after | Change, percentage points | Repeat seats before → after |
| --- | ---: | ---: | ---: | ---: |
| Balanced | 116,779 | 78.16% → 83.55% | +5.39 | 2.31% → 2.35% |
| Demand-weighted | 90,777 | 77.77% → 83.31% | +5.54 | 1.45% → 1.55% |
| Combined | 207,556 | 77.99% → 83.45% | +5.45 | 1.93% → 2.00% |
| Weighted replay, 500 bookings per session | 90,777 | 63.54% → 68.81% | +5.27 | 38.89% → 41.92% |

Weighted Leisure rose from 39.25% to 64.48%, Nightlife from 33.29% to 48.47% and Resort from 70.79% to 85.04%. Airport declined 0.09 points and Standard declined 0.26 points. The first tuning pass lowered Shopping to 73.66% and crowded staff out of Hospitality. Narrower garment preferences brought Shopping to 92.38% and restored all 194 Hospitality models. The same schedule informed tuning and evaluation.

In the longer replay, work-uniform selections fell from 4,973 to 909 and life vests from 71 to zero. The remaining work tags lacked the listed protective cues. Model repetition increased as coverage accumulated. Whether the resulting mix looks natural remains a hypothesis.

## Reproduction and limits

Reuse the [original workload and seeds](README.md#original-offline-design-and-results) with 1,200 sessions of 100 bookings. Regroup the weighted half into 120 sessions of 500 using each block's first seed. Count a repeat when that model already appeared in the session. Assume successful preparation and available seats. Offline Luau and an independent simulation agreed on ordered selection digests. Switching policies mid-session can still change later draws through shared history.

The rubric grades clothing and route compatibility. It shares cues with the selector. Accepting casual nightlife, recreational sportswear and any venue-linked staff reduced the combined gain to **0.78 points**. No new native API or visual capability was verified.

Run [`python -B check_strict.py`](check_strict.py) from this folder with Python 3. It checks the [six aggregate rows](strict-counts.csv) and recomputes rates and differences from integer counts before rounding. Combine only the two original halves. Equipment includes life vests and overlaps work uniforms. The public data cannot replay individual assignments or reproduce session-level uncertainty.

The [historical native evidence](README.md#historical-native-gameplay-evidence) remains unchanged. First review the four earlier technical issues and 14 visual cases. Verify retained clothing, boarding, seat ownership, exit and cleanup, then compare long-session variety and mixed-policy behavior. Broader use still requires owner acceptance.

## Integration and local test handoff

**26 December 2026.** The owner approved Strict-only integration and local testing. [Develop at `8e61331fc873a9ca0f3786214690d6279507cf2a`](https://github.com/diskondire/RydeME-Partner/commit/8e61331fc873a9ca0f3786214690d6279507cf2a) has the same `rydeme-partner` tree as the detached experiment. [GitHub CI passed](https://github.com/diskondire/RydeME-Partner/actions/runs/51875796108). The package still displays the dev.14 banner.

The integration lead reported 65 passing suites and 11 matched passenger traces in each of the default, 270-look and Stage C configurations. The staged 521-look configuration passed 18,477 checks. The 120,000-booking replay matched both archived digests, including all 207,556 Unrestricted selections in order. Stage C permissions stayed unchanged. Strict withheld 59 looks, leaving 462 before trip filtering.

The lead also reported installing a four-file development overlay, verifying all 90 runtime file hashes after monitoring resumed and rehearsing rollback. No game launch occurred during that handoff. Appearance, clothing persistence, boarding, exit, cleanup and repetition over long sessions still require native evidence. The handoff covered local testing only. Stable integration and release remain separate decisions.

## First native booking

**26 December 2026 · One Residential commute · Three passengers.** Following the [development handoff](#integration-and-local-test-handoff), the wardrobe reviewer compared a visual capture with eligibility, boarding, outfit and dismissal events for the same booking. The reported installation was the Strict overlay from [`develop` at `8e61331fc873a9ca0f3786214690d6279507cf2a`](https://github.com/diskondire/RydeME-Partner/commit/8e61331fc873a9ca0f3786214690d6279507cf2a). The observation did not independently establish a host revision.

Three distinct models passed Strict eligibility. The reviewer classified two outfits as casual and one as business, with no visible protective equipment. All three boarded, retained their observed outfits during travel and were dismissed after cancellation. The booking awarded $0.

Count this as one cancelled booking. It supplies no completed-fare observation, independent proof of actor deletion, cross-purpose comparison or long-session estimate. Destination-routing delays were reported separately. Compare Business and Leisure next, include a normal completed trip and check appearance, retention, exit and cleanup at each stage. Broader acceptance remains open.

## Native Strict checks across five purposes

**26 December 2026 · Developer trial · Partial native evidence.** The first seven accepted bookings include the [first native booking](#first-native-booking) above. All 90 installed runtime hashes matched the deployment record for [`develop` at `8e61331fc873a9ca0f3786214690d6279507cf2a`](https://github.com/diskondire/RydeME-Partner/commit/8e61331fc873a9ca0f3786214690d6279507cf2a).

| Booking purpose | Accepted | Requested looks by classification | Seats verified | Riders with an in-ride match |
| --- | ---: | --- | ---: | ---: |
| Residential commute | 1 | 2 casual, 1 business | 3 | 3 |
| Hotel Transfer, resolved as Hospitality | 1 | 1 business | 1 | 1 |
| Business | 1 | 2 business, 1 smart | 3 | 3 |
| Leisure | 3 | 2 casual, 1 cancellation before selection | 2 | 1 |
| Nightlife | 1 | 1 dressy | 1 | 1 |
| **Total** | **7** | **10 distinct models** | **10** | **9** |

For each booking and rider, compare the requested model and outfit with the installed purpose permissions, classification and equipment exclusions. Count each rider once per check, even when the game repeats a readback. All ten selections passed and matched the first, second and retained outfit checks before boarding. No held equipment appeared. One Leisure ride ended 4.5 seconds after seat verification with no in-ride sample. Only the first booking also had visual evidence in this review.

Five bookings ended in driver cancellation after boarding. All nine affected riders had an outfit release and a dismissal on foot. The sixth cancellation preceded passenger selection. The log ended with the Nightlife rider aboard after three matching in-ride checks. The game was no longer running at follow-up. The cause and ride outcome are unknown. A normal settlement, exit and subsequent cleanup remain to be verified.

**Dispatch and pickup.** Ten consecutive Business Group attempts failed before passenger selection. Eight found no destination candidate, one lacked a checked destination route and one lacked a checked pickup route. A later Business Group paired successfully. During that pickup, a path timeout and a position reserved for another rider ruled out two placement candidates. A wider search succeeded and all three boarded. Conditions varied across attempts, so these observations cannot isolate a specific filter or measure a general failure rate.

**Still open.** This short sample cannot establish long-session variety, native Unrestricted parity, the 54 additional Stage C restrictions or complete actor cleanup. No phase 5 passenger appeared. Retain the earlier technical and visual exceptions for follow-up.
