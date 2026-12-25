# RydeME Partner v0.5.5-dev.14

This testing build includes the [unified Developer workspace](../docs/testing/0.5.5-dev14.md), contextual passenger selection, vehicle names and optional conversation. To enable conversation, go offline and open **Settings → Configuration → Passenger conversation**. It starts off. See [dev.10 optimization results](../docs/testing/0.5.5-dev10-optimization-report.md) and [earlier dev.1 integration checks](../docs/testing/0.5.5-dev1-evidence.md).

## Integrated v0.5.4 changes

The incoming booking HUD wraps long names across two lines. On crowded offers it counts intermediate pickups and drops. The phone still lists the complete route.

In Activity → Rides, select a receipt and choose **View ride performance**. Back returns to the same receipt. [Performance checks](../docs/testing/0.5.4-dev6-evidence.md) and [RydePool controls](../docs/testing/0.5.4-dev5-evidence.md). See the [stable release guide](releases/v0.5.4/).

The installation instructions below cover the stable v0.5.4 Windows release for GTA VI 1.0.2.1 and the full [VISE 0.9.8 runner](https://github.com/letilav0/VISE/releases/tag/v0.9.8). [Stable v0.5.2](releases/v0.5.2/) remains the rollback version for VISE 0.9.7.

The stable installer recognizes managed and manual 0.5.3-dev.1 installations. The [offline checks](../docs/testing/0.5.4-dev1-evidence.md) cover both upgrade paths.

## Known issues

Passenger spawning can cause a brief stutter. Separate VISE Menu performance warnings are still under investigation. One pickup after a cinematic jump ended in a graphics driver crash. Its trigger remains unknown.

## Installation

Close the game, launcher and settings watcher. Back up the entire scripts folder including hidden receipts, configuration and .data, plus the matching profiles and story saves. Check the release files against SHA256SUMS.txt. Install the complete VISE runner separately.

1. **Installer for upgrades or fresh installs.** Run `python RydeME-Partner-0.5.4.py`. Press **F**, select the root containing `vise-bundle.json` and `scripts`, then **1**. Reopen, select the same folder and press **2** to verify. **3** restores the previous recognized Partner files or removes a fresh copy. Keep the installer. It leaves VISE and its shared libraries in place.
2. **Manual ZIP for fresh installs.** Extract outside the game and merge the top-level `scripts` folder into the game root. Skip identical files and stop on conflicts. For manual rollback remove only added files and restore the backed-up scripts while retaining current data.

Check for `v0.5.4 loaded` in `vise.log`. To restore the exact stable environment, restore the matching 0.9.7 runner separately after rolling Partner back.

The ZIP contains no player records, personal settings, receipts or saves. VISE creates `scripts/.data/rdyeme_drivers.json` locally with a snapshot of Lucia’s latest readable career totals and Jason’s totals if created. Developer test trips are excluded. A complete backup also needs your original saves and settings. Lucia’s progress still follows the story save. Jason’s progress, ride history and settings still use `scripts/.data/rdyeme_partner.json`. Keep both files and the story saves together. Never share your `.data` folder.

- New rides still appear on the booking card and in **Driver updates**. Only the driver can accept or decline. New offers no longer trigger a native phone banner.
- Passengers send short messages when they appear near pickup. If you miss a passenger or payment banner after closing the phone, check the app. Open **Home → Up → Driver updates** for the last three messages.
- Keep your personal waypoint while following the job route. RydeME checks door and seat availability and gives boarding passengers a chance to keep up during a slow roll. Stop for reliable boarding.

### Configuration and help

Open **Settings → Configuration** before going online. Use Left and Right to adjust numbers. Select toggles switches or increases a number. Select **Restore defaults** twice to confirm, or use Back to cancel. This resets shared settings only. Driver records and booking preferences stay intact. The Developer switch controls visibility of the test profile. Switch to Lucia or Jason before hiding it.

Use the phone configuration menu for this release. INI synchronization is available through matching installer builds only.

**Daylight contrast** darkens the phone between 07:00 and 19:00 using the game clock. Switch it off to compare the original palette. Scene lighting and the HUD remain unchanged.

**Settings → Help Centre** opens seven topics. Use the D-pad or arrow keys, Select to expand a question and Back to return to the last topic. Walking and riding as a passenger allow browsing. Leaving the driver seat withdraws pending offers without a rating penalty. An online driver can resume dispatch by returning to an eligible vehicle. Accepted trips retain their existing rules.

## Driver profiles

After the first splash, choose a driver or open Settings. Select a driver card to focus **Continue**, then press Select again to start. Back from Continue returns to the chosen card. **Choose driver** defaults to once per session. **Every open** repeats the chooser when offline and idle. To switch, finish any offer or trip, go offline and end navigation. Open **Career → Driver profiles**. Choose Lucia, Jason or Developer on the [driver cards](../docs/screenshots/0.4/career-drivers.png), then select **Continue** to switch. Back from Continue returns to your selection. For Lucia or Jason, **Manage active profile** opens Help Centre, career reset and, for Jason, profile deletion. Names and portraits are fixed. Confirmations start on Keep profile. Back cancels.

- Lucia retains existing per-save totals and its cross-save receipt history. No import is required. Jason stores its own totals in VISE storage across story saves. Both credit the active game account. Holds are shared between them.
- Booking preferences and enabled ride types are separate. General driving settings are shared across profiles. A script restart highlights Lucia and waits for your selection.
- Developer starts at Gold and 5.00. Selecting a level or rating seeds simulated totals. Completed test rides can then change those totals. Test receipts, simulated totals and holds last only for the session. Saved test choices survive reloads. Returning to a normal profile restores normal safety enforcement. Real game actions such as getting wanted still affect the world.
- A [confirmed profile switch](../docs/testing/0.5.5-dev13.md) returns directly to that driver's Home. Selecting Developer opens **Home → Overview**. Choose **Start testing** and close the phone. To sign out between requests, choose **Stop testing** and confirm. Use **Open booking** for a request or active trip.
- Use Left and Right on Home to change workspace tabs. Use Up and Down to focus controls. The bumpers still navigate Home, Ride Types, Activity and Career. From the tab strip, move up to **Review** or down to the first control. Select opens choices and confirms a value. Back cancels a sheet or returns from Review.
- **Overview** shows dispatch, the current simulated membership, statistics and scenario. Select the summary to open Scenario. Session activity opens Activity, Diagnostics focuses Runtime and Fuel & repair opens service navigation. Back restores the shortcut. A simulated tier can differ from the saved override.
- **Scenario** includes quick presets, booking, ride type, distance, demand, purpose, direction and airport. Presets change only scenario filters. Open **Scenario → Booking** and choose **Group 2-3 drops**, **Group 2 drops** or **Group 3 drops**. Choose the first for either route length, or the exact count you want. Keep Group enabled and use a compatible car. Three drop-offs need three reachable passenger seats. Select **RydePool 2 drops** for two separate pickups and two separate destinations. With three reachable passenger seats, choose **Pool 3P / 1D**, **Pool 3P / 2D** or **Pool 3P / 3D** for three separate pickups with one, two or three destinations. Keep RydePool enabled. These choices switch off the fixed airport test. A failed route search retries without offering fewer stops. Actual boarding can still reduce a party.
- **Driver** sets simulated membership and rating. **Runtime** sets timing, diagnostics and Strict or Unrestricted passengers. Reset simulation asks for confirmation and starts on Cancel. While online, handling a booking or navigating to a service, you can review the setup but cannot edit it. You stay online between requests until you sign out or a safety or eligibility rule stops the shift. Use RydeGo with two available seats for RydePool. Select Random for normal dispatch rules.
- Reset clears career progress, ride types and booking preferences. Lucia reset affects the current story save's totals. Reset or deletion hides that profile's receipts across saves by starting a new history. Old records still consume storage. Neither operation reverses game payments. Back up data before testing.

### Profile verification

1. Check Lucia totals against your previous session. Enter Developer and check TEST MODE, Overview, Scenario, Driver and Runtime.
2. Open Career > Booking preferences. Turn RydePool off, check the Gold benefit, then turn it back on.
3. Complete a Developer ride. Check the estimated test earnings and confirm the game balance is unchanged.
4. Go offline. Switch to Lucia and verify the original totals and history. Create Jason, try cancelling a reset, then reload and verify Lucia is highlighted and Jason is retained.

## Passenger safety and pump stops

The vehicle health readings measure damage from any source. Samples in a burst less than 1.2 seconds apart count together. A drop of 3 percentage points in body or engine health counts as a strike. The final strike ends the ride with one star and zero pay. Severe damage, destruction and rollover rules still apply. At 75% comfort the passenger is Uneasy.

| Ride type | Strike limit | First strike fee | Pump allowance | Comfort points lost |
| --- | ---: | ---: | ---: | ---: |
| RydeLite | 3 | 5% | 120s | 5 |
| RydeBike, RydeGo, RydeXL | 2 | 10% | 90s | 10 |
| RydePlus, RydePlus XL | 2 | 20% | 45s | 20 |
| RydeBlack | 2 | 25% | 30s | 25 |

The strike fee is a minimum when damage penalties are enabled. The higher of this fee and the damage band applies once. Safety cancellation remains active if fees are disabled.

Only a stationary stop near a detected pump with a rider on the way to the next stop counts. After five seconds the timer includes those first five seconds. This is a proxy for refuelling and can count waiting at a pump. Confirmed stops share one allowance per ride. Comfort drops once. Exceeding the allowance deducts 10% of the quoted fare once. Another 30 stopped seconds cancels the ride. Ordinary pickup deadlines still apply. Keep close to the vehicle. The mod hides its repair navigation at fuel stations. Base-game station actions are unchanged.

- [ ] Try a long destination label and check the card, prompt and full phone text.
- [ ] Decline, expire, cancel and finish separate Developer requests. Check that each replacement needs a fresh response. See [owner testing](#owner-testing) for the current testing build.
- [ ] Disable RydePool at a simulated Bronze level. Check a forced RydePool request gives a reason.
- [ ] Compare a scratch, one split impact, two separate hits and a severe first hit. Confirm no extra payment.
- [ ] Stop at a pump briefly, then repeat past the allowance. Check comfort, receipt, timer and cancellation in separate jobs.
- [ ] Check repair navigation appears again after leaving the station.

## Driver guide

The introduction opens once after you choose a normal driver. Select continues to Home. Back asks whether to skip, with Keep reading selected. Open **Career → Help Centre** or **Settings → Help Centre** for the full list of topics. Ride Types shows three services per page. Move past the third card for the next set. The scrollbar tracks the page. From the Home availability card, press Up once for **Driver updates** or twice for **Settings**, then press Select. The circular logo identifies the launcher. Inside the app, the RydeME wordmark appears beside the square emblem.

Use Left and Right within a row to move between Fuel & repair and Ride activity, or between Driver updates and Settings. Use Up and Down for rows, Select to activate, and Back to return. The [footer](../docs/screenshots/0.4/footer.png) indicates the current page. Focus stops at the last control. A pink scrollbar appears on longer lists and multi-section pages. In Ride Types, Up stops at the first card.

On the four main tabs, use **LB** for **Previous page** and **RB** for **Next page**. The game draws both prompts alongside its phone controls. Switching tabs requires a controller. Pressing both bumpers together is reserved for VISE. Press **X** for Settings or **Y** for Driver updates. The X and Y keyboard keys work too. The shortcuts stay inactive in bookings, details, setup and other menus. A and B use the native phone Select and Back events.

Inside **Activity**, Left and Right cycle through Rides, Earnings and Insights. Use Up and Down to choose an Insights action. Select Ride history to browse individual receipts.

You can go online on foot. Offers start once you are driving an eligible vehicle with a free seat and a ride type enabled. The [offer card](../docs/screenshots/0.4/hud/pool.png) shows the estimated fare, surge, stops and ride duration. ETA uses the planned trip distance and current demand conditions, rounded up to minutes. Pickup and service time are separate. Accept on the HUD or phone within 30 seconds. Back returns from a booking to Home. Select **Open booking** to resume.

| Page | Features |
| --- | --- |
| Home | Shift, demand, suspension, fuel and repair, current booking |
| Ride Types | Vehicle health, usable seats, eligibility, rates and individual choices |
| Activity | Receipts and performance across saves |
| Career | Rating, dispatch, Late Pickup Protection and membership comparison, perks and booking preferences |
| Settings (from any main page or the opening driver chooser) | Impact details, comfort, driving rules, booking card, journey challenge and humour |

### Career details

- Open **Milestones** to see membership progress and ride goals. Down shows booking performance and achievements. Up returns to goals. Select opens Booking preferences from either view.
- Open **Safety history** from Career or choose **View suspension** on Home. The safety card shows whether dispatch is blocked, the next steps and any timer. A wanted-level cooldown starts when the wanted level clears. Down shows up to five incidents. Up returns to status. Back returns to the page you came from.

## Booking types and fares

- Booking cards show why the rider is travelling. Time of day, nearby destinations and checked routes shape requests.
- Hotel, Motel, Inn and Resort Transfers work both ways. Airport transfers take priority on trips between accommodation and the airport.
- RydeBike recognises a free rear seat on supported two-person motorcycles. Stop close to the rider. If mounting stalls within two metres for five seconds, the mod can try direct seating once.
- Revised fares include longer pickup allowances, Group and RydePool supplements and new daily, weekly and shift rewards. Rating affects the maximum trip distance.

After ten completed trips and a review, route limits depend on rating. Below 4.20 the limit is 3 km in dense areas or 5 km in sparse areas. At 4.20, 4.50 and 4.80 it rises to 7, 8 and 10 km. New drivers start with 7 km.

Check the rider count and stops on the offer. A Group collects two or three riders together and can have up to three destinations. RydePool collects two or three riders separately. They may share a destination or split across as many destinations as there are riders. On a three-pickup ride with two destinations, rider 1 leaves first and riders 2 and 3 share the last stop. At each drop, stop and wait for the assigned rider to exit before following the next GPS target. The last stop completes one payment and one review.

If fewer riders board, the original quote stays in place. Unneeded destinations at the end are removed. An interrupted trip has no partial payout. The paid route starts at pickup 1 and includes travel to pickup 2. The existing approach allowance is separate. Proposed long-distance bonuses are off in this build.

| Ride type | Solo | Group | RydePool |
| --- | ---: | ---: | ---: |
| RydeBike | 100% | 0% | 0% |
| RydeLite | 60% | 15% | 25% |
| RydeGo | 65% | 25% | 10% |
| RydeXL | 30% | 60% | 10% |
| RydePlus | 80% | 20% | 0% |
| RydePlus XL | 35% | 65% | 0% |
| RydeBlack | 90% | 10% | 0% |

- These are selection weights when two seats are accessible. Only seats 0 through 2 are used. With a single reachable seat the offer is Solo. Two-door cars and small cargo vans stay Solo. No passengers are displaced to create space.
- Choose **Career > Booking preferences**. Group requests can be disabled at any level. Silver (10 trips) halves the base RydePool weight. Gold (30 trips) unlocks the RydePool toggle and a trip length preference. Skipped RydePool weight goes to Group, or Solo when Group is disabled. The planner retries unavailable routes before showing an offer.
- Short or Long triples the corresponding distance card count when the next route deck is drawn. Route availability and pickup distance can change the final distance. Any restores the standard mix. Platinum (75 trips) and Diamond (150) draw twice from enabled ride types and use the higher multiplier. This does not guarantee higher earnings. Ratings still affect dispatch and ride type access.
- Default quotes start at $24 plus $14 per planned kilometre, scaled by service, demand up to 2x and your multiplier, with a $40 minimum. Add $6 per pickup kilometre beyond 500 m, capped at $18, and $6 for Group or $16 for RydePool. These extras do not surge. A nearby 3 km RydeGo Solo at 1x quotes $66.
- Airport, nightlife, shopping and leisure favour Group. Business and commuting favour Solo.
- Each pickup gets 60 seconds plus 90 seconds per km. After any eligible grace, the 10% late fee applies once at most. Another 30 seconds late cancels the job.
- Stop near the group. Spawns are at least 1.5 seconds apart. Each companion has a bounded placement search and each rider gets a separate seat. Allow up to 25 stopped seconds for boarding. If at least one rider is seated and every remaining rider still has no route after one automatic retry, the trip can continue from 12 stopped seconds. Confirmed riders keep the original fare. If nobody boards, the attempt closes without pay or a cancellation review. RydePool can retain confirmed riders after a failed final pickup. If the middle pickup fails on a three-pickup route, the job ends without payment. Missing riders on the road cannot trigger recovery.
- The tracker appears during pickup, boarding and exit. Check Activity > Ride history for booking type, passenger count, boarding duration, stop names and any recovery reason. The optional journey challenge starts after the last pickup. Browse Activity → Rides with Up and Down, then select a receipt. Activity → Earnings → Ride summary also offers Left and Right to switch between history and insights. Select either Career benefit and use Up and Down to inspect both.
- Source settings in scripts/rydeme/lib/core/config.luau include fares, longDistance (disabled pending approval), dropoffs, groups.weights, groups.approach (175 m), groups.spawnGap, groups.stalled, groups.enterSpeed, groups.retry, groups.recover and groups.boardLimit (90 seconds). Set groups.enabled to false for Solo only. Rebuild the installer from source after changes. Editing managed files directly breaks verification.

### In-game verification

1. Use a separate test save. Confirm the version in vise.log. For frequent Group requests enable only RydePlus XL on an eligible vehicle, or RydeXL if available.
2. Accept a Group request. Confirm one pickup, two or three distinct pedestrians, separate seats, matching exits and a single credit, review and receipt. Watch each spawn for a hitch.
3. Keep one passenger door obstructed and wait for retries. Check the driver retains the quoted fare if only one boards. Cancel another attempt while boarding and check all NPCs and all markers are released.
4. Enable RydeLite or RydeGo. Accept a RydePool job and confirm pickup 2 follows pickup 1. Drive to the drop-off and verify a single payment. Test Solo with a bike or a vehicle with one free seat.
5. On a Gold save switch RydePool bookings off, reload and confirm the preference. Check a lower rating does not remove the switch. Before Gold the row should show Gold required.
6. Verify damage or a wanted level never triggers a recovery payout. Test safety holds as described below.

## Career rules

Membership uses completed rides on the current save, including earlier versions. Standard Priority requires at least three reviews and a 4.20 rating. The membership discount reduces its three-second extra wait. High Priority starts at 4.80 and has no extra wait. Low Priority keeps seven extra seconds. Late Pickup Protection still requires 4.50.

| Level | Completed trips | Seconds off Standard wait |
| --- | ---: | ---: |
| Bronze | 0 | 0 |
| Silver | 10 | 1 |
| Gold | 30 | 2 |
| Platinum | 75 | 3 |
| Diamond | 150 | 3 |

- Earn $100 on the fifth completed trip of an in-game day and $500 on the twentieth of a Monday–Sunday game week. Shift streaks also pay $50 at five and $150 at ten. Rewards can coincide on one ride. Each reward is included in the same payment as the fare. The initial weekly counter imports only the saved day's rides. No retroactive payments.
- Request statistics begin with 0.2.3. Acceptance uses accepted, declined and expired offers. The cancellation rate counts driver cancellations, including safety and late-pickup terminations charged to the driver, divided by accepted jobs.
- Achievements track the first fare, five consecutive jobs and 100 km. They carry no extra payment.
- Clear your wanted level before going online. A wanted level during a normal shift stops dispatch and interrupts open jobs without a payout. Lose the stars, wait for the cooldown (60 unpaused seconds by default) and manually go online. Signing out or switching drivers preserves an existing penalty. Stars acquired while signed out cannot start or extend a suspension. The longer hold wins when penalties overlap.
- With a rider aboard, a grounded inversion for at least 0.7 seconds triggers a two-minute suspension. A destroyed vehicle triggers three minutes. Both end the trip with one star and zero payment. Empty rollovers warn only. A second serious incident within 30 active minutes doubles the next hold, up to ten minutes. Wanted levels are separate.
- Open Home > View suspension or Career > Safety history. The last five holds and remaining unpaused seconds use shared VISE storage across saves. Abrupt termination can replay up to five seconds of a hold. When storage fails, new events may last only until reload. A fast roll that lands on the wheels may be missed.
- Test on a disposable save. Verify an empty rollover, a jump, a sustained occupied rollover, destruction and a second incident. Check one receipt, no money, pause and reload the timer, and confirm that going online again requires a manual selection.
- XL requires an approved model, five usable passenger positions, rear-door access and at least one free seat. Review the [vehicle list](scripts/rydeme/lib/vehicles/vehicle_db.luau). Other eligible cars keep their regular ride types.

Developers can tune [career, pickup, safety, surge and HUD settings](scripts/rydeme/lib/core/config.luau) in a source checkout. Editing managed files in place breaks updater verification.

## Verification

See [candidate evidence](../docs/testing/0.5.4-dev1-evidence.md), the [v0.5.2 verification record](releases/v0.5.2/) and [accepted dev.9 gameplay test](../docs/testing/0.5.2-dev9-evidence.md).

For source checks, run `npm ci --ignore-scripts` and `npm test` from `rydeme-partner` with Node.js 22 or newer. To test the installer in temporary game folders, run `python tools/build.py` followed by `python tools/test_dev051.py`. These checks cannot confirm in-game performance.

## Project history

See the [changelog](../CHANGELOG.md) for earlier releases and the [master specification](../docs/ai/master-specification.md) for current work.

## Owner testing

**0.5.4 · Windows · GTA VI 1.0.2.1 · VISE 0.9.8**. Stable v0.5.4 has 65 Partner modules under `scripts/rydeme/lib/`. The dev.14 source has 67. For routine development deployment, follow the [local testing handoff](../docs/ai/local-codex-handoff.md#direct-development-deployment). The installer and ZIP procedures below apply to release builds. VISE requires those modules under `scripts/lib/rydeme/`. Artwork stays in `scripts/rydeme/media/` and the font licenses in `scripts/licenses/`. A manual overlay cannot restore the previous receipt.

**Developer shifts** continue between bookings. Select Developer, set your test options and choose **Home > Go online** in an eligible vehicle. Completing, declining, missing or cancelling a ride keeps you online for the next eligible request. Each booking still needs your acceptance. Temporary route failures retry automatically. Even with Instant timing, a decline leaves at least three seconds to choose **Go offline** on Home. Test earnings remain simulated.

### Booking preferences

Open **Career → Booking preferences**. Select a switch to change it. All drivers can choose Group bookings. Gold and higher can toggle RydePool and choose **Any**, **Short** or **Long** using Left, Right or Select. Trip length influences the next offer without guaranteeing a distance. Developer retains its test override.

Select a Gold lock to see the requirements. **Membership benefits** lists every tier. Press Up from Group to reach the information button, then Left for the back arrow. Select **Done** or press Back to return from a dialog.

| Bronze · basic controls | Gold · short trips selected |
| --- | --- |
| <img src="../docs/ui-preview/booking-preferences/basic.png" width="235" alt="Bronze driver with Group enabled and two Gold locks"> | <img src="../docs/ui-preview/booking-preferences/gold.png" width="235" alt="Gold driver with both booking switches enabled and Short selected"> |

Offline previews use the phone sprite stream. In-game appearance still needs a check.

### Module layout

The installer maps [source modules](scripts/rydeme/lib/) to `scripts/lib/rydeme/`. VISE loads imports such as `require("rydeme/core/config")` from there. Only VISE shared files belong directly in `scripts/lib/` in a Partner-only installation. Keep the Partner and driver entry scripts at the scripts root. The optional sync companion also runs there.

Use the managed installer to upgrade from stable 0.5.2, dev.8 or dev.9. For dev.7 or earlier, use the same installer. It checks the previous installation, retires 55 flat modules and records their original paths for rollback. A ZIP overlay leaves old files behind. If the installer reports unmanaged modules, keep a backup and repair the previous installation before retrying.

### Install and recover

The following steps describe managed release-package installation and recovery, not the default direct development workflow.

1. Stop the settings watcher, close the game and launcher, then back up the full scripts directory including hidden receipts, `.data`, INI, companion and shared libraries. Back up VISE profiles and matching launcher story data separately. Verify the copy before continuing.
2. From this directory run `python tools/package051.py` if building locally. Open `dist/RydeME-Partner-0.5.4.py`. Use **F** to select the game root if needed. Run **2** to verify the previous install, **1** to install, then **2** again. Reopen the installer for each choice. Stop on conflicts or edited scripts. The installer requires existing VISE helpers and leaves the shared libraries alone.
3. Use **4** to create or synchronize settings. Start the matching companion below if needed. Start the game normally and check for `v0.5.4 loaded` in `vise.log`. Only one Partner entry and one snapshot listener should load. The phone splash, driver chooser, Settings and System Information use the version in [the runtime config](scripts/rydeme/lib/core/config.luau), installed at `scripts/lib/rydeme/core/config.luau`.
4. For rollback, stop the watcher and close the game and launcher. Preserve the latest state first. Use **3** on the v0.5.4 installer to restore the previous scripts and receipt. Verify with **2** on the matching previous installer. For an earlier rollback, repeat with the installer matching each restored version. A clean install rolls back to no Partner scripts.
5. Rollback retains current data. For older INI tools restore the backed-up legacy INI and matching companion files after saving newer edits. If rolling back to a build that expects sync metadata in `scripts/.data/`, check that `rydeme-ini.baseline` is there. Option **3** returns a migrated baseline automatically. For a baseline first created on dev.7, move it there with the game and watcher closed after checking for duplicates. The old listener can regenerate its own snapshot. Never restore an old career or save over new progress. For corruption, stop and compare the complete matching story and storage backups before recovery. Never replay a payment.

### Driver data

`scripts/.data/rdyeme_drivers.json` is a read-only view for players. The next confirmed snapshot replaces the old string fields under `drivers` with version 2 objects. An unknown version is preserved. Keep the original if the store is unreadable. The snapshot is never imported. Lucia (ID 1) follows the loaded story. Jason (ID 2, optional) uses the Partner store. Developer is excluded.

Each object contains `id`, `name`, `revision`, `source`, ride and offer counts, `bestStreakRides`, `distanceMeters`, `earningsDollars`, `rating` (stars, reviews and display), `career` (membership, next goal and daily/weekly counters), `lastDay` and optional `dropOffsByAreaHash`. Date codes use the game's zero-based month. Missing driving seconds indicate an unknown duration. No independent editable membership or rating is used.

For indented JSON including tips and deductions, run `python tools/driver_report.py "C:\Example\Game\scripts\.data"` with the game closed. The report reads both stores without writing them. `storedReceipts` sums completed receipts for the current driver revision only. Receipt history can span story saves. These are partial totals and must never be added to earnings. Keep the output private.

### Settings and passenger messages

The phone saves shared settings. Installer option **4** merges changes per setting against the last sync. One edit wins, equal edits agree and conflicting edits stop. Resolve a conflict by setting the INI to the current phone value, synchronizing, then editing again. Missing keys retain phone values. The first sync reads old `[Settings]` or grouped INIs with `[LastSync]` and moves the baseline to `scripts/rydeme/config/rydeme-ini.baseline`. Keep this file with `scripts/rydeme/config/RydeME.ini`. If missing, preserve edits and restore the matching pair. To start again from phone values, set the INI aside and run **4**. To restore defaults, use the phone reset and synchronize with an unedited INI. Per-driver booking preferences stay separate.

The managed upgrade moves the old `scripts/.data/rydeme-ini.baseline` beside the INI, even if the old INI comment still lists its previous location. Leave the baseline unedited. VISE reads `rdyeme_partner.json`, `rdyeme_drivers.json` and `rdyeme_sync.json` under `scripts/.data/`. Keep those files in place.

Edit `scripts/rydeme/config/RydeME.ini` and `scripts/rydeme/config/messages.json`. Installer option **1** moves existing files from `scripts/config/`, `scripts/RydeME/` or `scripts/` when the game, launcher and watcher are closed. Only the byte-identical dev.3 message example expands automatically. Preserve custom JSON and add any desired keys from the template. The installer and companion check each name separately. If several copies exist, back them up, reconcile the edits into one file, then retry. Leave the generated companion and `.data` files in place.

For older versions, option **3** moves migrated files back to the recorded locations with later edits preserved. An unchanged expanded example returns to its original four arrays. Before starting dev.3 or earlier, back up any new message keys, keep just the four supported categories in the old JSON and refresh with the matching companion. Restore the original INI and baseline together if the previous version needs the older format. Manual ZIP users should back up first and move the editable files themselves. Avoid overlaying a managed or older installation, as an overlay leaves retired modules behind.

VISE reads the watcher cache. Copy [messages.json](scripts/rydeme/config/messages.json) only if no custom file exists. The 23 arrays cover all Partner phone banners and Driver updates including passenger names and texts, second pickup, waiting, safety holds, cooldowns and ride payment variants. Booking offers remain in-app. HUD-only notices, other apps and game system notifications are separate.

Edit UTF-8 JSON using 1-12 distinct printable ASCII variants per key. Allow 32 characters for titles and 96 for bodies. Keep the supplied event placeholder once in every variant. Amounts include currency. Optional `{driver}` takes up to nine characters. Omit keys for built-in text or save `{}` to reset. Automatic payment totals and the Test prefix remain. Example for `second_pickup` is `["Next stop for {driver} is {pickup}"]`.

Run `python tools/sync.py "C:\Example\Game\scripts" --watch` once from this checkout. Omit `--watch` for a single refresh. The tool checks every five seconds, waits half a second for a stable edit, then updates only its own cache and reloadable entry. Invalid or deleted files retain the last valid input for that watcher session. A fresh watcher uses defaults for unavailable inputs. **System Information → Reload configuration** requests the cache. The watcher must read edits first. Overrides apply when idle and affect future events. For permanent settings, stop the watcher and use **4** with the game closed. Keep one watcher running at most.

### Owner checklist

- [ ] On both profiles, go online, back out to the grid and close the phone. Wait for consecutive HUD offers without reopening. Check decline, expiry, cancellation, completion, eligible re-entry and manual sign-in after safety clearance. During a competing native prompt, release held buttons and check that the next fresh press acts once.
- [ ] Check the Partner logo in passenger and payment banners for clipping and transparency. Check plain titles, a title-only decline, Developer **No payout** and actual normal-profile payment amounts.

- [ ] Repeat the Downtown pickup with a parked car near the pavement. Check three distinct riders or safe reduction if all spots are blocked.
- [ ] Test Group and RydePool with shared and separate drops. Check each turn, exit, final receipt, cancellation and no Developer cash.
- [ ] Compare Ride Types at noon and night on foot and in a vehicle, with Daylight contrast on and off. Check Home and Activity.
- [ ] On v0.5.4, check the startup log for missing imports, confirm one phone registration, then open each tab and test a request. Verify dispatch, navigation, boarding, settlement and cleanup before and after a restart.
- [ ] In Career, check the membership shown, both switches, Gold locks, the three trip length choices and both dialogs. Reopen the page to verify saved preferences. Check that an existing offer keeps its original terms.
- [ ] Open the app once. Check the version, chooser, totals, safety holds and System Information. Decline an offer, then explicitly accept one. Offers stay off native banners.
- [ ] Complete and decline successive Developer rides without signing in again. Check that Go offline stops new offers and the game balance stays unchanged.
- [ ] In Developer, try Solo, simultaneous Group, both RydePool pickups, a blocked seat, a reduced group and a motorcycle. Check timed pickup guidance, waiting, walking, voice, boarding retries, exits, cancellation and cleanup. Try airport and hotel routes.
- [ ] At the two Pool stops check for one passenger at a time and no repeated arrival panel. Check delayed boarding and late warnings. Compare custom messages with Driver updates with the phone open and closed.
- [ ] Confirm zero Developer cash. On a backed-up test story, complete one normal ride. Compare the bank change, receipt and earnings once, then save and reload. Check both profiles and switch story saves. Stop on any ambiguous credit.
- [ ] Repeat idle reloads only when offline, outside saves, settlement and cleanup. Check one app, no doubled input or timers, no stale passengers or GPS, and unchanged counters. Compare matched first and repeat spawns and frame hitches. Record the build and route with each observation.

See [current verification evidence](../docs/ai/master-specification.md#current-verification) for completed tests and limits.

## Credits

The phone uses the [approved version 5 artwork](../docs/ui-preview/v0.4/), the owner-supplied circular launcher mark and [vehicle artwork credited to Rockstar Games and Take-Two Interactive via Cfx.re](../docs/ui-preview/v0.4/dist/assets/vehicles/SOURCES.md). These category illustrations do not determine vehicle eligibility.

Original code by armaku, MIT. See LICENSE. The destination data comes from [Ober Driver by armaku](https://github.com/armaku-mods/OberDriver), with some positions from [gtadb.org](https://gtadb.org) and contributors under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The fork renames modules and adjusts references. The Inter and Noto Sans CJK licenses are in scripts/licenses. Phone drawing follows Sylvester404's VICEHUSTLING approach. VISE by letilav0.

Map data from [Open GTA 6 Map](https://github.com/fbritoferreira/gta6/tree/3524ee3cd83e498661b2cdd117847ae01b684bd8) by fbritoferreira and contributors. Converted 58 gas stations and 19 Pay 'n' Spray locations to world coordinates and estimated heights using nearby Ober Driver drop points. The adapted data in rdyeme_facilities.luau is licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
