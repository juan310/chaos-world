# Copy of the script on the studio PC (Documents\Emberdeep-SightForge\gen_companions.py); it runs there, next to SightForge.
# Claude, 2026-12-06: Emberdeep's eight human companions with SightForge Studio. Two pictures per seed:
#   art   - detailed painted character art (SightForge's SDXL with its pixel-art LoRA switched off)
#   pix   - a pixel-art picture (LoRA on)
# then each is turned into pixel art at several sizes with SightForge's pixelize. Reads SightForge's files only;
# writes only under runs\<time>_companions\.
#   python gen_companions.py [--pix-only] [--seeds 55,66] [name ...]
# The sprites in the game come from the pix pictures, cleaned and halved in px.py (here in the repo).
import datetime, json, os, sys, time
import numpy as np
from PIL import Image

APP = os.path.join(os.environ["LOCALAPPDATA"], "ClaudeEyesStudio", "app")
sys.path.insert(0, APP)
from eyeslib.sprite import pixelgen as PG, pixelart as PX  # noqa: E402
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from make_sprite import drop_shadow, biggest  # noqa: E402

OUT = os.path.join(HERE, "runs", datetime.datetime.now().strftime("%Y%m%d_%H%M%S") + "_companions")
COMP = {
    "pip": "a cheerful young tinkerer boy, messy brown hair, brass goggles on his forehead, leather apron full of tools, satchel of little round bombs, holding a small glowing brass lantern",
    "ione": "a young nun healer of a bell order, white and grey habit and hood, silver bell on her belt, holding a tall staff topped with a glowing lantern, kind face",
    "kestrel": "a lean rogue archer woman, dark green hooded cloak, leather armor, longbow in hand, quiver of arrows, red sea scarf, sharp eyes",
    "tova": "a stout dwarf shieldmaiden, braided copper red hair, heavy iron plate armor, big round iron shield, war hammer",
    "ashka": "a young desert warrior woman holding a long spear upright in both hands, spear taller than her, brown skin, sand coloured wraps and headscarf, bronze arm rings",
    "briar": "a young druid shapeshifter, clothes of leaves and bark, small antler circlet, wooden staff wrapped in thorny vines, bright green eyes",
    "nan": "a wrinkled old grandmother witch, very old woman with a hunched back, big hooked nose, wild white hair, ragged moss green shawl, crooked wooden staff hung with bone charms, small glass jars on her belt",
    "morrow": "a brooding dark knight in black plate armor with glowing orange ember cracks, closed great helm with a narrow visor slit and two curved ram horns, red glow in the visor slit, tattered dark red cape, huge greatsword",
}
# Sir's reference (2026-12-06): chibi JRPG battle sprites - big heads, short bodies, bright colours, big weapons,
# battle stances. Described in plain words; no game or character names in the prompts.
ART = ("chibi anime character art of a jrpg hero, full body, battle ready stance, {s}, big head, large expressive eyes, "
       "short stocky proportions, oversized weapon, vibrant saturated colours, cel shading, crisp clean lines, "
       "centered, whole figure visible head to feet, plain flat light grey background")
ART_NEG = ("blurry, photo, realistic, 3d render, text, watermark, frame, border, cropped, cut off feet, multiple characters, "
           "scenery, floor, cast shadow, deformed hands, extra limbs, muted colours")
PIX = ("pixel art, chibi jrpg battle sprite, {s}, big head, short body, dynamic battle stance, three-quarter view, "
       "vibrant colours, detailed shading, 32-bit era sprite, single character, centered, plain flat light grey background, "
       "clean dark outlines")
PIX_NEG = PG.PIXEL_NEGATIVE + ", multiple characters, sprite sheet, scenery, floor, shadow, frame, border"
SEEDS = [11, 22, 33, 44]
ART_SIZES = [("px64", 64, 32), ("px56", 56, 30), ("px48", 48, 28), ("px32", 32, 20)]


def save(a, name):
    Image.fromarray(np.asarray(a).astype(np.uint8)).save(os.path.join(OUT, name))


def figure(rgb):
    a = PG.remove_flat_background(rgb)
    try:
        a = biggest(drop_shadow(rgb, a))
    except Exception as e:  # noqa: BLE001
        print("  shadow/biggest skipped:", e, flush=True)
    ys, xs = np.nonzero(a[..., 3] > 0)
    return a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def px(a, h, c, **kw):
    r = PX.pixelize(a, h, c, outline=kw.pop("outline", "selout"), method=kw.pop("method", "detail"), **kw)
    return r["image"]


def main():
    global SEEDS
    args = sys.argv[1:]
    kinds = ("art", "pix")
    if "--pix-only" in args:
        args.remove("--pix-only"); kinds = ("pix",)
    if "--seeds" in args:
        i = args.index("--seeds"); SEEDS = [int(x) for x in args[i + 1].split(",")]; del args[i:i + 2]
    which = args or list(COMP)
    os.makedirs(OUT, exist_ok=True)
    import torch
    t0 = time.time()
    pipe = PG._pipeline()
    print("model ready in %.0fs" % (time.time() - t0), flush=True)
    log = {"art": ART, "pix": PIX, "out": {}}
    for name in which:
        log["out"][name] = []
        for seed in SEEDS:
            row = {"seed": seed}
            for kind in kinds:
                t = time.time()
                g = torch.Generator("cuda").manual_seed(seed)
                if kind == "art":
                    try:
                        pipe.disable_lora(); extra = {}; row["lora_off"] = "disable_lora"
                    except Exception:  # noqa: BLE001
                        extra = {"cross_attention_kwargs": {"scale": 0.0}}; row["lora_off"] = "scale 0"
                    im = pipe(prompt=ART.format(s=COMP[name]), negative_prompt=ART_NEG, num_inference_steps=32,
                              guidance_scale=6.5, width=832, height=1216, generator=g, **extra).images[0]
                else:
                    try:
                        pipe.enable_lora()
                    except Exception:  # noqa: BLE001
                        pass
                    im = pipe(prompt=PIX.format(s=COMP[name]), negative_prompt=PIX_NEG, num_inference_steps=30,
                              guidance_scale=7.0, width=1024, height=1024, generator=g).images[0]
                base = "%s_s%d_%s" % (name, seed, kind)
                im.save(os.path.join(OUT, base + "_full.png"))
                rgb = np.asarray(im.convert("RGB"))
                try:
                    a = figure(rgb)
                    save(a, base + "_cut.png")
                    if kind == "art":
                        for tag, h, c in ART_SIZES:
                            save(px(a, h, c), "%s_%s.png" % (base, tag))
                        hh = int(a.shape[0] * 0.30)
                        save(px(a[:hh], 64, 32), base + "_portrait.png")
                    else:
                        gr = PX.detect_grid(a)
                        row["grid"] = [round(float(x), 2) for x in gr.get("cell", [0])] + [round(float(gr.get("sure", 0)), 2)]
                        if gr.get("found") and gr.get("sure", 0) >= 0.5 and gr["cell"][0] >= 3:
                            save(PX.restore(a, gr, palette=32)["image"], base + "_grid.png")
                        save(px(a, 64, 28), base + "_px64.png")
                        save(px(a, 48, 24), base + "_px48.png")
                except Exception as e:  # noqa: BLE001
                    row[kind + "_err"] = str(e)
                row[kind + "_sec"] = round(time.time() - t, 1)
            log["out"][name].append(row)
            print(name, row, flush=True)
            json.dump(log, open(os.path.join(OUT, "log.json"), "w"), indent=1)
    print("DONE", OUT, "%.0fs" % (time.time() - t0), flush=True)


if __name__ == "__main__":
    main()
