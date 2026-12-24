// bundle linkedom, the DOM the terminal version runs the game's windows on, into electron/tty/linkedom.mjs
// (its one dependency, committed like three.global.js). usage: node tools/build-linkedom.mjs
import * as esbuild from 'esbuild';
import { readFileSync, statSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join, resolve } from 'node:path';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const OUT = join(ROOT, 'electron/tty/linkedom.mjs');
const LICENSE = readFileSync(join(ROOT, 'tools/node_modules/linkedom/LICENSE'), 'utf8').trim();

await esbuild.build({
  // prepareMatch compiles a selector once: Element.matches parses it again on every call
  stdin: {
    contents: "export { parseHTML } from 'linkedom'; export { prepareMatch } from './node_modules/linkedom/esm/shared/matches.js';",
    resolveDir: join(ROOT, 'tools'),
  },
  bundle: true,
  minify: true,
  format: 'esm',
  platform: 'node',
  // canvas is linkedom's optional native peer; it falls back to its own shim
  external: ['canvas'],
  banner: { js: '/*! linkedom\n' + LICENSE + '\n*/' },
  outfile: OUT,
});
console.log('linkedom.mjs rebuilt: ' + Math.round(statSync(OUT).size / 1024) + 'KB');
