"""Lower end of the broad back muscle: it runs down to a point over the spine, as the tendon plate it grows from does, instead of stopping at the long back muscles. Changes assets/muscles.npz once."""
import sys;sys.path.insert(0,'kit');import numpy as np;from body import *;from fine import *
b=Body(shape=np.load('shape.npy'));B=b.pose(b.zero);S,F=fine(b.faces,len(B));P=S@B;N=normals(P,F);M=spread(F,len(P));J=b.joints(b.zero)[0]/100;W=np.zeros((len(B),127));np.add.at(W,(np.arange(len(B))[:,None],b.si),b.sw);W=S@W;trunk=W[:,[i for i,n in enumerate(b.names) if 'spine' in n or n=='root']].sum(1)>.6
d=dict(np.load('assets/muscles.npz'));names=[str(x) for x in d['names']];L=names.index('lats');v=d['vote'].astype('f4')/255;hip,neck=J[b.id['l_upleg']][1],J[b.id['c_neck']][1];u=(P[:,1]-hip)/(neck-hip);x=np.abs(P[:,0]);back=trunk&(N[:,2]<-.1)&(u<.36)
new=v.copy();keep=[i for i in range(v.shape[1]) if i!=names.index('erectors')];edge=.015+2.9*x
inside=back&(u>edge)&(x<.062);out=back&(u<edge)&(v[:,L]>.05)
new[np.ix_(inside,keep)]=0;new[inside,L]=1;new[out,-1]+=new[out,L];new[out,L]=0
for _ in range(10):s=M@new;new=np.where(back[:,None],.4*new+.6*s,new)
new[:,names.index('erectors')]=v[:,names.index('erectors')];d['vote']=np.round(new*255).astype('u1');np.savez_compressed('assets/muscles.npz',**d);print('changed',int(inside.sum()),int(out.sum()))
