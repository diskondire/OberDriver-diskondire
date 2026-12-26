# RydeME Partner v0.5.6

**Windows · GTA VI 1.0.2.1 · Full VISE 1.0.0 runner**

[Package ZIP](RydeME-Partner-0.5.6.zip) · [SHA-256](SHA256SUMS.txt) · [Driver guide](../../README.md#driver-guide) · [Membership rules](../../README.md#career-rules)

## What's new

- **See what you’ve earned.** Open **Career → Perks & Rewards** to compare all five tiers and check how many protections remain. **Developer → Overview → Preview Benefits** shows simulated progress.
- **Cancel before pickup.** From Silver, an eligible early cancellation automatically uses one daily and one weekly allowance. The confirmation shows the consequence. A voluntary cancellation earns $0 and ends your streak. If either limit is reached, the ordinary review applies with no BuckMe or wallet deduction.
- **Keep a streak at Diamond.** Once per game day, choose **Decline & keep streak** on the phone while you have a streak. An ordinary decline or expired request still ends it.
- **Tune your requests.** Choose Reduced or Normal RydePool frequency at Silver. Gold adds Off and a trip length preference. Diamond adds two saved presets and an optional preferred trip purpose for Lucia and Jason.
- **Plan around your tier.** Platinum and Diamond get extra weight for selected trip purposes when the planning range reaches 7 km. Your tier also determines the wait after wanted stars clear.
- **Watch the pickup timer.** A waiting passenger can send one short HUD reminder per pickup. The existing clock still determines grace and deductions.

In-game checks remain open for phone button colour and focus, keyboard and controller input, allowance resets across reloads, wanted holds, payments and passenger cleanup. A passing offline test does not establish native behaviour.

## Install and verify

1. Install the complete [VISE 1.0.0 runner](https://github.com/letilav0/VISE/releases/tag/v1.0.0) separately. Partner relies on its shared helpers.
2. Close the game, launcher and settings watcher. Back up the whole `scripts` folder, including hidden receipts, configuration and `.data`, along with profiles and matching story saves.
3. Compare the ZIP's SHA-256 digest with [SHA256SUMS.txt](SHA256SUMS.txt). In PowerShell, run `Get-FileHash .\RydeME-Partner-0.5.6.zip -Algorithm SHA256`. Extract the ZIP outside the game folder.
4. For upgrades or fresh installs, run `python RydeME-Partner-0.5.6.py`. Press **F** and select the game root containing `vise-bundle.json` and `scripts`. Press **1** to install. Reopen, choose the same folder and press **2** to verify. Stop on conflicts.
5. For a **manual fresh install** instead, merge the contents of `Manual Installation/scripts` into the game's `scripts` folder. Skip identical files and stop on conflicts. Avoid manual overlays on previous releases.
6. Start the game and check `vise.log` for `v0.5.6 loaded`. Use a backed-up save for your first trip.

## Payments and open checks

Paid trips require enough bank capacity for the full fare and bonuses. Early story saves without bank access can prevent payment. Partner submits a bank credit at most once and never retries in the wallet.

If a payment shows **Unconfirmed**, stop paid driving. A deposit may already have reached the bank. Preserve current saves and storage, then compare the balance, receipt and earnings. Avoid replaying the payment or resetting the profile. An unresolved claim can block new payments and resets for that driver.

The [native checklist](../../../docs/research/technical-review/p0-native.md) describes remaining in-game checks for reset controls, payments across save slots, wanted status, blocked exits and cleanup. Offline tests cannot establish those outcomes. Outfit fit, boarding and repeated selections still need wider gameplay coverage.

Passenger creation can stutter. VISE Menu performance warnings and a reported crash after a cinematic jump remain under investigation. The crash cause is unknown. [Report an issue](https://github.com/diskondire/RydeME-Partner/issues) with version numbers and reproduction steps. Keep saves, private settings and raw logs local.

## Rollback

Close the game, launcher and watcher. Preserve the latest data first. For a managed installation, run the same installer, select the same folder and press **3** to restore the previous recognized files or remove a fresh installation. For a manual installation, remove only added files and use your backup. Restore the matching VISE version separately if needed. Rolling back scripts cannot reverse game payments.

[Credits and licences](../../README.md#credits) · [Changelog](../../../CHANGELOG.md)
