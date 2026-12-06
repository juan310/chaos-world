# Emberdeep: builds the one dungeon as text rows, checks every room can be reached, writes map.txt and map.png.
# Areas carve with a zone id; a cave "erosion" pass roughens edges but never joins two different zones, so the
# locked gate and the boss gate are the only ways in.
import random, sys, os
from collections import deque

W, H = 64, 44
rng = random.Random(1717)
grid = [['#'] * W for _ in range(H)]
zone = [[-1] * W for _ in range(H)]


def carve(x, y, z):
    if 1 <= x < W - 1 and 1 <= y < H - 1 and grid[y][x] == '#':
        grid[y][x] = '.'
        zone[y][x] = z


def ellipse(cx, cy, rx, ry, z):
    for y in range(cy - ry, cy + ry + 1):
        for x in range(cx - rx, cx + rx + 1):
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0:
                carve(x, y, z)


def rect(x0, y0, x1, y1, z):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            carve(x, y, z)


def corridor(points, width, z):
    lo, hi = width // 2, (width - 1) // 2
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        if y0 == y1:
            for x in range(min(x0, x1), max(x0, x1) + 1):
                for d in range(-lo, hi + 1):
                    carve(x, y0 + d, z)
        else:
            for y in range(min(y0, y1), max(y0, y1) + 1):
                for d in range(-lo, hi + 1):
                    carve(x0 + d, y, z)


# zones: 0 entrance, 2 rat den, 4 grotto, 6 crypt, 9 lightless hall, 11 antechamber, 13 arena; odd = corridors
ellipse(9, 36, 7, 5, 0)
ellipse(29, 35, 6, 5, 2)
ellipse(9, 14, 7, 6, 4)
rect(22, 11, 36, 21, 6)
ellipse(51, 12, 8, 8, 9)
ellipse(55, 7, 4, 3, 9)
rect(43, 33, 48, 39, 11)
ellipse(56, 34, 6, 7, 13)
carve(50, 36, 13); carve(51, 36, 13)
corridor([(15, 36), (24, 36)], 3, 1)
corridor([(8, 31), (8, 26), (9, 26), (9, 20)], 3, 3)
corridor([(29, 30), (29, 21)], 3, 5)
corridor([(16, 15), (22, 15)], 2, 7)
corridor([(36, 16), (43, 16)], 3, 8)
corridor([(35, 36), (40, 36)], 3, 10)
carve(41, 36, 10)
carve(42, 36, 98)   # locked door
carve(49, 36, 99)   # boss gate

ERODE = {0: .35, 2: .35, 4: .35, 9: .4, 13: .3, 1: .15, 3: .15, 5: .1, 7: .15, 8: .1, 10: .1}
for _ in range(2):
    flips = []
    for y in range(2, H - 2):
        for x in range(2, W - 2):
            if grid[y][x] != '#':
                continue
            near = set()
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    if zone[y + dy][x + dx] >= 0:
                        near.add(zone[y + dy][x + dx])
            side = {zone[y + dy][x + dx] for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)) if zone[y + dy][x + dx] >= 0}
            if len(near) == 1 and len(side) == 1:
                z = side.pop()
                if rng.random() < ERODE.get(z, 0):
                    flips.append((x, y, z))
    for x, y, z in flips:
        grid[y][x] = '.'
        zone[y][x] = z


def put(x, y, ch):
    assert grid[y][x] != '#' or ch in 'T#', (x, y, ch, grid[y][x])
    grid[y][x] = ch


# crypt pillars (after erosion so they stay square)
for px, py in ((25, 14), (32, 14), (25, 18), (32, 18)):
    for dx in (0, 1):
        for dy in (0, 1):
            grid[py + dy][px + dx] = '#'
            zone[py + dy][px + dx] = -1

put(42, 36, 'D'); put(49, 36, 'G')
put(4, 37, 'S'); put(6, 38, '@')
put(11, 33, 'F'); put(44, 34, 'F')
for x, y, ch in ((7, 34, 'a'), (13, 35, 'b'), (39, 15, 'c'), (46, 38, 'd')):
    put(x, y, ch)
for x, y, ch in ((33, 38, '1'), (29, 12, '2'), (56, 5, '3'), (4, 11, '4'), (47, 38, '5')):
    put(x, y, ch)
for x, y in ((12, 10), (14, 13), (4, 17), (11, 19), (47, 9), (55, 15), (50, 18), (57, 10), (45, 13)):
    put(x, y, 'X')
for x, y in ((6, 13), (7, 13), (6, 14), (7, 14), (8, 14), (7, 15)):
    put(x, y, '~')
for x, y in ((52, 30), (60, 30), (52, 38), (60, 38)):
    put(x, y, 'B')
put(56, 28, 'E'); put(56, 33, 'W')
for x, y in ((28, 25), (29, 25), (30, 25), (19, 35), (19, 36), (19, 37)):
    put(x, y, 'x')
for x, y in ((24, 32), (26, 38), (34, 34), (23, 20), (35, 12), (14, 39), (48, 33), (43, 39), (15, 33)):
    if grid[y][x] == '.':
        put(x, y, 'p')

# enemies
def free_spot(z, avoid=()):
    for _ in range(4000):
        x, y = rng.randrange(1, W - 1), rng.randrange(1, H - 1)
        if zone[y][x] == z and grid[y][x] == '.' and all(abs(x - ax) + abs(y - ay) > 3 for ax, ay in avoid):
            return x, y
    raise SystemExit("no spot in zone %d" % z)

# Cinder's cage (step 1): a small iron cage in the entrance cave, beside the first sign
put(4, 33, 'C')
taken = [(6, 38), (4, 33)]
for z, kind, n in ((0, 'r', 2), (2, 'r', 5), (4, 'v', 4), (6, 'k', 5), (6, 'r', 1), (9, 'w', 5), (9, 'v', 3),
                   (2, 'R', 1), (6, 'K', 1), (9, 'Z', 1)):   # R K Z = elites (Old Gnasher, a crypt elite, a hall elite)
    for _ in range(n):
        x, y = free_spot(z, taken)
        taken.append((x, y))
        put(x, y, kind)

# stalagmites: islands only (all 8 neighbours plain floor)
for z, n in ((0, 2), (2, 3), (4, 3), (9, 5)):
    placed = 0
    for _ in range(3000):
        if placed >= n:
            break
        x, y = rng.randrange(2, W - 2), rng.randrange(2, H - 2)
        if zone[y][x] == z and grid[y][x] == '.' and all(grid[y + dy][x + dx] == '.' for dx in (-1, 0, 1) for dy in (-1, 0, 1)):
            put(x, y, '^'); placed += 1

# wall torches: a wall with floor right below it, spread out, never in the lightless hall or arena
torches = []
for z, n in ((0, 3), (2, 3), (4, 2), (6, 4), (11, 2), (1, 1), (3, 1), (10, 1)):
    cands = [(x, y) for y in range(1, H - 1) for x in range(1, W - 1)
             if grid[y][x] == '#' and zone[y + 1][x] == z and grid[y + 1][x] in '.x']
    rng.shuffle(cands)
    got = 0
    for x, y in cands:
        if got >= n:
            break
        if all(abs(x - tx) + abs(y - ty) >= 6 for tx, ty in torches):
            grid[y][x] = 'T'; torches.append((x, y)); got += 1

rows = [''.join(r) for r in grid]

# ---- checks ----
WALK = set('.xS@GrvkwWERKZ')
def reach(door_open):
    walk = WALK | ({'D'} if door_open else set())
    sx, sy = 6, 38
    seen = {(sx, sy)}
    q = deque([(sx, sy)])
    while q:
        x, y = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if (nx, ny) not in seen and rows[ny][nx] in walk:
                seen.add((nx, ny)); q.append((nx, ny))
    return seen

def touchable(seen, ch):
    out = []
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c == ch:
                ok = any((x + dx, y + dy) in seen for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
                out.append(((x, y), ok))
    return out

closed, opened = reach(False), reach(True)
bad = []
for ch in '1234abcFC':
    for (p, ok) in touchable(closed if ch not in '5d' else opened, ch):
        if ch == 'F' and p == (44, 34):
            ok = any((p[0] + dx, p[1] + dy) in opened for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        if not ok:
            bad.append("%s at %s cannot be reached" % (ch, p))
for ch in '5dB':
    for (p, ok) in touchable(opened, ch):
        if not ok:
            bad.append("%s at %s cannot be reached with the door open" % (ch, p))
if any(rows[y][x] in 'GWE' for x, y in closed if rows[y][x] != 'G') or (56, 33) in closed:
    bad.append("the boss can be reached without the key")
if (56, 28) not in opened and not any((56 + dx, 28 + dy) in opened for dx, dy in ((1, 0), (-1, 0), (0, 1))):
    bad.append("the exit cannot be reached")
if (49, 36) in closed:
    bad.append("the boss gate is reachable without the key")
for (x, y) in [(x, y) for y, r in enumerate(rows) for x, c in enumerate(r) if c in 'rvkwRKZ']:
    if (x, y) not in closed:
        bad.append("enemy at %s is shut away" % ((x, y),))

here = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(here, 'map.txt'), 'w') as f:
    f.write('\n'.join(rows) + '\n')
try:
    from PIL import Image
    col = {'#': (40, 40, 52), '.': (110, 95, 80), 'T': (255, 160, 40), 'F': (255, 90, 20), 'X': (90, 200, 255),
           '~': (30, 90, 110), '^': (70, 60, 55), 'p': (160, 110, 70), 'B': (255, 120, 0), 'E': (255, 255, 255),
           'W': (200, 0, 200), 'D': (180, 180, 180), 'G': (150, 150, 150), 'x': (200, 60, 60), 'S': (230, 230, 230),
           '@': (0, 255, 120), 'C': (255, 200, 60), 'R': (255, 0, 0), 'K': (255, 255, 255), 'Z': (0, 0, 255), 'r': (220, 40, 40), 'v': (240, 80, 160), 'k': (240, 240, 200), 'w': (130, 130, 255)}
    im = Image.new('RGB', (W, H))
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            im.putpixel((x, y), col.get(c, (255, 230, 0)))
    im.resize((W * 10, H * 10), Image.NEAREST).save(os.path.join(here, 'map.png'))
except ImportError:
    pass
print('\n'.join(rows))
print('PROBLEMS:' if bad else 'MAP OK', *bad, sep='\n  ')
sys.exit(1 if bad else 0)
