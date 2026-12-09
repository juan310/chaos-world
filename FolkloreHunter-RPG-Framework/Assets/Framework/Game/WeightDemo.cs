using System.Collections;
using System.IO;
using UnityEngine;

namespace FH.Game
{
    /// <summary>Claude, 2026-12-09. --tour-weight: a short film of the hunter's body weight (the owner's knight clip) from
    /// the real player. The Proving Grounds in the test body; the pad is driven through GamePad.Inject (the path a real pad
    /// takes); the camera watches from the side so the arcs, the slides and the lean read; frames are captured in-engine
    /// at a fixed 30 fps into Captures/WeightDemo (f00000.jpg ...), with a SightForge actor track, then the player quits.</summary>
    public class WeightDemo : MonoBehaviour
    {
        GameSession S;
        string dir;
        int frame;
        bool recording;
        const int Fps = 30;
        Vector3 origin;

        IEnumerator Start()
        {
            S = GetComponent<GameSession>();
            dir = Path.GetFullPath(Path.Combine(Application.dataPath, "..", "..", "Captures", "WeightDemo"));
            if (Directory.Exists(dir)) Directory.Delete(dir, true);
            Directory.CreateDirectory(dir);
            for (int i = 0; i < 5; i++) yield return null;
            S.EnterProvingGrounds();
            yield return new WaitForSecondsRealtime(1.5f);
            if (S.ProvingRig && S.ProvingRig.TestBodyAvailable) S.ProvingRig.UseTestBody(true);
            yield return new WaitForSecondsRealtime(1f);
            if (S.Hound) S.Hound.gameObject.SetActive(false);   // the hound stays out of the shot (it followed into frame)
            if (!GetComponent<MotionTrack>()) gameObject.AddComponent<MotionTrack>().Path = Path.Combine(dir, "weight_track.jsonl");
            origin = S.World.ProvingOrigin + new Vector3(-20, 0, -20);
            Time.captureFramerate = Fps;
            Place(90);
            yield return null;
            recording = true;
            StartCoroutine(Record());

            // 1. the pace builds, then slides a step or two to a stop
            S.Hud?.Flash("Momentum: the pace builds, then slides to a stop");
            yield return Hold(.8f);
            Pad(PadButton.None, new Vector2(1, 0)); yield return Hold(1.5f);
            Pad(PadButton.None); yield return Hold(1.2f);

            // 2. turn on the spot before setting off, then runs bend in arcs, leaning in
            Place(90); yield return Hold(.4f);
            S.Hud?.Flash("Turns: plant and turn, then arcs that lean in");
            Pad(PadButton.None, new Vector2(-1, 0)); yield return Hold(1.2f);
            Pad(PadButton.None, new Vector2(0, 1)); yield return Hold(.9f);
            Pad(PadButton.None, new Vector2(1, 0)); yield return Hold(1.1f);
            Pad(PadButton.None); yield return Hold(.8f);

            // 3. the stick thrown back at a run: plant, skid, turn, go
            Place(90); yield return Hold(.4f);
            S.Hud?.Flash("Reversal at pace: plant, skid, turn, go");
            Pad(PadButton.None, new Vector2(1, 0)); yield return Hold(1.1f);
            Pad(PadButton.None, new Vector2(-1, 0)); yield return Hold(1.5f);
            Pad(PadButton.None); yield return Hold(.9f);

            // 4. a sprint, then let go: a longer slide
            Place(90); yield return Hold(.4f);
            S.Hud?.Flash("Sprint, let go: a longer slide");
            Pad(PadButton.RT, new Vector2(1, 0)); yield return Hold(1.7f);
            Pad(PadButton.None); yield return Hold(1.3f);

            // 5. a roll bursts out, fades, and runs on into the jog
            Place(90); yield return Hold(.4f);
            S.Hud?.Flash("Roll: bursts out, fades, runs on");
            Pad(PadButton.None, new Vector2(1, 0)); yield return Hold(.8f);
            Pad(PadButton.A, new Vector2(1, 0)); yield return Hold(.07f);
            Pad(PadButton.None, new Vector2(1, 0)); yield return Hold(1.3f);
            Pad(PadButton.None); yield return Hold(1f);

            recording = false;
            Pad(PadButton.None);
            yield return null;
            File.WriteAllText(Path.Combine(dir, "receipt.json"), "{\"source\":\"actual Unity player frames (in-engine capture incl. UI), pad driven through GamePad.Inject\",\"frames\":" + frame + ",\"fps\":" + Fps
                + ",\"pivots\":" + S.Hunter.Pivots + ",\"version\":\"" + Application.version + "\"}");
            Debug.Log("FH_WEIGHT_DEMO frames " + frame + ", pivots " + S.Hunter.Pivots);
            Application.Quit(0);
        }

        /// <summary>Back to the open ground facing <paramref name="yaw"/>, the camera to the hunter's side (looking north).</summary>
        void Place(float yaw)
        {
            Pad(PadButton.None);
            S.Hunter.Teleport(S.SafeGround(origin), yaw);
            S.Hunter.Stamina.Current = S.Hunter.Stamina.Max;
            S.CameraRig.Yaw = 0; S.CameraRig.Pitch = 14; S.CameraRig.Distance = 5.5f;   // close enough that the lean and the feet read
            S.CameraRig.Snap();
        }

        static void Pad(PadButton b, Vector2 stick = default) => GamePad.Inject(b, stick);

        // Game-time waits (captureFramerate makes frames advance at exactly 1/30 s).
        static IEnumerator Hold(float seconds) { int n = Mathf.Max(1, Mathf.RoundToInt(seconds * Fps)); for (int i = 0; i < n; i++) yield return null; }

        IEnumerator Record()
        {
            while (recording)
            {
                yield return new WaitForEndOfFrame();
                var tex = ScreenCapture.CaptureScreenshotAsTexture();
                File.WriteAllBytes(Path.Combine(dir, "f" + frame.ToString("00000") + ".jpg"), tex.EncodeToJPG(90));
                Destroy(tex);
                frame++;
            }
        }
    }
}
