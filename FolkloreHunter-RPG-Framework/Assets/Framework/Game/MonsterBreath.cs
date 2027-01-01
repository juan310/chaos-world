using UnityEngine;
using FH.Core;

namespace FH.Game
{
    /// <summary>Claude, 2027-01-01. Fire poured out of a monster's mouth (an attack with "breath"): a stream of flame that leaves
    /// the open jaws the way the head points in that very frame, rolls along the ground where it lands and leaves it burning
    /// for a moment. What it hits is asked here too, so the blow is where the flame is. MonsterAoe starts it, ends it and
    /// strikes.</summary>
    public class MonsterBreath : MonoBehaviour
    {
        GameSession S; MonsterActor owner; MonsterAttackDef attack; MonsterAttackDef stream;
        Transform head, jaw; ParticleSystem fire, ground; Light glow; float born; bool out_;
        const float Speed = 17;

        /// <summary>Between the front teeth.</summary>
        public Vector3 Mouth => head ? head.position + head.up * 1.0f * Size - Vector3.up * .12f * Size : transform.position;
        /// <summary>The middle between the upper and the lower jaw.</summary>
        public Vector3 Way => head ? (head.up * 1.3f + (jaw ? jaw.up : head.up)).normalized : transform.forward;
        float Size => owner ? owner.Def.height / 3.8f : 1;
        /// <summary>How far the flame has come.</summary>
        public float Reach => Mathf.Min(stream.aoeLength, (Time.time - born) * Speed);

        public static MonsterBreath Begin(GameSession s, MonsterActor owner, MonsterAttackDef a)
        {
            var b = new GameObject("Breath of " + owner.DisplayName).AddComponent<MonsterBreath>();
            b.S = s; b.owner = owner; b.attack = a; b.born = Time.time;
            b.head = WorldKit.Find(owner.Visual, "head"); b.jaw = WorldKit.Find(owner.Visual, "jaw");
            b.stream = a.Clone(); b.stream.aoeAngle = a.breathAngle;
            b.stream.aoeLength = Mathf.Max(3, a.aoeLength - Flat(b.Mouth - owner.transform.position).magnitude);
            b.Build();
            return b;
        }

        static Vector3 Flat(Vector3 v) { v.y = 0; return v; }

        /// <summary>Is this spot in the flame now? (A rock or a wall between stops it.)</summary>
        public bool Burns(Vector3 p)
        {
            if (out_ || !head) return false;
            var m = Mouth; var w = Flat(Way);
            if (Flat(p - m).magnitude > Reach || !HuntBoss.Hits(stream, m.x, m.z, w.x, w.z, p.x, p.z, 0)) return false;
            return !Physics.Linecast(m, p + Vector3.up * 1.1f, Layers.WorldMask, QueryTriggerInteraction.Ignore);
        }

        /// <summary>The mouth shuts: the last flames fly on and burn out.</summary>
        public void End()
        {
            if (out_) return; out_ = true;
            var e = fire.emission; e.enabled = false;
            Destroy(gameObject, 3);
        }

        void LateUpdate()
        {
            if (!out_ && (!owner || !owner.Alive)) End();
            if (glow) glow.intensity = Mathf.MoveTowards(glow.intensity, out_ ? 0 : 3.4f + Mathf.PerlinNoise(Time.time * 11, 0) * 1.6f, Time.deltaTime * 14);
            if (out_ || !head) return;
            var way = Way; var m = Mouth;
            fire.transform.SetPositionAndRotation(m, Quaternion.LookRotation(way));
            // where the stream comes down, and the stretch it rolls over from there
            float drop = way.y < -.05f ? Mathf.Min((m.y - S.GroundHeight(m)) / -way.y, stream.aoeLength) : stream.aoeLength;
            var land = m + way * drop; var flat = Flat(way).normalized; float left = stream.aoeLength - Flat(land - m).magnitude;
            glow.transform.position = Vector3.Lerp(m, land, .6f) + Vector3.up * .5f;
            if (Time.time - born < drop / Speed) return;
            float want = Time.deltaTime * 34; int n = (int)want + (Random.value < want % 1 ? 1 : 0);
            for (int i = 0; i < n; i++)
            {
                float d = Random.value * left; var side = Vector3.Cross(Vector3.up, flat) * ((Random.value * 2 - 1) * Mathf.Tan(attack.breathAngle * .5f * Mathf.Deg2Rad) * (d + drop * .6f));
                var q = land + flat * d + side; q.y = S.GroundHeight(q) + .12f;
                ground.Emit(new ParticleSystem.EmitParams { position = q, velocity = Vector3.up * Random.Range(.5f, 1.3f) + flat * .5f, startLifetime = Random.Range(.7f, 1.7f), startSize = Random.Range(.5f, 1.15f) * Size, rotation = Random.Range(-16f, 16f) }, 1);
            }
        }

        void Build()
        {
            fire = Stream("Fire", transform); var main = fire.main;
            main.startLifetime = new ParticleSystem.MinMaxCurve(.5f, .5f + stream.aoeLength / Speed * .55f); main.startSpeed = new ParticleSystem.MinMaxCurve(Speed * .8f, Speed * 1.1f);
            main.startSize = new ParticleSystem.MinMaxCurve(.9f * Size, 1.7f * Size); main.maxParticles = 500; main.gravityModifier = -.05f;
            main.startRotation = new ParticleSystem.MinMaxCurve(0, Mathf.PI * 2); main.startColor = new Color(1, .8f, .55f, .55f);
            var em = fire.emission; em.rateOverTime = 210;
            var sh = fire.shape; sh.shapeType = ParticleSystemShapeType.Cone; sh.angle = attack.breathAngle * .28f; sh.radius = .1f * Size;
            var sz = fire.sizeOverLifetime; sz.enabled = true; sz.size = new ParticleSystem.MinMaxCurve(1, new AnimationCurve(new Keyframe(0, .22f), new Keyframe(.35f, .7f), new Keyframe(1, 1.25f)));
            var ro = fire.rotationOverLifetime; ro.enabled = true; ro.z = new ParticleSystem.MinMaxCurve(-2.5f, 2.5f);
            var nz = fire.noise; nz.enabled = true; nz.strength = .7f; nz.frequency = .7f; nz.scrollSpeed = 1.5f;
            var co = fire.collision; co.enabled = true; co.type = ParticleSystemCollisionType.World; co.mode = ParticleSystemCollisionMode.Collision3D; co.collidesWith = Layers.WorldMask;
            co.bounce = .04f; co.dampen = .22f; co.lifetimeLoss = .08f; co.radiusScale = .35f;
            fire.Play();

            ground = Stream("Burning ground", transform); var g = ground.main; g.maxParticles = 260; g.startColor = new Color(1, .7f, .4f, .8f); g.gravityModifier = -.08f;
            var ge = ground.emission; ge.enabled = false;
            var gz = ground.sizeOverLifetime; gz.enabled = true; gz.size = new ParticleSystem.MinMaxCurve(1, AnimationCurve.Linear(0, 1, 1, .25f));
            ground.Play();

            glow = new GameObject("Fire light").AddComponent<Light>(); glow.transform.SetParent(transform, false); glow.transform.position = Mouth;
            glow.type = LightType.Point; glow.color = new Color(1f, .52f, .2f); glow.range = 15 * Size; glow.intensity = 0; glow.shadows = LightShadows.None;
        }

        static ParticleSystem Stream(string name, Transform parent)
        {
            var go = new GameObject(name); go.transform.SetParent(parent, false);
            var ps = go.AddComponent<ParticleSystem>(); ps.Stop(true, ParticleSystemStopBehavior.StopEmittingAndClear);
            var main = ps.main; main.simulationSpace = ParticleSystemSimulationSpace.World; main.loop = true; main.playOnAwake = false;
            var col = ps.colorOverLifetime; col.enabled = true; var grad = new Gradient();
            grad.SetKeys(new[] { new GradientColorKey(new Color(1, .93f, .7f), 0), new GradientColorKey(new Color(1, .6f, .2f), .3f), new GradientColorKey(new Color(.85f, .25f, .06f), .7f), new GradientColorKey(new Color(.35f, .09f, .03f), 1) },
                         new[] { new GradientAlphaKey(.0f, 0), new GradientAlphaKey(.9f, .08f), new GradientAlphaKey(.7f, .6f), new GradientAlphaKey(0, 1) });
            col.color = grad;
            go.GetComponent<ParticleSystemRenderer>().sharedMaterial = WardenLair.FireMat;
            return ps;
        }

        /// <summary>Earth thrown up by a heavy foot, a landing or a pair of wings.</summary>
        public static void Dust(Vector3 at, float radius, int count = 26)
        {
            var go = new GameObject("Dust"); go.transform.position = at + Vector3.up * .1f;
            var ps = go.AddComponent<ParticleSystem>(); ps.Stop(true, ParticleSystemStopBehavior.StopEmittingAndClear);
            var main = ps.main; main.loop = false; main.playOnAwake = false; main.simulationSpace = ParticleSystemSimulationSpace.World; main.startLifetime = new ParticleSystem.MinMaxCurve(.6f, 1.25f);
            main.startSpeed = new ParticleSystem.MinMaxCurve(radius * .6f, radius * 1.5f); main.startSize = new ParticleSystem.MinMaxCurve(radius * .22f, radius * .5f); main.startRotation = new ParticleSystem.MinMaxCurve(0, Mathf.PI * 2);
            main.startColor = new Color(.74f, .62f, .45f, .5f); main.maxParticles = count;
            var em = ps.emission; em.enabled = false;
            var sh = ps.shape; sh.shapeType = ParticleSystemShapeType.Circle; sh.radius = radius * .35f; sh.rotation = new Vector3(-90, 0, 0);
            var lim = ps.limitVelocityOverLifetime; lim.enabled = true; lim.limit = .5f; lim.dampen = .12f;
            var vel = ps.velocityOverLifetime; vel.enabled = true; vel.space = ParticleSystemSimulationSpace.World; vel.x = new ParticleSystem.MinMaxCurve(0, 0); vel.z = new ParticleSystem.MinMaxCurve(0, 0); vel.y = new ParticleSystem.MinMaxCurve(.25f, .9f);
            var sz = ps.sizeOverLifetime; sz.enabled = true; sz.size = new ParticleSystem.MinMaxCurve(1, AnimationCurve.EaseInOut(0, .5f, 1, 1.5f));
            var col = ps.colorOverLifetime; col.enabled = true; var grad = new Gradient();
            grad.SetKeys(new[] { new GradientColorKey(Color.white, 0), new GradientColorKey(Color.white, 1) }, new[] { new GradientAlphaKey(.9f, 0), new GradientAlphaKey(.5f, .4f), new GradientAlphaKey(0, 1) }); col.color = grad;
            go.GetComponent<ParticleSystemRenderer>().sharedMaterial = WardenLair.DustMat;
            ps.Play(); ps.Emit(count); Destroy(go, 2);
        }
    }
}
