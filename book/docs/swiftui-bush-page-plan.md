# SwiftUI bush page: implementation plan

Status: The original bush milestone below is historical. The native reader now includes all five pages with Back, Next and restart. Manual device checks remain. [Native setup, screenshots and verification](../../apps/ios/README.md).

The user approved the [immersive layout concept](../../output/design/immersive-reader-concept.png).
The [reader guide's Immersive layout section](../../apps/ios/README.md#immersive-layout)
now owns presentation: full-screen painted background, a separate story
rectangle above floating controls, and a top-right options menu. It supersedes
the fixed scene aspect ratio, cream header/footer and rounded card specified
below. Shared assets, story coordinates, text and playback rules still apply.

Build the approved bush page as a native SwiftUI reader, with the same artwork, words, hiding clue and reveal as the web book. This is the reference implementation for later SwiftUI pages. Keep content portable so Kotlin can consume the same book bundle later.

## 1. Scope and source of truth

The first milestone covers only `scene-bush-morning` / story page `bush`, in English and Igbo, with native text, flap interaction, narration, accessibility and offline resources. Use SwiftUI; a WebView is outside this milestone. The other four pages, vector redraws and Android implementation are separate milestones.

Read these before implementing:

| Reference | Owns |
|---|---|
| [Book manifest](../manifest.json) | Book identity, scene order, locale files, schema and content versions |
| [Bush scene](../scenes/scene-bush-morning.json) | Crops, hotspots, answer bounds, hinge, motion and asset IDs |
| [English](../locales/en.json) / [Igbo](../locales/ig.json) | Story words, UI labels, narration sequences and `showDialogue` |
| [Asset catalog](../assets/catalog.json) | Canonical IDs, source locations and asset readiness |
| [Coordinates](coordinates.md) | Units and rectangle order |
| [Vector contract](vector-contract.md) | Requirements for a future vector replacement |
| [Web page](../../apps/web/src/BookPage.tsx) / [page styles](../../apps/web/src/BookPage.css) | Current visual and motion reference |
| [Web reader](../../apps/web/src/App.tsx) | Current audio and language behavior |

Shared JSON owns content and scene geometry. This plan fixes the native implementation decisions that JSON does not express yet. When a shared field changes, update this plan's reference values and review the native screenshots. Report conflicting inputs before inventing a replacement.

The app reads the **generated** `output/book-bundle/`, starting at its `manifest.json`. The authoring catalog is for production tools; the native reader uses the exported catalog's `available` and `path` fields.

## 2. Visual brief to preserve

The approved text-free panel sheet is [scene-bush-morning-panels.jpg](../assets/runtime/raster/scene-bush-morning-panels.jpg). The [original design study](../../output/design/bush-page-study.png) is a visual reference, not the runtime image: it contains presentation labels and baked text.

Preserve these details in both states:

- A soft pink and peach morning sky, rolling green hills, winding path and lush rounded foliage.
- Two prominent coral flowers and three butterflies on the left: one blue, one yellow, one orange.
- A substantial leafy hiding place integrated into the right-hand thicket. Closed, only the two small pink ear tips suggest the pig; its face and body stay hidden.
- Open, the friendly pink pig, curled tail, lifted hoof and muddy puddle are clear. The lowered peach flap back carries the response below the pig.
- The question stays in the upper-left sky in both states. Keep the scene calm and the reveal large enough to read on a phone.

Use the existing approved raster artwork for this milestone. There are currently zero approved production vectors. Planned pig, ears and flap IDs do not provide renderable files; their layer placements are `null`. Do not fill them with guessed geometry, old clipart or bitmap-wrapped SVGs. A later reviewed vector renderer can use the same content and reader state.

## 3. Native project and responsibilities

Create the app under `apps/ios/`, with project `BookFlap.xcodeproj`, app target/scheme `BookFlap`, and test target `BookFlapTests`. Initial deployment baseline: iOS/iPadOS 17+. Record any necessary baseline change in the implementation handoff. Use Apple frameworks without third-party rendering or architecture dependencies.

Use this small structure; keep the stable names when another agent takes over:

```text
apps/ios/
  AGENTS.md                          # Required plan and handoff instructions
  README.md                          # Setup, resource preparation, build/test commands
  BookFlap.xcodeproj/
  BookFlap/
    BookFlapApp.swift
    Content/BookContent.swift         # Codable manifest/catalog/scene/locale models
    Content/BookContentLoader.swift   # Bundle loading, ID/path resolution, validation
    Reader/BookReaderModel.swift      # Disclosure, locale, playback and cancellation
    Reader/BookReaderView.swift       # Header, stage, footer and orientation prompt
    Reader/PaintedSceneView.swift    # Cropped pictures, native text, flap button
    Reader/FlapMotionView.swift       # Masked copy and bottom-hinge transform
    Reader/BookTheme.swift            # Visual constants listed below
    Audio/BookAudioPlayer.swift       # One cancellable recording/speech queue
    Resources/Fonts/                  # Bundled Literata and its license
    Resources/Strings.xcstrings       # Native-only control/status/accessibility labels
  BookFlapTests/
```

`BookReaderModel` owns state on the main actor. Views render state and send actions; they do not independently start playback or own competing open/closed flags. `BookAudioPlayer` retains its player/synthesizer for the queue's lifetime. Inject playback and timing dependencies where cancellation needs testing. Avoid building a general plugin system for one page.

Use `PaintedSceneView(scene:locale:state:actions:)` for the scene, rather than hard-coding a different view tree for every animal. Bush-only constants below live together in `BookTheme`, pending any future shared presentation contract.

### Resource preparation

1. From the repository root, run `npm run assets:bundle`.
2. Add a repeatable preparation command that stages that output under `output/ios/BookContent/`. Xcode must include the entire directory in the app's resources as `BookContent/`, preserving nested paths. Document and verify this step with a clean build; do not rely on a developer's absolute path or flatten the files into an asset catalog.
3. Run resource preparation before every build with changed book content. A clean checkout must have a documented preparation/build path. Generated staging stays under `output/`; it is never hand-edited.
4. Resolve `BookContent/manifest.json`, then its relative catalog, scene and locale paths. Resolve media IDs through that catalog. Only load media with `available: true` and a non-null `path`.

Decode schema version 1 with `Codable`, allowing unknown future fields. Validate required IDs, crop bounds and normalized geometry. Treat missing required artwork or malformed content as a visible recoverable load error; missing optional narration follows the fallback policy below. Planned vectors may remain unavailable without failing the painted reader. JSON, images, text and recorded English audio must work without a server or network connection.

## 4. Geometry and composition contract

Read these values from the scene at runtime; the table is a review checkpoint, not a second data source.

| Field | Bush value |
|---|---|
| Scene / story ID | `scene-bush-morning` / `bush` |
| Runtime image asset ID | `scene-bush-morning-panels` |
| Source image canvas | `1108 × 1420` pixels |
| Closed crop, source pixels | `[16, 50, 1076, 532]` |
| Open crop, source pixels | `[16, 655, 1076, 702]` |
| Closed hit rectangle | `[0.47, 0.13, 0.49, 0.79]` |
| Open hit rectangle | `[0.43, 0.64, 0.53, 0.35]` |
| Answer rectangle | `[0.44, 0.65, 0.51, 0.32]` |
| Hinge point / edge | `[0.70, 0.88]` / bottom |
| Motion / duration | `fold-down` / `800 ms` |
| Primary effect | `sound-pig-oink` |

All normalized coordinates refer to the **painted scene viewport**, with top-left origin. For a viewport `W × H`, map a rectangle to `CGRect(x: x*W, y: y*H, width: w*W, height: h*H)`. SwiftUI positions a view by its center, so convert rectangle origin to center when using `.position`. Apply the same mapping to pictures, text, mask, hinge and hit regions. Header, footer and safe areas sit outside that coordinate space.

Decode and crop in source pixels, using an upright image and checking its decoded pixel dimensions. Cache the two cropped images; do not decode/crop in every animation frame. **Stretch each crop into the same viewport**: the web uses `preserveAspectRatio="none"`, and the two crop aspect ratios differ. Applying `scaledToFit` or `scaledToFill` to an individual panel changes the approved composition. The whole scene viewport can fit inside the reader's available space.

The viewport has aspect ratio `1.95`; use `2.1` in compact landscape when the reader's safe-area height is at most `500 pt`. Center the largest viewport that fits the space remaining after native controls and padding. Keep the full viewport visible. Preserve readable controls and at least `44 × 44 pt` touch areas, including on compact phones.

In a narrow portrait window (`width <= 650 pt` and height greater than width), show a native turn-sideways prompt instead of a tiny playable page. Hide the underlying interaction from hit testing and accessibility, and stop playback while that prompt is shown. In larger iPad portrait windows, fit the landscape scene within the available space. Do not force device rotation through private APIs.

### Typography and theme

Bundle Literata and its license for offline parity; the web currently loads it remotely. A temporary system serif must be called out in the handoff and cannot pass final typography review. Keep story words as native `Text`, never baked into a new image.

Sizes below are fractions of scene width `W`, matching the existing web proportions at the default text size:

| Item | Position / styling |
|---|---|
| App background / ink / accent | `#faf5e9` / `#4e4b32` / `#52653e` |
| Story text color | `#583213` |
| Question | left `0.055W`, top `0.075H`, width `0.43W`; centered; Literata medium |
| English question / second line | `0.0355W`; second line `0.86` of first, gap `0.18em` |
| Igbo question | `0.031W`, same second-line relationship |
| Answer layout | Scene `answerBounds`; centered vertical stack; horizontal padding `0.015W`, vertical padding `0.005W`, gap `0.0045W` |
| English answer lead / name / sound | `0.0225W` / `0.042W` bold / `0.030W` |
| Igbo answer lead / name / sound | `0.0185W` / `0.035W` bold / `0.027W` |
| Line-height targets | Question `1.25`, detail `1.3`; answer lead `1.25`, name `1.2`, sound `1.3` |
| Scene corner radius | `18 pt` ordinary / `12 pt` compact; subtle warm shadow |

Keep question and answer text clear of the pig and flap edges. Support wrapping and Igbo diacritics. Provide a native scrollable reading sheet using the same locale strings, so larger readable text does not require covering the artwork. Open it through a labeled, accessible Read text button in the footer, available at every text size; do not present it automatically. Opening the sheet stops narration without changing disclosure; dismissing it retains the scene state. Its closed state must not expose the answer. Treat the sheet as an accessibility presentation of the same state, not a second copy of story content.

## 5. Flap state and animation

Track `closed`, `opening`, `open`, `closing`, plus the intended disclosure state and one transition generation/token. Initial state is closed and silent. The answer is absent from accessibility while closed or closing.

Render the open picture as the bottom layer. Above it, place the closed picture and a duplicate of the closed picture clipped by `prototypeClipPolygon`. The clipped duplicate performs the fold; the complete closed picture fades away. Text and the hit target are separate native overlays. The polygon is an approximate motion mask, **not** a production cutline. Do not rotate the whole scene or mirror the question.

| Action | Required result |
|---|---|
| Tap closed hotspot | Begin opening and cancel prior audio; start the locale's open sequence immediately if Automatic narration is on |
| Opening | Closed image fades out over `450 ms`; clipped copy folds down over the scene's `800 ms` |
| Fold | X-axis rotation, scene hinge `[0.7, 0.88]`, ending at `-112°`; ease curve `(0.4, 0.05, 0.25, 1)` |
| Fold opacity | Hold at `1` through 12%; reach `0.8` at 75%; reach `0` at 100% |
| Answer entrance | Start at `450 ms`; fade in over `300 ms`, lifting from `4 pt` below its resting position |
| Tap open hotspot / Again | Stop playback immediately; hide answer; crossfade closed picture back over `450 ms`; return to closed |
| Taps during opening/closing | Ignore flap/Again taps until the transition completes; language switch and Stop remain usable |
| Change language | Cancel playback and transition callbacks; close immediately; show the selected locale without autoplay |
| App becomes inactive | Stop playback and cancel delayed callbacks; settle to the intended final disclosure state; resume without autoplay |
| Reduce Motion | Switch pictures and answer immediately; omit fold, delays, entrance movement and pulsing cue; keep the same audio actions |

The transition tap lock is a deliberate native milestone policy; the web currently permits rapid retoggles. Keep it consistent until reviewed. Closing uses a crossfade, as in the web, rather than an invented reverse fold.

Use one scene-sized coordinate space for the mask and transform anchor. Calibrate perspective against the web screenshot/animation; SwiftUI's perspective parameter is not a CSS pixel distance. The web reference uses `1800 px` perspective, so do not pass `1800` directly into SwiftUI. A small unobtrusive downward cue can sit on the painted lifting tab while closed; it must not obscure the ears.

## 6. Story, controls and audio

Resolve the locale's page entry by `storyPageId`, never by an assumed array index. English bush text currently reads:

```text
Where is the hen?
Is she in the bush?

Oh no! That's not the hen.
It's a pig!
Oink! Oink!
```

This is reference copy; load it from JSON. Igbo intentionally follows the rooster edition (`oke ọkpa`); preserve its existing words and Unicode punctuation. Its native-speaker review is still outstanding. `showDialogue: false` means the bush's `ask`, `reply` and dialogue recordings are not displayed or played.

Use a native header with locale title, `1 / 5` from manifest order, and English/Igbo selection. Persist only the supported locale choice; default to `manifest.defaultLocale`. The footer has Read to me / Stop reading and Again when open. For this bush-only milestone, keep Back and Next disabled and the five page indicators non-interactive, with the first selected. Implementing the other pages later enables navigation; do not create working-looking controls that lead to empty screens.

Playback rules:

1. First load and locale change are silent. Read to me plays the current closed/open sequence from its beginning. During `opening`, use the intended open sequence; during `closing`, use the intended closed sequence. While playing, that control becomes Stop reading.
2. With Automatic narration on (the default), opening starts `audio.open` at the tap, independently of animation completion. English resolves `narration-bush-reveal-en`, then `sound-pig-oink` through `{effect: "primary"}`. Closed Read resolves `narration-bush-question-en`. Turning off Automatic narration in Book options stops current playback and saves the preference, without disabling manual playback or animal taps.
3. Consume declarative steps in order: `{recordingId}`, `{recordingId, fallbackText}`, `{say}`, `{effect}`. Resolve effect names through `scene.audio`, not a hard-coded filename.
4. Prefer an available bundled recording. For an unavailable recording with `fallbackText`, use device speech only with a matching locale voice. For Igbo, try `ig-NG`, then an `ig` language match; never pass Igbo to an English/default voice. If none exists, show an unobtrusive narration-unavailable notice and continue to available effects. Do not promise an installed Igbo voice or downloadable narration.
5. Only one queue runs at a time. Stop, closing, locale/scene change, inactivity, interruption or leaving the reader cancels both recordings and speech, and invalidates pending completions. An old completion must not start the next clip or change a newer queue's state. A recoverable clip error must release the queue and update the notice, not leave Stop reading stuck.
6. Again only closes the flap; reopening starts the reveal again, with playback governed by Automatic narration. No background music, extra animal dialogue or new effects in this milestone. Keep system volume under user control.

Use native-only localization for control/status strings absent from the shared `ui` object, such as Close the flap, Stop reading, Read text and narration availability. Reuse existing web wording where present; flag new Igbo wording for review rather than inventing translations or editing story copy.

## 7. Accessibility and lifecycle

- Use a real native button over the active hotspot with an open/close label, hint and expanded/collapsed value. Decorative images, duplicate motion layers and butterflies do not create separate VoiceOver stops.
- Read the question before the flap control. Reveal text becomes accessible after opening; it is unavailable while closed. Announce the reveal once, avoiding simultaneous duplicate VoiceOver speech over app narration.
- Keep text language metadata correct for English and Igbo. The accessible reading sheet follows the same disclosure and language state.
- Keep controls reachable with VoiceOver and keyboard focus. Stop always works even while the flap is animating. Respect Reduce Motion and safe areas.
- Release playback on disappearance and audio interruptions. Returning to the foreground never automatically resumes narration. Orientation/layout changes must not restart the reveal or decode assets repeatedly.

## 8. Implementation order and review gates

Complete each gate before adding the next. Include the gate status in the next agent's handoff.

| Gate | Deliverable | Check before continuing |
|---|---|---|
| 1. Content and resources | Xcode shell, repeatable bundle staging, Codable loader | Real bush data resolves from app resources in an offline clean build; unavailable vectors are tolerated |
| 2. Static parity | Closed and open scene previews with native text | Compare both states to the web at identical scene dimensions; confirm crop, clues, counting details and typography |
| 3. Interaction | One reader model, active hotspots, fold and reset | Correct hinge, timing, answer visibility, tap lock and Reduce Motion; no leftover timers after reset |
| 4. Audio and locales | Ordered playback, Stop, language switch and fallback notice | English recording/effect order, cancellation during playback, Igbo without a matching voice |
| 5. Native review | Phone/iPad layouts, VoiceOver, reading sheet and evidence | Acceptance checklist below passes; document remaining limitations |

Use meaningful tests for bundle decoding/asset resolution, coordinate mapping, disclosure transitions and cancellation with a fake playback service/clock. Add an integration smoke test that opens the bundled bush and reveals/closes it. Pixel comparison and device listening remain review tasks; geometry tests alone cannot approve the drawing.

### Acceptance checklist

- [x] `npm run assets:check` and `npm run assets:bundle` pass from the repository root.
- [x] The native project builds and its content/state/audio tests pass on an available simulator; README records exact commands and simulator/OS used.
- [x] Offline launch shows the closed bush without audio. No browser or local development server is required.
- [x] Closed/open screenshots match at an ordinary iPad landscape viewport and a compact iPhone landscape viewport. Save native screenshots under `output/ios/review/`, recording scene dimensions and locale for each comparison.
- [x] Both coral flowers and all three butterflies remain visible; closed ears peek without exposing the pig's face; the open pig and puddle are unobstructed.
- [x] Question stays visible; the answer fits the peach flap back in English and Igbo. No baked English text or unreviewed replacement artwork appears.
- [x] Opening, closing, Again, Stop and changing locale behave as specified. Changing locale mid-sentence stops the old queue and closes the page.
- [x] Missing Igbo recordings never trigger English speech. With no matching voice, the availability notice and shared oink still work.
- [ ] VoiceOver cannot discover the closed answer; labels/state update; Reduce Motion has no fold or delayed answer.
- [ ] Portrait prompt, safe areas, larger text reading sheet, backgrounding and audio interruption have been checked. None causes unintended replay.
- [x] Handoff states what passed, what is pending, and any temporary font or platform differences. Raster parity is not described as completed vector production.

## 9. Instructions for the next agent

Start with this plan and the shared files linked above. Implement only the next unfinished gate under `apps/ios/`. Keep shared IDs, normalized coordinates, locale words and asset readiness intact. Do not edit generated bundles, redesign approved art, restore removed assets or create parallel Swift-only story data. Shared contract changes must be deliberate, validated and reflected in this plan before another renderer relies on them.

At handoff, give the current gate, changed files, build/test commands and results, screenshot locations, and remaining limitations. A later agent should be able to continue without reconstructing decisions from chat history.

### Apple API references

Use [GeometryReader](https://developer.apple.com/documentation/swiftui/geometryreader) for viewport-relative layout and [rotation3DEffect](https://developer.apple.com/documentation/swiftui/view/rotation3deffect(_:axis:anchor:anchorz:perspective:)) for the native fold projection. [AVAudioPlayer](https://developer.apple.com/documentation/avfaudio/avaudioplayer) handles bundled recordings; [AVSpeechSynthesizer](https://developer.apple.com/documentation/avfaudio/avspeechsynthesizer) handles eligible text fallback. These are implementation references; shared book data remains the content contract.
