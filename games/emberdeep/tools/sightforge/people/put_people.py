# Claude, 2026-12-07: the people sprites go into the game's sheet as new rows under what is there (names = the kinds
# and roles the game asks for); "cutthroat" shares the thief's picture.
import os, json
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
G = os.path.join(HERE, '..', '..', '..', 'godot', 'assets')
ORDER = ['vampire', 'werewolf', 'wolf', 'ghoul', 'zombie', 'banshee', 'gargoyle', 'spider', 'lich', 'farmer', 'merchant', 'scholar',
         'herbalist', 'bard', 'crier', 'beggar', 'hunter', 'lady', 'noble', 'king', 'regent', 'guard', 'captain', 'royal', 'thief',
         'assassin', 'smuggler', 'fence']
sheet = Image.open(os.path.join(G, 'sprites.png')).convert('RGBA')
meta = json.load(open(os.path.join(G, 'sprites.json')))
for n in ORDER:
    meta.pop(n, None)
top = max(v[1] + v[3] for v in meta.values()) + 2
ims = {n: Image.open(os.path.join(HERE, 'out', n + '.png')).convert('RGBA') for n in ORDER}
WMAX = max(sheet.width, 640)
rows, cur, w = [], [], 0
for n in ORDER:
    if cur and w + ims[n].width + 2 > WMAX:
        rows.append(cur); cur, w = [], 0
    cur.append(n); w += ims[n].width + 2
rows.append(cur)
H = top + sum(max(ims[n].height for n in r) + 2 for r in rows)
out = Image.new('RGBA', (WMAX, H), (0, 0, 0, 0))
out.alpha_composite(sheet, (0, 0))
y = top
for r in rows:
    x = 0
    for n in r:
        out.alpha_composite(ims[n], (x, y))
        meta[n] = [x, y, ims[n].width, ims[n].height]
        x += ims[n].width + 2
    y += max(ims[n].height for n in r) + 2
meta['cutthroat'] = list(meta['thief'])
out.save(os.path.join(G, 'sprites.png'))
json.dump(meta, open(os.path.join(G, 'sprites.json'), 'w'))
print('sheet', out.size, len(meta), 'sprites')
