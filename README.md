<img src="pro/scripts/media/rdyeme_mark.png" width="112" alt="RydeME Partner">

# RydeME Partner

**v0.4.0-dev.9 · Development build for Windows**
The [current public release is v0.3.4.11 R3](https://github.com/diskondire/RydeME-Partner/releases/tag/v0.3.4.11-r3). This branch contains the first 0.4 changes for offline testing. Native GTA VI and VISE validation is pending.

RydeME Partner is an independent ride-hailing career mod for GTA VI. Choose the requests you want, pick up riders in Leonida and build your reputation as a driver.

[Developer installation and rollback](pro/README.md#installation) · [Driver guide](pro/README.md#driver-guide) · [0.4 development notes](docs/v0.4-development.md) · [Specification](docs/RydeME-v0.4.0-Master-Specification.md) · [Changelog](CHANGELOG.md)

[VISE 0.9.5 performance report](docs/performance-vise-0.9.5.md) · [Notification previews](docs/screenshots/0.4/hud/) · [Group ride](docs/screenshots/0.4/group-ride.png) · [Career driver chooser](docs/screenshots/0.4/career-drivers.png)

## First look at 0.4

<p>
  <img src="docs/screenshots/0.4/splash.png" width="30%" alt="RydeME Partner opening screen">
  <img src="docs/screenshots/0.4/home.png" width="30%" alt="RydeME Partner Home">
  <img src="docs/screenshots/0.4/ride-types.png" width="30%" alt="RydeME Partner Ride Types">
</p>

The [approved design](docs/ui-preview/v0.4/) is included with its artwork and preview instructions. These [offline screenshots](docs/screenshots/0.4/) use the Luau phone renderer with simulated data. Colours and scale still need checking in the game.

- **Home** shows earnings, trips, rating, demand, incentives and vehicle eligibility. Go online before you get into a vehicle. Offers wait until you can take them. Press Up once from the availability card for Driver updates or twice for Settings.
- **Ride Types** shows what your vehicle qualifies for. RydeGo combines Economy and Comfort for new requests at Economy pricing. RydePool is a two-pickup booking with one destination.
- **Activity** shows receipts and driving performance. Older fares keep their recorded amounts.
- **Career** shows ratings, five membership tiers, illustrated benefits, the Driver guide, safety history and driver profiles. Go offline before switching drivers.

On main pages, use LB and RB to switch pages, X for Settings and Y for Driver updates. [Safety history](docs/screenshots/0.4/wanted.png) explains active restrictions. [Milestones](docs/screenshots/0.4/milestones.png) tracks membership and ride goals. Press Down for [booking performance and achievements](docs/screenshots/0.4/achievements.png).

Use Left and Right within a row, including [Fuel & repair](docs/screenshots/0.4/fuel-focus.png) and [Ride activity](docs/screenshots/0.4/activity-focus.png). The [footer](docs/screenshots/0.4/footer.png) shows the current page. The native HUD labels the bumper actions **Previous page** and **Next page**. In Activity, Left and Right switch between Rides, Earnings and Insights.

[Configuration and INI sync](pro/README.md#configuration-and-help) are available alongside the [Help Centre](docs/screenshots/0.4/help-centre.png), fixed Lucia and Jason profiles and optional daylight contrast. The R3 pickup hitch and cinematic-jump crash remain [open issues](releases/v0.3.4.11-r3/#known-issues).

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
