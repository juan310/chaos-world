import json,os,subprocess,sys
from PIL import Image,ImageDraw,ImageFont
d,out=sys.argv[1],sys.argv[2]; N={'slash_1':'Rising cut','slash_2':'Cross cut','chop_3':'Overhead finisher','lunge':'Lunge','heavy_chop':'Heavy chop','spin':'Leaping spin','leaping_slash':'Leap slash','rush_1':'Rush 1','rush_2':'Rush 2','rush_3':'Rush 3 (spin)','shield_crash':'Shield crash','rising_slash':'Heavy rising cut','shield_bash':'Shield bash'}
F=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',26); os.makedirs(d+'/c',exist_ok=True); k=0; pick=[]
for q in sorted(x for x in os.listdir(d) if x.startswith('follow_') and not x.endswith('.json')):
    tags=json.load(open(d+'/'+q+'.json')); fs=sorted(os.listdir(d+'/'+q))
    for rep in (1,2):
        for i,f in enumerate(fs):
            im=Image.open(d+'/'+q+'/'+f); g=ImageDraw.Draw(im); g.text((14,10),N.get(tags[i],''),font=F,fill=(255,235,150))
            if rep==2: g.text((im.size[0]-130,10),'half speed',font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',18),fill=(235,235,235))
            for _ in range(rep): im.save('%s/c/%05d.jpg'%(d,k),quality=92); k+=1
            if rep==1 and i%9==4: pick.append(im.copy().resize((200,163)))
subprocess.run(['ffmpeg','-y','-loglevel','error','-framerate','30','-i',d+'/c/%05d.jpg','-c:v','libx264','-pix_fmt','yuv420p','-crf','20','-movflags','+faststart',out],check=True)
W=Image.new('RGB',(2000,163*-(-len(pick)//10)))
for j,p in enumerate(pick): W.paste(p,(j%10*200,j//10*163))
W.save(d+'/strip.jpg',quality=88); print(k/30,'s')
