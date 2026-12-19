// Builds every page of the book from the story files and the scene file.
import en from './story-en';
import ijaw from './story-ijaw';
import scenes from './scenes';
import type { Piece, Story, StoryPage } from './types';

const LANGS = [en, ijaw];
function $(id: string) {
  const element = document.getElementById(id);
  if (!element) throw new Error(`Missing element #${id}`);
  return element;
}

function button(id: string) {
  const element = $(id);
  if (!(element instanceof HTMLButtonElement)) throw new Error(`Expected button #${id}`);
  return element;
}
const stage = $('stage'), dots = $('dots'), langs = $('langs');
const btnBack = button('back'), btnNext = button('next'), btnRead = button('read'), btnAgain = button('again');

let lang = LANGS.find((l) => l.lang === localStorage.getItem('book-lang')) || en;
let index = 0;
let isOpen = false;
let timers: number[] = [];
function talkEl() {
  const element = stage.querySelector('.talk');
  if (!element) throw new Error('Missing page dialogue');
  return element;
}

// ---------- text helpers ----------

// Text for one page in the current language, falling back to English line by line.
function pageText(i: number) {
  const base = en.pages[i];
  if (!base) throw new RangeError(`Unknown page index ${i}`);
  const own = lang.pages.find((p) => p.id === base.id);
  const pick = <K extends keyof Omit<StoryPage, 'id' | 'audio'>>(key: K) => {
    const v = own?.[key];
    return v?.length ? { value: v, missing: false } : { value: base[key], missing: lang !== en };
  };
  return {
    id: base.id,
    closed: pick('closed'), open: pick('open'), sound: pick('sound'),
    ask: pick('ask'), reply: pick('reply'), audio: own?.audio || base.audio || {},
  };
}
type PageText = ReturnType<typeof pageText>;
const ui = (key: keyof Story['ui']) => lang.ui[key] || en.ui[key];
const lines = (v: string[]) => v.filter(Boolean);
const esc = (s: string) => s.replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c] ?? c));
const mark = (field: { missing: boolean }) => (field.missing ? ' class="missing" title="Not translated yet"' : '');

// ---------- read aloud ----------

let player: HTMLAudioElement | undefined;
function say(text: string, file?: string) {
  speechSynthesis?.cancel();
  player?.pause();
  if (file) { player = new Audio(file); player.play().catch(() => {}); return; }
  if (!lang.speechLang || !window.speechSynthesis || !text) return;
  const u = new SpeechSynthesisUtterance(text);
  u.lang = lang.speechLang; u.rate = 0.85; u.pitch = 1.15;
  speechSynthesis.speak(u);
}
const closedSpeech = (t: PageText) => lines(t.closed.value).join(' ');
const openSpeech = (t: PageText) => [...lines(t.open.value), t.sound.value, t.ask.value, t.reply.value,
  index === en.pages.length - 1 ? ui('theEnd') : ''].filter(Boolean).join(' ');

// ---------- building a page ----------

function pieceHTML(p: Piece, cls: string) {
  const style = `left:${p.left}%;bottom:${p.bottom}%;width:${p.width}%;` +
    (p.tint ? `filter:${p.tint};` : '') +
    (p.reveal ? `--rx:${p.reveal.x}%;--ry:${p.reveal.y}%;` : '');
  if (p.front) cls += ' front';
  if ('src' in p) return `<img class="${cls}" src="${p.src}" alt="${esc(p.alt)}" style="${style}">`;
  return `<div class="${cls} placeholder" style="${style}" role="img" aria-label="${esc(p.label)}">
    <span>${p.emoji}</span><small>${esc(p.label)}</small></div>`;
}

const CLOUD = 'M20 370 V250 a42 42 0 0 1 0-80 a43 43 0 0 1 45-70 a53 53 0 0 1 85-60 a52 52 0 0 1 100 0 a53 53 0 0 1 85 60 a43 43 0 0 1 45 70 a42 42 0 0 1 0 80 V370 Z';

function buildPage(i: number) {
  const t = pageText(i);
  const scene = scenes.pages[t.id];
  const [first, ...rest] = lines(t.closed.value);
  const [lead, ...more] = lines(t.open.value);
  const last = i === en.pages.length - 1;

  return `
  <div class="book${last ? ' last' : ''}">
    <div class="page">
      <img class="bg" src="${scenes.background}" alt="">
      <p class="ask"${mark(t.closed)}>${esc(first || '')}${rest.map((l) => `<small>${esc(l)}</small>`).join('')}</p>
      ${pieceHTML(scene.animal, 'animal')}
      ${pieceHTML(scene.spot, 'spot')}
      <p class="talk" aria-live="polite"></p>
      <div class="pop" aria-hidden="true"><i></i><i></i><i></i></div>
    </div>
    <div class="under"></div>
    <button class="flap hint" id="flap" aria-label="${esc(ui('lift'))}">
      <div class="face front">
        <svg viewBox="0 0 400 370" preserveAspectRatio="none" aria-hidden="true"><path d="${CLOUD}" fill="var(--flap)" stroke="var(--flap-edge)" stroke-width="4"/></svg>
        <b>${esc(ui('lift'))}</b><span>${esc(ui('tap'))}</span>
      </div>
      <div class="face back">
        <svg viewBox="0 0 400 370" preserveAspectRatio="none" aria-hidden="true"><path d="${CLOUD}" fill="var(--flap)" stroke="var(--flap-edge)" stroke-width="4"/></svg>
        <span${mark(t.open)}>${esc(lead || '')}</span>
        ${more.map((l) => `<b${mark(t.open)}>${esc(l)}</b>`).join('')}
        <em${mark(t.sound)}>${esc(t.sound.value || '')}</em>
      </div>
    </button>
  </div>`;
}

// ---------- state ----------

function clearTimers() { timers.forEach(clearTimeout); timers = []; }

function show(i: number, dir = 0) {
  clearTimers();
  speechSynthesis?.cancel();
  index = Math.max(0, Math.min(en.pages.length - 1, i));
  isOpen = false;
  stage.classList.remove('open');
  stage.innerHTML = buildPage(index);
  stage.classList.remove('turn-next', 'turn-back');
  if (dir) { void stage.offsetWidth; stage.classList.add(dir > 0 ? 'turn-next' : 'turn-back'); }
  $('flap').addEventListener('click', () => (isOpen ? close() : open()));
  btnAgain.hidden = true;
  btnBack.disabled = index === 0;
  btnNext.disabled = false;
  btnNext.textContent = '▶';
  btnNext.setAttribute('aria-label', ui('next'));
  btnBack.setAttribute('aria-label', ui('back'));
  btnRead.textContent = ui('read');
  btnAgain.textContent = ui('again');
  dots.innerHTML = en.pages.map((_, n) => `<i class="${n === index ? 'on' : ''}"></i>`).join('');
  document.documentElement.lang = lang.lang === 'en' ? 'en' : 'ijo';
}

function open() {
  if (isOpen) return;
  isOpen = true;
  const t = pageText(index);
  stage.classList.add('open');
  btnAgain.hidden = false;
  timers.push(setTimeout(() => stage.querySelector('.animal')?.classList.add('bob'), 1300));
  timers.push(setTimeout(() => {
    const end = index === en.pages.length - 1 ? `<span class="end">${esc(ui('theEnd'))}</span>` : '';
    talkEl().innerHTML = [t.ask, t.reply].filter((f) => f.value)
      .map((f) => `<span${mark(f)}>${esc(f.value)}</span>`).join('') + end;
  }, 1200));
  if (index === en.pages.length - 1) {
    btnNext.textContent = '↺';
    btnNext.setAttribute('aria-label', ui('restart'));
  }
  say(openSpeech(t), t.audio.open);
}

function close() {
  clearTimers();
  isOpen = false;
  stage.classList.remove('open');
  stage.querySelector('.animal')?.classList.remove('bob');
  talkEl().innerHTML = '';
  btnAgain.hidden = true;
}

function next() {
  if (index === en.pages.length - 1) { if (isOpen) show(0, 1); else open(); return; }
  show(index + 1, 1);
}

// ---------- controls ----------

btnNext.addEventListener('click', next);
btnBack.addEventListener('click', () => show(index - 1, -1));
btnAgain.addEventListener('click', close);
btnRead.addEventListener('click', () => {
  const t = pageText(index);
  isOpen ? say(openSpeech(t), t.audio.open) : say(closedSpeech(t), t.audio.closed);
});
document.addEventListener('keydown', (e) => {
  if (e.key === 'ArrowRight') next();
  if (e.key === 'ArrowLeft' && index > 0) show(index - 1, -1);
});
let touchX: number | null = null;
stage.addEventListener('touchstart', (e) => { touchX = e.touches[0]?.clientX ?? null; }, { passive: true });
stage.addEventListener('touchend', (e) => {
  const start = touchX;
  touchX = null;
  const touch = e.changedTouches[0];
  if (start === null || !touch) return;
  const dx = touch.clientX - start;
  if (dx < -60) next();
  if (dx > 60 && index > 0) show(index - 1, -1);
});

langs.innerHTML = LANGS.map((l) => `<button data-lang="${l.lang}">${esc(l.name)}</button>`).join('');
const paintLangs = () => langs.querySelectorAll('button')
  .forEach((b) => b.setAttribute('aria-pressed', String(b.dataset.lang === lang.lang)));
langs.addEventListener('click', (e) => {
  if (!(e.target instanceof Element)) return;
  const b = e.target.closest('button'); if (!b) return;
  const selected = LANGS.find((l) => l.lang === b.dataset.lang);
  if (!selected) throw new Error(`Unknown language: ${b.dataset.lang}`);
  lang = selected;
  localStorage.setItem('book-lang', lang.lang);
  paintLangs();
  show(index);
});
paintLangs();
show(0);
