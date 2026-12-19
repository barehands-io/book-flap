import { useEffect, useRef, useState } from 'react';
import './App.css';
import BookPage from './BookPage';
import scenes from './scenes';
import { pageText } from './story';
import en from './story-en';
import ijaw from './story-ijaw';
import type { Story } from './types';

const languages = [en, ijaw];

export default function App() {
  const [lang, setLang] = useState(() =>
    languages.find((l) => l.lang === localStorage.getItem('book-lang')) ?? en);
  const [index, setIndex] = useState(0);
  const [turn, setTurn] = useState('');
  const [isOpen, setOpen] = useState(false);
  const touchX = useRef<number | null>(null);
  const player = useRef<HTMLAudioElement | null>(null);
  const text = pageText(lang, index);
  const ui = (key: keyof Story['ui']) => lang.ui[key] || en.ui[key];
  const last = index === en.pages.length - 1;
  const ending = last ? ui('theEnd') : '';
  const restart = last && isOpen;

  useEffect(() => {
    document.documentElement.lang = lang.lang === 'en' ? 'en' : 'ijo';
  }, [lang]);

  const queue = useRef(0);

  function stopReading() {
    queue.current += 1;
    window.speechSynthesis?.cancel();
    player.current?.pause();
  }

  // Play clips one after another. A newer read or a page change cancels the rest.
  async function playClips(clips: string[]) {
    const run = ++queue.current;
    const scene: { sound?: string; sound2?: string } = scenes.pages[text.id];
    for (const clip of clips) {
      const src = clip === 'sound' ? scene.sound : clip === 'sound2' ? scene.sound2 : clip;
      if (!src) continue;
      if (run !== queue.current) return;
      const audio = new Audio(src);
      player.current = audio;
      try {
        await audio.play();
        await new Promise((done) => { audio.onended = done; audio.onerror = done; audio.onpause = done; });
      } catch (error) {
        console.error('Cannot play story audio', error);
        return;
      }
    }
  }

  function read(open: boolean) {
    stopReading();
    const clips = (open ? text.audio.open : text.audio.closed) ?? [];
    const hasVoice = clips.some((c) => c !== 'sound' && c !== 'sound2');
    if (hasVoice || !lang.speechLang) {
      // Recorded narration, or (for a language with no voice yet) just the animal sounds.
      void playClips(hasVoice ? clips : open ? ['sound'] : []);
      return;
    }
    if (!window.speechSynthesis) return;
    const lines = open
      ? [...text.open.value, text.sound.value, text.ask.value, text.reply.value, ending]
      : text.closed.value;
    const words = lines.filter(Boolean).join(' ');
    if (!words) return;
    const utterance = new SpeechSynthesisUtterance(words);
    utterance.lang = lang.speechLang;
    utterance.rate = 0.85;
    utterance.pitch = 1.15;
    window.speechSynthesis.speak(utterance);
  }

  function toggle() {
    if (!isOpen) read(true);
    setOpen(!isOpen);
  }

  function show(page: number, direction: '' | 'turn-next' | 'turn-back') {
    stopReading();
    setOpen(false);
    setTurn(direction);
    setIndex(page);
  }

  function next() {
    if (last && !isOpen) toggle();
    else show(last ? 0 : index + 1, 'turn-next');
  }

  function back() {
    if (index > 0) show(index - 1, 'turn-back');
  }

  function selectLanguage(language: Story) {
    localStorage.setItem('book-lang', language.lang);
    setLang(language);
    show(index, '');
  }

  useEffect(() => {
    function onKey(event: KeyboardEvent) {
      if (event.key === 'ArrowRight') next();
      if (event.key === 'ArrowLeft') back();
    }
    document.addEventListener('keydown', onKey);
    return () => document.removeEventListener('keydown', onKey);
  });

  return (
    <>
      <header className="top">
        <div className="langs" id="langs" role="group" aria-label="Language">
          {languages.map((l) => (
            <button key={l.lang} data-lang={l.lang} aria-pressed={lang === l}
              onClick={() => selectLanguage(l)}>{l.name}</button>
          ))}
        </div>
        <div className="dots" id="dots" aria-hidden="true">
          {en.pages.map((p, i) => <i key={p.id} className={index === i ? 'on' : ''} />)}
        </div>
      </header>
      <main id="stage" className={`stage ${turn}${isOpen ? ' open' : ''}`} aria-live="polite"
        onTouchStart={(e) => { touchX.current = e.touches[0]?.clientX ?? null; }}
        onTouchEnd={(e) => {
          const start = touchX.current;
          touchX.current = null;
          const touch = e.changedTouches[0];
          if (start === null || !touch) return;
          const dx = touch.clientX - start;
          if (dx < -60) next();
          if (dx > 60) back();
        }}>
        <BookPage key={`${lang.lang}-${text.id}`} text={text} lift={ui('lift')} tap={ui('tap')}
          ending={ending} isOpen={isOpen} onToggle={toggle} />
      </main>
      <nav className="bar">
        <button id="back" disabled={index === 0} aria-label={ui('back')} onClick={back}>◀</button>
        <button id="read" onClick={() => read(isOpen)}>{ui('read')}</button>
        <button id="again" hidden={!isOpen} onClick={toggle}>{ui('again')}</button>
        <button id="next" aria-label={ui(restart ? 'restart' : 'next')} onClick={next}>
          {restart ? '↺' : '▶'}
        </button>
      </nav>
    </>
  );
}
