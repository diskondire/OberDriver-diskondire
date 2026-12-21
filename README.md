<img src="pro/scripts/media/rdyeme_mark.png" width="112" alt="RydeME Partner">

# RydeME Partner

**v0.4.0 · Windows**

[Download the Windows installer ZIP](https://github.com/diskondire/RydeME-Partner/releases/download/v0.4.0/RydeME-Partner-0.4.0.zip) · [Release notes](https://github.com/diskondire/RydeME-Partner/releases/tag/v0.4.0)

RydeME Partner is an independent ride-hailing career mod for GTA VI. Choose the requests you want, pick up riders in Leonida and build your reputation as a driver.

[Installation and rollback](pro/README.md#installation) · [Driver guide](pro/README.md#driver-guide) · [0.4 development notes](docs/v0.4-development.md) · [Specification](docs/RydeME-v0.4.0-Master-Specification.md) · [Changelog](CHANGELOG.md)

[Trello board](https://trello.com/b/7eM3HZRl/gta6-rdyme-partner) · [Roadmap](pro/ROADMAP.md) · [VISE 0.9.5 performance report](docs/performance-vise-0.9.5.md) · [Notification previews](docs/screenshots/0.4/hud/) · [Group ride](docs/screenshots/0.4/group-ride.png) · [Career driver chooser](docs/screenshots/0.4/career-drivers.png)

## Requirements

- Windows and GTA VI build `1.0.2.1`
- Complete VISE 0.9.5 installation with the Luau plugin and shared libraries
- Python 3.10 or newer to run the v0.4 installer

## Install v0.4.0

1. Close GTA VI and the launcher. Back up the entire `scripts` folder outside the game directory, including hidden receipts and driver data.
2. Extract **RydeME-Partner-0.4.0.zip** to a writable folder. Open a terminal there and run `python RydeME-Partner-0.4.0.py`.
3. Check the displayed game folder. Press **F** to change it, then **1** to install. Choose **2** to verify the installation.
4. Launch the game and look for `[RydeME Partner] v0.4.0 loaded` in `vise.log`.

Keep the installer. With the game closed, choose **3** to roll back or uninstall, or **4** to sync `RydeME.ini`.

## What changed in v0.4

<p>
  <img src="docs/screenshots/0.4/splash.png" width="30%" alt="RydeME Partner opening screen">
  <img src="docs/screenshots/0.4/home.png" width="30%" alt="RydeME Partner Home">
  <img src="docs/screenshots/0.4/ride-types.png" width="30%" alt="RydeME Partner Ride Types">
</p>

The [approved design](docs/ui-preview/v0.4/) is included with its artwork and preview instructions. These [offline screenshots](docs/screenshots/0.4/) use the Luau phone renderer with simulated data. Colours and scale still need checking in the game.

- **Home** shows earnings, trips, rating, demand, incentives and vehicle eligibility. Go online before you get into a vehicle. Offers wait until you can take them. Press Up once from the availability card for Driver updates or twice for Settings.
- **Ride Types** shows what your vehicle qualifies for. RydeGo combines Economy and Comfort for new requests at Economy pricing. RydePool is a two-pickup booking with one destination.
- **Activity** shows receipts and driving performance. Older fares keep their recorded amounts.
- **Career** shows ratings, five membership tiers, illustrated benefits, the Help Centre, safety history and driver profiles. Go offline before switching drivers.

On main pages, use LB and RB to switch pages, X for Settings and Y for Driver updates. [Safety history](docs/screenshots/0.4/wanted.png) explains active restrictions. [Milestones](docs/screenshots/0.4/milestones.png) tracks membership and ride goals. Press Down for [booking performance and achievements](docs/screenshots/0.4/achievements.png).

Use Left and Right within a row, including [Fuel & repair](docs/screenshots/0.4/fuel-focus.png) and [Ride activity](docs/screenshots/0.4/activity-focus.png). The [footer](docs/screenshots/0.4/footer.png) shows the current page. The native HUD labels the bumper actions **Previous page** and **Next page**. In Activity, Left and Right switch between Rides, Earnings and Insights.

[Configuration and INI sync](pro/README.md#configuration-and-help) are available alongside the [Help Centre](docs/screenshots/0.4/help-centre.png), fixed Lucia and Jason profiles and optional daylight contrast. [Session 45](docs/performance-vise-0.9.5.md#session-45) confirmed a solo payment and rider cleanup. Passenger spawn hitches and separate VISE Menu warnings remain under investigation. The [cinematic-jump crash](releases/v0.4.0/#known-issues) remains unresolved.

## Gameplay showcase

- [RydeME Partner v0.4.0 — UI overhaul (work in progress)](https://www.youtube.com/watch?v=iQPxPm1qmlg)
- [GTA VI gameplay showcase (work in progress)](https://www.youtube.com/watch?v=_jzvUW1z7dE)

## Community feedback

Share suggestions and report bugs in [GitHub Issues](https://github.com/diskondire/RydeME-Partner/issues). For bugs, include your game and mod versions, what you were doing, what you expected and what happened instead.

## AI usage disclosure

The project uses AI tools to assist with coding, refactoring, debugging, technical research, documentation, interface design, graphical assets, gameplay planning, code analysis and automated testing.

People set the creative direction, choose features and decide development priorities. AI-assisted implementations are subject to review, refinement and in-game testing. They may still contain errors or cause compatibility issues and unexpected behaviour.

## Credits

RydeME Partner began as a fork of [OberDriver by armaku-mods](https://github.com/armaku-mods/OberDriver). The original developer's work provided the foundation for this independent project, which focuses on expanding ride-hailing into a driver career.

Credit remains with the original creators, including armaku-mods, the VISE developers and contributors from the wider modding community.

[MIT license](LICENSE) · Adapted destination data is licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). See the [full credits](pro/README.md#credits).
