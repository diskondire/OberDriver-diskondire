<img src="rydeme-partner/scripts/media/rdyeme_mark.png" width="112" alt="RydeME Partner">

# RydeME Partner

**v0.5.1 · Windows**

[Download the Windows ZIP](https://github.com/diskondire/RydeME-Partner/releases/download/v0.5.1/RydeME-Partner-0.5.1.zip) · [Release notes](https://github.com/diskondire/RydeME-Partner/releases/tag/v0.5.1)

RydeME Partner is an independent ride-hailing career mod for GTA VI. Choose the requests you want, pick up riders in Leonida and build your reputation as a driver.

[Installation and rollback](rydeme-partner/README.md#installation) · [Driver guide](rydeme-partner/README.md#driver-guide) · [0.4 development notes](docs/v0.4-development.md) · [Master specification](docs/ai/master-specification.md) · [Changelog](CHANGELOG.md)

[Trello board](https://trello.com/b/7eM3HZRl/gta6-rdyme-partner) · [Roadmap](rydeme-partner/ROADMAP.md) · [VISE 0.9.5 performance report](docs/performance-vise-0.9.5.md) · [Notification previews](docs/screenshots/0.4/hud/) · [Group ride](docs/screenshots/0.4/group-ride.png) · [Career driver chooser](docs/screenshots/0.4/career-drivers.png)

## Installation

RydeME Partner v0.5.1 includes the shared libraries needed to open the RydeME phone app. The manual ZIP contains one `scripts` folder with RydeME Partner, all 45 VISE 0.9.7 Luau libraries and license files. It contains no installer, profiles or settings.

Use GTA VI 1.0.2.1 with **VISE 0.9.7** installed. This ZIP includes version-specific libraries. Do not copy them over a different VISE version.

1. Close the game and launcher. Back up the entire `scripts` folder, including hidden receipts and `.data`, and your story saves.
2. Extract `RydeME-Partner-0.5.1.zip`. Merge its `scripts` folder into the game folder beside `vise-bundle.json`. Allow matching files to be overwritten. Keep unrelated files and folders in place.
3. Check that `scripts/rdyeme_partner.luau` and `scripts/lib/vise_helpers.luau` exist. Launch the game and look for `phone app RydeME Partner` in `vise.log`, then open RydeME on the phone.

**Existing installer users** — A manual copy changes files tracked by your previous installer. Keep your backup and restore the matching scripts and receipt before using that installer again.

**Rollback** — Close the game and launcher. Restore replaced files from your backup and remove only files added by this release. Keep your current `.data`, settings and story saves.

## What's new in v0.5.1

- New rides still appear on the booking card and in **Driver updates**. Only the driver can accept or decline. New offers no longer trigger a native phone banner.
- Passengers send short messages when they appear near pickup. Passenger and payment alerts can appear as native banners after the phone closes. Open **Home → Up → Driver updates** for the last three messages.
- Keep your personal waypoint while following the job route. RydeME checks door and seat availability and gives boarding passengers a chance to keep up during a slow roll. Stop for reliable boarding.

The ZIP contains no player records, settings, receipts or saves. VISE creates `scripts/.data/rdyeme_drivers.json` locally with a snapshot of Lucia’s latest readable career totals and Jason’s totals if created. Developer test trips are excluded. A complete backup also needs your original saves and settings. Lucia’s progress still follows the story save. Jason’s progress, ride history and settings still use `scripts/.data/rdyeme_partner.json`. Keep both files and the story saves together. Never share your `.data` folder.

## Booking and reward rules

Ride requests now display the passenger’s trip purpose before acceptance. Bookings are generated based on time of day, nearby locations and road accessibility.

- Added support for RydeBike improvements
- Improved earnings: Longer pickup distances receive additional compensation. Group and RydePool bookings offer higher fares, alongside new shift, daily and weekly bonuses.
- Booking preferences: Disable Group bookings at any membership level. Silver (10 trips) reduces RydePool requests. Gold (30 trips) unlocks the RydePool toggle and trip length preferences under Career → Booking preferences.
- Trip distance limits: New drivers are limited to 7 km trips. After completing 10 trips and receiving a review, distance eligibility is determined by driver rating. A rating of 4.80 or higher unlocks trips of up to 10 km.
- Stackable bonuses: Earn $50 for completing 5 rides per shift, an additional $150 for 10 rides per shift, $100 for 5 daily rides and $500 for 20 weekly rides. Eligible bonuses can be awarded on the same trip.

## Driver app

<p align="center">
  <img src="docs/screenshots/0.4/splash.png" width="30%" alt="RydeME Partner opening screen">
  <img src="docs/screenshots/0.4/home.png" width="30%" alt="RydeME Partner Home">
  <img src="docs/screenshots/0.4/ride-types.png" width="30%" alt="RydeME Partner Ride Types">
</p>

### 📱 Redesigned Driver App

A fresh new look inspired by modern ride-hailing applications, organised into four main sections.

- **Home** — Check your earnings, completed trips, driver rating, demand and available bonuses at a glance.
- **Ride Types** — Choose the services you want to offer and see which ones your vehicle qualifies for.
- **Activity** — Review previous trips, earnings, receipts and driving performance.
- **Career** — Track your reputation, unlock membership benefits, view achievements and manage driver profiles.

### 🚕 Updated Ride Services

- **RydeGo** — Economy and Comfort are now combined into one convenient, affordable service.
- **RydePool** — Pick up two passengers from different locations and bring them to a shared destination.
- **Vehicle eligibility** — Easily see which services are available for your current vehicle.

### 🏆 Driver Career & Rewards

- Progress through five membership tiers, from Bronze to Diamond.
- Discover the benefits available at each membership level.
- Track milestones, achievements and driving performance.
- Review your safety history and understand any driving restrictions.

### ⚙️ More Control & Customisation

- **Driver Profiles** — Maintain separate driving careers for Lucia and Jason.
- **Help Centre** — Access useful guides and frequently asked questions directly from the app.
- **Daylight Contrast** — Improve screen visibility when driving during the day.
- **Customisable Settings** — Adjust your gameplay preferences directly from your phone.
- **Improved Navigation** — Move between screens using a simpler, controller-friendly interface.

### 🎮 Getting Around

| Button | Action |
|---|---|
| LB / RB | Switch between main pages |
| D-Pad | Navigate menus |
| X | Open Settings |
| Y | View Driver Updates |

**A few phone shortcuts from v0.4**

Ride Types shows all seven services across three pages. In Activity, press Left or Right to switch between Rides, Earnings and Insights. You’ll find the Help Centre in both Career and Settings. Go offline before switching between Lucia and Jason.

### ⚠️ Known Issues

- **A brief pause at pickup.** The game can stutter when a passenger appears, especially on your first pickup. We’re also looking into separate performance warnings from the VISE menu.
- **RydeBike passengers can struggle to get on.** Stop within two metres and give them five seconds.  We’ve seen two riders get on normally on one bike model. We still need to test other bikes and that backup step in game.
- **Hotel and airport stops.** The game uses the existing pickup and drop-off points. We haven’t checked whether they line up with the valet area at each location.
- **Crash after a cinematic jump.** We’ve had a report of the game crashing after a jump. We don’t know what caused it yet. If it happens to you, please [tell us where you were and what happened](https://github.com/diskondire/RydeME-Partner/issues).

RydeME Partner remains under active development. Feedback and bug reports are always welcome through [GitHub Issues](https://github.com/diskondire/RydeME-Partner/issues).

*Go online. Accept a ride. Build your reputation.*

## Gameplay showcase

- [RydeME Partner v0.4.0 — UI overhaul (work in progress)](https://www.youtube.com/watch?v=iQPxPm1qmlg)
- [GTA VI gameplay showcase (work in progress)](https://www.youtube.com/watch?v=_jzvUW1z7dE)

## Community feedback

When reporting a bug, include your game and mod versions, what you were doing, what you expected and what happened instead.

## Project files

[Game scripts](rydeme-partner/scripts/) | [Tests](rydeme-partner/tests/) | [Build tools](rydeme-partner/tools/) | [Release archive](rydeme-partner/releases/) | [AI handoffs and context](docs/ai/)

## AI usage disclosure

The project uses AI tools to assist with coding, refactoring, debugging, technical research, documentation, interface design, graphical assets, gameplay planning, code analysis and automated testing.

People set the creative direction, choose features and decide development priorities. AI-assisted implementations are subject to review, refinement and in-game testing. They may still contain errors or cause compatibility issues and unexpected behaviour.

## Credits

RydeME Partner began as a fork of [OberDriver by armaku-mods](https://github.com/armaku-mods/OberDriver). The original developer's work provided the foundation for this independent project, which focuses on expanding ride-hailing into a driver career.

Credit remains with the original creators, including armaku-mods, the VISE developers and contributors from the wider modding community.

[MIT license](LICENSE) · Adapted destination data is licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). See the [full credits](rydeme-partner/README.md#credits).
