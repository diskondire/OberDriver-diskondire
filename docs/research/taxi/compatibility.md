# Taxi host compatibility and test controls

[Taxi Operations](README.md) · [Vehicle controls](vehicle-controls.csv) · [Offline catalogue check](check_controls.py)

**Recommendation from the 26 December 2026 review.** For the existing Luau architecture, require a host that can return the pedestrian created by a specific request. VISE 0.9.10 lacks a verified path for this. Its existing vehicle reads could still identify a factory taxi. A direct fitted-kit getter is the preferred option. No minimum published host version or completed native RydeTaxi trial was established.

The approved scope covers app bookings and random roadside hails in taxis at the standard fare. The following assumes stock factory variants, one passenger per trip and a visible street rider before acceptance. The implementation and acceptance criteria remain proposals.

## Evidence baseline

- RydeME code under review was `testing/v0.5.5-dev.14` at [`975a1103502b9b006243120f53b14f5d8d2e96c8`](https://github.com/diskondire/RydeME-Partner/tree/975a1103502b9b006243120f53b14f5d8d2e96c8), preserved as `v0.5.5-dev.14`. The documentation baseline on `develop` was [`68e9c25612670279e050dd6ba8ca034f6a60628d`](https://github.com/diskondire/RydeME-Partner/commit/68e9c25612670279e050dd6ba8ca034f6a60628d).
- For game build 1.0.2.1, compare [VISE v0.9.10](https://github.com/letilav0/VISE/tree/331c34c436040ece900668ce9da5e3d89cd6210f) with [upstream main at 9c515b8](https://github.com/letilav0/VISE/blob/9c515b8deddfce8b5585e87f704d862b12e049c3/CHANGELOG.md#L9-L54). The [tracked-creation](https://github.com/letilav0/VISE/commit/541bc54dda0c4f1381b139e671622443f7b71799) and [kit-reader](https://github.com/letilav0/VISE/commit/b1d4212f3fc648d8db616d971788fafadee974f5) commits were respectively 55 and 71 commits ahead of the release tag. Verify the actual host exports before enabling Taxi.

## Vehicle evidence

The [catalogue](https://github.com/ACDevkit/Kerosene/blob/aabebecc18709a9af2806f5972e1ed8faa83bd23/data/vehicle_parts.txt#L1-L4) contains 3,344 distinct preset IDs across 365 kits and 327 models. These two models account for 38 factory rows. The [VISE list](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/plugins/vise-menu/src/factory_versions.hpp#L1-L10) credits Kerosene, so the comparison verifies catalogue agreement. It gives no live classification accuracy.

| Model | Candidate taxi kit | Taxi presets | Negative controls |
|---|---|---|---|
| [Stanier G2](https://github.com/ACDevkit/Kerosene/blob/aabebecc18709a9af2806f5972e1ed8faa83bd23/data/vehicle_parts.txt#L23782-L23784) | `0xC9034744` | `0x56C55834`, `0x9B0D3072`, `0x6A501E37` | 13 civilian and 4 police |
| [Sojourn, model minivan](https://github.com/ACDevkit/Kerosene/blob/aabebecc18709a9af2806f5972e1ed8faa83bd23/data/vehicle_parts.txt#L23696-L23697) | `0x000EFAC4` | `0x1E3584FF` | 17 civilian |

**Offline reproduction.** With Python 3.9+ and local copies of the two linked files at the cited revisions, run the command below from this folder. Supply the file paths as the two arguments. The script compares kit rows with each model’s exact factory ID counts and checks the aggregate CSV. It reads only local files.

```text
python -B check_controls.py vehicle_parts.txt factory_versions.hpp
```

**Unverified 0.9.10 options.** Compare [current vehicle item](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/docs/re-shards/vehicles-customization-1.0.2.1.md#L162), [fitted make item](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/docs/re-shards/sweep-veh-obj-systems-1.0.2.1.md#L491) and [preset make item](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/docs/re-deep/vehicle-paints-cosmetics-1.0.2.1.md#L132) across all 38 variants. Check [installed parts and slot](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/docs/re-deep/player-swap-and-mods-1.0.2.1.md#L294-L297) separately. Taxi Number slot `0x2F888063` has candidate items [`0xF3144A03` for Stanier](https://github.com/ACDevkit/Kerosene/blob/aabebecc18709a9af2806f5972e1ed8faa83bd23/data/vehicle_parts.txt#L22318) and [`0x258DD803` for Sojourn](https://github.com/ACDevkit/Kerosene/blob/aabebecc18709a9af2806f5972e1ed8faa83bd23/data/vehicle_parts.txt#L3666). Model-level parts lists combine kits. A sign or number can be fitted separately.

The possible-preset list might identify a kit if it changes with the fitted variant. [Kerosene](https://github.com/ACDevkit/Kerosene/blob/aabebecc18709a9af2806f5972e1ed8faa83bd23/src/vehpresets.cpp#L67-L97) treats one array field as the count. [Newer VISE Menu](https://github.com/letilav0/VISE/blob/9c515b8deddfce8b5585e87f704d862b12e049c3/plugins/vise-menu/src/scarlett_runtime.cpp#L2854-L2901) treats it as the stride. A stride of four could look like a valid count on the police control. Resolve the layout independently before trusting this list. Prefer the [direct fitted-kit reader](https://github.com/letilav0/VISE/blob/9c515b8deddfce8b5585e87f704d862b12e049c3/core/src/vehicle_handling_natives.cpp#L1083-L1122) together with the full model key and ordinary vehicle exclusions. Suppress Taxi on zero, conflicting or unavailable readings.

## Where ownership can fail

**Released source.** Trace the [queue and ticket](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/core/src/ped_spawn.cpp#L145-L164), [poll and collector](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/core/src/ped_spawn.cpp#L239-L354) and [test resolver](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/core/tests/ped_spawn_tests.cpp#L450-L490). Production releases the completed task without binding its entity to the ticket. The test supplies a 32-bit result explicitly. A [Luau entity](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/plugins/luau/src/plugin.cpp#L4313-L4328) occupies 16 bytes. Both [NPC Director](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/scripts/lib/npc_director.luau#L550-L652) and [the live ViceHook compatibility path](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/compat/vicehook/src/vicehook_dll.cpp#L2311-L2361) search nearby actors by model.

**Constructed failure case.** A second request produces a matching hidden actor after RydeME’s initial scan but before its own passenger arrives. The [manager](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/passengers/manager.luau#L246-L304) could dress or delete the sole apparent match. [Quarantining the model](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/passengers/pilot.luau#L343-L401) limits retries but cannot recover the late actor. This is a source-based counterexample. No such gameplay incident was demonstrated.

**Newer source.** [Tracked creation](https://github.com/letilav0/VISE/blob/9c515b8deddfce8b5585e87f704d862b12e049c3/core/include/vise/tracked_spawn.hpp#L3-L27) retains the task result. [Release](https://github.com/letilav0/VISE/blob/9c515b8deddfce8b5585e87f704d862b12e049c3/core/src/tracked_spawn.cpp#L607-L668) hides a pending ID while the actor can still arrive. The host’s [synthetic tests](https://github.com/letilav0/VISE/blob/9c515b8deddfce8b5585e87f704d862b12e049c3/core/tests/tracked_spawn_tests.cpp#L262-L349) cover a ready pedestrian and pending object release. Same-world reload and real passenger disposal still need evidence.

## Proposed flow and native controls

| Stage | Required observation for the proposed trial |
|---|---|
| Identify the cab | Test all four positives and 34 controls, natural spawns, re-entry, modified civilian lookalikes, missing signs and lights on or off. Require repeatable supported positives and zero false positives. |
| Acquire once | Reserve one dispatch slot. Preserve app planning. For street pickups validate a nearby pavement, route and braking margin. Submit one `_CREATE_PED_TRACKED` request and poll `_CREATE_RESULT`. Only state 2 permits binding the returned handle after validation. |
| Withdraw or accept | Pending state 1 stays observable after cancellation for disposal only. Unknown state 0 and failure 3 never authorize proximity-based adoption. Keep the rider off the road until a stable stop and fresh acceptance. Pass-by before an offer has no penalty. |
| Stress ownership | Include a same-model bystander, reversed arrival order, delayed creation beyond five seconds, substitution, refusal, save swap and reload. Exercise at least 50 mixed cancellations. Require zero unrelated actor changes, orphans, leaked requests and unaccepted trip records. Suspend hails on unresolved ownership. |
| Finish once | Confirm the same actor in the assigned seat. Verify one ticket and one settlement. Force a blocked exit beyond the [leave timeout](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/rides/ride.luau#L1751-L1784). Preserve the seat until safe exit and ensure no repeat credit. Verify game balances separately from Developer simulation. |

If unloading the script loses an in-flight actor, require a proven same-world handoff or host-managed cancellation before release. The proposed sample sizes screen for common failures and cannot establish the absence of rare races.
