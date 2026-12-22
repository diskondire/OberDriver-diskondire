# RydeME Partner v0.5.1

Windows · GTA VI 1.0.2.1 · Complete VISE 0.9.7 bundle with Luau and shared libraries

## Changes

- New rides still appear on the booking card and in **Driver updates**. Only the driver can accept or decline. New offers no longer trigger a native phone banner.
- Passengers send short messages when they appear near pickup. Passenger and payment alerts can appear as native banners after the phone closes. Open **Home → Up → Driver updates** for the last three messages.
- Keep your personal waypoint while following the job route. RydeME checks door and seat availability and gives boarding passengers a chance to keep up during a slow roll. Stop for reliable boarding.

## Installation

Close the game and launcher. Back up the entire `scripts` folder, including hidden receipts and `.data`, plus your story saves.

- **Manual install** — Extract `RydeME-Partner-0.5.1.zip` outside the game. Merge the included `scripts` folder into the game folder beside `vise-bundle.json`. Keep VISE libraries and other mods. Check that `scripts/rdyeme_partner.luau` and `scripts/rdyeme_drivers.luau` sit directly under `scripts`. Python is optional for a fresh install.
- **Existing installer users** — If you used a previous installer or have a hidden RydeME receipt, run `python RydeME-Partner-0.5.1.py` from the extracted ZIP instead of copying over managed files. Use Python 3.10 or newer. Check the target folder, choose **1** to upgrade and **2** to verify. Keep the installer.
- **Verify** — Start the game and look for `[RydeME Partner] v0.5.1 loaded` in `vise.log`. After a readable story load, check for `Driver snapshot saved`.
- **Rollback** — Close the game and launcher. For a managed upgrade use option **3**. For a manual installation remove only the files listed under `scripts/` in the ZIP and restore any replaced files from your backup. Keep current saves, `.data` and `RydeME.ini`.

## Driver profiles

The ZIP contains no player records, settings, receipts or saves. VISE creates `scripts/.data/rdyeme_drivers.json` locally with a snapshot of Lucia’s latest readable career totals and Jason’s totals if created. Developer test trips are excluded. A complete backup also needs your original saves and settings. Lucia’s progress still follows the story save. Jason’s progress, ride history and settings still use `scripts/.data/rdyeme_partner.json`. Keep both files and the story saves together. Never share your `.data` folder.

## Test coverage and limitations

All 35 offline Luau suites passed. Live testing on the preceding development builds covered GPS, incentive payment and a completed two-passenger ride. Native queue acceptance does not guarantee a visible banner. The final UI-only offer change and driver snapshot were tested offline. Passenger spawn stutters, VISE Menu hitches and some unusual seating layouts remain under investigation.

## Credits

Based on [OberDriver by armaku-mods](https://github.com/armaku-mods/OberDriver). See the [credits and data attribution](https://github.com/diskondire/RydeME-Partner/blob/v0.5.1/pro/README.md#credits) and included license.
