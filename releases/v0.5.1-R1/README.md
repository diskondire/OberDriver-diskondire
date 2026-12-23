# RydeME Partner v0.5.1-R1 Hotfix

This v0.5.1 hotfix restores the shared libraries needed to open the RydeME phone app. The manual ZIP contains one `scripts` folder with RydeME Partner, all 45 VISE 0.9.7 Luau libraries and license files. It contains no installer, profiles or settings.

## Installation

Use GTA VI 1.0.2.1 with **VISE 0.9.7** installed. This ZIP includes version-specific libraries. Do not copy them over a different VISE version.

1. Close the game and launcher. Back up the entire `scripts` folder, including hidden receipts and `.data`, and your story saves.
2. Extract `RydeME-Partner-0.5.1-R1-Scripts.zip`. Merge its `scripts` folder into the game folder beside `vise-bundle.json`. Allow matching files to be overwritten. Keep unrelated files and folders in place.
3. Check that `scripts/rdyeme_partner.luau` and `scripts/lib/vise_helpers.luau` exist. Launch the game and look for `v0.5.1-R1 loaded` in `vise.log`, then open RydeME on the phone.

**Existing installer users** — A manual copy changes files tracked by your previous installer. Keep your backup and restore the matching scripts and receipt before using that installer again.

**Rollback** — Close the game and launcher. Restore replaced files from your backup and remove only files added by the hotfix. Keep your current `.data`, settings and story saves.

## Verification

Live testing on VISE 0.9.7 confirmed startup, driver snapshot creation, phone app access and a completed ride with payment. This is a packaging fix. Driver storage and gameplay rules are unchanged.

Includes [VISE 0.9.7](https://github.com/letilav0/VISE/tree/v0.9.7) libraries by letilav0 under the MIT license. See `scripts/licenses/VISE.txt` and the [RydeME credits](https://github.com/diskondire/RydeME-Partner/blob/v0.5.1-R1/pro/README.md#credits).
