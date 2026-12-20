# Ober Driver Pro v0.1.5.2

Windows · GTA VI build 1.0.2.1 · VISE 0.9.0

This build incorporates passenger and routing updates from [Ober Driver v0.5.0 by armaku](https://github.com/armaku-mods/OberDriver/tree/v0.5.0).

## Update from v0.1.5.1

1. Close GTA VI and the launcher. Back up your scripts folder, including hidden files.
2. Run `OberDriverPro-0.1.5.2.py` from any folder. This separate updater requires a managed v0.1.5.1 installation.
3. Check the game folder. The default is `L:\VODKA`. Press **F** to change it.
4. Press **1** to install. Restart the game and check `vise.log` for `v0.1.5.2 / Ober 0.5.0 loaded`.

Use **2** to verify without making changes. To roll back, close the game and launcher, run the same updater and choose **3** to restore v0.1.5.1.

[Current changelog](../CHANGELOG.md) · [Earlier v0.1.5.1 notes](UPDATE-0.1.5.1.md) · [Surge settings](UPDATE-0.1.5.md)

## Development

Use Node.js 22 or newer. Run `npm ci --ignore-scripts` and then `npm test`. The tests compile all 55 Luau scripts and simulate bookings, payments, the phone, damage and reloads in memory. Live gameplay still needs verification.

The scripts directory stores the exact Pro installation files. Keep line endings intact for updater verification. For an installed copy use the versioned Python updater, which also manages rollback receipts. Copying the source over a managed installation would invalidate the receipt.

Use main for baseline releases and develop for integration. Compare new upstream tags against v0.5.0 (f6cbd93ae3b663b594c910f42c1d54da14e65c63) before porting changes. Keep Pro's payment guard and explicit acceptance intact.

See [Roadmap and proposals](ROADMAP.md).

## Credits

Original code by armaku, MIT. See LICENSE. The destination data comes from [Ober Driver by armaku](https://github.com/armaku-mods/OberDriver), with some positions from [gtadb.org](https://gtadb.org) and contributors under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The fork renames modules and adjusts references. The Inter and Noto Sans CJK licenses are in scripts/media. Phone drawing follows Sylvester404's VICEHUSTLING approach. VISE by letilav0.

Map data from [Open GTA 6 Map](https://github.com/fbritoferreira/gta6/tree/3524ee3cd83e498661b2cdd117847ae01b684bd8) by fbritoferreira and contributors. Converted 58 gas stations and 19 Pay 'n' Spray locations to world coordinates and estimated heights using nearby Ober Driver drop points. The adapted data in pro_ober_facilities.luau is licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
