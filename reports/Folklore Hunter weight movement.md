# Folklore Hunter: heavy, weighty movement like Sir's knight clip

Claude, 2026-12-08. Built from Sir's 7.8-second reference clip: an armoured knight with a mace and shield. He turns, runs, rolls twice under fire breath, closes in, and beats a fire-caster down with a mace-and-shield combo. I timed it frame by frame at 12 frames per second, so every timing below is good to about ±0.04 s. The clip shows the target feel. These numbers are the starting values to tune in the Unity game, not a copy of the clip.

**In one line:** the knight's weight comes from four things the clip never breaks:

- **Momentum:** he never starts, stops or turns instantly.
- **Load before every big move:** hips drop, the weapon goes back.
- **Commit once he moves:** attacks and rolls carry him forward and cannot be steered.
- **Settle afterwards:** he kneels, plants his feet and holds the follow-through.

Hits land hard because both fighters freeze for a moment, the foe is pushed back on every blow, and the last blow throws him into a ragdoll.

## 1. What the clip does, second by second

| Time | Move | What gives it weight |
|---|---|---|
| 0.00–0.42 s | Pivots 180° on the spot into a run | A turn takes 0.4 s. He leans into it, and the cape and shield swing late. |
| 0.50–1.08 s | Heavy run toward the foe | Torso tipped forward, shield held up, every foot planted (no sliding) |
| 1.08–1.17 s | Roll: **load** | Hips drop for about 0.1 s before the dive |
| 1.17–1.67 s | Roll: **dive and tumble** | Whole body goes over the shoulder. About 0.45 s, about 2 body lengths (3.5–4 m). |
| 1.67–2.00 s | Roll: **recover** | Kneels about 0.25 s, then rises. He cannot run during it. |
| 2.08–3.08 s | Second roll, the other way | Same shape, about 0.9 s from load to standing |
| 3.08–3.58 s | Jogs in, shield forward | Slows as he nears the foe |
| 3.58–3.75 s | **Wind-up** of the opener | Mace lifted high behind him, weight on the back foot, about 0.2 s |
| 3.83–3.92 s | **Strike** | Very fast, about 0.1 s, a step in with the hips leading |
| 4.00–5.33 s | Combo: mace, shield bash, mace... | About 6 blows in 1.75 s (about 0.3 s each). Each blow steps in and the body twists 60–90°. The foe flinches and slides back on every hit. |
| 5.17–5.42 s | **Finisher** | A full-body spin. The foe is thrown 3–4 m and falls in a ragdoll. |
| 5.42–6.50 s | **Settle** | Holds the low follow-through pose and breathes. The foe slides to a stop. |
| 6.50–7.67 s | Camera swings round, then he turns and walks off | A camera with lag and motion blur. Heavy, slow steps. |

A labelled sheet of the ten key poses is in the session's scratchpad: `weight_key_poses.png` (sent to Sir).

## 2. The rules, with starting numbers

### Moving
| What | Start value | Why |
|---|---|---|
| Walk / run / sprint speed | 1.8 / 5.2 / 7.0 m/s | A knight in plate is quick but not light |
| Time to reach full run | 0.30 s | Momentum: he builds speed rather than snapping to it |
| Time to stop from a run | 0.22 s, with a "plant" stop animation | He plants a foot and settles instead of freezing in place |
| Turn speed while running | 420°/s (180° takes about 0.43 s, as in the clip) | No instant about-faces |
| Sharper than 135° from a run | Play a **pivot** animation (0.35–0.45 s) | This is what the opening of the clip shows |
| Lean into turns and starts | Up to 12°, following how hard he turns or speeds up, smoothed over about 0.15 s | The body visibly carries the turn |
| Feet | Foot IK on, root motion for starts, stops and pivots | Planted feet are the biggest single tell of weight |
| Cape, tabard, shield strap | Cloth or spring bones that lag 0.1–0.2 s | Follow-through: the cloth arrives after the body |

### Rolling
| Part | Start value |
|---|---|
| Load (hips drop) | 0.10 s. The input is already committed; the turn locks at the end of the load. |
| Dive and tumble | 0.45 s, 3.5–4 m, carried by root motion |
| Can't be hurt (i-frames) | From 0.05 s into the dive to 0.35 s into it (0.30 s window) |
| Recover (kneel and rise) | 0.25 s. An attack or another roll may be queued for the end of it; running may not start until it ends. |
| Whole roll | About 0.80–0.90 s. Heavier armour lengthens recovery (+0.05 s per weight class), not the i-frames. |
| Cost | Stamina (for example 20 of 100), so rolls are choices |

### Attacking (mace and shield)
| Attack | Wind-up | Strike (hits) | Recovery | Step forward | Notes |
|---|---|---|---|---|---|
| Light mace swing | 0.18 s | 0.08 s | 0.35 s | 0.5 m | The next attack can start from 0.15 s into recovery |
| Heavy overhead | 0.30–0.35 s | 0.10 s | 0.55 s | 0.8 m | The opener in the clip. Mace high behind, weight back. |
| Shield bash | 0.15 s | 0.10 s | 0.30 s | 0.6 m | Staggers the foe. A combo link between mace swings. |
| Finisher (end of the string) | 0.25 s | 0.12 s | 0.60 s | 1.0 m | Spin. Throws the foe 3–4 m into a ragdoll. |

- **Combo string:** light, bash, light, bash, light, finisher (about 0.3 s per blow, as in the clip).
- **Turning during an attack:** he turns toward the locked target during the **wind-up only**, at up to 720°/s, and **not at all** during the strike. That is what "commit" means.
- **Input buffer:** 0.25 s. A press made during recovery fires the moment the cancel window opens.
- **Cancels:**
  - A roll can cancel the **recovery** of any attack, never its wind-up or strike.
  - Movement can cancel only once 70% of the recovery has passed.
  - The clip's 1-second settle is a showcase; in play, stick input breaks the settle after 0.35 s.

### Hits landing (both sides)
These follow the earlier impact research (`reports/Game battle animation lessons.md`): one contact moment fires everything at once.

| What | Light | Bash | Heavy | Finisher |
|---|---|---|---|---|
| Hit-stop (attacker and foe freeze) | 0.067 s | 0.08 s | 0.12 s | 0.20 s |
| Foe pushed back | 0.3 m | 0.6 m + stagger | 0.5 m | 3–4 m launch + ragdoll |
| Camera shake | none / tiny | small | small | medium + a short slow-motion (0.3 s at 40% speed) |
| Foe reaction | Flinch toward the side the blow came from | Stagger (can't act for 0.6 s) | Flinch | Ragdoll, then a get-up |

- **The player getting hit:** freeze the whole game for the hit-stop, so other enemies can't close in during it.
- **The foe's tells:** enemy attacks need a readable tell too. The fire-caster raises its hand and glows before the breath, which is what lets the knight roll on time. The tell should be **at least 0.35 s**, and longer for bigger attacks.

### Camera
- Third person, about 4.5 m behind and 1.6 m above the shoulder, FOV 60.
- Follow damping 0.15–0.3 s. The camera lags the knight a touch, which sells his speed.
- Motion blur on fast turns.
- Shake comes from the hit table above, not from footsteps.

## 3. How to build it in Unity

1. **Animator with root motion** for pivots, starts, stops, rolls and every attack. Plain locomotion can stay code-driven (below); the moves that commit use root motion, so feet never slide.
2. **Locomotion blend tree** (idle, walk, run, sprint), fed a *smoothed* speed rather than raw input. Add **start, stop and pivot** clips as their own states, chosen by speed and turn angle.
3. **Momentum and turn limit in code** (sketch to fit the project's controller):
   ```csharp
   // Claude, 2026-12-08: heavy locomotion: speed eases in and out, turning is capped, the body leans
   Vector3 wish = camForward * input.y + camRight * input.x;           // world direction from the stick
   float target = Mathf.Clamp01(wish.magnitude) * runSpeed;
   float rate = target > speed ? runSpeed / accelTime : runSpeed / stopTime;
   speed = Mathf.MoveTowards(speed, target, rate * Time.deltaTime);
   if (wish.sqrMagnitude > 0.01f) {
       float want = Mathf.Atan2(wish.x, wish.z) * Mathf.Rad2Deg;
       float diff = Mathf.DeltaAngle(transform.eulerAngles.y, want);
       if (speed > runSpeed * 0.6f && Mathf.Abs(diff) > pivotAngle) anim.SetTrigger("Pivot"); // root-motion pivot
       else {
           float step = Mathf.Clamp(diff, -turnRate * Time.deltaTime, turnRate * Time.deltaTime);
           transform.Rotate(0f, step, 0f);
           float turnSpeed = step / Time.deltaTime;                       // degrees per second
           leanTarget = Mathf.Clamp(-turnSpeed / turnRate * maxLean, -maxLean, maxLean);
       }
   }
   lean = Mathf.SmoothDamp(lean, leanTarget, ref leanVel, 0.15f);
   controller.Move(transform.forward * speed * Time.deltaTime + Vector3.up * gravityVel * Time.deltaTime);
   anim.SetFloat("Speed", speed);
   // In LateUpdate, after the Animator: spine.localRotation *= Quaternion.Euler(0f, 0f, lean);
   // (which local axis rolls the spine depends on the rig: check it once in the editor)
   ```
4. **Lean:** rotate the spine bone in `LateUpdate`, after the Animator runs, as in the sketch, or use an additive lean layer. Add a small forward pitch (3–6°) while speeding up.
5. **Feet:** Animation Rigging two-bone IK (or `OnAnimatorIK`) to pin feet to the ground on slopes and during stops.
6. **Cloth:** Unity Cloth or a spring-bone script on the cape and tabard.
7. **Attack and roll state machine:** wind-up, strike and recovery are phases driven by **animation events**:
   - `HitOn` / `HitOff` open and close the weapon hitbox;
   - `CancelOpen` opens the cancel window;
   - `IFrameOn` / `IFrameOff` bracket the roll's invulnerability.

   Keep one input buffer of 0.25 s. Rotate toward the target only in wind-up.
8. **Hit-stop:** on contact, set `animator.speed = 0` on attacker and foe for the hit-stop time, then restore it. When the player is hit, set `Time.timeScale = 0.05` briefly instead, and time it with unscaled time.
9. **Knockback:** move the foe along the hit direction with a push that starts strong and eases out. The finisher switches the foe to a ragdoll with an impulse of about 6–8 m/s, up and away.
10. **Camera:** Cinemachine third-person follow with damping. Put a Cinemachine Impulse Source on the weapon for shakes, sized by the table.

**Animation sources:** this needs proper sword-and-shield motion capture, not hand-keyed loops.
- Free: Mixamo's sword-and-shield set (run, roll, slashes, block, impacts, death) is a starting point.
- Better: a paid mace-and-shield or "heavy knight" mocap pack.

Whatever the source, it must include **pivots, starts, stops, roll and recovery, and hit reactions**. Those are the clips that make weight; loops alone never will.

## 4. How to check it against the clip

Film the Unity build doing the same seven seconds: turn, run, roll left, roll right, approach, opener, combo, finisher. Check:

- [ ] A 180° turn from a run takes about 0.4 s and shows the pivot, not a snap.
- [ ] Starting and stopping take 0.2–0.3 s and the feet never slide.
- [ ] Every roll visibly loads (hips drop) before it moves, and kneels after.
- [ ] The heavy opener's wind-up is visible for about 0.2–0.3 s with the mace behind the head.
- [ ] Each combo blow steps forward and twists the body; the foe flinches and slides on every hit.
- [ ] Hit-stop is felt on every hit and is clearly longer on the finisher.
- [ ] The finisher throws the foe 3–4 m into a ragdoll.
- [ ] The cape swings after the body on turns and rolls.
- [ ] Feel check: it still feels responsive. Each press acts within the buffer, and the recovery can always be cancelled by a roll.

## 5. Built into Claude's Folklore Hunter framework (2026-12-09)

The weight is now in the Unity framework's hunt combat (the Proving Grounds and the Training Range). The valley's classic movement is unchanged. The full diff is `reports/Folklore Hunter weight movement.patch`.

| Part | What it does now | Values |
|---|---|---|
| Momentum | Speed builds and fades instead of snapping | Speeds up at 15 m/s² to the jog and 6 m/s² into the sprint; brakes at 13 m/s² |
| Letting go | Slides a step or two, still facing the way it ran, the stride playing out, then stands | 0.48 m from the jog (checked 0.25–1 m) |
| Turns | Arcs, with the turn rate dropping as speed rises; it barely speeds up while facing away from where it is going | 780 / 540 / 320 °/s (still / jog / sprint) |
| Pivot | Stick thrown back from a run: a skid with the body leaning back, then a turn and off the other way | Over 125° at above 60% of the jog; brakes at 18 m/s²; skid 0.34 m |
| Lean | The spine leans into turns, forward when speeding up and back on a pivot. Hair and the bow string follow after it. | Up to ±10° roll; −9° to 6° pitch |
| Roll | Bursts out and fades, then runs on into the jog without a stop | 10.3 m/s at the start, 4.0 at the end; 2.5 m/s carried; 3.1 m |
| Roll animation | Plays the clip's crouch, dive, shoulder tumble and rise. Before, the 0.42 s roll ended inside the clip's run-up and never tumbled; the original code did this too. | Plays 36% to 86% of the 3D roll clip, fitted into the roll's 0.42 s |
| Only rolls tumble | Added later the same day. The first version also gave the lance's forward hop and the bow's forward sidestep the roll's dive and tumble. Now they step again. | A forward lance hop starts its clip at 0.00 (checked) |
| Side and back rolls | Measured in the game, not changed. The side-roll clips are 0.53 s side jumps that play whole in the 0.42 s roll; the back clip's dip is in the part played. | Side roll played 0.00 to 1.03 of its clip, still facing the target (checked) |
| Camera | Trails the hunter slightly and leads toward where it is running (no lead while aiming or locked on) | 0.16 s trail; lead 0.22 × speed, at most 1 m |
| Finisher | The killing blow freezes longer, then throws the monster back | Freeze at least 0.12 s; shake 0.4; the troll is thrown 0.9 m |

**Tested in the real player through the pad controls (Proving Grounds):** 242 checks, 8 failures (the final build).

- All 7 new checks pass: 6 for weight and 1 for the troll finisher. The roll check measured 36% to 85% of the 2.7 s roll clip played during the roll.
- The 8 failures are older problems. I built the original code and ran it the same way. It failed 10 checks: these same 8, the hound hopping clear (it passed on the final run), and a tracer-arrow check that fails only sometimes.
  - Shield-bash topple
  - The hound hopping clear
  - The two sprint foot-slide checks
  - The lance charge against a downed monster
  - The bow string pulling back to the nock
  - The 30 m aimed shot
  - The wound scar
  - Unravel

**Film:** `--tour-weight` films the five moves from the side at 30 fps into `Captures/WeightDemo`: momentum, turns, reversal, sprint slide and roll. The hound is kept out of the shot. The film is sent to Sir as a GIF; the MP4 is `Captures\WeightDemo\weight_demo.mp4` on his PC.

**What I looked at:** the frames of each move and the snaps m01 (an arc turn leaning in), m02 (the pivot leaning back) and m03 (the roll mid-tumble). The pivot plants, leans back, turns and runs off. The roll now crouches, dives, tumbles over the shoulder and comes up running.

**Side and back rolls (later the same day):** I had the game sample the hips' height through each roll clip.
- The side clips never go down: their lowest is 82–86% of standing height, then they rise to 148% in a jump. They are 0.53 s long, so the roll already plays all of each one.
- The back clip (0.97 s) dips to 70% about a quarter of the way in, which is inside the part played.
- The same rule can't place the forward roll's launch. The hips rise to 129% in the dive before dropping to 19% in the tumble, so the rule found 0.56 where I picked 0.36 by eye. The forward roll keeps the by-eye window, and the measuring code was taken out again.
- In the side-roll pictures, the hunter crouches and pushes off sideways, then lands to the right, still facing the monster.
- Final Proving run: 244 checks, 9 failures. These are the 8 older ones plus the flaky tracer arrows (5 of 6 hit). Both new checks pass. Pushed as 6726d6a.

**Still to do:**
- In the side-view film, the camera's 0.16 s trail lets the hunter reach the screen edge at the roll's top speed.
- The attacks' wind-up and step-in, taken from the clip.

**Where it is:** the framework branch `claude/new-session-xoe3g1`, commits fbca2e6 (the weight) and 6726d6a (only rolls tumble, the side and back rolls measured), with notes in WEAPONS.md, CHECKLIST.md and RESUME.md. The PC is synced to 6726d6a.
