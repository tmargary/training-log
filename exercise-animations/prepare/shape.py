import sys;sys.path.insert(0,'kit');from body import *
b=Body();V0=b.pose(b.zero);d=np.load('assets/body.npz');vec=d['vecs'].astype(float)/100;t=b.joints(b.zero)[0]/100;J=lambda n:t[b.id[n]]
W=np.zeros((len(V0),127));np.add.at(W,(np.arange(len(V0))[:,None],b.si),b.sw);own=lambda k:W[:,[i for i,n in enumerate(b.names) if k in n]].sum(1)>.6
trunk=W[:,[b.id[n] for n in('root','c_spine0','c_spine1','c_spine2','c_spine3')]].sum(1)
rows=[]
def pair(name,mask,ax,want):
    i=np.nonzero(mask)[0];p=V0[i]@ax;o=np.argsort(p);a,c=i[o[:4]],i[o[-4:]];now=(V0[c]@ax).mean()-(V0[a]@ax).mean();rows.append((name,now,want,((vec[:,c]@ax).mean(1)-(vec[:,a]@ax).mean(1))))
X,Y,Z=np.eye(3);y=V0[:,1];band=lambda h,w=.012:np.abs(y-h)<w
pair('height',y>-1,Y,1.80)
hip,neck=J('r_upleg')[1],J('c_neck')[1];at=lambda k:hip+(neck-hip)*k
arm=own('uparm')|own('lowarm')|own('wrist')
pair('shoulders',(own('uparm')|own('clavicle'))&band(J('l_uparm')[1]-.02,.03),X,.505)
for n,k,w,dp in(('chest',.68,.345,.262),('ribs',.5,.305,.232),('waist',.27,.278,.205),('hips',-.04,.335,.235)):
    m=band(at(k))&~arm&(np.abs(V0[:,0])<.22);pair(n+' width',m,X,w);pair(n+' depth',m,Z,dp)
def limb(name,a,c,k,w1,w2,key):
    u=J(c)-J(a);L=np.linalg.norm(u);u/=L;m=own(key)&(np.abs((V0-J(a))@u-k*L)<.012);s1=np.cross(u,Z);s1/=np.linalg.norm(s1);s2=np.cross(u,s1);pair(name+' 1',m,s1,w1);pair(name+' 2',m,s2,w2)
limb('upper arm','l_uparm','l_lowarm',.55,.110,.122,'l_uparm');limb('forearm','l_lowarm','l_wrist',.25,.094,.092,'l_lowarm');limb('thigh','l_upleg','l_lowleg',.35,.176,.190,'l_upleg');limb('calf','l_lowleg','l_foot',.3,.116,.126,'l_lowleg')
pair('neck width',band(neck+.05,.01)&(np.abs(V0[:,0])<.1),X,.128)
A_=np.array([r[3][:20] for r in rows]);y_=np.array([r[2]-r[1] for r in rows]);wt=np.array([.6 if r[0]=='height' else 1 for r in rows])[:,None]
lam=.0022;x=np.linalg.solve((A_*wt).T@(A_*wt)+lam**2*np.eye(20),(A_*wt).T@(y_*wt[:,0]))
for r,q in zip(rows,A_@x):print(f'{r[0]:16s} now {r[1]:.3f} want {r[2]:.3f} gets {r[1]+q:.3f}')
print('shape',np.round(x,2).tolist());np.save('shape.npy',x)
b=Body(shape=x);import json
P=np.load('pull_p.npy') if __import__('os').path.exists('pull_p.npy') else None
np.save('stand.npy',b.pose(b.zero)[None])
