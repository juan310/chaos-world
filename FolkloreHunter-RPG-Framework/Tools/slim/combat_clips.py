# The hunters' fighting clips (Claude, 2027-01-01; Sir: "if we cant get good combating animations we cant proceed").
# Each clip is a captured swing (CC0), so hips, chest, arm and blade follow one another the way a person swings; the weapon
# arm, the off hand, the hips and the feet can be steered on top of it. It is cut so that the strike lands at `impact`
# seconds; the game plays it at impact / (the move's own impact time), which is 1x for the move it was made for.
# The capture's travel is kept: `steps` is the ground covered along the clip, written to Resources/Data/clip_steps.json.
# The game moves the hunter along the same curve, so a planted foot stays planted.
#
# body : [(seconds, capture, frame, dy)]  the same capture twice in a row plays between the two frames; another capture
#        cross-fades. dy (metres forward) lines its feet up with the one before.
# scale: how much of the capture's travel (and stride) is used
# over : [(seconds, {...})]  steered parts, with the weights wr (right arm), wl (left arm), wf (feet), wh (hips); `lift`
#        raises the whole body (a leap), `tuck` draws the feet up under it
# Metres are the male's; the female's are scaled by her height.
import math
import bpy
from mathutils import Vector, Quaternion
import choreo

FPS = choreo.FPS
STEPS = {}         # clip -> its steps, measured once (on the male) and shared by both hunters, as the game has one table
FEET = ['ankleL', 'ankleR', 'qfootL', 'qfootR', 'qtoesL', 'qtoesR', 'kneeL', 'kneeR']
LIFT = .085      # metres a stepping foot clears the floor


def smooth(u): u = max(0.0, min(1.0, u)); return u * u * (3 - 2 * u)


def mix(a, b, u):
    """Two solver poses blended (turns along the shortest way)."""
    out = {}
    for k in a:
        x, y = a[k], b.get(k, a[k])
        if isinstance(x, Quaternion):
            y = y.copy()
            if x.dot(y) < 0: y.negate()
            out[k] = x.slerp(y, u)
        elif isinstance(x, Vector): out[k] = x.lerp(y, u)
        elif isinstance(x, tuple): out[k] = tuple(p + (q - p) * u for p, q in zip(x, y))
        elif isinstance(x, (int, float)) and not isinstance(x, bool): out[k] = x + (y - x) * u
        else: out[k] = x if u < .5 else y
    return out


def curve(keys, t):
    """Smooth through the keys without overshoot (monotone cubic): the game uses the same formula (CombatClips.StepAt)."""
    if t <= keys[0][0]: return keys[0][1]
    if t >= keys[-1][0]: return keys[-1][1]
    i = max(j for j in range(len(keys) - 1) if keys[j][0] <= t)
    def slope(j): return (keys[j + 1][1] - keys[j][1]) / max(1e-5, keys[j + 1][0] - keys[j][0])
    def tan(j):
        if j <= 0 or j >= len(keys) - 1: return 0.0
        a, b = slope(j - 1), slope(j)
        return 0.0 if a * b <= 0 else 2 * a * b / (a + b)
    h = keys[i + 1][0] - keys[i][0]; u = (t - keys[i][0]) / h; u2, u3 = u * u, u * u * u
    return ((2 * u3 - 3 * u2 + 1) * keys[i][1] + (u3 - 2 * u2 + u) * h * tan(i) + (-2 * u3 + 3 * u2) * keys[i + 1][1] + (u3 - u2) * h * tan(i + 1))


def weapon_of(name):
    """The letter of the weapon a clip is made for (S, K, L, B, N), or nothing."""
    return next((q for q, T in (('S', SWORD), ('K', KATANA), ('L', LANCE), ('B', BOW)) if name in T), name[-1] if name in REACT and name[-2:-1] == '_' else '')


# what each weapon puts in the hands, for Maker.clear: a shield (half width, bottom, top), a pole or blade (from, to, thickness)
# (tried on the shields too: they came no freer of the legs than the arm allows, and the elbow turned over; so the blade and the lance only)
HELD = {'S': {'R': ('pole', (.1, .72, .015))}, 'L': {'R': ('pole', (-.5, 1.7, .03))}}
# the body they are kept out of: from bone to bone, its thickness, the balls it is made of
TRUNK = [('upperleg.l', 'lowerleg.l', .105, 5), ('upperleg.r', 'lowerleg.r', .105, 5), ('lowerleg.l', 'foot.l', .065, 4), ('lowerleg.r', 'foot.r', .065, 4), ('hips', 'spine', .13, 1),
         ('spine', 'chest', .14, 2), ('chest', 'neck', .145, 3), ('neck', 'head', .1, 1), ('upperarm.l', 'lowerarm.l', .07, 3), ('upperarm.r', 'lowerarm.r', .07, 3)]


class Maker:
    def __init__(self, rig, src):
        self.rig, self.src = rig, src
        self.cache = {}
        self.ready = {}

    def cap(self, name, frame):
        key = (name, round(frame, 3))
        if key not in self.cache:
            arm, act = self.src.clips[name]; f0, f1 = act.frame_range
            loop = (name.startswith('Idle') or name == 'Fighting Idle')
            f = f0 + (frame % (f1 - f0) if loop else max(0.0, min(frame, f1 - f0)))
            self.cache[key] = self.src.pose(self.rig, arm, self.src.sample(arm, act, f))
        return self.cache[key]

    def shifted(self, P, dy, scale):
        """The pose moved `dy` forward with its travel scaled (forward is -Y)."""
        P = dict(P); y0 = self.rig.h0['hips'].y; k = self.rig.k
        f = lambda v: Vector((v[0], y0 + (v[1] - y0) * scale - dy * k * scale, v[2]))
        P['hipsAt'] = f(P['hipsAt'])
        for s in 'LR': P['ankle' + s] = tuple(f(P['ankle' + s]))
        return P

    def link(self, spec):
        """A key without a place (dy None) takes up where the key before it stands: the foot that moves least in both captures
        keeps its spot through the cross-fade."""
        keys = [list(k) for k in spec['body']]
        for i, b in enumerate(keys):
            if b[3] is not None: continue
            a = keys[i - 1]
            if a[1] == b[1]: b[3] = a[3]; continue
            idle = b[1].startswith('Idle') or b[1] == 'Fighting Idle'
            at = lambda q, t: self.cap(q[1], q[2] + (t - q[0]) * FPS if q[1] != b[1] or not idle else q[2])
            best = None
            for S in 'LR':
                P, Q = [at(a, t) for t in (a[0], (a[0] + b[0]) / 2, b[0])], [self.cap(b[1], b[2] + (x if not idle else 0)) for x in (-2, 0, 2)]
                move = sum((Vector(x[i + 1]['ankle' + S]) - Vector(x[i]['ankle' + S])).length for x in (P, Q) for i in (0, 1)) + sum(Vector(x['ankle' + S]).z for x in (P[1], Q[1]))
                if best is None or move < best[0]: best = (move, (Q[1]['ankle' + S][1] - P[1]['ankle' + S][1]) / self.rig.k)
            b[3] = a[3] + best[1]
        return dict(spec, body=[tuple(k) for k in keys])

    def body(self, keys, t, scale):
        i = max([j for j in range(len(keys)) if keys[j][0] <= t + 1e-6] or [0])
        a = keys[i]
        if i == len(keys) - 1: return self.shifted(self.cap(a[1], a[2] + (t - a[0]) * FPS * (a[1].startswith('Idle') or a[1] == 'Fighting Idle')), a[3], scale)
        b = keys[i + 1]; u = (t - a[0]) / (b[0] - a[0])
        if a[1] == b[1]:
            return self.shifted(self.cap(a[1], a[2] + (b[2] - a[2]) * u), a[3] + (b[3] - a[3]) * u, scale)
        A = self.shifted(self.cap(a[1], a[2] + (t - a[0]) * FPS), a[3], scale)
        B = self.shifted(self.cap(b[1], b[2] - (b[0] - t) * FPS if not (b[1].startswith('Idle') or b[1] == 'Fighting Idle') else b[2] + 600 - (b[0] - t) * FPS), b[3], scale)
        return mix(A, B, smooth(u))

    def steer(self, P, over, t):
        O = choreo.sample(over, t)
        rig = self.rig; ka = rig.arm_len; k = rig.k
        w = max(0.0, min(1.0, O.get('inb', 0)))
        if w > 0:         # told in the chest's own directions, not the ground's: for a body that turns over
            for n in ('hand', 'blade', 'edge', 'elbow'):
                for S in 'RL':
                    if n + S in O and not isinstance(O[n + S], str): v = Vector(O[n + S]); O[n + S] = tuple(v.lerp(P['qchest'] @ v, w))
        if O.get('mid') and 'handR' in O:
            W = rig.solve({q: v for q, v in P.items() if q not in ('handL',) or v != 'twohand'})
            m = (W['upperarm.r'].translation + W['upperarm.l'].translation) / 2 - W['upperarm.r'].translation
            O['handR'] = tuple(Vector(O['handR']) + m / ka)
        for S in 'RL':
            w = max(0.0, min(1.0, O.get('w' + S.lower(), 0)))
            if S == 'L' and O.get('twohand'):
                P['handL'] = 'twohand'; P['gripL'] = O.get('gripL', -.13); P['atWristL'] = False; P.pop('relL', None)
                if 'elbowL' in O: P['elbowL'] = O['elbowL']
                continue
            if w <= 0: continue
            # the hand as a reach from the shoulder, in arm lengths (x to the hunter's left, y back, z up)
            for n, f in (('hand', ka), ('blade', 1), ('edge', 1), ('elbow', 1)):
                if n + S in O:
                    v = Vector(O[n + S]) * f; c = Vector(P[n + S])
                    if n != 'hand': v.normalize(); c.normalize()
                    P[n + S] = tuple(c.lerp(v, w))
        w = max(0.0, min(1.0, O.get('wh', 0)))
        if 'hips' in O and w > 0: P['hipsAt'] = P['hipsAt'].lerp(rig.h0['hips'] + Vector(O['hips']) * k, w)
        up = O.get('lift', 0) * k
        if up or O.get('tuck'):
            P['hipsAt'] = P['hipsAt'] + Vector((0, 0, up))
            for S in 'LR': P['ankle' + S] = tuple(Vector(P['ankle' + S]) + Vector((0, 0, up + O.get('tuck', 0) * k)))
        if 'addhips' in O: P['hipsAt'] = P['hipsAt'] + Vector(O['addhips']) * k
        for n in ('hips', 'spine', 'chest', 'neck', 'head'):        # extra turns (pitch, roll, yaw) on top of the capture's
            if 'add' + n + 'R' in O:
                q = choreo.rot(*O['add' + n + 'R'])
                for m in ('hips', 'spine', 'chest', 'neck', 'head')[('hips', 'spine', 'chest', 'neck', 'head').index(n):]:
                    P['q' + m] = q @ P['q' + m]
                if n in ('hips', 'spine', 'chest'):
                    for m in ('qshL', 'qshR'): P[m] = q @ P[m]
        for S in 'LR':
            if 'addankle' + S in O: P['ankle' + S] = tuple(Vector(P['ankle' + S]) + Vector(O['addankle' + S]) * k)
        ws = max(0.0, min(1.0, O.get('ws', 0)))
        if ws > 0:
            W = rig.solve({q: v for q, v in P.items()}); aim = Vector(O['line']).normalized(); up = Vector(O['bladeL']).normalized()      # `line`: the arrow's way, also when the bow has tipped after the loose
            at = W['handslot.l'].translation - aim * O['string'] * k + Vector(O.get('off', (0, 0, 0))) * k - W['upperarm.r'].translation
            P['handR'] = tuple(Vector(P['handR']).lerp(at, ws))
            for n, v in (('blade', up), ('edge', aim)):       # the fingers hook the string, pointing along the arrow; the thumb side is up
                c = Vector(P[n + 'R']).normalized(); v = c.lerp(v, ws); P[n + 'R'] = tuple(v.normalized() if v.length > .05 else c)
        wq = max(0.0, min(1.0, O.get('wq', 0)))
        if wq > 0:        # the string hand at the quiver's mouth, `pull` metres up along it, wherever the back has turned
            q = P['qchest']; ax = Vector(QUIVER_AXIS).normalized(); at = q @ (Vector(QUIVER_MOUTH) + ax * O.get('pull', 0)) * k
            P['handR'] = tuple(Vector(P['handR']).lerp(at, wq))
            for n, v in (('blade', q @ Vector((1, .1, .3))), ('edge', -(q @ ax))):       # fingers down the quiver, thumb to the spine
                c = Vector(P[n + 'R']).normalized(); v = c.lerp(v, wq); P[n + 'R'] = tuple(v.normalized() if v.length > .05 else c)
        sh = O.get('shake', 0) * k
        if sh: P['handR'] = tuple(Vector(P['handR']) + Vector((math.sin(t * 61) * .5, math.sin(t * 83 + 1), math.sin(t * 71 + 2))) * sh); P['handL'] = P['handL'] if isinstance(P['handL'], str) else tuple(Vector(P['handL']) + Vector((math.sin(t * 57 + 3), 0, math.sin(t * 67))) * sh * .8)
        w = max(0.0, min(1.0, O.get('wf', 0)))
        for S in 'LR':
            if 'ankle' + S in O and w > 0:
                v = rig.h0['foot.' + S.lower()] + Vector(O['ankle' + S]) * k
                P['ankle' + S] = tuple(Vector(P['ankle' + S]).lerp(v, w))
        return P

    def legs(self, P, g, t, L):
        """The legs of a captured walk, sidestep or dodge under the archer's upper body, which stays on the target. The hips turn
        half the way from the walk to the side-on chest, and ride steadier than the walk's own (`bob`) and lower (`drop`)."""
        rig = self.rig; k = rig.k; arm, act = self.src.clips[g['cap']]; f0, f1 = act.frame_range; n = g.get('frames', f1 - f0)
        u = (t / L) % 1.0 if g.get('loop', True) else min(1.0, t / L); u = (u + g.get('phase', 0)) % 1.0 if g.get('loop', True) else u
        if g.get('rev'): u = 1 - u
        G = self.src.pose(rig, arm, self.src.sample(arm, act, f0 + g.get('start', 0) + u * n), pin=True, track=True); P = dict(P)
        yaw = Quaternion((0, 0, 1), math.radians(g.get('yaw', -28))); out = Quaternion((0, 0, 1), math.radians(g.get('toe', -24)))
        N = {q: G[q] for q in FEET}; z = rig.h0['hips'].z
        N['qhips'] = yaw @ G['qhips']; N['hipsAt'] = Vector((G['hipsAt'].x, G['hipsAt'].y + g.get('back', 0) * k, z + (G['hipsAt'].z - z) * g.get('bob', .6) + g.get('drop', -.05) * k))
        N['qfootR'] = out @ G['qfootR']; N['qtoesR'] = out @ G['qtoesR']
        for S in 'LR':
            a = Vector(G['ankle' + S]); z0 = rig.h0['foot.' + S.lower()].z
            if a.z > z0: a.z = z0 + (a.z - z0) * g.get('lift', 1)
            a.y = G['hipsAt'].y + (a.y - G['hipsAt'].y) * g.get('stride', 1)        # shorter steps, so that the same speed over the ground takes more of them
            N['ankle' + S] = tuple(a + Vector(g.get('foot' + S, (0, 0, 0))) * k)
        if 'turn' in g:        # the path of the feet turned (degrees, + to his left); hips and feet face `face` of the way, the spine shares the twist up to the chest
            r = Quaternion((0, 0, 1), math.radians(g['turn'])); f = Quaternion((0, 0, 1), math.radians(g.get('face', .6) * g['turn']))
            for S in 'LR': N['ankle' + S] = tuple(r @ Vector(N['ankle' + S])); N['qfoot' + S] = f @ G['qfoot' + S]; N['qtoes' + S] = f @ G['qtoes' + S]
            h = r @ Vector((N['hipsAt'].x, N['hipsAt'].y, 0)); N['hipsAt'] = Vector((h.x, h.y, N['hipsAt'].z)); N['qhips'] = f @ G['qhips']
            P['qspine'] = N['qhips'].slerp(P['qchest'], .5)
        w = 1.0
        if not g.get('loop', True):      # out of the archer's stance and back into it
            w = smooth(t / .08) * smooth((L - t) / .16)
            for S in 'LR': P['ankle' + S] = tuple(rig.h0['foot.' + S.lower()] + Vector(ARCHER['ankle' + S]) * k)
            P['hipsAt'] = P['hipsAt'] + Vector(ARCHER['addhips']) * k
        P.update(mix({q: P[q] for q in N}, N, w)); return P

    def gaze(self, P):
        """Eyes on the enemy: the captures look at the floor in front of the feet. While the face points more or less ahead,
        most of what it is off the target (straight ahead, a little down) is taken back, half by the neck."""
        face = P['qhead'] @ Vector((0, -1, 0)); w = .75 * smooth((-face.y - .15) / .5)
        if w <= 0: return P
        q = face.rotation_difference(Vector((0, -1, -.06)).normalized()); ang = min(q.angle * w, math.radians(42)); ax = q.axis if q.angle > 1e-4 else Vector((1, 0, 0))
        P = dict(P)
        P['qneck'] = Quaternion(ax, ang * .5) @ P['qneck']; P['qhead'] = Quaternion(ax, ang) @ P['qhead']
        return P

    def edged(self, poses):
        """A cut lands with the edge, not the flat: while the blade is fast the hand rolls it (60 degrees at most) until its
        edge lies along the way it travels. The captures were made with a stick, which has no edge."""
        n = len(poses); at = []
        for P in poses:
            W = self.rig.solve(P)['handslot.r']; b = (W.to_quaternion() @ Vector((0, 1, 0))).normalized()
            at.append((W.translation + b * .8 * self.rig.k, b, W.to_quaternion() @ Vector((0, 0, 1))))
        turn = []
        for i in range(n):
            a, c = at[max(0, i - 1)][0], at[min(n - 1, i + 1)][0]; b, e = at[i][1], at[i][2]
            v = (c - a) * FPS / max(1, min(n - 1, i + 1) - max(0, i - 1)) / self.rig.k; v -= b * v.dot(b); w = smooth((v.length - 4) / 5)
            ang = 0.0
            if w > 0:
                v.normalize(); v = v if v.dot(e) >= 0 else -v
                ang = math.atan2(b.dot(e.cross(v)), e.dot(v)); ang = max(-math.radians(60), min(math.radians(60), ang))
            turn.append((ang * w, w))
        for i, P in enumerate(poses):
            g = [(math.exp(-(j * j) / 4.5), turn[i + j][0]) for j in range(-4, 5) if 0 <= i + j < n]; ang = sum(x * y for x, y in g) / sum(x for x, _ in g)
            if abs(ang) > 1e-3: P['edgeR'] = tuple(Quaternion(at[i][1], ang) @ Vector(P['edgeR']).normalized())

    def unsnapped(self, poses, most):
        """A hand that is told two opposite ways by neighbouring keys turned over within one frame, and the weapon with it: where
        it turns more than `most` degrees from a frame to the next, the turn is spread over about five."""
        n = len(poses); Q = {'L': [], 'R': []}
        for P in poses:
            W = self.rig.solve(P)
            for S in 'LR':
                q = W['handslot.' + S.lower()].to_quaternion()
                if Q[S] and Q[S][-1].dot(q) < 0: q.negate()
                Q[S].append(q)
        for S in 'LR':
            fast = [math.degrees(Q[S][i].rotation_difference(Q[S][i + 1]).angle) for i in range(n - 1)]; fast = [min(a, 360 - a) for a in fast]
            for i, P in enumerate(poses):
                w = max([smooth((fast[j] - most) / 25) * math.exp(-max(0, abs(j + .5 - i) - 2) ** 2 / 2) for j in range(max(0, i - 6), min(n - 1, i + 6))] or [0]) * smooth(i / 2) * smooth((n - 1 - i) / 2)
                if w < .01 or P['hand' + S] == 'twohand': continue
                v = Quaternion((0, 0, 0, 0))
                for j in range(-5, 6):
                    q = Q[S][min(n - 1, max(0, i + j))]; g = math.exp(-(j * j) / (2 * 1.8 ** 2)); v += q * g
                q = Q[S][i].slerp(v.normalized(), w) if v.magnitude > .05 else Q[S][i]
                P['blade' + S] = tuple(q @ Vector((0, 1, 0))); P['edge' + S] = tuple(q @ Vector((0, 0, 1)))
        return [self.reach(P) for P in poses]

    def reach(self, P):
        """Both hands on the handle: when the left arm cannot get there, the right hand gives way toward it."""
        if P.get('handL') != 'twohand': return P
        rig = self.rig
        for _ in range(6):
            W = rig.solve(P); R = W['handslot.r']; q = R.to_quaternion()
            tgt = R.translation + q @ Vector((0, 1, 0)) * P.get('gripL', -.13) * rig.k
            have = W['handslot.l'].translation; gap = tgt - have
            if gap.length < .006: break
            P = dict(P); P['handR'] = tuple(Vector(P['handR']) - gap * .8)
        return P

    def steps(self, name, spec):
        """The ground the body covers along the clip (the pelvis' way forward), in metres, a key every 1/20 s."""
        if name not in STEPS:
            L = spec['length']; n = max(2, int(round(L * 20))); sc = spec.get('scale', 1.0); rows = []
            for i in range(n + 1):
                t = L * i / n; rows.append([round(t, 3), -self.body(spec['body'], t, sc)['hipsAt'].y])
            y0 = rows[0][1]; v = [r[1] - y0 for r in rows]
            v = [v[0]] + [(v[i - 1] + 2 * v[i] + v[i + 1]) / 4 for i in range(1, n)] + [v[n]]
            STEPS[name] = [(r[0], round(x, 3)) for r, x in zip(rows, v)]
        return STEPS[name]

    @staticmethod
    def lock_feet(frames):
        """A foot that is down stays where it is: each stretch of a slow, low foot is held at its own middle place, and the
        correction fades from one stretch to the next while the foot is in the air."""
        N = len(frames)
        for S in 'LR':
            A = [Vector(P['ankle' + S]) for P in frames]
            low = sorted(a.z for a in A)[N // 5]
            v = [max((A[i] - A[max(0, i - 1)]).xy.length, (A[min(N - 1, i + 1)] - A[i]).xy.length) * FPS for i in range(N)]
            down = [v[i] < 1.1 and A[i].z < low + .05 for i in range(N)]
            fix = {}; i = 0
            while i < N:
                if not down[i]: i += 1; continue
                j = i
                while j + 1 < N and down[j + 1] and (A[j + 1] - A[i]).xy.length < .16: j += 1
                if j > i:
                    m = A[(i + j) // 2]
                    for q in range(i, j + 1): fix[q] = Vector((m.x - A[q].x, m.y - A[q].y, 0))
                i = j + 1
            if not fix: continue
            ks = sorted(fix)
            for q in range(N):
                if q in fix: c = fix[q]
                else:
                    a = max((x for x in ks if x < q), default=None); b = min((x for x in ks if x > q), default=None)
                    c = fix[b] if a is None else fix[a] if b is None else fix[a].lerp(fix[b], smooth((q - a) / (b - a)))
                frames[q]['ankle' + S] = tuple(A[q] + c)

    def make(self, name, spec):
        done = self.poses(name, spec); L = spec['length']; n = len(done) - 1

        def fn(t): return done[max(0, min(n, int(round(t / L * n))))]
        old = bpy.data.actions.get(name)
        if old: bpy.data.actions.remove(old)
        act = choreo.bake_fn(self.rig, name, fn, spec['length'], loop=spec.get('loop', False))
        self.rig.arm.animation_data.action = None
        return act

    def home(self, name):
        """How the forearms are turned in the ready stance of this clip's weapon: where a grip can be reached either way round,
        every clip takes the same one, or the blend between two clips swings the weapon through a wrong angle."""
        w = weapon_of(name); idle = {'S': 'Idle_Combat', 'K': '2H_Melee_Idle', 'L': 'Lance_Idle', 'B': 'Bow_Idle'}.get(w)
        if not idle or idle == name: return None
        if idle not in self.ready:
            P = self.poses(idle, tables()[idle])[0]; self.ready[idle] = {S: (P['roll' + S], P['turn' + S]) for S in 'LR'}
        return self.ready[idle]

    def poses(self, name, spec):
        """The solver poses of a clip, one a frame."""
        spec = self.link(spec); scale = spec.get('scale', 1.0); k = self.rig.k
        steps = spec.get('steps') or self.steps(name, spec)
        over = choreo.fill(spec['over'], {}) if spec.get('over') else None      # a key keeps what the one before it set
        if over and spec.get('planted'):        # stepB, stepF: where the rear and the front foot of the stance have stepped to
            a = self.cap(spec['body'][0][1], spec['body'][0][2]); B = 'L' if a['ankleL'][1] > a['ankleR'][1] else 'R'; F = 'LR'['RL'.index(B)]
            over = [(t, dict(o, **{'addankle' + B: o.get('stepB', (0, 0, 0)), 'addankle' + F: o.get('stepF', (0, 0, 0))})) for t, o in over]

        L = spec['length']; n = max(2, int(round(L * FPS))); loop = spec.get('loop', False)
        frames = []
        for i in range(n + 1):
            t = L * i / n
            P = self.body(spec['body'], t, scale)
            if spec.get('gait'): frames.append(self.legs(P, spec['gait'], t, L)); continue
            if spec.get('feet'):        # the feet of one captured stance, held until t1, then the body's own
                t1, cap, fr, dy = spec['feet']; F = self.shifted(self.cap(cap, fr), dy, scale); w = smooth((t1 + .06 - t) / .06)
                P.update(mix({q: P[q] for q in FEET}, {q: F[q] for q in FEET}, w))
            if not loop and not spec.get('air'):
                # the captured feet skim the floor while they step: a foot that travels is picked up, as fast as it goes
                h = 1 / 60; a, b = self.body(spec['body'], max(0, t - h), scale), self.body(spec['body'], min(L, t + h), scale)
                for S in 'LR':
                    if spec.get('feet') and t < spec['feet'][0] + .06: continue
                    v = (Vector(b['ankle' + S]) - Vector(a['ankle' + S])).xy.length / (2 * h)
                    P['ankle' + S] = tuple(Vector(P['ankle' + S]) + Vector((0, 0, LIFT * k * smooth((v - .5) / 2.5))))
            frames.append(P)
        if spec.get('gait'): pass
        elif loop:
            for S in 'LR':
                m = sum((Vector(P['ankle' + S]) for P in frames), Vector()) / len(frames)
                for P in frames: P['ankle' + S] = (m.x, m.y, P['ankle' + S][2])
        else:
            self.lock_feet(frames)
            # every clip starts over the spot the game has the hunter on (the ready stance sits 6 cm behind its middle)
            off = Vector((0, self.rig.h0['hips'].y + .06 * k - frames[0]['hipsAt'].y, 0))
            for P in frames:
                P['hipsAt'] = P['hipsAt'] + off
                for S in 'LR': P['ankle' + S] = tuple(Vector(P['ankle' + S]) + off)

        shield = weapon_of(name) == 'S'
        def posed(i):
            t = L * i / n
            P = dict(frames[i])
            r = curve(steps, t)
            if not spec.get('planted'): P['hipsAt'] = P['hipsAt'] + Vector((0, r, 0))      # planted: the body goes with the push, the feet stay until they step
            for S in 'LR': P['ankle' + S] = tuple(Vector(P['ankle' + S]) + Vector((0, r, 0)))
            if over: P = self.steer(P, over, t)
            if shield: P = self.carried(P, 1 - max(0.0, min(1.0, choreo.sample(over, t).get('wl', 0) if over else 0)))
            return self.reach(self.gaze(P))
        done = [posed(i) for i in range(n + 1)]
        if spec.get('impact') and name in CUTS: self.edged(done)
        done = [dict(P) for P in done]
        if not loop: done = self.unsnapped(done, 125 if name in CUTS else 70)
        done = self.clear(done, name, loop)
        self.rig.settle(done, loop, self.home(name))
        return done

    def carried(self, P, w):
        """The shield the way a fighter carries it (Claude, 2027-01-01; Sir: look how other games hold it): the elbow bent by the ribs,
        the hand before the left breast, the face to the front and left, the rim up. It goes with the chest, not with the swing of
        the captured empty hand, and makes room to the left when the sword arm comes across."""
        if w <= 0: return P
        q = P['qchest']; ka = self.rig.arm_len; f = q @ Vector((0, -1, 0)); flat = Vector((f.x, f.y, 0))
        level = Vector((0, -1, 0)).rotation_difference(flat.normalized()) if flat.length > .05 else q
        if flat.length > .05: level = Quaternion((0, 0, 1), math.atan2(flat.x, -flat.y))
        q = q.slerp(level, .92 * smooth((flat.length - .15) / .35))
        over = 0.0
        if P.get('relR'): over = smooth(((q.inverted() @ Vector(P['handR'])).x / ka - .2) / .5)
        room = lambda a, b: q @ (Vector(a).lerp(Vector(b), over))
        P = dict(P); want = dict(hand=room((.14, -.5, -.3), (.42, -.3, -.34)) * ka, blade=room((.45, -.9, .0), (.95, -.35, .0)), edge=q @ Vector((0, .0, 1)), elbow=room((.55, .45, -.8), (.5, .6, -.7)))
        for m, v in want.items():
            c = Vector(P[m + 'L'])
            if m != 'hand': v.normalize(); c.normalize()
            P[m + 'L'] = tuple(c.lerp(v, w))
        return P

    def clear(self, poses, name, loop=False):
        """What the hands hold stays out of the body (the captures were made with an empty left hand and a stick): where the
        shield, the lance or the sword runs into a leg, the trunk or an arm, the hand that holds it is moved off, softly in
        and out. Sizes in metres of a 1.9 m body; the pieces lie along the grip's Y axis, a shield faces along it."""
        w = weapon_of(name); held = HELD.get(w)
        if not held: return poses
        rig = self.rig; k = rig.k; n = len(poses); off = {S: [Vector() for _ in poses] for S in 'LR'}; poses = [dict(P) for P in poses]
        for turn in range(5):
            most = 0
            push = {S: [Vector() for _ in poses] for S in held}
            for i, P in enumerate(poses):
                W = rig.solve(P); balls = []
                for a, b, rad, parts in TRUNK:
                    if a not in W or b not in W: continue
                    p, q = W[a].translation, W[b].translation
                    balls += [(a, p.lerp(q, j / parts), rad * k) for j in range(parts + 1)]
                for S, (kind, size) in held.items():
                    if P.get('hand' + S) == 'twohand': continue
                    s_ = S.lower(); M = W['handslot.' + s_]; q = M.to_quaternion(); at = M.translation; best = Vector()
                    for a, c, rad in balls:
                        if a == 'upperarm.' + s_ and kind != 'shield': continue
                        v = q.inverted() @ (c - at)
                        if kind == 'shield':
                            x = max(0, abs(v.x) - size[0] * k); z = max(0, v.z - size[2] * k, size[1] * k - v.z); o = math.hypot(x, z)
                            if o >= rad: continue
                            e = math.sqrt(rad * rad - o * o); back = v.y + e
                            if back <= 0 or v.y > .1 * k: continue          # (what is past the shield's face is left alone: it would be pushed the other way)
                            d = Vector((0, back, 0))
                        else:
                            y = max(size[0] * k, min(size[1] * k, v.y)); g = Vector((v.x, v.y - y, v.z)); o = g.length; e = rad + size[2] * k - o
                            if e <= 0: continue
                            g.y = 0; d = -g.normalized() * e if g.length > 1e-4 else Vector((0, 0, e))
                        if d.length > best.length: best = d
                    push[S][i] = q @ best; most = max(most, best.length)
            if most < .012: break
            for S in held:
                for i, P in enumerate(poses):
                    # the deepest push near by counts here too, so that the hand is already there when the leg comes
                    v = Vector(); g = 0
                    for j in range(-5, 6):
                        m = (i + j) % (n - 1) if loop else min(n - 1, max(0, i + j)); e = math.exp(-(j * j) / (2 * 2.0 ** 2)); v += push[S][m] * e; g += e
                    near = v / g; mine = push[S][i]
                    step = near if near.length > mine.length else near.lerp(mine, .6)
                    if not loop: step = step * smooth((n - 1 - i) / 4)
                    o = off[S][i] + step * .8
                    if o.length > .1 * k: o = o.normalized() * .1 * k           # a hand's breadth at most: more, and the elbow turns over
                    P['hand' + S] = tuple(Vector(P['hand' + S]) + o - off[S][i]); off[S][i] = o
        return poses


# ---------------------------------------------------------------- sword and shield
# One combo that runs on: a rising cut stepping through (A), the cut back across (B), the overhead chop (Attack). A and B end
# with the right foot forward, where the next one starts. Every clip plays its recovery back into the ready stance; the game
# lets any input cut it short. The shield's face is the left hand's "blade", its top the "edge".
S = .75          # the captured lunges cover 0.9 m and more; three quarters of it suits the game's reach
AWAY = dict(bladeL=(0, -1, .05), edgeL=(0, .05, 1), elbowL=(.8, .3, -.6))          # the shield faces the enemy
def rise(a, b, h, tuck=.1): return [(a, dict(lift=0, tuck=0)), ((a + b) / 2, dict(lift=h, tuck=tuck)), (b, dict(lift=0, tuck=0))]
SWORD = {
    'Idle_Combat': dict(length=62 / 30, loop=True, body=[(0, 'Idle_Sword', 0, 0), (62 / 30, 'Idle_Sword', 62, 0)]),
    '1H_Melee_Attack_Slice_Diagonal': dict(impact=.22, length=1.25, scale=S,
        body=[(0, 'Sword_Regular_A', .6, 0), (.22, 'Sword_Regular_A', 6.6, 0), (.36, 'Sword_Regular_A', 10.6, 0), (.44, 'Sword_Regular_A_Rec', 2.5, 0),
              (.95, 'Sword_Regular_A_Rec', 18, 0), (1.25, 'Idle_Sword', 0, 1.27)]),
    '1H_Melee_Attack_Slice_Horizontal': dict(impact=.2, length=1.3, scale=S,
        body=[(0, 'Sword_Regular_B', 1.4, -.84), (.2, 'Sword_Regular_B', 7.4, -.84), (.38, 'Sword_Regular_B', 13, -.84), (.46, 'Sword_Regular_B_Rec', 6, -.84),
              (1.0, 'Sword_Regular_B_Rec', 21, -.84), (1.3, 'Idle_Sword', 0, .43)]),
    # the third cut: the feet B leaves stay where they are, the blade hangs at the top, a stamp as it comes down
    '1H_Melee_Attack_Chop': dict(impact=.325, length=1.5, scale=.8, feet=(.42, 'Sword_Attack_RM', 20, 0),
        body=[(0, 'Sword_Attack_RM', 6.5, .92), (.2, 'Sword_Attack_RM', 11.6, .82), (.325, 'Sword_Attack_RM', 15.5, .16), (.42, 'Sword_Attack_RM', 18.4, 0),
              (.72, 'Sword_Attack_RM', 25, 0), (1.25, 'Sword_Attack_RM', 43, 0), (1.5, 'Idle_Sword', 0, 1.64)],
        over=[(0, dict(addankleR=(0, .08, 0), addhips=(0, .04, .06))), (.17, dict(addankleR=(0, .12, .13), addhips=(0, .07, .04))), (.3, dict(addankleR=(0, 0, 0), addhips=(0, 0, 0))), (1.5, dict())]),
    # a real thrust: a long lunge, the arm driven straight at the target with the point leading
    '1H_Melee_Attack_Stab': dict(impact=.24, length=1.25, scale=S, steps=[(0, 0), (.05, .04), (.25, 1.05), (.32, 1.10), (.6, 1.10), (1.0, 1.38), (1.25, 1.38)],
        body=[(0, 'Idle_Sword', 0, .07), (.11, 'Sword_Regular_A', 2.2, .1), (.24, 'Sword_Regular_B', 7.2, .36), (.34, 'Sword_Regular_B', 11, .40), (.46, 'Sword_Regular_B_Rec', 6, .40),
              (.95, 'Sword_Regular_B_Rec', 21, .40), (1.25, 'Idle_Sword', 0, 1.70)],
        over=[(0, dict(wr=0, handR=(-.1, .35, -.6), bladeR=(.05, -1, .1), edgeR=(0, .1, -1), elbowR=(-.5, .6, -.5), addchestR=(0, 0, 0))),
              (.11, dict(wr=1, handR=(-.18, .42, -.42), bladeR=(.1, -1, .05), edgeR=(-.2, 0, -1), elbowR=(-.5, .8, .1), addchestR=(0, 0, -16))),
              (.17, dict(wr=1, handR=(-.15, .2, -.3), bladeR=(.06, -1, .04))),
              (.245, dict(wr=1, handR=(.16, -.97, -.02), bladeR=(.03, -1, .03), elbowR=(-.6, .1, -.6), addchestR=(4, 0, 8))),
              (.42, dict(wr=1, handR=(.14, -.93, -.05), bladeR=(.02, -1, .0))), (.68, dict(wr=.6, handR=(0, -.6, -.35), addchestR=(0, 0, 0))), (.9, dict(wr=0)), (1.25, dict(wr=0))]),
    # the heavies: the whole captured chop with its long step, from the coil to the knee-deep finish
    'SnS_Heavy_Chop': dict(impact=.45, length=1.7, scale=.72,
        body=[(0, 'Sword_Attack_RM', 2.5, 0), (.33, 'Sword_Attack_RM', 11.8, 0), (.45, 'Sword_Attack_RM', 15.5, 0), (.55, 'Sword_Attack_RM', 18.4, 0), (.9, 'Sword_Attack_RM', 25, 0),
              (1.45, 'Sword_Attack_RM', 43, 0), (1.7, 'Idle_Sword', 0, 1.64)],
        over=[(0, dict(addhips=(0, 0, 0), addchestR=(0, 0, 0))), (.3, dict(addhips=(0, .05, .05), addchestR=(-14, 0, 0))), (.45, dict(addhips=(0, 0, -.02), addchestR=(8, 0, 0))), (.6, dict(addhips=(0, 0, -.04), addchestR=(10, 0, 0))), (1.0, dict(addhips=(0, 0, 0), addchestR=(0, 0, 0)))]),
    'SnS_Rising_Slash': dict(impact=.29, length=1.45, scale=S,
        body=[(0, 'Sword_Regular_A', .6, 0), (.17, 'Sword_Regular_A', 4.2, 0), (.29, 'Sword_Regular_A', 6.9, 0), (.45, 'Sword_Regular_A', 10.6, 0), (.53, 'Sword_Regular_A_Rec', 2.5, 0),
              (1.12, 'Sword_Regular_A_Rec', 18, 0), (1.45, 'Idle_Sword', 0, 1.27)],
        over=[(0, dict(wr=0, handR=(.1, -.7, .5), bladeR=(0, -.4, 1), edgeR=(0, 1, .4), elbowR=(-.8, .2, -.4), addhips=(0, 0, 0), addchestR=(0, 0, 0))), (.17, dict(addhips=(0, .02, -.05), addchestR=(10, 0, -10))), (.3, dict(wr=.25, addhips=(0, 0, 0))),
              (.42, dict(wr=1, handR=(.02, -.35, .9), bladeR=(.1, .45, 1), edgeR=(0, 1, -.4), addhips=(0, 0, .12), addchestR=(-14, 0, 4))), (.62, dict(wr=.9, addhips=(0, 0, .10))), (.95, dict(wr=0, addhips=(0, 0, 0), addchestR=(0, 0, 0))), (1.45, dict(wr=0))]),
    # the leaping turn of the capture's own finisher
    'SnS_Spin': dict(impact=.4, length=1.65, scale=.8,
        body=[(0, 'Sword_Regular_C', 4, 0), (.4, 'Sword_Regular_C', 19.4, 0), (.53, 'Sword_Regular_C', 23.5, 0), (.85, 'Sword_Regular_C', 32, 0), (1.35, 'Sword_Regular_C', 47, 0), (1.65, 'Idle_Sword', 0, 1.1)]),
    # a shoulder charge behind the shield
    'Block_Attack': dict(impact=.2, length=1.15, scale=.62,
        body=[(0, 'Shield_Dash_RM', 0, 0), (.2, 'Shield_Dash_RM', 6, 0), (.5, 'Shield_Dash_RM', 13, 0), (.9, 'Shield_Dash_RM', 25, 0), (1.15, 'Idle_Sword', 0, 1.11)],
        over=[(0, dict(wl=.8, handL=(-.1, -.35, -.15), **AWAY)), (.1, dict(wl=1, handL=(-.12, -.22, -.12))), (.2, dict(wl=1, handL=(-.16, -.93, .0))), (.42, dict(wl=1, handL=(-.16, -.86, -.03))), (.7, dict(wl=.5, handL=(-.1, -.6, -.2))), (.95, dict(wl=0)), (1.15, dict(wl=0))]),
    # the leap and the rush: overhead out of the air, across, up, and the turning finisher
    'SnS_Leap_Slash': dict(impact=.29, length=1.45, scale=.8,
        body=[(0, 'Sword_Attack_RM', 7, 0), (.17, 'Sword_Attack_RM', 11.8, .55), (.29, 'Sword_Attack_RM', 15.5, 1.5), (.39, 'Sword_Attack_RM', 18.4, 1.6), (.68, 'Sword_Attack_RM', 25, 1.6), (1.2, 'Sword_Attack_RM', 43, 1.6), (1.45, 'Idle_Sword', 0, 3.24)],
        over=rise(.03, .29, .42, .16)),
    'SnS_Rush_1': dict(impact=.22, length=1.3, scale=S,
        body=[(0, 'Sword_Regular_B', 1.0, -.84), (.22, 'Sword_Regular_B', 7.4, .5), (.38, 'Sword_Regular_B', 12.5, .6), (.46, 'Sword_Regular_B_Rec', 6, .6), (1.0, 'Sword_Regular_B_Rec', 21, .6), (1.3, 'Idle_Sword', 0, 1.87)],
        over=rise(.02, .22, .06, .05)),
    'SnS_Rush_2': dict(impact=.24, length=1.3, scale=S,
        body=[(0, 'Sword_Regular_A', .6, 0), (.24, 'Sword_Regular_A', 6.8, .5), (.38, 'Sword_Regular_A', 10.6, .55), (.46, 'Sword_Regular_A_Rec', 2.5, .55), (1.0, 'Sword_Regular_A_Rec', 18, .55), (1.3, 'Idle_Sword', 0, 1.82)]),
    'SnS_Rush_3': dict(impact=.27, length=1.5, scale=.9,
        body=[(0, 'Sword_Regular_C', 8.5, 0), (.27, 'Sword_Regular_C', 19.4, .25), (.4, 'Sword_Regular_C', 23.5, .3), (.7, 'Sword_Regular_C', 32, .3), (1.2, 'Sword_Regular_C', 47, .3), (1.5, 'Idle_Sword', 0, 1.4)]),
    'SnS_Shield_Crash': dict(impact=.37, length=1.45, scale=.7,
        body=[(0, 'Idle_Sword', 0, .04), (.14, 'Shield_Dash_RM', 0, 0), (.37, 'Shield_Dash_RM', 6, .5), (.75, 'Shield_Dash_RM', 13, .5), (1.2, 'Shield_Dash_RM', 25, .5), (1.45, 'Idle_Sword', 0, 1.61)],
        over=[(0, dict(wl=.5, lift=0, tuck=0, handL=(-.1, -.35, -.15), **AWAY)), (.13, dict(wl=1, handL=(.0, -.15, .0), lift=0)), (.25, dict(wl=1, handL=(.0, -.45, .7), bladeL=(0, -.8, .6), edgeL=(0, .6, .8), lift=.34, tuck=.14)),
              (.37, dict(wl=1, handL=(-.14, -.9, -.1), bladeL=(0, -1, -.25), edgeL=(0, -.25, 1), lift=0, tuck=0)), (.62, dict(wl=1, handL=(-.14, -.8, -.15), lift=0)), (.95, dict(wl=.4, handL=(-.1, -.6, -.2), bladeL=(0, -1, .05), edgeL=(0, .05, 1))), (1.2, dict(wl=0)), (1.45, dict(wl=0))]),
    # the guard: low behind the shield, the sword drawn back ready
    'Blocking': dict(length=62 / 30, loop=True, body=[(0, 'Idle_Sword', 0, 0), (62 / 30, 'Idle_Sword', 62, 0)],
        over=[(0, dict(wl=1, handL=(-.22, -.62, -.02), **AWAY)), (1.03, dict(wl=1, handL=(-.22, -.62, -.04))), (62 / 30, dict(wl=1, handL=(-.22, -.62, -.02)))]),
}


# ---------------------------------------------------------------- katana
# Both hands on the handle. The bodies are the same captured swings; the two hands are led from the middle of the shoulders:
# raised, through the target with the arms long, and on past it.
def two(**k): return dict(dict(wr=1, mid=True, twohand=True, gripL=-.14, elbowR=(-.8, .25, -.6), elbowL=(.8, .25, -.6)), **k)
GUARD = dict(handR=(-.02, -.56, -.62), bladeR=(.05, -.78, .62), edgeR=(0, -.62, -.78))
KATANA = {
    '2H_Melee_Idle': dict(length=62 / 30, loop=True, body=[(0, 'Idle_Sword', 0, 0), (62 / 30, 'Idle_Sword', 62, 0)],
        over=[(0, two(**GUARD)), (1.03, dict(handR=(-.02, -.56, -.65))), (62 / 30, dict(handR=(-.02, -.56, -.62)))]),
    '2H_Melee_Attack_Chop': dict(impact=.26, length=1.35, scale=.6,
        body=[(0, 'Sword_Attack_RM', 7.5, 0), (.15, 'Sword_Attack_RM', 11.8, 0), (.26, 'Sword_Attack_RM', 15.5, 0), (.36, 'Sword_Attack_RM', 18.4, 0), (.62, 'Sword_Attack_RM', 25, 0), (1.1, 'Sword_Attack_RM', 43, 0), (1.35, 'Idle_Sword', 0, 1.64)],
        over=[(0, two(**GUARD)), (.13, dict(handR=(-.04, -.16, .62), bladeR=(-.1, .55, .8), edgeR=(0, -.8, .55), addchestR=(-10, 0, 0))), (.19, dict(handR=(-.02, -.34, .6), bladeR=(-.05, .1, 1), edgeR=(0, -1, .1))),
              (.26, dict(handR=(0, -.86, -.08), bladeR=(0, -1, .1), edgeR=(0, -.1, -1), addchestR=(8, 0, 0))), (.34, dict(handR=(.04, -.66, -.66), bladeR=(.06, -.86, -.5), edgeR=(0, .5, -.86))),
              (.6, dict(handR=(.04, -.62, -.68), bladeR=(.06, -.88, -.45), edgeR=(0, .45, -.88), addchestR=(4, 0, 0))), (1.05, dict(addchestR=(0, 0, 0), **GUARD)), (1.35, dict(GUARD))]),
    '2H_Melee_Attack_Stab': dict(impact=.17, length=1.15, scale=.7,
        body=[(0, 'Sword_Regular_A', 2.0, .1), (.17, 'Sword_Regular_B', 7.2, -.22), (.27, 'Sword_Regular_B', 11, -.2), (.38, 'Sword_Regular_B_Rec', 6, -.2), (.88, 'Sword_Regular_B_Rec', 21, -.2), (1.15, 'Idle_Sword', 0, 1.1)],
        over=[(0, two(handR=(-.2, -.35, -.5), bladeR=(.08, -1, .1), edgeR=(0, -.1, -1))), (.08, dict(handR=(-.3, -.12, -.42), bladeR=(.14, -1, .06), addchestR=(0, 0, -14))), (.17, dict(handR=(0, -.93, -.08), bladeR=(0, -1, .04), addchestR=(4, 0, 6))),
              (.34, dict(handR=(0, -.9, -.1))), (.6, dict(handR=(-.02, -.6, -.45), bladeR=(.03, -1, .2), addchestR=(0, 0, 0))), (.9, dict(GUARD)), (1.15, dict(GUARD))]),
    'Katana_Rise': dict(impact=.22, length=1.25, scale=.7,
        body=[(0, 'Sword_Regular_A', .6, 0), (.22, 'Sword_Regular_A', 6.6, 0), (.36, 'Sword_Regular_A', 10.6, 0), (.44, 'Sword_Regular_A_Rec', 2.5, 0), (.95, 'Sword_Regular_A_Rec', 18, 0), (1.25, 'Idle_Sword', 0, 1.27)],
        over=[(0, two(**GUARD)), (.12, dict(handR=(-.42, .02, -.72), bladeR=(-.35, .75, -.55), edgeR=(0, -.55, -.75))), (.17, dict(handR=(-.3, -.4, -.72), bladeR=(-.3, -.35, -.9), edgeR=(0, -.9, .35))), (.22, dict(handR=(-.05, -.85, -.25), bladeR=(-.1, -1, .1), edgeR=(0, .1, 1))),
              (.3, dict(handR=(.12, -.52, .52), bladeR=(.25, -.05, 1), edgeR=(.1, 1, .05))), (.5, dict(handR=(.14, -.44, .56), bladeR=(.3, .1, 1), edgeR=(.1, 1, -.1))), (.95, dict(GUARD)), (1.25, dict(GUARD))]),
    # across from the left, the blade finishing out to the right
    'Katana_Cross': dict(impact=.2, length=1.25, scale=.7,
        body=[(0, 'Sword_Regular_B', 1.4, -.84), (.2, 'Sword_Regular_B', 7.4, -.84), (.36, 'Sword_Regular_B', 13, -.84), (.44, 'Sword_Regular_B_Rec', 6, -.84), (.95, 'Sword_Regular_B_Rec', 21, -.84), (1.25, 'Idle_Sword', 0, .43)],
        over=[(0, two(handR=(.1, -.5, -.3), bladeR=(.3, -.5, .8), edgeR=(-.5, -.7, -.3))), (.1, dict(handR=(.42, -.3, -.02), bladeR=(.75, .6, .2), edgeR=(.6, -.75, 0))), (.155, dict(handR=(.34, -.6, -.08), bladeR=(.95, -.3, .1), edgeR=(-.3, -.95, 0))), (.2, dict(handR=(-.02, -.86, -.12), bladeR=(.1, -1, .02), edgeR=(-1, -.1, 0))),
              (.28, dict(handR=(-.55, -.5, -.05), bladeR=(-1, -.1, .15), edgeR=(-.1, 1, 0))), (.5, dict(handR=(-.55, -.42, -.05), bladeR=(-.95, .25, .2), edgeR=(.25, .95, 0))), (.72, dict(handR=(-.3, -.5, -.4), bladeR=(-.6, -.7, .4), edgeR=(0, -.4, -.8))), (.98, dict(GUARD)), (1.25, dict(GUARD))]),
    '2H_Melee_Attack_Spin': None, 'Katana_Fade': None, 'Katana_Rend': None, 'Katana_Iai': None,
}
# the way the chest faces along the capture's leaping turn (frame, degrees to the left)
TURN = [(4, 40), (6, 96), (8, 161), (10, 194), (12, 217), (14, 241), (16, 264), (18, 292), (19.4, 350), (20, 396), (21.5, 432), (23.5, 446)]


def turned(yaw, **k):
    q = Quaternion((0, 0, 1), math.radians(yaw)); return {n: tuple(q @ Vector(v)) for n, v in k.items()}


def turning(f0, t0, f1, t1, trail, lead, h0, h1, f2=23.5, t2=None):
    """Arms out, the blade carried round with the body: it trails the chest at first and catches up at the strike."""
    out = []
    for f, yaw in TURN:
        if f < f0 or f > f2: continue
        t = t0 + (t1 - t0) * (f - f0) / (f1 - f0) if f <= f1 else t1 + (t2 - t1) * (f - f1) / (f2 - f1)
        u = min(1, (t - t0) / (t1 - t0)); r = -trail + (trail + lead) * u * u
        out.append((round(t, 3), turned(yaw + r, handR=(0, -.84, h0 + (h1 - h0) * u), bladeR=(0, -1, .12 - .1 * u), edgeR=(1, 0, 0))))
    return out


KATANA['2H_Melee_Attack_Spin'] = dict(impact=.33, length=1.55, scale=.8,
    body=[(0, 'Sword_Regular_C', 4, 0), (.33, 'Sword_Regular_C', 19.4, 0), (.45, 'Sword_Regular_C', 23.5, 0), (.75, 'Sword_Regular_C', 32, 0), (1.25, 'Sword_Regular_C', 47, 0), (1.55, 'Idle_Sword', 0, None)],
    over=[(0, two(elbowR=(-.6, .2, -.8), elbowL=(.6, .2, -.8)))] + turning(4, 0, 19.4, .33, 70, 12, -.1, -.22, 23.5, .45) +
         [(.62, dict(turned(65, handR=(0, -.74, -.3), bladeR=(0, -1, .1), edgeR=(1, 0, 0)))), (1.05, dict(GUARD)), (1.55, dict(GUARD))])
KATANA['2H_Melee_Attack_Spinning'] = dict(impact=.33, length=1.5, scale=.9,
    body=[(0, 'Sword_Regular_C', 8.5, 0), (.33, 'Sword_Regular_C', 19.4, .2), (.45, 'Sword_Regular_C', 23.5, .25), (.75, 'Sword_Regular_C', 32, .25), (1.2, 'Sword_Regular_C', 47, .25), (1.5, 'Idle_Sword', 0, None)],
    over=[(0, two(elbowR=(-.6, .2, -.8), elbowL=(.6, .2, -.8)))] + turning(8, 0, 19.4, .33, 55, 14, .25, -.4, 23.5, .45) +
         [(.62, dict(turned(65, handR=(0, -.74, -.3), bladeR=(0, -1, .1), edgeR=(1, 0, 0)))), (1.0, dict(GUARD)), (1.5, dict(GUARD))])
# the cut that carries him out of reach: a hop back with the blade drawn across in front of him
KATANA['Katana_Fade'] = dict(impact=.18, length=1.15, scale=.75, steps=[(0, 0), (.06, 0), (.28, -1.1), (.36, -1.15), (.6, -1.2), (1.15, -1.2)],
    body=[(0, 'Dodge_back_RM', 7, 0), (.06, 'Dodge_back_RM', 9, 0), (.28, 'Dodge_back_RM', 16, 0), (.5, 'Dodge_back_RM', 21, 0), (.75, 'Dodge_back_RM', 26, 0), (1.15, 'Idle_Sword', 0, None)],
    over=[(0, two(lift=0, tuck=0, addchestR=(0, 0, 0), handR=(.1, -.5, -.3), bladeR=(.3, -.5, .8), edgeR=(-.5, -.7, -.3))), (.07, dict(addchestR=(0, 0, 24), handR=(.42, -.34, .1), bladeR=(.75, .6, .3), edgeR=(.6, -.75, 0))),
          (.13, dict(lift=.1, tuck=.05, handR=(.32, -.62, .02), bladeR=(.95, -.3, .15), edgeR=(-.3, -.95, 0))), (.18, dict(lift=.13, tuck=.08, addchestR=(6, 0, -6), handR=(-.02, -.86, -.06), bladeR=(.1, -1, .02), edgeR=(-1, -.1, 0))),
          (.26, dict(lift=.03, tuck=.02, addchestR=(8, 0, -26), handR=(-.5, -.5, -.2), bladeR=(-1, -.15, -.1), edgeR=(-.1, 1, 0))), (.3, dict(lift=0, tuck=0)), (.48, dict(handR=(-.5, -.45, -.25), bladeR=(-.95, .1, -.1))), (.78, dict(addchestR=(0, 0, 0), **GUARD)), (1.15, dict(GUARD))])
# the low hold before the draw: the blade back at the left hip, the weight down and forward
IAI = dict(handR=(.2, -.3, -.78), bladeR=(.35, .9, -.12), edgeR=(.9, -.35, 0), addhips=(0, -.03, -.13), addchestR=(12, 0, 26), addheadR=(-8, 0, -26))
KATANA['Katana_Iai'] = dict(length=62 / 30, loop=True, body=[(0, 'Idle_Sword', 0, 0), (62 / 30, 'Idle_Sword', 62, 0)],
    over=[(0, two(**IAI)), (1.03, dict(handR=(.2, -.3, -.8), addhips=(0, -.03, -.145))), (62 / 30, dict(handR=(.2, -.3, -.78), addhips=(0, -.03, -.13)))])
# across through the wound, then down through the same spot
KATANA['Katana_Rend'] = dict(impact=.31, length=1.6, scale=.7,
    body=[(0, 'Sword_Regular_B', 1.4, 0), (.18, 'Sword_Regular_B', 7.4, 0), (.27, 'Sword_Regular_B', 11.5, 0), (.33, 'Sword_Attack_RM', 11.8, None), (.43, 'Sword_Attack_RM', 15.5, None), (.53, 'Sword_Attack_RM', 18.4, None), (.85, 'Sword_Attack_RM', 25, None), (1.35, 'Sword_Attack_RM', 43, None), (1.6, 'Idle_Sword', 0, None)],
    over=[(0, two(handR=(.1, -.5, -.3), bladeR=(.3, -.5, .8), edgeR=(-.5, -.7, -.3))), (.09, dict(handR=(.42, -.3, -.02), bladeR=(.75, .6, .2), edgeR=(.6, -.75, 0))), (.14, dict(handR=(.34, -.6, -.08), bladeR=(.95, -.3, .1), edgeR=(-.3, -.95, 0))), (.18, dict(handR=(-.02, -.86, -.12), bladeR=(.1, -1, .02), edgeR=(-1, -.1, 0))),
          (.235, dict(handR=(-.5, -.45, .05), bladeR=(-1, -.1, .25), edgeR=(-.1, 1, 0))), (.3, dict(handR=(-.32, -.1, .5), bladeR=(-.6, .5, .6), edgeR=(.1, -.8, .55))), (.35, dict(handR=(-.04, -.22, .64), bladeR=(-.05, .25, 1), edgeR=(0, -1, .25), addchestR=(-8, 0, 0))),
          (.43, dict(handR=(0, -.86, -.08), bladeR=(0, -1, .1), edgeR=(0, -.1, -1), addchestR=(8, 0, 0))), (.51, dict(handR=(.04, -.66, -.66), bladeR=(.06, -.86, -.5), edgeR=(0, .5, -.86))), (.85, dict(handR=(.04, -.62, -.68), addchestR=(4, 0, 0))), (1.3, dict(addchestR=(0, 0, 0), **GUARD)), (1.6, dict(GUARD))])


# ---------------------------------------------------------------- lance and tower shield
# The body is a captured straight from a deep fighting stance: the rear hip and shoulder drive the arm. The lance stays level
# and its point on the target the whole way; the shield stays up.
LANCE_UP = dict(wr=1, wl=1, handR=(-.16, .12, -.72), bladeR=(.05, -1, .1), edgeR=(0, .1, 1), elbowR=(-.5, .9, .1), handL=(.05, -.62, -.18), **AWAY)
def jab(impact, length, back, out, f=9.5, hold=.12, drive=(0, -.13, -.05), yaw=12):
    return dict(impact=impact, length=length, scale=1,
        body=[(0, 'Fighting Right Jab', 1, 0), (impact * .45, 'Fighting Right Jab', 3, 0), (impact, 'Fighting Right Jab', f, 0), (impact + hold, 'Fighting Right Jab', 13, 0), (impact + .42, 'Fighting Right Jab', 22, 0), (length, 'Fighting Idle', 0, None)],
        over=[(0, dict(LANCE_UP, addhips=(0, 0, 0), addchestR=(0, 0, 0))), (impact * .45, dict(addhips=(0, .05, -.02), addchestR=(0, 0, -yaw), **back)), (impact, dict(addhips=drive, addchestR=(5, 0, yaw * .6), **out)),
              (impact + hold, dict(addhips=tuple(x * .9 for x in drive))), (impact + .38, dict(LANCE_UP, addhips=(0, 0, 0), addchestR=(0, 0, 0))), (length, dict(LANCE_UP))])
LANCE = {
    'Lance_Idle': dict(length=50 / 30, loop=True, body=[(0, 'Fighting Idle', 0, 0), (50 / 30, 'Fighting Idle', 50, 0)], over=[(0, dict(LANCE_UP)), (50 / 30, dict(LANCE_UP))]),
    'Lance_Guard': dict(length=50 / 30, loop=True, body=[(0, 'Fighting Idle', 0, 0), (50 / 30, 'Fighting Idle', 50, 0)],
        over=[(0, dict(LANCE_UP, handL=(-.16, -.6, .0), addhips=(0, .02, -.09), addchestR=(8, 0, -8))), (50 / 30, dict())]),
    'Lance_Thrust': jab(.18, .95, dict(handR=(-.2, .4, -.55), bladeR=(.06, -1, .04)), dict(handR=(.12, -.95, -.12), bladeR=(.02, -1, .03), elbowR=(-.6, .3, -.5))),
    'Lance_High_Thrust': jab(.2, 1.0, dict(handR=(-.3, .28, -.1), bladeR=(.08, -1, .28), elbowR=(-.6, .8, .5)), dict(handR=(.1, -.82, .46), bladeR=(.03, -.9, .42), elbowR=(-.7, .3, 0)), drive=(0, -.1, .02)),
    # the third one: a full lunge behind the point
    'Lance_Drive': dict(impact=.205, length=1.15, scale=.55,
        body=[(0, 'Sword_Regular_A', 2.0, 0), (.1, 'Sword_Regular_B', 4.5, None), (.205, 'Sword_Regular_B', 7.6, None), (.31, 'Sword_Regular_B', 11, None), (.42, 'Sword_Regular_B_Rec', 6, None), (.85, 'Sword_Regular_B_Rec', 21, None), (1.15, 'Fighting Idle', 0, None)],
        over=[(0, dict(LANCE_UP, addchestR=(0, 0, 0), addheadR=(0, 0, 0))), (.09, dict(handR=(-.2, .42, -.5), bladeR=(.06, -1, .04), addchestR=(0, 0, -14))), (.205, dict(handR=(.1, -.97, -.05), bladeR=(.02, -1, .03), elbowR=(-.6, .3, -.5), addchestR=(-6, 0, 8), addheadR=(-18, 0, 0))),
              (.38, dict(handR=(.1, -.93, -.08))), (.75, dict(LANCE_UP, addchestR=(0, 0, 0), addheadR=(0, 0, 0))), (1.15, dict(LANCE_UP))]),
    # the shaft swung flat from the left all the way out to the right
    'Lance_Sweep': dict(impact=.28, length=1.35, scale=.5,
        body=[(0, 'Sword_Regular_B', 1.4, 0), (.28, 'Sword_Regular_B', 7.4, 0), (.44, 'Sword_Regular_B', 13, 0), (.53, 'Sword_Regular_B_Rec', 6, None), (1.05, 'Sword_Regular_B_Rec', 21, None), (1.35, 'Fighting Idle', 0, None)],
        over=[(0, dict(LANCE_UP)), (.15, dict(handR=(.5, -.35, -.3), bladeR=(1, .25, .1), edgeR=(0, 0, 1), elbowR=(-.3, -.5, -.6))), (.22, dict(handR=(.4, -.7, -.22), bladeR=(.9, -.7, .04))), (.28, dict(handR=(.02, -.93, -.16), bladeR=(.05, -1, 0), elbowR=(-.7, .2, -.5))),
              (.38, dict(handR=(-.72, -.5, -.18), bladeR=(-1, -.1, 0), elbowR=(-.6, .6, -.5))), (.6, dict(handR=(-.7, -.4, -.25), bladeR=(-1, -.05, .03))), (1.0, dict(LANCE_UP)), (1.35, dict(LANCE_UP))]),
}
R0, R1 = dict(handR=(-.2, .38, -.5), bladeR=(.06, -1, .04)), dict(handR=(.12, -.95, -.1), bladeR=(.02, -1, .02), elbowR=(-.6, .3, -.5))
LANCE['Lance_Rend'] = dict(impact=.43, length=1.45, scale=1,
    body=[(0, 'Fighting Right Jab', 1, 0), (.13, 'Fighting Right Jab', 3, 0), (.24, 'Fighting Right Jab', 9.5, 0), (.33, 'Fighting Right Jab', 4.5, 0), (.43, 'Fighting Right Jab', 9.5, 0), (.52, 'Fighting Right Jab', 4, 0), (.63, 'Fighting Right Jab', 10, 0), (.8, 'Fighting Right Jab', 13, 0), (1.1, 'Fighting Right Jab', 22, 0), (1.45, 'Fighting Idle', 0, None)],
    over=[(0, dict(LANCE_UP, addhips=(0, 0, 0), addchestR=(0, 0, 0))), (.13, dict(R0, addhips=(0, .05, -.03), addchestR=(4, 0, -12))), (.24, dict(R1, addhips=(0, -.1, -.06), addchestR=(8, 0, 6))), (.33, dict(R0, addhips=(0, -.02, -.06), addchestR=(6, 0, -10))), (.43, dict(R1, addhips=(0, -.13, -.07), addchestR=(10, 0, 6))),
          (.52, dict(R0, addhips=(0, -.02, -.08), addchestR=(8, 0, -14))), (.63, dict(R1, addhips=(0, -.2, -.12), addchestR=(14, 0, 8))), (.82, dict(addhips=(0, -.18, -.11))), (1.15, dict(LANCE_UP, addhips=(0, 0, 0), addchestR=(0, 0, 0))), (1.45, dict(LANCE_UP))])


# ---------------------------------------------------------------- bow
# The body of a captured archer side-on, set into a wide, low stance. The string hand sits on the line behind the bow hand, so
# the arrow always lies along the aim; the loose throws that hand back, then it goes over the shoulder for the next arrow.
# (World Archery's guide to recurve technique, and the university club notes on follow-through: the bow goes up first and is
# pushed while the string is pulled with the back elbow; the string hand ends under the jaw; at the loose the fingers open, the
# hand runs straight back beside the neck, the bow hand stays pressed at the target, the bow jumps forward, all else is still.)
BOW_AT = (-.045, 0, .035)      # the bow hand from its shoulder (arm lengths), apart from the push: the arrow passes under the jaw
def aimed(pitch=0, cant=0, string=.6, push=.96, **k):
    p, c = math.radians(pitch), math.radians(cant)
    aim = Vector((0, -math.cos(p), math.sin(p))); over = Vector((0, math.sin(p), math.cos(p))); up = Quaternion(aim, -c) @ over
    return dict(dict(wl=1, wr=1, ws=1, wq=0, pull=0, shake=0, string=string, off=(0, 0, 0), line=tuple(aim), handL=tuple(aim * push + Vector(BOW_AT)), bladeL=tuple(up), edgeL=tuple(aim), elbowL=(.9, .2, -.5), elbowR=tuple(Vector((-1.1, 0, 0)) - aim + over * .65)), **k)
def back(f, lean=0, **k):
    """The back's share of the draw (1 = anchored): the chest turned side-on, so that the drawing forearm lies behind the arrow."""
    return dict(dict(addspineR=(0, 0, -13 * f), addchestR=(lean, 0, -30 * f)), **k)
ARCHER = dict(addheadR=(0, 0, 0), wf=1, ankleL=(.05, -.3, 0), ankleR=(-.06, .27, 0), addhips=(0, .03, -.1), lift=0)
LOW = dict(ARCHER, addhips=(0, .04, -.16))
WL, WR = (.07, -.42, 0), (-.08, .4, 0)          # the wide stance's feet
# the quiver's mouth from the right shoulder joint, and the way the arrows lie in it (both as the chest has them, in metres)
QUIVER_MOUTH, QUIVER_AXIS = (-.09, .205, .225), (-.3, .21, .93)
def loosed(pitch=0, cant=0, far=.86, **k): return dict(aimed(pitch, cant, far), **k)
def tipped(pitch, cant, lean, push=.98):
    """The bow let go of by the string: the arm stays at the target, the upper limb falls forward."""
    o = aimed(pitch, cant); p = math.radians(pitch); aim = Vector((0, -math.cos(p), math.sin(p)))
    return dict(handL=tuple(aim * push + Vector(BOW_AT)), bladeL=tuple((Vector(o['bladeL']) + aim * lean).normalized()), edgeL=tuple((aim - Vector(o['bladeL']) * lean).normalized()))
def after(t, pitch=0, cant=0, hips=(0, .03, -.1), lean=0):
    """What follows a loose: the hand runs back beside the neck, the bow jumps forward, one beat of stillness; then the hand
    goes over the shoulder to the quiver, draws the next arrow out of it and lays it on the string."""
    x, y, z = hips; low = lambda p, c: {q: v for q, v in aimed(p, c).items() if q.endswith('L')}
    return [(t + .035, dict(loosed(pitch, cant, .77, off=(-.03, 0, -.004)), **back(1.12, lean), addhips=(x, y - .012, z), **tipped(pitch, cant, .05, .97))),
            (t + .09, dict(loosed(pitch, cant, .86, off=(-.06, 0, -.012)), **back(1.25, lean), addhips=(x, y - .02, z + .012), **tipped(pitch, cant, .2))),
            (t + .17, dict(loosed(pitch, cant, .885, off=(-.065, 0, -.02)), **back(1.22, lean), addhips=(x, y - .006, z + .004), **tipped(pitch * .95, cant * .9, .3))),
            (t + .24, dict(loosed(pitch * .9, cant * .8, .875, off=(-.07, 0, -.01)), **back(1.1, lean * .8), addhips=(x, y, z), **tipped(pitch * .85, cant * .8, .24))),
            (t + .38, dict(ws=0, wq=1, pull=.02, elbowR=(-.9, .25, .9), addspineR=(0, 0, -5), addchestR=(-4, 3, -8), addheadR=(3, 0, 4), addhips=(x - .012, y + .02, z - .008), **low(-10, 14))),
            (t + .44, dict(pull=0, addchestR=(-5, 4, -5), **low(-15, 20))),
            (t + .56, dict(pull=.3, elbowR=(-.9, -.15, .7), addspineR=(0, 0, 0), addchestR=(-1, 2, 4), **low(-20, 24))),
            (t + .66, dict(wq=0, ws=0, handR=(.1, -.3, .34), bladeR=(.5, .35, .8), edgeR=(.1, -.85, -.5), elbowR=(-1, -.1, .1), addchestR=(4, 0, 13), addheadR=(-3, 0, -2), addhips=(x + .008, y + .008, z - .012), **low(-22, 22))),
            (t + .78, dict(aimed(-20, 20, .2), elbowR=(-.9, .4, -.1), addchestR=(6, 0, 14), addheadR=(-4, 0, -4), addhips=(x, y, z - .01)))]
def bow(impact, length, keys, body=None, **k):
    return dict(dict(impact=impact, length=length, steps=[(0, 0), (length, 0)], body=body or [(0, 'Bow Pull Back', 33, 0), (length, 'Bow Pull Back', 33, 0)], over=keys), **k)
def drawing(anchor, length):
    """The captured draw: both arms up in front, then the chest opens as the string comes back; square again for the next arrow."""
    a = [(0, 'Bow Pull Back', 21, 0), (anchor, 'Bow Pull Back', 32, 0), (anchor + .3, 'Bow Pull Back', 33, 0)]
    return a + [(anchor + .7, 'Bow Pull Back', 27, 0), (length, 'Bow Pull Back', 24, 0)] if length > anchor + .9 else a
# lowered: the bow across the front knee, an arrow already on the string; the feet stay where they shoot from
HOLD = dict(ARCHER, **aimed(-52, 42, .17, handL=(-.02, -.62, -.66), elbowL=(.9, .1, -.4), elbowR=(-.5, 1, .9), addspineR=(0, 0, 0), addchestR=(10, 0, 9), addheadR=(-6, 0, -3)))
BOW = {
    'Bow_Idle': dict(length=2.4, loop=True, body=[(0, 'Bow Pull Back', 24, 0), (2.4, 'Bow Pull Back', 24, 0)],
        over=[(0, dict(HOLD)), (.7, dict(addhips=(.014, .032, -.108))), (1.1, dict(handL=(-.02, -.62, -.685), addhips=(.008, .036, -.12), addchestR=(12.5, .5, 9))), (1.8, dict(addhips=(-.01, .03, -.108), addchestR=(11, -.5, 9))), (2.4, dict(HOLD))]),
    # the bow comes up first, the push and the pull meet on the way; anchored, the back goes on working until the loose
    'Bow_Draw': dict(length=1.2, loop=False, steps=[(0, 0), (1.2, 0)], body=[(0, 'Bow Pull Back', 21, 0), (.12, 'Bow Pull Back', 23, 0), (.4, 'Bow Pull Back', 32, 0), (1.2, 'Bow Pull Back', 34, 0)],
        over=[(0, dict(ARCHER, **aimed(-16, 20, .2, .8), **back(0, 5, addchestR=(5, 0, 12)))), (.13, dict(aimed(5, 8, .28, .9), **back(0, addchestR=(0, 0, 7)), addhips=(0, .015, -.085))), (.27, dict(aimed(3, 3, .5, .94), **back(.45), addhips=(0, .03, -.1))), (.4, dict(aimed(0, 0, .665), **back(.9), addhips=(0, .045, -.115))),
              (.5, dict(aimed(0, 0, .69), **back(1), addhips=(0, .05, -.12))), (.85, dict(aimed(0, 0, .70), shake=.0012, **back(1.03))), (1.2, dict(aimed(0, 0, .71), shake=.0028, addhips=(0, .055, -.125), **back(1.08)))]),
    'Bow_Shoot': bow(.1, 1.45, [(0, dict(ARCHER, **aimed(0, 0, .69), **dict(back(1), addhips=(0, .048, -.118)))), (.08, dict(aimed(0, 0, .72), **back(1.08)))] + after(.1) + [(1.15, dict(HOLD)), (1.45, dict(HOLD))], body=drawing(.1, 1.45)),
    # three arrows from a bow laid flat
    'Bow_Power_Shoot': bow(.14, 1.5, [(0, dict(ARCHER, **aimed(-4, 30, .3, .88), **back(0, addchestR=(2, 0, 7)))), (.1, dict(LOW, **aimed(0, 72, .7), **back(1, 2))), (.13, dict(aimed(0, 74, .72), **back(1.06, 2)))] + after(.14, 0, 74, (0, .04, -.15)) + [(1.2, dict(HOLD)), (1.5, dict(HOLD))], body=drawing(.14, 1.5)),
    # high into the air: the whole body leans back under the bow
    'Bow_Arc_Shoot': bow(.3, 1.65, [(0, dict(ARCHER, **aimed(5, 5, .25, .85), **back(0, addchestR=(0, 0, 7)))), (.22, dict(aimed(54, 0, .69), addhips=(0, .1, -.1), **back(.95, -20))), (.285, dict(aimed(56, 0, .72), **back(1.05, -22)))] + after(.3, 56, 0, (0, .1, -.1), -22) + [(1.36, dict(HOLD)), (1.65, dict(HOLD))], body=drawing(.24, 1.65)),
    # everything he has into one arrow: down low, the bow bent to the limit, thrown back by the loose
    'Bow_Piercer': bow(.75, 2.25, [(0, dict(ARCHER, **aimed(-6, 20, .25, .85), **back(0, addchestR=(4, 0, 9)))), (.08, dict(ankleL=(.06, -.36, .07))), (.16, dict(ankleL=WL)), (.2, dict(ankleR=ARCHER['ankleR'])), (.3, dict(aimed(0, 30, .62), ankleR=(-.07, .34, .05), addhips=(0, .05, -.17), **back(.7))),
          (.38, dict(ankleR=WR)), (.55, dict(aimed(0, 34, .72), shake=.0015, addhips=(0, .09, -.23), **back(1.05))), (.64, dict(aimed(0, 34, .73), shake=.003, addhips=(0, .1, -.235))), (.735, dict(aimed(0, 34, .745), shake=.0045, addhips=(0, .11, -.24), lift=0, **back(1.15))), (.8, dict(loosed(4, 34, .84, off=(-.05, 0, -.01)), lift=.05, **back(1.25))), (.92, dict(loosed(3, 32, .88, off=(-.065, 0, -.02)), lift=0))]
        + [(t + .17, k) for t, k in after(.75, 0, 34, (0, .08, -.19))[1:]] + [(1.72, dict(ankleL=WL, ankleR=WR, addhips=(0, .06, -.18))), (1.8, dict(ankleL=(.06, -.36, .06))), (1.88, dict(ankleL=ARCHER['ankleL'], ankleR=WR)), (1.96, dict(ankleR=(-.07, .33, .05))), (2.08, dict(HOLD)), (2.25, dict(HOLD))], steps=[(0, 0), (.76, 0), (.92, -.34), (2.25, -.34)], body=drawing(.4, .5)),
    'Bow_Tracer': bow(.32, 1.65, [(0, dict(ARCHER, **aimed(-6, 15, .25, .85), **back(0, addchestR=(4, 0, 9)))), (.22, dict(LOW, **aimed(0, 22, .69), **back(1))), (.3, dict(aimed(0, 24, .73), shake=.0015, **back(1.1)))] + after(.32, 0, 24, (0, .04, -.15)) + [(1.38, dict(HOLD)), (1.65, dict(HOLD))], body=drawing(.24, 1.65)),
}
# walking with the bow drawn: captured steps (forward, back, aside) under a chest that stays side-on to the target
UPPER = dict(aimed(0, 0, .69), **back(1), addheadR=(0, 0, 0))
def walking(length, **g): return dict(length=length, loop=True, gait=g, body=[(0, 'Bow Pull Back', 33, 0), (length, 'Bow Pull Back', 33, 0)], over=[(0, dict(UPPER)), (length, dict(UPPER))])
BOW.update({
    'Bow_Aim_Walk': walking(1.0, cap='Walk', bob=.45, drop=-.06, lift=.6),
    'Bow_Aim_Back': walking(.92, cap='Walk', rev=True, stride=.9, bob=.45, drop=-.05, lift=.7),
    # aside: the archer stands side-on, so to the right the legs walk on and to the left they walk back, the hips turned with the chest
    'Bow_Aim_Right': walking(.92, cap='Walk', stride=.9, turn=-88, face=.55, bob=.45, drop=-.06, lift=.65),
    'Bow_Aim_Left': walking(.92, cap='Walk', rev=True, stride=.9, turn=-88, face=.55, bob=.45, drop=-.06, lift=.65),
    'Bow_Aim_FR': walking(.92, cap='Walk', stride=.9, turn=-45, face=.8, bob=.45, drop=-.06, lift=.65),
    'Bow_Aim_BL': walking(.92, cap='Walk', rev=True, stride=.9, turn=-45, face=.8, bob=.45, drop=-.06, lift=.65),
    'Bow_Aim_FL': walking(.92, cap='Walk', stride=.9, turn=45, face=-.25, bob=.45, drop=-.06, lift=.65),
    'Bow_Aim_BR': walking(.92, cap='Walk', rev=True, stride=.9, turn=45, face=-.25, bob=.45, drop=-.06, lift=.65),
})
# the quick step (aside, back, or in toward the prey: the back hop played the other way round) with the bow half drawn
for S_, cap, lean, tilt in (('L', 'Dodge_left', 4, -5), ('R', 'Dodge_right', 4, 5), ('B', 'Dodge_back', -5, 0), ('F', 'Dodge_back', 12, 0)):
    U = dict(aimed(-6, 12, .3), **back(0, addchestR=(2, 0, 2)), addheadR=(0, 0, 0)); M_ = dict(aimed(-2, 8, .42), **back(.2, addchestR=(lean, tilt, -6)))
    BOW['Bow_Step_' + S_] = dict(length=.6, steps=[(0, 0), (.6, 0)], gait=dict(cap=cap, loop=False, frames=18, bob=.8, drop=-.02, yaw=-20, toe=-15, rev=S_ == 'F'), body=[(0, 'Bow Pull Back', 30, 0), (.6, 'Bow Pull Back', 32, 0)], over=[(0, U), (.22, M_), (.45, dict(aimed(-2, 4, .5), **back(.4))), (.6, dict(aimed(0, 0, .58), **back(.6)))])


# ---------------------------------------------------------------- rend, and a blow caught on the shield
SWORD['SnS_Rend'] = dict(impact=.35, length=1.75, scale=.6,
    body=[(0, 'Sword_Regular_A', 1.2, 0), (.2, 'Sword_Regular_A', 6.8, 0), (.27, 'Sword_Regular_A', 9.5, 0), (.31, 'Sword_Regular_B', 3.6, None), (.4, 'Sword_Regular_B', 7.4, None), (.48, 'Sword_Regular_B', 11, None),
          (.53, 'Sword_Attack_RM', 12.2, None), (.62, 'Sword_Attack_RM', 15.5, None), (.71, 'Sword_Attack_RM', 18.4, None), (1.0, 'Sword_Attack_RM', 25, None), (1.5, 'Sword_Attack_RM', 43, None), (1.75, 'Idle_Sword', 0, None)])
G = dict(wl=1, handL=(-.22, -.62, -.02), **AWAY)
SWORD['Block_Hit'] = dict(length=.5, steps=[(0, 0), (.5, 0)], body=[(0, 'Idle_Sword', 0, 0), (.5, 'Idle_Sword', 15, 0)],
    over=[(0, dict(G, addhips=(0, 0, 0), addchestR=(0, 0, 0), addheadR=(0, 0, 0))), (.07, dict(handL=(-.16, -.34, .04), bladeL=(0, -1, .25), addhips=(0, .13, -.07), addchestR=(-9, 0, 10), addheadR=(8, 0, -6))), (.2, dict(handL=(-.18, -.42, .02), addhips=(0, .1, -.08), addchestR=(-4, 0, 6), addheadR=(3, 0, -3))),
          (.5, dict(G, addhips=(0, 0, 0), addchestR=(0, 0, 0), addheadR=(0, 0, 0)))])

LG = dict(LANCE_UP, handL=(-.16, -.6, .0))
LANCE['Lance_Block_Hit'] = dict(length=.5, steps=[(0, 0), (.5, 0)], body=[(0, 'Fighting Idle', 0, 0), (.5, 'Fighting Idle', 15, 0)],
    over=[(0, dict(LG, addhips=(0, .02, -.09), addchestR=(8, 0, -8), addheadR=(0, 0, 0))), (.07, dict(handL=(-.12, -.36, .05), bladeL=(0, -1, .2), addhips=(0, .15, -.13), addchestR=(-3, 0, 4), addheadR=(8, 0, -5))), (.2, dict(handL=(-.14, -.44, .03), addhips=(0, .11, -.13), addchestR=(2, 0, 0), addheadR=(3, 0, -2))),
          (.5, dict(LG, addhips=(0, .02, -.09), addchestR=(8, 0, -8), addheadR=(0, 0, 0)))])


# ---------------------------------------------------------------- struck, knocked down, out of the way (Claude, 2027-01-01)
# One body for every weapon and the arms of each: _S sword and shield, _K katana (both hands), _L lance and tower shield,
# _B bow, _N nothing drawn. The game pushes a struck hunter itself (HunterController.Push): `steps` is that same push, so the
# feet stay on the ground until they step.
def pushed(v, T, L):
    """A push of v m/s that dies out in T seconds: metres backward along the clip."""
    return [(0, 0)] + [(round(T * i / 5, 3), round(-(v * T * i / 5 - v / (2 * T) * (T * i / 5) ** 2), 3)) for i in range(1, 6)] + [(L, round(-v * T / 2, 3))]
BOWARM = {q: HOLD[q] for q in ('handL', 'bladeL', 'edgeL', 'elbowL')}
TUCK = dict(inb=1, wr=1, handR=(.02, -.5, -.42), bladeR=(-1, -.12, .18), edgeR=(-.18, 0, -1), elbowR=(-.9, .2, -.4))      # the blade out to the side, along the axis the body turns about
OFFSTRING = dict({q: HOLD[q] for q in ('wq', 'pull', 'string', 'off', 'line')}, ws=0)        # the drawing hand away from the string
ARMS = {        # ready, the jolt of a blow, rolled up, a dash, ears covered
    'S': dict(ready=dict(inb=0, wr=0, wl=0, **AWAY), jolt=dict(wr=.35, handR=(-.35, -.2, -.45), bladeR=(-.5, -.2, .9), edgeR=(0, -1, -.2), elbowR=(-.9, .5, -.3), wl=.35, handL=(.3, -.3, -.1)),
              tuck=dict(TUCK, wl=1, handL=(-.2, -.5, -.3), bladeL=(.1, -1, .1), edgeL=(0, .1, 1), elbowL=(.9, .1, -.4)),
              dash=dict(inb=.5, wr=1, handR=(-.3, .05, -.62), bladeR=(-.45, -.75, .1), edgeR=(0, 0, -1), elbowR=(-.6, .8, 0), wl=1, handL=(-.12, -.58, -.12)),
              ears=dict(inb=1, wr=1, handR=(.14, -.14, .42), bladeR=(-.35, .55, .8), edgeR=(-.6, -.6, .2), elbowR=(-1, -.5, .1), wl=1, handL=(-.22, -.42, .32), bladeL=(-.1, -1, .25), edgeL=(0, .25, 1))),
    'K': dict(ready=dict(two(**GUARD), inb=0), jolt=two(handR=(-.05, -.36, -.3), bladeR=(-.45, -.05, .9), edgeR=(0, -1, -.05)),
              tuck=dict(TUCK, mid=False, twohand=False, wl=1, handL=(-.1, -.5, -.3), bladeL=(-1, 0, 0), edgeL=(0, 0, -1), elbowL=(.9, .2, -.4)),
              dash=two(inb=.5, handR=(-.16, -.3, -.6), bladeR=(-.35, -.55, .75), edgeR=(0, -.8, -.6)),
              ears=dict(inb=1, mid=False, twohand=False, wr=1, handR=(.14, -.14, .42), bladeR=(-.45, .55, .75), edgeR=(-.6, -.6, .2), elbowR=(-1, -.5, .1), wl=1, handL=(-.14, -.1, .42), bladeL=(0, 0, 1), edgeL=(-1, 0, 0), elbowL=(1, -.5, .1))),
    'L': dict(ready=dict(LANCE_UP, inb=0), jolt=dict(handR=(-.3, .22, -.55), bladeR=(-.1, -1, .38), handL=(.16, -.36, -.05), bladeL=(.2, -1, .2), edgeL=(0, .2, 1)),
              tuck=dict(TUCK, wl=1, handL=(-.15, -.45, -.2), bladeL=(.1, -1, .1), edgeL=(0, .1, 1)),
              dash=dict(LANCE_UP, inb=.25, handR=(-.16, .16, -.6), bladeR=(.04, -1, .16)),
              ears=dict(inb=0, wr=1, handR=(-.3, -.3, -.3), bladeR=(-.05, -.12, 1), edgeR=(0, -1, -.1), elbowR=(-1, .3, -.4), wl=1, handL=(-.2, -.42, .25), bladeL=(-.05, -1, .2), edgeL=(0, .2, 1))),
    'B': dict(ready=dict({q: HOLD[q] for q in ('wl', 'wr', 'ws', 'wq', 'pull', 'string', 'off', 'line', 'handL', 'bladeL', 'edgeL', 'elbowL', 'elbowR')}, inb=0),          # as he stands ready: the arrow on the string, both low
              jolt=dict(OFFSTRING, wr=0, wl=1, handL=(.35, -.45, -.3), bladeL=(.25, -.2, 1), edgeL=(.3, -1, -.1)),
              tuck=dict(OFFSTRING, inb=1, wl=1, handL=(.05, -.5, -.3), bladeL=(1, -.1, .2), edgeL=(0, -1, 0), elbowL=(.9, .2, -.4), wr=1, handR=(.05, -.5, -.35), bladeR=(0, -.3, 1), edgeR=(0, -1, -.3), elbowR=(-.9, .2, -.4)),
              dash=dict(wl=1), ears=dict(OFFSTRING, inb=1, wl=1, handL=(-.05, -.35, .1), bladeL=(.5, .2, .9), edgeL=(.4, -1, 0), elbowL=(1, -.2, -.3), wr=1, handR=(.14, -.1, .42), bladeR=(0, 0, 1), edgeR=(1, 0, 0), elbowR=(-1, -.5, .1))),
    'N': dict(ready=dict(inb=0, wr=0, wl=0), jolt=dict(), tuck=dict(), dash=dict(),
              ears=dict(inb=1, wr=1, handR=(.14, -.1, .42), bladeR=(0, 0, 1), edgeR=(1, 0, 0), elbowR=(-1, -.5, .1), wl=1, handL=(-.14, -.1, .42), bladeL=(0, 0, 1), edgeL=(-1, 0, 0), elbowL=(1, -.5, .1))),
}
STILL = dict(addhips=(0, 0, 0), addspineR=(0, 0, 0), addchestR=(0, 0, 0), addheadR=(0, 0, 0))
REACT = {}
for W_, A_ in ARMS.items():
    rest = 'Fighting Idle' if W_ == 'L' else 'Idle_Sword'; LIE = .11 if W_ == 'B' else 0       # on his back he lies on the quiver
    # a blow that stings: the chest is thrown back and round, the rear foot catches him, he is back behind the weapon at once
    REACT['Hunt_Flinch_' + W_] = dict(length=.7, planted=True, steps=pushed(2.5, .2, .7), body=[(0, 'Idle_Shield_Break', 1.5, 0), (.08, 'Idle_Shield_Break', 6, 0), (.2, 'Idle_Shield_Break', 11, 0), (.4, 'Idle_Shield_Break', 19, 0), (.7, rest, 0, 0)],
        over=[(0, dict(A_['ready'], stepB=(0, 0, 0), stepF=(0, 0, 0), **STILL)), (.07, dict(A_['jolt'], stepB=(0, .1, .09), addhips=(0, .05, -.07), addspineR=(-5, 0, 6), addchestR=(-6, 3, 9), addheadR=(7, 0, -8))), (.14, dict(stepB=(0, .26, 0), addhips=(0, .03, -.1))),
              (.24, dict(stepB=(0, .28, 0), addhips=(0, .0, -.09), addspineR=(6, 0, 2), addchestR=(4, 0, 2), addheadR=(-4, 0, -2))), (.32, dict(stepF=(0, .12, .06))), (.4, dict(stepF=(0, .25, 0), addhips=(0, 0, -.05))), (.5, dict(A_['ready'], stepB=(0, .25, .02))), (.58, dict(stepB=(0, .25, 0), **STILL)), (.7, dict())])
    # a heavy one: lifted off the front foot, two long steps back to stay up, the head coming up last
    REACT['Hunt_Reel_' + W_] = dict(length=.95, planted=True, steps=pushed(4, .3, .95), body=[(0, 'Idle_Shield_Break', 2, 0), (.1, 'Idle_Shield_Break', 7, 0), (.3, 'Idle_Shield_Break', 10, 0), (.6, 'Idle_Shield_Break', 20, 0), (.95, rest, 0, 0)],
        over=[(0, dict(A_['ready'], stepB=(0, 0, 0), stepF=(0, 0, 0), **STILL)), (.07, dict(A_['jolt'], stepB=(0, .16, .14), stepF=(0, 0, .02), addhips=(0, .1, -.06), addspineR=(-12, 0, 10), addchestR=(-12, 4, 14), addheadR=(14, 0, -12))), (.16, dict(stepB=(0, .55, 0), stepF=(0, .06, .05), addhips=(0, .12, -.14), addspineR=(-8, 0, 8))),
              (.25, dict(stepF=(.03, .45, .16), addhips=(0, .04, -.15), addspineR=(8, 0, 2), addchestR=(8, 0, 2), addheadR=(8, 0, -4))), (.35, dict(stepF=(.03, .78, 0), addhips=(0, -.02, -.2), addspineR=(18, 0, -6), addchestR=(12, 0, -4), addheadR=(6, 0, 0))), (.48, dict(stepB=(0, .55, .02), stepF=(0, .78, 0), addhips=(0, 0, -.18), addheadR=(-12, 0, 0))),
              (.56, dict(stepB=(0, .64, .1), addspineR=(10, 0, 0), addchestR=(6, 0, 0))), (.64, dict(A_['ready'], stepB=(0, .6, 0), addhips=(0, 0, -.1))), (.74, dict(stepF=(0, .66, .07))), (.82, dict(stepF=(0, .6, 0), **STILL)), (.95, dict())])
    # a roar: down and away from it, ears covered, the shield up if there is one
    REACT['Hunt_Cower_' + W_] = dict(length=1.3, steps=[(0, 0), (1.3, 0)], body=[(0, 'Sword_Block', 0, 0), (.14, 'Sword_Block', 6, 0), (.85, 'Sword_Block', 17, 0), (1.15, 'Sword_Block', 27, 0), (1.3, rest, 0, 0)],
        over=[(0, dict(A_['ready'], shake=0, **STILL)), (.12, dict(A_['ears'], addhips=(0, .05, -.05), addspineR=(10, 0, 8), addchestR=(12, 0, 8), addheadR=(16, 6, 6))), (.5, dict(shake=.006, addhips=(0, .06, -.08), addheadR=(20, 8, 6))), (.9, dict(shake=.003, addheadR=(14, 4, 4))), (1.12, dict(A_['ready'], shake=0, **STILL)), (1.3, dict())])
    # off his feet, onto his back and a little way on; then up over the rear hand
    REACT['Hunt_Down_' + W_] = dict(length=1.25, air=True, steps=[(0, 0), (1.25, 0)], body=[(0, 'Hit_Knockback', 0, 0), (.1, 'Hit_Knockback', 3, 0), (.24, 'Hit_Knockback', 7, 0), (.36, 'Hit_Knockback', 10.5, 0), (.52, 'Hit_Knockback', 14, 0), (.7, 'Hit_Knockback', 17, 0), (.95, 'LayToIdle', 2, None), (1.25, 'LayToIdle', 3, None)],
        over=[(0, dict(A_['ready'], lift=0)), (.1, dict(A_['tuck'], lift=-.12)), (.3, dict(lift=-.05)), (.4, dict(lift=LIE)), (1.25, dict())])
    REACT['Hunt_GetUp_' + W_] = dict(length=1.1, steps=[(0, 0), (1.1, 0)], body=[(0, 'LayToIdle', 3, 0), (.2, 'LayToIdle', 12, 0), (.45, 'LayToIdle', 25, 0), (.68, 'LayToIdle', 36, 0), (.86, 'LayToIdle', 42, 0), (1.1, rest, 0, None)],
        over=[(0, dict(A_['tuck'], lift=LIE)), (.22, dict(lift=0)), (.4, dict()), (.72, dict(A_['ready'])), (1.1, dict())])
    # the last blow: he fights to stay up, the knees go, he falls back and lies still; the weapon falls open beside him
    REACT['Hunt_Death_' + W_] = dict(length=2.0, air=True, steps=[(0, 0), (2.0, 0)], body=[(0, 'Death_D', 1, 0), (.12, 'Death_D', 7, 0), (.55, 'Death_D', 23, 0), (.9, 'Death_D', 34, 0), (1.1, 'Death_D', 41, 0), (1.45, 'Death_D', 53, 0), (2.0, 'Death_D', 60, 0)],
        over=[(0, dict(A_['ready'], **STILL)), (.1, dict(A_['jolt'], addspineR=(-6, 0, 8), addchestR=(-8, 3, 8), addheadR=(8, 0, -8))), (.3, dict(addspineR=(8, 0, -3), addchestR=(8, 0, 0), addheadR=(14, 0, 6))), (.6, dict(A_['ready'], lift=0, addspineR=(4, 0, 0), addchestR=(4, 0, 0), addheadR=(10, 0, 8))), (.95, dict(A_['tuck'], lift=0, **STILL)), (1.15, dict(lift=LIE)), (2.0, dict())])
    if W_ in 'SKN':       # a low dive over the shoulder, round, and up on both feet; the game carries him three metres in .42 s
        REACT['Hunt_Roll_' + W_] = dict(length=.9, air=True, steps=[(0, 0), (.9, 0)], body=[(0, 'Roll', 0, 0), (.055, 'Roll', 4, 0), (.13, 'Roll', 12, 0), (.19, 'Roll', 17, 0), (.29, 'Roll', 25, 0), (.37, 'Roll', 30.5, 0), (.43, 'Roll', 33, 0), (.56, 'Roll', 40, 0), (.7, 'Roll', 46, 0), (.9, rest if W_ != 'N' else 'Idle_A', 0, None)],
            over=[(0, dict(A_['ready'], lift=0)), (.055, dict(A_['tuck'], lift=-.24)), (.13, dict(lift=-.3)), (.19, dict(lift=-.1)), (.27, dict(lift=0)), (.44, dict(lift=0)), (.6, dict(A_['ready'])), (.9, dict())])
    if W_ in 'SKL':       # the quick way out, side to side and back: low, both feet off the ground, down again at .3 s
        for D_, cap, lean in (('L', 'Dodge_left', (-9, -6, 0)), ('R', 'Dodge_right', (-9, 6, 0)), ('B', 'Dodge_back', (6, 0, 0))) + ((('F', 'Dodge_back', (14, 0, 0)),) if W_ == 'L' else ()):
            fs = (1, 4, 8, 13, 22) if D_ in 'LR' else (1, 5, 10, 16, 26) if D_ == 'B' else (20, 16, 10, 5, 0)
            REACT['Hunt_Dash_%s_%s' % (D_, W_)] = dict(length=.65, air=True, steps=[(0, 0), (.65, 0)], body=[(0, cap, fs[0], 0), (.07, cap, fs[1], 0), (.18, cap, fs[2], 0), (.3, cap, fs[3], 0), (.48, cap, fs[4], 0), (.65, rest, 0, None)],
                over=[(0, dict(A_['ready'], addspineR=(0, 0, 0), addheadR=(0, 0, 0), addhips=(0, 0, 0), lift=0)), (.07, dict(A_['dash'], addspineR=lean, addheadR=(-22, 0, 0) if D_ in 'LR' else (0, 0, 0), addhips=(0, 0, -.05))), (.18, dict(lift=.03)), (.3, dict(lift=0, addhips=(0, 0, -.07))), (.48, dict(A_['ready'], addspineR=(0, 0, 0), addheadR=(0, 0, 0), addhips=(0, 0, 0))), (.65, dict())])
    if W_ != 'N':         # round a locked foe at a jog, the chest and the weapon on it all the while: the eight ways but straight in
        for D_, turn, rev in (('L', 88, False), ('R', -88, False), ('FL', 45, False), ('FR', -45, False), ('B', 0, True), ('BL', -45, True), ('BR', 45, True)):
            REACT['Hunt_Circle_%s_%s' % (D_, W_)] = dict(length=.74, loop=True, gait=dict(cap='Jog', stride=.36, turn=turn, rev=rev, face=.62 if abs(turn) > 60 else .8, toe=0, bob=.55, drop=-.05, lift=.7 if rev else .85),
                body=[(0, rest, 0, 0), (.74, rest, 0, 0)], over=[(0, dict(A_['ready'], addspineR=(0, 0, 0), addchestR=(4 if not rev else 0, 0, -2))), (.37, dict(addchestR=(5 if not rev else 1, 0, 2))), (.74, dict(addchestR=(4 if not rev else 0, 0, -2)))])
# behind the raised shield: he slid with his legs standing still; now they walk, eight ways
for W_, hold, rest in (('S', SWORD['Blocking'], 'Idle_Sword'), ('L', LANCE['Lance_Guard'], 'Fighting Idle')):
    up = {q: v for q, v in hold['over'][0][1].items() if q not in ('lift',)}
    for D_, turn, rev in (('F', 0, False), ('L', 86, False), ('R', -86, False), ('FL', 45, False), ('FR', -45, False), ('B', 0, True), ('BL', -45, True), ('BR', 45, True)):
        REACT['Hunt_Guard_%s_%s' % (D_, W_)] = dict(length=.92, loop=True, gait=dict(cap='Walk', stride=.9, turn=turn, rev=rev, face=.55 if abs(turn) > 60 else .75, toe=0, bob=.5, drop=-.06, lift=.7), body=[(0, rest, 0, 0), (.92, rest, 0, 0)], over=[(0, dict(up)), (.92, dict(up))])
# the run and the sprint. The captures run far faster than the game does, and slowed down to its pace they floated; the old clips
# also carried the body a metre ahead of the point the game moves, so he jumped as he set off and as he stopped. Here the
# steps are shortened to what the pace asks for, at a runner's own beat, and the body is over its point.
for names_, cap, n_, L_, g in ((('Gait_Jog', 'Running_A', 'Hunt_Jog'), 'Jog', 28, .72, dict(stride=.38, lift=.75)), (('Gait_Sprint', 'Hunt_Sprint'), 'Sprint', 20, .64, dict(stride=.5, lift=.85))):
    # with the lance and the tall shield the arms do not pump (the lance swung across the shield): both stay on the foe, the chest sways a little
    A_ = ARMS['L']['ready']; REACT[('Hunt_Run_L', 'Hunt_Dart_L')[cap == 'Sprint']] = dict(length=L_, loop=True, gait=dict(cap=cap, yaw=0, toe=0, bob=.8, drop=-.02, **g), body=[(0, 'Fighting Idle', 0, 0), (L_, 'Fighting Idle', 0, 0)],
        over=[(0, dict(A_, addspineR=(6, 0, 0), addchestR=(5, 0, -5), addheadR=(-6, 0, 3))), (L_ / 2, dict(A_, addchestR=(5, 0, 5), addheadR=(-6, 0, -3))), (L_, dict(A_, addchestR=(5, 0, -5), addheadR=(-6, 0, 3)))])
    for n in names_: REACT[n] = dict(length=L_, loop=True, gait=dict(cap=cap, yaw=0, toe=0, bob=.8, drop=-.02, **g), body=[(0, cap, 0, 0), (L_, cap, n_, 0)])
# shield against claw: all his weight behind it, giving and taking a hand's breadth
SWORD['Hunt_Clash'] = dict(length=1.2, loop=True, body=[(0, 'Push', 62, 0), (.55, 'Push', 69, 0), (1.2, 'Push', 62, 0)],
    over=[(0, dict(wl=1, handL=(-.2, -.6, .05), **AWAY)), (.0, dict(wr=1, handR=(.2, -.5, -.18), bladeR=(.25, -.45, .9), edgeR=(0, -1, -.4), elbowR=(-1, .1, -.5), shake=.004, addhips=(0, 0, -.06), addspineR=(4, 0, 0))), (.3, dict(addhips=(.01, .05, -.05), handL=(-.2, -.5, .07))), (.62, dict(addhips=(0, -.05, -.09), handL=(-.2, -.66, .04), addspineR=(9, 0, -3))), (.9, dict(addhips=(-.01, .01, -.07))),
          (1.2, dict(handL=(-.2, -.6, .05), addhips=(0, 0, -.06), addspineR=(4, 0, 0)))][1:])
SWORD['Hunt_Clash']['over'][0][1].update(wl=1, handL=(-.2, -.6, .05), **AWAY)
LANCE['Hunt_Clash_L'] = dict(SWORD['Hunt_Clash'], over=[(t, dict(o, **{'handR': (-.18, .1, -.62), 'bladeR': (.06, -1, .12), 'edgeR': (0, .1, 1), 'elbowR': (-.5, .9, .1)})) for t, o in SWORD['Hunt_Clash']['over']])
# the lance charge: a sprint behind the shield, the point held still on the target while the legs run under it
LANCE['Lance_Charge'] = dict(length=.72, loop=True, gait=dict(cap='Sprint', stride=.62, yaw=-10, toe=0, bob=.9, drop=-.07, lift=1), body=[(0, 'Fighting Idle', 0, 0), (.72, 'Fighting Idle', 0, 0)],
    over=[(0, dict(LANCE_UP, handR=(-.14, .14, -.6), bladeR=(.05, -1, .02), handL=(-.12, -.6, .02), addspineR=(20, 0, 0), addchestR=(10, 0, -6), addheadR=(-20, 0, 0))), (.72, dict())])

# the katana's third spirit cut: three cuts on one breath (down to the right, back up, across), so that the wheel which ends the
# chain is its only turn
KATANA['Katana_Flurry'] = dict(impact=.34, length=1.5, scale=.6,
    body=[(0, 'Sword_Regular_B', 2.4, 0), (.16, 'Sword_Regular_B', 7.4, 0), (.22, 'Sword_Regular_B', 9.5, 0), (.27, 'Sword_Regular_A', 4, None), (.34, 'Sword_Regular_A', 6.8, None), (.4, 'Sword_Regular_A', 9, None), (.45, 'Sword_Regular_B', 4, None), (.52, 'Sword_Regular_B', 7.4, None), (.64, 'Sword_Regular_B', 12, None), (.72, 'Sword_Regular_B_Rec', 6, None), (1.2, 'Sword_Regular_B_Rec', 21, None), (1.5, 'Idle_Sword', 0, None)],
    over=[(0, two(**GUARD)), (.085, dict(handR=(.22, -.25, .5), bladeR=(.45, .5, .8), edgeR=(-.2, -.85, .6), addchestR=(-4, 0, 10))), (.125, dict(handR=(.16, -.6, .28), bladeR=(.4, -.55, .75), edgeR=(-.4, -.75, -.4))), (.16, dict(handR=(-.04, -.86, -.12), bladeR=(-.05, -1, .0), edgeR=(-.5, 0, -.85), addchestR=(6, 0, -6))),
          (.215, dict(handR=(-.4, -.45, -.62), bladeR=(-.85, -.35, -.5), edgeR=(-.45, .6, -.65))), (.26, dict(handR=(-.42, -.3, -.66), bladeR=(-.95, .1, -.35), edgeR=(.1, .9, .4))), (.3, dict(handR=(-.3, -.6, -.42), bladeR=(-.75, -.7, -.15), edgeR=(.5, -.3, .8))), (.34, dict(handR=(-.02, -.86, -.1), bladeR=(0, -1, .05), edgeR=(.6, 0, .8), addchestR=(4, 0, 6))),
          (.4, dict(handR=(.4, -.42, .3), bladeR=(.85, -.1, .6), edgeR=(.3, .9, .2))), (.445, dict(handR=(.44, -.28, .18), bladeR=(.85, .5, .3), edgeR=(.5, -.8, .1))), (.48, dict(handR=(.34, -.6, -.02), bladeR=(.95, -.3, .1), edgeR=(-.3, -.95, 0))), (.52, dict(handR=(-.02, -.86, -.12), bladeR=(.1, -1, .02), edgeR=(-1, -.1, 0), addchestR=(4, 0, -8))),
          (.6, dict(handR=(-.55, -.5, -.05), bladeR=(-1, -.1, .15), edgeR=(-.1, 1, 0))), (.8, dict(handR=(-.55, -.42, -.05), bladeR=(-.95, .25, .2), edgeR=(.25, .95, 0), addchestR=(0, 0, 0))), (1.0, dict(handR=(-.3, -.5, -.4), bladeR=(-.6, -.7, .4), edgeR=(0, -.4, -.8))), (1.25, dict(GUARD)), (1.5, dict(GUARD))])


CUTS = {'1H_Melee_Attack_Slice_Diagonal', '1H_Melee_Attack_Slice_Horizontal', '1H_Melee_Attack_Chop', 'SnS_Heavy_Chop', 'SnS_Rising_Slash', 'SnS_Spin', 'SnS_Leap_Slash', 'SnS_Rush_1', 'SnS_Rush_2', 'SnS_Rush_3',
        'SnS_Rend', '2H_Melee_Attack_Chop', 'Katana_Rise', 'Katana_Fade', 'Katana_Cross', '2H_Melee_Attack_Spinning', '2H_Melee_Attack_Spin', 'Katana_Rend', 'Katana_Flurry'}


def tables():
    out = {}
    for t in ('SWORD', 'KATANA', 'LANCE', 'BOW', 'REACT'): out.update(globals().get(t, {}))
    return out


def write_steps(path, bodies=()):
    """The game's table: each attack clip's impact and steps (StepAt there is curve() here), and each body's thigh."""
    import json
    T = tables(); D = {'bodies': list(bodies), 'clips': [{'clip': n, 'impact': T[n].get('impact', 0), 'steps': [x for p in (T[n].get('steps') or STEPS[n]) for x in p]} for n in sorted(T) if T[n].get('impact')]}
    json.dump(D, open(path, 'w'), indent=None, separators=(',', ':')); return len(D['clips'])
