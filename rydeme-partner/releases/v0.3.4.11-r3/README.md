# RydeME Partner v0.3.4.11 R3

R3 keeps the pickup improvements from R2 and packages the files needed to play. The HUD reuses text layouts, the map skips redundant marker updates, and the route planner does less work while waiting for a route.

## Installation

**Windows · GTA VI 1.0.2.1 · Complete VISE 0.9.5 installation recommended**

1. Close the game and launcher. Back up the entire `scripts` folder outside the game directory, including hidden receipts, driver data and custom settings.
2. Extract **RydeME-Partner-0.3.4.11-R3.zip** to a temporary folder. Check that your game folder contains `vise.ini` and `scripts/lib/vise_helpers.luau`.
3. Merge the extracted `scripts` folder into the game folder. Replace matching RydeME Partner files. Keep shared libraries, other mods and `scripts/.data` intact.
4. Start the game. Look for `v0.3.4.11 R3 loaded` in `vise.log`, then open Drive on the in-game phone.

### Rollback

Close the game and launcher. Restore the RydeME Partner files and any matching receipt from your backup. Keep your current driver data, shared libraries and other mods.

## Known issues

The game may stutter briefly when passengers appear, especially on group pickups.

One crash occurred during a pickup after a cinematic jump. The launcher recorded an access violation in the graphics driver. The trigger remains unknown.

## Verification

All 22 offline suites passed. The ZIP matches the 70 runtime files in this revision. A live R3 installation remains untested.
