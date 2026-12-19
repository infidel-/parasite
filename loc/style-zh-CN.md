# STYLE SHEET — SIMPLIFIED CHINESE (zh-CN)

Mainland Simplified Chinese. The glossary is corrected by hand after review.

## Register and voice

- **The player is « 你 »** everywhere: log, interface, pedia, popups. Never « 您 ». Drop « 你 »
  where the sentence is clear without it.
  "You slither through the drain." → « 你钻进了排水管。»
- **The parasite's goal messages** (first person, `const/Goals`, `messageComplete` and so on) stay
  in short, cold, practical first-person sentences with « 我 ». No exclamations, no softening.
  « 这个宿主很焦躁，我得逃走，免得惹麻烦。»
- **Log lines:** compact, neutral, factual. Use 了 for completed actions where natural; no filler.
- **Pedia:** plain, explanatory Chinese.
- **Cult texts** (`cult/events`, ordeals): ritual and grotesque, biological imagery. A slightly
  literary register (书面语) fits; keep the rhythm, use precise anatomical words, no internet slang.
- **UI labels and buttons:** short verb or noun phrases (« 音乐音量 », « 显示帧率 »). Chinese is shorter
  than English; never pad it.

## Typography

- Full-width punctuation in Chinese text: ，。：；！？、（）《》. Quotation marks: “ ” and, nested, ‘ ’.
- Ellipsis: …… (two characters). Dash: ——.
- No spaces between Chinese characters, and none between Chinese and a placeholder, a number or a
  Latin word: « 你获得了{n}点能量 », « 使用BazaarNet ».
- Numbers: Arabic numerals, as in the English.
- ALL CAPS has no equivalent: write the text normally (a Latin abbreviation or brand stays in capitals).
- In the spoon mode article, OPTIONS and SPOON stay in English capitals, exactly: they are the letters
  the player clicks in the untranslated OPTIONS title. Explain the word if needed: « 拼出 SPOON 一词 ».

## Placeholders

Chinese takes no article and no case: **write the bare `{x}` for every noun placeholder.** A
`{x:form}` with any form is rejected. English `{x:The}`, `{x:the}`, `{x:a}`, `{x:A}` all become `{x}`.

- The value of a noun placeholder may be a person, an animal, an item or an object, sometimes a
  person's name in Latin letters. Write the sentence so it reads for all of them: choose a measure
  word that fits every value (« 一名 » only when it is always a person, « 一个 » otherwise), or leave
  the measure word out.
- Pronouns that refer to a noun placeholder go in a select on it; the gender is the natural one:
  `{x, select, m{他} f{她} other{它}}`, `{x, select, m{他的} f{她的} other{它的}}`. Often you can
  repeat `{x}` or drop the pronoun instead, which reads better.
- Particles and verbs go around the placeholder as Chinese needs: « {x}攻击了{target} ».

## Plurals

Chinese has one plural category, `other`: `{n, plural, other{#回合}}`. Write only `other`, plus any
`=0{…}`/`=1{…}` exact case the English has where the wording really differs.

## Glossary (game terms)

| English | Chinese | note |
|---|---|---|
| parasite | 寄生体 | |
| host | 宿主 | « 你的宿主 » for the player's host |
| invade (a host) | 入侵 | « 入侵宿主 » |
| affinity | 亲和度 | |
| consent | 认同 | the host's acceptance of the parasite |
| assimilation | 同化 | |
| expiry (host expiring) | 衰竭 / 宿主衰竭 | the host is used up |
| energy | 能量 | |
| evolution | 进化 | |
| improvement (evolution) | 改良 | |
| organ | 器官 | |
| body features | 身体特征 | |
| brain probe | 脑部探查 | verb « 探查大脑 » |
| engram | 记忆印迹 | |
| clue | 线索 | |
| habitat | 栖息地 | |
| microhabitat | 微型栖息地 | |
| assimilation cavity | 同化腔 | |
| biomineral (formation) | 生物矿物（结构） | |
| preservator | 保存者 | |
| watcher | 守望者 | |
| ovum | 卵体 | |
| parthenogenesis | 孤雌生殖 | |
| the Group | 组织 | the secret organization; « 组织特工 » for its agents |
| team (Group agents) | 小队 | |
| alertness | 警觉度 | how alert NPCs are |
| area | 区域 | |
| region | 地区 | |
| sewers | 下水道 | |
| event timeline | 事件时间线 | |
| conversation / chat | 对话 | |
| follower (cult) | 信徒 | |
| cult | 教团 | |
| Sanctum | Sanctum | Latin, kept in Latin letters: « 在Sanctum中 », never « 圣所 » |
| rival cult name {cult}/{rival} | « {cult}教团 » | the name alone does not say it is a cult |
| false altar | 伪祭坛 | never « 伪坛 » |
| reinforce control | 巩固控制 | never « 强化控制 » |
| regional controller | 地区主管 | |
| mold (habitat item) | 模具 | never « 霉菌 » |
| blood (cult resource) | 鲜血 | |
| body (Cadaverum storage) | 尸体 | |
| spine (turret shot) | 骨刺 | |
| early invasion | 提前入侵 | |
| a bare {trait} in a sentence | « {trait}特质 » | trait names as in the trait list: 酒鬼, 瘾君子, 用刀专家, 贪婪账簿 |
| ordeal | 试炼 | « 共同试炼 », « 亵渎试炼 » |
| combat mission | 战斗任务 | |
| power / resources (cult) | 力量 / 资源 | |
| combat / media / lawfare / corporate / political (resource kinds) | 战斗 / 媒体 / 法律 / 企业 / 政治 | |
| BazaarNet | BazaarNet | brand, kept |
| occasio | occasio | Latin, kept |
| pseudocampus | pseudocampus | Latin-like organ name, kept |
| false memories | 虚假记忆 | |
| Spoon mode / Sandbox mode | Spoon模式 / 沙盒模式 | |
| goal | 目标 | |
| HUD | 界面 | |
| grip (on a host) | 控制力 | |
| habitat growth | 栖息地增生 | |
| striker (cult rank) | 突击者 | |
| growth points | 成长点数 | |
| slot (body feature) | 槽位 | |
| job (host) | 职业 | |
| Strength / Constitution / Intellect / Psyche | 力量 / 体质 / 智力 / 心智 | host attributes |
| trait / attribute / effect / skill | 特质 / 属性 / 效果 / 技能 | |
| log | 日志 | the message log |
| pedia | 百科 | |

Keep in Latin, exactly, in Latin letters: Cultus Carnis, Carnis Chorus, Uterus Susurro, Sudor
Sigillum, Viscus Evangelium, Vena Arcanum, Lingua Mare, Os Nativitas, Ora Mens, Massa Liturgia,
Carnis Speculum, Cor Nefandum and every other Latin cult or organ name.
