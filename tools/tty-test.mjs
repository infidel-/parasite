// the terminal version's test (bin/tty.js, src/tty/): boots it on a pretend terminal, loads a fixture save, opens every
// window and plays by keys and clicks, reading the drawn frames. run by `make test` and `cd src && make`
//
// usage: tools/box.sh tools/tty-test.mjs [--size 156x42] [--save <fixture>] [--lang de] [--show UISTATE_CULT,HUD [--color] | --show all]
import { EventEmitter } from 'node:events';
import { existsSync, mkdirSync, readFileSync, readdirSync, rmSync, symlinkSync, unlinkSync, writeFileSync, writeSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { gunzipSync } from 'node:zlib';
import { ENV } from './env.mjs';
import { soundManager } from '../electron/tty/sound.mjs';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const args = process.argv.slice(2);
const opt = (name, def) => (args.includes(name) ? args[args.indexOf(name) + 1] : def);
const [columns, rows] = opt('--size', '156x42').split('x').map(Number);
const save = opt('--save', 'habitat-cult-base-t108-v0.21.json.gz');
const show = opt('--show', '').split(',');
const isColor = args.includes('--color');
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
// the game's handler swallows a throw up here, which would leave the test waiting forever
setTimeout(() => process.exit(1), 40000).unref();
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
// the width of the open window
const frameWidth = () => Math.max(...tty.frame.map((l) => l.map((c) => c.ch).join('').match(/┌.*┐/)?.[0].length ?? 0));
// no line may be longer than the screen: it would wrap and shift the rest
const slow = { ms: 0, name: '' };
const checkFrame = (name) => {
  const t0 = performance.now();
  const t = text();
  const ms = Math.round(performance.now() - t0);
  if (ms > slow.ms)
    Object.assign(slow, { ms, name });
  check(tty.frame.length == rows && tty.frame.every((l) => l.length == columns), name + ': the frame is not ' + columns + 'x' + rows);
  if (isColor && show.includes(name))
    print('----- ' + name + '\n' + tty.frame.map((l) => tty.encode(l) + '\x1b[0m').join('\n'));
  else if (show.includes(name) || show.includes('all'))
    print('----- ' + name + '\n' + t.split('\n').map((l) => l.trimEnd()).join('\n').replace(/^\n+|\n+$/g, ''));
  return t;
};
// a haxe List as an iterable
const iterate = function* (list) { for (let n = list.h; n != null; n = n.next) yield n.item; };
const words = (t) => t.replace(/[^\p{L}\p{N}]+/gu, ' ').trim();
// the menu has its full size before its texts have written themselves
{
  const box = () => text().split('\n').map((l) => l.match(/[┌│└].*[┐│┘]/)?.[0].length ?? 0).join();
  const menu = ui.components.h.UISTATE_MAINMENU;
  menu.openEffects();
  const first = box();
  await until('the menu to write itself', () => menu.decodeEls.every((d) => d.el.textContent == d.text));
  check(box() == first, 'the menu changes its size while it opens');
}
checkFrame('MENU');

// the changelog opens over the menu, Enter leaves the menu under it alone and Escape closes it
const changelog = document.querySelector('.mm-cl-btn');
tty.press(changelog, false, -1, 1);
const version = document.querySelector('.mm-cl').textContent.match(/v\d+(\.\d+)+/)[0];
check(checkFrame('CHANGELOG').includes(version), 'the changelog does not show');
await key('\r');
check(ui._state == 'UISTATE_MAINMENU' && text().includes(version), 'Enter reaches the menu under the changelog');
await key('\x1b');
await until('Escape to close the changelog', () => ui._state == 'UISTATE_MAINMENU' && !text().includes(version));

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
  check(!t.split('\n').some((l) => / ,/.test(l)), name + ': a space before a comma');
  // the list of scenarios with its text beside it reads best small
  check(name != 'UISTATE_NEWGAME' || frameWidth() <= 80, name + ' is ' + frameWidth() + ' wide');
  await key('\x1b[6~');
  opened++;
  ui.set_state('UISTATE_DEFAULT');
}
check(opened >= 20, 'only ' + opened + ' windows opened');

// keys and the mouse play the game
const turns = game.turns;
await key('z');
check(game.turns == turns + 1, 'z does not wait a turn');
// with its key: the label alone can be a part of another line
await click('Z  ' + [...document.querySelectorAll('.hud-act')].find((e) => e.querySelector('.hud-key')?.textContent == 'Z').querySelector('.hud-label').textContent);
check(game.turns == turns + 2, 'a click on Wait does not wait a turn');
await key('\x1bOR');
await until('F3 to open the log', () => ui._state == 'UISTATE_LOG');
await key('\x1b');
await until('Escape to close it', () => ui._state == 'UISTATE_DEFAULT');

// keypad 5 with NumLock off waits as well
await key('\x1b[G');
check(game.turns == turns + 3, 'keypad 5 does not wait a turn');

// the side panel: coordinates alone on a line move into the first one, and no "100 /100"
tty.draw();
const panel = () => tty.frame.map((l) => l.map((c) => c.ch).join('').split('│').at(-1).trim());
if (columns >= 156 && game.location == 'LOCATION_AREA')
  check(panel()[0].startsWith(game.playerArea.x + ',' + game.playerArea.y + ' '), 'the panel starts with ' + panel()[0]);
check(!panel().some((l) => /\d \/\d/.test(l)), 'a space before a slash in the panel');

// a digit in the body window uses that item
if (game.player.state == 'PLR_STATE_HOST') {
  const { inventory } = game.player.host;
  let used = null;
  inventory.action = (a) => { used = a; };
  ui.set_state('UISTATE_BODY');
  const first = ui.components.h.UISTATE_BODY.listInventoryActions[0];
  await key('1');
  if (first != null)
    await until('a digit in the body window to use an item', () => used == first);
  delete inventory.action;
  ui.set_state('UISTATE_DEFAULT');
}

// a paralyzed host: in the side panel with the turns left, and its @ turns yellow
if (game.location == 'LOCATION_AREA' && game.player.state == 'PLR_STATE_HOST') {
  const { 'effects.Paralysis': Paralysis, 'l10n.Loc': Loc } = globalThis.parasiteHx;
  const { effects } = game.player.host;
  const me = () => tty.map.draw(game.area.width, game.area.height)[game.playerArea.y][game.playerArea.x].fg;
  const ill = new Paralysis(game, 5);
  const line = () => { tty.draw(); return panel().findIndex((l) => l.includes(Loc.tr(ill.name) + ' 5')); };
  const calm = me();
  check(line() < 0, 'a sound host is paralyzed');
  effects.add(ill);
  check(line() > 0 && me() != calm, 'a paralyzed host does not show: line ' + line() + ', colour ' + me());
  checkFrame('HELD');
  effects.decrease(ill.type, 99, game.player.host);
  check(line() < 0 && me() == calm, 'a host shows paralyzed for good');
}

// targeting describes the target in the side panel
if (game.location == 'LOCATION_AREA' && ui.hud.targeting.enter()) {
  tty.draw();
  const { ai } = ui.hud.targeting.targetingTarget;
  if (ai != null) {
    const name = words(ui.hud.areaTooltip.getTooltipText(ai).replace(/<[^>]+>/g, ' ')).split(' ')[0];
    check(panel().some((l) => l.includes(name)), 'targeting does not describe ' + name);
  }
  ui.hud.targeting.exit();
}

// looking at somebody names them, and a click walks
if (game.location == 'LOCATION_AREA') {
  tty.draw();
  // somebody whose letter is on the map's part of the frame
  const cellOf = (a) => tty.frame[a.y - tty.map.top]?.[a.x - tty.map.left];
  const seen = [...iterate(game.area.getAllAI())].find((a) => a != game.player.host && game.playerArea.sees(a.x, a.y) &&
    cellOf(a) != null && cellOf(a).el === cellOf(game.playerArea).el && /\p{L}/u.test(cellOf(a).ch));
  if (seen) {
    const [x, y] = [seen.x - tty.map.left + 1, seen.y - tty.map.top + 1];
    stdin.emit('data', `\x1b[<35;${x};${y}M`);
    const name = words(ui.hud.areaTooltip.getTooltipText(seen).replace(/<[^>]+>/g, ' ')).split(' ')[0];
    check(checkFrame('LOOK').includes(name), 'no tooltip on ' + name);
  }
  // one step, to a free cell beside the player; a host under full control does not resist it
  game.player.set_hostControl(100);
  const step = [[1, 0], [-1, 0], [0, 1], [0, -1]].map(([dx, dy]) => [game.playerArea.x + dx, game.playerArea.y + dy])
    .find(([x, y]) => game.area.isWalkable(x, y) && game.area.getAI(x, y) == null);
  tty.draw();
  const at = `${step[0] - tty.map.left + 1};${step[1] - tty.map.top + 1}M`;
  // the mouse gets there before it clicks, which takes the tooltip away
  stdin.emit('data', '\x1b[<35;' + at);
  tty.draw();
  stdin.emit('data', '\x1b[<0;' + at);
  await until('a click to walk', () => game.playerArea.x == step[0] && game.playerArea.y == step[1]);
}

// the help and its legend fit the screen
await key('?');
const help = checkFrame('HELP');
check(help.includes('┌') && help.includes('└') && help.includes('&\u00A0') && tty.isHelp, 'the help does not fit the screen');
await key('?');

// a line fills the screen and nothing erases its last column after it
for (const line of tty.frame) {
  check(line.length == columns, 'a line of ' + line.length + ' cells on ' + columns + ' columns');
  check(!tty.encode(line).includes('\x1b[K'), 'an erase wipes the last column');
}

// the options leave out what a terminal has no use for
ui.set_state('UISTATE_OPTIONS');
const rows3D = ['musicVolume', 'fullscreen', 'aiArtEnabled', 'vidBloom'].map((id) => document.getElementById('option-' + id)).filter((e) => e);
check(rows3D.length >= 3, 'the options to hide have other names now');
tty.draw();
check(!tty.targets.some((t) => rows3D.includes(t)), 'an option of the 3D game shows');

// a picker opens a list: arrows and Enter pick from it, Escape leaves it, a click picks
const picker = document.getElementById('option-difficulty');
const pick = async (keys, value) => {
  tty.press(picker, false, -1, 1);
  tty.draw();
  for (const k of keys) {
    await key(k);
    tty.draw();
  }
  await sleep(60);
  check(tty.picker == null && picker.value == value, 'the difficulty picker shows ' + picker.value + ', not ' + value);
};
await pick(['\x1b[B', '\x1b[B', '\r'], '2');
await pick(['\x1b[A', '\r'], '1');
await pick(['\x1b[B', '\x1b'], '1');
check(ui._state == 'UISTATE_OPTIONS', 'Escape closes the window under the picker');
tty.press(picker, false, -1, 1);
await click(picker.options[3].label);
check(picker.value == '3', 'a click on a choice does not pick it');
await pick(['\x1b[A', '\x1b[A', '\x1b[A', '\x1b[A', '\r'], '0');

// the mark on a button is as wide as the button
ui.set_state('UISTATE_DEFAULT');
ui.components.h.UISTATE_YESNO.setParams(params.UISTATE_YESNO);
ui.set_state('UISTATE_YESNO');
tty.draw();
await key('\t');
tty.draw();
const marked = tty.frame.flat().filter((c) => c.el != null && tty.focus.contains(c.el)).map((c) => c.ch).join('');
check(/^\[ .* \]$/.test(marked), 'the mark covers "' + marked + '"');
await key('n');

// the columns a mark on this element covers, [first, last] for each of its lines
const marks = (el) => {
  tty.focus = el;
  tty.draw();
  return tty.frame.map((l) => l.flatMap((c, x) => (c.bg == 0x6B46A0 ? [x] : []))).filter((l) => l.length > 0).map((l) => [l[0], l.at(-1)]);
};
const isBlock = (m) => m.length > 0 && m.every(([a, b]) => a == m[0][0] && b == m[0][1]);

// the difficulty: the title on top, a choice is marked over its whole width, NOOB apart from EASY
ui.components.h.UISTATE_DIFFICULTY.setParams('save');
ui.set_state('UISTATE_DIFFICULTY');
tty.draw();
const strips = [...document.querySelectorAll('.difficulty-strip')];
const noob = document.querySelector('.difficulty-noob');
check(strips.length >= 3 && noob != null, 'the difficulty choices have other names now');
for (const strip of strips) {
  const m = marks(strip);
  // three of them side by side
  check(isBlock(m) && m[0][1] - m[0][0] + 1 >= (frameWidth() - 12) / 3, 'a difficulty is marked over ' + JSON.stringify(m) + ' of ' + frameWidth());
  check(!tty.frame.flat().some((c) => c.bg == 0x6B46A0 && c.el != null && noob.contains(c.el)), 'the mark on a difficulty covers NOOB');
}
check(marks(noob).length > 0, 'NOOB cannot be marked');
const rowOf = (el) => tty.frame.findIndex((l) => l.some((c) => c.el != null && el.contains(c.el)));
check(rowOf(document.querySelector('.difficulty-title')) < rowOf(strips[0]), 'the difficulty title is not on top');

// the windows with tabs fill the screen, and an improvement is marked over its whole width
for (const name of ['UISTATE_GOALS', 'UISTATE_BODY', 'UISTATE_LOG', 'UISTATE_TIMELINE', 'UISTATE_EVOLUTION', 'UISTATE_CULT']) {
  if (name == 'UISTATE_EVOLUTION' && game.player.state != 'PLR_STATE_HOST')
    continue;
  ui.set_state(name);
  tty.draw();
  check(frameWidth() == columns, name + ' is ' + frameWidth() + ' wide');
  check(!/\d \//.test(tty.frame[2].map((c) => c.ch).join('')), name + ': a space before a slash in the header');
  const card = tty.targets.find((e) => e.classList.contains('evolution-card'));
  if (card != null) {
    const m = marks(card);
    check(isBlock(m) && m[0][1] - m[0][0] + 1 == columns - 4, 'an improvement is marked over ' + JSON.stringify(m));
  }
}

// the console: Tab completes, the arrows bring back what was typed; a new difficulty preset takes a name
ui.set_state('UISTATE_DEFAULT');
const line = document.getElementById('hud-console');
await key(';');
await key('debu');
await key('\t');
check(line.value.trim() == 'debug', 'Tab in the console makes "' + line.value + '"');
await key('\r');
if (!ui.hud.consoleVisible())
  await key(';');
await key('\x1b[A');
check(line.value.trim() == 'debug', 'the up arrow in the console brings "' + line.value + '"');
await sleep(30);
await key('\x1b');
ui.set_state('UISTATE_PRESETS');
ui.components.h.UISTATE_PRESETS.newPreset(null);
ui.set_state('UISTATE_DEFAULT');

// the pedia keeps its size when an article is picked, cuts long names and sets paragraphs apart
for (const id of ['msgConcentration', 'regionMode', 'hostAttributes'])
  game.profile.addPediaArticle(id, false);
ui.set_state('UISTATE_PEDIA');
const border = (t) => t.split('\n')[0].trimEnd().length;
const empty = checkFrame('PEDIA');
check(border(empty) == columns, 'the pedia does not fill the screen');
const topics = tty.targets.filter((e) => e.classList.contains('pedia-topic'));
check(topics.length >= 3, 'the pedia lists only ' + topics.length + ' articles');
check(empty.includes('…'), 'the long name is not cut');
for (const topic of topics) {
  tty.press(topic, false, -1, 1);
  const t = checkFrame('ARTICLE');
  check(border(t) == columns, 'the pedia changes its size');
  // a long one is cut at the bottom of a small screen
  if (tty.scrollMax > 0)
    continue;
  const n = document.querySelectorAll('.pedia-text p').length;
  // the article's column, between its first and last text
  const lines = tty.frame.slice(3, -1).map((l) => l.slice(tty.listEnd + 2, -2).map((c) => c.ch).join('').trim());
  const blank = lines.join('\n').trim().split('\n').filter((l) => l == '').length;
  check(blank >= n - 1 && !/\n\n\n/.test(lines.join('\n').trim()), 'an article of ' + n + ' paragraphs has ' + blank + ' blank lines');
}

// somewhere of a kind: the region's own area of it, or a new one
const ofType = (type) => Object.values(game.region._list.h).find((a) => a.typeID == type) ?? game.region.createArea(type);
// an event of the game may open its window at any time
const closeWindows = async () => {
  while (ui._state != 'UISTATE_DEFAULT') {
    ui.closeWindow();
    await sleep(50);
  }
};
const enter = (area) => {
  game.setLocation('LOCATION_REGION');
  game.setLocation('LOCATION_AREA', area);
};

// the whole map of every kind of area: what blocks the way looks so, windows and fences run along their walls
const { Const, 'map.Terrain': Terrain, 'map.Highway': Highway } = globalThis.parasiteHx;
const { vars } = game.player;
ui.set_state('UISTATE_DEFAULT');
// no music without the game's sounds
game.scene.sounds.onEnterArea = () => {};
for (const type of ['AREA_GROUND', 'AREA_CITY_LOW', 'AREA_CITY_HIGH', 'AREA_MILITARY_BASE', 'AREA_FACILITY', 'AREA_CORP', 'AREA_LIBRARY']) {
  try {
    enter(ofType(type));
    vars.losEnabled = false;
    const { area } = game;
    const map = tty.map.draw(area.width, area.height);
    vars.losEnabled = true;
    if (show.includes('MAP') || show.includes(type))
      print('----- ' + type + '\n' + map.map((l) => l.map((c) => c.ch).join('').trimEnd()).join('\n'));
    const taken = new Set([...iterate(game.area.getAllAI()), ...Object.values(area._objects.h), game.playerArea].map((o) => o.x + ',' + o.y));
    const n = { fences: 0, across: 0, down: 0 };
    for (let x = 0; x < area.width; x++)
      for (let y = 0; y < area.height; y++) {
        const { ch, bg } = map[y][x];
        const at = type + ' ' + x + ',' + y + ': ';
        const tile = area.getCellType(x, y);
        if (taken.has(x + ',' + y))
          continue;
        // past a tower's windows there is only air
        check(area.isWalkable(x, y) || !' .:"'.includes(ch) || (type == 'AREA_CORP' && ch == ' '), at + 'tile ' + tile + ' blocks the way and looks free');
        for (const [set, count] of [['', 3], ['CORP_', 3], ['CORP_INNER_', 3]]) {
          const across = tile - Const['TILE_' + set + 'WINDOWH1'];
          const down = tile - Const['TILE_' + set + 'WINDOWV1'];
          if (across >= 0 && across < count)
            check(ch == '-', at + 'a window across is ' + ch, n.across++);
          if (down >= 0 && down < count)
            check(ch == '|', at + 'a window down is ' + ch, n.down++);
        }
        if (tile == Const.TILE_TREE_CLUSTER || tile == Const.TILE_ROCK_LARGE)
          check(Math.max(bg >> 16, bg >> 8 & 255, bg & 255) > 0x30, at + 'cover has no solid background');
        if ('─│┌┐└┘'.includes(ch))
          n.fences++;
      }
    // the people outside a tower: out there only, on the move without a turn, and seen only where the player sees
    if (type == 'AREA_CORP') {
      const outside = new Set(['ROAD', 'WALKWAY', 'ALLEY'].map((t) => Const['TILE_' + t + '_UNWALKABLE']));
      const crowd = () => tty.map.draw(area.width, area.height).flatMap((l, y) => l.flatMap((c, x) => (c.ch == 'c' && c.fg == 0x5A5E68 ? [[x, y]] : [])));
      vars.losEnabled = false;
      const before = crowd();
      check(before.length > 25 && before.every(([x, y]) => outside.has(area.getCellType(x, y))), before.length + ' people outside, or some inside');
      await sleep(1000);
      const moved = crowd().filter(([x, y]) => !before.some((b) => b[0] == x && b[1] == y)).length;
      check(moved > 10, 'only ' + moved + ' of the people outside have moved in a second');
      vars.losEnabled = true;
      check(crowd().every(([x, y]) => tty.map.lit[x][y] > 0), 'somebody outside shows out of sight');
    }
    if (type == 'AREA_FACILITY')
      check(n.across + n.down > 0, type + ': only ' + JSON.stringify(n));
    if (type == 'AREA_MILITARY_BASE')
      check(n.fences > 50, type + ': only ' + n.fences + ' cells of fence');
  }
  catch (e) {
    vars.losEnabled = true;
    check(false, type + ': ' + e.stack.split('\n').slice(0, 4).join(' '));
  }
}

// an area is black until seen, stays known in a save, and is forgotten on leaving
enter(ofType('AREA_FACILITY'));
await closeWindows();
{
  const { area, playerArea } = game;
  const known = () => area.seen.flat().filter((v) => v > 0).length;
  // the cell of the frame a map cell is drawn in
  const cellAt = (x, y) => tty.frame[y - tty.map.top]?.[x - tty.map.left];
  tty.draw();
  checkFrame('SEEN');
  // a free parasite senses some things through walls
  const sensed = new Set(Object.values(area._objects.h).filter((o) => tty.map.isObjectShown(o)).map((o) => o.x + ',' + o.y));
  check(known() > 10 && known() < area.width * area.height, 'on entering ' + known() + ' cells are known');
  for (let x = tty.map.left; x < tty.map.left + tty.mapW; x++)
    for (let y = tty.map.top; y < tty.map.top + tty.mapH; y++)
      if (area.seen[x]?.[y] === 0 && !sensed.has(x + ',' + y) && !ui.hud.isHidden && cellAt(x, y).el === cellAt(playerArea.x, playerArea.y).el)
        check(cellAt(x, y).ch == ' ' && cellAt(x, y).bg < 0, x + ',' + y + ' was never seen and shows ' + cellAt(x, y).ch);

  // a host sees 20 tiles, and the wall behind them; a free parasite 3 each way, and senses things 10 tiles away
  const isHost = (game.player.state == 'PLR_STATE_HOST');
  const isNear = (x, y, cx, cy, wall) => (isHost ? Math.hypot(cx - x, cy - y) <= 20 + 2 * wall : Math.max(Math.abs(cx - x), Math.abs(cy - y)) <= 3);
  const isLitFar = () => area.seen.some((col, x) => col.some((v, y) => tty.map.lit[x][y] > 0 && !isNear(playerArea.x, playerArea.y, x, y, 1)));
  check(!isLitFar(), 'ground too far away is in view');
  const thing = Object.values(area._objects.h).find((o) => o.sensable() && Math.hypot(o.x - playerArea.x, o.y - playerArea.y) > 12);
  if (thing != null && !isHost) {
    const [ox, oy, { seen: was }] = [playerArea.x, playerArea.y, area];
    for (const [d, isSensed] of [[9, true], [11, false]]) {
      area.seen = was.map((col) => col.map(() => 0));
      playerArea.x = thing.x + (thing.x > area.width / 2 ? -d : d);
      playerArea.y = thing.y;
      check(tty.map.isObjectShown(thing) == isSensed, thing.type + ' ' + d + ' tiles away is ' + (isSensed ? 'not ' : '') + 'sensed');
    }
    [playerArea.x, playerArea.y, area.seen] = [ox, oy, was];
  }

  // several steps in one go leave no hole behind them
  const free = (x, y) => area.isWalkable(x, y) && area.getAI(x, y) == null;
  const [dx, arrow] = (free(playerArea.x + 1, playerArea.y) ? [1, '\x1b[C'] : [-1, '\x1b[D']);
  const before = known();
  const from = [playerArea.x, playerArea.y];
  let steps = 0;
  while (steps < 6 && free(from[0] + dx * (steps + 1), from[1]))
    steps++;
  await key(arrow.repeat(steps));
  const [x1, y1] = [playerArea.x, playerArea.y];
  check(steps > 1 && x1 != from[0], 'the walk to see more did not start');
  for (let x = from[0]; x != x1 + dx; x += dx)
    for (let cx = tty.map.left; cx < tty.map.left + tty.mapW; cx++)
      for (let cy = tty.map.top; cy < tty.map.top + tty.mapH; cy++)
        if (area.getCellType(cx, cy) >= 0 && isNear(x, y1, cx, cy, 0) && area.isVisible(x, y1, cx, cy))
          check(area.seen[cx][cy] > 0, cx + ',' + cy + ' was in view from ' + x + ',' + y1 + ' and is not known');
  check(known() >= before, 'walking forgets cells');

  // a key ends a walk started by a click, which waits here: a turn may bring an event, and a window ends it as well
  await closeWindows();
  playerArea.actionTS = Infinity;
  playerArea.setPath(from[0], from[1]);
  check(playerArea.path?.length > 0, 'no walk to end');
  await key(arrow);
  check(playerArea.path == null, 'a key leaves the clicked walk on');
  await closeWindows();

  // a door seen once stays, somebody out of sight does not
  const door = Object.values(area._objects.h).find((o) => o.isStatic && tty.map.getObject(o).ch == '+');
  if (door != null) {
    const [ox, oy] = [playerArea.x, playerArea.y];
    area.seen[door.x][door.y] = 1;
    const spot = [...iterate(area.getAllAI())].find((a) => a != game.player.host);
    const map = tty.map.draw(area.width, area.height);
    check(map[door.y][door.x].ch == '+', 'a door seen once is gone');
    if (spot != null && !playerArea.sees(spot.x, spot.y) && spot.x + ',' + spot.y != ox + ',' + oy) {
      area.seen[spot.x][spot.y] = 1;
      check(tty.map.draw(area.width, area.height)[spot.y][spot.x].ch != tty.map.getAI(spot), 'somebody out of sight shows');
    }
  }

  // the save keeps it
  tty.draw();
  const was = JSON.stringify(area.seen);
  game.player.saveDifficulty = 'EASY';
  game.save(2);
  check(!readFileSync('save02.json', 'utf8').includes('"seen": ['), 'the map memory is saved unpacked');
  game.load(2);
  await sleep(100);
  check(game.area.id == area.id && game.area != area && JSON.stringify(game.area.seen) == was, 'a load changes what is known of the map');

  // speech goes by the clock, not by the turns
  const people = [...iterate(game.area.getAllAI())].filter((a) => a != game.player.host && a.entity != null);
  // the top row has no line above it
  const said = people.find((a) => a.y > 0);
  for (const a of people)
    a.entity.text = null;
  if (said != null) {
    vars.losEnabled = false;
    const has = () => tty.map.draw(game.area.width, game.area.height).some((l) => l.map((c) => c.ch).join('').includes('Hey!'));
    said.entity.setText({ text: 'Hey!', kind: 'speech' }, 2);
    check(has(), 'speech does not show');
    await sleep(850);
    check(said.entity.text != null && !has(), 'speech stays longer than 800 ms');
    vars.losEnabled = true;
  }

  // the effects: each one changes the map, comes to its end and leaves nothing behind, all of them at once here
  // but for the check that each alone shows
  const fx = game.scene.view3d;
  const whole = () => JSON.stringify(tty.map.draw(area2.width, area2.height).map((l) => l.map((c) => [c.ch, c.fg, c.bg, c.bold])));
  const area2 = game.area;
  const me = game.playerArea;
  const spots = [];
  for (let x = 0; x < area2.width; x++)
    for (let y = 0; y < area2.height; y++)
      if (area2.isWalkable(x, y) && area2.getAI(x, y) == null && !area2.hasObjectAt(x, y) && area2.isVisible(me.x, me.y, x, y) &&
          Math.max(Math.abs(x - me.x), Math.abs(y - me.y)) >= 3)
        spots.push([x, y]);
  const [ex, ey] = spots.sort((a, b) => Math.hypot(a[0] - me.x, a[1] - me.y) - Math.hypot(b[0] - me.x, b[1] - me.y))[0];
  const calm = whole();
  const effects = {
    money: () => fx.playMoney(me.x, me.y, 3),
    panic: () => fx.playGas('panic', me.x, me.y, 4),
    paralysis: () => fx.playGas('paralysis', me.x, me.y, 4),
    scream: () => fx.playScream(me.x, me.y),
    shot: () => fx.playShot(null, me.x, me.y, ex, ey, true, true, 0, 0, '', true),
    missed: () => fx.playShot(null, me.x, me.y, ex, ey, false, false, 0, 0, '', true),
    acid: () => fx.playProjectile('acidSpit', me.x, me.y, ex, ey, true, 'acid'),
    needle: () => fx.playProjectile('needle', me.x, me.y, ex, ey, false, 'red'),
    hit: () => fx.playMelee(null, me.entity, ex, ey, me.x, me.y, '', '', true, 0, 0),
    dodge: () => fx.playMelee(null, null, me.x, me.y, ex, ey, '', '', false, 0, 0),
    damage: () => fx.playDamage(me.entity, 12, true),
    death: () => fx.playDeathFade(me.entity),
  };
  for (const [name, play] of Object.entries(effects)) {
    fx.cells = [];
    check(play() !== true, name + ' takes the sound and the blood over');
    let isShown = false;
    for (let i = 0; i < 40 && !isShown; i++) {
      isShown = (whole() != calm);
      await sleep(10);
    }
    check(isShown && fx.isActive(), 'no effect of ' + name);
  }
  for (const play of Object.values(effects))
    play();
  tty.busyUntil = 0;
  await sleep(150);
  check(tty.busyUntil > 0, 'the frame rate drops under an effect');
  await until('the effects to end', () => !fx.isActive());
  check(whole() == calm, 'an effect leaves something behind');
  // a later number replaces the one before: -12 and then -3 is no -32
  fx.playDamage(me.entity, 12, true);
  fx.playDamage(me.entity, 3, true);
  check(fx.cells.map((c) => c.ch).join('') == '-3', 'two hits read ' + fx.cells.map((c) => c.ch).join(''));
  fx.cells = [];
  const bgs = new Set(['red', 'black', 'acid', 'slime'].map((type) => {
    area2.addSplat(type, ex, ey);
    return tty.map.draw(area2.width, area2.height)[ey][ex].bg;
  }));
  check(bgs.size == 4 && !bgs.has(-1) && !bgs.has(0), 'the blood on the ground is ' + [...bgs]);
  if (show.includes('FX')) {
    for (const name of ['money', 'panic', 'shot', 'damage'])
      effects[name]();
    await sleep(200);
    checkFrame('FX');
    fx.cells = [];
  }

  // the watcher's message blinks three times under the player
  const warning = words(document.getElementById('blinking-text').textContent);
  const ups = [];
  let isUp = false;
  await closeWindows();
  tty.busyUntil = 0;
  ui.hud.showBlinkingText();
  for (let t = Date.now(); Date.now() - t < 2300; await sleep(25)) {
    tty.draw();
    const y = tty.frame.findIndex((l) => words(l.map((c) => c.ch).join('')).includes(warning));
    if (y >= 0 && !isUp)
      ups.push(y);
    isUp = (y >= 0);
  }
  check(ups.length == 3 && ups.every((y) => y == (tty.mapH >> 1) + 2), 'the watcher message shows on rows ' + ups + ' under ' + ui._state + ', ' + game.location);
  check(tty.busyUntil > 0, 'the frame rate drops under the watcher message');

  game.setLocation('LOCATION_REGION');
  check(Object.values(game.region._list.h).every((a) => a.seen == null), 'an area left is still known');
}

// the region: forest, mountains and plains differ, and the highway runs through the country
{
  const { region } = game;
  checkFrame('REGION');
  const map = tty.map.draw(region.width, region.height);
  const looks = {};
  let roads = 0;
  for (const a of Object.values(region._list.h)) {
    const isKnown = game.scene.region.isKnown(a);
    if (a.typeID != 'AREA_GROUND' || tty.map.getMark(game.scene.region, a, isKnown) != null || (a.x == game.playerRegion.x && a.y == game.playerRegion.y))
      continue;
    const c = map[a.y][a.x];
    const road = Highway.atArea(region, a.x, a.y);
    if (road == null)
      (looks[isKnown + Terrain.bandAtArea(region.mapSeed, a.x, a.y)] ??= new Set()).add(c.ch + ' ' + c.fg);
    else check(c.ch == (road.horizontal ? '─' : '│'), 'the highway at ' + a.x + ',' + a.y + ' is ' + c.ch, roads++);
  }
  check(roads > 0, 'no highway on the region map');

  // the path to the tile under the mouse goes with the mouse, and on a key, which also ends a clicked walk
  const view = game.scene.region;
  const { playerRegion } = game;
  await closeWindows();
  tty.draw();
  const goal = Object.values(region._list.h).find((a) => Math.hypot(a.x - playerRegion.x, a.y - playerRegion.y) >= 4 &&
    a.x >= tty.map.left && a.x < tty.map.left + tty.mapW && a.y >= tty.map.top && a.y < tty.map.top + tty.mapH);
  const mouse = (b, x, y) => stdin.emit('data', `\x1b[<${b};${x + 1};${y + 1}M`);
  const toGoal = (b) => mouse(b, goal.x - tty.map.left, goal.y - tty.map.top);
  goal.isKnown = true;
  toGoal(35);
  check(view.path?.length > 1, 'no path to the tile under the mouse');
  mouse(35, columns - 3, 1);
  check(view.path == null, 'the path stays with the mouse on the side panel');
  if (tty.map.left < 0) {
    toGoal(35);
    mouse(35, 0, 0);
    check(view.path == null, 'the path stays with the mouse off the region');
  }
  const { x: rx } = playerRegion;
  const arrows = (rx > 0 ? ['\x1b[D', '\x1b[C'] : ['\x1b[C', '\x1b[D']);
  toGoal(35);
  await key(arrows[0]);
  check(playerRegion.x != rx, 'an arrow does not walk the region');
  check(view.path == null, 'the path stays after a step by key');
  await closeWindows();
  tty.draw();
  toGoal(35);
  // the first step waits: its turn may bring an event, and a window ends a walk as well
  playerRegion.pathTS = Infinity;
  toGoal(0);
  check(playerRegion.target != null, 'a click does not walk the region: ' + ui._state);
  await key(arrows[1]);
  check(playerRegion.target == null && view.path == null, 'a key leaves the clicked walk through the region on');
  const all = Object.values(looks).map((s) => [...s]);
  check(all.every((l) => l.length == 1) && new Set(all.flat()).size == all.length, 'the terrain looks like ' + JSON.stringify(all));
}
delete game.scene.sounds.onEnterArea;

// every kind of area starts its own ambience, which nobody hears on the way to the next one or in the region. the
// sounds are the installed game's: the repo has none
const soundDir = resolve(ENV.BUILD, 'resources', 'app', 'sound');
// the wild's bed is on a base's margin too, where its gate is
const beds = {
  AREA_GROUND: 'wild', AREA_CITY_LOW: 'city', AREA_CITY_MEDIUM: 'city', AREA_CITY_HIGH: 'city', AREA_MILITARY_BASE: 'wild',
  AREA_FACILITY: 'facility', AREA_SEWERS: 'sewer', AREA_UNDERGROUND_LAB: 'lab', AREA_CORP: 'corp', AREA_LIBRARY: 'library',
  cave: 'cave', oldCity: 'city',
};
if (existsSync(soundDir)) {
  globalThis.SoundManager = soundManager(() => () => {}, (url) => url);
  host.assets.listSounds = () => readdirSync(soundDir, { recursive: true }).map((f) => f.replaceAll('\\', '/'));
  const { sounds } = game.scene;
  sounds.init();
  const ambience = new globalThis.parasiteHx['tty.Ambience'](game);
  // a fade never quite ends, so not the ones below 1 of 100
  const heard = (least = 1) => Object.entries(sounds.loops.h).filter(([, l]) => l.volume > least).map(([key]) => key);
  // a habitat in the mountains is a cave, a city of an old save has no seed to build its plan from
  const placeOf = {
    cave: () => Object.assign(game.region.createArea('AREA_HABITAT'), { isHabitat: true, parentID: ofType('AREA_GROUND').id }),
    oldCity: () => Object.assign(ofType('AREA_CITY_HIGH'), { cityGenSeed: -1 }),
  };
  for (const [type, bed] of Object.entries(beds)) {
    try {
      game.setLocation('LOCATION_REGION');
      ambience.tick();
      check(heard(0).length == 0, type + ': the region is not silent: ' + heard(0));
      game.setLocation('LOCATION_AREA', (placeOf[type] ?? ofType)(type));
      // four seconds, for the beds to fade in
      for (let i = 0; i < 40; i++) {
        ambience.last -= 100;
        ambience.tick();
      }
    }
    catch (e) {
      check(false, type + ': ' + e.stack.split('\n').slice(0, 4).join(' '));
    }
    if (show.includes('SOUNDS'))
      print(type + ': ' + heard().join(' '));
    check(heard().some((key) => key.startsWith(bed)), type + ' is silent, or not its own: ' + heard());
  }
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

// what the sound window is told, one line per message, and what its end of a sound does
const sent = [];
let ended = null;
const manager = soundManager((onEnd) => { ended = onEnd; return (m) => sent.push([m.n, m.do, m.volume ?? m.muted ?? ''].join(' ').trim()); }, (url) => url);
let ends = 0;
const song = manager.createSound({ id: 'song', url: 'a.mp3', volume: 30, onfinish: () => { ends++; song.play(); } });
song.setVolume(20);
song.play();
song.mute();
song.pause();
song.play();
ended(1);
ended(1);
check(ends == 1 && song.playState == 1 && manager.createSound({ id: 'song', url: 'b.mp3' }) == song, 'the end of a sound');
manager.destroySound('song');
ended(2);
check(ends == 1 && song.playState == 0 && manager.createSound({ id: 'song', url: 'b.mp3' }) != song, 'a destroyed sound');
check(sent.join() == '1 play 20,1 mute true,1 pause,1 resume,2 play 20,2 stop', 'the sound window was told ' + sent);

// the ways out: a language change under the launcher asks for a new console, a lost terminal ends the game
const { exit } = process;
const codeOf = (f) => {
  let code = null;
  process.exit = (c) => { code ??= c; throw new Error('exit'); };
  try { f(); } catch (e) {}
  process.exit = exit;
  return code;
};
process.env.PARASITE_LAUNCHER = '1';
check(codeOf(() => host.reload()) == 75, 'a restart does not reach the launcher');
for (const s of [stdin, process.stdout]) {
  tty.isClosed = false;
  check(codeOf(() => s.emit('error', new Error('EPIPE'))) === 0, 'the game stays without its terminal');
}

print('[tty] ' + columns + 'x' + rows + (lang ? ' ' + lang : '') + ': ' + opened + ' windows, ' + failed + ' failed, slowest frame ' + slow.ms + ' ms (' + slow.name + ')');
isDone = true;
process.exit(failed > 0 ? 1 : 0);
