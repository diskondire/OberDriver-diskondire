# RydeME Partner master specification

Use this file for current decisions across development, UI, planning, compatibility and release work. Update it in the same change as any agreed behaviour change. Keep the filename stable. When work ships, replace the task with one line of context and a link to evidence. Keep any unverified behaviour under open checks.

## What already works

- [Driver app](../../rydeme-partner/README.md) — Home, Ride Types, Activity and Career include settings, help, receipts and separate Lucia and Jason profiles.
- [Bookings and pay](../../CHANGELOG.md) — Trip purpose, accommodation transfers, RydeBike, Group and RydePool bookings, rating limits and rewards shipped in v0.5.
- [Airport transfers](../../rydeme-partner/tests/context/airport.luau) � Airport bookings take priority on accommodation�airport trips. Airport bonuses are deferred and physical luggage remains experimental.
- [Driving and messages](../../rydeme-partner/releases/v0.5.1/) — v0.5.1 added simultaneous routes, seat checks, rolling pickups, passenger messages and supplementary driver snapshots. Offers stay in the app and require a driver response.
- [Showcases](../../README.md#gameplay-showcase) — The v0.4 previews are historical. Use footage from the build being promoted for future videos.

## Open checks

| Area | What remains |
| --- | --- |
| Profiles | Verify progress across story loads and migration before replacing existing saves with snapshots. |
| Phone | Check passenger banner visibility in game. Keep new offers out of native banners. |
| Compatibility | Verify a clean manual install with VISE 0.9.7 and check that version labels match the published build. |
| Performance | Compare first and later passenger spawns on matched routes. Track [VISE Menu warnings](../performance-vise-0.9.5.md#session-45) separately. The reported cinematic jump crash still needs a reproducible case. |
| Vehicles | Test entry, blocked doors, seat assignment and exits across bike and car layouts. Verify RydeBike fallback in game before widening eligibility. |
| Packaging | Resolve the old ZIP builder’s 0.5.1 check against the 0.5.1-R1 installer version. The public ZIP is a manual install. Preserve rollback fixtures and published archives. |

## Scope and evidence

Use the [roadmap](../../rydeme-partner/ROADMAP.md) for proposals and the [handoff index](README.md) for supporting evidence. Record the build, test conditions and observed results. Distinguish simulated checks from in-game results. Keep private profiles, logs and media projects outside the repository.

The [original approved scope and acceptance checklist](https://github.com/diskondire/RydeME-Partner/blob/1a09bf54fafb4a25c1100c8658d7aff411713c77/docs/RydeME-v0.4.0-Master-Specification.md) preserves earlier requirements, exclusions and design decisions. A historical checklist item alone does not establish current status.
