# Copy of the script on the studio PC (Documents\Emberdeep-SightForge\gen_tiles.py); it runs there, next to SightForge.
# Claude, 2026-12-06: Emberdeep HD tiles. Floor and wall textures drawn by SightForge Studio's pixel mode (SDXL + its
# pixel-art LoRA). The game makes them seamless and recolours them per zone. Reads SightForge's files only; writes only
# under runs\<time>_tiles\.
#   python gen_tiles.py [--seeds 11,22] [name ...]
import datetime, json, os, sys, time

APP = os.path.join(os.environ["LOCALAPPDATA"], "ClaudeEyesStudio", "app")
sys.path.insert(0, APP)
from eyeslib.sprite import pixelgen as PG  # noqa: E402
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "runs", datetime.datetime.now().strftime("%Y%m%d_%H%M%S") + "_tiles")

TOP = "top-down view looking straight down, flat even lighting, no perspective, the texture fills the whole image edge to edge"
FRONT = "straight-on front view, flat even lighting, no perspective, the wall fills the whole image edge to edge"
SUBJ = {
    "floor_cave": ("rough natural cave floor of grey brown stone, packed dirt, scattered pebbles and small cracks", TOP),
    "floor_flag": ("old dungeon floor of large worn square stone flagstones laid in a grid, thin dark gaps between the slabs, small cracks and chips", TOP),
    "floor_cobble": ("dungeon floor of small rounded cobblestones packed tightly together, dark gaps between stones", TOP),
    "wall_brick": ("old dungeon wall made of rows of rough rectangular stone bricks, dark mortar lines, chips and cracks", FRONT),
}
PIX = "pixel art, seamless tileable texture, {s}, {v}, 16-bit jrpg dungeon tileset, muted colours, crisp pixels"
PIX_NEG = PG.PIXEL_NEGATIVE + (", character, person, creature, animal, object, item, frame, border, text, perspective, "
                               "horizon, vanishing point, vignette, light rays, torch, fire, shadow")
SEEDS = [11, 22, 33, 44]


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
    log = {"pix": PIX, "subj": SUBJ, "out": {}}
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
