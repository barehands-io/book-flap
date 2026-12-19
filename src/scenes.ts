// The pictures for each page: what hides the animal, and the animal itself.
// Language-free, so English and Ijaw share it. Matched to the story by `id`.
//
// Positions are percentages of the page picture (left / bottom / width).
// `front: true` = the animal pops up in front of its hiding spot when the flap opens.
// Otherwise it hides behind the spot and slides out by `reveal` (x and y, in % of its own size).
// No `src` yet = a placeholder is drawn instead, with an emoji and a label.

import type { Piece, StoryPage } from './types';

const svg = (name: string) => new URL(`../assets/svg/${name}.svg`, import.meta.url).href;
// Animal sound effects (ElevenLabs), shared by every language.
const sfx = (name: string) => new URL(`../assets/audio/sfx/${name}.mp3`, import.meta.url).href;

export default {
  background: svg('background'),
  pages: {
    bush: {
      sound: sfx('oink'),
      spot: { src: svg('bush'), alt: 'A leafy bush with coral flowers', left: 52, bottom: 2, width: 38 },
      animal: { src: svg('pig'), alt: 'A smiling pink pig', left: 59, bottom: 4, width: 26, front: true },
    },
    tree: {
      sound: sfx('maa'),
      spot: { src: svg('tree'), alt: 'A broad green shade tree', left: 50, bottom: 3, width: 37 },
      animal: { src: svg('goat'), alt: 'A smiling baby goat', left: 58, bottom: 6, width: 27, reveal: { x: 58, y: 0 } },
    },
    grass: {
      sound: sfx('quack'),
      spot: { src: svg('tall-grass'), alt: 'A clump of tall grass', left: 52, bottom: 2, width: 38 },
      animal: { src: svg('duck'), alt: 'A smiling white duck', left: 60, bottom: 4, width: 24, front: true },
    },
    basket: {
      sound: sfx('meow'),
      spot: { src: svg('basket'), alt: 'A woven basket with a curved handle', left: 52, bottom: 4, width: 28 },
      animal: { src: svg('cat'), alt: 'A smiling ginger kitten', left: 56, bottom: 5, width: 23, reveal: { x: 84, y: 0 } },
    },
    pen: {
      sound: sfx('cluck'), sound2: sfx('cheep'),
      spot: { src: svg('pen'), alt: 'A wooden chicken pen', left: 53, bottom: 4, width: 36 },
      animal: { src: svg('rooster'), alt: 'A smiling rooster with a bright red comb perched on the pen', left: 60, bottom: 26, width: 24, front: true },
      chicks: { src: svg('chicks'), alt: 'Three fluffy yellow chicks', left: 61, bottom: 2, width: 21, front: true },
    },
  } satisfies Record<StoryPage['id'], { spot: Piece; animal: Piece; chicks?: Piece; sound?: string; sound2?: string }>,
};
