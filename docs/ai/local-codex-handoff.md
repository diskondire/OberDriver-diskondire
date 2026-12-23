# Local Codex handoff for RydeME Partner 0.5.2-dev.1

**Next action — inspect the Windows installation for the owner-approved live test.** Cloud had no access to the Windows drive. No installation, launch or live test occurred. The game and launcher state, installed version and backups are unconfirmed. No merge, tag or release is authorized.

Read the full [master specification and offline evidence](master-specification.md) first. Use branch `testing/v0.5.2-dev.1`. Planning commit `58fcb28` was followed by documentation-only changes through `7a29a1a`. Preserve the public v0.5.1 ZIP and its R1 runtime label. The [diagnostics toolkit](developer-diagnostics.md) is a separate project and has no deployment approval here.

## Build outside the game folder

From the repository root in PowerShell with Node 22+ and Python 3.12, check your working tree for unrelated edits. Keep local game files, profiles, saves and logs outside Git.

```powershell
git status -sb
git log -1 --oneline
Set-Location .\rydeme-partner
npm ci --ignore-scripts
npm test
py -3 tools/package051.py
py -3 tools/test_dev051.py
py -3 tools/test_foundation.py
$installer = '.\dist\RydeME-Partner-0.5.2-dev.1.py'
Get-FileHash $installer -Algorithm SHA256
```

Stop on any errors. The offline installer SHA-256 was `11e7f058dfd280cfd655854fae3069a69dd7458f072abd025aadaa526265ebab`. Investigate any difference before deployment. The ignored dist directory is generated locally. Use the installer for reversible testing. The ZIP is a manual overlay and cannot provide the same rollback chain.

## Preflight and first test

1. Check the owner's target `L:\VODKA` locally. Confirm `vise-bundle.json` reports VISE 0.9.7 and target build 1.0.2.1. Check the actual game build and required shared libraries. Stop on a mismatch, missing drive or ambiguous installation.
2. Confirm the game and launcher are closed. Back up and verify the whole scripts folder including hidden receipts, .data, settings and the relevant story saves outside the install and repository. Use a disposable story save. Shared state can still change across saves.
3. Keep the existing R1 mod installed. Run `py -3 $installer`, select F to set the exact game root if necessary, then 2 to verify. Expect RydeME Partner 0.5.1-R1. Stop and report edited or unrecognized files, conflicting scripts, receipts or profiles. Never delete them to pass verification.
4. Run the installer again for option 1 and reopen for option 2. Verify 0.5.2-dev.1. The R1 transition changes seven runtime files and creates an installer receipt. Keep it and the installer for rollback. Leave `unifiedFixture=false`. Never run the fixture migrator on live data.
5. Test in single-player story mode. Confirm startup log, splash, driver chooser, Settings → System Information, both drivers' existing totals and shared holds. Check UI-only offers, explicit accept/decline, pickup text matching the feed and phone-open banner deferral. Compare the receipt and balance for one completed ride, then check for no duplicate payment on reload. Developer rides should add no game cash. Record first and later spawn stutter and HUD timing separately.
6. Test optional configuration only after the baseline succeeds. With game closed, installer option 4 synchronizes RydeME.ini. Preserve existing user edits. Use the repository messages.json example only when no user file exists. Run `py -3 tools/sync.py "L:\VODKA\scripts" --watch` separately. The phone requests the companion cache. Check malformed edits, future messages and unchanged active-trip terms. Stop the companion before rollback. The release checker is standalone.

## Recovery and evidence

Stop testing on lost progress, duplicate or uncertain payment, installation errors or crashes. Never replay a payment. With game and launcher closed, use the same installer option 3 to restore R1, then verify with option 2. The installer retains player data. Account separately for companion files and settings. If data recovery is needed, preserve current evidence first and restore matching backed-up scripts and story saves together after checking for newer progress.

Offline results include 50 Luau suites, 8 foundation tests, 11 updater tests, 9 selected VISE host checks and a Linux plugin startup smoke test. R1 rollback passed again on the handoff base. Windows behavior is unverified. Legacy private installers were incomplete. Record new results and open issues in the master specification, separating live evidence from mocks. Share only redacted findings.
