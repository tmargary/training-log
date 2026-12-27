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
