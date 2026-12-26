# Career & Progression

[Research register](../README.md) · Career integration · **v0.5.6** · Study complete · Design approved

[Approved five-tier matrix](../../ai/master-specification.md#approved-five-tier-benefits) · The final owner decision includes two Diamond presets and an optional 2× preferred purpose. The 40-second grace proposal remains deferred. Earlier studies below retain their original assumptions and approval status at the time of testing.

**Later Diamond recommendation.** [Career and Membership jointly recommend D2](../membership/diamond.md), two protected cancellations per day within five per week plus one separate protected decline per day. The earlier hybrid study below used three per day within five per week and ordinary declines. The owner [approved combined limits and D2](../../ai/0.5.6-owner-review.md). Exhaustion never incurs a monetary penalty.

RydeME source · `testing/v0.5.5-dev.14` at [`975a1103502b9b006243120f53b14f5d8d2e96c8`](https://github.com/diskondire/RydeME-Partner/tree/975a1103502b9b006243120f53b14f5d8d2e96c8) · 26 December 2026

**Hybrid follow-up · 26 December 2026.** The [three-policy comparison](hybrid.md) tests daily 0 / 1 / 1 / 2 / 3 within weekly 0 / 1 / 2 / 3 / 5, with no decline protection. Hybrid changed career earnings by −0.015% versus weekly and limited same-day spending in 45.3% of Gold weeks. Decide whether limiting clustered cancellations justifies a second counter. [Aggregate results](hybrid.csv) and [arithmetic check](check_hybrid.py) are offline evidence only.

**Follow-up · 26 December 2026.** The [smaller daily versus weekly study](allowances.md) compares daily 0 / 1 / 1 / 2 / 3 with weekly 0 / 1 / 2 / 3 / 5. The smaller daily option raised High Priority offers from 6.85% to 18.51% over new careers and earnings by 0.33%. Weekly can cover more cancellations in concentrated shifts. Decide how much to protect early ratings versus rewarding each promotion. See the [aggregate results](allowances.csv) and [arithmetic check](check_allowances.py). The original higher daily comparison below remains separate. No native acceptance or gameplay change.

**Decision boundary.** The owner accepted a shared benefits calculation and renderer. The [Perks handoff](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/docs/ai/0.5.6-perks-integration.md) originally reviewed `testing/v0.5.5-dev.11` at [`54aaef742f2df8f1b29bb61f37e8b2b0d403a6b4`](https://github.com/diskondire/RydeME-Partner/tree/54aaef742f2df8f1b29bb61f37e8b2b0d403a6b4). The follow-up checked the design against dev.14. The [membership audit](../membership/README.md) owns the current numbers and proposed changes.

## Confirmed source findings

- [Career](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/career/career.luau#L9-L27) derives tier from completed bookings. [Profile tools](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/career/profiles.luau) store a selected seed. The live record can continue to advance. Developer access to a switch can exceed the normal membership entitlement.
- [Storage](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/storage/stats.luau) separates story-backed and companion-backed career data from in-memory Developer totals. Tool choices can persist. [Payment](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/scripts/rydeme/lib/economy/pay.luau) checks ticket and profile state and skips real credit in simulation. Opening a view requires no grant, settlement or record migration.
- [Dev.14 Home](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/docs/testing/0.5.5-dev14.md#controls-and-scope) separates Review of saved settings from the current tier. The existing career comparison shares focus with editable controls. Preview Benefits remains deferred. There is no generic membership claim ledger.

## Offline evidence and method

With the [test harness](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/rydeme-partner/tests/context/run.mjs), compare three profiles at 0, 1, 9–11, 29–31, 74–76 and 149–151 rides, each with 24 review and star combinations. Include no reviews, one versus three reviews and averages around 4.20, 4.50 and 4.80. The 1,008 records exercised tier, priority, wait, grace, trip range and seven locks. The probe reported 13,117 checks including preference cases. All 13 diagnostic inputs replayed consistently. The suite runner adjusts some legacy expectations in memory. The additional probes used unmodified module text.

A useful parity case starts with Silver at 10 rides and adds 20 simulated completions. The live tier becomes Gold while the saved choice can remain Silver. A preview reading the saved choice would misstate the benefit.

**Native gameplay evidence.** The proposed view has no native acceptance. Navigation, legibility, interruptions, save isolation and render cost on the target host remain open.

## Owner-approved decisions

Use one calculation and renderer for **Career → Perks & Rewards** and **Developer Home → Driver → Preview Benefits**. Show current simulated eligibility with an explicit simulation indicator. The preview is read-only and has no reward actions. Retain immediate tier selection in Developer. The architecture leaves individual benefits, screens, lock behavior and timing for owner review.

## Separate Career proposal for discussion

The [offline balance study](balance.md) compares the weekly proposal with the same counts renewed daily. Across 256 matched new careers per policy, daily renewal raised High Priority offers from 6.85% to 32.97% and earnings by 0.33% over weekly. Both reached Diamond at a median of 178 offers. See the [aggregate evidence](balance.csv), [Diamond purpose comparisons](purposes.csv) and [independent arithmetic check](check_balance.py). These are discussion results with no native acceptance.

The Career follow-up suggests protected cancellations **per game week** of 0, 1, 2, 3 and 5 from Bronze to Diamond. The original planning comparison used those amounts per day. The [membership proposal](../membership/README.md) uses a smaller daily schedule. The time window materially changes the allowance. Treat these as competing options.

The Career proposal also suggests testing Diamond with two saved presets, 40 s pickup grace at a qualifying 4.50 rating and a chosen purpose at 2× relative weight, replacing any existing 1.4× boost for that purpose. It retains the existing thresholds and proposes the same 0–40% cooldown reductions as the membership proposal. No additional fare multiplier or owner approval is implied.

## Hypotheses, API limits and recommended next action

A pure view of the current record should avoid new storage. Any one-time claim would raise separate persistence and duplicate-credit questions. No atomic cross-store grant API has been established by this work.

Before implementation, decide when eligibility is captured and how a pending offer behaves. Compare opening, scrolling and closing the preview with a fixed-clock control. Count writes, receipts, credits and progress changes. Test reset, profile switch, incoming offers, Back and repeated Select. Verify that none can reseed progress through the preview. Retain the [existing verification plan](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/docs/ai/0.5.6-perks-integration.md#verification-plan-for-the-future-implementation) and capture fresh dev.14 rendering baselines.
