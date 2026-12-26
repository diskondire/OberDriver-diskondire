# RydeVans Test · v0.6.1-dev.1

Open **Developer → Overview → RydeVans Test** at the bottom of the phone while offline. Use VISE 1.0.0 on game 1.0.2.1. The test uses real NPCs. It does not start dispatch, pay fares or award progress. Avoid other spawning tools during a trial. Keep the same driver, vehicle and save throughout.

1. Drive an empty Vapid Shuttle to a clear, level bay. Remain in the driver seat. Choose **Parked**, four passengers and the **Spawn side**. Select a row to change it.
2. Select **Check seats** and wait for the check to finish. Confirm an open strip 3 m wide along the selected side, extending 4 m forward and back from the Shuttle centre. Avoid traffic, walls and obstacles. The Developer test uses vehicle-relative X/Y with ground height and checks for nearby people and vehicles. Road markings and pedestrian navigation data no longer decide placement. When the strip and exits are clear, select **Bay clear / Start test**. Stay still for boarding, the hold, automatic unloading and cleanup. Repeat with five only after the first run passes.
3. For **Journey**, inspect both curbs first. Start at VCIA Central lower or Banner Hotel according to the selected direction. Wait for **Drive** before moving. Follow the roads manually. No route is set. At the destination, stop for at least three seconds on the correct level. Reopen the phone, check the curb and select **Exit clear / Unload**.
4. To end early, park safely and use **Cancel test**. Closing the phone does not cancel. Wait for cleanup before changing profiles or reloading. Stop testing on unresolved cleanup. Look for \`[RydeVans]\` in the local VISE log.

The menu and backend have offline coverage. Boarding, travel, unloading and cleanup need in-game verification. Run \`node tests/context/run.mjs vans061\` for the controller and \`node tests/rydevans061/native.mjs\` for the backend guards.

## Original offline menu proposal

**Recommend a dedicated Developer entry first.** Keep the existing dispatch and player service list unchanged while vehicle access and the full journey are being tested. The labels below are mockups. The runner exercises menu actions in memory, with no game UI or installation.

### Developer entry for testing

```text
Developer Home → RydeVans Test
  TEST ONLY     No saves, pay or progression
  Vehicle       Vapid Shuttle • simulated
  Party         5 riders   [4 / 5]
  Transfer      VCIA Central lower → Banner Hotel
  Direction     [Reverse]
  [Start test]                   [Back]

RydeVans Test • Boarding
  Seated        4 / 5
  Depart        Locked until all five match
  [Cancel test]

RydeVans Test • Cleanup
  Waiting for rider release
  Return to Developer Home when clear
```

Back before booking returns directly. Back or Cancel after booking aborts the trip and waits for release. A forced departure with a partial party fails. A changed seat or wrong destination also fails. A completed or aborted session clears its references and returns to Developer. No ordinary dispatch resumes automatically.

### Possible later player entry

```text
Partner → Services → RydeVans
  Eligible vehicle required
  Airport ↔ Hotel only
  [Go online for RydeVans only]   [Back]
```

Defer this entry until native certification, owner fare approval and separate review of normal save, dispatch and payout integration. The player would select availability and accept an eligible offer. Manual route and party controls belong in Developer.

### Reproduce

From `rydeme-partner`, install dependencies with `npm ci --ignore-scripts --omit=dev` and run `node tests/rydevans061/check.mjs`. Append `cancel`, `partial`, `lost`, `abort` or `wrong` to show a failure trace instead of the successful five-rider trace. Each run checks 24 cases across four and five passengers, two directions and six outcomes. The simulated trip uses 805 m and a 300 m approach. The first rejected release deliberately tests the cleanup lock.

[vans.luau](vans.luau) accepts only the Vapid Shuttle and uses the [offline policy](policy.luau) with synthetic clearance. [Tests](vans_cases.luau) block other services, the Rental Bus, residential stops, invalid party sizes and restarting during cleanup. There is no host connection, storage, dispatched offer, real payment, history, XP, rating or streak update. The simulation discards the internal receipt. It assumes travel and release signals and cannot demonstrate runtime isolation or physical access.

Vehicle names stand in for native identifiers. Verify the actual vehicle, seat order and both curbs in game before allowing a native trip.
