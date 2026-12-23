# Upstream reference

For future gameplay changes, first compare the corresponding source by armaku-mods in the upstream archive with the fork. Record the upstream version or blob, relevant behaviour and intentional differences here. Keep upstream snapshots intact and test local changes independently.

## 0.4.0-dev.1 phone and dispatch

Compared the local upstream 0.5.0 snapshot in [screen](../upstream/scripts/lib/ober_screen.luau), [app](../upstream/scripts/lib/ober_app.luau), [ride](../upstream/scripts/lib/ober_ride.luau) and [pay](../upstream/scripts/lib/ober_pay.luau). Upstream displays a shift action and totals and uses a base plus distance fare. RydeME Partner adds the four-tab phone, an online waiting state before cab dispatch and a display mapping for the existing service IDs. Keep the R3 ticket, seat checks, shared-offer deadline and single settlement. The 0.4 label merge selects Economy for new RydeGo quotes and leaves historical multipliers intact.

## Current development baseline

Use [v0.3.4.11 R3](releases/v0.3.4.11-r3/) for regression comparisons.

## Historical v0.3.4.7 baseline
 Preserve the 69-file manifest in `tools/baselines/0.3.4.7.json`. The workspace, installer and installed runtime matched byte for byte on 21 December 2026. Installer SHA-256 is `c807f33083593332bc496e3692cfe6f77a87306e9248aaa140c0fc1a7a2c536e`.

VISE 0.9.1 session 27 confirmed both passengers boarded in each of two one-stop Group pickups. Gellhorn recovered after 16 pavement misses via the first side of rider 1. All four creation requests succeeded on their first attempt, taking 25.9 to 38.1 ms each. Keep testing native hitches and the vacated-spot fallback. Preserve the separate passenger seats, 25-second recovery and single fare.

## v0.3.4.7 One-stop group placement

The last v0.3.4.6 pickup at Pawn & Gun had no second creation request. Both sweeps ended with a height rejection. The old log recorded only the final rejection of each sweep. A separate 77.8 ms create was for rider 1.

- [Upstream 0.5.0 spot selection](https://github.com/armaku-mods/OberDriver/blob/main/scripts/lib/ober_spot.luau) uses the last point on a foot route from the kerb. The fork keeps this for rider 1 and records whether the path succeeded. Its 2 m upper-floor threshold also informs the group height limit.
- [Pavement selection](https://github.com/armaku-mods/OberDriver/blob/main/scripts/lib/ober_pick.luau) remains the fast path. The first four aims are 2 m around rider 1 when near the original spot. If those fail within 100 m, [OberDriver's path search](https://github.com/armaku-mods/OberDriver/blob/main/scripts/lib/ober_nav.luau) checks up to two lateral aims along the kerb. Pending requests expire after 2.5 s each. Cancellation and unload return the path slot.
- [VISE 0.9.1 NPC Director](https://github.com/letilav0/VISE/blob/v0.9.1/scripts/lib/npc_director.luau) resolves terrain before creation. The group fallback uses a single exact [world_nav](https://github.com/letilav0/VISE/blob/v0.9.1/scripts/lib/world_nav.luau) ground probe at each candidate. It rejects unconfirmed ground, roads, interiors, detected obstructions, pedestrians and nearby vehicles. After both pavement sweeps, it may use rider 1's original path endpoint if free. A raw offset is never passed to creation.

The two-side search, 1.25 m separation, 2.8 m vehicle clearance, 0.8 m ground tolerance and reuse rule are fork decisions. The limits remain 32 pavement probes and two creation requests for rider 2. The 25-second boarding fallback, original fare and reserved seats remain unchanged.

Run `node tests/run.mjs` from rydeme-partner. The recorded coordinates inform one synthetic test. Terrain, collision, animation and frame times require an in-game check. At a Group pickup look for `rider 2 safe spot`, `beside rider 1`, or `vacated rider 1 spot`, followed by `rider=2`, two seated confirmations and one receipt. If no spot is found, compare rejection counts and the signed height range for each sweep.

## v0.3.4.5 group boarding

Compared [armaku's ride logic](https://github.com/armaku-mods/OberDriver/blob/main/scripts/lib/ober_ride.luau) with the local 0.5.0 snapshot. The GitHub ride file blob was de0747de60205c9a370c813fd4989f8332e3a5fb. In 0.5.0 see MEET_RANGE at line 48, side selection around 1104 and the slow approach around 1364.

The original driver starts a walk within 25 m below 10 m/s and checks the approach side before entry. Groups adopt an early walk with a 3 m stopping radius. They retain the v0.3.4.4 rear crossing, separate seats, door checks and 25 stopped second fallback. Final walk pace 1.75 is experimental. Only the game controls the door animation. Compare early approach, at door and seated timestamps in vise.log for left and right pickups.
