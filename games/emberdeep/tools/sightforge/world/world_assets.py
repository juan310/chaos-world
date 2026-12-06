# Claude, 2026-12-06: picks -> in-dungeon sprites -> WORLD_ROWS in src.html. Run from this folder:
#   python3 world_assets.py            (writes the PNGs here, world_sheet.png, and the WORLD ART block in ../../../src.html)
import colorsys, json, os, re, sys
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from conv_world import area2px, pix2px, show  # noqa: E402
T = '/root/.claude/projects/-home-user-chaos-world/bd8c97f1-512b-543f-ae9a-7ac55b67d243/tool-results/mcp-Desktop_commander-blob-'
SRC = os.path.join(HERE, '..', '..', '..', 'src.html')
# name: (SightForge run/seed, blob, height, colours, method, crop box in the 1024 picture or None, brightness lift)
PICKS = {
    'hero_down': ('230359 hero_front s44', '1796540884923-mfmjel', 24, 24, 'area', None, 1.0),
    'hero_up': ('230849 hero_back2 s88', '1796541096982-5lvnoz', 24, 22, 'area', (100, 100, 605, 1000), 1.0),
    'hero_side': ('230849 hero_side2 s66', '1796541097561-56bq15', 24, 22, 'area', (120, 280, 458, 920), 1.0),
    'rat': ('230359 rat s44', '1796540885029-9c8ryk', 17, 20, 'area', None, 1.12),
    'bat': ('230359 bat s33', '1796540886471-l0u48w', 17, 20, 'area', None, 1.0),
    'skel': ('230359 skel s44', '1796540887917-v97wbf', 24, 22, 'mode', None, 1.0),
    'shade': ('230359 shade s33', '1796540952302-7d4yhy', 24, 22, 'area', None, 1.0),
    'R': ('230359 gnasher s33', '1796540953293-4672ka', 20, 22, 'area', None, 1.2),
    'K': ('230359 knight s33', '1796540954839-dzzc79', 26, 24, 'area', None, 1.1),
    'Z': ('230359 mourner s33', '1796540955764-6t7rxk', 26, 22, 'area', None, 1.0),
    'W': ('20261206_112950 warden s44', '1796585507985-3az6mw', 58, 30, 'area', None, 1.08),
    'pip': ('companions 223810 pip s33', '1796539433408-25s9ln', 24, 24, 'area', None, 1.05),
}
AL = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'


def lift(c, k):
    out = c.copy()
    for y, x in zip(*np.nonzero(c[..., 3])):
        r, g, b = c[y, x, :3] / 255; h, s, v = colorsys.rgb_to_hsv(r, g, b)
        if v < .2: continue
        r, g, b = colorsys.hsv_to_rgb(h, s, min(1, v * k + .03)); out[y, x, :3] = [round(r * 255), round(g * 255), round(b * 255)]
    return out


def fewer_colours(a, most=60):
    """the outline ring gets one colour per pixel; round the dark ones until the sprite fits the 62-letter palette"""
    a = a.copy(); step = 4
    while len(np.unique(a[a[..., 3] > 0][:, :3], axis=0)) > most and step < 64:
        dark = (a[..., 3] > 0) & (a[..., :3].max(2) <= 72)
        a[dark, :3] = (a[dark, :3] // step) * step + step // 2; step += 4
    return a


def enc(c):
    cols, rows = [], []
    for row in c:
        s = ''
        for p in row:
            if p[3] < 128: s += '.'; continue
            hx = '#%02x%02x%02x' % tuple(p[:3])
            if hx not in cols: cols.append(hx)
            s += AL[cols.index(hx)]
        rows.append(s)
    assert len(cols) <= len(AL), len(cols)
    return {'p': ','.join(cols), 'r': rows}


def cloak_bands(o):
    """palette entries of the green cloak -> band 0 (light) .. 3 (dark); everything else '-'"""
    cols = o['p'].split(','); cnt = {AL[i]: 0 for i in range(len(cols))}
    for r in o['r']:
        for ch in r:
            if ch != '.': cnt[ch] += 1
    cand = []
    for i, hx in enumerate(cols):
        r, g, b = (int(hx[j:j + 2], 16) / 255 for j in (1, 3, 5)); h, l, s = colorsys.rgb_to_hls(r, g, b)
        if 75 <= h * 360 <= 200 and s >= .08 and .03 <= l <= .7 and cnt[AL[i]] >= 3: cand.append((l, i))
    cand.sort(reverse=True); band = ['-'] * len(cols)
    for n, (l, i) in enumerate(cand): band[i] = str(min(3, n * 4 // max(1, len(cand))))
    return ''.join(band)


def dark_eyes(a):
    """the hero's teal eyes sit on skin and would take the cloak colour; make them dark so the face reads at 24 px"""
    out = a.copy(); H, W = a.shape[:2]
    def hls(p): return colorsys.rgb_to_hls(*(p[:3] / 255))
    def skin(p):
        h, l, s = hls(p); return p[3] > 0 and (h * 360 < 45 or h * 360 > 340) and l > .5
    for y in range(H):
        for x in range(W):
            if a[y, x, 3] == 0: continue
            h, l, s = hls(a[y, x])
            if not (120 <= h * 360 <= 210 and s > .12): continue
            n = sum(skin(a[yy, xx]) for yy in range(max(0, y - 1), min(H, y + 2)) for xx in range(max(0, x - 1), min(W, x + 2)) if (yy, xx) != (y, x))
            if n >= 2: out[y, x, :3] = (36, 24, 34)
    return out


if __name__ == '__main__':
    rows, tiles = {}, []
    for name, (src, blob, h, k, meth, box, lk) in PICKS.items():
        rgb = np.asarray(Image.open(T + blob + '.png').convert('RGB'))
        if box: rgb = rgb[box[1]:box[3], box[0]:box[2]]
        a = (area2px if meth == 'area' else pix2px)(rgb, h, k=k)
        if lk != 1.0: a = lift(a, lk)
        if name == 'hero_down': a = dark_eyes(a)
        a = fewer_colours(a)
        Image.fromarray(a, 'RGBA').save(os.path.join(HERE, name + '.png'))
        o = enc(a)
        if name.startswith('hero_'): o['c'] = cloak_bands(o)
        rows[name] = o; tiles.append(show(a, 4))
        print(name, a.shape[1], 'x', a.shape[0], len(o['p'].split(',')), 'colours', o.get('c', ''))
    W = sum(t.width + 12 for t in tiles) + 12; H = max(t.height for t in tiles) + 24
    sh = Image.new('RGBA', (W, H), (20, 16, 24, 255)); x = 12
    for t in tiles: sh.alpha_composite(t, (x, 12)); x += t.width + 12
    sh.save(os.path.join(HERE, 'world_sheet.png'))
    block = 'const WORLD_ROWS={\n' + ',\n'.join(' %s:%s' % (k, json.dumps(v, separators=(',', ':'))) for k, v in rows.items()) + '};\n'
    s = open(SRC, encoding='utf-8').read()
    s2 = re.sub(r'// WORLD ART START\n.*?// WORLD ART END\n', lambda m: '// WORLD ART START\n' + block + '// WORLD ART END\n', s, flags=re.S)
    assert s2 != s or block in s, 'markers not found'
    open(SRC, 'w', encoding='utf-8').write(s2); print('src.html updated', len(block), 'bytes')
