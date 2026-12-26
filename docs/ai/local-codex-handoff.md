# Local testing

Use `develop` for development and testing. For [dev.14](../testing/0.5.5-dev14.md), verify tag `v0.5.5-dev.14`, the exact successful CI commit, the runtime banner and the local overlay manifest. Check the [521-look trial](../testing/0.5.5-dev10-wardrobe.md#developer-expansion-to-521) and [installed differences](../testing/0.5.5-dev10-wardrobe.md#installed-state-and-architecture). Preserve expansion C, Test34, Pilot and the private behaviour and speech version gates. Snapshot current player data before installation. Do not restore a historical snapshot over later play.

The [optimization audit](../testing/0.5.5-dev10-optimization-report.md) remains closed. Preserve Sessions 47 and 48 and the limits of Session 50. Native acceptance of the unified workspace is pending. Check all four internal tabs and the four global destinations with the [UI replay procedure](ui-ux-agent-handoff.md#developer-home--dev14).

Start with [Master Coordination](MASTER-COORDINATION.md), especially its [default development and release workflow](MASTER-COORDINATION.md#default-development-and-release-workflow). Use the [master specification](master-specification.md) for current scope and evidence. Keep generated packages, logs, stores and story data out of Git.

## Development builds

Fetch `origin/develop` and check the current branch, commit and worktree. Preserve local work before changing any tracking configuration. Use [checkpoint tags and private backups](MASTER-COORDINATION.md#branches-and-checkpoints) for rollback. Do not recreate retired testing branches. Use the existing compatible toolchain and dependencies; install missing dependencies if needed, but do not require a clean rebuild for routine changes. Run the current regression commands and relevant targeted tests. Example from the repository root in PowerShell:

```powershell
git status -sb
Set-Location .\rydeme-partner
python -B ../docs/check_links.py
node tests/inventory.mjs
python -B tools/test_inventory.py
$env:RYDE_TRACE = "verify"
npm test
node tests/run.mjs --phone-sprites
node tests/run.mjs --hud-sprites
node tests/compare_sprites.mjs
python -B -m unittest discover -s tools -p "test_*wardrobe.py"
node tools/test_wardrobe.mjs
python -B tools/test_driver_report.py
```

Start in a fresh shell without local selector flags. For the installed trial rerun the suite with `RYDE_EXPANSION=C` and trace verification. Use `RYDE_TEST34=1` separately for the original 270. Do not combine private selectors. The full `test_foundation.py` and `test_update.py` generate installer fixtures. Reserve them for authorized packaging work. On Windows, use the existing phone preview tool for relevant visual changes. Skip installer/ZIP generation and package-dependent test suites for routine development; retain targeted installer-source tests when changing installation logic and use disposable fixtures as necessary. Record what was actually run and skipped.

## Direct development deployment

For authorized runtime changes only, after successful offline checks, automatically deploy to the owner's local game unless the task explicitly prohibits deployment. Do not launch GTA VI as part of this default workflow.

- Verify the selected game root, installed VISE version, runtime baseline and source-to-runtime mapping. Close the game and launcher and stop the watcher before changing files; if they are active, avoid interrupting the owner and stop deployment until safe.
- Back up affected runtime files, managed receipts and the deployment inventory outside Git. Preserve settings, message templates, baseline metadata, generated companion, hidden stores, profiles and matching story saves. Do not overwrite existing user data.
- Copy only verified runtime changes and required assets/dependencies to their intended installed locations. Handle retired modules using a verified ownership manifest; never delete unrelated VISE files or other mods. Avoid blind overlays during layout migrations.
- Maintain an accurate record of managed versus directly deployed files. Do not forge a release installer receipt; preserve the original and record the development overlay separately so later release upgrades or rollback can reconcile it.
- Verify installed hashes, expected module paths and absence of unexpected changes. Restore the affected runtime files from the backup if deployment fails, without restoring old player progress over new data.
- Stop on ambiguous paths, dependency conflicts, unsafe migration, failed tests or missing local access. Report exact deployed build, checks, rollback location and pending native gameplay verification.

Never run the synthetic migration fixture on player data. Stop on ambiguous payment, corrupted state or lost progress; never replay a payment.

## Release builds

Only for release preparation (or an explicit owner exception), perform clean rebuilds and generate the standalone Python installer and stable ZIP containing installer and manual drag-and-drop files. Use the current release build tools, not an obsolete version-specific command. Run full regression, package integrity, checksum, fresh installation, upgrade, removal and rollback checks in disposable fixtures, including preservation of user data and reconciliation of direct development overlays. Consult the [owner installation guide](../../rydeme-partner/README.md#owner-testing) for release installer procedures. Publication and integration require separate owner approval.
