# Dynamic Demand

[Research register](../README.md) · Dispatch simulation · **v0.7.0** · Simulation complete · phased plan proposed

RydeME source · `testing/v0.5.5-dev.14` at [`975a1103502b9b006243120f53b14f5d8d2e96c8`](https://github.com/diskondire/RydeME-Partner/tree/975a1103502b9b006243120f53b14f5d8d2e96c8) · 26 December 2026

**Balanced is the proposed next experiment.** It preserved ordinary offers and shortened pickups on a synthetic grid. Static achieved slightly shorter pickups. Balanced added more time-specific trips among contextual selections. Neither model has measured player earnings.

## Confirmed source findings and owner-approved scope

The [roadmap](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/ROADMAP.md#L20-L21) groups time and location weighting, dispatcher guidance and locked quotes under v0.7.0. Native map visualization belongs to v0.7.1. No algorithm or markup is approved. The [demand sample](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/dispatch/demand.luau), [purpose planner](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/dispatch/context.luau), [party logic](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/dispatch/group.luau) and [service chooser](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/dispatch/tiers.luau) are separate. Count Standard by the **final displayed purpose** after route retries and transfer classification.

## Offline design

Use dev.14 Luau through luau-web 1.5.1 under Node 24.18.0, [mock host](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/tests/mock.luau), real location index and quote functions. Isolate caches and marks per session. Use planar gate-to-gate distance × 1.20 plus gate offsets. Advance freshness by three game minutes per opportunity with a fixed demand sample. No actual cab movement or completed-trip feedback.

- Cross 12 sites (terminal, hotels, nightlife, offices, retail, residential, transit, leisure, resort, rural, west town, mixed), eight configured clock bands, six rain levels (0, 0.10, 0.35, 0.60, 0.85, 0.97) and eight profiles. Use new, restricted, short Solo, long XL, no donor, premium, motorcycle and custom fare cases. Include all 24 hours. Five of six weather inputs are wet by design.
- Use 384 matched clock/weather/profile blocks. Seed zero-based block `b` with `739391 + 10007b`. Match clock, site jitter (±110 m per axis), driver, service and length inputs across arms. Reseed external draws with block seed + 131 × step. Let offer histories diverge. Run 24 opportunities per session, 4,608 sessions per arm, 110,592 opportunities repeated across five arms. Of 552,960 evaluations, 552,263 produced offers.
- Current draws Standard first at 6% dense or 14% sparse. Product multiplies all signals in one lottery. Local uses a separate 16%/20% Standard draw, multiplied by 0.55 immediately after Standard. Cap each contextual rule at the greater of 32% and 1 divided by eligible rule count, redistributing surplus proportionally.
- Balanced adds a protected Standard attempt after five visible contextual offers. Exclude airport and stay slots for that attempt. If it fails, allow valid alternatives and keep protection due. Static uses the same protection without the extra activity or weather terms.

For Local and Balanced, weight each direction by `F × R × B^0.82 × A^0.65 × (Z × T × W)^0.55`. Use source direction probability F, period and priority weight B including repeat suppression, and tile availability A. R is `0.12 + 0.88 / (1 + (d / 1250)²)` for nearest eligible origin d in metres. Z is `1 + 0.6 × min(1, n / 4)` for n eligible origins within 1,200 m. W is 1 plus affinity times the existing rain bonus. T defaults to 1. Windows below exclude the end hour.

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

## Guidance, hypotheses and next action

The phased proposal starts with the current controls and failure fixtures. Isolate the calculation, then bound spatial searches and compare policies silently before changing visible offers. Update protection on actual display. Add preferences and passive guidance before optional alerts. Test moving drivers and rehearse rollback. Repeat the matched grid and detour subset with the candidate’s own logic and fresh seeds to check for overfitting. Keep regional pricing separate. In the study a capped 10% hotspot premium raised aggregate quotes in the top three areas by 8.01%.

Within matched blocks, the three highest-ranked locations yielded pickups within 1.2 km in 87.95% of opportunities versus 58.40% elsewhere. Location alone reached 87.79%. Across 340 relocation comparisons, moving cost 1,021 m to save 271 m on the first pickup. Most began near transit. No first pickup broke even on session means.

Test passive advice first. Proposed alerts need two valid 15 s samples, 20 s idle, three minutes between alerts, ten minutes for the same area and at most two per 15 minutes. Suppress alerts during offers, work and holds. No qualifying simulated wait alone reached the idle threshold. Compare moving routes and category loss before considering a premium.

**Native gameplay and unverified APIs.** No native trial or measured demand distribution. Road connectivity, timing, player acceptance, earnings, spawn success and [map rendering](../vise/README.md) remain open. The experiment supports a hypothesis about nearby opportunities only.
