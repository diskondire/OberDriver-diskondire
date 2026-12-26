# Shuttle Services

[Research register](../README.md) · RydeVan and RydeBus feasibility · **v0.6.1** · Study complete · native trials pending

RydeME source · `testing/v0.5.5-dev.14` at [`975a1103502b9b006243120f53b14f5d8d2e96c8`](https://github.com/diskondire/RydeME-Partner/tree/975a1103502b9b006243120f53b14f5d8d2e96c8) · 26 December 2026

**Start with four, then five riders in the Vapid Shuttle.** Rental Bus is the leading larger-vehicle candidate. Published seat counts and successful task calls cannot certify a passenger journey.

## Owner-approved scope and confirmed source findings

The [roadmap](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/ROADMAP.md#L19) restricts RydeVan and RydeBus to important airport and hotel transfers and excludes residential endpoints. The study chose one party between one terminal and one hotel in either direction. Van 4–5, Bus 6–8 and the fare examples are proposed test ranges.

- The [location index](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/locations/index.luau) contains 1,372 rows. The 241-member residential pool occurs in both ordinary link sets, accounting for 241 of 298 airport links and 241 of 465 hotel links. These are set memberships. The [ordinary planner](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/dispatch/context.luau) can fall back or classify a trip after linking. A transfer label alone cannot enforce endpoint policy.
- Review seven airport slots and sixteen hospitality-tagged slots. Only seven active stays are hotels. Three candidate terminal positions × seven hotels × two directions yielded 42 survey candidates. None has certified bus access.
- The screen reconciled 329 vehicle models, 80 named variants and 3,344 model–preset combinations across 365 kits. Check exact body and entry layout against [cab access logic](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/vehicles/cabs.luau). Rental Bus warrants inspection because its reported four doors may restrict the current filter. Airport Bus and Bus are secondary candidates. No six-rider configuration qualified from source alone.

## Historical native gameplay evidence

Two [parked trials](https://github.com/diskondire/RydeME-Partner/issues/2) showed simultaneous occupants in seats 0–4 and natural exits. Entry commands were staggered. In an empty-cabin control, riders assigned to 6 and 5 failed to enter for 30 s despite free, non-warp flags. Reassigned to 4 and 3, they entered in 6.5 and 5.9 s. The evidence weakens a crowding explanation.

[Session 43](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/docs/testing/0.5.5-dev10-session43.md) documented a three-rider Developer Group journey with simulated payment outside the proposed airport–hotel pairs. No four-, five- or six-plus-rider full transfer is certified. The follow-up harness covers a parked census, individual seat probes and a five-rider out-and-back test. The simulated return case exercised five Rental Bus riders. It provides no native seat evidence.

## Offline harness verification

The isolated harness passed 36 deterministic scenarios using Node 24.18.0 and luau-web 1.5.1, plus one idle-host test. Static validation against VISE v0.9.10 and game profile 1.0.2.1 covered six files and 84 native name occurrences with zero warnings or errors. Reproduce with simulated clocks, seat loss, delayed arrivals, partial groups, cancellation, blocked exits and an ambiguous bystander. Treat missing evidence as incomplete and a successful lower-seat control as a failure for the original seat. These checks cannot certify entry geometry, native timing or real vehicle capacity.

## Offline economics and reproducible assumptions

Use 10,000 paired attempts per row with seed 61055, normal demand and the same random draws. Sample the 42 directions uniformly with replacement. Approximate travel by 1.30 × horizontal distance, rounded to metres (556–6,507 m). Match ordinary service distances for comparison. Divide **total net including tips by total active minutes**, including search, approach, boarding, travel, failed attempts, exit and empty returns. Exclude operating reserves and extra incentives in the base case.

| Model input | XL Group, 3 riders | Van, 5 | Bus, 6 |
| --- | ---: | ---: | ---: |
| Search success | 100% | 55% | 40% |
| Empty return after completion | 0% | 15% | 25% |
| Reference speed, m/s | 18 | 16 | 13 |
| Boarding before dwell factor | 13 s | 21 s | 29 s |
| Unserved pickup chance | 2% | 4% | 7% |
| Rate × and party addition | 1.30× + $6 | 1.70× + $14 | 2.15× + $12 |
| **Base case, net/min including tips** | **$20.97** | **$20.61** | **$18.04** |
| Better return supply | control | $22.73 | $21.00 |
| Every shuttle returns empty | control | $14.11 | $13.15 |

For the improved case, set Van/Bus search success to 80/70% and empty return to 5/8%. Sample triangular pickup km at 0.25/0.8625/2 for ordinary service and 0.25/1.125/2.75 for shuttles. Use triangular speed factors 0.76/1/1.16 and dwell factors 0.72/1/1.45. Search takes 12–25 s plus 5 s, with failed searches costing mean delay plus 15 s. Model approach as 8 s plus distance at 90% of cruise, loaded time as 15 s plus distance at cruise, and empty return as 10 s plus that travel time.

At 1× demand apply the rate to $24 + $14 per paid km, round and enforce a $40 floor. Add the ordinary approach charge and one party addition capped at $16. At 3 km with 1 km approach the three quotes are $95, $129 and $157. The times, failure rates, routes and supply are assumptions. No six-rider timing sample exists.

## Hypotheses, unverified APIs and recommendation

Improving legal return availability may matter more than a fare increase. Seat flags may reflect positions without usable entry paths. The cause of the 5/6 failures is unresolved. Verify natural entry, independent occupant reads, retention in motion, safe arrival, exit and cleanup in both directions. Record lower-seat recoveries separately from failed higher seats. Compare observed net per minute against XL before pricing. Keep service eligibility open until a specific configuration passes the full test.
