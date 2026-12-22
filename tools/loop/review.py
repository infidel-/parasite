#!/usr/bin/env python3
"""One review round of a hand-modelled piece: render it beside its reference, have a fresh critic list the faults.

    tools/loop/review.py <kit> <name>[@art]            a round: renders, then the critic. Counted.
    tools/loop/review.py <kit> <name>[@art] --look     the renders alone, for your own look. Not counted.
    tools/loop/review.py --gate <kit>/<name>[@art] ... [--cap 10] [--for <worker>]    controller: the pieces it may not stop on
    tools/loop/review.py --ask "<question>"            worker: allow ONE stop, to wait for the controller's answer
    tools/loop/review.py --cost [session name]         what each round cost, critic and worker

The critic is a separate headless Claude that sees the images and the agreed differences and nothing else: no plugins,
no project files, no word on what changed. Its verdict is written here, not by the worker. A piece is DONE when its last
two rounds list no fault to fix, or at the cap (tools/loop/stop-gate.py holds the worker until then).

The views come from models-src/<area>/kit/<name>_views.json, which the worker writes once off the ref:
    {"ref": "city/ref/street-lamp-src.png",      under models-src
     "glow": "city/<emissive>.png",              optional, under models-src
     "agreed": ["the glass is the shipped lamp's thin bowl, without bars"],
     "ref_views": {"base": {"crop": [x0, y0, x1, y1], "zoom": 5, "az": 38, "el": 25, "s": 200,
                            "at": [x, y, z], "px": [x, y]}},
     "close": {"bolt": {"az": 0, "el": 38, "span": 0.75, "at": [x, y, z]}}}
ref_views: `s` is the ref's pixels a model unit, `at` a model point and `px` where the ref draws it. az turns the camera
from the front (-y) to the right (+x), el lifts it. close: one per joint, per worn part and per side the ref hides.

Rounds: /tmp/parasite-review/<kit>-<name>/<NN>/ (renders, sheets, verdict.json).
"""
import datetime
import hashlib
import json
import math
import os
import pathlib
import subprocess
import sys

from PIL import Image, ImageDraw

REPO = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO / "tools"))
import env  # noqa: E402

SRC = pathlib.Path(env.ENV["MODELS_SRC"])
ROOT = pathlib.Path("/tmp/parasite-review")
# whose gate, set by start-worker.sh: several workers run at once, each held by its own pieces only
WHO = os.environ.get("PARASITE_WORKER", "model-worker")
GATE = ROOT / f"gate-{WHO}.json"
BUSY = ROOT / f"busy-{WHO}"
STOP_OK = ROOT / f"ask-{WHO}"
HELD = ROOT / f"held-{WHO}.json"
CAP = 10
# claude-opus-5-6, $ a token: input, 5 min cache write, 1 h cache write, cache read, output
PRICE = {"in": 4e-6, "w5": 5e-6, "w1h": 8e-6, "read": 0.2e-6, "out": 20e-6}

ASK = """You are a picky art lead reviewing a 3D game prop against its reference. The user who gets it zooms in and
inspects single faces, and sends it back for anything careless.

Read every image listed. In the REF images the LEFT half is the reference and the RIGHT half is the model from the same
view. The CLOSE images show the model alone: its joints, its worn parts, the sides the reference does not show.

List every difference from the reference in shape, proportion, position and colour, and every flaw: parts that miss,
overlap or float; a part too tall, too thin or in the wrong place; wear or rust that breaks at an edge, starts nowhere
or ignores what would cause it; a surface too clean beside a worn one; seams, stretched or blurry texture, lines that
do not meet, repeated patterns. Say where each one is and how big it is against the part. Compare numbers you can read
off the images (heights, widths, angles), not impressions.

Rate each: "fix" if the user would notice it zoomed in, or the reference plainly contradicts it; "nit" if it is a matter
of taste or a random mark falling elsewhere than in the reference. A low-poly prop has flat facets and that is no fault.
Do not praise. Do not invent faults to fill the list: an empty list is a good answer when nothing is wrong.

Agreed differences from the reference, not faults:
%s

Images:
%s"""
SCHEMA = {
    "type": "object",
    "properties": {
        "faults": {
            "type": "array",
            "items": {
                "type": "object",
                "properties": {
                    "rate": {"enum": ["fix", "nit"]},
                    "where": {"type": "string"},
                    "what": {"type": "string"},
                    "image": {"type": "string"},
                },
                "required": ["rate", "where", "what", "image"],
            },
        },
    },
    "required": ["faults"],
}


def now():
    return datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="seconds")


def win(p):
    return subprocess.check_output(["wslpath", "-w", str(p)], text=True).strip()


def rounds(key):
    """a piece's counted rounds, oldest first"""
    return [json.loads(p.read_text()) for p in sorted((ROOT / key).glob("[0-9][0-9]/verdict.json"))]


def fixes(v):
    return [f for f in v["faults"] if f["rate"] == "fix"]


def state(key, cap):
    """(done, one line on where the piece stands)"""
    rs = rounds(key)
    if len(rs) >= 2 and not fixes(rs[-1]) and not fixes(rs[-2]):
        return True, f"{key}: two clean rounds in a row, after {len(rs)}"
    if len(rs) >= cap:
        return True, f"{key}: {cap} rounds, {len(fixes(rs[-1]))} faults left"
    if not rs:
        return False, f"{key}: no round yet"
    n = len(fixes(rs[-1]))
    return False, f"{key}: round {len(rs)} of {cap}, " + (f"{n} faults to fix" if n else "clean once, one more to confirm")


def basis(az, el):
    """the camera's right, up and forward"""
    a, e = math.radians(az), math.radians(el)
    f = (-math.sin(a) * math.cos(e), math.cos(a) * math.cos(e), -math.sin(e))
    r = (math.cos(a), math.sin(a), 0.0)
    u = (r[1] * f[2] - r[2] * f[1], r[2] * f[0] - r[0] * f[2], r[0] * f[1] - r[1] * f[0])
    return r, u, f


def shot(out, at, az, el, span, w, h):
    f = basis(az, el)[2]
    return {"out": win(out.parent) + "\\" + out.name, "loc": [at[i] - f[i] * 40 for i in range(3)],
        "target": list(at), "span": span, "w": w, "h": h}


def flat(p, bg):
    im = Image.open(p).convert("RGBA")
    b = Image.new("RGBA", im.size, bg + (255,))
    b.alpha_composite(im)
    return b.convert("RGB")


def stale(kit, base):
    """stop when the sheet was painted for another layout than the mesh has now: a round on it judges nothing"""
    uv = kit / f"_{base}-uv.json"
    painted = kit / f"_{base}-uv.json.painted"
    if not uv.exists() or not painted.exists():
        return
    now_ = hashlib.md5(json.dumps(json.loads(uv.read_text()), sort_keys=True).encode()).hexdigest()
    if now_ != painted.read_text().strip():
        sys.exit("STALE SHEET: the mesh's layout has changed since the sheet was painted. Paint it again, then review.")


def render(kit, name, out):
    """every view of the piece into `out`; the sheets the critic reads"""
    base = name.partition("@")[0]
    area = SRC / kit
    v = json.loads((area / "kit" / f"{base}_views.json").read_text())
    ref = Image.open(SRC / v["ref"]).convert("RGB")
    shots = []
    for n, c in v["ref_views"].items():
        x0, y0, x1, y1 = c["crop"]
        r, u, _ = basis(c["az"], c["el"])
        dx, dy = (x0 + x1) / 2 - c["px"][0], (y0 + y1) / 2 - c["px"][1]
        at = [c["at"][i] + r[i] * dx / c["s"] - u[i] * dy / c["s"] for i in range(3)]
        shots.append(shot(out / f"_{n}.png", at, c["az"], c["el"], max(x1 - x0, y1 - y0) / c["s"],
            (x1 - x0) * c["zoom"], (y1 - y0) * c["zoom"]))
    for n, c in v["close"].items():
        shots.append(shot(out / f"_{n}.png", c["at"], c["az"], c["el"], c["span"], 900, 900))
    job = {"kit_build": win(SRC / "city/kit_build.py"), "kit": kit, "name": name,
        "glow": win(SRC / v["glow"]) if v.get("glow") else None, "shots": shots}
    (out / "job.json").write_text(json.dumps(job))
    log = subprocess.run([str(REPO / "tools/loop/blender"), "--background", "--factory-startup", "--python",
        win(REPO / "tools/loop/blender_views.py"), "--", win(out / "job.json")], capture_output=True, text=True)
    piece = [x for x in log.stdout.splitlines() if x.startswith("PIECE")]
    if not piece or not all((out / f"_{n}.png").exists() for n in [*v["ref_views"], *v["close"]]):
        sys.exit("the render failed:\n" + (log.stdout + log.stderr)[-3000:])
    print("\n".join(piece))
    stale(area / "kit", base)
    sheets = []
    for n, c in v["ref_views"].items():
        a = ref.crop(c["crop"])
        a = a.resize((a.width * c["zoom"], a.height * c["zoom"]), Image.LANCZOS)
        o = Image.new("RGB", (a.width * 2 + 12, a.height), (255, 255, 255))
        o.paste(a, (0, 0))
        o.paste(flat(out / f"_{n}.png", (0, 0, 0)), (a.width + 12, 0))
        o.save(out / f"REF-{n}.png")
        sheets.append(out / f"REF-{n}.png")
    # the close-ups two a sheet, each at its rendered size
    names = list(v["close"])
    for i in range(0, len(names), 2):
        o = Image.new("RGB", (1812, 900), (255, 255, 255))
        for k, n in enumerate(names[i:i + 2]):
            t = flat(out / f"_{n}.png", (24, 24, 26))
            ImageDraw.Draw(t).text((10, 8), n, fill=(255, 255, 0))
            o.paste(t, (k * 912, 0))
        p = out / ("CLOSE-" + "-".join(names[i:i + 2]) + ".png")
        o.save(p)
        sheets.append(p)
    return piece, v.get("agreed", []), sheets


def critic(out, agreed, sheets):
    """a fresh headless Claude on the sheets: its faults and its bill"""
    ask = ASK % ("\n".join("- " + a for a in agreed) or "- none", "\n".join(str(s) for s in sheets))
    p = subprocess.run(["claude", "-p", "--model", "opus", "--effort", "high", "--restricted", "--strict-mcp-config",
        "--tools", "Read", "--no-session-persistence", "--output-format", "json", "--json-schema", json.dumps(SCHEMA),
        ask], cwd=out, stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=540)
    try:
        ev = json.loads(p.stdout)
    except ValueError:
        sys.exit("the critic failed, the round isn't counted:\n" + (p.stdout + p.stderr)[-2000:])
    r = [e for e in (ev if isinstance(ev, list) else [ev]) if e.get("type") == "result"][0]
    if r.get("is_error") or not isinstance(r.get("structured_output"), dict):
        sys.exit("the critic failed, the round isn't counted:\n" + str(r.get("result"))[:2000])
    return r["structured_output"]["faults"], r["total_cost_usd"]


def spent(name, t0, t1):
    """a session's own bill between two times, its subagents' included, at list price"""
    proj = pathlib.Path.home() / ".claude/projects" / str(REPO).replace("/", "-")
    seen = {}
    for f in proj.glob("*.jsonl"):
        if f'"customTitle":"{name}"' not in f.read_text(errors="ignore"):
            continue
        for g in [f, *(proj / f.stem).rglob("*.jsonl")]:
            for line in g.open(errors="ignore"):
                try:
                    d = json.loads(line)
                except ValueError:
                    continue
                m = d.get("message")
                if isinstance(m, dict) and m.get("usage") and t0 <= d.get("timestamp", "")[:19] < t1:
                    seen[m.get("id")] = m["usage"]
    s = 0.0
    for u in seen.values():
        c = u.get("cache_creation") or {"ephemeral_5m_input_tokens": u.get("cache_creation_input_tokens", 0)}
        s += u.get("input_tokens", 0) * PRICE["in"] + u.get("output_tokens", 0) * PRICE["out"] + \
            u.get("cache_read_input_tokens", 0) * PRICE["read"] + \
            c.get("ephemeral_5m_input_tokens", 0) * PRICE["w5"] + c.get("ephemeral_1h_input_tokens", 0) * PRICE["w1h"]
    return s


def cost(name):
    gate = json.loads((ROOT / f"gate-{name}.json").read_text())
    for key in gate["keys"]:
        t, total = gate["start"][:19], 0.0
        for i, r in enumerate(rounds(key), 1):
            w = spent(name, t, r["end"][:19])
            t = r["end"][:19]
            total += w + r["cost"]
            print(f"{key} round {i:2}  {len(fixes(r)):2} to fix {len(r['faults']) - len(fixes(r)):2} nits"
                f"   worker ${w:5.2f}  critic ${r['cost']:4.2f}   so far ${total:5.2f}")


def main():
    a = sys.argv[1:]
    ROOT.mkdir(exist_ok=True)
    if not a or a[0] in ("-h", "--help"):
        print(__doc__)
    elif a[0] == "--gate":
        cap = CAP
        if "--cap" in a:
            i = a.index("--cap")
            cap = int(a[i + 1])
            del a[i:i + 2]
        gate = GATE
        if "--for" in a:
            i = a.index("--for")
            gate = ROOT / f"gate-{a[i + 1]}.json"
            del a[i:i + 2]
        gate.write_text(json.dumps({"keys": [k.replace("/", "-", 1) for k in a[1:]], "cap": cap, "start": now()}))
        print(gate.read_text())
    elif a[0] == "--ask":
        STOP_OK.write_text(a[1])
        print("one stop allowed: message the controller with the question, then stop")
    elif a[0] == "--cost":
        [cost(n) for n in a[1:] or [WHO]]
    else:
        kit, name = a[0], a[1]
        key = f"{kit}-{name}"
        if "--look" in a:
            out = ROOT / key / "look"
            out.mkdir(parents=True, exist_ok=True)
            for p in out.glob("*.png"):
                p.unlink()
            print("\n".join(str(s) for s in render(kit, name, out)[2]))
            return
        cap = json.loads(GATE.read_text())["cap"] if GATE.exists() else CAP
        done, line = state(key, cap)
        if done:
            sys.exit(line + ": this piece is finished, report it")
        n = len(rounds(key)) + 1
        out = ROOT / key / f"{n:02}"
        out.mkdir(parents=True, exist_ok=True)
        start = now()
        # the stop gate lets the worker wait for a round that runs in the background
        BUSY.write_text(str(os.getpid()))
        try:
            piece, agreed, sheets = render(kit, name, out)
            faults, usd = critic(out, agreed, sheets)
        finally:
            BUSY.unlink(missing_ok=True)
        (out / "verdict.json").write_text(json.dumps({"start": start, "end": now(), "piece": piece, "faults": faults,
            "cost": usd}, indent=1))
        for f in sorted(faults, key=lambda f: f["rate"]):
            print(f"[{f['rate']}] {f['where']}: {f['what']} ({f['image'].split('/')[-1]})")
        print(state(key, cap)[1] + f"   critic ${usd:.2f}")
        print("sheets: " + str(out))


if __name__ == "__main__":
    main()
