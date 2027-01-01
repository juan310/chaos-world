"""Kilnwing, step 4: every clip baked at 30 pictures a second, written as FBX with its texture. Claude, 2027-01-01"""
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__)); out = OUT
src = open(os.path.join(HERE, '3_move.py')).read().replace("sys.exit()", "pass", 1).split("    sc, cam = wypose.setup()")[0].replace("import wypose, importlib", "pass").replace("from PIL import Image, ImageDraw", "pass")
sys.argv = ['x', 'bake']; exec(src)
ob = bpy.data.objects['Kilnwing']
im = [n.image for m in ob.data.materials for n in m.node_tree.nodes if n.type == 'TEX_IMAGE'][0]
im.filepath_raw = os.path.join(out, 'Kilnwing_basecolor.png'); im.file_format = 'PNG'; im.save()
for a in list(bpy.data.actions):
    if a.name not in CLIPS: bpy.data.actions.remove(a)
for o in bpy.data.objects: o.select_set(o in (ob, AO))
bpy.context.view_layer.objects.active = AO; AO.animation_data.action = None
for pb in AO.pose.bones: pb.rotation_quaternion = (1, 0, 0, 0); pb.location = (0, 0, 0)
bpy.ops.export_scene.fbx(filepath=os.path.join(out, 'Kilnwing.fbx'), use_selection=True, object_types={'ARMATURE', 'MESH'}, add_leaf_bones=False, apply_scale_options='FBX_SCALE_ALL',
                         axis_forward='-Z', axis_up='Y', bake_anim=True, bake_anim_use_all_actions=True, bake_anim_use_nla_strips=False, bake_anim_simplify_factor=0, path_mode='STRIP', embed_textures=False)
print('KILNWING', len(ob.data.vertices), 'vertices', len(ob.data.polygons), 'faces', len(AO.data.bones), 'bones', len(CLIPS), 'clips', im.size[:], os.path.getsize(os.path.join(out, 'Kilnwing.fbx')))
