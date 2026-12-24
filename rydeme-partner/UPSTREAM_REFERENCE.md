# Upstream reference

For future gameplay changes, first compare the corresponding source by armaku-mods in the upstream archive with the fork. Record the upstream version or blob, relevant behaviour and intentional differences here. Keep upstream snapshots intact and test local changes independently.

## 0.4.0-dev.1 phone and dispatch

Compared the local upstream 0.5.0 snapshot in [screen](../upstream/scripts/lib/ober_screen.luau), [app](../upstream/scripts/lib/ober_app.luau), [ride](../upstream/scripts/lib/ober_ride.luau) and [pay](../upstream/scripts/lib/ober_pay.luau). Upstream displays a shift action and totals and uses a base plus distance fare. RydeME Partner adds the four-tab phone, an online waiting state before cab dispatch and a display mapping for the existing service IDs. Keep the R3 ticket, seat checks, shared-offer deadline and single settlement. The 0.4 label merge selects Economy for new RydeGo quotes and leaves historical multipliers intact.

## Current development baseline

Compare 0.5.4-dev.1 to 0.5.3-dev.1 at 3a02600. [OberDriver 0.7.0 ober_stops](https://github.com/armaku-mods/OberDriver/blob/8cdaa6b1c7faccb66f191bf559605267198d0fad/scripts/lib/ober_stops.luau) by armaku supplied the forward progress, stop separation, bounded leg and longest checked route ideas. Keep the original contextual destination first, then sample residential stops. Skip upstream rush selection, reordering and backtracking. Use existing RydeME booking preferences, seat ownership, simulated road checks, pricing and final payment. See [results](../docs/testing/0.5.4-dev1-evidence.md).

Use [v0.5.2](releases/v0.5.2/) at 1ed6e36 for [candidate comparisons](../docs/testing/0.5.3-dev1-evidence.md).

### VISE 0.9.8

Compared [0.9.7 to 0.9.8](https://github.com/letilav0/VISE/compare/v0.9.7...v0.9.8) at 55d46f9 and 3e5177e. ABI 1.10 remains supported. No removed or deprecated Partner binding or changed Luau storage/import code surfaced. Pause entries default to a submenu, pause close and focus handling changed, phone dots are optional and the SMS flag changes chat navigation. Keep Partner app notifications at flag zero. Of 45 runner library files only phone_comms.luau changed. Ship that file with the VISE licence and reuse the other identical files. The installer leaves runner files untouched.

[GPS to blip](https://github.com/letilav0/VISE/blob/3e5177ef8791db513c12c6522a041d66af00e963/docs/gps-route.md) follows updates without rebuilding the route. Only free slot 1 gains straight-line distance. Stop the owned route before removing its marker. Retain coordinates for unavailable or rejected calls and slot 2. Never use the player destination setter.

### OberDriver 0.7.0

Compared [armaku’s MIT sources at 8cdaa6b](https://github.com/armaku-mods/OberDriver/tree/8cdaa6b1c7faccb66f191bf559605267198d0fad/scripts/lib). Preserve attribution and the historical snapshot.

| Modules | Decision |
| --- | --- |
| ober_group, ober_person | Adapt individual state and minimum-distance seat permutations. Retain sequential validated placement, outfit copy/release and the existing recovery clock. Skip ring placement with repeated synchronous line probes. |
| ober_donor, ober_peds | Avoid recent riders and prefer distinct models with contextual fallback. Cap the additional held donor at one during Group pickup. Avoid per-frame pool scans. |
| ober_board, ober_cabs | Reuse fore/aft entry offsets and physical seat IDs. Keep rear-corner crossing and existing eligibility. Do not add synchronous shape tests for Group routes. |
| ober_inside, ober_doors, ober_fare | Reserve activity handles in transit and try lateral paths. Limit scenario lookups to four per rider per tick. Require a confirmed unlocked entrance, leave door motion to the game and bound the offset retry. |
| Ride rules | Omit upstream stop-by-stop payment, price changes, extra stops and booking weights. |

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
