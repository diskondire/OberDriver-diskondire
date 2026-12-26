# Developer diagnostics feasibility

[Technical review](README.md) · [Research register](../README.md) · 26 December 2026

**Phase 0 complete · Native validation pending.** A removable Luau test runner looks feasible for an authorized, running GTA VI session. First prove that Codex can start, monitor and cancel a harmless test with the phone and menus closed. No suite was built or approved for implementation.

**Baseline.** RydeME Partner `develop` at [`68e9c25612670279e050dd6ba8ca034f6a60628d`](https://github.com/diskondire/RydeME-Partner/commit/68e9c25612670279e050dd6ba8ca034f6a60628d), GTA VI 1.0.2.1 and [VISE 0.9.10](https://github.com/letilav0/VISE/tree/331c34c436040ece900668ce9da5e3d89cd6210f). The merged `rydeme-partner` tree matches the reviewed `v0.5.5-dev.14` checkpoint.

## Proposed design

- Use the opt-in [VISE DevBridge and Python client](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/tools/vise-mcp/README.md) with authentication and a fixed test catalog. An [upstream host test](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/plugins/luau/tests/luau_ecosystem_tests.cpp#L18478-L18488) exercises an export call from eval. Live Codex control remains unverified.
- Keep the job in a persistent script. [Cross-script calls](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/docs/luau-cookbook.md#L521-L555) copy values and cannot yield. Advance work on ticks and return small JSON results. Deduplicate requests by session and ID because [buffer retries can repeat evaluation](https://github.com/letilav0/VISE/blob/331c34c436040ece900668ce9da5e3d89cd6210f/core/src/dev_bridge.cpp#L840-L862).
- Let the panel and Codex use the same controller. Give the panel a configurable key because F5 can conflict with runner controls. Verify mouse capture and focus restoration separately. Preserve the phone and Developer menu.
- A separate script cannot see live booking reservations through a fresh module import. Exact ride checks would need a development-only observer in RydeME’s own script, excluded from public builds.

## Regression priorities

| Earlier native evidence | What a test must distinguish |
|---|---|
| [Session 49](../../testing/0.5.5-dev10-wardrobe.md#session-49-group-hotfix) | Little Cuba lost rider 3 before creation. At Rockridge all three appeared, but the lead could not reach the door. Record placement, submission, arrival and seat confirmation separately. |
| [Session 50](../../testing/0.5.5-dev10-wardrobe.md#session-50-spawning-acceptance) | All 9 riders seated across 3 Groups. Two bookings took longer than 12 seconds to seat everyone. The owner accepted Group spawning. Little Cuba used a different pickup, repeated no-route recovery never triggered and all three trips were cancelled. |

## Reproduction and remaining checks

Phase 0 passed 22 VISE client tests against a mock bridge, plus 65 RydeME offline suites and 11 passenger traces. To repeat, run `python -B tools/vise-mcp/test_vise_mcp.py` from the pinned VISE checkout. From `rydeme-partner` with dependencies installed, set `RYDE_TRACE=verify` and run `node tests/context/run.mjs`. Review [placement](../../../rydeme-partner/tests/placement49.luau) and [boarding](../../../rydeme-partner/tests/stuck49.luau) independently.

No new gameplay session was run. Before actor tests, verify duplicate submission, lost replies, cancellation and idle cost. Cancellation depends on advancing ticks. If ticks stall or ownership becomes uncertain, block further cases and report cleanup as unresolved. Check [R05 and R06](README.md#confirmed-source-findings-and-offline-reproductions) before any batch testing.
