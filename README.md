# Book Game: Where is the hen?

A lift-the-flap picture book for children aged 5 and under. The content is shared across platforms; React is the first reader.

## Project layout

- [book/](book/) is the source of truth. Edit story text, scenes, artwork and recordings here.
- [scripts/](scripts/) validates the source and exports the portable book.
- [output/book-bundle/](output/book-bundle/) is generated. The web reader uses this bundle, and a Swift, Kotlin or TV reader can package the same folder. Start at `manifest.json`; resolve media IDs through `assets/catalog.json` relative to the bundle root.
- [apps/web/](apps/web/) contains the React reader. Keep platform-specific rendering and controls in the reader, not in the shared book.
- [apps/android/](apps/android/) contains the native Kotlin/Jetpack Compose reader. Run `sh apps/android/prepare-content.sh` before building it.
- [SwiftUI bush-page plan](book/docs/swiftui-bush-page-plan.md) defines the first native milestone and the handoff contract for agents implementing it.

## Run it

The web and native readers use floating page arrows, page dots and a central
speaker below the artwork. Open the top-right menu for language, automatic
narration, a scrollable text view or Again when the flap is open.

With Node.js 20.19+ (20.x) or 22.12+ installed, run from the repository root:

```sh
npm ci
npm run dev
```

Open the local URL printed by Vite. Run `npm run typecheck` to check TypeScript,
`npm run build` to type-check and generate `dist/`,
and `npm run preview` to serve the production build locally.
Development and type checking regenerate the bundle automatically. To prepare the book without building React, use `npm run assets:bundle`.

## Current HTML book

The home page now uses the approved painted designs as an interactive five-page book. Tap a hiding place to reveal the animal. Tap the animal or a chick to replay just its sound, or tap the flap back to close it. Page dots, arrows, keyboard arrows and horizontal swipes change pages. “Read to me” starts narration, “Stop reading” cancels it, and the final page restarts the story. URLs such as `/?page=grass` open a particular page.

- [The shared book library](book/README.md) owns stable asset IDs, scene geometry, story text, audio references and the vector-redraw inventory. `apps/web/src/paintedScenes.ts` adapts that data for the web.
- `apps/web/src/BookPage.tsx` uses native SVG viewports for the closed/open painted panels and a clipped front animation. Story text remains HTML and supports the language switch.
- `book/assets/source/raster/` contains the approved painted PNG masters and generation prompts; `book/assets/runtime/raster/` contains descriptively named JPEG runtime assets.
- The English ending uses the hen artwork; the existing Igbo rooster edition uses its matching rooster variant. The changed English coop question uses browser narration pending a replacement recording. Igbo speech requires recordings or an installed Igbo browser voice; otherwise available animal sounds still play.
- The original closed/open design review remains at `/output/design/index.html` in development.
- The Android reader consumes the same portable bundle. Its current milestone is the bush page in English and Igbo; see [apps/android/README.md](apps/android/README.md).

## Folders

- `apps/web/index.html` and `apps/web/src/main.tsx` – Vite entry and React mount
- `book/locales/en.json` – **all the English words**, one entry per page.
  Set `showDialogue: false` on a page to skip the question, reply and their `audio.dialogue` clips. The reveal, animal sound and ending still play. Other languages inherit this setting unless they override it.
- `book/locales/ig.json` – Igbo draft and recording fallbacks. Add reviewed recordings under `book/assets/source/audio/ig/` using the reserved IDs in the catalog; missing recordings use a matching device voice when available.
- `apps/web/src/App.tsx` – navigation, language switch and read-aloud
- `apps/web/src/BookPage.tsx` – artwork, flap and reveal animations
- `apps/web/src/story.ts` – page text and English fallback
- `apps/web/src/types.ts` – web story and playback types
- `apps/web/src/global.css` – shared colors, base layout and reduced motion
- `apps/web/src/App.css` – language switch, page dots, stage and controls
- `apps/web/src/BookPage.css` – the approved painted page layout and reveal animation
- `book/assets/source/audio/` – referenced narration recordings and animal sounds
- `script.md` – the story, page by page

## Reuse and vector production

Run `npm run assets:check` to validate the shared library and `npm run assets:bundle` to create `output/book-bundle/`, containing framework-free JSON, current images and audio with relative paths. See [the library structure](book/README.md), [naming rules](book/docs/naming.md), [vector inventory](book/docs/vector-inventory.md), and [authoring contract](book/docs/vector-contract.md).

The approved artwork is currently raster. All 49 production vector targets are explicitly planned. Next, redraw the approved characters, paired flap faces, props, clues, countable objects and environment pieces. Author exact layer placements and counting instances, then review the full composition and platform exports. Swift and Kotlin renderers can consume the same content bundle; no native vector export is claimed yet.

Have a native speaker review the Igbo draft before recording narration. The final English coop question also needs a matching recording.
