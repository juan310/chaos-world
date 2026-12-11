# Claude, 2026-12-10: Lumenhollow's and the mounts' pictures (world/gen_under_art.py, drawn by SightForge on Sir's PC)
# -> godot/assets/under.png + under.json (name -> [x, y, w, h]); the three new companions go into sprites.png.
# The chosen pictures come over as lossless packs (world/under_pack.py pack, world/under_picks.json).
#   python cut_under.py <packs folder>
import sys, os, json, numpy as np, cv2
from PIL import Image
from scipy import ndimage as nd
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'companions'))
from px import pix2px, cut, selout
PACKS = sys.argv[1]
GODOT = os.path.join(HERE, '..', '..', '..', 'godot', 'assets')
LAY = {k: (v[0], v[1], v[2]) for k, v in json.load(open(os.path.join(HERE, '..', '..', '..', 'world', 'under_picks.json'))).items()}
# the cutting itself is Solmere's (cut_city.py): its helpers, without its own list of pictures
src = open(os.path.join(HERE, 'cut_city.py')).read()
exec(src[src.index('_cache = {}'):src.index("os.makedirs(os.path.join(HERE, 'out')")])

def unshadow2(rgb, m):
    # on Lumenhollow's dark ground a grey painted shadow shows as a pale smear: any flat, colourless patch darker than
    # the paper and lying against it goes (stone has mortar lines in it; a shadow has nothing)
    L = cv2.cvtColor(rgb, cv2.COLOR_RGB2LAB).astype(np.float32)
    out = ~m; bg = np.median(L[out], 0) if out.any() else L[0, 0]
    tint = np.abs(L[..., 1] - bg[1]) + np.abs(L[..., 2] - bg[2])
    l0 = L[..., 0]; mean = cv2.blur(l0, (5, 5)); dev = np.sqrt(np.maximum(cv2.blur(l0 * l0, (5, 5)) - mean * mean, 0))
    cand = m & (tint < 16) & (l0 < bg[0] - 3) & (l0 > bg[0] - 175) & (dev < 3.2)
    cand = nd.binary_dilation(cand, iterations=2) & m & (tint < 18) & (l0 > bg[0] - 175) & (l0 < bg[0] - 3)
    lb, n = nd.label(cand)
    if n == 0: return m
    touch = np.unique(lb[nd.binary_dilation(out, iterations=2) & cand]); sz = nd.sum(cand, lb, range(1, n + 1))
    m2 = m & ~np.isin(lb, [i for i in touch if i > 0 and sz[i - 1] > 40])
    m2 = nd.binary_opening(m2, iterations=1); l2, n2 = nd.label(m2)
    if n2 > 1:
        s2 = nd.sum(m2, l2, range(1, n2 + 1)); m2 = np.isin(l2, [i + 1 for i, v in enumerate(s2) if v >= s2.max() * .02])
    return m2

_obj0 = obj
def obj(rgb, o):
    if not (o.get('fill') or o.get('sh2', True)): return _obj0(rgb, o)
    m = mask_of(rgb, o.get('at'))
    if o.get('fill'): m = nd.binary_fill_holes(nd.binary_closing(m, iterations=int(o['fill'])))
    if o.get('sh', True): m = unshadow(rgb, m)
    if o.get('sh2', True): m = unshadow2(rgb, m)
    if o.get('fill'): m = nd.binary_fill_holes(m)
    rgb = rgb.copy(); out = ~m; bgc = np.median(rgb[out], 0).astype(np.uint8) if out.any() else rgb[0, 0]
    ys, xs = np.nonzero(m); y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    rgb, m = rgb[y0:y1, x0:x1].copy(), m[y0:y1, x0:x1]
    idx = nd.distance_transform_edt(~m, return_indices=True)[1]; rgb = rgb[idx[0], idx[1]]
    s = (o['w'] / rgb.shape[1]) if 'w' in o else (o['h'] / rgb.shape[0])
    W, H = max(1, int(round(rgb.shape[1] * s))), max(1, int(round(rgb.shape[0] * s)))
    big = s > 1.0
    col = cv2.resize(rgb, (W, H), interpolation=cv2.INTER_NEAREST if big else cv2.INTER_AREA)
    al = cv2.resize(m.astype(np.float32), (W, H), interpolation=cv2.INTER_NEAREST if big else cv2.INTER_AREA) > 0.5
    a = np.zeros((H, W, 4), np.uint8); a[..., :3] = col; a[..., 3] = al * 255; a[~al] = 0
    a = selout(a) if o.get('line', True) else a
    if o.get('gate'):                                # Claude, 2026-12-11: an open archway: dark inside, a little lamplight low down
        H, W = a.shape[:2]; op = a[..., 3] == 0
        pad = np.vstack([~op, np.ones((1, W), bool)])
        hole = nd.binary_fill_holes(pad)[:-1] & op
        ys, xs = np.nonzero(hole)
        if len(ys):
            t = (ys - ys.min()) / max(1.0, float(ys.max() - ys.min()))
            a[ys, xs, 0] = (10 + 30 * t ** 3).astype(np.uint8); a[ys, xs, 1] = (13 + 26 * t ** 3).astype(np.uint8)
            a[ys, xs, 2] = (24 + 20 * t ** 3).astype(np.uint8); a[ys, xs, 3] = 255
            bars = hole & ((np.arange(W)[None, :] % 9 == 4) | (np.arange(H)[:, None] % 11 == 5)) & (np.arange(H)[:, None] < ys.min() + (ys.max() - ys.min()) * 0.34)
            a[bars, :3] = (58, 66, 84)                # the raised portcullis
    return a

# game name -> (picture:seed, kind, options)     kinds as in cut_city.py, and 'ride': a mount, h px tall, facing right
OUT = {
    # buildings (what each was drawn as is not always what it is: the white dome is the manor, the green one the bank)
    'u_court': ('u_court:33', 'obj', {'w': 310}), 'u_inn': ('u_inn:33', 'obj', {'w': 280}), 'u_rest_a': ('u_rest_a:33', 'obj', {'w': 320}),
    'u_rest_b': ('u_rest_b:33', 'obj', {'w': 280}), 'u_house_a': ('u_house_a:33', 'obj', {'w': 200}), 'u_house_b': ('u_house_b:33', 'obj', {'w': 190}),
    'u_house_c': ('u_house_c:33', 'obj', {'w': 180}), 'u_house_d': ('u_house_d:33', 'obj', {'w': 190}), 'u_manor': ('u_shrine:22', 'obj', {'w': 340, 'fill': 2}),
    'u_bank': ('u_manor:11', 'obj', {'w': 330}), 'u_baths': ('u_baths:22', 'obj', {'w': 320}), 'u_keep': ('u_keep:33', 'obj', {'w': 290, 'gate': True}),
    'u_lift': ('u_lift:33', 'obj', {'h': 330}), 'u_gemshop': ('u_gemshop:33', 'obj', {'w': 220}), 'u_shrine': ('u_shrine:33', 'obj', {'w': 190}),
    'u_market': ('u_market:33', 'obj', {'w': 280}), 'u_stable': ('u_stable:33', 'obj', {'w': 280}), 'u_spire': ('u_spire:33', 'obj', {'h': 330}),
    'u_boathouse': ('u_boathouse:33', 'obj', {'w': 240}), 'u_theatre': ('u_theatre:33', 'obj', {'w': 260}), 'u_house_e': ('u_inn:22', 'obj', {'w': 220}),
    'u_house_f': ('u_baths:33', 'obj', {'w': 210}), 'u_stall_a': ('u_stall_a:33', 'obj', {'w': 124}), 'u_stall_b': ('u_stall_b:33', 'obj', {'w': 128}),
    # things
    'u_shroom_a': ('u_shroom_a:33', 'obj', {'h': 150}), 'u_shroom_b': ('u_shroom_b:33', 'obj', {'h': 135}),
    'u_shroom_c': ('u_shroom_c:33', 'part', {'w': 62, 'at': (0.5, 0.5)}), 'u_tree_glow': ('u_tree_glow:33', 'obj', {'h': 156}),
    'u_tree_glow_b': ('u_tree_glow:11', 'part', {'h': 130, 'at': (0.59, 0.4)}), 'u_tree_pink': ('u_tree_pink:33', 'obj', {'h': 134}),
    'u_tree_teal': ('u_tree_pink:11', 'obj', {'h': 130}), 'u_tree_gold': ('u_tree_gold:33', 'obj', {'h': 150}),
    'u_tree_gold_b': ('u_tree_gold:11', 'obj', {'h': 126}), 'u_fern': ('u_fern:33', 'obj', {'w': 54}), 'u_crystal_a': ('u_crystal_a:33', 'obj', {'h': 88}),
    'u_crystal_b': ('u_crystal_b:33', 'obj', {'h': 84}), 'u_crystal_c': ('u_crystal_c:33', 'obj', {'w': 44}), 'u_stalag': ('u_stalag:33', 'obj', {'h': 112}),
    'u_rock': ('u_rock:33', 'obj', {'w': 60}), 'u_rock_b': ('u_rock:11', 'obj', {'w': 92}), 'u_lamp': ('u_lamp:11', 'part', {'h': 96, 'at': (0.47, 0.5)}),
    'u_lamp_c': ('u_lamp:33', 'part', {'h': 62, 'at': (0.33, 0.6)}), 'u_lamp_b': ('u_lamp_b:33', 'obj', {'h': 92}), 'u_bench': ('u_bench:33', 'obj', {'w': 58}),
    'u_fountain': ('u_fountain:11', 'obj', {'w': 170}), 'u_fountain_b': ('u_fountain:33', 'obj', {'w': 84}),
    'u_statue': ('u_statue:11', 'part', {'h': 126, 'at': (0.5, 0.45)}), 'u_boat': ('u_boat:33', 'obj', {'w': 84}),
    'u_barge': ('u_barge:33', 'part', {'w': 260, 'at': (0.55, 0.42)}), 'u_table': ('u_table:33', 'obj', {'w': 74}), 'u_cart': ('u_cart:33', 'obj', {'w': 76}),
    'u_flowerbed': ('u_flowerbed:33', 'obj', {'w': 84}), 'u_lily': ('u_lily:11', 'obj', {'w': 96, 'sh': False}), 'u_board': ('u_board:33', 'obj', {'w': 84}),
    'u_sign': ('u_sign:33', 'part', {'h': 62, 'at': (0.4, 0.45)}), 'u_brazier': ('u_brazier:33', 'obj', {'w': 46}), 'u_banner': ('u_banner:11', 'obj', {'h': 104}),
    'u_hitch': ('u_hitch:33', 'obj', {'w': 72}), 'u_arch': ('u_arch:33', 'obj', {'w': 112}), 'u_arch_b': ('u_arch:11', 'obj', {'w': 150}),
    'u_pillar': ('u_pillar:33', 'obj', {'h': 104}), 'u_crates': ('u_crates:33', 'obj', {'w': 66}), 'u_gazebo': ('u_gazebo:33', 'obj', {'w': 150}),
    'u_hedge': ('u_hedge:33', 'obj', {'w': 84}),
    # ground, and the rooms
    'g_u_moss': ('g_u_moss:11', 'tex', {'gain': 0.86, 'soft': 0.55}), 'g_u_slate': ('g_u_slate:22', 'tex', {'gain': 1.12, 'soft': 0.8}),
    'g_u_plaza': ('g_u_plaza:11', 'tex', {'gain': 1.12, 'soft': 0.85}), 'g_u_rock': ('g_u_rock:22', 'tex', {'gain': 0.95, 'soft': 0.38}),
    'g_u_shore': ('g_u_shore:11', 'tex', {'gain': 1.08, 'soft': 0.7}), 'f_u_tile': ('f_u_tile:11', 'floor', {'soft': 0.8}),
    'w_u_stone': ('w_u_stone:11', 'wall', {}),
    'i_u_dining': ('i_u_dining:11', 'obj', {'w': 76}), 'i_u_range': ('i_u_range:11', 'obj', {'w': 96}), 'i_u_ledger': ('i_u_ledger:33', 'part', {'w': 58, 'at': (0.42, 0.25)}),
    'i_u_vault': ('i_u_vault:33', 'obj', {'w': 72}), 'i_u_pool': ('i_u_pool:11', 'obj', {'w': 104}),
    # the mounts: side on, facing right
    'm_horse': ('m_horse:11', 'ride', {'h': 70}), 'm_grey': ('m_grey:11', 'ride', {'h': 74}), 'm_ram': ('m_ram:11', 'ride', {'h': 56}),
    'm_lizard': ('m_lizard:33', 'ride', {'h': 66, 'flip': True}), 'm_wolf': ('m_wolf:33', 'ride', {'h': 54, 'flip': True}),
    'm_stag': ('m_stag:22', 'ride', {'h': 84, 'flip': True}), 'm_beetle': ('m_beetle:11', 'ride', {'h': 46, 'at': (0.62, 0.32)}),
}
MEN = {'deepwatch': 62, 'deepscout': 58, 'deepcaptain': 58, 'lampmother': 62, 'teahost': 58, 'noodleman': 54, 'miner': 54, 'gemcutter': 54,
       'shroomer': 56, 'lakefisher': 58, 'stablehand': 58, 'liftman': 56, 'ferryman': 62, 'glassbard': 54, 'deepchild': 44, 'tenant': 58, 'bather': 52,
       'starpriest': 56, 'brannoch': 58, 'sela': 58, 'quillon': 58}
for n, h in MEN.items():
    OUT[n] = ([p for p in LAY['u_h'][2].split() if p.split(':')[0] == n][0], 'man', {'h': h})
OUT['reeve'] = ('reeve:22', 'man', {'h': 56, 'at': (0.5, 0.62)})
OUT['chef'] = ('noodleman:22', 'man', {'h': 56})
COMPANIONS = ['brannoch', 'sela', 'quillon']
OVER = os.path.join(HERE, 'under_over.json')   # choices made after looking: name -> [source, kind, options] or null
if os.path.exists(OVER):
    for n, v in json.load(open(OVER)).items():
        if v is None: OUT.pop(n, None)
        else: OUT[n] = (v[0], v[1], v[2])

os.makedirs(os.path.join(HERE, 'out_under'), exist_ok=True)
sprites = {}
for name, (srcp, kind, o) in OUT.items():
    t = tile(srcp)
    if t is None:
        print('  (no picture)', name, srcp); continue
    try:
        if kind in ('obj', 'part'): a = obj(t, o)
        elif kind in ('man', 'ride'):
            if 'at' in o:
                m = mask_of(t, o['at']); t = t.copy(); bgc = np.median(np.concatenate([t[0], t[-1], t[:, 0], t[:, -1]]), 0).astype(np.uint8); t[~m] = bgc
            a = pix2px(t, o['h'], k=30 if kind == 'ride' else 28)
            if o.get('flip'): a = a[:, ::-1].copy()
        else: a = tex(t, o, kind)
    except Exception as e:                       # noqa: BLE001
        print('  FAILED', name, srcp, e); continue
    sprites[name] = a
    Image.fromarray(a, 'RGBA').save(os.path.join(HERE, 'out_under', name + '.png'))
comp = {n: sprites.pop(n) for n in COMPANIONS if n in sprites}
print(len(sprites), 'pictures,', len(comp), 'companions')
order = sorted(sprites, key=lambda n: (-sprites[n].shape[0], n)); AW = 2048; x = y = 1; rowh = 0; rects = {}
for n in order:
    h, w = sprites[n].shape[:2]
    if x + w + 1 > AW: x = 1; y += rowh + 2; rowh = 0
    rects[n] = [x, y, w, h]; x += w + 2; rowh = max(rowh, h)
AH = y + rowh + 1; sheet = np.zeros((AH, AW, 4), np.uint8)
for n, (x, y, w, h) in rects.items(): sheet[y:y + h, x:x + w] = sprites[n]
Image.fromarray(sheet, 'RGBA').save(os.path.join(GODOT, 'under.png'))
json.dump(rects, open(os.path.join(GODOT, 'under.json'), 'w'), separators=(',', ':'))
print('sheet', AW, AH, len(rects))
# the companions: new rows under the game's own sheet (corvin wears quillon's picture)
if comp:
    sh = Image.open(os.path.join(GODOT, 'sprites.png')).convert('RGBA'); meta = json.load(open(os.path.join(GODOT, 'sprites.json')))
    for n in COMPANIONS + ['corvin']: meta.pop(n, None)
    top = max(v[1] + v[3] for v in meta.values()) + 2
    out = Image.new('RGBA', (sh.width, top + max(a.shape[0] for a in comp.values()) + 2), (0, 0, 0, 0)); out.alpha_composite(sh.crop((0, 0, sh.width, top)), (0, 0))
    x = 0
    for n, a in comp.items():
        out.alpha_composite(Image.fromarray(a, 'RGBA'), (x, top)); meta[n] = [x, top, a.shape[1], a.shape[0]]; x += a.shape[1] + 2
    if 'quillon' in meta: meta['corvin'] = list(meta['quillon'])
    out.save(os.path.join(GODOT, 'sprites.png')); json.dump(meta, open(os.path.join(GODOT, 'sprites.json'), 'w'))
    print('sprites', out.size, len(meta))
