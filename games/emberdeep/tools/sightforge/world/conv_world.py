# Claude, 2026-12-06: shrinks picked SightForge pictures to in-dungeon size, two ways, for a side-by-side look:
#   mode: each target pixel takes the most common colour of its block (crisp, may drop tiny details)
#   area: box average then k colours (keeps eyes and small marks, a little softer)
# usage: conv_world.py name=blob.png:height[:k][:x0,y0,x1,y1] ...   (optional crop box in the 1024 picture)
import sys, os, numpy as np
from PIL import Image
from scipy import ndimage as nd
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'companions'))
from px import cut, crop, quant, clean, render, selout, pix2px, show
T = '/root/.claude/projects/-home-user-chaos-world/bd8c97f1-512b-543f-ae9a-7ac55b67d243/tool-results/'
OUT = 'world_out'   # in the folder it is run from


def area2px(rgb, height, k=24, sat=1.08):
    m = cut(rgb)
    rgb, m = crop(rgb, m)
    s = rgb.shape[0] / height
    W = max(1, int(round(rgb.shape[1] / s)))
    a = np.dstack([rgb, (m * 255).astype(np.uint8)])
    im = Image.fromarray(a, 'RGBA')
    # premultiplied box shrink so the background never bleeds into the edge colours
    pm = np.asarray(im).astype(float); pm[..., :3] *= pm[..., 3:4] / 255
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


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    tiles = []
    for arg in sys.argv[1:]:
        name, spec = arg.split('=')
        parts = spec.split(':'); f, h = parts[0], int(parts[1]); k = int(parts[2]) if len(parts) > 2 and parts[2] else 24
        rgb = np.asarray(Image.open(T + f).convert('RGB'))
        if len(parts) > 3:
            x0, y0, x1, y1 = map(int, parts[3].split(',')); rgb = rgb[y0:y1, x0:x1]
        a = pix2px(rgb, h, k=k); b = area2px(rgb, h, k=k)
        Image.fromarray(a, 'RGBA').save('%s/%s_mode.png' % (OUT, name)); Image.fromarray(b, 'RGBA').save('%s/%s_area.png' % (OUT, name))
        tiles.append((show(a, 4), show(b, 4)))
        print(name, a.shape[:2], b.shape[:2])
    W = sum(max(a.width, b.width) + 12 for a, b in tiles) + 12; H = max(a.height + b.height for a, b in tiles) + 36
    sh = Image.new('RGBA', (W, H), (20, 16, 24, 255)); x = 12
    for a, b in tiles:
        sh.alpha_composite(a, (x, 12)); sh.alpha_composite(b, (x, 24 + a.height)); x += max(a.width, b.width) + 12
    sh.save('%s/sheet.png' % OUT); print(sh.size)
