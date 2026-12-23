# RydeME Partner v0.4 — approved UI preview

This folder contains the complete, portable browser prototype for development review: application source, styles, artwork, and the existing state-model tests.

**Visual baseline:** approved design version 5, source revision `f80186d0ec478e0688159d8d7fa81635e4655305`. This identifier is the originating frontend revision; it is not a native-mod commit. The files in `dist/` and `tests/` are copied unchanged from that revision.

This is the approved historical visual baseline. Use the [current master specification](../../ai/master-specification.md) and [Master Coordination](../../ai/MASTER-COORDINATION.md) for new functional implementation. The [Original UI approval](../../history/v0.4-ui-approval.md) and [historical VISE review](../../history/v0.4-vise-compatibility.md) preserve the original evidence. The browser snapshot is not a current native-runtime specification.

## Open it locally

No npm install, build step, account sign-in, or connection to the hosted Site is needed.

From the **repository root**, on Windows:

```powershell
py -m http.server 8000 --bind 127.0.0.1 --directory docs/ui-preview/v0.4/dist
```

On macOS/Linux:

```sh
python3 -m http.server 8000 --bind 127.0.0.1 --directory docs/ui-preview/v0.4/dist
```

Open **http://127.0.0.1:8000/**. Use the local HTTP server rather than double-clicking `index.html`, because the app uses JavaScript modules. Stop the server with **Ctrl+C**.

The server binds to this computer only. The preview uses browser-local sample data. **Reset demo** clears that preview data; it does not touch game saves.

## Review the key screens

| Screen or state | How to reach it |
| --- | --- |
| Loading / driver selection | Fresh browser storage, or use **Replay launch screen** / **Reset demo** |
| Home | Choose a driver and continue; toggle online/offline to inspect both states |
| Ride Types | Bottom navigation; toggle available categories or tap a lock for its explanation |
| Fuel & repair | Home's shortcut; it is deliberately absent from Ride Types |
| Career | Bottom navigation; review membership, progress, statistics and benefits |
| Five memberships | Career → **Compare memberships** |
| Illustrated benefit details | Career → pickup protection or dispatch priority |
| Activity | Bottom navigation → Rides / Earnings / Insights; open a recorded ride |
| Booking / active ride / receipt | Go online; use **Preview controls** to send and advance a simulated booking |
| Settings | Header gear, or the driver-selection screen |
| Driver guide | Career or Settings |
| New-driver / empty history | Go offline, switch to Profile 2, then review Home and Activity |

The external **Preview controls** and **How to try** belong to the review harness. They are not additional player-facing controls to port into the game.

## Source map

| File | Purpose |
| --- | --- |
| `dist/index.html` | Browser entry page and preview frame |
| `dist/app.mjs` | Screen rendering, navigation, dialogs, demo controls, local persistence |
| `dist/model.mjs` | Illustrative state machine, sample profiles and simulated ride transitions |
| `dist/icons.mjs` | Inline outline-icon definitions |
| `dist/styles.css` | Base layout, typography, controls and responsive behavior |
| `dist/graphics.css` | Logo/wordmark treatment, backgrounds and portrait cropping |
| `dist/service-refinement.css` | Ride Types and photo-free personal-vehicle presentation |
| `dist/career.css` | Career, membership comparison and benefit panels |
| `dist/assets/` | All images required by the approved preview |
| `ASSET-MANIFEST.json` | Asset dimensions, formats, origin, usage and file integrity values |
| `tests/model.test.mjs` | Existing Node state-model checks |
| `extras/rydeme-launcher-circular-master.png` | Later circular launcher design, supplied separately from version 5 |

The wordmark is cropped from the supplied logo artwork in the markup/CSS. Do not substitute a guessed font. The browser's body-font stack uses available system fonts; no font binary is bundled.

The portrait and benefit illustrations are two-panel sprite images. Preserve their crop and panel mapping when adapting them; see the manifest and the relevant CSS.

## Historical implementation notes

The table records the original comparison at design approval. The [Master Specification](../../ai/master-specification.md) and [driver guide](../../../rydeme-partner/README.md#driver-profiles) supersede these proposals, including name and avatar editing. Lucia and Jason have fixed names and portraits.

| Snapshot behavior | Original v0.4 plan |
| --- | --- |
| Uses Shared-booking wording; no RydePool display label | Use the confirmed **RydePool** booking-type name; it is not an eighth vehicle tier (TYPE-07) |
| Requires an enabled, eligible ride type before going online | Allow online state without an eligible vehicle, with dispatch waiting for eligibility (HOME-03) |
| Driver guide opens manually | Implement first-use Driver guide and skip confirmation (HELP-01); guided-ride behavior remains a separate open decision |
| Contains fixed sample profiles and a limited Settings page | Implement the current PROF/CFG requirements, supported name/avatar editing, configuration and selective-reset rules |
| Activity uses a small sample history | Implement the required filters and recorded-data handling (ACT), without inventing historical values |
| External controls simulate driving and settlement | Connect authoritative runtime events and preserve existing booking/payment guards (BOOK) |

The snapshot's sample fare, vehicle, rating, demand and timing values are demonstration data. Native code/configuration remains authoritative for actual gameplay. Approval of the browser layout does not validate rendering, input, persistence or performance inside VISE.

## Circular launcher artwork

The owner subsequently requested a circular phone-app icon retaining the approved cowgirl identity. The transparent PNG master is included under `extras/`; it was generated after version 5 and is **not wired into the unchanged browser snapshot**.

The existing native launcher asset was inspected as a 128 × 128 RGBA PNG. The supplied master is a higher-resolution design source. Export the required runtime size/format and verify the circular edge and readability in-game before replacing the native texture. No native launcher file is replaced by this folder.

## Checks

From the repository root, with Node.js available:

```sh
node --check docs/ui-preview/v0.4/dist/app.mjs
node --check docs/ui-preview/v0.4/dist/model.mjs
node --test docs/ui-preview/v0.4/tests/model.test.mjs
```

The export was checked for complete local asset references and equality with the approved source snapshot. These are browser/source checks, not native VISE test results.

## Artwork provenance and scope

- The logo is the owner-supplied approved artwork.
- City, portrait and benefit illustrations were generated for the prototype. The circular launcher master is the later requested design derivative.
- Vehicle renders and their original public source URLs are documented in [SOURCES.md](dist/assets/vehicles/SOURCES.md). Retain those credits. Reference vehicles do not establish GTA VI availability or ride eligibility.
- Source/artwork publication here does not change the live Site, the native mod, Trello cards, or release packages.

Use this export for visual comparisons. Consult the [open checks](../../ai/master-specification.md#open-checks) for pending native verification.
