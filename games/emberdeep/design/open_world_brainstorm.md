Brainstorm by Claude, 2026-12-06

# Emberdeep, the Ashen World: open-world brainstorm

This is a design doc, with no code. It builds on the report *Emberdeep open world and combat*, its research notes, the real continent from `world/continent.py` (seed 7, 2,048 tiles) and the content the browser game already has. Every place name comes from the generated map. Other names are original proposals and still need a final clash check before use.

**Kept from the browser game:**

- **Hero and light:** the hero is a Torch-bearer. The torch burns down, fires refill it, and the darker it is when a foe falls, the better the loot (Bright, Dim, Dark, Pitch black).
- **Allies:** Cinder the ember spirit; Pip Ashwick, Sister Ione and the six other companions already drawn; the 17 pets with their four rarities and the Radiant form.
- **Gear and skills:** the item rarities Common, Magic, Rare, Unique, Set and Sunforged; the six weapon elements; the Blade and Ember skill paths, with Ember as the skill resource.
- **Foes:** the Gloam Warden, Old Gnasher, the Grave Knight and the Hollow Mourner.

| At a glance | Count |
|---|---|
| Regions | 10 land regions plus the Ashen Sea |
| Places on the map | 190: 52 beacons, 44 lairs, 34 shrines, 15 dungeons, 5 crypts, 6 castles, 6 ports, 2 cities, 4 towns, 9 villages, 10 landmarks, 1 lighthouse, the Homestead, the start |
| Walk across the mainland | 6–9 minutes (report) |
| Interiors | 6 great keeps, 20 named dungeons and crypts, 44 lair-dens, 34 shrine rooms |
| Companions | 11 (8 existing, 3 new) |
| Pets | 17 existing + 18 new, plus Cinder |
| Mounts and boats | 9 |
| Monster families | 14 families, 65 variants |
| Bosses | 45 |

---

## 1. What we take from the great open worlds

The owner pointed at four worlds: Skyrim, Elden Ring, Fallout and Red Dead Redemption 2. We take *why* they work, translate it to a 2D top-down screen, and copy nothing: no characters, names, places, creatures, story or signature terms.

| Great-world idea | What makes it work | Emberdeep feature | Where it shows most |
|---|---|---|---|
| **Skyrim:** a ruin over every hill | Something to enter every few minutes, each with a short story and a chest at the end | The 44 lairs become small named dens (3–6 rooms), each with a last-light note and an end chest; the 34 shrines become one-room puzzle chambers (section 11) | Every region; each mainland region has 5 dens and 4 shrines |
| Skyrim: holds with politics | Each city has a ruler and a quarrel you can tip | Each hub has a ruler and a local quarrel with a real choice (section 7) | Gallowsport (Harbour Council vs the Free Tide), Emberhold (forge clans) |
| Skyrim: repeatable side jobs | There is always work, and it sends you to new places | The **Smoke Board**: jobs built from templates and real place names (clear a den, escort a caravan, find a lost lamplighter) | Every hub |
| Skyrim: daily routines | Towns breathe | 2–4 schedule states per NPC, and a lamplighter's round at dusk | Wick's End first |
| Skyrim: guilds you rise in | Belonging and rank | Five joinable factions with 4 ranks, a hall upgrade and a unique reward each | Bell Order, Free Tide, Thornwardens, Lamplighters' Guild, the Hush |
| Skyrim: landmark silhouettes | You navigate by shape | One tall silhouette per region, drawn off the top of the screen with light or smoke | The Mother Thorn, Calder's Lighthouse beam, Emberhold's forge smoke |
| **Elden Ring:** castles that are worlds in themselves | Long, layered, many routes, shortcuts, several bosses | The six castles become **great keeps**: an outer approach, 2–3 wings, shortcuts, a rest fire inside, a keep lord (section 11) | Thornwall Keep, Saltgrave Fort, Rimecrown Keep, Kingsgate, Ashwall, the Sunken Palace |
| Elden Ring: small dungeons everywhere | Quick optional dives | Dens, crypts, mines and sea caves, plus the Underdeep layer below each region | Every region |
| Elden Ring: roaming field bosses | The open world itself is dangerous | 10 field bosses that walk routes, many only at night | Old Grudgeboar, the Wading Hunger, the Avalanche Rider |
| Elden Ring: see it, then reach it | Curiosity is the quest marker | Landmarks project upward; the map inks only what you have seen | The Maw's glow, the Broken Sky Bridge |
| Elden Ring: secrets and little hand-holding | Discovery belongs to the player | No markers by default; rumours give directions in words; false walls show only under a Crystal Lantern's blue light | Everywhere |
| Elden Ring: awe bosses | Size and spectacle | A few screen-filling fights: the Heartwood Tyrant *is* the tree; Old Blackwake rises under your ship | Thornreach, Ashen Sea, the Maw |
| **Fallout:** environmental storytelling | Ruins explain themselves | Every interior has a "last light": a cold lantern, a short note and a skeleton posed by what happened | All dens and crypts |
| Fallout: settlements you build and defend | Ownership | The Homestead, outposts at lit beacons, and cleared keeps; Hearth Sieges only while you are there (section 8) | Cinderfall Vale first |
| Fallout: factions with real choices | Your choice changes the map | Hub quarrels and companion quests that flip towns, prices and endings | Gallowsport, Last Bell |
| Fallout: strange places with a twist | Memorable oddities | One odd place per region (section 11) | The Dry Wreck, the Smiling Farm |
| **Red Dead Redemption 2:** a living ecology | Animals live their own lives | Wildlife with predators, prey and scavengers; herds flee the Gloam; hunting renders fat into lamp oil (section 12) | Hollowpeak, Cinderfall Vale |
| RDR2: road encounters | Travel is a story | 14 road-encounter types, with a cap on how often they happen | The King's Road and the Crown Way |
| RDR2: a camp that is a family | People you come home to | The Homestead is the companions' camp: chores, a fire at night, quarrels, birthdays, camp errands | The Homestead |
| RDR2: weather and day/night change places | Same place, new mood | Rain, fog, ash and storms change light radius, spawns and what NPCs do | Lanternmoss in rain, Last Bell at dusk |
| RDR2: honour and towns that react | Your deeds follow you | **Hearthright** (personal standing), town **Standing** and bounties; window glow shows how a town sees you | All hubs |

---

## 2. The world's story in brief

**The Sunfall.** Long ago the sun fell. It struck the middle of the old kingdom and punched the crater now called the Maw. Its light broke into embers that sank into the land.

**Why the world is dark.** The fall threw up an ash veil that never settled. By day the sky is a low amber glow lit faintly from below by the Maw. People call it Ember-day. By night the sky is black.

The Gloam is the fallen sun's shadow. The sun hung in an empty sky and never had a shadow. Once it lay in the ground, its shadow spilled out of the crater and kept spreading. The Gloam is cold and patient. It eats light, warmth and memory. Where it pools, people's inner flame goes out and they become the Guttered. It is not angry: it wants everything to be still. A cult called the Hush agrees with it.

**Why the world is still alive.** The sun's embers are still in the ground. They burn in the lava of the Ashen Waste, the glow-fungus of the Thornreach, the fireflies over Cinderfall Vale and every town hearth. Life gathers around them like moths. The world is dark overall and bright in pockets, and every pocket of light has something living in it.

**Who you are.** You are a Torch-bearer, one of the few people whose inner flame can carry sun-fire without burning out. Cinder, a small ember spirit, bonds to you early and lives in your lantern.

**Your goal.** Every great hearth once burned around a **Sunshard**, a piece of the fallen sun. Wick's End called its shard the Heartstone. The Gloam Warden carried the Heartstone down into the Emberdeep, the old ember mine under the Vale. The browser game is that first descent.

- **Act 1, the Heartstone:** bring it back up. Wick's End's hearth relights, and the stone hums toward the other shards.
- **Act 2, the Five Roads:** the King's Road rings the five spoke regions. Each region boss has taken or smothered a Sunshard. Play them in any order.
- **Act 3, the Crown Way:** once three great hearths burn, Last Bell's gates open. The Regent of Ash let the Gloam into the capital, and her sworn knight Morrow duels you three times.
- **Act 4, Sea and Sky:** relit lights open sea lanes to the Sunken Isles and the Skyrift Isles, where the last shards lie.
- **Act 5, the Maw:** carry all the light down the Spiral Stair to the Heart of the Gloam.

**Three endings.** The Ember King ending already exists for Morrow.

- **Dawn:** return every shard and lift the sun. Real daylight returns, but the embers in the ground go cold. Lava, glow-fungus and hearth magic fade, and Torch-bearers become ordinary people.
- **The Ember King:** take the Heart's fire into yourself and rule from Last Bell as a living sun. The land is bright only near you. Morrow kneels.
- **Many Hearths:** break the Heart and give a shard to every town. There is no sun, but no town is ever dark again. The Gloam stays, held back by people who keep their fires.

### How light changes the world

| Layer | What you do | What the world does |
|---|---|---|
| Your lantern | Fill oil, choose a lantern, bring a light-bearer pet | Sets your circle of sight. Shades burn at its edge, and loot is richer outside it |
| A beacon (52) | Carry flame and oil to it and light it | Pushes the Gloam back about 40 tiles, inks the terrain on your map (no icon dumps) and recolours the land. Wildlife returns and it becomes a rest fire. Beacons are not teleporters |
| A shrine (34) | Follow its cold blue glow and solve its room | Gives a light or health upgrade: lantern radius, oil capacity, Ember or max health |
| Region Dawn | Return the region's Sunshard and light 4 of its 6 beacons | The region floods with colour. The hub grows a tier and gains fast travel, Gloam Tides strike less often and the music gains instruments |
| The sky | Each Region Dawn | The ash veil thins a step. The world's darkest light rises from about 5% to about 25% by the end, so the late game is visibly brighter |

The catch is that light costs loot. The thick patches in the generator's gloam layer never lift. These **Gloam pools** stay pitch black after Region Dawn and keep the best drops, so lighting the world never removes the reason to step into the dark. The light colour language is fixed everywhere: warm means safety, cold blue means a shrine or secret, and sickly violet-green means Gloam danger.

---

## 3. Regions

Levels come from the generator, and the danger layer rises from each hub outward and toward the Maw. Each mainland region has 6 beacons, 5 lairs (named below as dens) and 4 shrines. Each isle group has 2 beacons, 2 lairs and 1 shrine. Every region gets one dark hue and one glow hue so no two look alike.

### Cinderfall Vale (levels 1–10, the south)
- **Look:** dusk meadows, birch groves and still lakes, moss-black under amber fireflies. A thin band of old sunset stays on the southern horizon, the only place where the sky still remembers dawn. Scarecrows and stopped windmills give it a harvest-time sorrow.
- **Hazards:** weak Gloam and plenty of light, to teach the torch, oil and the light gamble. Gloam pools sit in hollows.
- **Traversal:** roads, fords, and the Lampback Pony from Coldbrook.
- **Lives here:** Cave Rats, Gloom Bats, Shades, Crypt Skeletons, Thistle Hogs, Strawhusks, Wickmoths, Guttered villagers, Mossback Tortoises and Duskhares; dusk deer and crows.
- **Hub:** Wick's End, the lamplighters' town, around the Heartstone hearth. Villages: Ashford Mill (taken by the Unlit Miller) and Coldbrook. The Homestead lies west of town.
- **Sites:** the Emberdeep (Act 1), the Rat Warrens, Old Barrow, Thornwall Keep (oil-hoarding bandits) and Old Watchfire, a house-sized stone brazier at the border.
- **Dens:** Crowfoot Barrow, Fennick's Cellar, the Weeping Culvert, Tallow Pit and Gloamsprout Hollow.
- **Boss:** the Gloam Warden, in the Emberdeep.
- **Secret:** light all six Vale beacons in one night with Maren's Last Lamp, then rest at Old Watchfire. A stair opens to the First Torch-bearer's tomb.

### The Mirewood (10–30, south-west)
- **Look:** a drowned forest of olive-black water and hanging moss, with Lanternmoss's paper lanterns strung over the channels. You hear dripping, frogs and a bell somewhere under the water.
- **Hazards:**
  - Bog slows you to about 80%, and damp burns your oil faster.
  - Swamp gas ignites near your torch, so your own light is the danger.
  - Rain shrinks light.
- **Traversal:** stilt walkways, wading, punt-boats and the Stiltstrider.
- **Lives here:** Bogwicks, Mire-Guttered, Leechmongers, Lampsnuffers, Drowned Choirs, Croakwitches, Peat Golems and Sludge Eels.
- **Hub:** Lanternmoss, a stilt town around a Bell Order chapel. Village: Reedwick.
- **Sites:** the Drowned Bell (a sunken Bell Order tower), Rotfen Hollow, the Sunken Chapel, Witchroot (a giant root arch at the border) and the Bog Witch's Hut (Old Nan Greel).
- **Dens:** the Leech Kilns, Heron's Drown, Maud's Larder, Croakwitch Pool and Mudlight Cave.
- **Boss:** the Sunken Matron, at Witchroot.
- **Secret:** the Sunken Chapel's broken organ plays four notes. Ring them on the Drowned Bell's bells to drain a flooded chamber that holds a lantern that burns underwater.

### Saltgrave Coast (10–30, west)
- **Look:** black sea cliffs, white surf and wrecks on the beaches. The dark is slate blue, swept by white-gold lighthouse beams. Gulls and creaking rope.
- **Hazards:** tides flood beaches and sea caves. Sea fog rolls in, and black fog covers the water outside the beams.
- **Traversal:** boats, tide-walking at low water, and rope bridges between cliff shelves. This region has the most terraces.
- **Lives here:** Barnacle Brutes, Gullshades, Salt-Bone Deckhands, Lure-Lantern Anglers, Kelp Stranglers, Bilge Rat Tides and Stormglass Spirits.
- **Hub:** Gallowsport, a port city with gallows on the harbour wall. Harbour-masters and Free Tide smugglers share its taverns. Nearby: Smugglers' Cove, Brinehold and Calder's Lighthouse.
- **Sites:** Wreck Graveyard, the Saltgrave Sea Caves and Saltgrave Fort (Commodore Vey).
- **Dens:** Gull Cliff Caves, the Bilgeworks, Barnacle Stair, Hangman's Hollow and the Kelp Throat.
- **Boss:** the Drowned Beacon, Calder's Lighthouse taken by the Gloam.
- **Secret:** at the lowest tide on an Eclipse Night, the biggest hull in Wreck Graveyard rights itself. It is the old king's last ship, and it sails you to the Sunken Isles early.

### Hollowpeak (10–30, north)
- **Look:** snow mountains, pine valleys and frozen lakes. The dark is indigo under a cyan aurora, and forge-orange leaks from cracks in the peaks.
- **Hazards:** away from heat, cold drains your oil and slows you. Avalanche lanes, thin ice, and lava forges inside the peaks.
- **Traversal:** ice slides, wind lanes, the Chain Bridge, ramps between terraces, and the Ridgeram.
- **Lives here:** Sleetfangs, Frostbitten Pilgrims, Icicle Bats, Avalanche Rams, Hoarfrost Wisps, Anvil Golems, Slag Imps, Cinder Ticks and Forge Cantors.
- **Hub:** Emberhold, a city built around a great forge-hearth. It is home to the Ironsong clan, Brakka and his daughter Tova. Village: Coldhearth, whose hearth froze.
- **Sites:** the Sunken Forges, the Ice Caves, Rimecrown Keep, Frostfang Pass and the Chain Bridge.
- **Dens:** Sleetfang Den, the Slag Chimneys, Old Ironsong Mine, Pilgrim's Ice and the Ram's Shelf.
- **Boss:** the Frozen Bellwarden, at Frostfang Pass.
- **Secret:** bring a Forge Salamander pet to Coldhearth's frozen hearth. It thaws over a sealed forge that holds the first Sunforged lantern recipe.

### The Ashen Waste (10–30, north-east)
- **Look:** grey ash dunes, black glass and lava fissures glowing like a kiln. It is charcoal under orange, the one region where the ground lights itself.
- **Hazards:**
  - The light rule flips: fissures give light but burn you.
  - Ash storms shrink sight to a few tiles.
  - Glass Scorpions reflect your light back at you as a beam.
- **Traversal:** slag bridges and leap points over fissures, dune slides, caravan routes, and the Glassback.
- **Lives here:** Siftmaws, Cinderjackals, Glass Scorpions, Dune Mummers, Mirage Shades, Ember Vultures, Sunbaked Husks and Kiln Bulls.
- **Hub:** Glasshaven, a caravan town of glassblowers. Its black-glass walls catch the lava light, so it is the brightest town on the map at night. Ashka and Sahra live here. Nearby: Dustwell and Saltglass Port.
- **Sites:** Solace, the Buried City, the Cinder Pits and the Glass Dunes.
- **Dens:** the Siftmaw Coils, Jackal Kiln, Vulture Rock, the Old Glass Mine and the Mummers' Ring.
- **Boss:** the Last Sun-Priest, in Solace.
- **Secret:** a lava pulse marks the hour of the Sunfall each night. Stand on Solace's sundial at that moment and it sinks into an observatory holding a star chart of the Storm Eye.

### The Thornreach (10–30, east)
- **Look:** deep thorn forest under a closed canopy. It is teal-black, lit by fireflies and glowing fungus, with thorn walls twice the hero's height.
- **Hazards:** bramble walls burn only with your light, but every wall you burn costs the Thornwardens' trust. The canopy hides threats overhead, and spore clouds briefly blur your controls.
- **Traversal:** burnt paths, beast trails, and the Thorn Elk, which pushes through brambles without fire.
- **Lives here:** Briar Hounds, Thornmaidens, Rootmenders, Gloom Owls and Thorn-Stags.
- **Hub:** Briarhome, a druid town inside a ring of living thorn, where only glass lanterns are allowed. Nearby: Mossgate, Huntsman's Lodge and Thornmouth Port.
- **Sites:** the Mother Thorn (border and story arena), Hollow Oak Den and Thornmaw Burrows.
- **Dens:** Hound Hollow, the Owl Gallows, Woodcutter's Rest, Rootmender Grove and the Spore Cellars.
- **Boss:** the Heartwood Tyrant, at the Mother Thorn.
- **Secret:** Huntsman's Lodge has an empty plaque labelled "the Pale Elk". Its rumour trail leads to a white Thorn Elk that appears only in forest you have lit.

### The Hollow Capital (30–40, the inner ring)
- **Look:** fallen towers, dead gardens and crypt fields. The street lamps burn with Gloam fire, so the "lit" streets glow sick green-violet, while a few windows still hold real candles. There are bells everywhere, mostly silent.
- **Hazards:** Gloam lamps make the ground around them hostile, so you snuff them and relight them with your flame to make safe paths. Rooftops collapse, and curfew bells call patrols.
- **Traversal:** vertical ruins, rooftops, ledge drops and sewers.
- **Lives here:** Plague Lamplighters, Rooftop Guttered, Gloam Sentinels, the Unlit, Candle Saints, Coffer Mimics, Eave Gargoyles and Grave Hounds.
- **Hub:** Last Bell, relit district by district, and the mother house of the Bell Order. Village: Greyfield, which feeds the city.
- **Sites:**
  - The Great Library (at the border).
  - The Sunken Palace, Kingsgate Castle and Ashwall Castle.
  - The Catacombs, Gravewatch and the Sorrowmere Crypts.
- **Dens:** the Bellringer's Loft, Debtors' Strongroom, the Gargoyle Eaves, the Drowned Archive and Lamplighters' Ossuary.
- **Boss:** the Regent of Ash, in the Sunken Palace.
- **Secret:** relight every street lamp in Last Bell with true flame, and the Moth Court gathers on the palace roof the next night.

### The Skyrift Isles (40–45, off the north-east)
- **Look:** storm-wracked sea stacks and broken stone bridges. Storm grey, lit by white lightning and pale-gold storm-fire on the iron spikes.
- **Hazards:** gusts push you off edges. Lightning strikes the tallest metal near you, which may be your lantern pole.
- **Traversal:** gliding between stacks on updrafts with the Stormkite, rope lifts and wind lanes.
- **Lives here:** Gale Kites, Starveil Shades, Wind Monks, Islet Mimics and the Gilded Fallen.
- **Hub:** Stormwatch, a tower town of storm-watchers, with ships moored in a crater harbour.
- **Sites:** the Broken Sky Bridge (a snapped span still pointing at the mainland) and the Storm Eye.
- **Dens:** Kite Roost and the Monk's Cell.
- **Boss:** the Moonless Choirmaster, in the Storm Eye.
- **Secret:** on the one calm night of each in-game week, with both isle beacons lit, the bridge's missing span appears as light. The Lightless Knight waits at the far end.

### The Sunken Isles (35–45, off the south-west)
- **Look:** roofs and bell towers standing in shallow water, mangroves and bone-white coral. The water is teal-black, lit from below by drowned lanterns that still glow pearl-gold.
- **Hazards:** tides cut paths between islets, black fog rings the isles, and deep water is everywhere.
- **Traversal:** ship only, then a skiff and tide-walking.
- **Lives here:** drowned variants of the coast and swamp families.
- **Hub:** Drowned Harbor, a port built on the roofs of a drowned town, with salvage divers and a pearl market. Hesper Tidewell lives here.
- **Sites:** the Tide Temple.
- **Dens:** Pearl Divers' Grotto and the Eel Nest.
- **Boss:** the Ebb Queen.
- **Secret:** at a spring low tide, the drowned town surfaces for ten minutes, and ghost merchants sell goods from before the Sunfall.

### The Maw (45–50, the centre)
- **Look:** a ring of cliffs around an ash floor veined with lava, and at the bottom the sun's corpse, a black orb with a slow heartbeat of light. Near-black violet; the only warm light is yours.
- **Hazards:** total darkness beyond your lantern. Your light shrinks the deeper you go, and the only rest fires are ones you build.
- **Traversal:** nothing new, only mastery. The Spiral Stair winds down around the orb.
- **Lives here:** Gloam Heartlings, Duskling Splitters, the Unbroken Dark and Echo Remnants (one-attack echoes of the story bosses).
- **Hub:** none. You build the Last Camp at Sun's Core Rim.
- **Sites:** Sun's Core Rim and the Spiral Stair.
- **Dens:** the Heartling Pits, the Echo Caves, Ash Chimney, the Unbroken Halls and the Cinder Teeth.
- **Boss:** the Heart of the Gloam.
- **Secret:** the three world bosses each drop a crown fragment. Forge them at the Last Camp to open the Gloam-Crowned Trio's arena.

### The Ashen Sea
The sea covers 44% of the map. Black fog lies outside lighthouse beams, so ships hop from beam to beam. The 14 islets hold castaways, wrecks and odd finds. Bottles with letters wash ashore, and lifeboat survivors move into your towns once you rescue them. Old Blackwake hunts ships that leave the light.

---

## 4. Player characters

### Character creation
- **Look:** two body builds, then palettes for skin, hair and eyes, a hairstyle, and a mark or scar.
- **Flame colour:** amber, gold, copper, rose or white. It tints your lantern and your skill effects. The options stay warm on purpose, so your light never reads as a shrine (blue) or as the Gloam (violet-green).
- **Lantern cage:** choose a style. The lantern is always visible on your sprite.
- **Origin:** gives you a home town that knows you, a starting trinket and one companion who reacts to your past.

| Origin | Known in | Starting trinket | Who reacts |
|---|---|---|---|
| Lamplighter's Orphan | Wick's End | A thrifty tin lantern (torch burns 10% slower) | Pip |
| Shipwrecked Deckhand | Gallowsport | A boat hook; your first voyage is free | Kestrel |
| Lapsed Bell-ringer | Lanternmoss | A hand bell that scares Shades away once per rest | Ione |
| Ash-Mine Runaway | Emberhold | A pick that shows ore veins | Tova |
| Caravan Child | Glasshaven | A water skin that cools burns | Ashka |

### Starting paths (soft classes)
A path is a starting kit and two unlocked skills. Any skill can be learned later. Your title still comes from how you spend points, as it does in the browser game.

| Path | Kit | Opening skills | Title if you stay with it |
|---|---|---|---|
| Sellsword | Sword, chain mail, tin lantern | Cleave, Charge | Sellsword |
| Emberkin | Lantern-staff, leather jerkin | Firebolt, Flame Wave | Emberkin |
| Flameblade | Sword, jerkin, brass lantern | Charge, Firebolt | Flameblade |
| Lampwright | Mace, jerkin, crystal lantern | Beam, Ward Lamp | Lampwright |
| Nightwick | Dagger, jerkin, a shuttered lantern | Shadowstep, Snuff | Nightwick |
| Torch-bearer | Nothing extra; for experts | None | Torch-bearer |

### Skill families
The hotbar holds Attack, Dash, three skills and one Ultimate. Skills spend Ember, which you build by landing hits. Each active skill keeps the browser game's two upgrade choices.

- **Blade (steel and grit):** Cleave, Charge, Keen Edge and Iron Will, as now. Adds **Riposte**, a short parry window that opens a counter, and **Sunder**, which breaks armour bars. Ultimate: **Last Stand**, five seconds where hits cannot stagger you.
- **Ember (fire and light):** Firebolt, Flame Wave, Kindled and Hearthblood, as now. Adds **Pyre**, which plants a burning brand that works as a light source and a hazard. Ultimate: **Sunfall**, which calls a falling ember onto a marked circle.
- **Lantern (new):** **Beam**, a held cone of light that burns Shades and reveals Dusk-Veiled foes. **Flare**, which costs oil and scatters swarms, Hungerhaze and Ash Moths. **Ward Lamp**, a lamp that Gloam-spawn cannot enter for 6 s. Ultimate: **Dawnbreak**, three seconds of full daylight on screen.
- **Dusk (new, risky):** **Shadowstep**, a blink to any dark tile. **Snuff**, which puts out your own light so foes lose you and loot rises. **Umbral Cut**, which does more damage the darker you are. Ultimate: **Eclipse**: for five seconds every light goes out, you see foes and they do not see you.

### How weapons change your moves
Timings follow the report's 50 ms grid: sword about 400 ms, spear about 550 ms, heavy weapons about 800 ms. A dash cancels any recovery.

| Weapon | Light chain | Charged attack | Dash attack | How skills change |
|---|---|---|---|---|
| Sword | 3 quick slashes | Thrust that pierces two foes | Slash through | The baseline |
| Axe | 2 heavy chops | Overhead split that cracks a line in the ground | Spinning chop | Cleave hits twice and causes bleeding |
| Dagger | 4 fast cuts, extra crit | Backstab lunge, a sure crit from behind | Pass-through cut | Charge becomes a short blink |
| Mace | 2 slow blows, big knockback | Ground slam ring that stuns | Shoulder barge | Cleave becomes a ground-pound |
| Spear (new) | Long-reach thrusts | Throw that pins the target | Pole-jump that clears narrow fissures and gaps | Charge becomes a long lunge |
| Greatblade (new) | 2 wide sweeps; heavy swings cannot be staggered | 270° arc | Leaping chop | Cleave covers more ground but recovers slower |
| Lantern-staff (new) | Swings with the lit head; +10% light radius | Beam burst | Flare dash | Ember skills cost 15% less |

The six weapon elements carry over unchanged: Fire, Frost, Storm, Venom, Shadow and Radiant, each with its charged strike (Flame Burst, Frost Nova, Thunderclap, Toxic Cloud, Soul Rend and Sunburst).

### Progression
- **Levels:** 1–50, matching the generator's danger layer. Each level gives one skill point. Story bosses give one more each.
- **Shrines:** the 34 shrines give light and health upgrades instead of skill points, so exploration grows your lantern and health.
- **Respec:** cheap, at any hearth.
- **Gear:**
  - Item level comes from the danger level where the item drops.
  - The six rarities stay. Sunforged drops only in the Maw, from world bosses, and from Coldhearth's recipe.
  - Head, body, weapon, cloak and lantern show on your sprite. Rings and amulets do not.
- **Looks:** salvaging an item unlocks its look for free transmog at any hearth. Dyes and palette swaps add variety, and boss kills leave **scars of light**, cosmetic glowing marks on your sprite.
- **Death:** you wake at the last fire you rested by, as now. Your lantern stays where you fell, dimming slowly, and you pick it up to recover the Ember you dropped.

---

## 5. Companions

You can take up to two companions and one pet into the field. Cinder rides in your lantern and does not use a slot. All eight existing companions stay; three new ones fill the sea, the capital and a darker story.

| Companion | Role | Personality and values | How you recruit them | Signature skill |
|---|---|---|---|---|
| Pip Ashwick | Tinkerer, support | Cheerful and nosy, and talks too much when scared. Loves fixing things and hates waste | Wick's End, Act 1. He is Maren's grandson, and in the Emberdeep he waits in the flooded grotto | Lantern Turret: drops a turret that burns foes and lights the area; he also lobs bombs |
| Sister Ione | Healer | Gentle and stubborn, she keeps a list of every dead person she has prayed for. Disapproves of killing anyone who surrenders | Lanternmoss, Act 2: a Bell Order nun lost in the swamp (in the Emberdeep, she prays in the crypt) | Sanctuary: a ring of light that heals, cleanses and slows monsters |
| Kestrel | Archer, rogue | Dry and quick, slow to trust. Hates cages and debts | Gallowsport, Act 2: a Free Tide deserter hiding from her old crew | Volley: marks foes for critical hits; she also picks secret locks |
| Tova Ironsong | Tank | Loud and proud, ashamed of her clan's past. Values keeping your word | Emberhold, Act 2: Brakka's daughter | Shield Wall: pulls foes to her and blocks |
| Ashka Dunewind | Spear fighter | Restless, funny and reckless. Loves the road and the people on it | Glasshaven, Act 2: Sahra's niece | Whirlwind: a spinning dash through a line of foes |
| Briar | Shapeshifter | Shy with people, fierce in the wild. Distrusts fire, yours included | Briarhome, Act 3: a young Thornwarden who joins once the Thornwardens trust you | Thorn Bear: becomes a thorn bear for 10 seconds |
| Old Nan Greel (secret) | Curse-caster | Rude, funny and far older than she looks. Values a bargain kept | The Bog Witch's Hut: bring her the three things her riddles ask for | Hex: foes take more damage and drop more gold |
| Morrow (secret) | Dark knight | Silent and formal, bound by oath to the Ember Crown | Spare him in all three duels, or take the Ember King ending | Oathblade: a huge sweeping strike that drains life |
| **Odo Calder** (new) | Light-bearer, ranged | Old and kind, half-deaf from the foghorn, and talks to the sea. Values duty | Calder's Lighthouse, after the Drowned Beacon falls. While he travels with you the lighthouse is dark, until you install a new keeper (any rescued townsperson) | Beam Sweep: swings a lens beam that burns Shades and reveals hidden foes |
| **Hollis Vane** (new) | Controller, caster | Precise, nervous and guilty. Values the truth, even when it hurts him | The Great Library, Act 3: defend him while he saves the last shelves from Plague Lamplighters | Still Hour: a ring where time slows for foes and their arrows hang in the air |
| **Hesper Tidewell** (new) | Scout, assassin | Warm and reckless, and never sleeps. The Gloam is slowly taking her, and she jokes about it | Drowned Harbor, Act 4: she pulls your crew out of the water and asks to see the Maw before she is gone | Undertow: steps through shadow to a foe behind you, leaving a pool that slows |

### Personal quests
Each quest upgrades the companion's skill, gives you a passive, and decides their fate.

- **Pip, "Maren's Road":** follow his grandmother's lamp-marks to the beacon where the Gloam took her, and let Pip light it. His turret then reveals hidden things, and you get +10% oil. Pip becomes Wick's End's lamplighter, which puts lamp lines on every Vale road, or he stays with you.
- **Ione, "The Drowned Bell":** her old abbess, now Sister Knell, rings the sunken bell for the Gloam. Silence it forever, or ring it once to send the Mirewood's dead home: the Drowned Choirs vanish, but Ione loses faith in her Order. She gains Knell, a toll that stuns Shades.
- **Kestrel, "No Colours":** Commodore Vey sold refugees to the dark. Hang him in Gallowsport (the law is kept, and the Free Tide hates you), or let Kestrel take his ship (she leads the Free Tide, and dark passages get cheaper).
- **Tova, "The Cold Forge":** the Ironsong founder became the Smith Who Forged the Dark. Reopen the Sunken Forges (Emberhold grows and Sunforged crafting opens), or seal them forever (Tova's Shield Wall gains a reflect).
- **Ashka, "Sahra's Last Caravan":** find the lost caravan in Solace. Save Sahra, or save her foals, which become the Glassback line at Ashka's stable.
- **Briar, "Root and Flame":** burn the Heartwood Tyrant with you, or bind it with roots in a slower fight that saves the old forest. Briar becomes the youngest elder or an exile who stays with you, and learns a Thorn Elk form.
- **Nan, "Nan's Debt":** Nan once let the Gloam into the Mirewood to save Lanternmoss from a flood, and now it has come to collect. She pays with her life, or you pay with 10% of your maximum light forever, and her Hex spreads to nearby foes.
- **Morrow, "The Oath Unbroken":** spared three times, he asks you to take the Ember Crown from the Regent and hide it, or to wear it yourself (the Ember King).
- **Odo, "Beyond the Beams":** his lost daughter's log washes up in a bottle and leads to Drowned Harbor. She is alive, and she is a Hush cultist. His beam learns to heal.
- **Hollis, "The Sealing Decree":** he wrote the order that shut Wick Row out of Last Bell. Read the original aloud in the square (Wick Row forgives him and prices fall), or burn it (Hollis hardens).
- **Hesper, "The Dimming":** a Gloam pearl in her chest has kept her alive since she drowned. Your dark choices and nights in Gloam pools move her closer to the Gloam. She is saved (the Bell Order cuts the pearl out), lost (she walks into the sea) or turned (she waits in the Maw as an optional boss).

### Companion rules
- **AI must-haves:**
  - Soft collision, so companions never body-block you, and an automatic step-aside in doorways.
  - A teleport to you when stuck or off-screen.
  - Companions never trigger traps.
  - Catch-up levelling for companions left on the bench.
- **Command wheel:** Follow, Hold, Focus my target, Guard my light, Fall back.
- **Lantern-bearer:** one companion can carry the party light. If they fall, everyone's sight shrinks.
- **Ember-bound:** a fallen companion's spark flies back to you, and they relight at the nearest hearth. There is no permadeath unless you choose hardcore.
- **Opinions:** each companion holds two or three values and shows small pixel emotes when you keep or break them. Their stories progress through friendship, and romance is an optional branch.
- **Hire-wicks:** cheap, nameless sellswords from any tavern fill empty slots.

---

## 6. Pets and mounts

### Pet roles
Every pet has one field role, plus job stars for base work.

- **Fighter:** attacks, guards or stuns.
- **Gatherer:** vacuums gold and materials from the whole screen, including kills off-screen, or runs errands.
- **Scout:** warns of ambushes, finds secrets and hidden caches.
- **Light-bearer:** widens your light, resists its being drained, or lights water and storms.

The existing 17 fit these roles:

- **Fighters:** Cave Toad, Ember Fox, Batling, Shadow Cat, Mini Golem, Crystal Beetle, the five Dragonlings, Gloamling and Phoenix Chick.
- **Gatherers:** Rat Pup and Grave Hound.
- **Light-bearers:** Glow Moth and Will-o-Wisp.
- **Scouts:** none yet; the new pets add them.

### New pets by region (18)

| Pet | Region | Role | How you get it | What it does |
|---|---|---|---|---|
| Hearth Cricket | Cinderfall Vale | Scout | Lure-tame in meadows at dusk | Chirps faster near hidden shrines, buried chests and Strawhusks |
| Thistle Piglet | Cinderfall Vale | Gatherer | Rescue a litter from Old Grudgeboar's trenches | Roots up buried coins and truffles |
| Lantern Newt | The Mirewood | Light-bearer | Pet Egg from Mirewood elites | Swims ahead with a warm glow; marks gas pockets before they ignite |
| Reed Heron | The Mirewood | Scout | Lure-tame at Reedwick | Ripples show where Mire-Guttered and Sludge Eels will surface, 0.3 s earlier |
| Harbour Otter | Saltgrave Coast | Gatherer | Brinehold quest | Fetches loot that falls in water; dives for sunken caches |
| Pearl Crab | Saltgrave Coast | Fighter | Pet Egg from the Saltgrave Sea Caves | Snaps shut to block one projectile every 8 s |
| Forge Salamander | Hollowpeak | Light-bearer | Lure-tame beside lava in the Sunken Forges | A warm aura stops cold from draining your oil |
| Snow Ferret | Hollowpeak | Scout | Lure-tame | Finds caches under the snow and squeals before avalanches |
| Dune Fennec | The Ashen Waste | Scout | Lure-tame at Dustwell | Siftmaw rings show 0.3 s earlier |
| Ash Crow | The Ashen Waste | Gatherer | Glasshaven quest | Errand flight: sells your junk in the nearest town (5-minute cooldown) |
| Thorn Fawn | The Thornreach | Fighter | Spare a Thorn-Stag calf | Antler charge leaves short thorn walls |
| Mossling | The Thornreach | Gatherer | A seed from Briar | Harvests herbs on screen; Farming 3 at the base |
| Lamp Mimic | The Hollow Capital | Light-bearer | Beat a Coffer Mimic with your light out, and it follows you home | Pretends to be a street lamp and bites anything that comes close; once a night it becomes a rest light |
| Archive Owl | The Hollow Capital | Scout | Hollis's quest | Reads signs: turns unseen sites on screen into rumours on your map |
| Skyjelly | The Skyrift Isles | Light-bearer | Egg from a Stormroc nest | Gives soft storm light, zaps foes that touch it, and slows your fall off edges |
| Jarfish | The Sunken Isles | Light-bearer | Net it at Drowned Harbor | A glowing fish in a jar: light that rain and water cannot put out |
| Brine Cat | The Ashen Sea | Scout | Comes with your first ship | Hisses when boarders or Old Blackwake are near; finds secret doors on land |
| Sunmote | The Maw | Light-bearer (Legendary) | Light all six Maw beacons | A mote of the fallen sun: +30% light, and the Maw cannot shrink your light |

### Getting and raising pets
- **Sources:**
  - **Pet Eggs** drop as they do now: elites always drop one, and eggs hatched in the dark come out rarer.
  - **Lure-taming:** weaken a creature, then keep it inside your light for 3–8 seconds while it eats a lure. There are no knockouts.
  - **Rescue:** some pets wait in cages, the way Cinder does.
  - **Quests**, as in the new-pet table.
  - **Hearth eggs:** two pets resting at the Homestead hearth lay an Ember Egg. It hatches only if kept warm and passes on quirks.
  - **Dragon Eggs:** today the Dragon Egg is in the store; in the open world it comes from Hoarwing at Rimecrown Keep if you spare her.
- **Rarity:** Common, Rare, Epic and Legendary, plus Radiant (+20%), all as now. A Kindling Stone raises a pet's rarity, so no favourite is ever left behind.
- **Temperament and quirks:** each pet has a fixed temperament (Bold, Watchful, Greedy or Gentle) and one to three rolled quirks. Examples: Moth-hearted (drawn to treasure), Night-eyed (sees further in the dark), Homebody (works better at the base).
- **Feeding:** coloured candle stubs give temporary forms through palette swaps: frost-flame, verdant-flame and void-flame.
- **Fairness:** cosmetics are earned in play. Power is never sold.

### Mounts and boats
Mounts move at about 1.6–1.8 times walking speed, so retune site density once they arrive. Companions keep pace while you ride. Mounts wait outside town cores and dungeons, give one mounted attack (a charge), and throw you if you are hit hard.

| Mount | Region | How | What it does |
|---|---|---|---|
| Lampback Pony | Cinderfall Vale | Coldbrook stable quest | The first mount. Fast on roads, and its lamp pole widens your light |
| Stiltstrider | The Mirewood | Lure-tame at Reedwick | A long-legged wader: bog does not slow it, and it can stand in deep water |
| Ridgeram | Hollowpeak | Emberhold, after Tova joins | Climbs ledge ramps between terraces; sure-footed on ice |
| Glassback | The Ashen Waste | Ashka's stable | An ash camel: storms do not shrink your light, and it leaps narrow fissures |
| Thorn Elk | The Thornreach | Briar, or the Pale Elk secret | Pushes through brambles without burning them, which the Thornwardens approve of |
| Stormkite | The Skyrift Isles | Stormwatch glider-wrights | A glider cloak for updrafts between isles; it cannot fly freely |
| Skiff | Coasts and lakes | Gallowsport | A small boat for coasts and the Sunken Isles' shallows |
| The Ember-ship | The Ashen Sea | Gallowsport shipwright, Act 4 | Your own ship for lit lanes, with a small buildable deck (forge, kennel, bunks) |
| Grown dragonling | Anywhere | Raise a Dragonling to Legendary | Short flights between lit beacons you have visited; it cannot fly freely |

---

## 7. Towns, cities and ports

### Hubs, their rulers and their quarrels
Each region has one hub with full services: hearth (fast travel, rest), the shared **Hearth Chest** stash (reachable from every hearth), smith, trader, enchanter (a candle-binder who melts a relic's memory into a candle on your gear) and the Smoke Board. All of these sit on one screen. Side content lives in the outer districts. Each hub has a ruler, a quarrel and one signature service.

| Hub | Ruler | Quarrel you can tip | Signature service | Hearth law |
|---|---|---|---|---|
| Wick's End | Warden-Mayor Esk | The Lamplighters' Guild vs the Reeve of Thornwall's oil tolls | Lantern refits and road lamp lines | Every door keeps a lamp lit until dawn |
| Lanternmoss | Mother Abelin of the Bell Order | The chapel vs swamp folk who still pay Nan in secret | Curse-lifting and blessings; a fog-mapper | Lanterns hang high, away from the gas |
| Gallowsport | The Harbour Council | Council law vs the Free Tide's smuggling | Shipwright and sea routes | No light on the quay after dark ("to save oil") |
| Emberhold | Brakka Ironsong | Ironsong vs the younger forge clans over reopening the Sunken Forges | The Great Forge: upgrades and rerolls | No hammering after the night bell |
| Glasshaven | Sahra's caravan house (or her rival, if Sahra is lost) | Caravan houses vs the glassblowers over who owns the light | Lens-makers: lantern lenses and dyes | Shutters close at the storm horn |
| Briarhome | The Elder Circle | Thornwardens vs Huntsman's Lodge over hunting and fire | Beast-healer: heals, retrains and renames pets | No open flame inside the thorn ring |
| Last Bell | The Regent, then whoever you back | Bell Order vs Glasshouse Rise's rich vs the Hush | Every service; cartographers sell region maps | Curfew bells |
| Stormwatch | The Watch-Keeper | Storm-watchers vs wreckers who lure ships onto rocks | Glider-wrights and storm charts | All iron is stowed when the storm bell rings |
| Drowned Harbor | The Diving Guild | Divers vs the Hush, who want the drowned town left asleep | Salvage expeditions and a pearl market | Lights must float (lanterns on rafts) |

Minor ports (Smugglers' Cove, Saltglass Port, Thornmouth Port) each have a ferry, one merchant and a faction hook. The nine villages (Ashford Mill, Coldbrook, Reedwick, Brinehold, Coldhearth, Dustwell, Mossgate, Huntsman's Lodge, Greyfield) are one screen each, with a fire, a trader, a rumour and a bed.

### Towns grow as you light the region

| Stage | Trigger | What you see |
|---|---|---|
| 0 Guttering | Start | Embers in the hearth, a lit core of one screen, three services, frightened people |
| 1 Kindled | Sunshard returned or region boss beaten | Smith, Smoke Board, fast travel; lamp lines run out to the nearest beacons |
| 2 Bright | 4 of 6 beacons lit and 6 townsfolk rescued | Enchanter and signature service; the outer district relights; a dusk market; caravans start |
| 3 Beacon-bright | All 6 beacons lit and the local companion's quest done | A festival night, unique stock, banners, a full colour palette and the town's whole music theme |

People you rescue from cages, Gloam pools, lifeboats and keeps move into the nearest hub. Each opens a visible stall or workshop.

**Last Bell** grows district by district: Bellfoot Market, Wick Row, Glasshouse Rise, the Cathedral of Bells, the Lamplighters' Quarter and the Palace Steps. You relight each one by swapping its Gloam lamps for true flame and by freeing the Four Snuffed Lamplighters (field bosses). Light is class tension here: Wick Row rations candles while Glasshouse Rise burns lamps all night.

### Daily routines
Each NPC has two to four states:

- **Ember-day:** work.
- **Dusk:** market. The lamplighter walks his round and the Smoke Board updates.
- **Evening:** tavern, with rumours and companion banter.
- **Night:** doors shut, windows glow and guards watch the walls.

The town crier reads out what you did. Children copy your lantern and follow your pet. NPC barks change after each boss and each choice.

### Reputation: Hearthright, Standing and bounties
- **Hearthright:** your personal honour, which answers "would people let you sit at their fire?". Mercy, rescues and paying debts raise it. Theft, killing people who surrender and snuffing town lamps lower it.
  - **High:** doors open, people ask you for help and the Bell Order trusts you.
  - **Low:** guards follow you, the Hush and the Free Tide try to recruit you, and the Ash Market (a night market of cursed gear in the dark between lamps) gets cheaper.
- **Standing:** each hub keeps its own score. The window glow when you arrive shows it: warm and bright, or shuttered and dim.
- **Bounties:** crimes start a bounty in that hub, and a wanted poster drawn from your own character look goes up. Pay it at the ruler's hall, work it off on the Smoke Board, or leave town until it cools.

### Factions you can join and rise in
Each faction has four ranks, a questline, a hall that grows and a unique reward. The Bell Order and the Hush cannot both be joined.

| Faction | Home | Wants | Ranks | Top reward | Clashes with |
|---|---|---|---|---|---|
| Lamplighters' Guild | Wick's End | Lamps on every road | Wick, Trimmer, Lampwarden, Master of Lines | Lamplighter's Vigil set pieces; road lamp lines in every region | The Hush |
| Bell Order | Lanternmoss and Last Bell | Mercy, and warning bells against the dark | Novice, Ringer, Knell-keeper, Bellmother/Bellfather | A bell charm that stuns all Shades on screen once per fight | The Hush, the Free Tide |
| Free Tide | Smugglers' Cove | Free seas and cheap dark passages | Deckhand, Mate, Captain, Commodore | Night sailing outside beams, at a risk | Harbour Council, Bell Order |
| Thornwardens | Briarhome | A forest left wild, dark included | Sapling, Warden, Thorn-reader, Elder | Thornhide armour; brambles open for you without burning | Lamplighters, if you burn too much |
| The Hush | Hidden cells in Last Bell and Drowned Harbor | Stillness: let the lights go out | Listener, Quietener, Snuffer, Voice | Gloam-touched gear, and an extra dark path through the endings | Everyone else |

### Ports and sea travel
The first crossing of each route is a short playable voyage of about 3–5 minutes: boarders, Gullshades, a catch of fish and companion banter. After that you can skip it. Each port's harbour light must be relit before ships will sail to it.

| Port | Region | Feel | Routes |
|---|---|---|---|
| Gallowsport | Saltgrave Coast | The great harbour: shipwright, gallows, two sets of law | Smugglers' Cove (Act 2); the Sunken Isles (once Calder's Lighthouse is relit) |
| Smugglers' Cove | Saltgrave Coast | A Free Tide hole in the cliff | Dark passage anywhere, no beams; high risk, best loot |
| Saltglass Port | The Ashen Waste | Glass cargo, ash-stained sails | Stormwatch (with the Storm Eye chart); Thornmouth Port |
| Thornmouth Port | The Thornreach | Timber docks and hunters' furs | Saltglass Port; south around the coast to Gallowsport once every harbour light burns |
| Stormwatch | The Skyrift Isles | Ships in a crater harbour beneath lightning rods | Saltglass Port |
| Drowned Harbor | The Sunken Isles | Docks on drowned roofs | Gallowsport |

Lighting every harbour light opens the **Ring Run**, a full lap of the continent. Each relit light makes the next leg harder and richer.

---

## 7b. The people: inns, the clock, ranks, guilds, quests and companions

<!-- Claude, 2026-12-07: Sir asked for inns in every town with NPCs, food and rooms to pass the time; a day and night
clock; factions with kings, nobles and a hierarchy to climb; more guilds, quests and companions with different terms
to join. The first part is what the game has now (godot/society.gd); the rest is the brainstorm for what comes next. -->

### In the game now
- **The clock.** A day lasts 15 minutes. The top of the screen shows the day number, the time and the part of the day (dawn, morning, midday, afternoon, dusk, evening, night). Sleeping moves the clock on, and the days are counted.
- **An inn in every settlement.** Every village, town, port and city has one. The innkeeper:
  - rents rooms by the hour: sleep till morning, midday, evening or midnight. You wake mended and **well rested** (+10% experience for a day);
  - serves meals that help for a while (one at a time): bread and broth, hearty stew (mends you as you walk), roast boar and ale (+12% damage), honey cakes (+15% experience), spiced cider (no cold, the Ember fills);
  - sells potions, gives bounties and rumours.

  Locals drink by the fire, and more of them come at night. They gossip, and some of what they say tells you where a companion is waiting. Each inn also has a guild's agent: a lamplighter in town inns, a sea captain in port inns, a Thornwarden in village inns.
- **Renown.** Everything you do for the land counts: bounties, guild work, dungeons cleared, rifts sealed, dragons, places found, elites and bosses slain.
- **The ranks of the realm.** Ask a lord on a castle or city throne to raise you. Every rank shows all three of its terms, each ticked as you meet it: renown, a level and a deed.

| Rank | Renown | Level | Deed | Gifts |
|---|---|---|---|---|
| Wanderer | 0 | 1 | none | none |
| Freeholder | 0 | 1 | claim your land at the Homestead | your land, your name |
| Yeoman | 40 | 5 | none | prices -5% |
| Squire | 120 | 10 | finish 5 bounties | prices -8% |
| Knight | 300 | 18 | clear a dungeon, pay 1000 gold for your arms | prices -10%, 40 gold each dawn, +2 tiles of land |
| Baron | 600 | 25 | build 30 pieces on your land, pay 3000 gold | -12%, 120 a dawn, +4 tiles |
| Count | 1000 | 32 | slay a dragon or clear 6 dungeons | -15%, 250 a dawn, +6 tiles |
| Duke | 1600 | 40 | third rank in two guilds | -18%, 400 a dawn, +8 tiles |
| Hand of the Crown | 2500 | 45 | light 25 beacons (only the Regent in Last Bell) | -20%, 700 a dawn, +10 tiles |
| Ember Monarch | 4000 | 50 | join every guild, pay 20000 gold for the crown (only the Regent) | -25%, 1000 a dawn, +12 tiles |

- **The lords.**
  - Reeve Halden Thorne (Thornwall Keep)
  - Commander Vessa Graywater (Saltgrave Fort)
  - Warden Ulric Frostmere (Rimecrown Keep)
  - Marshal Oren Kade (Kingsgate Castle)
  - Lady Seraphine Ashwall (Ashwall Castle)
  - Mael, the Drowned Steward (The Sunken Palace)
  - Thane Brakka Ironsong (Emberhold)
  - Regent Maelis Ashgrave (Last Bell)

  Each lord gives **noble tasks**: clear a dungeon, slay a named foe, seal a rift or hunt a pack. They pay 60% more gold and 30 renown.
- **Five guilds**, each with four ranks and a gift at every rank. You rise by doing guild work and reaching a level.
  - **Lamplighters' Guild:** night experience and night damage, and a potion slot.
  - **Bell Order** (every priest): longer blessings, a potion slot, stronger potions, less harm.
  - **Ashen Blades** (every smith): +5% to +20% damage, and critical chance at the top rank.
  - **Free Tide** (port captains): cheaper and then free sailing, more gold from foes.
  - **Thornwardens** (village wardens): +5% to +20% experience.

  Guild work comes as bounties with the guild's name on them. The new bounty types are "seal a rift", "carry cargo or herbs to a place", "light a beacon" and "clear a dungeon".
- **Eight companions, each with their own terms.** Two walk with you at a time. Choose who in the Party menu (O, or the Party button on a phone).

| Companion | Where they wait | Their terms | How they fight |
|---|---|---|---|
| Pip Ashwick | with you from the start | none | blade, up close |
| Sister Ione | Wick's End chapel | sworn to the Bell Order | heals you, bolts of light |
| Kestrel | Gallowsport inn | level 10, and 400 gold for her debt | arrows from afar |
| Tova Ironsong | Emberhold smithy | level 16, Blade-sworn of the Ashen Blades | heavy blows that throw foes back |
| Ashka Dunewind | Glasshaven inn | 20 places explored | a quick spear |
| Briar | Briarhome inn | a Warden of the Thornwardens | up close |
| Old Nan Greel | Lanternmoss inn | only after dark, 3 potions and 200 gold | curses that eat at foes |
| Morrow | Ashwall Castle hall | a Knight of the realm, level 24 | heavy blows |

### More guilds to add
| Guild | Where | Join | Work | Gifts | Clashes with |
|---|---|---|---|---|---|
| Ember Circle (mages) | Glasshaven and Last Bell | learn 3 skills, bring a Gloam shard | study rifts, carry shards, guard a ritual at midnight | shorter cooldowns, more Ember, a fifth skill slot | the Hush |
| Gloam Hands (thieves) | cellars under Gallowsport, only at night | pick a guard's pocket unseen | lift a ledger, swap a lord's seal, rob a caravan | better sell prices, chests give more gold, a lockpick | the Bell Order, the lords |
| Merchants' League | Glasshaven, a factor in every market | sell 1000 gold of loot | escort caravans, carry goods before they spoil, open a trade road | better prices both ways, rarer stock, a stall at your base | the Gloam Hands |
| Diving Guild | Drowned Harbor | swim out to a wreck and back | pearl dives, raise sunken chests, chart drowned streets | breath under water, pearls to sell, sunken maps | the Hush |
| Cartographers' Society | Last Bell | explore 30 places | map a region, find a lost place, survey for a road | the big map shows chests and lairs, travel costs less | none |
| Huntsman's Lodge | Huntsman's Lodge village | bring 5 beast trophies | hunt great beasts, trap rare pets, cull a pack before dawn | trophies on your walls, better pet eggs, tracking marks | the Thornwardens, if you over-hunt |
| The Hush (secret) | hidden cells in Last Bell and Drowned Harbor | snuff 3 town lamps without being seen | put out beacons, free a cultist, carry a sealed box | Gloam-touched gear, a dark ending | everyone |

Rising high in one guild can close another: the Bell Order and the Hush never both; the Thornwardens frown if you burn too much; the Merchants' League and the Gloam Hands fight over every caravan.

### More kinds of quests
- **Escort:** walk a caravan or a pilgrim to the next town. There are ambushes on the road, and the slower they walk, the more ambushes come.
- **Deliver before ...:** fresh bread before it goes cold, medicine before nightfall, a letter before the ship sails. The clock matters.
- **Defend at night:** at 22:00 the Gloam comes for a village. Hold the square till dawn, with the villagers behind you.
- **Duels:** named champions in castle yards, with no potions allowed. One duel is part of the Knight deed, and Morrow's secret path runs through three duels.
- **Investigate:** talk to three locals (each knows one clue), follow tracks or blood on the road, find the thief or the cultist, then choose: hand them in, let them go, or take a bribe.
- **Rescue:** a villager in a lair's cage. Bring them home, and they open a stall in the nearest town.
- **Gather at the right hour:** herbs that bloom only at dawn, moonmoss only at night, fish that bite at dusk.
- **Lord's petitions:** two villages want the same well. Choose, and the one you favour grows while the other remembers.
- **Tithes:** collect a lord's taxes. You can forgive a poor farm (they trust you, and the lord trusts you less) or squeeze it.
- **Messenger chains:** a letter that changes hands in four towns. Each stop adds a small job and a little gold.
- **Festivals and world events:** market day (cheap goods), an eclipse (the Gloam all day), the harvest feast (free food at every inn, a tavern brawl).

### More companion terms (to mix and match)
- **Pay a debt** (Kestrel), **bring something** (Nan's potions), **come at an hour** (Nan, after dark) or **be of a rank** (Morrow): already in the game.
- **Beat them in a duel:** a fair fight in the yard. If you win, they follow you; if you lose, they laugh and you try again tomorrow.
- **Rescue them:** they are in a cage at a lair, and join you out of thanks.
- **Earn their trust:** do three things they care about (spare foes for Ione, free caged beasts for Briar).
- **Build them a room** at your base: a bed, a chest and the one thing they love (Tova wants an anvil, Pip a workbench, Nan a cauldron).
- **Find their lost heirloom** in a dungeon chest (Ashka's mother's spear, Morrow's broken oathblade).
- **Pick a side:** in a town's quarrel, they only join if you side with their people.
- **Rivals:** some won't walk with each other (Kestrel and a Free Tide captain, Nan and Ione) until a talk at the campfire.
- **The weather or the season:** a fisher who only joins in the rain, a storm-watcher only when the storm bell rings.
- **Hearthright:** a high one for the Bell Order's people, a low one for the Gloam Hands' people.

**Approval** (next): every companion has likes and dislikes. A small pixel emote shows each time you do one. Approval runs from -100 to 100:
- **Below -50:** they leave and go home.
- **Above 75:** their loyalty gift (Pip's turret lights hidden things, Tova blocks a killing blow once a fight).

### More to the hierarchy
- **Knight:** a banner over your base, your title on the HUD, and guards salute you in castle towns.
- **Baron:** a village to look after: a reeve, taxes paid at dawn, and petitions to answer (which you can ignore).
- **Count:** a seat in a castle hall and a guard escort on the roads near your castles.
- **Duke:** call two vassal knights to a fight once a day.
- **Hand of the Crown:** decrees, one at a time: lamp lines on every road, cheaper bread, or a bounty on the Hush.
- **Ember Monarch:** the throne, and with it the ending choice: keep the crown, or give the Regent's empty throne to the sun.

### More for the inns
- **Tavern games:** dice for gold, arm-wrestling (strength), darts (agility).
- **A bard** who sings your deeds; the songs grow with your renown, and the locals start to recognise you.
- **The best room:** a suite with a bath, for a longer well-rested gift.
- **The stable and the notice board:** the stable for mounts and pets; the notice board has the town's own small jobs, refreshed every dawn.
- **Night events:** a brawl, a stranger with a map to sell, a guild agent's secret meeting.

---

## 7c. The night's kin, the towns' people, the watch and the underworld

*Claude, 2026-12-07. Built in the Godot game (critter.gd, people.gd, society.gd); sprites drawn by SightForge on the owner's PC.*

**New monsters, each with one clear trick you can learn to beat:**

| Monster | Where | Trick | How to beat it |
|---|---|---|---|
| Vampire | Hollow Capital, Skyrift Isles, by night | vanishes in red mist and steps out beside you, then slashes; drinks the blood it draws | step aside the moment the mist bursts |
| Werewolf (elite, rare) | Hollowpeak, Thornreach, by night | three bites in a row, each faster | dash out after the first |
| Wolf | Cinderfall Vale, Hollowpeak, Thornreach | run in threes; one howl wakes the pack | fight with your back to something |
| Ghoul | Mirewood, Saltgrave, Ashen Waste, crypts | a long leap whose landing is painted on the ground | leave the circle |
| Zombie | the vale, Mirewood, crypts, by night | slow and hits hard; falls once and gets up again | strike it while it lies |
| Banshee | Mirewood, the isles, by night | floats over walls; a scream that rings out around her and chills | stay outside the ring |
| Gargoyle | Saltgrave cliffs, Hollowpeak, castles | dives from the air onto a painted spot; stone skin turns part of every blow | break its guard with heavy blows |
| Spider | Mirewood, Ashen Waste, Thornreach | spits webs that slow you | close in fast |
| Bone Lich (elite, rare) | the Maw, by night | a fan of green bolts, and the dead rise to its call | kill the summons or rush it |
| Cutthroat / Silent Knife | dark streets at night | a cutthroat lifts gold with each blow (dropped when it dies); a Knife blinks in | keep a Gloam Hand's protection |

**Townsfolk with a purpose (E to talk):** farmer (wolves at the fold), merchant (goods to carry, potions, the market), scholar
(a lost place for the charts), herbalist (cheap draughts, moonpetal from a shrine), bard (a song of your deeds for a tip: renown),
town crier (WANTED posters), beggar (a coin for a whisper - the way into the underworld), hunter (the werewolf of the woods),
lords and ladies of the court (petitions, two royal guards beside each), the Captain of the Watch (the watch's work). Up to five
bounties at once now.

**The watch:** guards walk routes along each town's streets (taken from the world builder) and stop at the crossings; two stand at
every gate of a castle or city; a captain keeps the square. A guard meets any monster within eight tiles; a fallen guard gets up
after half a minute. By night two or three of the night's kin walk in from a gate toward the square now and then. Royal guards
flank every throne; in Last Bell old King Corvin stands by it and gives royal decrees to Squires and above.

**The underworld (secret guilds, by night):** the Gloam Hands (thieves: more gold, cheaper shops, crits; purses and ledgers after
dark), the Silent Knives (assassins: for the Hands' best, never the Bell Order; crits and night damage; contracts on named
monsters), the Black Lantern (smugglers by the docks: cheap or free sailing, potions, cheaper shops; contraband runs). The Fence
runs a night market for them. A fat purse and no Hand to vouch for you draws cutthroats; Barons who are not Knives draw a Knife.

## 8. Buildable bases

### The Homestead is your camp
The Homestead in Cinderfall Vale starts as a burned farm and becomes the place your companions live. It is the "family at camp" feeling.

- **Chores:** companions chop wood, carry water, feed the hearth and cook. You can join in: feeding the hearth raises camp morale.
- **Evening fire:** after dark, companions gather around the hearth. They sing, tell stories, argue about your last choice and react to the latest boss or close call.
- **Needs and moods:** Pip wants parts, Tova wants a proper anvil, Nan wants quiet. Meeting needs raises morale.
- **Camp errands:** a companion asks you to come along on a short job from camp (Ashka has a horse to catch, Kestrel a debt to settle).
- **Small events, only while you are there:** a birthday, a visitor, a stray pet at the fence, two companions falling out.
- **Morale buff:** high morale gives a **Hearth-warmed** buff for your next trip: more oil and faster Ember.

### Where you can build
- **The Homestead:** your main base, with the largest plot.
- **Beacon outposts:** a small plot inside the light of any beacon you have lit, one per region.
- **Great keeps:** cleared castles (Thornwall Keep, Saltgrave Fort, Rimecrown Keep, Kingsgate Castle, Ashwall Castle) flip to friendly outposts with walls you repair.
- **The Ember-ship's deck.**
- **The Last Camp** at Sun's Core Rim, small and forced, for the Maw.

### What you build
- **Structure:** walls, floors and doors snap to the grid, and decor places freely. Placement shows a red or green ghost preview. You can drag to build walls, pick pieces up for a full refund, and undo. Roofs fade when you walk under them.
- **Light:** the hearth, lamp posts, beacon towers (light turrets that burn Shades) and light-wells.
- **Stations:** each companion runs one at the base, as their home role already says:
  - Pip's Workshop (bombs, arrows, traps), Ione's Chapel (daily blessings, lifting curses) and Kestrel's Market Stall (buys loot, sells rare stock).
  - Tova's Forge (upgrades, repairs), Ashka's Stable (mounts) and Briar's Garden (herbs and seeds).
  - Nan's Cauldron (strange potions) and Morrow's Barracks (trains Hearth guards).
  - The new companions add Odo's Lamp Room (stronger beacon towers, lens upgrades), Hollis's Map Table (rumours, cartography) and Hesper's Diving Pool (salvage expeditions).
- **Comfort:** beds, which grant the Hearth-warmed buff; a **trophy brazier** where burned boss remains give small permanent bonuses and new lines of dialogue; and dye racks.
- **Food:** sun-beds grow crops only near the hearth, and shade gardens grow crops only at the dark edge, so layout becomes a puzzle.

### Workers
- **Who works:** rescued villagers and pets, each showing simple job stars such as "Smithing 3, Farming 1".
- **Assigning jobs:** use one searchable list.
- **Never stuck:** a worker who cannot reach a station for a few seconds blinks to it.
- **Automation dial:** early game is by hand, workers arrive mid-game and production chains come late. Top-tier materials (boss drops and region ores) stay out in the world, so the base never replaces exploring.

### Light ties it together
- You can build only inside your hearth's light. Feeding the hearth oil and embers widens the plot.
- A lit base thins the Gloam around it, and nearby beacons count toward Region Dawn.
- If the hearth burns low during play, the plot dims and its buffs drop, but nothing is destroyed.

### Hearth Sieges: defence only while you are there
- **When:** never while you are away. There is no offline decay and no offline raid.
- **Warning:** a bell, an omen and a two-minute countdown, with a frequency slider and an off switch in the settings.
- **What attacks:** Snuffers and Gloam-spawn go for your lights (hearth, lamps, beacon towers), not your walls. Siege tiers rise with each story boss.
- **Adaptive difficulty:** raider damage drifts from 50% if your settlers keep falling to 125% if sieges keep failing.
- **Aftermath:** a won siege drops rewards and repairs everything automatically. A lost siege dims the base until you relight the hearth; nothing is deleted.

---

## 9. Monsters

Fourteen families, each with one job, one tell type and a movement verb from its home biome.

- **Telegraphs:** any attack that reaches beyond the body shows a ground decal matching the real hitbox. No tell is shorter than 340 ms.
- **Attack limit:** no more than 2 melee and 2 ranged enemies attack at once.
- **Rigs:** small creatures use frame strips. Humanoid families share one bone rig, and four-legged families share another.
- **Variant layers:** each family can also appear Gloam-touched (for example, a shade splits off on death), as an armoured elite, or as an affixed champion.

All names are original proposals.

| Family (job) | Variant | Where | Behaviour. Tell |
|---|---|---|---|
| **1. Shades** (harass from the dark edge; flame burns them) | Shade Wisplings | Everywhere | Motes dart in from the dark side of your light. Tell: the light's edge ripples |
| | Shade | Cinderfall Vale | Drifts at the edge, then lunges. Tell: stretches thin as a line decal fills |
| | Mirage Shade | The Ashen Waste | Makes two copies; only the one with a shadow is real. Tell: the real shadow darkens |
| | Starveil Shade | The Skyrift Isles | Shrinks every light in the arena. Tell: nearby stars go out one by one before it dives |
| **2. Snuffers** (attack your light, not your health) | Wickmoth | Cinderfall Vale | Dives at the lantern and dims it. Tell: its wings flare bright |
| | Lampsnuffer | Mirewood onward | A cap slam removes your light for 3 s. Tell: it lifts the cap with a hiss over a circle decal |
| | Leechmonger | The Mirewood | Thrown leeches drain oil until you dash. Tell: its throat bulges under a lob arc |
| | Hoarfrost Wisp | Hollowpeak | Freezes oil so the torch burns faster. Tell: a frost ring creeps outward |
| | Plague Lamplighter | The Hollow Capital | Relights lamps with Gloam fire. Tell: raises its pole for 1 s (interrupt it) |
| **3. The Guttered** (rushers, faster in the dark) | Guttered Villager | Cinderfall Vale | Stagger-lunge. Tell: crouch and dust kick, arc decal |
| | Mire-Guttered | The Mirewood | Surfaces beside you from bog water. Tell: a bubble trail, then a ring decal |
| | Frostbitten Pilgrim | Hollowpeak | Freezes when hit, then bursts into shards. Tell: its cracks glow |
| | Sunbaked Husk | The Ashen Waste | Runs in and cracks open in embers. Tell: its chest glow swells for 0.6 s |
| | Rooftop Guttered | The Hollow Capital | Drop from ledges in a ring around you. Tell: shadows land first |
| **4. Bonewalkers** (hold the line) | Crypt Skeleton | Vale crypts | Slow sword arc. Tell: the blade rises, arc decal |
| | Salt-Bone Deckhand | Saltgrave wrecks | A boat hook pulls you in. Tell: the hook rattles, line decal |
| | The Unlit | Everywhere from level 20 | A shield wall, immune to light, that pushes your light back. Tell: shields lock with a clang |
| | Gloam Sentinel | The Hollow Capital | Shield bash; open only from behind or from a ledge above. Tell: bent knees, cone decal |
| | Gilded Fallen | The Skyrift Isles | A spear thrust that leaves a lingering beam. Tell: the spear glows gold along a line |
| **5. Choirs** (support; kill them first) | Drowned Choir | The Mirewood | Three singers revive each other unless all die within 4 s. Tell: their mouths glow |
| | Forge Cantor | Hollowpeak forges | Sets allies' weapons on fire. Tell: allies' blades turn orange |
| | Rootmender | The Thornreach | Heals allies through roots until you cut them. Tell: the roots pulse |
| | Candle Saint | The Hollow Capital | Revives the dead unless its candle is snuffed. Tell: the flame grows tall |
| | Wind Monk | The Skyrift Isles | Raises a bubble that stops projectiles. Tell: it spins as a circle forms |
| **6. Hexers** (deny ground) | Croakwitch | The Mirewood | A brew that heals allies and leaves a slow puddle. Tell: a lob arc into a circle |
| | Stormglass Spirit | Saltgrave Coast | Chain lightning along wet tiles. Tell: puddles crackle white |
| | Slag Imp | Hollowpeak forges | Slag that cools into walls. Tell: glowing hands, arc decal |
| | Dune Mummer | The Ashen Waste | Sandstorms that shrink sight. Tell: sand spirals up |
| | Thornmaiden | The Thornreach | Roots erupt in lines. Tell: a line of leaves lifts for 0.7 s |
| **7. Vermin** (swarms) | Cave Rat | Cinderfall Vale | Bites in packs. Tell: rears up |
| | Gloom Bat | Cinderfall Vale | Zig-zags, then lunges. Tell: hovers still over a line decal |
| | Bilge Rat Tide | Saltgrave Coast | A carpet of rats floods one way. Tell: the cracks squeak |
| | Icicle Bat | Hollowpeak | Drops from the ceiling. Tell: a flake of ice falls first |
| | Cinder Tick | Hollowpeak forges | Latches on and explodes after 3 s unless you dash. Tell: it glows brighter each second |
| **8. Packs** (flankers) | Duskhare | Cinderfall Vale (night) | Bites in threes. Tell: ears flatten |
| | Sleetfang | Hollowpeak | A howl buffs the pack, which circles and lunges from the flanks. Tell: a howl ring, then side lines |
| | Cinderjackal | The Ashen Waste | Bites, scatters into ash and reforms. Tell: its eyes brighten |
| | Briar Hound | The Thornreach | A pounce that leaves bleeding thorns. Tell: crouch, bramble crackle |
| | Grave Hound | Capital crypt fields | A bite that slows. Tell: jaw drag, short cone |
| **9. Chargers** (stun themselves on walls) | Thistle Hog | Cinderfall Vale | Straight charge. Tell: snorts and paws, line decal |
| | Avalanche Ram | Hollowpeak | Its charge drops rocks behind it. Tell: lowered horns, snow spray |
| | Kiln Bull | The Ashen Waste | Its charge leaves a molten trail. Tell: smoking nostrils for 0.8 s |
| | Thorn-Stag | The Thornreach | Its charge leaves thorn walls. Tell: rattling antlers |
| **10. Heavies** (armour with one weak side) | Mossback Tortoise | Cinderfall Vale | A spinning shell; open only from behind. Tell: it pulls its head in |
| | Peat Golem | The Mirewood | A slam that leaves sinking mud. Tell: both arms raised, circle decal |
| | Barnacle Brute | Saltgrave Coast | Plates it sheds become crawlers. Tell: the plates rattle |
| | Anvil Golem | Hollowpeak forges | Shockwave rings. Tell: white-hot fists |
| | Glass Scorpion | The Ashen Waste | Reflects your light as a beam. Tell: its carapace flashes |
| **11. Lurers** (look harmless) | Strawhusk | Cinderfall Vale | Frozen in your light; lunges when the light leaves it. Tell: rustling straw |
| | Bogwick | The Mirewood | A friendly lantern that drags you under. Tell: a violet flicker |
| | Lure-Lantern Angler | Saltgrave sea caves | A false light that chomps. Tell: the water bulges |
| | Coffer Mimic | The Hollow Capital | A chest that bites and swallows gold. Tell: the lid breathes |
| | Islet Mimic | The Skyrift Isles | A floating rock that bucks you off. Tell: the moss on it twitches |
| **12. Burrowers** (strike from below) | Sodgrub | Cinderfall Vale | Pops up, spits a pebble and retreats. Tell: the turf bulges |
| | Sludge Eel | The Mirewood | A line lunge from the water. Tell: a V-shaped ripple |
| | Kelp Strangler | Saltgrave Coast | Drags you into the water. Tell: the kelp goes stiff |
| | Siftmaw | The Ashen Waste | Erupts in a ring under you. Tell: a dust ring at your feet |
| **13. Divers** (strike from above) | Gullshade | Saltgrave Coast | Dives where its shadow lands. Tell: the shadow stops and grows |
| | Ember Vulture | The Ashen Waste | Dives when you are low on health. Tell: a shriek as its shadow narrows |
| | Gloom Owl | The Thornreach (night) | A silent swoop, visible only in your light. Tell: eye-shine |
| | Eave Gargoyle | The Hollow Capital | Drops from ledges. Tell: a trickle of stone dust |
| | Gale Kite | The Skyrift Isles | Darts along wind lines. Tell: the wind lines whiten |
| **14. Pure Gloam** | Duskling Splitter | Everywhere from level 20 | Splits when struck, and each half bursts into black. Tell: it swells |
| | Gloam Heartling | The Maw | Crawls toward your light and explodes into a darkness pool. Tell: it pulses faster |
| | The Unbroken Dark | The Maw | Grows stronger from light attacks, so use steel. Tell: it inhales when you cast |

### Elites, champions and affixes
- **Affix count by danger level, not region:** 0 affixes at levels 1–10, 1 at 10–20, 2 at 20–30, 3 at 30–40, 4 at 40–50 and in New Game+.
- **19 affixes**, each with one readable visual:

| Group | Affix | Effect (visual) |
|---|---|---|
| Existing | Brute | Bigger, harder hits (larger sprite) |
| | Swift | Faster (afterimages) |
| | Burning | Hits set you on fire (ember trail) |
| | Vampiric | Heals itself on hit (red mist) |
| Light | Lightless | Shrinks your light nearby (black ring) |
| | Wick-Eater | Hits drain your oil (your lantern flickers) |
| | Shadowsplit | Sheds a shade when it dies (double shadow) |
| | Dusk-Veiled | Invisible outside your light (shimmer) |
| | Lamp-Breaker | Snuffs lamps and rest fires (soot cloud) |
| | Moth-Drawn | Rushes your light (circling moths) |
| | Eclipse Ward | Immune until hit by Flare or Beam (dark halo) |
| | Gloam-Tethered | Shares damage with linked foes (violet tether) |
| | Hollow Echo | Repeats its last attack (ghost copy) |
| Biome | Bog-Rooted | Slows you (roots at its feet) |
| | Tidebound | Knocks you back with waves (dripping water) |
| | Rimecoat | Freezing armour (frost outline) |
| | Cinderblood | Leaves a lava trail (glowing veins) |
| | Thornhide | Reflects melee damage (spikes) |
| | Stormcharged | Chain lightning (sparks) |

- **Named champions:** each region has 3–6 hand-placed champions with fixed affixes and a guaranteed themed drop. Examples:
  - **Cinderfall Vale:** Old Gnasher, the Grave Knight (now in Old Barrow) and the Hollow Mourner.
  - **The Mirewood:** Gristle Maud, the Bog Wife (Rotfen Hollow).
  - **Saltgrave Coast:** Hangman Pell.
  - **The Ashen Waste:** the Ashen Pilgrim, who drags a smouldering coffin at dusk.
  - **The Hollow Capital:** the Debt Collector, a tax-ghost who steals coins on every hit.
- **"The Gloam Remembers":** clearing many Gloam-spawn in a region raises a hidden notice meter. It rises faster while you carry a bright light. At each threshold, Gloam Hunters roam toward you. At the top, the Gloam Herald stalks the region.

---

## 10. Bosses

There are 45 bosses on a five-tier ladder. At least two-thirds use unique rigs. Each boss has 5–8 attack families over 2–3 phases, an invulnerable transition beat with a visible body change, one guaranteed drop and a small chance at a chase item. In phase 2, the Gloam takes over: the arena darkens, your light shrinks, or lamps must be relit.

### Story bosses (10)
| Boss | Where | Fight idea |
|---|---|---|
| The Gloam Warden | The Emberdeep | Red marks fill where blows will land. In phase 2 its green lantern swallows the wall torches, and you relight them with your flame to see the marks. Drops the Heartstone and the Gloamling |
| The Sunken Matron | Witchroot | A crone fused into a mangrove cages the arena in roots, then floods it. Her tendrils hide in deep water, and only your lantern's reflection shows them |
| The Drowned Beacon | Calder's Lighthouse | The lamp sweeps a beam of darkness, so you stay out of it as you climb floor by floor. At the top you relight the lamp with your own flame |
| The Frozen Bellwarden | Frostfang Pass | Each bell toll sends an avalanche lane, and phase 2 cracks the ice floor. Ring the bell yourself to stagger him |
| The Last Sun-Priest | Solace, the Buried City | Small false suns heal him until shattered. In the last phase his sun goes dark and only your lantern lights the fight |
| The Heartwood Tyrant | The Mother Thorn | An awe fight: the boss is the tree. Thorn walls reshape the arena each phase, and you burn vines to reach the core. Briar's choice changes phase 3 |
| The Regent of Ash | The Sunken Palace | A tower collapses one floor per phase while she relights chandeliers with Gloam fire that you must snuff |
| The Ebb Queen | The Tide Temple | The arena floods and drains on a drumbeat. At high tide she swims between pillars; at low tide she is beached with her glowing gills open |
| The Moonless Choirmaster | The Storm Eye | He conducts sky creatures and adds an instrument-creature each phase, and lightning falls on the beat |
| The Heart of the Gloam | The bottom of the Spiral Stair | It borrows one attack from each story boss and ends in total darkness, lit only by your lantern |

### Great keep lords and dungeon bosses (17)
| Boss | Where | Fight idea |
|---|---|---|
| The Reeve of Thornwall | Thornwall Keep | Throws oil jars and then lights them, so the fight moves between burning puddles |
| Commodore Vey | Saltgrave Fort | Fires cannons from the walls, then duels you on a rolling gun deck (Kestrel's quest) |
| Hoarwing | Rimecrown Keep | An old frost drake asleep on her eggs. Breath lanes freeze the courtyard. Spare her at low health for a Dragon Egg |
| Morrow (three duels) | Kingsgate Castle, Ashwall Castle, then the Sunken Palace | A disciplined swordsman who adds one new move each duel and yields at 20% health, so you choose to spare or kill |
| The Ash Marshal | Ashwall Castle | A Hush general on a war-beast who commands archers on the walls; break the banner to scatter them |
| Mother Gnaw | The Rat Warrens | A swollen rat-mother who keeps birthing Cave Rats; burn her nest walls to stop them |
| Sister Knell | The Drowned Bell | Each toll sends out a ring wave; survive in one of three bell-shadows (Ione's quest) |
| The Salt-Eyed Bosun | Wreck Graveyard | Whistles up drowned crews; his harpoon drags you across a deck that tilts with the waves |
| Mother of Pearls | Saltgrave Sea Caves | A giant mollusc that snaps shut to reflect attacks, then sprays pearl-shot; the pearl inside is the weak point |
| The Smith Who Forged the Dark | The Sunken Forges | Molten rain alternates with freezing steam (Tova's quest) |
| The Rime Widow | The Ice Caves | A frost spider whose webs bridge the chasms and freeze your oil |
| The Kiln Beast | The Cinder Pits | Inhales embers from the fissures and breathes firestorms; plug its vents with Slag Imp walls |
| Old Rootback | Hollow Oak Den | A huge badger-thing with a tree on its back that drops Hanged Fruit; burn the tree to expose it |
| The Needle Queen | Thornmaw Burrows | Rolls through tunnels; bait her into thorn walls |
| The Thousand-Bone Bride | The Catacombs | Reassembles near the weakest light; keep the candles lit to choose where she rises |
| The Grave-Bell Ghast | Gravewatch | Its toll freezes you if you stand outside light; carry a light pillar around the crypt |
| The Sorrowmere Keener | Sorrowmere Crypts | Her wail floods the crypt with tears that douse torches; fight from brazier islands |

### Field bosses that roam (10)
| Boss | Where and when | Fight idea |
|---|---|---|
| Old Grudgeboar | The Vale fields between Coldbrook and Ashford Mill, at night | Triple charge that tears trenches you can use as cover |
| The Unlit Miller | Walks the mill road at dusk | A windmill-bodied giant who rolls millstones down lanes, then hides in a flour cloud |
| The Wading Hunger | Mirewood channels, at night | A stilt-legged heron-thing whose beak strikes are telegraphed by its shadow |
| The Low-Tide Procession | Saltgrave beaches, at low tide | Drowned sailors carry a ship's lantern behind their captain; snuff the lantern and the procession scatters |
| The Avalanche Rider | Hollowpeak passes | Rides a giant ram and hurls ice spears; knock him off and the ram keeps fighting |
| The Buried Watcher | The Ashen Waste, at night | A half-buried statue wakes and walks; its arm sweeps drag you through the sand |
| The Thorn-Stag Matriarch | Thornreach beast trails | Her antler charge leaves thorn walls; spare her calf to get the Thorn Fawn |
| The Four Snuffed Lamplighters | One per Last Bell district, at night | Corrupted lamplighters with Gloam poles. Freeing each one relights a district and adds a merchant |
| Stormroc | Circles the Skyrift Isles in storms (Stillheart's herald) | Gusts push you toward the edges; set its wing-sails alight to drive it down |
| The Gloam Herald | The region with the highest notice meter | Steps out of shadows behind you and leaves rings of darkness |

### World bosses (3)
| Boss | Where | Fight idea |
|---|---|---|
| Old Blackwake | The Ashen Sea, outside the beams | An awe fight: a whale-sized shadow rises under your ship. You fight from the deck while companions man the lamps |
| The Lantern-Thief Caravan | Roams the King's Road | Gloam-spawn haul stolen beacon fires in cages; kill the escort to free the lamplighters |
| The Pyre-Walker | Wherever a Gloam Tide strikes | A giant of ash from snuffed beacons; relight beacons in the area to shrink it |

### Secret bosses (5)
| Boss | Unlock | Fight idea |
|---|---|---|
| The First Torch-bearer | The Vale secret under Old Watchfire | She fights with the two skill families you use least, which makes her fight a lesson |
| The Moth Court | Relight every street lamp in Last Bell | A swarm queen who splits into moths and re-forms wherever the light is brightest |
| The Gloam-Crowned Trio | Forge the three crown fragments from the world bosses at the Last Camp | Three corrupted story bosses in one arena (the Matron, the Bellwarden and the Sun-Priest). Drops the **Undying Ember**, a lantern core that never runs out |
| The Weeping Hearth | Bring a Rat Pup, a Cave Toad and a Glow Moth to the Homestead hearth on an Eclipse Night | A homely joke level: a haunted farmhouse of living furniture. **Old Tick, the Hearth-Clock** summons a wave with every chime |
| The Lightless Knight | Cross the bridge of light from the Broken Sky Bridge | A duel in darkness; dodge by watching the sparks on its blade |

Total: 10 story, 17 keep and dungeon, 10 field, 3 world and 5 secret, which makes 45, plus the 8 dragons below (Hoarwing among them).

### Dragons (8): the great bosses
*Added 2026-12-06 at Sir's request ("powerful dragon bosses with unique fighting"). Full research, attack tables, arenas and
animation budgets: `research_notes/Emberdeep dragon bosses/dragon_bosses.md`.*

Every dragon asks the player for **one thing no other boss asks for**. It teaches that thing safely in the first phase,
builds on it in the second, and pays it off in a last, desperate move. They all share one "dragon grammar" (an inhale before
breath, a hop with a shadow before a slam, a glance back before the tail), so a player who has met one can read the next.
Each one then adds its own word.

| # | Dragon | Element | Where | Level | The player's verb | Size |
|---|---|---|---|---|---|---|
| 1 | **Hoarwing** | Frost | Rimecrown Keep courtyard (Hollowpeak) | ~22 | Melt the frozen floor with fire; spare her for a Dragon Egg | 3.8 heroes tall, wings spread wider (built) |
| 2 | **Slagfin** | Ash and lava | The Glass Dunes, at night (Ashen Waste) | ~25 | Read the fin's wake in the ash; bait it to breach under glass pillars | Head 3×, body 18 tiles |
| 3 | **Fumewallow** | Marsh gas | Heron's Drown, a two-floor dungeon (Mirewood) | ~18 | Light its gas clouds from outside to blast it out | 3.5× |
| 4 | **Skerrywing** | Sea wind | The cliffs and Wreck Graveyard (Saltgrave Coast) | ~28 | Read the shadows of falling wreckage, use it as cover, bring it down with a flare | Wingspan 13 tiles |
| 5 | **Graftjaw** | Thorn and sap-fire | Rootmender Grove, a dungeon (Thornreach) | ~24 | Two heads: turn the flesh head's fire on the grafted one; burn the graft or cut its root | 5× |
| 6 | **Wickgorge** | Gloam, light-eater | Lamplighters' Ossuary (Hollow Capital) | ~36 | The light it swallows glows in its ribs; feed it false light until it chokes | 5× |
| 7 | **Stillheart** | Storm | The Storm Eye plateau, only in storms (Skyrift Isles) | ~43 | The calm eye of the storm follows it: fight up close; the iron spikes take its lightning | 4× |
| 8 | **The Daydrake** | Sun and eclipse | Sun's Core Rim (the Maw), secret | 50+ | Coiled round the dead sun; survive its sun pulses in the shade of its own body | 6×, seen in part |

**Rules every dragon fight keeps:**
- **The ground tells the truth.** Every attack paints its true shape on the ground and fills like a countdown. One danger style everywhere: a pale red-white rim, because Emberdeep's warm light means safety.
- **Fair to the dash.** A circle aimed at the hero is at most 4 tiles across with a 1.0 s warning, or 6 tiles with 1.5 s. Anything meant to be dashed through is at most 1.5 tiles thick, and a breath sweep turns no faster than about 45° a second.
- **Short flights.** At most a quarter to a third of the fight in the air, 4–8 s at a time. Dives come from off screen as a shadow that tracks, then locks. A lantern flare (or a Firebolt to the wings) always brings it down.
- **Weak points come to you.** After breath the head comes low, topples put it on the floor, and every part you can reach takes at least half damage. Breaking a horn or a wing makes the fight easier.
- **Roars never take control away.** At most a 0.6 s flinch, which a dash cancels. "Fear" shrinks your light, not your controls.
- **A boss camera.** It pulls out to 1.25–1.5 during a dragon fight (never past 1.0), and the hero shows as a silhouette when the dragon covers them.
- **Health from a time budget.** Field dragons last 3–5 minutes, keep and dungeon dragons 4–7, and the secret one 8–12. More health without new patterns only makes a fight drag.
- **Few and far apart.** At most one dragon per region, and never two dragon fights in a row. Earlier, lesser wild drakes (elites) teach the shared grammar.

**In the open world:**
- **Perches and sightings.** Field dragons rest at 3–6 perches and fly between them. You see them before you fight them: a shadow crosses the screen, wildlife flees, and you find burnt carcasses and wake lines in the ash.
- **When they come out.** Slagfin hunts at night, Skerrywing follows the tides, and Stillheart comes only in storms.
- **A slain dragon stays dead.** Its perch becomes a landmark. Rematches are the Maw's Echo Remnants.
- **On foot only.** Mounts bolt at a dragon's first roar.
- **Two of the eight can be spared:** Hoarwing (for the Dragon Egg) and one other the story chooses.

**Rewards:** each dragon drops its heart (a unique lantern core), scales for gear, and items from broken parts. Hoarwing's Heart keeps the lantern burning longer in the cold.

**Stormroc and Stillheart** are both storm fliers on the Skyrift Isles. Stormroc becomes Stillheart's herald, met first, and gets a different counter (it is driven down by hitting its wing-sails with fire), so the lightning rod belongs to Stillheart alone.

**Building them:** each dragon has one shared skeleton by body plan, with frame swaps for jaws, eyes and wings:
- four legs and wings: Hoarwing, Stillheart, Wickgorge, the Daydrake
- wyvern: Skerrywing
- burrower: Slagfin
- squat: Fumewallow
- rooted: Graftjaw

That is about 18–24 clips per dragon. SightForge draws the body parts at twice the pixel size, like the buildings. In Godot, combat.gd's telegraphs, rings, bolts and hit-stop already provide most of the parts a dragon fight needs. Hoarwing is built first.

---

## 11. Dungeons

### Kinds and where they are
| Kind | Real sites | Feel |
|---|---|---|
| Great keeps | Thornwall Keep, Saltgrave Fort, Rimecrown Keep, Kingsgate Castle, Ashwall Castle, the Sunken Palace | Layered, with many routes |
| Mines | The Emberdeep, the Cinder Pits, plus dens such as Old Ironsong Mine and the Old Glass Mine | Rails, lifts, ore veins, collapsed shafts |
| Crypts | Old Barrow, Sunken Chapel, the Catacombs, Gravewatch, Sorrowmere Crypts | Candles, ossuaries, bells |
| Caves | The Rat Warrens, Saltgrave Sea Caves, Hollow Oak Den, Thornmaw Burrows | Organic, branching |
| Sunken temples | The Drowned Bell, the Tide Temple, Solace, the Buried City | Water levels rise and fall |
| Ice caves | The Ice Caves | Slides, thin ice, frozen bodies |
| Lava forges | The Sunken Forges | Bellows, quench pools, moving crucibles |
| Shipwrecks | Wreck Graveyard | Tilting decks, holds, tides |
| Sky ruins | The Storm Eye | Wind, gaps, lightning rods |
| The descent | The Spiral Stair | A gauntlet around the dead sun |
| Small dens | All 44 lairs | 3–6 rooms, one story, one end chest |
| Shrine rooms | All 34 shrines | One room, one light puzzle, one upgrade |

### Great keeps
Each great keep is a dungeon in itself:

- **Approach:** you fight through an outer approach (gate, walls, siege camp).
- **Routes:** two or three wings can be taken in any order, and shortcuts open from the far side.
- **Rest:** there is a rest fire inside.
- **Bosses:** a mini-boss guards each wing, and the keep lord waits at the end.
- **After clearing:** the keep flips to a friendly outpost you can build in (section 8). Its banners change on the world map, and the nearest road gets safer.

### Small dens: a ruin over every hill
Each mainland region gets roughly 12 interiors (2–3 named dungeons, a crypt or keep, 5 dens and 4 shrine rooms), so something is enterable every 20–40 seconds of walking. Each den has:

- **A small story** with a reward at the end. Fennick's Cellar is a farmer who hid his family from the Gloam; the Weeping Culvert is a drowned lamplighter's last round.
- **Rewards:** a boss-key fragment for the region's story arena, so dens feed the region boss (five lairs per region, as the report suggests), plus an end chest.
- **A lasting change:** clearing a den permanently thins the spawns nearby, until a Gloam Tide reclaims it.

### Environmental storytelling rules
- Every interior has a **last light**: a cold lantern, a short note (40 words at most) and a skeleton posed by what happened.
- Trails tell the rest: dropped items lead toward the end, a barricade was rebuilt and broken again, and tally marks count the days someone waited.
- Rooms read in one glance at top-down scale, using fewer, larger props rather than scattered specks.

### Strange places with a twist (one per region)
| Place | Region | The twist |
|---|---|---|
| The Smiling Farm | Cinderfall Vale | A family eats dinner in perfect darkness, polite and happy. They are Guttered who do not know it, and they attack only if you light their table |
| The Second Moon | The Mirewood | A lantern is hung so high that Reedwick thinks it is the moon. The old man who climbs up to light it each night needs an heir |
| The Dry Wreck | Saltgrave Coast | A dry ship sits on a cliff top far from water. The crew's last log says they sailed here |
| The Warm Room | Hollowpeak | A warm chamber inside the Ice Caves holds a sleeper who wakes once per game and asks what year it is |
| The Glass Garden | The Ashen Waste | Pilgrims turned to glass at the moment of the Sunfall. One statue is missing; you find it for sale in Glasshaven |
| The Singing Tree | The Thornreach | Its fruits sing the last words of the people hanged from it |
| The Honest Mimic | The Hollow Capital | A Coffer Mimic runs a real shop. It trades fairly and eats thieves |
| The Kite Graveyard | The Skyrift Isles | Hundreds of kites are tangled on one stack, each carrying a letter |
| The Set Table | The Sunken Isles | A drowned dining room. One chair is dry, with your name on the place card |
| Your Own Grave | The Maw | A fresh grave with your name and tomorrow's date. Dig it up for a reward |

### How dungeons are built
- **Flow graphs plus hand-made rooms:** each dungeon kind has 4–8 flow graphs of room types (start, fight, loop, puzzle, last light, rest, boss). Pools of hand-made rooms fill the graphs, and loops are built first. Shops, secrets and companion rooms are added by node injection.
- **Caves** use cellular automata with a flood-fill to reconnect regions. Decoration can use wave-function collapse with a safe fallback.
- **Hand-made where it counts:** great keeps, story arenas and the ten odd places are fully hand-made.
- **Entrance records:** each interior is a separate pocket stored as `{dungeon_id, sub_seed, generator_version, cleared_state}`. Its footprint matches the hill or ruin outside, and the exit faces the way you came in.
- **The Underdeep:** under each region lies a cave layer laid out as the region's inverse, so mountains above become valleys below. Several dens and dungeons connect through it.

### Rewards
- **Bosses:** Sunshards, one guaranteed drop per boss and chase items.
- **Lairs and dens:** boss-key fragments, region ores and materials that only the world provides.
- **Elites:** Pet Eggs.
- **Stories:** lore pages, and rescued people who grow the towns.
- **Light gamble:** a dungeon run with your light low pays more.

---

## 12. World life

### Day, night and weather
- **Three danger states:**
  - **Ember-day:** wildlife and weak Gloam-spawn are out, and camps and lairs are visible.
  - **Dusk:** packs leave their lairs, and lamplighters walk their rounds.
  - **Night:** darkness-empowered spawns, roaming field bosses and lit lamps that the Gloam attacks.
- **Weather follows the light rule:**
  - Rain shrinks your light and douses torches (the Mirewood).
  - Fog hides the sea lanes (Saltgrave Coast).
  - Snow cuts sight and cold drains oil (Hollowpeak).
  - Ash storms blind you near fissures (the Ashen Waste).
  - Gusts and lightning strike the Skyrift Isles.
- **Weather changes places, not just colour:** Lanternmoss on a rainy night hangs extra lanterns and its market moves under the stilts. Last Bell at dusk is the only time the Ash Market opens. Some encounters appear only in fog.

### Wildlife, ecology and hunting
- **Food chains:** Sleetfangs hunt goats, Ember Vultures circle carcasses, herons spear eels and Gloom Owls take hares.
- **The Gloam as a signal:** herds flee from it, which shows you where the danger lies. Animals that linger near Gloam pools turn into Gloam-touched variants.
- **Fights you didn't start:** wildlife fights Gloam-spawn, and Ash Moths swarm any creature that carries light. Corpses and burnt ground from these fights make the world feel lived in.
- **Hunting:**
  - A quiet utility sling and the thrown-spear charged attack let you hunt.
  - Track with a scout pet, or lure animals with bait and light.
  - A clean kill on an animal that never saw you gives a perfect pelt.
- **What you hunt for:**
  - Fat renders into lamp oil, linking hunting to the core resource.
  - Hides become armour dyes and pet beds.
  - Bones become charms, and meat becomes meals with short buffs.
- **One storied beast per region**, each a named trophy for Huntsman's Lodge or your trophy brazier:
  - Old Greyflank (a Vale stag) and the Reed Queen (a Mirewood heron).
  - Saltjaw (a seal bull) and Whitehorn (a Hollowpeak ram).
  - The Dune Patriarch (a wild Glassback) and the Pale Elk (the Thornreach).
  - Cloudrunner (a Skyrift goat).

### Road encounters
They fire along the King's Road and the Crown Way, at most one every 3–4 minutes of travel and never twice in a row of the same kind. Most can be ignored.

1. A castaway or lifeboat; rescue them and they move into a town.
2. A lamplighter attacked at a road lamp.
3. A broken-down caravan, which might be a Hush ambush.
4. A Guttered mother still singing to an empty cradle.
5. A duelist who heard about you.
6. A merchant selling one strange item.
7. A stranger who claims to be the Torch-bearer.
8. A deer chased by Sleetfangs; save it, or take the kill.
9. A pilgrim who asks to be escorted to a shrine.
10. A hanged man with a note pinned to him, the start of a short mystery.
11. A cart stuck in a ford.
12. A rival hunter after your region's storied beast.
13. Free Tide recruiters (if your Hearthright is low) or Bell Order alms-seekers (if it is high).
14. A sudden Gloam squall: the lights go out for 30 seconds.

### World events
- **Gloam Tide:**
  - **Cadence:** every 30–60 minutes, with a 5–10 minute warning.
  - **Effect:** one region's lights dim, elites spawn and special loot drops.
  - **Gate:** it first appears only after the first Region Dawn.
- **Eclipse Night:** about once per in-game week, every light dims. Sieges are harder, shadow pets can be tamed, and several secrets open.
- **Emberfall:** a chunk of sun-ember falls from the ash sky. Race to it before the Gloam smothers it.
- **Pacing director:** it watches your health, oil and recent deaths and keeps events on a rising and falling curve. Two presets: **Kindly Dusk** (long quiet gaps) and **Hungry Dark** (steady pressure).

### Merchants, caravans and roamers
- **Travelling merchants:** a tallow-seller who trades oil for hides, a cartographer who sells region maps (the map inks terrain only after you buy one or see it yourself), and a lens-grinder from Glasshaven.
- **Caravans:** Glasshaven caravans travel the King's Road between hubs. They take only roads lit by beacons, so lighting a region visibly fills its roads. You can escort them for Standing.
- **Roaming threats:** the field bosses above, the Lantern-Thief Caravan and the Gloam Herald. Persistent roamers are tracked as records when off-screen and caught up when their chunk reloads.

---

## 13. Build first

The order that makes the world feel alive soonest, all in Cinderfall Vale:

1. **The light mask and beacons.** Lighting a beacon pushes back the Gloam, inks the map and recolours the land. This is the core loop and the art direction together.
2. **Day, dusk and night**, with the three danger states and rain shrinking light.
3. **Wick's End** as a lit hub: services on one screen, 2–4 NPC states, the lamplighter's dusk round and window glow that reflects Standing.
4. **Pip and Ione** with the companion AI must-haves and the command wheel, plus Cinder in the lantern.
5. **The Vale roster:** Vermin, Guttered, Wickmoth, Strawhusk, Thistle Hog and Shades, with ground-decal tells and attack tokens. Then the Gloam Warden in the Emberdeep.
6. **Two dens and one shrine room**, each with a last light and an end chest, to prove the "ruin over every hill" rhythm.
7. **One roaming field boss** (Old Grudgeboar at night) and three road encounters on the King's Road.
8. **Wildlife:** deer, crows and fireflies, and herds that flee from Gloam pools.
9. **The Homestead camp:** the hearth plot, one station and the evening fire with companion banter. Then one telegraphed Hearth Siege.
10. **Then the Mirewood end to end**, as the first spoke.

---

## Open questions for the owner

- **Name clashes:** the generator's "Wyrmrest Keep" (World of Warcraft) and "Eastwatch Port" (Game of Thrones) are now **Rimecrown Keep** and **Thornmouth Port**. "Heartstone" (already in the browser game) is one letter from Blizzard's "Hearthstone": rename it (for example "Hearthshard"), or keep it?
- **Hero identity:** a fully created Torch-bearer (proposed here) or a fixed named hero?
- **Party size on phones:** two companions plus a pet, or one companion plus a called-in reinforcement?
- **Sea lanes:** the generator places only one lighthouse. Can each port get a harbour light so the beam-to-beam rule works everywhere?
- **The Hush as a joinable evil path:** in or out?
