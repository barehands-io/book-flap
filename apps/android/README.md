# BookFlap for Android

The Android reader is a native Kotlin/Jetpack Compose implementation of the
bush-page milestone. It reads the same portable book bundle as the web and iOS
apps; it does not need a server or network connection at runtime.
Tap the revealed pig to replay the oink without closing the flap or repeating narration.

From the repository root, stage the current shared content before building and
after changes to `book/`:

```sh
sh apps/android/prepare-content.sh
```

Then build and run the focused tests from this directory:

```sh
./gradlew testDebugUnitTest
./gradlew assembleDebug
```

The debug APK is written to `app/build/outputs/apk/debug/app-debug.apk`.
On the Pixel 8 Pro (API 35) emulator, the bush scene loaded, tapping the flap
revealed the pig, and switching to Igbo updated the text and closed the flap.
`./gradlew connectedDebugAndroidTest` passed the offline content loader test.

The first milestone supports the bush page in English and Igbo. The first
manifest page indicator is selected; page navigation remains disabled until
the other Android scenes are implemented. The portrait layout asks the reader
to turn the device sideways, matching the current iOS reader.

The shared Literata font is bundled locally. English narration and the pig
sound are played from the bundle. Igbo recordings are not yet bundled; Android
tries an installed Igbo speech voice when fallback text is available, then
continues to the shared animal sound if no matching voice exists.
