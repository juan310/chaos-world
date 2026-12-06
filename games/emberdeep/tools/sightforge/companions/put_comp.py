# Claude, 2026-12-06: writes the companion sprites (out/<id>_56.png, out/<id>_30.png) into src.html as PNG data URIs.
import base64, os, re, io
from PIL import Image
D = os.path.dirname(os.path.abspath(__file__)); P = '/home/user/chaos-world/games/emberdeep/src.html'
def uri(p):
    im = Image.open(p); b = io.BytesIO(); im.save(b, 'PNG', optimize=True); return 'data:image/png;base64,' + base64.b64encode(b.getvalue()).decode()
ids = ['pip', 'ione', 'kestrel', 'tova', 'ashka', 'briar', 'nan', 'morrow']
parts = []
for i in ids:
    b, s = os.path.join(D, 'out', i + '_56.png'), os.path.join(D, 'out', i + '_30.png')
    if os.path.exists(b): parts.append(" %s:{b:'%s',s:'%s'}" % (i, uri(b), uri(s)))
s = open(P, encoding='utf-8').read()
block = "// COMPANION ART START\nconst COMP_PNG={\n" + ",\n".join(parts) + "};\n// COMPANION ART END\n"
s, n = re.subn(r"// COMPANION ART START\n.*?// COMPANION ART END\n", lambda m: block, s, flags=re.S)
assert n == 1
open(P, 'w', encoding='utf-8').write(s); print('companions', len(parts), 'bytes', len(block))
