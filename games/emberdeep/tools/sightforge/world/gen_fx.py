# Copy of the script on the studio PC (Documents\Emberdeep-SightForge\gen_fx.py); it runs there, next to SightForge.
# Claude, 2026-12-06: Emberdeep special attack effects (the six charged weapon strikes), drawn by SightForge Studio's
# pixel mode (SDXL + its pixel-art LoRA). Each effect sits in the middle of a pure black picture, so the game can add
# it as light (black = nothing). Reads SightForge's files only; writes only under runs\<time>_fx\.
#   python gen_fx.py [--seeds 11,22] [name ...]
import datetime, json, os, sys, time

APP = os.path.join(os.environ["LOCALAPPDATA"], "ClaudeEyesStudio", "app")
sys.path.insert(0, APP)
from eyeslib.sprite import pixelgen as PG  # noqa: E402
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "runs", datetime.datetime.now().strftime("%Y%m%d_%H%M%S") + "_fx")

RING = "seen from straight above, a perfect circle centred in the picture"
SUBJ = {
    "flame_burst": ("a ring shaped explosion of fire, a circle of orange and yellow flames bursting outward from the "
                    "centre, licking flame tongues, flying embers and sparks", RING),
    "frost_nova": ("a ring shaped burst of ice, a circle of sharp pale blue ice crystal shards and frost spikes "
                   "pointing outward from the centre, white frost sparkles, snowflakes", RING),
    "thunderclap": ("a single bright violet and white lightning bolt striking straight down from the top to the "
                    "bottom, jagged crackling branches, a glowing round electric impact flash at the bottom",
                    "straight-on front view, the bolt runs down the middle of the picture"),
    "toxic_cloud": ("a billowing cloud of toxic green poison gas, round bubbling puffs of vivid green smoke, "
                    "small rising bubbles and drips", RING),
    "soul_rend": ("a swirling ring of purple shadow magic, ghostly violet wisps and screaming soul spirits "
                  "spiralling around a dark centre, dark purple energy", RING),
    "sunburst": ("a radiant golden holy sunburst, bright beams of golden light radiating outward from a glowing "
                 "white core, four pointed star sparkles", RING),
    # second try at the storm strike (the first gave textures of many bolts, a tree and a bowl)
    "thunder_bolt": ("one single jagged bright white and violet lightning bolt, tall and thin, running from the top "
                     "edge straight down to the bottom edge, a few small forks, nothing else in the picture, plain "
                     "flat black background", "straight-on front view, the bolt is in the middle of the picture"),
    "thunder_ring": ("a ring of crackling violet electricity, a circle made of jagged lightning arcs, bright white "
                     "sparks, an electric shockwave", RING),
}
PIX = ("pixel art, game spell effect sprite, {s}, {v}, isolated on a pure black background, glowing, vivid colours, "
       "16-bit jrpg magic effect, crisp pixels")
PIX_NEG = PG.PIXEL_NEGATIVE + (", character, person, hand, weapon, creature, animal, ground, floor, grass, scenery, "
                               "landscape, sky, planet, frame, border, text, logo, white background, grey background, "
                               "cut off, cropped, tree, plant, pot, bowl, pattern, wallpaper")
SEEDS = [11, 22, 33, 44, 55, 66]


def main():
    global SEEDS
    args = sys.argv[1:]
    if "--seeds" in args:
        i = args.index("--seeds"); SEEDS = [int(x) for x in args[i + 1].split(",")]; del args[i:i + 2]
    which = args or list(SUBJ)
    os.makedirs(OUT, exist_ok=True)
    import torch
    t0 = time.time()
    pipe = PG._pipeline()
    try:
        pipe.enable_lora()
    except Exception:  # noqa: BLE001
        pass
    print("model ready in %.0fs" % (time.time() - t0), flush=True)
    log = {"pix": PIX, "neg": PIX_NEG, "subj": SUBJ, "out": {}}
    for name in which:
        s, v = SUBJ[name]
        for seed in SEEDS:
            t = time.time()
            g = torch.Generator("cuda").manual_seed(seed)
            im = pipe(prompt=PIX.format(s=s, v=v), negative_prompt=PIX_NEG, num_inference_steps=30,
                      guidance_scale=7.0, width=1024, height=1024, generator=g).images[0]
            im.save(os.path.join(OUT, "%s_s%d_pix_full.png" % (name, seed)))
            log["out"].setdefault(name, []).append({"seed": seed, "sec": round(time.time() - t, 1)})
            print(name, seed, "%.1fs" % (time.time() - t), flush=True)
            json.dump(log, open(os.path.join(OUT, "log.json"), "w"), indent=1)
    print("DONE", OUT, "%.0fs" % (time.time() - t0), flush=True)


if __name__ == "__main__":
    main()
