# RydeME Partner — Master Coordination

## Branches and checkpoints

**Owner decision · 26 December 2026.** All agents use [`develop`](https://github.com/diskondire/RydeME-Partner/tree/develop) by default for development, testing, research and documentation. Explicitly select this ref in GitHub tools and cloud links. `main` is reserved for stable public releases. Keep it unchanged until the owner explicitly approves integration and release. A successful test, checkpoint tag or roadmap entry grants no release authority.

- Fetch `origin/develop` before starting and verify the exact commit, working tree and CI. Use the [Master Specification](master-specification.md) for scope and the [research register](../research/README.md) for findings.
- Follow the [research publication workflow](../research/CONTRIBUTING.md). Each research owner maintains a topic README and supporting evidence in an isolated worktree. The publication coordinator alone updates the register, resolves shared references and integrates reviewed contributions serially on `develop`. Keep earlier results, negative findings and evidence boundaries visible. Keep private data local.
- Keep only these two permanent branches. Do not create a testing branch. For parallel tasks, use isolated detached worktrees based on the verified development commit and coordinate edits to shared files. Reconcile with the latest `develop` before publishing authorized changes. Keep historical references as provenance.
- Preserve verified development checkpoints with immutable annotated tags such as `v0.5.5-dev.14`. Verify the target commit and its checks, then verify the published tag resolves to that commit. Never move a previous checkpoint or publish a release for a development tag.
- Keep the matching private runtime backup and checksum manifest locally. Verify them before deployment or rollback. Check the installed version and current player data separately. A Git tag preserves tracked source only.

The development line starts at the former dev.14 tip. Each row preserves the exact final GitHub branch tip, including documentation commits. CI covers automated checks. Native acceptance is recorded separately.

| Development tag | Original commit | Offline CI |
| --- | --- | --- |
| `v0.5.5-dev.10` | [`f45f4c92c551ff7456a654bd519df558ef1e7f94`](https://github.com/diskondire/RydeME-Partner/commit/f45f4c92c551ff7456a654bd519df558ef1e7f94) | [Passed](https://github.com/diskondire/RydeME-Partner/actions/runs/51800921056) |
| `v0.5.5-dev.11` | [`0a17a56b09ebc4326418167cdcca9fa26f455b96`](https://github.com/diskondire/RydeME-Partner/commit/0a17a56b09ebc4326418167cdcca9fa26f455b96) | [Passed](https://github.com/diskondire/RydeME-Partner/actions/runs/51815826764) |
| `v0.5.5-dev.12` | [`7b89288c59b30cdb70b6f1491ea646d98793d19b`](https://github.com/diskondire/RydeME-Partner/commit/7b89288c59b30cdb70b6f1491ea646d98793d19b) | [Passed](https://github.com/diskondire/RydeME-Partner/actions/runs/51817545051) |
| `v0.5.5-dev.13` | [`4eabd4c33b2c46edd6b2d52ced48fe4882f8fc78`](https://github.com/diskondire/RydeME-Partner/commit/4eabd4c33b2c46edd6b2d52ced48fe4882f8fc78) | [Passed](https://github.com/diskondire/RydeME-Partner/actions/runs/51820558632) |
| `v0.5.5-dev.14` | [`975a1103502b9b006243120f53b14f5d8d2e96c8`](https://github.com/diskondire/RydeME-Partner/commit/975a1103502b9b006243120f53b14f5d8d2e96c8) | [Passed](https://github.com/diskondire/RydeME-Partner/actions/runs/51823520841) |

## v0.5.6 coordination

The owner designated **RydeME Partner Central Publication and Coordination** as the main point of contact for v0.5.6. Route agent findings, scope questions, dependencies and proposed changes through this coordinator for consolidation and owner review. The owner retains final say. This assignment is specific to v0.5.6.

**Implementation started on develop.** The owner completed v0.5.5 UAT with exceptions and authorized v0.5.6 implementation after [v0.5.5 shipped](https://github.com/diskondire/RydeME-Partner/releases/tag/v0.5.5). Start from the synchronized baseline `68c6731`. Follow both [approved benefits mockups](../ui-preview/v0.5.6/README.md) and the [12 decisions](0.5.6-owner-review.md). Keep deployment, native acceptance and release separate.

Central owns the shared tier policy, integration, UI wiring and regression checks. Membership owns allowance calculations and date boundaries. Career owns incident-tier capture and reliable hold persistence. Technical Review checks migration, payment and profile isolation independently. Preserve existing records and verify writes before enabling protected actions. Continue unrelated research without changing the v0.5.6 runtime.

Career and Membership maintain the benefits evidence. UI Design maintains the approved reference. Technical Review verifies risks independently. VISE and Diagnostics report capability limits. Planning and Trello track scope and status. Development takes responsibility for implementation only on assignment. Other workstreams should flag shared dependencies through the coordinator.

## Development baseline

[Dev.14](../testing/0.5.5-dev14.md) follows [dev.13](../testing/0.5.5-dev13.md). The owner authorized one Developer workspace on Home. Keep Overview, Scenario, Driver and Runtime under the same footer. Native contrast, input and gameplay checks remain open. Review the [independent findings](../research/technical-review/README.md) before integration.

The [changelog](../../CHANGELOG.md) traces the classification baseline, intermediate evidence gap and dev.10–14 changes. The [dev.11 controls](../testing/0.5.5-dev11.md) and [dev.12 dashboard](../testing/0.5.5-dev12.md) are historical navigation references. Preserve the wanted correction, all six profile transitions, the local trial and the open checks below. No release or perks work is authorized by this checkpoint.

## Optimization audit · 25 December 2026

Read the [consolidated findings and decisions](../testing/0.5.5-dev10-optimization-report.md) before using a dated handoff. The optimization audit on `testing/v0.5.5-dev.10` is closed. The owner accepted Phase 4 at `0f61183` in Session 48. Preserve both native captures and all unverified checks as future regression coverage. Phase 3 was accepted at `33fc81f` with a separate save/reload waiver.

The later [521-look Developer trial](../testing/0.5.5-dev10-wardrobe.md#developer-expansion-to-521) was tested with the [Session 49 Group hotfix](../testing/0.5.5-dev10-wardrobe.md#session-49-group-hotfix) at `fd408f9`. The owner [accepted Group spawning in Session 50](../testing/0.5.5-dev10-wardrobe.md#session-50-spawning-acceptance). Keep stuck-passenger recovery outstanding for future native testing. The dev.11 work branched from dev.10 at `f45f4c9`. The former `testing/v0.5.5-dev.5` remote branch has been retired; its historical tip `50f866f` is an ancestor of dev.10. Do not recreate or target the retired ref. `main` remains the stable/publication branch; integration and release require separate owner approval. The Developer trial retains the original 270 and excludes two incompatible or unresolved pairs. Keep the optimization audit closed.

### Resume automatically

- Check the actual branch, worktree, HEAD, CI and [action plan](../testing/0.5.5-dev10-action-plan.md). Compare runtime paths against the latest verified private overlay manifest when local installation is relevant. The dev.10 hashes are historical. Verify remote tips explicitly when fetch configuration is narrow. Preserve unrelated changes and divergent history.
- Continue the first unfinished **authorized** checkpoint without replanning or asking between routine successes. A completed audit or a backlog entry grants no additional implementation authority. Do not repeat deployment or restart monitoring. Keep the 521 trial combinations, Strict rules, exact checks, local overrides, research and recovery files intact.
- Owner decision (25 December 2026): independent task-based agents are the default; a permanent primary Codex orchestrator is no longer required. The assigned development agent owns implementation, verification, communication and integration for its authorized task. Planning, UI design, technical review and Trello agents may work independently through the shared repository guidance. Use an orchestrator or subagents only when useful for complex or cross-system work; do not require them for routine tasks. Retain independent review where required by the UI workflow or task risk. Parallelize independent tasks only, using isolated worktrees and disjoint file assignments for concurrent edits. Consolidate results before integrating.
- Keep coordination proportional to the task. Read the current requirements and relevant modules or handoffs rather than repeatedly loading historical reports. Use targeted development checks, retain mandatory full regression and safe deployment gates, and report concise results. An assignment grants no authority to continue into unrelated backlog work.
- Validate documentation, inventories and full offline regressions. Push authorized changes to `develop` and confirm Actions on the exact SHA. Stop on unexplained drift, visual or fallback issues, architectural decisions, failed backup, unsafe deployment or failed verification. Never loosen thresholds.
- Phase 5 authorizes no runtime changes, game launch, installation, branch removal, merge to main, package generation or publication. The usual development deployment workflow applies only to later authorized runtime changes.

This is the shared entry point for all agents. It defines working responsibilities and evidence standards, not release-specific requirements.

## Future release planning

Use the [owner-approved release naming and milestone map](../../rydeme-partner/ROADMAP.md#release-families-and-naming--owner-approved-26-december-2026) and the live Trello lists for future assignments. Keep historical version names in dated evidence. Implementation, stable integration and release still require separate authorization.

## Start here

1. Read the [master specification](master-specification.md) for current owner-approved scope, the testing baseline, evidence and open checks.
2. Read the [local testing handoff](local-codex-handoff.md), [driver guide](../../rydeme-partner/README.md) and [changelog](../../CHANGELOG.md) as applicable.
3. Check the actual repository branch, commit, runtime version, [published releases](https://github.com/diskondire/RydeME-Partner/releases) and relevant [Trello cards](https://trello.com/b/7eM3HZRl/gta6-rydeme-partner).
4. Use the [documentation index](../README.md) for historical handoffs and the approved [UI reference](../ui-preview/v0.4/README.md). Historical plans, screenshots and checklists are evidence, not current assignments.

## Authority and ownership

The latest explicit owner decision takes precedence. Record approved changes in the master specification; do not duplicate product requirements here. Preserve current behaviour unless the owner authorizes a change. Trello tracks work but does not independently redefine scope. Approved HTML previews define presentation and interaction for the affected UI. The Master Specification and current owner decisions govern gameplay.

| Role | Responsibility |
|---|---|
| Technical Advisor and research | Maintain topic evidence, source revisions and open questions. Supply proposed register changes to the coordinator. |
| Research publication coordinator | Review for public release, maintain the [register](../research/README.md) and integrate one topic at a time on `develop`. |
| Planning/Product | Current requirements, decisions, scope and priorities |
| UI Design | Approved layouts, assets, interaction states and implementation handoff |
| VISE Compatibility | Version-specific API feasibility, limitations and native evidence |
| Development | Implementation, tests, safe direct development deployment and data compatibility |
| GitHub/Release | Integration, documented provenance, authorized release packages |
| Trello | Individual feature cards, acceptance checklists and execution status |

Assign one active implementation owner per affected file or tightly coupled change. Check actual working branches before editing; do not reset or overwrite unrelated work. Record the exact branch, commit and runtime version, rather than inferring the build from the branch name. Use a detached worktree for isolated experiments. Generate distribution packages only for release builds by default. The approved stable ZIP includes both the Python installer and manual files. No new release, tag or gameplay scope is authorized by this document.

## Approved HTML previews

For every future Codex agent implementing an approved HTML preview, follow the [HTML-to-native workflow](ui-ux-agent-handoff.md#html-to-native-workflow). This standing instruction applies to phone screens, HUD elements and notifications after Phase 4. Record the approved revision and use it as the visual and interaction reference. Implement the approved behavior in the existing Luau renderer and input paths.

Development owns element classification, sprite reuse, artwork conversion, mask generation, atlas and lookup regeneration, verification and safe delivery. Never assign these production steps to the owner. Preserve live text, localization, fallback rendering and the existing memory and sprite limits. Require independent review of the visual, functional and performance evidence before integration. Follow the standard testing, backup and deployment workflow below within the requested scope. A preview supplied for review or documentation alone does not authorize implementation.

## Default development and release workflow

Owner decision (24 December 2026): this workflow applies to all future development unless the owner explicitly overrides it for a task.

- **Development builds:** For authorized runtime work, implement changes, run offline regression tests, then automatically deploy the verified changed runtime files directly to the owner's local game when local access is available and deployment is safe. Skip Python installer generation, ZIP packaging and clean rebuilds. Preserve settings, saves and existing user data.
- Documentation, research publication, branch maintenance and tags alone require no installation, rebuild or packaging.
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
