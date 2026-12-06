# Claude, 2026-12-06: SightForge batch 2 (pets, monsters, elites, item icons). Runs in a folder holding atlas*.png from the studio PC.
# cut the transferred atlas into sprites, drop tiny stray specks, write a 6x review sheet
import json
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
NAMES="""batling beetle cat dfire dice dthunder dwater dwind e_gnasher e_knight e_mourner fox gloam golem hound i_axe i_brass i_crystal i_dagger i_jerkin i_mace i_mail i_plate i_sword i_tin moth phoenix pup s_lamphook s_lamplantern toad u_cowardsmail u_emberblade u_gloamheart u_gravecleaver u_marenslamp u_wardenshroud wisp""".split()
order=[n+'_pal' for n in NAMES]+[n+'_own' for n in NAMES]
for m in ('skeleton_s33','bat_s44','shade_s22','rat_s22'):
    order+=[m+'_v%d'%i for i in range(6)]
at=np.asarray(Image.open('atlas.png').convert('RGBA'))
out={}
for i,n in enumerate(order):
    x,y=(i%16)*24,(i//16)*24
    c=at[y:y+24,x:x+24].copy()
    a=c[...,3]>0
    lbl,k=nd.label(a,structure=np.ones((3,3)))
    if k>1:
        sizes=nd.sum(a,lbl,range(1,k+1))
        for j,s in enumerate(sizes):
            if s<=3: c[lbl==j+1]=0
    a=c[...,3]>0
    ys,xs=np.nonzero(a)
    c=c[:ys.max()+1,:xs.max()+1]
    out[n]=c
    Image.fromarray(c).save('%s.png'%n)
np.save('sprites.npy',out,allow_pickle=True)
# review: pal vs own side by side, 6x
sc=6
rows=[(n,[out[n+'_pal'],out[n+'_own']]) for n in NAMES]
per=6;W=per*(2*22*sc+40);H=((len(rows)+per-1)//per)*(22*sc+24)
sh=Image.new('RGBA',(W,H),(30,26,36,255));d=ImageDraw.Draw(sh)
for i,(n,ims) in enumerate(rows):
    x0,y0=(i%per)*(2*22*sc+40),(i//per)*(22*sc+24);d.text((x0+4,y0+2),n,fill=(230,220,200,255));xx=x0+4
    for im in ims:
        b=Image.fromarray(im).resize((im.shape[1]*sc,im.shape[0]*sc),Image.NEAREST);sh.alpha_composite(b,(xx,y0+16));xx+=22*sc+12
sh.save('review.png');print(sh.size)
