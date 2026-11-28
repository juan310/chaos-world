# Borrow ARK's Formulas, Cut Its Grind

ARK runs almost every progression system on a few short formulas that are easy to copy. Survivors gain a flat +10 per stat point. Every creature stat comes from one equation. A tame's bonus levels are `floor(level × TE / 2)`. Babies inherit each stat on a 55/45 coin flip and have a 7.31% chance to mutate. Gear quality is one continuous roll, capped on official servers at 298% weapon damage and 4.96× base armor ([Creature stats calculation](https://ark.wiki.gg/wiki/Creature_stats_calculation); [Blueprint](https://ark.wiki.gg/wiki/Blueprint)). The grind comes from the timers and curves wrapped around that math, not from the math itself. Level 105 alone costs 640,000 XP, more than levels 1–100 combined. A max-level survivor can afford only about 42% of the base recipe tree. A level-150 Rex tamed on raw meat takes 4 h 20 min and 394 narcotics. One usable mutation costs roughly 150 eggs ([Leveling](https://ark.wiki.gg/wiki/Leveling); [Rex](https://ark.wiki.gg/wiki/Rex); [Mutations](https://ark.wiki.gg/wiki/Mutations)). ASA keeps ASE's math almost unchanged, with three main differences: Movement Speed can't be leveled on official servers, mutations are stored in their own counter, and the player cap is 245 ([ARK: Survival Ascended](https://ark.wiki.gg/wiki/ARK:_Survival_Ascended)). ARK's phone history is the closest precedent. Legacy Mobile (2018) cut the cap to 100, fixed taming at 1.75×, moved bosses into timed dungeons and sold extra tame slots. Ultimate Mobile Edition (2024) went back to matching the PC/console version ([ARK: Survival Evolved Mobile](https://ark.wiki.gg/wiki/ARK:_Survival_Evolved_Mobile)). Primal Pixel should keep the formulas and the randomness players can see (wild stat rolls, quality bands, mutation colour changes). It should shrink the timers toward ARK's own single-player speed-ups: babies grow 35× faster and eggs hatch 9× faster ([Server configuration](https://ark.wiki.gg/wiki/Server_configuration)). One caveat applies throughout. The main source, ark.wiki.gg, documents ASE, so ASA values are assumed to be the same unless labelled.

**How to read this report**

- **[ASE]** = ARK: Survival Evolved, the original game.
- **[ASA]** = ARK: Survival Ascended, the remaster.
- **[Legacy Mobile]** = ARK: Survival Evolved Mobile (2018).
- **[UME]** = ARK: Ultimate Mobile Edition (Dec 2024), a mobile port of ASE.
- Unlabelled numbers are ASE official-server defaults at 1× rates. ASA is presumed to match.
- **(computed)** = arithmetic from cited formulas. **[unverified]** = a single weak source, a search snippet, or sources that disagree.
- Notes were gathered on 2026-11-28 from ark.wiki.gg (raw page source), the ARK Smart Breeding source code, the official server config files, Steam threads and press coverage.

---

## Survivors start at 100 in every bar and gain 10 per point

**Key numbers** ([Human](https://ark.wiki.gg/wiki/Human))

| Stat | Level 1 | Per point |
|---|---|---|
| Health | 100 | +10 |
| Stamina | 100 | +10 |
| Oxygen | 100 | +20 |
| Food | 100 | +10 |
| Water | 100 | +10 |
| Weight | 100 | +10 |
| Melee | 100% | +5% |
| Move speed | 100% | +1.5% [ASE]; off [ASA official] |
| Fortitude | 0 | +2 |
| Crafting Skill | 100% | +10% |
| Torpidity | 200 pool | not levelable |

- One level-up = one stat point.
- Injured below 30 HP: no sprinting, no jumping, no stamina regen.
- Weight: you slow down from 50% load, can't sprint or jump at 85% (Encumbered), and can't move at 100%. You can never carry more than 2× your Weight stat.
- Food or Water at zero: about −1 HP every 5 s, and torpor rises.
- Underwater you lose about 3 Oxygen per second. Natural healing is under 0.5 HP per second.

```
MeleeHit = WeaponBase × Quality% × Melee%
           × PlayerDamageMult
  # 90 × 150% × 200% × 2.0 = 540
BreathSec ≈ Oxygen / 3     # 100 O2 ≈ 33 s
KO_at     = 50 + FortitudePoints (torpor)
MaxCraftBonus = CraftingSkill% / 20
  # 100% skill → 5%
```

ARK splits survivor stats into two families. "Pool" stats add a flat amount per point: +10, or +20 for Oxygen, which drains about 3 per second underwater. "Efficiency" stats add a percentage: +5% Melee, +10% Crafting Skill ([Human](https://ark.wiki.gg/wiki/Human); [Oxygen](https://ark.wiki.gg/wiki/Oxygen)). Melee multiplies weapon and tool damage and also raises harvest yield, but does nothing for ranged weapons ([Melee Damage](https://ark.wiki.gg/wiki/Melee_Damage)). A level-105 survivor has **104 points**. Putting all of them into one stat gives 1,140 HP or carry weight, 620% melee, or about 12 minutes of breath (computed). The wiki calls a point in Water "a waste of a point" for most players, which shows that not every bar needs to be levelable ([Water](https://ark.wiki.gg/wiki/Water)).

The survival bars feed into each other. Using stamina makes you lose water faster. Regenerating stamina or health burns food. Cold drains food faster and heat drains water faster. An empty bar turns into HP loss and torpor ([Stamina](https://ark.wiki.gg/wiki/Stamina); [Food](https://ark.wiki.gg/wiki/Food); [Status effects](https://ark.wiki.gg/wiki/Status_effects)). At −1 HP per 5 s, a fresh 100-HP survivor has roughly **8 minutes** between an empty bar and death, ignoring regeneration (computed). There is also a hidden "constipation" state. When the food icon turns grey, every drain speeds up until the survivor poops, and the survivor eventually does so automatically ([Food](https://ark.wiki.gg/wiki/Food)). Food heals over time rather than refilling instantly, and anything above the maximum is wasted. No source gives a per-second base drain rate for Food or Water.

Weight and torpor use thresholds rather than smooth curves. Speed starts dropping at 50% load (about 75% speed at 75% load). At 85% you are Encumbered and can't sprint or jump. At 100% you can't move. Patch 181.1 set the absolute carry limit at 2× the Weight stat ([Weight](https://ark.wiki.gg/wiki/Weight); [Status effects](https://ark.wiki.gg/wiki/Status_effects)). Players have a 200-point torpor pool but pass out at **50 torpor**, plus 1 per Fortitude point since ASE patch 280.114. They wake only when torpor drains back to 0 ([Torpidity](https://ark.wiki.gg/wiki/Torpidity); [Fortitude](https://ark.wiki.gg/wiki/Fortitude)). An ASA Steam thread claims 30 Fortitude puts the knockout at 80 torpor, which would mean +1 per point of the Fortitude value rather than per level-up point **[unverified, conflicts with the wiki]** ([Steam ASA discussion](https://steamcommunity.com/app/2399830/discussions/0/3975051362885274748)). Each Fortitude point also adds 4.5 cold and 4.5 heat insulation. Resisting hypothermia at −5 °C needs at least 200 insulation, so Fortitude alone can't replace clothing and fires ([Fortitude](https://ark.wiki.gg/wiki/Fortitude)).

Crafting Skill is the stat that links survivors to gear. Each craft from a blueprint rolls a random bonus between 0 and `CraftingSkill% / 20`. The bonus applies only to the part of the blueprint's stat above base. A 150% blueprint with a 10% roll becomes `100% + 50% × 1.10 = 155%`. Items crafted from engrams (ordinary learned recipes) get no bonus ([Crafting Skill](https://ark.wiki.gg/wiki/Crafting_Skill)). The maximum rises 0.5% per point: 107% at 204 points, 114.5% at 219. The minimum stays at zero, so even a maxed crafter gets uneven results. Old patch notes from when the stat was introduced conflict across wiki pages ("33% for 100 points" versus "up to 64%"); the current rule replaces both **[historical values conflict]** ([Crafting](https://ark.wiki.gg/wiki/Crafting)).

**[ASA]** keeps the same per-point values for Health, Stamina and Weight (+10), Melee (+5%) and Fortitude (+2) ([GameRant](https://gamerant.com/ark-survival-ascended-best-pvp-stats/)). The big change is that Movement Speed can't be leveled on official servers. The ASA-only setting `bAllowSpeedLeveling` defaults to False ([Server configuration](https://ark.wiki.gg/wiki/Server_configuration)). Server hosts can scale each stat with settings such as `PerLevelStatsMultiplier_Player[7]=2.0`, which doubles Weight per point. Mindwipe Tonic resets all stat and engram points but keeps your XP. Official servers allow it once per 24 hours ([Mindwipe Tonic](https://ark.wiki.gg/wiki/Mindwipe_Tonic)). **[Legacy Mobile] and [UME]:** no source lists different per-point values; both are presumed to match ASE **[unverified]**.

---

## Level 105 alone costs more XP than levels 1 to 100 combined

**Key numbers: player XP curve [ASE multiplayer]** ([Leveling](https://ark.wiki.gg/wiki/Leveling))

| Level | XP for that level | Total XP |
|---|---|---|
| 10 | 90 | 450 |
| 30 | 290 | 4,350 |
| 50 | 490 | 12,250 |
| 60 | 590 | 17,700 |
| 61 | 1,150 | 18,850 |
| 75 | 13,000 | 98,000 |
| 90 | 60,172 | 566,358 |
| 100 | 240,000 | 1.80M |
| 105 | 640,000 | 4.10M |
| 106–131 | 110k–900k each | 13.4M |
| 132–220 | 10M–85M each | 4.93B |

**Max player level**

| Version | Cap |
|---|---|
| [ASA], as of Aug 28, 2026 | 245 |
| [ASE] Steam | 220 |
| [ASE] other platforms | 205 |
| [UME] | 195 |
| [Legacy Mobile] | 100, no bosses needed |

```
KillXP = BaseXP × (1 + 0.1 × (Level − 1))
  # a level-151 kill = 16× base
TribeShare = 50% to tribemates within 100 m
RiderShare = 50% of the mount's XP
```

- Harvesting: 0.2–0.3 XP per hit.
- Crafting, per item: Stone Arrow 0.096, Cooking Pot 78, Rex Saddle 344, Industrial Cooker 2,800.
- Explorer Note pickup: 2× XP for 10 min. Special notes give 4×, which stacks to 8×.
- Extra levels for beating bosses: +5 / +10 / +15 on Gamma / Beta / Alpha difficulty.

The curve has four phases. Levels 2–60 rise almost linearly, about +10 XP per level; the cost of level L is close to `10 × (L − 1)`. Levels 61–72 jump sharply. Levels 73–105 grow roughly geometrically. A final "ascension" band unlocks only through bosses, note collections and a pet ([Leveling](https://ark.wiki.gg/wiki/Leveling)). The 2.3M XP from level 100 to 105 is more than the 1.8M for levels 1–100, and level 105 costs **about 1,085× as much as level 60** (computed). Oddly, ascension levels 106–131 cost less each (110,000–900,000 XP) than level 105, because the real gate there is beating bosses, not XP. Levels 132 and up (10M–85M each) are pure XP sinks for veterans. Single-player settings flatten the curve: 307,122 total XP to level 105, about 13× cheaper (computed).

XP comes from five sources: harvesting, crafting, hunting, Explorer Notes and sharing within a tribe ([Leveling](https://ark.wiki.gg/wiki/Leveling)). Harvesting pays fractions of a point per hit. Crafting pays by resource cost, which made Cooking Pots and foundations the classic early grind. Levels 1–60 equal roughly 476 Wooden Foundations (computed) ([Experience](https://ark.wiki.gg/wiki/Experience)). Late levels effectively need high-level kills. A Titanosaur gives 80,000–112,000 XP, or 640,000–896,000 with stacked note buffs, and a Swamp Cave run gives about 70,000. Players built their own "buff window" routine around this: collect Explorer Notes for 2× and 4×, then do your biggest XP action. Dying or fast-travelling by bed cancels the buff ([Explorer Notes](https://ark.wiki.gg/wiki/Explorer_Notes)). Tribes level much faster than solo players. One Steam player reported top tribes reaching level 90–100 in a day on a 3× server ([Steam discussion, 2020](https://steamcommunity.com/app/346110/discussions/0/3896114186161031804)).

Base kill XP conflicts between wiki pages. The Experience page lists a level-1 Rex at 120 XP and a Dodo at 2. The species pages list 30 and 0.5, a consistent 4× gap ([Experience](https://ark.wiki.gg/wiki/Experience); [Rex](https://ark.wiki.gg/wiki/Rex)). So a level-150 Rex is worth either 1,908 or 477 XP before server multipliers (computed) **[unverified; probably a hidden game multiplier]**.

Level caps grow with each expansion. ASE's cap rose from 64 (patch 174.0) to 220 (Aquatica). In 2017 a cap of 105 was cut to 100, with the community manager saying "105 was just a strange number" ([mein-mmo](https://mein-mmo.de/en/ark-update-lowers-level-cap-to-100-105-was-just-a-strange-number,153344)). ASA's 245 adds up like this ([Leveling](https://ark.wiki.gg/wiki/Leveling)):

- 105 from normal leveling.
- +15 for each of seven Alpha boss fights: Overseer, Manticore, Rockwell, King Titan, Lost King, Corrupted Master Controller, and both Astraeos Krakens.
- +5 for each of three Bob's Tall Tales note sets, plus +5 for the Tides of Fortune notes.
- +10 for all Explorer Notes on The Island and Scorched Earth.
- +5 for a level-6 Chibi pet.

The ASA cap was 210 in February 2026 and keeps rising with new content. Chibi pets level only from Alpha creature kills and need about 2.0M of their own XP for all five levels ([Chibi-Pets](https://ark.wiki.gg/wiki/Chibi-Pets)).

**[ASA]** also adds a second kind of progress, the Lost Colony Skill Tree. Each milestone is a set of 3 tasks, from "Harvest 2,500 Berries" to "Defeat Gamma Broodmother". Finishing one grants 3 skill points, and skills cost 1–6 points in tiers such as 10% / 20% / 30% ([Skill Tree](https://ark.wiki.gg/wiki/Skill_Tree)). Other ASA XP changes: killing tamed creatures no longer gives XP (patch 32.12), and Enraged Rex and Trike give 3× XP (patch 59.5) ([Experience](https://ark.wiki.gg/wiki/Experience)). ASA appears to reuse ASE's XP table **[unverified]**.

---

## A max-level survivor can afford only 42% of the recipe tree

**Key numbers: engram points (EP) [ASE multiplayer]** ([Leveling](https://ark.wiki.gg/wiki/Leveling); [Engrams](https://ark.wiki.gg/wiki/Engrams))

Engrams are ARK's learnable recipes; EP are the points you spend to learn them.

| Levels | EP per level | EP total by end |
|---|---|---|
| 2–9 | 8 | 64 |
| 10–19 | 12 | 184 |
| 20–29 | 16 | 344 |
| 30–39 | 20 | 544 |
| 40–49 | 24 | 784 |
| 50–59 | 28 | 1,064 |
| 60–72 | 40 | 1,584 |
| 73–86 | 50 | 2,284 |
| 87–98 | 60 | 3,004 |
| 99–105 | 70 | 3,494 |

- Base game: 434 engrams costing 8,361 EP. Including expansions: about 569 engrams and 10,627 EP (computed).
- At level 105 you have 3,494 EP, enough for **about 42%** of the base tree (computed).
- At level 60 you have 1,104 EP against 4,691 EP of engrams already unlocked by level, **about 24%** (computed).
- Average engram cost: 4.5 EP at levels 1–10, 61 EP at levels 91–100 (computed).
- Tek recipes ("Tekgrams") cost 0 EP and come from bosses.

**Crafting stations that open each tier**

| Level | Station | Opens |
|---|---|---|
| 20 | Smithy, Refining Forge | metal |
| 48 | Fabricator | guns, electronics |
| 49 | Electrical Generator | power |
| 80 | Industrial Forge | mass smelting |
| 82 | Chemistry Bench | mass chemistry |

Engrams are permanent recipes with two separate gates: a minimum character level and an EP cost. Having points doesn't help until you reach the level ([Engrams](https://ark.wiki.gg/wiki/Engrams)). Level-1 engrams such as the Stone Pick and Torch are free. Prerequisites are shallow, usually one earlier recipe in the same material line. Examples are Thatch → Wooden → Stone → Metal foundations, and Bow (L10, 11 EP) → Crossbow (L25, 12 EP) → Compound Bow (L79, 40 EP). Tiers come from the level gates rather than explicit labels:

- Primitive: up to about level 20.
- Stone and early metal: 20–35.
- Metal and firearms: 35–60.
- Electronics and industrial: 60–100.
- Tek: gated by bosses.

The level 41–50 bracket has the most engrams (71), so ARK offers the most variety in the mid-game and keeps late recipes few and expensive (computed).

The EP shortfall is deliberate. The wiki states that on default multiplayer settings, the EP you can earn is less than the total engram cost, while single-player settings give enough to learn everything ([Engrams](https://ark.wiki.gg/wiki/Engrams)). The gap pushes tribe members into roles such as builder, saddle-maker and gunsmith. After the 2017 overhaul, solo players complained it left them "total screwed" without tribemates ([Steam discussion, 2017](https://steamcommunity.com/app/346110/discussions/0/1368380934247649845)). Some engrams can only be learned on certain maps, so a full set requires moving your character between maps. The wiki contradicts itself on EP beyond level 133: one note says EP stops there, while its table lists 80–100 EP per level up to 195 **[conflict]** ([Leveling](https://ark.wiki.gg/wiki/Leveling)).

Tek recipes run on a separate, achievement-based track. Tekgrams cost no EP and come from beating bosses. Beating a harder difficulty also grants all the easier tiers' Tekgrams, and you can't craft or even equip Tek gear without the matching Tekgram ([Tek Tier](https://ark.wiki.gg/wiki/Tek_Tier)). Each difficulty has a minimum level to enter the boss arena and pays out Element, ARK's endgame resource:

| Boss | Min level G/B/A | Element G/B/A |
|---|---|---|
| Broodmother | 30 / 50 / 70 | 20 / 56 / 148 |
| Megapithecus | 45 / 65 / 85 | 40 / 110 / 220 |
| Dragon | 55 / 75 / 100 | 80 / 220 / 440 |
| Manticore | 55 / 70 / 95 | 38 / 135 / 285 |
| Rockwell | 60 / 75 / 100 | 404 / 1,104 / 2,204 |

([Engrams](https://ark.wiki.gg/wiki/Engrams))

One boss kill therefore pays several kinds of reward at once:

- recipes;
- Element;
- higher max level (+5 / +10 / +15);
- a visible change to the Specimen Implant, the in-game item that records which bosses you've beaten ([Specimen Implant](https://ark.wiki.gg/wiki/Specimen_Implant)).

Some Tek-looking items, such as Cryopods and the Cryofridge, are normal engrams instead ([Tek Tier](https://ark.wiki.gg/wiki/Tek_Tier)).

Respec and prestige are a matched pair. Mindwipe Tonic refunds all engrams and stat points and drops you to level 1, but keeps your XP, so you can re-level instantly. It doesn't clear Tekgrams, and since patch 293.100 ASE official servers limit it to once per 24 real hours ([Mindwipe Tonic](https://ark.wiki.gg/wiki/Mindwipe_Tonic)). **[Legacy Mobile]**'s Nirvana Tonic did the reverse: you lost all levels and XP but kept learned engrams. It was "the only way for a single player to unlock every Engram in the game at once" ([Mobile:Nirvana Tonic](https://ark.wiki.gg/wiki/Mobile:Nirvana_Tonic)). **[ASA]** lets you respec a creature in the Makeshift Megalab at a cost of 90% of its current XP ([Experience](https://ark.wiki.gg/wiki/Experience)). The engram tables are ASE-based. ASA-only engrams (Lost Colony, Astraeos) were not compiled **[gap]**.

---

## One formula turns wild luck and tame effort into every creature stat

**The formula** ([Creature stats calculation](https://ark.wiki.gg/wiki/Creature_stats_calculation))

```
Vw  = B × (1 + Lw × Iw × IwM)        # wild
Vpt = (Vw × TBHM × (1 + IB × 0.2 × IBM)
       + Ta × TaM)
      × (1 + TE × Tm × TmM)          # tamed
V   = Vpt × (1 + Ld × Id × IdM)      # leveled
```

- B = base value. Lw = wild levels in that stat. Ld = levels the player spent after taming.
- TE = taming effectiveness. IB = imprint (0–1). Ta, Tm = taming bonuses. TBHM = a species' tamed-health multiplier.
- Iw, Id = per-level increases. Anything ending in M = a server multiplier.

**Default per-point growth, most species** ([Base creature statistics](https://ark.wiki.gg/wiki/Base_creature_statistics))

| Stat | Wild point | Tamed point |
|---|---|---|
| Health | +20% of base | +5.4% of tamed value |
| Stamina | +10% | +10% |
| Oxygen | +10% | +10% |
| Food | +10% | +10% |
| Weight | +2% | +4% |
| Melee | +5% | +1.7% |
| Speed | 0 (wasted) | +1–3% [ASE ground]; none [ASA] |
| Torpor | +6% of base every level | never |

**Example base values**

| Species | Health | Weight | Bite | Torpor |
|---|---|---|---|---|
| Dodo | 40 | 50 | 5 | 30 |
| Raptor | 200 | 140 | 15 | 180 |
| Parasaur | 200 | 480 | 12 | 150 |
| Pteranodon | 210 | 120 | 18 | 120 |
| Argentavis | 365 | 400 | 25 | 600 |
| Ankylo | 700 | 250 | 50 | 420 |
| Doedicurus | 850 | 250 | 32 | 800 |
| Rex | 1,100 | 500 | 62 | 1,550 |

([Dodo](https://ark.wiki.gg/wiki/Dodo); [Raptor](https://ark.wiki.gg/wiki/Raptor); [Parasaur](https://ark.wiki.gg/wiki/Parasaur); [Rex](https://ark.wiki.gg/wiki/Rex); [Argentavis](https://ark.wiki.gg/wiki/Argentavis))

**Wild level odds, official difficulty** ([Level weighing](https://ark.wiki.gg/wiki/Level_weighing))

| Levels | Chance |
|---|---|
| 5–25 | 54% |
| 30–60 | 27% |
| 65–100 | 13.5% |
| 105–150 | 5.5% |

The wiki's Rex example shows how the pieces combine. Base 1,100 HP, 5 wild points, 12 player-spent points and 82% TE give `(1100 × 2 + 0.07) × 1.648 = 3,625.7 HP` ([Creature stats calculation](https://ark.wiki.gg/wiki/Creature_stats_calculation)). Now take a level-150 Raptor with 37 wild Health points (25 natural plus 12 from taming bonus levels) and 40 player-spent points. It reaches about **5,309 HP**. With 30 wild and 40 player-spent points in Melee it reaches about **507% melee**, so its 15-damage bite hits for roughly 76 (computed). Official servers sharply reduce player-spent Health and Melee. The multipliers (`IdM`) are 0.2 and 0.17, so a tamed Health point is worth 5.4% instead of the species' raw 27%. Single-player settings roughly double that ([Server configuration](https://ark.wiki.gg/wiki/Server_configuration)).

Wild points matter more, for two reasons. Per point, a wild Health level adds 20% of base while a tamed one adds 5.4% of the tamed value. That is a 3.7× gap in rate for Health and 2.9× for Melee (5% vs 1.7%) (computed). More important, only wild levels pass to offspring. They build up across generations, while player-spent levels end with the creature ([Breeding](https://ark.wiki.gg/wiki/Breeding)). The taming bonuses are mostly cosmetic: the Health one works out to 0.07 HP. The Melee bonus is the only one with real impact: +7 percentage points plus a 17.6% multiplier, which applies in full only at 100% TE ([Taming](https://ark.wiki.gg/wiki/Taming)).

Species differ through base values and a few exceptions, not separate growth tables. Nearly every species uses the same template, and the exceptions are deliberate:

- Flyers get 5% Stamina per wild point instead of 10%.
- The Pteranodon gets only 3% per tamed Health point.
- The Argentavis gets more per tamed point in Health and Melee (6.075% and 2.55%).
- Some species get a 0.9 tamed-health multiplier (Brontosaurus, Doedicurus, Pteranodon), and the Quetzal 0.85.

([Creature stats calculation](https://ark.wiki.gg/wiki/Creature_stats_calculation); [Pteranodon](https://ark.wiki.gg/wiki/Pteranodon))

How hard a creature is to knock out comes from one setting, its torpor: `torpor = base × (1 + 0.06 × (level − 1))`. A level-150 Rex has 15,407 torpor ([Rex](https://ark.wiki.gg/wiki/Rex)).

Wild levels are cheap to generate and drive the hunt for good creatures. Each level above 1 adds one point to a random stat. Bonus levels from taming are also random, with no stat favoured ([Leveling](https://ark.wiki.gg/wiki/Leveling); [Taming](https://ark.wiki.gg/wiki/Taming)). On official servers most species spawn at levels 5–150 in steps of 5. Tek creatures spawn at 6–180, and Wyverns and Rock Drakes up to 190 ([Difficulty](https://ark.wiki.gg/wiki/Difficulty)). The game first picks one of four level bands by weight (1, 0.5, 0.25 and 0.1), then a level inside it. That makes an exact level 150 roughly **1 in 185 spawns** (computed, assuming an even pick within the band). Maps such as The Center, Ragnarok and Valguero push rolls toward the top of each band ([Level weighing](https://ark.wiki.gg/wiki/Level_weighing)). In ASE a high-level creature can still waste points in Speed, where wild points do nothing ([Movement Speed](https://ark.wiki.gg/wiki/Movement_Speed)).

**[ASA]** removes Movement Speed leveling on official servers for all creatures, wild and tamed, so speed becomes a fixed trait of each species ([ARK: Survival Ascended](https://ark.wiki.gg/wiki/ARK:_Survival_Ascended)). ASA also:

- gave the Morellatops a Water stat;
- let the Jerboa spawn above level 1;
- stopped some species from getting points in Oxygen they never use (Kaprosuchus, per a patch-note search snippet) ([34.49](https://ark.wiki.gg/wiki/34.49)).

The wiki shows one stat block per species, so ASA base values are presumed equal to ASE **[unverified]**. ASA does rebalance some species, though: the 2026 Araneo rework raised all its base stats except Oxygen.

---

## Kibble tames a level-150 Rex in 17 pieces instead of 130

**Key numbers: level-150 Rex at 1× taming** ([Rex](https://ark.wiki.gg/wiki/Rex); TE computed with the [ASB formula](https://github.com/cadon/ARKStatsExtractor/blob/master/ARKBreedingStats/Taming.cs))

Kibble is a crafted taming food made from eggs; Exceptional is the tier the Rex prefers.

| | Exceptional Kibble | Raw Meat |
|---|---|---|
| Pieces | 17 | 130 |
| Time | 36 min | 4 h 20 min |
| Narcotics | none listed | 394 |
| TE (computed) | ~98.7% | ~55.2% |
| Bonus levels | +74 | +41 |

Knocking it out (15,407 torpor) takes 172 bow tranq arrows, 98 crossbow tranq arrows, 70 tranq darts or 35 shocking darts.

**Taming math** ([Module:TamingTable](https://ark.wiki.gg/wiki/Module:TamingTable); [ASB Taming.cs](https://github.com/cadon/ARKStatsExtractor/blob/master/ARKBreedingStats/Taming.cs))

```
affinityNeeded = A0 + A_inc × level
foodAffinity   = itemAffinity × 4
                 × TamingSpeedMult
pieces  = ceil(affinityNeeded / foodAffinity)
seconds = ceil(pieces × foodValue
               / foodDrainPerSec)
TE      = 1 / (1 + ineffectiveness
               × pieces / foodAffinity)
bonusLevels = floor(level × TE / 2)
  # max +74 at level 150
```

**Affinity per food item:** Kibble 400 · Raw Mutton 187.5 · Raw Prime Meat 150 · Raw Meat 50 · Crops 40 · Mejoberry 30 · Cooked Meat 25 · Berries 20 · Raw Fish 20 ([Module:TamingTable/food](https://ark.wiki.gg/wiki/Module:TamingTable/food))

ARK has two ways to tame. In **knockout taming** you knock the creature out by filling its torpor with clubs, slingshots, tranq arrows or darts. You keep it down with Narcoberries (about 8 torpor each), Narcotics (40) or Bio Toxin (80), and feed it until its affinity bar fills. If it wakes up, all progress and the food in its inventory are lost ([Taming](https://ark.wiki.gg/wiki/Taming)). In **passive taming** you feed an awake creature at intervals. The first feeding binds it to you, TE drops only if it takes damage or starves, and walking too far away resets progress. A knocked-out creature eats only once its hunger has dropped far enough: 20 points for berries, 50 for meat and 80 for kibble by default. It waits for its preferred food if that is in its inventory, so **the food you load sets both how long the tame takes and how good it is**.

Better food wins on every count. In the TE formula, the penalty for each piece is divided by that food's affinity. A few high-affinity pieces barely lower TE, while dozens of low-affinity pieces nearly halve it. A level-150 Raptor takes 7 Simple Kibble at about 98.6% TE (+73 levels), versus 51 Raw Meat at about 55.6% (+41) (computed). Kibble needs eggs, so players must tame egg-laying creatures first, which ties taming to farming and crafting ([Egg](https://ark.wiki.gg/wiki/Egg)). Slow foods also cost narcotics, because bigger, higher-level creatures shake off torpor faster. A level-150 Rex loses 2.51 torpor per second and wakes fully in 1 h 43 min unless topped up ([Rex](https://ark.wiki.gg/wiki/Rex)). Bonus levels top out just under +50%: `floor(150 × 0.999 / 2) = 74`, so a level 150 becomes 224 and a level-180 Tek creature becomes 269 ([Taming](https://ark.wiki.gg/wiki/Taming)).

Server rates change how long it takes, not how the system works. On 2026-11-28 the live official config files for both ASE and ASA set taming, XP and harvesting to 2.0 ([ASE dynamicconfig](http://arkdedicated.com/dynamicconfig.ini); [ASA dynamicconfig](https://cdn2.arkdedicated.com/asa/dynamicconfig.ini)). That date falls inside the Turkey Trial 2026 event (Nov 25 – Dec 1), whose official rate is 2× ([Turkey Trial 2026](https://ark.wiki.gg/wiki/ARK:_Turkey_Trial_2026)). The 2× is therefore probably the event, not the normal rate **[unverified]**. At 2×, the level-150 Rex needs 9 kibble (about 19 min) or 65 Raw Meat (about 2 h 10 min at about 83% TE) (computed). The `× 4` in the food formula is a fixed boost added in August 2020, separate from the server setting ([ASB Taming.cs](https://github.com/cadon/ARKStatsExtractor/blob/master/ARKBreedingStats/Taming.cs)).

**[ASA]** adds new ways to tame rather than changing the math. The Giganotosaurus can't be knocked out normally any more. You start an "Apex Challenge" with an offering crafted from Alpha trophies, and its torpor can't go above 50% until it becomes enraged and you survive the enraged phase ([ARK: Survival Ascended](https://ark.wiki.gg/wiki/ARK:_Survival_Ascended)). ASA also adds unique passive tames (Shastasaurus, Ceratosaurus, Deinosuchus and others). Its wild babies spawn alongside their parents and can be claimed at their wild level once the parent is dead or tamed ([Wild babies](https://ark.wiki.gg/wiki/Wild_babies)). The wiki taming tables are for ASE, and ASA values for classic species are presumed unchanged **[unverified]**. **[Legacy Mobile]** fixed taming at 1.75× and kept an older kibble system. Its separate mobile taming table could not be accessed ([Taming](https://ark.wiki.gg/wiki/Taming)).

---

## Tames gain 88 more levels under a hard cap of 450

**Key numbers** ([Leveling](https://ark.wiki.gg/wiki/Leveling); [Taming](https://ark.wiki.gg/wiki/Taming))

- Levels you can add after taming: **88**. This was 38 at patch 174.0 and 73 before the Genesis Part 2 expansion. Titans and the Mek can't be leveled.
- Typical max: 150 wild + 74 bonus + 88 = **312**. Tek creatures: 180 + 89 + 88 = 357. The wiki says 349, which neither the current nor the old rule produces **[conflict]**.
- Hard cap: **450**, or 500 for Genesis creatures and the Dinopithecus. Tames over the cap are deleted on server restart (`DestroyTamesOverLevelClamp=450`).
- Passive XP: 0.66 per minute while a player is nearby, ×1.05 in a cryopod. Riders get 50% of their mount's XP.

**Creature XP curve [multiplayer]**

| Levels added | XP for that level | Total XP |
|---|---|---|
| 1 | 10 | 10 |
| 10 | 100 | 550 |
| 30 | 300 | 4,650 |
| 50 | 4,994 | 41,000 |
| 60 | 50,000 | 275,000 |
| 70 | 380,000 | 2.08M |
| 88 | 2,468,220 | 22.2M |

The creature curve mirrors the player curve. It costs a flat 10 XP more per level through level 30, then explodes, so most tames reach about +60 quickly and the last 20 levels are a long grind. XP needed depends only on levels gained since taming, not on the level the creature was tamed at. Single-player settings flatten the total to 1.78M ([Leveling](https://ark.wiki.gg/wiki/Leveling)). Tames earn XP almost entirely from kills, using the same `BaseXP × (1 + 0.1 × (level − 1))` formula as players. The passive trickle is negligible: 0.66 per minute is about 950 XP per day (computed) ([Experience](https://ark.wiki.gg/wiki/Experience)). XP boosters exist. A Golden Hesperornis Egg gives +500% to small creatures, and a nearby Lystrosaurus gives +35% ([Leveling](https://ark.wiki.gg/wiki/Leveling)).

The 138-level gap between a typical 312 and the 450 cap leaves room for bred and mutated creatures. The deletion rule stops runaway stat inflation and exploits, but it is harsh. Tames over the cap disappear at restart unless stored in a cryopod, and babies born over it vanish instantly ([Leveling](https://ark.wiki.gg/wiki/Leveling); [Server configuration](https://ark.wiki.gg/wiki/Server_configuration)). Serious breeders aim for a bred level of about 362 so that all 88 added levels still fit ([Mutations](https://ark.wiki.gg/wiki/Mutations)). **[ASA]** is presumed to use the same 88 and 450, since the cap setting is listed as present in ASA. No ASA source confirms the 88 **[unverified]**. **[Legacy Mobile]** tied the tamed cap to difficulty: 450, or 600 on Brutal ([Difficulty](https://ark.wiki.gg/wiki/Difficulty)).

---

## One usable mutation costs roughly 150 eggs

**Key numbers** ([Breeding](https://ark.wiki.gg/wiki/Breeding); [Mutations](https://ark.wiki.gg/wiki/Mutations); [Imprinting](https://ark.wiki.gg/wiki/Imprinting))

- Female mating cooldown: **18–48 h** for most species. Males have none.
- Twins 10%, triplets 2%.
- Inheritance, per stat: **55%** chance of the higher parent's value, 45% the lower. Getting the best of all six stats: 2.77%.
- Mutation: **3 rolls × 2.5%**, so 7.31% chance of at least one. Each adds **+2 levels** to a random stat and re-rolls one colour region.
- A parent whose ancestry mutation counter has reached **20** can't pass on new mutations.
- A usable mutation in one chosen stat: about **1 in 150 eggs**.
- Growth stages: Baby 0–10% (hand-fed), Juvenile 10–50% (can eat from a trough), Adolescent 50–100%.
- Imprinting (bonding through care) at 100%: **+20%** to most stats, plus **+30%** damage and damage resistance while the imprinter rides it.

**Times at 1×** ([Table of Incubation Breeding](https://ark.wiki.gg/wiki/Table_of_Incubation_Breeding))

| Species | Hatching | Growing up |
|---|---|---|
| Dodo | 49 min | 15 h 25 m |
| Parasaur | 1 h 25 m | 1 d 2 h |
| Raptor | 1 h 59 m | 1 d 13 h |
| Argentavis | 2 h 56 m | 2 d 6 h |
| Rex | 4 h 59 m | 3 d 21 h |
| Giganotosaurus | 2 d 2 h | 10 d 4 h |

```
P(≥1 mutation) = 1 − 0.975³ = 7.31%
babyFoodPerSec = R × (1 − maturation)
  # Rex R ≈ 1.16
imprintPerCare = IAM / (TMT
     / (MSP × 28,800 × CIM) − 0.25)
  # TMT = total growth time; MSP = growth speed
  # CIM = care interval; IAM = imprint amount
  # Rex at 1×: ~9% per care
```

Breeding starts with a proximity check. Two tames of the same species and opposite sex, both set to "Enable Mating", fill a bar. Then the female lays one fertilized egg or, for mammals, becomes pregnant ([Breeding](https://ark.wiki.gg/wiki/Breeding)). Only females have a cooldown, so more females means more eggs, and the standard setup is one male with many females. Mating stops when the server or tribe has hit its tame limit. A fertilized egg hatches only inside a species-specific temperature range, which can be narrow (Quetzal 5–6 °C, Giganotosaurus 43–44 °C). Outside that range it loses health until destroyed ([Table of Incubation Breeding](https://ark.wiki.gg/wiki/Table_of_Incubation_Breeding)). The Egg Incubator holds 10 eggs and hatches them up to 20% faster at the middle of the range. While powered, it shows an egg's colours and levels before it hatches ([Egg Incubator](https://ark.wiki.gg/wiki/Egg_Incubator)).

Inheritance works on stored level counts, not final stat values. For each stat the baby separately takes one parent's wild level count, with a 55% chance of the higher one. Levels the player spent never pass on ([Breeding](https://ark.wiki.gg/wiki/Breeding)). Bred creatures are calculated as if tamed at 100% TE. Raptor parents tamed at 70% TE show 143.6% melee, while their baby with the same 4 wild levels shows 150.5%. Because 55/45 is barely better than a coin flip, the wiki advises taming six creatures, each strong in a different stat, and combining them over at least three generations.

Mutations add slow extra power, tracked through a creature's ancestry. For each baby the game makes three attempts. Each attempt picks a random stat and one parent as the source, and is skipped if that parent's counter is at the limit. Otherwise it succeeds 2.5% of the time, adding +2 levels and re-rolling one colour region ([Mutations](https://ark.wiki.gg/wiki/Mutations)). The counter totals mutations across the whole family tree, split into a mother's side and a father's side. A mother at 1/4 and a father at 10/5 produce an unmutated baby at 5/15.

Stacking mutations works like this:

- Breed one male that keeps improving with many females whose counters are 0.
- When a son carries a new mutation and keeps the old ones, swap him in as the new male.
- A usable mutation in the chosen stat arrives about once per 150 eggs. Moving it from a female onto a male then takes a 27.5% chance per try.
- With 20 females and an average 33 h cooldown, that is roughly **+2 levels in one stat every 10 days** at 1× (computed). This assumes the cooldown is rolled evenly between 18 and 48 h **[unverified]**.

Every stat mutation also re-rolls a colour, with about a 10% chance of a rare dye colour. That is the only legitimate way to get rare colours permanently.

Raising babies is the real time sink. A baby's food use starts high and falls steadily as it grows (`R × (1 − maturation)`). One baby Rex eats about 96 stacks of 40 raw meat, and raw meat in a feeding trough spoils within 26.6 hours ([Breeding](https://ark.wiki.gg/wiki/Breeding)). Imprinting asks for care (a specific food, a cuddle or a walk) every 8 hours by default. Each care adds a slice based on how long the creature takes to grow: about 9% for a Rex, 33% for a Parasaur, 100% for a Dodo, and at most 4% for a Giga ([Imprinting](https://ark.wiki.gg/wiki/Imprinting)). Imprint never decays, and missing a care costs only that slice. With the official values on 2026-11-28 (2× growth, 2× imprint, 0.6 care interval), a Rex grows up in about 46 hours with care every 4.8 hours at about 21% each (computed). The wiki's own verdict: "Most creatures will require the better part of a weekend to raise" ([Breeding](https://ark.wiki.gg/wiki/Breeding)).

ARK's single-player settings show how its developers compress all this. Babies grow 35× faster, eggs hatch 9× faster, the mating cooldown is ×0.15 and the care interval ×0.17 ([Server configuration](https://ark.wiki.gg/wiki/Server_configuration)). For a Rex that means about 33 minutes to hatch, 2.6 hours to grow, a 2.7–7.2 hour cooldown, and a care request about every 1.4 hours (computed). Official servers also run events of one to three weeks at 2× breeding (4× on Small Tribes servers, 5× on ARKpocalypse), so players save breeding projects for those windows ([Summer Bash 2026](https://ark.wiki.gg/wiki/ARK:_Summer_Bash_2026); [Turkey Trial 2026](https://ark.wiki.gg/wiki/ARK:_Turkey_Trial_2026)). Palworld, a simpler comparison, skips raising entirely: each egg costs one Cake and hatching ends the process ([AllThingsHow](https://allthings.how/palworld-1-0-how-breeding-and-trait-inheritance-work/)).

**[ASA]** keeps 55/45 and 7.31% but stores mutations as a separate pool of "mutated levels", up to 255 per stat. Each stat's wild and mutated levels pass on together as a pair. You can't inherit the stronger wild stat with the weaker mutation, and you can merge good wild stats into a mutated line at any point ([Mutations](https://ark.wiki.gg/wiki/Mutations)). Other ASA helpers:

- A Gigantoraptor feather raises the chance of inheriting the higher value in one chosen stat, up to 75%.
- Breeding Cake Slices give an instant 10% / 20% / 30% growth boost.
- The cryopod trick for re-rolling care requests no longer works.

([Gigantoraptor](https://ark.wiki.gg/wiki/Gigantoraptor); [Breeding Cake Slice](https://ark.wiki.gg/wiki/Breeding_Cake_Slice))

Mutagen (ASE Genesis 2 and ASA) adds 5 inheritable levels each to Health, Stamina, Weight and Melee on a tame with only wild ancestors ([Mutagen](https://ark.wiki.gg/wiki/Mutagen)). Whether Stamina itself can mutate is unclear from the wiki **[unverified]**.

**[Legacy Mobile]** kept the genetics but added:

- Dodo size breeding: big enough to ride, or small enough to carry on your shoulder.
- Weekend "Baby Boom" events.
- A Carnivore Pheromone that tripled mutation chance for 60 Ancient Amber, the game's premium currency. It is the one documented way to buy better odds.

([ARK: Survival Evolved Mobile](https://ark.wiki.gg/wiki/ARK:_Survival_Evolved_Mobile); [Mobile:Carnivore Pheromone](https://ark.wiki.gg/wiki/Mobile:Carnivore_Pheromone); [Mobile:Baby Boom](https://ark.wiki.gg/wiki/Mobile:Baby_Boom))

---

## Six quality tiers sit on one continuous dice roll

**Key numbers** ([Item Quality](https://ark.wiki.gg/wiki/Item_Quality); [Blueprint](https://ark.wiki.gg/wiki/Blueprint))

| Tier | Rating from | Resource cost | Craft XP |
|---|---|---|---|
| Primitive | 1 | ×1 | ×1 |
| Ramshackle | 1.25 | ×1.33 | ×2 |
| Apprentice | 2.5 | ×1.67 | ×3 |
| Journeyman | 4.5 | ×2 | ×4 |
| Mastercraft | 7 | ×2.5 | ×5 |
| Ascendant | 10 | ×3.5 | ×6 |

**Official caps** (the server's stat clamp is 19,800)

- Weapon damage: **298%**. Tek weapons and the Mining Drill 159.4%; Wooden Club 199%.
- Armor: **base × 4.96**. Flak 496, Riot 570.4, Tek 714.6 per piece.
- Saddle armor: **124** (base 25 × 4.96).
- Durability: up to **base × 17.38**, e.g. Sword 70 → 1,216. This clamp is fixed at 65,535.
- Game-engine maximum with no clamp: about 755% damage; Flak about 1,410 armor.

```
Armor      = Base + Clamp × 0.0002  × Base
Damage%    = Base + Clamp × 0.0001  × Base
Durability = Base + Clamp × 0.00025 × Base
CraftCost  = BC + BC × IR × RS × CM × 0.3
  # BC = base cost; IR = item rating
Crafted = Base + (Blueprint − Base)
          × (1 + roll)
  # roll ∈ [0, CraftingSkill% / 20]
```

Quality is a label on a continuous number. Each stat (damage, armor, durability, insulation) is rolled separately. The results are averaged into an "Item Rating", and the tier name is the highest threshold that rating passes ([Item Quality](https://ark.wiki.gg/wiki/Item_Quality)). Two items of the same tier can differ a lot, and players report high Mastercraft items beating low Ascendant ones ([Steam discussion](https://steamcommunity.com/app/346110/discussions/0/523890681416610061)). The official clamp of 19,800 is about 30% of the engine's maximum of 65,535 (the largest 16-bit number). That is where the official ceilings of 298% and 4.96× come from (computed). Loot rolls ignore the caps, so even lower-tier items can reach them ([Blueprint](https://ark.wiki.gg/wiki/Blueprint)). Patch 255.0 introduced the caps (weapons 250%, saddles 100 armor), and 255.2 raised them by 17.5%. The text colour of each tier name in the game could not be confirmed from the sources **[unverified]**.

Blueprints turn lucky loot into a long-term production tool. Crafting from an engram always gives a Primitive item at base cost. A quality blueprint is an inventory item that lets anyone craft one item with fixed stats, with no level or EP needed, at a higher resource cost ([Blueprint](https://ark.wiki.gg/wiki/Blueprint)). Most blueprints can be used without limit. The Fishing Rod and Tek blueprints allow only 3 crafts, and some Tek blueprints only 1. There are two kinds. Structure blueprints have no quality and only save you the EP. Quality blueprints cover weapons, tools, armor, shields and saddles.

Top-tier blueprints run into practical limits. An Ascendant blueprint can need more inventory slots of materials than a Smithy or Fabricator holds. Players craft them on a saddled Argentavis or Castoroides (300 slots) or in a Tek Replicator (600 slots, no weight limit) ([Item Quality](https://ark.wiki.gg/wiki/Item_Quality)).

Crafting Skill adds the last layer. Every blueprint craft rolls a bonus from 0 up to `CraftingSkill% / 20` on top of the blueprint's above-base portion. An unlevelled survivor's maximum is 5%; a level-220 specialist's is 114.5% ([Crafting Skill](https://ark.wiki.gg/wiki/Crafting_Skill)). A 200% blueprint crafted with a 107% maximum can land anywhere from 200% to about 307% (computed). For blueprints that can't be broken down for parts, a skilled crafter can exceed the official caps ([Blueprint](https://ark.wiki.gg/wiki/Blueprint)). Another wiki page says this does not work on unofficial servers, but marks that claim "needs testing" **[conflict]**. Crafted items show the crafter's name, tribe and bonus percentage. The Gacha and Scout creatures also have a Crafting Skill stat, which the Gacha uses to produce better loot.

**[ASA]** is assumed to use the same formulas, since no ASA patch changing quality or Crafting Skill was found **[unverified]**. ASA patch 53.1 did cap the Doedicurus, Pachyrhinosaurus and Trike saddles at 124 armor and the Stego saddle at 74.5 ([Blueprint](https://ark.wiki.gg/wiki/Blueprint)).

---

## The best loot sits in caves and deep water, not red beacons

Beacons are supply crates that drop from the sky, coloured by tier.

**Beacons: level needed to open** ([Supply Crate](https://ark.wiki.gg/wiki/Supply_Crate))

| Colour | Island | Scorched | Aberration |
|---|---|---|---|
| White | 3 | 3 | 10 |
| Green | 15 | 15 | 25 |
| Blue | 25 | 30 | 35 |
| Purple | 35 | 45 | 50 |
| Yellow | 45 | 55 | 65 |
| Red | 60 | 70 | 80 |

- Normal beacons roll at **100%** quality. Special "ring" beacons roll at **200–250%** and contain more loot sets.

**Quality multiplier by source**

| Source | Multiplier |
|---|---|
| Island cave crate, Green (L10) | 100–175% |
| Cave crate, Blue (L25) | 175–250% |
| Cave crate, Yellow (L40) | 250–325% |
| Cave crate, Red (L55) | 325–400% |
| Deep Sea crate (L80) | 325–430% |
| Orbital Supply Drop | ~120–320% |
| Alpha creature loot | quality 1–4 |
| Fishing | 100% |

([Loot Crate](https://ark.wiki.gg/wiki/Loot_Crate); [Deep Sea Loot Crate](https://ark.wiki.gg/wiki/Deep_Sea_Loot_Crate); [Orbital Supply Drop](https://ark.wiki.gg/wiki/Orbital_Supply_Drop))

A beacon's colour signals both the level needed and the potential quality. Surface beacons differ mostly in *which* loot lists they can draw from (higher-tier gear, sets that are "always blueprint"), not in quality multiplier, since all normal beacons roll at 100% ([Beacons](https://ark.wiki.gg/wiki/Beacons)). Individual entries carry their own tags, such as "only as blueprint" or "with quality 125%", and every item in one drop shares the same base quality. A hidden "double" drop doubles that quality for blue, yellow and red beacons, or gives more items for white, green and purple ([Supply Crate](https://ark.wiki.gg/wiki/Supply_Crate)). Final quality is therefore roughly the crate multiplier × the entry's modifier × a random roll (inference).

Danger, not level, is what unlocks top quality. Island cave crates step up 75 points per colour, from 100–175% to 325–400%. Each holds two loot sets, which can include "High Tier BPs" and "Saddle BPs" ([Loot Crate](https://ark.wiki.gg/wiki/Loot_Crate)). Deep Sea crates need level 80 and roll 325–430%. They hold two items from a pool of about 50 saddles, weapons and armor, with "a fair chance of Ascendant". On The Island a new one spawns every 25 minutes ([Deep Sea Loot Crate](https://ark.wiki.gg/wiki/Deep_Sea_Loot_Crate)). Another wiki passage says they hold only one high-quality item, and one Steam player found them no better than red beacons **[conflict]**. Extinction's Orbital Supply Drops need no level, but you must defend each drop pod (10,000–100,000 HP) against 6–8 waves of corrupted creatures. They also give Element and cryopods ([Orbital Supply Drop](https://ark.wiki.gg/wiki/Orbital_Supply_Drop)). The community rule of thumb maps beacon colours to expected tiers, from white = Primitive to red = Ascendant, with neighbouring tiers overlapping in stats ([Steam discussion](https://steamcommunity.com/app/346110/discussions/0/523890681416610061)).

**[ASA]** guides say colours still mark level and quality, and server hosts can adjust supply-drop quality ([Mein-MMO](https://mein-mmo.de/en/ark-survival-ascended-loot-drops-all-about-colors-and-levels,1574353/)). **[Legacy Mobile]** added Dungeons as a rotating loot source ([Mobile:Dungeons](https://ark.wiki.gg/wiki/Mobile:Dungeons)):

- Level 40 to enter.
- One free entry per day; extra entries cost Ancient Amber.
- A 30-minute timer, extended by 1 minute per chest opened and 5 minutes per room cleared.
- Two Tek chests, where higher-quality blueprints drop less often.

Featured rewards included Ascendant shotgun and crossbow blueprints and Journeyman Tek armor. The loot reshuffled whenever a saved game was restored. No source gave crate quality tables for either mobile version **[gap]**.

---

## 100 armor halves a survivor's damage; 25 does it for a saddle

**Key numbers** ([Armor](https://ark.wiki.gg/wiki/Armor); [Saddle](https://ark.wiki.gg/wiki/Saddle); [Durability](https://ark.wiki.gg/wiki/Durability))

```
damageTaken = damage × 100
              / (100 + coefficient × armor)
  # coefficient ≈ 1 survivor armor
  # coefficient ≈ 4 saddles
repairCost ≈ %durabilityLost × ½ craftCost
armorWear  ≈ 1 durability per 16 dmg absorbed
```

| Armor set | Per piece | Cold | Heat |
|---|---|---|---|
| Cloth | 10 | 40 | 60 |
| Hide | 20 | 85 | −25 |
| Fur | 40 | 249 | −105 |
| Desert Cloth | 40 | 31 | 130 |
| Ghillie | 32 | 24 | 155 |
| Chitin | 50 | 43 | −35 |
| Flak | 100 | 60 | −25 |
| Riot | 115 | 60 | −16.8 |
| Tek | 180 | 255 | 208 |

A full set is 5 pieces (SCUBA is 4). Cold and Heat are the insulation values in the wiki's armor table. Tek's cold value includes +200 when charged with Element.

- Saddles: most crafted from engrams have 25 armor, sturdy species' saddles 20, and Tek saddles 45. The official cap is 124.
- Saddles never lose durability **[ASE]**. **[ASA]** added saddle durability at launch, then removed it.

Armor gives less and less benefit as you stack it. With coefficient 1, a full Cloth set (50 armor) cuts damage by 33%, full Flak (500) by 83% and full Riot (575) by 85%. Five max-quality 496-armor Flak pieces cut it by about 96% (computed) ([Armor](https://ark.wiki.gg/wiki/Armor)). Saddles use a coefficient of about 4 against most creature and player melee. So a 25-armor saddle halves a Rex bite, and a 124-armor saddle at the official cap cuts it by about 83% (computed). The Saddle page uses a fuller model with extra multipliers (2.0 for creatures, 6.5 for bullets and other point damage to players), which would put that figure near 91% **[the two wiki pages don't fully agree]** ([Saddle](https://ark.wiki.gg/wiki/Saddle)). Each attack type has its own coefficient, which lets special attacks bypass armor. Poison Wyvern and Basilisk breath use 0 (ignoring armor completely), Lightning Wyvern breath 0.1, Manta and Therizinosaur 0.4, and explosives 1.

Each armor set trades protection against climate. Fur is strong against cold but bad in heat; Desert Cloth and Ghillie are the reverse. Full sets add special effects ([Armor](https://ark.wiki.gg/wiki/Armor)):

- Ghillie halves how far enemies can see you.
- Riot reduces incoming torpor.
- SCUBA gives unlimited oxygen underwater.
- Full Tek adds night vision, a jetpack and no fall damage.

Quality raises insulation as well as armor, so a high-quality Fur set is a tool for cold biomes, not just protection ([Blueprint](https://ark.wiki.gg/wiki/Blueprint)).

Durability is mostly a gentle upkeep cost ([Durability](https://ark.wiki.gg/wiki/Durability); [Saddle](https://ark.wiki.gg/wiki/Saddle)):

- Ranged weapons lose durability per shot (1 each for the Crossbow and Fabricated Sniper).
- Melee weapons and tools lose it only on hits that connect (a Metal Hatchet loses less than 1 per hit).
- Armor loses about 1 point per 16 damage absorbed, and wears 5× faster against bullets and other point damage (0.3125 per point absorbed versus 0.0625).
- Gas Masks, Night Vision Goggles and SCUBA tanks drain over time while worn.
- An Arthropluera's acid spit wears gear 32× faster.

At zero durability an item stops working until repaired but is not destroyed. Repair costs a share of the crafting cost, which is higher for high-quality items, so better gear costs more to maintain. Base durability is low (Cloth 25, Flak 120, SCUBA 185). Tek's is listed as both 120 and 300 per piece **[conflict]** ([Armor](https://ark.wiki.gg/wiki/Armor)).

Saddles are armor for creatures, made through the same engram-or-blueprint system. Saddle engrams have level gates like any other recipe: Trike at level 16 for 12 EP, Raptor 18, Stego 26, Paracer 41. Platform saddles let players build structures on the backs of large creatures ([Saddle](https://ark.wiki.gg/wiki/Saddle)). Most engram saddles have 25 armor. Sturdy species such as the Trike, Bronto, Diplodocus and Carbonemys get 20, Tek saddles 45, and the Titanosaur platform saddle just 1. High-quality saddle blueprints are among the most valued loot, because the coefficient of 4 makes each armor point count four times. Mastercraft and Ascendant platform saddles are too heavy to craft in a Smithy; they must be made on an Argentavis or in a Tek Replicator ([Blueprint](https://ark.wiki.gg/wiki/Blueprint)).

In **[ASE]** saddles never lose durability, except the Roll Rat's. **[ASA]** added saddle durability at launch and removed it soon after, a useful sign that players disliked it. A wiki saddle table lists higher values, such as Rex 40 and Giga 75, but its column headers are missing and the numbers may mean something else **[unverified]**. **[Legacy Mobile]** counts some creatures' head armor as saddles for armor purposes and adds it for the Chalicotherium, Direwolf, Mammoth and Procoptodon ([Armor](https://ark.wiki.gg/wiki/Armor)).

---

## ARK's phone versions changed pacing and price, not the math

**Key numbers** ([ARK: Survival Evolved Mobile](https://ark.wiki.gg/wiki/ARK:_Survival_Evolved_Mobile); [ARK: Ultimate Mobile Edition](https://ark.wiki.gg/wiki/ARK:_Ultimate_Mobile_Edition))

| | Legacy Mobile | UME |
|---|---|---|
| Released | Jun 14, 2018 | Dec 18, 2024 |
| Maps | The Island only | All ASE maps + Ragnarok |
| Max level | 100, no bosses | 195 |
| Taming | fixed 1.75× | 3× official [unverified] |
| Tame limit | 40 solo; 12 per tribe member, up to 120 | not found |
| Bosses and Tek | Dungeons only | standard ASE |
| Subscription | Primal Pass $4.99/mo | ARK Pass €5.99/mo |
| Status | official servers closed Jan 22, 2023 | live |

**[Legacy Mobile] difficulty modes** ([Difficulty](https://ark.wiki.gg/wiki/Difficulty))

| Mode | Wild levels | XP rate | Tame cap |
|---|---|---|---|
| Easy | 1–30 | 100% | 450 |
| Medium | 5–150 | 80% | 450 |
| Hard | 10–300 | 50% | 450 |
| Brutal | 15–450 | 5%* | 600 |

*Brutal gives double kill XP but no crafting or harvesting XP.

Legacy Mobile is the closest existing example of an Android taming game. It changed the content around the formulas, not the formulas themselves. It kept engrams and EP, including mobile-only engrams such as the Dodo Decimation Bit (level 86, 130 EP). It set one round cap of 100 with no boss levels and moved bosses and Tek into instanced Dungeons. It added Pursuits, quest-style tasks that pay flat XP (25–100 XP for the first tutorial steps), and players stacked XP boosts on them up to 15× ([Mobile:Pursuits](https://ark.wiki.gg/wiki/Mobile:Pursuits); [Mobile:Engrams](https://ark.wiki.gg/wiki/Mobile:Engrams)).

Its monetisation sold capacity and speed ([Mobile:Primal Pass](https://ark.wiki.gg/wiki/Mobile:Primal_Pass); [Mobile:In-App Purchases](https://ark.wiki.gg/wiki/Mobile:In-App_Purchases)):

- The Primal Pass ($4.99/month or $39.99/year) gave a permanent 2× XP boost and 20 extra tame slots (40 to 60). It also gave access to servers where the paid crafting stations were switched off.
- Ancient Amber, the premium currency (15 for $0.99, 200 for $9.99), bought instant-crafting structures, buffs, extra dungeon entries and creature revives.

Several Legacy Mobile features are worth studying on their own:

- **Tame Chronicling** stored a tame as an implant item to free a slot. Unlike cryopods it had no timer, and reviving at a Revival Platform cost 2 Ancient Amber at any level ([Mobile:Tame Chronicling](https://ark.wiki.gg/wiki/Mobile:Tame_Chronicling)).
- **Nirvana Tonic** was a prestige reset: lose your levels, keep your recipes.
- **Difficulty modes** traded XP rate for higher wild levels. Hardcore mode took levels away on death but doubled XP and harvesting ([Difficulty](https://ark.wiki.gg/wiki/Difficulty)).
- **Dodo size breeding** produced rideable or shoulder-sized Dodos, and the Equus horse had a special racing stat.

UME reversed nearly all of Legacy's simplifications. It is a Grove Street Games port of ASE with a cap of 195: 105 base, plus five Alpha bosses, Explorer Notes and a chibi pet. It earns money through the ARK Pass subscription, individually sold expansions, a "God Console" for single-player commands and a Keys currency. One feature exclusive to UME is sleeping through the night in a bed ([Leveling](https://ark.wiki.gg/wiki/Leveling); [ARK: Ultimate Mobile Edition](https://ark.wiki.gg/wiki/ARK:_Ultimate_Mobile_Edition)). The press release prices the ARK Pass at $4.99/month or $49.99/year and promises unspecified "Bonus XP". The wiki lists €5.99 and €59.99 **[prices differ by source and region]** ([Gamespress](https://www.gamespress.com/ARK-ULTIMATE-MOBILE-EDITION-AVAILABLE-NOW-FOR-FREE-ON-IOS-AND-GOOGLE-P)). UME's stat, taming and breeding math should match ASE, so it adds nothing new for game design.

---

## Unverified and conflicting figures to treat with care

- **Kill XP:** the Experience page and the species pages differ by exactly 4× (Rex 120 vs 30). Treat absolute kill XP as uncertain. The level scaling formula is consistent.
- **ASA vs ASE:** the XP curve, EP table, engram costs, creature base stats, taming values, growth times and quality formulas are documented for ASE and only assumed to match in ASA.
- **Official rates:** the 2× taming, XP and breeding seen on 2026-11-28 coincide with the Turkey Trial event. ASA's normal rate outside events is unconfirmed. UME's 3× rates come only from a search snippet.
- **Fortitude knockout:** the wiki says +1 to the knockout threshold per level-up point; an ASA Steam thread implies +1 per point of Fortitude value.
- **Tek tame max level:** the wiki says 349; the formula gives 357.
- **Saddle armor at cap:** an 83% or about 91% damage reduction, depending on which wiki model applies. A saddle table with missing headers lists higher base values (Rex 40, Giga 75).
- **Tek armor durability:** 120 or 300 per piece.
- **Deep Sea crates:** two items, or one high-quality item.
- **Mutation odds with one parent at the limit:** the wiki gives 3.337% or 4.07%; Dododex gives 3.7%. Whether Stamina can mutate is unclear.
- **Crafting Skill:** old patch wording ("33%" vs "64% per 100 points") conflicts, and it's unclear whether skilled crafting exceeds the caps on unofficial servers.
- **EP after level 133:** either it stops or it continues at 80–100 per level.
- **ASA max level:** 245 as of Aug 28, 2026, up from 210 in Feb 2026. It keeps rising with new content.
- **Not documented in any source found:** survivor Food and Water drain per second, player HP regen rate, player torpor drain rate, mating bar duration, how fast an egg loses health outside its temperature range, the in-game tier name colours, and typical stat ranges per tier.

---

## Ideas for Primal Pixel: keep the formulas, shrink the timers

ARK's evidence points to one clear split. The formulas make it easy to understand and easy to tune, and they cost almost nothing to copy. A stat is a base value times stored level counts. A tame's quality is a fraction set by the food you choose. A baby is a weighted coin flip per stat. Gear is a number with a colour band on top. The pain comes from four other choices:

- **Real-time waits sized for shared tribe servers:** 8-hour care requests and 10-day growth times.
- **Late-game XP curves that explode:** level 105 costs 1,085× as much as level 60.
- **Scarcity that assumes tribemates:** you can learn only 42% of the recipes.
- **Hidden bookkeeping:** ancestry mutation counters, and a 4× kill-XP discrepancy even the wiki can't explain.

ARK's developers already concede the waits: single-player makes babies grow 35× faster. ASA's changes (no speed leveling, a separate mutation counter, feathers to steer inheritance) all move toward fewer hidden stats and more player control. Primal Pixel can start from where ARK has been heading.

On a phone, every number the player cares about should fit on one screen. Every wait should finish within a play session or end with a notification. The ideas below are starting values to tune in playtesting, not tested balance.

### Survivor stats: five stats to level, three bars to manage

- **Levelable:** Health, Stamina, Weight, Melee, Crafting. Keep Food and Water as bars but don't make them levelable; ARK's wiki calls a Water point "a waste". Don't let players level speed (ASA's choice), and skip Oxygen unless diving is central.
- **Values:** start at 100. Each point adds +10 to Health, Stamina and Weight, +5% to Melee, and +10% to Crafting.
- **Keep two of ARK's links between bars:** sprinting drains Water and healing drains Food. At an empty bar, lose 1 HP every 5 s, about 8 minutes from empty to death at 100 HP.
- **Encumbrance in three readable steps:** slow at 50%, no sprint at 85%, stuck at 100%. A different sprite pose for each step reads well in pixel art.
- **Warmth from clothing and fires only.** Drop Fortitude, and skip player knockouts unless PvP is planned.
- **Cheap respec:** a Mindwipe-style item that keeps XP, with a short cooldown, because solo players have no tribemates to cover other roles.

### Leveling: a steady climb with boss breakthroughs

- **Level cap of 50 through XP alone.** Copy the shape of ARK's levels 2–60, where level L costs about `10 × (L − 1)` XP (ARK totals exactly 12,250 XP at level 50). Scale the units to your XP sources and skip ARK's explosive 61–105 stretch.
- **Breakthrough levels above 50:** +5 per boss (or +2 / +3 / +5 by difficulty, like Gamma / Beta / Alpha) and +5 for a completed note collection. Price each breakthrough level close to the last normal level, the way ARK's levels 106–131 cost less than level 105.
- **Kill XP:** `base × (1 + 0.1 × (level − 1))`. Share 50% with companions and with the rider.
- **Exploration notes that grant 2× XP for 10 minutes.** This is one of ARK's best-loved loops, and it fits short sessions.
- **Onboarding quests**, like Legacy Mobile's Pursuits, that pay flat XP for "craft a pick" or "light a fire".

### Recipes: learn everything by the level cap, in your own order

- **One unlock point per level, plus a few per boss,** totalling enough for every recipe by level 50. Points decide the *order* you learn things in, not what you can never learn. (ARK single-player gives enough points for everything; multiplayer leaves 58% locked.)
- **Five crafting stations as the tiers,** around levels 1, 10, 20, 30 and 40. For example: Campfire → Forge → Workshop → Generator → Relic Forge. This mirrors ARK's station unlocks at 20, 48, 49 and 80.
- **Short prerequisite chains:** one earlier recipe per material line.
- **A boss-only "relic" track,** like ARK's Tek, that costs no points. Each boss kill pays recipes, extra levels, a currency, and a visible badge on the character (the Specimen Implant idea).

### Creatures: one growth table, species defined by data

- **One shared template:** each wild point gives +20% base HP, +10% Stamina and Food, +2% Weight and +5% Melee. Species differ only in base values plus at most two or three exceptions (flyer, tank).
- **Additive formula for readability:** `stat = base × (1 + 0.2×wild + 0.1×tame + 0.2×mut) × (1 + 0.2×imprint)`, shown here with ARK's Health rates. A tamed point is worth half a wild point, and wild points stay more valuable because they pass to offspring.
- **Wild levels 1–30, using ARK's band weights** (it uses 30 steps, so they map directly). Pick a band first: levels 1–5 at 54%, 6–12 at 27%, 13–20 at 13.5%, 21–30 at 5.5%. Then pick a level inside it.
- **One random stat point per wild level,** shown as pips per stat so good rolls are visible at a glance.
- **No speed leveling:** speed is a trait of each species.
- **Godot:** give each species a `SpeciesData` Resource (`.tres`) holding base values and its exceptions. Each creature saves only small integer arrays (`wild`, `tame`, `mut`) plus TE and imprint, and one static function computes its stats. That makes breeding, save files and balance patches simple. ASA's separate mutation counter is the model for the `mut` array.

### Taming: the same math, in minutes instead of hours

- **Keep the formulas:** `pieces = ceil(affinity / foodAffinity)`, `TE = 1 / (1 + k × pieces / foodAffinity)`, and `bonus = floor(level × TE / 2)` (at most +14 at level 30).
- **Target times:** 30 s to 3 min with the preferred bait. Basic food should take 5–7× as many pieces and give about 55–60% TE, matching ARK's Raptor gap of 7 kibble vs 51 raw meat. For comparison, ARK's level-150 Rex takes 36 minutes on kibble at 1×.
- **A crafted bait made from eggs,** like ARK's kibble, so taming pulls players into farming.
- **A knockout bar:** `torpor = base × (1 + 0.06 × (level − 1))`, plus a sedative item to keep it down. Offer a passive hand-feeding route for small creatures.
- **If the app closes mid-tame,** keep the creature asleep and the progress saved (limit the player to one active tame). In ARK, a creature that wakes up loses all progress; that is brutal on a phone.

### Creature leveling: 30 levels, then stop

- **30 levels after taming** (ARK allows 88). Keep XP per level flat-growing for the first 20, like ARK's first 30, then a gentle tail.
- **A hard cap that stops further XP** instead of deleting creatures.
- **Passive XP while near the player,** and riders get 50% of their mount's XP.

### Breeding: visible genes, short timers

- **Inheritance:** each stat has a 65% chance of coming from the higher parent. ARK uses 55%, and ASA's feathers allow up to 75%.
- **Mutation:** one roll per egg at 6% (ARK's three 2.5% rolls give 7.31%). Each adds +1 level, which suits Primal Pixel's smaller numbers; ARK's +2 is about 8% of a typical 25-point stat. Always swap the palette on one sprite region as the visible sign, with rare palettes about 10% of the time.
- **Cap mutations at 10 per creature,** shown as pips, instead of tracking an ancestry counter.
- **Twins 10%, triplets 2%.**
- **Target times,** based on ARK's single-player settings, are in the table below. Female cooldown: 1–3 h.

| Tier | Hatch | Grow up |
|---|---|---|
| Small | 5 min | 20 min |
| Mid | 15 min | 1 h |
| Apex | 30 min | 2–3 h |

- **Keep ARK's growth stages (first 10% / next 40% / last 50%):** hand-feeding only in the first 10%, then a single feeder slot with no food spoilage.
- **Imprinting:** three care prompts spread across the growth time, each worth +33%, sent as notifications. 100% gives +20% stats and a +30% rider bonus. A missed prompt loses only that share.
- **Nest types instead of temperature:** warm, cold, lava, water. Show an egg's stats before it hatches, as ARK's powered incubator does.
- **Godot:** store hatch and growth times as absolute Unix timestamps so progress continues while the app is closed. Roll each egg's outcome when it is laid, with a saved random seed, so reloading a save can't re-roll it. (Legacy Mobile's dungeon loot reshuffled on a reload.)

### Quality and blueprints: colour bands on a visible number

- **One continuous roll per stat,** with the tier name and colour as bands on top (for example "Mastercraft 2.4×"). Make up your own tier names.
- **Narrower caps than ARK, to suit pixel-scale combat:** damage 100–200%, armor 1–3×, durability 1–3×. (ARK's official caps are 298%, 4.96× and 17.4×.)
- **Learned recipes always craft at base quality.** Blueprints are reusable and cost ×1 to ×3.5 resources by tier. Limit the top-tier relic blueprints to 3 uses.
- **Crafting skill raises the maximum random bonus on blueprint crafts** (ARK: `max = skill / 20`). Consider a minimum above zero so that investing in the stat always shows.

### Loot, armor and durability: danger sets quality

- **Three crate tiers tied to danger:** surface 100%, caves 150–250%, boss and deep zones 250–400%. Each needs a minimum level to open, and everything in one crate shares one quality.
- **Armor:** `damage × 100 / (100 + armor)`, so 100 armor halves damage, which players can read at a glance. Saddles use the same formula with a ×4 coefficient so small saddle numbers matter. Give special attacks an armor-piercing coefficient between 0 and 1.
- **Climate trade-offs per armor set:** fur for cold, desert cloth for heat.
- **Durability:** lose 1 per hit or shot. Armor loses 1 per 16 damage absorbed. At 0 it is broken but repairable, and repair costs `% lost × ½ craft cost`. No durability on saddles (ASA tried it and backed out).

### Mobile pacing and monetisation: use Legacy Mobile's levers carefully

- **Proven levers in this genre:** a tame-slot limit (Legacy Mobile: 40 solo), a daily dungeon with one free timed run, and weekend events (2× breeding).
- **Sell convenience and cosmetics, not odds.** Legacy Mobile's paid Carnivore Pheromone tripled mutation chance, which is pay-to-win in a breeding game.
- **Offer a respec item and an optional prestige reset** (Mindwipe vs Nirvana), giving completionists a second loop.
- **An optional "sleep through the night" bed** (a UME exclusive) lets short sessions skip dangerous nights.

**Starter values to tune (proposal)**

```
player.pool_base       = 100
player.pool_per_point  = 10
player.melee_per_point = 0.05
player.level_cap       = 50
player.boss_bonus_lvls = 5
xp.for_level(L)        = 10*(L-1)*xp_scale
xp.kill(L)             = base*(1+0.1*(L-1))
wild.level_max         = 30
wild.band_levels  = [1-5, 6-12, 13-20, 21-30]
wild.band_weights = [1.0, 0.5, 0.25, 0.1]
wild.hp_per_point      = 0.20
tame.hp_per_point      = 0.10
tame.levels_max        = 30
tame.bonus(L, TE)      = floor(L*TE/2)
breed.higher_parent    = 0.65
breed.mutation_chance  = 0.06
breed.mutation_levels  = 1
breed.mutation_cap     = 10
breed.twins            = 0.10
breed.triplets         = 0.02
imprint.cares          = 3
imprint.stat_bonus     = 0.20
imprint.rider_bonus    = 0.30
quality.damage_max     = 2.0
quality.armor_max      = 3.0
armor.taken(d,a,c)     = d*100/(100+c*a)
armor.saddle_coeff     = 4
```
