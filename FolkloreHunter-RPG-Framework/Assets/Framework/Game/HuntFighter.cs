using System.Collections.Generic;
using System.Linq;
using FH.Core;
using UnityEngine;

namespace FH.Game
{
    /// <summary>Monster Hunter-style weapons on top of the hunter controller. Shared: draw/sheathe with the weapon on
    /// the back, light/heavy routes with buffered input and simultaneous Y+B, cancels late in moves, hit reactions
    /// (flinch, knockback, knockdown with a wake-up roll), hitstop and rumble, strafing while locked on, items.
    /// Sword and shield: rolls, charged heavy, shield guard with a perfect window and counter.
    /// Lance: tower-shield guard (wide, little chip), guard thrust and guard dash from the guard, counter stance that
    /// answers a blocked blow with a Retribution Thrust, dash attack with a finishing thrust, up to three hops.
    /// Bow: hold Y to draw through charge levels, quick follow-up shots rise a level, the charging sidestep adds one,
    /// B after a shot is a power shot (wider fan), B alone the arc shot (arrows rain on the target), Y+B the Dragon
    /// Piercer, RB aims over the shoulder. The bow is held in the left hand and drawn to the cheek (Monster Hunter's
    /// archer), with an arrow nocked while drawn.
    /// Katana (two-handed, Monster Hunter's long sword): RB is the Spirit Blade combo, hits fill the spirit gauge, a
    /// landed Spirit Roundslash raises the spirit level (white, yellow, red: more damage), RB+B is the Foresight Slash
    /// (a step back that counters a blow caught in it), RB+A the iai stance (Y: Iai Slash, RB: Iai Spirit Slash that
    /// counters a blow during its windup).
    /// Evasions: roll; drawn, a side slide or back-step that keeps facing; sprinting away from a monster, a dive.</summary>
    public class HuntFighter : MonoBehaviour
    {
        public HuntMovesetDef Set { get; private set; }
        public WeaponClass Class => Set != null ? Set.Class : WeaponClass.SwordShield;
        public bool Sheathed { get; private set; } = true;
        public bool Guarding { get; private set; }
        public bool Charging { get; private set; }
        public int ChargeLevel { get; private set; }
        public bool Sprinting { get; private set; }
        public bool Downed => Time.time < downUntil;
        public HitReaction LastReaction { get; private set; }
        public string LastMove { get; private set; } = "";
        public string LastEvent { get; private set; } = "";
        public float LastHitstop { get; private set; }
        /// <summary>Killing blows landed (each throws the body back; Claude, 2026-12-09).</summary>
        public int Finishers { get; private set; }
        public int SelectedItem { get; private set; }
        public float SincePerfectGuard => Time.time - lastPerfectGuard;
        public float ChargeHeld => Charging ? Time.time - chargeStart : 0;
        public HuntMoveDef Current => H.Attack.Running ? H.Attack.Def as HuntMoveDef : null;
        // Lance
        public bool CounterStance { get; private set; }
        public int Retributions { get; private set; }
        public int ChainedDodges => dodges.Count;
        // Bow
        public bool Drawing => bow != null && bow.Drawing;
        public bool Aiming { get; private set; }
        public int BowLevel => bow == null ? 0 : Drawing ? bow.Held(Time.time) : bow.Ready(Time.time);
        public int LastShotLevel { get; private set; }
        public int LastShotArrows { get; private set; }
        public Vector3 LastAimPoint { get; private set; }
        // Katana
        public SpiritGauge Spirit { get; private set; }
        public bool IaiStance { get; private set; }
        public bool Foresight => foresightAt > 0;
        public int ForesightCounters { get; private set; }
        public int SpiritCounters { get; private set; }
        public int SpiritLevel => Spirit != null ? Spirit.Level : 0;
        // Evasions
        public EvadeKind LastEvade { get; private set; }
        public int Evades { get; private set; }
        public bool Recovering => Time.time < recoverUntil;
        // 0.9 (after Monster Hunter Wilds, this game's own way): Hunter's Sight and Rend strikes on wounds, Resolve,
        // the sword and shield's Thorn Rush, the shield weapons' power clash, the bow's Thorn Tracer.
        public bool Sight { get; private set; }
        /// <summary>What Hunter's Sight last saw (weapon out, LT held and for how long): for the overlay and the checks.</summary>
        public string SightState { get; private set; } = "";
        public HunterResolve Resolve { get; } = new HunterResolve();
        public int Rends { get; private set; }
        public int WoundsTorn { get; private set; }
        public int PerfectLinks { get; private set; }
        public int Glints { get; private set; }
        public RushTiming.Link LastLink { get; private set; }
        /// <summary>The current Thorn Rush move's glint is showing: a press now is a perfect link.</summary>
        public bool Glinting => Current != null && RushTiming.InWindow(Current, H.Attack.Normalized);
        public ClashMeter ClashGauge { get; } = new ClashMeter();
        public ClashBout Clash { get; private set; }
        public bool Clashing => Clash != null;
        public int ClashesWon { get; private set; }
        public int ClashesLost { get; private set; }
        public TracerMark Tracer { get; } = new TracerMark();
        public int TracersPlanted { get; private set; }

        HunterController H;
        GameSession S;
        HuntInput buffered;
        float bufferedAt, pendingLight = -1, pendingHeavy = -1;
        float guardRaisedAt = -99, lastPerfectGuard = -99, lastRollEnd = -99, sheatheDoneAt = -1, reactionUntil, downStart, downUntil, getUpUntil;
        HuntMoveDef chargeMove;
        float chargeStart, counterStart, lastShotAt = -99, dodgeEndAt = -1, drawStick;
        BowCharge bow;
        readonly DodgeChain dodges = new DodgeChain();
        int nextShotLevel = 1; bool nextIsPower;
        float iaiStart, foresightAt = -1, pendingSpirit = -1, recoverUntil;
        bool skipDodge, skipHeavy, spiritShort;
        int buffedSwing = -1, levelledSwing = -1, moveSerial;
        Transform chest, arrowTemplate, quiver, nocked, katanaGlow;
        Renderer glowRenderer; int shownGlow = -1; bool katanaScaled;
        const float SimultaneousWindow = .07f, BufferLife = .5f, SightHold = .22f;
        float spellHeldAt = -1, rendQueuedAt = -1, rendAimUntil = -1;
        Vector3 rendAim; MonsterActor rendTarget;
        int rushPressSerial = -1, glintSerial = -1; float rushPressNorm;
        MonsterActor clashMonster, tracerMonster; Hurtbox tracerBox; Vector3 tracerLocal; GameObject tracerOrb;

        /// <summary>A weapon's two pieces (main hand, off hand or back piece) and where each sits in hand and on the back.</summary>
        class Piece { public Transform t, hand; public Vector3 handPos, backPos; public Quaternion handRot, backRot; public bool onBackAlways; }
        readonly Dictionary<WeaponClass, Piece[]> loadouts = new Dictionary<WeaponClass, Piece[]>();
        Piece[] pieces = new Piece[0];

        public void Initialize(GameSession s, HunterController h, HuntMovesetDef set)
        {
            S = s; H = h;
            chest = WorldKit.Find(H.Visual, "chest");
            arrowTemplate = WorldKit.Find(H.Visual, "Hunt_Arrow");
            quiver = WorldKit.Find(H.Visual, "Hunt_Quiver");
            nocked = WorldKit.Find(H.Visual, "Hunt_NockedArrow");
            LayArrow();
            var katana = WorldKit.Find(H.Visual, "Hunt_Katana");
            katanaGlow = WorldKit.Find(H.Visual, "Hunt_KatanaGlow");
            if (katana && katanaGlow && katanaGlow.parent != katana) katanaGlow.SetParent(katana, true);   // the edge goes where the blade goes
            // 80 %: at full length the stock two-handed chop drove the tip about 0.4 m into the ground (Claude Eyes); what
            // is left is lifted out by KeepBladeOffGround.
            if (katana && !katanaScaled) { katana.localScale *= .8f; katanaScaled = true; }
            glowRenderer = katanaGlow ? katanaGlow.GetComponent<Renderer>() : null;
            if (loadouts.Count == 0)
            {
                loadouts[WeaponClass.SwordShield] = new[] { Long(H.SwordTransform, -28, -.2f, .22f, .14f), Flat(WorldKit.Find(H.Visual, "Round_Shield")) };
                loadouts[WeaponClass.Lance] = new[] { Long(WorldKit.Find(H.Visual, "Hunt_Lance"), 152, -.22f, -.35f, -.1f), Flat(WorldKit.Find(H.Visual, "Hunt_TowerShield")) };
                var bowT = WorldKit.Find(H.Visual, "Hunt_Bow");
                loadouts[WeaponClass.Bow] = new[] { Long(bowT, 160, -.3f, .02f, .05f, bowT ? bowT.parent : null), new Piece { t = quiver, onBackAlways = true }, new Piece { t = nocked, onBackAlways = true } };
                loadouts[WeaponClass.Katana] = new[] { Long(katana, -62, -.26f, .42f, .26f) };
            }
            H.BladeHit -= OnBladeHit; H.BladeHit += OnBladeHit;
            H.ShotLoosed -= OnShotLoosed; H.ShotLoosed += OnShotLoosed;
            Equip(set);
        }

        /// <summary>Claude, 2027-01-01: the string hand hooks the string with its fingers along the arrow and its thumb side up
        /// (combat_clips.py), so the arrow lies along the way the fingers point (+Z of the hand slot). The models have it along
        /// the slot's length (+Y): turned once per body.</summary>
        void LayArrow()
        {
            if (!nocked || !nocked.parent || !WeaponSkin.ArrowPoints(nocked, nocked.parent, out var nock, out var tip)) return;
            var along = nocked.parent.InverseTransformDirection(tip - nock);
            if (along.y < .7f) return;                 // already lies along the fingers
            var q = Quaternion.Euler(90, 0, 0);
            nocked.localPosition = q * nocked.localPosition; nocked.localRotation = q * nocked.localRotation;
        }

        /// <summary>The hunter's model was replaced (a new look): weapon placements, the katana's scale and the blade
        /// axis are worked out again on the new body.</summary>
        public void Rebind()
        {
            ForgetVisual();
            Initialize(S, H, Set);
        }

        /// <summary>The hunter's model was replaced while the hunt combat is off: forget the old body's weapon placements,
        /// worked out again when it next starts (Initialize).</summary>
        public void ForgetVisual()
        {
            loadouts.Clear(); pieces = new Piece[0]; katanaScaled = false; bladeAxisKnown = false; corrected = false; shownGlow = -99;
        }

        /// <summary>Switches weapon class (the Proving Grounds ledger): shows its pieces, sheathes, resets its state.</summary>
        public void Equip(HuntMovesetDef set)
        {
            Set = set;
            CancelStates();
            bow = set.Class == WeaponClass.Bow ? new BowCharge(set) : null;
            Spirit = set.Class == WeaponClass.Katana ? new SpiritGauge() : null;
            shownGlow = -99;     // Equip just switched every katana renderer on: the glow is re-decided next frame
            dodges.Reset();
            ClashGauge.Reset();                  // the clash meter belongs to the weapon in hand
            Tracer.Clear();
            foreach (var kv in loadouts)
                foreach (var p in kv.Value)
                    if (p != null && p.t) foreach (var r in p.t.GetComponentsInChildren<Renderer>(true)) r.enabled = kv.Key == set.Class;
            if (arrowTemplate) arrowTemplate.GetComponent<Renderer>().enabled = false;
            if (glowRenderer) glowRenderer.enabled = false;      // the spirit glow shows only from level 1 (UpdateWeaponVisuals)
            pieces = loadouts.TryGetValue(set.Class, out var ps) ? ps : new Piece[0];
            H.SetBlade((set.Class == WeaponClass.Lance || set.Class == WeaponClass.Katana) && pieces.Length > 0 ? pieces[0].t : H.SwordTransform);
            SetSheathed(true);
            LastEvent = "equipped " + set.name;
        }

        /// <summary>Drops every held state (guard, charge, stances, aim and draw, buffered input): on a weapon swap and
        /// when the hunter mounts.</summary>
        public void CancelStates()
        {
            Guarding = Charging = CounterStance = Aiming = IaiStance = false;
            bow?.CancelDraw();
            EndClash();
            SetSight(false); spellHeldAt = rendQueuedAt = -1;
            buffered = HuntInput.None; pendingLight = pendingHeavy = pendingSpirit = foresightAt = -1;
            if (S && S.CameraRig) S.CameraRig.Aiming = false;
        }

        void OnDisable()
        {
            if (H)
            {
                SetSheathed(false);
                H.BladeHit -= OnBladeHit; H.ShotLoosed -= OnShotLoosed;
                // Back to the classic hunter: sword and shield in hand, the hunt-only weapons hidden.
                if (loadouts.TryGetValue(WeaponClass.SwordShield, out var sns))
                {
                    foreach (var kv in loadouts) foreach (var p in kv.Value) if (p != null && p.t && kv.Key != WeaponClass.SwordShield)
                    {
                        if (!p.onBackAlways && p.hand) { p.t.SetParent(p.hand, false); p.t.localPosition = p.handPos; p.t.localRotation = p.handRot; }
                        foreach (var r in p.t.GetComponentsInChildren<Renderer>(true)) r.enabled = false;
                    }
                    foreach (var p in sns) if (p != null && p.t) foreach (var r in p.t.GetComponentsInChildren<Renderer>(true)) r.enabled = true;
                }
                H.SetBlade(H.SwordTransform);
                H.RefreshEquipmentPresentation();
            }
            if (S && S.CameraRig) S.CameraRig.Aiming = false;
            GamePad.StopRumble();
        }

        // ---------------- state the controller asks about ----------------
        /// <summary>Movement locked: charging, counter stance, knocked down, getting up, staggering, or sheathing.</summary>
        public bool Locked => Charging || CounterStance || IaiStance || Clashing || Time.time < reactionUntil || Downed || Time.time < getUpUntil || Time.time < recoverUntil;
        public float SpeedScale => Guarding ? .3f : Drawing || Aiming ? .45f : Sheathed ? 1f : Set.drawnSpeed;
        public bool KeepFacing => H.LockTarget && H.LockTarget.Alive;
        /// <summary>A hop, sidestep, side slide, back-step or dive is under way: the hunter does not turn with the stick.</summary>
        public bool StepDodging => dodgeEndAt > 0 && H.Dodging;
        /// <summary>Guarding (raised shield), charging, the counter stance and the bow's draw own the idle pose.</summary>
        public bool OwnsIdlePose => Guarding || Charging || CounterStance || IaiStance || Clashing || Drawing || Aiming || Downed || Time.time < getUpUntil || Time.time < recoverUntil;

        /// <summary>Locked on and drawn, or aiming / drawing the bow: the hunter faces the target or the aim while moving.</summary>
        public bool FacesTarget(out Vector3 dir)
        {
            dir = Vector3.zero;
            if (Sheathed || H.Dodging || H.Attack.Committed || Locked) return false;
            if (Aiming || Sight && !KeepFacing) { dir = Flat(S.CameraRig.Camera.transform.forward); return dir.sqrMagnitude > .01f; }
            if (!KeepFacing) return false;
            dir = H.LockTarget.transform.position - H.transform.position; dir.y = 0;
            return dir.sqrMagnitude > .01f;
        }

        string wayNow = "F";
        /// <summary>Which of the eight ways a direction goes, seen from the hunter's facing: F, FR, R, BR, B, BL, L, FL. The way in use
        /// is kept a few degrees past its edge, so that the legs do not flicker between two clips.</summary>
        string Way(Vector3 dir)
        {
            string[] ways = { "F", "FR", "R", "BR", "B", "BL", "L", "FL" };
            float a = Mathf.Atan2(Vector3.Dot(dir, H.transform.right), Vector3.Dot(dir, H.transform.forward)) * Mathf.Rad2Deg;
            int had = System.Array.IndexOf(ways, wayNow);
            if (Mathf.Abs(Mathf.DeltaAngle(a, had * 45)) > 29) wayNow = ways[(Mathf.RoundToInt(a / 45) + 8) % 8];
            return wayNow;
        }

        /// <summary>Strafe and backpedal clips while locked on; the aiming walk with the bow; the raised shield.</summary>
        public bool LocomotionClip(Vector3 dir, bool running, out string clip, out float natural)
        {
            clip = null; natural = 0;
            if (Guarding)
            {   // Claude, 2027-01-01: he walks behind the shield (before, he slid with his legs standing still)
                clip = Own("Hunt_Guard_" + (KeepFacing ? Way(dir) : "F")) ?? "Blocking";       // (with no foe to face he turns the way he goes)
                if (clip != "Blocking") { natural = H.Anim.GroundSpeed(clip, H.ToeL, H.ToeR, H.transform); if (natural < .3f) natural = 1.1f; }
                return true;
            }
            if ((Drawing || Aiming) && !Sheathed)
            {
                // Claude, 2027-01-01: the archer's steps go the way the hunter goes, the chest stays side-on to the target
                float s = Vector3.Dot(dir, H.transform.right), f = Vector3.Dot(dir, H.transform.forward);
                clip = Mathf.Abs(s) > Mathf.Abs(f) * 1.2f ? s > 0 ? "Bow_Aim_Right" : "Bow_Aim_Left" : f < -.05f ? "Bow_Aim_Back" : "Bow_Aim_Walk";
                if (!H.Anim.Has(clip)) clip = "Bow_Aim_Walk";
                natural = H.Anim.GroundSpeed(clip, H.FootL, H.FootR, H.transform);
                if (natural < .2f) natural = 1.2f;
                return true;
            }
            if (!KeepFacing && !Sight || Sheathed) return false;
            float side = Vector3.Dot(dir, H.transform.right), front = Vector3.Dot(dir, H.transform.forward);
            if (!Sheathed)
            {   // Claude, 2027-01-01: footwork round a locked foe, the legs going the way he goes, the chest and the weapon on the foe
                string way = Way(dir); if (way == "F") return false;
                clip = Own("Hunt_Circle_" + way);
                if (clip != null) { natural = H.Anim.GroundSpeed(clip, H.ToeL, H.ToeR, H.transform); if (natural < .5f) natural = 2.5f; return true; }
            }
            if (front > Mathf.Abs(side)) return false;            // mostly forward: the normal walk/run
            if (front < -Mathf.Abs(side)) { clip = "Walking_Backwards"; natural = 1.1f; return true; }
            clip = side > 0 ? "Running_Strafe_Right" : "Running_Strafe_Left"; natural = 2.0f;
            return true;
        }

        // ---------------- input ----------------
        public void HandleInput(Vector3 dir)
        {
            float now = Time.time;
            if (H.Dead) { Guarding = Charging = CounterStance = IaiStance = false; bow?.CancelDraw(); SetAim(false); EndClash(); SetSight(false); return; }
            Spirit?.Tick(now, Time.deltaTime);
            UpdateWeaponVisuals(now);
            if (InputRouter.Down(GameAction.LockOn)) H.ToggleLock();
            if (InputRouter.Down(GameAction.CycleSpell)) H.CycleSpell();
            if (InputRouter.Down(GameAction.Whistle) && S.Hound) S.Hound.Call();
            HandleSight(now);
            HandleItems();
            H.Stamina.Regen = H.Stats[Stat.StaminaRegen] * Resolve.RegenMultiplier(now);

            // Knocked down: lie there; a roll after half a second is a wake-up roll (invulnerable on the way up).
            if (Downed)
            {
                // the roll first (it sets its own i-frames), then the wake-up's longer ones on top; no stamina, no roll:
                // the hunter stays down and gets up with its own invulnerability
                if (InputRouter.Down(GameAction.Dodge) && now - downStart > .5f && H.Roll(dir, false)) { downUntil = 0; H.InvulnerableFor(.45f); LastEvent = "wake-up roll"; }
                return;
            }
            if (Clashing) { UpdateClash(now); return; }
            if (getUpUntil > 0 && now >= getUpUntil) getUpUntil = 0;
            if (sheatheDoneAt > 0 && now >= sheatheDoneAt) { sheatheDoneAt = -1; SetSheathed(true); }
            if (dodgeEndAt > 0 && !H.Dodging) { dodges.Ended(now); dodgeEndAt = -1; EvadeEnded(dir, now); }

            bool wantRun = InputRouter.Held(GameAction.Run) && dir.sqrMagnitude > .01f;
            if (wantRun && !Sheathed && !H.Attack.Running && !Charging && !CounterStance && sheatheDoneAt < 0) { bow?.CancelDraw(); SetAim(false); BeginSheathe(); }
            Sprinting = wantRun && Sheathed && sheatheDoneAt < 0;
            if (InputRouter.Down(GameAction.Sheathe) && !Sheathed && !S.Focus && !H.Attack.Running && !Charging && !CounterStance) { bow?.CancelDraw(); SetAim(false); BeginSheathe(); }

            skipDodge = skipHeavy = false;
            if (Class == WeaponClass.Bow) HandleBow(dir, now);
            else if (Class == WeaponClass.Katana) HandleKatana(dir, now);
            else HandleGuard(now);

            // Evade: roll, side slide, back-step or dive; hop (lance); charging sidestep (bow). Inside a move only once
            // the move allows it.
            if (InputRouter.Down(GameAction.Dodge) && !skipDodge) TryDodge(dir, now);

            // Hunter's Sight: Y is the weapon's Rend strike (kept for a moment until the hunter can act).
            bool swapped = false;
            if (Sight && InputRouter.Down(GameAction.Attack) && Set.Move(Set.rend) != null) { rendQueuedAt = now; swapped = true; pendingLight = -1; }
            if (rendQueuedAt >= 0 && (TryRend(dir, now) || now - rendQueuedAt > BufferLife)) rendQueuedAt = -1;

            // B then Y inside the window: the charge (or lance counter stance) that B just began becomes the Y+B special.
            if (!swapped && Class != WeaponClass.Bow && instantAt > 0 && instantInput == HuntInput.Heavy && now - instantAt <= SimultaneousWindow
                && InputRouter.Down(GameAction.Attack) && ((Charging && chargeStart >= instantAt) || (CounterStance && counterStart >= instantAt)))
            {
                Charging = false; CounterStance = false; Guarding = instantGuarding;
                instantAt = -1; pendingLight = pendingHeavy = -1;
                Queue(HuntInput.LightHeavy);
                LastEvent = "B then Y: special";
                swapped = true;                                   // this Y press is used up
            }
            if (CounterStance) { UpdateCounter(dir, now); return; }
            if (IaiStance) { UpdateIai(dir, now); return; }

            // Attacks: Y and B pressed together (within 70 ms) are the special (shield bash, wide sweep, Y+B moves).
            // Melee weapons act on the press (no wait): if the other button follows within the window while the move is
            // still winding up, it becomes the special instead. The bow still waits the window: its tap or hold decides
            // a quick shot or a draw.
            bool instant = Class != WeaponClass.Bow;
            if (instant && !swapped && instantAt > 0 && now - instantAt <= SimultaneousWindow
                && (instantInput == HuntInput.Heavy ? InputRouter.Down(GameAction.Attack) : InputRouter.Down(GameAction.HeavyAttack) && !skipHeavy))
            {
                instantAt = -1; pendingLight = pendingHeavy = -1;
                if (buffered == instantInput || buffered == HuntInput.ForwardLight && instantInput == HuntInput.Light) Queue(HuntInput.LightHeavy);
                else if (moveSerial == instantSerial + 1 && H.Attack.Running && H.Attack.Phase == AttackPhase.Windup) SwapToSpecial(dir);
            }
            if (InputRouter.Down(GameAction.Attack) && pendingLight < 0 && !swapped)
            {
                pendingLight = now;
                // Thorn Rush: when the press came (the glint), judged as the next move starts.
                if (Current != null && RushTiming.HasWindow(Current)) { rushPressSerial = moveSerial; rushPressNorm = H.Attack.Normalized; }
            }
            if (InputRouter.Down(GameAction.HeavyAttack) && pendingHeavy < 0 && !skipHeavy) pendingHeavy = now;
            if (pendingLight >= 0 && pendingHeavy >= 0) { Queue(HuntInput.LightHeavy); pendingLight = pendingHeavy = -1; instantAt = -1; }
            else if (pendingLight >= 0 && (instant || now - pendingLight >= SimultaneousWindow))
            {
                bool forward = dir.sqrMagnitude > .25f && Vector3.Dot(dir.normalized, H.transform.forward) > .7f && !H.Attack.Running;
                Queue(forward ? HuntInput.ForwardLight : HuntInput.Light); pendingLight = -1;
                MarkInstant(HuntInput.Light);
            }
            else if (pendingHeavy >= 0 && (instant || now - pendingHeavy >= SimultaneousWindow)) { Queue(HuntInput.Heavy); pendingHeavy = -1; MarkInstant(HuntInput.Heavy); }

            if (buffered != HuntInput.None && now - bufferedAt > BufferLife) buffered = HuntInput.None;
            if (buffered != HuntInput.None) TryExecute(dir);
            if (Charging) UpdateCharge(dir);
            if (Drawing) UpdateDraw(dir, now);
        }

        void Queue(HuntInput input) { buffered = input; bufferedAt = Time.time; }

        // Instant presses: what was pressed, when, the move it interrupted (for the Y+B route) and whether the guard was up.
        float instantAt = -1; HuntInput instantInput; int instantSerial; HuntMoveDef instantPrev; bool instantGuarding;
        void MarkInstant(HuntInput input) { instantAt = Time.time; instantInput = input; instantSerial = moveSerial; instantPrev = Current; instantGuarding = Guarding; }

        /// <summary>The second button arrived just after the first had already started its move: Y+B after all.</summary>
        void SwapToSpecial(Vector3 dir)
        {
            HuntMoveDef next = instantGuarding && Class == WeaponClass.Lance ? Set.Move(Set.dashAttack)
                : instantPrev != null ? HuntRoutes.Next(Set, instantPrev, HuntInput.LightHeavy) : HuntRoutes.Opener(Set, HuntInput.LightHeavy, false, 99, 99);
            if (next == null) return;
            H.CancelActions();
            Execute(next, dir);
            LastEvent = LastMove + " (Y+B)";
        }

        // ---------------- guard (sword and shield, lance) ----------------
        void HandleGuard(float now)
        {
            // Guard: hold RB / Left Ctrl. Raising it from sheathed draws the weapon at once.
            // Reeling from a blocked blow keeps the shield up (no fresh perfect-guard window from lowering and raising it).
            bool wantGuard = InputRouter.Held(GameAction.Guard) && !H.Attack.Running && !H.Dodging && !Charging && !CounterStance && (!Locked || now < blockStunUntil) && !H.Hurt;
            if (wantGuard && Sheathed) Draw();
            if (wantGuard && !Guarding)
            {
                guardRaisedAt = now; LastEvent = "guard";
                if (OwnGuard) H.Anim.Play("Blocking", true, 1, false, .12f); else H.Anim.Play("Block", false, 1.6f, true, .05f);
            }
            if (!wantGuard && Guarding && !CounterStance) H.Anim.Play("Idle", true, 1, false, .12f);
            Guarding = wantGuard;
            if (Guarding && (H.Anim.Finished("Block") || H.Anim.Finished("Block_Hit"))) H.Anim.Play("Blocking");
        }

        // ---------------- evasions ----------------
        void TryDodge(Vector3 dir, float now)
        {
            var cur = Current;
            if (H.Hurt || Foresight || now < recoverUntil || !HuntRoutes.CanRollCancel(cur, H.Attack.Normalized)) return;
            float side = Vector3.Dot(dir, H.transform.right), front = Vector3.Dot(dir, H.transform.forward);
            var kind = Evade.Choose(Set, !Sheathed, Sprinting, Sprinting && Fleeing(dir), side, front);
            if (kind == EvadeKind.Hop || kind == EvadeKind.Sidestep) { StepDodge(kind, dir, now); return; }
            var spec = Evade.Spec(Set, kind, -1);
            if (Charging) Charging = false;
            // A roll keeps facing only when locked on with the weapon out; side slides and back-steps always do.
            bool keep = spec.KeepFacing || (kind == EvadeKind.Roll && KeepFacing && !Sheathed);
            string made = kind == EvadeKind.Roll || kind == EvadeKind.Dive ? Own("Hunt_Roll") : kind == EvadeKind.SideSlide ? Own(side > 0 ? "Hunt_Dash_R" : "Hunt_Dash_L") : kind == EvadeKind.Backstep ? Own("Hunt_Dash_B") : null;
            string dash = side > 0 ? "Hunt_JumpDash_R" : "Hunt_JumpDash_L";
            if (!H.Anim.Has(dash)) dash = side > 0 ? "Dodge_Right" : "Dodge_Left";
            string clip = kind == EvadeKind.SideSlide ? dash : kind == EvadeKind.Backstep ? "Dodge_Backward" : kind == EvadeKind.Dive ? "Jump_Full_Short" : null;
            float clipSpeed = kind == EvadeKind.Dive ? Mathf.Clamp(H.Anim.Length("Jump_Full_Short") / (spec.Time + .1f), .6f, 2.5f)
                : kind == EvadeKind.SideSlide && dash.StartsWith("Hunt_") ? Mathf.Clamp(H.Anim.Length(dash) / spec.Time, .8f, 2.5f)     // the whole hop in the dash's time
                : spec.ClipSpeed;
            if (made != null) { clip = made; clipSpeed = (kind == EvadeKind.Roll || kind == EvadeKind.Dive ? RollUp : DashDown) / spec.Time; }        // made for the game: back on the feet as the move ends, the rest of the clip plays on
            if (!H.Roll(dir, keep && !(made != null && kind == EvadeKind.Roll), spec.Distance, spec.Time, spec.Stamina, spec.Invulnerable, clipSpeed, clip, made == null && kind == EvadeKind.Roll)) return;   // Claude, 2026-12-09: only rolls tumble
            if (kind != EvadeKind.Roll) dodgeEndAt = now + spec.Time;    // steps and the dive: the stick does not turn the hunter
            lastRollEnd = now + spec.Time; buffered = HuntInput.None; Guarding = false; CounterStance = false; IaiStance = false;
            LastEvade = kind; Evades++;
            LastEvent = kind == EvadeKind.SideSlide ? "jump dash " + (side > 0 ? "right" : "left") : kind == EvadeKind.Backstep ? "back-step" : kind == EvadeKind.Dive ? "dive" : "roll";
        }

        /// <summary>Sprinting with the stick pointing away from a monster within 12 m: a dive instead of a roll.</summary>
        bool Fleeing(Vector3 dir)
        {
            var m = S.NearestMonster(H.transform.position, 12, Vector3.zero, 180);
            if (!m || dir.sqrMagnitude < .1f) return false;
            var away = H.transform.position - m.transform.position; away.y = 0;
            return away.sqrMagnitude > .01f && Vector3.Dot(dir.normalized, away.normalized) > .3f;
        }

        /// <summary>Lance hop or bow charging sidestep: short, chainable, keeps facing.</summary>
        void StepDodge(EvadeKind kind, Vector3 dir, float now)
        {
            if (H.Dodging || !dodges.TryStart(Set, now, out bool last)) return;
            var spec = Evade.Spec(Set, kind, -1);
            float distance = spec.Distance * (last ? 1.6f : 1), time = spec.Time * (last ? 1.3f : 1);
            bool keepDraw = Drawing;
            if (Charging) Charging = false;
            CounterStance = false;
            // Hops and sidesteps keep facing the front (or the target); with no stick the lance hops back.
            Vector3 d = dir.sqrMagnitude > .1f ? dir : Class == WeaponClass.Lance ? -H.transform.forward : H.transform.right;
            string clip = Class == WeaponClass.Bow && !Sheathed ? (Vector3.Dot(d, H.transform.right) >= 0 ? "Bow_Step_R" : "Bow_Step_L") : null;
            float ahead = Vector3.Dot(d.normalized, H.transform.forward);
            if (clip != null && Mathf.Abs(ahead) > .72f)                  // Claude, 2027-01-01: in or back with the bow's own hop (was the old roll)
            {
                string hop = ahead > 0 ? "Bow_Step_F" : "Bow_Step_B"; clip = H.Anim.Has(hop) ? hop : null;
            }
            float clipSpeed = spec.ClipSpeed;
            if (clip == null && Class == WeaponClass.Lance && !Sheathed)
            {
                float aside = Vector3.Dot(d.normalized, H.transform.right);
                clip = Own(Mathf.Abs(aside) > Mathf.Abs(ahead) ? (aside > 0 ? "Hunt_Dash_R" : "Hunt_Dash_L") : ahead > 0 ? "Hunt_Dash_F" : "Hunt_Dash_B");
                if (clip != null) clipSpeed = DashDown / time;
            }
            if (!H.Roll(d, true, distance, time, spec.Stamina, spec.Invulnerable, clipSpeed, clip)) { dodges.Reset(); return; }
            dodgeEndAt = now + time; buffered = HuntInput.None; Guarding = false;
            LastEvade = kind; Evades++;
            if (Class == WeaponClass.Bow)
            {
                int level = bow.Stepped(now);
                if (keepDraw) bow.BeginDraw(now);   // the draw carries on from the raised level
                LastEvent = "drawing step (level " + level + ")";
                Pip(level);
            }
            else LastEvent = last ? "long hop" : "hop " + dodges.Count;
            lastRollEnd = now + time;
        }

        /// <summary>A step, slide or dive just ended: the draw resumes, the dive's landing, the foresight slash strikes.</summary>
        void EvadeEnded(Vector3 dir, float now)
        {
            if (Drawing) H.Anim.Play("Bow_Draw", false, 2f, true, .08f);
            if (LastEvade == EvadeKind.Dive)
            {
                recoverUntil = now + Evade.Spec(Set, EvadeKind.Dive, -1).Recover;
                bool rolled = H.Anim.Settling;            // dived over the shoulder and is on his feet again
                if (!rolled) H.Anim.Play("Lie_StandUp", false, 2.4f, true, .05f);
                var getUp = rolled ? null : H.Anim.State("Lie_StandUp"); if (getUp != null) getUp.time = getUp.length * .3f;   // its first frames lie sunk into the floor (Claude Eyes)
                LastEvent = "dive (landing)";
            }
            if (foresightAt > 0)
            {
                bool caught = H.LastDodgeEvade >= foresightAt;
                foresightAt = -1;
                if (caught)
                {
                    ForesightCounters++;
                    Spirit?.Fill(now);
                    WorldKit.Burst(H.transform.position + Vector3.up * 1.2f, new Color(.75f, .9f, 1f), 20);
                    WorldKit.Sound(H.transform.position, "chime", .4f);
                    GamePad.Rumble(.4f, .8f, .12f);
                    S.Hud?.Flash("Shadowstep! Ember gauge full");
                    Execute(Set.Move(Set.foresightCounter), Vector3.zero);
                    LastEvent = "foresight counter";
                }
                else { Execute(Set.Move(Set.foresightSlash), Vector3.zero); LastEvent = "shadowstep"; }
            }
        }

        // ---------------- moves ----------------
        void TryExecute(Vector3 dir)
        {
            if (H.Dodging || Locked || H.Hurt) return;
            if (Class == WeaponClass.Lance && Guarding && TryGuardMove(dir)) return;
            if (Guarding && buffered != HuntInput.LightHeavy && buffered != HuntInput.Light) return;
            if (Class == WeaponClass.Bow && TryBowMove(dir)) return;
            var cur = Current;
            HuntMoveDef next;
            if (cur != null)
            {
                if (!HuntRoutes.CanChain(cur, H.Attack.Normalized)) return;     // keep it buffered until the chain window
                next = HuntRoutes.Next(Set, cur, buffered);
                if (next == null) { if (H.Attack.Running) return; next = HuntRoutes.Opener(Set, buffered, Sheathed, 99, 99); }
                else if ((buffered == HuntInput.Light || buffered == HuntInput.ForwardLight) && next.id == cur.onLight && RushTiming.HasWindow(cur))
                {
                    LastLink = rushPressSerial == moveSerial ? RushTiming.Judge(cur, rushPressNorm) : RushTiming.Link.Plain;
                    if (LastLink == RushTiming.Link.Perfect)
                    {
                        next = RushTiming.Perfect(next, cur.perfectBonus);
                        PerfectLinks++;
                        WorldKit.Burst(H.BladeTip, new Color(1f, .78f, .3f), 18);
                        WorldKit.Sound(H.transform.position, "chime", .3f);
                        GamePad.Rumble(.3f, .6f, .1f);
                        S.Hud?.Flash("Thorn Rush: perfect link!");
                    }
                }
                rushPressSerial = -1;
            }
            else
            {
                // A back-step (sword and shield) opens the Leaping Slash, the start of the Thorn Rush.
                float sinceBackstep = LastEvade == EvadeKind.Backstep && foresightAt < 0 ? Time.time - lastRollEnd : 99;
                next = HuntRoutes.Opener(Set, buffered, Sheathed, Time.time - lastRollEnd, Time.time - lastPerfectGuard, sinceBackstep);
            }
            var input = buffered;
            buffered = HuntInput.None;
            if (next == null) return;
            if (Sheathed) Draw();
            Guarding = false;
            if (next.chargeTime > 0 && input == HuntInput.Heavy && InputRouter.Held(GameAction.HeavyAttack)) { BeginCharge(next, dir); return; }
            // Katana: Y+B with the stick to the side is the Lateral Fade Slash (a slash that slides sideways).
            if (Class == WeaponClass.Katana && input == HuntInput.LightHeavy && dir.sqrMagnitude > .25f && Set.Move(Set.lateralFade) != null)
            {
                float side = Vector3.Dot(dir.normalized, H.transform.right);
                if (Mathf.Abs(side) > .6f)
                {
                    var slide = H.transform.right * Mathf.Sign(side);
                    Execute(Set.Move(Set.lateralFade), Vector3.zero);
                    H.Anim.DropSteps();                         // carried sideways instead of back
                    H.Push(slide * (2 * 2.6f / .35f), .35f);    // about 2.6 m sideways
                    LastEvent = "lateral fade slash " + (side > 0 ? "right" : "left");
                    return;
                }
            }
            Execute(next, dir);
        }

        /// <summary>Lance moves from the raised guard: Y = guard thrust (with the stick: guard dash), B = counter stance,
        /// Y+B = dash attack.</summary>
        bool TryGuardMove(Vector3 dir)
        {
            HuntMoveDef next = null;
            var input = buffered;
            if (input == HuntInput.Light || input == HuntInput.ForwardLight)
            {
                if (SincePerfectGuard <= Set.counterWindow && Set.Move(Set.counter) != null) next = Set.Move(Set.counter);
                else next = dir.sqrMagnitude > .25f ? Set.Move(Set.guardDash) : Set.Move(Set.guardAttack);
            }
            else if (input == HuntInput.LightHeavy) next = Set.Move(Set.dashAttack);
            else if (input == HuntInput.Heavy) { buffered = HuntInput.None; BeginCounter(); return true; }
            if (next == null) return false;
            buffered = HuntInput.None;
            Guarding = false;
            Execute(next, dir);
            return true;
        }

        float moveStartedAt = -99, blockStunUntil = -1;

        void Execute(HuntMoveDef move, Vector3 dir)
        {
            // Aim: the stick if pushed, else the locked target, else the nearest monster ahead.
            Vector3 aim = dir;
            if (aim.sqrMagnitude < .05f)
            {
                // Ranged moves look 30 m ahead, a charging move (dash attack, guard dash) 10 m, a swing 3.2 m.
                float range = move.shot != null ? 30 : move.travel > 0 ? 10 : 3.2f;
                var target = H.LockTarget && H.LockTarget.Alive ? H.LockTarget : S.NearestMonster(H.transform.position, range, H.transform.forward, move.shot != null ? 40 : move.travel > 0 ? 60 : 100);
                if (target) { aim = target.transform.position - H.transform.position; aim.y = 0; }
            }
            if (Aiming) aim = Flat(S.CameraRig.Camera.transform.forward);
            if (aim.sqrMagnitude > .01f) H.transform.rotation = Quaternion.LookRotation(aim);
            if (Spirit != null) move = SpiritMove(move);
            float resolve = Resolve.DamageMultiplier(Time.time);
            if (move != null && resolve > 1) { move = move.Clone(); move.damageMultiplier *= resolve; }
            if (H.StartMove(move)) { moveSerial++; moveStartedAt = Time.time; LastMove = move.name ?? move.id; LastEvent = LastMove + (spiritShort ? " (gauge short)" : ""); }
        }

        /// <summary>Katana: a spirit move spends gauge (short of it, the move is weaker and a roundslash does not level
        /// up); every move hits harder with the spirit level.</summary>
        HuntMoveDef SpiritMove(HuntMoveDef move)
        {
            if (move == null) return null;
            float now = Time.time;
            spiritShort = move.spiritCost > 0 && !Spirit.Spend(now, move.spiritCost);
            float k = Spirit.DamageMultiplier * (spiritShort ? .6f : 1);
            if (k == 1 && !spiritShort) return move;
            var c = move.Clone();
            c.damageMultiplier *= k;
            if (spiritShort) c.spiritLevelUp = false;
            return c;
        }

        // ---------------- charge (sword and shield heavy) ----------------
        void BeginCharge(HuntMoveDef move, Vector3 dir)
        {
            Charging = true; chargeMove = move; chargeStart = Time.time; ChargeLevel = 0;
            if (dir.sqrMagnitude > .05f) H.transform.rotation = Quaternion.LookRotation(dir);
            H.CancelActions();
            H.Anim.Hold(move.anim, .3f);
            LastEvent = "charging";
        }

        void UpdateCharge(Vector3 dir)
        {
            float held = Time.time - chargeStart;
            if (dir.sqrMagnitude > .05f) H.transform.rotation = Quaternion.Slerp(H.transform.rotation, Quaternion.LookRotation(dir), 1 - Mathf.Exp(-Time.deltaTime * 4));
            int level = ChargeMeter.Level(chargeMove, held);
            if (level > ChargeLevel)
            {
                ChargeLevel = level;
                WorldKit.Burst(H.Hand ? H.Hand.position : H.transform.position + Vector3.up, level == 2 ? new Color(1f, .45f, .15f) : new Color(1f, .85f, .4f), 10 + level * 6);
                WorldKit.Sound(H.transform.position, "chime", .2f + .1f * level);
                GamePad.Rumble(.2f * level, .35f * level, .12f);
                S.Hud?.Flash("Charge " + level);
            }
            if (!InputRouter.Held(GameAction.HeavyAttack) || held > 3f) ReleaseCharge(dir);
        }

        void ReleaseCharge(Vector3 dir)
        {
            Charging = false;
            var move = ChargeLevel >= 2 && !string.IsNullOrEmpty(chargeMove.maxChargeMove) ? Set.Move(chargeMove.maxChargeMove) ?? chargeMove : chargeMove;
            Execute(ChargeMeter.Charged(Set, move, ChargeLevel), dir);
            if (ChargeLevel > 0) LastEvent = LastMove + " (charge " + ChargeLevel + ")";
        }

        // ---------------- lance counter stance ----------------
        void BeginCounter()
        {
            if (Set.Move(Set.counterRelease) == null) return;
            if (Sheathed) Draw();
            CounterStance = true; Guarding = false; counterStart = Time.time;
            H.CancelActions();
            H.Anim.Play("Blocking", true, 1, true, .05f);
            WorldKit.Burst(H.transform.position + Vector3.up * 1.1f + H.transform.forward * .5f, new Color(.6f, .85f, 1f), 8);
            LastEvent = "counter stance";
        }

        void UpdateCounter(Vector3 dir, float now)
        {
            if (dir.sqrMagnitude > .05f) H.transform.rotation = Quaternion.Slerp(H.transform.rotation, Quaternion.LookRotation(dir), 1 - Mathf.Exp(-Time.deltaTime * 3));
            if (!InputRouter.Held(GameAction.HeavyAttack) || now - counterStart > Set.counterStanceTime)
            {
                CounterStance = false;
                Execute(Set.Move(Set.counterRelease), dir);
            }
        }

        // ---------------- katana ----------------
        /// <summary>RB tapped: the Spirit Blade route. RB with B: Foresight Slash. RB with A: the iai stance.</summary>
        void HandleKatana(Vector3 dir, float now)
        {
            if (IaiStance) return;    // the stance reads its own buttons
            bool rb = InputRouter.Held(GameAction.Guard);
            bool rbDown = InputRouter.Down(GameAction.Guard);
            if (rbDown && pendingHeavy >= 0) { pendingHeavy = pendingSpirit = -1; TryForesight(now); return; }
            if (rbDown && pendingSpirit < 0) pendingSpirit = now;
            bool withRb = rb || pendingSpirit >= 0;
            if (withRb && InputRouter.Down(GameAction.Dodge)) { pendingSpirit = -1; skipDodge = true; TryIai(now); return; }
            if (withRb && InputRouter.Down(GameAction.HeavyAttack)) { pendingSpirit = -1; skipHeavy = true; TryForesight(now); return; }
            if (pendingSpirit >= 0 && now - pendingSpirit >= SimultaneousWindow) { pendingSpirit = -1; Queue(HuntInput.Spirit); }
        }

        /// <summary>Foresight Slash: a quick step back, invulnerable; a blow that passes through it is answered with
        /// the Foresight Counter and fills the spirit gauge, otherwise it is a plain slash.</summary>
        void TryForesight(float now)
        {
            if (H.Hurt || H.Dodging || Foresight || !HuntRoutes.CanRollCancel(Current, H.Attack.Normalized) || Set.Move(Set.foresightSlash) == null) return;
            if (Sheathed) Draw();
            if (KeepFacing) { var t = H.LockTarget.transform.position - H.transform.position; t.y = 0; if (t.sqrMagnitude > .01f) H.transform.rotation = Quaternion.LookRotation(t); }
            if (!H.Roll(-H.transform.forward, true, 1.9f, .34f, 10, .34f, 1.7f, "Dodge_Backward")) return;
            foresightAt = now; dodgeEndAt = now + .34f;
            buffered = HuntInput.None; LastEvade = EvadeKind.Backstep;
            WorldKit.Burst(H.transform.position + Vector3.up * 1.1f, new Color(.75f, .9f, 1f), 8);
            LastEvent = "foresight step";
        }

        /// <summary>Iai stance (Monster Hunter's special sheathe): the blade held low at the hip, up to a few seconds.</summary>
        void TryIai(float now)
        {
            if (H.Hurt || H.Dodging || Foresight || !HuntRoutes.CanRollCancel(Current, H.Attack.Normalized) || Set.Move(Set.iaiSlash) == null) return;
            if (Sheathed) Draw();
            H.CancelActions();
            IaiStance = true; iaiStart = now; buffered = HuntInput.None; pendingLight = pendingHeavy = -1;
            H.Anim.Play("Katana_Iai", true, 1, true, .08f);
            LastEvent = "iai stance";
        }

        void UpdateIai(Vector3 dir, float now)
        {
            if (now <= iaiStart) return;     // the press that opened the stance is not also its follow-up
            if (dir.sqrMagnitude > .05f) H.transform.rotation = Quaternion.Slerp(H.transform.rotation, Quaternion.LookRotation(dir), 1 - Mathf.Exp(-Time.deltaTime * 3));
            if (InputRouter.Down(GameAction.Attack)) { IaiStance = false; Execute(Set.Move(Set.iaiSlash), dir); return; }
            if (InputRouter.Down(GameAction.Guard)) { IaiStance = false; Execute(Set.Move(Set.iaiSpiritSlash), dir); return; }
            if (now - iaiStart > Set.iaiStanceTime) { IaiStance = false; H.Anim.Play("Idle", true, 1, false, .15f); LastEvent = "iai stance released"; }
        }

        static Color SpiritColor(int level) => level >= 3 ? new Color(1f, .22f, .12f) : level == 2 ? new Color(1f, .82f, .25f) : new Color(.92f, .95f, 1f);

        /// <summary>The katana's edge glows in the spirit level's colour (white, yellow, red); the bow's nocked arrow
        /// shows while the bow is out and drawn, and leaves the string for a moment after each shot.</summary>
        void UpdateWeaponVisuals(float now)
        {
            // Thorn Rush: the blade glints as the perfect moment for the next press comes.
            if (Glinting && glintSerial != moveSerial)
            {
                glintSerial = moveSerial; Glints++;
                WorldKit.Burst(H.BladeTip, new Color(1f, .95f, .65f), 12);
                WorldKit.Sound(H.transform.position, "chime", .12f);
                GamePad.Rumble(.05f, .15f, .05f);
            }
            if (tracerOrb && !TracerPoint(out _)) Destroy(tracerOrb);
            if (glowRenderer)
            {
                int want = Class != WeaponClass.Katana ? -2 : Sheathed ? -1 : Spirit.Level;
                if (want != shownGlow)
                {
                    shownGlow = want;
                    glowRenderer.enabled = want >= 1;
                    if (want >= 1) glowRenderer.sharedMaterial = WorldKit.Glow(SpiritColor(want), 2.5f);
                }
            }
        }

        // ---------------- the arrow in the hand ----------------
        // Claude, 2027-01-01 (Sir: check every detail of the bow): the arrow leaves the string the moment it is loosed, and the
        // next one is there only once the string hand has reached the quiver (or is back at the string, for a quick follow-up).
        bool handEmpty; float emptySince; Renderer nockedR; Vector3 quiverTop; bool quiverKnown;
        Vector3 arrowMid; float arrowSeen = -9;
        /// <summary>True from the loose until the next arrow is out of the quiver.</summary>
        public bool StringHandEmpty => handEmpty;

        void Loosed() { handEmpty = true; emptySince = Time.time; if (nockedR) nockedR.enabled = false; }

        void UpdateNockedArrow()
        {
            if (!nocked || Class != WeaponClass.Bow) return;
            if (!nockedR) nockedR = nocked.GetComponent<Renderer>();
            if (!nockedR) return;
            if (!quiverKnown && quiver)
            {
                var mf = quiver.GetComponent<MeshFilter>(); quiverKnown = true;
                if (mf && mf.sharedMesh)
                {
                    var b = mf.sharedMesh.bounds; var z = b.size; int L = z.x >= z.y && z.x >= z.z ? 0 : z.y >= z.z ? 1 : 2;
                    Vector3 lo = b.center, hi = b.center; lo[L] = b.min[L]; hi[L] = b.max[L];
                    quiverTop = quiver.TransformPoint(lo).y > quiver.TransformPoint(hi).y ? lo : hi;
                }
            }
            if (handEmpty && H.Hand)
            {
                float t = Time.time - emptySince; var hand = H.Hand.position; var bowHand = pieces.Length > 0 && pieces[0] != null ? pieces[0].hand : null;
                bool atQuiver = quiver && Vector3.Distance(hand, quiver.TransformPoint(quiverTop)) < .2f;
                bool atString = t > .15f && bowHand && Vector3.Distance(hand, bowHand.position) < .34f;
                if (atQuiver || atString || t > 1.5f) handEmpty = false;
            }
            nockedR.enabled = !Sheathed && !handEmpty;
            if (nockedR.enabled && WeaponSkin.ArrowPoints(nocked, H.Hand, out var nock, out var tip)) { arrowMid = (nock + tip) * .5f - H.transform.position; arrowSeen = Time.time; }
        }

        // ---------------- the chest carries the bow to the target ----------------
        float aimPitchVel, aimYawVel;
        /// <summary>Claude, 2027-01-01: the drawn arrow points where it will fly: the spine turns the whole upper body up, down and
        /// aside to the target while the bow is drawn or aimed and for the follow-through after the loose.</summary>
        void AimBody()
        {
            bool after = Time.time - lastShotAt < .32f;
            bool shooting = Current != null && Current.shot != null && !Current.shot.arc && (H.Attack.Phase == AttackPhase.Windup || after);
            float pitch = 0, yaw = 0; bool on = Class == WeaponClass.Bow && !Sheathed && !H.Dodging && !H.Dead && !Downed && (Drawing || Aiming || shooting);
            if (on)
            {
                var from = chest ? chest.position + Vector3.up * .12f : H.transform.position + Vector3.up * 1.35f;
                var to = Quaternion.Inverse(H.transform.rotation) * ((after && shooting ? LastAimPoint : ShotTarget(from, out _)) - from);
                if (to.z > .3f) { pitch = Mathf.Clamp(-Mathf.Atan2(to.y, new Vector2(to.x, to.z).magnitude) * Mathf.Rad2Deg, -42, 34); yaw = Mathf.Clamp(Mathf.Atan2(to.x, to.z) * Mathf.Rad2Deg, -38, 38); }
            }
            float ease = on ? .07f : .16f;
            H.AimPitch = Mathf.SmoothDamp(H.AimPitch, pitch, ref aimPitchVel, ease); H.AimYaw = Mathf.SmoothDamp(H.AimYaw, yaw, ref aimYawVel, ease);
        }

        // ---------------- bow ----------------
        void HandleBow(Vector3 dir, float now)
        {
            // RB / Left Ctrl: aim over the shoulder (draws the bow if sheathed).
            bool wantAim = InputRouter.Held(GameAction.Guard) && !H.Hurt && !Locked;
            if (wantAim && Sheathed && !H.Attack.Running) Draw();
            SetAim(wantAim && !Sheathed);
            if (Aiming && !Drawing && !H.Attack.Running && !H.Dodging && !H.Anim.Current.Contains("Bow_Aim_")) H.Anim.Play("Bow_Draw", false, 1.6f, false, .1f);
            // Standing still while drawing or aiming: the held draw, not the aiming walk running in place.
            if ((Aiming || Drawing) && H.Velocity.sqrMagnitude < .01f && H.Anim.Current.Contains("Bow_Aim_")) H.Anim.Play("Bow_Draw", false, 2.5f, true, .1f);
            if (Aiming) LastAimPoint = AimPoint(out _);
        }

        void SetAim(bool on)
        {
            if (on == Aiming) return;
            Aiming = on;
            if (S && S.CameraRig) S.CameraRig.Aiming = on;
            if (!on && !Drawing && !H.Attack.Running && !H.Dodging) H.Anim.Play("Idle", true, 1, false, .12f);
        }

        /// <summary>Bow routes: Y draws (released: a shot at the drawn level; quick follow-ups are a level higher), B right
        /// after a shot is the power shot and otherwise the arc shot, Y+B the Dragon Piercer.</summary>
        bool TryBowMove(Vector3 dir)
        {
            var cur = Current;
            if (cur != null && !HuntRoutes.CanChain(cur, H.Attack.Normalized)) return true;    // stays buffered
            var input = buffered;
            float now = Time.time;
            if (Sheathed && input != HuntInput.LightHeavy) { buffered = HuntInput.None; Draw(); nextShotLevel = 1; nextIsPower = false; Execute(Set.Move(Set.drawAttack) ?? Set.Move(Set.shot), dir); return true; }
            if (Sheathed) Draw();
            switch (input)
            {
                case HuntInput.Light: case HuntInput.ForwardLight:
                    buffered = HuntInput.None;
                    if (Drawing) return true;
                    if (!InputRouter.Held(GameAction.Attack)) { FireShot(Set.Move(Set.shot), bow.Ready(now), false, dir); return true; }
                    H.CancelActions();
                    bow.BeginDraw(now);
                    H.Anim.Play("Bow_Draw", false, H.Anim.Length("Bow_Draw") / Mathf.Max(.2f, Set.chargeTimes.Count > 0 ? Set.chargeTimes[Set.chargeTimes.Count - 1] : 1), true, .08f);
                    LastEvent = "drawing";
                    return true;
                case HuntInput.Heavy:
                    buffered = HuntInput.None;
                    bool afterShot = now - lastShotAt <= Set.chainShotWindow && Set.Move(Set.powerShot) != null;
                    if (afterShot) { bow.CancelDraw(); FireShot(Set.Move(Set.powerShot), bow.Ready(now), true, dir); }
                    else { bow.CancelDraw(); nextShotLevel = 1; nextIsPower = false; Execute(Set.Move(Set.arcShot), dir); }
                    return true;
                case HuntInput.LightHeavy:
                    buffered = HuntInput.None;
                    if (Drawing) return true;
                    nextShotLevel = 1; nextIsPower = false;
                    Execute(Set.Move(Set.dragonPiercer), dir);
                    return true;
            }
            return false;
        }

        void UpdateDraw(Vector3 dir, float now)
        {
            int level = bow.Held(now);
            if (level > ChargeLevel) { ChargeLevel = level; Pip(level); }
            // Claude, 2027-01-01: the held stick turns the archer; a flick with the dodge button is a step and keeps facing
            drawStick = dir.sqrMagnitude > .05f && !H.Dodging ? drawStick + Time.deltaTime : 0;
            if (!Aiming && drawStick > .12f && !KeepFacing) H.transform.rotation = Quaternion.Slerp(H.transform.rotation, Quaternion.LookRotation(dir), 1 - Mathf.Exp(-Time.deltaTime * 6));
            H.Stamina.Drain(Set.chargeStaminaPerSecond, Time.deltaTime);
            bool release = !InputRouter.Held(GameAction.Attack) || H.Stamina.Current <= 1;
            if (release && !H.Dodging) { int l = bow.Held(now); bow.CancelDraw(); ChargeLevel = 0; FireShot(Set.Move(Set.shot), l, false, dir); }
        }

        void FireShot(HuntMoveDef move, int level, bool power, Vector3 dir)
        {
            if (move == null) return;
            nextShotLevel = Mathf.Clamp(level, 1, Set.MaxLevel); nextIsPower = power;
            Execute(move, dir);
        }

        void Pip(int level)
        {
            Vector3 at = H.Hand ? H.Hand.position : H.transform.position + Vector3.up;
            WorldKit.Burst(at, level >= 3 ? new Color(1f, .45f, .15f) : level == 2 ? new Color(1f, .8f, .35f) : new Color(.9f, .9f, .8f), 6 + level * 4);
            WorldKit.Sound(H.transform.position, "chime", .12f + .08f * level);
            GamePad.Rumble(.1f * level, .2f * level, .08f);
        }

        /// <summary>Where the reticle points: the camera's centre ray against monsters and the world (60 m).</summary>
        Vector3 AimPoint(out MonsterActor monster)
        {
            monster = null;
            var cam = S.CameraRig.Camera.transform;
            var ray = new Ray(cam.position, cam.forward);
            float best = 60; Vector3 point = ray.origin + ray.direction * 60;
            if (Physics.Raycast(ray, out var w, 60, Layers.WorldMask, QueryTriggerInteraction.Ignore)) { best = w.distance; point = w.point; }
            if (Physics.SphereCast(ray, .2f, out var hb, best, Layers.HurtboxMask, QueryTriggerInteraction.Collide))
            {
                var box = hb.collider.GetComponent<Hurtbox>();
                if (box && box.Owner && box.Owner.Alive) { monster = box.Owner; point = hb.point; }
            }
            return point;
        }

        /// <summary>The shot's target point: the reticle when aiming, else the locked target's (or the nearest monster
        /// ahead's) aim point, else straight ahead.</summary>
        Vector3 ShotTarget(Vector3 origin, out MonsterActor target)
        {
            if (Current != null && Current.rend && Time.time < rendAimUntil) { target = rendTarget; return rendAim; }
            if (Aiming) return AimPoint(out target);
            target = H.LockTarget && H.LockTarget.Alive ? H.LockTarget : S.NearestMonster(H.transform.position, 30, H.transform.forward, 40);
            if (target) return target.AimPoint ? target.AimPoint.position : target.transform.position + Vector3.up;
            return origin + H.transform.forward * 30;
        }

        void OnShotLoosed(HuntMoveDef move)
        {
            if (!enabled || move.shot == null) return;
            var shot = move.shot;
            float now = Time.time;
            // Loosed from the bow hand (the left), where the nocked arrow rests.
            var bowHand = pieces.Length > 0 && pieces[0] != null && pieces[0].hand ? pieces[0].hand : H.Hand;
            Vector3 origin = (bowHand ? bowHand.position : H.transform.position + Vector3.up * 1.2f) + H.transform.forward * .3f;
            if (now - arrowSeen < .12f) origin = H.transform.position + arrowMid;      // the arrow that flies is the one that lay on the string
            Loosed();
            Vector3 aimAt = ShotTarget(origin, out var target);
            LastAimPoint = aimAt;
            if (shot.arc)
            {
                // Arc shot: arrows rise, then rain around the target (or 12 m ahead) after a delay.
                Vector3 center = target ? target.transform.position : Aiming ? aimAt : H.transform.position + H.transform.forward * 12;
                center.y = S.GroundHeight(center);
                for (int i = 0; i < 3; i++)
                {
                    var up = Quaternion.AngleAxis(-70 + i * 4, H.transform.right) * H.transform.forward;
                    ArrowShot.Fire(S, H, arrowTemplate, new ShotDef { speed = 30, range = 10 }, Hit(move, 0, 0, 0), origin, up);   // the volley rising (no damage)
                }
                foreach (var (x, z) in ShotPattern.Rain(shot.arrows, shot.arcRadius))
                {
                    var land = center + new Vector3(x, 0, z);
                    ArrowShot.Fire(S, H, arrowTemplate, shot, Hit(move, move.damageMultiplier, move.poiseMultiplier, move.koDamage), land + Vector3.up * 14, Vector3.down, shot.arcDelay);
                }
                LastShotLevel = 0; LastShotArrows = shot.arrows;
                bow?.Reset();
                return;
            }
            int level = nextShotLevel;
            int arrows = shot.arrows; float spread = shot.spread, mv = move.damageMultiplier, poise = move.poiseMultiplier;
            if (shot.usesChargeLevel)
            {
                var l = Set.Level(level);
                arrows = l.arrows + shot.bonusArrows; spread = (l.spread > 0 ? l.spread : 4) * shot.spreadScale; mv *= l.motionValue; poise *= l.poise;
            }
            Vector3 dir = (aimAt - origin).normalized;
            foreach (float yaw in ShotPattern.Fan(arrows, spread))
                ArrowShot.Fire(S, H, arrowTemplate, shot, Hit(move, mv, poise, move.koDamage), origin, Quaternion.AngleAxis(yaw, Vector3.up) * dir);
            LastShotLevel = shot.usesChargeLevel ? level : 0; LastShotArrows = arrows;
            if (shot.pierce) { bow?.Reset(); GamePad.Rumble(.6f, .8f, .3f); S.CameraRig.Shake(move.shake); }
            else if (nextIsPower) bow.PowerShot(level, now);
            else bow?.Fired(level, now);
            lastShotAt = now;
            nextIsPower = false;
            WorldKit.Sound(origin, "swish", .2f);
        }

        /// <summary>The per-arrow hit: the move's timing and stun with this arrow's motion value and poise.</summary>
        static HuntMoveDef Hit(HuntMoveDef move, float mv, float poise, float ko)
        {
            var c = move.Clone(); c.damageMultiplier = mv; c.poiseMultiplier = poise; c.koDamage = ko; return c;
        }

        // ---------------- guard ----------------
        /// <summary>Called before damage: a raised shield (or a guard-point move's windup) facing the blow stops it.
        /// The lance's counter stance stops it and answers with a Retribution Thrust.</summary>
        public bool TryGuard(MonsterAttackDef attack, Vector3 from)
        {
            var cur = Current;
            bool guardPoint = cur != null && cur.guardPoint && (H.Attack.Phase == AttackPhase.Windup || cur.guardPointActive && H.Attack.Phase == AttackPhase.Active);
            if (!Guarding && !guardPoint && !CounterStance) return false;
            var to = from - H.transform.position; to.y = 0;
            if (guardPoint && cur.spiritCounter)
            {
                // Iai Spirit Slash: a blow caught in the windup is parried; the slash lands and raises the spirit level.
                if (Vector3.Angle(H.transform.forward, to) > 100) return false;
                SpiritCounters++;
                Spirit?.LevelUp(Time.time); Spirit?.Fill(Time.time);
                levelledSwing = moveSerial;
                Vector3 at = H.transform.position + Vector3.up * 1.1f + H.transform.forward * .5f;
                WorldKit.Burst(at, new Color(.75f, .9f, 1f), 24);
                WorldKit.Sound(at, "chime", .45f);
                GamePad.Rumble(.5f, .9f, .15f);
                S.Hud?.Flash("Ember Draw counter! Ember level " + SpiritLevel);
                H.HitstopUntil = Time.time + .08f;
                LastEvent = "iai spirit counter";
                return true;
            }
            float angle = Vector3.Angle(H.transform.forward, to);
            Vector3 spark = H.transform.position + Vector3.up * 1.0f + H.transform.forward * .4f;
            if (CounterStance)
            {
                if (angle > Set.guardAngle) return false;
                CounterStance = false;
                Retributions++;
                WorldKit.Burst(spark, new Color(.6f, .9f, 1f), 22);
                WorldKit.Sound(spark, "chime", .4f);
                GamePad.Rumble(.6f, .9f, .15f);
                S.Hud?.Flash("Counter! Retribution Thrust");
                H.HitstopUntil = Time.time + .08f;
                var dir = to.sqrMagnitude > .01f ? to.normalized : H.transform.forward;
                Execute(Set.Move(Set.retribution), dir);
                LastEvent = "retribution";
                return true;
            }
            // A guard point (shield bash, guard thrust, guard dash) is perfect only when the blow meets it early in the
            // move, as a raised guard is only perfect just after it goes up.
            float since = guardPoint ? Time.time - moveStartedAt : Time.time - guardRaisedAt;
            var r = GuardMath.Resolve(Set, attack.damage, angle, since, H.Stamina.Current);
            if (!r.Blocked) return false;
            // Power clash: with the meter full, the next blow the raised shield meets locks hunter and monster together.
            if (Set.clash && ClashGauge.Ready && !guardPoint)
            {
                var foe = Attacker(attack);
                if (foe) { BeginClash(foe); return true; }
            }
            if (r.Perfect)
            {
                lastPerfectGuard = Time.time;
                if (Set.clash) ClashGauge.PerfectGuard();
                WorldKit.Burst(spark, new Color(.6f, .9f, 1f), 18);
                WorldKit.Sound(spark, "chime", .35f);
                GamePad.Rumble(.3f, .7f, .1f);
                S.Hud?.Flash(Set.clash ? (ClashGauge.Ready ? "Perfect guard! STANDOFF READY: guard the next blow" : "Perfect guard! Counter now  (standoff " + ClashGauge.Perfects + "/" + ClashGauge.Need + ")") : "Perfect guard! Counter now");
                H.HitstopUntil = Time.time + .06f;
                LastEvent = "perfect guard";
                return true;
            }
            H.Health = Mathf.Max(1, H.Health - r.Damage);
            H.Stamina.TrySpend(Mathf.Min(r.Stamina, H.Stamina.Current));
            var away = -to.normalized;
            H.Push(away * (r.Pushback / .25f) * 2, .25f);
            if (!guardPoint) { H.Anim.Play("Block_Hit", false, 1.4f, true, .04f); reactionUntil = blockStunUntil = Time.time + .25f; }
            WorldKit.Burst(spark, new Color(1f, .85f, .5f), 10);
            WorldKit.Sound(spark, "hit", .3f);
            GamePad.Rumble(.5f, .3f, .15f);
            LastEvent = guardPoint ? "guard point" : "guarded";
            LastGuardDamage = r.Damage;
            return true;
        }

        public float LastGuardDamage { get; private set; }

        // ---------------- reactions ----------------
        public void React(HitReaction reaction, Vector3 away, float seconds = 0)
        {
            LastReaction = reaction;
            EndClash();
            Charging = false; Guarding = false; CounterStance = false; IaiStance = false; foresightAt = -1; buffered = HuntInput.None;
            bow?.CancelDraw(); SetAim(false);
            H.CancelActions();
            float now = Time.time;
            switch (reaction)
            {
                case HitReaction.Knockdown:
                    { var c = Own("Hunt_Down"); H.Anim.Play(c ?? "Lie_Down", false, c != null ? 1 : 1.25f, true, .05f); }
                    H.Push(away * 5f, .35f);
                    downStart = now; downUntil = now + 1.25f;
                    H.HurtFor(1.25f);
                    GamePad.Rumble(1f, .6f, .35f);
                    LastEvent = "knocked down";
                    break;
                case HitReaction.Roar:
                    // Ears covered: rooted and unable to act for a moment, no damage.
                    { var c = Own("Hunt_Cower"); H.Anim.Play(c ?? "Block", false, c != null ? 1.3f / (seconds > 0 ? seconds : 1.1f) : 1.2f, true, .05f); }
                    reactionUntil = now + (seconds > 0 ? seconds : 1.1f); H.HurtFor(seconds > 0 ? seconds : 1.1f);
                    LastEvent = "covering ears (roar)";
                    break;
                case HitReaction.Knockback:
                    { var c = Own("Hunt_Reel"); H.Anim.Play(c ?? "Hit_B", false, c != null ? 1 : 1.2f, true, .05f); }
                    H.Push(away * 4f, .3f);
                    reactionUntil = now + .6f; H.HurtFor(.6f);
                    LastEvent = "knocked back";
                    break;
                default:
                    { var c = Own("Hunt_Flinch"); H.Anim.Play(c ?? "Hit_A", false, c != null ? 1 : 1.3f, true, .04f); }
                    H.Push(away * 2.5f, .2f);
                    reactionUntil = now + .38f; H.HurtFor(.42f);
                    LastEvent = "flinched";
                    break;
            }
        }

        void LateUpdate()
        {
            AimBody();
            H.ApplyLean();                 // Claude, 2026-12-09: the body's lean first, then the blade is kept off the ground
            KeepBladeOffGround();
            UpdateNockedArrow();
            // Getting up after a knockdown that was not rolled out of: invulnerable while standing up.
            if (downUntil > 0 && Time.time >= downUntil && !H.Dead && !H.Dodging)
            {
                downUntil = 0;
                { var c = Own("Hunt_GetUp"); H.Anim.Play(c ?? "Lie_StandUp", false, c != null ? 1.35f : 1.3f, true, .05f); }
                getUpUntil = Time.time + .75f;
                H.InvulnerableFor(.75f);
                LastEvent = "getting up";
            }
        }

        // ---------------- the blade stays out of the ground ----------------
        // The stock two-handed chop ends with the sword pointing down in front of the feet; the katana is longer, so its
        // tip went into the floor (Claude Eyes: up to 0.27 m below the soles at 80 % scale). After the pose, a drawn
        // katana is tilted up about the grip just enough that its tip stays on the ground's surface.
        Vector3 bladeA, bladeB; bool bladeAxisKnown;
        Vector3 preLocalPos, postLocalPos; Quaternion preLocalRot, postLocalRot; bool corrected;
        /// <summary>Height of the drawn katana's tip over the ground (after the correction); +inf when not drawn.</summary>
        public float BladeTipClearance { get; private set; } = float.PositiveInfinity;
        public int BladeLifts { get; private set; }

        public void KeepBladeOffGround()
        {
            BladeTipClearance = float.PositiveInfinity;
            if (Set == null || Set.Class != WeaponClass.Katana || pieces.Length == 0 || Sheathed) { corrected = false; return; }
            var t = pieces[0].t; var grip = H.Hand;
            if (!t || !grip) return;
            // Undo last frame's lift unless the animation has already rewritten the transform.
            if (corrected && t.localPosition == postLocalPos && t.localRotation == postLocalRot) { t.localPosition = preLocalPos; t.localRotation = preLocalRot; }
            corrected = false;
            if (!bladeAxisKnown)
            {
                var mf = t.GetComponent<MeshFilter>(); if (!mf || !mf.sharedMesh) return;
                var bb = mf.sharedMesh.bounds;
                var axis = bb.size.x > bb.size.y && bb.size.x > bb.size.z ? Vector3.right * bb.extents.x : bb.size.y > bb.size.z ? Vector3.up * bb.extents.y : Vector3.forward * bb.extents.z;
                bladeA = bb.center - axis; bladeB = bb.center + axis; bladeAxisKnown = true;
            }
            Vector3 pivot = grip.position, a = t.TransformPoint(bladeA), b = t.TransformPoint(bladeB);
            Vector3 tip = Vector3.Distance(a, pivot) > Vector3.Distance(b, pivot) ? a : b;
            float ground = Mathf.Max(H.transform.position.y, S.GroundHeight(tip)) + .02f;
            BladeTipClearance = tip.y - ground;
            if (tip.y >= ground) return;
            Vector3 d = tip - pivot; float len = d.magnitude;
            Vector3 flat = new Vector3(d.x, 0, d.z);
            if (len < 1e-3f || flat.sqrMagnitude < 1e-6f) return;
            float y = Mathf.Min(ground - pivot.y, len * .98f);
            Vector3 want = flat.normalized * Mathf.Sqrt(Mathf.Max(0, len * len - y * y)) + Vector3.up * y;
            var lift = Quaternion.FromToRotation(d, want);
            preLocalPos = t.localPosition; preLocalRot = t.localRotation;
            t.SetPositionAndRotation(pivot + lift * (t.position - pivot), lift * t.rotation);
            postLocalPos = t.localPosition; postLocalRot = t.localRotation; corrected = true;
            BladeTipClearance = pivot.y + want.y - ground;
            BladeLifts++;
        }

        // ---------------- hits dealt ----------------
        void OnBladeHit(MonsterActor monster, HitInfo hit)
        {
            if (!enabled) return;
            if (H.ReportingRangedHit) { monster.HitstopUntil = Time.time + .02f; GamePad.Rumble(.08f, .15f, .06f); return; }   // arrows: no freeze on the archer
            var move = Current;
            if (Spirit != null && move != null)
            {
                float now = Time.time;
                if (move.spiritCost <= 0) Spirit.Hit(now, Set.spiritPerHit * (move.rehit > 0 ? .5f : 1));
                if (move.spiritLevelUp && levelledSwing != moveSerial)
                {
                    levelledSwing = moveSerial; Spirit.LevelUp(now);
                    S.Hud?.Flash("Ember level " + Spirit.Level);
                    WorldKit.Burst(H.BladeTip, SpiritColor(Spirit.Level), 24);
                }
                if (move.iaiBuff > 0 && buffedSwing != moveSerial) { buffedSwing = moveSerial; Spirit.Iai(now, move.iaiBuff); S.Hud?.Flash("Sheath Draw: the ember gauge fills"); }
            }
            float stop = move != null ? move.hitstop : .04f;
            if (monster.LastHitZone >= 1.3f || hit.WeakPoint) stop *= 1.25f;
            // Claude, 2026-12-09: the finishing blow lands hardest: a longer freeze, a bigger shake, and the body is thrown.
            bool finisher = !monster.Alive;
            if (finisher) { stop = Mathf.Max(stop * 1.6f, .12f); monster.Fling(H.transform.position, move != null && move.hitstop >= .08f ? 1.25f : 1f); Finishers++; }
            H.HitstopUntil = Time.time + stop;
            monster.HitstopUntil = Time.time + stop;
            LastHitstop = stop;
            S.CameraRig.Shake(finisher ? .4f : move != null ? move.shake : .12f);
            float rumble = move != null ? move.rumble : .2f;
            GamePad.Rumble(rumble * .7f, rumble, stop + .08f);
        }

        // ---------------- Hunter's Sight and Rend (wounds) ----------------
        /// <summary>LT / Q: sheathed it casts the spell at once; drawn, a tap casts it and holding it is Hunter's Sight.
        /// Left Alt is Hunter's Sight alone.</summary>
        void HandleSight(float now)
        {
            bool canCast = !Locked && !H.Attack.Running && !Drawing;
            if (InputRouter.Down(GameAction.Spell))
            {
                if (Sheathed) { if (canCast) H.TryCast(); }
                else spellHeldAt = now;
            }
            if (spellHeldAt >= 0 && !InputRouter.Held(GameAction.Spell))
            {
                if (now - spellHeldAt < SightHold && !Sight && canCast) H.TryCast();
                spellHeldAt = -1;
            }
            bool want = !Sheathed && !H.Dead && (InputRouter.Held(GameAction.Sight) || spellHeldAt >= 0 && now - spellHeldAt >= SightHold);
            SetSight(want);
            SightState = (Sheathed ? "sheathed" : "drawn") + ", LT " + (InputRouter.Held(GameAction.Spell) ? "held" : "up") + (spellHeldAt >= 0 ? " " + (now - spellHeldAt).ToString("0.00") + " s" : " (no press seen)");
        }

        void SetSight(bool on)
        {
            if (on == Sight) return;
            Sight = on;
            if (S && S.CameraRig) S.CameraRig.Sight = on;
            if (on) LastEvent = "hunter's sight";
        }

        /// <summary>The Rend strike: aimed at the open wound nearest the centre of the view on the target (the locked
        /// monster, else the nearest one ahead of the camera), closing up to the move's leap toward it. A Rend with no
        /// wound to reach is a plain heavy blow.</summary>
        bool TryRend(Vector3 dir, float now)
        {
            var move = Set.Move(Set.rend);
            if (move == null) return true;
            if (H.Dodging || H.Hurt || Downed || now < reactionUntil || now < getUpUntil || now < recoverUntil) return false;
            var cur = Current;
            if (cur != null && !HuntRoutes.CanRollCancel(cur, H.Attack.Normalized) && !HuntRoutes.CanChain(cur, H.Attack.Normalized)) return false;
            Charging = CounterStance = IaiStance = Guarding = false;
            if (Drawing) { bow.CancelDraw(); ChargeLevel = 0; }
            if (Sheathed) Draw();
            var cam = S.CameraRig.Camera.transform;
            Vector3 camFwd = Flat(cam.forward).normalized;
            float range = move.shot != null ? 30 : 10;
            var target = H.LockTarget && H.LockTarget.Alive ? H.LockTarget : S.NearestMonster(H.transform.position, range, camFwd, 80) ?? S.NearestMonster(H.transform.position, range, H.transform.forward, 100);
            bool onWound = false;
            Vector3 aimAt = target ? target.AimPoint.position : H.transform.position + camFwd * 3 + Vector3.up;
            if (target && target.Wounds)
            {
                float best = float.MaxValue;
                foreach (var (box, at) in target.Wounds.OpenWounds())
                {
                    float score = Vector3.Angle(cam.forward, at - cam.position) + Vector3.Distance(H.transform.position, at) * 2;
                    if (score < best) { best = score; aimAt = at; onWound = true; }
                }
            }
            H.CancelActions();
            var to = aimAt - H.transform.position; to.y = 0;
            if (move.shot == null && move.rendLeap > 0 && to.sqrMagnitude > .01f)
            {
                // The swing reaches about 1.3 m: close the rest, up to the leap, during the windup.
                float d = Mathf.Clamp(to.magnitude - 1.3f, 0, move.rendLeap);
                if (d > .05f) H.Push(to.normalized * (2 * d / Mathf.Max(.1f, move.windup)), move.windup);
            }
            rendAim = aimAt; rendTarget = target; rendAimUntil = now + move.Total + .2f;
            Execute(move, to.sqrMagnitude > .01f ? to.normalized : H.transform.forward);
            Rends++;
            WorldKit.Burst(H.transform.position + Vector3.up * 1.1f, new Color(1f, .3f, .12f), 10);
            LastEvent = "rend" + (onWound ? " (at a wound)" : " (no wound)");
            return true;
        }

        /// <summary>A Rend tore a wound on <paramref name="m"/>: Resolve rises, the katana's gauge fills by half.</summary>
        public void WoundTorn(MonsterActor m, int tornInFight, bool unravelled)
        {
            float now = Time.time;
            Resolve.Add(now); WoundsTorn++;
            Spirit?.Hit(now, 50);
            GamePad.Rumble(.7f, 1f, .2f);
            H.HitstopUntil = Mathf.Max(H.HitstopUntil, now + .1f);
            S.Hud?.Flash("Wound torn! Resolve " + Resolve.Stacks(now) + (unravelled ? "  UNRAVELLED" : ""));
            LastEvent = "wound torn" + (unravelled ? " (unravelled)" : "");
        }

        // ---------------- power clash (sword and shield, lance) ----------------
        /// <summary>The monster whose blow this is (the one swinging it, close by).</summary>
        MonsterActor Attacker(MonsterAttackDef attack)
        {
            MonsterActor best = null; float bestD = 9;
            foreach (var m in S.Monsters)
            {
                if (!m || !m.Alive || m.Brain.CurrentAttack != attack) continue;
                float d = Vector3.Distance(m.transform.position, H.transform.position);
                if (d < bestD) { bestD = d; best = m; }
            }
            return best;
        }

        void BeginClash(MonsterActor m)
        {
            float now = Time.time;
            Clash = new ClashBout(ClashGauge.Begin()); clashMonster = m;
            Guarding = false; buffered = HuntInput.None; pendingLight = pendingHeavy = -1;
            H.CancelActions();
            var to = m.transform.position - H.transform.position; to.y = 0;
            if (to.sqrMagnitude > .01f) H.transform.rotation = Quaternion.LookRotation(to);
            H.Anim.Play(ClashClip, true, 1, true, .16f);
            H.InvulnerableFor(ClashBout.Time + .3f);
            m.HitstopUntil = now + ClashBout.Time + .2f;
            Vector3 at = H.transform.position + Vector3.up * 1.1f + H.transform.forward * .7f;
            WorldKit.Burst(at, new Color(1f, .85f, .4f), 30);
            WorldKit.Sound(at, "hit", .6f);
            S.CameraRig.Shake(.35f);
            GamePad.Rumble(.8f, 1f, .25f);
            S.Hud?.Flash("STANDOFF! Mash Y  0/" + Clash.Target);
            LastEvent = "standoff";
        }

        void UpdateClash(float now)
        {
            var m = clashMonster;
            if (!m || !m.Alive) { EndClash(); return; }
            m.HitstopUntil = Mathf.Max(m.HitstopUntil, now + .1f);
            if (InputRouter.Down(GameAction.Attack) && Clash.Press() != ClashBout.State.Lost)
            {
                Vector3 at = H.transform.position + Vector3.up * 1.1f + H.transform.forward * .7f;
                WorldKit.Burst(at, new Color(1f, .8f, .35f), 6 + Clash.Presses);
                S.CameraRig.Shake(.08f);
                GamePad.Rumble(.3f, .5f, .06f);
                S.Hud?.Flash("STANDOFF! Mash Y  " + Clash.Presses + "/" + Clash.Target);
            }
            var state = Clash.Result == ClashBout.State.Running ? Clash.Tick(Time.deltaTime) : Clash.Result;
            if (state == ClashBout.State.Running) return;
            var away = H.transform.position - m.transform.position; away.y = 0;
            EndClash();
            if (state == ClashBout.State.Won)
            {
                ClashesWon++;
                m.Brain.Topple(3f);
                S.Hud?.Notify("Standoff won! " + m.DisplayName + " is thrown down!", NoticeKind.Reward);
                Execute(Set.Move(Set.clashFinisher), -away.normalized);
                LastEvent = "clash won";
            }
            else
            {
                ClashesLost++;
                React(HitReaction.Knockback, away.normalized);
                H.InvulnerableFor(.7f);
                LastEvent = "clash lost";
            }
        }

        void EndClash()
        {
            if (Clash == null) return;
            Clash = null;
            if (clashMonster) clashMonster.HitstopUntil = 0;
            clashMonster = null;
        }

        // ---------------- bow: Thorn Tracer ----------------
        public void PlantTracer(MonsterActor m, Hurtbox box, Vector3 at)
        {
            if (!m || !box) return;
            Tracer.Plant(Time.time); TracersPlanted++;
            tracerMonster = m; tracerBox = box; tracerLocal = box.transform.InverseTransformPoint(at);
            if (tracerOrb) Destroy(tracerOrb);
            tracerOrb = WorldKit.Orb("Seeker Thorn", at, .07f, WorldKit.Glow(new Color(.55f, 1f, .45f), 4), box.transform);
            tracerOrb.layer = 2;
            float k = Mathf.Max(1e-4f, box.transform.lossyScale.x);
            tracerOrb.transform.localScale = Vector3.one * .16f / k;
            S.Hud?.Flash("Seeker Thorn set: your arrows follow it (" + TracerMark.Needed + " to burst)");
            LastEvent = "thorn tracer set";
        }

        public void TracerArrowLanded(MonsterActor m, Hurtbox box)
        {
            if (!m || m != tracerMonster || !Tracer.Active(Time.time)) return;
            if (!Tracer.ArrowLanded(Time.time)) return;
            Vector3 at = tracerBox ? tracerBox.transform.TransformPoint(tracerLocal) : m.AimPoint.position;
            var burst = new AttackDef { id = "tracer_burst", damageMultiplier = TracerMark.BurstMotionValue, poiseMultiplier = 2 };
            var w = H.CurrentWeapon;
            if (m.Alive) m.ReceiveHit(tracerBox, at, (part, broken) => DamageMath.PlayerHit(w, burst, H.Stats, m.Def, part, broken, false));
            WorldKit.Burst(at, new Color(.55f, 1f, .45f), 30);
            WorldKit.Sound(at, "hit", .5f);
            S.CameraRig.Shake(.25f);
            if (tracerOrb) Destroy(tracerOrb);
            S.Hud?.Flash("Seeker Thorn bursts!");
            LastEvent = "tracer burst";
        }

        /// <summary>Where the planted tracer is, while it stands in a living monster.</summary>
        public bool TracerPoint(out Vector3 at)
        {
            at = default;
            if (!Tracer.Active(Time.time) || !tracerMonster || !tracerMonster.Alive || !tracerBox) return false;
            at = tracerBox.transform.TransformPoint(tracerLocal);
            return true;
        }

        // ---------------- items ----------------
        void HandleItems()
        {
            var bar = S.Core.State.player.hotbar;
            int count = bar.Count;
            if (count == 0) return;
            if (InputRouter.Down(GameAction.ItemNext)) { SelectedItem = Next(bar, SelectedItem, 1); ShowItem(bar); }
            if (InputRouter.Down(GameAction.ItemPrev)) { SelectedItem = Next(bar, SelectedItem, -1); ShowItem(bar); }
            bool locked = Locked || H.Attack.Running || H.Dodging || Guarding || Drawing;
            if (InputRouter.Down(GameAction.UseItem) && !locked) H.UseHotbar(SelectedItem);
            for (int i = 0; i < 4; i++) if (InputRouter.Down(GameAction.Hotbar1 + i) && !locked) H.UseHotbar(i);
        }

        static int Next(List<string> bar, int from, int step)
        {
            for (int k = 1; k <= bar.Count; k++)
            {
                int i = ((from + step * k) % bar.Count + bar.Count) % bar.Count;
                if (!string.IsNullOrEmpty(bar[i])) return i;
            }
            return from;
        }

        void ShowItem(List<string> bar)
        {
            var id = bar[SelectedItem];
            if (string.IsNullOrEmpty(id)) return;
            int have = S.Core.Inventory.Count(id);
            S.Hud?.Flash(S.Core.Db.Item(id).name + "  x" + have);
        }

        // ---------------- draw / sheathe (weapons move between the hands and the back) ----------------
        void Draw() { sheatheDoneAt = -1; SetSheathed(false); }

        void BeginSheathe()
        {
            Guarding = false;
            sheatheDoneAt = Time.time + Set.sheatheTime;
            LastEvent = "sheathing";
        }

        public void SetSheathed(bool on)
        {
            Sheathed = on;
            SetStance(!on);
            foreach (var p in pieces)
            {
                if (p == null || !p.t || p.onBackAlways || !p.hand || !chest) continue;
                if (on) { p.t.SetParent(chest, false); p.t.localPosition = p.backPos; p.t.localRotation = p.backRot; }
                else { p.t.SetParent(p.hand, false); p.t.localPosition = p.handPos; p.t.localRotation = p.handRot; }
            }
        }

        /// <summary>Claude, 2027-01-01. Weapon out: the hunter stands ready with it (each weapon's own stance instead of the
        /// plain idle, the lance's guard behind its tall shield); away: the plain idle again.</summary>
        void SetStance(bool drawn)
        {
            var stances = H.Anim.Stances; stances.Clear();
            if (H.Anim.Carry) H.Anim.Carry.HoldReady(null);
            if (!drawn || Set == null) return;
            void Use(string clip, string stance) { if (H.Anim.Packed(H.Anim.State(stance)?.name)) stances[clip] = stance; }
            Use("Idle", Class == WeaponClass.Katana ? "2H_Melee_Idle" : Class == WeaponClass.Lance ? "Lance_Idle" : Class == WeaponClass.Bow ? "Bow_Idle" : "Idle_Combat");
            if (Class == WeaponClass.Lance) { Use("Blocking", "Lance_Guard"); Use("Block_Hit", "Lance_Block_Hit"); }
            // on the move the arms keep hold of the weapon too
            if (H.Anim.Carry && stances.TryGetValue("Idle", out var ready))
            {
                float r = Class == WeaponClass.Bow ? .35f : Class == WeaponClass.Lance ? .85f : .75f, l = Class == WeaponClass.Lance ? .8f : .65f;
                H.Anim.Carry.HoldReady(ready, r, l);
            }
        }
        /// <summary>The guard made for the game goes straight up (the pose is carried); the stock raise only on older bodies.</summary>
        /// <summary>Claude, 2027-01-01: struck, knocked down, rolling and dashing have a clip for each weapon, as the arms hold
        /// each one differently (combat_clips.py REACT): _S _K _L _B, _N with nothing drawn. Null on a body without them.</summary>
        string Own(string clip)
        {
            string w = Sheathed ? "_N" : Class == WeaponClass.Katana ? "_K" : Class == WeaponClass.Lance ? "_L" : Class == WeaponClass.Bow ? "_B" : "_S";
            var st = H.Anim.State(clip + w); return st != null && H.Anim.Packed(st.name) ? clip + w : null;
        }
        public string ClashClip => Own("Hunt_Clash") ?? (H.Anim.Has("Hunt_Clash") ? "Hunt_Clash" : "Blocking");
        /// <summary>The run with this weapon in hand: the lance has its own (nothing else swings across its shield).</summary>
        public string RunClip(string stock, bool sprint) => Sheathed ? stock : Own(sprint ? "Hunt_Dart" : "Hunt_Run") ?? stock;
        public string DeathClip => Own("Hunt_Death") ?? "Death_A";
        /// <summary>Seconds into the roll's and the dash's clip at which both feet are down again.</summary>
        const float RollUp = .43f, DashDown = .3f;
        bool OwnGuard => H.Anim.Packed(H.Anim.State(Class == WeaponClass.Lance ? "Lance_Guard" : "Blocking")?.name);

        static Vector3 Flat(Vector3 v) { v.y = 0; return v; }

        /// <summary>Works out once where a long weapon sits on the back, relative to the chest bone. Sword: blade down
        /// behind the right shoulder (tilt -28). Lance: point up across the back (tilt 152 from down), the grip low so
        /// the long shaft clears the ground. Bow: across the middle of the back, over the quiver (gripped by the left
        /// hand). Katana: hilt over the right shoulder, the blade slanting down across the back.</summary>
        Piece Long(Transform w, float tilt, float back, float gripUp, float gripRight, Transform grip = null)
        {
            var p = new Piece { t = w };
            if (!w || !chest) return p;
            p.hand = w.parent; p.handPos = w.localPosition; p.handRot = w.localRotation;
            var sm = w.GetComponent<MeshFilter>() ? w.GetComponent<MeshFilter>().sharedMesh : null;
            if (!sm) return p;
            Vector3 fwd = H.transform.forward, right = H.transform.right, up = Vector3.up;
            var b = sm.bounds;
            Vector3 axis = b.size.x > b.size.y && b.size.x > b.size.z ? Vector3.right * b.extents.x : b.size.y > b.size.z ? Vector3.up * b.extents.y : Vector3.forward * b.extents.z;
            if (!grip) grip = H.Hand;
            Vector3 gripLocal = grip ? w.InverseTransformPoint(grip.position) : b.center - axis;
            Vector3 tipLocal = Vector3.Distance(b.center + axis, gripLocal) > Vector3.Distance(b.center - axis, gripLocal) ? b.center + axis : b.center - axis;
            Vector3 tipDir = (w.TransformPoint(tipLocal) - w.TransformPoint(gripLocal)).normalized;
            Vector3 want = Quaternion.AngleAxis(tilt, fwd) * -up;
            Quaternion rot = Quaternion.FromToRotation(tipDir, want) * w.rotation;
            Vector3 gripTarget = chest.position + fwd * back + up * gripUp + right * gripRight;
            Vector3 pos = gripTarget - rot * Vector3.Scale(gripLocal, w.lossyScale);
            p.backRot = Quaternion.Inverse(chest.rotation) * rot;
            p.backPos = chest.InverseTransformPoint(pos);
            return p;
        }

        /// <summary>A shield lies flat on the back, outer face out.</summary>
        Piece Flat(Transform shield)
        {
            var p = new Piece { t = shield };
            if (!shield || !chest) return p;
            p.hand = shield.parent; p.handPos = shield.localPosition; p.handRot = shield.localRotation;
            var shm = shield.GetComponent<MeshFilter>() ? shield.GetComponent<MeshFilter>().sharedMesh : null;
            if (!shm) return p;
            Vector3 fwd = H.transform.forward, up = Vector3.up;
            var b = shm.bounds;
            Vector3 normalLocal = b.size.x < b.size.y && b.size.x < b.size.z ? Vector3.right : b.size.y < b.size.z ? Vector3.up : Vector3.forward;
            Vector3 n = shield.rotation * normalLocal;
            if (Vector3.Dot(n, shield.TransformPoint(b.center) - chest.position) < 0) n = -n;   // outer face
            Quaternion rot = Quaternion.FromToRotation(n, -fwd) * shield.rotation;
            Vector3 centerTarget = chest.position - fwd * .24f + up * .02f;
            Vector3 pos = centerTarget - rot * Vector3.Scale(b.center, shield.lossyScale);
            p.backRot = Quaternion.Inverse(chest.rotation) * rot;
            p.backPos = chest.InverseTransformPoint(pos);
            return p;
        }
    }
}
