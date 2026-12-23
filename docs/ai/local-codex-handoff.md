# Local testing

Use the [master specification](master-specification.md) for current scope and evidence. See [owner testing](../../rydeme-partner/README.md#owner-testing) for the version, installation, rollback and in-game checklist. Keep generated packages, logs, stores and story data out of Git.

## Offline verification

Use a full checkout with Node 22 or later and Python 3.12. The installer tests read earlier commits. Run from the repository root in PowerShell.

```powershell
git status -sb
Set-Location .\rydeme-partner
npm ci --ignore-scripts
$env:RYDE_TRACE = "verify"
npm test
node tests/run.mjs --phone-sprites
node tests/run.mjs --hud-sprites
python tools/package051.py
python tools/test_foundation.py
python tools/test_driver_report.py
python tools/test_update.py
python tools/test_dev051.py
python -I -S tools/verify_offline.py
```

On Windows, render the booking screens with `./tools/preview_phone.ps1 -Only 'booking-*'`. Check `dist/phone/`. Compare the generated installer and ZIP hashes with the master specification before deployment.

## Runtime checks

Preserve the entire scripts directory including hidden files, VISE profiles and matching story saves. Stop the watcher and close the game and launcher before changing the layout. Use the managed installer for upgrades and rollback. Never run the synthetic migration fixture on player data. Stop on ambiguous payment, corrupted state or lost progress and preserve current evidence. Never replay a payment.
