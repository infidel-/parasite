// the terminal version's sounds: node has no audio, so the 3D game's program plays them in a window that never shows
// (MainElectron.runSound, sound.html), started as a child of this process and gone with it
import { spawn } from 'node:child_process';

let child = null;

// start that program; returns how to send it a message. onEnd gets the number of each sound that has played out
export const soundWindow = (exe, onEnd) => {
  const env = { ...process.env };
  delete env.ELECTRON_RUN_AS_NODE;
  const args = [ '--tty-sound' ];
  // the page is our own, and many linux systems refuse chromium its sandbox
  if (process.platform != 'win32')
    args.push('--no-sandbox');
  child = spawn(exe, args, {
    env,
    stdio: [ 'ignore', 'ignore', 'ignore', 'ipc' ],
    // out of the terminal's session on linux: its hang-up signal, on top of our end, crashed it
    detached: process.platform != 'win32',
  });
  // no sound is no reason to stop the game
  child.on('error', () => {});
  child.on('message', onEnd);
  return (m) => {
    if (child.connected)
      child.send(m, () => {});
  };
};

// end it before this process does: a restart in the same terminal keeps this one waiting
export const endSound = () => {
  if (child?.connected)
    child.disconnect();
};

// what Sounds.hx uses of soundmanager2. open is soundWindow, urlOf makes the game's path one the window can load
export const soundManager = (open, urlOf) => {
  const byID = new Map();
  // by the number the window knows them under: a new one for every play, so a late end never hits the next
  const playing = new Map();
  let last = 0;
  const send = open((n) => {
    const s = playing.get(n);
    if (s == null)
      return;
    playing.delete(n);
    s.playState = 0;
    s.onfinish?.();
  });
  return {
    setup() {},
    createSound({ id, url, volume = 100, loops = 1, onfinish }) {
      if (byID.has(id))
        return byID.get(id);
      let n = 0;
      const tell = (m) => {
        if (s.playState == 1)
          send({ n, ...m });
      };
      const s = {
        id, url, volume, onfinish,
        playState: 0,
        paused: false,
        muted: false,
        play() {
          if (s.playState == 1) {
            s.resume();
            return;
          }
          n = ++last;
          playing.set(n, s);
          s.playState = 1;
          s.paused = false;
          tell({ do: 'play', url: urlOf(url), volume: s.volume, muted: s.muted, loop: loops > 1 });
        },
        stop() {
          tell({ do: 'stop' });
          playing.delete(n);
          s.playState = 0;
          s.paused = false;
        },
        setVolume(v) {
          s.volume = v;
          tell({ do: 'volume', volume: v });
        },
        mute() {
          s.muted = true;
          tell({ do: 'mute', muted: true });
        },
        unmute() {
          s.muted = false;
          tell({ do: 'mute', muted: false });
        },
        pause() {
          s.paused = true;
          tell({ do: 'pause' });
        },
        resume() {
          s.paused = false;
          tell({ do: 'resume' });
        },
      };
      byID.set(id, s);
      return s;
    },
    destroySound(id) {
      byID.get(id)?.stop();
      byID.delete(id);
    },
  };
};
