using System.Collections.Generic;
using System.Linq;
using FH.Core;
using UnityEngine;

namespace FH.Game
{
    /// <summary>The player hunter. Movement, committed attacks on a deterministic timeline, blade hit volumes,
    /// stamina, dodge invulnerability, spells, items, hurt and death.</summary>
    public class HunterController : MonoBehaviour, IConsumer
    {
        public Transform Visual;
        public AnimationDriver Anim { get; private set; }
        public CharacterController Body { get; private set; }
        public float Health, Magic;
        public StaminaPool Stamina { get; private set; }
        public StatSheet Stats { get; private set; } = new StatSheet();
        public readonly AttackTimeline Attack = new AttackTimeline();
        public MonsterActor LockTarget;
        public bool Dead { get; private set; }
        public bool Ready { get; private set; }
        public Vector3 BladeBase { get; private set; }
        public Vector3 BladeTip { get; private set; }
        public int SwingsLanded { get; private set; }
        /// <summary>Recent registered hits as (swing id, monster key), for verifying once-per-swing.</summary>
        public readonly List<(int swing, string monster)> HitLog = new List<(int, string)>();
        public string SelectedSpell = "ember_bolt";
        public float SpellReadyAt { get; private set; }
        public bool Dodging => Time.time < dodgeUntil;
        public bool Invulnerable => Time.time >= invulnFrom && Time.time < invulnUntil;
        public float LastDodgeEvade { get; private set; } = -99;
        /// <summary>When the hunter last used an item (a potion): bosses punish it.</summary>
        public float LastItemAt { get; private set; } = -99;
        /// <summary>Perfect evades (a blow met at the very start of an evasion): stamina back and a moment of slow motion.</summary>
        public int PerfectEvades { get; private set; }
        public float LastPerfectEvade { get; private set; } = -99;
        float evadeStartAt = -99;
        public Vector3 Velocity { get; private set; }
        /// <summary>Monster Hunter-style moveset (Proving Grounds until integrated). Null or disabled: classic combat.</summary>
        public HuntFighter Hunt;
        public bool HuntStyle => Hunt && Hunt.enabled;
        public float HitstopUntil;
        /// <summary>Riding the Briarhound: the hunter sits on its saddle bone and the hound takes the movement input.</summary>
        public HoundCompanion Mount { get; private set; }
        public bool Riding => Mount;
        Transform rideParent;
        float rideHipsHeight;
        /// <summary>Raised when the blade (or an arrow) registers a hit: (monster, damage dealt).</summary>
        public event System.Action<MonsterActor, HitInfo> BladeHit;
        /// <summary>A ranged hunt move reached its active window: the weapon layer looses its arrows.</summary>
        public event System.Action<HuntMoveDef> ShotLoosed;
        /// <summary>True while the hit being reported came from an arrow (no hitstop on the archer).</summary>
        public bool ReportingRangedHit { get; private set; }

        GameSession session;
        Transform hand, footL, footR, toeL, toeR, sword, blade;
        Vector3 swordLocalA, swordLocalB;
        float rehitClock;
        WeaponDef weapon;
        int comboIndex;
        bool attackBuffered;
        float bufferExpires, dodgeUntil, invulnFrom, invulnUntil, lockUntil, hurtUntil, castAt = -1, deathAt = -1, vertical, stepClock;
        Vector3 dodgeDir, prevTip;
        float dodgeSpeed = 7.2f;
        bool prevTipValid;
        readonly SwingHits swingHits = new SwingHits();
        float walkNatural, runNatural;
        public float WalkSpeed { get; private set; } = 2.9f;
        public float RunSpeed { get; private set; } = 5.3f;
        /// <summary>Hunt combat (Monster Hunter pace): full stick jogs, RT sprints; light stick walks.</summary>
        public const float JogSpeed = 3.6f, SprintSpeed = 5.2f;
        float huntWalkNatural, jogNatural, sprintNatural;
        string walkClip = "Walking_A", jogClip = "Hunt_Jog", sprintClip = "Hunt_Sprint";
        /// <summary>The stride clips this body jogs and sprints with (its own gait cycles, or the classic hunter's).</summary>
        public string JogClip => jogClip;
        public string SprintClip => sprintClip;
        /// <summary>Crouched (Z / L3): a light push creeps low (Crouch_Walk), a full one sneaks (Sneak_Walk); sprinting,
        /// attacking, evading or drawing the weapon stands the hunter up.</summary>
        public bool Crouched { get; private set; }
        /// <summary>A jump (V): from standing straight up (Jump_Up), on the move a running leap (Jump_Forward) carried at the
        /// hunter's own speed. The body leaves the ground when the clip pushes off and comes down as it lands.</summary>
        public bool Jumping => jumpEnd > 0;
        float sneakNatural, crouchNatural, jumpEnd = -1, jumpLaunchAt = -1, jumpUp;
        Vector3 jumpCarry;
        const float GravityAccel = 24;
        public const float RunCost = 9;

        // Claude, 2026-12-09: body weight in the hunt combat (Sir's knight clip). The hunter carries momentum: it takes a
        // moment to reach full pace and slides a step or two to a stop; turns are capped by speed so a run bends in an arc;
        // a hard reversal at pace plants the feet, skids, turns and sets off again (pivot); the upper body leans into turns,
        // forward when setting off and back when braking. Rolls burst out and fade, and a forward roll runs on into the jog.
        /// <summary>Seconds-free tuning: acceleration up to the jog, then on to the sprint; braking; braking in a pivot.</summary>
        public const float JogAccel = 15, SprintAccel = 6, StopDecel = 13, PivotDecel = 18;
        Vector3 locoVel;
        bool pivoting, coasting, wasDodging, wasJumping, dodgeKeep, leanApplied;
        float dodgeTime = .42f, lastYaw, lastLocoSpeed, leanRoll, leanPitch, leanRollVel, leanPitchVel;
        Transform spineBone;
        Quaternion spinePre;
        /// <summary>The hunter's own travel velocity in the hunt combat (momentum; knockback is separate).</summary>
        public Vector3 LocoVelocity => locoVel;
        public bool Pivoting => pivoting;
        public int Pivots { get; private set; }
        /// <summary>Upper-body lean in degrees: roll into a turn (+ left), pitch forward (+) or back (-).</summary>
        public float LeanRoll => leanRoll;
        public float LeanPitch => leanPitch;
        /// <summary>Claude, 2027-01-01: turns the upper body (degrees, pitch down and yaw right) so that the drawn arrow points at its target.</summary>
        public float AimPitch, AimYaw;
        /// <summary>Turn rate (degrees a second) of the travel direction at a speed: quick on the spot, wide at a sprint.</summary>
        public static float TurnRate(float v) => v < JogSpeed ? Mathf.Lerp(780, 540, v / JogSpeed) : Mathf.Lerp(540, 320, Mathf.InverseLerp(JogSpeed, SprintSpeed, v));

        public void Initialize(GameSession s)
        {
            session = s;
            Body = GetComponent<CharacterController>();
            BindVisual();
            Stamina = new StaminaPool(100, 24, s.Core.Db.Balance.staminaRegenDelay, s.Core.Db.Balance.exhaustedThreshold);
            RefreshStats(true);
            Anim.Play("Idle");
            Ready = true;
        }

        /// <summary>The model in use: Hunter_&lt;Body&gt;_Slim (the Codex prototype's hunter on its own slim skeleton, with
        /// every clip authored on it: Tools/slim), or an older body when that is not in the build.</summary>
        public string Look { get; private set; } = "Hunter";
        string lookKey = "";
        /// <summary>The hairstyle worn (0-9, the creator's order) and its mesh, on a slim hunter.</summary>
        public int Hairstyle { get; private set; }
        public GameObject Hair { get; private set; }
        public bool Slim => Look.EndsWith("_Slim");
        public const float LookHeight = 1.85f;

        /// <summary>Puts on the look chosen at a new game: the first of <paramref name="models"/> that exists (the
        /// hairstyle, the body's base model, the classic hunter). Rebinds bones, clips and the weapon layer.</summary>
        public bool ApplyLook(string[] models)
        {
            string pick = models.FirstOrDefault(CharacterFactory.Exists) ?? "Hunter";
            string key = string.Join("|", models);
            if (pick == Look && key == lookKey && Visual) return false;
            lookKey = key;
            var old = Visual;
            float height = pick.StartsWith("Hunter_Female") ? LookHeight * .95f : LookHeight;
            Visual = CharacterFactory.Create(pick, transform, height);
            if (old) { old.gameObject.SetActive(false); Destroy(old.gameObject); }
            Look = pick;
            var fitted = GetComponent<HuntEquipment>(); if (fitted) DestroyImmediate(fitted);   // its armour is fitted to the old body
            BindVisual();
            if (Ready) { ApplyEquipmentVisuals(); Anim.Play("Idle"); }
            if (Hunt && Hunt.Set != null) { if (Hunt.enabled) Hunt.Rebind(); else Hunt.ForgetVisual(); }   // off (valley): rebuilt when the hunt combat starts
            Debug.Log("FH_LOOK " + Look);
            return true;
        }

        void BindVisual()
        {
            Anim = new AnimationDriver(Visual, Look);
            // Claude, 2027-01-01: the slim hunters' fighting clips: moves carried into one another, the body moved along their steps
            if (Slim && Anim.Packed("1H_Melee_Attack_Slice_Diagonal")) { Anim.Carry = PoseCarry.Attach(Anim, Visual); if (Anim.Carry) Anim.Carry.Posed = StepAlong; }
            WearHair();
            rideHipsHeight = 0;                 // the seat height is measured again on this body
            // Stand in the idle pose at once, even with the world paused (character creation over the title).
            var idle = Anim.State("Idle");
            if (idle != null) { foreach (AnimationState st in Anim.Anim) { st.enabled = false; st.weight = 0; } idle.enabled = true; idle.weight = 1; idle.time = 0; Anim.Anim.Sample(); }
            hand = WorldKit.Find(Visual, "handslot.r");
            WeaponSkin.Apply(Visual, hand);       // the starting weapon set's models, where they have been made
            var swordR = WorldKit.Find(Visual, "1H_Sword"); skinnedSword = swordR && swordR.GetComponent<Renderer>() ? swordR.GetComponent<Renderer>().sharedMaterial : null;
            toeL = WorldKit.Find(Visual, "toes.l"); toeR = WorldKit.Find(Visual, "toes.r");
            footL = WorldKit.Find(Visual, "foot.l");
            footR = WorldKit.Find(Visual, "foot.r");
            spineBone = WorldKit.Find(Visual, "spine") ?? WorldKit.Find(Visual, "chest"); leanApplied = false;   // Claude, 2026-12-09
            sword = WorldKit.Find(Visual, "1H_Sword");
            if (sword)
            {
                var mesh = sword.GetComponent<MeshFilter>()?.sharedMesh ?? sword.GetComponent<SkinnedMeshRenderer>()?.sharedMesh;
                if (mesh)
                {
                    var b = mesh.bounds;
                    var axis = b.size.x > b.size.y && b.size.x > b.size.z ? Vector3.right * b.extents.x : b.size.y > b.size.z ? Vector3.up * b.extents.y : Vector3.forward * b.extents.z;
                    swordLocalA = b.center - axis; swordLocalB = b.center + axis;
                }
            }
            blade = sword;
            // Lance, bow, tower shield, quiver and arrow ride in the hunter model for the Proving Grounds weapons;
            // the weapon layer shows the ones in use. Hidden everywhere else.
            foreach (var r in Visual.GetComponentsInChildren<Renderer>(true)) if (r.name.StartsWith("Hunt_")) r.enabled = false;
            walkNatural = Anim.NaturalSpeed("Walking_A", footL, footR, transform);
            runNatural = Anim.NaturalSpeed("Running_A", footL, footR, transform);
            // Travel speed follows the authored stride so planted feet do not slide; playback runs slightly fast for pace.
            if (walkNatural > .3f) WalkSpeed = Mathf.Clamp(walkNatural * 1.3f, 1.6f, 3.2f);
            if (runNatural > .6f) RunSpeed = Mathf.Clamp(runNatural * 1.3f, WalkSpeed * 1.5f, 6f);
            // Measured from the planted foot's sweep (the whole-swing estimate overstates a run's ground speed about threefold).
            // The new hunters run real gait cycles (Gait_*, after the walk/run reference); the classic knight keeps the
            // stride clips made for its short legs.
            bool gait = Look != "Hunter" && Anim.Has("Gait_Jog");
            walkClip = gait && Anim.Has("Gait_Walk") ? "Gait_Walk" : "Walking_A";
            jogClip = gait ? "Gait_Jog" : "Hunt_Jog";
            sprintClip = gait && Anim.Has("Gait_Sprint") ? "Gait_Sprint" : "Hunt_Sprint";
            jogNatural = Anim.Has(jogClip) ? Pace(jogClip) : runNatural;
            sprintNatural = Anim.Has(sprintClip) ? Pace(sprintClip) : runNatural;
            huntWalkNatural = walkClip != "Walking_A" ? Anim.NaturalSpeed(walkClip, footL, footR, transform, true) : walkNatural;
            sneakNatural = Anim.Has("Sneak_Walk") ? Anim.NaturalSpeed("Sneak_Walk", footL, footR, transform, true) : 0;
            crouchNatural = Anim.Has("Crouch_Walk") ? Anim.NaturalSpeed("Crouch_Walk", footL, footR, transform, true) : 0;
            Debug.Log("FH_LOCO hunt jog " + JogSpeed + " m/s (Hunt_Jog natural " + jogNatural.ToString("0.00") + "), sprint " + SprintSpeed + " m/s (Hunt_Sprint natural " + sprintNatural.ToString("0.00") + ")");
            Debug.Log("FH_LOCO walk speed " + WalkSpeed.ToString("0.00") + ", run speed " + RunSpeed.ToString("0.00") + ",  walk natural " + walkNatural.ToString("0.00") + " m/s, run natural " + runNatural.ToString("0.00") + " m/s, feet " + (footL ? footL.name : "missing") + "/" + (footR ? footR.name : "missing"));
        }

        /// <summary>The chosen hairstyle on a slim hunter's head (from the look's hairstyle name, Hunter_&lt;Body&gt;_NN, among the
        /// models asked for). Visual is fresh, in its bind pose.</summary>
        void WearHair()
        {
            Hair = null;
            if (!Slim || CharacterFactory.OwnHair(Look)) return;      // a body with its own modelled hair wears no hairstyle
            int hair = 1;
            var m = System.Text.RegularExpressions.Regex.Match(lookKey, @"Hunter_(Male|Female)_(\d\d)");
            if (m.Success) int.TryParse(m.Groups[2].Value, out hair);
            Hairstyle = Appearance.ClampHair(hair) - 1;
            Hair = HairFit.Wear(Visual, transform, Look.StartsWith("Hunter_Female"), Hairstyle);
        }

        /// <summary>Recomputes derived stats (equipment, skills, attributes) keeping current health/stamina ratios.</summary>
        public void RefreshStats(bool fill = false)
        {
            var core = session.Core;
            float hpRatio = Stats[Stat.MaxHealth] > 0 ? Health / Stats[Stat.MaxHealth] : 1;
            float mpRatio = Stats[Stat.MaxMagic] > 0 ? Magic / Stats[Stat.MaxMagic] : 1;
            Stats = core.Stats.Compute();
            weapon = core.Stats.EquippedWeapon();
            Stamina.Max = Stats[Stat.MaxStamina];
            Stamina.Regen = Stats[Stat.StaminaRegen];
            if (fill) { Health = Stats[Stat.MaxHealth]; Magic = Stats[Stat.MaxMagic]; Stamina.Current = Stamina.Max; }
            else { Health = Mathf.Clamp(hpRatio * Stats[Stat.MaxHealth], 1, Stats[Stat.MaxHealth]); Magic = mpRatio * Stats[Stat.MaxMagic]; Stamina.Current = Mathf.Min(Stamina.Current, Stamina.Max); }
            ApplyEquipmentVisuals();
        }

        public void RefreshEquipmentPresentation() => ApplyEquipmentVisuals();

        Material skinnedSword;

        void ApplyEquipmentVisuals()
        {
            // The rig has one sword mesh; upgraded blades are shown by tinting it rather than inventing new art.
            if (!sword || weapon == null) return;
            var item = session.Core.Db.Item(weapon.id);
            var r = sword.GetComponent<Renderer>();
            if (!r) return;
            // the sword wears its own texture once the starting weapon set's model replaced it (WeaponSkin)
            var baseMat = WeaponSkin.Applied.Contains("1H_Sword") && skinnedSword ? skinnedSword : CharacterFactory.Atlas("Hunter");
            r.sharedMaterial = item.rarity >= Rarity.Uncommon ? TintedBlade(baseMat, item.rarity) : baseMat;
            var equipment = GetComponent<HuntEquipment>(); if (!equipment) equipment = gameObject.AddComponent<HuntEquipment>();
            equipment.Refresh(session, this);
        }

        static Material TintedBlade(Material baseMat, Rarity rarity)
        {
            var c = rarity == Rarity.Uncommon ? new Color(.78f, 1f, .82f) : new Color(.85f, .8f, 1f);
            var m = WorldKit.Mat(baseMat.name + " blade " + rarity, c);
            m.mainTexture = baseMat.mainTexture;
            m.EnableKeyword("_EMISSION");
            m.SetColor("_EmissionColor", c * .25f);
            return m;
        }

        void Update()
        {
            if (!Ready) return;
            UndoLean();
            // A fade or a window that does not pause time (dialogue, shop) holds the world: stand, don't run in place.
            if (!session.Simulating) { if (Anim.Current.EndsWith("Walking_A") || Anim.Current.EndsWith("Running_A") || Anim.Current.Contains("Gait_") || Anim.Current.Contains("Hunt_Jog") || Anim.Current.Contains("Hunt_Sprint") || Anim.Current.Contains("Hunt_Run_") || Anim.Current.Contains("Hunt_Dart_") || Anim.Current.Contains("Hunt_Circle_") || Anim.Current.Contains("Hunt_Guard_") || Anim.Current.Contains("Sneak_Walk") || Anim.Current.Contains("Crouch_Walk")) Anim.Play(Crouched ? "Crouch_Idle" : "Idle"); return; }
            if (Riding) { Crouched = false; locoVel = Vector3.zero; leanRoll = leanPitch = 0; if (!Anim.Current.EndsWith("Ride_Idle")) Anim.Play("Ride_Idle"); Stamina.Tick(Time.deltaTime); return; }
            var mv = InputRouter.Move();
            var cam = session.CameraRig.Camera.transform;
            Vector3 fwd = Vector3.ProjectOnPlane(cam.forward, Vector3.up).normalized, right = Vector3.Cross(Vector3.up, fwd);
            Vector3 dir = Vector3.ClampMagnitude(fwd * mv.y + right * mv.x, 1);
            if (InputRouter.Down(GameAction.Crouch)) ToggleCrouch();
            if (InputRouter.Down(GameAction.Jump)) TryJump(dir);
            if (HuntStyle) { Hunt.HandleInput(dir); Tick(dir, Hunt.Sprinting, Time.deltaTime); return; }
            if (InputRouter.Down(GameAction.Attack)) TryAttack();
            if (InputRouter.Down(GameAction.Dodge)) TryDodge(dir);
            if (InputRouter.Down(GameAction.Spell)) TryCast();
            if (InputRouter.Down(GameAction.CycleSpell)) CycleSpell();
            if (InputRouter.Down(GameAction.LockOn)) ToggleLock();
            for (int i = 0; i < 4; i++) if (InputRouter.Down(GameAction.Hotbar1 + i)) UseHotbar(i);
            if (InputRouter.Down(GameAction.UseItem)) UseHotbar(0);
            Tick(dir, InputRouter.Held(GameAction.Run), Time.deltaTime);
        }

        public void Tick(Vector3 dir, bool run, float dt)
        {
            if (Dead)
            {
                if (deathAt > 0 && Time.time - deathAt > 2.6f) { deathAt = -1; session.OnPlayerDefeated(); }
                Gravity(dt);
                return;
            }
            // Hitstop: on a registered blow the hunter freezes mid-swing for a few frames (weight, as in Monster Hunter).
            bool stopped = Time.time < HitstopUntil;
            Anim.Freeze(stopped);
            if (stopped) { Gravity(dt); return; }
            if (knock.sqrMagnitude > 1e-4f)
            {
                var push = session.ConstrainMove(transform.position, transform.position + knock * dt) - transform.position; push.y = 0;
                Body.Move(push);
                knock = Vector3.MoveTowards(knock, Vector3.zero, knockDecel * dt);
            }
            Stamina.Tick(dt);
            Magic = Mathf.Min(Stats[Stat.MaxMagic], Magic + dt * 1.5f);
            if (LockTarget && (!LockTarget.Alive || Vector3.Distance(LockTarget.transform.position, transform.position) > 22)) LockTarget = null;

            // Attack timeline drives damage windows; animation merely follows it.
            if (Attack.Running)
            {
                var hm = Attack.Def as HuntMoveDef;
                bool ranged = hm != null && hm.shot != null;
                foreach (var phase in Attack.Tick(dt))
                {
                    if (phase == AttackPhase.Active)
                    {
                        prevTipValid = false; rehitClock = 0;
                        WorldKit.Sound(transform.position, "swish", .16f);
                        if (ranged) ShotLoosed?.Invoke(hm);
                    }
                    if (phase == AttackPhase.None) comboIndex = 0;
                }
                // a clip with its own steps moves the hunter itself (StepAlong); a move that has to reach further glides the rest
                float reach = Attack.Def.forwardStep; if (Anim.Strike != null) { reach -= Anim.StrikeReach; if (reach < .12f || (hm != null && hm.travel != 0)) reach = 0; }
                if (Attack.Phase == AttackPhase.Windup && reach > 0)
                    Move(transform.forward * reach / Mathf.Max(.05f, Attack.Def.windup), dt);
                if (chargeSetOff && hm != null && Charge(hm) && Anim.Current.EndsWith(hm.anim) && Anim.State(hm.anim) is AnimationState legs)
                {   // the legs gather speed with the body
                    if (Attack.Phase == AttackPhase.Windup) legs.speed = chargeRate * Mathf.Clamp(Attack.Time / Mathf.Max(.05f, hm.windup) * .8f, .3f, 1);
                    else { legs.speed = chargeRate; chargeSetOff = false; }
                }
                if (Attack.Phase == AttackPhase.Active && hm != null) TravelMove(hm, dir, dt);
                else if (hm != null && hm.travel > 0 && Charge(hm))
                {   // setting off and pulling up: the feet already run, so the body goes with them
                    float k = Attack.Phase == AttackPhase.Windup ? Attack.Time / Mathf.Max(.05f, hm.windup) : Mathf.Max(0, 1 - (Attack.Time - hm.windup - hm.active) / .2f);
                    Move(transform.forward * hm.travel * k * .8f, dt);
                    if (Attack.Phase == AttackPhase.Recovery && Anim.Current.EndsWith("Lance_Charge")) Anim.Play("Idle", true, 1, false, .2f);
                }
                if (Attack.DamageWindowOpen && !ranged) SweepBlade();
                if (attackBuffered && Attack.InChainWindow) { attackBuffered = false; StartNextAttack(); }
                if (attackBuffered && Time.time > bufferExpires) attackBuffered = false;
            }
            else if (attackBuffered)
            {
                // A press made during a lock (cast, potion, flinch, dodge) waits only briefly for it to end.
                if (Time.time > bufferExpires) attackBuffered = false;
                else if (!(Time.time < lockUntil || Time.time < hurtUntil || Dodging)) { attackBuffered = false; TryAttack(); }
            }

            if (castAt > 0 && Time.time >= castAt) { castAt = -1; Launch(); }

            bool locked = Time.time < lockUntil || Time.time < hurtUntil || Attack.Committed || (HuntStyle && Hunt.Locked);
            if (Crouched && (run || Attack.Running || Dodging || locked || (HuntStyle && !Hunt.Sheathed))) Crouched = false;
            if (jumpLaunchAt > 0 && Time.time >= jumpLaunchAt) { jumpLaunchAt = -1; vertical = jumpUp; }
            if (Jumping && (Time.time >= jumpEnd || Attack.Running || Dodging || Time.time < hurtUntil)) { jumpEnd = -1; jumpLaunchAt = -1; }
            float speed = 0;
            Vector3 moveDir = Vector3.zero;
            // Claude, 2026-12-09: a forward roll runs on into the jog (its speed fading), instead of stopping dead.
            if (HuntStyle && wasDodging && !Dodging && !dodgeKeep && !locked && !Attack.Running) locoVel = dodgeDir * Mathf.Min(dodgeSpeed * .5f, 2.4f);
            // ... and a running leap lands still running
            if (HuntStyle && wasJumping && !Jumping && !locked && !Attack.Running && !Dodging) { locoVel = jumpCarry; locoVel.y = 0; locoVel = Vector3.ClampMagnitude(locoVel, SprintSpeed); }
            if (!HuntStyle || locked || Jumping || Dodging || Attack.Running || Crouched) { locoVel = Vector3.zero; pivoting = false; }
            wasDodging = Dodging; wasJumping = Jumping;
            coasting = false;
            if (Jumping)
            {
                // the leap keeps its run-up's speed; the stick steers it a little
                if (dir.sqrMagnitude > .01f && jumpCarry.sqrMagnitude > .01f)
                    jumpCarry = Vector3.RotateTowards(jumpCarry, dir.normalized * jumpCarry.magnitude, dt * 1.5f, 0);
                moveDir = jumpCarry.sqrMagnitude > 1e-4f ? jumpCarry.normalized : Vector3.zero; speed = jumpCarry.magnitude;
            }
            else if (Dodging)
            {
                moveDir = dodgeDir; speed = dodgeSpeed;
                // Claude, 2026-12-09: hunt evasions burst out and fade (1.45x to 0.55x of the average: same distance, same time).
                if (HuntStyle) speed *= Mathf.Lerp(1.45f, .55f, 1 - Mathf.Clamp01((dodgeUntil - Time.time) / Mathf.Max(.05f, dodgeTime)));
            }
            else if (!locked && Crouched && dir.sqrMagnitude > .01f)
            {
                // creeping: a light push stays low, a full one sneaks; the stride's own speed, played a little brisker
                bool sneak = dir.magnitude >= .55f;
                string clip = sneak ? "Sneak_Walk" : "Crouch_Walk";
                float natural = sneak ? sneakNatural : crouchNatural;
                speed = (natural > .1f ? Mathf.Clamp(natural * 1.4f, .6f, 1.5f) : sneak ? 1.1f : .8f) * Stats[Stat.MoveSpeed];
                moveDir = dir.normalized;
                blockedFor = actualSpeed < speed * .25f ? blockedFor + dt : 0;
                Anim.Play(blockedFor > .15f ? "Crouch_Idle" : clip, true, natural > .1f && blockedFor <= .15f ? Mathf.Clamp(speed / natural, .5f, 2f) : 1, false, .15f);
                stepClock -= dt;
                if (stepClock <= 0) { stepClock = sneak ? .5f : .6f; WorldKit.Sound(transform.position, "step", .03f); }
            }
            else if (Attack.Running && Attack.Phase == AttackPhase.Recovery && Anim.Strike != null) { }      // the feet stand where the clip has them
            else if (Attack.Running && Attack.Phase == AttackPhase.Recovery) { moveDir = dir; speed = WalkSpeed * .3f; }
            else if (!locked && HuntStyle && dir.sqrMagnitude <= .01f && Anim.Settling && !Hunt.OwnsIdlePose)
            {   // Claude, 2027-01-01: nothing pressed: a roll or a dash rises out of its own speed (two steps of a jog cut its end off)
                speed = Momentum(Vector3.zero, 0, dt, out moveDir); coasting = true;
            }
            else if (!locked && HuntStyle && (dir.sqrMagnitude > .01f || locoVel.sqrMagnitude > .0025f))
            {
                // Monster Hunter pace: a light push walks, full stick jogs, RT sprints (stamina); the weapon drawn slows it.
                // Claude, 2026-12-09: with weight. The pace is reached and lost over a moment (momentum), the travel bends
                // at a capped turn rate, and the stick thrown back at pace is a pivot (plant, skid, turn, go).
                bool pushing = dir.sqrMagnitude > .01f;
                bool canRun = pushing && run && !Stamina.Exhausted && Stamina.Current > 1;
                bool jog = dir.magnitude >= .55f;
                float want = pushing ? (canRun ? SprintSpeed : jog ? JogSpeed : WalkSpeed) * Stats[Stat.MoveSpeed] * Hunt.SpeedScale : 0;
                if (canRun) Stamina.Drain(RunCost, dt);
                speed = Momentum(pushing ? dir.normalized : Vector3.zero, want, dt, out moveDir);
                coasting = !pushing || pivoting;          // sliding to a stop or skidding: the body keeps its facing
                // against a wall: stand (only once the body faces the way it is pushed; turning on the spot is not blocked)
                blockedFor = pushing && actualSpeed < want * .25f && !pivoting && (Hunt.FacesTarget(out _) || Vector3.Dot(transform.forward, moveDir) > .7f) ? blockedFor + dt : 0;
                if (blockedFor > .15f) { Anim.Play("Idle"); locoVel = Vector3.zero; }
                else if (Hunt.LocomotionClip(pushing ? dir : moveDir, canRun, out var clip, out var natural2)) { Anim.Play(clip, true, natural2 > .1f ? Mathf.Clamp(speed / natural2, .5f, 2.5f) : 1); stepClock -= dt; if (stepClock <= 0 && speed > .3f) { stepClock = speed > 2 ? .33f : .46f; WorldKit.Sound(transform.position, "step", .07f); } }
                else if (!pushing && speed < 1.1f) Anim.Play("Idle", true, 1, false, .25f);      // the last of the slide settles into the stance
                else
                {
                    // the stride follows the intent while pushing; coasting, it follows the speed that is left
                    bool sprintGait = pushing ? canRun : speed > JogSpeed * 1.1f;
                    bool jogGait = pushing ? jog : speed > 1.1f;          // a jog sliding to a stop keeps its stride, slowing
                    string gait = sprintGait ? sprintClip : jogGait ? jogClip : walkClip;
                    float natural = sprintGait ? sprintNatural : jogGait ? jogNatural : gait != "Walking_A" ? huntWalkNatural : walkNatural;
                    if (!Anim.Has(gait)) { gait = jogGait || sprintGait ? "Running_A" : "Walking_A"; natural = jogGait || sprintGait ? runNatural : walkNatural; }
                    if (jogGait || sprintGait) gait = Hunt.RunClip(gait, sprintGait);      // (the same legs, so the same pace)
                    Anim.Play(gait, true, natural > .1f ? Mathf.Clamp(speed / natural, .5f, 3.6f) : 1, false, .08f);
                    stepClock -= dt;
                    if (stepClock <= 0) { stepClock = sprintGait ? .2f : jogGait ? .26f : .36f; WorldKit.Sound(transform.position, "step", pivoting ? .16f : .08f); }
                }
            }
            else if (!locked && dir.sqrMagnitude > .01f)
            {
                bool canRun = run && !Stamina.Exhausted && Stamina.Current > 1;
                speed = (canRun ? RunSpeed : WalkSpeed) * Stats[Stat.MoveSpeed] * (HuntStyle ? Hunt.SpeedScale : 1);
                if (canRun) Stamina.Drain(RunCost, dt);
                moveDir = dir;
                // Pressing into a wall, fence or the river bank: stand instead of running in place (SightForge track).
                blockedFor = actualSpeed < speed * .25f ? blockedFor + dt : 0;
                if (blockedFor > .15f) Anim.Play("Idle");
                else if (HuntStyle && Hunt.LocomotionClip(dir, canRun, out var clip, out var natural2)) { Anim.Play(clip, true, natural2 > .1f ? Mathf.Clamp(speed / natural2, .5f, 2.5f) : 1); }
                else
                {
                    float natural = canRun ? runNatural : walkNatural;
                    float animSpeed = natural > .1f ? Mathf.Clamp(speed / natural, .5f, 2.5f) : 1;
                    Anim.Play(canRun ? "Running_A" : "Walking_A", true, animSpeed);
                    stepClock -= dt;
                    if (stepClock <= 0) { stepClock = canRun ? .24f : .36f; WorldKit.Sound(transform.position, "step", .08f); }
                }
            }
            else if ((Anim.Striking || (Anim.Settling && !Dodging && !(HuntStyle && Hunt.OwnsIdlePose))) && !Attack.Running && !locked) { }          // the recovery plays out into the stance; any input cuts it short
            else if (HuntStyle && Hunt.Guarding && !locked && !Dodging && Anim.Current.Contains("Hunt_Guard_")) Anim.Play("Blocking", true, 1, false, .15f);      // standing again behind the shield
            else if (!locked && !Attack.Running && !Dodging && castAt < 0 && !(HuntStyle && Hunt.OwnsIdlePose))
                Anim.Play(Anim.Current.Contains("Hit") && Time.time < hurtUntil + .2f ? Anim.Current : Crouched ? "Crouch_Idle" : "Idle", true, 1, false, Crouched ? .2f : .12f);

            if (HuntStyle && Hunt.FacesTarget(out var faceDir))
                transform.rotation = Quaternion.Slerp(transform.rotation, Quaternion.LookRotation(faceDir), 1 - Mathf.Exp(-dt * 12));
            else if (HuntStyle && locoVel.sqrMagnitude > 0 && !Dodging && !Attack.Running)
            {
                // Claude, 2026-12-09: the body turns with the travel at a capped rate (it never snaps round), and keeps its
                // facing while it slides to a stop or skids in a pivot.
                if (!coasting && moveDir.sqrMagnitude > .01f)
                    transform.rotation = Quaternion.RotateTowards(transform.rotation, Quaternion.LookRotation(moveDir), TurnRate(speed) * 1.3f * dt);
            }
            else if (moveDir.sqrMagnitude > .01f && !Attack.Committed && !(LockTarget && Attack.Running) && !(HuntStyle && Dodging && (Hunt.KeepFacing || Hunt.StepDodging)))
                transform.rotation = Quaternion.Slerp(transform.rotation, Quaternion.LookRotation(moveDir), 1 - Mathf.Exp(-dt * (HuntStyle ? 22 : 15)));
            Move(moveDir * speed, dt);
            Gravity(dt);
            if (HuntStyle) UpdateLean(speed, dt);
        }

        /// <summary>Claude, 2026-12-09. Momentum for the hunt combat: the travel velocity moves toward the stick's wish at
        /// limited acceleration and turn rate. Returns the speed; <paramref name="heading"/> is the travel direction.</summary>
        float Momentum(Vector3 wish, float want, float dt, out Vector3 heading)
        {
            float cur = locoVel.magnitude;
            heading = cur > .05f ? locoVel / cur : wish.sqrMagnitude > .01f ? wish : transform.forward;
            bool strafing = Hunt.FacesTarget(out _);        // locked on or aiming: the body faces the target, travel follows the stick
            if (wish.sqrMagnitude > .01f)
            {
                float ang = Vector3.Angle(heading, wish);
                if (!pivoting && !strafing && cur > JogSpeed * .6f && ang > 125) { pivoting = true; Pivots++; WorldKit.Sound(transform.position, "step", .2f); }
                if (pivoting && (cur < .05f || ang < 60)) pivoting = false;   // skidded to a stop: turn and go
                if (pivoting) want = 0;                                   // plant and skid along the old line
                else if (cur < .6f || strafing) heading = cur < .6f ? wish : Vector3.RotateTowards(heading, wish, TurnRate(cur) * 2 * Mathf.Deg2Rad * dt, 0);
                else heading = Vector3.RotateTowards(heading, wish, TurnRate(cur) * Mathf.Deg2Rad * dt, 0);
            }
            else pivoting = false;
            float rate = want > cur ? (cur < JogSpeed ? JogAccel : SprintAccel) : pivoting ? PivotDecel : StopDecel;
            // setting off the way the body does not face: it turns first (no running backwards), then goes
            if (want > cur && !strafing) rate *= Mathf.Lerp(.05f, 1, Mathf.InverseLerp(0, .85f, Vector3.Dot(transform.forward, heading)));
            cur = Mathf.MoveTowards(cur, want, rate * dt);
            locoVel = heading * cur;
            return cur;
        }

        /// <summary>Claude, 2026-12-09. Upper-body lean from the hunt movement: into the turn, forward setting off, back braking.</summary>
        void UpdateLean(float speed, float dt)
        {
            if (dt <= 0) return;
            float yaw = transform.eulerAngles.y;
            float yawRate = Mathf.DeltaAngle(lastYaw, yaw) / dt; lastYaw = yaw;
            float accel = (speed - lastLocoSpeed) / dt; lastLocoSpeed = speed;
            bool moving = locoVel.sqrMagnitude > .04f && !Dodging && !Attack.Running && !Jumping;
            float rollT = 0, pitchT = 0;
            if (moving)
            {
                float pace = Mathf.Clamp01(speed / JogSpeed);
                rollT = Mathf.Clamp(-yawRate / 360f * 10f * pace, -10, 10);
                pitchT = pivoting ? -10 : Mathf.Clamp(accel / JogAccel * 6f, -9, 6);
            }
            leanRoll = Mathf.SmoothDamp(leanRoll, rollT, ref leanRollVel, .12f, Mathf.Infinity, dt);
            leanPitch = Mathf.SmoothDamp(leanPitch, pitchT, ref leanPitchVel, .1f, Mathf.Infinity, dt);
        }

        /// <summary>Claude, 2026-12-09. Bends the spine by the lean after the animation has posed it (the hunt weapon layer
        /// calls this from its LateUpdate, before it keeps a long blade off the ground).</summary>
        public void ApplyLean()
        {
            bool aimed = Mathf.Abs(AimPitch) + Mathf.Abs(AimYaw) > .05f;
            if (!spineBone || Riding || Dead || (!aimed && Mathf.Abs(leanRoll) < .05f && Mathf.Abs(leanPitch) < .05f)) return;
            spinePre = spineBone.localRotation;
            spineBone.rotation = Quaternion.AngleAxis(leanRoll, transform.forward) * Quaternion.AngleAxis(leanPitch, transform.right) * Quaternion.AngleAxis(AimYaw, Vector3.up) * Quaternion.AngleAxis(AimPitch, transform.right) * spineBone.rotation;
            leanApplied = true;
        }

        /// <summary>Puts the spine back before the next pose, so a clip that does not key the spine never piles leans up.</summary>
        void UndoLean()
        {
            if (!leanApplied) return;
            leanApplied = false;
            if (spineBone) spineBone.localRotation = spinePre;
        }

        /// <summary>Moves that carry the hunter during their active window (lance dash attack, guard dash): forward at the
        /// move's speed, steered by the stick, striking again every `rehit` seconds, paid for in stamina per second.</summary>
        void TravelMove(HuntMoveDef hm, Vector3 dir, float dt)
        {
            if (hm.rehit > 0 && (rehitClock += dt) >= hm.rehit) { rehitClock = 0; Attack.NewSwing(); prevTipValid = false; }
            if (hm.staminaPerSecond > 0)
            {
                Stamina.Drain(hm.staminaPerSecond, dt);
                if (Stamina.Current <= .5f) { Attack.EndActive(); return; }
            }
            if (hm.travel == 0 || Anim.Strike != null) return;
            if (hm.travel > 0 && dir.sqrMagnitude > .05f)                // a charge steers; a backward slide (Fade Slash) does not
                transform.rotation = Quaternion.RotateTowards(transform.rotation, Quaternion.LookRotation(dir), hm.steer * dt);
            Move(transform.forward * hm.travel, dt);
            stepClock -= dt;
            if (stepClock <= 0) { stepClock = .2f; WorldKit.Sound(transform.position, "step", .1f); }
        }

        /// <summary>Claude, 2027-01-01. Moves the hunter along the attack clip's own steps, in time with the pose just shown.</summary>
        void StepAlong()
        {
            float d = Anim.TakeSteps();
            if (Mathf.Abs(d) < 1e-5f || Dead || Riding || session == null) return;
            var delta = session.ConstrainMove(transform.position, transform.position + transform.forward * d) - transform.position; delta.y = 0;
            Body.Move(delta);
        }

        void Gravity(float dt)
        {
            vertical = Body.isGrounded && vertical <= 0 ? -2 : Mathf.Max(-20, vertical - dt * GravityAccel);     // rising: not grounded yet
            Body.Move(Vector3.up * vertical * dt);
        }

        void ToggleCrouch()
        {
            if (Crouched) { Crouched = false; return; }
            if (!Anim.Has("Crouch_Idle") || !Anim.Has("Sneak_Walk") || !Anim.Has("Crouch_Walk") || Dead || Riding || Jumping || Dodging
                || Attack.Running || Time.time < lockUntil || Time.time < hurtUntil || (HuntStyle && (!Hunt.Sheathed || Hunt.Locked))) return;
            Crouched = true;
        }

        void TryJump(Vector3 dir)
        {
            if (Jumping || Dead || Riding || Dodging || Attack.Running || !Body.isGrounded || Time.time < lockUntil || Time.time < hurtUntil
                || (HuntStyle && Hunt.Locked)) return;
            bool leap = dir.sqrMagnitude > .25f && actualSpeed > 1.2f;
            string clip = leap ? "Jump_Forward" : "Jump_Up";
            if (!Anim.Has(clip) || !Stamina.TrySpend(8)) return;
            Crouched = false;
            // the clip's push-off and its time in the air (Tools/slim/moves.py): the body leaves the ground with it
            float takeoff = leap ? .3f : .44f, air = leap ? .48f : .5f;
            jumpUp = GravityAccel * air / 2;
            Vector3 flat = Vector3.ProjectOnPlane(Velocity, Vector3.up);
            jumpCarry = leap ? (dir.sqrMagnitude > .01f ? dir.normalized : transform.forward) * Mathf.Max(flat.magnitude, actualSpeed) : flat * .3f;
            jumpLaunchAt = Time.time + takeoff;
            jumpEnd = Time.time + Anim.Length(clip);
            Anim.Play(clip, false, 1, true, .06f);
            WorldKit.Sound(transform.position, "step", .12f);
        }

        // Hit knockback: speed decays linearly to zero over KnockTime, covering KnockSpeed * KnockTime / 2 = 0.25 m.
        const float KnockSpeed = 2.5f, KnockTime = .2f;
        Vector3 knock;
        float knockDecel = KnockSpeed / KnockTime;

        /// <summary>A shove that decays to rest over <paramref name="seconds"/> (guard pushback, knockback).</summary>
        public void Push(Vector3 velocity, float seconds) { knock = velocity; knockDecel = velocity.magnitude / Mathf.Max(.05f, seconds); }
        public void LockFor(float seconds) => lockUntil = Mathf.Max(lockUntil, Time.time + seconds);
        public void HurtFor(float seconds) => hurtUntil = Time.time + seconds;
        public bool Hurt => Time.time < hurtUntil;
        public void InvulnerableFor(float seconds) { invulnFrom = Time.time; invulnUntil = Mathf.Max(invulnUntil, Time.time + seconds); }
        public void CancelActions() { Attack.Cancel(); attackBuffered = false; comboIndex = 0; castAt = -1; }
        public Transform Hand => hand;
        public Transform FootL => footL;
        /// <summary>Claude, 2027-01-01: the pace a run was made for. The combat pack's runs are measured on the balls of the feet, which
        /// is what holds the ground in a run; the body's own as before.</summary>
        float Pace(string clip) => Anim.Packed(Anim.State(clip)?.name) && Anim.GroundSpeed(clip, ToeL, ToeR, transform) is var v && v > .5f ? v : Anim.NaturalSpeed(clip, footL, footR, transform, true);
        /// <summary>The balls of the feet (the ankles if the rig has none): what stands on the ground in a run.</summary>
        public Transform ToeL => toeL ? toeL : footL;
        public Transform ToeR => toeR ? toeR : footR;
        public Transform FootR => footR;
        public Transform SwordTransform => sword;

        /// <summary>The mesh whose length is swept for hits (the sword, or the lance in the Proving Grounds).</summary>
        public void SetBlade(Transform t)
        {
            blade = t ? t : sword;
            var mesh = blade ? blade.GetComponent<MeshFilter>()?.sharedMesh ?? blade.GetComponent<SkinnedMeshRenderer>()?.sharedMesh : null;
            if (!mesh) return;
            var b = mesh.bounds;
            var axis = b.size.x > b.size.y && b.size.x > b.size.z ? Vector3.right * b.extents.x : b.size.y > b.size.z ? Vector3.up * b.extents.y : Vector3.forward * b.extents.z;
            swordLocalA = b.center - axis; swordLocalB = b.center + axis;
        }

        /// <summary>The weapon whose damage a hit uses: the hunt weapon's own when it has one, else the equipped one.</summary>
        public WeaponDef CurrentWeapon => HuntStyle && Hunt.Set != null && Hunt.Set.weapon != null && Hunt.Set.weapon.baseDamage > 0 ? Hunt.Set.weapon : weapon;

        /// <summary>An arrow struck: counted and reported like a blade hit, flagged as ranged.</summary>
        public void ReportRangedHit(MonsterActor monster, HitInfo hit)
        {
            ReportingRangedHit = true;
            try { BladeHit?.Invoke(monster, hit); } finally { ReportingRangedHit = false; }
            SwingsLanded++;
        }
        float actualSpeed, blockedFor;

        void Move(Vector3 velocity, float dt)
        {
            Velocity = velocity;
            Vector3 delta = velocity * dt;
            Vector3 next = transform.position + delta;
            delta = session.ConstrainMove(transform.position, next) - transform.position;
            delta.y = 0;
            var before = transform.position;
            Body.Move(delta);
            var moved = transform.position - before; moved.y = 0;
            actualSpeed = dt > 0 ? moved.magnitude / dt : 0;
        }

        // ---------- attacks ----------
        public bool TryAttack()
        {
            if (Dead || weapon == null) return false;
            if (Attack.Running)
            {
                // Buffer a follow-up during recovery (or the end of the active window) so combos feel responsive.
                if (Attack.Phase != AttackPhase.Windup && comboIndex + 1 < weapon.combo.Count && Attack.Def.comboWindow > 0)
                { attackBuffered = true; bufferExpires = Time.time + .6f; }
                return false;
            }
            if (Time.time < lockUntil || Time.time < hurtUntil || Dodging) { attackBuffered = true; bufferExpires = Time.time + .25f; return false; }
            comboIndex = 0;
            return Begin(weapon.combo[0]);
        }

        void StartNextAttack()
        {
            if (comboIndex + 1 >= weapon.combo.Count) return;
            if (Begin(weapon.combo[comboIndex + 1])) comboIndex++;
        }

        /// <summary>Hunt moveset: starts a move on the shared deterministic timeline (moves cost no stamina, as in MH).</summary>
        public bool StartMove(AttackDef a)
        {
            if (Dead) return false;
            if (a.staminaCost > 0 && !Stamina.TrySpend(a.staminaCost)) return false;
            castAt = -1;
            Attack.Start(a);
            prevTipValid = false;
            // Claude, 2027-01-01: a charge runs as long as it lasts, its legs at the pace of the ground
            if (Charge(a)) { chargeRate = Mathf.Clamp(((HuntMoveDef)a).travel / Mathf.Max(1, Pace(a.anim)), .6f, 2); chargeSetOff = true; Anim.Play(a.anim, true, chargeRate, true, .1f); }
            else Anim.PlayStrike(a.anim, a.windup + a.active * .5f, hand);
            return true;
        }
        float chargeRate; bool chargeSetOff;
        bool Charge(AttackDef a) => a is HuntMoveDef m && m.travel > 0 && Anim.Packed(Anim.State(a.anim)?.name) && CombatClips.Of(a.anim) == null;

        /// <summary>Hunt roll: in the stick direction; locked on it keeps facing the target and uses the matching
        /// directional roll (left, right, back). Cancels a move once the move allows it (checked by the caller).</summary>
        public bool Roll(Vector3 dir, bool keepFacing) => Roll(dir, keepFacing, 7.2f * .42f, .42f, 25, -1, 1.35f, null, true);

        /// <summary>Roll, lance hop or bow sidestep: <paramref name="distance"/> over <paramref name="time"/>, with
        /// <paramref name="iframes"/> seconds of invulnerability (negative: the hunter's dodge stat). <paramref name="tumble"/>:
        /// a real roll (not a hop, a sidestep or a step): the forward roll plays its dive and tumble.</summary>
        public bool Roll(Vector3 dir, bool keepFacing, float distance, float time, float stamina, float iframes, float clipSpeed, string clipOverride = null, bool tumble = false)
        {
            if (Dead || Dodging) return false;
            if (!Stamina.TrySpend(stamina)) { session.Hud?.Flash("Too tired to roll."); return false; }
            dodgeSpeed = distance / Mathf.Max(.05f, time);
            dodgeTime = time; dodgeKeep = keepFacing; locoVel = Vector3.zero; pivoting = false;   // Claude, 2026-12-09
            CancelActions(); knock = Vector3.zero;
            dodgeDir = dir.sqrMagnitude > .1f ? dir.normalized : (keepFacing ? -transform.forward : transform.forward);
            string clip = "Dodge_Forward";
            if (keepFacing)
            {
                float side = Vector3.Dot(dodgeDir, transform.right), front = Vector3.Dot(dodgeDir, transform.forward);
                clip = Mathf.Abs(side) > Mathf.Abs(front) ? (side > 0 ? "Dodge_Right" : "Dodge_Left") : front < 0 ? "Dodge_Backward" : "Dodge_Forward";
            }
            else transform.rotation = Quaternion.LookRotation(dodgeDir);
            dodgeUntil = Time.time + time;
            evadeStartAt = Time.time;
            invulnFrom = Time.time + .03f;
            invulnUntil = invulnFrom + (iframes >= 0 ? iframes : Stats[Stat.DodgeWindow]);
            string play = clipOverride != null && Anim.Has(clipOverride) ? clipOverride : clip;
            // Claude, 2026-12-09: the hunters' forward roll clip runs up for over a third of its length before it dives, so
            // the hunt's short roll ended in the run-up and never tumbled. Play it from the crouch before the launch to the
            // rise, fitted into the roll's time: load, dive, tumble, up (the knight clip's roll). Only a roll: a lance hop or a
            // bow sidestep forward plays its step from the clip's start. The side rolls' clips are 0.53 s side jumps and play
            // whole in the roll's time; the back clip (0.97 s) has its crouch and push in the part played.
            var rs = HuntStyle && tumble && play == "Dodge_Forward" ? Anim.State(play) : null;
            if (rs != null && rs.length > 1f)
            {
                Anim.Play(play, false, Mathf.Clamp(rs.length * (RollClipTo - RollClipFrom) / time, .5f, 4f), true, .05f);
                rs.time = rs.length * RollClipFrom;
            }
            else Anim.Play(play, false, clipSpeed, true, .05f);
            return true;
        }

        /// <summary>The part of the forward roll clip the hunt's roll plays (normalized): from the crouch before the
        /// launch to the hunter back on its feet (Claude Eyes pose frames of the Tripo hunters' roll, 2026-12-09).</summary>
        public const float RollClipFrom = .36f, RollClipTo = .86f;

        bool Begin(AttackDef a)
        {
            if (!Stamina.TrySpend(a.staminaCost)) { session.Hud?.Flash("Too tired to swing."); return false; }
            FaceTarget();
            Attack.Start(a);
            prevTipValid = false;
            Anim.PlayStrike(a.anim, a.windup + a.active * .5f, hand);
            return true;
        }

        void FaceTarget()
        {
            var target = LockTarget && LockTarget.Alive ? LockTarget : session.NearestMonster(transform.position, 3.2f, transform.forward, 100);
            if (!target) return;
            var d = target.transform.position - transform.position; d.y = 0;
            if (d.sqrMagnitude > .01f) transform.rotation = Quaternion.LookRotation(d);
        }

        void UpdateBlade()
        {
            if (!blade) { BladeBase = transform.position + Vector3.up; BladeTip = BladeBase + transform.forward; return; }
            Vector3 a = blade.TransformPoint(swordLocalA), b = blade.TransformPoint(swordLocalB);
            var equipment = GetComponent<HuntEquipment>();
            Vector3 equippedA, equippedB;
            if (blade == sword && equipment && equipment.TryBlade(out equippedA, out equippedB)) { a = equippedA; b = equippedB; }
            Vector3 grip = hand ? hand.position : a;
            if (Vector3.Distance(a, grip) > Vector3.Distance(b, grip)) { var t = a; a = b; b = t; }
            float reach = Attack.Def != null ? Attack.Def.reach : 1;
            BladeBase = Vector3.Lerp(grip, b, .2f);
            BladeTip = grip + (b - grip) * reach;
        }

        readonly Collider[] overlap = new Collider[24];

        /// <summary>Sweeps the actual blade (and the arc since last frame) during the active window.</summary>
        void SweepBlade()
        {
            UpdateBlade();
            Physics.SyncTransforms();
            float r = Attack.Def.radius;
            var found = new List<Collider>();
            int n = Physics.OverlapCapsuleNonAlloc(BladeBase, BladeTip, r, overlap, Layers.HurtboxMask, QueryTriggerInteraction.Collide);
            for (int i = 0; i < n; i++) found.Add(overlap[i]);
            if (prevTipValid)
            {
                n = Physics.OverlapCapsuleNonAlloc(prevTip, BladeTip, r, overlap, Layers.HurtboxMask, QueryTriggerInteraction.Collide);
                for (int i = 0; i < n; i++) found.Add(overlap[i]);
            }
            prevTip = BladeTip; prevTipValid = true;
            HitTrace.Sweep("hunter", HitTrace.MoveName(Attack.Def), Attack.SwingId, BladeBase, BladeTip, r, found);
            // Closest hurtbox per monster wins, so a swing through helm and ribs strikes once.
            foreach (var group in found.Select(c => c.GetComponent<Hurtbox>()).Where(h => h && h.Owner && h.Owner.Alive).GroupBy(h => h.Owner))
            {
                var monster = group.Key;
                if (!swingHits.TryRegister(Attack.SwingId, monster.InstanceKey)) continue;
                var box = group.OrderBy(h => DistanceToSegment(h.transform.position, BladeBase, BladeTip)).First();
                // A Rend strike that connects tears the open wound its blade passes (within a metre), not only the bone nearest it.
                if (Attack.Def is HuntMoveDef rd && rd.rend && monster.Wounds) { var w0 = monster.Wounds.WoundNear(BladeBase, BladeTip, 1f); if (w0) box = w0; }
                Vector3 point = ClosestOnSegment(box.transform.position, BladeBase, BladeTip);
                var atk = Attack.Def;
                bool crit = Random.value * 100 < Stats[Stat.CritChance];
                HitInfo dealt = default;
                if (monster.HuntRules && atk is HuntMoveDef hm) { monster.PendingStun = hm.koDamage; monster.PendingRend = hm.rend; }
                var w = CurrentWeapon;
                monster.ReceiveHit(box, point, (part, broken) => dealt = DamageMath.PlayerHit(w, atk, Stats, monster.Def, part, broken, crit));
                BladeHit?.Invoke(monster, dealt);
                HitTrace.Landed("hunter", HitTrace.MoveName(atk), Attack.SwingId, monster, box, point, dealt.Damage);
                SwingsLanded++;
                HitLog.Add((Attack.SwingId, monster.InstanceKey));
                if (HitLog.Count > 200) HitLog.RemoveAt(0);
                session.CameraRig.Shake(.12f);
            }
        }

        static Vector3 ClosestOnSegment(Vector3 p, Vector3 a, Vector3 b)
        {
            var ab = b - a;
            float t = Mathf.Clamp01(Vector3.Dot(p - a, ab) / Mathf.Max(1e-5f, ab.sqrMagnitude));
            return a + ab * t;
        }

        static float DistanceToSegment(Vector3 p, Vector3 a, Vector3 b) => Vector3.Distance(p, ClosestOnSegment(p, a, b));

        // ---------- dodge ----------
        public bool TryDodge(Vector3 dir)
        {
            if (Dead || Dodging || Time.time < hurtUntil) return false;
            if (Attack.Committed) return false;  // committed swings cannot be cancelled; recovery can
            if (!Stamina.TrySpend(25)) { session.Hud?.Flash("Too tired to dodge."); return false; }
            Attack.Cancel(); attackBuffered = false; comboIndex = 0; castAt = -1;
            dodgeDir = dir.sqrMagnitude > .1f ? dir.normalized : transform.forward;
            transform.rotation = Quaternion.LookRotation(dodgeDir);
            dodgeSpeed = 7.2f;
            dodgeUntil = Time.time + .42f;
            invulnFrom = Time.time + .03f;
            invulnUntil = invulnFrom + Stats[Stat.DodgeWindow];
            Anim.Play("Dodge_Forward", false, 1.35f, true, .05f);
            return true;
        }

        // ---------- spells ----------
        public bool TryCast()
        {
            if (Dead || Attack.Committed || Dodging || castAt > 0 || Time.time < hurtUntil) return false;
            var core = session.Core;
            if (!core.Db.Spells.TryGetValue(SelectedSpell, out var spell)) return false;
            if (!string.IsNullOrEmpty(spell.requiresSkill) && !core.State.player.skills.Contains(spell.requiresSkill)) { session.Hud?.Flash("You have not learned " + spell.name + "."); return false; }
            if (Time.time < SpellReadyAt) { session.Hud?.Flash(spell.name + " is not ready."); return false; }
            if (Magic < spell.magicCost) { session.Hud?.Flash("Not enough magic."); return false; }
            if (!Stamina.TrySpend(spell.staminaCost)) { session.Hud?.Flash("Too tired to cast."); return false; }
            Attack.Cancel();
            Magic -= spell.magicCost;
            SpellReadyAt = Time.time + spell.cooldown;
            FaceTarget();
            lockUntil = Time.time + spell.castTime + .18f;
            castAt = Time.time + spell.castTime;
            Anim.PlayStrike(spell.anim, spell.castTime, hand);
            return true;
        }

        void Launch()
        {
            var spell = session.Core.Db.Spells[SelectedSpell];
            Vector3 origin = (hand ? hand.position : transform.position + Vector3.up * 1.1f) + transform.forward * .3f;
            var target = LockTarget && LockTarget.Alive ? LockTarget : session.NearestMonster(transform.position, 16, transform.forward, 70);
            Vector3 dir = target ? (target.AimPoint.position - origin).normalized : transform.forward;
            Projectile.Fire(session, spell, origin, dir, Stats);
        }

        public void CycleSpell()
        {
            var known = session.Core.Db.Spells.Values.Where(s => string.IsNullOrEmpty(s.requiresSkill) || session.Core.State.player.skills.Contains(s.requiresSkill)).Select(s => s.id).ToList();
            if (known.Count < 2) return;
            SelectedSpell = known[(known.IndexOf(SelectedSpell) + 1) % known.Count];
            session.Hud?.Flash("Spell: " + session.Core.Db.Spells[SelectedSpell].name);
        }

        // ---------- items ----------
        public void UseHotbar(int slot)
        {
            var bar = session.Core.State.player.hotbar;
            if (slot >= bar.Count || string.IsNullOrEmpty(bar[slot])) return;
            if (Attack.Committed || Dodging || Dead) return;
            var r = session.Core.Inventory.Use(bar[slot], this);
            if (r.Ok) LastItemAt = Time.time;
            if (!r.Ok) session.Hud?.Flash(r.Reason);
        }

        public Result CanConsume(ItemDef item)
        {
            if (item.heal > 0 && Health >= Stats[Stat.MaxHealth] && item.restoreStamina <= 0) return Result.Fail("Already at full health.");
            return Result.Success;
        }

        public void Consume(ItemDef item)
        {
            if (item.curePoison) GetComponent<VenomStatus>()?.Clear();
            Health = Mathf.Min(Stats[Stat.MaxHealth], Health + item.heal);
            Magic = Mathf.Min(Stats[Stat.MaxMagic], Magic + item.restoreMagic);
            Stamina.Current = Mathf.Min(Stamina.Max, Stamina.Current + item.restoreStamina);
            Attack.Cancel();
            if (HuntStyle) { lockUntil = Time.time + 1f; Anim.Play("Use_Item", false, 1.2f, true); }   // drinking roots you, as in MH
            else { lockUntil = Time.time + .55f; Anim.Play("Interact", false, 1.6f, true); }
            WorldKit.Burst(transform.position + Vector3.up, new Color(.4f, .9f, .4f));
            WorldKit.Sound(transform.position, "chime", .2f);
        }

        // ---------- lock-on ----------
        public void ToggleLock()
        {
            if (LockTarget) { LockTarget = null; return; }
            var cam = session.CameraRig.Camera.transform;
            LockTarget = session.NearestMonster(transform.position, 16, Vector3.ProjectOnPlane(cam.forward, Vector3.up), 75)
                ?? session.NearestMonster(transform.position, 10, transform.forward, 180);
            if (!LockTarget) session.Hud?.Flash("No target in view.");
        }

        // ---------- taking damage ----------
        /// <summary>Riding, the hunter's own collider is off (the mount carries them): does a blow swept from a to b
        /// (radius r) reach the rider or the mount's body? (A blow on the mount throws the rider.)</summary>
        public bool RiddenHitBy(Vector3 a, Vector3 b, float r)
        {
            if (!Riding || !Mount) return false;
            var rider = transform.position + Vector3.up * 1.1f;
            var mount = Mount.transform.position + Vector3.up * .9f * HoundCompanion.Size;
            return SegmentDistance(rider, a, b) <= r + .45f || SegmentDistance(mount, a, b) <= r + .7f * HoundCompanion.Size;
        }

        static float SegmentDistance(Vector3 p, Vector3 a, Vector3 b)
        {
            var ab = b - a; float t = ab.sqrMagnitude < 1e-6f ? 0 : Mathf.Clamp01(Vector3.Dot(p - a, ab) / ab.sqrMagnitude);
            return Vector3.Distance(p, a + ab * t);
        }

        public bool Overlaps(Vector3 center, float radius)
        {
            Vector3 p = transform.position; p.y = 0; center.y = 0;
            return Vector3.Distance(p, center) <= radius + Body.radius;
        }

        public void ReceiveHit(MonsterAttackDef attack, Vector3 from)
        {
            if (Dead) return;
            if (Invulnerable)
            {
                LastDodgeEvade = Time.time;
                // Hunt combat: dodged at the last moment is a perfect evade (once per evasion).
                if (HuntStyle && Dodging && LastPerfectEvade < evadeStartAt && Time.time - LastPerfectEvade >= PerfectEvade.Cooldown && PerfectEvade.Is(Time.time - evadeStartAt, true)) { PerfectDodge(); return; }
                session.Hud?.Flash("Evaded!");
                return;
            }
            if (Time.time < hurtUntil - .2f) return;
            if (Riding) Mount.RiderHit();   // thrown from the saddle, then hit as usual
            if (HuntStyle && Hunt.TryGuard(attack, from)) return;
            dodgeUntil = 0;                    // struck after the i-frames: the evasion's slide ends with the blow
            var core = session.Core;
            float dmg = DamageMath.MonsterHit(attack, Stats[Stat.Defense], core.Stats.PlayerResistances());
            Health -= dmg;
            WorldKit.Burst(transform.position + Vector3.up * 1.1f, new Color(.8f, .15f, .08f));
            WorldKit.Sound(transform.position, "hit", .35f);
            session.CameraRig.Shake(.25f);
            Attack.Cancel(); attackBuffered = false; comboIndex = 0; castAt = -1;
            if (Health <= 0)
            {
                Health = 0; Dead = true; deathAt = Time.time; LockTarget = null;
                Anim.Play(HuntStyle ? Hunt.DeathClip : "Death_A", false, 1, true, .05f);
                return;
            }
            GamePad.Rumble(.7f, .45f, .25f);
            var away = transform.position - from; away.y = 0;
            if (HuntStyle) { Hunt.React(Reactions.For(attack, dmg), away.sqrMagnitude > .01f ? away.normalized : -transform.forward); return; }
            hurtUntil = Time.time + .42f;
            if (away.sqrMagnitude > .01f) knock = away.normalized * KnockSpeed;   // 0.25 m pushed over 0.2 s, not one frame
            Anim.Play("Hit_A", false, 1.3f, true, .05f);
        }

        void PerfectDodge()
        {
            PerfectEvades++;
            LastPerfectEvade = Time.time;
            Stamina.Restore(PerfectEvade.Stamina);
            TimeWarp.Slow(PerfectEvade.SlowScale, PerfectEvade.SlowSeconds);
            Vector3 at = transform.position + Vector3.up * 1.1f;
            WorldKit.Burst(at, new Color(.7f, .9f, 1f), 22);
            WorldKit.Sound(at, "chime", .45f);
            GamePad.Rumble(.25f, .6f, .12f);
            session.Hud?.Flash("Perfect evade!  Stamina +" + PerfectEvade.Stamina.ToString("0"));
        }

        /// <summary>A boss's roar: no damage, but a hunter caught in it covers their ears for a moment. A roll's i-frames
        /// evade it (a well-timed one is a perfect evade), a raised shield guards it, the katana's counters catch it.</summary>
        public void Roared(MonsterAttackDef roar, Vector3 from)
        {
            if (Dead) return;
            if (Invulnerable)
            {
                LastDodgeEvade = Time.time;
                if (HuntStyle && Dodging && LastPerfectEvade < evadeStartAt && Time.time - LastPerfectEvade >= PerfectEvade.Cooldown && PerfectEvade.Is(Time.time - evadeStartAt, true)) { PerfectDodge(); return; }
                session.Hud?.Flash("Evaded the roar!");
                return;
            }
            if (Riding) { Mount.RiderHit(); }
            if (HuntStyle && Hunt.TryGuard(roar, from)) return;
            dodgeUntil = 0;
            CancelActions();
            if (HuntStyle) { Hunt.React(HitReaction.Roar, Vector3.zero, roar.roarTime); return; }
            hurtUntil = Time.time + roar.roarTime;
            Anim.Play("Block", false, 1, true, .05f);
        }

        public void TakeVenomDamage(float damage) {
            if (Dead || damage <= 0) return;
            Health = Mathf.Max(0, Health - damage);
            if (Health <= 0)
            {
                if (Mount) Mount.Dismount();       // dying in the saddle: off the mount, so the defeat runs as anywhere else
                Dead = true; deathAt = Time.time; LockTarget = null; Attack.Cancel(); Anim.Play(HuntStyle ? Hunt.DeathClip : "Death_A", false, 1, true, .05f);
            }
        }

        public void Revive(Vector3 position, float yaw)
        {
            if (Mount) Mount.Dismount();
            Dead = false; deathAt = -1;
            GetComponent<VenomStatus>()?.Clear();
            Teleport(position, yaw);
            Health = Stats[Stat.MaxHealth]; Stamina.Current = Stamina.Max; Magic = Stats[Stat.MaxMagic];
            Attack.Cancel(); hurtUntil = 0; lockUntil = 0;
            Anim.Play("Idle", true, 1, true);
        }

        /// <summary>Climbs onto the hound: parented to its saddle bone, seated pose, no own movement or collision.</summary>
        public void BeginRide(HoundCompanion hound)
        {
            CancelActions(); knock = Vector3.zero;
            Mount = hound;
            rideParent = transform.parent;
            Body.enabled = false;
            // Seat height: how high the hips sit above the feet in the riding pose, measured from the clip itself.
            if (rideHipsHeight <= 0)
            {
                var hips = WorldKit.Find(Visual, "hips");
                var st = Anim.State("Ride_Idle");
                if (hips && st != null)
                {
                    foreach (AnimationState other in Anim.Anim) other.enabled = false;
                    st.enabled = true; st.weight = 1; st.time = 0; Anim.Anim.Sample();
                    rideHipsHeight = hips.position.y - transform.position.y;
                    st.enabled = false;
                }
                if (rideHipsHeight <= 0) rideHipsHeight = .55f;
            }
            var seat = hound.Saddle ? hound.Saddle : hound.transform;
            transform.SetParent(seat, false);
            transform.localScale = new Vector3(1 / Mathf.Max(1e-4f, seat.lossyScale.x), 1 / Mathf.Max(1e-4f, seat.lossyScale.y), 1 / Mathf.Max(1e-4f, seat.lossyScale.z));
            transform.rotation = Quaternion.LookRotation(Vector3.ProjectOnPlane(hound.transform.forward, Vector3.up));
            transform.position = seat.position + Vector3.down * (rideHipsHeight - .08f);
            Anim.Play("Ride_Idle", true, 1, true, .1f);
        }

        /// <summary>Gets down at <paramref name="p"/>, facing <paramref name="yaw"/>.</summary>
        public void EndRide(Vector3 p, float yaw)
        {
            if (!Mount) return;
            Mount = null;
            transform.SetParent(rideParent, false);
            transform.localScale = Vector3.one;
            Teleport(p, yaw);
            Anim.Play("Idle", true, 1, true, .1f);
        }

        public void Teleport(Vector3 p, float yaw)
        {
            knock = Vector3.zero;
            Body.enabled = false;
            transform.SetPositionAndRotation(p, Quaternion.Euler(0, yaw, 0));
            Body.enabled = true;
            vertical = 0; LockTarget = null;
            locoVel = Vector3.zero; pivoting = false; lastYaw = yaw; lastLocoSpeed = 0; leanRoll = leanPitch = leanRollVel = leanPitchVel = 0;   // Claude, 2026-12-09
        }

        public void InterruptForMenu()
        {
            attackBuffered = false;
            if (!Attack.Committed) Attack.Cancel();
        }
    }
}
