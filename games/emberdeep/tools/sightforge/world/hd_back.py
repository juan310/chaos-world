# Claude, 2026-12-06: the hero's back view, built from the front view (Sir: "the back on the player character looks off").
# The SightForge back picture had another pose (a cape corner flaring out like an arm, a short cape, a different
# outline), so the hero changed shape when turning round. This keeps the front view's outline exactly and paints it
# as seen from behind: the back of the hood with a seam, the hood falling onto a short capelet, the long cloak with
# folds down to the knees, and the boots below. Every cloak pixel gets a shade mark 0-9 (light to dark), so the game
# dyes it like the front. Run after hd_assets.py (which writes the old back view); then run hd_gear.py.
# Writes hero_up into WORLD_HD in ../../../src.html and hd_back.png here.
import base64, json, os, re, sys
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, '..', 'companions'))
from px import show  # noqa: E402
import hd_gear  # noqa: E402
SRC = os.path.join(HERE, '..', '..', '..', 'src.html')
EDGE = (16, 24, 32)        # outline: the game turns near-black into a dark shade of what it borders


def h(x, y):
    v = (x * 374761393 + y * 668265263) & 0xffffffff
    v = ((v ^ (v >> 13)) * 1274126177) & 0xffffffff
    return ((v ^ (v >> 16)) & 0xffffffff) / 4294967296


def build(o):
    w, hh = o['w'], o['h']
    idx = np.frombuffer(base64.b64decode(o['d']), np.uint8).reshape(hh, w)
    pal = o['p'].split(',')
    _, lab = hd_gear.hero_mat('down', o)
    mask = idx > 0
    cx = (w - 1) / 2
    ys, xs = np.nonzero(mask)
    # boots: the front's boot pixels and the dark pixels around them, below the knee
    boot = np.zeros_like(mask)
    for y in range(44, hh):
        for x in range(w):
            if not mask[y, x]: continue
            if lab[y, x] == 'B': boot[y, x] = True
    # dark outline pixels touching a boot pixel count as boot too
    b2 = boot.copy()
    for y in range(44, hh):
        for x in range(w):
            if mask[y, x] and not boot[y, x]:
                p = pal[idx[y, x] - 1]; L = sum(int(p[k:k + 2], 16) for k in (0, 2, 4)) / 3
                if L < 40 and any(0 <= x + a < w and 0 <= y + b < hh and boot[y + b, x + a] for a, b in ((0, 1), (0, -1), (1, 0), (-1, 0))):
                    b2[y, x] = True
    boot = b2
    bootcol = boot.any(0)
    out = np.zeros((hh, w, 3), np.uint8); marks = np.full((hh, w), -1, int); alpha = np.zeros((hh, w), bool)
    for x in range(w):
        col = np.nonzero(mask[:, x])[0]
        if not len(col): continue
        top, bot = col.min(), col.max()
        hem = 46 if bootcol[x] else bot
        for y in range(top, bot + 1):
            if not mask[y, x]: continue
            if boot[y, x] and y > hem:
                p = pal[idx[y, x] - 1]; out[y, x] = [int(p[k:k + 2], 16) for k in (0, 2, 4)]; alpha[y, x] = True; continue
            if y > hem: continue
            alpha[y, x] = True
            u = (x - cx) / (w / 2)
            hood_b = 25 + 2.6 * max(0, 1 - ((x - cx) / 8) ** 2)
            cape_h = 34 + 1.6 * max(0, 1 - ((x - cx) / 13) ** 2) + .7 * np.sin(x * .9)
            if y < hood_b:                                     # back of the hood, lit from the upper left
                s = 1.2 + 3.6 * y / 26 + 3.6 * ((x - cx + 3) / 11) ** 2
                if 3 < y < hood_b - 2:
                    if x == int(cx): s += 2.2                  # seam down the middle
                    elif x == int(cx) + 1: s -= 1.0
                if y >= hood_b - 1.2: s -= 1.2                 # its rim catches the light
            elif y < cape_h:                                   # short capelet over the shoulders
                s = 3.0 + 2.6 * (y - 25) / 10 + 3.2 * ((x - cx + 2) / 13) ** 2
                if y < hood_b + 1.4: s += 3.2                  # deep shadow under the hood
                if y >= cape_h - 1.2: s -= 1.4                 # its hem
            else:                                              # the long cloak with folds
                k = (y - cape_h) / max(1, hem - cape_h)
                s = 4.0 + 2.2 * k + 2.8 * u * u - 2.1 * np.cos((x - cx) * 2 * np.pi / 7) * (.4 + .6 * k)
                if y < cape_h + 1.4: s += 3.0                  # under the capelet
                if y >= hem - .5: s += 1.8                     # hem
            s += 1.1 + (h(x, y) - .5) * .55                    # as dark as the front cloak on average
            marks[y, x] = int(np.clip(round(s), 0, 9))
    # outline: cloak pixels on the outside edge
    for y in range(hh):
        for x in range(w):
            if alpha[y, x] and marks[y, x] >= 0:
                if any(not (0 <= x + a < w and 0 <= y + b < hh) or not alpha[y + b, x + a] for a, b in ((0, 1), (0, -1), (1, 0), (-1, 0))):
                    marks[y, x] = -2
    # encode: cloak shades 0-9 as marked palette entries, then the outline and boot colours
    cols, ent, cm = {}, [], []
    idx2 = np.zeros((hh, w), np.uint8)
    for y in range(hh):
        for x in range(w):
            if not alpha[y, x]: continue
            m = marks[y, x]
            if m >= 0: key = ('m', m)
            elif m == -2: key = ('e',)
            else: key = ('c',) + tuple(int(v) for v in out[y, x])
            if key not in cols:
                cols[key] = len(cols) + 1
                if key[0] == 'm':
                    g = 200 - 16 * key[1]; ent.append('%02x%02x%02x' % (g // 3, g, g * 9 // 10)); cm.append(str(key[1]))
                elif key[0] == 'e': ent.append('%02x%02x%02x' % EDGE); cm.append('-')
                else: ent.append('%02x%02x%02x' % key[1:]); cm.append('-')
            idx2[y, x] = cols[key]
    return {'w': w, 'h': hh, 'p': ','.join(ent), 'd': base64.b64encode(idx2.tobytes()).decode(), 'c': ''.join(cm)}


def preview(o, cl=('#5fb3a0', '#2f6f6a', '#1f4f4e', '#143536')):
    w, hh = o['w'], o['h']; idx = np.frombuffer(base64.b64decode(o['d']), np.uint8).reshape(hh, w)
    pal = o['p'].split(','); c = o.get('c', '')
    def ramp(t):
        f = t * 3; i = min(2, int(f)); u = f - i
        a = [int(cl[i][k:k + 2], 16) for k in (1, 3, 5)]; b = [int(cl[i + 1][k:k + 2], 16) for k in (1, 3, 5)]
        return [round(a[j] * (1 - u) + b[j] * u) for j in range(3)]
    im = np.zeros((hh, w, 4), np.uint8)
    for y in range(hh):
        for x in range(w):
            v = idx[y, x]
            if not v: continue
            p = pal[v - 1]
            rgb = ramp(int(c[v - 1]) / 9) if v - 1 < len(c) and c[v - 1] != '-' else [int(p[k:k + 2], 16) for k in (0, 2, 4)]
            im[y, x] = rgb + [255]
    return im


if __name__ == '__main__':
    s = open(SRC, encoding='utf-8').read()
    blk = s[s.index('const WORLD_HD={'):s.index('// WORLD HD END')]
    front = json.loads(re.search(r'\n hero_down:(\{.*?\})(,\n|\})', blk).group(1))
    back = build(front)
    print('back', back['w'], 'x', back['h'], len(back['p'].split(',')), 'colours')
    a, b = preview(front), preview(back)
    sh = Image.new('RGBA', (a.shape[1] * 16 + 40, a.shape[0] * 8 + 20), (58, 53, 66, 255))
    sh.alpha_composite(show(a, 8), (10, 10)); sh.alpha_composite(show(b, 8), (a.shape[1] * 8 + 30, 10))
    sh.save(os.path.join(HERE, 'hd_back.png'))
    line = ' hero_up:' + json.dumps(back, separators=(',', ':'))
    m = re.search(r'\n hero_up:\{.*?\}(?=,\n|\})', s[s.index('const WORLD_HD={'):])
    start = s.index('const WORLD_HD={') + m.start() + 1; end = s.index('const WORLD_HD={') + m.end()
    s = s[:start] + line[0:] + s[end:]
    open(SRC, 'w', encoding='utf-8').write(s); print('src.html updated')
