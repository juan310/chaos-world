"""Kilnwing's clips, authored on its own skeleton: every channel has keys in seconds and degrees; the spine, neck, tail and wings
follow with a little delay from joint to joint, the feet stand where they are put (the legs are solved).  python wy6.py [sheet clips...]"""
import bpy, math, sys, os, json
from mathutils import Vector, Matrix, Quaternion
FPS = 30; X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
bpy.ops.wm.open_mainfile(filepath='wy5.blend'); AO = bpy.data.objects['Kilnwing_Rig']; B = AO.data.bones
H0 = {b.name: b.head_local.copy() for b in B}; T0 = {b.name: b.tail_local.copy() for b in B}; R0 = {b.name: b.matrix_local.to_quaternion() for b in B}
PAR = {b.name: (b.parent.name if b.parent else None) for b in B}; ORDER = []
def walk(b): ORDER.append(b.name); [walk(c) for c in b.children]
[walk(b) for b in B if not b.parent]
ROOT = ORDER[0]
def rot(p=0, y=0, r=0):
    """p nose up, y to its left, r rolls its left side up (the body's own ways)"""
    d = math.radians; return Quaternion(Z, d(y)) @ Quaternion(-X, d(p)) @ Quaternion(-Y, d(r))
def smooth(u): u = max(0, min(1, u)); return u * u * (3 - 2 * u)
# ---- keys: PCHIP between them (no overshoot, rests where a value is held)
class Track:
    def __init__(s, keys): s.t = [k[0] for k in keys]; s.v = [k[1] for k in keys]; s.m = s.slopes()
    def slopes(s):
        t, v, n = s.t, s.v, len(s.t)
        if n < 2: return [0] * n
        h = [t[i + 1] - t[i] for i in range(n - 1)]; d = [(v[i + 1] - v[i]) / h[i] for i in range(n - 1)]; m = [0] * n
        for i in range(1, n - 1):
            if d[i - 1] * d[i] > 0: a, b = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]; m[i] = (a + b) / (a / d[i - 1] + b / d[i])
        return m
    def __call__(s, x):
        t, v, m = s.t, s.v, s.m
        if x <= t[0]: return v[0]
        if x >= t[-1]: return v[-1]
        i = 0
        while t[i + 1] < x: i += 1
        h = t[i + 1] - t[i]; u = (x - t[i]) / h; a, b = u * u, u * u * u
        return v[i] * (2 * b - 3 * a + 1) + h * m[i] * (b - 2 * a + u) + v[i + 1] * (3 * a - 2 * b) + h * m[i + 1] * (b - a)
# channels and what they rest at: a standing, half crouched beast with its wings folded
REST = dict(hx=0, hy=0, hz=-.10, hp=2, hyaw=0, hr=0, cp=3, cy=0, cr=0, np=10, ny=0, nr=0, hdp=-16, hdy=0, hdr=0, jaw=-3,
            tp=3, ty=0, tr=0, fold=1, lift=0, sweep=0, flap=0, wp=0,
            Lx=.10, Ly=-.22, Lz=0, Lp=0, Lt=0, Lyaw=8, Rx=-.10, Ry=.24, Rz=0, Rp=0, Rt=0, Ryaw=-8, oneL=0, oneR=0, shake=0)
NECK = (('neck', .42, .0), ('neck_2', .58, .03)); TAIL = ('tail_1', 'tail_2', 'tail_3', 'tail_4', 'tail_5')
# wings: folded against the body, open and raised (the model's own pose), pushed down
FOLD = dict(wing_1=(20, 0, -16), wing_2=(-26, 0, 6), finger_1a=(38, 0, 0), finger_1b=(12, 0, 0), finger_2a=(20, 0, 0), finger_2b=(5, 0, 0), finger_3a=(4, 0, 0), finger_3b=(0, 0, 0), wing_m=(0, 0, 0))
LIFT = dict(wing_1=(0, 0, 1), wing_2=(0, 0, .32), finger_1a=(0, 0, .2), finger_2a=(0, 0, .2), finger_3a=(0, 0, .12), finger_1b=(0, 0, .15), finger_2b=(0, 0, .15))
LAG = dict(wing_1=0, wing_2=.025, finger_1a=.06, finger_2a=.06, finger_3a=.05, finger_1b=.11, finger_2b=.11, finger_3b=.09, wing_m=.04)
class Clip:
    def __init__(s, name, length, keys, loop=False, hit=None, fn=None):
        s.name, s.length, s.loop, s.hit, s.fn = name, length, loop, hit, fn; ch = {}
        for t, d in keys:
            for c, v in d.items(): ch.setdefault(c, []).append((t, v))
        for c in ch:
            if ch[c][0][0] > 0: ch[c].insert(0, (0, REST[c]))
        s.ch = {c: Track(sorted(k)) for c, k in ch.items()}
    def get(s, c, t):
        if s.loop: t = t % s.length
        else: t = max(0, min(s.length, t))
        v = s.ch[c](t) if c in s.ch else REST[c]
        return v + (s.fn(c, t / s.length) if s.fn else 0)
def solve_leg(D, P, side, foot, fp, fyaw, tp):
    """thigh and shin to where the foot bone must start; the knee stays in front"""
    S = '.' + side; th, sh, ft, to = 'thigh' + S, 'shin' + S, 'foot' + S, 'toes' + S
    F = Quaternion(Z, math.radians(fyaw)) @ Quaternion(-X, math.radians(fp)); A = foot - F @ (T0[ft] - H0[ft]); H = P[th]
    a, b = (H0[sh] - H0[th]).length, (H0[ft] - H0[sh]).length; v = A - H; L = v.length; lim = (a + b) * .997
    if L > lim: v *= lim / L; A = H + v; L = lim
    L = max(L, abs(a - b) + .02); d = v.normalized(); hipq = D['hips'] if 'hips' in D else Quaternion()
    knee0 = H0[sh] - H0[th]; d0 = (H0[ft] - H0[th]).normalized(); pole = hipq @ (knee0 - d0 * knee0.dot(d0)); pole -= d * pole.dot(d); pole.normalize()
    c = (a * a + L * L - b * b) / (2 * a * L); c = max(-1, min(1, c)); K = H + d * a * c + pole * a * math.sqrt(1 - c * c)
    def frame(u, w): u = u.normalized(); n = u.cross(w).normalized(); return Matrix((u, n, u.cross(n))).transposed()
    n0 = (H0[sh] - H0[th]).cross(H0[ft] - H0[sh]); n1 = (K - H).cross(A - K)
    def rotn(u0, u1):
        f0 = Matrix((u0.normalized(), n0.normalized(), u0.normalized().cross(n0.normalized()))).transposed(); f1 = Matrix((u1.normalized(), n1.normalized(), u1.normalized().cross(n1.normalized()))).transposed()
        return (f1 @ f0.transposed()).to_quaternion()
    D[th] = rotn(H0[sh] - H0[th], K - H); D[sh] = rotn(H0[ft] - H0[sh], A - K); D[ft] = F; P[sh] = K; P[ft] = A; P[to] = A + F @ (T0[ft] - H0[ft])
    D[to] = Quaternion(Z, math.radians(fyaw)) @ Quaternion(-X, math.radians(tp)); return L
def pose(clip, t, lift_head=0):
    up = math.degrees(lift_head / 2.6); g = lambda c, dt=0: clip.get(c, t - dt) + (up if c == 'np' else 0); D = {ROOT: Quaternion()}; P = {ROOT: H0[ROOT].copy()}; q = {}
    sk = g('shake') * math.sin(t * 2 * math.pi * 13)
    off = Vector((g('hx') + sk * .02, g('hy'), g('hz')))
    for n in ORDER[1:]:
        p = PAR[n]; base, _, sd = n.partition('.')
        if base in ('thigh', 'shin', 'foot', 'toes'): continue
        P[n] = P[p] + D[p] @ (H0[n] - H0[p])
        if n == 'hips': P[n] = P[n] + off; r = rot(g('hp'), g('hyaw'), g('hr'))
        elif n == 'chest': r = rot(g('cp', .02), g('cy', .02), g('cr', .02) + sk)
        elif base in ('neck', 'neck_2'): w, l = [(w, l) for b, w, l in NECK if b == n][0]; r = rot(g('np', l) * w, g('ny', l) * w, g('nr', l) * w + sk * .5)
        elif n == 'head': r = rot(g('hdp', .05), g('hdy', .05), g('hdr', .05) + sk)
        elif n == 'jaw': r = rot(g('jaw'))
        elif n in TAIL: i = TAIL.index(n); l = .045 * i + .03; r = rot(g('tp', l) * (1 if i else .7), g('ty', l) * (.6 + .2 * i), g('tr', l) * .4)
        elif sd:
            m = 1 if sd == 'l' else -1; one = g('one' + sd.upper(), LAG.get(base, 0)); fo = g('fold', LAG.get(base, 0) * .5); li = g('lift', LAG.get(base, 0)) + g('flap', LAG.get(base, 0)) + one
            fp, fy, fr = FOLD.get(base, (0, 0, 0)); lp, ly, lr = LIFT.get(base, (0, 0, 0)); sw = g('sweep', LAG.get(base, 0)) if base == 'wing_1' else 0
            r = rot(fp * fo + lp * li + (g('wp') if base == 'wing_1' else 0), m * (fy * fo + sw), m * (fr * fo + lr * li))
        else: r = Quaternion()
        D[n] = D[p] @ r
        if n in TAIL:                 # the tail lies on the ground, never in it
            r0 = (.34, .30, .26, .20, .14)[TAIL.index(n)]
            for _ in range(24):
                if (P[n] + D[n] @ (T0[n] - H0[n])).z >= r0: break
                r = Quaternion(-X, math.radians(-3)) @ r if False else r @ Quaternion(-X, math.radians(-3)); D[n] = D[p] @ r
        q[n] = r
    low = min((P['head'] + D['head'] @ (T0['head'] + Vector((0, 0, -.12)) - H0['head'])).z, (P['jaw'] + D['jaw'] @ (T0['jaw'] + Vector((0, 0, -.1)) - H0['jaw'])).z)
    if low < .16 and not lift_head: return pose(clip, t, .16 - low)
    for sd in 'lr':
        u = sd.upper(); P['thigh.' + sd] = P['hips'] + D['hips'] @ (H0['thigh.' + sd] - H0['hips']); foot = T0['foot.' + sd] + Vector((g(u + 'x'), g(u + 'y'), g(u + 'z')))
        solve_leg(D, P, sd, foot, g(u + 'p'), g(u + 'yaw'), g(u + 't'))
        for a, b in (('thigh', 'hips'), ('shin', 'thigh.' + sd), ('foot', 'shin.' + sd), ('toes', 'foot.' + sd)): n = a + '.' + sd; q[n] = D[b].inverted() @ D[n]
    return q, off, D, P
def put(clip, t, act=None, f=None):
    q, off, D, P = pose(clip, t)
    for pb in AO.pose.bones:
        n = pb.name; pb.rotation_mode = 'QUATERNION'; r = R0[n]; v = r.inverted() @ q.get(n, Quaternion()) @ r
        if f is not None and n in LAST and LAST[n].dot(v) < 0: v = -v
        LAST[n] = v; pb.rotation_quaternion = v
        if n == 'hips': pb.location = r.inverted() @ off
        if f is not None:
            pb.keyframe_insert('rotation_quaternion', frame=f)
            if n == 'hips': pb.keyframe_insert('location', frame=f)
    return P, D
LAST = {}
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'clips.py')).read())
if __name__ == '__main__':
    import wypose, importlib
    from PIL import Image, ImageDraw
    args = sys.argv[1:]
    if args and args[0] == 'bake':
        AO.animation_data_create()
        for c in CLIPS.values():
            LAST.clear(); act = bpy.data.actions.new(c.name); AO.animation_data.action = act; n = int(round(c.length * FPS))
            for f in range(n + 1): put(c, f / FPS, act, f)
            act.use_fake_user = True; print('BAKED', c.name, n)
        bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('wy6.blend')); sys.exit()
    sc, cam = wypose.setup(); out = args[0]; cols = int(args[1]); ims = []
    for spec in args[2:]:
        name, rng, step, views = (spec.split(':') + ['side'])[:4]; a, b = map(float, rng.split('-')); c = CLIPS[name]; t = a
        while t <= b + 1e-6:
            P, D = put(c, t); bpy.context.view_layer.update()
            for v in views.split('+'):
                at, d, s = dict(side=((0, -.2, 2.4), (1, -.12, .06), 10.5), other=((0, -.2, 2.4), (-1, -.12, .06), 10.5), front=((0, 0, 2.4), (.18, -1, .12), 9), q=((0, -.5, 2.2), (.9, -1, .3), 10), top=((0, 0, 0), (0, -.01, 1), 11), back=((0, 0, 2.4), (.3, 1, .2), 9))[v]
                im = wypose.shot(sc, cam, '_w_%s.png' % os.path.basename(out), at, d, s, 340, 250); ImageDraw.Draw(im).text((4, 4), '%s %.2f' % (name, t), fill=(255, 255, 80)); ims.append(im)
            t += float(step)
    W = Image.new('RGB', (340 * cols, 250 * ((len(ims) + cols - 1) // cols))); [W.paste(i, (340 * (k % cols), 250 * (k // cols))) for k, i in enumerate(ims)]; W.save(out, quality=86); print('SHEET', out, len(ims))
