# Ober Driver Pro

Windows Luau ride-hailing mod for GTA VI build 1.0.2.1 and VISE 0.9.0. The 0.1.4.3 baseline combines explicit bookings, tiered fares, driver ratings and the in-game phone with passenger and routing updates from [Ober Driver by armaku](https://github.com/armaku-mods/OberDriver/tree/v0.5.0).

## Development

Use Node.js 22 or newer. Run `npm ci --ignore-scripts` and then `npm test`. The tests compile all 51 Luau scripts and simulate bookings, payments, the phone, damage and reloads in memory. Live gameplay still needs verification.

The scripts directory stores the exact Pro installation files. Keep line endings intact for updater verification. For an installed copy use the versioned Python updater, which also manages rollback receipts. Copying the source over a managed installation would invalidate the receipt.

Use main for baseline releases and develop for integration. Compare new upstream tags against v0.5.0 (f6cbd93ae3b663b594c910f42c1d54da14e65c63) before porting changes. Keep Pro's payment guard and explicit acceptance intact.

See [Roadmap and proposals](ROADMAP.md).

## Credits

Original code by armaku, MIT. See LICENSE. The destination data comes from [Ober Driver by armaku](https://github.com/armaku-mods/OberDriver), with some positions from [gtadb.org](https://gtadb.org) and contributors under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The fork renames modules and adjusts references. The Inter and Noto Sans CJK licenses are in scripts/media. Phone drawing follows Sylvester404's VICEHUSTLING approach. VISE by letilav0.
