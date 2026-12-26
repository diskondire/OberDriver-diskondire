# UI/UX agent handoff

Use `develop` by default. Check [research evidence](../research/README.md) and approved designs separately.

Start with [Master Coordination](MASTER-COORDINATION.md) and the [Master Specification](master-specification.md). This handoff defines the standing workflow for all Codex agents implementing approved UI.

## Developer Home · dev.14

The [unified workspace](../testing/0.5.5-dev14.md) supersedes the standalone Tools submenu. The earlier HTML previews document control behaviour and brand references. Reuse the shared workspace surfaces, the existing row textures and the solid fallback colours. White text masks and pre-coloured rows need different modulation. Preserve the 1024 × 512 label sheet and both strict sprite limits.

Replay `-Landing` for Overview and the Runtime shortcut, then `-Developer` for configuration, Review and choices. Include default replay, `-LinearMenu`, `-LinearMenu -NoLabels` and `-NoLabels -MissingMenu`. The brightness approximation cannot establish native acceptance. Verify keyboard and controller focus, global bumpers, cancellation, modal input isolation, the locked appearance and both normal dashboards.

## v0.5.6 planning

Follow the [owner decisions](0.5.6-owner-review.md), especially 07–09, and the [integration architecture](0.5.6-perks-integration.md). The layout direction, service wording and late-pickup messaging policy are approved. Preview Benefits stays read-only under Driver. For item 02, show which limit is exhausted, the next reset, the applicable review, streak loss and zero earnings before confirmation. State that no funds will be deducted. Use [both approved mockups](../ui-preview/v0.5.6/README.md). Route changes through [Central Coordination](MASTER-COORDINATION.md#v056-coordination). No implementation authorization is implied.

## Responsibilities

- Use the latest approved HTML, styles, assets and interactions for the affected screens. The [v0.4 reference](../ui-preview/v0.4/README.md) and [original approval record](../history/v0.4-ui-approval.md) remain useful for unchanged areas and provenance. Preserve branding, stable identifiers and gameplay rules unless the owner changes them.
- After owner approval, publish working preview source and assets, update the handoff/coordination references, and provide changed assets directly to Development when possible. Disclose if direct delivery is unavailable.
- Keep design approval, native implementation, compatibility and release separate. Review the current build before treating any historical checklist as open or complete.

## HTML-to-native workflow

Apply this workflow whenever implementing an approved HTML preview. The implementing agent performs the analysis, conversion, sprite generation and verification. The owner does not need to tag elements, prepare artwork or run tools.

### 1. Capture the reference and map interactions

- Record the approved preview revision or supplied file, target build and affected screens. Run the prototype and capture each relevant state at matched sizes. Exercise its controls and record focus order, scrolling, selection, disabled actions, transitions, closing and Back destinations.
- Trace each action to the real Luau state, data and input handler. Reuse [app navigation](../../rydeme-partner/scripts/rydeme/lib/ui/app.luau), [screen layouts](../../rydeme-partner/scripts/rydeme/lib/ui/screen.luau), [phone drawing](../../rydeme-partner/scripts/rydeme/lib/ui/phone.luau) and [notification cards](../../rydeme-partner/scripts/rydeme/lib/notifications/card.luau) as applicable. Keep mock values and preview controls out of gameplay. Preserve event timing, input guards, storage and settlement rules.
- Translate measured spacing, type, alignment, stacking, clipping, opacity and hit areas to the existing phone canvas or HUD coordinate system. Account for native scaling, safe areas, glyph metrics and color conversion. Use the real renderer and controls. A screenshot of a screen cannot substitute for working navigation and live data.
- Before editing, save the current native sprite streams, replay images, texture sizes and test results for the same states. Extend the fixtures for newly approved states.

### 2. Classify elements automatically

Compare the preview across states, languages and data lengths, then check each value against its runtime source. A value that happens to stay constant in a demo can still be dynamic.

| Element | Native treatment |
| --- | --- |
| Existing logo, icon, vehicle, repeated shape or exact label | Search [existing media](../../rydeme-partner/scripts/rydeme/media/) and drawing helpers first. Reuse the matching sprite, mask or primitive. Keep focus, tint, opacity and animation live. |
| Repeated fixed caption or finite service label | Reuse a matching group or generate a tintable white mask when it reduces submissions and preserves rendering. Select the actual string at runtime. |
| Names, fares, distances, timers, counts, routes, user messages or variable layout | Use live values and the existing measurement, fit, wrap, truncation and glyph paths. Keep translated, accented and CJK text supported. |
| Mixed content | Separate a fixed caption from a live value only if the approved order, alignment and localization still work. Otherwise render the complete line dynamically. |

### 3. Generate artwork and lookup data together

For new icons or other fixed artwork, extract the approved vectors and assets and adapt them to the existing generators. Use the locked development dependencies including `sharp` and `@resvg/resvg-js`. The portable CI install omits these. In an isolated checkout, run [menu_art.mjs](../../rydeme-partner/tools/menu_art.mjs) with the compatible prototype `dist` and a staging directory for menu art. [notification_art.mjs](../../rydeme-partner/tools/notification_art.mjs) writes the HUD sheet `scripts/rydeme/media/icons/rdyeme_timer.png` directly. Review the generated art and update the corresponding source rectangles, UV lookups and preview fixtures together. Preserve unrelated tiles and credits.

For label masks, follow these steps from `rydeme-partner`.

1. For a new static label, add its exact string, group, face, size, alignment and scale in [label_runs.mjs](../../rydeme-partner/tools/label_runs.mjs). Check the actual draw origin and rounding. The tool captures the existing glyph quads. Preserve the native font metrics.
2. From `rydeme-partner` on Windows, run `pwsh -NoProfile -File ./tools/label_art.ps1`. [The generator](../../rydeme-partner/tools/label_art.ps1) calls the capture tool, packs the masks, writes `scripts/rydeme/media/rdyeme_labels.png` and regenerates `LABEL_W`, `LABEL_H` and `LABELS` in `ui/phone.luau`. Review the PNG, coordinates, offsets and lookup entries together. Never hand-edit the generated region or deploy only one half of the pair.
3. Opt in only at reviewed static draw sites via the group argument to `M.line`. Preserve measured advance and live tint and alpha. An unavailable sheet, failed load, unknown string, different fit, face, size or alignment must still reach the original text path. Retain CJK and missing-art fallbacks.
4. Check white RGB including transparent pixels, alpha coverage, clear gutters, tile bounds, overlap and sampling at fractional scales. Repeat generation to confirm reproducibility. Commit the capture definitions, generated pair, call sites and reviewed tests together.

The [Phase 4 baseline](0.5.5-dev10-phase4-handoff.md#checkpoint-ledger) already uses the full **2 MiB** additional RGBA8 allocation at 1024 × 512 × 4 bytes. Count decoded texture bytes across sheets. Reuse or repack within that allowance. If a new mask cannot fit or match visually, keep the equivalent glyph rendering and verify its cost. Do not silently add a sheet, remove fallback assets, lower visual quality or loosen a limit.

## Verification

Run the [development checks](local-codex-handoff.md#development-builds) and the [Phase 4 visual checks](0.5.5-dev10-phase4-handoff.md#verification-for-each-trial) using the current branch and locked dependencies.

- **Visual comparison.** Run [preview_phone.ps1](../../rydeme-partner/tools/preview_phone.ps1) from `rydeme-partner` with PowerShell 7. Capture phone and `-Hud` separately, then repeat both with `-NoLabels`. Save each output before the next run overwrites it. Compare approved HTML, native sprite replay and glyph fallback side by side. Check long and empty content, locked and focused states, clipping, readability, transitions, aspect ratios and HUD scales. Exercise missing and throwing loads in isolated tests.
- **Interaction.** Test keyboard and controller navigation, focus restoration, scrolling, activation, cancellation and Back. Check resulting state and side effects, including single input handling, deadlines, changing values and reopening. Confirm localized strings and CJK fallback with representative fixtures.
- **Performance.** Run [paired sprite comparisons](../../rydeme-partner/tests/compare_sprites.mjs) and [inventory checks](../../rydeme-partner/tests/inventory.mjs). Compare per-screen totals, means, peaks, texture usage and persistent HUD work against the saved baseline. Keep phone captures **below 480** and HUD captures **below 154** submissions and retain all tighter checks. Review any intentional stream or artwork hash change against the approved visuals and unchanged states before updating expectations. Never refresh hashes just to make tests pass. Sprite counts alone cannot establish frame-time gains.
- **Delivery.** Resolve unexplained differences, broken fallbacks, missing controls and budget overruns before integration. Obtain independent review, push to the authorized development branch and verify CI on the exact commit. Follow [direct deployment safeguards](local-codex-handoff.md#direct-development-deployment) for authorized runtime work. Verify the backup and rollback path, preserve installed overrides and player data, and deploy the matched assets and modules together with the game idle. Verify installed hashes. Documentation-only and offline-only tasks skip deployment.
- **Native evidence.** When gameplay testing is authorized, compare in-game rendering, lighting, focus, input and matched cold and warm timings. Report the preview revision, changed states, automated checks, performance deltas, deployment and remaining native checks separately. Link the exact build and its evidence. Use the Master Specification and [owner checklist](../../rydeme-partner/README.md#owner-checklist) for pending checks. Carry unverified items and prior waivers forward without claiming a native pass.
