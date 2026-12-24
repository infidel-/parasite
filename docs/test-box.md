# Test box: yuggoth (Windows 11 laptop)

The dev box runs Windows 10. Bugs that only show on Windows 11 get tested on yuggoth. The Alt+Tab ghost entries were the first: Chromium's own fullscreen leaks them into the Windows 11 switcher, while Windows 10 shows nothing.

## Access
- `ssh yuggoth` / `scp ... yuggoth:...` — the `~/.ssh/config` entry points at 192.168.8.15, **port 2222**, user `mmm`, key `~/.ssh/id_ed25519_local`. Port 22 times out.
- You land in yuggoth's WSL. **Its login shell is fish**, which chokes on globs and nested quotes in a remote command. Wrap anything non-trivial: `ssh yuggoth "bash -c '...'"`.
- Windows tools work by full path, e.g. `/mnt/c/Windows/System32/tasklist.exe /FI "IMAGENAME eq Parasite.exe"` to see whether the game is running.

## The headless tests
- `make`, `make test`, `make l2` and `make gen` compile on the dev box and run here, through [`tools/box.sh`](../tools/box.sh). `env` holds the ssh name, the folder and the number of bots at once (`TEST_HOST`, `TEST_DIR`, `TEST_WORKERS`). The box needs only node (nvm's, on the path in a login bash only) and `rsync`.
- They live in `~/parasite-tests/run-1` to `run-6` in its WSL, one folder per run going at the same time, ~250 MB each (the mods and sounds of the installed game). Safe to delete: the next run sends everything again. The WSL disk is a quarter faster than `/mnt/c` for them.
- Stopping a run on the dev box stops it here too: the run ends when its ssh stdin closes.
- nullstone and bounty test here as well (`/mnt/c/infidel/`), so `TEST_WORKERS` is 16 of the 24 threads. Leave their processes alone.
- Measured 2026-12-25, `cd src && make` after an edit to `Game.hx`: 45 s with the tests on the dev box one after another, 19 s with them here at once. The soak (627 runs): 29 s.

## The install
- The Steam build lives at `/mnt/c/Steam/steamapps/common/Parasite/`. The Steam library is at `C:\Steam`, not Program Files; there is a second one at `D:\SteamLibrary`. `appmanifest_1920320.acf` holds the `buildid`.
- The layout matches the dev build: the game files are in `resources/app/`.
- It runs in release mode, with no `.debug` and no `.steam-disabled`, so Steam and the overlay are live.
- There is no `--remote-debugging-port`, so nothing on yuggoth can be driven over CDP. Testing there is by hand.
- `settings.json` only exists once the options have been saved. Until then the game starts with the defaults, fullscreen included.

## Pushing a build
1. Build: `make main` for `main.js`/`preload.js`, `make -C src` for `parasite.js`.
2. Close the game on yuggoth. Main-process files are read only at launch.
3. **Diff before you overwrite.** Copy the installed file to the scratchpad (`scp yuggoth:<install>/resources/app/main.js <scratch>/`) and `diff` it against the dev build's `app/` (`BUILD/resources/app`, the path `python3 tools/env.py` prints). Push only when the diff is your change and nothing else. The installed build has to match the tree the new files came from, assets included.
4. Back up once: `ssh yuggoth "bash -c 'mkdir -p ~/parasite-bak && cp -n <files> ~/parasite-bak/'"`. `-n` keeps the first, pristine copy.
5. Push: `cd /mnt/c/infidel/parasite-v42.1.0-win32-x64/resources/app && scp main.js preload.js parasite.js yuggoth:/mnt/c/Steam/steamapps/common/Parasite/resources/app/`. Then compare `md5sum` on both ends.
6. Undo: Steam → Parasite → Properties → Installed Files → Verify integrity, or copy the files back from `~/parasite-bak`. A Steam update also overwrites anything you pushed.
