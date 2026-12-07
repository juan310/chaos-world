# Claude, 2026-12-07: a check of the whole built world, piece by piece, for what a player would see as a mistake:
#   * buildings standing in each other (their footprints cross), or one hiding most of another
#   * trees and rocks growing out of a building (their foot inside its picture)
#   * trees and rocks on a road or a bridge; anything (but docks and ships) standing in water
#   * doors that cannot be walked up to: something solid, water or a cliff in front of them
#   * places and doors that cannot be reached on foot from the start
#   * scraps of road a tile or two big, alone in the grass
# Reads the world the Godot game walks on (godot/world/ashen_world) and the map it was built from (SightForge's map
# engine, read only). Writes review/audit.json, review/audit_map.png (the problems on the world map) and
# godot/audit_spots.json (the worst spots, for the game's film to go and look at).
#   python audit_world.py [--spots 24]
import json, math, os, struct, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
ARGS = sys.argv[1:]
SPOTS = int(ARGS[ARGS.index("--spots") + 1]) if "--spots" in ARGS else 24
sys.argv = [sys.argv[0]]                    # build_world reads its own arguments on import
sys.path.insert(0, HERE)
import build_world as BW  # noqa: E402

ME, WB = BW.ME, BW.WB
NATURE = ("tree", "rock", "bush")
WET_OK = ("h_dock", "h_ship", "h_lighthouse")
PORTS = []
ROOMS = json.load(open(os.path.join(HERE, "godot", "assets", "buildings.json")))


def load_world(d, name):
    info = json.load(open(os.path.join(d, name + ".sfworld.json")))
    raw = open(os.path.join(d, info["files"]["chunks"]), "rb").read()
    assert raw[:4] == b"SFW1"
    cc, cr, rs = struct.unpack("<III", raw[4:16])
    index = np.frombuffer(raw, "<u4", cc * cr * 2, 16).reshape(-1, 2)
    rec = np.dtype([("x", "<u2"), ("y", "<u2"), ("p", "<u2"), ("v", "u1"), ("f", "u1"), ("s", "u1"), ("z", "u1")])
    cs = int(info["chunkPx"])
    xs, ys, ps, fs, ss = [], [], [], [], []
    for c in range(cc * cr):
        off, n = int(index[c, 0]), int(index[c, 1])
        if not n:
            continue
        r = np.frombuffer(raw, rec, n, off)
        cx, cy = c % cc, c // cc
        xs.append(cx * cs + r["x"] / 2.0)
        ys.append(cy * cs + r["y"] / 2.0)
        ps.append(r["p"].astype(np.int32))
        fs.append(r["f"])
        ss.append(r["s"])
    return info, np.concatenate(xs), np.concatenate(ys), np.concatenate(ps), np.concatenate(fs), np.concatenate(ss)


def main():
    global PORTS
    d = os.path.join(HERE, "godot", "world", BW.NAME)
    info, X, Y, P, F, S = load_world(d, BW.NAME)
    PORTS = [p["name"] for p in json.load(open(os.path.join(d, "emberdeep_world.json")))["places"] if p["kind"] == "port"]
    T = float(info["tile"])
    pcs = info["pieces"]
    names = [p["name"] for p in pcs]
    kinds = np.array([p["kind"] for p in pcs])
    base = [n.rsplit("_", 1)[0] for n in names]
    lo = np.array([p["scale"][0] for p in pcs])
    hi = np.array([p["scale"][1] for p in pcs])
    scl = lo[P] + (hi[P] - lo[P]) * (S / 255.0)
    W_ = np.array([p["size"][0] for p in pcs])[P] * scl
    H_ = np.array([p["size"][1] for p in pcs])[P] * scl
    kind = kinds[P]
    print("pieces", len(X), flush=True)
    m = ME.load_map(BW.WS, BW.NAME)
    D = ME.derive(m)
    bio = D["biomes"]
    Hh, Ww = bio.shape
    water = np.isin(bio, WB.WATER)
    road = D["road_tiles"] | D["bridge"]
    cliff = D["ring"]
    blocked_img = np.asarray(Image.open(os.path.join(d, info["files"]["blocked"])).convert("L"))
    print("blocked.png values", np.unique(blocked_img)[:8], "share", round(float((blocked_img > 127).mean()), 3), flush=True)
    tx = np.clip((X / T).astype(int), 0, Ww - 1)
    ty = np.clip((Y / T).astype(int), 0, Hh - 1)
    out = {"pieces": int(len(X))}
    problems = []                                    # [score, category, x px, y px, text]

    # ---- buildings
    bi = np.nonzero(np.char.startswith(np.array(names)[P].astype(str), "h_"))[0]
    print("buildings", len(bi), flush=True)
    bx, by, bw, bh = X[bi], Y[bi], W_[bi], H_[bi]
    bname = [names[P[i]] for i in bi]
    bbase = [base[P[i]] for i in bi]
    rx, ry = 0.40 * bw, 0.16 * bw + 6.0
    over = []
    grid = {}
    for k in range(len(bi)):
        grid.setdefault((int(bx[k] // 512), int(by[k] // 512)), []).append(k)
    for k in range(len(bi)):
        gx, gy = int(bx[k] // 512), int(by[k] // 512)
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                for j in grid.get((gx + dx, gy + dy), []):
                    if j <= k:
                        continue
                    if "h_wall" in (bbase[k], bbase[j]) and bbase[k] != bbase[j]:
                        continue                     # a castle's wall may meet its towers
                    nd = math.hypot((bx[k] - bx[j]) / (rx[k] + rx[j]), (by[k] - by[j]) / (ry[k] + ry[j]))
                    # the one in front hiding the one behind: their pictures' overlap over the smaller picture
                    ax0, ax1, ay0, ay1 = bx[k] - bw[k] / 2, bx[k] + bw[k] / 2, by[k] - bh[k], by[k]
                    cx0, cx1, cy0, cy1 = bx[j] - bw[j] / 2, bx[j] + bw[j] / 2, by[j] - bh[j], by[j]
                    ix = max(0.0, min(ax1, cx1) - max(ax0, cx0))
                    iy = max(0.0, min(ay1, cy1) - max(ay0, cy0))
                    share = ix * iy / max(1.0, min(bw[k] * bh[k], bw[j] * bh[j]))
                    if nd < 1.0 or share > 0.45:
                        over.append((k, j, nd, share))
                        problems.append([3.0 + (1.0 - min(nd, 1.0)) * 3 + share * 2, "buildings overlap",
                                         float((bx[k] + bx[j]) / 2), float((by[k] + by[j]) / 2),
                                         "%s and %s (footprints %.2f, picture overlap %d%%)" % (bname[k], bname[j], nd, share * 100)])
    out["buildings"] = int(len(bi))
    out["buildings_overlapping"] = len(over)

    # ---- nature inside a building's picture, on roads, in water
    ni = np.nonzero(np.isin(kind, NATURE))[0]
    nx, ny = X[ni], Y[ni]
    ngrid = {}
    for idx, (x, y) in enumerate(zip(nx, ny)):
        ngrid.setdefault((int(x // 256), int(y // 256)), []).append(idx)
    in_bld = np.zeros(len(ni), bool)
    per_bld = {}
    for k in range(len(bi)):
        x0, x1 = bx[k] - bw[k] * 0.45, bx[k] + bw[k] * 0.45
        y0, y1 = by[k] - bh[k] * 0.85, by[k] + 8.0
        for gx in range(int(x0 // 256), int(x1 // 256) + 1):
            for gy in range(int(y0 // 256), int(y1 // 256) + 1):
                for idx in ngrid.get((gx, gy), []):
                    if x0 <= nx[idx] <= x1 and y0 <= ny[idx] <= y1 and kind[ni[idx]] != "bush":
                        in_bld[idx] = True
                        per_bld[k] = per_bld.get(k, 0) + 1
    for k, n in per_bld.items():
        problems.append([1.0 + n, "trees in a building", float(bx[k]), float(by[k] - bh[k] * 0.4),
                         "%d trees/rocks in %s's picture" % (n, bname[k])])
    out["nature_in_buildings"] = int(in_bld.sum())
    out["buildings_with_nature"] = len(per_bld)
    on_road = road[ty[ni], tx[ni]] & np.isin(kind[ni], ("tree", "rock"))
    out["nature_on_roads"] = int(on_road.sum())
    for idx in np.nonzero(on_road)[0][:4000:40]:
        problems.append([1.5, "tree on a road", float(nx[idx]), float(ny[idx]), "%s on a road" % names[P[ni[idx]]]])
    pbase = np.array(base)[P]
    wet = water[ty, tx] & ~np.isin(pbase, WET_OK) & (kind != "grass")
    out["pieces_in_water"] = int(wet.sum())
    for idx in np.nonzero(wet)[0][:3000:30]:
        problems.append([2.0 if kind[idx] == "other" else 1.0, "in water", float(X[idx]), float(Y[idx]), "%s in water" % names[P[idx]]])

    # ---- doors
    solid = np.nonzero(F & 2)[0]
    sgrid = {}
    for idx in solid:
        sgrid.setdefault((int(X[idx] // 256), int(Y[idx] // 256)), []).append(idx)
    rad = np.array([float(p.get("radius", 8.0)) for p in pcs])
    doors_bad, doors = [], []
    for k, i in enumerate(bi):
        nm = names[P[i]]
        if nm not in ROOMS:
            continue
        dd = ROOMS[nm]["door"]
        flip = bool(F[i] & 1)
        door = np.array([X[i] + dd[0] * (-1.0 if flip else 1.0), Y[i] + dd[1]])
        doors.append((k, door))
        why = []
        for step in (14.0, 30.0, 46.0):
            p = door + np.array([0.0, step])
            t = (min(Ww - 1, int(p[0] / T)), min(Hh - 1, int(p[1] / T)))
            if water[t[1], t[0]]:
                why.append("water")
            if cliff[t[1], t[0]]:
                why.append("cliff")
            for idx in sgrid.get((int(p[0] // 256), int(p[1] // 256)), []):
                if idx == i:
                    continue
                if math.hypot(X[idx] - p[0], Y[idx] - p[1]) < rad[P[idx]] * scl[idx] + 7.0:
                    why.append(names[P[idx]])
        if why:
            doors_bad.append(k)
            problems.append([4.0, "door blocked", float(door[0]), float(door[1]), "%s's door: %s" % (nm, ", ".join(sorted(set(why))))])
    out["doors"] = len(doors)
    out["doors_blocked"] = len(doors_bad)

    # ---- reaching places and doors on foot
    walk = ~(water | (blocked_img[:Hh, :Ww] > 127))
    places = info.get("places", [])
    start = next((p for p in places if p["kind"] in ("camp", "start")), places[0])
    lab, _ = ndimage.label(walk)
    sx, sy = int(start["x"] / T), int(start["y"] / T)
    best = None
    for r in range(0, 12):
        ys_, xs_ = np.nonzero(walk[max(0, sy - r):sy + r + 1, max(0, sx - r):sx + r + 1])
        if len(ys_):
            best = lab[max(0, sy - r) + ys_[0], max(0, sx - r) + xs_[0]]
            break
    home = lab == best
    # Claude, 2026-12-07: boats sail between the ports, so the land around every port counts as reached too
    ports = []
    for p in places:
        if p.get("name") in PORTS:
            px_, py_ = int(p["x"] / T), int(p["y"] / T)
            win = lab[max(0, py_ - 8):py_ + 9, max(0, px_ - 8):px_ + 9]
            ids = [int(v) for v in np.unique(win[win > 0])]
            ports.append(p["name"])
            home |= np.isin(lab, ids)
    out["ports_by_boat"] = ports
    out["walkable_share_reached"] = round(float(home.sum() / max(1, walk.sum())), 4)
    cut = []
    for p in places:
        px_, py_ = int(p["x"] / T), int(p["y"] / T)
        r = max(2, int(p.get("radius", 64) / T))
        win = home[max(0, py_ - r):py_ + r + 1, max(0, px_ - r):px_ + r + 1]
        if not win.any():
            cut.append(p["name"])
            problems.append([2.5, "place cut off", float(p["x"]), float(p["y"]), "%s (%s) cannot be walked to" % (p["name"], p["kind"])])
    out["places"] = len(places)
    out["places_cut_off"] = cut
    out["sightforge_says_cut"] = info.get("reach", {}).get("placesCut", [])
    far_doors = 0
    for k, door in doors:
        t = (min(Ww - 1, int(door[0] / T)), min(Hh - 1, int(door[1] / T) + 1))
        if not home[max(0, t[1] - 1):t[1] + 2, max(0, t[0] - 1):t[0] + 2].any():
            far_doors += 1
    out["doors_cut_off"] = far_doors

    # ---- scraps of road
    lab2, n2 = ndimage.label(D["road_tiles"])
    sizes = ndimage.sum(np.ones_like(lab2), lab2, range(1, n2 + 1)) if n2 else np.array([])
    scraps = [i + 1 for i, s in enumerate(sizes) if s <= 3]
    out["road_scraps"] = len(scraps)
    if scraps:
        cms = ndimage.center_of_mass(np.ones_like(lab2), lab2, scraps[:400])
        for cy_, cx_ in cms[::4]:
            problems.append([0.8, "road scrap", float((cx_ + 0.5) * T), float((cy_ + 0.5) * T), "a lone scrap of road"])

    # ---- report, map, spots
    problems.sort(key=lambda q: -q[0])
    cats = {}
    for q in problems:
        cats[q[1]] = cats.get(q[1], 0) + 1
    out["problem_counts"] = cats
    out["worst"] = [{"score": round(q[0], 2), "what": q[1], "at_tiles": [round(q[2] / T, 1), round(q[3] / T, 1)], "text": q[4]}
                    for q in problems[:120]]
    rv = os.path.join(HERE, "review")
    os.makedirs(rv, exist_ok=True)
    json.dump(out, open(os.path.join(rv, "audit.json"), "w"), indent=1)
    ov = Image.open(os.path.join(d, info["files"]["overview"])).convert("RGB").resize((1536, 1536))
    dr = ImageDraw.Draw(ov)
    col = {"buildings overlap": (255, 40, 40), "trees in a building": (255, 160, 0), "tree on a road": (255, 255, 0),
           "in water": (0, 220, 255), "door blocked": (255, 0, 255), "place cut off": (255, 255, 255), "road scrap": (160, 255, 120)}
    k = 1536.0 / (Ww * T)
    for q in problems:
        x, y = q[2] * k, q[3] * k
        r = 3 if q[0] < 2 else 5
        dr.ellipse([x - r, y - r, x + r, y + r], outline=col.get(q[1], (255, 255, 255)), width=2)
    ov.save(os.path.join(rv, "audit_map.png"))
    # the spots the film will look at: the worst of each kind first, then the worst left, never two in one place
    spots, seen = [], []
    by_cat = {}
    for q in problems:
        by_cat.setdefault(q[1], []).append(q)
    order = []
    for i in range(SPOTS):
        for c in by_cat:
            if i < len(by_cat[c]):
                order.append(by_cat[c][i])
    for q in order:
        if len(spots) >= SPOTS:
            break
        if any(math.hypot(q[2] - a, q[3] - b) < 20 * T for a, b in seen):
            continue
        seen.append((q[2], q[3]))
        spots.append({"at": [q[2], q[3]], "what": q[1], "text": q[4]})
    json.dump(spots, open(os.path.join(HERE, "godot", "audit_spots.json"), "w"), indent=1)
    print(json.dumps({k: v for k, v in out.items() if k != "worst"}, indent=1), flush=True)
    for q in problems[:30]:
        print("  %.1f %-20s %6.0f %6.0f  %s" % (q[0], q[1], q[2] / T, q[3] / T, q[4]))
    print("DONE", flush=True)


if __name__ == "__main__":
    main()
