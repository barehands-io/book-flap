// Web adapter for the portable book package. JSON contains no CSS or framework code.
import manifest from '../../../output/book-bundle/manifest.json';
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
  animal?: Rect;
  chicks: Rect[];
  animalSounds: Record<string, string>;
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
  layout: { closedHotspot: number[]; openHotspot: number[]; answerBounds: number[];
    animalHotspot?: number[]; chickHotspots?: number[][] };
  flap: { hinge: { point: number[] }; motion: { kind: string }; prototypeClipPolygon: number[][] };
  audio: { primaryEffectId: string; secondaryEffectId?: string; languagePrimaryEffectIds?: Record<string, string> };
}
const percent = (value: number) => Math.round(value * 100_000_000) / 1_000_000;
const percentRect = (rect: number[]) => rect.map(percent) as unknown as Rect;
const sceneFiles = import.meta.glob<SharedScene>('../../../output/book-bundle/scenes/*.json', {
  eager: true, import: 'default',
});
const sources = manifest.scenes.map(entry => {
  const scene = sceneFiles[`../../../output/book-bundle/${entry.file}`];
  if (!scene || scene.storyPageId !== entry.storyPageId) throw new Error(`Invalid scene: ${entry.file}`);
  return scene;
});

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
    ...(scene.layout.animalHotspot ? { animal: percentRect(scene.layout.animalHotspot) } : {}),
    chicks: (scene.layout.chickHotspots ?? []).map(percentRect),
    animalSounds: Object.fromEntries(Object.entries(scene.audio.languagePrimaryEffectIds ?? {})
      .map(([lang, id]) => [lang, requireAssetUrl(id)])),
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
