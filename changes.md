# Changes

## 1.2.2

### Changes
- ai: calm people more than 20 tiles away leave even in plain sight
- art: new brambles in the wilderness and potted plants in corporate towers
- art: new cars, lamp posts and tyre stacks in the research compound
- art: new military vehicles
- art: new sewer clutter
- art: new spaceship
- art: new street lamps
- art: new trees, bushes and ferns
- game: [beta] terminal version (launch option `--tty`), played in a console window by keys and mouse

### Fixes
- render: a prop could be drawn twice, the second copy with its lights flat
- ui: a movement key ends a clicked walk
- ui: the region path hides off the map and on key moves

## 1.2.1

### Changes
- ui: [beta] Spanish, Brazilian Portuguese, Russian, Simplified Chinese, Japanese translations
- ui: font options Noto Sans, Tektur, Handjet, Tiny5, Rubik Glitch
- ui: translation fixes from an external review

### Fixes
- cult: Carnis Board, Vein Ticker and Stakeholder Flesh have their own outcome text
- cult: trade logs say resources, not power
- game: job titles fit the worker's sex
- ui: English typos and clearer wording (turret Rotate, hints, labels)
- ui: title fonts draw Cyrillic and CJK
- ui: translations agree in gender

## 1.2

### Changes
- art: cult pedia articles images
- art: the university library
- audio: metamorphosis ritual, university library
- console: `cult stage` sets up any cult stage in one command; `cu` is now `cult`, with readable subcommands (debug build)
- cult: level 2 cult: upgrade ritual, rivals, base building, base raiding, missions and ordeals
- cult: Call Help no longer summons the cult leader
- cult: Cull the Heretics sends members against a haeresis's people in the city
- cult: Group priority rises half as fast during cult missions, not at all in raids and base defenses
- cult: your own cult members no longer keep you from leaving the habitat
- debug: an ordeal's menu has a Complete action
- game: with ovum a parasite dying in a mission is reborn at the mission area's entrance
- game: with ovum a parasite reborn after its final habitat shock leaves its host behind
- game: sleep effect: a sleeping host cannot act until it is struck or wakes up
- game: repelling a Group ambush or base attack raises Group priority by the team's level, not a flat amount
- mods: `ai:die-region` event when the host dies on the region map
- ui: [beta] German translation
- ui: occasio hints fade out, image filter changed
- ui: a pedia article on the haereses
- ui: the end screen and main menu link the Steam reviews and discussions

### Fixes
- ai: guards at facility and base doors keep their posts after a load when a door was left open
- boot: a damaged language file starts the game in English instead of not at all
- cult: a Kill or Persuade target no longer wanders off and returns elsewhere
- cult: a load no longer lets a new cult mission take an id already in use
- cult: a mission target keeps its marker after a load
- cult: a profane ordeal running out of time no longer makes the next ordeal skip its turn
- cult: a summoned cultist taken over by the parasite grows organs on its own body
- cult: followers with a job name shared by two jobs no longer count at the wrong level
- cult: a follower ordered out of an area no longer despawns under the parasite riding it
- cult: followers leaving an area no longer keep its enemies
- cult: a member's death fails any ordeal it is locked in, profane ones too
- cult: "Leave us!" sends followers out of the habitat
- game: a despawned AI no longer stays the attack target
- game: an AI killed by another in the same turn no longer takes its own turn
- game: a former NPC host reported dead after getting away stays dead
- game: a host grown into a habitat organ no longer comes back as its NPC
- game: a missed attack no longer costs a whole turn
- game: a parasite attached to a host that gets killed falls off instead of crashing the invade
- game: a parasite with no host on a spaceship slot no longer crashes
- game: a save made on the region map keeps the host's organ growing
- game: a save that fails to load returns to the main menu instead of a broken game
- game: a second new game in one session starts its log at turn 0
- game: an NPC host walking back into its own area no longer spawns a second copy of that NPC
- game: an old save's never-visited city area is built at full size
- game: the host's status effects keep running on the region map
- game: loading or restarting during a habitat ambush no longer burns the habitat
- game: sex workers and blackops agents spawn with their own stats, not ones a load later changes
- game: stepping off a host into a wall no longer crashes the next action
- game: the corp mission target can be placed in any office, not only the left part of the area
- mods: a mod weapon missing some of its attack texts no longer crashes the attack
- render: leaving an area while it is still loading no longer jams the game with errors
- ui: alien ship part names take the right article in log lines
- ui: Ballistospores shows its paralysis time instead of a panic time
- ui: French translation fixes
- ui: news of what became of a former host is translated
- ui: one missing system font no longer stops the other fallback fonts from scaling
- ui: ordeal names stand out again in the pedia's cult articles
- ui: save slot labels show the area in the current language
- ui: the language switch no longer promises an autosave in chat or a mission area
- ui: the pedia no longer says a beaten habitat ambush still burns the habitat

## 1.1.1

### Changes
- console: `bot` lets a test bot play the game (debug build)

### Fixes
- cult: an Elevate the faithful that fails on its target's death no longer names it "null"
- game: a host whose attributes drop no longer keeps energy above its new maximum
- game: a load no longer lets a new ovum or mission NPC take an id already in use
- game: a parasite with no host walking into a locked door no longer crashes
- game: a resisting host boxed in by walls or followers no longer crashes the game
- game: a save no longer stores habitat formation messages in the player's language
- game: an organ gives its strength, energy or health bonus only once it is grown

## 1.1

### Changes
- mods: mods can ship translations (lang/<code>.json) and translate their text through l10n.Loc
- ui: [beta] French translation, and a language option in Options (Interface)
- ui: Cyrillic, Chinese, Japanese and Korean text shows in a sans face sized to match the chosen font

### Fixes
- cult: a member death fails only the ordeals that member takes part in
- cult: a Stakeholder Flesh log line named the wrong choice
- game: a dog host's bark costs its energy and a turn, and barks when repeated
- game: a host that dies on the region map (ovum, expiry) now leaves the cult and counts as a Group death
- game: ship parts left behind or dropped no longer vanish, and lost ones reappear in the lab
- ui: an action key pressed twice quickly no longer crashes when the first press loses the host
- ui: log lines read "1 turn" / "5 resources", use "a"/"an" correctly and no longer end in a double full stop

## 1.0.2

### Changes
- art: -redacted- in the sewers cult mission is now 3D 
- audio: -redacted- ai and mission sounds
- ui: changelog button on the main menu shows what changed in each version
- ui: the mouse path shows the energy the move will cost the parasite or host at its end

### Fixes
- ai: a body already reported is not reported again by every passer-by
- ai: an alerted team member calls for backup once, not again every time it loses and re-finds its target
- ai: fights between NPCs no longer close the team distance — calls about them only bring the police, and undercover team members stay out of them and do not report them or the bodies they leave
- ai: NPCs caught up in a fight leave a host standing nearby alone
- game: hosts given false memories by the pseudocampus are never reported to the Group, and the pseudocampus organ no longer counts as a body anomaly

## 1.0.1

### Changes
- boot: borderless fullscreen is picked at launch instead of chromium fullscreen, F11 dropped
- game: full affinity host death costs 5 max energy only on Normal/Hard conversation difficulty, the same in every death path

### Fixes
- game: custom difficulty presets read their settings instead of falling back to Easy
