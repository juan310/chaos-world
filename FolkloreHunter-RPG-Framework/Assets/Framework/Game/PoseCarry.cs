using UnityEngine;

namespace FH.Game
{
    /// <summary>Claude, 2027-01-01. Carries the hunter from one move into the next. The engine's own cross-fade turns every
    /// joint of the arm on its own, so between two fighting poses the weapon swung up to 140 degrees off its way, and a move
    /// that follows itself had no fade at all. Here the pose at the change is kept and eased into the new clip: the joints turn
    /// the short way, but each arm is led by its hand (its place and turn seen from the chest), the weapon's line goes the
    /// short way round, and a left hand that holds the same handle before and after stays on it.
    /// The same as carry() in the combat lab, where every move-to-move change was measured.</summary>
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
            driver = d; time = length = 0;
            var list = new System.Collections.Generic.List<Transform>();
            foreach (var n in Bones) { var t = WorldKit.Find(v, n); if (t && t.name == n && !list.Contains(t)) list.Add(t); }
            bones = list.ToArray(); fromP = new Vector3[bones.Length]; fromR = new Quaternion[bones.Length]; wrote = false;
            clipP = new Vector3[bones.Length]; clipR = new Quaternion[bones.Length]; outP = new Vector3[bones.Length]; outR = new Quaternion[bones.Length];
            chest = WorldKit.Find(v, "chest");
            return Side(v, "r", ref r) && Side(v, "l", ref l);
        }

        static bool Side(Transform v, string s, ref Arm a)
        {
            a.Up = WorldKit.Find(v, "upperarm." + s); a.Lo = WorldKit.Find(v, "lowerarm." + s); a.Hand = WorldKit.Find(v, "hand." + s);
            var slot = WorldKit.Find(v, "handslot." + s);
            if (!a.Up || !a.Lo || !a.Hand || !slot) return false;
            a.Blade = a.Hand.InverseTransformDirection(slot.up).normalized;      // the held piece's line, fixed in the hand
            return true;
        }

        /// <summary>Keeps the pose shown now and eases out of it over <paramref name="seconds"/>.</summary>
        public void Begin(float seconds)
        {
            for (int i = 0; i < bones.Length; i++) { fromP[i] = bones[i].localPosition; fromR[i] = bones[i].localRotation; }
            Seen(ref r); Seen(ref l);
            l.GripP = r.Hand.InverseTransformPoint(l.Hand.position); l.GripR = Quaternion.Inverse(r.Hand.rotation) * l.Hand.rotation;
            gripFrom = Gripping();
            time = 0; length = Mathf.Max(.01f, seconds); Changes++; wrote = false;
        }

        public void Stop() => length = 0;

        void Seen(ref Arm a)
        {
            a.P = chest.InverseTransformPoint(a.Hand.position); a.E = chest.InverseTransformPoint(a.Lo.position);
            a.R = Quaternion.Inverse(chest.rotation) * a.Hand.rotation;
        }

        bool Gripping() => Vector3.Distance(r.Hand.position, l.Hand.position) < .33f;

        void LateUpdate()
        {
            if (Carrying)
            {
                if (driver == null || !driver.Frozen) time += Time.deltaTime;
                if (Carrying) { float u = time / length; Ease(u * u * (3 - 2 * u)); }
            }
            Posed?.Invoke();
        }

        void Ease(float w)
        {
            // a bone the animation did not write this frame (it is paused) still has last frame's eased pose: back to the clip's
            for (int i = 0; i < bones.Length; i++)
            {
                if (wrote && bones[i].localPosition.Equals(outP[i]) && bones[i].localRotation.Equals(outR[i])) { bones[i].localPosition = clipP[i]; bones[i].localRotation = clipR[i]; }
                clipP[i] = bones[i].localPosition; clipR[i] = bones[i].localRotation;
            }
            // the new clip's arms, before anything is moved
            Arm br = r, bl = l; Seen(ref br); Seen(ref bl);
            bool grip = gripFrom && Gripping();
            bl.GripP = r.Hand.InverseTransformPoint(l.Hand.position); bl.GripR = Quaternion.Inverse(r.Hand.rotation) * l.Hand.rotation;
            Vector3 front = Quaternion.Inverse(chest.rotation) * transform.forward, frontGrip = Quaternion.Inverse(r.Hand.rotation) * transform.forward;
            for (int i = 0; i < bones.Length; i++)
            {
                bones[i].localPosition = Vector3.Lerp(fromP[i], bones[i].localPosition, w);
                bones[i].localRotation = Quaternion.Slerp(fromR[i], bones[i].localRotation, w);
            }
            Lead(r, chest, r.P, br.P, r.R, br.R, br.E, front, w);
            if (grip) Lead(l, r.Hand, l.GripP, bl.GripP, l.GripR, bl.GripR, bl.E, frontGrip, w);
            else Lead(l, chest, l.P, bl.P, l.R, bl.R, bl.E, front, w);
            for (int i = 0; i < bones.Length; i++) { outP[i] = bones[i].localPosition; outR[i] = bones[i].localRotation; }
            wrote = true;
        }

        /// <summary>Puts the hand where it belongs between the two poses (seen from <paramref name="seat"/>) and bends the arm to it.</summary>
        void Lead(Arm a, Transform seat, Vector3 p0, Vector3 p1, Quaternion r0, Quaternion r1, Vector3 e1, Vector3 front, float w)
        {
            Vector3 hand = seat.TransformPoint(Vector3.Lerp(p0, p1, w));
            Quaternion turn = seat.rotation * Between(r0, r1, a.Blade, front, w);
            Vector3 hint = chest.TransformPoint(Vector3.Lerp(a.E, e1, w)), s = a.Up.position;
            float l1 = Vector3.Distance(s, a.Lo.position), l2 = Vector3.Distance(a.Lo.position, a.Hand.position);
            Vector3 d = hand - s; float D = Mathf.Clamp(d.magnitude, Mathf.Abs(l1 - l2) * 1.001f + 1e-4f, (l1 + l2) * .9995f); d.Normalize();
            float x = (l1 * l1 - l2 * l2 + D * D) / (2 * D), y = Mathf.Sqrt(Mathf.Max(0, l1 * l1 - x * x));
            Vector3 n = hint - s; n -= d * Vector3.Dot(n, d); if (n.sqrMagnitude < 1e-8f) n = a.Lo.position - s - d * Vector3.Dot(a.Lo.position - s, d);
            Vector3 elbow = s + d * x + n.normalized * y, wrist = s + d * D;
            a.Up.rotation = Quaternion.FromToRotation(a.Lo.position - s, elbow - s) * a.Up.rotation;
            a.Lo.rotation = Quaternion.FromToRotation(a.Hand.position - a.Lo.position, wrist - a.Lo.position) * a.Lo.rotation;
            a.Hand.rotation = turn;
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
