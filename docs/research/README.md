# RydeME Partner research register

**26 December 2026** · [Documentation index](../README.md) · [Agent entry point](../ai/README.md) · [Raw register for chat](https://raw.githubusercontent.com/diskondire/RydeME-Partner/develop/docs/research/README.md)

Start with the question you need to answer. Each title opens a public report with findings, methods, limits and decision status. These summaries stand on their own. Exact replay of private experiments may require inputs that are intentionally withheld.

**D14** is the common source for all nine entries. It refers to RydeME Partner `testing/v0.5.5-dev.14` at [`975a1103502b9b006243120f53b14f5d8d2e96c8`](https://github.com/diskondire/RydeME-Partner/tree/975a1103502b9b006243120f53b14f5d8d2e96c8). This is the code studied. The maintained register and all research reports live on `develop`. The [initial publication](https://github.com/diskondire/RydeME-Partner/commit/9aecd6b5ad5194dabc31faaf371e869168dc9344) is a historical snapshot. The reports identify earlier tests, other host versions and the original Perks baseline separately. Terminology uses D14 as the source of the available partial evidence.

## How to use the evidence

Completion describes the research assignment. Product scope follows the [owner's roadmap at D14](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/ROADMAP.md) and [specification at D14](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/docs/ai/master-specification.md). Check for later decisions before implementation. No recommendation, numeric proposal or test threshold here grants approval to change gameplay, publish a release or close a tracker item.

## Assignments and findings

| Report and assignment | Target · source | Status | Summary and confirmed findings | Open question | Recommended next action |
| --- | --- | --- | --- | --- | --- |
| [Independent implementation review](technical-review/README.md) · Technical review | v0.5.5 · D14 | Review complete · P0 plan in progress | Review save, cash and rider safeguards before integration. Offline probes reproduced a stale reset and two credit attempts inside one settlement. | Can the host apply a credit and still return an ambiguous result? | Reproduce with controlled save changes and observe the actual balance delta. |
| [Career & Progression](career-progression/README.md) · Career integration | v0.5.6 · D14 | Study complete · proposal under discussion | Use one calculation for Career and Developer. A simulated driver can progress beyond the tier selected in setup. | When should a new entitlement apply to an existing offer? | Agree on timing, locks and screens before adding actions. |
| [Existing membership system](membership/README.md) · Membership audit | v0.5.6 · D14 | Audit complete · simulation in progress | Ride count determines the badge. Rating can restrict trips at ride ten. Diamond adds no further gameplay benefit over Platinum. | Can cancellation relief survive reloads without affecting other drivers? | Review the current ladder and proposed protections separately. |
| [Contextual terminology](terminology/README.md) · Service and journey wording review | v0.5.6 · D14 | Partial · cross-screen review open | A service, party type and journey purpose answer different questions. The route can turn Hospitality into a specific transfer label. | Which phrases actually reach each player-facing surface? | Complete the exposure matrix and seek approval for copy. |
| [VISE capability research](vise/README.md) · Compatibility audit | v0.5.5–v0.9.1 · D14 | Audit complete · payout research in progress | Release and development builds share a game map but expose different helpers. Of 44 cited host built-ins, 24 appeared only on upstream main. | Does a normal purchase work after a fare on the target host? | Compare payment paths on isolated saves before expanding the economy. |
| [Taxi Operations](taxi/README.md) · RydeTaxi feasibility | v0.6.0 · D14 | Host review complete · native tests open | App offers and street hails can share one booking design. VISE 0.9.10 lacks a verified request-to-actor link. | Which released host preserves actor identity through cancellation? | Test vehicle controls and actor identity before combining channels. |
| [Shuttle Services](shuttle/README.md) · RydeVan and RydeBus feasibility | v0.6.1 · D14 | Study complete · native trials pending | Five riders occupied a parked Shuttle. Seats 5 and 6 failed. Empty returns materially reduced simulated earnings. | Can six distinct riders finish a full transfer with natural exits? | Validate four then five on Shuttle and survey Rental Bus separately. |
| [Dynamic Demand](dynamic-demand/README.md) · Dispatch simulation | v0.7.0 · D14 | Simulation complete · phased plan proposed | Balanced shortened mean pickup by 12.48% on the grid. Seven protected searches missed Standard. | Will the gains survive real roads and moving drivers? | Compare Balanced with Static on measured routes before changing fares. |
| [NPC contextual intelligence and wardrobe](npc-wardrobe/README.md) · Passenger and wardrobe research | v0.5.5 · D14 | Audit complete · Strict follow-up in progress | Long sessions changed wardrobe exposure. Of 521 trial pairs, 410 had exact historical readback and 39 had a documented complete journey and cleanup. | Does suitable clothing remain visible through entry, travel and dismissal? | Review equipment and missing evidence first, keeping the trial isolated. |

## Work in progress at the publication checkpoint

**Status as of 26 December 2026, 00:45 UTC**

The independent reviewer is preparing the plan for the six P0 findings. Membership research is comparing cancellation policies, earnings and Diamond balance offline. VISE research is comparing direct balance writes with transaction credit. The demand follow-up covers implementation phases, preferences, alerts and frame cost. Passenger research is testing a Strict-only change against the same schedule. These follow-ups remain open in this snapshot.

## Reading across assignments

- **Technical Advisor and development** can start with [payment and ownership risks](technical-review/README.md) and [host support](vise/README.md). Both transport studies depend on those checks.
- **Planning** can compare [current tier rules](membership/README.md) with [the accepted preview architecture](career-progression/README.md). The demand and shuttle models use different denominators. A quoted fare per offer cannot be compared directly with net earnings per minute.
- **UI** can use [the terminology review](terminology/README.md) to separate service eligibility, party arrangement and trip purpose. A technically valid label can still be confusing.
- **Trello** can link the relevant report and carry forward its open checks. Keep research completion separate from native acceptance and owner approval.
- **ChatGPT and future Codex sessions** can use the public register URL and follow relative links on GitHub. Cite the report, source SHA and evidence type when summarizing a result. Use the matching snapshot when checking a claim.

## Shared coordination notice

Use `develop` by default. Record the actual source branch, tag and SHA for each new study. Keep retired testing names only as historical provenance. Continue work already in progress. At the next normal handoff, update the relevant report and its row together. Preserve earlier negative results and identify what changed, the source branch and exact commit, game and host versions, method, sample, limitations, next action and any explicit approval reference. Add new trials as dated evidence. Avoid rerunning completed studies solely for documentation.

Keep raw exports, private test configurations, logs, local paths, personal data, credentials and game assets out of the public record. Use aggregate results and public source links. See [Master Coordination](../ai/MASTER-COORDINATION.md) for responsibilities and handoff standards.
