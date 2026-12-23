# RydeME Partner agent handoff

> **Historical record — not an active work plan.** Version targets, branch names, checklists and instructions below reflect the original handoff. For current work, follow [Master Coordination](MASTER-COORDINATION.md) and the [master specification](master-specification.md). Do not reopen old tasks solely because they appear here.

Start with the [live board](https://trello.com/b/7eM3HZRl/gta6-rdyme-partner), [master index](https://trello.com/c/pXyUwCe0) and [published releases](https://github.com/diskondire/RydeME-Partner/releases). This snapshot covers v0.3.4.11 R3 and planning for v0.4. Check for newer releases and card activity before making changes. Trello links require board access.

## Approved v0.4 UI/UX status — 21 December 2026

The UI design is approved. Read the [approved UI/UX status and handoff](ui-ux-agent-handoff.md) for the menu decisions and remaining implementation checklist. Use **Ride Types** as the main tab/page name; keep Fuel & repair on Home; retain Driver guide and remove the in-app quick walkthrough. Reconcile older service-page and help/tutorial descriptions with these decisions. Keep design approval separate from native implementation, VISE validation, testing and release completion.

## Current baseline

Use [v0.3.4.11 R3](https://github.com/diskondire/RydeME-Partner/releases/tag/v0.3.4.11-r3) for player testing. The release tag and main matched [43cd40e](https://github.com/diskondire/RydeME-Partner/commit/43cd40e1727a906b3758acde07433045b758df54) at publication. Documentation commits can advance main independently. Use `develop` for v0.4 work. Older v0.3.4.7 handoffs describe an earlier build.

- [R3 installation and rollback](../../rydeme-partner/releases/v0.3.4.11-r3/). The production ZIP retains the pickup optimizations and omits profiling code and tools. All 70 runtime files matched and 22 offline suites passed. Live installation remains unverified.
- File `RydeME-Partner-0.3.4.11-R3.zip` has SHA-256 `4b6d5b8fb27691cd8e6882a4e443eb45197e7c21fc0015c43ffbd12368a4952d`.
- Keep player instructions specific to R3. Look for the version string `v0.3.4.11 R3 loaded` in the log.

## Next live checks

The [R3 testing card](https://trello.com/c/qxZ351mK) has a completion flag, but all five checklist items were open at this review. Record results against the exact package, VISE version and session. Keep uncertain results open.

1. Clean-install R3 following the release guide and confirm the startup line in `vise.log`.
2. Complete three group trips. Record stutters, fallback, boarding, exits and payment.
3. Confirm paid riders remain tracked after exit and verify cleanup beyond 180 m from drop-off.
4. Check impact warnings and fare adjustments against observed collisions.
5. Separately retry a pickup after a cinematic jump, first disabling only the frame generation unlock. If the crash recurs, compare with frame generation off. Save logs and settings. One NVIDIA driver access violation occurred during pickup on VISE 0.9.5. The cause remains unknown.

## Pickup investigation history

- [Original v0.3.4.11](https://github.com/diskondire/RydeME-Partner/releases/tag/v0.3.4.11) introduced group recovery, single-rider fallback, paid rider tracking, distance checks and impact timing logs.
- Session 33 on VISE 0.9.5 recorded native creation calls of 28.5 and 23.9 ms despite `queued=1`. The CPU screenshot showing 01:36 remaining fits the second pickup, about 13 seconds before its first create. The cause of the whole-PC CPU load remains unknown.
- [R2](https://github.com/diskondire/RydeME-Partner/releases/tag/v0.3.4.11-r2) packaged the [5685151 profiling build](https://github.com/diskondire/RydeME-Partner/blob/5685151f143d5c9259a340a8f460ee4c2d9ca3df/docs/pickup-performance.md) unchanged. Session 34 completed two Group trips. The driver cancelled the Solo trip. No crash or Luau error occurred. Pickup, boarding and ride means were 0.325, 0.319 and 0.282 ms respectively. The first spawn took 24.4 ms and the next four took 0–1.9 ms. These results predate R3.
- The [first-spawn hitch](https://trello.com/c/H8vAlZeu) remains intermittent. Work on v0.4 can proceed. For the outstanding original-versus-R2 comparison, hold camera and settings fixed. Record 30 seconds offline, request/search and offer separately, 30 seconds stationary after acceptance, then 30 seconds after cancelling in Developer. Compare first and repeat groups using game and system CPU, frame times and logs. Keep that investigation separate from R3 player testing.

## Release planning

The board's version lists give the current targets. The master index still says 76 ideas and has older assignments. Check the actual cards before reconciling the index. In particular, profile configuration is now in v0.4 and customer support moved to proposed v0.5. No later milestone is a release commitment.

### v0.4.0 · Phone UI

- [Receipt typography](https://trello.com/c/CmyEuHBr)
- [Dedicated service page](https://trello.com/c/bC7rvR8S)
- [Help page and replayable first ride tutorial](https://trello.com/c/gul6WF4d)
- [Configuration manager & driver profile customization](https://trello.com/c/fZA6SHkC)

### v0.5.0 · Bookings & passengers · Proposed

- [Airport transfers](https://trello.com/c/aHCXF3Xy)
- [Hotel bookings](https://trello.com/c/j6OGpHlP)
- [Nightlife bookings](https://trello.com/c/u7b7s17f)
- [Long-distance fare bonuses](https://trello.com/c/Gb8SXQwN)
- [Extended cross-map journeys](https://trello.com/c/XfrwbJ3m)
- [Customer support phone contact](https://trello.com/c/J7r1z2mI)
- [VIP passengers](https://trello.com/c/sAAl2n2N)
- [Multi-stop journeys](https://trello.com/c/tcbMfgC2)
- [Scheduled bookings](https://trello.com/c/xM1gt4BC)
- [Passenger personalities](https://trello.com/c/Rhweyru8)
- [Passenger-specific comfort expectations](https://trello.com/c/Qse6MMp7)
- [Destination filters](https://trello.com/c/bCGeYrew)
- [Service-tier progression](https://trello.com/c/EOJxaBDU)

### v0.6.0 · Maps & demand · Proposed

- [Demand heatmaps](https://trello.com/c/mGcy8nmY)
- [Location-specific surge pricing](https://trello.com/c/nMSTRIdt)
- [Nightlife demand zones](https://trello.com/c/tfnIC9Gc)
- [Airport demand zones](https://trello.com/c/MqLK8vAS)
- [High-demand location recommendations](https://trello.com/c/yhTluY2y)
- [Weather-specific demand beyond rain](https://trello.com/c/wUbrpBOb)
- [Coloured demand map markers](https://trello.com/c/H7DFWgUZ)

### v0.7.0 · Vehicles & roadside help · Proposed

- [Simulated tow truck assistance](https://trello.com/c/Ks0oU786)
- [Callable roadside assistance](https://trello.com/c/LLvoAk2y)
- [Physical tow truck recovery](https://trello.com/c/spMocbNa)
- [Vehicle ownership progression](https://trello.com/c/jKJtg1fE)
- [Rental vehicles for beginners](https://trello.com/c/LBa8Ihne)
- [Vehicle insurance](https://trello.com/c/ApdA95wM)
- [Premium vehicle insurance costs](https://trello.com/c/SkYvHK9k)
- [Fuel expenses](https://trello.com/c/kNY5RIGw)
- [Maintenance expenses](https://trello.com/c/lcSkFD53)
- [Vehicle registration](https://trello.com/c/ShWzaQoL)
- [Automatic fuel completion detection](https://trello.com/c/M89m4LNQ)
- [Branded vehicle decals](https://trello.com/c/UbVRqn2x)
- [Decal-based perks](https://trello.com/c/j1xt4vwJ)

### v0.8.0 · Earnings & payments · Proposed

- [Real-time economy presets](https://trello.com/c/beSHK6fL)
- [Random BuckMe and cash payments](https://trello.com/c/P6Wqwibg)
- [Daily net profit reporting](https://trello.com/c/aqNdYiLt)
- [Earnings and expense history](https://trello.com/c/AaAAoVME)
- [Platform commissions](https://trello.com/c/Ca5eLIul)
- [Wallet](https://trello.com/c/XkPnSKGB) — on hold
- [Cash](https://trello.com/c/tUyZhAyY) — on hold
- [Wallet withdrawals](https://trello.com/c/1wEMaJOm) — on hold
- [Business transaction history](https://trello.com/c/A3Xp9EJt) — on hold

## How to sync a release

1. Development records the build, scope, evidence and outstanding tests. The publishing agent hands off after a successful GitHub release. Include version, release URL, commit, asset, changes, verified tests and unknowns. For drafts, local builds and branch pushes, record progress without changing the released baseline.
2. Use authorized cross-chat messaging when available. Otherwise include a copyable handoff in the release summary. No scheduled fallback was configured in this chat. A new chat should check the latest release before assuming it received every handoff.
3. The Trello agent verifies the public release, tag commit and uploaded ZIP against the release notes and checksums. Compare features with the shipped code. Keep implementation, publication and live verification distinct.
4. Read all board pages and the linked cards before writing. Reuse existing cards, descriptions, links and checklists. Add brief explanations only where needed. Keep the index at the top of Roadmap & backlog. Use version lists for targets, Planned for approved work without a version, In Development for active work, Testing for pending checks and Done for completed work. Preserve historical evidence and unrelated cards.
5. Update current links in the index and affected cards. Move confirmed implementations to Done and leave partial features open. Keep release testing separate from a completed feature. Record any discrepancy between a completion flag and checklist evidence. Never infer a crash fix from one clean session.
6. Read back the changed cards and checklist states. Check for duplicates, broken links and missing ideas. Return the release and card links with what changed and what remains open. Refresh this document when the baseline or workflow changes.
