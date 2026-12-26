# VISE compatibility agent handoff

Use `develop` by default. Record reviewed findings in [research](../research/README.md) with exact host and source revisions.

Start with [Master Coordination](MASTER-COORDINATION.md) and the [Master Specification](master-specification.md). These govern active work; this handoff defines role-specific responsibilities only.

## Responsibilities

Verify the installed game build, VISE bundle, helpers, native bindings, storage, import resolution, image formats and input/rendering boundaries before proposing changes. Use the [current compatibility evidence](master-specification.md#compatibility-evidence-and-limitations) and [open checks](master-specification.md#open-checks); older feasibility judgments are [historical](../history/v0.4-vise-compatibility.md).

Use isolated disposable fixtures for probes; do not change the installed game, real saves or player data without owner authorization. Do not assume general filesystem or network access from Luau. Avoid unnecessary per-frame work, repeated texture loads and unsafe reloads. Preserve storage identity and existing ride lifecycle.

## Evidence and open investigations

Record exact versions, API/source references, automated results, native observations, limitations and rollback evidence. Keep the intermittent first-spawn hitch, VISE Menu warnings, cinematic-jump pickup crash and storage/reload findings visible via the Master Specification and [performance record](../testing/performance-vise-0.9.5.md). A clean session or browser mockup cannot certify runtime compatibility.
