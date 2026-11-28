# ARK Creature (Dino) Stats, Wild Levels, Taming and Post-Tame Leveling (ASE / ASA / Mobile)

Scope: how creature stats are calculated (formulas plus worked numbers), which stats exist and can be leveled, base stats for representative creatures, wild level rolls, taming mechanics and math, post-tame XP and level caps, imprinting, and Mobile differences. Breeding inheritance and mutations are out of scope. Values are official-server defaults unless labeled. Research date: 2026-11-28. Most numbers come from ark.wiki.gg wikitext and its Lua taming module, which I fetched raw so I could read exact figures. The taming math was cross-checked against the open-source ARK Smart Breeding (ASB) calculator. Labels used throughout: **ASE** = ARK: Survival Evolved, **ASA** = ARK: Survival Ascended, **Mobile (Legacy)** = the 2018 ARK: Survival Evolved Mobile, **UME** = ARK: Ultimate Mobile Edition (2024).

---

## 1. What is the full stat formula for a creature, and a worked example?

### Takeaway
Every creature stat comes from one formula. A base value grows linearly with wild points. A flat additive taming bonus is added, then a multiplicative bonus that scales with taming effectiveness. Each post-tame point then multiplies the result by a percentage of that post-tame value. Official servers scale tamed health and melee down hard (IdM 0.2 and 0.17). As a result, a wild point is worth 4 to 6 times more than a post-tame point in those two stats.

### Cited Findings
- **The official formula (verbatim from the wiki):** `V = (B × (1 + Lw × Iw × IwM) × TBHM × (1 + IB × 0.2 × IBM) + Ta × TaM) × (1 + TE × Tm × TmM) × (1 + Ld × Id × IdM)` — [ARK Wiki: Creature stats calculation](https://ark.wiki.gg/wiki/Creature_stats_calculation)
- **Variable definitions** — [Creature stats calculation](https://ark.wiki.gg/wiki/Creature_stats_calculation):
  - **B** = base value.
  - **Iw** = increase per wild level, as a fraction of B. **Lw** = wild levels in that stat.
  - **Id** = increase per domesticated level, as a fraction of the post-tame value Vpt. **Ld** = domestic levels in that stat.
  - **Ta** = additive taming bonus. **Tm** = multiplicative taming bonus. **TE** = taming effectiveness.
  - **IB** = imprinting bonus (bred creatures only).
  - **TBHM** = TamedBaseHealthMultiplier, added in patch 256.0.
  - **IwM / IdM / TaM / TmM** = global per-stat modifiers.
- **The formula in stages** — [Creature stats calculation](https://ark.wiki.gg/wiki/Creature_stats_calculation):
  - Wild value: `Vw = B × (1 + Lw × Iw × IwM)`.
  - Post-tame value: `Vpt = (Vw × TBHM + Ta × TaM) × (1 + TE × Tm × TmM)`. Bonus levels from TE are added to Lw first.
  - Bred creatures: Vw is multiplied by `(1 + IB × 0.2 × IBM)` before Ta is added.
  - Final value: `V = Vpt × (1 + Ld × Id × IdM)`.
- **TE only scales Tm when Tm > 0.** A malus does not shrink at lower TE. Tm is negative (−0.04) for Aberrant variants. — [Creature stats calculation](https://ark.wiki.gg/wiki/Creature_stats_calculation)
- **Typical taming bonuses.** Ta and Tm are 0 in most cases. For Health, Ta is usually 0.5 (exceptions: Giganotosaurus −63000, Griffin −1000). For Damage, usually Ta = 0.5 and Tm = 0.4. — [Creature stats calculation](https://ark.wiki.gg/wiki/Creature_stats_calculation)
- **TBHM** is 1 for most species. It is 0.9 for Brontosaurus, Doedicurus, Carbonemys and Pteranodon, 0.85 for Quetzal, and about 0.96 for most Aberration species. — [Creature stats calculation](https://ark.wiki.gg/wiki/Creature_stats_calculation)
- **Default global modifiers** (official/default; stat index in brackets) — [ARK Wiki: Server configuration, PerLevelStatsMultiplier table](https://ark.wiki.gg/wiki/Server_configuration):

  | Stat | Wild (IwM) | Tamed per level (IdM) | Tamed_Add (TaM) | Tamed_Affinity (TmM) |
  |---|---|---|---|---|
  | [0] Health | 1 | 0.2 | 0.14 | 0.44 |
  | [1] Stamina | 1 | 1 | 1 | 1 |
  | [2] Torpidity | 1 | 1 | 1 | 1 |
  | [3] Oxygen | 1 | 1 | 1 | 1 |
  | [4] Food | 1 | 1 | 1 | 1 |
  | [7] Weight | 1 | 1 | 1 | 1 |
  | [8] Melee Damage | 1 | 0.17 | 0.14 | 0.44 |
  | [9] Speed | 1 | 1 | 1 | 1 |

  Setting one of these multipliers to 0 makes it default back to 1.0.
- **Single-player boosts.** With `bUseSingleplayerSettings=True`, the game multiplies these on top of the defaults: tamed health Add ×3.571, Affinity ×2.273, per level ×2.125; tamed melee per level ×2.353; TamingSpeedMultiplier ×2.5. With these, single-player tamed health per level is about 0.425 instead of 0.2. — [Server configuration](https://ark.wiki.gg/wiki/Server_configuration)
- **IBM (BabyImprintingStatScaleMultiplier)** defaults to 1.0. Setting it to 0 disables imprint stat bonuses. — [Server configuration](https://ark.wiki.gg/wiki/Server_configuration)
- **Wiki worked example, Rex Health.** Inputs: B = 1100, Iw = 0.2, Id = 0.27 (×IdM 0.2 = 0.054), Ta = 0.5 (×TaM 0.14 = 0.07), Tm = 0, Lw = 5, Ld = 12, TE = 0.82.
  - `V = (1100 × (1 + 5 × 0.2) + 0.07) × 1 × (1 + 12 × 0.054) = 2200.07 × 1.648 = 3625.71`
  - [Creature stats calculation](https://ark.wiki.gg/wiki/Creature_stats_calculation)
- **Wiki worked example, Rex Melee.** Inputs: B = 100%, Iw = 0.05, Id = 0.1 (×0.17 = 0.017), Ta = 0.5 (×0.14 = 0.07), Tm = 0.4 (×0.44 = 0.176), Lw = 5, Ld = 12, TE = 0.82.
  - `V = (1.25 + 0.07) × (1 + 0.82 × 0.176) × (1 + 12 × 0.017) = 181.9%`
  - [Creature stats calculation](https://ark.wiki.gg/wiki/Creature_stats_calculation)
- **Damage bonus in plain terms.** The melee Ta adds 7 percentage points, and the Tm is a "17.6% multiplier" that applies in full only at 100% TE (8.8% at 50% TE). Ta is not affected by TE. — [ARK Wiki: Taming](https://ark.wiki.gg/wiki/Taming)

### Inferences
- **My own worked example, a Raptor**, using the Raptor's wiki stat block ([Raptor](https://ark.wiki.gg/wiki/Raptor)). I checked the arithmetic.
  - Wild level-150 Raptor with 25 wild points in Health: `200 × (1 + 25 × 0.2) = 1200 HP`.
  - Tamed with kibble at about 98.7% TE, it gets 74 bonus levels. If 12 of those go to Health, Lw = 37.
  - Post-tame Health: `200 × (1 + 37 × 0.2) + 0.07 = 1680.07`.
  - With 40 post-tame points in Health: `1680.07 × (1 + 40 × 0.054) = 5309 HP`.
  - Melee with 30 wild points and 40 post-tame points: `(1 + 30 × 0.05 + 0.07) × (1 + 0.987 × 0.176) × (1 + 40 × 0.017) = 506.8%`. On the 15-damage bite that is about 76 damage.
  - The same creature bred with 100% imprint would have Vpt Health of `200 × 8.4 × 1.2 + 0.07 = 2016.07` before domestic levels.
- **Design implication: wild points matter more than domestic points.** One wild Health point adds 20% of base. One domestic Health point adds only 5.4% of the post-tame value. That gap is why players hunt for high wild stats and breed for them.
- **The Ta values are tiny on official servers.** Health Ta is 0.5 × 0.14 = 0.07 HP, so it is effectively cosmetic. The melee Ta (+7 percentage points) is the only one with real impact.

### Gaps
- The wiki does not list Ta, Tm or IdM defaults separately for ASA. The server-config table marks the settings as present in both games, but I found no ASA-specific default table. I assume ASA uses the same values.
- Oxygen, Food and Weight modifiers appear only as "1" defaults. I found no worked example for those stats.

---

## 2. What stats do creatures have, which can be leveled after taming, and is Movement Speed levelable (ASE vs ASA)?

### Takeaway
Creatures share the player stat array:
- Health, Stamina, Torpidity, Oxygen, Food, Water, Temperature, Weight, Melee Damage, Movement Speed, Fortitude, and Crafting Skill.
- Special creatures swap some of these for Charge stats or extra ones.

What can be leveled after taming:
- **Torpidity:** never.
- **Movement Speed in ASE:** ground creatures yes, flyers no.
- **Movement Speed in ASA:** removed on official servers for all creatures, wild and tamed. Unofficial servers can re-enable it.

### Cited Findings
- **Stat index list** — [Server configuration (Attribute index table)](https://ark.wiki.gg/wiki/Server_configuration):
  - 0 Health, 1 Stamina, 2 Torpidity, 3 Oxygen, 4 Food, 5 Water, 6 Temperature (unused), 7 Weight, 8 MeleeDamageMultiplier, 9 SpeedMultiplier, 10 TemperatureFortitude, 11 CraftingSpeedMultiplier.
- **Additional stats exist on some creatures:** Charge Capacity, Charge Regeneration, Charge Emission Range and Energy — [ARK Wiki: Attributes](https://ark.wiki.gg/wiki/Attributes)
  - Charge Capacity replaces Stamina on Charge-Light creatures and replaces Oxygen on the Tek Stryder. — [Charge Capacity](https://ark.wiki.gg/wiki/Charge_Capacity)
  - Gacha and Scout are "among the rare creatures that have a Crafting Skill stat". — [Crafting Skill](https://ark.wiki.gg/wiki/Crafting_Skill)
- **ASA Morellatops** gains a Water stat. — [ARK Wiki: ARK: Survival Ascended](https://ark.wiki.gg/wiki/ARK:_Survival_Ascended)
- **Torpidity cannot be leveled after taming.** The wiki calls it one of two such stats; the other is "Movement Speed (flyers only)". — [ARK Wiki: Torpidity](https://ark.wiki.gg/wiki/Torpidity)
- **Torpidity scales with level.** Since patch 170.0, torpor increases per level as a percentage of max torpor. — [Torpidity](https://ark.wiki.gg/wiki/Torpidity)
  - The wiki taming module computes total torpor as `torpor1 + torporIncrease × (level − 1)`. That means every level, not just random points, raises torpor. — [Module:TamingTable](https://ark.wiki.gg/wiki/Module:TamingTable)
- **ASE flyer speed:** `bAllowFlyerSpeedLeveling` defaults to False ("Specifies whether flyer creatures can have their Movement Speed levelled up"). It was added as a command-line option in 280.114 and as a Game.ini setting in 321.1. In ASA it only works if `bAllowSpeedLeveling` is also True. — [Server configuration](https://ark.wiki.gg/wiki/Server_configuration)
- **ASA speed setting:** `bAllowSpeedLeveling` is ASA only (inASE = No) and defaults to False. It "Specifies whether players and non-flyer creatures can have their Movement Speed levelled up." — [Server configuration](https://ark.wiki.gg/wiki/Server_configuration)
- **ASA official servers:** "The Movement Speed Status has been removed from official servers, but may be enabled elsewhere." Also: "Because Movement Speed is no longer improvable by levelling the stat, all creatures do not increase the speed stat, neither wild nor tamed." — [ARK Wiki: ARK: Survival Ascended](https://ark.wiki.gg/wiki/ARK:_Survival_Ascended)
- **ASE ground creatures do have per-level tamed speed.** Speed Id per point: Dodo 3%, Raptor 1.5%, Ankylosaurus and Doedicurus 2%, Rex and Parasaur 1%. Argentavis and Pteranodon have 0 (flyers). Every species listed has wild speed Iw = 0. — creature stat blocks on [Dodo](https://ark.wiki.gg/wiki/Dodo), [Raptor](https://ark.wiki.gg/wiki/Raptor), [Rex](https://ark.wiki.gg/wiki/Rex), [Argentavis](https://ark.wiki.gg/wiki/Argentavis)
- **Wild speed points do nothing.** "Both wild and tame creatures are unaffected by naturally boosted speed stats, although they do benefit from points put in to speed via leveling." — [ARK Wiki: Movement Speed](https://ark.wiki.gg/wiki/Movement_Speed)
- **Oxygen** "only has a practical use on a couple of amphibious creatures, such as Spinos". — [ARK Wiki: Oxygen](https://ark.wiki.gg/wiki/Oxygen)
  - ASA patch 34.49 stopped Kaprosuchus from getting points in Oxygen "as it does not use it". Patch 54.22 fixed Basilisk and Karkinos getting Oxygen levels. — [ARK Wiki: 34.49](https://ark.wiki.gg/wiki/34.49) (seen via search snippet; I did not open the full patch page)
- **Community reports on re-enabling ASA speed leveling (anecdotal, late 2023)** — [Steam Community thread](https://steamcommunity.com/app/2399830/discussions/0/4036976402232415622):
  - Players said re-enabling it on private ASA servers was buggy for flyers.
  - Some needed `bAllowSpeedLeveling` and `bAllowFlyerSpeedLeveling` set in both Game.ini and GameUserSettings.ini.

### Inferences
- **Practical levelable set on official servers:**
  - **ASE:** Health, Stamina, Oxygen, Food, Weight, Melee, plus Movement Speed for ground creatures. Crafting Skill or Charge stats on the species that have them.
  - **ASA:** the same list minus Movement Speed.
  - **Both:** Torpidity is never levelable.
- **ASA's reason, as I read it:** it removes a power-creep axis, so all creatures of a species move at the same speed. Movement speed becomes a species identity trait rather than a grind stat. That is a useful precedent for a mobile game where speed affects map traversal balance.

### Gaps
- I found no complete list of which ASA species still get Oxygen points versus which had it removed.
- Fortitude and Water are player stats. Apart from the Morellatops' Water in ASA, I found no confirmation of any creature leveling Fortitude.

---

## 3. Base stats and per-level increases for representative creatures

### Takeaway
Most creatures share the same template:
- Health +20% of base per wild point and +5.4% per tamed point (0.27 × 0.2).
- Stamina, Oxygen and Food +10% per point, wild and tamed.
- Weight +2% wild / +4% tamed.
- Melee +5% wild / +1.7% tamed.
- Torpor +6% of base per level.

Species identity comes mainly from different base values (B), plus a few deliberate exceptions. Flyers have lower tamed health, stamina and weight growth and no speed leveling. Some species have TBHM 0.9.

### Cited Findings
Values are copied from each species' wiki `CreatureStats` block. The base-creature statistics page shows the same numbers with IdM applied. Raw Id for Health is multiplied by 0.2 and for Melee by 0.17; the table shows the final in-game per-point value.

| Creature | Health B / +W / +T | Stamina B / +W / +T | Oxygen B / +W / +T | Food B / +W / +T | Weight B / +W / +T | Base Damage (attacks) / Melee +W / +T | Speed +T (ASE only) | Torpor B / per level | Notable taming bonuses |
|---|---|---|---|---|---|---|---|---|---|
| Dodo | 40 / 20% (8) / 5.4% | 100 / 10% / 10% | 150 / 10% / 10% | 450 / 10% / 10% | 50 / 2% (1) / 4% | 5 / 5% / 1.7% | 3% | 30 / +1.8 | Dmg Ta 1, Tm 0.4; Food Tm 0.15; Speed Ta 2 |
| Raptor | 200 / 20% (40) / 5.4% | 150 / 10% / 10% | 150 / 10% / 10% | 1200 / 10% / 10% | 140 / 2% (2.8) / 4% | 15 & 10 / 5% / 1.7% | 1.5% | 180 / +10.8 | Dmg Ta 0.5, Tm 0.4; Speed Ta 0.2 |
| Parasaur | 200 / 20% / 5.4% | 450 / 10% / 10% | 150 / 10% / 10% | 1500 / 10% / 10% | 480 / 2% (9.6) / 4% | 12 / 5% / 1.7% | 1% | 150 / +9 | Dmg Ta 0.5, Tm 0.4; Speed Ta 0.67 |
| Rex | 1100 / 20% (220) / 5.4% | 420 / 10% / 10% | 150 / 10% / 10% | 3000 / 10% / 10% | 500 / 2% (10) / 4% | 62 / 5% / 1.7% | 1% | 1550 / +93 | Dmg Ta 0.5, Tm 0.4 |
| Argentavis | 365 / 20% (73) / 6.075% | 400 / 5% (20) / 7.5% | 150 / 10% / 10% | 2000 / 10% / 10% | 400 / 2% (8) / 5.5% | 25 & 12 / 5% / 2.55% | none (flyer) | 600 / +36 | Dmg Ta 0.5, Tm 0.4 |
| Pteranodon | 210 / 20% (42) / 3% | 150 / 5% (7.5) / 4% | 150 / 10% / 10% | 1200 / 10% / 10% | 120 / 2% (2.4) / 3% | 18 & 50 / 5% / 1.275% | none (flyer) | 120 / +7.2 | TBHM 0.9; Dmg Ta 0.65; Food Tm 0.15 |
| Ankylosaurus | 700 / 20% (140) / 5.4% | 175 / 10% / 10% | 150 / 10% / 10% | 3000 / 10% / 10% | 250 / 2% (5) / 4% | 50 & 30 / 5% / 1.7% | 2% | 420 / +25.2 | Dmg Ta 1, Tm 0.4; Food Tm 0.15 |
| Doedicurus | 850 / 20% (170) / 5.4% | 300 / 10% / 10% | 150 / 10% / 10% | 3000 / 10% / 10% | 250 / 2% (5) / 4% | 32 & 16 / 5% / 1.7% | 2% | 800 / +48 | TBHM 0.9; Dmg Ta 1, Tm 0.4 |

Sources: [Dodo](https://ark.wiki.gg/wiki/Dodo), [Raptor](https://ark.wiki.gg/wiki/Raptor), [Parasaur](https://ark.wiki.gg/wiki/Parasaur), [Rex](https://ark.wiki.gg/wiki/Rex), [Argentavis](https://ark.wiki.gg/wiki/Argentavis), [Pteranodon](https://ark.wiki.gg/wiki/Pteranodon), [Ankylosaurus](https://ark.wiki.gg/wiki/Ankylosaurus), [Doedicurus](https://ark.wiki.gg/wiki/Doedicurus), cross-checked with [Base creature statistics](https://ark.wiki.gg/wiki/Base_creature_statistics).

- **What "+T" means.** The base-creature statistics page defines +W as the per-level wild increase. It defines +T as "the per-level increase when domesticated/tamed, as a percentage of the value at taming". — [Base creature statistics](https://ark.wiki.gg/wiki/Base_creature_statistics)
- **Movement-speed base values.** Raptor walks at 480 and sprints at 993.6 wild / 1104 tamed. Swim is 300. — [Raptor](https://ark.wiki.gg/wiki/Raptor)
- **Corrupted variants** have no tamed (Id) values because they are untameable. **Aberrant variants** have slightly higher damage (Aberrant Raptor 15.75 / 10.5). — [Raptor](https://ark.wiki.gg/wiki/Raptor)
- **X-Raptor** has +5% melee, −3% health, and a level cap of 500 on official servers. — [Raptor](https://ark.wiki.gg/wiki/Raptor)

### Inferences
- **Template design.** ARK effectively uses one universal growth template: Iw is 20% for HP, 10% for Stamina, Oxygen and Food, 2% for Weight and 5% for Melee. Species differ through B and a handful of deliberate exceptions:
  - Flyers: lower Stamina Iw (5%) and lower tamed Weight and HP growth on the Pteranodon.
  - Argentavis: higher tamed HP (6.075%) and Melee (2.55%) growth.
  - A clone could keep a single growth table and differentiate species with base values plus a few override flags. That is very cheap to author for many creatures.
- **Torpor gives a simple "how hard to knock out" lever:** torpor B × (1 + 0.06 × (level − 1)).

### Gaps
- I did not verify whether ASA changed base values for these eight species. The wiki shows one stat block per species with no ASE/ASA tabs, which suggests the values are shared. The 2026 Araneo rework in ASA did raise "all base stats except Oxygen" ([ASA page](https://ark.wiki.gg/wiki/ARK:_Survival_Ascended)), so ASA does sometimes rebalance stats.
- Triceratops was not pulled. The Ankylosaurus and Doedicurus rows cover heavy herbivores.

---

## 4. Wild level ranges and how wild levels and stat points are rolled

### Takeaway
On official servers (difficulty 5.0), most wild creatures spawn at levels 5–150 in steps of 5 (Tek creatures 6–180 in steps of 6). The level is drawn from a weighted table that skews heavily low: about 54% are levels 5–25, and only 5.5% are 105–150. Each level above 1 adds one point to a random stat. Torpor increases with every level, not from a random point.

### Cited Findings
- **Max wild level formula.** Most creatures reach 30 × difficulty (150 on official). Tek creatures reach 30 × difficulty + 1 step (180 on official). Some cave creatures spawn higher but cannot be tamed. — [ARK Wiki: Leveling](https://ark.wiki.gg/wiki/Leveling)
- **How difficulty becomes steps.** Difficulty sets a level "step": 5.0 gives 5-level increments. Most species pick from 30 steps (5 to 150 at difficulty 5). Wyvern and Rock Drake pick from 38 steps (5 to 190). Tek creatures get a 20% larger step (6-level increments). — [ARK Wiki: Difficulty](https://ark.wiki.gg/wiki/Difficulty)
- **Difficulty settings:**
  - `OverrideOfficialDifficulty=5.0` "will allow common creatures to spawn up to level 150". — [Server configuration](https://ark.wiki.gg/wiki/Server_configuration)
  - Otherwise difficulty = `DifficultyOffset × (mapDifficulty − 0.5) + 0.5`. The Island, Scorched Earth, Aberration and Genesis 2 have map difficulty 4.0 (max 120 at offset 1.0); other maps have 5.0. — [Difficulty](https://ark.wiki.gg/wiki/Difficulty)
- **Level-weight table (most creatures)** — [ARK Wiki: Level weighing](https://ark.wiki.gg/wiki/Level_weighing):

  | Step range | Weight | Levels at official difficulty | Probability |
  |---|---|---|---|
  | 1–5 | 1.0 | 5–25 | 54% |
  | 6–12 | 0.5 | 30–60 | 27% |
  | 13–20 | 0.25 | 65–100 | 13.5% |
  | 21–30 | 0.1 | 105–150 | 5.5% |
- **Map bias toward higher levels.** Some maps set "Dinos Lerp to Max Random Base Level": 0 on The Island, Scorched Earth, Aberration and Extinction; 0.5 on The Center, Ragnarok, Valguero, Crystal Isles and Genesis 1/2. On those maps the rolled level is linearly interpolated toward the top of its weight band, then floored. — [Level weighing](https://ark.wiki.gg/wiki/Level_weighing)
- **Fixed-level creatures.** Jerboa, Leedsichthys, Titanosaur, Giant Bee and Liopleurodon (among others) spawn only at level 1 or the lowest level. — [Level weighing](https://ark.wiki.gg/wiki/Level_weighing)
  - In ASA the Jerboa "is no longer capped to spawn at level 1". — [ASA page](https://ark.wiki.gg/wiki/ARK:_Survival_Ascended)
- **Special spawn ranges** — [ARK Wiki: Taming](https://ark.wiki.gg/wiki/Taming):
  - Wyvern and Rock Drake: 5–190.
  - Event creatures such as GachaClaus: 50–90.
  - Corrupted creatures: 1–500+.
  - Tek creatures: 6–180.
  - Titans: 1500–2350.
- **Point distribution.** "Each wild level results in a point being randomly assigned to one of the creatures stats." — [Leveling](https://ark.wiki.gg/wiki/Leveling)
  - Taming bonus levels are also random: "stat points gained like this are assigned completely randomly, and no stat is prioritised over other". — [Taming](https://ark.wiki.gg/wiki/Taming)

### Inferences
- **About the "lv 150 hunt".** Because only about 5.5% of spawns fall in the top band, and a level 150 needs the exact top step, 150s are rare. This rarity, plus random point allocation, drives the "hunt for a high-level creature with good stat rolls" loop. A clone can tune rarity directly with the four-band weight table.
- **Speed points in ASE are dead rolls.** Wild points can land in Movement Speed even though they have no effect (wild speed Iw = 0), so a high level does not guarantee useful stats.

### Gaps
- I found no explicit source on whether ASA excludes Speed from wild point allocation entirely or allocates points that do nothing. The ASA page says "all creatures do not increase the speed stat, neither wild nor tamed".
- ASA-specific level weights were not found. I assume they are the same as ASE.

---

## 5. Taming: knockout vs passive, food, kibble, taming effectiveness, bonus levels and taming time

### Takeaway
**Knockout taming:** fill the creature's Torpidity, keep it asleep with narcotics, and feed it until "affinity" is full. **Passive taming:** feed an awake creature at intervals.

The core taming math:
- Affinity needed = A0 + A_inc × level.
- Each food item gives affinity × 4 × TamingSpeedMultiplier.
- Food is eaten as hunger drains, which sets the taming time.
- Taming effectiveness falls with each food item eaten (relative to its affinity) and with damage taken.
- Bonus levels = floor(level × TE / 2), up to +74 at level 150.
- Official ASE and ASA servers were running 2× taming on the research date.

### Cited Findings
**Knockout (violent) taming** — [Taming](https://ark.wiki.gg/wiki/Taming):
- Knock the creature out with clubs, slingshots, tranq arrows or darts, or creature attacks, then feed it while unconscious. If food runs out, the taming bar drops. If the creature wakes up, all progress and inventory items are lost.
- Torpor refill items: Narcoberries +8 over 3 s (another section says 7.5); Narcotic +40 over 16 s; Bio Toxin +80 over 16 s.
- Punching an unconscious creature keeps torpor up but costs TE.
- Titanosaur, Rock Elemental, Karkinos and Astrocetus ignore tranquilizers and need turret damage to the head.
- **ASA-only knockout methods:** Fasolasuchus (C4 near its mound) and Yi Ling (disorient with Plant Species Z Fruit). — [Taming](https://ark.wiki.gg/wiki/Taming)
- **ASA Giganotosaurus "Apex Challenge"** (listed on the ASA page; patch date not stated) — [ASA page](https://ark.wiki.gg/wiki/ARK:_Survival_Ascended):
  - The Giga is "no longer tamed through a standard knockout encounter".
  - You carry an Apex Offering crafted from Alpha trophies to start the challenge.
  - The Giga's own attacks raise its Torpidity, which is capped at 50% until it Enrages and you survive the Enrage.

**Torpor math used by the wiki calculator** — [Module:TamingTable](https://ark.wiki.gg/wiki/Module:TamingTable):
- Total torpor = `torpor1 + torporIncrease × (level − 1)`.
- Torpor depletion per second ≈ `P0 + (level − 1)^0.8004 / (22.3967 / P0)`.
- Assumed torpor per hit, body shot, 100% melee:
  - Wooden club 10, slingshot 24.5.
  - Bow tranq arrow 90 (20 dmg × 4.5). Crossbow tranq 157.5.
  - Longneck tranq dart 221. Shocking dart 442.
- Narcotics needed = `ceil(extraTorpor / (40 + 8 × depletion))`.
- A crossbow tranq arrow applies torpor equal to 200% of health damage instantly, plus 250% over 5 s. Stacked tranq effects add up their duration. — [Torpidity](https://ark.wiki.gg/wiki/Torpidity)

**Passive (non-violent) taming** — [Taming](https://ark.wiki.gg/wiki/Taming):
- The first feeding "binds" the creature to the survivor.
- TE does not decay unless the creature takes damage or starves.
- The second feeding must come within a set window, and walking too far away resets progress.
- Feed again at about 90% hunger.
- Some species prefer kibble when tamed passively (e.g., Diplodocus Regular, Ichthyosaurus Simple, Mesopithecus Basic).
- **ASA-only unique passive tames:** Shastasaurus, Ceratosaurus, Deinosuchus, Cosmo and others.
- **ASA wild babies.** "Wild babies" spawn with their parents in ASA. They can be claimed once the parent is dead or tamed, but keep their wild level with no extra taming levels, unless claimed with a Gigantoraptor. — [Wild babies](https://ark.wiki.gg/wiki/Wild_babies)

**Food preferences and eating thresholds** — [Taming](https://ark.wiki.gg/wiki/Taming):
- Herbivores eat berries when hunger has dropped 20 points (Mejoberries 30) and crops at 40.
- Carnivores eat meat at 50.
- Kibble is eaten at 80 by default (some species use 135, 120, 53.3, 25 or 20).
- If preferred food is in the inventory, the creature waits until it can eat that.
- Carnivores prefer Raw Mutton and Raw Prime Meat over everything except their kibble.
- Herbivores have no fast food except kibble. Crops give better TE but are not faster.

**Relative taming speed vs Raw Meat 1×** — [Taming](https://ark.wiki.gg/wiki/Taming):
- Broth of Enlightenment about 50× (Arthropluera).
- Rare Flower 25.1× (Microraptor).
- Raw Mutton 7.5×.
- Preferred Kibble 5×.

**Food data** (affinity / food value) — [Module:TamingTable/food](https://ark.wiki.gg/wiki/Module:TamingTable/food):
- Kibble 400 / 53.28
- Raw Mutton 187.5 / 50
- Raw Prime Meat 150 / 50
- Raw Meat 50 / 50
- Cooked Meat 25 / 25
- Raw Fish 20 / 25
- Mejoberry 30 / 30
- Berries 20 / 20
- Vegetables (crops) 40 / 40

**Kibble tiers** (ASE post-Homestead and ASA): Basic, Simple, Regular, Superior, Exceptional, Extraordinary. Preferred tiers for the sample species — [Module:TamingTable/creatures](https://ark.wiki.gg/wiki/Module:TamingTable/creatures):
- Basic: Dodo, Parasaur.
- Simple: Raptor.
- Regular: Pteranodon, Ankylosaurus, Doedicurus.
- Superior: Argentavis.
- Exceptional: Rex.

**Taming math** — [Module:TamingTable](https://ark.wiki.gg/wiki/Module:TamingTable); [ARK Smart Breeding Taming.cs](https://github.com/cadon/ARKStatsExtractor/blob/master/ARKBreedingStats/Taming.cs):
- `affinityNeeded = affinityNeeded0 + affinityIncrease × level`
- `effectiveFoodAffinity = foodAffinity × wakeAffinityMult (passive tames only) × 4 × TamingSpeedMultiplier`. The ×4 accounts "for the x4 taming introduced in August 2020"; ASB hard-codes `HardCodedTamingMultiplier = 4`.
- `pieces = ceil(affinityNeeded / effectiveFoodAffinity)`
- `seconds = ceil(pieces × foodValue / (foodConsumptionBase × foodConsumptionMult))`
- The ASE patch 313.5 also "Doubled harvesting, taming, and XP rates in the core game". — [Experience](https://ark.wiki.gg/wiki/Experience)

**Taming parameters of the sample species** — [Module:TamingTable/creatures](https://ark.wiki.gg/wiki/Module:TamingTable/creatures):

| Species | affinityNeeded0 | affinityIncrease per level | tamingIneffectiveness | Torpor depletion base (P0) |
|---|---|---|---|---|
| Dodo | 450 | 22.5 | 1.333 | 0.3 |
| Raptor | 1200 | 60 | 3.125 | 0.3 |
| Parasaur | 1500 | 75 | 0.4 | 0.3 |
| Rex | 3450 | 150 | 1.25 | 0.725 |
| Argentavis | 2000 | 100 | 1.875 | 0.3 |
| Pteranodon | 1200 | 60 | 3.125 | 0.3 |
| Ankylosaurus | 3000 | 150 | 0.2 | 0.3 |
| Doedicurus | 4000 | 150 | 0.2 | 0.75 |

**Wiki taming tables at level 150, TamingSpeedMultiplier 1** — rendered tables on [Dodo](https://ark.wiki.gg/wiki/Dodo), [Raptor](https://ark.wiki.gg/wiki/Raptor), [Parasaur](https://ark.wiki.gg/wiki/Parasaur), [Rex](https://ark.wiki.gg/wiki/Rex), [Argentavis](https://ark.wiki.gg/wiki/Argentavis), [Ankylosaurus](https://ark.wiki.gg/wiki/Ankylosaurus):

| Species (lv 150) | Preferred kibble | Basic food | KO cost | Torpor depletion |
|---|---|---|---|---|
| Dodo | Basic ×3, 1:04 | Berries ×48, 6:24 | 4 bow tranq arrows | 1.04/s |
| Raptor | Simple ×7, 6:13 | Raw Meat ×51, 42:31, plus 18 Narcotics | 20 bow tranq arrows | 1.04/s; fully wakes in 28:48 |
| Parasaur | Basic ×8, 4:16 | Berries ×160, 32:00, plus 11 Narcotics | 17 bow tranq arrows | 1.04/s |
| Rex | Exceptional ×17, 36:14 | Raw Meat ×130, 4:20:00, plus 394 Narcotics | Torpor 15,407: 172 bow tranq arrows, 98 crossbow, 70 tranq darts, 35 shocking darts | 2.51/s; fully wakes in 1:42:38 |
| Argentavis | Superior ×11, 26:23 | Raw Meat ×85, 3:11:16, plus 123 Narcotics | 67 bow tranq arrows | 1.04/s |
| Ankylosaurus | Regular ×16, 25:35 | Berries ×319, 3:11:25, plus 160 Narcotics | 47 bow tranq arrows | 1.04/s |

**Rex at level 1 for scale:** 3 Exceptional Kibble (6:24) or 18 Raw Meat (36:00). KO takes 155 club hits, 64 slingshot hits, 18 bow tranq arrows, 10 crossbow tranq arrows, 8 tranq darts or 4 shocking darts. — [Rex](https://ark.wiki.gg/wiki/Rex)

**Taming effectiveness (TE)** — [Taming](https://ark.wiki.gg/wiki/Taming):
- TE starts at 100%. It decreases when the creature eats food from its inventory and when it takes damage while unconscious.
- Basic formula: "`TE = 1 / (1 + [number of food eaten] + [damage taken])`, with some additional weighting multipliers".
- Preferred kibble costs only slightly more TE than the fastest foods.
- Passive tames lose TE only when they take damage or starve.
- Special cases: Bloodstalker always starts at 30% TE and gains TE by feeding. Troodon and Pegomastax keep 100% because they don't technically eat.
- **ASB's exact food term:** `TE = 1 / (1 + tamingIneffectiveness × Σ(pieces / effectiveFoodAffinity))`. Damage is ignored there because the calculator has no input for it. — [ASB Taming.cs](https://github.com/cadon/ARKStatsExtractor/blob/master/ARKBreedingStats/Taming.cs)

**Bonus levels** — [Taming](https://ark.wiki.gg/wiki/Taming):
- `bonus = floor(L × TE / 2)`. Example: a level-90 Rex at 85% TE gets 38 bonus levels.
- Maximum: `150 × 99.9% / 2 → 74`, giving level 224.
- Bonus levels count as wild levels for later level-ups and for breeding.
- Bred newborns count as 100% TE for stat multipliers but get no bonus levels.
- Level 150 → 224; Tek level 180 → 269. — [Leveling](https://ark.wiki.gg/wiki/Leveling)
- Sanguine Elixir multiplies the affinity needed by 0.7. — [ASB Taming.cs](https://github.com/cadon/ARKStatsExtractor/blob/master/ARKBreedingStats/Taming.cs)

**Live official rates (dynamicconfig on 2026-11-28)** — [ASE dynamicconfig](http://arkdedicated.com/dynamicconfig.ini); [ASA dynamicconfig](https://cdn2.arkdedicated.com/asa/dynamicconfig.ini). ASE and ASA files have identical values for these:
- TamingSpeedMultiplier=2.0
- HarvestAmountMultiplier=2.0
- XPMultiplier=2.0
- MatingIntervalMultiplier=0.5
- BabyMatureSpeedMultiplier=2.0
- EggHatchSpeedMultiplier=2.0
- BabyCuddleIntervalMultiplier=0.6
- BabyImprintAmountMultiplier=2.0
- **Default without dynamic overrides:** TamingSpeedMultiplier is 1.0, and "Higher values make taming faster". — [Server configuration](https://ark.wiki.gg/wiki/Server_configuration)

### Inferences
These are my calculations with the formulas above; the arithmetic is checked.
- **Raptor lv 150:**
  - At 1× taming: 7 Simple Kibble, about 98.6% TE, +73 levels. On Raw Meat: 51 pieces, about 55.6% TE, +41 levels.
  - At the current official 2×: 4 kibble, about 3.5 min, about 99.6% TE, +74 levels. Raw Meat: 26 pieces, 21.7 min, about 83.1% TE, +62 levels.
- **Rex lv 150:**
  - At 1× taming: 17 Exceptional Kibble, about 98.7% TE, +74 levels. On Raw Meat: about 55.2% TE, +41 levels.
  - At 2×: 9 kibble, 19.2 min, about 99.65% TE. Raw Meat: 65 pieces, 2 h 10 min, about 83.1% TE.
- **Design pattern.** Better food is both faster and yields stronger tames, because TE depends on pieces per unit of affinity. At about 98.7% TE kibble barely loses anything, while the 55% Raw Meat tame loses 33 of 74 possible bonus levels. This doubles as a crafting sink: kibble needs eggs, so players must tame egg-layers first.
- **The "+50% of wild level" cap is in practice "+49.9%".** Level 150 maxes at +74, not +75.
- **Why torpor depletion scales:** large high-level creatures need dozens to hundreds of narcotics. Narcotic cost is the main resource sink of slow foods.

### Gaps
- Dododex (dododex.com) blocked automated fetching (HTTP 403), so I could not cross-check per-creature numbers there. The wiki module and ASB source were used instead.
- The exact in-game TE penalty per point of damage while unconscious is not given numerically on the wiki, only as a term in the formula.
- I found no confirmation of whether the 2.0 official taming rate is a permanent baseline or a temporary event. The dynamicconfig is a live file that Wildcard changes during events.
- I did not research ASA-specific changes to taming numbers for these classic species (affinity, kibble tiers). The wiki taming tables are labeled ASE only.

---

## 6. Post-tame leveling: XP sources, max levels and the official level cap

### Takeaway
A tame can gain **88 domestic levels** after taming (up from 73 before Genesis Part 2). Each level is one player-chosen stat point. Max levels on official servers:
- Normal creature: 150 wild + 74 TE bonus + 88 = **312**.
- Tek creature: 180 + 89 + 88 = 357.
- Hard cap: **450** (500 for Genesis-era creatures and the Dinopithecus). Tames over the cap are deleted at server restart.

Tames earn XP mostly from kills, plus small passive drips. Kill XP = BaseXP × (1 + 0.1 × (level − 1)).

### Cited Findings
- **Domestic levels.** "You can level up a tamed creature 88 times past the original level it was tamed at (after Taming Effectiveness is applied)." Before Genesis: Part 2 the limit was 73 for most creatures. — [Leveling](https://ark.wiki.gg/wiki/Leveling); the wiki value template currently reads 88 — [Template:SpeciesMaxDomesticatedLevel](https://ark.wiki.gg/wiki/Template:SpeciesMaxDomesticatedLevel)
- **History of the domestic cap (ASE).** It was 38 at patch 174.0 and rose to 88 by 329.5. — [Leveling](https://ark.wiki.gg/wiki/Leveling)
- **Exceptions to the 88-level rule:** Titans and the Mek cannot be leveled. — [Taming](https://ark.wiki.gg/wiki/Taming)
- **Max level outside breeding** — [Taming](https://ark.wiki.gg/wiki/Taming):
  - Standard: 150 + 74 + 88.
  - Reaper King offspring: up to 75 pregnancy levels.
  - Wyvern and Rock Drake eggs: up to 190, so max 278.
  - The wiki states 349 for Tek creatures, which conflicts with 180 + 89 + 88 = 357. Neither the current rule nor the old 73-level rule (342) gives 349, so the wiki figure is unexplained and probably outdated.
- **Hard cap.** "On official servers, tamed Creatures have a hard-capped limit at level 450." Genesis DLC creatures (including R- and X-creatures) and the Lost Island Dinopithecus get 500. — [Leveling](https://ark.wiki.gg/wiki/Leveling)
  - Tames at the cap gain no more XP. Tames above it disappear on server or game restart unless cryopodded. Babies born above the cap disappear instantly.
  - The server setting `DestroyTamesOverLevelClamp` (in both ASE and ASA) deletes tames over the value on server start, and "Official servers have it set to 450". — [Server configuration](https://ark.wiki.gg/wiki/Server_configuration)
- **XP is per domestic level.** XP needed to level is the same regardless of the level at taming. — [Taming](https://ark.wiki.gg/wiki/Taming)
- **Creature XP table (multiplayer)** — [Leveling](https://ark.wiki.gg/wiki/Leveling):

  | Domestic level | XP needed | Cumulative XP |
  |---|---|---|
  | 1 | 10 | 10 |
  | 10 | 100 | 550 |
  | 30 | 300 | 4,650 |
  | 40 | 958 | 10,540 |
  | 50 | 4,994 | 41,000 |
  | 60 | 50,000 | 275,000 |
  | 70 | 380,000 | 2,080,000 |
  | 80 | 961,974 | 8,657,765 |
  | 88 | 2,468,220 | 22,213,960 |

  The single-player curve is much flatter (88 = 1,782,178 total). "Currently a Dino can't have more than 22213960 XP."
- **Kill XP formula.** Kill XP = `BaseXP × (1 + 0.1 × (Level − 1))`, so a level-151 kill gives 16× base. — [Experience](https://ark.wiki.gg/wiki/Experience)
  - Base XP values: Rex 30, Doedicurus 7, Ankylosaurus 6, Dodo 0.5. — infoboxes on [Rex](https://ark.wiki.gg/wiki/Rex), [Doedicurus](https://ark.wiki.gg/wiki/Doedicurus), [Ankylosaurus](https://ark.wiki.gg/wiki/Ankylosaurus), [Dodo](https://ark.wiki.gg/wiki/Dodo)
- **Passive and shared XP** — [Experience](https://ark.wiki.gg/wiki/Experience):
  - Tames get a "drip" of 0.66 XP per minute when a player is logged in and in range.
  - Tames get no tribe XP from crafting unless a tribemate is crafting while riding them.
  - Cryopodded tames earn passive XP at idle rates × 1.05, and creatures at max level earn none.
  - Riders get 50% of their mount's XP (since patch 172.3).
- **ASA 32.12:** "Tamed dinos correctly no longer award XP or shared XP", meaning killing tamed creatures gives no XP. — [Experience](https://ark.wiki.gg/wiki/Experience)
- **XP boosts for tames.** Golden Hesperornis Egg gives +500% if the creature is small, +10% otherwise. Lystrosaurus gives +35%. — [Leveling](https://ark.wiki.gg/wiki/Leveling)
- **Notable XP sources** — [Leveling](https://ark.wiki.gg/wiki/Leveling):
  - Titanosaur kills give 80,000–112,000 XP.
  - Baby creatures give the same kill XP as adults (Carcharodontosaurus baby 3,000 XP, the highest breedable).
  - Alphas give "massive" XP.
  - ASA 59.4–59.5: Enraged Rex and Trike give 3× XP.
- **Harvesting XP** (survivor values; the page does not separate tame values) — [Experience](https://ark.wiki.gg/wiki/Experience):
  - Wood or stone with a Stone Hatchet: 0.3 per hit.
  - Wood or stone with a Stone Pick: 0.2 per hit.
  - Fiber or berries by hand: 0.2 per action.
- **Phoenix:** it "does not receive experience if a creature dies from the damage over time of the fireball" (no kill credit). — [Phoenix](https://ark.wiki.gg/wiki/Phoenix)

### Inferences
- **Worked kill XP:** a level-150 Rex gives 30 × (1 + 0.1 × 149) = **477 XP** before the server XP multiplier (954 XP at the current official 2×). A level-150 Dodo gives 7.95.
- **The XP curve explodes.** It is linear (10 per level) through level 30 and then jumps: about 50,000 per level at 60 and about 2.5M at 88. Most tames reach roughly +60 quickly, and the last ~20 levels act as a long-term grind or prestige band.
- **Why the cap gap exists.** Typical max tame level is 312, while the hard cap is 450. The gap leaves room for breeding stacks and mutations (out of scope here). The deletion rule exists to stop server-killing stat inflation and exploits.

### Gaps
- I did not find an explicit ASA statement confirming 88 domestic levels. The wiki's Leveling and template pages are not split by game, so I infer ASA uses the same 88 and the same 450 cap (`DestroyTamesOverLevelClamp` is marked inASA = Yes).
- I found no documented Phoenix-specific leveling mechanic beyond the no-credit fireball note. Any claim that the Phoenix levels only by cooking, or similar, is unverified.
- The wiki does not quantify how much XP a tame gets from harvesting (e.g., an Ankylo mining metal).

---

## 7. Imprinting: how it works and what bonus it gives

### Takeaway
Bred babies periodically request care: a specific food, a cuddle, or a walk. Each completed care adds a fixed imprint percentage, which depends on the species' maturation time. 100% imprint gives:
- **+20% to every stat except Stamina, Oxygen and Crafting Skill**, including Torpidity and (for ground creatures) Speed.
- **+30% damage and +30% resistance** while the imprinter rides the creature.

Missed care just forfeits that percentage. There is no penalty.

### Cited Findings
- **Who imprints and what they get.** With default config, only the player who claimed the newborn can imprint. The stat bonuses are permanent and survive trades. The rider bonus applies only when the imprinter rides. — [ARK Wiki: Imprinting](https://ark.wiki.gg/wiki/Imprinting)
- **Care requests** — [Imprinting](https://ark.wiki.gg/wiki/Imprinting):
  - A random comfort food (carnivores may ask for berries and vice versa), a cuddle, or a walk (whistle-follow the baby about 0–20 foundations).
  - Re-rolling the request by cryopodding the baby "no longer works in ASA". A tamed Gigantoraptor's Baby Call can change the requirement.
- **Interval.** About 8 hours on official default (about 4 hours before patch 275.4). The default cuddle interval constant is 28,800 s. — [Imprinting](https://ark.wiki.gg/wiki/Imprinting)
  - `BabyCuddleIntervalMultiplier` "set at 1.0 the imprint request is every 8 hours". — [Server configuration](https://ark.wiki.gg/wiki/Server_configuration)
- **Imprint per care:** `V = IAM / (TMT / (MSP × DCIT × CIM) − 0.25)`, clamped to [0, 1]. — [Imprinting](https://ark.wiki.gg/wiki/Imprinting)
  - TMT = total maturation time. MSP = BabyMatureSpeedMultiplier. DCIT = 28,800. CIM = BabyCuddleIntervalMultiplier. IAM = BabyImprintAmountMultiplier.
  - Official-default examples: Rex about 9%, Carnotaurus 20%, Parasaur 33%, Dilophosaur 50%, Archaeopteryx 100%, Giganotosaurus 4%.
- **Stat bonus at 100%** — [Imprinting](https://ark.wiki.gg/wiki/Imprinting):
  - "+20% to base stats, including speed and torpor". Excluded: stamina, oxygen and crafting skill. The bonus scales linearly (50% imprint gives about +10%).
  - In the formula it multiplies the wild value: `(1 + IB × 0.2 × IBM)`. — [Creature stats calculation](https://ark.wiki.gg/wiki/Creature_stats_calculation)
- **Flyers and speed.** Mountable flyers do not get the movement-speed bonus. Exceptions: the Snow Owl until patch 304.44, and mobile flyers. — [Imprinting](https://ark.wiki.gg/wiki/Imprinting)
- **Rider bonus.** "There is a damage and resistance bonus of 30%." It stacks multiplicatively with the imprint stat bonus. A fully imprinted creature ridden by its imprinter can deal about 2.67× the damage of an unimprinted one. — [Imprinting](https://ark.wiki.gg/wiki/Imprinting)
- **No decay.** "Any imprinting done is permanent and will not decay if you neglect to imprint the creature afterwards." — [Imprinting](https://ark.wiki.gg/wiki/Imprinting)
- **Other notes** — [Imprinting](https://ark.wiki.gg/wiki/Imprinting):
  - Sanguine Elixir gives a one-time 30% imprint to non-adults.
  - Imprints are not inherited by offspring and are lost on cloning.
  - Wild-claimed babies are ASA-exclusive.
- **Server levers** (all default 1.0) — [Server configuration](https://ark.wiki.gg/wiki/Server_configuration):
  - `BabyImprintAmountMultiplier`: added in 312.35.
  - `BabyImprintingStatScaleMultiplier`: 0 disables the system.
  - `BabyCuddleIntervalMultiplier`.
  - `BabyCuddleLoseImprintQualitySpeedMultiplier`.
- **Current official values (2026-11-28 dynamicconfig, ASE and ASA):** BabyCuddleIntervalMultiplier 0.6, BabyImprintAmountMultiplier 2.0, BabyMatureSpeedMultiplier 2.0. — [ASE dynamicconfig](http://arkdedicated.com/dynamicconfig.ini); [ASA dynamicconfig](https://cdn2.arkdedicated.com/asa/dynamicconfig.ini)

### Inferences
- **Current official care interval:** with CIM 0.6, care requests come about every 28,800 × 0.6 = 17,280 s (about 4.8 h). Combined with IAM 2.0 and 2× maturation, 100% imprints are easier than the 1.0 defaults suggest. This is an inference from the formula; I did not observe it in game.
- **Why imprinting is designed this way.** Because it is permanent and has no penalty, it works as an engagement reward ("check in every few hours") rather than a punishment. On mobile, the same loop maps naturally to push-notification care requests.

### Gaps
- I did not find whether ASA changed the +20% stat or +30% rider values. The wiki does not split them by game.

---

## 8. Notable ARK Mobile and Ultimate Mobile Edition differences

### Takeaway
- **Mobile (Legacy, 2018):** simplified ARK with The Island only.
  - Taming rate fixed at 1.75. Tame caps (40 single-player; 12 per tribe member up to 120 on multiplayer).
  - Selectable difficulties that set wild level ranges (up to 15–450 on Brutal) and tamed caps (450, or 600 on Brutal).
  - Monetized helpers: Ancient Amber revives, pheromones and a Primal Pass.
  - Tame Chronicling instead of cryopods.
- **UME (Dec 2024):** a Grove Street Games port of full ASE with all canonical maps. It behaves like ASE on creature stats.

### Cited Findings
- **Mobile (Legacy) core differences** — [ARK Wiki: ARK: Survival Evolved Mobile](https://ark.wiki.gg/wiki/ARK:_Survival_Evolved_Mobile):
  - "Taming rate is set to 1.75."
  - Taming limit is 40 animals in single-player, or 12 per tribe member (up to 120) on multiplayer. Primal Pass extends it to 60.
  - Only The Island map. Megatherium, Daeodon, Troodon and Pegomastax must be killed in dungeons and revived with Ancient Amber to tame.
  - Dodos can be bred for size (rideable or shoulder-sized).
  - Equus has a special "Equus Power" stat for racing speed and stamina.
- **Mobile difficulty modes** — [Difficulty](https://ark.wiki.gg/wiki/Difficulty):

  | Mode | Wild levels | XP rate | Tamed max level |
  |---|---|---|---|
  | Easy | 1–30 | 100% | 450 |
  | Medium | 5–150 | 80% | 450 |
  | Hard | 10–300 | 50% | 450 |
  | Brutal | 15–450 | 5% (double kill XP, no crafting or harvesting XP) | 600 |

  Hardcore mode loses levels on death but doubles XP and harvest.
- **Primal Pass (Mobile Legacy):** $4.99/month or $39.99/year. It gives a permanent double XP buff and 20 additional tame slots, among other perks. — [ARK: Survival Evolved Mobile](https://ark.wiki.gg/wiki/ARK:_Survival_Evolved_Mobile)
- **Tame Chronicling (Mobile Legacy)** — [Mobile:Tame Chronicling](https://ark.wiki.gg/wiki/Mobile:Tame_Chronicling):
  - It stores a tame as its Creature Implant to free a tame slot. The creature must be awake and at full Health, and the process costs Eery Element.
  - Revival at a Revival Platform costs 2 Ancient Amber regardless of level.
  - Unlike cryopods, it has no timer.
- **Carnivore Pheromone (Mobile, 60 Ancient Amber):** fed to a female carnivore, it triples mating distance and triples the mutation chance. — [Mobile:Carnivore Pheromone](https://ark.wiki.gg/wiki/Mobile:Carnivore_Pheromone)
- **Mobile kibble.** The wiki notes that the 5× "Preferred Kibble" model "does not apply after the Homestead update on PC and Console". This implies Mobile kept the older kibble system, which is keyed to egg type. — [Taming](https://ark.wiki.gg/wiki/Taming)
  - The wiki taming-table template has a separate "ARK: Survival Evolved Mobile" data tab (Module:TamingTableMobile), so Mobile taming numbers differ. — [Template:TamingTable](https://ark.wiki.gg/wiki/Template:TamingTable)
- **Imprinting on mobile.** Mobile flyers are an exception to the rule that mountable flyers get no imprint speed bonus. — [Imprinting](https://ark.wiki.gg/wiki/Imprinting)
- **Mobile player level cap:** 100 in Legacy Mobile vs 195 in UME. — [Leveling](https://ark.wiki.gg/wiki/Leveling)
- **UME** — [ARK Wiki: ARK: Ultimate Mobile Edition](https://ark.wiki.gg/wiki/ARK:_Ultimate_Mobile_Edition):
  - Ported by Grove Street Games and released free on December 18, 2024 (App Store, Google Play, Epic Games for Mobile).
  - Contains "all ASE canonical maps and Ragnarok". Its aim is an experience similar to PC and console.
  - Monetization: ARK Pass (€5.99/month), God Console, map bundles, and Keys currency, plus premium cryopod variants.
- **UME rates (secondhand).** A Dododex rates snapshot reportedly lists UME official servers at 3× taming, harvest, XP, maturation and imprint, with 0.5× mating interval and 0.6× cuddle interval. — [Dododex rates](https://www.dododex.com/rates) (seen only via search-result summary; direct fetch returned 403)

### Inferences
- **Free-to-play pressure points.** Mobile Legacy is the closest analog to an Android free-to-play taming game. Its knobs:
  - A flat faster taming rate (1.75×).
  - Hard tame-slot caps that are monetized (+20 slots via subscription).
  - Premium-currency revives for dead tames and paid pheromones that boost breeding outcomes.
  - Difficulty modes that trade XP rate for higher wild levels.
- **UME adds nothing new for stat design.** Its stat math should be identical to ASE, so it gives no new design information beyond ASE.

### Gaps
- I could not access Module:TamingTableMobile or a Mobile per-creature taming table, so I have no Mobile-specific affinity, kibble or TE numbers.
- I found no reliable source on whether Mobile Legacy uses the same IdM, TaM and TmM modifiers (0.2 / 0.14 / 0.44).
- UME official rates rest only on a Dododex snapshot I could not open directly. They also may be event-dependent.
- I found no UME-specific creature-stat or taming patch notes.
