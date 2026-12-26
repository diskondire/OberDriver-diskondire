# RydeME Partner research register

**26 December 2026** · [Documentation index](../README.md) · [Agent entry point](../ai/README.md) · [Raw register for chat](https://raw.githubusercontent.com/diskondire/RydeME-Partner/develop/docs/research/README.md)

Choose a report below for its methods, results, evidence limits and decisions. The **raw** links open plain Markdown for use in chat. Follow the report's relative links within the same public folder. The [publication workflow](CONTRIBUTING.md) explains how to submit new evidence.

## Source checkpoints

- **D14** · Common study baseline, former branch `testing/v0.5.5-dev.14`, preserved as `v0.5.5-dev.14` at [`975a1103502b9b006243120f53b14f5d8d2e96c8`](https://github.com/diskondire/RydeME-Partner/tree/975a1103502b9b006243120f53b14f5d8d2e96c8).
- **Develop** · Independent verification and diagnostics used `develop` at [`68e9c25612670279e050dd6ba8ca034f6a60628d`](https://github.com/diskondire/RydeME-Partner/tree/68e9c25612670279e050dd6ba8ca034f6a60628d). The production tree matched D14. Individual reports identify other baselines, host versions and unpublished experimental revisions.
- **Strict follow-up** · The later [`develop` commit `8e61331fc873a9ca0f3786214690d6279507cf2a`](https://github.com/diskondire/RydeME-Partner/commit/8e61331fc873a9ca0f3786214690d6279507cf2a) contains the same `rydeme-partner` tree as the experimental revision in the [Strict comparison](npc-wardrobe/strict-follow-up.md). This gives readers a public source for the revised selector. Offline strong fit rose from 77.99% to 83.45% while long-session repeats rose from 38.89% to 41.92%. The earlier independent verification covers the pre-change package. Native acceptance remains open.
- **History** · [Initial publication](https://github.com/diskondire/RydeME-Partner/commit/9aecd6b5ad5194dabc31faaf371e869168dc9344) and [register before the folder migration](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/docs/research/README.md). Use `develop` for current work.

## How to use the evidence

Completion describes the research assignment. Product scope follows the [owner's roadmap at D14](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/ROADMAP.md) and [specification at D14](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/docs/ai/master-specification.md). Check for later decisions before implementation. No recommendation, numeric proposal or test threshold here grants approval to change gameplay, publish a release or close a tracker item.

## Assignments and findings

| Report and assignment | Target · source | Status | Summary and confirmed findings | Open question | Recommended next action |
| --- | --- | --- | --- | --- | --- |
| [Independent implementation review](technical-review/README.md) ([raw](https://raw.githubusercontent.com/diskondire/RydeME-Partner/develop/docs/research/technical-review/README.md)) · Technical review | v0.5.5 · D14 + Develop | Offline verification and P0 proposal complete · Six priority risks open | All 28 observations reproduced on Develop. One simulated settlement made two payments. All 30 ticket reuse attempts failed. | Can a native credit succeed with an ambiguous response? | Review the [P0 plan](technical-review/p0-plan.md) and verify actual balance changes and save ownership. |
| [Career & Progression](career-progression/README.md) ([raw](https://raw.githubusercontent.com/diskondire/RydeME-Partner/develop/docs/research/career-progression/README.md)) · Career integration | v0.5.6 · D14 | Offline comparison complete · Benefits under review | In [21-day simulations](career-progression/balance.md), daily allowances raised High Priority offers from 6.85% to 32.97% versus weekly and earnings per minute by 0.33%. | Do players cancel more often when protected? | Agree on the reset period, scope and timing before changing offers. |
| [Existing membership system](membership/README.md) ([raw](https://raw.githubusercontent.com/diskondire/RydeME-Partner/develop/docs/research/membership/README.md)) · Membership audit | v0.5.6 · D14 | Matched daily and weekly simulations complete · Decision open | [Combined limits](membership/periods.md) protected 96.24% of routine and 25.65% of frequent Diamond cancellations, versus 97.61% and 57.06% with daily limits alone. | Is the loss of Silver and Gold flexibility acceptable? | Check forward-only resets, profile isolation and real pickup delays. |
| [Contextual terminology](terminology/README.md) ([raw](https://raw.githubusercontent.com/diskondire/RydeME-Partner/develop/docs/research/terminology/README.md)) · Service and journey wording review | v0.5.6 · D14 | Source trace available · Native review partial | [Seven surfaces](terminology/surfaces.md) use different fields. Booking help and first-use guidance disagree on pickup counts. | What fits and remains clear across rendered screens? | Capture the same booking on each surface and review proposed wording. |
| [VISE capability research](vise/README.md) ([raw](https://raw.githubusercontent.com/diskondire/RydeME-Partner/develop/docs/research/vise/README.md)) · Compatibility audit | v0.5.5–v0.9.1 · D14 | [Offline payout tests](vise/offline-payouts.md) complete · Native checks open | Both unguarded paths doubled a $63 credit in a simulated fault. The guarded prototype still failed 14 of 504 trials. | Can the host distinguish an unrelated deposit and detect a lost checkpoint? | Resolve the four failure cases before testing actual spendability. |
| [Taxi Operations](taxi/README.md) ([raw](https://raw.githubusercontent.com/diskondire/RydeME-Partner/develop/docs/research/taxi/README.md)) · RydeTaxi feasibility | v0.6.0 · D14 | [v1.0.0 review](taxi/vise-1.0.0.md) complete · Native checks open | The tagged source adds both lookups. All 38 catalogue controls matched. The first packaging attempt failed. | Can cancellation preserve ownership through delayed creation? | Test vehicle identification and exact actor identity separately. |
| [Shuttle Services](shuttle/README.md) ([raw](https://raw.githubusercontent.com/diskondire/RydeME-Partner/develop/docs/research/shuttle/README.md)) · RydeVan and RydeBus feasibility | v0.6.1 · D14 | Study and offline replay complete · Native checks open | Five parked riders seated. Seats 5 and 6 failed. A modeled six-rider bus earned $18.04 per active minute against $20.97 for XL Group. | Can riders complete the journey and exit normally? | Validate four then five on Shuttle. Test [return matching](shuttle/economics.md) separately. |
| [Dynamic Demand](dynamic-demand/README.md) ([raw](https://raw.githubusercontent.com/diskondire/RydeME-Partner/develop/docs/research/dynamic-demand/README.md)) · Dispatch simulation | v0.7.0 · D14 | Simulation complete · [Phased plan](dynamic-demand/proposal.md) proposed | Balanced shortened mean pickup by 12.48% on the grid. Seven protected searches missed Standard. | Do the gains hold on real roads with moving drivers? | Compare Balanced, Static and Current at unchanged fares and waits. |
| [NPC contextual intelligence and wardrobe](npc-wardrobe/README.md) ([raw](https://raw.githubusercontent.com/diskondire/RydeME-Partner/develop/docs/research/npc-wardrobe/README.md)) · Passenger and wardrobe research | v0.5.5 · D14 + Strict follow-up | [Five-purpose native spot checks](npc-wardrobe/strict-follow-up.md#native-strict-checks-across-five-purposes) passed · Acceptance open | Seven bookings include the first commute. Ten riders boarded, nine matched in transit and one lacked a sample. No completed fare was observed. | Can riders complete a trip and exit safely? The last Nightlife outcome is unknown. | Verify settlement and cleanup, revisit ten failed Business Group searches and check long-session repeats. |

## Supporting evidence and open work

- [Taxi host follow-up](taxi/vise-1.0.0.md) reviewed `develop` at [`6243d44392f4acef898bfde18929cde5afd1fdaf`](https://github.com/diskondire/RydeME-Partner/tree/6243d44392f4acef898bfde18929cde5afd1fdaf) and the VISE v1.0.0 tag. D14 remains the original baseline.

- [Independent develop verification](technical-review/develop-verification.md) covers all 21 findings, [ten payment outcomes](technical-review/settlement.csv) and the [offline probe](technical-review/settlement.mjs). [Developer diagnostics](technical-review/diagnostics-feasibility.md) completed Phase 0 with a mock bridge. Phase 1 planning is complete against [`develop` at `3502578c1b884ab73e6f14a4d9c59ff6e5b0fc1d`](https://github.com/diskondire/RydeME-Partner/commit/3502578c1b884ab73e6f14a4d9c59ff6e5b0fc1d). Implementation is on hold. Native DevBridge control, focus, cancellation and cleanup remain unverified.
- [Historical passenger screening](npc-wardrobe/historical-screening.md) explains the change from 523 shortlisted pairs to 521 in the trial. A readback, an observed journey and a simulated match answer different questions.
- Career compared the same allowances per day and per week. The [first membership study](membership/daily-simulation.md) tested different daily limits and a dedicated decline. The [matched comparison](membership/periods.md) added weekly budgets and combined limits. Their coverage rates use different populations and assumptions. The owner approved a shared benefits calculation and renderer. The proposed allowances remain open.
- The [Taxi reload review](taxi/vise-1.0.0.md) found a risk of losing a pending passenger request during handoff. The [moving-driver demand study](dynamic-demand/proposal.md) is still underway.
- [Membership reset periods](membership/periods.md) and [VISE payout fault tests](vise/offline-payouts.md) used [`develop` at `6872c28116b78c23337abf8daf023da16b013fd8`](https://github.com/diskondire/RydeME-Partner/tree/6872c28116b78c23337abf8daf023da16b013fd8). Their selected offline cases cannot establish real player behavior or native failure rates.

## Reproduce the published comparisons

Open the method for the command, assumptions and expected results. The checks run offline, outside the production package. A successful check applies only to the scope in the last column.

| Method | Public inputs or expected results | Standalone check | What it verifies |
| --- | --- | --- | --- |
| [Taxi controls](taxi/compatibility.md) | [Vehicle controls](taxi/vehicle-controls.csv) | [Python](taxi/check_controls.py) | Compares two pinned public catalogues against 38 variants. Requires local copies of the linked catalogues. |
| [Shuttle economics](shuttle/economics.md) | [Comparisons](shuttle/comparison.csv) · [Sensitivity](shuttle/sensitivity.csv) | [Python](shuttle/replay.py) | Replays 62 comparisons and 26 sensitivity cases with the published seed. |
| [Dynamic Demand](dynamic-demand/README.md) | [Grid results](dynamic-demand/aggregates.csv) | [Python](dynamic-demand/compare.py) | Recalculates seven policy and detour rows, including failed searches. |
| [Technical verification](technical-review/develop-verification.md#reproduce-the-offline-matrix) | [Settlement outcomes](technical-review/settlement.csv) | [Node](technical-review/settlement.mjs) | Compares ten controlled cases against the reviewed Luau package and its mocks. |
| [VISE](vise/README.md) | [Capability counts](vise/capabilities.csv) | [Python](vise/summarize.py) | Checks evidence and confidence counts for 63 assessments. |
| [NPC Strict](npc-wardrobe/strict-follow-up.md) | [Selection counts](npc-wardrobe/strict-counts.csv) | [Python](npc-wardrobe/check_strict.py) | Recomputes rates across paired schedules, keeping the longer replay separate. |
| [Career balance](career-progression/balance.md) | [Policy comparisons](career-progression/balance.csv) · [Purpose choices](career-progression/purposes.csv) | [Python](career-progression/check_balance.py) | Checks published rates and calculates expected protection under independent cancellation decisions. |
| [VISE payout cases](vise/offline-payouts.md) | [Case counts](vise/payout-cases.csv) | [Python](vise/check_payouts.py) | Checks three payment paths across 16 mock cases, excluding the repeat run. |
| [Membership reset periods](membership/periods.md) | [Matched results](membership/periods.csv) | [Python](membership/limits.py) | Checks 75 published comparisons, including cancellation coverage and progression. |
| [Membership](membership/daily-simulation.md) | [Daily results](membership/daily.csv) | [Python](membership/compare.py) | Recalculates pay, coverage and comparisons from the daily study. |

## Work in progress at the publication checkpoint

The [earlier status snapshot](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/docs/research/README.md#work-in-progress-at-the-publication-checkpoint) records which investigations were underway before migration. See the table above for current status.

## Reading across assignments

- **Technical Advisor and development** can start with [payment and ownership risks](technical-review/README.md) and [host support](vise/README.md). Both transport studies depend on those checks.
- **Planning** can compare [current tier rules](membership/README.md) with [the accepted preview architecture](career-progression/README.md). The demand and shuttle models use different denominators. A quoted fare per offer cannot be compared directly with net earnings per minute.
- **UI** can use [the terminology review](terminology/README.md) to separate service eligibility, party arrangement and trip purpose. A technically valid label can still be confusing.
- **Trello** can link the relevant report and carry forward its open checks. Keep research completion separate from native acceptance and owner approval.
- **ChatGPT and future Codex sessions** can use the public register URL and follow relative links on GitHub. Cite the report, source SHA and evidence type when summarizing a result. Use the matching snapshot when checking a claim.

## Shared coordination notice

Fetch and verify `develop` before new work. Preserve ongoing runs and historical findings. Each assignment owns its topic folder in an isolated worktree. Hand the reviewed commit and proposed row to the publication coordinator. The coordinator integrates one contribution at a time, updates this register and shared references, and verifies CI and public access. Follow the [research publication workflow](CONTRIBUTING.md).

Keep raw exports, private test configurations, logs, local paths, personal data, credentials and game assets out of the public record. Use aggregate results and public source links. See [Master Coordination](../ai/MASTER-COORDINATION.md) for responsibilities and handoff standards.
