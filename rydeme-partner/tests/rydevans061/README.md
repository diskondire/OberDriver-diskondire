# RydeVans only · Developer dispatch

In an empty Vapid Shuttle, open **Developer → Overview** while offline. Select **RydeVans only** to turn the session filter on. Select **Start testing** and close the phone. The usual booking card, countdown, accept and decline controls apply. Going offline lets you switch the filter off. Changing profiles clears its effect.

- The dispatcher selects the nearer of VCIA Central lower and Banner Hotel for pickup. The other is the destination. Party sizes alternate between four and five on acceptance.
- Follow the pickup route, park on the correct level within 18 metres and leave at least three metres clear on the right. After three seconds the Shuttle checks its seats and starts boarding automatically. Stay parked until the drive instruction.
- Follow the destination route. Stop at the correct level for at least three seconds and wait for automatic unloading. Use the booking card to cancel while stopped. Wait for cleanup before switching profiles.
- Developer rides have no payout or progression. The driver supplies the vehicle. The existing Shuttle boarding backend is in use. Spawner V2 is on hold.

Run \`node tests/context/run.mjs vans061\` for the dispatch integration and \`node tests/rydevans061/native.mjs\` for backend guards. The original offline proposal below is historical.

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
