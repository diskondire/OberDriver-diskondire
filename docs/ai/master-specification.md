# RydeME Partner master specification

Use this file for current decisions across development, UI, planning, compatibility and release work. Update it in the same change as any agreed behaviour change. Keep the filename stable. When work ships, replace the task with one line of context and a link to evidence. Keep any unverified behaviour under open checks.

## What already works

- [Driver app](../../rydeme-partner/README.md) — Home, Ride Types, Activity and Career include settings, help, receipts and separate Lucia and Jason profiles.
- [Bookings and pay](../../CHANGELOG.md) — Trip purpose, accommodation transfers, RydeBike, Group and RydePool bookings, rating limits and rewards shipped in v0.5.
- [Airport transfers](../../rydeme-partner/tests/context/airport.luau) — Airport bookings take priority on accommodation–airport trips. Airport bonuses are deferred and physical luggage remains experimental.
- [Driving and messages](../../rydeme-partner/releases/v0.5.1/) — v0.5.1 added simultaneous routes, seat checks, rolling pickups, passenger messages and supplementary driver snapshots. Offers stay in the app and require a driver response.
- [Showcases](../../README.md#gameplay-showcase) — The v0.4 previews are historical. Use footage from the build being promoted for future videos.

## Next update — v0.5.2 Foundation & Customisation (owner-approved scope)

**Baseline:** v0.5.1-R1, [hotfix commit d0818c3](https://github.com/diskondire/RydeME-Partner/commit/d0818c35dae9e48d9b763c6dc0f82ba4e208defd), GTA VI 1.0.2.1 / VISE 0.9.7. The hotfix restored shared libraries, not gameplay or storage changes. No new ride services or public release in this development pass.

### Repository and packaging

- Finish the cleanup layout (runtime/source under `rydeme-partner/`, formerly `pro/`); preserve published archives, licenses, tests and rollback fixtures. Check all build, installer, test and documentation paths; resolve the existing 0.5.1 vs R1 builder mismatch. Keep private player data out of source and release packages.
- Use this single unversioned master specification for decisions, progress and evidence. Do not create another versioned specification. Synchronize phone menu/splash/settings version labels, runtime logs and build/package metadata from a shared version source; the R1 baseline must identify itself as R1 and future builds as their actual version.

### Unified persistent profiles

- Owner selected option B: independent career progress across GTA VI story saves. Target one readable `profiles.json` (physical filename/path subject to VISE support), replacing the separate `rdyeme_drivers.json` snapshot and legacy `rdyeme_partner.json` responsibilities after migration succeeds. Audit all legacy keys, history, preferences, shared safety state and settings before choosing the physical representation. Do not lose information or assume VISE supports nested JSON or unrestricted file IO.
- Lucia and Jason retain stable separate identities, totals, reviews, earnings, history and individual ride preferences. Derive rating/membership from actual validated counters and existing rules, not independent editable claims. Developer remains session-only and excluded from normal persistence/payments. Retain current shared safety enforcement. Actual GTA cash remains in the active story save; never replay payments on load, migration, copy or restoration.
- Before migration, back up original storage, settings and relevant story saves. Import Lucia from the readable current story save, reconcile existing snapshot/receipt evidence without summing duplicate records, and migrate Jason and associated history/preferences. If conflicting or unreadable legacy data cannot be resolved safely, stop migration and preserve originals; document the decision for owner review. Never silently choose a lower/older total. Use a schema version and idempotent migration marker, validated durable writes and recovery/rollback appropriate to the supported API. Retire old files only after verification; do not discard data in unvisited story saves without a documented limitation.
- Manual portability: close game, copy the profile JSON, restore to a compatible installation/schema. No dedicated import/export UI. A growing history must not introduce unbounded per-frame writes; measure storage limits and write cost. Periodic rotating backups beyond migration/recovery requirements remain unapproved.

### User-editable configuration

- Retain `RydeME.ini` for shared gameplay settings, pricing, difficulty, penalties, notifications, appearance and diagnostics; preserve per-driver preferences separately. Audit existing keys/defaults and installer/phone synchronization first. Organize sections and inline explanations with defaults, units, ranges and effective/restart behavior; do not invent new gameplay settings or presets. Resolve sync precedence/conflicts and preserve user values across upgrades; separate internal sync metadata where feasible.
- `messages.json` contains documented arrays of message variants per existing supported event (waiting, entrance/door, walking, group, etc.). Include valid JSON `_instructions` and an example array explaining how to add/remove strings, commas and saving; ignore instructional content at runtime. Use verified event keys and safe bounded lengths/counts/encoding. Keep built-in defaults as fallback. New gameplay event types (late pickup, VIP, etc.) remain deferred unless separately approved.
- Native phone code (currently notification and selection logic in journal; inspect branch for actual native_phone module) must consume externally configured message variants through a loader/cache. Select randomly once per event, use independent RNG (not dispatch RNG), avoid consecutive identical text where possible, and reuse the selected text in Driver updates and native banner. Preserve explicit accept/decline, UI-only booking offers, latest three feed entries, phone-open deferral, stale/drop rules and Developer labeling. Do not invent unsupported APIs.
- Hot reload both INI and messages JSON without game restart where supported. Cache validated state; check for changes on a bounded interval (proposed ~5 seconds, not every frame), debounce partial saves, parse only changed content, keep last valid state on malformed edits and log once per change. Missing files at startup use safe defaults; preserve last valid state if deleted mid-session. Apply new message text only to future events; safe UI settings may apply immediately, but snapshot active trip economics/deadlines/penalties and apply critical changes to subsequent offers/rides. Provide manual reload from Settings/System Information. Do not hot reload external edits to live profile data. Basic loader validation is mandatory; standalone configuration validator is explicitly excluded. If VISE cannot read/watch external files, investigate supported bridges or managed synchronization; report any unmet hot-reload requirement rather than claiming success.

### System Information and update checker

- Add Settings → System Information: actual RydeME/VISE/game versions where available, profile storage and configuration status, last successful reload, update status and manual configuration reload. Show unavailable/unknown truthfully; avoid exposing private profile data or paths unnecessarily.
- Check official RydeME Partner GitHub stable releases for a newer compatible release; compare version and R-suffix correctly (do not notify for older builds or prereleases). Show installed/latest version and manual download/release instructions. Automatic install is deferred. Use supported network access or a documented standalone/installer-side check if runtime networking is unavailable; no blocking HTTP on game ticks, no repeated requests per frame, handle offline/rate limits/errors gracefully, and do not send player data. Clearly report feasibility and whether the desired in-phone checker can be implemented.

### Offline development acceptance checklist

- [ ] Verify cleanup branch layout, imports, docs links, tests, builder and version consistency; regression-test clean installs, manual R1 upgrades and rollback in disposable fixtures.
- [ ] Audit VISE 0.9.7 documented/runtime capabilities for storage schema/limits, file reads/change detection, JSON, atomic/durable writes, clock/RNG and network access; separate documented, mocked and live-only capabilities.
- [ ] Fixture migration: fresh install, Lucia-only, Lucia+Jason, history/preferences, older/conflicting/unreadable save, repeated migration, interrupted writes, malformed data, missing file, backup restoration; confirm no data loss or duplicate settlements.
- [ ] Simulate story save switches and profile switches, reset/delete, Developer exclusion, shared safety holds and manual profile copy across compatible installs; preserve independent careers and never call payment APIs during migration/import/load.
- [ ] Test INI defaults, existing settings migration, phone/INI sync conflicts, valid/invalid edits, partial writes and repeated reloads; no active-trip quote/deadline/penalty changes.
- [ ] Test JSON instructions ignored, category validation/fallback, random variant selection and no immediate repetition when alternatives exist; same text in native/feed, no dispatch RNG impact, existing notification lifecycle and UI-only offers.
- [ ] Test diagnostics status/version labels and update-checker parsing with fixtures for stable, R revisions, prerelease, offline, malformed responses and rate limits; no real player data or forced installs.
- [ ] Run existing gameplay, storage, context, packaging and performance regression suites; record actual commands, counts, errors, timing/write overhead, changed paths and rollback instructions. Keep simulated results separate from in-game evidence. Do not claim VISE capabilities or live behavior based only on mocks.
- [ ] Prepare an offline report for owner review before live deployment; do not change the installed game, publish releases or merge branches without separate approval.

### Explicitly outside this update

Membership rework, service banner themes/flair, RydeTaxi/RydeVan/VIP, gameplay presets, dedicated profile import/export UI, standalone configuration validator, automatic update installation, new passenger event mechanics, broad performance refactor and periodic rotating backup feature are deferred or not yet approved. Required migration backups and bounded runtime overhead remain in scope.

## Offline evidence for owner review

**0.5.2-dev.1 is a development build. Keep R1 as the installed build.** Work started from `cleanup/repository-layout` at `58fcb28cef1d4fa8fe06717257259db8e8916c7d`. The R1 tag resolves to `d0818c35dae9e48d9b763c6dc0f82ba4e208defd`. All writes and installs used disposable Linux fixtures. No live save, Windows game installation, publication or branch merge was involved. Open checklist items still require the checks below.

### VISE capability audit

Verified the [0.9.7 tag](https://github.com/letilav0/VISE/tree/55d46f99bba3b9fd47bdf99e0f54cf17b2fecd41) against the plugin source and compiled Linux offline host.

| Capability | Observed boundary |
| --- | --- |
| Persistence | [Storage source](https://github.com/letilav0/VISE/tree/v0.9.7/plugins/luau/src) supports nested JSON objects and arrays under `scripts/.data/<entry stem>.json`. Default 65,536 bytes per store, configurable from 4 KiB to 1 MiB. Limits include 256 keys, 128-byte keys, 1,024 nodes per value, depth 8 and 16 KiB strings. |
| Failure handling | Replaces a whole file from a temporary file. Initialization stages writes. Loaded values are cached. Malformed or oversized stores can freeze writes, unsafe paths can give in-memory storage and empty files can look fresh. No cross-file transaction, independent disk readback from Luau or demonstrated power-loss guarantee. |
| Configuration | [Watcher and sandbox](https://github.com/letilav0/VISE/blob/v0.9.7/plugins/luau/README.md) cover Luau entries and tracked module changes. No general INI or JSON file read, JSON decoder, file watcher for assets or HTTP client found in the script bindings. Memory reads are unrelated. Events allow 512 nodes and 4 KiB strings. |
| Time and identity | Tick deltas, `vise.time.clock()` and math are available. A separate seeded shuffle leaves dispatch RNG alone. `vise.version().version` reports Luau plugin 0.2.0. Game and bundle versions remain unknown in the phone. |
| Real host | The Linux host loaded both entry scripts with fake natives. Game UI save access reported unavailable and icon registration reported unsupported. No cash call occurred. No inference about live banner visibility, story saves, Windows durability or GTA frame rate follows from this run. |

### What changed and where to use it

* **Packaging.** Both READMEs distinguish the public 0.5.1 ZIP from the R1 runtime. The pinned R1 ZIP contains 44 shared Luau modules plus one UI atlas and two licenses alongside 77 mod files. The original 0.5.1 manifest differs in the main entry hash. `tools/build.py` recognizes both and checks package, lock and runtime versions together. `scripts/lib/rdyeme_config.luau` supplies the displayed version to the menu, splash, settings and entry log. `tools/package051.py` writes a manual ZIP under ignored `dist/` with no installer, private data, INI, generated sync VM or user messages. Published archives and historical manifests are unchanged.
* **Storage.** `tools/migrate_fixture.py` rehearses migration using a flat disposable directory containing a decoded `story.json` and any original store, settings and mock save files. JSON null means a confirmed empty story. Missing or unreadable story evidence is an error. A separate staged output holds byte-checked backups, a schema 1 marker and a candidate named `rdyeme_partner.json` to match the VISE entry stem. Writes are flushed and reread before directory publication. Originals stay untouched. Conflicting snapshot totals, missing receipts, receipts exceeding counters, invalid scores and unsupported formats stop the rehearsal. No sums are added to career totals. A repeated run validates the existing target. Copy only the candidate to a compatible **fixture** for portability tests.
* **Key audit.** Lucia uses the current `Ober Pro Stats` blob with `Ober Stats` fallback in the legacy path. The fixture puts canonical Lucia counters beside Jason's `stats`, `created` and revisions in `rdyeme_profiles_v1`. The `drivers` snapshot supplies corroboration only. The whole partner store survives, including `pro_settings_v1` with Lucia booking fields, `rdyeme_second_preferences`, `pro_disabled`, `rdyeme_second_services`, `rdyeme_safety_v1`, `rdyeme_guide_v1`, `ober_net`, `ober_session`, original and revision-prefixed `pro_history_count` and `pro_trip_N` rows, and unknown keys. Runtime cleanup still owns obsolete `ober_recent`, `ober_noroute` and `ober_seat_misses`. Membership and rating use counters. Developer and payable tickets remain session-only.
* **Migration gate.** `rdyeme_profiles` and `rdyeme_stats` use independent careers only when the test harness enables `unifiedFixture`. The normal build rejects a marked fixture and retains legacy authority. The offline importer requires complete v3 counters. It cannot extract real saves, audit unvisited saves, detect every possible missing file or prove the origin of a receipt without an identifier. A live migration needs a verified, read-only capture of current and fallback save evidence before R1 can refresh its snapshot, a complete backup and a recovery procedure tested on Windows. Retain both original stores. No automatic migration, retirement, history pruning or payment replay.
* **Settings.** In a disposable installer fixture, option 4 generates or merges all 27 phone settings using the existing bounds and defaults. `tools/update.py.in` accepts the legacy Settings section and writes grouped sections with units and hints. LastSync stays inline for compatibility. A change on only one side wins. Divergent edits stop for review. Booking preferences stay outside the INI.
* **Managed reload.** After building the matching installer, copy the [message example](../../rydeme-partner/messages.json) to the disposable scripts folder. Run `python tools/sync.py <fixture-scripts> --watch`. The companion samples bounded files every five seconds and confirms stability after 0.5 seconds. Invalid edits retain the session cache. Instruction fields are ignored. Only waiting, door, walking and group accept 1–12 distinct printable ASCII variants of up to 96 bytes. Omitted categories use built-ins. Normally no file access occurs in the game tick.
* **Reload boundary.** The tool writes only its own JSON cache and a fixed `rdyeme_sync.luau` with a digest comment. VISE reloads that isolated VM. The event listener in `rdyeme_preferences` validates again and waits for the offer and trip to clear. Phone edits cannot silently commit unrelated session overrides. `rdyeme_journal` chooses once per event for both surfaces. Settings → System Information in `rdyeme_screen` requests the latest managed cache. This cannot force an external disk read. The watcher must run for new edits. Stop it before closed-game sync or rollback. After a crash between publishing the two files, preserve both for review if the tool reports a cache conflict.
* **Updates.** Run `python tools/check_updates.py` separately for one bounded request to the [official releases](https://github.com/diskondire/RydeME-Partner/releases). Only fixtures were queried here. The tool compares the source build to stable tags on the first page of 100, orders numeric R revisions, and only identifies a target match for an explicit matching release-note line such as `Target: GTA VI 1.0.2.1 / VISE 0.9.7`. Other compatibility is unconfirmed. Review the release notes and download manually. No automatic install, player data, background requests or in-phone network check.

### Reproduction and results

Commands run from `rydeme-partner/` unless noted. Linux, Node 24.22.3, luau-web, Python 3.12, VISE tag v0.9.7. Only synthetic data was used.

| Command or fixture | Result |
| --- | --- |
| `npm ci --cache /workspace/scratch/npm --ignore-scripts`, `npm test` | Baseline 35 suites. Development 65 compiled Luau files and 50 passing suites including formerly separate legacy gameplay tests, foundation and System Information. Updated stale fare, journey, navigation and demand expectations. Verified the new tests reject duplicate settlement, prevent cross-generation cash, exclude Developer and preserve the story on load. |
| `node --test ../docs/ui-preview/v0.4/tests/model.test.mjs`, `npm run preview:svg`, `node tests/run.mjs --hud-sprites` | 16 model checks, 38 screen exports and 743 HUD checks. Mock phone visibility only. |
| `python tools/test_foundation.py`, `python tools/test_update.py`, `python tools/test_release05.py` | 8 foundation and 11 updater tests, plus 3 historical ZIP paths. Includes malformed and interrupted migration, compatible copy, settings conflict, partial saves, invalid categories, rate limits, offline and stable revision parsing. |
| `python tools/package051.py`, `python tools/test_dev051.py` | Fresh, 0.5.0, D2 and manual R1 transitions verified with exact rollback. Private ZIP 6,022,452 bytes, SHA-256 `d48268f0f61bc20fc5a70a8a64064b2503d2c3c7a563fd3796bbf2a15d9e4819`. |
| `python -I -S tools/verify_offline.py` | Verified clean and blocked scenarios, two-way INI and 200 injected interruptions across R3 and 0.3.4.7. Optional 0.3.4.8 and 0.3.4.10 installers missing. Separate `python tools/test_releases.py` stopped on absent `dist/RdyeMePartner-0.2.4.py`. No synthetic replacement for private installer history. |
| Linux VISE host below | 9 selected upstream CTests passed. Real plugin startup passed. The listener saw 29/First through tick 3, 31/Second on tick 4 and manual refresh on tick 5. Independent profile decline counter survived host write and disk reopen. |

For a source checkout at `$VISE` and a disposable build directory `$HOST` use the following Linux commands.

```bash
cmake -S "$VISE" -B "$HOST" -G Ninja -DVISE_BUILD_CORE=ON -DVISE_BUILD_HOSTS=ON -DVISE_BUILD_LUAU_PLUGIN=ON -DVISE_BUILD_LUAU_TESTS=ON
cmake --build "$HOST" -j4
ctest --test-dir "$HOST" -R 'luau_ecosystem_(unit|story|events|storage|require_and_config|module_reload|directory_watch|hot_reload|timers_hashes)$'
"$HOST/hosts/mod-test/vise-mod-test" scripts --lib "$VISE/scripts/lib" --plugin "$HOST/plugins/luau/libvise-luau.so" --tests tests/vise --verbose --natives "$VISE/profiles/natives.1.0.2.1.json"
python tools/host_probe.py "$VISE" "$HOST"
src="$VISE/plugins/luau/src"
g++ -std=c++20 -O2 -I"$src" tools/storage_probe.cpp "$src/storage.cpp" -o "$HOST/probe"
"$HOST/probe" "$HOST/new-empty-probe-directory"
```

### Measured cost and rollback

Three alternating `node tests/context/run.mjs trials performance` runs per revision used 10,000 searches and 181,071 simulated dispatch ticks each. Median of run means was 0.0515 ms at the planning commit and 0.0518 ms in development. Median p95 was 0.1148 and 0.1162 ms respectively. Median time for 3,600 pickup HUD frames rose from 42.75 to 48.49 ms, with development ranging from 44.52 to 54.99 ms. Investigate this variable result before drawing performance conclusions. Stationary blip writes stayed zero over 600 ticks. This does not measure live spawns.

The tagged C++ storage implementation averaged 163, 324 and 379 microseconds per set over 100 writes at 551, 30,809 and 61,609 bytes. A second run measured 109, 291 and 482 microseconds respectively. With synthetic 500-byte rows it refused row 128 and preserved 65,207 bytes. Key 257 was rejected. These are Linux whole-store replacement costs. The career path writes on events, without per-frame history scans. Existing safety checkpoints remain. The default cap, multi-key receipt consistency and a crash between a cash credit and the profile write remain blockers for unrestricted career growth. Never retry an ambiguous credit.

**Rollback in fixtures.** Stop the watcher and close the host. Preserve the current fixture before recovery. Use the matching generated installer's option 3 for managed rollback. Restore the complete pre-test scripts tree for manual overlays, including shared libraries, receipts, settings and both stores. Restore the corresponding disposable story files together. Compare to the backup byte for byte. Keep generated companion files out of the restored tree. Do not copy the marked candidate into an ordinary installation. Owner approval is still required before deployment, merge or release.

## Windows testing deployment — 2026-12-23

The owner approved local testing of `testing/v0.5.2-dev.1` at `b0fbe18`. This supersedes the earlier R1 hold for this installation only. No merge or release was authorized.

* **Build and fixtures.** Node 24.18.0 and Python 3.12.14 ran the [handoff commands](local-codex-handoff.md). All 50 Luau suites, 8 foundation tests and 4 installer transition scenarios passed. `tools/test_update.py` passed 10 tests. Windows could not create the symlink for the remaining test, including on retry. The reparse guard test passed. The installer SHA-256 matched the handoff. Rebuilding the ZIP in memory with Unix platform metadata reproduced the Linux digest. The ZIP was unused.
* **Closed-game verification.** The launcher-selected game executable matched the 1.0.2.1 profile SHA-256. The bundle and previous startup log identified VISE 0.9.7. All 124 files matched the R1 archive. A private backup of the full scripts tree, VISE profiles, settings, launcher data including story saves, and supporting files passed readback and SHA-256 comparison before installation.
* **Deployment.** Installer options 2, 1 and 2 verified R1, installed 0.5.2-dev.1 and verified it again. Only the main entry, config, journal, preferences, profiles, screen, stats and the new receipt differed. Every backed-up player store, setting and story save remained byte-identical. The installed `unifiedFixture` was false. No migration, companion or diagnostics deployment occurred. In a separate runtime-only copy, options 3 and 2 restored and verified all 124 R1 files using the actual receipt. The live installation remains on the development build.
* **Live startup, session 85.** The runtime logged 0.5.2-dev.1, loaded the story generation, saved a driver snapshot and registered the phone app on the first attempt. The phone opened and accepted input. At the startup comparison, both driver snapshots matched R1 and only the partner session counter had changed. A 16.819 ms hitch was led by VISE Menu (14.538 ms) before any passenger spawn.
* **Live RydePool trip, session 85.** The HUD and Driver updates showed an offer before explicit acceptance. No offer banner was logged. Both riders spawned on attempt one, occupied distinct seats and travelled to a shared destination. Creation took 2.99 and 0.03 ms respectively. Logged gaps until ready were 149.74 and 148.19 ms, which do not measure blocked frame time. Both passenger messages reached the feed and queued banners with no delay. The game reported a 2,354 m position jump and resumed after finding no save load. Exclude this ride from normal journey timing comparisons. One bank credit and one settlement matched a single completed receipt and the active driver's earnings increase, including a bonus. The other driver's snapshot remained unchanged. This verifies the in-session records only.
* **Live reload, session 85.** After the credit, the game recorded a successful story write and sign-out. The same save container loaded as generation 2 with the completed ride and matching earnings. The log still contained one credit and one settlement. One new completed receipt persisted. The second driver snapshot and shared safety record were unchanged from backup. A separate disposable slot was not established by the log.
* **Settings follow-up.** Moved the three Settings section headings down 11 layout units without shifting the controls. Reload preserved both snapshots and the completed receipt. Two unload warnings reported unavailable suspension storage. The stored safety record remained unchanged. The INI and companion cache matched all 27 settings. After removing the separate test panel and native helper, the original Partner entry was restored and all 77 runtime files matched the spacing build. The Luau suites, foundation tests and installer transitions passed again. Confirm the revised spacing and live INI edits on screen.
* **Pending in-game checks.** Confirm the visible bank delta and unchanged balance after reload. Check splash, chooser, totals and holds on screen, System Information, decline, phone-open deferral, matching visible passenger text and Developer cash separately. Stop on any ambiguous payment or progress change. Follow the [recovery instructions](local-codex-handoff.md) before further testing.

## Open checks

| Area | What remains |
| --- | --- |
| Profiles | Verify independent profile persistence across story loads and safe legacy migration; retain existing save authority until the new implementation passes migration checks. |
| Phone | Check passenger banner visibility in game. Keep new offers out of native banners. |
| Compatibility | Verify a clean manual install with VISE 0.9.7 and check that version labels match the published build. |
| Performance | Compare first and later passenger spawns on matched routes. Track [VISE Menu warnings](../performance-vise-0.9.5.md#session-45) separately. The reported cinematic jump crash still needs a reproducible case. |
| Vehicles | Test entry, blocked doors, seat assignment and exits across bike and car layouts. Verify RydeBike fallback in game before widening eligibility. |
| Packaging | R1 recognition and offline ZIP creation passed. Verify the final candidate on Windows after approval. |

## Scope and evidence

Use the [roadmap](../../rydeme-partner/ROADMAP.md) for proposals and the [handoff index](README.md) for supporting evidence. Record the build, test conditions and observed results. Distinguish simulated checks from in-game results. Keep private profiles, logs and media projects outside the repository.

The [original approved scope and acceptance checklist](https://github.com/diskondire/RydeME-Partner/blob/1a09bf54fafb4a25c1100c8658d7aff411713c77/docs/RydeME-v0.4.0-Master-Specification.md) preserves earlier requirements, exclusions and design decisions. A historical checklist item alone does not establish current status.
