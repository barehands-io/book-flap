import { useEffect, useState } from 'react';
import scenes from './scenes';
import type { PageText } from './story';
import type { Piece } from './types';
import './BookPage.css';
import './artwork.css';
import './flap.css';

function Artwork({ piece, className, decorative = false }: { piece: Piece; className: string; decorative?: boolean }) {
  const style = {
    left: `${piece.left}%`, bottom: `${piece.bottom}%`, width: `${piece.width}%`,
    filter: piece.tint,
    ...(piece.reveal && { '--rx': `${piece.reveal.x}%`, '--ry': `${piece.reveal.y}%` }),
  };
  const classes = [className, piece.front && 'front', piece.hideUntilOpen && 'hidden-until-open'].filter(Boolean).join(' ');
  if ('src' in piece) {
    return <img className={classes} src={piece.src} alt={decorative ? '' : piece.alt} aria-hidden={decorative || undefined} style={style} />;
  }
  return (
    <div className={`${classes} placeholder`} style={style} role="img" aria-label={piece.label}>
      <span>{piece.emoji}</span><small>{piece.label}</small>
    </div>
  );
}

// The flap is the hiding spot itself, like a die-cut flap in a board book: the bush (or tree,
// basket...) is printed on the front, so closed it is just part of the picture. Its hinge is on
// the left edge; it swings open to the left and shows a plain back in the same outline, with the
// answer on it. Behind it, the background carries on and the animal stands there.
function spotStyle(piece: Piece, ratio?: number) {
  return {
    left: `${piece.left}%`, bottom: `${piece.bottom}%`, width: `${piece.width}%`,
    ...(ratio && { aspectRatio: String(ratio) }),
  };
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
  const animal = scene.animalByLanguage?.[text.lang] ?? scene.animal;
  const [first, ...rest] = text.closed.value.filter(Boolean);
  const [lead, ...more] = text.open.value.filter(Boolean);
  const [talk, setTalk] = useState(false);
  const [bob, setBob] = useState(false);
  const spot = scene.spot;
  const flap = scene;
  const [ratio, setRatio] = useState<number>();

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
    <>
      {/* The words sit top left (landscape) or across the top (portrait), clear of the flap corner. */}
      <div className="words">
        <p {...mark(text.closed, 'ask')}>
          {first}{rest.map((line, i) => <small key={i}>{line}</small>)}
        </p>
        <p className="talk" aria-live="polite">
          {isOpen && talk && <>
            {text.ask.value && <span {...mark(text.ask)}>{text.ask.value}</span>}
            {text.reply.value && <span {...mark(text.reply)}>{text.reply.value}</span>}
            {ending && <span className="end">{ending}</span>}
          </>}
        </p>
      </div>
      {/* The flap corner: always bottom right. Inside, positions are still in page percentages. */}
      <div className="corner">
        <div className={`book scene-${text.id}${ending ? ' last' : ''}`}>
          <div className="page">
            <Artwork piece={scene.ground} className="ground" decorative />
            {scene.frame && <Artwork piece={scene.frame} className="scenery" />}
            <Artwork piece={animal} className={bob ? 'animal bob' : 'animal'} decorative={!isOpen} />
            {scene.clue && <Artwork piece={scene.clue} className="clue" decorative />}
          </div>
          <button className="flap hint" id="flap" aria-label={`${lift} ${tap}`} aria-expanded={isOpen} onClick={onToggle}
            style={{ ...spotStyle(spot, ratio), '--back': flap.backColor ?? '#fbecb0' } as React.CSSProperties}>
            <div className="face front" aria-hidden={isOpen}>
              <img src={spot.src} alt={spot.alt}
                onLoad={e => setRatio(e.currentTarget.naturalWidth / e.currentTarget.naturalHeight)} />
              <i className="tab" style={{ top: flap.tabTop }} aria-hidden="true" />
            </div>
            <div className="face back" aria-hidden={!isOpen}>
              {flap.back && <div className="shape" style={{ '--mask': `url("${flap.back}")` } as React.CSSProperties} />}
              <div className="lines" style={{ paddingBottom: flap.textLift }}>
                <span {...mark(text.open)}>{lead}</span>
                {more.map((line, i) => <b key={i} {...mark(text.open)}>{line}</b>)}
                <em {...mark(text.sound)}>{text.sound.value}</em>
              </div>
            </div>
          </button>
        </div>
      </div>
    </>
  );
}
