# the strides with each weapon in hand, as the game shows them now
import sys; from make1 import *
w,clips,tag=sys.argv[1],sys.argv[2].split(','),sys.argv[3]; b=Body('Male.blend',w); cams=stage(); os.makedirs('f',exist_ok=True); out=[];lb=[]
for o in list(bpy.data.objects):
    if o.type=='MESH' and o.parent and o.parent.name.startswith('Armature'): o.hide_render=True
for c in clips:
    n=len(b.clip(c)[0])-1
    for v in ('side','front'):
        for i in range(6):
            b.apply(b.at(c,n/30*i/6,True)); f='f/%s_%s_%s_%d.jpg'%(tag,c,v,i); shoot(cams,v,f,(0,0,0)); out.append(f); lb.append(c if i==0 else '')
sheet(out,tag+'.jpg',12,lb,w=170)
