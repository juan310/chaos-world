# Claude, 2026-12-09: clip packs - a body's clips saved on their own, to put on other bodies with the same skeleton.
# A pack is an FBX holding only the skeleton and the chosen clips (no mesh). In the game a model's pack
# (Models/<model>_Clips.fbx) is loaded before the model's own clips, so its clips replace those of the same name
# (AnimationDriver): one set of clips can be shared, or a few clips changed, without rebuilding the body.
#   blender -b --python Tools/slim/clip_pack.py -- pack <built body .fbx> <out pack .fbx> <Clip,Clip,...|all>
#       the named clips (or all of them) of a built body, with its skeleton, as a pack
#   blender -b --python Tools/slim/clip_pack.py -- wear <body .fbx> <pack .fbx> <out .fbx>
#       the body as the game will play it with the pack: its own clips, the pack's in place of those of the same name
#       (for the SightForge body gate and the review renders; the game itself keeps the body file and loads the pack)
#   blender -b --python Tools/slim/clip_pack.py -- list <.fbx>
# A pack only fits a body whose bones have the same names and parents (checked: `wear` stops on a mismatch).
import bpy, sys, json
from mathutils import Matrix

EXPORT = dict(add_leaf_bones=False, apply_scale_options='FBX_SCALE_ALL', bake_anim=True, bake_anim_use_nla_strips=False,
              bake_anim_use_all_actions=True, bake_anim_simplify_factor=0, axis_forward='-Z', axis_up='Y', embed_textures=False)


def plain(n):
    """The clip's own name: the FBX importer puts '<armature>|' in front (once per round trip)."""
    return n.split('|')[-1]


def load(path):
    before_o, before_a = set(bpy.data.objects), set(bpy.data.actions)
    bpy.ops.import_scene.fbx(filepath=path)
    objs = [o for o in bpy.data.objects if o not in before_o]
    arm = next(o for o in objs if o.type == 'ARMATURE')
    acts = {plain(a.name): a for a in bpy.data.actions if a not in before_a}
    return arm, objs, acts


def skeleton(arm):
    return {b.name: (b.parent.name if b.parent else None) for b in arm.data.bones}


def rest(arm):
    for pb in arm.pose.bones: pb.matrix_basis = Matrix()
    if arm.animation_data: arm.animation_data.action = None
    bpy.context.view_layer.update()


def export(path, objs, mesh=True):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = next(o for o in objs if o.type == 'ARMATURE')
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={'ARMATURE', 'MESH'} if mesh else {'ARMATURE'},
                             path_mode='COPY' if mesh else 'STRIP', **EXPORT)


argv = sys.argv[sys.argv.index('--') + 1:]
cmd = argv[0]
bpy.ops.wm.read_factory_settings(use_empty=True)
if cmd == 'list':
    arm, objs, acts = load(argv[1])
    print('PACK_LIST', json.dumps({'armature': arm.name, 'bones': len(arm.data.bones), 'clips': sorted(acts)}), flush=True)
elif cmd == 'pack':
    body, out, names = argv[1], argv[2], argv[3]
    arm, objs, acts = load(body)
    keep = set(acts) if names == 'all' else set(names.split(','))
    missing = sorted(keep - set(acts))
    if missing: raise SystemExit('PACK_ERROR the body has no clip ' + ', '.join(missing))
    for n, a in acts.items():
        if n in keep: a.name = n; a.use_fake_user = True
        else: bpy.data.actions.remove(a)
    for o in objs:
        if o.type != 'ARMATURE': bpy.data.objects.remove(o, do_unlink=True)
    rest(arm)
    export(out, [arm], mesh=False)
    print('PACK_MADE', out, arm.name, len(arm.data.bones), 'bones', sorted(keep), flush=True)
elif cmd == 'wear':
    body, pack, out = argv[1], argv[2], argv[3]
    arm, objs, acts = load(body)
    parm, pobjs, pacts = load(pack)
    a, b = skeleton(arm), skeleton(parm)
    diff = sorted(n for n in b if n in a and a[n] != b[n])
    if diff: raise SystemExit('PACK_ERROR the pack does not fit this body: bones with other parents ' + ', '.join(diff[:12]))
    extra = sorted(n for n in b if n not in a)
    if extra: print('PACK_NOTE the pack moves bones this body lacks (ignored): ' + ', '.join(extra[:12]), flush=True)
    # the same rest pose: a clip sets each bone's local turn and place, which only means the same pose on the same rest
    shared = [n for n in b if n in a]
    dt = {n: (arm.data.bones[n].matrix_local.translation - parm.data.bones[n].matrix_local.translation).length for n in shared}
    def turn(n):      # degrees between the two rests (q and -q are the same turn)
        a = arm.data.bones[n].matrix_local.to_quaternion().rotation_difference(parm.data.bones[n].matrix_local.to_quaternion()).angle * 57.2958
        return min(a, 360 - a)
    dr = {n: turn(n) for n in shared}
    nt, nr = max(dt, key=dt.get), max(dr, key=dr.get)
    print('PACK_REST rest poses apart at most %.4f m (%s) and %.2f deg (%s)' % (dt[nt], nt, dr[nr], nr), flush=True)
    for n, pa in pacts.items():
        if n in acts: bpy.data.actions.remove(acts[n])
        acts[n] = pa
    for n, act in acts.items():
        act.name = n; act.use_fake_user = True
        # Blender's slotted actions: the pack's clips were made for the pack's armature; give them a slot for the body
        try:
            if act.slots and not any(s.target_id_type == 'OBJECT' and s.identifier == 'OB' + arm.name for s in act.slots):
                act.slots[0].name_display = arm.name
        except AttributeError: pass
    for o in pobjs: bpy.data.objects.remove(o, do_unlink=True)
    rest(arm)
    export(out, [o for o in objs if o.name in bpy.data.objects])
    print('PACK_WORN', out, 'clips', len(acts), 'from the pack', sorted(pacts), flush=True)
