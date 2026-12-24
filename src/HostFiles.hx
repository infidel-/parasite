// the game's files on disk, behind window.host in both versions: electron's main process serves them over
// IPC (electron/MainElectron.hx), the terminal version calls them directly (tty.Tty). writable files sit in the
// working directory, the game's folder, so the two share saves, settings, profile and local mods

import haxe.Json;
import js.Node;
import js.node.Fs;
import js.node.Net;
import js.node.Path;
import mods.ModInfo;

class HostFiles
{
  // where the writable files go; null = the working directory (darwin: electron's userData)
  public static var userDir: String = null;
  // where the shipped files are (sound/, lang/)
  public static var appDir: String = 'resources/app';
  // resolved once at boot; all session log writes target this file
  static var logPath: String = null;
  static var sessionEnded: Bool = false;
  // log lines written before that, flushed by initLogSession
  static var pendingLog: Array<String> = [];
  // the lock's socket (lock)
  static var server: js.node.net.Server;
  // the mods found by the last scan, also indexed by id for mod:// resolution
  public static var modsList: Array<ModInfo> = [];
  public static var modsByID: haxe.DynamicAccess<ModInfo> = {};

  // size caps (bytes)
  static inline var CAP_SETTINGS = 256 * 1024;
  static inline var CAP_PROFILE = 1024 * 1024;
  static inline var CAP_HISTORY = 256 * 1024;
  static inline var CAP_SAVE = 32 * 1024 * 1024;
  static inline var CAP_META = 64 * 1024;
  static inline var CAP_LOGLINE = 4 * 1024;

// resolve writable file path
  public static function writablePath(filename: String): String
    {
      return (userDir != null ? Path.join(userDir, filename) : filename);
    }

// lang file dir: the generated electron/lang/<code>.json tables, copied into the app by the build
  static function langDir(): String
    {
      return Path.join(appDir, 'lang');
    }

// the shipped sounds as rel forward-slash paths
  public static function listSounds(): Array<String>
    {
      return listSoundFiles(Path.join(appDir, 'sound'), '');
    }

// language, else en. pseudo (debug pseudo-localization) needs no file
  public static function langBoot(?steamLang: Void -> String): _LocBoot
    {
      var available = [ 'en' ];
      try {
        for (f in Fs.readdirSync(langDir()))
          if (StringTools.endsWith(f, '.json'))
            available.push(f.substr(0, f.length - 5));
      }
      catch (e: Dynamic) {}
      var code: String = null;
      try {
        var obj: { lang: String } = Json.parse(Fs.readFileSync(writablePath('settings.json'), 'utf8'));
        code = obj.lang;
      }
      catch (e: Dynamic) {}
      if ((code == null || code == '') &&
          steamLang != null)
        code = steamLang();
      if (code != 'pseudo' &&
          available.indexOf(code) < 0)
        code = 'en';
      return {
        code: code,
        available: available,
        json: ((code == 'en' || code == 'pseudo') ? null :
          safeReadFile(Path.join(langDir(), code + '.json'))),
      };
    }

// validate slotID is non-negative integer in [0, 999]
  static function isValidSlotID(id: Dynamic): Bool
    {
      if (!Std.isOfType(id, Int))
        return false;
      var n: Int = cast id;
      return n >= 0 && n <= 999;
    }

// validate filename basename: [A-Za-z0-9_.-]{1,64}, no leading dot
  public static function isValidBasename(s: Dynamic): Bool
    {
      if (!Std.isOfType(s, String))
        return false;
      var str: String = cast s;
      if (str.length < 1 || str.length > 64)
        return false;
      if (str.charAt(0) == '.')
        return false;
      var re = ~/^[A-Za-z0-9_.\-]+$/;
      return re.match(str);
    }

// validate string is under byte cap
  public static function isValidString(s: Dynamic, maxBytes: Int): Bool
    {
      if (!Std.isOfType(s, String))
        return false;
      var str: String = cast s;
      return str.length <= maxBytes;
    }

// compose save file name from slot id
  static function saveFileName(slotID: Int): String
    {
      return 'save' + (slotID < 10 ? '0' : '') + slotID + '.json';
    }

// compose save meta sidecar file name from slot id
  static function saveMetaFileName(slotID: Int): String
    {
      return 'save' + (slotID < 10 ? '0' : '') + slotID + '.meta.json';
    }

// safe file read returning null on any failure
  public static function safeReadFile(path: String): String
    {
      try {
        return Fs.readFileSync(path, 'utf8');
      }
      catch (e: Dynamic)
        {
          return null;
        }
    }

// safe exists check
  public static function safeExists(path: String): Bool
    {
      try {
        return Fs.existsSync(path);
      }
      catch (e: Dynamic)
        {
          return false;
        }
    }

// safe write returning true/false
  public static function safeWriteFile(path: String, data: String): Bool
    {
      try {
        Fs.writeFileSync(path, data, 'utf8');
        return true;
      }
      catch (e: Dynamic)
        {
          trace('write failed for ' + path + ': ' + e);
          return false;
        }
    }

// safe delete returning true/false; missing file counts as success
  static function safeDelete(path: String): Bool
    {
      try {
        if (Fs.existsSync(path))
          Fs.unlinkSync(path);
        return true;
      }
      catch (e: Dynamic)
        {
          trace('delete failed for ' + path + ': ' + e);
          return false;
        }
    }

// file-only log; buffers if logPath not yet resolved (pre-ready path)
  public static function mlog(line: String)
    {
      if (logPath == null) {
        pendingLog.push(line);
        return;
      }
      try { Fs.appendFileSync(logPath, line + '\n'); }
      catch (e: Dynamic) {}
    }

// resolve session log path: log-YYYY-MM-DD.txt (UTC), frozen for session
  public static function initLogSession()
    {
      var nowIso: String = js.Syntax.code("new Date().toISOString()");
      var dateStr = nowIso.substr(0, 10); // YYYY-MM-DD
      logPath = writablePath('log-' + dateStr + '.txt');
      try {
        Fs.appendFileSync(logPath,
          '--- session start ' + nowIso +
          ' v' + Version.getVersion() +
          ' ' + Node.process.platform + '\n');
      }
      catch (e: Dynamic) { trace('log start failed: ' + e); }
      // flush pre-ready buffered mlog lines (steamworks load + overlay enable)
      for (line in pendingLog) {
        try { Fs.appendFileSync(logPath, line + '\n'); }
        catch (e: Dynamic) {}
      }
      pendingLog = [];
    }

// write session end marker; idempotent across before-quit + window-all-closed
  public static function endLogSession()
    {
      if (sessionEnded || logPath == null) return;
      sessionEnded = true;
      var nowIso: String = js.Syntax.code("new Date().toISOString()");
      try {
        Fs.appendFileSync(logPath, '--- session end ' + nowIso + '\n');
      }
      catch (e: Dynamic) { trace('log end failed: ' + e); }
    }

// validate manifest mod id: lowercase [a-z0-9_-], optional dot segments, 4-80 chars
  static function isValidModID(s: Dynamic): Bool
    {
      if (!Std.isOfType(s, String))
        return false;
      var str: String = cast s;
      if (str.length < 4 || str.length > 80)
        return false;
      var re = ~/^[a-z0-9_\-]+(\.[a-z0-9_\-]+)*$/;
      return re.match(str);
    }

// loader does window[exportGlobal] so dotted paths / separators are rejected
  static function isValidExportGlobal(s: Dynamic): Bool
    {
      if (!Std.isOfType(s, String))
        return false;
      var str: String = cast s;
      if (str.length < 1 || str.length > 64)
        return false;
      var re = ~/^[A-Za-z_$][A-Za-z0-9_$]*$/;
      return re.match(str);
    }

// validate semver-ish version: digits + dots, 1-32 chars
  static function isValidVersionStr(s: Dynamic): Bool
    {
      if (!Std.isOfType(s, String))
        return false;
      var str: String = cast s;
      if (str.length < 1 || str.length > 32)
        return false;
      var re = ~/^[0-9A-Za-z.\-]+$/;
      return re.match(str);
    }

// per-area folders `make sounds` writes (sound/corp/vent1.mp3 -> 'corp/vent1.mp3')
  static function listSoundFiles(dir: String, prefix: String): Array<String>
    {
      var out: Array<String> = [];
      var entries: Array<String>;
      try { entries = Fs.readdirSync(dir); }
      catch (e: Dynamic) { return out; }
      for (name in entries)
        {
          var rel = (prefix.length == 0) ? name : (prefix + '/' + name);
          if (StringTools.endsWith(name, '.mp3'))
            out.push(rel);
          else if (name.indexOf('.') < 0 &&
              Fs.statSync(Path.join(dir, name)).isDirectory())
            out = out.concat(listSoundFiles(Path.join(dir, name), rel));
        }
      return out;
    }

// for files with mod-allowed extensions (.png, .mp3). returns [] if no assets dir
  static function walkAssets(rootDir: String): Array<String>
    {
      var out: Array<String> = [];
      var assetsDir = Path.join(rootDir, 'assets');
      if (!safeExists(assetsDir))
        return out;
      function walk(dir: String, prefix: String)
        {
          var entries: Array<String>;
          try { entries = Fs.readdirSync(dir); }
          catch (e: Dynamic) { return; }
          for (name in entries)
            {
              var full = Path.join(dir, name);
              var stat: Dynamic;
              try { stat = Fs.statSync(full); }
              catch (e: Dynamic) { continue; }
              var rel = (prefix.length == 0) ? name : (prefix + '/' + name);
              if (stat.isDirectory())
                walk(full, rel);
              else if (stat.isFile())
                {
                  var lower = name.toLowerCase();
                  if (StringTools.endsWith(lower, '.png') ||
                      StringTools.endsWith(lower, '.jpg') ||
                      StringTools.endsWith(lower, '.jpeg') ||
                      StringTools.endsWith(lower, '.mp3'))
                    out.push(rel);
                }
            }
        }
      walk(assetsDir, '');
      return out;
    }

// reasons logged to console (caller does not bubble individual reasons)
  public static function loadManifest(rootDir: String, source: String): ModInfo
    {
      var manifestPath = Path.join(rootDir, 'manifest.json');
      if (!safeExists(manifestPath))
        return null;
      var raw = safeReadFile(manifestPath);
      if (raw == null) {
        mlog('[mods] manifest read failed at ' + manifestPath);
        return null;
      }
      var m: Dynamic = null;
      try { m = Json.parse(raw); }
      catch (e: Dynamic) {
        mlog('[mods] manifest parse failed at ' + manifestPath + ': ' + e);
        return null;
      }
      if (!isValidModID(m.id)) {
        mlog('[mods] invalid id at ' + manifestPath + ': ' + m.id);
        return null;
      }
      if (!isValidVersionStr(m.version)) {
        mlog('[mods] invalid version at ' + manifestPath + ': ' + m.version);
        return null;
      }
      if (!Std.isOfType(m.modApiVersion, Int)) {
        mlog('[mods] missing/invalid modApiVersion at ' + manifestPath);
        return null;
      }
      if (!isValidBasename(m.entry)) {
        mlog('[mods] invalid entry filename at ' + manifestPath + ': ' + m.entry);
        return null;
      }
      var entryAbs = Path.join(rootDir, cast m.entry);
      if (!safeExists(entryAbs)) {
        mlog('[mods] entry file missing: ' + entryAbs);
        return null;
      }
      if (!isValidExportGlobal(m.exportGlobal)) {
        mlog('[mods] missing/invalid exportGlobal at ' + manifestPath + ': ' + m.exportGlobal);
        return null;
      }
      var info: ModInfo = {
        id: m.id,
        name: (m.name != null ? m.name : m.id),
        author: (m.author != null ? m.author : ''),
        version: m.version,
        modApiVersion: m.modApiVersion,
        entry: m.entry,
        exportGlobal: m.exportGlobal,
        rootDir: rootDir,
        source: source,
        minGameVersion: m.minGameVersion,
        dependencies: m.dependencies,
        loadAfter: m.loadAfter,
        loadBefore: m.loadBefore,
        assets: walkAssets(rootDir),
        hasModCss: safeExists(Path.join(rootDir, 'mod.css')),
      };
      return info;
    }

// scan a base dir (e.g. cwd/mods); each child dir = candidate mod
  static function scanBaseDir(base: String, source: String, out: Array<ModInfo>, byID: haxe.DynamicAccess<ModInfo>)
    {
      // read base dir
      if (!safeExists(base))
        return;
      var entries: Array<String>;
      try { entries = Fs.readdirSync(base); }
      catch (e: Dynamic) {
        mlog('[mods] readdir failed for ' + base + ': ' + e);
        return;
      }

      // each entry = candidate mod dir
      for (name in entries)
        {
          var full = Path.join(base, name);
          var stat: Dynamic;
          try { stat = Fs.statSync(full); }
          catch (e: Dynamic) { continue; }
          if (!stat.isDirectory()) continue;

          // load + validate manifest
          var info = loadManifest(full, source);
          if (info == null) continue;
          if (byID.exists(info.id)) {
            mlog('[mods] duplicate id ' + info.id + ' at ' + full +
              ' (already from ' + byID.get(info.id).rootDir + ')');
            continue;
          }
          byID.set(info.id, info);
          out.push(info);
        }
    }

// resolve mod:// request to absolute disk path; null on reject (404/403)
  public static function resolveModRequest(url: String): String
    {
      // "mod://<id>/<path>"
      if (!StringTools.startsWith(url, 'mod://'))
        return null;
      var rest = url.substr(6);
      var slash = rest.indexOf('/');
      if (slash < 0)
        return null;
      var id = rest.substr(0, slash);
      var subpath = rest.substr(slash + 1);
      if (subpath.length == 0)
        return null;

      // strip query/hash
      var q = subpath.indexOf('?');
      if (q >= 0) subpath = subpath.substr(0, q);
      var h = subpath.indexOf('#');
      if (h >= 0) subpath = subpath.substr(0, h);

      // url-decode
      try { subpath = js.Syntax.code("decodeURIComponent({0})", subpath); }
      catch (e: Dynamic) { return null; }
      if (!modsByID.exists(id))
        return null;
      var root: String = modsByID.get(id).rootDir;
      var resolved: String = Path.resolve(root, subpath);
      var sep: String = js.Syntax.code("require('path').sep");

      // traversal defense — resolved must live under root
      if (resolved != root &&
          !StringTools.startsWith(resolved, root + sep))
        return null;
      return resolved;
    }

// settings.json
  public static function settingsRead(): String
    {
      return safeReadFile(writablePath('settings.json'));
    }

  public static function settingsWrite(data: Dynamic): Bool
    {
      return isValidString(data, CAP_SETTINGS) &&
        safeWriteFile(writablePath('settings.json'), cast data);
    }

// profile.json
  public static function profileRead(): String
    {
      return safeReadFile(writablePath('profile.json'));
    }

  public static function profileWrite(data: Dynamic): Bool
    {
      return isValidString(data, CAP_PROFILE) &&
        safeWriteFile(writablePath('profile.json'), cast data);
    }

  public static function profileExists(): Bool
    {
      return safeExists(writablePath('profile.json'));
    }

// save slots
  public static function saveRead(slotID: Dynamic): String
    {
      return (isValidSlotID(slotID) ? safeReadFile(writablePath(saveFileName(cast slotID))) : null);
    }

  public static function saveWrite(slotID: Dynamic, data: Dynamic): Bool
    {
      return isValidSlotID(slotID) &&
        isValidString(data, CAP_SAVE) &&
        safeWriteFile(writablePath(saveFileName(cast slotID)), cast data);
    }

  public static function saveExists(slotID: Dynamic): Bool
    {
      return isValidSlotID(slotID) &&
        safeExists(writablePath(saveFileName(cast slotID)));
    }

// tiny meta sidecar (slot-list preview) read/write
  public static function saveReadMeta(slotID: Dynamic): String
    {
      return (isValidSlotID(slotID) ? safeReadFile(writablePath(saveMetaFileName(cast slotID))) : null);
    }

  public static function saveWriteMeta(slotID: Dynamic, data: Dynamic): Bool
    {
      return isValidSlotID(slotID) &&
        isValidString(data, CAP_META) &&
        safeWriteFile(writablePath(saveMetaFileName(cast slotID)), cast data);
    }

// delete slot: removes both the save and its meta sidecar
  public static function saveDelete(slotID: Dynamic): Bool
    {
      if (!isValidSlotID(slotID))
        return false;
      var ok = safeDelete(writablePath(saveFileName(cast slotID)));
      safeDelete(writablePath(saveMetaFileName(cast slotID)));
      return ok;
    }

// console history
  public static function historyRead(): String
    {
      return safeReadFile(writablePath('history.json'));
    }

  public static function historyWrite(data: Dynamic): Bool
    {
      return isValidString(data, CAP_HISTORY) &&
        safeWriteFile(writablePath('history.json'), cast data);
    }

  public static function historyExists(): Bool
    {
      return safeExists(writablePath('history.json'));
    }

// exception log append (target file resolved once at boot)
  public static function logAppend(line: Dynamic): Bool
    {
      if (!isValidString(line, CAP_LOGLINE) ||
          logPath == null)
        return false;
      try {
        Fs.appendFileSync(logPath, cast line);
        return true;
      }
      catch (e: Dynamic)
        {
          return false;
        }
    }

// find the sideloaded mods: <root>/mods and <root>/dev
  public static function scanSideload(root: String)
    {
      modsList = [];
      modsByID = {};
      mlog('[mods] scan root: ' + root);
      for (sub in [{ name: 'mods', source: 'sideload-mods' },
                   { name: 'dev',  source: 'sideload-dev'  }])
        {
          var dir = Path.join(root, sub.name);
          var exists = safeExists(dir);
          mlog('[mods]   ' + dir + (exists ? ' (exists)' : ' (skip)'));
          if (exists)
            scanBaseDir(dir, sub.source, modsList, modsByID);
        }
    }

// log what the scan found
  public static function logMods()
    {
      mlog('[mods] scan complete: ' + modsList.length + ' mod(s) discovered');
      for (m in modsList)
        mlog('[mods]   - ' + m.id + ' v' + m.version + ' (' + m.source + ') @ ' + m.rootDir);
    }

// the terminal version's exit code that asks its launcher to start it again (a language change)
  public static inline var EXIT_RESTART = 75;

// one version at a time in a folder: the 3D game and the terminal one would overwrite each other's autosave.
// each holds a named socket, which the OS frees with the process, so a crash leaves nothing behind. cb gets
// false when the other version runs already (and for the terminal, when another terminal does)
  public static function lock(isTerminal: Bool, cb: Bool -> Void)
    {
      // ponytail: no lock on darwin, whose socket would be a file to clean up; add one if a mac build ships it
      if (Node.process.platform == 'darwin')
        {
          cb(true);
          return;
        }
      var hash = js.node.Crypto.createHash('md5').update(Path.resolve('.').toLowerCase()).digest('hex');
      var name = (Node.process.platform == 'win32' ? '\\\\.\\pipe\\' : '\x00') + 'parasite-' + hash;
      var probe = Net.connect(name + (isTerminal ? '-3d' : '-tty'));
      probe.on('connect', function() {
        probe.destroy();
        cb(false);
      });
      probe.on('error', function(_) {
        server = Net.createServer(function(s) s.destroy());
        // two 3D windows were always allowed
        server.on('error', function(_) cb(!isTerminal));
        server.listen(name + (isTerminal ? '-tty' : '-3d'), function() cb(true));
        server.unref();
      });
    }

// let go of the lock, for a restart in place
  public static function unlock(cb: Void -> Void)
    {
      server.close(cb);
    }
}
