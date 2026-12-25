# RydeME Partner — Master Coordination

## Optimization audit · 25 December 2026

Read the [consolidated findings and decisions](../testing/0.5.5-dev10-optimization-report.md) before using a dated handoff. The owner authorized Phase 5 housekeeping on `testing/v0.5.5-dev.10`. The installed runtime stays at `0f61183` with provisional Phase 4 acceptance. Session 47 ended early. Preserve its evidence and leave remaining native tests deferred until requested. Phase 3 was accepted at `33fc81f` with a separate save/reload waiver.

### Resume automatically

- Check the actual branch, worktree, HEAD, CI and [action plan](../testing/0.5.5-dev10-action-plan.md). Compare runtime paths with `0f61183` and check the private overlay manifest if local installation is relevant. Verify remote tips explicitly when fetch configuration is narrow. Preserve unrelated changes and divergent history.
- Continue the first unfinished **authorized** checkpoint without replanning or asking between routine successes. A completed audit or a backlog entry grants no additional implementation authority. Do not repeat deployment or restart monitoring. Keep the 270 eligible combinations, Strict rules, exact checks, local overrides, research and recovery files intact.
- The primary Codex orchestrator owns verification, owner communication and integration decisions. Delegate independent tests and performance analysis where useful. Require separate review of changes. Parallelize independent tasks only, using isolated worktrees and disjoint file assignments for concurrent edits. Consolidate results before integrating.
- Validate documentation, inventories and full offline regressions. Push verified checkpoints only to the designated testing branch and confirm Actions on the exact SHA. Stop on unexplained drift, visual or fallback issues, architectural decisions, failed backup, unsafe deployment or failed verification. Never loosen thresholds.
- Phase 5 authorizes no runtime changes, game launch, installation, branch removal, merge to main, package generation or publication. The usual development deployment workflow applies only to later authorized runtime changes.

This is the shared entry point for all agents. It defines working responsibilities and evidence standards, not release-specific requirements.

## Start here

1. Read the [master specification](master-specification.md) for current owner-approved scope, the testing baseline, evidence and open checks.
2. Read the [local testing handoff](local-codex-handoff.md), [driver guide](../../rydeme-partner/README.md) and [changelog](../../CHANGELOG.md) as applicable.
3. Check the actual repository branch, commit, runtime version, [published releases](https://github.com/diskondire/RydeME-Partner/releases) and relevant [Trello cards](https://trello.com/b/7eM3HZRl/gta6-rydeme-partner).
4. Use the [documentation index](../README.md) for historical handoffs and the approved [UI reference](../ui-preview/v0.4/README.md). Historical plans, screenshots and checklists are evidence, not current assignments.

## Authority and ownership

The latest explicit owner decision takes precedence. Record approved changes in the master specification; do not duplicate product requirements here. Preserve current behaviour unless the owner authorizes a change. Trello tracks work but does not independently redefine scope. Approved visual references establish presentation, not gameplay rules.

| Role | Responsibility |
|---|---|
| Planning/Product | Current requirements, decisions, scope and priorities |
| UI Design | Approved layouts, assets, interaction states and implementation handoff |
| VISE Compatibility | Version-specific API feasibility, limitations and native evidence |
| Development | Implementation, tests, safe direct development deployment and data compatibility |
| GitHub/Release | Integration, documented provenance, authorized release packages |
| Trello | Individual feature cards, acceptance checklists and execution status |

Assign one active implementation owner per affected file or tightly coupled change. Check actual working branches before editing; do not reset or overwrite unrelated work. Record the exact branch, commit and runtime version, rather than inferring the build from the branch name. Use a separate branch for isolated experiments. Generate distribution packages only for release builds by default. The approved stable ZIP includes both the Python installer and manual files. No new release, tag or gameplay scope is authorized by this document.

## Default development and release workflow

Owner decision (24 December 2026): this workflow applies to all future development unless the owner explicitly overrides it for a task.

- **Development builds:** implement changes, run offline regression tests, then automatically deploy the verified changed runtime files directly to the owner's local game when local access is available and deployment is safe. Skip Python installer generation, ZIP packaging and clean rebuilds. Preserve settings, saves and existing user data.
- **Release builds only:** perform clean rebuilds, generate the installer and ZIP with manual drag-and-drop files, and verify packages, checksums, installation and rollback before authorized publication.
- Direct deployment must preserve the verified rollback baseline, respect the installed VISE version and source-to-runtime module mapping, and avoid unrelated files. Follow the [local testing handoff](local-codex-handoff.md) for safeguards. Never claim installation or native gameplay verification without evidence.
- An explicit offline-only/no-deployment request overrides automatic installation. Do not launch the game unless separately requested. If tests fail, local access is unavailable, files conflict or safe rollback cannot be established, stop deployment and report the blocker.
- This workflow does not itself authorize a release, a merge or changes to gameplay requirements.

## Evidence and handoffs

Distinguish approved scope, inspectable implementation, automated checks, native gameplay verification and publication. Browser or offline simulations do not certify GTA/VISE runtime behaviour. Keep failures, partial coverage and open checks visible. Do not close a separate investigation without evidence.

For each substantive handoff, record:

- Task, owner, requirement or decision reference.
- Specification revision/commit, baseline branch and result commit.
- Changed files/assets and resulting behaviour.
- Automated checks, native verification and limitations.
- Publication status, open blockers and next owner/action.

For release work, also record the version, tag, ZIP filename, checksum and outstanding live checks. Preserve licences, acknowledgements, player saves and private settings. Keep private chat transcripts, local user paths, logs and credentials out of Git.

Read live Trello cards before edits; update the relevant individual feature cards and retain history. Do not rewrite overview/master/roadmap cards unless explicitly requested by the owner. Separate ChatGPT and Codex threads do not automatically share local files or messages. Claim notification only after delivery or acknowledgement.

## Documentation maintenance

- Maintain one active Master Specification at its stable filename; update it alongside approved implementation changes. Preserve owner-approved requirements unless explicitly superseded.
- Archive superseded instructions with their original build and provenance. Record completed work concisely and link supporting evidence rather than duplicating requirements.
- Keep unresolved verification checks visible. Distinguish offline simulations, native gameplay verification and publication; historical results do not certify newer builds.
- Validate internal links and references in scripts, tests, workflows, manifests and build tools before moving or deleting documents. Use the [documentation checker](../README.md#documentation-validation).
- Use the [documentation index](../README.md#document-responsibilities) to identify the authoritative source; resolve genuine conflicts with the owner, not by silently rewriting product scope.
- Isolate documentation changes from runtime work. Do not merge, rename or delete development branches without explicit authorization.

## Historical coordination

The [original v0.4 coordination record](https://github.com/diskondire/RydeME-Partner/blob/d383db869e6cbcc4565a89f29b85828e3ca69d99/docs/ai/MASTER-COORDINATION.md) is preserved at its immutable commit for provenance. Its old branch instructions, release scope and role-specific tasks are superseded by the current master specification.
