# Existing membership system

[Research register](../README.md) · Membership audit · **v0.5.6** · Audit and offline comparisons complete · [Cancellation budgets approved](../../ai/0.5.6-owner-review.md)

[Approved five-tier matrix](../../ai/master-specification.md#approved-five-tier-benefits) · The final owner decision includes two Diamond presets and an optional 2× preferred purpose. The 40-second grace proposal remains deferred. Earlier studies below retain their original assumptions and approval status at the time of testing.

**[Joint Diamond recommendation and matched comparison](diamond.md)** · 26 December 2026 · `develop` at [`094c0369667fc12ec5788ec4215ec42659475779`](https://github.com/diskondire/RydeME-Partner/tree/094c0369667fc12ec5788ec4215ec42659475779)

Membership and Career recommend two cancellations per day within five per week and one separate, manually protected decline per day. At the same grace and dispatch settings, this earned 0.285% more per minute through streak awards than three daily cancellations without a protected decline. The third waiver helped most in a single long session. It also preserved more High Priority offers after repeated early cancellations. The report separates the cancellation comparison from the full packages and quantifies strategic selection. After either limit runs out, ordinary cancellation consequences apply with no BuckMe or wallet deduction.

## Earlier comparisons

**[Daily and weekly comparison and recommended v0.5.6 matrix](periods.md)** · 26 December 2026 · `develop` at [`6872c28116b78c23337abf8daf023da16b013fd8`](https://github.com/diskondire/RydeME-Partner/tree/6872c28116b78c23337abf8daf023da16b013fd8)

**Recommendation for owner review.** Count each protected cancellation against both a daily maximum and a weekly budget. At Diamond, two per day within five per week covered 96.24% of eligible cancellations in the reference test and 25.65% in the frequent test. Keep one independent streak-preserving decline per day. The main trade-off is less protection at Silver and Gold. All values remain proposals. Native behavior and safe resets across saves remain unverified.

## Earlier audit and daily study

RydeME source · Former branch `testing/v0.5.5-dev.14`, preserved as tag `v0.5.5-dev.14` at [`975a1103502b9b006243120f53b14f5d8d2e96c8`](https://github.com/diskondire/RydeME-Partner/tree/975a1103502b9b006243120f53b14f5d8d2e96c8) · 26 December 2026

**A promotion can coincide with fewer available trips.** Ride ten awards Silver, and a separate rating check starts when the driver also has a review. A driver can retain Diamond while losing premium service access, pickup grace and dispatch priority.

**The [daily allowance simulations](daily-simulation.md) found a larger effect on ratings than earnings.** The proposed rules raised hourly earnings by 0.41% over a fresh career and added eight active minutes to reach Diamond. Reserving one Diamond use for a decline reduced frequent cancellers' protection from 74.5% to 57.1% while retaining 97.6% coverage under the reference behavior. These are modeled results. The [aggregate data](daily.csv) and [analysis script](compare.py) support independent checks.

## Confirmed source findings

One confirmed booking counts once regardless of passenger count or stops. The [configuration](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/core/config.luau#L22-L34), [career predicates](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/career/career.luau#L9-L27), [dispatch delay](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/storage/stats.luau#L314-L330), [party draw](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/dispatch/group.luau#L16-L59) and [service choice](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/dispatch/tiers.luau#L199-L247) govern different parts of progression. Effects accumulate.

| Membership | Rides | Extra Standard wait | Change at this tier |
| --- | ---: | ---: | --- |
| Bronze | 0–9 | 3 s | Group switch available. Full eligible Pool weight, no opt-out. Any length. |
| Silver | 10–29 | 2 s | Half the base Pool weight. Displaced weight goes to Group or to Solo if Group is disabled. |
| Gold | 30–74 | 1 s | Pool opt-out and Any, Short or Long preference. A preference triples that band's cards within existing limits. |
| Platinum | 75–149 | 0 s | Keep the higher rate of two eligible draws. When the planning cap is at least 7 km, Airport, Hospitality and Business get 1.4× relative weight. |
| Diamond | 150+ | 0 s | Top badge and goal state. Same gameplay effects as Platinum. |

- **Priority and pickup.** With fewer than three reviews, New adds zero. With three or more, Low below 4.20 adds 7 s, Standard covers 4.20–4.79 and High from 4.80 adds zero. The ordinary demand wait still applies. One review and a rounded 4.50 average earn 30 s grace per pickup at any tier.
- **Service and distance.** At ten rides with at least one review, [rating locks](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/storage/preferences.luau#L169-L188) start at 2.00 for Go, 3.00 for XL, 4.00 for Plus, 4.50 for Plus XL and 4.80 for Black. Lite and Bike have no rating minimum. Vehicle and seat requirements still apply. The usual 7 km ceiling becomes 3 km dense or 5 km sparse below 4.20, 7 km from 4.20, 8 km from 4.50 and 10 km from 4.80.
- **Money and safety.** No tier pays a direct multiplier, protects a cancellation or shortens the default 60 s post-wanted hold. A voluntary cancellation normally gives two stars before boarding or one aboard, pays zero and ends the streak. The [Platinum planning bias](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/rides/ride.luau#L321-L383) changes the mix of jobs. It cannot increase the quote for the same job.

## Offline evidence and reproduction

The two audits overlap. Count the [Career boundary matrix](../career-progression/README.md) once. In mock profiles, compare nine and ten rides at 4.10 with an eligible executive vehicle. Enabled services fell from four to three, Black disappeared and the dense cap dropped from 7 to 3 km. At 80 rides and zero reviews, the badge remained Platinum with New priority.

Sweep 2,000 midpoint rolls per tier and Pool-capable service under neutral purpose. For Go with Group enabled, Solo/Group/Pool weights shifted from 65/25/10 to 65/30/5 at Silver. Set seed 556 and enable only Go and Plus. Plus won 5,149 of 20,000 draws through Gold and 8,923 at Platinum and Diamond, near the theoretical 25.53% and 44.55%. This measures the initial draw before routing and acceptance.

In a deliberately synthetic reward fixture, every tier returned the same $66 gross, $11 tip and $750 incentives. Turning off the matching Pool or Group preference during a pending offer could invalidate acceptance. An already accepted ticket kept its quote. See [wording discrepancies](../terminology/README.md).

**Native gameplay evidence.** Neither audit measured income per minute, player behavior or real credit on this build. The pending-offer behavior was reproduced offline.

## Owner-approved decisions and open proposals

Only the [shared benefits architecture](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/docs/ai/0.5.6-perks-integration.md) was accepted for this work. The current ladder is the control. **The following candidate values are unapproved.**

| Candidate rule | Bronze | Silver | Gold | Platinum | Diamond |
| --- | ---: | ---: | ---: | ---: | ---: |
| Protected cancellations per game day | 0 | 1 | 1 | 2 | 3 |
| Reduction after wanted clearance | 0% | 10% | 20% | 30% | 40% |
| Result at a 60 s setting | 60 s | 54 s | 48 s | 42 s | 36 s |

One proposal limits protection to an explicit, timely cancellation before first arrival or boarding, with no review, earnings or progress and a broken streak. Silver could restore normal Pool weighting. Diamond could have two preference presets and spend one shared use on a streak-preserving decline once per day. The incident tier would set the hold, with a 15 s floor and no reduction to longer safety holds. The [Career alternative](../career-progression/README.md) proposes weekly limits and different Diamond benefits. This study compared daily policies only.

**First study recommendation.** Retain the ride thresholds and try two protected cancellations plus one dedicated decline at Diamond. The third use could never waive a cancellation. Retain the current fares and explain the ride-ten rating checks before promotion. The proposed relief may soften that transition or encourage selective cancellations. Actual frequencies remain unknown. The [follow-up](periods.md) tests this revision against weekly limits.

**Compatibility.** Preserve existing rides, ratings, quotes, holds and profile boundaries. The charged cancellation total mixes voluntary, passenger and safety events, so it cannot establish an allowance balance. Career → Perks & Rewards and Developer Home → Driver → Preview Benefits must share one calculation and renderer. Preserve immediate tier selection. The visibly simulated preview reads live progress, never reseeds on entry and has no reward actions, writes or effect on dispatch.

**Unverified APIs and recommended next action.** Establish reliable game-day, save and profile identity across reloads, interrupted writes, rollback and duplicate input before offering daily uses. Review the pending-offer conflict first. Preserve existing profiles and simulated isolation. No migration or grant is authorized here.
