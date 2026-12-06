# Claude, 2026-12-06: converts the picked SightForge companion pictures. usage: conv_comp.py name=blob.png ...
import sys, os, json, numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from px import pix2px, show
T = '/root/.claude/projects/-home-user-chaos-world/bd8c97f1-512b-543f-ae9a-7ac55b67d243/tool-results/'
os.makedirs('out', exist_ok=True)
tiles = []
for arg in sys.argv[1:]:
    name, f = arg.split('=')
    k = 30
    if ':' in f: f, k = f.split(':'); k = int(k)
    rgb = np.asarray(Image.open(T + f).convert('RGB'))
    big = pix2px(rgb, 56, k=k); small = pix2px(rgb, 30, k=20)
    Image.fromarray(big, 'RGBA').save('out/%s_56.png' % name); Image.fromarray(small, 'RGBA').save('out/%s_30.png' % name)
    tiles.append((show(big, 4), show(small, 4)))
    print(name, big.shape, small.shape, len(np.unique(big.reshape(-1, 4), axis=0)), 'colours')
W = sum(max(a.width, b.width) + 12 for a, b in tiles) + 12; H = max(a.height + b.height for a, b in tiles) + 36
sh = Image.new('RGBA', (W, H), (20, 16, 24, 255)); x = 12
for a, b in tiles:
    sh.alpha_composite(a, (x, 12)); sh.alpha_composite(b, (x, 24 + a.height)); x += max(a.width, b.width) + 12
sh.save('sheet_%s.png' % sys.argv[1].split('=')[0]); print(sh.size)
