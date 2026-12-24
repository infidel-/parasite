// the terminal version's side of window.host (HostBridge), what electron's main process is to the 3D one: saves,
// settings, log and local mods, straight on the files. a bundle of its own (bin/tty-host.js) that runs before the
// game's, whose static tables already translate their text as they load

package tty;

import js.Node.process;
import js.node.Fs;

class Host
{
  public static function main()
    {
      var boot: Dynamic = js.Syntax.code("globalThis.ttyBoot"); // set by electron/tty/main.mjs, plain JS
      if (untyped !process.stdin.isTTY ||
          !process.stdout.isTTY)
        leave('Parasite: this version needs a terminal window.');
      HostFiles.appDir = boot.app;
      HostFiles.lock(true, function(ok) {
        if (!ok)
          leave('Parasite is running already from this folder. It uses the same saves: close it first.');
        install();
        boot.start(HostFiles.modsList);
      });
    }

// say why and stop
  static function leave(s: String)
    {
      Fs.writeSync(2, s + '\n');
      process.exit(1);
    }

// put window.host in place; Tty adds quit and reload
  static function install()
    {
      HostFiles.initLogSession();
      process.on('exit', HostFiles.endLogSession);
      HostFiles.scanSideload(process.cwd());
      HostFiles.logMods();
      var none = function() return false;
      js.Syntax.code("globalThis.host = {0}", {
        platform: process.platform,
        isDebug: HostFiles.safeExists('.debug'),
        settings: {
          read: HostFiles.settingsRead,
          write: HostFiles.settingsWrite,
        },
        profile: {
          read: HostFiles.profileRead,
          write: HostFiles.profileWrite,
          exists: HostFiles.profileExists,
        },
        save: {
          read: HostFiles.saveRead,
          write: HostFiles.saveWrite,
          exists: HostFiles.saveExists,
          readMeta: HostFiles.saveReadMeta,
          writeMeta: HostFiles.saveWriteMeta,
          delete: HostFiles.saveDelete,
        },
        lang: function() return HostFiles.langBoot(),
        consoleHistory: {
          read: HostFiles.historyRead,
          write: HostFiles.historyWrite,
          exists: HostFiles.historyExists,
        },
        log: {
          append: HostFiles.logAppend,
        },
        assets: {
          listSounds: HostFiles.listSounds,
        },
        mods: {
          list: function() return HostFiles.modsList,
          rescan: function()
            {
              HostFiles.scanSideload(process.cwd());
              return HostFiles.modsList;
            },
          openFolder: none,
        },
        shell: {
          openExternal: none,
        },
        steam: {
          active: none,
        },
        debug: {
          writeRegionRoads: none,
          writeRegionBuildings: none,
          writeImage: none,
        },
        onFocusChange: none,
        // lets go of the lock, for a restart in place
        unlock: HostFiles.unlock,
      });
    }
}
