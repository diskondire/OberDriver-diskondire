# Moving drivers and dispatcher timing

[Dynamic Demand](README.md) · [Phased proposal](proposal.md) · [Aggregate counts](moving.csv) · [Arithmetic check](movement.py)

**26 December 2026 · v0.7.0 research · Offline only**

Source branch `develop` at [`6872c28116b78c23337abf8daf023da16b013fd8`](https://github.com/diskondire/RydeME-Partner/tree/6872c28116b78c23337abf8daf023da16b013fd8). The application tree at this checkpoint matched the earlier dev.14 study. Later changes to `develop` are outside this comparison.

**Recommendation.** Keep Balanced as the candidate for time-specific variety and Static as the distance benchmark. Both protected ordinary rides. On shifts with simulated acceptances, Balanced cost about nine more metres per pickup than Static and improved directional activity matches by 3.97 percentage points among contextual rules. Keep unsolicited alerts off. The proposed timing left almost no opportunity for advice at the profiles' original waits.

## What changed

Use the [same planner, location index, driver profiles, five wet inputs plus dry, and eight starting periods](README.md#offline-design). Keep rain and profile fixed per session, advance one game minute per six simulated seconds and recalculate eligibility at each new position. Each full study uses 384 time, rain and driver blocks of twelve starting locations, with 24 attempts per session. Match random inputs within each study. Only the matched circuits hold later positions and clocks equal across policies.

| Study | Base seed | Movement and exposure |
|---|---:|---|
| Route A and Route B | 37000019 and 73000031 | Independently jittered, bidirectional city, west and resort circuits through the study anchors. Sample every 120 seconds plus the scheduled wait, travelling at 6–12 m/s. Each gives 110,592 attempts per policy. |
| Shift | 127000033 | Simulate acceptance on a 75% draw per valid offer. Continue from the final planned drop after a four-second response, 30 seconds of dwell and proxy travel at 12 m/s. Move toward a seeded anchor at 6–10 m/s during idle waits. Destinations and subsequent clocks can diverge. |
| Shift 400% | 127000033 | Repeat Shift with the player wait scale set to its 400% maximum. This tests sensitivity to available time. |
| Detour | 37000019 | Repeat the rotating one-eighth subset of Route A with the road factor raised from 1.20 to 1.55. Each policy receives 13,824 attempts. |

Use the earlier block formula with the new base seeds. For one-based site j and step i, add `31000000 + 101j` to the block seed for circuit movement and `50000000 + 997i` for wait and acceptance. Keep the earlier service, wish and route streams. Count failed searches against coverage. Use valid first-pickup lengths for distance and final headings for absence. A valid offer represents first display. Windows overlap within a session.

## Pickup distance and ordinary offers

The 1,368,576 policy evaluations include matched repeats and sensitivity checks. Each of the two shifts has 110,592 attempts per policy. On Route A, 93,721 of the 105,984 consecutive starts crossed a 1 km tile boundary. On Route B the count was 93,666. On Balanced shifts, drivers changed tiles 76,554 times, with 83,166 simulated acceptances.

| Matched movements | Current mean / p90 | Static mean / p90 | Balanced mean / p90 | Sessions without Standard, Current / Static / Balanced |
|---|---:|---:|---:|---:|
| Route A | 949 / 1,509 m | 833 / 1,379 m | 837 / 1,385 m | 870 / 0 / 0 of 4,608 |
| Route B | 950 / 1,501 m | 834 / 1,381 m | 839 / 1,388 m | 752 / 0 / 0 of 4,608 |
| Detour | 1,204 / 2,144 m | 1,056 / 1,774 m | 1,064 / 1,777 m | 91 / 0 / 0 of 576 |

**Replicated tradeoff.** Against Current, Balanced reduced mean pickup by 11.86% and 11.72% on the two fresh circuits. Against Static it cost 0.51% and 0.58% in distance for 4.53 and 4.37 percentage points more directional matches among contextual rules. Neither circuit yielded an alert on any policy.

**Detour warning.** The proposed 0.5% six-offer gap threshold came from the stationary subset. Applying it to moving detours flags both candidates. Static missed Standard in 84 of 10,531 six-offer windows (0.80%), Balanced in 83 of 10,536 (0.79%). Neither had a ten-offer gap. Of 1,433 protected Balanced attempts, 131 missed immediately. Destination checks accounted for 119 failures, first pickups for eight and intermediate stops for four. Investigate those route checks before increasing the reserve. Keep all eligibility gates.

| Original profile waits, simulated shifts | Current | Static | Balanced |
|---|---:|---:|---:|
| Valid offers of 110,592 | 110,573 | 110,566 | 110,569 |
| Median / mean / p90 pickup in metres | 788 / 993 / 1,708 | 696 / 857 / 1,479 | 698 / 866 / 1,502 |
| Standard share | 7.53% | 22.64% | 22.61% |
| Sessions without Standard of 4,608 | 834 | 0 | 0 |
| Ten-offer windows without Standard | 33,745 / 69,101 | 0 / 69,094 | 0 / 69,097 |
| Sessions without airport transfers | 5.40% | 12.17% | 12.63% |
| Sessions without Nightlife | 5.51% | 11.05% | 10.09% |
| Sessions without Transport connections | 18.36% | 24.33% | 23.33% |
| Activity matches among contextual rules | 38.83% | 36.94% | 40.91% |

Balanced shortened mean shift pickups by 127 m against Current. The approximate paired interval was 115–139 m shorter. Against Static it was 4–14 m longer. These intervals describe paired differences across 384 simulated blocks using the earlier method. They cannot establish player outcomes. Among **all offers**, activity matches were 35.84% Current, 28.46% Static and 31.52% Balanced. The directional windows are model assumptions.

**Observed failures.** Four of 10,082 Balanced shift protections missed Standard on the initial attempt. All four failed at additional pickups. Three six-offer gaps remained and the longest run was six. Record destination, intermediate pickup, access and route failures separately from a low selection probability. Category absence alone cannot tell which offers were feasible. These tests end before passenger selection or boarding.

## Can an alert arrive in time?

Observe every policy without changing a driver's decisions. Rank the actual location against the twelve fixed reference anchors at the same time, weather and donor eligibility. Use the [existing score](README.md#guidance-hypotheses-and-next-action) and require at most two strictly higher anchor scores. Two high samples 15 seconds apart in one kilometre tile at ≥1.25× enable passive guidance. Apply the [proposed](proposal.md#recommendations-and-notifications) 20-second idle threshold, cooldowns and repeat suppression for opt-in alerts. Check idle time between refreshes while the sample remains fresh.

Use only time before the search. After a decline, [planning can begin immediately](https://github.com/diskondire/RydeME-Partner/blob/6872c28116b78c23337abf8daf023da16b013fd8/rydeme-partner/scripts/rydeme/lib/rides/ride.luau#L640-L666) and a ready card blocks tips. Stop each tip at interruption, search start or 15 seconds. An alert scores as **useful** if it lasts at least five seconds, the driver remains in the same tile at dispatch and the next attempt produces a checked pickup within 1.2 km within 60 seconds of the tip. A failed search counts against it. This is a timing and proximity proxy. No driver response was observed.

- **Original profile waits.** On shifts, Current and Balanced produced zero alerts. Static produced one useful alert when an 80-second motorcycle wait crossed from quiet hours into morning peak. All 181 Balanced passive indications had less than five seconds before planning. Even an accurate area score can be too late.
- **Long waits.** At 400%, useful alerts numbered 2,007 of 4,093 on Current, 2,086 of 4,209 on Static and 2,022 of 4,130 on Balanced. Of the Balanced alerts, 3,992 correctly anticipated a nearby pickup. The first disqualifying reason was short visibility for 1,545, departure from the tile for 497, lateness for one and a distant pickup for 65. The 2,022 useful cases amount to 18.28 per 1,000 attempts.
- **Controls.** At 400% on Balanced, geography alone gave 1,993 useful alerts out of 4,104. Checking the full score only on refresh ticks yielded 694 of 1,372. At original shift waits, a score taken at dispatch predicted a nearby pickup 95.98% of the time versus 96.09% using geography alone. Neither prediction was available as a timely alert in most cases.

## Recalculation and limits

Run `python -B movement.py` from this folder. The standard-library script reads 15 aggregate rows, recalculates pickup means, absence counts, activity shares, alert precision and relative changes. Each row covers one policy in one study. Metres are summed over offers. Median and p90 are saved nearest ranks. The no-category fields count sessions, the gap fields count overlapping windows and failed protections refer to the first guarded attempt. The full and place fields count positive forecasts at dispatch. Alert and Home counts require prior samples. Zero events have undefined precision. The raw traces needed to replay movements, re-estimate percentiles or recompute intervals remain private.

Input comparisons, eligibility and quote checks passed. The first, middle and last blocks of each study and policy replayed identically in fresh simulator instances. The route probe maximum remained 36. The earlier 1,920-row diagnostic was still exceeded in three Balanced shift attempts. No frame timing can be inferred.

The simulated loops can cross obstacles. Proxy roads, fixed speed, independent acceptance, constant ratings, clock scaling and heavy rain exposure affect the results. No native road connectivity, user impressions, frames, trip completion, actual waits or earnings were measured. No notification was delivered. A future authorized check should compare moving routes with the same profile settings, preserve the wait schedule, and time when Home guidance could actually be read. No gameplay change, wait extension, rate change or release is approved here. The [source credits](../../../rydeme-partner/README.md#credits) apply to the location-derived aggregates.
