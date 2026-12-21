# RydeME Partner v0.4 — approved UI/UX status

> **Master coordination:** Read [MASTER-COORDINATION.md](MASTER-COORDINATION.md) and the [v0.4.0 master specification](RydeME-v0.4.0-Master-Specification.md) for consolidated scope, agent responsibilities and resolved cross-workstream decisions. This role handoff retains its evidence and history.

**Design status: approved on 21 December 2026.**

This document records the approved UI decisions and the remaining implementation work. Read it alongside the [Trello/release handoff](trello-agent-handoff.md).

## Status boundaries

| Work | Status |
| --- | --- |
| Menu appearance and layout | Approved |
| Browser interaction prototype | Completed for design review |
| Native game integration | Requires separate implementation and verification |
| VISE compatibility | Requires separate technical validation |
| Game release | Not established by UI approval |

The approved design should guide implementation. A browser demonstration does not prove that the same menu is running in the game.

## Approved menu decisions

| Area | Decision |
| --- | --- |
| Entry flow | Loading → driver profile selection or Settings → Home |
| Main navigation | **Home · Ride Types · Activity · Career** |
| Branding | Use **RydeME Partner** for display text and the [supplied circular logo](../pro/scripts/media/rdyeme_mark.png) in the app. Preserve the dark navy/purple/pink identity and readable typography |
| Membership styling | Preserve the established Gold and Platinum treatment |
| Personal vehicle | Show name, health, eligibility and enabled ride-type count without requiring a vehicle photograph |
| Ride Types | Keep the category artwork, selection controls, availability explanations and fare information |
| Fuel & repair | Keep the main-menu shortcut on **Home** and remove the duplicate from Ride Types. Fuel/repair browsing keeps Home selected. Existing trip-options access remains |
| Activity | Preserve ride history, earnings, insights and receipt/performance views |
| Career | Keep current membership, progress, ratings, completed rides, streak, earnings and benefits together |
| Membership comparison | Open it through **Compare memberships** in Career. Show **Bronze, Silver, Gold, Platinum and Diamond**, with requirements, differences and Earned / Current / Locked states |
| Benefit artwork | Keep the approved illustrations for pickup protection and dispatch priority, with tappable detail panels |
| Spacing | Preserve the added separation between the membership card and the ratings row |
| Help | Keep **Driver guide** and remove the in-app quick walkthrough entry |

The full membership comparison is a Career subpage, not an additional bottom-navigation tab. Locked memberships remain readable so drivers can understand future progression.

A missing personal-vehicle image must not create an empty photo slot or substitute the wrong car. Representative vehicle artwork remains in the Ride Types catalogue.

## Approved naming

Use **Ride Types** for both the page heading and bottom-navigation label.

Supporting text: **“Choose the types of rides you want to accept.”**

| Existing category | Approved name |
| --- | --- |
| Moto | RydeBike |
| Saver | RydeLite |
| Economy | RydeGo |
| Economy XL | RydeXL |
| Comfort | Merge into RydeGo |
| Premium | RydePlus |
| Premium XL | RydePlus XL |
| Executive | RydeBlack |

Shared bookings use **RydePool**, confirmed by planning decision Q27=B and consolidated in the master specification. This is a booking-type label, not a new vehicle tier. Use “ride type(s)” consistently in the guide, selection messages and accessibility labels.

## Implementation handoff

- [ ] Preserve the approved layout, branding and navigation while adapting it to the supported native renderer.
- [ ] Connect the menus to actual driver, vehicle, booking and career data.
- [ ] Preserve existing saves and stable internal identifiers when changing visible names.
- [ ] Obtain the approved visual assets through the project's authorized sharing process.
- [ ] Validate text and image scaling, input focus, keyboard/controller navigation and back behavior in the game.
- [ ] Check new-driver, unavailable-ride-type, locked-membership and missing-image states.
- [ ] Verify that membership descriptions match the authoritative gameplay rules rather than inventing benefits for presentation.
- [ ] Record native testing and compatibility evidence separately from design approval.
- [ ] Reconcile older planning references to “Services” and the quick walkthrough with these approved decisions.

The browser's external testing controls and sample records are demonstration aids, not additional in-game menu requirements.

## Coordination note

Use this document as the UI approval record when updating the project-wide specification or relevant planning cards. Keep **design approval**, **implementation**, **testing** and **release** as separate statuses.

This documentation update records the UI status only. It does not change native runtime files, publish a game release or update Trello cards.
