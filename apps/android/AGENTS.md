# Android reader handoff

Read the [immersive layout guide](../ios/README.md#immersive-layout) and
[shared scene contracts](../../book/docs/coordinates.md) before changing the reader.
The [original bush plan](../../book/docs/swiftui-bush-page-plan.md) is historical. The shared `book/` content
is authoritative; generated resources belong under `output/`.

- Keep the Android reader native in Kotlin and Jetpack Compose.
- Load story text, scene geometry, images and audio from the staged portable bundle.
- Preserve the approved painted panels and language variants; unavailable vector plans are not art.
- Support all five manifest pages, English/Igbo, localized endings, accessible floating controls,
  narration preferences and independent sound targets. Chicks take priority over adult birds.
- Keep the complete story and its normalized targets above the controls, not behind them.
- Run `sh apps/android/prepare-content.sh` after shared book changes.
- Record build/test commands and device review results in this folder's README.
