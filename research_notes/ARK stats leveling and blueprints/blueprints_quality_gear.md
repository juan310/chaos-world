# ARK Item Quality, Blueprints, Loot Sources, Durability, Armor and Saddles (ASE / ASA / Mobile)

Scope note: these numbers come mostly from ark.wiki.gg, which documents ARK: Survival Evolved (ASE). Unless a value is labelled ASA or Mobile, treat it as ASE. ASA (ARK: Survival Ascended) is a remaster that keeps the same item-quality system. I found no source saying the core quality maths changed in ASA. Where ASA or Mobile differences were found, they are labelled. Several wiki pages were too long to read in full (300k+ characters), so some tables are only partly covered. Those cases are flagged under Gaps.

## 1. Item quality tiers, colours, multipliers and how quality is computed

### Takeaway
ARK has six quality tiers: Primitive, Ramshackle, Apprentice, Journeyman, Mastercraft and Ascendant. The tier is not stored directly. It is a label applied when an item's internal "Item Rating" (IR) crosses a threshold: 1, 1.25, 2.5, 4.5, 7 or 10. Each stat (armor, damage, durability, insulation) is rolled separately from a random quality value. On official servers the result is capped by "ItemStatClamps". Higher tiers also cost more to craft: from 1.33x (Ramshackle) up to 3.5x (Ascendant) of the base resources.

### Cited Findings
- **Tier table (ASE wiki).** Tier: Random Multiplier Threshold / Crafting XP / Repairing XP / Crafting Resource Multiplier.
  - Primitive: 1 / 1 / 1 / 1
  - Ramshackle: 1.25 / 2 / 2 / 1.33
  - Apprentice: 2.5 / 3 / 3 / 1.67
  - Journeyman: 4.5 / 4 / 4 / 2
  - Mastercraft: 7 / 5 / 5 / 2.5
  - Ascendant: 10 / 6 / 6 / 3.5
  - Sources: [Item Quality](https://ark.wiki.gg/wiki/Item_Quality); [Blueprint](https://ark.wiki.gg/wiki/Blueprint)
- The Item Rating (IR) is compared against the "Random Multiplier Threshold" to decide the tier label. — [Item Quality](https://ark.wiki.gg/wiki/Item_Quality)
- **Quality-generation formulas (verbatim from the wiki):**
  - Randomized Quality RQ is generated "between 0 and AQ*RO". AQ is the source's Arbitrary Quality and RO is the Randomizer Range Override.
  - Per-stat quality = (RQ^2/(AQ*RO))*RV, where RV is the Rating Value Modifier.
  - The per-stat qualities are averaged to give the Item Rating (IR).
  - Item crafting cost = BC + (BC*IR*RS*CM*0.3), where BC is Base Cost, RS is Resource Requirement Rating Scale and CM is the Crafting Resources Requirements Multiplier.
  - Stat value = IV + IV*MS*DM + IV*MS*RM*RQ, where IV is Initial Value Constant, MS is State Modifier Scale, DM is Default Modified Value and RM is Randomizer Range Multiplier.
  - Source: [Item Quality](https://ark.wiki.gg/wiki/Item_Quality)
- **Stats affected by quality:** Melee Damage, Durability, Armor, and Hypothermic/Hyperthermic Insulation. — [Blueprint](https://ark.wiki.gg/wiki/Blueprint)
- **Official-server stat formulas (ItemStatClamp applied to base value):**
  - Armor = Base Armor + ItemStatClamp × 0.0002 × Base Armor
  - Damage = Base Damage % + ItemStatClamp × 0.0001 × Base Damage %
  - Durability = Base Durability + ItemStatClamp × 0.00025 × Base Durability
  - The official clamp for armor and damage is 19800.
  - Durability uses an effective clamp of 65535, which cannot be changed via INI. Results round down. As a shortcut, max durability ≈ base × 17.38375.
  - Source: [Blueprint](https://ark.wiki.gg/wiki/Blueprint)
- **Worked examples (official clamp):**
  - Flak Armor, base 100, clamp 19800: 496.0 Armor.
  - Sword, base 100%, clamp 19800: 298.0% damage.
  - Sword, base durability 70, clamp 65535: 1216 durability.
  - Source: [Blueprint](https://ark.wiki.gg/wiki/Blueprint)
- **Caps do not apply to everything.** Quality, thermals, durability and cost are unaffected by the caps. Loot rolls use uncapped values, so lower-tier items can still hit the stat caps. — [Blueprint](https://ark.wiki.gg/wiki/Blueprint)
- **Absolute maximums (beyond the official clamp):**
  - Weapons: up to 755.3% damage. Tek weapons: 296.6%.
  - Armor per piece: Flak ≈1410, Riot ≈1623, Tek ≈1949.
  - Sources: [Blueprint](https://ark.wiki.gg/wiki/Blueprint); [Item Quality](https://ark.wiki.gg/wiki/Item_Quality)
- **Tek gear quality:** Since Extinction, all Tek-tier equipment has quality. Tek Armor parts have no quality prefix but have higher durability than the Tekgram versions. — [Item Quality](https://ark.wiki.gg/wiki/Item_Quality)
- **Cap history (ASE):**
  - Patch 255.0 first added upper caps on Damage and Armor. Examples: Cloth/Hide/Ghillie/Fur 160 Armor, Chitin 200, Riot 460, saddles 100, weapons 250%. It also removed Rocket Launcher qualities.
  - Patch 255.2 raised the caps by 17.5%. This was not applied retroactively.
  - Source: [Blueprint](https://ark.wiki.gg/wiki/Blueprint)

### Inferences
- **The 4.96 / 2.98 / 17.38 factors explain the cap numbers.** With clamp 19800, armor = base × (1 + 19800 × 0.0002) = base × 4.96, and damage = 100% × (1 + 1.98) = 298%. The "absolute max" figures equal the 16-bit engine maximum of 65535 put through the same formulas:
  - Flak: 100 × (1 + 65535 × 0.0002) ≈ 1410.7
  - Weapon: 100 + 65535 × 0.01 ≈ 755.35%
  - So official servers clamp stats to about 30% (19800/65535) of the engine's maximum roll.
- **Tier is a label on a continuous roll.** The tier label sits on top of a continuous random roll, so two items of the same tier can differ a lot. A high Mastercraft can beat a low Ascendant (also reported by players, see section 4). For a game design, this supports "tier colour as a band, exact stat as a number".
- **Cost scales with IR, not just tier.** Because cost = BC + BC×IR×…×0.3, cost rises continuously with IR. The 1.33/1.67/2/2.5/3.5 multipliers are approximate typical values at each tier threshold.

### Gaps
- **Tier display colours were not on the fetched wiki pages.** The in-game name colours (commonly recalled as Primitive = white/grey, Ramshackle = green, Apprentice = blue, Journeyman = purple, Mastercraft = yellow/gold, Ascendant = cyan/teal) are from memory, not verified. A Steam community post maps the *drop* colours to tiers as white→primitive … yellow→mastercraft and red→ascendant ([Steam discussion](https://steamcommunity.com/app/346110/discussions/0/523890681416610061)). That mapping is about beacon colour, not the UI text colour.
- **No per-tier stat-percentage bands were found.** For example, no source gave "Journeyman armor = X–Y%". The wiki gives only thresholds and formulas.
- **No ASA- or Mobile-specific changes to the quality formula were found.**

## 2. Blueprints vs learned engrams

### Takeaway
A blueprint is a single inventory item that lets anyone craft one specific item. It needs no Engram Points or level. Most blueprints have unlimited uses. A "quality" blueprint locks in a pre-rolled stat set (for example 298% damage), and every item crafted from it copies those stats. In exchange, it costs proportionally more resources. Engram crafting always gives a Primitive item at base cost.

### Cited Findings
- **Blueprints vs engrams.** Blueprints work like Engrams in that they unlock crafting of an item. They cost no Engram Points to learn or use. — [Blueprint](https://ark.wiki.gg/wiki/Blueprint)
- **How to use one.** Gather the resources, then use the Blueprint from your inventory or at a workstation (Smithy, Fabricator, Tek Replicator). — [Blueprint](https://ark.wiki.gg/wiki/Blueprint)
- **Uses and limits:**
  - Most blueprints can be used an unlimited number of times, at any level.
  - Exceptions are limited to 3 uses: the Fishing Rod (since 245.95) and all Tek Blueprints.
  - The Item Quality page notes that some Tek Blueprints allow only 1 or 3 crafts.
  - Sources: [Blueprint](https://ark.wiki.gg/wiki/Blueprint); [Item Quality](https://ark.wiki.gg/wiki/Item_Quality)
- **Two blueprint types:**
  - **Structure Blueprints** have no quality and mirror a learnable Engram. They save Engram Points but cannot unlock later engrams; for example, a Wooden Cage still requires the Wooden Foundation engram. They come only from Supply Crates and Fishing.
  - **Quality Blueprints** cover Weapons, Tools, Armor, Shields and Saddles. They boost the crafted item's stats and crafting XP, but usually cost more materials.
  - Source: [Blueprint](https://ark.wiki.gg/wiki/Blueprint)
- **Where quality comes from.** Quality items come from beacons, loot crates and predator drops. Higher-quality *blueprints* come only from beacons and loot crates. — [Blueprint](https://ark.wiki.gg/wiki/Blueprint); [Item Quality](https://ark.wiki.gg/wiki/Item_Quality)
- **Resource cost multipliers by tier:** ×1 / 1.33 / 1.67 / 2 / 2.5 / 3.5. Crafting XP and repair XP scale ×1 to ×6. — [Blueprint](https://ark.wiki.gg/wiki/Blueprint)
- **Craftability problems with high-tier blueprints:**
  - High-quality Ascendant blueprints often cannot be crafted at a Smithy or Fabricator because those have too few inventory slots.
  - The Argentavis and Castoroides act as mobile smithies with 300 slots when saddled, but have weight limits. The Argentavis reduces the weight of Metal and Crystal; the Castoroides reduces the weight of Wood.
  - The Tek Replicator has 600 slots and no weight limit.
  - Mastercraft and Ascendant Platform Saddles are too heavy for a Smithy or Castoroides. They can be crafted on an Argentavis or in a Tek Replicator.
  - Sources: [Item Quality](https://ark.wiki.gg/wiki/Item_Quality); [Blueprint](https://ark.wiki.gg/wiki/Blueprint)
- **Other blueprint rules:**
  - Blueprints no longer stack (patch 184.0).
  - Blueprints can be stored on a Bookshelf.
  - Since patch 255.0, all Rocket Launcher blueprints are Primitive.
  - Sources: [Blueprint](https://ark.wiki.gg/wiki/Blueprint); [Item Quality](https://ark.wiki.gg/wiki/Item_Quality)

### Inferences
- **Core design loop.** Exploration and loot give a permanent, reusable "recipe with stats". That turns loot luck into a long-term production asset. The rising resource multiplier (up to 3.5×) and the slot and weight limits act as a soft gate on top-tier gear.
- **Two-axis rarity: item vs blueprint.** The item-vs-blueprint split (consumable high-quality item vs reusable recipe) is a useful second rarity axis. Some loot tables are marked "only as blueprint" (see section 4).

### Gaps
- No found source explains the exact resource-cost multiplier for one specific blueprint's IR (beyond the general formula).

## 3. How the survivor's Crafting Skill affects blueprint-crafted quality

### Takeaway
Crafting Skill only affects items crafted from blueprints, and only their *bonus* stats (the part above base). Each craft rolls a random bonus from 0 up to a maximum, and the maximum is (Crafting Skill %) / 20. Each level-up point adds +10% Crafting Skill, which adds +0.5% to the maximum bonus. Engram crafts get nothing.

### Cited Findings
- **Formula and roll:**
  - "(Crafting Skill) / 20 = Maximum Crafted Skill Bonus."
  - Each blueprint craft gets a random bonus between 0 and that maximum.
  - The minimum stays at 0, so a 0% result is possible even at maximum investment.
  - Source: [Crafting Skill](https://ark.wiki.gg/wiki/Crafting_Skill)
- **Bonus applies only to bonus stats, not base stats.** Example: a 150% damage blueprint with a 10% crafted bonus gives 155% damage. Armor and durability work the same way. — [Crafting Skill](https://ark.wiki.gg/wiki/Crafting_Skill)
- **Per-point gain and maximums:**
  - Each point adds 10% Crafting Skill, which "translates to an increase of 0.5% to the maximum possible random Crafted Skill Bonus".
  - At 204 points the maximum bonus is 107%. At 219 points (Aquatica max level 220) it is 114.5%.
  - Source: [Crafting Skill](https://ark.wiki.gg/wiki/Crafting_Skill)
- **Engram items get no bonus.** — [Crafting Skill](https://ark.wiki.gg/wiki/Crafting_Skill)
- **Labelling.** A blueprint-crafted item then shows the crafter's name, tribe name and the percent bonus received. — [Crafting Skill](https://ark.wiki.gg/wiki/Crafting_Skill)
- **Crafting speed:**
  - Crafting Skill also raises crafting speed, but only for items crafted in the personal inventory. It also reduces the movement slowdown while crafting on the go.
  - Focal Chili boosts crafting speed but not the blueprint quality bonus.
  - Source: [Crafting Skill](https://ark.wiki.gg/wiki/Crafting_Skill)
- **Creatures.** Gacha and Scout have a Crafting Skill stat. Gacha uses it to produce higher-quality loot in Gacha Crystals. — [Crafting Skill](https://ark.wiki.gg/wiki/Crafting_Skill)
- **Cap interaction.** For non-grindable blueprints, the official caps can be exceeded using a survivor with levelled Crafting Skill. — [Blueprint](https://ark.wiki.gg/wiki/Blueprint)
- **Conflicting claims on unofficial servers.** The Item Quality page says (marked "needs testing") that Crafting Skill reportedly does *not* craft past hard caps on unofficial servers and in single player. — [Item Quality](https://ark.wiki.gg/wiki/Item_Quality)
- **Historical values (ASE):**
  - Patch 259.0 replaced Crafting Speed with Crafting Skill, initially "increases crafted item quality by 33% for 100 points" ([Crafting Skill](https://ark.wiki.gg/wiki/Crafting_Skill)).
  - The console patch PS 510.0 described it as raising the bonus-stat multiplier on crafted blueprints by up to 64% at 100 points ([PS 510.0](https://ark.wiki.gg/wiki/PS_510.0)).
  - These older figures conflict with the current 0.5%/point rule, so the values appear to have been retuned over time.

### Inferences
- **The "/20" formula only works with a base of 100%.** The formula reproduces the wiki's maximums if Crafting Skill is read as a percentage with a 100% base: 100% + 204 × 10% = 2140%, and 2140 / 20 = 107%. Likewise 100% + 219 × 10% = 2290%, and 2290 / 20 = 114.5%. So an unlevelled survivor has a maximum bonus of 5%.
- **Worked example.** Take a 200% damage blueprint, whose bonus part is +100%. At maximum Crafting Skill (107%) it can roll anywhere from 200% to about 307% damage (200 + 100 × 1.07).

### Gaps
- **ASA.** No ASA patch note changing Crafting Skill was found ([search of ASA patch coverage](https://mp1st.com/title-updates-and-patches/ark-survival-ascended-new-update-1-078-004-fixes-gameplay-issues) returned nothing relevant). ASA is assumed to match ASE, but this is unconfirmed.
- **Mobile.** Crafting Skill behaviour on Mobile was not found.

## 4. Where blueprints and quality items come from (drops, crates, bosses, OSDs, fishing, dungeons)

### Takeaway
- **Surface beacons (supply drops).** Colour sets the level requirement (Island: White 3, Green 15, Blue 25, Purple 35, Yellow 45, Red 60) and which loot tables can roll. The crate's own quality multiplier is 100% for normal drops and 200–250% for "ring" (special) variants.
- **Cave crates.** They have fixed and much higher quality bands: Green 100–175%, Blue 175–250%, Yellow 250–325%, Red 325–400%.
- **Deep Sea crates.** They require level 80 and roll 325–430%, the best chance for Ascendant gear.
- **Orbital Supply Drops (Extinction).** They need no level and roll roughly 120–320%, gated by waves of corrupted creatures.

### Cited Findings
- **Beacon level requirements by map.** Colour: Island/Center/Ragnarok; Scorched Earth; Aberration.
  - White: 3; 3; 10 (crate only)
  - Green: 15; 15; 25 (crate only)
  - Blue: 25; 30; 35
  - Purple: 35; 45; 50
  - Yellow: 45; 55; 65
  - Red: 60; 70; 80
  - Players below the beacon's level cannot open it. On Aberration, surface beacons start at Blue and only cave crates have all colours. White beacons sparkle in all colours ("rainbow beacons").
  - Sources: [Supply Crate](https://ark.wiki.gg/wiki/Supply_Crate); [Beacons](https://ark.wiki.gg/wiki/Beacons)
- **Beacon quality multipliers and number of loot sets (Island-style).** Normal crate; ring variant.
  - White: quality 100–100%, exactly 1 tier set; White with Ring: 200–250%, exactly 2 sets.
  - Green: 100–100%, exactly 1 set; ring variant: 200–250%, 2 sets.
  - Blue (L25): 100–100%, 1–2 sets; Blue with Ring: 200–250%, exactly 2.
  - Purple (L35): 100–100%, 1–2 sets; Purple with Ring: 200–250%, exactly 2.
  - Yellow (L45): 100–100%, 1–2 sets; Yellow with Ring: 200–250%, exactly 2.
  - Red (L60): 100–100%, 1–3 sets. A crate with 200–250% quality and exactly 3 sets, including "Lvl 60 drops – always BP", appears to be Red with Ring (heading not visible in the fetched text).
  - Sources: [Supply Crate](https://ark.wiki.gg/wiki/Supply_Crate) (multiple sections, read in parts)
- **Entry-level quality flags.** Individual loot entries carry their own flags, for example "only as blueprint", "as item or as blueprint" and "with quality 125%". Red-tier entries include "Lvl 60 drops – always BP", "no quality" and "with quality 125%". — [Supply Crate](https://ark.wiki.gg/wiki/Supply_Crate); [Beacons](https://ark.wiki.gg/wiki/Beacons)
- **Shared quality within a drop.** All items in one beacon drop share the same Arbitrary Quality (AQ). The exception is "Double" drops, which look like normal drops:
  - For colours other than white, green or purple, a Double drop multiplies AQ by 2.
  - For white, green and purple, it gives more items instead.
  - Sources: [Supply Crate](https://ark.wiki.gg/wiki/Supply_Crate); [Beacons](https://ark.wiki.gg/wiki/Beacons)
- **Beacon colour signals quality.** The colour indicates "the potential quality of its contents". Higher-level beacons generally hold more valuable blueprints. — [Beacons](https://ark.wiki.gg/wiki/Beacons)
- **Cave loot crates (The Island):**
  - Green (L10): 100–175%
  - Blue (L25): 175–250%
  - Yellow (L40): 250–325%
  - Red (L55): 325–400%
  - Each crate contains exactly 2 tier sets, drawn from sets like T1/T2 Armor, Saddles, Weapons, plus "High Tier BPs", "BP Weapons", "BP Armor" and "Saddle BPs" (marked "only as blueprint", 1 item each).
  - The Snow Cave has Blue (L25) 175–250% and Yellow (L40) 250–325%; its Red (L55) value was not read.
  - Source: [Loot Crate](https://ark.wiki.gg/wiki/Loot_Crate) (read in parts)
- **Alpha creature loot:** "Quality ranging from 1 to 4" for Alpha Raptor, Alpha Carno, Alpha Rex and Alpha Mosasaur. — [Loot Crate](https://ark.wiki.gg/wiki/Loot_Crate)
- **Fishing:** quality range 100–100%. Example table: 70% chance of 10 Raw Fish Meat, 20% chance of 5 Raw Prime Fish Meat. Fishing is also a source of Structure Blueprints. — [Loot Crate](https://ark.wiki.gg/wiki/Loot_Crate); [Blueprint](https://ark.wiki.gg/wiki/Blueprint)
- **Deep Sea Loot Crates:**
  - Require level 80.
  - Quality 325–400% ("Level 80" table) or 330–430% ("Deep Sea High" table).
  - Exactly 2 tier sets with 1 item each, so 2 items per crate.
  - The pool of about 50 entries (item or blueprint) covers saddles (e.g. Giganotosaurus, Mosasaur, Quetz, Platform saddles), weapons (Compound Bow, Crossbow, Fabricated Sniper, Pump Shotgun, Sword, etc.), shields, Fur/Ghillie/Riot/SCUBA armor, Gas Mask and NV Goggles.
  - The wiki says they generally roll higher quality than other sources, with "a fair chance of Ascendant".
  - Spawn rules (Island): 2 crates at server start, 1 spawns every 25 minutes, at least 45 minutes before both respawn. Scorched Earth: 4 at a time. Ragnarok: 5–6.
  - Sources: [Deep Sea Loot Crate](https://ark.wiki.gg/wiki/Deep_Sea_Loot_Crate); [Supply Crate](https://ark.wiki.gg/wiki/Supply_Crate)
- **Conflicting claims on Deep Sea Loot Crates:**
  - Another wiki passage says they "often have ramshackle or higher quality items" and contain only one high-quality item ([Beacons](https://ark.wiki.gg/wiki/Beacons)), which conflicts with the 2-item table.
  - One Steam player said deep sea crates did not seem better than regular red crates (anecdotal; via [Talk/Steam results](https://steamcommunity.com/app/346110/discussions/0/1639789306572820387)).
- **Orbital Supply Drops (Extinction):**
  - No level requirement. You must defend the drop from Corrupted Creatures.
  - Difficulties: Easy/Blue (10,000 HP, 6 waves), Medium/Yellow (50,000 HP, 6 waves), Hard/Red (100,000 HP, 6 waves), Legendary/Purple (100,000 HP, 8 waves; keep fighting after wave 7 for more loot).
  - Each drop rolls one weighted "Items with Quality" entry plus 4–8 "Items with Quantity" entries.
  - Easy quality bands: Common 1–4 items at 160–300%, Uncommon 150–300%, Rare 1 item at 140–240%, Saddles 120–300%.
  - Medium quality bands: 140–320% to 160–320%.
  - Quantity loot includes Element Shards (1–5 on Easy, 20–50 on Medium), Element Dust 20–60, Cryopods and polymer.
  - The page has separate ASA sections that were not fully read.
  - Source: [Orbital Supply Drop](https://ark.wiki.gg/wiki/Orbital_Supply_Drop)
- **Other named sources:**
  - Blueprints come from Supply Crates, Loot Crates, Deep Sea crates, Mini-bosses and Orbital Supply Drops ([Blueprint](https://ark.wiki.gg/wiki/Blueprint)).
  - Space Loot Crates (Genesis 2) vary by the docked planet ([Supply Crate](https://ark.wiki.gg/wiki/Supply_Crate)).
  - Tek Armor requires Tekgrams from bosses ([Armor](https://ark.wiki.gg/wiki/Armor)).
- **Community practice (ASE, anecdotal):**
  - Players map drop colours to expected tiers: white→primitive, green→ramshackle, blue→apprentice, purple→journeyman, yellow→mastercraft, red→ascendant.
  - Adjacent tiers overlap in stats.
  - Ascendant crates show up in caves (e.g. Swamp Cave, Ice Cave) and deep sea crates.
  - Source: [Steam discussion](https://steamcommunity.com/app/346110/discussions/0/523890681416610061)
- **Community estimate of red-drop contents (GamePressure, ASE):** about 35% chance for an item from the red set, about 17% from blue, and about half of drops contain quality items or blueprints. Not verified for ASA. — [GamePressure Beacons guide](https://www.gamepressure.com/arksurvivalevolved/beacons-types/zf92a3)
- **ASA:** Guides say colours still indicate both the level needed and item quality ([Mein-MMO ASA loot drops](https://mein-mmo.de/en/ark-survival-ascended-loot-drops-all-about-colors-and-levels,1574353/)). ASA players have discussed a server supply-drop quality setting that changes contents ([Steam ASA discussion](https://steamcommunity.com/app/2399830/discussions/0/4134934526945005908)).
- **Mobile dungeons (ARK Mobile):**
  - Requires level 40. One free entry per day; extra entries cost Ancient Amber.
  - 30-minute timer, with +1 minute per chest and +5 minutes per cleared room.
  - Each dungeon has two Tek chests: one with featured loot and one with Tek Structures.
  - Higher-quality Tek Blueprints have a lower drop chance.
  - Featured loot examples: Ascendant Pump-Action Shotgun, Ascendant Crossbow, Journeyman Tek Chestpiece, Journeyman Megalodon Tek Saddle.
  - Loot reshuffles when a save is restored.
  - Blitz Week: 15-minute timer, same loot, with some higher-quality blueprints at a low rate.
  - Source: [Mobile:Dungeons](https://ark.wiki.gg/wiki/Mobile:Dungeons)

### Inferences
- **Final quality is roughly a product.** Final item quality appears to be (crate quality multiplier, e.g. 100%, 200–250%, 325–400%) × (entry quality, e.g. "with quality 125%") × (random roll per the section 1 formula). Surface beacons are mainly differentiated by *which* tables they can roll (higher-level gear, "always BP" sets). Caves and the deep sea instead apply much higher multipliers. So the best quality comes from dangerous cave or underwater crates, not from red beacons alone.
- **Design pattern.** Gate quality behind danger and location (cave depth, deep water, defended events), not just player level. The level requirement prevents low-level players from farming high-tier drops.

### Gaps
- **Unread map tables.** Cave crate quality for Scorched Earth, Aberration, Ragnarok, Valguero, Lost Island etc. was not read; the pages are truncated past 200k characters.
- **Bosses.** No fetched source gave boss-specific loot quality ranges. Bosses give Tekgrams, Element and trophies; Tek gear has fixed-quality blueprints with 1–3 uses.
- **"Ocean drops".** Apart from Deep Sea crates, no specific data was found for ocean drops.
- **Mobile and Ultimate Mobile Edition.** No source gave a crate-colour/quality breakdown for ARK Mobile or ARK: Ultimate Mobile Edition (the 2024 port based on ASE). It is assumed to follow the ASE tables, but this is unconfirmed.

## 5. Durability: drain, repair, zero durability and quality

### Takeaway
- **What drains durability.** Weapons and tools lose durability per shot or per valid hit. Armor loses about 1 point per 16 damage absorbed. Some gear drains over time.
- **At zero.** An item at 0 durability is unusable until repaired.
- **Repair cost.** Repair costs (fraction of durability lost) × half the item's (quality-scaled) crafting cost.
- **Quality.** Quality raises max durability, up to about 17.4× base under the formula.

### Cited Findings
- **How each item type loses durability:**
  - Ranged weapons lose durability while firing.
  - Melee weapons and tools lose it only when hitting a valid target.
  - Per-hit rates vary: the Metal Hatchet loses less than 1 per hit, the Crossbow and Fabricated Sniper lose 1 per shot, and the Rocket Launcher loses more than 1.
  - Source: [Durability](https://ark.wiki.gg/wiki/Durability)
- **Armor drain.** All equipped pieces together lose about 1 durability per 16 damage absorbed. The Armor page phrases it as each piece losing about 1 point per ~16 damage mitigated. Armor with no armor value absorbs nothing, so it does not degrade. — [Durability](https://ark.wiki.gg/wiki/Durability); [Armor](https://ark.wiki.gg/wiki/Armor)
- **Armor degradation formula.**
  - LostArmorDurability = AbsorbedDamage × GlobalArmorDegradationMultiplier × ArmorDegradationCoefficient.
  - Degradation multiplier: 0.3125 for point damage, 0.0625 for general damage.
  - Source: [Saddle](https://ark.wiki.gg/wiki/Saddle)
- **Special and time-based drains:**
  - Arthropluera acid spit causes 32× durability consumption.
  - The Gas Mask, NV Goggles and SCUBA Tank drain while worn.
  - The Hazard Suit drains in Aberration radiation.
  - Misuse accelerates wear: whipping structures, the Climbing Pick while falling, Roll Rat saddle collisions, and Mining Drill overheating.
  - Source: [Durability](https://ark.wiki.gg/wiki/Durability)
- **At 0 durability** the item must be repaired before use. — [Durability](https://ark.wiki.gg/wiki/Durability)
- **Repair cost** = (percentage of durability lost) × (half the initial crafting cost), rounded up. It scales with quality-increased crafting costs. — [Durability](https://ark.wiki.gg/wiki/Durability)
- **Repair XP** scales by tier, ×1 (Primitive) to ×6 (Ascendant). — [Item Quality](https://ark.wiki.gg/wiki/Item_Quality)
- **Max durability by quality:**
  - Durability = Base + clamp × 0.00025 × Base, with an effective clamp of 65535. So the maximum is about base × 17.38 (e.g. Sword 70 → 1216).
  - Exceptions: Tek Armor (modifier 0.0001375, hard cap 1500), Drake Claw (0.00015, cap 200), Compass (0.001, ASE only), Scout Remote (cap 1).
  - The Charge Lantern, Rocket Launcher, Stryder Rigs and Electric Prod have max = base.
  - Source: [Blueprint](https://ark.wiki.gg/wiki/Blueprint)
- **Saddle durability:**
  - ASE: saddles do not lose durability, except the Roll Rat Saddle ([Durability](https://ark.wiki.gg/wiki/Durability); [Saddle](https://ark.wiki.gg/wiki/Saddle)).
  - **ASA:** saddles briefly had durability and needed repair after taking damage at launch. This was removed shortly after ([Saddle](https://ark.wiki.gg/wiki/Saddle)).

### Inferences
- **Degradation coefficient explained.** The 0.0625 general-damage coefficient equals 1/16, which is where the "1 durability per 16 absorbed damage" rule comes from. Point damage (bullets) wears armor 5× faster (0.3125).
- **Repair as a quality tax.** Because repair cost scales with the quality-raised crafting cost, high-tier gear carries an upkeep tax. That balances its longer life.

### Gaps
- **Typical durability by tier.** No source gave typical durability ranges per tier, for example "Mastercraft flak ≈ X durability". Only the formula and caps were found.
- **Workstation repair.** The specific repair mechanics at workstations were not covered on the fetched pages.

## 6. Armor sets, insulation and the damage-reduction formula

### Takeaway
Armor uses diminishing returns: damage taken = damage × 100 / (100 + coefficient × armor). Against creatures, survivor armor uses a coefficient of about 1, so 100 armor halves damage. Saddle armor uses a coefficient of about 4, so a small saddle armor value counts for much more. Representative per-piece armor runs from Cloth 10 to Tek 180. Each set also has its own cold and heat insulation trade-off.

### Cited Findings
- **Damage-reduction formula (Armor page, verbatim):**
  - damage modifier = 100 / (100 + Armor Coefficient × Armor)
  - damage taken = damage × damage modifier
  - reduction = (1 − modifier) × 100
  - "In most cases, Armor Coefficient value 4 is applied against saddle and 1 is applied against a survivor's armor."
  - Source: [Armor](https://ark.wiki.gg/wiki/Armor)
- **Extended formula (Saddle page):**
  - DamageMultiplier = 100 / (100 + ArmorRating × GlobalArmorRatingMultiplier × ArmorCoefficient)
  - EffectiveHealth = HP × (100 + ArmorCoefficient × ArmorRating) / 100
  - Global armor-rating multipliers: point damage to players 6.5, general damage to players 2.0, all damage to creatures 2.0.
  - Per-source coefficients:
    - Explosives: 1
    - Bullets and player melee: 4
    - Most dino melee: 4
    - Alpha Raptor: 1
    - Manta and Therizinosaur: 0.4
    - Lightning Wyvern breath: 0.1
    - Poison Wyvern and Basilisk breath: 0 (ignores armor)
  - Source: [Saddle](https://ark.wiki.gg/wiki/Saddle)
- **Armor sets.** Set: per piece / full set / cold / heat.
  - Cloth: 10 / 50 / 40 / 60
  - Hide: 20 / 100 / 85 / −25
  - Fur: 40 / 200 / 249 / −105
  - Desert Cloth: 40 / 200 / 31 / 130
  - Ghillie: 32 / 160 / 24 / 155
  - Chitin: 50 / 250 / 43 / −35
  - Flak: 100 / 500 / 60 / −25
  - Hazard Suit: 65 / 325 / 50 / 300
  - SCUBA: 0 (leggings 5) / 5 / 70 (270) / −15
  - Riot: 115 / 575 / 60 / −16.8
  - Tek: 180 / 900 / 255 (includes +200 when Element-charged) / 208
  - Federation Exo: 20 / 100 / 55 / 8
  - Pearl: 70 / 350 / 90 / 90
  - Source: [Armor](https://ark.wiki.gg/wiki/Armor)
- **Base durability:**
  - Cloth 25, Hide 45, Fur 125 (also listed 120), Desert 45, Ghillie 45, Chitin 50, Flak 120, Hazard 85.5 (also 85), SCUBA 185, Riot 120, Pearl 90.
  - Tek is given as 120 in the table but 300 per piece in the text (conflict).
  - Federation Exo is unbreakable.
  - Source: [Armor](https://ark.wiki.gg/wiki/Armor)
- **Official blueprint armor caps per piece (clamp 19800):**
  - Cloth 49.6, Hide 99.2, Ghillie 158.7, Desert/Fur 198.4, Chitin 248, Hazard 322.4, Flak 496, SCUBA Leggings 24.8, Riot 570.4, Heavy Miner's Helmet 595.2, Tek 714.6.
  - Source: [Blueprint](https://ark.wiki.gg/wiki/Blueprint)
- **Set effects:**
  - Tek full set: night vision, jetpack, power punch, no fall damage, speed boost and radiation immunity.
  - Hazard Suit: radiation immunity.
  - Riot: reduces torpor taken.
  - Ghillie: halves enemy sight range.
  - SCUBA: unlimited underwater oxygen and stamina, clear vision, faster swimming; 4 pieces only.
  - Pearl: reduces pressure acclimation needed by 25% per tier.
  - Fur: no cold insulation in water.
  - Chitin: makes Sinomacrops aggressive.
  - Source: [Armor](https://ark.wiki.gg/wiki/Armor)
- **Locational damage.** Armor is no longer localised for dino attacks (patch 171.74). — [Armor](https://ark.wiki.gg/wiki/Armor)
- **Mobile head pieces.** Some creatures' head pieces count as saddles for armor coefficients. Mobile adds the Chalicotherium, Direwolf, Mammoth and Procoptodon. — [Armor](https://ark.wiki.gg/wiki/Armor)

### Inferences
- **Worked examples (coefficient 1, simple formula):**
  - Full Cloth (50 armor): damage × 100/150, a 33% reduction.
  - Full Flak (500): × 100/600, an 83% reduction.
  - Full Riot (575): about 85%.
  - Capped Flak (496 per piece × 5 = 2480): about 97.6%.
  - This shows strong diminishing returns, which makes it an attractive formula for a mobile game.
- **Insulation as a trade-off axis.** Fur gives high cold protection but negative heat; Desert and Ghillie the reverse. Quality also scales insulation (section 1). This creates biome-specific gear choices independent of raw armor.

### Gaps
- **The two pages' coefficient models do not fully agree.** The Armor page uses a simple coefficient of 1 vs 4. The Saddle page adds global multipliers (2.0/6.5) and per-attack coefficients. The exact pipeline for player armor vs creature attacks was not reconciled.
- **ASA.** No ASA-specific armor value changes were found; the Armor page covers ASE.

## 7. Saddles: armor values, platform and Tek saddles, blueprints and damage reduction

### Takeaway
- **Base armor.** Most engram saddles have 25 armor; some tanky creatures' saddles have 20, and Tekgram saddles 45.
- **Why small numbers matter.** Saddle armor applies with a coefficient of about 4 against most creature and player melee attacks. A 25-armor saddle halves Rex bite damage.
- **Blueprints.** Blueprint saddles can roll up to 124 armor on official servers (25 × 4.96), with per-saddle exceptions.
- **Platform saddles** often have very low armor.

### Cited Findings
- **Base saddle armor:**
  - Most engram-made saddles: 25 Armor.
  - 20 Armor: Carbonemys, Trike, Pachyrhinosaurus, Diplodocus, Paracer, Paracer Platform, Bronto (non-platform).
  - Titanosaur Platform Saddle: 1.0 Armor.
  - Tek saddles from Tekgrams: 45 Armor.
  - Blueprint saddles "can have better stats".
  - Source: [Saddle](https://ark.wiki.gg/wiki/Saddle)
- **A partially garbled saddle table** (column headers missing, so low confidence):
  - Rex 40, Giganotosaurus 75, Carcharodontosaurus 75, Megalania 65, Mosasaur 60, Quetzal 44, Spino 40, Castoroides 50, Argentavis ~21, Megaraptor 22, Cryolophosaurus 22.
  - Dakosaurus Platform 80; Shastasaurus Submarine (Tek) 70; Astrodelphis Starwing (Tek) 60.
  - These conflict with "most saddles 25" and may be a different column, for example crafting cost or level.
  - Source: [Saddle](https://ark.wiki.gg/wiki/Saddle)
- **Worked example:** a 25-armor saddle vs a Rex bite (coefficient 2 × creature multiplier 2.0) gives DamageMultiplier 0.5, so 50% damage reduction. — [Saddle](https://ark.wiki.gg/wiki/Saddle)
- **Official saddle caps:**
  - Saddles: 124 Armor (with exceptions).
  - Titanosaur Platform: 1.0. Magmasaur: 143.8. Tropeognathus: 25 Armor and 369.3% damage (its saddle has a weapon).
  - Source: [Blueprint](https://ark.wiki.gg/wiki/Blueprint)
- **Item Quality page caps (marked "needs testing"):** saddles 325% armor; tanky creatures such as Carbonemys and Stegosaurus 290%. — [Item Quality](https://ark.wiki.gg/wiki/Item_Quality)
- **ASA:** patch 53.1 capped the Doedicurus, Pachyrhinosaurus and Trike saddles at 124 Armor and the Stego saddle at 74.5 Armor. — [Blueprint](https://ark.wiki.gg/wiki/Blueprint)
- **Crafting level, Engram Points and XP (ASE):**
  - Trike L16, 12 EP, 88.8 XP
  - Raptor L18, 9 EP, 70.4 XP
  - Stego L26, 15 EP
  - Pachy L27, 18 EP
  - Diplodocus L32, 30 EP
  - Paracer L41, 18 EP
  - Grand Tortugar Platform L52
  - Astrocetus Tek Saddle: level 0, 0 EP, 344 XP; crafted at the Tek Replicator or Exo-Mek
  - Source: [Saddle](https://ark.wiki.gg/wiki/Saddle)
- **Platform saddles:**
  - Mastercraft and Ascendant platform saddles are too heavy for a Smithy or Castoroides. They must be crafted on an Argentavis or in a Tek Replicator ([Blueprint](https://ark.wiki.gg/wiki/Blueprint)).
  - Deep Sea crates can drop Bronto, Mosasaur, Paracer, Plesiosaur and Quetz platform saddle blueprints ([Deep Sea Loot Crate](https://ark.wiki.gg/wiki/Deep_Sea_Loot_Crate)).
- **Breath attacks.** Poison Wyvern and Basilisk breath (coefficient 0) ignore saddle armor entirely; Lightning Wyvern breath mostly ignores it (0.1). — [Saddle](https://ark.wiki.gg/wiki/Saddle)
- **Saddle durability.** ASE: saddles never lose durability (except Roll Rat). ASA briefly had saddle durability at launch, later removed. — [Saddle](https://ark.wiki.gg/wiki/Saddle)

### Inferences
- **Effect at the cap.** With coefficient 4 and multiplier 2, a capped 124-armor saddle gives about 100/(100 + 124 × 8) ≈ 9% damage taken, a roughly 91% reduction against most melee. That is why high-quality saddle blueprints are among the most valuable loot. With the simpler Armor-page coefficient of 4: 100/(100 + 496) ≈ 17% damage taken.
- **Design lever.** The per-attack coefficient (0 to 4) is a clean way to make special attacks (breath, poison) bypass armor and keep elite creatures threatening.

### Gaps
- Exact base armor values for the Rex, Giga, Argentavis and Quetzal saddles could not be confirmed because the table headers were missing.
- Tek saddle quality ranges and ASA saddle base values were not found.

## 8. Weapons: how quality affects damage, with examples

### Takeaway
Weapon quality scales a "damage %" stat on top of base 100%. On official servers, damage = base% × (1 + clamp × 0.0001), which caps most weapons at 298%. A "298% Longneck/Sword blueprint" is therefore simply a max-capped official blueprint. Tek weapons and the Mining Drill cap at 159.4%. Unclamped, the engine maximum is about 755%.

### Cited Findings
- **Damage formula:** Base Damage % + ItemStatClamp × 0.0001 × Base Damage %. With clamp 19800, base 100% becomes 298.0%. — [Blueprint](https://ark.wiki.gg/wiki/Blueprint)
- **Official caps:**
  - Weapons 298% damage.
  - Mining Drill and Tek weapons (except Tek Bow) 159.4%.
  - Wooden Club 199%.
  - Tropeognathus saddle weapon 369.3%.
  - Source: [Blueprint](https://ark.wiki.gg/wiki/Blueprint)
- **Unclamped maximums:** most weapons 755.3% damage; Tek weapons 296.6%; some powerful weapons have lower caps. — [Item Quality](https://ark.wiki.gg/wiki/Item_Quality)
- **Crafting Skill bonus.** Crafting Skill adds to the *bonus* portion of a weapon blueprint's damage. Example: 150% plus a 10% crafted bonus gives 155%. — [Crafting Skill](https://ark.wiki.gg/wiki/Crafting_Skill)
- **History:** patch 255.0 introduced a 250% weapon cap; 255.2 raised the caps by 17.5%. — [Blueprint](https://ark.wiki.gg/wiki/Blueprint)
- **Weapon durability drain:** Crossbow and Fabricated Sniper lose 1 durability per shot; melee weapons lose it per valid hit. — [Durability](https://ark.wiki.gg/wiki/Durability)
- **Mobile examples.** Mobile dungeons feature Ascendant Pump-Action Shotgun and Ascendant Crossbow blueprints as top rewards. — [Mobile:Dungeons](https://ark.wiki.gg/wiki/Mobile:Dungeons)

### Inferences
- **Damage scale is very wide.** A Primitive weapon is 100%. A max official blueprint (298%) does about 3× damage, and a max-Crafting-Skill craft from a high blueprint can go higher still (up to the cap behaviour described in section 3).

### Gaps
- No source gave the Longneck Rifle's specific base damage, or per-tier typical damage percentages, for example "Journeyman ≈ X%".

## 9. ARK Mobile / Ultimate Mobile Edition differences

### Takeaway
ARK Mobile (2018) and ARK: Ultimate Mobile Edition (2024, an ASE-based port) use the same tier names and blueprint concept. The main documented Mobile-specific loot source is the weekly Dungeon system, with Tek chests that drop quality Tek Blueprints. I found no Mobile-specific crate quality tables.

### Cited Findings
- **Dungeons (ARK Mobile):**
  - Requires level 40. One free daily entry; more entries cost Ancient Amber.
  - In single player, past dungeons can be replayed for 5 Ancient Amber (previous week) or 20 (two weeks back).
  - Two Tek chests per dungeon (featured loot and Tek structures). Higher-quality Tek Blueprints have a lower chance.
  - Loot reshuffles on save restore.
  - Boss rewards: 10 Element per player in multiplayer or 20 in single player, plus a trophy.
  - Source: [Mobile:Dungeons](https://ark.wiki.gg/wiki/Mobile:Dungeons)
- **Featured Mobile dungeon loot** mixes tiers, e.g. "Ascendant Fur Chestpiece, Journeyman TEK Boots, TEK Grenade, TEK Teleporter" (Hard dungeon, 2021). — [Mobile:Dungeons](https://ark.wiki.gg/wiki/Mobile:Dungeons)
- **Mobile head pieces.** Mobile adds head-piece "saddles" (counted with the saddle armor coefficient) for the Chalicotherium, Direwolf, Mammoth and Procoptodon. — [Armor](https://ark.wiki.gg/wiki/Armor)

### Inferences
- **Mobile monetisation pattern.** Mobile layers a time-limited, rotating, entry-gated loot source (daily entries, premium currency for extra runs, pass holders get an extra entry) on top of the standard crate system. This is a common mobile pattern a designer could adapt.

### Gaps
- No source compared Mobile or Ultimate Mobile Edition crate quality ranges, Crafting Skill or durability against PC.
- I could not confirm whether Ultimate Mobile Edition kept the original ARK Mobile dungeon system.
