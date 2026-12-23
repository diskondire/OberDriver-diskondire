<img src="rydeme-partner/scripts/rydeme/media/branding/rdyeme_mark.png" width="112" alt="RydeME Partner">

# RydeME Partner

**Testing build · 0.5.2-dev.9** · [Install and recover](rydeme-partner/README.md#owner-testing) · [Booking preferences](rydeme-partner/README.md#booking-preferences) · [Verification and pending gameplay checks](docs/ai/master-specification.md#current-verification)

**Public download · v0.5.1 · Windows**

[Download the Windows ZIP](https://github.com/diskondire/RydeME-Partner/releases/download/v0.5.1/RydeME-Partner-0.5.1.zip) · [Release notes](https://github.com/diskondire/RydeME-Partner/releases/tag/v0.5.1)

RydeME Partner is an independent ride-hailing career mod for GTA VI. Choose the requests you want, pick up riders in Leonida and build your reputation as a driver.

[Installation and rollback](rydeme-partner/README.md#installation) · [Driver guide](rydeme-partner/README.md#driver-guide) · [v0.5.1 release guide](rydeme-partner/releases/v0.5.1/) · [Master coordination](docs/ai/MASTER-COORDINATION.md) · [Master specification](docs/ai/master-specification.md) · [Changelog](CHANGELOG.md)

[Trello board](https://trello.com/b/7eM3HZRl/gta6-rdyme-partner) · [Roadmap](rydeme-partner/ROADMAP.md) · [Earlier performance tests](docs/testing/performance-vise-0.9.5.md) · [Historical UI notification previews](docs/screenshots/0.4/hud/) · [Historical group ride preview](docs/screenshots/0.4/group-ride.png) · [Historical driver chooser preview](docs/screenshots/0.4/career-drivers.png)

## Installation

RydeME Partner v0.5.1 includes the shared libraries needed to open the RydeME phone app. The manual ZIP contains one `scripts` folder with RydeME Partner, 44 VISE 0.9.7 Luau libraries, the VISE UI texture atlas and both licences. It contains no installer, profiles or settings.

Use GTA VI 1.0.2.1 with **VISE 0.9.7** installed. This ZIP includes version-specific libraries. Do not copy them over a different VISE version.

1. Close the game and launcher. Back up the entire `scripts` folder, including hidden receipts and `.data`, and your story saves.
2. Extract `RydeME-Partner-0.5.1.zip`. Merge its `scripts` folder into the game folder beside `vise-bundle.json`. Allow matching files to be overwritten. Keep unrelated files and folders in place.
3. Check that `scripts/rdyeme_partner.luau` and `scripts/lib/vise_helpers.luau` exist. Launch the game and look for `phone app RydeME Partner` in `vise.log`, then open RydeME on the phone.

**Checking your version** — The public release is **v0.5.1**. Look for `v0.5.1-R1 loaded` in `vise.log`. The phone opening screen still shows an older version number in this ZIP.

**Existing installer users** — A manual copy changes files tracked by your previous installer. Keep your backup and restore the matching scripts and receipt before using that installer again.

**Rollback** — Close the game and launcher. Restore replaced files from your backup and remove only files added by this release. Keep your current `.data`, settings and story saves.

## What's new in v0.5.1

- New rides still appear on the booking card and in **Driver updates**. Only the driver can accept or decline. New offers no longer trigger a native phone banner.
- Passengers send short messages when they appear near pickup. If you miss a passenger or payment banner after closing the phone, check the app. Open **Home → Up → Driver updates** for the last three messages.
- Keep your personal waypoint while following the job route. RydeME checks door and seat availability and gives boarding passengers a chance to keep up during a slow roll. Stop for reliable boarding.

The ZIP contains no player records, settings, receipts or saves. VISE creates `scripts/.data/rdyeme_drivers.json` locally with a snapshot of Lucia’s latest readable career totals and Jason’s totals if created. Developer test trips are excluded. A complete backup also needs your original saves and settings. Lucia’s progress still follows the story save. Jason’s progress, ride history and settings still use `scripts/.data/rdyeme_partner.json`. Keep both files and the story saves together. Never share your `.data` folder.

## Booking and reward rules

Before you accept a ride, check why the passenger is travelling and how many stops you’ll make. You have 30 seconds of active game time to decide.

- **Hotel or airport?** You can take riders to and from hotels, motels, inns and resorts. Trips between accommodation and the airport count as airport transfers.
- **Two passengers?** Group riders get in together. On RydePool, you collect them at separate stops and take them to one destination. Both legs count towards your fare.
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
