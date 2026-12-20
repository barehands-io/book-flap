// Web URL resolution stays here; the shared catalog contains only stable IDs and file paths.
import catalog from '../book/assets/catalog.json';

const media = import.meta.glob<string>([
  '../book/assets/runtime/**/*.{jpg,jpeg,png,svg,mp3}',
  '../book/assets/source/vector/**/*.svg',
  '../book/assets/source/audio/**/*.mp3',
  '../assets/audio/**/*.mp3',
], { eager: true, query: '?url', import: 'default' });
const byId = new Map(catalog.assets.map(asset => [asset.id, asset]));

export function assetUrl(id: string): string | undefined {
  const asset = byId.get(id);
  return asset?.sourcePath ? media[`../${asset.sourcePath}`] : undefined;
}
export function requireAssetUrl(id: string): string {
  const url = assetUrl(id);
  if (!url) throw new Error(`Required book asset is unavailable: ${id}`);
  return url;
}
