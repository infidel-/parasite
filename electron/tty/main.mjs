// the terminal version of the game: the real Game and UI on linkedom's DOM under plain node, drawn as text by
// tty.Tty (src/tty/, built into tty.js and tty-host.js). run from the game's folder:
//   node resources/app/tty/main.mjs
// this file only puts the browser globals in place; the shims are the ones tools/test.mjs plays the bots on
import { createRequire } from 'node:module';
import { existsSync, readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { modFetch, registerMods, stub } from './shim.mjs';
import { endSound, soundManager, soundWindow } from './sound.mjs';
import { parseHTML, prepareMatch } from './linkedom.mjs';

const dir = dirname(fileURLToPath(import.meta.url));
// the stylesheet sits beside app.html, one level up; from the repo the bundle is bin/tty.js
const app = resolve(dir, '..');
const html = readFileSync(resolve(app, 'app.html'), 'utf8').replace(/<(script|svg)[\s\S]*?<\/\1>/g, '');
const dom = parseHTML(html).window;
const doc = dom.document;

// the game sizes its spawn and despawn rect off the canvas: a 1920x1080 one, as on a desktop
const screen = { innerWidth: 1920, innerHeight: 1080, devicePixelRatio: 1 };
const createElement = doc.createElement.bind(doc);
doc.createElement = (name, ...rest) => {
  const el = createElement(name, ...rest);
  if (String(name).toLowerCase() == 'canvas')
    el.getContext = (kind) => (kind == '2d' ? stub : null);
  return el;
};
const canvas = doc.createElement('canvas');
canvas.id = 'canvas';
canvas.width = screen.innerWidth;
canvas.height = screen.innerHeight;
doc.body.appendChild(canvas);
Object.defineProperty(doc, 'fonts', { value: stub });

// what linkedom's form controls leave out
const define = (tag, props) => Object.defineProperties(Object.getPrototypeOf(createElement(tag)), props);
// the caret is always at the end (Tty.type)
for (const tag of ['input', 'textarea'])
  define(tag, { setSelectionRange: { value() {} }, select: { value() {} } });
define('input', {
  valueAsNumber: { get() { return parseFloat(this.value); } },
  checked: {
    get() { return this.hasAttribute('checked'); },
    set(v) {
      // one radio of a name at a time
      if (v && this.type == 'radio')
        for (const o of doc.querySelectorAll('input[type=radio]'))
          if (o != this && o.name == this.name)
            o.removeAttribute('checked');
      this.toggleAttribute('checked', !!v);
    },
  },
});
define('select', {
  selectedIndex: {
    get() { return Math.max(0, [...this.options].findIndex((o) => o.selected)); },
    // linkedom unmarks the old choice itself, and does so for selected = false too
    set(i) {
      if (this.options[i])
        this.options[i].selected = true;
    },
  },
  value: {
    get() { return this.options[this.selectedIndex]?.value; },
    set(v) { this.selectedIndex = [...this.options].findIndex((o) => o.value == v); },
  },
});
// no transition or animation ever runs, so what waits for the end of one gets it at once
const elementProto = Object.getPrototypeOf(Object.getPrototypeOf(createElement('div')));
const addEventListener = elementProto.addEventListener;
elementProto.addEventListener = function (type, listener, options) {
  addEventListener.call(this, type, listener, options);
  if (type == 'transitionend' || type == 'animationend')
    setTimeout(() => {
      for (const propertyName of ['width', 'height', 'max-height', 'opacity', 'transform'])
        listener.call(this, { type, propertyName, target: this, currentTarget: this });
    }, 30);
};

// the program that plays the sounds: Parasite.exe in the game's folder, on linux the one running this as its node.
// without it, or without a desktop, the game is silent and its options say nothing of sound (tty.css)
const player = (process.platform == 'win32' ? resolve(app, '../../Parasite.exe') : process.execPath);
const hasSound = (process.platform == 'win32' ? existsSync(player) :
  process.versions.electron != null && !!(process.env.DISPLAY || process.env.WAYLAND_DISPLAY));
if (!hasSound)
  doc.body.classList.add('silent');
let modList = [];
// a mod's file is mod://<id>/<path>, any other is the app's own
const urlOf = (url) => {
  const [, id, path] = /^mod:\/\/([^/]+)\/(.*)$/.exec(url) ?? [];
  return pathToFileURL(id != null ? resolve(modList.find((m) => m.id == id).rootDir, path) : resolve(app, url)).href;
};

// the window's own events (beforeunload, unhandledrejection, blur) go through here
const handlers = new Map();
const fire = (type, e) => (handlers.get(type) ?? []).forEach((f) => f(e));
Object.assign(globalThis, {
  THREE: stub,
  SoundManager: hasSound ? soundManager((onEnd) => soundWindow(player, onEnd), urlOf) : stub,
  ResizeObserver: stub,
  localStorage: stub,
  document: doc,
  HTMLInputElement: dom.HTMLInputElement,
  // linkedom has no MouseEvent
  MouseEvent: class MouseEvent extends dom.Event {
    constructor(type, o) {
      super(type, o);
      for (const k of ['clientX', 'clientY', 'button'])
        this[k] = o?.[k] ?? 0;
      this.shiftKey = !!o?.shiftKey;
    }
  },
  // no picture ever loads: a window that waits for one opens on the error
  Image: function () {
    return { style: {}, set src(v) { setTimeout(() => this.onerror?.(), 0); } };
  },
  requestAnimationFrame: () => 0,
  cancelAnimationFrame: () => {},
  addEventListener: (type, f) => handlers.set(type, [...(handlers.get(type) ?? []), f]),
  removeEventListener: () => {},
});
// window falls through to node's globals where they exist and to the stub where they do not
globalThis.window = new Proxy(globalThis, {
  get: (t, k) => (k in t ? t[k] : k in screen ? screen[k] : stub),
  set: (t, k, v) => { t[k] = v; return true; },
  has: () => true,
});

// a fault is logged by the game (ui.UI.onError), which plays on
process.on('unhandledRejection', (e) => fire('unhandledrejection', { reason: e }));
process.on('uncaughtException', (e) => {
  if (typeof globalThis.onerror != 'function')
    throw e;
  globalThis.onerror(e?.message ?? String(e), '', 0, 0, e);
});

// for the two bundles: tty.Host puts window.host in place and calls start() with the local mods, which brings up the
// game with tty.Tty over it
const require = createRequire(import.meta.url);
const bundles = process.env.PARASITE_TTY_DIR ?? dir;
globalThis.ttyBoot = {
  endSound,
  app,
  // a selector as a test to run on elements
  matcher: (selector) => prepareMatch(doc.body, selector),
  css: () => readFileSync(resolve(app, 'app.css'), 'utf8') + readFileSync(resolve(dir, 'tty.css'), 'utf8'),
  start: (mods) => {
    modList = mods;
    registerMods(mods);
    globalThis.fetch = modFetch(mods);
    require(resolve(bundles, 'tty.js'));
  },
  fire,
};
// the game's traces would land on the screen: to a file on request, else nowhere
const { appendFileSync } = await import('node:fs');
const trace = process.env.PARASITE_TRACE;
const { inspect } = await import('node:util');
for (const k of ['log', 'info', 'debug', 'warn', 'error', 'group', 'groupEnd'])
  console[k] = trace ? (...a) => appendFileSync(trace, a.map((x) => (typeof x == 'string' ? x : inspect(x))).join(' ') + '\n') : () => {};

require(resolve(bundles, 'tty-host.js'));
