"""Turns an exercise into a movement: poses, surface, gear, camera, and a list of anything that looks wrong."""
import sys;from pathlib import Path;sys.path.insert(0,str(Path(__file__).parent))
import numpy as np
from body import Body
import solve as so,exercises,library
from fine import normals
ROOT=Path(__file__).resolve().parent.parent
def figure():
    b=Body(shape=np.load(ROOT/'shape.npy'));p=b.zero
    for q in 'lr':
        # fingers closed around a 30 mm handle: fitted once so that every finger touches it
        for g,c in(('index',(.89,1.55,.43)),('middle',(.87,1.54,.50)),('ring',(.66,1.47,.51)),('pinky',(.16,1.36,.48))):
            for j,a in enumerate(c,1):n=b.pid[f'{q}_{g}{j}_rz'];p[n]=np.clip(a,b.lo[n],b.hi[n])
        for n,a in(('thumb0_ry',.28),('thumb0_rz',-.05),('thumb1_rz',.28),('thumb2_rz',.85),('thumb3_rz',1.05)):n=b.pid[f'{q}_{n}'];p[n]=np.clip(a,b.lo[n],b.hi[n])
    b.fingers=[i for i,n in enumerate(b.params[:204]) if n[:2] in('l_','r_') and any(f in n for f in('index','middle','ring','pinky','thumb'))and 'scale' not in n]
    W=np.zeros((len(b.rest),127));np.add.at(W,(np.arange(len(W))[:,None],b.si),b.sw);b.part=lambda *k:W[:,[i for i,x in enumerate(b.names) if any(s in x for s in k)]].sum(1);return b
def at(b,p,V,two=False):
    t,q=so.joints(b,p[None]);g=so.Goals(b,t,q);N=np.array([1,1,-1])
    def get(n):
        if n.startswith('fist_'):
            c,a,f=(g if n[-1]=='l' or not two else g.r).fist();m=np.array([1,1,1]) if n[-1]=='l' else np.array([-1,1,1]);return c[0]*m,a[0]*m
        if n=='seat':k=(b.part('upleg','root')>.7)&(np.abs(V[:,0])<.2)&(V[:,2]<.14);return float(V[k,1].min())+.012
        if n=='under':k=b.part('spine')>.8;return float(V[k,1].min())+.006
        if n=='back':k=b.part('spine')>.8;return float(V[k,2].min())+.01
        if n=='knee':k=(b.part('upleg')>.6)&(np.abs(V[:,2]-.33)<.03);return float(V[k,1].max())
        if n.startswith(('back:','chest:')):
            # a pad that lies against the back or the chest, from lo to hi metres above the hip: 'back:lo:hi:width'
            which,lo,hi,w=n.split(':');lo,hi,w=float(lo),float(hi),float(w);u,f=(z[0] for z in g.body());h=(g.P('l_upleg')+g.P('r_upleg'))[0]/2;s=(V-h)@u;k=(b.part('spine','clavicle','neck','root')>.6)&(s>lo)&(s<hi)&(np.abs(V[:,0])<w/2+.02);d=(V[k]-h)@f;d=d.min()-.030 if which=='back' else d.max()+.032;c=h+u*(lo+hi)/2+f*d
            return('slab',(0,float(c[1]),float(c[2])),(w,hi-lo,.07),-float(np.arctan2(-u[2],u[1])),'pad')
        return g.P(n)[0]
    return get
def movement(b,name,n=31):
    x=exercises.E[name];P=so.path(b,x['fn'],n,x.get('ref'),x.get('lying',0.),x.get('sit',False),x.get('flat',False),x.get('one_sided',False),x.get('start'));V=[b.pose(p) for p in P];two=x.get('one_sided',False);first=at(b,P[0],V[0],two);fixed={}
    gear=[]
    for i,(p,v) in enumerate(zip(P,V)):
        now=at(b,p,v,two)
        def look(n):
            if n in('seat','under','back','knee') or n.startswith(('back:','chest:')):return fixed.setdefault(n,first(n))
            return now(n[5:] if n.startswith('live:') else n)
        gear.append(library.gear_of(name)(so.times(n)[i],look))
    return dict(name=name,x=x,P=P,V=np.array(V,'f4'),gear=gear)
def check(b,m):
    """What the eye would complain about, measured."""
    out=[];n=len(m['P']);t,q=so.joints(b,m['P']);g=so.Goals(b,t,q);x=m['x'];V=m['V']
    miss=[]
    for i in range(0,n,max(1,n//12)):      # places (as opposed to directions) are the goals with a weight of 15 or more
        G=so.Goals(b,t[i:i+1],q[i:i+1]);x['fn'](G,so.times(n)[i]);miss.append((max([float(np.linalg.norm(r_/w)) for r_,w in zip(G.res,G.w) if w>=15] or [0])*1000,so.times(n)[i]))
    if max(miss)[0]>20:out.append('hand, foot or hip misses its place by %.0f mm at %.0f%%'%(max(miss)[0],max(miss)[1]*100))
    for i in range(0,n,max(1,n//6)):
        k=so.times(n)[i];rr=x['ref'](k) if x.get('ref') else {};s_=sum(m['P'][i][b.pid['spine_bend'+j]]-rr.get('spine_bend'+j,0.) for j in '01')
        if abs(s_)>.35:out.append(f'back bent by {np.degrees(s_):.0f} degrees at {k:.0%}');break
    r=x['ref'] if x.get('ref') else (lambda k:{})
    for i in(0,n//2,n-1):
        k=so.times(n)[i];up=max((m['P'][i][b.pid[q+'clavicle_ry']]-r(k).get(q+'clavicle_ry',r(k).get('clavicle_ry',0.)) for q in('l_','r_')),key=abs)
        if abs(up)>.16:out.append(f'shoulders shrugged ({up:+.2f}) at {k:.0%}')
    c=g.fist()[0];step=np.linalg.norm(np.diff(V,axis=0),axis=2).max(1)*1000;j=np.abs(np.diff(step)).max() if n>2 else 0
    if step.max()>75:out.append(f'jumps {step.max():.0f} mm between two poses')
    f0=V[0][b.faces];a0=np.linalg.norm(np.cross(f0[:,1]-f0[:,0],f0[:,2]-f0[:,0]),axis=1);R=b.pose(b.zero)[b.faces];ar=np.linalg.norm(np.cross(R[:,1]-R[:,0],R[:,2]-R[:,0]),axis=1);k=b.part('spine','clavicle')>.6;tri=k[b.faces].all(1)
    chest=[np.ptp(v[(b.part('spine')>.7)],axis=0)[0] for v in V];rest=np.ptp(b.pose(b.zero)[b.part('spine')>.7],axis=0)[0]
    if max(chest)>rest*1.15:out.append(f'trunk {max(chest)/rest*100-100:.0f}% wider than normal')
    body=b.part('spine','head','neck','root','upleg','lowleg','foot','jaw')>.6
    for i in range(0,n,max(1,n//6)):
        nv=normals(V[i],b.faces)
        for o in m['gear'][i]:
            if o[0]!='rod' or o[4]=='cable' and False:continue
            p0,p1=np.array(o[1]),np.array(o[2]);d=p1-p0;L=np.linalg.norm(d)
            if o[4]=='pad' and L<.065:continue      # a strap goes around the leg
            u=d/L;w=V[i][body]-p0;s=w@u;ok=(s>0)&(s<L);dist=np.linalg.norm(w-s[:,None]*u,axis=1);deep=(o[3]-dist)[ok]
            if len(deep) and deep.max()>.012+(.012 if o[4]=='pad' else 0):out.append(f'{o[4]} is {deep.max()*1000:.0f} mm inside the body at {so.times(n)[i]:.0%}');break
        low=V[i][:,1].min()
        if low<-.012:out.append(f'{-low*1000:.0f} mm below the floor at {so.times(n)[i]:.0%}')
        # forearms and hands inside the trunk
        from scipy.spatial import cKDTree
        tr=np.nonzero(b.part('spine','root','head','neck')>.7)[0];h=np.nonzero(b.part('lowarm','wrist')>.8)[0];dd,ii=cKDTree(V[i][tr]).query(V[i][h]);dp=((V[i][h]-V[i][tr[ii]])*nv[tr[ii]]).sum(1);bad=(dp<-.012)&(dd<.08)
        if bad.sum()>5:out.append(f'forearm or hand {-dp[bad].min()*1000:.0f} mm inside the trunk at {so.times(n)[i]:.0%}')
    return sorted(set(out))
