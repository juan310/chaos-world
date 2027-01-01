using UnityEngine;

namespace FH.Game
{
    /// <summary>A bow's string drawn live: from one limb tip to the other, straight at rest, and back to the nocked arrow's
    /// nock while the hunter draws (the rigid bow mesh cannot bend its string). The string's own part is taken out of the
    /// bow's mesh (its last submesh) and its two ends kept, in the bow's space.
    /// Claude, 2027-01-01: the wood bends with it: both limbs curl toward the archer just as far as the string, which cannot
    /// stretch, pulls them; loosed, they snap straight and shiver for a moment.</summary>
    [DefaultExecutionOrder(100)]   // Claude, 2026-12-09: after the hunter's lean bends the spine (HuntFighter.LateUpdate)
    public class BowString : MonoBehaviour
    {
        public Vector3 EndA, EndB;            // the string's ends on the limb tips, in the bow's space
        public float Width = .008f;
        public Transform Nock;                // the nocked arrow (its end nearer the string hand)
        public Transform StringHand;
        LineRenderer line;
        Renderer nockR;

        /// <summary>Takes the string out of the bow mesh's last submesh and draws it instead.</summary>
        public static void Attach(Transform bow, MeshFilter mf)
        {
            var mesh = mf.sharedMesh; int last = mesh.subMeshCount - 1;
            var tris = mesh.GetTriangles(last); var v = mesh.vertices;
            if (tris.Length == 0) return;
            // the string's ends: the extremes of its own vertices along its length
            var used = new System.Collections.Generic.HashSet<int>(tris);
            Vector3 lo = Vector3.positiveInfinity, hi = Vector3.negativeInfinity;
            foreach (var i in used) { lo = Vector3.Min(lo, v[i]); hi = Vector3.Max(hi, v[i]); }
            var size = hi - lo; int ax = size.x >= size.y && size.x >= size.z ? 0 : size.y >= size.z ? 1 : 2;
            Vector3 a = Vector3.zero, b = Vector3.zero; float amin = float.MaxValue, amax = float.MinValue;
            foreach (var i in used) { if (v[i][ax] < amin) { amin = v[i][ax]; a = v[i]; } if (v[i][ax] > amax) { amax = v[i][ax]; b = v[i]; } }
            var cut = Object.Instantiate(mesh); cut.name = mesh.name + " (string drawn live)";
            cut.SetTriangles(new int[0], last); cut.subMeshCount = last;
            mf.sharedMesh = cut;
            var s = bow.gameObject.GetComponent<BowString>() ?? bow.gameObject.AddComponent<BowString>();
            s.EndA = a; s.EndB = b; s.Width = Mathf.Max(.007f, Mathf.Min(size[(ax + 1) % 3], size[(ax + 2) % 3]) * bow.lossyScale.x);
        }

        /// <summary>A bow modelled without a string: the string runs between its limb tips (the two ends of its length,
        /// on the side away from the wood's mass, a little in from the very tips).</summary>
        public static void AttachAtTips(Transform bow, MeshFilter mf)
        {
            var mesh = mf.sharedMesh; var v = mesh.vertices; var b = mesh.bounds; var size = b.size;
            int L = size.x >= size.y && size.x >= size.z ? 0 : size.y >= size.z ? 1 : 2;
            // the tip vertices: the last 3 % of the length at each end; the string sits on their inner (string) side
            Vector3 SideOf(float lo, float hi)
            {
                Vector3 sum = Vector3.zero; int n = 0;
                foreach (var p in v) if (p[L] >= lo && p[L] <= hi) { sum += p; n++; }
                return n > 0 ? sum / n : b.center;
            }
            float len = size[L];
            var a = SideOf(b.min[L], b.min[L] + len * .03f); var c = SideOf(b.max[L] - len * .03f, b.max[L]);
            var s = bow.gameObject.GetComponent<BowString>() ?? bow.gameObject.AddComponent<BowString>();
            s.EndA = a; s.EndB = c; s.Width = Mathf.Max(.007f, .004f * bow.lossyScale.x / Mathf.Max(1e-4f, bow.lossyScale.x));
        }

        // ---------------- the limbs ----------------
        const float Riser = .2f;              // the stiff middle, as a share of half the string's length
        Mesh wood; Vector3[] rest, restN, now, nowN; Vector3 mid, along, toArcher; float half, plane, theta, shown = -1, drawn, loosedAt = -9, loosedFrom;
        /// <summary>How far each limb is curled now (degrees at its tip).</summary>
        public float Curl => theta * Mathf.Rad2Deg;

        void ReadWood()
        {
            var mf = GetComponent<MeshFilter>(); if (!mf || !mf.sharedMesh || !mf.sharedMesh.isReadable) return;
            rest = mf.sharedMesh.vertices; restN = mf.sharedMesh.normals; if (restN.Length != rest.Length) restN = null;
            wood = Instantiate(mf.sharedMesh); wood.name = mf.sharedMesh.name + " (bends)"; wood.MarkDynamic(); mf.sharedMesh = wood;
            now = (Vector3[])rest.Clone(); nowN = restN != null ? (Vector3[])restN.Clone() : null;
            mid = (EndA + EndB) * .5f; along = (EndB - EndA).normalized; half = Vector3.Distance(EndA, EndB) * .5f;
            Vector3 sum = Vector3.zero; int n = 0;
            foreach (var p in rest) if (Mathf.Abs(Vector3.Dot(p - mid, along)) < half * Riser) { sum += p; n++; }
            var grip = n > 0 ? sum / n : wood.bounds.center;
            toArcher = mid - grip; toArcher -= along * Vector3.Dot(toArcher, along); plane = -toArcher.magnitude; toArcher.Normalize();
            var b = wood.bounds; b.Expand(half); wood.bounds = b;
        }

        /// <summary>A point of the bow with both limbs curled by `t` radians at the string's ends (an even curve from the riser on).</summary>
        Vector3 Curled(Vector3 p, float t)
        {
            float s = Vector3.Dot(p - mid, along), o = Vector3.Dot(p - mid, toArcher) - plane, l = Mathf.Abs(s) - half * Riser;
            if (l <= 0 || Mathf.Abs(t) < 1e-4f) return p;
            float k = t / (half * (1 - Riser)), a = k * l, sg = Mathf.Sign(s);
            float s2 = half * Riser + Mathf.Sin(a) / k - o * Mathf.Sin(a), o2 = (1 - Mathf.Cos(a)) / k + o * Mathf.Cos(a);
            return p + along * (sg * s2 - s) + toArcher * (o2 - o);
        }

        void Bend(float t)
        {
            if (wood == null || Mathf.Abs(t - shown) < 1e-3f) return;
            shown = t; float k = t / (half * (1 - Riser)); var side = Vector3.Cross(along, toArcher);
            for (int i = 0; i < rest.Length; i++)
            {
                now[i] = Curled(rest[i], t);
                if (nowN == null) continue;
                float s = Vector3.Dot(rest[i] - mid, along), l = Mathf.Abs(s) - half * Riser;
                nowN[i] = l <= 0 ? restN[i] : Quaternion.AngleAxis(k * l * Mathf.Sign(s) * Mathf.Rad2Deg, side) * restN[i];
            }
            wood.vertices = now; if (nowN != null) wood.normals = nowN;
        }

        /// <summary>The curl at which the string, drawn to `nock`, keeps its length.</summary>
        float CurlFor(Vector3 nock)
        {
            float lo = 0, hi = 1.15f, len = half * 2;
            for (int i = 0; i < 14; i++)
            {
                float t = (lo + hi) * .5f;
                if (Vector3.Distance(Curled(EndA, t), nock) + Vector3.Distance(Curled(EndB, t), nock) > len) lo = t; else hi = t;
            }
            return (lo + hi) * .5f;
        }

        void Start()
        {
            Seek(); ReadWood();
            line = gameObject.AddComponent<LineRenderer>();
            line.useWorldSpace = true; line.widthMultiplier = Width; line.numCapVertices = 2;
            line.sharedMaterial = WorldKit.Mat("Bow string", new Color(.86f, .83f, .72f));
            line.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.On;
        }

        /// <summary>The arrow and the string hand of the body that holds this bow. (Looked for from the hunter's root they could
        /// be the last body's, gone a moment later: the string then never moved.)</summary>
        void Seek()
        {
            for (var t = transform.parent; t; t = t.parent)
            {
                var n = WorldKit.Find(t, "Hunt_NockedArrow"); var h = WorldKit.Find(t, "handslot.r");
                if (!n || !h) continue;
                Nock = n; StringHand = h; nockR = n.GetComponent<Renderer>(); return;
            }
        }

        /// <summary>Where the string is pulled to this frame (the nock), or null when it rests straight.</summary>
        public Vector3? PulledTo { get; private set; }

        void LateUpdate()
        {
            if (!line) return;
            if (!nockR || !StringHand) Seek();
            var bowR = GetComponent<Renderer>();
            line.enabled = bowR && bowR.enabled;
            Vector3 a = transform.TransformPoint(EndA), b = transform.TransformPoint(EndB);
            PulledTo = null;
            if (nockR && nockR.enabled && StringHand && transform.parent && transform.parent.name.Contains(".l"))
            {
                // the nock is the arrow's end nearer the string hand
                var mfN = Nock.GetComponent<MeshFilter>();
                Vector3 nock = StringHand.position, head = nock;
                if (mfN && mfN.sharedMesh)
                {
                    var bb = mfN.sharedMesh.bounds; var sz = bb.size; int ax = sz.x >= sz.y && sz.x >= sz.z ? 0 : sz.y >= sz.z ? 1 : 2;
                    Vector3 lo = bb.center, hi = bb.center; lo[ax] = bb.min[ax]; hi[ax] = bb.max[ax];
                    Vector3 wl = Nock.TransformPoint(lo), wh = Nock.TransformPoint(hi);
                    bool low = Vector3.Distance(wl, StringHand.position) < Vector3.Distance(wh, StringHand.position);
                    nock = low ? wl : wh; head = low ? wh : wl;
                }
                var mid = (a + b) * .5f;
                // on the string only while the arrow lies across the bow (not while it is fetched from the quiver)
                bool laid = Vector3.Angle(head - nock, transform.position - nock) < 32;
                if (laid && Vector3.Distance(nock, mid) > .03f && Vector3.Distance(nock, mid) < Vector3.Distance(a, b)) PulledTo = nock;
            }
            // the wood follows the string; loosed, it swings through and shivers out
            if (wood != null)
            {
                if (PulledTo.HasValue) { theta = CurlFor(transform.InverseTransformPoint(PulledTo.Value)); drawn = theta; }
                else
                {
                    if (drawn > .15f) { loosedAt = Time.time; loosedFrom = drawn; }
                    drawn = 0; float s = Time.time - loosedAt;
                    theta = s < .4f ? -.16f * loosedFrom * Mathf.Exp(-s * 11) * Mathf.Cos(s * 105) : 0;
                }
                Bend(theta); a = transform.TransformPoint(Curled(EndA, theta)); b = transform.TransformPoint(Curled(EndB, theta));
            }
            float hum = Time.time - loosedAt;
            if (!PulledTo.HasValue && hum < .35f)
            {
                line.positionCount = 3; line.SetPosition(0, a); line.SetPosition(2, b);
                line.SetPosition(1, (a + b) * .5f + transform.TransformDirection(toArcher) * (.035f * Mathf.Exp(-hum * 12) * Mathf.Cos(hum * 130)));
            }
            else if (PulledTo.HasValue) { line.positionCount = 3; line.SetPosition(0, a); line.SetPosition(1, PulledTo.Value); line.SetPosition(2, b); }
            else { line.positionCount = 2; line.SetPosition(0, a); line.SetPosition(1, b); }
        }
    }
}
