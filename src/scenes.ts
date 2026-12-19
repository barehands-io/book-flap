// The pictures for each page: what hides the animal, and the animal itself.
// Language-free, so English and Ijaw share it. Matched to the story by `id`.
//
// Positions are percentages of the page picture (left / bottom / width).
// `front: true` = the animal pops up in front of its hiding spot when the flap opens.
// Otherwise it hides behind the spot and slides out by `reveal` (x and y, in % of its own size).
// No `src` yet = a placeholder is drawn instead, with an emoji and a label.

import type { Piece, StoryPage } from './types';

const svg = (name: string) => new URL(`../assets/svg/${name}.svg`, import.meta.url).href;

export default {
  background: svg('background'),
  pages: {
    bush: {
      // Placeholder: the tall grass stands in for the bush until bush art is drawn.
      spot: { src: svg('tall-grass'), alt: 'A green bush', left: 52, bottom: 2, width: 38, tint: 'hue-rotate(18deg) saturate(.9) brightness(.92)' },
      animal: { src: svg('pig'), alt: 'A smiling pink pig', left: 59, bottom: 4, width: 26, front: true },
    },
    tree: {
      // The goat art shows the hut, while the script says tree. Swap to a tree when it is drawn.
      spot: { src: svg('hut'), alt: 'A round hut with a straw roof', left: 52, bottom: 4, width: 36 },
      animal: { src: svg('goat'), alt: 'A smiling baby goat', left: 58, bottom: 6, width: 27, reveal: { x: 58, y: 0 } },
    },
    grass: {
      spot: { src: svg('tall-grass'), alt: 'A clump of tall grass', left: 52, bottom: 2, width: 38 },
      animal: { src: svg('duck'), alt: 'A smiling white duck', left: 60, bottom: 4, width: 24, front: true },
    },
    basket: {
      spot: { emoji: '🧺', label: 'basket (art to come)', left: 56, bottom: 6, width: 26 },
      animal: { emoji: '🐱', label: 'cat (art to come)', left: 61, bottom: 30, width: 16, front: true },
    },
    pen: {
      spot: { emoji: '🪵', label: 'pen (art to come)', left: 55, bottom: 6, width: 28 },
      animal: { emoji: '🐔🐥🐥', label: 'hen and chicks (art to come)', left: 58, bottom: 36, width: 22, front: true },
    },
  } satisfies Record<StoryPage['id'], { spot: Piece; animal: Piece }>,
};
