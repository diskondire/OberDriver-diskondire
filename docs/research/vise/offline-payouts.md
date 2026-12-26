# Offline fare payout comparison

26 December 2026 · RydeME Partner v0.5.5-dev.14 · All 16 offline cases executed · **Recommendation to defer migration**

Source · `develop` at [`6872c28116b78c23337abf8daf023da16b013fd8`](https://github.com/diskondire/RydeME-Partner/commit/6872c28116b78c23337abf8daf023da16b013fd8)

[VISE research](README.md) · [Contract review](payouts.md) · [Case counts](payout-cases.csv) · [Check totals](check_payouts.py)

## Research recommendation

**Keep the payout change on hold.** Replacing only the bank call with `VISE::_BANK_CREDIT` kept the existing wallet retry and full-fare accounting. In one capacity race the bank accepted $20 of a $63 fare and the ledger recorded $63. In an injected fault after a deposit, both unguarded paths added $63 to the bank and another $63 to the wallet. The receipt showed $63.

A separate guarded prototype handled both failures. It still failed 14 trials across four cases involving a deposit from another source, a silent New Game, a missing history count and an acknowledged save that lost a bonus checkpoint. All four block a trial. Everything below was observed in an isolated mock. No evidence of live purchase success, failure frequency or save durability was collected.

## Results

| Payment path | Passed | Early recording only | Other failures | Cases with a failure |
| --- | ---: | ---: | ---: | ---: |
| Current `_ADD_CASH` | 242/504 (48.0%) | 0 | 262 | 14/16 |
| Minimal `_BANK_CREDIT` substitution | 150/504 (29.8%) | 96 | 258 | 15/16 |
| Guarded `_BANK_CREDIT` prototype | 490/504 (97.2%) | 0 | 14 | 4/16 |

Each trial counts once. All 96 timing-only failures eventually matched the ledger and receipt. Even setting these aside, 258 substitution trials still failed another check, compared with 262 current-path trials. The improvement in the prototype reflects additional policies, information and bookkeeping. The comparison cannot rank the native functions by reliability.

The two runs produced byte-identical records for all 1,512 trials. Nine deliberate corruptions of a passing record triggered the expected checks. No repeat payment from the same ticket, automatic payment on reload or intermediate-stop payment was observed. The wallet retry and repeated bonus below occurred through different mechanisms.

## Case matrix

Cells are **passes / trials**. Cash uses the current caller. Swap changes its bank call only. Guard uses the experimental policy. Each case includes both execution schedules.

| Case | Input | Cash | Swap | Guard | Observed in the mock |
| --- | --- | ---: | ---: | ---: | --- |
| O01 | Normal $63 fare | 4/4 | 0/4 | 4/4 | Combined balance reached $1,063. Swap recorded against the earlier $1,000 before posting. |
| O02 | Room $0, $1, $62, nil, −1 or exception | 0/24 | 0/24 | 24/24 | Both unguarded callers attempted payment. Guard withheld the call when full room could not be established. |
| O03 | Room falls from $80 to $20 | 0/4 | 0/4 | 4/4 | Direct stack accepted $63 under its own cap. Swap posted $20 and booked $63. Guard recorded $20 received, $43 unmet and held progression. |
| O04 | Zero reply with and without later drift | 0/8 | 0/8 | 8/8 | Both callers reported full payment. Guard distinguished refusal from contradictory evidence. Zero on cash was a forced response. |
| O05 | −1, exception or lost reply before and after credit | 16/24 | 16/24 | 24/24 | Only −1 triggered the full wallet retry. Exceptions and lost replies stayed unconfirmed. |
| O06 | Malformed reply, timeout, changed player or other money movement | 20/52 | 20/52 | 48/52 | Guard held a tick-seven deposit after timeout. It accepted an unrelated, unmarked $63 increase. |
| O07 | Missing names or bridge, loading, bank and wallet states, session fault | 12/56 | 0/56 | 56/56 | Missing services, unreadable totals and unavailable capacity could still lead to a call. An open empty bank worked in the model. |
| O08 | Zero, bonus, excess fees and invalid or extreme amounts | 4/28 | 0/28 | 28/28 | On $52 gross and $57 nominal deductions both callers showed $57 gross and submitted zero when no bonus applied. Guard capped fees at $52 and paid a separate $100 bonus once when due. |
| O09 | Re-entry, repeated finish, late callback, cancel and sign-out | 28/36 | 8/36 | 36/36 | A new ticket could open during settlement. Guard excluded it. Same-ticket repeats produced no extra payment. |
| O10 | Solo, Group, Pool, reduced party, occupant and exit faults | 48/56 | 32/56 | 56/56 | Both callers paid with unreadable health or contradictory seat evidence. Normal rides retained their quotes. No simulated cleanup check failed. |
| O11 | Wanted, mission and unknown state near arrival | 24/52 | 20/52 | 52/52 | Both callers paid at 1, 50 and 499 ms after wanted onset, stopped at 501 ms and paid on all four unknown readings. Mission entry blocked all four. |
| O12 | Profile, generation, older slot, New Game and reload | 24/48 | 20/48 | 44/48 | Guard detected signalled changes but paid after a silent reset. |
| O13 | Six interruption points and separate storage failures | 16/48 | 8/48 | 44/48 | Guard preserved uncertain submissions. A failed count write left an orphan row and reopened ticket intake on restart. |
| O14 | Daily, weekly, streaks, day rollover and lost checkpoints | 20/30 | 0/30 | 28/30 | Rejected writes let both unguarded paths repeat awards on another ticket. An acknowledged but lost write defeated guard too. |
| O15 | Developer, startup, landing, declined, expired and cancelled offers | 26/26 | 26/26 | 26/26 | No payment calls. Developer completion retained its disclosure and session-only earnings. |
| O16 | Last dollar and fault after bank mutation | 0/8 | 0/8 | 8/8 | Both callers booked $63 against a $1 increase or produced $126 in combined effects for $63 due. Guard refused short room or held the ambiguous attempt. |

**Counting retries.** Cash attempted the wallet in 24 trials and swap in 40. These totals include unsuccessful calls and zero amounts. In eight trials per unguarded path the combined gain was $126. O05 and the O16 regression control intentionally repeated the same post-write −1 injection across two profiles and two schedules. This is one failure mechanism. Guard made zero wallet calls.

**Invalid amounts.** A forced −$8 due reduced the primary bank by $8 on cash. On swap the invalid credit returned −1 and the wallet retry deducted $8. Guard made no call. The amount came from a deliberately corrupted fare calculation. No normal route to this input has been established.

## Four failures that block the guarded design

| Case and failed trials | What defeated the prototype | Proposed safeguard and condition for a future pass |
| --- | --- | --- |
| O06 · 4 | The mock acknowledged $63, posted $0 from the fare and deposited $63 from another source without a signal. Two stable matching readings fooled the guard. | Require evidence linking the posting to this attempt. The reviewed numeric APIs provide no transaction identifier. If ownership cannot be proved, keep it unconfirmed, with no progression or automatic retry. |
| O12 · 4 | Story data cleared with the same generation and no reset signal. A ticket belonging to the old game paid. | Require a verified story boundary and owner before submission. Invalidate old tickets when a load or reset is ambiguous. Repeat the silent reset with zero submissions as the target. |
| O13 · 4 | The initial history row persisted while its count failed. The guard correctly sent no money, but a restart allowed a new ticket with the row still unindexed. | Cross-check the row, index and intent at startup. Keep normal tickets blocked across restart until the records agree. Never repay from a receipt. |
| O14 · 2 | The story store returned success but retained the old data. A second ticket earned the same $100 daily award. Two $63 fares produced $326 including two bonuses. | Keep a separate pending award record keyed by owner, goal and earning period. Require a durable checkpoint before releasing it. Block a fresh award on uncertainty. With two valid completed fares and one bonus the total would be $226. |

## Safeguards for a future candidate

1. **Before accepting**, check service availability, owner and storage health. Recheck these at the final stop along with vehicle, passenger and current safety state. Do not rely on a cached wanted reading. Block unknown eligibility. Keep Developer isolated.
2. **Freeze one amount and one destination.** Cap deductions at gross, validate the final integer including awards, skip zero writes and require enough room. A room query reserves nothing. Persist intent before calling. Exclude a second ticket until settlement is resolved.
3. **Submit once.** A return of −1, a lost reply, an exception or a late posting cannot establish that no money moved. Forbid automatic wallet fallback, top-up, reversal or replay. Distinguish a confirmed zero from a contradiction. For a partial result, retain the actual amount and shortfall and hold progression for a policy decision.
4. **Reconcile across restart.** Keep evidence of uncertain payments independent of the receipt and career. Reopen work only after checking both the payment and its records. A display update or a successful save call alone cannot settle either question.

These are proposed safeguards. First resolve the four failures and repeat the full offline matrix with the earlier failures retained as regression controls. A separately authorized gameplay test would still need to establish service availability, actual posting order, BuckMe spending and ATM access before reload, plus the visible balance, career, receipt and award state after same-save reload and a slot change.

## What ran

- **Input.** The pinned script and test trees matched [dev.14](https://github.com/diskondire/RydeME-Partner/tree/975a1103502b9b006243120f53b14f5d8d2e96c8). Node 24.18.0 and luau-web 1.5.1 loaded the project as text with the [in-memory host](https://github.com/diskondire/RydeME-Partner/blob/6872c28116b78c23337abf8daf023da16b013fd8/rydeme-partner/tests/mock.luau). A fresh module cache and synthetic data were used for each trial. No game process, player data or native runner participated.
- **Matched conditions.** 16 groups, 129 named variants and two schedules. For queued payments, the mock posted on tick 1 or 3. The display updated after inventory on the first schedule and before it on the second. There were 123 variants for both normal profiles, three Developer controls and three tests specific to one storage owner. This gives (123 × 2 + 6) × 2 = 504 trials per path. Seed 521. One exact replay checked determinism and is excluded from the denominator.
- **Amounts.** The standard ticket used a 2 km Economy fare of $52 plus $11, with the rating capped to remove random tips. The bank started at $800 primary plus $200 secondary, with $75 in the wallet. Capacity, awards, invalid amounts and ride fixtures had their own inputs. The mock tracked calls, bank effects, unrelated movement, wallet, display, receipts, bonuses and storage independently.
- **Scope.** Meter cases exercised the real ticket, settlement, stats and journal modules with synthetic inputs. Ride cases also used the [entry and offer fixtures](https://github.com/diskondire/RydeME-Partner/blob/6872c28116b78c23337abf8daf023da16b013fd8/rydeme-partner/tests/world.luau) and [multi-stop driver](https://github.com/diskondire/RydeME-Partner/blob/6872c28116b78c23337abf8daf023da16b013fd8/rydeme-partner/tests/stops.luau#L46-L81). Stops, health failures, elapsed time, ownership and releases were simulated. Storage interruptions abandoned a coroutine at named boundaries and reloaded the payment and profile modules with the retained mock stores.
- **Interpretation.** A trial passed when it met its specified payout checks. An early-only result recorded earnings before the money appeared, with no other failed check. Other flags include any additional failure, even alongside early recording. Missing capability checks, refusal handling and one-write safeguards are proposed acceptance criteria. A flag can identify a policy gap without demonstrating lost or duplicated money. Test frequencies describe this deliberately adversarial suite only.

### Contracts and limitations

- **Cash** ran the [existing settlement](https://github.com/diskondire/RydeME-Partner/blob/6872c28116b78c23337abf8daf023da16b013fd8/rydeme-partner/scripts/rydeme/lib/economy/pay.luau#L133-L207). The mock `_ADD_CASH(bank, n)` changed the primary stack immediately, clamped to 999,999,999, and returned its ending balance. **Swap** changed this expression in memory to `_BANK_CREDIT(n)`, returning the amount accepted within room and normally queuing the posting. Both retained the existing success test and wallet retry on −1.
- **Guard** checked `_BANK_ROOM()` and `_GET_BANK_BALANCE(0)`, wrote a simulated intent, submitted at most once and sought two consecutive matching balance readings, no earlier than tick four and through tick six. It also changed ticket admission, receipt handling and storage checks in memory. Tick seven tested a late posting. These are synchronous simulation steps, with no validated frame budget or timeout for VISE.
- Some signals, including detected external money movement and an explicit New Game marker, were supplied by the fixture. No reliable host equivalent was established. The evaluator knew which changes came from the fare. The guard only saw the simulated observations. A silent conflict removed the corresponding signal.
- Forced responses, storage loss, forged inputs (−8, NaN, 63.4, 999,999,999 and 1,000,000,000) and impossible combinations probe defensive behaviour. The experiment cannot establish which are reachable in play. A policy that blocks every uncertain outcome can pass a safety check while leaving work unavailable. Recovery time, true concurrency, native durability and purchase behaviour remain open.

## Reproduce the aggregate comparison

The [48-row aggregate](payout-cases.csv) contains one row per case and path. From this folder run `python -B check_payouts.py` with Python 3.11 and its standard library. The [checker](check_payouts.py) verifies coverage, matched denominators and outcome sums. Expected output follows.

```text
path  variants runs pass early_only other_flags affected_cases
cash 129 504 242 0 262 14
swap 129 504 150 96 258 15
guard 129 504 490 0 14 4
```

The script reproduces the table arithmetic only. The isolated harness, per-trial traces and raw observations remain local. For the exact VISE contract references and prior gameplay evidence, see the [source review](payouts.md) and [capability matrix](README.md).
