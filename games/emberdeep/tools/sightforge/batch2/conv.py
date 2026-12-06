# Claude, 2026-12-06: SightForge batch 2 (pets, monsters, elites, item icons). Runs in a folder holding atlas*.png from the studio PC.
# PNG sprites -> Emberdeep char-grid sprites with their own palette: {p:'hex,hex,..',r:[rows]} ('.' = clear)
import colorsys, sys, json
import numpy as np
from PIL import Image
AL='abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'
def lift(c,k=1.45,add=.07):
    out=c.copy()
    for y,x in zip(*np.nonzero(c[...,3])):
        r,g,b=c[y,x,:3]/255;h,s,v=colorsys.rgb_to_hsv(r,g,b)
        if v<.2: continue          # keep the outline dark
        v=min(1,v*k+add);r,g,b=colorsys.hsv_to_rgb(h,s,v);out[y,x,:3]=[round(r*255),round(g*255),round(b*255)]
    return out
def enc(path,flip=False,lift_k=None):
    c=np.asarray(Image.open(path).convert('RGBA')).copy()
    if lift_k:c=lift(c,lift_k)
    if flip:c=c[:,::-1]
    cols=[];rows=[]
    for row in c:
        s=''
        for p in row:
            if p[3]<128:s+='.';continue
            hx='#%02x%02x%02x'%tuple(p[:3])
            if hx not in cols:cols.append(hx)
            s+=AL[cols.index(hx)]
        rows.append(s)
    return {'p':','.join(cols),'r':rows}
if __name__=='__main__':
    print(json.dumps(enc(sys.argv[1])))
