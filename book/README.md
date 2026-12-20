# Reusable book library

Start at [manifest.json](manifest.json). This folder owns the shared content and art inventory for the web book and future Swift/Kotlin apps.

## Layout

```text
book/
  manifest.json                  # Book identity, page order, locale entries, units
  assets/catalog.json            # Stable IDs, actual source files, bundle names, readiness
  assets/runtime/raster/         # Approved image panels used by the current book
  assets/source/raster/          # Full-resolution painted visual masters
  assets/source/vector/
    characters/                  # Characters and reusable body-part groups
    flaps/                       # Paired front/back cut-outs
    props/                       # Tree, coop, nest, basket cloth, puddle, shadows
    clues/                       # Ears, horn, foot, tail, feather
    environment/                 # Sky, hills, path, grass, leaves, moon, sun, trees
    counting/                    # One ant, flower, butterfly, fruit, bird, firefly, cloud, star
  assets/source/audio/en/        # English narration
  assets/source/audio/ig/        # Reserved for reviewed Igbo narration
  assets/source/audio/sfx/       # Animal sounds
  scenes/                        # Neutral geometry, asset references, hinges, layer plans
  locales/                       # English/Igbo words and declarative audio sequences
  schemas/                       # JSON Schema contracts for other tools
  docs/                          # Naming, inventory, vector authoring and native handoff
  exports/                       # Native export instructions; generated files stay in output/
```

## Current status

The approved visual design is painted raster art. There are **49 named vector redraw targets and zero approved production vectors**. A JPEG inside an SVG wrapper does not qualify as a vector.

[Vector inventory](docs/vector-inventory.md) lists the individual pieces. [Vector contract](docs/vector-contract.md) defines how they must be drawn and reviewed. Planned layer positions are explicitly `null` until measured against the finished vector artwork; they are not production layout coordinates.

## Commands

- `npm run assets:check` checks file references, IDs, geometry, locale/audio coverage, counts, and production vector restrictions.
- `npm run assets:bundle` writes a self-contained, framework-free content bundle to `output/book-bundle/`.
- `npm run build` runs the asset checks before the existing web build.

The web adapters in `apps/web/src/` (`bookAssets.ts`, `bookContent.ts`, `paintedScenes.ts`) consume the generated bundle, not the authoring catalog.

## Native handoff

Start with the [SwiftUI bush-page implementation plan](docs/swiftui-bush-page-plan.md). It fixes the approved appearance, resource loading, geometry, flap state, audio behavior and review gates for the first native page.

The portable bundle has relative paths, normalized scene coordinates, source-pixel crops, and plain JSON. It contains current raster assets and audio; missing vectors have `available: false` and no file path. Swift and Kotlin code can decode these same definitions. Platform-specific vector export and rendering code is a later step; no native exports are claimed yet.

The source catalog uses `pathBase: "book-root"`: `sourcePath` and `authoringPath` are relative to this folder, not to the repository or the catalog file. `bundlePath` is the destination relative to the exported bundle. In the generated catalog, use `path` only when `available` is true.
