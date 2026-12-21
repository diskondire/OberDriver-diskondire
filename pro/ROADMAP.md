# Roadmap

## v0.5 development

Use `develop` for v0.5. Start from the [accepted v0.4 build](../docs/v0.4-development.md). Keep the [INI rework](https://trello.com/c/YgaBWxCt) at medium priority and the [payout proposal](https://trello.com/c/loQDYIYE) open for discussion.

Track [passenger spawn delays and VISE Menu warnings](../docs/performance-vise-0.9.5.md#session-45) separately. Neither investigation is closed.

## v0.4 baseline

`main` carries [v0.4.0](../releases/v0.4.0/). The [v0.4 specification](../docs/RydeME-v0.4.0-Master-Specification.md) records the approved scope. The [R3 package](../releases/v0.3.4.11-r3/) remains the previous public download.

## Historical planning notes

See the [Trello handoff](../docs/trello-agent-handoff.md) for context on earlier builds.

### 0.3.4 field testing

Validate the [safety and fuel-stop checks](README.md#passenger-safety-and-pump-stops) and one-shot Developer requests before the v0.4 transition. Check a cold restart, profile retention, long names and frame stability in-game.

## 0.3.3 testing

Check profile isolation, shared normal holds, storage failures and simulated earnings on a disposable save. Developer tools remain available in private and public builds.

## 0.3.2 testing

Compare group boarding and creation times on VISE 0.9.1. Test independent retries with one moving rider, membership preferences, and the Activity header.

## Backlog

- Three-person XL groups. Wait for two-person performance data before scheduling.
- Shift earnings reports and more membership perks remain unscheduled.
- 0.4 UI redesign, including receipt typography, a dedicated service page and first-run help.

## 0.3.1 testing

Validate two riders boarding simultaneously at one pickup, separate door access, recovery with one rider, dynamic status tracking, payment integrity, and the Gold Shared opt-out. Compare individual native creation costs against 0.3.0 on the same vehicle and route.

## Economy backlog

Evaluate Casual, Balanced and Realistic earnings presets after measuring earnings per hour. A switch should apply only to new quotes and preserve active bookings.

## Later priorities

Rework the phone guide and add an optional tutorial. Investigate passenger creation hitches and traffic crashes. Keep airport, nightlife, hotel and long-distance bonuses for a later milestone.

Check route availability and ride lifecycle stability before scheduling these [Trello ideas](https://trello.com/b/7eM3HZRl/gta6-rdyme-partner).

- [Airport transfers](https://trello.com/c/aHCXF3Xy/8-airport-transfers), [Hotel bookings](https://trello.com/c/j6OGpHlP/9-hotel-bookings) and [Nightlife bookings](https://trello.com/c/u7b7s17f/10-nightlife-bookings)
- [Extended cross-map journeys](https://trello.com/c/XfrwbJ3m/11-extended-cross-map-journeys-high) (High priority) and [Long-distance fare bonuses](https://trello.com/c/Gb8SXQwN/12-long-distance-fare-bonuses)

## Later ideas

Verify VISE support before committing these features. Priorities reflect explicit labels in Trello card titles.

- **Bookings** - [Scheduled bookings](https://trello.com/c/xM1gt4BC/15-scheduled-bookings) and [Destination filters](https://trello.com/c/bCGeYrew/18-destination-filters-medium) (Medium priority). Filters would let drivers narrow requests by drop-off area.
- **Group trips** - [Multiple passengers](https://trello.com/c/u798sTff/13-multiple-passengers) and [Multi-stop journeys](https://trello.com/c/tcbMfgC2/14-multi-stop-journeys). A trip could carry several riders or include intermediate stops.
- **Riders** - [VIP passengers](https://trello.com/c/sAAl2n2N/16-vip-passengers), [Passenger personalities](https://trello.com/c/Rhweyru8/17-passenger-personalities-medium) (Medium priority) and [Passenger-specific comfort expectations](https://trello.com/c/Qse6MMp7/19-passenger-specific-comfort-expectations). Riders could differ in how they respond to driving style.
- **Vehicles** - [Vehicle ownership progression](https://trello.com/c/jKJtg1fE/21-vehicle-ownership-progression), personal vehicle registration, insured rentals, maintenance and [Simulated tow truck assistance](https://trello.com/c/Ks0oU786/20-simulated-tow-truck-assistance).
- **Other ideas** - Partner decals, demand heatmaps, support calls and localisation.

## RydeME Partner wallet (on hold)

Give drivers a business balance with a transaction history. Show fares, tips, bonuses, deductions, rental fees, insurance, maintenance and net earnings. Allow withdrawals to the character's in-game account.

- Keep existing direct payouts until wallet settlement and save compatibility are verified.
- Credit each completed ride once. A wallet credit must never also pay the character directly.
- Keep balances separate by save. Show pending and failed withdrawals and reconcile interrupted transfers before allowing a retry.
- Decide which expenses can be deducted automatically and whether negative balances are allowed.

## 0.4 release packaging

Publish a ready-to-extract ZIP on GitHub with only managed runtime files, credits, licenses and install, upgrade and rollback instructions. Keep Python installers for private testing. Test clean extraction, migration from managed installs and rollback while preserving profiles and game saves. Keep the UI redesign planned.
