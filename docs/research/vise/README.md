# VISE capability research

[Research register](../README.md) · Compatibility audit · **v0.5.5–v0.9.1** · Audit complete · payout research in progress

RydeME source · `testing/v0.5.5-dev.14` at [`975a1103502b9b006243120f53b14f5d8d2e96c8`](https://github.com/diskondire/RydeME-Partner/tree/975a1103502b9b006243120f53b14f5d8d2e96c8) · 26 December 2026

**The host version determines which research can move to a trial.** A game native can be named in a profile while the installed host lacks a helper. Even a successful call can leave no observable result.

## Confirmed source findings

The audit examined GTA VI 1.0.2.1 on Windows x64. It compared [VISE v0.9.8](https://github.com/letilav0/VISE/tree/3e5177ef8791db513c12c6522a041d66af00e963), [v0.9.10](https://github.com/letilav0/VISE/tree/331c34c436040ece900668ce9da5e3d89cd6210f) and [upstream main at 9c515b8d](https://github.com/letilav0/VISE/tree/9c515b8deddfce8b5585e87f704d862b12e049c3). These labels describe the snapshots inspected.

| Area | What the evidence establishes | Unverified capability or next observation |
| --- | --- | --- |
| Payment | [RydeME payment](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/economy/pay.luau#L134-L176) uses a direct balance path. The [transaction contract](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/docs/luau-cookbook.md#L1755-L1779) distinguishes returned balances from credited amounts. Credit can be partial. | Compare actual delta, receipt, purchase before reload and persistence. Check refusal, unavailable inventory and near-cap behavior. |
| Taxi, hails and gestures | Released creation queues work. [Tracked creation](https://github.com/letilav0/VISE/commit/541bc54dda0c4f1381b139e671622443f7b71799) and [fitted-kit lookup](https://github.com/letilav0/VISE/commit/b1d4212f3fc648d8db616d971788fafadee974f5) are later upstream work. | Verify one exact actor, gesture interruption and safe exit. Test roof light state separately from taxi eligibility. See [Taxi](../taxi/README.md). |
| Seats and task recovery | Seat flags and accepted task calls can disagree with actual entry. | Verify exact occupants throughout a [Shuttle trip](../shuttle/README.md), including cancellation, obstruction and exit. |
| Clock, weather and map | [Demand](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/dispatch/demand.luau) reads clock and rain. [Map observations](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/docs/ui/map.md#L3-L42) support points. [Radius helpers](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/scripts/lib/world_nav.luau#L633-L702) exist. | Check transitions, visible fill, alpha, cleanup and frame cost separately. Retain text guidance if a heatmap fails. |
| Phone and camera | [Custom contact hooks](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/core/src/core_dll.cpp#L1162-L1203) exist. The [generic stock send path](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/core/src/game_ui.cpp#L12868-L12880) refuses requests. | Verify transient replies, reopening and persistence independently. Camera detection alone supplies no gallery image. |
| Encounters, interiors and ownership | [Wanted policy](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/career/career.luau#L181-L223) and [surveyed doors](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/locations/doors.luau#L60-L116) provide existing constraints. | Test a harmless interruption, safe curb fallback and owner identity on reload. A model or accessible door alone does not establish persistent ownership or safe access. |

## Offline method and results

Compare the [game profile](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/profiles/natives.1.0.2.1.json) by unique hash, join names to each [Luau SDK](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/sdk/luau/vise.d.luau), then inspect implementation, registration and [call semantics](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/plugins/luau/README.md#L211-L224). Cross-check against the [independent definitions](https://github.com/ragetools/vi-natives/tree/a8b349159fd28da7a86da203204b39dc5d92173c). Record missing names and disagreements before classifying support.

- All three profiles contained the same 6,829 unique game hashes. The independent definitions differed on ten names. All 137 game entries used in the matrix matched released C++ constants.
- Distinct host declarations numbered 77, 82 and 165 in version order. Of 44 cited built-ins, 20 appeared in all three and 24 only on the inspected upstream main.
- The 63 capability rows across 13 areas comprised 17 released, 7 main-only, 10 mapped, 12 backed by mod source, 5 reported, 10 composite, 1 external and 1 blocked. This was a source comparison. No proposed proof of concept ran.

## Historical native gameplay evidence

[Session 50](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/docs/testing/0.5.5-dev10-wardrobe.md#L93-L105) covered three Group pickups followed by cancellations. [Session 85](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/docs/testing/0.5.2-dev1-dev7-evidence.md#L122-L125) recorded credit and same-save reload, leaving visible balance and a second slot open. The [parked trials](https://github.com/diskondire/RydeME-Partner/issues/2) count once even when summarized elsewhere.

**Hypothesis and recommended next action.** The host warns that direct credits can interfere with BuckMe purchases. The incidence in RydeME is unknown. In separately authorized disposable saves, compare a control, direct credit and transaction credit, then try an ordinary purchase before reloading. Capture actual delta and post-reload state. Keep the [ambiguous retry risk](../technical-review/README.md) separate.

**Owner-approved decisions.** The [roadmap](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/ROADMAP.md) separates demand selection from later map work. No host upgrade, payment rewrite or capability acceptance follows from the audit.
