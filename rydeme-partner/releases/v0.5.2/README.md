# RydeME Partner v0.5.2

[Combined Windows ZIP](RydeME-Partner-0.5.2.zip) · [Checksum](SHA256SUMS.txt)

## What's new in v0.5.2

- Set Group, RydePool and trip length preferences under Career. Existing membership requirements still apply.
- Developer shifts continue after a ride, decline, cancellation or missed offer. Each booking requires acceptance. Developer fares show **No payout**.
- Phone notifications reuse the Partner logo. Routine titles are shorter and declined bookings show just the title.
- Going online can recover from a missed phone-close event. Failed or invalid HUD prompts retry without resetting the booking timer.
- One download includes the Python installer and manual files. Partner modules are grouped under `scripts/lib/rydeme/`. Existing installs should use the installer to migrate and preserve rollback.

## Installation

Use **GTA VI 1.0.2.1 on Windows** and the full **VISE 0.9.7** runner. Extract `RydeME-Partner-0.5.2.zip` outside the game. Close the game, launcher and settings watcher. Back up the entire `scripts` folder, including hidden receipts, configuration and `.data`, plus your profiles and story saves. Choose one method.

1. **Python installer** (recommended for upgrades). Run `python RydeME-Partner-0.5.2.py` from the extracted folder. Press **F** to select the game root containing `vise-bundle.json` and `scripts`. Check the folder, then press **1**. Reopen, select the same folder and use **2** to verify. Keep the installer. With the game and watcher closed, **3** restores the previous recognized installation or uninstalls a fresh copy.
2. **Manual installation** (fresh installs only). Copy `Manual Installation/scripts` into the game root. Merge folders, skip identical shared files and stop on conflicts. For manual rollback use your backup. Preserve your latest data and remove only files added by the ZIP.

Start the game and look for `v0.5.2 loaded` in `vise.log`. The optional settings companion and message template are in `Optional/`. See `README.txt` in the ZIP.

Known issues include occasional passenger spawn stutter and VISE Menu performance warnings. The cause of a previously reported crash after a cinematic jump remains unknown.

SHA-256 for RydeME-Partner-0.5.2.zip

    32fa508e79c05910ead8af841246be2774762faf276864c2155181f09cb30316

## Verification

The [owner accepted dev.9](../../../docs/testing/0.5.2-dev9-evidence.md). All 79 stable installer payload files match that build after substituting the runtime version in core/config.luau. The public installer no longer assumes a developer-specific game directory. The 126 manual files match the tested layout. Both methods passed fresh installs on VISE 0.9.7. The installer restored the dev.9 file set exactly, including its previous receipt, and the dev.9 installer could then restore dev.8. No separate stable gameplay session is claimed.

Retain this ZIP and its checksum for rollback. Do not mix its manual folder with another managed install. Original code by armaku. See [credits](../../README.md#credits).
