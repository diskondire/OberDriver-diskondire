# RydeME Partner master specification

Use this file for current decisions across development, UI, planning, compatibility and release work. Update it in the same change as any agreed behaviour change. Keep the filename stable. When work ships, replace the task with one line of context and a link to evidence. Keep any unverified behaviour under open checks.

## What already works

- [Driver app](../../rydeme-partner/README.md) â€” Home, Ride Types, Activity and Career include settings, help, receipts and separate Lucia and Jason profiles.
- [Bookings and pay](../../CHANGELOG.md) â€” Trip purpose, accommodation transfers, RydeBike, Group and RydePool bookings, rating limits and rewards shipped in v0.5.
- [Airport transfers](../../rydeme-partner/tests/context/airport.luau) — Airport bookings take priority on accommodation–airport trips. Airport bonuses are deferred and physical luggage remains experimental.
- [Driving and messages](../../rydeme-partner/releases/v0.5.1/) â€” v0.5.1 added simultaneous routes, seat checks, rolling pickups, passenger messages and supplementary driver snapshots. Offers stay in the app and require a driver response.
- [Showcases](../../README.md#gameplay-showcase) â€” The v0.4 previews are historical. Use footage from the build being promoted for future videos.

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

## Open checks

| Area | What remains |
| --- | --- |
| Profiles | Verify independent profile persistence across story loads and safe legacy migration; retain existing save authority until the new implementation passes migration checks. |
| Phone | Check passenger banner visibility in game. Keep new offers out of native banners. |
| Compatibility | Verify a clean manual install with VISE 0.9.7 and check that version labels match the published build. |
| Performance | Compare first and later passenger spawns on matched routes. Track [VISE Menu warnings](../performance-vise-0.9.5.md#session-45) separately. The reported cinematic jump crash still needs a reproducible case. |
| Vehicles | Test entry, blocked doors, seat assignment and exits across bike and car layouts. Verify RydeBike fallback in game before widening eligibility. |
| Packaging | Resolve the old ZIP builderâ€™s 0.5.1 check against the 0.5.1-R1 installer version. The public ZIP is a manual install. Preserve rollback fixtures and published archives. |

## Scope and evidence

Use the [roadmap](../../rydeme-partner/ROADMAP.md) for proposals and the [handoff index](README.md) for supporting evidence. Record the build, test conditions and observed results. Distinguish simulated checks from in-game results. Keep private profiles, logs and media projects outside the repository.

The [original approved scope and acceptance checklist](https://github.com/diskondire/RydeME-Partner/blob/1a09bf54fafb4a25c1100c8658d7aff411713c77/docs/RydeME-v0.4.0-Master-Specification.md) preserves earlier requirements, exclusions and design decisions. A historical checklist item alone does not establish current status.
