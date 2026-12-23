# RydeME Partner performance report

> Historical measurements for **0.4.0** dev.7–dev.10 on VISE 0.9.5. The capture plan and draft reply below belong to that investigation. See [open checks](../ai/master-specification.md#open-checks) for current work.

## Session 45

**22 December 2026 · VISE 0.9.5 · [dev.10](https://github.com/diskondire/RydeME-Partner/commit/1244e54)**

The owner confirmed that the update works as intended. Session 45 logged three app openings, one settled solo ride and confirmed rider deletion 10.2 seconds after payment. The bank bucket refused the credit, then the wallet accepted $34 including a $3 bonus. No script errors or failed settlement appeared. This session did not exercise group pickups.

Both investigations remain open by owner decision.

| Log lines | Observation | Follow-up |
| --- | --- | --- |
| 115, 120, 177 | VISE Menu led two warnings. The first lasted 171.702 ms before RydeME loaded. The second lasted 19.691 ms after load. | [Menu spikes](https://trello.com/c/vDhqWEM0) — Compare idle gameplay with the phone open and closed. |
| 286–291 | The first solo spawn coincided with a 22.309 ms hitch led by vise-luau (22.233 ms). Preparation took 1.76 ms and the timed VISE::_CREATE_PED call took 19.94 ms. Lookup and outfit application later took 0.03 and 0.10 ms. | [Passenger spawn](https://trello.com/c/kPuvsezm) — Repeat with cold and warm models on solo and group pickups. |

The 135.23 ms elapsed gap before the rider was ready spans ticks. It is not a measured frame stall. One sample cannot establish a trend or isolate costs inside the native call.

## Session 42

**21 December 2026 · Session 42 · RydeME Partner 0.4.0-dev.7 · VISE 0.9.5 · GTA VI 1.0.2.1**

**Keep the first-spawn hitch open.** One of four rider requests coincided with a 42.609 ms severe hitch. The log identifies the Luau plugin as the largest contributor. It cannot tell us how much time the creation call itself took. The recurring warnings elsewhere point to a separate area to investigate in VISE Menu.

## What the session recorded

The local `vise.log` snapshot has 627 lines and ends at 841.9 seconds on RydeME's clock. Both group rides completed. The log contains 15 severe hitch warnings. The table groups them by the top plugin recorded in each warning. Timings refer to the entire logged hitch.

| Timing and top plugin | Warnings | Range | Median |
| --- | ---: | ---: | ---: |
| Before the RydeME loaded message, vise-menu | 1 | 180.454 ms | 180.454 ms |
| After load, vise-menu | 13 | 16.742–19.521 ms | 17.878 ms |
| After load, vise-luau | 1 | 42.609 ms | 42.609 ms |

The startup spike came before the mod reported loading (lines 115 and 120). During play, VISE Menu accounted for 221.594 ms of 233.792 ms across the 13 warnings that named it as the top contributor, or approximately 95%. The log does not establish what the menu was doing in those frames. Six ten-second script tick summaries ranged from 36.2 to 41.9 Hz. These sparse samples cannot establish game FPS, GPU cost, 1% lows or the effect of ray tracing.

## Rider creation

| Trip and rider | Request → confirmed, game clock | Severe warning between messages | Log lines |
| --- | --- | --- | --- |
| Avery Pawn → Ambrosia, first rider | 253.1 → 253.3 s | 42.609 ms, including 42.545 ms in vise-luau | 280–285 |
| Same pickup, second rider | 258.7 → 258.7 s | None recorded | 289–294 |
| Ambrosia → Euroform Automotive, first rider | 572.0 → 572.1 s | None recorded | 502–506 |
| Same pickup, second rider | 575.6 → 575.7 s | None recorded | 509–514 |

All four requests succeeded on their first attempt. The first hitch occurred immediately after the request and before the next lookup confirmed the rider. Its duration is about 2.6 frame intervals at 60 Hz. The tenth-second timestamps include asynchronous waiting and rounding. Two identical timestamps can still contain measurable work. Absence of a severe warning leaves smaller frame spikes unmeasured.

## What changed in VISE 0.9.5

[Issue #378](https://github.com/letilav0/VISE/issues/378) reported four direct measurements of 23.0–47.9 ms in `VISE::_CREATE_PED`. The maintainer linked [commit 83d2dbc](https://github.com/letilav0/VISE/commit/83d2dbc), which caches readable memory regions and script task tokens. The [0.9.5 release notes](https://github.com/letilav0/VISE/releases/tag/v0.9.5) separately describe creation, script file watching and menu performance improvements. The current log confirms that VISE 0.9.5 was loaded.

The old measurements timed a single native call. Session 42 reports the whole Luau plugin. A percentage improvement would be misleading. The first-spawn pattern merits a repeat test even though the remaining three requests had no adjacent severe warning.

## Next capture with dev.8

The [0.4.0-dev.8 ride script](https://github.com/diskondire/RydeME-Partner/blob/279b27e37b8243f340e8caa5cfa6bbe11c495d57/pro/scripts/lib/rdyeme_ride.luau) records one line for each submission and another when the rider is found. It samples the existing VISE clock around the calls without adding a per-frame polling loop.

| Field | Interpretation |
| --- | --- |
| `prep` | Time in rider preparation before submitting the request, including model selection and the nearby-ped scan |
| `create_ped` | Synchronous elapsed time for the wrapped native call |
| `queued` | Return value from submission. A value of 1 means the request was queued |
| `gap` | Elapsed time between submission return and the successful lookup starting. Includes intervening frames and unsuccessful probes |
| `lookup` | Time spent searching on the successful probe |
| `outfit` | Time spent applying the rider's appearance |

Compare the first group after a fresh launch with subsequent groups under the same settings. Record a short idle interval before booking. Match each request by trip, rider and attempt, then compare its fields with adjacent hitch lines. If `create_ped` spikes again, share the relevant redacted timing lines on #378. If the native is fast, examine preparation, lookup and outfit timings separately. Investigate the menu warnings independently. Keep the cost of waiting between frames out of the synchronous totals.

## Offline UI workload

The same 3,600-frame pickup simulation drew 129,600 sprites in dev.7 and 115,200 in dev.8, a reduction of 11.1%. Both formatted the countdown 60 times. This measures simulated draw submissions only. It does not measure live frametimes or explain the spawn hitch.

## Suggested reply to VISE issue #378

> We tested RydeME Partner on VISE 0.9.5 and game build 1.0.2.1. Four riders spawned on the first attempt across two group bookings. Immediately after the first request we saw a 42.609 ms severe hitch with 42.545 ms attributed to vise-luau. The next three requests had no adjacent severe warning. This build lacked native-level timings, so we cannot attribute the spike to _CREATE_PED yet. The next build measures preparation, submission, lookup and outfit work separately. Is there a preferred VISE trace for correlating a first-use spike with the cache changes in 83d2dbc?

The raw game log stays local. Snapshot SHA-256 `7743fe6c9942933c779c89c44987a184bafdfb6bb77b427db81f8613ac1fed9d`.
