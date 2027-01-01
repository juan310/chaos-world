# Kilnwing, step 1: the source model (one-sided, bent) made even: neck straightened, its right half mirrored. Claude, 2027-01-01
import bpy, bmesh, os, math, sys
import numpy as np
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath='wyvern_fire.glb')
me=bpy.data.objects['Paint']; arm=bpy.data.objects['Armature']; arm.data.pose_position='REST'
bpy.context.view_layer.update()
bm=bmesh.new(); bm.from_mesh(me.data); bm.transform(me.matrix_world); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-4)
v=np.array([q.co[:] for q in bm.verts])
# unbend neck and head: centreline through (x, c(x))
P=[(.30,0),(.55,-.02),(.8,-.075),(1.0,-.125),(1.2,-.18),(1.4,-.215),(1.6,-.255),(1.95,-.325)]
P=np.array(P); fx=np.linspace(.3,1.95,200)
from numpy import interp
c=np.interp(fx,P[:,0],P[:,1]); k=np.ones(25)/25; cp=np.r_[np.full(12,c[0]),c,c[-1]+(np.arange(1,13))*(c[-1]-c[-2])]; c=np.convolve(cp,k,'valid')
C=np.c_[fx,c]; seg=np.diff(C,axis=0); L=np.r_[0,np.cumsum(np.hypot(seg[:,0],seg[:,1]))]
def unbend(x,y):
    d=(C[:,0]-x)**2+(C[:,1]-y)**2; i=int(np.argmin(d)); i=min(max(i,0),len(seg)-1); t=seg[i]/np.hypot(*seg[i]); r=np.array([x,y])-C[i]
    return .3+L[i]+r@t, t[0]*r[1]-t[1]*r[0]
wing=lambda p: (p.x<.8 and p.y<-.25 and p.z*.8-p.y*.6>1.04) or (p.y>.2 and p.z>1.0 and (p.z*.8+p.y*.6>1.06))
for q in bm.verts:
    if q.co.x>.3 and not wing(q.co):
        x,y=unbend(q.co.x,q.co.y); q.co.x=x; q.co.y=y
MX=np.array([-1.95,-1.85,-1.75,-1.65,-1.55,-1.4,-1.0,0,1.44,1.52,1.6,1.68,1.9]); MY=np.array([-.095,-.075,-.048,-.03,-.014,.008,.008,0,0,-.008,-.022,-.024,-.024])
for q in bm.verts:
    if not wing(q.co): q.co.y-=float(np.interp(q.co.x,MX,MY))
def view(bm,tag,views):
    m=bpy.data.meshes.new(tag); bm.to_mesh(m); o=bpy.data.objects.new(tag,m); bpy.context.collection.objects.link(o)
    for mm in me.data.materials: m.materials.append(mm)
    if '--sheets' not in sys.argv: return
    for x in bpy.data.objects: x.hide_render=x is not o and x.type!='CAMERA'
    sc=bpy.context.scene; sc.render.engine='BLENDER_WORKBENCH'; sc.display.shading.light='STUDIO'; sc.display.shading.color_type='TEXTURE'; sc.display.shading.show_cavity=True
    sc.world=sc.world or bpy.data.worlds.new('w'); sc.display.shading.background_type='VIEWPORT'; sc.display.shading.background_color=(.35,.35,.37)
    cam=bpy.data.objects.get('c') or bpy.data.objects.new('c',bpy.data.cameras.new('c'))
    if cam.name not in sc.collection.objects: sc.collection.objects.link(cam)
    sc.camera=cam; cam.data.type='ORTHO'; sc.render.resolution_x=900; sc.render.resolution_y=640
    fs=[]
    for n,at,d,s in views:
        d=Vector(d).normalized(); cam.data.ortho_scale=s; cam.location=Vector(at)+d*8; cam.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler(); f=os.path.abspath('%s_%s.png'%(tag,n)); sc.render.filepath=f; bpy.ops.render.render(write_still=True); fs.append(f)
    from PIL import Image
    im=[Image.open(f).convert('RGB') for f in fs]; W=3; H=(len(im)+2)//3; out=Image.new('RGB',(900*W,640*H)); [out.paste(a,(900*(i%W),640*(i//W))) for i,a in enumerate(im)]; out.resize((1800,1280*H//2)).save(tag+'.jpg',quality=88)
# the right half, mirrored
if __name__=='__main__':
    for q in bm.verts:
        if abs(q.co.y)<.004: q.co.y=0
    bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=(0,0,0),plane_no=(0,1,0),clear_outer=True,dist=1e-4)
    # only what is joined to the body stays (stray scraps of the far side go)
    bm.verts.ensure_lookup_table(); seen=set(); best=[]
    isl=[]
    for s in bm.verts:
        if s in seen: continue
        st=[s]; seen.add(s); c0=[]
        while st:
            a=st.pop(); c0.append(a)
            for e in a.link_edges:
                b=e.other_vert(a)
                if b not in seen: seen.add(b); st.append(b)
        isl.append(c0)
    isl.sort(key=len); print('islands',[len(i) for i in isl][-8:])
    for i in isl[:-1]: bmesh.ops.delete(bm,geom=i,context='VERTS')
    g=bm.verts[:]+bm.edges[:]+bm.faces[:]
    d=bmesh.ops.duplicate(bm,geom=g); nv=[x for x in d['geom'] if isinstance(x,bmesh.types.BMVert)]; nf=[x for x in d['geom'] if isinstance(x,bmesh.types.BMFace)]
    for q in nv: q.co.y=-q.co.y
    bmesh.ops.reverse_faces(bm,faces=nf)
    bmesh.ops.remove_doubles(bm,verts=[q for q in bm.verts if abs(q.co.y)<2e-4],dist=3e-4)
    print('verts',len(bm.verts),'faces',len(bm.faces),'open edges',sum(e.is_boundary for e in bm.edges))
    m=bpy.data.meshes.new('even'); bm.to_mesh(m)
    for mm in me.data.materials: m.materials.append(mm)
    view(bm,'wy4',[('top',(0,0,1),(0,0,1),4),('side',(0,0,1.1),(0,-1,0),4),('front',(0,0,1.1),(1,0,0),3.6),('head',(1.5,0,1.05),(0,-1,0),1.1),('headq',(1.5,0,1.05),(1,-.8,.2),1.1),('headt',(1.3,0,1),(.3,0,1),1.5)])
    import pickle; bm.verts.ensure_lookup_table(); bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('wy4.blend'))
