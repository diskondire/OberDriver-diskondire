<img src="pro/scripts/media/rdyeme_mark.png" width="112" alt="RydeME Partner">

# RydeME Partner

**v0.5.0 · Windows**

[Download the Windows installer ZIP](https://github.com/diskondire/RydeME-Partner/releases/download/v0.5.0/RydeME-Partner-0.5.0.zip) · [Release notes](https://github.com/diskondire/RydeME-Partner/releases/tag/v0.5.0)

RydeME Partner is an independent ride-hailing career mod for GTA VI. Choose the requests you want, pick up riders in Leonida and build your reputation as a driver.

[Installation and rollback](pro/README.md#installation) · [Driver guide](pro/README.md#driver-guide) · [0.4 development notes](docs/v0.4-development.md) · [Specification](docs/RydeME-v0.5.0-Master-Specification.md) · [Changelog](CHANGELOG.md)

[Trello board](https://trello.com/b/7eM3HZRl/gta6-rdyme-partner) · [Roadmap](pro/ROADMAP.md) · [VISE 0.9.5 performance report](docs/performance-vise-0.9.5.md) · [Notification previews](docs/screenshots/0.4/hud/) · [Group ride](docs/screenshots/0.4/group-ride.png) · [Career driver chooser](docs/screenshots/0.4/career-drivers.png)

## Requirements

- Windows and GTA VI build `1.0.2.1`
- Complete VISE 0.9.5 installation with the Luau plugin and shared libraries
- Python 3.10 or newer to run the v0.5 installer

## Install v0.5.0

1. Back up the entire `scripts` folder outside the game directory
2. Extract **RydeME-Partner-0.5.0.zip** to a writable folder.Run the `RydeME-Partner-0.5.0.py`. 
3. Check the displayed game folder. Press **F** to change it, then **1** to install. Choose **2** to verify the installation.
4. Launch the game

**Upgrading from previous versions?**
Keep the installer. With the game closed, choose **3** to roll back or uninstall, or **4** to sync `RydeME.ini`.

## What's new in v0.5.0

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

## AI usage disclosure

The project uses AI tools to assist with coding, refactoring, debugging, technical research, documentation, interface design, graphical assets, gameplay planning, code analysis and automated testing.

People set the creative direction, choose features and decide development priorities. AI-assisted implementations are subject to review, refinement and in-game testing. They may still contain errors or cause compatibility issues and unexpected behaviour.

## Credits

RydeME Partner began as a fork of [OberDriver by armaku-mods](https://github.com/armaku-mods/OberDriver). The original developer's work provided the foundation for this independent project, which focuses on expanding ride-hailing into a driver career. 

Credit remains with the original creators, including armaku-mods, the VISE developers and contributors from the wider modding community.

[MIT license](LICENSE) · Adapted destination data is licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). See the [full credits](pro/README.md#credits).
