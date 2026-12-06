# What makes the open worlds of Skyrim, Elden Ring, Fallout (3, New Vegas, 4) and Red Dead Redemption 2 work: techniques and numbers for Emberdeep

Research date: 6 December 2026. Only techniques are taken from these games; no names, characters or story.

How to read these notes:
- **Counts vary by definition** (DLC, repeats, what a "location" is). Each count says what it covers.
- **"(via search summary)"** marks figures taken from a search-engine summary because the page itself (UESP, Fallout Fandom, GameSpot, some PC Gamer and GamesRadar pages) refused direct fetches.
- **"Inference"** marks my own design reasoning for Emberdeep.
- **Related notes:** `research_notes/Emberdeep open world and combat/open_world_design.md` already covers generic density rules (the Witcher 3 "40-second rule", Breath of the Wild towers).

---

## 0. Benchmarks at a glance

| Game | World size (estimate) | Named places | Dungeon-type sites | Towns / hubs | Other |
|---|---|---|---|---|---|
| Skyrim (2011) | "16 sq. mile Overworld" (about 41 km²), Bethesda GDC 2013 | "Closer to 300" map markers ([TrueAchievements](https://www.trueachievements.com/a157065/explorer-achievement)) | "300+ Dungeons, 140+ Points of Interest" ([Burgess, Game Developer](https://gamedeveloper.com/design/skyrim-s-modular-approach-to-level-design)); 186 clearable in the base game ([TheGamer](https://www.thegamer.com/skyrim-dungeons-need-variety/)); 197 with DLC ([UESP](https://en.uesp.net/wiki/Skyrim:Dungeons), via search summary) | 5 major cities; "37 Towns, Farms & Villages" (Burgess) | About 90 staff, 10 on dungeons; 7 kits built 400+ interior cells |
| Elden Ring (2022, base game) | About 79 km² (fan measurement, contested; [GGRecon](https://www.ggrecon.com/guides/elden-ring-map-size-comparison)) | About 311 Sites of Grace (rest points) ([FinalBoss](https://finalboss.io/elden-ring-how-to-find-sites-of-grace-in-the-base-game-and-dlc)) | 5–6 legacy dungeons ([Fextralife](https://eldenring.wiki.fextralife.com/legacy+dungeons)); about 20 catacombs ([SegmentNext](https://segmentnext.com/elden-ring/catacombs)); 20 caves ([wiki.gg](https://eldenring.wiki.gg/wiki/Caves)); about 9–10 tunnels; 5 Hero's Graves ([wiki.gg](https://eldenring.wiki.gg/wiki/Dungeons)); 11 boss-only arenas ([SegmentNext](https://segmentnext.com/elden-ring/evergaols)) | Almost no living towns; one hub (from memory) | 238 boss entries including DLC ([wiki.gg](https://eldenring.wiki.gg/wiki/Bosses)); about 112 unique ([Destructoid](https://www.destructoid.com/how-many-bosses-are-there-in-elden-ring-total-boss-count/)) |
| Fallout 3 (2008) | Fan estimates conflict | 163 locations, not counting DLC ([TechTimes](https://www.techtimes.com/articles/104775/20151109/how-big-is-fallout-4s-map-we-walk-from-one-end-to-the-other.htm)) | Not found | Not found | Real Washington DC compressed ([CGW](https://www.cgw.com/Publications/CGW/2009/Volume-32-Issue-3-Mar-2009-/Back-to-the-Retro-Future.aspx), via search summary) |
| Fallout: New Vegas (2010) | About Fallout 3's size; "locations are more spread out" ([Wikipedia](https://en.wikipedia.org/wiki/Fallout:_New_Vegas)) | Not found | Not found | 3 major and 5 minor factions, 4 endings | Made in 18 months |
| Fallout 4 (2015) | About twice Fallout 3; corner-to-corner run "just under 20 minutes" (TechTimes) | "Roughly 235" (launch-week count, TechTimes) | Not found | 30 workshop settlements; 36–37 with DLC ([fallout.wiki](https://fallout.wiki/wiki/Fallout_4_settlements), via search summary) | Team of about 100–125 |
| Red Dead Redemption 2 (2018) | About 29 sq mi / 75 km² (fan estimate; [ExpertBeacon](https://expertbeacon.com/how-big-is-rdr2-map-size/)) | Not found | No dungeons | Towns plus a camp that moves with the story | About 200 animal species; about 93 chance-encounter entries; 500,000 lines of dialogue |
| **Emberdeep** | 2,048 × 2,048 tiles; 6–9 minutes to walk across | About 190 | Mixed | Towns, cities, ports | 10 regions |

### Emberdeep's spacing, computed (inference)
- **Mean spacing:** 2,048² tiles ÷ 190 sites ≈ 22,000 tiles² per site, a mean spacing of about **149 tiles**.
- **Walk speed:** 2,048 tiles in 6–9 minutes is **3.8–5.7 tiles/s**, so the next named site is **26–39 s** away on foot.
- **Fallout 4:** treating its 20-minute corner run as the diagonal gives a mean spacing of about **55 s of running** between its 235 locations.
- **Skyrim:** about 480 counted sites on 41 km² are about **290 m** apart on average.
- **Conclusion:** per second of travel, Emberdeep's 190 sites are already as dense as these games or denser. It does not need more named sites. It needs **unmarked micro-content between them** and **deliberately uneven spacing** (section 1).
- **Per region:** each of the 10 regions is about 650 × 650 tiles (2–3 minutes to cross) and holds about 19 sites.

---

## 1. Content density and spacing

### What the games do (sourced)
- **Bethesda budgets by type, not by a timer.** Skyrim's GDC 2013 scope slide lists "16 sq. mile Overworld, 5 Major Cities, 2 Hidden Worldspaces, 300+ Dungeons, 140+ Points of Interest, and 37 Towns, Farms & Villages" ([Burgess](https://gamedeveloper.com/design/skyrim-s-modular-approach-to-level-design)).
  - That is about 0.5 small points of interest per dungeon, and about 7 smaller settlements per major city.
  - No Bethesda "something every N seconds" rule was found. Todd Howard's principle is a world that "rewards curiosity and exploration in any way it can", where a small surface entrance opens into a sprawling dungeon ([Game Developer, 2016](https://gamedeveloper.com/design/in-open-world-game-design-curiosity-is-key-says-bethesda-s-todd-howard)).
- **Quiet stretches are deliberate.** Howard: "People will say they don't enjoy a walk from one place to another, but I don't think they know how important those few minutes of walking actually are." Those breaks make the exciting parts "stand out" ([GameBanshee](https://gamebanshee.com/kw6au)).
- **Small can feel big.** For Fallout 3, Bethesda "decided to head in the opposite direction" from a larger map. Its "smaller play area makes its exploration a consistently surprising pleasure" ([GameBanshee Fallout 3 post-mortem](http://www.gamebanshee.com/k8xf3)). Fallout 4 has about 44% more locations (235 against 163) on about twice the area, so it is sparser (TechTimes).
- **Elden Ring trades quantity for quality.** "Far fewer diversions to do, but the quality of each point of interest is far higher" ([Game Developer blog](https://www.gamedeveloper.com/blogs/how-elden-ring-succeeds-by-ignoring-20-years-of-open-world-design)).
  - Base game: about **55 minor dungeons to 6 legacy dungeons (about 9:1)**, plus 11 boss arenas. SegmentNext counts "51 small dungeons" ([SegmentNext](https://segmentnext.com/elden-ring/dungeons)).
  - Rest points are about **5 per dungeon** (about 311 graces), many of them inside dungeons.
  - The starting region alone has about 37 graces ([GamePressure](https://www.gamepressure.com/elden-ring/sites-of-grace-limgrave-list-of-all/zff997)). Including its peninsula it has 7 caves, 6 catacombs and 3 boss arenas.
- **RDR2 fills the space between places with systems:** wildlife, plus chance encounters that "may happen at any time while you are traveling" ([rdr2.org](https://www.rdr2.org/guides/red-dead-redemption-2-chance-encounters-guide)) and spawn without limit ([PowerPyx](https://www.powerpyx.com/red-dead-redemption-2-100-guide-checklist/)).

### For Emberdeep (2D, PC + Android)
- **Three content tiers (inference).**
  1. **Named sites (190):** 26–39 s apart on average. Clump them into 2–4 clusters per region with quiet stretches between them.
  2. **Unmarked vignettes, 4–6 per site (about 800–1,100):** an abandoned camp, a corpse with a note, a herb patch, an ambush, a chest whose key is nearby. Stamp them from hand-made templates and keep them off the map.
  3. **Systemic life:** wildlife, travellers and night threats (section 3).
- **Per-region recipe, modelled on Elden Ring's starting region (inference).** About 19 sites:
  - 1–2 settlements
  - 1 legacy-scale castle or large dungeon, unique to the region
  - 6–8 minor dungeons in three flavours (crypt, cave/lair, mine)
  - 2–3 navigation sites (lighthouse, beacon, landmark)
  - 2–3 shrines
  - 1–2 field-boss lairs

  Add one night-only threat on the region's roads. This keeps the 9:1 minor-to-legacy ratio and gives each region one headline dungeon.
- **Rest points denser than dungeons (inference).** Android sessions are short, so place a shrine or beacon about every 60–90 s of walking on main routes. Put 1–3 checkpoints inside each large dungeon.
- **Screen-scale check (inference).** With 16 px tiles and a 640 × 360 logical view, the player sees about 40 × 22 tiles, and a fresh screen arrives every 4–8 s.
  - Micro-content must appear on almost every screen.
  - Named sites must announce themselves from off-screen (section 4).

---

## 2. How the dungeons are built

### Skyrim: modular kits (sourced)
- **Team and output.** Only 10 of about 90 staff built the dungeons: "eight of them are the level designers, and only two represent the entirety of our full-time kit art team". They made **7 kits**, used "to create well over 400 cells", in "about two and a half years" ([Burgess](https://gamedeveloper.com/design/skyrim-s-modular-approach-to-level-design); [slides](https://www.slideshare.net/JoelBurgess/gdc2013-kit-buildingfinal)).
  - That is roughly **20 cells per designer per year** (inference).
  - Oblivion reportedly had one dungeon designer, and critics called its dungeons "one hundred or so variations on the same three maps" ([GamesBeat](https://gamesbeat.com/olde-skyrim/); [GameRant](https://gamerant.com/the-elder-scrolls-6-dungeons-oblivions-similar-skyrim-different/)).
- **Budget each kit by how often it will be used.** "The Cave Kit in Skyrim is used over 200 times, but the Ratway kit is only used twice."
  - The cave kit has 7 sub-kits, and its small-hallway sub-kit alone has about 50 pieces.
  - The Ratway hall sub-kit has 7 pieces.
- **Kit rules:**
  - Footprints are multiples of each other: a 512³ room fits a 256³ hallway.
  - Snap at half the footprint. Hallways tile on one axis, rooms on two.
  - The narrowest passage is at least two character widths.
  - Timeline: proof 1–3 weeks, graybox 1–4 weeks, build-out "a few months".
- **Testing and mixing kits:**
  - Test a kit by building loops with it ("loop the kit back on itself").
  - "Glue" pieces join different kits.
  - "Kit-bashing" (e.g. ice caves inside Dwarven halls) changes the mood quickly.
  - "The hero piece is only used a few times, your normal piece is used hundreds if not thousands of times."
- **Players notice repeated clutter before repeated architecture.** They "were quicker to react negatively to repeated detail elements" than to repeated walls. Oblivion's pre-lit, pre-cluttered "warehouse" rooms were abolished ([Kotaku](https://kotaku.com/an-incredibly-in-depth-look-at-the-making-of-skyrim-481342214)).
- **Shape of a Skyrim dungeon.** Critics note an almost universal "back door" to the entrance at the end ([Rampant Games](https://rampantgames.com/blog/?p=3813), via search summary). Most are "a straight shot from the entrance to the exit" (GameRant).
  - Praised: stories told by "corpses that lie slumped against a stone dais", and occasional puzzles "to make sure you're not humming along on autopilot" (GamesBeat).

### Fallout 4: one kit, many surfaces (GDC 2016, [GDC Vault](https://gdcvault.com/play/1023202/-Fallout-4-s-Modular); Russian write-up on [DTF](https://dtf.ru/gamedev/3788796-modulnyi-dizain-fallout-4))
- **One Building Kit** replaced 14 location types (shops, churches, factories, offices, bunkers and others) and was used on nearly every level.
- **Cheap variety:**
  - Each wall has **11 hole variants, giving 121 two-sided combinations**.
  - Wall and floor materials swap independently, so one room can become a basement, an attic or a garage.
- **Five stages:** concept → layout → gameplay → population → polish. Grime and decals go in last.
- **Smaller player kit:** about 500 developer pieces, but the player Workshop gets "a bit under a hundred".

### Elden Ring: the minor-dungeon formula (sourced)
- **Same ending, different job per type.** Caves, tunnels and catacombs "always have a boss with a reward at the end" ([Bandai Namco guest guide](https://www.bandainamcoent.com/es_mx/news/elden-ring-introduction-part-3-gameplay-overview)).
  - Caves are "the shortest" and full of crafting materials.
  - Tunnels give upgrade stones.
  - Catacombs have traps, and usually "a locked door that's opened by a lever deeper in the ruins" (GamesRadar, via search summary).
  - Hero's Graves are the hardest and have the best loot.
  - Boss arenas are a single duel with "no exploration" (SegmentNext).
- **Bosses come first.** "The setting establishes from an early stage which boss will appear in that area", and boss behaviour "can be adjusted based on the map in which it appears" ([Xbox Wire](https://news.xbox.com/en-us/2022/05/27/from-softwares-hidetaka-miyazaki-on-the-secrets-of-elden-rings-development/)).
- **Reuse: architecture yes, bosses no.** A critic accepts shared catacomb architecture because layouts and enemy mixes vary. He objects to a boss that "will reappear, accompanied by a different group of regular mobs", a "faux layer of variety" ([Screen Rant](https://screenrant.com/elden-ring-repeated-bosses-dungeons-fights-bad-repetitive/)).

### Fallout: environmental storytelling (sourced)
- **Definition:** "staging player-space with environmental properties that can be interpreted as a meaningful whole, furthering the narrative of the game" (Smith and Worch, GDC 2010, [GDC Vault](https://www.gdcvault.com/play/1012647)).
- **Vaults** are hidden social experiments ("only 13% … were built to save people", [GamesRadar](https://www.gamesradar.com/fallouts-underground-shelters-arent-refuges-they-seem-be), via search summary). Each is told through its layout, terminals and corpses.
- **A labs location in Fallout 4** tells the last day of 5 scientists. One critique warns the technique "asks a lot of players" unless exploration is rewarded ([Medium](https://medium.com/dst-3880w-fall-2018-section-2/environmental-storytelling-a-critique-a1b4f116e605)).

### For Emberdeep (2D, PC + Android)
- **Tile kits with footprints (inference).** Build each kit (crypt, cave, mine, castle, ruin, sewer/port, lair, lighthouse) from room templates on fixed footprints.
  - Example sizes: rooms 16 × 16 tiles, halls 8 × 16, doorways at the same offset, snapping on an 8-tile grid.
  - Corridors at least 3 tiles wide: two character widths plus room for a dodge.
  - Give the high-use crypt and cave kits 5–7 sub-kits each, and one-off kits 1–2.
- **Assemble from hand-made rooms; author one hero beat per dungeon (inference).** At about 20 cells per designer per year, a small team cannot hand-build about 100 dungeons. Assemble layouts from authored rooms, then hand-place one unique beat per dungeon: a set piece, a story vignette or a boss arena.
- **Always loop back (inference).** Every dungeon's last room has a one-way exit to the entrance, such as a lift, a collapsing wall or a rope. On Android this also caps session length.
- **Vary clutter more than walls.** Randomise props, decals and lighting per room from large pools, like Fallout 4's 11 × 11 combinations. Let wall tiles repeat.
- **One mechanical job per dungeon type (inference, after Elden Ring):**

| Emberdeep type | Identity | Reward | Target length (estimate) |
|---|---|---|---|
| Cave / lair | Shortest; beasts; forage | Materials, trophy | 4–8 min |
| Mine | Ore; elite guards | Upgrade ore | 6–10 min |
| Crypt | Traps, lever gate, undead | Relic or summon | 10–15 min |
| Hard tomb | Hazard gauntlet | Best gear | 15–20 min |
| Sealed duel shrine | Boss only | One unique item | 2–5 min |
| Castle (1 per region) | Shortcuts, 2–3 shrines inside, region boss | Region key | 30–60 min |

- **Boss reuse rule (inference).** A boss returns at most once at full strength, in a new arena with new support enemies. After that it becomes an elite enemy. Each region's castle boss is unique.
- **Story kit per crypt (inference).** One note, one staged corpse scene, one "what happened here" clue (a barricaded door, a broken lever, a trail of bones). In 2D that is three props and about 50 words.

---

## 3. Living-world systems

### Skyrim: Radiant AI and Radiant Story (sourced)
- **NPC "sandbox" behaviour.** NPCs score nearby usable objects and avoid repeating the same type of action. Sleep and meal times are set when the routine starts and recalculated daily ([GiantBomb](https://giantbomb.com/wiki/Concepts/Radiant_A_I); [ck.uesp](https://ck.uesp.net/wiki/Sandbox_Package), via search summary). Priority runs scene > quest > the NPC's own schedule.
- **Radiant Story.** The team defined **30 player actions** and how the world reacts to each, e.g. bystanders gawking at a slain dragon ([GamesBeat, Nesmith 2012](https://gamesbeat.com/bethesdas-nesmith-reflects-on-the-difficult-birth-of-skyrims-radiant-story-system/)).
  - What failed: an accusation event where "you ended up always killing the guy"; "half the town comes over" when an item drops; Radiant for the main quest "would play horribly".
  - The fixes:
    - Job quests only from NPCs who fit the job, e.g. innkeepers.
    - Custom lines per voice type.
    - Limits on how often events fire.
  - Nesmith's lesson: "Just because a response was reasonable in the real world, it doesn't mean it's good in a game."
- **Generated quests use memory.** They can target unvisited locations (GamesBeat). A kidnap victim is "someone you've already met" (Howard, [PC Gamer](https://www.pcgamer.com/the-elder-scrolls-v-skyrim-todd-howard-interview/), via search summary).
- **Guard barks react to the player's gear, race and werewolf status.** The "arrow in the knee" line had no condition, so it played everywhere ([UESP](https://en.uesp.net/wiki/Skyrim:Guard_Dialogue), via search summary).

### Red Dead Redemption 2 (sourced)
- **Scripted daily routines** ([Mein-MMO](https://mein-mmo.de/en/3-npcs-red-dead-redemption-2-einen-tag,286499)). In one town:
  - One NPC leaves for the farm at 8:00, drinks at the saloon and is home by midnight.
  - Another builds houses and falls asleep at the saloon around 1:00.
  - A third chops wood, farms, then plays harmonica by his tent.
  - **The saloon appears in every routine.**
- **Chance encounters.**
  - About 93 guide entries: ambushes, robberies, people asking for help, witnessed crimes, animal attacks. 100% completion needs 25 (PowerPyx).
  - Honour effects: helping +5 to +10; robbing or killing a beggar −5 or −10; a murder −15; ignoring −2 to −5 ([rdr2.org](https://www.rdr2.org/guides/red-dead-redemption-2-chance-encounters-guide)).
  - Players still complain of few unique encounters (Steam thread, via search summary).
- **Honour.**
  - The scale runs −320 to +320 in 40-point steps ([GamePressure](https://www.gamepressure.com/red-dead-redemption-2/honor-system-how-does-it-work/zfb7cc), via search summary).
  - One guide lists shop discounts of 10%, 25% and 50% at ranks 2, 5 and 7 ([Newsweek](https://www.newsweek.com/entertainment/video-games/red-dead-2-redemption-rdr2-easy-honor-guide-ranks-rewards-unlocks-bonuses-1206359), via search summary).
  - Low honour has its own perks. Rob Nelson: "It is not a Manichean system … everything is nuanced" ([Wccftech](https://wccftech.com/rockstar-talks-about-rdr2-evolved-npcs/)).
- **Ecology.**
  - About 200 species; one reviewer logged 58 bird species, each tied to a habitat.
  - A fox found a duck left on a lakeshore, and vultures joined "about 10 minutes later" ([Audubon](https://www.audubon.org/magazine/birding-its-1899-inside-blockbuster-american-west-video-game)).
  - Apex predators have unique stalking behaviour, and a carcass can be left as bait ([GamesRadar](https://www.gamesradar.com/red-dead-redemption-2-horse-permadeath), via search summary).
- **Witnesses.**
  - A crime becomes a bounty only if a witness reaches the law. A witness who saw no details means no bounty if you flee fast ([GamesRadar](https://www.gamesradar.com/red-dead-redemption-2-bounty-and-wanted-level)).
  - Just holding a weapon changes how people behave ([Mein-MMO](https://mein-mmo.de/en/in-red-dead-redemption-2-npcs-respond-directly-to-your-actions,231087/)).
- **Procedural missions were cut.** Rockstar "could not get the level of connectedness and sophistication that we wanted" from procedural companion missions ([Wccftech/IGN](https://wccftech.com/red-dead-redemption-2-procedural-limits/)).

### Elden Ring (sourced)
- **Field bosses are not marked on the map**, and some "only come out during the night" (Bandai Namco guide).
- **A recurring mounted night boss patrols "key roads and bridges".** Every copy shares one moveset but drops different items ([Push Square](https://pushsquare.com/guides/elden-ring-how-to-beat-nights-cavalry), via search summary).
- **Field bosses can be avoided.** Miyazaki: players choose "how they utilize stealth" against them and "can come back to something later when they're at an impasse" ([PlayStation Blog](https://blog.playstation.com/2022/01/28/an-interview-with-fromsoftwares-hidetaka-miyazki/)).

### For Emberdeep (2D, PC + Android)
- **Schedules in 4–6 time blocks per NPC (inference).** For example: sleep, work, eat, tavern, wander.
  - Each block anchors to a prop, and a small sandbox picks nearby props with a no-repeat penalty.
  - Give every town **one social hub** that every routine passes through, as RDR2's saloon does.
  - Simulate fully only in loaded chunks. On load, snap each NPC to its current anchor, which saves battery.
- **An encounter deck per region (inference).**
  - 8–12 authored cards per region plus a global set. Draw one after about 60–120 s of road travel without combat.
  - Cooldown each card for about 2 in-game days. Give every choice an honour change (help +5/+10, harm −5/−15, ignore −2). Story cards fire once.
  - Aim for 100–150 cards in total, more than RDR2's roughly 93.
- **10–20 reaction events, rare and limited to fitting NPCs (Skyrim's lesson).** For example: a boss killed near town, rare loot dropped, light magic cast in public. Give each a per-town cooldown.
- **Barks conditioned on player state (inference).** Base them on gear, recent deeds, reputation and regions cleared. Put a global cooldown on unconditioned barks.
- **Dark ecology (inference).**
  - 3–5 species per region, filling predator, prey and scavenger roles.
  - Carcasses last 5–10 minutes and draw scavengers. Prey flees light and noise.
  - Night swaps in predators and undead.
- **One night-only roaming boss per region on lit roads (inference).** Its lantern can be seen from off-screen. It is optional and avoidable, and drops something unique. This fits the light-versus-darkness theme.
- **Single-player "invaders" (inference).** Hunters spawn in cursed zones, announced by a sound cue and a red vignette, and drop their gear. This gives Elden Ring-style tension without networking.

---

## 4. Landmarks and navigation

### What the games do (sourced)
- **Elden Ring's golden guidance.** Key Sites of Grace show "a faint golden trail of light pointing in a general direction". After the region's map fragment is found, the trail also shows on the map (Bandai Namco guide).
  - The guidance is deliberately thin. Famitsu: "the minimum level of guidance. There are also discovery and drama if you stray away from it" ([Famitsu EN](https://s.famitsu.com/en/news/202201/27249109.html), via search summary).
  - It fails in one known spot: after one mid-game boss it left a reviewer with no clear next objective ([GameGrin](https://gamegrin.com/articles/how-does-elden-rings-open-world-work-and-how-did-it-affect-the-soulslike-formula)).
  - "Churches always have a Site of Grace", which teaches a visual rule.
- **Elden Ring's other signposts** ([SuperJump](https://superjumpmagazine.com/analysing-the-ux-design-of-elden-ring)):
  - Map fragments come from stone tablets, and the map shows roads.
  - Players place their own markers.
  - The compass points only to dropped currency.
  - Statues and spirit trails point to hidden dungeons.
  - Item descriptions give directions.
  - [Vice](https://www.vice.com/en/article/qjbxdm/elden-ring-review) complains the map leaves players "clueless as to how many dungeons (and NPCs) you've missed".
- **"See it, go there."** "If there's something unusual in the distance, chances are there is going to be a unique situation waiting for you" ([Game Developer blog](https://www.gamedeveloper.com/blogs/how-elden-ring-succeeds-by-ignoring-20-years-of-open-world-design)). Towers "beckon" above tree lines, and castles are first shown "seen from a hilltop" ([Dosh Manziari](https://doshmanziari.substack.com/p/the-best-of-elden-rings-level-design)).
- **Fallout 3: one ruined monument works as a compass.** It reminds you "where you are", and the designers "kept destroying recognisable landmarks" to make them signposts ([GameBanshee](http://www.gamebanshee.com/k8xf3), via search summary).
  - Underground routes were compressed because "being realistic sometimes isn't fun" ([PC Gamer](https://www.pcgamer.com/games/fallout/bethesda-originally-thought-fallout-3s-metro-system-should-track-to-the-surface-world-then-realised-running-through-miles-of-tunnels-was-dull-as-hell-being-realistic-sometimes-isnt-fun)).
- **Skyrim's horizon lure.** Howard values "the time you spend just staring at the horizon" (Game Developer 2016). UESP lists 23 named natural landmarks (via search summary).

### For Emberdeep (2D, PC + Android)
A top-down view has no horizon, so landmarks need other channels (inferences):
- **Light that reaches past the screen edge.** Lighthouses, beacons and burning shrines cast a light column or a sweeping beam.
  - Within about 3–5 screens (120–200 tiles), show it as a glow at the screen edge, pointing toward the source.
  - In Godot this is one CanvasLayer sprite, faded by distance.
- **Sound beacons.** Bells, surf, forge hammers or a choir, audible about 2 screens out and panned left or right toward the source.
- **Golden guidance only at major shrines.** Ember motes drift toward the next main-story site. Show a map trail only after the region's map fragment is found. Side content is found through wisps, statues and notes, never trails.
- **Map fragments per region** reveal terrain and roads, not sites. A purchasable cartographer's "survey" shows counts per region (e.g. "crypts 2 of 4"). This answers Vice's complaint without icon clutter.
- **Visual rules.** Every shrine-church is a rest point. Wisps lead to hidden entrances.
- **One giant landmark per region** (a broken colossus, a burning tower), always shown on that region's minimap and on loading screens: the ruined-monument idea.
- **Android touch map.** Player pins in 4–6 colours. SuperJump faulted Elden Ring for making every pin the same green.

---

## 5. Factions, towns, reputation

### What the games do (sourced)
- **New Vegas.**
  - Faction standing decides who helps you and who sends assassins. Helping one faction can lock out another, and companions can leave over it ([Wikipedia](https://en.wikipedia.org/wiki/Fallout:_New_Vegas)).
  - **Fame and Infamy are separate counters that only increase.** Caps differ per faction, up to 100, and their combination gives a title ([Fallout wiki](https://fallout-archive.fandom.com/wiki/Fallout:_New_Vegas_reputations), via search summary).
  - A mixed title such as "Smiling Troublemaker" needs, for example, 40 Fame and at least 12 Infamy (Nexus documentation, via search summary).
- **Fallout 4 was criticised for "no reputation or good/evil systems"** and for being "a mile wide and an inch deep" ([GamingBolt](https://gamingbolt.com/fallout-4-why-was-it-so-divisive)).
- **RDR2 and Skyrim:** one honour axis plus witnesses and bounties (RDR2); guards that react to the player, and job quests limited to NPCs who fit them (Skyrim). See section 3.

### For Emberdeep (inference)
- **Renown and Dread per faction and per town, both only rising** (as in New Vegas). A 4 × 4 title grid allows mixed titles such as "feared protector".
- **Tier effects:**
  - Prices ±10/25/50% (RDR2's steps).
  - Access to gates and docks.
  - Which barks NPCs use, and whether guards search you.
  - Gifts sent to your camp.
  - High Dread spawns hunter squads near that town. High Renown sends local militia to help.
- **Witness rule.** A crime counts only if a witness reaches a guard post within N seconds. Masks make witnesses unsure, which means a smaller penalty.
- **Visible town change.** When a region's beacon is relit or its boss dies, the town switches to a brighter tile set, a stall opens and two NPC routines are added. One visible change per town beats many hidden numbers.

---

## 6. Bases and settlements

### Fallout 4 (sourced)
- **30 workshop settlements** in the base game (fallout.wiki).
- **Attacks** (community data, via search summaries; [EN World](https://enworld.org/posts/9349509/)): food and water raise the attack chance, each point of defence lowers it about 1%, and the floor is 2%.
- **Loved:** creative freedom, such as floating cities and working dams ([Digital Trends](https://www.digitaltrends.com/gaming/best-fallout-4-settlements-structures/), via search summary).
- **Hated:**
  - Endless "another settlement needs your help" jobs (GamingBolt).
  - A tall fence that "doesn't snap-fit together" ([Giant Bomb](https://giantbomb.com/articles/guest-column-creative-block/1100-5583/)).
  - Chores. One critic, after ignoring settlements, "found myself exploring and enjoying myself more" ([GameSkinny](https://www.gameskinny.com/opinion/why-i-restarted-fallout-4-and-began-completely-ignoring-settlements/)).
- **The community's fix:** the Sim Settlements mod, where NPCs build on plots the player zones. It was PC Gamer's 2017 mod of the year ([PC Gamer](https://www.pcgamer.com/best-mod-2017-sim-settlements-for-fallout-4)) with over 1 million downloads (Kotaku, via search summary).

### RDR2 camp (sourced)
- **Needs.** Provisions, ammunition and medicine, shown as yellow (surplus), white (fine) or red (low). Neglect lowers morale and starts squabbles ([GameRevolution](https://www.gamerevolution.com/guides/450813-red-dead-redemption-2-camp-needs-and-morale)).
- **Upgrades.** Bought through a ledger, e.g. lodging upgrades costing about $220–$325 (guides, via search summary).
- **Loved:** a "constant pull back to the camp and a sense of duty" ([Hollywood Reporter](https://www.hollywoodreporter.com/heat-vision/red-dead-redemption-2-review-video-game-1154586)). The camp moves as the story advances ([Gamereactor](https://www.gamereactor.eu/red-dead-redemption-2-review/), via search summary).
- **Hated:** chores as "unnecessary busywork" ([Kakuchopurei](https://kakuchopurei.com/2018/11/red-dead-redemption-2-review-kkp)). [Variety](https://variety.com/2018/gaming/features/red-dead-redemption-2-review-1202993783)'s reviewer did most chores "exactly once".

### Skyrim Hearthfire (reviews, via search summary)
- **Scale:** up to 3 homes.
- **Liked:** the steward who furnishes the house and sells materials.
- **Disliked:**
  - As much time "fast travelling between towns, lumber mills and their construction site" as building.
  - "Everything you build is premade", with furniture in fixed spots.
  - Verdict: "satisfying, but it isn't a must-play" ([Game Informer](https://www.gameinformer.com/b/features/archive/2012/09/05/the-good-and-bad-of-skyrim-39-s-hearthfire-dlc.aspx)).

### For Emberdeep (inference)
- **One main camp with soul.** Its members talk, react to your deeds and move once per act. Avoid 30 bases full of chores.
- **Beacon outposts.** Relighting a beacon creates a small outpost of 2–4 NPCs with a trader and a shrine. The player picks a plot type on a coarse, tap-friendly grid; settlers build the huts themselves.
- **Rare, telegraphed raids, capped at one active.** Raids happen only within about 2 regions of the player, or come with a generous timer. A well-defended outpost auto-resolves its raid.
- **Finite requests (3–5 per outpost).** They can be declined, and never trigger just because the player walks past.
- **Materials sold by a quartermaster at the base.** No commuting between towns.
- **Decor snaps to a ½-tile grid,** with a trophy slot for every boss.

---

## 7. What critics and players dislike, and the Emberdeep rule for each

| Complaint | Evidence | Emberdeep rule (inference) |
|---|---|---|
| Copy-paste dungeons (Skyrim) | "Either a cave or Dwemer ruins". The critic would rather have "ten types of dungeons for 100 of them total" than 186 in about two types ([TheGamer](https://www.thegamer.com/skyrim-dungeons-need-variety/)) | About 8 kits × about 12 sites each, each type with one mechanical job; branching layouts with one loop-back exit |
| Repeated bosses (Elden Ring) | "Faux layer of variety" (Screen Rant) | Each boss returns at most once, then is demoted to an elite enemy |
| Huge but samey or empty (Skyrim, late Elden Ring) | "Huge, but is surprisingly empty"; side dungeons "redundant by endgame" (user reviews, via search summary) | Vignette tier; each region gets its own palette, weather and roster; late regions get fewer, bigger sites |
| Radiant quest fatigue (Skyrim, Fallout 4) | Players tired of generic jobs, so Bethesda wrote "many more custom pieces" (GamesBeat); Fallout 4 hands out jobs whenever you walk near the quest-giver | Deck with cooldowns; requests are finite, can be declined, and never trigger by proximity |
| Base chores (Fallout 4, RDR2) | "Busywork"; settlements "suck the life out of" Fallout 4 | NPCs build; chores optional |
| Slow friction (RDR2) | "Frustratingly slow and forced animations whenever looting or skinning" (Kakuchopurei); "stubborn mission design" ([PC Gamer](https://www.pcgamer.com/red-dead-redemption-2-review)) | Loot and harvest in one tap, under 0.5 s; no "fail if you leave the path" missions |
| Guidance gaps (Elden Ring) | No clear next step after one mid-game boss (GameGrin) | Each cleared main site lights the next shrine's trail; NPC rumours as backup |
| Overreactive systems (Skyrim development) | "Half the town comes over" | Per-town cooldowns; only NPCs who fit the role react |

---

## 8. Gaps
- **Not found:** NPC counts for Skyrim, Elden Ring and the Fallout games, and Elden Ring's field-boss count.
- **No published spacing rule:** no developer-stated "something every N seconds" rule was found for Bethesda, FromSoftware or Rockstar. Section 0 derives spacing from scope numbers instead.
- **Map sizes:** all except Skyrim's official 16 sq mi are fan estimates.
- **New Vegas thresholds:** the exact reputation numbers could not be fetched.
- **Fallout 4's count:** 235 is a launch-week figure.
- **Elden Ring dungeon counts:** these mix sources and may include a few Shadow of the Erdtree entries.
- **Emberdeep targets:** all dungeon lengths and distances for Emberdeep are inferences, not measurements.
