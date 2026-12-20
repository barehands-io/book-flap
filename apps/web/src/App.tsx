import { useEffect, useRef, useState } from 'react';
import './App.css';
import BookPage from './BookPage';
import { requireAssetUrl } from './bookAssets';
import scenes, { pageIds } from './paintedScenes';
import { pageText } from './story';
import en from './in8/story-en';
import igbo from './in8/ig';
import type { AudioStep, Story } from './types';

const languages = [en, igbo];
const meadow = requireAssetUrl('environment-reader-meadow-extension');
function initialPage() {
  const id = new URLSearchParams(location.search).get('page');
  const found = pageIds.findIndex(page => page === id);
  return found < 0 ? 0 : found;
}
function Icon({ name }: { name: 'back' | 'next' | 'restart' | 'sound' | 'stop' | 'again' | 'book' }) {
  const paths = {
    back: 'M15 5L8 12L15 19', next: 'M9 5L16 12L9 19',
    restart: 'M4 10a8 8 0 1 1 1 7M4 4v6h6', again: 'M4 10a8 8 0 1 1 1 7M4 4v6h6',
    sound: 'M10 5L5 9H2v6h3l5 4V5ZM15 8a6 6 0 0 1 0 8M18 5a10 10 0 0 1 0 14',
    stop: 'M6 5h12v14H6Z', book: 'M12 5C8 2 3 3 2 4v15c3-2 7-1 10 1m0-15c4-3 9-2 10-1v15c-3-2-7-1-10 1V5Z',
  };
  return <svg viewBox="0 0 24 24" aria-hidden="true"><path d={paths[name]} /></svg>;
}

export default function App() {
  const [langCode, setLangCode] = useState(() => localStorage.getItem('book-lang') ?? 'en');
  const lang = languages.find(language => language.lang === langCode) ?? en;
  const [index, setIndex] = useState(initialPage);
  const [isOpen, setOpen] = useState(false);
  const [isReading, setReading] = useState(false);
  const [audioNotice, setAudioNotice] = useState('');
  const [automatic, setAutomatic] = useState(() => localStorage.getItem('book-auto') !== 'false');
  const options = useRef<HTMLDivElement>(null);
  const sheet = useRef<HTMLDialogElement>(null);
  const touchStart = useRef<{ x: number; y: number } | null>(null);
  const player = useRef<HTMLAudioElement | null>(null);
  const queue = useRef(0);
  const ignoreTapUntil = useRef(0);
  const text = pageText(lang, index);
  const scene = scenes.pages[text.id];
  const last = index === pageIds.length - 1;
  const restart = last && isOpen;
  const ui = (key: keyof Story['ui']) => lang.ui[key] || en.ui[key];

  useEffect(() => {
    document.documentElement.lang = lang.lang;
    document.title = lang.title;
  }, [lang]);
  useEffect(() => {
    const url = new URL(location.href);
    url.searchParams.set('page', pageIds[index] ?? 'bush');
    history.replaceState(null, '', url);
    const next = scenes.pages[pageIds[(index + 1) % pageIds.length] ?? 'bush'];
    const preload = new Image();
    preload.src = next.src;
  }, [index]);
  useEffect(() => {
    const suspend = () => { if (document.hidden) stopReading(); };
    document.addEventListener('visibilitychange', suspend);
    return () => {
      document.removeEventListener('visibilitychange', suspend);
      queue.current += 1;
      window.speechSynthesis?.cancel();
      player.current?.pause();
    };
  }, []);

  function stopReading() {
    queue.current += 1;
    window.speechSynthesis?.cancel();
    player.current?.pause();
    setReading(false);
    setAudioNotice('');
  }
  async function playClips(clips: AudioStep[]) {
    const run = ++queue.current;
    setReading(true);
    try {
      for (const clip of clips) {
        if (run !== queue.current) return;
        if (typeof clip !== 'string') {
          const synth = window.speechSynthesis;
          if (!synth || !lang.speechLang) continue;
          const voice = synth.getVoices().find(v => v.lang.toLowerCase() === lang.speechLang?.toLowerCase())
            ?? synth.getVoices().find(v => v.lang.toLowerCase().split(/[-_]/)[0] === lang.lang);
          if (!voice && lang.lang !== 'en') {
            setAudioNotice('An Igbo narration voice is not available on this device.');
            continue;
          }
          const utterance = new SpeechSynthesisUtterance(clip.say);
          if (voice) utterance.voice = voice;
          utterance.lang = lang.speechLang;
          utterance.rate = .85;
          utterance.pitch = 1.1;
          await new Promise<void>(resolve => {
            utterance.onend = () => resolve();
            utterance.onerror = () => resolve();
            synth.speak(utterance);
          });
          continue;
        }
        const src = clip === 'sound' ? scene.sound : clip === 'sound2' ? scene.sound2 : clip;
        if (!src) continue;
        const audio = new Audio(src);
        player.current = audio;
        await new Promise<void>(resolve => {
          audio.onended = () => resolve();
          audio.onerror = () => resolve();
          audio.onpause = () => resolve();
          void audio.play().catch(() => {
            if (run === queue.current) setAudioNotice('Tap Read to me to play the story.');
            resolve();
          });
        });
      }
    } finally {
      if (run === queue.current) setReading(false);
    }
  }
  function read(open: boolean) {
    stopReading();
    void playClips(open ? text.audio.open : text.audio.closed);
  }
  function toggle() {
    if (Date.now() < ignoreTapUntil.current) return;
    stopReading();
    setOpen(!isOpen);
    if (!isOpen && automatic) void playClips(text.audio.open);
  }
  function show(nextIndex: number) {
    stopReading();
    setOpen(false);
    setIndex(nextIndex);
  }
  function next() {
    if (last && !isOpen) toggle();
    else show(last ? 0 : index + 1);
  }
  function back() { if (index > 0) show(index - 1); }
  function selectLanguage(language: Story) {
    options.current?.hidePopover();
    if (language.lang === lang.lang) return;
    localStorage.setItem('book-lang', language.lang);
    setLangCode(language.lang);
    show(index);
  }
  useEffect(() => {
    function keydown(event: KeyboardEvent) {
      if (event.altKey || event.ctrlKey || event.metaKey || sheet.current?.open || options.current?.matches(':popover-open')) return;
      if (event.key === 'ArrowRight') { event.preventDefault(); next(); }
      if (event.key === 'ArrowLeft') { event.preventDefault(); back(); }
      if (event.key === 'Escape') stopReading();
    }
    document.addEventListener('keydown', keydown);
    return () => document.removeEventListener('keydown', keydown);
  });

  return <div className="book-app" data-page={text.id}>
    <h1 className="sr-only">{lang.title}</h1>
    <div className="meadow" aria-hidden="true" style={{ backgroundImage: `url("${meadow}")` }} />
    <button className="control options-toggle" popoverTarget="options" aria-label="Book options">•••</button>
    <div id="options" ref={options} popover="auto">
      <div className="languages" role="group" aria-label="Language">
        {languages.map(language => <button key={language.lang} lang={language.lang} aria-pressed={lang.lang === language.lang} onClick={() => selectLanguage(language)}>{language.name}</button>)}
      </div>
      <label><input type="checkbox" checked={automatic} onChange={event => {
        const enabled = event.target.checked;
        localStorage.setItem('book-auto', String(enabled));
        setAutomatic(enabled);
        if (!enabled) stopReading();
      }} />Automatic narration</label>
      <button onClick={() => {
        options.current?.hidePopover();
        stopReading();
        sheet.current?.showModal();
      }}><Icon name="book" />Read text</button>
      {isOpen && <button onClick={() => { options.current?.hidePopover(); toggle(); }}>
        <Icon name="again" />{ui('again')}</button>}
    </div>
    <dialog ref={sheet} aria-labelledby="reading-title">
      <form method="dialog"><button className="control" aria-label="Close">×</button></form>
      <h2 id="reading-title">{lang.title}</h2>
      {text.closed.value.map((line, i) => <p key={i}>{line}</p>)}
      {isOpen && <>
        {text.open.value.map((line, i) => <p key={i}>{line}</p>)}
        <p>{text.sound.value}</p>
        {text.ask.value && <p>{text.ask.value}</p>}
        {text.reply.value && <p>{text.reply.value}</p>}
        {last && <strong>{ui('theEnd')}</strong>}
      </>}
    </dialog>
    <main id="stage" className="book-shell"
      onTouchStart={event => { const touch = event.touches[0]; touchStart.current = touch ? { x: touch.clientX, y: touch.clientY } : null; }}
      onTouchEnd={event => {
        const start = touchStart.current; touchStart.current = null;
        const touch = event.changedTouches[0];
        if (!start || !touch) return;
        const dx = touch.clientX - start.x, dy = touch.clientY - start.y;
        if (Math.abs(dx) < 75 || Math.abs(dx) < Math.abs(dy) * 1.5) return;
        if (dx < 0) next(); else back();
        ignoreTapUntil.current = Date.now() + 350;
      }}>
      <BookPage key={`${lang.lang}-${text.id}`} text={text} lift={ui('lift')} tap={ui('tap')}
        ending={last ? ui('theEnd') : ''} isOpen={isOpen} onToggle={toggle}
        onSound={src => {
          if (Date.now() < ignoreTapUntil.current) return;
          stopReading();
          void playClips([src]);
        }} />
    </main>
    <footer className="reading-controls" aria-label="Reading controls">
      <button id="back" className="control arrow" disabled={index === 0} aria-label={ui('back')} onClick={back}><Icon name="back" /></button>
      <nav className="page-dots" aria-label="Story pages">
        {pageIds.map((id, pageIndex) => <button key={id} aria-label={lang.lang === 'en' ? `Page ${pageIndex + 1}: ${scenes.pages[id].label}` : `${pageIndex + 1} / ${pageIds.length}`}
          aria-current={index === pageIndex ? 'page' : undefined} onClick={() => show(pageIndex)}><i /></button>)}
      </nav>
      <button id="read" className="control" aria-label={isReading ? (lang.lang === 'en' ? 'Stop reading' : 'Kwụsị') : ui('read')}
        onClick={() => isReading ? stopReading() : read(isOpen)}><Icon name={isReading ? 'stop' : 'sound'} /></button>
      <button id="next" className="control arrow" aria-label={ui(restart ? 'restart' : 'next')} onClick={next}><Icon name={restart ? 'restart' : 'next'} /></button>
      <p className="book-hint" role="status">{audioNotice}</p>
    </footer>
    <div className="rotate" role="alert">
      <svg viewBox="0 0 100 100" aria-hidden="true"><rect x="25" y="13" width="50" height="74" rx="8" transform="rotate(30 50 50)" /><path d="M25 7Q5 17 9 42M8 33L9 43L19 39" fill="none" /></svg>
      <h2>Turn your screen to play</h2><p>The hiding places are waiting.<br />Hold your phone sideways to see the whole picture.</p>
    </div>
  </div>;
}
