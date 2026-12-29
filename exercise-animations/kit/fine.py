"""Finer surface: Loop subdivision as one matrix, so a posed body becomes smooth by one multiplication."""
import numpy as np
from scipy import sparse
def loop(F,n):
    H=np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),1);opp=np.concatenate([F[:,2],F[:,0],F[:,1]]);E,inv,c=np.unique(H,axis=0,return_inverse=True,return_counts=True);inv=inv.ravel();m=len(E);inner=c==2
    r=np.r_[np.repeat(np.arange(m),2)];w=np.repeat(np.where(inner,3/8,1/2),2);R=[r];C=[E.ravel()];W=[w];k=inner[inv];R.append(inv[k]);C.append(opp[k]);W.append(np.full(k.sum(),1/8))
    edge=sparse.csr_matrix((np.concatenate(W),(np.concatenate(R),np.concatenate(C))),(m,n))
    A=sparse.csr_matrix((np.ones(2*m),(np.r_[E[:,0],E[:,1]],np.r_[E[:,1],E[:,0]])),(n,n));deg=np.asarray(A.sum(1)).ravel();rim=np.zeros(n,bool);rim[E[~inner].ravel()]=True
    beta=np.where(deg==3,3/16,3/(8*np.maximum(deg,1)));vert=sparse.diags(np.where(rim,1,1-deg*beta))+sparse.diags(np.where(rim,0,beta))@A
    e=inv.reshape(3,-1)+n;ab,bc,ca=e;a,b,c_=F.T;G=np.concatenate([np.c_[a,ab,ca],np.c_[b,bc,ab],np.c_[c_,ca,bc],np.c_[ab,bc,ca]]);return sparse.vstack([vert,edge]).tocsr(),G
def fine(F,n,k=2):
    S=sparse.identity(n,format='csr')
    for _ in range(k):L,F=loop(F,S.shape[0]);S=L@S
    return S.tocsr(),F
def normals(V,F):
    f=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]);n=np.zeros_like(V)
    for i in range(3):
        for j in range(3):n[:,j]+=np.bincount(F[:,i],f[:,j],len(V))
    return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-12)
def spread(F,n):
    E=np.unique(np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),1),axis=0);A=sparse.csr_matrix((np.ones(2*len(E)),(np.r_[E[:,0],E[:,1]],np.r_[E[:,1],E[:,0]])),(n,n));return sparse.diags(1/np.maximum(np.asarray(A.sum(1)).ravel(),1))@A
def framing(m,every=5):
    """Points that must stay in the picture: the figure, its weights, and the part of a machine that is around it."""
    from shapes import corners
    p=[v[::20] for v in m['V'][::every]];a=np.concatenate(p);lo,hi=a.min(0)-[.34,2,.34],a.max(0)+[.34,.06,.34];lo[1]=0.
    for g in m['gear'][::every]:
        for q in g:
            if q[-1]=='cable':continue
            if q[0]=='pipe':p.append(np.clip(corners(q[1],q[3])[0],lo,hi).astype('f4'))
            elif q[0]=='rod':
                c=np.array([q[1],q[2]],'f4')
                if (q[-1] in('pad','plate') or q[-1]=='steel' and np.linalg.norm(c[1]-c[0])>.2) and np.abs(c[:,0]).max()<1.05 and c[:,1].max()<2:
                    p.append(c)
                    if q[-1]=='plate':p.append(np.array([np.add(q[1],(0,a,c)) for a,c in((q[3],0),(-q[3],0),(0,q[3]),(0,-q[3]))],'f4'))
            elif q[-1]=='frame':p.append(np.clip(np.array([np.add(q[1],np.multiply(q[2],(i,0,j))) for i in(-.5,.5) for j in(-.5,.5)]),lo,hi).astype('f4'))
    return np.concatenate(p)
