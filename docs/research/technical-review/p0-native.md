# v0.5.5 test build on VISE 1.0.0

[Research register](../README.md) · [Original P0 plan](p0-plan.md) · [Source on develop](https://github.com/diskondire/RydeME-Partner/commit/a4ad6c6e0dc87d84b2b768451a0d78c80b3eb65a)

The owner authorized the six fixes on develop. Native acceptance and release approval remain open. The [baseline verification](develop-verification.md) remains historical evidence.

## Native checklist

Use a backed-up test save. Confirm VISE 1.0.0 at startup. Record driver, slot and initial balances. Stop on missing progress or an ambiguous payment. Preserve the records and never replay the credit.

| Gate | Implemented behavior | In-game test |
|---|---|---|
| R02 | Single bank submission. No wallet retry after a fault or negative result. | Complete a clean Solo trip. Compare bank delta, unchanged wallet, one receipt, earnings and rating. Check an early story save separately. Unavailable capacity can prevent payment. |
| R03 | Verify capacity, reserve the claim, check the exact balance delta and checkpoint the outcome. An unresolved claim blocks that driver's payments and resets. | Test daily and weekly milestones once each, save and reload, take another job, switch slots and return. Check Lucia, Jason and Developer isolation. Use a naturally near-cap save if available. |
| R04 | Fresh wanted sample after reservation. An unavailable sample interrupts immediately. | Compare a clean completion with stars just before arrival. Expect no credit or rating penalty, one suspension and manual sign-in after cooldown. |
| R05 | Confirm departure and remaining seats before moving to the next drop. | Run Group and Pool with multiple stops. Check blocked exits, reentry and cancellation. No advance during uncertainty or payment before the final stop. |
| R06 | Track passenger identity and bound cleanup. | Observe paid and cancelled riders after leaving, moving away, returning, and reloading. Check mission characters and unrelated occupants remain untouched. A release request cannot prove deletion. |
| R01 | Confirm the same visible target, driver and save after input release. | Test Enter and controller A held through opening, close and reopen, and change saves. Try intentional reset last on throwaway records only. |

## Offline evidence and limits

The default, 270-look and Stage C configurations each passed 67 suites and 11 passenger traces. All original trace events from 094c036 were retained in order. New rows cover identity, seating and zero-delta balance reads. Run `node tests/context/run.mjs` with `RYDE_TRACE=verify` from the package. Private wardrobe fixtures remain local.

The [settlement tests](../../../rydeme-partner/tests/settlement.luau) simulate partial credit, lost responses, unrelated balance changes, reentry and capacity boundaries. [Storage tests](../../../rydeme-partner/tests/context/storage051.luau) exercise failed checkpoints and restarts. A readback cannot establish durable game-save persistence. A load generation cannot identify the same slot across restarts. Uncertain claims require reconciliation. No automated cash retry or unverified metadata repair is provided.

Native account behavior, seat timing and deletion remain unverified. The [VISE source](https://github.com/letilav0/VISE/blob/2b9fe256656ad8b2752f85c5bf0b99f29e49bbb2/core/src/cash.cpp) informs the checks. Offline mocks cannot confirm in-game outcomes.
