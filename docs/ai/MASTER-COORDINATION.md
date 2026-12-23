> Historical coordination notes. For current work, update the [master specification](master-specification.md).

# RydeME Partner — Master Coordination

**Revision:** 1.0  
**Updated:** 21 December 2026 (Asia/Singapore)  
**Release being coordinated:** v0.4.0  
**Requirements owner:** Planning/Product agent, with the user approving product scope changes

## 1. Start here

This is the shared entry point for agents working on RydeME Partner. It coordinates ownership, evidence and handoffs. The [Master specification](master-specification.md) is the authoritative product requirements document; this guide does not maintain a second copy of those requirements.

Read these documents in order:

1. This coordination guide.
2. The complete [Master specification](master-specification.md), including its unresolved decisions and deferred scope.
3. The [Trello and release handoff](trello-agent-handoff.md) for published build history, existing cards and outstanding release checks.
4. The [UI/UX agent handoff](ui-ux-agent-handoff.md) and [VISE compatibility handoff](vise-compatibility-handoff.md) for approved visual details and the documented technical assessment.
5. The [portable approved UI preview](../ui-preview/v0.4/README.md), including its local viewing instructions, source, artwork, asset manifest and documented differences from the current specification.
6. Task-specific source files, design assets and compatibility evidence at the commits relevant to the assigned work.

Read the current repository copies when beginning or resuming work. Record the exact specification commit and runtime baseline in each handoff. A chat attachment or remembered summary can become stale.

### Authority and changes

- The latest explicit user decision takes precedence. Planning records it in the specification and change history so other agents can follow it.
- The committed specification governs approved v0.4.0 scope. Trello mirrors scope and tracks execution; a card title alone does not redefine a requirement.
- Approved visual artifacts govern presentation within that scope. Sample data, browser-only controls and decorative mockup details do not establish new gameplay mechanics.
- Compatibility evidence establishes what an implementation can support. It does not silently delete an approved requirement or approve a different product behaviour.
- Preserve existing runtime behaviour where the specification does not authorize a change.

Proceed with routine decisions within an already authorized task. Escalate a genuine product conflict or scope change with the affected requirement, evidence and smallest viable alternative. Continue unaffected work while that decision is open.

## 2. Roles and ownership

| Role | Owns | Required output |
|---|---|---|
| Planning/Product | Master specification, requirement IDs, release boundaries and decision log | Updated requirements and a precise change summary |
| UI Design | Approved layouts, interaction details, logo/assets and visual states | Maintain the [UI/UX handoff](ui-ux-agent-handoff.md), final native asset export and manifest; record differences from the specification |
| VISE Compatibility | SDK, renderer, input, storage and native feasibility evidence | Maintain the [compatibility handoff](vise-compatibility-handoff.md), evidence matrix and open validation gates with versions, limitations and alternatives |
| Development | Implementation, data compatibility, tests and development installer | Branch/commit, changed files, verification evidence and remaining checks |
| GitHub/Release | Repository integration, published documentation, tags and authorized release packages | Verified commit/PR or release URL, artifact identity and release handoff |
| Trello | Approved roadmap, task state, acceptance checklists and master index | Verified card updates, links and outstanding discrepancies |

Planning, Design and Trello can operate in ChatGPT. Development, native verification and release packaging usually benefit from the local Codex workspace. These are workflow defaults, not access rules: a connected agent can update GitHub or Trello wherever the necessary tools are available.

Separate ChatGPT and Codex threads do not automatically share messages or local files. Repository documents and explicit handoffs provide coordination. Report an agent as notified only after a successful delivery or acknowledgement; publishing a document alone is not notification.

## 3. Baseline and branch discipline

The final repository review for this document used `main` at `ab4fcc8e17220e41432d56bddced87d00183e557`, including the UI/UX and VISE compatibility handoffs. The existing release handoff identifies v0.3.4.11 R3 and runtime commit `43cd40e1727a906b3758acde07433045b758df54`. Documentation commits can advance `main` without changing the published runtime.

Before implementation, inspect the latest `main`, release handoff and relevant branch history. Use the latest `main` as the baseline and integrate v0.4 work through `develop` or an isolated feature branch following the repository workflow. Inspect existing `develop` work before integrating; do not reset it or overwrite unrelated/uncommitted changes.

The current authorization covers publishing the coordination and specification documents to `main/docs`. It does not create a v0.4 runtime release or authorize a new release tag. Keep runtime work, documentation publication and release publication distinct.

Development builds use a **Python installer**. Public releases use **ZIP packages**. Preserve existing licensing and acknowledgements. Keep player saves, private settings, raw personal logs and credentials out of Git.

## 4. Divide the work without duplicating it

Use the specification's requirement families to identify work. Assign one active implementation owner per affected file or tightly coupled change. Reviewers may inspect the same files; parallel writers must agree on boundaries first.

| Work package | Requirement families | Lead and dependencies |
|---|---|---|
| Launch, profiles and navigation | START, PROF, NAV | Development with approved UI states and input/persistence findings |
| Home and ride-type branding | HOME, TYPE | Development; preserve eligibility and historical-data semantics |
| Offers, bookings and receipts | BOOK, ACT | Development; reuse the existing booking lifecycle and settlement |
| Configuration | CFG, PROF | Development with Compatibility; document schema, storage and application rules |
| Career and Help | CAREER, HELP | UI and Development; resolve only the affected open decisions |
| HUD and notifications | HUD, BOOK | Development; follow the approved fixed-layout scope |
| Native feasibility and validation | COMPAT and affected families | Compatibility, then Development/runtime tester |
| Roadmap reconciliation | All approved families and deferred items | Trello, using the committed specification |

At task start, state the owner, requirement IDs, intended files, baseline and expected deliverable. At handoff, include the actual changes and evidence. Do not launch overlapping rewrites or broad architecture work merely because a UI task touches those modules.

## 5. Evidence and status

Track these dimensions separately:

| Dimension | What establishes it |
|---|---|
| Approved scope | User decision recorded in the specification |
| Implemented | Inspectable code at a named commit |
| Automated verification | Named tests, command/environment and actual result |
| Native verification | Observed GTA/VISE behaviour with version, build and reproduction steps |
| Published | Verified remote commit, or an authorized release with its matching tag and assets |

A browser prototype validates its own design and simulated behaviour. It does not prove native rendering, input, game integration or performance. The [documented compatibility review](vise-compatibility-handoff.md) is provisional; its VISE-001 through VISE-006 validation gates remain open, with no runtime tests or probes reported. No new native v0.4 validation is established merely by creating these documents.

Keep failures, partial coverage and unknowns visible. Do not mark a feature complete from an attractive screenshot or infer a crash fix from a clean session. Apply the existing release handoff's validation and rollback process to actual builds.

## 6. Trello synchronization

Use the [live board](https://trello.com/b/7eM3HZRl/gta6-rdyme-partner) and [master index](https://trello.com/c/pXyUwCe0). Read current cards and checklist states before editing; other agents may have changed them since the handoff snapshot.

1. Match each approved work package to existing cards before creating a new card.
2. Link the canonical specification and relevant requirement IDs. Preserve useful discussion, evidence and historical links.
3. Reconcile names, release targets, acceptance criteria and deferred work against the specification. Do not treat old roadmap wording as a fresh approval.
4. Keep planned, implemented, testing and released states distinct. Move a feature to Done only when its defined completion criteria are evidenced; keep separate live-test/release checks open when unfinished.
5. Read back the changed cards, then return their URLs and any remaining discrepancies.

The source record confirms creation of the [configuration/profile card](https://trello.com/c/fZA6SHkC). It does not establish a complete synchronization of every later decision. Check the board instead of assuming either that synchronization is complete or that no newer work exists.

## 7. Standard handoff

Use this compact format for every substantive cross-agent update:

```text
Task / owner:
Requirement IDs:
Specification revision and exact commit:
Runtime baseline / working branch / result commit:
Changed files or assets:
Result and resulting behaviour:
Automated verification:
Native verification:
Publication status and URLs:
Remaining blockers or decisions:
Next owner and concrete action:
```

For a release, also include version, tag, ZIP filename, checksum, verified tests and pending live checks. A local build or branch push must not be announced as a public release.

## 8. Prompt for another agent

Copy this prompt into the existing agent's chat and identify its role:

```text
You are the [Planning / UI Design / VISE Compatibility / Development /
GitHub Release / Trello] agent for RydeME Partner.

Read the current complete documents:
https://github.com/diskondire/RydeME-Partner/blob/main/docs/ai/MASTER-COORDINATION.md
https://github.com/diskondire/RydeME-Partner/blob/main/docs/ai/master-specification.md

Use the master specification as the source of truth for v0.4.0 requirements.
Read docs/ai/trello-agent-handoff.md for existing release and board history.
Read docs/ai/ui-ux-agent-handoff.md and docs/ai/vise-compatibility-handoff.md
for the design and technical evidence relevant to your role.
Report the exact specification commit you read and any conflict with your
current work. Do not rely on older chat summaries or mockup sample values.

Continue your already assigned and authorized work within your role.
Keep deferred features out of v0.4.0. Preserve existing gameplay and data
except for approved changes. Record evidence for implementation, automated
checks, native checks and publication separately.

Return a short handoff using MASTER-COORDINATION.md. If a requirement is
blocked, identify its ID, evidence and smallest alternative; continue
unaffected work. Reading these documents does not authorize a new release.
```

### Immediate role-specific follow-up

- **Design:** export the final native-ready assets and manifest from the approved UI reference. Check them against the master specification, including its confirmed RydePool label, and keep the UI/UX handoff current.
- **Compatibility:** advance the existing evidence matrix and VISE-001 through VISE-006 gates. Resolve installed VISE version, text input, INI/persistence and rendering limitations before declaring native support.
- **Development:** map requirements to existing modules and prepare the configuration schema and selective-reset rules; isolate unresolved guided-ride behaviour from ordinary Help work.
- **Trello:** reconcile existing v0.4 cards and backlog against the committed specification and verify the result.
- **GitHub/Release:** preserve a single canonical specification, integrate authorized documentation changes and publish runtime artifacts only under the existing release authorization/workflow.
- **Planning:** maintain the decision log and resolve product questions reported by the other roles without reopening settled requirements.

## 9. Document history

| Revision | Date | Change |
|---|---|---|
| 1.0 | 2026-12-21 | Established shared reading order, ownership, evidence standards, handoffs and agent adoption prompt for v0.4.0. |
