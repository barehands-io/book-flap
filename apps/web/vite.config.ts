import { fileURLToPath } from 'node:url';
import { defineConfig, normalizePath } from 'vite';
import react from '@vitejs/plugin-react';
import { bundleBook } from '../../scripts/bundle-book.mjs';

const repo = fileURLToPath(new URL('../../', import.meta.url));
const book = normalizePath(`${repo}book/`);

export default defineConfig({
  build: { outDir: '../../dist', emptyOutDir: true },
  server: { fs: { allow: [repo] } },
  plugins: [
    react(),
    {
      name: 'shared-book',
      async configureServer(server) {
        await bundleBook();
        server.watcher.add(book);
        server.middlewares.use((req, _res, next) => {
          if (req.url?.startsWith('/output/design/')) {
            req.url = `/@fs/${normalizePath(repo)}${req.url.slice(1)}`;
          }
          next();
        });
      },
      async handleHotUpdate({ file }) {
        if (normalizePath(file).startsWith(book)) await bundleBook();
      },
    },
  ],
});
