using System.Collections;
using System.Globalization;
using System.IO;
using System.Text;
using UnityEngine;
using FH.Core;

namespace FH.Game
{
    /// <summary>Claude, 2027-01-01. --tour-combat "weapon[,Male|Female[,view[,monster]]]": films a weapon's combos, or a fight with a monster, in the real player. The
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
            view = from.EndsWith("front") ? -52 : from == "behind" ? 90 : 0;      // from the side, or from in front
            near = from.StartsWith("close"); own = from != "game"; wide = from == "wide";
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
            if (own) foreach (var c in FindObjectsByType<Canvas>(FindObjectsInactive.Include)) c.enabled = false;      // the body, not the panels
            Bind(); Held();
            origin = S.World.ProvingOrigin + new Vector3(-20, 0, -20);
            Time.captureFramerate = Fps;
            yield return null;
            AudioListener.volume = 0;
            recording = true; StartCoroutine(Record());
            string foe = part.Length > 3 ? part[3] : "";
            if (foe != "") yield return Fight(weapon, foe);
            else if (from.StartsWith("moves")) yield return Moves();
            else switch (weapon)
            {
                case "lance": yield return Lance(); break;
                case "katana": yield return Katana(); break;
                case "bow": yield return Bow(); break;
                default: yield return Sword(); break;
            }
            recording = false; Pad(PadButton.None); yield return null;
            File.WriteAllText(Path.Combine(dir, "pose.csv"), pose.ToString());
            File.WriteAllText(Path.Combine(dir, "receipt.json"), "{\"source\":\"actual Unity player frames, pad driven through GamePad.Inject\",\"frames\":" + frame + ",\"fps\":" + Fps + ",\"look\":\"" + H.Look + "\",\"version\":\"" + Application.version + "\"" + notes + "}");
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

        /// <summary>"weapon,Male,moves" (or movesfront): the same hits, rolls and dashes with any weapon, and the steps round a locked foe.</summary>
        IEnumerator Moves()
        {
            foreach (var (r, name) in new[] { (HitReaction.Flinch, "A hit"), (HitReaction.Knockback, "A heavy hit"), (HitReaction.Roar, "A roar"), (HitReaction.Knockdown, "Knocked down, and up again") })
            {
                Stage(name); yield return Hold(.5f); F.React(r, r == HitReaction.Roar ? Vector3.zero : -H.transform.forward); yield return Hold(r == HitReaction.Knockdown ? 2.8f : 1.6f);
            }
            foreach (var (w, name) in new[] { (new Vector2(1, 0), "Forward"), (new Vector2(0, 1), "To the left"), (new Vector2(0, -1), "To the right"), (new Vector2(-1, 0), "Back") })
            {
                Stage(name); yield return Hold(.5f); Pad(PadButton.A, w); yield return null; yield return null; Pad(PadButton.None); yield return Hold(1.3f);
            }
            Stage("A roll out of a run"); Pad(PadButton.None, new Vector2(1, 0)); yield return Hold(.9f); Pad(PadButton.A, new Vector2(1, 0)); yield return null; yield return null; Pad(PadButton.None, new Vector2(1, 0)); yield return Hold(1f); yield return Rest();
            if (F.Class == WeaponClass.Lance || F.Class == WeaponClass.SwordShield) { Stage("Shield against claw"); yield return Hold(.4f); var own = F.ClashClip; H.Anim.Play(own, true, 1, true, .16f); for (int i = 0; i < 45; i++) { H.Anim.Play(own, true); yield return null; } H.Anim.Play("Idle"); yield return Hold(.8f); }
            Stage("Round a locked foe: left, right, back, in");
            S.ProvingRig.ClearMonsters(); S.ProvingRig.MonstersPassive = true; var m = S.ProvingRig.Spawn("gravebound", true);
            if (m) { m.Passive = true; H.Teleport(S.SafeGround(m.transform.position - new Vector3(4.5f, 0, 0)), 90); eye = H.transform.position; H.LockTarget = m; }
            yield return Hold(.5f);
            foreach (var w in new[] { new Vector2(0, 1), new Vector2(0, -1), new Vector2(-1, 0), new Vector2(1, 0) }) { Pad(PadButton.None, w); yield return Hold(1f); }
            Pad(PadButton.None); yield return Hold(.7f);
            if (F.Class == WeaponClass.Lance || F.Class == WeaponClass.SwordShield)
            {
                S.Hud?.Flash("Behind the raised shield: left, right, back, in"); H.LockTarget = m; Pad(PadButton.RB); yield return Hold(.6f);
                foreach (var w in new[] { new Vector2(0, 1), new Vector2(0, -1), new Vector2(-1, 0), new Vector2(1, 0) }) { Pad(PadButton.RB, w); yield return Hold(1.1f); }
                Pad(PadButton.RB); yield return Hold(.6f); Pad(PadButton.None); yield return Hold(.5f);
            }
            H.LockTarget = null; S.ProvingRig.ClearMonsters();
            Stage("The last blow"); yield return Hold(.5f); H.Anim.Play(F.DeathClip, false, 1, true, .05f); for (int i = 0; i < 75; i++) { H.HurtFor(.2f); yield return null; }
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

        /// <summary>A whole fight: the pad played the way a careful player plays it. Cuts while the foe is open, steps aside as a
        /// blow comes (i-frames), keeps to its flank while it breathes fire, backs off to get its breath. The foe thinks for
        /// itself. Two things are helped along for the film and written in the receipt: the hunter is healed when nearly
        /// down, and after 55 s the foe is worn out so that its end is in the film.</summary>
        IEnumerator Fight(string weapon, string foe)
        {
            var centre = S.World.ProvingOrigin; S.ProvingRig.ClearMonsters();
            H.Teleport(S.SafeGround(centre + new Vector3(-7, 0, -4)), 90); H.Stamina.Current = H.Stamina.Max; if (F.Sheathed) F.SetSheathed(false);
            S.CameraRig.Yaw = -90; S.CameraRig.Pitch = 14; S.CameraRig.Distance = 8; S.CameraRig.Snap();
            S.ProvingRig.MonstersPassive = false; var m = S.ProvingRig.Spawn(foe); if (!m) { Debug.Log("FH_COMBAT_DEMO no model for " + foe); yield break; }
            S.ProvingRig.ShowOverlay = false; m.Passive = false; H.LockTarget = m; fightFoe = m; eye = (H.transform.position + m.transform.position) * .5f;
            var bd = CharacterFactory.ActualBounds(m.Visual.gameObject); var hb = CharacterFactory.ActualBounds(H.Visual.gameObject); var hd = WorldKit.Find(m.Visual, "head");
            string size = ",\"foeBounds\":\"" + bd.size.ToString("0.00", CultureInfo.InvariantCulture) + "\",\"foeScale\":\"" + hd.lossyScale.ToString("0.000", CultureInfo.InvariantCulture) + "\",\"headAt\":" + (hd.position.y - m.transform.position.y).ToString("0.00", CultureInfo.InvariantCulture) + ",\"hunterTall\":" + hb.size.y.ToString("0.00", CultureInfo.InvariantCulture) + ",\"foeWalks\":" + m.Anim.NaturalSpeed("Walking_A", null, null, null).ToString("0.00", CultureInfo.InvariantCulture);
            yield return Hold(1f); m.Calm(.2f); m.Brain.ForceNext(m.Def.attacks.Find(a => a.id == m.Def.roarAttack)); 
            var beats = weapon == "katana" ? new[] { PadButton.Y, PadButton.Y, PadButton.Y, PadButton.RB, PadButton.RB, PadButton.RB } : weapon == "lance" ? new[] { PadButton.Y, PadButton.Y, PadButton.B } : new[] { PadButton.Y, PadButton.B, PadButton.Y | PadButton.B, PadButton.Y };
            float reach = weapon == "lance" ? 2.6f : weapon == "bow" ? 9 : 1.5f, side = 1, drawn = -1; int beat = 0, seen = -1, press = 0, wait = 0, end = 75 * Fps, heals = 0, hitsTaken = 0, chain = 0, away = 0; PadButton pressing = PadButton.None; float last = H.Health;
            for (int f = 0; f < end && !H.Dead; f++)
            {
                if (!m || !m.Alive) { end = Mathf.Min(end, f + 5 * Fps); Pad(PadButton.None); yield return null; if (f > end - 2) break; continue; }
                if (H.LockTarget != m) H.LockTarget = m;
                if (H.Health < last - .5f) hitsTaken++; last = H.Health;
                if (H.Health < H.Stats[Stat.MaxHealth] * .3f) { H.Health = last = H.Stats[Stat.MaxHealth]; heals++; }
                if (f == 55 * Fps) m.Brain.Health = Mathf.Min(m.Brain.Health, m.Def.maxHealth * .05f);
                var to = m.transform.position - H.transform.position; to.y = 0; float d = to.magnitude; var way = to / Mathf.Max(.01f, d); var left = Vector3.Cross(way, Vector3.up); float gap = d - m.Def.bodyRadius;
                var b = m.Brain; var atk = b.CurrentAttack; bool winding = b.Mode == MonsterMode.Telegraph, striking = b.Mode == MonsterMode.Attack;
                float lands = 99; bool meant = false;
                if (atk != null && (winding || striking))
                {
                    float at = atk.Shape == AoeShape.None ? atk.telegraph : atk.Shape == AoeShape.Leap ? atk.telegraph + atk.active : atk.telegraph + atk.aoeDelay;
                    lands = at - b.ModeTime - (striking ? atk.telegraph : 0);
                    if (atk.lungeSpeed > 0) lands = atk.telegraph - b.ModeTime - (striking ? atk.telegraph : 0) + Mathf.Max(0, d - 5) / atk.lungeSpeed;
                    meant = d < HuntBoss.ThreatRadius(atk) + 1;
                }
                Vector3 stick = Vector3.zero; var held = PadButton.None;
                if (press > 0) { press--; held = pressing; }
                else if (H.Dodging) { }
                else if (meant && lands < .2f && lands > -.25f && seen != m.AttacksStarted && !(atk.breath))
                {   // as the blow comes: aside, or back out of a slam
                    seen = m.AttacksStarted; if (Random.value < .5f) side = -side;
                    stick = atk.Shape == AoeShape.Circle || atk.Shape == AoeShape.Leap ? (-way + left * side * .5f).normalized : atk.Shape == AoeShape.Ring ? way : (left * side + way * .35f).normalized;
                    pressing = held = PadButton.A; press = 1; drawn = -1; dodgeWay = stick;
                }
                else if (meant && atk.breath && (winding || striking))
                {   // round to its side, close under the wing, where the fire does not reach
                    float s = Vector3.Dot(m.transform.right, H.transform.position - m.transform.position) >= 0 ? 1 : -1;
                    var spot = m.transform.position + m.transform.right * s * 3.1f - m.transform.forward * .6f; stick = spot - H.transform.position; stick.y = 0; if (stick.magnitude < .5f) stick = Vector3.zero; else stick.Normalize(); drawn = -1;
                }
                else if (weapon == "bow")
                {
                    if (drawn >= 0) { drawn += 1f / Fps; held = drawn < .95f ? PadButton.Y : PadButton.None; if (drawn >= .95f) { drawn = -1; wait = 14; } if (d < 7) stick = -way; else if (d > 12) stick = way; else stick = left * side * .6f; }
                    else if (wait-- > 0 || d < 4.5f) stick = (-way + left * side * .6f).normalized;
                    else drawn = 0;
                }
                else if (away > 0) { away--; stick = d < 6.5f ? (-way + left * side * .7f).normalized : left * side; if (d > 9) away = 0; }      // a breath of distance after a string of cuts
                else if (gap > reach) stick = way;
                else if (H.Stamina.Current < 18 && F.Current == null) stick = (-way + left * side).normalized;
                else if (!(meant && winding && lands < .45f) && (F.Current == null || HuntRoutes.CanChain(F.Current, H.Attack.Normalized + .1f)) && --wait <= 0)
                {
                    pressing = held = beats[beat++ % beats.Length]; press = 1; wait = 4; stick = way * .5f;
                    if (++chain >= beats.Length + 1) { chain = 0; away = b.Vulnerable ? 0 : (int)(Random.Range(1.4f, 2.6f) * Fps); if (Random.value < .5f) side = -side; }
                }
                if (held == PadButton.A && press <= 1) stick = dodgeWay;
                Pad(held, new Vector2(stick.x, stick.z)); yield return null;
            }
            Pad(PadButton.None); notes = size + ",\"foe\":\"" + foe + "\",\"hitsTaken\":" + hitsTaken + ",\"healedForTheFilm\":" + heals + ",\"foeWornOutForTheFilmAt\":55,\"foeHealthLeft\":" + (m ? m.Brain.Health : 0).ToString("0", CultureInfo.InvariantCulture);
        }
        Vector3 dodgeWay; MonsterActor fightFoe; bool wide; string notes = "";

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

        Vector3 wideWay = Vector3.forward; float wideFar = 12;
        float view; bool near, own; Vector3 eye, gamePos; Quaternion gameRot; bool lent;
        void LateUpdate()
        {
            if (!recording || !own || lent) return;
            var c = S.CameraRig.Camera.transform; gamePos = c.position; gameRot = c.rotation; lent = true;
            if (wide && fightFoe)
            {   // both of them, from the side, turning slowly with the fight
                var a = H.transform.position; var z = fightFoe.transform.position; var span = z - a; span.y = 0;
                var mid = (a + z) * .5f; eye = Vector3.Lerp(eye, mid, .08f);
                var across = Vector3.Cross(Vector3.up, span.normalized); if (across.sqrMagnitude > .1f) { if (Vector3.Dot(across, wideWay) < 0) across = -across; wideWay = Vector3.Slerp(wideWay, across, .035f); }
                wideFar = Mathf.Lerp(wideFar, Mathf.Clamp(7.5f + span.magnitude * .55f, 9, 16), .05f);
                c.position = eye + Vector3.up * 2.5f - wideWay * wideFar; c.rotation = Quaternion.LookRotation(eye + Vector3.up * 1.5f - c.position);
                foreach (var h in Physics.SphereCastAll(c.position, 1.2f, c.forward, wideFar - 2.5f, Layers.WorldMask, QueryTriggerInteraction.Ignore)) { var r = h.collider.GetComponent<Renderer>(); if (r && r.enabled && r.bounds.size.y > 1.5f && r.bounds.size.x < 6 && r.bounds.size.z < 6) { r.enabled = false; hidden.Add(r); } }
                return;
            }
            eye = Vector3.Lerp(eye, H.transform.position, near ? .5f : .2f);
            var rot = Quaternion.Euler(near ? 6 : 10, view, 0);
            c.rotation = rot; c.position = eye + Vector3.up * (near ? 1.35f : 1.1f) - rot * Vector3.forward * (near ? 2.3f : 5f);
        }
        readonly System.Collections.Generic.List<Renderer> hidden = new System.Collections.Generic.List<Renderer>();
        void GiveBack() { if (!lent) return; lent = false; foreach (var r in hidden) if (r) r.enabled = true; hidden.Clear(); var c = S.CameraRig.Camera.transform; c.position = gamePos; c.rotation = gameRot; }

        /// <summary>The stick for the game's camera: (1, 0) is always the way the hunter faces at the start, (0, 1) to the left of it (the rig looks along -Yaw).</summary>
        void Pad(PadButton b, Vector2 stick = default)
        {
            var v = Quaternion.Euler(0, S.CameraRig.Yaw, 0) * new Vector3(stick.x, 0, stick.y); GamePad.Inject(b, new Vector2(v.x, v.z));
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
