# Emberdeep: pulls hand edits of the hero from a SpriteForge editor session back into src.html.
# The session holds a 44x20 sheet (down | up | side, 14px each with a 1px gap) with 4 walk frames.
# Colours map back to palette letters; the 4 cloak shades map to H h c C so armour still recolours the cloak.
# New colours get a new palette letter. Writes the P_EDIT block in src.html (a backup goes to src.before_pull.html).
# Usage: python3 tools/spriteforge_pull.py <session id or edit link>     (then run tools/build.py)
import json, re, sys, os, shutil, urllib.request

URL = 'https://www.spriteforge.tech/mcp/editor'
here = os.path.dirname(os.path.abspath(__file__))
src_path = os.path.join(here, '..', 'src.html')
CLOAK = {'H': '#5fb3a0', 'h': '#2f6f6a', 'c': '#1f4f4e', 'C': '#143536'}


def get_sprite(sid):
    body = json.dumps({"jsonrpc": "2.0", "id": 1, "method": "tools/call",
                       "params": {"name": "get_sprite", "arguments": {"session_id": sid, "include_pixels": True}}}).encode()
    req = urllib.request.Request(URL, data=body, headers={'Content-Type': 'application/json',
                                 'Accept': 'application/json, text/event-stream', 'Mcp-Protocol-Version': '2025-06-18'})
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.load(r)['result']['structuredContent']


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__ or 'usage: spriteforge_pull.py <session id or edit link>')
    sid = sys.argv[1]
    m = re.search(r's=([\w-]+)', sid)
    if m:
        sid = m.group(1)
    sc = get_sprite(sid)
    if (sc['width'], sc['height']) != (44, 20):
        sys.exit('expected a 44x20 sheet, got %dx%d' % (sc['width'], sc['height']))
    grids = sc.get('frames_grids') or [sc['grid']]
    if len(grids) != 4:
        sys.exit('expected 4 frames, got %d' % len(grids))
    pal = [h.lower() for h in sc['palette']]

    src = open(src_path).read()
    PAL = {}
    block = re.search(r'const PAL=\{(.*?)\};', src, re.S).group(1)
    for k, v in re.findall(r"(\w):'(#[0-9a-fA-F]{6})'", block):
        PAL[k] = v.lower()
    for k, v in re.findall(r"PAL\.(\w)='(#[0-9a-fA-F]{6})'", src):
        PAL[k] = v.lower()
    inv = {v: k for k, v in CLOAK.items()}
    for k, v in PAL.items():
        inv.setdefault(v, k)
    free = [c for c in '0123456789' + 'BDIJLOXZjlx' if c not in PAL]
    added = {}

    def ch(i):
        if i < 0:
            return '.'
        hx = pal[i]
        if hx not in inv:
            if not free:
                sys.exit('too many new colours')
            c = free.pop(0)
            inv[hx] = c
            added[c] = hx
        return inv[hx]

    out = {'down': [], 'up': [], 'side': []}
    for g in grids:
        for di, d in enumerate(('down', 'up', 'side')):
            x0 = di * 15
            out[d].append([''.join(ch(g[y][x]) for x in range(x0, x0 + 14)) for y in range(20)])

    lines = ['const P_EDIT={']
    for d in ('down', 'up', 'side'):
        lines.append(' %s:[' % d + ','.join('[' + ','.join(json.dumps(r) for r in fr) + ']' for fr in out[d]) + '],')
    lines.append('};')
    for c, hx in added.items():
        lines.append("PAL['%s']='%s';" % (c, hx))
    new_block = '// SPRITEFORGE HERO START\n' + '\n'.join(lines) + '\n// SPRITEFORGE HERO END'
    src2, n = re.subn(r'// SPRITEFORGE HERO START.*?// SPRITEFORGE HERO END', lambda _: new_block, src, flags=re.S)
    if n != 1:
        sys.exit('marker block not found in src.html')
    shutil.copy(src_path, os.path.join(here, '..', 'src.before_pull.html'))
    open(src_path, 'w').write(src2)
    print('pulled %d saves from session %s; new colours: %s' % (sc.get('saves', 0), sid, added or 'none'))
    for fr in out['down'][:1]:
        print('\n'.join(fr))


if __name__ == '__main__':
    main()
