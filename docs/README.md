# RydeME Partner documentation

Start with [Master Coordination](ai/MASTER-COORDINATION.md) and the [Master Specification](ai/master-specification.md). The current development build is [v0.5.5-dev.14](testing/0.5.5-dev14.md). Developer Home contains Overview, Scenario, Driver and Runtime. Use `develop` for development, testing, research and documentation. Reserve `main` for owner-approved stable releases. See [checkpoint tags](ai/MASTER-COORDINATION.md#branches-and-checkpoints). Check the actual development ref and runtime version before using any build-specific evidence.

## Document responsibilities

| Source | Responsibility |
| --- | --- |
| [Master Coordination](ai/MASTER-COORDINATION.md) | Agent ownership, workflows and evidence standards |
| [Master Specification](ai/master-specification.md) | Current approved product requirements and unresolved decisions/checks |
| Agent handoffs | Role-specific operating instructions |
| [Trello](https://trello.com/b/7eM3HZRl/gta6-rydeme-partner) | Feature planning, task progress and acceptance criteria |
| [Changelog](../CHANGELOG.md) | Completed changes and version history |
| [GitHub Releases](https://github.com/diskondire/RydeME-Partner/releases) | Published builds and distribution |
| Testing records | Build-specific verification, performance and runtime evidence |
| [Research register](research/README.md) | Topic reports, methods, evidence, open questions and [publication workflow](research/CONTRIBUTING.md) |
| History | Superseded requirements, design decisions and prior handoffs |

The [driver guide](../rydeme-partner/README.md) explains player and owner testing procedures. The [roadmap](../rydeme-partner/ROADMAP.md) records the owner-approved release families and names and links to Trello and the current specification, not a second feature backlog.

## Active handoffs

- [v0.5.6 Perks & Rewards and Developer preservation](ai/0.5.6-perks-integration.md) — architecture accepted, membership rules and UI design pending
- [dev.10 closed optimization audit and remaining evidence limits](testing/0.5.5-dev10-optimization-report.md) and [action plan](testing/0.5.5-dev10-action-plan.md)
- [Local development and testing](ai/local-codex-handoff.md)
- [UI/UX and approved HTML-to-native workflow](ai/ui-ux-agent-handoff.md#html-to-native-workflow)
- [VISE compatibility](ai/vise-compatibility-handoff.md)
- [Trello](ai/trello-agent-handoff.md)

## Evidence and history

- [Unified workspace tests and owner checklist](testing/0.5.5-dev14.md) and [development provenance](../CHANGELOG.md)
- [dev.13 contrast and profile switching](testing/0.5.5-dev13.md), [dev.12 dashboard](testing/0.5.5-dev12.md) and [dev.11 controls and wanted incidents](testing/0.5.5-dev11.md). The separate Tools route is historical.
- [Classification and vehicle labels](testing/0.5.5-dev1-evidence.md), [521-look trial and Session 50 acceptance](testing/0.5.5-dev10-wardrobe.md#session-50-spawning-acceptance)
- [Original audit](testing/0.5.5-dev10-audit.md), [Phase 3 acceptance](testing/0.5.5-dev10-wardrobe.md#accepted-development-baseline--session-46) and [Phase 4 implementation and gameplay checklist](ai/0.5.5-dev10-phase4-handoff.md)
- [Current verification and open checks](ai/master-specification.md#open-checks)
- [Journey expansion and visual checks](testing/0.5.4-dev1-evidence.md)
- [Passenger expansion and VISE 0.9.8 verification](testing/0.5.3-dev1-evidence.md)
- [Dev.8 verification evidence](testing/0.5.2-dev8-evidence.md)
- [Earlier private testing evidence](testing/0.5.2-dev1-dev7-evidence.md)
- [Windows dev.2 evidence](../rydeme-partner/tests/evidence/dev2.md)
- [VISE 0.9.5 performance investigation](testing/performance-vise-0.9.5.md)
- [Private and stable v0.5.1 evidence](testing/dev051.md)
- [Original v0.4 development handoff](history/v0.4-development-handoff.md) and [other historical records](history/)
- [Historical v0.4 development record](history/v0.4-development.md)
- [Historical VISE 0.9.1 Full ZIP note](history/Full-ZIP.md)
- [Approved visual preview and assets](ui-preview/v0.4/README.md)
- [Screenshots](screenshots/)
- [Release archive](../rydeme-partner/releases/)

Use historical records for provenance only. Testing results apply to the named build and environment. Keep versioned artwork, fixtures and release archives at their existing paths.

## Documentation validation

Run this command from the repository root with Python 3.9 or later.

    python docs/check_links.py

The checker reads tracked Markdown in a Git checkout. Stage new files first so it can check exact path spelling, including case on Windows. Without Git it scans the files on disk. It checks common inline links and images, reference definitions, HTML `href` and `src` attributes and Markdown heading fragments. It skips fenced examples.

External URLs are unchecked. Review branch links flagged in active handoffs and guides. Check requirements, uncommon Markdown syntax and non-Markdown dependencies separately before moving or deleting files.

## Future branch naming (proposal only)

After the current refactoring milestone is stable and the owner authorizes a separate migration, consider `main` for published/stable work, `develop` for integrated development, and short-lived `feature/<feature>`, `refactor/<component>`, `experiment/<feature>` and `docs/<purpose>` branches. Identify builds through runtime versions and release tags, not branch names alone.

1. Inventory remote branches, local worktrees, open PRs, rules, workflows and external references; preserve each exact tip and check divergence.
2. Obtain owner approval for the intended integrated baseline. Create the new development ref at that commit; do not rewrite history.
3. Update branch protections, workflow filters, default targets, agent instructions and local tracking references. Validate build/release tooling and open PR targets.
4. Keep old refs until all unique work has been integrated or explicitly preserved and all consumers have migrated. Delete only individually approved temporary refs after verifying integration.
5. Roll back by restoring the previous refs/settings and retargeting consumers using recorded commit SHAs. Do not force-push shared branches.

Risks include unmerged work, stale local tracking, broken PR/workflow links and confusing runtime versions with branch names. No branch migration is authorized by this document.
