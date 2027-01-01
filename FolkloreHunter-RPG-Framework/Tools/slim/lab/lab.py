# Combat animation lab: plays clips the way the game does (speed fitted so the strike lands on time, cross-fades, step-in)
import bpy, math, sys, json, os, time
import numpy as np
from mathutils import Vector, Matrix, Quaternion
SHOW={'sns':('1H_Sword','Round_Shield'),'katana':('Hunt_Katana',),'lance':('Hunt_Lance','Hunt_TowerShield'),'bow':('Hunt_Bow','Hunt_Quiver','Hunt_NockedArrow')}
READY={'sns':'Idle_Combat','katana':'2H_Melee_Idle','lance':'Lance_Idle','bow':'Bow_Idle'}
def qslerp(a,b,t):
    d=(a*b).sum(-1,keepdims=True); b=np.where(d<0,-b,b); d=np.clip(np.abs(d),0,1)
    th=np.arccos(np.clip(d,-1,1)); s=np.sin(th)
    w0=np.where(s<1e-4,1-t,np.sin((1-t)*th)/np.maximum(s,1e-6)); w1=np.where(s<1e-4,t,np.sin(t*th)/np.maximum(s,1e-6))
    q=w0*a+w1*b; return q/np.linalg.norm(q,axis=-1,keepdims=True)
class Body:
    def __init__(s,blend,weapon='sns'):
        bpy.ops.wm.open_mainfile(filepath=blend)
        s.arm=next(o for o in bpy.data.objects if o.type=='ARMATURE'); s.names=[b.name for b in s.arm.pose.bones]
        for b in s.arm.pose.bones: b.rotation_mode='QUATERNION'
        s.ix={n:i for i,n in enumerate(s.names)}; s.cache={}; s.weapon=weapon; s.show(weapon)
        # the scale of the armature object
        s.sc=s.arm.matrix_world.to_scale()[0]; s.base=s.arm.matrix_world.copy()
        s.acts={a.name.split('|')[-1]:a for a in bpy.data.actions}
        s.rest=np.array([np.array(b.bone.matrix_local) for b in s.arm.pose.bones]); s.par=[s.ix[b.parent.name] if b.parent else -1 for b in s.arm.pose.bones]
        s.order=[]; todo=[i for i,p in enumerate(s.par) if p<0]
        while todo: i=todo.pop(0); s.order.append(i); todo+=[j for j,p in enumerate(s.par) if p==i]
        s.rel=np.array([s.rest[i] if s.par[i]<0 else np.linalg.inv(s.rest[s.par[i]])@s.rest[i] for i in range(len(s.names))])
    def show(s,w):
        keep=SHOW[w]
        for o in bpy.data.objects:
            if o.type=='MESH' and o.parent_type=='BONE': o.hide_render=o.hide_viewport=o.name not in keep
    def clip(s,name):
        if name in s.cache: return s.cache[name]
        a=s.acts[name]; ad=s.arm.animation_data or s.arm.animation_data_create(); ad.action=a
        if a.slots: ad.action_slot=a.slots[0]
        f0,f1=[int(round(x)) for x in a.frame_range]; Q=[];L=[]
        for f in range(f0,f1+1):
            bpy.context.scene.frame_set(f)
            q=[];l=[]
            for b in s.arm.pose.bones: q.append(b.rotation_quaternion[:]); l.append(b.location[:])
            Q.append(q);L.append(l)
        ad.action=None
        Q=np.array(Q);L=np.array(L); s.cache[name]=(Q,L); return s.cache[name]
    def at(s,name,t,loop=False):       # t seconds
        Q,L=s.clip(name); n=len(Q); x=t*30
        x=x%(n-1) if loop else min(max(x,0),n-1)
        i=int(x); j=min(i+1,n-1); u=x-i
        return qslerp(Q[i],Q[j],u),L[i]*(1-u)+L[j]*u
    def length(s,name): return (len(s.clip(name)[0])-1)/30
    def fk(s,pose):
        Q,L=pose; W=[None]*len(Q)
        for i in s.order:
            w,x,y,z=Q[i]; M=np.eye(4)
            M[:3,:3]=[[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]]; M[:3,3]=L[i]
            m=s.rel[i]@M; W[i]=m if s.par[i]<0 else W[s.par[i]]@m
        return np.array(W)
    def peak(s,name):
        if ('pk',name) in s.cache: return s.cache[('pk',name)]
        T=s.length(name); h=s.ix['handslot.r'] if 0 else s.ix['hand.r']; best=0;bt=.45;prev=None
        for i in range(41):
            p=s.fk(s.at(name,T*i/40))[h][:3,3]
            if prev is not None:
                v=np.linalg.norm(p-prev); t=(i-.5)/40
                if v>best and .1<t<.9: best=v;bt=t
            prev=p
        s.cache[('pk',name)]=bt; return bt
    def apply(s,pose,root=(0,0,0),yaw=0):
        Q,L=pose
        for i,b in enumerate(s.arm.pose.bones): b.rotation_quaternion=Q[i]; b.location=L[i]
        s.arm.matrix_world=Matrix.Translation(Vector(root))@Matrix.Rotation(yaw,4,'Z')@s.base
def m2q(R):
    return np.array(Matrix(R[:3,:3].tolist()).to_quaternion()[:])
def q2m(q): return np.array(Quaternion(q).normalized().to_matrix())
def between(a,b):   # the shortest turn that takes direction a to b
    return np.array(Vector(a).rotation_difference(Vector(b)).to_matrix())
def turn(Ra,Rb,v,front,w):
    """From turn Ra to Rb with the axis v (the blade, the shield's face) going the short way, the roll about it spread evenly.
    More than a quarter circle apart it swings round the front, never through the body."""
    a,b=Ra@v,Rb@v; ang=math.degrees(math.acos(np.clip(a.dot(b),-1,1))); c=.8*min(1,max(0,(ang-90)/70))
    def d(x): return unit(a*(1-x)+b*x+front*(4*x*(1-x)*c))
    def go(x):
        M=Ra.copy(); p=a; n=6
        for i in range(1,n+1): q=d(x*i/n); M=between(p,q)@M; p=q
        return M
    Z=go(1); k=unit(np.cross(v,[.3,.5,.8])); x,y=Z@k,Rb@k; roll=math.atan2(np.dot(np.cross(x,y),b),np.dot(x,y))
    return go(w)@np.array(Quaternion(Vector(v),roll*w).to_matrix())
def unit(v): return v/max(1e-9,np.linalg.norm(v))
def carry(s,pa,pb,w):
    """Pose a toward pose b: joints turn the short way, but each arm is led by its hand (place and turn seen from the chest), so
    a weapon goes the short way too; a left hand that holds the same handle in both poses stays on it. Same as PoseCarry.cs."""
    q=qslerp(pa[0],pb[0],w); l=pa[1]*(1-w)+pb[1]*w; A,B=s.fk(pa),s.fk(pb); W=s.fk((q,l)); q=q.copy(); ch=s.ix['chest']
    hr=s.ix['hand.r']; hl=s.ix['hand.l']; grip=np.linalg.norm(A[hr][:3,3]-A[hl][:3,3])*s.sc<.3 and np.linalg.norm(B[hr][:3,3]-B[hl][:3,3])*s.sc<.3
    done={}
    for S in 'rl':
        u,lo,h=[s.ix[n+'.'+S] for n in ('upperarm','lowerarm','hand')]; f=ch
        if S=='l' and grip: f=hr
        ref=W[ch] if f==ch else done['r']
        Ha,Hb=np.linalg.inv(A[f])@A[h],np.linalg.inv(B[f])@B[h]; H=np.eye(4); H[:3,3]=Ha[:3,3]*(1-w)+Hb[:3,3]*w; v=unit(s.rel[s.ix['handslot.'+S]][:3,1]); H[:3,:3]=turn(Ha[:3,:3],Hb[:3,:3],v,unit(np.linalg.inv(B[f])[:3,:3]@np.array([0,-1.,0])),w); H=ref@H
        Ea,Eb=np.linalg.inv(A[ch])@A[lo],np.linalg.inv(B[ch])@B[lo]; E0=(W[ch]@np.append(Ea[:3,3]*(1-w)+Eb[:3,3]*w,1))[:3]
        P=W[u][:3,3]; l1=np.linalg.norm(A[lo][:3,3]-A[u][:3,3]); l2=np.linalg.norm(A[h][:3,3]-A[lo][:3,3]); d=H[:3,3]-P; D=min(np.linalg.norm(d),(l1+l2)*.9995); d=unit(d); D=max(D,abs(l1-l2)*1.001)
        x=(l1*l1-l2*l2+D*D)/(2*D); y=math.sqrt(max(0,l1*l1-x*x)); n=E0-P; n=unit(n-d*n.dot(d)); E=P+d*x+n*y; T=P+d*D
        U=between(W[lo][:3,3]-P,E-P)@W[u][:3,:3]
        L0=U@(np.linalg.inv(W[u][:3,:3])@W[lo][:3,:3]); hd=(L0@(np.linalg.inv(W[lo])@W[h])[:3,3]); Lw=between(hd,T-E)@L0
        M=np.eye(4); M[:3,:3]=H[:3,:3]; M[:3,3]=T; done[S]=M
        par=W[s.par[u]][:3,:3]@s.rel[u][:3,:3]; q[u]=m2q(par.T@U); q[lo]=m2q((U@s.rel[lo][:3,:3]).T@Lw); q[h]=m2q((Lw@s.rel[h][:3,:3]).T@H[:3,:3])
    return q,l
class Play:      # the game's cross-fading player
    def __init__(s,body): s.b=body; s.layers=[]
    def play(s,name,speed=1,fade=.12,loop=False,t0=0,restart=True): 
        if not restart and s.layers and s.layers[-1]['n']==name: return
        if CARRY:
            s.snap=s.out if s.layers else None; s.layers=[dict(n=name,sp=speed,t=t0,f=fade,a=0 if s.layers else 1,loop=loop)]; return
        s.layers.append(dict(n=name,sp=speed,t=t0,f=fade,a=0 if s.layers else 1,loop=loop)); s.layers=s.layers[-3:]
    def tick(s,dt):
        for k in s.layers: k['t']+=dt*k['sp']; k['a']=min(1,k['a']+dt/max(k['f'],1e-4))
        P=None
        if CARRY:
            k=s.layers[0]; P=s.b.at(k['n'],k['t'],k['loop']); a=k['a']
            if s.snap is not None and a<1: P=carry(s.b,s.snap,P,a*a*(3-2*a))
            s.out=P; return P
        for k in s.layers:
            q,l=s.b.at(k['n'],k['t'],k['loop'])
            P=(q,l) if P is None else (qslerp(P[0],q,k['a']),P[1]*(1-k['a'])+l*k['a'])
        return P
MOVES=None; CARRY=True
def moveset(w):
    global MOVES
    if MOVES is None:
        d=json.load(open('/tmp/claude-0/s/314684758492/scratchpad/fh/FolkloreHunter-RPG-Framework/Assets/Resources/Data/content.json')); MOVES={m['id']:{x['id']:x for x in m['moves']} for m in d['huntMovesets']}
    return MOVES[{'sns':'sword_shield'}.get(w,w)]
def simulate(body,w,seq,lead=.3,tail=.5,fps=30,hit=True,ready=None,chain=None):
    """seq: move ids chained at their chain window; yields (time,pose,root,tag)"""
    ms=moveset(w); pl=Play(body); rd=ready or READY[w]; pl.play(rd,loop=True,t0=.1); out=[]; dt=1/120; t=0; y=0; i=-1; mv=None; mt=0; stop=0; T=lead; state='ready'; nextf=0; done=None; hitdone=False
    while True:
        if state=='ready' and t>=T and i+1<len(seq): i+=1; mv=ms[seq[i]]; mt=0; state='move'; hitdone=False; start(pl,body,mv)
        elif state=='move':
            tot=mv['windup']+mv['active']+mv['recovery']
            if i+1<len(seq) and mt/tot>=(chain or mv['chainFrom']): i+=1; mv=ms[seq[i]]; mt=0; hitdone=False; start(pl,body,mv)
            elif mt>=(body.length(mv['anim'])/mv['_speed'] if getattr(body,'spec',{}).get(mv['anim'],{}).get('impact') else tot): state='end'; done=t; pl.play(rd,fade=.18 if CARRY else .12,loop=True)
        if state=='end' and t-done>tail: break
        if t>=nextf-1e-6: out.append((t,pl.tick(0),(0,y,0),mv['id'] if state=='move' else state,mt)); nextf+=1/fps
        t+=dt
        if stop>0: stop-=dt; continue
        if state=='move':
            mt+=dt
            sp=getattr(body,'spec',{}).get(mv['anim'])
            if sp and sp.get('impact'):
                import combat_clips as cc; st=sp.get('steps') or cc.STEPS[mv['anim']]; v=mv['_speed']; y-=cc.curve(st,mt*v)-cc.curve(st,(mt-dt)*v)
            elif mt<mv['windup']: y-=mv.get('forwardStep',0)/max(.05,mv['windup'])*dt
            if hit and not hitdone and mt>=mv['windup']+mv['active']*.5: hitdone=True; stop=mv.get('hitstop',.05)
            if mv['windup']<=mt<mv['windup']+mv['active'] and mv.get('travel'): y-=mv['travel']*dt
        pl.tick(dt)
    return out
def start(pl,body,mv):
    n=mv['anim']; L=body.length(n); sp=min(2.6,max(.45,body.peak(n)*L/max(.05,mv['windup']+mv['active']*.5)))
    if getattr(body,'spec',{}).get(n,{}).get('impact'): sp=body.spec[n]['impact']/(mv['windup']+mv['active']*.5)
    mv['_speed']=sp; pl.play(n,sp,.1 if CARRY else .08)
# ---------- pictures
def stage(res=(300,340),ortho=2.5):
    sc=bpy.context.scene; sc.render.engine='BLENDER_WORKBENCH'; sh=sc.display.shading; sh.light='STUDIO'; sh.color_type='TEXTURE'; sh.show_shadows=True; sh.show_object_outline=False; sh.show_cavity=True
    sc.display.render_aa='5'; sc.render.resolution_x,sc.render.resolution_y=res; sc.render.resolution_percentage=100; sc.render.image_settings.file_format='JPEG'; sc.render.image_settings.quality=88
    w=sc.world or bpy.data.worlds.new('w'); sc.world=w; sh.background_type='VIEWPORT'; sh.background_color=(.33,.36,.40)
    me=bpy.data.meshes.new('floor'); V=[];F=[]
    for a in range(-12,13):
        for b in range(-16,9):
            if (a+b)%2==0: k=len(V); V+=[(a*.5,b*.5,0),(a*.5+.5,b*.5,0),(a*.5+.5,b*.5+.5,0),(a*.5,b*.5+.5,0)]; F.append((k,k+1,k+2,k+3))
    me.from_pydata(V,[],F); o=bpy.data.objects.new('floor',me); sc.collection.objects.link(o); m=bpy.data.materials.new('floor'); m.diffuse_color=(.24,.27,.30,1); me.materials.append(m)
    cams={}
    for n in ('side','front','game'):
        cd=bpy.data.cameras.new(n); c=bpy.data.objects.new(n,cd); sc.collection.objects.link(c); cams[n]=c
        if n=='game': cd.lens_unit='FOV'; cd.angle=math.radians(50)
        else: cd.type='ORTHO'; cd.ortho_scale=ortho
    return cams
def aim(c,pos,at): c.location=pos; d=Vector(at)-Vector(pos); c.rotation_euler=d.to_track_quat('-Z','Y').to_euler()
def shoot(cams,view,path,root,y0=None):
    sc=bpy.context.scene; c=cams[view]; x,y,z=root; yy=y if y0 is None else y0
    if view=='side': aim(c,(-6,yy,1.0),(0,yy,1.0))
    elif view=='front': aim(c,(3.0,yy-5.2,1.6),(0,yy,1.0))
    else: aim(c,(1.1,yy+3.6,2.2),(0,yy-.6,1.1))
    sc.camera=c; sc.render.filepath=path; bpy.ops.render.render(write_still=True)
def sheet(files,out,cols,labels=None,w=None):
    from PIL import Image,ImageDraw
    im=[Image.open(f) for f in files]
    if w: im=[i.resize((w,int(i.size[1]*w/i.size[0]))) for i in im]
    a,b=im[0].size; rows=-(-len(im)//cols); S=Image.new('RGB',(a*cols,b*rows)); d=ImageDraw.Draw(S)
    for k,i in enumerate(im):
        S.paste(i,((k%cols)*a,(k//cols)*b))
        if labels: d.text(((k%cols)*a+4,(k//cols)*b+3),labels[k],fill=(255,240,120))
    S.save(out,quality=88)
