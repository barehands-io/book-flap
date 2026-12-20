# Naming and identity

Use stable lowercase kebab-case IDs. An asset ID describes the reusable subject, pose and role; scene placement and language live in scene metadata.

| Kind | Example |
|---|---|
| Character | `character-duck-cheerful` |
| Character pose | `character-chick-standing`, `character-chick-nestled` |
| Flap face | `flap-woven-basket-front`, `flap-woven-basket-back` |
| Fixed prop | `prop-chicken-coop-shell` |
| Peeking clue | `clue-goat-ear-horn` |
| Environment | `environment-rolling-hills` |
| Counting template | `counting-ant` |
| Scene | `scene-tall-grass-afternoon` |
| Image panels | `scene-chicken-coop-night-panels-rooster` |
| Shared sound | `sound-duck-quack` |
| Recording | `narration-grass-question-en` |

Filename = ID + extension. A visual master may add `-master`. Change a version in the manifest/catalog when revising an asset; avoid final/final2/new filenames. Use a new ID for a meaningfully different pose or role. Do not put left/right screen positions, page numbers, CSS classes, Swift names, Android resource syntax, or local absolute paths into shared IDs.

Canonical asset IDs stay the same across platforms. Platform export tools may map hyphens to underscores or other resource-name requirements and must record that mapping in their export manifest.

The web's historical story page key `pen` maps to the properly named `scene-chicken-coop-night`. This compatibility key does not rename the approved coop back to a pen. The rooster image is a content variant, not an image intrinsically tied to a language; the Igbo scene currently selects it.
