# RdyeMe Partner 0.2.0

Windows · GTA VI 1.0.2.1 · VISE 0.9.0 · VODKA 0.7.7 target. This development build preserves the 0.1.5.2 dispatch, fares, passenger logic, journey challenge and collision thresholds.

## Update from 0.1.5.2

1. Finish the job, go offline and close the game and launcher. Keep the previous updater. Back up the scripts folder including hidden receipts and .data.
2. Run **RdyeMePartner-0.2.0.py** from any folder with Python 3.10 or newer. The default game folder is `L:\VODKA`. Press **F** to change it.
3. Choose **1** to install. The expected message is “Installed and verified RdyeMe Partner 0.2.0.” Option **2** checks the installation without writing.
4. Start the game and look for the pink cowgirl tile. Check for `[RdyeMe]` and `v0.2.0 loaded` in vise.log.

The updater expects an intact 65-file installation and the hidden 0.1.5.2 receipt. It stops on local edits, incompatible versions, conflicting profiles or active original scripts. Keep the original driver parked. Do not copy individual files over a managed installation. The updater is for upgrades only.

## Rollback

Close the game and launcher and run the same Python file. Choose **3**. Verify “Restored and verified 0.1.5.2.” To remove the mod entirely, continue with the previous version's installers in reverse order. Keep original mod files and backups.

Preferences, filters and ride history move with the script from `scripts/.data/ober_driver_pro.json` to `scripts/.data/rdyeme_partner.json` and back, including changes since installation. The updater never edits game saves. Ratings and totals keep their original VISE save keys. Rolling back code does not undo saved cash or completed jobs. A power loss or process kill can interrupt file changes. Keep the game closed and restore the pre-update backup if verification fails after an interruption.

## In the phone

Use Left and Right for pages, Up and Down for rows and Select for actions. Back returns from details to the previous page and then Home.

| Page | Controls |
| --- | --- |
| Home | Go online, see demand and surge, manage a booking or find nearby services. |
| Drive | Check health, toggle eligible services and select Fuel and repair. |
| Activity | Review history, summaries, individual performance and driving insights across saves. |
| Career | Inspect rating, next milestone, priority and Late Pickup Protection. The partner programme is a preview. |
| Settings | Toggle driving aids, comfort, booking card, challenge and humour. Driving rules lock at acceptance. |

Corporate humour starts on. Turn it off for plain routine notices. Journey performance and rapid slowing start off. Rapid slowing is advisory. Driving thresholds and demand periods are in [the configuration module](scripts/lib/rdyeme_config.luau). Edit a development copy only. Altering installed files invalidates the updater's integrity checks.

## What to test in game

- [ ] Confirm one driver tile, existing rating, filters, receipts and earnings. Check the header, focus and timer at your usual HDR and display settings.
- [ ] Visit all five tabs. Toggle Corporate humour off, decline an offer and verify the plain notice. Restart and check the toggle.
- [ ] Test fuel and repair navigation on Drive, return with Back, then check the Home shortcut. Verify a repair stop can be skipped on a job.
- [ ] Accept from the HUD with the phone closed. Check the 30-second countdown, pickup, boarding, passenger comfort, drop-off and one payment. Check the receipt after reopening Activity.
- [ ] Let a new request expire. Decline another. Neither should lower the rating. Check cancellation of an accepted trip separately.
- [ ] Check Premium collisions after boarding, performance in busy traffic and any crash near traffic. Record the last action and relevant log lines.
- [ ] If testing rollback, confirm the previous tile returns and a newly completed trip remains in history.

## Offline verification

Run `npm ci --ignore-scripts` then `npm test` from this directory with Node.js 22+. With the full Git history available, run `python tools/test_update.py` and `python tools/build.py` to reproduce the portable updater under dist. It uses predecessor commit f6cebcecb847008792dc545e4385bcd391eceafb.

All 55 scripts compiled and 10 simulated suites passed, including lifecycle, payouts, damage, preference migration, phone sprites and HUD bounds. Peak measured draws in the fixtures were 413 phone sprites and 116 HUD sprites per frame. Seven temporary-folder installer tests passed on Linux, including file conflicts, injected failures, history and rollback.

Windows file operations, native phone interaction, HDR brightness, traffic crashes, frame generation and live FPS require in-game testing. Sprite counts do not measure FPS. VISE defaults to a 64 KiB per-script storage limit. If storage fills, new receipts may only persist for the session.

## Credits

Original code by armaku, MIT. See LICENSE. The destination data comes from [Ober Driver by armaku](https://github.com/armaku-mods/OberDriver), with some positions from [gtadb.org](https://gtadb.org) and contributors under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The fork renames modules and adjusts references. The Inter and Noto Sans CJK licenses are in scripts/media. Phone drawing follows Sylvester404's VICEHUSTLING approach. VISE by letilav0.

Map data from [Open GTA 6 Map](https://github.com/fbritoferreira/gta6/tree/3524ee3cd83e498661b2cdd117847ae01b684bd8) by fbritoferreira and contributors. Converted 58 gas stations and 19 Pay 'n' Spray locations to world coordinates and estimated heights using nearby Ober Driver drop points. The adapted data in rdyeme_facilities.luau is licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
