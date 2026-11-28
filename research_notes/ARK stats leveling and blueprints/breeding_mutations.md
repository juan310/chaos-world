# ARK Breeding, Stat Inheritance and Mutations (ASE / ASA / Mobile) — Mechanics Reference for an Original Taming Game

Scope note: mechanics and numbers only. Unless labelled, values are **official-server defaults at 1.0x multipliers**. Labels: **[ASE]** = ARK: Survival Evolved, **[ASA]** = ARK: Survival Ascended, **[Mobile]** = ARK: Survival Evolved Mobile (2018) / ARK: Ultimate Mobile Edition (2024). The main source is ark.wiki.gg. The Breeding and Mutations pages carry an "Outdated (ASA)" banner, so most base numbers there were measured on ASE. ASA is treated as identical except where a difference is called out. Researched 2026-11-28.

---

## 1. Mating trigger, mating interval (cooldown), egg-layers vs gestators

### Takeaway
Mating is a proximity-plus-toggle check: two opposite-sex tames of the same species, both set to "Enable Mating" or "Enable Wandering", fill a mating bar. Then the female lays one fertilized egg (non-mammals) or starts gestating (mammals). Only the female gets a cooldown, 18–48 h for nearly all species, so the standard layout is one male serving many females.

### Cited Findings
- **Requirements:** same species; opposite sex (Maewing and Achatina are the only exceptions); within mating range; "Enable Wandering" or "Enable Mating" on both; "Disable Following" on both; not over-encumbered; not mounted; not spayed/neutered; not on cooldown. Tek, Aberrant, X and R variants count as separate species and cannot cross-breed with the base version. — [ark.wiki.gg Breeding](https://ark.wiki.gg/wiki/Breeding)
- **Mating range** "varies between species and is loosely based on the size of the adult creature". If a wandering pair leaves range, mating stops and **progress resets**. "Enable Mating" makes both creatures stand still, so no pen is needed. — [Breeding](https://ark.wiki.gg/wiki/Breeding)
- **Feedback UI:** a red heart over both creatures, plus a mating progress bar on the female's HUD that names the partner. The bar updates in jumps because of server lag, and mating several females to one male makes this worse. — [Breeding](https://ark.wiki.gg/wiki/Breeding)
- **Population cap gate:** "If there are too many tamed creatures in the server or in the tribe, the pair will refuse to mate until there is a free spot." An egg that hatches while over the cap yields no baby. — [Breeding](https://ark.wiki.gg/wiki/Breeding)
- **Output:** "non-mammalian females drop a single fertilized egg, and mammalian females start gestating." — [Breeding](https://ark.wiki.gg/wiki/Breeding)
- **Twins 10%, triplets 2%** (from the v220 patch notes). No creature can change the mutation, twin or triplet chances. — [Breeding](https://ark.wiki.gg/wiki/Breeding) (citing the [v220 patch notes](http://steamcommunity.com/app/346110/discussions/0/594820656447032287/) and a [developer tweet](https://twitter.com/ComplexMinded/status/1235283589597626369))
- **Mating interval rules:** "Females cannot mate again until a mating wait interval has passed." The interval starts after the egg is laid or gestation ends. It keeps counting while the female is in a cryopod and also starts on a server transfer. **"Males can mate at any time."** — [Breeding](https://ark.wiki.gg/wiki/Breeding)
- **Interval values (1x):** most species **18:00–48:00 h** (a random range). Castoroides and Otter are 18:00–39:40 h, Maewing 36:00–96:00 h. Reaper King and Rhyniognatha have none. — [Table of Incubation Breeding](https://ark.wiki.gg/wiki/Table_of_Incubation_Breeding); [Table of Gestation Breeding](https://ark.wiki.gg/wiki/Table_of_Gestation_Breeding); [Breeding](https://ark.wiki.gg/wiki/Breeding)
- **Special mating conditions** (examples of environment-gated breeding): Magmasaur female must be submerged in volcano lava; Megachelon only at deep ocean depth; Beelzebufo and Diplocaulus only in water; Ferox female needs 95%+ addiction while in small form; [Mobile] Royal Griffin only mates with a partner of a similar surname. — [Breeding](https://ark.wiki.gg/wiki/Breeding)
- **Gestation times (1x)** span 2:23 (Shadowmane) to 12:00 (Reaper King). Common values: 3:58 (Dire Bear, Woolly Rhino), 4:10 (Direwolf, Sabertooth, Thylacoleo), 7:56 (Mammoth, Basilosaurus, Mosasaurus, Equus), 9:55 (Phiomia, Ferox, Dinopithecus). — [Table of Gestation Breeding](https://ark.wiki.gg/wiki/Table_of_Gestation_Breeding)
- **Gestation upkeep:** pregnant females can eat up to 2x their normal food. Cryopodding a pregnant mother **terminates the pregnancy**. The player must be present at birth because the newborn needs immediate feeding, and live births cannot be delayed the way eggs can (eggs can be held in a fridge). — [Breeding](https://ark.wiki.gg/wiki/Breeding)
- **Unfertilized eggs** (for food and kibble, not hatching): a mate-boosted female has a chance to lay one every **17 min** (11 min 20 s near a wandering Oviraptor). Dodos have a 13% chance to lay an egg instead of feces. Limit 6 eggs per area (8 for Titanoboa). Kibble tier is tied to egg size (Extra Small = Basic … Extra Large = Exceptional; special eggs = Extraordinary). — [ark.wiki.gg Egg](https://ark.wiki.gg/wiki/Egg)
- **Egg ownership:** eggs have no owner, so other players can steal them. Babies are born unclaimed and anyone can claim one. — [Breeding](https://ark.wiki.gg/wiki/Breeding)

### Inferences
- Because only females have a cooldown, throughput is set by the **number of females**: one male plus N females gives about N eggs per 18–48 h. Assuming a uniform roll (unconfirmed), a female averages about 33 h between eggs at 1x.
- "Enable Mating" (stand still and mate) is the low-friction path. The "wandering + pen" path is an older, fiddlier design that a mobile game can drop.

### Gaps
- Base mating-bar duration in seconds (before `MatingSpeedMultiplier`) was not found on the pages read.
- Whether the 18–48 h interval is a uniform random roll is not documented on the pages read.

---

## 2. Egg incubation: temperatures, times, fertilized eggs

### Takeaway
Fertilized eggs incubate only when placed on the ground or in an Egg Incubator, and only inside a species-specific temperature band. Outside the band, progress stops and the egg loses "Fertilized Egg Health" until it is destroyed. Incubation takes from 49 minutes to about 2 days at 1x.

### Cited Findings
- Incubation starts only "when dropped onto the floor/ground or placed correctly in an Egg Incubator". Outside the species' range, "incubation won't make progress, and it loses 'Fertilized Egg Health' over time and is destroyed if this reaches zero". The HUD shows the temperature status and both parents. — [Breeding](https://ark.wiki.gg/wiki/Breeding)
- **Pausing:** picking an egg up into any inventory (Refrigerator, Preserving Bin, player) pauses incubation and keeps the progress. Eggs don't lose health in an inventory and "spoil incredibly slowly". — [Breeding](https://ark.wiki.gg/wiki/Breeding); [Incubation](https://ark.wiki.gg/wiki/Incubation)
- Eggs taken from wild nests (Wyvern, Rock Drake, Crystal Wyvern, Deinonychus, Magmasaur) **don't lose health** at the wrong temperature. — [Breeding](https://ark.wiki.gg/wiki/Breeding)
- A fertilized egg that reaches 0 health vanishes and does not become an unfertilized egg. Unfertilized eggs never hatch. — [Egg](https://ark.wiki.gg/wiki/Egg)
- **Incubation time and band at 1x (°C):**

| Species | Temp band °C | Incubation |
|---|---|---|
| Dodo | 22–30 | 0:49 |
| Compy | 24–32 | 0:49 |
| Parasaur / Gallimimus | 24–28 | 1:25 |
| Pteranodon | 29–32 | 1:39 |
| Allosaurus | 26–32 | 1:39 |
| Raptor | 20–28 | 1:59 |
| Ankylosaurus | 16–20 | 2:37 |
| Argentavis | 12–13.5 | 2:56 |
| Rex / Bronto / Diplodocus | 32–34 / 28–31 / 26–29 | 4:59 |
| Wyvern | 80–90 | 4:59 |
| Rock Drake | −90 to −80 | 6:14 |
| Quetzal | 5–6 | 16:39 |
| Giganotosaurus / Carcharodontosaurus | 43–44 / 37–39 | 2d 01:59 |
| Magmasaur | 90–110 | 4:59 |

  Table range: minimum 0:49 (Dodo, Compy, Lystrosaurus), maximum 2d 01:59 (Giga, Carcharo). — [Table of Incubation Breeding](https://ark.wiki.gg/wiki/Table_of_Incubation_Breeding)
- **Temperature tools:** Air Conditioners. Six work for most eggs, eight is safer for heat or cold storms, Giga or Wyvern eggs may need 14+, Rock Drake needs at least 15, and Valguero's Deinonychus needs about 23 in snow. Dimetrodon, Kairuku and Otter insulate, and Dimetrodon insulation scales with its melee stat. Torches, campfires and fireplaces work early on (4+ torches). Structure material matters: thatch insulates worst, metal best. — [Breeding](https://ark.wiki.gg/wiki/Breeding); [Incubation](https://ark.wiki.gg/wiki/Incubation)
- **Egg Incubator** (Genesis: Part 2 structure, also on Gen 1, Lost Island and Fjordur in ASE): holds **10 eggs**, needs power, and has an adjustable temperature dial. It gives a **hatch speed bonus of up to 20%** when set to the midpoint of the egg's range. Unpowered, it still hatches if the outside temperature isn't extreme, but with no bonus. Babies must be ejected by hand at 100%. Patch 341.19 added a 5-min buff for checking a gestating mother, including an abort option. — [Egg Incubator](https://ark.wiki.gg/wiki/Egg_Incubator)
- The direction the egg faces on the ground is the direction the baby faces when it hatches. — [Incubation](https://ark.wiki.gg/wiki/Incubation)

### Inferences
- The temperature band is effectively an **infrastructure gate**: narrow bands (Quetzal 5–6 °C, Giga 43–44 °C) push players to build climate control. A simpler game could use 3–4 discrete "nest types" (warm, cold, lava, water) in place of continuous temperature.

### Gaps
- Exact Fertilized Egg Health drain rate per second outside the band was not found.
- Whether the ASA Egg Incubator works the same way, and on which ASA maps, was not confirmed.

---

## 3. Stat inheritance (55/45 rule; wild vs tamed points)

### Takeaway
For each stat, the baby independently takes one parent's **wild (pre-tame) level count**, with a **55% chance of the higher parent's value and 45% of the lower**. Player-spent level-ups are never inherited. Bred creatures are computed as if tamed at 100% taming effectiveness. [ASA] stores mutated levels separately and passes the wild and mutated levels as a linked pair.

### Cited Findings
- "The spawn of two dinosaurs will inherit the 'natural' stat levels of its parents… after it has been tamed but before it gains any stats through leveling-up by a player. There is a **55% chance of inheriting the stronger stat** of each parent." "Levelups by the player have no influence on the stats of the offspring." — [Breeding](https://ark.wiki.gg/wiki/Breeding)
- **Bred bonus:** offspring stat values are "calculated like for a creature that was just tamed with a **100% taming effectiveness**". In the worked example, Raptor parents tamed at 70% TE show 143.6% melee, while their baby with the same 4 wild levels shows 150.5%. — [Breeding](https://ark.wiki.gg/wiki/Breeding)
- **Chance a baby gets the higher value in N of 6 stats:** 6 = 2.77%, 5 = 13.59%, 4 = 27.80%, 3 = 30.32%, 2 = 18.61%, 1 = 6.09%, 0 = 0.83%. This matches a binomial distribution with p = 0.55. — [Breeding](https://ark.wiki.gg/wiki/Breeding)
- **Baby level = 1 + the sum of inherited wild levels.** Wild levels in Movement Speed are remembered and inherited, which raises level and torpor. — [Breeding](https://ark.wiki.gg/wiki/Breeding)
- **Strategy implied by the system:** "you need 6 creatures, each with a high upleveled… different stat. After at least 3 generations a creature with the best of the stats can be bred." — [Breeding](https://ark.wiki.gg/wiki/Breeding)
- **[ASA] inheritance coupling:** "55% chance that the stronger wild stat and mutated stat will be selected, and a 45% chance that the weaker wild stat and the weaker mutated stat… it is impossible to pass on the stronger wild stat with the weaker mutated stat." — [Mutations](https://ark.wiki.gg/wiki/Mutations)
- **[ASA] Gigantoraptor Feather:** placed in a parent's inventory, it raises the chance of inheriting the higher value for one named stat (Health, Stamina, Oxygen, Food, Weight or Melee). The feather's chance scales with the Gigantoraptor's level and **caps at 75% at 59 natural levels**. Both parents can carry feathers if they are for different stats. A feather can be plucked once per 24 h (every 4 h in single-player). — [Breeding](https://ark.wiki.gg/wiki/Breeding); [Gigantoraptor](https://ark.wiki.gg/wiki/Gigantoraptor)
- **[ASE Genesis 2 / ASA] Mutagen** (consumable): on a tame with only wild ancestors it adds **5 inheritable pre-tame levels each to Health, Stamina, Weight and Melee** (+20 levels). On a bred tame it adds 1 non-inheritable post-tame level to each (+4). Server keys `MutagenLevelBoost[]` default to 5,5,0,0,0,0,0,5,5 and `MutagenLevelBoost_Bred[]` to 1,1,0,0,0,0,0,1,1. — [Mutagen](https://ark.wiki.gg/wiki/Mutagen); [Server configuration](https://ark.wiki.gg/wiki/Server_configuration)
- **Level caps (official):** creatures above **level 450** (500 for X- and R- variants) are deleted on restart, transfer or cryo. The practical post-tame level-up allowance is **88**. A stat stops accepting level-ups at **255** levels: in ASE, wild levels in that stat; in ASA, mutated levels. Breeders stop at 253–254. — [Breeding](https://ark.wiki.gg/wiki/Breeding); [Mutations](https://ark.wiki.gg/wiki/Mutations)
- **Imprint bonus is not inherited**, and Cloning Chambers don't copy it. — [Imprinting](https://ark.wiki.gg/wiki/Imprinting)

### Inferences
- The 55/45 split is barely better than a coin flip. It rewards large sample sizes (many eggs) more than clever pairing. A mobile game could raise it (e.g. 70/30) or add an item such as ARK's feather to speed up line-merging.
- Inheriting **stored level counts** (not final stat values) keeps the system deterministic and easy to display. It also separates inheritance from player levelling, which stays a per-creature investment.

### Gaps
- Whether ASA changed the 55% figure in any later patch was not confirmed. The ASA sections of the pages read still say 55%.

---

## 4. Mutations: chance, rolls, effect, counter limit, stacking

### Takeaway
Each baby gets **3 independent mutation attempts at 2.5% each** (7.31% for at least one). Each success adds **+2 levels to one random stat**, re-rolls **one colour region**, and increments the source parent's side counter (matrilineal or patrilineal). A parent whose combined counter has reached 20 can't be a mutation source. Stacking is done by keeping one ever-improving male and swapping in his mutated sons while using fresh low-counter females.

### Cited Findings
- **Algorithm, per baby (from code analysis):** (1) inherit stats (55/45); (2) pick one random levelable stat; (3) pick a source parent, with a 55% chance it is the parent stronger in that stat, rolled separately from the inheritance roll; (4) if the source's combined counter is at the limit, the attempt fails with no roll; otherwise roll **2.5%**; (5) on success, add **+2 levels**, add +1 to the counter on the source's side, and randomly change one colour region; (6) repeat steps 2–5 twice more. The same stat can be hit two or three times (+4/+6). — [Mutations](https://ark.wiki.gg/wiki/Mutations) (citing the [Reddit code analysis](https://www.reddit.com/r/playark/comments/6gsk84/breeding_and_mutation_probabilities_from/))
- **Probabilities (both parents under 20):** at least 1 mutation 7.31%; at least 2, 0.184%; all 3, 0.00156%. If the higher-stat parent is at 20 or more: 3.337%. If the lower-stat parent is at 20 or more: 4.07%. Both at 20 or more: 0%. — [Mutations](https://ark.wiki.gg/wiki/Mutations). Dododex rounds the one-side-maxed figure to "3.7%". — [Dododex help](https://help.dododex.com/en/article/ark-breeding-mutations-guide) (conflicts with the wiki's 3.337% / 4.07% split)
- **Where the +2 goes:** [ASE] wild levels (counted toward the 255 per-stat cap together with mutated levels). [ASA] a separate **mutated-levels** pool, capped at 255 mutated levels per stat. — [Mutations](https://ark.wiki.gg/wiki/Mutations)
- **[ASE] Speed mutations are wasted:** speed gets no increase from wild points, so the mutation only raises the counter. The wiki notes "Evolved only it seems". — [Mutations](https://ark.wiki.gg/wiki/Mutations)
- **Counter inheritance:** baby's matrilineal = mother's (matrilineal + patrilineal); baby's patrilineal = father's (matrilineal + patrilineal); plus 1 on the side of each mutation's *source* parent. The counter therefore measures **mutations across the whole ancestry**, not mutations on this creature. Example: mother 1/4 and father 10/5 produce a non-mutated baby at 5/15. — [Mutations](https://ark.wiki.gg/wiki/Mutations)
- **Limit:** a parent whose combined counter (matrilineal + patrilineal) has reached 20 can't be a source (the wiki says both ">20" and "must be <20"). The counter is a signed 32-bit integer and can overflow to a negative value, which then counts as under 20 again. — [Mutations](https://ark.wiki.gg/wiki/Mutations)
- **Stacking procedure (official servers, both games):** start from a creature with 0 levels in unwanted stats so it stays under the level-450 cap. Breed 1 male with many females that all have identical stats and a combined counter of 0. Wait for a baby that shows a new mutation in the target stat **and** kept the male's earlier mutations. If it is female, breed it back to get a male. Swap it in as the new male and repeat. The male's counter passing 20 doesn't matter because the females supply the mutation chances, though the odds roughly halve. — [Mutations](https://ark.wiki.gg/wiki/Mutations)
- **Odds per egg of a "suitable" baby** (new mutation in a desired stat, all desired mutations kept): **separated stat lines** (one target stat) = 0.0731 × 1/6 × 0.55 = **0.67%, about 1 in 150 eggs**. **Combined lines** (two stats) = 0.0731 × 2/6 × 0.55² = **0.74%, about 1 in 136 eggs**. Moving a mutation from a female onto a male afterwards: 0.55 × 0.5 = 27.5% per try (15.1% for combined lines). Separated lines are "the more traditional and recommended route". — [Mutations](https://ark.wiki.gg/wiki/Mutations)
- **Practical stop points (official):** aim for a total of about level 362 (412 for X/R) so the 88 post-tame level-ups still fit under 450. Stop at 253–254 levels in a stat. — [Mutations](https://ark.wiki.gg/wiki/Mutations)
- **[ASA] stacking simplification:** because mutated levels are separate, "moving the best wild stats to the mutated dino can be done before, after, or even during the mutation process". An ASA breeder spots a mutation by a level above the parents' level when all breeders share identical stats, or with Tek Binoculars or third-party tools such as Ark Smart Breeding. — [Mutations](https://ark.wiki.gg/wiki/Mutations)
- "It has been confirmed that there is no creature in the game capable of affecting chances of mutations." — [Breeding](https://ark.wiki.gg/wiki/Breeding)

### Inferences
- 7.31% = 1 − 0.975³, so ARK's "mutation chance" is a three-roll construction. For a simpler game, one roll per hatch at about 5–8% gives the same feel with less to explain.
- The 20-counter limit is a **lineage tax**: it forces a supply of "clean" females and makes record-keeping part of the gameplay. It is the main source of the spreadsheet grind. A simpler design could cap mutations per creature (e.g. visible pips, max 10) instead of tracking ancestry.
- At about 1 in 150 eggs per kept mutation, with 1 male and 20 females at about 33 h average cooldown (≈14.5 eggs/day), one stat line gains roughly +2 levels per 10 days at 1x before counting the time to grow a male. This explains why mutation stacking is seen as endgame or tribe-scale content.

### Gaps
- The wiki's text says "6 possible stats" (5 for Baryonyx) and lists Health, Melee, Oxygen, Food, Weight and Speed but not Stamina, while the Gigantoraptor feather list includes Stamina. Whether Stamina can mutate isn't stated clearly on the pages read. Community practice treats Stamina as mutable, but I did not find a primary confirmation.
- No server setting for mutation chance or counter limit was found in the Server configuration page for either game.

---

## 5. Baby growth stages, maturation times, food, troughs

### Takeaway
Growth runs on a single maturation percentage: **Baby 0–10%** (hand-feed only, fragile), **Juvenile 10–50%** (can eat from a trough), **Adolescent 50–100%**. HP, food capacity and carry weight grow continuously. Food drain is highest at birth and falls linearly. Total time at 1x ranges from about 15 h (Dodo) to about 10 days (Giga).

### Cited Findings
- **Phases:** Baby 0–10%, Juvenile 10–50% (trough feeding from "10.1%"), Adolescent 50–100%. Babies "dynamically gain more HP, food capacity, and carrying capacity as they mature". They are not mountable and flee from fights. — [Breeding](https://ark.wiki.gg/wiki/Breeding)
- **Maturation times at 1x (Baby / Juvenile / Adolescent / Total):** Dodo 1:32 / 6:10 / 7:42 / **15:25**; Compy total 21:02; Parasaur 2:38 / 10:34 / 13:13 / **1d 02:27**; Raptor and Pteranodon **1d 13:02**; Allosaurus **1d 22:17**; Ankylo **2d 00:43**; Argentavis **2d 06:27**; Rex, Bronto, Wyvern and Rock Drake 9:15 / 1d 13:02 / 1d 22:17 / **3d 20:35**; Quetzal **5d 12:16**; Magmasaur **7d 17:11**; Giga and Carcharo 1d 00:23 / 4d 01:35 / 5d 01:59 / **10d 03:59**. — [Table of Incubation Breeding](https://ark.wiki.gg/wiki/Table_of_Incubation_Breeding)
- **Mammals:** Jerboa and Otter total 21:02 (shortest); Direwolf, Sabertooth, Thylacoleo and Daeodon 2d 00:43; Mammoth 3d 10:18; Megatherium 3d 20:35; Basilosaurus and Plesiosaur 4d 19:44; Mosasaurus 7d 17:11 (longest). — [Table of Gestation Breeding](https://ark.wiki.gg/wiki/Table_of_Gestation_Breeding)
- **Phase-length ratio:** in every species checked (Dodo, Rex, Giga, Rhyniognatha and others), the Baby : Juvenile : Adolescent split is 10% : 40% : 50% of the total (e.g. Rex 9:15 / 37:02 / 46:17 out of 92:35). — computed from [Table of Incubation Breeding](https://ark.wiki.gg/wiki/Table_of_Incubation_Breeding)
- **Food drain formula:** `FoodPerSec = R × (1 − maturationRatio)`. R is about 1.16 for a Rex, 0.785 for Bloodstalker and 0.1 for Rock Drake (about ±5% error). One baby Rex needs **about 96 stacks of 40 raw meat** to reach adulthood. — [Breeding](https://ark.wiki.gg/wiki/Breeding)
- **Spoilage pressure:** a carnivore takes at least 48 real hours to mature. In a trough, a 40-stack of raw meat spoils in **26.6 h** (40 × 40 min) and fish meat in 53.3 h (40 × 80 min), but fish has half the value. A 100-stack of berries lasts **66 h**. Babies eat the lowest-value food first. The powered **Tek Trough** holds more and works as a refrigerator. — [Breeding](https://ark.wiki.gg/wiki/Breeding)
- **Food values per item (baby feeding):** preferred kibble 80; kibble made with prime meat jerky 90; other kibble 60; raw meat, raw prime or raw mutton 50; cooked prime or prime jerky 50; crops 40; mejoberry 30; cooked meat or jerky 25; raw fish 25; other berries 20; cooked fish 12. Sanguivores get 10 per raw meat and 200 per Blood Pack (40 s cooldown). — [Breeding](https://ark.wiki.gg/wiki/Breeding)
- **Special diets:** baby Wyverns only take Wyvern Milk, Rock Drakes Nameless Venom, Magmasaurs Sulfur or Ambergris, and Crystal Wyverns Primal Crystal, until adulthood. Beelzebufo and Archelon babies die or take damage out of water. — [Breeding](https://ark.wiki.gg/wiki/Breeding)
- **Helper creatures:** Procoptodon (mate-boosted) pouch reduces a baby's food use and doubles its imprint bonus inside the pouch. Maewing carries food and acts as a portable trough for babies. — [Breeding](https://ark.wiki.gg/wiki/Breeding)
- **Claiming:** babies hatch unclaimed, and anyone can claim one by pressing Use. Aggressive pets attack unclaimed newborns. Since 264.5, auto-turrets set to "Players and Tamed Creatures" don't. [ASA] wild babies can also be claimed. — [Breeding](https://ark.wiki.gg/wiki/Breeding); [Imprinting](https://ark.wiki.gg/wiki/Imprinting)
- **Cryopodding a baby** pauses its maturation and imprint timers. It is the standard way to postpone raising. — [Breeding](https://ark.wiki.gg/wiki/Breeding); [Imprinting](https://ark.wiki.gg/wiki/Imprinting)
- **[ASA] Breeding Cake Slice** (event item since the 2025 Anniversary event): an instant maturation boost of **10% / 20% / 30%** (Primitive / Mastercraft / Ascendant quality). — [Breeding Cake Slice](https://ark.wiki.gg/wiki/Breeding_Cake_Slice)
- The wiki's own guidance: "Most creatures will require the better part of a weekend to raise." — [Breeding](https://ark.wiki.gg/wiki/Breeding)

### Inferences
- The 10/40/50 split concentrates the dangerous, hands-on part (hand feeding) into the first 10%. A mobile design can keep the "fragile newborn" beat but cap it at a few minutes, then switch to trough or automation.
- The linear food formula means total food ≈ R × T_total / 2. That is easy to model, and a trough's capacity directly sets how long players can be away.

### Gaps
- R values for most species aren't published on the pages read.
- Whether ASA changed any maturation times relative to ASE wasn't confirmed. The tables don't separate the two games.

---

## 6. Imprinting during maturation (brief)

### Takeaway
A care request every **8 h** (cuddle, walk, or a specific food or kibble) adds roughly 8 h ÷ total maturation time to imprint. At 100%, the creature gets **+20% to most base stats** and **+30% damage and resistance while the imprinter rides it**.

### Cited Findings
- Default interval **8 h** (28,800 s; about 4 h before v275.4). Care types: a random food item, a cuddle, or a walk (follow for roughly 0–20 foundations). Imprinting "is permanent and will not decay". Not caring has no penalty and no gain. — [Imprinting](https://ark.wiki.gg/wiki/Imprinting)
- **Gain per care:** about 8 h ÷ total maturation time. Exactly, 100% ÷ floor(TMT ÷ interval), e.g. Parasaur 100% / floor(26.56 h / 8 h) = 33.3%. Formula: `V = IAM / (TMT / (MSP × DCIT × CIM) − 0.25)`, clamped to 0–1. A Rex at 1x gets about 9% per care (11 cares). Giga and Carcharo are capped at 4% per care. Dodo, Griffin and Lystrosaurus get 100% from a single care. — [Imprinting](https://ark.wiki.gg/wiki/Imprinting)
- **Bonus:** up to **+20% to base stats** (including speed and torpor; excluding stamina, oxygen and crafting skill), scaled linearly (50% imprint = +10%). Mountable flyers get no speed bonus. **Rider bonus +30% damage and +30% resistance** when the imprinter rides, also scaled (50% gives +15%). — [Imprinting](https://ark.wiki.gg/wiki/Imprinting)
- **Missed requests:** settings exist for a grace period and for imprint-quality loss after it (`BabyCuddleGracePeriodMultiplier`, `BabyCuddleLoseImprintQualitySpeedMultiplier`, default 1.0). — [Server configuration](https://ark.wiki.gg/wiki/Server_configuration). A community guide states that a missed request permanently lowers the final imprint. — [GuildOrder imprinting shifts](https://guildorder.com/games/ark/wiki/imprinting-shifts-and-coverage) (non-primary; seen only as a search summary)
- Sanguine Elixir gives a one-time +30% imprint. [ASA] Gigantoraptor "Baby Call" can change the closest baby's care request; the old cryopod re-roll trick is patched in ASA. — [Imprinting](https://ark.wiki.gg/wiki/Imprinting)

### Inferences
- The two descriptions of missed care are compatible: earned imprint never decays, but the number of possible care windows is fixed at floor(TMT ÷ interval). A late or missed care loses that slice, so 100% becomes unreachable.

### Gaps
- Exact grace-period length in seconds wasn't found. Mobile-specific imprint rules weren't documented (see section 9).

---

## 7. Colour regions and colour mutations

### Takeaway
Creatures have **6 colour regions** (IDs 0–5, not all used by every species). Each successful stat mutation also re-rolls one random region to a random colour, with about a 10% chance of a rare "dye" colour (ID above 100). Mutations are the only legitimate way to get those permanently.

### Cited Findings
- "Each successful mutation… a random mutation to a color region will occur." The change may be invisible if the region is unused by the species or the new colour is similar. — [Mutations](https://ark.wiki.gg/wiki/Mutations)
- Any colour ID can be chosen, including dyes (ID above 100): "the only legit way to get a region with a permanent color having an ID above 100, with around a 10% chance to select a dye and 90% chance to select a normal color." The invalid IDs 0 and 227 [ASE] or 255 [ASA] can rarely be rolled: ID 0 shows the bare base texture and 227/255 shows as white. — [Mutations](https://ark.wiki.gg/wiki/Mutations)
- "6 color regions." A colour mutation "can roll in any of the 6 color regions, even if a dino does not have that color region". A mutated baby "will ALWAYS pop with both" a colour and a stat change. — [Dododex help](https://help.dododex.com/en/article/ark-breeding-mutations-guide)
- The Egg Incubator lets players see an egg's colour regions and levels before it hatches (while powered). — [Egg Incubator](https://ark.wiki.gg/wiki/Egg_Incubator)

### Inferences
- Linking a colour change to every stat mutation gives players a visible "tell" that a baby mutated, a cheap and readable feedback channel for pixel art (e.g. a palette swap on one sprite layer).
- Colour mutations also feed a cosmetic breeding goal (rare colours) separate from the power goal.

### Gaps
- Per-region colour inheritance from parents (e.g. a 50/50 pick from mother or father per region) is not stated on any page read.

---

## 8. Server multipliers (defaults) and breeding events

### Takeaway
All breeding multipliers default to **1.0**. Single-player applies large hidden multipliers (×35 maturation, ×9 hatch, ×0.15 mating interval, ×0.17 cuddle interval). [ASA] official servers run frequent events that add **2× breeding** (Small Tribes 4×, ARKpocalypse 5×). One is active as of this writing: Turkey Trial 2026, Nov 25 – Dec 1, 2026.

### Cited Findings
- **Defaults (all 1.0, both ASE and ASA unless noted):** `MatingIntervalMultiplier` (lower = shorter cooldown; 0.5 = 50% sooner); `MatingSpeedMultiplier` (2.0 = mating completes in half the time); `EggHatchSpeedMultiplier` (higher = faster); `BabyMatureSpeedMultiplier` (higher = faster); `BabyFoodConsumptionSpeedMultiplier` (lower = less food); `BabyCuddleIntervalMultiplier` (at 1.0 a request every 8 h); `BabyCuddleGracePeriodMultiplier`; `BabyCuddleLoseImprintQualitySpeedMultiplier`; `BabyImprintAmountMultiplier` (added in v312.35); `BabyImprintingStatScaleMultiplier` (0 disables the imprint stat effect); `LayEggIntervalMultiplier` (unfertilized eggs). Booleans: `AllowAnyoneBabyImprintCuddle` = False; `bDisableDinoBreeding` = False (ASA support listed as unknown); `DisableImprintDinoBuff` = False. Command-line options: `-imprintlimit=101` (deletes over-imprinted creatures) and `-NoWildBabies`. — [Server configuration](https://ark.wiki.gg/wiki/Server_configuration); [Supercraft ASA rates wiki](https://wiki.supercraft.host/wiki/ark/asa_breeding_and_taming_rates/)
- **No separate gestation multiplier** exists, per the Supercraft summary. — [Supercraft](https://wiki.supercraft.host/wiki/ark/asa_breeding_and_taming_rates/)
- **[ASA] dynamic config:** with `-UseDynamicConfig`, five keys reload at each world save: BabyMatureSpeed, BabyCuddleInterval, BabyImprintAmount, EggHatchSpeed and MatingInterval. This is how officials switch events on and off. — [Supercraft](https://wiki.supercraft.host/wiki/ark/asa_breeding_and_taming_rates/)
- **Single-player extra multipliers** (`bUseSingleplayerSettings`): BabyMatureSpeed ×35.0, EggHatchSpeed ×9.0, MatingInterval ×0.15, BabyCuddleInterval ×0.17 (also Taming ×2.5, CropGrowth ×4.0). — [Server configuration](https://ark.wiki.gg/wiki/Server_configuration). The imprinting page sums it up: "maturing is about 35x faster while imprinting happens about 6x as often". — [Imprinting](https://ark.wiki.gg/wiki/Imprinting)
- **Example presets** (host guide): "Weekend tribe" uses Mature 10, Cuddle 0.1, Imprint 4, Hatch 10, Mating 0.15. "Slow and serious" uses 3 / 0.6 / 3 / 3 / 0.5, which the source says matches Wildcard's 3× EVO events (not independently verified). It advises keeping Mature × CuddleInterval near 1.0. — [Supercraft](https://wiki.supercraft.host/wiki/ark/asa_breeding_and_taming_rates/)
- **Worked imprint at 3× official settings:** with MSP 3, IAM 3 and CIM 0.6, a baby Rex gains about 49% per care (3 cares). — [Imprinting](https://ark.wiki.gg/wiki/Imprinting)
- **[ASA] event rates, 2025–2026** (same pattern each time): Official 2× harvesting, taming, XP and **breeding**; Small Tribes 4.5× harvest/taming/XP and **4× breeding**; ARKpocalypse 5× everything. Seen in Summer Bash 2025 (Jul 2–16, 2025), Summer Bash 2026 (Jul 17 – Aug 5, 2026), Fear Ascended 2026 (Oct 28 – Nov 11, 2026) and **Turkey Trial 2026 (Nov 25 – Dec 1, 2026)**. — [Summer Bash 2025](https://ark.wiki.gg/wiki/ARK:_Summer_Bash_2025); [Summer Bash 2026](https://ark.wiki.gg/wiki/ARK:_Summer_Bash_2026); [Fear Ascended 2026](https://ark.wiki.gg/wiki/ARK:_Fear_Ascended_2026); [Turkey Trial 2026](https://ark.wiki.gg/wiki/ARK:_Turkey_Trial_2026)
- **[ASA] Extra Life 2026** (Nov 13–23, 2026) enabled Breeding, Imprint, EXP, Harvest and Taming cake slices on official servers. — [Extra Life 2026](https://ark.wiki.gg/wiki/ARK:_Extra_Life_2026)
- A search-result summary of a July 2026 EVO event says "2× breeding" meant 2× imprint, maturation and hatch/gestation **plus a 0.5× mating interval**. Dododex's live rates page has been indexed as "2× maturation, 2× egg hatch, 0.5× mating interval" for officials (snapshot date unknown; the page was blocked when fetched directly). — [Dododex rates](https://www.dododex.com/rates) (search snippet only)
- ASA official rates "change every three to five days" according to one outlet (search snippet). — [Sportskeeda](https://sportskeeda.com/mmo/ark-survival-ascended-server-rates)
- **[ASE] history:** Evolution Events are weekend rate boosts on official servers. From v313.5, legacy "x1" servers were made permanently "x2", then reverted to x1 without warning around Genesis: Part 2. — [Evolution Event](https://ark.wiki.gg/wiki/Evolution_Event)

### Inferences
- Single-player times are a ready template for a solo-friendly pacing target. A Rex there: incubation 4:59 ÷ 9 ≈ **33 min**; maturation 92.6 h ÷ 35 ≈ **2.6 h**; mating interval 18–48 h × 0.15 ≈ **2.7–7.2 h**; care interval 8 h × 0.17 ≈ **1.4 h**, so about 2 cares (≈59% each by the wiki formula).
- Event-driven acceleration is a retention lever: officials repeatedly turn breeding up for 1–3 week windows, so players save breeding projects for events.

### Gaps
- The exact per-key values behind "2× breeding" on the 2025–2026 ASA event pages aren't stated on the wiki (only the shorthand). The 0.5× mating interval comes from search snippets only.
- Whether today's ASA official *baseline* (outside events) is 1× or permanently boosted couldn't be verified. Dododex and ARKStatus were blocked by Cloudflare, and the sources give conflicting snapshots.

---

## 9. ARK Mobile (2018) and ARK: Ultimate Mobile Edition (2024) differences

### Takeaway
Both mobile versions are ASE-based ports by Grove Street Games. The core breeding mechanics (55/45, mutations, imprinting) appear unchanged in the sources found. The documented differences are faster official rates, tame caps, monetised slot or pass upgrades, weekend "Baby Boom" breeding events, and a few mobile-only breeding features.

### Cited Findings
- **ARK: Survival Evolved Mobile:** iOS/Android, released June 14, 2018, free-to-play, Grove Street Games. Differences: taming rate 1.75; a tame cap of 40 in single-player or 12 per tribe member (up to 120) in multiplayer, raised to 60 with the paid Primal Pass; **Dodos can be bred for varying sizes** (big enough to ride, or small enough to carry on the shoulder); the Equus has an "Equus Power" racing stat; "Tame Chronicling" replaces cryopods for freeing space; Royal Griffin is mobile-only. — [ARK: Survival Evolved Mobile](https://ark.wiki.gg/wiki/ARK:_Survival_Evolved_Mobile)
- **[Mobile] Baby Boom:** a weekend event on official mobile servers with "boosted rates such as imprinting, breeding, and maturation" (no numbers given). It doesn't run on single-player or private servers. — [Mobile: Baby Boom](https://ark.wiki.gg/wiki/Mobile:Baby_Boom)
- **[Mobile] Royal Griffin** mates only with a partner of a similar surname. — [Breeding](https://ark.wiki.gg/wiki/Breeding)
- **ARK: Ultimate Mobile Edition:** released **Dec 18, 2024** (App Store, Google Play, Epic Games for mobile), ported by Grove Street Games and published by Studio Wildcard. Free to download, with an **ARK Pass** subscription (€5.99/month or €59.99/year), a €19.99 God Console, map DLCs and a "Keys" currency. It includes all canonical ASE maps plus Ragnarok and "aims for an experience similar to the PC and console editions". Exclusive extras include premium cryopods and sleeping through the night in a bed. — [Ultimate Mobile Edition](https://ark.wiki.gg/wiki/Ultimate_Mobile_Edition)
- **[UME] official rates** (search snippet of Dododex's live page; not verified): standard servers at 3× taming, harvest, XP and imprint, with a **0.5× mating interval** and **0.6× cuddle interval**; small-tribes servers at 4.5× taming, harvest and XP and 4× imprint. — [Dododex rates](https://www.dododex.com/rates) (snippet only)
- The imprinting page lists "mobile flyers" alongside the Snow Owl as exceptions to the "flyers get no imprint speed bonus" rule (worded ambiguously). — [Imprinting](https://ark.wiki.gg/wiki/Imprinting)

### Inferences
- The mobile ports changed **pacing (rates and events) and monetised capacity (tame caps, passes)**, not the genetics. For an Android title, tame-slot limits plus event-boosted breeding are a proven model in this genre.
- The Dodo size-breeding feature is a notable mobile-only addition: a **visible, cosmetic-plus-utility trait** (size decides whether you ride it or carry it on your shoulder) that suits a simpler game better than hidden stat lines.

### Gaps
- I found no source listing UME's single-player breeding multipliers, or whether UME keeps the mobile-only Dodo size breeding.
- Exact Baby Boom multipliers were not found.

---

## 10. Design critique: what players love and hate; simpler systems elsewhere

### Takeaway
Players value the **long-term, provable progress** of breeding: perfect-stat lines, visible mutations, rare colours. They resent the **real-time babysitting** (8-hourly imprints, trough refills, overnight alarms), the **opaque counter and spreadsheet grind**, and the scale needed (about 150 eggs per kept mutation). The devs' own single-player multipliers (×35 maturation) show that the 1× timers are tuned for shared tribe servers, not solo play.

### Cited Findings
- **Babysitting and time cost (wiki):** "Most creatures will require the better part of a weekend to raise." Carnivore troughs must be "topped up every 26 hours… Failure to do so could result in starvation to death". "Breeding should only be attempted if you or your tribe have the time." — [Breeding](https://ark.wiki.gg/wiki/Breeding)
- **Solo players:** in one Steam thread, a solo player found the game "very very time consuming" and "almost overwhelming for a single playing guy". Others say "Breeding to min/max stats is a whole game in itself", imprint settings are "a pain to get set correctly", and "some creatures will grow up before you can do an imprint". Common answers are to raise rates, use mods like Structures+ that "take care of a lot of work for you" (auto-feeding and imprinting), and track stats with spreadsheets or the Awesome Spyglass mod. — [Steam discussion](https://steamcommunity.com/app/346110/discussions/0/6077070109441298502)
- **Night alarms and tribe shifts:** a community guide describes solo breeders "setting alarms through the night or accepting a partial result". Tribes split overnight imprint shifts across time zones, and partial imprints happen "when each member assumes someone else is covering". — [GuildOrder imprinting shifts](https://guildorder.com/games/ark/wiki/imprinting-shifts-and-coverage) (non-primary; seen only as a search summary)
- **Mutation grind scale:** about **1 in 150 eggs** for a usable mutation in one stat, then a 27.5% chance per try to move it onto a male. — [Mutations](https://ark.wiki.gg/wiki/Mutations). Dododex calls min-maxing "simple, but time consuming" and advises hatching in large batches and keeping old males so earlier generations can be revisited. — [Dododex help](https://help.dododex.com/en/article/ark-breeding-mutations-guide)
- **Extreme cases:** a Giga takes 2 days to incubate plus 10 days 4 h to mature, at a 4% imprint cap per care (25 cares over 10 days). — [Table of Incubation Breeding](https://ark.wiki.gg/wiki/Table_of_Incubation_Breeding); [Imprinting](https://ark.wiki.gg/wiki/Imprinting)
- **Developer-acknowledged pacing:** single-player settings multiply maturation ×35, hatch ×9 and mating interval ×0.15. — [Server configuration](https://ark.wiki.gg/wiki/Server_configuration)
- **ARK's own convenience additions over time:** Egg Incubator (10 eggs, +20% speed, shows colours and stats); Tek Trough (refrigerated feeder); Maewing (portable trough); Procoptodon (less food, 2× imprint); cryopods to pause babies; Mutagen (+20 inheritable levels); [ASA] Gigantoraptor feathers (up to 75% higher-stat inheritance); wild-baby claiming; Breeding Cake Slices (+10–30% maturation). — [Egg Incubator](https://ark.wiki.gg/wiki/Egg_Incubator); [Breeding](https://ark.wiki.gg/wiki/Breeding); [Mutagen](https://ark.wiki.gg/wiki/Mutagen); [Breeding Cake Slice](https://ark.wiki.gg/wiki/Breeding_Cake_Slice)
- **Palworld (a simpler comparison):** a Breeding Farm unlocked around the late-teen levels. Any male plus female pair breeds, **even across species**, with the child species set by a hidden "breeding value" formula. Each egg costs one **Cake** placed in the farm chest. The egg goes into an Egg Incubator, with speed set by egg size, temperature and world settings. Children roll passives from both parents plus random extras, "most often" ending with a single passive. Same-species pairs preserve passives most reliably. — [AllThingsHow Palworld 1.0 breeding](https://allthings.how/palworld-1-0-how-breeding-and-trait-inheritance-work/). Note there are **no baby, care or maturation stages**: hatching is the end of the process (the source describes no growth phase).

### Inferences
- **What to keep (the appealing core):** (a) inherit stored per-stat "genes" with a weighted coin flip; (b) rare mutations that add a fixed bonus *and* a visible colour change; (c) a soft cap on lineage mutations to stop runaway stacking; (d) an imprint or bond bonus earned by attention.
- **What to cut or compress for Android (the friction):** real-time 8 h care windows (replace with care tokens or a few in-session care actions); continuous temperature management (use nest types); 10-day maturations (cap at minutes to a few hours); hand-feeding plus spoilage (one feeder slot); the opaque matrilineal/patrilineal counter (show a visible per-creature mutation count instead).
- **Simplified parameter set implied by ARK's numbers:** per-stat higher-parent chance 55% (or 60–70% for less grind); 1–3 mutation rolls at 2.5% (≈7.3% at least one) or a single 5–8% roll; +2 levels per mutation; mutation cap 20 (lineage) or 10 (per creature); twins 10% and triplets 2%; growth phases at 10% / 40% / 50% of total time; imprint +20% stats / +30% rider. Time scaling like ARK's single-player multipliers (×35 growth, ×9 hatch, ×0.15 cooldown) gives a Rex-tier creature about 33 min to hatch, about 2.6 h to grow and a 3–7 h cooldown.
- Mobile ARK's pattern (faster official rates, weekend Baby Boom events, paid tame-slot expansion) suggests breeding pace and capacity are natural, non-pay-to-win event levers.

### Gaps
- No Reddit threads were retrievable through search; critique sources are Steam, community guides and wiki text. Quantitative sentiment data (polls, review analysis) on ARK breeding wasn't found.
- I found no sourced breeding numbers for other simpler taming games (Pokémon day-care, Monster Hunter Stories, Palworld egg hatch times, cake costs or passive odds); the Palworld guides fetched gave no figures.
