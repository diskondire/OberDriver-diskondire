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

Three alternating `node tests/context/run.mjs trials performance` runs per build. Each run covered 10,000 searches, 181,071 simulated ticks and 3,600 HUD frames. Values below are milliseconds. The final columns are medians. These comparisons and the interruption campaign preceded the legacy duration correction, which changed only snapshot construction.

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
| Development installer | `631d1d0b0e37f493d90cdd09865fa5d20b2d1bd96a5bdb318ac4a3405f8f9ac9` |
| Manual verification ZIP | `fd49a9dd5920c92316b081709172b9ce1ec3dc05a8f33350f8ff6469b710947d` |

Use the [owner guide](../../README.md#owner-testing) for rollback and live checks.

## Live startup and idle reload

VISE 0.9.7 matched GTA VI 1.0.2.1 and reported active Luau directory watching. Session 90 logged dev.2, registered the phone app on attempt one and logged one app launch, input and exit. The first export safely skipped both snapshots. The secondary v3 record predated the optional daily duration. A new test reproduced that failure. Commit `7e2915e` fills only the absent duration in memory before validating the canonical secondary payload. The primary save path and the stored secondary record are unchanged.

With the app closed, no ready or offer event, no passenger, no pending settlement and no recent save activity, the watched stats module was atomically replaced alongside the installer-generated receipt. A disposable copy had already verified rollback to the original dev.1 receipt. This was a correction within the private dev.2 build. The table above identifies the corrected installer and ZIP. Use those hashes for verification.

The log recorded one unload and one new dev.2 session (91), one registration attempt, the same story generation and a successful schema 2 snapshot. Both drivers' counters and drop-off totals matched the pre-install snapshot. The read-only receipt report parsed successfully. The only change in the Partner store was the session counter. No payment was requested. The corrected installed files and transition receipt passed verification.

**Open stability findings.** The unload logged suspension storage unavailable from the existing Career flush. Safety data matched the backup. The cause of the rejected unload write remains unconfirmed. VISE reported a 178.648 ms hitch during the reload, led by Luau at 178.155 ms. Other hitches at startup and later were led by VISE Menu (171.543 and 19.002 ms total). These are host samples without per-module attribution. Avoid reloading during play. Do not infer normal driving overhead from these events.

Live testing stopped after startup and the single idle reload at the owner's request. No live Developer or normal trip, visible balance change, story switch, repeated reload, passenger cleanup, settings edit or visual Pool confirmation was attempted in dev.2. One registration per load does not prove absence of duplicate tasks, handlers or stale icons. Idle, dispatch and active-trip CPU and matched real spawn costs remain unmeasured.
