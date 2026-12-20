import fs from 'node:fs/promises';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
import { validateBook, safePath } from './book-library.mjs';
export async function bundleBook() {
  const book=await validateBook();
  const destination=path.join(book.root,'output/book-bundle');
  const write=async(file,data)=>{const target=safePath(destination,file);await fs.mkdir(path.dirname(target),{recursive:true});await fs.writeFile(target,JSON.stringify(data,null,2)+'\n');};
  for (const asset of book.runtimeAssets) {
    const target=safePath(destination,asset.bundlePath);
    await fs.mkdir(path.dirname(target),{recursive:true});
    await fs.copyFile(safePath(book.bookRoot,asset.sourcePath),target);
  }
  const {vectorProduction,...manifest}=book.manifest;
  await write('manifest.json',{...manifest,pathBase:'bundle-root',vectorProduction:{status:vectorProduction.status,approvedVectorCount:book.approvedVectors.length}});
  await write('assets/catalog.json',{schemaVersion:1,id:book.catalog.id,pathBase:'bundle-root',assets:book.catalog.assets.map(asset=>({id:asset.id,type:asset.type,format:asset.format,status:asset.status,available:book.runtimeAssets.includes(asset),path:book.runtimeAssets.includes(asset)?asset.bundlePath:null}))});
  for(const scene of book.scenes) await write(`scenes/${scene.id}.json`,scene);
  for(const locale of book.locales) await write(`locales/${locale.lang}.json`,locale);
  await fs.writeFile(path.join(destination,'README.md'),'# Where Is the Hen? — portable content bundle\n\nStart at manifest.json. Paths in the asset catalog are relative to this folder. Scene layout uses normalized top-left coordinates; sprite crops use image pixels. Locale files contain text and declarative audio steps.\n\nThe current renderer uses painted raster panels. Planned vector assets have available=false and path=null. No native vector exports are claimed.\n');
  console.log(`Created output/book-bundle: ${book.runtimeAssets.length} media files, ${book.scenes.length} scenes, ${book.locales.length} locales.`);
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  bundleBook().catch(error => {
    console.error(`Book bundle error: ${error.message}`);
    process.exitCode = 1;
  });
}
