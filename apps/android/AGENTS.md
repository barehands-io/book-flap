# Android reader handoff

Read [the SwiftUI bush-page plan](../../book/docs/swiftui-bush-page-plan.md) and
the shared book contracts before changing the reader. The shared `book/` content
is authoritative; generated resources belong under `output/`.

- Keep the Android reader native in Kotlin and Jetpack Compose.
- Load story text, scene geometry, images and audio from the staged portable bundle.
- Preserve the approved painted bush panels; unavailable vector plans are not art.
- Limit the current Android milestone to the bush page, English/Igbo, reveal,
  narration, reset and accessible controls. Keep other-page navigation disabled.
- Run `sh apps/android/prepare-content.sh` after shared book changes.
- Record build/test commands and device review results in this folder's README.
