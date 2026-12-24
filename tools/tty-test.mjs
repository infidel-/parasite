// the terminal version's test (bin/tty.js, src/tty/): boots it on a pretend terminal, loads a fixture save, opens every
// window and plays by keys and clicks, reading the drawn frames. run by `make test` and `cd src && make`
//
// usage: node tools/tty-test.mjs [--size 156x42] [--save <fixture>] [--lang de] [--show UISTATE_CULT,HUD | --show all]
import { EventEmitter } from 'node:events';
import { existsSync, mkdirSync, readFileSync, readdirSync, rmSync, symlinkSync, unlinkSync, writeFileSync, writeSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { gunzipSync } from 'node:zlib';
import { ENV } from './env.mjs';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const args = process.argv.slice(2);
const opt = (name, def) => (args.includes(name) ? args[args.indexOf(name) + 1] : def);
const [columns, rows] = opt('--size', '156x42').split('x').map(Number);
const save = opt('--save', 'habitat-cult-base-t108-v0.21.json.gz');
const show = opt('--show', '').split(',');
const lang = opt('--lang', '');
const print = (s) => writeSync(1, s + '\n');

// a folder of its own: the saves and settings a player's would be
const cwd = resolve(root, 'tests', 'out', 'tty-' + process.pid);
mkdirSync(cwd, { recursive: true });
let isDone = false;
process.on('exit', () => {
  // a throw up here is caught and logged like the game's own
  if (!isDone)
    print('[tty] FAILED: stopped early\n' + readLog());
  // the link first: only it goes, not the mods behind it
  if (existsSync(resolve(cwd, 'dev')))
    unlinkSync(resolve(cwd, 'dev'));
  rmSync(cwd, { recursive: true, force: true });
});
process.chdir(cwd);
const data = gunzipSync(readFileSync(resolve(root, 'tests', 'saves', save)));
writeFileSync('save01.json', data);
// a save made with mods on plays with the dev install's
if ((JSON.parse(data)._activeMods ?? []).length > 0 && existsSync(resolve(ENV.BUILD, 'dev')))
  symlinkSync(resolve(ENV.BUILD, 'dev'), 'dev');
if (lang != '')
  writeFileSync('settings.json', JSON.stringify({ lang }));

// the pretend terminal
const stdin = Object.assign(new EventEmitter(), { isTTY: true, setRawMode() {}, setEncoding() {} });
const stdout = Object.assign(new EventEmitter(), { isTTY: true, columns, rows, getColorDepth: () => 24, write: () => true });
Object.defineProperty(process, 'stdin', { value: stdin });
Object.defineProperty(process, 'stdout', { value: stdout });
process.env.PARASITE_TTY_DIR = resolve(root, 'bin');

const readLog = () => readdirSync('.').filter((f) => f.startsWith('log-')).map((f) => readFileSync(f, 'utf8')).join('');
let failed = 0;
const check = (ok, what) => {
  if (ok)
    return;
  failed++;
  print('[tty] FAILED: ' + what);
};
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const until = async (what, f) => {
  for (let i = 0; i < 400; i++) {
    if (f())
      return true;
    await sleep(25);
  }
  check(false, 'waited 10 s for ' + what);
  return false;
};

await import('../electron/tty/main.mjs');
await until('the main menu', () => globalThis.parasiteHx?.['tty.Tty'].inst?.game?.ui?._state == 'UISTATE_MAINMENU');
const tty = globalThis.parasiteHx['tty.Tty'].inst;
const game = tty.game;
const ui = game.ui;
const text = () => { tty.draw(); return tty.text(); };
const key = async (s) => { stdin.emit('data', s); await sleep(20); };
// click the first place a text shows on the frame
const click = async (what, button = 0) => {
  const lines = text().split('\n');
  const y = lines.findIndex((l) => l.includes(what));
  check(y >= 0, 'nothing to click: ' + what);
  if (y < 0)
    return;
  // the frame's own columns, a wide glyph is two of them
  const x = tty.frame[y].findIndex((_, i) => tty.frame[y].slice(i, i + 2 * what.length).map((c) => c.ch).join('').startsWith(what));
  stdin.emit('data', `\x1b[<${button};${x + 2};${y + 1}M\x1b[<${button};${x + 2};${y + 1}m`);
  await sleep(200);
};
// no line may be longer than the screen: it would wrap and shift the rest
const slow = { ms: 0, name: '' };
const checkFrame = (name) => {
  const t0 = performance.now();
  const t = text();
  const ms = Math.round(performance.now() - t0);
  if (ms > slow.ms)
    Object.assign(slow, { ms, name });
  check(tty.frame.length == rows && tty.frame.every((l) => l.length == columns), name + ': the frame is not ' + columns + 'x' + rows);
  if (show.includes(name) || show.includes('all'))
    print('----- ' + name + '\n' + t.split('\n').map((l) => l.trimEnd()).join('\n').replace(/^\n+|\n+$/g, ''));
  return t;
};
// a haxe List as an iterable
const iterate = function* (list) { for (let n = list.h; n != null; n = n.next) yield n.item; };
const words = (t) => t.replace(/[^\p{L}\p{N}]+/gu, ' ').trim();
checkFrame('MENU');

// load the save as the Load window does
ui.closeWindow();
game.load(1);
if (ui._state == 'UISTATE_YESNO')
  await key('y');
await until('the save to load', () => game.isStarted && ui._state != 'UISTATE_YESNO');
await sleep(200);
while (ui._state != 'UISTATE_DEFAULT')
  await key('\x1b\x1b');
const hud = checkFrame('HUD');
check(hud.includes('@'), 'no player on the map');

// every window, with the parameters the ones opened by an event need
const params = {
  UISTATE_MESSAGE: { text: 'A test message', img: 'pedia/none' },
  UISTATE_YESNO: { text: 'Sure?', func: () => {} },
  UISTATE_DIFFICULTY: 'save',
  UISTATE_CHOICE: { title: 'Pick', text: 'Choose one', choices: [], func: () => {} },
  UISTATE_FINISH: { result: 'lose', text: 'It is over.' },
};
const names = readFileSync(resolve(root, 'src', '_UIState.hx'), 'utf8').match(/UISTATE_[A-Z]+/g);
let opened = 0;
for (const name of new Set(names)) {
  const win = ui.components.h[name];
  // the game opens the evolution window only with a host
  if (win == null ||
      name == 'UISTATE_DEFAULT' ||
      (name == 'UISTATE_EVOLUTION' && game.player.state != 'PLR_STATE_HOST'))
    continue;
  if (params[name] != null)
    win.setParams(params[name]);
  ui.set_state(name);
  // a message waits for its picture
  await until(name + ' to show', () => win.bg.style.visibility == 'visible');
  const t = checkFrame(name);
  check(t.includes('┌') && words(t).length > 5, name + ' shows nothing');
  // walk its buttons, and scroll it to the end
  const n = tty.targets.length;
  for (let i = 0; i < Math.min(n, 60); i++) {
    await key('\t');
    tty.draw();
  }
  check(n == 0 || tty.focus != null, name + ': Tab picks nothing');
  await key('\x1b[6~');
  opened++;
  ui.set_state('UISTATE_DEFAULT');
}
check(opened >= 20, 'only ' + opened + ' windows opened');

// keys and the mouse play the game
const turns = game.turns;
await key('z');
check(game.turns == turns + 1, 'z does not wait a turn');
await click([...document.querySelectorAll('.hud-act')].find((e) => e.querySelector('.hud-key')?.textContent == 'Z').querySelector('.hud-label').textContent);
check(game.turns == turns + 2, 'a click on Wait does not wait a turn');
await key('\x1bOR');
await until('F3 to open the log', () => ui._state == 'UISTATE_LOG');
await key('\x1b');
await until('Escape to close it', () => ui._state == 'UISTATE_DEFAULT');

// looking at somebody names them, and a click walks
if (game.location == 'LOCATION_AREA') {
  const seen = [...iterate(game.area.getAllAI())].find((a) => a != game.player.host && game.playerArea.sees(a.x, a.y));
  if (seen) {
    tty.draw();
    const [x, y] = [seen.x - tty.map.left + 1, seen.y - tty.map.top + 1];
    stdin.emit('data', `\x1b[<35;${x};${y}M`);
    const name = words(ui.hud.areaTooltip.getTooltipText(seen).replace(/<[^>]+>/g, ' ')).split(' ')[0];
    check(checkFrame('LOOK').includes(name), 'no tooltip on ' + name);
  }
  // one step, to a free cell beside the player
  const step = [[1, 0], [-1, 0], [0, 1], [0, -1]].map(([dx, dy]) => [game.playerArea.x + dx, game.playerArea.y + dy])
    .find(([x, y]) => game.area.isWalkable(x, y) && game.area.getAI(x, y) == null);
  tty.draw();
  stdin.emit('data', `\x1b[<0;${step[0] - tty.map.left + 1};${step[1] - tty.map.top + 1}M`);
  await until('a click to walk', () => game.playerArea.x == step[0] && game.playerArea.y == step[1]);
}

// a line fills the screen and nothing erases its last column after it
for (const line of tty.frame) {
  check(line.length == columns, 'a line of ' + line.length + ' cells on ' + columns + ' columns');
  check(!tty.encode(line).includes('\x1b[K'), 'an erase wipes the last column');
}

// a picker steps through its choices, both ways
ui.set_state('UISTATE_OPTIONS');
const picker = document.getElementById('option-difficulty');
for (const [dir, value] of [[1, '1'], [1, '2'], [-1, '1'], [-1, '0'], [-1, '3'], [1, '0']]) {
  tty.press(picker, false, -1, dir);
  check(picker.value == value, 'the difficulty picker shows ' + picker.value + ', not ' + value);
}

// a save that failed to load from the menu leaves the game screen up with no world: nothing to draw, no fault
const [area, region] = [game.area, game.region];
ui.set_state('UISTATE_DEFAULT');
game.isStarted = false;
game.area = game.region = null;
tty.draw();
game.isStarted = true;
[game.area, game.region] = [area, region];

// a fault inside the game goes to the log through UI.onError
const faults = readLog().split('\n').filter((l) => /^\d\d \w\w\w \d{4}/.test(l));
check(faults.length == 0, 'exceptions: ' + faults.slice(0, 3).join(' | ').slice(0, 900));
print('[tty] ' + columns + 'x' + rows + (lang ? ' ' + lang : '') + ': ' + opened + ' windows, ' + failed + ' failed, slowest frame ' + slow.ms + ' ms (' + slow.name + ')');
isDone = true;
process.exit(failed > 0 ? 1 : 0);
