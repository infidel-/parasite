# STYLE SHEET — SPANISH (es)

Register (« tú ») chosen by the developer. Spanish from Spain, written so it also reads naturally in
Latin America (Steam's Latin American Spanish players get this translation too). The glossary is
corrected by hand after review.

## Register and voice

- **The player is addressed with « tú »** everywhere: log, interface, pedia, popups. Never
  « usted » for the player.
  "You slither through the drain." → « Te deslizas por el desagüe. »
  Instructions as tú-imperatives: « Elige », « Pulsa ».
- **Never « vosotros »** (forms or pronouns: os, vuestro, habéis). A plural "you" is « ustedes ».
  Avoid words that are vulgar or odd in Latin America (« coger » → « tomar », « agarrar »).
- **The parasite's goal messages** (first person, `const/Goals`, `messageComplete` and so on) stay
  in short, cold, practical first-person sentences. No exclamations, no softening.
  « Este huésped está inquieto, debo huir para evitar problemas. »
- **Log lines:** present tense, compact, neutral. The game reports facts.
- **Pedia:** plain, explanatory Spanish, tú.
- **Cult texts** (`cult/events`, ordeals): ritual and grotesque, biological imagery. Keep the
  rhythm, use precise anatomical words, no slang.
- **UI labels and buttons:** infinitive or noun phrase, short, sentence case (capital on the first
  word only: « Volumen de la música », « Mostrar fotogramas por segundo »). Stay within about 130 %
  of the English length.

## Typography

- Questions and exclamations open with ¿ and ¡: « ¿Quién eres? », « ¡Huye! ». The opening mark goes
  where the question starts, which may be mid-sentence.
- No space before `:` `;` `!` `?`.
- Quotation marks: «comillas angulares», no space inside them (the « x » in this sheet is only
  layout); nested: “inglesas”.
- Use `…` (one character) for ellipses.
- Numbers: a plain number, as in the English; thousands take a no-break space (10 000), never a
  plain one, so a line can't wrap inside the number.
- ALL CAPS stays ALL CAPS and keeps its accents (« EVOLUCIÓN »).
- In the spoon mode article, OPTIONS and SPOON stay in English capitals, exactly: they are the letters
  the player clicks in the untranslated OPTIONS title.

## Noun forms in placeholders

A `{x:form}` placeholder is a noun (person, item, object). The game builds the article for you, so
NEVER write « el », « la », « un », « una », « del », « al » before a noun placeholder. Pick the form:

| form | gives | English equivalent |
|---|---|---|
| `{x:def}` | el soldado / la secretaria / el hacha | the |
| `{x:indef}` | un soldado / una secretaria | a |
| `{x:de}` | del soldado / de la secretaria / de Marcos | of the / from the |
| `{x:a}` | al soldado / a la secretaria / a Marcos | to the; the personal « a » |
| `{x}` | soldado (bare) | bare noun |

- **The personal « a »:** a person or an animal as the direct object takes `{x:a}`
  (« Atacas {x:a} » → « Atacas al soldado »); a thing takes `{x:def}` (« Recoges {x:def} »).
- An English placeholder with no form can still be a noun: when its value is an item, an object, a
  person or a cult (the context says), give it the form Spanish needs:
  `Drop {item}` → `Soltar {item:def}`. On a plain value (an effect name, a sum, a number) a form
  does nothing: write the sentence so it needs no article there.
- Capitalize the form name at the start of a sentence: `{x:Def} duda en atacarte.` →
  « El soldado duda… », « La policía duda… ». `{x:Indef}` gives « Un soldado… ».
- People's names and phrases such as « tu huésped » never get an article: `{x:def}` gives just
  « Marcos » or « tu huésped », `{x:a}` gives « a Marcos ». The forms above stay correct for every case.
- English `{x:The}` → `{x:Def}`, `{x:the}` → `{x:def}` (or `{x:a}`/`{x:de}` where Spanish needs the
  preposition), `{x:a}`/`{x:A}` → `{x:indef}`/`{x:Indef}`. Never keep an English form.
- Never put an adjective of your own between the article and the noun: rephrase.
- Agreement: adjectives and participles that agree with the noun go in a select on that same
  placeholder: `{x:Def} está {x, select, f{herida} other{herido}}.` Pronouns too:
  `{x, select, f{ella} other{él}}`, `{x, select, f{la} other{lo}}`. The gender is the grammatical
  one (« la policía » for a woman, « el arma »: feminine).

## Plurals

Write `one` and `other`: `{n, plural, one{# turno} other{# turnos}}`. Write both cases, even where
the English only needs `other`.

## Glossary (game terms)

| English | Spanish | note |
|---|---|---|
| parasite | parásito (m) | |
| host | huésped (m) | the biological term, for a man or a woman alike; « tu huésped » for the player's host; never « anfitrión » |
| invade (a host) | invadir | |
| affinity | afinidad | |
| consent | consentimiento | |
| assimilation | asimilación | |
| expiry (host expiring) | deterioro / el huésped se deteriora | the host is used up |
| energy | energía | |
| evolution | evolución | |
| improvement (evolution) | mejora | |
| organ | órgano | |
| body features | rasgos corporales | |
| brain probe | sondeo cerebral | verb « sondear el cerebro » |
| engram | engrama | |
| clue | pista | |
| habitat | hábitat (m) | |
| microhabitat | microhábitat | |
| assimilation cavity | cavidad de asimilación | |
| biomineral (formation) | (formación) biomineral | |
| preservator | preservador | |
| watcher | vigía | |
| ovum | ovum | Latin, kept |
| parthenogenesis | partenogénesis | |
| the Group | el Grupo | the secret organization; capital G |
| team (Group agents) | equipo | |
| alertness | alerta | how alert NPCs are |
| area | zona | |
| region | región | |
| sewers | alcantarillas | |
| event timeline | cronología de eventos | |
| conversation / chat | conversación | |
| follower (cult) | seguidor / seguidora | |
| cult | secta (f) | |
| ordeal | prueba | « prueba comunal », « prueba profana » |
| combat mission | misión de combate | |
| power / resources (cult) | poder / recursos | |
| combat / media / lawfare / corporate / political (resource kinds) | combate / medios / justicia / empresa / política | as a complement: « recurso de política », never an adjective (« recurso político ») |
| Sanctum | Sanctum (m) | Latin, kept: « el Sanctum », never « santuario » |
| ribwall | muro de costillas | |
| tend (an organ) | cuidar | « menú de cuidado » |
| attach (to a host) | adherirse | |
| coaxing / coercion (skills) | persuasión / coerción | a trait that raises a skill names it the same way |
| BazaarNet | BazaarNet | brand, kept |
| occasio | occasio | Latin, kept |
| pseudocampus | pseudocampus | Latin-like organ name, kept |
| false memories | recuerdos falsos | |
| Spoon mode / Sandbox mode | modo Spoon / modo sandbox | |
| goal | objetivo | |
| HUD | HUD (m) | |
| grip (on a host) | agarre | |
| habitat growth | excrecencia del hábitat | |
| striker (cult rank) | asaltante | |
| growth points | puntos de crecimiento | |
| slot (body feature) | espacio | |
| job (host) | empleo | |
| Strength / Constitution / Intellect / Psyche | Fuerza / Constitución / Intelecto / Psique | host attributes |
| trait / attribute / effect / skill | rasgo / atributo / efecto / habilidad | |
| log | registro | the message log |
| pedia | enciclopedia | |

Keep in Latin, exactly: Cultus Carnis, Carnis Chorus, Uterus Susurro, Sudor Sigillum, Viscus
Evangelium, Vena Arcanum, Lingua Mare, Os Nativitas, Ora Mens, Massa Liturgia, Carnis Speculum, Cor
Nefandum and every other Latin cult or organ name.
