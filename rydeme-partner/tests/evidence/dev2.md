# Windows verification · 0.5.2-dev.2

23 December 2026. Local testing branch from `5a62b293e68ea3fcc4590d787cfb0531bee8608b`. Manual public baseline `d0818c35dae9e48d9b763c6dc0f82ba4e208defd` is an ancestor. The project is under `rydeme-partner/`. Old Git fixtures still correctly reference the historic `pro/` tree.

## Diagnosis

- Session 85 on dev.1 logged a passenger message and a separate routine arrival notice at each Pool stop. The transition to pickup two sent both a route message and a HUD event alongside the pickup timer. The HUD used booked riders for boarding. The two stops share a receipt. Only the second job has the first rider already seated. The Group controller instead tracks two people at one stop and records seat confirmations. Use these existing states without polling more natives. Retain distinct passenger messages, second-leg directions, payment, recovery and late warnings.
- The last retired diagnostic run in the previous log timed out at an offer after about 30 seconds with zero native calls and no owned actors. It does not establish a spawn failure. The diagnostic helper is absent from this build. VISE queues creation without a request-specific handle. Earlier simulated evidence showed ambiguous same-model selection and late arrivals. This refactor preserves the existing sequence and cannot establish ownership guarantees.
- Dev.1's 2.99 and 0.03 ms submission times came from a single Pool trip. The roughly 150 ms readiness gaps included intervening frames. The position jump excludes that trip from matched driving comparisons. A VISE Menu hitch before spawning, a reported cinematic jump crash and host-wide CPU usage remain separate investigations.

## Automated checks

Windows, Node 24.18.0, luau-web, Python 3.11.0. Run from `rydeme-partner/`. Native answers, story access, phone rendering and payments in the Luau suites are simulated.

| Check | Result |
| --- | --- |
| PowerShell `$env:RYDE_TRACE='verify'` then `npm test` | 68 modules compiled, 51 suites passed. All 11 [trace digests](../context/dev1-traces.json) matched dev.1 after each extraction and integration. |
| `node tests/run.mjs --hud-sprites`, `npm run preview:svg`, UI preview model tests | 788 HUD checks, peak 151 sprites, 38 screen exports, 16 model tests passed. |
| `python tools/test_foundation.py`, `python tools/test_driver_report.py` | 8 foundation tests and one report test passed. Includes a forced interrupted INI write and invalid templates. Independent careers are a disabled synthetic fixture only. |
| `python tools/package051.py`, `python tools/test_dev051.py` | Clean, 0.5.0, D2, R1, managed and manual dev.1 installs verified and restored. The installer ships 80 allowlisted Partner files. The manual ZIP adds 47 pinned shared files including licenses. No saves, user configuration, receipts or private data. |
| `python -I -S tools/verify_offline.py` | Clean and blocked paths, two-way settings sync, and exact rollback after 100 R3 and 112 version 0.3.4.7 injected interruptions passed. Optional 0.3.4.8 and 0.3.4.10 fixtures missing. |
| `python tools/test_update.py`, `python tools/test_release05.py` | 10 updater tests and 3 legacy transitions passed. Windows skipped actual symlink creation even on a separate retry. Mocked reparse protection passed. |
| `python tools/test_releases.py` | Blocked by absent private `dist/RdyeMePartner-0.2.4.py`. No replacement fixtures fabricated. |
| Installed VISE validator on ten changed runtime files in extracted package | 94 native names, zero errors or warnings. A source-only scan lacked the external VISE helper, so verification used the bundled dependency. |

The [trace harness](../context/trace.luau) records ordered passenger-related native names, signatures, scalar arguments, elapsed frame steps, phases, rider IDs, seats, reductions and credits. Buffers use a type marker. The normal world stubs movement and voice playback. A [focused suite](../passenger_tasks.luau) verifies the requests, timing, phone cleanup and fallback decisions. Neither test measures real animation or pathfinding.

## Comparable offline performance

Three alternating `node tests/context/run.mjs trials performance` runs per build. Each run covered 10,000 searches, 181,071 simulated ticks and 3,600 HUD frames. Values below are milliseconds. The final columns are medians.

| Measure | dev.1 runs | dev.2 runs | dev.1 | dev.2 |
| --- | --- | --- | ---: | ---: |
| Mean planner tick | .0447 / .0464 / .0457 | .0455 / .0448 / .0481 | .0457 | .0455 |
| Planner tick p95 | .0962 / .1034 / .0992 | .0992 / .0969 / .1068 | .0992 | .0992 |
| Mean search | .8151 / .8469 / .8346 | .8298 / .8173 / .8779 | .8346 | .8298 |
| HUD batch | 52.16 / 56.40 / 61.59 | 54.56 / 54.09 / 51.60 | 56.40 | 54.09 |

Both builds produced 115,200 sprites, 60 timer formats and zero stationary blip writes over 600 ticks. The ranges overlap. No reliable performance gain follows. The observer skips equal snapshots across a listener restart. No per-frame career reads or new seat checks were added.

## Installation and recovery

The executable hash matched the 1.0.2.1 profile, the bundle and startup log identified VISE 0.9.7, and all 77 previous runtime files and 47 shared files matched. The closed-game backup passed readback on 375 private files. A disposable restoration using the actual receipt returned byte-for-byte to dev.1 and then verified all 124 R1 files. The live closed-game installer verified dev.2. Exactly 15 paths changed including the two receipt paths, the INI and its baseline. All 27 settings matched the existing cache. Story files, profile stores, VISE profiles and shared libraries matched the backup before the first game launch. One companion was started.

| Local artifact | SHA-256 |
| --- | --- |
| Development installer | `a616ded064fdf3b807ada2b4498cb1a4d64ef1292ed5cb935ee0296338641832` |
| Manual verification ZIP | `ce748e6a3b2dba9de69a062abb97275f593b8e9ec104d20716578d0d64f9c0f9` |

Use the [owner guide](../../README.md#owner-testing) for rollback and live checks.
