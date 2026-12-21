<img src="pro/scripts/media/rdyeme_icon.png" width="112" alt="RydeME Partner">

# RydeME Partner

*Go online. Accept a ride. Build your reputation.*

Make a living driving around Leonida in **GTA VI**. RydeME Partner is an independent ride-hailing career mod built with the VISE scripting framework. Inspired by Uber and Grab, it brings the rhythms of a driver's shift to GTA, from picking your first fare to earning Diamond status in the partner programme.

**Early development · Experimental**  
The current build is **v0.3.4.11 R2 — Pickup Performance**, an experimental build with pickup timing logs. [Development](https://github.com/diskondire/RydeME-Partner/tree/develop) now targets v0.4. Features may change, and you may encounter bugs, compatibility issues or unexpected behaviour.

> [!WARNING]
> One crash occurred during a pickup after a cinematic jump. The trigger is unknown and no fix is included. [Known issues and test status](releases/v0.3.4.11-r2/#known-issues)

[Download the Windows ZIP](https://github.com/diskondire/RydeME-Partner/releases/download/v0.3.4.11-r2/RydeME-Partner-0.3.4.11-R2.zip) · [Release notes](releases/v0.3.4.11-r2/) · [Trello board](https://trello.com/b/7eM3HZRl/gta6-rdyme-partner) · [Development roadmap](pro/ROADMAP.md)

## A shift in Leonida

- **Choose your services.** Open **Drive** on your in-game phone to see which services your vehicle qualifies for. XL requires an approved model, suitable seats and rear-door access.
- **Take a fare.** Go online, accept a request from the HUD, pick up your passenger and drive them to their destination. Group and shared rides can carry multiple passengers.
- **Track your earnings.** Fares vary by trip and service. Daily and weekly bonuses are included in your regular fare payment.
- **Build your reputation.** Your service affects your driver rating. Open **Career → Partner programme** to review goals, achievements and request statistics as you progress from Bronze to Diamond.

The service roadmap includes **Economy**, **Premium** and **Premium XL**, each with different vehicle requirements and earning potential. Names in the experimental build may differ.

## Install v0.3.4.11 R2

**Windows · GTA VI 1.0.2.1 · Complete VISE 0.9.5 installation recommended**

1. Close the game and launcher. Back up the entire `scripts` folder outside the game directory, including hidden receipts, driver data and custom settings.
2. Extract **RydeME-Partner-0.3.4.11-R2.zip** to a temporary folder. Merge only `scripts` into the game folder beside `vise.ini`. Replace matching mod files and keep shared libraries and other mods intact.
3. Check for `[RdyeMe] v0.3.4.11 + pickup profiling loaded` in `vise.log`. R2 is the package revision. The runtime retains its diagnostic name.
4. Leave `tools` outside the game folder. The optional Python CPU collector runs separately. See `pickup-performance.md` inside the ZIP.

### Rollback

Close the game and launcher. Restore the 71 matching files from your backup or the [original v0.3.4.11 release](https://github.com/diskondire/RydeME-Partner/releases/tag/v0.3.4.11). Preserve driver data, receipts, shared libraries and other mods. Avoid running an installer or updater over this profiling build.

[Installation and rollback](pro/README.md) · [Known limitations](pro/README.md#verification) · [Changelog](CHANGELOG.md) · [Source](pro/scripts/) · [Offline tests](pro/tests/)

## Gameplay showcase

**YouTube showcase coming soon · Release date TBD**

We'll share gameplay once the core mechanics and driver interface are ready to demonstrate.

## Community feedback

Suggestions and bug reports are welcome. [GitHub Issues](https://github.com/diskondire/RydeME-Partner/issues) is currently disabled. For bugs, include your game and mod versions, what you were doing, what you expected and what happened instead.

## AI usage disclosure

The project uses AI tools to assist with coding, refactoring, debugging, technical research, documentation, interface design, graphical assets, gameplay planning, code analysis and automated testing.

People set the creative direction, choose features and decide development priorities. AI-assisted implementations are subject to review, refinement and in-game testing. They may still contain errors or cause compatibility issues and unexpected behaviour.

## Credits

RydeME Partner began as a fork of [OberDriver by armaku-mods](https://github.com/armaku-mods/OberDriver). The original developer's work provided the foundation for this independent project, which focuses on expanding ride-hailing into a driver career.

Credit remains with the original creators, including armaku-mods, the VISE developers and contributors from the wider modding community.

[MIT license](LICENSE) · Adapted destination data is licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). See the [full credits](pro/README.md#credits).
