# BookFlap for Android

The native Kotlin/Jetpack Compose reader displays all five scenes in manifest
order from the offline portable bundle. The [immersive iOS design](../ios/README.md#immersive-layout)
is the presentation reference. Turn a narrow phone sideways. The story, flap
and hit targets share a centered rectangle above the floating controls.
The backdrop uses softened panel art and the meadow texture.

Back and Next (also the left/right arrow keys) stop playback and start the
new page closed. On the last page Next opens the coop, then becomes restart.
Tap a flap back to close it. Tap a revealed animal for its sound alone.
The hen in English and rooster in Igbo have different art and sounds, and
each chick can be tapped separately.

Book options contains the language, Automatic narration, Read text (Ctrl+T)
and, when open, Again. Switching language closes the current page. Language
and automatic narration are remembered; a fresh launch is silent. Turning
automatic narration off stops playback without disabling the speaker or
animal sounds. Read text stops audio, settles transitions and shows the current
side, including any revealed ending, in a scrollable sheet at system text scale.
Missing Igbo recordings use an installed matching voice when available.
Otherwise a notice appears and playback continues to any shared effects.

From the repository root, stage the current shared content before building and
after changes to `book/`:

```sh
sh apps/android/prepare-content.sh
```

Then build and run the focused tests from this directory:

```sh
./gradlew testDebugUnitTest
./gradlew connectedDebugAndroidTest
./gradlew assembleDebug
./gradlew lintDebug
```

The debug APK is written to `app/build/outputs/apk/debug/app-debug.apk`.
The Literata font is bundled locally. Run the connected tests with an Android
emulator or test device attached.

On the Pixel 8 Pro API 35 emulator, five connected tests passed, including
all five reveals, localized coop assets and sounds, reading sheet disclosure,
restart and restoring the narration setting. Four unit tests passed for flap
motion and timing. Visual checks covered the portrait prompt, landscape bush,
floating controls, English hen and Igbo rooster endings, and the missing Igbo
voice notice. Verify tablet layout, TalkBack order, sound quality and real
audio interruptions on hardware before release.
