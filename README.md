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

- `index.html` – the book (every page is built from the files below)
- `src/story-en.ts` – **all the English words**, one entry per page. Edit text here.
- `src/story-ijaw.ts` – the Ijaw words, same shape. Empty lines fall back to English (shown with a dotted underline).
- `src/scenes.ts` – which pictures each page uses and where they sit. Pages without art show placeholders.
- `src/main.ts` – builds the pages: page turns, lift-the-flap, read-aloud, language switch
- `src/types.ts` – shared story, page and artwork types
- `css/style.css` – layout and animation
- `script.md` – the story, page by page
- `assets/svg/` – game vectors: background, goat, hut, pig, duck, tall-grass
- `assets/pages/` – full page drawings (Page 3, the duck, two options)
- [Background pieces](assets/svg/background/) – transparent SVGs for the sun, clouds, trees, flowers, foliage and grass. The original scene is unchanged.
- `assets/reference/` – original pig pages (English and Ijaw), goat page drawings, sprite preview, duck and grass cut-outs

## Next steps

- Draw the bush, tree, basket, cat, pen, hen and chicks art, then point `src/scenes.ts` at the new SVGs
- Fill in the Ijaw text in `src/story-ijaw.ts` and record Ijaw audio (browsers have no Ijaw voice)
- Move to Phaser later for the iPad app
