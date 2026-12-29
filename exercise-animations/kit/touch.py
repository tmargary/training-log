"""Equipment against equipment: finds bars that go through pads, plates that sink into posts, cables inside a frame and steel that changes its length.

Every part is taken apart into round bars and blocks. Parts that belong together may touch: a lever and its hub, a carriage and the rail it runs on, a post under its seat."""
import numpy as np
import shapes
def parts(gear,count):
    """count keeps the number of points on every part the same in all poses."""
    o=[]
    for i,q in enumerate(gear):
        for z,s in enumerate(shapes.segments(q) if q[0]=='pipe' else [q]):
            if s[0]=='rod':
                a,c=np.array(s[1],float),np.array(s[2],float);d=c-a;L=np.linalg.norm(d)
                if L<1e-6:continue
                d=d/L;u=np.cross(d,[0,1,0] if abs(d[1])<.9 else [1,0,0]);u/=np.linalg.norm(u);v=np.cross(d,u);r=float(s[3]);w=a+np.linspace(0,1,count.setdefault((i,z),max(9,int(L/.02))))[:,None]*(c-a);X=[w]
                if r>.03:X+=[w+r*.9*(np.cos(t)*u+np.sin(t)*v) for t in np.arange(0,2*np.pi,np.pi/8)]
                o.append(dict(i=i,kind='rod',of=s[-1],R=np.array([u,v,d]),c=(a+c)/2,r=r,half=L/2,X=np.concatenate(X),size=np.hypot(r,L/2)))
            else:
                h=np.array(s[2],float)/2;R=np.eye(3);m=np.array(s[1],float)
                if s[0]=='slab':c,n=np.cos(s[3]),np.sin(s[3]);R=np.array([[1,0,0],[0,c,n],[0,-n,c]])
                X=np.stack(np.meshgrid(*[np.linspace(-1,1,w) for w in count.setdefault((i,z),[max(3,min(15,int(x/.02))) for x in h])],indexing='ij'),-1).reshape(-1,3)*h*.96
                o.append(dict(i=i,kind='box',of=s[-1],R=R,c=m,h=h,X=m+X@R,size=np.linalg.norm(h)))
    return o
def depth(X,o):
    q=(X-o['c'])@o['R'].T
    return np.minimum(o['r']-np.hypot(q[:,0],q[:,1]),o['half']-np.abs(q[:,2])) if o['kind']=='rod' else -(np.abs(q)-o['h']).max(1)
def on_rail(a,o):
    """A carriage around the rail that leads it."""
    if a['kind']!='rod' or o['kind']!='rod':return False
    return all(np.linalg.norm(np.cross(a['c']+a['R'][2]*a['half']*z-o['c'],o['R'][2]))<.03 for z in(-1,1))
def pierces(a,o):
    """How far from its edge a bar goes through a block, pad or weight plate; 0 if it does not, or if it is the axle."""
    if a['kind']!='rod' or o['kind']=='rod' and (o['r']<.07 or o['half']>.06):return 0
    d=a['R'][2]*a['half'];p,q=((a['c']+z*d-o['c'])@o['R'].T for z in(-1,1))
    if o['kind']=='box':j=int(np.argmin(o['h']));H=o['h'][j]
    else:j=2;H=o['half']
    if not(p[j]*q[j]<0 and min(abs(p[j]),abs(q[j]))>H+.02):return 0
    x=p+(q-p)*(p[j]/(p[j]-q[j]))
    if o['kind']=='box':e=min(o['h'][i]-abs(x[i]) for i in range(3) if i!=j)
    else:
        e=np.hypot(x[0],x[1]);e=0 if e<.03 else o['r']-e
    return e if e>.012 else 0
WORD=dict(steel='a steel bar',frame='the frame',pad='a pad',plate='a weight plate',iron='a weight or hub',grip='a grip',cover='a cover',cable='a cable')
def clashes(gears,times):
    """gears = the equipment at some moments of the movement. Gives sentences, worst first."""
    if not gears or not gears[0]:return[]
    if len({len(g) for g in gears})>1:return[]      # steps that come and go
    n={};G=[parts(g,n) for g in gears]
    if len({len(g) for g in G})>1:return[]
    move=[np.linalg.norm(np.ptp(np.stack([g[i]['X'] for g in G]),axis=0),axis=1) for i in range(len(G[0]))];still=[m.max()<.012 for m in move];found={}
    def say(what,a,o,v,k):
        key=(what,a['of'],o['of'])
        if v>found.get(key,(0,))[0]:found[key]=(v,k)
    for k,g in zip(times,G):
        for i,a in enumerate(g):
            for j,o in enumerate(g):
                if a['i']==o['i'] or np.linalg.norm(a['c']-o['c'])>a['size']+o['size']+.02 or o['of']=='cable' or a['of']=='cable' and o['of']=='pad' and o['kind']=='rod' and o['half']<.03:continue      # (the last: a band around the thighs)
                if a['of']=='cable':
                    s=np.linalg.norm(a['X']-a['X'][0],axis=1);d=depth(a['X'],o)[(s>.09)&(s<s.max()-.09)]
                    if d.size and d.max()>.004:say('runs inside',a,o,d.max(),k)
                    continue
                if not still[i] and still[j] and not(o['kind']=='rod' and o['of']=='iron' and o['r']<.08) and {a['of'],o['of']} not in({'steel'},{'steel','iron'}) and not(o['of']=='steel' and on_rail(a,o)):
                    d=depth(a['X'],o);m=(d>.012)&(move[i]>.04)
                    if o['of']=='steel' and m.any():
                        for q,c in enumerate(g):      # what ends inside its own carriage
                            if not still[q] and on_rail(c,o):m&=depth(a['X'],c)<0
                    if m.any():say('moves into',a,o,d[m].max(),k)
                e=pierces(a,o)
                if e and not(a['of']=='steel' and o['of']=='iron'):say('goes through',a,o,e,k)
    out=[(v,f'{WORD.get(a,a)} {what} {WORD.get(o,o)} by {v*1000:.0f} mm at {k:.0%}') for (what,a,o),(v,k) in found.items()]
    for i,q in enumerate(gears[0]):      # steel does not stretch
        if q[-1] in('cable','pad') or q[0] not in('rod','pipe'):continue
        L=[np.linalg.norm(np.diff(np.array(g[i][1] if q[0]=='pipe' else [g[i][1],g[i][2]],float),axis=0),axis=1).sum() for g in gears]
        if max(L)-min(L)>.02:out.append((max(L)-min(L),f'{WORD.get(q[-1],q[-1])} grows from {min(L)*100:.0f} to {max(L)*100:.0f} cm'))
    return list(dict.fromkeys(s for _,s in sorted(out,reverse=True)))[:3]
