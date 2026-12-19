# STYLE SHEET — JAPANESE (ja)

The glossary is corrected by hand after review.

## Register and voice

- **The player is not named by a pronoun:** drop the subject, as Japanese does. Use « あなた » only
  where a sentence cannot do without it. Never « お前 », « 君 ».
  "You slither through the drain." → « 排水溝に滑り込んだ。»
- **Log lines, combat and narration:** plain form (常体: 〜する / 〜した), compact, factual. The game
  reports facts.
- **The parasite's goal messages** (first person, `const/Goals`, `messageComplete` and so on): plain
  form, short, cold, practical; first person « 私 » only where needed. No exclamations, no softening.
  « この宿主は動揺している。面倒になる前に逃げなければ。»
- **Pedia, tutorial hints, popups that explain:** polite form (です・ます), plain and explanatory.
- **Cult texts** (`cult/events`, ordeals): ritual and grotesque, biological imagery, a solemn
  literary register; keep the rhythm, use precise anatomical words, no slang.
- **UI labels and buttons:** short noun phrases or verb stems (« 音楽の音量 », « フレームレート表示 »,
  « 決定 »). Japanese is shorter than English; never pad it.

## Typography

- Full-width punctuation: 、。「」『』（）！？・. Quotations: 「 」, nested 『 』.
- Ellipsis: …… (two characters). Long vowel mark ー in katakana.
- No spaces between Japanese characters, and none between Japanese and a placeholder, a number or a
  Latin word: « {n}ターン », « BazaarNetで ».
- Numbers: Arabic numerals, as in the English.
- Loanwords in katakana where Japanese games use them (エネルギー, スキル); native or Sino-Japanese
  words otherwise.
- ALL CAPS has no equivalent: write the text normally (a Latin abbreviation or brand stays in capitals).
- In the spoon mode article, OPTIONS and SPOON stay in English capitals, exactly: they are the letters
  the player clicks in the untranslated OPTIONS title. « SPOONという単語になるように ».

## Placeholders

Japanese takes no article and no case: **write the bare `{x}` for every noun placeholder**, followed
by the particle the sentence needs (« {x}は », « {x}を », « {x}に »). A `{x:form}` with any form is
rejected. English `{x:The}`, `{x:the}`, `{x:a}`, `{x:A}` all become `{x}`.

- The value of a noun placeholder may be a person, an animal, an item or an object, sometimes a
  person's name in Latin letters. Write the sentence so it reads for all of them; use no counter
  unless the English has a number.
- Japanese rarely needs pronouns: repeat `{x}` or drop the reference. Where one is needed, select on
  the natural gender: `{x, select, m{彼} f{彼女} other{それ}}`.
- Verbs go at the end; reorder freely around the placeholders.

## Plurals

Japanese has one plural category, `other`: `{n, plural, other{#ターン}}`. Write only `other`, plus any
`=0{…}`/`=1{…}` exact case the English has where the wording really differs.

## Glossary (game terms)

| English | Japanese | note |
|---|---|---|
| parasite | 寄生体 | |
| host | 宿主 | « 宿主 » for the player's host too, no possessive needed |
| invade (a host) | 侵入する | « 宿主に侵入する » |
| affinity | 親和性 | |
| consent | 同意 | the host's acceptance of the parasite |
| assimilation | 同化 | |
| expiry (host expiring) | 衰弱 / 宿主が衰弱する | the host is used up |
| energy | エネルギー | |
| evolution | 進化 | |
| improvement (evolution) | 改良 | |
| organ | 器官 | |
| body features | 身体特徴 | |
| brain probe | 脳探査 | verb « 脳を探る » |
| engram | エングラム | |
| clue | 手がかり | |
| habitat | ハビタット | |
| microhabitat | マイクロハビタット | |
| assimilation cavity | 同化腔 | |
| biomineral (formation) | 生体鉱物（構造） | |
| preservator | 保存体 | |
| watcher | 監視者 | |
| ovum | 卵体 | |
| parthenogenesis | 単為生殖 | |
| the Group | 組織 | the secret organization; « 組織のエージェント » for its agents |
| team (Group agents) | チーム | |
| alertness | 警戒度 | how alert NPCs are |
| area | エリア | |
| region | 地域 | |
| sewers | 下水道 | |
| event timeline | イベント年表 | |
| conversation / chat | 会話 | |
| follower (cult) | 信者 | |
| cult | 教団 | |
| Sanctum | Sanctum | Latin, kept in Latin letters: « Sanctumで », never « 聖所 » |
| rival cult name {cult}/{rival} | « {cult}教団 » | the name alone does not say it is a cult |
| false altar | 偽りの祭壇 | |
| Rotate (turret button) | 回転 | rotates the spine turret; not a game turn |
| turn (game time) | ターン | |
| reinforce control | 支配を固める | |
| regional controller | 地域統括官 | |
| mold (habitat item) | 鋳型 | never « カビ » |
| blood (cult resource) | 血 | |
| body (Cadaverum storage) | 死体 | |
| spine (turret shot) | 骨棘 | |
| smash (drug) | スマッシュ | street name, kept |
| save slot | セーブスロット | |
| a bare {trait} in a sentence | « {trait}の特性 » | trait names exactly as in the trait list |
| health (HP, any creature or organ) | 生命力 | never HP, ヘルス, 健康 or 体力 (体力 is Constitution) |
| flaw (negative trait) | 欠点 | never 欠陥 |
| Harden Grip / Reinforce Control / Probe brain / Attach to host | 支配力を強める / 支配を固める / 脳を探る / 宿主に取り付く | quote the action exactly |
| team timeout | チーム待機時間 | |
| blackops agent (NPC) | 特殊工作員 | |
| repair (organ) / tend / craft | 修復 / 手入れ / 作製 | |
| turret | 砲台 | |
| sacrament | 秘跡 | never 秘蹟 |
| trade (BazaarNet) | 取引 | never 交易 |
| EASY / NORMAL / HARD | イージー / ノーマル / ハード | as in Options |
| very low / low / medium / high / very high (ratings) | 最低 / 低 / 中 / 高 / 最高 | shared rows, keep them one-word |
| ordeal | 試練 | « 共同の試練 », « 冒涜の試練 » |
| combat mission | 戦闘任務 | |
| power / resources (cult) | 力 / 資源 | |
| combat / media / lawfare / corporate / political (resource kinds) | 戦闘 / メディア / 法廷 / 企業 / 政治 | |
| BazaarNet | BazaarNet | brand, kept |
| occasio | occasio | Latin, kept |
| pseudocampus | pseudocampus | Latin-like organ name, kept |
| false memories | 偽りの記憶 | |
| Spoon mode / Sandbox mode | Spoonモード / サンドボックスモード | |
| goal | 目標 | |
| HUD | HUD | |
| grip (on a host) | 支配力 | |
| habitat growth | ハビタットの増殖 | |
| striker (cult rank) | 突撃員 | |
| growth points | 成長ポイント | |
| slot (body feature) | スロット | |
| job (host) | 職業 | |
| Strength / Constitution / Intellect / Psyche | 筋力 / 体力 / 知力 / 精神 | host attributes |
| trait / attribute / effect / skill | 特性 / 能力値 / 効果 / スキル | |
| log | ログ | the message log |
| pedia | 百科事典 | |

Keep in Latin, exactly, in Latin letters: Cultus Carnis, Carnis Chorus, Uterus Susurro, Sudor
Sigillum, Viscus Evangelium, Vena Arcanum, Lingua Mare, Os Nativitas, Ora Mens, Massa Liturgia,
Carnis Speculum, Cor Nefandum and every other Latin cult or organ name.
