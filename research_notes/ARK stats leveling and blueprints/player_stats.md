# ARK Survivor (Player) Stat System: ASE, ASA and Mobile

Scope: survivor stats only, at official 1x defaults. The main source is the official ARK wiki (ark.wiki.gg). I read its raw wikitext on 2026-11-28. Most stat pages are written for ASE and have ASE patch changelogs. ASA is called out where a source says it differs. Where a value has no ASA-specific source, assume it is the ASE value carried into ASA unless noted.

---

## 1. Per-stat reference: base value at level 1, gain per level point, and what each stat does

### Takeaway
Every survivor starts with 100 in each "pool" stat (Health, Stamina, Oxygen, Food, Water, Weight). Each level point adds +10 to most of them; Oxygen gets +20. The "multiplier" stats start at 100%: Melee gets +5% per point, Movement Speed +1.5% (ASE only on official) and Crafting Skill +10%. Fortitude starts at 0 and gains +2 per point. Torpidity is a fixed pool of 200 with a knockout at 50 (+1 per Fortitude point), and it cannot be leveled. One level-up gives one stat point.

### Cited Findings

**Master table (official 1x, from the wiki's Human page "Base Stats and Growth")**

| Stat | Level-1 value | Per level point | Source |
|---|---|---|---|
| Health | 100.0 | +10.0 | [Human](https://ark.wiki.gg/wiki/Human) |
| Stamina | 100.0 | +10.0 | [Human](https://ark.wiki.gg/wiki/Human) |
| Oxygen | 100.0 | +20.0 | [Human](https://ark.wiki.gg/wiki/Human) |
| Food | 100.0 | +10.0 | [Human](https://ark.wiki.gg/wiki/Human) |
| Water | 100.0 (base) | +10.0 | [Water](https://ark.wiki.gg/wiki/Water); [Server configuration (PlayerBaseStatMultipliers table)](https://ark.wiki.gg/wiki/Server_configuration) |
| Weight | 100.0 | +10.0 | [Human](https://ark.wiki.gg/wiki/Human) |
| Melee Damage | 100% (the Human table also shows "8", which is the fist's base damage) | +5.0% | [Human](https://ark.wiki.gg/wiki/Human); [Melee Damage](https://ark.wiki.gg/wiki/Melee_Damage) |
| Movement Speed | 100% | +1.5% (was +2% before ASE patch 259.0) | [Human](https://ark.wiki.gg/wiki/Human); [Movement Speed](https://ark.wiki.gg/wiki/Movement_Speed) |
| Fortitude | 0 | +2 | [Human](https://ark.wiki.gg/wiki/Human); [Fortitude](https://ark.wiki.gg/wiki/Fortitude) |
| Crafting Skill | 100% | +10.0% | [Human](https://ark.wiki.gg/wiki/Human); [Crafting Skill](https://ark.wiki.gg/wiki/Crafting_Skill) |
| Torpidity | 200 (max pool; the knockout happens at 50 no matter how large the pool is) | N/A (not levelable) | [Human](https://ark.wiki.gg/wiki/Human); [Server configuration](https://ark.wiki.gg/wiki/Server_configuration) |
| Temperature (internal stat index 6) | 0.0 | unused | [Server configuration](https://ark.wiki.gg/wiki/Server_configuration) |

- Leveling: when a survivor or tame earns enough XP to level up, it gets one point to spend on a stat. XP comes from harvesting, crafting, hunting and similar actions. — [Attributes](https://ark.wiki.gg/wiki/Attributes)
- Base walking speeds listed for the Human (in game units per second): walking 492.8 (sprinting 892), crouching 200, crawling 75, swimming 300. — [Human](https://ark.wiki.gg/wiki/Human)
- Stamina costs listed on the Human page: punch 5, jump 5, run 5. Punch damage is 8 and it inflicts torpor. Males punch 3 times per second, females 2 times per second. — [Human](https://ark.wiki.gg/wiki/Human)

**Health**
- When Health reaches 0 the survivor dies. At or below 30 HP the survivor becomes "Injured" and moves much slower. Damage comes from attacks, falling, drowning and extreme temperatures. — [Health](https://ark.wiki.gg/wiki/Health)
- The Injured status applies below 30 HP. While Injured you can't jump, can't run, can't recover stamina, you move slower, and Torpidity rises faster. — [Status effects](https://ark.wiki.gg/wiki/Status_effects)
- Raising max Health does not fill the new points. You must wait for the extra 10 HP to regenerate. Heartbeat and heavy-breathing audio starts once 50% of health is lost. — [Health](https://ark.wiki.gg/wiki/Health)
- Armor reduces health lost to most damage sources, but not suffocation or falling. A larger HP pool also buys more time while starving or suffocating. — [Health](https://ark.wiki.gg/wiki/Health)

**Stamina**
- Running, jumping, swimming, harvesting and attacking drain Stamina. Water drops faster while Stamina is being consumed, and Food drops faster while Stamina is regenerating. — [Stamina](https://ark.wiki.gg/wiki/Stamina)
- Walking does not drain stamina, but stamina regenerates more slowly while walking than while standing still. Crouching or going prone slows Food and Water drain during stamina recovery. Crouched attacks cost less stamina. — [Stamina](https://ark.wiki.gg/wiki/Stamina)
- Stimberry: +5 Stamina, −10 Torpidity, −10 Water, +1.5 Food. — [Stimberry](https://ark.wiki.gg/wiki/Stimberry)

**Oxygen**
- Oxygen controls how long you can hold your breath underwater and also improves swim speed. At 0 Oxygen you start Suffocating and Health drains rapidly until you surface or die. — [Oxygen](https://ark.wiki.gg/wiki/Oxygen)
- Each second underwater costs about 3 Oxygen, so breath time ≈ Oxygen / 3 seconds. The base 100 Oxygen gives about 33 s, and each point (+20 O2) adds about 7 s. Example: 300 O2 ≈ 100 s. — [Oxygen](https://ark.wiki.gg/wiki/Oxygen)
- Each Oxygen point adds about 1.2% swim speed. SCUBA Flippers multiply all swim bonuses by 2.5x. ASE patch v256 cut the swim-speed gain from Oxygen by 80%. Servers can tune this with `OxygenSwimSpeedStatMultiplier` (default 1.0, ASE and ASA). — [Oxygen](https://ark.wiki.gg/wiki/Oxygen); [Server configuration](https://ark.wiki.gg/wiki/Server_configuration)

**Food**
- Food drains slowly over time. Using stamina or regenerating health drains it faster, as does being Cold or Injured. Better thermal insulation lowers the consumption rate. At 0 the survivor is Starving: about −1 HP every 5 seconds and Torpidity rises gradually. — [Food](https://ark.wiki.gg/wiki/Food)
- Each point adds +10 max Food. It does not change how much nutrition food items give. — [Food](https://ark.wiki.gg/wiki/Food)

**Water**
- Water drains slowly over time. Stamina use, being Hot, sprinting, and eating Stimberries or Auric Mushrooms all speed it up. At 0 the survivor is Dehydrated: about −1 HP every 5 seconds and Torpidity rises gradually. — [Water](https://ark.wiki.gg/wiki/Water)
- While Dehydrated, Stamina also does not regenerate. — [Status effects](https://ark.wiki.gg/wiki/Status_effects)
- Each point adds +10 max Water. The wiki calls it "a waste of a point" for most players. — [Water](https://ark.wiki.gg/wiki/Water)

**Weight**
- Weight is carry capacity: +10 per point. The full slowdown rules are in section 3. — [Weight](https://ark.wiki.gg/wiki/Weight)

**Melee Damage**
- Melee Damage is a multiplier on a weapon's or tool's base damage. It also raises harvest yield from renewable resources and the chance of rare resources. It does not affect ranged weapons. It does raise most dino attack damage (for creatures). — [Melee Damage](https://ark.wiki.gg/wiki/Melee_Damage)
- Formula: Damage = Weapon Base Damage × Weapon Damage Quality Multiplier × Survivor Melee Multiplier × server PlayerDamageMultiplier. Worked example: 90 × 150% × 200% × 2.0 = 540. — [Melee Damage](https://ark.wiki.gg/wiki/Melee_Damage)
- ASE patch 170.0 cut fist damage by 20%. — [Melee Damage](https://ark.wiki.gg/wiki/Melee_Damage)

**Movement Speed**
- Each point adds +1.5% walk and sprint speed and +1.2% swim speed. The swim bonus stacks with the one from Oxygen. Patch 259 lowered the gain from 2% to 1.5%. — [Movement Speed](https://ark.wiki.gg/wiki/Movement_Speed)

**Fortitude**
- Fortitude resists Weather, Torpidity and Disease. It adds natural hypothermal and hyperthermal insulation and softens Hypothermia and Hyperthermia. It also resists torpor sources such as Narcotics, tranquilizer arrows, slingshot hits and scorpion stings. — [Fortitude](https://ark.wiki.gg/wiki/Fortitude)
- Each point gives +2 Fortitude, which gives +4.5 hypothermal and +4.5 hyperthermal insulation. The HUD rounds down. Table values: 10 points = 20 Fortitude = 45 insulation; 25 points = 50 Fortitude = 112; 50 points = 100 Fortitude = 225. — [Fortitude](https://ark.wiki.gg/wiki/Fortitude)
- Resisting the hypothermia effects at −5 °C (23 °F) takes at least 200 hypothermal insulation, so Fortitude alone is impractical against weather. Being inside a building adds +112 hypothermal and +56 hyperthermal insulation. — [Fortitude](https://ark.wiki.gg/wiki/Fortitude)
- Each point raises the knockout threshold by 1: 0 points means KO at 50 torpor, 1 point means KO at 51, and so on. It also slows torpor gain and speeds torpor loss. Fortitude reduces torpor from damage but not the damage itself. — [Fortitude](https://ark.wiki.gg/wiki/Fortitude)
- Fortitude patch history (ASE): 172.3 gave a +10% global insulation boost; 174.0 raised temperature-insulation effectiveness by 20%; 188.1 made Fortitude's insulating effect 1.5x; 242.6 made it slightly better against disease; 280.114 made the KO threshold scale with Fortitude and raised natural insulation from Fortitude by 8%. — [Fortitude](https://ark.wiki.gg/wiki/Fortitude)
- Heat sources give insulation for comparison: Torch +50 hypo / −25 hyper; Campfire and Standing Torch +100 / −50; Stone Fireplace +300 / −100; Industrial Forge +150 / −220. — [Environmental](https://ark.wiki.gg/wiki/Environmental)

**Crafting Skill**
- Crafting Skill sets crafting speed and the quality of items crafted from **blueprints**. Items crafted from engrams get no quality bonus. It also slows you down for a shorter time while crafting on the go. Since ASE 224.2 it boosts custom food recipe stats. — [Crafting Skill](https://ark.wiki.gg/wiki/Crafting_Skill)
- Each point gives +10% Crafting Skill, which raises the maximum random "Crafted Skill Bonus" by 0.5%. Formula: **Max Crafted Skill Bonus = (Crafting Skill %) / 20**. Each craft rolls a random bonus between 0 and that maximum, and the minimum never rises. — [Crafting Skill](https://ark.wiki.gg/wiki/Crafting_Skill)
- The bonus applies only to the blueprint's above-base portion. Example: a 150% damage blueprint with a 10% crafted bonus gives 100% + 50% × 1.10 = 155%. Armor and durability work the same way. — [Crafting Skill](https://ark.wiki.gg/wiki/Crafting_Skill)
- Caps: 204 points in Crafting Skill gives a 107% max bonus; 219 points (after Aquatica raised the max level to 220) gives 114.5%. — [Crafting Skill](https://ark.wiki.gg/wiki/Crafting_Skill)
- The speed bonus applies only to crafting in your personal inventory. Station-crafted items such as Narcotic and Simple Rifle Ammo get no speed boost, but blueprint quality still applies. Focal Chili boosts crafting speed and recipe quality but not the blueprint bonus. — [Crafting Skill](https://ark.wiki.gg/wiki/Crafting_Skill)
- ASE 259.0 introduced Crafting Skill, replacing "Crafting Speed". Server scaling uses `CraftingSkillBonusMultiplier` (default 1.0; added 259.32; ASE and ASA). — [Crafting Skill](https://ark.wiki.gg/wiki/Crafting_Skill); [Server configuration](https://ark.wiki.gg/wiki/Server_configuration)
- The 259.0 patch-note wording conflicts between wiki pages. The Crafting Skill page says the bonus is "33% for 100 points" — [Crafting Skill](https://ark.wiki.gg/wiki/Crafting_Skill). The Crafting page says "up to a 64% multiplier on bonus stats for 100 points" — [Crafting](https://ark.wiki.gg/wiki/Crafting). The Crafting page also says a later patch "clamped crafting skill for servers using player level modifiers". — [Crafting](https://ark.wiki.gg/wiki/Crafting)

**Respec**
- Mindwipe Tonic resets all stat points and engram points to level 1 without removing XP, so you can re-level at once. It can be used once every 24 hours; `bAllowUnlimitedRespecs` (default False) removes the cooldown. — [Mindwipe Tonic](https://ark.wiki.gg/wiki/Mindwipe_Tonic); [Server configuration](https://ark.wiki.gg/wiki/Server_configuration)
- ASE 213.0: current character stats no longer reset after Fast Travel. — [Attributes](https://ark.wiki.gg/wiki/Attributes)

### Inferences
- Example builds at level 105 (104 points), computed from the per-point values above:
  - All 104 points in Weight: 1,140 carry capacity.
  - All 104 points in Health: 1,140 HP.
  - All 104 points in Melee: 620%.
  - All 104 points in Oxygen: 2,180 O2, about 12 minutes underwater.
  - All 104 points in Fortitude: 208 Fortitude, about 468 insulation, KO at 154 torpor.
  - All 104 points in Crafting Skill: 1,140%, max blueprint bonus 57%.
- Design pattern: "pool" stats add a flat amount (+10, or +20 for Oxygen), while "efficiency" stats add a percentage (+5%, +1.5%, +10%). Oxygen gets double the flat gain because it drains about 3 per second, much faster than other pools.
- Crafting Skill uses a "random roll from 0 to max" design. Investing raises the ceiling but not the floor, so crafting outcomes stay varied even at high skill.

### Gaps
- No source gave the exact base walk-speed value outside the wiki's Human infobox (492.8), so I could not cross-check it.
- I found no source stating ASA's per-point values for Oxygen, Food, Water or Crafting Skill. GameRant confirms ASA Health +10, Stamina +10, Weight +10, Melee +5% and Fortitude +2 (see section 7).
- How much faster a higher Crafting Skill makes crafting (the exact time formula) is not stated on the wiki.

---

## 2. Food and water drain, what speeds it, and what happens at 0 Food / Water / Oxygen / Stamina

### Takeaway
Food and Water drain passively. The wiki gives no exact per-second rate for survivors. Drain speeds up when you use or regenerate stamina, regenerate health, sprint, are Cold (Food) or Hot (Water), or are Injured or "constipated". At 0 Food or Water you lose about 1 HP per 5 seconds and torpor builds. At 0 Oxygen HP drains rapidly. At 0 Stamina you become Exhausted: no sprinting or jumping, slower movement, and attacks raise torpor.

### Cited Findings
- **Food drain modifiers:** stamina use, health regeneration, being Cold or Injured and Hypothermia increase Food drain; more thermal insulation reduces it. — [Food](https://ark.wiki.gg/wiki/Food); [Status effects](https://ark.wiki.gg/wiki/Status_effects)
- Status text: Cold means "Food decreases faster as the ambient temperature gets lower"; Hypothermia means "Food decreases much faster…" and you also slowly lose Health while freezing. — [Status effects](https://ark.wiki.gg/wiki/Status_effects)
- **Water drain modifiers:** stamina use, being Hot or sprinting, Stimberries (−10 water each) and Auric Mushroom increase Water drain. Hot means "Water decreases faster as the ambient temperature gets higher"; Hyperthermia means "Water decreases much faster". — [Water](https://ark.wiki.gg/wiki/Water); [Status effects](https://ark.wiki.gg/wiki/Status_effects); [Stimberry](https://ark.wiki.gg/wiki/Stimberry)
- Cold snaps and heatwaves shift map temperature by 16–28 °C (30–50 °F). Health damage starts at roughly 50 °C in heat and at sub-freezing temperatures in cold. Rain lowers temperature by 3–5 °C. — [Environmental](https://ark.wiki.gg/wiki/Environmental)
- **Reducers:** crouching or prone while regenerating stamina "greatly" reduces Food and Water use. Being Knocked Out also slows Food and Water drain. Rain instantly fills Water and stops it from dropping. Calien Soup and Cactus Broth sharply cut water drain. — [Food](https://ark.wiki.gg/wiki/Food); [Status effects](https://ark.wiki.gg/wiki/Status_effects); [Water](https://ark.wiki.gg/wiki/Water)
- **Hidden "constipation":** when the Food icon turns grey the survivor needs to poop. Until they do, hunger rises faster and every drain factor is amplified; if ignored, the character eventually poops automatically. The wiki says poor management can empty the whole Food bar during one stamina-bar regeneration. Tames do not have this mechanic. — [Food](https://ark.wiki.gg/wiki/Food)
- **Eating is regen-over-time:** food is not added instantly (Rare Mushroom is the exception). Eating gives a hunger regeneration effect, and anything above max Food is wasted. Raw Meat gives +10 Food and −5 HP; Spoiled Meat gives +3.5 Food and −12 HP. Most berries give +0.2 water. — [Food](https://ark.wiki.gg/wiki/Food); [Water](https://ark.wiki.gg/wiki/Water)
- **Patch history (ASE):** 171.3 cut food consumption by 33%; 172.3 cut base Food and base Water consumption by 25% each. — [Food](https://ark.wiki.gg/wiki/Food); [Water](https://ark.wiki.gg/wiki/Water)
- **At 0 Food (Starving):** health drops by about 1 HP per 5 s and Torpidity rises over time and faster. — [Status effects](https://ark.wiki.gg/wiki/Status_effects)
- **At 0 Water (Dehydration):** stamina doesn't regenerate, health drops by about 1 HP per 5 s, and Torpidity rises. — [Status effects](https://ark.wiki.gg/wiki/Status_effects)
- **At 0 Oxygen (Suffocating):** "Health decreases rapidly over time". — [Status effects](https://ark.wiki.gg/wiki/Status_effects); [Oxygen](https://ark.wiki.gg/wiki/Oxygen)
- **At 0 Stamina (Exhausted):** you can't jump or run and you move slower. Attacking while Exhausted raises Torpidity and can knock you, or your ridden dino, unconscious. Running out of stamina while swimming slows you to a crawl, which can drown you. — [Status effects](https://ark.wiki.gg/wiki/Status_effects); [Stamina](https://ark.wiki.gg/wiki/Stamina); [Melee Damage](https://ark.wiki.gg/wiki/Melee_Damage)
- Server tuning: `PlayerCharacterFoodDrainMultiplier`, `PlayerCharacterWaterDrainMultiplier` and `PlayerCharacterStaminaDrainMultiplier` all default to 1.0. They were added in 179.0 and exist in ASE and ASA; higher values mean faster drain. — [Server configuration](https://ark.wiki.gg/wiki/Server_configuration)

### Inferences
- ARK links its survival meters together. Stamina use costs Water, stamina regeneration and healing cost Food, temperature picks which meter drains faster (cold drains Food, heat drains Water), and empty meters turn into HP loss and torpor. A simplified copy of this web could tie sprinting to thirst and healing to hunger.
- At 100 HP, about 1 HP per 5 s gives a fresh survivor roughly 500 s (about 8 minutes) of starvation or dehydration before death. Hitting the 30 HP Injured threshold takes about 350 s. Regeneration, damage and the extra torpor are ignored here, and having both meters empty would probably drain HP faster.

### Gaps
- **No reliable per-second base Food or Water drain rate for survivors was found.** The wiki doesn't state it. One Steam forum anecdote under modified settings is not usable. The rate would have to come from the dev kit or in-game testing.
- The exact multipliers for sprinting, Cold or Hot, and constipation are not documented.
- The Suffocation HP rate (per second) is not given numerically.

---

## 3. Encumbrance, movement speed, and whether movement speed can be leveled (ASE vs ASA)

### Takeaway
Weight slowdown starts at about 50% of capacity. "Encumbered" (no sprinting or jumping, much slower) starts at about 85%. At 100% you cannot move, and hard inventory capacity is 2x the Weight stat. On ASE official, players can level Movement Speed (+1.5% per point). In ASA, Movement Speed leveling is removed on official servers and is off by default (`bAllowSpeedLeveling=False`); it can be enabled elsewhere.

### Cited Findings
- At about 85% of total weight you become Encumbered: much slower movement and no jumping. At 100% or more you cannot move at all until you drop items. Very full inventories can also refuse further items. — [Weight](https://ark.wiki.gg/wiki/Weight)
- "Weight based speed reduction starts from 50% weight. Encumbered is just a threshold that prevents running and jumping." — [Weight](https://ark.wiki.gg/wiki/Weight)
- The Encumbered status text says: "Can't run and can't jump… appears when you are carrying at least 85% of your weight stat. Move speed begins to drop slightly before this status appears (e.g. at 75% weight, your speed is reduced to ~75%)." — [Status effects](https://ark.wiki.gg/wiki/Status_effects)
- Absolute cap history (ASE): patch 181.0 stopped players carrying more than 20% over max weight because it was exploited while standing on dinos; 181.1 raised the absolute player max inventory weight to 2x the Max Weight stat. — [Weight](https://ark.wiki.gg/wiki/Weight)
- Mounts: your carried weight is added to your mount's load. Example: 150 carried weight on a raptor with 180 capacity leaves the raptor encumbered. The character's body itself weighs nothing. A shoulder Monkey adds 50% of its inventory weight to you (207.0). — [Weight](https://ark.wiki.gg/wiki/Weight)
- Crafting also slows you: the "Crafting/Repairing" status means you can't jump or run and you move slower. — [Status effects](https://ark.wiki.gg/wiki/Status_effects)
- **ASE:** Movement Speed is levelable for players at +1.5% per point (it was 2% before patch 259). — [Movement Speed](https://ark.wiki.gg/wiki/Movement_Speed)
- **ASA:** "The Movement Speed Status has been removed from official servers, but may be enabled elsewhere." Because of this, creatures no longer gain speed levels, wild or tamed. — [ARK: Survival Ascended](https://ark.wiki.gg/wiki/ARK:_Survival_Ascended)
- **ASA setting:** `bAllowSpeedLeveling` defaults to False, exists only in ASA, and controls speed leveling for players and non-flyer creatures. `bAllowFlyerSpeedLeveling` (default False) only works in ASA if `bAllowSpeedLeveling` is also True. — [Server configuration](https://ark.wiki.gg/wiki/Server_configuration)
- GameRant (Nov 20, 2023) also reports that movement speed was removed as an improvable stat for players and dinos in ASA. — [GameRant](https://gamerant.com/ark-survival-ascended-best-pvp-stats/)

### Inferences
- The slowdown is graded rather than a single cliff: speed falls from 50% load, sprinting and jumping stop at 85%, and you are frozen at 100%. The Status-effect example (~75% speed at 75% load) suggests speed roughly tracks the remaining capacity above 50% load, but no formula is documented. This three-step model is simple to copy.
- Taking player speed leveling out in ASA turned Stamina and Weight into the main mobility investments.

### Gaps
- No exact formula for speed versus weight percentage was found, and the Encumbered speed multiplier is not given.
- The ASA official-server value of the Weight thresholds (50/85/100%) is not separately confirmed; the wiki pages are ASE-centric.

---

## 4. Torpor (Torpidity) for players: knockout threshold, gain and decay

### Takeaway
Players have a 200-point torpor pool but are knocked out at 50 torpor, plus 1 per Fortitude point (since ASE 280.114). They wake when torpor decays to 0. Decay pauses while any torpor-adding effect is active. Torpor comes from narcotics, blunt and tranq weapons, creature attacks, starvation or dehydration, being Injured, and attacking with 0 stamina.

### Cited Findings
- A Human falls unconscious at 50 Torpidity and wakes when Torpidity reaches 0. While unconscious, others can move you, force-feed you narcotics, loot your inventory or kill you. — [Torpidity](https://ark.wiki.gg/wiki/Torpidity)
- The player's base torpidity pool is 200.0, but "you still become unconscious at 50 regardless of total amount". — [Server configuration](https://ark.wiki.gg/wiki/Server_configuration)
- Each Fortitude point raises the KO threshold by 1 (0 points = 50, 1 point = 51). — [Fortitude](https://ark.wiki.gg/wiki/Fortitude); [Torpidity](https://ark.wiki.gg/wiki/Torpidity)
- Conflict: an ASA Steam thread surfaced by search reportedly says "30 fortitude → KO at 80 torpor", which implies +1 per Fortitude *value* rather than per point. This is unverified and contradicts the wiki's per-point wording. — [Steam ASA discussion](https://steamcommunity.com/app/2399830/discussions/0/3975051362885274748) vs [Fortitude](https://ark.wiki.gg/wiki/Fortitude)
- **Consumable torpor:**
  - Narcoberry: 7.5 torpor over 3 s (+4 Food).
  - Narcotic: 40 torpor over 8 s (+8 Health).
  - Bio Toxin: 80 over 16 s.
  - Ascerbic Mushroom: 25 over 2 s.
  - Stimberry: −10 torpor.
  — [Torpidity](https://ark.wiki.gg/wiki/Torpidity); [Narcotic](https://ark.wiki.gg/wiki/Narcotic); [Narcoberry](https://ark.wiki.gg/wiki/Narcoberry); [Stimberry](https://ark.wiki.gg/wiki/Stimberry)
- **Weapon torpor, as a multiple of health damage dealt:**
  - Fists 1.75x; Pick 0.5x; Wooden Club 3.75x; Slingshot stone 1.35x; Boomerang 2.35x.
  - Tranq Arrow 2x instantly plus 2.5x over 5 s.
  - Tranq Dart 6x plus 2.5x over 5 s.
  - Shocking Tranq Dart 12x plus 5x over 5 s.
  - Tranq Spear Bolt 4x plus 4.5x over 5 s.
  - Electric Prod: a flat 500, scaled by weapon quality (a 500% prod deals 2,500).
  — [Torpidity](https://ark.wiki.gg/wiki/Torpidity)
- Torpor also rises slowly when starving or dehydrated, with each melee attack at 0 stamina, and faster while Injured. — [Torpidity](https://ark.wiki.gg/wiki/Torpidity); [Status effects](https://ark.wiki.gg/wiki/Status_effects)
- **Decay:** every character has a natural Torpidity Decay Rate. Decay is paused while any torpor-increasing effect is active. Narcotic and dart durations stack: two narcotics give 16 s of gain rather than faster gain. If a stat hits its max, effects on that stat end. Knocked Out status text: "Torpidity decreases rapidly". — [Torpidity](https://ark.wiki.gg/wiki/Torpidity); [Status effects](https://ark.wiki.gg/wiki/Status_effects)
- **Mitigation:** since ASE 269.2, Chitin, Metal, Riot and TEK armor reduce incoming torpor, and a value was added to reduce indirect torpor (gas grenades, tranqs). Torpor scales with damage dealt, so armor reduces torpor from attacks. A Gas Mask blocks the Narcotic trap and Poison Grenade. Unconscious players are immune to fall damage. — [Torpidity](https://ark.wiki.gg/wiki/Torpidity)
- Naming: the stat was called "Torpor" before ASE v275.0. — [Torpidity](https://ark.wiki.gg/wiki/Torpidity)

### Inferences
- The design gives players a tiny 50-point KO buffer against a large tame-style 200-point pool. Because waking requires decaying all the way to 0, a knocked-out player stays down for a long time, which serves PvP and capture gameplay. Fortitude only slowly widens the buffer (+1 per point).

### Gaps
- **No numeric player torpor decay rate (per second) or typical KO duration was found.**
- Exactly how much Fortitude reduces incoming torpor (percentage per point) is not documented.

---

## 5. Health regeneration

### Takeaway
Survivors regenerate HP naturally and slowly (under 0.5 HP per second per the wiki), and regenerating costs Food. Below 30 HP you are Injured and can't regain stamina. Consumables give much faster healing over time. Regeneration rate is scaled server-side by `PlayerCharacterHealthRecoveryMultiplier` (1.0).

### Cited Findings
- "You naturally regain health slowly (less than 0.5 per second)". Consumable regen buffs are "significantly faster". — [Status effects](https://ark.wiki.gg/wiki/Status_effects)
- Regaining Health drains Food. — [Food](https://ark.wiki.gg/wiki/Food)
- Going prone while healing greatly reduces Food and Water use, and doing so while idle can stop you starving or dehydrating while AFK. — [Food](https://ark.wiki.gg/wiki/Food)
- **Healing items:**
  - Medical Brew: 40 HP over 5 s.
  - Blood Pack: 15 HP over 2 s.
  - Cooked Meat: 8 HP.
  - Narcotic: +8 HP, but adds 40 torpor.
  - Enduro Stew: 1.2 HP per second for 900 s; it doesn't stack.
  — [Health](https://ark.wiki.gg/wiki/Health); [Narcotic](https://ark.wiki.gg/wiki/Narcotic); [Enduro Stew](https://ark.wiki.gg/wiki/Enduro_Stew)
- Narcotics are used deliberately for a short health-regen boost, at the risk of being knocked out; higher Fortitude lets a player take more before KO. — [Narcotic](https://ark.wiki.gg/wiki/Narcotic)
- Injured (below 30 HP): no stamina recovery, no sprinting or jumping, slower movement, faster torpor gain. — [Status effects](https://ark.wiki.gg/wiki/Status_effects)
- For comparison, dinos spend 0.25 Food per HP regenerated (raised from 0.1 in ASE 261.0). This is the only per-HP food-cost figure on the wiki and it is creature-specific. — [Food](https://ark.wiki.gg/wiki/Food)
- `PlayerCharacterHealthRecoveryMultiplier` defaults to 1.0 (ASE and ASA, added 179.0). — [Server configuration](https://ark.wiki.gg/wiki/Server_configuration)
- ARK: Ultimate Mobile Edition lets you sleep through the night in a Bed. The wiki does not say beds heal. — [ARK: Ultimate Mobile Edition](https://ark.wiki.gg/wiki/ARK:_Ultimate_Mobile_Edition)

### Inferences
- At under 0.5 HP per second, going from 30 to 100 HP takes at least about 2.5 minutes, during which Food drains faster. That makes food a healing resource and makes consumables valuable.

### Gaps
- I found no exact base player regen rate, whether regen depends on Food or Water being above some threshold, or whether regen stops while Starving or Dehydrated.
- I found no source saying beds or resting speed up health regen in ASE or ASA.
- The player's food cost per HP regenerated is undocumented (only the dino figure is known).

---

## 6. Server multiplier settings and official defaults

### Takeaway
On official 1x servers, every `PerLevelStatsMultiplier_Player[i]` is 1.0, which gives the per-point values in section 1. Survival-drain and health-recovery multipliers are also 1.0. Movement-speed leveling is off by default in ASA. `PlayerBaseStatMultipliers` (ASE) can rescale starting values.

### Cited Findings
- Syntax: `PerLevelStatsMultiplier_Player[<index>]=<multiplier>` (Game.ini; added 202.0; ASE and ASA). Default 1.0. Setting 0 falls back to 1.0, so use 0.01 to nearly disable a stat. Example: `PerLevelStatsMultiplier_Player[7]=2.0` doubles the Weight gained per level. — [Server configuration](https://ark.wiki.gg/wiki/Server_configuration)
- **Stat indices:** 0 Health, 1 Stamina, 2 Torpidity, 3 Oxygen, 4 Food, 5 Water, 6 Temperature (unused), 7 Weight, 8 MeleeDamageMultiplier, 9 SpeedMultiplier, 10 TemperatureFortitude, 11 CraftingSpeedMultiplier (Crafting Skill). — [Server configuration](https://ark.wiki.gg/wiki/Server_configuration)
- **`PlayerBaseStatMultipliers[<index>]`** (ASE since 254.6; ASA support marked "Unknown") multiplies starting stats:
  - Health, Stamina, Oxygen, Food, Water and Weight start at 100.
  - Torpidity starts at 200.
  - Melee, Speed and Crafting start at 100%, and Fortitude at 0. For these four, "Base cannot be increased".
  — [Server configuration](https://ark.wiki.gg/wiki/Server_configuration)
- **Other player settings, all default 1.0 and present in ASE and ASA unless noted:**
  - `PlayerCharacterFoodDrainMultiplier`, `PlayerCharacterWaterDrainMultiplier`, `PlayerCharacterStaminaDrainMultiplier` (higher means faster drain).
  - `PlayerCharacterHealthRecoveryMultiplier` (higher means faster healing).
  - `PlayerDamageMultiplier`.
  - `PlayerResistanceMultiplier` (higher means *more* damage taken; 0.5 halves damage, 2.0 doubles it).
  - `OxygenSwimSpeedStatMultiplier`.
  - `CraftingSkillBonusMultiplier`.
  - `CraftXPMultiplier`.
  - `PlayerHarvestingDamageMultiplier` (ASE; ASA unknown).
  — [Server configuration](https://ark.wiki.gg/wiki/Server_configuration)
- **Toggles:** `bAllowSpeedLeveling` (ASA only, default False), `bAllowFlyerSpeedLeveling` (default False), `bAllowUnlimitedRespecs` (default False; lifts the Mindwipe 24 h cooldown). — [Server configuration](https://ark.wiki.gg/wiki/Server_configuration)
- For contrast, tamed-creature per-level defaults are not 1.0: Health 0.2 and Melee 0.17 per tamed point. Wild creatures use 1.0. — [Server configuration](https://ark.wiki.gg/wiki/Server_configuration)
- Level-cap settings `OverrideMaxExperiencePointsPlayer` and `LevelExperienceRampOverrides` exist for custom XP curves. — [Server configuration](https://ark.wiki.gg/wiki/Server_configuration)

### Inferences
- ARK's tuning setup is a per-stat array of multipliers on a fixed base gain. That makes it cheap for hosts to create "boosted" modes. An original game could expose the same kind of array for difficulty presets.

### Gaps
- I did not verify the multiplier values used on specific official server types (e.g., Small Tribes, Arkpocalypse, ASA "official" rulesets); the wiki only lists engine defaults.

---

## 7. Differences between ASE, ASA and ARK Mobile / Ultimate Mobile Edition

### Takeaway
The core per-point values (Health, Stamina and Weight +10, Melee +5%, Fortitude +2) are the same in ASE and ASA. The main ASA change is that player (and creature) Movement Speed leveling is off on official servers. Max levels differ: ASA 245 (as of Aug 28, 2026), ASE 220 (Steam) or 205, Ultimate Mobile Edition 195, legacy Mobile 100. Ultimate Mobile Edition is an ASE port. I found no evidence that either mobile version changed per-point stat values.

### Cited Findings
- **ASA per-point values reported by GameRant (Nov 20, 2023):** Health +10, Stamina +10, Weight +10, Melee +5%, Fortitude +2. GameRant also says Movement Speed was removed as an improvable stat. — [GameRant](https://gamerant.com/ark-survival-ascended-best-pvp-stats/)
- ASA: Movement Speed removed from official servers. Mutations now have their own counter, separate from base stat points (this affects creatures). — [ARK: Survival Ascended](https://ark.wiki.gg/wiki/ARK:_Survival_Ascended)
- **ASA max player level: 245 as of Aug 28, 2026.**
  - 104 normal level-ups bring you to level 105.
  - +15 each for defeating these bosses on Alpha: Overseer, Manticore, Rockwell, King Titan, Lost King, Corrupted Master Controller, and both Krakens (Astraeos).
  - +5 each for the Bob's Tall Tales notes on Scorched Earth, Aberration and Extinction, plus +5 for the Tides of Fortune notes.
  - +10 for all Island and Scorched Earth explorer notes.
  - +5 for a level-6 Chibi pet.
  — [Leveling](https://ark.wiki.gg/wiki/Leveling)
- **ASE max player level: 220** (205 on the "preaquatica" branch).
  - 104 normal level-ups bring you to level 105.
  - +15 each for defeating these bosses on Alpha: Overseer, Manticore, Rockwell, Corrupted Master Controller, Rockwell Prime.
  - +10 for explorer notes, +10 for Fjordur runes, +5 for a Chibi pet.
  - +15 for the Alpha Pygocentrus (Steam only).
  — [Leveling](https://ark.wiki.gg/wiki/Leveling)
- **ARK: Ultimate Mobile Edition** (released Dec 18, 2024; ported by Grove Street Games) is a mobile version of ASE. It includes all canonical ASE maps plus Ragnarok. **Max level 195**: the same boss ladder as ASE without Fjordur runes or Pygocentrus. One exclusive feature is sleeping through the night in a Bed. — [ARK: Ultimate Mobile Edition](https://ark.wiki.gg/wiki/ARK:_Ultimate_Mobile_Edition); [Leveling](https://ark.wiki.gg/wiki/Leveling)
- **Legacy ARK: Survival Evolved Mobile** (2018): max level 100 with no boss requirements (99 level-ups). Taming rate is fixed at 1.75. The tame limit is 40 in singleplayer, or 12 per tribe member up to 120 online (60 with the paid Primal Pass). The Primal Pass also gives a permanent 2x XP buff. Custom Consumables are unsupported, so the Crafting Skill bonus to recipes doesn't apply. Only The Island map is available. Official server support ended Jan 22, 2023. — [ARK: Survival Evolved Mobile](https://ark.wiki.gg/wiki/ARK:_Survival_Evolved_Mobile)
- Crafting Skill caps cited for ASE: 107% max bonus at 204 points; 114.5% at 219 points after the level cap became 220. — [Crafting Skill](https://ark.wiki.gg/wiki/Crafting_Skill)

### Inferences
- ASA's higher level cap (245) means more stat points (up to 244) than ASE (219). Applying the ASE Crafting Skill formula would give about 127% max blueprint bonus at 244 points ((100 + 2,440) / 20). That is an extrapolation and was not verified for ASA.
- For a mobile design, legacy ARK Mobile's choices are instructive: a low level cap (100), fixed boosted taming (1.75x) and a paid 2x XP pass all shorten the grind for phone sessions.

### Gaps
- **I found no source listing per-point stat values for legacy ARK Mobile or Ultimate Mobile Edition.** They are presumably the same as ASE (UME is an ASE port), but this is unconfirmed.
- I found no ASA-specific patch note changing survivor Fortitude, Oxygen, Weight or Crafting Skill per point. A search lead (DinoIndex, "Base Weight 100 → 150 in v87.11") appears to concern a creature, not the survivor, and comes from an unreliable aggregator, so I excluded it.
- I did not check whether ASA official hides the Movement Speed stat entirely or shows it unlevelable.
