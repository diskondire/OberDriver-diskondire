# RydeME Partner v0.3.4.11 R2 — Pickup Performance

This experimental build reduces repeated HUD, route and donor lookups during pickups. It records pickup phase timings in `vise.log` and includes an optional Windows CPU collector. The ZIP is the unchanged [5685151 build](https://github.com/diskondire/RydeME-Partner/commit/5685151f143d5c9259a340a8f460ee4c2d9ca3df) under a release filename.

## Known issues

Passenger creation can still cause brief stutters, particularly on two-passenger pickups. The impact on CPU usage and frame times needs further comparison.

One crash occurred after a cinematic jump while both riders were walking toward the car. The launcher recorded a graphics driver access violation in `nvwgf2umx.dll`. The trigger remains unknown. This build does not fix that crash.

## Installation

**Windows · GTA VI 1.0.2.1 · Complete VISE 0.9.5 installation recommended**

1. Close the game and launcher. Back up the entire `scripts` folder outside the game directory, including hidden receipts, driver data and custom settings.
2. Extract **RydeME-Partner-0.3.4.11-R2.zip** to a temporary folder. Merge only `scripts` into the game folder beside `vise.ini`. Replace matching mod files and keep shared libraries and other mods intact.
3. Check for `[RdyeMe] v0.3.4.11 + pickup profiling loaded` in `vise.log`. R2 is the package revision. The runtime retains its diagnostic name.
4. Leave `tools` outside the game folder. The optional Python CPU collector runs separately. See `pickup-performance.md` inside the ZIP.

### Rollback

Close the game and launcher. Restore the 71 matching files from your backup or the [original v0.3.4.11 release](https://github.com/diskondire/RydeME-Partner/releases/tag/v0.3.4.11). Preserve driver data, receipts, shared libraries and other mods. Avoid running an installer or updater over this profiling build.

## Verification

All 71 runtime files match the source commit. The offline suite and both CPU capture tests passed.
