import { validateBook } from './book-library.mjs';
try {
  const book = await validateBook();
  console.log(`Book library valid: ${book.scenes.length} scenes, ${book.locales.length} locales, ${book.runtimeAssets.length} available runtime assets.`);
  console.log(`Vector status: ${book.approvedVectors.length} approved; ${book.catalog.assets.filter(a=>a.status==='planned').length} redraws planned.`);
} catch (error) {
  console.error(`Book library error: ${error.message}`);
  process.exitCode = 1;
}
