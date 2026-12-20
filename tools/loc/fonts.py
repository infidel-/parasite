#!/usr/bin/env python3
"""Which Options fonts can draw a language: fc-query coverage against its translated strings.

The fonts offered in Options (Config.fonts / Config.fontsTitle in src/Config.hx, read from there so
the list has one source) were picked for English. Measured for French: Dusty, DemunLotion and
FlipsideBrk have no accented letters at all, Eurocorp and Xball have no œ. A missing glyph falls back
one character at a time to some system font, so a font is offered for a language only when it covers
the characters its translation actually uses.

The character set comes from the translated strings themselves (electron/lang/<code>.json), so a
new character in a new translation is caught on the next build. A character used fewer than
RARE times (Ÿ, a stray symbol) does not disqualify a font: the CSS glyph fallback (Orkney-Regular,
appended to --text-font by Config) draws it.

The allowed lists go into the same lang file as `fonts` / `fontsTitle`; Options shows only those,
and Config falls back to the language default when the saved font is not among them.

Usage: python3 tools/loc/fonts.py --lang fr [--report]   (translate.py build runs it)
       python3 tools/loc/fonts.py --selftest
"""
from __future__ import annotations

import argparse
import json
import os
import re

import locfmt
import subprocess
import sys
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from env import ENV, path  # noqa: E402  (tools/env.py: app/ is BUILD/resources/app)

ROOT = Path(__file__).resolve().parent.parent.parent
FONT_DIR = path("app/fonts")
CONFIG = ROOT / "src" / "Config.hx"
LANG_OUT = ROOT / "electron" / "lang"
# the first CJK code point: the bundled Noto CJK cut holds every character from here up
CJK_START = 0x2E80
RARE = 3  # characters used fewer times than this do not disqualify a font
GAME_FONT, GAME_TITLE = "Virtucorp", "Cruiser2015"  # the game defaults (Loc.shownFont)
PREFER = ["Tektur", "NotoSans", "Xolonium"]  # the language default when the game's cannot draw it, text and title
CJK_OFFER = ["NotoSans", "Tektur", "Xolonium"]  # the only fonts zh/ja offer, in default order: no game font draws CJK, so a choice
# changes only digits and Latin words, and these sit best beside Noto CJK
CJK = {"zh-CN": "SC", "ja": "JP"}  # languages that get a bundled Noto CJK cut (Config.fallbackFaces loads it)
CJK_SRC = Path(ENV["ASSETS_SRC"]) / "Fonts" / "noto"  # NotoSans{SC,JP}-Regular.otf + OFL-cjk.txt
CJK_PROBE = "宿"  # Config.FALLBACKS cjk probe: the size match measures it
LOC_HX = ROOT / "src" / "l10n" / "Loc.hx"


def offered() -> tuple:
    """(text fonts, title fonts) as listed in src/Config.hx."""
    src = CONFIG.read_text(encoding="utf-8")

    def arr(name: str) -> list:
        m = re.search(r"static var " + name + r"\s*=\s*\[(.*?)\];", src, re.S)
        return re.findall(r"'([^']+)'", m.group(1)) if m else []

    return arr("fonts"), arr("fontsTitle")


def charset(path: Path) -> set:
    """Code points a font file covers, per fc-query (face 0: a variable font lists every instance)."""
    out = subprocess.run(["fc-query", "-i", "0", "--format=%{charset}", str(path)],
                         capture_output=True, text=True).stdout
    s = set()
    for part in out.split():
        a, _, b = part.partition("-")
        s.update(range(int(a, 16), int(b or a, 16) + 1))
    return s


def font_file(name: str) -> Path | None:
    for ext in (".ttf", ".otf"):
        p = FONT_DIR / (name + ext)
        if p.exists():
            return p
    return None


def every_case(s: str) -> str:
    """The text of a template with every plural/select case kept and placeholder names dropped."""
    def walk(segs):
        return "".join(seg[1] if seg[0] == "text" else "" if seg[0] == "var" else
                       "".join(walk(body) for _, body in seg[3]) for seg in segs)
    try:
        return walk(locfmt.parse(s))
    except ValueError:
        return re.sub(r"\{[^{}]*\}", "", s)


def needed(strings: list) -> Counter:
    """Character use counts of the translations, markup and whitespace stripped."""
    c = Counter()
    for s in strings:
        s = re.sub(r"<[^>]*>|&#?\w+;|%\w+%", "", every_case(s))
        c.update(ch for ch in s if not ch.isspace())
    return c


def allowed(fonts: list, need: Counter, cover) -> tuple:
    """(fonts covering every character used RARE+ times, {font: missing chars}). A character no
    font covers does not count, nor does one from CJK_START up (CJK punctuation a Latin font
    happens to hold): the CSS fallback face draws it whatever the choice."""
    covered = set().union(*(cover(f) or set() for f in fonts))
    must = {ch for ch, n in need.items() if n >= RARE and ord(ch) in covered and ord(ch) < CJK_START}
    ok, miss = [], {}
    for f in fonts:
        cs = cover(f)
        if cs is None:
            miss[f] = "(no font file)"
            continue
        m = "".join(sorted(ch for ch in must if ord(ch) not in cs))
        if m:
            miss[f] = m
        else:
            ok.append(f)
    return ok, miss


def cjk_text(strings: list) -> str:
    """The CJK characters a cut must hold: the translation's, every native language name (the
    language select shows them in any language) and the size probe."""
    names = re.findall(r"'[\w-]+' => '([^']+)'", LOC_HX.read_text(encoding="utf-8"))
    return "".join(sorted({ch for ch in "".join(strings + names) + CJK_PROBE if ord(ch) >= CJK_START}))


def cut_cjk(code: str, strings: list) -> None:
    """Subset Noto Sans SC/JP to the characters the language uses, into app/fonts."""
    from fontTools import subset  # only the CJK builds need it (pip install --user fonttools)
    script = CJK[code]
    text = cjk_text([every_case(s) for s in strings])
    opts = subset.Options()
    opts.name_IDs = ["*"]
    opts.notdef_outline = True
    font = subset.load_font(str(CJK_SRC / f"NotoSans{script}-Regular.otf"), opts)
    sub = subset.Subsetter(opts)
    sub.populate(text=text)
    sub.subset(font)
    out = FONT_DIR / f"NotoSans{script}-sub.otf"
    subset.save_font(font, str(out), opts)
    (FONT_DIR / "NotoSansCJK-OFL.txt").write_bytes((CJK_SRC / "OFL-cjk.txt").read_bytes())
    print(f"fonts: {code}: {len(text)} CJK characters -> {out.name} ({out.stat().st_size // 1024} KB)")


def apply(code: str, report: bool = False) -> dict:
    """Write fonts/fontsTitle into electron/lang/<code>.json; returns the updated file."""
    path = LANG_OUT / f"{code}.json"
    data = json.loads(path.read_text(encoding="utf-8"))
    need = needed(list(data.get("strings", {}).values()))
    cache = {}

    def cover(name: str):
        if name not in cache:
            p = font_file(name)
            cache[name] = charset(p) if p else None
        return cache[name]

    text, title = offered()
    prefer = PREFER
    if code in CJK:
        text, title, prefer = [f for f in text if f in CJK_OFFER], [f for f in title if f in CJK_OFFER], CJK_OFFER
    data["fonts"], miss_t = allowed(text, need, cover)
    data["fontsTitle"], miss_h = allowed(title, need, cover)
    for key, ok, game in (("font", data["fonts"], GAME_FONT), ("fontTitle", data["fontsTitle"], GAME_TITLE)):
        pick = None if game in ok else next((f for f in prefer if f in ok), None)
        if pick:
            data[key] = pick
        else:
            data.pop(key, None)
    path.write_text(json.dumps(data, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    if code in CJK:
        cut_cjk(code, list(data.get("strings", {}).values()))
    print(f"fonts: {code}: text {len(data['fonts'])}/{len(text)}, title {len(data['fontsTitle'])}/{len(title)}")
    if report:
        for f, m in sorted({**miss_t, **miss_h}.items()):
            print(f"  {f:18} missing {m}")
    return data


def selftest() -> None:
    need = needed(["Le cœur bat", "<b>œil</b> {s:def} %x%", "sœur", "Ÿ"])
    assert need["œ"] == 3 and "Ÿ" in need and "<" not in need and "{" not in need and "%" not in need
    covers = {"Full": {ord(c) for c in "Lecœurbatilsœ"} | {ord("Ÿ")},
              "NoOe": {ord(c) for c in "Lecurbatils"},
              "Gone": None}
    ok, miss = allowed(["Full", "NoOe", "Gone"], need, lambda f: covers[f])
    assert ok == ["Full"] and miss["NoOe"] == "œ" and miss["Gone"] == "(no font file)", (ok, miss)
    ok, _ = allowed(["Full"], needed(["宿宿宿 Le"]), lambda f: covers[f])
    assert ok == ["Full"], ok
    # CJK punctuation one font happens to hold does not cut every other font out
    ok, _ = allowed(["Full", "Kana"], needed(["「」「」「」 Le"]), lambda f: covers["Full"] | {ord("「"), ord("」")} if f == "Kana" else covers[f])
    assert ok == ["Full", "Kana"], ok
    cut = cjk_text(["宿主 the host、"])
    assert "宿" in cut and "主" in cut and "、" in cut and "简" in cut and "語" in cut and "h" not in cut, cut
    text, title = offered()
    assert "Virtucorp" in text and "Cruiser2015" in title, (text, title)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--lang")
    ap.add_argument("--report", action="store_true", help="list what each rejected font lacks")
    ap.add_argument("--selftest", action="store_true")
    a = ap.parse_args()
    if a.selftest:
        selftest()
        print("fonts selftest: ok")
        return 0
    if not a.lang:
        ap.error("--lang is required")
    apply(a.lang, a.report)
    return 0


if __name__ == "__main__":
    sys.exit(main())
