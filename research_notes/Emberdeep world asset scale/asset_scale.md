# World asset scale for Emberdeep: trees, buildings, castles, props and doors compared to the hero (top-down / 3/4-view pixel art)

*Researched 2026-12-06.*

Emberdeep's numbers, used throughout these notes:
- Tile T = 32 px.
- Hero H = 58 px tall and about 28–32 px wide, so the hero is 1.8 tiles tall.
- The camera is 2x on 1600×900, so the view is 800×450 world px, about 25×14 tiles.
- The art generator canvas is 128×128.

"xH" means a multiple of the hero's height.

**Method notes**
- **Measured (most reliable).** I downloaded native-resolution art and measured it with a bounding-box script, or by reading gridded crops (red lines on the tile grid):
  - Stardew Valley: wiki building paint masks, tree and NPC sprite files, and the 1:1 Pelican Town map (1920×1760 = 120×110 tiles of 16 px).
  - VGMaps 1:1 maps: Zelda: A Link to the Past (Kakariko, Hyrule Castle), Minish Cap (Hyrule) and Pokémon FireRed (Pallet Town).
  - The Liberated Pixel Cup (LPC) base asset zip from OpenGameArt.
  - Character sizes for Link (ALttP), Link (Minish Cap) and Red (FireRed) come from the image sizes of the Zelda Wiki and Bulbagarden sprite files.
  - Hand-read crop edges are about ±1–3 px.
- **Ratio-only estimates (±10%).** Eastward and Chained Echoes were measured from 1920×1080 Steam store screenshots, so only ratios are given, not art px.
- **Blocked.** The Spriters Resource sits behind a Cloudflare challenge, so I could not rip from it. Reddit and YouTube were not used. For CrossCode, Sea of Stars, Hyper Light Drifter, Moonlighter, Children of Morta, Octopath, Graveyard Keeper, Core Keeper and Necesse, I found canvas resolutions at most, with no prop measurements. See Gaps.

---

## 0. Summary

### Takeaway
- **The camera is fine. The props are too small.** At 58/450 px, the hero is about 1/7.8 of the screen height. That sits inside the 1/7 to 1/10 band of the reference games.
- **The houses are about 2.4× too small.** Every measured game draws a one-storey house at about 3.5–4.1 H, and two-storey or civic buildings at about 5–6 H. Emberdeep's house is 1.6 H.
- **The trees are about 1.9× too small.** Trees are 3.0–3.6 H in every measured game except Pokémon. Emberdeep's are about 1.8 H.
- **What games shrink, and what they keep.** Games compress the footprint (width and depth) and the height of very tall things. They do not compress the door, which stays at about 1.0–1.2 H.
- **Fix size without mixing pixel densities.** Build big assets from parts drawn at 1:1 density: a modular building kit, or a canopy-plus-trunk tree. Don't upscale 128-px art 2×.

### Emberdeep target sizes

| Asset | px tall | H (×58) | Width px (tiles) | Collision footprint (tiles W×D) | Notes |
|---|---|---|---|---|---|
| Door (single) | 64 | 1.1 | 32–40 (1–1.25) | trigger tile in front wall | 2 tiles tall; double doors 64 wide |
| Castle gate opening | 96–112 | 1.7–1.9 | 96–128 (3–4) | open | ALttP gate ≈ 4 tiles wide |
| Fence segment | 40–48 | 0.7–0.8 | 32 (1) | 1×¼ (thin collider at base) | keep ≤ 1 H so the hero shows behind it |
| Bush, small / large | 32–40 / 64–80 | 0.55–0.7 / 1.1–1.4 | 32–48 / 64–96 | 1×1 / 2×1 (or walk-through) | Stardew town bushes reach ~1.7 H |
| Rock / boulder / outcrop | 24–40 / 56–64 / 96–128 | 0.4–0.7 / 1.0–1.1 / 1.7–2.2 | 32 / 64 / 96–160 | 1×1 / 2×1 / 3×2 | current 30–40 px rocks are fine as small rocks |
| Tree (broadleaf) | 192–208 | 3.3–3.6 | canopy 96–112 (3–3.5) | 1×½ trunk only | current 100–107 is half size |
| Pine | 208–240 | 3.6–4.1 | 64–96 (2–3) | 1×½ trunk | |
| Sapling / young tree | 96–112 | 1.7–1.9 | 48–64 | 1×½ | today's trees ≈ this size |
| Landmark / ancient tree | 288–400 | 5–7 | 192–288 (6–9) | 2×1 trunk | one per area, a "weenie" |
| Cottage (1 storey) | 224 (208–256) | 3.9 (3.6–4.4) | 160–192 (5–6) | 5×3 or 6×3 | walls ≈104–112 px (1.8–1.9 H) + roof ≈96 |
| Tavern / inn (2 storeys) | 304–336 | 5.2–5.8 | 224–320 (7–10) | 7–10 × 4–5 | Stardew saloon 5.3 H, Pierre's 6.0 H |
| Tower (watch / wizard) | 288–352 | 5–6 | 96–128 (3–4) | 3×3 | Stardew silo / obelisk 4.7 H |
| Keep (main castle block) | 384–448 | 6.6–7.7 | 320–448 (10–14) | 10–14 × 6–8 | ≤ 450 px = one screen height |
| Castle complex | n/a | n/a | 30–50 tiles across | modular | ALttP Hyrule Castle ≈ 42 tiles wide |
| Curtain wall segment | 96–128 | 1.7–2.2 | 64 per module (2) | 2×1 (to 2×2) | face 64–96 + 32 battlement top |
| Low garden / town wall | 48–64 | 0.8–1.1 | 32–64 | 1–2 × ½ | |
| Ship (moored sailing ship) | 320–416 incl. masts | 5.5–7 | hull 384–512 (12–16) | deck 10–14 × 3–4 walkable | inference: no measured source |
| Rowboat | 48–64 | 0.8–1.1 | 96 (3) | 3×2 | inference |
| Dragon boss | body 192–256; span 384–480 | body 3.3–4.4; span 6.6–8.3 | ≤ 60% of the 800-px view | hurtbox ≈ 50–70% of sprite | inference: keep it readable on one screen |
| Street lamp (extra) | 128–144 | 2.2–2.5 | 16–24 | ½×½ | Stardew lamp ≈ 2.3 H |

### The three most important rules
1. **Scale everything from the hero's height and compress footprints, not doors.**
   - Door 1.1–1.2 H.
   - Trees about 3.5 H.
   - Cottage about 4 H.
   - Two-storey building 5–6 H.
   - Largest single sprite ≤ one screen height (~7.5 H).
   - Width and depth shrink far more than height. A cottage is 5–6 tiles wide, not 15+ hero-widths as in real life.
2. **Use one pixel density.**
   - Draw every world asset at the hero's 1:1 density.
   - Get large sizes from modular kits or stacked parts (roof, wall, door, chimney; canopy plus trunk), or from a bigger-canvas generator. Don't use 2× upscaling.
   - If you ever upscale, use integer steps only, apply it to a whole background class, and keep at most two densities on screen (Saint11).
3. **Collide on the footprint, sort by the base, fade whatever covers the hero.**
   - Collider = sprite width × about ⅓–½ of the sprite height (Stardew data). Trees collide on the trunk tile only.
   - Put the Y-sort origin on the ground-contact line.
   - Fade roofs and canopies to about 0.4 alpha while the hero is behind them (Stardew-style).

---

## 1. Measured ratios in acclaimed top-down / 3/4 games

### Takeaway
Across four 16-px-tile references (Stardew, ALttP, Minish Cap, Pokémon FRLG):
- A small one-storey house is 3.5–4.1 character-heights tall. Big buildings reach 5–6.
- Trees are 3.0–3.6 character-heights tall, except in Pokémon, where trees are 2×2-tile walls.
- Doors are 0.8–1.2 character-heights tall. The higher-resolution and modern games (Stardew, LPC, Eastward) sit at 1.0–1.2.
- Characters are 1.25–1.7 tiles tall. Emberdeep's 1.8 is nearest Stardew (1.7), so Stardew's ratios carry over almost directly. Stardew at 2× tile size ≈ Emberdeep.

### Cited findings

**Stardew Valley** (16-px tiles)
- **Character size.** Abigail's walking frames are 16×32; the visible body is 26–27 px tall and 12–14 px wide (measured). That makes the character ≈ 27 px = 1.7 tiles. — [Abigail sprite sheet (wiki)](https://stardewvalleywiki.com/File:Abigail-sprite-sheet.png)
- **Farm buildings at native size.** The paint masks are drawn at native size (measured, with H = 27):
  - Log/Plank/Stone cabin: 80×112. That is 4.1 H tall and 5 tiles wide.
  - Deluxe Coop: 96×111 (4.1 H).
  - Deluxe Barn: 112×112 (4.1 H).
  - Big Shed: 112×127 (4.7 H).
  - Stable: 64×96 (3.6 H).
  - Farmhouse: 144/145×144 (5.3 H).
  - The wiki previews are integer upscales and agree:
    - Silo 192×512 → 48×128 (4.7 H).
    - Obelisks 144×384 → 48×128.
    - Mill 192×387 → ≈64×129 (4.8 H).
    - Well 192×300 → ≈48×75 (2.8 H).
    - Greenhouse 224×320 → 112×160.
  - Source: [Category:Farm building images](https://stardewvalleywiki.com/Category:Farm_building_images)
- **Cabin anatomy** (gridded crop of the Log Cabin, measured):
  - Door ≈ 15×30 px (1.1 H).
  - Wall band from eaves to porch ≈ 49 px (1.8 H).
  - Roof ≈ 42 px (1.55 H).
  - Porch ≈ 16 px.
  - Source: [Log Cabin Stage 1](https://stardewvalleywiki.com/File:Log_Cabin_Stage_1.png)
- **Footprints** (from the wiki, against sprite size in tiles):

  | Building | Sprite (tiles) | Footprint (tiles) | Footprint depth as share of sprite height |
  |---|---|---|---|
  | Cabin | 5×7 | 5×3 | 43% |
  | Coop | 6×7 | 6×3 | 43% |
  | Barn | 7×7 | 7×4 | 57% |
  | Shed | 7×8 | 7×3 | 38% |
  | Stable | 4×6 | 4×2 | 33% |
  | Silo | 3×8 | 3×3 | 38% |
  | Mill | 4×8 | 4×2 | 25% |
  | Well | 3×5 | 3×3 | 60% |

  - Shipping bin 2×1; Fish pond 5×5.
  - The stable "covers a 2x4 tile area with the front two tiles passable".
  - Sources: [Farm building](https://stardewvalleywiki.com/Farm_building), [Modding:Buildings](https://stardewvalleywiki.com/Modding:Buildings)
- **Town buildings** (built from map tiles; measured on the 1:1 Pelican Town map):
  - Stardrop Saloon (the tavern): ≈112×144 px. That is 7 tiles wide and 5.3 H tall. Its door is 16×32 (1.2 H), plus a step.
  - Pierre's General Store (two storeys): ≈160×161 px, or 10×10 tiles (6.0 H). Its double glass door is ≈33×32 (1.2 H).
  - Community Center: ≈192×160 px, or 12×10 tiles (5.9 H). Its double door is ≈32×35.
  - Source: [Pelican Town map](https://stardewvalleywiki.com/File:Pelican_Town.png)
- **Trees** (measured):
  - The Mystic Tree's mature sprite is 48×96 (the oak/maple/pine shape): 3 tiles wide and 6 tiles tall, 3.6 H.
  - Fruit trees: 96×160 previews at 2× → 48×80 (3.0 H).
  - Mushroom tree: 144×240 at 3× → 48×80.
  - Large stump/log: 64×64 at 2× → 32×32 (≈1.2 H).
  - Sources: [Mystic Tree Stage 5](https://stardewvalleywiki.com/File:Mystic_Tree_Stage_5.png), [Apple Stage 5](https://stardewvalleywiki.com/File:Apple_Stage_5.png), [Large Stump](https://stardewvalleywiki.com/File:Large_Stump.png)
- **Small props on the town map** (measured):
  - Big town bush ≈ 44×47 px (≈1.7 H).
  - Picket fence about 16 px per post-tile and ≈31 px tall including the cap (≈1.1 H).
  - Street lamp ≈ 11×62 px (2.3 H).
  - Source: [Pelican Town map](https://stardewvalleywiki.com/File:Pelican_Town.png)

**Zelda: A Link to the Past** (SNES, 16-px tiles)
- **Character size.** Link's sprite is 16×23 (1.44 tiles). — [Zelda Wiki file](https://zeldawiki.wiki/wiki/File:ALttP_Blue_Link_Sprite.png)
- **Kakariko house** (measured on the 1:1 VGMaps map, with H = 23):
  - 96×80 px (6×5 tiles) = 3.5 H.
  - The wall band under the roof is only ≈24 px (1.0 H).
  - The door is ≈16×18–20 (0.8–0.9 H) under a ≈27-px arch.
  - The roof is about 70% of the sprite.
  - The large north house is ≈160×85 (10 tiles wide, 3.7 H).
  - Source: [VGMaps Kakariko](https://www.vgmaps.com/Atlas/SuperNES/LegendOfZelda-ALinkToThePast-LightWorld-KakarikoVillage.png)
- **Big round tree** (measured): 64×80 px (4×5 tiles) = 3.5 H.
- **Hyrule Castle** (measured):
  - It is not a sprite: it is built from tiles and spans ≈42 tiles (≈675 px), about 2.6 SNES screens wide.
  - The outer wall faces are only ≈2 tiles (≈32 px, 1.4 H).
  - The gate opening is ≈4 tiles wide.
  - Its bigness comes from footprint and repetition, not height.
  - Source: [VGMaps Hyrule Castle](https://www.vgmaps.com/Atlas/SuperNES/LegendOfZelda-ALinkToThePast-LightWorld-HyruleCastle.png)

**Zelda: The Minish Cap** (GBA, 16-px tiles)
- **Character size.** Link's sprite is 18×23. — [Zelda Wiki file](https://zeldawiki.wiki/wiki/File:TMC_Link_Sprite.png)
- **Hyrule Town house** (measured): ≈80×86 px (5 tiles wide) = 3.7 H. The door is ≈16 px wide, and the doorway with its frame is ≈24 px tall (≈1.0 H). — [VGMaps Minish Cap Hyrule](https://www.vgmaps.com/Atlas/GBA/LegendOfZelda-MinishCap-Hyrule.png)

**Pokémon FireRed/LeafGreen** (GBA, 16-px tiles)
- **Character size.** Red's overworld sprite is 16×20. — [Bulbagarden Archives](https://archives.bulbagarden.net/wiki/File:Red_FRLG_OD.png)
- **Buildings** (measured):
  - The player's two-storey house is ≈80×72 (5 tiles wide) = 3.6 H.
  - The door is one 16×16 tile (0.8 H).
  - Oak's Lab is ≈112×72 (7 tiles wide) = 3.6 H.
  - Source: [VGMaps Pallet Town](https://www.vgmaps.com/Atlas/GBA/Pokemon-FireRed&LeafGreenVersions-PalletTown.png)
- **Trees are the outlier.** The border trees are ≈2×2 tiles (≈32 px, ~1.6 H). In Pokémon, trees are walls rather than scenery.
- Gen 3 overworld characters use a 16×32 cell. — [blakecrosley.com (secondary)](https://blakecrosley.com/blog/pixel-art-world-on-iphone)

**Liberated Pixel Cup (LPC) style guide and base assets** (32-px tiles, the same grid as Emberdeep)
- **The spec says:**
  - "The general tile grid is 32x32 with (possible) sub tiles at 16x16."
  - "the basic size of a square object (eg a chair or a character) is a 32x32 area."
  - Characters are "approximately two and a half heads tall".
  - "The base should fit in a 32x48 space and the clothing should fit in 48x64 space".
  - Camera "top-down, roughly 60 degrees", orthographic.
  - Prop outlines are "a darker version of the current color… not black", while character outlines are black or near black.
  - Source: [LPC style guide](https://lpc.opengameart.org/static/LPC-Style-Guide/build/styleguide.html)
- **Measured from the base assets:**
  - The male walk-cycle body is 46–48 px tall in a 64×64 frame (1.45 tiles).
  - The house door is 32×48 (1.0 H).
  - Houses are a kit of 32-px wall, roof and window tiles (`tiles/house.png`), not a single sprite.
  - Trees come as separate `treetop.png` (round canopy ≈93×78) and `trunk.png` (trunk ≈63 px visible) sheets. Stacked, they make a tree ≈3 tiles wide and ≈130–140 px tall, about 2.8–3 H. The stacking is my inference.
  - Source: [LPC base assets](https://opengameart.org/content/liberated-pixel-cup-lpc-base-assets-sprites-map-tiles)

**Eastward** (ratios from Steam screenshots; ±10%)
- Doors are ≈1.1–1.2 H.
- A one-storey façade from eaves to ground is ≈1.3 H.
- A two-storey street building is ≈3 H.
- The subway-entrance building is ≈4.5 H.
- Source: [Eastward on Steam](https://store.steampowered.com/app/977880/)

**Chained Echoes** (Steam screenshot, ratio)
- A big broadleaf tree is ≥3.6 H (its top is cropped), with a canopy ≈3.9 H wide. — [Chained Echoes on Steam](https://store.steampowered.com/app/1229240/)

**RPG Maker MZ**
- Tiles are 48×48. Character images are "normally 48x48". The size can be changed, and older 32×32 assets look small. Doors are one tile by construction (my inference from the tile/event system). — [RPG Maker MZ help](https://rpgmakerofficial.com/product/MZ_help-en/01_11_01.html) (search summary)

**Other practitioner numbers**
- **Pixels (a web game) publishes its asset rules:**
  - NPCs ≈37–40 px tall.
  - Doorways ≈40 px tall, about 1.0–1.1× the NPC.
  - Interior walls 75–80 px.
  - House interior walls 96 px.
  - Ground tiles 32×32.
  - Art may be shown only at 1:1, 2:1 or 3:1, with a 128-px max per sprite.
  - Source: [Pixels UGC guidelines](https://help.pixels.xyz/en/articles/8064300-ugc-decoration-guidelines)
- **A secondary blog** says the player is usually 2–3 tiles tall and "a house is four or five times the player height rather than the eight or nine it would truly be". It also says a walkable door "must sit on a whole number of tiles". — [sprite-ai.art buildings guide](https://www.sprite-ai.art/gallery/buildings) (secondary, AI-tool site)

### Inferences
- **Character height in tiles:**

  | Game | Tiles tall |
  |---|---|
  | FRLG | 1.25 |
  | ALttP | 1.44 |
  | Minish Cap | 1.44 |
  | LPC | 1.45 |
  | Stardew | 1.7 |
  | Emberdeep | 1.8 |

- Emberdeep's hero is relatively large for its tile, like Stardew's. So Stardew's ratios are the best template: Emberdeep ≈ Stardew drawn at 32-px tiles, where Stardew's farmer would be 54 px.
- **Doors in one-tile-wide 16-px games** come out at 0.8–0.9 H because a 16-px door is shorter than a big-headed 23-px hero. Games with more pixels per character (Stardew, LPC, Eastward, Pixels) all land at 1.0–1.2 H.

---

## 2. Readability vs realism: what is shrunk and what is not

### Takeaway
The brief says buildings are "2.5–4× the character's height". This is confirmed with a correction:
- One-storey houses are 3.5–4.1 H in all four 16-px references.
- Big and two-storey buildings are 5–6 H.
- 2.5–3 H is the size of a well or shed, not a house.

Doors stay close to real life (1.0–1.2 H in modern games). Trees are compressed hard: real trees are about 9–14×, game trees 3–3.6×. Castles are compressed hardest, and are built as tiled complexes rather than tall sprites.

### Cited findings
- Slynyrd notes that in top-down games buildings are "often" "tiny on the outside, then magically become spacious when you step inside". He prefers "a believable scale in relation to the character sprites", and sizes houses "based on tile units". — [Slynyrd Pixelblog 22](https://www.slynyrd.com/blog/2019/10/21/pixelblog-22-top-down-character-sprites)
- A Game Developer design article:
  - "if you picked realistic proportions for characters you should stick to realistic building and object sizes"; stylized games can distort more.
  - Doorways must be big enough to fit characters.
  - "If your game has a top-down view, the head will overlap significant parts of the body."
  - Source: [Game Developer: In-game proportions and scale](https://www.gamedeveloper.com/design/design-tips-in-game-proportions-and-scale)
- Section 1 measurements (Stardew 4.1 H cabin, ALttP 3.5 H, Minish Cap 3.7 H, FRLG 3.6 H; doors 0.8–1.2 H; trees 3.0–3.6 H).

### Inferences (approximate real-world values, not sourced)
- **Real-world comparison** (person ≈1.75 m):

  | Item | Real size | Real ratio to person | Game ratio |
  |---|---|---|---|
  | Door | ≈2.0–2.1 m | 1.15–1.2× | about the same |
  | One-storey house ridge | ≈5–6 m | ≈3–3.4× | 3.5–4 H sprite |
  | Mature broadleaf tree | 15–25 m | 9–14× | ≈3.5× |
  | Castle keep | 20–30 m | 12–17× | built as a tile complex |

  - The house sprite is taller than the real ratio because in 3/4 view the sprite height also contains the roof's projected depth. The physical height is still compressed.
  - A house 10 m wide would be about 20 hero-widths. Games use 5–6 tiles.
- **Rule of thumb from the data:**
  - Keep human-interface things (doors, fences, steps, windowsills) at true scale relative to the hero.
  - Shrink widths and depths about 3–4×.
  - Shrink tall nature (trees, cliffs) and fortifications about 3–4× in height.
- **"Too small" smell test.** If the hero is taller than a house's wall band (the eaves), or as tall as a tree's trunk plus half the canopy, players read the world as a toy model. That is Emberdeep's current state: house 1.6 H, tree 1.8 H.

---

## 3. Pixel density: mixing the HD hero with 2×-scaled props, and building props bigger than the 128-px canvas

### Takeaway
Mixing a 1× hero with 2× props ("mixels") is widely considered a mistake. The hero defines the world's density: 1 art px = 1 world px.

If you must mix, the limits are:
- integer multiples only (2×, never 1.5×);
- at most two densities;
- the second density only on a separate layer or class of objects.

For Emberdeep, get bigger props by building them from several 1:1 pieces: a modular building kit, a stacked canopy plus trunk, or a tower base / middle / top. Alternatively, generate big props on a larger canvas. Reserve 2× art, if used at all, for far backdrops the hero never stands beside.

### Cited findings
- **Saint11 (Pedro Medeiros) on scaling:**
  - Mixing resolutions is "almost always a bad idea"; it makes "your grid… arbitrary".
  - If unavoidable: keep them on separate "canvases" (e.g. UI vs game); "Use integer multiples, like elements at 100% and others at 200%, but never at 150%"; "Do not mix more than two resolutions."
  - Scale only "in 100% increments", with nearest-neighbour filtering.
  - Source: [Saint11: Scaling pixel art](https://saint11.art/blog/scaling/)
- **Mixels:**
  - Mixels are "pixels of different sizes combined together… [or] clashing elements in a game". They are mostly a mistake ("the bane of your art").
  - Deliberate low-res effects (hearts, sweat drops, dust) are the accepted exception. The article notes mixels appear even in Stardew Valley.
  - Source: [yari-pixels: My fascination with mixels](https://yari-pixels.github.io/Articles/mixels.html)
- **Pixels** allows only 1:1, 2:1 and 3:1 display and never arbitrary resizing. — [Pixels UGC guidelines](https://help.pixels.xyz/en/articles/8064300-ugc-decoration-guidelines)
- **Outlines.** LPC asks for one consistent outline rule: dark-hue outlines on props, near-black on characters, all at one pixel scale. A 2× prop gets 2-px outlines next to the hero's 1-px outlines. — [LPC style guide](https://lpc.opengameart.org/static/LPC-Style-Guide/build/styleguide.html)
- **Modular buildings are the norm in tile games:**
  - LPC ships houses as a tile kit (measured above).
  - Stardew's town buildings live in map tile layers. The Buildings layer "block[s] movement", and the Front layer is "drawn on top of the player if the player is North of them". — [Stardew Modding:Maps](https://stardewvalleywiki.com/Modding:Maps)
  - ALttP and FRLG buildings are made of 16-px map tiles (VGMaps crops).
  - Slynyrd builds walls and doors from one shared tile design, with "universal corner pieces". — [Slynyrd Pixelblog 45](https://www.slynyrd.com/blog/2023/7/21/pixelblog-45-bricks-walls-doors-and-more)
  - Slynyrd: "Make sure all your objects adhere to the same projection rules." — [Slynyrd Pixelblog 21](https://www.slynyrd.com/blog/2019/9/18/pixelblog-21-top-down-objects)
- **Godot support:**
  - TileMap "patterns" let you "save premade patterns of tiles to place together in a go"; they are stored in the TileSet.
  - Scene-collection tiles let a tile be a whole scene.
  - Godot's tileset docs suggest splitting large objects into several tiles.
  - Sources: [Godot: Using TileMaps](https://docs.godotengine.org/en/stable/tutorials/2d/using_tilemaps.html), [Godot: Using TileSets](https://docs.godotengine.org/en/stable/tutorials/2d/using_tilesets.html)
- **Eastward** splits assets "like separate a building rooftop and the wall into two layers". — [Game Developer: Eastward](https://www.gamedeveloper.com/art/eastward-s-creators-share-insights-on-making-pixel-art-adventures)
- **Larger canvases exist in pixel-art generators.** PixelLab Pixflux goes up to 400×400 and Pixen up to 512×512. See this repo's earlier notes, `research_notes/Pixel art for better game graphics/ai_tools.md`, citing the [PixelLab API](https://pixellab.ai/pixellab-api).

### Inferences: options for Emberdeep's 128×128 generator, best first
1. **Modular building kit at 1:1.** Each piece fits in 128 px:
   - roof pieces: left gable, middle, right gable, or front gable 128 wide;
   - wall pieces 64–128 wide × 104–112 tall, with and without windows;
   - door frame 48×72;
   - chimney, porch or steps, corner posts, signboard.
   - Assemble them in a Godot `PackedScene` per building, or as a TileMap pattern on the 32-px grid.
   - A 224-px cottage is then about 96 roof + 112 wall + 16 base. A tavern adds a second wall row.
   - Palette-swap or recolour the kit per region.
2. **Stacked parts for tall single objects.** This is LPC's own trick:
   - tree = canopy (≤128×112) + trunk (≈48×96), drawn overlapping;
   - tower = base + repeatable middle + crenellated top;
   - keep = 2–3 wall rows + roof or battlement row + gate piece.
3. **Generate big assets on a bigger canvas at the same density.** Prompt the generator for "same pixel density as a 58-px character", then check that 1 art px = 1 world px.
4. **Last resort: 2× nearest-neighbour.**
   - Only for a whole class the hero never touches: distant mountains, a far castle silhouette, sky-island backdrops, parallax.
   - Integer 2× only. At most two densities on screen.
   - Redraw outlines at 1 px after upscaling, and add a 1× detail pass (texture, highlights) so the surfaces don't look like flat 2×2 blocks.
   - Never put a 2× door, fence or rock next to the 1× hero.
5. **Avoid 9-slice for world art.** Godot's NinePatchRect is a UI Control. In the world, use TileMap patterns or terrain sets instead. A 9-slice-like setup works for repeatable walls or roofs: left cap + repeatable middle + right cap.

---

## 4. Camera framing: tiles across and hero share of screen height

### Takeaway
- Reference games show 15–16 tiles across on handhelds and consoles, and about 30 on PC (Stardew at 1080p).
- The character is about 1/7 to 1/10 of the screen height.
- Emberdeep at 2× (25×14 tiles of 32 px, hero ≈1/7.8 of the height) is in the normal band. Don't change the camera to "fix" building size.

### Cited findings and derived numbers

| Game | Native view | Tile | Tiles visible | Character px | Character / view height |
|---|---|---|---|---|---|
| ALttP (SNES) | 256×224 | 16 | 16×14 | 23 | 10% (1/9.7) |
| Minish Cap (GBA) | 240×160 | 16 | 15×10 | 23 | 14% (1/7) |
| Pokémon FRLG (GBA) | 240×160 | 16 | 15×10 | 20 | 12.5% (1/8) |
| Stardew, 1080p at 100% zoom | 1920×1080 at a 4× art grid (64 px/tile) | 16 | 30×16.9 | 27×4 = 108 | 10% (1/10) |
| Slynyrd's top-down mockup | 480×270 | 16 | 30×16.9 | 2 tiles (32) | 12% (1/8.4) |
| **Emberdeep** | 800×450 (1600×900 at 2×) | 32 | 25×14 | 58 | **12.9% (1/7.8)** |

- Screen sizes for the SNES and GBA are standard. Character sizes are from section 1.
- **Stardew.** "four-pixel art grid" — [True Zoom mod](https://www.curseforge.com/stardewvalley/mods/true-zoom). The in-game zoom ranges 75–200%. — [Modder Guide](https://stardewvalleywiki.com/Modding:Modder_Guide/Game_Fundamentals)
- **Slynyrd:**
  - The sprite is "1 tile wide by 2 tiles tall".
  - 480×270 (4×) is "a good fit for my top down mockup made with 16x16px tiles" and "feels just right".
  - 320×180 (6×) is "quite chunky".
  - 640×360 is 3×.
  - Source: [Slynyrd Pixelblog 22](https://www.slynyrd.com/blog/2019/10/21/pixelblog-22-top-down-character-sprites)
- **Other canvases:**
  - Hyper Light Drifter is 480p art. — [GamingBolt interview](https://gamingbolt.com/our-game-is-480p-yeah-its-low-resolution-and-very-intentionally-so)
  - Sea of Stars 640×360 and Hyper Light Drifter 480×270, per a secondary blog. — [blakecrosley.com](https://blakecrosley.com/blog/pixel-art-world-on-iphone)
  - CrossCode is 568×320 native. — PCGamingWiki, via search summary; not fetched.
- **Phones.** One developer's iPhone layout targets about 20 tiles of 16 texels tall (320 texels), using an integer k = floor(pixelsTall ÷ 320). — [blakecrosley.com](https://blakecrosley.com/blog/pixel-art-world-on-iphone)

### Inferences
- **Phones.** Keep about 11–17 Emberdeep tiles of vertical view.
  - On a 1080-px-tall landscape phone, integer 2× gives 540 world px (~17 tiles; hero ≈ 1/9.3).
  - 3× gives 360 px (~11 tiles; hero ≈ 1/6.2).
  - Both are inside the reference band. Prefer an integer zoom over matching exactly 450 px.
- **Big objects against the view.** With the hero at screen centre, only about 225 world px of view lies above the hero's feet.
  - A 224-px cottage just fits when the hero stands at its door.
  - A 320-px tavern or 420-px keep is cut off at the top up close and reads whole from a few tiles south. That is desirable: it makes big things feel big.
  - Cap single sprites at about one view height (450 px). Anything bigger should be a modular complex, like ALttP's castle.

---

## 5. Collision footprint, Y-sort pivot, and roof or canopy occlusion

### Takeaway
- **Collision.** In 3/4 view, collide only the ground projection:
  - Buildings: full sprite width × the bottom ⅓–½ of the sprite height (Stardew's footprint depths are 25–60%, typically ~40%).
  - Trees: the trunk tile only.
- **Sorting.** Set every object's Y-sort origin at its ground-contact line, the bottom of the footprint.
- **Occlusion.** Make whatever covers the hero (roof, canopy, tall wall) fade to about 40% opacity, or split it onto a layer above the player. Emberdeep already has a see-through pass for trees and buildings (`godot/main.gd`, around lines 970–1045). Keep it, and widen its trigger area when the sprites grow.

### Cited findings
- **Saint11, Top Down Tricks:**
  - `order_in_layer = pos.Y + offset`; "the offset should be generally on the bottom of the collision box".
  - "Floating objects have the offset on the position they would touch the ground".
  - Break up vertical shapes into multiple objects, each with its own Y-sort; "place each offset where that part would hit the ground".
  - Collision is "like a ground projection of what it would be in 3-D".
  - "When not sure, a large collider can hide y-sorting issues".
  - Source: [Saint11 Top Down Tricks](https://saint11.art/img/pixel-tutorials/TopDownTricks.gif)
- **Godot:**
  - `y_sort_enabled`: "If true, this and child CanvasItem nodes with a higher Y position are rendered in front of nodes with a lower Y position." — [Godot CanvasItem](https://docs.godotengine.org/en/stable/classes/class_canvasitem.html)
  - TileMapLayer tiles have a per-tile **Y Sort Origin** ("The vertical offset to use for Y-sorting on each tile (in pixels)"). It only works with Y Sort Enabled, and quadrant batching doesn't apply when Y-sorted. — [Godot: Using TileMaps](https://docs.godotengine.org/en/stable/tutorials/2d/using_tilemaps.html), [Godot: Using TileSets](https://docs.godotengine.org/en/stable/tutorials/2d/using_tilesets.html)
- **Stardew footprints** (section 1 table), for example:
  - Cabin sprite 5×7 → footprint 5×3.
  - Stable "2x4 tile area with the front two tiles passable".
  - Source: [Farm building](https://stardewvalleywiki.com/Farm_building), [Modding:Buildings](https://stardewvalleywiki.com/Modding:Buildings)
- **Stardew map layers:**
  - Buildings layer = collision.
  - Front layer = drawn over the player "if the player is North of them".
  - AlwaysFront = always over the player (foliage cover).
  - Source: [Stardew Modding:Maps](https://stardewvalleywiki.com/Modding:Maps)
- **Stardew fading.** Farm buildings and trees turn see-through when you walk behind them. Players asked for a mod to turn the building fade off. The Transparency Settings mod exposes TileDistance and MinimumOpacity (example value 0.4, where 0 is invisible and 1 is opaque), plus a "BelowPlayerOnly" option. — [Stardew forum thread](https://forums.stardewvalley.net/threads/mod-to-turn-off-transparency-of-farm-buildings.30012/latest), [TransparencySettings README](https://github.com/Esca-MMC/TransparencySettings)
- **Eastward.**
  - The world is laid out so the player is never "unintentionally obscured behind the environment".
  - Rooftop and wall are separate layers.
  - Elevation and staircases let the player "move behind buildings without being totally obscured".
  - Source: [Game Developer: Eastward](https://www.gamedeveloper.com/art/eastward-s-creators-share-insights-on-making-pixel-art-adventures)

### Inferences (Godot 4 recipe)
- **Pivot.** For every Sprite2D prop, set `centered = false` and `offset = Vector2(-w/2, -h)`. The node position is then the bottom centre: the hero's feet, the trunk base, or the front wall's base line. Put all of them under one `y_sort_enabled` parent.
- **Footprint collider.** Use a `StaticBody2D` rectangle anchored at that pivot:
  - Cottage: 160–192 wide × 80–96 deep (2.5–3 tiles).
  - Tavern: 4–5 tiles deep.
  - Tree: about 24–32 × 12–16 at the trunk.
  - Fence: 32 × 8–12.
  - Inset 2–4 px on each side so the hero can brush past corners.
- **Wide buildings.** A wide building can still sort wrongly against the hero standing at its side, because a single Y-sort point stands for the whole sprite. Two fixes, often combined:
  - split the building into wall and roof parts with their own pivots (Saint11, Eastward);
  - give the roof part a higher `z_index` and fade it.
- **Fade trigger.** Use an `Area2D` covering the region behind the building: footprint top edge up to the roof top. On hero enter, tween `modulate.a` to about 0.4–0.5 over about 0.15 s, and restore on exit. Stardew-style "below player only" logic prevents fading when the hero is in front.
- **Doors.**
  - Doors are triggers in the front wall at footprint depth 0.
  - Keep doors on whole tiles: a 32-px-wide door on the 32-px grid. That matches sprite-ai.art's tile-alignment advice and LPC's 32×48 door.

---

## 6. How the Emberdeep targets were derived

### Takeaway
Each target takes the median of the measured ratios, converted to the 58-px hero, then rounded to 16- or 32-px steps so footprints sit on the 32-px grid. Where no game measurement exists (ship, dragon), the size is a design inference constrained by the 800×450 view.

### Derivation per asset (H = 58 px)

**Door**
- Reference: Stardew 1.1–1.2 H; LPC 1.0; Eastward 1.1–1.2; Pixels ≈1.05.
- Target: 64 px (2 tiles) = 1.1 H.
- Width: at least the hero's width + 4 px, so 32–40. That is one tile, like Stardew and LPC.

**Cottage**
- Reference: Stardew cabin 4.1 H; ALttP 3.5; Minish Cap 3.7; FRLG 3.6.
- Target: 3.6–4.4 H = 208–256 px; pick 224 (7 tiles).
- Width: 5–6 tiles, like Stardew (5) and ALttP (6).
- Wall band: Stardew 1.8 H → 104–112 px.
- Footprint: 5×3 or 6×3 (Stardew cabin 5×3).
- Today's 93×71 px house has to grow about 2.4× in each dimension.

**Tavern / inn**
- Reference: Stardew saloon 5.3 H; Pierre's 6.0; Community Center 5.9.
- Target: 304–336 px, 7–10 tiles wide, footprint 7–10 × 4–5.

**Tree**
- Reference: Stardew 3.0–3.6 H; ALttP 3.5; LPC ~2.8–3; Chained Echoes ≥3.6.
- Target: 192–208 px (3.3–3.6 H).
- Canopy: 3–3.5 tiles. Stardew uses 3 tiles at 1.7 tiles per hero; ALttP uses 4 at 1.44.
- Collider: trunk tile only.
- Today's 100–107 px trees work as saplings.

**Tower**
- Reference: Stardew silo and obelisks 4.7 H at 3 tiles wide.
- Target: 288–352 px (5–6 H), 3–4 tiles wide, footprint 3×3.

**Keep**
- Bigger than the tavern, but at most one view height (450 px).
- Target: 384–448 px (6.6–7.7 H), 10–14 tiles wide.
- Today's 212-px keep (3.7 H) is cottage-sized.

**Castle complex**
- Reference: ALttP ≈42 tiles across with wall faces ≈1.4 H.
- Target: 30–50 tiles across, built from a curtain-wall kit (96–128 px; face 64–96 + top 32), towers, gatehouse and keep.
- Gate opening: 3–4 tiles wide × 1.7–1.9 H.

**Fence**
- Reference: Stardew town picket ≈1.1 H; Stardew's tall fences hide characters less because they are thin.
- Target: 0.7–0.8 H (40–48 px), so the hero's head and shoulders show behind it in a dark palette.

**Bushes**
- Reference: Stardew big town bush ≈1.7 H; ALttP liftable bushes 16 px (0.7 H).
- Target: small 0.55–0.7 H, large 1.1–1.4 H.

**Rocks**
- Reference: ALttP and Stardew small stones are one tile (0.6–0.7 H); Stardew boulder and large stump 32 px (≈1.2 H).
- Target: small rock 24–40 (keep the current 30–40), boulder 56–64, outcrop 96–128.

**Ship** (inference)
- Use building-style compression: real hulls are 20–40 m (11–23× a person); game hulls 12–16 tiles (6.6–8.8 H).
- Mast height ≤ one view height.
- Walkable deck 10–14 × 3–4 tiles.
- Build it modularly: bow, mid-hull (repeatable), stern, masts and sails as separate y-sorted parts, so it fits the 128-px canvas.

**Dragon boss** (inference)
- Body 3.3–4.4 H (192–256 px).
- Span or length 6.6–8.3 H (384–480 px), at most about 60% of the 800-px view width, so the hero has room to dodge.
- Hurtbox about 50–70% of the sprite.
- Build it from parts at 1:1 (head, neck, body, wings, tail), each ≤128 px, animated as a rig. That also gets around the canvas limit.
- Anecdote only: one itch.io developer reports bosses "around 100px while the small enemies are from 20px to 40px". — search summary of an itch.io thread (not verified)

---

## Gaps and caveats
- **No measurements found** for CrossCode, Sea of Stars, Hyper Light Drifter, Moonlighter, Children of Morta, Octopath Traveler, Graveyard Keeper, Core Keeper or Necesse.
  - The Spriters Resource was blocked.
  - Developer posts I found give canvas sizes only.
  - Octopath Traveler II's director said the team "upped everyone's height" to support more animation (Unreal Engine interview, search summary).
- **Eastward and Chained Echoes** ratios come from compressed promotional screenshots (±10%), not from art files.
- **The LPC tree height** (~130–140 px) assumes the usual canopy-over-trunk stacking. The sheets are separate.
- **The Stardew fence height** (≈31 px including cap) was hand-read from one map spot. Player-placed fences may differ.
- **No sourced rule** was found for ship or boss sizes in top-down games. Those rows are design inferences.
- **Real-world size comparisons** in section 2 are approximate common values, not sourced.
- **ConcernedApe, Pixpil and Sabotage** have not published concrete prop-to-character size rules that I could find. AdamCYounis and Brandon James Greer are video-only (YouTube), and were not accessible here.
