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
- `src/in8/story-en.ts` – **all the English words**, one entry per page. Edit text here.
  Set `showDialogue: false` on a page to skip the question, reply and their `audio.dialogue` clips. The reveal, animal sound and ending still play. Other languages inherit this setting unless they override it.
- `src/in8/ig.ts` – Igbo draft. Add the MP3s listed in [the recording brief](src/in8/igbo.md) under `assets/audio/ig/`, plus `crow.mp3` for the rooster. Missing clips use an Igbo browser voice if available, otherwise only available effects play.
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

- **Next up: interactive counting.** Each page's background has things to count painted in (1 bush: 2 red flowers, 3 butterflies; 2 tree: 4 mangoes, 6 birds; 3 tall grass: 10 ants, 6 yellow flowers (first-draft background, Sam's pick); 4 basket: 7 fireflies, 3 clouds; 5 pen: 8 stars). For now they are static pictures. Later: tap to count, count prompts, and each item as its own vector.
- The backgrounds are wide pictures. On narrow screens (phones held upright, and iPads) the sides are cropped, so some counting items are cut off or sit behind the flap. Make portrait versions, or place the counting items as separate vectors in safe spots, when the counting work starts.
- Have a native speaker review the Igbo draft before recording narration.
- Move to Phaser later for the iPad app

## Credits

- Goat on page 2: [friendly cartoon mountain goat by brgfx on Freepik](https://www.freepik.com/free-vector/friendly-cartoon-mountain-goat-illustration_171969706.htm), free licence with attribution. File: `assets/svg/goat-brgfx.svg`.

## Storybook artwork pass

The active foreground illustrations live in `assets/svg/storybook/`. They are original, editable SVG paths with gradients; the older illustrations and painted grass remain available in their original folders. Each scene has a stationary contact shadow, a small peeking clue, an animal reveal, and a flap whose back uses the same SVG alpha silhouette. The night scene also has a fixed coop around the moving door.

Page 3 uses the smoother `p3-grass-afternoon.jpg` background. The English ending now asks “Is she inside the coop?” and temporarily uses browser narration for that changed question; the existing recording says “on the pen” and needs to be rerecorded. The Igbo draft keeps its intentional rooster variant, with the final question changed to inside the coop; its language and recordings still need the existing native-speaker review.
