# Claude, 2026-12-07: how Emberdeep's settlements are laid out (Sir: "make it all look like a natural village, towns,
# cities, castles"). The buildings used to stand in rings around each place's middle, wherever they fitted, facing
# nothing. Now each one is laid out the way old towns grew:
#   town   a market square in the middle (well, statue, stalls, benches, lamps), the chapel, tavern and smithy along its
#          north side with their doors on the square, a main street running east and west through the square's lower
#          edge, more streets parallel to it and lanes crossing them, the houses standing along the streets with their
#          doors on the street. Every picture in the kit faces the viewer, so a house stands on the north side of its
#          street - the way top-down towns are drawn. Lamps by the streets, barrels and planters by the doors.
#   city   the same, bigger and paved, the keep on the square between the chapel and the tavern, a fountain, more
#          streets and shops, and walls round it all: a tower at each corner, a line of towers down each side, plain
#          curtain wall along the north and south with a gatehouse wherever a road comes through.
#   port   a small square and streets on the land side, docks at the water's edge and a ship beside them.
#   village one dirt street with the inn and the houses along it, a well on the green, gardens with fences, a barn, fields of
#          wheat with a scarecrow and hay, a windmill by the fields, woodpiles and carts.
#   castle a bailey: the keep with the smithy and the stables beside it, their doors on a paved courtyard (well,
#          statue, banners, carts, hay), a paved way south through the gatehouse, curtain wall all round with towers
#          at the corners and down the sides; the roads go round the walls to the gate.
#   homestead the player's land (base.gd): kept open for building, with a small camp at its edge.
# The streets and squares go into the map as roads (paved in cities and towns, dirt elsewhere) before the ground is
# drawn, so the ground under them is street; each street stops where the ground does (water, a cliff, another level).
# Used by build_world.py; --plan-only there draws the layouts to review\plan_<place>.png without building the world.
# Claude, 2026-12-07 (Sir: "the castle needs to be like the brick emoji, closed, put together"): the walls of castles
# and cities are no longer a row of separate curtain pictures with bare gaps down the sides. Each wall is one closed
# ring of stone-brick (WALL_FACE tiles high) that the game draws whole along all four sides (walls.gd, from the
# "walls" this returns): towers at the corners and every so often along it, a gatehouse wherever a road crosses the
# north or south wall, and an opening between two towers wherever one crosses the east or west wall. The wall only
# breaks where the ground does (water, a cliff, another level).
import math
import numpy as np
from scipy import ndimage

SETTLED = ("city", "town", "port", "village", "castle", "homestead")
DOORED = ("h_house", "h_stonehouse", "h_tavern", "h_smithy", "h_chapel", "h_keep", "h_stilt", "h_townhouse", "h_shop", "h_barn")
FLIPS = ("h_house", "h_stonehouse", "h_townhouse", "h_shop", "h_barn", "h_stilt", "h_tent", "h_stall", "p_cart", "p_barrels",
         "p_crates", "p_woodpile", "p_bench", "p_hay", "p_scarecrow", "p_fence", "p_stonewall", "p_garden", "p_wheat")
SIZE = {"city": 34, "town": 22, "port": 16, "village": 13, "castle": 16, "homestead": 16}
HOUSES = {   # what the streets are lined with, by share
    "city": [("h_townhouse", 0.38), ("h_stonehouse", 0.28), ("h_house", 0.18), ("h_shop", 0.16)],
    "town": [("h_house", 0.42), ("h_stonehouse", 0.3), ("h_shop", 0.14), ("h_townhouse", 0.14)],
    "port": [("h_house", 0.45), ("h_stonehouse", 0.35), ("h_shop", 0.2)],
    "village": [("h_house", 0.8), ("h_stonehouse", 0.2)],
}
QUOTA = {"city": 70, "town": 32, "port": 14, "village": 6}
WALL_FACE = 3.3      # Claude, 2026-12-07: how high the drawn walls stand, in tiles (walls.gd draws them 104 px high)


FLAT = {"city": (7, 8), "town": (3, 3), "port": (3, 3), "village": (4, 6), "castle": (7, 7), "homestead": (3, 3)}
CUT = {"city": 1.0, "town": 1.0, "port": 1.0, "village": 0.55, "castle": 1.2}   # roads stop at the edge of these (y radius share)


def _kind(p, rich):
    return rich.get(p["name"], {}).get("kind", p["kind"])


def prepare(m, ed, water_names, log=print):
    """before the map is worked out: every settlement stands on level ground (the level most of its land is on, so
    the fewest tiles change; a terrace edge with ramps where roads come in is left round it), and the old roads that
    ran through to its middle now stop at its edge - plan() joins them to the streets. -> {place: [road ends]}"""
    lv = np.array(m["level"], dtype=np.int16) if m.get("level") is not None else None
    biomes = np.asarray(m["biomes"])
    H, W = biomes.shape
    water = np.isin(biomes, water_names)
    rich = {p["name"]: p for p in ed["places"]}
    ends = {}
    changed = 0
    for p in m["places"]:
        kind = _kind(p, rich)
        if kind not in SETTLED:
            continue
        cx, cy = float(p["x"]), float(p["y"])
        R = float(SIZE[kind])
        if lv is not None:
            ax, ay = R + FLAT[kind][0], 0.85 * R + FLAT[kind][1]
            y0, y1 = max(0, int(cy - ay) - 1), min(H, int(cy + ay) + 2)
            x0, x1 = max(0, int(cx - ax) - 1), min(W, int(cx + ax) + 2)
            yy, xx = np.mgrid[y0:y1, x0:x1]
            disc = ((xx + 0.5 - cx) / ax) ** 2 + ((yy + 0.5 - cy) / ay) ** 2 <= 1.0
            land = disc & ~water[y0:y1, x0:x1]
            if land.any():
                vals, cnt = np.unique(lv[y0:y1, x0:x1][land], return_counts=True)
                L = int(vals[int(np.argmax(cnt))])
                sub = lv[y0:y1, x0:x1]
                changed += int((land & (sub != L)).sum())
                sub[land] = L
        if kind in CUT:
            ends[p["name"]] = []
    if lv is not None:
        m["level"] = lv.astype(np.asarray(m["level"]).dtype) if hasattr(m["level"], "dtype") else lv.tolist()
    # the roads: cut where they enter a town, city, port or village
    zones = []
    for p in m["places"]:
        kind = _kind(p, rich)
        if kind in CUT:
            R = float(SIZE[kind])
            zones.append((p["name"], float(p["x"]), float(p["y"]), R + 0.5, CUT[kind] * 0.85 * R + 0.5))

    def inside(x, y):
        for nm, cx, cy, ax, ay in zones:
            if ((x - cx) / ax) ** 2 + ((y - cy) / ay) ** 2 < 1.0:
                return nm
        return None

    out = []
    cut = 0
    for r in m.get("roads") or []:
        pts = [(float(a), float(b)) for a, b in r.get("points") or []]
        if len(pts) < 2:
            out.append(r)
            continue
        # dense points so the edge is found to a tile
        dense = [pts[0]]
        for (ax, ay), (bx, by) in zip(pts[:-1], pts[1:]):
            n = max(1, int(math.hypot(bx - ax, by - ay) / 0.5))
            dense += [(ax + (bx - ax) * t / n, ay + (by - ay) * t / n) for t in range(1, n + 1)]
        piece, last_in = [], None
        for x, y in dense:
            nm = inside(x, y)
            if nm is None:
                if last_in is not None and not piece:
                    ends[last_in].append({"at": (x, y), "width": r.get("width", 1.7), "kind": r.get("kind", "dirt")})
                piece.append((x, y))
            else:
                if piece:
                    ends[nm].append({"at": piece[-1], "width": r.get("width", 1.7), "kind": r.get("kind", "dirt")})
                    if len(piece) >= 3:
                        out.append(dict(r, points=[[round(a, 2), round(b, 2)] for a, b in piece[::4] + [piece[-1]]]))
                    piece = []
                    cut += 1
                last_in = nm
        if piece:
            if len(piece) == len(dense):
                out.append(r)
            elif len(piece) >= 3:
                out.append(dict(r, points=[[round(a, 2), round(b, 2)] for a, b in piece[::4] + [piece[-1]]]))
    m["roads"] = out
    log("levelled", changed, "tiles under the settlements; roads cut at town edges", cut,
        "ends", sum(len(v) for v in ends.values()), flush=True)
    return ends


def plan(m, D, ed, kitnames, sizes, T, water_names, biome_names, seed=11, log=print, ends=None):
    """-> {"streets": road dicts for m["roads"], "cols": {"x","y","piece","flip"} in px, "taken": the tiles used,
    "done": names of the places laid out here, "boxes": {place: (x0, y0, x1, y1) in tiles}}"""
    rng = np.random.default_rng(seed)
    H, W = D["biomes"].shape
    water = np.isin(D["biomes"], water_names)
    hard = water | D["ring"] | D["ramp"] | D["bridge"]
    road0 = ndimage.binary_dilation(D["road_tiles"], iterations=1)
    level = np.asarray(D["level"])
    wdist = ndimage.distance_transform_edt(~water)
    ldist = ndimage.distance_transform_edt(water)
    taken = np.zeros((H, W), bool)          # pictures, doorsteps, props
    street = np.zeros((H, W), bool)         # the streets and squares laid here
    feet = np.zeros((H, W), bool)           # where each piece stands (walls only need their footing clear)
    rich = {p["name"]: p for p in ed["places"]}
    var = {}
    for i, n in enumerate(kitnames):
        var.setdefault(n.rsplit("_", 1)[0], []).append(i)
    cols = {"x": [], "y": [], "piece": [], "flip": []}
    streets, done, boxes, counts = [], [], {}, {}
    wallsegs = []                           # Claude, 2026-12-07: the walls themselves, drawn whole by the game

    def bw(vi):
        return sizes[vi][0] / T

    def bh(vi):
        return sizes[vi][1] / T

    def base_of(vi):
        return kitnames[vi].rsplit("_", 1)[0]

    def inside(x0, y0, x1, y1):
        return x0 >= 1 and y0 >= 1 and x1 < W - 1 and y1 < H - 1

    def pbox(vi, x, y):
        hw = 0.46 * bw(vi)
        return int(math.floor(x - hw)), int(math.ceil(x + hw)), int(math.floor(y - 0.88 * bh(vi))), int(math.ceil(y + 0.6))

    def site_ok(vi, x, y, lvl, door=False, roads_ok=False, on_street=False, box=True, over=0.05, free=False, lane=False):
        w, h = bw(vi), bh(vi)
        fx0, fx1 = int(math.floor(x - 0.4 * w)), int(math.ceil(x + 0.4 * w))
        fy0, fy1 = int(math.floor(y - (min(1.6, 0.3 * h) if box else 0.5))), int(math.ceil(y + 0.2))
        x0, x1, y0, y1 = pbox(vi, x, y)
        if not inside(min(fx0, x0), min(fy0, y0), max(fx1, x1), max(fy1, y1)):
            return False
        f = (slice(fy0, fy1), slice(fx0, fx1))
        bad = (hard[f] | feet[f]) if free else (hard[f] | taken[f])
        if not on_street:
            bad = bad | street[f]
        if not roads_ok:
            bad = bad | road0[f]
        if bad.any() or (level[f] != lvl).any():
            return False
        if box:
            b = (slice(y0, y1), slice(x0, x1))
            if taken[b].any():
                return False
            area = float((y1 - y0) * (x1 - x0))
            if not on_street and street[b].sum() > over * area:
                return False
            if not roads_ok and road0[b].sum() > 0.15 * area:
                return False
        if door:
            d = (slice(int(y + 0.3), int(y + 2.6)), slice(int(math.floor(x - 1)), int(math.ceil(x + 1))))
            if (hard[d] | taken[d]).any():
                return False
        if door or lane:
            # the door may be off the middle (a tavern's, a shop's): no cliff or water anywhere along the front
            d = (slice(int(y + 0.3), int(y + 2.2)), slice(int(math.floor(x - 0.38 * w)), int(math.ceil(x + 0.38 * w))))
            if hard[d].any():
                return False
        return True

    def claim(vi, x, y, door=False, pad=0.5, box=True):
        x0, x1, y0, y1 = pbox(vi, x, y)
        w = bw(vi)
        feet[max(0, int(y - 0.8)):int(math.ceil(y + 0.3)), max(0, int(x - 0.42 * w)):int(math.ceil(x + 0.42 * w))] = True
        if box:
            taken[max(0, y0):y1, max(0, int(x0 - pad)):int(x1 + pad)] = True
        else:
            w = bw(vi)
            taken[max(0, int(y - 0.8)):int(math.ceil(y + 0.3)), max(0, int(x - 0.45 * w)):int(math.ceil(x + 0.45 * w))] = True
        if door:
            taken[int(y + 0.3):int(y + 2.6), int(math.floor(x - 1)):int(math.ceil(x + 1))] = True

    def put(vi, x, y, flip=None):
        cols["x"].append(float(x) * T)
        cols["y"].append(float(y) * T)
        cols["piece"].append(int(vi))
        if flip is None:
            flip = base_of(vi) in FLIPS and rng.random() < 0.5
        cols["flip"].append(int(bool(flip)))
        counts[base_of(vi)] = counts.get(base_of(vi), 0) + 1

    def variants(base):
        vs = list(var.get(base, []))
        rng.shuffle(vs)
        if base in ONLY:
            vs = [v for v in vs if kitnames[v] in ONLY[base]] or vs
        return vs

    ONLY = {}

    def place(base, cands, lvl, **kw):
        """the first candidate feet (x, y) - or cands(vi) for each variant - where base fits -> (vi, x, y) or None"""
        door = base in DOORED and kw.get("box", True)
        box = kw.get("box", True)
        for vi in variants(base):
            for x, y in (cands(vi) if callable(cands) else cands):
                if not (0 <= int(y) < H and 0 <= int(x) < W) or (taken[int(y), int(x)] and not kw.get("free")):
                    continue
                if site_ok(vi, x, y, lvl, door, **kw):
                    put(vi, x, y)
                    claim(vi, x, y, door, box=box)
                    return vi, x, y
        return None

    def ground_ok(x0, x1, y0, y1, lvl):
        s = (slice(max(0, int(math.floor(y0))), int(math.ceil(y1))), slice(max(0, int(math.floor(x0))), int(math.ceil(x1))))
        return not (hard[s].any() or taken[s].any() or (level[s] != lvl).any())

    def paint(pts, width, kind):
        streets.append({"points": [[round(float(a), 2), round(float(b), 2)] for a, b in pts], "width": float(width), "kind": kind})
        r = width / 2.0
        for (ax, ay), (bx, by) in zip(pts[:-1], pts[1:]):
            n = max(1, int(math.hypot(bx - ax, by - ay) * 3))
            for t in np.linspace(0.0, 1.0, n + 1):
                px, py = ax + (bx - ax) * t, ay + (by - ay) * t
                street[max(0, int(math.floor(py - r))):int(math.ceil(py + r)), max(0, int(math.floor(px - r))):int(math.ceil(px + r))] = True

    def runs_along(fixed, a, b, width, lvl, horiz, minlen=5):
        r = width / 2.0
        out, start, t = [], None, a
        while t < b:
            ok = ground_ok(t, t + 1, fixed - r, fixed + r, lvl) if horiz else ground_ok(fixed - r, fixed + r, t, t + 1, lvl)
            if ok and start is None:
                start = t
            if (not ok or t + 1 >= b) and start is not None:
                end = t + 1 if ok else t
                if end - start >= minlen:
                    out.append((start, end))
                start = None
            t += 1
        return out

    def hstreet(y, xa, xb, width, kind, lvl, minlen=5):
        rs = runs_along(y, xa, xb, width, lvl, True, minlen)
        for a, b in rs:
            paint([(a, y), (b, y)], width, kind)
        return [(a, b, y) for a, b in rs]

    def vstreet(x, ya, yb, width, kind, lvl, minlen=5):
        rs = runs_along(x, ya, yb, width, lvl, False, minlen)
        for a, b in rs:
            paint([(x, a), (x, b)], width, kind)
        return rs

    def connect(name):
        """the old roads that stopped at this place's edge join its nearest street"""
        for e in (ends or {}).get(name, []):
            ex, ey = e["at"]
            r = 30
            y0, y1 = max(0, int(ey) - r), min(H, int(ey) + r + 1)
            x0, x1 = max(0, int(ex) - r), min(W, int(ex) + r + 1)
            ys, xs = np.nonzero(street[y0:y1, x0:x1])
            if not len(ys):
                continue
            d = (xs + x0 + 0.5 - ex) ** 2 + (ys + y0 + 0.5 - ey) ** 2
            j = int(np.argmin(d))
            tx, ty = xs[j] + x0 + 0.5, ys[j] + y0 + 0.5
            if (tx - ex) ** 2 + (ty - ey) ** 2 > 0.5:
                paint([(ex, ey), (tx, ty)], float(e["width"]), str(e["kind"]))

    def prop(base, x, y, lvl, chance=1.0, **kw):
        if rng.random() > chance:
            return None
        kw.setdefault("box", False)
        return place(base, [(x, y)], lvl, **kw)

    def ring(cx, cy, r0, r1, step=0.75):
        out = []
        for r in np.arange(r0, r1, step):
            n = max(1, int(2 * math.pi * r / 1.1))
            a0 = rng.uniform(0, 2 * math.pi)
            out += [(cx + r * math.cos(a0 + 2 * math.pi * k / n), cy + r * math.sin(a0 + 2 * math.pi * k / n) * 0.85) for k in range(n)]
        return out

    def by_door(res, lvl, items, chance=0.45):
        """a barrel, crates, a planter or a woodpile beside a building's door"""
        if not res:
            return
        vi, x, y = res
        side = 1 if rng.random() < 0.5 else -1
        half = 0.46 * bw(vi) + 0.6
        for s in (side, -side):
            if rng.random() < chance:
                place(items[int(rng.integers(0, len(items)))],
                      lambda v, s=s: [(x + s * (half + 0.42 * bw(v) + d), y + 0.15) for d in (0.0, 0.5, 1.0)], lvl, box=False)

    def queue(kind, n):
        mix = HOUSES[kind]
        names_, w = [b for b, _ in mix if var.get(b)], [s for b, s in mix if var.get(b)]
        if not names_:
            return []
        w = np.array(w) / sum(w)
        return [names_[int(rng.choice(len(names_), p=w))] for _ in range(n)]

    def fill(frontage, q, lvl, centre, door_items):
        """the houses along the streets, nearest the middle first: frontage = [(x, y_feet)]"""
        cx, cy = centre
        order = sorted(frontage, key=lambda p: math.hypot(p[0] - cx, (p[1] - cy) * 1.25) + rng.uniform(0, 2.5))
        got = 0
        for base in q:
            res = place(base, order, lvl)
            if res:
                got += 1
                by_door(res, lvl, door_items)
        return got

    def frontage_of(runs, hr, jitter=0.25):
        out = []
        for a, b, y in runs:
            for x in np.arange(a + 1.0, b - 1.0, 0.5):
                out.append((float(x), y - hr - 1.0 + rng.uniform(-jitter, jitter)))
        return out

    def lamps(runs, hr, lvl, every=9.0):
        for a, b, y in runs:
            x = a + rng.uniform(1.5, 4.0)
            while x < b - 1:
                if not prop("p_lamp", x, y + hr + 1.0, lvl):
                    prop("p_lamp", x + 1.0, y + hr + 1.0, lvl)
                x += every + rng.uniform(-1.5, 1.5)

    def house_pitch(kind, sw):
        hs = [bh(v) for b, _ in HOUSES.get(kind, HOUSES["town"]) for v in var.get(b, [])]
        hh = float(np.percentile(hs, 70)) if hs else 5.0
        return int(math.ceil(0.88 * hh + sw + 1.8))

    # ---------------------------------------------------------------- walls (cities and castles)
    def wall_runs(fixed, a, b, horiz, lvl, gaps):
        """Claude, 2026-12-07: the stretches of a wall line from a to b that stand on its own level, clear of water
        and cliffs and outside the gaps (gates, openings, a keep standing in the wall) -> [(start, end)]"""
        out, cur, t, step = [], None, a, 0.25
        while t <= b + 1e-6:
            if horiz:
                xi, yi = int(t), int(fixed - 0.5)
            else:
                xi, yi = int(fixed), int(t)
            ok = 0 <= xi < W and 0 <= yi < H and not hard[yi, xi] and level[yi, xi] == lvl \
                and not any(g0 <= t <= g1 for g0, g1 in gaps)
            if ok and cur is None:
                cur = t
            elif not ok and cur is not None:
                out.append((cur, t - step))
                cur = None
            t += step
        if cur is not None:
            out.append((cur, b))
        return [(u, v) for u, v in out if v - u >= 0.75]

    def crossings(cells):
        """runs of consecutive indices where a road or street crosses a wall line -> [[i, ...], ...]"""
        runs, cur = [], []
        for i in cells:
            if cur and i != cur[-1] + 1:
                runs.append(cur)
                cur = []
            cur.append(i)
        if cur:
            runs.append(cur)
        return runs

    def wall_line(y, xa, xb, lvl, gate_ok=True, hidden=(), every=12.0):
        """a wall along y (its foot) from xa to xb: a gatehouse over each road or street that crosses it (h_wall does
        not block: its arch is the way through; where none fits the way is left open), a tower every so often, and
        the wall drawn whole between them"""
        yy = int(y - 0.3)
        if not 0 <= yy < H:
            return
        gaps = []                           # the wall runs on behind a keep (its picture covers it): no way out there
        if gate_ok:
            xs = [int(x) for x in np.arange(math.floor(xa), math.ceil(xb)) if 0 <= x < W]
            for run in crossings([x for x in xs if road0[yy, x] or street[yy, x]]):
                mid = (run[0] + run[-1] + 1) / 2.0
                res = place("h_wall", [(mid, y), (mid + 0.5, y), (mid - 0.5, y), (mid + 1.0, y), (mid - 1.0, y)], lvl,
                            roads_ok=True, on_street=True, box=False, free=True)
                if res:
                    gaps.append((res[1] - 0.42 * bw(res[0]), res[1] + 0.42 * bw(res[0])))
                else:
                    gaps.append((run[0] - 0.5, run[-1] + 1.5))
        n = int((xb - xa) // every)
        for k in range(1, n + 1):           # towers along it, clear of the gates and the keep
            x = xa + k * (xb - xa) / (n + 1)
            if any(g0 - 2.5 <= x <= g1 + 2.5 for g0, g1 in gaps + [tuple(h) for h in hidden]):
                continue
            place("h_tower", [(x, y), (x + 0.5, y), (x - 0.5, y), (x + 1.0, y), (x - 1.0, y)], lvl, box=False, free=True, lane=True)
        for u, v in wall_runs(y, xa, xb, True, lvl, gaps):
            wallsegs.append({"h": True, "a": [round(u, 2), round(y, 2)], "b": [round(v, 2), round(y, 2)], "lvl": int(lvl)})

    def side_line(x, ya, yb, lvl, every=7.0):
        """a wall down x from ya to yb: an opening between two towers wherever a road or street crosses it, towers
        every so often, and the wall drawn whole between them"""
        gaps = []
        ys = [int(y) for y in np.arange(math.floor(ya), math.ceil(yb)) if 0 <= y < H]
        # Claude, 2026-12-07: openings only where a road comes in (the side streets end at the wall, as in a real
        # walled town: an opening and two towers for every street made the sides a stack of towers); a side with no
        # road keeps one opening, at the street nearest its middle
        def hits(grid):
            return [y for y in ys if any(0 <= x + d < W and grid[y, int(x + d)] for d in (-1, 0, 1))]
        runs = crossings(hits(road0))
        if not runs:
            sr = crossings(hits(street))
            mid = (ya + yb) * 0.5
            runs = sorted(sr, key=lambda r: abs((r[0] + r[-1]) * 0.5 - mid))[:1]
        for run in runs:
            g0, g1 = run[0] - 0.6, run[-1] + 1.6
            gaps.append((g0, g1))
            place("h_tower", [(x, g0 + 0.2 - k * 0.5) for k in range(4)], lvl, box=False, free=True, roads_ok=True)
            place("h_tower", [(x, g1 + 0.9 + k * 0.5) for k in range(4)], lvl, box=False, free=True, roads_ok=True)
        y = ya + every
        while y <= yb - 0.6 * every:
            if not any(g0 - 3.0 <= y <= g1 + 3.0 for g0, g1 in gaps):
                place("h_tower", [(x, y), (x, y + 0.5), (x, y - 0.5), (x + 0.5, y), (x - 0.5, y)], lvl, box=False, free=True, lane=True)
            y += every
        for u, v in wall_runs(x, ya, yb, False, lvl, gaps):
            wallsegs.append({"h": False, "a": [round(x, 2), round(u, 2)], "b": [round(x, 2), round(v, 2)], "lvl": int(lvl)})

    def walls(x0, y0, x1, y1, lvl, hidden=()):
        """one closed wall round the box (Claude, 2026-12-07): towers at the corners first, then the north and south
        walls with their gates and the east and west walls with their openings. Each piece only needs its footing
        clear: the pictures stand over the streets and roofs behind them."""
        for x in (x0, x1):
            place("h_tower", [(x, y1 + 0.3), (x, y1 + 0.8), (x, y1 - 0.3)], lvl, box=False, free=True, lane=True)
            place("h_tower", [(x, y0), (x, y0 - 0.5), (x, y0 + 0.5)], lvl, box=False, free=True, lane=True)
        wall_line(y1 + 0.3, x0, x1, lvl)
        wall_line(y0, x0, x1, lvl, hidden=hidden)
        th = max([bh(v) for v in var.get("h_tower", [])] or [6.0])
        step = max(11.0, 2.2 * th)          # a tower every so often, and long runs of brick between (Sir's 🧱)
        for x in (x0, x1):
            side_line(x, y0, y1 + 0.3, lvl, step)

    def extent(n0, skip=()):
        xs, ys = [], []
        for x, y, vi in zip(cols["x"][n0:], cols["y"][n0:], cols["piece"][n0:]):
            if not base_of(vi).startswith("h_") or base_of(vi) in skip:
                continue
            x, y = x / T, y / T
            xs += [x - 0.46 * bw(vi), x + 0.46 * bw(vi)]
            ys += [y - 0.88 * bh(vi), y]
        return (min(xs), min(ys), max(xs), max(ys)) if xs else None

    # ---------------------------------------------------------------- the kinds of place
    def town(kind, cx, cy, R, lvl, land):
        paved = kind in ("city", "town")
        sk, sw = ("paved", 2.4) if paved else ("dirt", 1.8)
        hr = sw / 2.0
        pw, ph = {"city": (9, 5), "town": (6, 4), "port": (4, 3)}[kind]
        sq = None
        for s in (0, 1, 2):
            a, b = pw - s, ph - 0.5 * s
            for dx, dy in [(0, 0), (0, 2), (0, -2), (2, 0), (-2, 0), (2, 2), (-2, 2), (2, -2), (-2, -2), (0, 4), (0, -4)]:
                if ground_ok(cx + dx - a, cx + dx + a, cy + dy - b, cy + dy + b, lvl):
                    sq = (cx + dx, cy + dy, a, b)
                    break
            if sq:
                break
        qx, qy, a, b = sq or (cx, cy, 0.0, 0.0)
        if a:
            paint([(qx - a, qy), (qx + a, qy)], 2 * b, sk)
        top = qy - b
        ym = qy + b - hr
        S = house_pitch(kind, sw)
        # the buildings on the square's north side, doors on the square
        row = {"city": ["h_chapel", "h_keep", "h_tavern"], "town": ["h_chapel", "h_tavern", "h_smithy"], "port": ["h_tavern"]}[kind]
        if a:
            mid = len(row) // 2
            yf = top - 0.7
            spots = [(qx + d, yf + e) for d in (0, -0.5, 0.5, -1, 1, -1.5, 1.5, -2.5, 2.5, -4, 4) for e in (0, -0.5, -1.0)]
            res = place(row[mid], spots, lvl) or place(row[mid], spots, lvl, roads_ok=True)
            if res:
                L = res[1] - 0.46 * bw(res[0]) - 0.6
                Rr = res[1] + 0.46 * bw(res[0]) + 0.6
                for base in reversed(row[:mid]):
                    sp = lambda vi: [(L - 0.46 * bw(vi) - 0.6 - k * 0.5, yf + e) for k in range(10) for e in (0, -0.5)]
                    r2 = place(base, sp, lvl) or place(base, sp, lvl, roads_ok=True)
                    if r2:
                        L = r2[1] - 0.46 * bw(r2[0]) - 0.6
                        by_door(r2, lvl, ["p_barrels", "p_crates", "p_planter"], 0.6)
                for base in row[mid + 1:]:
                    sp = lambda vi: [(Rr + 0.46 * bw(vi) + 0.6 + k * 0.5, yf + e) for k in range(10) for e in (0, -0.5)]
                    r2 = place(base, sp, lvl) or place(base, sp, lvl, roads_ok=True)
                    if r2:
                        Rr = r2[1] + 0.46 * bw(r2[0]) + 0.6
                        by_door(r2, lvl, ["p_barrels", "p_crates", "p_woodpile"], 0.6)
                if kind == "city":
                    prop("p_banner", res[1] - 0.46 * bw(res[0]) - 0.3, yf + 0.6, lvl, on_street=True)
                    prop("p_banner", res[1] + 0.46 * bw(res[0]) + 0.3, yf + 0.6, lvl, on_street=True)
        # the square's furniture
        if a:
            centre = "h_fountain" if kind == "city" and var.get("h_fountain") else "h_well"
            place(centre, [(qx, qy + 0.8), (qx, qy + 1.3), (qx + 1, qy + 0.8), (qx - 1, qy + 0.8)], lvl, on_street=True, roads_ok=True)
            if kind != "port":
                for sx in (-1, 1):
                    place("h_statue", [(qx + sx * (a - 2.2), qy - b + 2.6), (qx + sx * (a - 2.8), qy - b + 2.6)], lvl, on_street=True, roads_ok=True)
            nst = {"city": 3, "town": 2, "port": 2}[kind]
            for sx in (-1, 1):
                k = 0
                yy = qy - b + 2.0
                while k < nst and yy < qy + b - 1.0:
                    if place("h_stall", [(qx + sx * (a - 1.3), yy)], lvl, on_street=True, roads_ok=True):
                        k += 1
                        prop("p_crates", qx + sx * (a - 0.2), yy + 0.4, lvl, 0.5, on_street=True, roads_ok=True)
                    yy += 2.6
            for sx in (-1, 1):
                prop("p_bench", qx + sx * 2.6, qy + 2.2, lvl, on_street=True, roads_ok=True)
                for sy in (-1, 1):
                    prop("p_lamp", qx + sx * (a - 0.4), qy + sy * (b - 0.5) + 0.3, lvl, on_street=True, roads_ok=True)
            prop("p_board", qx + 3.5, qy - b + 1.4, lvl, on_street=True, roads_ok=True)
        # the main street and the streets beside it, then the lanes across
        runs = []
        runs += hstreet(ym, cx - R - 2, qx - a + 0.5, sw, sk, lvl)
        runs += hstreet(ym, qx + a - 0.5, cx + R + 2, sw, sk, lvl)
        for k in range(1, 6):
            for sg in (-1, 1):
                y = ym + sg * k * S
                if abs(y - cy) > 0.85 * R:
                    continue
                half = math.sqrt(max(0.0, R * R - ((y - cy) / 0.85) ** 2))
                runs += hstreet(y, cx - half, cx + half, sw, sk, lvl)
        C = 15 if kind == "city" else 13
        lanes = [qx - a - 1.0 - hr, qx + a + 1.0 + hr]
        k = 1
        while qx + a + 1.0 + hr + k * C < cx + R * 0.9:
            lanes += [qx - a - 1.0 - hr - k * C, qx + a + 1.0 + hr + k * C]
            k += 1
        for x in lanes:
            x += rng.uniform(-1.5, 1.5)
            half = 0.85 * math.sqrt(max(0.0, R * R - (x - cx) ** 2))
            vstreet(x, cy - half, cy + half, sw - 0.4, sk, lvl)
        connect(NAME[0])
        # the houses along them
        q = []
        if kind == "city":
            q += ["h_smithy", "h_tavern"]
        q += queue(kind, QUOTA[kind])
        if land in ("snow", "stone"):
            q = ["h_stonehouse" if b == "h_house" else b for b in q]
        fill(frontage_of(runs, hr), q, lvl, (qx, qy), ["p_barrels", "p_crates", "p_planter", "p_woodpile"] if kind != "port"
             else ["p_barrels", "p_crates"])
        lamps(runs, hr, lvl, 8.0 if kind == "city" else 10.0)
        # a watchtower at the edge and windmills outside
        if kind == "town":
            place("h_tower", ring(cx, cy, 0.7 * R, R + 2), lvl)
        if kind in ("town", "city") and land not in ("snow", "stone"):
            for _ in range(1 if kind == "town" else 2):
                place("h_windmill", ring(cx, cy, R + 1, R + 9), lvl)
        return runs

    def port_shore(cx, cy, R, lvl):
        """the docks at the water's edge and a ship beside them, before the town takes the land"""
        got = 0
        for base, mode in (("h_dock", "@"), ("h_dock", "@"), ("h_ship", "~")):
            cands = []
            for x, y in ring(cx, cy, 1.5, R + 6, 0.6):
                xi, yi = int(x), int(y)
                if not (2 <= xi < W - 2 and 2 <= yi < H - 2):
                    continue
                if mode == "@" and 1.0 <= wdist[yi, xi] <= 3.0:
                    cands.append((x, y))
                if mode == "~" and water[yi, xi] and 2.5 <= ldist[yi, xi] <= 6:
                    cands.append((x, y))
            cands.sort(key=lambda p: math.hypot(p[0] - cx, p[1] - cy))
            for vi in variants(base):
                hit = None
                for x, y in cands[:400]:
                    xi, yi = int(x), int(y)
                    if mode == "~":
                        x0, x1, y0, y1 = pbox(vi, x, y)
                        if inside(x0, y0, x1, y1) and not taken[max(0, y0):y1, max(0, x0):x1].any() and water[y0:y1, x0:x1].mean() > 0.7:
                            hit = (x, y)
                            break
                    else:
                        r = 1
                        if not (D["ring"][yi - r:yi + r + 1, xi - r:xi + r + 1].any() or taken[yi - r:yi + r + 1, xi - r:xi + r + 1].any() or
                                road0[yi, xi]):
                            x0, x1, y0, y1 = pbox(vi, x, y)
                            if not taken[max(0, y0):y1, max(0, x0):x1].any():
                                hit = (x, y)
                                break
                if hit:
                    put(vi, *hit)
                    claim(vi, hit[0], hit[1])
                    got += 1
                    break
        return got

    def village(cx, cy, R, lvl, land):
        sk, sw, hr = "dirt", 1.8, 0.9
        ym = cy + 1.5
        runs = hstreet(ym, cx - R - 3, cx + R + 3, sw, sk, lvl)
        S = house_pitch("village", sw)
        place("h_well", [(cx + d, ym + hr + 2.2 + e) for d in (0, 1, -1, 2, -2, 3, -3) for e in (0, 0.5, 1.0)], lvl)
        prop("p_bench", cx + 2.4, ym + hr + 2.6, lvl, 0.8)
        prop("p_board", cx - 2.6, ym + hr + 1.6, lvl, 0.8)
        hb = "h_stilt" if land == "swamp" else ("h_stonehouse" if land in ("snow", "stone") else None)
        q = [hb or b for b in queue("village", QUOTA["village"])]
        q = ["h_tavern"] + q                # Claude, 2026-12-07: every village has its inn (food, a room, rumours)
        if rng.random() < 0.6:
            back = hstreet(ym - S, cx - 0.6 * R, cx + 0.6 * R, sw - 0.3, sk, lvl, minlen=7)
            if back:
                vstreet(back[0][0] + rng.uniform(1, 3), ym - S, ym, sw - 0.4, sk, lvl)
                runs += back
        connect(NAME[0])
        front = frontage_of(runs, hr, 0.35)
        order = sorted(front, key=lambda p: abs(p[0] - cx) + abs(p[1] - ym) * 0.6 + rng.uniform(0, 3))
        for base in q:
            res = place(base, order, lvl)
            if not res and base == "h_tavern":
                res = place(base, order, lvl, roads_ok=True)
                if not res:
                    log("    no room for the inn in", NAME[0], flush=True)
            if not res:
                continue
            vi, x, y = res
            if base == "h_tavern":
                by_door(res, lvl, ["p_barrels", "p_crates", "p_bench"], 0.9)
                prop("p_lamp", x + 0.46 * bw(vi) + 0.6, y + 0.6, lvl)
                continue
            by_door(res, lvl, ["p_woodpile", "p_barrels", "p_planter"], 0.5)
            # a garden beside the house, fenced along the street
            side = 1 if rng.random() < 0.5 else -1
            gx = x + side * (0.46 * bw(vi) + 1.6)
            if prop("p_garden", gx, y - 0.6, lvl, 0.75):
                prop("p_fence", gx, y + 0.5, lvl)
        if land not in ("swamp", "snow", "stone"):
            fields(cx, ym + hr, R, lvl)
        place("h_barn", lambda vi: [(x, y) for x, y in sorted(front, key=lambda p: -abs(p[0] - cx))], lvl)
        if land not in ("snow", "stone"):
            place("h_windmill", ring(cx, cy, R * 0.8, R + 7), lvl)
        for a_, b_, y in runs:
            prop("p_cart", a_ + rng.uniform(2, max(2.5, b_ - a_ - 2)), y + hr + 0.6, lvl, 0.6)
        lamps(runs, hr, lvl, 14.0)
        return runs

    def fields(cx, ys, R, lvl):
        """a field of wheat south of the street, fenced along the top and the bottom, a scarecrow and hay"""
        if not var.get("p_wheat"):
            return
        ONLY["p_wheat"] = {kitnames[v] for v in var["p_wheat"] if kitnames[v].endswith("_0")}
        ONLY["p_fence"] = {kitnames[v] for v in var.get("p_fence", []) if bw(v) >= 3.0}
        wv = [v for v in var["p_wheat"] if kitnames[v] in ONLY["p_wheat"]] or var["p_wheat"]
        pw = max(bw(v) for v in wv) - 0.15
        ph = 0.72 * max(bh(v) for v in wv)
        side = 1 if rng.random() < 0.5 else -1
        cols_ = int(rng.integers(4, 7))
        rows_ = int(rng.integers(2, 4))
        fx = cx + side * rng.uniform(3, 6)
        x0 = fx if side > 0 else fx - cols_ * pw
        y0 = ys + 3.4
        n = 0
        for r in range(rows_):
            for c in range(cols_):
                if prop("p_wheat", x0 + (c + 0.5) * pw, y0 + (r + 1) * ph, lvl):
                    n += 1
        if n:
            fw = max([bw(v) for v in var.get("p_fence", []) if kitnames[v] in ONLY["p_fence"]] or [3.0])
            for yy in (y0 + 0.1, y0 + rows_ * ph + 0.9):
                x = x0 - 0.2
                k = 0
                while x < x0 + cols_ * pw - 0.5:
                    if k != 1:           # a gap to walk in
                        prop("p_fence", x + 0.5 * fw, yy, lvl)
                    x += fw * 0.97
                    k += 1
            prop("p_scarecrow", x0 + cols_ * pw * rng.uniform(0.35, 0.65), y0 + (rows_ // 2 + 0.6) * ph, lvl)
            prop("p_hay", x0 + cols_ * pw + 1.2, y0 + 1.0, lvl, 0.8)
            prop("p_hay", x0 + cols_ * pw + 1.6, y0 + 2.4, lvl, 0.5)
        ONLY.pop("p_wheat", None)
        ONLY.pop("p_fence", None)

    def castle(cx, cy, R, lvl):
        """a bailey: the keep in the middle of the north side with the smithy and the stables (or a chapel) beside
        it, their doors on a paved courtyard; a well, a statue, banners, carts and hay about it; a paved way south
        through the gatehouse; curtain wall all round with towers at the corners and down the sides. The old roads
        that stopped at its edge go round the walls to the gate."""
        n0 = len(cols["x"])
        res = place("h_keep", [(cx + d, cy - 3.0 + e) for d in (0, -1, 1, -2, 2, -3, 3) for e in (0, -1, 1, -2, 2)], lvl, roads_ok=True)
        if not res:
            return False
        vi, kx, ky = res
        kw = 0.46 * bw(vi)
        row = []
        for sx, bases in ((-1, ("h_smithy", "h_stonehouse")), (1, ("h_barn", "h_chapel", "h_stonehouse"))):
            for base in bases:
                r = place(base, lambda v, sx=sx: [(kx + sx * (kw + 1.4 + 0.46 * bw(v) + d), ky + e) for d in (0.0, 0.5, 1.0, 1.5) for e in (0.3, 0.0, 0.8)],
                          lvl, roads_ok=True)
                if r:
                    row.append(r)
                    break
        e = extent(n0)
        cx0, cx1 = e[0] - 0.5, e[2] + 0.5
        cd = 6.0
        cy0 = ky + 0.6
        cs = (slice(int(cy0), int(cy0 + cd) + 1), slice(int(cx0), int(cx1) + 1))
        if not hard[cs].any():
            paint([(cx0 + cd / 2, cy0 + cd / 2), (cx1 - cd / 2, cy0 + cd / 2)], cd, "paved")
        wh = WALL_FACE + 0.6                 # the drawn wall, not the old curtain pictures
        x0, y0, x1, y1 = cx0 - 2.5, ky - 2.2, cx1 + 2.5, cy0 + cd + 1.2 + 0.88 * wh
        gy = y1 + 4.0
        vstreet(kx, cy0 + cd - 0.5, gy + 1.0, 3.0, "paved", lvl, minlen=3)
        # the courtyard's things
        for sx in (-1, 1):
            prop("p_banner", kx + sx * (kw * 0.62), ky + 0.9, lvl, on_street=True, roads_ok=True)
            prop("p_lamp", (cx0 + 0.8) if sx < 0 else (cx1 - 0.8), cy0 + cd - 0.6, lvl, on_street=True, roads_ok=True)
            prop("p_lamp", kx + sx * 2.4, cy0 + cd + 2.0, lvl, on_street=True, roads_ok=True)
        place("h_well", [(kx - kw - 2.0, cy0 + 3.6), (kx - kw - 3.0, cy0 + 3.6), (kx - kw - 1.0, cy0 + 4.2)], lvl, roads_ok=True, on_street=True)
        place("h_statue", [(kx + kw + 2.0, cy0 + 3.8), (kx + kw + 3.0, cy0 + 3.8), (kx + kw + 1.0, cy0 + 4.3)], lvl, roads_ok=True, on_street=True)
        for r in row:
            by_door(r, lvl, ["p_barrels", "p_crates", "p_woodpile"], 0.8)
        for base, px, py in (("p_cart", cx1 - 2.0, cy0 + 1.4), ("p_hay", cx1 - 0.8, cy0 + 2.6), ("p_crates", cx0 + 1.2, cy0 + 1.2),
                             ("p_barrels", cx0 + 1.0, cy0 + 2.4), ("p_bench", kx - 3.6, cy0 + cd - 1.0)):
            prop(base, px, py, lvl, 0.85, on_street=True, roads_ok=True)
        # the old roads go round the walls to the gate
        for en in (ends or {}).get(NAME[0], []):
            ex, ey = en["at"]
            wd, kd = float(en["width"]), str(en["kind"])
            if ey >= y1 + 1.5:
                pts = [(ex, ey), (ex, gy), (kx, gy)]
            else:
                tw = max([bw(v) for v in var.get("h_tower", [])] or [3.0])
                off = 0.5 * tw + 0.5 * wd + 2.0              # clear of the corner and side towers
                sx_ = (x0 - off) if ex < kx else (x1 + off)
                pts = [(ex, ey), (sx_, ey), (sx_, gy), (kx, gy)]
            pts = [p for i, p in enumerate(pts) if i == 0 or (abs(p[0] - pts[i - 1][0]) + abs(p[1] - pts[i - 1][1])) > 0.3]
            if len(pts) >= 2:
                paint(pts, wd, kd)
        walls(x0, y0, x1, y1, lvl, hidden=[(kx - kw + 0.6, kx + kw - 0.6)])
        taken[max(0, int(y0 - 0.88 * wh)):int(y1 + 1), max(0, int(x0 - 2)):int(x1 + 2)] = True
        return True

    def homestead(cx, cy, R, lvl):
        """the player's land: open ground for building (base.gd), a small camp at its south-west edge"""
        tx, ty = cx - 0.6 * R, cy + 0.5 * R
        r = place("h_tent", ring(tx, ty, 0, 4, 0.5), lvl)
        if r:
            _, x, y = r
            place("h_well", [(x + 3.5, y + 0.5), (x + 4, y), (x - 3.5, y + 0.5)], lvl)
            prop("p_woodpile", x - 2.4, y + 0.2, lvl)
            prop("p_crates", x + 1.8, y + 1.2, lvl)
            prop("p_cart", x - 1.5, y + 2.4, lvl, 0.8)

    # ---------------------------------------------------------------- every settlement
    order = {"castle": 0, "city": 1, "port": 2, "town": 3, "village": 4, "homestead": 5}
    todo = []
    for p in m["places"]:
        kind = rich.get(p["name"], {}).get("kind", p["kind"])
        if kind in SETTLED:
            todo.append((order[kind], p["name"], kind, p))
    NAME = [""]
    for _, name, kind, p in sorted(todo, key=lambda t: (t[0], t[1])):
        NAME[0] = name
        cx, cy = float(p["x"]), float(p["y"])
        ti, tj = int(min(max(cy, 0), H - 1)), int(min(max(cx, 0), W - 1))
        lvl = int(level[ti, tj])
        land = biome_names[int(D["biomes"][ti, tj])]
        R = float(SIZE[kind])
        n0, s0 = len(cols["x"]), len(streets)
        if kind == "castle":
            castle(cx, cy, R, lvl)
        elif kind == "village":
            village(cx, cy, R, lvl, land)
        elif kind == "homestead":
            homestead(cx, cy, R, lvl)
        else:
            if kind == "port":
                port_shore(cx, cy, R, lvl)
            town(kind, cx, cy, R, lvl, land)
            if kind == "city":
                e = extent(n0, ("h_windmill",))
                if e:
                    th = WALL_FACE + 0.6
                    walls(e[0] - 2.0, e[1] - 0.8, e[2] + 2.0, e[3] + 2.8 + 0.88 * th, lvl)
                    taken[max(0, int(e[1] - 1)):int(e[3] + 3.8 + 0.88 * th), max(0, int(e[0] - 4)):int(e[2] + 4)] = True
        done.append(name)
        e = extent(n0)
        if e:
            boxes[name] = e
        log("  %-9s %-24s %3d pieces %2d streets" % (kind, name, len(cols["x"]) - n0, len(streets) - s0), flush=True)
    log("settlements", len(done), "pieces", len(cols["x"]), "streets", len(streets), dict(sorted(counts.items())), flush=True)
    log("walls", len(wallsegs), "stretches", round(sum(abs(w["b"][0] - w["a"][0]) + abs(w["b"][1] - w["a"][1]) for w in wallsegs)), "tiles", flush=True)
    return {"streets": streets, "cols": cols, "taken": taken, "done": done, "boxes": boxes, "walls": wallsegs}
