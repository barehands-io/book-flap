# BookFlap for iPhone and iPad

Tap a revealed animal to interrupt narration and play only its sound.
The coop chicks cheep separately from the hen or rooster. Tap the flap back to close it.

The native reader now covers all five scenes in manifest order. Back and
Next (or the arrow keys) stop narration and start each new page closed.
Both arrows have 84-point targets, or 60 points in compact landscape.
On the last page Next opens the coop; the restart arrow then returns to
the beginning. Switching language keeps the current page and closes it.
The final scene uses the shared hen or rooster artwork for that language.

## Immersive layout

The reader follows the [approved closed/open layout concept](../../output/design/immersive-reader-concept.png).
Artwork reaches the screen edges, with no cream header, card border or shadow.
A small top-right Book options menu contains English/Igbo, Automatic narration,
Read text and Again. Turn off Automatic narration to read the story aloud
yourself. This stops playback immediately and is remembered between launches.
Flaps still reveal the story, and tapping an animal still plays its sound.
When the menu sits over tablet artwork, it moves down the right edge on the
tree, basket and night pages to keep the sun, clouds and stars visible.
The five progress dots and the speaker/stop button float between the large
navigation arrows. The speaker plays narration on demand, even with Automatic
narration off. VoiceOver calls it Read to me or Stop reading.
The separate title and numeric counter are removed.

`SceneLayout` reserves a lower control area (84 points on compact phones,
120 on tablets, plus the bottom safe inset). All story artwork, questions,
answers, endings, hinges and flap targets use the same content rectangle
above it. The story fills that area when its aspect ratio is between 1.55
and 1.95 (2.1 on compact phones); extreme wide or tall windows center it
within those bounds. This keeps complete flaps and counting details visible.

The decorative background fills the entire window, using a softened version
of the current painted panel outside the story and the shared
`environment-reader-meadow-extension` texture behind the controls. The
texture contains no animals, flowers or other counting objects; sunset and
night pages tint it to match their lighting.
Canonical illustrations, crops and shared scene coordinates are unchanged.
The system status bar and persistent overlays are requested hidden while
reading. Controls remain inside the safe area. Read text stops playback and
settles any transition before opening the existing accessible reading sheet.

The original milestone screenshots below document the previous layout.
Current review evidence belongs under `output/ios/review/`; the updated UI
suite checks text/control separation in all five reveals and the Igbo ending.
See the current iPad [closed bush](../../output/ios/review/immersive-iPad-bush-closed.png),
[open bush](../../output/ios/review/immersive-iPad-bush-open.png), and
[night ending](../../output/ios/review/immersive-iPad-coop-open.png).

The app targets iOS/iPadOS 17+. From the repository root, prepare resources
before the first build and whenever the shared book changes:

```sh
npm run assets:check
sh apps/ios/prepare-content.sh
```

The script runs `npm run assets:bundle` and mirrors the export into
`output/ios/BookContent/`. Edit `book/`, not either generated directory.
Open `apps/ios/BookFlap.xcodeproj` and run the BookFlap scheme. No server
or network connection is needed at runtime. Only regenerate the project
after source membership or project settings change: update `project.yml`,
then run `xcodegen generate --spec apps/ios/project.yml` (XcodeGen 2.44.1).

## Clean verification

Tested with Xcode 26.2 on iPhone 17 and iPad Pro 11-inch (M5) simulators, OS 26.2:

```sh
xcodebuild clean test -project apps/ios/BookFlap.xcodeproj -scheme BookFlap \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.2' \
  -destination 'platform=iOS Simulator,name=iPad Pro 11-inch (M5),OS=26.2' \
  -derivedDataPath output/ios/DerivedData -parallel-testing-enabled NO
diff -qr output/book-bundle output/ios/DerivedData/Build/Products/Debug-iphonesimulator/BookFlap.app/BookContent
```

Fifteen unit tests and four UI tests passed on each device: all five scenes,
Back, Next, restart, localized endings, English audio decoding, Igbo fallback
and shared effect, missing artwork, invalid crop/hotspot rejection,
coordinate mapping, static scene rendering with bundled Literata, interrupted
transitions, fold timing, reveal/reset, playback, cancellation, saved language,
interruption notifications, sheet disclosure, accessibility audits and backgrounding.
All 38 packaged files matched the export. XCTest results are under
`output/ios/DerivedData/Logs/Test/`.

The immersive layout's full 38-run simulator result is also saved at
`output/ios/review/ImmersiveLayout-release-check.xcresult`. The subsequent
menu-placement/whole-book check is at
`output/ios/review/ImmersiveLayout-menu-review.xcresult`.

The sections below document the original bush milestone. Screenshots are
local review artifacts, not tracked files. `testWholeBook` also attaches
the four additional reveals and the Igbo ending to the Xcode test report.

## Internal TestFlight

Use the KATALYST TECHNOLOGIES team in Xcode and an App Store Connect
record for `io.barehands.BookFlap`. Prepare content first. From the root:

```sh
xcodebuild archive -project apps/ios/BookFlap.xcodeproj -scheme BookFlap \
  -configuration Release -destination 'generic/platform=iOS' \
  -archivePath output/ios/DerivedData/BookFlap.xcarchive -allowProvisioningUpdates
```

The next command uploads to Apple for internal testing only. Xcode manages
the upload build number. It does not submit the app for public release.

```sh
xcodebuild -exportArchive -archivePath output/ios/DerivedData/BookFlap.xcarchive \
  -exportOptionsPlist apps/ios/TestFlight.plist \
  -exportPath output/ios/DerivedData/TestFlight -allowProvisioningUpdates
```

After processing, verify the uploaded build number in App Store Connect and
assign it to the existing **BookFlap Internal** group. Confirm its status is
**Testing**, with that group listed, before reporting it available to testers.
An upload success or **Ready to Test** status alone does not distribute the
build to the group. Testers then update to the new build in TestFlight.

## Gate 2: static previews

Turn a narrow phone sideways. The app bundles [Literata](https://github.com/google/fonts/tree/main/ofl/literata)
and its [license](BookFlap/Resources/Fonts/OFL.txt).

`testStaticScenes` saves eight native renders as XCTest attachments.
The [review folder](../../output/ios/review/) contains `en` and `ig` closed/open
renders at 630 x 300 and 975 x 500, plus the iPhone portrait prompt.
Compared with the web at those scene sizes: both flowers, three butterflies,
ear tips and open pig are visible as intended; both answers fit the flap.
These are scene comparisons, not full-device landscape screenshots.

## Gate 3: interaction

Tap the [bush](../../output/ios/review/gate3-closed.png) to reveal the pig.
Tap the [answer](../../output/ios/review/gate3-open.png) or Again to reset.
These iPhone 17 Pro landscape screenshots come from `BushTests`.
Changing language closes the flap. Reduce Motion skips the fold and fades.
The reader uses a continuous clock; tests supply elapsed times to verify
the animation separately from the simulator's frame rate.

## Gate 4: narration and language

[Read to me](../../output/ios/review/gate4-closed.png) plays the current side.
Opening starts the [reveal and oink](../../output/ios/review/gate4-open.png).
Stop, closing, switching languages and leaving the reader cancel playback.
Only the language is saved. Launch is silent and closed.

The simulator had no matching [Igbo voice](../../output/ios/review/gate4-ig-open.png).
The reader shows the web notice and continues to the shared effect without
English speech. Igbo wording still needs native-speaker review.

## Gate 5: native review

Read text (Command-T) stops playback and opens the scrollable Literata
sheet at the system text size. Done or Escape returns to the same side.
The closed sheet omits the answer. The app does not resume audio on return.

Simulator evidence in [review](../../output/ios/review/), with landscape
scene sizes measured in screenshot pixels, excluding reader controls:

| Device | English closed / open | Igbo closed / open | Other |
| --- | --- | --- | --- |
| iPhone 17 Pro, 1726 x 822 | [Closed](../../output/ios/review/iPhone-closed.png) / [Open](../../output/ios/review/iPhone-open.png) | [Closed](../../output/ios/review/iPhone-ig-closed.png) / [Open](../../output/ios/review/iPhone-ig-open.png) | [Large text](../../output/ios/review/iPhone-large-text.png), [Portrait](../../output/ios/review/iPhone-portrait.png) |
| iPad Pro 11-inch, 2348 x 1204 | [Closed](../../output/ios/review/iPad-closed.png) / [Open](../../output/ios/review/iPad-open.png) | [Closed](../../output/ios/review/iPad-ig-closed.png) / [Open](../../output/ios/review/iPad-ig-open.png) | [Large text](../../output/ios/review/iPad-large-text.png), [Portrait](../../output/ios/review/iPad-portrait.png) |

XCUITest checked the closed page's hit regions and element descriptions,
expanded/collapsed values, hidden answers, scrolling at Accessibility XL,
rotation and return from Home. Reduce Motion and interruption handling were
tested in the model, not with a physical phone call or the device setting.
Before sign-off, verify VoiceOver order and announcement timing, keyboard
navigation, Reduce Motion, sound quality and a real interruption on hardware.
Read text, Done and native accessibility status strings still need reviewed
Igbo translations. This milestone uses approved raster panels only.
