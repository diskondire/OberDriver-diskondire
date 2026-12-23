# Legacy driver 0.1.5

> Archived release instructions for this build only. See the [driver guide](../../rydeme-partner/README.md) for current installation and recovery.

This test build combines the 0.1.4.4 changes and demand pricing in one update from managed 0.1.4.3. No intermediate install is required. Targets Windows, VISE 0.9.0, game 1.0.2.1 and VODKA 0.7.7.

## Install and roll back

1. Close the game and launcher. Keep the existing Pro scripts and hidden version receipt together. Leave the original driver disabled.
2. Run the 0.1.5 Python installer from its download location with Python 3. Select **1** to check a managed copy. Press Enter to use the suggested game folder, or enter the folder that contains `scripts`.
3. Run it again, select **2**, confirm the folder and type **YES**. Look for the 0.1.5 verification message. On a mismatch, stop and restore a clean matching installation. Do not delete the receipt.
4. Start the game. Look for the version 0.1.5 startup message in `vise.log`.

To remove this update, close both programs and run the same file with **3**. It restores the 0.1.4.3 receipt and prior script bytes, removing three added modules. It leaves existing ride history, game saves and settings in place. For full removal continue reversing earlier managed updates in order and use the original installer to uninstall. Avoid editing managed files, even line endings. Manual changes prevent hash-checked rollback. Use a separate development copy for tuning.

## What changed

- **Home** shows Searching for riders, current demand, clock period, weather, surge and estimated dispatch delay. Open Nearby Services with Down and Select. Up and Down choose an action. Left and Right change tabs. Back returns to the parent page, then Home, then exits. The phone controls use the same offer as the HUD. Explicit acceptance still lasts 30 seconds.
- **Vehicle and Settings** show normal changes in place. Warnings and trip events retain notifications. Serious warnings supersede stale notices. The dynamic comfort meter stays hidden during calm driving.
- **Activity** keeps the history and summary table. Select a row for pickup outcome, damage, driving events, comfort, net earnings and a suggestion for next time. Driving insights reads at most ten recent jobs across saves when opened. It excludes unavailable measurements. Highest earnings ranks services by total paid. History is read-only for payments.
- **Career** shows a partner programme preview. Decals, rewards, insurance and wallet transactions remain proposals.
- **Nearby Services** finds the closest mapped fuel station or Pay 'n' Spray using straight-line distance. It starts GPS only. Refuelling and repairs still use the game's own interactions. The route ends within 40 m at under 4 m/s. During a booking it then switches to pickup. Use **Skip stop and go to pickup** to leave early. The pickup clock keeps running. A stop cannot be added after a request appears.

## Pricing and configuration

The tuning tables live in the legacy driver configuration module. The driver app controls individual service preferences and driving sensitivity. Detour mode is session-only.

**Fare** = round(($12 + $15 per planned km) × service rate × surge). Time and rain premiums add together before the 2.50× cap. The offer locks the price and shows the extra dollars already included. Acceptance copies the rate into the payment ticket. Tips and deductions use that locked fare. For example, 2 km Economy at 1.75× pays $74 before deductions, including $32 surge. A 15% damage fee costs $11, leaving $63 before any tip.

| In-game start | Period | Added rate |
| --- | --- | ---: |
| 00:00 | Nightlife | 30% |
| 03:00 | Quiet hours | 0% |
| 06:00 | Morning peak | 35% |
| 10:00 | Daytime | 0% |
| 12:00 | Lunch | 15% |
| 14:00 | Afternoon | 0% |
| 17:00 | Evening peak | 50% |
| 21:00 | Night | 20% |

- `demand.periods` transitions over the first ten game minutes of each period. `demand.rain` uses thresholds of 0.05, 0.25, 0.55, 0.80 and 0.95 for another 15%, 25%, 40%, 60% or 70%. The current maximum combination reaches 2.20×. Invalid readings contribute zero for that component. VISE 0.9.0's world director example uses `MISC::GET_RAIN_LEVEL` with `->f32`. The time uses the same hour and minute calls as the journal. No forecasts or storm-type guesses.
- `demand.refresh` caches readings for 15 active seconds. `demand.waits` randomizes dispatch delays. Quiet hours take 25–45 s, normal 12–25 s, 1.10× 8–15 s, 1.25× 4–10 s and 1.50× or higher 2–6 s. Rating delays, planning, HUD readiness and post-failure cooldowns can add time. A scheduled delay does not change mid-wait.
- `stops` gives 60 s for fuel or 90 s for repair plus 90 s per extra straight-line kilometre via the stop. **Smart** skips a proposed job above the 240 s allowance before displaying it. **Allow all** caps the allowance at 240 s. **Pause bookings** waits until navigation ends. Pickup time starts at 60 s plus 90 s per km plus the quoted allowance. Rated drivers at 4.50 or above get 30 s grace. After grace a 10% fee applies, then the job cancels after another 30 s.

### Collision policy

Use the larger loss in body or engine health since boarding, in percentage points. Existing damage is excluded. A reached ceiling stays until the ride ends, even after repair. Lower comfort from driving can still trigger a service-specific exit.

| Loss | Comfort ceiling | Fare deduction | Max review |
| ---: | ---: | ---: | ---: |
| 1 | 90% | 0% | 5 |
| 5 | 75% | 5% | 4 |
| 10 | 60% | 15% | 3 |
| 15 | 40% | 30% | 2 |
| 20 | 20% | 50% | 1 |
| 25 | Cancel | No payment | 1 |

Tips stop at 15 points. Two separate major impacts can also end a trip. Each requires at least a 10-point single-sample drop, separated by 1.5 seconds free of impacts. The damage toggle disables ordinary damage deductions and comfort caps. Both safety cancellations remain enabled. Rapid slowing stays an optional advisory only.

## Validation and limits

All 54 Luau scripts compiled. Seven local suites passed with a simulated VISE host. They cover phone events, overlay sizing, dispatch, timeouts, ride phases, settlement, safety, legacy stats and reloads. A combined test starts with a fuel route, pauses requests, accepts a rainy peak fare, changes weather, completes the stop and checks the final receipt. The updater passed a read-only installation check and temporary-copy tests for edited files, conflicts, repeat install and byte-identical rollback.

Five runs of 10,000 offline idle ticks had median times of 76.73 ms on 0.1.4.3 and 78.82 ms on the combined development build. The extended booking card peaked at 114 sprite calls in the renderer test. These are mock CPU and draw counts. Live frame times, VISE limits, rain calibration, map entrances and hardware controls still need testing. Facility elevations are estimates from nearby destinations. A player waypoint can take precedence over the mod route. Old receipts may lack new metrics. Missing health samples cannot establish a collision.

## What to test

- [ ] Start a shift. Toggle settings quickly. Check for stale alerts and press B or R from Settings and again from Home.
- [ ] Compare a dry mid-day offer with a rainy evening offer. Verify the bonus is included once. Change the weather before drop-off and compare the receipt with the offer.
- [ ] Select both stop types. Test Pause bookings, Smart and Allow all. Check the extra seconds, GPS handoff and Skip stop. Report any misplaced entrance with its displayed name.
- [ ] Decline an offer, let another expire, then accept one with the HUD. Verify only the accepted ride starts and the timer survives opening the phone.
- [ ] In a disposable test session, compare pre-boarding damage with new damage after boarding. Check comfort caps, rating, fees, safe exits and no reward on cancellation.
- [ ] Open Activity, Ride summary, then a trip. Check Back returns to the table. Check Driving insights, old receipts, save reload and no double credit.
- [ ] Compare similar one-minute idle, offering and driving segments in `vise.log`. Look for driver tick averages and longest ticks, script errors and dropped lines.
