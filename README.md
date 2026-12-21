<img src="pro/scripts/media/rdyeme_icon.png" width="112" alt="RydeME Partner">

# RydeME Partner

*Go online. Accept a ride. Build your reputation.*

Make a living driving around Leonida in **GTA VI**. RydeME Partner is an independent ride-hailing career mod built with the VISE scripting framework. Inspired by Uber and Grab, it brings the rhythms of a driver's shift to GTA, from picking your first fare to earning Diamond status in the partner programme.

The current Windows release is **v0.3.4.11 R3**. [Development](https://github.com/diskondire/RydeME-Partner/tree/develop) targets v0.4.

> [!WARNING]
> One crash occurred during a pickup after a cinematic jump. The trigger is unknown and no fix is included. [Known issues and test status](releases/v0.3.4.11-r3/#known-issues)

[Download the Windows ZIP](https://github.com/diskondire/RydeME-Partner/releases/download/v0.3.4.11-r3/RydeME-Partner-0.3.4.11-R3.zip) · [Release notes](releases/v0.3.4.11-r3/) · [Trello board](https://trello.com/b/7eM3HZRl/gta6-rdyme-partner) · [Development roadmap](pro/ROADMAP.md)

## A shift in Leonida

- **Choose your services.** Open **Drive** on your in-game phone to see which services your vehicle qualifies for. XL requires an approved model, suitable seats and rear-door access.
- **Take a fare.** Go online, accept a request from the HUD, pick up your passenger and drive them to their destination. Group and shared rides can carry multiple passengers.
- **Track your earnings.** Fares vary by trip and service. Daily and weekly bonuses are included in your regular fare payment.
- **Build your reputation.** Your service affects your driver rating. Open **Career → Partner programme** to review goals, achievements and request statistics as you progress from Bronze to Diamond.

The service roadmap includes **Economy**, **Premium** and **Premium XL**, each with different vehicle requirements and earning potential. Service names may change during development.

## Requirements

- **Platform** — Windows
- **Game** — GTA VI build `1.0.2.1`
- **VISE** — Install the complete runner bundle with the Luau plugin and shared libraries. Version **0.9.5** is recommended for R3.

Before installing, check that the game folder contains `vise.ini` and `scripts/lib/vise_helpers.luau`. If either is missing, repair your VISE installation first. The R3 ZIP does not include VISE or require Python.

## Install v0.3.4.11 R3

1. Close the game and launcher. Back up the entire `scripts` folder outside the game directory, including hidden receipts, driver data and custom settings.
2. Extract **RydeME-Partner-0.3.4.11-R3.zip** to a temporary folder.
3. Merge the extracted `scripts` folder into the game folder. Replace matching RydeME files. Keep shared libraries, other mods and `scripts/.data` intact.
4. Start the game. Look for `[RdyeMe] v0.3.4.11 R3 loaded` in `vise.log`, then open Drive on the in-game phone.

### Rollback

Close the game and launcher. Restore the RydeME files and any matching receipt from your backup. Keep your current driver data, shared libraries and other mods.

[Installation and rollback](pro/README.md) · [Known limitations](releases/v0.3.4.11-r3/#known-issues) · [Changelog](CHANGELOG.md) · [Source](pro/scripts/) · [Offline tests](pro/tests/)

## Gameplay showcase

**YouTube showcase coming soon · Release date TBD**

We'll share gameplay once the core mechanics and driver interface are ready to demonstrate.

## Community feedback

Share suggestions and report bugs in [GitHub Issues](https://github.com/diskondire/RydeME-Partner/issues). For bugs, include your game and mod versions, what you were doing, what you expected and what happened instead.

## AI usage disclosure

The project uses AI tools to assist with coding, refactoring, debugging, technical research, documentation, interface design, graphical assets, gameplay planning, code analysis and automated testing.

People set the creative direction, choose features and decide development priorities. AI-assisted implementations are subject to review, refinement and in-game testing. They may still contain errors or cause compatibility issues and unexpected behaviour.

## Credits

RydeME Partner began as a fork of [OberDriver by armaku-mods](https://github.com/armaku-mods/OberDriver). The original developer's work provided the foundation for this independent project, which focuses on expanding ride-hailing into a driver career.

Credit remains with the original creators, including armaku-mods, the VISE developers and contributors from the wider modding community.

[MIT license](LICENSE) · Adapted destination data is licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). See the [full credits](pro/README.md#credits).
