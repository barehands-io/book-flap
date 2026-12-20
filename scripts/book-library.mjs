import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

export const repositoryRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const fail = message => { throw new Error(message); };
const check = (condition, message) => { if (!condition) fail(message); };
const unique = (items, label) => check(new Set(items).size === items.length, `Duplicate ${label}`);
const idPattern = /^[a-z][a-z0-9]*(?:-[a-z0-9]+)*$/;
export const runtimeStatuses = new Set(['approved-raster', 'approved-vector', 'recorded']);
export const readJson = async file => JSON.parse(await fs.readFile(file, 'utf8'));
export function safePath(root, relative) {
  check(typeof relative === 'string' && relative.length > 0 && !path.isAbsolute(relative), `Invalid relative path: ${relative}`);
  check(!relative.split(/[\\/]/).includes('..'), `Parent path segments are not allowed: ${relative}`);
  return path.join(root, relative);
}
function numbers(values, length, label) {
  check(Array.isArray(values) && values.length === length && values.every(Number.isFinite), `Invalid ${label}`);
}
function normalizedRect(values, label) {
  numbers(values, 4, label);
  check(values.every(v => v >= 0 && v <= 1), `${label} must use normalized 0–1 units`);
  check(values[2] > 0 && values[3] > 0 && values[0] + values[2] <= 1.000001 && values[1] + values[3] <= 1.000001, `${label} is outside the scene`);
}
function point(values, label) {
  numbers(values, 2, label);
  check(values.every(v => v >= 0 && v <= 1), `${label} is outside the scene`);
}
const escapeRegExp = text => text.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');

export async function validateBook(root = repositoryRoot) {
  const bookRoot = path.join(root, 'book');
  const manifest = await readJson(path.join(bookRoot, 'manifest.json'));
  check(manifest.schemaVersion === 1, 'Unsupported book schema version');
  const catalog = await readJson(safePath(bookRoot, manifest.assetCatalog));
  check(catalog.schemaVersion === 1 && Array.isArray(catalog.assets), 'Invalid asset catalog');
  check(catalog.pathBase === 'book-root', 'Catalog source paths must be relative to book/');
  unique(catalog.assets.map(a => a.id), 'asset ID');
  unique(catalog.assets.filter(a => a.bundlePath).map(a => a.bundlePath), 'bundle path');
  const byId = new Map(catalog.assets.map(asset => [asset.id, asset]));
  const approvedVectors = [];
  for (const asset of catalog.assets) {
    check(idPattern.test(asset.id), `Invalid asset ID: ${asset.id}`);
    check(['approved-raster','approved-vector','recorded','reference','exploration','planned','draft-vector','needs-recording','deprecated'].includes(asset.status), `Unknown asset status: ${asset.id}`);
    if (asset.authoringPath) safePath(bookRoot, asset.authoringPath);
    if (asset.bundlePath) safePath(bookRoot, asset.bundlePath);
    if (runtimeStatuses.has(asset.status)) check(asset.sourcePath && asset.bundlePath, `Runtime asset lacks a file or bundle path: ${asset.id}`);
    if (asset.sourcePath) {
      const source = safePath(bookRoot, asset.sourcePath);
      const stat = await fs.stat(source).catch(() => fail(`Missing source file: ${asset.id} → ${asset.sourcePath}`));
      check(stat.isFile() && stat.size > 0, `Asset is empty or not a file: ${asset.id}`);
      if (asset.status === 'approved-vector') {
        check(asset.format === 'svg' && path.extname(source) === '.svg', `Approved vector must be SVG: ${asset.id}`);
        const svg = await fs.readFile(source, 'utf8');
        check(/<svg\b[^>]*\bviewBox\s*=/.test(svg), `Vector lacks a viewBox: ${asset.id}`);
        check(!/<(?:[\w-]+:)?(?:image|foreignObject|script|text|filter)\b/i.test(svg), `Vector contains a bitmap, live text, script, or unsupported filter: ${asset.id}`);
        check(!/data:image|https?:\/\/[^"'\s]+\.(?:png|jpe?g|webp)|\bon\w+\s*=/i.test(svg), `Vector has embedded bitmap data, event handlers or remote image references: ${asset.id}`);
        for (const groupId of asset.groupIds ?? []) check(new RegExp(`\\bid=["']${escapeRegExp(groupId)}["']`).test(svg), `Missing vector part ${groupId}: ${asset.id}`);
        approvedVectors.push({asset,svg});
      }
    }
  }
  function assetRef(id, label, required = false) {
    const asset = byId.get(id);
    check(asset, `Unknown asset reference ${id} in ${label}`);
    if (required) check(runtimeStatuses.has(asset.status), `Unavailable runtime asset ${id} in ${label}`);
    return asset;
  }
  check(manifest.vectorProduction.approvedVectorCount === approvedVectors.length, 'Manifest approved-vector count is stale');
  unique(manifest.scenes.map(s => s.id), 'scene ID');
  unique(manifest.scenes.map(s => s.storyPageId), 'story page ID');
  const scenes = [];
  for (const entry of manifest.scenes) {
    const scene = await readJson(safePath(bookRoot, entry.file));
    check(scene.schemaVersion === 1 && scene.id === entry.id && scene.storyPageId === entry.storyPageId, `Scene entry mismatch: ${entry.id}`);
    check(scene.rendering.activeMode === 'painted-panels', `Unsupported active renderer: ${entry.id}`);
    assetRef(scene.rendering.panelAssetId, scene.id, true);
    for (const id of Object.values(scene.rendering.languagePanelVariants)) assetRef(id, scene.id, true);
    const canvas = scene.rendering.sourceCanvas;
    check(canvas.width > 0 && canvas.height > 0, `Invalid source canvas: ${scene.id}`);
    for (const [state, rect] of Object.entries(scene.rendering.panels)) {
      numbers(rect,4,`${scene.id} ${state} crop`);
      check(rect[0] >= 0 && rect[1] >= 0 && rect[2] > 0 && rect[3] > 0 && rect[0]+rect[2] <= canvas.width && rect[1]+rect[3] <= canvas.height, `Crop exceeds image bounds: ${scene.id} ${state}`);
    }
    check(scene.layout.coordinates === 'normalized-top-left', `Unknown coordinates: ${scene.id}`);
    for (const name of ['closedHotspot','openHotspot','answerBounds']) normalizedRect(scene.layout[name], `${scene.id} ${name}`);
    point(scene.flap.hinge.point, `${scene.id} hinge`);
    check(['left','bottom'].includes(scene.flap.hinge.edge), `Unknown hinge edge: ${scene.id}`);
    check(['swing-left','fold-down'].includes(scene.flap.motion.kind) && scene.flap.motion.durationMs > 0, `Invalid flap motion: ${scene.id}`);
    check(scene.flap.prototypeClipPolygon.length >= 3, `Invalid prototype clip: ${scene.id}`);
    for (const p of scene.flap.prototypeClipPolygon) point(p,`${scene.id} clip point`);
    const front = assetRef(scene.flap.frontAssetId, scene.id);
    const back = assetRef(scene.flap.backAssetId, scene.id);
    if (front.status === 'approved-vector' && back.status === 'approved-vector') {
      const outline = async asset => {
        const svg = await fs.readFile(safePath(bookRoot, asset.sourcePath),'utf8');
        const tag = svg.match(/<path\b[^>]*\bid=["']cut-outline["'][^>]*>/)?.[0];
        const d = tag?.match(/\bd=["']([^"']+)["']/)?.[1];
        check(d,`Missing cut-outline path: ${asset.id}`);
        return d.trim().replace(/\s+/g,' ');
      };
      check(await outline(front) === await outline(back), `Flap front/back cut-out mismatch: ${scene.id}`);
    }
    assetRef(scene.audio.primaryEffectId,scene.id,true);
    if (scene.layout.animalHotspot) normalizedRect(scene.layout.animalHotspot, `${scene.id} animal`);
    for (const rect of scene.layout.chickHotspots ?? []) {
      normalizedRect(rect, `${scene.id} chick`);
      check(scene.audio.secondaryEffectId, `Missing chick effect: ${scene.id}`);
    }
    for (const [lang, id] of Object.entries(scene.audio.languagePrimaryEffectIds ?? {})) {
      check(manifest.locales.some(locale => locale.id === lang), `Unknown effect locale: ${lang}`);
      check(assetRef(id, scene.id, true).type === 'sound-effect', `Invalid animal effect: ${id}`);
    }
    if (scene.audio.secondaryEffectId) assetRef(scene.audio.secondaryEffectId,scene.id,true);
    for (const layer of scene.vectorPlan.layers) {
      assetRef(layer.assetId,scene.id);
      if (layer.parentAssetId) assetRef(layer.parentAssetId,scene.id);
      if (layer.placement !== null) normalizedRect(layer.placement,`${scene.id} ${layer.assetId}`);
    }
    for (const group of scene.vectorPlan.countingGroups) {
      assetRef(group.assetId,scene.id);
      check(Number.isInteger(group.count) && group.count > 0, `Invalid counting target: ${scene.id}`);
      if (group.instances !== null) {
        check(group.instances.length === group.count,`Count mismatch: ${scene.id} ${group.assetId}`);
        unique(group.instances.map(item=>item.id),`counting instance ID in ${scene.id}`);
        for (const item of group.instances) normalizedRect(item.bounds,`${scene.id} ${item.id}`);
      }
    }
    scenes.push(scene);
  }
  unique(manifest.locales.map(l=>l.id),'locale ID');
  const locales=[];
  for (const entry of manifest.locales) {
    const locale = await readJson(safePath(bookRoot,entry.file));
    check(locale.schemaVersion===1 && locale.lang===entry.id,`Locale entry mismatch: ${entry.id}`);
    check(locale.pages.length===scenes.length,`Missing locale pages: ${entry.id}`);
    unique(locale.pages.map(p=>p.id),`localized page ID: ${entry.id}`);
    for (const scene of scenes) check(locale.pages.some(p=>p.id===scene.storyPageId),`Missing ${scene.id} in ${entry.id}`);
    for (const page of locale.pages) {
      check(Array.isArray(page.closed) && page.closed.length && Array.isArray(page.open) && page.open.length,`Missing page text: ${entry.id} ${page.id}`);
      for (const steps of Object.values(page.audio??{})) for (const step of steps) {
        if (step.effect) check(['primary','secondary'].includes(step.effect),`Unknown effect alias: ${step.effect}`);
        else if (step.recordingId) {
          const recording=assetRef(step.recordingId,entry.id);
          check(recording.type==='narration' && recording.status!=='deprecated',`Invalid narration: ${step.recordingId}`);
          check(recording.sourcePath || step.fallbackText?.trim(),`Missing recording fallback: ${step.recordingId}`);
        } else check(typeof step.say==='string' && step.say.trim(),`Invalid speech step: ${entry.id}`);
      }
    }
    locales.push(locale);
  }
  const runtimeAssets=catalog.assets.filter(a=>runtimeStatuses.has(a.status));
  return {root,bookRoot,manifest,catalog,scenes,locales,runtimeAssets,approvedVectors};
}
