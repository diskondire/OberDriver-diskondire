# Roadmap

[Public release v0.5.2](releases/v0.5.2/) · [Previous release v0.5.0](releases/v0.5.0/) · [Changelog](../CHANGELOG.md)

## v0.5.1 · Compatibility and driving

[v0.5.1](releases/v0.5.1/) adds VISE 0.9.7 compatibility, simultaneous routes, seat checks, rolling pickups and passenger updates. Follow up on native banner visibility and verify driver snapshots across live story loads. Keep new offers in the UI only.

Further phone ideas include passenger replies, optional calls, milestone notices and a [support contact](https://trello.com/c/J7r1z2mI). Preserve the existing booking deadline and require an explicit driver response.

## Open performance and seat investigations

- Repeat matched CPU and passenger spawn tests with VISE 0.9.5 and 0.9.7. Compare idle, dispatch, menu, first spawn and subsequent Solo, Group and RydePool spawns. Separate [ped creation](https://trello.com/c/kPuvsezm) from [VISE Menu hitches](https://trello.com/c/vDhqWEM0) using the [previous measurements](../docs/testing/performance-vise-0.9.5.md#session-45).
- Compare [upstream seat geometry](https://github.com/armaku-mods/OberDriver/blob/v0.6.0/scripts/lib/ober_cabs.luau) with live entry and exit results. Exercise motorcycles, convertibles, two-door cars, vans, XL vehicles and unusual rear layouts before expanding eligibility.

## v0.8.0 · Earnings and payments

Place BuckMe debit and purchasable upgrades with the [payments roadmap](https://trello.com/c/Nbz8tpBb). Start with [profile icons](https://trello.com/c/Td82LF0Z). Require sufficient funds, duplicate-charge protection, recovery after interrupted purchases and profile isolation. Developer simulations must never debit a real balance.

## Other planning references

Keep the [INI rework](https://trello.com/c/YgaBWxCt) at medium priority and the [payout proposal](https://trello.com/c/loQDYIYE) open for discussion. The [Master specification](../docs/ai/master-specification.md) records current decisions and open checks.

## Historical planning notes

See the [historical Trello handoff](../docs/history/v0.4-trello-handoff.md) for context on earlier builds. The dated testing notes below are historical, not new assignments; confirm open checks in the current master specification. The UI overhaul shipped in v0.4 and is recorded in the changelog.

### 0.3.4 field testing

Validate the [safety and fuel-stop checks](README.md#passenger-safety-and-pump-stops) and one-shot Developer requests before the v0.4 transition. Check a cold restart, profile retention, long names and frame stability in-game.

## 0.3.3 testing

Check profile isolation, shared normal holds, storage failures and simulated earnings on a disposable save. Developer tools remain available in private and public builds.

## 0.3.2 testing

Compare group boarding and creation times on VISE 0.9.1. Test independent retries with one moving rider, membership preferences, and the Activity header.

## Backlog

- Three-person XL groups. Wait for two-person performance data before scheduling.
- Shift earnings reports and more membership perks remain unscheduled.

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

## Release packaging principles

Publish a ready-to-extract ZIP on GitHub with only managed runtime files, credits, licenses and install, upgrade and rollback instructions. Include both the Python installer and manual files in the stable ZIP. Test clean extraction, migration from managed installs and rollback while preserving profiles and game saves.
