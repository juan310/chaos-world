# Claude, 2026-12-06: HD tiles from SightForge textures (run 20261206_115106_tiles: floor_cave, floor_flag, floor_cobble,
# wall_brick, seeds 11/22/33/44, packed at 512 px by pack_tiles.py on the studio PC). Each picture is exact pixel art on an
# 8 px grid, so it shrinks cleanly to 128x128 art pixels. Four seeds of one subject are stitched 2x2 along low-contrast
# cuts (image quilting) into one 240x240 piece that repeats without seams, then kept as 16 shades of grey: the game
# colours them per zone. Writes TILE_HD into ../../../src.html and hd_tiles.png here.
import base64, json, os, re, sys
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from world_assets import T  # noqa: E402
SRC = os.path.join(HERE, '..', '..', '..', 'src.html')
ATLAS = '1796586823848-8guba4'
ROWS = {'cave': 0, 'flag': 1, 'cobble': 2, 'wall': 3}
OV = 8          # overlap, in art pixels, where two pictures are cut together
LEVELS = 16


def native(t):
    """512 px picture on a 4 px grid -> 128x128 art pixels (grid phase found from the edges)."""
    gx = np.abs(np.diff(t, axis=1)).mean((0, 2)); gy = np.abs(np.diff(t, axis=0)).mean((1, 2))
    px = int(np.argmax([gx[p::4].sum() for p in range(4)])) + 1; py = int(np.argmax([gy[p::4].sum() for p in range(4)])) + 1
    px %= 4; py %= 4
    a = np.roll(np.roll(t, -py, 0), -px, 1)          # wraps a sliver; the stitching hides it
    return a.reshape(128, 4, 128, 4, 3).mean((1, 3))


def lum(a):
    L = a[..., 0] * .3 + a[..., 1] * .59 + a[..., 2] * .11
    return (L - L.mean()) / L.std() * 40 + 128     # same brightness and contrast for every seed


def seam(cost):
    """min-cost top-to-bottom path through cost (h x w); returns the cut column per row."""
    h, w = cost.shape; M = cost.copy(); back = np.zeros((h, w), int)
    for i in range(1, h):
        for j in range(w):
            lo, hi = max(0, j - 1), min(w, j + 2); k = lo + int(np.argmin(M[i - 1, lo:hi]))
            M[i, j] += M[i - 1, k]; back[i, j] = k
    path = np.zeros(h, int); path[-1] = int(np.argmin(M[-1]))
    for i in range(h - 1, 0, -1): path[i - 1] = back[i, path[i]]
    return path


def join_ring(X, Y):
    """X then Y side by side, repeating: width 2*(w-OV). Cuts follow the lowest-difference paths."""
    h, w = X.shape; P = 2 * (w - OV)
    out = np.zeros((h, P))
    out[:, :w] = X
    # Y starts at w-OV and its last OV columns wrap round onto the start
    for i in range(h):
        for j in range(w):
            out[i, (w - OV + j) % P] = Y[i, j] if j >= OV and j < w - OV else out[i, (w - OV + j) % P]
    c1 = seam((X[:, w - OV:] - Y[:, :OV]) ** 2)      # X | Y
    c2 = seam((Y[:, w - OV:] - X[:, :OV]) ** 2)      # Y | X (wrap)
    for i in range(h):
        for j in range(OV):
            out[i, w - OV + j] = X[i, w - OV + j] if j < c1[i] else Y[i, j]
            out[i, j] = Y[i, w - OV + j] if j < c2[i] else X[i, j]
    return out


def shades(L):
    lo, hi = np.percentile(L, 1.5), np.percentile(L, 98.5)
    return np.clip(np.round((L - lo) / (hi - lo) * (LEVELS - 1)), 0, LEVELS - 1).astype(np.uint8)


def pack(q):
    f = q.reshape(-1)
    if len(f) % 2: f = np.append(f, 0)
    return base64.b64encode((f[0::2] << 4 | f[1::2]).astype(np.uint8).tobytes()).decode()


if __name__ == '__main__':
    at = np.asarray(Image.open(T + ATLAS + '.png').convert('RGB')).astype(float)
    out, sheets = {}, []
    for name, r in ROWS.items():
        L = [lum(native(at[r * 512:(r + 1) * 512, c * 512:(c + 1) * 512])) for c in range(4)]
        if name == 'wall':
            # walls only need a strip: two seeds side by side, 240 wide x 128 tall
            tex = join_ring(L[0], L[1])
        else:
            top, bot = join_ring(L[0], L[1]), join_ring(L[2], L[3])
            tex = join_ring(top.T, bot.T).T
        q = shades(tex)
        o = {'w': int(q.shape[1]), 'h': int(q.shape[0]), 'd': pack(q)}
        if name == 'wall':
            # rows that are mostly mortar: a wall face strip starts there so the bricks sit right
            rm = q.mean(1); o['rows'] = [int(i) for i in range(1, q.shape[0] - 24) if rm[i] < rm[i - 1] - .8 and rm[i] < np.percentile(rm, 30)]
        out[name] = o
        im = Image.fromarray((q * 17).astype(np.uint8), 'L')
        tiled = Image.new('L', (im.width * 2, im.height * 2))
        for dx in (0, 1):
            for dy in (0, 1): tiled.paste(im, (dx * im.width, dy * im.height))
        sheets.append(tiled.resize((tiled.width * 2, tiled.height * 2), Image.NEAREST))
        print(name, q.shape, len(o['d']), 'bytes', 'rows' in o and len(o['rows']))
    W = sum(s.width + 16 for s in sheets); H = max(s.height for s in sheets)
    sh = Image.new('L', (W, H), 20); x = 0
    for s in sheets: sh.paste(s, (x, 0)); x += s.width + 16
    sh.save(os.path.join(HERE, 'hd_tiles.png'))
    block = 'const TILE_HD=' + json.dumps(out, separators=(',', ':')) + ';\n'
    s = open(SRC, encoding='utf-8').read()
    if '// TILES HD START' not in s:
        s = s.replace('// ITEMS HD END\n', '// ITEMS HD END\n// TILES HD START\n// TILES HD END\n', 1)
    s = re.sub(r'// TILES HD START\n.*?// TILES HD END\n', lambda m: '// TILES HD START\n' + block + '// TILES HD END\n', s, flags=re.S)
    open(SRC, 'w', encoding='utf-8').write(s); print('src.html updated', len(block), 'bytes')
