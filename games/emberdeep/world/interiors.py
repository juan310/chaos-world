# Claude, 2026-12-06: the insides of Emberdeep's buildings, prepared on the studio PC for the Godot game.
#   1. every building piece of the world kit is read the way the world uses it (build_world.cutout) and measured:
#      where its door is (the darkest door-sized opening along its foot, as an offset from the piece's feet), how wide its
#      foot is, and how tall it stands across its width - the roofline. From that comes the room's floor plan: as wide as
#      the building, deeper where the building is taller, round in round towers, the door in the same place.
#   2. SightForge's interior pictures (gen_interior_art.py: furniture, floors, inner walls, keepers) are cut out, sized
#      to the hero (58 px tall) and packed into one atlas.
#   -> godot/assets/buildings.json, godot/assets/interior.png, godot/assets/interior.json
#   python interiors.py [--run <runs\..._interior>] [--keepers <runs\..._interior>] [--out <folder>]
import glob, json, math, os, sys
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ARGS = sys.argv[1:]


def arg(name, default=None):
    return ARGS[ARGS.index(name) + 1] if name in ARGS else default


sys.argv = [sys.argv[0]]                    # build_world reads its own arguments on import
sys.path.insert(0, HERE)
import build_world as BW  # noqa: E402

T = 32
SCALE = 2.0            # the room is the building's own shape, drawn at twice the building's pixel size so the hero fits
DEPTH_K = 0.42         # floor depth from standing height (a 3/4 view shows the front wall and the roof's slope)
ENTER = {              # building -> (room kind, shape, floor, wall)
    "h_house": ("house", "profile", "f_planks", "w_timber"),
    "h_stonehouse": ("stonehouse", "profile", "f_flagstone", "w_stone"),
    "h_tavern": ("tavern", "profile", "f_planks", "w_timber"),
    "h_smithy": ("smithy", "profile", "f_earth", "w_stone"),
    "h_stilt": ("stilt", "profile", "f_planks", "w_logs"),
    "h_chapel": ("chapel", "round", "f_chapel", "w_stone"),
    "h_keep": ("keep", "profile", "f_flagstone", "w_stone"),
    "h_tower": ("tower", "round", "f_flagstone", "w_stone"),
    "h_lighthouse": ("lighthouse", "round", "f_flagstone", "w_stone"),
    "h_windmill": ("windmill", "round", "f_earth", "w_logs"),
    # Claude, 2026-12-07: the town houses, shops and barns the new street layouts use
    "h_townhouse": ("house", "profile", "f_planks", "w_timber"),
    "h_shop": ("shop", "profile", "f_flagstone", "w_stone"),
    "h_barn": ("barn", "profile", "f_earth", "w_logs"),
}
# Claude, 2026-12-07: cave mouths and crypt doors lead down into dungeon.gd's halls; only their doors are measured
MOUTHS = {"h_cave": "dungeon", "h_crypt": "crypt"}


def feet(a):
    """the same feet SightForge's kit finds (worldbuild._feet): the middle of the lowest tenth, on the bottom row"""
    m = a[..., 3] > 60
    ys = np.nonzero(m.any(1))[0]
    band = m[max(0, ys.max() - max(1, int(0.1 * (ys.max() - ys.min() + 1)))):ys.max() + 1]
    xs = np.nonzero(band.any(0))[0]
    return float((xs.min() + xs.max() + 1) / 2.0), float(ys.max() + 1)


def find_door(a):
    """the door: the darkest door-sized window along the building's foot, a little drawn to the middle"""
    m = a[..., 3] > 128
    ys = np.nonzero(m.any(1))[0]
    y0, y1 = int(ys.min()), int(ys.max()) + 1
    H = y1 - y0
    base = m[y1 - max(2, int(0.08 * H)):y1]
    bx = np.nonzero(base.any(0))[0]
    x0, x1 = int(bx.min()), int(bx.max()) + 1
    W = x1 - x0
    lum = a[..., 0] * 0.3 + a[..., 1] * 0.59 + a[..., 2] * 0.11
    r0, r1 = y1 - int(0.30 * H), y1 - max(1, int(0.03 * H))
    dw = max(6, int(0.13 * W))
    best, bx_ = 1e9, (x0 + x1) // 2
    for cx in range(x0 + dw // 2 + 1, x1 - dw // 2 - 1):
        win = slice(cx - dw // 2, cx + dw // 2 + 1)
        cov = m[r0:r1, win]
        if cov.mean() < 0.9:
            continue
        s = lum[r0:r1, win][cov].mean() + 60.0 * abs(cx - (x0 + x1) / 2.0) / W
        if s < best:
            best, bx_ = s, cx
    col = m[:, bx_ - 1:bx_ + 2].any(1)
    yb = int(np.nonzero(col)[0].max()) + 1
    return bx_, yb, x0, x1


def plan_of(a, shape, door_x, x0, x1):
    """the floor plan in tiles: [width, per column [front set-back, back wall row] counted from the front line, door column].
    A part of the building drawn higher up the picture stands further back on the ground, so its floor starts further
    back; a taller part reaches further back. Round buildings get a round floor."""
    m = a[..., 3] > 128
    ys = np.nonzero(m.any(1))[0]
    y1 = int(ys.max()) + 1
    xs = np.nonzero(m.any(0))[0]
    if shape != "round":
        x0, x1 = int(xs.min()), int(xs.max()) + 1     # the whole width, wings and towers that stand back included
    W = max(5, int(round((x1 - x0) * SCALE / T)))
    cols = []
    if shape == "round":
        d = max(4, int(round(W * 0.7)))
        for i in range(W):
            u = (i + 0.5) / W * 2.0 - 1.0
            cols.append([0, max(2, int(round(d * math.sqrt(max(0.0, 1.0 - u * u)) + 0.35)))])
    else:
        for i in range(W):
            c0 = x0 + int(i * (x1 - x0) / W)
            c1 = max(c0 + 1, x0 + int((i + 1) * (x1 - x0) / W))
            hs, bs = [], []
            for c in range(c0, c1):
                col = np.nonzero(m[:, c])[0]
                if col.size > 3:
                    hs.append(col.max() + 1 - col.min())
                    bs.append(col.max() + 1)
            if not hs:
                cols.append([0, 0])
                continue
            fr = int(round((y1 - float(np.median(bs))) * SCALE / T))
            dep = max(3, int(round(float(np.median(hs)) * DEPTH_K * SCALE / T)))
            cols.append([fr, fr + dep])
        for i in range(1, W - 1):                   # no single-tile notches: steps are at least two tiles wide
            for k in (0, 1):
                if cols[i][k] != cols[i - 1][k] and cols[i][k] != cols[i + 1][k]:
                    cols[i][k] = cols[i - 1][k] if k == 1 else min(cols[i - 1][k], cols[i + 1][k])
    dc = int(round((door_x - x0) * SCALE / T - 0.5))
    dc = min(max(dc, 1), W - 2)
    cols[dc] = [0, max(cols[dc][1], 4)]              # the door opens on the front line
    # keep only what the door reaches (a wing standing apart behind a gap is not part of the room)
    D = max(c[1] for c in cols)
    floor = np.zeros((D, W), bool)
    for i, (fr, bk) in enumerate(cols):
        if bk > fr:
            floor[D - bk:D - fr, i] = True
    from scipy import ndimage
    lab, _ = ndimage.label(floor)
    floor &= lab == lab[D - 1, dc]
    out = []
    for i in range(W):
        rows = np.nonzero(floor[:, i])[0]
        out.append([int(D - 1 - rows.max()), int(D - rows.min())] if rows.size else [0, 0])
    return W, out, dc


def buildings():
    out = {}
    for name, (seeds, k, fp) in BW.BUILD.items():
        if name in MOUTHS:
            for i, s in enumerate(BW.PICKS.get(name, seeds)):
                try:
                    a = BW.cutout(name, s, "building", k)
                except (FileNotFoundError, ValueError) as e:
                    print("skip", name, s, e)
                    continue
                fx, fy = feet(a)
                dx, dy, x0, x1 = find_door(a)
                dx = fx                              # the mouths are arches drawn round their middle: go in there
                out["%s_%d" % (name, i)] = {"room": MOUTHS[name], "door": [round(dx - fx, 1), round(dy - fy, 1)],
                                            "size": [int(a.shape[1]), int(a.shape[0])]}
                print("%s_%d" % (name, i), "door", out["%s_%d" % (name, i)]["door"], flush=True)
            continue
        if name not in ENTER:
            continue
        kind, shape, floor, wall = ENTER[name]
        for i, s in enumerate(BW.PICKS.get(name, seeds)):
            try:
                a = BW.cutout(name, s, "building", k)
            except (FileNotFoundError, ValueError) as e:
                print("skip", name, s, e)
                continue
            fx, fy = feet(a)
            dx, dy, x0, x1 = find_door(a)
            W, cols, dc = plan_of(a, shape, dx, x0, x1)
            out["%s_%d" % (name, i)] = {"room": kind, "shape": shape, "floor": floor, "wall": wall,
                                        "door": [round(dx - fx, 1), round(dy - fy, 1)], "w": W, "cols": cols, "door_col": dc,
                                        "size": [int(a.shape[1]), int(a.shape[0])]}
            print("%s_%d" % (name, i), "door", out["%s_%d" % (name, i)]["door"], "room", W, "x", max(c[1] for c in cols),
                  "door col", dc, flush=True)
    return out


# ------------------------------------------------------------------------------------------------ the interior art
# target height in px beside the 58 px hero (and a width cap for long pieces)
SIZE = {"i_bed": (64, 52), "i_table": (40, 72), "i_roundtable": (40, 56), "i_chair": (30, 26), "i_stool": (20, 22),
        "i_bench": (26, 80), "i_hearth": (84, 96), "i_shelf": (76, 56), "i_bookcase": (82, 60), "i_cupboard": (78, 56),
        "i_chest": (30, 40), "i_barrel": (34, 30), "i_crates": (42, 40), "i_sacks": (30, 44), "i_rug": (56, 92),
        "i_candles": (54, 26), "i_plant": (30, 24), "i_bar": (54, 170), "i_kegs": (56, 72), "i_forge": (90, 96),
        "i_anvil": (34, 44), "i_rack": (62, 60), "i_grindstone": (40, 44), "i_altar": (54, 84), "i_pew": (30, 96),
        "i_banner": (84, 36), "i_throne": (72, 60), "i_longtable": (50, 180), "i_armor": (66, 36), "i_maptable": (44, 68),
        "i_stairs": (92, 72), "i_telescope": (52, 36), "i_millstone": (60, 70), "i_cauldron": (44, 48), "i_herbs": (64, 60),
        "i_nets": (36, 56),
        "k_innkeeper": (58, 48), "k_smith": (58, 48), "k_priest": (58, 48), "k_steward": (58, 48), "k_villager": (56, 46)}
PICK = {}             # name -> seed, filled in after looking at the pictures (else the first seed that cuts cleanly)
TEXTURES = ("f_planks", "f_flagstone", "f_chapel", "f_earth", "w_timber", "w_stone", "w_logs")


def runs():
    r = [arg("--run"), arg("--keepers")]
    r += sorted(glob.glob(os.path.join(HERE, "runs", "*_interior")), reverse=True)
    return [x for x in r if x]


def art(name, seed):
    for run in runs():
        f = os.path.join(run, "%s_s%d_pix_full.png" % (name, seed))
        if os.path.exists(f):
            return np.asarray(Image.open(f).convert("RGB").resize((128, 128), Image.NEAREST)).astype(np.int32)
    raise FileNotFoundError("%s seed %d" % (name, seed))


def seeds_of(name):
    found = set()
    for run in runs():
        for f in glob.glob(os.path.join(run, "%s_s*_pix_full.png" % name)):
            found.add(int(os.path.basename(f)[len(name) + 2:].split("_")[0]))
    return sorted(found)


def cut_prop(name, seed):
    a = art(name, seed)
    o, bg, bgL = BW.key(a)
    from scipy import ndimage
    al = o[..., 3] > 0
    lab, nn = ndimage.label(al, np.ones((3, 3), bool))
    if nn == 0:
        raise ValueError("empty")
    sz = ndimage.sum(np.ones_like(lab), lab, range(1, nn + 1))
    big = int(np.argmax(sz)) + 1
    near = ndimage.binary_dilation(lab == big, iterations=2)
    keep = [big] + [i + 1 for i in range(nn) if i + 1 != big and sz[i] >= 0.05 * sz.max() and (near & (lab == i + 1)).any()]
    al = np.isin(lab, keep)
    o[..., 3] = al * 255
    ys, xs = np.nonzero(al)
    o = o[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    if o.shape[0] < 12 or o.shape[1] < 8:
        raise ValueError("too small")
    return o


def fit(o, h, wmax):
    """smaller (or larger by whole steps) to the wanted height: alpha-premultiplied area resize, hard edge, few colours"""
    k = min(h / o.shape[0], wmax / o.shape[1])
    if k >= 1.0:
        k = max(1, int(k))
        return np.asarray(Image.fromarray(o, "RGBA").resize((o.shape[1] * k, o.shape[0] * k), Image.NEAREST))
    w2, h2 = max(1, int(round(o.shape[1] * k))), max(1, int(round(o.shape[0] * k)))
    f = o.astype(np.float32) / 255.0
    pre = np.dstack([f[..., :3] * f[..., 3:4], f[..., 3:4]])
    im = Image.fromarray((pre * 255).astype(np.uint8), "RGBA").resize((w2, h2), Image.BOX)
    r = np.asarray(im).astype(np.float32) / 255.0
    al = r[..., 3]
    rgb = r[..., :3] / np.maximum(al[..., None], 1e-4)
    out = np.zeros((h2, w2, 4), np.uint8)
    out[..., :3] = np.clip(rgb * 255, 0, 255)
    out[..., 3] = (al > 0.5) * 255
    q = Image.fromarray(out[..., :3], "RGB").quantize(colors=40, method=Image.Quantize.MEDIANCUT).convert("RGB")
    out[..., :3] = np.asarray(q)
    return out


def texture(name, seed):
    a = art(name, seed)
    pic = np.dstack([np.clip(a, 0, 255), np.full(a.shape[:2], 255)]).astype(np.uint8)
    tile = np.asarray(BW.TM.from_picture(pic, 128, 32)[0])
    if name.startswith("w_"):
        tile = tile[16:112]                         # the inner wall's face: three tiles tall
    return tile


def atlas(dst):
    items = {}
    for name in list(SIZE) + list(TEXTURES):
        tried = [PICK[name]] if name in PICK else seeds_of(name)
        for s in tried:
            try:
                if name in TEXTURES:
                    items[name] = texture(name, s)
                else:
                    h, wmax = SIZE[name]
                    items[name] = fit(cut_prop(name, s), h, wmax)
                print(name, "seed", s, items[name].shape[1], "x", items[name].shape[0], flush=True)
                break
            except (FileNotFoundError, ValueError) as e:
                print("skip", name, s, e)
    # shelf packing, tallest first, 2 px apart
    order = sorted(items, key=lambda n: -items[n].shape[0])
    W, x, y, rowh, rects = 1024, 0, 0, 0, {}
    for n in order:
        h, w = items[n].shape[:2]
        if x + w > W:
            x, y, rowh = 0, y + rowh + 2, 0
        rects[n] = [x, y, w, h]
        x += w + 2
        rowh = max(rowh, h)
    H = y + rowh
    sheet = np.zeros((H, W, 4), np.uint8)
    for n, (x, y, w, h) in rects.items():
        sheet[y:y + h, x:x + w] = items[n]
    Image.fromarray(sheet, "RGBA").save(os.path.join(dst, "interior.png"))
    json.dump(rects, open(os.path.join(dst, "interior.json"), "w"), indent=0)
    print("atlas", len(rects), "pieces", W, "x", H, flush=True)


def sheet(b):
    """review: each building with its door marked, and its floor plan drawn beside it (door in orange)"""
    from PIL import ImageDraw
    cells = []
    for name, (seeds, k, fp) in BW.BUILD.items():
        if name not in ENTER and name not in MOUTHS:
            continue
        for i, s in enumerate(BW.PICKS.get(name, seeds)):
            key = "%s_%d" % (name, i)
            if key in b:
                cells.append((key, BW.cutout(name, s, "building", k), b[key]))
    q = 6                                            # px per plan tile
    tiles = []
    for key, a, info in cells:
        W, D = info.get("w", 0), max([c[1] for c in info.get("cols", [])] or [0])
        w = max(a.shape[1], W * q) + 10
        h = a.shape[0] + D * q + 30
        im = Image.new("RGBA", (w, h), (30, 32, 36, 255))
        im.alpha_composite(Image.fromarray(a, "RGBA"), (0, 0))
        d = ImageDraw.Draw(im)
        fx, fy = feet(a)
        dx, dy = fx + info["door"][0], fy + info["door"][1]
        d.rectangle([dx - 4, dy - 14, dx + 4, dy], outline=(255, 140, 30, 255), width=2)
        oy = a.shape[0] + 6
        for c, (fr, bk) in enumerate(info.get("cols", [])):
            for r in range(D - bk, D - fr):
                col = (255, 140, 30, 255) if (c == info["door_col"] and r == D - 1) else (150, 120, 90, 255)
                d.rectangle([c * q, oy + r * q, c * q + q - 2, oy + r * q + q - 2], fill=col)
        d.text((2, h - 14), "%s %dx%d" % (key[2:], W, D), fill=(230, 230, 230, 255))
        tiles.append(im)
    rows, row, x = [], [], 0
    for t in tiles:
        if x + t.width > 1900 and row:
            rows.append(row); row, x = [], 0
        row.append(t); x += t.width + 8
    rows.append(row)
    H = sum(max(t.height for t in r) + 8 for r in rows)
    out = Image.new("RGBA", (1920, H), (20, 20, 24, 255))
    y = 0
    for r in rows:
        x = 0
        for t in r:
            out.alpha_composite(t, (x, y)); x += t.width + 8
        y += max(t.height for t in r) + 8
    os.makedirs(os.path.join(HERE, "review"), exist_ok=True)
    out.save(os.path.join(HERE, "review", "doors.png"))
    print("sheet", os.path.join(HERE, "review", "doors.png"), flush=True)


def main():
    dst = arg("--out", os.path.join(HERE, "godot", "assets"))
    os.makedirs(dst, exist_ok=True)
    b = buildings()
    json.dump(b, open(os.path.join(dst, "buildings.json"), "w"), indent=0)
    print("buildings", len(b), flush=True)
    if "--sheet" in ARGS:
        sheet(b)
    if "--no-art" not in ARGS:
        atlas(dst)
    print("DONE", flush=True)


if __name__ == "__main__":
    main()
