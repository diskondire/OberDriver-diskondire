# Six P0 fixes proposed for v0.5.5

[Independent review](README.md) · [Verification and payment matrix](develop-verification.md) · [Research register](../README.md)

**Status · Proposal complete, implementation and native acceptance pending.** This plan originated at dev.14 and was checked against [`develop` at 68e9c25612670279e050dd6ba8ca034f6a60628d](https://github.com/diskondire/RydeME-Partner/tree/68e9c25612670279e050dd6ba8ca034f6a60628d). The order, recovery format and retry budgets are recommendations. The owner’s current [workspace and isolation requirements](../../ai/master-specification.md#unified-developer-workspace) and [accepted audits](../../ai/MASTER-COORDINATION.md#optimization-audit--25-december-2026) continue to apply.

## Work order and dependencies

| Order | Work | Dependency |
| ---: | --- | --- |
| 1 | R02 · One cash submission | Verify host capability and include R03 capacity preflight. |
| 2 | R01 · Visible, current consent | Independent of payment changes. Coordinate with R03 before enabling resets. |
| 3 | R04 · Last wanted check | Use R02's single submission point and the existing incident owner. |
| 4 | R03 · Reconcile cash and progress | Start the storage design immediately. Integrate recovery after R02 and R04. |
| 5 | R06 · Passenger ownership | Can begin in parallel. Provide one identity and occupancy check for R05. |
| 6 | R05 · Intermediate exits | Use R06’s check and enforce remaining stops at the payment gate. |

First port each fault to the relevant stock suite and demonstrate failure against the unmodified build. Use fresh serialized stores, controllable read failures, a mock that can fail before or after writing, and distinct counters for requests and applied amounts. Include the actual phone, ride, Fare, settlement and journal modules at their respective boundaries. Keep the [observed matrix](settlement.csv) as historical evidence.

## R02 · Prevent a second payment request

**Change.** Price once, block reentry from the start of preparation and choose one destination before writing. Verify capacity and reserve the claim under R03. After R04, consume the right to submit before crossing the native boundary. Remove the wallet retry in [pay.luau L138–161](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/economy/pay.luau#L138-L161). No retry, top-up or switch of API following an uncertain mutation. Display Unconfirmed until reconciled. A wallet route requires positive evidence of eligibility before the first write. A zero balance or missing native cannot establish eligibility.

**API dependency.** Evaluate `_BANK_ROOM` and a single `_BANK_CREDIT` on each supported runner. The [host review](../vise/README.md) and [VISE luau-cookbook.md L1736–1779](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/docs/luau-cookbook.md#L1736-L1779) distinguish the amount accepted, possibly delayed posting and the ending balance returned by `_ADD_CASH`. Verify the exact account and purchase behavior. If reliable payment cannot be established, withhold that route and explain why.

**Offline.** Replace the bare-sentinel fallback expectation at [core.luau L95–108](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/tests/core.luau#L95-L108). Exercise all ten matrix outcomes, reentry, delayed booking, unknown eligibility and a verified wallet-only case. Require at most one positive cash call across APIs per ticket, zero on a preflight refusal and zero for Developer.

**Native.** On disposable normal profiles verify one eligible account increase equal to the fare, the other unchanged, a successful ordinary BuckMe purchase before reload and no extra credit on double Select or reload. A wallet-only case remains unverified until an eligible account is available.

## R01 · Bind reset to a visible choice

**Change.** Require a successfully displayed confirmation on the current bound phone after warm-up. A constant return value cannot prove target identity. Check the attached ID independently where supported and keep destructive actions disabled if visibility cannot be established. See [VISE hud-ui-camera-1.0.2.1.md L181](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/docs/re-shards/hud-ui-camera-1.0.2.1.md#L181) and [phone.luau L224–261](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/ui/phone.luau#L224-L261). Capture action, selected row, phone, profile, epoch, revision, save generation and paint sequence. Require a fresh press and revalidate before writing. Consume consent once. Invalidate on failed reads, close, load, focus or profile change and pending settlement. Restore Keep or Cancel and preserve Back.

**Offline.** Extend phone, focus, profile and lost-close cases with bind failure, wrong ID, four failed paints, held Select, target replacement, unknown generation and A → B while open. Expect zero writes until a newly painted and confirmed action, then exactly one intended reset. Include Jason deletion, Developer reset and all six driver transitions.

**Native.** Test keyboard and controller in bright and dim scenes. Interrupt a visible dialog, change saves and press Select once. Neither record may change. If load always closes the phone, retain the open-dialog case offline. Deliberately reset one disposable profile and verify the other profiles, cash and existing safety holds remain intact.

## R04 · Recheck wanted status at submission

**Change.** Separate a fresh clear, wanted or unknown sample from the incident transition in [career.luau L183–211](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/career/career.luau#L183-L211). After any wait or reservation, revalidate the job, cab, generation and roster. Sample last, in the same uninterrupted tick as payment. Route wanted through the existing sign-out and suspension handler once. Retry only an unknown read within a proposed two unpaused seconds at 150 ms intervals. On expiry interrupt without cash, invented heat or penalty. Keep background polling, mission priority, signed-out protection and Developer exemption.

**Offline.** In wanted, flow and stops, inject heat at 1, 50, 499 and 501 ms after a clean poll, including while reserving. Cover unknown → clear, unknown → wanted, pause, vehicle loss, cancellation and mission entry. Require zero credit and no completion review on interruption. Only a still-valid clear case may pay once.

**Native.** Compare a clean ride and one with stars present before the final decision. Verify one interruption, no credit, one shared hold after stars clear and manual sign-in. Heat while signed out must leave the next shift unaffected.

## R03 · Reconcile amounts and protect milestones

**Change.** Check integer headroom for the whole request before R02. Skip cash for a valid zero total. Keep accepted amount, posting, stats and history outcomes separate. A partial credit cannot justify full earnings. An unknown result cannot prove zero. Surface save failure even if money moved. See [pay.luau L185–207](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/economy/pay.luau#L185-L207) and [stats.luau L193–221](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/storage/stats.luau#L193-L221).

Reserve a bounded, versioned operation ID with account, profile revision, save scope, quote, reward periods and before/after counters before submission. Reject unsupported, full or unreadable storage. Persist phase changes and retain unresolved claims. On restart, an intent without conclusive outcome may already have paid. Never resubmit. Repair confirmed metadata once only when the original identity and counters match. Leave conflicting snapshots pending and block resets or further rewards that could erase the claim.

Preserve Lucia's story-save scope, Jason's cross-save record and Developer simulation. A generation counts loads. It cannot identify a save slot after restart. A successful story blob write alone cannot prove a durable game save. Reliable correlation and a recovery format require separate validation. See [profiles.luau L16–27](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/career/profiles.luau#L16-L27) and [VISE luau-cookbook.md L1810–1816](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/docs/luau-cookbook.md#L1810-L1816).

**Offline.** Request $63 with room for $0, $1, $62, $63 and $64. Vary capacity after preflight. Inject unrelated balance changes and fail each store independently. Restart after reservation, submission, confirmation, stats and history. Repeat the fourth-to-fifth ride transition. Require at most one submission and one milestone, with no false Completed receipt or replay after a receipt failure.

**Native.** Reconcile game accounts, daily and weekly progress, receipt, earnings and driver snapshot. Save, reload, take another job, change slot and return. Check both normal drivers and simulation isolation. Use a naturally near-cap save if available. Keep induced storage faults offline.

## R06 · Bound ordinary cleanup and retain authority

**Change.** Track world, acquisition identity, original cab and seat until safe disposition. Revalidate before each command at [fare.luau L1310–1379](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/passengers/fare.luau#L1310-L1379) and [cleanup.luau L55–106](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/passengers/cleanup.luau#L55-L106). A mismatched or stale identity gets no mutation. An unknown read permits observation only. Use occupied, outside and unknown outcomes. A matching model alone cannot establish authority. Keep ordinary and pilot owners distinct.

Proposed starting limits are three leave commands per exit including the foreground, at least three seconds apart in the original stationary cab. Back off background checks from 250 ms to four seconds by 60 seconds. Retain a compact unresolved record and reserve the seat. Release unrelated resources, bound admissions and explain blocked acquisition instead of evicting a live owner.

**Offline.** Decouple seat state from leave requests. Simulate paid and unpaid riders, thrown reads, handle reuse, a model change, another vehicle, disappearance, reentry, reload and unload. Require no mutation after identity loss, no handoff while occupied or uncertain, and bounded work after 660 s.

**Native.** Obstruct a Solo and multi-rider exit, then stop safely and clear it. Cancel with riders aboard. Verify command spacing, seat exclusion, cleanup counts before and after, no unrelated actor changes and no old-world commands following reload.

## R05 · Commit an intermediate drop only after proven exit

**Change.** Align [ride.luau L945](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/rides/ride.luau#L945) with the build-specific signature in [VISE natives-verified-1.0.2.1.md L279–281](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/docs/natives-verified-1.0.2.1.md#L279-L281), verifying flags for current occupants. Use R06 to distinguish absence from a failed read. Freeze GPS, stop ID, roster and pending count while uncertain. Preserve the 150 ms sampling interval, ten-second timeout, speed and distance checks. Recheck remaining riders and distinct seats. Advance once after a proven departure. Ignore stale callbacks. On loss or timeout interrupt without credit.

**Offline.** Extend stops, chains, group and party. Separate leave, release and physical vacancy. Test signature and flags, false vehicle plus thrown seat reads, swaps, delayed exit, duplicate callbacks, missing survivors and timeout across two and three drops. Require zero progress during uncertainty and one credit, receipt and review at a valid final stop.

**Native.** Block the first Group and RydePool exit. Clear one obstruction before timeout and allow another to time out. Compare seats, route guidance and roster. Only the recovered route may pay, once at its final stop. Include a shared final drop and an unchanged pilot control.

## Combined acceptance

Combine stale confirmation with a pending payout and a save change. Add heat during an intermediate exit. Restart with a blocked rider after confirmed cash and failed stats. Verify Developer → Lucia → Jason with a shared hold. Include clean Solo, Group, RydePool, partial boarding and pilot controls.

Run the [three complete configurations and rendering checks](develop-verification.md#offline-verification) plus new regressions. Review intentional trace changes individually. Native work requires separate authorization and expendable backed-up saves. Stop paid testing on any uncertain credit, wrong-profile change or loss of actor authority. Record unexercised conditions as unverified. P1 and P2 findings remain separately tracked.
