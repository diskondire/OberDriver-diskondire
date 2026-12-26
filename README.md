<img src="rydeme-partner/scripts/rydeme/media/branding/rdyeme_mark.png" width="112" alt="RydeME Partner">

# RydeME Partner

All agents work from `develop`. See the [research register](docs/research/README.md) and [development checkpoints](docs/ai/MASTER-COORDINATION.md#branches-and-checkpoints). Stable public releases use `main`.

**Development v0.5.5-dev.14** brings Overview, Scenario, Driver and Runtime together in [Developer Home](docs/testing/0.5.5-dev14.md). The 521-look passenger trial remains local to Developer testing. See the [optimization results and outstanding checks](docs/testing/0.5.5-dev10-optimization-report.md).

**Stable v0.5.4 · Windows · VISE 0.9.8**

[Download RydeME-Partner-0.5.4.zip](https://github.com/diskondire/RydeME-Partner/releases/download/v0.5.4/RydeME-Partner-0.5.4.zip) · [Release notes](https://github.com/diskondire/RydeME-Partner/releases/tag/v0.5.4) · [Repository ZIP](rydeme-partner/releases/v0.5.4/RydeME-Partner-0.5.4.zip) · [SHA-256](rydeme-partner/releases/v0.5.4/SHA256SUMS.txt)

RydeME Partner is an independent ride-hailing career mod for GTA VI. Choose the requests you want, pick up riders in Leonida and build your reputation as a driver.

[Installation and rollback](rydeme-partner/README.md#installation) · [Driver guide](rydeme-partner/README.md#driver-guide) · [v0.5.4 release guide](rydeme-partner/releases/v0.5.4/) · [Master coordination](docs/ai/MASTER-COORDINATION.md) · [Master specification](docs/ai/master-specification.md) · [Changelog](CHANGELOG.md)

[Trello board](https://trello.com/b/7eM3HZRl/gta6-rdyme-partner) · [Roadmap](rydeme-partner/ROADMAP.md) · [Earlier performance tests](docs/testing/performance-vise-0.9.5.md) · [Historical UI notification previews](docs/screenshots/0.4/hud/) · [Historical group ride preview](docs/screenshots/0.4/group-ride.png) · [Historical driver chooser preview](docs/screenshots/0.4/career-drivers.png)

## Installation

The following instructions cover the published v0.5.4 ZIP.

Use **GTA VI 1.0.2.1 on Windows** and the full **VISE 0.9.8** runner. Extract `RydeME-Partner-0.5.4.zip` outside the game. Close the game, launcher and settings watcher. Back up the entire `scripts` folder, including hidden receipts, configuration and `.data`, plus your profiles and story saves. Choose one method.

1. **Python installer** (recommended for upgrades). Run `python RydeME-Partner-0.5.4.py` from the extracted folder. Press **F** to select the game root containing `vise-bundle.json` and `scripts`. Check the folder, then press **1**. Reopen, select the same folder and use **2** to verify. Keep the installer. With the game and watcher closed, **3** restores the previous recognized installation or uninstalls a fresh copy.
2. **Manual installation** (fresh installs only). Copy `Manual Installation/scripts` into the game root. Merge folders, skip identical shared files and stop on conflicts. For manual rollback use your backup. Preserve your latest data and remove only files added by the ZIP.

Start the game and look for `v0.5.4 loaded` in `vise.log`. The optional settings companion and message template are in `Optional/`. See `README.txt` in the ZIP.

## What's new in v0.5.4

- **Multi-stop Group and RydePool journeys:** Group carries two or three riders from one pickup to up to three destinations. RydePool collects two or three riders separately and supports shared or individual destinations. Each booking retains one quote, one final payment and one review.
- **Passenger behaviour:** Wider pavement searches help third-rider placement; staggered spawning, distinct boarding approaches, varied passenger models and accessible-building entry improve pickup handling. RydePool guidance identifies the next rider and stop, including the third passenger. An initial missed spawn check retries on the next tick.
- **Booking HUD and phone:** The compact HUD organizes fare, booking type, ETA and countdown, wraps long names and summarizes intermediate stops when needed. The phone shows the complete route and explicit Decline / Accept ride choices.
- **Activity and receipts:** Browse three rides per page, inspect route receipts with up to six stops, and open Ride performance for timing, comfort, driving, tips and deductions. Earnings includes ride summaries and driving insights; older missing measurements remain blank or dashed.
- **Career:** Driver benefits, booking preferences and support are grouped together, with eligibility and dispatch timing displayed in the benefits views.
- **Visual polish:** Softer Ride Types vehicle-image and highlight tints retain the original artwork.
- **Compatibility:** Targets GTA VI 1.0.2.1 on Windows with VISE 0.9.8; job GPS routing preserves personal waypoints. The combined release ZIP includes Python-assisted upgrades and manual fresh installation.
- **Developer testing:** Route filters cover three-pickup RydePool bookings with one, two or three destinations; simulated bookings do not pay real money.

Long-distance fare incentives remain disabled pending approval of rates and balancing. Full native route, boarding, exit and visual checks remain open; see the [stable v0.5.4 verification record](docs/testing/0.5.4-evidence.md).

## Booking and reward rules

Before you accept a ride, check why the passenger is travelling and how many stops you’ll make. You have 30 seconds of active game time to decide.

- **Hotel or airport?** You can take riders to and from hotels, motels, inns and resorts. Trips between accommodation and the airport count as airport transfers.
- **Travelling together?** Group riders get in together, up to three riders. On RydePool, you collect them at separate stops and take them to a common destination or separate destinations.
- **Taking the bike?** RydeBike offers solo trips on supported motorcycles with a free rear seat.
- **Prefer shorter trips?** Open **Career → Booking preferences**. You can turn off Group rides at any level. Silver (10 trips) reduces RydePool offers. Gold (30 trips) lets you turn them off and choose Short, Long or Any.
- **How far can you drive?** You start with a 7 km trip limit. After 10 trips and at least one review, your rating sets the limit. A rating of 4.80 or higher unlocks trips up to 10 km.
- **What pays extra?** With default fares, Group adds $6 and RydePool adds $16. Driving more than 500 m to a pickup can add up to $18.
- **Bonuses can stack.** Earn $50 at five rides in a shift and another $150 at ten. Your fifth ride of the in-game day pays a $100 bonus, and your twentieth of the week pays $500.

## Driver app

<p align="center">
  <img src="docs/screenshots/0.4/home.png" width="30%" alt="RydeME Partner Home">
  <img src="docs/screenshots/0.4/ride-types.png" width="30%" alt="RydeME Partner Ride Types">
  <img src="docs/screenshots/0.4/activity.png" width="30%" alt="Activity and ride history">
</p>

*These screenshots show an earlier build of the app.*

### 📱 Driver app pages

You can go online on foot. Requests start once you’re driving an eligible vehicle with a free seat and a ride type enabled.

- **Home** — Check your earnings, completed trips, driver rating, demand and available bonuses at a glance.
- **Ride Types** — Choose the services you want to offer and see which ones your vehicle qualifies for.
- **Activity** — Review previous trips, earnings, receipts and driving performance.
- **Career** — Track your reputation, unlock membership benefits, view achievements and manage driver profiles.

### 🚕 Updated Ride Services

- **RydeGo** — Economy and Comfort are now combined into one convenient, affordable service.
- **RydePool** — Collect two or three riders at different locations and take them to shared or separate destinations.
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

**Phone shortcuts**

Ride Types shows all seven services across three pages. In Activity, press Left or Right to switch between Rides, Earnings and Insights. You’ll find the Help Centre in both Career and Settings. Go offline before switching between Lucia and Jason.

### ⚠️ Known Issues

- **A brief pause at pickup.** The game can stutter when a passenger appears, especially on your first pickup. We’re also looking into separate performance warnings from the VISE menu.
- **RydeBike passengers can struggle to get on.** Stop within two metres. If the rider still can’t get on after five seconds, the mod can try seating them once. We still need to check that fallback in game and test more bikes.
- **Hotel and airport stops.** The game uses the existing pickup and drop-off points. We haven’t checked whether they line up with the valet area at each location.
- **Crash after a cinematic jump.** We’ve had a report of the game crashing after a jump. We don’t know what caused it yet. If it happens to you, please [tell us where you were and what happened](https://github.com/diskondire/RydeME-Partner/issues).

RydeME Partner remains under active development. Feedback and bug reports are always welcome through [GitHub Issues](https://github.com/diskondire/RydeME-Partner/issues).

*Go online. Accept a ride. Build your reputation.*

## Gameplay showcase

These videos show earlier builds. Some screens and controls have changed since recording.

- [Earlier preview of the driver app](https://www.youtube.com/watch?v=iQPxPm1qmlg)
- [GTA VI gameplay showcase (work in progress)](https://www.youtube.com/watch?v=_jzvUW1z7dE)

## Community feedback

When reporting a bug, include your game and mod versions, what you were doing, what you expected and what happened instead.

## Project files

[Game scripts](rydeme-partner/scripts/) | [Tests](rydeme-partner/tests/) | [Build tools](rydeme-partner/tools/) | [Release archive](rydeme-partner/releases/) | [Documentation and agent handoffs](docs/README.md)

## AI usage disclosure

The project uses AI tools to assist with coding, refactoring, debugging, technical research, documentation, interface design, graphical assets, gameplay planning, code analysis and automated testing.

People set the creative direction, choose features and decide development priorities. AI-assisted implementations are subject to review, refinement and in-game testing. They may still contain errors or cause compatibility issues and unexpected behaviour.

## Credits

RydeME Partner began as a fork of [OberDriver by armaku-mods](https://github.com/armaku-mods/OberDriver). The original developer's work provided the foundation for this independent project, which focuses on expanding ride-hailing into a driver career.

Credit remains with the original creators, including armaku-mods, the VISE developers and contributors from the wider modding community.

[MIT license](LICENSE) · Adapted destination data is licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). See the [full credits](rydeme-partner/README.md#credits).
