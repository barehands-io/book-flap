// Web adapter for the portable book package. JSON contains no CSS or framework code.
import manifest from '../book/manifest.json';
import bush from '../book/scenes/scene-bush-morning.json';
import tree from '../book/scenes/scene-mango-tree-midday.json';
import grass from '../book/scenes/scene-tall-grass-afternoon.json';
import basket from '../book/scenes/scene-basket-sunset.json';
import coop from '../book/scenes/scene-chicken-coop-night.json';
import { requireAssetUrl } from './bookAssets';
import type { StoryPage } from './types';

export type Rect = readonly [x: number, y: number, width: number, height: number];
export interface PaintedScene {
  src: string;
  igSrc?: string;
  canvas: readonly [number, number];
  closed: Rect;
  open: Rect;
  hitClosed: Rect;
  hitOpen: Rect;
  answer: Rect;
  clip: string;
  origin: string;
  door?: boolean;
  night?: boolean;
  time: string;
  label: string;
  alt: string;
  sound: string;
  sound2?: string;
}
interface SharedScene {
  storyPageId: StoryPage['id'];
  night: boolean;
  labels: { en: { title: string; time: string; revealDescription: string } };
  rendering: {
    panelAssetId: string;
    languagePanelVariants: Record<string, string>;
    sourceCanvas: { width: number; height: number };
    panels: { closed: number[]; open: number[] };
  };
  layout: { closedHotspot: number[]; openHotspot: number[]; answerBounds: number[] };
  flap: { hinge: { point: number[] }; motion: { kind: string }; prototypeClipPolygon: number[][] };
  audio: { primaryEffectId: string; secondaryEffectId?: string };
}
const percent = (value: number) => Math.round(value * 100_000_000) / 1_000_000;
const percentRect = (rect: number[]) => rect.map(percent) as unknown as Rect;
const sources = [bush, tree, grass, basket, coop] as SharedScene[];

function adapt(scene: SharedScene): PaintedScene {
  const variant = scene.rendering.languagePanelVariants.ig;
  return {
    src: requireAssetUrl(scene.rendering.panelAssetId),
    ...(variant ? { igSrc: requireAssetUrl(variant) } : {}),
    canvas: [scene.rendering.sourceCanvas.width, scene.rendering.sourceCanvas.height],
    closed: scene.rendering.panels.closed as unknown as Rect,
    open: scene.rendering.panels.open as unknown as Rect,
    hitClosed: percentRect(scene.layout.closedHotspot),
    hitOpen: percentRect(scene.layout.openHotspot),
    answer: percentRect(scene.layout.answerBounds),
    clip: `polygon(${scene.flap.prototypeClipPolygon.map(point => point.map(value => `${percent(value)}%`).join(' ')).join(', ')})`,
    origin: scene.flap.hinge.point.map(value => `${percent(value)}%`).join(' '),
    door: scene.flap.motion.kind === 'swing-left', night: scene.night,
    time: scene.labels.en.time, label: scene.labels.en.title, alt: scene.labels.en.revealDescription,
    sound: requireAssetUrl(scene.audio.primaryEffectId),
    ...(scene.audio.secondaryEffectId ? { sound2: requireAssetUrl(scene.audio.secondaryEffectId) } : {}),
  };
}
export const pageIds = manifest.scenes.map(scene => scene.storyPageId as StoryPage['id']);
const pages = Object.fromEntries(sources.map(scene => [scene.storyPageId, adapt(scene)])) as Record<StoryPage['id'], PaintedScene>;
export default { pages };
