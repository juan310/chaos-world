# Copy of the script on the studio PC (Documents\Emberdeep-SightForge\pack_tiles.py); it runs there, next to SightForge.
# Claude, 2026-12-06: packs a tiles run (4 subjects x 4 seeds) at 512 px into one 2048 atlas for the HD tile work.
#   python pack_tiles.py <run folder>     writes hd\tiles_atlas.png (rows: floor_cave, floor_flag, floor_cobble, wall_brick)
import os, sys
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
RUN = sys.argv[1]
NAMES, SEEDS = ["floor_cave", "floor_flag", "floor_cobble", "wall_brick"], [11, 22, 33, 44]
at = Image.new("RGB", (2048, 2048))
for r, n in enumerate(NAMES):
    for c, s in enumerate(SEEDS):
        im = Image.open(os.path.join(RUN, "%s_s%d_pix_full.png" % (n, s))).convert("RGB").resize((512, 512), Image.BOX)
        at.paste(im, (c * 512, r * 512))
os.makedirs(os.path.join(HERE, "hd"), exist_ok=True)
at.save(os.path.join(HERE, "hd", "tiles_atlas.png")); print("ok", at.size)
