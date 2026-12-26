# Taxi Operations

[Research register](../README.md) · RydeTaxi feasibility · **v0.6.0** · Host review complete · native tests open

RydeME source · `testing/v0.5.5-dev.14` at [`975a1103502b9b006243120f53b14f5d8d2e96c8`](https://github.com/diskondire/RydeME-Partner/tree/975a1103502b9b006243120f53b14f5d8d2e96c8) · 26 December 2026

**Feasibility is conditional.** The app flow can reuse dispatch and settlement. A roadside hail adds a visible passenger before acceptance. The two unresolved requirements are reliable taxi identification and safe ownership of that passenger through cancellation.

**[VISE v1.0.0 follow-up](vise-1.0.0.md) · 26 December 2026.** The tag includes fitted-kit and exact passenger lookups. Its first release attempt failed package verification after 252 offline tests passed. All 38 catalogue controls matched the earlier study. Cancellation, late arrival and reload can still break passenger ownership. The proposed hold remains a research recommendation.

## Owner-approved scope

The [roadmap](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/ROADMAP.md#L18) calls for app bookings and random street hails. The [service brief](https://trello.com/c/wB45WV8z) describes taxi-only service at standard fare. A Solo-first design, exact eligibility rules, cutoff distances, stands, roof lights and metering remain proposals.

## Confirmed source findings

- [Vehicle checks](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/vehicles/cabs.luau#L144-L267) and [service selection](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/dispatch/tiers.luau) can filter offers. Stanier G2 and Sojourn have alternate configurations. The base model, paint or lit sign cannot establish the fitted kit.
- [Passenger acquisition](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/passengers/manager.luau#L167-L238) compares nearby candidates against an earlier scan. The [identity filter](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/passengers/peds.luau#L111-L140) narrows candidates. On VISE 0.9.10, `VISE::_CREATE_PED` reports a queued request. No direct entity result is established by that return.
- The [ride coordinator](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/rides/ride.luau#L645-L706), [journal](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/notifications/journal.luau) and [payment module](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/economy/pay.luau) already own booking and settlement. No supported end-to-end native taxi dispatcher was identified.

## Offline evidence and method

The initial feasibility study traced these paths, compared four candidate presets across two base models and reviewed 60 game-native references. This was a source survey with illustrative calculations. It did not measure hail frequency or run a driving simulation.

At normal demand, the illustrative standard quote is the greater of $40 and rounded $24 + $14 per paid kilometre. Add the rounded approach charge of $0.006 per metre beyond 500 m, capped at $18. A 2 km street ride with no approach charge gives $52. The same distance with a 1 km app approach gives $55.

At 10 m/s, a 1.5 s response and 3 m/s² deceleration require about 32 m before a safety margin. At 12 m/s the estimate is 42 m. A fixed 40 m signal distance could be too late. Measure approach geometry and stopping time before choosing thresholds.

## Native gameplay evidence and unverified APIs

No completed RydeTaxi trial was established. Existing ride results cannot validate pre-booking actors. The [VISE audit](../vise/README.md) separates release 0.9.10 from later upstream interfaces. Verify `_GET_VEHICLE_MOD_KIT_HASH` against fitted civilian, police, damaged and modified controls. For `_CREATE_PED_TRACKED`, poll `_CREATE_RESULT` to a terminal state. Releasing a request with `_CREATE_RELEASE` does not dismiss an actor. Cancellation while pending can leave a late arrival. Actual target-host support and cleanup remain open.

## Compatibility follow-up

See [Host compatibility and test controls](compatibility.md) for the request lifecycle, ownership failure cases, vehicle evidence and [reproducible catalogue check](check_controls.py).

The source addendum compared 3,344 unique preset references in 365 kits across 327 models. All four taxi presets and 34 related civilian or police controls matched their factory rows. The lists share provenance. A kit-specific list of available presets might distinguish the two taxi fits, but that depends on the getter's actual semantics and safe host access. Test modified lookalikes before relying on it.

On 0.9.10 the [submission path](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/core/src/ped_spawn.cpp#L450-L491) and [collector](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/core/src/ped_spawn.cpp#L320-L354) do not link a completed task to an exact actor in the legacy poll ticket. The review found explicit resolution only in tests. The recommendation is to require a verified tracked-creation host for a two-channel release. Keep a cancelled request observable until its actor is accounted for. The first suitable released host and same-world shutdown behavior remain open.

## Hypothesis and proposed flow

A controlled civilian could avoid altering bystanders. Ambient recruitment risks disrupting existing tasks, and a nearby same-model actor can confound an ownership inference.

1. While available, choose one app plan or one safe pavement opportunity. Skip unsafe approaches. The street path prepares and verifies one actor, then signals before the driver stops.
2. At a safe stop, require a fresh response. Recheck driver, vehicle, route, actor, seat, deadline and quote. Only one source can own an offer.
3. On acceptance, bind the same actor to one ticket, verify entry, travel, settle once and confirm exit. On withdrawal, retire callbacks and account for delayed results. Suspend further hails if ownership remains ambiguous.

**Recommended next action.** Compare fitted variants and negative controls, then test delayed cancellation beside a same-model bystander. Proposed coverage includes ten forced trips per channel, at least 30 unforced opportunities and at least 50 mixed invitations covering decline, expiry, delay, duplicates and obstruction. Count skipped opportunities. Require one receipt per success, zero bystander changes and no unresolved actors. These are suggested tests. The completed compatibility review leaves native validation open.
