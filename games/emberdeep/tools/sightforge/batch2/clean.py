# Claude, 2026-12-06: SightForge batch 2 (pets, monsters, elites, item icons). Runs in a folder holding atlas*.png from the studio PC.
import numpy as np
from PIL import Image, ImageDraw
from collections import Counter
def clean(c):
    c=c.copy()
    for it in range(3):
        a=c[...,3]>0;H,W=a.shape
        pad=np.pad(a,1)
        border=a&~(pad[:-2,1:-1]&pad[2:,1:-1]&pad[1:-1,:-2]&pad[1:-1,2:])
        cols=Counter(tuple(c[y,x,:3]) for y,x in zip(*np.nonzero(border)))
        if not cols:break
        lum=lambda t:.3*t[0]+.59*t[1]+.11*t[2]
        dark=min(lum(k) for k in cols)
        out=[k for k in cols if lum(k)>dark+45]   # border pixels clearly lighter than the outline
        changed=False
        for y,x in zip(*np.nonzero(border)):
            if tuple(c[y,x,:3]) in out:c[y,x]=0;changed=True
        if not changed:break
    # outline pixels with no body pixel next to them
    a=c[...,3]>0;lumA=.3*c[...,0]+.59*c[...,1]+.11*c[...,2]
    for y,x in zip(*np.nonzero(a)):
        nb=[(y+dy,x+dx) for dy in(-1,0,1) for dx in(-1,0,1) if (dy or dx) and 0<=y+dy<a.shape[0] and 0<=x+dx<a.shape[1] and a[y+dy,x+dx]]
        if len(nb)<=1:c[y,x]=0
    a=c[...,3]>0;ys,xs=np.nonzero(a)
    return c[ys.min():ys.max()+1,xs.min():xs.max()+1]
if __name__=='__main__':
    import glob,os
    os.makedirs('clean',exist_ok=True)
    names=sorted(glob.glob('*_own.png'))+sorted(glob.glob('*_pal.png'))+sorted(glob.glob('*_v?.png'))
    for f in names:
        c=clean(np.asarray(Image.open(f).convert('RGBA')));Image.fromarray(c).save('clean/'+f)
    sc=6;sel=[f for f in names if f.endswith('_own.png')]
    per=10;W=per*(22*sc+16);H=((len(sel)+per-1)//per)*(22*sc+22)
    sh=Image.new('RGBA',(W,H),(30,26,36,255));d=ImageDraw.Draw(sh)
    for i,f in enumerate(sel):
        im=Image.open('clean/'+f);x0,y0=(i%per)*(22*sc+16),(i//per)*(22*sc+22);d.text((x0+2,y0+2),f[:-8],fill=(230,220,200,255))
        sh.alpha_composite(im.resize((im.width*sc,im.height*sc),Image.NEAREST),(x0+2,y0+16))
    sh.save('review_clean.png');print(sh.size)
