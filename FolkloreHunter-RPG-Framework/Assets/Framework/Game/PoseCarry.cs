using UnityEngine;

namespace FH.Game
{
    /// <summary>Claude, 2027-01-01. Carries the hunter from one move into the next. The engine's own cross-fade turns every
    /// joint of the arm on its own, so between two fighting poses the weapon swung up to 140 degrees off its way, and a move
    /// that follows itself had no fade at all. Here the pose at the change is kept and eased into the new clip: the joints turn
    /// the short way, but each arm is led by its hand (its place and turn seen from the chest), the weapon's line goes the
    /// short way round, and a left hand that holds the same handle before and after stays on it.
    /// The feet step: a foot that the next move wants elsewhere is picked up and put down there instead of skating, first the
    /// one with the longer way, then the other. The same as carry() in the combat lab, where every move-to-move change was measured.</summary>
    [DefaultExecutionOrder(-100)]   // right after the animation, before the lean, the fingers, the hair and the camera
    public class PoseCarry : MonoBehaviour
    {
        static readonly string[] Bones =
        {
            "root", "hips", "spine", "chest", "UpperChest", "neck", "Neck_Twist_A", "head", "shoulder.l", "shoulder.r", "upperarm.l", "lowerarm.l", "hand.l", "upperarm.r", "lowerarm.r", "hand.r",
            "upperleg.l", "lowerleg.l", "foot.l", "toes.l", "upperleg.r", "lowerleg.r", "foot.r", "toes.r"
        };

        struct Arm { public Transform Up, Lo, Hand; public Vector3 Blade; public Vector3 P, E, GripP; public Quaternion R, GripR; }

        Transform[] bones; Vector3[] fromP, clipP, outP; Quaternion[] fromR, clipR, outR; bool wrote;
        Transform chest; Arm r, l; bool gripFrom;
        float time, length;
        AnimationDriver driver;

        struct Leg { public Transform Up, Lo, Foot; public Vector3 From, Shown; public Quaternion FromR, ShownR; public float Start, End, Lift; }
        Leg legR, legL; bool stepping, planned, shown;
        const float StepSpeed = 3.4f, StepMax = .2f;        // metres a second a stepping foot goes at least, seconds one step takes at most

        /// <summary>After the pose of this frame is final (attack steps are taken here, in time with what is shown).</summary>
        public System.Action Posed;
        public bool Carrying => time < length;
        public int Changes { get; private set; }

        /// <summary>Put on a slim hunter's body; null when it lacks the skeleton.</summary>
        public static PoseCarry Attach(AnimationDriver driver, Transform visual)
        {
            if (!visual || !WorldKit.Find(visual, "upperarm.r") || !WorldKit.Find(visual, "chest")) return null;
            var c = visual.GetComponent<PoseCarry>(); if (!c) c = visual.gameObject.AddComponent<PoseCarry>();
            return c.Init(driver, visual) ? c : null;
        }

        bool Init(AnimationDriver d, Transform v)
        {
            driver = d; time = length = 0; stepping = shown = false;
            var list = new System.Collections.Generic.List<Transform>();
            foreach (var n in Bones) { var t = WorldKit.Find(v, n); if (t && t.name == n && !list.Contains(t)) list.Add(t); }
            bones = list.ToArray(); fromP = new Vector3[bones.Length]; fromR = new Quaternion[bones.Length]; wrote = false;
            clipP = new Vector3[bones.Length]; clipR = new Quaternion[bones.Length]; outP = new Vector3[bones.Length]; outR = new Quaternion[bones.Length];
            chest = WorldKit.Find(v, "chest");
            legR = new Leg { Up = WorldKit.Find(v, "upperleg.r"), Lo = WorldKit.Find(v, "lowerleg.r"), Foot = WorldKit.Find(v, "foot.r") };
            legL = new Leg { Up = WorldKit.Find(v, "upperleg.l"), Lo = WorldKit.Find(v, "lowerleg.l"), Foot = WorldKit.Find(v, "foot.l") };
            return Side(v, "r", ref r) && Side(v, "l", ref l) && legR.Up && legR.Lo && legR.Foot && legL.Up && legL.Lo && legL.Foot;
        }

        static bool Side(Transform v, string s, ref Arm a)
        {
            a.Up = WorldKit.Find(v, "upperarm." + s); a.Lo = WorldKit.Find(v, "lowerarm." + s); a.Hand = WorldKit.Find(v, "hand." + s);
            var slot = WorldKit.Find(v, "handslot." + s);
            if (!a.Up || !a.Lo || !a.Hand || !slot) return false;
            a.Blade = a.Hand.InverseTransformDirection(slot.up).normalized;      // the held piece's line, fixed in the hand
            return true;
        }

        /// <summary>Keeps the pose shown now and eases out of it over <paramref name="seconds"/>; with <paramref name="steps"/>
        /// the feet walk to where the new move has them.</summary>
        public void Begin(float seconds, bool steps = false)
        {
            stepping = steps && shown; planned = false;
            if (stepping) { Stand(ref legR); Stand(ref legL); }
            for (int i = 0; i < bones.Length; i++) { fromP[i] = bones[i].localPosition; fromR[i] = bones[i].localRotation; }
            Seen(ref r); Seen(ref l);
            l.GripP = r.Hand.InverseTransformPoint(l.Hand.position); l.GripR = Quaternion.Inverse(r.Hand.rotation) * l.Hand.rotation;
            gripFrom = Gripping();
            time = 0; length = Mathf.Max(.01f, seconds); Changes++; wrote = false;
        }

        public void Stop() { length = 0; stepping = false; }

        /// <summary>Where the foot was last seen on the ground (the hunter may have turned since); after a teleport, where it is.</summary>
        static void Stand(ref Leg g)
        {
            bool near = (g.Shown - g.Foot.position).sqrMagnitude < 1;
            g.From = near ? g.Shown : g.Foot.position; g.FromR = near ? g.ShownR : g.Foot.rotation;
        }

        /// <summary>Who steps first and how long: short ways take the carry's own time, long ones a real step.</summary>
        void Plan()
        {
            planned = true;
            float R = Way(legR), L = Way(legL); bool both = R > .2f && L > .2f;
            void Go(ref Leg g, float way, float wait) { g.Start = wait; g.End = wait + Mathf.Clamp(way / StepSpeed, length, StepMax); g.Lift = way < .06f ? 0 : Mathf.Min(.13f, way * .3f); }
            bool rightFirst = R >= L; float first = both ? .55f * Mathf.Clamp((rightFirst ? R : L) / StepSpeed, length, StepMax) : 0;
            Go(ref legR, R, rightFirst ? 0 : first); Go(ref legL, L, rightFirst ? first : 0);
        }
        static float Way(Leg g) { var d = g.Foot.position - g.From; d.y = 0; return d.magnitude; }

        void Step(ref Leg g)
        {
            if (time >= g.End) return;
            float u = Mathf.Clamp01((time - g.Start) / (g.End - g.Start)), w = u * u * (3 - 2 * u);
            Vector3 to = g.Foot.position; Quaternion turn = g.Foot.rotation;
            Bend(g.Up, g.Lo, g.Foot, Vector3.Lerp(g.From, to, w) + Vector3.up * (4 * u * (1 - u) * g.Lift), g.Lo.position, Quaternion.Slerp(g.FromR, turn, w));
        }

        void Seen(ref Arm a)
        {
            a.P = chest.InverseTransformPoint(a.Hand.position); a.E = chest.InverseTransformPoint(a.Lo.position);
            a.R = Quaternion.Inverse(chest.rotation) * a.Hand.rotation;
        }

        bool Gripping() => Vector3.Distance(r.Hand.position, l.Hand.position) < .33f;

        // ---- the weapon held while walking and running ----
        class Ready { public Vector3 RP, RE, LP, LE, GripP; public Quaternion R, L, GripR; public bool Grip; }
        readonly System.Collections.Generic.Dictionary<string, Ready> learned = new System.Collections.Generic.Dictionary<string, Ready>();
        Ready ready; float readyFor, right, left;

        /// <summary>Weapon out: in a stride the arms keep hold of it the way the stance does instead of swinging it about like
        /// empty hands (<paramref name="r"/>, <paramref name="l"/>: how much of the stance each arm keeps). Null puts it away.</summary>
        public void HoldReady(string stance, float r = 0, float l = 0)
        {
            right = r; left = l;
            if (string.IsNullOrEmpty(stance)) { ready = null; return; }
            if (!learned.TryGetValue(stance, out var pose))
            {
                driver.Sampled(stance, 0, () =>
                {
                    Arm ar = this.r, al = this.l; Seen(ref ar); Seen(ref al); var face = Quaternion.Inverse(transform.rotation);
                    pose = new Ready
                    {
                        RP = ar.P, RE = ar.E, LP = al.P, LE = al.E, R = face * ar.Hand.rotation, L = face * al.Hand.rotation, Grip = Gripping(),
                        GripP = ar.Hand.InverseTransformPoint(al.Hand.position), GripR = Quaternion.Inverse(ar.Hand.rotation) * al.Hand.rotation
                    };
                });
                learned[stance] = pose;
            }
            if (ready == null) readyFor = 0;
            ready = pose;
        }

        /// <summary>The place in the stride's own arm swing stays a little alive; the weapon's line stays as in the stance, seen
        /// from the way the hunter faces, so the turning chest does not wave it.</summary>
        void Hold(float w)
        {
            Arm ar = r, al = l; Seen(ref ar); Seen(ref al);
            var face = Quaternion.Inverse(chest.rotation) * transform.rotation;
            Vector3 front = Quaternion.Inverse(chest.rotation) * transform.forward;
            LeadTo(r, chest, ar.P, ready.RP, ar.R, face * ready.R, ar.E, ready.RE, front, w * right, w * Mathf.Sqrt(right));
            if (ready.Grip) { Vector3 g = Quaternion.Inverse(r.Hand.rotation) * transform.forward; var gp = r.Hand.InverseTransformPoint(l.Hand.position); LeadTo(l, r.Hand, gp, ready.GripP, Quaternion.Inverse(r.Hand.rotation) * l.Hand.rotation, ready.GripR, al.E, ready.LE, g, w, w); }
            else LeadTo(l, chest, al.P, ready.LP, al.R, face * ready.L, al.E, ready.LE, front, w * left, w * Mathf.Sqrt(left));
        }

        void LateUpdate()
        {
            // a bone the animation did not write this frame (it is paused) still has last frame's pose from here: back to the clip's
            for (int i = 0; i < bones.Length; i++)
            {
                if (wrote && bones[i].localPosition.Equals(outP[i]) && bones[i].localRotation.Equals(outR[i])) { bones[i].localPosition = clipP[i]; bones[i].localRotation = clipR[i]; }
                clipP[i] = bones[i].localPosition; clipR[i] = bones[i].localRotation;
            }
            wrote = false;
            if (ready != null)
            {
                readyFor += Time.deltaTime;
                if (driver.Striding) { Hold(Mathf.SmoothStep(0, 1, readyFor / .25f)); wrote = true; }
            }
            if ((Carrying || stepping) && (driver == null || !driver.Frozen)) time += Time.deltaTime;
            if (Carrying) { float u = time / length; Ease(u * u * (3 - 2 * u)); wrote = true; }
            driver.Pace();
            Posed?.Invoke();
            if (stepping)
            {
                // after the hunter has moved along with the blow, so that a foot that stands stands
                if (time >= Mathf.Max(legR.End, legL.End) && planned) stepping = false;
                else { if (!planned) Plan(); Step(ref legR); Step(ref legL); wrote = true; }
            }
            if (wrote) for (int i = 0; i < bones.Length; i++) { outP[i] = bones[i].localPosition; outR[i] = bones[i].localRotation; }
            legR.Shown = legR.Foot.position; legR.ShownR = legR.Foot.rotation; legL.Shown = legL.Foot.position; legL.ShownR = legL.Foot.rotation; shown = true;
        }

        void Ease(float w)
        {
            // the new pose's arms, before anything is moved
            Arm br = r, bl = l; Seen(ref br); Seen(ref bl);
            bool grip = gripFrom && Gripping();
            bl.GripP = r.Hand.InverseTransformPoint(l.Hand.position); bl.GripR = Quaternion.Inverse(r.Hand.rotation) * l.Hand.rotation;
            Vector3 front = Quaternion.Inverse(chest.rotation) * transform.forward, frontGrip = Quaternion.Inverse(r.Hand.rotation) * transform.forward;
            for (int i = 0; i < bones.Length; i++)
            {
                bones[i].localPosition = Vector3.Lerp(fromP[i], bones[i].localPosition, w);
                bones[i].localRotation = Quaternion.Slerp(fromR[i], bones[i].localRotation, w);
            }
            LeadTo(r, chest, r.P, br.P, r.R, br.R, r.E, br.E, front, w, w);
            if (grip) LeadTo(l, r.Hand, l.GripP, bl.GripP, l.GripR, bl.GripR, l.E, bl.E, frontGrip, w, w);
            else LeadTo(l, chest, l.P, bl.P, l.R, bl.R, l.E, bl.E, front, w, w);
        }

        /// <summary>Puts the hand where it belongs between the two poses (seen from <paramref name="seat"/>) and bends the arm to it.</summary>
        void LeadTo(Arm a, Transform seat, Vector3 p0, Vector3 p1, Quaternion r0, Quaternion r1, Vector3 e0, Vector3 e1, Vector3 front, float w, float turned)
        {
            Vector3 hand = seat.TransformPoint(Vector3.Lerp(p0, p1, w));
            Quaternion turn = seat.rotation * Between(r0, r1, a.Blade, front, turned);
            Bend(a.Up, a.Lo, a.Hand, hand, chest.TransformPoint(Vector3.Lerp(e0, e1, w)), turn);
        }

        /// <summary>Two bones bent so that the end reaches <paramref name="hand"/>, the joint toward <paramref name="hint"/>.</summary>
        static void Bend(Transform up, Transform lo, Transform end, Vector3 hand, Vector3 hint, Quaternion turn)
        {
            Vector3 s = up.position;
            float l1 = Vector3.Distance(s, lo.position), l2 = Vector3.Distance(lo.position, end.position);
            Vector3 d = hand - s; float D = Mathf.Clamp(d.magnitude, Mathf.Abs(l1 - l2) * 1.001f + 1e-4f, (l1 + l2) * .9995f); d.Normalize();
            float x = (l1 * l1 - l2 * l2 + D * D) / (2 * D), y = Mathf.Sqrt(Mathf.Max(0, l1 * l1 - x * x));
            Vector3 n = hint - s; n -= d * Vector3.Dot(n, d); if (n.sqrMagnitude < 1e-8f) n = lo.position - s - d * Vector3.Dot(lo.position - s, d);
            Vector3 elbow = s + d * x + n.normalized * y, wrist = s + d * D;
            up.rotation = Quaternion.FromToRotation(lo.position - s, elbow - s) * up.rotation;
            lo.rotation = Quaternion.FromToRotation(end.position - lo.position, wrist - lo.position) * lo.rotation;
            end.rotation = turn;
        }

        /// <summary>From one turn to another with the held piece's line going the short way and the roll about it spread evenly;
        /// more than a quarter circle apart it swings round the front, never through the body.</summary>
        public static Quaternion Between(Quaternion a, Quaternion b, Vector3 blade, Vector3 front, float w)
        {
            Vector3 da = a * blade, db = b * blade; float c = .8f * Mathf.Clamp01((Vector3.Angle(da, db) - 90) / 70);
            Vector3 Dir(float x) => (da * (1 - x) + db * x + front * (4 * x * (1 - x) * c)).normalized;
            Quaternion Go(float x)
            {
                var m = a; var p = da;
                for (int i = 1; i <= 6; i++) { var q = Dir(x * i / 6f); m = Quaternion.FromToRotation(p, q) * m; p = q; }
                return m;
            }
            Vector3 k = Vector3.Cross(blade, Mathf.Abs(blade.y) < .8f ? Vector3.up : Vector3.right).normalized;
            float roll = Vector3.SignedAngle(Go(1) * k, b * k, db);
            return Go(w) * Quaternion.AngleAxis(roll * w, blade);
        }
    }
}
