# Coordinates and scene geometry

All shared layout numbers use a top-left coordinate space: x increases rightward, y downward.

- Layout rectangles: `[x, y, width, height]` in normalized 0–1 units. Example `[0.52, 0.10, 0.44, 0.81]` means 52% from the left, 10% from the top, 44% wide and 81% tall.
- Hinge points and prototype polygon vertices: `[x, y]`, normalized to the scene.
- On the open panel, `layout.animalHotspot` replays only `audio.primaryEffectId` (or `audio.languagePrimaryEffectIds[lang]`). Optional `layout.chickHotspots` take priority over the adult and play `audio.secondaryEffectId`. These normalized rectangles never toggle the flap.
- Painted panel crops: `[x, y, width, height]` in source-image pixels, inside `sourceCanvas`.
- Future vector layer placements: normalized rectangles, initially `null` until the redraw is measured. Source SVG geometry uses each asset's local `viewBox`.
- `zIndex` sets stacking. Visibility is `always`, `closed`, or `open`. A parent reference attaches cloth or another decoration to the moving flap.
- Motion is declarative: `fold-down` or `swing-left`, a hinge edge/point, and a duration in milliseconds. Web CSS, Swift transforms and Kotlin animation APIs belong in their platform adapters.

The current web adapter converts normalized coordinates to percentages and constructs CSS polygon/transform strings. None of those web strings are stored in shared JSON. Preserve the same aspect/viewport mapping in a native renderer before comparing layout. A hit rectangle is an interaction target, not the exact visible cut-out contour.

Audio steps are `{recordingId}`, `{recordingId, fallbackText}`, `{say}`, or `{effect: "primary" | "secondary"}`. A scene's audio mapping resolves effects; its locale supplies narration. Missing Igbo recordings remain explicitly planned and use device speech only when a matching voice is available.
