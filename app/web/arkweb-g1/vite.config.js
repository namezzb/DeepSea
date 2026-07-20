import { copyFileSync, mkdirSync } from 'node:fs';
import { resolve } from 'node:path';
import { defineConfig } from 'vite';

const output = resolve(import.meta.dirname, '../../entry/src/main/resources/rawfile/g1');

export default defineConfig({
  base: './',
  build: {
    target: 'es2020',
    outDir: output,
    emptyOutDir: true,
    cssCodeSplit: false,
    assetsInlineLimit: 0,
    rollupOptions: {
      output: {
        entryFileNames: 'app.js',
        assetFileNames: (assetInfo) => assetInfo.name?.endsWith('.css') ? 'app.css' : 'assets/[name][extname]'
      }
    }
  },
  plugins: [{
    name: 'copy-basis-transcoder',
    closeBundle() {
      const basisSource = resolve(import.meta.dirname, 'node_modules/three/examples/jsm/libs/basis');
      const basisTarget = resolve(output, 'assets/ktx2');
      mkdirSync(basisTarget, { recursive: true });
      copyFileSync(resolve(basisSource, 'basis_transcoder.js'), resolve(basisTarget, 'basis_transcoder.js'));
      copyFileSync(resolve(basisSource, 'basis_transcoder.wasm'), resolve(basisTarget, 'basis_transcoder.wasm'));
    }
  }]
});
