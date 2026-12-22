# RydeME Partner v0.5.1

Windows · GTA VI 1.0.2.1 · Complete VISE 0.9.7 bundle with Luau and shared libraries

[Download the Windows ZIP](https://github.com/diskondire/RydeME-Partner/releases/download/v0.5.1/RydeME-Partner-0.5.1.zip) · [Release notes](https://github.com/diskondire/RydeME-Partner/releases/tag/v0.5.1)

## Known issues

Passenger spawning can cause a brief stutter. Separate VISE Menu performance warnings are still under investigation. One pickup after a cinematic jump ended in a graphics driver crash. Its trigger remains unknown.

## Installation

Close the game and launcher. Back up the entire `scripts` folder, including hidden receipts and `.data`, plus your story saves.

- **Manual install** — Extract `RydeME-Partner-0.5.1.zip` outside the game. Merge the included `scripts` folder into the game folder beside `vise-bundle.json`. Keep VISE libraries and other mods. Check that `scripts/rdyeme_partner.luau` and `scripts/rdyeme_drivers.luau` sit directly under `scripts`. Python is optional for a fresh install.
- **Existing installer users** — If you used a previous installer or have a hidden RydeME receipt, run `python RydeME-Partner-0.5.1.py` from the extracted ZIP instead of copying over managed files. Use Python 3.10 or newer. Check the target folder, choose **1** to upgrade and **2** to verify. Keep the installer.
- **Verify** — Start the game and look for `[RydeME Partner] v0.5.1 loaded` in `vise.log`. After a readable story load, check for `Driver snapshot saved`.
- **Rollback** — Close the game and launcher. For a managed upgrade use option **3**. For a manual installation remove only the files listed under `scripts/` in the ZIP and restore any replaced files from your backup. Keep current saves, `.data` and `RydeME.ini`.

The ZIP contains no player records, settings, receipts or saves. VISE creates `scripts/.data/rdyeme_drivers.json` locally with a snapshot of Lucia’s latest readable career totals and Jason’s totals if created. Developer test trips are excluded. A complete backup also needs your original saves and settings. Lucia’s progress still follows the story save. Jason’s progress, ride history and settings still use `scripts/.data/rdyeme_partner.json`. Keep both files and the story saves together. Never share your `.data` folder.

- New rides still appear on the booking card and in **Driver updates**. Only the driver can accept or decline. New offers no longer trigger a native phone banner.
- Passengers send short messages when they appear near pickup. Passenger and payment alerts can appear as native banners after the phone closes. Open **Home → Up → Driver updates** for the last three messages.
- Keep your personal waypoint while following the job route. RydeME checks door and seat availability and gives boarding passengers a chance to keep up during a slow roll. Stop for reliable boarding.

### Configuration and help

Open **Settings → Configuration** before going online. Use Left and Right to adjust numbers. Select toggles switches or increases a number. Select **Restore defaults** twice to confirm, or use Back to cancel. This resets shared settings only. Driver records and booking preferences stay intact. The Developer switch controls visibility of the test profile. Switch to Lucia or Jason before hiding it.

For external configuration, close GTA VI and the launcher. Run the matching optional installer from the ZIP and choose **4** to create or synchronize `scripts/RydeME.ini`. Change values under `[Settings]`, keep `[LastSync]` intact and run **4** again before launching. The installer exports phone changes and imports edits into VISE storage. It refuses out-of-range values and conflicting edits. In a conflict, restore the affected line to its LastSync value, sync to retrieve the phone value, then edit again. The game uses VISE storage between syncs. Keep custom notes outside this generated file.

**Daylight contrast** darkens the phone between 07:00 and 19:00 using the game clock. Switch it off to compare the original palette. Scene lighting and the HUD remain unchanged.

**Settings → Help Centre** opens seven topics. Use the D-pad or arrow keys, Select to expand a question and Back to return to the last topic. Walking and riding as a passenger allow browsing. Leaving the driver seat withdraws pending offers without a rating penalty. An online driver can resume dispatch by returning to an eligible vehicle. Accepted trips retain their existing rules.

## Driver profiles

After the first splash, choose a driver or open Settings. Select a driver card to focus **Continue**, then press Select again to start. Back from Continue returns to the chosen card. **Choose driver** defaults to once per session. **Every open** repeats the chooser when offline and idle. To switch, finish any offer or trip, go offline and end navigation. Open **Career → Driver profiles**. Choose Main Driver, Jason or Developer on the [driver cards](../docs/screenshots/0.4/career-drivers.png), then select **Continue** to switch. Back from Continue returns to your selection. Select Manage active profile for preset names, reset or secondary deletion. Confirmations start on Keep profile. Back cancels.

- Lucia retains existing per-save totals and its cross-save receipt history. No import is required. Jason stores its own totals in VISE storage across story saves. Both credit the active game account. Holds are shared between them.
- Booking preferences and enabled ride types are separate. General driving settings are shared across profiles. A script restart highlights Lucia and waits for your selection.
- Developer starts at Gold and 5.00. Selecting a level or rating seeds simulated totals. Completed test rides can then change those totals. Test receipts, booking preferences and holds last only for the session. Returning to a normal profile restores normal safety enforcement. Real game actions such as getting wanted still affect the world.
- In Developer tools, Select cycles a value. Return to Home and press **Generate request** once, then close the phone. The job ends after completion, cancellation, decline or expiry without a replacement. A failed route search can take up to 30 active seconds. Requested ride types and bookings depend on enabled ride types, rating, eligible seats and routes. Use RydeGo with two available seats for RydePool. Select Random for normal dispatch rules.
- Reset clears career progress, ride types and booking preferences. Lucia reset affects the current story save's totals. Reset or deletion hides that profile's receipts across saves by starting a new history. Old records still consume storage. Neither operation reverses game payments. Back up data before testing.

### Profile verification

1. Check Lucia totals against your previous session. Enter Developer and check TEST MODE.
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
- [ ] Decline, expire, cancel and finish separate Developer requests. Check there is no next offer until another tap.
- [ ] Disable RydePool at a simulated Bronze level. Check a forced RydePool request gives a reason.
- [ ] Compare a scratch, one split impact, two separate hits and a severe first hit. Confirm no extra payment.
- [ ] Stop at a pump briefly, then repeat past the allowance. Check comfort, receipt, timer and cancellation in separate jobs.
- [ ] Check repair navigation appears again after leaving the station.

## Driver guide

The introduction opens once after you choose a normal driver. Select continues to Home. Back asks whether to skip, with Keep reading selected. Open **Career → Help Centre** or **Settings → Help Centre** for the full list of topics. Ride Types shows three services per page. Move past the third card for the next set. The scrollbar tracks the page. From the Home availability card, press Up once for **Driver updates** or twice for **Settings**, then press Select. The circular logo identifies the launcher. Inside the app, the original v0.4 wordmark appears beside the square emblem.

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

Read the PAX count at the top of the offer and the pickup count at the bottom. A Group collects two riders together. A RydePool job collects two riders at different stops. Both have a single destination, one payment and one review. The RydePool distance includes both paid legs. Longer approaches qualify for a pickup allowance.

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
- At a Group pickup, keep the vehicle stopped near the riders. Each gets a separate seat. The second spawn is staggered by at least 1.5 seconds. Both receive their boarding task together when ready. If boarding stalls, the mod retries each stuck rider once after 12 stopped seconds with at least four seconds of little movement and continues with one confirmed rider after 25 stopped seconds. If neither boards, the failed attempt closes without pay or a cancellation review. RydePool rides use the existing sequential boarding retries and may continue with rider one if boarding fails while parked at the second pickup. A rider lost on the road cannot trigger this fallback.
- The tracker appears during pickup, boarding and exit. Check Activity > Ride history for booking type, passenger count, boarding duration, stop names and any recovery reason. The optional journey challenge covers the final leg of RydePool rides.
- Source settings in scripts/lib/rdyeme_config.luau include fares, groups.weights, groups.approach (175 m), groups.spawnGap, groups.stalled, groups.enterSpeed, groups.retry, groups.recover and groups.boardLimit (90 seconds). Set groups.enabled to false for Solo only. Rebuild the installer from source after changes. Editing managed files directly breaks verification.

### In-game verification

1. Use a separate test save. Confirm the version in vise.log. For frequent Group requests enable only RydePlus XL on an eligible vehicle, or RydeXL if available.
2. Accept a Group request. Confirm one pickup, two distinct pedestrians, separate seats, two exits and a single credit, review and receipt. Watch each spawn for a hitch.
3. Keep one passenger door obstructed and wait for retries. Check the driver retains the quoted fare if only one boards. Cancel another attempt while boarding and check both NPCs and all markers are released.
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
- A detected wanted level stops dispatch and interrupts open jobs without a payout. Lose the stars, wait 60 unpaused seconds and manually go online. New stars restart the hold. The longer hold wins when penalties overlap.
- With a rider aboard, a grounded inversion for at least 0.7 seconds triggers a two-minute suspension. A destroyed vehicle triggers three minutes. Both end the trip with one star and zero payment. Empty rollovers warn only. A second serious incident within 30 active minutes doubles the next hold, up to ten minutes. Wanted levels are separate.
- Open Home > View suspension or Career > Safety history. The last five holds and remaining unpaused seconds use shared VISE storage across saves. Abrupt termination can replay up to five seconds of a hold. When storage fails, new events may last only until reload. A fast roll that lands on the wheels may be missed.
- Test on a disposable save. Verify an empty rollover, a jump, a sustained occupied rollover, destruction and a second incident. Check one receipt, no money, pause and reload the timer, and confirm that going online again requires a manual selection.
- XL requires an approved model, five usable passenger positions, rear-door access and at least one free seat. Review the [vehicle list](scripts/lib/rdyeme_vehicle_db.luau). Other eligible cars keep their regular ride types.

Developers can tune [career, pickup, safety, surge and HUD settings](scripts/lib/rdyeme_config.luau) in a source checkout. Editing managed files in place breaks updater verification.

## Verification

From pro, use Node.js 22+ with **npm ci --ignore-scripts** and **npm test**. Run **python -I -S tools/verify_offline.py** to build and exercise a disposable fixture. The R3 and 0.3.4.7 fixtures use the repository ZIPs. For optional extra tests, place the private 0.3.4.8 and 0.3.4.10 Python installers in dist. Run `npm run preview:svg` for the 35 self-contained screens in `dist/svg`. From PowerShell on Windows, run `./tools/preview_phone.ps1` to render the actual glyph sprites in `dist/phone`. See the [asset build and test notes](../docs/v0.4-development.md#approved-menu) for the original artwork and controller checks.

See the [v0.4 verification record](../docs/v0.4-development.md) and [live test evidence](../docs/performance-vise-0.9.5.md#session-45).

## Changes from 0.2.3

- 0.3.4 adds profile selection, one-shot testing and passenger safety changes.
- 0.3.3 adds driver profiles and simulated rides.
- 0.3.2 adds membership booking preferences and individual retries.
- 0.3.1 adds one-stop Group rides, tier weights, an optional Gold exemption from Shared bookings, dynamic boarding and exit tracking and the reduced fare schedule. The regular fare applies when one confirmed rider continues after recovery. Economy presets remain on the backlog.
- 0.2.4 adds the active-time safety holds, rollover warning and incident history.
- 0.3.0 adds two pickups, a shared destination, a combined estimate and one receipt. The group module validates seats and monitors the first rider. The existing ride code still handles finding, clothing, walking, boarding and releasing each NPC.
- See the [0.4 specification](../docs/RydeME-v0.5.0-Master-Specification.md) for approved changes and deferred features.

## Credits

The phone uses the [approved version 5 artwork](../docs/ui-preview/v0.4/), the owner-supplied circular launcher mark and [vehicle artwork credited to Rockstar Games and Take-Two Interactive via Cfx.re](../docs/ui-preview/v0.4/dist/assets/vehicles/SOURCES.md). These category illustrations do not determine vehicle eligibility.

Original code by armaku, MIT. See LICENSE. The destination data comes from [Ober Driver by armaku](https://github.com/armaku-mods/OberDriver), with some positions from [gtadb.org](https://gtadb.org) and contributors under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The fork renames modules and adjusts references. The Inter and Noto Sans CJK licenses are in scripts/media. Phone drawing follows Sylvester404's VICEHUSTLING approach. VISE by letilav0.

Map data from [Open GTA 6 Map](https://github.com/fbritoferreira/gta6/tree/3524ee3cd83e498661b2cdd117847ae01b684bd8) by fbritoferreira and contributors. Converted 58 gas stations and 19 Pay 'n' Spray locations to world coordinates and estimated heights using nearby Ober Driver drop points. The adapted data in rdyeme_facilities.luau is licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
