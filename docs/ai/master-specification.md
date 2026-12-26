# RydeME Partner master specification

## Repository policy

The owner designated `develop` as the default for every agent on 26 December 2026. Combine development, testing, documentation and research there. Keep `main` unchanged for stable public releases until the owner explicitly approves integration and release. Do not create a separate testing branch.

The starting source is tag `v0.5.5-dev.14` at [`975a1103502b9b006243120f53b14f5d8d2e96c8`](https://github.com/diskondire/RydeME-Partner/commit/975a1103502b9b006243120f53b14f5d8d2e96c8). See [checkpoint tags and rollback](MASTER-COORDINATION.md#branches-and-checkpoints) for the earlier tips. Use the current `develop` commit for new work. Prior branch names identify historical evidence. The [research register](../research/README.md) separates verified findings, proposals and owner decisions. Its publication changes no gameplay rules.

## Unified Developer workspace

At the dev.14 checkpoint, Developer opens [Home → Overview](../testing/0.5.5-dev14.md). Keep the four global footer destinations. The internal tabs share a header, simulation status, resolved tier, dark palette, Review and controller navigation. Scenario retains presets, booking and route filters. Driver retains simulated membership and rating. Runtime retains timing, diagnostics, both passenger policies and a reset that defaults to Cancel. The old standalone Tools route is retired.

Always use the live start gate. An unavailable reason must never imply a different specific violation. Pending sign-in still waits for phone closure. Require explicit acceptance and keep dispatch running between requests. Online work, pending offers, trips and service navigation lock edits, including an open selection sheet. Incoming work takes priority over the workspace. Keep simulated earnings, overrides, receipts and ordinary saves isolated.

## Future release planning

The owner approved the revised [release families and milestone names](../../rydeme-partner/ROADMAP.md#release-families-and-naming--owner-approved-26-december-2026) on 26 December 2026. Follow current Trello lists for individual feature planning; the roadmap does not authorize implementation or change the current runtime requirements.

## v0.5.6 integration architecture

All 12 [v0.5.6 design decisions](0.5.6-owner-review.md) are approved. From Bronze through Diamond, daily cancellation limits are 0/1/1/2/2 within weekly budgets of 0/1/2/3/5. A protected cancellation uses one of each. When either runs out, show the ordinary cancellation consequences before confirmation. Never debit BuckMe or wallet funds. Diamond also gets one separate, manually protected decline per game day.

Use the [shared calculation and renderer](0.5.6-perks-integration.md) for Career and the isolated read-only Developer preview. Keep immediate Developer tier selection. Use [both approved mockups](../ui-preview/v0.5.6/README.md) as the visual reference. Route v0.5.6 work through [Central Coordination](MASTER-COORDINATION.md#v056-coordination). Implementation requires a separate go-ahead after v0.5.5 UAT. Release approval remains separate.

### Approved five-tier benefits

The owner approved this cumulative design after the original worksheet. It supersedes the earlier item 06 deferral of two Diamond benefits. Count a confirmed booking once regardless of stops or riders. Preserve earned progress, ratings and preferences. Apply a promotion from the next offer.

| Tier | Completed bookings | Cumulative benefits and new choices | Standard extra wait | Protected cancellations per day / week | Default hold after clearance |
| --- | --- | --- | --- | --- | --- |
| Bronze | 0–9 | Group controls and full eligible Pool weight | +3 s | 0 / 0 | 60 s (0%) |
| Silver | 10–29 | Pool Reduced by default (half weight), Normal available | +2 s | 1 / 1 | 54 s (−10%) |
| Gold | 30–74 | Pool Off available, length Any, Short or Long | +1 s | 1 / 2 | 48 s (−20%) |
| Platinum | 75–149 | Higher rate of two eligible service draws and conditional 1.4× purpose weights | 0 s | 2 / 3 | 42 s (−30%) |
| Diamond | 150+ | One manual protected decline per day, two saved presets and one optional 2× preferred purpose | 0 s | 2 / 5 | 36 s (−40%) |

**Dispatch.** Preserve existing choices on upgrade. From Silver onward, Reduced is the default when Pool is enabled. Gold’s Short or Long preference triples that distance band’s cards within existing limits. When the eligible planning cap is at least 7 km, Platinum and Diamond weight Airport transfer, Hospitality and Business at 1.4× ordinary relative weight. The cap is the available planning range. Individual rides can be shorter.

**Diamond presets and preferred purpose.** Each normal Diamond driver can save two dispatch-preference presets. Recheck eligibility on recall. The preferred purpose defaults to none. Choose at most one of Airport transfer, Hospitality, Nightlife, Business, Shopping, Residential commute, Transport connection or Leisure. Standard is excluded. At the same 7 km cap threshold, use 2× ordinary relative weight for the chosen purpose, replacing any 1.4× weight on it. Never stack the weights. Keep the other Platinum weights. Existing vehicle, rating, seat and route checks still apply.

**Grace and earnings.** Every tier keeps 30 seconds of pickup grace with at least one review and a rounded rating of 4.50 or higher. Diamond’s 40-second proposal remains deferred. No membership multiplier applies to fares, tips or rewards. Daily and weekly goals and streak awards stay unchanged.

**Protection and safety.** Diamond’s separate decline preserves an existing positive streak only when deliberately selected on a live unaccepted offer. It pays nothing, adds no progress and keeps the ordinary wait. Capture the normal driver’s incident tier for the post-wanted hold. All tiers stay blocked while stars are positive or unknown. Apply the reduction only on confirmed clearance. Preserve longer holds, repeat incidents and other safety penalties across switches and reloads.

Keep the [approved eligibility, offer, save and reset rules](0.5.6-owner-review.md) and Developer isolation. The matrix authorizes design only. Implementation and native verification remain pending.

## dev.13 Home and profile switching

After a successful switch, show the selected driver's Home on the next paint. Keep reset, deletion and cancellation on their existing paths. Developer Home uses its own [surface tints](../testing/0.5.5-dev13.md) with the existing menu art and solid fallback. Native brightness still requires owner verification.

## dev.12 Developer Home

[Developer Home](../testing/0.5.5-dev12.md) introduced the dedicated dashboard. Dev.14 replaces its separate Tools shortcut. Preserve the dev.11 controls and guards, explicit booking response, continuous dispatch, simulated records, both normal dashboards and the local passenger trial. Resolve the displayed tier from current simulated progress. Keep benefits deferred.

## dev.11 testing scope

The [dev.11 task](../testing/0.5.5-dev11.md) branched from dev.10 at `f45f4c9`. That build introduced Scenario, Driver and Runtime tabs with direct choices, scenario-only presets, a read-only review and a confirmed reset. Keep all 521 local trial looks, both passenger policies, stored tool preferences and simulated progress isolation.

Only a signed-in normal driver can incur a new wanted incident, including between Go online and phone close. An unresolved incident survives sign-out and becomes a cooldown when a valid sample reaches zero. Unrelated offline stars cannot add incidents or renew timers. All profiles need a valid zero-star reading to sign in. Developer retains its existing in-shift simulation exemption. Keep shared normal holds, longer penalties, passenger cleanup, cancellation and settlement rules.

## NPC-Wardrobe development scope

**v0.5.5 public catalogue.** With the bundled Stage C pack enabled, Lucia and Jason use the catalogue with the existing nearby passenger fallback. Developer defaults to Strict and retains the Unrestricted diagnostic. Developer rides remain simulated. The owner approved the six runtime modules for public distribution. Local speech and behaviour diagnostics are excluded. Native testing covered Lucia only on this build.

Standard, Shopping, residential commutes and transport connections share ordinary civilian looks. Business, Nightlife, airport, hotel, resort and leisure trips retain outfit permissions. Keep Stage C restrictions, technical holds and the 59 equipment exclusions in contextual mode. Choose a model and outfit together, then keep that selection through exit. The last 12 boarded models and their head components are remembered separately for each profile. A shared head component is a proxy for similarity. Check visual variety in game.

Generate the private pack with [the variety exporter](../../rydeme-partner/tools/variety_wardrobe.py) and the local SDK and reviewed evidence. Only the six approved release modules may ship with the [catalogue notices](../../rydeme-partner/scripts/licenses/rdyeme_Catalogue-LICENSE.txt). Keep source datasets, intermediate exports and logs private. Run the wardrobe fixture with `RYDE_EXPANSION=C` and `RYDE_VARIETY=1`. The playtest adds 224 alternate looks on 70 models to the 521 preferred looks. Historical component matches do not establish forced application, visual fit, boarding or cleanup. Check these in game, including single-credit settlement for each paid driver and no payout for Developer.

The [original dev.10 wardrobe plan](v0.5.5dev10-masterspec.txt) uses `testing/v0.5.5-dev.10` as the source baseline. The former dev.5 branch is retired; its historical evidence remains valid for its original builds. Sessions A–C are complete. The owner subsequently authorized the [521-look Developer trial](../testing/0.5.5-dev10-wardrobe.md#developer-expansion-to-521) for native testing. The 54 additional contextual pairs retain their purpose restrictions in both modes. Strict selection prioritizes visible attire, uses occupation secondarily and filters unsuitable uniforms. Unrestricted selection is a separate Developer option. The all-profile playtest above supersedes the original Developer-only scope. The owner resolved Hotel Transfer placement and Shuttle boarding. Reopen only with regression evidence. See the [Session D handoff](../testing/0.5.5-dev10-wardrobe.md) and [technical audit](../testing/0.5.5-dev10-audit.md).

Use this file for current decisions across development, UI, planning, compatibility and release work. Update it in the same change as any agreed behaviour change. Keep the filename stable. When work ships, replace the task with one line of context and a link to evidence. Keep any unverified behaviour under open checks.

## What already works

- [Driver app](../../rydeme-partner/README.md) — Home, Ride Types, Activity and Career include settings, help, receipts and separate Lucia and Jason profiles.
- [Bookings and pay](../../CHANGELOG.md) — Trip purpose, accommodation transfers, RydeBike, Group and RydePool bookings, rating limits and rewards shipped in v0.5.
- [Airport transfers](../../rydeme-partner/tests/context/airport.luau) — Airport bookings take priority on accommodation–airport trips. Airport bonuses are deferred and physical luggage work was cancelled.
- [Driving and messages](../../rydeme-partner/releases/v0.5.1/) — v0.5.1 added simultaneous routes, seat checks, rolling pickups, passenger messages and supplementary driver snapshots. Offers stay in the app and require a driver response.
- [Showcases](../../README.md#gameplay-showcase) — The v0.4 previews are historical. Use footage from the build being promoted for future videos.

## Current development build

The owner formally accepted optimization Phase 3 on the [dev.10 baseline `33fc81f`](../testing/0.5.5-dev10-wardrobe.md#accepted-development-baseline--session-46) subject to the save/reload waiver. Keep the original 270 eligible Developer looks (198 contextual and 72 general), Strict selection, exact verification and all ownership safeguards. 3B remains deferred upstream. [VISE #483](https://github.com/letilav0/VISE/issues/483) is closed. The [Phase 4 implementation](0.5.5-dev10-phase4-handoff.md) uses the full 2 MiB atlas budget. Runtime `fd408f9` retained the accepted `0f61183` UI and was tested on GTA VI 1.0.2.1 with VISE 0.9.10. The owner accepted Phase 4 in Session 48. The [optimization audit](../testing/0.5.5-dev10-optimization-report.md) is closed. The Session D wardrobe trial uses separate phase numbers.

The **0.5.5-dev.14** checkpoint inherits the finalized v0.5.4 UI and passenger fixes from `17a1b16`. See [integration and offline checks](../testing/0.5.5-dev1-evidence.md). Use incremental deployment after regression testing. Preserve the stable receipt and player data.

- The [Session 49 Group hotfix](../testing/0.5.5-dev10-wardrobe.md#session-49-group-hotfix) remains in the current source. The owner [accepted Group spawning in Session 50](../testing/0.5.5-dev10-wardrobe.md#session-50-spawning-acceptance). Stuck-passenger recovery remains unverified in game. Plan rider 3 independently on approach, revalidate safe placement and keep the 1.5-second creation gap and five-second stopped placement window. Retry a confirmed no-route walk once on the same seat. Only allow partial boarding recovery from 12 stopped seconds with a confirmed rider and repeated route failure for every remaining rider. Keep the normal 25 seconds for ongoing boarding and other delays.
- Prioritize safe direct matches, then related styles, then generic civilians. Compare available models near the pickup, driver and held donors. Ride Type influences selection within a tier. Of 417 models, 329 have style labels, 50 remain unknown and 38 are excluded. Preserve search bounds, group diversity, fallback and dispatch rules. Keep inferred outfit hints separate from live verification.
- Prefer localized vehicle labels, then catalogue names and readable category fallbacks. Identification must not alter eligibility, seat checks or XL approval.
- Offer opt-in mid-journey conversation through the existing speech queue. Suppress it during phone use, prompts, unsafe driving, boarding and exits. Keep the 27 existing INI keys intact. Retry temporary playback blocks every three seconds within the conversation window. Use the normal 30-55% opening threshold and 70% cutoff on eligible car trips of at least 1 km direct distance. Skip the next eligible ride after accepted playback. Keep normal passenger phone use.

## Current stable build

**0.5.4** is the stable release targeting GTA VI 1.0.2.1 and VISE 0.9.8. Keep slot 0 for the player and use only a free job slot. Keep all storage identities, preferences, service weights, supplements and Developer isolation unchanged.

Group offers request two or three reachable passenger seats, rechecked at acceptance. Stagger validated spawns, reserve separate doors and retain only confirmed riders after partial boarding. Group has one pickup and up to three destinations. Skip rider 2’s reserved point and try wider positions on both sides before falling back. RydePool has two or three separate pickups and one destination per rider at most. With three pickups and two destinations, the first rider leaves at the first stop and the remaining two share the last stop. Keep the single-destination variants. Check seated riders before each drop and confirm the intermediate exit before continuing. One quote, one final settlement and one review. Keep the accepted quote on partial boarding, trim unused destinations and count only retained planned legs. No partial payment on interruption. Prefer varied contextual models and limit held donors to one normally or two during Group acquisition. Enter only unlocked doors and reserve activity points until released.

[Journey expansion](../testing/0.5.4-dev1-evidence.md) includes the [route chain](https://trello.com/c/tcbMfgC2), [Ride Types adjustment](https://trello.com/c/lNg1vdWB) and [third rider recovery](https://trello.com/c/EQfLdvq6). [Long-distance incentives](https://trello.com/c/Gb8SXQwN) stay disabled until the owner approves rates, thresholds, cap and stacking. Keep NPC classification for v0.5.5. Scheduled bookings are rejected.

**0.5.2** is the [stable rollback baseline](../../rydeme-partner/releases/v0.5.2/), promoted from owner-approved dev.9 at 209ed8f. Its recorded environment uses VISE 0.9.7 and GTA VI 1.0.2.1. The stable ZIP includes the Python installer and manual files.

Routine Developer notifications use the normal event title. Keep the test marker in logs and show **No payout** on simulated receipts. Normal payments retain the actual amount. Declines show **Booking declined** alone. Native banners reuse the registered launcher picture. Keep booking offers on the HUD and in the app.

A pending sign-in can recover after VISE reports the phone closed for half a second. A failed or invalid prompt pair can be registered again once per second during the same eligible offer. Preserve its deadline, fresh press requirement, safety gates, eligibility, dispatch weights and waits. Do not override a valid competing prompt or open the phone automatically.

The [Booking preferences page](../../rydeme-partner/README.md#booking-preferences) shows the active tier, booking switches, distance selector, Gold locks and help dialogs. Existing membership thresholds, Developer access and per-driver storage still apply. Changes affect new requests.

### Installed hierarchy

The historical 0.5.2-dev.8 migration moved 55 flat modules and left 65 libraries, including 18 passenger modules. The table below describes dev.14 with 67 libraries, including `pilot` and `wardrobe`. See the [82 managed paths](../../rydeme-partner/tools/runtime-files.txt). The [build](../../rydeme-partner/tools/build.py) maps `scripts/rydeme/lib/<group>/<name>.luau` in Git to `scripts/lib/rydeme/<group>/<name>.luau` in the game. Imports use `rydeme/<group>/<name>`. Apply this mapping for authorized direct deployments. No forwarding files or second library copies are needed.

| Source group | Modules |
| --- | ---: |
| [career](../../rydeme-partner/scripts/rydeme/lib/career/) | 3 |
| [core](../../rydeme-partner/scripts/rydeme/lib/core/) | 2 |
| [dispatch](../../rydeme-partner/scripts/rydeme/lib/dispatch/) | 5 |
| [driving](../../rydeme-partner/scripts/rydeme/lib/driving/) | 2 |
| [economy](../../rydeme-partner/scripts/rydeme/lib/economy/) | 3 |
| [locations](../../rydeme-partner/scripts/rydeme/lib/locations/) | 14 |
| [notifications](../../rydeme-partner/scripts/rydeme/lib/notifications/) | 2 |
| [passengers](../../rydeme-partner/scripts/rydeme/lib/passengers/) | 20 |
| [rides](../../rydeme-partner/scripts/rydeme/lib/rides/) | 2 |
| [storage](../../rydeme-partner/scripts/rydeme/lib/storage/) | 2 |
| [ui](../../rydeme-partner/scripts/rydeme/lib/ui/) | 9 |
| [vehicles](../../rydeme-partner/scripts/rydeme/lib/vehicles/) | 3 |

- The root entries are `rdyeme_partner.luau` and `rdyeme_drivers.luau`. The optional watcher manages `rdyeme_sync.luau`. The installer leaves VISE shared libraries in `scripts/lib/` and notices in `scripts/licenses/`.
- The entry scripts, generated companion and their `.data/rdyeme_partner.json`, `.data/rdyeme_drivers.json` and `.data/rdyeme_sync.json` identities are unchanged. Lucia follows the story, Jason uses the Partner store and Developer remains session-only.
- [Artwork](../../rydeme-partner/scripts/rydeme/media/) uses `rydeme/media/icons/` for the icon, menu, timer and UI atlases and `rydeme/media/branding/` for the mark. General glyph, label, mask, pixel and shape textures use the media root. Vehicle pictures remain in the menu atlas. No separate vehicle directory is needed. Both font notices moved to `scripts/licenses/`.

- [Passenger modules](../../rydeme-partner/scripts/rydeme/lib/passengers/) use `manager` for acquisition, seat tasks and release, `behaviour` for waiting choices, `scenarios` for the existing scenario helper, `speech` for conversation turns, `boarding` for vehicle access and `cleanup` for recovery. Voice playback, movement and spawn helpers now share this folder with the other passenger modules. The ride coordinator retains job state and clocks.
- [Storage modules](../../rydeme-partner/scripts/rydeme/lib/storage/) contain `stats` for story and snapshot totals and `preferences` for settings and companion validation. The driver listener is still a distinct entry. The migration adds no tick handlers, executables, forwarding modules or alternate storage keys.
- [Notification modules](../../rydeme-partner/scripts/rydeme/lib/notifications/) contain `journal` for activity, receipts, phone updates and the banner queue, and `card` for the in-app offer graphic. The 23 message arrays (excluding `_instructions` and `_example`) cover phone headings, passenger text and event-specific bodies. Live amounts, timers and routing remain game values. Offers still require input. No change to HUD-only notices or other apps.
- [Configuration and rollback](../../rydeme-partner/README.md#settings-and-passenger-messages) use `scripts/rydeme/config/RydeME.ini` and `scripts/rydeme/config/messages.json`. For each name check the canonical folder followed by legacy `scripts/config/`, `scripts/RydeME/` and `scripts/`. A single legacy copy is accepted. Ambiguity stops the operation. The managed installer records origins and moves contents with rollback. Only the exact previous example expands to the new template. Retain custom files and later edits. The watcher reads all supported layouts and retains its last valid cache during conflicts. The installer moves `.data/rydeme-ini.baseline` into `rydeme/config/` and tracks its origin for rollback. The generated `rdyeme_sync.luau` and `.data/rdyeme_sync.json` stay in place. [VISE 0.9.7 storage resolution](https://github.com/letilav0/VISE/blob/55d46f99bba3b9fd47bdf99e0f54cf17b2fecd41/plugins/luau/src/storage.cpp#L849-L904) fixes each entry to `.data/<script stem>.json` and rejects symbolic links. Stop the watcher before installation or rollback, then refresh the matching companion before launch.

### Compatibility evidence and limitations

In the historical 0.9.7 comparison, the installed Windows core, Luau plugin and validator matched the 0.9.7 runner bundle byte for byte. The installed validator accepted `require("rydeme/passengers/manager")` under `scripts/lib/` and rejected `require("rydeme/lib/passengers/manager")` when the file was directly under `scripts/rydeme/lib/`. [VISE resolution](https://github.com/letilav0/VISE/blob/55d46f99bba3b9fd47bdf99e0f54cf17b2fecd41/plugins/luau/src/luau_config.cpp) requires forward slashes, no extension, up to four segments and 128 bytes. Short filenames are scoped by their full import path. The build checks case-folded uniqueness and the exact module set. The alternative package-local import syntax depends on a package entry and changes how storage is addressed. The packaging map avoids that change. The source-only refactor reproduced both dev.5 artifacts byte for byte.

[VISE discovery](https://github.com/letilav0/VISE/blob/55d46f99bba3b9fd47bdf99e0f54cf17b2fecd41/plugins/luau/README.md) runs direct regular Luau entries. The VM caches imports by name and file. It tracks only the first 64 distinct requests per VM and requires two matching polls at least 250 ms apart. A change to a later dependency can require an entry refresh. Avoid moving modules during live play. [The image loader](https://github.com/letilav0/VISE/blob/55d46f99bba3b9fd47bdf99e0f54cf17b2fecd41/core/src/game_ui.cpp#L1157-L1216) accepts regular images contained under the scripts root, up to 8 MiB. Retain explicit picture names and dimensions across path changes. There is no direct JSON or INI read from the VM. The Python companion publishes validated values to the existing event bridge.

### Current verification

Incoming phone requests list all stops with horizontal response buttons. Career groups benefits, tools and account support. See [stable verification](../testing/0.5.4-evidence.md) for v0.5.4. See [v0.5.3-dev.1 offline evidence](../testing/0.5.3-dev1-evidence.md) for VISE 0.9.8, passenger checks, packaging and remaining gameplay risks.

See the [dev.9 testing record](../testing/0.5.2-dev9-evidence.md) for the offline reproductions, package hashes, rollback and owner UAT sign-off. Retain the [dev.8 baseline](../testing/0.5.2-dev8-evidence.md) for comparison. Use the [owner checklist](../../rydeme-partner/README.md#owner-checklist) for live acceptance.

[Build-specific dev.7 evidence](../testing/0.5.2-dev1-dev7-evidence.md#dev7-evidence) and [earlier private testing records](../testing/0.5.2-dev1-dev7-evidence.md) preserve checksums, verification, measured costs, migration safeguards and live observations. Those results apply only to the recorded builds.

## Continuing requirements and unresolved findings

- Keep the [four main tabs and Help Centre](../../rydeme-partner/README.md#driver-guide), fixed Ride Types pages and the [fixed names and portraits](../history/v0.4-development.md#combined-scope-delivered-in-dev9) for Lucia and Jason. Keep booking preferences outside the shared INI.
- Preserve native banner filtering, in-app offers, explicit acceptance, monetary values, Developer payment disclosures and future-event-only updates. Live customized banner delivery remains unverified.
- Developer uses continuous dispatch: completion, decline, expiry and cancellation leave the driver online. Retry temporary route failures; retain explicit acceptance, simulation-only earnings and at least three seconds after decline to choose Go offline. Existing mission, safety and vehicle checks apply. Session 92 recorded a misleading Trip canceled notice after a wanted level ended a shift with no accepted ride; recheck rather than assuming a fix.
- Keep passenger acquisition, waiting behaviour, conversation, boarding and cleanup separated from ride state and clocks; no additional tick handlers or reverse dependencies on the ride coordinator. Preserve Pool suppression of routine arrival notices and duplicate route panels, current-leg HUD and existing Group seat confirmations; retain messages, warnings, GPS and settlement.
- Driver snapshot schema 2 is observational. Independent careers remain deferred; no automatic migration, credit on load, retirement, history pruning or payment replay. Preserve original stores, receipts and unknown keys. Synthetic migration is fixture-only; a live migration would require explicit approval, read-only evidence and a tested Windows recovery procedure.
- Keep the 27 grouped settings, 23 validated message arrays, `{driver}` substitution, separate sync metadata and per-driver preferences. Divergent configuration edits stop for review; invalid edits retain the last valid cache. No automatic updates, new services, fare changes or native diagnostic helper are authorized by this record.
- VISE freezes disk-backed storage on watched reload; avoid relying on unload writes. Check checkpoint timing under active holds, the storage warning, reload hitch, Settings heading spacing, live INI edits, matched live frame timing, visible custom text, pickup and settlement, and absence of duplicate input or timers under sustained gameplay. Keep storage capacity, multi-key receipt consistency and ambiguous-credit recovery visible as blockers for unrestricted career growth. Never retry an ambiguous credit.
- Manual update checking is bounded and separate from gameplay; verify release compatibility explicitly, review notes and download manually. No automatic install, player data upload, background request or in-phone network check.
- Keep the pending live bank-delta/reload, splash, chooser, totals/holds, System Information, decline, phone-open deferral, passenger text and Developer cash checks from [session 85](../testing/0.5.2-dev1-dev7-evidence.md#windows-testing-deployment--2026-12-23) visible alongside the current owner checklist. Do not treat earlier results as current.

## Open checks

| Area | What remains |
| --- | --- |
| dev.14 workspace | [Owner checklist](../testing/0.5.5-dev14.md#native-acceptance) covers brightness, controls, profile switches, pending offers, session isolation and earlier wanted checks. The [independent review](../research/technical-review/README.md) is complete. Its findings remain open for disposition. |
| dev.10 wardrobe | [Observe repeated navigation failure and the conditional 12-second recovery](../testing/0.5.5-dev10-wardrobe.md#next-native-check) in future gameplay. Expanded pilot fit, timing, VM headroom, cleanup and settlement remain open. |
| dev.10 Phase 4 | [Session 48](../testing/0.5.5-dev10-optimization-report.md#session-48) records acceptance and outstanding evidence limits. Long offer still exceeds the proposed target. |
| dev.10 recovery | Save/reload was waived for Phase 3 and remains unverified. Offline recovery exercises do not establish native recovery. |
| Profiles | Confirm both driver totals before and after normal play and a story switch. Check bank deltas once, then verify no replay on reload. |
| Phone | Check passenger banner visibility in game. Keep new offers out of native banners. |
| Compatibility | For stable v0.5.4, check VISE 0.9.8 startup, version labels, compass distance, waypoint coexistence and mission handoff in game. |
| Performance | Measure CPU load on matched routes and compare the first passenger spawn with later spawns. See the [measurement plan](../../rydeme-partner/ROADMAP.md#open-performance-and-seat-investigations). Track [VISE Menu warnings](../testing/performance-vise-0.9.5.md#session-45) separately. The reported cinematic jump crash still needs a reproducible case. |
| Vehicles | Test entry, blocked doors, seat assignment and exits across bike and car layouts. Verify RydeBike fallback in game before widening eligibility. |
| Packaging | R1 and dev.1 rollback passed in Windows fixtures. The dev.10 inventory check does not certify upgrades or rollback. Retain the actual receipt, INI pair and matching saves. |

## Scope and evidence

Use the [live Trello board](https://trello.com/b/7eM3HZRl/gta6-rdyeme-partner) for proposals, task progress and acceptance criteria, and the [documentation index](../README.md) for supporting evidence. The [roadmap](../../rydeme-partner/ROADMAP.md) is a public-facing entry point, not an independent specification. Record the build, test conditions and observed results. Distinguish simulated checks from in-game results. Keep private profiles, logs and media projects outside the repository.

The [original approved scope and acceptance checklist](https://github.com/diskondire/RydeME-Partner/blob/1a09bf54fafb4a25c1100c8658d7aff411713c77/docs/RydeME-v0.4.0-Master-Specification.md) preserves earlier requirements, exclusions and design decisions. A historical checklist item alone does not establish current status.
