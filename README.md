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

## Folders

- `index.html` and `src/main.tsx` – Vite entry and React mount
- `src/story-en.ts` – **all the English words**, one entry per page. Edit text here.
  Set `showDialogue: false` on a page to skip the question, reply and their `audio.dialogue` clips. The reveal, animal sound and ending still play. Other languages inherit this setting unless they override it.
- `src/story-ijaw.ts` – the Ijaw words, same shape. Empty lines fall back to English (shown with a dotted underline).
- `src/scenes.ts` – which pictures each page uses and where they sit. Pages without art show placeholders.
- `src/App.tsx` – navigation, language switch and read-aloud
- `src/BookPage.tsx` – artwork, flap and reveal animations
- `src/story.ts` – page text and English fallback
- `src/types.ts` – shared story, page and artwork types
- `src/global.css` – shared colors, base layout and reduced motion
- `src/App.css` – language switch, page dots, stage and controls
- `src/BookPage.css` – page layout, dialogue and page turns
- `src/artwork.css` – animals, hiding spots, placeholders and reveal effects
- `src/flap.css` – flap faces, hint and opening animation
- `script.md` – the story, page by page
- `assets/svg/` – background, hiding spots and animals for all five pages
- `assets/pages/` – full page drawings (Page 3, the duck, two options)
- [Background pieces](assets/svg/background/) – transparent SVGs for the sun, clouds, trees, flowers, foliage and grass. The original scene is unchanged.
- `assets/reference/` – original pig pages (English and Ijaw), goat page drawings, sprite preview, duck and grass cut-outs

## Next steps

- Fill in the Ijaw text in `src/story-ijaw.ts` and record Ijaw audio (browsers have no Ijaw voice)
- Move to Phaser later for the iPad app
