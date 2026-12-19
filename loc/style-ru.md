# STYLE SHEET — RUSSIAN (ru)

Register (« ты ») chosen by the developer. The glossary is corrected by hand after review.

## Register and voice

- **The player is addressed with « ты »** everywhere: log, interface, pedia, popups. Never « вы »
  for the player (« вы » is only a plural "you").
  "You slither through the drain." → « Ты проскальзываешь в сток. » Drop « ты » where the verb
  ending already says it, as Russian does.
  Instructions as ты-imperatives: « Выбери », « Нажми ».
- **The parasite's goal messages** (first person, `const/Goals`, `messageComplete` and so on) stay
  in short, cold, practical first-person sentences. No exclamations, no softening.
  « Этот носитель встревожен, надо бежать, пока не начались проблемы. »
- **Log lines:** present tense, compact, neutral. The game reports facts.
- **Pedia:** plain, explanatory Russian, ты.
- **Cult texts** (`cult/events`, ordeals): ritual and grotesque, biological imagery. Keep the
  rhythm, use precise anatomical words, no slang.
- **UI labels and buttons:** infinitive or noun phrase, short, sentence case (capital on the first
  word only: « Громкость музыки », « Показывать частоту кадров »). Stay within about 130 % of the
  English length.

## Typography

- Quotation marks: « ёлочки »; nested: „лапки“.
- No space before `:` `;` `!` `?`. Dash: « — » with spaces.
- Write е for ё, except where the meaning would be ambiguous (всё / все).
- Use `…` (one character) for ellipses.
- Numbers: a plain number, as in the English.
- ALL CAPS stays ALL CAPS (« ЭВОЛЮЦИЯ »).
- In the spoon mode article, OPTIONS and SPOON stay in English capitals, exactly: they are the letters
  the player clicks in the untranslated OPTIONS title.

## Noun forms in placeholders

A `{x:form}` placeholder is a noun (person, item, object). The game declines it for you from its noun
table, so pick the case the sentence needs, and never write the noun yourself:

| form | case | gives (police officer: man / woman; knife) |
|---|---|---|
| `{x:nom}` | nominative (кто? что?) | полицейский / полицейская / нож |
| `{x:gen}` | genitive (кого? чего?) | полицейского / полицейской / ножа |
| `{x:dat}` | dative (кому? чему?) | полицейскому / полицейской / ножу |
| `{x:acc}` | accusative (кого? что?) | полицейского / полицейскую / нож |
| `{x:ins}` | instrumental (кем? чем?) | полицейским / полицейской / ножом |
| `{x:prep}` | prepositional (о ком? о чём?) | полицейском / полицейской / ноже |
| `{x}` | bare = nominative | полицейский |

- Prepositions are yours to write, before the case they govern: « с {x:ins} », « у {x:gen} »,
  « о {x:prep} », « в {x:acc} ».
- An English placeholder with no form can still be a noun: when its value is an item, an object, a
  person or a cult (the context says), give it the case Russian needs:
  `You find {item} in {obj:the}.` → `Ты находишь {item:acc} в {obj:prep}.` On a plain value (an
  effect name, a sum, a number) a form does nothing: write the sentence so the value can stay as it is.
- **Capitalize the form name at the start of a sentence:** `{x:Nom} не решается напасть на тебя.` →
  « Полицейский не решается… ». A sentence that starts with a lowercase `{x:nom}` is rejected.
- People's names are not declined (they stay as written, in Latin letters): `{x:dat}` gives « Anna ».
  Where a name is likely, prefer a sentence in which the noun is the subject. Phrases such as
  « твой носитель » and « ты » ARE declined by the forms: `{x:acc}` gives « твоего носителя » or
  « тебя ».
- English `{x:The}`/`{x:the}`/`{x:a}` carry no case: choose the case from the Russian sentence.
  Never keep an English form.
- Never put an adjective of your own before or after the noun placeholder in a way that needs it to
  agree in case: rephrase.
- Agreement: past-tense verbs, short adjectives and participles that agree with the noun go in a
  select on that same placeholder; the gender is the grammatical one (`n` exists):
  `{x:Nom} {x, select, f{упала} n{упало} other{упал}}.` Pronouns too:
  `{x, select, f{она} n{оно} other{он}}`, `{x, select, f{её} other{его}}`.

## Plurals

Russian categories are `one` (1, 21, 31…), `few` (2–4, 22–24…), `many` (0, 5–20, 25…) and `other`
(fractions). ALWAYS write all four:
`{n, plural, one{# ход} few{# хода} many{# ходов} other{# хода}}`.

## Glossary (game terms)

| English | Russian | note |
|---|---|---|
| parasite | паразит (m) | |
| host | носитель (m) | for a man or a woman alike; « твой носитель » for the player's host |
| invade (a host) | захватить | « захватить носителя » |
| affinity | сродство | |
| consent | согласие | |
| assimilation | ассимиляция | |
| expiry (host expiring) | истощение / носитель истощается | the host is used up |
| energy | энергия | |
| evolution | эволюция | |
| improvement (evolution) | улучшение | |
| organ | орган | |
| body features | особенности тела | |
| brain probe | зондирование мозга | verb « зондировать мозг » |
| engram | энграмма | |
| clue | улика | |
| habitat | обиталище (n) | |
| microhabitat | микрообиталище | |
| assimilation cavity | полость ассимиляции | |
| biomineral (formation) | биоминеральное образование | |
| preservator | хранитель | |
| watcher | наблюдатель | |
| ovum | ovum | Latin, kept |
| parthenogenesis | партеногенез | |
| the Group | Группа | the secret organization; capital Г |
| team (Group agents) | отряд | |
| alertness | бдительность | how alert NPCs are |
| area | зона | |
| region | регион | |
| sewers | канализация | |
| event timeline | хронология событий | |
| conversation / chat | разговор | |
| follower (cult) | последователь / последовательница | |
| cult | культ (m) | |
| Sanctum | Sanctum (m) | Latin, kept and not declined: « в Sanctum », « из Sanctum », never « Святилище » |
| smash (the drug, its effect) | smash (m) | a street-drug name, kept |
| ordeal | испытание | « общинное испытание », « нечестивое испытание » |
| combat mission | боевое задание | |
| power / resources (cult) | сила / ресурсы | |
| combat / media / lawfare / corporate / political (resource kinds) | бой / СМИ / право / бизнес / политика | |
| BazaarNet | BazaarNet | brand, kept |
| occasio | occasio | Latin, kept |
| pseudocampus | pseudocampus | Latin-like organ name, kept |
| false memories | ложные воспоминания | |
| Spoon mode / Sandbox mode | режим Spoon / режим песочницы | |
| goal | цель | |
| HUD | интерфейс | |
| grip (on a host) | хватка | |
| habitat growth | нарост обиталища | |
| striker (cult rank) | штурмовик | |
| growth points | очки роста | |
| slot (body feature) | ячейка | |
| save slot | ячейка | « Игра сохранена в ячейку 2 » |
| regional controller | региональный куратор | never « контролер » |
| blackops (agent) | агент спецопераций | never « спецназ » |
| mold (construction organ) | матрица | never « форма » |
| camouflage layer | маскирующий слой | |
| spine (turret shot) | шип | never « игла » |
| dumb / weak-willed / drug addict (traits) | тугодумие / слабоволие / наркозависимость | flaw lines name the trait as in the trait list |
| unaussprechliche kult | Unaussprechliche kult (m, sg.) | German, kept; « его », never « их » |
| job (host) | профессия | |
| Strength / Constitution / Intellect / Psyche | Сила / Телосложение / Интеллект / Психика | host attributes |
| trait / attribute / effect / skill | черта / атрибут / эффект / навык | |
| log | журнал | the message log |
| pedia | энциклопедия | |

Keep in Latin, exactly: Cultus Carnis, Carnis Chorus, Uterus Susurro, Sudor Sigillum, Viscus
Evangelium, Vena Arcanum, Lingua Mare, Os Nativitas, Ora Mens, Massa Liturgia, Carnis Speculum, Cor
Nefandum and every other Latin cult or organ name.
