# RydeME Partner

## 0.5.6 · Career progression and membership benefits

[Package guide](rydeme-partner/releases/v0.5.6/) · [Tier rules](rydeme-partner/README.md#career-rules) · Windows · GTA VI 1.0.2.1 · VISE 1.0.0

- Added live Perks & Rewards and a simulated Developer preview. Both use the same five-tier rules.
- Added daily and weekly cancellation protection, a separate manual Diamond decline and confirmation text for exhausted allowances. Recheck the driver, seats, wanted status and remaining uses before spending protection.
- Expanded RydePool frequency options, added two Diamond presets and an optional preferred purpose, and kept displayed quotes independent of later preference changes.
- Applied tier discounts to the wait after wanted stars clear. Preserved longer safety holds and separated simulation from normal drivers.
- Clarified service descriptions and pickup counts. Added a short passenger reminder per pickup leg when the HUD has room.
- Reconciled deductions on zero-net receipts and switched the passenger catalogue to static VISE imports.

In-game checks remain open for phone button colour and focus, keyboard and controller input, allowance resets across reloads, wanted holds, payments and passenger cleanup. A passing offline test does not establish native behaviour.

## 0.5.5 · Contextual passengers and safer trip completion

[Release guide](rydeme-partner/releases/v0.5.5/) · Windows · GTA VI 1.0.2.1 · Full VISE 1.0.0 runner

- Expanded the passenger catalogue to 521 models and 745 looks, including 224 alternate outfits on 70 models. Each profile rotates recent faces independently. Lucia and Jason retain nearby passenger fallback. Developer defaults to Strict.
- Added optional passenger conversation and clearer vehicle names. Combined the Developer controls on Home and improved phone responsiveness for shifts, offers and cancellations.
- Bound reset confirmation to the visible action, active driver and loaded save. Added a fresh wanted check before settlement.
- Added bank headroom checks, a single submission, balance verification and persistent payment records. Removed the wallet retry. Unresolved claims block further payments and resets for that driver.
- Group and RydePool check exits and remaining seats before advancing. Cleanup tracks passenger identity and limits retries.

The [in-game checklist](docs/research/technical-review/p0-native.md) covers outstanding tests for input, payments, saves, safety holds, multi-stop exits and cleanup. The development checkpoints below preserve their original testing scope.

## 0.5.5-dev.14 · Unified Developer workspace

- Developer now opens Home with Overview, Scenario, Driver and Runtime. The compact scenario card and Diagnostics lead straight to the corresponding tab. The standalone Developer Tools submenu is retired. Career still handles profile switching. One dark palette covers the workspace, choices, Review and confirmations.
- Preserved simulated records, saved choices, booking acceptance, ongoing dispatch, sign-in checks and edit locks. An unsupported restriction gets a neutral fallback unless it is the actual driver-seat instruction.
- See [workspace measurements, regression coverage and outstanding native checks](docs/testing/0.5.5-dev14.md). Preview Benefits remains deferred.

## 0.5.5-dev.13 · Contrast and profile switching

- [`4eabd4c`](docs/testing/0.5.5-dev13.md) corrected the bright Home rows reported in native dev.12 testing. The offline replay gained a menu brightness check. Owner verification in game remains open.
- All six confirmed switches returned to the destination Home on the first offline paint. Reset, deletion and cancelled selections kept their existing paths.

## 0.5.5-dev.12 · Developer Home

- [`7b89288`](docs/testing/0.5.5-dev12.md) connected the approved V2 dashboard to live restrictions, simulated progress, saved preferences, Activity and the existing controls. Native testing exposed washed-out cards and a return-to-chooser defect. The split Home and Tools layout was superseded in dev.14.

## 0.5.5-dev.11 · Test controls and wanted incidents

- [`ba675d8`](docs/testing/0.5.5-dev11.md) introduced Scenario, Driver and Runtime, presets, selection sheets, Review and confirmed simulation reset. Dev.14 retains those controls on Home.
- Signed-out stars no longer create or extend a suspension. A valid zero reading is required to start. An incident incurred on a normal shift persists through sign-out. The existing Developer in-shift exemption remains. Offline lifecycle checks passed. Native mission, cooldown and reload checks remain open.

## 0.5.5-dev.10 - Development audit and Developer wardrobe trial

- Expanded the [Developer-only test catalogue](docs/testing/0.5.5-dev10-wardrobe.md#developer-expansion-to-521) from 270 to 521 preferred looks. Native coverage is partial.
- Added the opt-in Developer passenger pilot and group pickup recovery. Git defaults to the ordinary provider. See [native coverage and limitations](docs/testing/0.5.5-dev10-wardrobe.md).
- Hardened passenger ownership and cleanup, reduced repeated observations and shared fixed phone and HUD labels. See [measurements and Session 48 UI acceptance](docs/testing/0.5.5-dev10-optimization-report.md).
- Stages A–C (`955b83f`, `d6a04c6`, `4d4d793`) added 69, 128 and 54 preferred looks. The last 54 retain purpose restrictions in both policies. The owner accepted Group spawning in [Session 50](docs/testing/0.5.5-dev10-wardrobe.md#session-50-spawning-acceptance) on `fd408f9`. Repeated no-route recovery and full wardrobe coverage remain unverified in game.
- The owner closed the optimization audit after accepting Phase 3 at `33fc81f` and Phase 4 at `0f61183`. Matched phone mean fell from 323.46 to 269.54 submissions and peak from 465 to 376. Normal pickup fell from 32 to 21 and the long offer from 153 to 139, missing its sub-130 target. Phase 3 save/reload was waived.

## Between dev.5 and dev.10 · Consolidated evidence for dev.6–9

The available Git history and testing records establish no separate v0.5.5-dev.6 through dev.9 runtime checkpoints. The retired dev.5 tip `50f866f` still declared dev.5. Commit `e4aad3b` advanced the version directly to dev.10. No intermediate release or acceptance is inferred.

- The [classification baseline](docs/testing/0.5.5-dev1-evidence.md) carried forward through `a8d2f72` included 417 civilian identifiers and 329 vehicle names. At the dev.5 checkpoint, 329 civilian models had inferred styles, 50 remained unknown and 38 were excluded. Only 57 vehicles had eligibility records. The other 272 names were display-only.
- `fa5dc4b` mapped 523 research candidates. `9e74ea8` preserved the gated pilot, contextual selection, concurrent pickup, front-door geometry and Group boarding recovery. The [dev.10 evidence](docs/testing/0.5.5-dev10-wardrobe.md) distinguishes research candidates, eligible pairs and observed rides.

## 0.5.5-dev.5 - Passenger matching

- Jobs now prefer a matching passenger, then a related style, then a generic civilian. Thirty more model labels have activity or clothing classifications. Passenger selection logs include the purpose, style and match.
- The approved booking card stays. Optional journey conversations return to variable timing and wait while passengers use their phones.

## 0.5.5-dev.2 · Passenger conversation hotfix

- Temporary interruptions no longer use up the conversation before playback. The passenger may try again after three seconds while the ride remains eligible.
- Only an accepted opening line triggers the next-trip cooldown. Refused lines stay silent. The log now records planning, waiting reasons and playback results under `journey chat`.

## 0.5.5-dev.1 · Isolated offline development

- Passengers use purpose and Ride Type to prefer suitable donors. Vehicle names use the game label or catalogue without changing ride eligibility.
- Optional conversation uses existing native speech on longer car journeys. Enable it in Settings → Configuration while offline.
- [Verification and hotfix integration status](docs/testing/0.5.5-dev1-evidence.md).

## What's new in v0.5.4

- **Multi-stop Group and RydePool journeys:** Group carries two or three riders from one pickup to up to three destinations. RydePool collects two or three riders separately and supports shared or individual destinations. Each booking retains one quote, one final payment and one review.
- **Passenger behaviour:** Wider pavement searches help third-rider placement; staggered spawning, distinct boarding approaches, varied passenger models and accessible-building entry improve pickup handling. RydePool guidance identifies the next rider and stop, including the third passenger. An initial missed spawn check retries on the next tick.
- **Booking HUD and phone:** The compact HUD organizes fare, booking type, ETA and countdown, wraps long names and summarizes intermediate stops when needed. The phone shows the complete route and explicit Decline / Accept ride choices.
- **Activity and receipts:** Browse three rides per page, inspect route receipts with up to six stops, and open Ride performance for timing, comfort, driving, tips and deductions. Earnings includes ride summaries and driving insights; older missing measurements remain blank or dashed.
- **Career:** Driver benefits, booking preferences and support are grouped together, with eligibility and dispatch timing displayed in the benefits views.
- **Visual polish:** Softer Ride Types vehicle-image and highlight tints retain the original artwork.
- **Compatibility:** Targets GTA VI 1.0.2.1 on Windows with VISE 0.9.8; job GPS routing preserves personal waypoints. The combined release ZIP includes Python-assisted upgrades and manual fresh installation.
- **Developer testing:** Route filters cover three-pickup RydePool bookings with one, two or three destinations; simulated bookings do not pay real money.

Long-distance fare incentives remain disabled pending approval of rates and balancing. Full native route, boarding, exit and visual checks remain open; see the [stable v0.5.4 verification record](docs/testing/0.5.4-evidence.md).

## 0.5.4-dev.7 · Local development

- The booking HUD groups fare, booking type, ETA and timer above the route. Names wrap to two lines. Crowded offers summarize intermediate stops. The dashboard and phone route remain unchanged.
- [Booking HUD checks](docs/testing/0.5.4-dev7-evidence.md) cover the sample routes and countdown.

## 0.5.4-dev.6 · Local development

- Open Ride performance from a receipt to review the route, comfort, driving and earnings.
- RydePool names the next passenger and stop. The third greeting identifies the third passenger. A missed initial spawn check retries on the next frame. See [verification](docs/testing/0.5.4-dev6-evidence.md).

## 0.5.4-dev.5 · Local development

- RydePool can pick up three riders separately. Each route has one, two or three destinations, with a matching Developer filter.
- Activity shows three rides per page, a route receipt and driving insights. Career shows eligibility and dispatch timing together.
- See [offline evidence and owner checks](docs/testing/0.5.4-dev5-evidence.md).

## 0.5.4-dev.1 · Journey Expansion & Visual Polish · Private Windows build

- A third Group rider can try two wider verified pavement positions when the near spots are blocked.
- Group and RydePool can have separate drop-offs. The offer, GPS, phone and receipt follow one booking through final payment.
- Ride Types uses softer vehicle and highlight tints. The seven source images are unchanged.
- Long-distance incentives are configurable in source and disabled pending approval. See [verification and proposed rates](docs/testing/0.5.4-dev1-evidence.md).

## 0.5.3-dev.1 · Private Windows candidate · VISE 0.9.8

- Group bookings use two or three available passenger seats. Riders board independently and share one destination, quote, payment and review. RydePool retains two pickups.
- Passengers favour different models, approach assigned doors and reserve separate activities inside accessible buildings. Door locks stay under game control.
- The new GPS route follows the job blip when slot 1 is free. Coordinate fallback and personal waypoints remain available.
- The installer recognizes managed and manual v0.5.2 copies. See [offline testing and limits](docs/testing/0.5.3-dev1-evidence.md).

## [0.5.2](rydeme-partner/releases/v0.5.2/) · Windows · VISE 0.9.7

- Set Group, RydePool and trip length preferences under Career. Existing membership requirements still apply.
- Developer shifts continue after a ride, decline, cancellation or missed offer. Each booking requires acceptance. Developer fares show **No payout**.
- Phone notifications reuse the Partner logo. Routine titles are shorter and declined bookings show just the title.
- Going online can recover from a missed phone-close event. Failed or invalid HUD prompts retry without resetting the booking timer.
- One download includes the Python installer and manual files. Partner modules are grouped under `scripts/lib/rydeme/`. Existing installs should use the installer to migrate and preserve rollback.

## 0.5.2-dev.9 - Notification and HUD hotfix (testing)

- Removed the routine Developer title prefix and the extra line beneath Booking declined. Simulated payments keep No payout. Normal payments retain the credited amount.
- Reused the existing Partner launcher icon for native phone banners on VISE 0.9.7.
- Recovered missed phone-close events during sign-in and retried failed or invalid booking prompts without restarting the offer timer. Native appearance and focus checks remain open in the [testing record](docs/testing/0.5.2-dev9-evidence.md).
- Added managed and manual dev.8 upgrade recognition and rollback support.

## 0.5.2-dev.8 - Complete the Partner module migration

- Moved the remaining 55 flat libraries into the RydeME namespace. All 65 modules now install under `scripts/lib/rydeme/` in 12 groups. The entry names, settings, artwork and VISE storage paths stay the same.
- The [managed installer](rydeme-partner/README.md#install-and-recover) supports dev.7 upgrades and restores the previous module paths on rollback. It stops if a partial installation has unrecognized flat Partner modules.

## 0.5.2-dev.7 - Booking preferences and script cleanup

- Career shows membership access, Group and RydePool switches, a three-way trip length selector, help and membership benefits. Changes apply to future offers. Existing membership rules and stored choices carry over.
- The managed upgrade moves `rydeme-ini.baseline` beside the INI in `scripts/rydeme/config/`. It checks for duplicate files and restores the original location on rollback. VISE keeps the three active JSON stores in `scripts/.data/`.
- Retired the unused area picture index. The installer preserves the old module for rollback. [Testing notes](docs/testing/0.5.2-dev1-dev7-evidence.md#dev7-evidence) distinguish offline checks from pending gameplay tests.

## 0.5.2-dev.6 - Private runtime layout

- Find settings and notification templates in `scripts/rydeme/config/` and artwork in `scripts/rydeme/media/`. The managed upgrade preserves editable files and records their original paths for rollback.
- The build maps Phase 1 source modules from `scripts/rydeme/lib/` to the VISE import root under `scripts/lib/rydeme/`. Driver storage and the entry filenames remain unchanged.

## 0.5.2-dev.5 - Private hierarchy migration

- Grouped ten modules under `scripts/lib/rydeme/` for VISE 0.9.7. Existing entry names and driver storage stay in place.
- Moved editable settings and phone text to `scripts/config/` with conflict detection and reversible migration.

## 0.5.2-dev.4 - Private phone customization

- Configure all Partner phone notification titles and bodies in `scripts/RydeME/messages.json`. The watcher and installer support `RydeME.ini` alongside it.

## 0.5.2-dev.3 - Private Developer hotfix

- Developer stays online after completion, decline, expiry or cancellation. Use Home to go offline between requests. No real payout.

## 0.5.2-dev.2 · Private owner testing

- Separated passenger creation, boarding, waiting, phone use and conversations from ride coordination.
- RydePool shows one boarding instruction per stop. Group instructions follow the remaining passengers.
- Added structured driver snapshots and a read-only report of tips and fees from stored receipts. Save authority and pay rules are unchanged.
- Moved INI sync metadata out of the editable settings. Added optional `{driver}` in passenger messages.
- Updated the phone and installer version together. The [owner guide](rydeme-partner/README.md#owner-testing) covers installation and rollback.

## [0.5.1](rydeme-partner/releases/v0.5.1/)

- New rides still appear on the booking card and in **Driver updates**. Only the driver can accept or decline. New offers no longer trigger a native phone banner.
- Passengers send short messages when they appear near pickup. Passenger and payment alerts can appear as native banners after the phone closes. Open **Home → Up → Driver updates** for the last three messages.
- Keep your personal waypoint while following the job route. RydeME checks door and seat availability and gives boarding passengers a chance to keep up during a slow roll. Stop for reliable boarding.
- The manual ZIP includes all 45 VISE 0.9.7 Luau libraries so missing helpers no longer prevent the app from opening. A separate local driver snapshot preserves compatibility with existing story saves and RydeME storage.

## [0.5.1-dev.2](docs/testing/dev051.md) · Private owner testing

- Passengers now use conversational messages without a location prefix. Driver updates and the native banner request share the same text.
- Hold the latest banner while the phone is open. Drop stale booking and pickup alerts. Log the text and native queue result separately.

## [0.5.1-dev.1](docs/testing/dev051.md) · Private owner testing

- The development installer accepts VISE 0.9.7 for GTA VI 1.0.2.1. The [public v0.5.0 installer](rydeme-partner/releases/v0.5.0/) still checks for VISE 0.9.1 or 0.9.5.
- Keep a personal waypoint while navigating to a pickup or destination. If both job route slots are busy, the marker stays visible while RydeME retries.
- Check vehicle seats, doors and entry points before assigning riders. RydeME reuses vehicle geometry for up to one second and checks occupancy at assignment.
- Riders stay near the vehicle during a short, slow roll. Group riders can adjust their approach while keeping their reserved seats.
- Test booking and passenger messages in the RydeME phone UI and through native notifications on VISE 0.9.7. Normal and Developer profiles retain explicit booking controls.

## [0.5.0](rydeme-partner/releases/v0.5.0/)

- Booking cards show why the rider is travelling. Time of day, nearby destinations and checked routes shape requests.
- Hotel, Motel, Inn and Resort Transfers work both ways. Airport transfers take priority on trips between accommodation and the airport.
- RydeBike recognises a free rear seat on supported two-person motorcycles. Stop close to the rider. If mounting stalls within two metres for five seconds, the mod can try direct seating once.
- Revised fares include longer pickup allowances, Group and RydePool supplements and new daily, weekly and shift rewards. Rating affects the maximum trip distance.


## [0.4.0](rydeme-partner/releases/v0.4.0/)

- Navigate Home, Ride Types, Activity and Career from the four-tab footer.
- Browse seven ride types across three pages. Open the Help Centre from Career or Settings.
- Switch driver profiles, adjust daylight contrast and sync your settings with RydeME.ini.

- Keep Ride Types in fixed groups of three with a page-based scrollbar. The final page shows RydeBlack alone.
- Open Help Centre directly from Career and Settings. Keep the first-use introduction separate.
- Support dev.9 updates and rollback without changing the INI format.

## 0.4.0-dev.9

- Add daylight contrast to the phone and keep the night palette.
- Preserve driver slots as Lucia and Jason, remove renaming and add a two-column Help Centre with 14 answers.
- Add shared settings, offline fare and penalty controls, and installer option 4 for two-way INI sync.
- Withdraw pending requests when driver eligibility is lost. Preserve accepted rides.
- Support managed dev.8 upgrades and rollback.

## 0.4.0-dev.8

- Reuse Select Driver in Career. Confirm a driver with Continue and keep profile management available.
- Apply the supplied HUD notification design to ride offers, timers, boarding, service, comfort, earnings, rating and safety events. Remove the repeated response instructions while preserving native and phone controls.
- Show the destination in the driving instruction. Separate rider counts, stop distances and journey status.
- Log rider preparation, creation, lookup and outfit times for the [VISE 0.9.5 follow-up](docs/testing/performance-vise-0.9.5.md).
- Support upgrades and rollback from dev.7.

## 0.4.0-dev.7

- Recover missed phone launches on foot by checking the selected home slot against the registered RydeME Partner app. Preserve stock Settings and vehicle eligibility checks.
- Use the native HUD for Previous page and Next page. Remove directional captions across the phone menus.
- Darken phone backgrounds and cards while preserving text, logos, vehicle photos and focus highlights. Shorten Safety text to keep both lines visible.
- Support managed upgrades and rollback from dev.6.

## 0.4.0-dev.6

- Use LB and RB to switch tabs. Show the bumper controls on the game HUD while available. The footer indicates the current page and never takes focus.
- Show scroll position on Career, Milestones, Safety, Ride Types and multi-page ride records. Hide the scrollbar when the whole list fits.
- Keep Activity focused on its content. Align recent trip payments and reserve the chevron for the Ride history action.
- Support managed upgrades from dev.5.

## 0.4.0-dev.5

- Show a bright Ride Types scrollbar, focused card border and position counter. Stop Up on the first card. Highlight the active Activity section or footer tab in pink.
- Remove the navy backing from the header logo and wordmark. Keep the launcher and splash artwork.
- Switch pages with LB and RB. Open Settings with X or Driver updates with Y on main pages.
- Redesign Safety history with wanted, cooldown, vehicle incident and clear states. Show recovery steps, remaining active time and recent suspensions.
- Replace Milestones with membership progress, ride goals, booking performance and achievements. Keep the existing rewards and suspension rules.
- Support managed upgrades from dev.4.

## 0.4.0-dev.4

- Move between side-by-side Home shortcuts and header controls with Left and Right. Keep page switching in the footer.
- Remove the duplicate tier badge beside the driver on Career. Keep the membership card and Home badge.
- Support managed upgrades from dev.3.

## 0.4.0-dev.3

- Choose a driver and confirm with Continue. Back returns to the selected card.
- Move down to the footer to switch pages with Left and Right. In Activity the same keys cycle through Rides, Earnings and Insights.
- Show Driver updates beside the bell. Press Up from the first row to reach it.
- Simulate keyboard and D-pad navigation through the phone event reader and support managed upgrades from dev.2.

## 0.4.0-dev.2 · In development

- Restore the dedicated 128px launcher picture and retry failed phone registration twice. Upgrade directly from dev.1.

## 0.4.0-dev.1

- Use the supplied circular RydeME Partner launcher and HUD logo. Show the approved square logo, wordmark, sunset and driver portraits inside the phone.
- Open the Driver guide on first use. Compare five membership tiers in Career, check pickup protection and dispatch details, and browse Activity by rides, earnings or insights.
- Display today's trip time when recorded. Preserve an unknown duration for an older save until the next game day.
- Open Settings before choosing a driver or from Home. Choose how often the driver chooser appears. Keep Fuel & repair on Home.
- Browse seven ride types. Combine Economy and Comfort under RydeGo, keep old receipt amounts and label two-stop Shared bookings RydePool.
- Sign in before entering a vehicle. Eligible vehicles, safety restrictions and explicit acceptance still govern dispatch. Return to a live booking from Home.
- Verify the Python installer against the R3 ZIP in temporary fixtures. Native validation and public release remain pending.

## [0.3.4.11 R3](rydeme-partner/releases/v0.3.4.11-r3/)

R3 keeps the pickup improvements from R2 and packages the files needed to play. The HUD reuses text layouts, the map skips redundant marker updates, and the route planner does less work while waiting for a route.

## [0.3.4.11 R2 — Pickup Performance](rydeme-partner/releases/v0.3.4.11-r2/)

This experimental build reduces repeated HUD, route and donor lookups during pickups. It records pickup phase timings in `vise.log` and includes an optional Windows CPU collector. The ZIP is the unchanged [5685151 build](https://github.com/diskondire/RydeME-Partner/commit/5685151f143d5c9259a340a8f460ee4c2d9ca3df) under a release filename.

## 0.3.4.11 · [Baseline and known issues](rydeme-partner/releases/v0.3.4.11/)

- Group pickups now have updated spawning and recovery logic, including a single-rider fallback.
- The mod tracks paid riders after they exit and checks distance before cleanup.
- New collision timing diagnostics help investigate impact handling.

## 0.3.4.7 · [Windows release](rydeme-partner/releases/v0.3.4.7/)

- Improve group boarding and place the second rider beside the first when pavement searches fail.
- Include driver profiles, shared rides, simulated fares and passenger safety checks from the 0.3 builds.
- Brief spawning hitches remain possible. Keep the installer for verification and rollback.

## 0.3.4.7 — Group pickup baseline

- Try positions beside the first rider using the walking route and measured ground height. Reuse the original waiting point only after the rider moves clear.
- Reserve separate passenger seats and approach the correct door before entry. Keep one fare for the group.
- Log placement rejections and native creation times. Two live pickups seated both riders. Brief creation hitches remain.
- Provide a manual ZIP with the 69 verified runtime files, installation guide and credits. Keep managed Python installs for development.

## 0.3.4 · Development build

- Show the profile chooser on first open. Replace continuous Instant dispatch with a single Developer request and return offline when it ends.
- Honour Shared preferences in test mode, validate requested services, and shorten long place names only on the HUD.
- Count separate damage bursts at 3% or more. Apply service-specific fees, a two-strike limit (three for Saver) and revised comfort labels.
- Add pump-stop timing, fare deductions and cancellation. Hide the mod's repair navigation at fuel stations.
- Verify clean install, managed upgrade, failure recovery and rollback in isolated fixtures.

## 0.3.3 · Development build

- Added Main, Profile 2 and Developer under Career. Added offline switching, preset names, confirmation for reset and a delete option for Profile 2.
- Separated booking preferences, enabled services and trip histories. Normal profiles share suspension enforcement. Developer uses session-only test data and simulated fares.
- Added test controls for membership, rating, booking type, service, distance, demand, dispatch delay and timing logs.

## 0.3.2

- Moved booking preferences to the Partner programme. Added membership perks, staggered group spawns, proximity-based seat assignment and independent retries. Targeted VISE 0.9.1.

## 0.3.1

- Added two-rider groups at one pickup, service weights, Gold opt-out, revised pricing and individual spawn timings.

## 0.3.0

- Added shared rides with two pickups, one destination and one fare.

## 0.2.4

- Added rollover and destruction holds with a safety history.

## 0.2.3 · Release candidate

- Added membership, goals, achievements, request statistics and wanted-level suspensions.
- Added a fresh installer and reversible updates from 0.1.5.2, 0.2.0 and 0.2.1.
- Preserved the current layout and service names. No separate 0.2.2 build.

## 0.2.1 · Included fixes

- Removed rapid-slowing advisories. Protected impact details during overlapping driving events.
- Required model approval for XL and retained the last valid health sample across transient gaps.

## 0.2.0 · Development build

- Renamed the driver, phone app, modules, media and logs. Kept existing VISE save and preference keys for compatibility.
- Added a Vice Neon phone theme, a new app tile, selected-tab indicators and matching booking and ride cards. The cowgirl artwork comes from the project logo. The app renders the approved spelling separately.
- Grouped vehicle condition, service eligibility and nearby fuel and repair navigation on Drive. Home keeps the nearby shortcut.
- Added a Corporate humour setting for routine messages. Warnings, financial details and directions stay literal.
- Added a reversible updater for managed 0.1.5.2 installations. Moved the original reference tree to upstream.

## 0.1.5.2

Premium and Premium XL cancel after 18 health points lost since boarding. The two-impact rule is unchanged. Career shows Low, Standard and High Priority and Late Pickup Protection.

[Earlier updates](docs/history/) · [Original author changelog](upstream/CHANGELOG.md)
