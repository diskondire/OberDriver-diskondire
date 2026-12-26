# Independent develop verification

[Research register](../README.md) · [Independent review](README.md) · [P0 plan](p0-plan.md) · **v0.5.5** · 26 December 2026

**Reviewed baseline** · [`develop` at 68e9c25612670279e050dd6ba8ca034f6a60628d](https://github.com/diskondire/RydeME-Partner/tree/68e9c25612670279e050dd6ba8ca034f6a60628d) · [Offline CI passed](https://github.com/diskondire/RydeME-Partner/actions/runs/51873661614)

**Assessment.** Consolidation retained the reviewed development package. The three offline configurations passed. All 28 independent observations reproduced. All six previously reported release blockers remain reproducible under controlled conditions. Of 21 previous findings, none was resolved and none was newly introduced by consolidation. Some of the observations are controls or performance measurements. Hold stable integration pending fixes and native acceptance. This is an independent recommendation. The owner’s branch decision, closed optimization audit and Session 50 Group spawning acceptance stand. No release authority is implied.

## Baseline and change retention

Fetched the exact remote ref, verified only `develop` and `main` remained, and used a clean detached worktree. Checked successive commit ancestry and matched the annotated remote tags and their peeled commits to the [checkpoint record](../../ai/MASTER-COORDINATION.md#branches-and-checkpoints).

| Checkpoint | Verification |
| --- | --- |
| [dev.5](https://github.com/diskondire/RydeME-Partner/commit/50f866fdaf746f045bfae498f021095b4b723fb2) | Ancestor of the reviewed commit. Passenger classification and vehicle database files match dev.5. The payment module also has the same Git blob. |
| dev.6–9 | No separate runtime checkpoints found. The immediate successor [e4aad3b](https://github.com/diskondire/RydeME-Partner/commit/e4aad3b128cf1943df13762f079bf89af0789af6) changed the version from dev.5 to dev.10. No separate acceptance is inferred. See the [changelog](../../../CHANGELOG.md). |
| dev.10–14 | In order, `f45f4c9`, `0a17a56`, `7b89288`, `4eabd4c` and `975a110` are ancestors. The pilot and Group controls, wanted correction, workspace, contrast changes and profile transitions remain in source. The unified workspace supersedes the standalone Tools route. |
| dev.14 → develop | Two commits, 21 changed Markdown files. The entire `rydeme-partner` tree is identical at both endpoints, Git tree `6c9291b9254ce52956797c0c1b2c5e2071770e6a`. The CI workflow is unchanged. |

## Offline verification

Used Node 24.18.0 and lockfile-pinned `luau-web` 1.5.1. Ran the complete [test runner](../../../rydeme-partner/tests/context/run.mjs) in three independent processes, with `RYDE_TRACE=verify` and one configuration per process. The selector changes the wardrobe fixture. Shared suites overlap across runs. The totals below count executions.

| Configuration | Compiled | Suites | Matched traces | Wardrobe checks and simulated readbacks |
| --- | ---: | ---: | ---: | --- |
| Portable defaults | 69 | 65/65 | 11/11 | Portable controls |
| Original 270 | 69 | 65/65 | 11/11 | 12,787 checks, 3,591 readbacks |
| Expansion C, 521 | 69 | 65/65 | 11/11 | 17,882 checks, 5,097 readbacks |

All 33 trace digests also matched the recorded dev.14 baseline. No assertion or trace reference was changed for this verification. The two extended runs require private inputs. Keep those inputs local. The runner verified all 195 suite executions and 33 trace comparisons.

- **Developer and profiles.** The suites exercised all six directed driver switches, first paint, Overview, Scenario, Driver, Runtime, global tabs, Review, choice sheets, Back, locked states, pending close and explicit offer acceptance. The portable run reported 97 Home, 555 focus, 53 navigation, 295 phone, 503 profile, 38 wanted and 28 legacy safety checks. Normal totals, shared holds, separate booking choices and simulation-only earnings passed the exercised controls. The exceptions below still apply.
- **Inventory and documentation.** The baseline contained 519 tracked files. Its 82 managed files comprised 69 Luau files, 11 pictures and two font notices. Source inventory, three package-map tests, 18 wardrobe tests, synthetic selection, driver reporting and six installer-independent foundation cases passed. The pre-report checker covered 72 Markdown files and 640 local targets with zero errors. It left 230 external URLs unchecked and flagged one branch link, verified against the remote. An additional targeted check resolved 88 unique Partner and VISE source, commit or tree references in the changed documents. Installer and release-package generation were outside scope.
- **Rendering.** The sprite comparisons passed. Offline rendering produced 50 SVG exports and 236 workspace replay images. The replays cover 34 landing and shortcut cases plus 25 configuration cases in four modes. Selected captures showed the expected focus, pending state and Cancel default. They cannot establish actual in-game contrast or frame time.

| Sprite workload | Captures | Optimized mean / peak | Glyph fallback peak | Missing art and labels peak |
| --- | ---: | ---: | ---: | ---: |
| Existing phone | 50 | 269.54 / 376 | 465 | — |
| HUD | 59 | 57.44 / 139 | 153 | — |
| Developer configuration | 25 | 278.56 / 373 | 396 | 392 |
| Overview | 32 | 368.97 / 416 | 449 | 454 |

The two additional Runtime shortcut cases peaked at 359. All cases remained below the strict phone limit of 480 and HUD limit of 154. One additional submission at the HUD fallback peak would fail. The [separate long-offer goal](../../testing/0.5.5-dev10-action-plan.md) below 130 still misses at 139. See the [rendering baseline](../../testing/0.5.5-dev14.md#matched-rendering).

## Payment investigation

**A second request is reproducible inside one settlement.** The ride coordinator calls `Pay.finish` at [ride.luau L1682–1713](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/rides/ride.luau#L1682-L1713). It consumes the active ticket before callbacks at [pay.luau L163–178](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/economy/pay.luau#L163-L178). However, [pay.luau L138–161](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/economy/pay.luau#L138-L161) interprets numeric `-1` from the bank as permission to send the entire amount to the wallet. A thrown call or `nil` stops with an unconfirmed result. A nonnegative ending balance counts as full payment regardless of the delta.

The original direct probe again credited $63 to each simulated destination while booking $63. For an independent check, I drove the mocked Solo flow from sign-in through boarding, drop and journal closure. Each case used a fresh module cache and storage, seed 521 and a $52 total. I injected a second call inside the first bank callback, another immediately after the drop and one after twelve more frames. All 30 attempts to reuse a ticket failed. All ten rides retained one receipt each.

| Injected bank and wallet behavior | Requests in order | Bank / wallet increase | Career increase | Receipt |
| --- | --- | ---: | ---: | --- |
| Bank accepts | Bank | $52 / $0 | $52 | Completed |
| Bank refuses before writing, wallet accepts | Bank → wallet | $0 / $52 | $52 | Completed |
| Bank applies then returns `-1`, wallet accepts | Bank → wallet | **$52 / $52** | **$52** | Completed |
| Both refuse before writing | Bank → wallet | $0 / $0 | $0 | Unconfirmed |
| Bank throws before writing | Bank | $0 / $0 | $0 | Unconfirmed |
| Bank applies then throws | Bank | $52 / $0 | $0 | Unconfirmed |
| Bank returns `nil` without writing | Bank | $0 / $0 | $0 | Unconfirmed |
| Bank has $1 room | Bank | $1 / $0 | $52 | Completed |
| Bank is full | Bank | $0 / $0 | $52 | Completed |
| Bank applies then returns `-1`, wallet refuses | Bank → wallet | $52 / $0 | $0 | Unconfirmed |

Four cases sent a second request. One produced two simulated credits. Two cap cases overstated career income. In two unconfirmed cases the bank had already changed. These selected boundary cases cannot estimate real-world frequency. The full-cap and wallet-refusal outcomes extend the evidence for R02 and R03 without establishing a new regression.

**Why the stock tests pass.** The refusal in [mock.luau L51–58](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/tests/mock.luau#L51-L58) occurs before any balance change. [core.luau L73–119](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/tests/core.luau#L73-L119) expects the wallet path and verifies ticket reuse. It cannot distinguish a missing bank from a fault after a bank write. A correct receipt count also cannot detect two cash operations.

**Native uncertainty.** In the reviewed VISE source for v0.9.10, the quantity write precedes a further scan at [VISE cash.cpp L403–435](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/core/src/cash.cpp#L403-L435). The guarded API at [VISE cash.cpp L817–875](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/core/src/cash.cpp#L817-L875) can report `-1` for an unavailable target or a guarded failure. This makes a failure after mutation plausible. No native session established a post-write failure or a duplicate credit. The [VISE review](../vise/README.md) separately flags normal BuckMe purchases after direct bank writes. Neither the purchase result nor the alternative API was tested in game here.

### Reproduce the offline matrix

Use a clean checkout of the pinned package with its lockfile dependencies installed via `npm ci --ignore-scripts`. From `rydeme-partner` run `node tests/inventory.mjs`, `node tests/context/run.mjs` with `RYDE_TRACE=verify`, and `node tests/compare_sprites.mjs`. Use separate fresh processes for the optional 270 (`RYDE_TEST34=1`) and 521 (`RYDE_EXPANSION=C`) suite runs only when their authorized local inputs are present. Leave both switches unset for portable defaults.

The [standalone probe](settlement.mjs) and [expected CSV](settlement.csv) travel together. With this documentation checkout, run the following from its root. Supply the final argument as the package directory of an isolated checkout at the reviewed commit. It can be omitted if the adjacent package is identical.

```sh
node docs/research/technical-review/settlement.mjs "path/to/reviewed/rydeme-partner"
```

The script reads tracked Luau code and the mock helpers from [flow.luau L35–69](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/tests/flow.luau#L35-L69), uses only Node and the package's `luau-web` dependency, and compares observed requests, applied deltas, income, receipt state and repeated calls with the CSV. It does not connect to the game. It characterizes this baseline. A fix should change these observations. Add separate regression tests for the intended behavior.

## Disposition of the earlier findings

The independent harness reproduced the observations below with controlled inputs at the reviewed SHA. Severity reflects potential consequences. Failed reads, interrupted writes and synthetic timing do not establish native frequency. See the [implementation plan](p0-plan.md) for fixes, dependency order and separate offline and native gates.

### P0 · High · Recommended release blockers

| ID | Trigger and impact | Source |
| --- | --- | --- |
| R02 | An ambiguous bank result can send a second payment inside one valid ticket. The same-ticket rejection remains effective. | [pay.luau L138–161](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/economy/pay.luau#L138-L161) |
| R01 | Four failed paints allowed an unseen reset of $123. A separate open dialog survived a simulated load and one Select cleared the new $456 record. A binding failure also left 12 frames reporting success. | [screen.luau L2227–2230](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/ui/screen.luau#L2227-L2230) · [phone.luau L245–261](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/ui/phone.luau#L245-L261) |
| R04 | Two stars appeared 50 ms after a clean poll. The final stop paid before the next sample. Signed-out protection still passed. A fresh final authorization is missing. | [career.luau L183–211](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/career/career.luau#L183-L211) · [ride.luau L1682–1713](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/rides/ride.luau#L1682-L1713) |
| R03 | The capped balance diverges from career progress. Separately, after the fifth ride's stats write failed, a reload restored four rides and a different ticket earned the same $100 daily bonus. The storage label still looked healthy. Cash surviving a failed save is a fixture assumption. | [pay.luau L195–207](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/economy/pay.luau#L195-L207) · [stats.luau L193–221](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/storage/stats.luau#L193-L221) |
| R06 | In three ordinary-rider cases a changed model received four mutations after the watch stopped, an unreadable vehicle check allowed a seated handoff, and a blocked exit retained one worker for 660 s with 6,600 polls and one leave command. | [fare.luau L1310–1379](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/passengers/fare.luau#L1310-L1379) · [cleanup.luau L55–106](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/passengers/cleanup.luau#L55-L106) |
| R05 | At the first of two RydePool drops, delay physical exit, return false for the vehicle and throw on the matching seat read. The route advanced and paid with the first rider still in seat 2. | [ride.luau L935–977](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/rides/ride.luau#L935-L977) · [group.luau L77–88](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/dispatch/group.luau#L77-L88) |

The intermediate exit uses `h,h,b->b`. The build-specific VISE record for 1.0.2.1 lists `h,h,b,b,b->b` at [VISE natives-verified-1.0.2.1.md L279–281](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/docs/natives-verified-1.0.2.1.md#L279-L281). The mismatch is confirmed in source. The fault injection does not establish what the shorter call does in game. The accepted pilot protections at [pilot.luau L604–628](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/passengers/pilot.luau#L604-L628) do not cover all ordinary Fare workers. No evidence here warrants reopening the accepted Group placement audit.

### P1 · Recovery and persistence

| ID and severity | Reproduction and effect | Proposed correction |
| --- | --- | --- |
| R07 · High · [pick.luau L655–699](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/locations/pick.luau#L655-L699) | Fail the first eight route creates, restore the service. Six retries logged but no new request in 120 s. The online shift stayed stranded even after world reset. | Bound failure caching and allow a real recovery probe after backoff. |
| R08 · High · [stats.luau L409–455](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/storage/stats.luau#L409-L455) | Start with no readable generation. Introduce generation 1 after boarding. Cancellation was refused, settlement unconfirmed and no release callback ran. | Require a known world before dispatch. On first availability invalidate incompatible work safely. |
| R09 · High · [stats.luau L123–149](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/storage/stats.luau#L123-L149) | Declining as Jason replaced synthetic version 99 counters with v3 and lost an unknown field. | Protect unsupported nested formats from all writers. |
| R10 · High · [stats.luau L223–246](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/storage/stats.luau#L223-L246) | Reject both Lucia's story reset and its compensation. Totals survived but history revision advanced and can hide old receipts on reload. | Make the revision transition recoverable and expose incomplete resets. |
| R11 · Medium · [journal.luau L233–253](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/notifications/journal.luau#L233-L253) | Persist a receipt row, fail the count write and reload. A collision blocked later writes despite two new in-memory entries. | Recover a valid orphan or isolate the damaged sequence without overwriting it. |
| R12 · Medium · [manager.luau L167–238](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/passengers/manager.luau#L167-L238) | Remove Solo donors and disable pilot. Pickup remained open after 300 s and 150 searches. Manual cancellation generated a review. | Apply an acquisition deadline and end resource failures without a driver penalty. |
| R13 · Medium · [ride.luau L1001–1012](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/rides/ride.luau#L1001-L1012) | A thrown health query still allowed an ordinary Solo payment. No actual passenger death was established. | Keep health unknown until a fresh result or bounded interruption. |
| R14 · Medium · [wardrobe.luau L46–127](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/passengers/wardrobe.luau#L46-L127) | Reject ordinary collection release before dispatch. One attempt through unload, no retained recovery record. Native leakage is unproven. | Track disposal, retry proven pre-dispatch failures only and quarantine ambiguous results. |

### P2 · Deferred improvements

| ID and severity | Observation | Proposed correction |
| --- | --- | --- |
| R15 · Medium · [nav.luau L49–91](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/locations/nav.luau#L49-L91) | Two of three readable waypoints produced a successful path. | Require complete, ordered samples. |
| R16 · Medium · [ride.luau L738–780](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/rides/ride.luau#L738-L780) | A pending offer appeared across 20 paused ticks with zero clock advance. Actual paused callbacks depend on the host. | Gate planner progress and publication during pause. |
| R17 · Medium · [career.luau L197–221](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/career/career.luau#L197-L221) | After 90 s in Developer a normal 120 s hold had 30 s left in memory but reloaded as 120 s before the next normal poll. | Checkpoint shared safety independently of the selected driver. |
| R18 · Medium · [pick.luau L188–215](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/locations/pick.luau#L188-L215) | Median time per 1,000 synthetic placement calls rose from 3.20 ms with no expired marks to 33.89 ms with 1,000 and 127.85 ms with 4,000. Clearing returned it to 5.33 ms. | Prune expired marks within a budget. Measure live retention before claiming a frame impact. |
| R19 · Medium · [journal.luau L397–409](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/notifications/journal.luau#L397-L409) | Inject 100% late and 10% fuel deductions. A $52 ticket displayed $57 gross with $0 net. | Store the quote and limit applied deductions to the available amount. |
| R20 · Low · [screen.luau L1634–1647](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/ui/screen.luau#L1634-L1647) · [ride.luau L677–705](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/rides/ride.luau#L677-L705) | Hide Developer while selected. It could still activate in simulation. Group requiring three seats offered Start with two seats. The final gate correctly refused after close. | Revalidate visible focus and use the live eligibility calculation for preview and execution. |
| R21 · Low · [ride.luau L979–984](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/rides/ride.luau#L979-L984) · [stats.luau L409–419](https://github.com/diskondire/RydeME-Partner/blob/68e9c25612670279e050dd6ba8ca034f6a60628d/rydeme-partner/scripts/rydeme/lib/storage/stats.luau#L409-L419) | Across 600 ticks each, the mock saw 3,602 idle and 8,876 driving calls plus 600 save reads per run. Driving included 1,200 cab death checks. No FPS result follows. | Profile by actor and phase. Share same-frame reads only where state cannot change. |

## Native acceptance still required

No game was launched or installation changed. Existing native evidence remains scoped to the [recorded sessions](../../ai/MASTER-COORDINATION.md#optimization-audit--25-december-2026). For the next authorized candidate, record build, runner, scenario, account deltas, receipt, actor disposition and reload outcome. Keep any destructive faults in the offline harness.

1. Exercise keyboard and controller, bright and dim views, focus, Back, close, all six directed driver transitions and invalidation of an interrupted reset.
2. Compare bank, wallet, ordinary BuckMe purchase **before reload**, earnings and milestones on both normal drivers. Reload the same save, switch slots and return. Verify Lucia’s save scope, Jason’s shared progress and zero real Developer credits.
3. Contrast a clean drop with stars before settlement, signed-out heat and subsequent manual recovery. Require a single interruption and no credit for the wanted drop.
4. Obstruct intermediate exits, cancel with riders aboard, test repeated no-route Group recovery, and retain a pilot control. Verify actual seats, GPS, cleanup and payment together. Measure worker counts, memory and frame times over repeated trips.

**Independent recommendation.** Keep stable integration on hold for R01–R06. Prioritize R07–R10 next, especially where a recovery change touches the same data. Track R11–R21 individually. Passing the offline suite does not close a native requirement.
