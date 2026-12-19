# Review: Parasite, {LANG} translation

Parasite is a survival horror roguelike: you are a small parasite that takes over human hosts in a
modern city, while a secret organization (the Group) hunts you. A model translated the game's ~3,600
strings into {LANG}, then revised them. You are reviewing that translation, alone or with a model of
your own.

## What is in this folder

- `style-{CODE}.md`: the style sheet the translator followed: register, typography, noun forms,
  plurals, the glossary. **Read it first.** Where you disagree with the style sheet itself, say so in
  `notes.md` rather than fixing every line by hand.
- `strings/NN-<group>.tsv`: the strings, in 11 parts grouped by source (log, interface, pedia, cult…).
  Columns: `id`, `context` (source file, class.member, field, placeholders, a translator note),
  `en`, `{CODE}`, `model_note` (the translator's own note or doubt, often empty).
- `nouns.tsv` (languages with articles or cases): every noun the game puts into a template, one
  row each: `g` its gender, `s` the noun, `fs` the form for a woman (a job, a role), then its forms
  (`forms.<form>`, and `ff.<form>` for the woman's).
- `store.txt`: the Steam store page; `store-en.txt` is the English it was translated from.

## What to check

1. Meaning: the {LANG} says what the English says, in the context given.
2. Grammar and agreement, above all around placeholders (see below).
3. Terms: the glossary in the style sheet, used the same way everywhere. A button name quoted in the
   pedia must match the button's own string.
4. Register and tone as the style sheet sets them: compact log lines, plain pedia, ritual cult texts.
5. Typos, punctuation and typography for {LANG}.

Leave alone what is right but different from what you would have written. Each fix costs a check on
our side; a fix that only rewords a correct line is not worth it.

## Placeholders: the rules a fix must keep

- `{name}` is a value the game fills in. **Keep every placeholder name exactly**, and keep each one
  the English has. Never translate the name inside the braces.
- `{name:form}` asks for a noun in a grammatical form (`{ai:def}` = with its definite article, and so
  on; the forms of {LANG} are listed in the style sheet). A capitalized form (`{ai:Def}`) capitalizes
  the result, for the start of a sentence. Use only the forms the style sheet lists.
- **A bare `{x}` in the English can still be a noun.** The value decides, and you cannot see it: a
  person, item, object or cult takes any form its grammar needs; a plain string or a number ignores
  the form. So: **keep a form the translation already has** on a bare English placeholder (the
  translator chose it from context), and add one only where the context column says the value is a
  person, item, object or cult.
- `{n, plural, one{…} other{…}}`: one branch per plural category of {LANG}, `#` is the number. Keep
  the categories the translation has; a missing category falls back to `other`.
- `{x, select, m{…} f{…} other{…}}`: chooses by the noun's gender. Keep the keys.
- Keep HTML tags (`<b>`, `<li>`…), entities (`&amp;`) and `%tokens%` as they are.
- Latin names (Cultus Carnis, Sudor Sigillum…) and brands (BazaarNet) stay as written.
- In the spoon mode article, OPTIONS and SPOON stay in English capitals: they are letters the player
  clicks in a title that is not translated.

## What to send back

- `fixes-NN.tsv`, one per strings part you changed, tab-separated, with a header row:
  `id`, `fix` (the WHOLE corrected {LANG} line, not a fragment), `why` (one short line).
  Only rows that change; copy the `id` from the part.
- `nouns-fixes.tsv` if a noun's gender or form is wrong: `key`, `field` (the column name in
  `nouns.tsv`), `fix`, `why`.
- `store-fixes.md` for the store page, as plain text.
- `notes.md` for anything else: style sheet disagreements, patterns you saw across many lines, an
  English string that seems wrong (bugs in the English are welcome too).

Please send only these files: no scripts and no edited copies of the parts.
