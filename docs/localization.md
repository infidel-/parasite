# Localization

The English text is the key (gettext style). Every player-facing string goes through one of two
markers, an extractor turns them into a catalog with context, and a translation tool fills one
state file per language, from which the game's runtime table is built.

## The two markers

Both come from `src/l10n/Loc.hx` and are imported into every module under `src/` by `src/import.hx`.
Code that calls `Loc.tr`/`Loc.fmt`/`Loc.colored` itself adds `import l10n.Loc;`. The class can't be
imported in `import.hx`: that file applies to `Loc.hx` too, and the self-import breaks every other import
in it. **The package is `l10n`, not `loc`**, because the `T` macro expands to `l10n.Loc.tr(…)` at the call
site, and a local variable named `loc` (common here) would shadow a package of that name.

| marker | does | use it for |
|---|---|---|
| `T('…')` / `T('…', {args})` | translates now (a macro: expands to `Loc.fmt(Loc.tr('…'), args)`) | everything shown and not kept: UI labels, log lines, messages, tables read only for display |
| `N('…')` | marks for extraction only, the text stays English | text that is **saved** or **compared in code**: item/AI/object names, jobs, ordeal and mission names. Translate it where it is displayed: `Loc.tr(value)` |

- The argument is a **constant literal** (`'a' + 'b'` folds). Anything else, or a `$`-interpolated
  single-quoted string, is a compile error: the extractor reads the literal, so a computed string
  would never be translated. Values go in placeholders.
- With args, the macro checks both ways: every `{name}` in the literal has a field in the args
  object, and every field is used.
- `T()` without args may return a template that is formatted later with `Loc.fmt(tpl, args)`.
- Why `N` keeps English in memory: logic keys (`info.name == 'laptop'`, `Jobs.jobsByName`,
  `ChatConst` keys) keep working, and saves hold English, so a save loads in any language.
- A `// tr: …` comment on the line(s) above a marker reaches the translator as a note.
- Not localized: console commands, debug overlays, `changes.md`, proper-name pools (`NameConst`).

## Placeholder syntax

Parsed by `Loc.parse` (game) and `tools/loc/locfmt.py` (tools); the two must agree.

| syntax | meaning |
|---|---|
| `{x}` | the value: a string, a number, or a noun (bare form) |
| `{x:form}` | a noun in a form; a form with a capital first letter (`The`, `Def`) capitalises the result |
| `{n, plural, one{# turn} other{# turns}}` | plural by `Intl.PluralRules` of the language; `#` is the number; `=0{…}` matches exactly |
| `{x, select, m{his} f{her} other{its}}` | on a noun: its grammatical gender; on a string: the string |
| `%name%` | scenario-note tokens, kept as they are |

No apostrophe escaping (French needs plain `'`/`’`) and no literal braces in text.
`Loc.colored(col, value)` wraps the whole formatted phrase, article included, in the same span as
`Const.col`.

## Sentences about someone: whole templates, never pieces

`ai.log`, `ai.logsg`, `attacker.log`, `cult.log`, `cult.logsg` log their string as is: no subject
glued in front, no full stop added, no pronoun rewriting. The subject is a placeholder in the one
template, and pronouns are selects on it:

```haxe
ai.log(T('{ai:The} claws at {ai, select, m{his} f{her} other{its}} own eyes.', { ai: ai }));
cult.log(T('{cult} gains a new member: {ai}.', {
  cult: this,
  ai: aidata,
}));
attacker.log(Loc.fmt(weapon.textHit, { attacker: attacker, target: target, damage: damage }));
```

- **A sentence whose object can be the parasite itself** (an `AttackTarget` of type
  `TARGET_PLAYER`) gets a separate template with a literal "you": French puts the object pronoun
  before the verb, so `{target}` = "you" cannot work. Weapons carry `textMiss`/`textMissYou`/
  `textHit`/`textHitYou` (+ `textStun`) for this reason.
- A value that is a key the game shows as is in English (a cult power: `combat`, `media`…) goes in
  raw with a `// tr:` note listing the keys, so the translator can write a select on it.
- A stored template (a weapon text, a `ChatConst` table) is `T('…')` where defined and
  `Loc.fmt(tpl, { … })` where used.
- An object's name shown on its own: `o.getDisplayName()` (translated; habitat objects add their level).
- **1.0 mod API:** mods call `host.log('lights the cigar.')` with a bare English predicate. A string
  that starts lowercase or with a space is taken for one and still gets the subject (and, for
  `cult.log`, the full stop) as before; `prepLog`, `theName()`/`TheName()`/`AName()` stay for them
  (English only, game code doesn't use them). So a translated log line must never start
  lowercase; `translate.py` rejects one whose English starts with a capital.

## Saved text

A save holds English keys, never composed or translated text, so it loads in any language:

- Names and notes that are static: `N('…')`, translated where shown (`Loc.tr`).
- Text with values in it is built AT DISPLAY from a template: `Ordeal.getNote()` (the base is
  `Loc.tr(note)`; `BaseDefense`, `TeamBaseDefense`, `RecruitFollower` override it), and timeline notes
  through `Timeline.noteText(event, i)`, which takes the note template from the scenario flow, fills
  `%names%` and then `{variables}` from the timeline variables (a select on one replaces the old
  on-the-fly text). The saved `EventNote.text` is only a fallback for a note the scenario lacks; it
  keeps 1.0.x saves loading unchanged.
- Known limits, by design: the log history (`Game.messageList`) stays in the language it was logged
  in; a save slot's preview line (`_SaveMeta.area`) in the language it was saved in; generated place
  names (NameConst patterns) and person names are proper names, never translated; the alien ship
  part names stay English inside their alien-script font.

## Nouns

A placeholder value that is an entity (`getLocNoun(): _LocNoun`) or a `_LocNoun` is a noun:
`{key, kind, gender}`. Entities with `getLocNoun()`: `AIData` ("your host" for the player's host,
the real name when known, else the unknown noun; `n` for animals), `Attacker`, `AttackTarget`
(`TARGET_PLAYER` = "you"), `_Item`, `AreaObject` (base organs: Latin names, no article), `Cult` (the
styled name). `ai.getJobLocNoun()` is the job with the AI's gender. With only an English key at hand
(an `ItemInfo.name`): `Loc.thing(key)`. Any form can be capitalised, the bare one too (`{x:Bare}`). `kind` is `LOC_NOUN` (common noun, gets articles), `LOC_NAME` (proper name,
never translated) or `LOC_PHRASE` (translated, no article: `'your host'`). `gender` is the natural
one: `m`, `f`, `n`.

| language | forms | rule |
|---|---|---|
| English | `the`, `a`, bare | rules (a/an by first letter); names and phrases take none |
| French | `def` (le/la/l’), `indef` (un/une), `de` (du/de la/de l’), `a` (au/à la/à l’), bare | from the noun table entry `{g, s, fs?, elide?, forms?}`: `fs` = the form for a woman, on EVERY person noun (policière, agente, soldate; the same word for an epicene noun, comptable, so the article and « elle » follow the person; left out only where the gender is fixed whoever it names: la recrue, le cerveau), `elide` = override the vowel/mute-h rule, `forms` = explicit forms. Names and phrases: `de X`/`d’X`, `à X` |
| German | `der`/`den`/`dem`/`des` (the: nominative, accusative, dative, genitive), `ein`/`einen`/`einem`/`eines` (a, same cases), `zum`/`vom`/`beim` (zu/von/bei + dative), bare (nominative) | the form names are the masculine article; the entry `{g, s, fs?, acc?, dat?, gen?, forms?}` picks die/das/der by `g` (`m`, `f`, `n`). `acc`/`dat`/`gen` = the noun's own case form where it is not the rule (weak nouns: Polizist → Polizisten; the rule is genitive -s/-es for m/n, else unchanged); `fs` never declines; `forms` = every article form whole, for a noun with an adjective in it. Names: genitive -s (Annas, Hans’), zu/von/bei before them. Phrases (`your host`, `you`) take their case from their table entry, no article |
| Spanish | `def` (el/la), `indef` (un/una), `de` (del/de la), `a` (al/a la), bare | `Loc.iberian`: the entry `{g, s, fs?, forms?}`; a feminine noun with a stressed á (el arma, un hacha) lists EVERY form in `forms`. Names and phrases: `de X`, `a X` |
| Brazilian Portuguese | `def` (o/a), `indef` (um/uma), `de` (do/da), `em` (no/na), `a` (ao/à), `por` (pelo/pela), bare | `Loc.iberian`, as Spanish. Names and phrases: `de X`, `em X`, `a X`, `por X` |
| Russian | `nom`, `gen`, `dat`, `acc`, `ins`, `prep` (cases), bare = nominative | `Loc.generic`: the entry `{g, s, fs?, forms?, ff?}` (`g` = m/f/n); `forms` = the noun's cases, `ff` = the cases of `fs` (a woman's), a missing case is the bare noun (inanimate accusative). Phrases (`your host`, `you`) take their entry's cases. Names never decline: templates keep a name in the nominative |
| Chinese, Japanese | bare only: any `{x:form}` is rejected | no noun table: the noun is its string translation; a select goes by natural gender (他/她/它) |
| others | from `forms` in the noun table, else bare | add a rule function in `Loc.nounForm` and the language's forms in `FORMS` (`translate.py`) when it lands |

A missing noun entry is recorded (`loc missing` shows `noun: <key>`) and stands in as the bare
translation of the key.

## Files

| path | what |
|---|---|
| `loc/en.json` | the catalog, rewritten by every build (tracked: its diff is the string change log). Each string lists the files it is used in, not lines, so an edit that only shifts code leaves it alone |
| `loc/<code>.json` | per-language state, one record per string keyed by sha1 of the English |
| `electron/lang/<code>.json` | runtime table `{strings, nouns, fonts…}`, copied into `app/lang/` by the build |
| `tools/loc/extract.py` | the extractor (`--check`, `--strict`, `--list <code>`, `--root <dir>`, `--selftest`) |
| `tools/loc/locfmt.py` | placeholder parser + the markup check translations must pass |
| `loc/nouns-<code>.json` | the noun table (gender, feminine form, aspirated h; German case forms), generated by `translate.py nouns`, reviewed by hand |
| `loc/nouns-<code>.md` | the noun prompt of a language whose entries differ from French's (`de`); the others use `loc/nouns.md` |

## Runtime

- `Loc.tr` loads the table lazily, on its first call during static init, through the synchronous
  `host:lang` IPC call. The main process picks the language: the settings.json `lang` key, else
  the Steam game language (`apps.currentGameLanguage()`), else `en`.
- **Trap:** `Loc`'s statics have no initialisers. An initialiser would run after other classes had
  already filled the table, and wipe it.
- Changing the language (Options → Interface → Language, or console `loc <code>`) saves the setting
  and reloads through `HostBridge.reload()` → `host:reload`. The page's own `location.reload()` does
  nothing here: it is a navigation, and `will-navigate` blocks every navigation in the window.
- The `gen` build (node) and the www build stay English.
- Missing translations fall back to English. Every miss is counted.
- `<html lang>` follows the active language.

## Mods

- A mod calls `l10n.Loc` (curated extern `parasite-mod-sdk/externs/l10n/Loc.hx`: `lang`, `tr`, `fmt`,
  `colored`, `thing`) — the `T`/`N` macros don't exist at runtime. Its `lang/<code>.json` (same
  format as ours, `strings` + `nouns`) is merged by `ModLoader.loadLang` before the entry runs.
  SDK page: `parasite-mod-sdk/docs/12-localization.md`; example: `examples/testmod/lang/fr.json`.
- `extract.py --root <moddir>` lists a mod's `Loc.tr('…')` literals (printed, nothing written).
- An untranslated template in another language (a mod with no lang file, a string newer than the
  table) renders as plain English throughout: `fmt` knows `tr()` found no translation for it, so
  every `{x:form}` takes the English form (`{x:a}` is "a/an", never the French à), a select goes by
  the natural gender and plurals by English rules. `translate.py` rejects a translation that keeps
  `{x:the}`/`{x:The}`.
- A name or job a window shows on its own goes through `Loc.form(noun, form)` with the entity's
  gendered noun (`AIData.getTypeLocNoun()`, `getJobLocNoun()`, `NPC.getJobLocNoun()`), never
  `Loc.tr(ai.job)`: the bare string is the masculine form, and a woman would read « policier ».
- A colored value (`Loc.colored`) still drives a select by what it wraps; a `Const.col` span does
  not (it is a string, so the select falls to `other`).
- 1.0 mod API kept working: bare-predicate logs (`AIData.log`, `Cult.log`/`logNoDot`,
  `Attacker.log`; see above) and weapons with only `verb1`/`verb2` (the `text*` fields are optional;
  `CommonLogic.legacyWeaponText` builds English templates from the verbs once).

## Fonts

- `tools/loc/fonts.py` (run by every `translate.py build`) checks each font offered in Options
  (`Config.fonts`/`fontsTitle`) against the characters the translation actually uses (markup stripped;
  a character used fewer than 3 times doesn't disqualify a font) with `fc-query`, and writes the
  allowed lists into the lang file as `fonts`/`fontsTitle`. `--report` lists what each rejected font
  lacks. Measured: Dusty, DemunLotion, FlipsideBrk have no accents at all; Eurocorp and Xball no `œ`.
- Options offers only the allowed fonts. `Loc.shownFont` replaces a saved font the language can't
  render with the language default for the session; the saved choice is kept and returns in English.
  The default is the lang file's `font`/`fontTitle`, else Virtucorp/Cruiser2015. `fonts.py` writes
  them only when the game default can't draw the language: the first allowed of Tektur, NotoSans
  (bundled, Latin + Cyrillic + Greek), Xolonium. Russian gets Tektur for text and titles (picked from
  in-game trials; Xolonium is too wide for body text).
- zh-CN/ja offer only NotoSans, Tektur, Xolonium (`CJK_OFFER`, defaults NotoSans text, Tektur
  titles). No game font draws CJK, so every font passed the filter and the full list showed, yet a
  choice changed only digits and Latin words: the Chinese/Japanese always comes from the Noto cut.
- `--text-font`/`--text-font-title` always end in `, Orkney-Regular` (every European Latin letter), so
  a missing glyph falls back to a font in the game's style instead of a system font. After it come
  `FbText-cyr/-cjk/-kr` (`FbTitle-*` for titles), `sans-serif`: system sans faces for Cyrillic and Greek,
  CJK and Hangul (`Config.FALLBACKS`, `local()` sources for Windows and SteamOS), each with a
  `size-adjust` that `Config.fallbackFaces` measures on every font change so their glyphs stand as
  tall as the chosen font's capitals (Virtucorp: Cyrillic 143%, CJK 124%). `font-size-adjust` cannot
  do this: several game fonts declare a cap/x-height far from what they draw (Virtucorp 0.68/0.54
  declared, 1.0/0.78 drawn), so `from-font` scales the chosen font itself.
- CJK: no game font has it, so `fonts.py` ignores characters no offered font covers (the fallback
  face draws them whatever the choice), and every character from U+2E80 up (Tiny5 holds 「」, and
  counting them cut Japanese down to Tiny5 alone). For zh-CN/ja it cuts Noto Sans SC/JP
  (`ASSETS_SRC/Fonts/noto/`, fonttools) down to the CJK characters the translation uses plus every
  `Loc.NAMES` value and the `宿` probe, into `app/fonts/NotoSans{SC,JP}-sub.otf` (zh-CN: 2,071
  characters, 487 KB). `Config.fallbackFaces` puts the cut first in the `cjk` face's `src` (JP under
  ja, so kanji take Japanese forms; SC otherwise, for the language names), then the `local()` fonts.
  A CJK/Hangul face is never scaled under 100%: matched to Cruiser2015's small capitals it measured
  80% and the HUD labels read as specks. `app.css` ends with a `:lang(zh-CN)`/`:lang(ja)` block:
  `letter-spacing: 0` everywhere and a floor of 0.8 × `--text-font-size` on the tiny label classes.
- Alien speech (`Lang.renderText`) scrambles every letter of a cased script, accents included, and
  every kana and CJK ideograph.
- For later languages: full Europe incl. Greek/Cyrillic is Xolonium and NotoSans; all European Latin
  is Orkney. Cyrillic also: Tektur, Handjet, Tiny5 (text + title), RubikGlitch (title only), all OFL
  from Google Fonts, kept in `ASSETS_SRC/Fonts/google/` with an `<Name>-OFL.txt` beside each, copied
  as is to `app/fonts/`. Their `size-adjust` in `fonts.css` matches Noto Sans's cap height (Handjet
  120%: it is narrow and read small at the measured 110%). `fonts.py` reads `fc-query -i 0`: a
  variable font prints one charset per named instance otherwise. Korean needs its own cut (Noto Sans KR), the CSS block extended, and
  `word-break: keep-all`.

## Checks

- `cd src && make` runs `loc-test` (`src/l10n/LocTest.hx` under node: formatter, plural, select,
  English/French/German forms, pseudo), then `extract.py --check`. The check prints
  `loc: N strings (+a -b since last build) · fr: x new (y changed), z removed`. That line is the
  notification that a string changed and needs translating.
- `make steam-upload` runs `extract.py --strict`: it fails, naming up to 30 untranslated strings per
  language, or noun keys missing from `loc/nouns-<lang>.json` (run `translate.py nouns`), unless
  `allow-stale=1`.
- Console (debug): `loc` (current + available), `loc <code>`, `loc pseudo` (accented, +30%
  length, `⟦…⟧`: any plain English left on screen is a string that skipped the markers, and
  overflow shows), `loc missing` (strings shown without a translation this session).

## Translating

`tools/loc/translate.py` (the `claude -p` route and quota handling come from `../translate-agent`):
Opus 5.5, high effort, two passes. State is per string, keyed by sha1 of the English, so batches
are only transport: a new or edited string never re-translates the rest.

| command | does |
|---|---|
| `make loc-probe [lang=fr] [n=3] [files=cult/events,PediaConst]` | translate `n` batches spread over the (filtered) catalog, both passes, then build |
| `make loc [lang=fr] [jobs=4]` | everything pending (new, failed, or missing pass 2), then the noun table, then build |
| `python3 tools/loc/translate.py nouns --lang fr` | adds every missing noun key to `loc/nouns-<lang>.json` (gender, feminine form, aspirated h; prompt `loc/nouns.md`), passing the interface translation of the key so both agree, and redoes any entry whose `s`/`fs` no longer matches that translation (a revise pass changed the window text: the log would name the item differently). The file is the runtime noun table: review it by hand |
| `make loc-build [lang=fr]` | `electron/lang/<lang>.json` from the state (+ `loc/nouns-<lang>.json`); French typography (non-breaking spaces, ’) is applied here, not trusted to the model |
| `python3 tools/loc/translate.py status --lang fr` | counts per status |
| `python3 tools/loc/translate.py store --lang fr` | the Steam store page: `loc/store/en.txt` (short + long description in Steamworks BBCode, copied from the Steamworks editor so the image refs are real; img src kept verbatim) → `loc/store/<lang>.txt`, marketing register, BBCode tags and the 300-character short limit checked; paste it into Steamworks by hand |
| `python3 tools/loc/translate.py review --lang fr [--doubts]` | `loc/review/<lang>.tsv` for a human reader: id, context, English, translation, the model's doubt, an empty `fix` column; doubts first. `--doubts`: only those, into `<lang>-doubts.tsv` (import it with `--sheet`). UTF-8 with BOM (Excel) |
| `python3 tools/loc/translate.py apply-review --lang fr [--sheet path]` | imports every non-empty `fix` that passes the same checks as a model translation, marks it `reviewed` (no re-run touches it until the English changes), then builds; rejects are listed with the reason |

- The system prompt is `loc/prompt.md` (pass 1) or `loc/revise.md` (pass 2) followed by
  `loc/style-<lang>.md`. The style sheet holds register, typography, noun forms, plurals and the
  glossary. **Fix translations there, not in the state**: delete the affected records from
  `loc/<lang>.json` and re-run.
- Every translation must pass `locfmt.check` (same placeholder names, html tags, entities,
  `%tokens%`; an entity for a letter or an apostrophe, `&#39;` `&#233;`, is text and free to change; a plural counts its markup once, from `other`, and every case of a translated plural must carry the same markup, so Russian's four cases can each keep the English highlight), use only its language's noun forms (`FORMS` in `translate.py`) and a length guard; rejects are retried with a nudge, then marked `failed`.
- `[TERM]` suggestions from the model go to `loc/.logs/<lang>-terms.txt` for review, and are never fed
  back automatically. In the book pipeline, an auto-glossary in the state overrode the hand-written one.
- Raw replies are in `loc/.logs/<lang>.jsonl` (gitignored).
- Use `lang=`, never `LANG=`: that is the locale of every process make starts.


## External review (a person, or a person with another model)

The round of 2026-11-07/08 (a friend, ChatGPT Pro, de + fr): of 84 fix rows, 45 went in. Every one
of the 84 passed `locfmt.check`. The check compares placeholder names and counts, not meaning, so a
passing row is not a correct row.

**The pack:** `python3 tools/loc/translate.py pack --lang <code> --out <dir>` writes `<dir>/<code>/`
and `<dir>/<code>.zip`: `PROMPT.md` (from `loc/review-prompt.md`, the rule below included), a copy
of `loc/style-<code>.md`, `strings/NN-*.tsv` in 11 parts by source (`PACK_PARTS`; `id`, `context`,
`en`, `<code>`, `model_note`), `nouns.tsv` (the noun table flattened, `forms.x`/`ff.x` columns),
`store.txt` and `store-en.txt`. The reviewer returns `fixes-NN.tsv` with `id`, `fix` (the whole
line), `why`; `nouns-fixes.tsv` with `key`, `field`, `fix`, `why`; `store-fixes.md`; `notes.md`.
The same pack serves an in-house review by clean subagents (one per ~160 KB of parts, PROMPT.md as
their brief, the repo open read-only for context).

**The placeholder rule PROMPT.md must state.** The 2026 prompt said "a placeholder with no form
(`{item}`) is plain text, no article". That is false. It produced 32 wrong rows: `Lâcher {item:def}`
→ `Lâcher : {item}`, and `{cult:de}` → `{cult} : …`. The rule is:
- A bare `{x}` in the English can still be a noun. The VALUE decides: an entity with
  `getLocNoun()`, a `_LocNoun`, or `Loc.colored(col, entity)` is a noun, and the translation may
  give it any form its grammar needs. On a string or number value, `Loc.value` silently ignores the
  form, so the sentence must read right with no article.
- The same name can be either. `{cult}` was a string (`rival.customName()`) in `BaseDefense` until
  the 2026-12 Spanish review; it is the entity now. Pass the entity, never its name: a person's name
  goes in as `Loc.person(name, isMale)`, so a translation's select on it agrees (a plain string always
  takes `other`). A cult's name is translated, so its gender is unknown: translations write
  « la secte {cult} » / « Культ {cult} » and agree with the head noun, never with `{cult}`.
- A reviewer can't see the value. Tell them: keep a form the translation already has on a bare
  English placeholder (the translator chose it from context), and add one only where context says
  the value is a person, item, object or cult.

**Importing:**
1. Check each row's claim against the code: the call site (`T('…', { x: … })`), not the reviewer's
   reasoning. A fix that only works around a value the code passes wrongly (a string where an entity
   belongs) is a CODE fix: change the call site and drop the row. The reviewer was right on meaning
   that needed context (the `{cult}` in `BaseDefense` is the attacking rival) and wrong wherever the prompt misled it.
2. Copy the accepted rows into one sheet per language in the scratchpad. An id is the sha1 of the
   English, so **the same id appears in every language**. Reword a row per language, never by id
   alone (that bug put French text in a German row).
3. `python3 tools/loc/translate.py apply-review --lang <code> --sheet <file>` for each language.
   Rejected rows are listed; accepted ones become `reviewed`.
4. A row on a string that is already `reviewed` overwrites an earlier human review. Look at it first.
5. Noun fixes go into `loc/nouns-<lang>.json` by hand.
6. Never run a script shipped back with the fixes. The 2026 zip was an executable Python archive
   that patched the pack we sent, not our state.
7. Reviewers find English bugs too (2026: a pedia text contradicting the code, a copy-pasted
   Ballistospores label). An English fix changes the string's id: `make loc` retranslates that
   string in every language, and any other pending string with it.

The round of 2026-12-20 (the same friend, all 7 languages, after our own subagent review): 452
string fixes, 113 noun fields, 17 store edits; all went in, one German row corrected (`{ai}` for
`{ai:Bare}`, rejected as lowercase). Merge the `fixes-NN.tsv` of a language into one sheet first.
Noun fields: `s`, `fs`, `g`, German `gen`/`acc`/`dat`, `forms.<form>`, `ff.<case>`; `forms` beats
the language rule, articles included. Store edits are by hand: an exact old text per edit, then
`store_problem` and `typo` on the result.
