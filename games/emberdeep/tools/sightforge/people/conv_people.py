# Claude, 2026-12-07: the people run (monsters, townsfolk, soldiers, the underworld): split the two packs carried over
# from the PC, turn each picture into a game sprite (px.pix2px) and add them to the game's sprite sheet as new rows.
import sys, os, json, numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'companions'))
from px import pix2px, show
T = '/root/.claude/projects/-home-user-chaos-world/bd8c97f1-512b-543f-ae9a-7ac55b67d243/tool-results/'
A = ['vampire', 'werewolf', 'wolf', 'ghoul', 'zombie', 'banshee', 'gargoyle', 'spider', 'lich', 'farmer', 'merchant', 'scholar', 'herbalist', 'bard']
B = ['crier', 'beggar', 'hunter', 'lady', 'noble', 'king', 'regent', 'guard', 'captain', 'royal', 'thief', 'assassin', 'smuggler', 'fence']
H = {'vampire': 58, 'werewolf': 64, 'wolf': 42, 'ghoul': 52, 'zombie': 56, 'banshee': 60, 'gargoyle': 54, 'spider': 40, 'lich': 62,
     'bard': 54, 'beggar': 54, 'king': 60, 'regent': 58, 'guard': 58, 'captain': 60, 'royal': 60, 'assassin': 58, 'fence': 54}
MIRROR = {'wolf'}
packs = [(sys.argv[1], A), (sys.argv[2], B)]
out = os.path.join(HERE, 'out'); os.makedirs(out, exist_ok=True)
sprites = {}
for f, names in packs:
    im = np.asarray(Image.open(T + f).convert('RGB'))
    for i, n in enumerate(names):
        x, y = (i % 6) * 512, (i // 6) * 512
        tile = np.ascontiguousarray(im[y:y + 512, x:x + 512])
        a = pix2px(tile, H.get(n, 56), k=28)
        if n in MIRROR:
            a = a[:, ::-1].copy()
        Image.fromarray(a, 'RGBA').save(os.path.join(out, n + '.png'))
        sprites[n] = a
        print(n, a.shape, len(np.unique(a.reshape(-1, 4), axis=0)), 'colours', flush=True)
# contact sheet to look at
tiles = [show(sprites[n], 3) for n in A + B]
W = 14 * 0 + sum(t.width + 8 for t in tiles[:14]) + 8
sh = Image.new('RGBA', (max(W, sum(t.width + 8 for t in tiles[14:]) + 8), max(t.height for t in tiles) * 2 + 24), (20, 16, 24, 255))
x = 8
for t in tiles[:14]:
    sh.alpha_composite(t, (x, 8)); x += t.width + 8
x = 8; y2 = max(t.height for t in tiles[:14]) + 16
for t in tiles[14:]:
    sh.alpha_composite(t, (x, y2)); x += t.width + 8
sh.save(os.path.join(HERE, 'sheet_people.png')); print('sheet', sh.size)
