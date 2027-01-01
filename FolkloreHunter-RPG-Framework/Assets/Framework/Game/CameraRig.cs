using FH.Core;
using UnityEngine;

namespace FH.Game
{
    /// <summary>Third-person orbit camera with lock-on framing and collision so walls never hide the hunter.</summary>
    public class CameraRig : MonoBehaviour
    {
        public Camera Camera;
        public float Yaw = 32, Pitch = 34, Distance = 11;
        public Transform Follow;
        public bool Manual;               // menus and reviews position the camera themselves
        /// <summary>Bow aim: close over the right shoulder, the centre of the screen is where arrows go.</summary>
        public bool Aiming;
        /// <summary>Hunter's Sight: the camera closes in a little (wounds read better) and frames the target.</summary>
        public bool Sight;
        float aimBlend, sightBlend;
        // Claude, 2027-01-01: a tall monster locked on: the camera steps back and looks up, so that its head, where the bite
        // and the fire come from, stays in the picture.
        float tall;
        Vector3 target;
        float shake;
        // Claude, 2026-12-09: in the hunt combat the camera trails the hunter a little (a heavy body pulls it along) and
        // leads toward where the hunter is heading, instead of being bolted on.
        Vector3 followVel, lead, leadVel;
        /// <summary>Seconds the hunt camera trails behind the hunter (critically damped).</summary>
        public const float HuntLag = .16f;

        public void Snap()
        {
            if (!Follow) return;
            target = Follow.position + Vector3.up * 1.2f;
            followVel = lead = leadVel = Vector3.zero;
            Place(1);
        }

        public void Shake(float amount) => shake = Mathf.Max(shake, amount);

        void LateUpdate()
        {
            if (Manual || !Follow || !Camera) return;
            var look = InputRouter.Look();
            Yaw += look.x;
            Pitch = Mathf.Clamp(Pitch - look.y, Aiming ? -10 : 8, 70);
            Distance = Mathf.Clamp(Distance - InputRouter.Zoom() * 1.2f, 5, 20);
            var session = GameSession.I;
            var hunter = session ? session.Hunter : null;
            aimBlend = Mathf.MoveTowards(aimBlend, Aiming ? 1 : 0, Time.unscaledDeltaTime * 5);
            sightBlend = Mathf.MoveTowards(sightBlend, Sight && !Aiming ? 1 : 0, Time.unscaledDeltaTime * 4);
            if (Aiming) Pitch = Mathf.Clamp(Pitch, -10, 45);
            float wantTall = hunter && !Aiming && hunter.LockTarget && hunter.LockTarget.Alive ? Mathf.Clamp(hunter.LockTarget.Def.height - 2.4f, 0, 2.5f) : 0;
            tall = Mathf.Lerp(tall, wantTall, 1 - Mathf.Exp(-Time.unscaledDeltaTime * 2.5f));
            Vector3 desired = Follow.position + Vector3.up * 1.2f;
            if (aimBlend > 0)
            {
                Vector3 shoulder = Follow.position + Vector3.up * 1.8f + Camera.transform.right * 1.0f;   // clear of the hunter's head
                desired = Vector3.Lerp(desired, shoulder, aimBlend);
            }
            if (hunter && hunter.LockTarget && hunter.LockTarget.Alive && !Aiming)
            {
                var t = hunter.LockTarget.transform.position;
                desired = Vector3.Lerp(desired, t + Vector3.up * 1.2f, .35f);
                var away = Follow.position - t; away.y = 0;
                if (away.sqrMagnitude > .01f)
                {
                    float wantYaw = Mathf.Atan2(away.x, -away.z) * Mathf.Rad2Deg;
                    Yaw = Mathf.LerpAngle(Yaw, wantYaw, 1 - Mathf.Exp(-Time.unscaledDeltaTime * 3.5f));
                }
            }
            // Hunt combat follows tightly (Monster Hunter's camera keeps up with a roll); the valley keeps its softer follow.
            bool tight = hunter && hunter.HuntStyle;
            float udt = Time.unscaledDeltaTime;
            if (tight && udt > 0)
            {
                // Claude, 2026-12-09: lead along the travel (not while aiming or locked on), then a damped trail behind it.
                bool free = !Aiming && !(hunter.LockTarget && hunter.LockTarget.Alive);
                Vector3 v = hunter.Velocity; v.y = 0;
                Vector3 want = free ? Vector3.ClampMagnitude(v * .22f, 1f) : Vector3.zero;
                lead = Vector3.SmoothDamp(lead, want, ref leadVel, .35f, Mathf.Infinity, udt);
                target = Vector3.SmoothDamp(target, desired + lead, ref followVel, HuntLag, Mathf.Infinity, udt);
                Place(1 - Mathf.Exp(-udt * 24));
                return;
            }
            target = Vector3.Lerp(target, desired, 1 - Mathf.Exp(-udt * (tight ? 18 : 8)));
            Place(1 - Mathf.Exp(-udt * (tight ? 24 : 10)));
        }

        void Place(float blend)
        {
            float y = Yaw * Mathf.Deg2Rad, p = Pitch * Mathf.Deg2Rad;
            Vector3 dir = new Vector3(Mathf.Sin(y) * Mathf.Cos(p), Mathf.Sin(p), -Mathf.Cos(y) * Mathf.Cos(p));
            float d = Mathf.Lerp(Mathf.Lerp(Distance + tall * 1.9f, Distance * .7f, sightBlend), 2.6f, aimBlend);
            if (Physics.SphereCast(target, .3f, dir, out var hit, d, Layers.WorldMask, QueryTriggerInteraction.Ignore))
                d = Mathf.Max(1.5f, hit.distance - .2f);
            Vector3 pos = target + dir * d;
            if (shake > 0) { pos += Random.insideUnitSphere * shake * .15f; shake = Mathf.Max(0, shake - Time.unscaledDeltaTime * 1.5f); }
            Camera.transform.position = Vector3.Lerp(Camera.transform.position, pos, blend);
            Camera.transform.rotation = Quaternion.LookRotation(target + Vector3.up * tall * .75f - Camera.transform.position);
        }
    }

}
