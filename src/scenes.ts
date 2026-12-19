// All foreground art is editable SVG, with matching silhouettes for the flap backs.
// Positions use percentages of the shared page, so clues stay aligned at every screen size.
import type { Piece, StoryPage } from './types';

const svg = (name: string) => new URL(`../assets/svg/${name}.svg`, import.meta.url).href;
const art = (name: string) => new URL(`../assets/svg/storybook/${name}.svg`, import.meta.url).href;
const bg = (name: string) => new URL(`../assets/backgrounds/${name}.jpg`, import.meta.url).href;
const sfx = (name: string) => new URL(`../assets/audio/sfx/${name}.mp3`, import.meta.url).href;

type ImagePiece = Extract<Piece, { src: string }>;
export interface Scene {
  spot: ImagePiece;
  animal: Piece;
  animalByLanguage?: Record<string, Piece>;
  frame?: Piece;
  clue?: Piece;
  ground: Piece;
  sound?: string;
  sound2?: string;
  backdrop: string;
  night?: boolean;
  back: string;
  backColor: string;
  tabTop?: string;
  textLift?: string;
}

const pages: Record<StoryPage['id'], Scene> = {
  bush: {
    backdrop: bg('p1-bush-morning'),
    back: art('bush'), backColor: '#dfe8b8',
    sound: sfx('oink'),
    ground: { src: art('ground'), alt: '', left: 51, bottom: 0, width: 40 },
    spot: { src: art('bush'), alt: 'A soft leafy bush with little pink flowers', left: 52, bottom: 2, width: 38 },
    clue: { src: art('pig-clue'), alt: '', left: 52, bottom: 2, width: 38 },
    animal: { src: art('pig'), alt: 'A smiling pink pig with a curly tail', left: 59, bottom: 3, width: 28, front: true, hideUntilOpen: true },
  },
  tree: {
    backdrop: bg('p2-no-tree-midday'),
    back: art('tree'), backColor: '#dce7bd',
    tabTop: '42%', textLift: '30cqh',
    sound: sfx('maa'),
    ground: { src: art('ground'), alt: '', left: 50, bottom: 0, width: 41 },
    spot: { src: art('tree'), alt: 'A low leafy mango tree with four golden mangoes', left: 50, bottom: 1, width: 40 },
    clue: { src: art('goat-clue'), alt: '', left: 50, bottom: 1, width: 40 },
    animal: { src: art('goat'), alt: 'A little cream goat with curved horns', left: 58, bottom: 2, width: 29, front: true, hideUntilOpen: true },
  },
  grass: {
    backdrop: bg('p3-grass-afternoon'),
    back: art('grass'), backColor: '#e2e8b5',
    sound: sfx('quack'),
    ground: { src: art('ground'), alt: '', left: 51, bottom: 0, width: 40 },
    spot: { src: art('grass'), alt: 'A soft clump of tall meadow grass', left: 52, bottom: 1, width: 38 },
    clue: { src: art('duck-clue'), alt: '', left: 84, bottom: 3, width: 8 },
    animal: { src: art('duck'), alt: 'A smiling cream duck with orange webbed feet', left: 59, bottom: 2, width: 28, front: true, hideUntilOpen: true },
  },
  basket: {
    backdrop: bg('p4-basket-sunset'),
    back: art('basket'), backColor: '#f0dfba',
    sound: sfx('meow'),
    ground: { src: art('ground'), alt: '', left: 51, bottom: 0, width: 40 },
    spot: { src: art('basket'), alt: 'A round woven basket with a folded sage cloth', left: 52, bottom: 2, width: 38 },
    clue: { src: art('cat-clue'), alt: '', left: 52, bottom: 2, width: 38 },
    animal: { src: art('cat'), alt: 'A smiling ginger kitten with a curling tail', left: 59, bottom: 2, width: 29, front: true, hideUntilOpen: true },
  },
  pen: {
    backdrop: bg('p5-pen-night'),
    back: art('door'), backColor: '#efddb7',
    night: true,
    sound: sfx('cluck'), sound2: sfx('cheep'),
    ground: { src: art('ground'), alt: '', left: 49, bottom: 0, width: 44 },
    frame: { src: art('coop'), alt: 'A cozy wooden chicken coop with a sage green roof', left: 50, bottom: 1, width: 42 },
    // The fixed coop is 600 × 620. Its door spans x=130–470, y=250–580.
    spot: { src: art('door'), alt: 'The little wooden door of the chicken coop', left: 59.1, bottom: 5.95, width: 23.8 },
    clue: { src: art('feather-clue'), alt: '', left: 79, bottom: 4.5, width: 7 },
    animal: { src: art('hen-family'), alt: 'A mother hen nestled in the straw with her three little chicks', left: 59.6, bottom: 6.5, width: 23, hideUntilOpen: true },
    animalByLanguage: { ig: { src: art('rooster-family'), alt: 'A golden rooster with three little chicks', left: 59.6, bottom: 6.5, width: 23, hideUntilOpen: true } },
  },
};

export default { background: svg('background'), pages };
