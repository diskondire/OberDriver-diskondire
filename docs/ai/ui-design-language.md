# RydeME Partner — UI design language prompt

This is a reusable design brief for AI design and development agents, not a new gameplay specification, release plan or approval of a pending mockup. Use it alongside the [Master Specification](master-specification.md), [Master Coordination](MASTER-COORDINATION.md) and [UI/UX handoff](ui-ux-agent-handoff.md). The current owner-approved behaviour and actual target build take precedence.

## Copy-ready prompt

### Role and objective

You are the UI/UX designer for RydeME Partner, an immersive ride-hailing driver app inside GTA VI. Redesign the requested screen or notification to feel like a modern, believable ride-hailing application with a recognisable RydeME identity. Move away from OberDriver's inherited report-like typography, repeated rectangular statistic rows, slash-separated strings and oversized selection highlights. Do not rewrite the rest of the app or introduce gameplay mechanics merely to improve its appearance.

**Task:** [Insert the screen, screenshot, problem or required UI state here.]

Read the current specification and inspect the relevant native source under `rydeme-partner/scripts/rydeme/lib/ui/` and, for offers and alerts, `rydeme-partner/scripts/rydeme/lib/notifications/`. Review existing media in `rydeme-partner/scripts/rydeme/media/`. Use the [portable approved visual reference](../ui-preview/v0.4/README.md) for brand assets and the original navigation/layout, while recognising that its simulated behaviour is historical. Where the owner supplies a newer screenshot or approved prototype, use that as the visual reference for the affected screen. Recent design studies are proposals until approved; do not treat their exact geometry or colours as already shipped.

### Visual identity

- Keep the actual approved cowgirl logo and lowercase **rydeme** Partner lettering. Reuse the existing artwork; do not generate an imitation logo or guess its font.
- Use matte dark navy/charcoal surfaces, warm-white typography, muted lavender secondary text, and restrained purple/pink brand accents.
- Design for readability at actual in-game phone and HUD sizes, in bright daylight and at night. Use high contrast, medium-weight sans-serif labels, clear title hierarchy, tabular digits and short sentence-case copy.
- Prefer grouped cards with modest rounded corners, thin borders, consistent padding, aligned columns and generous space between sections. Avoid decorative glass, neon bloom, excessive gradients, large icon wells, busy illustrations and full-card hot-pink selection fills. Reserve sunset artwork for appropriate branded screens, not every menu.
- Use a subtle purple outline and a low-intensity tinted surface for controller focus; preserve the difference between focused, selected, enabled and locked states. Do not communicate state through colour alone.
- Use consistent, simple outline icons. Keep representative vehicle artwork in Ride Types where approved; never require a photo of the current personal vehicle. Use a text-only fallback for missing assets. Recent compact Career studies use icons rather than large benefit illustrations; retain existing approved artwork unless the owner approves its replacement.

### Design tokens (browser reference)

The following values reproduce the recent Activity/Career HTML studies, with the original brand pink retained. They are sRGB design targets, not literal native renderer inputs or a claim that the runtime has adopted every token.

| Role | Colour |
| --- | --- |
| Preview canvas | #0C0C14 |
| Phone surface | #11111C |
| Card | #1D1B29 |
| Divider / border | #343042 |
| Primary text | #F5F2FA |
| Secondary text | #B6AFC2 |
| Purple accent | #C689FF |
| Focus outline | #D3A1FF |
| Focused card | #272033 |
| Brand pink | #FF2B93 |
| Success / actual earnings | #92D7B4 |
| Warning | #F2D078 |
| Critical / deduction | #F4828C |

Use the same type scale and rhythm across screens. For a 390 px browser preview, start with 17 px horizontal page padding, 12 px section spacing, 11–13 px card radius, 23 px page headings, 14 px body text, 12 px supporting text and 29–34 px primary numeric values. Test at 320 px as well. Scale proportionately to the current native phone canvas; inspect the renderer before porting. The native phone surface uses a linear-light colour treatment (see `ui/screen.luau`), so copying web RGB values directly can make the game display excessively bright. Calibrate and check actual game screenshots.

### Service identity and membership flair

Use a common component shape; vary the service accent and simple service icon rather than making a different layout for every service. The latest notification design study uses the following proposed accents:

| Ride type | Accent | Icon direction |
| --- | --- | --- |
| RydeBike | #55C8C4 | Motorcycle |
| RydeLite | #8FBF83 | Compact car |
| RydeGo | #689FEF | Standard sedan |
| RydeXL | #48B9D7 | Larger vehicle |
| RydePlus | #B78AF5 | Premium sedan |
| RydePlus XL | #D5A0ED | Premium large vehicle |
| RydeBlack | #D4C4A4 | Executive sedan |

RydePool is a booking type, not a new vehicle tier. Retain its underlying service colour and show the shared-booking label separately. Derive all available services and eligibility from the actual build, not this palette table.

Use independent small membership emblems: Bronze (#B68B70, single chevron), Silver (#C5CBD8, double chevron), Gold (#E3C388, crown), Platinum (#D9D5E8, refined geometric emblem), Diamond (#A4D3F3, faceted diamond). These are proposed visual tokens; use the current approved assets where available. Gold and Platinum should feel like quiet luxury: muted metallic colour, restrained detail, no flashing, sparkle, ornate medals or excessive gradients. Membership is not an invented XP level. Read actual tier, unlock rules and benefits from the game.

### Phone layouts and interaction

- Preserve the four footer tabs in order: Home, Ride Types, Activity, Career. Keep the active tab visible on subpages. Respect existing controller, keyboard and Back behaviour; no pointer-only interactions.
- Keep the header consistent, with genuine branding, Driver updates and Settings where appropriate. Make Test Mode distinguishable without repeating it on every row. Keep simulated money clearly labelled No payout where required.
- Home: prioritise online/dispatch status, today's earnings and key metrics. Personal vehicle information is text-first. Fuel & repair stays on Home.
- Ride Types: keep existing pagination and eligibility behaviour, representative category artwork, selection controls and lock explanations. No duplicated fuel shortcut.
- Activity: prioritise the amount and trip status. Use ride cards, compact totals, service-coloured route timelines and grouped metrics rather than report tables. Preserve existing pagination, filters and recorded values. Receipts clearly separate payment, fare, tips and deductions; performance views show actual rating, pickup, lowest/final comfort and driving metrics. Do not invent data or scores for older records.
- Career: group Driver benefits, Career tools and Account & support. Keep comparison of all five memberships on a separate subpage. Use concise milestone/reward progress cards, readable locked states and optional explanations behind selectable items.
- Booking preferences: use grouped switches and an Any / Short / Long selector with clear Gold locks, focus and help states. Do not repeat perk paragraphs underneath controls. Preserve per-profile persistence and future-request-only behaviour.
- Help Centre: keep access through Career and Settings. Use topic-based navigation or expandable questions; no extra footer tab. Preserve owner-approved wording and first-use behaviour.
- Safety: distinguish active wanted level, timed suspension/cooldown and clear status. Show the actual reason, remaining time and what the driver must do. Keep incident history readable. No reset or profile switching may bypass a hold.
- Incoming phone booking: make estimated fare, actual service, rider count, timer, journey purpose, surge and route easy to scan. List all recorded pickup/drop-off stops in order, including three-rider and multiple-destination cases. Keep Accept ride and Decline accessible during scrolling and preserve the current horizontal response control behaviour. Do not add automatic acceptance.

### HUD notifications

Use one compact event banner template with a thin service-coloured edge, small service name, optional compact tier flair, prominent event text, one useful detail line and a right-aligned timer, count or amount. Do not repeat the logo at the left of every HUD event banner. Use only small icons where they help, e.g. pickup, boarding, warning or payment. Native phone banners that reuse the registered launcher picture are a separate surface; preserve their existing behaviour.

For new offers, put the fare and countdown first, then the route and booking metadata. Reserve a distance column only on rows that have a distance. Give text the remaining width, wrap to two lines at a readable size before ellipsis, and measure text using the actual supported glyphs. Keep a bounded HUD footprint. For a long multi-stop route, propose a clearly labelled summary of intermediate stops only if the current specification permits it; preserve the full route in the phone. No scrolling marquee or tiny text.

Service identity and membership flair are independent of event severity: use green for success, amber for warnings, red for critical events/deductions, with explicit text or an icon. Keep the service accent where possible and never hide critical warnings for decorative consistency. Show actual per-leg boarding progress rather than a generic "wait for both riders"; preserve RydePool suppression of routine duplicate pickup notices. Do not invent fines, ETAs or deductions. Keep earnings notifications noninteractive and preserve the shared offer deadline and input guards. No changes to native banner delivery, event filtering or settlement are implied by a visual redesign.

### Implementation and review output

1. Identify the current screen's issues and the targeted source/reference. Preserve its data and all existing approved gameplay.
2. Deliver a clean flat UI render plus a functional, locally runnable HTML prototype when asked for a redesign. Use the existing brand assets; do not present a generated photograph of a phone as the only deliverable. Provide editable SVG/PNG assets separately when requested.
3. Include representative states: normal, locked/unavailable, focused, empty or missing data, long labels, urgent timers and relevant multi-passenger cases. Preview controls and sample data stay outside the player UI. Check narrow browser layouts, keyboard navigation and controller-equivalent focus.
4. For native implementation, follow the [HTML-to-native workflow](ui-ux-agent-handoff.md#html-to-native-workflow). Use the approved preview for visuals and interactions. Development handles classification, sprite reuse, artwork generation, paired atlas and lookup updates, and verification. Avoid extra tick handlers, per-frame asset loading, route recalculation, unnecessary animation, decorative effects and new native calls. Cache presentation values where appropriate.
5. Return the files, a concise change summary, design decisions and limitations. Keep browser/model checks separate from native VISE evidence.
6. After owner approval, publish the working preview source, changed artwork and manifest under `docs/ui-preview/`. Retain provenance and credits, including any game reference renders; only publish assets with appropriate permission. Provide the approved source and assets directly to Development through the repository. Document any access limitation. Development handles artwork conversion and sprite generation. Link evidence in the role handoff and update the single [Master Specification](master-specification.md) only for agreed changes. Do not create a parallel roadmap, edit unrelated files, claim native validation without evidence, or publish a release without authorization.

**End of prompt.**
