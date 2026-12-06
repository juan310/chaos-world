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
}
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
                        "blocks": name not in ("h_dock",), "radius": max(8.0, 0.32 * rgba.shape[1]), "scale": [1.0, 1.0],
                        "flip": name in ("h_house", "h_stonehouse", "h_stilt", "h_tent", "h_stall", "h_ship"), "sway": 0.0})
            names.append(out[-1]["name"])
    return out, names


# ------------------------------------------------------------------------------------------------ towns and castles
NEED = {"city": 34, "town": 22, "port": 18, "village": 12, "homestead": 8, "castle": 15, "crypt": 7, "dungeon": 4,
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


def raise_places(m, D, ed, kitnames, T, seed=5):
    """every place's buildings: big ones first, nearest the middle, never on a road, a cliff, water or each other.
    @ wants the shore (a dock, a lighthouse), ~ wants open water beside it (a ship). -> plan columns"""
    rng = np.random.default_rng(seed)
    H, W = D["biomes"].shape
    water = np.isin(D["biomes"], WB.WATER)
    bad = water | D["ring"] | D["ramp"] | D["bridge"] | ndimage.binary_dilation(D["road_tiles"], iterations=1)
    taken = np.zeros((H, W), bool)
    wdist = ndimage.distance_transform_edt(~water)
    ldist = ndimage.distance_transform_edt(water)
    biome_names = WB.BIOMES
    rich = {(p["name"]): p for p in ed["places"]}
    idx = {n: i for i, n in enumerate(kitnames)}
    cols = {"x": [], "y": [], "piece": []}

    def variants(base):
        return [i for n, i in idx.items() if n.rsplit("_", 1)[0] == base]

    def put(base, tx, ty):
        vs = variants(base)
        if not vs:
            return
        cols["x"].append((tx + 0.5) * T)
        cols["y"].append((ty + 0.5) * T)
        cols["piece"].append(vs[int(rng.integers(0, len(vs)))])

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
                    else:
                        if mode == "@" and not (1.0 <= wdist[yi, xi] <= 3.5):
                            continue
                        # Claude, 2026-12-06: a shore piece stands at the water's edge - only its foot must be on dry
                        # land, or no dock or lighthouse ever fits at the new sizes
                        if not free(x, y, min(fp, 1.2) * 0.9 if mode == "@" else fp * 0.9, bad | taken):
                            continue
                        if mode != "@" and base != "h_cave" and ring > R + 2.5 and kind not in ("crypt", "lair"):
                            continue
                    put(base, x, y)
                    mark(x, y, fp)
                    placed += 1
                    done = True
                    break
                if done:
                    break
            if not done:
                missed.append("%s:%s" % (p["name"], base))
    print("buildings", placed, "missed", len(missed), missed[:12], flush=True)
    return cols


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
    town = raise_places(m, D, ed, names, T)
    orig = WB.plant

    def plant(kit_, ground, seed=0, keep_clear=None, density=1.0, limit=3000000):
        plan = orig(kit_, ground, seed, keep_clear, density, limit)
        n = len(town["x"])
        if n:
            plan["x"] = np.concatenate([plan["x"], np.array(town["x"], np.float32)])
            plan["y"] = np.concatenate([plan["y"], np.array(town["y"], np.float32)])
            plan["piece"] = np.concatenate([plan["piece"], np.array(town["piece"], np.uint16)])
            plan["variant"] = np.concatenate([plan["variant"], np.zeros(n, np.uint8)])
            plan["flip"] = np.concatenate([plan["flip"], (np.arange(n) % 2).astype(np.uint8)])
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
    for f in ("region.png", "lava.png", "ice.png", "gloam.png", "danger.png", "emberdeep_world.json", "world_map.png"):
        shutil.copy2(os.path.join(src, f), os.path.join(d, f))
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
