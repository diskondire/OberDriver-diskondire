# Pickup performance investigation

**Baseline** [v0.3.4.11 at 58b5454](https://github.com/diskondire/RydeME-Partner/commit/58b545444a0cefcf7e794d1e0a188c1d80410344) · VISE 0.9.5 · Game build 1.0.2.1

**Status** Offline replay and packaging checks passed. Live CPU and frame-time comparisons remain open. This branch is a diagnostic build. The released ZIP and the separate cinematic crash investigation are unchanged.

## What the two group trips show

The high CPU screenshot appears to precede passenger creation. The first trip allowed 87 seconds for pickup. The second allowed 107. Only the second countdown can display 01:36. The HUD rounds remaining time up, placing the screenshot roughly 11–12 active seconds after acceptance at 271.4 s. The first creation request on that trip came at 295.8 s, another 12–13 seconds later.

| Observation | First pickup | Second pickup |
| --- | ---: | ---: |
| Time inside the first passenger creation call | 28.5 ms | 0.0 ms |
| Time inside the second passenger creation call | 23.9 ms | 0.0 ms |
| Average tick in the surrounding minute | 0.38 ms | 0.34 ms |
| Longest tick in that minute | 29.5 ms | 4.3 ms |

All four calls returned `queued=1`. That value indicates acceptance. It gives no timing guarantee. The second call on trip one was followed by a 35.986 ms VISE hitch with 25.185 ms attributed to `vise-luau`. The two other results rounded to zero at the log's precision. The sample is too small to identify why the native call sometimes blocks.

The overlay showed 75% CPU during pickup and 66% after completion. The scenes differed in camera, movement, traffic and weather. Both showed high GPU load. The longest frame shown in the overlay covers a rolling minute. The original script averages also span mixed phases. Neither comparison isolates the mod's contribution. Of 16 VISE hitch warnings, 15 named `vise-menu` as the largest contributor, including a startup hitch. A 3.5 s gap between game callbacks triggered a route restore at 286.8 s. Its cause is unknown.

The vehicle eligibility check reads health about once a second during a shift. The faster impact checks begin with a seated rider. The patch preserves safety checks, spawn timing, seat allocation and the pickup deadline.

## Offline replay

Run `npm test` from `pro` after installing the locked dependencies. The [performance suite](../pro/tests/performance.luau) uses the real HUD, map and route modules with a simulated host.

| Workload | Baseline | Diagnostic build |
| --- | ---: | ---: |
| Timer formatting calls across 3,600 pickup frames | 3,600 | 60 |
| Sprites issued across those frames | 129,600 | 129,600 |
| Coordinate probes for four loaded but empty routes across 60 ticks at 60 Hz | 6,000 | 1,000 |
| Repeat coordinate writes for a stationary marker across 600 ticks | 600 | 0 |

The HUD reuses decoded text, font measurements and timer strings while updating the progress bar every frame. Empty simulated routes are rechecked at most every 0.1 s with a final check at the existing deadline. This can delay detection of a newly filled route by about one polling interval. The simulated route workload is a stress case. Session 33 does not establish that it occurred during the screenshot. Moving markers still update immediately. The outfit donor is validated on use and checked in the background twice a second.

## Controlled comparison

1. Compare the released build with this diagnostic build in separate runs. Keep the same car, camera, position, weather, traffic conditions, graphics settings, VISE plugins and frame generation settings as close as possible. Start from a fresh game launch for each. Save the log before restarting.
2. In Developer, choose Group and keep timing logs on. Park, close the phone, and record 30 seconds offline. Generate one request. Record search and offer separately for as long as they last. Accept, remain parked for 30 seconds with the pickup still distant, cancel and observe 30 seconds offline. Developer ends the shift after cancellation. Repeat three times and keep first and subsequent requests separate.
3. Complete three group trips on each build to exercise approach, both spawns, boarding, impact monitoring and cleanup. Compare like phases. Note pauses and camera changes. Keep the cinematic jump reproduction separate.
4. Compare real frame times, 1% lows, CPU samples and `[RdyeMe]` summaries. Align each spawn with the nearby VISE hitch lines. A one-second CPU sample can miss a single frame hitch.

### Optional Windows CPU capture

With the game already running, find its process ID under Task Manager → Details. From `pro` in a writable folder, run the following with the correct PID and log path. Python 3 is required only for this optional collector.

```powershell
python -I -S tools/capture_cpu.py 1234 "C:\Game\vise.log" --seconds 180
```

The [collector](../pro/tools/capture_cpu.py) samples total system busy time and the selected process once a second, both as a share of total processor capacity. It creates a timestamped CSV locally. The game process includes the engine, renderer and other plugins. The overlay may calculate CPU differently. The CSV includes only newly observed event labels and game times. Log buffering can shift markers between samples. Stop with Ctrl+C before restarting the game. Run `python -I -S tools/test_capture_cpu.py` for a self-test.

### Reading the diagnostic log

Look for `v0.3.4.11 + pickup profiling loaded`. The extra `perf` lines cover at most about 15 active seconds per phase and flush on a phase change or script unload. A tick belongs to its entry phase, so the acceptance tick can appear under `offer`. Each pair shows average and maximum wall time in milliseconds across the ticks in that window, including zeros. Peaks can occur on different ticks.

| Field | Coverage |
| --- | --- |
| `tick` | Whole script callback through the HUD, before summary logging |
| `hud` | Offer card, transient events and pickup HUD |
| `nav` | Simulated route probes, shift and ride marker updates, GPS starts |
| `spawn` | Passenger placement including footpath search, creation and discovery |
| `boarding` | Waiting, approach and seat handling, excluding nested spawn work |
| `condition` | Eligibility monitoring, fuel and onboard condition checks |

Other work, such as phone handling, persistence and safety guards, contributes to the full tick. The `spawn observation` line measures elapsed time from native return until the script finds the passenger or times out. It includes frame gaps and polling delay. Use the existing `native=` field for the time inside the call. For a comparison without section timing, change `profileTicks` to `false` in a disposable source copy before launch.
