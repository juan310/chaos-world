# Claude, 2026-12-09: the four-legged animation kit (Blender). The Briarhound's mount clips (Tools/rig_briarhound.py), made
# reusable: any rigged four-legged body gets the same moves by naming its bones' roles. Paws are on IK, so planted paws
# stay planted and the body (not the ground line) moves; the clips are baked to plain bone keys for Unity's legacy
# Animation.
#
#   import sys; sys.path.insert(0, '<project>/Tools/anim_kit'); import quadruped
#   q = quadruped.Quadruped(armature_object, ROLES)          # ROLES: see below
#   actions = q.bake(quadruped.MOUNT_CLIPS)                  # or a dict of your own {name: (seconds, fn(q, t))}
#   q.preview(actions, out_folder)                           # pictures of each clip (side, three-quarter, front, top)
#
# ROLES (bone names in the armature; lists are spread over, missing roles are skipped):
#   root   a non-deforming bone at the ground, parent of the hips (the whole body moves and turns with it)
#   hips, spine (one or more), chest, neck (one or more), head, jaw (optional), ears (optional list), tail (list, base first)
#   legs   {'fore.l': (upper, lower, paw), 'fore.r': ..., 'hind.l': ..., 'hind.r': ...}: IK on `lower` (two bones up to
#          `paw`'s head: the wrist or the hock); `paw` turns with the IK target; bones below it follow it rigidly
#   seat   optional non-deforming bone where a rider sits (measured: its bob and surge per clip)
# Space: the body faces -Y, its left is +X, up is +Z (Blender's default for these models); sizes are in the
# Briarhound's (1.9 m tall model) and scaled by `k` (leg length against the Briarhound's 0.80).
import math
import bpy
from mathutils import Vector, Matrix, Quaternion

FPS = 30
BRIAR_LEG = .80          # the Briarhound's fore leg, shoulder to wrist, in its own model


def sm(t, a, b):
    u = min(1, max(0, (t - a) / (b - a))); return u * u * (3 - 2 * u)


def s(t, ph=0): return math.sin((t + ph) * 2 * math.pi)


def bell(t, a, b):
    return math.sin(math.pi * min(1, max(0, (t - a) / (b - a))))


class Quadruped:
    def __init__(self, arm, roles):
        self.arm, self.roles = arm, roles
        self.pb = arm.pose.bones
        for p in self.pb: p.rotation_mode = 'QUATERNION'
        self.rest_rot = {b.name: b.matrix_local.to_3x3() for b in arm.data.bones}
        legs = roles['legs']
        fore = [arm.data.bones[legs[k][0]] for k in ('fore.l', 'fore.r')]
        self.shoulder = sum((b.head_local for b in fore), Vector()) / 2; self.shoulder.x = 0
        lens = [(arm.data.bones[legs[k][0]].head_local - arm.data.bones[legs[k][2]].head_local).length for k in ('fore.l', 'fore.r')]
        self.k = sum(lens) / 2 / BRIAR_LEG
        self.targets = {}

    # ---- bones by role ----
    def names(self, role):
        v = self.roles.get(role)
        if v is None: return []
        return [n for n in ([v] if isinstance(v, str) else list(v)) if n in self.pb]

    def rot(self, role, axis, deg):
        """Turns a role's bones about a world axis (X pitch: negative lifts the nose; Z yaw: positive turns to its left);
        a role of several bones shares the turn."""
        ns = self.names(role) or ([role] if role in self.pb else [])
        for n in ns:
            B = self.rest_rot[n]; ax = (B.inverted() @ Vector(axis)).normalized()
            p = self.pb[n]; p.rotation_quaternion = Quaternion(ax, math.radians(deg / len(ns))) @ p.rotation_quaternion

    def move_root(self, v):
        r = self.roles['root']; self.pb[r].location = self.rest_rot[r].inverted() @ (Vector(v) * self.k)

    def ears(self, deg):
        for n in self.names('ears'): self.rot(n, (1, 0, 0), deg)

    def tail_sway(self, t, amp, ph=0, lift=0):
        ns = self.names('tail'); share = 3 / max(1, len(ns))
        for i, n in enumerate(ns):
            self.rot(n, (0, 0, 1), amp * share * s(t, ph + i * .24 / len(ns) * 3 / 3)); self.rot(n, (1, 0, 0), lift * share)

    # ---- paws on IK ----
    def setup_ik(self):
        scene = bpy.context.scene
        for key, (up, lo, paw) in self.roles['legs'].items():
            tg = bpy.data.objects.new('IK_' + key, None); scene.collection.objects.link(tg)
            at = self.arm.matrix_world @ self.arm.data.bones[paw].head_local
            tg.location = at
            c = self.pb[lo].constraints.new('IK'); c.target = tg; c.chain_count = 2; c.use_stretch = False
            c2 = self.pb[paw].constraints.new('COPY_ROTATION'); c2.target = tg; c2.owner_space = 'WORLD'; c2.target_space = 'WORLD'
            tg.rotation_mode = 'XYZ'; tg.rotation_euler = (self.arm.matrix_world.to_3x3() @ self.arm.data.bones[paw].matrix_local.to_3x3()).to_euler()
            self.targets[key] = (tg, at.copy(), tg.rotation_euler.copy())

    def remove_ik(self):
        for p in self.pb:
            for c in list(p.constraints): p.constraints.remove(c)
        for tg, _, _ in self.targets.values(): bpy.data.objects.remove(tg, do_unlink=True)
        self.targets = {}

    def reset(self):
        for p in self.pb: p.rotation_quaternion = (1, 0, 0, 0); p.location = (0, 0, 0)
        for tg, at, rot in self.targets.values(): tg.location = at; tg.rotation_euler = rot

    def paw(self, key, dy=0, dz=0, pitch=0):
        tg, at, r0 = self.targets[key]; tg.location = at + Vector((0, dy, dz)) * self.k
        tg.rotation_euler = (Matrix.Rotation(math.radians(pitch), 3, 'X') @ r0.to_matrix()).to_euler()

    def paw_turned(self, key, R, dy=0, dz=0, pitch=0):
        """A paw target carried round with the body (spins): rest place and turn turned by R, then offset."""
        tg, at, r0 = self.targets[key]
        tg.location = R @ (at + Vector((0, dy * self.k, 0))) + Vector((0, 0, dz * self.k))
        tg.rotation_euler = (R @ Matrix.Rotation(math.radians(pitch), 3, 'X') @ r0.to_matrix()).to_euler()

    @staticmethod
    def step(phase, duty, stride, lift):
        """Paw path for one cycle: planted and sweeping back for `duty` of it, then lifted and carried forward."""
        phase %= 1
        if phase < duty: return (-.5 + phase / duty) * stride, 0, 0
        u = (phase - duty) / (1 - duty)
        return (.5 - u) * stride, math.sin(math.pi * u) * lift, 30 * math.sin(math.pi * u)

    def gait(self, t, offsets, duty, stride, lift):
        for key, ph in offsets.items():
            dy, dz, pitch = self.step(t + ph, duty, stride, lift)
            self.paw(key, dy, dz, pitch)

    # ---- baking ----
    def bake(self, clips):
        """clips: {name: (seconds, fn(q, t))}, t from 0 to 1 over the clip. Returns the baked actions (plain keys)."""
        scene = bpy.context.scene; scene.render.fps = FPS
        if not self.targets: self.setup_ik()
        arm = self.arm; arm.animation_data_create()
        made = []
        for name, (length, fn) in clips.items():
            count = max(2, round(length * FPS))
            self.reset(); arm.animation_data.action = None
            for tg, _, _ in self.targets.values(): tg.animation_data_clear()
            ctl = bpy.data.actions.new(name + '_controls'); arm.animation_data.action = ctl
            for f in range(count + 1):
                self.reset(); fn(self, f / count)
                for p in self.pb: p.keyframe_insert('rotation_quaternion', frame=f + 1); p.keyframe_insert('location', frame=f + 1)
                for tg, _, _ in self.targets.values(): tg.keyframe_insert('location', frame=f + 1); tg.keyframe_insert('rotation_euler', frame=f + 1)
            scene.frame_start = 1; scene.frame_end = count + 1
            bpy.ops.object.select_all(action='DESELECT'); arm.select_set(True); bpy.context.view_layer.objects.active = arm
            bpy.ops.object.mode_set(mode='POSE'); bpy.ops.pose.select_all(action='SELECT')
            bpy.ops.nla.bake(frame_start=1, frame_end=count + 1, step=1, only_selected=True, visual_keying=True, clear_constraints=False,
                             use_current_action=False, bake_types={'POSE'})
            bpy.ops.object.mode_set(mode='OBJECT')
            baked = arm.animation_data.action; baked.name = name; baked.use_fake_user = True; made.append(baked)
        self.remove_ik()
        for a in list(bpy.data.actions):
            if a.name.endswith('_controls'): bpy.data.actions.remove(a)
        for tg in [o for o in bpy.data.objects if o.name.startswith('IK_')]: bpy.data.objects.remove(tg, do_unlink=True)
        self.reset(); arm.animation_data.action = None
        return made

    # ---- measuring and looking ----
    def measure(self, actions):
        """Per clip: the lowest paw (should stay near the ground), and the seat's bob and surge (a rider's ride)."""
        scene = bpy.context.scene; out = {}
        paws = [legs[2] for legs in self.roles['legs'].values()]
        seat = self.roles.get('seat')
        for a in actions:
            self.arm.animation_data.action = a
            try:
                if a.slots: self.arm.animation_data.action_slot = a.slots[0]
            except AttributeError: pass
            n = int(a.frame_range[1]); lows, seats = [], []
            for f in range(1, n + 1):
                scene.frame_set(f)
                lows.append(min((self.arm.matrix_world @ self.pb[p].tail).z for p in paws))
                if seat: seats.append(self.arm.matrix_world @ self.pb[seat].head)
            info = {'frames': n, 'seconds': round((n - 1) / FPS, 3), 'pawLowest': round(min(lows), 3)}
            if seats:
                info['seatBob'] = round(max(p.z for p in seats) - min(p.z for p in seats), 3)
                info['seatSurge'] = round(max(p.y for p in seats) - min(p.y for p in seats), 3)
            out[a.name] = info
        self.arm.animation_data.action = None
        return out

    def preview(self, actions, folder, size=(640, 480), scale=3.6, centre_z=1.0, many=('Walk', 'Gallop', 'Bite', 'Howl', 'Slash_R', 'Spin', 'Pounce', 'Hop')):
        scene = bpy.context.scene
        scene.render.engine = 'BLENDER_WORKBENCH'; scene.display.shading.light = 'STUDIO'; scene.display.shading.color_type = 'TEXTURE'
        scene.render.resolution_x, scene.render.resolution_y = size; scene.render.film_transparent = True
        cd = bpy.data.cameras.new('PreviewCam'); cd.type = 'ORTHO'; cd.ortho_scale = scale
        cam = bpy.data.objects.new('PreviewCam', cd); scene.collection.objects.link(cam); scene.camera = cam
        c = centre_z
        views = {'side': ((6, 0, c), (math.radians(90), 0, math.radians(90))), 'front': ((0, -6, c), (math.radians(90), 0, 0)),
                 'threequarter': ((4.2, -4.2, c + 1.7), (math.radians(64), 0, math.radians(45))), 'top': ((0, 0, 7), (0, 0, 0))}
        shots = []
        for a in actions:
            self.arm.animation_data.action = a
            try:
                if a.slots: self.arm.animation_data.action_slot = a.slots[0]
            except AttributeError: pass
            n = int(a.frame_range[1])
            fracs = (0, .25, .5, .75) if a.name in many else (.5,)
            for fr in fracs:
                scene.frame_set(1 + int((n - 1) * fr))
                vs = ('side', 'front', 'threequarter', 'top') if a.name == 'Idle' else (('side', 'threequarter') if fr in (0, .5) else ('side',))
                for v in vs:
                    cam.location, cam.rotation_euler = views[v]
                    p = '%s/%s_%s_%02d.png' % (folder, a.name, v, int(fr * 100))
                    scene.render.filepath = p; bpy.ops.render.render(write_still=True); shots.append(p)
        self.arm.animation_data.action = None
        bpy.data.objects.remove(cam, do_unlink=True)
        return shots


# ---------------- the mount's moves (the Briarhound set) ----------------
WALK = {'fore.l': 0, 'hind.r': 0, 'fore.r': .5, 'hind.l': .5}                 # trot: diagonal pairs
GALLOP = {'hind.l': 0, 'hind.r': .1, 'fore.l': .5, 'fore.r': .6}               # rotary gallop, short suspensions


def idle(q, t):
    q.move_root((0, 0, .006 * s(t)))
    q.rot('chest', (1, 0, 0), -1.2 * s(t)); q.rot('neck', (0, 0, 1), 3 * s(t * .5)); q.rot('head', (1, 0, 0), 1.5 * s(t, .3))
    for n in q.names('ears')[:1]: q.rot(n, (1, 0, 0), 10 * max(0, s(t * 2, .6)) ** 8)
    q.tail_sway(t, 6)


def walk(q, t):
    q.gait(t, WALK, .55, .72, .11)
    q.move_root((0, 0, .018 * abs(s(t * 2, .12))))
    q.rot('chest', (0, 0, 1), 2.5 * s(t)); q.rot('hips', (0, 0, 1), -2.5 * s(t))
    q.rot('neck', (1, 0, 0), 1.5 * s(t * 2)); q.rot('head', (1, 0, 0), -1.5 * s(t * 2))      # head stays level
    q.tail_sway(t, 9, lift=-4)


def gallop(q, t):
    q.gait(t, GALLOP, .36, .94, .2)
    flex = s(t, .1)
    q.move_root((0, 0, .018 * s(t * 2, .2)))
    q.rot('hips', (1, 0, 0), 2.2 * flex); q.rot('spine', (1, 0, 0), -1.2 * flex); q.rot('chest', (1, 0, 0), -2 * flex)
    q.rot('neck', (1, 0, 0), 4 * flex - 4); q.rot('head', (1, 0, 0), -3 * flex + 4)           # counter-pitch: steady head
    q.ears(25)
    q.tail_sway(t, 3, lift=-8 + 4 * flex)


def bite(q, t):
    # Blade slash: crouch and wind the head to the right, then a fast sweep across to the left with a lunge, hold, recover.
    wind = sm(t, 0, .34) * (1 - sm(t, .36, .5))
    sweep = sm(t, .36, .5) * (1 - sm(t, .62, 1))
    lunge = bell(t, .3, .75)
    yaw = -28 * wind + 34 * sweep
    q.move_root((0, -.16 * lunge, -.06 * wind))
    q.rot('chest', (1, 0, 0), 6 * wind - 5 * lunge); q.rot('chest', (0, 0, 1), yaw * .25)
    q.rot('neck', (0, 0, 1), yaw * .35); q.rot('head', (0, 0, 1), yaw * .4); q.rot('head', (1, 0, 0), 4 * wind)
    q.rot('jaw', (1, 0, 0), 6 * lunge)
    q.ears(35 * max(wind, lunge))
    q.tail_sway(t, 0, lift=12 * lunge)


def sit_pose(q, a):
    # The whole body pitches nose-up about the shoulders (they stay put, so the straight front legs keep their paws
    # planted) and the rump drops; the hind legs fold into a crouch, hocks low and paws planted.
    th = 17 * a
    R = Matrix.Rotation(math.radians(-th), 3, 'X')
    q.rot('root', (1, 0, 0), -th)
    r = q.roles['root']; q.pb[r].location = q.rest_rot[r].inverted() @ (q.shoulder - R @ q.shoulder)
    q.rot('chest', (1, 0, 0), 5 * a); q.rot('neck', (1, 0, 0), 8 * a)
    for k in ('hind.l', 'hind.r'): q.paw(k, -.08 * a, -.12 * a, -25 * a)
    for n in q.names('tail')[:1]: q.rot(n, (1, 0, 0), 28 * a)


def sit(q, t):
    sit_pose(q, 1); q.rot('chest', (1, 0, 0), -1 * s(t)); q.rot('head', (0, 0, 1), 4 * s(t * .5)); q.tail_sway(t, 4)


def howl(q, t):
    a = sm(t, 0, .22); up = bell(t, .15, .9)
    sit_pose(q, a); q.rot('neck', (1, 0, 0), -30 * up); q.rot('head', (1, 0, 0), -22 * up); q.rot('jaw', (1, 0, 0), 10 * up)
    q.ears(20 * up)


def hit(q, t):
    k = math.sin(math.pi * min(1, t / .55))
    q.move_root((0, .08 * k, -.04 * k))
    q.rot('chest', (1, 0, 0), 7 * k); q.rot('neck', (1, 0, 0), 14 * k); q.rot('head', (1, 0, 0), 8 * k); q.rot('head', (0, 0, 1), -10 * k)
    q.ears(40 * k)
    q.tail_sway(t, 0, lift=20 * k)


def slash_r(q, t):
    # Return slash: the mirror of the bite's sweep, quicker (it follows the bite in the combo).
    wind = sm(t, 0, .3) * (1 - sm(t, .32, .48))
    sweep = sm(t, .32, .48) * (1 - sm(t, .62, 1))
    lunge = bell(t, .25, .7)
    yaw = 26 * wind - 34 * sweep
    q.move_root((0, -.12 * lunge, -.05 * wind))
    q.rot('chest', (1, 0, 0), 5 * wind - 4 * lunge); q.rot('chest', (0, 0, 1), yaw * .25)
    q.rot('neck', (0, 0, 1), yaw * .35); q.rot('head', (0, 0, 1), yaw * .4); q.rot('head', (1, 0, 0), 3 * wind)
    q.rot('jaw', (1, 0, 0), 5 * lunge)
    q.ears(35 * max(wind, lunge))
    q.tail_sway(t, 0, lift=10 * lunge)


def spin(q, t):
    # Spinning slash: crouch, hop and turn a full circle with the blade held out, land and settle.
    turn = 360 * sm(t, .18, .78)
    hop = bell(t, .16, .8)
    crouch = sm(t, 0, .16) * (1 - sm(t, .16, .3)) + sm(t, .78, .88) * (1 - sm(t, .88, 1))
    R = Matrix.Rotation(math.radians(turn), 3, 'Z')
    q.rot('root', (0, 0, 1), turn); q.move_root((0, 0, .28 * hop - .08 * crouch))
    for key in q.targets: q.paw_turned(key, R, 0, .24 * hop, 20 * hop)
    q.rot('chest', (1, 0, 0), 6 * crouch - 4 * hop)
    q.rot('neck', (0, 0, 1), -18 * hop); q.rot('head', (0, 0, 1), -14 * hop)       # blade leads outward through the turn
    q.rot('jaw', (1, 0, 0), 6 * hop)
    q.ears(40 * hop)
    q.tail_sway(t, 0, lift=-10 * hop)


def pounce(q, t):
    # Crouch, leap (the game carries it forward), slash as the forepaws come down, absorb the landing.
    crouch = sm(t, 0, .28) * (1 - sm(t, .28, .38))
    air = bell(t, .3, .7)
    land = sm(t, .66, .76) * (1 - sm(t, .76, 1))
    slash = bell(t, .5, .72)
    rise = sm(t, .3, .5) * (1 - sm(t, .5, .7))
    q.move_root((0, 0, .5 * air - .12 * crouch - .1 * land))
    q.rot('root', (1, 0, 0), -10 * rise + 8 * slash)                              # nose up on the rise, down onto the strike
    for k in ('fore.l', 'fore.r'): q.paw(k, -.3 * air, .5 * air + .12 * rise, 35 * air)
    for k in ('hind.l', 'hind.r'): q.paw(k, .28 * air, .42 * air, -25 * air)
    q.rot('chest', (1, 0, 0), 8 * crouch); q.rot('neck', (1, 0, 0), -8 * rise + 10 * slash)
    q.rot('head', (0, 0, 1), -24 * slash); q.rot('jaw', (1, 0, 0), 8 * slash)
    q.ears(45 * max(air, crouch))
    q.tail_sway(t, 0, lift=-12 * air + 10 * crouch)


def hop(q, t):
    # Evasive hop (back or to the side; the game carries it): a quick crouch, all four paws off, land low.
    crouch = sm(t, 0, .18) * (1 - sm(t, .18, .3))
    air = bell(t, .16, .78)
    land = sm(t, .76, .86) * (1 - sm(t, .86, 1))
    q.move_root((0, 0, .3 * air - .1 * crouch - .08 * land))
    q.rot('root', (1, 0, 0), -6 * air)
    for k in q.targets: q.paw(k, 0, .26 * air, (25 if k.startswith('fore') else -20) * air)
    q.rot('chest', (1, 0, 0), 6 * crouch); q.rot('neck', (1, 0, 0), -6 * air)
    q.ears(40 * max(air, crouch))
    q.tail_sway(t, 0, lift=-14 * air)


MOUNT_CLIPS = {'Idle': (2.4, idle), 'Walk': (.7, walk), 'Gallop': (.4667, gallop), 'Bite': (.9, bite), 'Sit': (2.0, sit), 'Howl': (1.6, howl),
               'Hit': (.5, hit), 'Slash_R': (.6, slash_r), 'Spin': (.85, spin), 'Pounce': (.9, pounce), 'Hop': (.45, hop)}
