# RydeME Partner v0.4.0 — Master Specification

> **Historical record — not an active work plan.** Version targets, branch names, checklists and instructions below reflect the original handoff. Start with [Master Coordination](MASTER-COORDINATION.md) for current requirements and evidence. Do not reopen old tasks solely because they appear here.

| Field | Value |
|---|---|
| Document revision | 1.0 |
| Updated | 21 December 2026 (Asia/Singapore) |
| Status | Archived approved scope; implementation and validation statements below are the original snapshot |
| Product owner | User |
| Requirements owner | Planning / coordination agent |
| Canonical copy | Historical approved v0.4 scope; see [current coordination](MASTER-COORDINATION.md) for active requirements |
| Agent entry point | [MASTER-COORDINATION.md](MASTER-COORDINATION.md) |
| Repository reviewed | main at [ab4fcc8](https://github.com/diskondire/RydeME-Partner/commit/ab4fcc8e17220e41432d56bddced87d00183e557), including the newly published UI and VISE handoffs |

## 1. Purpose and authority

This is the consolidated source of truth for the v0.4.0 product requirements. It records the user's functional approvals, subsequent corrections and final UI decisions. Agents must distinguish requirements from implementation, test evidence and publication status.

**v0.4.0 delivers the UI overhaul, ride-type rebranding and player configuration.** Broad CPU optimization, runtime profiling and technical-foundation work remain outside this release's planned scope.

Latest explicit user decisions take precedence. Record subsequent changes here, with their affected requirement IDs and approval basis, so every agent can work from the same revision. The approved requirements below supersede conflicting older mockups, prototype defaults and v0.4 entries in historical handoffs. Historical evidence and existing runtime protections remain valid unless an approved change explicitly affects them.

Approval establishes the intended behaviour. A conditional requirement still needs a supported implementation; it must not be marked complete merely because it appears here. An unresolved item blocks only the affected work. Continue independent approved tasks.

### Evidence and current status

| Source | What it establishes | Limit |
|---|---|---|
| Planning approvals Q1–Q32 and earlier configuration choices, 21 December 2026 | Functional scope and explicit exceptions captured in this document | Several implementation choices remain open |
| [Final UI approval record](ui-ux-agent-handoff.md), 21 December 2026 | Ride Types naming, fuel/repair access on Home and removal from Ride Types, Driver guide, Career comparison and visual direction | Browser approval does not validate native rendering; shared-booking naming is reconciled in section 5 |
| [Published UI prototype](https://rydeme-partner-v04-menu-d211.twinklingrosemary64.chatgpt.site/) | Visual and interaction reference | Sample data and browser persistence; not the GTA runtime |
| RydeME-v0.4-UX-Iteration-01.md | Earlier prototype, lifecycle reference and recorded browser/model checks | Its Services label and stricter online gate are superseded below |
| [Trello/release handoff](trello-agent-handoff.md) | R3 release baseline, historical tests, card links and synchronization workflow | Its v0.4 list predates this complete consolidation |
| [VISE compatibility handoff](vise-compatibility-handoff.md), 21 December 2026 | Preliminary feature matrix and six open validation gates; provisionally approved for development | No game execution or new API probes were performed by that review |

No v0.4 implementation, native test pass or release is certified by publishing this specification. The current compatibility handoff records **18 compatible and 8 conditional features out of 26 assessed, with no unsupported approach identified**. These are feasibility judgments, not API certifications or native passes; the earlier 17/9 summary was corrected by that handoff.

## 2. Baseline, preservation and delivery

- Start implementation from the latest main baseline, recording its exact commit. Develop v0.4 in an isolated branch and integrate through develop according to the repository workflow. Preserve unrelated changes.
- The reviewed release handoff identifies v0.3.4.11 R3 at runtime commit [43cd40e](https://github.com/diskondire/RydeME-Partner/commit/43cd40e1727a906b3758acde07433045b758df54). Documentation can advance main without changing the published runtime.
- Preserve player profile identities, saved progress, history, ratings, restrictions and membership data. Renaming a driver changes a display name, not the profile's storage identity.
- Preserve the existing booking lifecycle, boarding and exit guards, safe cancellation, shared safety holds and one-time settlement. UI changes must reuse authoritative runtime state.
- Keep actual game-money settlement separate from recorded profile earnings. Normal profiles do not gain independent wallets through this update; Developer simulation must not issue real payment.
- Retain acknowledgements and all applicable code, data, image and font licences.
- Development packages use a Python installer. Public releases use a ZIP with installation, upgrade and rollback instructions. Documentation publication is not authorization to tag or release a new game build.

## 3. Final visual and navigation direction

| ID | Approved requirement | Basis |
|---|---|---|
| NAV-01 | Primary tabs are **Home / Ride Types / Activity / Career**. Replace the former Services tab/page label consistently. Internal identifiers need not be renamed unnecessarily. | Final UI decision |
| NAV-02 | Keep the approved menu layouts, original cowgirl logo, lowercase **rydeme** visual wordmark and dark navy/charcoal, purple and pink identity. Use restrained surfaces, clear typography, consistent icons and usable spacing. | Final UI approval |
| NAV-03 | Mainstream ride-service presentation is the default. Luxury treatment is reserved for Gold and Platinum membership details. | Design approvals |
| NAV-04 | Settings are accessible before selecting a driver and from the application. Group settings by category. | Startup direction; Q28 |
| NAV-05 | Keep fuel and repair shortcuts on **Home** and remove them from **Ride Types**. Preserve existing operational guards and other established contextual actions. | Final UI correction |
| NAV-06 | Preserve understandable Back behaviour and a clear route back to an active booking. Do not end a shift or ride simply by navigating or closing the phone. | Approved navigation reference; runtime preservation |

The repository contains the brand asset at [rdyme_logo.png](rdyme_logo.png). The UI agent must confirm the exact approved export and provide native-ready assets. Generated moodboard mascots, sample statistics and decorative illustrations do not define new features.

The native implementation should follow the approved prototype's hierarchy while validating controller/keyboard focus, text fit, images and scaling. Exact browser CSS, animation and typography are not assumed to be directly supported by VISE.

## 4. Startup and profiles

| ID | Required behaviour | Basis |
|---|---|---|
| START-01 | Show the branded loading screen for approximately **2–3 seconds on the first app launch per game session**, then proceed to driver selection/settings. Do not replay it on normal phone reopening. | Startup approval |
| START-02 | Make profile-selection frequency configurable. Default to selection once per game session. | Q1 |
| PROF-01 | Keep two fixed customizable normal profiles and the existing Developer profile separately. Unlimited profile creation is not included. | Initial configuration Q2=A |
| PROF-02 | Show custom name, avatar, lifetime RydeME earnings, membership, rating, completed rides and current restrictions/suspensions. | Q2: A/B/D/E/F/G/H |
| PROF-03 | Support driver-name editing in-game and externally where supported. Use external configuration first if in-game text input is unavailable and external access is supported. Provide selectable profile avatars. | Initial configuration approvals |
| PROF-04 | Switch profiles only while offline. Also respect existing offer, trip, navigation and safety guards; switching must never bypass a suspension. | Q3; preservation |
| PROF-05 | Support full and selective profile reset with explicit confirmation. Define dependencies before implementation so totals, history and progression remain consistent. | Q4 |

“Earnings” means recorded RydeME income. Do not label it as an independent spendable wallet. Membership is the progression indicator; numbered XP levels in generated boards do not authorize a new XP system.

The Developer-mode setting is available through both in-game settings and the external configuration wherever supported. It remains separate from normal career data and payment behaviour.

## 5. Ride Types and service rebranding

### Approved display-name mapping

| Legacy service or booking model | v0.4 display name | Behaviour |
|---|---|---|
| Moto | **RydeBike** | Existing Moto model |
| Saver | **RydeLite** | Existing Saver model |
| Economy and Comfort | **RydeGo** | Combine vehicle eligibility; use Economy pricing and mechanics for new bookings |
| Economy XL | **RydeXL** | Existing Economy XL model |
| Premium | **RydePlus** | Existing Premium model |
| Premium XL | **RydePlus XL** | Existing Premium XL model |
| Executive | **RydeBlack** | Existing Executive model |
| Shared bookings | **RydePool** | Branding for the existing shared booking type |

RydePool is a booking type, not an additional vehicle-eligibility tier. The catalogue contains seven vehicle/service categories plus the shared-booking label. No new pooling algorithm or passenger capacity is authorized by the rename.

| ID | Required behaviour | Basis |
|---|---|---|
| TYPE-01 | Apply the names consistently to selection, offers, HUD, receipts, history, eligibility explanations and help. | Service rebranding approval |
| TYPE-02 | Enable eligible ride types by default and provide individual preference toggles. Preserve a player's subsequent explicit choices. | Q5 |
| TYPE-03 | Keep unavailable ride types visible and explain their eligibility requirements or rejection reason. | Q6 |
| TYPE-04 | Show vehicle name, usable passenger seats, condition and eligible ride types. Do not add an earning-potential estimate. | Q7 |
| TYPE-05 | Merge Economy and Comfort eligibility under RydeGo while retaining Economy pricing/mechanics. Do not rebalance other categories as part of the rename. | Q25=B |
| TYPE-06 | Display new names in historical records while preserving original stored identifiers, amounts, ratings and progress. Do not recalculate old Comfort fares using Economy rates. | Q26=B |
| TYPE-07 | Use RydePool for Shared while preserving existing membership/booking eligibility and passenger handling. | Q27=B |
| TYPE-08 | Preserve approved category artwork, fare information and selection controls. Supporting text is “Choose the types of rides you want to accept.” Use “ride type(s)” consistently in guide, selection messages and accessibility labels. | Final UI approval |

The migration must avoid duplicate selection entries, lost preferences or changes to an accepted booking. Development should document how legacy Comfort preferences map to RydeGo.

The UI handoff initially left Shared naming unconfirmed in its own workstream. The explicit planning approval Q27=B confirms **RydePool**; this consolidation supplies the missing cross-workstream decision. It does not add a new ride category.

## 6. Home, online state and active booking

| ID | Required behaviour | Basis |
|---|---|---|
| HOME-01 | Show today's earnings, completed rides today, rating, current demand/surge, incentives, vehicle eligibility and the online/offline action. | Q14: A/B/C/E/F/G/J |
| HOME-02 | Keep Home a consistent dashboard with a separate active-booking page. Provide a clear way to reopen that booking. | Q15=C |
| HOME-03 | Allow going online anywhere. Receive offers only when the driver is in an eligible vehicle and the existing dispatch conditions are satisfied. Explain when the driver is online but unable to receive bookings. | Q16=C |
| HOME-04 | Keep fuel/repair access on Home and preserve existing GPS/navigation rules. | Final UI correction |
| HOME-05 | The personal-vehicle card shows name, condition, eligibility and enabled ride-type count. A personal-vehicle photograph is not required; do not leave an empty photo slot or substitute the wrong vehicle. Representative artwork remains in Ride Types. Fuel/repair browsing keeps Home selected; existing trip-options access remains available. | Final UI approval |

HOME-03 supersedes the earlier prototype rule that required vehicle/service eligibility before the online action itself. Online state must not imply that a booking can currently be dispatched.

The incentives display is approved. A new incentive engine, reward schedule or invented payout is not. Use actual existing/configured incentives, or a clear empty state if none are available.

## 7. Booking interface and settlement

| ID | Required behaviour | Basis |
|---|---|---|
| BOOK-01 | Offers show branded ride type/icon, estimated fare, pickup distance, destination distance/name, passenger count, surge and estimated journey duration. | Q17: A–H |
| BOOK-02 | Keep passenger count visible in v0.4. Its removal from offers is a future backlog item, not a removal of passenger-capacity checks or receipt data. | Q17 exception |
| BOOK-03 | Accept bookings from both HUD and phone. Both controls operate on the same authoritative offer and cannot accept/settle twice. | Q18=C |
| BOOK-04 | Preserve the existing 30-second offer deadline and reject stale/expired offers. | Runtime preservation |
| BOOK-05 | On completion show only a small **noninteractive earnings notification**. Do not add a receipt button or hotkey to this notice. Full receipts remain available manually in Activity. | Q19=A |
| BOOK-06 | Keep quoted service, fare and relevant gameplay settings stable for the accepted ride. Payment occurs once after confirmed completion/passenger exit according to existing runtime rules. | Q10; preservation |

The UI must reflect authoritative pickup, finding/waiting, boarding, route preparation, ride and exit phases. Browser preview controls that simulate these events are development aids and do not belong in the player interface.

Preserve confirmation and safe-stop requirements for cancellation, and show the actual applicable penalty. Do not copy sample penalty numbers from artwork over the runtime/configuration rules.

## 8. Activity, history and receipts

| ID | Required behaviour | Basis |
|---|---|---|
| ACT-01 | Support Today, last seven days and all-time views, plus filters for ride type, completed/cancelled outcome and passenger rating, wherever the stored records support them. | Q20 |
| ACT-02 | Receipts include applicable recorded values: ride type, pickup/destination, distance, duration, base fare, distance fare, surge bonus, penalties/deductions, final earnings, passenger rating, comfort and passenger count. | Q21 |
| ACT-03 | Preserve the existing tip information and payment record when improving the receipt. Use the same completed-trip record for the receipt, history and totals. | Runtime preservation |
| ACT-04 | Handle empty history, cancelled trips and missing legacy fields honestly. Do not invent historical timestamps, routes, fares or performance values. | Data integrity |

The developer must inventory available journal fields. If a requested field is absent, document an appropriate empty/unavailable state and any additive storage change required for future rides. Older records remain readable.

## 9. Configuration and difficulty

### Approved configuration contract

| ID | Required behaviour | Basis |
|---|---|---|
| CFG-01 | Use one documented external configuration file, proposed filename **RydeME.ini**, with clearly separated sections. External read/write support and location must be verified. | Q32=C |
| CFG-02 | Provide in-game settings alongside external configuration wherever technically supported, including driver names and Developer-mode control. | Initial approvals; Q9 |
| CFG-03 | Cover cosmetic, HUD/notification and existing gameplay settings, including pricing, penalties and difficulty. Do not use “fully configurable” to introduce unrelated new systems. | Initial configuration Q3=D |
| CFG-04 | Use categorized pages: General, Appearance, Notifications, Gameplay, Economy, Career and Developer. Driver-specific controls must be clearly distinguished from global settings. | Q28=B |
| CFG-05 | Include **Casual, Standard and Custom** only. Standard preserves current default balance except the explicitly approved RydeGo merge. | Q8=B |
| CFG-06 | Editing an individual gameplay parameter automatically selects Custom; built-in presets remain intact. | Q29=A |
| CFG-07 | Restore defaults for one category or all settings. Make the scope of reset clear and preserve career progress unless a separate profile-reset action is confirmed. | Q30=C |
| CFG-08 | Cosmetic changes apply immediately where supported. Gameplay changes take effect after the current ride, preserving its quote and active rules. Show pending changes or explain an editing lock. | Q10 |
| CFG-09 | Validate types and ranges, handle malformed/missing values with documented defaults, preserve settings across upgrades and avoid partially applied writes. | Approved configuration safeguards |
| CFG-10 | Keep career records, ratings, membership and ride history in their persistent data store; configuration is not a replacement for saved progress. | Approved configuration safeguards |

### Parameter families to finalize against the runtime

| Family | Intended scope | Boundary |
|---|---|---|
| Profiles | Display name, avatar and existing profile preferences | Stable profile IDs; no wallet or unlimited-profile feature |
| General/appearance | Startup/profile-selection preferences and supported display options | Follow the approved design; do not invent extra themes |
| Notifications/HUD | Category toggles and Minimal/Standard mode | Fixed HUD geometry in v0.4; see section 11 |
| Gameplay | Existing timers, comfort, damage and related difficulty controls | Exact keys, safe ranges and Casual values require definition |
| Economy | Existing fare, surge and penalty parameters | Preserve accepted quotes and existing settlement |
| Career | Existing rating/progression thresholds where supported | Define effects on existing progression before exposing edits |
| Developer | Existing simulation/diagnostic preferences | No real-money effects or normal-profile corruption |

Before coding the storage layer, produce a key-level schema with type, default, range, global/profile scope, apply timing, persistence location and reset behaviour. Resolve precedence between external edits and in-game saves explicitly. Live reload is optional, not a release requirement.

If direct INI access is unsupported, retain the approved goal through a supported configuration/storage mechanism and record the proposed fallback. Do not claim an INI reader exists until its path and API have been validated.

## 10. Career and Help

| ID | Required behaviour | Basis |
|---|---|---|
| CAREER-01 | Keep current membership, progress, rating, completed rides, streak, earnings and benefits together. Show dispatch priority and Late Pickup Protection using authoritative runtime data. | Final Career design |
| CAREER-02 | Put the five-tier comparison behind a dedicated button. Show **Bronze, Silver, Gold, Platinum and Diamond**, their requirements/differences and Current/Earned/Locked states. | Final UI decision |
| CAREER-03 | Keep the approved pickup-protection and dispatch-priority illustrations with tappable detail panels. Preserve separation between the membership card and ratings row. | Final UI refinements |
| CAREER-04 | Membership comparison is a Career subpage, not another bottom tab. Locked memberships remain readable. Do not infer new perks, purchases or subscription charges from card artwork. | Final UI approval |
| HELP-01 | Keep **Driver guide** as the help entry. Open Help on first use; if the player skips, show a skip confirmation. Keep the guide accessible later. | Q11=C and final UI approval |
| HELP-02 | Include illustrated/text instructions for the real controls, ride types, booking flow, ratings and penalties. | Q12=C |
| HELP-03 | Do not award tutorial money, bonuses or achievements. | Q13=A |
| HELP-04 | A practical guided ride was requested, but its implementation is unresolved after the separate tutorial profile was deferred. Keep it tracked as an open decision; do not silently implement a tutorial profile. | Q12 and Q31 |
| HELP-05 | Remove the in-app quick walkthrough entry. Do not reinstate it as the practical guided ride without reconciling DEC-02 with the final UI decision. | Final UI approval |

Membership thresholds and benefit values come from the verified runtime/configuration, not sample mockup text. The five-tier display does not grant progression to existing players. Sample “Gold with 42 rides” is preview data, not a new default.

## 11. Notifications and HUD

| ID | Required behaviour | Basis |
|---|---|---|
| HUD-01 | Provide notification-category toggles while retaining critical booking and safety messages. | Q22=C |
| HUD-02 | Use a **fixed HUD layout** for v0.4. Position, scale and independent visibility customization are deferred. | Q23=A |
| HUD-03 | Offer **Minimal and Standard** display modes. Keep essential offer/timer/critical information available; define each mode's exact component set before implementation. | Q24=B |
| HUD-04 | Keep completed-trip notifications noninteractive, even when other HUD controls accept bookings. | Q19; Q18 |

HUD-02 supersedes earlier configuration examples promising adjustable HUD coordinates or size. Minimal/Standard modes and notification-category preferences remain approved.

## 12. Compatibility and open decisions

The VISE compatibility agent owns evidence collection in the separate technical workstream. The [published handoff](vise-compatibility-handoff.md) provides the preliminary matrix and **VISE-001–VISE-006**, all open at this consolidation. Advance that existing record rather than creating a competing matrix. Record exact versions, source/API references, test steps, observed results and limitations; documentation review does not replace testing the installed SDK/runtime.

| ID | Item to resolve | Owner / required output |
|---|---|---|
| COMPAT-01 | Installed VISE version and supported native phone rendering path | Compatibility: exact version evidence and supported APIs |
| COMPAT-02 | In-game text input, name length/characters, persistence | Compatibility + Development: input/storage probe and fallback |
| COMPAT-03 | External configuration read/write path, supported APIs and reload | Compatibility: documented permission/path and observed read/write result |
| COMPAT-04 | Logo/icons/benefit artwork, fonts, clipping, scaling and transitions | UI + Compatibility: exported assets and native visual checks |
| COMPAT-05 | Controller/keyboard focus and HUD/phone acceptance | Compatibility + Development: native input checks, including duplicate input |
| COMPAT-06 | Save migration, settings application and journal fields | Development: schema/migration plan and meaningful regression evidence |
| COMPAT-07 | Bounded UI/runtime regression and package verification | Development / QA: satisfy the relevant VISE-005/006 checks against the same baseline; keep the broader CPU investigation deferred |
| DEC-01 | Configuration precedence, key ownership/ranges, Casual values and reset dependencies | Development proposes a schema; Planning resolves product/balance changes |
| DEC-02 | Practical guided ride without a separate tutorial profile; effect on normal stats/payout | Planning + Development: explicit supported approach or approved deferral |
| DEC-03 | Minimal/Standard HUD contents, critical-notification category boundaries | UI + Development: concrete mapping preserving approved behaviour |
| DEC-04 | Daily-incentive and historical-data availability | Development: existing source or honest empty state; report missing mechanics |
| DEC-05 | Final asset snapshot matching the approved live prototype | UI: export/version, screen inventory and asset provenance |

Do not hold up unrelated documentation or UI work for these items. Do not substitute guessed APIs or unapproved mechanics to close a gate.

### Explicit conflict resolutions

- **Services vs Ride Types:** use Ride Types in current UI and requirements. Historical descriptions may retain their original wording.
- **Online eligibility:** HOME-03 wins over the earlier prototype's eligibility gate on going online.
- **Mid-ride settings:** protect the current ride. Queue accepted changes or explain the lock; do not alter its active quote/rules.
- **Tutorial:** first-use Driver guide is approved; the quick walkthrough entry is removed; the tutorial profile is backlog; the practical ride remains an open implementation decision.
- **Shared branding:** Q27=B confirms RydePool, filling the missing label in the UI workstream's earlier handoff.
- **HUD configuration:** fixed layout wins over broad earlier configuration examples.
- **History renames:** update display mapping, not past financial records.

## 13. Deferred and excluded scope

| Item | Disposition |
|---|---|
| Broad CPU investigation, runtime profiling and technical-foundation/NPC architecture work | Backlog / proposed v0.5; no committed release date |
| Adjustable HUD position, scale and independent visibility | Future backlog |
| Removing passenger count from booking offers | Future update; keep it in v0.4 |
| Dedicated tutorial profile | Backlog |
| Realistic/Hardcore difficulty presets | Excluded from v0.4 to save development time |
| Tutorial rewards | Not approved |
| Independent wallet/cash systems, withdrawals and a new incentive engine | Outside this UI/configuration release |
| New pooling algorithms, extra passenger capacity, new booking categories or economy rebalance beyond the approved merger | Not implied by service renaming |
| Interactive completion-toast receipt buttons | Rejected for the approved completion flow; no future approval recorded |

Routine regression checks needed to keep the UI functional are still required. This does not reopen the deferred CPU investigation as a release work package.

## 14. Acceptance checklist

These checks must be linked to an implementation commit and the applicable automated or native evidence. Unrun checks remain open.

- [ ] START/PROF: initial 2–3 second startup flow, configurable profile selection, long/custom names, avatars, restrictions and restart persistence work.
- [ ] PROF: offline-only switching, pending-trip guards, reset cancellation and approved selective/full reset preserve the intended records and shared holds.
- [ ] NAV: Home / Ride Types / Activity / Career labels, Settings access, Back behaviour and active-booking return match the approved design.
- [ ] TYPE: all names and historical mappings are consistent; RydeGo union eligibility uses Economy mechanics for new quotes; legacy data and active quotes remain intact.
- [ ] HOME: online is available without an eligible vehicle, but dispatch waits for eligibility; fuel/repair is accessible on Home and absent from Ride Types.
- [ ] BOOK: HUD and phone accept the same live offer, deadlines are enforced, cancellation remains safe and completion settles once.
- [ ] BOOK/HUD: completion notice has no interactive receipt control; receipts remain manually accessible.
- [ ] ACT: filters and receipts use recorded data, totals reconcile and empty/legacy/cancelled states are handled.
- [ ] CFG: documented keys, supported storage, malformed values, defaults, preset switching, apply timing, upgrade preservation and restart/reload behaviour are verified.
- [ ] CAREER/HELP: five-tier comparison and benefits reflect real data; first-use Help and skip confirmation work; no tutorial profile/rewards ship accidentally.
- [ ] HUD: fixed Minimal/Standard modes and category controls preserve critical messages and readable input prompts.
- [ ] COMPAT: native assets, focus, layout, text input and persistence are verified on the stated VISE/game versions; browser checks are labelled separately.
- [ ] Packaging: development installer and release ZIP follow the repository workflow; clean install, upgrade and rollback preserve user data and licences.

Native UI validation is still needed even if browser and offline model tests pass. Keep existing R3 live-test unknowns separate from this release's feature-completion status.

## 15. Coordination, tracking and revision history

[MASTER-COORDINATION.md](MASTER-COORDINATION.md) defines responsibilities, handoff fields and the agent adoption prompt. Trello tracks execution against these requirement IDs; it does not independently redefine the release.

The existing [configuration card](https://trello.com/c/fZA6SHkC) records an earlier approved scope. Other known v0.4 cards are [receipt typography](https://trello.com/c/CmyEuHBr), [dedicated service page](https://trello.com/c/bC7rvR8S) and [Help/tutorial](https://trello.com/c/gul6WF4d). Reconcile their current contents with this specification before updating them; avoid duplicates and keep unresolved work open.

| Revision | Date | Change |
|---|---|---|
| 1.0 | 21 December 2026 | Consolidated approvals Q1–Q32, original configuration choices and final UI corrections; established requirement IDs, conflicts, backlog, validation gates and coordination links |

For each later revision, record the changed IDs, reason/approval, affected agent tasks and migration/testing impact. Never use a document edit as evidence that a feature shipped.
