# Claude, 2026-12-06: HD sprite set, following Sir's FF Resonance spec: one shared pixel density for every sprite, at
# twice the old one (the game draws them at half a world unit per pixel), hero about 56 px tall, full colour (up to
# 255 colours per sprite, soft inner shading kept) and coloured outlines. Writes WORLD_HD into ../../../src.html.
#   format: {w,h,p:'hex,..',d:base64 bytes (0 clear, n = colour n)}; hero sprites add c: per colour '-' or 0-9 (cloak
#   shade, 0 light .. 9 dark) so the cloak can follow the armour.
import base64, colorsys, json, os, re, sys
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from conv_world import area2px, show  # noqa: E402
from world_assets import T, dark_eyes, lift  # noqa: E402   (importing runs nothing heavy: guarded below)
SRC = os.path.join(HERE, '..', '..', '..', 'src.html')
# name: (blob, height in px, colours, crop box or None, brightness lift)
PICKS = {
    'hero_down': ('1796540884923-mfmjel', 56, 110, None, 1.0),
    'hero_up': ('1796541096982-5lvnoz', 56, 100, (100, 100, 605, 1000), 1.0),
    'hero_side': ('1796541097561-56bq15', 56, 100, (120, 280, 458, 920), 1.0),
    'pip': ('1796539433408-25s9ln', 56, 110, None, 1.05),
    'ione': ('1796539434645-gcj9jl', 56, 110, None, 1.0),   # Sister Ione, from her companion picture
    'rat': ('1796540885029-9c8ryk', 38, 90, None, 1.12),
    'bat': ('1796540886471-l0u48w', 36, 90, None, 1.0),
    'skel': ('1796540887917-v97wbf', 52, 100, None, 1.05),
    'shade': ('1796540952302-7d4yhy', 52, 100, None, 1.0),
    'R': ('1796540953293-4672ka', 44, 100, None, 1.2),
    'K': ('1796540954839-dzzc79', 58, 110, None, 1.1),
    'Z': ('1796540955764-6t7rxk', 58, 100, None, 1.0),
    'W': ('1796585507985-3az6mw', 124, 160, None, 1.08),
}


def fit255(a, most=250):
    a = a.copy(); step = 2
    while len(np.unique(a[a[..., 3] > 0][:, :3], axis=0)) > most and step < 64:
        dark = (a[..., 3] > 0) & (a[..., :3].max(2) <= 80)
        a[dark, :3] = (a[dark, :3] // step) * step + step // 2; step += 2
    return a


def enc(a):
    m = a[..., 3] > 0; cols = {}; idx = np.zeros(a.shape[:2], np.uint8)
    for y, x in zip(*np.nonzero(m)):
        k = tuple(int(v) for v in a[y, x, :3])
        if k not in cols: cols[k] = len(cols) + 1
        idx[y, x] = cols[k]
    assert len(cols) <= 255, len(cols)
    pal = ','.join('%02x%02x%02x' % k for k in cols)
    return {'w': int(a.shape[1]), 'h': int(a.shape[0]), 'p': pal, 'd': base64.b64encode(idx.tobytes()).decode()}, cols


def cloak(cols, a):
    cnt = {}
    for y, x in zip(*np.nonzero(a[..., 3] > 0)):
        k = tuple(int(v) for v in a[y, x, :3]); cnt[k] = cnt.get(k, 0) + 1
    cand = []
    for k in cols:
        h, l, s = colorsys.rgb_to_hls(*(v / 255 for v in k))
        if 75 <= h * 360 <= 200 and s >= .08 and .03 <= l <= .72 and cnt.get(k, 0) >= 2: cand.append(l)
    lo, hi = (min(cand), max(cand)) if cand else (0, 1)
    out = []
    for k in cols:
        h, l, s = colorsys.rgb_to_hls(*(v / 255 for v in k))
        ok = 75 <= h * 360 <= 200 and s >= .08 and .03 <= l <= .72 and cnt.get(k, 0) >= 2
        out.append(str(int(round(9 * (hi - l) / max(1e-6, hi - lo)))) if ok else '-')
    return ''.join(out)


if __name__ == '__main__':
    rows, tiles = {}, []
    for name, (blob, h, k, box, lk) in PICKS.items():
        rgb = np.asarray(Image.open(T + blob + '.png').convert('RGB'))
        if box: rgb = rgb[box[1]:box[3], box[0]:box[2]]
        a = area2px(rgb, h, k=k, sat=1.06)
        if lk != 1.0: a = lift(a, lk)
        if name == 'hero_down': a = dark_eyes(a)
        a = fit255(a)
        Image.fromarray(a, 'RGBA').save(os.path.join(HERE, 'hd_' + name + '.png'))
        o, cols = enc(a)
        if name.startswith('hero_'): o['c'] = cloak(cols, a)
        rows[name] = o; tiles.append(show(a, 3))
        print(name, o['w'], 'x', o['h'], len(cols), 'colours', len(o['d']), 'bytes')
    W = sum(t.width + 12 for t in tiles) + 12; H = max(t.height for t in tiles) + 24
    sh = Image.new('RGBA', (W, H), (20, 16, 24, 255)); x = 12
    for t in tiles: sh.alpha_composite(t, (x, 12)); x += t.width + 12
    sh.save(os.path.join(HERE, 'hd_sheet.png'))
    block = 'const WORLD_HD={\n' + ',\n'.join(' %s:%s' % (k, json.dumps(v, separators=(',', ':'))) for k, v in rows.items()) + '};\n'
    s = open(SRC, encoding='utf-8').read()
    if '// WORLD HD START' not in s:
        s = s.replace('// WORLD ART END\n', '// WORLD ART END\n// WORLD HD START\n// WORLD HD END\n', 1)
    s = re.sub(r'// WORLD HD START\n.*?// WORLD HD END\n', lambda m: '// WORLD HD START\n' + block + '// WORLD HD END\n', s, flags=re.S)
    open(SRC, 'w', encoding='utf-8').write(s); print('src.html updated', len(block), 'bytes')
