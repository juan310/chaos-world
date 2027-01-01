using System.Collections;
using System.Globalization;
using System.IO;
using System.Text;
using UnityEngine;
using FH.Core;

namespace FH.Game
{
    /// <summary>Claude, 2027-01-01. --tour-combat "weapon[,Male|Female[,front]]": films a weapon's combos in the real player. The
    /// Proving Grounds' open ground; the pad driven through GamePad.Inject (each press comes as the move under way lets the
    /// next one start, the way a player chains them); frames at a fixed 30 fps into Captures/CombatDemo/&lt;weapon&gt;_&lt;body&gt;, and
    /// pose.csv beside them (clip, its time, root, feet, toes, weapon tip) to measure foot sliding and weapon paths in the
    /// game itself. Then the player quits. The film's camera is its own (side, front, close, closefront, or game = the player's):
    /// the game's camera stays behind the hunter, where the player has it, so aiming works as it does in play.</summary>
    [DefaultExecutionOrder(2000)]
    public class CombatDemo : MonoBehaviour
    {
        public string Show = "sword_shield";
        GameSession S;
        string dir; int frame; bool recording;
        readonly StringBuilder pose = new StringBuilder("frame,clip,time,move,rx,ry,rz,flx,fly,flz,frx,fry,frz,tlx,tly,tlz,trx,try,trz,hx,hy,hz,bx,by,bz,cx,cy,cz\n");
        const int Fps = 30;
        Vector3 origin;
        HunterController H => S.Hunter;
        HuntFighter F => S.Hunter.Hunt;
        Transform toeL, toeR, footL, footR, slotR, slotL;

        IEnumerator Start()
        {
            AudioListener.volume = 0; AudioListener.pause = true;      // filming makes no noise (Sir, 2027-01-01)
            S = GetComponent<GameSession>();
            var part = Show.Split(','); string weapon = part[0], body = part.Length > 1 ? part[1] : "Male";
            string from = part.Length > 2 ? part[2] : "side";
            view = from.EndsWith("front") ? 52 : from == "behind" ? 90 : 0;      // from the side, or from in front of the right shoulder
            near = from.StartsWith("close"); own = from != "game";
            dir = Path.GetFullPath(Path.Combine(Application.dataPath, "..", "..", "Captures", "CombatDemo", Show.Replace(',', '_')));
            if (Directory.Exists(dir)) Directory.Delete(dir, true);
            Directory.CreateDirectory(dir);
            for (int i = 0; i < 5; i++) yield return null;
            S.EnterProvingGrounds();
            yield return new WaitForSecondsRealtime(1.5f);
            H.ApplyLook(Appearance.Models(body.ToLowerInvariant(), S.Settings.lookHair));
            S.ProvingRig.SetWeapon(weapon);
            yield return new WaitForSecondsRealtime(1f);
            if (S.Hound) S.Hound.gameObject.SetActive(false);
            foreach (var c in FindObjectsByType<Canvas>(FindObjectsInactive.Include)) c.enabled = false;      // the body, not the panels
            Bind(); Held();
            origin = S.World.ProvingOrigin + new Vector3(-20, 0, -20);
            Time.captureFramerate = Fps;
            yield return null;
            AudioListener.volume = 0;
            recording = true; StartCoroutine(Record());
            switch (weapon)
            {
                case "lance": yield return Lance(); break;
                case "katana": yield return Katana(); break;
                case "bow": yield return Bow(); break;
                default: yield return Sword(); break;
            }
            recording = false; Pad(PadButton.None); yield return null;
            File.WriteAllText(Path.Combine(dir, "pose.csv"), pose.ToString());
            File.WriteAllText(Path.Combine(dir, "receipt.json"), "{\"source\":\"actual Unity player frames, pad driven through GamePad.Inject\",\"frames\":" + frame + ",\"fps\":" + Fps + ",\"look\":\"" + H.Look + "\",\"version\":\"" + Application.version + "\"}");
            Debug.Log("FH_COMBAT_DEMO " + weapon + " " + H.Look + " frames " + frame);
            Application.Quit(0);
        }

        void Bind()
        {
            toeL = WorldKit.Find(H.Visual, "toes.l"); toeR = WorldKit.Find(H.Visual, "toes.r"); footL = WorldKit.Find(H.Visual, "foot.l"); footR = WorldKit.Find(H.Visual, "foot.r");
            slotR = WorldKit.Find(H.Visual, "handslot.r"); slotL = WorldKit.Find(H.Visual, "handslot.l");
        }

        /// <summary>How the weapon lies in the hand, in the slot's own axes, for the blade's outer half (its thin way must be X,
        /// its edge +Z) and for a bow (the wood's side away from the string must be the way the bow hand aims).</summary>
        void Held()
        {
            var t = new StringBuilder(); var ci = CultureInfo.InvariantCulture;
            foreach (var (name, slot) in new[] { ("1H_Sword", slotR), ("Hunt_Katana", slotR), ("Hunt_Lance", slotR), ("Hunt_Bow", slotL), ("Hunt_NockedArrow", slotR) })
            {
                var w = WorldKit.Find(H.Visual, name); var mf = w ? w.GetComponent<MeshFilter>() : null; if (!mf || !mf.sharedMesh || !slot) continue;
                Vector3 lo = Vector3.positiveInfinity, hi = Vector3.negativeInfinity, all = Vector3.zero; int n = 0;
                var v = mf.sharedMesh.vertices; float far = 0;
                foreach (var p in v) far = Mathf.Max(far, Vector3.Distance(w.TransformPoint(p), slot.position));
                foreach (var p in v) { var q = w.TransformPoint(p); if (Vector3.Distance(q, slot.position) < far * .5f) continue; var l = Quaternion.Inverse(slot.rotation) * (q - slot.position); lo = Vector3.Min(lo, l); hi = Vector3.Max(hi, l); all += l; n++; }
                t.Append(name).Append(" parent ").Append(w.parent ? w.parent.name : "-").Append(" outer half min ").Append(lo.ToString("0.000", ci)).Append(" max ").Append(hi.ToString("0.000", ci)).Append(" mean ").Append((all / Mathf.Max(1, n)).ToString("0.000", ci));
                var bs = w.GetComponent<BowString>();
                if (bs) t.Append(" string ").Append((Quaternion.Inverse(slot.rotation) * (w.TransformPoint((bs.EndA + bs.EndB) * .5f) - slot.position)).ToString("0.000", ci));
                t.Append('\n');
            }
            File.WriteAllText(Path.Combine(dir, "held.txt"), t.ToString());
        }

        IEnumerator Sword()
        {
            Stage("Slash, slash, chop"); yield return Combo(PadButton.Y, PadButton.Y, PadButton.Y); yield return Rest();
            Stage("Slash, rising cut, spin"); yield return Combo(PadButton.Y, PadButton.B, PadButton.B); yield return Rest();
            Stage("Slash, shield bash, slash, chop"); yield return Combo(PadButton.Y, PadButton.Y | PadButton.B, PadButton.Y, PadButton.Y); yield return Rest();
            Stage("Back-step, leaping slash, the rush, shield crash"); yield return Backstep(); yield return Chain(PadButton.Y, PadButton.Y, PadButton.Y, PadButton.Y, PadButton.Y); yield return Rest();
            Stage("Guard, then walk, run and cut"); Pad(PadButton.RB); yield return Hold(.8f); Pad(PadButton.None); yield return Hold(.4f);
            Pad(PadButton.None, new Vector2(1, 0)); yield return Hold(1.2f); yield return Combo(PadButton.Y, PadButton.Y, PadButton.Y); yield return Rest();
        }

        IEnumerator Katana()
        {
            Stage("Overhead, thrust, rising cut"); yield return Combo(PadButton.Y, PadButton.Y, PadButton.Y); yield return Rest();
            Stage("The ember cuts"); yield return Combo(PadButton.RB, PadButton.RB, PadButton.RB, PadButton.RB); yield return Rest();
            Stage("Overhead, fading cut, overhead"); yield return Combo(PadButton.Y, PadButton.Y | PadButton.B, PadButton.Y); yield return Rest();
            Stage("Sheath stance and the draw cut"); Pad(PadButton.RB | PadButton.A); yield return Hold(.1f); Pad(PadButton.None); yield return Hold(.7f); yield return Press(PadButton.Y); yield return Rest();
            Stage("Run and cut"); Pad(PadButton.None, new Vector2(1, 0)); yield return Hold(1.2f); yield return Combo(PadButton.Y, PadButton.Y); yield return Rest();
        }

        IEnumerator Lance()
        {
            Stage("Three thrusts, the last a lunge"); yield return Combo(PadButton.Y, PadButton.Y, PadButton.Y); yield return Rest();
            Stage("High thrusts and the sweep"); yield return Combo(PadButton.B, PadButton.B, PadButton.Y | PadButton.B, PadButton.Y); yield return Rest();
            Stage("Guard, thrust from the guard"); Pad(PadButton.RB); yield return Hold(.7f); Pad(PadButton.RB | PadButton.Y); yield return Hold(.07f); Pad(PadButton.RB); yield return Hold(1f); Pad(PadButton.None); yield return Rest();
            Stage("The charge and its finish"); Pad(PadButton.RB); yield return Hold(.5f); Pad(PadButton.RB | PadButton.Y | PadButton.B, new Vector2(1, 0)); yield return Hold(.1f); Pad(PadButton.None, new Vector2(1, 0)); yield return Hold(1.1f); yield return Press(PadButton.Y); yield return Rest();
            Stage("Walk, run and thrust"); Pad(PadButton.None, new Vector2(1, 0)); yield return Hold(1.2f); yield return Combo(PadButton.Y, PadButton.Y); yield return Rest();
        }

        IEnumerator Bow()
        {
            Stage("Draw and shoot"); yield return Draw(.9f); yield return Hold(.5f); yield return Draw(.6f); yield return Rest();
            Stage("Shot and power shot"); yield return Draw(.5f); yield return Hold(.2f); yield return Press(PadButton.B); yield return Rest();
            Stage("The arc shot"); yield return Press(PadButton.B); yield return Rest();
            Stage("The piercing shot"); yield return Press(PadButton.Y | PadButton.B); yield return Rest();
            Stage("Aim and walk: forward, left, right, back, then shoot"); Pad(PadButton.RB); yield return Hold(.7f);
            foreach (var w in new[] { new Vector2(1, 0), new Vector2(0, 1), new Vector2(0, -1), new Vector2(-1, 0) }) { Pad(PadButton.RB, w); yield return Hold(.9f); }
            Pad(PadButton.RB | PadButton.Y); yield return Hold(.6f); Pad(PadButton.RB); yield return Hold(1f); Pad(PadButton.None); yield return Rest();
            Stage("Draw, step aside, shoot");
            foreach (var w in new[] { new Vector2(0, -1), new Vector2(0, 1), new Vector2(-1, 0), new Vector2(1, 0) })      // right, left, back, in
            {
                Pad(PadButton.Y); yield return Hold(.45f); Pad(PadButton.Y | PadButton.A, w); yield return null; yield return null; Pad(PadButton.Y); yield return Hold(.75f); Pad(PadButton.None); yield return Hold(1.1f);
            }
            yield return Rest();
        }

        /// <summary>Back to the open ground, weapon out, facing right; the camera looks from the side.</summary>
        void Stage(string title)
        {
            Pad(PadButton.None);
            H.Teleport(S.SafeGround(origin), 90); H.Stamina.Current = H.Stamina.Max;
            if (F.Sheathed) F.SetSheathed(false);
            S.CameraRig.Yaw = -90; S.CameraRig.Pitch = 12; S.CameraRig.Distance = 5; S.CameraRig.Snap(); eye = H.transform.position;
            S.Hud?.Flash(title);
        }

        IEnumerator Rest() { Pad(PadButton.None); yield return Hold(1.9f); }
        IEnumerator Press(PadButton b) { yield return Hold(.1f); Pad(b); yield return Hold(.07f); Pad(PadButton.None); }
        IEnumerator Draw(float seconds) { Pad(PadButton.Y); yield return Hold(seconds); Pad(PadButton.None); yield return Hold(.1f); }
        IEnumerator Backstep() { yield return Hold(.5f); Pad(PadButton.A, new Vector2(-1, 0)); yield return null; yield return null; Pad(PadButton.None); yield return Until(() => !H.Dodging, 30); }
        static IEnumerator Until(System.Func<bool> done, int frames) { for (int i = 0; i < frames && !done(); i++) yield return null; }

        /// <summary>Each press a moment before the move under way can chain.</summary>
        IEnumerator Combo(params PadButton[] presses) { yield return Hold(.5f); yield return Chain(presses); }
        IEnumerator Chain(params PadButton[] presses)
        {
            foreach (var b in presses)
            {
                for (int i = 0; i < 60 && F.Current != null && !HuntRoutes.CanChain(F.Current, H.Attack.Normalized + .12f); i++) yield return null;
                var before = H.Attack.SwingId;
                Pad(b); yield return null; yield return null; Pad(PadButton.None);
                for (int i = 0; i < 30 && H.Attack.SwingId == before; i++) yield return null;
            }
        }

        float view; bool near, own; Vector3 eye, gamePos; Quaternion gameRot; bool lent;
        void LateUpdate()
        {
            if (!recording || !own || lent) return;
            var c = S.CameraRig.Camera.transform; gamePos = c.position; gameRot = c.rotation; lent = true;
            eye = Vector3.Lerp(eye, H.transform.position, near ? .5f : .2f);
            var rot = Quaternion.Euler(near ? 6 : 10, view, 0);
            c.rotation = rot; c.position = eye + Vector3.up * (near ? 1.35f : 1.1f) - rot * Vector3.forward * (near ? 2.3f : 5f);
        }
        void GiveBack() { if (!lent) return; lent = false; var c = S.CameraRig.Camera.transform; c.position = gamePos; c.rotation = gameRot; }

        /// <summary>The stick for the game's camera: (1, 0) is always the way the hunter faces at the start, (0, 1) to the left of it.</summary>
        void Pad(PadButton b, Vector2 stick = default)
        {
            var v = Quaternion.Euler(0, S.CameraRig.Yaw, 0) * new Vector3(stick.x, 0, stick.y);      // (the rig looks along -Yaw) GamePad.Inject(b, new Vector2(v.x, v.z));
        }
        static IEnumerator Hold(float seconds) { int n = Mathf.Max(1, Mathf.RoundToInt(seconds * Fps)); for (int i = 0; i < n; i++) yield return null; }

        IEnumerator Record()
        {
            var end = new WaitForEndOfFrame();
            while (recording)
            {
                yield return end;
                var st = H.Anim.State(H.Anim.Current);
                pose.Append(frame).Append(',').Append(H.Anim.Current.Replace(',', ' ')).Append(',').Append((st != null ? st.time : 0).ToString("0.000", CultureInfo.InvariantCulture)).Append(',').Append(F.Current != null ? F.Current.id : "");
                Add(H.transform.position); Add(footL.position); Add(footR.position); Add(toeL.position); Add(toeR.position); Add(slotR.position); Add(slotR.position + slotR.up); Add(slotL.position + slotL.up);
                pose.Append('\n');
                var tex = ScreenCapture.CaptureScreenshotAsTexture();
                File.WriteAllBytes(Path.Combine(dir, "f" + frame.ToString("00000") + ".jpg"), tex.EncodeToJPG(88));
                Destroy(tex); frame++; GiveBack();
            }
        }

        void Add(Vector3 v) { foreach (var c in new[] { v.x, v.y, v.z }) pose.Append(',').Append(c.ToString("0.0000", CultureInfo.InvariantCulture)); }
    }
}
