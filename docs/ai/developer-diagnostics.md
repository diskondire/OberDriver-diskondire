# RydeME Developer Diagnostics Toolkit — isolated test-only specification

## Status and boundaries

Owner approved a separate development/testing script with a dedicated in-game HUD/GUI instead of the RydeME phone app. This is an auxiliary test harness, not a public gameplay feature or a requirement to ship in v0.5.2. Keep this specification on the cleanup branch for handoff. Implement on a separate experimental diagnostics branch or local worktree based on the verified cleanup baseline; do not merge or publish the toolkit to main, include it in public ZIPs/installers, or deploy it to the live game without owner approval. Keep the production master specification unchanged by this auxiliary plan.

Baseline: GTA VI 1.0.2.1 / VISE 0.9.7, v0.5.1-R1 plus the current cleanup branch and the evolving v0.5.2 foundation. Read [master specification](master-specification.md) before starting; verify actual branch HEAD and compatibility before implementation.

## Architecture and controls

- Proposed standalone entry script: `rdyeme_diagnostics.luau`, stored under an explicitly test-only directory (e.g. `rydeme-partner/tests/diagnostics/`); copy to an isolated test installation only when authorized. Keep helpers and scenario definitions there. Do not add a production startup dependency or a phone menu entry.
- Dedicated HUD/GUI with a configurable, conflict-checked open/close hotkey, scenario selection, parameters, Run, Stop, Cleanup and result log. Verify actual VISE GUI/input APIs first; do not assume an API or a specific hotkey exists. Menu opening/closing must restore input ownership and not interfere with normal controls.
- Reuse existing Developer request generator and supported test hooks when possible; verify cross-script isolation/module scope and any supported event bridge. Do not introduce a hidden production bypass or mutate live state through an unverified hook. If production integration is unavoidable, document the minimal proposed interface for owner review and leave blocked tests explicitly skipped until approved.
- Separate direct native probes, simulated state/UI previews, and end-to-end gameplay tests. A direct native success is not proof of normal gameplay success. One active test at a time; explicit start, bounded timeouts, cancellable state machine; no background spawning or unbounded per-frame work.

## Scenario catalogue

| Suite | Controls and checks |
| --- | --- |
| NPC direct probes | Spawn one or a bounded group at validated safe nearby points; choose verified model/outfit/donor; log creation and preparation times; track only owned entities. Test model failure and unavailable donor. |
| Boarding and exit | Select accessible vehicle seat, natural boarding, separate direct seating probe, blocked door, occupied seat, motorcycle, group boarding, exit and cleanup. Never evict unrelated occupants. Direct placement does not prove natural boarding or valid interior geometry. |
| Instant booking simulator | Service, purpose, Solo/Group/RydePool, membership/rating, distance, nearby safe pickup vs actual planned route, instant dispatch, detailed logs. Use actual current roster and valid combinations; show reasons for rejected combinations. Preserve explicit acceptance unless a clearly isolated test step is testing a later state. |
| Notification laboratory | Trigger passenger, payment, warnings, membership and other existing supported messages without real settlements. Native phone vs HUD vs Driver updates, phone open/closed, deferral, stale expiry, long text, Unicode, configured message variants and reload; normal booking offers remain UI-only. |
| GUI previews | Test booking cards, driver states, membership displays, errors and suspension screens via isolated fixture data; distinguish visual preview from state transitions. |
| Route/location | GPS and simultaneous waypoint checks, candidate location accessibility, hotel/airport stops, invalid destinations and cleanup. Preserve existing personal waypoint wherever feasible. |
| Configuration and storage | Read-only health/status checks against current APIs; disposable fixtures for profiles, migration, corruption, config reload and message templates. Never reset, replace or import real profiles during diagnostics. |
| Economy and safety | Simulate fare, rewards, penalties, cancellation and safety state inputs; no actual cash grants, real wanted-level manipulation, vehicle destruction or permanent progression. Test existing enforcement paths without bypassing normal safeguards. |
| Performance | Cold/warm spawn timings, planner work, UI overhead, storage writes and entity counts; compare matched scenarios, report VISE-native time separately. No claim of FPS impact from mocked timings. |

Phase 1 priority: GUI shell, direct NPC spawn/cleanup, instant booking test controls, native notification tests, basic UI previews and diagnostic logging. Route, storage/configuration, economy/safety and broader vehicle tests may follow once the core is stable. Automated full lifecycle suites and benchmarking are future extensions, not mandatory for the first delivery.

## Safety and isolation

- Developer/test mode only, idle/offline normal gameplay before starting. No real career, ratings, receipts, rewards, cash, story-save mutations, or normal profile writes. Do not run a diagnostic job concurrently with a live ride.
- Track created handles, markers and tasks per run; bound spawn count, check geometry and ownership, and provide explicit Stop/Cleanup, timeout/failure cleanup and unload cleanup where the API permits. Never delete ambient NPCs/vehicles or clear unrelated navigation. If reliable cleanup cannot be established, disable that test. Cleanup evidence must distinguish released entities from deleted entities.
- Restore temporary overrides/input state, including after errors; never overwrite unrelated game/VISE files. Keep logs local and free of private profile contents. A real game action during live diagnostics can still affect the game world; use a disposable save and explicit owner permission before any live test.
- Build/package allowlist or exclusion checks must prove the standalone test script and helper assets are absent from normal release artifacts and main-bound changes. No public release, main merge, Trello edits or outreach.

## Results and offline acceptance

Report each scenario with unique test ID, build/branch/commit, scenario parameters, expected vs actual results, PASS/FAIL/SKIP, reason, elapsed time, native timings where available, owned entity counts before/after, cleanup result, and mocked vs live evidence. Use a local log/report file if supported, otherwise structured VISE log output. Do not imply native behavior is verified by a mock.

- [ ] Verify VISE 0.9.7 GUI, input, event, entity, seating, navigation and notification APIs; document unsupported capabilities.
- [ ] Test GUI open/close, input restoration, scenario parameter validation and cancellation.
- [ ] Test one-run lock, bounded spawning, ownership tracking, timeouts, failure paths and cleanup using mocks.
- [ ] Test direct probes separately from end-to-end Developer bookings; ensure no unsupported ride/service combination is forced into normal gameplay.
- [ ] Test notification routing and random message selection without real payments or normal profile writes.
- [ ] Test isolated fixtures for economy, profiles, configuration and UI states; verify no payment or persistent writes from test actions.
- [ ] Run existing regression suites and package exclusion checks; record commands, counts, failures and limitations.
- [ ] Prepare a separate live-test checklist and rollback/removal instructions; stop before deployment pending owner approval.

## Deliverables

Standalone experimental diagnostic script and test-only helpers, offline scenario tests, concise test report with evidence, and explicit instructions for manual installation/removal and later live testing. Do not include the toolkit in normal distribution. Update this document with implementation status and unresolved tests on the experimental branch; keep the production master specification focused on shipped/approved product behavior.
