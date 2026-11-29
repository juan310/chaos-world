# Pixel-art attack animation and 2D attack VFX (slashes, impacts, elements, shockwaves, roars): free resources, techniques, and Godot 4 build notes

Context: 2D top-down pixel-art dinosaur-taming survival game in Godot 4, also shipped on Android, so effects must read on small phone screens and stay cheap.

Method note: The Saint11 (Pedro Medeiros) tutorials are image-only GIF "cards". I downloaded them from saint11.art and read the text on the cards directly, so the Saint11 findings below are from the cards themselves, not from summaries. Slynyrd, Godot docs, VFX Apprentice, Riot, godotshaders and itch.io pages were fetched and read. Godot class-reference statements were taken from the current "stable" docs (at the time of writing, the renderers page was labelled Godot 4.7).

---

## Key Question 1: Which free, legal resources teach pixel-art animation and effects?

### Takeaway
The best free and legal material for this exact need (attack animation plus elemental effects in pixel art) is Pedro Medeiros' (Saint11, Celeste's artist) tutorial cards, Raymond Schlitter's Slynyrd Pixelblog (especially #9 Melee Attacks and #56 Top-Down Attack Animation, which give exact millisecond timings), and Jason Tomlee's free Slash FX devlog tutorials. For implementation, use the Godot official docs and demos, godotshaders.com (MIT/CC0 snippets) and KidsCanCode's Godot recipes. VFX Apprentice's timing article, Riot's VFX-readability dev posts and free GDC YouTube talks cover general VFX theory. Several items people often recommend are paid (Penusbmic's video tutorials, the Elemental Magic book). The Hades effects article has no technical content.

### Cited Findings

**A. Pixel-art animation and effects tutorials (free to read)**
- **Saint11 / Pedro Medeiros, "Pixel Art Tutorials" index.** The page states "All these tutorials are free to access". Support through Patreon or a paid itch.io zip is optional, the content is © Pedro Medeiros and no open licence is given. Topics relevant here: Impact, AttackSheet, TopDownAttack, Swords, Defend, MotionBlur, Easings, Squash, Subpixel, Fire, Electric, Explosion, SmokeSheet, LightMagic, DarkMagic, Wind, Ice, Water, Rock, Breaking, Blood, Bullets, RocketTrail, Shine, Hazards, Silhouette, Outlines, TopDownWalkCycle/TopDownRun, 4LegsWalk — [saint11.art tutorials index](https://saint11.art/blog/pixel-art-tutorials/)
  - Individual cards read for these notes: [Impact](https://saint11.art/img/pixel-tutorials/Impact-export.gif), [Attack Anim](https://saint11.art/img/pixel-tutorials/AttackSheet.gif), [Top Down Attack](https://saint11.art/img/pixel-tutorials/TopDownAttack.gif), [Swords](https://saint11.art/img/pixel-tutorials/Swords.gif), [Motion Blur](https://saint11.art/img/pixel-tutorials/MotionBlur.gif), [Easing](https://saint11.art/img/pixel-tutorials/Easings.gif), [Squash & Stretch](https://saint11.art/img/pixel-tutorials/Squash.gif), [<1 Pixel Movement](https://saint11.art/img/pixel-tutorials/Subpixel.gif), [Fire](https://saint11.art/img/pixel-tutorials/Fire.gif), [Electricity](https://saint11.art/img/pixel-tutorials/Electric.gif), [Explosions Part 1](https://saint11.art/img/pixel-tutorials/Explosion.gif), [Smoke](https://saint11.art/img/pixel-tutorials/SmokeSheet.gif), [Light Magic](https://saint11.art/img/pixel-tutorials/LightMagic.gif), [Dark Magic](https://saint11.art/img/pixel-tutorials/DarkMagic.gif), [Wind](https://saint11.art/img/pixel-tutorials/Wind.gif), [Ice](https://saint11.art/img/pixel-tutorials/Ice.gif), [Water](https://saint11.art/img/pixel-tutorials/Water.gif), [Breaking Objects](https://saint11.art/img/pixel-tutorials/Breaking.gif), [Bullets](https://saint11.art/img/pixel-tutorials/Bullets.gif), [Shine](https://saint11.art/img/pixel-tutorials/Shine.gif), [Environmental Hazards](https://saint11.art/img/pixel-tutorials/Hazards.gif), [Character Design 1 / Silhouette](https://saint11.art/img/pixel-tutorials/Silhouette.gif).
  - The Lospec tutorial database mirrors Pedro's work. Its "animation" tag lists 115 tutorials, and the visible page shows Pedro Medeiros' Twitter-hosted ones: Motion Blur (tagged "attack"), Explosions Part 1, Fire Tutorial, Glitch Effect, Blood and Guts, Fluids/Slime, Slide-Roll-Dash and others — [Lospec animation tag](https://lospec.com/pixel-art-tutorials/tags/animation); [Lospec author page](https://lospec.com/pixel-art-tutorials/author/pedro-medeiros)
  - Lospec's "effects" tag currently returns "0 tutorials", so search by keyword instead — [Lospec effects tag](https://lospec.com/pixel-art-tutorials/tags/effects)
- **Slynyrd Pixelblog by Raymond Schlitter, free blog, 64 entries.** The catalogue lists all of them — [Pixelblog catalogue](https://www.slynyrd.com/pixelblog-catalogue). The most relevant entries:
  - #9 Melee Attacks (stance, anticipation, smear, follow-through, overshoot, freeze time, arc size against power) — [Pixelblog 9](https://www.slynyrd.com/blog/2018/9/8/pixelblog-9-melee-attacks)
  - #56 Top Down Character Attack Animation (8 directions, 6 frames, exact ms per frame for sword, spear and hammer) — [Pixelblog 56](https://www.slynyrd.com/blog/2025/5/23/pixelblog-56-top-down-character-attack-animation)
  - #8 Intro to Animation (frame counts and ms per frame for cycles, keyframes vs in-betweens) — [Pixelblog 8](https://www.slynyrd.com/blog/2018/8/19/pixelblog-8-intro-to-animation)
  - #33 Wind Effects — [Pixelblog 33](https://www.slynyrd.com/blog/2021/7/16/pixelblog-33-wind-effects)
  - #1 Color Palettes (hue-shifted ramps) — [Pixelblog 1](https://www.slynyrd.com/blog/2018/1/10/pixelblog-1-color-palettes)
  - Also listed but not read for these notes: #53 Punches and Kicks, #55/#58 Top Down Character Animation, #10 Water in Motion, #25 Motion Cycles (includes a dog, so useful for quadrupeds), #31 Shmup Design (explosions, projectiles) — [Pixelblog catalogue](https://www.slynyrd.com/pixelblog-catalogue)
- **Jason Tomlee, "Slash FX" devlog tutorials on itch.io.** Publicly readable, and the related asset pack is "Name your own price". Tutorial #1 is "How to concept a Slash" and #2 is "Slash Shape Fundamentals" — [Tutorial 1](https://jasontomlee.itch.io/slashfx/devlog/555428/tutorial-1-how-to-concept-a-slash); [Tutorial 2](https://jasontomlee.itch.io/slashfx/devlog/629732/tutorial-2-slash-shape-fundamentals)
- **Aseprite documentation (free).** The Animation page covers the timeline, Alt+N for a new frame, Enter to preview, onion skinning, tags ("tag a range of frames... to separate different animations of the same sprite"), linked cels, frame duration and sprite-sheet export, each with its own sub-page — [Aseprite docs: Animation](https://www.aseprite.org/docs/animation/)

**B. General VFX theory (free)**
- **VFX Apprentice, "Applying Animation Timing Principles to Real-Time & Game VFX"** (free blog post, Aug 2025). Covers wind-up / climax / fall-off / spikes, impulse vs rhythm, and timing charts — [VFX Apprentice timing article](https://www.vfxapprentice.com/blog/the-soul-of-effects-what-is-timing-in-vfx). The same site has a flipbook primer — [VFX Apprentice: What are flipbooks](https://www.vfxapprentice.com/blog/what-are-flipbooks-in-games)
- **Riot Games, "/Dev: Behind the Scenes of VFX Updates"** (Riot Sirhaian, 2022). Sets the readability priorities: hitbox accuracy first, and readability over theme — [League dev post](https://www.leagueoflegends.com/en-us/news/dev/dev-behind-the-scenes-of-vfx-updates/)
- **Riot's 2017 public "League VFX Style Guide".** It used to be a free PDF on nexus.leagueoflegends.com, but the PDF now 301-redirects to the League homepage and the Internet Archive was not reachable from this environment. Its content is known here only through search summaries: VFX should communicate a spell's gameplay space, power and function, and visual impact should match gameplay impact — [Riot VFX style guide (nexus, via search summary)](https://nexus.leagueoflegends.com/en-us/2017/10/dev-leagues-vfx-style-guide/)
- **Free GDC talks on the official GDC YouTube channel.** Game Developer confirms each is free:
  - "Visual Effects Bootcamp: Artistic Principles of VFX" by Hadidjah Chamberlin (Blizzard) and Jason Keyser (Riot), GDC 2017 — [Game Developer](https://gamedeveloper.com/art/video-applying-artistic-principles-to-vfx-design-for-games); [GDC Vault listing](https://www.gdcvault.com/play/1024439/Visual-Effects-Bootcamp-Artistic-Principles)
  - "Art Directing VFX for Stylized Games" — [Game Developer](https://gamedeveloper.com/design/video-tips-on-art-directing-vfx-for-stylized-games)
  - Klei, "Doing 2D game animation the Klei way" — [Game Developer](https://gamedeveloper.com/art/video-doing-2d-game-animation-the-klei-way)
  - Squirrel Eiserloh, "Math for Game Programmers: Juicing Your Cameras With Math" (GDC 2016). This is the trauma-based screen-shake source. The Vault page is members-only, but the talk is free on GDC's YouTube — [GDC Vault](https://gdcvault.com/play/1023146/Math-for-Game-Programmers-Juicing); [Game Developer](https://gamedeveloper.com/programming/video-sprucing-up-cameras-with-math)
- **Jan Willem Nijman (Vlambeer), "The Art of Screenshake"** (INDIGO Classes / Control Conference, Amsterdam, Nov 2013, about 45 minutes). He demonstrates 30 small "juice" tweaks to a dull shooter — [Game Developer](https://gamedeveloper.com/design/vlambeer-co-founder-shares-advice-on-building-better-action-games)
- **Masahiro Sakurai on hitstop.** His Famitsu column vol. 490 is available as a fan translation, which the site warns "may not accurately reflect" him — [Source Gaming](https://sourcegaming.info/2015/11/11/thoughts-on-hitstop-sakurais-famitsu-column-vol-490-1/). He also has a free YouTube "Creating Games" episode that presents 8 hit-stop techniques — [GoNintendo](https://www.gonintendo.com/contents/13581-sakurai-s-latest-game-dev-video-features-8-hit-stop-techniques)
- **realtimevfx.com forum threads on hand-drawn flipbooks:**
  - "How to Get Started with Making Flipbooks for Game VFX" — [realtimevfx](https://realtimevfx.com/t/how-to-get-started-with-making-flipbooks-for-game-vfx/28344)
  - "Stylized Flipbooks VFX Using After Effects + Unity" — [realtimevfx](https://realtimevfx.com/t/stylized-flipbooks-vfx-using-after-effects-unity/27915)
  - 80.lv also has a free frame-by-frame effects tutorial using the free OpenToonz — [80.lv OpenToonz tutorial](https://80.lv/articles/tutorial-frame-by-frame-effects-for-games-with-opentoonz)

**C. Godot 4 implementation resources (free)**
- **Godot docs pages used:**
  - [2D sprite animation](https://docs.godotengine.org/en/stable/tutorials/2d/2d_sprite_animation.html)
  - [2D particle systems](https://docs.godotengine.org/en/stable/tutorials/2d/particle_systems_2d.html)
  - [CanvasItem shader reference](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/canvas_item_shader.html)
  - [Environment & post-processing (2D glow)](https://docs.godotengine.org/en/stable/tutorials/3d/environment_and_post_processing.html)
  - [Multiple resolutions (pixel art)](https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html)
  - [Renderers](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html)
  - [GPU optimization](https://docs.godotengine.org/en/stable/tutorials/performance/gpu_optimization.html)
- **Official 2D demo projects:** `particles` (README says it uses the Mobile renderer), `glow` (uses Forward+), `sprite_shaders`, `screen_space_shaders`, `tween`, `lights_and_shadows`, `light2d_as_mask`, `dodge_the_creeps`, `platformer`, `role_playing_game`, `finite_state_machine` — [godot-demo-projects/2d](https://github.com/godotengine/godot-demo-projects/tree/master/2d). The GPUParticles2D reference notes that Dodge the Creeps "uses GPUParticles2D for the trail behind the player" — [GPUParticles2D class](https://docs.godotengine.org/en/stable/classes/class_gpuparticles2d.html)
- **KidsCanCode Godot Recipes, "Screen Shake"** (trauma model). The 4.x-labelled page still uses Godot 3 syntax such as `OpenSimplexNoise` and `export` — [KidsCanCode screen shake](https://kidscancode.org/godot_recipes/4.x/2d/screen_shake/index.html)
- **godotshaders.com shaders:**
  - "Hit Flash Effect Shader": MIT licence. The posted code is missing a semicolon — [godotshaders hit flash](https://godotshaders.com/shader/hit-flash-effect-shader/)
  - "Pixelated burn": CC0, a pixel-snapped, posterized dissolve — [godotshaders pixelated burn](https://godotshaders.com/shader/pixelated-burn/)
  - "2D dissolve with burn edge" — [godotshaders dissolve](https://godotshaders.com/shader/2d-dissolve-with-burn-edge/)
  - "Shock Wave Shader" — [godotshaders shock wave](https://godotshaders.com/shader/shock-wave-shader/)
  - "Distortion/Shockwave" (screen-space, Godot 4.1.1) — [godotshaders distortion](https://godotshaders.com/shader/distortion/)
- **"Almios 2D FX Essentials".** Nine sprite shaders: outline, dissolve, hit flash, shine, grayscale, tint, pixelate, wind and silhouette. The author says they are free for personal and commercial games but names no specific licence. Tested on Godot 4.3 and 4.7. The author asks for reports of problems "in Compatibility or on the web", so mobile support is unverified — [Godot forum post](https://forum.godotengine.org/t/2d-fx-essentials-nine-free-sprite-shaders-for-godot-4-outline-dissolve-hit-flash-shine/145788)

**D. Not free, or less useful than expected (flagged)**
- **Penusbmic's "Pixel Art Tutorial – Animating Boss VFX attacks"** is a paid video tutorial (seen at $1.50 on sale and $3 in a bundle, 175 MB zip), free only to his Patreon supporters. Companion paid tutorials include "Lightning VFX" and "Complex Attack Animations". It was not read and is not usable as a free source — [itch.io listing](https://penusbmic.itch.io/pixel-art-tutorial-animating-boss-vfx-attacks)
- **80.lv's "A behind the scenes look at the effects in Hades"** only credits VFX/UI artist Josh Barnett and lists effects such as Zeus' thunder and Poseidon's waves. It contains no technique — [80.lv](https://80.lv/articles/a-behind-the-scenes-look-at-the-effects-in-hades)
- **Dead Cells "Art Design Deep Dive: Using a 3D pipeline for 2D animation"** (Thomas Vasseur, 2018) is free to read. The only lesson reachable in excerpts: animations are planned on keyframes, as in 2D animation, and once a motion reads well with the fewest frames, in-betweens are added — [jikguard repost](https://www.jikguard.com/news/art-design-deep-dive-using-a-3d-pipeline-for-2d-animation-in-dead-cells)
- **Free CC-licensed effect assets useful as study references:** OpenGameArt "slash hit 01 animation vfx" — [OpenGameArt](https://opengameart.org/content/slash-hit-01-animation-vfx). The poison and acid packs on itch.io give frame-count references: one poison pack ranges from 6 to 29 frames per effect, and an acid pack uses 32×32 at 18 frames up to 64×48 at 16 frames — [dreamypixelart poison](https://dreamypixelart.itch.io/pixel-art-effect-poison); [pimen acid](https://pimen.itch.io/acid-spell-effect)

### Inferences
- Suggested reading order for the team:
  1. Saint11 Impact, Attack Anim, Top Down Attack and Motion Blur cards
  2. Slynyrd #56 (copy its ms timings as defaults), then #9
  3. Jason Tomlee's slash tutorials
  4. Saint11 Fire, Electricity, Explosions, Smoke, Dark Magic, Wind and Water cards for the element library
  5. VFX Apprentice timing article and the Riot readability post
  6. Godot docs on particles, the canvas_item shader reference, multiple resolutions and the renderers page
- Saint11's cards are effectively the free "zine" for this topic. Each one is a dense one-page reference, so printing them as a team cheat-sheet wall is cheap and legal for internal study. They are not licensed for redistribution, so link to them rather than rehost them.

### Gaps
- I could not read the Riot 2017 VFX style guide PDF directly because the original URL redirects and web.archive.org is blocked here. Its claims above come only from search summaries.
- I did not access the GDC talk videos or transcripts (Artistic Principles of VFX, Art Directing VFX for Stylized Games, Art of Screenshake, Sakurai's hitstop video). The notes use article summaries of them, not the talks themselves.
- I found no free, technical, first-party breakdown of the 2D VFX in Hades, Hyper Light Drifter or Celeste. (Celeste's artist is Pedro Medeiros, so his tutorials are the closest proxy.)
- I did not verify YouTube pixel-art educators that are often recommended (AdamCYounis, MortMort, Brandon James Greer), so they are not listed as checked sources.
- *Elemental Magic* by Joseph Gilland, the standard book on hand-drawn effects, is commercial. I found no official free sample, so it is not used.

---

## Key Question 2: How do pixel artists animate attacks with few frames (key poses, smears/arcs, impact frames, holds, ms per frame, sub-pixel, readable silhouettes)?

### Takeaway
A pixel-art attack is a handful of strong key poses:
- **Anticipation:** short or absent for player-controlled attacks, longer for enemies.
- **Smear:** 1–3 frames at about 50 ms that cover the whole motion.
- **Follow-through:** held longer, about 100–300 ms.
- **Recovery:** includes a 1-pixel overshoot or bounce.

On top of the poses, add impact reinforcement: a freeze or hit-stop, a target reaction, camera shake and debris. Slynyrd's measured timings are a solid default table: a sword is 100/50/50/50/100/50 ms (400 ms total), a spear 550 ms and a hammer 800 ms. Cut in-betweens rather than adding them, and keep silhouettes and smears clean, because stray pixels read as noise.

### Cited Findings

**Phase structure**
- Saint11's "Anatomy of an Impact" has five phases: Idle → Anticipation → Motion → Overshoot → Rest. "Anticipation makes the motion feel stronger", "Make the target object bounce and react properly", "Shake camera and target" — [Saint11 Impact](https://saint11.art/img/pixel-tutorials/Impact-export.gif)
- Saint11's Swords card says "most attack animations can be broken down in 3 parts":
  - **Wind-up:** "best for NPCs, usually avoided for player char"
  - **Overshot:** "exaggerated, motion blur, wind FX"
  - **Recover:** "careful with feet and leg movement, longest and slowest part"
  - [Saint11 Swords](https://saint11.art/img/pixel-tutorials/Swords.gif)
- Slynyrd #56 says attacks have 4–5 phases:
  - Anticipation (1 frame)
  - Smear ("multiple brief frames", showing the fastest movement and the weapon's path)
  - Rebound (1 frame, hammer only: a bounce after hitting the ground)
  - Follow Through (1 frame, full extension, "held longer to show commitment and weight", no smear)
  - Recover (1 frame, can be delayed for heavy weapons)
  - [Slynyrd Pixelblog 56](https://www.slynyrd.com/blog/2025/5/23/pixelblog-56-top-down-character-attack-animation)

**Exact frame timings (ms per frame)**
- Slynyrd #56 uses 6 frames per attack in all 8 directions:
  - **Sword:** 100, 50, 50, 50, 100, 50 ms = 400 ms
  - **Spear:** 200, 50, 50, 50, 150, 50 ms = 550 ms (longer anticipation and follow-through show the commitment a long weapon needs)
  - **Hammer:** 250, 50, 50, 50, 300, 100 ms = 800 ms, plus screen shake and a rebound frame. "Sharp smear geometry conveys impact better than curves."
  - [Slynyrd Pixelblog 56](https://www.slynyrd.com/blog/2025/5/23/pixelblog-56-top-down-character-attack-animation)
- Slynyrd #8, on cycles:
  - An 8-frame run at 80 ms per pose. Cut to 4 frames, each pose went to 160 ms, keeping the same loop length. The 6-frame run is the author's default.
  - "Keyframes should be dramatic enough that the motion reads even without in-betweens". Too many in-betweens make motion look sluggish.
  - Idle cycles in 8-bit JRPGs are often 2 frames.
  - [Slynyrd Pixelblog 8](https://www.slynyrd.com/blog/2018/8/19/pixelblog-8-intro-to-animation)
- Saint11's attack card: "This simple attack anim has 3 frames for the attack and 4 frames to return to idle. It's all about timing." "It's important that there's no anticipation frame or players will feel input lag." "Frame 8 is a bounce, so it goes more to the left than frame 1." — [Saint11 Attack Anim](https://saint11.art/img/pixel-tutorials/AttackSheet.gif)

**Anticipation vs responsiveness**
- Slynyrd #9 on gameplay tuning:
  - "Too much anticipation causes an input-lag feel. Too much recovery makes the character feel sticky and vulnerable."
  - Short, low-frame animations suit responsive gameplay. Most pixel-art games use fewer frames than the article's examples.
  - Heavier weapons (maces, two-handed axes) need slower anticipation and recovery.
  - [Slynyrd Pixelblog 9](https://www.slynyrd.com/blog/2018/9/8/pixelblog-9-melee-attacks)
- Saint11 Top Down Attack: anticipation means moving the weapon in the opposite direction of the attack, and is "usually avoided when drawing player characters" — [Saint11 Top Down Attack](https://saint11.art/img/pixel-tutorials/TopDownAttack.gif)
- Slynyrd #56: longer wind-ups feel more impactful but add "input delay" — [Slynyrd Pixelblog 56](https://www.slynyrd.com/blog/2025/5/23/pixelblog-56-top-down-character-attack-animation)

**Smears, motion blur and arcs**
- Saint11 Impact, "Cut out those frames!": "Remove frames between rest and target position for a faster and stronger movement" and "Add lots of motion blur to illustrate the movement" — [Saint11 Impact](https://saint11.art/img/pixel-tutorials/Impact-export.gif)
- Saint11 Motion Blur card:
  - The blur "smears the image like it's trying to connect it to the previous frame".
  - "Lighter colors 'bleed' over darker colors", and "darker colors are used for fading".
  - "Complementary flashing: if your animation is very fast you can flash colors to mix them; this gives a very dynamic feeling."
  - "Motion blur is also a cheap way to convey complicated movement."
  - [Saint11 Motion Blur](https://saint11.art/img/pixel-tutorials/MotionBlur.gif)
- Saint11 Top Down Attack, Slash: "The first frame should do the full motion", then "slowly stabilize while reducing the motion blur" — [Saint11 Top Down Attack](https://saint11.art/img/pixel-tutorials/TopDownAttack.gif)
- Saint11 Top Down Attack, Recovery: "Recover in a different motion arc than the attack" and "I like to overshoot the recovery in the last frame" — [Saint11 Top Down Attack](https://saint11.art/img/pixel-tutorials/TopDownAttack.gif)
- Slynyrd #9 on smears:
  - Use a single smear frame when possible. Heavy-weapon smears should be "few and fast".
  - Keep the smear on a natural path from stance to follow-through.
  - Colour gradation within a smear adds smoothness without extra frames.
  - Slightly elongate arms or the weapon at maximum extent.
  - [Slynyrd Pixelblog 9](https://www.slynyrd.com/blog/2018/9/8/pixelblog-9-melee-attacks)
- Slynyrd #56: don't smear anticipation or recover frames, because smears there "noisily distract" from the forward strike. Angular smears suggest a solid feel — [Slynyrd Pixelblog 56](https://www.slynyrd.com/blog/2025/5/23/pixelblog-56-top-down-character-attack-animation)
- Jason Tomlee on slash shapes:
  - Slashes are curved "like crescent moons", with few irregularities. "Stray pixels ruin the fluid motion of a slash animation."
  - The shape is like a flag: a wide leading head and narrow trailing ends, where the tail suggests time and speed.
  - The slash is the climax and lasts only "1-2 frames". It should be designed as the trace of the swing.
  - [Jason Tomlee Tutorial 2](https://jasontomlee.itch.io/slashfx/devlog/629732/tutorial-2-slash-shape-fundamentals)
- Jason Tomlee on concepting:
  - Set the style first (e.g. diagonal, sharp, fire-like vs small, bubbly).
  - Sketch in outlines ("Outlines help you perceive depth without having to use multiple colors").
  - Thick lines read as near and thin lines as far.
  - Polish one frame before animating.
  - [Jason Tomlee Tutorial 1](https://jasontomlee.itch.io/slashfx/devlog/555428/tutorial-1-how-to-concept-a-slash)
- Slynyrd #9 on arcs: the sample sword attack covers a 90° arc. "Wide-arc attacks are slow but powerful. Small-arc attacks like pierces are fast with weak to moderate power." — [Slynyrd Pixelblog 9](https://www.slynyrd.com/blog/2018/9/8/pixelblog-9-melee-attacks)

**Easing, squash and stretch**
- Saint11 Easing:
  - "Easing is all about acceleration." Linear movement looks "dull and uninteresting".
  - "Back in/out, also called anticipation and overshoot, specially useful for attacks and other fast or strong movements."
  - "Sometimes I even skip the middle frame to make the movement stronger."
  - "The distance between drawings gives us the feeling of acceleration." "Making a trail is good for fast movement."
  - [Saint11 Easing](https://saint11.art/img/pixel-tutorials/Easings.gif)
- Saint11 Squash & Stretch:
  - "Mass never changes": when changing width, also change height.
  - "Stretching is a good and cheap way of smoothing fast animations".
  - "The preparation squashes the object in the opposite direction of the action".
  - "Stiff objects do not deform as much".
  - "Mix with motion blur for an extreme effect". "Add squash and stretch tweens to your game code for more dynamism."
  - [Saint11 Squash](https://saint11.art/img/pixel-tutorials/Squash.gif)

**Holds, freeze frames and hit-stop**
- Saint11 Impact, Freeze Time: "I like to pause one frame before the impact", "Do not pause for too long", "Use only for very exaggerated impacts" — [Saint11 Impact](https://saint11.art/img/pixel-tutorials/Impact-export.gif)
- Slynyrd #9:
  - Hold follow-through "slightly longer than the other frames to suggest weight".
  - Freeze time means holding anticipation poses or strong-impact frames for a few extra frames, subtly, and only for exaggerated actions.
  - After recovery, shift the stance 1 pixel for 1 frame as overshoot. The faster the motion, the greater the overshoot.
  - [Slynyrd Pixelblog 9](https://www.slynyrd.com/blog/2018/9/8/pixelblog-9-melee-attacks)
- Sakurai on hitstop (fan translation):
  - Attacker and victim freeze for the same time. More damage generally means longer hitstop, with a cap on the maximum.
  - Projectiles get less hitstop. Electric attacks get an automatic increase.
  - Hit characters vibrate during hitstop: side to side on the ground, up and down in the air. Vibration "starts large and decreases", and amplitude is adjusted for camera distance.
  - Hurtboxes stay stationary during the vibration.
  - The victim transitions into the hurt pose over 4 frames during hitstop.
  - Hitstop is less common in Dynasty-Warriors-style games, partly because freezing against many enemies would slow the game.
  - [Source Gaming](https://sourcegaming.info/2015/11/11/thoughts-on-hitstop-sakurais-famitsu-column-vol-490-1/)
- SmashWiki gives example hitlag for a 15%-damage hit: about 8 frames in Melee, 10 in Brawl/Smash 4 and 15 in Ultimate, at 60 fps. This comes from a search excerpt, not a full read — [SmashWiki Hitlag](https://ssbwiki.com/Hitlag)

**Impact payoff and secondary elements**
- Saint11 Impact, Exaggeration: "Motion blur, Smoke particles, Shrapnel/Debris, Things affected by gravity" — [Saint11 Impact](https://saint11.art/img/pixel-tutorials/Impact-export.gif)
- Nijman's "Art of Screenshake": shake the screen "slightly in the opposite direction of the player's gunfire", and give enemies a 33% chance to explode harmlessly on death (variety) — [Game Developer](https://gamedeveloper.com/design/vlambeer-co-founder-shares-advice-on-building-better-action-games)

**Top-down specifics**
- Saint11 Top Down Attack: "Think of stacked layers lunging forward", "Don't forget to move the opposing arm/leg", "Keep one foot grounded", "Try rotating the head (just a little)" — [Saint11 Top Down Attack](https://saint11.art/img/pixel-tutorials/TopDownAttack.gif)
- Slynyrd #56:
  - 8 directions, with the weapon kept in the same hand in all of them.
  - Weapon angle varies slightly per direction so the hitbox stays roughly balanced.
  - Minor "jankyness" from frame-by-frame rotation "wouldn't be noticed in a practical context".
  - [Slynyrd Pixelblog 56](https://www.slynyrd.com/blog/2025/5/23/pixelblog-56-top-down-character-attack-animation)

**Sub-pixel animation**
- Saint11 "<1 Pixel Movement" tricks:
  - Move part of the object first, because too many steps make it look bent.
  - Create an extra pixel, then slide it through the line.
  - Move the interior before or after the silhouette, and use dark colours near borders.
  - Fade colours for an illusion of sub-pixel movement, but too many colours make everything look blurry.
  - "Mostly move light; avoid moving shapes."
  - "Note that the silhouette barely changes."
  - Slide line-breaking points for very subtle movement.
  - [Saint11 Subpixel](https://saint11.art/img/pixel-tutorials/Subpixel.gif)

**Readability and silhouettes**
- Saint11 Character Design 1:
  - "The silhouette is the prologue, the first thing the viewer will notice."
  - "Snake-like shapes, long limbs, pointed edges convey danger." Complicated and sharp shapes also convey danger.
  - "You can sketch the anim using silhouettes; it's easier and you make sure the action is easy to read."
  - Add strong, recognizable elements to the silhouette.
  - [Saint11 Silhouette](https://saint11.art/img/pixel-tutorials/Silhouette.gif)
- Saint11 Environmental Hazards:
  - "Add a tell before the action". "Sharp shapes and spasmic movement convey danger". "Red or light green are great for danger zones".
  - "Flashing lights are always good to signal dangerous things". "A good impact will show the player how dangerous the trap is".
  - "I always avoid rotating pixel art; when possible use motion blur to fake it."
  - [Saint11 Hazards](https://saint11.art/img/pixel-tutorials/Hazards.gif)
- Slynyrd #33: use flat colour for small sprites, because shading adds noise that undercuts the motion — [Slynyrd Pixelblog 33](https://www.slynyrd.com/blog/2021/7/16/pixelblog-33-wind-effects)

### Inferences
- **Default timing table for the game,** adapted from Slynyrd #56 and Saint11:

  | Attack | Frames (ms) | Total |
  |---|---|---|
  | Player-tamed dino light bite / claw | 0–50 (optional anticipation) → 50 smear → 50 smear → 100 follow-through → 50 → 50 recover | about 350–400 ms |
  | Heavy tail swipe or headbutt | 200 → 50 → 50 → 50 → 200 → 100 (hammer-like, with screen shake and rebound) | about 650 ms |
  | Charge / gore (spear-like) | 200 → 50 → 50 → 50 → 150 → 50 | 550 ms |

  - Wild or hostile dinos should get a longer, clearly readable tell (150–300 ms, plus an optional 1-frame flash or "!"). Saint11 and Slynyrd both reserve wind-ups for NPCs and fault player wind-ups for input lag.
- **Quadrupeds:** apply Saint11's "stacked layers lunging forward" to the head, neck and torso. Keep the back feet planted (Saint11's "keep one foot grounded") and let the head and jaw lead. For tail swipes, the tail is the weapon: draw one wide crescent smear for the tail path, following Tomlee's crescent and flag rule.
- **Converting Smash's 60 fps hitlag to ms:** 8 frames ≈ 133 ms, 10 ≈ 167 ms, 15 = 250 ms. Those are for a competitive fighter. Given Saint11's "do not pause too long", a mobile action game should probably use about 40–80 ms for normal hits and 100–150 ms for heavy or critical hits, scaled by damage and capped. This scaling is my synthesis and should be playtested.
- **Phones:**
  - Favour fewer, bolder frames and single-colour smears with a light core. Lighter colours over darker follow Saint11's motion-blur rule.
  - Thin 1-pixel trailing tails disappear at phone scale, so make the smear head 2–4 px thick at the game's base resolution.
  - Avoid rotating sprites in code; draw the directions instead (Saint11's Hazards card).

### Gaps
- I found no free source specific to quadruped or dinosaur attack animation. Slynyrd #25 Motion Cycles covers a dog's locomotion but was not read, and attacks are not covered.
- No pixel-art source gave hit-stop durations in ms. The ms figures above are inferences from Smash frame counts and Saint11's qualitative advice.

---

## Key Question 3: How are 2D effects designed (shape language per element, life cycle, colour ramps and limited palettes, additive light, outlines, layering, effect frame timing)?

### Takeaway
Treat every effect as a life cycle: a tell or wind-up, then a contrast-frame or white-flash climax, then a fall-off where elements dissipate one by one. Build it from a few layers (flash or core, blast shape, particles or sparks, smoke or debris), each animated one element at a time. Shape language does the element identification:
- **Fire:** wavy upward tongues, bright at the base.
- **Electricity:** sharp zig-zags, very fast, with blank frames.
- **Light/holy:** rounded or square shapes, slow sparks.
- **Dark (and, by extension, poison):** fluid spirals with complementary colours.
- **Wind:** spinning rings plus visible dust.
- **Water:** layered 1-px ripples and rising bubbles.
- **Ice:** angular planes and a cold blue ramp.
- **Rock/debris:** simulated pieces with gravity.

Colour comes from short hue-shifted ramps with a warm, bright core and cooler, darker edges. Readability means visual impact matches gameplay impact, the hit area is honest, and there is no gratuitous detail.

### Cited Findings

**Life cycle and timing**
- VFX Apprentice on timing:
  - Phases: wind-up ("leads the player to believe something is about to happen"), climax (the moment the effect "pops"), fall-off (fade and dissipation), and "spikes" (any high-intensity moment).
  - Plan timing with grey block-ins before shaders or textures.
  - Instant effects skip anticipation ("impulse"). Ambient loops are "rhythm".
  - "Even instant effects should dissipate gracefully by reducing intensity element by element."
  - In fighting games, effects must align exactly with damage.
  - "Heartbeat trick": pacing faster than about 60 BPM feels aggressive, so heal effects should stay under 60 BPM and attack effects can be faster.
  - [VFX Apprentice](https://www.vfxapprentice.com/blog/the-soul-of-effects-what-is-timing-in-vfx)
- Saint11 Explosions Part 1, "I think of explosions in layers and I animate them individually: FLASH, BLAST, FIRE, SMOKE":
  1. **Contrast flash** (a dark frame): "this will make other frames feel brighter"
  2. **White flash:** "sometimes I add some shrapnel or light lines"
  3. **Sharp blast:** "use sharp angles, avoid noise"
  4. **Fade and later frames:** "fire fades quickly, smoke fades slowly"

  Other rules from the same card:
  - "This explosion style needs at least 4 frames, but more frames will make a smoother animation."
  - "Explosion fire are like bubbles; the center is brighter and hotter."
  - "Be aware of surroundings; you can add flying bits after the explosion is done."
  - "Add multiple explosions for an extended effect."
  - [Saint11 Explosion](https://saint11.art/img/pixel-tutorials/Explosion.gif)
- Saint11 Smoke:
  - "Animate a single particle, go back and do another until the smoke is done."
  - "The first frame is a contrast frame; it makes the next frame brighter."
  - "Since I want a tiny explosion, I resolve the blast in 2 frames."
  - "When animating complex systems I always try to focus on one element at a time."
  - "Avoid breaking the shape too much or it will look like noise."
  - [Saint11 Smoke](https://saint11.art/img/pixel-tutorials/SmokeSheet.gif)
- Saint11 Breaking Objects:
  - Sequence: Impact ("most of the object is still intact") → Explosion ("just like a regular explosion; smoke, flashes and other effects") → Simulate pieces ("use at least one original shape for the eye to keep track of") → Rest.
  - "Draw first and last frames so you know the whole action", "fill the middle frames with a fast main action", "have secondary, slower actions to keep it interesting".
  - "Think of yourself as a physics engine and simulate each part". Mind different materials, which follow different trajectory arcs.
  - Use of overlapping actions: flash, smoke/dust, object particles.
  - [Saint11 Breaking](https://saint11.art/img/pixel-tutorials/Breaking.gif)

**Element shape language (Saint11 cards unless noted)**
- **Fire:**
  - "Drawing fire is about flow; I try to draw each particle or wave at a time and focus on the movement."
  - "Each fire wave starts brighter and on the bottom; use wavy shapes."
  - "Start new waves every 2 or 3 frames". "The flame speed is higher in the middle". "Avoid breaking it too early".
  - "The wave top fades in a pointy shape". "The bright colors come from bottom".
  - Simple flame = base plus particles. "The base changes the shape but keeps volume" and "particles detach from the base".
  - "A cheap technique... redrawing the same shape but failing just a little". "Ember flicks and moves slightly". "Small moves".
  - [Saint11 Fire](https://saint11.art/img/pixel-tutorials/Fire.gif)
- **Electricity / lightning:**
  - "Electric animations must be fast". "I also try animating in alternated frames adding blank frames". "I like to mix arcs, bolts and smoke". Use a contrast frame.
  - **Bolt:** first shock with "sharp angles" → "white or bright, different shape" → "wait one frame" → "fade lightning from first frame" → "wait one frame" → "dissipate fast".
  - **Arc:** "moves and dissipates; avoid too many particles; sometimes I add blank frames to make it flicker".
  - "Sparks can be resolved in only 3 frames."
  - [Saint11 Electricity](https://saint11.art/img/pixel-tutorials/Electric.gif)
- **Light / holy magic:**
  - Analogous colours, "bright and saturated". Small sparks that fall slowly or even go up, but "too many sparks will cause noise".
  - Light from above "conveys godly and heavenly things". Particle trails convey order and should "start fast then slow down".
  - "Use rounded or square shapes when possible; avoid spikes/pointy shapes". "Avoid smoke". "Avoid too many explosions".
  - Things happen sequentially (e.g. rain > explosion > symbol). Water-themed effects work well with it.
  - [Saint11 Light Magic](https://saint11.art/img/pixel-tutorials/LightMagic.gif)
- **Dark magic (closest free analogue for poison and toxic effects):**
  - "Lots of complementary colors, high contrast and purple".
  - Smoke "more fluid-like than usual, with more connections; fades in spirals and slowly".
  - "Light from below; this angle feels unnatural and weird". "I use the black circle to create contrast".
  - "Unnatural colors for lightning gives an eerie feel". "Use sharp shapes when possible". "Use overlapping animations for a chaotic feel". "Add faces or skulls".
  - The feelings it targets: unnatural, chaotic, mystical, ghostly, morbid.
  - [Saint11 Dark Magic](https://saint11.art/img/pixel-tutorials/DarkMagic.gif)
  - The Hazards card adds: "Red or light green are great for danger zones" — [Saint11 Hazards](https://saint11.art/img/pixel-tutorials/Hazards.gif)
- **Wind (Saint11):**
  - "Fast animation". "Mix moving and random patterns". Use zig-zag shapes.
  - Tornado = "a lot of spinning disks on top of each other". "Dust is emitted from the bottom and fades". "Rotate always in the same direction".
  - "Use two colors to create depth", "use lots of spinning motion", "use a ring shape as a guide for loops".
  - "We can't see the air moving, so use dust, foliage and other particles".
  - "When the wind hits the floor it can create dust 'waves'; it can also look like a shell".
  - [Saint11 Wind](https://saint11.art/img/pixel-tutorials/Wind.gif)
- **Wind (Slynyrd #33):** swirls suggest wind even when nothing moves. Dust-cloud swirls rise from the ground. Sequential timing across neighbours makes wind read as a force rather than jitter — [Slynyrd Pixelblog 33](https://www.slynyrd.com/blog/2021/7/16/pixelblog-33-wind-effects)
- **Water:**
  - Two layers. The top layer is "circles changing size": "avoid big changes, never move stuff more than 1 pixel". The bottom layer is offset at constant speed.
  - "Animate small waves individually using only one pixel chunk for each ripple".
  - Waterfalls are multiple falling particles. "Foam can be animated as a particle system (like smoke)".
  - Bubbles have random horizontal movement and fade or rise. Things underwater are displaced in a sine wave.
  - [Saint11 Water](https://saint11.art/img/pixel-tutorials/Water.gif)
- **Ice.** This card covers environmental ice rather than an attack effect:
  - Colour ramp, light to dark: snow light, snow shadow, ice glow, ice base, ice shadow, ice deep shadow.
  - Process: basic shape → shadow reflection → highlight area → "make cracks and brighter areas" → snow on top → backlight. "Reflections cycle through ice planes".
  - "Dripping water can create spikes both from the object and on ground".
  - [Saint11 Ice](https://saint11.art/img/pixel-tutorials/Ice.gif)
- **Projectiles:**
  - "The core is warmer and brighter, the borders are cooler and darker" (three example ramps: fire, blue, green).
  - "Dangerous bullets should draw more attention to themselves". "Blinking is a good and cheap way to do it".
  - "Fast bullets do not need as many details or animations" and are "usually elongated in the direction of movement".
  - "Muzzle flash and impact shrapnel are both very important; they communicate the player where the bullet starts and ends", "especially if the bullet is not visible". "Consider making bullets bigger so players can see them."
  - [Saint11 Bullets](https://saint11.art/img/pixel-tutorials/Bullets.gif)
- **Shine:** a "simple shine" is a white diagonal bar sweeping across the shape in about 4 frames. "Extra shine" adds a white fill, then a yellow flash, then a shrinking highlight. It "works fine on other shapes" — [Saint11 Shine](https://saint11.art/img/pixel-tutorials/Shine.gif)

**Colour ramps and limited palettes**
- Slynyrd #1:
  - Ramps of 9 swatches with a positive hue shift of up to 20° per swatch ("20 is about as high as I go"), so colours warm as they brighten.
  - Saturation peaks mid-ramp and never hits 0% or 100%. Avoid high saturation combined with high brightness.
  - Avoid "straight ramps" that only change brightness. Include white for contrast.
  - "A little color goes a long way with pixel art."
  - [Slynyrd Pixelblog 1](https://www.slynyrd.com/blog/2018/1/10/pixelblog-1-color-palettes)
- Saint11 Motion Blur: lighter colours bleed over darker ones, and darker colours are used for fading — [Saint11 Motion Blur](https://saint11.art/img/pixel-tutorials/MotionBlur.gif)
- Saint11 Light Magic: cold-to-warm analogous strip. Saint11 Dark Magic: complementary, high contrast — [Saint11 Light Magic](https://saint11.art/img/pixel-tutorials/LightMagic.gif); [Saint11 Dark Magic](https://saint11.art/img/pixel-tutorials/DarkMagic.gif)

**Additive light and flipbooks**
- Godot's particle docs: for a flipbook on a black background, "set the blend mode to Add instead of Mix" or make the background transparent — [Godot 2D particles](https://docs.godotengine.org/en/stable/tutorials/2d/particle_systems_2d.html)
- VFX Apprentice: many game flipbooks are hand-drawn in 2D software (Animate, Harmony, Krita, Photoshop). Keep frame edges clear in the grid so the engine doesn't crop frames — [VFX Apprentice flipbooks](https://www.vfxapprentice.com/blog/what-are-flipbooks-in-games)

**Readability and clarity (VFX in gameplay)**
- Riot (Sirhaian, 2022):
  - The primary goal "will always be to prioritize the correction of inaccurate hitbox indicators". "Gameplay readability will always prevail over thematic resonance."
  - "Spells should not be too bright or too hard to see". Remove "very fine, unneeded details" that make textures "busy".
  - "All indicators should have the exact same size on all the skins".
  - [Riot VFX updates](https://www.leagueoflegends.com/en-us/news/dev/dev-behind-the-scenes-of-vfx-updates/)
- Riot 2017 VFX style guide (via search summary): VFX should communicate a spell's gameplay space, power and function without muddling the action, and visual impact should match gameplay impact — [Riot VFX style guide](https://nexus.leagueoflegends.com/en-us/2017/10/dev-leagues-vfx-style-guide/)

**Frame budgets seen in sources**
- Slash: 1–2 frames — [Jason Tomlee](https://jasontomlee.itch.io/slashfx/devlog/629732/tutorial-2-slash-shape-fundamentals)
- Sparks: 3 frames — [Saint11 Electricity](https://saint11.art/img/pixel-tutorials/Electric.gif)
- Tiny explosion blast: 2 frames — [Saint11 Smoke](https://saint11.art/img/pixel-tutorials/SmokeSheet.gif)
- Full explosion: at least 4 frames — [Saint11 Explosion](https://saint11.art/img/pixel-tutorials/Explosion.gif)
- Fire: a new wave every 2–3 frames — [Saint11 Fire](https://saint11.art/img/pixel-tutorials/Fire.gif)
- Commercial poison and acid packs: 6–29 frames, and 16–18 frames at 32–64 px — [dreamypixelart](https://dreamypixelart.itch.io/pixel-art-effect-poison); [pimen](https://pimen.itch.io/acid-spell-effect)

### Inferences
**Element shape-language table for the dino game.** This is a synthesis of the cards above, with the source card for each element noted in its row.

| Element | Core shape | Motion and timing | Palette (core → edge) | Layers | Source basis |
|---|---|---|---|---|---|
| Fire breath / fire bite | Wavy upward tongues with pointy tops, embers | Waves spawn every 2–3 frames; tongues fastest in the middle; embers flick | White-yellow core → orange → red → dark-red smoke | Contrast frame, flame body, embers (particles), slow dark smoke | Saint11 Fire, Explosion |
| Electric (charged tail, shock bite) | Sharp zig-zag bolts and short arcs | Very fast (50 ms or 1 game frame); blank frames between; bolt → bright re-draw → gap → fade → gap → gone; sparks 3 frames | White core → cyan or yellow edge | Contrast frame, bolt, arcs, a few sparks, wisp of smoke | Saint11 Electricity; Sakurai (electric = more hitstop) |
| Ice (frost breath, ice spikes) | Angular crystalline shards and planes, ground spikes | Snap-in fast (shards appear in 1–2 frames), hold, then crack and shatter into debris | Ramp: snow light → ice glow → ice base → deep shadow (blue) | Shard sprites, glint or shine sweep, falling fragments with gravity | Saint11 Ice, Shine, Breaking |
| Poison / venom spit / toxic cloud | Blobby, fluid spirals, bubbles, drips | Slow; smoke "fades in spirals and slowly"; bubbles rise and pop; slow rhythm for DoT clouds | Light/acid green core with complementary purple shadows | Lingering cloud (looping), rising bubbles, drip splats; dark under-layer for contrast | Saint11 Dark Magic ("light green danger"), Water (bubbles), Hazards |
| Water (splash, wave slam) | Circles, arcs, droplets; 1-pixel ripples | Ripples move at most 1 px per frame; foam behaves like smoke; droplets arc with gravity | White foam → light blue → deep blue | Splash crown, droplets, foam puffs, ripple rings | Saint11 Water |
| Wind (wing gust, tail-whip wind) | Zig-zags, spinning rings, swirls | Fast; always rotate the same way; dust "waves" or "shell" where it hits the ground | Two tones only (light and mid) | Ring or swirl strokes, ground dust, leaves | Saint11 Wind; Slynyrd 33 |
| Rock / earth (stomp, ground pound) | Chunky, angular debris; cracks | Impact → burst → simulated chunks under gravity → rest; at least one large chunk the eye can track | Earth browns with a light top face | Crack decal, dust ring, chunks, small pebbles | Saint11 Breaking, Impact |
| Roar / shockwave | Expanding concentric rings or arcs, speed lines | Fast expansion with ease-out; ring thins and fades as it grows; repeat 2–3 rings in sequence | White or pale core ring, faint second ring | Ring sprites, ground dust "waves", camera shake, enemy flinch | Saint11 Wind ("ring shape", dust waves), Impact (shake camera and target) |

- **Generic hit-spark recipe:**
  1. 1 frame dark contrast or white flash on the victim
  2. 1–2 frames of a sharp star burst (white core, element-coloured rim)
  3. 2–3 frames of breakup into 3–6 sparks or chunks
  4. Dust or smoke that fades slowly

  Total about 150–250 ms at 50 ms per frame. Source basis: Saint11 Explosion, Smoke and Electricity cards.
- **Phone readability:**
  - Effect size should scale with gameplay area (Riot: the hit area must be honest).
  - Keep the brightest value in the core only.
  - Cap simultaneous particle counts, since too many sparks read as noise (Saint11).
  - Give enemy attack tells a distinctive colour plus flashing, such as red or light green danger zones with blinking (Saint11 Hazards, Bullets).
- **Effect ramps:** 3–5 colours per element, hue-shifted (Slynyrd #1), all drawn from the game's master palette. This keeps effects consistent with the sprites.

### Gaps
- I found no free tutorial specifically on poison or acid attacks, ice attack effects (as opposed to environmental ice), earth spikes, or roar shockwaves in pixel art. The rows for those elements in the table above are extrapolated from related cards. Penusbmic's paid lightning and boss-VFX videos and Gilland's commercial book would likely cover them.
- The Riot 2017 style guide's detailed sections (colour, shape language, any element guidance) could not be read; see Key Question 1.
- I found no numeric guidance on effect size relative to screen size for mobile.

---

## Key Question 4: How do you build this in Godot 4 (hit flash, dissolve, particles, additive, glow, screen shake, hit-stop, pixel-perfect, mobile performance, palettes)?

### Takeaway
- **Animation:** use AnimatedSprite2D, with per-frame relative durations, for flipbook attacks and effects. Use AnimationPlayer when the same timeline must also drive hitboxes, sounds, VFX spawns or shader parameters.
- **Hit flash and dissolve:** a tiny `canvas_item` shader with a uniform driven by a Tween.
- **Sparks and debris:** one-shot CPUParticles2D or GPUParticles2D.
- **Additive glow:** `CanvasItemMaterial.blend_mode = ADD` or `render_mode blend_add`, plus pre-drawn halo sprites. Real 2D glow needs WorldEnvironment with HDR 2D, which is not available in Compatibility.
- **Hit-stop:** `Engine.time_scale` restored by a timer that ignores time scale, or local freezing via `speed_scale` or `process_mode`.
- **Screen shake:** trauma plus noise on Camera2D.
- **Pixel-perfect:** viewport stretch with integer scaling.
- **Mobile:** prefer the Mobile or Compatibility renderer, minimise overlapping transparent area and screen-reading shaders, and keep shaders simple.

### Cited Findings

**Sprite and attack animation nodes**
- AnimatedSprite2D with SpriteFrames: frames can come from a sprite sheet, playback rate is set with "Speed (FPS)", and it is controlled with `play()`/`stop()`. AnimationPlayer "is a bit more complex than AnimatedSprite2D, but it provides additional functionality", including animating other properties. With Sprite2D you set `hframes`/`vframes` and key `frame`. "play() isn't applied instantly"; call `advance(0)` to apply it immediately — [Godot 2D sprite animation](https://docs.godotengine.org/en/stable/tutorials/2d/2d_sprite_animation.html)
- SpriteFrames supports per-frame durations: `add_frame(anim, texture, duration = 1.0, ...)`, where duration is relative. "A frame with a duration of 2.0 is displayed twice as long", and `absolute_duration = relative_duration / (animation_fps * abs(playing_speed))` — [SpriteFrames class](https://docs.godotengine.org/en/stable/classes/class_spriteframes.html)
- `AnimatedSprite2D.speed_scale`: "If set to 0, the animation will not advance." Negative values play in reverse — [AnimatedSprite2D class](https://docs.godotengine.org/en/stable/classes/class_animatedsprite2d.html)

**Shaders: hit flash, dissolve, blend modes**
- Canvas_item render modes include `blend_add` ("Additive blend mode"), `blend_mix` (default), `blend_sub`, `blend_mul`, `blend_premul_alpha` and `unshaded`. In `fragment()`, `COLOR` is "the vertex color multiplied by the color from the default TEXTURE". `TIME` is "affected by time_scale but not by pausing". `SCREEN_TEXTURE` was "Removed in Godot 4. Use a sampler2D with hint_screen_texture instead." For particles, `INSTANCE_CUSTOM.y` is the "Phase during lifetime (0.0 to 1.0)" and `.z` the animation frame — [CanvasItem shader reference](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/canvas_item_shader.html)
- `CanvasItemMaterial` offers `blend_mode` (`BLEND_MODE_ADD = 1` "Additive blending mode") and `light_mode` (`LIGHT_MODE_UNSHADED`). `particles_animation` enables sprite-sheet animation on GPUParticles2D and CPUParticles2D, which also needs `anim_speed_max > 0` — [CanvasItemMaterial class](https://docs.godotengine.org/en/stable/classes/class_canvasitemmaterial.html)
- godotshaders "Hit Flash Effect Shader" (MIT): a `uniform bool active`, toggled from an AnimationPlayer. It replaces the RGB with white and keeps alpha. The posted code is missing a semicolon after `new_color = white_color` — [godotshaders hit flash](https://godotshaders.com/shader/hit-flash-effect-shader/)
- Search results show a float-uniform variant (`flash_modifier` 0–1 set via `set_shader_parameter`, reset on a timer), and note that a simple white blink through `modulate` is sometimes easier. One caveat: `modulate` multiplies colour, so it cannot push a sprite to pure white; that is why a shader is used — [itch.io blog on Godot 4 hit flicker](https://itch.io/blog/769573/how-to-create-a-2d-hit-effect-flickeringblinking-shader-in-godot-4)
- godotshaders "Pixelated burn" (CC0):
  - Snaps UV to a `pixel_size` grid and posterizes the burn mask with `blend_steps`. Colours the edge from a `colorCurve` gradient texture and erodes alpha within a growing `radius` from a `position`, using a noise texture.
  - Defaults: `borderWidth` 0.2, `burnMult` 0.34, `pixel_size` 0.004, `blend_steps` 8.5.
  - A commenter notes `burnColor` is unused.
  - [godotshaders pixelated burn](https://godotshaders.com/shader/pixelated-burn/)
- "2D dissolve with burn edge" (mreliptik): needs a noise texture. "A burn size of 0.04 works well usually." A Godot 4.5 forum thread reports such shaders override `modulate`, and the fix is to pass modulate as its own uniform — [godotshaders dissolve](https://godotshaders.com/shader/2d-dissolve-with-burn-edge/)

**Particles**
- GPUParticles2D vs CPUParticles2D:
  - CPUParticles2D "may perform better on low-end systems or in GPU-bottlenecked situations" but won't get new features. The docs otherwise recommend GPUParticles2D. Conversion is available from the toolbar.
  - Key properties: `lifetime`, `one_shot`, `preprocess`, `explosiveness` (0 = steady, 1 = all at once), `randomness`, `fixed_fps`, `fract_delta`, `local_coords` (off by default, so emitted particles stay in world space), `draw_order`, and the visibility rect (generate it to enable culling).
  - Flipbook particles need a CanvasItemMaterial with Particle Animation and H/V Frames.
  - Godot 4.3 doesn't support physics interpolation for 2D particles.
  - [Godot 2D particles](https://docs.godotengine.org/en/stable/tutorials/2d/particle_systems_2d.html)
- The CPUParticles2D class reference says GPUParticles2D "provides the same functionality with hardware acceleration, but may not run on older devices" — [CPUParticles2D class](https://docs.godotengine.org/en/stable/classes/class_cpuparticles2d.html)
- GPUParticles2D details:
  - `amount_ratio` can vary emission live, but "Reducing the amount_ratio has no performance benefit".
  - `restart()` clears existing particles, and the `finished` signal is only emitted by one_shot emitters.
  - `preprocess` "can be very expensive if set to a high number".
  - [GPUParticles2D class](https://docs.godotengine.org/en/stable/classes/class_gpuparticles2d.html)
- Compatibility renderer: the renderers page lists only "Particle trails" and "Particle SDF collision" as unsupported, and says Compatibility is "usually good enough for 2D" — [Godot renderers](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html). Godot's particle progress report says both of Godot 4's renderers (Vulkan and GLES3) support GPU particles — [Godot blog](https://godotengine.org/article/progress-report-state-of-particles/). A user reports a shader-compilation hitch the first time each GPUParticles2D type fires on a Compatibility (web) export — [Godot forum](https://forum.godotengine.org/t/handling-particle-shader-compilation-lag-in-godot-4-web-compatibility-renderer/36170)
- GPU optimization docs: "when using shaded particles, consider forcing vertex shading" — [Godot GPU optimization](https://docs.godotengine.org/en/stable/tutorials/performance/gpu_optimization.html)

**Glow and light**
- Environment docs on 2D glow:
  - Background mode Canvas "can be used to make environment effects visible on 2D rendering, such as glow in 2D". Use "Background > Canvas Max Layer" to choose which layers glow.
  - "Since Godot 4.2, you can enable HDR for 2D rendering when using the Forward+ and Mobile rendering methods. This has a performance cost". It lets you pick glowing objects through `modulate`/`self_modulate` values above 1.
  - Without HDR 2D, "decrease Glow HDR Threshold so that pixels that are not overbright will still glow". "To prevent UI elements from glowing, make them children of a CanvasLayer node."
  - With HDR 2D on, 2D renders in linear space, so use the `source_color` hint for colour samplers. "Sprites with low opacity values generally become more visible."
  - Blend modes: Additive is the strongest, Softlight the default and weakest.
  - In Compatibility, glow "uses a different implementation", and Levels, Normalized, Strength, Blend Mode, Mix, Map and Map Strength are hidden.
  - [Godot environment & post-processing](https://docs.godotengine.org/en/stable/tutorials/3d/environment_and_post_processing.html)
- The renderers page says the 2D HDR viewport is not supported in Compatibility (which uses RGBA8), while glow is supported in all three renderers — [Godot renderers](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html)
- The `rendering/viewport/hdr_2d` setting makes 2D use an "RGBA16 format framebuffer" and linear values, "allows 2D rendering to take advantage of effects requiring high dynamic range (e.g. 2D glow)" — [ProjectSettings](https://docs.godotengine.org/en/stable/classes/class_projectsettings.html)
- Community reports:
  - A 4.4 devlog needed colour values around 1.3 to glow, with HDR 2D enabled — [initdotdev devlog](https://initdotdev.itch.io/puzzle-crossing/devlog/903593/finally-glowing-with-godot-44)
  - A pixel-art user found glow "size" only changes with viewport resolution — [Godot forum](https://forum.godotengine.org/t/how-can-i-adjust-hdr2d-glow-size/128616)
  - A 4.6 thread reports the 2D glow threshold was removed or changed. This is unverified — [Godot forum](https://forum.godotengine.org/t/2d-glow-threshold-removed-from-4-6/140229)
- The official `glow` demo uses Forward+ — [godot-demo-projects/2d](https://github.com/godotengine/godot-demo-projects/tree/master/2d)

**Hit-stop and time control**
- `Engine.time_scale`:
  - It "affects Timer, SceneTreeTimer, and all other simulations that make use of delta time".
  - "It's recommended to keep this property above 0.0, as the game may behave unexpectedly otherwise."
  - It "does not affect audio playback speed". At values above 1.0, physics may become less precise.
  - [Engine class](https://docs.godotengine.org/en/stable/classes/class_engine.html)
- `SceneTree.create_timer(time_sec, process_always = true, process_in_physics = false, ignore_time_scale = false)`: "If ignore_time_scale is true, the timer will ignore Engine.time_scale and update with the real, elapsed time" — [SceneTree class](https://docs.godotengine.org/en/stable/classes/class_scenetree.html)
- `Tween.set_ignore_time_scale(ignore = true)`: "the tween will ignore Engine.time_scale and update with the real, elapsed time. This affects all Tweeners and their delays" — [Tween class](https://docs.godotengine.org/en/stable/classes/class_tween.html)
- `Node.process_mode` values: `PROCESS_MODE_INHERIT`, `PAUSABLE`, `WHEN_PAUSED`, `ALWAYS` and `DISABLED` ("Never processes... ignoring SceneTree.paused"). These allow per-node freezing — [Node class](https://docs.godotengine.org/en/stable/classes/class_node.html)

**Screen shake**
- KidsCanCode's trauma camera:
  - A `trauma` value from 0 to 1 is added by events and decays each frame.
  - Shake amount = `trauma^trauma_power` (2 or 3).
  - Offset and roll are bounded by `max_offset` and `max_roll`.
  - It uses smooth noise rather than per-frame random values.
  - The 4.x page still uses Godot 3 syntax (`OpenSimplexNoise`, `export`); in Godot 4 use `FastNoiseLite`.
  - [KidsCanCode screen shake](https://kidscancode.org/godot_recipes/4.x/2d/screen_shake/index.html)
- The trauma model comes from Squirrel Eiserloh's GDC 2016 talk — [GDC Vault](https://gdcvault.com/play/1023146/Math-for-Game-Programmers-Juicing)
- Saint11: "Shake camera and target" on impacts — [Saint11 Impact](https://saint11.art/img/pixel-tutorials/Impact-export.gif)

**Pixel-perfect setup**
- Multiple-resolutions docs for pixel art:
  - Base sizes typically range from 256×224 to 640×480. "640×360 is a good baseline, as it scales to 1280×720, 1920×1080, 2560×1440, and 3840×2160."
  - Set Stretch Mode to `viewport`, or `canvas_items` if you need sub-pixel positions. Aspect `keep` or `expand`.
  - Set Scale Mode `integer` to avoid uneven pixel scaling; it floors the scale and adds black bars.
  - Mobile landscape guidance (not pixel-art specific): base 1280×720 with `canvas_items` and `expand`.
  - [Godot multiple resolutions](https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html)
- `rendering/2d/snap/snap_2d_transforms_to_pixel`: "CanvasItem nodes will internally snap to full pixels. Useful for low-resolution pixel art games... crisper appearance at the cost of less smooth movement, especially when Camera2D smoothing is enabled". `snap_2d_vertices_to_pixel` works similarly. `stretch/scale_mode = "integer"` "provides a crisp pixel art appearance". `default_texture_filter` sets the canvas texture filter, which you set to Nearest for pixel art — [ProjectSettings](https://docs.godotengine.org/en/stable/classes/class_projectsettings.html)
- Saint11: "I always avoid rotating pixel art; when possible use motion blur to fake it" — [Saint11 Hazards](https://saint11.art/img/pixel-tutorials/Hazards.gif)

**Mobile performance**
- Renderers: Mobile is "used by default on mobile platforms" and needs Vulkan, D3D12 or Metal. Compatibility is "suited for low-end desktop and mobile platforms" and "supports the widest range of hardware". Forward+ is not recommended for mobile — [Godot renderers](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html)
- GPU optimization docs:
  - "Transparent objects are also particularly bad for fill rate". "Transparency is particularly expensive where multiple transparent objects overlap". "Use transparent areas as small as possible".
  - "Most mobile devices use tile renderers", which make some techniques expensive. "Be very careful to test the performance of shaders, viewport textures and post processing".
  - "Consider using the simplest possible shaders". "Most Android devices do not support texture compression of textures with transparency".
  - 2D batching groups similar items into one draw call, so minimise material and texture changes.
  - [Godot GPU optimization](https://docs.godotengine.org/en/stable/tutorials/performance/gpu_optimization.html)
- The `rendering/2d/batching/item_buffer_size` setting (default 16384) is the maximum number of canvas item commands batched into a single draw call — [ProjectSettings](https://docs.godotengine.org/en/stable/classes/class_projectsettings.html)

**Palettes**
- `Gradient` supports `GRADIENT_INTERPOLATE_CONSTANT`: "color changes abruptly at each point and stays uniform between" (the docs warn it may alias in some cases) — [Gradient class](https://docs.godotengine.org/en/stable/classes/class_gradient.html)
- CPUParticles2D has `color_ramp` and `color_initial_ramp` gradient properties — [CPUParticles2D class](https://docs.godotengine.org/en/stable/classes/class_cpuparticles2d.html)
- Pixelated burn posterizes with `floor(mask * blend_steps) / blend_steps` and colours from a gradient texture — [godotshaders pixelated burn](https://godotshaders.com/shader/pixelated-burn/)

### Inferences
The following are concrete build recipes I synthesised from the cited APIs. The code is my own and has not been compiled here, so test it in the project's Godot version.

**1. Attack timeline (AnimationPlayer driving everything).**
- Keep each dinosaur's body frames in an AnimatedSprite2D. Per-frame relative durations reproduce Slynyrd's 100/50/50/50/100/50 ms, e.g. FPS = 20 with durations 2, 1, 1, 1, 2, 1.
- Use an AnimationPlayer "attack_x" track to:
  - call `play("bite")`
  - enable the hitbox only on the smear and follow-through frames
  - spawn the slash or impact VFX scene on the contact frame
  - play the SFX
- On hit, the hurt side handles flash, hit-stop, shake, knockback and particles.

**2. Hit-flash shader.** This keeps `modulate` working, because `COLOR` already includes the vertex colour and modulate.
```glsl
shader_type canvas_item;
uniform vec4 flash_color : source_color = vec4(1.0);
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
void fragment() {
    vec4 c = COLOR;                       // texture * modulate
    COLOR = vec4(mix(c.rgb, flash_color.rgb, flash_amount), c.a);
}
```
Drive it with a Tween so the flash still plays during a global hit-stop:
```gdscript
func flash(sprite: CanvasItem, time := 0.1) -> void:
    var mat := sprite.material as ShaderMaterial   # set material "Local To Scene" so instances don't share
    mat.set_shader_parameter("flash_amount", 1.0)
    var t := sprite.create_tween().set_ignore_time_scale(true)
    t.tween_method(func(v): mat.set_shader_parameter("flash_amount", v), 1.0, 0.0, time)
```
Use a pure white flash for the player and a tinted flash (element colour) for elemental damage. That matches Saint11's "white flash" contrast step.

**3. Hit-stop.** Keep the global freeze short and keep `time_scale` above 0, as the docs recommend.
```gdscript
var _stop_depth := 0
func hit_stop(duration := 0.06, slow := 0.05) -> void:
    _stop_depth += 1
    Engine.time_scale = slow
    await get_tree().create_timer(duration, true, false, true).timeout  # ignore_time_scale = true
    _stop_depth -= 1
    if _stop_depth == 0:
        Engine.time_scale = 1.0
```
- With many enemies in combat (herds, packs), prefer a local freeze. Set `AnimatedSprite2D.speed_scale = 0` and pause the victim's and attacker's movement for N ms, plus a 1–2 px side-to-side jitter that decays (Sakurai's vibration). This avoids the "freezing against many enemies slows the game" problem Sakurai describes.
- Scale duration with damage and cap it, per Sakurai: roughly 40–80 ms for light hits and 100–150 ms for heavy or crit hits; electric hits a bit longer.
- Shader `TIME` slows with `time_scale`, so shader-animated VFX also freeze during hit-stop. That is usually desirable.

**4. Screen shake for pixel art.**
- Use the trauma model with `FastNoiseLite`. Set `max_roll = 0`, because camera rotation of a low-res viewport rotates pixels, which Saint11 advises against.
- Keep `max_offset` small, e.g. 2–6 px at a 640×360 base. Snapping makes the shake move in whole pixels.
- Suggested trauma values: light hit 0.15, heavy hit 0.3, roar or ground-pound 0.5–0.6.
- Shake opposite to the attack direction for directional punch, per Nijman.
- Give players an accessibility toggle for shake. This is a design inference, not from a cited source.

**5. Particles.**
- Default to CPUParticles2D for small one-shot sparks and debris on Android. It is safe on old devices, with no GPU-particle shader-compile hitch, and fine at low counts.
- Settings: `one_shot = true`, `explosiveness` 0.8–1.0, `lifetime` 0.2–0.5 s, `amount` 4–12, `local_coords = false`.
- Use square 1–2 px textures, or a tiny flipbook via CanvasItemMaterial `particles_animation`.
- Use `color_ramp` with constant interpolation so particles step through palette colours instead of blending to off-palette tints.
- Use GPUParticles2D for larger ambient systems (smoke clouds, poison fog). Pre-warm each type once at load, off-screen, to avoid the first-fire compile hitch reported for Compatibility.
- Pool VFX scenes rather than instancing a new one per hit.

**6. Additive light without real glow.**
- Draw "glow" as hand-made halo frames: a soft 2–3-colour stepped disc. Put them on a sprite with `CanvasItemMaterial.blend_mode = ADD`, or a shader with `render_mode blend_add, unshaded`.
- Additive washes out on bright grass or sand, so put a dark contrast frame or under-shadow (normal blend) beneath big flashes. This follows Saint11's contrast frame and "black circle".
- Reserve WorldEnvironment glow plus HDR 2D for the Mobile renderer on capable devices, behind a quality setting. It is not available in Compatibility, and glow blur happens at viewport resolution.

**7. Dissolve and death.**
- Use Pixelated burn (CC0) or a pixel-snapped noise dissolve for a defeated wild dino or a despawn. Tween `radius` (or a `progress` uniform) over about 0.4–0.8 s, with an element-coloured edge gradient.
- Pass `modulate` through as a uniform if the shader overrides it.

**8. Shockwave and roar.**
- Prefer sprite-based expanding rings: a flipbook of 4–6 frames, or a Sprite2D scaled by a Tween with ease-out while alpha drops. Add dust particles at the feet, trauma 0.5 and a short local flinch on nearby creatures.
- Screen-space distortion shockwave shaders (hint_screen_texture) exist on godotshaders. On tile-based mobile GPUs the docs warn that screen-reading and post-processing need careful testing, so keep them as a high-quality-only option.

**9. Project settings checklist.**
- Base size about 640×360 (or 480×270) landscape.
- Stretch `viewport`, aspect `expand`, scale mode `integer`.
- Default texture filter Nearest.
- `snap_2d_transforms_to_pixel` on, unless camera smoothing jitters.
- Renderer: Mobile, with Compatibility as fallback for low-end devices.
- Put UI in a CanvasLayer.

**10. Mobile VFX budget** (heuristic, from the overdraw and fill-rate guidance):
- At most about 3–4 large overlapping translucent layers per effect, plus tight sprite bounds (trim transparent margins).
- One shared atlas per element, to aid batching.
- Few unique shader materials.
- Cap concurrent particle emitters.
- Disable the glow, distortion and extra-particle tiers on a "low" quality preset.

### Gaps
- I found no measured performance numbers (ms per frame, particle limits) for Godot 4 2D effects on Android devices. The budget above is heuristic.
- I could not confirm the exact Godot version in which GPUParticles2D became fully supported in Compatibility, only that the docs list just trails and SDF collision as unsupported.
- The reported 4.6 change to the 2D glow threshold is unverified.
- Canvas_item `instance uniform` support, which would avoid per-instance materials, was not confirmed in the docs I read. Using "Local To Scene" materials is the conservative approach.
- I did not fully verify the KidsCanCode recipe's original code. The shake snippet above is an adaptation, not a copy.
