# Claude, 2026-12-06: gear on the hero.
#  WEAP_HD: in-hand weapons from the same SightForge pictures as the item icons (batch-2 atlas), kept upright (blade or
#  head up) and shrunk to a length per weapon, with the hand's grip point (gx, gy). Palette marks: m = bare metal (the
#  game colours it by tier and rarity), g = brass or gold fittings (gold from rare up), - = keep.
#  HERO_MAT: which pixels of the three HD hero views are torso (T), arms (A), hands (H), boots (B), belt (L), buckle
#  (G), shoulder mantle (M) and collar (N), so armour can repaint them. Run-length coded: a letter then its count.
# Writes the GEAR HD block into ../../../src.html and hd_gear.png here.
import base64, colorsys, json, os, re, sys
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, '..', 'companions'))
from px import show  # noqa: E402
from world_assets import T  # noqa: E402
from hd_assets import enc  # noqa: E402
import hd_items as HI  # noqa: E402
SRC = os.path.join(HERE, '..', '..', '..', 'src.html')
LEN = {'sword': 30, 'axe': 28, 'dagger': 20, 'mace': 28, 'emberblade': 32, 'gravecleaver': 30, 'lamphook': 30}
GRIP = {'sword': .13, 'axe': .12, 'dagger': .17, 'mace': .12, 'emberblade': .13, 'gravecleaver': .1, 'lamphook': .1}

# zones of the HD hero views (x0, y0, x1, y1 inclusive), read off the 14x zoomed grids
ZONES = {'down': dict(head=24, legs=44, belt=(9, 34, 20, 37), torso=[(10, 25, 18, 27), (8, 28, 20, 44)], arms=[(4, 33, 9, 42), (19, 33, 24, 42)]),
         'up': dict(head=26, legs=47, belt=(9, 32, 28, 36), torso=[(9, 36, 25, 47)], arms=[(5, 33, 12, 41), (22, 31, 28, 37)]),
         'side': dict(head=20, legs=44, belt=(12, 32, 28, 36), torso=[(12, 29, 28, 44)], arms=[(10, 29, 17, 41)], mantle=(20, 29))}


def hls(hexs):
    r, g, b = (int(hexs[k:k + 2], 16) / 255 for k in (0, 2, 4))
    H, L, S = colorsys.rgb_to_hls(r, g, b)
    return H * 360, L, S


def hero_mat(view, o):
    w, h = o['w'], o['h']
    idx = np.frombuffer(base64.b64decode(o['d']), np.uint8).reshape(h, w)
    pal, cm, z = o['p'].split(','), o.get('c', ''), ZONES[view]
    inr = lambda x, y, rs: any(x0 <= x <= x1 and y0 <= y <= y1 for (x0, y0, x1, y1) in rs)
    lab = np.full((h, w), '-', dtype='<U1')
    for y in range(h):
        for x in range(w):
            i = idx[y, x]
            if not i: continue
            H, L, S = hls(pal[i - 1])
            warm = (H <= 45 or H >= 340) and S > .18 and .07 < L < .5
            skin = (H <= 50 or H >= 340) and L > .45 and S > .2
            grey = S < .16 and L > .28
            if L < .075 or y < z['head'] - 1 and not warm: continue
            if skin: c = 'H' if y >= z['head'] else '-'
            elif y >= z['legs'] and warm: c = 'B'
            elif inr(x, y, [z['belt']]) and warm: c = 'L'
            elif inr(x, y, [z['belt']]) and grey: c = 'G'
            elif warm and y < z['head']: c = '-'            # hair
            elif warm and 'mantle' in z and z['mantle'][0] <= y <= z['mantle'][1]: c = 'M'
            elif warm and y < z['head'] + 3: c = 'N'
            elif (warm or grey) and inr(x, y, z['arms']): c = 'A'
            elif inr(x, y, z['torso']) and not warm: c = 'T'
            else: c = '-'
            lab[y, x] = c
    s = ''.join(lab.reshape(-1)); out = []; i = 0
    while i < len(s):
        j = i
        while j < len(s) and s[j] == s[i]: j += 1
        out.append(s[i] + (str(j - i) if j - i > 1 else '')); i = j
    return ''.join(out), lab


def weapon(name, at):
    i = HI.ORDER.index(name)
    rgb = at[(i // 6) * 256:(i // 6) * 256 + 256, (i % 6) * 256:(i % 6) * 256 + 256]
    if name in HI.FLIPV: rgb = rgb[::-1].copy()
    a = HI.figure(rgb, 0)
    out = HI.shrink(a, LEN[name], 40, 1.05)
    al = out[..., 3] > 0; ys, xs = np.nonzero(al); bot = ys.max()
    gy = int(round(bot - GRIP[name] * out.shape[0])); row = np.nonzero(al[gy])[0]
    gx = float(row.mean()) if len(row) else out.shape[1] / 2
    o, cols = enc(out)
    marks = ''
    for k in cols:
        H, L, S = colorsys.rgb_to_hls(*(v / 255 for v in k)); H *= 360
        marks += 'm' if S < .2 and L > .22 else 'g' if 30 <= H <= 60 and S > .35 and L > .3 else '-'
    o.update(m=marks, gx=round(gx, 1), gy=gy)
    return o, out


if __name__ == '__main__':
    s = open(SRC, encoding='utf-8').read()
    blk = s[s.index('const WORLD_HD={'):s.index('// WORLD HD END')]
    mats, labs = {}, []
    for v in ('down', 'up', 'side'):
        m = re.search(r'\n hero_%s:(\{.*?\})(,\n|\})' % v, blk)
        mats[v], lab = hero_mat(v, json.loads(m.group(1)))
        labs.append(lab); print(v, len(mats[v]), 'chars', {k: int((lab == k).sum()) for k in 'TAHBLGMN'})
    at = np.asarray(Image.open(T + HI.ATLAS + '.png').convert('RGB'))
    weaps, tiles = {}, []
    for n in LEN:
        weaps[n], img = weapon(n, at)
        t = img.copy(); t[weaps[n]['gy'], int(weaps[n]['gx'])] = (255, 0, 255, 255); tiles.append(show(t, 6))
        print(n, weaps[n]['w'], 'x', weaps[n]['h'], 'grip', weaps[n]['gx'], weaps[n]['gy'], weaps[n]['m'].count('m'), 'metal', weaps[n]['m'].count('g'), 'gold')
    W = 12 + sum(t.width + 12 for t in tiles); H = max(t.height for t in tiles) + 24
    sh = Image.new('RGBA', (W, H), (20, 16, 24, 255)); x = 12
    for t in tiles: sh.alpha_composite(t, (x, 12)); x += t.width + 12
    sh.save(os.path.join(HERE, 'hd_gear.png'))
    js = lambda d: '{\n' + ',\n'.join(' %s:%s' % (k, json.dumps(v, separators=(',', ':'))) for k, v in d.items()) + '}'
    block = 'const WEAP_HD=' + js(weaps) + ';\nconst HERO_MAT=' + js(mats) + ';\n'
    if '// GEAR HD START' not in s:
        s = s.replace('// TILES HD END\n', '// TILES HD END\n// GEAR HD START\n// GEAR HD END\n', 1)
    s = re.sub(r'// GEAR HD START\n.*?// GEAR HD END\n', lambda m: '// GEAR HD START\n' + block + '// GEAR HD END\n', s, flags=re.S)
    open(SRC, 'w', encoding='utf-8').write(s); print('src.html updated', len(block), 'bytes')
