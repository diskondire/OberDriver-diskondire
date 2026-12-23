# RydeME Partner v0.5.1

RydeME Partner v0.5.1 includes the shared libraries needed to open the RydeME phone app. The manual ZIP contains one `scripts` folder with RydeME Partner, all 45 VISE 0.9.7 Luau libraries and license files. It contains no installer, profiles or settings.

[Download the Windows ZIP](https://github.com/diskondire/RydeME-Partner/releases/download/v0.5.1/RydeME-Partner-0.5.1.zip)

## Changes

- New rides still appear on the booking card and in **Driver updates**. Only the driver can accept or decline. New offers no longer trigger a native phone banner.
- Passengers send short messages when they appear near pickup. Passenger and payment alerts can appear as native banners after the phone closes. Open **Home → Up → Driver updates** for the last three messages.
- Keep your personal waypoint while following the job route. RydeME checks door and seat availability and gives boarding passengers a chance to keep up during a slow roll. Stop for reliable boarding.
- The manual ZIP includes all 45 VISE 0.9.7 Luau libraries so missing helpers no longer prevent the app from opening. A separate local driver snapshot preserves compatibility with existing story saves and RydeME storage.

## Installation

Use GTA VI 1.0.2.1 with **VISE 0.9.7** installed. This ZIP includes version-specific libraries. Do not copy them over a different VISE version.

1. Close the game and launcher. Back up the entire `scripts` folder, including hidden receipts and `.data`, and your story saves.
2. Extract `RydeME-Partner-0.5.1.zip`. Merge its `scripts` folder into the game folder beside `vise-bundle.json`. Allow matching files to be overwritten. Keep unrelated files and folders in place.
3. Check that `scripts/rdyeme_partner.luau` and `scripts/lib/vise_helpers.luau` exist. Launch the game and look for `phone app RydeME Partner` in `vise.log`, then open RydeME on the phone.

**Existing installer users** — A manual copy changes files tracked by your previous installer. Keep your backup and restore the matching scripts and receipt before using that installer again.

**Rollback** — Close the game and launcher. Restore replaced files from your backup and remove only files added by this release. Keep your current `.data`, settings and story saves.

## Verification

Live testing on VISE 0.9.7 confirmed startup, driver snapshot creation, phone app access and a completed ride with payment.

Includes [VISE 0.9.7](https://github.com/letilav0/VISE/tree/v0.9.7) libraries by letilav0 under the MIT license. See `scripts/licenses/VISE.txt` and the [RydeME credits](https://github.com/diskondire/RydeME-Partner/blob/v0.5.1/pro/README.md#credits).
