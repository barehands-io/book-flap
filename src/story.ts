import en from './in8/story-en';
import type { Story, StoryPage } from './types';

export function pageText(lang: Story, index: number) {
  const base = en.pages[index];
  if (!base) throw new RangeError(`Unknown page index ${index}`);
  const own = lang.pages.find((page) => page.id === base.id);
  const showDialogue = own?.showDialogue ?? base.showDialogue ?? true;
  const audio = own?.audio;
  const pick = <K extends keyof Omit<StoryPage, 'id' | 'audio' | 'showDialogue'>>(key: K) => {
    const value = own?.[key];
    return value?.length ? { value, missing: false } : { value: base[key], missing: lang !== en };
  };
  return {
    id: base.id, lang: lang.lang,
    closed: pick('closed'), open: pick('open'), sound: pick('sound'),
    ask: showDialogue ? pick('ask') : { value: '', missing: false },
    reply: showDialogue ? pick('reply') : { value: '', missing: false },
    audio: {
      closed: audio?.closed ?? [],
      open: [
        ...(audio?.open ?? []),
        ...(showDialogue ? audio?.dialogue ?? [] : []),
        ...(audio?.ending ?? []),
      ],
    },
  };
}

export type PageText = ReturnType<typeof pageText>;
