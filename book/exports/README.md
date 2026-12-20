# Export targets

`npm run assets:bundle` produces the current shared content bundle in `output/book-bundle/`. Its catalog uses paths relative to that bundle, and includes only available approved runtime media. It can be copied into a web/native project's resource build.

The following native deliverables are planned, not generated:

| Target | Planned output |
|---|---|
| Web | Reviewed SVG layers and existing raster/audio fallbacks, selected by the same IDs. |
| Apple / Swift | A platform resource mapping and reviewed vector resources or native drawing paths, selected after checking SVG feature support. |
| Android / Kotlin | A platform resource mapping and reviewed vector drawables or native drawing paths, selected after checking the same source features. |

Do not copy an SVG directly into a platform build and assume every gradient, clipping operation or effect is supported. Keep canonical SVG masters separate from generated platform assets. A future export command must write its target, canonical-ID mapping, source/content versions and visual-review status. Generated exports belong under `output/`, not in source master folders.
