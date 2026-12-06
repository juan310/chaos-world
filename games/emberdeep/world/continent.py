# Claude, 2026-12-06: Emberdeep's open world - one continent of nine regions that spiral in to the Maw, the crater where
# the sun fell (the design bible's world map), plus the Skyrift Isles and the Sunken Isles out at sea.
# Sir: "a huge open world map with dungeons, towns, cities, ports and buildable bases ... water ice lava forest cliffs
# mountains swamps bogs islands sea oceans lakes castles crypts".
#
# Writes a SightForge map-engine map (biomes.png, level.png, map.json: lands, cliffs, rivers, roads, places) that
# SightForge's mapengine.build() turns into the streamed world the Godot game walks on, plus Emberdeep's own layers:
# region.png (which region every tile is in), lava.png and ice.png (drawn over deep and shallow water by the game:
# lava burns, ice can be walked on), gloam.png (how dark the land is), danger.png (monster level), and
# emberdeep_world.json (regions, every place with its real kind, the roads' names). Deterministic from the seed.
#   python continent.py <out folder> [size] [seed]          (numpy, scipy, Pillow)
import heapq, json, math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

BIOMES = ["deep", "shallow", "sand", "grass", "forest", "stone", "snow", "swamp", "desert"]     # SightForge's lands
BIOME_COLOURS = {"deep": (28, 64, 120), "shallow": (52, 120, 170), "sand": (222, 204, 140), "grass": (104, 168, 72),
                 "forest": (52, 120, 56), "stone": (132, 128, 120), "snow": (232, 238, 244), "swamp": (82, 104, 64),
                 "desert": (214, 176, 112)}
B = {n: i for i, n in enumerate(BIOMES)}
# in Emberdeep the lands look like this (the textures SightForge drew): desert is the ash of the Ashen Waste
LOOK = {"deep": (16, 30, 44), "shallow": (34, 62, 78), "sand": (120, 108, 86), "grass": (58, 76, 52), "forest": (34, 50, 36),
        "stone": (84, 84, 88), "snow": (196, 206, 216), "swamp": (52, 60, 40), "desert": (98, 92, 90)}

REGIONS = [  # id, name, level range, what it is
    (0, "The Ashen Sea", (0, 0), "ocean"),
    (1, "Cinderfall Vale", (1, 10), "gentle vale of dusk meadows, groves and lakes; your Homestead"),
    (2, "The Mirewood", (10, 30), "swamp and bog under drowned forest; stilt town Lanternmoss"),
    (3, "Saltgrave Coast", (10, 30), "sea cliffs, beaches, sea caves and wrecks; port city Gallowsport"),
    (4, "Hollowpeak", (10, 30), "snow mountains, frozen lakes and lava forges; mountain city Emberhold"),
    (5, "The Ashen Waste", (10, 30), "ash desert, glass dunes and lava fissures; caravan town Glasshaven"),
    (6, "The Thornreach", (10, 30), "deep thorn forest and beast trails; druid town Briarhome"),
    (7, "The Hollow Capital", (30, 40), "the old kingdom's heart: the capital Last Bell, castles and crypt fields"),
    (8, "The Maw", (45, 50), "the crater where the sun fell: ash, lava and total dark"),
    (9, "The Skyrift Isles", (40, 45), "storm-wracked high isles; sky port Stormwatch"),
    (10, "The Sunken Isles", (35, 45), "drowned archipelago reached only by ship; Tide Temple"),
]
RNAME = {r[0]: r[1] for r in REGIONS}
# outer ring sectors, in degrees on the map (0 east, 90 south, 180 west, 270 north): clockwise from the south
SECTORS = [(1, 55, 125), (2, 125, 180), (3, 180, 232), (4, 232, 300), (5, 300, 365), (6, 5, 55)]


def noise(n, scale, seed):
    """smooth value noise 0..1 (n x n), features about `scale` tiles across"""
    g = max(3, int(n / scale) + 3)
    r = np.random.default_rng(seed).random((g, g)).astype(np.float32)
    z = ndimage.zoom(r, (n + 2 * scale) / g, order=3)
    o = int(scale)
    z = z[o:o + n, o:o + n]
    if z.shape != (n, n):
        z = np.pad(z, ((0, n - z.shape[0]), (0, n - z.shape[1])), mode="edge")[:n, :n]
    return (z - z.min()) / (np.ptp(z) + 1e-6)


def fbm(n, scale, seed, octaves=4):
    t, a, s = np.zeros((n, n), np.float32), 1.0, 0.0
    for i in range(octaves):
        t += a * noise(n, max(4.0, scale / 2 ** i), seed + 101 * i); s += a; a *= 0.5
    return t / s


def blob(xx, yy, cx, cy, r, warp):
    return (1.0 - np.hypot(xx - cx, yy - cy) / r) + warp


def build(N=2048, seed=7):
    rng = np.random.default_rng(seed)
    k = N / 2048.0                                   # everything below is laid out for 2048 tiles and scaled
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32)
    cx, cy = 1024 * k, 1000 * k
    R0 = 860 * k
    dx, dy = xx - cx, yy - cy
    dist = np.hypot(dx, dy) / R0
    ang = (np.degrees(np.arctan2(dy, dx)) + 360) % 360
    n_big, n_mid, n_fine = fbm(N, 420 * k, seed + 1), fbm(N, 110 * k, seed + 2), fbm(N, 28 * k, seed + 3, 3)
    # --- the continent: a big round land with bays and capes; the west coast (Saltgrave) is ragged with fjords
    west = np.clip(1 - np.abs(((ang - 205 + 180) % 360) - 180) / 40.0, 0, 1)
    coast = 1.0 - dist + 0.36 * (n_big - 0.5) + (0.14 + 0.16 * west) * (n_mid - 0.5) + 0.05 * (n_fine - 0.5)
    land = coast > 0
    # islands: the Skyrift Isles (north-east, high) and the Sunken Isles (south-west, low), and a few islets
    isl = np.zeros((N, N), bool)
    isl_region = np.zeros((N, N), np.uint8)
    w2 = 0.5 * (n_mid - 0.5) + 0.2 * (n_fine - 0.5)
    for reg, a0, d0, count, rr in ((9, 318, 1.2, 6, 62), (10, 138, 1.19, 10, 44)):
        for i in range(count):
            a = math.radians(a0 + rng.uniform(-17, 17)); d = R0 * (d0 + rng.uniform(-0.07, 0.11))
            bx, by, r = cx + math.cos(a) * d, cy + math.sin(a) * d, rr * k * rng.uniform(0.6, 1.25)
            m = blob(xx, yy, bx, by, r, w2) > 0
            isl |= m; isl_region[m] = reg
    for i in range(14):
        a = math.radians(rng.uniform(0, 360)); d = R0 * rng.uniform(1.07, 1.22)
        bx, by = cx + math.cos(a) * d, cy + math.sin(a) * d
        m = blob(xx, yy, bx, by, rng.uniform(10, 26) * k, w2 * 0.6) > 0
        isl |= m & (isl_region == 0)
    edge = np.minimum(np.minimum(xx, yy), np.minimum(N - 1 - xx, N - 1 - yy))
    land = (land | isl) & (edge > 40 * k)
    # keep only big land (no specks)
    lab, nl = ndimage.label(land)
    sizes = ndimage.sum(land, lab, range(1, nl + 1))
    land = np.isin(lab, 1 + np.nonzero(sizes >= 60 * k * k)[0])
    # --- regions: outer sectors, the inner ring (the Hollow Capital), the Maw in the middle, the isles
    wa = ang + 22 * (n_mid - 0.5) + 30 * (n_big - 0.5)
    wd = dist * (1 + 0.16 * (n_mid - 0.5))
    region = np.zeros((N, N), np.uint8)
    for rid, a0, a1 in SECTORS:
        aa = (wa - a0) % 360
        region[(aa < (a1 - a0)) & land] = rid
    region[land & (wd < 0.43)] = 7
    region[land & (wd < 0.135)] = 8
    region[isl & (isl_region > 0)] = isl_region[isl & (isl_region > 0)]
    # stray island tiles that are not the named isles take the nearest region of the mainland
    left = land & (region == 0)
    if left.any():
        idx = ndimage.distance_transform_edt(~((region > 0) & land), return_distances=False, return_indices=True)
        region[left] = region[idx[0][left], idx[1][left]]
    region[~land] = 0
    # --- height: each region its own relief
    ridge = 1 - np.abs(2 * fbm(N, 160 * k, seed + 9) - 1)            # ridged noise for mountain chains
    base = np.array([0, .16, .04, .26, .62, .30, .18, .24, .40, .70, .10], np.float32)[region]
    rough = np.array([0, .30, .16, .40, .45, .38, .26, .30, .30, .45, .22], np.float32)[region]
    e = base + rough * (n_mid - 0.5) + 0.12 * (n_fine - 0.5)
    e += np.where(region == 4, 0.35 * ridge, 0) + np.where(region == 9, 0.2 * ridge, 0)
    # Saltgrave: sea cliffs - the land rises right behind the shore
    wdist = ndimage.distance_transform_edt(land)
    e += np.where(region == 3, 0.35 * np.clip(1 - np.abs(wdist - 12 * k) / (14 * k), 0, 1), 0)
    # the Maw: a rim of cliffs round a sunken crater floor
    rim = np.clip(1 - np.abs(dist - 0.125) / 0.03, 0, 1)
    e = np.where(region == 8, 0.25 + 0.7 * rim + 0.1 * (n_fine - 0.5), e) + np.where(region == 7, 0.5 * rim, 0)
    e[~land] = 0
    # --- lakes inland
    water = ~land
    lake_n = fbm(N, 70 * k, seed + 11, 3)
    lake_w = np.array([0, .74, .66, .80, .79, .90, .78, .80, 1.1, .9, .74], np.float32)[region]
    lakes = land & (lake_n > lake_w) & (wdist > 10 * k)
    lakes &= ~((region == 8) & (dist < 0.10))
    # --- biomes
    bio = np.full((N, N), B["deep"], np.uint8)
    f1, f2, f3 = fbm(N, 60 * k, seed + 21, 3), fbm(N, 45 * k, seed + 22, 3), fbm(N, 140 * k, seed + 23, 3)

    def put(sel, name):
        bio[sel & land] = B[name]
    for rid, main in ((1, "grass"), (2, "swamp"), (3, "grass"), (4, "stone"), (5, "desert"), (6, "forest"), (7, "grass"),
                      (8, "desert"), (9, "stone"), (10, "sand")):
        put(region == rid, main)
    put((region == 1) & (f1 > 0.6), "forest"); put((region == 1) & (e > 0.42), "stone")
    put((region == 2) & (f1 > 0.56), "forest"); put((region == 2) & (f2 > 0.74), "grass")
    put((region == 3) & (f1 > 0.62), "forest"); put((region == 3) & (e > 0.5), "stone")
    put((region == 4) & (e < 0.48) & (f1 > 0.45), "forest")   # Hollowpeak's snow is set by level below
    put((region == 5) & (e > 0.45), "stone"); put((region == 5) & (f2 > 0.7), "sand")
    put((region == 6) & (f2 > 0.72), "grass"); put((region == 6) & (f1 < 0.25), "swamp")
    put((region == 7) & (f1 > 0.66), "forest"); put((region == 7) & (f2 > 0.7), "stone"); put((region == 7) & (f3 < 0.3), "desert")
    put((region == 8) & (e > 0.55), "stone")
    put((region == 9) & (e < 0.62), "grass"); put((region == 9) & (e > 0.85), "snow")
    put((region == 10) & (f1 > 0.45), "forest"); put((region == 10) & (f2 > 0.62), "swamp")
    # ragged borders: near another region, take its land now and then (lands blend instead of meeting in a line)
    near = ndimage.grey_dilation(region, size=(7, 7))
    mix = (near != region) & land & (rng.random((N, N)) < 0.35) & (near > 0)
    shift = np.roll(np.roll(bio, rng.integers(-4, 5), 0), rng.integers(-4, 5), 1)
    bio[mix & ~np.isin(shift, (B["deep"], B["shallow"]))] = shift[mix & ~np.isin(shift, (B["deep"], B["shallow"]))]
    # beaches: a band of sand on low shores (not under the Saltgrave cliffs, not in ice)
    shore = land & (wdist <= 2.2 + 3 * (n_fine > 0.5)) & (e < 0.45) & ~np.isin(region, (4, 8))
    bio[shore & ~np.isin(bio, (B["snow"],))] = B["sand"]
    # water: coastal shallows, the deep sea, lakes with a shallow rim
    sea_d = ndimage.distance_transform_edt(water)
    bio[water] = np.where(sea_d[water] <= 4 + 3 * (n_fine[water] > .55), B["shallow"], B["deep"])
    ld = ndimage.distance_transform_edt(lakes)
    bio[lakes] = np.where(ld[lakes] > 2.5, B["deep"], B["shallow"])
    # lava: pools and fissures in the forges of Hollowpeak, the Ashen Waste and the Maw (deep water under Emberdeep's
    # lava overlay, so it blocks the way); ice: Hollowpeak's lakes freeze over (shallow under the ice overlay)
    lava_n = fbm(N, 34 * k, seed + 31, 3)
    fiss = np.abs(fbm(N, 120 * k, seed + 32, 3) - 0.5) < 0.012
    lava = land & (((region == 8) & (lava_n > 0.66) & (dist > 0.03)) | ((region == 5) & fiss & (wdist > 8)) |
                   ((region == 4) & (lava_n > 0.80) & (xx > cx)))
    lava = ndimage.binary_opening(lava, iterations=1) | (land & (region == 5) & fiss & (wdist > 8))
    bio[lava] = B["deep"]
    ice = lakes & np.isin(region, (4,)) | (water & (sea_d <= 6) & (yy < 300 * k))
    bio[ice] = B["shallow"]
    # --- levels 0..3 from height, in terraces big enough to walk on
    # Claude, 2026-12-06: each region climbs in its own share of terraces (level 0, 1, 2; the rest is 3). The cut-offs are
    # height quantiles within the region, blurred across borders (over land only) so two regions meet without a wall.
    es = ndimage.gaussian_filter(e, 2.0 * k + 0.5)
    SHARE = {1: (.70, .22, .08), 2: (.90, .10, 0), 3: (.42, .33, .20), 4: (.14, .30, .30), 5: (.52, .28, .14),
             6: (.66, .24, .10), 7: (.62, .26, .12), 8: (.50, .20, .18), 9: (.16, .26, .30), 10: (.82, .18, 0)}
    solid = land & ~lakes & ~lava
    th = np.zeros((3, N, N), np.float32)
    for rid, sh in SHARE.items():
        m = solid & (region == rid)
        if not m.any():
            continue
        q, vals = np.cumsum(sh), es[m]
        for i in range(3):
            th[i][region == rid] = np.quantile(vals, q[i]) if q[i] < 0.999 else 3.0
    wsum = ndimage.gaussian_filter(solid.astype(np.float32), 24 * k) + 1e-6
    for i in range(3):
        th[i] = ndimage.gaussian_filter(th[i] * solid, 24 * k) / wsum
    lv = ((es > th[0]).astype(np.uint8) + (es > th[1]) + (es > th[2])).astype(np.uint8)
    lv[~land | lakes | lava] = 0
    lv = ndimage.median_filter(lv, size=7)
    for L in (3, 2, 1):                                       # plateaus too small to stand on sink a level
        labl, nn = ndimage.label(lv >= L)
        if nn:
            sz = ndimage.sum(np.ones_like(lv), labl, range(1, nn + 1))
            small = np.isin(labl, 1 + np.nonzero(sz < 90)[0])
            lv[small] = L - 1
    near_w = ndimage.binary_dilation(np.isin(bio, (B["deep"], B["shallow"])) & ~lava, iterations=2)
    lv[near_w & (region != 3)] = 0
    lv[np.isin(bio, (B["deep"], B["shallow"]))] = 0
    # mountains by height: Hollowpeak's valleys are pine and bare rock, its high shelves rock under snow, its peaks
    # white; the far north is tundra; Skyrift's crowns are snow too
    dry = land & ~np.isin(bio, (B["deep"], B["shallow"]))
    hp = dry & (region == 4)
    bio[hp] = B["stone"]
    bio[hp & (lv <= 1) & (f1 > 0.42)] = B["forest"]
    bio[hp & (lv == 2) & (f2 > 0.52)] = B["snow"]
    bio[hp & (lv >= 3)] = B["snow"]
    bio[hp & (yy + 140 * k * (n_mid - 0.5) < 230 * k) & (f3 > 0.38)] = B["snow"]
    bio[dry & (region == 9) & (lv >= 3)] = B["snow"]
    # --- gloam: how dark the land is (0 lit .. 255 pitch); thick patches everywhere, worst at the Maw
    gl = np.array([0, 40, 120, 90, 110, 130, 140, 170, 240, 160, 150], np.float32)[region]
    gl += 120 * np.clip((fbm(N, 90 * k, seed + 41, 3) - 0.62) * 4, 0, 1)
    gloam = np.clip(gl, 0, 255).astype(np.uint8)
    return dict(N=N, k=k, seed=seed, land=land, region=region, bio=bio, level=lv, lava=lava, ice=ice, gloam=gloam,
                height=e, centre=(cx, cy), R0=R0, dist=dist, ang=ang, wdist=wdist)


# ------------------------------------------------------------------------------------------------ places
PLACES = [  # region, name, kind, (angle deg, distance in R0) or None to search the region, radius tiles
    (1, "Wick's End", "town", (90, 0.80), 9), (1, "Homestead", "homestead", (100, 0.88), 10),
    (1, "Emberdeep", "dungeon", (78, 0.72), 2), (1, "Old Watchfire", "landmark", (108, 0.70), 3),
    (1, "Ashford Mill", "village", (66, 0.86), 6), (1, "Coldbrook", "village", (116, 0.92), 6),
    (1, "The Rat Warrens", "dungeon", (70, 0.62), 2), (1, "Old Barrow", "crypt", (118, 0.62), 2),
    (1, "Thornwall Keep", "castle", (84, 0.56), 7), (1, "Start", "start", (92, 0.83), 3),
    (2, "Lanternmoss", "town", (150, 0.76), 9), (2, "The Drowned Bell", "dungeon", (140, 0.62), 2),
    (2, "Witchroot", "landmark", (162, 0.58), 4), (2, "Bog Witch's Hut", "landmark", (170, 0.82), 3),
    (2, "Sunken Chapel", "crypt", (132, 0.84), 2), (2, "Rotfen Hollow", "dungeon", (158, 0.90), 2),
    (2, "Reedwick", "village", (130, 0.70), 6),
    (3, "Gallowsport", "port", (204, 0.92), 12), (3, "Wreck Graveyard", "dungeon", (190, 0.97), 3),
    (3, "Calder's Lighthouse", "lighthouse", (222, 0.98), 3), (3, "Saltgrave Sea Caves", "dungeon", (214, 0.95), 2),
    (3, "Smugglers' Cove", "port", (186, 0.90), 7), (3, "Saltgrave Fort", "castle", (198, 0.70), 7),
    (3, "Brinehold", "village", (226, 0.74), 6),
    (4, "Emberhold", "city", (268, 0.72), 12), (4, "The Sunken Forges", "dungeon", (284, 0.64), 3),
    (4, "The Chain Bridge", "landmark", (252, 0.60), 3), (4, "Frostfang Pass", "landmark", (242, 0.80), 3),
    (4, "The Ice Caves", "dungeon", (258, 0.92), 2), (4, "Coldhearth", "village", (290, 0.86), 6),
    (4, "Rimecrown Keep", "castle", (276, 0.88), 7),
    (5, "Glasshaven", "town", (330, 0.78), 9), (5, "The Glass Dunes", "landmark", (318, 0.88), 4),
    (5, "Solace, the Buried City", "dungeon", (344, 0.66), 4), (5, "The Cinder Pits", "dungeon", (308, 0.62), 2),
    (5, "Dustwell", "village", (352, 0.88), 6), (5, "Saltglass Port", "port", (322, 0.96), 7),
    (6, "Briarhome", "town", (30, 0.78), 9), (6, "The Mother Thorn", "landmark", (18, 0.62), 5),
    (6, "Hollow Oak Den", "dungeon", (44, 0.66), 2), (6, "Thornmaw Burrows", "dungeon", (10, 0.88), 2),
    (6, "Mossgate", "village", (48, 0.88), 6), (6, "Huntsman's Lodge", "village", (22, 0.92), 5),
    (6, "Thornmouth Port", "port", (36, 0.96), 7),
    (7, "Last Bell", "city", (270, 0.30), 16), (7, "The Sunken Palace", "castle", (282, 0.22), 6),
    (7, "The Great Library", "landmark", (256, 0.24), 4), (7, "The Catacombs", "crypt", (230, 0.30), 2),
    (7, "Kingsgate Castle", "castle", (90, 0.33), 8), (7, "Greyfield", "village", (150, 0.33), 6),
    (7, "Gravewatch", "crypt", (20, 0.30), 2), (7, "Ashwall Castle", "castle", (330, 0.33), 8),
    (7, "Sorrowmere Crypts", "crypt", (190, 0.36), 2),
    (8, "The Spiral Stair", "dungeon", (270, 0.02), 4), (8, "Sun's Core Rim", "landmark", (90, 0.09), 3),
    (9, "Stormwatch", "port", None, 8), (9, "The Broken Sky Bridge", "landmark", None, 3), (9, "The Storm Eye", "dungeon", None, 3),
    (10, "Drowned Harbor", "port", None, 6), (10, "The Tide Temple", "dungeon", None, 3),
]
# what SightForge's engine calls each kind (towns and the Homestead are safe ground; dungeons are entrances)
SF_KIND = {"start": "start", "town": "town", "city": "town", "port": "town", "village": "village", "homestead": "camp",
           "dungeon": "dungeon", "crypt": "dungeon", "castle": "landmark", "landmark": "landmark", "lighthouse": "landmark",
           "beacon": "landmark", "lair": "landmark", "shrine": "chest"}


def place_all(W, rng):
    N, k, cx, cy, R0 = W["N"], W["k"], W["centre"][0], W["centre"][1], W["R0"]
    bio, region, lv, land = W["bio"], W["region"], W["level"], W["land"]
    walk = land & ~np.isin(bio, (B["deep"],)) & ~W["lava"]
    out = []
    taken = []

    def good(x, y, rid, r):
        if not (0 <= x < N and 0 <= y < N) or region[y, x] != rid or not walk[y, x]:
            return False
        y0, y1, x0, x1 = max(0, y - r), min(N, y + r + 1), max(0, x - r), min(N, x + r + 1)
        patch = walk[y0:y1, x0:x1] & (lv[y0:y1, x0:x1] == lv[y, x])
        return patch.mean() > (0.8 if r >= 5 else 0.6)

    for rid, name, kind, at, rad in PLACES:
        r = max(2, int(round(rad * min(1.0, k * 1.5))))
        if at is not None:
            a = math.radians(at[0]); d = at[1] * R0
            tx, ty = cx + math.cos(a) * d, cy + math.sin(a) * d
        else:
            ys, xs = np.nonzero((region == rid) & walk)
            j = rng.integers(len(xs)); tx, ty = xs[j], ys[j]
        best = None
        coastal = kind in ("port", "lighthouse")
        for step in range(0, int(220 * k) + 1, 2):         # spiral out from the wanted spot to the first good one
            for t in range(0, 360, 15 if step else 360):
                x = int(round(tx + math.cos(math.radians(t)) * step)); y = int(round(ty + math.sin(math.radians(t)) * step))
                if not good(x, y, rid, min(r, 6)):
                    continue
                if coastal and W["wdist"][y, x] > 6 + r:
                    continue
                if any((x - a_) ** 2 + (y - b_) ** 2 < (r + rb + 6) ** 2 for a_, b_, rb in taken):
                    continue
                best = (x, y); break
            if best:
                break
        if not best:
            print("no room for", name); continue
        taken.append((best[0], best[1], r))
        out.append({"name": name, "kind": kind, "region": rid, "x": best[0] + 0.5, "y": best[1] + 0.5, "radius": r})
    # beacons: six per region, spread out (farthest-point sampling over the region's walkable land)
    for rid in range(1, 11):
        ys, xs = np.nonzero((region == rid) & walk & (W["wdist"] > 3))
        if not len(xs):
            continue
        sel = rng.choice(len(xs), min(len(xs), 4000), replace=False); xs, ys = xs[sel], ys[sel]
        pts = [(p["x"], p["y"]) for p in out if p["region"] == rid]
        nb = 6 if rid <= 8 else 2
        for i in range(nb):
            d = np.min([(xs - a) ** 2 + (ys - b) ** 2 for a, b in pts], 0) if pts else np.ones(len(xs))
            j = int(np.argmax(d * (0.8 + 0.4 * rng.random(len(xs)))))
            pts.append((xs[j] + .5, ys[j] + .5))
            out.append({"name": "%s Beacon %d" % (RNAME[rid].replace("The ", ""), i + 1), "kind": "beacon", "region": rid,
                        "x": xs[j] + .5, "y": ys[j] + .5, "radius": 2})
        # monster lairs and shrines (secrets)
        for kind, n in (("lair", 5 if rid <= 8 else 2), ("shrine", 4 if rid <= 8 else 1)):
            for i in range(n):
                d = np.min([(xs - a) ** 2 + (ys - b) ** 2 for a, b in pts], 0)
                j = int(np.argmax(d * (0.6 + 0.8 * rng.random(len(xs)))))
                pts.append((xs[j] + .5, ys[j] + .5))
                out.append({"name": "%s %s %d" % (RNAME[rid].replace("The ", ""), "Lair" if kind == "lair" else "Shrine", i + 1),
                            "kind": kind, "region": rid, "x": xs[j] + .5, "y": ys[j] + .5, "radius": 2})
    return out


# ------------------------------------------------------------------------------------------------ roads
def route(cost, a, b, c=4):
    """cheapest way between two tiles on a c-times coarser grid (8 neighbours), back in tiles"""
    H, W = cost.shape
    ax, ay, bx, by = int(a[0]) // c, int(a[1]) // c, int(b[0]) // c, int(b[1]) // c
    g = np.full((H, W), np.inf, np.float32); g[ay, ax] = 0
    came = -np.ones((H, W), np.int64)
    pq = [(0.0, ay, ax)]
    nbs = [(-1, 0, 1), (1, 0, 1), (0, -1, 1), (0, 1, 1), (-1, -1, 1.414), (1, 1, 1.414), (-1, 1, 1.414), (1, -1, 1.414)]
    while pq:
        f, y, x = heapq.heappop(pq)
        if (y, x) == (by, bx):
            break
        gy = g[y, x]
        for ddy, ddx, s in nbs:
            ny, nx = y + ddy, x + ddx
            if 0 <= ny < H and 0 <= nx < W:
                v = gy + s * 0.5 * (cost[y, x] + cost[ny, nx])
                if v < g[ny, nx]:
                    g[ny, nx] = v; came[ny, nx] = y * W + x
                    heapq.heappush(pq, (v + 0.9 * math.hypot(nx - bx, ny - by), ny, nx))
    if not np.isfinite(g[by, bx]):
        return None
    pts, cur = [], by * W + bx
    while cur >= 0:
        y, x = divmod(int(cur), W); pts.append([x * c + c / 2, y * c + c / 2]); cur = came[y, x]
        if (y, x) == (ay, ax):
            break
    pts = pts[::-1]
    pts[0], pts[-1] = [float(a[0]), float(a[1])], [float(b[0]), float(b[1])]
    keep = [pts[0]] + [p for i, p in enumerate(pts[1:-1]) if i % 3 == 0] + [pts[-1]]      # every third point is enough
    return [[round(x, 1), round(y, 1)] for x, y in keep]


def roads(W, places):
    N, k = W["N"], W["k"]
    c = 4
    bio = W["bio"][::c, ::c]; lv = W["level"]
    lava = W["lava"][::c, ::c]
    costs = {B["deep"]: 40.0, B["shallow"]: 9.0, B["sand"]: 1.3, B["grass"]: 1.0, B["forest"]: 1.6, B["stone"]: 1.8,
             B["snow"]: 2.0, B["swamp"]: 2.4, B["desert"]: 1.4}
    cost = np.vectorize(costs.get)(bio).astype(np.float32)
    gx = np.abs(np.diff(lv.astype(np.int16), axis=1, append=0)) + np.abs(np.diff(lv.astype(np.int16), axis=0, append=0))
    cost += 6.0 * (ndimage.maximum_filter(gx, size=c)[::c, ::c] > 0)       # climbing a cliff: a ramp, costly
    cost[lava] = 400.0
    cost[W["region"][::c, ::c] == 0] = np.maximum(cost[W["region"][::c, ::c] == 0], 60.0)  # no roads across the sea
    P = {p["name"]: p for p in places}
    out = []

    def add(a, b, kind, name):
        if a not in P or b not in P:
            return
        pts = route(cost, (P[a]["x"], P[a]["y"]), (P[b]["x"], P[b]["y"]), c)
        if pts:
            out.append({"points": pts, "width": 2.4 if kind == "paved" else 1.7, "kind": kind, "name": name})
    # the King's Road: a paved ring through the six outer towns, and spokes in to the capital
    ring = ["Wick's End", "Lanternmoss", "Gallowsport", "Emberhold", "Glasshaven", "Briarhome"]
    for a, b in zip(ring, ring[1:] + ring[:1]):
        add(a, b, "paved", "The King's Road")
    for a in ("Wick's End", "Emberhold", "Gallowsport", "Glasshaven"):
        add(a, "Last Bell", "paved", "The Crown Way")
    add("Kingsgate Castle", "Last Bell", "paved", "The Crown Way")
    # dirt roads from each region's town to its villages, ports, castles and dungeons
    hub = {1: "Wick's End", 2: "Lanternmoss", 3: "Gallowsport", 4: "Emberhold", 5: "Glasshaven", 6: "Briarhome", 7: "Last Bell"}
    for p in places:
        h = hub.get(p["region"])
        if h and p["name"] != h and p["kind"] in ("village", "port", "castle", "homestead", "dungeon", "crypt", "lighthouse", "landmark", "start"):
            add(h, p["name"], "dirt", "the road to " + p["name"])
    return out


# ------------------------------------------------------------------------------------------------ writing
def write(out, W, places, rds, rivers):
    os.makedirs(out, exist_ok=True)
    N = W["N"]
    pal = np.array([BIOME_COLOURS[n] for n in BIOMES], np.uint8)
    Image.fromarray(pal[W["bio"]], "RGB").save(os.path.join(out, "biomes.png"))
    Image.fromarray((W["level"].astype(np.uint8) * 60), "L").save(os.path.join(out, "level.png"))
    Image.fromarray(W["region"], "L").save(os.path.join(out, "region.png"))
    Image.fromarray(W["lava"].astype(np.uint8) * 255, "L").save(os.path.join(out, "lava.png"))
    Image.fromarray(W["ice"].astype(np.uint8) * 255, "L").save(os.path.join(out, "ice.png"))
    Image.fromarray(W["gloam"], "L").save(os.path.join(out, "gloam.png"))
    # monster level: each region's range, rising from its town outward and toward the middle of the world
    lo = np.array([r[2][0] for r in REGIONS], np.float32)[W["region"]]
    hi = np.array([r[2][1] for r in REGIONS], np.float32)[W["region"]]
    t = np.clip(1.15 - W["dist"], 0, 1) ** 1.2
    danger = np.where(W["region"] > 0, lo + (hi - lo) * t, 0)
    yy, xx = np.mgrid[0:N, 0:N]
    for p in places:
        if p["kind"] in ("town", "city", "port", "village", "homestead", "start"):
            r = p["radius"] + 5
            danger[(xx - p["x"]) ** 2 + (yy - p["y"]) ** 2 < r * r] = 0
    Image.fromarray(np.clip(danger, 0, 255).astype(np.uint8), "L").save(os.path.join(out, "danger.png"))
    sf_places = [{"kind": SF_KIND[p["kind"]], "name": p["name"], "x": p["x"], "y": p["y"], "radius": p["radius"] if SF_KIND[p["kind"]] != "landmark" else min(3, p["radius"])}
                 for p in places]
    mp = {"format": "sightforge.map/1", "name": "ashen_world", "tile": 32, "size": [N, N], "seed": W["seed"],
          "rivers": rivers, "roads": [{"points": r["points"], "width": r["width"], "kind": r["kind"]} for r in rds],
          "places": sf_places, "monsters": {}, "saved": "Emberdeep continent.py"}
    json.dump(mp, open(os.path.join(out, "map.json"), "w"))
    ed = {"format": "emberdeep.world/1", "size": [N, N], "tile": 32, "seed": W["seed"],
          "regions": [{"id": r[0], "name": r[1], "levels": list(r[2]), "about": r[3], "tiles": int((W["region"] == r[0]).sum())} for r in REGIONS],
          "places": places, "roads": [{"name": r["name"], "kind": r["kind"], "points": r["points"]} for r in rds],
          "layers": {"region": "region.png", "lava": "lava.png", "ice": "ice.png", "gloam": "gloam.png", "danger": "danger.png"}}
    json.dump(ed, open(os.path.join(out, "emberdeep_world.json"), "w"), indent=1)


def rivers_for(W, rng):
    """rivers from the high ground down to the sea or a lake, wandering on the way"""
    N, k = W["N"], W["k"]
    water = np.isin(W["bio"], (B["deep"], B["shallow"])) & ~W["lava"] & ~W["ice"]
    wd = ndimage.distance_transform_edt(~water)
    es = ndimage.gaussian_filter(W["height"], 6 * k + 1)
    gy, gx = np.gradient(es)
    wy, wx = np.gradient(ndimage.gaussian_filter(wd, 3))
    out = []
    starts = [(4, 0.75), (4, 0.6), (4, 0.7), (6, 0.6), (2, 0.6), (1, 0.55), (5, 0.5), (3, 0.55), (7, 0.62)]
    for rid, q in starts:
        sel = (W["region"] == rid) & (wd > 30 * k) & ~W["lava"]
        if not sel.any():
            continue
        thr = np.quantile(es[sel], q)
        cand = np.argwhere(sel & (es >= thr))
        if not len(cand):
            continue
        y, x = [float(v) for v in cand[rng.integers(len(cand))]]
        pts = [[x + .5, y + .5]]; ddx = ddy = 0.0; a = rng.uniform(0, 6.28)
        for step in range(int(3 * N)):
            ix, iy = int(min(max(x, 0), N - 1)), int(min(max(y, 0), N - 1))
            if water[iy, ix] or W["lava"][iy, ix]:
                break
            a += rng.uniform(-0.35, 0.35)
            v = np.array([-gx[iy, ix], -gy[iy, ix]]); v = v / (np.hypot(*v) + 1e-9) * 0.45
            w_ = np.array([-wx[iy, ix], -wy[iy, ix]]); w_ = w_ / (np.hypot(*w_) + 1e-9) * 0.85
            d = v + w_ + 0.4 * np.array([math.cos(a), math.sin(a)])
            ddx, ddy = 0.6 * ddx + 0.4 * d[0], 0.6 * ddy + 0.4 * d[1]
            n = math.hypot(ddx, ddy) + 1e-9
            x, y = x + ddx / n, y + ddy / n
            if step % 3 == 2:
                pts.append([round(x + .5, 1), round(y + .5, 1)])
        if len(pts) > 20:
            out.append({"points": pts, "width": float(rng.choice([2.0, 3.0, 3.0, 4.0]))})
    return out


def preview(out, W, places, rds, rivers, scale=0.5):
    """the world map as a picture: lands in Emberdeep's colours, lit from the north-west, rivers, roads, places"""
    N = W["N"]
    col = np.array([LOOK[n] for n in BIOMES], np.float32)[W["bio"]]
    col[W["lava"]] = (200, 80, 20)
    col[W["ice"]] = (150, 180, 200)
    h = ndimage.gaussian_filter(W["level"].astype(np.float32) + 0.6 * W["height"], 1.2)
    sh = np.clip(1.0 + 1.6 * (np.roll(h, 1, 0) - h) + 1.6 * (np.roll(h, 1, 1) - h), 0.55, 1.35)
    col *= sh[..., None]
    cliff = ndimage.maximum_filter(W["level"], 3) != W["level"]
    col[cliff] *= 0.6
    col *= (1 - 0.35 * W["gloam"].astype(np.float32)[..., None] / 255)
    img = Image.fromarray(np.clip(col, 0, 255).astype(np.uint8)).resize((int(N * scale), int(N * scale)), Image.LANCZOS)
    d = ImageDraw.Draw(img)
    s = scale
    for r in rivers:
        d.line([(x * s, y * s) for x, y in r["points"]], fill=(40, 74, 92), width=max(1, int(r["width"] * s)))
    for r in rds:
        d.line([(x * s, y * s) for x, y in r["points"]], fill=(150, 130, 96) if r["kind"] == "dirt" else (196, 178, 140), width=2 if r["kind"] == "paved" else 1)
    f = fs = fr = None
    for a, b, c in (("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
                     "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"),
                    ("C:/Windows/Fonts/arialbd.ttf", "C:/Windows/Fonts/arial.ttf", "C:/Windows/Fonts/georgiab.ttf")):
        try:
            f, fs, fr = ImageFont.truetype(a, 13), ImageFont.truetype(b, 10), ImageFont.truetype(c, 22)
            break
        except OSError:
            pass
    if f is None:
        f = fs = fr = ImageFont.load_default()
    KC = {"town": (255, 214, 92), "city": (255, 240, 150), "port": (120, 200, 255), "village": (230, 180, 120), "homestead": (255, 140, 60),
          "start": (255, 255, 255), "dungeon": (200, 90, 255), "crypt": (170, 170, 200), "castle": (220, 220, 220), "landmark": (140, 230, 160),
          "lighthouse": (255, 255, 180), "beacon": (255, 120, 40), "lair": (220, 50, 50), "shrine": (120, 255, 230)}
    for rid in range(1, 11):
        ys, xs = np.nonzero(W["region"] == rid)
        if len(xs):
            mx, my = xs.mean() * s, ys.mean() * s
            if rid == 7: my -= 120 * s * W["k"]
            t = RNAME[rid].upper()
            d.text((mx - d.textlength(t, font=fr) / 2, my - 11), t, font=fr, fill=(236, 220, 190), stroke_width=3, stroke_fill=(10, 8, 6))
    for p in places:
        x, y = p["x"] * s, p["y"] * s; c = KC[p["kind"]]
        if p["kind"] in ("beacon", "lair", "shrine"):
            d.ellipse([x - 2, y - 2, x + 2, y + 2], fill=c); continue
        rr = 4 if p["kind"] in ("dungeon", "crypt", "landmark", "lighthouse") else 6
        d.rectangle([x - rr, y - rr, x + rr, y + rr], fill=c, outline=(0, 0, 0))
        d.text((x + rr + 3, y - 7), p["name"], font=f if p["kind"] in ("town", "city", "port") else fs, fill=(240, 232, 214), stroke_width=2, stroke_fill=(8, 6, 4))
    img.save(os.path.join(out, "world_map.png"))
    return img


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "out"
    N = int(sys.argv[2]) if len(sys.argv) > 2 else 2048
    seed = int(sys.argv[3]) if len(sys.argv) > 3 else 7
    import time
    t0 = time.time()
    W = build(N, seed); print("land", round(time.time() - t0, 1), "s")
    rng = np.random.default_rng(seed + 5)
    places = place_all(W, rng); print(len(places), "places", round(time.time() - t0, 1), "s")
    rv = rivers_for(W, rng); print(len(rv), "rivers")
    rds = roads(W, places); print(len(rds), "roads", round(time.time() - t0, 1), "s")
    write(out, W, places, rds, rv)
    preview(out, W, places, rds, rv, 1024.0 / N)
    cnt = {n: int((W["bio"] == i).sum()) for i, n in enumerate(BIOMES)}
    print("lands", cnt, "lava", int(W["lava"].sum()), "ice", int(W["ice"].sum()), "levels", np.bincount(W["level"].ravel()).tolist())
    print("done", round(time.time() - t0, 1), "s")
