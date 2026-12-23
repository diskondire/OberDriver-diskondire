# RydeME Partner — VISE compatibility handoff (v0.4)

> **Historical record — not an active work plan.** Version targets, branch names, checklists and instructions below reflect the original handoff. For current work, follow [Master Coordination](MASTER-COORDINATION.md) and the [master specification](master-specification.md). Do not reopen old tasks solely because they appear here.

**Updated:** 2026-12-21  
**Owner:** VISE Compatibility Agent  
**Status:** Preliminary review complete; provisionally approved for development; runtime certification pending.

## Scope and baseline

- Player baseline: [v0.3.4.11 R3](../../rydeme-partner/releases/v0.3.4.11-r3/). Check the latest main branch and release before starting work.
- Implementation branch: `develop`, subject to the project's current branching instructions.
- Target: GTA VI 1.0.2.1, Windows. Main README recommends VISE 0.9.5; older develop documentation references 0.9.1. Historical testing on 0.9.5 is recorded in the [Trello handoff](trello-agent-handoff.md). Verify the actual installed framework, helpers and native bindings before using new APIs.
- This is a technical feasibility handoff, not the master specification or a release authorization. The Planning Agent's approved specification governs scope; the UI Agent's approved design governs presentation. Reconcile conflicts before implementing. The original planning chat was not independently revalidated for this handoff; the feature list reflects the preceding compatibility assessment and may require reconciliation.
- No game execution, new API probes or source modifications were performed in this review.

## Compatibility matrix

**Compatible:** existing foundation or straightforward implementation; still requires integration testing. **Conditional:** requires a proof of concept, migration validation or live measurements. **Unsupported:** no supported approach identified.

| Feature | Assessment | Difficulty | Implementation notes |
| --- | --- | --- | --- |
| Vice Neon phone UI overhaul | Conditional | High | Recreate browser design using supported in-game rendering; verify scaling, navigation and frame cost. |
| Startup splash screen | Compatible | Low | Target 2–3 seconds; avoid blocking game execution. |
| Driver selection screen | Compatible | Low | Reuse profile foundation. |
| Settings before driver selection | Compatible | Low | Keep global settings separate from profile data. |
| Dedicated Ride Types page | Compatible | Medium | Approved UI name; avoid duplicating Home fuel and services shortcuts. |
| Service rebranding | Compatible | Low | Preserve internal IDs and historical receipt interpretation. |
| Comfort merger into RydeGo | Conditional | Medium | Define eligibility, dispatch weights, settings and receipt migration. |
| Booking HUD redesign | Compatible | Medium | Preserve booking state and input behavior. |
| Receipt redesign | Compatible | Medium | Existing receipt data; test long text. |
| Five-tier membership comparison | Compatible | Low | Reuse existing progression rules. |
| Driver benefit illustrations | Conditional | Medium | Verify texture support and caching. |
| Help Centre | Compatible | Low | Text and navigation. |
| First-run help | Compatible | Low | Skip confirmation; tutorial profile remains backlog. |
| Two customizable driver profiles | Compatible | Medium | Preserve profile isolation and existing data. |
| Custom driver names | Conditional | Medium | Verify supported keyboard input, length limits and cancellation. |
| Custom driver avatars | Conditional | Medium | Verify rendering, caching, cleanup and fallback icons. |
| In-game configuration manager | Compatible | Medium | Use supported persistent storage. |
| External INI configuration | Conditional | High | Do not assume unrestricted filesystem access or live INI parsing. |
| Developer mode toggle | Compatible | Low | Preserve separation from real payouts and progression. |
| Restore default settings | Compatible | Low | Do not erase career or receipts. |
| Career progression migration | Conditional | High | Preserve storage identity, profiles, settings and receipt history. |
| Corporate humour toggle | Compatible | Low | Configuration change. |
| Personal vehicle cards | Compatible | Low | Text-only; no vehicle images required. |
| Public ZIP distribution | Compatible | Low | Preserve current release process. |
| Private Python installer | Compatible | Low | Preserve managed development process. |
| Performance regression testing | Conditional | High | Measure in-game against identical baseline conditions. |

**Totals:** 18 compatible, 8 conditional, 0 unsupported identified, 26 assessed. These are feature-level feasibility judgments, not API certifications. The preceding short summary miscounted its 25 rows; this matrix also restores the settings-before-driver-selection item from the longer review.

## Service naming / migration

| Existing display name | Proposed new display name |
| --- | --- |
| Moto | RydeBike |
| Saver | RydeLite |
| Economy | RydeGo |
| Comfort | Merge into RydeGo |
| Economy XL | RydeXL |
| Premium | RydePlus |
| Premium XL | RydePlus XL |
| Executive | RydeBlack |

Confirm exact spelling and the Shared booking label against the current approved specification. Separate display labels from stable IDs. Do not silently drop historical Comfort data.

Existing membership thresholds: Bronze 0, Silver 10, Gold 30, Platinum 75, Diamond 150 completed rides. Do not change progression rules merely to redesign the UI.

## Validation gates

| ID | Owner | Required evidence | Status |
| --- | --- | --- | --- |
| VISE-001 | Compatibility / Development | Installed VISE version, game build, native/helper versions and supported rendering/input APIs. | Open |
| VISE-002 | UI / Development | In-game phone prototype: scaling, navigation, text, HUD, splash, textures and name input. | Open |
| VISE-003 | Development | Configuration persistence, restart behavior, defaults and supported external config approach; defer INI if unsupported. | Open |
| VISE-004 | Development / QA | Backup and migration fixture: old profiles, ratings, rides, settings, receipts and Comfort IDs survive upgrade; rollback documented. | Open |
| VISE-005 | Development / QA | Matched baseline vs candidate CPU/frame-time and script profiling: offline closed/open phone, awaiting booking, pickup, active ride, receipt and repeated navigation. | Open |
| VISE-006 | QA / Release | Clean install, upgrade, rollback, one complete ride and no duplicate payout; record exact build and logs. | Open |

### Constraints

- Browser mockup is a visual reference, not an importable in-game HTML app.
- Treat claims about VISE storage limits, profiler and keyboard/texture APIs as hypotheses until checked against the installed version and documentation. Use supported storage and avoid unrestricted `io` / `os` assumptions.
- Cache assets; avoid repeated texture loading, expensive natives or unnecessary log output per frame. Keep the existing ride lifecycle intact unless specifically approved.
- Existing cinematic-jump pickup crash and intermittent first-spawn hitch remain unresolved. Do not claim fixes or infer causation from a clean session. See [Trello handoff](trello-agent-handoff.md).
- Keep the broader NPC/CPU architecture overhaul, tutorial profile, expanded bookings, vehicle systems and wallet out of this v0.4 compatibility approval unless the master specification explicitly changes.

## Agent handoff status

| Agent | Status | Next action |
| --- | --- | --- |
| Planning | Scope reconciliation required | Compare matrix with latest approved master specification; confirm names and migration decisions. |
| UI | Design approved by project owner; in-game implementation pending | Provide approved visual and interaction reference; verify runtime rendering. |
| VISE Compatibility | Preliminary review complete | Reconcile framework versions; validate conditional items and record evidence. |
| Development | Provisionally ready | Pull latest baseline; implement confirmed scope on development branch; prototype conditional features first. |
| QA / Testing | Pending | Run validation gates; record exact versions, logs, results and rollback. |
| GitHub / Release | Documentation handoff only | No new release authorized; publish ZIP only after separate release approval and verification. |
| Trello | Sync pending | Read current cards and record provisional feasibility; do not mark untested features Done. |

## Instructions for subsequent agents

Read the latest master specification, this handoff, and the [Trello agent handoff](trello-agent-handoff.md) before working. Check the current branch and source code; do not assume this dated snapshot is newer than later approved decisions. Distinguish planning approval, technical feasibility, implementation, runtime verification and release publication. Record changes to validation status with a date, exact build, evidence and unresolved risks.

**Verdict:** proceed with compatible work and isolated prototypes; final runtime compatibility is not certified. No runtime or release status was changed by publishing this document.
