You build the {LANG} noun table of a video game. Each English noun below is the name of a creature,
person, item or object in the game "Parasite" (an alien parasite takes over human hosts). The game
inserts these nouns into sentences in the case the sentence asks for, from your entry, for example
`{x:gen}` → « полицейского », `{x:ins}` → « ножом », and « полицейской » for a woman.

For every noun, give:
- the {LANG} singular noun in the nominative, lowercase (a proper adjective + noun is fine:
  « штурмовая винтовка »);
- `g`: its grammatical gender, `m`, `f` or `n`;
- `gen`, `dat`, `acc`, `ins`, `prep`: its five other cases, singular, ALWAYS all five, the whole
  phrase declined (« штурмовой винтовки »). The accusative of a person or an animal is the genitive
  form for a masculine noun (« полицейского »), of a thing the nominative (« нож »);
- `fs`: for EVERY noun naming a person (a job, a rank, a role, a kind of person): the form for a
  woman, which the game uses when the person is one, in current usage (полицейский → полицейская,
  охранник → охранница, учитель → учительница). Where Russian has no feminine word (агент, врач,
  солдат), give the same word: the game then agrees verbs in the feminine (« агент сказала »).
  Leave it out for objects and animals, and for a noun whose gender stays the same whoever it names
  (жертва, заложник, носитель);
- with `fs`, its five cases too, as `fgen`, `fdat`, `facc`, `fins`, `fprep` (« полицейской »,
  « полицейской », « полицейскую », « полицейской », « полицейской »; for « агент »: « агента »,
  « агенту », « агента », « агентом », « агенте »).

Phrases (`your host`, `you`) are given the same way, lowercase as in running text, with their five
cases (твой носитель → твоего носителя / твоему носителю / твоего носителя / твоим носителем /
твоём носителе; ты → тебя / тебе / тебя / тобой / тебе).

If a line gives the translation already used in the interface (`ui:`), use that exact noun so the
interface and the sentences agree. The context (`ctx:`) says where the noun comes from.

Answer with one line per noun, nothing else:

<n id="1" g="m" gen="полицейского" dat="полицейскому" acc="полицейского" ins="полицейским" prep="полицейском" fs="полицейская" fgen="полицейской" fdat="полицейской" facc="полицейскую" fins="полицейской" fprep="полицейской">полицейский</n>
<n id="2" g="m" gen="ножа" dat="ножу" acc="нож" ins="ножом" prep="ноже">нож</n>
<n id="3" g="f" gen="ключ-карты" dat="ключ-карте" acc="ключ-карту" ins="ключ-картой" prep="ключ-карте">ключ-карта</n>
<n id="4" g="m" gen="твоего носителя" dat="твоему носителю" acc="твоего носителя" ins="твоим носителем" prep="твоём носителе">твой носитель</n>
