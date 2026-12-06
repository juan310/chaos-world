# Copy of the script on the studio PC (Documents\Emberdeep-SightForge\gen_world.py); it runs there, next to SightForge.
# Claude, 2026-12-06: Emberdeep's in-dungeon sprites in the chibi style Sir picked: the hero (front, back, side) and the
# monsters, drawn by SightForge Studio's pixel mode (SDXL + its pixel-art LoRA). Sir asked that people can see clearly
# what each sprite is, so each prompt asks for one bold, simple shape. (The model ignored the coloured backgrounds and
# drew grey ones; px.py cuts those fine.) Reads SightForge's files only; writes only under runs\<time>_world\.
#   python gen_world.py [--seeds 11,22] [name ...]
import datetime, json, os, sys, time

APP = os.path.join(os.environ["LOCALAPPDATA"], "ClaudeEyesStudio", "app")
sys.path.insert(0, APP)
from eyeslib.sprite import pixelgen as PG  # noqa: E402
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "runs", datetime.datetime.now().strftime("%Y%m%d_%H%M%S") + "_world")

HERO = ("a young hooded adventurer, teal green hooded cloak, brown leather tunic and belt, brown boots, "
        "short brown hair under the hood, empty hands, no weapon")
GREY, GREEN, YELLOW = "plain flat light grey background", "plain flat bright green background", "plain flat bright yellow background"
# name: (subject, view words, background)
SUBJ = {
    "hero_front": (HERO, "front view facing the viewer, standing straight, arms at sides", GREY),
    "hero_back": (HERO, "back view facing away from the viewer, hood and cloak seen from behind, standing", GREY),
    "hero_side": (HERO, "side view facing right, walking, profile", GREY),
    # second try (seeds 55+): stronger view words, and a three-view sheet so all views share one design
    "hero_back2": (HERO.replace("teal green", "dark green"), "seen from behind, back view, we see the back of the green hood and the cloak, face hidden, standing", GREY),
    "hero_side2": (HERO.replace("teal green", "dark green"), "side profile view, facing right, walking to the right, one foot forward", GREY),
    "hero_sheet": (HERO.replace("teal green", "dark green"), "character turnaround sheet, the same character shown three times in one row: front view, side view facing right, back view", GREY),
    "rat": ("a giant cave rat monster, dusty purple grey fur, big glowing red eyes, long pink tail, yellow buck teeth",
            "side view facing right, on all fours", GREEN),
    "bat": ("a cave bat monster, purple leathery wings spread wide, big glowing red eyes, small white fangs, round furry body",
            "front view, flying, wings open", GREEN),
    "skel": ("a skeleton warrior, bone white skull and ribs, glowing blue eye sockets, rusty spear and round wooden shield, tattered red loincloth",
             "three-quarter view, battle stance", GREEN),
    "shade": ("a ghost wraith, pale blue glowing hooded spirit with no legs, wispy fading tail, glowing white eyes, long bony hands",
              "front view, floating", YELLOW),
    "gnasher": ("a huge old rat monster, scarred brown fur, one torn ear, big glowing red eyes, long yellow fangs, thick pink tail",
                "side view facing right, on all fours, snarling", GREEN),
    "knight": ("a skeleton knight in rusty iron armor and a horned helmet, burning orange eyes, big rusty sword and tattered red cape",
               "three-quarter view, battle stance", GREEN),
    "warden": ("the Gloam Warden, a hulking armored giant boss, dark iron plate armor with green glowing cracks, horned great helm with glowing green eyes, "
               "holding up a big lantern with a bright green flame in one hand and a huge iron mace in the other, tattered dark cloak",
               "front view, menacing battle stance, wide stance", GREY),
    "mourner": ("a weeping ghost woman, violet veil and long tattered dress fading into mist, glowing pale eyes, holding a dim violet lantern",
                "front view, floating", YELLOW),
}
PIX = ("pixel art, chibi jrpg sprite, {s}, {v}, big head, short body, bold simple readable silhouette, strong contrast, "
       "vibrant colours, clean dark outlines, single character, centered, whole body visible, {b}")
PIX_NEG = PG.PIXEL_NEGATIVE + ", multiple characters, sprite sheet, scenery, floor, shadow, frame, border, text"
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
        s, v, b = SUBJ[name]
        for seed in SEEDS:
            t = time.time()
            g = torch.Generator("cuda").manual_seed(seed)
            im = pipe(prompt=PIX.format(s=s, v=v, b=b), negative_prompt=PIX_NEG, num_inference_steps=30,
                      guidance_scale=7.0, width=1024, height=1024, generator=g).images[0]
            im.save(os.path.join(OUT, "%s_s%d_pix_full.png" % (name, seed)))
            log["out"].setdefault(name, []).append({"seed": seed, "sec": round(time.time() - t, 1)})
            print(name, seed, "%.1fs" % (time.time() - t), flush=True)
            json.dump(log, open(os.path.join(OUT, "log.json"), "w"), indent=1)
    print("DONE", OUT, "%.0fs" % (time.time() - t0), flush=True)


if __name__ == "__main__":
    main()
