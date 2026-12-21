# RdyeMe Partner 0.3.4.7

Windows with GTA VI 1.0.2.1 and VISE 0.9.1. The target launcher is VODKA 0.7.7.

> [!WARNING]
> **2 PAX spawning** — Two-passenger pickups can have spawning issues. The issue is under review and a hotfix is underway. This ZIP does not include the hotfix.

## Installation

1. Finish your ride and close the game and launcher. Back up scripts including
   hidden files. Keep a copy of any custom configuration.
2. Extract this ZIP to a temporary folder. Copy ONLY the scripts folder into
   the game root beside vise.ini and merge folders. Do not replace the whole
   scripts directory. Disable any original OberDriver entry first.
3. Check scripts/rdyeme_partner.luau exists, without a nested scripts/scripts.
   Launch the game. Look for [RdyeMe] v0.3.4.7 loaded in vise.log.

Already on the Python-installed v0.3.4.7? No installation is needed.
Older Python installs: move the old scripts/.rdyeme-<version>.json receipt
to your backup before merging. Keep it for rollback. This ZIP does not
migrate legacy Ober Pro installations or preserve edits to packaged files.
Replace only matching mod files. Keep scripts/.data and other mods intact.
After switching to ZIP, use manual upgrades and rollback.

To remove, close the game and remove only the files inside this archive's
scripts folder from the corresponding locations. For rollback restore those
files and any matching receipt from the same backup. Keep driver data.
Never remove the whole scripts, lib or media directory.

Credits

Original code by armaku, MIT. See LICENSE. The destination data comes from [Ober Driver by armaku](https://github.com/armaku-mods/OberDriver), with some positions from [gtadb.org](https://gtadb.org) and contributors under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The fork renames modules and adjusts references. The Inter and Noto Sans CJK licenses are in scripts/media. Phone drawing follows Sylvester404's VICEHUSTLING approach. VISE by letilav0.

Map data from [Open GTA 6 Map](https://github.com/fbritoferreira/gta6/tree/3524ee3cd83e498661b2cdd117847ae01b684bd8) by fbritoferreira and contributors. Converted 58 gas stations and 19 Pay 'n' Spray locations to world coordinates and estimated heights using nearby Ober Driver drop points. The adapted data in rdyeme_facilities.luau is licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

MIT License

Copyright (c) 2026 armaku

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

## Driver profiles

Pick a driver on the first app launch after each script load. To switch, finish any open offer or trip and end service navigation. Open **Career → Driver profiles**. Select Main, Profile 2 or Developer. Select Manage active profile for preset names, reset or secondary deletion. Confirmations start on Keep profile. Back cancels.

- Main retains existing per-save totals and its cross-save receipt history. No import is required. Profile 2 stores its own totals in VISE storage across story saves. Both credit the active game account. Holds are shared between them.
- Booking preferences and enabled services are separate. General driving settings are shared by the normal profiles. A script restart highlights Main and waits for your selection.
- Developer starts at Gold and 5.00. Selecting a level or rating seeds simulated totals. Completed test rides can then change those totals. Test receipts, settings and holds last only for the session. Returning to a normal profile restores normal safety enforcement. Real game actions such as getting wanted still affect the world.
- In Developer tools, Select cycles a value. Return to Home and press **Generate request** once, then close the phone. The job ends after completion, cancellation, decline or expiry without a replacement. A failed route search can take up to 30 active seconds. Requested service and group types depend on enabled services, rating, eligible seats and routes. Use Economy with two available seats for Shared. Select Random for normal dispatch rules.
- Reset clears career progress, services and booking preferences. Main reset affects the current story save's totals. Reset or deletion hides that profile's receipts across saves by starting a new history. Old records still consume storage. Neither operation reverses game payments. Back up data before testing.

### Profile verification

1. Check Main totals against your previous session. Enter Developer and check TEST MODE.
2. Open Career > Partner programme > Booking preferences. Turn Shared off, check the Gold benefit, then turn it back on.
3. Complete a Developer ride. Check the estimated test earnings and confirm the game balance is unchanged.
4. Go offline. Switch to Main and verify the original totals and history. Create Profile 2, try cancelling a reset, then reload and verify Main is highlighted and Profile 2 is retained.

## Passenger safety and pump stops

The vehicle health readings measure damage from any source. Samples in a burst less than 1.2 seconds apart count together. A drop of 3 percentage points in body or engine health counts as a strike. The final strike ends the ride with one star and zero pay. Severe damage, destruction and rollover rules still apply. At 75% comfort the passenger is Uneasy.

| Service | Strike limit | First strike fee | Pump allowance | Comfort points lost |
| --- | ---: | ---: | ---: | ---: |
| Saver | 3 | 5% | 120s | 5 |
| Moto, Economy, Economy XL | 2 | 10% | 90s | 10 |
| Comfort | 2 | 15% | 60s | 15 |
| Premium, Premium XL | 2 | 20% | 45s | 20 |
| Executive | 2 | 25% | 30s | 25 |

The strike fee is a minimum when damage penalties are enabled. The higher of this fee and the damage band applies once. Safety cancellation remains active if fees are disabled.

Only a stationary stop near a detected pump with a rider on the way to the next stop counts. After five seconds the timer includes those first five seconds. This is a proxy for refuelling and can count waiting at a pump. Confirmed stops share one allowance per ride. Comfort drops once. Exceeding the allowance deducts 10% of the quoted fare once. Another 30 stopped seconds cancels the ride. Ordinary pickup deadlines still apply. Keep close to the vehicle. The mod hides its repair navigation at fuel stations. Base-game station actions are unchanged.

- [ ] Try a long destination label and check the card, prompt and full phone text.
- [ ] Decline, expire, cancel and finish separate Developer requests. Check there is no next offer until another tap.
- [ ] Disable Shared at a simulated Bronze level. Check a forced Shared request gives a reason.
- [ ] Compare a scratch, one split impact, two separate hits and a severe first hit. Confirm no extra payment.
- [ ] Stop at a pump briefly, then repeat past the allowance. Check comfort, receipt, timer and cancellation in separate jobs.
- [ ] Check repair navigation appears again after leaving the station.

## Driver guide

Use Left and Right for pages, Up and Down for rows, Select to activate, and Back to return. Offers expire after 30 seconds without an automatic acceptance.

| Page | Features |
| --- | --- |
| Home | Shift, demand, suspension, fuel and repair, current booking |
| Drive | Health, services, eligibility and navigation |
| Activity | Receipts and performance across saves |
| Career | Rating, dispatch, Late Pickup Protection and Partner programme with booking preferences |
| Settings | Impact details, comfort, driving rules, booking card, journey challenge and humour |

## Booking types and fares

Read the PAX count at the top of the offer and the pickup count at the bottom. A Group collects two riders together. A Shared job collects two riders at different stops. Both have a single destination, one payment and one review. The Shared distance includes both paid legs. Drive to the first pickup is unpaid.

| Service | Solo | Group | Shared |
| --- | ---: | ---: | ---: |
| Moto | 100% | 0% | 0% |
| Saver | 25% | 20% | 55% |
| Economy | 45% | 30% | 25% |
| Economy XL | 10% | 70% | 20% |
| Comfort | 65% | 35% | 0% |
| Premium | 70% | 30% | 0% |
| Premium XL | 10% | 90% | 0% |
| Executive | 85% | 15% | 0% |

- These are selection weights when two seats are accessible. Only seats 0 through 2 are used. With a single reachable seat the offer is Solo. Two-door cars and small cargo vans stay Solo. No passengers are displaced to create space.
- Choose **Career > Partner programme > Booking preferences**. Group requests can be disabled at any level. Silver (10 trips) halves the base Shared weight. Gold (30 trips) unlocks the Shared toggle and a trip length preference. Skipped Shared weight goes to Group, or Solo when Group is disabled. If a second pickup route fails, Economy XL tries Group when enabled and otherwise falls back to Solo.
- Short or Long triples the corresponding distance card count when the next route deck is drawn. Route availability and pickup distance can change the final distance. Any restores the standard mix. Platinum (75 trips) and Diamond (150) draw twice from enabled services and use the higher multiplier. This does not guarantee higher earnings. Ratings still affect dispatch and service access.
- The fare is ($5 + $8 per km) times the service and demand multipliers, rounded once with a minimum of $8 before tips, bonuses and penalties. For example, a 3 km Economy trip at 1x quotes $29. The original quote stays locked if a rider fails to board. There is no additional passenger fee.
- Each pickup gets 60 seconds plus 90 seconds per km. After any eligible grace, the 10% late fee applies once at most. Another 30 seconds late cancels the job.
- At a Group pickup, keep the vehicle stopped near the riders. Each gets a separate seat. The second spawn is staggered by at least 1.5 seconds. Both receive their boarding task together when ready. If boarding stalls, the mod retries each stuck rider once after 12 stopped seconds with at least four seconds of little movement and continues with one confirmed rider after 25 stopped seconds. If neither boards, the failed attempt closes without pay or a cancellation review. Shared rides use the existing sequential boarding retries and may continue with rider one if boarding fails while parked at the second pickup. A rider lost on the road cannot trigger this fallback.
- The tracker appears during pickup, boarding and exit. Check Activity > Ride history for booking type, passenger count, boarding duration, stop names and any recovery reason. The optional journey challenge covers the final leg of Shared rides.
- Source settings in scripts/lib/rdyeme_config.luau include fares, groups.weights, groups.approach (175 m), groups.spawnGap, groups.stalled, groups.enterSpeed, groups.retry, groups.recover and groups.boardLimit (90 seconds). Set groups.enabled to false for Solo only. Rebuild the installer from source after changes. Editing managed files directly breaks verification.

### In-game verification

1. Use a separate test save. Confirm the version in vise.log. For frequent Group requests enable only Premium XL on an eligible vehicle, or Economy XL if available.
2. Accept a Group request. Confirm one pickup, two distinct pedestrians, separate seats, two exits and a single credit, review and receipt. Watch each spawn for a hitch.
3. Keep one passenger door obstructed and wait for retries. Check the driver retains the quoted fare if only one boards. Cancel another attempt while boarding and check both NPCs and all markers are released.
4. Enable Saver or Economy. Accept a Shared job and confirm pickup 2 follows pickup 1. Drive to the drop-off and verify a single payment. Test Solo with a bike or a vehicle with one free seat.
5. On a Gold save switch Shared bookings off, reload and confirm the preference. Check a lower rating does not remove the switch. Before Gold the row should show Gold required.
6. Verify damage or a wanted level never triggers a recovery payout. Test safety holds as described below. Check log entries tagged [RdyeMe] for native and preparation timing on each spawn.

## Career rules

Membership uses completed rides on the current save, including earlier versions. Standard Priority requires at least three reviews and a 4.20 rating. The membership discount reduces its three-second extra wait. High Priority starts at 4.80 and has no extra wait. Low Priority keeps seven extra seconds. Late Pickup Protection still requires 4.50.

| Level | Completed trips | Seconds off Standard wait |
| --- | ---: | ---: |
| Bronze | 0 | 0 |
| Silver | 10 | 1 |
| Gold | 30 | 2 |
| Platinum | 75 | 3 |
| Diamond | 150 | 3 |

- Earn $25 on the fifth completed trip of an in-game day and $100 on the twentieth of a Mondayâ€“Sunday game week. Both can be earned on one ride. Each reward is included in the same payment as the fare. The initial weekly counter imports only the saved day's rides. No retroactive payments.
- Request statistics begin with 0.2.3. Acceptance uses accepted, declined and expired offers. The cancellation rate counts driver cancellations, including safety and late-pickup terminations charged to the driver, divided by accepted jobs.
- Achievements track the first fare, five consecutive jobs and 100 km. They carry no extra payment.
- A detected wanted level stops dispatch and interrupts open jobs without a payout. Lose the stars, wait 60 unpaused seconds and manually go online. New stars restart the hold. The longer hold wins when penalties overlap.
- With a rider aboard, a grounded inversion for at least 0.7 seconds triggers a two-minute suspension. A destroyed vehicle triggers three minutes. Both end the trip with one star and zero payment. Empty rollovers warn only. A second serious incident within 30 active minutes doubles the next hold, up to ten minutes. Wanted levels are separate.
- Open Home > View suspension or Career > Safety history. The last five holds and remaining unpaused seconds use shared VISE storage across saves. Abrupt termination can replay up to five seconds of a hold. When storage fails, new events may last only until reload. A fast roll that lands on the wheels may be missed.
- Test on a disposable save. Verify an empty rollover, a jump, a sustained occupied rollover, destruction and a second incident. Check one receipt, no money, pause and reload the timer, and confirm that going online again requires a manual selection.
- XL requires an approved model, five usable passenger positions, rear-door access and at least one free seat. Review the [vehicle list](scripts/lib/rdyeme_vehicle_db.luau). Other eligible cars keep their regular services.

Developers can tune [career, pickup, safety, surge and HUD settings](scripts/lib/rdyeme_config.luau) in a source checkout. Editing managed files in place breaks updater verification.

## Verification

From pro, use Node.js 22+ with **npm ci --ignore-scripts** and **npm test**. Run **python -I -S tools/verify_offline.py** to build and exercise a disposable fixture. Place the 0.3.4.6 installer under dist for upgrade tests.

- 59 Luau files compiled. All 15 simulated suites passed, including payment reentry, service classification, collision feedback, wanted interruptions, date changes and stacked goals.
- The Windows fixture passed fresh install, duplicate and conflict refusal, version checks, uninstall, 0.3.4.6 upgrade, edited-file refusal, six injected write failures and byte-for-byte rollback. A temporary ZIP dry run verified the 69 runtime files and excluded private data. The public ZIP contains the runtime scripts and manual installation instructions.
- Two group bookings passed live boarding checks in 0.3.4.7. Frame rate, HDR and crash stability still need wider testing. The 0.3.0 log measured 60.4 and 55.9 ms inside VISE::_CREATE_PED. The host and game portions cannot be separated from these timings. Group creation is staggered and pending spawn scans after the first check are limited to 10 Hz. Each creation can still cause a hitch. Mocks cannot validate live pathfinding, NPC behaviour, sprite layout or FPS. The cause of the earlier traffic crash is unconfirmed.
- VISE storage defaults to 64 KiB per script. Full storage may leave new receipts in memory only.

## Changes from 0.2.3

- 0.3.4 adds profile selection, one-shot testing and passenger safety changes.
- 0.3.3 adds driver profiles and simulated rides.
- 0.3.2 adds membership booking preferences and individual retries.
- 0.3.1 adds one-stop Group rides, tier weights, an optional Gold exemption from Shared bookings, dynamic boarding and exit tracking, separate spawn timings and the reduced fare schedule. The regular fare applies when one confirmed rider continues after recovery. Economy presets remain on the backlog.
- 0.2.4 adds the active-time safety holds, rollover warning and incident history.
- 0.3.0 adds two pickups, a shared destination, a combined estimate and one receipt. The group module validates seats and monitors the first rider. The existing ride code still handles finding, clothing, walking, boarding and releasing each NPC.
- The full UI redesign, first-run tutorial, additional payouts, more than two passengers and separate drop-offs are deferred.

## Credits

Original code by armaku, MIT. See LICENSE. The destination data comes from [Ober Driver by armaku](https://github.com/armaku-mods/OberDriver), with some positions from [gtadb.org](https://gtadb.org) and contributors under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The fork renames modules and adjusts references. The Inter and Noto Sans CJK licenses are in scripts/media. Phone drawing follows Sylvester404's VICEHUSTLING approach. VISE by letilav0.

Map data from [Open GTA 6 Map](https://github.com/fbritoferreira/gta6/tree/3524ee3cd83e498661b2cdd117847ae01b684bd8) by fbritoferreira and contributors. Converted 58 gas stations and 19 Pay 'n' Spray locations to world coordinates and estimated heights using nearby Ober Driver drop points. The adapted data in rdyeme_facilities.luau is licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
