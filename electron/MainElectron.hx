// main electron entry-point

import haxe.Json;
import js.Node;
import js.Node.__dirname;
import js.node.ChildProcess;
import js.node.Fs;
import js.node.Path;
import electron.main.App;
import electron.main.BrowserWindow;
import electron.main.IpcMain;
import electron.main.Protocol;
import electron.Shell;
import HostFiles.mlog;
import mods.ModInfo;

class MainElectron
{
  // Steam app id — assigned by Valve for "Parasite" on Steam
  static inline var STEAM_APPID = 1920320;

  static var win: BrowserWindow;
  // steamworks.js native module ref + init status. null = module load failed
  // (missing dep, ABI mismatch); steamClient = null means init failed (no
  // Steam client running, wrong appid, sandbox refused). sideload path stays
  // functional regardless — workshop discovery is best-effort
  static var steamworks: Dynamic = null;
  static var steamClient: Dynamic = null;
  // resolved once at App.ready: true if a .debug sentinel file exists in cwd.
  // gates devtools, native menu, host:debug:* IPC, and propagates to renderer
  // via host:boot return for Const.isDebug
  static var isDebug: Bool = false;

  // size caps (bytes)
  static inline var CAP_IMAGE_B64 = 16 * 1024 * 1024;
  static inline var CAP_DEBUG_TEXT = 16 * 1024 * 1024;

// ensure electron user data directory exists
  static function ensureUserDataPath()
    {
      var path = App.getPath('userData');
      if (!Fs.existsSync(path))
        Fs.mkdirSync(path);
    }

// Steam API language names -> our language codes (only codes with a lang file are ever used)
  static var STEAM_LANGS = [
    'english' => 'en',
    'french' => 'fr',
    'german' => 'de',
    'spanish' => 'es',
    'latam' => 'es',
    'italian' => 'it',
    'polish' => 'pl',
    'brazilian' => 'pt-BR',
    'portuguese' => 'pt-BR',
    'russian' => 'ru',
    'ukrainian' => 'uk',
    'turkish' => 'tr',
    'czech' => 'cs',
    'hungarian' => 'hu',
    'romanian' => 'ro',
    'dutch' => 'nl',
    'schinese' => 'zh-CN',
    'tchinese' => 'zh-TW',
    'japanese' => 'ja',
    'koreana' => 'ko',
  ];

// the Steam game language as one of our codes, null without Steam
  static function steamLang(): String
    {
      if (steamClient == null)
        return null;
      try {
        return STEAM_LANGS.get(steamClient.apps.currentGameLanguage());
      }
      catch (e: Dynamic)
        {
          mlog('[lang] steam language read failed: ' + e);
          return null;
        }
    }

// debug-only write dir under userData/debug
  static function debugDir(): String
    {
      ensureUserDataPath();
      var dir = Path.join(App.getPath('userData'), 'debug');
      if (!Fs.existsSync(dir))
        Fs.mkdirSync(dir);
      return dir;
    }

// mime lookup for mod:// served files; null on unknown extension
  static function mimeFor(p: String): String
    {
      var lower = p.toLowerCase();
      if (StringTools.endsWith(lower, '.js'))
        return 'text/javascript';
      // .map served as JSON so devtools can fetch entry.js.map and rewrite
      // mod stacks to Entry.hx:LINE (otherwise 415s and stacks stay as entry.js)
      if (StringTools.endsWith(lower, '.json') ||
          StringTools.endsWith(lower, '.map'))
        return 'application/json';
      if (StringTools.endsWith(lower, '.png'))
        return 'image/png';
      if (StringTools.endsWith(lower, '.jpg') ||
          StringTools.endsWith(lower, '.jpeg'))
        return 'image/jpeg';
      if (StringTools.endsWith(lower, '.mp3'))
        return 'audio/mpeg';
      if (StringTools.endsWith(lower, '.css'))
        return 'text/css';
      // fonts — bundled mod webfonts loaded via @font-face url() in mod.css
      if (StringTools.endsWith(lower, '.ttf'))
        return 'font/ttf';
      if (StringTools.endsWith(lower, '.otf'))
        return 'font/otf';
      if (StringTools.endsWith(lower, '.woff2'))
        return 'font/woff2';
      if (StringTools.endsWith(lower, '.woff'))
        return 'font/woff';
      return null;
    }

// scan all mod sources and populates modsList + modsByID.
// sideload first (sideload wins id collisions for dev workflow), workshop after
  static function scanMods()
    {
      HostFiles.scanSideload(Path.dirname(App.getPath('exe')));
      scanWorkshopMods(HostFiles.modsList, HostFiles.modsByID);
      HostFiles.logMods();
    }

// best-effort require of steamworks.js native module. failure = log + null.
// expected misses: dep not installed, ABI mismatch with current Electron build.
// caller must check steamworks != null before steamInit(). a .steam-disabled sentinel in cwd (game
// install dir, like .debug) skips it outright: no overlay, no init, no workshop, no steam_appid.txt
  static function loadSteamworks()
    {
      if (Fs.existsSync(Path.join(Node.process.cwd(), '.steam-disabled')))
        {
          mlog('[steam] .steam-disabled found, steam not initialised');
          return;
        }
      try {
        steamworks = js.Syntax.code("require('steamworks.js')");
        mlog('[steam] steamworks.js loaded');
      }
      catch (e: Dynamic) {
        steamworks = null;
        mlog('[steam] steamworks.js require failed: ' + e + ' (workshop disabled)');
      }
    }

// drop steam_appid.txt next to exe so steamworks.init works without
// Steam client launching the binary (per mod-design.md §12 dev-build note)
  static function writeSteamAppidFile()
    {
      if (steamworks == null) return;
      try {
        var exeDir = Path.dirname(App.getPath('exe'));
        var p = Path.join(exeDir, 'steam_appid.txt');
        Fs.writeFileSync(p, '' + steamAppID());
      }
      catch (e: Dynamic) {
        mlog('[steam] steam_appid.txt write failed: ' + e);
      }
    }

// the app id Steam launched us under (the demo is its own app, 1982220), else the full game's
  static function steamAppID(): Int
    {
      var env = Node.process.env.get('SteamAppId');
      return (env != null ? Std.parseInt(env) : STEAM_APPID);
    }

// enable Steam in-game overlay (Shift+Tab). MUST run pre-ready: appends
// chromium switches (in-process-gpu, disable-direct-composition) consumed
// before GPU process starts. Also installs a 60Hz frame-invalidator on each
// BrowserWindow so the overlay repaints over our canvas-driven UI.
  static function enableSteamOverlay()
    {
      if (steamworks == null) return;
      try {
        steamworks.electronEnableSteamOverlay();
        mlog('[steam] overlay enabled');
      }
      catch (e: Dynamic) {
        mlog('[steam] overlay enable failed: ' + e);
      }
    }

// init steamworks.js with our app id. on failure (no client, sandbox blocked,
// missing module) log + skip workshop. sideload still works.
  static function steamInit()
    {
      if (steamworks == null) return;
      try {
        steamClient = steamworks.init(steamAppID());
        mlog('[steam] init OK (appid=' + steamAppID() + ')');
      }
      catch (e: Dynamic) {
        steamClient = null;
        mlog('[steam] init failed: ' + e + ' (workshop disabled)');
      }
    }

// enumerate subscribed workshop items via steamworks.js workshop.* surface.
// not-installed → trigger download + skip this boot; needs-update →
// trigger download + load current; installed → loadManifest on installInfo().folder
  static function scanWorkshopMods(out: Array<ModInfo>, byID: haxe.DynamicAccess<ModInfo>)
    {
      if (steamClient == null) {
        mlog('[mods] workshop: skipped (Steam not ready)');
        return;
      }
      var workshop: Dynamic = steamClient.workshop;
      if (workshop == null) {
        mlog('[mods] workshop: steamworks.js exposes no workshop surface');
        return;
      }

      // getSubscribedItems() → array of published file ids (64-bit ints as strings)
      var ids: Array<Dynamic>;
      try { ids = workshop.getSubscribedItems(); }
      catch (e: Dynamic) {
        mlog('[mods] workshop: getSubscribedItems threw: ' + e);
        return;
      }
      if (ids == null) ids = [];
      mlog('[mods] workshop: ' + ids.length + ' subscribed item(s)');

      // ITEM_STATE_INSTALLED=4, NEEDS_UPDATE=8, DOWNLOADING=16
      for (id in ids)
        {
          var idStr: String = '' + id;
          var state: Int;
          try { state = workshop.state(id); }
          catch (e: Dynamic) {
            mlog('[mods] workshop[' + idStr + ']: state threw: ' + e);
            continue;
          }
          // not installed yet — kick off download, skip this boot
          if ((state & 4) == 0) {
            try { workshop.download(id, false); }
            catch (e: Dynamic) {}
            mlog('[mods] workshop[' + idStr + ']: not installed, download queued (load next launch)');
            continue;
          }

          // stale — load current version, kick update for next boot
          if ((state & 8) != 0) {
            try { workshop.download(id, false); }
            catch (e: Dynamic) {}
            mlog('[mods] workshop[' + idStr + ']: stale, update queued');
          }

          // installed — get install info
          var info: Dynamic;
          try { info = workshop.installInfo(id); }
          catch (e: Dynamic) {
            mlog('[mods] workshop[' + idStr + ']: installInfo threw: ' + e);
            continue;
          }
          if (info == null || info.folder == null) {
            mlog('[mods] workshop[' + idStr + ']: no installInfo, skip');
            continue;
          }

          // load + validate manifest from this folder
          var mod = HostFiles.loadManifest(info.folder, 'workshop');
          if (mod == null) continue;
          mod.workshopID = idStr;
          // id collision: keep workshop entry visible in UI but mark shadowed.
          // sideload wins for load (dev workflow); ModRegistry skips shadowed.
          if (byID.exists(mod.id))
            {
              var by = byID.get(mod.id);
              mod.shadowedBy = by.source;
              mlog('[mods] workshop[' + idStr + ']: id ' + mod.id +
                ' shadowed by ' + by.source + ' @ ' + by.rootDir);
              out.push(mod);
              continue;
            }
          byID.set(mod.id, mod);
          out.push(mod);
        }
    }

// register mod:// scheme privileges (must run BEFORE App.ready)
// corsEnabled:true required for dynamic `import('mod://...')` from file:// origin
  static function registerModSchemePrivileges()
    {
      Protocol.registerSchemesAsPrivileged([
        untyped { scheme: 'mod', privileges: {
          standard: true,
          secure: true,
          supportFetchAPI: true,
          corsEnabled: true,
          stream: true,
        }}
      ]);
    }

// register mod:// protocol handler (after App.ready, after scanMods)
  static function registerModProtocolHandler()
    {
      Protocol.handle('mod', function(req: Dynamic): Dynamic {
        // resolve to disk path
        var abs = HostFiles.resolveModRequest(req.url);
        if (abs == null)
          return js.Syntax.code("new Response('not found', { status: 404 })");

        // determine mime type from extension
        var mime = mimeFor(abs);
        if (mime == null)
          return js.Syntax.code("new Response('unsupported type', { status: 415 })");

        // read file and serve
        var buf: Dynamic;
        try { buf = Fs.readFileSync(abs); }
        catch (e: Dynamic) {
          return js.Syntax.code("new Response('read error', { status: 500 })");
        }
        // no-store: prevents Chromium from serving stale cached responses across
        // renderer reloads (Ctrl+F5). Engine loads assets once into JS heap, so
        // this only affects cold fetches — no per-frame refetch cost
        return js.Syntax.code(
          "new Response({0}, { status: 200, headers: { 'content-type': {1}, 'access-control-allow-origin': '*', 'cache-control': 'no-store' } })",
          buf, mime);
      });
    }

// register all host:* IPC handlers
  static function registerHostHandlers()
    {
      // boot info: platform
      IpcMain.on('host:boot', function(e) {
        if (Node.process.platform == 'darwin')
          ensureUserDataPath();
        untyped e.returnValue = {
          platform: Node.process.platform,
          isDebug: isDebug,
        };
      });

      // settings
      IpcMain.on('host:settings:read', function(e) {
        untyped e.returnValue = HostFiles.settingsRead();
      });
      IpcMain.on('host:settings:write', function(e: Dynamic, data: Dynamic) {
        e.returnValue = HostFiles.settingsWrite(data);
      });

      // active language + its lang file
      IpcMain.on('host:lang', function(e) {
        untyped e.returnValue = HostFiles.langBoot(steamLang);
      });

      // profile
      IpcMain.on('host:profile:read', function(e) {
        untyped e.returnValue = HostFiles.profileRead();
      });
      IpcMain.on('host:profile:write', function(e: Dynamic, data: Dynamic) {
        e.returnValue = HostFiles.profileWrite(data);
      });
      IpcMain.on('host:profile:exists', function(e) {
        untyped e.returnValue = HostFiles.profileExists();
      });

      // save slots
      IpcMain.on('host:save:read', function(e: Dynamic, slotID: Dynamic) {
        e.returnValue = HostFiles.saveRead(slotID);
      });
      IpcMain.on('host:save:write', function(e: Dynamic, slotID: Dynamic, data: Dynamic) {
        e.returnValue = HostFiles.saveWrite(slotID, data);
      });
      IpcMain.on('host:save:exists', function(e: Dynamic, slotID: Dynamic) {
        e.returnValue = HostFiles.saveExists(slotID);
      });
      IpcMain.on('host:save:readMeta', function(e: Dynamic, slotID: Dynamic) {
        e.returnValue = HostFiles.saveReadMeta(slotID);
      });
      IpcMain.on('host:save:writeMeta', function(e: Dynamic, slotID: Dynamic, data: Dynamic) {
        e.returnValue = HostFiles.saveWriteMeta(slotID, data);
      });
      IpcMain.on('host:save:delete', function(e: Dynamic, slotID: Dynamic) {
        e.returnValue = HostFiles.saveDelete(slotID);
      });

      // console history
      IpcMain.on('host:console:read', function(e) {
        untyped e.returnValue = HostFiles.historyRead();
      });
      IpcMain.on('host:console:write', function(e: Dynamic, data: Dynamic) {
        e.returnValue = HostFiles.historyWrite(data);
      });
      IpcMain.on('host:console:exists', function(e) {
        untyped e.returnValue = HostFiles.historyExists();
      });

      // exception log append
      IpcMain.on('host:log:append', function(e: Dynamic, line: Dynamic) {
        e.returnValue = HostFiles.logAppend(line);
      });

      // mods list: returns cached scan from App.ready. Use host:mods:rescan
      // to refresh from disk (e.g. dev workflow with added/removed folders).
      IpcMain.on('host:mods:list', function(e) {
        untyped e.returnValue = HostFiles.modsList;
      });

      // explicit rescan: re-enumerates sideload + workshop, returns fresh list
      IpcMain.on('host:mods:rescan', function(e) {
        scanMods();
        untyped e.returnValue = HostFiles.modsList;
      });

      // open sideload mods folder in OS file manager.
      // creates <exeDir>/mods if missing so opening always succeeds.
      IpcMain.on('host:mods:openFolder', function(e) {
        try
          {
            var exeDir = Path.dirname(App.getPath('exe'));
            var dir = Path.join(exeDir, 'mods');
            if (!HostFiles.safeExists(dir))
              Fs.mkdirSync(dir);
            Shell.openPath(dir);
            untyped e.returnValue = true;
          }
        catch (err: Dynamic)
          {
            mlog('[mods] openFolder failed: ' + err);
            untyped e.returnValue = false;
          }
      });

      // open external url; only steam:// and https://steamcommunity.com/
      // accepted (used by Mods UI for workshop pages + browse-workshop).
      IpcMain.on('host:shell:openExternal', function(e, url: Dynamic) {
        if (!Std.isOfType(url, String))
          {
            untyped e.returnValue = false;
            return;
          }
        var s: String = cast url;
        var ok = StringTools.startsWith(s, 'steam://') ||
                 StringTools.startsWith(s, 'https://steamcommunity.com/');
        if (!ok)
          {
            untyped e.returnValue = false;
            return;
          }
        try
          {
            Shell.openExternal(s);
            untyped e.returnValue = true;
          }
        catch (err: Dynamic)
          {
            mlog('[shell] openExternal failed: ' + err);
            untyped e.returnValue = false;
          }
      });

      // steam active: init at boot succeeded (client running + account owns the app)
      IpcMain.on('host:steam:active', function(e) {
        untyped e.returnValue = (steamClient != null);
      });

      // sound asset listing
      IpcMain.on('host:assets:listSounds', function(e) {
        untyped e.returnValue = HostFiles.listSounds();
      });

      // window control
      IpcMain.handle('host:quit', function(e) {
        App.quit();
      });
      // reload the renderer (language change): location.reload() is a navigation, and will-navigate
      // blocks every navigation in the window, so the page cannot do it itself
      IpcMain.handle('host:reload', function(e) {
        win.webContents.reload();
      });
      // minimise/restore, for driving the game over CDP: a minimised window stops compositing, so
      // every PAGE call (evaluate_script, take_screenshot) hangs until the debugger's own timeout
      // while browser-level calls still answer. That makes it useful — the window can be parked out
      // of the way through a build and woken for the next measurement — and makes it a trap, so
      // docs/debug-surface.md carries the rule: raise BEFORE touching the page, never poke it down
      IpcMain.handle('host:window:minimize', function(e) {
        win.minimize();
      });
      // restore() alone leaves the window unfocused on some window managers, and an unfocused window
      // throttles to ~1fps — which silently corrupts any timing measured right after the wake
      IpcMain.handle('host:window:restore', function(e) {
        win.restore();
        win.focus();
      });
      IpcMain.handle('host:window:isMinimized', function(e) {
        return win.isMinimized();
      });

      // debug-only writes: handlers always registered, gated at runtime.
      // when sentinel (.debug) absent, all calls refuse with false
      IpcMain.on('host:debug:roads', function(e: Dynamic, text: Dynamic) {
        if (!isDebug ||
            !HostFiles.isValidString(text, CAP_DEBUG_TEXT)) {
          e.returnValue = false;
          return;
        }
        e.returnValue = HostFiles.safeWriteFile(
          Path.join(debugDir(), 'region_roads.txt'), cast text);
      });
      IpcMain.on('host:debug:buildings', function(e: Dynamic, text: Dynamic) {
        if (!isDebug ||
            !HostFiles.isValidString(text, CAP_DEBUG_TEXT)) {
          e.returnValue = false;
          return;
        }
        e.returnValue = HostFiles.safeWriteFile(
          Path.join(debugDir(), 'region_buildings.txt'), cast text);
      });
      IpcMain.on('host:debug:image', function(e: Dynamic, name: Dynamic, base64: Dynamic) {
        if (!isDebug ||
            !HostFiles.isValidBasename(name) ||
            !HostFiles.isValidString(base64, CAP_IMAGE_B64)) {
          e.returnValue = false;
          return;
        }
        try {
          var buf = js.Syntax.code("Buffer.from({0}, 'base64')", base64);
          Fs.writeFileSync(Path.join(debugDir(), cast name), buf);
          e.returnValue = true;
        }
        catch (err: Dynamic)
          {
            e.returnValue = false;
          }
      });
    }

// the --tty switch: play the terminal version (src/tty/) in place of the window. blocks until it ends, so that Steam
// sees the game running; electron's event loop would not start at all on a linux without a display
  static function runTerminal()
    {
      var main = Path.join(HostFiles.appDir, 'tty', 'main.mjs');
      var error = 'No terminal program found. Open one in the game folder and run: ./Parasite --tty';
      var commands = [];
      if (!Fs.existsSync(main))
        error = 'The terminal version is not part of this build.';
      // Parasite.exe has no console to draw in, so windows takes the node.exe beside it, in a console of its own
      else if (Node.process.platform == 'win32')
        {
          setConsoleFont();
          Node.process.env['PARASITE_LAUNCHER'] = '1';
          if (Fs.existsSync('node.exe'))
            commands = [ [ 'cmd.exe', '/v:on', '/c', 'start', '"Parasite"', '/max', '/wait', '.\\node.exe', main,
              '&', 'exit', '!errorlevel!' ] ];
          else error = 'node.exe is missing from the game folder: the terminal version needs it.';
        }
      else
        {
          // the game's own binary is a node too. started from a terminal: play right there
          Node.process.env['ELECTRON_RUN_AS_NODE'] = '1';
          var game = [ Node.process.execPath, main ];
          if (untyped Node.process.stdin.isTTY)
            commands = [ game ];
          // the ones that can wait for the game to end come first
          else commands = [
            for (term in [
              [ 'konsole', '-e' ],
              [ 'gnome-terminal', '--wait', '--' ],
              [ 'xfce4-terminal', '--disable-server', '-x' ],
              [ 'kitty' ],
              [ 'alacritty', '-e' ],
              [ 'foot' ],
              [ 'x-terminal-emulator', '-e' ],
              [ 'xterm', '-e' ],
            ])
              term.concat(game)
          ];
        }

      // the first one that is installed
      for (cmd in commands)
        {
          // the two windows options are not in the extern: start's own window shows, cmd's does not
          var run = function() return ChildProcess.spawnSync(cmd[0], cmd.slice(1), cast {
            stdio: 'inherit',
            windowsHide: true,
            windowsVerbatimArguments: true,
          });
          var ret = run();
          // a language change, on windows: in a new console, two copies in one have crashed it
          while (ret.status == HostFiles.EXIT_RESTART)
            ret = run();
          if (untyped ret.error == null)
            Node.process.exit(0);
        }
      electron.main.Dialog.showErrorBox('Parasite', error);
      Node.process.exit(1);
    }

// --tty-sound: the terminal version's sounds. it starts this program as its child and says what to play over node's
// channel between the two (electron/tty/sound.mjs), to a page in a window that never shows
  static function runSound()
    {
      // send and connected are not in the extern
      var process: Dynamic = Node.process;
      if (process.send == null)
        process.exit(1);
      App.disableHardwareAcceleration();
      App.commandLine.appendSwitch('autoplay-policy', 'no-user-gesture-required');
      App.on(ready, function(e) {
        win = new BrowserWindow({
          show: false,
          webPreferences: {
            nodeIntegration: true,
            contextIsolation: false,
            backgroundThrottling: false,
          },
        });
        IpcMain.on('sound-end', function(e, n) process.send(n));
        // what was sent before waits in the channel
        win.loadFile('tty/sound.html').then(function(_) {
          process.on('message', function(m) win.webContents.send('sound', m));
          process.on('disconnect', function() App.exit(0));
          if (!process.connected)
            App.exit(0);
          return null;
        });
      });
    }

// --tty-font=24: the height of the terminal version's letters, in pixels. the windows console keeps settings per window
// title and remembers this one; Windows Terminal ignores it, it has a zoom of its own
  static function setConsoleFont()
    {
      var size = Std.parseInt(App.commandLine.getSwitchValue('tty-font'));
      if (size == null ||
          size < 8 ||
          size > 72)
        return;
      ChildProcess.spawnSync('reg.exe', [ 'add', 'HKCU\\Console\\Parasite', '/v', 'FontSize',
        '/t', 'REG_DWORD', '/d', '' + (size << 16), '/f' ], cast { windowsHide: true });
    }

// boot the game: log, steam, mods and the window
  static function start()
    {
      // resolve runtime debug flag: present iff a .debug sentinel file
      // sits in cwd (game install dir). cached for entire session
      try {
        isDebug = Fs.existsSync(Path.join(Node.process.cwd(), '.debug'));
      }
      catch (err: Dynamic) { isDebug = false; }

      HostFiles.initLogSession();
      writeSteamAppidFile();
      steamInit();
      scanMods();
      registerModProtocolHandler();

      // load config
      var obj: { fullscreen: String } = null;
      try {
        var s = Fs.readFileSync(HostFiles.writablePath('settings.json'), 'utf8');
        obj = Json.parse(s);
      }
      catch (e: Dynamic)
        {
          trace(e);
        }
      // fullscreen by default; only an explicit saved '0' opens windowed
      var isFullscreen = true;
      if (obj != null &&
          obj.fullscreen != null)
        isFullscreen = (obj.fullscreen != '0');

      // create main window. fullscreen is a frameless window without a thick frame: on
      // Windows electron then just sizes it to the display. chromium's own fullscreen
      // shrinks and re-marks the window with the taskbar on every alt-tab, and the win11
      // switcher leaks each round as a ghost alt-tab entry. the frame can't change at
      // runtime, so the fullscreen option applies on the next launch
//          var isClassic = App.commandLine.hasSwitch('classic');
      win = new BrowserWindow({
        icon: __dirname + '/favicon.png',
        width: 1056,
        height: 685,
        minWidth: 600,
        minHeight: 400,
        fullscreen: isFullscreen,
        frame: !isFullscreen,
        thickFrame: !isFullscreen,
        webPreferences: {
          preload: Path.join(__dirname, 'preload.js'),
          nodeIntegration: false,
          contextIsolation: true,
          sandbox: true,
          webSecurity: true,
          backgroundThrottling: false,
        }
      });
      // no app menu in any build: removes the default Ctrl+W "close window"
      // accelerator (Ctrl+W is repurposed as console word-delete). the menu
      // also carried the dev shortcuts, so rebind them here, debug only
      win.setMenu(null);
      untyped win.webContents.on('before-input-event', function(e, input) {
        if (input.type != 'keyDown')
          return;
        var k = ('' + input.key).toLowerCase();
        if (isDebug &&
            (k == 'f12' || (input.control && input.shift && k == 'i')))
          win.webContents.toggleDevTools();
        else if (isDebug && input.control && k == 'r')
          win.webContents.reload();
      });

      // block all in-window navigation
      win.webContents.on('will-navigate', function(e, url) {
        untyped e.preventDefault();
      });
      // deny window.open / target=_blank
      untyped win.webContents.setWindowOpenHandler(function(details) {
        return { action: 'deny' };
      });

      // push OS focus changes to the renderer (window blur/visibilitychange
      // don't fire reliably here) so the menu can pause its decorative anims
      untyped win.on('focus', function() win.webContents.send('host:focus', true));
      untyped win.on('blur', function() win.webContents.send('host:focus', false));

      win.loadFile('app.html');
      if (isDebug)
        win.webContents.openDevTools();
    }

  static function main()
    {
      if (Node.process.platform == 'darwin')
        {
          HostFiles.userDir = App.getPath('userData');
          HostFiles.appDir = App.getAppPath();
        }
      if (App.commandLine.hasSwitch('tty') ||
          App.commandLine.hasSwitch('tty-font'))
        runTerminal();
      if (App.commandLine.hasSwitch('tty-sound'))
        {
          runSound();
          return;
        }
      // force sandbox on all renderers (mod hardening). the scary opt-out
      // --dangerous-disable-mod-sandbox is the only user-facing knob: when set
      // we add Chromium's builtin --no-sandbox ourselves and skip enableSandbox.
      // (calling enableSandbox() alongside --no-sandbox contradicts the flag and
      // aborts Chromium sandbox init at startup → silent exit on Windows)
      if (App.commandLine.hasSwitch('dangerous-disable-mod-sandbox'))
        App.commandLine.appendSwitch('no-sandbox');
      else
        App.enableSandbox();
      registerModSchemePrivileges();
      registerHostHandlers();
      // steamworks.js must load + overlay switches must apply before App.ready
      // (chromium consumes command-line switches before GPU process starts)
      loadSteamworks();
      enableSteamOverlay();

      // the terminal version uses the same saves: not both at once
      App.on(ready, function(e) {
        HostFiles.lock(false, function(ok) {
          if (ok)
            {
              start();
              return;
            }
          electron.main.Dialog.showErrorBox('Parasite',
            'The terminal version of the game is running. It uses the same saves: close it first.');
          App.quit();
        });
      });

      App.on(window_all_closed, function(e) {
          HostFiles.endLogSession();
          if (Node.process.platform != 'darwin')
            App.quit();
      });

      untyped App.on('before-quit', function(e) {
          HostFiles.endLogSession();
      });

      App.commandLine.appendSwitch('in-process-gpu');
      App.commandLine.appendSwitch('disable-direct-composition');
      // keep the compositor rendering when the window is occluded/backgrounded so
      // CDP Page.captureScreenshot works while the game isn't foreground (dev tooling)
      App.commandLine.appendSwitch('disable-backgrounding-occluded-windows');
      App.commandLine.appendSwitch('disable-renderer-backgrounding');
      App.commandLine.appendSwitch('disable-background-timer-throttling');
      // persist compileAsync-warmed shader programs to userData/GPUCache. without it a link that
      // finishes in the background is resolved by the decoder's MakeCurrent before chromium scopes
      // the disk-write callback, so most warm programs land in GPU memory only and recompile next
      // launch (measured: cold boot warm 8.4s vs 3.9s fully cached)
      App.commandLine.appendSwitch('enable-features', 'ANGLEPerContextBlobCache');
      // both shader caches 6 MB by default, and the disk one was full: it evicts by last WRITE and a
      // hit never writes, so the boot set (written once, read every launch) went first and the next
      // boot compiled cold (12s vs 6s to the menu). the memory cache is filled from disk at launch,
      // so it has to be at least as big
      App.commandLine.appendSwitch('gpu-disk-cache-size-kb', '65536');
      App.commandLine.appendSwitch('gpu-program-cache-size-kb', '65536');
    }
}
