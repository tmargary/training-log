"""One-time: lay the anatomy (BodyParts3D) over the shared body and read off which muscle lies under every point of its skin."""
import sys,os,glob,pickle,time;S='../';sys.path[:0]=[S+'studio',S+'studio/engine'];os.chdir(S+'studio')
import numpy as np,human;from athlete import Athlete,sides;from geometry import V as P3,X,Y,Z
from scipy.interpolate import RBFInterpolator;from scipy.spatial import cKDTree;from scipy import sparse
h=pickle.load(open(max(glob.glob('cache/figure-*.pkl'),key=os.path.getmtime),'rb'));os.chdir(S+'new');sys.path.insert(0,'kit');import body
b=body.Body(shape=np.load('shape.npy'));B=b.pose(b.zero);t=b.joints(b.zero)[0]/100;old=lambda p:np.stack([p[...,2],p[...,1],-p[...,0]],-1);B=old(B);J={n:old(t[i]) for n,i in b.id.items()}
m=Athlete((J['l_upleg']+J['r_upleg'])/2+Y*.02,Y);m.grips={};q_={1:'r',-1:'l'};k=lambda q,n:J[q_[q]+'_'+n]
for q in sides:
    s0=m.S(q);u=k(q,'lowarm')-k(q,'uparm');v=k(q,'wrist')-k(q,'lowarm');n=lambda a:a/np.linalg.norm(a);e=s0+n(u)*.29;m.arm(q,e+n(v)*.31,e)
    H=m.H(q);a=k(q,'lowleg')-k(q,'upleg');c=k(q,'foot')-k(q,'lowleg');kn=H+n(a)*.415;m.leg(q,kn+n(c)*.39,kn,X)
VP=h.skin(m,None,{});A={n:h.O[n] for n in h.names if n in h.O} if hasattr(h,'O') else {};print({n:A[n].round(2).tolist() for n in('R UpperArm','R Forearm','R Hand','R Thigh','R Calf','R Foot','Neck','Head','Pelvis') if n in A})
pairs=[('UpperArm','uparm'),('Forearm','lowarm'),('Hand','wrist'),('Thigh','upleg'),('Calf','lowleg'),('Foot','foot')];src=[A[s_+' '+a] for a,_ in pairs for s_ in 'RL'];dst=[J[s_+'_'+c] for _,c in pairs for s_ in 'rl']
src+=[A['Neck'],A['Head']];dst+=[J['c_neck'],J['c_head']]
E_=lambda F:np.unique(np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),1),axis=0)
def normals(V,F):
    f=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]);n=np.zeros_like(V)
    for i in range(3):
        for j in range(3):n[:,j]+=np.bincount(F[:,i],f[:,j],len(V))
    return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-12)
part=np.array(h.partn)[h.pi];bad=np.isin(part,('SHORTS','SKIN','UNDER','IRIS','PUPIL','EYEBALL','EAR','SET OF EYEBROWS','SET OF HEAD HAIRS','MANNEQUIN'));F=h.F[~bad];pi=h.pi[~bad]
used=np.unique(F);ren=np.full(len(VP),-1);ren[used]=np.arange(len(used));F=ren[F];Q=VP[used];Q=RBFInterpolator(np.array(src),np.array(dst),kernel='linear',degree=1)(Q)
lab=np.zeros(len(used),int);lab[F.ravel()]=np.repeat(pi,3);tu=h.fc[used] if used.max()<len(h.fc) else np.vstack([h.fc,np.zeros((len(VP)-len(h.fc),3))])[used]
F0=b.faces;Ed=E_(F0);M=sparse.coo_matrix((np.ones(2*len(Ed)),(np.r_[Ed[:,0],Ed[:,1]],np.r_[Ed[:,1],Ed[:,0]])),shape=(len(B),)*2).tocsr();M=sparse.diags(1/np.asarray(M.sum(1)).ravel())@M
nb=normals(B,F0);W=np.zeros((len(B),127));np.add.at(W,(np.arange(len(B))[:,None],b.si),b.sw);skip=W[:,[i for i,x in enumerate(b.names) if any(s_ in x for s_ in('head','jaw','eye','tongue','wrist','thumb','index','middle','ring','pinky','foot','ball','tarsal','talo','teeth'))]].sum(1)>.5
# the body reaches in to the anatomy: where the outermost muscle lies under each point, smoothed, then the anatomy is moved out by that much
for it,(sm,r) in enumerate(((60,.05),(40,.04),(25,.035),(15,.03),(8,.03),(5,.025))):
    T=cKDTree(Q);d,i=T.query(B-nb*.004,k=48,workers=4);R=Q[i]-B[:,None];up=np.einsum('ijk,ik->ij',R,nb);lat=np.linalg.norm(R-up[...,None]*nb[:,None],axis=2);sc=np.where((lat<.012+.3*d[:,[0]])&(d<r*1.5),up,-9.);j=sc.argmax(1);g=sc[np.arange(len(B)),j];ok=(g>-1)&~skip;D=np.where(ok[:,None],R[np.arange(len(B)),j]-nb*np.minimum(-.004,0),0.);D=-(np.einsum('ij,ij->i',D,nb)+.004)[:,None]*nb*ok[:,None];w=ok.astype(float)
    print(it,'gap mm',np.quantile(np.abs(g[ok]+.004)*1000,[.5,.9]).round(1))
    for _ in range(sm):D=.1*D+.9*(M@D);w=.1*w+.9*(M@w)
    D/=np.maximum(w,.05)[:,None];dd,ii=cKDTree(B).query(Q,k=6,workers=4);ww=1/(dd+.004)**2;ww/=ww.sum(1,keepdims=True);Q=Q+(D[ii]*ww[...,None]).sum(1)*np.clip(1.5-dd[:,[0]]/.06,0,1)
np.savez('aligned.npz',Q=Q.astype('f4'),F=F,lab=lab,names=np.array(h.partn),tu=tu)
