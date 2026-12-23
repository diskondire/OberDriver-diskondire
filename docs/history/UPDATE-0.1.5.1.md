# Legacy driver 0.1.5.1

> Archived release instructions for this build only. See the [driver guide](../../rydeme-partner/README.md) for current installation and recovery.

The combined Career and Journey Performance update for Windows, VISE 0.9.0 and game build 1.0.2.1. Upgrade directly from managed 0.1.5.

## Install and rollback

Close GTA VI and the launcher before installing or rolling back. Run the 0.1.5.1 installer with Python 3 from Downloads. Check the detected folder and receipt above the menu. Use **F** for another folder. **1** installs immediately after validation. **2** checks only. **3** restores 0.1.5. No extra confirmation is required. Keep this updater for rollback. Leave the original driver disabled.

The updater verifies all managed files, refuses local edits and checks the reverse patch. It restores completed writes on a handled installation error. Keep backups in case of power loss. The updater changes eleven existing scripts, adds the journey module and swaps the version receipt. To uninstall older managed releases, roll back the updates in reverse order before using the original uninstall procedure.

Choose **4** for the interactive checklist, even while the game runs. It saves checked items to local application data in the legacy app folder as tests-0.1.5.1.json. If Tk is missing, the same list prints in the terminal.

## Changes

- Career shows the next milestone, progress, pickup protection and dispatch status. Dispatch delays appear on Home. Ratings start affecting dispatch at three reviews. Pickup grace requires a displayed 4.50 average and at least one review.
- Repair navigation stays active within the 40 m workshop area until the lower of available body and engine readings rises at least one displayed percentage point from its lowest reading on that route or reaches 100%. This estimates repair from health. If no reading is available, skip the stop from the job screen. The pickup deadline continues running. Fuel retains proximity-based arrival.
- Passenger creation uses the existing VISE path. A new log separates slow creation calls over 16 ms from other setup work. No live improvement is claimed.
- Damage since boarding uses the larger loss of body or engine health. Comfort below the tier floor can end a ride earlier. Two major collisions also cancel the ride. A major collision loses at least eight points within an impact burst. A gap of 1.2 seconds separates bursts. Safety cancellations remain enabled when ordinary damage penalties are disabled.

| Service | Health points lost before cancellation |
| --- | ---: |
| Saver | 30 |
| Economy and Economy XL | 25 |
| Comfort | 22 |
| Premium and Premium XL | 20 |
| Moto and Executive | 15 |

### Journey Performance

Enable under Settings before accepting a booking. Off by default. The app shows progress and the HUD briefly shows changes without a destination countdown. The existing pickup clock and 60-second stationary cancellation remain separate.

- The target starts at 30 seconds plus 65 seconds per planned kilometre. Morning and evening peak add 15%. Rain adds 10% or heavy rain adds 20%. These allowances add together and are fixed when the destination leg begins.
- Traffic is estimated from movement. After 50 m of new progress and a moving sample at 4 m/s or more, slow travel below 4 m/s can earn 0.75 seconds per sample for up to 16 roughly one-second samples. Credit applies after another 8 m of progress and is capped at 25% of the original target. This cannot distinguish every traffic light from a deliberate stop. Mid-trip status uses straight-line progress and can fluctuate on winding roads.
- On-time completion earns 10%, rising to 15% for a clean ride with at least 95% minimum comfort and no recorded incidents or impacts. Finishing up to 15% over target earns 5%. A longer delay earns zero. There is no bonus for arriving faster. Existing tips and ratings still apply.
- Late pickup, at least one point of recorded damage, sustained speeding, cancellation or final comfort below 80% disqualify the bonus. The independent speed check still applies if ordinary speed feedback is off. The bonus uses net fare before tip. Fare, bonus and tip share one payment. Activity shows the extra amount separately from surge.
- Tune journey and condition in the legacy configuration module on a development copy only. Managed updater checks require unmodified files.

## Offline validation

Run npm ci --ignore-scripts and npm test from pro. All 55 scripts compiled and eight simulated suites passed. Tests include split impacts, all service thresholds, manual skip, automatic workshop handoff, bonus eligibility, traffic limits, duplicate credit prevention, cancellation and reloads. Temporary-copy installer tests covered both versions, local edits, conflicts, repeated installation, a simulated write failure and byte-identical rollback. The checklist saved and reloaded in a hidden Tk window. Live UI, handling, weather calibration, workshop readings and frame timing still require testing.

## What to test

### Start here

- [ ] Launch the game. Check vise.log for the v0.1.5.1 startup message.
- [ ] Check that earnings, rating, ride history and settings survived.
- [ ] Open Career. Check the next milestone, progress bar and benefits.
- [ ] Press B or R once to return Home and again to exit.
- [ ] With Journey performance off, finish a ride. Expect normal pay.
- [ ] Open Settings and move Up from the first row. Enable Journey performance.

### Journey

- [ ] Accept a job from the HUD. The pickup countdown should still appear.
- [ ] After boarding, look for On time and no destination countdown.
- [ ] Drive smoothly. Check Activity > Ride history for a bonus of up to 15%.
- [ ] After 50 m of progress, crawl or stop briefly and move on. Check traffic time in Ride performance.
- [ ] Try a longer detour. A delay should reduce only the bonus, without an extra fare deduction.
- [ ] Compare the payment and history. Reopen the app and confirm no second payment.

### Repairs

- [ ] Use a slightly damaged eligible vehicle. Select Nearby Services > Repair, then Allow all before taking a job.
- [ ] Accept a job before reaching the shop. Stop there without repairing. Look for Awaiting repair.
- [ ] Check that the pickup timer continues while GPS stays at the shop.
- [ ] Repair the same car. GPS should switch to the passenger after health improves.
- [ ] On another ride, test Skip stop and go to pickup. Confirm the pickup route returns.
- [ ] Try Fuel. Its route should still switch at a slow arrival.

### Safety & stability

- [ ] Use a separate test save for destructive checks. A cancellation affects your rating.
- [ ] Check a small impact. Comfort should drop and stay capped after smooth driving.
- [ ] Compare total damage limits. Economy 25, Comfort 22, Premium 20, Executive 15 points.
- [ ] Try two separate 8-point impacts over 1.2 s apart. Stop safely. Expect cancellation and no pay.
- [ ] Drive through three pickups. Note any hitch and compare driver spawn hitch and ticks in vise.log.
- [ ] Optional rollback with the game closed. Option 3 restores 0.1.5 and option 1 reapplies the update.
