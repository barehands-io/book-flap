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
  assets/source/audio/ig/        # Reserved for reviewed Igbo narration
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

The web adapters are `src/bookAssets.ts`, `src/bookContent.ts`, and `src/paintedScenes.ts`. Story module import paths remain unchanged.

## Native handoff

The portable bundle has relative paths, normalized scene coordinates, source-pixel crops, and plain JSON. It contains current raster assets and audio; missing vectors have `available: false` and no file path. Swift and Kotlin code can decode these same definitions. Platform-specific vector export and rendering code is a later step; no native exports are claimed yet.

Referenced narration and sound-effect source files remain in `assets/audio/`, with canonical IDs and portable bundle filenames in the catalog. Approved painted files live in this library. Superseded artwork, old layouts and their unused source modules have been removed from the project; the current book and approved review proofs are retained.
