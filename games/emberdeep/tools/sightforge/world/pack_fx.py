# Copy of the script on the studio PC (Documents\Emberdeep-SightForge\pack_fx.py); it runs there, next to SightForge.
# Claude, 2026-12-06: packs an fx run (6 effects x 6 seeds) at 256 px into one 1536 atlas, to pick from and to use.
# The pictures are pixel art on an 8 px grid, so 256 px keeps every art pixel (2 x 2 each).
#   python pack_fx.py <run folder>     writes hd\fx_atlas.png (rows: the effects, columns: the seeds)
import os, sys
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
RUN = sys.argv[1]
OUTN = sys.argv[2] if len(sys.argv) > 2 else "fx_atlas"           # python pack_fx.py <run> fx_atlas2 thunder_bolt ...
NAMES = sys.argv[3:] or ["flame_burst", "frost_nova", "thunderclap", "toxic_cloud", "soul_rend", "sunburst"]
SEEDS = [11, 22, 33, 44, 55, 66]
at = Image.new("RGB", (256 * len(SEEDS), 256 * len(NAMES)))
for r, n in enumerate(NAMES):
    for c, s in enumerate(SEEDS):
        f = os.path.join(RUN, "%s_s%d_pix_full.png" % (n, s))
        if os.path.exists(f):
            at.paste(Image.open(f).convert("RGB").resize((256, 256), Image.NEAREST), (c * 256, r * 256))
os.makedirs(os.path.join(HERE, "hd"), exist_ok=True)
at.save(os.path.join(HERE, "hd", OUTN + ".png")); print("ok", at.size)
