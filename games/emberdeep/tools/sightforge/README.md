# Emberdeep sprites from SightForge

SightForge Studio is the studio's own sprite maker on the studio PC (internal name Claude Eyes Studio,
`%LOCALAPPDATA%\ClaudeEyesStudio`). Its pixel maker draws with Stable Diffusion XL base 1.0 plus the
`pixel-art-xl` LoRA on the RTX 5080, then turns the picture into real pixel art with its own `pixelart.pixelize`
(edge-following cells, palette snap, sel-out outline).

The scripts live on the studio PC in `Documents\Emberdeep-SightForge\`:

| Script | What it does |
|---|---|
| `gen_emberdeep.py [subject ...]` | 4 seeds per subject (hero, rat, bat, skeleton, shade, warden), top-down front-view prompt, about 7 s a picture; writes `runs\<time>\` |
| `cut_figures.py <run>` | the model often draws several figures (or a front/side/back turnaround) in one picture; cuts each out and pixelizes it |
| `make_sprite.py <..._full.png> <name> <height> [colours] [--pal]` | one game sprite: background off, the model's grey ground shadow removed, biggest figure kept, pixelized (`--pal` snaps to the Emberdeep palette), printed as base64 |
| `sheets.py`, `peek.py` | review sheets and enlarged previews |

## In the game

- **The Gloam Warden** (`BOSS` in `src.html`): `warden_s33` from run `20261205_214124`, `make_sprite.py ... 64 --pal`.
  It is 46x64 with 21 colours, all from the game palette, and is drawn at native size (it replaced a 24 px sprite
  doubled with Scale2x). The emissive eye glow was moved onto the new visor. See `boss_before_after.png` and `boss_in_game.png`.

- **Batch 2** (run `20261205_220107_b2` on the studio PC): the 17 pets, the bat, skeleton and shade, the three named
  elites (Old Gnasher, the Grave Knight, the Hollow Mourner) and 18 item icons (4 weapons, 3 armours, 3 lanterns, the
  uniques and the Lamplighter set). On the PC, `make_batch2.py` picks the best seed of each subject and pixelizes it
  (10-22 px), `atlas.py` packs them, and `make_rot3.py` redraws the weapons on the diagonal (detail method, 14 px).
  Here, `batch2/` cleans the stray edge pixels (`clean.py`), brightens the darkest sprites so they read on the dark
  floor (`conv.py`, HSV lift), adds a 1 px outline to the weapons and writes `{p:'colours', r:[rows]}` blocks that sit
  between `SIGHTFORGE ASSETS START/END` in `src.html` (`build_assets.py`). The game builds the second bat and skeleton
  poses from one picture (`flapC`, `stepC`). See `batch2_sheet.png` (unlit, 4x) and `batch2_in_game.png`.

- **Companions** (runs `20261205_223810_companions`, `..._224809_...`, `..._225214_...`): the eight companions of
  the design bible in the chibi battle-sprite style Sir picked (big heads, bright colours, big weapons, about 56 px
  tall). `gen_companions.py` (on the PC; copy in `companions/`) draws 4-5 seeds each in two ways: painted art (the
  pixel-art LoRA switched off) and SightForge's pixel mode. The pixel-mode pictures won: the model draws on an even
  8 px grid, so `companions/px.py` rebuilds that grid, halves it by the most common colour per block, keeps 30-40
  colours (k-means in Lab), removes the ground shadow and stray pixels, and adds a dark sel-out outline.
  `put_comp.py` writes the PNGs into `src.html` (Companions tab). Picks: Pip s33, Ione s33, Kestrel s44, Tova s33,
  Briar s44 (first run); Ashka s66, Nan s66, Morrow s66 (redo runs with sharper prompts: her spear, an old witch,
  ram horns). See `companions_sheet.png`.
- **Painted art first, then pixel** (`img2pix.py` on the PC: SightForge's model redraws the painted picture with the
  pixel LoRA on, strength 0.5). It gives richer designs (Ashka, Ione), but the painted pictures come with soft or
  busy backgrounds and light clothes merge into them, so the cut is not clean yet. Next time: ask for the painted art
  on a solid bright green background, then cut on that colour.

- **Hero and monsters, bigger and readable** (runs `20261205_230359_world`, `20261205_230849_world`): Sir asked that
  people can clearly see what each sprite is. `world/gen_world.py` drew the hero (front, back, side) and the seven
  monsters in the same chibi style; `world/world_assets.py` shrinks the picks (box average + k-means keeps eyes and
  small marks; the skeleton uses the crisper block mode), marks the hero's cloak colours so they still follow the
  armour, darkens the hero's eyes, and writes `WORLD_ROWS` into `src.html`. Sizes went up: hero 14x20 -> 13x26,
  rat 12x7 -> 17x19, bat 26x19, skeleton 27x26, shade 20x26, elites 19-21 x 22-28. Picks: hero front s44, back s88
  (crop), side s66 (crop, sword cut off: the game draws its own weapon), rat s44, bat s33, skeleton s44, shade s33,
  Old Gnasher s33, Grave Knight s33, Hollow Mourner s33. In the game a second, faint draw after the darkness pass
  (`drawLift`) keeps the hero, pet, monsters and loot standing out from the floor. See `world/before_after.png`.
- **The Gloam Warden and Pip in the dungeon** (run `20261206_112950_world`): the boss redrawn the same way (warden
  s44: horned helm, glowing green skull face, green-flame lantern staff; 50x60; its green light follows the flame).
  Pip Ashwick's in-dungeon sprite (19x26) comes from his companion picture (pix s33). He waits in the flooded grotto,
  joins when you reach him, and then starts every run at your side (saved under `emberdeep-comps`).

- **HD pass, to Sir's FF Resonance spec** (no new runs: the same picks, shrunk less): every sprite now uses one
  shared pixel density, twice the old one, with full colour (up to 255 colours each, soft shading kept) and coloured
  outlines. `world/hd_assets.py` writes `WORLD_HD` into `src.html` and `world/hd_*.png` / `world/hd_sheet.png`.
  Sizes in pixels: hero 28-33 x 58, Pip 41x58, rat 36x40, bat 52x38, skeleton 55x54, shade 41x54, elites 41-44 x
  46-60, Gloam Warden 106x126. The game draws them at half a world unit per pixel, so they keep their size in the
  world; the screen scale is always a whole number of screen pixels per sprite pixel (2x at 720p, 3x at 1080p), with
  nearest-neighbour filtering. Light is now smooth (no bands) and a bloom pass makes torches, flames and sparks glow.
  Weapons and sparks are drawn at the finer density too. Tiles, pets, Cinder and item icons are still at the old
  density.

- **HD tiles, pets, icons, Sister Ione, walking, glowing weapons** (run `20261206_115106_tiles`): Sir said "all".
  Tiles: `world/gen_tiles.py` drew floor (cave, flagstone, cobble) and wall-brick textures, 4 seeds each. Each picture
  is exact pixel art on an 8 px grid, so `world/hd_tiles.py` shrinks it to 128x128 art pixels with no blur, stitches
  four seeds 2x2 along low-difference cuts into one 240x240 piece that repeats without seams, and keeps 16 shades of
  grey; the game colours them per zone and lays them across the map at the HD density (`TILE_HD`). Pets and item
  icons: `pack_b2hd.py` packed the batch-2 originals on the PC and `world/hd_items.py` shrinks them at twice the old
  density (`PET_HD`, `ICON_HD`; weapons turned 45 degrees, the sword picture flipped first). The old ones stay for
  small boxes. Sister Ione's sprite comes from her companion picture; she prays in the crypt's south alcove, joins,
  casts motes of light and Sanctuary (heals, puts out burning, slows monsters). Walk cycles are made in the game from
  the standing frame (feet lift in turn for front and back views; legs scissor for side views and rats). Magic and
  better weapons glow and light the floor in their rarity colour, shadows are soft, flames are drawn at the HD density.

- **Gear changes the hero's look** (no new runs; Sir asked for it). `world/hd_gear.py` writes `WEAP_HD` and
  `HERO_MAT` into `src.html` and `world/hd_gear.png`. In-hand weapons come from the same batch-2 pictures as the icons,
  kept upright and shrunk to a length per weapon (sword 30 px, dagger 20, axe and mace 28, named ones 30-32), with the
  grip point marked; the game turns them RotSprite-style (scale2x three times, then nearest sampling, 64 angles kept)
  and colours bare metal by tier and rarity (Rusty with rust specks, Iron, Steel, Emberforged dark with glowing edges;
  blue sheen for magic, gold guard from rare up). `HERO_MAT` marks the HD hero's torso, arms, hands, boots, belt,
  buckle, shoulder mantle and collar; armour repaints them as leather, chain mail or plate (plate adds pauldrons, steel
  greaves and gauntlets), keeping each part's shading. Rare and better armour gets a coloured trim, unique and better a
  gem; the cloak is dyed by rarity (uniques and set pieces keep their own). The starting Worn Jerkin keeps the old look.

- **New back view** (Sir: "the back on the player character looks off"). The SightForge back picture had another pose and
  outline (a cape corner flaring out like an arm, a short cape), so the hero changed shape when turning round.
  `world/hd_back.py` builds the back view from the front view instead: the same outline, the back of the hood with a
  seam, a capelet, the long cloak with folds to the knees, the front's boots. Every cloak pixel carries a shade mark,
  so armour dyes it like the front; plate adds pauldrons and greaves. Run it after `hd_assets.py`, then `hd_gear.py`.

- **Weapon elements** (game code only, no art run): magic and better weapons roll Fire, Frost, Storm, Venom, Shadow or
  Radiant. The element tints the blade and colours its glow, floor light, swing and sparks, and the blade sheds its own
  particles. Its power grows with rarity; from rare up every few hits releases a charged strike (pips under the weapon
  slot in the HUD). The Ember Blade is Fire, Gravecleaver Shadow, the Lamplighter's Hook Radiant.

- **Strike effects drawn by SightForge** (Sir: "Have sight forge draw special attack effects"). `world/gen_fx.py` on the
  studio PC drew 6 seeds of each strike (about 7 s a picture); `world/pack_fx.py` packed them into `hd\fx_atlas1.png`
  (run 20261206_123811_fx) and `hd\fx_atlas2.png` (20261206_124242_fx, a second try at the storm strike). Picks:
  Flame Burst = a ring of fire with embers, Frost Nova = ice crystals bursting out, Toxic Cloud = a dripping cloud in a
  green ring, Soul Rend = purple rings round a dark eye, Sunburst = golden rays, Thunderclap = a single bolt plus an
  electric shock ring. `world/hd_fx.py` keys out the background (black, or the flat light grey the LoRA often paints),
  drops stray pixels, crops round the centre and writes small palette PNGs into the `FX HD` block. The game doubles
  them with Scale2x, makes 6 dissolve steps, and plays each strike as a burst that grows to the strike's reach, holds,
  then crumbles away pixel by pixel (the storm ring is drawn as light only). `world/fx_in_game.png` shows all six.

## What we learned

- Large sprites (44-64 px: bosses, portraits, item art) come out well after the cleanup.
- At Emberdeep's 10-20 px sizes the automatic conversion gets muddy. Picking the best of 4 seeds, cleaning edge pixels
  and brightening dark sprites made batch 2 usable; the smallest pets (toad, moth, beetle) are still a little soft.
- Diagonal weapons came out as thin sticks with the plain method; the detail method plus a hand-added outline fixed it.
- Always remove the generated ground shadow (the game draws its own) and cut figures apart before pixelizing.
- Write "front view, top-down three-quarter rpg view" in the prompt; the LoRA leans to side views and sprite sheets.
- Effects: ask for "a ring shaped burst ... seen from straight above, a perfect circle centred in the picture". Rings
  come out well; a lone lightning bolt came out as a texture of many bolts, a tree or a bolt in a bowl until the prompt
  said "one single ... bolt ... nothing else in the picture" (and tree, pot, bowl, pattern went into the negative).
  The LoRA often ignores "black background" and paints flat light grey; keying that out works fine.
- For textures the LoRA draws bricks and stones whatever the prompt says (even "cave floor"); that suits a dungeon.
  Its pictures sit on an exact 8 px grid at 1024, so they shrink to 128 px with no loss.
