import english from '../../../output/book-bundle/locales/en.json';
import igbo from '../../../output/book-bundle/locales/ig.json';
import { assetUrl, requireAssetUrl } from './bookAssets';
import type { AudioStep, Story, StoryPage } from './types';

type SharedAudioStep = { effect: 'primary' | 'secondary' } | { say: string } | { recordingId: string; fallbackText?: string };
interface SharedLocale extends Omit<Story, 'pages'> {
  schemaVersion: number;
  pages: (Omit<StoryPage, 'audio'> & { audio?: Partial<Record<'closed' | 'open' | 'dialogue' | 'ending', SharedAudioStep[]>> })[];
}

// Definitions are validated by assets:check before production builds.
export function loadBookStory(language: 'en' | 'ig'): Story {
  const source = (language === 'ig' ? igbo : english) as SharedLocale;
  function resolve(steps: SharedAudioStep[] = []): AudioStep[] {
    return steps.map(step => {
      if ('say' in step) return step;
      if ('effect' in step) return step.effect === 'primary' ? 'sound' : 'sound2';
      const recording = assetUrl(step.recordingId);
      if (recording) return recording;
      if (step.fallbackText) return { say: step.fallbackText };
      return requireAssetUrl(step.recordingId);
    });
  }
  return {
    lang: source.lang, name: source.name, speechLang: source.speechLang,
    title: source.title, ui: source.ui,
    pages: source.pages.map(page => ({ ...page, audio: {
      closed: resolve(page.audio?.closed), open: resolve(page.audio?.open),
      dialogue: resolve(page.audio?.dialogue), ending: resolve(page.audio?.ending),
    } })),
  };
}
