# Vector authoring contract

## Visual target

The painted masters in `assets/source/raster/` are the approved appearance. Redraw the important objects as separate, editable vector paths. Preserve their silhouettes, proportions, expressions, colors and meaningful details.

Painterly grain is not automatically equivalent to vector geometry. If matching a painted surface requires a raster texture, register that texture separately and label the result as hybrid. Do not mark a hybrid or bitmap-wrapped SVG as a fully vectored asset.

## Source files

- Save a real SVG under the category and exact filename reserved by `authoringPath` in the catalog.
- Give each asset its own tight local `viewBox`. Origin is top-left; x goes right and y goes down. Scene placement does not belong in the source drawing.
- Draw with paths, groups, fills and supported gradients. Use named editable groups matching `groupIds`. Avoid embedded images, remote files, scripts, browser/CSS behavior, filter-based raster effects and live text. Story words stay in locale files.
- Keep all art inside the declared bounds. Add meaningful source titles/descriptions; app accessibility labels are supplied separately.
- Characters should expose head/body/eyes/mouth/ears or wings/feet/tail where relevant. Include part names only when the part exists in that character; review the planned group list during authoring.
- Keep a pose reusable. Chicks are individual assets with scene instances; do not bake a whole family or arbitrary screen position into the only character source.

## Flaps

Each front/back pair shares one local `viewBox` and one identical `<path id="cut-outline" d="…">`. Neither face pre-bakes the scene's hinge rotation or back mirroring. The renderer applies the hinge and back transform. Both source faces must expose the same silhouette in their local coordinates. The validator compares the `cut-outline` path data of approved pairs.

The current `prototypeClipPolygon` is the web proof's approximate motion mask. The final cut-out must come from the reviewed vector outline. It is not a tracing specification.

## Workflow and readiness

1. `planned`: ID and destination reserved, `sourcePath: null`.
2. `draft-vector`: editable SVG exists; record its source path and review groups/bounds.
3. Compare the isolated asset and closed/open composition with the approved master at small and large sizes. Check face expression, no clipped feet/tails, clue visibility, and exact flap fit.
4. Review portable geometry and platform export support. Some SVG constructs require platform-specific conversion; using SVG alone does not certify native compatibility.
5. Mark `approved-vector` only after the source and reviews pass; update the manifest's approved count. The validator rejects bitmap wrappers, live text, scripts and filters in production vectors.
6. Enter measured normalized layer placements and individually positioned counting instances before a vector-based scene is activated. Keep the current approved raster renderer until the replacement scene is reviewed.

Machine checks are useful but do not establish visual fidelity. A native export needs its own rendering comparison. Do not claim perfect vectors or complete native exports from a file extension or an automated trace alone.
