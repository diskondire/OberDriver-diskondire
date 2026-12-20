# Ober Driver Pro

Windows Luau ride-hailing mod for GTA VI build 1.0.2.1 and VISE 0.9.0. The 0.1.5.2 build combines explicit bookings, tiered fares, driver ratings and the in-game phone with passenger and routing updates from [Ober Driver by armaku](https://github.com/armaku-mods/OberDriver/tree/v0.5.0).

[Install and test 0.1.5.1](UPDATE-0.1.5.1.md) · [Previous update and surge settings](UPDATE-0.1.5.md)

## 0.1.5.2 tuning

Premium and Premium XL now cancel at 18 health points lost since boarding. The two-impact rule is unchanged. Career uses Low, Standard and High Priority and Late Pickup Protection. Close the game and launcher, run OberDriverPro-0.1.5.2.py on managed 0.1.5.1 and use 1 to install, 2 to verify or 3 to restore 0.1.5.1. The installer checklist has been removed.

## Development

Use Node.js 22 or newer. Run `npm ci --ignore-scripts` and then `npm test`. The tests compile all 55 Luau scripts and simulate bookings, payments, the phone, damage and reloads in memory. Live gameplay still needs verification.

The scripts directory stores the exact Pro installation files. Keep line endings intact for updater verification. For an installed copy use the versioned Python updater, which also manages rollback receipts. Copying the source over a managed installation would invalidate the receipt.

Use main for baseline releases and develop for integration. Compare new upstream tags against v0.5.0 (f6cbd93ae3b663b594c910f42c1d54da14e65c63) before porting changes. Keep Pro's payment guard and explicit acceptance intact.

See [Roadmap and proposals](ROADMAP.md).

## Credits

Original code by armaku, MIT. See LICENSE. The destination data comes from [Ober Driver by armaku](https://github.com/armaku-mods/OberDriver), with some positions from [gtadb.org](https://gtadb.org) and contributors under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The fork renames modules and adjusts references. The Inter and Noto Sans CJK licenses are in scripts/media. Phone drawing follows Sylvester404's VICEHUSTLING approach. VISE by letilav0.

Map data from [Open GTA 6 Map](https://github.com/fbritoferreira/gta6/tree/3524ee3cd83e498661b2cdd117847ae01b684bd8) by fbritoferreira and contributors. Converted 58 gas stations and 19 Pay 'n' Spray locations to world coordinates and estimated heights using nearby Ober Driver drop points. The adapted data in pro_ober_facilities.luau is licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
