# Dragon bosses for Emberdeep: making them huge, readable and different

Research notes, 2026-12-06. Scope: design lessons for 5–8 original dragon bosses in a dark top-down (3/4 view) pixel-art action RPG in Godot 4, plus a proposal of eight dragons. Only techniques are borrowed from other games; every name and creature below is original.

How to read these notes:
- Lines with a link are sourced findings. Pages behind a "(search summary)" tag could not be opened in full, so the claim rests on the search engine's summary of that page.
- Lines marked **Inference** are design reasoning built on the sources and on Emberdeep's own numbers.
- The timings in the proposal are starting points for playtests, not tested values.

Inputs from the project:
- `games/emberdeep/godot/hero.gd`, `main.gd` and `combat.gd` (movement, dash, camera zooms, trauma shake).
- `games/emberdeep/design/open_world_brainstorm.md` (regions, the boss list, Hoarwing, pets, mounts and the light colour language).
- Earlier notes: `research_notes/Emberdeep open world and combat/` (`fighting_animation_effects.md`, `movement_combat_feel.md` and `monsters_bosses.md`). That material already covers telegraph minimums, decals, hit-stop, the trauma shake model, and bones versus frames, so it is referenced here, not repeated.

---

## 0. The numbers everything below is built on

| Quantity | Value | Source |
|---|---|---|
| Hero height | 58 px (about 1.8 tiles of 32 px) | brief |
| Walk | 165 px/s, about 5.2 tiles/s | `hero.gd` |
| Run (Shift) | ×1.45, so about 239 px/s or 7.5 tiles/s | `hero.gd` |
| Dash | 560 px/s for 0.2 s = 112 px (3.5 tiles) | `hero.gd` |
| Dash i-frames | the first 70% = 0.14 s, about 78 px of travel | `hero.gd` |
| Dash ready again | 0.45 s after it ends, so one dash every 0.65 s | `hero.gd` |
| Telegraph minimum | 340 ms; boss slams 1.0–1.5 s with a filling ground decal | brief, earlier notes |
| Screen | 1920×1080 viewport, stretch `canvas_items` with `expand` | `project.godot` |
| Camera zoom steps | 0.25, 0.5, 1.0, 2.0, 3.0; the default 2.0 shows 960×540 px (30×17 tiles) | `main.gd` |
| Shake | trauma model; a boss slam adds +0.6 | `movement_combat_feel.md` |

**Inference: the derived rules that fall out of these numbers.** They are used in every attack table below.

1. **Escape distance in a tell.** Allow about 0.25 s of reaction time.
   - With a 1.0 s tell, the hero can walk about 124 px (3.9 tiles), or walk and dash about 200 px (6.3 tiles).
   - With a 1.5 s tell: walk about 206 px (6.4 tiles), walk and dash about 290 px (9 tiles), run and dash about 370 px (11.6 tiles).
   - **Rule:** a circle centred on the hero is at most 4 tiles in radius at a 1.0 s tell, and at most 6 tiles at 1.5 s. Anything bigger must leave a safe pocket: a donut hole, cover, shade, or the space under the dragon.
2. **Dash-through thickness.** During its 0.14 s of i-frames the hero moves 78 px. Subtract the hurtbox (about 20 px) and some timing slack (about 15 px), and a dash reliably passes through a wall, beam or wave about **1.5 tiles (48 px) thick**. If the hazard moves toward the hero, the closing speed adds up: at 200 px/s the limit grows to about 2 tiles.
   - **Rule:** anything the player is meant to dash through is at most 1.5 tiles thick, or 2 tiles if it moves toward them. Thicker hazards must be walked around.
3. **Sweep speed.** To outrun a sweeping breath at distance r, its angular speed must stay under v/r.
   - Walking at 6 tiles (192 px): at most about 49°/s. At 10 tiles: at most about 30°/s. Running at 6 tiles: about 71°/s.
   - **Rule:** a sweep is either slow (40–45°/s, which can be outrun on foot near the dragon) or thin (dash-through, rule 2). A sweep that is both fast and thick needs a blind spot behind or under the dragon.
4. **Off-screen reach.** At a boss zoom of 1.25 the hero sees about 24 tiles left and right of the screen centre and about 13.5 tiles up and down.
   - **Rule:** any attack that can come from beyond that range announces itself at least 1.0 s ahead, with a ground shadow, an edge-of-screen arrow and a sound.

---

## 1. Rules: the short list

1. **One signature verb per dragon.** Each dragon asks for one thing no other boss asks for, taught in phase 1, escalated in phase 2 and paid off in the desperation move. Death's Gambit's rule: "Each boss must have something that makes it stand out from all other bosses in the game." Elden Ring's dragons are criticised as near-copies of the first one.
2. **The ground tells the truth.** In 3/4 view, hitboxes live on the ground plane. Every attack longer than the dragon's own body draws a decal of its true shape, and the decal fills as the countdown.
3. **Flying is short, readable and answerable.**
   - Flights last 4–8 s, and the dragon spends at most 25–35% of the fight in the air.
   - While it flies, it attacks through shadows the player can read.
   - The player always has a tool to bring it down: a lantern flare, a Firebolt to the wings, or something in the arena. Players hate dragons that hover out of reach. Kalameet without his grounding ally is called "nearly impossible".
4. **Weak points come to the player.** The head comes down after breath, topples put it on the floor, and part breaks open new targets. Every part the player can reach takes real damage (at least 50%), so nobody spends the fight "stabbing toes" for nothing.
5. **Windows are proportional to the wait.** A big, slow move earns a big punish window, and a desperation move ends in a 4–6 s topple.
6. **Roars and fear never take control away for long.** A phase roar is invulnerable and pushes the hero back without damage. A combat roar makes the hero flinch for at most 0.6 s, and a dash cancels it. In Emberdeep, fear shrinks your light, not your controls.
7. **The camera serves the dragon and the hero.**
   - Zoom out to 1.25–1.5 for fights, never below 1.0.
   - Dungeon arenas fit on one screen.
   - The hero is always drawn on top as a silhouette when the dragon covers them.
8. **Scale comes from the world reacting.** Shadows, dust, shaking props, wind lines, heavy sound, and a camera that breathes with landings sell size more cheaply than a bigger sprite. A partial body that enters from the arena edge reads as huge for little animation cost.
9. **Fights end before they drag.** Field dragons last 3–5 minutes, keep and dungeon dragons 4–7, and the secret dragon 8–12. Health comes from a target time, not a guess. Extra health "only lengthens the fight" unless new patterns arrive.
10. **Telegraphs have a fixed danger language.** Decals use one danger style everywhere: a pale red-white rim with an inward fill. The element shows in the particles on top. Emberdeep's warm light means safety and its cold blue means secrets, so a warm-orange decal could read as safe.
11. **Each dragon's body tells its story, and its reward is unique.** A frost-bitten wing, a grafted head, a ribcage full of swallowed lamps. Each drops a heart, scales and break items. Two of the eight can be spared.
12. **Few dragons, spread out.** One dragon per region at most. Never two dragon fights in a row. Teach the shared dragon grammar early on lesser wild drakes.

---

## 2. What makes dragon fights memorable

### FromSoftware (Dark Souls, Dark Souls 3, Elden Ring)
- **An ally or a tool that changes the fight: Kalameet.**
  - The dragon "can't be fought in melee until Gough shoots him down". Without that help it attacks from the sky with breath "that often kills outright", and the fight is "nearly impossible".
  - The world builds it up first: you see the dragon fly past a waterfall, and a message reads "If only Hawkeye Gough were here...".
  - His red crest is a weak point: an arrow staggers him and deals triple damage. Cutting his tail drops a unique greatsword and briefly knocks him down.
  - Source: [Fextralife: Kalameet](https://darksouls.wiki.fextralife.com/Black+Dragon+Kalameet).
- **A weak point anyone can read: Midir.**
  - The head absorbs about 4% of physical damage against about 52% for the body.
  - Every attack family has a readable tell. His fire breath "channels flames before a torrent", which is the window to hit his head. His focused dark beam leaves him "exhausted for a few seconds, giving free head hits".
  - The first meeting is a set piece: he torches a bridge before the real fight.
  - The fight is praised for its look, lore and music. Its flaws are a huge health pool, a hitbox and camera that "work against the player", and a second phase where "nothing really happens".
  - Sources: [Fextralife: Midir](https://darksouls3.wiki.fextralife.com/Darkeater+Midir), [TwinFinite ranking](https://twinfinite.net/ps4/dark-souls-iii-the-ringed-city-boss-ranking/2/).
- **A body that tells the story, and a hype ally: Bayle.**
  - Weak points are the head, the leg stump and the bone at the wing stump (+50%). His old wounds are visible on his body.
  - Each attack family has a clear tell. Before "Maul" his mouth glows orange. He turns around before a tail swipe. He hovers before "Fatal Stomp".
  - The phase change is a channelled explosion that sprouts spectral wings, so the body visibly changes.
  - An NPC ally (Igon) can join with unique dialogue.
  - The problems: the camera locks to his head, the wings block access to the legs, and "Bayle often closes in and positions his body over the player, which makes the camera erratic".
  - Source: [Fextralife: Bayle](https://eldenring.wiki.fextralife.com/Bayle+the+Dread).
- **Lore through missing parts: Placidusax.**
  - He has two heads and stumps where three more should be.
  - He changes phase at 50% by rising into the storm and diving back.
  - The guides' complaints: melee windows are "rare and unreliable", and when he teleports you have to guess where he will reappear. Phase 2 "visual clutter" makes it "challenging to see what's going on".
  - Source: [Fextralife: Placidusax](https://eldenring.wiki.fextralife.com/Dragonlord+Placidusax).
- **Field dragons in the open world.**
  - In the network test, players lured a field dragon onto a ledge, and it fell to its death. Terrain is part of open-world dragon fights, intended or not — [PC Gamer](https://pcgamer.com/elden-ring-players-are-already-tricking-bosses-into-falling-off-cliffs).
  - Hearts dropped by dragons trade for dragon powers at altars, and some powers unlock only after a given dragon dies. This is a reward loop that makes every dragon kill matter — [Elden Ring wiki: Dragon Heart](https://eldenring.wiki.gg/wiki/Dragon_Hearts) (search summary).

### Monster Hunter (flying wyverns)
- **Flying is answerable.** The fire wyvern "prefers to stay airborne". A flash pod in front of its face can force it down, though it sometimes "will power through the blindness". Hurting its wings creates "a moment of vulnerability whenever they try to take flight", and breaking them "limits its aerial mobility" — [Fextralife: Rathalos (World)](https://monsterhunterworld.wiki.fextralife.com/Rathalos).
- **Part breaks:** the head, wings and back break, and the tail can be cut off. Each gives its own reward — same source.
- **State shown through behaviour:**
  - In the first game there was "no way of seeing how much health a monster had". Players read behaviour instead, such as a wounded monster limping back to its lair — [GamesRadar: the making of Monster Hunter](https://www.gamesradar.com/we-were-beginners-when-it-came-to-online-games-the-making-of-monster-hunter) (search summary).
  - Injured monsters show "increasingly realistic reactions", and wounded monsters run from battle — [Game Developer: Monster Hunter World, empathy and violence](https://gamedeveloper.com/design/designing-i-monster-hunter-world-i-around-the-conflict-of-empathy-and-violence).
- **Enrage:** an enraged state has its own duration, a damage boost and a speed boost — [Monster Hunter Wiki: enrage data template](https://monsterhunterwiki.org/wiki/Template:EnrageDataTable) (search summary; 403 on fetch). When a monster goes berserk it "deals more damage and does different kinds of attacks", and the map icon turns red — [MP1st](https://mp1st.com/news/monster-hunter-world-enraged-monsters-guide) (search summary).
- **Limping:** the wiki lists separate "Capture HP" and "Limp HP" thresholds, for example 20% and 15% for one monster — [Monster Hunter Wiki: Gore Magala (Wilds)](https://monsterhunterwiki.org/wiki/Gore_Magala_(MHWilds)) (search summary).
- **Roars are disliked when they take control away.** Players say a roar "can take away control for several seconds". Later games let an evade dive or super armour go through a roar, and players hoped for less "roar spam" — [Steam: MHW earplugs](https://steamcommunity.com/app/582010/discussions/0/1649917420738858914), [Steam: Wilds roar spam](https://steamcommunity.com/app/2246340/discussions/0/4343239039736375240), [Game8: Wilds earplugs](https://game8.co/games/Monster-Hunter-Wilds/archives/498715).

### Skyrim
- **What players hate:** a dragon fight where "landing" means "touching down on a roof for three seconds", and fights that are mostly flying. Mods exist to make dragons spend "more time actually attacking rather than flying around" — [Steam discussion](https://steamcommunity.com/app/489830/discussions/0/1629663273600730376), [Nexus: Custom Dragon Behavior](https://www.nexusmods.com/skyrimspecialedition/articles/2538) (search summaries).
- **How landing works:** modders say landing spots are hand-placed "dragon landing markers" chosen to limit clipping. A dragon over an area with no valid landing spot "will fly off into the distance and disappear" — [Nexus forums: dragon landing questions](https://forums.nexusmods.com/topic/3159394-dragon-landing-questions), [UESP talk: Dragonrend](https://www.uesp.net/wiki/Skyrim_talk:Dragonrend) (search summaries).
- **Rewards:** killing a dragon gives its soul, which unlocks a word of power. The remains give bones and scales for armour and weapons — [UESP: Dragon](https://en.uesp.net/wiki/Skyrim:Dragon) (search summary).

### Dragon's Dogma
- The heart is "your main point of attack" — [Windows Central: Dragon's Dogma 2 bestiary](https://www.windowscentral.com/gaming/dragons-dogma-2-monster-guide-and-bestiary-elemental-weaknesses-locations-tips-and-tricks-to-defeat-them) (search summary).
- **The arena as a weapon:** shooting a flying dragon with a ballista can "befell the Dragon early and open up its glowing heart" — [GamerGuides: Drake](https://gamerguides.com/dragons-dogma-2/guide/enemies/large-enemies/Drake-enemy-guide) (search summary).
- Climbing is the core mechanic for reaching weak points, and dragons shake climbers off — [Dragon's Dogma Wiki: Climbing](https://dragonsdogma.fandom.com/wiki/Climbing) (search summary).
- **For Emberdeep:** there is no climbing in top-down, so its stand-in is the topple. The dragon falls and its heart or head lies on the ground within reach.

### Zelda (dragon-like and elemental bosses)
- **Volvagia:** the dragon alternates between holes in the floor, where you hit it with the hammer, and flight, where you need the bow — [GameWith: Volvagia guide](https://gamewith.net/zelda-ocarina-of-time/76550) (search summary).
  - Critics praise the design and call the fight easy. One suggests the flying phase should have used the hole idea too, with the dragon peeking through ceiling holes — [Zelda Wiki](https://zeldawiki.wiki/wiki/Volvagia), [ZeldaDungeon](https://www.zeldadungeon.net/wiki/Volvagia) (search summaries).
  - **Lesson:** a burrower is a whack-a-mole of holes. Keep every phase on the signature mechanic.
- **Helmaroc King:** water rises at the start, you climb to the top of a tower, and in the second phase its wind pushes you toward wall spikes. Critics call it great presentation but not a challenge, the "epic set piece" pattern — [ZeldaDungeon wiki](https://www.zeldadungeon.net/wiki/Helmaroc_King), [ZeldaDungeon: the Zelda pattern](https://www.zeldadungeon.net/?p=178302) (search summaries).
- **Gleeok (Phantom Hourglass, top-down on DS):**
  - It has a fire head and an ice head. Its attacks are knocked back into the opposite head, and a matching element does no damage.
  - It reuses the multi-headed plan of an older top-down boss with fire and ice heads.
  - Source: [Zelda Wiki: Gleeok](https://zeldawiki.wiki/wiki/Gleeok) (search summary).
- **Twinrova:** the player absorbs three spells of the same element to charge a counterattack. The boss raises a fire or ice staff as the tell and sometimes switches staves at the last moment — [GameWith: Twinrova](https://gamewith.net/zelda-ocarina-of-time/76546) (search summary).
- **Gleerok (Minish Cap, top-down):** it opens with fireballs from the lava. Later, "the pools of lava will swell to the edges of the room", an arena change at a phase boundary — [ZeldaDungeon: Gleerok](https://www.zeldadungeon.net/wiki/Gleerok) (search summary).

### Top-down and isometric indies
- **Enter the Gungeon (High Dragun):**
  - Players react "with shock" at its size compared with every other boss.
  - Phase 1 has fire streams that sweep or aim. In phase 2 it takes no direct damage; you hit a heart exposed between volleys.
  - A hidden gold version restores full health for a third phase.
  - Sources: [Gungeon wiki](https://enterthegungeon.wiki.gg/wiki/Dragun), [TV Tropes YMMV](https://tvtropes.org/pmwiki/pmwiki.php/YMMV/EnterTheGungeon) (search summaries; the wiki fetch was rate-limited).
- **Hades (Lernaean Bone Hydra):**
  - At about 66% and 33% health it summons extra heads, and the body cannot be hurt until they are gone.
  - Variant heads spit pods that hatch an elite enemy after 5 seconds unless destroyed.
  - The arena is lava.
  - Source: [Prima Games](https://primagames.com/gaming/hades-boss-guide-lernaean-bone-hydra) (search summary).
- **Titan Souls:**
  - Instead of health, bosses have "a specific weak spot, moments of vulnerability, aggressive attacks, and defensive capabilities".
  - Fights are "predictable once the player understands them", with little randomness.
  - The fight should be "relatively easy to survive if the player focuses on survival" and "challenging to pull off the kill".
  - Source: [Game Developer: Titan Souls deep dive](https://gamedeveloper.com/design/game-design-deep-dive-one-hit-kills-in-i-titan-souls-i-).
- **Death's Door** (same studio):
  - Bosses are "a chance for us to turn everything up to 11" — [Stevivor interview](https://stevivor.com/features/interviews/acid-nerve-talks-deaths-door-interview/).
  - An early boss's attack can be interrupted, which "completely disrupt[s] the flow of battle". Interruptible attacks reward reading them — [Byteside](https://byteside.com/2021/08/deaths-door-developer-acid-nerve-on-how-it-made-its-sword-wielding-crow-game) (search summary).
- **Furi:**
  - Each boss's health is shown as squares (lives), split by phase.
  - Clearing a phase refills the player's health and gives back a life. Losing a life resets only the current phase.
  - The phase squares show progress and make retries fair.
  - Sources: [speedrun.com guide](https://www.speedrun.com/furi/guide/39mfd) and reviews (search summary; sources differ in the details).
- **Eldest Souls:** built on Titan Souls and Furi. A "2D isometric sprite-based design" with about 10 bosses, each with its own move set — [NME review](https://www.nme.com/reviews/eldest-souls-review-3005819) and an interview mirror (search summary; low reliability).
- **CrossCode:** elemental shields can only be broken by the opposite element, and a boss switches between heat and cold modes — [CrossCode Wiki: Tactical Strategies](https://crosscode.fandom.com/wiki/Tactical_Strategies) (search summary).
- **Death's Gambit**, from its designers — [Game Developer](https://www.gamedeveloper.com/design/die-die-die-boss-battle-design-in-i-death-s-gambit-i-):
  - A dark boss's large attack radius forced them to add a light source so the player could see it.
  - "Minimize the possibility for the player to get killed in one hit or in one combo."
  - They cut a "conceptually cool, mechanically boring" design, and simplified a boss with too many swaps.
  - For a harder mode, they added one or two twists rather than more health.
- **Other designers' boss rules** — [Game Developer: Creating cool boss fights](https://gamedeveloper.com/design/creating-cool-boss-fights):
  - A rage bar the player fills by chaining hits makes enrage something the player causes.
  - A boss with a health "battery" on its back is a part break.
  - Locking the boss's health bar with a visible effect when it cannot be damaged fixed players' confusion.
  - "Reducing the effectiveness of strikes is easier than increasing", so start strong and tune down.

### General boss structure
- **Mike Stout's eight beats:** Build-Up, Intro/Reveal, Business as Usual, Escalation, Midpoint, "It's ON!", Kill Sequence, Victory.
  - Teach one new mechanic per phase, while the player is safe.
  - Give the boss defences so the player "can't keep him from attacking".
  - Make the kill feel like a real victory.
  - Source: [Game Developer: Boss Battle Design and Structure](https://www.gamedeveloper.com/design/boss-battle-design-and-structure).
- **Readability** — [Game Developer: readability in ARPGs](https://www.gamedeveloper.com/game-platforms/designing-for-difficulty-readability-in-arpgs):
  - "The length of time players need to wait should be proportional to the [window of opportunity] they get."
  - Colour must map to the same outcome every time: "if they glow red, the expected outcome should always be the same."

### Takeaways for Emberdeep (Inference)
- The best dragon fights add one idea to the shared grammar, often from outside the dragon: an ally's cannon, a ballista, a flash, a reflection, holes in the floor.
- The worst fights are size without ideas: long health bars, legs as the only target, flying out of reach, and a camera fighting the player.
- Top-down games have one big advantage: the ground is always visible. Shadows, decals, wakes and shade can carry most of the information that 3D fights hide behind the camera.

---

## 3. What players hate, and the fix

| Complaint | Example (source) | Emberdeep fix |
|---|---|---|
| Too many look-alike dragons | Elden Ring: "almost 90%" of dragons are copies of the first, and the "same boss is repeated three times" in the DLC ([Exputer](https://exputer.com/features/dragon-fights-elden-ring-always-sucked/)). "Well over 10 different versions" became "a chore" ([GameGrin](https://gamegrin.com/articles/im-tired-of-fighting-dragons-in-elden-ring)) | 8 dragons with 8 different verbs (section 11). Share rigs, never move sets |
| Stabbing toes, and the dragon flies off | "Players mostly stab at the dragon's feet, the dragon flies off, and the player must chase it" ([Exputer](https://exputer.com/features/dragon-fights-elden-ring-always-sucked/)) | Rule 4: the head and weak points come down to the player. Every reachable part takes at least 50% damage. Flights are short |
| Out of reach in the air | Players say a dragon "flies too far for wands to reach" ([Enshrouded feedback board](https://enshrouded.featureupvote.com/suggestions/598483/comment/690571)), and "most times I would miss all my attacks... because the boss was flying" ([Steam: Black Myth Wukong](https://steamcommunity.com/app/2358720/discussions/0/4426562616043485426)) (search summaries) | At most 25–35% of the fight in the air. Always a grounding tool (flare, Firebolt to the wings, arena objects) |
| A 3-second touchdown | Skyrim (Steam, above) | A dragon that lands stays down for at least 12–20 s, or until it is staggered |
| Camera trapped under the boss; lock-on stuck on the head | Bayle: "the camera always focuses on the head, even if I target a leg" ([Steam discussions](https://steamcommunity.com/app/1245620/discussions/0/4343240316590718994), [Fextralife](https://eldenring.wiki.fextralife.com/Bayle+the+Dread)) | Top-down has no lock-on camera. Instead: a hero silhouette through the dragon, fading of the parts that cover the hero, and a fixed or framing camera (section 4) |
| Can't see the attack while hitting a leg | "You can't dodge an attack if you're locked onto an enemy's leg" ([Exputer](https://exputer.com/features/dragon-fights-elden-ring-always-sucked/)) | Ground decals for every attack longer than the body. The dragon's whole silhouette stays on screen at the fight zoom |
| A zoom that makes the hero tiny, or never zooms | "My character looks like an ant on the screen" ([No Rest for the Wicked forum](https://forum.norestforthewicked.com/t/camera-volitility-on-double-boss-fights/16988)). Diablo 4 world bosses "does not zoom out" ([Blizzard forum](https://us.forums.blizzard.com/en/d4/t/world-boss-fights-does-not-zoom-out/214915)) (search summaries) | Fight zoom 1.25–1.5, floor 1.0, hero at least 6% of screen height, slow zoom changes only at phase changes |
| Unclear hitboxes | Hades II: players say it is "never obvious... the radius of their attack" ([Steam](https://steamcommunity.com/app/1145350/discussions/0/591769824782233841), [nex-3](https://nex-3.com/blog/hades-ii-has-a-legibility-problem/)) | Rule 2: decals match the true hitbox. Wings on the ground never hit |
| Cheap breath | Breath from the air "often kills outright" without the ally (Kalameet). Phase 2 lasers make it "challenging to see what's going on" (Placidusax) | Breath has an inhale tell of at least 0.8 s, sweeps obey rule 3, and lingering fire covers at most 30–40% of the floor and fades in at most 4 s |
| Health sponge | Midir is "more a battle of attrition than a test of skill" ([TwinFinite](https://twinfinite.net/ps4/dark-souls-iii-the-ringed-city-boss-ranking/2/)). An "inflated health pool" ([Exputer](https://exputer.com/features/dragon-fights-elden-ring-always-sucked/)) | Health from a time budget (section 6.8). Breaks and topples shorten the fight for players who read it |
| Roar spam | Roars "take away control for several seconds" (MH forums above) | Rule 6: a flinch of at most 0.6 s, cancelled by a dash, and never chained into a hit |
| Guessing where a teleporter reappears | Placidusax | A dragon that leaves the screen always comes back through a shadow or wake that the player can see |
| One-hit and one-combo deaths | Death's Gambit's rule | No single hit above 45% of max health except the desperation move, and that move always has a safe pocket |
| Adds that pick at you during a dragon | Ghostflame repeats with soldiers ([Exputer](https://exputer.com/features/dragon-fights-elden-ring-always-sucked/)) | At most 2–4 adds, only from pods or summons the player can stop, never during the desperation move |

---

## 4. Making a dragon look huge in top-down 2D

### 4.1 Height and the shadow
- **Model altitude separately (Inference).** Each dragon part has a ground position (x, y) and a height z.
  - Draw the sprite at (x, y − z) and the shadow at (x, y).
  - Shadow scale = lerp(1.0, 0.45, z / z_max). Shadow alpha runs from about 0.55 on the ground to about 0.2 at z_max.
  - When the sprite leaves the top of the screen, only the shadow remains.
- **Precedent:** a falling or flying enemy "with a shadow to indicate where they are landing" is a common top-down request ([Godot forum](https://forum.godotengine.org/t/falling-enemy/17499)). One developer modelled a shadow-led boss entrance on a classic space-shooter boss (itch.io post, search summary).
  - One caution: a shrinking shadow can stop telling the player that something is overhead (a Unity 2D developer comment, search summary).
  - So the shadow keeps a minimum size and a dark core.
- **Keep the shadow on its own layer**, under every telegraph decal. A 2026 top-down lighting guide warns that soft, moving cast shadows inside telegraph zones blur the warning decals, and advises low shadow softness there ([gamineai blog](https://gamineai.com/blog/cast-shadow-noise-vs-telegraph-clarity-top-down-boss-rooms-lighting-sanity-pass-2026), search summary).
  - Make the dragon's shadow a crisp ellipse or silhouette, multiply-blended at 40–55% darkness.
  - Ignore the dynamic 2D lights for it. Emberdeep's darkness pass must not erase the dragon's shadow.
- **A shadow tells four things (Inference):**
  - Where the dragon is, even when the sprite is off-screen.
  - How high it is (size and softness).
  - Where it will land (a shadow that grows and darkens).
  - That it is passing overhead in the open world (a big shape crosses the screen in about 1.5 s, with a wind sound).

### 4.2 Takeoff and landing tells (Inference)
- **Takeoff, about 1.0 s:**
  - A crouch (0.3–0.4 s) with wings rising and a dust ring.
  - Two heavy flaps, each a small non-damaging wind push of 1–2 tiles and a trauma of +0.15.
  - z rises over about 0.6 s while the shadow shrinks and lightens.
  - The dragon cannot be hurt in melee once z passes about 40 px. Firebolt still hits it while it is low.
- **Landing, 1.0–1.3 s:**
  - Dust swirls and the grass bends at the landing spot, and a decal the size of the footprint fills as the shadow grows back to full.
  - The impact hurts only inside the footprint. It also pushes everyone 2 tiles without damage, trauma +0.5.
  - After the landing, a 0.8–1.0 s recovery: the dragon steadies itself and folds its wings. That is a punish window.
- **The "stays down" rule:** after landing the dragon stays on the ground for at least 12–20 s, or until it is toppled, before it may fly again. This is the fix for the Skyrim touchdown problem.

### 4.3 Off-screen dives (Inference)
1. The dragon climbs off the top edge. An **edge arrow** with the dragon's icon appears and points to it.
2. The **shadow appears** under the hero. It tracks the hero for 60–70% of the tell, then **locks** and darkens for the last 0.4–0.5 s. The lock is the real tell, the moment to move.
3. Total time from shadow to impact is 1.2–1.5 s, which counts as a slam.
4. The impact radius equals the full shadow radius, 2.5–3.5 tiles, which a dash clears (rule 1).
5. Audio: a rising wind howl that peaks at impact. It must be readable without looking.
6. **Never chain more than 3 dives,** and end the chain with a crash-landing topple.

### 4.4 Multi-part bodies with separate hitboxes (Inference, Godot)
- **Parts.** Split the dragon into the head, 3–5 neck links, the body, both wings, both front legs, and 4–10 tail links.
  - Each part gets an `Area2D` hurtbox with its own damage multiplier and break health, and an `Area2D` hitbox that is switched on by AnimationPlayer method keys (`hitbox_on`, `hitbox_off`, the pattern already planned in the earlier notes).
  - Attach both to bones or parts with `RemoteTransform2D`.
- **Chains.** The neck and tail can be procedural follow-the-leader chains (each link keeps a fixed distance from the one before and turns toward it at a capped rate). They then need no hand keyframes for walking or turning, only overrides for tail-swipe poses. Serpents and burrowers (Slagfin) are almost entirely chains.
- **Ground-plane hurtboxes.** Hurtboxes for melee sit on the ground footprint of each part (an ellipse under the body or under the head when lowered), not on the raised sprite. This matches the rule that the ground tells the truth.
- **Weak-point feedback.** A weak point flashes and plays a deeper hit sound. An armoured part throws sparks and "clinks" while still taking at least 50% damage.

### 4.5 Draw order: never lose the hero
- **Y-sorting a 10-tile dragon as one sprite is wrong:** the hero by its head would be drawn behind its tail.
  - Put each part in a y-sorted parent with its own sort origin (its ground point).
  - Draw wings and anything flying on a high z-index layer above the world.
  - Draw the shadow on a layer below every character but above the floor.
- **Hero silhouette (Inference).** When any dragon part covers the hero, draw the hero's outline (a 1 px rim plus a 40% fill in the hero's palette colour) above the dragon. Also fade the covering wing or part to 60–70% alpha inside a soft circle around the hero. This is the top-down answer to the "camera trapped under the boss" complaint.
- **Telegraphs stay visible.** Decals under the dragon's body must show through, either drawn above the body at low alpha or as a rim outline only. A slam decal hidden under a wing is the top-down version of an unclear hitbox.

### 4.6 The partial-body trick
- **Show only the head, neck, forelimbs and wings in the arena,** and let the rest of the body sit at the arena edge or below it, in lava, sea, a pit or a cliff.
  - Gungeon's huge dragon is the clearest precedent: its scale shocked players (section 2).
  - The Hades Hydra's heads reach in from a lava body.
- **Why it works (Inference):** the body is a big, mostly static layer that moves slowly (breathing, a shifting coil), so the size costs almost nothing to animate. Every gameplay part is near the edge, so the arena centre stays free.
- **Proposal:** the Daydrake (coiled around the orb) and Slagfin (mostly underground) use it.

### 4.7 Camera (Inference, with sourced player complaints)
- **Visible area at each zoom:**
  - The default exploration zoom of 2.0 shows 30×17 tiles. A 5× dragon (290 px) would fill 54% of the screen height, too much.
  - Fight zooms: 1.5 shows 40×22.5 tiles, 1.25 shows 48×27 tiles, and 1.0 shows 60×34 tiles.
  - These are intermediate values not in the current `ZOOMS` list. Tween to them over 0.6–1.0 s.
- **Dungeon and keep dragons: a fixed arena camera.**
  - Pick the zoom that fits the whole arena plus a 2-tile margin: about 1.25 for arenas up to 44×24 tiles, 1.5 up to 36×20.
  - The camera stays centred on the arena, with a 10–15% pull toward the hero on wide screens.
  - Players asked for exactly this: "a fixed zoom factor that shows the whole arena at all times" (search summary of player feedback, section 3).
- **Field dragons: a framing camera.**
  - Centre = hero + 0.3–0.35 × (dragon − hero), clamped so the hero stays in the inner 70% of the screen.
  - Zoom = clamp(fit(distance + 6 tiles), 1.0, 1.5), changed slowly: at most 0.25 zoom per second, and held still during telegraphs.
  - Players dislike "constant camera zoom in and zoom out", so changes are slow, rare and tied to phases or flights.
- **Never below 1.0 in combat.** At 1.0 the hero is 58 of 1080 px, or 5.4% of the screen height, roughly the lower limit before "an ant on the screen" complaints. At 1.25 the hero is 6.7%.
- **The intro and phase changes may push in or out briefly** (a punch-in on the roar), but always return to the fight zoom before the next attack.

### 4.8 Shake, hit-stop and sound for a dragon (Inference on the existing trauma model)

| Event | Trauma | Hit-stop | Notes |
|---|---|---|---|
| Hero lands a hit on the dragon | +0.05–0.1 | 2–4 frames on the hero only | Big monsters should not freeze for long on every hit |
| Weak-point hit | +0.15 | 4–6 frames | Deeper sound, a flash on that part |
| Part break | +0.4 | 10–12 frames, both | A white flash on the part, debris, a drop pops out |
| Dragon slam or landing | +0.6 (existing) / +0.5 | none | Dust ring and bending grass sell the weight |
| Roar | +0.3, low frequency | none | A distortion ring shader; no damage |
| Topple | +0.5 | 6 frames | The head hits the floor near the hero |
| Wing beats nearby | +0.03 per beat | none | Shake synced to the flaps while the hero is within 8 tiles |
| Desperation move | +0.7 at release | none | Music cuts out for the tell, then returns |

**Sound.** Each attack family has its own pre-cue sound that starts with the tell: an inhale hiss for breath, a wing whump for takeoff, a rising rumble for a burrower, a bone rattle for a tail. Off-screen attacks rely on these. Keep a low-frequency layer under every dragon move (footfalls, the breathing idle) so it feels heavy even when it is quiet.

### 4.9 Scale cues that cost little (Inference)
- Props react: grass bends in the wing wind, torches gutter, loose stones hop on each footfall within 6 tiles, and dust falls from keep walls.
- Footprints and scorch marks stay as decals for the whole fight. The arena "remembers" the dragon.
- A slow idle: the breathing cycle is 1.5–2.5 s, and the head moves slower than the hero. Slowness reads as size.
- In the open world, wildlife flees before the dragon arrives (the design already plans fleeing herds), and a shadow crosses the screen.
- Wingspan is the cheapest size: folded wings make the body compact, and a spread that triples the silhouette for one tell is a "breath in" moment.

### 4.10 Arena sizes (Inference)

| Type | Size in tiles | Camera | Why |
|---|---|---|---|
| Keep courtyard or dungeon hall | 28–36 × 20–24 | Fixed, zoom 1.25–1.5 | The whole arena on one screen, with room for 6–9 tile escapes |
| Round dungeon chamber | 26–30 across | Fixed, zoom 1.4 | Circular dodging around a central dragon |
| Field fight ring | 40–56 across, with a leash at about 30 tiles from the perch | Framing, zoom 1.0–1.5 | Room for dives and wake chases. Soft edges marked by terrain |
| Secret or final | 40–48 across | Fixed or framing, zoom 1.0–1.25 | The biggest dragon and the largest pockets of shade |

- **Edges.** No instant-death ledges in dragon fights. Pushes are a core dragon verb, and a push that kills feels cheap.
  - Use low walls, tide flats or thorn hedges.
  - Where a fall is unavoidable (sky islands), respawn the hero at the edge, costing 10–15% of max health.
- **Cover objects (2–6 per arena)** give the player choices against breath and spit. Some cover breaks (planks), some is permanent (stone), and some the player can create (the glass pillars in Slagfin's fight).

---

## 5. Attack vocabulary

### 5.1 Timing tiers (Inference, clamped to Emberdeep's minimums)

| Tier | Examples | Tell | Active | Recovery or punish | Decal |
|---|---|---|---|---|---|
| Quick | Bite, claw, short snap | 0.40–0.55 s (never under 0.34 s) | 0.08–0.12 s | 0.5–0.8 s | Optional short line or arc |
| Medium | Tail swipe, wing gust, lunge, spit | 0.6–0.9 s | 0.15–0.3 s | 0.8–1.2 s | Arc, cone or line |
| Heavy | Stomp or slam, dive, landing, breath | 1.0–1.5 s, the decal fills | Impact 0.1–0.2 s, or breath 1.0–2.0 s | 1.2–2.0 s | Full shape, filling |
| Signature or desperation | Arena-wide moves | 2.0–3.0 s, with safe pockets shown from the first frame | Varies | A 4–6 s topple afterwards | Every danger zone plus a highlighted safe pocket |

- **Chains:** at most 3 attacks, then a recovery of at least 1.0 s.
- **Delays:** at most one delayed version per attack family. It must look different, for example a held pose with a doubled glow, and still respect the minimum tell.
- **Enrage** speeds up animation, but tells are clamped to at least 0.34 s, and slams to at least 1.0 s.

### 5.2 Shared dragon grammar: every dragon speaks it, each adds one word (Inference unless cited)

| Family | Tell, in pose, effect and sound | Shape and timing | Counter | Notes |
|---|---|---|---|---|
| **Bite** | The head draws back, the jaw opens, a snort | 2–3 tile lunge, quick tier | Sidestep or dash | The head stays low for 0.6 s afterwards, the cheapest punish |
| **Claw swipe** | The shoulder rises, the claw is raised | 3-tile arc, quick to medium | Step back | Alternate left and right with a visible pause |
| **Tail swipe** | The dragon glances back and coils the tail; a glint and a rattle | 150–180° arc behind, radius 5–6, medium | Stay at the flank or in close | Punishes standing behind it, as with Midir and Bayle |
| **Wing gust** | Both wings rise; snow, ash or leaves lift off the floor | 60° cone, 6–8 tiles, pushes 3–5 tiles, light or no damage, medium | Dash (i-frames ignore the push) or stand behind cover | Pushes the hero into hazards, never off a deadly edge |
| **Breath, cone** | The head lowers, the throat glows in 3 pulses, particles are pulled into the mouth, a rising hiss | 30–60° cone, 8–12 tiles, inhale 0.8–1.2 s, breath 1.0–1.5 s | Get beside or behind it | The head is low and still: the best head-punish window |
| **Breath, line** | As above, narrower glow | 2–3 tiles wide, 12–14 long | Sidestep 2 tiles | Can leave a lane of fire, ice or sap |
| **Breath, sweep** | Same tell, plus the head turns to one side first, showing where the sweep starts | At most 45°/s if thick; faster only if 1.5 tiles thick or less | Outrun it in close, or dash through | Rule 3. Never more than 120° in total |
| **Fireball barrage** | Cheeks or throat flare once per shot | 3–5 shots, each with a landing circle of radius 1–1.5 tiles that shows 0.8–1.0 s before | Weave between the circles | The pools left behind are its lasting threat |
| **Stomp or slam** | Rears up, holds the top pose, decal fills | Radius 3–5 tiles, heavy | Leave the circle | The classic 1.0–1.5 s slam |
| **Takeoff** | Crouch, 2 heavy flaps | About 1.0 s | Hit it with Firebolt while it is low | Section 4.2 |
| **Dive bomb** | Edge arrow, a shadow that tracks then locks | 1.2–1.5 s, radius 2.5–3.5 | Move when the shadow locks | Section 4.3 |
| **Landing** | Dust swirl, the footprint decal fills | 1.0–1.3 s | Stay out of the footprint | It stays down afterwards (12–20 s) |
| **Roar** | Head back, chest swells, 0.5 s silence, then the roar | Phase roar: invulnerable, non-damaging push, clears lingering hazards. Combat roar: a 4-tile ring causing at most a 0.6 s flinch | Dash through the ring | Never followed by a hit within 0.8 s of the flinch ending |
| **Grab** | A unique tell: the mouth glows white or the talons open, a screech, and a line decal along the path | Quick to medium, short range | Dash sideways | If caught: 1.5–2 s hold, broken by attacking or mashing. Heavy but never fatal from full health |
| **Summon** | Throat bulges, pods or eggs arc out with landing circles | 2–4 adds at most; pods hatch after 4–5 s unless hit | Pop the pods | The Hades pod lesson gives the player agency |
| **Environment** | A phase roar, then the world changes over 2–3 s | Lava rises, the floor freezes, a storm starts, water floods | The arena always keeps at least 50% safe ground plus a counter-tool | Change the arena only at phase boundaries |
| **Topple** | It falls on its side, the head lies on the floor | 3–5 s | Hit the head or weak point at ×1.5 | Caused by the stagger bar, breaks or desperation |
| **Desperation** | A unique 2–3 s channel | Arena-wide with safe pockets | Find the pocket | Ends in a 4–6 s topple: the reward for surviving |

### 5.3 Element kits (Inference): what each element adds to the grammar

| Element | Breath | Lingering hazard | Status | Arena change | Tell colour (particles only) |
|---|---|---|---|---|---|
| Fire or lava | Cone or line | Fire pools up to 4 s, slag 5 s | Burn (damage over time) | Lava fissures open or rise | Orange core, white edge |
| Frost | Line lanes | Ice lanes (sliding, using the existing ice physics), icicle spikes | Chill (−20% speed), then freeze after 3 stacks (escape by mashing, at most 1.5 s) | The floor freezes outward | Cyan motes pulled in |
| Storm | Bolt lines with delayed blasts | Charged trails that explode 0.6 s later | Shock (a 0.3 s stun on the third stack) | Wind lanes, lightning on metal | White-violet crackle |
| Marsh gas or poison | A belch that makes a cloud | Gas clouds that drift with the wind | Poison; gas explodes near fire | Water rises (80% speed) | Green-yellow bubbles |
| Gloam (dark) | A suction gulp or a radiant retch | Dark zones that shrink the light | Dimmed light radius | Candles and lamps go out | Violet-green (Emberdeep's danger colour) |
| Ash or earth | Spit globs | Glass pillars, sand waves | Knockdown | The ground cracks | Grey dust, ember sparks |
| Thorn | Sap-fire line | Bramble walls, root spikes | Bleed or slow | A maze of walls | Green light under the ground |
| Sea wind | Salt-spray sweep | Debris used as cover | Wet (lantern radius −25%) | Wind gusts | White mist |
| Sun | Radiant pulse | Light pools | Searing in the open | Day and night switch | White-gold |

### 5.4 Decal colours versus Emberdeep's light language
- **The conflict.** The design fixes the light colours: "warm means safety, cold blue means a shrine or secret, and sickly violet-green means Gloam danger". A warm-orange fire telegraph could read as safe firelight.
- **Proposal (Inference):** one danger style for every telegraph.
  - A pale red-white rim with a slow pulse, plus a fill that grows from the centre (circles) or from the source (lines and cones), and faint inward hatching.
  - The element shows only through the particles on top: cyan motes, embers, sparks.
  - Lingering hazards (fire pools, ice lanes, gas) take their element look plus the same thin danger rim, so a fire pool never reads as a safe campfire.
  - Gloam-element attacks may tint the rim violet-green, which matches the world's danger colour.
- This also follows the readability rule that a colour must always mean the same outcome.

### 5.5 Rules for roars, fear, grabs, adds and arena changes (Inference)
- **Fear:** a combat roar can "frighten" the hero's lantern. The light radius shrinks by 30% for 6–10 s instead of the hero losing control. This makes fear a light-themed cost, not a stun.
- **Grabs:** one per dragon at most, with a unique tell (white mouth glow, a screech), short range, always escapable, and never over a deadly drop.
- **Adds:** only from things the player can stop: pods, eggs, a summoning channel that a hit interrupts. Never during desperation, never more than 4 alive.
- **Arena changes:** announced by a phase roar. The safe area never drops below about 50% of the arena. Each change comes with a counter-tool: fire melts ice, light ignites gas, iron spikes take lightning, glass rises above lava.

---

## 6. Phases, enrage, breaks and fight length

### 6.1 Phase template (Inference on Stout's beats)

| Beat (Stout) | Dragon version | Health |
|---|---|---|
| Build-Up | The world foreshadows it: a shadow passes over, scorch marks, a carcass, a rumour on the Smoke Board, lesser wild drakes that teach the grammar | Before the fight |
| Intro or Reveal | Landing, waking or breaching, with a skippable 4–6 s cinematic (skipped automatically on retries) | 100% |
| Business as Usual (phase 1) | 3–4 grammar attacks plus the signature in its gentlest form | 100–60/65% |
| Midpoint | A phase roar: invulnerable for 2–3 s, a visible body change (glow, broken armour, wings spread), hazards cleared, the arena changes, the music adds a layer | At about 60–65% |
| Escalation (phase 2) | The signature escalates, plus 1–2 new attacks, one new idea at a time | 60–25/30% |
| It's ON! (phase 3) | The full kit, shorter gaps between attacks, the desperation move once | Below 25–30% |
| Kill sequence | A drawn death, or a yield for the spare-able dragons | 0% (or below 15% to spare) |
| Victory | The heart rises from the body as a light, and the music resolves | — |

**The health bar shows phase pips** (tick marks at the thresholds), the way Furi shows its life squares, so progress is visible and players can tell how far they got after a loss.

### 6.2 Thresholds
- **Default:** 60–65% and 25–30%. The desperation move triggers once below 20–25%.
- **Field dragons** may have only 2 phases (a split at 50%) and a shorter third beat.
- **Secret dragon:** 3 full phases plus a desperation move.

### 6.3 Enrage (Inference on Monster Hunter and the rage-bar article)
- **Triggers:**
  - (a) Taking about 12% of max health within 10 s, which the player causes: aggressive play earns a dangerous dragon.
  - (b) Story triggers, such as hitting Hoarwing's eggs.
  - (c) Never at random.
- **Effects:**
  - +15% animation speed (with tells clamped to the minimums), +20% damage.
  - Idle gaps between attacks drop from about 1.2 s to about 0.7 s.
  - One extra follow-up is unlocked.
- **The look:** the element glow doubles (eyes, throat, vents), steam or sparks trail behind, the music adds percussion, and the health bar's name flares.
- **It lasts 30–40 s,** then ends with a 2 s "cooling" pant that is a punish window.

### 6.4 Exhaustion (Inference on Monster Hunter's fatigue)
- **After 3 breath attacks, or when an enrage ends,** the dragon is spent for 6–10 s:
  - Its next breath fizzles into a puff of smoke, a free 1.5 s punish.
  - It turns more slowly, and drool or dripping embers show the state.
- **A visible fuel gauge** (throat glow) lets players predict breath. Wickgorge turns this into its whole signature.

### 6.5 Stagger and topple (Inference)
- **The stagger bar (0–100), shown as a thin bar under the health bar:**
  - Light hit 3, heavy 8, charged attack 15, skills 10–20.
  - Weak points count double.
- **When the bar is full,** the dragon topples for 4 s with its head on the ground, and the head takes ×1.5 damage.
- **The threshold grows 25% after each topple** so the dragon can't be stun-locked. The bar drains 5 points a second after 3 s without hits.
- Grounding a flier (with a flare) is a separate 3–4 s crash.

### 6.6 Weak points and part breaks (Inference on Midir, Bayle and Monster Hunter)
- **Damage multipliers:** weak point ×1.5–2.0, normal ×1.0, armoured ×0.6 (with a clink). Never ×0 outside clearly shielded states.
- **Breaks:** 1–3 breakable parts per dragon, each with its own break health of 8–15% of total health.
  - Each break changes the fight in the player's favour: a broken horn makes a breath narrower, a torn wing shortens flights, a cut tail shortens tail reach.
  - Each break drops a unique material on the spot.
- **A break is a moment:** 10–12 frames of hit-stop, a white flash on the part, debris, the item popping out, and a short flinch.

### 6.7 Punish windows (Inference on "window proportional to the wait")

| After | Window |
|---|---|
| Quick attack | 0.5–0.8 s (one or two combo hits) |
| Breath | 1.2–1.5 s; the head stays low |
| Slam or landing | 1.0–1.5 s |
| Dive | 1.0 s, longer if it crash-lands |
| A grounding flare or a bait (a jaw stun, a choke) | 3–4 s |
| Topple | 4 s |
| Desperation | 4–6 s, the biggest |

### 6.8 Length, health and retries
- **Sourced guide:** under 2 minutes for early or mid bosses, 2–6 for main story bosses, and 6–15 for final or multi-phase fights. Longer fights need "a checkpoint close to the arena, a short walk back and skippable cutscenes" ([Webiano knowledge base](https://webiano.digital/knowledge-base/gaming/game-design/boss-fight/), search summary; its basis is unstated). A shmup designer adds that a boss should take time in proportion to its level ([Game Developer](https://gamedeveloper.com/design/video-game-boss-design-for-shmups)).
- **Emberdeep targets (Inference):**
  - Field dragons: 3–5 min.
  - Keep and dungeon dragons: 4–7 min.
  - Secret dragon: 8–12 min.
  - A first-try loss should still teach something new within the first 90 s.
- **Health formula:** HP = expected player DPS at that level × target seconds × uptime.
  - Uptime is about 0.5 for grounded dragons and 0.4 for fliers.
  - Example: a 5-minute keep dragon at 50% uptime has HP = 150 × DPS. Measure DPS from playtests of the 3-hit combo plus skills, not from paper numbers.
- **Retries:**
  - A hearth or shrine within about 20 s walk of every dungeon arena.
  - The intro is skipped automatically on retry.
  - Field dragons keep their damage for 10 minutes if the hero retreats, regenerating 1% a second only after 20 s out of the fight ring.

### 6.9 Flying budget (Inference on the complaints)
- Air time is at most 25% of the fight for most dragons, and at most 35% for the dedicated flier (Skerrywing).
- Flights last 4–8 s and never more than one per 30 s, outside the desperation move.
- While it is airborne, the dragon still makes ground-readable threats (shadows, drops, dives) and can be hit by Firebolt while low.
- **A grounding tool, everywhere: the lantern flare.**
  - Hold the lantern key to spend oil on a short cone of white light.
  - A dragon below about 80 px of altitude caught in the cone crashes for 3–4 s. One flare per flight; a cooldown stops spamming.
  - This is the Monster Hunter flash and Kalameet's ally rolled into Emberdeep's core resource, light.

---

## 7. One signature per dragon

**Rules for a signature (Inference on Death's Gambit and Stout):**
1. It is one verb the player does: melt, bait, ignite, ground, split, feed, stay close, hide.
2. It is taught safely in phase 1, escalated in phase 2 (often by changing the arena) and paid off in the desperation move.
3. It uses a region rule the player already knows. Emberdeep's regions each have one: ice slides, swamp gas ignites near your torch, fissures burn, lightning strikes your lantern pole, burning brambles costs Thornwarden trust, the Gloam eats light. The boss becomes the final exam of its region.
4. It must be readable without a guide. The "Creating cool boss fights" article warns that otherwise players are "forced to play chess".
5. It never needs a second tool the player might not have.

**The menu used in the proposal:**

| Signature | Dragon | The player's verb |
|---|---|---|
| Freezes the arena; fire melts it back | Hoarwing | Melt and manage the floor (and choose mercy) |
| Burrows in ash and lava; only its fin shows | Slagfin | Read the wake, then bait it into glass |
| Hides in its own gas; light sets it off | Fumewallow | Ignite from outside |
| Drops wreckage from height | Skerrywing | Read shadows, use the drops as cover, ground it with a flare |
| A second, grafted head | Graftjaw | Make one head hurt the other, and choose how to kill the graft |
| Swallows light | Wickgorge | Feed it false light, or starve it |
| Carries the calm eye of its storm | Stillheart | Stay close; use the iron spikes |
| Its own body casts the only shade | the Daydrake | Hide in its shadow |

Other ideas held in reserve: hiding in its own smoke (folded into Fumewallow), a lightning storm the player uses (folded into Stillheart's finale), a dragon that mirrors the hero's last skill, a dragon that is a ship's figurehead come alive, and a dragon fought on its back across a bridge.

---

## 8. Roaming dragons in the open world (Inference on Skyrim, Elden Ring and Monster Hunter)

- **A perch network.** Each field dragon has 3–6 hand-placed perches (the "landing markers" lesson) on flat, arena-safe ground, joined by flight paths along landmarks.
  - It rests at a perch for in-game hours, sleeping, eating or preening.
  - A sleeping dragon can be approached for an opening hit worth one topple.
- **Schedules tie into the world's clocks:**
  - Slagfin hunts at night and surfaces at the nightly lava pulse.
  - Skerrywing follows the tides and migrates to the Sunken Isles in Act 4.
  - Stillheart appears only in storms.
- **Sightings before the fight (Build-Up):**
  - A shadow crosses the screen with a wind sound, and wildlife flees.
  - Burnt carcasses, wake lines in the ash and Smoke Board rumours.
  - The map inks the perches you have seen.
- **Aggro and leash.** A dragon attacks only inside its fight ring (about 20 tiles from a perch) or when attacked. If the hero is far below its level, it only passes overhead. If the hero leaves 30 tiles behind, it returns to its perch and regenerates slowly.
- **The low-health move (Monster Hunter's limp to the nest):** once per fight, at 50–60%, a field dragon may fly to another perch at most 25 tiles away, shown by its circling shadow and a map ping. It waits there; there is no long chase.
- **No respawn copies.** A slain dragon stays dead, and its perch becomes a landmark (a skeleton, a scorched ring). Rematches belong to the Maw's Echo Remnants, which already exist.
- **Mounts.** On a dragon's first roar, mounts bolt and the hero is thrown: the design already throws riders "if you are hit hard".
  - This keeps dragon fights on foot, where the combat is tuned.
  - Elden Ring's mounted dragon fights were charming at first and then repetitive ([GameGrin](https://gamegrin.com/articles/im-tired-of-fighting-dragons-in-elden-ring)).
- **Lesser wild drakes** (elite enemies in early regions) speak 2–3 words of the grammar: the inhale tell plus a bite, and a short hop with a shadow. Players meet the shared language before the first real dragon.

---

## 9. Rewards and lore hooks

- **A dragon heart, one per dragon, guaranteed.** It is the trophy and the choice. A heart can be:
  - (a) set into the lantern as a core with a unique light effect (Emberdeep already has the lantern-core idea in the Undying Ember), or
  - (b) fed to a dragonling pet to give it that dragon's element permanently (a palette swap plus one breath move). This extends the design's coloured candle stubs, which give temporary forms.
  - Elden Ring's hearts-for-powers loop shows that hearts make every dragon kill feel worth doing.
- **Scales and hide (5–8 per kill)** for an elemental armour set per dragon, each with a resistance and a set bonus that helps against the next region's hazard.
- **Break items, one per breakable part:** a horn (weapon upgrade), wing membrane (a Stormkite or glider upgrade) and tail (a tail-cut weapon, as with Kalameet's tail sword and the wyvern's tail carve).
- **Trophies at the Homestead:** a skull or a scale banner with a small buff. A slain dragon's perch becomes a roost the grown dragonling mount can fly to, extending the existing "short flights between lit beacons".
- **Spare or tame, in 2 of the 8 at most:** Hoarwing (an existing Dragon Egg) and Graftjaw (cut the root tether instead of burning: he dies at peace and gives his heart willingly).
  - Use the existing lure-taming rule as the mercy input: keep the dragon in your light for 3–8 s without attacking.
  - Rarity keeps mercy special. The design already has spare moments (Morrow's duels, the Thorn-Stag Matriarch's calf).
- **The body tells the lore** (the Bayle and Placidusax lesson): Hoarwing's frost-bitten wings, Graftjaw's graft, Wickgorge's ribs full of lamplighters' lanterns, the Daydrake's half-gold, half-black body.
- **A lore hook that fits the world (Inference):** dragons are drawn to sun-embers like the moths in the world's lore. Each dragon long ago swallowed an ember, and its element is that ember changed by its land: frozen in the peaks, smothered in the bog, stormed in the sky. The heart you take is the ember. This ties dragons to the Sunfall without touching the Sunshards that the region bosses hold.

---

## 10. Animation and effects budget

### 10.1 Size against the screen (Inference)

| Class | Height when rearing | Pixels | Share of visible height at zoom 1.25 (864 px) | Use |
|---|---|---|---|---|
| Wild drake (elite) | 2–2.5× hero | 115–145 | 13–17% | Teaching enemies |
| Dragon, small | 3–3.5× | 175–200 | 20–23% | Fumewallow, Skerrywing's body, Slagfin's head |
| Dragon, large | 4–5× | 230–290 | 27–34% | Hoarwing, Stillheart, Graftjaw, Wickgorge |
| Great dragon | 6× | 350 | 40% | The Daydrake (partial body) |

- **Rule:** a rearing dragon fills at most 40–45% of the visible height at the fight zoom.
- **Width is cheap and dramatic:** wingspans of 11–14 tiles (350–450 px) are fine because wings fold away. The ground footprint (the hurtbox ellipse) stays near 5–7 × 3–4 tiles, so the arena stays open.

### 10.2 Body plans and shared rigs (Inference)
Share rigs, never move sets, the answer to the Elden Ring repetition complaint.

| Plan | Dragons | Rig notes |
|---|---|---|
| A. Four legs and wings | Hoarwing, Stillheart, Wickgorge (skeletal skin), the Daydrake | About 24–30 bones, procedural tail and neck chains |
| A2. Two legs and wings (wyvern) | Skerrywing | Plan A without forelegs; the wings carry the weight |
| B. Serpent or burrower | Slagfin | Head, neck and forelimbs, plus a ridge of plates on a chain; the body stays underground |
| C. Squat, wingless | Fumewallow | Body squash and stretch, a throat sac, no flight frames at all |
| D. Rooted, two heads | Graftjaw | Two neck chains on a static body; no walk cycle |

### 10.3 Bones or frames
- **Sourced:**
  - Children of Morta drew every frame by hand and found that bosses with more pixels cost more effort (earlier notes, `fighting_animation_effects.md`).
  - Blightbound's screen-filling bosses used a mix of skeletal and frame-by-frame, because skeletal 2D cannot turn a head away from the camera ([Game Developer: Blightbound toolchain](https://www.gamedeveloper.com/programming/finding-a-suitable-toolchain-for-animating-blightbound-s-2d-characters), search summary).
  - Spine allows image swaps for "a torso perspective change" ([Spine demos](https://en.esotericsoftware.com/spine-demos), search summary).
  - The earlier notes recommend bones for large monsters and bosses, either rasterised at runtime in a low-resolution viewport or baked offline with a RotSprite-style step, and played back in steps at 12–20 fps.
- **For dragons (Inference):**
  - Bones for the body, legs, neck and tail.
  - Frame swaps for jaws (closed, open, roar), eyes (open, glowing, shut), and wings (folded, half, spread, downstroke, upstroke). Wings rotate badly as pixel art, so swap them instead.
  - Separate overlay sprites for the throat or belly glow.
  - Broken-part versions (a snapped horn, a torn wing, a tail stump) as attachment swaps.
  - All effects drawn frame by frame.
  - Step bone playback at 12 fps for the body, and use 15–20 fps for wings and fast strikes.
- **Facings:**
  - Walking dragons get 2 drawn 3/4 facings (down-right and up-right), mirrored to 4 diagonals, plus a quick turn (0.25 s, a dust puff).
  - Rooted or edge-anchored dragons (Graftjaw, the Daydrake, Slagfin's head) are designed to fight from one facing. The earlier notes already suggest this for large bosses.

### 10.4 Clips per dragon (Inference)
These are the poses and keyframes to draw or key. At 12 fps, the frame counts are the number of held poses.

| Clip | Poses (12 fps) | All plans? |
|---|---|---|
| Idle breathe (loop) | 6–8 | All |
| Walk or crawl (loop) | 8 | A, A2, C |
| Turn | 3 | A, A2, C |
| Bite (tell, strike, recover) | 3 + 1 + 3 | All |
| Claw L/R | 3 + 1 + 3 each | A |
| Tail swipe | 4 + 2 + 3 | A, A2, C |
| Breath (inhale hold, loop, end and sputter) | 4 + 3 + 3 | All |
| Wing gust | 3 + 2 + 2 | A, A2 |
| Takeoff | 4 + 3 | A, A2 |
| Fly loop or glide | 6 | A, A2 |
| Hover | 4 | A, A2 |
| Dive tuck plus landing impact | 2 + 4 | A, A2 |
| Roar | 3 + 4 + 2 | All |
| Hurt flinch (additive head jerk) | 2 | All |
| Topple (fall, struggle, rise) | 3 + 4 loop + 4 | All |
| Part-break flinch | 3 | All |
| Phase transition (unique) | 8–12 | All |
| Signature moves (burrow and breach, gulp, graft growth, and so on) | 8–16 | Per dragon |
| Intro (wake, land or breach) | Reuse plus 6 unique | All |
| Death (drawn) | 10–16 | All |

- **Totals:** about 18–24 clips and 120–180 held poses per dragon on a shared rig. Plans C and D are cheaper (no flight). Plan B is the cheapest, because only the head and ridge are seen.
- **Spend the drawn-frame budget where it matters:** the 3–4 contact frames of each strike, the inhale hold, the roar and the death.

### 10.5 Effects list (Inference)
- **Shared:** dust ring, landing shockwave, wing wind lines, the shadow, the danger decal (circle, cone, line, ring, donut), roar distortion ring, white part-break flash, topple dust, heart-rise light.
- **Per element:** a breath stream (GPU particles along a capsule hitbox), pools (fire, slag, ice lanes, gas clouds as a noise shader), projectiles with trails, lightning (a jagged `Line2D` regenerated every 2 frames), embers or snow motes pulled into the mouth for the inhale tell.
- **The earlier notes' rules still apply:** effects are additive and sit above the darkness, and decals use Mix blend and are lit normally.

### 10.6 Godot build notes (Inference)
- **Scene tree:**
  - `Dragon` (`Node2D`, holds altitude z and the state machine)
  - `Shadow` (a low z-index `Sprite2D`)
  - `Parts` (`Node2D`, y-sorted), holding `Head`, `Neck[0..n]`, `Body`, `Tail[0..n]` and `WingL`/`WingR` (a high z-index while flying)
  - `Hurtboxes` and `Hitboxes` (`Area2D` children attached with `RemoteTransform2D`)
  - `Decals` (a floor layer)
  - `AnimationPlayer` with method tracks for hitboxes, effects and sounds.
- **The state machine:** idle → choose attack (weighted by distance and angle, no repeat more than twice) → tell → active → recover, plus flight, topple, phase and desperation states.
  - Attack tokens (the existing system) should treat the dragon as using all melee tokens while it is attacking, so adds don't swing at the same time.
- **Weighted picks:** prefer the tail when the hero is behind, a bite at close range in front, and breath or a gust in the middle distance. This rewards positioning, the way Midir and Bayle punish the wrong spot.

---

## 11. Proposal: eight dragons for Emberdeep

**Name checks.** Each name was searched on the web on 2026-12-06 and no game, creature or famous character used it.
- One near-match: "Slagfin" resembles Slagfiðr, an obscure figure from Norse legend. It is not a game character.
- These were plain web searches, not trademark searches.
- Attack names are plain descriptions that avoid famous terms.

### 11.0 Overview

| # | Name | Element | Region | Where | Level | Kind | Verb | Size | Length |
|---|---|---|---|---|---|---|---|---|---|
| 1 | Hoarwing (existing) | Frost | Hollowpeak | Rimecrown Keep courtyard | ~22 | Keep | Melt the floor, choose mercy | 4.5× | 5–6 min |
| 2 | Slagfin | Ash and lava | The Ashen Waste | Glass Dunes, roaming at night | ~25 | Field | Read the wake, bait into glass | Head 3×, body 18 tiles | 3–5 min |
| 3 | Fumewallow | Marsh gas | The Mirewood | Heron's Drown, enlarged into a two-floor dungeon | ~18 | Dungeon | Ignite from outside | 3.5× | 4–6 min |
| 4 | Skerrywing | Sea wind | Saltgrave Coast (then the Sunken Isles in Act 4) | Perches at Gull Cliff, the Wreck Graveyard and Calder's cliffs | ~28 | Field | Read shadows, ground it | Body 3×, wingspan 13 tiles | 4–5 min |
| 5 | Graftjaw | Thorn and sap-fire | The Thornreach | Rootmender Grove, enlarged into a dungeon | ~24 | Dungeon | Two heads; choose how to kill the graft | 5× | 5–7 min |
| 6 | Wickgorge | Gloam (light-eater) | The Hollow Capital | Lamplighters' Ossuary | ~36 | Dungeon | Feed or starve its light | 5× | 5–7 min |
| 7 | Stillheart | Storm | The Skyrift Isles | Storm Eye plateau, in storms | ~43 | Field | Stay close; use the iron | 4× | 4–6 min |
| 8 | The Daydrake | Sun and eclipse | The Maw | Sun's Core Rim (secret) | 50+ | Secret | Hide in its shade | 6× (partial body) | 8–12 min |

**Variety check (Inference):**
- **Movement:** rooted (Graftjaw), nest-bound (Hoarwing), burrowing (Slagfin), wading (Fumewallow), flying raider (Skerrywing), shadow-stepping (Wickgorge), storm flier (Stillheart), coiled (the Daydrake).
- **Where the player wants to stand:** away (most), close (Stillheart), behind it (the Daydrake's shade), next to cover (Skerrywing, Slagfin), outside the gas (Fumewallow).
- **The resource at stake:** floor (ice), glass (pillars), gas (clouds), debris (cover), brambles (walls), light (candles and the belly), calm (the eye), shade.

---

### 11.1 Hoarwing, the frost drake on her eggs (fleshes out the existing entry)
- **Element and place:** frost, Hollowpeak, the Rimecrown Keep courtyard (a keep boss).
- **Concept:** an old drake whose wings froze while she sat through the winter after the Sunfall. She hops onto walls but no longer truly flies, which is cheap to animate and fits her. She will not leave a 6-tile ring around her nest unless an egg is hit.
- **Signature, the freezing courtyard:**
  - Every frost attack leaves ice that makes the hero slide, using the existing slippery-ice physics.
  - The player's fire melts it back: Firebolt and Flame Wave clear about 2×2 tiles, and the 4 courtyard braziers keep a radius of 4 tiles clear while lit.
  - The fight is a tug of war over the floor.
- **Mercy:**
  - Hitting an egg at any time enrages her and removes the spare option.
  - At 15% or less she curls around the eggs. Stand in your light near her for 4 s without attacking (the existing lure-taming rule) and she yields.

| Attack | Tell | Timing | Effect | Counter |
|---|---|---|---|---|
| Rime Lane (line breath) | The head lowers, the throat glows cyan in 3 pulses, frost motes are pulled in, a rising hiss | 1.1 s inhale, 1.0 s breath | A lane 3 tiles wide and 14 long; leaves an ice lane for 25 s | Sidestep 2 tiles; melt the lane with fire |
| Brood Snap (bite) | The head draws back, the jaw opens | 0.45 s, active 0.1 s | A 2.5-tile lunge | Dash sideways; punish for 0.7 s |
| Tail Scythe | She glances back, the tail coils with a frost glint | 0.65 s | 180° arc behind her, radius 5 | Stay at her flank |
| Wing Chill (gust) | Both wings rise and snow lifts off the ground | 0.8 s | 60° cone, 7 tiles, pushes 3 tiles onto ice, Chill (−20% speed for 3 s), no damage; puts out braziers it touches | Dash (i-frames ignore the push); relight the braziers |
| Eave Shake (slam) | She rears onto the keep wall, and circles fill under the eaves | 1.3 s | 6–8 icicles (radius 1.5); they stay as spikes that block until melted | Read the circles; melt the spikes for space |
| Rimefall (desperation, once at 25% or less) | She wraps her wings over the eggs; frost creeps in from the walls; a contracting ring decal | 2.5 s | Everything freezes except within 4 tiles of a lit brazier and inside her wing shade (shown) | Keep a brazier lit in phase 2, or tuck in under her wing |

- **Phases:**
  - Phase 1 (100–60%): Rime Lane, Snap and Tail. The player learns that ice slides and fire melts.
  - Phase 2 (60–25%): she climbs the walls. Eave Shake and Wing Chill join; ice lanes last 40 s; she puts out braziers, which the player relights.
  - Phase 3 (25% and below): Rimefall once, then she slows and turns protective. The spare window opens at 15% or less.
- **Arena:** a 32×22-tile courtyard. The nest is at the north centre (radius 3, eggs as objects), with 4 braziers, eaves along the north and east walls and the gate to the south. Fixed camera at zoom 1.4.
- **Size:** 4.5× the hero (about 260 px rearing), 9 tiles from nose to tail, a tattered wingspan of 11 tiles.
- **Breaks:** the horn (Rime Lane narrows to 2 tiles). No tail cut, because a nesting mother who can be spared should not be maimed.
- **Rewards:**
  - Kill: Hoarwing's Heart (a frost core: the lantern burns longer in the cold), 6 Rime Scales, and the Rime Horn if broken.
  - Spare: the Dragon Egg (already in the design). The courtyard becomes a roost for the grown dragonling.

### 11.2 Slagfin, the ash-wyrm under the Glass Dunes
- **Element and place:** ash and lava, the Ashen Waste. A field boss in the Glass Dunes. It hunts at night, breaches at the nightly lava pulse, and sleeps by day under a black-glass mound (an approachable opener).
- **Concept:** a burrowing wyrm that swims through ash and lava. Usually only its ridge of glowing clinker plates shows, cutting a wake like a fin.
- **Signature, the fin and the glass:**
  - It tracks the hero's dashing and running, not walking. Walking is quiet.
  - Every breach fuses the sand into a ring of black-glass pillars. They are cover from its spit.
  - If it breaches under a pillar, it smashes its jaw: stunned for 3.5 s with its belly exposed.
  - So the player baits it: dash beside a pillar, then walk away. (Titan Souls' "use its own attack"; Volvagia's holes.)

| Attack | Tell | Timing | Effect | Counter |
|---|---|---|---|---|
| Fin Wake | The glowing ridge circles; ash ripples; a rumble rises in pitch as it nears | Continuous | Touching the ridge: light damage and knockback | Walk (quiet); keep it on screen |
| Breach | The ridge stops and sinks; a 3-tile circle fills at the hero's last dash or run spot | 1.2 s, active 0.25 s | Heavy damage and a launch; leaves a ring of 6 glass pillars | Move 3 tiles or more; bait it under a pillar for the jaw stun |
| Slag Spit (surfaced) | The head rears, the cheeks glow orange | 0.7 s, then 3 landing circles (radius 1.5) shown 0.9 s ahead | Slag pools that burn for 5 s | Hide behind glass, or weave |
| Ash Wave | The tail flicks out of the sand, the ridge flares white | 0.8 s | A line wave 2 tiles wide and 12 long, moving at 10 tiles/s | Sidestep, or dash through (2 tiles, moving toward you) |
| Glass Roll | Surfaced, it rolls onto its side; nearby pillars glow | 1.0 s | Shatters pillars within 4 tiles into shard rings (radius 2) | Step away from the pillars |
| Kiln Rise (desperation, once at 20% or less) | The basin cracks; orange lines spread across the sand | 1.8 s | Lava covers everything except glass pillar tops and rock outcrops for 6 s | Stand on glass or rock: glass saved earlier now matters |

- **Phases:**
  - Phase 1 (100–60%): Wake, Breach and Spit. The player learns to bait.
  - Phase 2 (60–25%): 3–4 lava fissures open, and it swims through lava as well, where the fin shows as heat shimmer and bubbles (still visible). Ash Wave and Glass Roll join.
  - Phase 3 (25% and below): double breaches (the second comes 0.6 s after the first, at the hero's new spot), and Kiln Rise once.
- **Arena:** a 44×44-tile dune basin with 3 rock outcrops, a fight ring of radius 26 and a leash at 40. Ash storms are switched off during the fight (low sight against a burrower is unfair) and may roll in after it.
- **Size:** the head and neck are 3× the hero (about 175 px) when surfaced. The body is about 18 tiles, almost all underground, so only the head, forelimbs and plate chain need animation.
- **Breaks:** 3 dorsal plates, hit during jaw stuns. Each broken plate exposes glowing flesh, so the wake glows brighter and is easier to track.
- **Rewards:** Slagfin's Heart (an ember core: the lantern reveals buried caches), Clinker Plates (fire-resistant armour), the Glass Fang (a weapon), and Ridge Plates from breaks.

### 11.3 Fumewallow, the bog-drake in its own fog
- **Element and place:** marsh gas, the Mirewood. The boss of Heron's Drown, enlarged into a two-floor peat-kiln dungeon (or a new site; it is a den in the current design).
- **Concept:** a squat, wingless toad-drake that lives inside its own fumes. It cannot fly, which makes it the cheapest dragon to animate.
- **Signature: it hides in its gas, and your light sets it off.** The Mirewood rule "your own light is the danger" becomes the weapon.
  - Inside a cloud, it is hidden except for two eye glints and the bubbles where it walks.
  - The hero can ignite a cloud from outside with Firebolt, or by walking in with the lantern lit. The cloud's outline fills for 0.6 s, then explodes.
  - If the dragon is inside, it is blasted out and stunned for 3 s. If the hero is inside, the hero is hurt.
  - With the lantern off, the hero can walk through gas safely, but in the dark.

| Attack | Tell | Timing | Effect | Counter |
|---|---|---|---|---|
| Fume Belch | The belly swells, the cheeks puff, a wet gurgle | 1.0 s | A cloud of radius 4 tiles that drifts with the vent wind (arrows on the floor) for 15 s | Stay out with the lantern lit; ignite it from outside |
| Cloud Ambush (lunge) | Two eye glints and a hiss inside a cloud; a line decal 1.5 tiles wide | 0.55 s | A 5-tile lunge out of the cloud | Dash sideways; punish for 1.0 s while it is visible |
| Mud Tail | The tail lifts and drips mud | 0.7 s | A ring slap of radius 3 around it | Step out |
| Flint Gnash (self-ignite) | It grinds its teeth: sparks at the mouth, rising crackle, the cloud outline glows orange | 1.2 s | Ignites the cloud it stands in. It is immune to its own blast but is revealed afterwards | Leave the cloud, or Firebolt it first so the blast stuns it |
| Bog Mortar | The throat bulges three times | 3 landing circles (radius 1.5), each shown 0.9 s ahead | Each leaves a small puff of gas | Weave between the circles |
| Marsh-Fire (desperation, once at 25% or less) | It inhales every cloud back: gas streams into its mouth | 2.0 s, then a 1.2 s breath | A 100° fire cone, 12 tiles long, from the arena centre | Hide behind one of the 3 stone bell alcoves |

- **Phases:**
  - Phase 1 (100–60%): Belch, Ambush and Tail. The player learns to ignite from outside.
  - Phase 2 (60–25%): the water rises a step, so channels slow the hero to 80% (the region's bog rule), and it swims under the water between clouds, leaving a bubble trail. Flint Gnash and Bog Mortar join.
  - Phase 3 (25% and below): Marsh-Fire once, then a new cloud every 6 s.
- **Arena:** a 30×22-tile flooded peat hall. Stilt walkways allow full speed and the water slows the hero to 80%. There are 3 stone bell alcoves and 2 wind vents that push the gas in readable directions. It is indoors, so the Mirewood's light-shrinking rain is kept out.
- **Size:** 3.5× the hero (about 200 px), a wide body 6×4 tiles, no wings.
- **Breaks:** the throat sac, hit during a Belch (smaller clouds afterwards), and the flint teeth, hit during a Gnash (no more self-ignition).
- **Rewards:** the Fen Heart (a lantern core that ignites gas only when you choose), Fumehide (poison resistance), and the Flint Tooth (a trinket: Firebolt sets off gas for bonus damage).

### 11.4 Skerrywing, the wreck-raider of the cliffs
- **Element and place:** sea wind, Saltgrave Coast. A roaming field boss with perches at Gull Cliff, the Wreck Graveyard masts and Calder's cliffs. In Act 4 it migrates to the Sunken Isles' bell towers. It is the same dragon and the same fight, not a second copy.
- **Concept:** a lean sea-wyvern with two legs and huge wings. It robs wrecks and lighthouses of their lanterns, and its nest is full of them.
- **Signature, it drops the wreck:**
  - It carries debris (hull planks, anchors, rocks) and drops it from height. Growing shadows show where.
  - Each drop becomes cover from its spray. The fight is about reading shadows.
  - **Grounding:** when it hovers low, a lantern flare blinds it, and it crashes and stays down for 4 s. This is the dedicated flier, where the flare matters most.

| Attack | Tell | Timing | Effect | Counter |
|---|---|---|---|---|
| Wreck Drop | It flies over carrying debris; a small shadow appears and grows; the decal fills | 1.2 s from shadow to impact | Heavy damage in radius 2.5; leaves cover (planks break after 1 hit, anchors stay) | Read the shadow; use the cover after |
| Talon Snatch (grab) | It banks and screeches; its shadow sharpens; a line decal 2 tiles wide shows the path | 0.8 s | If caught: carried 1.5 s; attack or mash to break free (a light-damage drop), otherwise dropped from height (moderate damage, 1 s down). Never over water or a drop | Dash through the line, or sidestep |
| Brine Spray (sweep) | Perched, its chest puffs and salt mist gathers at the jaw | 0.9 s, then a 90° sweep at 40°/s over 2.25 s | Damage plus Wet (lantern radius −25% for 8 s) | Walk ahead of the sweep (it can be outrun within 7 tiles), or hide behind debris |
| Wing Buffet (grounded) | Its wings snap open | 0.7 s | A cone push of 4 tiles; debris stops the push | Dash |
| Stoop (dive) | It climbs off-screen; an edge arrow; a shadow tracks the hero for 0.8 s, then locks and darkens for 0.5 s | 1.3 s in total | Radius 3 impact plus a 1-tile shock ring | Move when the shadow locks |
| Squall (desperation, once at 20% or less) | It screams; the sky darkens; wind lines appear | 1.5 s | Three Stoops in a row (1.1 s each), each dropping debris; it ends with a crash landing and a 5 s topple | Read three shadows, then punish |

- **Phases:**
  - Phase 1 (100–60%): mostly on the ground (about 65% of the time) with Snatch, Buffet, bite and tail, plus short hops that drop one wreck each.
  - At 60%: it flies to the next perch, at most 25 tiles away, marked by its circling shadow and a map ping.
  - Phase 2 (60–25%): Brine Spray and Stoop, with at most 35% of the time in the air.
  - Phase 3 (25% and below): Squall, then it stays grounded and tired.
- **Arena:** a 36×30-tile headland with a ruined lighthouse base and wreck debris. The edges are low walls or tide flats; a fall respawns the hero at the edge for 10% of max health.
- **Size:** the body is 3× the hero (about 175 px), with a 13-tile wingspan (about 416 px). The wings are most of the sprite.
- **Breaks:** a wing membrane (shorter flights, and the Stoop shadow locks 0.3 s earlier) and the tail (cut: the Gaff Tail weapon).
- **Rewards:** the Gale Heart (a lantern core: wet and wind don't shrink your light), Skerry Scales, a torn membrane that upgrades the Stormkite glide, and the nest's drowned lanterns (a lantern skin set plus letters from wrecks).

### 11.5 Graftjaw, the dragon with the grafted head
- **Element and place:** thorn and sap-fire, the Thornreach. The boss of Rootmender Grove, enlarged into a dungeon.
- **Concept:** an old dragon that the Rootmenders kept alive by grafting a thorn-wood head onto its shoulders. The graft keeps it alive and in pain. It is rooted in place, so the arena moves around it, not the boss.
- **Signature, two heads with two minds:**
  - The flesh head breathes sap-fire. The graft head grows brambles and roots.
  - In phase 1 they take turns, and the active head's eyes glow.
  - The flesh head's fire burns brambles and hurts the graft head, so the player baits the flesh head into burning the graft (the fire-and-ice-heads and Twinrova lessons).
  - A severed graft head regrows in 20 s unless the player either:
    - (a) burns the stump with their light: fast, but it costs Thornwarden trust (the existing region rule), or
    - (b) cuts the root tether at the arena's side alcove (6 hits): slower, and keeps their trust.

| Attack | Head | Tell | Timing | Effect | Counter |
|---|---|---|---|---|---|
| Sap-Fire Line | Flesh | The head lowers, the throat glows amber, sap sizzles | 1.0 s, then a 1.2 s breath | A line 2.5 tiles wide and 12 long; burns brambles and hurts the graft head in its path | Sidestep; line the graft head up behind you |
| Old Bite | Flesh | The head draws back | 0.45 s | A 3-tile lunge | Dash |
| Bramble Wall | Graft | Green light runs under the ground in a line; roots twitch | 1.0 s | A wall 1 tile wide and 8 long, blocking movement and projectiles for 15 s | Stay off the line; burn it (your fire or the flesh head's) |
| Root Chase | Graft | A chain of small circles walks toward the hero | 0.8 s per step, 3–5 steps | Root spikes | Keep moving sideways |
| Seed Mortar | Graft | The graft head shakes; 3 pods arc out with landing circles (radius 1) | 1.0 s | Pods hatch thornling adds after 4 s unless hit (1 hit each) | Pop the pods |
| Overgrowth (desperation, once at 25% or less) | Both | The graft screams, every root glows, a bramble maze rises from the edges inward | 3.0 s | The maze closes; then the flesh head breathes a lane that burns a path | Follow the burned path to the safe pocket by the flesh head |

- **Phases:**
  - Phase 1 (100–65%): the heads take turns. The player learns to bait.
  - The first severed graft starts the transition: the flesh head roars (no damage), and from then on the heads overlap, one quick attack with one slow, never two heavy attacks at once.
  - Phase 2 (65–25%): the root tether glows into view, bramble walls grow, and Seed Mortar joins.
  - Phase 3 (25% and below): Overgrowth once.
  - Body moves between head attacks: a Thorn Shed (wings shake, 0.9 s, a donut of falling thorns at radius 4–7; safe up close) and a tail flail.
- **Arena:** a 30×24-tile grove hollow with the dragon rooted in the north third and the root-heart in a side alcove. Fixed camera at zoom 1.4.
- **Size:** 5× the hero (about 290 px), with necks that reach 8 tiles.
- **Breaks:** the graft head (each sever counts) and the flesh horn.
- **Rewards (the choice):**
  - Tether path: he dies at peace and gives the Old Heart willingly (a lantern core: your light burns brambles without costing trust), Thornwarden trust, and the Living Graft charm (slow regeneration).
  - Burn path: the Graft Heart (a lantern core whose light briefly roots enemies), Barkscale, and lost trust.
  - Both paths: the Sapfang weapon.

### 11.6 Wickgorge, the dragon that eats light
- **Element and place:** the Gloam (a light-eater), the Hollow Capital. The boss of the Lamplighters' Ossuary.
- **Concept:** a gaunt, half-skeletal dragon whose open ribcage is crowded with swallowed lamps, including the lanterns of lost lamplighters.
- **Signature, it swallows light:**
  - Light it gulps glows through its ribs as a 3-step gauge. That light is both its fuel and its weak point.
  - With a full belly it can retch a radiant beam. With an empty belly it is weak and slow.
  - In darkness it is invisible except for the belly glow, so it is never truly hidden.
  - Feed it false light: a Firebolt or thrown oil flask into its open jaw during a gulp makes it choke (a 3 s topple, belly −1).

| Attack | Tell | Timing | Effect | Counter |
|---|---|---|---|---|
| Light Gulp | The jaw unhinges, wind lines stream into the mouth, your lantern flickers, candle flames lean toward it | 1.0 s, then 1.5 s of suction | An 8-tile cone: puts out candles, pulls the hero 2 tiles, shrinks the lantern by 30% for 10 s; no damage; belly +1 | Step out of the cone, or Firebolt the mouth to make it choke |
| Radiant Retch (needs a belly of 2 or more) | The ribs brighten in 3 steps with a rising chime | 1.2 s; a beam 2 tiles wide sweeping 60° at 40°/s | Heavy; leaves light pools that stay safe for 4 s; belly −2 | Outrun it in close, or dash through (2 tiles, moving toward you) |
| Bone Rake (tail) | The tail bones rattle (sound first) | 0.7 s | 150° arc, radius 6 | Stay at the flank |
| Snuff Stomp | It rears; a 4-tile circle fills | 1.2 s | Heavy; puts out every candle in the radius | Leave the circle; relight afterwards |
| Dark Step (phase 2 on) | It sinks into shadow; only the belly glow moves; eye glints 0.5 s before it lunges | 0.5 s glint | A lunge out of the darkness | Keep candles lit near you; watch the belly glow |
| Starve (desperation, once at 20% or less) | It gulps every light in the room over 2 s: all candles out, your lantern at its minimum, its belly blazing | 2.0 s | Releases 3 rings of light orbs with visible gaps, then is empty: a 5 s topple | Weave through the gaps, then punish |

- **Phases:**
  - Phase 1 (100–60%): the candles are lit. Gulp, Retch, Rake and Stomp.
  - Phase 2 (60–25%): Dark Step joins. Candles go out faster, and the hero relights them with their flame (Emberdeep's core verb). The bone chandelier can be dropped once by hitting its chain (pins it for 4 s).
  - Phase 3 (25% and below): Starve once.
- **Arena:** a round ossuary 28 tiles across, with 12 candle niches in the walls and a central bone chandelier. Fixed camera at zoom 1.4.
- **Size:** 5× the hero (about 290 px), with tattered wings (hops only).
- **Breaks:** the ribs (hit the belly while it glows; each break frees a lamplighter's lantern and lowers its belly capacity by 1) and the jaw.
- **Rewards:** the Hollow Heart (a lantern core that stores light from braziers and releases it as a burst), Gloamscale (your light shrinks less in the Gloam), and the lost lamplighters' lanterns (quest items for the Lamplighters' Guild).
- **Overlap check:** the Gloam Warden and the Thousand-Bone Bride also use relit lights. Wickgorge differs because its own belly is the light meter, and the player feeds it or starves it.

### 11.7 Stillheart, the calm in the storm
- **Element and place:** storm, the Skyrift Isles. A field boss that appears only in storms, on the plateau by the Storm Eye.
- **Concept:** a slender storm dragon that carries a calm with it.
- **Signature, the calm eye:**
  - A ring of calm (radius 6 tiles, shown as a circle where the rain stops and the grass is still) follows the dragon.
  - Inside it there is no wind and no lightning. Outside, gusts push and lightning strikes the tallest metal near the hero (the Skyrift rule, often the hero's own lantern pole).
  - The safest place is next to the dragon, which inverts the usual dragon fight. Its attacks try to throw the hero out of the eye.
  - In the finale, the player uses the lightning.

| Attack | Tell | Timing | Effect | Counter |
|---|---|---|---|---|
| Storm Strikes (outside the eye only) | A white circle (radius 1.5) fills on the hero's lantern | 1.0 s | Heavy | Get back into the eye. An iron spike nearer than the hero takes the strike instead |
| Thunderclap | The wings rise with a crackle | 0.8 s | Pushes the hero 5 tiles away (out of the eye), light damage | Dash toward it or sideways (i-frames ignore the push) |
| Static Claws or Bite | The shoulder rises, or the head draws back | 0.45 s | Quick | Dash |
| Bolt Dash | It crouches; a line decal 2 tiles wide and 14 long | 0.9 s | It dashes along the line, leaving a crackling trail that explodes 0.6 s later | Stay off the trail once it has passed |
| Eye Collapse | The eye ring contracts to 2 tiles | 1.2 s | Then a shockwave ring 1.5 tiles thick expands to 12 tiles | Stand within 2 tiles (under it), or dash through the ring |
| Sky Wheel (phase 2) | It flies up into the clouds; the eye stays on the ground as a moving calm circle; lightning everywhere else | A 6 s flight | Ends with a dive into the eye's centre (a 2-tile circle fills over 1.2 s) | Follow the calm circle, staying in it but off its centre |
| Eyewall (desperation, once at 20% or less) | The eye detaches from the dragon and shrinks over 8 s while it Bolt Dashes across it | 8 s | At closure, one great strike hits everything except the 4 iron spikes' safe circles (radius 2) | Stand at an iron spike: the lightning takes the iron. Failure costs 45% of max health, not death |

- **Phases:**
  - Phase 1 (100–60%): grounded on the plateau, with an eye of radius 6.
  - Phase 2 (60–25%): Sky Wheel joins, wind lanes appear, and the eye shrinks to radius 5.
  - Phase 3 (25% and below): an eye of radius 4, and Eyewall once.
- **Arena:** a 36×28-tile plateau with 4 iron spikes (decoys, and the finale's safe spots). Low walls along the edges, and wind lanes shown by streak particles.
- **Size:** 4× the hero (about 232 px), a 12-tile wingspan and a long tail.
- **Breaks:** both storm horns (each adds 1 tile to the eye's radius for the rest of the fight) and the tail.
- **Rewards:** the Storm Heart (a lantern core: Skyrift lightning that would hit you strikes nearby enemies instead), Stormscale, and the Calm Horn (a charm: gusts push you 50% less).
- **Overlap check:** Stormroc (an existing field boss) owns "gusts push you to the edges" and "ground it with a lightning rod". Stillheart pushes the hero *away from itself*, and the player wins by staying close. The finale's iron spikes resemble Stormroc's rod, so either give Stormroc a different counter or make Stormroc Stillheart's herald, met first.

### 11.8 The Daydrake, which carried the sun (secret)
- **Element and place:** sun and eclipse, the Maw. A secret superboss at Sun's Core Rim, the sixth secret boss.
- **Unlock:** beat or spare the other seven dragons. Then, on an Eclipse Night, the coil around the sun's corpse moves.
- **Concept and lore hook (optional):** the beast that once carried the sun across the sky. It fell with the sun, and now lies coiled around the black orb, half its body burned gold and half Gloam-black.
- **Signature, hide in its shade:**
  - The orb pulses with the Maw's slow heartbeat of light. A pulse burns everything in the open.
  - The only shade is the long shadow cast by the dragon's own body (pointing away from the orb) and by the rock spires.
  - The dragon knows this, and turns and moves to deny the shade.
  - The shade is always drawn on the ground as a crisp decal.
- **The partial-body trick:** the coil is a slow background layer around the orb, and only the head, neck, forelimbs and wings animate.

| Attack | Tell | Timing | Effect | Counter |
|---|---|---|---|---|
| Noon Pulse | The orb beats 3 times (sound plus a pulse at the screen edge); the arena brightens in 3 steps; the shade decals sharpen | 1.8 s | Heavy damage to everything in light | Stand in shade |
| Shade Sweep (tail) | The tail lifts, and its shadow begins to move | 0.8 s | A 120° sweep, radius 7; the shade moves with the tail | Move with the shade, behind the sweep |
| Sunfall Dive | It climbs; a shadow appears and grows | 1.4 s | Radius 3.5 impact plus a molten ring that lingers 4 s | Read the shadow |
| Corona | It flares; a ring decal of radius 6 with one safe slice where a wing is folded | 1.2 s | Heavy | Get into the slice, or out of range |
| Sun-Swallow (grab) | The mouth glows white and the head draws back | 0.8 s | Held for 1.5 s; break free by attacking or mashing; heavy if not | Dash sideways |
| Ember Rain | It shakes; burning scales shower down | Circles (radius 1) shown 1.0 s ahead | Damage; the fallen scales stay as small light pools | Dodge. In phase 3 these pools are your only light besides the lantern |
| Zenith (desperation, once at 12% or less) | The orb and the dragon pulse in turn, so the shade flips sides on each beat | 6 beats, 1.2 s each | Heavy damage on each beat to anyone in light | Cross to the new shade each beat (about 6 tiles: run, or walk and dash) |

- **Phases:**
  - Phase 1 (100–65%): the orb pulses, and the dragon casts the shade.
  - Phase 2 (65–30%): it swallows the orb's light and becomes the light source. Now the spires cast shade pointing away from the dragon. The reference flips, but the decals keep it readable.
  - Phase 3 (30% and below): eclipse. Total darkness beyond the lantern, with the orb's heartbeat as the sound tell. The Ember Rain scales are the only other lights. Zenith at 12% or less.
- **Arena:** a ring 44 tiles across around the orb (6×6 tiles at the centre), with 6 rock spires (the Cinder Teeth). Framing camera at zoom 1.0–1.25.
- **Size:** 6× the hero (about 350 px) when rearing; the coil is about 24 tiles, mostly static.
- **Breaks:** the gold crown horns (Corona's safe slice widens) and the black wing (Sunfall Dive comes up short).
- **Rewards:** the Sun Heart (the endgame lantern core, at Sunforged rarity), Daydrake scales (the best armour set), a title, and the lore reveal of why the sun fell.

---

## 12. Fit with the current design (Inference)

- **Count:** the boss list has 45 bosses. This proposal keeps Hoarwing and adds 7, for 52. If that is too many, three of the new dragons could replace existing ideas in the same niche:
  - Stillheart for Stormroc (both are Skyrift storm fliers).
  - Slagfin for the Buried Watcher (both are Ashen Waste field bosses dragging you through sand).
  - Skerrywing for one Saltgrave field slot.
- **Order through the game:**
  - Wild drakes teach the grammar in Cinderfall Vale.
  - Fumewallow (~18) is the first dragon: no flight, a gentle signature.
  - Then Hoarwing (~22), Graftjaw (~24), Slagfin (~25) and Skerrywing (~28) across the Five Roads, in any order.
  - Wickgorge (~36) in the capital, Stillheart (~43) on the sky isles, and the Daydrake last.
  - Because the Five Roads can be played in any order, each mid-game dragon must work as someone's first dragon. Teach the flare with the wild drakes, not inside a boss.
- **No two dragons in a row:** each sits in a different region, and their story bosses (not dragons) come between them.
- **The light theme in every fight:** ice melted by your fire, gas set off by your light, wet and gust effects that shrink your light, a lantern flare that grounds fliers, fear that dims your light, a light-eater, a shade-hider. Dragons become a tour of the lantern mechanic, which keeps them on-theme without repeating each other.

---

## 13. Gaps and caveats

- **Pages not opened.** Game Maker's Toolkit's boss-design video could not be searched or watched, so its framing is not included. The Gungeon wiki and the Zelda Universe articles were rate-limited, and several wiki claims rest on search summaries. The Monster Hunter enrage numbers (speed and damage multipliers) returned 403.
- **Games with little dragon material.** No direct dragon-boss material was found for Hollow Knight, Tunic, Children of Morta or CrossCode. They have few or no dragon bosses, so they only inform the general top-down techniques. Hollow Knight's attack-selection article came back truncated.
- **Player sentiment.** It comes from Steam threads, articles that quote Reddit, and forums, not from surveys. Reddit itself was not read directly.
- **Untested numbers.** All timings, radii, health shares and fight lengths in sections 5–11 are design starting points derived from Emberdeep's movement numbers. Tune them in playtests (the "start strong and tune down" advice).
- **Name checks.** These were plain web searches on 2026-12-06, not trademark searches. Two names share an ending: Hoarwing and Skerrywing (-wing). Rename Skerrywing (for example to "Skerrytalon") if the echo bothers you. "Wickgorge" also echoes the hub name Wick's End, which suits the lamplighter theme but could confuse.
- **The fight zooms (1.25–1.5)** are not in the current `ZOOMS` array, so a boss camera mode is needed.

---

## Sources

**Boss design (general)**
- [Game Developer: Boss Battle Design and Structure (Mike Stout)](https://www.gamedeveloper.com/design/boss-battle-design-and-structure)
- [Game Developer: Boss battle design in Death's Gambit](https://www.gamedeveloper.com/design/die-die-die-boss-battle-design-in-i-death-s-gambit-i-)
- [Game Developer: Titan Souls deep dive](https://gamedeveloper.com/design/game-design-deep-dive-one-hit-kills-in-i-titan-souls-i-)
- [Game Developer: Creating cool boss fights](https://gamedeveloper.com/design/creating-cool-boss-fights)
- [Game Developer: Designing for difficulty and readability in ARPGs](https://www.gamedeveloper.com/game-platforms/designing-for-difficulty-readability-in-arpgs)
- [Game Developer: Boss design for shmups](https://gamedeveloper.com/design/video-game-boss-design-for-shmups)
- [Webiano: boss fight knowledge base](https://webiano.digital/knowledge-base/gaming/game-design/boss-fight/)

**FromSoftware**
- [Fextralife: Black Dragon Kalameet](https://darksouls.wiki.fextralife.com/Black+Dragon+Kalameet)
- [Fextralife: Darkeater Midir](https://darksouls3.wiki.fextralife.com/Darkeater+Midir)
- [Fextralife: Bayle the Dread](https://eldenring.wiki.fextralife.com/Bayle+the+Dread)
- [Fextralife: Dragonlord Placidusax](https://eldenring.wiki.fextralife.com/Dragonlord+Placidusax)
- [TwinFinite: Ringed City boss ranking](https://twinfinite.net/ps4/dark-souls-iii-the-ringed-city-boss-ranking/2/)
- [Exputer: Dragon fights have always sucked in Elden Ring](https://exputer.com/features/dragon-fights-elden-ring-always-sucked/)
- [GameGrin: I'm tired of fighting dragons in Elden Ring](https://gamegrin.com/articles/im-tired-of-fighting-dragons-in-elden-ring)
- [Steam: Elden Ring camera and lock-on threads](https://steamcommunity.com/app/1245620/discussions/0/4343240316590718994)
- [PC Gamer: bosses falling off cliffs](https://pcgamer.com/elden-ring-players-are-already-tricking-bosses-into-falling-off-cliffs)
- [Elden Ring wiki: Dragon Hearts](https://eldenring.wiki.gg/wiki/Dragon_Hearts)

**Monster Hunter**
- [Fextralife: Rathalos (World)](https://monsterhunterworld.wiki.fextralife.com/Rathalos)
- [Game Developer: Monster Hunter World, empathy and violence](https://gamedeveloper.com/design/designing-i-monster-hunter-world-i-around-the-conflict-of-empathy-and-violence)
- [GamesRadar: the making of Monster Hunter](https://www.gamesradar.com/we-were-beginners-when-it-came-to-online-games-the-making-of-monster-hunter)
- [Monster Hunter Wiki: enrage template](https://monsterhunterwiki.org/wiki/Template:EnrageDataTable)
- [Monster Hunter Wiki: Gore Magala (Wilds)](https://monsterhunterwiki.org/wiki/Gore_Magala_(MHWilds))
- [MP1st: enraged monsters guide](https://mp1st.com/news/monster-hunter-world-enraged-monsters-guide)
- [Steam: MHW earplugs](https://steamcommunity.com/app/582010/discussions/0/1649917420738858914)
- [Steam: Wilds roar spam](https://steamcommunity.com/app/2246340/discussions/0/4343239039736375240)
- [Game8: Wilds earplugs](https://game8.co/games/Monster-Hunter-Wilds/archives/498715)

**Skyrim**
- [Steam: Skyrim dragon fights](https://steamcommunity.com/app/489830/discussions/0/1629663273600730376)
- [Nexus: Custom Dragon Behavior](https://www.nexusmods.com/skyrimspecialedition/articles/2538)
- [Nexus forums: dragon landing questions](https://forums.nexusmods.com/topic/3159394-dragon-landing-questions)
- [UESP talk: Dragonrend](https://www.uesp.net/wiki/Skyrim_talk:Dragonrend)
- [UESP: Dragon](https://en.uesp.net/wiki/Skyrim:Dragon)

**Dragon's Dogma**
- [Windows Central: Dragon's Dogma 2 bestiary](https://www.windowscentral.com/gaming/dragons-dogma-2-monster-guide-and-bestiary-elemental-weaknesses-locations-tips-and-tricks-to-defeat-them)
- [GamerGuides: Drake](https://gamerguides.com/dragons-dogma-2/guide/enemies/large-enemies/Drake-enemy-guide)
- [Dragon's Dogma Wiki: Climbing](https://dragonsdogma.fandom.com/wiki/Climbing)

**Zelda**
- [GameWith: Volvagia](https://gamewith.net/zelda-ocarina-of-time/76550)
- [Zelda Wiki: Volvagia](https://zeldawiki.wiki/wiki/Volvagia)
- [ZeldaDungeon: Helmaroc King](https://www.zeldadungeon.net/wiki/Helmaroc_King)
- [ZeldaDungeon: the Zelda pattern in boss design](https://www.zeldadungeon.net/?p=178302)
- [Zelda Wiki: Gleeok](https://zeldawiki.wiki/wiki/Gleeok)
- [GameWith: Twinrova](https://gamewith.net/zelda-ocarina-of-time/76546)
- [ZeldaDungeon: Gleerok](https://www.zeldadungeon.net/wiki/Gleerok)

**Top-down and isometric indies**
- [Gungeon wiki: Dragun](https://enterthegungeon.wiki.gg/wiki/Dragun)
- [TV Tropes: Enter the Gungeon YMMV](https://tvtropes.org/pmwiki/pmwiki.php/YMMV/EnterTheGungeon)
- [Prima Games: Bone Hydra](https://primagames.com/gaming/hades-boss-guide-lernaean-bone-hydra)
- [nex-3: Hades II has a legibility problem](https://nex-3.com/blog/hades-ii-has-a-legibility-problem/)
- [Steam: Hades II attack radius](https://steamcommunity.com/app/1145350/discussions/0/591769824782233841)
- [Stevivor: Acid Nerve on Death's Door](https://stevivor.com/features/interviews/acid-nerve-talks-deaths-door-interview/)
- [Byteside: Acid Nerve on Death's Door](https://byteside.com/2021/08/deaths-door-developer-acid-nerve-on-how-it-made-its-sword-wielding-crow-game)
- [speedrun.com: Furi player damage and boss health](https://www.speedrun.com/furi/guide/39mfd)
- [NME: Eldest Souls review](https://www.nme.com/reviews/eldest-souls-review-3005819)
- [CrossCode Wiki: Tactical Strategies](https://crosscode.fandom.com/wiki/Tactical_Strategies)

**Camera, shadows and readability in top-down**
- [Godot forum: falling enemy with a landing shadow](https://forum.godotengine.org/t/falling-enemy/17499)
- [gamineai: cast shadows vs telegraph clarity in top-down boss rooms](https://gamineai.com/blog/cast-shadow-noise-vs-telegraph-clarity-top-down-boss-rooms-lighting-sanity-pass-2026)
- [No Rest for the Wicked forum: boss camera](https://forum.norestforthewicked.com/t/camera-volitility-on-double-boss-fights/16988)
- [Blizzard forum: Diablo 4 world boss zoom](https://us.forums.blizzard.com/en/d4/t/world-boss-fights-does-not-zoom-out/214915)
- [itch.io: auto zoom for boss fights](https://itch.io/t/3358381/auto-zoom-in-for-boss-fights)

**Animation**
- [Game Developer: Blightbound animation toolchain](https://www.gamedeveloper.com/programming/finding-a-suitable-toolchain-for-animating-blightbound-s-2d-characters)
- [Esoteric Software: Spine demos](https://en.esotericsoftware.com/spine-demos)

**Earlier Emberdeep notes and project files**
- `research_notes/Emberdeep open world and combat/fighting_animation_effects.md` (bones versus frames, decals, boss phase grammar, Children of Morta)
- `research_notes/Emberdeep open world and combat/movement_combat_feel.md` (trauma model, slam timing)
- `research_notes/Emberdeep open world and combat/monsters_bosses.md`
- `games/emberdeep/design/open_world_brainstorm.md`
- `games/emberdeep/godot/hero.gd`, `main.gd`, `combat.gd`, `project.godot`
