export type AudioStep = string | { say: string };

export interface StoryPage {
  id: 'bush' | 'tree' | 'grass' | 'basket' | 'pen';
  closed: string[];
  open: string[];
  sound: string;
  showDialogue?: boolean;
  ask: string;
  reply: string;
  /** Web-resolved audio. Shared locale files use recording IDs and primary/secondary effect references. */
  audio?: { closed?: AudioStep[]; open?: AudioStep[]; dialogue?: AudioStep[]; ending?: AudioStep[] };
}

export interface Story {
  lang: string;
  name: string;
  speechLang: string | null;
  title: string;
  ui: Record<'lift' | 'tap' | 'read' | 'again' | 'next' | 'back' | 'restart' | 'theEnd', string>;
  pages: StoryPage[];
}
