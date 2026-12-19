import { useEffect, useRef, useState } from 'react';
import './App.css';
import BookPage from './BookPage';
import scenes from './scenes';
import { pageText } from './story';
import en from './in8/story-en';
import igbo from './in8/ig';
import type { AudioStep, Story } from './types';

const languages = [en, igbo];

// Drawn arrows: the ◀ ▶ characters turn into blue emoji boxes on iPhone and iPad.
function icon(name: 'back' | 'next' | 'restart') {
  const d = {
    back: 'M15 4 L5 12 L15 20 Z',
    next: 'M9 4 L19 12 L9 20 Z',
    restart: 'M12 4 a8 8 0 1 0 8 8 h-3 a5 5 0 1 1 -5 -5 v3 l5 -4.5 l-5 -4.5 Z',
  }[name];
  return <svg viewBox="0 0 24 24" aria-hidden="true"><path d={d} /></svg>;
}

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
    document.documentElement.lang = lang.lang;
    document.title = lang.title;
  }, [lang]);

  const queue = useRef(0);

  function stopReading() {
    queue.current += 1;
    window.speechSynthesis?.cancel();
    player.current?.pause();
  }

  // Play clips one after another. A newer read or a page change cancels the rest.
  async function playClips(clips: AudioStep[]) {
    const run = ++queue.current;
    const scene: { sound?: string; sound2?: string } = scenes.pages[text.id];
    for (const clip of clips) {
      if (run !== queue.current) return;
      if (typeof clip !== 'string') {
        const synth = window.speechSynthesis;
        if (!synth || !lang.speechLang) continue;
        const voices = synth.getVoices();
        const voice = voices.find((v) => v.lang.toLowerCase() === lang.speechLang?.toLowerCase())
          ?? voices.find((v) => v.lang.toLowerCase().split(/[-_]/)[0] === lang.lang);
        if (!voice) continue;
        const utterance = new SpeechSynthesisUtterance(clip.say);
        utterance.voice = voice;
        utterance.lang = voice.lang;
        utterance.rate = 0.85;
        utterance.pitch = 1.15;
        await new Promise<void>((resolve) => {
          utterance.onend = () => resolve();
          utterance.onerror = (event) => {
            if (run === queue.current) console.error('Cannot read story text', event.error);
            resolve();
          };
          synth.speak(utterance);
        });
        continue;
      }
      const src = clip === 'sound' ? scene.sound : clip === 'sound2' ? scene.sound2 : clip;
      if (!src) continue;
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
    void playClips(open ? text.audio.open : text.audio.closed);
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
      {/* The scene's sky, hills and grass fill the whole screen behind everything. */}
      <img className="backdrop" key={text.id} alt="" aria-hidden="true"
        src={(scenes.pages[text.id] as { backdrop?: string }).backdrop ?? scenes.background} />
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
      <main id="stage" className={`stage ${turn}${isOpen ? ' open' : ''}${(scenes.pages[text.id] as { night?: boolean }).night ? ' night' : ''}`} aria-live="polite"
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
      {/* Landscape only: held upright, this covers the game and asks to turn the device. */}
      <div className="rotate" role="alert">
        <svg viewBox="0 0 120 120" aria-hidden="true">
          <rect className="device" x="38" y="18" width="44" height="84" rx="8" />
          <path className="arrow" d="M96 44 a40 40 0 0 1 0 32 M90 70 l6 7 l6 -7" />
        </svg>
        <p>Please turn your device sideways</p>
      </div>
      <nav className="bar">
        <button id="back" disabled={index === 0} aria-label={ui('back')} onClick={back}>{icon('back')}</button>
        <button id="read" onClick={() => read(isOpen)}>{ui('read')}</button>
        <button id="again" hidden={!isOpen} onClick={toggle}>{ui('again')}</button>
        <button id="next" aria-label={ui(restart ? 'restart' : 'next')} onClick={next}>
          {icon(restart ? 'restart' : 'next')}
        </button>
      </nav>
    </>
  );
}
