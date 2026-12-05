# Emberdeep: puts the generated map rows into src.html and writes index.html (the published page).
import json, os
here = os.path.dirname(os.path.abspath(__file__))
root = os.path.dirname(here)
rows = [r for r in open(os.path.join(here, 'map.txt')).read().split('\n') if r]
src = open(os.path.join(root, 'src.html'), encoding='utf-8').read()
assert '__MAP_ROWS__' in src
out = src.replace('__MAP_ROWS__', '[\n' + ',\n'.join(json.dumps(r) for r in rows) + '\n]')
open(os.path.join(root, 'index.html'), 'w', encoding='utf-8').write(out)
print('index.html', len(out), 'bytes,', len(rows), 'map rows')
