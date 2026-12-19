import en from './story-en';
import type { Story, StoryPage } from './types';

export function pageText(lang: Story, index: number) {
  const base = en.pages[index];
  if (!base) throw new RangeError(`Unknown page index ${index}`);
  const own = lang.pages.find((page) => page.id === base.id);
  const pick = <K extends keyof Omit<StoryPage, 'id' | 'audio'>>(key: K) => {
    const value = own?.[key];
    return value?.length ? { value, missing: false } : { value: base[key], missing: lang !== en };
  };
  return {
    id: base.id,
    closed: pick('closed'), open: pick('open'), sound: pick('sound'),
    ask: pick('ask'), reply: pick('reply'), audio: own?.audio || base.audio || {},
  };
}

export type PageText = ReturnType<typeof pageText>;
