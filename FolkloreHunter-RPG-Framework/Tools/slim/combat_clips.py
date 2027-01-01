# The hunters' fighting clips (Claude, 2027-01-01; Sir: "if we cant get good combating animations we cant proceed").
# Each move is cut to the game's own timing: the strike lands when the move's active window is half over, at the clip's own
# speed (moves with "steps" in content.json play at 1x, never squeezed 2x). The body comes from a captured swing (CC0), so
# hips, chest, arm and blade follow one another the way a person swings; the weapon arm, the off hand and the feet can be
# steered on top of it. The travel of the capture is kept: `steps` is the ground the hunter really covers, and the game moves
# the hunter along the same curve, so a planted foot stays planted.
#
# body : [(seconds, capture, frame, dy)]  the same capture twice in a row plays between the two frames; another capture
#        cross-fades. dy (metres forward) lines its feet up with the one before.
# steps: [(seconds, metres forward)]      where the game has the hunter at that time (written to content.json)
# over : [(seconds, {...})]               steered parts, with the weights wr (right arm), wl (left arm), wf (feet), wh (hips)
# Metres are the male's; the female's are scaled by her height.
import math
import bpy
from mathutils import Vector, Quaternion
import choreo

FPS = choreo.FPS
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
    """Smooth through the keys without overshoot (monotone cubic): the game uses the same formula (AttackDef.StepAt)."""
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


class Maker:
    def __init__(self, rig, src):
        self.rig, self.src = rig, src
        self.cache = {}

    def cap(self, name, frame):
        key = (name, round(frame, 3))
        if key not in self.cache:
            arm, act = self.src.clips[name]; f0, f1 = act.frame_range
            loop = name.startswith('Idle')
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

    def body(self, keys, t, scale):
        i = max([j for j in range(len(keys)) if keys[j][0] <= t + 1e-6] or [0])
        a = keys[i]
        if i == len(keys) - 1: return self.shifted(self.cap(a[1], a[2] + (t - a[0]) * FPS * a[1].startswith('Idle')), a[3], scale)
        b = keys[i + 1]; u = (t - a[0]) / (b[0] - a[0])
        if a[1] == b[1]:
            return self.shifted(self.cap(a[1], a[2] + (b[2] - a[2]) * u), a[3] + (b[3] - a[3]) * u, scale)
        A = self.shifted(self.cap(a[1], a[2] + (t - a[0]) * FPS), a[3], scale)
        B = self.shifted(self.cap(b[1], b[2] - (b[0] - t) * FPS if not b[1].startswith('Idle') else b[2] + 600 - (b[0] - t) * FPS), b[3], scale)
        return mix(A, B, smooth(u))

    def steer(self, P, over, t):
        O = choreo.sample(over, t)
        rig = self.rig; ka = rig.arm_len; k = rig.k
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
        if 'addhips' in O: P['hipsAt'] = P['hipsAt'] + Vector(O['addhips']) * k
        for n in ('hips', 'spine', 'chest', 'neck', 'head'):        # extra turns (pitch, roll, yaw) on top of the capture's
            if 'add' + n + 'R' in O:
                q = choreo.rot(*O['add' + n + 'R'])
                for m in ('hips', 'spine', 'chest', 'neck', 'head')[('hips', 'spine', 'chest', 'neck', 'head').index(n):]:
                    P['q' + m] = q @ P['q' + m]
                if n in ('hips', 'spine', 'chest'):
                    for m in ('qshL', 'qshR'): P[m] = q @ P[m]
        w = max(0.0, min(1.0, O.get('wf', 0)))
        for S in 'LR':
            if 'ankle' + S in O and w > 0:
                v = rig.h0['foot.' + S.lower()] + Vector(O['ankle' + S]) * k
                P['ankle' + S] = tuple(Vector(P['ankle' + S]).lerp(v, w))
        return P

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

    def make(self, name, spec):
        scale = spec.get('scale', 1.0); steps = spec.get('steps') or [(0, 0.0), (1, 0.0)]; k = self.rig.k

        def fn(t):
            P = self.body(spec['body'], t, scale)
            # the captured feet skim the floor while they step: a foot that travels is picked up, as fast as it goes
            h = 1 / 60; a, b = self.body(spec['body'], max(0, t - h), scale), self.body(spec['body'], min(spec['length'], t + h), scale)
            for S in 'LR':
                v = (Vector(b['ankle' + S]) - Vector(a['ankle' + S])).xy.length / (2 * h)
                if not spec.get('loop'): P['ankle' + S] = tuple(Vector(P['ankle' + S]) + Vector((0, 0, LIFT * k * smooth((v - .5) / 2.5))))
            r = curve(steps, t) * k
            P['hipsAt'] = P['hipsAt'] + Vector((0, r, 0))
            for S in 'LR': P['ankle' + S] = tuple(Vector(P['ankle' + S]) + Vector((0, r, 0)))
            if spec.get('over'): P = self.steer(P, spec['over'], t)
            return self.reach(P)
        old = bpy.data.actions.get(name)
        if old: bpy.data.actions.remove(old)
        act = choreo.bake_fn(self.rig, name, fn, spec['length'], loop=spec.get('loop', False))
        self.rig.arm.animation_data.action = None
        return act


# ---------------------------------------------------------------- sword and shield
# One combo that runs on: a rising cut stepping through (A), the cut back across (B), the overhead chop (Attack). A and B end
# with the right foot forward, where the next one starts. Every clip plays its recovery back into the ready stance; the game
# lets any input cut it short.
S = .75          # the captured lunges cover 0.9 m and more; three quarters of it suits the game's reach
# the chop's feet: right foot forward as B leaves it, a stamp forward as the blade comes down
SWORD = {
    'Idle_Combat': dict(length=62 / 30, loop=True, body=[(0, 'Idle_Sword', 0, 0), (62 / 30, 'Idle_Sword', 62, 0)]),
    '1H_Melee_Attack_Slice_Diagonal': dict(length=1.25, scale=S, steps=[(0, 0), (.06, .04), (.24, .62), (.34, .66), (.62, .68), (1.0, .95), (1.25, .95)],
        body=[(0, 'Sword_Regular_A', .6, 0), (.22, 'Sword_Regular_A', 6.6, 0), (.36, 'Sword_Regular_A', 10.6, 0), (.44, 'Sword_Regular_A_Rec', 2.5, 0),
              (.95, 'Sword_Regular_A_Rec', 18, 0), (1.25, 'Idle_Sword', 0, 1.27)]),
    '1H_Melee_Attack_Slice_Horizontal': dict(length=1.3, scale=S, steps=[(0, 0), (.1, .03), (.22, .12), (.62, .12), (1.05, .42), (1.3, .42)],
        body=[(0, 'Sword_Regular_B', 1.4, -.84), (.2, 'Sword_Regular_B', 7.4, -.84), (.38, 'Sword_Regular_B', 13, -.84), (.46, 'Sword_Regular_B_Rec', 6, -.84),
              (1.0, 'Sword_Regular_B_Rec', 21, -.84), (1.3, 'Idle_Sword', 0, .43)]),
    # wind-up .26 in the game (was .20): the blade hangs at the top before it falls
    '1H_Melee_Attack_Chop': dict(length=1.45, scale=.8, steps=[(0, 0), (.16, 0), (.34, .35), (.75, .35), (1.15, .35), (1.45, .35)],
        body=[(0, 'Sword_Attack', 6.5, .35), (.2, 'Sword_Attack', 11.6, .35), (.325, 'Sword_Attack', 15.5, .35), (.42, 'Sword_Attack', 18.4, .35),
              (.72, 'Sword_Attack', 25, .35), (1.25, 'Sword_Attack', 44, .35), (1.45, 'Idle_Sword', 0, .42)],
        over=[(0, dict(wf=1, ankleR=(0, -.36, .0), ankleL=(0, .50, .03), addhips=(0, .04, .10))), (.16, dict(ankleR=(0, -.44, .14), ankleL=(0, .50, .03), addhips=(0, .06, .06))),
              (.31, dict(wf=1, ankleR=(0, -.44, 0), ankleL=(0, .48, .03), addhips=(0, 0, 0))), (.45, dict(wf=0)), (1.45, dict(wf=0))]),
    # a real thrust: the lunge of the sword dash, the arm driven straight at the target with the point leading
    '1H_Melee_Attack_Stab': dict(length=1.25, scale=S, steps=[(0, 0), (.05, .04), (.25, 1.05), (.32, 1.10), (.6, 1.10), (1.0, 1.38), (1.25, 1.38)],
        body=[(0, 'Idle_Sword', 0, .07), (.11, 'Sword_Regular_A', 2.2, .1), (.24, 'Sword_Regular_B', 7.2, .36), (.34, 'Sword_Regular_B', 11, .40), (.46, 'Sword_Regular_B_Rec', 6, .40),
              (.95, 'Sword_Regular_B_Rec', 21, .40), (1.25, 'Idle_Sword', 0, 1.70)],
        over=[(0, dict(wr=0, handR=(-.1, .35, -.6), bladeR=(.05, -1, .1), edgeR=(0, .1, -1), elbowR=(-.5, .6, -.5), addchestR=(0, 0, 0))),
              (.11, dict(wr=1, handR=(-.18, .42, -.42), bladeR=(.1, -1, .05), edgeR=(-.2, 0, -1), elbowR=(-.5, .8, .1), addchestR=(0, 0, -16))),
              (.17, dict(wr=1, handR=(-.15, .2, -.3), bladeR=(.06, -1, .04))),
              (.245, dict(wr=1, handR=(.16, -.97, -.02), bladeR=(.03, -1, .03), elbowR=(-.6, .1, -.6), addchestR=(4, 0, 8))),
              (.42, dict(wr=1, handR=(.14, -.93, -.05), bladeR=(.02, -1, .0))), (.68, dict(wr=.6, handR=(0, -.6, -.35), addchestR=(0, 0, 0))), (.9, dict(wr=0)), (1.25, dict(wr=0))]),
}
