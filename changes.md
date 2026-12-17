# Changes

## 1.2

### Changes
- art: a raided lair's wards and snares go grey, its candles out
- art: cult pedia articles have pictures
- art: false altars and haeresis lairs are 3D
- art: false altars glow in their haeresis's colour; snares ripple, wards pulse in the dark
- art: false altars spark when struck and collapse with a quake; wards flare, kick and turn to shoot ember thorns
- art: the Blooded Mask altar's pool ripples, its blood flows and its mask splits open onto stars
- art: the Cultus Ferri altar glows under a column of teal light, sparkles falling through it
- art: the Pharaonic Slumber altar pulses green, faint eyes circling it open and close
- art: the university library is 3D, with its own furniture, librarian and region mark
- audio: altars, wards and snares sound when struck and destroyed
- audio: the Blooded Mask altar's blood arc and the flesh it tears have their own sounds
- audio: the metamorphosis ritual stages have their own sounds
- audio: the Pharaonic Slumber altar's sleep ray has its own sound
- audio: the university library has its own room sounds
- console: `cult stage` sets up any cult stage in one command; `cu` is now `cult`, with readable subcommands (debug build)
- cult: -redacted- in the university library
- cult: a level 2 cult holds 15 members, up to 5 at level 2 and 2 at level 3
- cult: a member's death fails any ordeal it is locked in, profane ones too
- cult: Call Help no longer summons the cult leader
- cult: Cull the Heretics sends members against a haeresis's people in the city
- cult: each rival cult acts on its own and slowly recruits
- cult: false altar raids scale with the haeresis, its leader guards the altar, fighting cults reinforce; a raid survives the death of the cult's leader
- cult: Group priority rises half as fast during cult missions, not at all in raids and base defenses
- cult: haeresis lairs have wards and snares
- cult: non-combat rival cults raise heresies against the player's cult
- cult: the Manipulators replace The Choir Below among the haereses
- cult: the Metamorphosis ordeals are open again
- cult: the rival cults are now the haereses
- cult: the first metamorphosis sends a follower for the Necronomicon in the university library, past a librarian's elder sign
- cult: the second metamorphosis is a three-stage ritual with a vision at each stage
- cult: the second metamorphosis grows the Sanctum Carnis, a living cult base with its own organs, defenders and raids against it
- cult: the Blooded Mask altar feeds blood to a nearby defender every few turns, healing it and hardening its blows
- cult: the Pharaonic Slumber altar's eye puts a nearby foe to sleep every few turns
- cult: razing a false altar shows its own event
- cult: your own cult members no longer keep you from leaving the habitat
- debug: an object's debug tooltip shows a cult or lair structure's health
- debug: an ordeal's menu has a Complete action
- game: a parasite dying in a mission is reborn at the mission area's entrance
- game: a parasite reborn after its final habitat shock leaves its host behind
- game: a sleep effect: a sleeping host cannot act until it is struck or wakes up
- game: the host's status effects keep running on the region map
- game: repelling a Group ambush or base attack raises Group priority by the team's level, not a flat amount
- mods: `ai:die-region` event when the host dies on the region map
- region: the city has a university library
- ui: [beta] German translation
- ui: occasio hints fade out and its image shimmers smoothly instead of in steps
- ui: a pedia article on the haereses
- ui: targeting a structure frames its whole footprint
- ui: the end screen and main menu link the Steam reviews and discussions

### Fixes
- ai: guards at facility and base doors keep their posts after a load when a door was left open
- art: a falling altar no longer stands back up before it fades into its ruin
- art: no sewer puddle shows through a haeresis lair's floor sigil
- boot: a damaged language file starts the game in English instead of not at all
- cult: a Kill or Persuade target no longer wanders off and returns elsewhere
- cult: a load no longer lets a new cult mission take an id already in use
- cult: a mission target keeps its marker after a load
- cult: haeresis lair defenders carry no radios, so a fallen altar's guards no longer call the police
- cult: a rival base falls only once its defenders are dead too, and it pays out its remains
- cult: a raid on a haeresis with no members left no longer crashes the game
- cult: a profane ordeal running out of time no longer makes the next ordeal skip its turn
- cult: a summoned cultist taken over by the parasite grows organs on its own body
- cult: followers with a job name shared by two jobs no longer count at the wrong level
- cult: a follower ordered out of an area no longer despawns under the parasite riding it
- cult: followers leaving an area no longer keep its enemies
- cult: the library's bell calls campus security once
- cult: the second metamorphosis performed outside a habitat is refused instead of used up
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
- game: loading or restarting during a habitat ambush no longer burns the habitat
- game: sex workers and blackops agents spawn with their own stats, not ones a load later changes
- game: stepping off a host into a wall no longer crashes the next action
- game: the corp mission target can be placed in any office, not only the left part of the area
- mods: a mod weapon missing some of its attack texts no longer crashes the attack
- render: leaving an area while it is still loading no longer jams the game with errors
- ui: a parasite without a host is no longer offered to attack a haeresis snare
- ui: a false altar offers one attack action, not one per tile next to the player
- ui: alien ship part names take the right article in log lines
- ui: Ballistospores shows its paralysis time instead of a panic time
- ui: German and French translation fixes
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
