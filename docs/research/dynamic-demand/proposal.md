# Balanced demand proposal and regression criteria

[Study and aggregate comparisons](README.md) · [Roadmap](../../../rydeme-partner/ROADMAP.md) · [Master specification](../../ai/master-specification.md)

**Decision sought for v0.7.0.** Compare Balanced with Static and Current at existing fares and waits. Keep Static if directional activity adds little value. Keep Current if neither alternative passes. The roadmap includes pickup-area surge. Evaluate that separately using comparison quotes that cannot reach payment. All phases, defaults, limits for new work and acceptance criteria below are proposals. No integrated or native test result exists for Balanced.

The [study](README.md#offline-design) used the historical `testing/v0.5.5-dev.14` source at `975a1103502b9b006243120f53b14f5d8d2e96c8`. This documentation targets `develop` at `68e9c25612670279e050dd6ba8ca034f6a60628d`, via the detached folder migration `0d843575820d3964ff18bf96e68f241429954d19`. Recheck eligibility, storage and dispatcher behavior against the eventual implementation commit.

## Phases and exit checks

Each row depends on the previous checks. R01–R18 identify proposed regression cases.

| Phase | Deliverable | Tests required before advancing |
|---|---|---|
| 0 · Controls | Keep Current as default. Separate first draw, checked route, final heading, first display and settlement in bounded session diagnostics. | **R01** Repeat the same seed with isolated marks and caches. Verify identical control traces. **R02** Exercise early route outage, invalid geometry, pause and reload. Record inherited failures separately. Release handles once, with no phantom booking or payment. |
| 1 · Policy | Calculate [directional weights](README.md#offline-design) from a fixed snapshot. Reuse the service, length draw and party roll through retries. | **R03** Cross midnight, price ramps and rain boundaries, including missing weather. **R04** Normalize zero to eight eligible rules, including reversal, skew and repeats. **R05** Cross all profiles with disabled services, donor loss and unavailable seats. **R06** Exercise both directions, transfer precedence and fallback after three failed special purposes. |
| 2 · Cost | Compare indexed lookups with the exact offline scan. Observe Current without changing its choices. | **R07** Match origin counts and nearest distances at tile borders, 200 m, 1,200 m and approach ceilings. **R08** Stress cold and warm starts, 10,000 plans, repeated declines and stale caches. No additional gameplay draws, route calls, marks, storage writes or messages in observation mode. |
| 3 · Visible offers | Enable Static or Balanced in isolated trials with advice off. Lock one quote and deadline when presented. | **R09** Alternate HUD, phone, redraws, declines and expiry. **R10** Replay all seven protected failures and the short detour session. **R11** Change driver, world, cab, rating, seats or donor during planning and before acceptance. Reject stale work. **R12** Cross weather, zone and preference changes, partial boarding and duplicate settlement. Preserve terms and credit once. |
| 4 · Driver guidance | Evaluate Home before optional alerts. Keep the guidance switch independent of selection. | **R13** Load legacy, malformed and unsavable settings for each driver. Compare identical offers and prices across modes. **R14** Test one second below and at each timer boundary, stale samples, area changes and re-entry. **R15** Interrupt a tip with a booking, rider or safety message. Preserve prompts, journal, focus and deadline. |
| 5 · Decision | Compare all three policies, then switch advice off and on separately. | **R16** Repeat the grid, detours and fresh seeds using the candidate's own logic. **R17** After separate approval, alternate modes on stationary and moving routes. **R18** Revert during search, queued work, displayed offers and active trips. Cancel incompatible unseen plans, clear tips and preserve displayed terms, receipts, profiles and balances. |

## Dispatch and player preferences

Keep vehicle and service locks, accessible seats, Group choice, Silver Pool reduction, Gold Pool opt-out and length preference, Platinum priority and rating ceilings. Short and Long remain preferences. Apply the decoder's donor gate before spatial weighting. All seven terminal pickups and six of fifteen stay pickups need a donor. Eligible airport deliveries remain possible.

Count one final purpose on the first visible display across all surfaces. A decline or expiry still counts. Ignore hidden cancellations, retries and redraws. After five consecutive contextual displays, try Standard first without airport or stay slots on that pass. If it fails, keep protection due until Standard appears. Permit other checked work. Reset history across drivers, shifts and worlds. Keep Developer fixtures isolated.

Preserve the player's wait scale, three-second first and post-decline floor, existing holds, quiet-hour availability and shared response window. Check eligibility before presentation and acceptance. Quote once at presentation using the current 1–2× rate. Apply supplements once outside surge. Test 25% and 400% waits, 5, 30 and 120 second deadlines, custom rates and minimums.

## Recommendations and notifications

Offer a per-driver phone setting with **Off**, **Home only** (proposed default) and **Home + alerts**. Preserve today's demand level and rate in every mode. Keep legacy profiles readable, respect edit locks and retain the prior choice on write failure. Missing or invalid settings never enable alerts.

1. Require two fresh samples 15 seconds apart at ≥1.25× with strong nearby eligible supply. Compare the full score against a location-only ranking in similarly dense areas on unseen routes. Prefer the cheaper calculation if the observed 0.16 percentage point advantage disappears. Suppress unreliable advice.
2. Suggest staying nearby. Mention a venue only when eligible in that direction. Never set a waypoint or promise earnings. Require 20 continuous idle seconds for an alert. Allow one every 180 active seconds globally per driver, 600 per area and at most two per rolling 900 seconds. Pause freezes timers. A brief sign-out preserves cooldowns.
3. Require a newly qualifying area or two lower samples before the same area can qualify again. In the earlier timer test one continuously high area produced six notices per hour. This stricter repeat rule still needs testing. None of 23,112 qualifying scheduled waits alone reached 20 seconds. Never delay an offer for advice.
4. Discard a pending tip after 15 seconds or on interruption. Suppress it during phone use, competing prompts, safety holds, service navigation, fueling, queued or visible bookings and active trips. Keep tips separate from rider banners and history. Use Home only if native delivery is unavailable or alerts prove unhelpful.

## Proposed acceptance criteria

| Evidence | Decision threshold |
|---|---|
| Original 110,592 opportunities per policy | ≥99.7% valid and no more than 0.2 percentage points below Current. Mean approach ≤1,200 m, p90 ≤2,200 m and ≤12% over 2 km. Mean quote within 3% of Current. Identical priced inputs must agree exactly. |
| Visible variety | Standard at 20–28% overall. No session or ten-offer window without Standard on the original grid. At most 0.1% of six-offer windows without it. Explain every overrun. Never relax eligibility to pass. |
| Against Static | Gain ≥2 percentage points in contextual activity matches with ≤3% longer mean approach and ≤0.2 percentage points lower coverage. Review fresh seeds and moving routes. Flag losses above one point in site or profile coverage or two points in a purpose's share versus the Balanced reference. Inspect Nightlife and connections separately. |
| Detour subset | ≥94% valid, mean approach ≤1,600 m and ≤0.5% empty six-offer windows. Every session with ten or more offers includes Standard. Report shorter sessions separately. |

**Bound the work.** Use small spatial buckets, one pending lookup and one completed summary per driver. Invalidate on movement or eligibility changes. Avoid per-frame scans of 1,352 Standard candidates. Keep one planner, 160 samples per leg, 16 per sampling tick, four live handles, 36 probes per search, 18 seconds, 1,200 ticks and 10–20 second failure backoff. Target ≤8 mean probes on the grid. Preserve the 1,920-row fixture as a diagnostic. Balanced peaked at 1,991. The structural ceiling of `(4 × 4 + 2) × 160 = 2,880` spans attempts and extensions across ticks.

**Measure before rollout.** Proposed incremental planning cost is ≤0.15 ms p95 and ≤0.35 ms p99 per active tick, including lookup work. Limit p95 time to first visible offer growth to 5%. If lookup is late, use existing tile availability and checked routes with protection intact. Suppress uncertain guidance. Repeated fallback fails review. On policy failure, return new searches to Current.

**Native checks still open.** Start with three paired passes per route and mode at terminal, hotel, office, nightlife, residential, transit, rural and resort sites. Include zone crossings, rapid declines and a full shift. Measure actual pickup travel, valid offers per active minute, purpose gaps, missed offers, useful alerts, frame cost and receipt reconciliation. Expand the sample for rare failures. Stop for stale acceptance, ineligible work, lost controls, duplicate payout, leaked handles or sustained timing regressions. No map, additional weather API or native notification behavior is assumed.
