# Claude, 2026-12-06: Emberdeep companions. pix2px is what the game uses; art2px is the painted-art route (background removal on painted art is not reliable yet).
# Claude, 2026-12-06: SightForge pictures -> clean chibi pixel sprites (48-64 px), for Emberdeep's companions.
#  pix2px: SightForge pixel-mode picture (the model draws on an even grid): rebuild its grid, then halve it carefully.
#  art2px: SightForge painted art: flatten the shading into cel areas, shrink, and pick a small palette.
# Both: background off, ground shadow off, biggest figure kept, k-means palette in Lab, stray pixels cleaned,
# dark sel-out outline (each edge pixel's own colour, darkened and cooled) around the figure.
import numpy as np, cv2
from PIL import Image
from scipy import ndimage as nd
from sklearn.cluster import KMeans

def lab(rgb): return cv2.cvtColor(rgb.astype(np.uint8)[None] if rgb.ndim==2 else rgb.astype(np.uint8), cv2.COLOR_RGB2LAB).astype(np.float32)

def cut(rgb, tol=14, shadow=True):
    """alpha mask: the flat background (border colour) and connected near-background removed; biggest figure kept"""
    L = cv2.cvtColor(rgb, cv2.COLOR_RGB2LAB).astype(np.float32)
    border = np.concatenate([L[0], L[-1], L[:, 0], L[:, -1]]); bg = np.median(border, 0)
    # some pictures come with a frame: the colour a little way in counts as background too
    i = max(8, rgb.shape[0] // 20); ring = np.concatenate([L[i, i:-i], L[-i - 1, i:-i], L[i:-i, i], L[i:-i, -i - 1]]); bg2 = np.median(ring, 0)
    d = np.linalg.norm(L - bg, axis=-1); d2 = np.linalg.norm(L - bg2, axis=-1)
    if np.linalg.norm(bg - bg2) > tol: d = np.minimum(d, d2)
    bg = bg2 if np.linalg.norm(bg - bg2) > tol else bg
    near = d <= tol
    lbl, n = nd.label(near)
    edge = set(np.unique(np.concatenate([lbl[0], lbl[-1], lbl[:, 0], lbl[:, -1]]))) - {0}
    m = ~np.isin(lbl, list(edge))
    # soft gradient backgrounds (a lit halo behind the figure): grow from the border in small steps, so the fill follows
    # the gradient but stops at the figure's dark outline
    ff = np.zeros((rgb.shape[0] + 2, rgb.shape[1] + 2), np.uint8); img = rgb.copy()
    H0, W0 = rgb.shape[:2]
    inner = m[H0 // 12:-H0 // 12, W0 // 12:-W0 // 12]; ib = np.concatenate([inner[0], inner[-1], inner[:, 0], inner[:, -1]])
    for (yy, xx) in [(0, x) for x in range(0, W0, 12)] + [(H0 - 1, x) for x in range(0, W0, 12)] + [(y, 0) for y in range(0, H0, 12)] + [(y, W0 - 1) for y in range(0, H0, 12)]:
        if ff[yy + 1, xx + 1] == 0 and not m[yy, xx] is False:
            cv2.floodFill(img, ff, (xx, yy), (0, 0, 0), (3, 3, 3), (3, 3, 3), 4 | cv2.FLOODFILL_MASK_ONLY | (255 << 8))
    if ib.mean() > .25:   # only when the flat cut left a ring of background around the figure
        m &= ff[1:-1, 1:-1] == 0
    # background showing through gaps (between an arm and the body): close to the background colour, big enough
    hole = d <= tol * .7; hl, hn = nd.label(hole & m)
    if hn:
        hs = nd.sum(hole & m, hl, range(1, hn + 1)); big = [i + 1 for i, s in enumerate(hs) if s >= m.size * .0012]
        m &= ~np.isin(hl, big)
    if shadow:   # neutral greys darker than the background in the lowest 30% of the figure = the model's ground shadow
        ys = np.nonzero(m.any(1))[0]; y0 = ys.min() + int((ys.max() - ys.min()) * .7)
        # same tint as the background (grey on grey, brown on beige), only darker
        tint = np.abs(L[..., 1] - bg[1]) + np.abs(L[..., 2] - bg[2])
        sh = (tint < 12) & (L[..., 0] < bg[0] - 3) & (L[..., 0] > bg[0] - 120)
        sh[:y0] = False
        m &= ~sh
    m = nd.binary_opening(m, iterations=2)
    lbl, n = nd.label(m)
    if n > 1:
        sizes = nd.sum(m, lbl, range(1, n + 1)); big = sizes.max()
        keep = [i + 1 for i, s in enumerate(sizes) if s >= big * .04]
        m = np.isin(lbl, keep)
    return m

def crop(rgb, m, pad=0):
    ys, xs = np.nonzero(m); y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    return rgb[y0:y1, x0:x1], m[y0:y1, x0:x1]

def quant(rgb, m, k, seed=0):
    P = rgb[m].reshape(-1, 3)
    L = cv2.cvtColor(P[None].astype(np.uint8), cv2.COLOR_RGB2LAB)[0].astype(np.float32)
    k = min(k, len(np.unique(P, axis=0)))
    km = KMeans(k, n_init=4, random_state=seed).fit(L)
    cen = km.cluster_centers_.clip(0, 255).astype(np.uint8)
    pal = cv2.cvtColor(cen[None], cv2.COLOR_LAB2RGB)[0]
    idx = np.full(m.shape, -1, int); idx[m] = km.labels_
    return idx, pal

def clean(idx, passes=2):
    """a pixel unlike all 4 neighbours, whose neighbours mostly agree, takes their colour"""
    H, W = idx.shape
    for _ in range(passes):
        out = idx.copy()
        for y in range(H):
            for x in range(W):
                c = idx[y, x]
                if c < 0: continue
                nb = [idx[yy, xx] for yy, xx in ((y-1, x), (y+1, x), (y, x-1), (y, x+1)) if 0 <= yy < H and 0 <= xx < W]
                if c in nb: continue
                vals, cnt = np.unique(nb, return_counts=True)
                if cnt.max() >= 3 and vals[cnt.argmax()] >= 0: out[y, x] = vals[cnt.argmax()]
                elif all(v < 0 for v in nb) or (nb.count(-1) >= 3): out[y, x] = -1
        idx = out
    return idx

def render(idx, pal):
    a = np.zeros(idx.shape + (4,), np.uint8); m = idx >= 0
    a[m, :3] = pal[idx[m]]; a[m, 3] = 255; return a

def selout(a, k=.42):
    """1 px outline outside the figure: the neighbouring figure colour, darkened and pushed toward blue-purple"""
    H, W = a.shape[:2]; o = np.zeros((H + 2, W + 2, 4), np.uint8); o[1:-1, 1:-1] = a
    A = o[..., 3] > 0; ring = (~A) & nd.binary_dilation(A, structure=np.ones((3, 3)) if False else None)
    out = o.copy()
    for y, x in zip(*np.nonzero(ring)):
        cs = [o[yy, xx, :3].astype(float) for yy, xx in ((y-1, x), (y+1, x), (y, x-1), (y, x+1)) if 0 <= yy < H+2 and 0 <= xx < W+2 and A[yy, xx]]
        if not cs: continue
        c = np.mean(cs, 0) * k + np.array([10, 6, 22]) * (1 - k) * .9
        out[y, x, :3] = np.minimum(c, 70); out[y, x, 3] = 255
    return out

def pix2px(rgb, height, k=30, cell=None):
    m = cut(rgb)
    rgb, m = crop(rgb, m)
    # target: figure `height` px tall; sample each target cell by the mode of its block (keeps crisp pixel colours)
    s = rgb.shape[0] / height
    H, W = height, max(1, int(round(rgb.shape[1] / s)))
    small = np.zeros((H, W, 3), np.uint8); am = np.zeros((H, W), bool)
    for y in range(H):
        for x in range(W):
            y0, y1 = int(y * s), max(int(y * s) + 1, int((y + 1) * s)); x0, x1 = int(x * s), max(int(x * s) + 1, int((x + 1) * s))
            blk = rgb[y0:y1, x0:x1].reshape(-1, 3); bm = m[y0:y1, x0:x1].reshape(-1)
            if bm.mean() < .5: continue
            px = blk[bm]; q = (px // 8).astype(int); key = q[:, 0] * 1024 + q[:, 1] * 32 + q[:, 2]
            v, c = np.unique(key, return_counts=True); best = v[c.argmax()]
            small[y, x] = px[key == best].mean(0); am[y, x] = True
    idx, pal = quant(small, am, k)
    idx = clean(idx)
    lb, n = nd.label(idx >= 0, structure=np.ones((3, 3)))   # crumbs left beside the figure
    for i in range(1, n + 1):
        if (lb == i).sum() < max(4, height // 10): idx[lb == i] = -1
    ys, xs = np.nonzero(idx >= 0); idx = idx[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    return selout(render(idx, pal))

def art2px(rgb, height, k=28, sat=1.15):
    m = cut(rgb, tol=10, shadow=True)
    rgb, m = crop(rgb, m)
    # flatten shading into cel areas at a working size about 6x the target
    wh = height * 6; sc = wh / rgb.shape[0]
    work = cv2.resize(rgb, (max(1, int(rgb.shape[1] * sc)), wh), interpolation=cv2.INTER_AREA)
    wm = cv2.resize(m.astype(np.uint8) * 255, (work.shape[1], wh), interpolation=cv2.INTER_AREA) > 127
    work[~wm] = work[wm].mean(0).astype(np.uint8)
    for _ in range(2): work = cv2.bilateralFilter(work, 9, 40, 9)
    work = cv2.pyrMeanShiftFiltering(work, 6, 22)
    hsv = cv2.cvtColor(work, cv2.COLOR_RGB2HSV).astype(np.float32); hsv[..., 1] = np.clip(hsv[..., 1] * sat, 0, 255)
    work = cv2.cvtColor(hsv.astype(np.uint8), cv2.COLOR_HSV2RGB)
    W = max(1, int(round(work.shape[1] / 6)))
    small = cv2.resize(work, (W, height), interpolation=cv2.INTER_AREA)
    am = cv2.resize(wm.astype(np.float32), (W, height), interpolation=cv2.INTER_AREA) > .5
    idx, pal = quant(small, am, k)
    idx = clean(idx)
    return selout(render(idx, pal))

def show(a, k, bg=(40, 34, 48)):
    im = Image.fromarray(a, 'RGBA'); b = Image.new('RGBA', im.size, bg + (255,)); b.alpha_composite(im)
    return b.resize((im.width * k, im.height * k), Image.NEAREST)
