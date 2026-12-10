# Emberdeep: classes, skills and more action

Claude, 2026-12-09. A brainstorm for Sir to pick from. It builds on section 4 of `open_world_brainstorm.md` (starting paths, skill families, weapon move sets) and on what the Godot game has today: one hero, five stats (Might, Vigor, Agility, Spirit, Pack), five skills (Cleave, Charge, Firebolt, Flame Wave, Sunflare), six weapon shapes that all swing the same way.

Nothing here is built yet. Section 7 is the order I would build it in.

---

## 1. The short version

1. **Five classes ("callings")**, picked at the hearth in Wick's End. Each has its own weapon style, eight skills, an ultimate and six passives. You may change calling later for gold, so nothing is locked for ever.
2. **Skill points**: one a level, separate from stat points. They unlock skills, rank them up, and at rank 3 each skill takes one of two **twists** that change how it works.
3. **A Skills page** beside Hero and Bag: pick four skills for Q E R F and one ultimate for C.
4. **The eight Sunshards become eight Rays**: each shard you win gives a power no class has. The story and your build grow together.
5. **More action**: block and parry, finishers on staggered foes, each weapon shape with its own combo, burning / chilled / shocked / bleeding / poisoned foes, monsters with shields, archers and bombers, an arena, night sieges on your land.
6. **Sound.** The game is silent today. Hits, steps, spells and music would change the feel more than any one feature.

---

## 2. The five callings

Each calling leans on two stats, but any stat still helps anyone. Level numbers are when a skill can first be bought.

### Sellsword (steel: Might and Vigor)
Sword, axe or greatblade. Stands in the middle of the fight and stays there.

| Lv | Skill | What it does | Twists at rank 3 |
|---|---|---|---|
| 1 | Cleave | The ring of steel you have now | **Bleeding edge** (cuts bleed) / **Wide arc** (bigger ring, more knockback) |
| 1 | Charge | The rush you have now | **Trample** (foes hit are stunned) / **Second wind** (heals for each foe hit) |
| 4 | Guard | Hold to block from the front. Let go the moment a blow lands: a **parry** that staggers | **Riposte** (parry strikes back) / **Bulwark** (blocks from every side) |
| 8 | Sunder | An overhead blow that breaks armour and guard bars in one hit | **Shockwave** (a line of cracked earth) / **Execute** (kills foes under 20% health) |
| 12 | War Cry | Foes near you are weakened; allies hit harder for 8 s | **Taunt** (foes turn on you) / **Rally** (also heals the party) |
| 16 | Whirlwind | Hold to spin and walk. Ember drains while you spin | **Pull** (drags foes in) / **Ember storm** (the spin burns) |
| 22 | Leap | Jump to a spot, land with a ring | **Crater** (leaves burning ground) / **Twice** (a second leap for free) |
| 28 | Iron Will | 6 s: nothing staggers you, damage taken is halved | **Thorns** (attackers are hurt) / **Fury** (you hit faster too) |
| Ultimate | Last Stand | When health reaches zero you fight on for 5 s; each kill gives health back |

Passives: more health per Vigor · Ember from being hit · third combo blow hits wider · heavy blows charge faster · potions heal more · less weight from armour.

### Emberkin (fire: Spirit)
Lantern-staff. Fragile, far-reaching, sets the screen on fire.

| Lv | Skill | What it does | Twists |
|---|---|---|---|
| 1 | Firebolt | The fireball you have now | **Split** (three bolts) / **Pierce** (flies through foes) |
| 1 | Flame Wave | The ring you have now | **Twin wave** (a second ring) / **Scorched earth** (ground burns for 4 s) |
| 4 | Blink | Vanish and appear a short way off, leaving a burst of flame | **Afterimage** (a decoy stays) / **Long step** (twice as far) |
| 8 | Pyre | Plant a burning brand: light, and a hazard foes will not cross | **Tall pyre** (fires bolts by itself) / **Three brands** |
| 12 | Meteor | Mark a circle; a falling ember lands a second later | **Shower** (five small ones) / **Molten** (a pool stays) |
| 16 | Ember Shield | A ring of sparks takes the next three hits and burns the attacker | **Burst** (explodes when it breaks) / **Feed** (hits taken give Ember) |
| 22 | Fire Wall | Draw a wall of flame in the way you face | **Ring** (a circle around you) / **Walking wall** (rolls forward) |
| 28 | Kindle | 8 s: every spell costs nothing and casts faster | **Overheat** (spells hit harder, you take a little damage) / **Share** (allies' weapons burn too) |
| Ultimate | Second Sun | A small sun hangs over the fight for 8 s, burning every foe in its light |

Passives: Ember comes back by itself · burning foes take more damage · kills explode · longer reach · Spirit also gives a little health · firebolt has a chance to be free.

### Lampwright (light: Vigor and Spirit)
Mace and shield, or a crystal lantern. Protects, heals, and is the best friend a companion ever had.

| Lv | Skill | What it does | Twists |
|---|---|---|---|
| 1 | Bell Toll | A ring of sound: stuns small foes, staggers big ones | **Deep bell** (longer stun) / **Echo** (rings twice) |
| 1 | Mend | Heal yourself and allies near you | **Slow glow** (heals over time, much more in all) / **Cleanse** (removes poison, chill, burn) |
| 4 | Shield Bash | A short rush with the shield; throws foes back | **Pin** (thrown foes hit walls for damage) / **Reflect** (sends arrows and bolts back) |
| 8 | Beam | Hold: a cone of light that burns Gloam things and reveals hidden ones | **Narrow** (longer, stronger) / **Blinding** (foes miss) |
| 12 | Ward Lamp | Set down a lamp: Gloam-spawn cannot enter its circle for 6 s | **Healing lamp** / **Searing lamp** |
| 16 | Oath | Pick an ally: half the harm they take comes to you, and you both hit harder | **Whole party** / **Vengeance** (when they are hit, you strike) |
| 22 | Hammer of Dawn | A thrown hammer of light that comes back | **Chain** (jumps between foes) / **Ground slam** (lands and bursts) |
| 28 | Sanctuary | 5 s: a circle where no one on your side can die | **Wide** / **Wrath** (foes inside burn) |
| Ultimate | Dawnbreak | Three seconds of full daylight: every foe on screen is stunned and burned, the party is healed |

Passives: block chance · companions take less harm · healing also gives Ember · shrines give double · less harm at night · a fallen companion rises once per fight.

### Nightwick (dusk: Agility)
Daggers or falchion. Fast, hidden, deadly from behind, dead if caught.

| Lv | Skill | What it does | Twists |
|---|---|---|---|
| 1 | Shadowstep | Appear behind the nearest foe; your next blow is a sure crit | **Chain step** (three foes) / **Smoke** (leaves a cloud that hides you) |
| 1 | Fan of Knives | A spray of blades in a cone | **Full circle** / **Venom** (poisons) |
| 4 | Snuff | Put out your own light: foes lose you for 4 s, your first hit from the dark does triple damage | **Long dark** / **Pickpocket** (hits steal gold) |
| 8 | Hamstring | A low cut: the foe is slowed and bleeds | **Cripple** (cannot attack for 2 s) / **Spread** (hits foes beside it) |
| 12 | Caltrops | Scatter spikes: foes crossing them are slowed and hurt | **Fire caltrops** / **Snare** (rooted) |
| 16 | Mark | Mark a foe: all harm to it is +40% for 8 s; if it dies the mark jumps | **Bounty** (marked kills drop more) / **Doom** (the mark bursts at the end) |
| 22 | Flurry | Six cuts in a second, moving through the foe | **Ten cuts** / **Each cut can crit apart** |
| 28 | Vanish | Leave the fight: foes forget you, health mends, cooldowns reset | **Ambush** (the next skill is free and doubled) / **Party vanish** |
| Ultimate | Eclipse | For 5 s every light goes out: you see foes, they do not see you, every hit is a crit |

Passives: crit chance · back-stab damage · dash has two charges · dodging at the last moment slows time for a breath · poison lasts longer · faster in the dark.

### Ashbow (range: Agility and Pack)
Bow or crossbow, with a hound at heel. Kills things before they arrive, and carries the most.

| Lv | Skill | What it does | Twists |
|---|---|---|---|
| 1 | Aimed Shot | Hold to draw; the longer the draw, the harder and further it flies | **Pierce** / **Pin** (nails the foe to the spot) |
| 1 | Volley | Five arrows in a fan | **Rain** (falls on a circle) / **Ricochet** |
| 4 | Roll Shot | Dash, and shoot as you come out of it | **Twice** / **Smoke roll** |
| 8 | Snare Trap | Set a trap: the first foe is rooted | **Bear trap** (big damage) / **Three traps** |
| 12 | Hound | Call an ash-hound that fights for 20 s | **Pack** (two smaller ones) / **Guard dog** (stays by you and knocks foes back) |
| 16 | Fire Arrow | Your next five shots burn and burst | **Frost arrows** (chill, then freeze) / **Storm arrows** (chain lightning) |
| 22 | Hawk | A hawk marks every foe on screen and harries the strongest | **Dive** (heavy strike) / **Scout** (shows chests and secrets on the map) |
| 28 | Barrage | Plant your feet: 3 s of shots as fast as you can press | **Walking barrage** / **Explosive tips** |
| Ultimate | Storm of Ash | Arrows fall across the whole screen for 4 s |

Passives: more damage the further the foe · more carry weight · arrows come back from the dead · the hound heals from your kills · faster on roads · traps arm at once.

**A sixth later, if you want a dark one: the Gravecaller**, who raises ash-shades of the foes just killed. Good fun, heaviest to build, so I would keep it for after the first five.

---

## 3. How it fits the game you have

- **Picking**: a new game picks a calling on the opening card (with a picture of each and a five-second film of its two starting skills). An old save, like yours at level 17, is asked once at the next hearth and gets its 16 skill points to spend at once.
- **Skill points**: 1 a level, +1 from each story boss. Buying a skill costs 1; ranks 2–5 cost 1 each (+12% a rank, shorter cooldown at 5). Rank 3 opens the twist choice. About 50 points by the end against roughly 75 to buy everything in one calling, so builds differ.
- **Skills page** (a fourth tab, key K): the calling's skills as a small tree, unlock level shown on locked ones, drag or press 1–4 to put a skill on Q E R F, one ultimate on C.
- **Stat points stay** as they are (3 a level).
- **Changing calling**: at any hearth for gold (cheap before level 10). Skill points come back. Gear stays.
- **Cross-class**: at level 20 you may take **one** skill from another calling. That one slot makes a lot of odd builds.
- **The eight Rays** (from the Sunshards, the same for every class):
  1. Hearth: potions also heal the party.
  2. Bell: every fifth hit rings, stunning the foe.
  3. Tide: dashing through a foe chills it.
  4. Forge: your weapon never dulls and heavy blows burn.
  5. Glass: a perfect dodge leaves a mirror image that fights for 3 s.
  6. Thorn: foes that hit you bleed.
  7. Pearl: once a day, falling does not kill you.
  8. Storm: the ultimate charges twice as fast.
- **Gear ties in**: staffs and bows as new weapon shapes; legendary pieces that change one skill ("Firebolt splits again", "Cleave pulls foes in"); class sets of three pieces.

---

## 4. Fighting that asks more of the player

1. **Block and parry** (K tapped at the right moment, or the Guard skill). A parry staggers the attacker and gives Ember. Bosses get a few blows that must be parried or dodged, shown by colour: red ring = dodge it, white flash = parry it.
2. **Stagger and finishers.** Guard bars exist already. When one breaks, the foe kneels and glows: press attack beside it for a finisher: big damage, a short close-up, a little health back.
3. **Each weapon shape with its own combo.** Today all six swing alike. Sword: 3 quick. Axe: 2 heavy chops and an overhead. Mace: 2 slow blows that stun. Glaive: long thrusts, sweeps at the end. Falchion: 4 fast cuts that bleed. Warpick: armour-breaker. Then staff and bow.
4. **Last-moment dodge.** Dash through a blow in its final instant and time slows for half a second, and your next hit is a crit.
5. **Conditions that work together.** Burning (damage over time), chilled (slow, then frozen), shocked (jumps to others), bleeding (worse when moving), poisoned (no healing). Oil on the ground burns; water conducts; frozen foes shatter under a heavy blow.
6. **Things in the room.** Braziers to kick over, barrels that burst, hanging lamps to cut down, pits to knock foes into, levers that drop gates.
7. **Juice.** A short slow-motion on the last kill of a fight, a bigger shake on crits, bodies that fly back and fade, coins that pop, a counter for hits in a row with a small reward for keeping it up.

---

## 5. Foes worth fighting

- **New kinds of trouble**: shield-bearers (must be broken or flanked), archers and bomb-throwers (make you move), chargers (dodge and they hit the wall, stunned), healers and summoners (kill them first), burrowers, foes that split in two, mimic chests.
- **Elite marks**: an elite rolls one or two marks: Burning (leaves fire), Swift, Shielded, Vampiric, Splitting, Storm-touched. The name shows it. More marks at night and in dread dungeons.
- **Bosses with phases**: at two-thirds and one-third health the fight changes: the Warden puts out the lights; the Rat King calls the nest; a dragon takes off and strafes.
- **World bosses** that walk the map on set days, seen on the map from afar, with their own loot.
- **Hunts**: track a named beast by its signs (prints, kills, scorch marks) to its lair.
- **The arena in Last Bell**: waves, wagers, ranks, a champion's belt. A good place to try builds.
- **Endless rift**: a Gloam rift that goes deeper each floor with a random twist per floor; your best depth is kept.
- **Night sieges**: once you have land, some nights the Gloam comes for your hearth. Your walls, traps and companions matter. Win and the land grows.

---

## 6. More to do between fights

- **Companion orders**: attack my target / hold here / stay back and heal; a joint move with each companion (Pip boosts you up for a leap strike; Ione lights your blade).
- **Mounts**: a horse from the stables for the roads, later the wolf; a mounted charge to open a fight.
- **Crafting at the forge**: break down gear for parts, raise a favourite piece's level, add a socket, set a gem.
- **Cooking and camp**: a meal gives a buff for the next hour of play; a camp fire anywhere saves and passes the night.
- **Fishing, herbs, ore**: small, calm things to do on the road that feed crafting and cooking.
- **Treasure maps and riddles**: a drawn scrap of the map with an X; a few with a puzzle.
- **Weather**: rain puts out fire and makes lightning stronger; fog hides foes; ash storms hurt without a lantern.
- **A title screen**: New Game, Continue, three save slots, difficulty, key settings. (Today the game opens straight into your one save.)
- **Sound and music**: steps, swings, hits, spells, coins, doors, a town tune, a dungeon drone, a boss theme. Free, openly licensed sounds exist; I would pick and credit them.

---

## 7. The order I would build it in

| Step | What | Why first |
|---|---|---|
| 1 | Skills page + skill points + the **Sellsword** and **Emberkin** trees (they reuse the five skills you have and add twelve) | You asked for classes, and it shows the whole system working |
| 2 | **Guard / parry, finishers, weapon combos** | The biggest change to how fighting feels |
| 3 | **Sound and music** | Every blow gets better at once |
| 4 | **Lampwright, Nightwick, Ashbow** (staff and bow as weapons) | Three more ways to play |
| 5 | Elite marks, new foe kinds, boss phases | So the new skills have something to answer |
| 6 | The eight Rays, legendary skill-changers, class sets | Ties the story and loot to the build |
| 7 | Arena, endless rift, night sieges | Long-term things to do |
| 8 | Title screen and save slots, mounts, crafting, cooking, weather | Comfort and world |

## 8. What I need from you, Sir

1. **Are five callings right**, or do you want fewer and deeper (three), or the Gravecaller too?
2. **Hard classes or soft?** Above, a class owns its skills and you may borrow one at level 20. The other way is no classes at all: one big pool, any skill for anyone.
3. **Which of sections 4–6 excites you most?** I will put it right after step 1.

---

## 9. What is built (status, 2026-12-10)

Sir chose: five callings, hard classes, and all of sections 4, 5 and 6.

| section | built and tested | not built yet |
|---|---|---|
| 2. Callings | all five, 8 skills + ultimate + 6 gifts each, twists at rank 3, the Skills page (N), re-pick at a priest | the hawk still wears the bat's picture |
| 4. Fighting | guard and parry (G), finishers on a broken guard, perfect dodge on a well-timed dash, conditions, a combo per weapon shape, hit counter, slow motion on the last kill, ember casks that burst (dungeon rooms and the Pit), braziers that tip into a lane of fire and Gloam shards that stun when rung (hazard.gd), levers that slam a room's spike plates and flame vents on the foes standing in them, then hold them still (hazard.gd, dungeon.gd) | pits to fall or be knocked into |
| 5. Foes | nine new kinds (shieldbearer, bone archer, ash sapper, dire wolf, gloam mender, gravecaller, broodmother, spiderling, mimic), marked elites outdoors, boss phases (from before), the Ember Pit (endless waves, best wave kept; it stands in for both the arena and the endless rift), ranks and gold wagers in the Pit, a named lord that walks the land once a day (roamer.gd), hunts by tracks with an ambush on the sleeping beast (hunt.gd), night sieges of the towns in three waves (siege.gd) | - |
| 6. Between fights | herbs and ore to gather, hides and ash from foes, the camp (Y) to brew, hone, cook and ward, treasure maps, the anvil (temper +1 to +5, reforge, break down for ore), weather (rain, ashfall, fog, storms with lightning), companion orders (U) and the "Together!" rally (Z), sound effects made in code (16 of them, F2 mutes), sockets and gems (set, prise out, fuse at the anvil; gems.gd), fishing from camp with a timed strike (fish.gd), music made in code (five loops that follow where you are and whether you are fighting, F5 mutes; music.gd; not yet heard by anyone), a title screen with three save pages (title.gd), a joint move with each companion on a heavy blow during the rally (six kinds by how they fight; joint.gd) | mounts |

Where to read how each works: `godot/README.md` (sections "Callings", "Foes with a job", "The Ember Pit", "Between fights").
