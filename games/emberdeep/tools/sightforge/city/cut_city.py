# Claude, 2026-12-10: Solmere's pictures (world/gen_city_art.py, drawn by SightForge on Sir's PC) -> the game's sheet.
# The chosen pictures come over as lossless packs (world/city_pack.py); each is cut from its background, sized for the
# game, and laid in godot/assets/city.png with godot/assets/city.json (name -> [x, y, w, h]).
#   python cut_city.py <packs folder>       packs: k_b.png k_p.png k_g.png k_i.png k_h.png k_a.png k_f.png (those there are used)
import sys, os, json, numpy as np, cv2
from PIL import Image
from scipy import ndimage as nd
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'companions'))
from px import pix2px, cut, selout
PACKS = sys.argv[1]
GODOT = os.path.join(HERE, '..', '..', '..', 'godot', 'assets')
# pack -> (cell, columns, [picture:seed ...]) exactly as city_packs.bat laid them
LAY = {
    'k_b': (256, 5, 'c_inn:11 c_inn:44 c_guildhall:11 c_temple:11 c_temple:44 c_palace:11 c_menagerie:11 c_beacon:44 c_beacon:33 c_gate:11 c_arena:11 c_arena:44 c_house_b:11 c_house_c:11 c_house_c:33 c_shop:11 c_bakery:11 c_stall_a:33 c_stall_c:11 c_stall_c:33 c_fountain:44 c_fountain:33 c_statue:11 c_ship:33 c_ship:44'),
    'k_p': (256, 5, 'c_lamp:11 c_planter:33 c_tree_orange:11 c_tree_orange:33 c_tree_blossom:22 c_tree_cypress:33 c_palm:33 c_palm:11 c_banner:11 c_banner:33 c_cart:11 c_cart:33 c_dummy:33 c_rack:33 c_hedge:33 c_hedge:22 c_board:11 c_flowerbed:33 c_boat:33 c_boat:11 c_cafe:11 c_cafe:33 c_cage:33 c_bench:11 c_tree_blossom:11'),
    'k_g': (256, 3, 'g_c_paving:22 g_c_plaza:11 g_c_grass:11 g_c_brick:22 g_c_sand:11 g_c_water:22 f_marble:11 f_carpet:11 w_plaster:22'),
    'k_i': (256, 4, 'i_bunk:33 i_desk:11 i_trophy:11 i_bath:11 i_finebed:33 i_petbed:33 i_counter:11 i_bath:33'),
    'k_h': (256, 5, 'sunguard:44 sergeant:44 recruit:44 commander:33 hostess:44 cook:44 guildmaster:44 clerk:44 keeper:44 priestess:44 prince:33 child:33 juggler:44 sailor:44 courier:44 champion:33 alchemist:44 lady_sun:11 gardener:44 veiled:33'),
}
for extra in ('k_a', 'k_f'):                    # the pets' and the second tries' layouts are written beside their packs
    f = os.path.join(PACKS, extra + '.txt')
    if os.path.exists(f):
        c, cols, picks = open(f).read().split(None, 2); LAY[extra] = (int(c), int(cols), picks)
# game name -> (source picture:seed, kind, size, options)
#   obj: cut out, sized to w or h px      part: the piece of the picture at (fx, fy), cut out
#   man / pet: a figure, h px tall (px.pix2px)      tex: a ground texture (graded, mirrored into a seamless 256)
OUT = {
    'c_inn': ('c_inn:11', 'obj', {'w': 340}), 'c_guildhall': ('c_guildhall:11', 'obj', {'w': 330}), 'c_temple': ('c_temple:11', 'obj', {'w': 310}),
    'c_palace': ('c_palace:11', 'obj', {'w': 500}), 'c_menagerie': ('c_menagerie:11', 'obj', {'w': 270}), 'c_beacon': ('c_beacon:44', 'obj', {'h': 360}),
    'c_gate': ('c_gate:11', 'obj', {'w': 330}), 'c_arena': ('c_arena:11', 'obj', {'w': 390}), 'c_house_b': ('c_house_b:11', 'obj', {'w': 180}),
    'c_house_c': ('c_house_c:11', 'obj', {'w': 190}), 'c_shop': ('c_shop:11', 'obj', {'w': 210}), 'c_bakery': ('c_bakery:11', 'obj', {'w': 210}),
    'c_stall_a': ('c_stall_a:33', 'obj', {'w': 120}), 'c_stall_b': ('c_stall_c:11', 'obj', {'w': 130}), 'c_stall_c': ('c_stall_c:33', 'obj', {'w': 120}),
    'c_fountain': ('c_fountain:44', 'obj', {'w': 170}), 'c_statue': ('c_statue:11', 'obj', {'h': 130}), 'c_ship': ('c_ship:33', 'obj', {'w': 380}),
    'c_lamp': ('c_lamp:11', 'obj', {'h': 92}), 'c_planter': ('c_planter:33', 'obj', {'w': 40}), 'c_tree_orange': ('c_tree_orange:11', 'obj', {'h': 120}),
    'c_tree_pot': ('c_tree_orange:33', 'obj', {'h': 96}), 'c_tree_blossom': ('c_tree_blossom:22', 'obj', {'h': 150}),
    'c_tree_cypress': ('c_tree_cypress:33', 'obj', {'h': 150}), 'c_palm': ('c_palm:33', 'obj', {'h': 150}), 'c_banner': ('c_banner:11', 'obj', {'h': 110}),
    'c_cart': ('c_cart:11', 'obj', {'w': 100}), 'c_rack': ('c_rack:33', 'obj', {'w': 60}), 'c_arch': ('c_hedge:33', 'obj', {'w': 96}),
    'c_board': ('c_board:11', 'obj', {'w': 72}), 'c_flowerbed': ('c_flowerbed:33', 'obj', {'w': 84}), 'c_boat': ('c_boat:33', 'obj', {'w': 110}),
    'c_boat_b': ('c_boat:11', 'obj', {'w': 130}), 'c_cafe': ('c_cafe:11', 'obj', {'w': 100}), 'c_cafe_b': ('c_cafe:33', 'obj', {'w': 100}),
    'c_cage': ('c_cage:33', 'obj', {'h': 60}), 'c_post': ('c_dummy:33', 'part', {'h': 66, 'at': (0.72, 0.5)}),
    'i_bunk': ('i_bunk:33', 'obj', {'w': 44}), 'i_bath': ('i_bath:11', 'obj', {'w': 58}), 'i_finebed': ('i_finebed:33', 'obj', {'w': 56}),
    'i_petbed': ('i_petbed:33', 'obj', {'w': 28}), 'i_trophy': ('i_trophy:11', 'part', {'w': 36, 'at': (0.5, 0.25)}),
    'i_desk': ('i_desk:11', 'part', {'w': 66, 'at': (0.22, 0.9)}), 'i_counter': ('i_counter:11', 'part', {'w': 84, 'at': (0.5, 0.9)}),
    'g_c_paving': ('g_c_paving:22', 'tex', {'L': 196, 'b': 8, 'a': 2}), 'g_c_plaza': ('g_c_plaza:11', 'tex', {'gain': 1.1, 'soft': 0.45}),
    'g_c_grass': ('g_c_grass:11', 'tex', {'gain': 1.16, 'b': 8, 'specks': (9, 0.93), 'soft': 0.6}), 'g_c_brick': ('g_c_brick:22', 'tex', {'L': 158, 'b': 4}),
    'g_c_sand': ('g_c_sand:11', 'tex', {'gain': 1.1}), 'g_c_water': ('g_c_water:22', 'tex', {}),
    'f_marble': ('f_marble:11', 'floor', {'gain': 1.04}), 'f_carpet': ('f_carpet:11', 'floor', {}), 'w_plaster': ('w_plaster:22', 'wall', {'L': 205, 'b': 8}),
}
MEN = {'sunguard': 60, 'sergeant': 58, 'recruit': 56, 'commander': 60, 'hostess': 56, 'cook': 58, 'guildmaster': 60, 'clerk': 56, 'keeper': 56,
       'priestess': 58, 'prince': 58, 'child': 42, 'juggler': 56, 'sailor': 58, 'courier': 56, 'champion': 60, 'alchemist': 58, 'gardener': 54, 'veiled': 58}
for n, h in MEN.items():
    src = [p for p in LAY['k_h'][2].split() if p.split(':')[0] == n][0]
    OUT[n] = (src, 'man', {'h': h})
OUT['lady_sun'] = ('lady_sun:11', 'man', {'h': 58, 'at': (0.3, 0.6)})
PETS = {'p_emberfox': 30, 'p_suncat': 26, 'p_owl': 28, 'p_tortoise': 22, 'p_ferret': 20, 'p_songbird': 18, 'p_drake': 34, 'p_moth': 22, 'p_pup': 26,
        'p_hare': 24, 'p_crab': 18, 'p_golem': 30, 'p_piglet': 24, 'p_monkey': 28}
if 'k_a' in LAY:
    for p in LAY['k_a'][2].split():
        n = p.split(':')[0]
        if n in PETS and n not in OUT: OUT[n] = (p, 'pet', {'h': PETS[n]})
FIX = {'c_barracks': ('c_barracks2:33', 'obj', {'w': 330}), 'c_house_a': ('c_house_a2:11', 'obj', {'w': 180}), 'c_house_d': ('c_house_a2:33', 'obj', {'w': 190}),
       'c_league': ('c_league:22', 'obj', {'w': 290}), 'c_house_e': ('c_league:11', 'obj', {'w': 210}), 'c_house_f': ('c_league:33', 'obj', {'w': 170}),
       'c_alchemist': ('c_alchemist:33', 'obj', {'w': 190}), 'c_smithy': ('c_smithy:33', 'obj', {'w': 220}), 'c_bench': ('c_bench2:33', 'obj', {'w': 62}),
       'c_dummy': ('c_dummy2:33', 'part', {'h': 64, 'at': (0.43, 0.5)}), 'c_hedge': ('c_hedge2:33', 'obj', {'w': 92}), 'c_well': ('c_well2:33', 'obj', {'w': 84}),
       'c_tent': ('c_tent2:11', 'obj', {'w': 170}), 'c_tent_b': ('c_tent2:33', 'obj', {'w': 130}), 'c_crates': ('c_crates2:33', 'obj', {'w': 70}),
       'i_stage': ('i_stage2:33', 'obj', {'w': 116}), 'i_desk': ('i_desk2:33', 'obj', {'w': 60}), 'i_counter': ('i_counter2:33', 'obj', {'w': 72})}
if 'k_f' in LAY:
    for n, (src, kind, o) in FIX.items():
        if src in LAY['k_f'][2].split(): OUT[n] = (src, kind, o)
OVER = os.path.join(HERE, 'over.json')        # choices made after looking: name -> [source, kind, options]
if os.path.exists(OVER):
    for n, v in json.load(open(OVER)).items():
        if v is None: OUT.pop(n, None)
        else: OUT[n] = (v[0], v[1], v[2])

_cache = {}
def tile(src):
    for pk, (c, cols, picks) in LAY.items():
        L = picks.split()
        if src in L:
            if pk not in _cache:
                f = os.path.join(PACKS, pk + '.png')
                if not os.path.exists(f): return None
                _cache[pk] = np.asarray(Image.open(f).convert('RGB'))
            i = L.index(src); x, y = (i % cols) * c, (i // cols) * c
            return np.ascontiguousarray(_cache[pk][y:y + c, x:x + c])
    return None

def mask_of(rgb, at=None):
    m = cut(rgb, tol=14, shadow=False)
    if at is not None:                           # one piece of a picture that holds several
        mm = nd.binary_closing(m, iterations=2); lb, n = nd.label(mm)
        H, W = m.shape; py, px_ = int(at[1] * H), int(at[0] * W)
        if lb[py, px_] == 0:
            d = nd.distance_transform_edt(lb == 0, return_indices=True)[1]; py, px_ = d[0][py, px_], d[1][py, px_]
        m = m & (lb == lb[py, px_])
    return m

def unshadow(rgb, m):
    # the painter's ground shadow: flat patches of the background's own tint, a little darker, lying against the background
    L = cv2.cvtColor(rgb, cv2.COLOR_RGB2LAB).astype(np.float32)
    out = ~m; bg = np.median(L[out], 0) if out.any() else L[0, 0]
    tint = np.abs(L[..., 1] - bg[1]) + np.abs(L[..., 2] - bg[2])
    cand = m & (tint < 14) & (L[..., 0] < bg[0] - 3) & (L[..., 0] > bg[0] - 75)
    lb, n = nd.label(cand)
    if n == 0: return m
    touch = np.unique(lb[nd.binary_dilation(out, iterations=2) & cand])
    idx = list(range(1, n + 1)); sd = nd.standard_deviation(L[..., 0], lb, idx); sz = nd.sum(cand, lb, idx)
    kill = [i for i in touch if i > 0 and sd[i - 1] < 7 and sz[i - 1] > 30]
    m2 = m & ~np.isin(lb, kill)
    m2 = nd.binary_opening(m2, iterations=1); l2, n2 = nd.label(m2)
    if n2 > 1:
        s2 = nd.sum(m2, l2, range(1, n2 + 1)); m2 = np.isin(l2, [i + 1 for i, v in enumerate(s2) if v >= s2.max() * .02])
    return m2

def obj(rgb, o):
    m = mask_of(rgb, o.get('at'))
    if o.get('sh', True): m = unshadow(rgb, m)
    ys, xs = np.nonzero(m); y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    rgb, m = rgb[y0:y1, x0:x1].copy(), m[y0:y1, x0:x1]
    # the figure's own colours bleed out over the cut ground, so shrinking and growing mix no background in
    idx = nd.distance_transform_edt(~m, return_indices=True)[1]; rgb = rgb[idx[0], idx[1]]
    s = (o['w'] / rgb.shape[1]) if 'w' in o else (o['h'] / rgb.shape[0])
    W, H = max(1, int(round(rgb.shape[1] * s))), max(1, int(round(rgb.shape[0] * s)))
    big = s > 1.0
    col = cv2.resize(rgb, (W, H), interpolation=cv2.INTER_NEAREST if big else cv2.INTER_AREA)
    al = cv2.resize(m.astype(np.float32), (W, H), interpolation=cv2.INTER_NEAREST if big else cv2.INTER_AREA) > 0.5
    a = np.zeros((H, W, 4), np.uint8); a[..., :3] = col; a[..., 3] = al * 255; a[~al] = 0
    return selout(a) if o.get('line', True) else a

def grade(rgb, o):
    L = cv2.cvtColor(rgb, cv2.COLOR_RGB2LAB).astype(np.float32)
    if 'L' in o: L[..., 0] = np.clip((L[..., 0] - L[..., 0].mean()) * o.get('con', 0.8) + o['L'], 0, 255)
    if 'gain' in o: L[..., 0] = np.clip(L[..., 0] * o['gain'], 0, 255)
    L[..., 1] += o.get('a', 0); L[..., 2] += o.get('b', 0)
    return cv2.cvtColor(np.clip(L, 0, 255).astype(np.uint8), cv2.COLOR_LAB2RGB)

def calm(t, o):
    # a lawn's daisies and a plaza's pattern are lovely in one tile and a blizzard across a whole city: most of the
    # bright specks go back to the ground's own colour, and the contrast comes down
    if 'specks' in o:
        L = cv2.cvtColor(t, cv2.COLOR_RGB2LAB).astype(np.float32)
        sp = L[..., 0] > np.percentile(L[..., 0], 100 - o['specks'][0]); lb, n = nd.label(nd.binary_dilation(sp))
        rs = np.random.RandomState(5); gone = np.isin(lb, [i for i in range(1, n + 1) if rs.rand() < o['specks'][1]])
        idx = nd.distance_transform_edt(nd.binary_dilation(sp), return_indices=True)[1]; fill = t[idx[0], idx[1]]
        t = np.where(gone[..., None], fill, t)
    if 'soft' in o:
        flat = cv2.GaussianBlur(t, (0, 0), 6).astype(np.float32); t = np.clip(flat + (t.astype(np.float32) - flat) * o['soft'], 0, 255).astype(np.uint8)
    return t

def tex(rgb, o, kind):
    t = cv2.resize(rgb, (128, 128), interpolation=cv2.INTER_AREA); t = calm(t, o); t = grade(t, o)
    if kind == 'wall': t = t[:96]
    if kind == 'tex':                            # mirrored into a 256 that repeats without a seam
        t = np.vstack([np.hstack([t, t[:, ::-1]]), np.hstack([t[::-1], t[::-1, ::-1]])])
    a = np.dstack([t, np.full(t.shape[:2], 255, np.uint8)]); return a

def sea():
    rs = np.random.RandomState(7); n = 256
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    v = np.zeros((n, n), np.float32)
    for k, (fx, fy, amp) in enumerate([(1, 3, 1.0), (2, 5, .7), (3, 8, .5), (1, 13, .35), (5, 21, .25)]):   # whole waves across the tile, so it repeats
        v += amp * np.sin(2 * np.pi * (fx * xx + fy * yy) / n + rs.rand() * 6.28 + 1.4 * np.sin(2 * np.pi * (k + 1) * xx / n))
    v = (v - v.min()) / (v.max() - v.min())
    pal = np.array([[38, 132, 168], [52, 158, 186], [70, 182, 200], [104, 206, 214], [176, 232, 232]], np.float32)
    q = np.clip((v * 4.2).astype(int), 0, 3); q[v > 0.93] = 4
    t = pal[q].astype(np.uint8)
    return np.dstack([t, np.full((n, n), 255, np.uint8)])

os.makedirs(os.path.join(HERE, 'out'), exist_ok=True)
sprites = {}
for name, (src, kind, o) in OUT.items():
    t = tile(src)
    if t is None:
        print('  (no picture yet)', name, src); continue
    try:
        if kind in ('obj', 'part'): a = obj(t, o)
        elif kind in ('man', 'pet'):
            if 'at' in o:
                m = mask_of(t, o['at']); t = t.copy(); bgc = np.median(np.concatenate([t[0], t[-1], t[:, 0], t[:, -1]]), 0).astype(np.uint8); t[~m] = bgc
            a = pix2px(t, o['h'], k=28)
            if o.get('flip'): a = a[:, ::-1].copy()
        else: a = tex(t, o, kind)
    except Exception as e:                       # noqa: BLE001
        print('  FAILED', name, src, e); continue
    sprites[name] = a
    Image.fromarray(a, 'RGBA').save(os.path.join(HERE, 'out', name + '.png'))
sprites['g_c_water'] = sea()
# the old world's planks and flagstones, lifted into the sun for Solmere's rooms; and the wall between two guest alcoves
INT = os.path.join(GODOT, 'interior.png'); IJ = json.load(open(os.path.join(GODOT, 'interior.json'))); isheet = np.asarray(Image.open(INT).convert('RGB'))
for new_n, old_n, o in [('f_sunplanks', 'f_planks', {'L': 176, 'con': 0.75, 'a': 4, 'b': 14}), ('f_sunstone', 'f_flagstone', {'L': 186, 'con': 0.7, 'a': 2, 'b': 10}),
                        ('w_sunstone', 'w_stone', {'L': 164, 'con': 0.75, 'a': 6, 'b': 20})]:
    x, y, w, h = IJ[old_n]; t = grade(np.ascontiguousarray(isheet[y:y + h, x:x + w]), o)
    sprites[new_n] = np.dstack([t, np.full(t.shape[:2], 255, np.uint8)])
if 'w_plaster' in sprites:
    d = np.zeros((160, 14, 4), np.uint8); d[..., 3] = 255
    d[:64, :, :3] = (74, 50, 32); d[:64, 0, :3] = (52, 34, 22); d[:64, -1, :3] = (52, 34, 22); d[0, :, :3] = (52, 34, 22)
    d[64:, :, :3] = sprites['w_plaster'][:96, 40:54, :3]; d[64:, 0, :3] = d[64:, 0, :3] * 0.6; d[64:, -1, :3] = d[64:, -1, :3] * 0.6
    d[64:66, :, :3] = (196, 150, 84); d[-2:, :, :3] = d[-2:, :, :3] * 0.55
    sprites['i_divider'] = d
print(len(sprites), 'pictures')
# the sheet: shelves, tallest first, 2048 wide, a clear pixel round each
order = sorted(sprites, key=lambda n: (-sprites[n].shape[0], n)); AW = 2048; x = y = 1; rowh = 0; rects = {}
for n in order:
    h, w = sprites[n].shape[:2]
    if x + w + 1 > AW: x = 1; y += rowh + 2; rowh = 0
    rects[n] = [x, y, w, h]; x += w + 2; rowh = max(rowh, h)
AH = y + rowh + 1; sheet = np.zeros((AH, AW, 4), np.uint8)
for n, (x, y, w, h) in rects.items(): sheet[y:y + h, x:x + w] = sprites[n]
Image.fromarray(sheet, 'RGBA').save(os.path.join(GODOT, 'city.png'))
json.dump(rects, open(os.path.join(GODOT, 'city.json'), 'w'), separators=(',', ':'))
print('sheet', AW, AH, len(rects))
