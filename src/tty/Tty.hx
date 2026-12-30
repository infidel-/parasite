// the terminal version: boots the real game on the DOM electron/tty/main.mjs put in place, draws its page as
// text (tty.DomText) with the map beside it (tty.MapView), and hands keys and the mouse to the game's own handlers

package tty;

import ai.CommandLogic;
import ai.CommonLogic;
import ai.DefaultLogic;
import ai.FollowerLogic;
import game.Game;
import js.Browser.document;
import js.Node.process;
import js.html.Element;
import js.html.InputElement;
import js.html.SelectElement;
import js.node.Fs;
import js.node.Path;
import l10n.Loc;
import tty.DomText;

// a decoded key press, with the fields the game reads off a browser KeyboardEvent
typedef _Key = {
  key: String,
  code: String,
  alt: Bool,
  ctrl: Bool,
  shift: Bool,
}

class Tty
{
  public static var inst: Tty;

  public var game: Game;
  var css: Css;
  var dom: DomText;
  var map: MapView;
  var fx: Fx;
  var cols: Int;
  var rows: Int;
  // the frame on screen and the one being drawn
  var shown: Array<String>;
  var frame: Array<_Line>;
  var isTrueColor: Bool;
  // keep drawing until this time: animations and timers settle after an input
  var busyUntil: Float;
  var lastDraw: Float;
  var isClosed: Bool;
  // input left over from an unfinished escape sequence
  var pending: String;
  var escTimer: haxe.Timer;

  // the element picked with Tab in a window, and its place in the list, should the page rebuild it
  var focus: Element;
  var focusIndex: Int;
  var targets: Array<Element>;
  // the text field being typed into
  var field: InputElement;
  // the element under the mouse, and where the mouse is
  var hover: Element;
  var mouseX: Int;
  var mouseY: Int;
  // the map cell looked at (mouse or keyboard), null for none
  var look: { x: Int, y: Int };
  // is the help up?
  var isHelp: Bool;
  // is the look moved with the arrows?
  var isLooking: Bool;
  // lines scrolled off the open window and the side panel
  var scrollY: Int;
  var scrollMax: Int;
  var panelY: Int;
  // the pedia's list of articles: lines scrolled off it, the column it ends at, the article picked
  var listY: Int;
  var listEnd: Int;
  var topic: Element;
  // the picker whose choices are open, null for none, and the choice marked
  var picker: SelectElement;
  var choice: Int;
  var lastState: _UIState;
  // when the watcher's message came up, 0 while it is down
  var warnTS: Float;

  // where the map box is
  var mapW: Int;
  var mapH: Int;

  // under everything: a terminal of any colour scheme shows the same game
  static inline var BG = 0x0C0C0C;
  static inline var BG_FOCUS = 0x6B46A0;
  static inline var BG_HOVER = 0x2C2F3E;
  // the side panel's blocks
  static inline var BG_TOP = 0x1F1A2B;
  static inline var BG_TARGET = 0x261A1E;
  static inline var BG_ACTIONS = 0x141C26;
  static inline var BG_GOALS = 0x17201A;
  static inline var FRAME = 0x6A5490;
  static inline var DIM = 0x777B85;
  // how long ui.HUD.showBlinkingText keeps the watcher's message up
  static inline var WARN_MS = 2000;
  static inline var MIN_COLS = 80;
  static inline var MIN_ROWS = 24;

  public static function main()
    {
      new Tty();
    }

  public function new()
    {
      inst = this;
      shown = [];
      frame = [];
      busyUntil = 0;
      lastDraw = 0;
      warnTS = 0;
      isClosed = false;
      pending = '';
      focusIndex = -1;
      targets = [];
      mouseX = mouseY = -1;
      isLooking = false;
      isHelp = false;
      scrollY = scrollMax = panelY = listY = listEnd = choice = 0;
      lastState = UISTATE_DEFAULT;
      // process is typed as node's, getColorDepth is newer than the extern
      isTrueColor = (untyped process.stdout.getColorDepth() >= 24);

      openTerminal();
      var host: Dynamic = js.Syntax.code("globalThis.host"); // tty.Host's plain object
      host.quit = function() quit();
      host.reload = function() quit(true);
      css = new Css(js.Syntax.code("globalThis.ttyBoot.css()"));
      dom = new DomText(css);

      // the engine's boot, as in Main.init but with no 3D warmup to wait for
      Const.isDebug = HostBridge.isDebug;
      game = new Game();
      CommonLogic.game = game;
      DefaultLogic.game = game;
      FollowerLogic.game = game;
      CommandLogic.game = game;
      game.scene.init();
      // Sounds waits for soundmanager's onready, which never comes; the ends of music tracks still count on its lists
      @:privateAccess game.scene.sounds.init();
      // the 3D view never runs here: its effects play on the map
      fx = new Fx(game);
      game.scene.view3d = fx;
      map = new MapView(game, fx);
      // the page has the title of the difficulty window under its picture
      var title = document.querySelector('.difficulty-title');
      title.parentElement.insertBefore(title, title.parentElement.querySelector('.difficulty-strips'));
      // the video card of the options is not for a terminal, nor the audio one without sound (tty.css)
      var isSilent = js.Browser.document.body.classList.contains('silent');
      var options: ui.Options = cast game.ui.getComponent(UISTATE_OPTIONS);
      for (i in 0...4)
        @:privateAccess options.setCollapsed(options.cards[i], i == 1 || (i == 0 && isSilent));
      mods.ModLoader.load(game).then(function(_) {
        for (m in mods.ModRegistry.enabled)
          if (m.hasModCss)
            css.parse(Fs.readFileSync(Path.join(m.rootDir, 'mod.css'), 'utf8'));
        game.ui.state = UISTATE_MAINMENU;
        touch();
        js.Node.setInterval(tick, 50);
        if (!isSilent)
          js.Node.setInterval(new Ambience(game).tick, 50);
        return null;
      });
    }

// ==================================  TERMINAL  =====================================

// take the terminal over: its second screen, no cursor, raw keys, mouse with movement
  function openTerminal()
    {
      resize();
      untyped process.stdin.setRawMode(true);
      process.stdin.setEncoding('utf8');
      process.stdin.on('data', onData);
      // the terminal is gone (its program crashed): a game nobody sees would hold the lock for ever
      var lost = function(e: Dynamic) {
        // leaving already: closeTerminal finds it gone too
        if (isClosed)
          return;
        game.ui.onError(e, '', 0, 0, e);
        quit();
      };
      process.stdin.on('error', lost);
      process.stdout.on('error', lost);
      // only a write finds that out, and a still screen has none: hide the hidden cursor again
      js.Node.setInterval(function() write('\x1b[?25l'), 2000);
      process.stdout.on('resize', function() {
        resize();
        touch();
      });
      write('\x1b[?1049h\x1b[?25l\x1b[?1000h\x1b[?1003h\x1b[?1006h\x1b]0;Parasite\x07\x1b[' + color(BG, 48) + 'm\x1b[2J');
      process.on('exit', closeTerminal);
      for (s in [ 'SIGTERM', 'SIGHUP', 'SIGINT' ])
        process.on(s, function() quit());
    }

// give the terminal back as it was
  function closeTerminal()
    {
      if (isClosed)
        return;
      isClosed = true;
      // the terminal may be gone already (its window closed)
      try {
        // first: out of raw mode node starts to read a line, on the screen that goes away below
        process.stdin.pause();
        untyped process.stdin.setRawMode(false);
        Fs.writeSync(untyped process.stdout.fd, '\x1b[?1006l\x1b[?1003l\x1b[?1000l\x1b[0m\x1b[?25h\x1b[?1049l');
      }
      catch (e: Dynamic) {}
    }

  function write(s: String)
    {
      process.stdout.write(s);
    }

  function resize()
    {
      cols = untyped process.stdout.columns;
      rows = untyped process.stdout.rows;
      shown = [];
    }

// leave the game the way closing its window does: Main's exit save, then out (or start over: a language change)
  function quit(isRestart = false)
    {
      // nothing may keep the game from leaving
      try {
        game.autosave(true);
      }
      catch (e: Dynamic)
        {
          game.ui.onError(e, '', 0, 0, e);
        }
      closeTerminal();
      if (!isRestart)
        process.exit(0);
      // the launcher opens a new console for it
      if (process.env['PARASITE_LAUNCHER'] != null)
        process.exit(HostFiles.EXIT_RESTART);
      js.Syntax.code("globalThis.ttyBoot").endSound();
      js.Syntax.code("globalThis.host").unlock(function() {
        js.node.ChildProcess.spawnSync(process.execPath, process.argv.slice(1), { stdio: 'inherit' });
        process.exit(0);
      });
    }

// something changed: draw now and for a while
  function touch()
    {
      busyUntil = haxe.Timer.stamp() + 1.5;
      lastDraw = 0;
    }

// does something move by itself: an effect, a walk along a path, the watcher's message?
  function isPlaying(): Bool
    {
      return (game.isStarted &&
        (fx.isActive() ||
          isWarning() ||
          (game.location == LOCATION_AREA ? game.playerArea.path != null : @:privateAccess game.playerRegion.target != null)));
    }

// is the watcher's message up? the page fades it out after WARN_MS
  function isWarning(): Bool
    {
      return (document.getElementById('blinking-text').style.opacity == '1');
    }

// the drawing clock: 20 times a second after an input or while something moves, twice a second at rest
  function tick()
    {
      var now = haxe.Timer.stamp();
      if (isPlaying())
        busyUntil = now + 1.5;
      if (now > busyUntil &&
          now - lastDraw < 0.5)
        return;
      // the terminal is still reading the last frame
      if (untyped process.stdout.writableNeedDrain)
        return;
      lastDraw = now;
      draw();
      flush();
    }

// send what changed since the last frame
  function flush()
    {
      var buf = new StringBuf();
      for (y in 0...rows)
        {
          var s = encode(frame[y]);
          if (s == shown[y])
            continue;
          shown[y] = s;
          buf.add('\x1b[' + (y + 1) + ';1H' + s);
        }
      var out = buf.toString();
      // in one piece, where the terminal knows how
      if (out != '')
        write('\x1b[?2026h' + out + '\x1b[?2026l');
    }

// a line of cells as text with colour codes
  function encode(line: _Line): String
    {
      var buf = new StringBuf();
      var fg = -2;
      var bg = -2;
      var bold = false;
      for (x in 0...line.length)
        {
          var c = line[x];
          if (c.bold != bold)
            {
              buf.add(c.bold ? '\x1b[1m' : '\x1b[22m');
              bold = c.bold;
            }
          if (c.fg != fg && c.ch != ' ')
            {
              buf.add('\x1b[' + color(c.fg, 38) + 'm');
              fg = c.fg;
            }
          if (c.bg != bg)
            {
              buf.add('\x1b[' + color(c.bg < 0 ? BG : c.bg, 48) + 'm');
              bg = c.bg;
            }
          buf.add(c.ch);
          // a sign some terminals draw two columns wide: say where the next one goes
          if (c.ch != '' &&
              StringTools.fastCodeAt(c.ch, 0) >= 0x2000)
            buf.add('\x1b[' + (x + (line[x + 1] != null && line[x + 1].ch == '' ? 3 : 2)) + 'G');
        }
      // no erase to the end of the line: the cursor waits ON the last column of a full line, which it would wipe
      buf.add('\x1b[0;' + color(BG, 48) + 'm');
      return buf.toString();
    }

// a colour's code: true colour, or the nearest of the 256
  function color(c: Int, base: Int): String
    {
      var r = c >> 16;
      var g = (c >> 8) & 255;
      var b = c & 255;
      if (isTrueColor)
        return base + ';2;' + r + ';' + g + ';' + b;
      return base + ';5;' + (16 + 36 * Math.round(r / 51) + 6 * Math.round(g / 51) + Math.round(b / 51));
    }

// ===================================  DRAWING  =====================================

// the frame as plain text, for the tests
  public function text(): String
    {
      return [ for (l in frame) StringTools.rtrim([ for (c in l) c.ch ].join('')) ].join('\n');
    }

// draw the whole screen into the frame
  public function draw()
    {
      dom.reset();
      frame = [ for (_ in 0...rows) DomText.pad([], cols, null) ];
      if (cols < MIN_COLS ||
          rows < MIN_ROWS)
        {
          stamp([ say(T('Make the terminal at least {w}x{h}.', { w: MIN_COLS, h: MIN_ROWS }), 0xFFFFFF) ], 0, 0);
          return;
        }
      // a save that failed to load leaves no world until the menu is back
      if ((game.isStarted || game.ui.state == UISTATE_DEFAULT) &&
          (game.location == LOCATION_AREA ? game.area == null : game.region == null))
        return;
      var state = game.ui.state;
      if (state != lastState)
        {
          lastState = state;
          // the log opens at its end, the rest at the top
          scrollY = (state == UISTATE_LOG ? 100000 : 0);
          listY = 0;
          picker = null;
          focus = null;
          field = null;
          focusIndex = -1;
          isLooking = false;
          look = null;
        }
      targets = [];
      if (state == UISTATE_DEFAULT)
        drawHUD();
      else drawWindow(@:privateAccess game.ui.components[state]);
      drawHover();
    }

// a line of the terminal's own text
  static function say(s: String, fg: Int): _Line
    {
      var line: _Line = [];
      DomText.put(line, s, fg, -1, false, null);
      return line;
    }

// put lines on the frame at a place, cut to the screen
  function stamp(lines: Array<_Line>, x: Int, y: Int, ?maxW: Int)
    {
      for (n in 0...lines.length)
        {
          var row = frame[y + n];
          if (row == null)
            continue;
          var end = (maxW == null ? cols : x + maxW);
          for (i in 0...lines[n].length)
            if (x + i >= 0 && x + i < end && x + i < cols)
              row[x + i] = lines[n][i];
        }
    }

// lay out an element of the page by its id
  function part(id: String, w: Int): Array<_Line>
    {
      var el = document.getElementById(id);
      return (el == null ? [] : dom.layout(el, w));
    }

// the game screen: map and log on the left, everything else in a panel on the right
  function drawHUD()
    {
      var isHUD = game.ui.hud.isVisible();
      var panelW = (isHUD ? Std.int(Math.max(30, Math.min(48, cols * 0.3))) : 0);
      var logH = (isHUD ? Std.int(Math.max(4, Math.min(9, rows / 5))) : 0);
      mapW = cols - panelW - (isHUD ? 1 : 0);
      mapH = rows - logH;
      stamp(map.draw(mapW, mapH), 0, 0);
      if (isHUD)
        {
          stamp(part('hud-log', mapW - 1).slice(0, logH), 0, mapH);
          for (y in 0...rows)
            stamp([ say('│', 0x33363F) ], mapW, y);
          drawPanel(mapW + 1, panelW);
        }
      // the watcher's message, under the player in the middle of the map: it blinks three times
      if (!isWarning())
        warnTS = 0;
      else
        {
          if (warnTS == 0)
            warnTS = haxe.Timer.stamp();
          var warn = part('blinking-text', mapW);
          var t = (haxe.Timer.stamp() - warnTS) * 1000;
          // the page's own timer can come late, which would start a fourth
          if (t < WARN_MS &&
              t % (WARN_MS / 3) < WARN_MS / 6)
            stamp(warn, (mapW - warn[0].length) >> 1, (mapH >> 1) + 2);
        }
      if (isLooking && look != null)
        {
          var line = frame[look.y - map.top];
          if (line != null && line[look.x - map.left] != null)
            line[look.x - map.left].bg = BG_FOCUS;
          // tr: one line drawn over a border while looking around the map: the arrows move a cursor there, not the
          // player, and no turn passes. Keep it short
          stamp([ say(' ' + T('Look: arrows move, Enter acts, Esc leaves') + ' ', 0xFFFFFF) ], 0, mapH - 1, mapW);
        }
      drawTooltip();
      if (isHelp)
        drawHelp();
      if (game.ui.hud.consoleVisible())
        drawConsole();
    }

// the keys and the map's letters
  function drawHelp()
    {
      var lines = [];
      for (s in T('Arrows and Home, End, PgUp, PgDn: move. V: look around the map. Tab: pick in a window.<br>F1-F6 or Q and a letter: windows. F9: options. F10: exit. Esc: menu. Space: hide the panel. [ and ]: scroll it.<br>Mouse: left moves, attacks and presses, right looks, the wheel scrolls. Shift with a number repeats the action.').split('<br>'))
        for (l in dom.wrapText(s, 72))
          lines.push(l);
      lines.push([]);
      for (l in map.legend(72))
        lines.push(l);
      drawBox([ for (l in lines) DomText.pad([], 1, null).concat(l) ], (cols - 76) >> 1, (rows - lines.length - 2) >> 1, 74, lines.length);
    }

// the side panel: place and turn, stats, actions, goals, windows. when it is too long, the stats give way to the actions
  function drawPanel(x: Int, w: Int)
    {
      var tabs = part('hud-buttons', w);
      var h = rows - tabs.length;
      var lines = paint(topbar(w), w, BG_TOP);
      if (game.ui.hud.state == HUD_BASE_BUILDING)
        lines = lines.concat(part('hud-forma', w));
      else
        {
          var actions = paint(part('hud-actions', w), w, BG_ACTIONS);
          // who is aimed at, over the keys of the targeting
          var target = game.ui.hud.targeting.targetingTarget;
          if (game.ui.hud.state == HUD_TARGETING &&
              target != null)
            actions = paint(tipLines(target.type == TARGET_AI ?
              game.ui.hud.areaTooltip.getTooltipText(target.ai) :
              game.ui.hud.areaTooltip.getObjectText(target.obj), w, false), w, BG_TARGET).concat(actions);
          lines = lines.concat(infoLines(w));
          if (lines.length + actions.length + 2 > h && panelY == 0)
            lines = lines.slice(0, Std.int(Math.max(0, h - actions.length - 1)));
          for (block in [ actions, paint(part('hud-goals', w), w, BG_GOALS), part('hud-debug-info', w) ])
            if (block.length > 0)
              {
                lines.push([]);
                lines = lines.concat(block);
              }
        }
      panelY = Std.int(Math.max(0, Math.min(panelY, lines.length - h)));
      stamp(lines.slice(panelY, panelY + h), x, 0);
      if (panelY + h < lines.length)
        stamp([ say('▼', DIM) ], cols - 1, h - 1);
      stamp(tabs, x, h);
    }

// the stats, with what ails the host under its name: the 3D version has marks over its head for that
  function infoLines(w: Int): Array<_Line>
    {
      var lines = part('hud-info', w);
      if (game.player.state != PLR_STATE_HOST)
        return lines;
      var ills: _Line = [];
      for (e in game.player.host.effects)
        if (!e.isHidden)
          DomText.put(ills, (ills.length > 0 ? ', ' : '') + Loc.tr(e.name) + (e.isTimer ? ' ' + e.points : ''), MapView.HELD, -1, false, null);
      if (ills.length == 0)
        return lines;
      var name = document.querySelector('.hud-hostname');
      var n = lines.length;
      while (n > 0 && !Lambda.exists(lines[n - 1], function(c) return (c.el != null && name.contains(c.el))))
        n--;
      return lines.slice(0, n).concat(DomText.wrap(ills, w)).concat(lines.slice(n));
    }

// the top of the side panel: place, turn and coordinates, on one line when they fit it
  function topbar(w: Int): Array<_Line>
    {
      var lines = part('hud-topbar', w);
      if (lines.length != 2)
        return lines;
      var xy = lines[1].filter(function(c) return c.ch != ' ');
      for (c in xy)
        if (!c.el.classList.contains('hud-loc-coords'))
          return lines;
      var rest = part('hud-topbar', w - xy.length - 1);
      return (rest.length == 2 ? [ DomText.pad(xy, xy.length + 1, null).concat(rest[0]) ] : lines);
    }

// a background behind a block of the side panel, over its whole width
  static function paint(lines: Array<_Line>, w: Int, bg: Int): Array<_Line>
    {
      for (l in lines)
        for (c in DomText.pad(l, w, null))
          if (c.bg < 0)
            c.bg = bg;
      return lines;
    }

// the 3D view's tooltip as lines
  function tipLines(html: String, w: Int, isDebug: Bool): Array<_Line>
    {
      var el: Element = cast game.ui.hud.areaTooltip.overlay.cloneNode();
      el.removeAttribute('style');
      el.classList.add('visible');
      el.innerHTML = html;
      var debug = el.querySelector('.area-tip-debug');
      if (debug != null && !isDebug)
        debug.remove();
      game.ui.hud.container.appendChild(el);
      var lines = dom.layout(el, w);
      el.remove();
      return lines;
    }

// what is known about the cell looked at, beside it: the 3D view's tooltip, or the region's own
  function drawTooltip()
    {
      if (look == null)
        return;
      var lines = [];
      if (game.location == LOCATION_REGION)
        {
          if (game.ui.hud.regionTooltip.visible)
            lines = dom.layout(game.ui.hud.regionTooltip.overlay, 38);
        }
      else
        {
          var html = map.getInfo(look.x, look.y);
          if (html != '')
            lines = tipLines(html, 38, true);
        }
      if (lines.length > 0)
        drawTip(lines, look.x - map.left, look.y - map.top);
    }

// a small box beside a point, kept on the screen
  function drawTip(lines: Array<_Line>, x: Int, y: Int)
    {
      var w = 0;
      for (l in lines)
        w = Std.int(Math.max(w, l.length));
      x = (x + 3 + w + 2 < cols ? x + 3 : x - w - 3);
      y = Std.int(Math.max(0, Math.min(y, rows - lines.length - 2)));
      drawBox(lines, Std.int(Math.max(0, x)), y, w, lines.length);
    }

// a framed box of lines; w and h are the inside
  function drawBox(lines: Array<_Line>, x: Int, y: Int, w: Int, h: Int)
    {
      stamp([ say('┌' + StringTools.rpad('', '─', w) + '┐', FRAME) ], x, y);
      for (n in 0...h)
        {
          var l = say('│', FRAME).concat(DomText.pad((lines[n] ?? []).slice(0, w), w, null)).concat(say('│', FRAME));
          stamp([ l ], x, y + 1 + n);
        }
      stamp([ say('└' + StringTools.rpad('', '─', w) + '┘', FRAME) ], x, y + h + 1);
    }

// the developer console: its line, with the completion hint after the text
  function drawConsole()
    {
      var input: InputElement = cast document.getElementById('hud-console');
      var hint = document.querySelector('#hud-console-hint .chint-ghost');
      var isHinted = (document.getElementById('hud-console-hint').style.display != 'none');
      var line = say('> ' + input.value, 0xFFFFFF);
      DomText.put(line, '_', 0xC9A8EF, -1, true, null);
      if (hint != null && isHinted)
        DomText.put(line, hint.textContent, DIM, -1, false, null);
      stamp([ DomText.pad(line, mapW, null) ], 0, rows - 1, mapW);
    }

// an open window: its box over the dimmed map, the window tabs above, scrolled when it is taller
  function drawWindow(win: ui.UIWindow)
    {
      var el = (isChangelog() ? document.querySelector('.mm-cl') : @:privateAccess win.window);
      // a message waits for its picture, a closing window has nothing under it yet
      if (el.parentElement.style.visibility == 'hidden')
        return;
      var isPedia = (lastState == UISTATE_PEDIA);
      if (game.isStarted)
        {
          mapW = cols;
          mapH = rows;
          stamp(map.draw(cols, rows), 0, 0);
          for (l in frame)
            for (c in l)
              {
                c.fg = Css.dim(c.fg, 0.35);
                c.bg = (c.bg > 0 ? Css.dim(c.bg, 0.4) : c.bg);
                c.el = null;
              }
        }
      var isDialog = switch (lastState)
        {
          case UISTATE_MESSAGE, UISTATE_YESNO, UISTATE_CHOICE, UISTATE_DIFFICULTY, UISTATE_FINISH, UISTATE_NEWGAME: true;
          default: false;
        }
      // these take the whole screen, as the pedia does
      var isFull = switch (lastState)
        {
          case UISTATE_GOALS, UISTATE_BODY, UISTATE_LOG, UISTATE_TIMELINE, UISTATE_EVOLUTION, UISTATE_CULT: true;
          default: false;
        }
      var tabs = part('hud-buttons', cols);
      var w = cols - 4;
      var h = rows - 2 - tabs.length;
      var lines: Array<_Line>;
      if (isPedia)
        lines = layoutPedia(el, w, h);
      else
        {
          lines = trim(dom.layout(el, isFull ? w :
            Std.int(Math.min(dom.naturalWidth(el), Math.min(w, (isDialog ? 76 : 130))))));
          if (!isFull)
            {
              w = 0;
              for (l in lines)
                w = Std.int(Math.max(w, l.length));
              h = Std.int(Math.min(lines.length, h));
            }
          scrollMax = Std.int(Math.max(0, lines.length - h));
          listTargets(lines);
          scrollY = scrollToFocus(lines, scrollY, h);
          lines = lines.slice(scrollY, scrollY + h);
        }
      for (l in lines)
        for (c in l)
          if (focus != null && isPartOf(c.el, focus))
            {
              c.bg = BG_FOCUS;
              // halfway to white: dim text would sink into the mark
              c.fg = 0xFFFFFF - Css.dim(0xFFFFFF - c.fg, 0.5);
            }

      var x = (cols - w - 4) >> 1;
      var y = tabs.length + ((rows - tabs.length - h - 2) >> 1);
      if (tabs.length > 0)
        stamp(tabs, (cols - tabs[0].length) >> 1, 0);
      drawBox([ for (l in lines) DomText.pad([], 1, null).concat(l) ], x, y, w + 2, h);
      // tr: key hint drawn over a window's border: Tab selects a button, Enter presses it. Keep it short
      var hint = say(' ' + T('Tab picks, Enter presses') + ' ', DIM);
      if (targets.length > 0 &&
          hint.length <= w)
        stamp([ hint ], x + 2, y + h + 1);
      if (scrollY > 0)
        stamp([ say('▲', 0xFFFFFF) ], x + w + 3, y + 1);
      if (scrollY < scrollMax)
        stamp([ say('▼', 0xFFFFFF) ], x + w + 3, y + h);
      // the corner X
      var close = el.querySelector('.win-x');
      if (close != null)
        {
          var line: _Line = [];
          DomText.put(line, '[' + StringTools.trim(close.textContent) + ']', 0xC9A8EF, -1, false, close);
          stamp([ line ], x + w + 3 - line.length, y);
        }
      if (picker != null)
        drawChoices();
    }

// is the changelog open over the main menu? it hangs beside the menu's window, not in it
  function isChangelog(): Bool
    {
      return (lastState == UISTATE_MAINMENU && document.querySelector('.mm-cl.open') != null);
    }

// the pedia fills the screen: the list and the article side by side, each scrolled by itself. returns what is in view
  function layoutPedia(el: Element, w: Int, h: Int): Array<_Line>
    {
      var out = dom.layout(el.querySelector('.pedia-titlebar'), w);
      out.push([]);
      h -= out.length;
      var nav = el.querySelector('.pedia-nav');
      var navW = Std.int(Math.min(dom.naturalWidth(nav), Math.min(36, w * 0.4)));
      var list = dom.layout(nav, navW);
      // as wide as reads well
      var article = dom.layout(el.querySelector('.pedia-content'), Std.int(Math.min(110, w - navW - 3)));
      listTargets(list.concat(article));
      listY = scrollToFocus(list, listY, h);
      // another article starts at its top
      var active = el.querySelector('.pedia-topic.active');
      if (active != topic)
        scrollY = 0;
      topic = active;
      scrollMax = Std.int(Math.max(0, article.length - h));
      scrollY = Std.int(Math.max(0, Math.min(scrollY, scrollMax)));
      listEnd = navW + 3;
      for (y in 0...h)
        {
          var mark = (y == 0 && listY > 0 ? ' ▲ ' : y == h - 1 && listY + h < list.length ? ' ▼ ' : ' │ ');
          out.push(DomText.pad((list[listY + y] ?? []).slice(0, navW), navW, null)
            .concat(say(mark, mark == ' │ ' ? 0x33363F : 0xFFFFFF))
            .concat(article[scrollY + y] ?? []));
        }
      return out;
    }

// the choices of the open picker
  function choices(): Array<Element>
    {
      return [ for (i in 0...picker.options.length) picker.options[i] ];
    }

// the choices of the open picker, in a box under it (over it at the bottom of the screen)
  function drawChoices()
    {
      var x = -1;
      var y = 0;
      while (y < rows)
        {
          x = [ for (c in frame[y]) c.el ].indexOf(picker);
          if (x >= 0)
            break;
          y++;
        }
      // scrolled away or gone from the page
      if (x < 0)
        {
          picker = null;
          return;
        }
      var list = choices();
      var lines = [];
      var w = 0;
      for (op in list)
        {
          var line = say(' ' + DomText.optionName(cast op) + ' ', 0xE1E1E1);
          for (c in line)
            c.el = op;
          lines.push(line);
          w = Std.int(Math.max(w, line.length));
        }
      for (i in 0...lines.length)
        for (c in DomText.pad(lines[i], w, list[i]))
          c.bg = (i == choice ? BG_FOCUS : -1);
      var h = Std.int(Math.min(lines.length, rows - 2));
      var from = Std.int(Math.max(0, choice - h + 1));
      drawBox(lines.slice(from, from + h), Std.int(Math.min(x, cols - w - 2)),
        (y + h + 2 < rows ? y + 1 : Std.int(Math.max(0, y - h - 2))), w, h);
    }

// drop the blank lines at both ends
  static function trim(lines: Array<_Line>): Array<_Line>
    {
      var isBlank = function(l: _Line)
        {
          for (c in l)
            if (c.ch != ' ')
              return false;
          return true;
        };
      while (lines.length > 0 && isBlank(lines[0]))
        lines.shift();
      while (lines.length > 0 && isBlank(lines[lines.length - 1]))
        lines.pop();
      return lines;
    }

// mark what the mouse is on, and show its hint
  function drawHover()
    {
      if (hover == null ||
          !hover.isConnected)
        return;
      var on = clickable(hover);
      if (on != null && on != focus)
        for (l in frame)
          for (c in l)
            if (isPartOf(c.el, on))
              c.bg = BG_HOVER;
      var tip = hover.closest('[data-tip]');
      if (tip != null)
        drawTip(dom.wrapText(tip.getAttribute('data-tip'), 40), mouseX, mouseY);
    }

// ===================================  PICKING  =====================================

// what a click on this element would press: the nearest box with the hand cursor, else with a click handler
  function clickable(el: Element): Element
    {
      var e = el;
      while (e != null)
        {
          if (e.tagName == 'INPUT' ||
              e.tagName == 'SELECT' ||
              e.tagName == 'OPTION' ||
              css.getOwn(e, 'cursor').indexOf('pointer') >= 0)
            return e;
          e = e.parentElement;
        }
      e = el;
      while (e != null && e.id != 'canvas')
        {
          // a grid that handles its cells' clicks is not one big button
          if (e.onclick != null)
            return (e.textContent.length < 200 ? e : null);
          e = e.parentElement;
        }
      return null;
    }

// does this belong to what is picked? a box laid over it to press by itself does not: NOOB in the EASY strip
  function isPartOf(el: Element, on: Element): Bool
    {
      if (el == null ||
          !on.contains(el))
        return false;
      var e = clickable(el);
      return e == on || !on.contains(e) || css.getOwn(e, 'position') != 'absolute';
    }

// what Tab walks: everything to press in the window, in reading order
  function listTargets(lines: Array<_Line>)
    {
      var seen = new js.lib.Set<Element>();
      var last: Element = null;
      for (l in lines)
        for (c in l)
          {
            if (c.el == null || c.el == last)
              continue;
            last = c.el;
            var e = clickable(c.el);
            // the letters of the options title are for the mouse to find
            if (e != null &&
                !seen.has(e) &&
                e.closest('.options-title') == null)
              {
                seen.add(e);
                targets.push(e);
              }
          }
      // the page was rebuilt: the same place in the new list
      if (focusIndex < 0)
        return;
      var i = targets.indexOf(focus);
      focusIndex = (i >= 0 ? i : Std.int(Math.min(focusIndex, targets.length - 1)));
      focus = targets[focusIndex];
    }

// how far to scroll lines, h of them in view: from where they are, to the picked element once it moved
  function scrollToFocus(lines: Array<_Line>, from: Int, h: Int): Int
    {
      if (isFocusMoved && focus != null)
        {
          isFocusMoved = false;
          for (y in 0...lines.length)
            if (Lambda.exists(lines[y], function(c) return c.el != null && focus.contains(c.el)))
              {
                from = Std.int(Math.max(y - h + 1, Math.min(from, y)));
                break;
              }
        }
      return Std.int(Math.max(0, Math.min(from, lines.length - h)));
    }
  var isFocusMoved: Bool = false;

// move the Tab focus
  function moveFocus(dir: Int)
    {
      if (targets.length == 0)
        return;
      focusIndex = (focusIndex < 0 ? (dir > 0 ? 0 : targets.length - 1) :
        (focusIndex + dir + targets.length) % targets.length);
      focus = targets[focusIndex];
      isFocusMoved = true;
      setHover(focus);
    }

// send a mouse event to an element, bubbling like the browser's
  function send(el: Element, type: String, bubbles = true, shift = false)
    {
      el.dispatchEvent(new js.html.MouseEvent(type, {
        bubbles: bubbles,
        cancelable: true,
        shiftKey: shift,
      }));
    }

// the mouse or the focus is on another element: tell the page, whose windows show details on hover
  function setHover(el: Element)
    {
      if (el == hover)
        return;
      var old = hover;
      hover = el;
      if (old != null && old.isConnected)
        {
          send(old, 'mouseout');
          var e = old;
          while (e != null && (el == null || !e.contains(el)))
            {
              send(e, 'mouseleave', false);
              send(e, 'pointerleave', false);
              e = e.parentElement;
            }
        }
      if (el == null)
        return;
      send(el, 'mouseover');
      var e = el;
      while (e != null && (old == null || !e.contains(old)))
        {
          send(e, 'mouseenter', false);
          send(e, 'pointerenter', false);
          e = e.parentElement;
        }
    }

// press an element. at: how far along its width, 0..1, for a slider. dir: -1 picks backwards
  function press(el: Element, shift = false, at = -1.0, dir = 1)
    {
      var box = (el.tagName == 'LABEL' ? el.querySelector('input') : null);
      var c = (box != null ? box : clickable(el) ?? el);
      if (c.tagName == 'SELECT')
        {
          picker = cast c;
          choice = picker.selectedIndex;
          return;
        }
      if (c.tagName == 'INPUT')
        {
          var input: InputElement = cast c;
          switch (input.type)
            {
              case 'checkbox', 'radio':
                input.checked = (input.type == 'radio' || !input.checked);
              case 'range':
                var min = Std.parseFloat(input.min);
                var max = Std.parseFloat(input.max);
                var step = Std.parseFloat(input.step);
                var v = (at >= 0 ? min + (max - min) * at : input.valueAsNumber + dir * step);
                v = Math.max(min, Math.min(max, min + Math.round((v - min) / step) * step));
                // no float tails: 0.30000000000000004
                input.value = '' + Std.parseFloat(js.Syntax.code("{0}.toFixed(4)", v));
              default:
                field = input;
                return;
            }
          send(c, 'input');
          send(c, 'change');
          return;
        }
      send(el, 'mousedown');
      send(el, 'click', true, shift);
    }

// close the open picker on the marked choice
  function pickChoice()
    {
      var select = picker;
      picker = null;
      if (choice == select.selectedIndex)
        return;
      select.selectedIndex = choice;
      send(select, 'input');
      send(select, 'change');
    }

// mark another choice of the open picker
  function moveChoice(dir: Int)
    {
      choice = Std.int(Math.max(0, Math.min(choice + dir, picker.options.length - 1)));
    }

// ====================================  MOUSE  ======================================

// a mouse report: the button code, the cell, pressed or released
  function onMouse(b: Int, x: Int, y: Int, isDown: Bool)
    {
      mouseX = x;
      mouseY = y;
      if (isDown && b & 96 == 0)
        isHelp = false;
      if (picker != null)
        {
          onChoiceMouse(b, isDown);
          return;
        }
      // the wheel
      if (b & 64 != 0)
        {
          var d = (b & 1 == 0 ? -3 : 3);
          if (game.ui.state == UISTATE_PEDIA &&
              x < listEnd)
            listY += d;
          else if (game.ui.state != UISTATE_DEFAULT)
            scrollY = Std.int(Math.max(0, Math.min(scrollY + d, scrollMax)));
          else panelY = Std.int(Math.max(0, panelY + d));
          return;
        }
      var cell = (frame[y] != null ? frame[y][x] : null);
      var el = (cell != null ? cell.el : null);
      var isMap = (el != null && el.id == 'canvas');
      if (isMap)
        {
          isLooking = false;
          lookAt(map.left + x, map.top + y);
          setHover(null);
        }
      else
        {
          if (!isLooking)
            lookAway();
          setHover(el);
        }
      // movement and releases
      if (b & 32 != 0 ||
          !isDown ||
          el == null)
        return;
      if (isMap)
        {
          // the right button only looks
          if (b & 3 == 0)
            clickMap();
          return;
        }
      field = null;
      focus = null;
      focusIndex = -1;
      // where on a slider
      var c = clickable(el);
      var from = x;
      var to = x;
      while (from > 0 && frame[y][from - 1].el == el)
        from--;
      while (to < cols - 1 && frame[y][to + 1].el == el)
        to++;
      var at = (c != null && c.tagName == 'INPUT' && to > from ? (x - from - 1) / (to - from - 2) : -1.0);
      press(el, b & 4 != 0, (at < 0 ? at : Math.min(at, 1)), (b & 3 == 2 ? -1 : 1));
    }

// the mouse while a picker is open: over a choice it marks it, a press takes it, a press outside only closes the box
  function onChoiceMouse(b: Int, isDown: Bool)
    {
      if (b & 64 != 0)
        {
          moveChoice(b & 1 == 0 ? -1 : 1);
          return;
        }
      var cell = (frame[mouseY] != null ? frame[mouseY][mouseX] : null);
      var i = (cell != null ? choices().indexOf(cell.el) : -1);
      if (i >= 0)
        choice = i;
      if (!isDown || b & 32 != 0)
        return;
      if (i >= 0)
        pickChoice();
      else picker = null;
    }

// point the game's own mouse at a map cell: path preview, targeting, base cursor, region tooltip
  function lookAt(x: Int, y: Int)
    {
      if (look != null &&
          look.x == x &&
          look.y == y)
        return;
      look = { x: x, y: y };
      sendMap('mousemove', x, y);
    }

// look at no map cell: the game hears of a mouse off its map, or a path to the last cell would stay
  function lookAway()
    {
      look = null;
      sendMap('mousemove', -1, -1);
    }

// click the map cell looked at
  function clickMap()
    {
      sendMap('mousemove', look.x, look.y);
      sendMap('click', look.x, look.y);
    }

// a mouse event over a map cell, in the canvas pixels ui.Mouse.getXY reads back
  function sendMap(type: String, x: Int, y: Int)
    {
      var half = Const.TILE_SIZE >> 1;
      game.ui.canvas.dispatchEvent(new js.html.MouseEvent(type, {
        clientX: x * Const.TILE_SIZE + half - game.scene.cameraX,
        clientY: y * Const.TILE_SIZE + half - game.scene.cameraY,
      }));
    }

// ===================================  KEYBOARD  ====================================

  // final letter of a CSI or SS3 sequence -> browser key
  static var FINALS = [
    'A' => 'ArrowUp', 'B' => 'ArrowDown', 'C' => 'ArrowRight', 'D' => 'ArrowLeft',
    'H' => 'Home', 'F' => 'End', 'E' => 'Numpad5', 'G' => 'Numpad5', 'Z' => 'BackTab',
    'P' => 'F1', 'Q' => 'F2', 'R' => 'F3', 'S' => 'F4', 'M' => 'Enter',
  ];
  // number of a CSI n ~ sequence -> browser key
  static var TILDES = [
    1 => 'Home', 2 => 'Insert', 3 => 'Delete', 4 => 'End', 5 => 'PageUp', 6 => 'PageDown', 7 => 'Home', 8 => 'End',
    11 => 'F1', 12 => 'F2', 13 => 'F3', 14 => 'F4', 15 => 'F5', 17 => 'F6', 18 => 'F7', 19 => 'F8',
    20 => 'F9', 21 => 'F10', 23 => 'F11', 24 => 'F12',
  ];
  // the keypad with NumLock off walks diagonally, as its numbers do in the 3D version
  static var KEYPAD = [ 'Home' => 'Numpad7', 'PageUp' => 'Numpad9', 'End' => 'Numpad1', 'PageDown' => 'Numpad3' ];

// raw input: split it into mouse reports and keys
  function onData(data: String)
    {
      if (escTimer != null)
        {
          escTimer.stop();
          escTimer = null;
        }
      pending += data;
      while (pending != '')
        {
          var n = next(pending);
          // an escape sequence cut in the middle; a lone Escape is the key once nothing follows it
          if (n == 0)
            {
              escTimer = haxe.Timer.delay(function() {
                escTimer = null;
                if (pending == '\x1b')
                  onKey(key('Escape', 'Escape'));
                pending = '';
                touch();
              }, 30);
              break;
            }
          pending = pending.substr(n);
        }
      touch();
    }

  static function key(k: String, code: String, mod = 0): _Key
    {
      return {
        key: k,
        code: code,
        shift: mod & 1 != 0,
        alt: mod & 2 != 0,
        ctrl: mod & 4 != 0,
      };
    }

// read one key or mouse report off the start of the input and act on it; returns its length, 0 when it is cut short
  function next(s: String): Int
    {
      if (s.charAt(0) != '\x1b')
        {
          // a whole character, even outside the first plane
          var ch: String = js.Syntax.code("String.fromCodePoint({0}.codePointAt(0))", s);
          onKey(letter(ch, 0));
          return ch.length;
        }
      if (s.length == 1)
        return 0;
      var mouse = ~/^\x1b\[<(\d+);(\d+);(\d+)([Mm])/;
      if (mouse.match(s))
        {
          onMouse(Std.parseInt(mouse.matched(1)), Std.parseInt(mouse.matched(2)) - 1,
            Std.parseInt(mouse.matched(3)) - 1, mouse.matched(4) == 'M');
          return mouse.matched(0).length;
        }
      var csi = ~/^\x1b(\[|O)([\d;<?]*)([A-Za-z~])/;
      if (csi.match(s))
        {
          var args = csi.matched(2).split(';');
          var mod = (args.length > 1 ? Std.parseInt(args[1]) - 1 : 0);
          var k = (csi.matched(3) == '~' ? TILDES.get(Std.parseInt(args[0])) : FINALS.get(csi.matched(3)));
          if (k == 'BackTab')
            onKey(key('Tab', 'Tab', 1));
          else if (k != null)
            onKey(key(k, k, mod));
          return csi.matched(0).length;
        }
      // the start of one of those
      if (~/^\x1b(\[|O)[\d;<?]*$/.match(s))
        return 0;
      // Alt and a letter
      if (s.charAt(1) != '\x1b')
        {
          onKey(letter(s.charAt(1), 2));
          return 2;
        }
      onKey(key('Escape', 'Escape'));
      return 1;
    }

// a plain character as a key press; code is the US layout's, as the game's own hotkeys read it
  static function letter(ch: String, mod: Int): _Key
    {
      switch (ch)
        {
          case '\r', '\n':
            return key('Enter', 'Enter', mod);
          case '\t':
            return key('Tab', 'Tab', mod);
          case '\x7f', '\x08':
            return key('Backspace', 'Backspace', mod);
          case ' ':
            return key(' ', 'Space', mod);
        }
      var c = StringTools.fastCodeAt(ch, 0);
      if (c < 27)
        {
          ch = String.fromCharCode(c + 96);
          return key(ch, 'Key' + ch.toUpperCase(), mod | 4);
        }
      if (ch >= '0' && ch <= '9')
        return key(ch, 'Digit' + ch, mod);
      var digit = ')!@#$%^&*('.indexOf(ch);
      if (digit >= 0)
        return key(ch, 'Digit' + digit, mod | 1);
      if (~/^[a-zA-Z]$/.match(ch))
        return key(ch, 'Key' + ch.toUpperCase(), mod | (ch == ch.toUpperCase() ? 1 : 0));
      return key(ch, '', mod);
    }

// a key press: the terminal's own first (typing, focus, scrolling, looking), the rest is the game's
  function onKey(k: _Key)
    {
      if (k.ctrl && k.key == 'c')
        {
          quit();
          return;
        }
      if (game.ui.hud.consoleVisible())
        {
          type(cast document.getElementById('hud-console'), k);
          return;
        }
      if (field != null)
        {
          if (k.key != 'Escape' && k.key != 'Enter' && k.key != 'Tab')
            {
              type(field, k);
              return;
            }
          field = null;
          if (k.key != 'Tab')
            return;
        }
      if (game.ui.state != UISTATE_DEFAULT)
        {
          if (onWindowKey(k))
            return;
        }
      else if (isHelp)
        {
          isHelp = false;
          return;
        }
      else if (isLooking)
        {
          onLookKey(k);
          return;
        }
      // the side panel, when it is longer than the screen
      else if (k.key == '[' || k.key == ']')
        {
          panelY += (k.key == '[' ? -5 : 5);
          return;
        }
      else if (k.key == '?')
        {
          isHelp = true;
          return;
        }
      else if (k.key == 'v' &&
          game.ui.hud.state == HUD_DEFAULT)
        {
          isLooking = true;
          lookAt((game.location == LOCATION_AREA ? game.playerArea.x : game.playerRegion.x),
            (game.location == LOCATION_AREA ? game.playerArea.y : game.playerRegion.y));
          return;
        }
      // the game has the key: a cell looked at with the mouse is old news once the player moves
      look = null;
      if (KEYPAD.exists(k.key))
        k = key(KEYPAD[k.key], KEYPAD[k.key]);
      // no terminal sends Ctrl and a digit: a digit alone uses the inventory, unless b is pressed before it
      if (game.ui.state == UISTATE_BODY &&
          StringTools.startsWith(k.code, 'Digit') &&
          !k.shift &&
          !k.alt &&
          @:privateAccess (cast game.ui.getComponent(UISTATE_BODY) : ui.Body).actionPrefix == null)
        k.ctrl = true;
      forward(k);
    }

// hand a key to the game: down and up, a terminal reports only the press
  function forward(k: _Key)
    {
      var e = {
        key: k.key,
        code: k.code,
        keyCode: 0,
        altKey: k.alt,
        ctrlKey: k.ctrl,
        shiftKey: k.shift,
        target: document.body,
        preventDefault: function() {},
        stopPropagation: function() {},
      };
      document.onkeydown(cast e);
      document.onkeyup(cast e);
      map.mark();
    }

// keys over an open window; true when used up
  function onWindowKey(k: _Key): Bool
    {
      if (picker != null)
        {
          switch (k.key)
            {
              case 'ArrowUp', 'ArrowLeft', 'ArrowDown', 'ArrowRight':
                moveChoice(k.key == 'ArrowUp' || k.key == 'ArrowLeft' ? -1 : 1);
              case 'Tab':
                moveChoice(k.shift ? -1 : 1);
              case 'Enter', ' ':
                pickChoice();
              default:
                picker = null;
            }
          return true;
        }
      switch (k.key)
        {
          case 'Tab':
            moveFocus(k.shift ? -1 : 1);
            return true;
          case 'Enter', ' ':
            // the menu under the changelog keeps still
            if (focus == null)
              return isChangelog();
            press(focus);
            return true;
          case 'ArrowLeft', 'ArrowRight':
            if (focus == null ||
                (focus.tagName != 'INPUT' && focus.tagName != 'SELECT'))
              return false;
            press(focus, false, -1, (k.key == 'ArrowLeft' ? -1 : 1));
            return true;
          case 'ArrowUp', 'ArrowDown':
            // the menus walk their own items
            if ((lastState == UISTATE_MAINMENU && !isChangelog()) ||
                lastState == UISTATE_NEWGAME)
              return false;
            scrollY += (k.key == 'ArrowUp' ? -1 : 1);
          case 'PageUp':
            scrollY -= rows - 6;
          case 'PageDown':
            scrollY += rows - 6;
          case 'Home':
            scrollY = 0;
          case 'End':
            scrollY = scrollMax;
          default:
            return false;
        }
      scrollY = Std.int(Math.max(0, Math.min(scrollY, scrollMax)));
      return true;
    }

// keys while looking around the map
  function onLookKey(k: _Key)
    {
      var x = look.x;
      var y = look.y;
      switch (k.key)
        {
          case 'ArrowLeft': x--;
          case 'ArrowRight': x++;
          case 'ArrowUp': y--;
          case 'ArrowDown': y++;
          case 'Home':
            x--;
            y--;
          case 'PageUp':
            x++;
            y--;
          case 'End':
            x--;
            y++;
          case 'PageDown':
            x++;
            y++;
          case 'Enter':
            isLooking = false;
            clickMap();
            look = null;
            return;
          default:
            isLooking = false;
            lookAway();
            return;
        }
      if (x >= map.left &&
          y >= map.top &&
          x < map.left + mapW &&
          y < map.top + mapH)
        lookAt(x, y);
    }

// type into a text field the way the browser does: its keydown first, then the edit and its input event
  function type(el: InputElement, k: _Key)
    {
      var isStopped = false;
      var e = {
        key: k.key,
        code: k.code,
        altKey: k.alt,
        ctrlKey: k.ctrl,
        shiftKey: k.shift,
        preventDefault: function() isStopped = true,
      };
      // the caret is always at the end
      el.selectionStart = el.selectionEnd = el.value.length;
      if (el.onkeydown != null)
        el.onkeydown(cast e);
      if (isStopped)
        return;
      if (k.key == 'Backspace')
        el.value = el.value.substr(0, el.value.length - 1);
      else if (k.code != k.key && !k.ctrl && !k.alt)
        el.value += k.key;
      else return;
      if (el.oninput != null)
        el.oninput(null);
    }
}
