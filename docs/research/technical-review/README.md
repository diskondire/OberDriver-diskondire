# Independent implementation review

[Research register](../README.md) · Technical review · **v0.5.5** · Review, offline verification and proposed P0 plan complete

**Career handoff · v0.5.6** · [`develop` at 76f70b7ee7ae7bef952d06c05c9f5f1484f00f89](https://github.com/diskondire/RydeME-Partner/tree/76f70b7ee7ae7bef952d06c05c9f5f1484f00f89) · 26 December 2026

Use the [shared acceptance matrix](career-acceptance.md) for Career, Membership, Technical Review and VISE responsibilities. A bank result of `-1` cannot prove that the bank refused the credit before writing. Keep a single R19 receipt correction and separate regression cases for missed and repeated rewards under R03. The next decision concerns how to handle unresolved awards. The [six fixes and native checklist](p0-native.md) supersede the baseline status below. Native acceptance remains open.

**Consolidation verification** · [`develop` at 68e9c25612670279e050dd6ba8ca034f6a60628d](https://github.com/diskondire/RydeME-Partner/tree/68e9c25612670279e050dd6ba8ca034f6a60628d) · 26 December 2026

At this checkpoint the development package matched dev.14 exactly. All 195 suite executions and 33 passenger trace comparisons passed across three configurations. The independent probes reproduced all 28 earlier observations. The 21 findings remain open, including six recommended release blockers. No new runtime regression was found in consolidation.

A full simulated Solo ride requested $52 from the wallet after the bank had applied $52 and returned `-1`. The career recorded $52. All attempts to reuse the ticket failed. This confirms the second request under a controlled bank response. A duplicate credit in gameplay remains unverified.

- [Independent develop verification](develop-verification.md) covers branch retention, test results, rendering limits, all 21 findings and outstanding native checks.
- [P0 implementation plan](p0-plan.md) sets out proposed dependencies, corrections, regression tests and native acceptance for each blocker. This historical proposal predates the development fixes.
- [Offline payment probe](settlement.mjs) and [ten expected outcomes](settlement.csv) reproduce the baseline using only tracked fixtures and the existing test dependency. See [usage and limits](develop-verification.md#reproduce-the-offline-matrix).

## Original review baseline

RydeME source · `testing/v0.5.5-dev.14` at [`975a1103502b9b006243120f53b14f5d8d2e96c8`](https://github.com/diskondire/RydeME-Partner/tree/975a1103502b9b006243120f53b14f5d8d2e96c8) · 26 December 2026

**Review recommendation.** Resolve the six highest-priority risks before integrating this development line. A ticket guard rejected repeat completion in the tests. The payment concern arises inside a single attempt and can also affect later jobs after failed persistence.

## Confirmed source findings and offline reproductions

The review followed the [entry loop](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rdyeme_partner.luau#L296-L430) across input, dispatch, payment and passenger cleanup. The portable baseline passed 65 suites and 11 recorded passenger traces. A separate harness reproduced 28 observations, including controls and timing samples. The reviewer grouped them into 21 findings. The priority labels are the reviewer's assessment.

| P0 finding and source | Controlled fixture and observation | Proposed check or correction |
| --- | --- | --- |
| R01 · [Reset confirmation](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/ui/screen.luau#L1574-L1594) | Fail four display frames before confirming, or change the save while the dialog is open. One run cleared unseen progress. Another cleared the newly loaded record. | Bind confirmation to a successfully displayed action, selected profile and save generation. Invalidate on change. |
| R02 · [Payment fallback](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/economy/pay.luau#L138-L161) | Have the mock bank apply $63 and then return `-1`. The wallet path attempted another $63 while the ledger recorded $63. | Choose one destination first. Permit at most one positive cash request and preserve uncertain outcomes without replay. |
| R03 · [Totals and persistence](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/storage/stats.luau#L193-L221) | Start $1 below the cap. The balance grew by $1 while the ledger booked $63. Separately, fail a milestone save and reload. Two different jobs earned the same $100 daily bonus. | Check credited delta and protect progress when saving fails. |
| R04 · [Wanted sampling](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/career/career.luau#L183-L211) | Raise wanted status 50 ms after a clean sample and finish before the next poll. One credit preceded detection. | Revalidate immediately before [settlement](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/rides/ride.luau#L1682-L1713). |
| R05 · [Pool drop](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/rides/ride.luau#L935-L977) | Inject an unreadable occupancy check at the first of two drops. The route advanced and later paid with that rider still seated. | Separate unknown occupancy from confirmed exit. |
| R06 · [Exit processing](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/passengers/fare.luau#L1310-L1379) | Test a changed actor identity, unreadable vehicle state and a blocked exit. Separate runs mutated a changed actor, handed off an occupied rider or retained a worker for 660 s. | Check authority before each action and define a bounded recovery path. |

## Further findings

- **P1 · R07–R10.** A cold [planner](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/locations/pick.luau#L655-L699) outage persisted through recovery. Delayed first save identity stranded an active booking. A decline overwrote an unsupported profile record. Failed reset compensation could hide retained history.
- **P1 · R11–R14.** A partial receipt write stopped later persistence. Solo acquisition still waited after 300 s and 150 lookups. An unreadable health check allowed settlement. An unsuccessful outfit release lost its tracking record.
- **P2 · R15–R21.** Missing waypoints could pass, planning advanced while paused, and a 30 s remaining hold returned as 120 s after a Developer restart. Expired location entries increased lookup cost. A $52 gross could display as $57 after deductions. Selection could go stale. A 600-tick mock counted 3,602 idle and 8,876 driving calls. These counts measure calls only.

## Reproduction and limits

Use the [portable runner](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/tests/context/run.mjs) and [mock host](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/tests/mock.luau) with tracked defaults. Reset fixture state between faults. Run a clean control and one changed condition per case. Compare displayed state, write attempts, actual deltas, saved values after reload and actor identity through cleanup. Never run destructive fault cases against player data.

**Native gameplay evidence.** No new gameplay session. The [dev.14 record](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/docs/testing/0.5.5-dev14.md) describes separate acceptance work. These fixtures establish reachable code paths without measuring field frequency or identifying the build that introduced them.

**Hypotheses and unverified APIs.** A real double credit requires a bank call that takes effect before returning an ambiguous failure. Host error timing, handle reuse and the cost of real frame calls remain unmeasured. See [VISE](../vise/README.md) for a separate purchase-compatibility concern.

**Owner-approved decisions.** The [existing Group placement acceptance](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/docs/testing/0.5.5-dev10-wardrobe.md#L93-L105) stands. The suggested hold, priorities and fixes have no approval recorded here.

## Related research

[Developer diagnostics feasibility](diagnostics-feasibility.md) covers mock bridge checks, historical pickup evidence and open native tests. Implementation is on hold.
