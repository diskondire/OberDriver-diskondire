# RydeME Partner master specification

Use this file for current decisions across development, UI, planning, compatibility and release work. Update it in the same change as any agreed behaviour change. Keep the filename stable. When work ships, replace the task with one line of context and a link to evidence. Keep any unverified behaviour under open checks.

## What already works

- [Driver app](../../rydeme-partner/README.md) — Home, Ride Types, Activity and Career include settings, help, receipts and separate Lucia and Jason profiles.
- [Bookings and pay](../../CHANGELOG.md) — Trip purpose, accommodation transfers, RydeBike, Group and RydePool bookings, rating limits and rewards shipped in v0.5.
- [Airport transfers](../../rydeme-partner/tests/context/airport.luau) — Airport bookings take priority on accommodation–airport trips. Airport bonuses are deferred and physical luggage work was cancelled.
- [Driving and messages](../../rydeme-partner/releases/v0.5.1/) — v0.5.1 added simultaneous routes, seat checks, rolling pickups, passenger messages and supplementary driver snapshots. Offers stay in the app and require a driver response.
- [Showcases](../../README.md#gameplay-showcase) — The v0.4 previews are historical. Use footage from the build being promoted for future videos.

## Current testing build - 0.5.2-dev.8

The GitHub testing branch is `testing/v0.5.2-dev.7`. Use the version in [runtime config](../../rydeme-partner/scripts/rydeme/lib/core/config.luau) to identify the build. Dev.8 follows dev.7 at `e8fe666`. The public release remains 0.5.1-R1.

[Booking preferences](../../rydeme-partner/README.md#booking-preferences) shows the active tier, booking switches, distance selector, Gold locks and help dialogs. Existing membership thresholds, Developer access and per-driver storage still apply. Changes affect new requests.

### Installed hierarchy

Dev.8 completes the move of the 55 remaining flat modules. The [build](../../rydeme-partner/tools/build.py) maps `scripts/rydeme/lib/<group>/<name>.luau` in Git to `scripts/lib/rydeme/<group>/<name>.luau` in the game. Imports use `rydeme/<group>/<name>`. Deploy a build to obtain the VISE layout. No forwarding files or second library copies are needed.

| Source group | Modules |
| --- | ---: |
| [career](../../rydeme-partner/scripts/rydeme/lib/career/) | 3 |
| [core](../../rydeme-partner/scripts/rydeme/lib/core/) | 2 |
| [dispatch](../../rydeme-partner/scripts/rydeme/lib/dispatch/) | 5 |
| [driving](../../rydeme-partner/scripts/rydeme/lib/driving/) | 2 |
| [economy](../../rydeme-partner/scripts/rydeme/lib/economy/) | 3 |
| [locations](../../rydeme-partner/scripts/rydeme/lib/locations/) | 14 |
| [notifications](../../rydeme-partner/scripts/rydeme/lib/notifications/) | 2 |
| [passengers](../../rydeme-partner/scripts/rydeme/lib/passengers/) | 18 |
| [rides](../../rydeme-partner/scripts/rydeme/lib/rides/) | 2 |
| [storage](../../rydeme-partner/scripts/rydeme/lib/storage/) | 2 |
| [ui](../../rydeme-partner/scripts/rydeme/lib/ui/) | 9 |
| [vehicles](../../rydeme-partner/scripts/rydeme/lib/vehicles/) | 3 |

- The root entries are `rdyeme_partner.luau` and `rdyeme_drivers.luau`. The optional watcher manages `rdyeme_sync.luau`. The installer leaves VISE shared libraries in `scripts/lib/` and notices in `scripts/licenses/`.
- The entry scripts, generated companion and their `.data/rdyeme_partner.json`, `.data/rdyeme_drivers.json` and `.data/rdyeme_sync.json` identities are unchanged. Lucia follows the story, Jason uses the Partner store and Developer remains session-only.
- [Artwork](../../rydeme-partner/scripts/rydeme/media/) uses `rydeme/media/icons/` for the icon, menu, timer and UI atlases and `rydeme/media/branding/` for the mark. General glyph, mask, pixel and shape textures use the media root. Vehicle pictures remain in the menu atlas. No separate vehicle directory is needed. Both font notices moved to `scripts/licenses/`.

- [Passenger modules](../../rydeme-partner/scripts/rydeme/lib/passengers/) use `manager` for acquisition, seat tasks and release, `behaviour` for waiting choices, `scenarios` for the existing scenario helper, `speech` for conversation turns, `boarding` for vehicle access and `cleanup` for recovery. Voice playback, movement and spawn helpers now share this folder with the other passenger modules. The ride coordinator retains job state and clocks.
- [Storage modules](../../rydeme-partner/scripts/rydeme/lib/storage/) contain `stats` for story and snapshot totals and `preferences` for settings and companion validation. The driver listener is still a distinct entry. The migration adds no tick handlers, executables, forwarding modules or alternate storage keys.
- [Notification modules](../../rydeme-partner/scripts/rydeme/lib/notifications/) contain `journal` for activity, receipts, phone updates and the banner queue, and `card` for the in-app offer graphic. The 23 arrays cover phone headings, passenger text and event-specific bodies. Live amounts, timers and routing remain game values. Offers still require input. No change to HUD-only notices or other apps.
- [Configuration and rollback](../../rydeme-partner/README.md#settings-and-passenger-messages) use `scripts/rydeme/config/RydeME.ini` and `scripts/rydeme/config/messages.json`. For each name check the canonical folder followed by legacy `scripts/config/`, `scripts/RydeME/` and `scripts/`. A single legacy copy is accepted. Ambiguity stops the operation. The managed installer records origins and moves contents with rollback. Only the exact previous example expands to the new template. Retain custom files and later edits. The watcher reads all supported layouts and retains its last valid cache during conflicts. The installer moves `.data/rydeme-ini.baseline` into `rydeme/config/` and tracks its origin for rollback. The generated `rdyeme_sync.luau` and `.data/rdyeme_sync.json` stay in place. [VISE 0.9.7 storage resolution](https://github.com/letilav0/VISE/blob/55d46f99bba3b9fd47bdf99e0f54cf17b2fecd41/plugins/luau/src/storage.cpp#L849-L904) fixes each entry to `.data/<script stem>.json` and rejects symbolic links. Stop the watcher before installation or rollback, then refresh the matching companion before launch.

### Compatibility evidence and limitations

The installed Windows core, Luau plugin and validator matched the 0.9.7 runner bundle byte for byte. The installed validator accepted `require("rydeme/passengers/manager")` under `scripts/lib/` and rejected `require("rydeme/lib/passengers/manager")` when the file was directly under `scripts/rydeme/lib/`. [VISE resolution](https://github.com/letilav0/VISE/blob/55d46f99bba3b9fd47bdf99e0f54cf17b2fecd41/plugins/luau/src/luau_config.cpp) requires forward slashes, no extension, up to four segments and 128 bytes. Short filenames are scoped by their full import path. The build checks case-folded uniqueness and the exact module set. The alternative package-local import syntax depends on a package entry and changes how storage is addressed. The packaging map avoids that change. The source-only refactor reproduced both dev.5 artifacts byte for byte.

[VISE discovery](https://github.com/letilav0/VISE/blob/55d46f99bba3b9fd47bdf99e0f54cf17b2fecd41/plugins/luau/README.md) runs direct regular Luau entries. The VM caches imports by name and file. It tracks only the first 64 distinct requests per VM and requires two matching polls at least 250 ms apart. A change to a later dependency can require an entry refresh. Avoid moving modules during live play. [The image loader](https://github.com/letilav0/VISE/blob/55d46f99bba3b9fd47bdf99e0f54cf17b2fecd41/core/src/game_ui.cpp#L1157-L1216) accepts regular images contained under the scripts root, up to 8 MiB. Retain explicit picture names and dimensions across path changes. There is no direct JSON or INI read from the VM. The Python companion publishes validated values to the existing event bridge.

### Dev.8 evidence

- Commit `26bfdcf` moves all 55 remaining flat Partner modules. The dev.7 comparison checks every Luau payload after substituting only import paths and the build version. The new installer stops on leftover flat modules from an incomplete install. The managed upgrade records removed files for rollback.
- Windows passed 51 offline suites, 11 unchanged reference traces, both sprite checks, nine foundation tests and the driver report test. VISE validated all 67 packaged Luau files with zero errors and warnings. All 18 installer scenarios passed, including manual R1 and both manual and managed dev.7. Ten legacy updater tests passed. Windows could not create the optional test symlink. The separate reparse-point check passed.
- The verified backup contained 371 files. A disposable dev.7 copy returned byte-for-byte to its starting state after upgrade, watcher sync, rollback and resync. Six simulated interruptions in each direction preserved the starting files. Manual 0.3.4.11 and 0.3.4.7 recovered at all 602 injected interruptions. Two optional historical fixtures were unavailable. Rebuilding from a full project archive with its Git attributes reproduced both artifacts byte-for-byte.
- The closed-game installation changed 123 expected paths. All 126 packaged files matched. The installed entry points reach all 65 Partner modules in 12 groups. The other 45 library files belong to VISE. The three JSON stores, profiles, editable config and baseline matched the backup. The watcher cache retained 27 settings and 23 message arrays.
- Installer SHA-256 `7a76b9c227fd42d2a366fc11ebde43b157765b70d4de443b2c23d44c4f6dbc35`. Manual ZIP SHA-256 `146cc2f892ec0a3e6e635a0282f03950ac4b852d5cc570fc64f0116032e59d40`.
- **Pending live testing** — verify startup and registration, the booking page and profile choices, dispatch, navigation, boarding, payment, cleanup and restart using the [owner checklist](../../rydeme-partner/README.md#owner-checklist). No live dev.8 results are claimed.

### Dev.7 evidence

- `1d9c698` implements the booking page. `a416abd` packages the baseline migration and retires `lib/rdyeme_area_pics.luau` after checking the import graph. The cleanup branch tip `f499694` is preserved in `bbf52f1` with an identical Git tree to `a416abd`.
- Windows passed 51 offline Luau suites, all 11 unchanged dev.1 trace hashes, phone and HUD sprite checks and nine foundation tests. The phone peaked at 444 sprites against a budget of 480. The VISE validator accepted 12 changed or mapped modules without warnings. The sampled means were 0.0511 ms per simulated tick and 0.9332 ms per search. These are offline timings.
- All 16 install, verify and rollback scenarios passed, including manual R1 and managed and manual dev.6. Manual 0.3.4.11 and 0.3.4.7 passed 346 injected interruptions. Two optional older fixtures were absent. The driver report test and ten legacy updater tests passed. Windows could not create the test symlink, so that case was skipped. The separate reparse-point guard test passed. A disposable copy of the dev.6 installation passed eight upgrade and eight rollback interruptions, watcher synchronization and an exact rollback.
- With the game closed, the verified backup contained 372 files. The upgrade changed eight paths. All 126 ZIP files matched the installed bytes. The three active stores, INI and messages retained identical bytes. The watcher cache held 27 settings and 23 message arrays. The library directory contained only 45 VISE files and 65 Partner modules. Local obsolete diagnostics, example backups and an inactive predecessor session counter were archived outside the installation and repository.
- Installer SHA-256 `d8840788c1afe87bc1342206b09f005b41b497684399b1d266f505bb9e43cff5`. Manual ZIP SHA-256 `0045f7dc9b4d3f1589b1d1386466d36ceac26aeac67cab8cac922a513bd0e511`.
- **Pending in game** — startup, visual and controller checks, per-driver persistence, customized banners, consecutive Developer offers and normal-profile payment and reload. See the [owner checklist](../../rydeme-partner/README.md#owner-checklist). Dev.6 remains the last live startup check.

### Dev.6 evidence

- Structural commits `a335451`, `75cf3ff` and `84e3876` separate the source map, media and configuration work. All ten relocated PNGs, both licenses and ten mapped module payloads match dev.5. The build checks the complete set of picture references. VISE validated the 15 changed or remapped Luau files in the extracted ZIP without errors or warnings.
- 51 suites passed with 11 matching traces, plus phone and HUD sprite checks, nine foundation tests and 14 upgrade paths including manual R1 and managed/manual dev.5. The test suite covers duplicate configurations, preserving subsequent edits, legacy paths and 342 injected interruptions with exact rollback. Two optional historical fixtures were unavailable. The current sample averaged 0.0580 ms per simulated tick and 1.0577 ms per search. The same 3,600 HUD frames produced 115,200 sprites and 60 timer formats in 63.46 ms. These timings fall within the earlier dev.5 ranges.
- The installer SHA-256 is `89ac79c4962f92193a0d048313431832efbc0188b368301b8b73a83e21152ae6`. The manual ZIP hash is `948a59f863245b5c6161792e81f821e13504a8039ad251cea325ddcf5eaba8e3`. A fresh 379-file private backup passed readback. A disposable upgrade returned exactly to dev.5 after rollback and resync. The live upgrade changed the 35 expected paths. Both editable files retained identical bytes and the watcher cache contained 27 settings and 23 message arrays.

- GTA VI 1.0.2.1 and VISE 0.9.7 loaded dev.6 in session 96. The log showed one entry load, one phone registration attempt, the same icon key and nine successful loads under `scripts/rydeme/media/`. The log recorded the phone opening and handling input. The owner confirmed that the icon, menu and text looked normal. The additional CJK font atlas is conditional. Its path was exercised in the offline phone fixture. All 127 packaged files matched the installed files, both driver snapshots were identical and only the Partner session number changed at startup. One companion watcher remained active. A 173 ms startup hitch was attributed to VISE Menu. The migrated modules are byte-identical to the dev.5 reload test. No forced dev.6 module reload was needed for the media move.

### Dev.5 baseline evidence

- Windows checks passed for 51 Luau suites, 11 unchanged traces, phone sprites, nine foundation tests, 12 transition scenarios including manual R1 and managed/manual dev.1 through dev.4, and 262 injected interruptions across two legacy releases. The optional previous-version and 0.3.4.8 fixtures were unavailable. The installed validator reported zero errors and warnings across all 27 changed Luau files in the extracted package.
- The private Python installer SHA-256 is `dd8244d1df7763d4596bfd6fc913f25036ddae923b59db44ee15596e040e39f9`. The manual ZIP hash is `dd7d63b05ca139996b1d0dd17a1f8866efe3d3f94be24d508c712ad241a8429c`. All 127 packaged files matched installation. A verified private backup covered 379 files. A copy of the actual installation returned byte for byte to dev.3 after rollback and cache refresh.
- Sessions 93–95 on GTA VI 1.0.2.1 showed one phone registration attempt per load, no logged errors and two idle reloads. A temporary count-only probe in nested preferences confirmed 27 settings and 23 message arrays. Restoring the packaged bytes triggered the second reload. Session 95 recorded one launch for the observed app opening and a normal back exit. One settings watcher remained active. Both snapshots and the INI matched the backup. Only the session counter differed in the Partner store immediately afterwards.
- Both outgoing VMs reported suspension storage unavailable during `Career.flush`. [VISE freezes disk-backed storage on watched reload](https://github.com/letilav0/VISE/blob/55d46f99bba3b9fd47bdf99e0f54cf17b2fecd41/plugins/luau/src/plugin.cpp#L7921-L7926). Avoid relying on unload writes. Check checkpoint timing under active holds separately. One reload hitch was 207.7 ms, led by VISE Luau. Avoid routine module reloads during gameplay.
- Three alternating dev.4/dev.5 offline trials gave median mean tick times of 0.0571/0.0575 ms and mean search times of 1.0429/1.0499 ms. Each trial sampled 181,071 ticks and 10,000 searches. HUD timing for 3,600 frames rose from 55.49 to 75.06 ms in that sample. Seven further pairs with alternating run order under variable host load gave 146.63/149.82 ms medians and overlapping ranges. Counts stayed at 115,200 sprites and 60 timer formats. No stable gameplay slowdown was established. Keep matched live frame timing, visible customized text, pickup and settlement, and absence of duplicate input or timers under sustained gameplay open.

## Previous private build - 0.5.2-dev.4

Private branch `testing/v0.5.2-dev.4` extends dev.3. See the [owner guide](../../rydeme-partner/README.md#settings-and-passenger-messages). Preserve native banner filtering, the in-app offer, explicit acceptance, monetary values, Developer labels and future-event-only updates. All 51 offline suites, 11 trace checks, eight foundation tests and ten installer scenarios passed. A disposable copy restored 224 files exactly. Live custom banner delivery still needs observation.

## Previous private build - 0.5.2-dev.3

Local branch `testing/v0.5.2-dev.3` starts from dev.2 at `4291e85`. Developer now uses continuous dispatch. Completion, decline, expiry and cancellation leave the driver online. Retry temporary route failures, require explicit acceptance and preserve simulation-only earnings. Keep at least three seconds after a decline to choose Go offline. Existing mission, safety and vehicle checks still apply. See [owner testing](../../rydeme-partner/README.md#owner-testing) and [profile regression](../../rydeme-partner/tests/profiles.luau).

Session 91 on dev.2 recorded a forced sign-out after a decline. In session 92 VISE loaded dev.3 once with one phone registration and no script errors. The driver snapshots and INI matched the private backup. Only the Partner session counter changed in the main store. The game advanced its own save generation after resuming. Session 92 confirmed five successive declines and replacement offers. A wanted level ended the shift with a misleading Trip canceled notice despite no accepted ride.

Windows checks passed across 51 offline suites, 11 unchanged traces, the phone sprite check, eight installer paths and eight foundation tests. The simulated profile test failed on dev.2 after completion and passed on dev.3 across all four outcomes and manual sign-out. A disposable copy of the installed tree rolled back exactly to dev.2. The private Python installer SHA-256 is bd4a41db1b7119c2ff612c4d9e036ffcf971921ffa37816c075db1a3dd8ba12b.

## Previous private build · 0.5.2-dev.2

Testing branch `testing/v0.5.2-dev.2` starts from the verified dev.1 spacing build `5a62b29`. Public rollback remains [0.5.1-R1](https://github.com/diskondire/RydeME-Partner/commit/d0818c35dae9e48d9b763c6dc0f82ba4e208defd). Both target GTA VI 1.0.2.1 with VISE 0.9.7. The new build is installed for owner testing. Sessions 90 and 91 verified startup and one idle reload. Both driver snapshots matched after the legacy duration correction. The unload storage warning and a 179 ms reload hitch remain open. No public merge or release is authorized.

- [Passenger refactor](https://trello.com/c/pxEC2nuy) · `rdyeme_ride` retains the job, transitions, clocks and coordination. `rdyeme_passenger` owns donor selection, acquisition, seat tasks and release. `rdyeme_behaviour` owns choices, waiting recovery and phone scenarios, reusing Fare and Walk. `rdyeme_conversation` selects turns for Voice. Existing Party, Spawn, Cleanup and Exit retain their specialized work. This keeps state on the job without extra tick handlers or reverse dependencies on Ride.
- [Pool corrections](https://trello.com/c/mK0LHKcV) · Routine arrival notices and duplicate route panels are suppressed. The HUD reads the current leg and existing Group seat confirmations. Separate passenger messages, warnings, GPS and settlement remain.
- [Driver snapshots](https://trello.com/c/QUDMcnnb) · Schema 2 is observational. Lucia follows her loaded story, Jason uses the Partner store and Developer stays session-only. The earlier independent-career proposal is deferred. Never apply the synthetic fixture migrator to a real installation. No automatic import or credit on load.
- [Settings](https://trello.com/c/YgaBWxCt) and [messages](https://trello.com/c/qyciZ4BU) · The installer merges 27 grouped settings with separate sync metadata. The optional companion supplies validated future variants with a driver placeholder. Booking offers still require explicit input. No update automation, new services, fare changes or native diagnostic helper.
- [Installer and owner guide](../../rydeme-partner/README.md#owner-testing) · The installed version comes from the runtime config and the build verifies package and lock consistency. Use the managed installer for rollback. Keep the backups private.
- [Windows evidence](../../rydeme-partner/tests/evidence/dev2.md) · Diagnosis, trace comparisons, package verification, performance samples and current live limits. Keep the [owner checklist](../../rydeme-partner/README.md#owner-checklist) open until demonstrated in game.

## Historical dev.1 evidence

The following Linux development findings and Windows session 85 observations are specific to dev.1. The current scope above supersedes the earlier migration and release plans. The testing branch descended from the cleanup tree at `58fcb28`.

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

* **Packaging.** Both READMEs distinguish the public 0.5.1 ZIP from the R1 runtime. The pinned R1 ZIP contains 44 shared Luau modules plus one UI atlas and two licenses alongside 77 mod files. The original 0.5.1 manifest differs in the main entry hash. `tools/build.py` recognizes both and checks package, lock and runtime versions together. `scripts/rydeme/lib/core/config.luau` supplies the displayed version to the menu, splash, settings and entry log. `tools/package051.py` writes a manual ZIP under ignored `dist/` with no installer, private data, INI, generated sync VM or user messages. Published archives and historical manifests are unchanged.
* **Storage.** `tools/migrate_fixture.py` rehearses migration using a flat disposable directory containing a decoded `story.json` and any original store, settings and mock save files. JSON null means a confirmed empty story. Missing or unreadable story evidence is an error. A separate staged output holds byte-checked backups, a schema 1 marker and a candidate named `rdyeme_partner.json` to match the VISE entry stem. Writes are flushed and reread before directory publication. Originals stay untouched. Conflicting snapshot totals, missing receipts, receipts exceeding counters, invalid scores and unsupported formats stop the rehearsal. No sums are added to career totals. A repeated run validates the existing target. Copy only the candidate to a compatible **fixture** for portability tests.
* **Key audit.** Lucia uses the current `Ober Pro Stats` blob with `Ober Stats` fallback in the legacy path. The fixture puts canonical Lucia counters beside Jason's `stats`, `created` and revisions in `rdyeme_profiles_v1`. The `drivers` snapshot supplies corroboration only. The whole partner store survives, including `pro_settings_v1` with Lucia booking fields, `rdyeme_second_preferences`, `pro_disabled`, `rdyeme_second_services`, `rdyeme_safety_v1`, `rdyeme_guide_v1`, `ober_net`, `ober_session`, original and revision-prefixed `pro_history_count` and `pro_trip_N` rows, and unknown keys. Runtime cleanup still owns obsolete `ober_recent`, `ober_noroute` and `ober_seat_misses`. Membership and rating use counters. Developer and payable tickets remain session-only.
* **Migration gate.** `rdyeme_profiles` and `rdyeme_stats` use independent careers only when the test harness enables `unifiedFixture`. The normal build rejects a marked fixture and retains legacy authority. The offline importer requires complete v3 counters. It cannot extract real saves, audit unvisited saves, detect every possible missing file or prove the origin of a receipt without an identifier. A live migration needs a verified, read-only capture of current and fallback save evidence before R1 can refresh its snapshot, a complete backup and a recovery procedure tested on Windows. Retain both original stores. No automatic migration, retirement, history pruning or payment replay.
* **Dev.1 settings.** In a disposable installer fixture, option 4 generates or merges all 27 phone settings using the existing bounds and defaults. `tools/update.py.in` accepts the legacy Settings section and writes grouped sections with units and hints. LastSync stays inline for compatibility. A change on only one side wins. Divergent edits stop for review. Booking preferences stay outside the INI.
* **Managed reload.** After building the matching installer, copy the [message example](../../rydeme-partner/scripts/rydeme/config/messages.json) to the disposable scripts folder for this historical test. Run `python tools/sync.py <fixture-scripts> --watch`. The companion samples bounded files every five seconds and confirms stability after 0.5 seconds. Invalid edits retain the session cache. Instruction fields are ignored. Only waiting, door, walking and group accept 1–12 distinct printable ASCII variants of up to 96 bytes. Omitted categories use built-ins. Normally no file access occurs in the game tick.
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

* **Build and fixtures.** Node 24.18.0 and Python 3.12.14 ran the [dev.1 handoff commands](https://github.com/diskondire/RydeME-Partner/blob/5a62b293e68ea3fcc4590d787cfb0531bee8608b/docs/ai/local-codex-handoff.md). All 50 Luau suites, 8 foundation tests and 4 installer transition scenarios passed. `tools/test_update.py` passed 10 tests. Windows could not create the symlink for the remaining test, including on retry. The reparse guard test passed. The installer SHA-256 matched the handoff. Rebuilding the ZIP in memory with Unix platform metadata reproduced the Linux digest. The ZIP was unused.
* **Closed-game verification.** The launcher-selected game executable matched the 1.0.2.1 profile SHA-256. The bundle and previous startup log identified VISE 0.9.7. All 124 files matched the R1 archive. A private backup of the full scripts tree, VISE profiles, settings, launcher data including story saves, and supporting files passed readback and SHA-256 comparison before installation.
* **Deployment.** Installer options 2, 1 and 2 verified R1, installed 0.5.2-dev.1 and verified it again. Only the main entry, config, journal, preferences, profiles, screen, stats and the new receipt differed. Every backed-up player store, setting and story save remained byte-identical. The installed `unifiedFixture` was false. No migration, companion or diagnostics deployment occurred. In a separate runtime-only copy, options 3 and 2 restored and verified all 124 R1 files using the actual receipt. That test left dev.1 installed.
* **Live startup, session 85.** The runtime logged 0.5.2-dev.1, loaded the story generation, saved a driver snapshot and registered the phone app on the first attempt. The phone opened and accepted input. At the startup comparison, both driver snapshots matched R1 and only the partner session counter had changed. A 16.819 ms hitch was led by VISE Menu (14.538 ms) before any passenger spawn.
* **Live RydePool trip, session 85.** The HUD and Driver updates showed an offer before explicit acceptance. No offer banner was logged. Both riders spawned on attempt one, occupied distinct seats and travelled to a shared destination. Creation took 2.99 and 0.03 ms respectively. Logged gaps until ready were 149.74 and 148.19 ms, which do not measure blocked frame time. Both passenger messages reached the feed and queued banners with no delay. The game reported a 2,354 m position jump and resumed after finding no save load. Exclude this ride from normal journey timing comparisons. One bank credit and one settlement matched a single completed receipt and the active driver's earnings increase, including a bonus. The other driver's snapshot remained unchanged. This verifies the in-session records only.
* **Live reload, session 85.** After the credit, the game recorded a successful story write and sign-out. The same save container loaded as generation 2 with the completed ride and matching earnings. The log still contained one credit and one settlement. One new completed receipt persisted. The second driver snapshot and shared safety record were unchanged from backup. A separate disposable slot was not established by the log.
* **Settings follow-up.** Moved the three Settings section headings down 11 layout units without shifting the controls. Reload preserved both snapshots and the completed receipt. Two unload warnings reported unavailable suspension storage. The stored safety record remained unchanged. The INI and companion cache matched all 27 settings. After removing the separate test panel and native helper, the original Partner entry was restored and all 77 runtime files matched the spacing build. The Luau suites, foundation tests and installer transitions passed again. Confirm the revised spacing and live INI edits on screen.
* **Pending in-game checks.** Confirm the visible bank delta and unchanged balance after reload. Check splash, chooser, totals and holds on screen, System Information, decline, phone-open deferral, matching visible passenger text and Developer cash separately. Stop on any ambiguous payment or progress change. Follow the [recovery instructions](local-codex-handoff.md) before further testing.

## Open checks

| Area | What remains |
| --- | --- |
| Profiles | Confirm both driver totals before and after normal play and a story switch. Check bank deltas once, then verify no replay on reload. |
| Phone | Check passenger banner visibility in game. Keep new offers out of native banners. |
| Compatibility | Verify a clean manual install with VISE 0.9.7 and check that version labels match the published build. |
| Performance | Compare first and later passenger spawns on matched routes. Track [VISE Menu warnings](../performance-vise-0.9.5.md#session-45) separately. The reported cinematic jump crash still needs a reproducible case. |
| Vehicles | Test entry, blocked doors, seat assignment and exits across bike and car layouts. Verify RydeBike fallback in game before widening eligibility. |
| Packaging | R1 and dev.1 rollback passed in Windows fixtures. Retain the actual receipt, INI pair and matching saves. |

## Scope and evidence

Use the [roadmap](../../rydeme-partner/ROADMAP.md) for proposals and the [handoff index](README.md) for supporting evidence. Record the build, test conditions and observed results. Distinguish simulated checks from in-game results. Keep private profiles, logs and media projects outside the repository.

The [original approved scope and acceptance checklist](https://github.com/diskondire/RydeME-Partner/blob/1a09bf54fafb4a25c1100c8658d7aff411713c77/docs/RydeME-v0.4.0-Master-Specification.md) preserves earlier requirements, exclusions and design decisions. A historical checklist item alone does not establish current status.
