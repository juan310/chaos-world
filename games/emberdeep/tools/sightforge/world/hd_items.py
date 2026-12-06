# Claude, 2026-12-06: HD pets and item icons, at the same pixel density as the HD hero and monsters (twice the old
# one). Source: the batch-2 picks (runs\20261205_220107_b2), packed at 256 px into one atlas on the studio PC by
# pack_b2hd.py. Weapons are turned 45 degrees (blade up and right, as before) before they are shrunk.
# Writes PET_HD and ICON_HD into ../../../src.html and hd_items.png here.
import json, os, re, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, '..', 'companions'))
from px import cut, crop, quant, clean, render, selout, show  # noqa: E402
from world_assets import T, lift  # noqa: E402
from hd_assets import enc, fit255  # noqa: E402
SRC = os.path.join(HERE, '..', '..', '..', 'src.html')
ATLAS = '1796586692447-3fvmgc'
ORDER = ('dfire dice dthunder dwind dwater phoenix gloam hound wisp moth toad pup fox beetle batling cat golem sword axe '
         'dagger mace jerkin mail plate tin brass crystal emberblade gravecleaver wardenshroud cowardsmail marenslamp '
         'gloamheart lamphook lamplantern').split()
PETS = {'dfire': 32, 'dice': 32, 'dthunder': 32, 'dwind': 32, 'dwater': 32, 'phoenix': 30, 'gloam': 30, 'hound': 28,
        'wisp': 28, 'moth': 22, 'toad': 22, 'pup': 24, 'fox': 26, 'beetle': 24, 'batling': 20, 'cat': 26, 'golem': 30}
LIFT = {'cat': 1.35, 'gloam': 1.25, 'batling': 1.15, 'hound': 1.05}
FLIPV = {'sword'}   # its picture has the tip at the bottom
WEAPONS = {'sword', 'axe', 'dagger', 'mace', 'emberblade', 'gravecleaver', 'lamphook'}
ICON_H = 30


def shrink(a, height, k, sat=1.08):
    """RGBA (premultiplied box shrink) -> pixel sprite with k colours and a selective outline."""
    s = a.shape[0] / height
    W = max(1, int(round(a.shape[1] / s)))
    pm = a.astype(float); pm[..., :3] *= pm[..., 3:4] / 255
    small = np.asarray(Image.fromarray(pm.astype(np.uint8), 'RGBA').resize((W, height), Image.BOX)).astype(float)
    al = small[..., 3]; am = al > 110
    col = np.where(al[..., None] > 0, small[..., :3] * 255 / np.maximum(al[..., None], 1), 0)
    g = col.mean(2, keepdims=True); col = np.clip(g + (col - g) * sat, 0, 255).astype(np.uint8)
    idx, pal = quant(col, am, k)
    idx = clean(idx, passes=1)
    lb, n = nd.label(idx >= 0, structure=np.ones((3, 3)))
    for i in range(1, n + 1):
        if (lb == i).sum() < max(3, height // 10): idx[lb == i] = -1
    ys, xs = np.nonzero(idx >= 0); idx = idx[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    return selout(render(idx, pal))


def figure(rgb, rot=0):
    m = cut(rgb)
    rgb, m = crop(rgb, m)
    a = np.dstack([rgb, (m * 255).astype(np.uint8)])
    if rot:
        pm = a.astype(float); pm[..., :3] *= pm[..., 3:4] / 255
        big = Image.fromarray(pm.astype(np.uint8), 'RGBA').resize((a.shape[1] * 2, a.shape[0] * 2), Image.BICUBIC)
        r = np.asarray(big.rotate(rot, Image.BICUBIC, expand=True)).astype(float)
        al = r[..., 3]; r[..., :3] = np.where(al[..., None] > 0, r[..., :3] * 255 / np.maximum(al[..., None], 1), 0)
        r[..., 3] = np.where(al > 100, 255, 0)
        ys, xs = np.nonzero(r[..., 3]); a = np.clip(r[ys.min():ys.max() + 1, xs.min():xs.max() + 1], 0, 255).astype(np.uint8)
    return a


if __name__ == '__main__':
    at = np.asarray(Image.open(T + ATLAS + '.png').convert('RGB'))
    pets, icons, tiles = {}, {}, []
    for i, name in enumerate(ORDER):
        rgb = at[(i // 6) * 256:(i // 6) * 256 + 256, (i % 6) * 256:(i % 6) * 256 + 256]
        weapon = name in WEAPONS
        if name in FLIPV: rgb = rgb[::-1].copy()
        a = figure(rgb, -45 if weapon else 0)
        if name in PETS:
            out = shrink(a, PETS[name], 90)
        elif weapon:
            # size by the longer side so a diagonal weapon fills the 32 px icon box
            h = int(round(30 * a.shape[0] / max(a.shape[:2])))
            out = shrink(a, h, 60)
        else:
            # fit the longer side in the icon box
            out = shrink(a, int(round(ICON_H * a.shape[0] / max(a.shape[:2]))), 80)
        if name in LIFT: out = lift(out, LIFT[name])
        out = fit255(out)
        o, cols = enc(out)
        (pets if name in PETS else icons)[name] = o
        tiles.append(show(out, 4))
        print(name, o['w'], 'x', o['h'], len(cols), 'colours')
    W = 12 + sum(t.width + 10 for t in tiles[:17]); W2 = 12 + sum(t.width + 10 for t in tiles[17:])
    H1 = max(t.height for t in tiles[:17]); H2 = max(t.height for t in tiles[17:])
    sh = Image.new('RGBA', (max(W, W2), H1 + H2 + 36), (20, 16, 24, 255)); x = 12
    for t in tiles[:17]: sh.alpha_composite(t, (x, 12)); x += t.width + 10
    x = 12
    for t in tiles[17:]: sh.alpha_composite(t, (x, 24 + H1)); x += t.width + 10
    sh.save(os.path.join(HERE, 'hd_items.png'))
    js = lambda d: '{\n' + ',\n'.join(' %s:%s' % (k, json.dumps(v, separators=(',', ':'))) for k, v in d.items()) + '}'
    block = 'const PET_HD=' + js(pets) + ';\nconst ICON_HD=' + js(icons) + ';\n'
    s = open(SRC, encoding='utf-8').read()
    if '// ITEMS HD START' not in s:
        s = s.replace('// WORLD HD END\n', '// WORLD HD END\n// ITEMS HD START\n// ITEMS HD END\n', 1)
    s = re.sub(r'// ITEMS HD START\n.*?// ITEMS HD END\n', lambda m: '// ITEMS HD START\n' + block + '// ITEMS HD END\n', s, flags=re.S)
    open(SRC, 'w', encoding='utf-8').write(s); print('src.html updated', len(block), 'bytes')
