// Web URL resolution stays here; the shared catalog contains only stable IDs and file paths.
import catalog from '../../../output/book-bundle/assets/catalog.json';

const media = import.meta.glob<string>([
  '../../../output/book-bundle/images/**/*.{jpg,jpeg,png,svg}',
  '../../../output/book-bundle/vectors/**/*.svg',
  '../../../output/book-bundle/audio/**/*.mp3',
], { eager: true, query: '?url', import: 'default' });
const byId = new Map(catalog.assets.map(asset => [asset.id, asset]));

export function assetUrl(id: string): string | undefined {
  const asset = byId.get(id);
  return asset?.available && asset.path ? media[`../../../output/book-bundle/${asset.path}`] : undefined;
}
export function requireAssetUrl(id: string): string {
  const url = assetUrl(id);
  if (!url) throw new Error(`Required book asset is unavailable: ${id}`);
  return url;
}
