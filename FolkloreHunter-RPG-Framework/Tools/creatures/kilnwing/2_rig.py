# the even wyvern gets standing feet, a skeleton of its own and weights; saved as wy5.blend (facing -Y, in metres)
import bpy, bmesh, os, math, heapq
import numpy as np
from mathutils import Vector, Matrix
S=2.4
bpy.ops.wm.open_mainfile(filepath='wy4.blend')
src=bpy.data.objects['wy4']; mat=src.data.materials[0]
for o in list(bpy.data.objects):
    if o is not src: bpy.data.objects.remove(o)
bm=bmesh.new(); bm.from_mesh(src.data); uvl=bm.loops.layers.uv[0]
for l in list(bm.verts.layers.deform): bm.verts.layers.deform.remove(l)      # the old skeleton's weights
# ---- feet: the curled flying claws go, flat standing feet come
hock=Vector((-.17,0,.50)); ball=Vector((-.05,0,.25)); ax=(ball-hock).normalized()
def gone(c):
    if abs(c.y)<.1 or c.z>.46 or abs(c.x)>.5: return False
    p=Vector((c.x,0,c.z)); t=(p-hock).dot(ax); d=(p-hock-ax*t).length
    return t>.20 or (d>.10 and t>.06)
bmesh.ops.delete(bm,geom=[q for q in bm.verts if gone(q.co)],context='VERTS')
# scraps that are no longer joined to the body
def islands():
    seen=set(); out=[]
    for s in bm.verts:
        if s in seen: continue
        st=[s]; seen.add(s); c=[]
        while st:
            a=st.pop(); c.append(a)
            for e in a.link_edges:
                b=e.other_vert(a)
                if b not in seen: seen.add(b); st.append(b)
        out.append(c)
    return sorted(out,key=len)
I=islands(); print('islands',[len(i) for i in I][-6:])
for i in I[:-1]: bmesh.ops.delete(bm,geom=i,context='VERTS')
def settle(bm):
    """deleted points leave gaps that new ones would fill, out of order: written out and read back first"""
    t=bpy.data.meshes.new('t'); bm.to_mesh(t); n=bmesh.new(); n.from_mesh(t); n.verts.ensure_lookup_table(); return n,n.loops.layers.uv[0]
bm,uvl=settle(bm); nbody=len(bm.verts)
SKIN=(848,134,56,56); HORN=(931,679,18,18)       # patches of the picture (px): scaled leg skin, horn
def uvof(patch,u,v):
    f=lambda t: 1-abs((t%2)-1)
    x,y,w,h=patch; return ((x+f(u)*w)/1024, 1-(y+f(v)*h)/1024)
def tube(pts,rad,patch,sides=10,flat=.85,k0=0.0):
    rings=[]; L=0
    for i,p in enumerate(pts):
        t=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized(); a=Vector((0,0,1)); a=(a-t*a.dot(t)); a=a.normalized() if a.length>.2 else Vector((1,0,0)); b=t.cross(a)
        if i: L+=(p-pts[i-1]).length
        rings.append(([bm.verts.new(p+(a*math.cos(2*math.pi*k/sides)*flat+b*math.sin(2*math.pi*k/sides))*rad[i]) for k in range(sides)],L))
    for (r0,l0),(r1,l1) in zip(rings,rings[1:]):
        for k in range(sides):
            f=bm.faces.new((r0[k],r1[k],r1[(k+1)%sides],r0[(k+1)%sides])); f.smooth=True
            for l,(u,v) in zip(f.loops,((k,l0),(k,l1),(k+1,l1),(k+1,l0))): l[uvl].uv=uvof(patch,u/sides*2,k0+v*5)
    for r,rev in ((rings[0][0],False),(rings[-1][0],True)):
        f=bm.faces.new(r if not rev else list(reversed(r))); f.smooth=True
        for l in f.loops: l[uvl].uv=uvof(patch,.5,.5)
    return [q for r,_ in rings for q in r]
K=.86; feet={}
def smooth(pts,rad,n=3):
    P,R=[],[]
    for i in range(len(pts)-1):
        p0,p1,p2,p3=pts[max(i-1,0)],pts[i],pts[i+1],pts[min(i+2,len(pts)-1)]
        for j in range(n):
            t=j/n; P.append(.5*((2*p1)+(p2-p0)*t+(2*p0-5*p1+4*p2-p3)*t*t+(3*p1-p0-3*p2+p3)*t**3)); R.append(rad[i]*(1-t)+rad[i+1]*t)
    return P+[pts[-1]],R+[rad[-1]]
for side in (-1,1):
    Y=.305*side; new=[]
    def V(x,z,y=0): return Vector((-.02+x*K,Y+y*K*side,z*K))
    p,r=smooth([Vector((-.150,Y,.465)),Vector((-.118,Y,.395)),Vector((-.088,Y,.315)),Vector((-.05,Y,.215)),Vector((-.01,Y,.13)),V(.08,.07)],[.072,.078,.070,.068,.084,.05],5); leg=tube(p,r,SKIN,12,.95); new.append(('leg',leg))
    rng=np.random.default_rng(4)
    for i,q in enumerate(leg):
        ring,k=divmod(i,12); c=p[ring]; d=q.co-c; front=max(0,d.normalized().x); q.co=c+d*(1+.16*front*((ring%3)/2)+float(rng.uniform(-.045,.045)))
    for yaw,ln,w in ((0,1,1),(30,.86,.9),(-30,.86,.9),(180,.52,.8)):
        c,s=math.cos(math.radians(yaw)),math.sin(math.radians(yaw)); q=lambda d,z: V(c*d*ln,z,s*d*ln)
        p,r=smooth([q(0,.13),q(.10,.085),q(.20,.075),q(.27,.06),q(.345,.05)],[.075*w,.064*w,.066*w,.05*w,.046*w]); new.append(('toe',tube(p,r,SKIN,10,.9,yaw)))
        p,r=smooth([q(.31,.065),q(.38,.072),q(.45,.045),q(.50,.004)],[.040*w,.036*w,.022*w,.003]); new.append(('toe',tube(p,r,HORN,8,1)))
    feet[side]=new
bm.normal_update(); bm.verts.index_update(); ids={s:[(k,[q.index for q in v]) for k,v in n] for s,n in feet.items()}
me=bpy.data.meshes.new('Kilnwing'); bm.to_mesh(me); me.materials.append(mat); ob=bpy.data.objects.new('Kilnwing',me); bpy.context.collection.objects.link(ob); bpy.data.objects.remove(src)
for p in me.polygons: p.use_smooth=True
v=np.array([q.co[:] for q in me.vertices])
# ---- skeleton (built where the picture's own axes are, +X ahead; turned at the end)
B={}
def bone(n,a,b,par=None): B[n]=(Vector(a),Vector(b),par)
bone('root',(0,0,0),(0,0,.25)); bone('hips',(-.05,0,.84),(.25,0,.87),'root'); bone('chest',(.25,0,.87),(.60,0,.95),'hips')
bone('neck',(.60,0,.95),(.92,0,1.05),'chest'); bone('neck_2',(.92,0,1.05),(1.22,0,1.10),'neck'); bone('head',(1.22,0,1.10),(1.80,0,1.07),'neck_2'); bone('jaw',(1.30,0,1.03),(1.76,0,.90),'head')
T=[(-.05,.84),(-.42,.79),(-.79,.72),(-1.12,.655),(-1.45,.61),(-1.90,.53)]
for i in range(5): bone('tail_%d'%(i+1),(T[i][0],0,T[i][1]),(T[i+1][0],0,T[i+1][1]),'hips' if i==0 else 'tail_%d'%i)
for s,n in ((-1,'.r'),(1,'.l')):
    f=lambda x,y,z: (x,y*s,z)
    bone('thigh'+n,f(.10,.24,.86),f(.17,.31,.61),'hips'); bone('shin'+n,f(.17,.31,.61),f(-.16,.30,.50),'thigh'+n); bone('foot'+n,f(-.16,.30,.50),f(-.02,.305,.11),'shin'+n); bone('toes'+n,f(-.02,.305,.11),f(.24,.305,.05),'foot'+n)
    bone('wing_1'+n,f(.42,.33,1.02),f(.02,.625,1.43),'chest'); bone('wing_2'+n,f(.02,.625,1.43),f(.47,.776,1.78),'wing_1'+n)
    w=f(.47,.776,1.78)
    bone('finger_1a'+n,w,f(-.6,1.248,2.18),'wing_2'+n); bone('finger_1b'+n,f(-.6,1.248,2.18),f(-1.63,1.497,2.19),'finger_1a'+n)
    bone('finger_2a'+n,w,f(-.506,1.07,1.874),'wing_2'+n); bone('finger_2b'+n,f(-.506,1.07,1.874),f(-1.43,1.219,1.614),'finger_2a'+n)
    bone('finger_3a'+n,w,f(-.297,.845,1.616),'wing_2'+n); bone('finger_3b'+n,f(-.297,.845,1.616),f(-1.018,.958,1.27),'finger_3a'+n)
    bone('wing_m'+n,f(.02,.62,1.40),f(-.534,.658,1.032),'wing_1'+n)
arm=bpy.data.armatures.new('Kilnwing_Rig'); ao=bpy.data.objects.new('Kilnwing_Rig',arm); bpy.context.collection.objects.link(ao)
bpy.context.view_layer.objects.active=ao; ao.select_set(True); bpy.ops.object.mode_set(mode='EDIT')
for n,(a,b,p) in B.items():
    e=arm.edit_bones.new(n); e.head=a; e.tail=b; e.roll=0
    if p: e.parent=arm.edit_bones[p]
bpy.ops.object.mode_set(mode='OBJECT')
# ---- weights: heat for the body alone; jaw and feet by hand
for n in ('root','jaw'): arm.bones[n].use_deform=False
body=ob.copy(); body.data=me.copy(); bpy.context.collection.objects.link(body)
b2=bmesh.new(); b2.from_mesh(body.data); b2.verts.ensure_lookup_table(); bmesh.ops.delete(b2,geom=[q for q in b2.verts if q.index>=nbody],context='VERTS'); b2.to_mesh(body.data); b2.free()
bpy.ops.object.select_all(action='DESELECT'); body.select_set(True); ao.select_set(True); bpy.context.view_layer.objects.active=ao
bpy.ops.object.parent_set(type='ARMATURE_AUTO')
names=[b.name for b in arm.bones]; ix={n:i for i,n in enumerate(names)}; W=np.zeros((len(v),len(names)))
for q in body.data.vertices:
    for g in q.groups: W[q.index,ix[body.vertex_groups[g.group].name]]=g.weight
print('broken numbers',int(np.isnan(W).any(1).sum())); W=np.nan_to_num(W,nan=0.0,posinf=0,neginf=0); W[W.sum(1)>0]/=W[W.sum(1)>0].sum(1,keepdims=True)
from mathutils.kdtree import KDTree
kd=KDTree(nbody)
for i in range(nbody): kd.insert(v[i],i)
kd.balance(); twin=np.array([kd.find((p[0],-p[1],p[2]))[1] for p in v[:nbody]]); gap=max((v[:nbody]*[1,-1,1]-v[twin]).max(),0); print('mirror gap',round(float(gap),5))
swap=[ix[n[:-2]+('.r' if n.endswith('.l') else '.l')] if n[-2:] in ('.l','.r') else ix[n] for n in names]
W[:nbody]=W[:nbody]+W[:nbody][twin][:,swap]
W[W.sum(1)>0]/=W[W.sum(1)>0].sum(1,keepdims=True)
bad=np.where(W[:nbody].sum(1)<1e-3)[0]; print('unweighted by heat',len(bad),'of',nbody)
bpy.data.objects.remove(body)
E0=[tuple(e.vertices) for e in me.edges]; nb=[[] for _ in v]
for a,b in E0: nb[a].append(b); nb[b].append(a)
for _ in range(30):
    z=[i for i in bad if W[i].sum()<1e-3]
    if not z: break
    for i in z:
        q=[j for j in nb[i] if W[j].sum()>1e-3]
        if q: W[i]=W[q].mean(0)
def only(mask,allowed):
    """keep to the bones a part can belong to"""
    k=[ix[n] for n in names if not any(n.startswith(a) for a in allowed)]; W[np.ix_(np.where(mask)[0],k)]=0
side=v[:,1]
for s,n,o in ((-1,'.r','.l'),(1,'.l','.r')):
    far=np.array([m.endswith(o) for m in names]); W[np.ix_(np.where(side*s>.02)[0],np.where(far)[0])]=0
legm=(abs(side)>.1)&(v[:,2]<.62)&(v[:,0]>-.45)&(v[:,0]<.5); only(legm,('thigh','shin','foot','toes','hips'))
only((v[:,0]>1.0)&(v[:,2]<1.6)&(abs(side)<.4),('neck','head','chest')); only(v[:,0]<-.5,('tail','hips','finger','wing'))
only((v[:,0]<-.5)&(abs(side)<.28)&(v[:,2]<.95),('tail','hips'))
for _ in range(60):
    z=[i for i in range(nbody) if W[i].sum()<1e-3]
    if not z: break
    W2=W.copy()
    for i in z:
        q=[j for j in nb[i] if W[j].sum()>1e-3]
        W2[i]=W[q].mean(0) if q else 0
    W=W2
print('left empty',len(z))
W/=np.maximum(W.sum(1,keepdims=True),1e-9)
# feet
bl,bt=Vector((-.16,.30,.50)),.16
for s,parts in ids.items():
    n='.l' if s>0 else '.r'
    for kind,vs in parts:
        for i in vs:
            W[i]=0; t=1.0 if kind=='toe' else float(np.clip((.17-v[i,2])/.10,0,1)); W[i,ix['toes'+n]]=t; W[i,ix['foot'+n]]=1-t
# jaw: nearer (along the skin) to the chin than to the crown of the snout
front=(v[:,0]>1.24)&(abs(side)<.3)&(v[:,2]<1.5)
def dist(seeds):
    D=np.full(len(v),9e9); h=[]
    for i in seeds: D[i]=0; h.append((0,i))
    heapq.heapify(h)
    while h:
        d,i=heapq.heappop(h)
        if d>D[i]: continue
        for j in nb[i]:
            if not front[j]: continue
            e=d+np.linalg.norm(v[i]-v[j])
            if e<D[j]: D[j]=e; heapq.heappush(h,(e,j))
    return D
lipz=np.interp(v[:,0],[1.24,1.30,1.46,1.56,1.64,1.74,1.85],[1.02,1.05,1.02,.99,.965,.965,.96])
up=dist(np.where(front&(v[:,2]>lipz+.055))[0]); lo=dist(np.where(front&(v[:,2]<lipz-.065))[0])
J=np.where(front,(lo<up).astype(float),0.0)
hinge=np.clip((v[:,0]-1.24)/.16,0,1); J*=hinge
for _ in range(6):
    K2=J.copy()
    for i in np.where(front&(v[:,0]<1.47))[0]: K2[i]=.4*J[i]+.6*np.mean([J[j] for j in nb[i]])
    J=K2
hw=W[:,ix['head']]+W[:,ix['neck_2']]*0; W[:,ix['jaw']]=W.sum(1)*J; 
for n in names:
    if n!='jaw': W[:,ix[n]]*=(1-J)
W/=np.maximum(W.sum(1,keepdims=True),1e-9)
arm.bones['jaw'].use_deform=True
bm=bmesh.new(); bm.from_mesh(me); uvl=bm.loops.layers.uv[0]; bm.verts.ensure_lookup_table(); base=len(bm.verts)
Jv=J; span=[f for f in bm.faces if all(q.index<nbody for q in f.verts) and min(q.co.x for q in f.verts)>1.44 and all(front[q.index] for q in f.verts) and max(Jv[q.index] for q in f.verts)>.5>min(Jv[q.index] for q in f.verts)]
print('joined-teeth faces cut',len(span)); edge=set(q.index for f in span for q in f.verts)
bmesh.ops.delete(bm,geom=span,context='FACES_ONLY'); bm,uvl=settle(bm)
upz=lambda x: float(np.interp(x,[1.36,1.46,1.56,1.66,1.74],[1.045,1.035,1.03,1.03,1.03]))      # where the teeth grow from
loz=lambda x: float(np.interp(x,[1.36,1.46,1.56,1.66,1.74],[1.02,.985,.955,.93,.935]))
def hw(x,lower):
    m=front&(abs(v[:,0]-x)<.04)&((v[:,2]<loz(x)+.02)&(v[:,2]>loz(x)-.06) if lower else (v[:,2]>upz(x)-.02)&(v[:,2]<upz(x)+.05)); return float(np.percentile(abs(v[m,1]),88)) if m.sum()>3 else .1
DARK=(536,628,34,16); RED=(60,880,50,60); add={}
def mark(vs,w):
    for q in vs: add[q]=w
def sheet(zf,w,up,hwf):
    xs=np.linspace(1.33,1.73,7); rows=[]
    for x in xs:
        h=hwf(x)*.9; rows.append([bm.verts.new((x,h*t,zf(x)+ (up*.035*(1-t*t)))) for t in (-1,-.5,0,.5,1)])
    for a,b in zip(rows,rows[1:]):
        for k in range(4):
            q=(a[k],a[k+1],b[k+1],b[k]) if up<0 else (a[k],b[k],b[k+1],a[k+1]); f=bm.faces.new(q); f.smooth=True
            for l in f.loops: l[uvl].uv=uvof(DARK,l.vert.co.x*9,l.vert.co.y*9)
    mark([q for r in rows for q in r],w); return rows
roof=sheet(lambda x: upz(x)+.004,0.0,1,lambda x: hw(x,False)); floor=sheet(lambda x: loz(x)-.012,1.0,-1,lambda x: hw(x,True))
for k in range(4):
    f=bm.faces.new((floor[0][k],floor[0][k+1],roof[0][k+1],roof[0][k])); f.smooth=True
    for l in f.loops: l[uvl].uv=uvof(DARK,.5,.5)
    for a,b in ((floor,roof),):
        pass
def cone(root,tip,r,patch,w,bend=0):
    d=tip-root; s0=d.normalized(); a=Vector((0,1,0)); a=(a-s0*a.dot(s0)).normalized(); b=s0.cross(a); rings=[]
    for t,k in ((-.12,1),(.35,.86),(.72,.52)):
        c=root+d*t+Vector((-bend*(t*t),0,0)); rings.append([bm.verts.new(c+(a*math.cos(u*math.pi/3.5)+b*math.sin(u*math.pi/3.5))*r*k) for u in range(7)])
    e=bm.verts.new(tip+Vector((-bend,0,0)))
    for p,q in zip(rings,rings[1:]):
        for u in range(7): f=bm.faces.new((p[u],p[(u+1)%7],q[(u+1)%7],q[u])); f.smooth=True
    for u in range(7): f=bm.faces.new((rings[-1][u],rings[-1][(u+1)%7],e)); f.smooth=True
    vs=[q for r in rings for q in r]+[e]
    for f in {f for q in vs for f in q.link_faces}:
        for l in f.loops: l[uvl].uv=uvof(patch,.5+l.vert.co.y*2,.5+l.vert.co.z*2)
    mark(vs,w)
TOOTH=(931,679,18,18)
for s in (-1,1):
    for x,l,r in ((1.47,.030,.011),(1.515,.038,.012),(1.56,.034,.012),(1.605,.048,.014),(1.665,.092,.020),(1.72,.040,.013)):
        y=hw(x,False)*.93*s; cone(Vector((x,y,upz(x)+.006)),Vector((x-.006,y*.97,upz(x)-l)),r,TOOTH,0.0,.012)
    for x,l,r in ((1.49,.026,.011),(1.54,.032,.012),(1.585,.028,.012),(1.635,.034,.012),(1.715,.066,.017)):
        y=hw(x,True)*.86*s; cone(Vector((x,y,loz(x)-.012)),Vector((x,y*.98,loz(x)+l)),r,TOOTH,1.0,.008)
tp=[Vector((1.34,0,1.0)),Vector((1.44,0,.975)),Vector((1.54,0,.955)),Vector((1.62,0,.945)),Vector((1.68,0,.952))]; n0=len(bm.verts); p,r=smooth(tp,[.034,.036,.034,.026,.008]); mark(tube(p,r,RED,8,.38),1.0)
bm.verts.index_update(); extra={q.index:w for q,w in add.items()}; bm.to_mesh(me); bm.free()
v=np.array([q.co[:] for q in me.vertices]); W=np.vstack([W,np.zeros((len(v)-len(W),len(names)))])
for i,w in extra.items(): W[i,ix['jaw']]=w; W[i,ix['head']]=1-w
for n in names: ob.vertex_groups.new(name=n)
for i in range(len(v)):
    k=np.argsort(-W[i])[:4]; t=W[i,k].sum()
    for j in k:
        if W[i,j]/t>.005: ob.vertex_groups[names[j]].add([i],float(W[i,j]/t),'REPLACE')
# ---- turned to face -Y, life size
R=Matrix.Scale(S,4)@Matrix.Rotation(-math.pi/2,4,'Z')
me.transform(R); arm.transform(R); me.update()
bpy.ops.object.select_all(action='DESELECT'); bpy.context.view_layer.objects.active=ao; ao.select_set(True); bpy.ops.object.mode_set(mode='EDIT')
for e in arm.edit_bones: e.roll=0
bpy.ops.object.mode_set(mode='OBJECT')
ob.parent=ao; m=ob.modifiers.new('rig','ARMATURE'); m.object=ao
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('wy5.blend'))
print('WY5 verts',len(v),'faces',len(me.polygons),'jaw verts',int((J>.5).sum()),'bones',len(names))
