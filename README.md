# Book Game: Where is the hen?

A lift-the-flap picture book for children aged 5 and under, built as a web page first.

## Run it

With Node.js 20.19+ (20.x) or 22.12+ installed, run:

```sh
npm ci
npm run dev
```

Open the local URL printed by Vite. Run `npm run typecheck` to check TypeScript,
`npm run build` to type-check and generate `dist/`,
and `npm run preview` to serve the production build locally.

## Current HTML book

The home page now uses the approved painted designs as an interactive five-page book. Tap a hiding place to reveal the animal and the HTML response text; tap its back to close it. Page dots, arrows, keyboard arrows and horizontal swipes change pages. “Read to me” starts narration, “Stop reading” cancels it, and the final page restarts the story. URLs such as `/?page=grass` open a particular page.

- [The shared book library](book/README.md) owns stable asset IDs, scene geometry, story text, audio references and the vector-redraw inventory. `src/paintedScenes.ts` adapts that data for the web.
- `src/BookPage.tsx` uses native SVG viewports for the closed/open painted panels and a clipped front animation. Story text remains HTML and supports the language switch.
- `book/assets/source/raster/` contains the approved painted PNG masters and generation prompts; `book/assets/runtime/raster/` contains descriptively named JPEG runtime assets.
- The English ending uses the hen artwork; the existing Igbo rooster edition uses its matching rooster variant. The changed English coop question uses browser narration pending a replacement recording. Igbo speech requires recordings or an installed Igbo browser voice; otherwise available animal sounds still play.
- The original closed/open design review remains at `/output/design/index.html` in development.

## Folders

- `index.html` and `src/main.tsx` – Vite entry and React mount
- `book/locales/en.json` – **all the English words**, one entry per page. `src/in8/story-en.ts` keeps the existing import path stable.
  Set `showDialogue: false` on a page to skip the question, reply and their `audio.dialogue` clips. The reveal, animal sound and ending still play. Other languages inherit this setting unless they override it.
- `book/locales/ig.json` – Igbo draft and recording fallbacks. `src/in8/ig.ts` loads this shared file. Add reviewed recordings under `book/assets/source/audio/ig/` using the reserved IDs in the catalog; missing recordings use a matching device voice when available.
- `src/App.tsx` – navigation, language switch and read-aloud
- `src/BookPage.tsx` – artwork, flap and reveal animations
- `src/story.ts` – page text and English fallback
- `src/types.ts` – shared story, page and artwork types
- `src/global.css` – shared colors, base layout and reduced motion
- `src/App.css` – language switch, page dots, stage and controls
- `src/BookPage.css` – the approved painted page layout and reveal animation
- `assets/audio/` – referenced narration recordings and animal sounds
- `script.md` – the story, page by page

## Reuse and vector production

Run `npm run assets:check` to validate the shared library and `npm run assets:bundle` to create `output/book-bundle/`, containing framework-free JSON, current images and audio with relative paths. See [the library structure](book/README.md), [naming rules](book/docs/naming.md), [vector inventory](book/docs/vector-inventory.md), and [authoring contract](book/docs/vector-contract.md).

The approved artwork is currently raster. All 49 production vector targets are explicitly planned. Next, redraw the approved characters, paired flap faces, props, clues, countable objects and environment pieces. Author exact layer placements and counting instances, then review the full composition and platform exports. Swift and Kotlin renderers can consume the same content bundle; no native vector export is claimed yet.

Have a native speaker review the Igbo draft before recording narration. The final English coop question also needs a matching recording.
