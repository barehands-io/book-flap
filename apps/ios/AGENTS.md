# SwiftUI reader handoff

Before changing this native app, read [the SwiftUI bush-page plan](../../book/docs/swiftui-bush-page-plan.md) and the shared contracts it links. That plan owns the first milestone's scope, visual reference, implementation order and acceptance criteria.

- Implement the next unfinished gate; preserve the approved bush design and behavior.
- Read content from the generated portable book bundle. Keep canonical story text, scene geometry and asset IDs in `book/`; do not duplicate them in Swift.
- Current artwork is approved raster. Planned vectors and `null` layer placements are not renderable assets.
- Keep implementation under this folder and generated resource staging/review evidence under `output/ios/`.
- Update the plan when an implementation decision changes. Report the completed gate, validation results, screenshots and remaining limitations at handoff.

This folder currently contains handoff instructions only. App/project files are planned in the linked document.
