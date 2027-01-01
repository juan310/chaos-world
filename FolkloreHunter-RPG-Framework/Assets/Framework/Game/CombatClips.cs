using System.Collections.Generic;
using UnityEngine;

namespace FH.Game
{
    /// <summary>Claude, 2027-01-01. The hunters' fighting clips made from captured swings (Tools/slim/combat_clips.py):
    /// when each one's blow lands and the ground it covers. The clip is played so that the blow lands on the move's own time
    /// and the hunter is moved along the clip's own steps, so a foot that is down stays where it is.
    /// Resources/Data/clip_steps.json is written together with the clips (Tools/slim/combat_pack.py).</summary>
    public static class CombatClips
    {
        [System.Serializable] public class Row { public string clip; public float impact; public float[] steps; }
        [System.Serializable] class Measure { public string model; public float thigh; }
        [System.Serializable] class Table { public List<Measure> bodies; public List<Row> clips; }

        static Dictionary<string, Row> rows;
        static readonly Dictionary<string, float> thighs = new Dictionary<string, float>();
        /// <summary>The body's thigh where the clips were made (metres): the hunter in the game steps in proportion to its own.</summary>
        public static float Thigh(string model) { Of(null); return thighs.TryGetValue(model, out var t) ? t : 0; }

        public static Row Of(string clip)
        {
            if (rows == null)
            {
                rows = new Dictionary<string, Row>();
                var text = Resources.Load<TextAsset>("Data/clip_steps");
                var table = text ? JsonUtility.FromJson<Table>(text.text) : null;
                if (table != null && table.clips != null) foreach (var r in table.clips) rows[r.clip] = r;
                if (table != null && table.bodies != null) foreach (var b in table.bodies) thighs[b.model] = b.thigh;
            }
            if (string.IsNullOrEmpty(clip)) return null;
            int bar = clip.LastIndexOf('|');
            return rows.TryGetValue(bar >= 0 ? clip.Substring(bar + 1) : clip, out var row) ? row : null;
        }

        /// <summary>The older clip a body without the new ones plays instead.</summary>
        public static string Stock(string clip)
        {
            switch (clip)
            {
                case "SnS_Heavy_Chop": return "2H_Melee_Attack_Chop";
                case "SnS_Spin": return "2H_Melee_Attack_Spin";
                case "SnS_Rising_Slash": case "Katana_Rise": case "Katana_Cross": case "Katana_Fade": return "2H_Melee_Attack_Slice";
                case "Lance_Thrust": case "Lance_Drive": return "1H_Melee_Attack_Stab";
                case "Katana_Flurry": return "2H_Melee_Attack_Spinning";
                case "Lance_Sweep": return "1H_Melee_Attack_Slice_Horizontal";
                default: return clip;
            }
        }

        /// <summary>Metres forward at <paramref name="t"/> seconds into the clip: smooth through the keys, never past one
        /// (the same monotone curve the clip's feet were held against: combat_clips.curve).</summary>
        public static float StepAt(Row r, float t)
        {
            var s = r.steps; int n = s == null ? 0 : s.Length / 2;
            if (n == 0) return 0;
            if (t <= s[0]) return s[1];
            if (t >= s[2 * n - 2]) return s[2 * n - 1];
            int i = 0; while (i < n - 2 && s[2 * (i + 1)] <= t) i++;
            float Slope(int j) => (s[2 * j + 3] - s[2 * j + 1]) / Mathf.Max(1e-5f, s[2 * j + 2] - s[2 * j]);
            float Tan(int j)
            {
                if (j <= 0 || j >= n - 1) return 0;
                float a = Slope(j - 1), b = Slope(j);
                return a * b <= 0 ? 0 : 2 * a * b / (a + b);
            }
            float h = s[2 * i + 2] - s[2 * i], u = (t - s[2 * i]) / h, u2 = u * u, u3 = u2 * u;
            return (2 * u3 - 3 * u2 + 1) * s[2 * i + 1] + (u3 - 2 * u2 + u) * h * Tan(i) + (-2 * u3 + 3 * u2) * s[2 * i + 3] + (u3 - u2) * h * Tan(i + 1);
        }
    }
}
