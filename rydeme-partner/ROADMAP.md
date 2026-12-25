# RydeME Partner roadmap

The live [Trello board](https://trello.com/b/7eM3HZRl/gta6-rydeme-partner) is the planning and progress tracker. Milestones and feature priorities may change; planned work is not a release commitment.

- [Current approved scope and open checks](../docs/ai/master-specification.md)
- [Completed changes](../CHANGELOG.md)
- [Published releases](https://github.com/diskondire/RydeME-Partner/releases)
- [Documentation and development workflow](../docs/README.md)

## Release families and naming — owner-approved 26 December 2026

This schedule supersedes earlier **future** version assignments, not published tags or historical evidence. It is a planning baseline, not authorization to implement or publish. Exact mechanics, feasibility, acceptance and delivery dates remain subject to separate approval. Use descriptive names in GitHub and Trello; branded announcement titles are optional.

| Target | Release title | Focus and current planning boundaries |
| --- | --- | --- |
| v0.5.5 | Foundation & Optimization | Existing NPC classification, optimization, dev.11 Developer Tools and safety; outstanding native acceptance and independent review. Dedicated Developer dashboard completion is proposed as dev.12, not a new release. |
| v0.5.6 | Career & Progression | Membership entitlement audit and service progression, integrated Career → Perks & Rewards, service subtitles/contextual wording review, late-pickup messages. Exact benefits, cancellation allowances and UI remain pending. See [accepted integration architecture](../docs/ai/0.5.6-perks-integration.md). |
| v0.6.0 | Taxi Operations | RydeTaxi app bookings and random roadside passenger hails; validate native or controlled owned-ped approach, taxi eligibility and shared lifecycle. Advanced taxi operations remain separate proposals. |
| v0.6.1 | Shuttle Services | RydeVan/RydeBus airport and hotel transfers only, no residential endpoints. Research capacity above five passengers, complete native lifecycle and earnings-per-minute balance. |
| v0.7.0 | Dynamic Demand | [Unified demand engine and dispatcher alerts](https://trello.com/c/jqLvjLIr), time/location-weighted dispatch, airport/nightlife zones, pickup-area surge, practical recommendations, optional weather research. Preserve non-peak offers, distance/preferences and locked quotes. |
| v0.7.1 | Demand Intelligence | Native heatmap/area blip and colored marker feasibility, ownership, cleanup and performance. Recommendations remain available even if native visualization is infeasible. |
| v0.8.0 | Dynamic Encounters | VIP passengers and optional unusual ride events; native feasibility, scope and safety remain open. |
| v0.9.0 | Driver Business — Vehicles | Existing vehicle ownership, rentals, expenses, insurance and registration proposals. Rejected recovery mechanics stay rejected. |
| v0.9.1 | Driver Business — Earnings & Payments | Existing economy and payment proposals; wallet/credit features remain on hold. |
| v1.0.0 | Full Release | Consolidation, compatibility, stability, migration, verified packaging and player-facing polish; no publication commitment. |

### Scope and evidence boundaries

- Camera avatars and unlockable/purchasable profile icons are deferred without a version. Standalone perks app is superseded by the integrated Career page.
- The previous v0.5.8 Ryder Support list is now unversioned Driver Support. Membership-related review and cancellation planning move to v0.5.6; other support concepts retain their prior status and are not release commitments.
- The former v0.5.7 mixed service list is split into Taxi Operations and Shuttle Services; the former v0.6.0 maps/demand list splits across v0.7.0 and v0.7.1. Former v0.7.0 vehicle and v0.8.0 economy targets move into the v0.9 family. Historical records remain unchanged.
- Service names, booking types and contextual purposes are separate concepts; preserve internal IDs and audit their display in phone, HUD, notifications and receipts before renaming.
- Late messages prefer supported native messaging; otherwise use existing notification paths, correctly scoped to the active pickup leg.
- Version conventions: development builds `v0.6.0-dev.1`, isolated experiments `experiment/taxi-street-hailing`, release candidates `v0.6.0-rc.1`, public releases `v0.6.0`. The agreed pre-1.0 milestone numbering uses some patch positions for feature milestones; do not infer strict SemVer patch-only scope from these targets. Do not rename published tags or existing development history.
- Trello remains the individual feature and progress tracker. Do not mark planned items complete without implementation evidence; native acceptance is separate. The Master Specification remains authoritative for approved gameplay requirements.

## Open performance and seat investigations

The Master Specification governs unresolved checks. Compare matched idle, dispatch, menu and first/subsequent passenger-spawn workloads using the same routes, game build and recorded VISE versions. Keep [ped creation](https://trello.com/c/kPuvsezm) separate from [VISE Menu warnings](https://trello.com/c/vDhqWEM0); see [earlier measurements](../docs/testing/performance-vise-0.9.5.md#session-45). Verify entry, exit, seat availability and blocked doors across motorcycles, convertibles, two-door cars, vans and XL vehicles before widening eligibility.

## Historical roadmap

[Previous roadmap at its original commit](https://github.com/diskondire/RydeME-Partner/blob/17a1b16a0fde9aad964b41f343635b577115eb10/rydeme-partner/ROADMAP.md) is retained for provenance only. Use Trello and the Master Specification for current assignments, not historical plans.
