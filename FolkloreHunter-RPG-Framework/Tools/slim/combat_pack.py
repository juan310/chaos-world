# Claude, 2027-01-01: makes the hunters' fighting clips (combat_clips.py) for both bodies and saves them as clip packs,
# with the table of their steps the game moves the hunter by.
#   blender -b --python Tools/slim/combat_pack.py -- <captures dir> <clip_steps.json> <body> <out pack .fbx> <keep|-> [<body> <out pack> <keep|->]
# <body>   the built hunter (.fbx, or a .blend holding it); the first one's steps are used for every body (one table in the game)
# <keep>   an older pack whose other clips (the fixed strides) stay in the new one; '-' for none
import bpy, sys, os, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import choreo, retarget, combat_clips
from mathutils import Matrix

EXPORT = dict(add_leaf_bones=False, apply_scale_options='FBX_SCALE_ALL', bake_anim=True, bake_anim_use_nla_strips=False,
              bake_anim_use_all_actions=True, bake_anim_simplify_factor=0, axis_forward='-Z', axis_up='Y', embed_textures=False)


def plain(n): return n.split('|')[-1]


def load(path):
    had = set(bpy.data.objects), set(bpy.data.actions)
    bpy.ops.import_scene.fbx(filepath=path)
    objs = [o for o in bpy.data.objects if o not in had[0]]
    return next(o for o in objs if o.type == 'ARMATURE'), objs, {plain(a.name): a for a in bpy.data.actions if a not in had[1]}


def curves(act):
    try: return list(act.fcurves)
    except AttributeError: return [c for l in act.layers for s in l.strips for b in s.channelbags for c in b.fcurves]


def copy_onto(act, arm, name):
    """A clip of another armature with the same bones, as an action of this one (the slots differ: key by key)."""
    new = bpy.data.actions.new(name); arm.animation_data_create(); arm.animation_data.action = new
    for c in curves(act):
        if not c.data_path.startswith('pose.bones["') or c.data_path.split('"')[1] not in arm.pose.bones: continue
        f = new.fcurve_ensure_for_datablock(arm, c.data_path, index=c.array_index) if hasattr(new, 'fcurve_ensure_for_datablock') else new.fcurves.new(c.data_path, index=c.array_index)
        co = [0.0] * (2 * len(c.keyframe_points)); c.keyframe_points.foreach_get('co', co)
        f.keyframe_points.add(len(c.keyframe_points)); f.keyframe_points.foreach_set('co', co); f.update()
    return new


def goes_left(arm, act):
    """Does a walk on the spot carry the body to its left? The standing foot (the lower one) then runs to its right (-X)."""
    arm.animation_data.action = act
    try: arm.animation_data.action_slot = act.slots[0]
    except (AttributeError, IndexError): pass
    f0, f1 = (int(round(x)) for x in act.frame_range); P = []
    for f in range(f0, f1 + 1):
        bpy.context.scene.frame_set(f); P.append([(arm.matrix_world @ arm.pose.bones['foot.' + s].matrix).translation.copy() for s in 'lr'])
    return sum((q[i].x - p[i].x) for p, q in zip(P, P[1:]) for i in [0 if p[0].z + q[0].z < p[1].z + q[1].z else 1]) < 0


argv = sys.argv[sys.argv.index('--') + 1:]
caps, table, jobs = argv[0], argv[1], [argv[i:i + 3] for i in range(2, len(argv), 3)]
bodies = []
for body, out, keep in jobs:
    if body.endswith('.blend'): bpy.ops.wm.open_mainfile(filepath=body); arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
    else: bpy.ops.wm.read_factory_settings(use_empty=True); arm = load(body)[0]
    bpy.context.scene.render.fps = 30
    for a in list(bpy.data.actions): bpy.data.actions.remove(a)
    rig = choreo.Rig(arm); made = {}
    make = combat_clips.Maker(rig, retarget.Source(caps))
    for n, spec in combat_clips.tables().items(): made[n] = make.make(n, spec)
    if keep != '-':
        _, _, old = load(keep)
        for n, a in old.items():
            if n not in made: made[n] = copy_onto(a, arm, n)
    # Mesh2Motion's "Strafe_left" and "Strafe_right" are named from the viewer's side: each step must go the way its name says
    for L, R in (('Running_Strafe_Left', 'Running_Strafe_Right'), ('Bow_Aim_Left', 'Bow_Aim_Right')):
        if L not in made or R not in made: continue
        way = goes_left(arm, made[L]), goes_left(arm, made[R])
        if way == (False, True): made[L], made[R] = made[R], made[L]; print('COMBAT_SWAPPED', L, R, flush=True)
        elif way != (True, False): raise SystemExit('the sidesteps %s and %s both go the same way' % (L, R))
    bones = arm.data.bones; s = arm.matrix_world.to_scale().x
    bodies.append({'model': os.path.basename(out).replace('_Clips.fbx', ''), 'thigh': round((bones['upperleg.l'].head_local - bones['lowerleg.l'].head_local).length * s, 4)})
    for a in list(bpy.data.actions):
        if a not in made.values(): bpy.data.actions.remove(a)
    for a in made.values(): a.name = 'tmp'           # two clips that trade names must not meet (one of them became "….001", 2027-01-01)
    for n, a in made.items(): a.name = n; a.use_fake_user = True
    if any(a.name != n for n, a in made.items()): raise SystemExit('a clip lost its name: %s' % [(n, a.name) for n, a in made.items() if a.name != n])
    arm.animation_data.action = None
    for pb in arm.pose.bones: pb.matrix_basis = Matrix()
    for o in list(bpy.data.objects):
        if o != arm: bpy.data.objects.remove(o, do_unlink=True)
    bpy.ops.object.select_all(action='DESELECT'); arm.hide_set(False); arm.select_set(True); bpy.context.view_layer.objects.active = arm
    bpy.ops.export_scene.fbx(filepath=out, use_selection=True, object_types={'ARMATURE'}, path_mode='STRIP', **EXPORT)
    print('COMBAT_PACK', out, len(made), 'clips', sorted(made), flush=True)
n = combat_clips.write_steps(table, bodies)
print('COMBAT_STEPS', table, n, 'attack clips', bodies, flush=True)
