export interface StoryPage {
  id: 'bush' | 'tree' | 'grass' | 'basket' | 'pen';
  closed: string[];
  open: string[];
  sound: string;
  showDialogue?: boolean;
  ask: string;
  reply: string;
  /** Recorded clips played in order. 'sound' / 'sound2' play the page's animal sound from scenes.ts. */
  audio?: { closed?: string[]; open?: string[]; dialogue?: string[]; ending?: string[] };
}

export interface Story {
  lang: string;
  name: string;
  speechLang: string | null;
  title: string;
  ui: Record<'lift' | 'tap' | 'read' | 'again' | 'next' | 'back' | 'restart' | 'theEnd', string>;
  pages: StoryPage[];
}

export type Piece = {
  left: number;
  bottom: number;
  width: number;
  tint?: string;
  front?: boolean;
  reveal?: { x: number; y: number };
} & ({ src: string; alt: string } | { emoji: string; label: string });
