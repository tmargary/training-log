"""The one body that every exercise uses: MHR (Momentum Human Rig, Meta, Apache 2.0) evaluated with numpy.

Metres, Y up, Z to the front, X to the figure's left. `Body.pose` turns joint settings into a surface;
`Body.solve` finds joint settings that put hands, elbows and feet where an exercise wants them, inside human joint limits."""
import numpy as np
from pathlib import Path
from scipy import sparse
from scipy.optimize import least_squares
A=Path(__file__).resolve().parent.parent/'assets'
def qmul(a,b):
    x1,y1,z1,w1=np.moveaxis(a,-1,0);x2,y2,z2,w2=np.moveaxis(b,-1,0)
    return np.stack([w1*x2+x1*w2+y1*z2-z1*y2,w1*y2-x1*z2+y1*w2+z1*x2,w1*z2+x1*y2-y1*x2+z1*w2,w1*w2-x1*x2-y1*y2-z1*z2],-1)
def qrot(q,v):
    a=q[...,:3];c=np.cross(a,v);return v+2*(q[...,3:]*c+np.cross(a,c))
def euler(e):
    r,p,y=np.moveaxis(e*.5,-1,0);cr,sr,cp,sp,cy,sy=np.cos(r),np.sin(r),np.cos(p),np.sin(p),np.cos(y),np.sin(y)
    return np.stack([sr*cp*cy-cr*sp*sy,cr*sp*cy+sr*cp*sy,cr*cp*sy-sr*sp*cy,cr*cp*cy+sr*sp*sy],-1)
class Body:
    def __init__(s,shape=None,scale=None,correct=True):
        small=A/'body.npz'
        r=np.load(A/'rig.npz');s.names=[str(x) for x in r['joint_names']];s.id={n:i for i,n in enumerate(s.names)};s.params=[str(x) for x in r['parameter_names']];s.pid={n:i for i,n in enumerate(s.params)}
        s.T=r['parameter_transform'].astype(float)[:,:204];s.off=r['joint_offsets'].astype(float);s.pre=r['joint_prerotations'].astype(float);s.par=r['joint_parents'];s.bind=r['inverse_bind_pose'].astype(float)
        s.lo=np.full(204,-np.inf);s.hi=np.full(204,np.inf)
        for i,a,b in zip(r['limit_parameter_index'],r['limit_min'],r['limit_max']):
            if i<204:s.lo[i]=a;s.hi[i]=b
        s.act=sparse.csr_matrix((r['0.sparse_weight'],tuple(r['0.sparse_indices'])),(3000,750))
        if not small.exists():
            d=np.load(A/'lod1.npz');c=d['corrective_blendshapes'].reshape(3000,-1);c=np.where(np.abs(c)<2e-4,0,c);c=sparse.csr_matrix(c)
            np.savez_compressed(small,base=d['base_shape'],faces=d['faces'],vecs=d['shape_vectors'][:45].astype('f4'),si=d['skin_indices'].astype('u1'),sw=d['skin_weights'],uv=d['texcoords'],uvf=d['texcoord_faces'],cd=c.data.astype('f4'),ci=c.indices,cp=c.indptr)
        d=np.load(small);s.faces=d['faces'];s.si=d['si'].astype(int);s.sw=d['sw'].astype(float);s.C=sparse.csr_matrix((d['cd'],d['ci'],d['cp']),(3000,len(d['base'])*3)).T.tocsr() if correct else None
        s.uv,s.uvf=d['uv'],d['uvf'];shape=np.zeros(45) if shape is None else np.r_[shape,np.zeros(45-len(shape))];s.rest=d['base'].astype(float)+np.einsum('nvd,n->vd',d['vecs'],shape)
        s.zero=np.zeros(204)
        for k,v in (scale or {}).items():s.zero[s.pid[k]]=v
        s.levels=[];dep=np.zeros(len(s.par),int)
        for i,p in enumerate(s.par):dep[i]=dep[p]+1 if p>=0 else 0
        s.levels=[np.nonzero(dep==k)[0] for k in range(dep.max()+1)]
    def joints(s,p):
        """Position, rotation and size of every joint."""
        j=(s.T@p).reshape(-1,7);t=j[:,:3]+s.off;q=qmul(s.pre,euler(j[:,3:6]));k=np.exp2(j[:,6:]);
        for l in s.levels[1:]:
            a=s.par[l];t[l]=t[a]+k[a]*qrot(q[a],t[l]);q[l]=qmul(q[a],q[l]);k[l]=k[a]*k[l]
        return t,q,k,j
    def pose(s,p):
        t,q,k,j=s.joints(p);v=s.rest
        if s.C is not None:
            e=j[2:,3:6];cx,cy,cz=np.cos(e).T;sx,sy,sz=np.sin(e).T
            f=np.stack([cy*cz-1,cy*sz,-sy,-cx*sz+sx*sy*cz,cx*cz+sx*sy*sz-1,sx*cy],-1);v=v+(s.C@np.maximum(s.act@f.ravel(),0)).reshape(-1,3)
        bt,bq,bk=s.bind[:,:3],s.bind[:,3:7],s.bind[:,7:];T=t+k*qrot(q,bt);Q=qmul(q,bq);K=k*bk;out=np.zeros_like(v)
        for c in range(s.si.shape[1]):
            i=s.si[:,c];w=s.sw[:,[c]];out+=w*(T[i]+qrot(Q[i],K[i]*v))
        return out/100
    # ---- finding a pose
    MOVES=('root_tx root_ty root_tz root_rx root_ry root_rz spine_twist0 spine_lean0 spine_bend0 spine_twist1 spine_lean1 spine_bend1 neck_bend head_bend '+' '.join(f'{q}_{x}' for q in 'lr' for x in 'clavicle_rx clavicle_ry clavicle_rz uparm_twist uparm_ry uparm_rz elbow_bend lowarm_twist wrist_ry wrist_rz upleg_twist upleg_ry upleg_rz knee_bend lowleg_twist foot_bend foot_lean0 ball_bend'.split())).split()
    def solve(s,want,start=None,loose=None):
        """want(P,D)->list of (difference, weight); P(joint) is its place in metres, D(joint,axis) a direction. Starts from the previous pose."""
        ix=np.array([s.pid[n] for n in s.MOVES]);z=(s.zero if start is None else start).copy();lo,hi=s.lo[ix],s.hi[ix];lo,hi=np.where(hi-lo<1e-6,lo-1e-6,lo),np.where(hi-lo<1e-6,hi+1e-6,hi)
        keep=np.array([.002 if 'root' in n else .03 if 'clavicle' in n else .02 if 'spine' in n else .012 for n in s.MOVES]);ref=np.zeros(len(ix)) if loose is None else np.array([loose.get(n,0.) for n in s.MOVES])
        def f(x):
            p=z.copy();p[ix]=x;t,q,k,_=s.joints(p);P=lambda n:t[s.id[n]]/100;D=lambda n,a:qrot(q[s.id[n]],np.asarray(a,float))
            return np.concatenate([np.atleast_1d(np.asarray(d,float)).ravel()*w for d,w in want(P,D)]+[(x-ref)*keep])
        r=least_squares(f,np.clip(z[ix],lo+1e-9,hi-1e-9),bounds=(lo,hi),x_scale=1.,max_nfev=60,ftol=1e-7,xtol=1e-7);z[ix]=r.x;return z
