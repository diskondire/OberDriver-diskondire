# Where a booking label appears

[Terminology overview](README.md) · v0.5.6 wording review · 26 December 2026

**The same booking has several legitimate titles.** A phone offer has space for the trip purpose. A standard HUD offer uses the service name as its heading, and history adds the party type for Group and Pool. Changing the string constructed by the planner alone would miss several surfaces.

## Source and method

This trace covers `testing/v0.5.5-dev.14` at [`975a1103502b9b006243120f53b14f5d8d2e96c8`](https://github.com/diskondire/RydeME-Partner/tree/975a1103502b9b006243120f53b14f5d8d2e96c8), preserved as tag `v0.5.5-dev.14`. Follow a valid request from [card construction](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/rides/ride.luau#L587-L608) to each renderer. Track which fields are used, including fallbacks. The [label map](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/core/config.luau#L2-L7) maps both Economy and Comfort to RydeGo. Counting distinct internal service keys would overstate the number of displayed names.

## Confirmed code paths

| Surface | Input and observed rule in source | Remaining check |
| --- | --- | --- |
| [Ride Types](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/ui/screen.luau#L523-L550) | The name comes from the configured ride label. [Higher tier](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/dispatch/tiers.luau#L120-L137) can result from a vehicle rank comparison. | Read the requirement with vehicle rank, seat and rating failures isolated in turn. |
| [Phone request](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/ui/screen.luau#L723-L736) | With a ride ID, the service is a label. Solo, Group or RydePool and the count occupy a separate row. A later field displays the resolved purpose. | Compare a motel transfer with an airport journey that also touches a stay. |
| [HUD offer](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/notifications/card.luau#L85-L103) | The service overrides the combined heading when the ID is present. The fallback uses heading or title. Party and drop count are separate. | Check the rendered fallback and long names on each supported view. |
| [Active booking](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/ui/screen.luau#L801-L805) | The screen uses the title and adjusts its type size if a purpose exists. | Compare a long resolved purpose before and after acceptance. |
| [Notifications](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/notifications/card.luau#L294-L299) | The code compares specific titles to suppress overlapping alerts including pickup, grace and late states. | Check duplicate and missing alerts if display strings change. |
| [History and receipt](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/ui/screen.luau#L920-L925) | The service title adds RydePool for Shared or a via stop, Group for Group and no suffix for Solo. Both [list](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/ui/screen.luau#L953) and [detail](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/ui/screen.luau#L1007) use this formatter. | Compare a saved item before and after reload. This finding covers the heading only. |
| [Booking help](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/ui/screen.luau#L1868) | The two-pickup explanation differs from the [first-use guidance](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/ui/screen.luau#L628) that allows three. | Align both explanations with the supported pickup and destination limits. |

## Offline evidence and limits

In the [original dispatch experiment](../dynamic-demand/README.md), 437 lodging and two airport reclassifications account for all 439 differences between 11,554 completed Standard-rule routes and 11,115 Standard headings. The denominator is successful routes under that rule. The 3.80% reclassification share says nothing about how many players noticed the label. No separate usability simulation ran.

**Hypothesis.** A vehicle-specific lock explanation could reduce confusion about membership. A possible wording test would compare “Higher tier” with “Requires a higher vehicle class” while keeping the eligibility decision fixed. The second string is a proposal.

**Native evidence and API limits.** No complete cross-screen capture or localized font-fit trial was supplied. Rendering fallback, simultaneous alert suppression and post-reload display still require observation. No new API is assumed.

**Decision needed.** The owner authorized wording review. No rename, subtitle, suppression change or internal ID migration has been approved. Compare the same service and route across each surface, record visible and truncated text separately and retain the variant that failed.
