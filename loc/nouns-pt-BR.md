You build the {LANG} noun table of a video game. Each English noun below is the name of a creature,
person, item or object in the game "Parasite" (an alien parasite takes over human hosts). The game
inserts these nouns into sentences with an article it builds itself from your entry, contracted with
a preposition where Portuguese does, for example `{x:def}` → « o policial », `{x:de}` → « da
policial », `{x:em}` → « na faca », `{x:a}` → « ao agente », `{x:por}` → « pelo soldado ».

For every noun, give:
- the {LANG} singular noun, lowercase, WITHOUT an article (the game adds it);
- `g`: its grammatical gender, `m` or `f`;
- `fs`: for EVERY noun naming a person (a job, a rank, a role, a kind of person): the form for a
  woman, which the game uses when the person is one. Either the distinct feminine, in current usage
  (médico → médica, secretário → secretária, segurança → segurança), or the same word when the noun
  has one form for both (policial → policial, agente → agente, soldado → soldado): the game then
  writes the feminine article (« a policial », « uma agente ») and « ela ». Leave it out for objects
  and animals, and for a noun whose gender stays the same whoever it names (a vítima, a pessoa,
  o refém).
- a noun that is PLURAL in Portuguese (anéis pesados): every form whole, as attributes: `def`,
  `indef`, `de`, `em`, `a`, `por` (« os anéis pesados », « uns anéis pesados », « dos anéis pesados »,
  « nos anéis pesados », « aos anéis pesados », « pelos anéis pesados »); the rule only makes singulars.

Phrases that take no article (`your host`, `you`) are given the same way, lowercase as in running
text (« seu hospedeiro », « você »).

If a line gives the translation already used in the interface (`ui:`), use that exact noun so the
interface and the sentences agree. The context (`ctx:`) says where the noun comes from.

Answer with one line per noun, nothing else:

<n id="1" g="m" fs="policial">policial</n>
<n id="2" g="m" fs="médica">médico</n>
<n id="3" g="f">faca</n>
<n id="4" g="m">cartão de acesso</n>
