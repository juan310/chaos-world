# Fighting animations and combat effects for Emberdeep's characters, monsters and bosses

Scope note for the report writer: two earlier reports already cover the tutorial timing tables (idle, walk, run, roll, sword, spear and hammer attacks at 50 ms smear frames), saint11's effect cards (explosions, fire, electricity, sparks), hit-stop formulas and tiers, the trauma model for screen shake, the Godot white-flash shader, GDQuest knockback, Zhang's Dark Souls 3 telegraph minimums (at least 340 ms of signal plus attack, 2–4 active frames, an end pose of at least 170 ms), Riot's readability rule and the Hades II legibility critique. These notes do not repeat that material. They add the following:
- measured frame data from a shipped top-down ARPG (Diablo II)
- how shipped teams produced animation at scale
- skeletal animation for pixel art, with concrete settings
- how monster families and bosses get distinct move sets
- the Godot 4 pieces needed to implement all of it
Many searches for per-action frame counts from specific acclaimed games came back empty. Those are listed under Gaps rather than guessed.

## 1. Frame counts and timings per action and per direction

### Takeaway
Acclaimed indie games almost never publish frame data. The one shipped top-down ARPG with fully documented, data-mined animation timings is Diablo II. It runs animations at 25 fps. Its hit-recovery (hurt) animations last 7–15 frames (280–600 ms) and its casts about 19 frames (760 ms), with a separate "action frame" where the effect fires. It composites each character from up to about a dozen equipment layers per direction. Together with the earlier reports' tutorial tables, this gives a defensible baseline. Stepped (choppy) playback of 12–16 fps for bone-driven or 3D-driven animation is a deliberate convention among teams that use rigs but want a hand-drawn look.

### Cited Findings
- **Diablo II engine rate:** "The Diablo 2 engine runs at 25 Frames per Second (FPS)," and each breakpoint removes one frame, or 0.04 seconds — [Maxroll: Breakpoints & Animations](https://maxroll.gg/d2/resources/breakpoints-animations). The same source says Diablo II: Resurrected improved graphics to 60 fps, but the animation mechanics still run at 25 fps (wording from search snippets of breakpoint guides; see [Wowhead D2R breakpoints guide](https://www.wowhead.com/classic/cn/news/디아블로-ii-레저렉션-브레이크포인트-가이드-324599)).
- **Diablo II hurt (hit recovery) animation lengths at 0% Faster Hit Recovery** — [Almar's Guides: FHR](https://almarsguides.com/Computer/Games/Diablo2/Misc/GameMechanics/Breakpoints/FasterHitRecovery/):

| Class / form | Base frames | ms at 25 fps | Floor at max FHR breakpoint |
|---|---|---|---|
| Assassin, Barbarian, Paladin | 9 | 360 ms | 2 frames (80 ms) |
| Amazon | 11 | 440 ms | 3 frames (120 ms) |
| Necromancer; Druid (hit by non-1-handed weapon) | 13 | 520 ms | 4 frames (160 ms) |
| Druid (hit by 1-handed weapon) | 14 | 560 ms | 4 frames |
| Druid Werewolf | 7 | 280 ms | 2 frames |
| Druid Werebear | 13 | 520 ms | 4 frames |
| Sorceress | 15 | 600 ms | 4 frames |

  (ms values are converted by these notes at 40 ms per frame.)
- **Diablo II cast animations:** An Amazon with a bow at 0% Faster Cast Rate takes **19 cast frames, with the "action flag" (the moment the spell actually fires) at frame 10**. A Sorceress's Lightning/Chain Lightning takes 19 frames at 0% and 15 frames at 50% FCR. Block animations have base values of 3–6 — [Maxroll](https://maxroll.gg/d2/resources/breakpoints-animations). (Maxroll's "hit recovery base values" of 4–9 are formula inputs, not frame counts. They conflict with Almar's frame tables, so use Almar's for durations.)
- **Diablo II sprite structure:** These figures come from community format documentation. A COF animation file defines layers such as head, torso and legs. The documented limits are 1–11 layers, 1–200 frames per direction and 1–16 directions per animation. Monsters have **14 possible animation modes**: the basics (Walk, Attack 1, Death and so on) plus the seldom-used Block, Run and four Special modes. Monster data tables decide which modes each monster has, and "every AI needs a specific set of animation modes" — [OpenDiablo2 COF decoder](https://www.github.com/OpenDiablo2/cof); [d2mods knowledge base](https://www.d2mods.info/forum/kb/viewarticle?a=395); [Paul Siramy, Extracting Diablo 2 animations](https://tristram-archives.github.io/diablo2_infodump/2013/just%20hosting%20these,%20Downloaded%20from%20Internet/documentation/extracting_diablo_2_animations.pdf). (Attribution to a specific page comes from search summaries, so treat the limits as community-documented, not official.)
- **Dead Cells:** characters are about 50 px tall in game. The studio's earlier prototype ScarKrow reached "30Fps for the animations" with the same 3D-to-pixel approach. The article gives no Dead Cells frame rate — [Game Developer: Dead Cells 3D pipeline](https://www.gamedeveloper.com/production/art-design-deep-dive-using-a-3d-pipeline-for-2d-animation-in-i-dead-cells-i-).
- **Vapor Trails, a pixel-art game animated with bones:** it deliberately plays its skeletal animation at **"a choppy 16 FPS"** so that it reads as hand-drawn. Its author rejects smooth 60 fps rig motion because lower fidelity "hint[s]" that each frame is drawn by hand — [Vapor Trails devlog: Basic Skeletal Animation](https://sevencrane.itch.io/vapor-trails/devlog/214252/tutorial-basic-skeletal-animation).
- **Rogue Legacy 2:** it uses "3D characters set against stunning hand drawn backgrounds" — [Game Developer press release](https://www.gamedeveloper.com/press-release/rogue-legacy-2-launches-into-10). Gematsu's listing says "all animations are done using stepping techniques" — [Gematsu](https://gematsu.com/games/rogue-legacy-2). It may be quoting the press text rather than describing the pipeline.
- **Children of Morta:** it is described as "relatively high-resolution pixel art with high keyframe animation" so that motion looks smooth, and every frame was drawn by hand. No frame counts were published — [Game Developer: Postmortem: Children of Morta](https://gamedeveloper.com/design/postmortem-children-of-morta).
- **Sea of Stars:** a search snippet from one review describes its animations as "handcrafted in single-frame moments", and another review reports a steady 60 fps render rate. No sprite frame data was found. The candidate review pages are [Destructoid](https://www.destructoid.com/review-sea-of-stars/) and [GameSpot](https://www.gamespot.com/reviews/sea-of-stars-review-playing-with-power/1900-6418113/); which one each quote comes from is not verified.

### Inferences
- **Hurt animation length:** Diablo II's 360–600 ms hurt lock is the direct ancestor of an ARPG "stagger". Light characters lose control longer (Sorceress 600 ms) than heavy ones (Barbarian 360 ms). Emberdeep could encode "poise" the same way: one hurt strip played at different lengths by holding the impact pose, not by drawing new frames. A stat (or armour) can shorten it toward a 2–4 frame floor (80–160 ms).
- **Separate "action frame" field:** Diablo II's cast fires at frame 10 of 19, about 53% of the way through. This matches the "hit moment" event the in-house bone tool already exports. Emberdeep should store the damage, effect and sound trigger as a named event, independent of the animation length, so animations can be retimed without breaking gameplay.
- **Direction budget:** Combining the earlier report's mirroring rules with Diablo II gives a sensible split.
  - The hero gets 8 directions (5 drawn plus 3 mirrored), because the player reads facing constantly.
  - Common monsters get 4 directions (3 drawn plus 1 mirrored), or even 2 for blobs and swarmers.
  - Large bosses can be designed to fight from one or two facings.
  Asymmetric gear breaks mirroring (see the earlier report), but on a bone rig the weapon is a separate attachment, so mirroring the body and re-attaching the weapon to the correct hand keeps mirroring cheap.
- **Stepped playback:** Shipped teams that animate with rigs or 3D (Vapor Trails at 16 fps, Rogue Legacy 2 "stepping", Dead Cells' prototype at 30 fps) still quantise playback. Emberdeep's bone-rig exports should be sampled onto the same 50 ms grid (about 20 fps, or 12–16 fps for a more hand-drawn look) used for frame-by-frame sprites, so both kinds of asset feel consistent on screen.

### Gaps
- No published or data-mined per-action frame counts were found for Hyper Light Drifter, Children of Morta, Eastward, Moonlighter, CrossCode, Sea of Stars, Blasphemous or Stardew Valley. The searches returned only reviews or unrelated forum posts. The CrossCode search found only a Radical Fish weekly update showing a new charge animation for Lea, with no frame data ([ModDB weekly update 37](https://www.moddb.com/games/crosscode/news/weekly-update-37-special-points-and-javascript-optimizations)). Sprite rips of these games (for example on The Spriters Resource) would be the way to measure them, but were not examined.
- Diablo II's attack-frame tables (per weapon class) and monster per-mode frame counts were not retrieved. Maxroll covers attack speed in a separate article, and monster frames were not covered.
- Enter the Gungeon's dodge roll (about 0.7 s, invulnerable in the first half) is already in the earlier report. No other Gungeon frame data was found.

## 2. Principles for readable attacks from the top-down 3/4 view

### Takeaway
The earlier reports cover the principles themselves: anticipation, smears, holds, squash and stretch, and hit-pause. The new lessons concern three things. Silhouette plus wind-up is the main signal in a game with little UI (Hyper Light Drifter). Effects and motion lines can show exactly when the hitbox is live. Each enemy's warning must be paired with a sound or effect that tells the player what kind of threat it is.

### Cited Findings
- **Hyper Light Drifter:** the game gives the player little other information, so it relies on immediate visual signals: creature silhouettes and wind-up animations, tuned through playtest feedback on those wind-ups — [Game Developer: How Hyper Light Drifter balances difficulty with fairness](https://gamedeveloper.com/design/how-i-hyper-light-drifter-i-balances-difficulty-with-fairness).
- **Vapor Trails motion lines:** a low-sample circle renderer, with its sample count matched to the 16 fps target, draws motion lines that signal when hitboxes are active — [Vapor Trails devlog](https://sevencrane.itch.io/vapor-trails/devlog/214252/tutorial-basic-skeletal-animation).
- **Dead Cells:** attacks are pose-to-pose, with VFX adding the movement and impact, and in-between frames go only before or after the keys ("Never in-between") — [Game Developer: Dead Cells](https://www.gamedeveloper.com/production/art-design-deep-dive-using-a-3d-pipeline-for-2d-animation-in-i-dead-cells-i-). The earlier report already notes this; it is repeated here only because it is the model for rig-based pixel attacks.
- **Telegraph the function, not just the attack:** design guidance on enemy roles uses feedback to show what an enemy does. A ricochet sound signals that darts don't work on it, and a gurgle signals that the player is losing breath. Players should also be able to watch an enemy behave before they fight it — [Game Developer: Designing Enemies With Distinct Functions](https://www.gamedeveloper.com/design/designing-enemies-with-distinct-functions).
- **Tank telegraph example:** a tank enemy raises its weapon and plays a distinct charging sound before a slam, giving "ample time to react and dodge" — [Game Design Skills: Combat design](https://gamedesignskills.com/game-design/combat-design/).
- **Three dials per move:** a move's startup, hit and recovery are how designers control its three balancing dials, "Power, Range, and Speed". Longer recovery makes a move easier to punish — [search summary of a frame-data breakdown; Game Design Skills](https://gamedesignskills.com/game-design/combat-design/).
- **Hades II player complaints:** players say enemy animations often fail to show an attack's radius, and call one miniboss's spin attack "disjointed" — [Steam discussion](https://steamcommunity.com/app/1145350/discussions/0/591769824782233841). This adds to the nex-3 critique already cited in the earlier report.

### Inferences
- **Spatial cue for every attack:** In top-down 3/4 view the body pose shows *when* an attack comes but often not *where* it reaches, because foreshortening hides reach toward or away from the camera. Every enemy attack with a reach longer than the creature's own body should carry a spatial cue as well as the pose: a ground decal, a motion line or a smear that covers the true hitbox. The Hades II complaints are the failure case.
- **Two layers of telegraph:** Give every telegraph a body layer (a silhouette change held for the telegraph duration from the earlier report) and an audio/VFX layer that says which kind of threat it is. Examples are a charge glow for a ranged attack, a dust kick for a lunge and an inhale for a breath attack.

### Gaps
- No source was found that gives explicit rules for foreshortened attacks toward the camera versus away from it in 3/4 top-down pixel art. Slynyrd #56 (in the earlier report) is the closest.

## 3. Combat effects: trails, sparks, flashes, numbers, particles, elements, deaths, glow in dark games

### Takeaway
The earlier report covers effect shapes and timing; this section covers how to produce and render effects in a dark, lit Godot game. Draw effects as additive, unshaded layers so they ignore the darkness. Use overbright colours with 2D glow limited to the game layers, not the UI. Give every enemy its own instance of shared flash, dissolve and palette-swap shaders. Make damage numbers outlined, colour-coded and ranked so crits and big hits win the space. Shipped games with moody lighting (Children of Morta, Dead Cells, Eastward) light the scene through normal or bump maps and dynamic lights rather than drawn shading. That lets elemental effects light their surroundings at no extra frame cost.

### Cited Findings
- **Additive and unshaded effects in Godot:** `CanvasItemMaterial.blend_mode = BLEND_MODE_ADD` gives "Additive blending mode". `light_mode = LIGHT_MODE_UNSHADED` will "Render the material as if there were no light", so effect sprites stay bright in dark, lit scenes. `LIGHT_MODE_LIGHT_ONLY` renders "as if there were only light". The same material turns on sprite-sheet animation for GPUParticles2D and CPUParticles2D through `particles_animation`, `particles_anim_h_frames`, `particles_anim_v_frames` and `particles_anim_loop`. `anim_speed_max` must be positive — [Godot docs: CanvasItemMaterial](https://docs.godotengine.org/en/stable/classes/class_canvasitemmaterial.html).
- **2D glow in Godot 4:** enable glow, set the Environment background mode to Canvas and lower the Glow HDR Threshold so that pixels that are not overbright still glow. Raise objects' Modulate above 1.0 (RAW mode in the colour picker) to make them glow. **Background > Canvas Max Layer** controls which canvas layers glow, so the UI can stay out. HDR 2D is optional and improves glow, but gives "less control on which objects glow" — [Godot docs: Environment and post-processing (4.5)](https://docs.godotengine.org/en/4.5/tutorials/3d/environment_and_post_processing.html). A forum user reports that Canvas-mode glow put a saturation shift on every object — [Godot forum](https://forum.godotengine.org/t/how-do-i-make-sure-the-hdr-glow-bloom-effect-doesnt-get-applied-to-certain-canvas-layers/106258).
- **Shared shaders, per-enemy materials:** a ShaderMaterial is a shared resource, so if every enemy uses the same one, they all flash together. In one forum report, one enemy's death dissolve played on all enemies. The fix is "Local to Scene", or one ShaderMaterial instance per enemy that shares the same shader file. One shader kit tweens flash from 1 to 0 over **0.15 s** and dissolve from 0 to 1 over **0.6 s** before freeing the node, and ends the dissolve fully transparent. Palette swapping compares each pixel with the original colours, so it suits pixel art with a small palette — [search summary of Godot forum threads and shader kits: 2D FX Essentials](https://forum.godotengine.org/t/2d-fx-essentials-nine-free-sprite-shaders-for-godot-4-outline-dissolve-hit-flash-shine/145788); [Juice Shaders Lite](https://godotengine.org/asset-library/asset/5212); [Palette swap shader with animation support](https://godotengine.org/asset-library/asset/1444). (These are community kits, and the 0.15 s and 0.6 s values are one kit's defaults, not a standard.)
- **Lighting in shipped games:**
  - **Children of Morta:** "advanced lighting techniques, post-process effects" through a custom rendering pipeline that combines its lighting techniques with a standard 2D pixel art pipeline — [Game Developer: Postmortem](https://gamedeveloper.com/design/postmortem-children-of-morta). A search summary of a TechRaptor interview says Dead Mage used high-resolution dynamic lights rather than pixelated ones — [TechRaptor](https://techraptor.net/content/how-dead-mage-created-the-art-for-children-of-morta) (the page returned 403, so this is unverified beyond the snippet).
  - **Dead Cells:** each frame is exported as a PNG with a normal map, and a toon shader adds volume. Shadows come from a lighting system rather than hand-drawn frames. Exporting frame sequences also allows blend modes for effects — [Game Developer: Dead Cells](https://www.gamedeveloper.com/production/art-design-deep-dive-using-a-3d-pipeline-for-2d-animation-in-i-dead-cells-i-).
  - **Eastward:** assets drawn in Aseprite are split into parts "according to their natural structure", rebuilt in a 3D environment and "hand painted in the bump map one by one" so they light correctly. The custom Maoi engine adds shader textures, fog layers and light beams — [Game Developer: Eastward](https://gamedeveloper.com/art/eastward-s-creators-share-insights-on-making-pixel-art-adventures).
- **Damage numbers** (practitioner guidance, mostly not from shipped-game postmortems):
  - Crits should feel like "a different class of event": yellow or orange, at 150–200% size, with a brief pop-scale on spawn — [Game Juice article](https://gamejuice.pages.dev/articles/damage-numbers-satisfying-feedback).
  - A dark outline is "essentially non-negotiable" for legibility, and numbers that pop, drift up and fade feel better than numbers that just appear — same source.
  - Two numbers from one hit can merge into what looks like one ("124 instead of 12 and 4") — [Tim Cain on damage numbers (fan wiki summary)](https://turbo-wiki.pages.dev/tim-cain/ux-design/damage-numbers).
  - Warframe prioritises critical-hit numbers over smaller damage numbers so crits stay visible — [Warframe wiki: Damage Numbers](https://wiki.warframe.com/w/Damage_Numbers).
  - A Godot tutorial colour-codes damage types (red physical, blue magic) — [Wayline: Godot dynamic damage numbers](https://www.wayline.io/blog/godot-dynamic-damage-numbers).
  - Sources recommend letting players switch numbers off, since they should not be the only signal — same search set.
- **Weapon trails:** Vapor Trails draws swing arcs with a renderer whose sample count is matched to the animation frame rate, so the trail steps with the body instead of looking smooth and vector-like — [Vapor Trails devlog](https://sevencrane.itch.io/vapor-trails/devlog/214252/tutorial-basic-skeletal-animation).

### Inferences
- **Effects layer stack for Emberdeep, one CanvasLayer each:**
  1. Ground decals (telegraph circles, scorch and frost marks, blood or ichor) on Mix blend, lit normally, so they sit in the darkness.
  2. Creatures, normal-mapped if the rig tool can export normals, lit by PointLight2D.
  3. Hit sparks, slashes and elemental bursts as Add plus Unshaded, with overbright modulate (for example 1.5–3.0) so glow picks them up.
  4. Damage numbers and UI above the Canvas Max Layer, so they never bloom.
- **Elements as a short PointLight2D pulse:** In a dark game the cheapest way to make an element read is a brief PointLight2D pulse from the effect, not more drawn frames: warm orange for fire, cold blue-white for frost, flicker-off frames for lightning, sickly green for poison, violet for shadow and gold-white for holy. Shadow is the exception. Additive blending cannot darken, so shadow effects should use Sub or Mix blending with a dark core and a thin bright rim.
- **One shared shader set, instanced per enemy:** hit flash, dissolve death, palette swap, an elemental status tint (burn, frozen, poisoned) and an outline for elites. Instancing per enemy is essential, because shared materials are the most-reported Godot bug in this area.
- **Death bursts:** a shared "death kit" covers most of the roster: hit-stop, then white flash, then a dissolve over 0.4–0.6 s tinted by the creature's element, plus a burst of 6–12 GPU particles sampled from the creature's palette and a persistent ground decal. Only bosses and signature enemies need a drawn death animation.

### Gaps
- No primary source gave measured screen-shake or flash values from Hades, Hyper Light Drifter or Children of Morta. The earlier report's values remain the best available.
- No source gave performance budgets for 2D particles or lights in Godot 4 on low-end hardware.

## 4. Monster and boss attacks: telegraphs, ground indicators, distinct family move sets, boss phases

### Takeaway
The best-documented pattern for a roster is "simple alone, hard in groups":
- Each common monster has one clear function and a small move set whose telegraph also shows that function.
- Difficulty comes from mixing species in encounters, not from making any single enemy clever.
- Bosses are the one place where an enemy may be individually smart. Each needs one feature that sets it apart, and new attacks are introduced one at a time.

Phase changes are announced by a visible state change: a new form, an exposed weak point or an invulnerable pattern phase. Concrete telegraph durations for these specific games were not published. Use the minimums already in the earlier report.

### Cited Findings
- **Hyper Light Drifter, enemy complexity:** "we can't have an enemy be smart one on one", because "that situation becomes exponentially more difficult" when more enemies are added, so enemies were made dumber in groups. An enemy that deflected all bullets and parried basic attacks became unmanageable next to even the simplest enemies and was cut. Bosses are the exception that may be individually smart. Encounters are framed as puzzles — [Game Developer: Hyper Light Drifter](https://gamedeveloper.com/design/how-i-hyper-light-drifter-i-balances-difficulty-with-fairness).
- **Hyper Light Drifter, stated goals:** combat should be "lightning quick, brutal and never unfair", with no "bullet-sponges, witless drones" or unfair scenarios. Enemies dodge projectiles, deflect attacks, or command weaker types — [search summary of the Heart Machine PlayStation Blog post](https://blog.playstation.com/2014/03/14/creating-the-world-of-hyper-light-drifter-on-ps4-and-ps-vita/).
- **Distinct functions:**
  - Raising speed and durability alone "doesn't force a player [to] strategize". Each enemy should get a function that changes the player's decisions, varied along movement rate, flight type, aggression level and special ability.
  - The Defender example: the lander steals a humanoid and mutates into a fast, erratic mutant, while the bomber is slow and leaves hazardous trails. The lander's mid-encounter threat change is singled out as especially effective.
  - Designer goals: present distinct situations, give enough information to choose a reaction, and give actions with consequences — [Game Developer: Designing Enemies With Distinct Functions](https://www.gamedeveloper.com/design/designing-enemies-with-distinct-functions).
- **Roles from the player's kit:** "The first major task in designing enemies is to determine the roles they will fill", and those roles come from the player's own mechanics — [Game Design Skills: Enemy design](https://gamedesignskills.com/game-design/enemy-design/).
- **Setups:** an enemy "Setup" is a group of different archetypes on varied terrain, and each Setup "should ask the player a question" — [Game Developer: Trinity Part 5, Setups](https://www.gamedeveloper.com/design/trinity-part-5-setups).
- **Range bands:** *Death of a Wish* gives enemies unique behaviour sets by distance band: melee range, projectile range and out of range — [Game Developer: Enemy design in Death of a Wish](https://www.gamedeveloper.com/design/enemy-design-in-death-of-a-wish).
- **Death's Door:** bosses are "a chance for us to turn everything up to 11, and act as a culmination for each chapter" — [Stevivor interview with Acid Nerve](https://stevivor.com/features/interviews/acid-nerve-talks-deaths-door-interview/). A review describes an early enemy with a skull backpack. It is vulnerable from the front, not the back, which forces the player to strafe, and its telegraphed rolling charge can be steered into terrain or other enemies — [Digitally Downloaded](https://www.digitallydownloaded.net/?p=41057). The team credits the constraints of Titan Souls with forcing creativity in boss design — [Press Start interview](https://press-start.com.au/features/2021/03/27/we-spoke-to-the-team-at-acid-nerve-about-the-stylish-looking-deaths-door/).
- **Boss rules from Death's Gambit** — [Game Developer: Boss battle design in Death's Gambit](https://www.gamedeveloper.com/design/die-die-die-boss-battle-design-in-i-death-s-gambit-i-):
  - "Each boss must have something that makes it stand out from all other bosses."
  - "Each boss must... constantly throw new things at you as the fight progresses."
  - The first boss is designed differently from the final boss, with "enough attack variety to keep the player on edge" but no overwhelming mechanics.
  - Two-entity bosses introduce each half separately before combining them (the Gaian first, then Ione).
  - Designers should "Minimize the possibility for the player to get killed in one hit or in one combo".
  - Hard ("Heroic") variants add "one or two more things to juggle", such as an extra rolling bomb or a third swing in a combo, instead of more health or damage.
- **Enter the Gungeon's High Dragun as a phase template:**
  - Phase 1 (2767.8 HP) cycles through eight attack families: a fire-breath sweep or aimed stream, pistol spreads and rings, Uzi streams moving in from the walls, a rocket that bursts into a ring, bouncing spreads, five homing skulls, fire falling from both sides, and wall knives that keep firing until destroyed.
  - Phase 2 (500 HP) makes him invulnerable while bullets fill the room. The player threads circular safe zones, and his heart is exposed briefly between waves.
  - A secret phase starts if the player carries a specific item: he crushes it, turns gold and restores full health (Advanced Dragun, 5200 HP) — [Enter the Gungeon wiki: High Dragun](https://enterthegungeon.wiki.gg/wiki/High_Dragun). The wiki does not document the telegraph cues or durations.
- **Gungeon telegraphs generally:** a fan summary says bosses telegraph attacks that "are usually easily sidestepped", and those that can't be sidestepped can be rolled through or cleared with a blank — [TV Tropes YMMV: Enter the Gungeon](https://tvtropes.org/pmwiki/pmwiki.php/YMMV/EnterTheGungeon). For the spin-off Exit the Gungeon, the team made boss patterns faster and denser and shrank the player's hitbox, borrowing from bullet-hell games — [Game Developer: Exit the Gungeon](https://www.gamedeveloper.com/design/building-i-enter-the-gungeon-i-s-dungeon-climbing-spin-off-i-exit-the-gungeon-i-).
- **Hades:** level design informed enemy design, and each enemy has its own way of crossing magma — [Kotaku](https://kotaku.com/hades-level-design-is-less-random-than-it-seems-1845254545). No Supergiant source on telegraph timing was found.
- **Diablo II convention:** monster AI is tied to animation modes. Each AI requires a specific set of the 14 modes (walk, attack 1 and 2, cast, special 1–4 and so on), so a monster's move set is literally its list of animation modes — [d2mods knowledge base](https://www.d2mods.info/forum/kb/viewarticle?a=395) (community documentation).

### Inferences
- **Family template for Emberdeep (an inference built from the sources above):** each monster family = one *function* + one *signature telegraph* + one *ground language*. Examples:
  - Swarmers: weak, fast, surround the player; tell is a short crouch and hop; no decal.
  - Brutes (tanks): slam with a long raise and a held top pose; red circle decal.
  - Lungers (gap closers): dust kick and body stretch; a line or rectangle decal along the lunge path.
  - Casters (ranged): particles gather at the hand, plus an inhale sound; projectiles with a bright core.
  - Summoners or commanders: spawn or buff weaker types, Hyper Light Drifter style.
  - Shielded or armoured: vulnerable only from one side, like the Death's Door backpack enemy.
  - Hazard-layers: leave trails, like Defender's bomber.
  Recolours or palette swaps of a family can add one extra move or change its element, not change its function. That keeps silhouettes learnable.
- **Common monsters stay small:** 1–2 attacks each (Hyper Light Drifter's "dumb alone" rule). Elites add a single extra move or modifier, following Death's Gambit's "one or two more things to juggle". Bosses get 5–8 attack families across 2–3 phases (High Dragun's eight families is the upper end).
- **Boss phase grammar:**
  1. A transition beat in which the boss is invulnerable and the body visibly changes (pose, colour, armour breaks, a weak point appears).
  2. Each new attack is shown once in a safer form before it combines with old attacks (Death's Gambit's separate introduction).
  3. A final "pattern" phase with a visible damage window, like High Dragun's exposed heart.
- **Ground indicators:** decals should match each attack's real hitbox shape (circle, cone, line, ring). They should appear at telegraph start and fill or brighten toward the active frames, so the decal itself shows the countdown. This is an inference from the earlier report's hitbox-truth rule.

### Gaps
- No primary developer source was found on telegraph durations, ground-indicator design or phase design for Hades, Hyper Light Drifter, Death's Door, Tunic or Children of Morta. Tunic produced no relevant results at all.
- The GDC talks that came up (The Division's enemy factions and archetypes; Adam Bormann's "Controlling Chaos" deck) were found only as titles and were not reviewed — [SlideShare: Controlling Chaos](https://www.slideshare.net/GameConnection/controlling-chaos-designing-compelling-combat-in-action-games-adam-bormann).

## 5. Skeletal (bone) 2D animation versus frame-by-frame for pixel art

### Takeaway
Bones win on retakes, weapon and outfit swaps, and reuse across monsters. Frame-by-frame wins on crispness and expressiveness. The shipped-game evidence is clear:
- Children of Morta, all hand-drawn by two artists, found per-weapon frames "not feasible".
- Dead Cells, rendering 3D at about 50 px, called reuse of old models for new monsters its "single most useful" trick, at the cost of flickering pixels and less detail.

Bones and pixel art work together if rotation is rasterised onto the game's pixel grid. There are three ways to do that:
1. Render the whole game in a low-resolution viewport with integer scaling.
2. Bake the bone animation into sprite sheets using an upscale, rotate, downscale step (RotSprite-style).
3. Limit bones to translation and attachment swaps for small parts.

In all three cases, step the playback at 12–20 fps.

### Cited Findings
- **Children of Morta, all frame-by-frame:**
  - It had a two-person art team, and "Every frame of every character needed to be drawn by hand, frame by frame".
  - Bosses were costly: "The more the pixels, the more effort was required to animate."
  - The team underestimated the workload, having chosen pixel art expecting it to "require less work".
  - Each new weapon needed its own hand-drawn frames, which the postmortem calls "not feasible" for item and ability variety.
  - Source: [Game Developer: Postmortem: Children of Morta](https://gamedeveloper.com/design/postmortem-children-of-morta).
  - A search summary of a TechRaptor interview says character key frames were drawn in a separate animation program and in-betweens added to set the smoothness — [TechRaptor](https://techraptor.net/content/how-dead-mage-created-the-art-for-children-of-morta) (403 on fetch; snippet only).
- **Dead Cells, 3D to pixel:**
  - A homebrew program renders the 3D mesh at a very small size with no antialiasing.
  - Old 3D assets are reused for new characters, mostly monsters; the article calls this "the single most useful little trick in our workflow". Armour pieces attach to existing models.
  - Timing retakes are quick: slowing an overpowered weapon took less time "than uploading these GIFs", and timing can change "dozens of times in minutes".
  - The costs: flickering pixels stayed unsolved, the team accepted a "disappointing level of details", and it had to build its own pixelation tool.
  - Thomas Vasseur was the only artist for a year, then a second artist joined.
  - Source: [Game Developer: Dead Cells](https://www.gamedeveloper.com/production/art-design-deep-dive-using-a-3d-pipeline-for-2d-animation-in-i-dead-cells-i-).
- **Vapor Trails, bones on pixel art in Unity:**
  - It uses the 2D Pixel Perfect camera, and the camera renders to a smaller texture at runtime (an 800×450 target, giving 2:1 at 900p and 1080p), so rotated edges are pixelated as they are reduced.
  - The atlas is drawn at 8x and imported at 800 PPU, because pixel art "can't hold its shape when it gets rotated". This borrows RotSprite's key step of scaling 8x before transforming.
  - Pivots sit at the joints, and playback is stepped to 16 fps by a script on a child "RigContainer", so the character moves smoothly across the screen while its limbs stay choppy.
  - The stated benefit: changing the character's look doesn't require editing "hundreds of frames by hand".
  - Source: [Vapor Trails devlog](https://sevencrane.itch.io/vapor-trails/devlog/214252/tutorial-basic-skeletal-animation).
- **Rogue Legacy 2** switched to 3D characters with stepped animation on hand-drawn backgrounds — [press release](https://www.gamedeveloper.com/press-release/rogue-legacy-2-launches-into-10); [Gematsu](https://gematsu.com/games/rogue-legacy-2).
- **Eastward** splits pixel sprites into parts "according to their natural structure" for its lighting pipeline — [Game Developer: Eastward](https://gamedeveloper.com/art/eastward-s-creators-share-insights-on-making-pixel-art-adventures).
- **Diablo II** composited pre-rendered characters from up to 11 layers per frame (head, torso, legs and so on) across up to 16 directions. That was an early swappable-equipment pipeline — [OpenDiablo2 COF decoder](https://www.github.com/OpenDiablo2/cof) (community documentation).
- **Spine pixel-art settings, official:**
  - Viewport Smoothing at 0 uses nearest-neighbour filtering, export has its own Smoothing setting, and runtime textures need nearest filtering set per texture in the texture packer — [Spine User Guide: Settings](http://en.esotericsoftware.com/spine-settings); [Export](http://en.esotericsoftware.com/spine-export); [Texture packing](http://en.esotericsoftware.com/spine-texture-packer).
  - The viewport Pixel grid rasterises rendering to simulate pixel art, with a 2048×2048 limit per skeleton.
  - Spine 4.2's **Pixels mode** "translates region attachments to match screen pixels" so attachments aren't blurry from sub-pixel offsets, and a Highlight Pixels hotkey flags attachments that aren't aligned — [Spine blog: Spine 4.2](https://en.esotericsoftware.com/blog/Spine-4.2-The-physics-revolution).
  - Mesh attachments can alias at image edges in the editor — [Spine User Guide: Meshes](http://en.esotericsoftware.com/spine-meshes).
- **Spine forum experience** (from search snippets; the forum pages did not load on fetch):
  - Staff say interpolating rotation and scale "may ruin the pixel art effect", yet avoiding rotation is hard in skeletal work.
  - Rounding helps mainly with slow translations, because fast motion hides filtering artefacts.
  - Even with linear filtering off, animation at a very low internal resolution (for example 480×272) lerps at fractions of a pixel.
  - A developer who shipped a pixel-art Spine game said pixel rotation "has never been an issue". Their advice: avoid bending or warping single images, and expect to still draw multiple images for different poses.
  - Rendering high-res and downscaling in Aseprite scales the jaggies too.
  - Limiting the rig to translation plus attachment swaps works, but users call it limiting.
  - Sources: [Esoteric forum: keep pixels straight](https://esotericsoftware.com/forum/d/16842-how-to-keep-pixels-straight-when-animating-pixel-art); [Esoteric forum: Spine needs RotSprite](https://ru.esotericsoftware.com/forum/d/13789-spine-needs-rotsprite); [Esoteric forum: can Spine be used for pixel art](https://ru.esotericsoftware.com/forum/d/28407-can-spine-also-be-effectively-used-for-creating-pixel-art-animations).
- **Godot Skeleton2D jaggies:** a rigged 64×51 px pixel sprite showed jagged edges and lines "panning across" the sprite under Nearest filtering. Changing stretch mode from disabled to **viewport** and scale mode from fractional to **integer**, and reducing the base viewport instead of scaling the player up, "removed most of the jaggies". Low-resolution rotation always trades resolution against performance — [Godot forum](https://forum.godotengine.org/t/2d-skeleton-animation-im-getting-jaggies-artifacts/74834).
- **Godot pixel-art resolution settings:**
  - Most pixel-art games use base sizes from 256×224 to 640×480, and **640×360 is "a good baseline"** for integer scaling without black bars.
  - Use Stretch Mode `viewport`, or `canvas_items` if sprites must move at sub-pixel positions, and Scale Mode `integer` to prevent "uneven pixel scaling".
  - Use Exclusive Fullscreen.
  - Source: [Godot docs: Multiple resolutions](https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html).
  - Forum users report that the docs recommend only "Snap 2D Transforms to Pixel" (vertex snapping may be deprecated), that the setting floors rather than rounds (causing 1 px gaps), and that it can cause slight shaking while moving — [Godot forum](https://forum.godotengine.org/t/difference-between-snap-2d-vertices-to-pixel-and-snap-2d-transforms-to-pixel/78642).
- **Godot cutout rigs:**
  - RemoteTransform2D fixes draw order without breaking the hierarchy, and "Behind Parent" can be keyed for depth changes during an animation.
  - IK chains "currently work in the editor only", so they help keyframing, not runtime procedural motion.
  - For rigs, keep only rotation keyed most of the time, and key a "rest" pose.
  - AnimatedSprite2D can be used for hands, feet and faces, mixing cel animation with cutout.
  - AnimationTree blends animations as in 3D.
  - Source: [Godot docs: Cutout animation](https://docs.godotengine.org/en/stable/tutorials/animation/cutout_animation.html).

### Inferences
- **Recommended hybrid for Emberdeep:**
  - **Bones** for (a) humanoid families that share one rig (cultists, skeletons, bandits, knights, with swappable heads, armour and weapons), (b) large monsters and bosses, where Children of Morta found hand-drawn pixels most expensive, and (c) anything that carries the player's swappable weapons.
  - **Frame-by-frame** for (a) small creatures under about 24 px (slimes, bats, rats, spiders), where a 2–4 frame strip is cheaper than a rig and rotation artefacts would dominate, (b) smears, impact frames and the "ugly" exaggerated contact frame, which can be a frame-by-frame attachment swapped in on the bone rig at the hit moment, and (c) all effects.
- **Keeping bone-animated pixel art crisp (pick per asset class):**
  - (A) **Runtime rasterisation:** render the game world in a 640×360 (or similar) viewport with stretch mode `viewport` and integer scale, so any rotation becomes real pixels at game resolution, as in Vapor Trails and the Godot forum fix. Expect some edge "crawling" on slow rotations. Mitigate it with stepped playback (sample the rig at 12–20 fps) and by keying mostly 90°- or 45°-friendly poses for small parts.
  - (B) **Offline bake:** the in-house tool exports bone animation as sprite sheets rendered at 4–8x and downsampled with a RotSprite-like or palette-locked nearest step, then cleaned through the existing palette and lint gate from the earlier report. This keeps every on-screen frame editable pixel art and allows hand touch-ups of the key contact frames. It loses runtime blending and runtime weapon swaps unless weapons are baked per weapon class.
  - (C) **Translation-only rigs** for small parts, plus attachment swaps instead of rotation, as Spine forum users describe.
  - A sensible default: (A) for bosses and large rigs, where blending and swappable weapons matter, and (B) for medium monsters whose rigs are shared but whose look must be pixel-perfect.
- **Hit moments in Godot:** the in-house tool's hit "moments" map directly to Godot AnimationPlayer Call Method keys (for example `hitbox_on`, `hitbox_off`, `spawn_fx("slash_heavy")`, `play_sfx`), which store a method name and an args array — [Godot docs: Animation track types](https://docs.godotengine.org/en/stable/tutorials/animation/animation_track_types.html). Method calls are not executed in editor preview. Property and bezier tracks cannot be blended in AnimationTree, so hit events should not depend on blended property values — same source.
- **Mirroring with bones:** mirror the body by negative X scale on the rig root, then re-attach the weapon to the correct hand through RemoteTransform2D, so mirrored facings keep the weapon in the right hand. This is an inference from the cutout docs and the asymmetry problem raised in the earlier report.

### Gaps
- No primary source confirmed which shipped *pixel-art* games used Spine or another bone tool at scale. The Esoteric showcase and forum pages did not load. Moonlighter, Graveyard Keeper and similar games are sometimes said to use bones, but this was not verified, so they are not cited.
- Hollow Knight's pipeline (hand-drawn, not pixel art) was not researched within the budget.
- No source compared retargeting one rig across differently proportioned monsters in 2D. The Dead Cells model reuse is the closest evidence.

## 6. Production at scale: animations per enemy, shortcuts, and the Godot implementation

### Takeaway
The small teams studied all hit the same limit: art output, not code.
- Children of Morta's two artists struggled with hand-drawn frames.
- Dead Cells had one artist for a year, then two.
- Eastward was made by a two-person team over six years.

The levers are the same everywhere: reuse rigs or models across monsters, attach swappable gear instead of redrawing, and let shared code and effects carry hurt, death and status. Diablo II shows a scalable data model in which a monster's move set is a list of standard animation modes. Common monsters fill the basic modes, and special modes are reserved for distinctive creatures.

### Cited Findings
- **Children of Morta:** a two-person art team, frame-by-frame, six playable characters plus three more family members. The team underestimated the animation workload, and per-weapon frames were "not feasible" — [Game Developer: Postmortem](https://gamedeveloper.com/design/postmortem-children-of-morta).
- **Dead Cells:** a single artist for a year, then two. Reusing old 3D assets for new monsters was "the single most useful little trick", and armour attaches to existing models — [Game Developer: Dead Cells](https://www.gamedeveloper.com/production/art-design-deep-dive-using-a-3d-pipeline-for-2d-animation-in-i-dead-cells-i-).
- **Eastward:** "developed by the two-person team at Pixpil" over more than six years, with parts-based sprites and hand-painted bump maps — [Game Developer: Eastward](https://gamedeveloper.com/art/eastward-s-creators-share-insights-on-making-pixel-art-adventures).
- **Rogue Legacy 2:** a search snippet says six full-time staff worked on it, helped by ten contractors. Which page it came from is uncertain; the most likely candidate is [Game Rant](https://gamerant.com/rogue-legacy-2-development-behind-scenes/). Treat this as unverified.
- **Diablo II:** monsters draw from 14 animation modes, with basics such as Walk, Attack 1 and Death, and seldom-used Block, Run and four Special modes. Data tables decide which modes each monster has — [d2mods knowledge base](https://www.d2mods.info/forum/kb/viewarticle?a=395) (community documentation).
- **Vapor Trails:** one sprite set drives every animation, so changing the look doesn't require editing "hundreds of frames by hand" — [Vapor Trails devlog](https://sevencrane.itch.io/vapor-trails/devlog/214252/tutorial-basic-skeletal-animation).
- **Shared shader effects** (flash, dissolve, palette swap) need per-instance materials, and free MIT-licensed kits for Godot 4 already exist — [Juice Shaders Lite](https://godotengine.org/asset-library/asset/5212); [2D FX Essentials](https://forum.godotengine.org/t/2d-fx-essentials-nine-free-sprite-shaders-for-godot-4-outline-dissolve-hit-flash-shine/145788).
- **Godot sprite and particle plumbing:** CanvasItemMaterial sprite-sheet particles (h/v frames) and additive/unshaded modes are covered in Section 3 — [Godot docs: CanvasItemMaterial](https://docs.godotengine.org/en/stable/classes/class_canvasitemmaterial.html). Call Method and Audio Playback tracks fire gameplay events and sounds from animations — [Godot docs: Animation track types](https://docs.godotengine.org/en/stable/tutorials/animation/animation_track_types.html).

### Inferences
- **Animation budget tiers for Emberdeep** (an inference combining Diablo II's mode list, Hyper Light Drifter's "simple alone" rule and the earlier reports' frame tables; the frame counts are drawn frames or rig keys):

| Tier | Directions | Required animations | Shared, code-driven (no new frames) |
|---|---|---|---|
| Fodder (swarmers, vermin) | 2–4 (mirrored) | idle 2–4f, move 4f, 1 attack (tell 2f + strike 1–2f + recover 1f) | hurt = flash + knockback + squash; death = dissolve + particles + decal; spawn = shared portal or emerge effect; status tints |
| Standard monster | 4 (3 + mirror) | idle 4f, move 4–6f, 2 attacks, 1 drawn hurt pose (held for stagger), optional death | as above, plus a palette-swapped variant that adds an element or one move |
| Elite or miniboss | 4 | standard set + 1 signature move + an "enraged" palette or outline | aura VFX, outline shader, larger hit-stop tier |
| Boss | 1–4 (designed facing) | intro/spawn, idle, move, 5–8 attack families across 2–3 phases, phase-transition beat, stagger/weak-point pose, drawn death | ground decals per attack shape, phase colour shift, screen-shake tier |
| Hero | 8 (5 + 3 mirrored) | idle, walk, run, dodge, light-attack chain (3), heavy, cast, hurt, death, plus per-weapon-class attack sets on the bone rig | weapon trails from the rig's trail export, hit-moment events |

- **Shortcut list (each backed by a cited precedent):**
  - Reuse one rig or model across a family (Dead Cells).
  - Swap heads, armour and weapons as attachments (Dead Cells armour, Diablo II layers, Vapor Trails).
  - Use palette swaps for variants, keeping the function and changing element or stats (shader kits).
  - Share one hit flash, dissolve death, status tint and spawn effect across the roster (shader kits; CanvasItemMaterial particles).
  - Hold the impact pose for longer staggers instead of drawing new frames (Diablo II's hurt durations vary by class).
  - Fire all impact cues from hit-moment events (Godot Call Method tracks).
  - Reserve drawn death and spawn animations for bosses and signature creatures.
- **Where hand-drawn frames should go:** Children of Morta's failure (per-weapon frames) and Dead Cells' admitted loss of detail both point the same way. Spend hand-drawn pixel time on the parts players stare at: the hero's attack key poses, the contact frames of big moves, boss telegraph poses and effects. Let rigs, shaders and particles handle the rest.

### Gaps
- No shipped-game source gave a count of animations per enemy for Hades, Hyper Light Drifter, Children of Morta or Moonlighter. The tier table above is an inference, not industry data.
- No source quantified how long one enemy takes to animate in a small studio, either in hours or per rig versus per sprite.
- Godot 4's AnimationTree callback-mode behaviour for method tracks during blending and seeking was not covered by the fetched docs page. Verify it before relying on method tracks inside blend trees, for example by firing hit events only from the active one-shot state.
