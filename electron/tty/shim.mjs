// the browser pieces the game's bundle needs under plain node, shared by the terminal version (main.mjs) and
// the headless tests (tools/test.mjs): the bottomless stub and the mod:// loader
import { register } from 'node:module';
import { existsSync, readFileSync } from 'node:fs';
import { resolve } from 'node:path';

// returns itself for any property, call or construction; `then` answers with a function that never
// calls back, so a promise chained off a stub stays pending instead of throwing
export const stub = new Proxy(function () {}, {
  get: (t, k) => {
    if (k === Symbol.toPrimitive) return () => 0;
    if (k === Symbol.iterator) return function* () {};
    if (k === 'then') return () => stub;
    // a stub element has no children, or `while (el.firstChild != null) el.removeChild(...)`
    // (ActionsHud, GoalsHud) never ends
    if (k === 'firstChild') return null;
    return stub;
  },
  apply: () => stub,
  construct: () => stub,
  set: () => true,
  has: () => true,
});

// an object whose own fields are real and whose every other field is the stub
export const over = (o) => new Proxy(o, {
  get: (t, k) => (k in t ? t[k] : stub),
  set: (t, k, v) => { t[k] = v; return true; },
  has: () => true,
});

// ModLoader imports each mod's entry from mod://<id>/<file>, which electron's protocol handler serves;
// a loader hook serves it here. the entry is a plain Haxe script, so as a module it sees no `exports`
// and @:expose puts its class on window, the contract ModLoader reads
export const registerMods = (mods) => register('data:text/javascript,' + encodeURIComponent(`
import { readFileSync } from 'node:fs';
let roots = {};
export function initialize(data) { roots = data; }
export function resolve(spec, ctx, next) {
  return spec.startsWith('mod://') ? { url: spec, shortCircuit: true } : next(spec, ctx);
}
export function load(url, ctx, next) {
  if (!url.startsWith('mod://'))
    return next(url, ctx);
  const [id, ...rest] = url.substr(6).split('/');
  return { format: 'module', source: readFileSync(roots[id] + '/' + rest.join('/'), 'utf8'), shortCircuit: true };
}
`), { data: Object.fromEntries(mods.map((m) => [m.id, m.rootDir])) });

// fetch serves a mod's own files (ModLoader.loadLang reads mod://<id>/lang/<code>.json); anything
// else stays pending, as a blocked remote fetch does
export const modFetch = (mods) => (url) => {
  if (!String(url).startsWith('mod://'))
    return new Promise(() => {});
  const [id, ...rest] = String(url).substr(6).split('/');
  const m = mods.find((x) => x.id == id);
  const file = m ? resolve(m.rootDir, ...rest) : null;
  return Promise.resolve(file && existsSync(file) ? new Response(readFileSync(file)) : new Response(null, { status: 404 }));
};
