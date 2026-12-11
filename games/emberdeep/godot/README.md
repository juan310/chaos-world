# Emberdeep: the Ashen World (Godot 4.7)

The open world for Emberdeep, built with SightForge Studio on the studio PC. The browser game
(`../index.html`) stays as it is; this is the open-world game.

## What is here

| File | What it does |
|---|---|
| `main.gd` | Runs the world: streaming, camera, lava and ice, the Gloam darkness, day and night, settlement lights, region banners, place names, minimap, creatures, and a `film` mode for checks |
| `hero.gd` | The hero. Smooth walk and run, a dash with i-frames and input buffering, terrain effects (roads, water, bog, slippery ice), a 3-hit combo, a charged heavy blow, a dash attack, and the skills Cleave, Charge, Firebolt, Flame Wave and Sunflare |
| `combat.gd` | The fighting: hit-stop, screen shake, sparks, slashes, rings, damage numbers, ground warnings, bolts, attack turns (2 melee and 2 ranged at once), health, Ember, the Sun meter, experience and levels |
| `follower.gd` | Pip and Sister Ione, who follow the hero, find a way round when stuck, and catch up when left behind. In a fight Pip goes in with his blade; Ione shoots light and heals |
| `critter.gd` | Monsters at the world's spawn spots. They wander, then fight: each kind has one clear attack with a warning on the ground, they take turns, and they give up past their leash. The Gloam Warden is a boss with a leap, a sweep, a ring of bolts and a second phase |
| `dragon.gd` | Hoarwing, the Frost Drake: the first of the eight dragons. She sleeps on her nest at Rimecrown Keep and wakes when you come close. Her moves are a frost-breath lane that leaves ice, a snap and a tail sweep up close, falling icicles, a wing gust that shoves and chills, and Rimefall, where only the spot under her wing is safe. She topples after Rimefall. At low health she curls up; if you stand by and hold your blade, she yields and leaves you an egg |
| `interior.gd` | The insides of houses, taverns, smithies, chapels, keeps, towers, lighthouses, mills and swamp huts. Each room has its building's own outline and door, furniture laid out by what the building is for, and something to do inside |
| `play.gd` | The things to do: gold from every foe, healing potions, the smith's blade and armour upgrades, the innkeeper's bounties (hunt, find, slay a named elite, face the dragon) with a tracker and an arrow, treasure chests at lairs and ruins, shrine blessings, beacons, fast travel, the journal, and saving |
| `dungeon.gd` | The halls under the 15 cave mouths and 5 crypt doors. Each has traps (spike bands that rise in a wave, flame vents), an ambush room whose gates slam shut for two waves, a boss hall sealed until the keybearer's key is found, elites with affixes (Swift, Hulking, Vampiric, Frenzied, Summoner, Ironclad, Splitting), an Ember shrine, and a boss that calls help at 66% and 33% and goes enraged. Six are **dread** dungeons, far above their land's level (18 to 58), with a richer hoard and +3 stat points for clearing them |
| `loot.gd` | Gear: rarities, affixes, uniques, drops, the bag, comparing, and the town markets (sell, buy) |
| `base.gd` | Your land at the Homestead: claimed on your first visit, staked plots that keep clear of the houses, water and roads, and nine buildings to put on them (Cabin, Well, Market Stall, Stash Tent, Forge, Windmill, Watchtower, Chapel, Hall of Trophies), each with a use |
| `events.gd`, `touch.gd` | Gloam rifts at night; phone controls |
| `walk.gd` | Walk frames made from each standing picture (feet lift in turn, side legs scissor, four-legged beasts stride), so the hero, companions, townsfolk and monsters walk instead of hopping |
| `blade.gd` | The weapon in the hero's hand: a pixel sword, axe, mace, glaive, falchion or warpick in its rarity colour, posed through every attack and spell |
| `charscreen.gd` | The character screen: Hero page (level points with + buttons), Bag page (a grid with pictures, compare, wear, drop, the weight bar) and Help pages |
| `tutor.gd` | Teaching: the opening story card, the First Steps list, and a tip the first time each thing in the game comes up |
| `calling.gd` | The five callings (Sellsword, Emberkin, Lampwright, Nightwick, Ashbow): eight skills and an ultimate each, ranks and twists, six gifts that wake by level, the conditions they lay on foes, guard and parry, zones on the ground, the hound and the hawk |
| `boss.gd` | The lords: 20 named bosses for the dungeons, caves and crypts and 10 lords of the lands, with 14 attacks, three phases, called kin and a doom strike with safe spots |
| `assets/sprites.png` | The HD hero, companions and monsters from the browser game |
| `assets/dragon_hoarwing.png` | Hoarwing, drawn by SightForge (about 3.8 times the hero's height) |
| `assets/interior.png`, `interior.json`, `buildings.json` | Furniture, keepers, floors and walls drawn by SightForge, and each building's floor plan and door (made by `../world/interiors.py`) |

Files not in this folder:

- **SightForge runtime (`sf_*.gd`).** These are SightForge's own files. `../world/setup_godot.py` copies them in on the PC.
- **The world itself (`world/ashen_world/`).** This is built on the PC by `../world/continent.py` and `../world/build_world.py`.

## Building it (on the studio PC)

```
python continent.py sfws\gametools\maps\ashen_world 2048 7   # the continent: lands, cliffs, rivers, roads, places
python gen_world_art.py ; python gen_world_art2.py            # SightForge draws the ground, trees, rocks, buildings
python build_world.py                                          # kit + towns + SightForge map engine -> godot\world
python setup_godot.py                                          # project files + SightForge runtime + import
godot --path godot                                             # play
godot --path godot -- film <folder>                            # pictures of 13 places, prints ED_FILM {json}
godot --path godot -- film <folder> fight                      # pictures of 7 fights
godot --path godot -- film <folder> dragon                     # pictures of the Hoarwing fight, move by move
godot --path godot -- film <folder> inside                     # pictures inside the buildings
godot --path godot -- film <folder> play                       # gold, shops, bounties, chests, elites, shrines, travel, saving
godot --path godot -- film <folder> deep                       # the harder dungeons: dread door, traps, ambush, key, phases
godot --path godot -- film <folder> base                       # your land: plots, the build menu, the buildings in use
godot --path godot -- film <folder> loot                       # gear drops, the bag, the market
```

## Things to do

- **Gold.** Every foe drops coins; they fly to you. Elites and bosses drop more.
- **Potions.** Press H to heal 45%. You carry up to five. Buy them at inns and chapels, or find them on foes and in chests.
- **The smith** makes your blade better (+15% damage a step) and your armour better (+12 health and less harm a step).
- **Bounties** from the innkeeper: hunt so many of a foe, find a place, slay a named elite, or face the dragon. A bounty pays the moment it is done. The tracker sits under the map, and an arrow points to the nearest one.
- **Treasure chests** at lairs, landmarks, castles, dungeons and crypts. Walk into one to open it.
- **Shrines** give +5 health for good. **Beacons** light as you pass; you rise at the nearest lit one, and you can travel to it.
- **The journal** (Tab) counts bounties, places, shrines, beacons, chests and dragons.
- **Saving** is automatic: every minute, at every door, after bounties and level-ups, and when you quit.

## Mounts (2026-12-11): `mounts.gd`
Seven beasts to ride: Hazel the chestnut mare (350 gold), Boulder the hill ram (600; charges a third harder), Mistral the
grey courser (900; the fastest), Ashfang the dire wolf (1600; charges half again as hard, needs level 20), Skitter the cave
strider (800; water, bog and snow do not slow it), Lantern the shell beetle (700; armoured, never unseated, glows at
night) and the Moonstag (not sold: a Lumenhollow quest; it mends its rider on the road).

- **X** whistles for the mount and you are in the saddle; **X** again and you are down, and the beast waits where you left
  it for a while. A mount will not go into rooms or dungeons.
- **Attack in the saddle is a charge**: it needs a run-up, then throws what is in its path. A skill, a heavy blow, the guard
  or a dash puts you back on your feet. A blow that lands throws you off and the beast bolts for a few seconds.
- **Stables**: every innkeeper's menu ("The inn's stable"), and Jessa at the Glowstable in Lumenhollow, who also sells the
  two cave beasts. O (party), then "Mounts ...", chooses which one answers the whistle.
- Saved under `"mounts"`. Pictures: `assets/under.png` (`m_*`); how high the rider sits is `mounts.SEAT`.
- **Film**: `lum_run.ps1 -Modes ride` (each beast under the saddle, a charge, the beast left waiting, the pages).

## Pits in the floor (2026-12-10): `dungeon.gd` (`_chasms`, `_chasm_step`)
In about four big rooms of ten a dungeon has a pit, two or three tiles wide, always with a way round. Walk into it and you
fall: a sixth of your health, and you climb out where you last stood. **A dash carries you over.** Foes walk round pits,
but a blow that throws a foe (a heavy blow, a mount's charge, a blast) slides it in: a plain foe is gone, an elite loses two
fifths of its health and crawls out stunned. Lords and flying things do not fall. The Ember Pit arena has none.
**Film**: `lum_run.ps1 -Modes chasm`.

## Lumenhollow, the City Below (2026-12-11): `deepcity.gd`, `lumen.gd`
A city in a great cavern under the mountain, lit by its own lake, crystals and giant mushrooms; never quite dark, bluer at
night. Like Solmere it is its own map (112 x 84 tiles), so the world and old saves are untouched.

- **Checks** (2026-12-11): `tools/cloud_tests/` holds headless scripts for its houses, rent, all twelve quests, companions, save/load, the Lift and a walk to every door; the film mode `lumcheck` (main.gd) runs the same inside the real game.

- **Getting there and back**: any pier's menu has a line "Lumenhollow, the City Below" (a river barge, 40 gold; it only
  shows when `assets/under.png` is there). Ferryman Noll at the dock takes you back to any port. Once Garrow's quest is
  done the Great Lift also goes up.
- **The map** (`deepcity.gd`, extends `city.gd`): the dock and Hollow Way up to **Lantern Square** (font: half your health
  and Ember once a day; the Founder's statue; stalls), the **Mirrormere** (a glowing lake with a causeway to the island
  Shrine of the First Lamp, rowing boats, lily pads, a boathouse and a restaurant on the shore), **Glowcap Park** (pond,
  gazebo), the **Cap Gardens**, the **Glimmerwood** (a forest of glowing trees with paths to an old glade), a stream with
  plank bridges down to the river, Crystal Row, Lamp Row, Lampwick Lane, Low Street and the Great Lift's yard.
- **Buildings you can enter** (`lumen.HOUSES`): the Capstool Inn (tea room, rooms), the **Mirrormere Table** (Chef
  Tibalt: four dishes that give a lasting boon) and the **Slurping Eel** noodle bar, the Reeve's Counting House (and
  vault), the Deepwatch Keep (guard hall, armoury, Captain's office), Lume & Daughters the glasswrights (gems for
  sockets), the Shrine, the Undermarket, the Glowstable, the Steamwell Baths, Echo Hall, the Star Well, the Lamphall,
  ordinary homes, and the five houses for sale.
- **Houses to buy** (`lumen.ESTATES`): Mosslight Cottage 600 gold (lets for 28 a day), Violet Cap Cottage 900 (40), the
  Slate House 1400 (62), the Stalagmite House 1900 (85), Mirrormere Manor 4200 (190). A board stands by each door; **Reeve
  Pell** at the Counting House sells them. A house can be your **home** (your own bed, free, and you wake rested; one home
  at a time), **let** to a tenant (rent every dawn; the Reeve holds up to 7 days of it until you collect), or left empty.
  **Furnishing** (three steps, 12% of the price each) fills the rooms with more furniture and raises the rent a quarter
  each step. A house sells back for 60%. Signs over the doors change ("for sale", "your home", "let").
- **People** (`lumen.NPCS`, 21 named): Captain Ysolde, Reeve Pell, Master Orla, Warden Fern, Vesper of the First Lamp, Chef
  Tibalt, Hobb the noodle-man, Madam Sorrel, Lampmother Enna, Jessa of the Glowstable, Lyra the glass-bard, Old Tubb, Old
  Wick the fisher, Garrow the liftman, Ferryman Noll, Moth (a child counting lanterns), Dunmore the tinker, Foreman
  Dagna, and three **companions to win**: Brannoch Deepdelve (an old Deepwatch soldier, in the Slurping Eel), Sela
  Windglass (a dancer, in Echo Hall) and Corvin Ashlock (a deserter, upstairs at the Capstool).
- **Soldiers**: the **Deepwatch** in teal armour patrol the Row, the Way, the Shore, Low Street and the Square **in pairs**
  (one at the other's shoulder), stand sentry at the Lamphall, Keep, Lift, dock and causeway; lone **Deepscouts** walk the
  parks and the east road.
- **Quests** (12, `lumen.QUESTS`): The Pale Pike, Three Rare Caps, The Moonstag (a mount), The Missing Ledger, The Deep
  Oath, The Twelfth Note, Every Lantern in the City, The Star Well, Four Hundred Fathoms, A Deserter's Debt, A Roof for
  Dunmore, and Lantern-Bearer of Lumenhollow. **Factions** (3): the Deepwatch, the Glasswrights, the Mosswardens, each
  with missions, four ranks and a lasting gift per rank.
- **Pictures**: SightForge drew them on the PC (`world/gen_under_art.py`), the chosen ones were packed
  (`world/under_pack.py`, `under_picks.json`) and `tools/sightforge/city/cut_under.py` cuts them into `assets/under.png`
  + `under.json` (103 pictures: 26 buildings, street and park furniture, glowing trees, 20 people, 7 mounts, ground) and
  adds the three companions to `assets/sprites.png`.
- **Film**: `lum_run.ps1 -Modes lumen` (the barge, streets by day and night, lake, parks, rooms, people, the houses'
  pages). The PC sync copies only scripts; `lum_run.ps1` also copies `under.png/json` and `sprites.png/json`.

## Controls

| Action | Keyboard / mouse | Gamepad |
|---|---|---|
| Walk | WASD or arrow keys | Left stick |
| Run | Shift | RB |
| Dash | Space | A |
| Attack (3-hit combo) | Left click or J | X |
| Heavy blow (hold to charge) | Right click or K | Y |
| The calling's four skills | Q, E, R, F | LB, LT, B, RT |
| The ultimate (when the Sun meter is full) | C | Right stick click |
| Guard / parry | G | Left stick click |
| Skills page | N | (from the Hero page: LB / RB) |
| Aim | Mouse | Right stick |
| Zoom | Mouse wheel or +/- | |
| Map | M | |
| Lantern | L | |
| Mount / dismount | X | On a phone: the "Ride / Down" button above the potion (shown once you own a mount) |
| Use / talk (inside) | E or left click | X |
| Healing potion | H | D-pad up |
| Bag | I or B | D-pad right |
| Hero page (level points) | P | |
| Help pages | F1 | |
| Journal | Tab | Back |
| Travel | T | D-pad down |
| Menus | W/S or arrows, E to take, Esc to leave, or click | D-pad, A, B |
| Skip time | F4 | |
| Info | F3 | |

## Carry weight (2026-12-09)

Gear has weight (weapon 4, armour 6, charm 1, heavier for maces, glaives and plate; a potion is half). The limit is 60 + 10 for each point in **Pack** + 1 for each point in Might. When the pack is full, a new find is sold where it falls. Pack is the fifth stat on the Hero page.

## New games (2026-12-09)

A new game starts alone: Pip waits in the tavern at Wick's End. The Emberdeep's boss is the Gloam Warden (it used to be whichever boss the dungeon rolled, though the story said "the Warden fell"). Design notes for classes and more action are in `../design/classes_and_action.md`.

## Bosses (2026-12-10)

- Every dungeon, cave and crypt has its own named lord in the last hall (`boss.gd`, `DEEP`). Each has its own set of attacks and changes at 66% and 33% health: it roars, speeds up, calls its kin and brings out new attacks. Its level is the place's level + 2, or yours if you are higher.
- Each of the ten lands has a lord (`LORDS`) that keeps the last lair of that land. It comes out when you come near ("DOMAIN OF ..."), heals if you run, and once slain stays slain. The journal counts them: lords of the lands n / 10.
- Every attack shows its mark on the ground first. Blue rings during a doom strike are the safe places to stand.
- Film check: `--film ... lord` shows three land lords; `dungeon` shows two deep lords.

## Callings (2026-12-10)

Sir chose five callings as hard classes. A hero is one of them for good (a priest will unmake it for gold).

- **Choosing.** A new game asks once the opening card is read. A save from before the callings is asked the first
  time it is loaded, and gets a skill point for every level it already has.
- **Skills page (N).** Eight skills and an ultimate. One skill point a level. Enter learns a skill or ranks it up
  (five ranks, 12% stronger each; rank 5 is ready a fifth sooner). At rank 3 a skill takes one of two twists.
  Q, E, R, F on the page put the skill on that key. The ultimate is always on C.
- **Gifts.** Six passives per calling wake by themselves at levels 3, 6, 10, 15, 20 and 25.
- **Weapons.** The Emberkin carries a lantern-staff and throws embers with the attack button; the Ashbow shoots
  arrows; the Lampwright swings a mace; the Nightwick a dagger; the Sellsword whatever the loot gives. Gear stats
  count for every calling.
- **Guard (G).** Held for a moment: blows hurt far less. Pressed just as a blow lands it is a parry: no harm, the foe
  staggered, the next blow a sure critical.
- **Finisher.** Attack a foe whose guard is broken and the blow is a finisher.
- **Perfect dodge.** Dash through a blow at the last moment: time slows for a breath and the next blow is a sure
  critical.
- **Conditions.** Bleed, poison, burn, slow, chill (twice is frozen; a heavy blow shatters), stun, root, weak,
  blind, mark. Shown as small pips over a foe's bar. Bosses cannot be stunned, rooted or frozen.

Checks: `film calling` takes seven pictures (the choice, the Skills page, one skill of each calling). The save
gains a `calling` entry; older saves load as before.

## Foes with a job (2026-12-10)

Nine new kinds in `critter.gd` (`KINDS`), each wearing an older foe's picture, tinted and sized (`look`, `tint`, `size`), with its name shown while it fights:

| kind | name | what it does | how to beat it |
|---|---|---|---|
| `bulwark` | Shieldbearer | a shield turns blows from the front | strike from behind, or a heavy blow knocks the shield aside |
| `bowman` | Bone Archer | a fast arrow down a painted line | step off the line |
| `sapper` | Ash Sapper | lobs a bomb onto a painted circle; it harms its own kin too | leave the circle; lure its friends into it |
| `charger` | Dire Wolf | runs down a painted lane | sidestep: a wall dazes it |
| `mender` | Gloam Mender | heals the worst hurt ally | kill it first; any blow stops the healing |
| `caller` | Gravecaller | calls the dead while it lives | kill it first |
| `brood` | Broodmother | three spiderlings crawl out when it dies | keep room to swing |
| `mimic` | Mimic | sits as a chest (no glow) until you come near | always pays out like an elite |

Where: one outdoor spawn spot in five (`main.special_for`, by land), most dungeon rooms, a mimic in about a third of dungeons.
Marked foes: now and then an outdoor foe is an elite of its kind with an affix and a name (`main.mark_elite`); it always drops gear, and they move with the days.
Film: `--film <dir> foes`.

## The Ember Pit (2026-12-10)

Endless waves, for gold, xp and gear. Open the travel menu (T) outdoors: the first line is always the Ember Pit. It is a `dungeon.gd` variant (`pit = true`): one entrance room and one hall.
Step into the hall to call a wave; between waves there are six seconds to drink, or leave by the steps (you come back up where you went down).
Waves grow (3 foes up to 9, levels rise every third wave), draw their foes from every land in turn, and one in three is a foe with a job; every fifth wave an elite with affixes leads, every tenth a chief.
`play.pit_wave_done` pays each wave, drops gear every fifth, and keeps `pit_best` in the save. Film: `--film <dir> pit`.

## Between fights (2026-12-10): `forage.gd`

- Gathering: herb patches and ore veins all over the world (one chance per 9x9 tiles, the same spots each day; picked ones return at dawn). Walk over one to take it. Beasts leave hides, the dead and the cults leave ash, elites carry ore.
- Camp (Y, outdoors, no foe on you): brew a potion (3 herbs), hone the blade (2 ore, +25% damage 5 min), cook a stew (2 hides + 1 herb, health returns for 5 min), draw an ash ward (3 ash, a fifth less harm 5 min).
- Treasure maps: a foe now and then carries one (elites often). The line under the clock gives distance and direction; an X marks the spot; walking onto it pays gold, xp and two pieces of gear. One map at a time.
- Saved under `"forage"` in the save. Tips: `forage`, `tmap`, `pit` in `tutor.gd`.

## Sound (2026-12-10): `sfx.gd`

The game had no sound at all. `sfx.gd` builds sixteen short sounds from sines and filtered noise when the game
starts (no sound files, nothing to license) and plays them through a pool of ten players:

| sound | when |
|---|---|
| swing, cast, dash | a blow begins, a skill begins, a dash |
| hit, crit | a blow lands (an ally's is quieter) |
| hurt, parry | the hero is hit; a parry (and, higher, a perfect dodge) |
| kill, gong | a foe falls; a lord falls, a banner shows |
| boom | a bomb, a blast (`combat.explode`) |
| coin, pickup, potion, level, menu, warn | gold, loot and herbs, a real heal, a level, a menu opens, an elite winds up |

`combat.sfx(name, pitch, db)` is the one call. **F2** turns sound off and on; the choice is kept in the save.
The sounds were checked by their numbers (length, loudness, pitch), not by ear.

## Title screen and save pages (title.gd)

Claude, 2026-12-10. The game now opens on a title: EMBERDEEP, and three pages. Each page is a save of its own.

| Page | File (in the game's user folder) |
|---|---|
| I | `emberdeep_save.json` - the save there has always been; nothing was moved or renamed |
| II | `emberdeep_save_2.json` |
| III | `emberdeep_save_3.json` |

A written page shows the level and calling, the day, gold, foes felled and when it was last played; an empty one
starts a new journey. The cursor starts on the page last played (`emberdeep_slot.txt`).
**W/S or the arrows** choose, **Enter / Space / J** plays, **Delete** erases (it asks first; Delete again erases, any
other key keeps), **Esc** quits. Mouse and touch: tap a page to choose it, tap it again to play; "erase" is at the
right of a written page and brings up Erase / Keep buttons. A pad: up/down, A plays, X erases.
Erasing renames the file to `<file>.erased` (one copy kept) instead of destroying it, so a slip can be undone by
renaming it back. A file that cannot be read shows as a damaged page and will not start until erased.
main.gd waits for the page before it builds the world, and hands play.gd that page's file.

Checked: a test with a display (title_test: 29 checks - the three files, reading a written, an empty and a damaged
page, the cursor, keys, the question and both answers, the set-aside file still holding the save, taps for choose /
erase / keep / play, the page last played remembered, nothing choosable or erasable while a film looks), six
pictures looked at; on the PC `film title` (the real title with the real page I, read only) and `film boot` (the
title lets go by itself and the world is built after it).
Not checked: a real key press on the PC's title, and a game played on page II or III - films keep to their own save
file, so the line that hands play.gd the chosen page's file has only been read, not run.

## Levers (hazard.gd kind "lever", dungeon.gd)

Claude, 2026-12-10. In three of four dungeon rooms that have spike plates or flame vents there is now an iron
lever in the floor (its knob glows amber). Strike it and every trap in that room fires at once for 1.2 seconds:
foes standing on them lose 30% of their health (elites and chiefs 12%, bosses 5%) and are stunned for 1.2 s; the
hero is bitten too if they stand on one. Then the room's traps lie still for 8 seconds - a safe way across - and
the lever winds back after 14 (a thin ring closes round its knob). A blast does not throw it; a blow or a bolt does.
A tip explains it the first time one is near.

Checked: the harness (`lever`: a blast leaves it, a blow throws it once, a second blow while it winds back does
nothing, after 14 s it can be thrown again; pictures looked at), the parse check, the fight regression.
On the PC: `film deep` (ten pictures, no script errors); its lever shot, in the real Rat Warrens, shows the lever
thrown, "THE TRAPS SLAM - 1 caught", the room's flame vent firing and the rat on it struck and stunned.
Not checked: a lever thrown by hand in play, and the eight quiet seconds walked across.

## Joint moves (joint.gd)

Claude, 2026-12-10. Call "Together!" (Z). While it rings (6 s), the first heavy blow of yours that lands (K, or any
blow that pushes as hard) sets off one joint move with each companion at your side. What they do follows how they
fight (society.gd's role):

| Role | Who | Move | What it does |
|---|---|---|---|
| melee | Pip, Briar | Boost | they leap in on your blow: 1.6 of a blow to all within 95 px, stunned 1 s |
| healer | Ione | Lit blade | mends 12% now; for 8 s every blow of yours burns and mends 1.5% |
| archer | Kestrel | Volley | five arrows into what you struck (0.6 of a blow each) |
| tank | Tova | Shield wall | for 5 s you take 60% less harm; foes within 220 px are weakened |
| fast | Ashka | Twin strike | two cuts of 0.9 through your target; it bleeds 4 s |
| hex | Old Nan | Hex | what you struck and all within 200 px take 30% more harm for 8 s |

One set per rally (the rally's own 25 s wait is the wait). The words on the screen name the moves your companions
would make when you call the rally; the journal counts them; the Help page and the orders tip explain it.
combat.gd asks joint.gd on every blow of the hero's (`on_hit`) and for the hero's harm (`harm_mult`).

Checked: the harness, one run per role (`j_melee` ... `j_hex`): no script errors; the move fires once on the heavy
blow and not again on a second heavy in the same rally; the numbers read back (all four knights stunned and harmed
by the Boost; burn on every later blow with the blade lit; the volley's harm; harm x0.4 and "weak" on all four for
five seconds; bleed on the target and the companion beyond it; "mark" on all four); a picture of each looked at.
Not checked in the harness: the mending (its hero is held at full health).

## Music (music.gd)

Claude, 2026-12-10. Five loops, made in code the same way as the sounds (no files, nothing to license), each
written as a short list of notes and built once on a worker thread the first time it is wanted (about a third
of a second each on the test machine):

| Loop | When | What it is |
|---|---|---|
| day | the open land by day | a slow pad (Dm Dm F C) and a harp, 66 beats a minute, 14.5 s |
| night | the open land by night | a low D and A drone and a far bell, 19 s |
| town | in or beside a town, castle or port, and under any roof | a lute in three-time (F C Dm Bb) with a small tune, 15 s |
| dungeon | down any dungeon, crypt, cave or the Pit | a drone with an E flat that should not be there, drips, a far thud, 16 s |
| battle | two foes on you, or one boss or chief, within 520 px | a drum on every beat, a running bass, stabs (Dm F Bb C A), 132 beats a minute, 7 s |

One loop fades into the next over two seconds; the battle loop holds five seconds after the last foe lets go, so
it does not flicker. **F5** turns the music off and on (kept in the save as "music"); **F2** still silences
everything. Nothing is built or played while a film is shot, except `film music` (four shots: town, day, night,
battle; the loop's name and loudness are written top left).

Checked: a headless test (every loop's length, loudness, that it is not clipped and that its loop point is no
bigger a step than any inside it; the mood picker for day, night, town, dungeon, one foe, two foes, a boss, a far
boss, the hero down, the hold after a fight; both off switches; the loop built off the main thread, the fade up,
the cross-fade, the fade out), and the notes of each loop read back from the rendered wave (the battle loop bar
by bar) match what was written. On the PC, `film music` (sound driver off, so nothing came from the speakers): no
script errors, and the four pictures show town, day, night and battle each built, playing and fading up where they
should.
Not checked: **nobody has heard it.** It was made and checked by numbers only, so whether it is pleasant, and
whether -17 dB sits right under the sounds, is for a listener to say.
On a phone (no F keys) both switches are one line of the camp menu ("Sound: on   Music: on": all on, music off, all off); and the touch
controls' top row gained Camp, Order and Rally (what Y, U and Z do on the keys), so the camp, the anvil, gems,
fishing, orders, the rally and joint moves can be reached by thumb.

## Ember casks (2026-12-10): `hazard.gd`

A cask of ember stands in six dungeon rooms of ten (one, or two or three side by side), and three stand in the
Ember Pit's hall each wave. A blow, a bolt or any blast lights it; the ground shows the reach for half a second;
then it bursts: half the life of each plain foe in reach (22% of an elite's, 8% of a lord's), a short stun, and
22% of the hero's life if they stay. One cask lights the next; a sapper's bomb lights them too.
`combat.props` holds the casks; `combat.hit_arc` and `combat.explode` find them there.

## The anvil (2026-12-10): in `forage.gd`

Camp (Y) has an anvil. Ore **tempers** a worn piece from +1 to +5 (3, 5, 7, 9, 11 ore; every power it has grows
8% a step, and the name shows it: "Keen Sword +2"). Ore and ash **reforge** a Magic, Rare or Epic piece: its
lesser powers are rolled anew, its main power stays. Pieces in the bag **break down** into ore (1 for a Common,
+2 a rarity; the bag's own menu offers it too, and one line breaks every Common piece at once).
A tempered piece keeps its untempered powers under `base` and its step under `plus`; both go through the save.

## The sky (2026-12-10): `weather.gd`

Outdoors the weather changes every few minutes (it fades in and out over six seconds; the clock line names it):

| sky | what it does |
|---|---|
| rain | foes see a quarter less far; a herb patch gives one herb more |
| ashfall | Ember comes back by itself (1.5 a second) |
| fog | foes see barely half as far |
| storm | rain, and lightning every 5 to 8 seconds: a circle on the ground for a second, then the bolt - 30% of a plain foe's life (12% elite, 5% lord) and a stun, 15% of the hero's; it falls on a foe in the fight as often as not, and it lights ember casks |

Indoors and underground there is none. `combat.sight_mul` is what the foes read. `play.weather.set_now("storm")`
sets it at once (the film and the tests use it). It is not kept in the save: a session opens under a clear sky.

## Ranks and wagers in the Pit (2026-12-10)

The travel menu's first line now opens a small menu before the steps down: go, or go **on a wager** (40 gold a
level, paid at once): a safe one (a wave well under your best, pays 1.5x) or a bold one (beat your best by one,
pays 3x). The wave must be beaten on that descent; climb out or fall first and the stake is gone.
Waves 5, 10, 15, 20 and 30 each give a **rank** once (Ember Initiate ... Legend of the Pit): a Rare, Epic or
Legendary piece and a purse. `play.pit_rank` is kept in the save (`pitrank`); a wager is not.

## Orders for companions (2026-12-10)

**U** gives those who walk with you the next order (it is kept in the save):

| order | what they do |
|---|---|
| free | each picks the foe nearest the hero (as before) |
| on my mark | all strike the foe the hero struck last (`combat.focus`) |
| stay by me | only foes within 120 px of the hero |
| hold | they do not fight; a healer still mends |

**Z** calls "Together!": for six seconds companions strike twice as fast and twice as hard (once every 25 seconds).
`combat.party_order`, `combat.rally_t`; `follower.gd` reads both.

## A lord walks the land (2026-12-10): `roamer.gd`

Once a day, by daylight, out in the wild and from level 4, a **named lord sets out** 20 to 30 tiles from the hero
and walks (it keeps clear of settlements and turns at what it cannot cross). A line under the clock names it and
tells how far and which way. Within nine tiles it stands there in the flesh: six times the life of its kind,
Ironclad and one more mark, a name and a bar. Leave it and it becomes a rumour again, wounds and all; after six
minutes unseen it is gone until tomorrow. Felled, it pays a purse, two pieces of gear (one at least Rare), 4 ore
and xp. `play.lords_felled` and `play.lord_day` go in the save as `roamed` and `roamday` (`lords` was taken: the
lair lords). The film mode `roamer` shows the rumour and the lord.

Checked on the PC (film `roamer`, 3 pictures, no script errors): the rumour line under the clock and the banner
show; the lord appears with its name and a boss bar and fights. Not exercised: felling it (the reward), the
once-a-day timer, and its walking away when left behind. The film asked for the lord twice and so showed two;
`film()` now clears the first (that fix is parse-checked only).

## Hunts by tracks (2026-12-10): `hunt.gd`

Out in the wild (never within ten tiles of a town, level 2 and up, every 2.5 to 4 minutes of walking) the tracks of
a great beast turn up 7 to 11 tiles off: a churned patch with a pale ring, and a green line under the clock
("Tracks: 9 tiles, to the north"). Step on it: a trail of prints leads to the next sign, three signs in all, each
leg to be walked in 80 seconds (the prints fade as the clock runs; `COLD`). At the end the beast lies asleep
(`set_process(false)`, meta `asleep`: the town watch leaves it be). Strike it before it wakes (it wakes when the
hero has stood within 150 px for 1.4 s) and the blow is an AMBUSH: three times the harm and a 1.5 s stun. The beast
is the land's own (wolf -> dire wolf, spider -> broodmother, rat -> rat king, bat -> gargoyle, werewolf), 3.5 times
the health, Hulking, with a name and a bar. Felled: gold, xp, 3 hides, a piece of gear (Rare odds and better from
the third hunt), and the hunter's rank in the journal (Tracker 1, Stalker 3, Beastslayer 6, Master of the Hunt 10).
`play.hunts` is saved as `hunts`. Film mode `hunt` (4 shots).

Checked on the PC (film `hunt`, no script errors, pictures looked at): the sign and its line, the "FRESH TRACKS"
banner, the next sign, the beast with its bar, and the hero's ambush ("AMBUSH! 30", stunned). In the first film the
prints between signs were too faint and a town guard woke the beast; both changed after. Not exercised: a whole hunt
walked from first sign to kill, the trail going cold, the reward.

## Night sieges (2026-12-10): `siege.gd`

`people.gd` already lets two or three of the night's kin wander in. A siege is announced: when the hero is in or by
a town after dark (level 3 and up, at most one roll a night, 60%), "THE BELLS RING". Three waves (5, 7 and 9 foes of
the land's night kinds, one of them a foe with a job) come in at one gate, or at the town's edge where it has no
gates, and walk for the square; the last wave brings a named captain with a bar. A line at the top counts the wave
and who is left, and an arrow points at the nearest raider off the screen. Break all three: gold from the town's
purse (100 + 40 a level), xp, a piece of gear, full flasks, 12 renown. Walk 45 tiles away, fall, or let dawn come
and the raiders leave; only the reward is lost. A wave that drags past 150 seconds counts as beaten. `play.sieges`
is saved as `sieges`. Film mode `siege` (3 shots).

Checked on the PC (film `siege`, no script errors, pictures looked at): the bells banner and the top line, a wave
in the streets with the watch meeting it, the captain's wave with its banner. Not exercised: a siege won (the
reward), the night roll, leaving or dawn ending it.

## Sockets and gems (2026-12-10): `gems.gd`

A piece has sockets by rarity: Common 0, Magic 0 or 1, Rare 1, Epic 1 or 2, Legendary 2 (`it["sock"]`, fixed at
its making; gear from an older save gets its count from the piece itself). Gems fall from bosses and chiefs
(always), elites (1 in 4) and anything else (1 in 50): seven kinds, one for each power (Cinder Ruby damage, Gloam
Amethyst crit damage, Lantern Topaz crit, Hearth Garnet health, Warden's Jet less harm, Ash Opal Ember, Fool's
Citrine gold), three grades (Chipped, Clear, Flawless; better grades from level 8 and 18). At camp's anvil (Y, the
"Gems" line): set a gem in a worn piece, prise the gems out whole for 1 ore each, fuse three of a kind into one of
the next grade. A piece that is sold, dropped or broken down gives its gems back. `loot.total()` adds the gems to
the piece's powers and `loot.label()` shows them short ("{Ruby +3%, 1 free}"). Saved as `gems` (the loose ones)
and in each piece (`gems`, `sock`).

Checked headless (`gems_test.gd` in the scratch project): socket counts by rarity, set / refuse when full or none
held, powers and health follow, tempering keeps them, a save and load keeps them, fuse, prise (ore cost), a sold
piece returns its gem, drop rates (300 bosses: 300 gems; 2000 plain foes: 49).

Checked on the PC (film `forage`, shots 5 and 6, no script errors): the Gems page at the anvil shows the worn
pieces, their sockets, "Set a gem", "Prise its gems out" and the Fuse line; long lines were cut at the box's edge,
so `play._draw_menu` now widens the box to its longest line (every menu gains from that).

## Fishing (2026-12-10): `fish.gd`

Make camp (Y) within five tiles of water and the camp offers "Cast a line". The float goes out; it may twitch (a
nibble: do nothing); when it plunges (a splash, a "!", a sound) strike with the attack key (J, E, Space, a click,
the phone's Attack). Too soon and the fish is gone; later than the bite's window (0.45 to 0.75 s by the fish) and
it has left. Walking, Esc, or being hurt pulls the line in. The catch (`CATCH`): Ash Minnow and Cinder Perch (1
fish), Lantern Carp (2), Saltgrave Pike (2, and the inns pay gold for it), an old lockbox (gold and a piece of
gear), and 2 casts in 100 the King of This Water (3 fish, xp, a gem). At night perch and carp are Gloam Eels; rain
brings the bite sooner. A stretch of water (12 x 12 tiles) gives five catches a day. Fish are a fifth thing in
`forage.mats`; at camp "Grill a fish" gives half your health back. The count and the heaviest fish are in the
journal and the save (`fish`).

Checked headless (`fish_test.gd` in the scratch project): no water / water near, a strike too soon, a bite left
alone, 400 casts landed (shares by kind as set; gold, lockboxes, gems and xp paid), five catches then the water
goes quiet until the next day, eels at night, a blow ends it, grilling heals, save and load.

Checked on the PC (film `fish`, 4 pictures, no script errors): the float on the water at Gallowsport with the line
to the hero's hand, the "NOW! strike (J)" prompt with the splash, "Lantern Carp, 3.4 lb, +2 fish for the fire", and
the camp's two new lines. The second `forage` film shows the Gems page and the bag with every line whole. Not
exercised by hand: the timing of a real key press against the bite.

## Braziers and Gloam shards (2026-12-10): `hazard.gd` (`kind`)

Two more things stand in dungeon rooms (four rooms in ten, `dungeon._casks`; the Pit keeps only casks):
  * a BRAZIER lights its corner. Strike it and it tips over the way the blow went: a lane of coals 170 px long that
    burns five seconds. Foes in it lose 3.5% of their life every half second (elites 1.8%, lords 0.8%); the hero
    3%. A blast knocks it over any way.
  * a GLOAM SHARD: strike it and it rings. Every foe within 130 px is stunned 2.5 s (the usual rules: elites half,
    lords only falter) and the hero's Ember rises by 25. It goes dull and rings again after 18 seconds.

Checked in the scratch harness (modes `brazier`, `shard`, 0 script errors, pictures looked at): the brazier
standing, the lane's warning, the fire, a rat 33 -> 17 and a skeleton 60 -> 42 in the lane, a knight beside it
unharmed, the hero unharmed out of it; the shard's ring, three foes stunned, "+25 Ember", dull, bright again after
18 s. Casks and a boss fight run as before. Not seen on the PC: where they stand in a real dungeon room.

## Solmere, the Sunlit City (2026-12-10): `city.gd`, `solmere.gd`, `pets.gd`
A bright, warm city over the sea, the opposite of the ashen realm. It is its own map (112 x 84 tiles, built far off the world
like rooms and dungeons), so the world and old saves are untouched.

- **Getting there and back**: any pier's menu has a first line "Solmere, the Sunlit City" (a fare; it only shows when
  `assets/city.png` is there). Captain Hale on Solmere's quay, or the gangway, sails back to any port. Saving in the city
  loads you back on its quay.
- **Streets** (`city.gd`): the quay and pier, Harbour Street, Market Street, High Street, the avenue, the Grand Plaza
  (fountain: a wish a day; the Lamplighter's statue; stalls; the Lodge's board), the palace court, the drill yard, the arena's
  gate, Garden Row under the north wall, the Sun Gate. Lamps and windows light at dusk. People walk about and turn to you.
- **Doors** open by walking up into them. Buildings with rooms (`solmere.HOUSES`): the Gilded Hearth inn (cellar with a dice
  table, common room with a stage, guest floor with four walled alcoves, the Sun Suite with a bath), the Sunguard barracks
  (mess hall, bunk room, commander's office), the Wayfarers' Lodge (hall, guildmaster's study), the Temple of Dawn, the
  Menagerie, the League's Counting House, the alchemist, the smith, the emporium, the bakery, the Palace, the Sun Beacon and
  ordinary homes. Stairs (E) go between floors. Rooms are furnished by recipe (`solmere.RECIPES`; `interior.gd` learned
  `"row"` placement, `"gap"`, the `i_divider` wall and `k:<npc>` keepers).
- **People** (`solmere.NPCS`, 19 named): Marigold and Bruno at the inn, Sergeant Maren, Commander Aldric and Recruit Tam,
  Guildmaster Wren and Mirelle the clerk, Pia of the Menagerie, Priestess Seren, Merchant Prince Odo, Captain Hale, Nettle,
  Fizz the juggler, Embersnap the alchemist, Varro the arena champion, Consul Aurelia, Old Rosa, Dart the courier, and a
  Veiled Guest who only comes by night.
- **Quests** (13, `solmere.QUESTS`): A Full Larder, Earn Your Stripes (the drill: hit a dummy, 12 seconds), The Lost Helm,
  The Sunlit Charter, The Runaway, Best Hider in Solmere, The Sunfire Flask, The Beacon's Keeper, The Champion's Record,
  A Letter by Night, The Late Shipment, A Verse for the Dead, and Champion of Solmere. They show in the journal (Tab).
- **Factions** (3): the Sunguard (Maren), the Gilded League (Odo), the Dawn Choir (Seren). Each gives missions that are
  done out in the realm, four ranks, and a lasting gift per rank (damage, prices, gold, less harm ...).
- **The guild**: the realm already had five guilds and three underworld ones (`society.gd`). Solmere adds the
  **Wayfarers' Lodge**: a job board of contracts with its own ranks, and an agent of each of the five guilds in its hall.
- **Pets** (`pets.gd`, 14): bought at the Menagerie or won from quests. One walks with you; each has a gift that is always
  on (damage, crits, experience, gold, less harm, a potion more, carry weight, light in the dark ...) and some do tricks in a
  fight. They bond as you fight beside them. O, then "Pets ...", chooses who walks with you and gives treats.
- **Pictures**: SightForge drew them on the PC (`world/gen_city_art.py`), the chosen ones were packed
  (`world/city_pack.py`), and `tools/sightforge/city/cut_city.py` cuts them into `assets/city.png` + `city.json`
  (107 pictures: buildings, street furniture, 20 people, 14 pets, ground, sunny floors).
- **Film**: `run_film.ps1 -Mode city` photographs the ship there, the streets by day and night, the rooms, the menus
  and a pet. The PC sync script copies only scripts: `assets/city.png` and `city.json` must be copied by hand as well.
- **Not built**: a second inn, and people do not yet walk in and out of buildings.
