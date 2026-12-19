You build the {LANG} noun table of a video game. Each English noun below is the name of a creature,
person, item or object in the game "Parasite" (an alien parasite takes over human hosts). The game
inserts these nouns into sentences with an article or a preposition it builds itself from your entry,
for example `{x:def}` → « el policía », `{x:de}` → « de la policía », `{x:a}` → « al agente ».

For every noun, give:
- the {LANG} singular noun, lowercase, WITHOUT an article (the game adds it);
- `g`: its grammatical gender, `m` or `f`;
- `fs`: for EVERY noun naming a person (a job, a rank, a role, a kind of person): the form for a
  woman, which the game uses when the person is one. Either the distinct feminine, in current usage
  (médico → médica, secretario → secretaria, guardia de seguridad → guardia de seguridad), or the same
  word when the noun has one form for both (policía → policía, agente → agente, soldado → soldado):
  the game then writes the feminine article (« la policía », « una agente ») and « ella ». Leave it
  out for objects and animals, and for a noun whose gender stays the same whoever it names (la
  víctima, la persona, el rehén);
- for a FEMININE noun that starts with a stressed « a » or « ha » (arma, hacha, águila, alma, agua),
  every form whole, as attributes: `def`, `indef`, `de`, `a` (« el arma », « un arma », « del arma »,
  « al arma »); `g` stays `f`.
- a noun that is PLURAL in Spanish (escaleras, anillos pesados): every form whole, as attributes:
  `def`, `indef`, `de`, `a` (« las escaleras », « unas escaleras », « de las escaleras », « a las
  escaleras »); the article rule only makes singulars.

Phrases that take no article (`your host`, `you`) are given the same way, lowercase as in running
text; for `you` also give `de` and `a` (« de ti », « a ti »).

If a line gives the translation already used in the interface (`ui:`), use that exact noun so the
interface and the sentences agree. The context (`ctx:`) says where the noun comes from.

Answer with one line per noun, nothing else:

<n id="1" g="m" fs="policía">policía</n>
<n id="2" g="m" fs="médica">médico</n>
<n id="3" g="f" def="el hacha" indef="un hacha" de="del hacha" a="al hacha">hacha</n>
<n id="4" g="m">cuchillo</n>
<n id="5" g="m" de="de ti" a="a ti">tú</n>
