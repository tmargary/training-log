"""Turns an exercise into a movement: poses, surface, gear, camera, and a list of anything that looks wrong."""
import sys;from pathlib import Path;sys.path.insert(0,str(Path(__file__).parent))
import numpy as np
from body import Body
import solve as so,exercises,library,more,human,shapes,touch,ground
from fine import normals
ROOT=Path(__file__).resolve().parent.parent;NO_HUMAN=bool(__import__('os').environ.get('NO_HUMAN'))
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
def landed(b,P,floor):
    """Puts the lowest part of the figure on the floor, or on a bench of that height: floor = height, (height, parts of the body), or a function of k for jumps."""
    h,k=floor if isinstance(floor,tuple) else (floor,None);T=so.times(len(P));k=slice(None) if k is None else b.part(*k)>.6;i=b.pid['root_ty'];e=b.zero.copy();e[i]=1;u=(b.pose(e)-b.pose(b.zero))[0,1];P=P.copy()
    for j,p in enumerate(P):p[i]+=((h(T[j]) if callable(h) else h)+.002-b.pose(p)[k,1].min())/u
    return P
def hung(b,P,place):
    """Moves the whole figure so that both hands stay at a bar: place = its height and depth. Making a movement smoother may have let them drift."""
    P=P.copy();g=so.Goals(b,*so.joints(b,P));c=g.fist()[0]
    for k,q in((1,'root_ty'),(2,'root_tz')):
        i=b.pid[q];e=b.zero.copy();e[i]=1;u=(b.pose(e)-b.pose(b.zero))[0,k];P[:,i]+=(place[k-1]-c[:,k])/u
    return P
ENDS=('l_foot','r_foot','l_ball','r_ball','l_lowleg','r_lowleg','l_lowarm','r_lowarm','l_wrist','r_wrist','l_middle1','r_middle1','l_middle3','r_middle3','l_uparm','c_neck','c_head','l_upleg','r_upleg')
def steps(b,P,round_):
    """How far the fastest joint moves from each pose to the next (mm)."""
    t=so.joints(b,P)[0][:,[b.id[q] for q in ENDS]];d=np.linalg.norm(t[1:]-t[:-1],axis=2).max(1)*10;return d
def limit(x,s):
    """The largest step that still looks like one movement; quick exercises may name their own."""
    return max(x.get('quick',62.),1.7*float(np.mean(s)) if x.get('cycle') else 0.)
def smooth(b,P,x):
    """Where a limb would jump to another position from one pose to the next, the poses around it share the way."""
    c=bool(x.get('cycle'));I=[i for q,i in b.pid.items() if not q.startswith('root_t') and i<P.shape[1]];P=P.copy();P[:,I]=np.unwrap(P[:,I],axis=0)
    if c and np.abs(P[-1]-P[0]).max()>1e-2:c=False
    Q=P[:-1] if c else P;top=limit(x,steps(b,P,c));m=len(P)-1;J=np.arange(m)[:,None]+np.arange(-5,6);J=J%m if c else np.clip(J,0,m-1);limb={}
    for q,i in b.pid.items():
        if i<P.shape[1]:limb.setdefault(q[:2]+('arm' if any(w in q for w in('arm','elbow','wrist','clav')) else 'leg') if q[:2] in('l_','r_') and any(w in q for w in('arm','elbow','wrist','clav','leg','knee','foot')) else 'trunk',[]).append(i)
    G=[(g,[i for i in g if i in I]) for g in limb.values()]
    def ease(Q,hot,g):
        w=np.zeros(len(Q));i=np.nonzero(hot)[0]
        for o in(-1,0,1,2):j=i+o;j=j%len(Q) if c else j[(j>0)&(j<len(Q)-1)];w[j]=.5
        q=Q[:,g];A=np.roll(q,1,0) if c else np.r_[q[:1],q[:-1]];Z=np.roll(q,-1,0) if c else np.r_[q[1:],q[-1:]];Q=Q.copy();Q[:,g]=q+w[:,None]*((A+Z)/2-q);return Q
    for _ in range(1500):
        F=np.r_[Q,Q[:1]] if c else Q;rest=True
        for g,a in G:
            turn=np.abs(np.diff(F[:,a],axis=0)).max(1);hot=(turn>.0029*top)|(turn>np.maximum(1.9*np.median(turn[J],axis=1),.09))
            if hot.any():rest=False;Q=ease(Q,hot,g)
        s=steps(b,np.r_[Q,Q[:1]] if c else Q,c);hot=s>1.35*top
        if hot.any():Q=ease(Q,hot,list(range(P.shape[1])));continue
        if rest:break
    return np.r_[Q,Q[:1]] if c else Q
def supported(b,name,P,x):
    """Whether the trunk rests against a pad: then it stays there."""
    V=b.pose(P[0]);now=at(b,P[0],V,x.get('one_sided',False));asked=set()
    def look(n):asked.add(n.split(':')[0]);return now(n[5:] if n.startswith('live:') else n)
    G=library.gear_of(name)(0.,look);t,_=so.joints(b,P[:1]);c=t[0,b.id['c_spine2']]/100
    return bool(asked&{'back','chest','under'}) or any(q[0] in('slab','box') and q[-1]=='pad' and np.linalg.norm(np.maximum(np.abs(np.array(q[1],float)-c)-np.array(q[2],float)[[0,1,2]]/2,0))<.22 for q in G)
CALM=__import__('json').loads(Path(__file__).with_name('calm.json').read_text()) if Path(__file__).with_name('calm.json').exists() else {}      # how much the body joins in where all of it would be too much
def movement(b,name,n=31):
    x=exercises.E[name];exercises.VIEW=x['view'];x=dict(x,human=x.get('human',1.)*CALM.get(name,1.));st=x.get('start');so.EXTRA=list(x.get('extra',()));P=so.path(b,x['fn'],n,x.get('ref'),x.get('lying',0.),x.get('sit',False),x.get('flat',False),x.get('one_sided',False),st(b) if callable(st) else st);P=smooth(b,P,x) if x.get('loose') and n>40 or x.get('cycle') and x.get('loose') else P;P=landed(b,P,x['floor']) if x.get('floor') is not None else P;P=landed(b,smooth(b,P,x),x['floor']) if x.get('loose') and n>40 and x.get('floor') is not None and not x.get('cycle') else P
    base=P
    if x.get('human',1.) and n>2 and not NO_HUMAN:P,ref=human.livelier(b,P,x,not supported(b,name,P,x));x=dict(x,ref=ref)
    elif n>40 and not x.get('loose') and not x.get('cycle') and not NO_HUMAN:P=human.settle(b,P)
    if x.get('hang'):P=hung(b,P,x['hang'])
    if x.get('on'):P=ground.lay(b,P,x['on'],held=bool(x.get('gear') not in(None,library.none) or hasattr(exercises,name.replace('-','_')+'_gear')));base=P
    V=[b.pose(p) for p in P];two=x.get('one_sided',False);first=at(b,P[0],V[0],two);fixed={}
    gear=[]
    for i,(p,v) in enumerate(zip(P,V)):
        now=at(b,p,v,two)
        def look(n):
            if n in('seat','under','back','knee') or n.startswith(('back:','chest:')):return fixed.setdefault(n,first(n))
            return now(n[5:] if n.startswith('live:') else n)
        gear.append(library.gear_of(name)(so.times(n)[i],look))
    return dict(name=name,x=x,P=P,V=np.array(V,'f4'),gear=gear,base=base)
def inside(V,o):
    """How deep each point lies inside a block or a tilted pad (negative = outside)."""
    p=V-np.array(o[1],float);h=np.array(o[2],float)/2
    if o[0]=='slab':c,s=np.cos(o[3]),np.sin(o[3]);p=np.c_[p[:,0],c*p[:,1]+s*p[:,2],-s*p[:,1]+c*p[:,2]]
    return -(np.abs(p)-h).max(1)
def check(b,m):
    """What the eye would complain about, measured."""
    out=[];lo=m['x'].get('loose');n=len(m['P']);t,q=so.joints(b,m['P']);g=so.Goals(b,t,q);x=m['x'];V=m['V']
    miss=[];t0,q0=so.joints(b,m.get('base',m['P']))      # places are compared before the body joins in, which may let a pull reach further
    for i in range(0,n,max(1,n//12)):      # places (as opposed to directions) are the goals with a weight of 15 or more
        G=so.Goals(b,t0[i:i+1],q0[i:i+1]);x['fn'](G,so.times(n)[i]);miss.append((max([float(np.linalg.norm(r_/w)) for r_,w in zip(G.res,G.w) if w>=15] or [0])*1000,so.times(n)[i]))
    if lo:miss=[(d*(1. if k in(0.,1.) or x.get('cycle') else 32/60),k) for d,k in miss]      # on the way the path may differ a little more
    if max(miss)[0]>x.get('near',110 if x.get('on') else 32 if lo else 20):out.append('hand, foot or hip misses its place by %.0f mm at %.0f%%'%(max(miss)[0],max(miss)[1]*100))
    for i in range(0,n,max(1,n//6)):
        k=so.times(n)[i];rr=x['ref'](k) if x.get('ref') else {};s_=sum(m['P'][i][b.pid['spine_bend'+j]]-rr.get('spine_bend'+j,0.) for j in '01')
        if abs(s_)>(.75 if lo else .35):out.append(f'back bent by {np.degrees(s_):.0f} degrees at {k:.0%}');break
    r=x['ref'] if x.get('ref') else (lambda k:{})
    for i in(0,n//2,n-1):
        k=so.times(n)[i];up=max((m['P'][i][b.pid[q+'clavicle_ry']]-r(k).get(q+'clavicle_ry',r(k).get('clavicle_ry',0.)) for q in('l_','r_')),key=abs)
        if abs(up)>(.42 if lo else .16):out.append(f'shoulders shrugged ({up:+.2f}) at {k:.0%}')
    if x.get('pedals'):
        off=max(float(np.hypot(*(t[i,b.id[q+'_ball'],1:]/100-[.045,0]-x['pedals'](so.times(n)[i],q)))) for i in range(0,n,2) for q in 'lr')*1000
        if off>30:out.append(f'a foot is {off:.0f} mm off its pedal')
    slip=max(np.linalg.norm(t[:,b.id[j]]-t0[:,b.id[j]],axis=1).max()*10 for j in('l_foot','r_foot') if np.ptp(t0[:,b.id[j]],axis=0).max()<3)if any(np.ptp(t0[:,b.id[j]],axis=0).max()<3 for j in('l_foot','r_foot')) else 0
    if slip>8:out.append(f'a standing foot slips by {slip:.0f} mm')
    c=g.fist()[0];step=np.linalg.norm(np.diff(V,axis=0),axis=2).max(1)*1000;j=np.abs(np.diff(step)).max() if n>2 else 0
    if step.max()>((1.75 if x.get('cycle') else 1.5)*limit(x,steps(b,m['P'],False)) if x.get('loose') else 75):out.append(f'jumps {step.max():.0f} mm between two poses')
    f0=V[0][b.faces];a0=np.linalg.norm(np.cross(f0[:,1]-f0[:,0],f0[:,2]-f0[:,0]),axis=1);R=b.pose(b.zero)[b.faces];ar=np.linalg.norm(np.cross(R[:,1]-R[:,0],R[:,2]-R[:,0]),axis=1);k=b.part('spine','clavicle')>.6;tri=k[b.faces].all(1)
    xx=so.unit(t[:,b.id['l_uparm']]-t[:,b.id['r_uparm']]) if x.get('one_sided') else np.tile([1.,0,0],(n,1));chest=[np.ptp(v[(b.part('spine')>.7)]@a) for v,a in zip(V,xx)];rest=np.ptp(b.pose(b.zero)[b.part('spine')>.7],axis=0)[0]
    if max(chest)>rest*(1.35 if lo else 1.15):out.append(f'trunk {max(chest)/rest*100-100:.0f}% wider than normal')
    body=b.part('spine','head','neck','root','upleg','lowleg','foot','jaw')>.6
    for i in range(0,n,max(1,n//6)):
        nv=normals(V[i],b.faces)
        for o in [z for q_ in m['gear'][i] for z in(shapes.segments(q_) if q_[0]=='pipe' else [q_])]:
            if o[0]!='rod' or o[4]=='cable' and False:continue
            p0,p1=np.array(o[1]),np.array(o[2]);d=p1-p0;L=np.linalg.norm(d)
            if o[4] in('pad','cable') and L<.065 and o[3]>.03:continue      # a strap goes around the leg
            u=d/L;w=V[i][body]-p0;s=w@u;ok=(s>0)&(s<L);dist=np.linalg.norm(w-s[:,None]*u,axis=1);deep=(o[3]-dist)[ok]
            if len(deep) and deep.max()>.014+(.012 if o[4]=='pad' else 0)+x.get('touch',0)/1000:out.append(f'{o[4]} is {deep.max()*1000:.0f} mm inside the body at {so.times(n)[i]:.0%}');break
        for o in m['gear'][i]:      # benches, seats, boxes and plates: soft ones give way a little
            if o[0] in('box','slab'):
                d=inside(V[i],o).max()
                if d>max(.024 if o[-1]!='pad' else .038,x.get('touch',0)/1000):out.append(f'{o[-1]} is {d*1000:.0f} mm inside the body at {so.times(n)[i]:.0%}');break
        low=V[i][:,1].min()
        if low<-.014:out.append(f'{-low*1000:.0f} mm below the floor at {so.times(n)[i]:.0%}')
        # forearms and hands inside the trunk
        from scipy.spatial import cKDTree
        tr=np.nonzero(b.part('spine','root','head','neck')>.7)[0];h=np.nonzero(b.part('lowarm','wrist')>.8)[0];dd,ii=cKDTree(V[i][tr]).query(V[i][h]);dp=((V[i][h]-V[i][tr[ii]])*nv[tr[ii]]).sum(1);bad=(dp<(-.028 if lo else -.012))&(dd<.08)
        if bad.sum()>5 and not x.get('hidden'):out.append(f'forearm or hand {-dp[bad].min()*1000:.0f} mm inside the trunk at {so.times(n)[i]:.0%}')
    j=[round(q*(n-1)) for q in np.linspace(0,1,13)];out+=[] if x.get('enters') else touch.clashes([m['gear'][i] for i in j],[so.times(n)[i] for i in j])      # equipment against equipment; enters: steps of a stair climber go into its housing
    return sorted(set(out))
