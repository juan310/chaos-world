using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace FH.Game
{
    /// <summary>Plays the KayKit authored clips through the legacy Animation component (as the sample did)
    /// and measures clip properties so gameplay timing can drive playback speed, not the other way round.</summary>
    public class AnimationDriver
    {
        public readonly Animation Anim;
        public string Current = "";
        readonly Dictionary<string, float> peakCache = new Dictionary<string, float>();
        readonly Dictionary<string, float> strideCache = new Dictionary<string, float>();
        static readonly HashSet<string> Logged = new HashSet<string>();
        readonly HashSet<string> pack = new HashSet<string>();

        public AnimationDriver(Transform visual, string resource)
        {
            Anim = visual.GetComponentInChildren<Animation>();
            if (!Anim) Anim = visual.gameObject.AddComponent<Animation>();
            // Claude, 2026-12-09: the model's clip pack (Models/<model>_Clips: skeleton and clips only, Tools/slim/clip_pack.py)
            // goes in first, so its clips replace the model's own of the same name (the hunters' fixed run, without
            // rebuilding the body)
            int packed = 0; model = resource;
            foreach (var res in new[] { "Models/" + resource + "_Clips", "Models/" + resource })
                foreach (var clip in Resources.LoadAll<AnimationClip>(res))
                {
                    if (clip.name.StartsWith("__preview")) continue;
                    if (!res.EndsWith("_Clips") && pack.Contains(Plain(clip.name))) continue;
                    clip.legacy = true;
                    // the model comes with its own clips already on it: a pack clip takes the place of the one of its name
                    // (Claude, 2027-01-01: until now only the pack's new names were used, the rest were left out silently)
                    if (res.EndsWith("_Clips") && !pack.Contains(Plain(clip.name)))
                        foreach (var own in Anim.Cast<AnimationState>().Where(x => Plain(x.name) == Plain(clip.name)).Select(x => x.name).ToList()) Anim.RemoveClip(own);
                    if (Anim.GetClip(clip.name) == null) { Anim.AddClip(clip, clip.name); if (res.EndsWith("_Clips")) { packed++; pack.Add(Plain(clip.name)); } }
                }
            if (packed > 0 && Logged.Add(resource)) Debug.Log("FH_CLIPPACK " + resource + ": " + packed + " clip(s) from its pack");
            Anim.cullingType = AnimationCullingType.AlwaysAnimate;
        }

        // ---------------- Claude, 2027-01-01: the fighting clips ----------------
        readonly string model;
        static string Plain(string clip) { int bar = clip.LastIndexOf('|'); return bar >= 0 ? clip.Substring(bar + 1) : clip; }
        /// <summary>The body's pack brought this clip (an older body keeps its own clip of the same name, with its own timing).</summary>
        public bool Packed(string clip) => !string.IsNullOrEmpty(clip) && pack.Contains(Plain(clip));
        /// <summary>Eases one-shot moves into one another (slim hunters); null on every other body, which cross-fades as before.</summary>
        public PoseCarry Carry;
        /// <summary>Clips that stand in for others while a weapon is out: the ready stance for "Idle", the lance's own guard.</summary>
        public readonly Dictionary<string, string> Stances = new Dictionary<string, string>();
        string Stance(string name) => name != null && Stances.TryGetValue(name, out var s) && Has(s) ? s : name;
        /// <summary>The stances and guards (loops a weapon is held in, not strides).</summary>
        static readonly HashSet<string> Held = new HashSet<string> { "Idle_Combat", "2H_Melee_Idle", "Lance_Idle", "Lance_Guard", "Bow_Idle", "Blocking", "Katana_Iai" };
        bool oneShot, holding;
        static readonly HashSet<string> Strides = new HashSet<string> { "Walking_A", "Walking_Backwards", "Running_A", "Running_Strafe_Left", "Running_Strafe_Right", "Hunt_Jog", "Hunt_Sprint", "Gait_Walk", "Gait_Jog", "Gait_Sprint" };
        /// <summary>A walking or running clip plays (arms free for what they hold).</summary>
        public bool Striding { get; private set; }
        /// <summary>Puts the body in one moment of a clip, lets <paramref name="look"/> measure it, and puts everything back.</summary>
        public void Sampled(string name, float normalized, System.Action look)
        {
            var st = State(name); if (st == null) return;
            var saved = SavePose();
            st.enabled = true; st.weight = 1; st.time = st.length * normalized; Anim.Sample();
            look();
            st.enabled = false; RestorePose(saved);
        }

        /// <summary>The attack clip being played, with its steps (null for clips without any): it lives until another clip starts.</summary>
        public CombatClips.Row Strike { get; private set; }
        AnimationState strikeState; float strikeStep, stepScale = 1;
        /// <summary>A fighting clip still has some of its recovery to play.</summary>
        /// <summary>A hit taken, a roll, a dash or a get-up made for the game still has its way back into the stance to play (any input cuts it short).</summary>
        public bool Settling
        {
            get
            {
                if (!oneShot || !Packed(Current) || !Plain(Current).StartsWith("Hunt_")) return false;
                string c = Plain(Current); if (!(c.StartsWith("Hunt_Roll_") || c.StartsWith("Hunt_Dash_") || c.StartsWith("Hunt_Flinch_") || c.StartsWith("Hunt_Reel_") || c.StartsWith("Hunt_GetUp_") || c.StartsWith("Hunt_Cower_"))) return false;
                var st = Anim[Current]; return st != null && st.enabled && st.time < st.length - .02f;
            }
        }
        public bool Striking => Strike != null && strikeState != null && strikeState.enabled && strikeState.time < strikeState.length - .02f;
        float snapFrom;
        /// <summary>Once a frame: from the end of the wind-up the blow goes at its own speed.</summary>
        public void Pace()
        {
            if (snapFrom <= 0 || Strike == null || strikeState == null || Frozen || strikeState.time < snapFrom) return;
            strikeState.time = snapFrom + (strikeState.time - snapFrom) / Mathf.Max(.05f, strikeState.speed);
            strikeState.speed = 1; snapFrom = 0;
        }
        /// <summary>Metres the body moved forward in the attack clip since the last call (zero when none plays).</summary>
        public float TakeSteps()
        {
            if (Strike == null || strikeState == null || !strikeState.enabled) return 0;
            float now = CombatClips.StepAt(Strike, strikeState.time), d = now - strikeStep; strikeStep = now;
            return d * stepScale;
        }
        /// <summary>Metres the attack clip under way has gone forward when its blow lands.</summary>
        public float StrikeReach => Strike == null ? 0 : CombatClips.StepAt(Strike, Strike.impact) * stepScale;
        /// <summary>The steps of the clip under way are left out (a slash that is carried sideways instead).</summary>
        public void DropSteps() => stepScale = 0;
        float bodyScale;
        float BodyScale()
        {
            if (bodyScale > 0) return bodyScale;
            Transform a = WorldKit.Find(Anim.transform, "upperleg.l"), b = WorldKit.Find(Anim.transform, "lowerleg.l"); float made = CombatClips.Thigh(model);
            return bodyScale = a && b && made > .01f ? Vector3.Distance(a.position, b.position) / made : 1;
        }

        public AnimationState State(string needle)
        {
            if (string.IsNullOrEmpty(needle)) return null;
            return Anim.Cast<AnimationState>().Where(s => s.name.EndsWith(needle)).OrderBy(s => s.name.Length).FirstOrDefault()
                ?? Anim.Cast<AnimationState>().FirstOrDefault(s => s.name.Contains(needle));
        }

        public bool Has(string name) => State(name) != null;
        public float Length(string name) => State(name)?.length ?? .7f;

        public void Play(string name, bool loop = true, float speed = 1, bool restart = false, float fade = .12f)
        {
            var st = State(Stance(name));
            if (st == null) return;
            st.wrapMode = loop ? WrapMode.Loop : WrapMode.ClampForever;
            st.speed = speed;
            if (Current == st.name && !restart) return;
            Strike = null; strikeState = null;
            // Claude, 2027-01-01: into and out of a one-shot move, a stance or a guard the pose is carried (PoseCarry);
            // from one stride to another the clips cross-fade as before
            bool held = loop && Held.Contains(Plain(st.name)) && Packed(st.name);
            if (Carry && Carry.isActiveAndEnabled && (!loop || oneShot || held || holding))
            {
                Carry.Begin(fade, held || (!loop && Packed(st.name) && CombatClips.Of(st.name) != null));
                if (restart || !st.enabled) st.time = 0;
                Anim.Play(st.name);
            }
            else
            {
                if (restart) st.time = 0;
                Anim.CrossFade(st.name, fade);
            }
            oneShot = !loop; holding = held;
            Current = st.name; Striding = Strides.Contains(Plain(st.name));
        }

        /// <summary>The current clip is <paramref name="clip"/> and has played to its end. One-shots clamp on their last
        /// frame, so `Animation.isPlaying` stays true for them; their own time is the test.</summary>
        public bool Finished(string clip)
        {
            clip = Stance(clip);
            if (!Current.EndsWith(clip)) return false;
            var st = State(clip);
            return st == null || !st.enabled || st.normalizedTime >= 1;
        }

        readonly Dictionary<AnimationState, float> frozenSpeeds = new Dictionary<AnimationState, float>();
        public bool Frozen { get; private set; }

        /// <summary>Hitstop: stops every playing clip where it is, and resumes each at its own speed.</summary>
        public void Freeze(bool on)
        {
            if (on == Frozen) return;
            Frozen = on;
            if (on) { frozenSpeeds.Clear(); foreach (AnimationState s in Anim) if (s.enabled) { frozenSpeeds[s] = s.speed; s.speed = 0; } }
            else { foreach (var kv in frozenSpeeds) if (kv.Key) kv.Key.speed = kv.Value; frozenSpeeds.Clear(); }
        }

        /// <summary>Plays a one-shot backwards from its end (a fall played in reverse is a get-up).</summary>
        public void PlayReverse(string name, float speed = 1, float fade = .1f)
        {
            var st = State(name);
            if (st == null) return;
            Strike = null; strikeState = null; oneShot = true;
            st.wrapMode = WrapMode.ClampForever; st.speed = -Mathf.Abs(speed); st.time = st.length;
            Anim.CrossFade(st.name, fade);
            Current = st.name; Striding = Strides.Contains(Plain(st.name));
        }

        /// <summary>Shows one frame of a clip and keeps it there (a charge-up holds the raised sword).</summary>
        public void Hold(string name, float normalized, float fade = .1f)
        {
            var st = State(name);
            if (st == null) return;
            Strike = null; strikeState = null; oneShot = true;
            st.wrapMode = WrapMode.ClampForever; st.speed = 0; st.time = st.length * normalized;
            if (Current != st.name) Anim.CrossFade(st.name, fade);
            Current = st.name; Striding = Strides.Contains(Plain(st.name));
        }

        /// <summary>Plays a one-shot so that its fastest motion (the strike) lands at <paramref name="impactAt"/> seconds.</summary>
        public void PlayStrike(string name, float impactAt, Transform tracked, float fade = .08f)
        {
            if (State(name) == null) name = CombatClips.Stock(name);      // a body without the new clips (the test body) swings the old ones
            var st = State(name);
            if (st == null) return;
            // Claude, 2027-01-01: the clips made for the game know when their blow lands; played on the move's time, with the
            // hunter carried along their own steps
            var row = Packed(st.name) ? CombatClips.Of(st.name) : null;
            if (row != null && row.impact > 0)
            {
                // a longer wind-up slows the wind-up only: the last tenth of a second into the blow keeps its own speed, and
                // so does the follow-through (slow back, quick down, the way a real blow goes)
                const float snap = .1f; float lead = row.impact - snap; bool eased = impactAt > row.impact && lead > .03f;
                Play(name, false, eased ? lead / (impactAt - snap) : row.impact / Mathf.Max(.05f, impactAt), true, .1f);
                Strike = row; strikeState = State(name); strikeStep = CombatClips.StepAt(row, 0); stepScale = BodyScale(); snapFrom = eased ? lead : 0;
                return;
            }
            float peak = PeakTime(name, tracked);
            float speed = Mathf.Clamp(peak * st.length / Mathf.Max(.05f, impactAt), .45f, 2.6f);
            Play(name, false, speed, true, fade);
        }

        /// <summary>Normalized time of the tracked bone's fastest movement in a clip (the swing's impact).</summary>
        public float PeakTime(string name, Transform tracked)
        {
            if (peakCache.TryGetValue(name, out var cached)) return cached;
            var st = State(name);
            if (st == null || tracked == null) return .45f;
            var root = Anim.transform;
            var saved = SavePose();
            float best = 0, bestT = .45f;
            Vector3 prev = Vector3.zero;
            const int steps = 40;
            st.enabled = true; st.weight = 1;
            for (int i = 0; i <= steps; i++)
            {
                st.time = st.length * i / steps;
                Anim.Sample();
                var p = root.InverseTransformPoint(tracked.position);
                if (i > 0)
                {
                    float v = (p - prev).magnitude;
                    float t = (i - .5f) / steps;
                    if (v > best && t > .1f && t < .9f) { best = v; bestT = t; }
                }
                prev = p;
            }
            st.enabled = false;
            RestorePose(saved);
            peakCache[name] = bestT;
            return bestT;
        }

        /// <summary>Ground speed implied by a locomotion clip, measured from foot travel in character space.</summary>
        public float NaturalSpeed(string name, Transform footL, Transform footR, Transform space, bool plantedFeet = false)
        {
            if (strideCache.TryGetValue(name, out var cached)) return cached;
            var st = State(name);
            if (st == null || footL == null || footR == null) return 0;
            var saved = SavePose();
            int N = plantedFeet ? 48 : 32;   // the default keeps the original 33 samples exactly
            var z = new float[2, N + 1]; var y = new float[2, N + 1];
            st.enabled = true; st.weight = 1;
            for (int i = 0; i <= N; i++)
            {
                st.time = st.length * i / N;
                Anim.Sample();
                for (int f = 0; f < 2; f++)
                {
                    var p = space.InverseTransformPoint((f == 0 ? footL : footR).position);
                    z[f, i] = p.z * space.lossyScale.z; y[f, i] = p.y * space.lossyScale.y;
                }
            }
            st.enabled = false;
            RestorePose(saved);
            // plantedFeet (IK-planted clips such as the Briarhound's): planted feet (within 2 cm of their lowest point) sweep
            // backwards at the ground speed the clip was authored for, whatever share of the cycle a foot is down.
            float sum = 0; int n = 0, dt = 0;
            float stride = 0;
            for (int f = 0; f < 2; f++)
            {
                float low = 1e9f, min = 1e9f, max = -1e9f;
                for (int i = 0; i <= N; i++) { low = Mathf.Min(low, y[f, i]); min = Mathf.Min(min, z[f, i]); max = Mathf.Max(max, z[f, i]); }
                stride += (max - min) * .5f;
                for (int i = 0; i < N; i++)
                    if (y[f, i] < low + .02f && y[f, i + 1] < low + .02f && z[f, i + 1] < z[f, i]) { sum += z[f, i] - z[f, i + 1]; dt++; n++; }
            }
            // Default (the hunter's and the monsters' clips, unchanged): each foot sweeps its stride over about half the cycle.
            float speed = plantedFeet && n >= 6 ? sum / (dt * st.length / N) : stride / (st.length * .5f);
            strideCache[name] = speed;
            return speed;
        }

        /// <summary>Claude, 2027-01-01: the ground speed a captured step clip was made for, whichever way it goes (forward, back or
        /// aside): how fast the planted foot (within 2 cm of its lowest point) slides under the body, on the flat.</summary>
        public float GroundSpeed(string name, Transform footL, Transform footR, Transform space)
        {
            string key = name + "#ground";
            if (strideCache.TryGetValue(key, out var cached)) return cached;
            var st = State(name);
            if (st == null || footL == null || footR == null) return 0;
            var saved = SavePose();
            const int N = 48; var p = new Vector3[2, N + 1];
            st.enabled = true; st.weight = 1;
            for (int i = 0; i <= N; i++)
            {
                st.time = st.length * i / N; Anim.Sample();
                for (int f = 0; f < 2; f++) p[f, i] = Vector3.Scale(space.InverseTransformPoint((f == 0 ? footL : footR).position), space.lossyScale);
            }
            st.enabled = false; RestorePose(saved);
            float sum = 0; int n = 0;
            for (int f = 0; f < 2; f++)
            {
                float low = 1e9f; for (int i = 0; i <= N; i++) low = Mathf.Min(low, p[f, i].y);
                int had = n;
                for (float near = .02f; near < .07f && n - had < 3; near += .015f)       // (a short touch of the ground may hold fewer samples)
                    for (int i = 0; i < N; i++)
                        if (p[f, i].y < low + near && p[f, i + 1].y < low + near) { var d = p[f, i + 1] - p[f, i]; d.y = 0; sum += d.magnitude; n++; }
            }
            float speed = n > 0 ? sum / (n * st.length / N) : 0;
            if (Logged.Add(model + key)) Debug.Log("FH_GROUND " + model + " " + name + ": made for " + speed.ToString("0.00") + " m/s (" + n + " samples, " + st.length.ToString("0.00") + " s, " + footL.name + ")"
                + " L " + string.Join(" ", Enumerable.Range(0, N + 1).Select(i => (p[0, i].y * 100).ToString("0") + "/" + (p[0, i].z * 100).ToString("0"))) + " R " + string.Join(" ", Enumerable.Range(0, N + 1).Select(i => (p[1, i].y * 100).ToString("0") + "/" + (p[1, i].z * 100).ToString("0"))));
            strideCache[key] = speed; return speed;
        }

        // Sampling must isolate one clip: any other enabled state would blend in and distort the measurement.
        List<(AnimationState, bool, float, float)> savedStates;
        List<(Transform, Vector3, Quaternion)> SavePose()
        {
            savedStates = Anim.Cast<AnimationState>().Select(s => (s, s.enabled, s.weight, s.time)).ToList();
            foreach (var (s, _, _, _) in savedStates) { s.enabled = false; s.weight = 0; }
            return Anim.GetComponentsInChildren<Transform>().Select(t => (t, t.localPosition, t.localRotation)).ToList();
        }
        void RestorePose(List<(Transform, Vector3, Quaternion)> pose)
        {
            foreach (var (t, p, r) in pose) { t.localPosition = p; t.localRotation = r; }
            foreach (var (s, en, w, time) in savedStates) { s.enabled = en; s.weight = w; s.time = time; }
        }
    }
}
