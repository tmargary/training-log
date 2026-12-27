import sys;sys.path.insert(0,'kit');import numpy as np;from body import *;from fine import *;from scipy.spatial import cKDTree
G={'lats':['latissimus'],'lower_traps':['ascending part'],'mid_traps':['transverse part'],'upper_traps':['descending part'],'rear_delts':['spinal part of right deltoid','spinal part of left deltoid'],'side_delts':['acromial part'],'front_delts':['clavicular part of right deltoid','clavicular part of left deltoid'],
'upper_chest':['clavicular part of right pectoralis','clavicular part of left pectoralis'],'lower_chest':['sternocostal','abdominal part'],'rotator_cuff':['infraspinatus','teres','supraspinatus'],'rhomboids':['rhomboid'],'biceps':['biceps brachii','coracobrach'],'brachialis':['brachialis'],'triceps':['triceps brachii','anconeus'],
'forearm_flexors':['flexor digitorum superficialis','flexor carpi','flexor digitorum profundus','palmaris','pronator','flexor pollicis'],'forearm_extensors':['extensor carpi','extensor digitorum','extensor digiti minimi','extensor pollicis','extensor indicis','supinator'],'brachioradialis':['brachioradialis'],
'abs':['rectus abdominis','linea alba','pyramidalis'],'obliques':['external oblique','inguinal'],'serratus':['serratus'],'erectors':['longissimus','iliocostalis','quadratus lumborum','lumbar vertebra','sacrum'],'glutes':['gluteus maximus'],'side_glutes':['gluteus medius','gluteus minimus','tensor fasciae'],
'quads':['vastus','rectus femoris','patella'],'hamstrings':['biceps femoris','semitendinosus','semimembranosus'],'adductors':['gracilis','pectineus','adductor','obturator'],'outer_thigh':['iliotibial'],'hip_flexors':['sartorius','iliacus','psoas'],'calves':['gastrocnemius','soleus','calcaneal','plantaris','popliteus'],'shins':['tibialis','extensor hallucis','extensor digitorum longus','fibularis','fibula','tibia','right flexor digitorum longus','left flexor digitorum longus','flexor hallucis'],'neck':['sternocleido','hyoid','splenius','levator scap','sternothy','omohy']}
names=list(G);a=np.load('aligned.npz');Q,F,nm=a['Q'].astype(float),a['F'],a['names']
grp=np.full(len(nm),-1)
for g,(k,v) in enumerate(G.items()):
    for i,n in enumerate(nm):
        if any(x in n for x in v) and not(k=='forearm_extensors' and 'longus' in n and 'digitorum longus' in n) and not(k=='biceps' and 'femoris' in n):grp[i]=g if grp[i]<0 or k in('shins',) else grp[i]
b=Body(shape=np.load('shape.npy'));B=b.pose(b.zero);S,FF=fine(b.faces,len(B));P=S@B;old=lambda p:np.stack([p[:,2],p[:,1],-p[:,0]],1);P=old(P);n=old(normals(S@B,FF));fc=a['tu']
# denser samples of the anatomy: triangle middles too
T_=F;c=Q[T_].mean(1);SQ=np.vstack([Q,c]);SL=np.r_[a['lab'],a['lab'][T_[:,0]]];SC=np.vstack([fc,fc[T_].mean(1)]);good=grp[SL]>=0;SQ,SL,SC=SQ[good],SL[good],SC[good]
d,i=cKDTree(SQ).query(P-n*.003,k=40,workers=4);R=SQ[i]-P[:,None];up=np.einsum('ijk,ik->ij',R,n);lat=np.linalg.norm(R-up[...,None]*n[:,None],axis=2);sc=up-1.6*np.maximum(lat-.002,0)+.007*np.isin(grp[SL[i]],[names.index('rotator_cuff')])+.004*np.isin(grp[SL[i]],[names.index('serratus')]);j=sc.argmax(1);r=np.arange(len(P));gl=grp[SL[i[r,j]]];fib=SC[i[r,j]];src=SL[i[r,j]];far=d[:,0]>.05
W=np.zeros((len(B),127));np.add.at(W,(np.arange(len(B))[:,None],b.si),b.sw);W=S@W;part=lambda *k:W[:,[q for q,x in enumerate(b.names) if any(s in x for s in k)]].sum(1);gl[far|(part('head','jaw','eye','wrist','thumb','index','middle','ring','pinky','foot','ball','tars','talo')>.5)]=-1
# tidy: every point takes the smooth vote of its neighbours; both sides alike
M=spread(FF,len(P));x_,y_,z_=np.abs(P[:,2]),P[:,1],P[:,0];J_=b.joints(b.zero)[0]/100;hip_y=J_[b.id['l_upleg']][1];nk=J_[b.id['c_neck']][1];u_=(y_-hip_y)/(nk-hip_y);front=n[:,0]>0;ob=names.index
gl[(gl==ob('obliques'))&front&(x_<.078-.02*np.clip(.45-u_,0,1))]=ob('abs');gl[(gl==ob('lower_chest'))&front&(x_<.07)&(u_<.52)]=ob('abs')
gl[np.isin(gl,[ob('lats'),ob('obliques')])&~front&(x_<.055*np.sqrt(np.clip(1-(u_/.34)**2,0,1)))&(u_<.34)]=ob('erectors');gl[np.isin(gl,[ob('erectors'),ob('glutes')])&~front&(u_<.09)&(x_<.03+.3*np.clip(u_,0,1))]=len(names)
gl[(gl==ob('lower_chest'))&(u_>.87+.35*np.clip(x_-.02,0,.2))]=ob('upper_chest')
lf_=(J_[b.id['l_upleg']][1]-y_)/(J_[b.id['l_upleg']][1]-J_[b.id['l_lowleg']][1]);gl[np.isin(gl,[ob('adductors'),ob('hip_flexors')])&(lf_>.70)]=len(names)
tr_=np.isin(gl,[ob('lower_traps'),ob('mid_traps'),ob('upper_traps')])&~front;gl[tr_&(u_<.70)]=ob('lower_traps');gl[tr_&(u_>=.70)&(u_<.92)]=ob('mid_traps');gl[tr_&(u_>=.92)]=ob('upper_traps')
vote=np.zeros((len(P),len(names)+1),'f4');vote[r,gl]=1;mir=cKDTree(P).query(P*np.array([1,1,-1]),workers=4)[1]
vote=(vote+vote[mir])/2
for _ in range(14):vote=.4*vote+.6*(M@vote)
# the long back muscles lie under the traps and lats: a map of their own, next to the spine up to the shoulder blades
er=((~front)&(u_>.0)&(u_<.70)&(x_<.012+.050*np.sqrt(np.clip(1-((u_-.22)/.48)**2,0,1)))&(gl>=0)).astype('f4');er=(er+er[mir])/2
for _ in range(14):er=.4*er+.6*(M@er)
own=vote.argmax(1);wf=np.where(own==np.arange(len(names)+1)[:,None],1.,0.).astype('f4')
acc=np.zeros_like(fib)
for g in np.unique(src):
    q=np.nonzero(src==g)[0]
    if len(q)==0:continue
    C=M[q][:,q];f_=fib[q]
    for _ in range(12):f_=.5*f_+.5*(C@f_)/np.maximum(np.asarray(C.sum(1)),1e-6)
    fib[q]=f_
# long muscles of arms and legs: fibres run along the bone
for ks,(a_,b_) in {('biceps','triceps','brachialis'):('uparm','lowarm'),('forearm_flexors','forearm_extensors','brachioradialis'):('lowarm','wrist'),('quads','hamstrings','adductors','hip_flexors'):('upleg','lowleg'),('calves','shins'):('lowleg','foot')}.items():
    p0,p1=(old(J_[[b.id['l_'+k_]]])[0]*[1,1,-1] for k_ in(a_,b_));u1=p1-p0;u1/=np.linalg.norm(u1);h1=np.cross(u1,[1.,0,0]);h1/=np.linalg.norm(h1);h2=np.cross(u1,h1);q=np.isin(own,[ob(k_) for k_ in ks]);w=P[q]*np.array([1,1,1])*np.where(P[q][:,[2]]*p0[2]<0,np.array([1,1,-1]),1)-p0;fib[q]=np.c_[w@h1,w@h2,w@u1]
vote[:,ob('erectors')]=er
np.savez_compressed('assets/muscles.npz',names=np.array(names),vote=np.round(vote*255).astype('u1'),fibre=fib.astype('f4'));gl=vote.argmax(1);print({k:int((gl==i).sum()) for i,k in enumerate(names)},'none',int((gl==len(names)).sum()),P.shape)
import colorsys;np.savez('lab.npz',V=(S@B).astype('f4'),F=FF,C=np.array([colorsys.hsv_to_rgb((i*.381)%1,.75 if i%2 else .5,.9) for i in range(len(names))]+[(.4,.4,.4)])[gl])
