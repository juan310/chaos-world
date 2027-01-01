# edge direction at the impact for the clips as combat_clips.py makes them now
import sys; sys.argv=['x','sns','a','b']
from make1 import *
import json
b=build('Male.blend',sys.argv[1],cc.CUTS); h=b.ix['handslot.r']
for n in sorted(cc.CUTS):
    sp=b.spec.get(n)
    if not sp or 'impact' not in sp: print(n,'no impact / not in tables'); continue
    t0=sp['impact']; best=[]
    for t in (t0-.06,t0-.03,t0,t0+.03):
        f=lambda x:b.fk(b.at(n,max(0,x)))[h]
        A,B,M=f(t-.033),f(t+.033),f(t)
        tip=lambda W:W[:3,3]+W[:3,1]/np.linalg.norm(W[:3,1])*.8/b.sc
        v=tip(B)-tip(A); a=M[:3,:3]/np.linalg.norm(M[:3,:3],axis=0); d=a.T@v; l=np.hypot(d[0],d[2])
        best.append('%4.0f° %4.1f'%(np.degrees(np.arctan2(abs(d[0]),abs(d[2]))),np.linalg.norm(v)*b.sc/.066)+('+' if d[2]>0 else '-'))
    print('%-32s %s'%(n,'  '.join(best)))
