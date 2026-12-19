# STYLE SHEET — BRAZILIAN PORTUGUESE (pt-BR)

Register (« você ») chosen by the developer. Brazilian Portuguese (Steam's Portuguese players from
Portugal get this translation too). The glossary is corrected by hand after review.

## Register and voice

- **The player is addressed with « você »** everywhere: log, interface, pedia, popups, with
  third-person verb forms. Never « tu », never « o senhor ».
  "You slither through the drain." → « Você desliza pelo ralo. » Drop « você » where the sentence
  is clear without it, as Brazilian writing does.
  Instructions as imperatives in the « você » form: « Escolha », « Pressione ».
- **The parasite's goal messages** (first person, `const/Goals`, `messageComplete` and so on) stay
  in short, cold, practical first-person sentences. No exclamations, no softening.
  « Este hospedeiro está agitado, preciso fugir para evitar problemas. »
- **Log lines:** present tense, compact, neutral. The game reports facts.
- **Pedia:** plain, explanatory Portuguese, você.
- **Cult texts** (`cult/events`, ordeals): ritual and grotesque, biological imagery. Keep the
  rhythm, use precise anatomical words, no slang.
- **UI labels and buttons:** infinitive or noun phrase, short, sentence case (capital on the first
  word only: « Volume da música », « Mostrar quadros por segundo »). Stay within about 130 % of the
  English length.
- Current Brazilian spelling (Acordo Ortográfico 1990): « ideia », « voo », no trema.

## Typography

- No space before `:` `;` `!` `?`.
- Quotation marks: “aspas curvas”; nested: ‘simples’.
- Use `…` (one character) for ellipses.
- Numbers: a plain number, as in the English.
- ALL CAPS stays ALL CAPS and keeps its accents (« EVOLUÇÃO »).
- In the spoon mode article, OPTIONS and SPOON stay in English capitals, exactly: they are the letters
  the player clicks in the untranslated OPTIONS title.

## Noun forms in placeholders

A `{x:form}` placeholder is a noun (person, item, object). The game builds the article, and its
contraction with de/em/a/por, for you, so NEVER write « o », « a », « um », « do », « na », « ao »,
« pelo » … before a noun placeholder. Pick the form:

| form | gives | English equivalent |
|---|---|---|
| `{x:def}` | o soldado / a secretária | the |
| `{x:indef}` | um soldado / uma secretária | a |
| `{x:de}` | do soldado / da secretária / de Marcos | of the / from the |
| `{x:em}` | no soldado / na secretária / em Marcos | in the / on the |
| `{x:a}` | ao soldado / à secretária / a Marcos | to the |
| `{x:por}` | pelo soldado / pela secretária / por Marcos | by the / through the |
| `{x}` | soldado (bare) | bare noun |

- Other prepositions take `{x:def}` after them: « com {x:def} », « para {x:def} », « sobre {x:def} ».
- An English placeholder with no form can still be a noun: when its value is an item, an object, a
  person or a cult (the context says), give it the form Portuguese needs:
  `Drop {item}` → `Largar {item:def}`. On a plain value (an effect name, a sum, a number) a form
  does nothing: write the sentence so it needs no article there.
- Capitalize the form name at the start of a sentence: `{x:Def} hesita em atacar você.` →
  « O soldado hesita… », « A policial hesita… ». `{x:Indef}` gives « Um soldado… ».
- People's names and phrases such as « seu hospedeiro » never get an article: `{x:def}` gives just
  « Marcos » or « seu hospedeiro », `{x:de}` gives « de Marcos ». The forms above stay correct for
  every case.
- English `{x:The}` → `{x:Def}`, `{x:the}` → `{x:def}` (or the contracted form a preposition needs),
  `{x:a}`/`{x:A}` → `{x:indef}`/`{x:Indef}`. Never keep an English form.
- Never put an adjective of your own between the article and the noun: rephrase.
- Agreement: adjectives and participles that agree with the noun go in a select on that same
  placeholder: `{x:Def} está {x, select, f{ferida} other{ferido}}.` Pronouns too:
  `{x, select, f{ela} other{ele}}`, `{x, select, f{dela} other{dele}}`. The gender is the
  grammatical one (« a policial » for a woman, « a faca »).

## Plurals

Write `one` and `other`: `{n, plural, one{# turno} other{# turnos}}`. Write both cases, even where
the English only needs `other`.

## Glossary (game terms)

| English | Portuguese | note |
|---|---|---|
| parasite | parasita (m) | |
| host | hospedeiro (m) | the biological term, for a man or a woman alike; « seu hospedeiro » for the player's host |
| invade (a host) | invadir | |
| affinity | afinidade | |
| consent | consentimento | |
| assimilation | assimilação | |
| expiry (host expiring) | deterioração / o hospedeiro se deteriora | the host is used up |
| energy | energia | |
| evolution | evolução | |
| improvement (evolution) | melhoria | |
| organ | órgão | |
| body features | características corporais | |
| brain probe | sondagem cerebral | verb « sondar o cérebro » |
| engram | engrama | |
| clue | pista | |
| habitat | habitat (m) | |
| microhabitat | micro-habitat | |
| assimilation cavity | cavidade de assimilação | |
| biomineral (formation) | (formação) biomineral | |
| preservator | preservador | |
| watcher | vigia | |
| ovum | ovum | Latin, kept |
| parthenogenesis | partenogênese | |
| the Group | o Grupo | the secret organization; capital G |
| team (Group agents) | equipe | |
| alertness | alerta | how alert NPCs are |
| area | área | |
| region | região | |
| sewers | esgotos | |
| event timeline | linha do tempo de eventos | |
| conversation / chat | conversa | |
| follower (cult) | seguidor / seguidora | |
| cult | seita (f) | |
| Sanctum | Sanctum (m) | Latin, kept: « o Sanctum », never « santuário » |
| smash (the drug, its effect) | smash (m) | a street-drug name, kept |
| ordeal | provação | « provação comunal », « provação profana » |
| combat mission | missão de combate | |
| power / resources (cult) | poder / recursos | |
| combat / media / lawfare / corporate / political (resource kinds) | combate / mídia / justiça / empresarial / política | |
| BazaarNet | BazaarNet | brand, kept |
| occasio | occasio | Latin, kept |
| pseudocampus | pseudocampus | Latin-like organ name, kept |
| false memories | memórias falsas | |
| Spoon mode / Sandbox mode | modo Spoon / modo sandbox | |
| goal | objetivo | |
| HUD | HUD (m) | |
| grip (on a host) | controle | |
| control (of a host, the stat and « Reforçar controle ») | controle | the same word as grip: never « domínio » |
| the Group's file (on the parasite) | dossiê (m) | « Enterrar o dossiê »; closing the file is the idiom « arquivar o caso » |
| very low … very high (the shared scale) | muito baixo, baixo, médio, alto, muito alto | masculine always: one string fills many labels |
| habitat growth | excrescência do habitat | |
| striker (cult rank) | atacante | |
| growth points | pontos de crescimento | |
| slot (body feature) | espaço | |
| job (host) | emprego | |
| Strength / Constitution / Intellect / Psyche | Força / Constituição / Intelecto / Psique | host attributes |
| trait / attribute / effect / skill | traço / atributo / efeito / habilidade | |
| log | registro | the message log |
| pedia | enciclopédia | |

Keep in Latin, exactly: Cultus Carnis, Carnis Chorus, Uterus Susurro, Sudor Sigillum, Viscus
Evangelium, Vena Arcanum, Lingua Mare, Os Nativitas, Ora Mens, Massa Liturgia, Carnis Speculum, Cor
Nefandum and every other Latin cult or organ name.
