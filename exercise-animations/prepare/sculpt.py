"""Gives every head of every muscle its own rounded belly and a crease towards its neighbours: assets/sculpt.npz.
A thin skin fixed at the borders of a muscle is blown up (a Poisson equation on the surface), so bellies are full in the middle and run out where the muscle becomes a tendon."""
import sys;sys.path.insert(0,'kit');import numpy as np;from body import *;from fine import *;from scipy.spatial import cKDTree;from scipy import sparse;from scipy.sparse.linalg import splu
b=Body(shape=np.load('shape.npy'));B=b.pose(b.zero);n0=len(B);S,F=fine(b.faces,n0);P=S@B;N=normals(P,F);n=len(P);M=spread(F,n);J=b.joints(b.zero)[0]/100
W=np.zeros((n0,127));np.add.at(W,(np.arange(n0)[:,None],b.si),b.sw);W=S@W;part=lambda *k:W[:,[q for q,x in enumerate(b.names) if any(s in x for s in k)]].sum(1)
d=np.load('assets/muscles.npz');names=[str(x) for x in d['names']];ob=names.index;vote=d['vote'].astype('f4')/255;base=vote.copy();base[:,ob('erectors')]=0;own=base.argmax(1);strength=base.max(1)
x,y,z=np.abs(P[:,0]),P[:,1],P[:,2];hip,neck=J[b.id['l_upleg']][1],J[b.id['c_neck']][1];u=(y-hip)/(neck-hip);front=N[:,2]>0;smooth=lambda t:np.clip(t,0,1)**2*(3-2*np.clip(t,0,1))
# head -> (muscle of the colour map, parts of the anatomy, height of the belly in mm)
H={'traps':(('lower_traps','mid_traps','upper_traps'),None,7.),'rear':(('rear_delts',),None,9.),'side':(('side_delts',),None,10.),'front':(('front_delts',),None,9.),
'pec_up':(('upper_chest',),None,9.),'pec':(('lower_chest',),None,13.),'lat':(('lats',),None,8.),
'infra':(('rotator_cuff',),('infraspinatus','teres minor','supraspinatus'),6.5),'teres':(('rotator_cuff',),('teres major',),8.),'rhom':(('rhomboids',),None,4.),
'bi_long':(('biceps',),('long head of biceps brachii',),10.),'bi_short':(('biceps',),('short head of biceps brachii','coracobrach'),9.),'brach':(('brachialis',),None,6.),
'tri_long':(('triceps',),('long head of triceps',),11.),'tri_lat':(('triceps',),('lateral head of triceps',),10.),'tri_med':(('triceps',),('medial head of triceps','anconeus'),5.),
'br':(('brachioradialis',),None,7.),'pron':(('forearm_flexors',),('pronator',),5.),'fcr':(('forearm_flexors',),('flexor carpi radialis','palmaris longus'),6.),'fds':(('forearm_flexors',),('flexor digitorum','flexor pollicis'),5.),'fcu':(('forearm_flexors',),('flexor carpi ulnaris',),6.),
'ecr':(('forearm_extensors',),('extensor carpi radialis','supinator'),6.5),'ed':(('forearm_extensors',),('extensor digitorum','extensor digiti','extensor indicis','extensor pollicis'),5.5),
'abs':(('abs',),None,0.),'obl':(('obliques',),None,4.5),'ser':(('serratus',),None,4.),
'glute':(('glutes',),None,8.),'med':(('side_glutes','outer_thigh'),None,4.),
'rf':(('quads',),('rectus femoris',),9.),'vl':(('quads',),('vastus lateralis',),10.),'vm':(('quads',),('vastus medialis','vastus intermedius'),11.),'pat':(('quads',),('patella',),3.),
'ham_o':(('hamstrings',),('biceps femoris',),9.),'ham_i':(('hamstrings',),('semitendinosus','semimembranosus'),9.),'add':(('adductors','hip_flexors'),None,5.),
'gas_m':(('calves',),('medial head of gastrocnemius',),12.),'gas_l':(('calves',),('lateral head of gastrocnemius',),10.),'sol':(('calves',),('soleus','plantaris'),5.),'ach':(('calves',),('calcaneal',),2.),
'tib':(('shins',),('tibialis anterior',),6.),'shin':(('shins',),('extensor digitorum longus','fibularis','extensor hallucis'),5.),'bone':(('shins',),('tibia',),1.),'neck':(('neck',),None,4.)}
heads=list(H);a=np.load('prepare/aligned.npz');nm=[str(q).replace('right ','').replace('left ','') for q in a['names']];Q,lab=a['Q'].astype(float),a['lab'];old=lambda p:np.stack([p[:,2],p[:,1],-p[:,0]],1);PO,NO=old(P),old(N);own_h=np.full(n,-1)
for g in range(len(names)):
    ks=[k for k in heads if names[g] in H[k][0]];q=np.nonzero(own==g)[0]
    if not ks or not len(q):continue
    if H[ks[0]][1] is None:own_h[q]=heads.index(ks[0]);continue
    pid=np.full(len(nm),-1)
    for k in ks:
        for i,s in enumerate(nm):
            if any(p in s for p in H[k][1]) and not(k=='bi_long' and 'femoris' in s) and not(k=='bone' and 'tibialis' in s) and not(k=='ed' and 'digitorum longus' in s) and not(k=='fds' and ('digitorum longus' in s or 'digitorum brevis' in s)):pid[i]=heads.index(k)
    ok=pid[lab]>=0;d_,i=cKDTree(Q[ok]).query(PO[q]-NO[q]*.003,k=12,workers=4);R=Q[ok][i]-PO[q][:,None];up=np.einsum('ijk,ik->ij',R,NO[q]);lat=np.linalg.norm(R-up[...,None]*NO[q][:,None],axis=2);j=(up-1.6*np.maximum(lat-.002,0)).argmax(1);own_h[q]=pid[lab[ok]][i[np.arange(len(q)),j]]
own_h[strength<.42]=-1
# both sides alike, smooth borders
K=len(heads);v=np.zeros((n,K+1),'f4');v[np.arange(n),own_h]=1;mir=cKDTree(P).query(P*[-1,1,1],workers=4)[1];v=(v+v[mir])/2
for _ in range(9):v=.4*v+.6*(M@v)
# parts of one group never leave it
own_h=v.argmax(1);own_h[own_h==K]=-1
# straight abdominal muscle: a middle line and three cross lines cut it into eight packs
A=own_h==heads.index('abs');cuts=(.235,.355,.475);pack=np.searchsorted(np.array(cuts)*(neck-hip),y-hip-.10*x);side=(P[:,0]>0).astype(int)
cell=own_h.copy();cell[own_h<0]=1000;cell=cell*2+side;cell[A]=5000+pack[A]*2+side[A]
for k in('traps',):cell[own_h==heads.index(k)]=9000+side[own_h==heads.index(k)]
# serratus: fingers along the ribs
E=np.unique(np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),1),axis=0);L=np.linalg.norm(P[E[:,0]]-P[E[:,1]],axis=1)
def blown(cell):
    """Height of a skin fixed at the borders between cells; like the height of a half circle over a strip."""
    same=cell[E[:,0]]==cell[E[:,1]];rim=np.zeros(n,bool);rim[E[~same].ravel()]=True;I=np.nonzero(~rim)[0];pos=np.full(n,-1);pos[I]=np.arange(len(I));c=1/L**2;deg=np.bincount(E.ravel(),np.repeat(c,2),n);ii,jj=E[:,0],E[:,1];kk=(pos[ii]>=0)&(pos[jj]>=0)
    A=sparse.csc_matrix((np.r_[-c[kk],-c[kk],deg[I]],(np.r_[pos[ii[kk]],pos[jj[kk]],np.arange(len(I))],np.r_[pos[jj[kk]],pos[ii[kk]],np.arange(len(I))])),(len(I),len(I)));sol=np.zeros(n);sol[I]=splu(A,permc_spec='MMD_AT_PLUS_A',options=dict(SymmetricMode=True),diag_pivot_thresh=0.).solve(np.full(len(I),1.5));return np.sqrt(np.maximum(sol*2,0)),rim
# the heads of one muscle share a common belly as well, so that the crease between them stays shallow
JOIN={'rear':'d','side':'d','front':'d','pec_up':'p','pec':'p','bi_long':'b','bi_short':'b','brach':'b','rf':'q','vl':'q','vm':'q','fcr':'f','fds':'f','fcu':'f','pron':'f','ecr':'e','ed':'e','ham_o':'h','ham_i':'h','tri_long':'t','tri_lat':'t','tri_med':'t','teres':'i','infra':'i'};DEEP=dict(d=.35,p=.5,b=.35,q=.85,f=.5,e=.5,h=.8,t=.65,i=.5)
whole=cell.copy()
for k,g in JOIN.items():q=own_h==heads.index(k);whole[q]=7000+ord(g)*2+side[q]
r,rim=blown(cell);rw,rimw=blown(whole);h=np.zeros(n);crease=np.zeros(n)
for k,name in enumerate(heads):
    q=own_h==k
    if not q.any() or name=='abs':continue
    f=lambda r,z:np.minimum(r[q]/np.percentile(r[z],96),1.15)**.85
    if name in JOIN:g=JOIN[name];z=np.isin(own_h,[heads.index(j) for j in JOIN if JOIN[j]==g]);w=DEEP[g];h[q]=H[name][2]*(w*f(r,q)+(1-w)*f(rw,z));crease[q]=np.where(rimw[q],1.,rim[q]*w)
    else:h[q]=H[name][2]*f(r,q);crease[q]=rim[q]
for p in range(4):
    q=A&(pack==p);h[q]=[2.5,5.5,6.,5.5][p]*np.minimum(r[q]/np.percentile(r[q],90),1.1)**.6;crease[q]=rim[q]
print({k:int((own_h==i).sum()) for i,k in enumerate(heads)},'none',int((own_h<0).sum()))
# the back: two columns of long muscles beside a furrow along the spine, and the shoulder blade under its muscles
line=lambda d,w:np.exp(-(d/w)**2);back=(~front)&(part('spine','root','clavicle')>.5)
h=h+back*smooth((u+.02)/.10)*smooth((.62-u)/.22)*(8.*line(x-.034,.020)-5.*line(x,.010))
h=h-back*smooth((u-.45)/.15)*smooth((1.0-u)/.12)*4.5*line(x,.011)
sc=J[b.id['l_uparm']];blade=np.array([.092,hip+.735*(neck-hip)]);h=h+back*6.5*np.exp(-(((x-blade[0])/.036)**2+((y-blade[1])/.050)**2)**1.5)
limb=1-smooth(part('wrist','foot','head','ball','index')*2)
for _ in range(3):crease=.4*crease+.6*(M@crease)
h=(h-1.6*np.clip(crease*1.6,0,1))*limb
for _ in range(6):h=.45*h+.55*(M@h)
h=(h+h[mir])/2
np.savez_compressed('assets/sculpt.npz',height=h.astype('f2'),head=own_h.astype('i1'),heads=np.array(heads))
