# Local testing

For the active dev.10 trial use the [Session D checkpoint](../testing/0.5.5-dev10-wardrobe.md). The installed dev.5 version string alone cannot identify the patched runtime.

Start with [Master Coordination](MASTER-COORDINATION.md), especially its [default development and release workflow](MASTER-COORDINATION.md#default-development-and-release-workflow). Use the [master specification](master-specification.md) for current scope and evidence. Keep generated packages, logs, stores and story data out of Git.

## Development builds

Check the actual branch, commit and working tree before editing. Isolate work without resetting other agents' changes. Use the existing compatible toolchain and dependencies; install missing dependencies if needed, but do not require a clean rebuild for routine changes. Run the current regression commands and relevant targeted tests. Example from the repository root in PowerShell:

```powershell
git status -sb
Set-Location .\rydeme-partner
$env:RYDE_TRACE = "verify"
npm test
node tests/run.mjs --phone-sprites
node tests/run.mjs --hud-sprites
python tools/test_foundation.py
python tools/test_driver_report.py
```

Verify commands against the current checkout. On Windows, use the existing phone preview tool for relevant visual changes. Skip installer/ZIP generation and package-dependent test suites for routine development; retain targeted installer-source tests when changing installation logic and use disposable fixtures as necessary. Record what was actually run and skipped.

## Direct development deployment

After successful offline checks, automatically deploy to the owner's local game unless the task explicitly prohibits deployment. Do not launch GTA VI as part of this default workflow.

- Verify the selected game root, installed VISE version, runtime baseline and source-to-runtime mapping. Close the game and launcher and stop the watcher before changing files; if they are active, avoid interrupting the owner and stop deployment until safe.
- Back up affected runtime files, managed receipts and the deployment inventory outside Git. Preserve settings, message templates, baseline metadata, generated companion, hidden stores, profiles and matching story saves. Do not overwrite existing user data.
- Copy only verified runtime changes and required assets/dependencies to their intended installed locations. Handle retired modules using a verified ownership manifest; never delete unrelated VISE files or other mods. Avoid blind overlays during layout migrations.
- Maintain an accurate record of managed versus directly deployed files. Do not forge a release installer receipt; preserve the original and record the development overlay separately so later release upgrades or rollback can reconcile it.
- Verify installed hashes, expected module paths and absence of unexpected changes. Restore the affected runtime files from the backup if deployment fails, without restoring old player progress over new data.
- Stop on ambiguous paths, dependency conflicts, unsafe migration, failed tests or missing local access. Report exact deployed build, checks, rollback location and pending native gameplay verification.

Never run the synthetic migration fixture on player data. Stop on ambiguous payment, corrupted state or lost progress; never replay a payment.

## Release builds

Only for release preparation (or an explicit owner exception), perform clean rebuilds and generate the standalone Python installer and stable ZIP containing installer and manual drag-and-drop files. Use the current release build tools, not an obsolete version-specific command. Run full regression, package integrity, checksum, fresh installation, upgrade, removal and rollback checks in disposable fixtures, including preservation of user data and reconciliation of direct development overlays. Consult the [owner installation guide](../../rydeme-partner/README.md#owner-testing) for release installer procedures. Publication and integration require separate owner approval.
