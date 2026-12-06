# Claude, 2026-12-06: the six charged weapon strikes, drawn by SightForge Studio on the studio PC (gen_fx.py, packed by
# pack_fx.py into a 256 px-per-picture atlas, which keeps every art pixel). Sir: "Have sight forge draw special attack
# effects". For each pick: the art pixels are read back (128 per picture), the background is keyed out (plain black,
# or the flat light grey SightForge often paints), stray pixels go, and the effect is cropped round its centre.
# r = the radius (in art pixels) where the effect's body ends, so the game can line it up with the strike's reach.
# Writes the FX HD block (small palette PNGs) into ../../../src.html and hd_fx.png here.
import base64, io, os, sys
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, '..', 'companions'))
from px import show  # noqa: E402
from world_assets import T  # noqa: E402
SRC = os.path.join(HERE, '..', '..', '..', 'src.html')
ROWS = ['flame_burst', 'frost_nova', 'thunderclap', 'toxic_cloud', 'soul_rend', 'sunburst']
SEEDS = [11, 22, 33, 44, 55, 66]
# game name: dict(b = atlas blob, row, seed, rows = the atlas's row names, box = crop in art pixels (x0, y0, x1, y1),
#   kind = ring (cropped round its centre) or bolt (cropped to its bounds), maxr = drop pixels further out (art pixels),
#   dark = key by brightness whatever the border is)
B1, B2 = '1796589769268-8n39ar', '1796589888856-fywfot'     # run 20261206_123811_fx (fx_atlas1), 20261206_124242_fx (fx_atlas2)
R2 = ['thunder_bolt', 'thunder_ring']
PICKS = {
    'flame': dict(b=B1, row='flame_burst', seed=22),                         # Flame Burst: ring of fire, embers inside
    'frost': dict(b=B1, row='frost_nova', seed=22),                          # Frost Nova: ice crystals bursting out
    'toxic': dict(b=B1, row='toxic_cloud', seed=66),                         # Toxic Cloud: dripping cloud in a green ring
    'soul': dict(b=B1, row='soul_rend', seed=55, maxr=62),                   # Soul Rend: purple rings round a dark eye
    'sun': dict(b=B1, row='sunburst', seed=55),                              # Sunburst: golden rays
    'zap': dict(b=B2, rows=R2, row='thunder_bolt', seed=66, box=(30, 2, 98, 100), kind='bolt'),   # Thunderclap: bolt
    'zapr': dict(b=B2, rows=R2, row='thunder_ring', seed=11),                # Thunderclap: shock ring
}


def tile(at, row, seed, rows=ROWS):
    r, c = rows.index(row), SEEDS.index(seed)
    return at[r * 256:(r + 1) * 256, c * 256:(c + 1) * 256][::2, ::2].astype(np.int32)   # 128 x 128 art pixels


def key(a, dark=False):
    """RGB art -> RGBA with the background keyed out. Dark backgrounds: by brightness. Light flat ones: by being
    close to the border colour and grey."""
    mx, mn = a.max(2), a.min(2)
    sat = (mx - mn) / np.maximum(mx, 1)
    border = np.concatenate([a[0], a[-1], a[:, 0], a[:, -1]])
    bg = np.median(border, 0); bgL = bg.max()
    if dark or bgL < 70:
        if dark: bgL = 20
        keep = (mx > max(52, bgL + 30)) | ((sat > .55) & (mx > 40))
    else:
        d = np.abs(a - bg).sum(2)
        keep = ~((d < 60) | ((sat < .14) & (np.abs(mx - bgL) < 34)))
    out = np.zeros(a.shape[:2] + (4,), np.uint8); out[..., :3] = np.clip(a, 0, 255); out[..., 3] = keep * 255
    return out, bg


def despeckle(o, passes=2):
    for _ in range(passes):
        al = o[..., 3] > 0; p = np.pad(al, 1)
        n = sum(p[1 + dy:p.shape[0] - 1 + dy, 1 + dx:p.shape[1] - 1 + dx] for dy in (-1, 0, 1) for dx in (-1, 0, 1)
                if dx or dy)
        o[al & (n <= 1), 3] = 0
    return o


def centre_crop(o, kind, maxr=None):
    al = o[..., 3] > 0; ys, xs = np.nonzero(al)
    w = o[..., :3].max(2)[al].astype(float)
    if kind == 'bolt':
        x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
        c = o[y0:y1 + 1, x0:x1 + 1]
        return c, float(y1 - y0 + 1)
    cy, cx = (ys * w).sum() / w.sum(), (xs * w).sum() / w.sum()
    d = np.hypot(ys - cy, xs - cx)
    if maxr:
        far = d > maxr; o = o.copy(); o[ys[far], xs[far], 3] = 0; ys, xs, d = ys[~far], xs[~far], d[~far]
    ext = int(np.ceil(np.percentile(d, 99.5))) + 1
    r = float(np.percentile(d, 88))
    y0, x0 = int(round(cy)) - ext, int(round(cx)) - ext
    c = np.zeros((2 * ext + 1, 2 * ext + 1, 4), np.uint8)
    for y in range(c.shape[0]):
        for x in range(c.shape[1]):
            if 0 <= y0 + y < o.shape[0] and 0 <= x0 + x < o.shape[1] and np.hypot(y - ext, x - ext) <= ext:
                c[y, x] = o[y0 + y, x0 + x]
    return c, r


def png64(o, k=48):
    im = Image.fromarray(o, 'RGBA')
    rgb = Image.fromarray(o[..., :3], 'RGB').quantize(k, method=Image.MEDIANCUT, dither=Image.NONE)
    idx = np.asarray(rgb).astype(np.uint8) + 1; idx[o[..., 3] == 0] = 0
    pal = [0, 0, 0] + rgb.getpalette()[:3 * k]
    p = Image.fromarray(idx, 'P'); p.putpalette(pal); p.info['transparency'] = 0
    b = io.BytesIO(); p.save(b, 'PNG', optimize=True, transparency=0)
    q = np.asarray(p.convert('RGBA')).copy()
    return base64.b64encode(b.getvalue()).decode(), q, im


def build(name, pk, cache):
    blob = pk['b']
    if blob not in cache: cache[blob] = np.asarray(Image.open(T + blob + '.png').convert('RGB'))
    a = tile(cache[blob], pk['row'], pk['seed'], pk.get('rows', ROWS))
    if pk.get('box'): x0, y0, x1, y1 = pk['box']; a = a[y0:y1 + 1, x0:x1 + 1]
    o, bg = key(a, pk.get('dark')); o = despeckle(o)
    c, r = centre_crop(o, pk.get('kind', 'ring'), pk.get('maxr'))
    b64, q, _ = png64(c)
    return {'r': round(r, 1), 'png': b64}, q, bg


if __name__ == '__main__':
    cache, out, tiles = {}, {}, []
    for n, pk in PICKS.items():
        out[n], q, bg = build(n, pk, cache)
        print(n, q.shape[1], 'x', q.shape[0], 'r', out[n]['r'], 'bg', bg.astype(int).tolist(), len(out[n]['png']), 'b64')
        tiles.append(show(q, 3, bg=(22, 18, 28)))
    W = 12 + sum(t.width + 12 for t in tiles); H = max(t.height for t in tiles) + 24
    sh = Image.new('RGBA', (W, H), (22, 18, 28, 255)); x = 12
    for t in tiles: sh.alpha_composite(t, (x, 12)); x += t.width + 12
    sh.save(os.path.join(HERE, 'hd_fx.png'))
    if '--write' in sys.argv:
        import re
        s = open(SRC, encoding='utf-8').read()
        block = 'const FX_HD={\n' + ',\n'.join(" %s:{r:%s,png:'%s'}" % (k, v['r'], v['png']) for k, v in out.items()) + '};\n'
        if '// FX HD START' not in s:
            s = s.replace('// GEAR HD END\n', '// GEAR HD END\n// FX HD START\n// FX HD END\n', 1)
        s = re.sub(r'// FX HD START\n.*?// FX HD END\n', lambda m: '// FX HD START\n' + block + '// FX HD END\n', s, flags=re.S)
        open(SRC, 'w', encoding='utf-8').write(s); print('src.html updated', len(block), 'bytes')
