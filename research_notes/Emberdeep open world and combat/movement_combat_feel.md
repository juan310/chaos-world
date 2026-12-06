# Movement and combat feel in top-down action RPGs: concrete specs for rebuilding Emberdeep (Godot 4; PC KB/M and gamepad; Android touch)

Research date: 2026-12-06. Conversions assume 60 fps (1 frame = 16.7 ms) and, where tiles are mentioned, a 16 px tile unless stated. "Estimate" marks my own derivations or recommendations. These are not sourced facts.

Source quality: exact data-mined numbers are rare for modern indie ARPGs (Hades, HLD, Death's Door, Tunic, Children of Morta). The best hard numbers found are from classic games with reverse-engineered data (Zelda: A Link to the Past), fighting-game and Smash frame data, the Enter the Gungeon wiki, and developer write-ups (Venturelli 2015, Keren 2015, Eiserloh GDC 2016, Vlambeer). Fan wikis and blogs are marked as such.

## Movement: speeds, acceleration, 8-way vs analog, facing, avoiding "ice skating" or sluggishness

### Takeaway
The best-documented top-down benchmark is Zelda: A Link to the Past (ALttP). Link walks at 1.5 px/frame (90 px/s, about 5.6 tiles/s on 16 px tiles) with effectively instant start and stop. Diagonal per-axis speed drops to 1.0 px/frame, so diagonal travel is about the same speed as cardinal travel. For analog input, use a radial dead zone (not per-axis) and rescale past the dead zone. Snap movement direction instantly, but smooth aim or facing rotation.

### Cited Findings
- **ALttP walk speed:** cardinal walking uses speed byte $18 = **1.5 px/frame** ("the speed byte divided by 16 is your pixels per frame"). Diagonal walking is **1.0 px/frame on each axis** (about 1.41 px true distance), so diagonal is roughly normalized and not faster. Post dated 2026-09-02. — [GamerTagMythras ALttP movement speed guide](https://gamertagmythras.com/blog/zelda-a-link-to-the-past/alttp-movement-speed-guide)
- **ALttP Pegasus Boots dash:** **4.0 px/frame** cardinal (240 px/s, about 2.7x walk). It needs a **30-frame stationary charge-up** with velocity zeroed. The break-even against walking is **72 px (about 4.5 tiles)**. A 256 px trip takes about 94 frames dashing vs about 171 walking. — [GamerTagMythras](https://gamertagmythras.com/blog/zelda-a-link-to-the-past/alttp-movement-speed-guide)
- **ALttP slowed states** (a useful model for "attacking/charging slows you"): walking with a charged sword or a carried object is **1.25 px/frame** (about 83% of walk). Tall grass and shallow water are 1.25 px/frame. Slopes are 1.0 px/frame. — [GamerTagMythras](https://gamertagmythras.com/blog/zelda-a-link-to-the-past/alttp-movement-speed-guide)
- **ALttP rendering:** 1.5 px/frame is shown as alternating 1 px and 2 px steps, because the SNES cannot display subpixels. This is relevant to pixel-art jitter in Godot. — [Metroid Construction forum](https://forum.metroidconstruction.com/index.php/topic,2242.0.html)
- **Enter the Gungeon input split:** on keyboard and mouse, rolls are limited to **8 directions**. On gamepad, the movement stick gives **360°** control. — [Enter the Gungeon wiki: Dodge Roll](https://enterthegungeon.wiki.gg/wiki/Dodge_Roll_(Move))
- **Analog dead zones** (Mark Venturelli, "Everything I learned about dual-stick shooter controls", 2015-08-17):
  - Raw stick noise on good hardware is about **0.05–0.15**. His example threshold is **0.3**.
  - **Axial (per-axis) dead zones feel "square and sticky"; use a radial dead zone**, comparing the length of the combined vector to the threshold.
  - Never snap aim. Interpolate toward the input direction; his example rotation speed is **12° per frame at 60 fps**.
  - Tween camera motion rather than snapping it, and keep camera acceleration low to reduce motion sickness.
  - "A good feel is a hack": use special cases, for example ignore the crosshair while moving.
  - Source: [Game Developer](https://www.gamedeveloper.com/design/everything-i-learned-about-dual-stick-shooter-controls)
- **Physical sticks vs touch:** Android's game-controller guidance warns against applying touch-swipe or virtual-joystick logic directly to physical analog sticks, because it affects movement, aiming and camera. — [Android Developers: common pitfalls](https://developer.android.com/games/sdk/game-controller/common-pitfalls)

### Inferences
- **Estimate: base walk/run speed for Emberdeep.** Use about **5–6 tiles/s** (80–96 px/s on 16 px tiles; scale for other tile sizes). This anchors to ALttP's 5.6 tiles/s. If the character sprite is about 24–32 px tall, that is roughly 3–4 character-heights per second. Faster ARPGs (Hades-like) feel closer to 7–9 tiles/s by eye, but I found no data-mined figure for them, so treat that as unverified.
- **Estimate: acceleration and deceleration.** To avoid "ice skating", reach full speed in **about 3–6 frames (50–100 ms)** and stop in **about 2–4 frames (33–67 ms)**. ALttP is effectively instant, since it reads a fixed speed byte per frame. Long decel tails (>150 ms) read as ice. Long accel ramps (>200 ms) read as sluggish. In Godot 4 use `velocity = velocity.move_toward(target, accel * delta)` with high accel/decel, or set velocity directly. Apply a turn-around boost (instant direction reversal) so a 180° change never coasts.
- **Estimate: direction rules.**
  - Keyboard: 8-way with a normalized diagonal, matching ALttP's roughly equal diagonal speed.
  - Gamepad and touch: full analog direction. Magnitude should scale speed only below about 50–60% stick deflection; above that, run at full speed.
  - Use a radial dead zone of about 0.15–0.25 on gamepad with rescaling. Venturelli's 0.3 is conservative.
- **Estimate: facing.** Keep separate move direction and aim/facing.
  - On PC KB/M, face the mouse during attacks and skills, and face the move direction otherwise.
  - On gamepad and touch, face the right-stick or auto-aim target during attacks, and the move direction otherwise.
  - Snap the sprite to 8 (or 4) facing frames, but smooth the underlying aim vector (Venturelli's 12°/frame) so gamepad aim doesn't jitter.
- **Estimate: movement while attacking.** Follow ALttP's "charged sword = 83% speed" pattern. Allow full movement while casting light skills, about 30–50% speed during heavy or charged attacks, and root during the active frames of big swings. Never block turning between attacks.
- **Estimate: pixel jitter.** On a pixel-art Godot project, keep the float position for physics but snap the rendered position to whole pixels. For the camera, use Godot 4's 2D pixel snap settings, or render to a low-res viewport and scale up, to avoid the 1-px/2-px shimmer seen in ALttP.

### Gaps
- No data-mined walk speeds or acceleration curves found for Hades, Hyper Light Drifter, Children of Morta, Tunic, Death's Door, Moonlighter, Eastward, CrossCode, Diablo III/IV or Path of Exile. PoE and Diablo publish "movement speed %" modifiers but not base units in a form I verified.
- No source found that quantifies "ice skating" thresholds. The 50–150 ms figures above are estimates.

## Dodge / roll / dash: distance, duration, i-frames, cooldown, recovery, dash-attack

### Takeaway
Gungeon's roll is a long, committed move: about 0.7 s, invulnerable only in the first half, direction locked, contact damage possible in the second half. Hades' dash is short and spammable, with i-frames for most of it, and attacking out of it (dash-strike) removes the remaining invulnerability. Hyper Light Drifter makes dashes chainable on rhythm, with each chained dash sliding further.

### Cited Findings
- **Enter the Gungeon roll (wiki):**
  - Lasts **about 0.7 seconds**.
  - **Invulnerable during the first half** of the roll; can be damaged again once the player lands.
  - **Direction cannot be changed once committed.**
  - Rolling into an enemy deals **3 damage** and slight knockback.
  - Contact damage is still taken if touching an enemy in the **second half**.
  - Rolling over a table slides and returns control **much sooner** than a full roll.
  - Items modify roll speed by +15%, +15.8% and +25%, and Springheel Boots add a mid-air second roll that extends invulnerability.
  - Source: [Enter the Gungeon wiki: Dodge Roll](https://enterthegungeon.wiki.gg/wiki/Dodge_Roll_(Move))
- **Gungeon, community claim:** one Steam user claims invulnerability covers about 3/4 of the roll. This conflicts with the wiki's "first half"; treat it as anecdotal. — [Steam discussion](https://steamcommunity.com/app/311690/discussions/0/368542585858479737)
- **Hades and Hades II dash:**
  - The dash has i-frames that let you pass through attacks and projectiles. — [Game8 Hades II guide](https://game8.co/games/Hades-2/archives/453521)
  - In Hades II, a **trail behind Melinoë shows the dash is on cooldown**; you can dash again when it dissipates. This is a good diegetic cooldown indicator. — [Game8](https://game8.co/games/Hades-2/archives/453521)
  - Community reports say you have i-frames while dashing **but not during a dash-strike**, and that attacking cancels the remaining dash immunity. — [Steam Hades II forum](https://steamcommunity.com/app/1145360/discussions/0/1736635816361430168)
  - Athena's Divine Dash boon extends dash invulnerability "substantially... on both sides". — [PC Gamer](https://www.pcgamer.com/uk/hades-guide-tips-and-tricks)
  - Some Hades II Arcana cards add dodge distance and a longer invincibility window. — [Dot Esports](https://dotesports.com/hades/news/how-to-dodge-in-hades-2)
  - An unverified community Google Doc lists "Dash Frames: 7" and "Pivot Dash Frames: 10" for Zagreus. It does not say whether this means total duration or i-frames, and I could not confirm its source. — [Google Doc (unverified)](https://docs.google.com/document/d/1TrGT9IU42fUCIBLpBgCrBioVCjg_u82acutfbcu82kM/export?format=pdf)
- **Hyper Light Drifter chain dash:**
  - Per the fan wiki, the slide **gets longer with each chained dash**, and the chain only works within certain timing windows that **narrow as the Drifter gains speed**.
  - The wiki also says "with 250ms the Drifter cannot start a chain, while with 300ms consequent dashes become very unreliable". The context is ambiguous; it appears to refer to added input or frame latency.
  - Source: [HLD Wiki: Abilities and Upgrades](https://hyperlightdrifter.fandom.com/wiki/Abilities_and_Upgrades)
  - Steam players report that chain intervals shorten over the first 4–5 dashes, then stay constant (anecdotal). — [Steam HLD discussion](https://steamcommunity.com/app/257850/discussions/0/365163686057644206)
- **ALttP Pegasus Boots** (a non-invulnerable "run-dash" model): 30-frame charge, then 4.0 px/frame. — [GamerTagMythras](https://gamertagmythras.com/blog/zelda-a-link-to-the-past/alttp-movement-speed-guide)
- **Buffered dodge pitfalls:** a buffered neutral dodge should not reinterpret its direction from the stick position at the moment the dodge fires. — [J. Margaris, Lies of P / dodge analysis](https://jmargaris.substack.com/p/dodging-in-the-lies-of-p-demo-kinda)

### Inferences
- **Estimate: Emberdeep dash spec (Hades-like, which suits a fast dark ARPG on touch):**
  - **Duration:** about 0.18–0.25 s (11–15 frames).
  - **Distance:** about 3–4 tiles (48–64 px on 16 px tiles). Use an ease-out speed curve: fast start, slower last 25%.
  - **I-frames:** about frames 1–10 (roughly the first 60–75%). Tunable; Gungeon uses the first 50% for a much longer roll.
  - **Cooldown and charges:** about 0.35–0.5 s after the dash ends, or 2 charges recharging independently (about 1 s each).
  - **Show the cooldown** with a trail, a pip or ring on the character (Hades II style), not only in the HUD. Phone players won't look at the HUD.
  - **Recovery:** movement control returns immediately when the dash ends. Allow attack and skill cancel from about 60% of the dash onward.
  - **Dash-attack:** a dedicated lunge strike when attacking during or within about 150 ms after a dash. It drops remaining i-frames, as in Hades.
- **Estimate: commitment.** Lock dash direction at the input frame (Gungeon) and evaluate the direction when the input is read, not when a buffered dash fires (Margaris). With no movement input, dash toward the facing or aim direction, never backward by default.
- **Estimate: stamina vs cooldown.** A short cooldown or charges is better for a fast Hades-style game. A stamina bar shared with attacks (Souls/Tunic-like) suits slower, deliberate combat. Pick one and don't stack both.
- **Optional HLD-style chain** (a skill-expression layer): allow re-dash in a narrow window at the end of a dash, with each chain slightly longer. This is difficult on touch, so make it optional or upgrade-gated.

### Gaps
- No verified frame data for Hades dash distance, duration, i-frame window or cooldown (the fandom wiki page returned HTTP 402).
- Death's Door and Tunic dodge numbers were not found. The following is recalled but unverified in this session: Tunic gates roll and block on a stamina bar; Death's Door uses a short roll with a brief cooldown. Verify before citing.
- Children of Morta per-character dodge values were not found.

## Attacks: combo strings, startup/active/recovery, canceling into dodge, input buffering, lunge, aim assist, heavy and charged attacks

### Takeaway
Industry practice is a short input buffer (Smash about 10 frames at the end of animations; Virtua Fighter 4 Final Tuned 12 frames), plus a cancel window that lets attacks be interrupted by dodge. Several developers found that allowing a dodge-cancel out of every attack is essential to "input fidelity". Auto-aim cones of about 30°, with projection-based measurement, work well on gamepad.

### Cited Findings
- **Buffer window:** in Super Smash Bros., buffered attacks, jumps and dodges are accepted during about a **10-frame window** (about 167 ms) at the end of most animations. — [SSB Wiki: Buffer](https://www.ssbwiki.com/Buffer)
- **Fighting-game buffer:** Virtua Fighter 4 Final Tuned's input buffer is **12 frames** (up from 11). — [VF wiki](https://host.virtuafighter.com/wiki/vf4ft-unsuccessful-evade-cancel-attack)
- **God of War-style cancels:** a well-designed buffer can be overridden by other commands before the cancel window opens. The article gives pseudo-code with separate on/off frame ranges for "cancel" and "buffer" per move. — [Game Developer: "Combat Canceled: God of War & Action Game Design"](https://www.gamedeveloper.com/game-platforms/combat-canceled-i-god-of-war-i-action-game-design)
- **Aztez developers:** Amalur-style limited cancels felt unresponsive, so they **allowed every attack to cancel into a dodge** to get "input fidelity" (2012). — [Aztez blog: "The Amalur Problem"](https://aztez.com/blog/2012/05/24/the-amalur-problem/)
- **Player complaint about buffering:** No Rest for the Wicked (2024–25) players report that "input buffering (combat queueing) feels too unresponsive in dynamic situations". Long queues lock players into actions they no longer want. — [No Rest for the Wicked forum](https://forum.norestforthewicked.com/t/input-buffering-combat-queueing-feels-too-unresponsive-in-dynamic-situations/16313)
- **Broad survey:** buffers and cancel windows need to be tuned together, with the buffer at or below the cancel window. Broad cancel rules can allow unintended chains, while short buffers reward timing and resist mashing. — [Medium: "Input Buffering, Action Canceling, and also Forbidden Knowledge"](https://medium.com/@yosispring/input-buffering-action-canceling-and-also-forbidden-knowledge-47a3f8a95151)
- **Auto-aim and aim rules** (Venturelli 2015):
  - Final auto-aim cone is **about 30°**, with an instant snap to the target and a visible cue (laser color change).
  - Measure the angle **after projecting player input onto the target direction**; raw angle differences make auto-aim too weak up close and too strong at range.
  - Let players disable auto-aim and sticky aim.
  - Use sticky aim (lower rotation speed when an enemy is on the aim path).
  - Source: [Game Developer](https://www.gamedeveloper.com/design/everything-i-learned-about-dual-stick-shooter-controls)
- **Charged-attack movement model:** ALttP slows Link to 1.25 px/frame (about 83% speed) while holding a charged sword. — [GamerTagMythras](https://gamertagmythras.com/blog/zelda-a-link-to-the-past/alttp-movement-speed-guide)
- **Mobile auto-target:** Diablo Immortal basic attacks **auto-target the closest enemy**, skills default to the auto-target, and **press-and-drag on a skill aims it manually**. Holding also charges some skills. — [Diablo Immortal wiki: Controls](https://diabloimmortal.wiki.gg/wiki/Controls) / [Fextralife](https://diabloimmortal.wiki.fextralife.com/Controls)

### Inferences
- **Estimate: Emberdeep 3-hit light combo** at 60 fps (typical of Hades and Children of Morta by feel, not data-mined):

  | Hit | Startup | Active | Recovery | Damage | Lunge |
  |---|---|---|---|---|---|
  | 1 | 4–6 f | 2–4 f | 10–14 f | 100% | 4–8 px forward |
  | 2 | 4–6 f | 2–4 f | 12–16 f | 100–110% | 4–8 px forward |
  | 3 (finisher) | 8–10 f | 3–5 f | 20–28 f | 150–200% | 10–16 px forward, knockback |

  - Combo continuation window: about 250–400 ms after a hit's active frames. The combo resets after that.
  - Total 3-hit string: about 0.9–1.2 s.
- **Estimate: input buffer.** Buffer attack, dash and skill inputs for **about 100–150 ms (6–9 frames)**, consistent with Smash (10 f) and VF4 (12 f).
  - Buffer only the **most recent** input, and give dash priority over attack.
  - Clear the buffer on hit-stun.
  - Avoid long queues (the NRftW complaint).
- **Estimate: dodge-cancel.** Allow dash to cancel any attack's **recovery** frames always, and the startup frames of light attacks. Heavy and charged attacks may be uncancelable during active frames (commitment). Optionally allow skill-cancel on hit.
- **Estimate: lunge and target snap.**
  - **Lunge:** when an enemy is within about 1.5–2 tiles in a roughly 60–90° cone of the aim direction, snap facing to it and add a small lunge (up to about 1 tile, clamped so you stop at the enemy's edge).
  - **Mobile:** with no stick input, attack the nearest enemy within about 4–6 tiles.
  - **Gamepad:** use about a 30° projection-based cone (Venturelli).
  - **KB/M:** use the raw cursor direction plus a small (about 10–15°) magnetism.
- **Estimate: heavy and charged attacks.** Hold to charge for 0.4–0.8 s for tier 1 and about 1.2 s for tier 2. Show visible charge stages (flash or sound at each tier). Move at about 50–80% speed while charging (ALttP's 83%). Release fires; taking damage cancels the charge only if the hit staggers.

### Gaps
- No verified startup/active/recovery frame data for Hades weapons, Children of Morta, Death's Door, Tunic, Diablo or PoE (most ARPGs scale by "attack speed" instead). The combo table above is an estimate.
- Exact Hades input buffer length was not found.

## Hit feel: hitstop, screen shake, knockback, hit flash, stagger and poise, damage numbers

### Takeaway
Scale hitstop with hit strength:

| Source | Light | Medium | Heavy |
|---|---|---|---|
| Fighting games (Capcom) | 8 f | 12 f | 16 f |
| Action-game blogs | 2–4 f | 5–8 f | 8–12 f |

Freeze attacker and target, not the whole game. Model screen shake on Eiserloh's "trauma" (0–1, shake = trauma², decaying over time), so many small hits never sum to a nauseating shake. Vlambeer's list of juice adds bigger impacts, more enemies with lower HP, permanence (corpses, debris) and brief slow motion.

### Cited Findings
- **Fighting-game hitstop:** Capcom's Street Fighter seminar gives an example where light, medium and heavy attacks cause **8F, 12F and 16F** of hit/block stop (133, 200 and 267 ms). Hitstop is usually systematic per game. — [Capcom SF Seminar](https://game.capcom.com/cfn/sfv/column/131545?lang=en)
- **Action-game hitstop** (lower-authority game-feel blogs; exact page attribution between these two not verified):
  - Light hits 2–4 frames, medium 5–8, heavy or parry 8–12.
  - "Beyond about 20 frames starts to feel like a bug".
  - An alternative set: light weapons 2–3, medium 4–6, heavy 6–10 frames at 60 fps.
  - Hitstop should freeze **both attacker and target**.
  - Global `timeScale = 0` also freezes UI, audio and effects, so freezing only the involved characters is often preferred.
  - Sources: [gamejuice: hit-stop frame trick](https://gamejuice.pages.dev/articles/hit-stop-frame-trick); [Bugnet: fixing hitstop feel](https://bugnet.io/blog/how-to-fix-hitstop-or-freeze-frame-feeling-off)
- **Hitstop in a big release:** PC Gamer argued Monster Hunter Wilds felt weaker because hitstop was reduced, showing how much players notice it. — [PC Gamer](https://www.pcgamer.com/games/rpg/capcom-if-youre-listening-monster-hunter-wilds-needs-its-hitstop-back)
- **Vlambeer's "Art of Screenshake"** (Jan Willem Nijman, Control Conference, Amsterdam):
  - Took a dull shooter and applied about **30 small tweaks**. — [Game Developer](https://gamedeveloper.com/design/vlambeer-co-founder-shares-advice-on-building-better-action-games)
  - Topics include basic animation and sound, lowering enemy HP, adding more enemies, bigger explosions, smoke and debris for permanence, and slow motion. — [Univ. Bayreuth GxD Game Feel slides](https://medienwissenschaft.uni-bayreuth.de/wp-content/uploads/GxD-10-Game-Feel.pdf)
- **Trauma-based screen shake** (Squirrel Eiserloh, GDC 2016, "Math for Game Programmers: Juicing Your Cameras With Math"):
  - Shake strength comes from a **trauma value in 0–1** that decays over time and is clamped after each increase. — [GDC Vault](https://gdcvault.com/play/1023146/Math-for-Game-Programmers-Juicing); [Bevy 2D screen shake example](https://bevy.org/examples/camera/2d-screen-shake/)
  - Shake intensity is **the square of trauma**, which makes small and big hits distinct and lets shake fade faster than trauma. — [wikidocs (Korean) summary](https://wikidocs.net/461506)
  - Godot implementations exist. — [KidsCanCode Godot recipe](https://kidscancode.org/godot_recipes/3.x/2d/screen_shake/); [Godot asset: Simple Camera Shake](https://godotengine.org/asset-library/asset/735)
- **Gungeon roll contact:** rolling into an enemy deals 3 damage and slight knockback. Small physical feedback even on a defensive move. — [Enter the Gungeon wiki](https://enterthegungeon.wiki.gg/wiki/Dodge_Roll_(Move))

### Inferences
- **Estimate: Emberdeep hitstop table.** Freeze only the attacker and target nodes, and keep particles and UI running.

  | Hit | Frames | Time |
  |---|---|---|
  | Light combo hit | 3–4 f | 50–67 ms |
  | Combo finisher or heavy | 6–8 f | 100–133 ms |
  | Critical hit | 8–10 f | 133–167 ms |
  | Kill blow on elite, parry, boss break | 10–14 f | 167–233 ms, optionally with 0.2–0.3 s at 30–50% time scale (Vlambeer slow-mo) |
  | Player getting hit | 4–6 f | stronger red flash plus shake |

  Never exceed about 20 f. With multi-hit or AoE, don't stack hitstop: take the max, not the sum.
- **Estimate: screen shake (trauma model).**
  - Trauma added per event: light hit +0.1, heavy +0.25, crit +0.35, player hurt +0.4, explosion or boss slam +0.6.
  - Decay about 1.0–1.5 trauma/s. Shake = trauma² × max offset.
  - Max offset about 4–8 px for a low-res pixel game; noise-driven, not random per frame.
  - Optionally add a small rotation (≤1–2°). Avoid rotation if it breaks pixel crispness.
  - Add a directional "camera kick" of 1–3 px in the hit direction for heavy hits.
  - Provide a "screen shake" slider (0–100%) in options, especially for mobile.
- **Estimate: knockback.**
  - Light hits: 2–6 px, or none on heavy enemies.
  - Finisher or heavy: about 0.5–1.5 tiles over about 0.1–0.15 s with ease-out.
  - Bosses: none (poise).
- **Estimate: hit flash.** Pure-white (or ember-orange to fit the palette) sprite flash for 1–3 frames (about 50 ms) via a Godot shader uniform. Add a brief squash or scale-pop (110% for 2 frames) on the target.
- **Estimate: poise and stagger.**
  - Each enemy has a poise meter. Light hits deal small poise damage; a stagger triggers at 0 and plays a 0.3–0.6 s hurt animation.
  - Fodder: stagger on every hit.
  - Elites: stagger on finishers only.
  - Bosses: break bar only.
- **Estimate: damage numbers.** Small pixel font with a short arc or float of about 0.6–0.8 s. Crits are larger with a different color. Merge rapid hits on one target into an accumulating number to avoid clutter on phones. Make them toggleable.

### Gaps
- No verified Hades, Children of Morta or Death's Door hitstop frame counts.
- The often-quoted Vlambeer Nuclear Throne breakdown (camera kick of "about 6 px", fast-decaying shake) appeared in a search snippet attributed to an infovore.org post, but the fetched page did not contain it. Unverified.
- Eiserloh's exact recommended max angle and offset values were not retrieved from the talk itself.

## Skills and cooldowns: count, cooldown lengths, resources, casting while moving, telegraphed AoE

### Takeaway
Diablo IV uses 6 skill slots unlocked gradually. Basic skills are free, have no cooldown and generate resource; Core skills spend it; other actives have cooldowns; one Ultimate is allowed. Diablo Immortal shows the mobile version: a primary attack plus a handful of skill buttons, auto-targeted by default and drag-to-aim.

### Cited Findings
- **Diablo IV skill structure:**
  - **Six hotbar slots**, unlocked gradually; the full bar is available by about level 8. — [Gamepressure: Diablo 4 interface](https://www.gamepressure.com/diablo-iv/interface/z0109a5); [Dot Esports](https://dotesports.com/diablo/news/how-to-unlock-more-skill-slots-in-diablo-4)
  - **Basic skills cost nothing, have no cooldown and generate the Primary Resource**; **Core skills spend resource** and are the main damage dealers. — [GGRecon: active skills](https://ggrecon.com/guides/diablo-4-active-skills); [Maxroll skill tree overview](https://maxroll.gg/d4/getting-started/skill-trees)
  - Other active skills go on cooldown, and only **one Ultimate** can be invested in. — [GGRecon](https://ggrecon.com/guides/diablo-4-active-skills)
  - Resources are class-specific; for example, Barbarian **Fury** is generated by skills or by taking damage. — [Maxroll: Barbarian overview](https://maxroll.gg/d4/resources/barbarian-class-overview)
- **Diablo Immortal on mobile:**
  - A virtual stick on one side; primary attack and skill buttons on the other.
  - Skills default to the auto-targeted enemy; press-and-drag aims manually; holding charges some skills.
  - Skill-targeting sensitivity is adjustable, and primary-attack aim can be toggled.
  - Source: [Fextralife: Diablo Immortal Controls](https://diabloimmortal.wiki.fextralife.com/Controls); [Den of Geek](https://www.denofgeek.com/games/diablo-immortal-control-options-supported-controllers-mouse-keyboard)
  - Reviewers found ability-heavy classes (Monk, Mage) harder to control by touch. — [TechRadar](https://www.techradar.com/news/ive-played-diablo-immortal-how-blizzards-dark-action-rpg-plays-on-smartphones)

### Inferences
- **Estimate: Emberdeep skill kit** (it must fit 1 touch screen and 1 gamepad):
  - **Inputs:** Attack (combo), Dash, and **3 active skills**, plus optional 1 Ultimate. That is 5–6 buttons on mobile, matching Diablo Immortal's layout.
  - **Resource:** use one resource (e.g. "Ember"), built by landing melee hits and spent on skills. This gives a Diablo IV generator/spender loop without a separate basic skill, and it rewards aggression.
  - **Cooldowns:** add short cooldowns to strong skills only:
    - Mobility or utility skill: 4–8 s
    - AoE nuke: 8–15 s
    - Ultimate: 45–90 s, or charged by damage dealt
- **Estimate: casting while moving.**
  - Instant and projectile skills can be cast while moving.
  - Big AoE skills root for their 0.2–0.4 s cast animation.
  - Channelled skills slow movement to about 50%.
- **Estimate: AoE telegraphs for player skills.**
  - On KB/M, show a ground decal at the cursor while the key is held, and cast on release (quick-cast as an option).
  - On touch, drag-to-aim with a range ring and a cancel zone (drag back to the button to cancel), as in Diablo Immortal.
  - Tap = auto-target the nearest enemy.

### Gaps
- No verified cooldown values or skill counts for Hades, Children of Morta, Path of Exile (1/2) or Last Epoch were gathered in this session. Recalled but unverified (verify before use):
  - Hades uses Attack / Special / Cast / Dash / Call with limited Cast ammo.
  - Death's Door has a few magic charges refilled by melee hits.
  - Children of Morta gives each character a small set of cooldown skills plus a rage/fury mechanic.
  - PoE/Last Epoch use mana with a mix of cooldown and spammable skills, with Last Epoch at 5 skill slots.

## Enemy telegraphs and fairness: wind-ups, indicators, simultaneous attackers (tokens), aggro ranges

### Takeaway
Limit how many enemies may attack at once with an attack-token pool (popularized by id Software's GDC talk on DOOM 2016). Enemies must hold a token to attack and release it afterward. A common starting point is 1 melee and 2 ranged attackers per player at a time, with heavy attacks costing more tokens.

### Cited Findings
- **Attack tokens:**
  - Enemies must claim tokens from a shared pool before attacking and release them when the attack ends or is aborted.
  - id's AI team described per-attack-type token limits for DOOM (2016) at GDC.
  - A suggested starting point is **1 melee, 2 ranged and 1 heavy** attacker per target.
  - Rationale: "a player can track roughly one incoming melee attack and a couple of ranged shots at a time".
  - Source: [StraySpark: attack token system](https://www.strayspark.studio/blog/attack-token-system-ue5-group-combat-that-feels-fair) (blog summary; I did not view the original DOOM GDC talk)
- **Token costs:** an indie devlog (2025-10-23) uses 1 token for basic enemies and **3 tokens for a boss slam**. — [Iron Reclamation devlog](https://lghts.itch.io/iron-reclamation/devlog/1092177/making-combat-feel-good-fair-readable-and-responsive-ai)
- **Battle circle:** "the maximum allowed number of simultaneous attackers is critical in balancing your battle circle". Non-attacking enemies circle at a distance. — [Envato Tuts+: Battle Circle AI](https://code.tutsplus.com/battle-circle-ai-let-your-player-feel-like-theyre-fighting-lots-of-enemies--gamedev-13535t)
- **Token allocation:** some implementations score requests by distance, line of sight and wait time, and keep separate slots for melee and ranged. — [Signals and Light: simultaneous attacks](https://signalsandlight.substack.com/p/how-do-simultaneous-enemy-attacks); [Unreal forum: limiting melee attackers to 3](https://forums.unrealengine.com/t/trying-to-implement-a-mechanic-so-only-3-enemies-at-a-time-get-into-melee-with-a-player/773566)

### Inferences
- **Estimate: telegraph durations.**

  | Attacker | Wind-up | Tell |
  |---|---|---|
  | Fodder melee | 0.4–0.6 s | flash, pose, sound |
  | Elite heavy | 0.7–1.0 s | — |
  | Boss slam | 1.0–1.5 s | ground decal that fills over the wind-up |
  | Ranged | 0.3–0.5 s | aim laser or glow before firing |

  - The tell should start at least as long before impact as your dash startup plus human reaction time (about 250 ms) plus mobile input lag (about 50–100 ms).
  - Use the dark palette's light sources: a bright ember glow on the weapon is highly readable in a dark game.
- **Estimate: token settings.**
  - Pool per player: 2 melee + 2 ranged tokens, with the boss special costing 3.
  - Release tokens after recovery, and add a 0.5–1.5 s per-enemy re-attack cooldown.
  - Lower the pool on easy and mobile difficulties, raise it on hard.
- **Estimate: aggro.**
  - Sight radius about 6–9 tiles (roughly the half-screen width at Emberdeep's zoom).
  - Leash or reset at about 15–20 tiles from spawn.
  - Alert others within about 4–6 tiles.
  - Don't aggro enemies that are off-screen on phones.

### Gaps
- No primary-source wind-up durations found for Hades, Death's Door or Diablo enemies. All telegraph timings above are estimates.
- Aggro ranges for reference games were not found.

## Camera: follow lag, look-ahead, zoom, screen shake rules for top-down

### Takeaway
Itay Keren's "Scroll Back" (GDC 2015) is the standard reference. It covers camera-window, position-locking, lerp-smoothing, forward-focus and snapping. Smoothing should be frame-rate independent (exponential decay), and shake should follow the trauma model.

### Cited Findings
- **Keren's catalog:** "Scroll Back: The Theory and Practice of Cameras in Side-Scrollers" (Itay Keren, GDC 2015, Game Developer article) catalogs **camera-window, position-locking, lerp-smoothing, forward-focus and position-snapping**. For example, the vertical axis uses position-locking smoothed with lerp-smoothing. — [Game Developer](https://www.gamedeveloper.com/design/scroll-back-the-theory-and-practice-of-cameras-in-side-scrollers); [mirror](https://icewyrmgames.github.io/research/scroll-back-the-theory-and-practice-of-cameras-in-side-scrollers)
- **Frame-rate independence:** naive per-frame lerp is frame-rate dependent. Exponential smoothing (`a = 1 - exp(-speed*dt)`) fixes it and is easier to tune. — [lisyarus: exponential smoothing](https://lisyarus.github.io/blog/posts/exponential-smoothing.html); [Game Developer: improved lerp smoothing](https://gamedeveloper.com/programming/improved-lerp-smoothing-)
- **Camera motion and sickness:** tween camera movement and keep acceleration small to reduce motion sickness. Shift the camera slightly toward the aim point when aiming. — [Venturelli 2015](https://www.gamedeveloper.com/design/everything-i-learned-about-dual-stick-shooter-controls)
- **Trauma shake:** decaying, squared shake from a 0–1 trauma value. — [Eiserloh, GDC 2016](https://gdcvault.com/play/1023146/Math-for-Game-Programmers-Juicing)

### Inferences
- **Estimate: Emberdeep camera.**
  - **Follow:** use Camera2D position smoothing (Godot 4 `position_smoothing_enabled`, speed about 6–10), or custom exponential smoothing with about 0.08–0.15 s settle time. Add a small dead-zone window (Godot drag margins about 0.05–0.1) so idle micro-movement doesn't jiggle the view.
  - **Look-ahead:** offset toward the move direction (or aim direction on PC/gamepad) by about 1–2 tiles, and ease it over about 0.3–0.5 s so direction flips don't whip the camera.
  - **Combat:** reduce look-ahead and bias the framing toward the centroid of the player and nearby aggroed enemies or the boss.
  - **Zoom:**
    - PC: pick an integer pixel scale (e.g. 320×180 or 384×216 base, scaled ×4/×5/×6).
    - Phones: show slightly more world (about 15–20 tiles wide), since fingers cover the corners.
    - Avoid non-integer zoom on pixel art.
  - **Shake rules:**
    - Shake the camera offset, never the world.
    - Cap total trauma at 1.
    - Player-damaged and boss shakes take priority; small hits barely register (trauma²).
    - Respect an accessibility slider.

### Gaps
- No published numbers for Hades or other top-down ARPG camera smoothing, look-ahead or zoom were found.

## Mobile controls: virtual joystick design, buttons, auto-aim, examples and complaints

### Takeaway
Use a floating or dynamic left stick that spawns where the thumb lands, restricted to the left part of the screen, with a 10–15% radial dead zone and rescaled output. Put attack, dash and skill buttons on the right. Default to auto-targeting the nearest enemy, with drag-to-aim for skills (Diablo Immortal). Godot 4's built-in VirtualJoystick node supports a following or floating mode and a dead-zone ratio, but its default dead zone is 0. Common complaints are poor precision for ability-heavy play, and Archero-style "stop to shoot" restrictions.

### Cited Findings
- **Dead zone:** start at **10–15% of the base radius**, and rescale output past it with `(distance - deadZone) / (maxRadius - deadZone)` to avoid a jump. Restrict where a floating joystick can spawn, or touches anywhere will spawn one and interfere with buttons and UI. — [Abratabia: virtual joystick](https://www.abratabia.com/game-controls/virtual-joystick.php)
- **Godot's built-in `VirtualJoystick`:** it has a **deadzone ratio (default 0.0)** and a **JOYSTICK_FOLLOWING** mode where the base moves to the initial touch and follows the thumb if it leaves the range. The class appears in both stable and latest docs. — [Godot docs: VirtualJoystick (stable)](https://docs.godotengine.org/en/stable/classes/class_virtualjoystick.html); [latest](https://docs.godotengine.org/en/latest/classes/class_virtualjoystick.html)
- **Floating sticks:** the touch-down position becomes zero, so players needn't find a fixed anchor, and the stick can stay hidden until touched. Some developers still "highly dislike" mobile virtual joysticks for precision. — [Unity forum: why are joystick controls so terrible on mobile?](https://discussions.unity.com/t/opinions-wanted-why-are-joystick-controls-so-terrible-on-mobile/640042)
- **Diablo Immortal:**
  - Left virtual stick, right-side primary attack and skill buttons.
  - Basic attack auto-targets the closest enemy; skills default to the auto-target.
  - Press-and-drag aims manually, with adjustable targeting sensitivity.
  - Source: [Fextralife: Controls](https://diabloimmortal.wiki.fextralife.com/Controls)
  - Monk and Mage were judged significantly harder by touch. — [TechRadar](https://www.techradar.com/news/ive-played-diablo-immortal-how-blizzards-dark-action-rpg-plays-on-smartphones)
- **Archero:**
  - The hero **auto-aims and fires only when standing still** (one-thumb play), moving the skill into positioning. — [games.gg Archero overview](https://games.gg/archero/)
  - Some players call it an "annoying stop to shoot system". — [itch.io comment](https://itch.io/post/14659188)
- **Auto-aim design** (gamepad, applicable to touch):
  - About a 30° cone with projection-based measurement; never snap raw aim.
  - Sticky aim slows rotation over enemies.
  - Auto-aim should be toggleable.
  - Source: [Venturelli 2015](https://www.gamedeveloper.com/design/everything-i-learned-about-dual-stick-shooter-controls)
- **Gamepad on Android:** don't reuse touch-stick logic for physical gamepads; handle them separately. — [Android Developers](https://developer.android.com/games/sdk/game-controller/common-pitfalls)

### Inferences
- **Estimate: Emberdeep touch layout (landscape).**
  - **Left stick:** floating, spawn zone = left 40–45% of the screen excluding the top-left HUD.
    - Visible radius about 60–80 dp; dead zone about 12%.
    - Full speed at about 60% deflection. Below that, walk proportionally or keep 2 speed bands.
    - Re-center if the thumb drags beyond the radius (following mode).
  - **Right cluster:**
    - Large Attack button (about 80–96 dp), thumb-resting position.
    - Dash (about 64 dp) adjacent, toward the screen edge.
    - 3 skill buttons (about 56–64 dp) in an arc around Attack, plus a small Ultimate.
    - Cooldown sweep and number on each.
    - Leave at least 8–12 dp gaps to avoid mis-taps.
  - **Attack rules:**
    - Tap = auto-target the nearest enemy within about 5 tiles (prefer the current target, prefer the facing cone).
    - Hold = repeat the combo.
    - Release timing doesn't matter, so no rhythm is needed on touch.
  - **Skills:**
    - Tap = auto-cast at the target.
    - Drag = manual aim with a range ring and a cancel area.
    - An option toggles "quick-cast vs aim-first".
  - **Dash:**
    - Goes in the stick direction, or the facing direction if the stick is idle.
    - Optional "swipe on right side to dash" gesture.
  - **Do NOT** use Archero's stop-to-shoot for a melee ARPG. Let players attack while moving, with a slight speed penalty.
- **Estimate: settings to expose.** Joystick fixed vs floating, opacity, size, left-handed mirror, auto-aim strength (off/low/high), damage numbers, shake intensity, button layout editor (drag buttons). Diablo Immortal's adjustable sensitivity shows players want this.
- **Estimate: input unification in Godot 4.** Map everything to InputMap actions (`move_*`, `attack`, `dash`, `skill_1..3`). Feed the touch stick into the same move vector, but apply separate dead zone and curve rules for gamepad (radial about 0.2) and touch (about 12%), per Android's guidance.

### Gaps
- No verified data on Soul Knight, Genshin Impact, Dead Cells mobile or Eternium control layouts or their player complaints was gathered.
- No quantitative studies (e.g. optimal joystick radius in mm or dp, mis-tap rates) were found. Button sizes above are estimates based on general mobile UI practice (about 48 dp minimum touch target), not ARPG-specific research.
