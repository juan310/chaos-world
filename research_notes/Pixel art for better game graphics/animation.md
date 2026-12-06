# Pixel art animation for top-down and 3/4-view action games: frame counts, timings and techniques for small sprites (heroes about 14x20 to 32x32 px, monsters 12 to 64 px), for a canvas game with code-drawn sprites

*Researched 2026-12-06.*

**Method notes**
- Pedro Medeiros's (Saint11, artist on Celeste and TowerFall) tutorials are image-only GIF "cards". I downloaded them from saint11.art and read the text on each card directly.
- I also read each GIF's frame metadata (frame count and ms per frame). With a small script I measured how long each example pose is held. Figures marked "measured" come from that measurement, not from text the author wrote. These GIFs are teaching demos, so their playback may be slower than in-game speed.
- Celeste's `Player.cs` is public on GitHub (NoelFB/Celeste). I downloaded it and read the squash-and-stretch, flash and hair code directly.
- Slynyrd (Raymond Schlitter) Pixelblog posts 8, 22, 25, 55 and 58 were read through a fetch tool. Posts 9 and 56 (attacks) were read for the earlier report in `research_notes/Game battle animation lessons/pixel_art_attack_vfx.md`, and I reuse their numbers here with the same citations.
- Hit-stop and screen shake are deliberately not re-researched; that earlier report covers them.
- YouTube (AdamCYounis, Brandon James Greer, MortMort, GDC talks) and Reddit refused automated access, so those creators are not represented except through text sources.
- Developer-published frame data for the named commercial games is almost nonexistent. What I found is listed under Q1, and the rest are listed as gaps.

---

## Q1. Typical frame counts and per-frame durations (idle, walk, run, roll/dodge, attack light/heavy, hurt, death, cast) in acclaimed games and tutorials; 4 vs 8 directions and mirroring

### Takeaway
Tutorials give consistent numbers, but the commercial games almost never publish frame data:

| Animation | Typical frames | Typical timing |
|---|---|---|
| Idle | 2–6 | about 600 ms loop |
| Walk | 4–6 | 150–200 ms per pose |
| Run | 6 (4–8) | about 100 ms per frame (80–160 ms) |
| Roll | about 7–8 | 80 ms per frame, about 0.6–0.7 s total (Enter the Gungeon's roll is about 0.7 s) |
| Light attack | 6 | 400 ms (100/50/50/50/100/50) |
| Heavy attack | 6 | 800 ms (250/50/50/50/300/100) |
| Hurt | one overshooting impact frame, then a slow recovery | about 0.5 s |

For directions, the classic budget is 4 directions (up, down and one side drawn, the side mirrored) even when movement uses 8. The modern 8-direction standard draws 5 orientations and mirrors 3. Asymmetric gear (a sword in one hand, a side-swept fringe, a shield) forces you to draw all 8.

### Cited Findings

**Tutorial numbers: run, walk and idle**
- Slynyrd's top-down run (Pixelblog 58): "each frame of the 6 frame cycle plays at 100 milliseconds (0.1 seconds)". This holds for the dummy and for the finished 8-direction character. — [Slynyrd Pixelblog 58](https://www.slynyrd.com/blog/2025/10/2/pixelblog-58-top-down-character-animation-part-3)
- Slynyrd Pixelblog 8 (side-view run cycles):
  - An 8-frame run shown at "80 milliseconds" per pose.
  - The 6-frame version drops the recoil frame: "I find 6-frame cycles work well in most cases."
  - The 4-frame version also drops the high point and is shown at "160 milliseconds" per pose.
  - The Mega Man run is described as "3-frame", though "technically there are 4 frames in the loop but the same pass frame is used twice."
  - 8-bit JRPGs reused a "2-frame walk cycle for the idle animation". An "8-frame idle cycle" may be "unreasonable" for small teams with many sprites.
  - "Too many in-between frames can make your motion look sluggish."
  - [Slynyrd Pixelblog 8](https://www.slynyrd.com/blog/2018/8/19/pixelblog-8-intro-to-animation)
- Slynyrd Pixelblog 22 (top-down sprites): "my walk cycle is 4 frames and the run cycle is 8". "The walk cycle borrows all its frames from the run cycle". It drops the full-stride frames and plays back more slowly. — [Slynyrd Pixelblog 22](https://www.slynyrd.com/blog/2019/10/21/pixelblog-22-top-down-character-sprites)
- Saint11 "Top Down Walk Cycle" card:
  - "Basic 6-frame cycle": move one leg forward while the arm on the same side moves back, "then flip those 3 frames horizontally for the other leg movement".
  - "Making it smoother": "duplicate every frame and make an intermediate action" (giving 12 frames).
  - Measured: the GIF runs at 100 ms per frame. The basic 6-pose cycle changes pose every 200 ms (a 1.2 s loop). The 12-frame smoothed version changes every 100 ms, with the same loop length.
  - [Saint11 Top Down Walk Cycle](https://saint11.art/img/pixel-tutorials/TopDownWalkCycle.gif)
- Saint11 "Top Down Run Cycle" card:
  - "A minimal run down anim can be made with only 4 frames". "The second half is the first half flipped except for the hair and other asymmetries."
  - The fuller run uses "3 frames of leg stretched, hair and clothes going up w/ the wind" (jump frames) and "2 frames of switching the legs, it's the lowest position" (recover frames). "The side and back anims follow the same idea: 3 jump frames, 2 recover frames."
  - Measured: the GIF is 10 frames at 100 ms, so a 10-frame run cycle (3+2 per stride) lasts 1.0 s. The minimal 4-pose version's poses change on a roughly 300/200/300/200 ms rhythm. That last figure comes from tile-based measurement and is approximate.
  - [Saint11 Top Down Run](https://saint11.art/img/pixel-tutorials/TopDownRun.gif)
- Saint11 "Character Idle" card offers 2-frame, 3-frame and 6-frame bouncy idles (details in Q5). Measured: all three demos loop in 600 ms.
  - The 2-frame idle holds each pose for 300 ms.
  - The 3-frame idle holds each pose for 200 ms.
  - The 6-frame idle is mostly 100 ms per pose, with one 200 ms hold.
  - [Saint11 Character Idle](https://saint11.art/img/pixel-tutorials/characterIdle.gif)
- Slynyrd Pixelblog 55: idle "timing is offset so extreme poses hold longer than in-between frames", which feels more life-like than uniform playback. — [Slynyrd Pixelblog 55](https://slynyrd.com/blog/2025/3/24/pixelblog-55-top-down-character-animation)

**Roll and dodge**
- Saint11 "Slide-Roll-Dash" card, roll:
  - Frame 1: "Hands on the ground, start the roll pose."
  - Frames 2–5: "Get in the roll pose and spin it, fix noise and add variations to each frame."
  - Frame 6: "Overshoot recovery."
  - Frame 7: "Recover back to idle."
  - An optional extra frame "adds a lot of personality". Use it "before the character touches the ground".
  - Measured: the GIF is 80 ms per frame, and the roll example plays 8 consecutive changing frames at 80 ms, about 640 ms.
  - [Saint11 Slide-Roll-Dash](https://saint11.art/img/pixel-tutorials/Slide-Roll.gif)
- Saint11, lunge and dash: "I use 2 or 3 frames loop during the dash to show the wind". "Like the roll, overshoot the recovery". "Use a squash and stretch tween to convey the snappy movement."
- Saint11, slide: "Slide is very simple: one frame to prepare, a short loop, then two frames to recover". "Adding dust trails and motion blur can help to show the movement." — [Saint11 Slide-Roll-Dash](https://saint11.art/img/pixel-tutorials/Slide-Roll.gif)
- Enter the Gungeon roll:
  - "The total dodge roll lasts about 0.7 seconds."
  - The first half blocks all damage and projectiles. The second half leaves you vulnerable to gunfire.
  - While airborne you are immune to floor hazards.
  - Keyboard and mouse allow 8 directions; a gamepad allows 360°. "Once committed, you cannot change direction."
  - Items speed it up by 15–25%.
  - [Enter the Gungeon wiki](https://enterthegungeon.wiki.gg/wiki/Dodge_Roll_(Move))

**Attacks (summary of the earlier report)**
- Slynyrd Pixelblog 56, 8-direction top-down attacks, 6 frames each:
  - Sword: 100, 50, 50, 50, 100, 50 ms (400 ms)
  - Spear: 200, 50, 50, 50, 150, 50 ms (550 ms)
  - Hammer: 250, 50, 50, 50, 300, 100 ms (800 ms), plus a rebound frame and screen shake
  - [Slynyrd Pixelblog 56](https://www.slynyrd.com/blog/2025/5/23/pixelblog-56-top-down-character-attack-animation)
  - Pixelblog 58 confirms the sword timings on the finished character. — [Slynyrd Pixelblog 58](https://www.slynyrd.com/blog/2025/10/2/pixelblog-58-top-down-character-animation-part-3)
- Saint11's attack card: "3 frames for the attack and 4 frames to return to idle" and "no anticipation frame or players will feel input lag". — [Saint11 Attack Anim](https://saint11.art/img/pixel-tutorials/AttackSheet.gif)

**Hurt and death**
- Saint11 "Death / Take Hit" card, hit animation: "The impact is all about the correct easing", "Overshoot the first frame", "The impact uses only one frame", "Recover slowly back to idle". Measured: the hit example plays about 5 changing frames at 100 ms (about 0.5 s) and then rests. Full death-animation structure is in Q6. — [Saint11 Death](https://saint11.art/img/pixel-tutorials/Death.GIF)
- Hit-flash length (pixel-specific sources disagree):
  - A white flash of about 6 game frames (about 0.1 s at 60 fps) in one tutorial — [Coddy hit flash](https://coddy.tech/learn/pygame/sound_and_game_feel/hit_flash)
  - "Two or three frames is enough" — [GameDev.net shaderlab](https://gamedev.net/shaderlab/36-hit-flash-and-damage-tint/)
  - Flash to white on the hit frame and back at hit+2 — [freegamesprites article](https://freegamesprites.com/es/news/game-feel-2d-combat-juice-tricks)
  - That last article also claims a 2-frame flash carries "30%" of perceived impact. It gives no source, so treat that as unreliable.
- Celeste's low-stamina warning toggles the sprite between red and normal every 0.05 s (`if (Scene.OnInterval(.05f)) flash = !flash; ... Sprite.Color = Color.Red`). — [Celeste Player.cs](https://github.com/NoelFB/Celeste/blob/master/Source/Player/Player.cs)

**Cast and charge**
- CrossCode: a ModDB weekly update says a new "charge animation" for Lea plays before she uses a battle tech. I saw this only in a search snippet and could not confirm which weekly update it came from. — [ModDB CrossCode news](https://www.moddb.com/games/crosscode/news/weekly-update-37-special-points-and-javascript-optimizations)
- Saint11's easing card: "Back in/out, also called anticipation and overshoot, specially useful for attacks and other fast or strong movements". "Sometimes I even skip the middle frame to make the movement stronger." — [Saint11 Easing](https://saint11.art/img/pixel-tutorials/Easings.gif)

**Named games: what is actually published**
- **Celeste:**
  - Sprite animations are defined in `Sprites.xml`. Each animation has a single `delay` (seconds per frame, e.g. `delay="0.15"` for a loop, `delay="0.08"` for a one-shot) and optional frame lists such as `frames="3,7-9"`. Hold a frame longer by repeating its index. — [Everest wiki "Adding Sprites"](https://github-wiki-see.page/m/EverestAPI/Resources/wiki/Adding-Sprites) (seen via search snippet)
  - Madeline's hair is not in the sprite frames: "the character sprite is drawn without her hair, and then we add it in afterwards in real time". The idle animation stores a per-frame hair anchor offset, e.g. `hair="0,-2|0,-2|0,-2|0,-2|0,-1|0,-1|0,-1|0,-1|0,-1"`. That is a 9-frame idle whose head drops 1 px for the last 5 frames. — [r/gamedev thread, 2018](https://www.reddit.com/r/gamedev/comments/9a0cfr/how_is_the_hair_in_celeste_made/) (search snippet only; Reddit blocked direct reading; may not match current game files)
  - I did not find Madeline's per-animation delay values.
- **Dead Cells:**
  - The in-game character is about 50 px tall: "the ingame height of the character will only be 50 pixels".
  - 3D models are rendered small "without antialiasing" with a toon shader. Each frame is exported as a PNG plus a normal map.
  - Animations are "designed, like 2D animations, on key frames". Interpolation frames are added only before or after keyframes, "Never in-between". Attacks are "essentially pose-to-pose animations".
  - VFX supply "a sense of movement, impact and strength".
  - The team "still haven't found any solution for flickering pixels".
  - 30 fps is mentioned only for the earlier ScarKrow prototype.
  - [Game Developer, Dead Cells art deep dive](https://www.gamedeveloper.com/production/art-design-deep-dive-using-a-3d-pipeline-for-2d-animation-in-i-dead-cells-i-)
- **Eastward:**
  - "Around 70,000 hand-drawn frames of animation" had been made by the time of a preview — [Filmstories preview](https://filmstories.co.uk/gaming/eastward-preview-a-promising-pixel-post-apocalypse/) (search snippet)
  - Art is made in Aseprite, then split into parts and given hand-painted bump maps for in-game lighting — [Game Developer](https://www.gamedeveloper.com/art/eastward-s-creators-share-insights-on-making-pixel-art-adventures)
- **Children of Morta:**
  - Animations were "all hand-drawn, all drawn frame by frame, pixel by pixel… with only two artists" — [Game Developer](https://gamedeveloper.com/design/making-family-matter-in-i-children-of-morta-i-) (search snippet)
  - Keyframes are drawn first and in-betweens added for smoothness. Combat moves are roughed in a few keyframes, playtested, then adjusted. — [TechRaptor](https://techraptor.net/content/how-dead-mage-created-the-art-for-children-of-morta) (search snippet; the page returned HTTP 403)
- **Moonlighter:**
  - "We use Aseprite for most of the sprite work and animation".
  - Each new weapon or armour means "a crazy amount of sprite, in 4 views!"
  - The team is "especially proud of the boss intros".
  - Unity mesh deformation is used so effects "look like pixel art".
  - [80.lv Moonlighter](https://80.lv/articles/moonlighter-building-pixel-art-preparing-for-switch/)
- **Hyper Light Drifter:**
  - Alx Preston is credited as lead designer and animator — [GamingBolt](https://gamingbolt.com/hyper-light-drifter-interview-everything-you-need-to-know-about-heart-machines-2d-action-rpg) (search snippet)
  - Coder Beau Blyth said the dash effect was his main contribution — [Medium interview](https://medium.com/subpixelfilms-com/big-stakes-and-small-details-beau-blyth-on-samurai-gunn-hyper-light-drifter-and-the-joys-and-7c6f51cbb8fa) (search snippet)
  - No frame data found.
- **Sea of Stars:**
  - Boulanger contrasts it with Chrono Trigger, where Crono outside combat has sprites "for up, down, left, right, walking, running, and then climbing a ladder at a single angle". This implies Sea of Stars goes beyond that. — [Nintendo Life interview](https://www.nintendolife.com/features/i-dont-want-to-copy-paying-homage-to-childhood-rpgs-with-sea-of-stars) (search snippet)
  - Sprites are dynamically lit through a custom render pipeline — [PlayStation Blog](https://blog.playstation.com/?p=366730) (search snippet)
- **CrossCode:**
  - A fan repost of a developer note describes a "segmented animation system": sprites are split into segments positioned in 3D depending on the camera angle, so a limb can move without a new sprite — [Lemmy repost](https://photon.uhhoh.com/post/lemmy.uhhoh.com/3700273) (unverified secondhand)

**4 vs 8 directions and mirroring**
- Slynyrd Pixelblog 22:
  - "You will need to represent the sprite in at least 4 directions". Draw 3 (up, down, side) and reflect the side.
  - "The frames with the arms swinging can simply be reflected for the up and down facing versions."
  - "Applying 4 directions to 8 directional movement was common practice with many 16-bit games". Diagonal sprites matter most for large, detailed sprites.
  - [Slynyrd Pixelblog 22](https://www.slynyrd.com/blog/2019/10/21/pixelblog-22-top-down-character-sprites)
- Slynyrd Pixelblog 55: for 8 directions, side and angle views "can be flipped, making only five orientations necessary to complete the circle". His own character still needs unique frames for all 8 because of asymmetric hair and equipment. — [Slynyrd Pixelblog 55](https://slynyrd.com/blog/2025/3/24/pixelblog-55-top-down-character-animation)
- Slynyrd Pixelblog 58:
  - No mirroring: sword, shield and hair stay asymmetric in every orientation.
  - "Every detail will need to be carried across 36 unique frames of animation, and that's just for the run." He does not explain how 36 relates to 8 directions × 6 frames.
  - Pixelblog 56 keeps the weapon in the same hand in all 8 directions.
  - [Slynyrd Pixelblog 58](https://www.slynyrd.com/blog/2025/10/2/pixelblog-58-top-down-character-animation-part-3)
- Classic pseudo-3D games such as Doom "had eight directions for their character sprites, but only stored five unique sprites and mirrored the remaining three". — [TV Tropes, Sprite Mirroring](https://tvtropes.org/pmwiki/pmwiki.php/Main/SpriteMirroring)
- Saint11's minimal run mirrors its second half "except for the hair and other asymmetries". — [Saint11 Top Down Run](https://saint11.art/img/pixel-tutorials/TopDownRun.gif)

### Inferences
- **Suggested default table for a 16x24-ish hero in a canvas game.** This is my synthesis of the sources above and should be playtested:

  | Anim | Frames | ms per frame | Total | Basis |
  |---|---|---|---|---|
  | Idle | 2 (or 4) | 300/300 (or 350/150/350/150, extremes held) | about 600 ms | Saint11 idle (measured), Slynyrd 55 "hold extremes" |
  | Walk | 4 | 150–200 | 600–800 ms | Slynyrd 22 (walk = run minus stride frames, slower), Saint11 walk demo 200 ms, Slynyrd 8 (160 ms for 4-frame cycles) |
  | Run | 6 | 100 | 600 ms | Slynyrd 55/58 |
  | Roll | 7–8 | 80 | 560–640 ms; i-frames on the first half | Saint11 roll (measured), Gungeon 0.7 s with first-half invulnerability |
  | Light attack | 6 | 100, 50, 50, 50, 100, 50 | 400 ms | Slynyrd 56/58 |
  | Heavy attack | 6 (+1 rebound) | 250, 50, 50, 50, 300, 100 | 800 ms | Slynyrd 56 |
  | Hurt | 1 impact + 2–3 recover | impact 100–150, recover 100 each | 400–500 ms, white flash 2–6 game frames (33–100 ms) | Saint11 Death/Take Hit (measured), hit-flash sources |
  | Death | 5–8 | about 100 (impact frame held longer) | 0.6–1.0 s, then fade or blink | Saint11 Death |
  | Cast | 1 anticipation + 2-frame charge loop + 1 release (+1–2 recover) | 100 each; hold the release about 150 | variable (charge is input-held) | CrossCode charge pose, Saint11 back-in/out (no direct source; see Gaps) |

- For code-drawn sprites, 4 drawn directions with the side mirrored is the cheapest readable option. Move to 5 drawn and 3 mirrored only if diagonals are visibly needed (larger heroes, aiming games). Keep asymmetric details (weapon hand, hair parting) either mirrored consistently or drawn as a separate layer that is not mirrored.
- The tutorial ms values cluster at multiples of 50 ms: 50 for smears, 100 as the default (also Aseprite's default, see Q8), 150–200 for walks and holds, 250–300 for heavy anticipation and follow-through. A 50 ms timing grid (3 frames at 60 fps) is a sensible engine quantum.

### Gaps
- I found no developer-published frame counts or ms timings for Hyper Light Drifter, Enter the Gungeon (animation frames, as opposed to gameplay duration), Children of Morta, Moonlighter, Eastward, Sea of Stars or CrossCode. Sprite rips exist (e.g. The Spriters Resource) but give frame counts without timings, and I did not analyse them.
- I did not find Celeste's actual `Sprites.xml` delay values for Madeline.
- No source gave a pixel-art cast or spellcasting animation breakdown. The cast row above is an inference.

---

## Q2. Walk cycles at tiny sizes: contact/passing poses, head bob, 1 px secondary motion, making a 4-frame walk read in top-down view

### Takeaway
At 16–32 px, a walk reads through three things:
1. The vertical bob of the head and torso: 1–2 px, faster going up than coming down.
2. Arm and leg alternation with high-contrast hands and feet.
3. Layering that respects the top-down stack (head over torso over legs over feet).

The cheap recipe is to draw half a cycle (2–3 frames) and mirror it for the other leg. Draw the walk as a run with the full-stride frames removed. Use a smaller bob for the up-facing view. Keep limbs a consistent 1–2 px thick, because one stray pixel reads as noise.

### Cited Findings
- **Perspective stacking and shapes:**
  - Saint11: "Remember the perspective: feet behind legs, legs behind torso, torso behind head" — [Saint11 Top Down Walk Cycle](https://saint11.art/img/pixel-tutorials/TopDownWalkCycle.gif)
  - Saint11: "When drawing top down sprites think of the head, body and feet as 3 shapes on top of each other" — [Saint11 Top Down Run](https://saint11.art/img/pixel-tutorials/TopDownRun.gif)
- **Mirroring half a cycle (Saint11 Top Down Walk Cycle):**
  - "Start with the idle frame." "Move one leg forward while moving the arm on the same side back. Then flip those 3 frames horizontally for the other leg movement."
  - Walking up: "Less aggressive vertical movement on torso and head. Same logic of front anim."
  - Sideways: "Use strong contrast points on hand and feet. Similar to a platform walk cycle."
  - [Saint11 Top Down Walk Cycle](https://saint11.art/img/pixel-tutorials/TopDownWalkCycle.gif)
- **Side-view run:** "The back leg is mostly hidden". "I like to exaggerate arms movement to make it more expressive." — [Saint11 Top Down Run](https://saint11.art/img/pixel-tutorials/TopDownRun.gif)
- **Head bob values (Slynyrd 55, 6-frame top-down run):**
  - Vertical bob per stride is "down 1px, down 1px, up 2px", and the pattern repeats for the opposite stride.
  - "Upward motion is faster than downward". This shows in the "pass" frame, where the legs come together under the torso.
  - The head bob drives the motion. It is "variable motion that bounces", not a constant sine wave.
  - Check shoulder pivot and maximum limb swing for consistency.
  - [Slynyrd Pixelblog 55](https://slynyrd.com/blog/2025/3/24/pixelblog-55-top-down-character-animation)
- **Small-size readability (Slynyrd 55):**
  - Keep limb thickness and length consistent: "one pixel can make a huge difference".
  - A design that looks good static may become noise in motion, so simplify.
  - Use values that keep limbs and extremities distinct, and avoid clusters of similar colours (e.g. boots and armbands).
  - Longer appendages allow clear movement "without much stretching or squashing".
  - Put cape and gear on a separate layer.
  - [Slynyrd Pixelblog 55](https://slynyrd.com/blog/2025/3/24/pixelblog-55-top-down-character-animation)
- **Proportions (Slynyrd 22):**
  - "When working with limited size the head usually takes up a third to half of the total sprite."
  - "Going for realistic proportions at such a small size will result in a stick figure."
  - A 1-tile-wide by 2-tile-tall sprite (16x32 with 16 px tiles) is "one of the most common sprite sizes".
  - Native resolutions: 320x180, 480x270 or 640x360 for 1080p output.
  - [Slynyrd Pixelblog 22](https://www.slynyrd.com/blog/2019/10/21/pixelblog-22-top-down-character-sprites)
- **Walk derived from run:**
  - "The walk cycle borrows all its frames from the run cycle". Drop the full-stride frames and play back more slowly — [Slynyrd Pixelblog 22](https://www.slynyrd.com/blog/2019/10/21/pixelblog-22-top-down-character-sprites)
  - Cutting an 8-frame run to 4 frames removes the recoil and high-point frames — [Slynyrd Pixelblog 8](https://www.slynyrd.com/blog/2018/8/19/pixelblog-8-intro-to-animation)
- **Workflow:**
  - "Animate the legs first, then the arms, head, and overall body movement." Start from "a figure with the body parts clearly defined by color." — [Slynyrd Pixelblog 25](https://slynyrd.com/blog/2020/1/23/pixelblog-25-motion-cycles)
  - Build a dummy sprite in solid colours first, then add clothing and equipment. With heavy gear, "I reduced the swing of the arms to give a more natural weighted feel" — [Slynyrd Pixelblog 58](https://www.slynyrd.com/blog/2025/10/2/pixelblog-58-top-down-character-animation-part-3)
- **Noise:** "A single orphan or misplaced pixel in a looping animation is obvious". "You can't hide poor cluster work with fluid animation." — [Slynyrd Pixelblog 8](https://www.slynyrd.com/blog/2018/8/19/pixelblog-8-intro-to-animation)
- **Contact and passing in quadrupeds:** when the front leg is in contact, the back leg is in passing. — [UAL animation blog](https://advancedandexperimentalanimationunit.myblog.arts.ac.uk/?p=242) (search snippet)

### Inferences
- **A 4-frame top-down "down" walk for a 16x24 code-drawn hero.** My construction from Saint11 and Slynyrd rules:
  - F1 (contact A): left foot forward 1–2 px, right foot back, right arm forward, body at base height.
  - F2 (passing): feet together under the body, arms near the sides, body up 1 px.
  - F3 (contact B): F1 mirrored.
  - F4 (passing): F2, with optional 1 px hair or cape lag.
  - Play at 150–200 ms per frame. The bob is 0/1/0/1 px.
  - For the up view, use the same legs but halve the bob, so it stays 0 or 1 px but on fewer frames.
  - For the side view, put a high-contrast pixel on the leading hand and foot.
- In code, drive the bob from the animation frame index, not from a continuous sine. That keeps Slynyrd's "variable bounce": a fast rise, then a held drop.

### Gaps
- No source gave a frame-by-frame pixel map of a 4-frame top-down walk at under 20 px tall. The construction above is mine.
- I could not access AdamCYounis, Brandon James Greer or MortMort walk-cycle videos (YouTube blocked).

---

## Q3. Attack animation structure: anticipation, smears, impact frame, follow-through and hold; smear shapes for swords and axes; frames per phase; the held impact frame

### Takeaway
This was mostly covered in the earlier report (`pixel_art_attack_vfx.md`). In short:
- The player character gets little or no anticipation (0–1 frame). NPCs and monsters get a readable wind-up.
- The smear phase is 1–3 frames at about 50 ms and covers the whole arc in its first frame.
- Follow-through is the held pose: 100 ms for a sword, 300 ms for a hammer.
- Recovery is the longest, slowest part, uses a different arc, and ends with a 1 px overshoot.
- Sharp, angular smears read heavier than curved ones. A slash crescent lasts only 1–2 frames.
- The "held impact frame" is a single strong pose: one frame on hits, plus an optional one-frame pause before impact.

### Cited Findings
- Saint11 "Swords" card: attacks break into three parts.
  - Wind-up: "best for NPCs, usually avoided for player char"
  - Overshot: "exaggerated, motion blur, wind FX"
  - Recover: "careful with feet and leg movement, longest and slowest part"
  - [Saint11 Swords](https://saint11.art/img/pixel-tutorials/Swords.gif)
- Slynyrd Pixelblog 56 phases: anticipation (1 frame), smear ("multiple brief frames"), rebound (hammer only), follow-through (1 frame, "held longer to show commitment and weight", no smear), recover (1 frame). Timings are in Q1. "Sharp smear geometry conveys impact better than curves". Do not smear the anticipation or recovery frames. — [Slynyrd Pixelblog 56](https://www.slynyrd.com/blog/2025/5/23/pixelblog-56-top-down-character-attack-animation)
- Slynyrd Pixelblog 9:
  - Use a single smear frame when possible; heavy-weapon smears are "few and fast".
  - Colour gradation inside the smear adds smoothness without extra frames.
  - Hold the follow-through "slightly longer than the other frames to suggest weight".
  - After recovery, shift the stance 1 px for 1 frame as an overshoot.
  - "Wide-arc attacks are slow but powerful. Small-arc attacks like pierces are fast."
  - [Slynyrd Pixelblog 9](https://www.slynyrd.com/blog/2018/9/8/pixelblog-9-melee-attacks)
- Saint11 Top Down Attack:
  - Slash: "the first frame should do the full motion", then "slowly stabilize while reducing the motion blur".
  - Recovery: "Recover in a different motion arc than the attack"; "overshoot the recovery in the last frame".
  - Top-down body: "Think of stacked layers lunging forward", "Keep one foot grounded", "Try rotating the head (just a little)".
  - [Saint11 Top Down Attack](https://saint11.art/img/pixel-tutorials/TopDownAttack.gif)
- Saint11 Impact card:
  - "Anatomy of an Impact: Idle, Anticipation, Motion, Overshoot, Rest."
  - "Cut out those frames! Remove frames between rest and target position for a faster and stronger movement. Add lots of motion blur."
  - "Freeze time: I like to pause one frame before the impact. Do not pause for too long. Use only for very exaggerated impacts."
  - [Saint11 Impact](https://saint11.art/img/pixel-tutorials/Impact-export.gif)
- Saint11 Motion Blur card: "Lighter colors 'bleed' over darker colors", "darker colors are used for fading", and "complementary flashing" for very fast moves. — [Saint11 Motion Blur](https://saint11.art/img/pixel-tutorials/MotionBlur.gif)
- Jason Tomlee: slashes are curved "like crescent moons", with a wide leading head and narrow trailing ends. They last "1-2 frames". "Stray pixels ruin the fluid motion." — [Jason Tomlee Slash FX tutorial 2](https://jasontomlee.itch.io/slashfx/devlog/629732/tutorial-2-slash-shape-fundamentals)
- Dead Cells attacks are "essentially pose-to-pose", and VFX carry "movement, impact and strength". — [Game Developer, Dead Cells](https://www.gamedeveloper.com/production/art-design-deep-dive-using-a-3d-pipeline-for-2d-animation-in-i-dead-cells-i-)

### Inferences
- **Sword smear shape.** A filled crescent along the blade-tip arc, thick at the leading edge and tapering to 1 px at the tail. Use 2–3 colours: a white or very light core at the leading edge and darker trailing pixels (the "lighter bleeds over darker" rule).
- **Axe or hammer smear.** A wedge or angular fan with straight edges, few frames, ending in a hard stop on the follow-through pose and 1–2 debris pixels. This follows Slynyrd's "sharp geometry" rule.
- For code-drawn sprites, draw the smear as a polygon between the blade's previous and current angle, filled with a 2-step gradient. Show it only on smear frames.

### Gaps
- None new beyond the earlier report's gaps. No pixel source gives hit-stop in ms; that is covered in the earlier report.

---

## Q4. Sub-pixel animation and faking smooth motion at low resolution (colour shifting, shading shifts); squash and stretch at pixel scale

### Takeaway
Sub-pixel motion is faked mainly by moving light and colour rather than outlines:
- slide a highlight or a "line-break" point along an edge
- fade intermediate colours
- move the interior before or after the silhouette

Use few intermediate colours, or the sprite blurs. Squash and stretch must conserve area: widen by about as much as you shorten. Do it either with drawn frames or with a code-side scale tween. Celeste uses very large code-side squash values (0.6x1.4 on jump, up to 1.6x0.4 on a hard landing) that relax linearly back to 1.0 in about 0.2–0.35 s.

### Cited Findings
- Saint11 "<1 Pixel Movement" card:
  - "You can't [move less than 1 pixel] but you can fake some very subtle movements."
  - "Move part of it first. Too many steps cause object to look bent." "Create an extra pixel then slide it through the line."
  - "Move the interior after or before the silhouette. Use dark color near borders."
  - "You can use line breaking points to convey movement." "Fade colors for an illusion of <1 pixel movement."
  - "Careful: too many colors makes everything look blurry."
  - "Mostly move light; avoid moving shapes. Note that the silhouette barely changes." "You can slide line breaking points for a very subtle movement."
  - [Saint11 Subpixel](https://saint11.art/img/pixel-tutorials/Subpixel.gif)
- Saint11 Character Idle: "A good trick is to move the contents of the face/body/etc after the silhouette has moved". "Sometimes the animation has <1 pixel movements". The 6-frame idle adds "lots of <1 pixel movement". — [Saint11 Character Idle](https://saint11.art/img/pixel-tutorials/characterIdle.gif)
- Saint11 Wings: "Subpixel is useful for hover animation". — [Saint11 Wings](https://saint11.art/img/pixel-tutorials/Wings.gif)
- Slynyrd Pixelblog 55: the hair highlight should move "a small amount in a consistent rhythm", since a fixed highlight looks odd and a jumping one looks noisy. — [Slynyrd Pixelblog 55](https://slynyrd.com/blog/2025/3/24/pixelblog-55-top-down-character-animation)
- Slynyrd Pixelblog 58 treats flickering sub-pixels as noise: "reducing colors and simplifying the clusters may provide the fix". — [Slynyrd Pixelblog 58](https://www.slynyrd.com/blog/2025/10/2/pixelblog-58-top-down-character-animation-part-3)
- Dead Cells' renderer still showed "flickering pixels" from rendering 3D at low resolution without anti-aliasing. — [Game Developer, Dead Cells](https://www.gamedeveloper.com/production/art-design-deep-dive-using-a-3d-pipeline-for-2d-animation-in-i-dead-cells-i-)
- Saint11 "Squash and Stretch" card:
  - "Mass never changes: when changing the width of an object, always change the height too, this way the mass is constant. This is the most important rule of squash and stretch."
  - "Like motion blur, squash is very useful to convey movement." "Stretching is a good and cheap way of smoothing fast animations."
  - "The preparation squashes the object in the opposite direction of the action."
  - "The object material is important: stiff objects do not deform as much."
  - "Mix with motion blur for an extreme effect." "Add squash and stretch tweens to your game code for more dynamism."
  - The demo strip shows phases Prepare, Jump, Brake, Prepare, Recover.
  - [Saint11 Squash](https://saint11.art/img/pixel-tutorials/Squash.gif)
- **Celeste code-side squash** (all `Sprite.Scale = new Vector2(x, y)` in `Player.cs`):
  - Jump and super jump: `(.6f, 1.4f)`
  - Wall/spring super bounce: `(.5f, 1.5f)`; side bounce `(1.5f, .5f)`
  - Duck: `(1.4f, .6f)`; un-duck and turning while ducked: `(.8f, 1.2f)`
  - Landing: `Scale.X = Lerp(1, 1.6, squish)`, `Scale.Y = Lerp(1, .4, squish)`, where `squish = min(Speed.Y / FastMaxFall, 1)`, so harder landings squash more
  - Fast-falling stretches toward `(.5, 1.5)` in proportion to fall speed
  - Every frame, both axes return toward 1 with `Calc.Approach(Sprite.Scale.X, 1f, 1.75f * Engine.DeltaTime)`, a linear 1.75 units per second
  - [Celeste Player.cs](https://github.com/NoelFB/Celeste/blob/master/Source/Player/Player.cs)
- Saint11 Easing: "I love making the movement accelerate and/or decelerate during motion… I like to distort the middle frame". "The distance between drawings gives us the feeling of acceleration." "You can also do a lot of this via code." — [Saint11 Easing](https://saint11.art/img/pixel-tutorials/Easings.gif)
- Saint11 Hazards: "I always avoid rotating pixel art; when possible use motion blur to fake it" (via the earlier report). — [Saint11 Hazards](https://saint11.art/img/pixel-tutorials/Hazards.gif)

### Inferences
- **Recovery time of Celeste's squash.** At 1.75 per second, 0.6 back to 1.0 takes about 0.23 s; 1.6 or 0.4 back to 1.0 takes about 0.34 s; 0.8 or 1.2 takes about 0.11 s. These are my calculations from the code.
- **Code-side squash for a small canvas sprite:**
  - jump: (0.75, 1.25)
  - landing: up to (1.3, 0.7), scaled by fall or impact speed
  - attack lunge: (1.15, 0.85) along the facing direction
  - hurt: (0.85, 1.15) for 1 frame
  - recover linearly at about 2–3 units per second

  Celeste's values (±40–60%) suit a platformer with large vertical motion. A top-down game has no gravity cue, so I suggest about half that amplitude.
- **Pixel crispness when scaling.** Scale the logical sprite with integer-rounded width and height (or redraw the code-drawn sprite at the squashed dimensions), not with a fractional transform on the final upscaled canvas. Otherwise squashed sprites show uneven pixel sizes ("mixels"). This conflicts slightly with Celeste's approach of scaling the sprite directly. Test both.
- **Sub-pixel tricks in a code-drawn renderer:**
  - shift a 1-px highlight one step along an edge every 2–3 frames for breathing
  - alternate a mid-tone pixel at a boundary to fake a half-pixel shift
  - move eyes or face detail one frame after the head moves

### Gaps
- No source gave an objective rule (e.g. "maximum 2 intermediate colours") for sub-pixel colour fades. Saint11 only warns that too many colours blur.

---

## Q5. Idle "breathing" with 2–4 frames; secondary animation (capes, hair, flames)

### Takeaway
- **2-frame idle:** down 1 px with knees bent and arms out, then up 1 px with arms in, keeping the same mass.
- **3 frames:** add a middle frame that slows the fall and delays the face.
- **6 frames:** add a hair lag and sub-pixel shifts.
- Hold the extreme poses longer than the in-betweens. Give horizontal motion as well as vertical. Use idle variants (blink, look around).
- **Secondary motion:**
  - Hair, capes and flags lag 1 frame behind the body and follow a sine-like wave offset in the wind direction.
  - Flames spawn a new wave every 2–3 frames, bright at the bottom, with pointy tops.
  - Celeste generates hair entirely in code as a chain that follows the head, which is ideal for code-drawn sprites.

### Cited Findings
- Saint11 "Character Idle" card:
  - "I really like to make very bouncy character idles."
  - **2 frames:** "1. move down one pixel, open arms, bend knees; 2. move up one pixel, arms move down. Character doesn't change mass."
  - **3 frames:** "That middle frame adds a lot to the idle: makes the 'fall down' slower; makes the knee bend transition better; makes the head transition smoother by delaying the face movement."
  - **6 frames:** "With more frames I like to add secondary animations like the hair lagging behind the head. Here I like to add lots of <1 pixel movement."
  - "Vertical movement alone is boring. I always try to have the horizontal movement compensate the vertical."
  - "Remember that the idle pose is great for showing the character's personality. Use it to show special animations such as: blink, yawn, look around, scratch."
  - Measured: 600 ms loops (2 frames × 300 ms, 3 × 200 ms, 6 × about 100 ms).
  - [Saint11 Character Idle](https://saint11.art/img/pixel-tutorials/characterIdle.gif)
- Slynyrd Pixelblog 55, character idle: "Hair shifts in frames 2 and 4… all the rest are the same". Extreme poses hold longer than in-betweens. "Hair bounce adds liveliness with little effort." — [Slynyrd Pixelblog 55](https://slynyrd.com/blog/2025/3/24/pixelblog-55-top-down-character-animation)
- Celeste idle hair anchor offsets: `0,-2` for 4 frames, then `0,-1` for 5 frames. The head drops 1 px for the second half of the idle and the code-drawn hair follows. — [r/gamedev thread](https://www.reddit.com/r/gamedev/comments/9a0cfr/how_is_the_hair_in_celeste_made/) (search snippet only)
- **Celeste hair parameters** (`PlayerHair` component, in `Player.cs`):
  - Normal: `StepPerSegment = (sin(t*2)*0.7 - facing*3, sin(t*1))`, `StepApproach = 90`, `StepYSinePerSegment = 1`. Each segment trails 3 px behind the facing direction with a slow sine sway.
  - Strong wind: `StepPerSegment = (windDir.X*5, sin(windTimer))`, `StepApproach = 128`.
  - Another state: `StepPerSegment = (0, 2)`, `StepInFacingPerSegment = 0.5`, `StepApproach = 64`.
  - Hair segment count rises to 5 when the player has 2 dashes.
  - Hair colour is a state indicator: red `AC3232` normal, blue `44B7FF` once no dash is left, pink `ff6def` with two dashes.
  - With no dash left, the hair lerps toward blue at `6f * DeltaTime`. Whenever the dash count changes otherwise (e.g. a refill), the hair flashes white for 0.12 s (`hairFlashTimer = .12f`).
  - Dash afterimages are tinted with the hair colour (`TrailManager.Add(this, wasDashB ? NormalHairColor : UsedHairColor)`).
  - [Celeste Player.cs](https://github.com/NoelFB/Celeste/blob/master/Source/Player/Player.cs)
- Saint11 "Fabric/Flags" card:
  - "Fabric in the wind moves in a sine wave-like pattern. I imagine that the movement is offsetting in the direction of the wind."
  - "Avoid adding too many folds or it can get too noisy." "Dark areas have less detail."
  - "Move the cloth but respect the anatomy below it." "I like to draw a line as a guide." "Light and shadow should move away from the wind source."
  - "Most fabric have only soft shadows and no highlights." Folds run "parallel in places of greater tension" and "perpendicularly in places of less tension".
  - [Saint11 Fabric](https://saint11.art/img/pixel-tutorials/Fabric.gif)
- Saint11 "Seamless Looping" card:
  - "An animation loop is an animation where the last frame also works as a frame that would come before the first frame."
  - "The trick is to make multiple overlapping animations making it hard to find out when the animation repeats." The example layers a body idle, book cycle, rotating orbs and cloak FX.
  - "Making animations with different durations confuses the eye and makes it harder to see when the loop starts over."
  - "This animation has only 8 frames but each blob has a story with 45 frames."
  - "Avoid starting all loops on the same frame. I like to make the loops start at random frames."
  - [Saint11 Seamless Looping](https://saint11.art/img/pixel-tutorials/loop.gif)
- Saint11 "Fire" card:
  - "Each fire wave starts brighter and on the bottom. Use wavy shapes."
  - "Start new waves every 2 or 3 frames. When reach the last frames continue as if the first frame were the next one."
  - Simple flame: "I divide the flame in base and particles. The base change the shape but keeps volume. Particles detach from the base."
  - "A cheap technique I use is to try redrawing the same shape but failing just a little."
  - "The flame speed is higher in the middle." "Avoid breaking it too early/too much." "The wave top fades in a pointy shape." "The bright colors come from bottom." "Ember flicks and moves slightly."
  - [Saint11 Fire](https://saint11.art/img/pixel-tutorials/Fire.gif)
- Slynyrd Pixelblog 55: put the cape and gear on a separate layer, which makes animation and equipment swaps easier. — [Slynyrd Pixelblog 55](https://slynyrd.com/blog/2025/3/24/pixelblog-55-top-down-character-animation)

### Inferences
- **4-frame breathing idle for a 16x24 code-drawn hero.** My construction from Saint11, Slynyrd and Celeste:
  - F1: base, 350 ms.
  - F2: torso and head down 1 px, arms out 1 px, 150 ms.
  - F3: held low pose plus a hair or cape tip 1 px lower, 350 ms.
  - F4: rising, head back up and face detail one frame late, 150 ms.
  - Add a 1-frame blink (eyes 1 px line) at random every 2–5 s.
- **Code-drawn hair, capes, scarves and tails.** Model them as a chain of 3–6 points. Point 0 is pinned to an anchor on the head or back, with a per-frame offset table like Celeste's `hair` field. Each following point moves toward `previous + restOffset` (trailing opposite the facing direction, plus a small sine) at an approach speed (Celeste uses 64–128). Draw filled circles or rectangles of decreasing radius, outlined in a darker colour. Round the final positions to whole pixels. This also gives free 1-frame lag and wind response.
- Desync idle loops across a crowd by starting each monster at a random frame and giving accessories (flames, capes) different loop lengths from the body. This is Saint11's looping advice.

### Gaps
- `PlayerHair.cs` was not at the expected GitHub path (404), and the GitHub API was blocked here. So the exact per-node radius and node-update maths of Celeste's hair are not confirmed; only the parameters set in `Player.cs` are.

---

## Q6. Monster and creature animation for large creatures (dinosaurs, bosses): frame counts, limbs, tail physics, telegraphing attacks, death animations

### Takeaway
- **Quadrupeds** (most dinosaurs): animate two bipeds offset in time, with the head following the front pair after a delay. Saint11's trot puts a foot down every 2 frames, giving an 8-frame cycle at about 100 ms. Each leg runs contact, drag, rise, forward; back paws lag and front paws snap on release.
- **Flyers:** rise fast and fall slowly. Saint11's 7-frame bat loop uses vertical offsets of ↓1, ↓1, ↓1, ↑3, ↑1, ↓1, 0 px at 80 ms.
- **Slimes:** start wide, move slow and resist splitting.
- **Large bosses** are often assembled from synced parts or segments rather than single sprites. That is a natural fit for code-drawn sprites, with procedural tails and necks as point chains (Rain World, Celeste hair).
- **Telegraphs:** enemies get the long wind-ups that players don't (150–300 ms or more), with sharp shapes, flashes and red. The earlier report has the Dark Souls numbers.
- **Death:** an overshooting impact frame, a "give up" collapse with lagging limbs, a 1 px overshoot into the ground, then rest. For small enemies: squish or compress, a contrast frame and a pop. For big ones, chain several explosions.

### Cited Findings
- Saint11 "Quadruped Walk/Trot" card:
  - "A good way to simulate a quadruped walk cycle is to imagine 2 bipeds walking with a small time offset". "I like to make the head follow the front biped with a delay."
  - "Every 2 frames a leg touches the ground in this trot example (walking has a lower offset)."
  - "Each leg follows a pattern: contact, drag, rise, forward."
  - Leg contact order is shown as a numbered diagram. It "can be mirrored", and "run uses a different order".
  - Back leg: "thigh moves regularly", "knee joint rises the feet", "the paw lags behind".
  - Front leg: "shoulder moves regularly", "elbow moves fast on contact and release", "paw snaps on release".
  - Measured: the walking preview repeats every 8 frames at 100 ms (800 ms per cycle).
  - [Saint11 Quadruped](https://saint11.art/img/pixel-tutorials/4LegsWalk.gif)
- Slynyrd Pixelblog 25 (dog cycle):
  - "Observe how the back leg follows one step behind the front leg of the opposite side."
  - "Make sure the distance traveled is the same for both the front and back legs."
  - "The up down motion of the back pelvis and front shoulders undulate with opposite but equal motion."
  - The bird wing flap uses 8 frames: "the extremes of motion are keyframes… then do the smear". Mark joints so wings aren't "rubbery". Add the overall bob last.
  - [Slynyrd Pixelblog 25](https://slynyrd.com/blog/2020/1/23/pixelblog-25-motion-cycles)
- Saint11 "Wings/Flying" card:
  - "The movement of the wing usually alternates with the body movement. Going up is much faster than going down."
  - "Falling down: falling one pixel per frame; wings rise while fighting gravity."
  - "Flap wings: go up fast, 3 pixels; keep going up slower, 1 pixel; wings go down and almost touch the other."
  - "Recover: go down 1 pixel then stabilize/stop; wings getting back to open position."
  - "Fast wings have fewer frames; draw multiple wings for motion blur." "Wings are like arms."
  - Measured: a 7-frame loop at 80 ms (560 ms).
  - [Saint11 Wings](https://saint11.art/img/pixel-tutorials/Wings.gif)
- Saint11 "Fluids/Slime" card:
  - "Slimy bubbles are heavy so they move slower: start wide, move slow, smooth shapes, tall and thin, open holes, create particles, animate them individually."
  - Drips: "asymmetrical start", "start very wide", "with each frame the drop gets taller and thinner", "the thicker the fluid the longer it hangs on the base", "may even bounce".
  - "Slime will resist breaking into particles; avoid sharp corners." Colours: highlight, base, reflection, shadow, with a "hard (small) specular highlight".
  - [Saint11 Slime](https://saint11.art/img/pixel-tutorials/Goo.GIF)
- Saint11 "Death / Take Hit" card:
  - **Death:**
    - Impact: "the first frame is the strongest", "throws the character all the way to the left".
    - Give up: "stop recover in the middle", "bend the knees", "arms and head lag behind".
    - Hit ground: "arms lag behind, almost hit the ground", "overshoot ground (+1 pixel down)", "arm bounce", "rest".
    - A non-lethal variant recovers instead: "slowly get back to idle position", "fade blood and other visual effects".
  - **Small enemies** ("this works well with small enemies"):
    - "Squish: conserve mass"
    - "Compress: may reduce sprite size, but try to keep it plausible"
    - "Contrast frame: you can also add a black frame for more contrast"
    - then an explosion
  - [Saint11 Death](https://saint11.art/img/pixel-tutorials/Death.GIF)
- Saint11 Explosion: "Add multiple explosions for an extended effect". "You can add flying bits after the explosion is done." — [Saint11 Explosion](https://saint11.art/img/pixel-tutorials/Explosion.gif)
- **Telegraphs (from the earlier report):**
  - Saint11 Hazards: "Add a tell before the action", "Sharp shapes and spasmic movement convey danger", "Red or light green are great for danger zones", "Flashing lights are always good to signal dangerous things" — [Saint11 Hazards](https://saint11.art/img/pixel-tutorials/Hazards.gif)
  - Dark Souls 3: signal plus attack at least 340 ms — [Game Developer, Zhang](https://www.gamedeveloper.com/game-platforms/anatomy-of-an-enemy-attack-in-dark-souls-3)
  - Saint11 Silhouette: "Snake-like shapes, long limbs, pointed edges convey danger" — [Saint11 Silhouette](https://saint11.art/img/pixel-tutorials/Silhouette.gif)
- **Multi-part bosses:**
  - One itch.io developer says the best way they found to make a big boss is "syncing 6 sprites (technically 12) all in unison" — [itch.io post](https://itch.io/post/2338205) (search snippet; I could not confirm the exact post)
  - CrossCode reportedly splits sprites into segments positioned in 3D by camera angle — [Lemmy repost](https://photon.uhhoh.com/post/lemmy.uhhoh.com/3700273) (unverified)
  - Moonlighter's team singles out boss intros as their proudest animation work — [80.lv](https://80.lv/articles/moonlighter-building-pixel-art-preparing-for-switch/)
- **Procedural limbs and tails (Rain World):**
  - The slugcat body is "two spherical chunks locked to each other at a fixed distance". "The limbs and tail are cosmetic additions drawn on top of this base, procedurally animating based on the player's inputs."
  - Creatures "require unique code to form their bodies and handle their unique ways of movement". Sprites are "positioned and colored through the creature's graphics script".
  - [Unity blog, Rain World](https://unity.com/blog/exploring-procedural-design-rain-world)
  - GDC 2016 talk by Joar Jakobsson and James Therrien (video only, not watched) — [Game Developer](https://gamedeveloper.com/art/video-animating-i-rain-world-i-and-its-many-squishy-stretchy-creatures)
- **Quadruped principles (via earlier report):**
  - Cycles must be symmetrical or "there will be a visible hitch in the walk"
  - "Arcs always look more natural than linear paths of action"
  - [Game Developer, Feraday Miller](https://www.gamedeveloper.com/art/animating-four-legged-beasts)
  - Stagger body parts such as tails, and give enemies idle fidgets such as tail wags — [Game Developer, Totten](https://www.gamedeveloper.com/game-platforms/12-principles-for-game-animation)
- **Paid resource:** Penusbmic sells boss animation and boss VFX video tutorials on itch.io. — [Penusbmic, Animating a Boss](https://penusbmic.itch.io/pixel-art-tutorial-animating-a-boss)

### Inferences
- **Code-drawn dinosaur, 32–64 px.** Build it as body plus 4 leg segments plus a neck chain plus a tail chain.
  - **Legs:** 8-frame trot at 100 ms. Leg phase offsets: back-left 0, front-left 2, back-right 4, front-right 6 frames. Lift the foot 1–2 px on "rise" and plant it on "contact".
  - **Body:** bob 1 px, with the pelvis and shoulders out of phase.
  - **Head:** lags the front legs by 1 frame.
  - **Tail:** a 4–6-node chain where each node approaches its parent's trailing position, giving an automatic S-curve on turns. Optionally add a 1 px sine sway when idle.
  - **Walk vs trot:** walk is the same cycle at 150 ms with smaller leg lifts. Saint11 notes that walking has a lower offset between the two bipeds.
- **Telegraph frames for a big creature's heavy attack:**
  - 250–400 ms anticipation: coil away from the strike, a squash opposite the action, a 1-frame white or red eye or body flash, plus a ground decal showing the true hitbox.
  - Strike: 1–2 smear frames at 50 ms.
  - Hold the impact pose 300 ms with dust and debris.
  - Recover over 300–500 ms. This is the vulnerable window.

  This scales up Slynyrd's hammer timings for an NPC (who may have longer anticipation) and follows the earlier report's telegraph rules.
- **Large-creature death, about 1–1.5 s total:**
  - one overshooting impact frame (100–150 ms) with a white flash
  - a 3–4-frame "give up" collapse at 100 ms with the head and tail lagging
  - a 1 px ground overshoot and bounce
  - 2–4 staggered small explosions or dust puffs at random points on the body, 80–150 ms apart
  - a blink-out or dissolve

### Gaps
- I found no free, text-based source with frame counts for pixel-art boss animations (e.g. how many frames a boss idle or attack uses). The Penusbmic boss tutorials are paid video, and The Game Kitchen (Blasphemous) interviews describe only the workflow.
- I found no pixel-art-specific tail-physics write-up. The chain approach is inferred from Celeste's hair parameters and Rain World's described approach.

---

## Q7. Effects animation: hit sparks, slashes, dust puffs, explosions, fire; frame counts, shapes, colour progression (white, yellow, orange, red, smoke)

### Takeaway
Effects are layered. Each layer is animated as its own short sequence:
1. a **contrast frame**, dark or black, for 1 frame, which makes the next frame read brighter
2. a **white flash**
3. a **sharp blast** with angular shapes, in yellow
4. **fire bubbles** in orange to red, with the centre brightest
5. **smoke**, dark, fading slowly while fire fades quickly

Typical lengths:
- explosion: at least 4 frames
- tiny blast: 2 frames
- sparks: 3 frames
- slash crescent: 1–2 frames
- fire: a new wave every 2–3 frames
- dust trails: a few frames behind rolls and slides

The demo GIFs run at 80–100 ms per frame.

### Cited Findings
- Saint11 "Explosions Part 1":
  - "I think of explosions in layers and I animate them individually: flash, blast, fire, smoke."
  - "1. Contrast flash: this will make other frames feel brighter. 2. White flash: sometimes I add some shrapnel or light lines. 3. Sharp blast: use sharp angles, avoid noise. 4+ Fade: fire fades quickly, smoke fades slowly."
  - "This explosion style needs at least 4 frames, but more frames will make a smoother animation."
  - "Explosion fire are like bubbles; the center is brighter and hotter."
  - "Be aware of surroundings; you can add flying bits after the explosion is done." "Add multiple explosions for an extended effect."
  - The card's example frames go from a dark disc, to a white disc, to a yellow star-burst, to orange and red bubbles with dark purple smoke, to scattered red and dark fragments.
  - GIF timing: 80 ms per frame.
  - [Saint11 Explosion](https://saint11.art/img/pixel-tutorials/Explosion.gif)
- Saint11 "Smoke Effect":
  - "Smoke and other particle systems are complicated; luckily individual particles are simple. So that's the trick: animate a single particle, go back and do another until the smoke is done."
  - "The first frame is a contrast frame; it makes the next frame brighter." "Since I want a tiny explosion, I resolve the blast in 2 frames."
  - "When animating complex systems I always try to focus on one element at a time." "Avoid breaking the shape too much or it will look like noise."
  - The example totals about 11 frames: blast in 3, puffs in 4, dissipation in 4.
  - [Saint11 Smoke](https://saint11.art/img/pixel-tutorials/SmokeSheet.gif)
- Saint11 "Fire": waves every 2–3 frames; bright colours at the bottom; pointy fading tops; speed highest in the middle; embers flick. Quotes are in Q5. GIF timing: 100 ms per frame. — [Saint11 Fire](https://saint11.art/img/pixel-tutorials/Fire.gif)
- Saint11 Electricity (via the earlier report): "Electric animations must be fast". "I also try animating in alternated frames adding blank frames." "Sparks can be resolved in only 3 frames." Use a contrast frame. — [Saint11 Electric](https://saint11.art/img/pixel-tutorials/Electric.gif)
- Saint11 Impact, exaggeration layer: "Motion blur, Smoke particles, Shrapnel/Debris, Things affected by gravity". — [Saint11 Impact](https://saint11.art/img/pixel-tutorials/Impact-export.gif)
- Slash duration and shape: "1-2 frames", crescent, wide head and thin tail. — [Jason Tomlee](https://jasontomlee.itch.io/slashfx/devlog/629732/tutorial-2-slash-shape-fundamentals)
- Dust: "Adding dust trails and motion blur can help to show the movement" for roll, slide and dash. — [Saint11 Slide-Roll-Dash](https://saint11.art/img/pixel-tutorials/Slide-Roll.gif)
- Shine: a white diagonal bar sweeping across the shape in about 4 frames (via the earlier report). — [Saint11 Shine](https://saint11.art/img/pixel-tutorials/Shine.gif)
- Commercial effect packs as references: poison effects of 6–29 frames; acid at 32x32 with 18 frames up to 64x48 with 16 frames (via the earlier report). — [dreamypixelart poison](https://dreamypixelart.itch.io/pixel-art-effect-poison); [pimen acid](https://pimen.itch.io/acid-spell-effect)

### Inferences
- **Hit spark (small, about 8–16 px), about 150–200 ms:**
  - F1: 1-px white cross or star, 50 ms
  - F2: a larger 4- or 8-point star with a white core and yellow tips, 50 ms
  - F3: broken into 3–5 yellow or orange specks flying outward, 50 ms
  - F4: 1–2 red or dark specks, 50 ms, then gone

  Add a 1-frame dark contrast ring before F1 only for heavy or critical hits.
- **Dust puff (feet on roll start, landing, heavy step), about 250–350 ms:**
  - 3–4 frames at 80 ms
  - a grey-beige circle cluster that grows 1–2 px per frame and drifts up and back
  - its interior breaks into holes in the last 2 frames
  - no white flash
- **Explosion (16–32 px), about 400–600 ms:**
  - 1 dark frame, 1 white disc, 1 yellow angular burst, 2–3 orange to red bubble frames, 2–4 dark smoke frames
  - 80 ms per frame for fire, rising to 100–150 ms for smoke
- **Fire (torch or burning ground):**
  - a 6–8-frame loop at 100 ms
  - 2 overlapping wave layers offset by 3 frames
  - colour ramp from the bottom: white or yellow core, orange body, red edges, dark tips
  - separate 2-frame ember particles at random offsets
- **Colour progression:** white, then yellow, then orange, then red, then dark smoke. This is consistent with Saint11's examples. Ordering a 5-colour ramp by "temperature" and stepping one notch darker every frame or two is an easy code rule.

### Gaps
- No source gave exact palette hex values for a fire or explosion ramp; the colour order above is read from Saint11's example images.

---

## Q8. Implementation tips: tweens vs frames, procedural animation on top of frames (bobbing, squash, weapon rotation), palette swaps and flash

### Takeaway
Use frame-by-frame poses (or, for code-drawn sprites, discrete pose parameters) for the body. Give each frame its own duration in ms. Layer code-side effects on top:
- squash and stretch tweens that relax linearly to 1.0
- 1 px bob offsets indexed by frame
- white or red flash via a silhouette fill
- tinted afterimage trails
- chain-simulated hair, capes and tails
- randomised loop start frames

Avoid free rotation of pixel art; use pre-drawn angles or motion blur. Celeste is the best public reference for this hybrid.

### Cited Findings
- **Per-frame durations:**
  - Aseprite stores integer-millisecond durations per frame — [Aseprite docs: Frame duration](https://aseprite.org/docs/frame-duration); [Aseprite file spec](https://cdn.jsdelivr.net/npm/@excaliburjs/plugin-aseprite@0.32.1/docs/ase-file-specs.md)
  - Users report the default as 100 ms; one forum user asked "why is the default value 100" — [Aseprite community](https://community.aseprite.org/t/what-frame-duration-equals-60fps/1224) (search snippet)
  - GIF export rounds durations to 10 ms steps — [Aseprite community](https://community.aseprite.org/t/animated-gif-export-rounding-frame-durations/1181) (search snippet)
- Slynyrd uses Aseprite "for its frame timeline, layers, tags, real-time playback, and onion skin". — [Slynyrd Pixelblog 58](https://www.slynyrd.com/blog/2025/10/2/pixelblog-58-top-down-character-animation-part-3)
- Celeste's `Sprites.xml` uses one `delay` per animation plus frame lists such as `"3,7-9"`. Repeating indices makes holds. — [Everest wiki](https://github-wiki-see.page/m/EverestAPI/Resources/wiki/Adding-Sprites) (search snippet)
- **Celeste code layer:**
  - Scale tweens recover linearly at 1.75 per second
  - flash toggles every 0.05 s
  - hair is a code-simulated chain with colour as state, plus a 0.12 s white flash on a dash-count change
  - dash afterimages tinted by state colour
  - the sprite is flipped by multiplying `Scale.X` by facing (`Sprite.Scale.X *= (int)Facing`)
  - [Celeste Player.cs](https://github.com/NoelFB/Celeste/blob/master/Source/Player/Player.cs)
- Saint11: "Add squash and stretch tweens to your game code for more dynamism" ([Squash](https://saint11.art/img/pixel-tutorials/Squash.gif)). "You can also do a lot of this via code" ([Easing](https://saint11.art/img/pixel-tutorials/Easings.gif)). Use "a squash and stretch tween to convey the snappy movement" for dashes ([Slide-Roll-Dash](https://saint11.art/img/pixel-tutorials/Slide-Roll.gif)).
- Saint11 loops: "Avoid starting all loops on the same frame. I like to make the loops start at random frames." — [Saint11 Seamless Looping](https://saint11.art/img/pixel-tutorials/loop.gif)
- Saint11 Top Down Tricks, sorting:
  - `order_in_layer = pos.Y + offset`; "the offset should be generally on the bottom of the collision box"
  - "floating objects have the offset on the position they would touch the ground"
  - complex vertical shapes are broken into multiple objects, each with its own y-sorting
  - "when not sure, a large collider can hide y-sorting issues"
  - [Saint11 Top Down Tricks](https://saint11.art/img/pixel-tutorials/TopDownTricks.gif)
- Dead Cells retimes attacks by moving keyframes, and "VFX… give a sense of movement, impact and strength". — [Game Developer, Dead Cells](https://www.gamedeveloper.com/production/art-design-deep-dive-using-a-3d-pipeline-for-2d-animation-in-i-dead-cells-i-)
- Rotation: "I always avoid rotating pixel art; when possible use motion blur to fake it" ([Saint11 Hazards](https://saint11.art/img/pixel-tutorials/Hazards.gif)). Slynyrd says minor "jankyness" from frame-by-frame weapon rotation "wouldn't be noticed in a practical context" ([Slynyrd Pixelblog 56](https://www.slynyrd.com/blog/2025/5/23/pixelblog-56-top-down-character-attack-animation)).
- **Hit flash implementation:**
  - Draw an all-white copy of the sprite that keeps each pixel's transparency (the same silhouette) while a counter runs — [Coddy](https://coddy.tech/learn/pygame/sound_and_game_feel/hit_flash)
  - In HTML canvas, `source-atop` draws new content "only where it overlaps the existing canvas content" and `source-in` keeps only the overlap. Either turns a sprite into a solid-colour silhouette when you fill a rectangle over it on an offscreen canvas. `lighter` adds colour values (additive glow). `multiply` darkens — [MDN globalCompositeOperation](https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/globalCompositeOperation)

### Inferences
- **Animation data model for code-drawn sprites:**

  ```
  anim = { frames: [ {pose params..., ms: 100}, ... ], loop: true }
  ```

  Each frame stores discrete, integer-pixel pose parameters (body dy, leg offsets, arm angle index, weapon angle index, smear on or off). The renderer draws the pose; a separate "juice" layer applies:
  - `scaleX` and `scaleY` tween toward 1 at about 2–3 per second
  - a flash timer (white silhouette for 2–6 game frames on hit; red alternating every 50 ms for low HP)
  - an afterimage list (3–5 copies at 40–60% alpha, tinted, spawned every 30–50 ms during roll or dash)
  - chain-simulated secondary parts
  - knockback offset
- Quantise time to the frame grid (step on frame boundaries) instead of interpolating poses continuously. Smooth in-between poses on a pixel grid tend to look floaty and produce flicker, which Dead Cells flagged even with 3D renders.
- **Weapon sprites:**
  - Pre-draw or pre-compute weapon poses at 8 or 16 angles and snap to the nearest. Alternatively, rotate on a low-resolution offscreen canvas with `imageSmoothingEnabled = false` and nearest-neighbour upscale, accepting minor jaggies, as Slynyrd does.
  - Show the smear polygon only on smear frames.
- **Palette swaps for variants** (elite monsters, damage states): keep code-drawn sprites palette-indexed (an array of 4–8 colours per creature) so a variant or "enraged" state is just a different palette array. The flash is then simply a palette where every entry is white.
- **Hitbox timing:** activate hitboxes only on smear and impact frames, and give the player i-frames on the first half of the roll, following Gungeon.

### Gaps
- I found no measured performance guidance for canvas silhouette flashes and afterimages (e.g. cost of offscreen-canvas compositing per sprite per frame). Caching the white silhouette per pose is the obvious mitigation but is untested here.
- `imageSmoothingEnabled` behaviour was not described on the MDN page I read; its use above comes from my general knowledge of the canvas API, not from a source read in this session.
