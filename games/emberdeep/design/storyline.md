## The Reborn Flame · Campaign update

The hero is Aurel reborn. The name the player chooses belongs to this life. Aurel founded the Lamplighters. His sister Linn rang the evacuation bell when fire took the tower. He broke the seal to reach her, brought down the sun and died holding the breach. She lived to grow old. The sun on her brother’s bandage returns as Elyndra’s mark. Maren carried the lantern long after Aurel died.

The Sunfall now leads into **The Reborn Flame**, then **The Lamp in the Ash**. Elyndra offers a second life in the garden above Last Bell. Only the memories reveal what the first life cost. Past the prologue, existing saves can replay the garden in the journal. The original chapter numbers and choices remain intact.

| Level | Memory | Gift |
|---|---|---|
| 10 | A Bandage of Linen | A kill while wounded heals 5% of maximum health once every 12 seconds. |
| 20 | Between the Bells | Perfect dodges grant 10 extra Ember and at least 0.38 seconds of protection. |
| 30 | Behind the Door | Finishers burn for two seconds. |
| 40 | The Broken Seal | An unmounted dash travels 20% farther. |
| 50 | The Last Boat | The ultimate manifests Aurel’s mantle for eight seconds and increases base damage by 25%. |

The gifts follow level. Memories wait until travel is safe. Rest at the homestead for **One Light Left On**. In the blessing radius of a shrine, open Journal and select Scenes (Tab then V, pad Y, or tap the heading). At level 20 defeat the Voiceless Cantor in **The Silent Choir** for three Sunward pieces. At 40, after the Choir, face Aurel in **The First Vigil**. The remaining two pieces and Dawnspire go to the bag or cache. On returning outside, **What We Forgive** unlocks the fourth choice with all eight shards at the Heart. In **The Ninth Light**, the world shares the burden and Elyndra can come home as a mortal. The three original choices remain.

---

Original brainstorm by Claude, 2026-12-07

# Emberdeep: the storyline — *The Eight Rays*

This builds on section 2 of `open_world_brainstorm.md` (the Sunfall, the Gloam, the Sunshards, five acts, three endings) and on
everything the Godot game has now: the real places of the generated map, the dungeons and crypts, the ranks of the realm,
King Corvin and the Regent, the guilds, the underworld, the night's kin, the companions and Hoarwing. Every story step below is
pinned to a place that already exists in the game, so it can be played, not only read.

**In one breath:** the sun fell and broke into eight burning shards. Its shadow, the Gloam, spilled out of the crater and is
slowly putting the world to sleep. You carry a dead lamplighter's lantern with the sun's last spark asleep inside it. Bring the
eight shards home, take the Ember Crown from a Regent who let the dark in out of grief, and walk down into the crater to decide
what the world should be: a sky with a sun again, a land ruled by a living flame, or a thousand small fires that never go out.

| At a glance | |
|---|---|
| Length | A prologue and five acts, 22 chapters, about 25–35 hours for the main path |
| Levels | Act I 1–10, Act II 10–30, Act III 30–40, Act IV 38–45, Act V 45–50+ |
| Main foes | the Gloam Warden, five shard keepers, Morrow (three duels), the Regent of Ash, the Ebb Queen, the Moonless Choirmaster, the Heart of the Gloam |
| Big choices | 7 that change the ending's epilogue, 3 endings (plus one secret ending to add later) |
| Story scenes | 20 in 3D (listed in section 9), played as each chapter opens or closes |

---

## 1. What the story is about

- **Light against stillness, not good against evil.** The Gloam is not cruel. It wants the hurting to stop, and it offers sleep,
  forgetting and quiet. Every villain in the story has taken that offer for a reason you can understand.
- **What do you keep?** Memory hurts, light burns, a sun dries the land. Each ending keeps one thing and gives up another.
- **Small fires matter.** The hero is never a chosen king. You are a lamplighter's heir, and the story is told through town
  hearths, street lamps and the people who keep them lit.

**The three colours never lie** (from the world bible): warm gold is safety and the hero, cold blue is a shrine or a secret,
sickly violet-green is the Gloam. The 3D scenes follow the same rule.

---

## 2. The history (what happened before you)

| When | What happened |
|---|---|
| The Bright Age | The Sun Kingdom rules from Last Bell under a sun crest of **eight rays**. The first Torch-bearer, **Aurel**, founds the Lamplighters to carry sun-fire into the dark mines and woods. The **Ember Crown** is forged around the sun's first ember. |
| The Sunfall (about 60 years ago) | The sun falls on the old kingdom and punches the Maw. It breaks into **eight Sunshards** that fly to the eight great hearths. Queen Ilsabet dies in the palace when it drowns. Her daughter, **Maelis**, aged nine, survives under her mother's body. |
| The Long Ember-day | The ash veil never settles. The Gloam spills out of the crater. Lamplighters keep the roads; the Bell Order rings warning bells. The court astronomer **Orvane** tries to relight the sun with souls and becomes the **Bone Lich**. The old nobles of Last Bell drink warmth from the living to keep their memories, and become the **Pale Court** (the vampires). |
| Thirty years ago | **King Corvin** starts to forget. Maelis becomes **Regent**. She hears her mother's voice in the Gloam, and lets it into the capital to quiet the city's grief. She is secretly the **Voice of the Hush**. Her sworn knight **Morrow** guards the Ember Crown, not knowing. |
| Ten years ago | The **Black Lantern** smugglers begin selling shard slivers. The **Gloam Hands** sell the Hush maps of the hearth vaults. One by one the shard keepers fall to the Gloam. |
| One year ago | **Maren Ashwick**, Wick's End's last lamplighter, walks out to relight the beacons and never comes home. |
| Today | The **Gloam Warden** carries the Hearthshard of Wick's End down into the Emberdeep. The town's hearth gutters. You wake in the ash with Maren's lantern in your hand. |

---

## 3. The cast

### The heart of it
| Who | What they want | Their secret | Sprite in game |
|---|---|---|---|
| **You, the Torch-bearer** | (the player chooses) | You can carry sun-fire without burning out | `hero` |
| **Cinder** | To shine; to keep you alive | It is the sun's **last spark**: the part of the sun that wanted to shine. It does not remember this until Act V | an ember of light (3D glow) |
| **The Heart of the Gloam** | Rest for everything | It is the **other half** of the same sun: the part that wanted to rest. It speaks with Cinder's voice | a black sun |

### The crown and the capital
| Who | What they want | Their secret | Sprite |
|---|---|---|---|
| **King Corvin the Grey** | To remember his wife and daughter | Each shard you return gives him one memory back. With six or more he remembers that the Regent is his daughter | `king` |
| **Regent Maelis Ashgrave**, the Regent of Ash | For the hurting to stop | Corvin's daughter, and the Voice of the Hush. She hears her dead mother in the Gloam | `regent` |
| **Morrow**, the Regent's knight | To keep his oath to the Ember Crown | He swore to the Crown, not to the Regent. A Knight of the realm who carries the King's seal can call that oath | `morrow` |
| **Hollis Vane**, the archivist | To keep the truth | He wrote the decree that shut the poor out of Last Bell. His papers prove who the Regent is | (scholar) |

### Lights along the way
| Who | Where | Role |
|---|---|---|
| **Pip Ashwick** | Wick's End | Maren's grandson. He knows the lantern on sight. First friend, first companion |
| **Warden-Mayor Esk** | Wick's End | Sends you into the Emberdeep |
| **Sister Ione** | Wick's End chapel, then Lanternmoss | Her old abbess is the Bell Shard's keeper |
| **Kestrel** | Gallowsport | Knows who sold the Tide shard (the Black Lantern) |
| **Tova Ironsong** | Emberhold | Her clan's founder became the Forge Shard's keeper |
| **Ashka Dunewind** | Glasshaven | Her aunt's caravan vanished near the Cinder Pits |
| **Briar** | Briarhome | The Thornwardens guard the Thorn Shard and do not trust fire |
| **Old Nan Greel** | Lanternmoss, by night | Knows what the Gloam takes in payment |

### The dark
| Who | Where | Role |
|---|---|---|
| **The Gloam Warden** | The Emberdeep | The Gloam's jailer, with a green lantern that eats light. Act I boss |
| **Sister Knell** | The Drowned Bell | Ione's abbess, ringing the sunken bell for the Gloam. Keeper of the Bell Shard |
| **The Salt-Eyed Bosun** | The Wreck Graveyard | Bought the Tide shard from the Black Lantern and drowned with it |
| **The Smith Who Forged the Dark** | The Sunken Forges | The Ironsong founder, still hammering the Forge Shard into a black blade |
| **The Kiln Beast** | The Cinder Pits | Swallowed the Glass Shard and breathes its fire |
| **Old Rootback** | Hollow Oak Den | A beast with a dying tree on its back; the Thorn Shard is in the roots |
| **The Ebb Queen** | The Tide Temple | Queen of the drowned town; holds the Pearl Shard |
| **The Moonless Choirmaster** | The Storm Eye | Conducts the storm with the Storm Shard as his baton |
| **The Pale Duke, Aldric Morne** | Last Bell, by night | Lord of the Pale Court (vampires). Offers to help against the Regent, at a price |
| **Magister Orvane, the Bone Lich** | Sun's Core Rim | The astronomer who tried to relight the sun with souls. His star charts tell what Cinder is |
| **The Grey Hunger** | The Thornreach woods | The first werewolf, a Thornwarden who ate Gloam-tainted meat in the long winter |

### The underworld (from the game's secret guilds)
| Guild | Leader | How they touch the main story |
|---|---|---|
| **Gloam Hands** (thieves) | **Mother Wren**, never seen by day | Sold the Hush the maps of the hearth vaults. In Act III they can steal you the King's seal, or sell you to the Regent |
| **Silent Knives** (assassins) | **The Nameless** | Hold an open contract on the Regent. Take it, and the Sunken Palace has a back door |
| **Black Lantern** (smugglers) | **Harbourmaster Quill Ossery** of Gallowsport | Sold shard slivers to the drowned. In Act IV they are the only ships that will sail into the black fog |

---

## 4. The main path, chapter by chapter

Each chapter says **where**, **what you do**, **what it is for** in the game, and which **3D scene** plays (numbers refer to
section 9). Places in *italics* are real places on the map.

### Prologue — *The Lamp in the Ash* (level 1)
1. **The Sunfall.** Scene 1 plays on a new game: the old kingdom, the sun falling, the eight shards flying apart, the shadow
   spilling out.
   **The Reborn Flame** follows. Aurel dies at the breach. Elyndra gives his soul a second life.
2. **The Lamp in the Ash.** You wake at *Start* beside a cold watchfire, holding a lamplighter's lantern. A spark inside
   stirs and becomes Cinder (scene 2). Objective: *walk to Wick's End*.

### Act I — *The Hearthshard* (Cinderfall Vale, levels 1–10)
3. **The Guttering Town.** At *Wick's End* the hearth is down to embers. Pip sees the lantern and goes white: it was his
   grandmother's. Warden-Mayor Esk tells you the Gloam Warden took the Hearthshard down into the Emberdeep (scene 3).
   Objective: *clear the Emberdeep*.
4. **The Warden's Lantern.** At the bottom of *the Emberdeep*, the Gloam Warden. When it falls, the Hearthshard rises out of
   its green lantern and Cinder drinks a little of its light (scene 4). Objective: *bring the Hearthshard home*.
5. **The Hearth Relit.** Back at *Wick's End* the shard goes into the hearth, the whole town lights up, and the shard throws
   five beams of light toward five far hearths (scene 5). Act II opens. Pip asks to come.

### Act II — *The Five Roads* (levels 10–30, any order)
The five beams point to five regions. In each, a hearth has lost its shard to the dark. **Three shards open the gates of Last
Bell (Act III); the other two can wait,** but the endings need them.

| Chapter | Region and hub | Where the shard is | Its keeper | Who it touches | Scene |
|---|---|---|---|---|---|
| 6. **The Drowned Bell** | Mirewood, *Lanternmoss* | *The Drowned Bell* | Sister Knell | Ione: silence the bell, or ring it to send the dead home | 6 |
| 7. **The Salt Ledger** | Saltgrave Coast, *Gallowsport* | *Wreck Graveyard* | the Salt-Eyed Bosun | Kestrel and the Black Lantern: the ledger shows who sold the shard | 7 |
| 8. **The Cold Forge** | Hollowpeak, *Emberhold* | *The Sunken Forges* | the Smith Who Forged the Dark | Tova: reopen the forges or seal them | 8 |
| 9. **The Glass Furnace** | Ashen Waste, *Glasshaven* | *The Cinder Pits* | the Kiln Beast | Ashka: the lost caravan's trail ends in the pits | 9 |
| 10. **Root and Flame** | Thornreach, *Briarhome* | *Hollow Oak Den* | Old Rootback | Briar: the Thornwardens forgive fire, or never do | 10 |

Every shard you return also:
- relights that region's hub hearth (more light at night, more stock in the market);
- gives King Corvin one memory back (you hear of it as a rumour in every inn: "the old king spoke his wife's name today");
- adds renown with the Crown (it counts toward the ranks).

### Act III — *The Crown Way* (Hollow Capital, levels 30–40)
11. **The Gates of Last Bell.** With three road shards, the Crown Way's bells ring and the gates of *Last Bell* open for you
    (scene 11). Objective: *an audience with the King*.
12. **The King Who Forgets.** In the throne room King Corvin greets you warmly, then forgets you mid-sentence. The Regent
    steps out from behind the throne and thanks you, very sweetly, for bringing the shards so close to her (scene 12).
    Objective: *find out who the Regent is* (Hollis Vane, at the *Catacombs*).
13. **What the Catacombs Keep.** Clear *the Catacombs*. In the bottom vault, Hollis's sealed papers: the Regent is the King's
    daughter, and the Voice of the Hush. Objective: *face Morrow at Kingsgate*.
14. **The First Duel.** At *Kingsgate Castle*, Morrow blocks the road. He yields at last; spare him or kill him.
15. **The Second Duel.** At *Ashwall Castle*, Morrow again, with a new move. If you spared him and you are a **Knight** of the
    realm or higher, he kneels (scene 14): his oath was to the Crown, and you carry the King's word. Otherwise he fights to the
    end. (If he kneels, he can join you, as in the game now.)
16. **The Regent of Ash.** In *the Sunken Palace* the chandeliers burn with Gloam fire. The Regent wears the Ember Crown and
    calls the dead (scene 13). Beat her. Then choose: **spare her** (she is taken to her father, and with six memories back he
    knows her) or **end her**. You take the **Ember Crown**. Act IV opens: the Crown's light parts the black fog at sea.

**Underworld side doors in Act III:** the Silent Knives' contract on the Regent opens a back way into the Palace (no first
duel needed, but the Bell Order will not forgive it). The Gloam Hands can steal the King's seal for you, which lets Morrow kneel
even if you are below Knight. The Pale Duke offers his court's swords against the Regent's guards — the price is that the
Pale Court keeps Last Bell's nights after the story.

### Act IV — *Sea and Sky* (levels 38–45)
17. **Into the Black Fog.** From any port the Crown's light lets a ship cross the fog to the isles (scene 15). The Black
    Lantern sails for free if you are theirs.
18. **The Tide Temple.** At *Drowned Harbor*, clear *the Tide Temple*. The Ebb Queen holds the Pearl Shard. Hesper Tidewell
    pulls you out of the water.
19. **The Storm Eye.** At *Stormwatch*, clear *the Storm Eye*. The Moonless Choirmaster conducts the storm with the Storm
    Shard. With both isle shards, the Crown burns bright enough to open the Spiral Stair.

### Act V — *The Maw* (levels 45–50+)
20. **The Rim.** At *Sun's Core Rim* you make the Last Camp and look down at the dead sun (scene 16). Magister Orvane's
    charts lie in the ash beside his bones: they say the sun did not die; it split in two.
21. **The Spiral Stair.** Clear *the Spiral Stair* (the hardest place in the world). At the bottom, the Heart of the Gloam
    speaks with Cinder's voice. Cinder remembers what it is (scene 17).
22. **The Choice.** What will the world keep? (scenes 18–20, section 6)

---

## 5. The threads that cross the main path

### The night's kin (the new monsters have a story)
| Kin | Who they were | Their thread |
|---|---|---|
| Vampires, the **Pale Court** | Last Bell's old nobles, who drank warmth to keep their memories from the Gloam | The Pale Duke's offer in Act III. If you refuse him, his court hunts the capital's streets at night until you hunt *him* (a night quest in the Catacombs) |
| Werewolves, the **Grey Hunger** | Thornwardens who ate tainted meat in the long winter | The hunter's quest in Thornreach. Spare the first one and Briar learns a wolf form |
| Ghouls and zombies, the **Guttered dead** | People whose inner flame the Gloam put out | They thin out in a region when its shard is returned |
| Banshees, the **Hollow Mourners** | Bell Order sisters drowned with the Drowned Bell | Ringing the bell (Ione's choice) sends them home: no more banshees in the Mirewood |
| Gargoyles | The palace's stone guardians, gone wild | They guard the Sunken Palace roof; the Regent's fight starts on it |
| The **Bone Lich** | Magister Orvane, the court astronomer | His charts explain Cinder in Act V. Slaying him first gives Cinder a memory early (a hint of the ending) |
| Spiders, wolves | Plain beasts, hungry because the Gloam drives the game away | Fewer near lit beacons |

### The realm and its ranks
The ranks you climb in the game now *are* the story's ladder. **Squire** opens the King's audience in full; **Knight** lets
Morrow kneel; **Count** (slay a dragon) makes Hoarwing part of the tale — Hollowpeak's people sing that "the dragon of
Rimecrown was the sun's last guard"; **Hand of the Crown** and **Ember Monarch** only mean something after the Regent falls:
if you spare her and Corvin remembers, he makes you his Hand; if you take the Ember King ending, the crown is yours.

### The guilds
| Guild | Its story thread |
|---|---|
| Lamplighters | Maren was theirs. Their master gives you **Maren's Road** (Pip's quest): follow her lamp-marks to the beacon where she fell |
| Bell Order | Sister Knell was their abbess. If you take the Knives' contract on the Regent, the Order closes its doors to you |
| Ashen Blades | They want the Smith's black blade from the Sunken Forges |
| Free Tide | Sail the black fog against Harbour law; at odds with the Black Lantern over who owns the dark lanes |
| Thornwardens | Guard the Thorn Shard; they forgive fire only if you spare Old Rootback's tree |
| Gloam Hands | Their maps let the Hush into the hearth vaults. Expose Mother Wren to the Crown, or keep her secret and keep her perks |
| Silent Knives | The Regent's contract. Taking it is the "cold" path through Act III |
| Black Lantern | Their ledger (chapter 7) names every buyer of a shard sliver. Burn it, sell it to the Crown, or use it to own Gallowsport |

### The companions
Each companion's personal quest (world bible, section 5) now opens at a fixed point in the story:

| Companion | Opens after |
|---|---|
| Pip — Maren's Road | Act I ends |
| Ione — the Drowned Bell | chapter 6 starts (it *is* chapter 6) |
| Kestrel — No Colours | chapter 7 |
| Tova — the Cold Forge | chapter 8 |
| Ashka — Sahra's Last Caravan | chapter 9 |
| Briar — Root and Flame | chapter 10 |
| Nan — Nan's Debt | any time after two road shards, by night |
| Morrow — the Oath Unbroken | he kneels in chapter 15 |
| Hesper — the Dimming | chapter 18 |

---

## 6. The endings

At the bottom of the Spiral Stair, Cinder and the Heart of the Gloam face each other. They are the same sun, split in two.

| Ending | What you need | What you do | What it costs |
|---|---|---|---|
| **Dawn** | All eight shards | Give the shards and Cinder back to the sky; the sun rises again | Real daylight returns, but the embers in the ground go cold. Lava, glow-fungus and hearth magic fade. Cinder is gone; it *is* the sun now |
| **The Ember King** (or Queen) | The Ember Crown (always) | Wear the Crown and take the Heart's fire into yourself | The land is bright only near you. Morrow kneels. You rule from Last Bell as a living sun, and slowly forget why |
| **Many Hearths** | Six or more shards | Break the Heart; a spark of Cinder goes into every town's hearth | No sun ever again, but no town is ever dark. The Gloam stays, held back by people who keep their fires |
| *The Long Quiet* (secret, later) | Join the Hush (not in the game yet) | Let the last light go out | Everything sleeps. A black screen, and Cinder's voice saying goodnight |

**The epilogue** is a run of short cards after the ending scene, one per choice you made:

| Choice | The epilogue card says |
|---|---|
| The Regent spared / slain | "Maelis tends her father's memory garden" / "The Regent's tomb has no name" |
| King Corvin's memories (shards returned) | 0–5: "the old king never knew her"; 6–8: "he called her by name" |
| Morrow spared / slain | "Morrow guards the new hearth of Last Bell" / "His sword hangs in Kingsgate" |
| The Pale Duke's bargain | "Last Bell's nights belong to the Pale Court" / "The Pale Court is dust" |
| The Black Lantern's ledger | Gallowsport's fate: the Crown's, the Lantern's, or nobody's |
| Ione's bell | "the Mirewood's dead went home" / "the bell is silent forever" |
| Pip | "Wick's End's lamplighter" / "still at your side" |

After the epilogue the game goes on (post-game): dread dungeons, dragons, secret bosses, the rest of the guild ranks.

---

## 7. Side stories by region (one line each, to build later)

- **Cinderfall Vale:** *The Smiling Farm* — a farm where every scarecrow faces the same way: toward Maren's last beacon.
- **Mirewood:** *Nan's Debt* — the bog witch let the Gloam in to save Lanternmoss from a flood; now it wants paying.
- **Saltgrave:** *Bottles* — letters washing ashore from a lifeboat still lost in the fog.
- **Hollowpeak:** *Hoarwing's Eggs* — spare the frost dragon for an egg, or slay her and Count rank is yours.
- **Ashen Waste:** *The Buried Bell* — Solace's bell rings under the sand at noon; dig it up.
- **Thornreach:** *The Grey Hunger* — the hunter's werewolf hunt.
- **Hollow Capital:** *The Four Snuffed Lamplighters* — free them and each district of Last Bell relights.
- **Skyrift Isles:** *The Bridge of Light* — on the calm night, a span of light and the Lightless Knight.
- **Sunken Isles:** *Low Tide Market* — ghost merchants from before the Sunfall.
- **The Maw:** *Orvane's Last Star* — read every page of the Bone Lich's charts.

---

## 8. Things the story needs from the game (and what is there already)

| Need | Already in the game | To add |
|---|---|---|
| Places for every chapter | All of them (dungeons, crypts, castles, ports, the Rim) | — |
| Clear a dungeon as a step | `play.dungeon_cleared` | Story keeper names for the shard dungeons |
| Named duels (Morrow, the Regent) | Named elites from bounties (`_spawn_elite`) | Story foes that spawn at the castle when the chapter is open |
| Ranks gating the story | `society` ranks (Squire, Knight, Count…) | — |
| The King and the Regent | King Corvin and the Regent in Last Bell's throne room | The audience chapter |
| Sailing to the isles | Ports and the sail menu | The fog crossing as a chapter step |
| Main quest tracker | Bounties list, journal | **story.gd**: chapters, the objective line on screen, the journal page, saving |
| Story scenes | — | **scenes3d.gd**: the 3D scene player and 20 scenes |
| Endings | — | The choice menu and three ending scenes with epilogue cards |

---

## 9. The 3D story scenes

The game is top-down pixel art. The story scenes step out of that view into **3D sets**: real 3D buildings, terrain, water,
fire and fog, with the game's own pixel characters standing inside them as paper-cut figures, the camera moving between them.
The scenes are built entirely in Godot from code (no outside models), so they run on phones with the same renderer as the game.
Each one is 20–45 seconds, has captions you can skip line by line (E, Space or a tap) or skip whole (Esc), and plays once
(the journal can replay any scene you have seen).

| # | Scene | Plays when | The set | Who is in it | Camera |
|---|---|---|---|---|---|
| 1 | **The Sunfall** | a new game starts | The old kingdom by night; the sun falls, the crater opens, eight shards fly out | — | high and wide, then down into the crater |
| 2 | **The Lamp in the Ash** | the prologue | A cold watchfire in grey ash; the lantern; a spark wakes | the hero, Cinder | close, low, slow push in |
| 3 | **The Guttering Town** | you reach Wick's End | Wick's End's square at night; a dying hearth | the hero, Pip, Esk, townsfolk | across the square to the hearth |
| 4 | **The Warden Falls** | the Emberdeep is cleared | A mine hall, green lantern light, a broken pillar | the hero, the Gloam Warden | low around the boss, up as the shard rises |
| 5 | **The Hearth Relit** | the shard is brought home | The square again; the hearth flares, windows light, five beams shoot off | the hero, Pip, townsfolk | up and out over the roofs |
| 6 | **The Drowned Bell** | shard 1 of the roads (Mirewood) | Swamp water, dead trees, a sunken bell tower | the hero, Ione, banshees | across the water to the tower |
| 7 | **The Salt Ledger** | Saltgrave shard | A wreck on black rocks, a ship's lantern, sea | the hero, Kestrel, smuggler | along the hull |
| 8 | **The Cold Forge** | Hollowpeak shard | A snowbound forge in the mountain, anvils, frozen fire | the hero, Tova | past the anvils to the forge |
| 9 | **The Glass Furnace** | Ashen Waste shard | Ash dunes, lava fissures, glass spires | the hero, Ashka | low over the lava |
| 10 | **Root and Flame** | Thornreach shard | A giant hollow oak, thorn arches, fireflies | the hero, Briar, a wolf | up the trunk |
| 11 | **The Gates of Last Bell** | Act III opens | The capital's walls, towers and gate; bells | the hero, guards, the captain | the gates open toward you |
| 12 | **The King Who Forgets** | the audience | The throne room: banners, braziers, the throne | King Corvin, the Regent, royal guards | down the hall to the throne |
| 13 | **The Regent of Ash** | before her fight | The Sunken Palace hall, green chandeliers, water | the Regent, gargoyles, the dead | circle round her |
| 14 | **Morrow Kneels** | the second duel, if he yields to a Knight | Ashwall Castle's yard, rain of ash | the hero, Morrow | side on, then low |
| 15 | **Into the Black Fog** | Act IV opens | A ship on black sea, the fog parting before the Crown's light, a lighthouse | the hero, the crew | from the bow, then high |
| 16 | **The Rim** | you reach Sun's Core Rim | Cliffs round the crater; the dead sun far below | the hero, companions | over the edge, down |
| 17 | **The Heart of the Gloam** | the Spiral Stair is cleared | The crater floor; the black sun; two lights face each other | the hero, Cinder, the Heart | between the two |
| 18 | **Ending: Dawn** | you choose Dawn | The kingdom; the sun rises | the hero, everyone | up into the light |
| 19 | **Ending: The Ember King** | you choose the Crown | The throne room, burning gold | the hero crowned, Morrow kneeling | slow push to the throne |
| 20 | **Ending: Many Hearths** | you choose Many Hearths | The land at night; a fire lights in every town | the hero, Pip | high over the land |

**Look:** night-dark sets, warm firelight, cold blue for secrets, violet-green for the Gloam, ash and embers in the air, mist
low on the ground, letterbox bars and captions in the game's gold. The sets reuse a small kit: terrain, stone and timber walls
with the game's own wall textures, towers, houses, trees, rocks, water, lava, braziers, banners, a ship, a bell, the sun.

---

## 10. Build order

1. **story.gd** — chapters, objectives, the on-screen objective line, the journal page, saving; triggers for the scenes.
2. **scenes3d.gd** — the scene player (3D set kit, pixel actors, camera shots, captions, skip) and all 20 scenes.
3. **Film** each scene on the owner's PC and fix what looks wrong.
4. Later: story keeper names in the shard dungeons, Morrow's and the Regent's own fights, the epilogue cards, the secret
   ending.

---

## Open questions for the owner

- **The Heartstone's name:** "Hearthshard" is used here to avoid the clash with Blizzard's *Hearthstone*. Keep it?
- **Morrow:** today he joins at Ashwall Castle for a Knight at level 24. The story makes that the end of the second duel. Keep
  the old way too, for players who skip the story?
- **The secret ending (the Hush):** build the Hush as a joinable dark path?
