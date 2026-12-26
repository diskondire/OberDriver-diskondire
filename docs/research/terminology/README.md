# Contextual terminology

[How each surface builds its label](surfaces.md) traces the phone, HUD, notification and receipt paths and lists the remaining native checks.

[Research register](../README.md) · Service and journey wording review · **v0.5.6** · Partial · cross-screen review open

RydeME source · `testing/v0.5.5-dev.14` at [`975a1103502b9b006243120f53b14f5d8d2e96c8`](https://github.com/diskondire/RydeME-Partner/tree/975a1103502b9b006243120f53b14f5d8d2e96c8) · 26 December 2026

**Coverage is partial.** The [roadmap](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/ROADMAP.md) and [naming assignment](https://trello.com/c/sbl90asj) request clearer service subtitles and contextual wording. Evidence below comes from the Career and membership audits, the dispatch study and the linked code. No separate completed cross-screen review was located.

## Confirmed source findings

| Question | Current vocabulary | Meaning |
| --- | --- | --- |
| Which service can the vehicle offer? | RydeBike, RydeLite, RydeGo, RydeXL, RydePlus, RydePlus XL, RydeBlack | [Ride Types](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/dispatch/tiers.luau) depend on vehicle eligibility and enabled services. |
| Who travels together? | Solo, Group, RydePool | [Booking type](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/dispatch/group.luau) describes party and pickup structure. A Pool opt-out does not unlock a service. |
| Why or where is the passenger travelling? | Business, Hospitality, Hotel Transfer, Motel Transfer, Airport transfer | The [planner](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/dispatch/context.luau#L274-L287) resolves the purpose after checking stops. |
| What progress has the driver made? | Bronze through Diamond | [Membership](../membership/README.md) follows completed bookings. A higher vehicle rank and a higher membership mean different things. |

Hospitality is a [Developer purpose option](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/career/profiles.luau#L44) and planning rule. The [stay lookup](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/locations/index.luau#L1382) distinguishes Inn, Motel, Hotel and Resort. A stop at a mapped stay can yield its specific transfer label, with airport precedence. The [offer builder](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/rides/ride.luau#L599-L601) combines the ride name and resolved purpose. The [phone](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/ui/screen.luau#L736) also reads purpose. Replacing the internal rule with a display string could affect repeat suppression and party selection.

## Exposure and offline evidence

| Surface | Available evidence | Still to verify |
| --- | --- | --- |
| Phone and Developer controls | A vehicle-rank failure can say “Higher tier”. The fixture displayed Bike at 0.8× and Plus at 1.6× while prices use 0.75× and 1.65×. | Check precise rates, short subtitles and locked-row reasons for all seven services. |
| Career and [Help Centre](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/ui/help.luau) | Platinum copy implies a price increase. Pool help describes two pickups while routes can support three pickups and up to three destinations. | Review plain-language descriptions against [current effects](../membership/README.md). |
| HUD and notifications | The offer heading exists in code. The available audit did not establish every visible variant. | Capture offer, acceptance, intermediate pickup, late warning and cancellation independently. |
| Receipts and history | Audit fixtures used two-decimal multipliers. A separate [deduction case](../technical-review/README.md) inflated displayed gross. | Trace purpose labels through saved and reopened history. Separate arithmetic problems from wording. |

In the [demand baseline](../dynamic-demand/README.md), 11,554 completed Standard-rule routes became 11,115 visible Standard offers after 437 lodging and two airport reclassifications. Count final labels after classification. A sampled rule alone overstates what players see.

**Native gameplay evidence.** [Historical Hotel Transfer evidence](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/docs/testing/0.5.5-dev10-session43.md) covers specific rides. There is no complete native wording, truncation or localization pass here.

**Hypothesis and unverified APIs.** A subtitle identifying the vehicle requirement could prevent confusion with membership. No user-comprehension result or native text-fit guarantee is available.

## Owner-approved decisions and recommended next action

The roadmap includes wording review. No replacement names or changes to IDs, pricing, progression or stored data are approved. For each service, capture the current label, reason, final purpose, surface and state. Compare a plain-language alternative against the same booking on phone, HUD, notification, help and receipt. Include airport plus lodging, motel, Pool, low rating and vehicle-rank failures. Submit the resulting current-to-proposed mapping for review before renaming anything.
