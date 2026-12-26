# Shuttle earnings per active minute

[Shuttle Services and evidence limits](README.md) · [Comparison data](comparison.csv) · [Sensitivity data](sensitivity.csv) · [Python replay](replay.py)

**Test eligible return matching first.** In this model, a six-rider bus quotes $198.30 on average but spends 11.03 minutes per attempt. At the proposed capped fare it earns $18.04/min against $20.97 for a three-rider XL Group. Improving access to another eligible airport–hotel party reduces waiting and empty travel by a combined 93.3 seconds per attempt, bringing the bus to $21.00/min without a fare increase. Demand, journey reliability and achievable speeds remain unmeasured. The 100–110% XL target is a proposal.

## Matched comparisons

All rates below are simulated dollars per active minute. Each cell uses **10,000 paired attempts**, including unsuccessful attempts. Divide total net by total elapsed minutes. Trips include one party and one destination. Pool adds pickups within paid distance. Dashes indicate combinations outside the comparison.

| Existing service | Rate × | Solo | Group 2 | Group 3 | Pool 2 | Pool 3 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| RydeBike | 0.75 | 12.36 | — | — | — | — |
| RydeLite | 0.85 | 13.81 | 14.67 | 14.55 | 15.79 | 14.98 |
| RydeGo | 1.00 | 15.98 | 16.81 | 16.67 | 17.84 | 16.93 |
| RydeXL | 1.30 | 20.38 | 21.14 | 20.97 | 22.02 | 20.98 |
| RydePlus | 1.65 | 25.75 | 26.43 | 26.21 | — | — |
| RydePlus XL | 2.00 | 31.13 | 31.72 | 31.46 | — | — |
| RydeBlack | 2.40 | 37.26 | 37.76 | 37.45 | — | — |

| Shuttle proposal | Van 4 | Van 5 | Bus 6 | Bus 7 | Bus 8 |
| --- | ---: | ---: | ---: | ---: | ---: |
| XL Group terms | 15.46 | 15.29 | 10.95 | 10.84 | 10.74 |
| Flat by vehicle | 20.89 | 20.66 | 18.65 | 18.47 | 18.30 |
| Capped party addition | 20.32 | 20.61 | 18.04 | 18.05 | 18.06 |
| Capped with completion award | 21.23 | 21.51 | 19.30 | 19.30 | 19.30 |
| Capped with better returns | 22.44 | 22.73 | 21.00 | 20.97 | 20.95 |
| Capped with adjusted rating pace | 20.37 | 20.66 | 18.86 | 18.87 | 18.88 |
| Better returns and adjusted pace | 22.49 | 22.79 | 21.96 | 21.93 | 21.91 |

The ordinary comparison assumes eligibility and a capable vehicle. Use Solo/Group/Pool weights of 65/25/10 for Go and 30/60/10 for XL, with three riders per Group and a third rider on one third of Pool attempts. The mixed rates are $16.33 and $20.87. Switching ordinary distances to 35/40/25% uniform draws over 0.5–2, 2–4 and 4–7 km changes these to $16.27 and $20.79. Shuttles retain their restricted route set throughout.

## Where time goes

These are means per attempt for capped shuttle pricing. Waiting includes failed searches. Boarding includes unserved waits. Exit includes recovery.

| Metric | XL Group 3 | Van 5 | Bus 6 |
| --- | ---: | ---: | ---: |
| Search, s | 23.49 | 51.20 | 74.11 |
| Pickup travel, s | 70.16 | 98.62 | 119.53 |
| Boarding, s | 14.33 | 23.00 | 31.55 |
| Loaded travel, s | 258.09 | 283.10 | 333.67 |
| Exit or recovery, s | 9.72 | 13.98 | 19.60 |
| Empty return, s | 0 | 42.23 | 83.35 |
| Total, s | 375.79 | 512.13 | 661.81 |
| Completion | 98.01% | 96.23% | 93.18% |
| Mean quote | $118.63 | $162.23 | $198.30 |
| Net including tips | $131.33 | $175.91 | $198.96 |
| 10th–90th percentile, $/min | 20.10–21.83 | 19.00–22.36 | 16.57–19.82 |

The ranges describe 500 consecutive 20-attempt blocks within the synthetic sample. They do not quantify uncertainty in native demand or timing. At fixed net cash, Van 5 needs about 9 seconds less per cycle for parity and Bus 6 needs 93. A tip-neutral payment on every success would instead require $3.19 and $34.69. Calculate this as `(target × mean seconds / 60 − mean net) / completion fraction`. Zero completions leave no finite balancing award.

## Sensitivity and failure modes

| Change from capped base | XL Group 3 | Van 5 | Bus 6 |
| --- | ---: | ---: | ---: |
| 0.8 km paid | 22.69 | 22.86 | 19.79 |
| 3 km paid | 20.72 | 20.10 | 17.52 |
| 6 km paid, 0.3 km pickup | 22.71 | 22.91 | 20.00 |
| 6 km paid, 3.4 km pickup | 17.33 | 17.82 | 15.57 |
| 1.8× boarding time | 20.39 | 19.95 | 17.44 |
| 20% lower cruise speed | 17.14 | 16.41 | 14.60 |
| 20% shuttle search success | 20.97 | 17.05 | 16.01 |
| Every shuttle returns empty | 20.97 | 14.11 | 13.15 |
| No empty shuttle returns | 20.97 | 22.46 | 20.64 |
| No tips | 18.56 | 18.28 | 16.72 |
| Operating reserve | 20.55 | 19.90 | 17.04 |
| 25 s whole-party shuttle cutoff | 20.97 | 18.98 | 4.23 |

The 25 s stress case cuts completion to 77.40% for Van 5, 9.26% for Bus 6, 0.78% for Bus 7 and zero for Bus 8. Existing Group recovery can proceed with a partial party. This stress case instead rejects the entire incomplete load. Adding observed entry durations for the five successful positions gives 28.0–33.2 s if strictly serialized. Nominal stagger gives 19.1–21.6 s. Both calculations omit new route conflicts and cannot predict bus behavior. Measure whole-party and per-rider clocks separately.

## Assumptions and reproducibility

1. Use Python 3.11, seed 61055 and identical draws across rows. Sample one of 42 directional proxies uniformly with replacement. The replay stores only 21 symmetric lengths, averaging 4.32 km over the draws. Pool reserves 500 m for the final leg and 200 m per additional pickup. Condition pickup distance on the paid length. See the [base distributions](README.md#offline-economics-and-reproducible-assumptions). Missed searches follow a geometric distribution. A matching return earns its own fare on a future attempt.
2. Read per-plan inputs from [comparison.csv](comparison.csv). `match`, `dead` and `fail` are search success, post-success empty return and unserved pickup probabilities. `speed` and `pace` are cruise and rating references in m/s. `stop` and `exit` are seconds before dwell scaling. For party size `n`, van boarding takes `7 + 3.5(n−1)` seconds and bus boarding takes `9 + 4(n−1)`. Pool adds 8 s of travel per extra pickup. Assume preparation overlaps pickup travel. Include residual preparation at the curb.
3. Apply the [ordinary fare](../../../rydeme-partner/scripts/rydeme/lib/economy/pay.luau) with whole-dollar half-up rounding. After the floor, add $6 per approach km beyond 0.5 km, capped at $18, plus one party addition. XL terms use 1.30× + $6. Flat van/bus terms use 1.80×/2.30× + $6. Capped terms use 1.70×/2.15× plus `min(16, 6 + k(n−3))` where `k` is 4/2. Completion adds $8/$15 only when on time and undamaged. Adjusted rating pace changes 20 m/s to 18/16 without changing speed. The bus's simulated share below five stars drops from 54.74% to 1.91%. Calibrate with clean native drives before changing ratings.
4. Allow `ceil(60 + 90 × pickup km)` seconds plus 30 s grace. Deduct 10% for lateness and expire after another 30 s. A failed pickup earns zero and normally consumes 45 s waiting and 21 s recovery. The default shuttle boarding ceiling is 90 s. A slow ride exceeds 1.5 times planned travel at rating pace plus the fixed 15 s inside the multiplier. Five-star tips occur 75% of the time at 10–25% of gross. Four-star tips occur 45% of the time at 5–15%. Roll once. The reserve stress charges $0.50/$1.00/$1.75 per driven km for ordinary/van/bus. The base has no reserve or extra reward.
5. Run `python -B replay.py --full` here. The read-only script verifies both distance comparisons and all 26 [sensitivity cases](sensitivity.csv) against four-decimal aggregates. Without `--full` it checks the comparison file alone. `V` and `B` identify shuttle loads. Unprefixed shuttle rates use capped terms. `return_`, `award_` and `both_` add improved matching, a completion award or matching plus rating pace respectively. `success_pct_` gives capped completion percentages. `XL3` and `PlusXL3` denote three-rider Groups. In the comparison, `base_net_per_min` excludes tips and incentives and `mix_km_net_per_min` changes ordinary distances only.

These are design scenarios. The model omits cancellation after pickup, post-payment failure, downstream eligibility changes and prolonged cleanup. Before pricing, collect all rejected searches, measured directional distance, boarding and exit distributions, empty travel and time blocked by cleanup. Compare full shifts against ordinary service under the same weather and demand. Preserve airport and hotel restrictions when supply is thin.
