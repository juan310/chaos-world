# Claude, 2026-12-09: the hunter's mount made from the owner's SightForge wolf (the black wolf, Forge job
# creature_Wolf_20261130_125859, copied to SourceArt/Wolf/forge_rigged.blend; the Forge folder is never changed).
#  - SightForge's rig and skin are kept; the bones get the hound's names (so the companion code, spring tail and
#    checks work unchanged), plus a ground `root` and the non-deforming `saddle` seat.
#  - Tack made to fit its back: saddle blanket, seat with pommel and cantle, girth, stirrups and saddlebags, skinned to
#    the trunk (WolfTack, its own texture); the crescent blade carried crosswise in the jaws, rigid with the head
#    (WolfBlade, its own texture) - the Briarhound's gear, rebuilt for the wolf.
#  - Clips: the mount set from the four-legged animation kit (Tools/anim_kit/quadruped.py).
#  - Exported as Assets/Resources/Models/Wolf.fbx; textures Monsters/Wolf_basecolor.png, Wolf_normal.png,
#    Models/WolfTack_texture.png, Models/WolfBlade_texture.png; report Docs/Assets/wolf-export.json.
#   blender -b --python Tools/rig_wolf_mount.py
import bpy, sys, json, math
import numpy as np
from pathlib import Path
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

r = Path.home() / 'Documents/FolkloreHunter-RPG-Framework'
sys.path.insert(0, str(r / 'Tools/anim_kit'))
import quadruped
work = r / 'SourceArt/Wolf'
dest = r / 'Assets/Resources/Models'; mon = r / 'Assets/Resources/Monsters'
preview = r / 'Captures/Wolf'; preview.mkdir(parents=True, exist_ok=True)
H = 1.9                      # modelled at the Briarhound's height (the game sizes it: HoundCompanion.Height)

bpy.ops.wm.open_mainfile(filepath=str(work / 'forge_rigged.blend'))
scene = bpy.context.scene
for a in list(bpy.data.actions): bpy.data.actions.remove(a)      # only the kit's clips are exported
arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE'); arm.name = 'Rig'; arm.data.name = 'WolfRig'
body = bpy.data.objects['Body']; body.name = 'WolfBody'
me = body.data

# ---------------- 1. size: 1.9 tall, like the Briarhound's model ----------------
V = np.zeros(len(me.vertices) * 3); me.vertices.foreach_get('co', V); V = V.reshape(-1, 3)
S0 = H / float(V[:, 2].max() - V[:, 2].min())
body.parent = None
me.transform(Matrix.Scale(S0, 4))
bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT')
for eb in arm.data.edit_bones: eb.head = eb.head * S0; eb.tail = eb.tail * S0
bpy.ops.object.mode_set(mode='OBJECT')
body.parent = arm
V *= S0

# ---------------- 2. the hound's bone names, a ground root and the seat ----------------
REN = {'Hips': 'hips', 'Spine_01': 'spine', 'Spine_02': 'chest', 'Neck_01': 'neck', 'Neck_02': 'neck_2', 'Head': 'head', 'Jaw': 'jaw'}
REN.update({'Tail_%02d' % i: 'tail_%d' % i for i in range(1, 7)})
for S, s in (('Left', 'l'), ('Right', 'r')):
    REN.update({S + 'UpperArm': 'fore_upper.' + s, S + 'LowerArm': 'fore_lower.' + s, S + 'Hand': 'fore_paw.' + s,
                S + 'UpperLeg': 'hind_upper.' + s, S + 'LowerLeg': 'hind_lower.' + s, S + 'Metatarsus': 'hind_meta.' + s,
                S + 'Foot': 'hind_paw.' + s, S + 'Toes': 'hind_toes.' + s})
for old, new in REN.items():
    if old in arm.data.bones: arm.data.bones[old].name = new
for vg in body.vertex_groups:
    if vg.name in REN: vg.name = REN[vg.name]
missing = [n for n in REN.values() if n not in arm.data.bones or n not in body.vertex_groups]
if missing: raise SystemExit('WOLF_ERROR bones or groups not renamed: %s' % missing)

# measured from the mesh (H = 1.9 units): the back line, the belly, the trunk's middle
def slab_y(y, dy=.03): return V[np.abs(V[:, 1] - y) < dy]
B = {b.name: (b.head_local.copy(), b.tail_local.copy()) for b in arm.data.bones}
fy = (B['fore_upper.l'][0].y + B['fore_upper.r'][0].y) / 2; hy = (B['hind_upper.l'][0].y + B['hind_upper.r'][0].y) / 2
seat_y = fy + .44 * (hy - fy)                  # the Briarhound's seat sits 44 % of the way from shoulder to hip


_cx = {}
def cx(y):
    """The trunk's middle across at y (the Forge wolf's spine drifts a few cm to its right toward the shoulders)."""
    key = round(y, 3)
    if key not in _cx:
        sl = slab_y(y); up = sl[sl[:, 2] > .42 * H]
        _cx[key] = float((up[:, 0].max() + up[:, 0].min()) / 2) if len(up) else 0.0
    return _cx[key]


def back_top(y):
    sl = slab_y(y); mid = sl[np.abs(sl[:, 0] - cx(y)) < .06]; return float(mid[:, 2].max())


def belly(y):
    sl = slab_y(y); tr = sl[sl[:, 2] > .3 * H]; return float(tr[:, 2].min())


CZ = (back_top(seat_y) + belly(seat_y)) / 2   # the trunk's middle under the seat


def ctr(y): return Vector((cx(y), y, CZ))

# ---------------- 3. tack and blade ----------------
dg = bpy.context.evaluated_depsgraph_get()
polys = [tuple(p.vertices) for p in me.polygons]
bvh = BVHTree.FromPolygons([Vector(v) for v in V], polys)


def ray_r(y, th):
    """Distance from the trunk's centre line (x 0, z CZ) to the body's surface at angle th (radians from the top,
    + toward the left, +X)."""
    d = Vector((math.sin(th), 0, math.cos(th))); c = ctr(y)
    hit = bvh.ray_cast(c + d * 2.0, -d)
    return (2.0 - hit[3]) if hit[0] is not None else .3


def drape_grid(y0, y1, th0, th1, nu, nv, smooth=3):
    R = np.array([[ray_r(y0 + (y1 - y0) * i / nu, math.radians(th0 + (th1 - th0) * j / nv)) for j in range(nv + 1)] for i in range(nu + 1)])
    for _ in range(smooth):            # fur is uneven: the tack lies over it smoothly
        P = np.pad(R, 1, mode='edge'); R = np.maximum(R, (P[:-2, 1:-1] + P[2:, 1:-1] + P[1:-1, :-2] + P[1:-1, 2:] + 2 * R) / 6)
    return R


def surface_mesh(name, y0, y1, th0, th1, nu, nv, off, thick, region, closed_v=False):
    R = drape_grid(y0, y1, th0, th1, nu, nv)
    verts, faces, uvs = [], [], []
    for i in range(nu + 1):
        y = y0 + (y1 - y0) * i / nu
        for j in range(nv + 1):
            th = math.radians(th0 + (th1 - th0) * j / nv); d = Vector((math.sin(th), 0, math.cos(th)))
            verts.append(ctr(y) + d * (R[i, j] + off(i / nu, j / nv)))
    W = nv + 1
    for i in range(nu):
        for j in range(nv):
            faces.append((i * W + j, i * W + j + 1, (i + 1) * W + j + 1, (i + 1) * W + j))
    m = bpy.data.meshes.new(name); m.from_pydata([tuple(v) for v in verts], [], faces); m.update()
    uv = m.uv_layers.new(name='UVMap')
    (u0, v0, u1, v1) = region
    for poly in m.polygons:
        for li in poly.loop_indices:
            vi = m.loops[li].vertex_index; i, j = divmod(vi, W)
            uv.data[li].uv = (u0 + (u1 - u0) * (j / nv), v0 + (v1 - v0) * (i / nu))
    o = bpy.data.objects.new(name, m); scene.collection.objects.link(o)
    sol = o.modifiers.new('thick', 'SOLIDIFY'); sol.thickness = thick; sol.offset = -1; sol.use_even_offset = True
    bpy.context.view_layer.objects.active = o; o.select_set(True)
    bpy.ops.object.modifier_apply(modifier='thick'); o.select_set(False)
    for p in m.polygons: p.use_smooth = True
    return o


def box(name, centre, size, axes, region, bevel=.015):
    """A rounded box: size along its own axes (x, y, z unit vectors given in `axes`), UVs folded into `region`."""
    import bmesh
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        p = v.co; v.co = Vector(centre) + axes[0] * p.x * size[0] + axes[1] * p.y * size[1] + axes[2] * p.z * size[2]
    m = bpy.data.meshes.new(name); bm.to_mesh(m); bm.free()
    o = bpy.data.objects.new(name, m); scene.collection.objects.link(o)
    if bevel:
        bv = o.modifiers.new('round', 'BEVEL'); bv.width = bevel; bv.segments = 3
        bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.modifier_apply(modifier='round'); o.select_set(False)
    planar_uv(o, region)
    for p in o.data.polygons: p.use_smooth = True
    return o


def planar_uv(o, region):
    m = o.data; uv = m.uv_layers.get('UVMap') or m.uv_layers.new(name='UVMap')
    co = np.array([v.co for v in m.vertices]); lo, hi = co.min(0), co.max(0); span = np.maximum(hi - lo, 1e-6)
    (u0, v0, u1, v1) = region
    for poly in m.polygons:
        n = poly.normal; ax = int(np.argmax(np.abs([n.x, n.y, n.z]))); a, b = [k for k in range(3) if k != ax]
        for li in poly.loop_indices:
            c = co[m.loops[li].vertex_index]
            uv.data[li].uv = (u0 + (u1 - u0) * (.06 + .88 * (c[a] - lo[a]) / span[a]), v0 + (v1 - v0) * (.06 + .88 * (c[b] - lo[b]) / span[b]))


def tube(name, pts, radius, region, ring=8):
    """A strap or rod along a list of points (flat when `radius` is (width, thickness))."""
    w, t = radius if isinstance(radius, tuple) else (radius, radius)
    verts, faces, uvs = [], [], []
    for i, p in enumerate(pts):
        a = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        side = a.cross(Vector((0, 0, 1)) if abs(a.z) < .9 else Vector((1, 0, 0))).normalized(); up = side.cross(a).normalized()
        for k in range(ring):
            ang = 2 * math.pi * k / ring
            verts.append(p + side * math.cos(ang) * w + up * math.sin(ang) * t)
    for i in range(len(pts) - 1):
        for k in range(ring):
            faces.append((i * ring + k, i * ring + (k + 1) % ring, (i + 1) * ring + (k + 1) % ring, (i + 1) * ring + k))
    m = bpy.data.meshes.new(name); m.from_pydata([tuple(v) for v in verts], [], faces); m.update()
    o = bpy.data.objects.new(name, m); scene.collection.objects.link(o)
    uv = m.uv_layers.new(name='UVMap'); (u0, v0, u1, v1) = region
    for poly in m.polygons:
        for li in poly.loop_indices:
            vi = m.loops[li].vertex_index; i, k = divmod(vi, ring)
            uv.data[li].uv = (u0 + (u1 - u0) * (.1 + .8 * k / ring), v0 + (v1 - v0) * (.05 + .9 * i / max(1, len(pts) - 1)))
    for p in m.polygons: p.use_smooth = True
    return o


def torus(name, centre, axis, R, rr, region):
    import bmesh
    bm = bmesh.new()
    n = Vector(axis).normalized(); a = n.orthogonal().normalized(); b = n.cross(a)
    vs = []
    for i in range(16):
        for j in range(6):
            u, v = 2 * math.pi * i / 16, 2 * math.pi * j / 6
            c = Vector(centre) + (a * math.cos(u) + b * math.sin(u)) * (R + rr * math.cos(v)) + n * rr * math.sin(v)
            vs.append(bm.verts.new(c))
    for i in range(16):
        for j in range(6):
            bm.faces.new((vs[i * 6 + j], vs[i * 6 + (j + 1) % 6], vs[((i + 1) % 16) * 6 + (j + 1) % 6], vs[((i + 1) % 16) * 6 + j]))
    m = bpy.data.meshes.new(name); bm.to_mesh(m); bm.free()
    o = bpy.data.objects.new(name, m); scene.collection.objects.link(o); planar_uv(o, region)
    for p in o.data.polygons: p.use_smooth = True
    return o


# texture regions (u0, v0, u1, v1) on the tack's 1024 texture
BLANKET, LEATHER, STRAP, BAG, BRASS, IRON = (0, 0, .5, .5), (.5, 0, 1, .5), (0, .5, .5, .75), (.5, .5, .75, .75), (.75, .5, 1, .75), (0, .75, .25, 1)
k = 1.0
yb0, yb1 = seat_y - .3, seat_y + .34           # blanket front and back
parts = []
parts.append(surface_mesh('Blanket', yb0, yb1, -80, 80, 16, 28, lambda u, v: .022, .012, BLANKET))
def seat_off(u, v):
    across = max(0.0, 1 - (2 * v - 1) ** 2)
    return .04 + across * (.08 * math.exp(-((u - .05) / .09) ** 2) + .06 * math.exp(-((u - .97) / .07) ** 2))
parts.append(surface_mesh('Seat', seat_y - .24, seat_y + .27, -46, 46, 18, 18, seat_off, .028, LEATHER))
gy = seat_y - .19
parts.append(surface_mesh('Girth', gy - .035, gy + .035, -180, 180, 2, 48, lambda u, v: .014, .01, STRAP))
seat_top = ctr(seat_y) + Vector((0, 0, ray_r(seat_y, 0) + seat_off(.5, .5) + .028))
# stirrups: a strap following the flank from the seat's edge, then hanging, and an iron ring
bz = belly(seat_y)
for sign in (1, -1):
    y = seat_y - .02
    pts = []
    for th in range(46, 101, 6):
        t = math.radians(th) * sign; d = Vector((math.sin(t), 0, math.cos(t)))
        pts.append(ctr(y) + d * (ray_r(y, t) + .05))
    end = pts[-1].copy(); low = Vector((end.x, y, bz + .03))            # the irons hang at the belly line, by the rider's feet
    for f in (.33, .66, 1.0): pts.append(end.lerp(low, f))
    parts.append(tube('Stirrup_strap', pts, (.024, .006), STRAP))
    parts.append(torus('Stirrup', low + Vector((0, 0, -.06)), (0, 1, 0), .06, .012, IRON))
# saddlebags behind the seat, one each side, with a flap and a buckle
for sign in (1, -1):
    y = seat_y + .3; t = math.radians(74) * sign
    d = Vector((math.sin(t), 0, math.cos(t))); p = ctr(y) + d * (ray_r(y, t) + .07)
    out = Vector((sign, 0, .12)).normalized(); fwd = Vector((0, 1, 0)); up = out.cross(fwd).normalized() * sign
    if up.z < 0: up = -up
    parts.append(box('Bag', p + Vector((0, 0, -.05)), (.11, .26, .22), (out, fwd, up), BAG, .03))
    parts.append(box('Flap', p + out * .055 + Vector((0, 0, .02)), (.012, .27, .12), (out, fwd, up), STRAP, .006))
    parts.append(box('Buckle', p + out * .066 + Vector((0, 0, -.02)), (.01, .045, .035), (out, fwd, up), BRASS, .004))
# a brass ring at the pommel's front, as on the Briarhound's saddle
parts.append(torus('Ring', ctr(seat_y - .25) + Vector((0, 0, ray_r(seat_y - .2, 0) + .13)), (0, 1, 0), .035, .008, BRASS))
bpy.ops.object.select_all(action='DESELECT')
for o in parts: o.select_set(True)
bpy.context.view_layer.objects.active = parts[0]; bpy.ops.object.join()
tack = bpy.context.view_layer.objects.active; tack.name = 'WolfTack'; tack.data.name = 'WolfTack'

# the blade: a crescent carried crosswise in the jaws, its points swept back past the cheeks
Hh, Ht = B['head']
snout = V[(V[:, 1] < Ht.y - .02) & (V[:, 2] > Hh.z - .45) & (V[:, 2] < Hh.z + .1)]
tip = snout[np.argmin(snout[:, 1])]
muzzle = V[(np.abs(V[:, 1] - (tip[1] + .17)) < .015) & (V[:, 2] < Hh.z + .05) & (V[:, 2] > Hh.z - .45)]
mx = float(np.median(muzzle[:, 0])); mzlo, mzhi = float(muzzle[:, 2].min()), float(muzzle[:, 2].max())
half = float(np.percentile(np.abs(muzzle[:, 0] - mx), 95))
grip_c = Vector((mx, float(tip[1]) + .17, mzlo + .38 * (mzhi - mzlo)))
ahead = (Vector((float(tip[0]), float(tip[1]), grip_c.z)) - Vector((Hh.x, Hh.y, grip_c.z))).normalized()   # the snout's way
across = Vector((0, 0, 1)).cross(ahead).normalized()      # toward the wolf's left
back = -ahead
gl = half + .07
blade_parts = [tube('Grip', [grip_c - across * gl, grip_c + across * gl], .03, (0, .75, .5, 1), 10)]
L, sweep, rise = .52, .26, .05          # tip to tip about 1.35, as the Briarhound's
for sign in (1, -1):
    root = grip_c + across * sign * gl
    blade_parts.append(torus('Ferrule', root, across, .035, .01, (.5, .75, 1, 1)))
    verts, faces = [], []
    N = 18
    for i in range(N + 1):
        s = i / N
        c = root + across * sign * (L * s) + back * (sweep * s * s) + Vector((0, 0, rise * s))
        tang = (across * sign * L + back * (2 * sweep * s) + Vector((0, 0, rise))).normalized()
        fwd = Vector((0, 0, 1)).cross(tang).normalized() * sign      # the cutting edge leads (away from the sweep)
        if fwd.dot(ahead) < 0: fwd = -fwd
        w = .11 * (1 - s) ** .7 + .004; th = .014 * (1 - s) ** .5 + .002
        spine_c = c - fwd * w * .35
        verts += [spine_c + Vector((0, 0, th)), spine_c - Vector((0, 0, th)), c + fwd * w * .65]
    for i in range(N):
        a, b = 3 * i, 3 * (i + 1)
        faces += [(a, b, b + 1, a + 1), (a + 1, b + 1, b + 2, a + 2), (a + 2, b + 2, b, a)]
    faces.append((0, 1, 2))
    m = bpy.data.meshes.new('Blade'); m.from_pydata([tuple(v) for v in verts], [], faces); m.update()
    uv = m.uv_layers.new(name='UVMap')
    for poly in m.polygons:
        for li in poly.loop_indices:
            vi = m.loops[li].vertex_index; i, kk = divmod(vi, 3)
            uv.data[li].uv = (.02 + .96 * i / N, (.08, .3, .7)[kk])
    o = bpy.data.objects.new('Blade', m); scene.collection.objects.link(o); blade_parts.append(o)
bpy.ops.object.select_all(action='DESELECT')
for o in blade_parts: o.select_set(True)
bpy.context.view_layer.objects.active = blade_parts[-1]; bpy.ops.object.join()
blade = bpy.context.view_layer.objects.active; blade.name = 'WolfBlade'; blade.data.name = 'WolfBlade'
for p in blade.data.polygons: p.use_smooth = False

# textures painted here (numpy): the tack's leather, red blanket with a bronze trim, brass; the blade's steel
def noise(h, w, seed, scale):
    rng = np.random.default_rng(seed); g = rng.random((h // scale + 2, w // scale + 2))
    g = np.kron(g, np.ones((scale, scale)))[:h, :w]
    for _ in range(2): g = (g + np.roll(g, 1, 0) + np.roll(g, -1, 0) + np.roll(g, 1, 1) + np.roll(g, -1, 1)) / 5
    return g


def save_png(arr, path):
    h, w, _ = arr.shape
    img = bpy.data.images.new(Path(path).stem, w, h, alpha=True)
    rgba = np.concatenate([arr, np.ones((h, w, 1))], 2).astype(np.float32)
    img.pixels.foreach_set(rgba.ravel()); img.filepath_raw = str(path); img.file_format = 'PNG'; img.save()
    return img


T = 1024; tex = np.zeros((T, T, 3))
yy, xx = np.mgrid[0:T, 0:T] / T          # v (rows, from the bottom in Blender's pixel order), u
def fill(region, base, var, seed, scale=4):
    u0, v0, u1, v1 = region
    m = (xx >= u0) & (xx < u1) & (yy >= v0) & (yy < v1)
    n = noise(T, T, seed, scale)[..., None]
    tex[m] = (np.array(base) * (1 - var / 2 + var * n))[m]
    return m
def border(region, frac, colour, width):
    u0, v0, u1, v1 = region; du, dv = (u1 - u0), (v1 - v0)
    m = (xx >= u0) & (xx < u1) & (yy >= v0) & (yy < v1)
    e = np.minimum(np.minimum(xx - u0, u1 - xx) / du, np.minimum(yy - v0, v1 - yy) / dv)
    band = m & (e > frac) & (e < frac + width)
    tex[band] = colour
fill(BLANKET, (.34, .07, .07), .35, 1, 3); border(BLANKET, .03, (.55, .39, .16), .035); border(BLANKET, .085, (.18, .03, .03), .012)
fill(LEATHER, (.32, .19, .1), .45, 2, 2); border(LEATHER, .0, (.17, .1, .05), .05)
u0, v0, u1, v1 = LEATHER                      # stitches round the seat's edge
st = (xx >= u0) & (xx < u1) & (yy >= v0) & (yy < v1)
e = np.minimum(np.minimum(xx - u0, u1 - xx) / (u1 - u0), np.minimum(yy - v0, v1 - yy) / (v1 - v0))
tex[st & (np.abs(e - .07) < .004) & ((((xx + yy) * 160).astype(int) % 2) == 0)] = (.62, .52, .36)
fill(STRAP, (.17, .1, .06), .35, 3, 2); border(STRAP, .08, (.4, .3, .18), .02)
fill(BAG, (.38, .24, .13), .4, 4, 3); border(BAG, .02, (.2, .12, .06), .05)
fill(BRASS, (.66, .5, .22), .5, 5, 8)
fill(IRON, (.24, .24, .26), .3, 6, 6)
fill((.25, .75, 1, 1), (.3, .2, .12), .3, 7, 4)
save_png(tex, dest / 'WolfTack_texture.png')
BT = 512; bt = np.zeros((BT, BT, 3)); yy2, xx2 = np.mgrid[0:BT, 0:BT] / BT
n2 = noise(BT, BT, 8, 3)[..., None]
steel = np.array((.52, .55, .58)) * (.85 + .3 * n2)
acrossb = yy2[..., None]
bt[:] = np.where(acrossb < .2, np.array((.28, .3, .33)) * (.9 + .2 * n2), steel)        # dark spine
bt[:] = np.where((acrossb > .55) & (acrossb < .75), np.array((.86, .88, .9)) * (.92 + .1 * n2), bt)   # the honed edge
bt[:] = np.where((acrossb > .27) & (acrossb < .31), np.array((.35, .37, .4)), bt)      # a fuller line
grip = (yy2 >= .75) & (xx2 < .5)
bt[grip] = (np.array((.16, .09, .05)) * (.8 + .4 * ((np.sin(xx2 * 90) > .6)[..., None])))[grip]
brass = (yy2 >= .75) & (xx2 >= .5)
bt[brass] = (np.array((.66, .5, .22)) * (.85 + .3 * n2))[brass]
save_png(bt, dest / 'WolfBlade_texture.png')
for o, img in ((tack, 'WolfTack_texture'), (blade, 'WolfBlade_texture')):
    mat = bpy.data.materials.new(o.name); mat.use_nodes = True
    t = mat.node_tree.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images[img]
    mat.node_tree.links.new(t.outputs['Color'], mat.node_tree.nodes['Principled BSDF'].inputs['Base Color'])
    o.data.materials.clear(); o.data.materials.append(mat)

# skins: the tack follows the trunk only (hips, spine, chest: the nearest body points' weights), the blade the head
bw = {}
gi = {vg.index: vg.name for vg in body.vertex_groups}
TRUNK = ('hips', 'spine', 'chest')
W = np.zeros((len(me.vertices), 3))
for v in me.vertices:
    for g in v.groups:
        n = gi.get(g.group)
        if n in TRUNK: W[v.index, TRUNK.index(n)] = g.weight
kd = KDTree(len(V))
for i, p in enumerate(V): kd.insert(Vector(p), i)
kd.balance()
for n in TRUNK: tack.vertex_groups.new(name=n)
for v in tack.data.vertices:
    near = kd.find_n(v.co, 10); acc = np.zeros(3)
    for co, i, dist in near: acc += W[i] / (dist + .01)
    if acc.sum() < 1e-6: acc = np.array([0, 1.0, 0])
    acc /= acc.sum()
    for j, n in enumerate(TRUNK):
        if acc[j] > .01: tack.vertex_groups[n].add([v.index], float(acc[j]), 'REPLACE')
blade.vertex_groups.new(name='head').add(list(range(len(blade.data.vertices))), 1.0, 'REPLACE')
for o in (tack, blade):
    o.parent = arm
    md = o.modifiers.new('Skin', 'ARMATURE'); md.object = arm

# seat bone and ground root
bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT')
eb = arm.data.edit_bones
root = eb.new('root'); root.head = (0, 0, 0); root.tail = (0, 0, .3); root.use_deform = False
eb['hips'].parent = root; eb['hips'].use_connect = False
sd = eb.new('saddle'); sd.head = seat_top; sd.tail = seat_top + Vector((0, 0, .2)); sd.parent = eb['spine']; sd.use_deform = False
bpy.ops.object.mode_set(mode='OBJECT')

# ---------------- 4. the mount's clips from the kit ----------------
ROLES = {'root': 'root', 'hips': 'hips', 'spine': ['spine'], 'chest': 'chest', 'neck': ['neck', 'neck_2'], 'head': 'head', 'jaw': 'jaw',
         'ears': [], 'tail': ['tail_%d' % i for i in range(1, 7)], 'seat': 'saddle',
         'feet': ['fore_paw.l', 'fore_paw.r', 'hind_toes.l', 'hind_toes.r'],
         'legs': {'fore.l': ('fore_upper.l', 'fore_lower.l', 'fore_paw.l'), 'fore.r': ('fore_upper.r', 'fore_lower.r', 'fore_paw.r'),
                  'hind.l': ('hind_upper.l', 'hind_lower.l', 'hind_meta.l'), 'hind.r': ('hind_upper.r', 'hind_lower.r', 'hind_meta.r')}}
q = quadruped.Quadruped(arm, ROLES)
actions = q.bake(quadruped.MOUNT_CLIPS)
info = q.measure(actions)

# ---------------- 5. pictures, save, export ----------------
for f in preview.glob('*.png'): f.unlink()
shots = q.preview(actions, str(preview), centre_z=1.15)
bpy.ops.wm.save_as_mainfile(filepath=str(work / 'Wolf_rigged.blend'))
for img in bpy.data.images:
    if img.name == 'Model_Retopo_Albedo': img.filepath_raw = str(mon / 'Wolf_basecolor.png'); img.file_format = 'PNG'; img.save()
    if img.name == 'Model_Retopo_Normal': img.filepath_raw = str(mon / 'Wolf_normal.png'); img.file_format = 'PNG'; img.save()
for pbn in arm.pose.bones: pbn.matrix_basis = Matrix()
arm.animation_data.action = None
# only the mount's own clips: the legs' IK helpers left 44 more, which the exporter laid over the rig as takes, and Unity
# could not read the model it made of them (2027-01-01)
for a in list(bpy.data.actions):
    if a.name not in info: bpy.data.actions.remove(a)
bpy.ops.object.select_all(action='DESELECT')
for o in (arm, body, tack, blade): o.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.export_scene.fbx(filepath=str(dest / 'Wolf.fbx'), use_selection=True, object_types={'ARMATURE', 'MESH'}, add_leaf_bones=False,
                         apply_scale_options='FBX_SCALE_ALL', axis_forward='-Z', axis_up='Y', bake_anim=True, bake_anim_use_all_actions=True,
                         bake_anim_use_nla_strips=False, bake_anim_simplify_factor=0, path_mode='STRIP', embed_textures=False)
length = float(V[:, 1].max() - V[:, 1].min())
report = {'source': 'SightForge Forge creature_Wolf_20261130_125859 (the owner\'s black wolf), rig and skin kept',
          'scaleFromForge': S0, 'height': H, 'length': length, 'seat': [seat_top.x, seat_top.y, seat_top.z], 'trunkCentreZ': CZ,
          'blade': {'grip': list(grip_c), 'halfMuzzle': half, 'across': list(across)}, 'tackVertices': len(tack.data.vertices),
          'bladeVertices': len(blade.data.vertices), 'bodyVertices': len(me.vertices), 'bones': [b.name for b in arm.data.bones],
          'clips': info, 'kScale': q.k, 'output': 'Assets/Resources/Models/Wolf.fbx', 'previews': [Path(p).name for p in shots]}
(r / 'Docs/Assets').mkdir(parents=True, exist_ok=True)
(r / 'Docs/Assets/wolf-export.json').write_text(json.dumps(report, indent=2))
print('WOLF_RIG', json.dumps({k2: v for k2, v in report.items() if k2 not in ('previews', 'bones')}), flush=True)
