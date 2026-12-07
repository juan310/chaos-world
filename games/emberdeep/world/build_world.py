# Claude, 2026-12-06: Emberdeep's open world built by SightForge Studio's map engine, on the studio PC.
# Takes the continent (continent.py: lands, cliffs, rivers, roads, every named place) and the art SightForge drew for
# it (gen_world_art.py / gen_world_art2.py: ground textures, trees, rocks, bushes, grass, buildings), and makes the
# streamed world the Godot game walks on: the kit (every piece cut out of its picture), the ground textures, the
# forests and rocks planted by land, and the towns, cities, ports, castles, crypts and dungeon mouths raised at
# their places. Then Emberdeep's own layers go beside it (lava, ice, gloam, regions, a lava glow, the overlay
# textures) and the whole world is copied into the Godot project.
# Reads SightForge's files only; writes under <here>\sfws and <here>\godot\world.
#   python build_world.py [--run <an art run to prefer>] [--density 1.0] [--no-godot]
import glob, json, math, os, shutil, sys, time
import numpy as np
from PIL import Image
from scipy import ndimage

APP = os.path.join(os.environ["LOCALAPPDATA"], "ClaudeEyesStudio", "app")
sys.path.insert(0, APP)
from eyeslib.sprite import mapengine as ME, worldbuild as WB, tilemaker as TM  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import towns as TW  # noqa: E402  (Claude, 2026-12-07: streets, squares and walls)
WS = os.path.join(HERE, "sfws")
NAME = "ashen_world"
ARGS = sys.argv[1:]


def arg(k, d=None):
    return ARGS[ARGS.index(k) + 1] if k in ARGS else d


# every art run, newest first: a later pass redraws what an earlier one got wrong (art2: no bricks or pots, art3: the
# swamp, snow, rock and street again); --run / --run2 put a chosen run in front
RUNS = sorted(glob.glob(os.path.join(HERE, "runs", "*_world_art*")), key=lambda r: os.path.basename(r)[:15], reverse=True)
RUNS = [r for r in (arg("--run2"), arg("--run")) if r] + RUNS
ME.TEX_TILES = 4          # a ground texture covers 4 x 4 tiles: 128 px, one art pixel per world pixel at tile 32

# ------------------------------------------------------------------------------------------------ cutting the art
def art(name, seed):
    """the picture's 128 x 128 art pixels (the 1024 picture is pixel art on an 8 px grid); the newest pass wins"""
    for run in RUNS:
        f = os.path.join(run, "%s_s%d_pix_full.png" % (name, seed))
        if os.path.exists(f):
            return np.asarray(Image.open(f).convert("RGB").resize((128, 128), Image.NEAREST)).astype(np.int32)
    raise FileNotFoundError("%s seed %d" % (name, seed))


def key(a):
    """light flat background (SightForge's grey) keyed out -> RGBA, and the background's brightness"""
    mx, mn = a.max(2), a.min(2)
    sat = (mx - mn) / np.maximum(mx, 1)
    border = np.concatenate([a[0], a[-1], a[:, 0], a[:, -1]])
    bg = np.median(border, 0)
    bgL = bg.max()
    d = np.abs(a - bg).sum(2)
    keep = ~((d < 54) | ((sat < 0.12) & (np.abs(mx - bgL) < 26)))
    out = np.zeros(a.shape[:2] + (4,), np.uint8)
    out[..., :3] = np.clip(a, 0, 255)
    out[..., 3] = keep * 255
    return out, bg, bgL


def cutout(name, seed, kind, k=1.0):
    if name == "h_curtain" and seed in CURTAIN:
        src, sd, how = CURTAIN[seed]
        o = _cutout(src, sd, kind, 1.0)
        w = o.shape[1]
        side = o[:, :int(0.3 * w)]
        o = np.concatenate([side, side[:, ::-1]] if how == "mirror" else [side, o[:, int(0.7 * w):]], 1)
        if abs(k - 1.0) > 1e-6:
            h, w = o.shape[:2]
            o = np.asarray(Image.fromarray(np.ascontiguousarray(o), "RGBA").resize((max(1, int(round(w * k))), max(1, int(round(h * k)))), Image.NEAREST))
        return np.ascontiguousarray(o)
    return _cutout(name, seed, kind, k)


def _cutout(name, seed, kind, k=1.0):
    """the piece alone: keyed, stray specks gone, only the main thing kept (the biggest part and what touches it),
    a tree's drawn shadow turned into a soft real one, trimmed, and scaled by k on whole art pixels"""
    a = art(name, seed)
    o, bg, bgL = key(a)
    al = o[..., 3] > 0
    for _ in range(2):                                          # specks: a pixel with at most one neighbour goes
        p = np.pad(al, 1)
        n = sum(p[1 + dy:p.shape[0] - 1 + dy, 1 + dx:p.shape[1] - 1 + dx] for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dx or dy)
        al &= n > 1
    lab, nn = ndimage.label(al, np.ones((3, 3), bool))
    if nn > 1:
        sz = ndimage.sum(np.ones_like(lab), lab, range(1, nn + 1))
        big = int(np.argmax(sz)) + 1
        near = ndimage.binary_dilation(lab == big, iterations=3)
        keep = [big] + [i + 1 for i in range(nn) if i + 1 != big and sz[i] >= 0.04 * sz.max() and (near & (lab == i + 1)).any()]
        al = np.isin(lab, keep)
    o[..., 3] = al * 255
    if kind == "tree":
        # the grey shadow drawn under it: the background's own colour made darker (every channel by the same share),
        # in the lower part of the picture
        mx = a.max(2)
        ratio = a / np.maximum(bg, 1)
        flat = (ratio.max(2) - ratio.min(2)) < 0.05
        ys = np.nonzero(al.any(1))[0]
        low = np.zeros_like(al)
        low[int(ys.min() + 0.62 * (ys.max() - ys.min())):] = True
        sh = al & low & flat & (mx < bgL - 8) & (mx > bgL - 95)
        o[sh, :3] = (12, 10, 16)
        o[sh, 3] = 96
    ys, xs = np.nonzero(o[..., 3] > 0)
    o = o[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    if abs(k - 1.0) > 1e-6:
        h, w = o.shape[:2]
        o = np.asarray(Image.fromarray(o, "RGBA").resize((max(1, int(round(w * k))), max(1, int(round(h * k)))), Image.NEAREST))
    return np.ascontiguousarray(o)


# ------------------------------------------------------------------------------------------------ the kit
# (art name, seeds, kind, biomes {land: chance per tile}, spacing in tiles, scale on art pixels, extra)
# seeds picked by looking at the art: the ones drawn in a flower pot are left out
NATURE = [
    ("t_oak", (11, 33, 44), "tree", {"grass": 0.018, "forest": 0.07}, 2.0, 2.0, {}),
    ("t_pine", (33, 44), "tree", {"forest": 0.04, "stone": 0.02, "grass": 0.004}, 1.8, 2.0, {}),
    ("t_dead", (22, 44, 33), "tree", {"swamp": 0.025, "desert": 0.008, "grass": 0.003, "stone": 0.004}, 2.0, 2.0, {}),
    ("t_willow", (11, 33, 44), "tree", {"swamp": 0.03, "grass": 0.003}, 2.0, 2.0, {"shore": 3}),
    ("t_snowpine", (33, 44), "tree", {"snow": 0.035, "stone": 0.006}, 1.8, 2.0, {}),
    ("t_thorn", (11, 33, 44), "tree", {"forest": 0.025, "swamp": 0.005}, 2.0, 2.0, {}),
    ("t_charred", (44,), "tree", {"desert": 0.015, "stone": 0.003}, 2.2, 2.0, {}),
    ("t_mushroom", (33, 44), "tree", {"swamp": 0.012, "forest": 0.004}, 2.2, 2.0, {}),
    ("r_boulder", (33, 44), "rock", {"grass": 0.006, "forest": 0.006, "sand": 0.005}, 1.6, 1.0, {}),
    ("r_dark", (33, 44), "rock", {"stone": 0.06, "desert": 0.012}, 1.2, 0.5, {}),
    ("r_snow", (11, 33, 44), "rock", {"snow": 0.04}, 1.2, 0.5, {}),
    ("r_crystal", (11, 33, 44), "rock", {"stone": 0.008, "snow": 0.004}, 1.5, 0.5, {}),
    ("r_obsidian", (33, 44), "rock", {"desert": 0.03}, 1.2, 0.5, {}),
    ("r_sea", (33, 44), "rock", {"sand": 0.05}, 1.2, 0.5, {"shore": 2}),
    ("r_ore", (22, 33, 44), "rock", {"stone": 0.012, "snow": 0.003}, 1.5, 0.5, {}),
    ("b_berry", (11,), "bush", {"grass": 0.02, "forest": 0.02}, 0.8, 0.5, {}),
    ("b_bones", (33, 44), "bush", {"desert": 0.02, "stone": 0.006, "swamp": 0.004}, 1.0, 0.5, {}),
    ("b_mush", (33,), "bush", {"swamp": 0.04, "forest": 0.012}, 0.8, 0.5, {}),
    ("b_fern", (11,), "bush", {"forest": 0.09, "swamp": 0.02}, 0.7, 0.5, {}),
    ("b_reeds", (33, 11), "bush", {"swamp": 0.12, "grass": 0.01, "sand": 0.02}, 0.7, 0.5, {"shore": 2}),
    ("b_flowers", (11,), "bush", {"grass": 0.03}, 0.7, 0.5, {}),
    ("b_shrub", (11, 22), "bush", {"grass": 0.03, "stone": 0.025, "desert": 0.01, "snow": 0.01}, 0.7, 0.5, {}),
    ("b_bramble", (11, 44), "bush", {"forest": 0.05, "grass": 0.015}, 0.7, 0.5, {}),
    ("c_grass", (11, 22), "grass", {"grass": 0.45, "forest": 0.18}, 0.5, 0.25, {}),
    ("c_swampgrass", (11, 22), "grass", {"swamp": 0.45}, 0.5, 0.25, {}),
    ("c_snowgrass", (11, 22), "grass", {"snow": 0.12, "stone": 0.06}, 0.5, 0.25, {}),
    ("c_ashgrass", (11, 22), "grass", {"desert": 0.18}, 0.5, 0.25, {}),
]
# buildings: (art name, seeds, scale on whole art pixels, footprint radius in tiles)
# Claude, 2026-12-06: sized from the hero by the scale research (research_notes/Emberdeep world asset scale): the hero
# is 58 px; a cottage stands ~3-4 heroes tall, a tavern, chapel or tower ~5, a keep ~6-7, a tree ~3-3.5, a door ~1.
# SightForge draws on an 8 px grid (128 art pixels), so the pieces grow in whole steps: x2 for houses and trees, x3 for
# the big ones; the well, stalls and large boulders stay at the hero's own pixel size.
BUILD = {
    "h_house": ((11, 22, 33, 44), 2.0, 3.0), "h_stonehouse": ((33, 44), 2.0, 2.8), "h_tavern": ((11, 44), 3.0, 5.0),
    "h_smithy": ((33, 44), 2.0, 3.0), "h_stilt": ((33,), 2.0, 2.8), "h_tent": ((33, 44), 2.0, 2.2),
    "h_lighthouse": ((22, 33, 44), 3.0, 2.6), "h_dock": ((33, 44), 2.0, 3.0), "h_ship": ((33, 44), 3.0, 5.0),
    "h_keep": ((22, 33, 44), 3.0, 6.0), "h_tower": ((11, 33, 44), 3.0, 3.2), "h_wall": ((11, 33, 44), 2.0, 3.2),
    "h_crypt": ((22, 33, 44), 2.0, 3.6), "h_cave": ((11, 33, 44), 2.0, 3.6), "h_beacon": ((33, 44), 3.0, 2.6),
    "h_well": ((33,), 1.0, 1.4), "h_windmill": ((11, 33), 3.0, 2.4), "h_chapel": ((33, 44), 3.0, 3.0),
    "h_stall": ((33, 44), 1.0, 1.8), "h_statue": ((11, 22, 33, 44), 2.0, 1.8),
    # Claude, 2026-12-07: the fourth pass (gen_world_art4.py) - a plain stretch of castle wall, a fountain, a barn,
    # a tall town house and a shop, for the streets and squares towns.py lays out
    "h_curtain": ((11, 12, 33, 34), 2.0, 3.2), "h_fountain": ((11, 33, 44), 2.0, 2.0), "h_barn": ((11, 22, 44), 2.0, 3.6),
    "h_townhouse": ((11, 22, 33, 44), 2.0, 3.0), "h_shop": ((11, 22, 44), 2.0, 3.0),
}
# Claude, 2026-12-07: what makes a place look lived in (gen_world_art4.py), set only where towns.py puts them:
# (art name, seeds picked from review\art4_sheet.png, scale on whole art pixels, blocks the way)
PROPS = {
    "p_fence": ((11, 44, 22), 1.0, True), "p_lamp": ((11, 22, 33, 44), 1.0, True), "p_barrels": ((11, 22, 33), 1.0, True),
    "p_crates": ((11, 33, 44), 1.0, True), "p_hay": ((22, 33, 44), 0.5, True), "p_cart": ((11, 22, 33, 44), 1.0, True),
    "p_woodpile": ((11, 22, 33), 1.0, True), "p_bench": ((11, 22, 33, 44), 1.0, False), "p_board": ((44,), 1.0, True),
    "p_banner": ((11, 22, 33, 44), 1.0, True), "p_scarecrow": ((11, 33, 44), 1.0, False), "p_planter": ((11, 33, 44), 1.0, False),
    "p_garden": ((11, 22, 33, 44), 1.0, False), "p_wheat": ((11, 22), 1.0, False),
}
# the model drew an arch into every stretch of wall it was asked for, so the plain curtain wall is made from them: the
# solid towered sides kept and the arch between them left out (review\try_walls.png). "seed" -> (art, seed, how)
CURTAIN = {11: ("h_curtain", 11, "mirror"), 12: ("h_curtain", 11, "solid"), 33: ("h_wall", 33, "solid"), 34: ("h_wall", 33, "mirror")}
NOBLOCK = ("h_dock", "h_wall")     # a dock is walked on; a gatehouse is walked through (its arch is the way in)
PICKS = {}            # (filled in after looking at the art: name -> seeds; else BUILD's seeds)


def pieces():
    out, names = [], []
    for name, seeds, kind, biomes, spacing, k, extra in NATURE:
        ok = []
        for s in seeds:
            try:
                ok.append(cutout(name, s, kind, k))
            except (FileNotFoundError, ValueError) as e:
                print("skip", name, s, e)
        for i, rgba in enumerate(ok):
            p = {"name": "%s_%d" % (name, i), "rgba": rgba, "kind": kind, "spacing": spacing,
                 "biomes": {b: c / len(ok) for b, c in biomes.items()}, "scale": [0.92, 1.08] if kind != "grass" else [0.8, 1.15]}
            if kind == "bush":
                p["blocks"] = False
            if kind == "rock":
                p["radius"] = max(5.0, 0.3 * rgba.shape[1])
            if kind == "tree":
                p["radius"] = max(6.0, 0.13 * rgba.shape[1])
            p.update(extra)
            out.append(p)
            names.append(p["name"])
    for name, (seeds, k, fp) in BUILD.items():
        for i, s in enumerate(PICKS.get(name, seeds)):
            try:
                rgba = cutout(name, s, "building", k)
            except (FileNotFoundError, ValueError) as e:
                print("skip", name, s, e)
                continue
            out.append({"name": "%s_%d" % (name, i), "rgba": rgba, "kind": "other", "spacing": 1.0, "biomes": {"grass": 1e-9},
                        "blocks": name not in NOBLOCK, "radius": max(8.0, 0.32 * rgba.shape[1]), "scale": [1.0, 1.0],
                        "flip": name in TW.FLIPS or name == "h_ship", "sway": 0.0})
            names.append(out[-1]["name"])
    for name, (seeds, k, blocks) in PROPS.items():
        for i, s in enumerate(PICKS.get(name, seeds)):
            try:
                rgba = cutout(name, s, "building", k)
            except (FileNotFoundError, ValueError) as e:
                print("skip", name, s, e)
                continue
            out.append({"name": "%s_%d" % (name, i), "rgba": rgba, "kind": "other", "spacing": 1.0, "biomes": {"grass": 1e-9},
                        "blocks": blocks, "radius": max(5.0, 0.26 * rgba.shape[1]), "scale": [1.0, 1.0],
                        "flip": name in TW.FLIPS, "sway": 0.0})
            names.append(out[-1]["name"])
    return out, names


# ------------------------------------------------------------------------------------------------ towns and castles
NEED = {"city": 38, "town": 24, "port": 18, "village": 16, "homestead": 18, "castle": 16, "crypt": 7, "dungeon": 4,
        "landmark": 4, "lighthouse": 6, "beacon": 3, "shrine": 3, "lair": 5, "start": 4}
LAYOUT = {
    "city": ["h_keep", "h_chapel", "h_tavern", "h_tavern", "h_smithy", "h_smithy", "h_well", "h_well", "h_statue", "h_statue",
             "h_stall", "h_stall", "h_stall", "h_stall", "h_stall", "h_tower", "h_tower", "h_tower", "h_tower"]
            + ["h_stonehouse"] * 12 + ["h_house"] * 12 + ["h_windmill", "h_windmill"],
    "town": ["h_tavern", "h_smithy", "h_chapel", "h_well", "h_statue", "h_stall", "h_stall", "h_stall", "h_tower"]
            + ["h_stonehouse"] * 5 + ["h_house"] * 7 + ["h_windmill"],
    "port": ["@h_dock", "@h_dock", "~h_ship", "h_tavern", "h_stall", "h_stall", "h_house", "h_house", "h_stonehouse",
             "h_well", "h_smithy"],
    "village": ["h_house", "h_house", "h_house", "h_well", "h_windmill"],
    "homestead": ["h_tent", "h_well"],
    "castle": ["h_keep", "h_tower", "h_tower", "h_tower", "h_tower", "h_wall", "h_wall", "h_wall", "h_wall"],
    "crypt": ["h_crypt", "h_statue", "t_dead", "t_dead"],
    "dungeon": ["h_cave"],
    "landmark": ["h_statue"],
    "lighthouse": ["@h_lighthouse", "h_house"],
    "beacon": ["h_beacon"],
    "shrine": ["h_statue"],
    "lair": ["b_bones", "b_bones", "t_dead"],
}
CRYPTISH = ("crypt", "catacomb", "barrow", "chapel", "tomb", "grave")


DOORED = TW.DOORED + ("h_crypt", "h_cave")


def raise_places(m, D, ed, kitnames, T, seed=5, sizes=None, taken0=None, skip=()):
    """every place's buildings: big ones first, nearest the middle, never on a road, a cliff, water or each other.
    @ wants the shore (a dock, a lighthouse), ~ wants open water beside it (a ship). -> plan columns
    Claude, 2026-12-07: the map audit found wells and stalls drawn inside taverns and keeps, and a windmill standing
    on a tavern's doorstep: the old test only kept the feet apart, but a picture reaches far above its feet. Now
    every building also claims the rectangle its picture covers and, if it has a door, a lane in front of the door;
    a new building's picture may not cover any of that, nor its feet stand in it."""
    rng = np.random.default_rng(seed)
    H, W = D["biomes"].shape
    water = np.isin(D["biomes"], WB.WATER)
    bad = water | D["ring"] | D["ramp"] | D["bridge"] | ndimage.binary_dilation(D["road_tiles"], iterations=1)
    taken = taken0.copy() if taken0 is not None else np.zeros((H, W), bool)
    wdist = ndimage.distance_transform_edt(~water)
    ldist = ndimage.distance_transform_edt(water)
    biome_names = WB.BIOMES
    rich = {(p["name"]): p for p in ed["places"]}
    idx = {n: i for i, n in enumerate(kitnames)}
    cols = {"x": [], "y": [], "piece": []}

    def variants(base):
        return [i for n, i in idx.items() if n.rsplit("_", 1)[0] == base]

    def put(vi, tx, ty):
        cols["x"].append((tx + 0.5) * T)
        cols["y"].append((ty + 0.5) * T)
        cols["piece"].append(vi)

    def box(vi, x, y):
        """the tiles the picture covers: [x0, x1) x [y0, y1) around the feet at (x, y)"""
        w, h = sizes[vi] if sizes else (2 * T, 2 * T)
        hw = 0.46 * w / T
        return int(math.floor(x - hw)), int(math.ceil(x + hw)), int(math.floor(y - 0.88 * h / T)), int(math.ceil(y + 0.6))

    def box_free(vi, x, y):
        x0, x1, y0, y1 = box(vi, x, y)
        x0, y0, x1, y1 = max(0, x0), max(0, y0), min(W, x1), min(H, y1)
        return x1 <= x0 or y1 <= y0 or not taken[y0:y1, x0:x1].any()

    def claim(vi, base, x, y):
        x0, x1, y0, y1 = box(vi, x, y)
        taken[max(0, y0):max(0, y1), max(0, x0):max(0, x1)] = True
        if base in DOORED:                                  # the doorstep and the way up to it stay open
            taken[max(0, int(y)):min(H, int(y) + 4), max(0, int(x) - 1):min(W, int(x) + 3)] = True

    def free(cx, cy, r, mask):
        y0, y1, x0, x1 = int(cy - r), int(cy + r) + 1, int(cx - r), int(cx + r) + 1
        if y0 < 1 or x0 < 1 or y1 >= H - 1 or x1 >= W - 1:
            return False
        yy, xx = np.mgrid[y0:y1, x0:x1]
        disc = (yy - cy) ** 2 + (xx - cx) ** 2 <= r * r
        return not (mask[y0:y1, x0:x1][disc]).any()

    def mark(cx, cy, r):
        y0, y1, x0, x1 = max(0, int(cy - r)), min(H, int(cy + r) + 1), max(0, int(cx - r)), min(W, int(cx + r) + 1)
        yy, xx = np.mgrid[y0:y1, x0:x1]
        taken[y0:y1, x0:x1] |= (yy - cy) ** 2 + (xx - cx) ** 2 <= r * r

    placed, missed = 0, []
    for p in m["places"]:
        rp = rich.get(p["name"], {})
        kind = rp.get("kind", p["kind"])
        if kind == "dungeon" and any(w in p["name"].lower() for w in CRYPTISH):
            kind = "crypt"
        if kind in skip:
            continue
        lay = list(LAYOUT.get(kind, []))
        if not lay:
            continue
        cx, cy = float(p["x"]), float(p["y"])
        ti, tj = int(min(max(cy, 0), H - 1)), int(min(max(cx, 0), W - 1))
        land = biome_names[int(D["biomes"][ti, tj])]
        if kind == "village" and land == "swamp":
            lay = ["h_stilt" if b == "h_house" else b for b in lay]
        if land in ("snow", "stone"):
            lay = ["h_stonehouse" if b == "h_house" else b for b in lay]
            lay = [b for b in lay if b != "h_windmill"]
        R = float(p.get("radius", 4))
        for want in lay:
            mode = want[0] if want[0] in "@~" else ""
            base = want.lstrip("@~")
            fp = BUILD[base][2] if base in BUILD else 1.0
            vs = variants(base)
            if not vs:
                continue
            vi = vs[int(rng.integers(0, len(vs)))]
            boxed = base in BUILD                               # trees and bones (crypts, lairs) need no rectangle
            done = False
            for ring in np.arange(0.0 if kind in ("dungeon", "crypt", "landmark", "beacon", "shrine", "lair") else 1.5, R + 6, 0.75):
                n = max(1, int(2 * math.pi * ring / 1.2))
                a0 = rng.uniform(0, 2 * math.pi)
                for k in range(n):
                    a = a0 + 2 * math.pi * k / n
                    x, y = cx + ring * math.cos(a), cy + ring * math.sin(a) * 0.85
                    xi, yi = int(x), int(y)
                    if not (2 <= xi < W - 2 and 2 <= yi < H - 2):
                        continue
                    if mode == "~":
                        if not (water[yi, xi] and 2.5 <= ldist[yi, xi] <= 6 and free(x, y, fp, taken)):
                            continue
                        if boxed and not box_free(vi, x, y):
                            continue
                    else:
                        if mode == "@" and not (1.0 <= wdist[yi, xi] <= 3.5):
                            continue
                        # Claude, 2026-12-06: a shore piece stands at the water's edge - only its foot must be on dry
                        # land, or no dock or lighthouse ever fits at the new sizes
                        if not free(x, y, min(fp, 1.2) * 0.9 if mode == "@" else fp * 0.9, bad | taken):
                            continue
                        if mode != "@" and base != "h_cave" and ring > R + 2.5 and kind not in ("crypt", "lair"):
                            continue
                        if boxed and not box_free(vi, x, y):
                            continue
                    put(vi, x, y)
                    mark(x, y, fp)
                    if boxed:
                        claim(vi, base, x, y)
                    placed += 1
                    done = True
                    break
                if done:
                    break
            if not done:
                missed.append("%s:%s" % (p["name"], base))
    print("buildings", placed, "missed", len(missed), missed[:12], flush=True)
    return cols


# ------------------------------------------------------------------------------------------------ places you can reach
# Claude, 2026-12-07: the map audit found beacons, lairs and shrines on islets and cliff tops no one could walk to, and
# the two far isles reached by nothing at all. Boats now sail between the ports (play.gd), so the land around every
# port counts as reached; any other place that is still cut off moves to the nearest open ground of its own region
# that can be walked to (towns, cities and castles stay where they are).
FIXED = ("city", "town", "port", "village", "homestead", "start", "castle")


def settle_places(m, D, ed, region):
    H, W = D["biomes"].shape
    water = np.isin(D["biomes"], WB.WATER)
    lab, n = ndimage.label(~D["solid"])
    ok = set(np.unique(lab[D["reach"]]).tolist()) - {0}
    for p in ed["places"]:
        if p["kind"] == "port":                              # a boat calls here
            x, y = int(p["x"]), int(p["y"])
            win = lab[max(0, y - 8):y + 9, max(0, x - 8):x + 9]
            ok |= set(np.unique(win[win > 0]).tolist())
    allowed = np.isin(lab, sorted(ok)) & ~water & ~D["ring"] & ~D["ramp"] & ~D["bridge"]
    road = ndimage.binary_dilation(D["road_tiles"], iterations=1)
    room = ndimage.distance_transform_edt(allowed & ~road)
    rad = {p["name"]: float(p.get("radius", 2)) for p in m["places"]}
    at = {p["name"]: (float(p["x"]), float(p["y"])) for p in ed["places"]}
    byname = {p["name"]: p for p in m["places"]}
    moved = []
    for p in ed["places"]:
        if p["kind"] in FIXED:
            continue
        x, y = int(p["x"]), int(p["y"])
        if allowed[max(0, y - 2):y + 3, max(0, x - 2):x + 3].any():
            continue
        need = min(4.0, max(2.5, NEED.get(p["kind"], 3) * 0.6))
        mine = rad.get(p["name"], 2.0)
        best = None
        for R in (60, 200, 700, 2100):
            y0, y1, x0, x1 = max(0, y - R), min(H, y + R + 1), max(0, x - R), min(W, x + R + 1)
            cand = (room[y0:y1, x0:x1] >= need) & (region[y0:y1, x0:x1] == int(p.get("region", 0)))
            ys, xs = np.nonzero(cand)
            if not len(ys):
                continue
            ys, xs = ys + y0, xs + x0
            for j in np.argsort((xs - x) ** 2 + (ys - y) ** 2)[:600]:
                cx_, cy_ = xs[j] + 0.5, ys[j] + 0.5
                if all((cx_ - a) ** 2 + (cy_ - b) ** 2 >= (mine + rad.get(nm, 2.0) + 3) ** 2
                       for nm, (a, b) in at.items() if nm != p["name"]):
                    best = (float(cx_), float(cy_))
                    break
            if best:
                break
        if best is None:
            print("no reachable ground for", p["name"], flush=True)
            continue
        moved.append("%s %.0f tiles" % (p["name"], math.hypot(best[0] - p["x"], best[1] - p["y"])))
        p["x"], p["y"] = best
        at[p["name"]] = best
        if p["name"] in byname:
            byname[p["name"]]["x"], byname[p["name"]]["y"] = best
    print("places moved to reachable ground", len(moved), moved, flush=True)
    return moved


# ------------------------------------------------------------------------------------------------ ground pictures
# (picked from SightForge's second pass, which has no bricks; the ash is darkened for the Ashen Waste)
#  (the swamp, snow, rock and street from the third pass, which drew them without grids, trees or walls)
GROUND = {"grass": ("g_grass", 11), "forest": ("g_forest", 11), "swamp": ("g_swamp", 44), "desert": ("g_ash", 33, 0.72),
          "snow": ("g_snow", 44), "stone": ("g_stone", 44), "sand": ("g_sand", 33), "road": ("g_road", 11),
          "paved": ("g_paved", 33), "bridge": ("g_planks", 22), "cliff": ("g_cliff", 11)}
OVERLAY = {"lava": ("g_lava", 11), "ice": ("g_ice", 22)}


def picture(name, seed, darken=1.0):
    a = art(name, seed).astype(np.float32) * darken
    return np.dstack([np.clip(a, 0, 255), np.full(a.shape[:2], 255, np.float32)]).astype(np.uint8)


def preview(m, D, pcs, town, T, half=None):
    """Claude, 2026-12-07: the layouts drawn without building the world (--plan-only): ground, streets and every
    building and prop at its feet, for a city, a town, a port, two villages, two castles and the homestead
    -> review\\plan_<place>.png"""
    pics = {layer: picture(*v) for layer, v in GROUND.items()}
    names_b = WB.BIOMES
    water = np.isin(D["biomes"], WB.WATER)
    road2, k = D["road2"], int(D["roadK"])
    H, W = D["biomes"].shape
    want = arg("--places", "Last Bell,Wick's End,Gallowsport,Ashford Mill,Coldbrook,Thornwall Keep,Kingsgate Castle,Homestead").split(",")
    out = os.path.join(HERE, "review")
    os.makedirs(out, exist_ok=True)
    X, Y, P = np.array(town["x"]), np.array(town["y"]), np.array(town["piece"])
    F = np.array(town["flip"])
    for p in m["places"]:
        if p["name"] not in want:
            continue
        hw = int(half or max(26, float(p["radius"]) + 8))
        cx, cy = int(p["x"]), int(p["y"])
        x0, y0 = max(0, cx - hw), max(0, cy - hw)
        x1, y1 = min(W, cx + hw), min(H, cy + hw)
        can = np.zeros(((y1 - y0) * T, (x1 - x0) * T, 4), np.uint8)
        for ty in range(y0, y1):
            for tx in range(x0, x1):
                if water[ty, tx]:
                    tile = np.array([18, 30, 44, 255], np.uint8)
                else:
                    rr = road2[ty * k:(ty + 1) * k, tx * k:(tx + 1) * k]
                    lay = names_b[int(D["biomes"][ty, tx])]
                    if rr.size and rr.max() > 110:
                        lay = "paved" if rr[..., 1].max() >= rr[..., 0].max() else "road"
                    pic = pics.get(lay, pics["grass"])
                    tile = pic[(ty % 4) * 32:(ty % 4 + 1) * 32, (tx % 4) * 32:(tx % 4 + 1) * 32]
                if D["ring"][ty, tx]:
                    tile = (tile.astype(np.int32) * np.array([0.55, 0.55, 0.6, 1.0])).astype(np.uint8)
                can[(ty - y0) * T:(ty - y0 + 1) * T, (tx - x0) * T:(tx - x0 + 1) * T] = tile
        im = Image.fromarray(can, "RGBA")
        sel = np.nonzero((X >= x0 * T - 200) & (X < x1 * T + 200) & (Y >= y0 * T - 50) & (Y < y1 * T + 400))[0]
        for j in sel[np.argsort(Y[sel])]:
            a = pcs[int(P[j])]["rgba"]
            spr = Image.fromarray(a, "RGBA")
            if F[j]:
                spr = spr.transpose(Image.FLIP_LEFT_RIGHT)
            lx, ty_ = int(X[j] - x0 * T - a.shape[1] / 2), int(Y[j] - y0 * T - a.shape[0])
            im.alpha_composite(spr, (max(0, lx), max(0, ty_)), (max(0, -lx), max(0, -ty_)))
        if im.width > 2600:
            im = im.resize((im.width // 2, im.height // 2), Image.LANCZOS)
        f = os.path.join(out, "plan_%s.png" % "".join(c for c in p["name"] if c.isalnum()))
        im.convert("RGB").save(f)
        print("preview", f, flush=True)


def main():
    t0 = time.time()
    dens = float(arg("--density", "1.0"))
    print("art", [os.path.basename(r) for r in RUNS], flush=True)
    m = ME.load_map(WS, NAME)
    ed = json.load(open(os.path.join(WS, "gametools", "maps", NAME, "emberdeep_world.json")))
    rich = {p["name"]: p for p in ed["places"]}
    for p in m["places"]:                                   # room for every place's buildings, kept clear of trees
        k = rich.get(p["name"], {}).get("kind", p["kind"])
        p["radius"] = max(float(p.get("radius", 2)), NEED.get(k, 2))
    T = int(m["tile"])
    pcs, names = pieces()
    kit = WB.make_kit(WS, NAME + "_kit", pcs)
    print("kit", len(names), "pieces", round(time.time() - t0, 1), "s", flush=True)
    D = ME.derive(m)
    print("derived", D["report"], flush=True)
    region = np.asarray(Image.open(os.path.join(WS, "gametools", "maps", NAME, "region.png")).convert("L"))
    settle_places(m, D, ed, region)
    sizes = {i: (int(p["rgba"].shape[1]), int(p["rgba"].shape[0])) for i, p in enumerate(pcs)}
    # Claude, 2026-12-07: towns, cities, villages, ports, castles and the homestead laid out along streets and squares
    # (towns.py); their streets go into the map as roads and the map is worked out again with them
    ends = TW.prepare(m, ed, WB.WATER)                     # level ground under them, old roads stop at their edge
    D = ME.derive(m)
    tp = TW.plan(m, D, ed, names, sizes, T, WB.WATER, WB.BIOMES, ends=ends)
    m["roads"] = list(m.get("roads") or []) + tp["streets"]
    for p in m["places"]:
        b = tp["boxes"].get(p["name"])
        if b:
            far = max(abs(b[0] - p["x"]), abs(b[2] - p["x"]), abs(b[1] - p["y"]), abs(b[3] - p["y"]))
            p["radius"] = max(float(p["radius"]), round(far + 1.0, 1))
    D = ME.derive(m)
    print("derived with the streets", D["report"], flush=True)
    town = raise_places(m, D, ed, names, T, sizes=sizes, taken0=tp["taken"], skip=TW.SETTLED)
    for k in ("x", "y", "piece"):
        town[k] = list(tp["cols"][k]) + list(town[k])
    town["flip"] = list(tp["cols"]["flip"]) + [0] * (len(town["x"]) - len(tp["cols"]["flip"]))
    if "--plan-only" in ARGS:
        preview(m, D, pcs, town, T)
        print("DONE plan", round(time.time() - t0, 1), "s", flush=True)
        return
    orig = WB.plant
    kinds = np.array([{"grass": 0, "bush": 1, "rock": 2, "tree": 3}.get(p["kind"], 4) for p in pcs], np.int8)
    pw = np.array([sizes[i][0] for i in range(len(pcs))], np.float32)
    ph = np.array([sizes[i][1] for i in range(len(pcs))], np.float32)

    def clear_buildings(plan):
        """Claude, 2026-12-07: no tree, rock or bush inside a building's picture, or standing close in front of it
        where its crown would hide the walls and the door (the audit found 66 of them, most in beacons and caves)"""
        X, Y, P = plan["x"].astype(np.float32), plan["y"].astype(np.float32), plan["piece"].astype(np.int64)
        K = kinds[P]
        order = np.argsort(X)
        xs = X[order]
        drop = np.zeros(len(X), bool)
        for bx, by, bp in zip(town["x"], town["y"], town["piece"]):
            if kinds[bp] != 4:
                continue
            w, h = sizes[bp]
            lo, hi = np.searchsorted(xs, bx - 0.5 * w - 140), np.searchsorted(xs, bx + 0.5 * w + 140)
            j = order[lo:hi]
            dx, dy = np.abs(X[j] - bx), Y[j] - by
            k = K[j]
            tall = (k >= 2) & (dx < 0.5 * w + 0.3 * pw[P[j]]) & (dy > -0.92 * h) & (dy < 0.55 * ph[P[j]] + 8)
            low = (k == 1) & (dx < 0.47 * w) & (dy > -0.7 * h) & (dy < 40)
            drop[j[tall | low]] = True
        n0 = len(X)
        keep = ~drop
        for k_, v in list(plan.items()):
            if isinstance(v, np.ndarray) and len(v) == n0:
                plan[k_] = v[keep]
        plan["total"] = int(keep.sum())
        print("cleared from buildings", int(drop.sum()), "trees, rocks and bushes", flush=True)
        return plan

    def plant(kit_, ground, seed=0, keep_clear=None, density=1.0, limit=3000000):
        plan = clear_buildings(orig(kit_, ground, seed, keep_clear, density, limit))
        n = len(town["x"])
        if n:
            plan["x"] = np.concatenate([plan["x"], np.array(town["x"], np.float32)])
            plan["y"] = np.concatenate([plan["y"], np.array(town["y"], np.float32)])
            plan["piece"] = np.concatenate([plan["piece"], np.array(town["piece"], np.uint16)])
            plan["variant"] = np.concatenate([plan["variant"], np.zeros(n, np.uint8)])
            plan["flip"] = np.concatenate([plan["flip"], np.array(town["flip"], np.uint8)])
            plan["scale"] = np.concatenate([plan["scale"], np.full(n, 128, np.uint8)])
            plan["total"] = int(plan["total"]) + n
        print("planted", plan["total"], "limited" if plan.get("limited") else "", flush=True)
        return plan
    WB.plant = plant
    pics = {layer: picture(*v) for layer, v in GROUND.items()}
    info = ME.build(WS, m, kit, NAME, seed=7, density=dens, chunk_tiles=32, max_level=50, spawn_every=9.0, pictures=pics)
    WB.plant = orig
    d = info["folder"]
    print("built", d, info.get("seconds"), "s", info.get("report"), flush=True)
    # Emberdeep's own layers beside SightForge's
    src = os.path.join(WS, "gametools", "maps", NAME)
    for f in ("region.png", "lava.png", "ice.png", "gloam.png", "danger.png", "world_map.png"):
        shutil.copy2(os.path.join(src, f), os.path.join(d, f))
    ed["walls"] = tp["walls"]                               # Claude, 2026-12-07: castle and city walls (walls.gd)
    ed["streets"] = tp["streets"]                           # Claude, 2026-12-07: the guards' and townsfolk's ways (people.gd)
    ed["boxes"] = {k: [round(float(x), 2) for x in v] for k, v in tp["boxes"].items()}
    json.dump(ed, open(os.path.join(d, "emberdeep_world.json"), "w"), indent=1)   # with the places that moved
    lava = np.asarray(Image.open(os.path.join(src, "lava.png")).convert("L")).astype(np.float32) / 255.0
    glow = ndimage.gaussian_filter(lava, 5.0) * 2.2 + ndimage.gaussian_filter(lava, 1.5) * 0.6
    Image.fromarray((np.clip(glow, 0, 1) * 255).astype(np.uint8), "L").save(os.path.join(d, "lava_glow.png"))
    for layer, v in OVERLAY.items():
        tile = np.asarray(TM.from_picture(picture(*v), 128, 32)[0])
        Image.fromarray(tile, "RGBA").save(os.path.join(d, "tex_%s.png" % layer))
    print("emberdeep layers ok", flush=True)
    if "--no-godot" not in ARGS:
        g = os.path.join(HERE, "godot", "world")
        os.makedirs(g, exist_ok=True)
        open(os.path.join(g, ".gdignore"), "w").close()
        dst = os.path.join(g, NAME)
        shutil.rmtree(dst, ignore_errors=True)
        shutil.copytree(d, dst, ignore=shutil.ignore_patterns("close_up.png", "bench*", "walk*", "check*"))
        print("copied to", dst, flush=True)
    print("DONE", round(time.time() - t0, 1), "s", flush=True)


if __name__ == "__main__":
    main()
