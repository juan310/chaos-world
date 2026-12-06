# Pixel-art environments, tiles, lighting and atmosphere (lessons from acclaimed games)

Scope: implementable lessons for (a) a top-down / 3/4-view dark dungeon RPG (16px tiles, HTML canvas, custom per-tile light map) and (b) a 2D pixel-art open-world dinosaur survival game in Godot 4 (biomes, day/night, base building).

Research note: about 18 tool calls. Primary or near-primary sources were found for Dead Cells, Eastward, Children of Morta, Sea of Stars (press interviews only), Hyper Light Drifter (palette philosophy only), Octopath Traveler, Terraria (lighting modes), Godot 4 2D lighting docs, Slynyrd Pixelblog, Boris the Brave's tileset classification and an 80.lv lighting breakdown (Nectarmancer). **No technical sources were found this session for Enter the Gungeon, Blasphemous, CrossCode, Noita, Core Keeper, Graveyard Keeper, Moonlighter or Starbound.** Those games appear only under Gaps. Everything under "Inferences" is a recommendation reasoned from the cited findings. None of it is a confirmed fact about any game.

---

## 1. 3/4 top-down tile conventions (wall height, wall tops, autotiling, transitions, repetition, contact shadows/AO, depth sorting)

### Takeaway
At 16x16 the 3/4 convention is a bright wall top plus a darker, shorter-reading wall face of roughly one tile (16px) or more. Autotiling has well-defined minimum sets: 16 tiles for a corner-based marching-squares set and 47 for a full edge+corner "blob" set. Sources say little about per-pixel wall height, contact shadows and AO, so those items are inferences.

### Cited Findings
- Slynyrd (Raymond Schlitter) treats 16x16 as "the most balanced" tile size, with enough room for detail and small enough for efficient production. His interiors use a 3/4 top-down projection, furniture drawn on the same 16x16 grid so it breaks into tiles, and stairs scaled to the character sprites and the wall height. Railing tiles sit on a separate layer above the stair tiles, an early example of layering tall objects above the player. All colours come from one palette (Mondo). — [Slynyrd Pixelblog 35: Top Down Interiors](https://www.slynyrd.com/blog/2021/11/30/pixelblog-35-top-down-interiors)
- Slynyrd's walls tutorial works on 16x16 tiles. It notes that the top face of a wall is brighter than its sides, so side-wall brick courses should usually be drawn shorter, foreshortened. (From a search-result summary; the full page was not fetched.) — [Slynyrd Pixelblog 45: Bricks, Walls, Doors](https://www.slynyrd.com/blog/2023/7/21/pixelblog-45-bricks-walls-doors-and-more)
- One indie developer kept wall faces exactly one 16px tile high for consistency. This is a single practitioner data point, not a standard. — [itch.io post](https://itch.io/post/754022)
- OpenGameArt hosts a "perspective walls template" for 3/4 wall construction, a reusable reference for wall-top/wall-face tile layouts. — [OpenGameArt: perspective walls template](https://opengameart.org/content/perspective-walls-template)
- Autotile set sizes, from Boris the Brave's classification:
  - Marching squares with 2 values per corner (S-V2): **16 tiles**, indexed by summing a power of 2 for each "on" corner. With rotation and mirroring it drops to **6**.
  - 2-edge Wang tiles (S-E2): **16 tiles**, indexed by edges.
  - **Blob (S-V2E2): 47 drawn tiles** out of 256 neighbour combinations, using both edges and corners. With rotation and mirroring it drops to **16**.
  - 3-value marching squares (three terrains meeting at corners): **81 tiles**, or 22 with rotation and mirroring.
  - Triangle 2-value set with rotation and mirroring: as few as **4**.
  - The article notes that two tilesets with the same classification can behave differently. Some require matching corners, others allow any neighbour. It also notes that autotilers usually let you paint cells and infer the edges and vertices.

  — [Boris the Brave: Classification of Tilesets](https://www.boristhebrave.com/2021/11/14/classification-of-tilesets/)
- Eastward (3/4 view) handles occlusion of tall objects through level layout. The fixed camera means "the world must be arranged so the player is never hidden behind the environment." The team uses verticality, staircases and elevation so foreground elements don't block background ones and the player can move behind buildings without being fully obscured. Assets are split by structure, such as rooftop and wall on separate layers. — [Game Developer: Eastward's creators share insights](https://www.gamedeveloper.com/art/eastward-s-creators-share-insights-on-making-pixel-art-adventures)

### Inferences
- **Wall construction for the canvas dungeon (a):**
  - Treat each wall cell as two parts: a wall-top tile drawn at the wall's own cell, and a wall-face strip drawn into the floor cell(s) south of it.
  - Use a 16px face (one tile) as the baseline, per the itch.io data point and Slynyrd's 16x16 practice. Use 24 to 32px (1.5 to 2 tiles) only if characters are taller than about 24px, so walls don't read as knee-high.
  - Make the top 1 to 2 value steps lighter than the face (Slynyrd).
  - Foreshorten brick courses on the face to about 3 to 4px. Courses on the top can be wider.
- **Autotiling:**
  - Use the **47-tile blob** for wall tops and pits, where inner corners matter.
  - Use the **16-tile corner (marching-squares) set** for floor-to-floor transitions such as dirt to grass, or water edges.
  - A "dual grid" (marching squares on a grid offset by half a tile, so each visible tile samples 4 terrain cells) gets every transition from 16 tiles, or 6 with symmetry. Note that dual grid itself was **not** covered by the fetched source.
  - Corner bitmask: NW=1, NE=2, SE=4, SW=8 gives a 0 to 15 index.
  - Blob: an 8-neighbour bitmask with corners masked off unless both adjacent edges are set reduces 256 cases to 47.
- **Godot 4 (b):** TileSet "terrains" are the native autotiler. "Match Corners and Sides" mode corresponds to the 47-blob and "Match Corners" to the 16-tile corner set. These mode names come from Godot docs knowledge and were not fetched this session.
- **Transitions between more than 2 terrains:** Avoid authoring 81-tile 3-value sets (Boris). Instead, use a **priority/layering order**: each terrain is a separate 16-tile overlay drawn over the lower-priority one, for example water < sand < dirt < grass. That costs 16 tiles per terrain instead of combinatorial growth.
- **Contact shadows and AO (none found in sources; recommendation):**
  - Bake a 1 to 3px darker row along the floor where it meets a wall face. Make it either a floor variant chosen by the autotiler, or a separate semi-transparent "AO decal" layer drawn after floors and before walls.
  - Under tall objects (pillars, trees, dinos), draw a dark ellipse sprite about 60 to 80% of the base width at 25 to 50% alpha, snapped to the pixel grid.
- **Breaking repetition:**
  - Give floor tiles 3 to 6 variants chosen by a hash of (x, y), not random-per-frame, so the pattern is stable.
  - Keep the "plain" variant most common, about 70%.
  - Scatter decals (cracks, bones, moss, puddles, blood) on a separate layer at low density.
  - Tie clutter density to the room's story ("lived-in", per Eastward's "sense of history").
- **Depth sorting:** Sort tall sprites by their **foot Y**, the bottom of the base, not their top. Split tall props (Eastward roof vs wall; Slynyrd railings on an upper layer) into a ground part drawn in the floor pass and an overhang part drawn after characters. When the player is behind an overhang, fade it to about 50% alpha or cut it out.

### Gaps
- No primary source gave a definitive "wall face = N px" standard for commercial 16px 3/4 games. For example, I found nothing measured from Enter the Gungeon, Moonlighter or Graveyard Keeper.
- No fetched source covered AO or contact shadows at wall bases in pixel art, or decal/variant ratios.
- The dual-grid autotiling technique and Godot 4 terrain-mode details were not verified from a fetched source this session.

---

## 2. Case studies: what makes each game's environments and lighting look good

### Takeaway
The most consistent pattern across the documented games (Dead Cells, Eastward, Sea of Stars, Children of Morta, Octopath) is hand-made pixel art plus modern dynamic lighting. Lighting does the mood and recolouring work, and the art pipeline is built around that lighting from day one, usually with normal or bump maps. Hyper Light Drifter shows the other approach: strong per-area palettes with a focus on silhouette and readability.

### Cited Findings
**Dead Cells (Motion Twin)**
- Backgrounds and decor are hand-drawn pixel art, then "redrawn in normal maps." The normal maps feed a "dynamic 3D lighting system to create different tints and reliefs." Example: "a torch on the left of a statue will light up the statue from the correct direction." — [80.lv: Interview with the developers of Dead Cells](https://80.lv/articles/interview-with-the-developers-of-dead-cells)
- Biome mood is changed **through lighting rather than redrawing**: this "is how we are able to change the entire ambience of our levels without having to redraw all of the elements in the decor." Cohesion across biomes comes from "a saturated pallet, Celtic architecture/environments and alchemy." The stated goal is "neo-retro": classic pixel base plus modern lighting. — [80.lv interview](https://80.lv/articles/interview-with-the-developers-of-dead-cells)
- Characters are 3D-animated. Each frame is exported to PNG **with its normal map**, and volume is rendered with "a basic toon shader." (Quoted via a search-result excerpt of Thomas Vasseur's write-up.) — [80.lv: Case study, Dead Cells character art pipeline](https://80.lv/articles/case-study-dead-cells-character-art-pipeline)

**Eastward (Pixpil)**
- "Shader textures and lighting systems in our custom engine (Maoi)" convey atmosphere, weather and time of day. Dawn and dusk use "intricate fog layers and sunlight beams breaking through the landscape." — [Game Developer](https://www.gamedeveloper.com/art/eastward-s-creators-share-insights-on-making-pixel-art-adventures)
- Eastward is "a 3D game with a 2D perspective." Aseprite assets are split by structure (roof, wall), rebuilt in a 3D environment, and **hand-painted on the bump map, one by one, so they light correctly**. — [Game Developer](https://www.gamedeveloper.com/art/eastward-s-creators-share-insights-on-making-pixel-art-adventures)
- The lighting is "basically general deferred shading, which enables our designer to put more lights into the level" and adjust ambient tones for mood. — [Red Bull: Eastward interview](https://www.redbull.com/my-en/eastward-interview)
- "Lighting is one of the most peculiar features of Eastward. It makes the whole game literally glow." It works with the palette to give a modern take on an old-school Final Fantasy look. — [80.lv: Eastward](https://80.lv/articles/eastward-charming-chinese-pixel-art-adventure)
- The asset pipeline imports layered Aseprite files directly into the engine. — [Film Stories preview](https://filmstories.co.uk/gaming/eastward-preview-a-promising-pixel-post-apocalypse/)

**Sea of Stars (Sabotage Studio)**
- Sabotage built a custom render pipeline for dynamic lighting. Objects cast shadows that move as the light moves, and magic lights up the surroundings, instead of the palette swaps older games used for day and night. The heroes' sun and moon powers change the time of day on the fly as a gameplay mechanic. Dynamic lighting was worked on from the start of development (2018). Thierry Boulanger said all assets "have to answer to the technical needs of the dynamic lighting." (All of this comes from press interviews and previews summarised by search, not a technical postmortem.) — [MobileSyrup interview with Thierry Boulanger](https://mobilesyrup.com/2023/09/11/sea-of-stars-level-design-sabotage-studio-thierry-boulanger-interview/); [PC Gamer](https://www.pcgamer.com/sea-of-stars-is-a-gorgeous-retro-rpg-from-the-makers-of-the-messenger); [TechRaptor: day-night cycle clip](https://techraptor.Net/gaming/news/sea-of-stars-gameplay-clip-shows-day-night-cycle)

**Children of Morta (Dead Mage)**
- The pixel animations are stretched to HD resolution, "about 4 times to fit the full HD screen," so that **lighting runs at full HD resolution** like a normal 2D game rather than at pixel resolution. — [TechRaptor: How Dead Mage created the art for Children of Morta](https://techraptor.net/content/how-dead-mage-created-the-art-for-children-of-morta)
- Dead Mage describes its look as "hand painted pixel art and frame by frame animations partnered with modern lighting techniques." — [childrenofmorta.com](https://childrenofmorta.com)
- I could not confirm whether Children of Morta uses normal maps.

**Hyper Light Drifter (Heart Machine)**
- Each environment uses "a striking and specific palette" to highlight landmarks. — [Game Informer](https://gameinformer.com/games/hyper_light_drifter/b/playstation_vita/archive/2014/03/14/developer-covers-key-aspects-hyper-light-drifter.aspx)
- Alx Preston prioritises colour and silhouette. Contrast and atmosphere shape first impressions, and characters must stay readable at low resolution. A dark, saturated palette helped create an unreal feel. — [Automaton interview (JP)](https://automaton-media.com/articles/interviewsjp/20170525-47328/)
- Preston explores bright, saturated, neon or muted palettes to express a mood or theme. Dungeons and overworld mix light and dark colours inspired by 16-bit palettes. — [Game Developer: Road to the IGF, Hyper Light Drifter](https://gamedeveloper.com/design/road-to-the-igf-heart-machine-s-i-hyper-light-drifter-i-); [Game Developer: The ultra-modern stylings of HLD](https://gamedeveloper.com/business/the-ultra-modern-stylings-of-hyper-light-drifter)

**Octopath Traveler / HD-2D (Square Enix, Acquire)**
- HD-2D is flat 2D pixel-art characters in "almost entirely 3D" backgrounds, and matching the two was the hard part. Battle effects felt lacking until the team **added point lights alongside the effects**, so effects light the scene. Octopath II added dynamic day/night lighting and camera rotation (about 90 degrees in some battle effects, 180 degrees in some events). — [Unreal Engine: Octopath Traveler HD-2D spotlight](https://www.unrealengine.com/spotlights/octopath-traveler-s-hd-2d-art-style-and-story-make-for-a-jrpg-dream-come-true); [Unreal Engine: Octopath Traveler II interview](https://www.unrealengine.com/developer-interviews/octopath-traveler-ii-builds-a-bigger-bolder-world-in-its-stunning-hd-2d-style)
- No source detailed Octopath's depth-of-field, tilt-shift or bloom settings.

**Terraria (Re-Logic)**
- **Retro** mode calculates light **per tile**, giving a blocky look, and renders all light white. **Trippy** is per-tile with colour. The default **Color** mode calculates light on "pixel clusters smaller than tiles," so transitions are smoother. Retro and Trippy are cheaper and "can easily increase framerate." Some effects (Blood Moon red tint, desert and underworld heat distortion) only run in Color/White modes. — [Terraria Wiki: Lighting mode](https://terraria.wiki.gg/wiki/lighting_mode); [Terraria Fandom: Lighting mode](https://terraria.fandom.com/wiki/Lighting_mode)

**Other related examples**
- The Siege and the Sandfox (Unreal) uses **hand-drawn** normal maps on pixel art. Developers noted that quick auto-generated normals on pixel art "generally look poor" and that normal mapping can remove some of the "purity" of the pixel aesthetic. — [Game Developer: Hand-drawn normal maps in The Siege and the Sandfox](https://gamedeveloper.com/art/adding-depth-to-2d-with-hand-drawn-normal-maps-in-i-the-siege-and-the-sandfox-i-); [Unreal forums thread](https://forums.unrealengine.com/t/the-siege-and-the-sandfox-a-stealthvania-set-in-an-ancient-desert-kingdom/59803/18)
- The Instant Dungeon developer says the "cheat" to its retro look "is definitely the lighting system": a modern deferred lighting system simplified to what's needed for 2D. — [IndieDB: Instant Dungeon tech talk](https://www.indiedb.com/games/instant-dungeon/features/instant-dungeon-tech-talk-1-art-and-lighting)

### Inferences
- **Lesson for both projects:** draw tiles in a fairly neutral, mid-value palette and let **lighting provide mood and zone recolouring**, as Dead Cells does. A flat-lit tileset can then serve several dungeon depths or biomes through ambient colour and light-colour changes alone.
- **(a) Dungeon:**
  - Spell and attack effects should write into the light map, the Octopath point-light-on-effects lesson. Fireballs, sword sparks and loot glow each add a temporary coloured light for a few frames.
  - The torch-direction cue from Dead Cells can be faked without normal maps. Brighten the torch-facing side of wall faces, the wall face south of a torch row, using the light map gradient per tile.
- **(b) Survival game:** Sea of Stars and Octopath show that day/night should be real light, not a palette swap. In Godot 4 this maps to CanvasModulate for the ambient, a DirectionalLight2D for sun and moon, and PointLight2D for campfires and torches (see section 3). Base-building torches then become meaningful at night.
- Choose a lighting resolution deliberately. Children of Morta deliberately lights at HD resolution (smooth). Terraria's Retro/Trippy and the Godot docs' snapping approach keep light on the pixel or tile grid (crisp). For a 16px dark dungeon whose light map is already per-tile, the Terraria evidence suggests per-tile is a valid, cheap, readable style. Sub-tile interpolation (Terraria's Color mode) is the upgrade path.

### Gaps
- No technical sources found for **Enter the Gungeon** (lighting, depth sorting), **Blasphemous** (palette, parallax), **CrossCode** (3/4 elevation tiles), **Noita** (per-pixel simulation lighting, fog of war), **Core Keeper** (dark caves, light radius), **Graveyard Keeper**, **Moonlighter**, **Starbound** biomes. The report should not make claims about these games' techniques without another source.
- No technical postmortem for Sea of Stars' lighting pipeline (normal maps? shadow method?) was found. Only press coverage.
- The full Vasseur Dead Cells deep-dive text was not retrieved (the mirror URL was wrong). Details such as toon-shade step counts or render resolution are unknown.

---

## 3. Dynamic lighting for pixel art (normal maps, low-res light maps, banding vs smooth, coloured/additive light, pixel-perfect snapping, 2D shadows, day/night grading, flicker)

### Takeaway
Normal-mapped pixel art works when the normals are hand-painted or carefully authored, as in Dead Cells, Eastward and The Siege and the Sandfox. Auto-generated normals often look smooth and "un-pixel". Godot 4 provides the full toolkit. One key fact: lights render at viewport resolution, so pixel-perfect lighting needs a shader that snaps the light and shadow vertex to the pixel grid.

### Cited Findings
- **Godot 4 2D lighting essentials:**
  - **CanvasModulate** sets the ambient colour for unlit areas. Without it, lights only brighten an already fully lit scene.
  - **PointLight2D**: texture sets size and falloff (a radial GradientTexture2D gives custom falloff), plus Texture Scale, Offset (moves the light texture without moving shadows) and Height (normal-mapped surfaces only).
  - **DirectionalLight2D** (sun/moon): Height runs 0 to 1. Max Distance culls shadows. Shadows are always infinitely long; for finite shadows, write a custom shader that reads the **2D SDF**.
  - **Blend modes**: Add (default), Subtract (negative lights), Mix.
  - Range Z/Layer min/max, Item Cull Mask.

  — [Godot docs: 2D lights and shadows](https://docs.godotengine.org/en/stable/tutorials/2d/2d_lights_and_shadows.html)
- **Godot shadows:** Use LightOccluder2D polygons. They can be auto-generated from a Sprite2D or taken from a TileMapLayer. Shadow filter **None** is "fastest, with blocky edges suited to pixel art". PCF5 is soft. PCF13 is softest and expensive, for a few lights only. A higher Filter Smooth can cause banding. Shadow colour alpha sets tint strength. — [Godot docs](https://docs.godotengine.org/en/stable/tutorials/2d/2d_lights_and_shadows.html)
- **Godot normal/specular maps:** Assign them through a **CanvasTexture** (diffuse, normal, specular, shininess). After enabling normals, lights look weaker, so raise Height and Energy. The docs name **Laigter** as a tool for generating normal and specular maps. — [Godot docs](https://docs.godotengine.org/en/stable/tutorials/2d/2d_lights_and_shadows.html)
- **Pixel-perfect lighting in Godot:** "Lighting and shadows are computed at the Viewport's pixel resolution, not the sprite texture's resolution," and nearest filtering doesn't pixelate them. To pixelate, use a canvas_item shader that snaps `LIGHT_VERTEX` and `SHADOW_VERTEX` to a grid with `floor()` and a `pixel_size` uniform. — [Godot docs](https://docs.godotengine.org/en/stable/tutorials/2d/2d_lights_and_shadows.html)
- **Cheap fake lights in Godot:** Additive sprites (Sprite2D + CanvasItemMaterial set to Add) are "much faster than lights." They suit bullets and explosions and can be animated with AnimatedSprite2D. Trade-offs: they don't light fully dark areas, cast no shadows and ignore normal maps. — [Godot docs](https://docs.godotengine.org/en/stable/tutorials/2d/2d_lights_and_shadows.html)
- **Normal maps on pixel art, cautions:**
  - General normal-map generation methods "may not yield correct results" on pixel art because of style specifics. — [arXiv 2212.09692: Normal map generation techniques for pixel art](https://arxiv.org/pdf/2212.09692v1.pdf)
  - Normal-mapped pixel art can produce a "very high res lit object, which looks smooth, but it does not resemble any hand-drawn pixel art." — [Unreal forums: Siege and the Sandfox thread](https://forums.unrealengine.com/t/the-siege-and-the-sandfox-a-stealthvania-set-in-an-ancient-desert-kingdom/59803/18)
  - Dead Cells hand-redraws normal maps for its backgrounds ([80.lv](https://80.lv/articles/interview-with-the-developers-of-dead-cells)). Eastward hand-paints bump maps one by one ([Game Developer](https://www.gamedeveloper.com/art/eastward-s-creators-share-insights-on-making-pixel-art-adventures)).
- **Toon-banded lighting:** Dead Cells renders character volume with "a basic toon shader" from per-frame normal maps ([80.lv](https://80.lv/articles/case-study-dead-cells-character-art-pipeline)). An Unreal developer copying the approach wrote a toon shader that **reduced the number of tones per shadow** and applied it only to selected actors. (Search excerpt.) — [Unreal forums: 32-bit side scroller from 3D assets](https://forums.unrealengine.com/t/achieving-a-32-bit-2d-side-scroller-from-3d-assets/74644.md)
- **Alternative to normal maps, baked directional edge maps (Nectarmancer, Unity):**
  - An editor script pre-bakes an **edge map** per sprite. Shader-time edge detection cost "8 times extra reads per pixel."
  - Edge direction is stored in the **4 colour channels**, so lighting can ignore edges facing away from the light. For example, the bottom edges of a character lit from above stay dark.
  - The team wrote a custom light system with only point and directional lights, sent to the GPU as a structured buffer.

  — [80.lv: Pixel art lighting in Nectarmancer](https://80.lv/articles/how-pixel-art-lighting-was-set-up-in-seamless-world-of-nectarmancer)
- **Per-tile vs sub-tile light:** Terraria's per-tile Retro/Trippy lighting reads as blocky but is cheaper. Its Color mode uses sub-tile clusters for smooth transitions. — [Terraria Wiki](https://terraria.wiki.gg/wiki/lighting_mode)
- **Resolution choice:** Children of Morta lights at roughly 4x upscaled full HD for smooth lighting. — [TechRaptor](https://techraptor.net/content/how-dead-mage-created-the-art-for-children-of-morta)

### Inferences
- **(a) Canvas per-tile light map, a concrete recipe:**
  1. Compute light per tile, flood-fill or BFS from sources with falloff, as Terraria does. Store RGB per tile for coloured light. This matches Terraria's "Trippy" style.
  2. **Upsample to sub-tile** for smoothness without losing crispness. Render the light map at 4x4 or 8x8 cells per tile (4px or 2px cells) by bilinearly interpolating the tile-corner values, then **quantise** each cell to 4 to 6 bands. This sits between Terraria's Retro and Color modes and keeps the result on the art's pixel grid.
  3. Hide banding edges with a **4x4 Bayer ordered dither** at band boundaries, threshold `band = floor(v*N + bayer[x&3][y&3]/16)`. Dither in world space, not screen space, so the pattern doesn't swim when the camera moves.
  4. Composite the dark with `globalCompositeOperation = 'multiply'` on a pre-scaled light canvas drawn with `imageSmoothingEnabled = false`. Composite glows (embers, magic) with `'lighter'` (additive). Draw the light canvas at native pixel resolution and scale the whole frame with nearest-neighbour, so light cells never form "mixels".
  5. Never let the ambient fall to pure black. Keep a floor of about 5 to 10% with a cool tint, so silhouettes stay readable (HLD's readability priority).
- **(b) Godot 4 recipe:**
  - CanvasModulate drives the day/night ambient: animate its colour from a Gradient keyed on time of day.
  - DirectionalLight2D for sun and moon, with shadows enabled, filter None.
  - PointLight2D with a stepped or posterised GradientTexture2D (for example 4 hard rings) for campfires and torches.
  - LightOccluder2D from TileMapLayer for walls and base structures.
  - Apply the docs' `LIGHT_VERTEX`/`SHADOW_VERTEX` snapping shader on lit materials so light and shadow edges align with art pixels.
  - Use additive Sprite2D for short-lived effects (fire breath, sparks).
  - Set the project's viewport to native resolution (for example 480x270 or 640x360) with integer stretch, so all light is pixel-sized. This choice is reasoned from the docs' note that lights render at viewport resolution.
- **Normal maps:** Use them sparingly and author them by hand, or with Laigter plus manual cleanup, for hero props (statues, pillars, large dinos). Skip them on ground tiles. A cheaper option for 16px characters is a Nectarmancer-style **rim/edge light**: brighten only the 1px outline-adjacent pixels facing the light.
- **Flicker:** Modulate torch radius or energy by about ±5 to 10% with smoothed noise at 8 to 12 Hz, and step the radius in whole pixels or bands so the flicker reads as pixel art. This is a recommendation; no source found.
- **Day/night grading:** Use Godot's CanvasModulate gradient as the "LUT". For full colour-grade LUTs, apply a WorldEnvironment/CanvasLayer post shader that samples a 2D LUT texture, but quantise the output back to the palette (see section 4). No source verified LUT use in these specific games.

### Gaps
- No source quantified band counts or dither patterns used by any named commercial game.
- No sources found on light cookies in 2D pixel games, or on SpriteIlluminator / Sprite DLight workflows (only Laigter was named, via the Godot docs).
- Core Keeper's light-radius cave darkness and Noita's lighting were not sourced.
- No source on how commercial games implement 2D shadow casting beyond Godot's occluder system and Sea of Stars press descriptions.

---

## 4. Atmosphere (dust motes, embers, fog, water reflections, wind on grass, screen-space effects; what to avoid)

### Takeaway
The documented atmosphere tools are layered fog and sunbeams at dawn and dusk (Eastward), light emitted by effects (Octopath, Sea of Stars) and biome screen effects such as heat distortion (Terraria). The main thing to avoid is anything rendered at a different pixel density from the art: smooth-scaled light, mixels and high-res-looking normal-map shading.

### Cited Findings
- Eastward uses "intricate fog layers and sunlight beams breaking through the landscape" at dawn and dusk, driven by shader textures and lighting in its custom engine. — [Game Developer](https://www.gamedeveloper.com/art/eastward-s-creators-share-insights-on-making-pixel-art-adventures)
- Terraria applies **heat distortion** in the Desert and Underworld and a **red tint during the Blood Moon**, both disabled in the per-tile Retro/Trippy modes. These are examples of biome- and event-driven screen effects. — [Terraria Wiki: Heat distortion](https://terraria.wiki.gg/wiki/Heat_distortion); [Terraria Wiki: Lighting mode](https://terraria.wiki.gg/wiki/lighting_mode)
- Sea of Stars' magic abilities light up the surrounding environment. — [PC Gamer](https://www.pcgamer.com/sea-of-stars-is-a-gorgeous-retro-rpg-from-the-makers-of-the-messenger)
- Octopath added point lights to battle effects after plain effects felt lacking. — [Unreal Engine spotlight](https://www.unrealengine.com/spotlights/octopath-traveler-s-hd-2d-art-style-and-story-make-for-a-jrpg-dream-come-true)
- **Pixel-density mismatch to avoid:**
  - Godot lights render at viewport resolution unless snapped. — [Godot docs](https://docs.godotengine.org/en/stable/tutorials/2d/2d_lights_and_shadows.html)
  - Normal-mapped pixel art can look "smooth" and unlike hand-drawn pixel art. — [Unreal forums](https://forums.unrealengine.com/t/the-siege-and-the-sandfox-a-stealthvania-set-in-an-ancient-desert-kingdom/59803/18)
  - The Siege and the Sandfox developers felt normal mapping removed some of the pixel "purity." — [Game Developer](https://gamedeveloper.com/art/adding-depth-to-2d-with-hand-drawn-normal-maps-in-i-the-siege-and-the-sandfox-i-)
- Children of Morta accepts a mixed density on purpose, with HD lighting over 4x pixel art. This shows smooth lighting is a valid, intentional stylistic choice rather than always an error. — [TechRaptor](https://techraptor.net/content/how-dead-mage-created-the-art-for-children-of-morta)

### Inferences
- **Particles (both projects):**
  - Render every particle as an integer-pixel sprite (1x1, 2x2, or small hand-drawn frames) at native resolution. Position at sub-pixel internally, but draw at `Math.round` coordinates.
  - Embers: 1px orange/yellow, rising, additive, each optionally adding a tiny light-map contribution.
  - Dust motes: 1px pale pixels drifting slowly, visible only inside light radii. Multiply their alpha by the light value at that tile, a cheap "god-ray" effect in a dungeon.
- **Fog:**
  - Dungeon: draw 2 to 3 large tiling fog sprites at different scroll speeds, low alpha, dithered rather than smooth-alpha. A 50% checker dither or a 4x4 Bayer pattern keeps them crisp.
  - Survival game: tie fog to time of day and biome, in the Eastward style. Use dawn fog in swamps, sunbeams through canopy as additive dithered diagonal sprites, and heat shimmer in deserts.
- **Wind on grass (Godot):** A canvas_item vertex shader on grass/foliage sprites offsets the top vertices by `sin(TIME*speed + world_pos.x*k)` in **whole-pixel steps**, using `round()` to the pixel size, so blades shift by 1px instead of shearing smoothly. Recommendation; no source.
- **Water reflections:** Draw a vertically flipped copy of the sprites above the waterline at about 30 to 50% alpha with a palette tint. Offset rows horizontally by ±1px with a sine on row index (scanline wobble), never with sub-pixel blur. Recommendation; no source.
- **Screen-space effects to keep crisp:** Apply vignettes, colour grading and bloom on the native-resolution buffer before the integer upscale, then quantise grading to the palette. Make vignettes stepped or dithered. Bloom, if used, should be a small blurred additive pass at native resolution, kept subtle. Avoid post-upscale blur, rotation or non-integer scaling of world layers, all of which create mixels.

### Gaps
- No sources found for specific particle counts or approaches in named games, such as dust motes in Hyper Light Drifter or Blasphemous, embers in Dead Cells, or Noita's per-pixel particles.
- No sources on how Sea of Stars or Eastward render water reflections, or on wind-on-grass implementations in named games.
- No sourced data on bloom or vignette parameters in any named game.

---

## 5. Colour per zone (biome palettes that stay cohesive)

### Takeaway
Two documented strategies exist. One is a **striking, specific palette per area** with a shared approach to silhouette and contrast (Hyper Light Drifter). The other is **one shared saturated base palette and theme, with biome mood shifted by lighting** (Dead Cells). Both stay cohesive by sharing rules (palette source, theme, readability) while varying hue and value.

### Cited Findings
- Hyper Light Drifter: each environment uses "a striking and specific palette to highlight landmarks." — [Game Informer](https://gameinformer.com/games/hyper_light_drifter/b/playstation_vita/archive/2014/03/14/developer-covers-key-aspects-hyper-light-drifter.aspx)
- Hyper Light Drifter: palettes chosen to express mood and theme. Colour and silhouette are the top priorities, characters stay readable at low resolution, and a dark saturated palette gives an "unreal" feel. — [Game Developer: Road to the IGF](https://gamedeveloper.com/design/road-to-the-igf-heart-machine-s-i-hyper-light-drifter-i-); [Automaton (JP)](https://automaton-media.com/articles/interviewsjp/20170525-47328/)
- Dead Cells: cohesion comes from "a saturated pallet, Celtic architecture/environments and alchemy." Per-biome ambience is changed by the lighting system "without having to redraw all of the elements in the decor." — [80.lv](https://80.lv/articles/interview-with-the-developers-of-dead-cells)
- Eastward: lighting plus colour palette give a cohesive "modern take on old-school Final Fantasy." The art director (Hong Moran) is credited with "a fantastic sense of color." — [80.lv: Eastward](https://80.lv/articles/eastward-charming-chinese-pixel-art-adventure)
- Slynyrd draws all tiles for a set from one master palette (Mondo). — [Slynyrd Pixelblog 35](https://www.slynyrd.com/blog/2021/11/30/pixelblog-35-top-down-interiors)
- Terraria applies event-level colour shifts, such as the Blood Moon's red lighting. — [Terraria Wiki](https://terraria.wiki.gg/wiki/lighting_mode)

### Inferences
- **Recommended structure for both projects:**
  1. One **master palette** of roughly 32 to 64 colours shared by all zones (Slynyrd/Mondo practice), with hue-shifted ramps: shadows toward blue or purple, highlights toward yellow.
  2. For each zone, a **sub-palette** of about 8 to 16 colours drawn from the master. Give it a dominant hue family, a single accent colour reserved for landmarks and interactables (HLD), and a value range. For example, deep dungeon floors get compressed dark values, while a savanna gets a high-key, low-contrast palette.
  3. Each zone gets an **ambient light colour plus a light colour** (Dead Cells' lighting-based recolour). In Godot this is a per-biome CanvasModulate colour blended over about 2 to 5 seconds at biome borders, layered with the day/night gradient. In the canvas dungeon it is a per-depth ambient RGB and torch hue, for example warm amber at shallow depths, sickly green in a crypt, cold blue in an ice level.
  4. Keep characters, dinos and loot on a **shared, higher-saturation, higher-contrast ramp** that never changes by zone, so they pop against any biome (HLD's readability rule).
- Optionally quantise the final frame to the zone's sub-palette with a palette-LUT shader. This gives strong per-zone identity while keeping the pixel crispness of hard palette limits. Recommendation; not verified in a named game.

### Gaps
- No source gave exact palette sizes per zone for any named game, such as HLD palette counts or Dead Cells biome light colours.
- No sourced information on how Terraria, Starbound or Core Keeper build biome palettes, or on Blasphemous's per-area grading.
- Lospec palette guidance and r/PixelArt threads were not fetched this session.
