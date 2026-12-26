# RydeME Partner v0.5.5

**Windows · GTA VI 1.0.2.1 · Full VISE 1.0.0 runner**

[Download ZIP](https://github.com/diskondire/RydeME-Partner/releases/download/v0.5.5/RydeME-Partner-0.5.5.zip) · [Repository copy](RydeME-Partner-0.5.5.zip) · [SHA-256](SHA256SUMS.txt) · [Driver guide](../../README.md#driver-guide)

## What's new

- **More passenger variety.** The catalogue includes 521 models and 745 looks. Each driver rotates recent faces independently. Lucia and Jason match passengers to the trip and can use nearby passengers when a catalogue pickup fails. Outfit availability varies by trip.
- **Optional conversation.** Go offline and open **Settings → Configuration → Passenger conversation** to turn it on.
- **Developer Home.** Overview, Scenario, Driver and Runtime share one workspace. Developer defaults to Strict passenger selection and uses simulated earnings.
- **Safer trip completion.** Group and RydePool check exits and remaining seats at each stop. Cleanup tracks individual passengers. A fresh wanted check precedes payment. Profile resets require a fresh confirmation for the same driver and save.

## Install and verify

1. Install the complete [VISE 1.0.0 runner](https://github.com/letilav0/VISE/releases/tag/v1.0.0) separately. Partner relies on its shared helpers.
2. Close the game, launcher and settings watcher. Back up the whole `scripts` folder, including hidden receipts, configuration and `.data`, along with profiles and matching story saves.
3. Compare the ZIP's SHA-256 digest with [SHA256SUMS.txt](SHA256SUMS.txt). In PowerShell, run `Get-FileHash .\RydeME-Partner-0.5.5.zip -Algorithm SHA256`. Extract the ZIP outside the game folder.
4. For upgrades or fresh installs, run `python RydeME-Partner-0.5.5.py`. Press **F** and select the game root containing `vise-bundle.json` and `scripts`. Press **1** to install. Reopen, choose the same folder and press **2** to verify. Stop on conflicts.
5. For a **manual fresh install** instead, merge the contents of `Manual Installation/scripts` into the game's `scripts` folder. Skip identical files and stop on conflicts. Avoid manual overlays on previous releases.
6. Start the game and check `vise.log` for `v0.5.5 loaded`. Use a backed-up save for your first trip.

## Payments and open checks

Paid trips require enough bank capacity for the full fare and bonuses. Early story saves without bank access can prevent payment. Partner submits a bank credit at most once and never retries in the wallet.

If a payment shows **Unconfirmed**, stop paid driving. A deposit may already have reached the bank. Preserve current saves and storage, then compare the balance, receipt and earnings. Avoid replaying the payment or resetting the profile. An unresolved claim can block new payments and resets for that driver.

The [native checklist](../../../docs/research/technical-review/p0-native.md) describes remaining in-game checks for reset controls, payments across save slots, wanted status, blocked exits and cleanup. Offline tests cannot establish those outcomes. Outfit fit, boarding and repeated selections still need wider gameplay coverage.

Passenger creation can stutter. VISE Menu performance warnings and a reported crash after a cinematic jump remain under investigation. The crash cause is unknown. [Report an issue](https://github.com/diskondire/RydeME-Partner/issues) with version numbers and reproduction steps. Keep saves, private settings and raw logs local.

## Rollback

Close the game, launcher and watcher. Preserve the latest data first. For a managed installation, run the same installer, select the same folder and press **3** to restore the previous recognized files or remove a fresh installation. For a manual installation, remove only added files and use your backup. Restore the matching VISE version separately if needed. Rolling back scripts cannot reverse game payments.

[Credits and licences](../../README.md#credits) · [Changelog](../../../CHANGELOG.md)
