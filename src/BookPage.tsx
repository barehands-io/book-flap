import { useEffect, useState } from 'react';
import scenes from './scenes';
import type { PageText } from './story';
import type { Piece } from './types';
import './BookPage.css';
import './artwork.css';
import './flap.css';

function Artwork({ piece, className }: { piece: Piece; className: string }) {
  const style = {
    left: `${piece.left}%`, bottom: `${piece.bottom}%`, width: `${piece.width}%`,
    filter: piece.tint,
    ...(piece.reveal && { '--rx': `${piece.reveal.x}%`, '--ry': `${piece.reveal.y}%` }),
  };
  const classes = piece.front ? `${className} front` : className;
  if ('src' in piece) {
    return <img className={classes} src={piece.src} alt={piece.alt} style={style} />;
  }
  return (
    <div className={`${classes} placeholder`} style={style} role="img" aria-label={piece.label}>
      <span>{piece.emoji}</span><small>{piece.label}</small>
    </div>
  );
}

// The flap's scalloped cloud outline (400 x 370 box), with a flat hinge edge along the bottom.
const SHAPE = 'M18 370 A46.48 46.48 0 0 1 6 296 A49.13 49.13 0 0 1 20 218 A46.61 46.61 0 0 1 56 152 A44.79 44.79 0 0 1 104 98 A41.44 41.44 0 0 1 156 56 A54.56 54.56 0 0 1 244 56 A41.44 41.44 0 0 1 296 98 A44.79 44.79 0 0 1 344 152 A46.61 46.61 0 0 1 380 218 A49.13 49.13 0 0 1 394 296 A46.48 46.48 0 0 1 382 370 Z';

function Cloud() {
  return (
    <svg viewBox="0 0 400 370" preserveAspectRatio="none" aria-hidden="true">
      <path fill="var(--flap)" stroke="var(--flap-edge)" strokeWidth="3" vectorEffect="non-scaling-stroke" d={SHAPE} />
    </svg>
  );
}

function mark(field: { missing: boolean }, base = '') {
  return field.missing
    ? { className: `${base} missing`.trim(), title: 'Not translated yet' }
    : { className: base };
}

interface BookPageProps {
  text: PageText;
  lift: string;
  tap: string;
  ending: string;
  isOpen: boolean;
  onToggle: () => void;
}

export default function BookPage({ text, lift, tap, ending, isOpen, onToggle }: BookPageProps) {
  const scene = scenes.pages[text.id];
  const [first, ...rest] = text.closed.value.filter(Boolean);
  const [lead, ...more] = text.open.value.filter(Boolean);
  const [talk, setTalk] = useState(false);
  const [bob, setBob] = useState(false);

  useEffect(() => {
    if (!isOpen) return;
    const dialogue = window.setTimeout(() => setTalk(true), 1200);
    const animation = window.setTimeout(() => setBob(true), 1300);
    return () => {
      clearTimeout(dialogue);
      clearTimeout(animation);
      setTalk(false);
      setBob(false);
    };
  }, [isOpen]);

  return (
    <div className={ending ? 'book last' : 'book'}>
      <div className="page">
        <img className="bg" src={scenes.background} alt="" />
        <p {...mark(text.closed, 'ask')}>
          {first}{rest.map((line, i) => <small key={i}>{line}</small>)}
        </p>
        <Artwork piece={scene.animal} className={bob ? 'animal bob' : 'animal'} />
        <Artwork piece={scene.spot} className="spot" />
        {'chicks' in scene && <Artwork piece={scene.chicks} className={bob ? 'animal bob' : 'animal'} />}
        <p className="talk" aria-live="polite">
          {isOpen && talk && <>
            {text.ask.value && <span {...mark(text.ask)}>{text.ask.value}</span>}
            {text.reply.value && <span {...mark(text.reply)}>{text.reply.value}</span>}
            {ending && <span className="end">{ending}</span>}
          </>}
        </p>
        <div className="pop" aria-hidden="true"><i /><i /><i /></div>
      </div>
      <div className="under" />
      <button className="flap hint" id="flap" aria-label={lift} onClick={onToggle}>
        <div className="face front">
          <Cloud /><b>{lift}</b><span>{tap}</span>
        </div>
        <div className="face back">
          <Cloud />
          <span {...mark(text.open)}>{lead}</span>
          {more.map((line, i) => <b key={i} {...mark(text.open)}>{line}</b>)}
          <em {...mark(text.sound)}>{text.sound.value}</em>
        </div>
      </button>
    </div>
  );
}
