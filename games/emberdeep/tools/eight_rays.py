"""The Eight Rays. Original stereo score. Python 3.12, numpy, scipy and FFmpeg with libvorbis.
Run with no arguments to render all cues, or pass individual cue names. No samples.
The digits in each bar are diatonic degrees. 0 is the leading tone below 1,
8-9 are the octave and ninth, A-C extend that range. Dots leave breathing space.
"""
from pathlib import Path
from functools import lru_cache
import subprocess, sys, zlib
import numpy as np
from scipy import signal

RATE = 32000
OUT = Path(__file__).resolve().parents[1]/'godot/assets/score'
OUT.mkdir(exist_ok=True,parents=True)
# BPM, tonic, scale, ensemble, solo, harmony and two answering phrases
BOOK = {
'cinder': (72,62,'minor','air','harp','16453745','5.8A 9.85 64.3 2... 35.7 6.43 2.43 5...'),
'road': (91,62,'dorian','folk','pipe','14716345','135. 68.6 75.2 3... 568A 97.5 64.3 25..'),
'ride': (124,65,'major','gallop','reed','15643125','35.8 79.7 68.A 8.65 3532 1.58 9424 5...'),
'night': (58,59,'minor','air','glass','16415342','3... .58. A..9 8... .27. 6.53 4... 2..0'),
'storm': (94,60,'minor','shadow','horn','12164625','1..2 4.2. 53.. 6.53 4..8 6..5 42.4 5...'),
'sea': (95,62,'dorian','waltz','reed','17415347','158 7.5 468 5.. 297 5.3 46A 97.'),
'town': (100,65,'major','waltz','pipe','14516251','531 46. 572 3.. 68A 942 7.5 31.'),
'solmere': (108,60,'major','folk','reed','14362511','35.8 A8.6 759. 86.. 249. 75.2 31.5 8...'),
'bellwater': (102,62,'major','waltz','glass','16452351','5.8 A86 4.6 975 2.4 35. 79B 8..'),
'lumen': (76,61,'dorian','air','glass','14213741','1.35 6..8 9.4. 3... 75.A 97.. 684. 3.21'),
'court': (78,63,'major','royal','horn','15643145','85.3 2.57 6.8A B.86 57.5 3.21 468. 7...'),
'brook': (70,64,'major','air','harp','14251461','35.8 6..4 2.46 5... 853. 46.8 A.65 3...'),
'flags': (145,62,'major','gallop','pipe','16452541','5538 A865 4648 9795 24.6 5752 4864 358.'),
'deep': (63,57,'phrygian','shadow','glass','12146121','1... ..21 5.3. 4... ..65 3... 24.2 1...'),
'crypt': (67,60,'minor','shadow','choir','16421561','5... 68.. 4.3. 2... 1.35 .27. 68.. 5...'),
'battle': (139,62,'minor','war','reed','16145345','1353 68.6 A85. 4648 7579 A53. 4686 7.52'),
'lord': (126,60,'minor','march','horn','11643525','1.58 A985 6.86 4..3 575A 9.75 42.4 5...'),
'web': (146,59,'phrygian','web','glass','12416521','582. 6424 8.46 35.. 63.6 759. 424. 15.3'),
'vow': (114,62,'minor','march','reed','16374521','58.5 6.43 5.7A 97.. 46.8 7.52 424. 3..1'),
'wing': (135,58,'dorian','war','horn','14567145','8..5 68.A 9.75 6... 27.9 8.A5 46.8 9.75'),
'heart': (104,61,'phrygian','march','choir','12161521','8.53 2... 1.58 A..9 83.. 57.5 42.0 1...'),
'wrath': (159,62,'minor','war','horn','16124751','8535 6864 1358 9.42 4648 7297 5.27 85.3'),
'siege': (129,59,'minor','march','horn','14165421','1515 4.68 5351 6..8 9752 4.86 242. 153.'),
'fall': (64,62,'minor','shadow','choir','16342151','5.8A 9... 753. 4... 2.42 3.15 2..0 1...'),
'ash': (66,65,'minor','air','reed','14635121','3.25 4..6 86.5 3... 5.72 1.3. 42.. 1...'),
'dawn': (87,62,'major','royal','pipe','16453141','5.8A B.A8 6.48 97.. 35.7 8.53 4.26 8...'),
'crown': (83,60,'minor','royal','horn','14561351','8.53 4.68 97.5 6... 1.35 7.5A 97.5 8...'),
'flames': (88,65,'major','waltz','harp','14652341','135 6.4 8A8 75. 2.4 357 6.4 31.'),
'win': (112,62,'major','fanfare','horn','1451','1358 6.48 79.B A...'),
'lost': (64,62,'minor','fanfare','glass','1641','85.. 63.. 4.2. 1...'),
}
SCALE={'major':[0,2,4,5,7,9,11],'minor':[0,2,3,5,7,8,10],'dorian':[0,2,3,5,7,9,10],'phrygian':[0,1,3,5,7,8,10]}
@lru_cache(512)
def voice(v,n,d):
    rng=np.random.default_rng(13*n+33)
    t=np.arange(int(d*RATE))/RATE
    f=440*2**((n-69)/12)
    w=2*np.pi*f*t
    noise=rng.normal(size=len(t))
    a,r=.02,.12
    if v in ('drum','snare','tick'):
        if v=='drum':
            x=np.sin(2*np.pi*(59*t+2.6*(1-np.exp(-t*35))))*np.exp(-7*t)
            x+=.35*np.sin(743*t)*np.exp(-13*t)+.23*noise*np.exp(-120*t)
        else:
            x=signal.lfilter([1,-.92],[1],noise)*np.exp(-t*(19 if v=='snare' else 51))
            if v=='snare': x+=.86*np.sin(1180*t)*np.exp(-t*22)
        a,r=.001,.04
    elif v in ('harp','glass','pick'):
        x=np.zeros_like(t)
        for i,ratio in enumerate(([1,2,2.995,4.01,5,6.03] if v!='glass' else [1,2,2.76,4.08,5.4,6.71])):
            x+=np.sin(w*ratio)*np.exp(-t*(1+i*.44)*(4.9 if v=='pick' else 1.7 if v=='harp' else 1.12))/(1+i*1.48)
        x+=.065*noise*np.exp(-t*72)
        a=.003
    else:
        w+=.003*f*np.sin(31*t)*(1-np.exp(-4*t))*.32
        spec={'horn':[1,.59,.39,.24,.14,.08,.04],'choir':[1,.22,.15,.4,.21,.11],'pad':[1,.4,.22,.14,.1,.04],'reed':[1,.15,.4,.1,.14,.04],'pipe':[1,.26,.11,.035],'bass':[1,.62,.32,.13]}[v]
        x=np.zeros_like(t)
        for i,h in enumerate(spec,1):
            if f*i>11000: break
            phase=w*i
            x+=h*(np.sin(phase)+.38*np.sin(phase*1.003+.69)+.33*np.sin(phase*.996-.3))/(1+.24*(i-1)*np.exp(-t*9))
        if v in ('pipe','reed'): x+=.16*signal.lfilter([.18],[1,-.82],noise)
        a,r={'pad':(.36,.45),'choir':(.18,.32),'horn':(.066,.17),'bass':(.01,.075)}.get(v,(.04,.14))
        x*=.93+.07*np.sin(26*t)
    env=np.minimum(1,t/min(a,d*.29))*np.minimum(1,(d-t)/min(r,d*.39))
    return (x*env).astype('f')

def render(name):
    bpm,key,mode,style,lead,chords,top=BOOK[name]
    rng=np.random.default_rng(zlib.crc32(name.encode()))
    beat=60/bpm
    bars=top.split()
    count=len(bars[0])
    once=style=='fanfare'
    fast=style in ('gallop','web','war','march')
    beats=len(bars)*count*(1 if once else 3)
    length=round(RATE*(beat*beats+(2.4 if once else 0)))
    mix=np.zeros((length,2))
    def note(v,q,deg,octave,d,g,pan=0):
        n=key+12*(octave+(deg-1)//7)+SCALE[mode][(deg-1)%7]
        i=int(RATE*(q*beat+rng.uniform(0,.011)))
        x=voice(v,n,round(d,3))
        y=x[:,None]*np.array([1-pan,1+pan])**.5*g*rng.uniform(.9,1.05)
        part=min(len(y),length-i)
        mix[i:i+part]+=y[:part]
        if part<len(y) and not once: mix[:len(y)-part]+=y[part:]
    for bar in range(beats//count):
        j=bar%len(bars)
        section=bar//len(bars)
        at=bar*count
        root=int(chords[j])
        if section==1 and j in (0,2,6):
            root=(root+4)%7+1  # relative triad
        def play(v,b,k,o,d,g,p=0): note(v,at+b,k,o,d,g,p)
        for h,deg in enumerate([root,root+2,root+4]):
            play('pad',0,deg,-1 if deg>5 else 0,count*beat+.37,.123 if fast else .17,[-.58,.51,-.14][h])
        if section==2 or style in ('royal','march'):
            play('choir',0,root,-1,count*beat+.12,.095,.24)
        play('bass',0,root,-2,(.79 if fast else count-.16)*beat,.36)
        if fast or style in ('waltz','folk','royal'):
            play('bass',count-2 if count==4 else 2,root+4,-2,.73*beat,.22)
        if fast:
            for k in range(8):
                deg=root+[0,0,4,2,0,4,0,2][k]
                play('pick',k*.5,deg,-1,.39,.39 if k%2==0 else .24,-.28)
                if k%2 or section!=0: play('tick',k*.5,1,0,.16,.048,.44)
            for b in {'war':[0,.75,2,2.5],'web':[0,1.5,2.5],'march':[0,2,3.5],'gallop':[0,1.5,2]}[style]:
                play('drum',b,1,0,.57,.69)
            for b in ([1,3] if style!='web' else [1.75,3.25]):
                play('snare',b,1,0,.31,.18,-.24)
            if j in (3,7):
                for b in (3.25,3.5,3.75): play('snare',b,1,0,.2,.11)
            if section!=1:
                for b in (0,1.5,3): play('horn',b,root,-1,.46*beat,.26,.39)
        elif style=='shadow':
            if j%2==0: play('drum',0,1,0,.64,.43)
            play('pick',2.5,root+4,-1,.83,.29,-.4)
            if section: play('pick',3,root+2,-1,.8,.24,.6)
        else:
            pat=[0,4,7,2,4,7,2,4] if section!=1 else [7,4,2,0,4,7,9,7]
            for k in range(count*2):
                if style=='air' and k%3!=0: continue
                if style=='waltz' and k in (1,5): continue
                play('harp',k*.5,root+pat[k],-1,1.6,.32 if k%2==0 else .19,(-.48 if k%2 else .37))
            if style in ('royal','folk','waltz') and section!=1:
                play('drum',0,1,0,.5,.29)
                for b in range(1,count): play('tick',b,1,0,.17,.052,-.38)
        # Alternate an eight-bar solo with a lower answer. Return with a descant.
        line=bars[j]
        if section==1 and j<7:
            line=''.join('0123456789AB'[root+x] if x>=0 else '.' for x in ([4,-1,2,0][:count] if j%2==0 else [0,2,-1,4][:count]))
        for k,char in enumerate(line):
            if char=='.': continue
            deg=int(char,16)
            hold=next((z for z in range(k+1,count) if line[z]!='.'),count)-k
            v=lead if section!=1 else ('horn' if fast else 'harp' if lead!='harp' else 'pipe')
            dur=2.6 if v in ('harp','glass') else beat*(hold-.04)+.07
            play(v,k,deg,-1 if v in ('horn','choir') and not once else 0,dur,.51 if v in ('harp','glass','pipe') else .38,-.08)
        if section==2 and j%2==0:
            for k,n in enumerate([4,7,9]): play('glass',.5+k,root+n,0,1.9,.155,.57)
    # Parallel stereo room tails, wrapped across the loop boundary
    for ch in range(2):
        t=np.arange(int(RATE*1.96))/RATE
        ir=signal.lfilter([.35],[1,-.65],rng.normal(size=len(t)))*np.exp(-3.6*t)
        ir[:int(RATE*.026)]=0
        wet=signal.oaconvolve(mix[:,1-ch],ir/np.linalg.norm(ir))
        mix[:,ch]+=.28*wet[:length]
        if not once: mix[:len(wet)-length,ch]+=.28*wet[length:]
    if once: mix[-RATE:]*=np.linspace(1,0,RATE)[:,None]
    mix=.89*np.tanh(mix*(.224/np.mean(mix**2)**.5))
    subprocess.run(['ffmpeg','-loglevel','error','-y','-f','f32le','-ar',str(RATE),'-ac','2','-i','pipe:0','-c:a','libvorbis','-q:a','4',str(OUT/(name+'.ogg'))],input=mix.astype('<f4').tobytes(),check=True)
    print(name,round(length/RATE,2),flush=True)
if __name__=='__main__':
    for cue in sys.argv[1:] or BOOK: render(cue)
