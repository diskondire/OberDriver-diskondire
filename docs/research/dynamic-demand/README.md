# Dynamic Demand

[Research register](../README.md) · Dispatch simulation · **v0.7.0** · Protected searches tested offline · native timing open

**[Protected Standard searches](protection.md)** · Local `develop` at `094c0369667fc12ec5788ec4215ec42659475779`

One reserved destination reduced six-offer Standard gaps from 0.6924% to 0.0661% on fresh Balanced circuits. Starting protection one offer earlier for rating-limited pickups brought the rate to 0.0106% and reached 0.1871% on an independent 1.70× Restricted test. The earlier trigger increased Standard share for that profile. Eligibility and route checks stayed in place. [Aggregate counts](protection.csv) · [Arithmetic check](protection.py)

## Earlier moving study

**[Moving drivers and dispatcher timing](moving.md)** · `develop` at [`6872c28116b78c23337abf8daf023da16b013fd8`](https://github.com/diskondire/RydeME-Partner/tree/6872c28116b78c23337abf8daf023da16b013fd8) · 26 December 2026

Across 1,368,576 offline evaluations, Static delivered the shortest mean pickups. In simulated shifts, Balanced averaged 866 m versus 857 m on Static and 993 m on Current. Both alternatives eliminated Standard-free sessions, while some contextual categories appeared in fewer sessions. Neither met the proposed six-offer gap target under longer detours. Keep alerts off pending evidence of a useful delivery window. [Moving aggregates](moving.csv) · [Comparison script](movement.py)

## Earlier stationary study

RydeME source · `testing/v0.5.5-dev.14` at [`975a1103502b9b006243120f53b14f5d8d2e96c8`](https://github.com/diskondire/RydeME-Partner/tree/975a1103502b9b006243120f53b14f5d8d2e96c8) · 26 December 2026

[Phased proposal and regression criteria](proposal.md) · [Seven aggregate rows](aggregates.csv) · [Recalculate comparisons](#recalculate-the-comparisons)

## Executive summary

**Balanced was the proposed next experiment.** It preserved ordinary offers and shortened pickups on a synthetic grid. Static achieved slightly shorter pickups. Balanced added more time-specific trips among contextual selections. Neither model has measured player earnings.

Keep current fares and waits for the first comparison. Test whether the extra activity weighting earns its place against Static on moving routes. Start with passive advice for drivers already in a good area. Relocation added 750 m of empty driving on the first pickup on average.

## Confirmed source findings and owner-approved scope

The [roadmap](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/ROADMAP.md#L20-L21) groups time and location weighting, dispatcher guidance and locked quotes under v0.7.0. Native map visualization belongs to v0.7.1. No algorithm or markup is approved. The [demand sample](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/dispatch/demand.luau), [purpose planner](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/dispatch/context.luau), [party logic](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/dispatch/group.luau) and [service chooser](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/dispatch/tiers.luau) are separate. Count Standard by the **final displayed purpose** after route retries and transfer classification.

## Offline design

Use dev.14 Luau through luau-web 1.5.1 under Node 24.18.0, [mock host](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/tests/mock.luau), real location index and quote functions. Isolate caches and marks per session. Use planar gate-to-gate distance × 1.20 plus gate offsets. Advance freshness by three game minutes per opportunity with a fixed demand sample. No actual cab movement or completed-trip feedback.

- Cross 12 sites (terminal, hotels, nightlife, offices, retail, residential, transit, leisure, resort, rural, west town, mixed), eight configured clock bands, six rain levels (0, 0.10, 0.35, 0.60, 0.85, 0.97) and eight profiles. Use new, restricted, short Solo, long XL, no donor, premium, motorcycle and custom fare cases. Include all 24 hours. Five of six weather inputs are wet by design.
- Use 384 matched clock/weather/profile blocks. Seed zero-based block `b` with `739391 + 10007b`. Match clock, site jitter (±110 m per axis), driver, service and length inputs across arms. Reseed external draws with block seed + 131 × step. Let offer histories diverge. Run 24 opportunities per session, 4,608 sessions per arm, 110,592 opportunities repeated across five arms. Of 552,960 evaluations, 552,263 produced offers.
- Current draws Standard first at 6% dense or 14% sparse. Product multiplies all signals in one lottery. Local uses a separate 16%/20% Standard draw, multiplied by 0.55 immediately after Standard. Cap each contextual rule at the greater of 32% and 1 divided by eligible rule count, redistributing surplus proportionally.
- Balanced adds a protected Standard attempt after five visible contextual offers. Exclude airport and stay slots for that attempt. If it fails, allow valid alternatives and keep protection due. Static uses the same protection without the extra activity or weather terms.

Product gives Standard a fixed weight of 6 or 14 against the combined contextual weights. Local, Static and Balanced draw Standard separately and apply the contextual cap after adding both directions of a rule. Preserve their relative weights when splitting it again. All four alternatives multiply the first pickup candidate's rank by `1 + (straight metres / 750)²`. Lower ranks go first within each round. Later stops keep their original ranking. This common change prevents attributing the full pickup gain to time and weather.

For Local and Balanced, weight each direction by `F × R × B^0.82 × A^0.65 × (Z × T × W)^0.55`. Use source direction probability F, period and priority weight B including repeat suppression, and tile availability A. R is `0.12 + 0.88 / (1 + (d / 1250)²)` for nearest eligible origin d in metres. Z is `1 + 0.6 × min(1, n / 4)` for n eligible origins within 1,200 m. W is 1 plus affinity times the existing rain bonus. T defaults to 1. Windows below exclude the end hour.

Product uses `F × R × B × A × Z × T × W`. Static sets T and W to 1 in the Balanced draw while keeping dev.14's four clock periods, original fares and delays. Apply the existing 1.4 priority factor to qualifying airport, hospitality and business rules and 0.45 to repeats. Exclude infeasible directions. Airport waves, check-in periods and rain affinities are assumptions.

| Context | Activity multiplier T | Rain affinity |
| --- | --- | ---: |
| Airport | Toward 05–11 ×1.70, from 15–23 ×1.85 | +0.10 |
| Hospitality | From 07–12 ×1.80, toward 14–21 ×1.65 | +0.15 |
| Nightlife | Toward 18–23 ×1.75, from 22–03 ×2.15, both 05–15 ×0.65 | +0.30 |
| Business | Toward 06–10 or from 16–20 ×1.70 | +0.08 |
| Shopping | 11–18 ×1.40 | +0.25 |
| Residential | To work 06–10 or home 16–20 ×1.70 | +0.15 |
| Transport | 06–10 and 16–21 ×1.45 | +0.25 |
| Leisure | 10–18 ×1.40 | −0.30 |

## Offline results

| Arm | Offers | Standard | Sessions without Standard | Mean / p90 pickup | Mean gross quote |
| --- | ---: | ---: | ---: | ---: | ---: |
| Current | 110,428 | 10.07% | 724 | 1,316 / 2,910 m | $148.47 |
| Product | 110,447 | 6.45% | 2,155 | 1,285 / 2,736 m | $149.04 |
| Local | 110,441 | 17.78% | 65 | 1,201 / 2,268 m | $146.64 |
| Static | 110,477 | 24.47% | 0 | 1,147 / 2,051 m | $145.34 |
| Balanced | 110,470 | 24.46% | 0 | 1,152 / 2,080 m | $145.54 |

Balanced reduced mean pickup by 12.48% and p90 by 28.52% versus Current. The paired mean reduction was 164 m, approximate 95% interval 153–175 m across synthetic blocks. The trip mix reduced mean quote by 1.97% with the same 2× cap. Contextual activity matches increased from 34.04% Static to 37.95% Balanced. Connections disappeared from 21.79% of Balanced sessions versus 16.95% Current. Nightlife was absent from 35.83% versus 33.77%.

**Limits.** Only 9,575 of 9,582 protected searches immediately yielded Standard. At a 1.55 road factor across 13,824 matched opportunities, sessions without Standard fell from 100 to one of 576. Mean pickup fell from 1,733 to 1,516 m. The longest Balanced contextual run reached nine. The original 1,920 sampled-row threshold was exceeded eight times on Current and five on Balanced. Maximum route probes were 36. Native frame cost is unknown.

### Failure cases and sensitivity

- **Visible purpose matters.** Current planned 11,554 Standard routes. Transfer classification reassigned 437 to accommodation and two to airports. In a separate replay of the first five offers in all 724 Current sessions without Standard, a forced ordinary attempt next produced 708 visible Standard offers and 16 transfers. An early version of the harness retained rejected stops across sites. The reported runs isolated session state and matched all 724 replay prefixes.
- **Search priority has limits.** Six protected searches for a restricted terminal driver lacked a checked pickup and one resort search lacked a checked Pool stop. Six produced valid contextual alternatives and one produced no offer. On the main grid, six of 87,430 overlapping six-offer windows lacked Standard under Balanced, versus 51,668 of 87,388 under Current. For ten-offer windows the counts were zero of 68,998 and 29,450 of 68,956 respectively.
- **Longer detours weaken protection.** Repeat all 12 sites in blocks `8j + (j mod 8)` for j from 0 through 47. At 1.55, Balanced missed Standard immediately on 112 of 1,149 protected searches. Route checks failed at 72 destinations, 38 first pickups and two intermediate stops. The one session without Standard had only seven valid offers for a restricted terminal driver. All 571 sessions with at least ten offers included Standard. Valid offers fell to 94.74% on Balanced and 94.57% on Current.
- **The denominator changes the interpretation.** Activity matches use the model's own directional windows. Among successful contextual rules, Current reached 36.35%, Static 34.04% and Balanced 37.95%. Across all offers the corresponding shares were 32.55%, 25.54% and 28.48%. Balanced made room for ordinary rides. These percentages measure adherence to assumed windows, with no observed passenger arrivals for comparison.
- **Fare mix differs from repricing.** Uplift is `100 × (total quotes / total at 1× − 1)` for the same jobs. Current reached 48.85% and Balanced 49.15%, despite the lower Balanced mean quote. Each arm averaged 8.78 seconds of scheduled wait. The wet-heavy grid and custom fares limit generalization to normal play.

### Recalculate the comparisons

Run [compare.py](compare.py) with Python 3 from this directory. It reads only [aggregates.csv](aggregates.csv), uses the standard library and writes results to the console.

```sh
python -B compare.py
```

Each row covers one grid and policy. Count failed searches in `tries`, valid cards in `offers`, visible ordinary cards in `standard` and sessions without one in `absent`. Divide `empty6` and `empty10` by their corresponding within-session window counts. Windows overlap and exclude failed searches. Subtract `immediate` from `guards` for protected misses. Divide totals `pickup_m`, `quote` and `base` by offers for mean approach and in-game gross prices at the existing rate and 1× respectively. Both prices include supplements. `p90_m` is the saved nearest-rank percentile. `aligned` counts matches among `contextual` rule successes before transfer classification. Blank means unmeasured.

For the paired interval, pool valid offers across the twelve sites in each block. Subtract Current's mean pickup from Balanced's. The 384 differences had mean −163.989 m and sample standard deviation 105.200 m. Use `mean ± 1.96 × SD / √384`. This describes variation across synthetic blocks. The script reproduces pooled comparisons only. Replaying routes or recomputing percentiles and paired moments requires the separate study inputs.

## Guidance, hypotheses and next action

The phased proposal starts with the current controls and failure fixtures. Isolate the calculation, then bound spatial searches and compare policies silently before changing visible offers. Update protection on actual display. Add preferences and passive guidance before optional alerts. Test moving drivers and rehearse rollback. Repeat the matched grid and detour subset with the candidate’s own logic and fresh seeds to check for overfitting. Keep regional pricing separate. In the study a capped 10% hotspot premium raised aggregate quotes in the top three areas by 8.01%.

Rank sites before route results. For each tag, sum `1 / (1 + (distance / 750)²)` across eligible origins 200–1,200 m away to obtain K. Sum `K / (K + 2) × T × W` across tags using pickup activity, including outbound residential commutes. Untagged slots contribute `0.45 × K / (K + 2)`. Scale the total by `1 + 0.4 × (rate − 1)`. Count failed searches against nearby availability.

Within matched blocks, the three highest-ranked locations yielded pickups within 1.2 km in 87.95% of opportunities versus 58.40% elsewhere. Location alone reached 87.79%. With a rate ≥1.25×, compare lower-ranked sites to top-three sites 300–1,500 proxy road metres away with ≥25% stronger scores. Select the highest `score / (1 + travel metres / 1500)`. Across 340 relocation comparisons, moving cost 1,021 m to save 271 m on the first pickup. Most began near transit. No first pickup broke even on session means.

Test passive advice first. Proposed alerts need two valid 15 s samples, 20 s idle, three minutes between alerts, ten minutes for the same area and at most two per 15 minutes. Suppress alerts during offers, work and holds. No qualifying simulated wait alone reached the idle threshold. Compare moving routes and category loss before considering a premium.

**Native gameplay and unverified APIs.** No native trial or measured demand distribution. Road connectivity, timing, player acceptance, earnings, spawn success and [map rendering](../vise/README.md) remain open. The experiment supports a hypothesis about nearby opportunities only.

Location data credit goes to [Ober Driver](https://github.com/armaku-mods/OberDriver) (© 2026 armaku), [gtadb.org](https://gtadb.org) and contributors, with RydeME R1 annotations. The study derived counts and simulated distances from those locations under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
