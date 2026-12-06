# Pixel Art Sprite Craft: rules, numbers and techniques for code-drawn sprites

Scope: characters and creatures drawn as text grids of palette letters, rendered to an HTML canvas and scaled up with nearest-neighbour. Target games: (a) a dark top-down / 3/4-view dungeon RPG with 16px tiles and about 14x20px heroes; (b) a 2D pixel dinosaur survival game with large creatures.

Source quality note: The strongest sources fetched were Slynyrd (Raymond Schlitter) Pixelblog 1, 22 and 59; Lospec's "Pixel Art Outlines" parts 1 and 2; Arne Niklas Jansson's Androidarts pixel tutorial; Pixel Parmesan's anti-aliasing article; the TU Delft "Pixel Fixer" thesis (Bites, 2025); and Lospec palette pages. Derek Yu's tutorial could not be fetched (an empty page, and the archive copy was blocked). Saint11, AdamCYounis, MortMort and Brandon James Greer are mostly video or image content and were not fetched in readable form. Their specific advice is therefore missing (see Gaps). Some size numbers for bosses and monsters come from weaker, SEO-style sites and are flagged as such.

---

## 1. Readability and silhouettes at small sizes (proportions for top-down, 3/4, side view, and large creatures)

### Takeaway
At 16 to 32px, readability comes from compressed, chibi-like proportions. The head takes one third to one half of sprite height. Use simple iconic shapes, one bold colour adjacency for the important part, and a silhouette that still reads when filled solid. Fit the sprite to the tile grid (1 tile wide x 1 to 2 tiles tall is the most common size). For top-down/3/4 view, Y-depth overlap rules matter. Large creatures need their own canvas, a distinct silhouette and colour, and exaggerated telegraphs.

### Cited Findings
**Character size and proportions**
- Pick the sprite size first, because it strongly shapes how the game feels. Base it on tile units: "1 tile wide by 2 tiles tall is one of the most common sprite sizes." Width and height can be multiplied independently, and the character does not have to fill the frame edge to edge. Too much empty space leaves gaps next to neighbouring sprites; spilling outside the frame causes unwanted overlap. (The mockup used 16x16px tiles.) — [Slynyrd Pixelblog 22: Top Down Character Sprites](https://www.slynyrd.com/blog/2019/10/21/pixelblog-22-top-down-character-sprites)
- "When working with limited size the head usually takes up a third to half of the total sprite," to emphasise expressive features. At small sizes, realistic proportions give you a stick figure with no personality, and the smaller the sprite, the more condensed and abstract the proportions become. — [Slynyrd Pixelblog 22](https://www.slynyrd.com/blog/2019/10/21/pixelblog-22-top-down-character-sprites)
- Use a consistent height system to tell types apart (male, female, young, elderly), with slight variation inside each type. — [Slynyrd Pixelblog 22](https://www.slynyrd.com/blog/2019/10/21/pixelblog-22-top-down-character-sprites)
- Slynyrd's anatomy posts compare a 6-head model (stockier, doll-like, suits small sprites) with an 8-head realistic model. This comes from a search snippet; the page itself was not fetched. — [Slynyrd Pixelblog 49: Realistic Human Anatomy](https://www.slynyrd.com/blog/2024/3/25/pixelblog-49-realistic-human-anatomy)
- At "tiny pixels" scale (8x8 tile framework), the hero starts as an 8px-tall figure and grows slightly once outlines are added. A mech vehicle is about 16x16, roughly double the hero. Sprites are deliberately large relative to 8x8 buildings so levels stay compact. Tiny scale calls for "just enough detail to suggest a character". The idle pose faces forward because that is the most expressive view. — [Slynyrd Pixelblog 59: Tiny Sci-Fi Pixels](https://www.slynyrd.com/blog/2025/11/28/pixelblog-59-tiny-sci-fi-pixels)
- Arne: treat each pixel as "a large blotch of paint rather than a single tiny pixel". Prefer simple, iconic forms, since abstract symbols carry an idea better than specific detail. Give important objects bold colour adjacencies and use colour-coding to aid reading. Shapes that are hard to build from pixels (sloped skirts, round bumps) should become chunkier forms using 90° and 45° steps. A 24px character drawn at 23px leaves room to bob 1px while walking. — [Androidarts pixel art tutorial](https://androidarts.com/pixtut/pixelart.htm)
- From a top-down base-character pack (search snippet, page not fetched): "Making your sprite readable is more important than trying to achieve realistic lighting or proportions." — [ertylerex Top-Down Character Base (itch.io)](https://ertylerex.itch.io/top-down-character-base)

**Top-down and 3/4-view specifics**
- Top-down views imply depth on the Y axis: lower objects read as closer. The top half of a 2-tile-tall sprite can overlap sprites standing slightly higher, which looks natural, but overlap along the X axis is "arbitrary and confusing to the eye". — [Slynyrd Pixelblog 22](https://www.slynyrd.com/blog/2019/10/21/pixelblog-22-top-down-character-sprites)
- Directions: draw 3 views first (up, down, side) and mirror the side view for the opposite direction. Four-direction sprites can still serve 8-way movement, as several 16-bit games did. Do not mirror if the sprite has dramatic directional lighting. — [Slynyrd Pixelblog 22](https://www.slynyrd.com/blog/2019/10/21/pixelblog-22-top-down-character-sprites)
- Animation scaffolding: draw the idle pose in all directions first. Optionally build a "dummy" sprite from solid-colour body parts to test motion. Walk is 4 frames and run is 8; the walk borrows run frames, drops the full-stride frames and plays more slowly. Add detail only after the motion works. — [Slynyrd Pixelblog 22](https://www.slynyrd.com/blog/2019/10/21/pixelblog-22-top-down-character-sprites)
- The LPC (Liberated Pixel Cup) style guide uses 32x32 tiling with a camera angle of roughly 60° for its 3/4 top-down RPG assets (search snippet). — [LPC Style Guide](https://lpc.opengameart.org/static/LPC-Style-Guide/build/styleguide.html)

**Large creatures and monsters**
- Give each enemy a distinct silhouette and colour so players can tell them apart in crowded fights, and make its look match its attacks (Guacamelee team). Vary sizes so enemies read as different threats, but bigger does not have to mean more dangerous (Darkest Dungeon: some small enemies are the nastiest). Use verticality when width would crowd a formation. Telegraph an attack by making the enemy grow larger or denser, and make tells generous (Severed). Movement style should reinforce visual identity (Sundered). — [Game Developer: Creating terrifying, memorable 2D monsters](https://www.gamedeveloper.com/art/creating-terrifying-memorable-2d-monsters)
- Silhouette test: fill the sprite solid black and check that it is still recognisable. Adding more pixels does not fix a shape problem. — [freegamesprites.com: silhouette test](https://freegamesprites.com/es/news/sprite-silhouette-test-character-readability) (weaker, SEO-style source)
- Suggested canvases: boss sprites 64–128px tall, final bosses 128–256px ([freegamesprites.com](https://freegamesprites.com/es/news/sprite-silhouette-test-character-readability)). 64x64 is the minimum for a readable dragon and 128x128 is recommended for a boss; at very small sizes a dragon "looks like a lizard with something wrong on its back". Bosses often work best with their own canvas, animation budget and sometimes a palette pushed away from the rest of the game. — [sprite-ai.art dragons gallery](https://www.sprite-ai.art/gallery/dragons). Both are weaker, commercial/SEO sources; treat the numbers as rules of thumb.
- Separate sub-palettes per object improve readability at the cost of colour count. — [Androidarts](https://androidarts.com/pixtut/pixelart.htm)

### Inferences
- **Hero (14x20 on 16px tiles):** that is about 0.9 tiles wide by 1.25 tiles tall, smaller than Slynyrd's common 1x2-tile size. With the head at 1/3 to 1/2 of height, give the head about 7–9px of the 20px, the torso about 6–7px and the legs about 4–5px. That is roughly a 2.5-head chibi, which leaves the face room for 1px eyes plus a hair or helmet shape that identifies the class. In 3/4 view, show more of the top of the head and shoulders than a side view would; the head overlapping the torso is fine. Let the head top extend up into the tile above (Y-overlap is natural) but keep the feet planted inside the bottom tile row.
- **Focal colour:** reserve the single most saturated colour in the sprite for one identity element (hair, cape, weapon glow, eyes). This follows Arne's "bold colour adjacencies for important objects" and "saturated colours sparingly". On a dark dungeon floor a warm, light focal element (fire-orange, gold) separates best.
- **Dinosaurs (side view):** side-view creatures read mainly through silhouette: head shape, neck/tail line, spikes, frills. Exaggerate the identifying feature by about 1.5–2x relative to anatomy, for example ankylosaur club and plates, stegosaur plates, triceratops frill and horns, raptor claws and long tail. Keep limbs chunky (at least 2px wide) so they survive animation. Under 32px, cut detail down to the silhouette plus one focal colour. At 48–64px, use 4–6 colour ramps and an inner-shape focal point (eye/mouth) for big predators.
- **Debug view for code:** render every opaque pixel as one colour (silhouette test), and render a greyscale/value-only version (value test). Both are trivial to add to a canvas renderer and catch most readability failures before any colour work.

### Gaps
- No fetched primary source gave exact proportions for side-view versus 3/4-view characters, or pixel proportions for quadrupeds and large monsters. Slynyrd's monster/creature posts and Pixel Logic's character pages were not retrieved.
- Saint11 (Pedro Medeiros, Celeste) and AdamCYounis talks on readability and focal colour were not retrieved. No numbers from Celeste, Eastward, Sea of Stars or Hyper Light Drifter GDC talks were found in this session.

---

## 2. Palettes and colour ramps (colours per ramp, hue shifting, saturation curves, value contrast, named palettes, cohesion)

### Takeaway
Build ramps by rotating hue as value changes (shadows toward blue/purple, lights toward yellow), never by mixing with black or white. Shift about 15–20° of hue per step (Slynyrd's maximum is 20°). Brightness rises monotonically with shrinking steps near the top. Saturation peaks mid-ramp and never hits 0 or 100. Use about 3 colours per material for 16px sprites and 5–9 for big ones. Popular palettes (Endesga 32, Resurrect 64, Sweetie 16, Apollo) bake this in and use a tinted near-black instead of #000. Cohesion comes from drawing every sprite from one master palette.

### Cited Findings
**Ramp construction (Slynyrd, with numbers)**
- "For this palette I want 9 swatches per ramp with 20 degrees of positive hue shift between each swatch". "20 is about as high as I go". 8 ramps are spaced 45° apart around the 360° wheel, and the "Mondo" master palette is 128 colours. The Thyrian Defenders game palette is 160 colours. — [Slynyrd Pixelblog 1: Color Palettes](https://www.slynyrd.com/blog/2018/1/10/pixelblog-1-color-palettes)
- Brightness "consistently increases from left to right and usually never starts at 0, unless I want black". Saturation "peaks around the middle and never fully goes to 100, or 0". Saturation steps are larger at the ends and smaller in the middle, and brightness steps shrink as they approach 100%. Avoid combining high saturation with high brightness. Make new ramps by duplicating a ramp and shifting the whole ramp's hue. For neutrals, copy the middle section (without the darkest and lightest columns), flip it and desaturate it. — [Slynyrd Pixelblog 1](https://www.slynyrd.com/blog/2018/1/10/pixelblog-1-color-palettes)

**Why hue shift (Arne)**
- Don't make ramps by mixing in black and white, which gives muddy, artificial results. Shift hue along the ramp: cool or purple-ish shadows, neutral or orange midtones, warm or yellow lights. For human skin: greyish warm-purple shadows, orange midtones, yellowish lights. Outdoors: cool grey in shadows (sky ambience) and yellow in lights (sun). Avoid long ramps of fully saturated colours unless the piece is neon or deliberately graphic. Use saturated colours in proportion to how often they will appear. Mix in less-saturated hues and avoid purely "local" colour (green grass, blue water, grey rock). — [Androidarts](https://androidarts.com/pixtut/pixelart.htm)
- Restrained palettes often look better. About 3–4 colours per sprite is workable (a 3-colour Game Boy sprite with one colour as transparency still worked), and "You can do a lot with just 3 values". Value (lightness) carries most of the form. — [Androidarts](https://androidarts.com/pixtut/pixelart.htm)

**Shift amounts and ramp lengths (generator tool)**
- A shift of 0 gives plain light and dark versions of one hue. "A shift of 15 to 25 degrees reads as natural"; 30° or more looks stylised. Saturation rises slightly in shadows and falls in the brightest highlights. Ramp length: 3 colours (shadow, base, highlight) suits 16x16 sprites; 5–7 suits larger sprites and smooth gradients. Palettes come in 8, 16 or 32 colours, and spare slots go to related hues (the complement first) plus a neutral grey ramp for outlines, UI and backgrounds. — [Ziva Pixel Art Palette Generator](https://ziva.sh/tools/pixel-art-palette-generator) (commercial tool page; no formula published)

**Named palettes (facts from Lospec pages)**
- **PICO-8:** 16 colours, the Lexaloffle fantasy console palette. Hex: #000000 #1D2B53 #7E2553 #008751 #AB5236 #5F574F #C2C3C7 #FFF1E8 #FF004D #FFA300 #FFEC27 #00E436 #29ADFF #83769C #FF77A8 #FFCCAA. — [Lospec PICO-8](https://lospec.com/palette-list/pico-8)
- **Sweetie 16:** 16 colours, by GrafxKid. Hex: #1a1c2c #5d275d #b13e53 #ef7d57 #ffcd75 #a7f070 #38b764 #257179 #29366f #3b5dc9 #41a6f6 #73eff7 #f4f4f4 #94b0c2 #566c86 #333c57. — [Lospec Sweetie 16](https://lospec.com/palette-list/sweetie-16)
- **Endesga 32:** 32 colours, by ENDESGA, originally made for NYKRA; about 209k downloads at fetch time. Hex: #be4a2f #d77643 #ead4aa #e4a672 #b86f50 #733e39 #3e2731 #a22633 #e43b44 #f77622 #feae34 #fee761 #63c74d #3e8948 #265c42 #193c3e #124e89 #0099db #2ce8f5 #ffffff #c0cbdc #8b9bb4 #5a6988 #3a4466 #262b44 #181425 #ff0044 #68386c #b55088 #f6757a #e8b796 #c28569. — [Lospec Endesga 32](https://lospec.com/palette-list/endesga-32). A search snippet describes it as "high contrast, high saturation". — [Lospec endesga tag](https://lospec.com/palette-list/tag/endesga)
- **Resurrect 64:** 64 colours, by Kerrie Lake; about 375k downloads and 4.7k likes at fetch time, one of the most downloaded palettes on Lospec. Hex (in ramps of 8–10): #2e222f #3e3546 #625565 #966c6c #ab947a #694f62 #7f708a #9babb2 #c7dcd0 #ffffff | #6e2727 #b33831 #ea4f36 #f57d4a #ae2334 #e83b3b #fb6b1d #f79617 #f9c22b | #7a3045 #9e4539 #cd683d #e6904e #fbb954 #4c3e24 #676633 #a2a947 #d5e04b #fbff86 | #165a4c #239063 #1ebc73 #91db69 #cddf6c #313638 #374e4a #547e64 #92a984 #b2ba90 | #0b5e65 #0b8a8f #0eaf9b #30e1b9 #8ff8e2 #323353 #484a77 #4d65b4 #4d9be6 #8fd3ff | #45293f #6b3e75 #905ea9 #a884f3 #eaaded #753c54 #a24b6f #cf657f #ed8099 | #831c5d #c32454 #f04f78 #f68181 #fca790 #fdcbb0. — [Lospec Resurrect 64](https://lospec.com/palette-list/resurrect-64)
- **Apollo:** 46 colours, by AdamCYounis. No design notes on the page; commenters praise its "very smooth hue shifting". — [Lospec Apollo](https://lospec.com/palette-list/apollo)
- Download counts differ between a search snippet (Endesga 32: 182,134; Resurrect 64: 322,419) and the fetched pages (209,256 and 374,525). These are snapshots at different times, not a contradiction. — [Lospec palette list search](https://lospec.com/palette-list/resurrect-64)

### Inferences
- **No pure black in modern palettes:** Endesga 32's darkest colour is #181425 (purple-black), Sweetie 16's is #1a1c2c (blue-black) and Resurrect 64's is #2e222f (plum-black). None includes #000000, while PICO-8 does. This applies the "shadows go cool/purple" rule all the way down to the darkest value. For a dark dungeon, use a tinted near-black as the outline and void colour; it makes shadows feel like part of the palette instead of holes.
- **Ramp size by sprite size:** 14x20 hero, 2–3 colours per material (shadow/base/light) plus at most 1 shared highlight, about 8–12 colours per sprite. 32–48px creatures, 3–5 per material. 64px+ bosses, 5–7. Slynyrd-style 9-step ramps are for the master palette, not one material on a small sprite.
- **Hue direction for code:** "positive hue shift" in Slynyrd's HSB examples warms the reds and oranges, but literally adding degrees moves blue toward magenta, not toward yellow. A robust implementation rotates highlights toward about 60° (yellow) and shadows toward about 240–270° (blue/violet) along the shortest arc, capping the change at about 15–20° per step. This is my generalisation of Arne's cool-shadow/warm-light rule.
- **Cohesion:** pick one master palette (Endesga 32 or Resurrect 64 suit both target games) and let each sprite's letter grid map only to indices in it. Generate per-creature sub-ramps by choosing runs of 3–5 adjacent master colours rather than inventing new hexes. Use the same tinted near-black outline across all sprites.
- **Dark dungeon value budget:** keep floors and walls in the lower-middle values (for Endesga, about #262b44 to #5a6988 for stone) so the darkest outline (#181425) still separates characters. Reserve the top 2–3 brightness steps for heroes, loot, fire and UI.

### Gaps
- No exact HSB/OKLCH value tables for Slynyrd's curves were obtained; they appear only as images.
- No primary design rationale was found for Endesga 32, Resurrect 64, AAP-64 or Apollo (the Lospec pages carry no author notes). AAP-64's page was not fetched.
- No source in this session explained why particular named palettes "work" beyond comments; the inferences above are my own analysis of the hex lists.

---

## 3. Outlines (black vs coloured vs selective vs none; dark backgrounds; inner outlines; light-side breaks)

### Takeaway
Use a 1px outline made only of diagonally connected segments. An outline must always be darker than both the sprite and the background behind it. Selective outlining ("sel-out") uses darker shades on the shadow side and lighter ones on the lit side, keeping outline-to-fill contrast constant. Drop the outline where a sprite touches the ground. Keep internal lines minimal, using colour contrast or one-shade-darker lines. On dark backgrounds, stay with dark outline shades and do not let lit-side outlines get lighter than the background.

### Cited Findings
**Line mechanics**
- A 1px line in which segments connect only diagonally is the thinnest fully connected single-colour line. Straight diagonals should be made of equal-length segments. Curves should put the longest runs at top, bottom, left and right and shrink gradually toward the 45° points (example circle runs: 7, 2, 1). Avoid lumps by ordering lengths gradually: 5,2,2,1,1, not 5,2,1,2,1. Many programs draw "mathematically correct but bumpy" circles that need fixing by hand. — [Lospec: Pixel Art Outlines](https://lospec.com/articles/pixel-art-outlines)
- Corners may break the diagonal-only rule to form a point, and changing one corner pixel can noticeably change the shape. — [Lospec: Pixel Art Outlines](https://lospec.com/articles/pixel-art-outlines)
- Use consistent curve steps such as 1,1,2,3 or 2,1,2 to clean up jaggies. — [Androidarts](https://androidarts.com/pixtut/pixelart.htm)

**Where to outline**
- Outlining only the exterior saves space, keeps contrast against the background and makes internal details clearer. Skip internal lines where contrast already exists (hair against face) and add them where it does not (head against neck). You can run an exterior line only partway inward, enough to suggest a separation. Omit outlines where objects touch, especially feet on the ground, or the object looks like it is floating. Outlines matter most with small palettes. For small sprites, the author prefers blocking in shapes first and adding outlines during cleanup. — [Lospec: Pixel Art Outlines](https://lospec.com/articles/pixel-art-outlines)
- Arne: use black outlines mainly on the shadow side, and lighten top outlines especially where they border a lighter colour. Remove outlines under objects touching the ground. Shiny objects and effects (suns, plasma) can use coloured outlines, fluffy materials softer coloured outlines, and gun barrels can skip outlines to suggest openness. Avoid internal black lines unless they separate forms such as head from torso. Also use "lost lines" (implied) and "additive lines" (lighter, contrasting). Avoid "outlines around outlines" except for effects like shields or auras. — [Androidarts](https://androidarts.com/pixtut/pixelart.htm)

**Coloured outlines and sel-out**
- Basic coloured outline: a darker shade of the object it surrounds, which can differ per part (dark red around a shirt, dark blue around trousers). An outline "should always increase contrast, and never decrease it" and should be darker than both the object and the background. Touching colours must stay distinguishable at 1x; if they blend, change one, remove the outline, or separate them with a darker colour. — [Lospec: Pixel Art Outlines Part 2](https://lospec.com/articles/pixel-art-outlines-part-2-using-color)
- Sel-out on shaded sprites: darker outline where the sprite is in shadow, lighter where it is lit, so outline-to-object contrast stays roughly constant all round. Black often sidesteps the problem but can overpower shadowed areas. — [Lospec: Pixel Art Outlines Part 2](https://lospec.com/articles/pixel-art-outlines-part-2-using-color)
- Dark backgrounds: lighter outline shades can fail on darker backgrounds. If the background has many dark areas, stick to darker shades. If you must use solid black on the exterior, you can still sel-out the internal lines. — [Lospec: Pixel Art Outlines Part 2](https://lospec.com/articles/pixel-art-outlines-part-2-using-color)
- Internal lines: one shade darker than the surrounding area gives a subtle line, and darker shades imply a thicker line or sub-pixel detail. Break lines so they show mainly near shadows. Fade a line toward a lighter colour where parts connect. Between two colours, generally use the colour of the part nearer the viewer, or the darker one if one part sits in shadow underneath. On the same surface, omit the line or use the darker colour. — [Lospec: Pixel Art Outlines Part 2](https://lospec.com/articles/pixel-art-outlines-part-2-using-color)
- Reader comments on the same article: extra dark outline shades can add single-pixel noise that hurts game-sprite clarity, so black is one commenter's default. Another says black suits high-contrast objects at 1:1, toned outlines suit lowering contrast, and bright objects on dark backgrounds may not need an outline at all. — [Lospec: Pixel Art Outlines Part 2 (comments)](https://lospec.com/articles/pixel-art-outlines-part-2-using-color)
- Quick sel-out recipe from a tutorial (search snippet): take the sprite's bordering pixel colour and go one shade lower for the outline. — [itch.io: Pixel tutorial: selective outlines](https://itch.io/t/2422252/pixel-tutorial-selective-outlines)
- Sel-out is a form of anti-aliasing applied to outlines, not just darkening corners. Pure black outlines are flatter but easier to animate and read. — [Pixel Parmesan: Anti-Aliasing Fundamentals](https://pixelparmesan.com/anti-aliasing-fundamentals-for-pixel-artists)
- In tiny 8x8-scale work, outlines are "often necessary to preserve readability within a limited palette", separating sprites and interactive objects from the background even for an artist who usually avoids them. — [Slynyrd Pixelblog 59](https://www.slynyrd.com/blog/2025/11/28/pixelblog-59-tiny-sci-fi-pixels)
- Outlines help characters and objects read, but not environments. — [Alain Galvan: Pixel Art Design for Game Dev](https://alaingalvan.medium.com/pixel-art-design-for-game-dev-32d22c83a296) (via search snippet)

### Inferences
- **Dark dungeon (top-down):** use an exterior outline in the palette's tinted near-black (#181425 or #2e222f, not #000) on the shadow side and bottom. On the lit top-left edge, replace the outline with a mid-dark ramp colour of the adjacent fill, but never lighter than the floor behind it. Skip the outline on the bottom row of the feet. Add a separate 1px ground shadow ellipse (a dark floor tint) under the character. Internal lines should be one shade darker than the local fill.
- **Very dark floors:** if floor values approach the outline value, the outline stops separating anything. Fix it either by keeping floors a step or two lighter than the outline, or by adding a 1px lighter rim on the lit side (or toward a nearby torch). That is Arne's "additive line" idea.
- **Dinosaur game (side view, varied biomes):** backgrounds change, so a consistent dark coloured outline per creature (the darkest step of its own body ramp) is the safest choice. Use full sel-out only on large sprites (48px+), where the extra outline colours do not become single-pixel noise.
- **Not outlining:** this works when the sprite is much brighter than its background (spell effects, glowing eyes, fire, loot sparkle on a dark floor), matching the "bright objects on dark backgrounds" comment and Arne's coloured outlines for effects.

### Gaps
- No source quantified outline-versus-background value contrast (for example a minimum luminance difference). The thresholds in the algorithm section below are my suggestion.
- Specific outline advice from Saint11/Celeste, Eastward and Sea of Stars artists was not retrieved.

---

## 4. Shading, anti-aliasing, dithering, clusters, jaggies and doubles

### Takeaway
Pick one light direction (usually from the top or front-top) and shade the 3D form, not the outline. Avoid concentric pillow shading and parallel equal-length bands. Group pixels into clusters, remove orphans, use few highlights placed at "sweet spots", and dither only when it doubles as texture. Hand anti-aliasing should match perceived value and stay inside the sprite. Skip it on very small sprites and on outer edges of game sprites.

### Cited Findings
**Light and form**
- Choose one light source, usually from the top. A front-side-top light describes form clearly, and rim light suits mood. Keep highlights sparse, at a few "sweet spots": glossy surfaces get a few-pixel highlight, metals and chrome can use a longer ramp, and dull materials should rarely be highlighted. — [Androidarts](https://androidarts.com/pixtut/pixelart.htm)
- Pillow shading is a soft radial gradient that makes forms look like pillows. Fix it by shaping the gradient to the actual form: build value gradually, then end it abruptly against another shade at the terminator. — [Androidarts](https://androidarts.com/pixtut/pixelart.htm)
- Formal definition: "Pillow-shading occurs when shading is organized in concentric color layers of increasingly lighter color that follow the subject's outline almost perfectly". It suppresses volume and causes banding across nearly all segments. The automatic fix moves inner layers toward a light "generator" point, inner layers more than outer ones (scale factor 0→1 with depth), plus stochastic perturbation. This mimics heavily quantised Lambert shading. — [Bites (2025), Pixel Fixer, TU Delft](https://repository.tudelft.nl/file/File_65d43acd-9779-4eab-999b-9bcd4f0a96a9)

**Banding**
- Banding draws the eye to colour borders, implying importance. Remove it where the area does not matter by (1) dithering, ideally with a texture purpose; (2) compressing the gradient so the value change is quick and placing the band edge at a natural terminator; or (3) breaking the gradient into clumps. — [Androidarts](https://androidarts.com/pixtut/pixelart.htm)
- Parallel lines of equal length (parallel tangents) create banding, which draws the eye to the grid. Consistent banding along a contour turns into pillow shading. Watch for tangents even between clusters that don't touch. — [Pixel Parmesan](https://pixelparmesan.com/anti-aliasing-fundamentals-for-pixel-artists)
- Formal definition used for automatic detection (adapted from Pixel Logic): two segments of different colours, each at least 2px long, lying adjacent along their long edge and starting and ending at the same column (horizontal) or row (vertical). The image's banding error is E_b = ½ Σ_S |B(S)|, the number of unique banding pairs. Fixes are "shrink" or "expand" one segment end so the ends no longer align. — [Bites (2025), Pixel Fixer](https://repository.tudelft.nl/file/File_65d43acd-9779-4eab-999b-9bcd4f0a96a9)

**Anti-aliasing by hand**
- Choose AA colours by perceived value: a grid cell about 50% covered by the line gets a value about halfway between line and background, and about 25% coverage gets about a quarter of the way. Avoid straight RGB averaging, which looks muddy (especially between complementary colours); pull the hue toward one end. Reuse colours already in the sprite, and you don't need a new AA shade for every angle. — [Pixel Parmesan](https://pixelparmesan.com/anti-aliasing-fundamentals-for-pixel-artists)
- The longer the segment, the longer the AA run. For long runs, stack 2+ AA shades of varying run length. Putting more pixels near the line colour and fewer near the background is the normal order; reversing it makes the line look thicker. — [Pixel Parmesan](https://pixelparmesan.com/anti-aliasing-fundamentals-for-pixel-artists)
- Skip AA on very small sprites, where it reads as noise; on outer edges of game sprites, because the background changes (keep AA inside the sprite, or use semi-transparent pixels); and for beginners. Subpixel animation (AA across frames) can show movement smaller than 1px, for example a square moving 1px over 5 frames. — [Pixel Parmesan](https://pixelparmesan.com/anti-aliasing-fundamentals-for-pixel-artists)
- Too much AA blurs the image; prefer graphic clarity over smooth curves. — [Androidarts](https://androidarts.com/pixtut/pixelart.htm)

**Dithering**
- Dither sparingly and make it do double duty, as gradient plus texture (for example chainmail). Dithering on smooth surfaces can look wonky. It can separate ground planes and create colour duality. — [Androidarts](https://androidarts.com/pixtut/pixelart.htm)

**Clusters, orphans, jaggies, doubles**
- Single-pixel noise and orphan pixels make areas look dotty and complicate animation; remove them unless they are deliberate texture. Group pixels into small clusters or "islands of detail". — [Androidarts](https://androidarts.com/pixtut/pixelart.htm)
- Clean jaggies with consistent steps (1,1,2,3 or 2,1,2) — [Androidarts](https://androidarts.com/pixtut/pixelart.htm); order run lengths gradually (5,2,2,1,1, not 5,2,1,2,1) — [Lospec: Pixel Art Outlines](https://lospec.com/articles/pixel-art-outlines).
- "Doubles" are extra line-art pixels that create an L-shaped 90° corner where a diagonal step would do, making lines thicker and less clean. This comes from a beginner-guide search snippet whose exact source page was not verified (likely [Pixel Grimoire, Medium](https://medium.com/pixel-grimoire/how-to-start-making-pixel-art-4-ff4bfcd2d085)). It matches Lospec's rule that 1px line segments should connect only diagonally. — [Lospec: Pixel Art Outlines](https://lospec.com/articles/pixel-art-outlines)

### Inferences
- **Light convention for code:** Arne says "from the top" or "front-side-top". The common game convention is top-left (see Gaps). In top-down/3/4 view, overhead light means tops of heads, shoulders and the upper back are the highlight zone, and the lower body and the side away from the light take the shadow. In side view (dinosaurs), the light falls on the back and spine, with the belly and the underside of the tail in shadow. That is cheap to automate as a belly-shadow band.
- **Small sprites (14x20):** use flat colour plus one shadow tone per material on the side away from the light, a highlight on 1–3 pixels only (helmet top, blade edge, eye glint), no dithering and no exterior AA. Internal AA is acceptable only on large curved forms in creatures 48px or bigger.
- **Dungeon torchlight:** with banded lighting, sprites can keep fixed top-left shading, and the light system modulates brightness. Avoid baking a second, conflicting light direction into the sprites.

### Gaps
- No fetched source explicitly states "top-left" as the standard light direction; Arne says "usually from the top" and "front-side-top". Top-left is widely used in practice, but it is not cited here.
- No numeric threshold was found for when a sprite is "too small" for AA. Pixel Parmesan just says "very small".

---

## 5. Common beginner mistakes and specific fixes (before/after)

### Takeaway
Most beginner sprites fail the same ways: pillow shading, ramps made with black and white, banding, black lines everywhere (including under the feet), jaggy or doubled lines, orphan noise, too many highlights or saturated colours, realistic proportions at tiny sizes, and AA on outer edges. Each has a mechanical fix.

### Cited Findings
| Mistake (before) | Fix (after) | Source |
|---|---|---|
| Pillow shading: concentric bands following the outline, flat "pillow" look | Pick one light direction, sculpt the gradient to the 3D form, and end it abruptly at the terminator | [Androidarts](https://androidarts.com/pixtut/pixelart.htm); [Pixel Fixer](https://repository.tudelft.nl/file/File_65d43acd-9779-4eab-999b-9bcd4f0a96a9) |
| Ramps made by adding black or white: muddy, grey shadows, chalky highlights | Hue-shift: shadows cooler/purple, lights warmer/yellow, about 15–20° per step | [Androidarts](https://androidarts.com/pixtut/pixelart.htm); [Slynyrd PB1](https://www.slynyrd.com/blog/2018/1/10/pixelblog-1-color-palettes); [Ziva](https://ziva.sh/tools/pixel-art-palette-generator) |
| Banding: stacked equal-length runs whose ends line up, staircase blockiness | Offset segment ends (shrink/expand), compress the gradient to the terminator, or dither for texture | [Androidarts](https://androidarts.com/pixtut/pixelart.htm); [Pixel Parmesan](https://pixelparmesan.com/anti-aliasing-fundamentals-for-pixel-artists); [Pixel Fixer](https://repository.tudelft.nl/file/File_65d43acd-9779-4eab-999b-9bcd4f0a96a9) |
| Black lines everywhere, internal lines greying neighbouring colours | Exterior outline only; internal separation by colour contrast, lost lines, or one-shade-darker lines | [Lospec Outlines](https://lospec.com/articles/pixel-art-outlines); [Androidarts](https://androidarts.com/pixtut/pixelart.htm) |
| Outline under the feet: sprite looks like it is floating | Remove the outline where the sprite touches the ground | [Lospec Outlines](https://lospec.com/articles/pixel-art-outlines); [Androidarts](https://androidarts.com/pixtut/pixelart.htm) |
| Outline lighter than the background, or outline lowering contrast | Outline darker than both the object and the background | [Lospec Outlines Pt 2](https://lospec.com/articles/pixel-art-outlines-part-2-using-color) |
| Jaggy lines (5,2,1,2,1) and doubles (L-corners) | Monotonic run lengths (5,2,2,1,1); segments connect only diagonally | [Lospec Outlines](https://lospec.com/articles/pixel-art-outlines) |
| Bumpy tool-drawn circles | Hand-fix to symmetric run sequences (for example 7,2,1) | [Lospec Outlines](https://lospec.com/articles/pixel-art-outlines) |
| Single-pixel noise and orphans | Merge into clusters ("islands of detail") | [Androidarts](https://androidarts.com/pixtut/pixelart.htm) |
| Highlights everywhere, every material shiny | A few sweet spots; long ramps only for metal | [Androidarts](https://androidarts.com/pixtut/pixelart.htm) |
| Saturation overload, everything "local colour" | Saturated colours rare and proportional; add desaturated hues | [Androidarts](https://androidarts.com/pixtut/pixelart.htm) |
| Too many colours to "smooth" things | Restrained palette, about 3–4 colours per sprite; value carries form | [Androidarts](https://androidarts.com/pixtut/pixelart.htm) |
| Realistic proportions at 16–32px, giving a stick figure | Head 1/3–1/2 of height, condensed and abstract proportions | [Slynyrd PB22](https://www.slynyrd.com/blog/2019/10/21/pixelblog-22-top-down-character-sprites) |
| Too much detail to animate | Simplify so details survive frame changes; solid-colour dummy first | [Androidarts](https://androidarts.com/pixtut/pixelart.htm); [Slynyrd PB22](https://www.slynyrd.com/blog/2019/10/21/pixelblog-22-top-down-character-sprites) |
| AA on outer edges or on tiny sprites (halo and noise on new backgrounds) | AA inside the sprite only; none on very small sprites | [Pixel Parmesan](https://pixelparmesan.com/anti-aliasing-fundamentals-for-pixel-artists) |
| Muddy AA from RGB averaging | Choose by perceived value; pull hue toward one side | [Pixel Parmesan](https://pixelparmesan.com/anti-aliasing-fundamentals-for-pixel-artists) |
| Big monster that reads as a blob ("lizard with something wrong on its back") | Silhouette test (fill black); bigger canvas for complex anatomy; distinct silhouette and colour per enemy | [freegamesprites](https://freegamesprites.com/es/news/sprite-silhouette-test-character-readability); [sprite-ai](https://www.sprite-ai.art/gallery/dragons); [Game Developer](https://www.gamedeveloper.com/art/creating-terrifying-memorable-2d-monsters) |
| Characters overlapping sideways in top-down view | Overlap only on Y (lower is in front) | [Slynyrd PB22](https://www.slynyrd.com/blog/2019/10/21/pixelblog-22-top-down-character-sprites) |

### Inferences
- In a code-drawn pipeline, most of these can become lint checks on the letter grid (section 6). Banding pairs, orphans, non-monotonic run lengths, outline-under-feet, outline-lighter-than-fill and colour-count-per-sprite are all mechanically detectable.

### Gaps
- Derek Yu's classic tutorial, which has the best-known before/after images for these mistakes, could not be fetched, so its exact wording and examples are not included.

---

## 6. Algorithmic equivalents you can implement in code

### Takeaway
Most of the craft rules reduce to small grid algorithms: 4-neighbour auto-outline, sel-out by stepping down a ramp, no outline on ground contact, hue-shifted ramp generation (HSB or OKLCH), a value-based AA picker, Pixel Fixer's banding metric, orphan and jaggy linting, and a lit-side rim light. Published tools prove the approach: OKShift (an OKLab hue-shift extension for Aseprite), RampenSau (hue-cycling ramp generator in JS) and Pixel Fixer (banding and pillow-shading correction).

### Cited Findings
- **OKShift** is an Aseprite extension for "OKLab perceptual brightness-preserving hueshift", i.e. hue shifting done in a perceptual space so value stays constant while hue rotates. — [GitHub: WangleLine/OKShift](https://github.com/WangleLine/OKShift)
- **RampenSau** is a JavaScript library that generates colour ramps using hue cycling plus easing functions. — [GitHub: meodai/rampensau](https://www.github.com/meodai/rampensau)
- **Pixel Fixer:** segments are found by flood-filling 4-connected same-colour clusters and scanning each cluster for horizontal and vertical runs. A banding pair is two different-colour runs of length ≥2, adjacent along the long edge, with aligned start/end. Error E_b = ½ Σ|B(S)|. Auto-correction shrinks or expands one run end and repeats until no banding pairs remain. Pillow-shading fix: extract nested shading layers, move layer L_i toward a light "generator" by f_i·v_i with f rising from 0 to 1 for inner layers, then perturb stochastically. — [Bites (2025), Pixel Fixer](https://repository.tudelft.nl/file/File_65d43acd-9779-4eab-999b-9bcd4f0a96a9)
- **Ramp parameters to encode:** 15–25° natural (30+ stylised), 3 colours for 16px sprites and 5–7 for larger, saturation slightly up in shadows and down in top highlights — [Ziva](https://ziva.sh/tools/pixel-art-palette-generator). Up to 20° per step, 9 steps per ramp, brightness monotonic with shrinking steps near 100, saturation peaking mid and never 0 or 100 — [Slynyrd PB1](https://www.slynyrd.com/blog/2018/1/10/pixelblog-1-color-palettes).
- **AA colour rule:** value proportional to coverage (50% coverage gives a midpoint value) — [Pixel Parmesan](https://pixelparmesan.com/anti-aliasing-fundamentals-for-pixel-artists).
- **Sel-out rule:** the outline is the bordering fill's ramp shade one step darker — [itch.io sel-out tutorial](https://itch.io/t/2422252/pixel-tutorial-selective-outlines). Lighter on the lit side, darker on the shadow side, always darker than the background — [Lospec Outlines Pt 2](https://lospec.com/articles/pixel-art-outlines-part-2-using-color).

### Inferences
These are implementation sketches; the specific parameter values are my suggestions, derived from the cited rules.

1. **Auto-outline (exterior).** For each transparent cell, if any 4-neighbour (N/E/S/W) is opaque, set it to the outline colour. 4-neighbour gives rounded convex corners (no corner pixel), which matches the clean diagonal look. 8-neighbour adds corner pixels, giving a heavier, boxier silhouette, so use it only for chunky stylised sprites. Expand the canvas 1px on each side first so the outline isn't clipped. For the "no outline on ground contact" rule, skip cells below the lowest opaque row (the feet).
2. **Auto sel-out.** Give each palette letter `rampId` and `rampIndex` (0 = darkest). For each outline cell, take the adjacent fill colour c, set `outline = ramp[c.rampId][max(0, c.rampIndex - k)]`, with k = 2 on the lit side (cells whose opaque neighbour is S or E of them under top-left light, i.e. the outline sits on the top/left of the sprite) and k = 3 or the darkest step on the shadow side. Then clamp: if the outline is lighter than the background colour expected under it (for a dark dungeon, the floor value), replace it with the darkest shared near-black. On a dark floor this means dark outlines everywhere except optional lit-top accents.
3. **Inner sel-out lines.** Where two different materials meet inside the sprite, optionally draw the boundary in the near (front) material's colour one step darker. If both are the same surface, omit the line.
4. **Hue-shifted ramp generator (HSB).** For n steps, t = i/(n−1):
   - value V = Vmin + (Vmax − Vmin)·(1 − (1 − t)^1.6), which is monotonic with smaller steps near the top. Suggested Vmin about 15–20% (no pure black) and Vmax about 95%.
   - saturation S = Smin + (Speak − Smin)·sin(π·t)^0.8, peaking mid-ramp. Suggested Smin about 15–25%, Speak about 70–85%. Then reduce S a little for t > 0.85 so the top highlight is not both very bright and very saturated (Slynyrd's warning).
   - hue H = H0 + Δ·(t − tBase)·(n − 1), with Δ = 15–20° per step, signed so that increasing t moves toward 60° (yellow) and decreasing t toward about 250° (blue-violet) along the shortest arc. Cap the total excursion at about 60–80° across a 5-step ramp so ramps don't turn into rainbows.
5. **Hue-shifted ramp generator (OKLCH, better for even value steps).** Space L evenly or slightly eased, for example L from 0.20 to 0.92. Set C = Cpeak·sin(π·t) with Cpeak about 0.10–0.16 for natural materials and up to 0.2 for magic or effects, clamped to sRGB gamut. Rotate h toward about 90–100° (OKLCH yellow) for highlights and about 260–280° (blue-violet) for shadows, 10–20° per step. OKLCH keeps perceived value steps uniform across hues, so a red ramp and a blue ramp have matching values, which helps cohesion across a whole master palette (the OKShift idea).
6. **Snap to master palette.** After procedurally generating any colour (ramp step, AA colour, tint), snap it to the nearest master-palette entry by OKLab distance. That keeps the whole game inside one palette.
7. **AA colour picker.** For an AA pixel at about p coverage between colours A (line) and B (background), target L = L_B + p·(L_A − L_B) in OKLab, keep hue from the more prominent side, then snap to the palette. Apply only to interior edges, never the outer silhouette.
8. **Banding lint.** Implement Pixel Fixer's segment-pair test on the letter grid and report E_b. Flag any pair of adjacent different-colour runs (length ≥2) with identical start and end columns or rows.
9. **Orphan lint.** Flag any non-outline pixel with no 4-neighbour of the same colour, unless whitelisted (eyes, glints).
10. **Jaggy/doubles lint for outlines.** Walk the outline as a chain of runs and check that run lengths change monotonically between direction reversals (5,2,2,1,1 passes; 5,2,1,2,1 fails). Flag L-shaped triples where a pixel is 4-adjacent to two outline pixels that are themselves diagonal to each other (a removable double).
11. **Rim light (lit-side additive line).** For opaque edge pixels whose transparent 4-neighbour lies toward the light (N or W for top-left light), lighten the fill by one ramp step (or by 2 steps toward a nearby torch). On a dark dungeon floor this separates sprites even where the outline value is close to the floor.
12. **Ground shadow.** Draw a 1–2px-tall dark ellipse (a floor-tinted near-black, possibly 50% alpha snapped to the palette) under the feet, about 60–80% of sprite width. This replaces the bottom outline and anchors the sprite on the floor in top-down view.
13. **Silhouette and value debug views.** These are the code version of the "fill it black" test and Arne's "3 values" idea. Render a mode with all opaque pixels set to one colour, and a mode that maps each colour to its OKLab L quantised to 3–4 levels. If the sprite doesn't read in either, change the shapes or values before touching hue.
14. **Nearest-neighbour scaling.** Render at native resolution to an offscreen canvas and scale by integer factors only, with `imageSmoothingEnabled = false` and CSS `image-rendering: pixelated`. Non-integer scales create uneven pixel sizes that look like jaggies or doubles. This is standard canvas practice, not from a fetched source.

### Gaps
- No published formula was found for Slynyrd's or Ziva's exact ramp curves. The exponents and ranges in items 4–5 are my calibration suggestions to tune by eye.
- No source was found for an automatic sel-out implementation or a published auto-outline algorithm tied to a respected artist. Items 1–3 are standard techniques written from the cited rules.
- The Pixel Fixer thesis covers only banding and pillow shading; it does not cover jaggies, orphans or outline quality.
