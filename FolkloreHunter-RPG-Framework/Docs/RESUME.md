# Where work stands (2026-10-27, afternoon)

Everything below is committed on `claude/new-session-xoe3g1`. On the PC, run `Tools\sync.ps1` first.

## The hunter's combat: paused here (2027-01-01)
- The owner asked: watch the player's combat and fix the animations before anything else moves on.
- New fighting clips (`Tools/slim/combat_clips.py`, 47 per hunter) work in the game. Last build: `39b3b28`, 0 errors, 120 core tests pass.
  In it: longer wind-ups and about 20% more damage per blow, cuts land with the edge, the katana rolled the right way.
- `52aa849` is **not built or filmed yet**: between moves the feet step to their new place (`PoseCarry.Step`); before, they
  skated up to 70 cm in 0.1 s, worst in the katana's ember cuts.
- Films before `39b3b28` named `_Female` show the male hunter (the body's name was read wrongly). One film of the real
  female hunter exists (`katana_Female_front`) and has not been looked at.
- Next: `C:\AW\combat_lab\all.ps1` (sync, pack, build, film; `-Shows "katana,Female,front;..."`), look at every weapon on both
  hunters, check that the katana's edge leads, measure the sliding (`game_slide.py`); then the clips that are still old
  (Lance_Charge, Bow_Aim_Walk, Bow_Step_L/R, Hunt_Clash, Hit_A/B, Block, rolls), a real fight, the body gate and the Proving Grounds.
- Not run on this build: the Proving Grounds. The December 9 run had 9 failures of 244.
- `Tools/slim/lab`: the scripts that bake, picture and measure clips outside Unity (they need the hunter's .blend, not in git).

## The SightForge wolf as the mount, the run's foot track, the animation kit (2026-12-09, evening)
- The owner asked: replace the Briarhound with the wolf made in SightForge (as big, with the saddle and blade), fix the
  hunter's run (legs open to the sides), and save the animations so other characters can use them.
- Wolf: `Tools/rig_wolf_mount.py` (Blender) takes `SourceArt/Wolf/forge_rigged.blend` (copied from SightForge's Forge
  job creature_Wolf_20261130_125859; SightForge's folder is not touched), keeps its rig and skin, renames the bones to
  the hound's, adds `root` and `saddle`, fits tack (blanket, seat, girth, stirrups, saddlebags: `WolfTack`) and the
  crescent blade in the jaws (`WolfBlade`), each with its own texture, bakes the mount clips from the kit and exports
  `Models/Wolf.fbx` (not in git). Pictures: `Captures/Wolf`. In the game `HoundCompanion.Model` takes the wolf first,
  2.27 m to the ear tips (as long as the Briarhound, 3.3 m), the Briarhound's Size for reach and collision; the name
  stays "Briarhound". Proving checks its tack and blade textures, the blade at the head, the seat height.
- Run: gaits keep a foot track (`moves.gait(track=)`, `retarget TRACK_MIN`, MotionBricks `TRACKED`). Measured from
  behind: sprint feet 46 -> 20 cm apart, backwards walk 53 -> 26, strafe 41 -> 26. Installed as clip packs
  (`Models/Hunter_*_Slim_Clips.fbx`: Hunt_Sprint, Gait_Sprint, Walking_Backwards, both strafes) because rebuilding the
  hunters whole fails the body gate on the older 10/28 regressions (Katana_Iai, SnS_Rush_2); both hunters pass the gate
  wearing the packs. Proving: "sprinting, the feet land under the hips" (mean under 30 cm).
- Kit: `Docs/ANIMATION_KIT.md`; `Tools/anim_kit/quadruped.py` (four legs by bone roles), `Tools/slim/clip_pack.py`
  (packs), `Tools/anim_kit/save_library.ps1` (writes `AnimLibrary/` and `Docs/Assets/anim-library.json`).
- State when this was written: the wolf, packs and code are on the PC (synced to 675f9a2) and a Unity build was running
  (first import of Wolf.fbx; FHModelImport version 5 re-imports the models). The PC then stopped answering, so the
  build result, `save_library.ps1` and the Proving run are still to do. Next: `Tools\unity.ps1 FHBuild.Build build`,
  look for `FH_CLIPPACK` and `FH_HOUND` in the log, `Tools\verify_proving.ps1`, look at the wolf in the close-ups.

## Body weight from the owner's knight clip (2026-12-09)
- In the hunt combat the hunter has momentum, slides to a stop, turns in arcs, pivots with a skid, leans into turns,
  rolls with a burst that fades and runs on, the camera trails and leads, and a finishing blow throws the monster back.
  Details and values: `WEAPONS.md` "Body weight".
- The forward roll now plays its dive and tumble: the Tripo clip is 2.7 s and the 0.42 s roll used to end in its run-up.
- Proving run in the player (pad driven): 242 checks, 8 failures, all older ones. A run of the code before this change
  failed the same 8 plus two flaky ones (the hound hopping clear, the tracer arrow). The 8: shield-bash topple, the two
  sprint foot-slide checks, the lance charge into a downed monster, the bow string drawn live, the 30 m aimed shot, the
  wound scar, Unravel.
- Film: `FolkloreHunterProving.exe --tour-weight` (Captures/WeightDemo; the owner was sent it).
- On the PC the source clone held these changes uncommitted (identical to this commit): discard them
  (`git checkout -- . ; git clean -f`) before `Tools\sync.ps1`, or sync refuses.
- Side and back rolls (later the same day): measured in the game, they need no window. The side clips are 0.53 s side
  jumps and play whole (verifier: a locked-on diagonal roll, 0.00 to 1.03 of `Dodge_Right`); the back clip's dip is in
  the part played. Fixed on the way: the first version gave the lance's forward hop and the bow's forward sidestep the
  roll's tumble; now only rolls tumble (`Roll(..., tumble)`; verifier: a forward lance hop starts its clip at 0.00).
  Proving: 244 checks, 9 failures: the 8 above plus the flaky tracer arrows (5 of 6 hit).
- Next: the attacks' wind-up and step-in from the clip.


## The Barrow Troll built from math (2026-10-28, evening)
- `Tools/slim/troll_math.py` (Blender) makes the troll with no generated mesh. The body is an implicit surface:
  Blender metaballs, 142 balls, capsules and ellipsoids laid along its own skeleton. It is rebuilt as an even 2 cm
  skin (voxel remesh: the field's own grid slivers read as torn skin) and skinned by the same fields that made it.
  The loincloth, rope belt, wrist wraps, tusks, eyes and hair are made by math too. The colours are painted by noise
  (mottled grey-green skin, pink nose and ears, dark nails, patched leather) and baked to one texture.
- It is built into `SourceArt\Troll\math` and goes through `slimall` (job `Monster_Troll`, `--moves troll_moves`)
  like any body. On the PC: `C:\AW\briarhound_work\math_troll.ps1 [game]`.
- Gate: PASS, judged without a baseline (`slimall ... nobaseline`, a new model replacing a different one). Worst
  moves: Troll_Smash 5.6 % (watch), Troll_Swipe 4.7, Death_A 4.4; folds 1.3 % or less. Proving: all 6 troll checks
  pass (225 checks, 10 failures, all the known hunter ones). Close-ups reviewed: it faces its way, walks forward, bends
  forward into the pound, no holes.
- The Forge troll it replaces had its skeleton in backwards (toe bones in its heels, left bones on its right).
  SightForge now checks the facing of every build (`skinfix_blender.facing`, logged as SLIM_FACING; `--face-fix`
  turns the body round). It is kept as job `Monster_TrollForge` and in
  `C:\AW\briarhound_work\models_before_math_troll_20261028`.
- Body gate: "skin folded inside out" is reported as a watch item. The weight writer now removes cleared weights.
  `--untangle` frees hands grown into thighs.
- To do: the face and fingers are softened by the 2 cm skin (a finer skin or sharper features); a small light patch
  on the loincloth in the backhand.

## Two-view capture (option A, local and free) and the MotionBricks lab
- `Tools/capture2v/`: anymove's local parts are vendored (Apache-2.0, see its README). The tool covers prep, film
  (Wan 2.2 on this PC, the VAE untiled), dataset, train, read and solve (`capture.ps1`), and `to_clip.py` turns a
  capture into a clip on our skeleton. Not run end to end yet: the first film crashed in the VAE tiling, now fixed and
  not yet re-run. Next: prep on the math troll, film a roar, check that the two views stay in step.
- MotionBricks lab, rounds 1-6: `Docs/MOTIONBRICKS_PLAYBOOK.md`. The owner asked to master it for crouching, sneaking,
  running, walking, jumping, the bow and sword and shield (2026-10-28).
  - The lab now films every setting on the Tripo hunter (`mb_lab_view.py`, `mb_lab_gif.py`; PC: `mbview.ps1`).
  - Gaits go through its chained locomotion (`mb_loco.py`), with a pick per gait. Clips get per-clip picks
    (`mb_generate.PICK`). Jog and sprint come out clearly better; the dive arcs; bow and sword combos stay ours.
  - New clips: sneak and crouch walk and their idles (the hips sat back, the trunk tipped forward, hands in body space),
    the standing jump and the running leap (its landing bug fixed, baked on the spot).
  - In the game: Z / L3 crouch (a light push creeps, a full push sneaks), V jump (on the move a running leap). The jump
    has no pad button yet. The Proving Grounds check them through the controls.
  - 2026-10-28: the rebuilt hunters failed the gate on attacks (Katana_Iai 3 -> 7 cm, SnS_Rush_2 skin, the huntress's
    2H and bow skin), changes since their 27 Oct build, not the new movement. The installed hunters stay (all their
    Tripo animations). The owner asked for a test dummy: `Hunter_Test_Slim`, the Tripo male with movement only
    (`build_slim --only-clips`), passed the gate and is in the game. The Proving ledger's "Test body" toggle wears it.
    Proving run (235 checks, the same 9 older failures): crouch 0.71 m/s and sneak 0.89 m/s with the planted foot held,
    standing jump 0.73 m, running leap 0.67 m high and 4.8 m long, sprint stands up, back in the hunter after.
  - Next: fix the attack regressions so the hunters can take the new movement; a pad button for jumping.

## Done
- SightForge / Studio **0.19** (installed; backup `ClaudeEyesStudio\backups\app_0_18_before_0_19_20261027`):
  - **WorldForge page** under Tools: recipes edited as values (with a line of help per value) or as JSON, Save (old version
    kept in `WorldForge\Recipes\.history`), Build & test in the background, Play the preview, Last test (summary, findings,
    walk video, viewpoints, map). Driven end to end in a real browser by `Tools/sightforge/studio/wf_page_test.mjs`
    (all checks pass); Studio's self-test passes with four new WorldForge checks.
  - The game folder was added to Studio's project list (`projects.json`, old copy `projects.json.before_worldforge_20261027`).
  - `hands` check (new): a model's grips put on the skinned hand and measured against each held piece, pictures of each grip.
- WorldForge cave sample: full automated test done (walk 86.3 of 87.1 m, 0 stuck; collision 0 of 1999 misses; boss path
  partial by design; frame times 1.6 to 4.1 ms). Survey fixes: rock-filled columns are no longer holes or ledges; the box's
  own sides are one finding; feet judged at the planted foot (9.9 cm, resting 5.0 cm). Report: 4 likely, 6 worth a look.
- `Tools\sync.ps1` keeps WorldForge recipes edited on the PC (it no longer copies git's version over them).
- Fingers (trial, **not in the game yet**): `build_slim --fingers` finds five fingers per hand in the mesh (seams welded,
  tips by persistence), adds 3 bones per finger, skins them, solves a grip per held piece and writes
  `<model>_grips.json`; `HandGrip.cs` applies it in the game after the clip, but only for a model that has a grips file
  (none in `Assets\Resources\Models` yet). Trial model: `C:\AW\briarhound_work\finger_try`; report
  `Docs\ClaudeEyes\Inspections\hands_trial`. Relaxed hand, bow-string hook, sword and katana grips look right; lance, bow
  and shields close to a fist that sinks 1 to 4 cm into their thick handles (22 "likely" findings).

## Tripo hunters (2026-10-27, later)
- The owner's Tripo downloads replace both slim hunters: `SourceArt\Tripo\MaleHunter_Tripo_Animated.fbx` and
  `FemaleHunter_Tripo_Animated.fbx` on the PC (not in git), built by `C:\AW\briarhound_work\slimall.ps1` with
  `--height 1.83/1.72 --own-hair --fingers --keep-clips ...` (the female's Idle comes from the male pack: `--lib-clips`).
  The Codex bodies they replaced are kept in `C:\AW\briarhound_work\models_before_tripo_20261027`.
- Tripo's own clips play as Idle (male), Walking_A/Gait_Walk, Running_A/Gait_Jog/Hunt_Jog, Dodge_Forward, Idle_Combat,
  plus Dig and Run_Upstairs; every other move stays the game's own (attacks, bow, blocks...).
- SightForge motion library (`motionlib add/list/show`, `%LOCALAPPDATA%\ClaudeEyesStudio\motionlib`): packs
  `tripo_male` (7 clips) and `tripo_female` (6). Any slim body takes them with `build_slim --lib-clips`.
- First game run with the Tripo male (1 m tall build): 219 checks, 7 failures; weapons floated off the hands (fixed by
  building at real height), a hairstyle sat on the modelled hair (fixed: `_info.json` ownHair). Next run verifies both.

## Shield arm and the body gate (2026-10-27, evening)
- Every body is now built into `C:\AW\briarhound_work\staging` and installed only if SightForge's `bodycheck` passes
  (`slimall.ps1`; `gateonly` re-checks the staged bodies without rebuilding; slimall refreshes Studio's SightForge
  modules from git first, so the gate runs the code in git). The installed body is the baseline: only a clip worse than
  it fails; standing problems are listed as KNOWN.
- Shield arm in the sword-and-shield clips: a two-bone solve to the keyposed wrist (relative to the hips), the elbow nearest
  the keyposed elbow, each arm bone keeping the keyposes' roll. Blender's IK first tried wrung the wrist, then the elbow
  (the gate failed it twice); the solve keeps both. Shield and sword much less inside the body (male Idle_Combat 9.9 -> 0 cm,
  Slice_Diagonal 11 -> 1 cm, Rush_1 11 -> 1 cm). Both Tripo hunters passed and are installed.
- Still KNOWN on the male: tower shield into the legs in Lance_High_Thrust (10 cm), katana idle into the thigh (9 cm),
  nocked arrow into the shoulders in the bow shots (5-8 cm), SnS_Rush_2/3 and Shield_Crash (7-8 cm), skin in SnS_Rush_3 6.2 %.
- The female's skin tears far more (13-24 % of the body in attacks and bow clips, 8.6 % in her run): the Tripo download
  tears the same in its own clips (run 8.9 %), so it is Tripo's auto-skinning (waist sash, upper arms and thighs).
  `--skin-relax` (SightForge `skinfix_blender.py`) only took the mean from 5.15 to 4.86 %; the sash needs real
  reweighting (next).

## Troll (2026-10-28)
- The owner's troll sheet (`Docs/Concepts/Troll`): front and back crops through the local Forge (job
  `model_Troll_20261027_212910`, 4 min) -> textured, rigged mesh (`SourceArt/Troll/Troll_rigged.*` on the PC); flanks
  repainted from the sheet's side view and its mirror (`SourceArt/Repaired/Troll_sides_texture.png`).
- Built as `Monster_Troll` (slimall job: `--monster --pieces none --height 2.4 --skirt --skin-relax`), staged in
  `C:\AW\briarhound_work\staging\Monster_Troll`, **not installed**: the gate fails on skin. The loincloth tied to the thighs
  tore 7-29 % of the body; `--skirt` (new, SightForge) plus the relaxer brought the mean from 12.1 to 4.4 % (idle 3.4,
  walk 3.0, jog 5.5), but the hunter's attacks, dodges and bow moves still tear 6-25 % and look wrong on its short heavy
  legs (lunges stretch them). It needs its own moveset (heavy swings, slams, a club or bare fists), then the gate again.

## The Barrow Troll, a drawn monster (2026-10-28)
- The owner's troll sheet animated by cut-out animation (`Tools/sprites/troll_puppet.py`: the side view cut into parts on a
  2D skeleton, moved by math; `game` exports `Assets/Resources/Sprites/Troll`: 78 frames and sprite.json with the joints).
- In the game as `barrow_troll` (model `Sprite_Troll`): `SpriteActor` shows a camera-facing card (shader
  `Folklore/SpriteCard`, cut-out, lit, casts a shadow, mirrored with its heading) over bones whose legacy clips the
  AnimationDriver plays like a model's, so the brain, strike timing and hurtboxes work unchanged. Guards the Old Bridge
  (`sp_troll_bridge`), in the Proving Grounds roster. Proving: 7 troll checks pass (226 checks, the same 10 older failures);
  the fight is recorded to `Captures/Proving/TrollFight`. To do: send the hound away while recording; the hit flash is strong.
- Three views (2026-10-28): front and back from the sheet (`Tools/sprites/troll_views.py`, same moves and timing as the
  side); `SpriteActor` shows the front when the troll heads within 50 deg of the camera, the back beyond 130, the side
  between (margins against flicker). Proving: 8 troll checks pass (227 checks, 8 failures). The frames (~55 MB) are not in
  git: `sync.ps1` runs `Tools/sprites/make_sprites.py`, which makes them in the project when the scripts or sheet change.
- `sync.ps1` used to copy `Assets/Resources/Sprites` (now made on the PC instead); `build.ps1` stops when the scripts do not compile (a Unity build would
  otherwise run the old scripts); `build_quick.ps1` = sync, compile, Unity build, Proving.

## Next
1. Fingers: solve against the skin, not a centre-line cylinder (fingers stop at the piece's surface); check the index and
   ring order on the right hand; then build all bodies with `--fingers`, run `hands`, and check the grips in the game
   (Proving Grounds, each weapon, close camera).
2. Full game chain (`C:\AW\briarhound_work\build.ps1`): confirm the reach fixes, spring and foot checks, the bow passing.
3. Later: V2 bow fitting; `Running_Strafe_Right`; crypt survey findings; hitch after weapon equips.
