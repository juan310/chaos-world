# Claude, 2026-12-11: every dungeon and crypt needs a way down. The test of the real-kill "clear a place" errand found
# that Saltgrave Sea Caves, on a narrow beach beside a road, never got its cave mouth (build_world's ring search found
# no room), so that place could not be entered and a "Clear Saltgrave Sea Caves" bounty could never be done.
# This finds every dungeon/crypt place with no cave or crypt piece within 12 tiles and adds one at the nearest open
# ground: dry land, off the road, clear of trees, rocks and buildings, with a free doorstep to the south. It edits the
# world's chunk file in place (the chunk's records are copied to the end of the file with the new one added, and the
# chunk's index entry points at the copy), after keeping a copy as <chunks>.bak_ways. Safe to run again (it adds
# nothing where a way already exists).
#   python patch_ways.py <godot/world/ashen_world folder>            (a dry run: says what it would do, draws patch_ways.png)
#   python patch_ways.py <godot/world/ashen_world folder> --apply
import json, math, os, shutil, struct, sys
from PIL import Image, ImageDraw

ARGS = [a for a in sys.argv[1:] if not a.startswith("--")]
APPLY = "--apply" in sys.argv
D = ARGS[0]
REC = struct.Struct("<HHHBBBB")           # x, y (half pixels inside the chunk), piece, variant, flags, scale, z
NEAR = 12.0                               # tiles: main.gd takes a way down as a place's own within 14
info = json.load(open(os.path.join(D, "ashen_world.sfworld.json"), encoding="utf-8"))
ed = json.load(open(os.path.join(D, "emberdeep_world.json"), encoding="utf-8"))
T = float(info["tile"])
cs = int(info["chunkPx"])
path = os.path.join(D, info["files"]["chunks"])
raw = bytearray(open(path, "rb").read())
assert raw[:4] == b"SFW1"
cc, cr, rs = struct.unpack("<III", raw[4:16])
assert rs == REC.size, "record size %d" % rs
idx = list(struct.unpack("<%dI" % (cc * cr * 2), bytes(raw[16:16 + cc * cr * 8])))
pcs = info["pieces"]
names = [p["name"] for p in pcs]
WAYS = {i for i, n in enumerate(names) if n.startswith(("h_cave", "h_crypt"))}
USE = names.index("h_cave_1")             # the smaller mouth: the room is tight on a beach
SIZE_W, SIZE_H = pcs[USE]["size"]


def chunk(c):
    off, n = idx[2 * c], idx[2 * c + 1]
    return [list(r) for r in REC.iter_unpack(bytes(raw[off:off + n * REC.size]))]


def chunks_near(px, py, rad):
    for gy in range(max(0, int((py - rad) // cs)), min(cr - 1, int((py + rad) // cs)) + 1):
        for gx in range(max(0, int((px - rad) // cs)), min(cc - 1, int((px + rad) // cs)) + 1):
            yield gy * cc + gx, gx, gy


# the ways down that exist
ways = []
for c in range(cc * cr):
    if idx[2 * c + 1]:
        for r in chunk(c):
            if r[2] in WAYS:
                ways.append(((c % cc) * cs + r[0] / 2.0, (c // cc) * cs + r[1] / 2.0))
print("ways down in the world:", len(ways))

ov = Image.open(os.path.join(D, "overview.png")).convert("RGB")
ovs = ov.size[0] / float(info["size"][0])
road = Image.open(os.path.join(D, info["files"]["road"])).convert("L")
rds = road.size[0] / float(info["size"][0])


def water(tx, ty):
    r, g, b = ov.getpixel((min(ov.size[0] - 1, max(0, int(tx * ovs))), min(ov.size[1] - 1, max(0, int(ty * ovs)))))
    return b > 90 and b > r + 25 and b >= g


def on_road(tx, ty):
    return road.getpixel((min(road.size[0] - 1, max(0, int(tx * rds))), min(road.size[1] - 1, max(0, int(ty * rds))))) > 40


todo = []
for p in ed["places"]:
    if p["kind"] not in ("dungeon", "crypt"):
        continue
    at = (float(p["x"]) * T, float(p["y"]) * T)
    best = min([math.hypot(w[0] - at[0], w[1] - at[1]) for w in ways] or [1e9])
    if best > NEAR * T:
        todo.append((p, at, best))
        print("no way down:", p["name"], "(%.0f tiles from the nearest)" % (best / T))
if not todo:
    print("every dungeon and crypt has a way down: nothing to do")
    sys.exit(0)

adds = []
for p, at, _ in todo:
    near = []
    for c, gx, gy in chunks_near(at[0], at[1], 20 * T):
        for r in chunk(c):
            x, y = gx * cs + r[0] / 2.0, gy * cs + r[1] / 2.0
            if abs(x - at[0]) < 20 * T and abs(y - at[1]) < 20 * T:
                pc = pcs[r[2]]
                sc = pc["scale"][0] + (pc["scale"][1] - pc["scale"][0]) * r[5] / 255.0
                near.append((x, y, names[r[2]], float(pc.get("radius", 8.0)) * sc if pc.get("blocks") else 0.0))
    cx, cy = int(at[0] / T), int(at[1] / T)
    cand = []
    for ty in range(cy - 13, cy + 14):
        for tx in range(cx - 13, cx + 14):
            d = math.hypot(tx + 0.5 - at[0] / T, ty + 0.5 - at[1] / T)
            if 2.5 <= d <= 11.5:
                cand.append((d, tx, ty))
    cand.sort()
    chosen = None
    for d, tx, ty in cand:
        x, y = (tx + 0.5) * T, (ty + 0.5) * T
        if any(water(tx + i, ty + j) or on_road(tx + i, ty + j) for i in (-2, -1, 0, 1, 2) for j in (-2, -1, 0)):
            continue
        if any(water(tx + i, ty + j) or on_road(tx + i, ty + j) for i in (-1, 0, 1) for j in (1, 2, 3)):
            continue
        ok = True
        for ox, oy, on, orad in near:
            if on.startswith("h_") and math.hypot(ox - x, oy - y) < 130.0:
                ok = False
                break
            if orad > 0 and (math.hypot(ox - x, oy - y) < orad + 52.0 or math.hypot(ox - x, oy - (y + 64.0)) < orad + 26.0):
                ok = False
                break
        if ok:
            chosen = (d, tx, ty, x, y)
            break
    if chosen is None:
        print("NO ROOM found for", p["name"])
        continue
    print("%s: a cave mouth at tile (%d, %d), %.1f tiles from the place" % (p["name"], chosen[1], chosen[2], chosen[0]))
    adds.append((p, chosen))
    # a picture of it
    Z, R = 12, 26
    px0, py0 = int(at[0] / T) - R, int(at[1] / T) - R
    pic = ov.crop((int(px0 * ovs), int(py0 * ovs), int((px0 + 2 * R) * ovs), int((py0 + 2 * R) * ovs))).resize((2 * R * Z, 2 * R * Z), Image.NEAREST)
    dr = ImageDraw.Draw(pic)
    c0 = ((at[0] / T - px0) * Z, (at[1] / T - py0) * Z)
    dr.ellipse((c0[0] - 12, c0[1] - 12, c0[0] + 12, c0[1] + 12), outline=(255, 255, 0), width=3)
    q = ((chosen[3] / T - px0) * Z, (chosen[4] / T - py0) * Z)
    dr.rectangle((q[0] - 18, q[1] - 22, q[0] + 18, q[1]), outline=(255, 0, 255), width=3)
    dr.line((q[0], q[1], q[0], q[1] + 30), fill=(255, 0, 255), width=3)
    pic.save(os.path.join(D, "..", "..", "..", "patch_ways.png"))

if APPLY and adds:
    bak = path + ".bak_ways"
    if not os.path.exists(bak):
        shutil.copyfile(path, bak)
        print("kept a copy:", bak)
    for p, (d, tx, ty, x, y) in adds:
        gx, gy = int(x // cs), int(y // cs)
        c = gy * cc + gx
        recs = chunk(c)
        new = [int(round((x - gx * cs) * 2)), int(round((y - gy * cs) * 2)), USE, 0, 2, 128, 0]
        ys = [r[1] for r in recs]
        if ys == sorted(ys):                                  # this file keeps a chunk's pieces in order of y
            at_i = 0
            while at_i < len(recs) and recs[at_i][1] <= new[1]:
                at_i += 1
            recs.insert(at_i, new)
        else:
            recs.append(new)
        off = len(raw)
        for r in recs:
            raw += REC.pack(*r)
        idx[2 * c], idx[2 * c + 1] = off, len(recs)
        print("added to chunk %d: %d records now" % (c, len(recs)))
    raw[16:16 + cc * cr * 8] = struct.pack("<%dI" % (cc * cr * 2), *idx)
    open(path, "wb").write(bytes(raw))
    print("written:", path)
elif adds:
    print("(a dry run: nothing written; --apply to add them)")
