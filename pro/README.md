# RdyeMe Partner 0.2.3

Windows with GTA VI 1.0.2.1 and VISE 0.9.0. The target launcher is VODKA 0.7.7.

## Installation

Download [RdyeMePartner-0.2.3.py](https://github.com/diskondire/OberDriver-diskondire/raw/refs/heads/develop/releases/v0.2.3/RdyeMePartner-0.2.3.py). Use Python 3.10 or newer. No pip packages are required.

1. Finish any trip and close the game and launcher. Back up scripts, including hidden files and profiles.
2. For a fresh setup, install VISE first. Make sure scripts/lib and scripts/media exist. Disable the original Ober Driver entry and any duplicate drivers. Leave managed Pro 0.1.5.2 or RdyeMe 0.2.0/0.2.1 in place for automatic migration.
3. Run the installer from any folder. The default is `L:\VODKA`. Press **F** to change the game folder.
4. **2** verifies without writing. **1** installs and verifies. The installer stops if it detects local changes or conflicting files. Keep the hidden receipt.
5. Launch the game and look for the cowgirl icon and [RdyeMe] v0.2.3 in vise.log.

## Rollback

Close the game and launcher, open the same installer and press **3**. It restores the previous managed files and receipt, or removes the driver after a fresh install. It retains the preferences and ride history. The 0.1.5.2 profile follows its script name in both directions. The updater never edits game saves.

During play, the existing VISE career blob gains optional fields. Older versions can discard new progress when saving. Rolling back files cannot undo saved earnings. Keep a separate pre-test save. If power loss interrupts an update, restore your backup before starting the game.

## Driver guide

Use Left and Right for pages, Up and Down for rows, Select to activate, and Back to return. Jobs have one passenger. Offers expire after 30 seconds without an automatic acceptance.

| Page | Features |
| --- | --- |
| Home | Shift, demand, suspension, fuel and repair, current booking |
| Drive | Health, services, eligibility and navigation |
| Activity | Receipts and performance across saves |
| Career | Rating, dispatch, Late Pickup Protection and Partner programme |
| Settings | Impact details, comfort, driving rules, booking card, journey challenge and humour |

## Career rules

Membership uses completed rides on the current save, including earlier versions. Standard Priority requires at least three reviews and a 4.20 rating. The membership discount reduces its three-second extra wait. High Priority starts at 4.80 and has no extra wait. Low Priority keeps seven extra seconds. Late Pickup Protection still requires 4.50.

| Level | Completed trips | Seconds off Standard wait |
| --- | ---: | ---: |
| Bronze | 0 | 0 |
| Silver | 10 | 1 |
| Gold | 30 | 2 |
| Platinum | 75 | 3 |
| Diamond | 150 | 3 |

- Earn $25 on the fifth completed trip of an in-game day and $100 on the twentieth of a Monday–Sunday game week. Both can be earned on one ride. Each reward is included in the same payment as the fare. The initial weekly counter imports only the saved day's rides. No retroactive payments.
- Request statistics begin with 0.2.3. Acceptance uses accepted, declined and expired offers. The cancellation rate counts driver cancellations, including safety and late-pickup terminations charged to the driver, divided by accepted jobs.
- Achievements track the first fare, five consecutive jobs and 100 km. They carry no extra payment.
- A detected wanted level stops dispatch and interrupts open jobs without a payout. Lose the stars, wait 60 unpaused seconds and manually go online. New stars restart the hold. The countdown is session-local and resets on a script or save reload.
- XL requires an approved model, five usable passenger positions, rear-door access and at least one free seat. Review the [vehicle list](scripts/lib/rdyeme_vehicle_db.luau). Other eligible cars keep their regular services.

Developers can tune [career, pickup, safety, surge and HUD settings](scripts/lib/rdyeme_config.luau) in a source checkout. Editing managed files in place breaks updater verification.

## Verification

From pro, use Node.js 22+ with **npm ci --ignore-scripts** and **npm test**. Run **python tools/build.py** for the offline updater. Use **python tools/test_update.py** with full Git history for the Windows fixture tests.

- 56 Luau files compiled. All 11 simulated suites passed, including payment reentry, service classification, collision feedback, wanted interruptions, date changes and stacked goals.
- Nine installer tests passed on Windows. The real symlink fixture was skipped because link creation was unavailable. The simulated reparse-point test passed. A separate 0.2.1 upgrade and rollback restored the original bytes.
- Live 0.2.3 gameplay, frame rate, HDR and crash stability remain unverified. Earlier logs show three passenger creation calls taking 21–37 ms. This update keeps the existing spawn path. The cause of the earlier traffic crash is unconfirmed.
- VISE storage defaults to 64 KiB per script. Full storage may leave new receipts in memory only.

## Credits

Original code by armaku, MIT. See LICENSE. The destination data comes from [Ober Driver by armaku](https://github.com/armaku-mods/OberDriver), with some positions from [gtadb.org](https://gtadb.org) and contributors under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The fork renames modules and adjusts references. The Inter and Noto Sans CJK licenses are in scripts/media. Phone drawing follows Sylvester404's VICEHUSTLING approach. VISE by letilav0.

Map data from [Open GTA 6 Map](https://github.com/fbritoferreira/gta6/tree/3524ee3cd83e498661b2cdd117847ae01b684bd8) by fbritoferreira and contributors. Converted 58 gas stations and 19 Pay 'n' Spray locations to world coordinates and estimated heights using nearby Ober Driver drop points. The adapted data in rdyeme_facilities.luau is licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
