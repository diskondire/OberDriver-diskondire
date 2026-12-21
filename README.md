<img src="pro/scripts/media/rdyeme_icon.png" width="112" alt="RydeME Partner">

# RydeME Partner

*Go online. Accept a ride. Build your reputation.*

Make a living driving around Leonida in **GTA VI**. RydeME Partner is an independent ride-hailing career mod built with the VISE scripting framework. Inspired by Uber and Grab, it brings the rhythms of a driver's shift to GTA, from picking your first fare to earning Diamond status in the partner programme.

**Early development · Experimental**  
The current build is **v0.3.4.7**, an experimental release. [Development](https://github.com/diskondire/RydeME-Partner/tree/develop) now targets v0.4. Features may change, and you may encounter bugs, compatibility issues or unexpected behaviour.

> [!WARNING]
> **2 PAX spawning** — Two-passenger pickups can have spawning issues. The issue is under review and a hotfix is underway. This ZIP does not include the hotfix.

> [!WARNING]
> **NPC spawning on VISE 0.9.1**
> You may notice a brief stutter as you approach a pickup and a passenger appears. On group rides, you may feel a second stutter when the next passenger spawns. Testing with v0.3.4.7 confirmed delays during NPC creation, but the logs cannot distinguish time spent in VISE from time spent in GTA VI.

[Download the Windows ZIP](https://github.com/diskondire/RydeME-Partner/raw/refs/heads/main/releases/v0.3.4.7/RydeME-Partner-0.3.4.7.zip) · [Release notes](releases/v0.3.4.7/) · [Trello board](https://trello.com/b/7eM3HZRl/gta6-rdyme-partner) · [Development roadmap](pro/ROADMAP.md)

## A shift in Leonida

- **Choose your services.** Open **Drive** on your in-game phone to see which services your vehicle qualifies for. XL requires an approved model, suitable seats and rear-door access.
- **Take a fare.** Go online, accept a request from the HUD, pick up your passenger and drive them to their destination. Group and shared rides can carry multiple passengers.
- **Track your earnings.** Fares vary by trip and service. Daily and weekly bonuses are included in your regular fare payment.
- **Build your reputation.** Your service affects your driver rating. Open **Career → Partner programme** to review goals, achievements and request statistics as you progress from Bronze to Diamond.

The service roadmap includes **Economy**, **Premium** and **Premium XL**, each with different vehicle requirements and earning potential. Names in the experimental build may differ.

## Install v0.3.4.7

**Windows · GTA VI 1.0.2.1 · VISE 0.9.1 · VODKA 0.7.7 target**

Already installed v0.3.4.7 with Python? No reinstall is needed.

1. Close the game and launcher. Back up scripts, profiles and hidden files. For older installs, read the [migration notes](pro/README.md#installation) first.
2. Extract the ZIP to a temporary folder. Merge only its `scripts` folder into the game folder beside `vise.ini`. Keep other mods and driver data intact.
3. Open RdyeMe Partner in the game. Select **Drive** to enable services, then **Home → Go online**.

See the installation guide for supported upgrades and rollback. Keep one driver enabled. The original scripts under [upstream](upstream/) are reference material.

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
