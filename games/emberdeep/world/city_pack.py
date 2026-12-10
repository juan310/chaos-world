# Claude, 2026-12-10: the chosen pictures of the city art run, shrunk and laid in one lossless grid to carry to the game's
# converter (cut_city.py).   python city_pack.py <out name> <cell px> <columns> <name:seed> [name:seed ...]
# writes review\<out name>.png, row by row in the order given.
import os, sys
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
RUN = os.path.join(HERE, "runs", "city_1210")
OUTN, C, COLS, PICKS = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4:]
rows = (len(PICKS) + COLS - 1) // COLS
at = Image.new("RGB", (C * COLS, C * rows), (255, 0, 255))
for i, p in enumerate(PICKS):
    n, s = p.rsplit(":", 1)
    f = os.path.join(RUN, "%s_s%s_pix_full.png" % (n, s))
    if not os.path.exists(f):
        print("MISSING", f); continue
    im = Image.open(f).convert("RGB").resize((C, C), Image.BOX)
    at.paste(im, ((i % COLS) * C, (i // COLS) * C))
os.makedirs(os.path.join(HERE, "review"), exist_ok=True)
at.save(os.path.join(HERE, "review", OUTN + ".png")); print("ok", OUTN, at.size)
