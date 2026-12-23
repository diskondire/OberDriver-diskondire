# RydeME Partner | v0.4 development handoff

> **Historical record — not an active work plan.** Version targets, branch names, checklists and instructions below reflect the original handoff. For current work, follow [Master Coordination](MASTER-COORDINATION.md) and the [master specification](master-specification.md). Do not reopen old tasks solely because they appear here.

Start from v0.3.4.7 on [develop](https://github.com/diskondire/RydeME-Partner/tree/develop). Keep main unchanged during development. The verified runtime lives in rydeme-partner/scripts. Before editing, compare the 69 files with rydeme-partner/tools/baselines/0.3.4.7.json and preserve that manifest. The ZIP in rydeme-partner/releases/v0.3.4.7 has SHA-256 `8d70b4deebb78e026baf1fb3badbd879b9be837c808dd80b7d1f420089ead8ac`.

## Environment and boundaries

Windows, GTA VI 1.0.2.1, VISE 0.9.1, VODKA 0.7.7 target. Inspect the installed version in vise.log. Read logs only with permission. Work in a separate checkout. Never modify game saves or overwrite the original mod. Keep profiles, logs, bridge credentials and personal paths out of Git. Preserve armaku's MIT notice, destination and facility CC BY attribution, and both font licences.

Compare relevant [upstream](../../upstream/) code first. The fork uses 0.5.0 as a reference. Record intentional differences in [the upstream comparison](../../rydeme-partner/UPSTREAM_REFERENCE.md). Verify Luau bindings against [VISE 0.9.1](https://github.com/letilav0/VISE/tree/v0.9.1) before adding natives. DevBridge is optional. Check readiness before relying on live diagnostics.

## What to preserve

| Area | Files under rydeme-partner/scripts | Behaviour |
| --- | --- | --- |
| Driver and phone | rdyeme_partner.luau, lib/rdyeme_app.luau, lib/rdyeme_screen.luau, lib/rdyeme_profiles.luau | Profile chooser first. Developer requests are one-shot with simulated earnings. |
| Dispatch | lib/rdyeme_offer.luau, lib/rdyeme_group.luau | Explicit 30-second HUD acceptance. Solo, Group with one pickup, Shared with two pickups. One destination and one fare. |
| Placement and boarding | lib/rdyeme_spot.luau, lib/rdyeme_party.luau, lib/rdyeme_board.luau | Stagger creates, check nearby pavement, try walkable positions beside rider 1 and only reuse a vacated validated location. Separate passenger seats and door routes. Keep the driver seated. |
| Ride and payment | lib/rdyeme_ride.luau, lib/rdyeme_pay.luau, lib/rdyeme_journal.luau | Preserve the 25 stopped seconds recovery, single settlement, history, ratings and safety cancellation. |

## Evidence and remaining risks

The 17 offline suites passed three times with 59 Luau scripts. Session 27 saw both passengers seated in each of two Group pickups. Gellhorn recovered after 16 pavement misses. One ride ended after two impacts. The other paid $67 once. A third booking was cancelled before pickup. Four native creates took 25.9 to 38.1 ms each. A small sample cannot establish FPS stability. Physical door use needs visual confirmation. The vacated-spot path and Pawn & Gun geometry have simulated coverage.

## Start v0.4

1. Validate the public ZIP workflow first. The archive contains scripts and README.txt. The Python installer stays available for private development. A ZIP overlay cannot update an old install receipt. Back up scripts and move the older receipt outside scripts before switching. Restore files and matching receipt together for rollback.
2. Discuss the phone design before implementing it. Candidates include a Services subpage under Drive, simpler service and passenger labels, ride history readability, and first-run help. Keep acceptance on the HUD. Get agreement on visual direction and scope.
3. Leave larger groups, separate destinations, wallet, insurance and rentals in the backlog. Keep the current service names until a naming decision.

## Verification checklist

From rydeme-partner, run `npm ci --ignore-scripts` and `node tests/run.mjs`. Use `python tools/verify_offline.py` in a disposable checkout for installer fixtures. Check for a skipped previous-version fixture. Never publish a repository source archive as the playable ZIP.

- [ ] Clean ZIP install, older managed migration, rollback, cold restart and profile retention.
- [ ] Three Group jobs including Pawn & Gun and left/right approaches. Confirm both riders use passenger doors. Try blocked pavement and a vacated spot.
- [ ] Solo and Shared regressions, cancellation, reload and one payment after completion.
- [ ] Compare spawn times, placement rejection summaries and script tick averages. Record live FPS separately.
- [ ] Phone navigation, long names, translated text and HDR legibility.

After a successful GitHub Release, the publisher should send Trello Agent the version, release URL, commit, changes and outstanding tests. Request verified board and master index updates. Skip drafts, branch pushes and local builds.
