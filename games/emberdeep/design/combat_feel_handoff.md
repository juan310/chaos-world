# Emberdeep: make the hero's combat look fluid (hand-off brief)

Copy-paste brief for another assistant. Written 2026-12-11.

## What Sir wants
"The player combat looks very dull and stiff." and "There's no hand movement, it's dull." The hero's blows should look like a
fighter swinging a weapon: a visible arm and hand that travel with the blade, a body that winds up, strikes and follows
through, and a hit that feels heavy.

## Where (repo juan310/chaos-world, branch ccr-96a7f16a-rihpd8, folder games/emberdeep/godot/, Godot 4.7.2)
- hero.gd: ACTS (timings, lunges), BODY (per-blow body profiles), _show() (body squash, lean and step about the feet),
  _pose_blade() (where the blade and its hand are, per blow), _body_tf(), _pose_arms() (new), _ghost() (afterimages).
- arm.gd (new): a drawn two-bone arm (sleeve, bracer, fist): reach(shoulder, hand, out_side). draw_line and draw_circle.
- blade.gd: the weapon sprite (grip at GX, GY), pose(hand, angle, behind), flare().
- combat.gd: kick and nudge() (camera push), hit_arc (nudges on a landed blow), slash() (the white crescent), hit stops.
- main.gd: film mode "feel" (_film_list rows near line 2141, _film_feel, _feel_grab, _feel_finish).
- assets/sprites.png + sprites.json: hero_down 28x58, hero_up 28x58, hero_side 32x58 - ONE STILL PICTURE per view (+ 4 walk frames).
Commits: cc84b8c (arm + body motion), d11084f (arm in front, free hand limit), d85e94e (film rows).

## What is done
- Body: pivots about the feet, wind-up squash, strike stretch, lean into the blow, spring follow-through, longer lunges,
  afterimages, camera push on a landed blow, recoil when hurt.
- Arm: sleeve, bracer and fist from a shoulder to the blade's grip every frame (2-bone IK, shoulder shrug when the reach
  is long); a free arm that counterweights light blows and joins the grip for heavy blows and glaive, warpick, staff.
- Seen in the film strips: the fist holds the hilt through the charge, the strike and the follow-through (side view).

## What is still wrong (honest)
1. The body is still ONE painted picture: it can only squash, turn and slide. No real pose change (no stepping legs in a
   blow, no cloak lag, no hood bob). Needs real attack frames per view, or the sprite split into layers
   (back cloak, legs, torso, head/hood, front cloak, hands/weapon, smear).
2. The arm is a stick-figure drawn over a painted body: width-4 lines, a plain skin-coloured ball for a fist (too big and
   pale). Should be a pixel-art glove/hand sprite and pixel-snapped limbs. Sleeve colours are guessed (side view is dark
   olive, front/back teal: unify the palette).
3. Front and back views were filmed (rows 3 and 4) and looked at on 2026-12-11:
   - Front (facing the viewer): both fists sit on the chest like a praying pose (big pale balls on the green cloak); the sword
     arm raises on the wind-up, but at the strike the sword points straight down behind the health bar and the slash
     crescent covers the body. Readable, but crude.
   - Back (facing away): the arms are almost invisible. They are drawn behind the cloak (back view), so only one fist and
     the sword tip poke out at the side; during the strike nothing of the arm shows. This view needs its own treatment
     (arm in front of the cloak when the hand is at the side, hand drawn over the cloak edge).
4. In the side view the free arm is behind the body, so only its fist shows.
5. The white slash crescent is opaque and covers the whole hero at the moment of contact; the hit stop is long.
6. After a heavy blow the blade can end pointing up over the head (it follows the slash's own arc; _sweep alternates).

## How to test
- Parse check (cloud): copy godot/*.gd, main.tscn and assets into a scratch Godot project; godot --headless --check-only -s <name>.gd
- Arm shape only (cloud, no world data): tools/cloud_tests/armtest (xvfb + opengl3), see its README.
- Real game (Sir's PC only: the world files are not in the repo): commit and push FIRST, then run
  C:\Users\juana\Documents\Emberdeep-SightForge\lum_run.ps1 -Modes feel . It films 4 strips (1 three light blows facing right,
  2 a heavy blow, 3 light blows facing the viewer, 4 facing away) at quarter speed into shots_feel\feel_<row>_<n>.png
  (6x4 crops per sheet). zoom.py in that folder enlarges chosen crops:
  python zoom.py <sheet.png> <out.png> 0,5,6 0 20 160 200 3 4 . LOOK at the pictures before calling anything done.

## Rules
Never write Sir's real save (%APPDATA%\Godot\app_userdata\Emberdeep - The Ashen World\emberdeep_save.json). Do not edit SightForge
runtime files (sf_*.gd). Push only to the branch above. Mark code with "# Claude, 2026-12-11"-style dated comments. Address Sir as "Sir".

## Research (why the arm is built this way)
Slynyrd Pixelblog 56 (top-down attacks: short wind-up, one fast strike frame, held follow-through, no smears in top-down);
Pixelblog 9 (melee: one smear frame, hold the follow-through); GDQuest "Juicing up your game attacks" (pull back, eased swing);
Fire Emblem animation breakdown (held ready pose, contact key, brief pause at impact, shoulder secondary motion);
Spine "Holding a two-handed weapon" (weapon outside the body hierarchy, arm IK reaches for the grip);
Godot SkeletonModification2DTwoBoneIK (flip-bend direction). A second opinion Sir pasted: detached hands on a paper-doll body,
squash/stretch, cloak lag 1-2 px, one smear frame, hands pushed outside the cloak outline on the strike.
