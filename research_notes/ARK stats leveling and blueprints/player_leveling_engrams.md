# ARK Player Leveling, XP and Engram (Crafting-Unlock) Progression: ASE vs ASA vs Mobile

Scope note: Most numbers come from the community-maintained official wiki (ark.wiki.gg). I pulled the raw page data through the wiki API on 2026-11-28. Values are official-server multiplayer defaults unless labeled. Where the wiki's own pages disagree, the conflict is flagged. Engram totals in this file were computed by me from the wiki's engram tables, and are labeled "computed".

## 1. XP sources and how much each gives

### Takeaway
ARK has five XP channels: harvesting, crafting, killing, Explorer Notes, and tribe sharing. In practice almost all XP comes from killing high-level creatures, and the multiplier stack (notes 2x/4x, broths, etc.) multiplies it. Harvesting gives fractions of an XP per hit. Crafting XP scales with the recipe's resource cost: tiny for ammo, hundreds to thousands for big structures and saddles. Kill XP scales linearly with creature level: base × (1 + 0.1 × (level − 1)).

### Cited Findings
- **Five core methods:** Harvesting, Crafting, Hunting, Explorer Notes, and Tribe Work — [Leveling](https://ark.wiki.gg/wiki/Leveling)
- **Harvesting XP:** Wood/Stone with a Stone Hatchet = 0.3 XP per hit. Wood/Stone with a Stone Pick = 0.2 per hit. Fiber/Berries by hand = 0.2 per action — [Experience](https://ark.wiki.gg/wiki/Experience)
- **Crafting XP rule:** "The more resources that are needed in an Engram to craft something, the more experience that is gained." The wiki calls crafting the "Peaceful method", which can compete with hunting but becomes "very tedious" late-game — [Leveling](https://ark.wiki.gg/wiki/Leveling)
- **Crafting XP examples (per item):**
  - Ammo and intermediates: Stone Arrow 0.096, Sparkpowder 0.24, Gunpowder 0.2, Narcotic 8
  - Clothing and tools: Cloth Shirt 3.2, Spear 2.4, Stone Pick 1.6, Metal Pick 4, Compound Bow 20, Assault Rifle 140
  - Structures: Thatch Foundation 6, Wooden Foundation 37.2, Stone Foundation 54, Metal Foundation 92, Tek Foundation 200, Adobe Wall 11.6
  - Stations and storage: Campfire 14, Cooking Pot 78, Smithy 25, Refining Forge 74.4, Fabricator 132, Industrial Forge 20, Industrial Cooker 2,800, Vault 328, Cryofridge 292, Cryopod 45.4
  - Saddles and vehicles: Wooden Raft 375, Rex Saddle 344, Bronto Saddle 444, Bronto Platform Saddle 1,848
  - Weapons: Ballista Turret 480, Cruise Missile 972
  - Source: [Experience](https://ark.wiki.gg/wiki/Experience)
- **Crafting tips:** Early-game XP comes from mass-crafting Cloth Armor or Spears. During a note-buff window, craft Cooking Pots, which "give a large amount of XP for their cost". Mid-game XP comes from foundations and the Wooden Raft — [Leveling](https://ark.wiki.gg/wiki/Leveling)
- **Kill XP formula:** XP = BaseXP × (1 + 0.1 × (Level − 1)). A level 51 creature gives 6.0× base, a level 101 gives 11.0×, and a level 151 gives 16.0× — [Experience](https://ark.wiki.gg/wiki/Experience)
- **Base kill XP at level 1:**
  - Small creatures: Dodo 2, Dilophosaur 4, Parasaur 4, Raptor 12, Triceratops 16, Stegosaurus 20
  - Mid creatures: Megalodon 48, Mosasaurus 60, Carnotaurus 72, Allosaurus 72, Brontosaurus 88, Rex 120, Spino 240
  - Large creatures: Giganotosaurus 800, Carcharodontosaurus 3,000, Titanosaur 80,000
  - Alphas: Alpha Raptor 1,060, Alpha T-Rex 3,540
  - Bosses: Dragon, Megapithecus, Manticore and Rockwell 12,000 each
  - Source: [Experience](https://ark.wiki.gg/wiki/Experience)
- **Titanosaur kills:** A Titanosaur gives 80,000–112,000 XP, or 640,000–896,000 XP with stacked 2x + 4x note buffs — [Leveling](https://ark.wiki.gg/wiki/Leveling)
- **Swamp Cave run:** One run gives about 70,000 XP, or about 560,000 XP with both notes — [Leveling](https://ark.wiki.gg/wiki/Leveling)
- **Baby kills:** Killing a baby creature gives the same XP as killing an adult. Carcharodontosaurus babies (3,000 XP) are the best breedable source — [Leveling](https://ark.wiki.gg/wiki/Leveling)
- **Tribe XP:** Tribemates within 100 m of someone earning XP get 50% of that amount. Example: a 100 XP craft gives nearby members 50 XP — [Experience](https://ark.wiki.gg/wiki/Experience)
- **Rider XP:** Since ASE patch 172.3, a rider earns 50% of the XP their mount earns — [Experience](https://ark.wiki.gg/wiki/Experience)
- **Tame passive XP:** Tames get a passive "drip" of 0.66 XP per minute while a player is nearby. Tames in Cryopods get 1.05× that passive XP — [Experience](https://ark.wiki.gg/wiki/Experience)
- **Explorer Note buffs:** A regular note gives XP plus an "Explorer Note Found!" buff: 2x XP for 10 minutes. Extra notes extend the duration but do not stack the multiplier. Special notes (She Who Waits, and all notes under single-player settings) give 4x, which stacks with the 2x for 8x total — [Explorer Notes](https://ark.wiki.gg/wiki/Explorer_Notes)
- **What cancels the buff:** Dying or fast-travelling by bed cancels it. The double XP does not apply to XP shared to tribe members — [Explorer Notes](https://ark.wiki.gg/wiki/Explorer_Notes)
- **Other temporary player XP boosts:**
  - ??? / HLN-A special notes +300%
  - Velonasaur Stalk +50%
  - Broth of Enlightenment +50% for 20 minutes
  - Toilet +33%
  - Golden Hesperornis Egg +10%
  - Source: [Leveling](https://ark.wiki.gg/wiki/Leveling)
- **Patch history (ASE):** Patch 313.5 "Doubled harvesting, taming, and XP rates in the core game" — [Experience](https://ark.wiki.gg/wiki/Experience)
- **Patch history (ASA):**
  - 32.12: tamed dinos no longer award XP when killed
  - 59.5: Enraged Rex/Trike give 3x XP
  - 78.0: Lost Colony resource-cache enemies give 5x XP
  - Source: [Experience](https://ark.wiki.gg/wiki/Experience)
- **Mobile (Legacy) Pursuits:** Quest-like tasks award flat XP, for example 25, 50, 75 and 100 XP for the first tutorial tasks (craft and equip a Stone Pick, place a Campfire, etc.). Players stack multipliers on large Pursuit rewards; the wiki's example reaches a 15x total — [Mobile:Pursuits](https://ark.wiki.gg/wiki/Mobile:Pursuits)

### Inferences
- XP per unit of time rises across the game's eras:
  - Early levels come from crafting, harvesting and small kills. Levels 1–60 total only 17,700 XP, roughly 476 Wooden Foundations or about 227 Cooking Pots (computed).
  - Late levels effectively require kill XP from high-level or special creatures, times stacked buffs. Level 105 total (4.1M XP) ≈ 37–51 unbuffed Titanosaur kills, or about 44,500 Metal Foundations (computed).
- The "XP buff window" (collect notes, then do your biggest XP action) is a core player-created loop. It is a cheap design tool for an original game: a timed multiplier from an exploration pickup.
- Linear-in-level kill XP plus wild levels up to 150 means a level 150 Rex gives about 1,908 XP versus 120 at level 1 (computed). Hunting high-level wilds is the intended late-game XP path.

### Gaps
- I did not find a reliable figure for the flat XP an Explorer Note gives on pickup. One search snippet claimed "100 XP" but its source was unclear, so it is not included.
- Taming XP (XP for completing a tame) was not found on the pages retrieved.
- ASA-specific base XP values (as opposed to ASE wiki tables) were not separately documented. ASA appears to reuse ASE values, but this is unverified.

## 2. XP required per level, curve shape, and max player level (ASE / ASA / Mobile)

### Takeaway
The player XP curve has four phases:
- **Levels 2–60:** nearly linear, about +10 XP per level.
- **Levels 61–72:** a sharp transition.
- **Levels 73–105:** roughly geometric. Level 105 alone costs 640,000 XP. Total to 105 is about 4.1M versus 17.7k at level 60.
- **Ascension band:** extra levels are unlocked only by bosses, notes and chibis. They cost 110k–425k per level up to about 131, then 10M–85M per level.

The base cap is 105 everywhere except Legacy Mobile (100). Totals with all bonus levels:
- **ASA:** 245 (as of Aug–Oct 2026)
- **ASE:** 220 on Steam, 205 elsewhere
- **ARK: Ultimate Mobile Edition:** 195
- **Legacy ARK Mobile:** 100

### Cited Findings
- **Player XP table (multiplayer / official), from [Leveling](https://ark.wiki.gg/wiki/Leveling):**

| Level | XP needed | Cumulative XP |
|---|---|---|
| 2 | 5 | 5 |
| 5 | 30 | 70 |
| 10 | 90 | 450 |
| 20 | 190 | 1,900 |
| 30 | 290 | 4,350 |
| 40 | 390 | 7,800 |
| 50 | 490 | 12,250 |
| 60 | 590 | 17,700 |
| 61 | 1,150 | 18,850 |
| 65 | 1,554 | 25,462 |
| 70 | 6,800.71 | 46,804.82 |
| 73 | 9,286.02 | 73,000 |
| 75 | 13,000 | 98,000 |
| 80 | 21,000 | 184,500 |
| 85 | 33,508 | 323,189 |
| 90 | 60,172 | 566,358 |
| 95 | 98,000 | 971,538 |
| 97 | 130,000 | 1,213,538 |
| 99 | 190,000 | 1,558,538 |
| 100 | 240,000 | 1,798,538 |
| 101 | 300,000 | 2,098,538 |
| 102 | 370,000 | 2,468,538 |
| 103 | 450,000 | 2,918,538 |
| 104 | 540,000 | 3,458,538 |
| 105 | 640,000 | 4,098,538 |
| 106 | 110,000 | 4,208,538 |
| 110 | 200,000 | 4,848,538 |
| 115 | 425,000 | 6,473,538 |
| 116–130 | 400,000 each | 12,473,540 at 130 |
| 131 | 900,000 | 13,373,540 |
| 132–135 | 10,000,000 each | 53,373,540 at 135 |
| 140 | 10,674,740 | 106,747,100 |
| 150 | 20,000,000 | 261,747,100 |
| 160 | 30,000,000 | 494,747,100 |
| 170 | 40,000,000 | 849,747,100 |
| 175–220 | ~84,974,000 each | 4,928,515,072 at 220 |

- **Single-player settings:** The XP curve is much flatter after level 60. Cumulative XP is 160,435 at level 100 and 307,122 at level 105 (versus 1.8M and 4.1M in multiplayer). It reaches about 42M at level 220 — [Leveling](https://ark.wiki.gg/wiki/Leveling)
- **Max player level, ASA:** "as of August 28th 2026, the maximum player level is 245". The cumulative breakdown is:
  - Regular levels: 105
  - Alpha Overseer +15 → 120
  - Alpha Manticore +15 → 135
  - Scorched Earth Bob's Tall Tales notes +5 → 140
  - Alpha Rockwell +15 → 155
  - Aberration Bob's Tall Tales notes +5 → 160
  - Alpha King Titan +15 → 175
  - Extinction Bob's Tall Tales notes +5 → 180
  - Alpha Lost King (Lost Colony) +15 → 195
  - Alpha Corrupted Master Controller +15 → 210
  - Tides of Fortune notes +5 → 215
  - Both Alpha Krakens on Astraeos +15 → 230
  - All Explorer Notes on The Island and Scorched Earth +10 → 240
  - Chibi-Pet at level 6 +5 → 245
  - Source: [Leveling](https://ark.wiki.gg/wiki/Leveling). The [Ascension](https://ark.wiki.gg/wiki/Ascension) page also says 245 "as of October 2026".
- **Max player level, ASE:** 220 on Steam, 205 on the preaquatica branch and non-Steam platforms. The cumulative breakdown is:
  - Regular levels: 105
  - Alpha Overseer +15 → 120
  - Alpha Manticore +15 → 135
  - Alpha Rockwell +15 → 150
  - Alpha Corrupted Master Controller +15 → 165
  - Alpha Rockwell Prime +15 → 180
  - All Explorer Notes +10 → 190
  - All Fjordur Runes +10 → 200
  - Chibi-Pet +5 → 205
  - Steam only: Alpha Pygocentrus (Aquatica) +15 → 220
  - In ASE the King Titan gives no levels.
  - Source: [Leveling](https://ark.wiki.gg/wiki/Leveling); [Ascension](https://ark.wiki.gg/wiki/Ascension)
- **Max player level, ARK: Ultimate Mobile Edition:** 195. It uses the same base and boss structure as ASE (105 + five Alpha bosses at 15 each + notes 10 + chibi 5), but without Fjordur runes or Aquatica — [Leveling](https://ark.wiki.gg/wiki/Leveling)
- **Max player level, ARK: Survival Evolved Mobile (Legacy):** 100 (+99 regular level-ups), "without the need to defeat any Bosses" — [Leveling](https://ark.wiki.gg/wiki/Leveling)
- **Boss difficulty tiers:** Gamma gives +5, Beta +10 and Alpha +15 levels per boss. These are "Non-cumulative on identical bosses" (the highest difficulty beaten counts) — [Leveling](https://ark.wiki.gg/wiki/Leveling); [Specimen Implant](https://ark.wiki.gg/wiki/Specimen_Implant)
- **King Titan in ASA:** You must do Gamma, then Beta, then Alpha, because each fight requires the previous trophy. The full 15 levels come from Alpha even if the earlier cutscenes are skipped — [Ascension](https://ark.wiki.gg/wiki/Ascension)
- **ASE cap history:**
  - 174.0: 64 → 254.0: 104 → 257.0: cut to 100 when Ascension was introduced
  - 267.0: 115 → 275.0 (Aberration): 130
  - 280–284: +1 per patch → 135 (base cap 105)
  - 304.1: 140 (chibi) → 306.41 (Gen 1): 155 → 329.5 (Gen 2): 180
  - 346.14 (Fjordur): 190 → 355.3 (Scorched Earth ascension): 205 → 360.1 (Aquatica): 220
  - Source: [Leveling](https://ark.wiki.gg/wiki/Leveling)
- **Developer rationale for the 2017 cut to 100:** Patch v257 (May 2017) cut the cap from 105 to 100 and revamped the engram tree, refunding engram points. The community manager said engrams and levels had been added haphazardly ("irgendwie") and needed an overhaul considering meta and balance. He also said "105 was just a strange number" — [mein-mmo](https://mein-mmo.de/en/ark-update-lowers-level-cap-to-100-105-was-just-a-strange-number,153344)
- **Achievement:** "Maximum Survivor" is awarded at level 105 on ASE and level 135 on ASA — [Leveling](https://ark.wiki.gg/wiki/Leveling)
- **Wiki conflicts:**
  - The same Leveling page's "Character Levels" section still says the max is 205 (outdated) — [Leveling](https://ark.wiki.gg/wiki/Leveling)
  - The Specimen Implant page gives inconsistent intermediate totals (110/155/185/195/205) — [Specimen Implant](https://ark.wiki.gg/wiki/Specimen_Implant)
  - An earlier search snippet of the Leveling page showed ASA "210 as of Feb 2026", which indicates the ASA cap is rising as DLC and bosses are added — [Leveling](https://ark.wiki.gg/wiki/Leveling)

### Inferences
- **The XP to finish 100→105 (2.3M) exceeds the XP for all of levels 1–100 (1.8M)** (computed). The last five base levels are a deliberate long-tail grind.
- **Ascension levels cost less XP each than level 105.** Levels 106–131 cost 110k–900k each, then jump to 10M+. The real gate on levels 106–131 is boss and collectible completion, not XP, and the XP cost drops so that unlocking a boss reward feels immediately usable. Levels 132+ (10M–85M each) act as a pure XP sink for veterans.
- **Single-player gets a gentler curve.** Its curve is roughly 13× cheaper to level 105 (computed), and there are separate EP tables. ARK tunes the curve by mode rather than offering one curve.
- **Design pattern for an original game:** a soft cap (105) reachable by XP alone, plus "breakthrough" levels unlocked by milestones (bosses, collection sets, pet leveling). Each breakthrough raises the cap by a fixed chunk (+5/+10/+15 by difficulty tier).

### Gaps
- I found no evidence that ASA uses a different XP-per-level table from ASE; the wiki presents one table. ASA's exact values are unconfirmed.
- Why ASE levels 106–115 require less XP than level 105 is not explained by any source. It may be a legacy artifact of when 101–105 were added (patches 280–284).

## 3. Engram points per level, and total EP versus total engram cost

### Takeaway
Engram points (EP) per level step up every 10–13 levels in official multiplayer:
- 8 EP per level early
- 28 by level 50
- 40 at 60–72
- 50 at 73–86
- 60 at 87–98
- 70 at 99–116
- 80–100 in the ascension band

A level-105 multiplayer survivor has 3,494 EP. The base game's 434 engrams cost about 8,361 EP (computed), so a capped non-ascended player can learn only about 42% of the base tree. That forces specialization and tribe role-splitting. Single-player settings give enough EP to learn everything.

### Cited Findings
- **EP gained per level (multiplayer), with the cumulative total at the end of each range:**
  - L2–9: 8 each (64 at L9)
  - L10–19: 12 each (184 at L19)
  - L20–29: 16 each (344 at L29)
  - L30–39: 20 each (544)
  - L40–49: 24 each (784)
  - L50–59: 28 each (1,064)
  - L60–72: 40 each (1,584)
  - L73–86: 50 each (2,284)
  - L87–98: 60 each (3,004)
  - L99–116: 70 each (3,494 at L105; 4,264 at L116)
  - L117–140: 80 each (6,184 at L140)
  - L141–155: 90 each (7,534 at L155)
  - L156–195: 100 each (11,534 at L195)
  - Source: [Leveling](https://ark.wiki.gg/wiki/Leveling)
- **EP gained per level (single-player settings):**
  - 8 at L2–9, 14 at L10s, 18 at L20s, 24 at L30s, 28 at L40s, 36 at L50s, 50 at L60–72, 70 at L73–80, 80 at L81–86
  - 100 at L87–91, 110 at L92–96, 125 at L97–98, 135 at L99–101, 120 at L102–104, 220 at L105–116, 260 at L117–133
  - Cumulative: 5,239 at L105 and 12,079 at L133
  - Source: [Leveling](https://ark.wiki.gg/wiki/Leveling)
- **Past cap values:** At patch 257.0, the pre-Ascension cap of 100 gave "3144 max engram points". Patch 267.0's 15 ascension levels gave "1050 extra engram points". Patch 174.0 raised the cap to 64, "providing 120 additional Engram Points" — [Leveling](https://ark.wiki.gg/wiki/Leveling); [Engrams](https://ark.wiki.gg/wiki/Engrams)
- **Official multiplayer cannot learn everything:** "by default settings in multiplayer games the sum of all EP a Survivor can earn ... is lower than the total amount of all Engrams would require." In single player or with single-player settings "players can earn enough EP ... to learn all Engrams." Server admins can override EP per level or auto-unlock all engrams — [Engrams](https://ark.wiki.gg/wiki/Engrams)
- **Not every map has every engram:** By default some engrams can only be learned on particular maps, so a player must transfer characters to learn them — [Engrams](https://ark.wiki.gg/wiki/Engrams)
- **Engram totals (computed from the wiki's ASE engram tables):**
  - Base game: 434 engrams, 8,361 EP
  - Scorched Earth: 60 engrams, 600 EP
  - Aberration: 29 engrams, 557 EP
  - Extinction: 22 engrams, 373 EP
  - Genesis 1: 9 engrams, 239 EP
  - Genesis 2: 15 engrams, 497 EP
  - Grand total: about 569 engrams, about 10,627 EP
  - Source: [Engrams](https://ark.wiki.gg/wiki/Engrams)
- **Wiki conflict on EP after level 133:** The wiki note says EP "is meant to stop" after level 133, but a bug grants 1 point per level that reverts on restart. The same page's table lists 80–100 EP per level through level 195 — [Leveling](https://ark.wiki.gg/wiki/Leveling)
- **Community view (2017):** On official servers "it has always been impossible to learn all engrams". Solo players complained the 2017 changes ("one engram per level" after a forced wipe) left them "total screwed" without tribe-mates. Others said custom EP settings gave them "all I need, but not too fast" — [Steam discussion, June 2017](https://steamcommunity.com/app/346110/discussions/0/1368380934247649845)

### Inferences
- **Specialization ratio (computed):** 3,494 EP at 105 ÷ 8,361 EP base-tree cost ≈ 42%. Counting DLC engrams, it is about 33%.
- **The EP conflict changes the ascended picture.** If the wiki's per-level EP table holds, ascension levels close most of the gap (about 10,034 EP at 180, about 11,534 at 195). If the "stops at 133" note is right, the ceiling is about 5,624 EP. Either way, the "can't learn everything" pressure applies mainly to non-ascended players.
- **EP per level outpaces cost per engram early.** It grows from 8 to 70, while average engram cost per level bracket grows from about 4.5 to about 61 (see section 4). Players get about 1–2 engrams per level early, and about 1 high-tier engram per level late.
- **The ASE design creates natural tribe roles.** Builder, tamer/saddle-maker, gunsmith and so on each need different engram sets. An original mobile game wanting solo-friendliness might instead give enough EP for everything at cap, or add a respec.

### Gaps
- No ASA-specific EP-per-level table was found. ASA is presumed to match ASE (the wiki shows one table), but this is unverified.
- No ASA-specific grand total of engram costs (including ASA-only DLC like Lost Colony and Astraeos engrams) was found.

## 4. How engrams are organized: level gates, prerequisites, tiers, and example costs

### Takeaway
Engrams form a flat list with two gates:
- a minimum character level per recipe
- an EP cost

Some recipes also require prerequisite engrams, and some require several. Tiers emerge from level gates rather than explicit tier labels:
- **Primitive:** L1–20 (thatch, wood, stone tools, bow)
- **Stone / early metal:** L20–35 (Smithy, Refining Forge, Stone and Metal tools, Crossbow)
- **Metal / firearms:** L35–60 (metal building, Fabricator, Generator, guns)
- **Electronics / polymer / industrial:** L60–100 (Assault Rifle, turrets, Industrial Forge, Cryofridge, Riot armor)
- **Tek:** boss-gated, not EP-gated

EP costs rise with tier: average cost goes from about 4.5 EP at L1–10 to about 61 EP at L91–100 (computed).

### Cited Findings
- **Engram basics:** Engrams are permanent recipes. They are non-lootable, survive death and cross-ARK transfers, and take no inventory space. Level-1 engrams are pre-unlocked. Some engrams list multiple prerequisites; for example, Wooden Door requires both Thatch Door and Wooden Doorframe — [Engrams](https://ark.wiki.gg/wiki/Engrams)
- **Engram UI history (ASE):**
  - 217.0: double-click to learn; the engram window opens automatically after leveling up
  - 257.0: "Engram Tree revamp"
  - 257.22: "Learn Prerequisites" button disabled
  - 278.0: option to hide learned engrams
  - 322.14: see unlearned engrams in the crafting UI
  - Source: [Engrams](https://ark.wiki.gg/wiki/Engrams)
- **Example engrams by tier (level / EP / prerequisite), from [Engrams](https://ark.wiki.gg/wiki/Engrams):**
  - **Free at L1 (0 EP):** Note, Stone Pick, Torch.
  - **Primitive:**
    - Survival basics: Campfire 2/3, Spear 2/3, Stone Hatchet 2/3, Hide Sleeping Bag 4/3, Storage Box 4/6, Mortar and Pestle 6/6, Spyglass 7/2
    - Thatch building: Thatch Foundation 4/3, Thatch Wall 4/3
    - Gated items: Simple Bed 7/8 (needs Hide Sleeping Bag), Cooking Pot 8/9 (needs Campfire), Bow 10/11 (needs Slingshot)
    - Other: Wooden Club 8/4, Bola 9/8, Parasaur Saddle 9/9
  - **Wood / early:**
    - Wood building: Wooden Foundation 11/6 (needs Thatch Foundation), Wooden Wall 11/7 (needs Thatch Wall)
    - Clothing: Hide Shirt 15/6 (needs Cloth Shirt)
    - Storage: Large Storage Box 16/9, Preserving Bin 18/9
    - Mounts and vehicles: Wooden Raft 16/11, Trike Saddle 16/12, Raptor Saddle 18/9
  - **Stone / early metal:**
    - Tools: Metal Hatchet 20/6 (needs Stone Hatchet), Metal Pick 20/6
    - Stations: Smithy 20/18, Refining Forge 20/21 (needs Campfire)
    - Armor: Fur Chestpiece 23/16
    - Stone building: Stone Foundation 24/6 (needs Wooden Foundation), Stone Wall 24/8
    - Weapons: Crossbow 25/12 (needs Bow), Ballista Turret 29/25, Catapult Turret 31/25, Cannon 34/25
    - Firearms: Simple Pistol 34/15, Longneck Rifle 35/18 (both need Flare Gun)
    - Armor: Ghillie 33/11, Chitin Chestpiece 37/18
  - **Metal:**
    - Metal Water Reservoir 41/20, Greenhouse Wall 42/30
    - Metal building: Metal Wall 45/15 (needs Stone Wall), Metal Foundation 45/24 (needs Stone Foundation)
    - Grappling Hook 47/40
    - Fabricator 48/24 (needs Smithy)
    - Power: Electrical Generator 49/24, Electrical Cable Intersection 49/24
    - Lamppost 50/20, Industrial Grill 50/40
  - **Electronics / advanced firearms:**
    - GPS 52/21
    - Firearms: Fabricated Pistol 55/18, Pump-Action Shotgun 55/18, Assault Rifle 58/24 (needs Longneck)
    - Flak armor: Flak Chestpiece 56/18, Flak Helmet 56/20
    - Behemoth Gateway 57/28
    - Cooling: Refrigerator 60/20, Air Conditioner 61/21
    - Tranquilizer Dart 62/30, Industrial Grinder 64/45, C4 Charge 65/12, Transponder Tracker 66/30
  - **Industrial / endgame non-Tek:**
    - Defense: Auto Turret 68/40, Minigun Turret 94/80, Rocket Turret 99/100, Heavy Auto Turret 100/100
    - Rex Saddle 74/40, Vault 75/30, Compound Bow 79/40
    - Industrial Forge 80/90 (needs Refining Forge + Fabricator)
    - Gear: SCUBA Tank 81/35, Gas Mask 85/100
    - Chemistry Bench 82/65, Rocket Launcher 87/32
    - Food and storage: Cryofridge 88/60, Industrial Cooker 89/60
    - Mosasaur Platform Saddle 93/80, Shocking Tranq Dart 96/30, Riot Chestpiece 98/40
- **Engram count and EP by level bracket (base game, computed from [Engrams](https://ark.wiki.gg/wiki/Engrams)):**

| Level bracket | Engrams | Total EP | Average EP |
|---|---|---|---|
| L0–10 | 46 | 209 | 4.5 |
| L11–20 | 76 | 559 | 7.4 |
| L21–30 | 63 | 682 | 10.8 |
| L31–40 | 55 | 888 | 16.1 |
| L41–50 | 71 | 1,399 | 19.7 |
| L51–60 | 43 | 954 | 22.2 |
| L61–70 | 21 | 680 | 32.4 |
| L71–80 | 16 | 681 | 42.6 |
| L81–90 | 21 | 974 | 46.4 |
| L91–100 | 22 | 1,335 | 60.7 |

- **DLC engrams fit into the same level/EP grid:**
  - Scorched Earth: Preserving Salt 5/3, Clay 5/3, Tent 7/8
  - Aberration: Glow Stick 10/4, Portable Rope Ladder 15/7
  - Extinction: Cryopod 51/20, Tek Bridge 72/32, Unassembled Mek 91/38, M.D.S.M. 93/40, Cannon Shell 97/35
  - Source: [Engrams](https://ark.wiki.gg/wiki/Engrams)
- **Genesis 2 engrams require ascension levels:** Tek Canteen 101/6, Tek Crop Plot 104/32, Tek Surveillance Console 108/60, Tek Hoversail 112/45, Tek Bow 116/53, Tek Phase Pistol 118/55, Astrodelphis Starwing Saddle 135/60 — [Engrams](https://ark.wiki.gg/wiki/Engrams)
- **Gates are separate:** Level requirements gate engrams independently of EP. You can have points but be unable to learn an engram until the level is reached — [Steam discussion, 2017](https://steamcommunity.com/app/346110/discussions/0/1368380934247649845); [Mobile:Nirvana Tonic](https://ark.wiki.gg/wiki/Mobile:Nirvana_Tonic)

### Inferences
- **Tier transitions are signposted by station engrams** that unlock the next material processing step:
  - Smithy / Refining Forge at L20 (metal)
  - Fabricator at L48 (polymer and electronics)
  - Generator at L49 (power)
  - Industrial Forge at L80 / Chemistry Bench at L82 (mass production)
  
  A compact original design could use about 5 such "station keystones" to define its tiers.
- **Prerequisites are shallow.** Usually one predecessor in the same family (thatch → wood → stone → metal walls; bow → crossbow → compound bow; longneck → assault rifle). They express material upgrade paths rather than a deep tree.
- **The level-50 bracket has the most engrams** (71). The game front-loads breadth in mid-game and keeps late-game engrams few but expensive.

### Gaps
- The wiki engram tables are ASE-oriented. ASA changes to individual engram levels/EP and ASA-only engrams (Lost Colony, Astraeos, Dragontopia) were not compiled.

## 5. How Tek engrams (Tekgrams) are unlocked

### Takeaway
Tekgrams cost no EP:
- They are granted by defeating specific bosses.
- Each boss has Gamma, Beta and Alpha difficulties, and each difficulty has a minimum character level to enter the arena.
- Harder difficulties grant more Tekgrams and include all lower-tier ones.

A Tekgram is required to craft and to use Tek gear: you cannot equip a Tek Helmet you were given. Some "Tek-looking" Extinction and Genesis 2 items are normal level-gated engrams instead.

### Cited Findings
- **Boss gating:** "All Tek Tier objects (Excluding Extinction-exclusive Tekgrams, Cryopods and Cryofridge, and robotic creatures) requires defeating bosses in order to craft and use ... even if somebody gives you a Tek Helmet, you can't equip it". Tek structures can be placed without the Tekgram but need it to interact. Tek items use Element to craft and power — [Tek Tier](https://ark.wiki.gg/wiki/Tek_Tier)
- **Tier inheritance:** "Defeating any higher difficulty bosses will unlock all lower tier Tekgrams for that boss." Tek saddles can be ridden without the Tekgram, but their special functions (firing) require it — [Tek Tier](https://ark.wiki.gg/wiki/Tek_Tier)
- **Arena minimum levels (Gamma / Beta / Alpha):**
  - Broodmother 30 / 50 / 70
  - Megapithecus 45 / 65 / 85
  - Dragon 55 / 75 / 100
  - Manticore 55 / 70 / 95
  - Rockwell 60 / 75 / 100
  - Crystal Wyvern Queen 55 / 75 / 100
  - Corrupted Master Controller, Moeder and the Titans: level 1
  - Source: [Engrams (Tekgrams table)](https://ark.wiki.gg/wiki/Engrams)
- **Element awarded (Gamma / Beta / Alpha):**
  - Broodmother 20 / 56 / 148
  - Megapithecus 40 / 110 / 220
  - Dragon 80 / 220 / 440
  - Manticore 38 / 135 / 285
  - Rockwell 404 / 1,104 / 2,204
  - Source: [Engrams](https://ark.wiki.gg/wiki/Engrams)
- **Example Tekgram sources:**
  - Tek Replicator from almost every boss at every difficulty
  - Tek Foundation from all Broodmother difficulties
  - Tek Rifle from Beta/Alpha Megapithecus (and other Beta bosses)
  - Tek Railgun from the Desert Titan and Alpha Rockwell
  - Cloning Chamber and Tek Teleporter from Alpha bosses
  - Cruise Missile from Alpha Corrupted Master Controller
  - Source: [Engrams](https://ark.wiki.gg/wiki/Engrams); [Tek Tier](https://ark.wiki.gg/wiki/Tek_Tier)
- **No single map grants every Tekgram.** Ragnarok and Aberration have exclusives, so a full set requires bosses on multiple maps — [Tek Tier](https://ark.wiki.gg/wiki/Tek_Tier)
- **Alpha ascension extras:** In ASA, Alpha ascension on The Island also unlocks Tek Binoculars. In single-player settings, Alpha ascension unlocks the Tek ATV engram — [Ascension](https://ark.wiki.gg/wiki/Ascension)
- **Mindwipe does not clear Tekgrams** — [Mindwipe Tonic](https://ark.wiki.gg/wiki/Mindwipe_Tonic)
- **Legacy Mobile:** Tek and boss fights were available only through Dungeons — [ARK: Survival Evolved Mobile](https://ark.wiki.gg/wiki/ARK:_Survival_Evolved_Mobile)

### Inferences
- Tek is a parallel, achievement-based unlock track with three layers:
  - **Boss trophy** (requires artifacts and tribute farming)
  - **Difficulty tier** (more recipes per tier)
  - **Level floor** (prevents under-levelled carries)
  
  This decouples endgame recipes from EP economics. For a mobile design it is a clean way to make boss kills feel rewarding: unlock recipes, raise the level cap, and award currency (Element), all in one event.

### Gaps
- An ASA-specific Tekgram reward table (for example for Lost Colony and Astraeos bosses) was not compiled.

## 6. Explorer notes, chibi pets and the Specimen Implant

### Takeaway
- **Explorer notes:** collectibles that give XP, a timed XP multiplier (2x or 4x), and +10 max levels for collecting them all. ASA also adds +5 per map for the Bob's Tall Tales sets and +5 for Tides of Fortune.
- **Chibi-pets:** cosmetic pets leveled only by killing Alphas. Each chibi level gives +1 max player level, up to +5, and needs about 2.0M chibi-XP total.
- **Specimen Implant:** the in-fiction progression record. It changes appearance and text to show which bosses and difficulties you have beaten; the ascension levels themselves are tied to these boss records.

### Cited Findings
- **Note buffs and reward:** Explorer notes are on story maps (Island, SE, Aberration, Extinction, Gen 1, Gen 2, Lost Colony). Pickup gives XP and a 2x XP buff for 10 minutes; special notes give 4x, which stacks to 8x. "Collecting all explorer notes unlocks an additional 10 levels" — [Explorer Notes](https://ark.wiki.gg/wiki/Explorer_Notes)
- **Which notes count:**
  - ASE: all notes across Island, SE, Aberration, Extinction, Gen 1 and Gen 2 (plus Aquatica's non-pearl notes off the preaquatica branch) for +10
  - ASA: all notes on The Island and Scorched Earth for +10, plus +5 per Bob's Tall Tales set (SE, Aberration, Extinction) and +5 for Tides of Fortune
  - Source: [Leveling](https://ark.wiki.gg/wiki/Leveling)
- **Chibi leveling:** Chibi-Pets "can be leveled up five times by killing certain predators while having the pet equipped". Each level permanently raises the equipping survivor's max level by 1, up to 5. Only Alpha-type creatures award chibi-XP (Alpha Raptor/Carno/Rex/Megalodon, Alpha Deathworm, Astral variants, Enraged Lightning Rex, etc.). The Explorer Note buff does not affect chibi-XP — [Chibi-Pets](https://ark.wiki.gg/wiki/Chibi-Pets)
- **Chibi XP requirements:** L1→2: 30,000; L2→3: 105,000 (135,000 total); L3→4: 405,000 (540,000); L4→5: 465,000 (1,005,000); L5→6: 1,020,000 (2,025,000 total). A level-100 Alpha Raptor gives 5,777 chibi-XP on single-player settings — [Chibi-Pets](https://ark.wiki.gg/wiki/Chibi-Pets)
- **Chibi rules:** Multiple chibis do not extend the cap past +5. Chibis drop on death like normal items. Overseer, Manticore, Rockwell and King Titan kills reward 1/2/3 chibis on Gamma/Beta/Alpha — [Chibi-Pets](https://ark.wiki.gg/wiki/Chibi-Pets)
- **Chibi in ASA:** ASA patch 59.5 made Enraged Rex/Trike give "Alpha XP type to allow chibi leveling" — [Experience](https://ark.wiki.gg/wiki/Experience)
- **Specimen Implant:** It occupies the first inventory slot and is "involved in" inventory, crafting, leveling and engram unlocking. Its inventory item is cosmetic. After ascensions it changes appearance and text: Gamma/Beta/Alpha icons, an "Aberrant" glow for Rockwell, an attachment for the Corrupted Master Controller, a "Colonist" prefix for Lost Colony. Completing Extinction (ASE) replaces it with a "Homo Deus Record" that gives no extra level in ASE — [Specimen Implant](https://ark.wiki.gg/wiki/Specimen_Implant); [Ascension](https://ark.wiki.gg/wiki/Ascension)
- **Ascension upload:** Ascending typically uploads the character, losing Element and non-transferable items unless they are stashed on a tame first. Astraeos (ASA) ascension has no upload or cutscene — [Ascension](https://ark.wiki.gg/wiki/Ascension)
- **Mobile (Legacy) implants:** A "Creature Implant" is dropped by dead creatures and used, with Ancient Amber, to revive creatures at an Obelisk or Revival Platform. It is unrelated to player leveling — [Mobile:Creature Implant](https://ark.wiki.gg/wiki/Mobile:Creature_Implant)

### Inferences
- **These systems spread "level cap" rewards across exploration, combat and collection,** so a max-level character is a visible record of breadth: note sets, chibi leveling and boss tiers. The implant serves as a diegetic achievement badge.
- **Chibi XP is a separate meter fed only by elite kills.** The pattern (a pet that grows only from elite kills and permanently boosts the owner's cap) could inspire an original "companion growth unlocks player growth" mechanic.

### Gaps
- Total explorer note counts per map and the base XP per note pickup were not retrieved.

## 7. Mindwipe Tonic (respec) and the Mobile Nirvana Tonic

### Takeaway
- **Mindwipe Tonic:** a full respec. It refunds all engrams and EP, resets stat points, and returns you to level 1 while keeping your XP, so you immediately re-level and reallocate. It does not clear Tekgrams. On ASE officials it has a 24-hour real-time cooldown (since patch 293.100); earlier it was once per level.
- **Mobile Nirvana Tonic (Legacy):** the opposite trade. You lose all levels and XP but keep learned engrams. This was the only way to learn every engram on Mobile.

### Cited Findings
- **Effect:** Mindwipe "fully refunds all Engrams and Engram points of the survivor, as well as resetting the survivor's Stats ... It sets you back to level 1, but does not remove experience points, allowing you to level up to your previous level immediately." It cannot be force-fed to others — [Mindwipe Tonic](https://ark.wiki.gg/wiki/Mindwipe_Tonic)
- **Recipe:** 24 cooked prime meat (or equivalent), 200 Mejoberries, 72 Narcotics, 72 Stimulants, 20 Rare Mushrooms, 20 Rare Flowers, plus water. Made in a Cooking Pot or Industrial Cooker; 60 s craft — [Mindwipe Tonic](https://ark.wiki.gg/wiki/Mindwipe_Tonic)
- **Usage-limit history (ASE):**
  - 207.0: added
  - 259.0: once per level-up
  - 279.282 and 307.56: forced one-time respecs after balance changes
  - 293.100: once per 24 real-time hours
  - 310.62: warning before consumption
  - Private servers can set `bAllowUnlimitedRespecs=true`
  - Source: [Mindwipe Tonic](https://ark.wiki.gg/wiki/Mindwipe_Tonic)
- **Tekgrams survive:** "Mindwipe Tonic upon consumption will not clear Tekgrams" — [Mindwipe Tonic](https://ark.wiki.gg/wiki/Mindwipe_Tonic)
- **Players only:** Mindwipe resets the player to level 1 with XP kept, and "does not work on creatures" — [Leveling](https://ark.wiki.gg/wiki/Leveling)
- **ASA creature respec:** Creature respec in ASA uses the Makeshift Megalab and costs 90% of the creature's current XP (patch 59.5: "Experience removed ... reduced to 10% of current XP") — [Experience](https://ark.wiki.gg/wiki/Experience)
- **Mobile Nirvana Tonic:** It "wipe[s] your Survivor back to Level 1, losing all Experience, but retaining all of your previously unlocked Engrams", so new EP can go into engrams you lacked. The recipe comes from completing the Cave of the Immune and tributing its artifact. It was the solution to the "Engram Enigma" contest, "the only way for a single player to unlock every Engram in the game at once" — [Mobile:Nirvana Tonic](https://ark.wiki.gg/wiki/Mobile:Nirvana_Tonic); [Mobile:Engrams](https://ark.wiki.gg/wiki/Mobile:Engrams)
- **Community view of the 2017 limit:** Solo players criticised the 2017 once-per-level limit because they could no longer mindwipe to swap engram loadouts on demand; waiting for a level "may take ages" — [Steam discussion, June 2017](https://steamcommunity.com/app/346110/discussions/0/1368380934247649845)

### Inferences
- **Keeping XP on Mindwipe makes it a pure loadout swap,** not a punishment. The cost is the recipe (rare resources) plus the cooldown.
- **Nirvana is a "prestige" mechanic:** reset the level, keep the unlocks. Together the two are a design pair: respec (same budget, new allocation) versus prestige (more total unlocks for re-grinding).

### Gaps
- No ASA-specific changes to Mindwipe's cooldown or recipe were found. The wiki page is ASE-labeled.

## 8. ARK Mobile (Legacy, 2018) and ARK: Ultimate Mobile Edition (2024): how progression changed for phones

### Takeaway
**Legacy ARK Mobile (2018, Island only):**
- Leveling was simplified to a hard cap of 100, with no boss or ascension levels.
- Bosses and Tek moved into instanced Dungeons, with Artifacts traded at Obelisks for blueprints.
- Quest-like Pursuits and Daily Pursuits award XP.
- Monetization accelerated progression: Primal Pass gave permanent 2x XP; Ancient Amber bought instant-crafting stations, buffs and some engrams.
- Nirvana Tonic offered a prestige path to all engrams.

**ARK: Ultimate Mobile Edition (Dec 2024):** a near-full port of ASE progression. Max level is 195 with the same boss and ascension structure, and the ARK Pass subscription gives bonus XP.

### Cited Findings
- **Legacy Mobile basics:** Released June 14, 2018 (iOS/Android), free-to-play, by Grove Street Games. One map (The Island), no DLC — [ARK: Survival Evolved Mobile](https://ark.wiki.gg/wiki/ARK:_Survival_Evolved_Mobile)
- **Legacy Mobile level cap:** 100, "without the need to defeat any Bosses" — [Leveling](https://ark.wiki.gg/wiki/Leveling)
- **Legacy Mobile differences from standard ARK:**
  - "Dungeons are the only way to get Tek and fight Bosses"
  - "Artifacts are tributes for getting Blueprints or items at the Obelisks"
  - Taming rate set to 1.75
  - Tame cap of 40 in single-player or 12 per tribe member (up to 120)
  - Tame Chronicling instead of Cryopods
  - Source: [ARK: Survival Evolved Mobile](https://ark.wiki.gg/wiki/ARK:_Survival_Evolved_Mobile)
- **Legacy Mobile engrams:** EP from leveling, but "the player only gains a certain amount of engram points in 100 levels, you cannot unlock all engrams ... unless you use the Nirvana Tonic". Mobile-exclusive engrams use the same level/EP format:
  - Navigation Kit 1/0, Sail Plume 16/12, Alarm Clock 21/12, Stone Battlement 32/12, Water Valve 40/18, Dodo Arrow 42/15
  - Metal Battlement 58/25, Toxicant Arrow 62/46, Dodo Cultivator Bit 64/52, Revival Platform 65/30
  - Dodo Decimation Bit 86/130, Geopolymer Cement Foundation 90/35, Geopolymer Cement Pillar 91/35
  - Source: [Mobile:Engrams](https://ark.wiki.gg/wiki/Mobile:Engrams)
- **Primal Pass ($4.99/month or $39.99/year):** "permanent 2x XP boost", +50% tame slots, reserved server slots, and access to Primal-Pass-only servers "in which all Mobile crafting stations are turned off", among other perks — [Mobile:Primal Pass](https://ark.wiki.gg/wiki/Mobile:Primal_Pass); [ARK: Survival Evolved Mobile](https://ark.wiki.gg/wiki/ARK:_Survival_Evolved_Mobile)
- **Ancient Amber and Crafting Stations:** Ancient Amber is a premium currency for "instant-crafting structures, character buffs, and other special consumables" (15 for $0.99, 50 for $2.99, 200 for $9.99). Crafting Stations are purchasable structures that sell items, some at higher quality, each with its own currency bought with Amber. The purchase list includes engram-type entries gated by level (for example L25, L50, L75) — [Mobile:In-App Purchases](https://ark.wiki.gg/wiki/Mobile:In-App_Purchases)
- **Pursuits:** Quests that give XP rewards, for example 25–100 XP for the first tutorial tasks, and more for Artifact pursuits. Single-player gets a more tutorialized pursuit set. Players stack multipliers (Explorer Note pursuit 4x, ad buff or Primal Pass 2x, "Intense Focus", Broth) up to 15x (18x in PvP zones) — [Mobile:Pursuits](https://ark.wiki.gg/wiki/Mobile:Pursuits)
- **UME basics:** Released December 18, 2024, free base game. It aims for "an experience similar to the PC and console editions" with all ASE canonical maps plus Ragnarok. Its currency is Keys, and players can sleep through the night in a bed — [ARK: Ultimate Mobile Edition](https://ark.wiki.gg/wiki/ARK:_Ultimate_Mobile_Edition)
- **UME pricing:** ARK Pass €5.99/month or €59.99/year; expansions also sold individually (SE €6.99, Genesis 1 €11.99, etc.) — [ARK: Ultimate Mobile Edition](https://ark.wiki.gg/wiki/ARK:_Ultimate_Mobile_Edition)
- **UME level cap:** 195. That is 105 base, plus Alpha Overseer, Manticore, Rockwell, Corrupted Master Controller and Rockwell Prime at 15 each, plus all Explorer Notes 10 and chibi 5 — [Leveling](https://ark.wiki.gg/wiki/Leveling)
- **UME press release:** ARK Pass at $4.99/month or $49.99/year. It includes all current and future expansions, a God Console for single-player console commands, "Bonus XP in all game modes" (amount unstated), monthly free Keys, and exclusive server access. Grove Street Games developed it; Snail Games published with Studio Wildcard — [Gamespress press release](https://www.gamespress.com/ARK-ULTIMATE-MOBILE-EDITION-AVAILABLE-NOW-FOR-FREE-ON-IOS-AND-GOOGLE-P)
- **Legacy official servers:** Official support ended January 22, 2023 — [ARK: Survival Evolved Mobile](https://ark.wiki.gg/wiki/ARK:_Survival_Evolved_Mobile)

### Inferences
- **Legacy Mobile kept the engram system.** The simplifications were in the content around it:
  - one round-number cap (100) with no ascension bands
  - boss and Tek content packaged as replayable instanced Dungeons
  - a guided quest layer (Pursuits) giving discrete XP rewards
  - paid accelerators (2x XP subscription, premium-currency shortcuts)
- **UME reversed most of Legacy's simplification** in favour of PC parity, monetizing through subscription and expansions rather than changing curves.

### Gaps
- I found no source detailing whether Legacy Mobile's base-game engram EP costs or the XP curve differed from PC.
- UME's exact ARK Pass XP multiplier was not found.
- Touch-UI specifics for the engram screen (for example auto-learn or recommended unlocks) were not found in the sources retrieved.

## 9. Design rationale and community critique: what is satisfying or grindy

### Takeaway
**Players and guides praise:**
- the flexibility of multiple XP paths (peaceful crafting versus hunting)
- note-buff "power windows"
- the big jumps from boss-gated ascension

**They criticize:**
- the extreme late curve (90→105, where crafting stops being viable)
- the official EP shortfall, especially for solo players who can't share engrams
- respec limits

Fast official leveling largely comes from coordinated tribes (XP sharing, note runs, boosting), so solo pacing is much slower.

### Cited Findings
- **Wiki on crafting:** Crafting is the safe or peaceful path, but "gaining the materials by harvesting can make it very repetitive", and late-game crafting "can become very tedious" — [Leveling](https://ark.wiki.gg/wiki/Leveling)
- **Developer rationale (2017):** The v257 overhaul was justified as fixing an engram and level system that had grown haphazardly, rebalanced around "meta and balance" — [mein-mmo](https://mein-mmo.de/en/ark-update-lowers-level-cap-to-100-105-was-just-a-strange-number,153344)
- **Solo-player complaints (2017):** Solo players argued the official EP limit and respec restrictions disadvantage them, since tribes divide engrams among members. Some predicted the design favours big tribes and alliances. Others said custom server EP settings were the fix, giving "all I need, but not too fast" — [Steam discussion, June 2017](https://steamcommunity.com/app/346110/discussions/0/1368380934247649845)
- **Tribe leveling (Feb 2020):** A two-year player noted alpha tribes reaching level 90–100 in a day on a 3x server, while they found level 62 (Argentavis saddle) hard in one day. Replies credited tribe boosting, XP sharing, note runs, swamp-cave farming, crafting foundations/narcotics, and group Alpha kills. One said level 100 "will come in a matter of hours" with a large tribe — [Steam discussion, Feb 2020](https://steamcommunity.com/app/346110/discussions/0/3896114186161031804)
- **Player-made XP routines:** Community leveling guides centre on stacking buffs (2x + 4x notes) before a Titanosaur kill or Swamp Cave run, and on killing hatchling Carcharodontosaurus or Giganotosaurus babies for "easy leveling" — [Leveling](https://ark.wiki.gg/wiki/Leveling)
- **ASA expands progression beyond levels.** The Skill Tree, introduced with the Lost Colony DLC:
  - skill points come from milestones (3 tasks each; each completed milestone grants 3 points)
  - skills cost 1–6 points and have tiers (for example 10% / 20% / 30%)
  - milestone tasks range from "Harvest 2,500 Berries" and "Tame 1 Herbivore" to "Kill 5 Alpha Creatures" and "Defeat Gamma Broodmother"
  - Source: [Skill Tree](https://ark.wiki.gg/wiki/Skill_Tree)

### Inferences
- **Satisfying elements to keep in an original design:**
  - visible, frequent early levels with an engram pick each level
  - station keystone unlocks that change what you can build
  - exploration pickups that grant timed XP multipliers
  - boss kills that pay out several reward types at once (cap increase, recipes, currency, cosmetic badge)
- **Grindy elements to avoid or soften:**
  - the late-curve spike: level 105 alone costs 640,000 XP versus 590 for level 60 (about 1,085× per level). It is about 36× the entire 1–60 total of 17,700 (computed)
  - an EP budget below total cost with only time-gated respec, which punishes solo or experimental play
  - critical recipes locked to specific maps or bosses
- **ASA's Skill Tree shows Wildcard itself added a second, task-driven progression currency** (milestones → skill points) alongside XP/EP. That suggests the developers saw value in goal-directed progression beyond the raw XP grind. This is an inference; no developer statement was found.

### Gaps
- I could not retrieve Reddit threads directly. The critique relies on Steam forums (2017, 2020) and wiki commentary, so recent ASA-era player sentiment on leveling and engrams is under-sampled.
- No official Studio Wildcard design post explaining the XP curve's shape or the EP-shortfall philosophy was found beyond the 2017 v257 comments.
