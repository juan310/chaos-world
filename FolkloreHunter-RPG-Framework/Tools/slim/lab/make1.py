# bakes the new clips into a lab body, plays a combo with the game's timing, writes a contact sheet (side+front) and a foot-slide table
import sys; sys.path.insert(0,'.'); sys.path.insert(0,'/tmp/claude-0/s/314684758492/scratchpad/fh/FolkloreHunter-RPG-Framework/Tools/slim')
from lab import *
import lab, choreo, retarget, combat_clips as cc
REMAP={'heavy_chop':'SnS_Heavy_Chop','rising_slash':'SnS_Rising_Slash','spin':'SnS_Spin'}
def remap(w,ms):
    if w=='katana':
        for k,v in {'rising_slash':'Katana_Rise','spirit_1':'Katana_Cross','fade_slash':'Katana_Fade','iai_slash':'Katana_Cross','foresight_counter':'Katana_Cross','foresight_slash':'Katana_Cross','lateral_fade':'Katana_Fade'}.items(): ms[k]['anim']=v
    if w=='lance':
        for k,m in ms.items():
            m['anim']={'1H_Melee_Attack_Stab':'Lance_Thrust','1H_Melee_Attack_Slice_Horizontal':'Lance_Sweep'}.get(m['anim'],m['anim'])
            if k=='mid_3': m['anim']='Lance_Drive'
    if w=='sns':
        pass
        for k,v in REMAP.items(): ms[k]['anim']=v
    return ms
def build(blend,w,only=None):
    b=Body(blend,w); rig=choreo.Rig(b.arm); src=retarget.Source('m2m'); mk=cc.Maker(rig,src); T={}
    for t in (cc.SWORD,)+tuple(getattr(cc,n) for n in ('KATANA','LANCE','BOW') if hasattr(cc,n)): T.update(t)
    for n,sp in T.items():
        if only and n not in only: continue
        b.acts[n]=mk.make(n,sp); b.cache.pop(n,None)
    for o in []: pass
    b.spec=T; b.k=rig.k
    for o in list(bpy.data.objects):
        if o.type=='MESH' and o.parent and o.parent.name.startswith('Armature'): o.hide_render=True
    return b
if __name__=='__main__':
    w,seq,tag=sys.argv[1],sys.argv[2].split(','),sys.argv[3]; bl=sys.argv[4] if len(sys.argv)>4 else 'Male.blend'; views=(sys.argv[5] if len(sys.argv)>5 else 'side,front').split(','); ev=int(sys.argv[6]) if len(sys.argv)>6 else 2
    ms=moveset(w); 
    remap(w,ms)
    need={READY[w]}|{ms[m]['anim'] for m in seq}; b=build(bl,w,need); fr=simulate(b,w,seq)
    # planted feet: how far each foot slides while its ball is down
    sl={}; pr=None; Z={q:np.percentile([b.fk(p)[b.ix['toes.'+q]][2,3]*b.sc for _,p,_,_,_ in fr],20) for q in 'lr'}; tot={}
    for t,p,root,nm,mt in fr:
        W=b.fk(p); now={}
        for q in 'lr': c=W[b.ix['toes.'+q]][:3,3]*b.sc; now[q]=(c[0]+root[0],c[1]+root[1],c[2])
        if pr:
            for q in 'lr':
                if abs(now[q][2]-Z[q])<.015 and abs(pr[q][2]-Z[q])<.015: sl[nm]=sl.get(nm,0)+math.hypot(now[q][0]-pr[q][0],now[q][1]-pr[q][1]); tot[nm]=tot.get(nm,0)+1
        pr=now
    print('PLANTED frames',tot)
    print('SLIDE cm',{k:round(v*100) for k,v in sl.items()},'speeds',{m:round(ms[m].get('_speed',1),2) for m in seq})
    cams=stage(); os.makedirs('f',exist_ok=True); out=[];lb=[]
    for v in views:
        for i,(t,p,root,nm,mt) in enumerate(fr):
            if i%ev: continue
            b.apply(p,root); f='f/%s_%s_%03d.jpg'%(tag,v,i); shoot(cams,v,f,root); out.append(f); lb.append('%s %.2f'%(nm,mt))
        while len(out)%12: out.append(out[-1]); lb.append('')
    sheet(out,tag+'.jpg',12,lb,w=170); print('SHEET',len(out))
