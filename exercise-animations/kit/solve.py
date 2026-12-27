"""An exercise says where things should be (Goals). This finds the joint settings, always inside human joint limits.
Written for the left side; the right side mirrors it."""
import numpy as np
from body import qmul,qrot,euler
unit=lambda v:v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9);arr=lambda *a:np.array(a,float)
MID='root_ty root_tz root_rx spine_bend0 spine_bend1 neck_bend head_bend'.split()
SIDE='clavicle_ry clavicle_rz uparm_twist uparm_ry uparm_rz elbow_bend lowarm_twist wrist_ry wrist_rz upleg_twist upleg_ry upleg_rz knee_bend foot_bend foot_lean0'.split()
class Goals:
    def __init__(s,b,t,q):s.b,s.t,s.q,s.r,s.w=b,t,q,[],[]
    def P(s,n):return s.t[...,s.b.id[n],:]/100
    def add(s,d,w):
        s.r.append(np.asarray(d,float)*w);s.w.append(w)
    def hips(s,y,z,w=25):s.add((s.P('l_upleg')-[0,y,z])[...,1:],w)
    def trunk(s,back,w=14):s.add((unit(s.P('c_neck')-(s.P('l_upleg')+s.P('r_upleg'))/2)-[0,np.cos(back),-np.sin(back)])[...,1:],w)
    def head(s,back,w=2.5):s.add((unit(s.P('c_head_null')-s.P('c_neck'))-[0,np.cos(back),-np.sin(back)])[...,1:],w)
    def foot(s,x,z,y=0.,turn=.2,pitch=0.,w=25):
        """Flat foot; turn = toes out, pitch = toes up."""
        c,n=np.cos(pitch),np.sin(pitch);a=arr(x,y+.074,z);d=.147*arr(np.sin(turn)*c,-.36*c+.93*n,np.cos(turn)*c*.93+.36*n);s.add(s.P('l_foot')-a,w);s.add(s.P('l_ball')-(a+d),w)
    def knee(s,out=.15,w=1.):
        h,k,f=s.P('l_upleg'),s.P('l_lowleg'),s.P('l_foot');s.add((k-(h+f)/2)[...,:1]-out*np.linalg.norm(k-(h+f)/2,axis=-1,keepdims=True)-0*k[...,:1],w)
    def kneex(s,x,w=10.):s.add(s.P('l_lowleg')[...,:1]-x,w)
    def thigh(s,*to,w=10.):s.add(unit(s.P('l_lowleg')-s.P('l_upleg'))-unit(arr(*to)),w)
    def shin(s,*to,w=10.):s.add(unit(s.P('l_foot')-s.P('l_lowleg'))-unit(arr(*to)),w)
    def toes(s,*to,w=5.):s.add(unit(s.P('l_ball')-s.P('l_foot'))-unit(arr(*to)),w)
    def body(s):
        """Directions of the trunk: up along the spine, and out of the chest."""
        u=unit(s.P('c_neck')-(s.P('l_upleg')+s.P('r_upleg'))/2);return u,np.cross(np.array([1.,0,0]),u)
    def fistat(s,p,w=30):s.add(s.fist()[0]-p,w)
    def palm(s,x,z,y=.03,w=30):
        """Open hand flat on the floor."""
        a=s.P('l_wrist');m=s.P('l_middle1');s.add(a-arr(x,y+.025,z),w);s.add(unit(m-a)-unit(arr(-.05,-.12,1)),5);t=unit(s.P('l_index1')-s.P('l_pinky1'));s.add(t-arr(-1,0,0),3)
    def fist(s):
        w,m,i,k=(s.P('l_'+n) for n in('wrist','middle1','index1','pinky1'));f=unit(m-w);a=i-k;a=unit(a-f*(a*f).sum(-1,keepdims=True));return w+.88*(m-w)+np.cross(f,a)*.034,a,f
    def hand(s,x,y,z,thumb=(-1,0,0),w=40,turn=5,straight=1.6):
        c,a,f=s.fist();s.add(c-arr(x,y,z),w);s.add(a-unit(arr(*thumb)),turn);s.add(f-unit(s.P('l_wrist')-s.P('l_lowarm')),straight)
    def upperarm(s,*to,w=8.):s.add(unit(s.P('l_lowarm')-s.P('l_uparm'))-unit(arr(*to)),w)
    def forearm(s,*to,w=8.):s.add(unit(s.P('l_wrist')-s.P('l_lowarm'))-unit(arr(*to)),w)
    def thumb(s,*to,w=4.,straight=1.6):c,a,f=s.fist();s.add(a-unit(arr(*to)),w);s.add(f-unit(s.P('l_wrist')-s.P('l_lowarm')),straight)
    def handx(s,x,w=25):s.add(s.fist()[0][...,:1]-x,w)
    def elbow(s,*to,w=2.):
        """Which way the elbow points, seen from the line between shoulder and hand."""
        a,e,h=s.P('l_uparm'),s.P('l_lowarm'),s.P('l_wrist');u=unit(h-a);d=e-a;d=d-u*(d*u).sum(-1,keepdims=True);s.add(d-unit(arr(*to))*np.linalg.norm(d,axis=-1,keepdims=True),w*5)
def joints(b,p):
    """Body.joints for many settings at once."""
    j=(p@b.T.T).reshape(len(p),-1,7);t=j[...,:3]+b.off;q=qmul(np.broadcast_to(b.pre,j.shape[:2]+(4,)),euler(j[...,3:6]))
    for l in b.levels[1:]:
        a=b.par[l];t[:,l]=t[:,a]+qrot(q[:,a],t[:,l]);q[:,l]=qmul(q[:,a],q[:,l])
    return t,q
def solve(b,goals,start,ref=None,steps=40,cost=False):
    ref=ref or {};I=[b.pid[n] for n in MID];L=[b.pid['l_'+n] for n in SIDE];R=[b.pid['r_'+n] for n in SIDE];lo=np.r_[b.lo[I],b.lo[L]];hi=np.r_[b.hi[I],b.hi[L]];n=len(lo);names=MID+SIDE
    keep=np.array([.02 if 'root' in x else .5*6 if 'spine' in x else .9 if 'neck' in x or 'head' in x else 3. if 'clav' in x else .35 if x in('foot_lean0','wrist_ry') else .12 for x in names]);want=np.array([ref.get(x,0.) for x in names])
    def full(x):p=np.repeat(start[None],len(x),0);p[:,I]=x[:,:len(I)];p[:,L]=x[:,len(I):];p[:,R]=x[:,len(I):];return p
    def res(x):
        t,q=joints(b,full(x));g=Goals(b,t,q);goals(g);return np.concatenate([r.reshape(len(x),-1) for r in g.r]+[(x-want)*keep],1)
    x=np.clip(np.r_[start[I],start[L]],lo,hi);mu=1e-2;e=1e-4;r=res(x[None])[0]
    for _ in range(steps):
        J=((res(x+np.eye(n)*e)-r)/e).T;free=~(((x<=lo+1e-9)&(J.T@r>0))|((x>=hi-1e-9)&(J.T@r<0)));Jf=J[:,free];H=Jf.T@Jf;ok=False
        for _ in range(6):
            d=np.zeros(n);d[free]=-np.linalg.solve(H+mu*np.diag(np.diag(H)+1e-3),Jf.T@r);y=np.clip(x+np.clip(d,-.6,.6),lo,hi);ry=res(y[None])[0]
            if ry@ry<r@r:ok=True;break
            mu*=5
        if not ok:break
        gain=(r@r-ry@ry)/(r@r);x,r,mu=y,ry,max(mu*.25,1e-6)
        if gain<1e-6:break
    return (full(x[None])[0],float(r@r)) if cost else full(x[None])[0]
STARTS=({},{'uparm_ry':1.,'uparm_rz':1.2,'elbow_bend':1.},{'uparm_ry':.6,'uparm_rz':1.8,'clavicle_ry':.3},{'uparm_rz':-.8,'elbow_bend':1.2},{'uparm_twist':1.,'uparm_rz':.8,'elbow_bend':1.5},{'uparm_ry':-.6,'elbow_bend':.4},{'uparm_twist':-1.,'uparm_ry':.8,'elbow_bend':1.6})
def times(n):
    """Poses evenly spaced in time: close together at both ends, where the movement is slow."""
    t=np.linspace(0,1,n);return t*t*(3-2*t)
def path(b,goals,n,ref=None,lying=0.,sit=False,flat=False):
    """All poses of an exercise, k from 0 to 1. The first pose is tried from several starting points and the best one kept."""
    ks=times(n);best=None;r=lambda k:ref(k) if ref else {}
    for S in STARTS:
        s=b.zero.copy();s[b.pid['root_rx']]=lying
        if flat:s[b.fingers]=0
        for a,v in {**({'upleg_rz':-1.4,'knee_bend':1.4} if sit else {}),**S}.items():s[[b.pid['l_'+a],b.pid['r_'+a]]]=v
        m=n//2;x,c=solve(b,lambda g:goals(g,ks[m]),s,r(ks[m]),60,True)
        if best is None or c<best[1]*.98:best=x,c
    m=n//2;out=[None]*n;out[m]=best[0]
    for rng in(range(m+1,n),range(m-1,-1,-1)):
        x=out[m]
        for i in rng:x=out[i]=solve(b,lambda g:goals(g,ks[i]),x,r(ks[i]))
    return np.array(out)
