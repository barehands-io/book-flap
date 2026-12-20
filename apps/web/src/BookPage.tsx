import { useEffect, useState, type CSSProperties } from 'react';
import scenes, { type PaintedScene, type Rect } from './paintedScenes';
import type { PageText } from './story';
import './BookPage.css';

function rectStyle([left, top, width, height]: Rect): CSSProperties {
  return { left: `${left}%`, top: `${top}%`, width: `${width}%`, height: `${height}%` };
}

function Picture({ scene, crop, src, className }: { scene: PaintedScene; crop: Rect; src: string; className: string }) {
  return <svg className={className} viewBox={crop.join(' ')} preserveAspectRatio="none" aria-hidden="true" focusable="false">
    <image href={src} width={scene.canvas[0]} height={scene.canvas[1]} />
  </svg>;
}

interface Props {
  text: PageText;
  lift: string;
  tap: string;
  ending: string;
  isOpen: boolean;
  onToggle: () => void;
  onSound: (src: string) => void;
}

export default function BookPage({ text, lift, tap, ending, isOpen, onToggle, onSound }: Props) {
  const scene = scenes.pages[text.id];
  const src = text.lang === 'ig' && scene.igSrc ? scene.igSrc : scene.src;
  const [first, ...rest] = text.closed.value.filter(Boolean);
  const [lead, ...answer] = text.open.value.filter(Boolean);
  const [showEnding, setShowEnding] = useState(false);

  useEffect(() => {
    if (!isOpen) { setShowEnding(false); return; }
    const timer = window.setTimeout(() => setShowEnding(true), 1100);
    return () => window.clearTimeout(timer);
  }, [isOpen]);

  return <>
    <svg className="backdrop" viewBox={`0 0 ${scene.closed[2]} ${scene.closed[3]}`} preserveAspectRatio="xMidYMid slice" aria-hidden="true">
      <image href={src} x={-scene.closed[0]} y={-scene.closed[1]} width={scene.canvas[0]} height={scene.canvas[1]} />
    </svg>
    <section
    className={`storybook scene-${text.id}${scene.night ? ' night' : ''}${scene.door ? ' door' : ''}${isOpen ? ' is-open' : ''}`}
    aria-label={text.lang === 'en' ? scene.label : text.closed.value.join(' ')}>
    <Picture scene={scene} crop={scene.open} src={src} className="painted-picture picture-open" />
    <Picture scene={scene} crop={scene.closed} src={src} className="painted-picture picture-closed" />
    <div className="paper-motion" style={{ clipPath: scene.clip, transformOrigin: scene.origin }} aria-hidden="true">
      <Picture scene={scene} crop={scene.closed} src={src} className="painted-picture" />
    </div>
    <div className="story-question">
      <p>{first}</p>
      {rest.map((line, i) => <p className="question-detail" key={i}>{line}</p>)}
    </div>
    <button id="flap" className="flap-target" style={rectStyle(isOpen ? scene.hitOpen : scene.hitClosed)}
      aria-label={isOpen ? (text.lang === 'ig' ? 'Mechie mkpuchi ahụ' : 'Close the flap') : `${lift} ${tap}`}
      aria-expanded={isOpen} aria-controls="answer" onClick={onToggle}>
      {!isOpen && <span className="tap-cue" aria-hidden="true"><svg viewBox="0 0 24 24"><path d="M12 4v15M6 13l6 6 6-6" /></svg></span>}
    </button>
    {isOpen && scene.animal && <button type="button" className="flap-target animal-sound"
      style={rectStyle(scene.animal)} aria-label={text.sound.value}
      onClick={() => onSound(scene.animalSounds[text.lang] ?? scene.sound)} />}
    {isOpen && scene.chicks.map((bounds, index) => <button key={index} type="button"
      className="flap-target chick-sound" style={rectStyle(bounds)} aria-label={text.reply.value}
      onClick={() => onSound('sound2')} />)}
    <div id="answer" className="story-answer" style={rectStyle(scene.answer)} aria-hidden={!isOpen}>
      <p className={text.open.missing ? 'answer-lead missing' : 'answer-lead'}>{lead}</p>
      {answer.map((line, i) => <p className={text.open.missing ? 'answer-name missing' : 'answer-name'} key={i}>{line}</p>)}
      <p className="answer-sound">{text.sound.value}</p>
    </div>
    {ending && <div className={`story-ending${isOpen && showEnding ? ' visible' : ''}`} aria-hidden={!isOpen || !showEnding}>
      {text.ask.value && <p>{text.ask.value}</p>}
      <p>{text.reply.value}</p><p className="the-end">{ending}</p>
    </div>}
    <p className="sr-only" role="status" aria-live="polite" aria-atomic="true">
      {isOpen ? [...text.open.value, text.sound.value, ...(showEnding && ending ? [text.ask.value, text.reply.value, ending] : [])].join(' ') : ''}
    </p>
    </section>
  </>;
}
