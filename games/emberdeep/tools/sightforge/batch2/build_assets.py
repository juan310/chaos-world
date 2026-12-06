# Claude, 2026-12-06: SightForge batch 2 (pets, monsters, elites, item icons). Runs in a folder holding atlas*.png from the studio PC.
import json, numpy as np
from PIL import Image
from conv import enc, lift
OUTL=(18,14,22,255)
def outline(c):
    a=c[...,3]>0;H,W=a.shape;o=np.zeros((H+2,W+2,4),np.uint8);o[1:-1,1:-1]=c
    A=np.pad(a,1);ring=(~A)&(np.roll(A,1,0)|np.roll(A,-1,0)|np.roll(A,1,1)|np.roll(A,-1,1))
    o[ring]=OUTL;return o
at=np.asarray(Image.open('atlas4.png').convert('RGBA'))
rot=['i_sword','i_sword2','i_axe','i_dagger','i_mace','u_emberblade','u_gravecleaver','s_lamphook','i_dagger2']
for i,n in enumerate(rot):
    c=at[0:24,i*24:i*24+24];ys,xs=np.nonzero(c[...,3]);c=c[ys.min():ys.max()+1,xs.min():xs.max()+1]
    Image.fromarray(outline(c)).save('clean/%s_final.png'%n)
J=lambda f,**k:enc('clean/'+f,**k)
icons={'sword':J('i_sword2_final.png'),'axe':J('i_axe_final.png'),'dagger':J('i_dagger_final.png'),'mace':J('i_mace_final.png'),
 'jerkin':J('i_jerkin_own.png'),'mail':J('i_mail_own.png'),'plate':J('i_plate_own.png'),'tin':J('i_tin_own.png'),'brass':J('i_brass_own.png'),'crystal':J('i_crystal_own.png'),
 'emberblade':J('u_emberblade_final.png'),'gravecleaver':J('u_gravecleaver_final.png'),'wardenshroud':J('u_wardenshroud_own.png'),'cowardsmail':J('u_cowardsmail_own.png'),
 'marenslamp':J('u_marenslamp_own.png'),'gloamheart':J('u_gloamheart_own.png'),'lamphook':J('s_lamphook_final.png'),'lamplantern':J('s_lamplantern_own.png')}
lk={'cat':1.7,'gloam':1.5,'batling':1.25,'hound':1.1}
pets={k:J(k+'_own.png',lift_k=lk.get(k)) for k in ['moth','toad','pup','fox','beetle','batling','cat','golem','wisp','dfire','dice','dthunder','dwind','dwater','gloam','hound','phoenix']}
mon={'bat':J('bat_s44_v4.png'),'skel':J('skeleton_s33_v3.png',lift_k=1.2),'shade':J('shade_s22_v5.png',lift_k=1.6),
 'K':J('e_knight_pal.png'),'Z':J('e_mourner_pal.png',lift_k=1.4),'R':J('e_gnasher_own.png',lift_k=1.35)}
def js(d):return '{\n'+',\n'.join(' %s:%s'%(k,json.dumps(v,separators=(',',':'))) for k,v in d.items())+'}'
open('sf_assets.txt','w').write('const PET_ROWS='+js(pets)+';\n// SIGHTFORGE ITEMS\nconst ICON_ROWS='+js(icons)+';\n// SIGHTFORGE MONSTERS\nconst MON_ROWS='+js(mon)+';\n')
for k,v in list(pets.items())+list(icons.items())+list(mon.items()):print(k,len(v['r'][0]),'x',len(v['r']),len(v['p'].split(',')),'cols')
