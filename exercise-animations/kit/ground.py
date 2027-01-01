"""Floor work: lays the parts of the body that should lie on the floor really onto it, and lifts out what is below it.
A pose made of directions is put on the floor by its lowest point only; a hand or a knee may then still hover a few centimetres. Here the joints give way a little until every named part touches:
    P(..., on='hands knees feet')      hands elbows knees heels toes feet seat back head; with l_ or r_ in front only that side, with ! behind it also where the movement seems to lift it"""
import numpy as np
import solve as so
NEAR,FAR=.13,.19      # a part closer to the floor than NEAR is meant to touch it, one further away than FAR has been lifted on purpose
PARTS={}
def parts(b):
    """Points of the surface that belong to each part."""
    if PARTS:return PARTS
    R=b.pose(b.zero);J=so.joints(b,b.zero[None])[0][0]/100;x,y,z=R.T
    for s,g in(('l_',x>0),('r_',x<0)):
        near=lambda n,r:np.linalg.norm(R-J[b.id[s+n]],axis=1)<r
        ft=(b.part('foot','ball','subtalar','talocrural')>.7)&g;m=(z[ft].min()+z[ft].max())/2;PARTS[s+'heels']=ft&(z<m);PARTS[s+'toes']=ft&(z>=m);PARTS[s+'hands']=(b.part('wrist','index','middle','ring','pinky','thumb')>.7)&g
        PARTS[s+'knees']=near('lowleg',.08);PARTS[s+'elbows']=near('lowarm',.07);PARTS[s+'seat']=near('upleg',.16)&(z<.03)&(y<J[b.id[s+'upleg']][1]+.04)
    PARTS['back']=(b.part('spine')>.7)&(z<0)&(y>1.15);PARTS['head']=b.part('head')>.7;PARTS['belly']=(b.part('spine','root')>.7)&(z>0);return PARTS
def named(on):
    o=[]
    for w in on.split():
        s,n=(w[:2],w[2:]) if w[:2] in('l_','r_') else ('',w)
        for k in(('heels','toes') if n=='feet' else (n,)):o+=[k] if k in('back','head','belly') else [q+k for q in((s,) if s else ('l_','r_'))]
    return o
def skin(b,p,i):
    """Places of a few points of the surface for many settings at once."""
    t,q=so.joints(b,p);B=b.bind;v=b.rest[i];o=0.
    from body import qmul,qrot
    for c in range(b.si.shape[1]):
        j=b.si[i,c];w=b.sw[i,c][:,None];o=o+w*(t[:,j]+qrot(q[:,j],B[j,:3]+qrot(np.broadcast_to(B[j,3:7],(len(p),)+B[j,3:7].shape),v)))
    return o/100
def step(A,r,lo,hi):
    """Least squares within limits: what a joint at its limit cannot give, the others have to."""
    lo=np.minimum(lo,0);hi=np.maximum(hi,0);x=np.zeros(len(lo));f=np.ones(len(lo),bool);M=A.T@A;g=A.T@r
    for _ in range(12):
        y=x.copy();y[f]=np.linalg.solve(M[np.ix_(f,f)],g[f]-M[np.ix_(f,~f)]@x[~f]);out=f&((y<lo)|(y>hi));x=np.clip(y,lo,hi)
        if not out.any():break
        f&=~out
        if not f.any():break
    return x
def lay(b,P,on,floor=0.,held=False):
    K=parts(b);N=named(on.replace('!',''));always=named(' '.join(w[:-1] for w in on.split() if w[-1]=='!'));I=[b.pid[n] for n in so.MID+so.MORE]+[b.pid[s+n] for s in('l_','r_') for n in so.SIDE];I=np.array(I);names=[b.params[i] for i in I];P=P.copy()
    stiff=np.array([.01 if n=='root_ty' else .5 if n.startswith('root_t') else 2. if n.startswith('root') else 3. if 'spine' in n or 'neck' in n or 'head' in n else 4. if 'clav' in n else .6 if 'wrist' in n or 'foot' in n else 1.6 if 'knee' in n else 1. for n in names])
    lo,hi=b.lo[I].copy(),b.hi[I].copy();lo[[n.endswith('upleg_twist') for n in names]]-=.4      # a shin that lies flat on the floor needs a hip that turns out far
    ends=[b.id[s+n] for s in('l_','r_') for n in('foot','wrist','lowleg','lowarm')]
    free=[b.id[s+'wrist'] for s in('l_','r_') if held and s+'hands' not in N]      # a hand that holds something keeps its height
    P0=P.copy();still=np.ptp(P0[:,I],axis=0).max()<.2;hold=[(b.id[s+'wrist'],b.id[q]) for s in('l_','r_') for q in('l_foot','r_foot','l_ball','r_ball')]
    tie_start=.3 if len(P)<40 else .9
    low={n:np.nonzero(k)[0] for n,k in K.items()}
    def settle(h,start=None):
        """Puts one pose on the floor, from the correction of the pose before or from `start`."""
        V=b.pose(P0[h]);far={n:1-so_smooth((V[k,1].min()-floor-NEAR)/(FAR-NEAR)) for n,k in K.items()}      # what the movement itself lifts stays lifted
        g0=so.joints(b,P0[h][None])[0][0]/100;G=[(i,j,g0[i]-g0[j]) for i,j in hold if np.linalg.norm(g0[i]-g0[j])<.19]      # a hand that holds a foot goes on holding it
        home=P0[h,I]+(P[0,I]-P0[0,I] if still and h else 0.)      # a held pose keeps the same correction all the time
        if h:P[h,I]=np.clip(home if still else P0[h,I]+tie_start*(P[h-1,I]-P0[h-1,I]),lo,hi)
        near=P0[h,I]+(P[h-1,I]-P0[h-1,I]) if h else home;tie=.8*min(1,len(P)/60) if h and not still else 0.      # one moment follows from the one before, without changing its mind
        if start is not None:P[h,I]=np.clip(P0[h,I]+start,lo,hi);near=P0[h,I]+start;tie=5.
        e0=g0[ends][:,[0,2]].reshape(-1)
        def touch(p):
            """What is too low or too high in this pose, and how bad the pose is as a whole."""
            V=b.pose(p);I_,d=[],[]
            for n,k in low.items():
                j=k[V[k,1].argmin()];y=V[j,1]-floor-.002
                if y<0:      # the lowest point, and a few more that lie far from it, so that a foot does not just roll over
                    c=[j];B=k[V[k,1]<floor+.002];z=np.linalg.norm(V[B]-V[j],axis=1)
                    while len(c)<4 and z.max()>.03:i=B[z.argmax()];c.append(i);z=np.minimum(z,np.linalg.norm(V[B]-V[i],axis=1))
                    I_+=c;d+=[floor+.002-V[i,1] for i in c]
                elif n in N:
                    w=1. if 'seat' in n or n in always else far[n]
                    if 'knees' in n and n[:2]+'heels' in N and n[:2]+'toes' not in N:y=max(0.,y-.035)      # the back of a straight knee stays a little above the floor
                    if w>0 and y>0:I_.append(j);d.append(-y*w)
            j=V[:,1].argmin()
            if V[j,1]-floor<-.006 and j not in I_:I_.append(j);d.append(floor-V[j,1])      # any other part that went through the floor
            t=so.joints(b,p[None])[0][0]/100;d=np.array(d);r=[d*np.where(d>=0,150.,60.),(e0-t[ends][:,[0,2]].reshape(-1))*6,stiff*.5*(home-p[I]),stiff*tie*(near-p[I]),(g0[free,1]-t[free,1])*25]+[(v-t[i]+t[j])*40 for i,j,v in G]
            return V,I_,d,sum(float(q@q) for q in r)
        p=P[h].copy();seen=[];damp=.5;slow=0;V,I_,d,bad=touch(p)
        for it in range(26):
            if not len(d) or np.abs(d).max()<.0025 or damp>60 or slow>1:break
            for j in seen:      # what was lifted out a moment ago must not go back in
                if j not in I_ and V[j,1]-floor<.008:I_.append(j);d=np.r_[d,max(0.,floor-V[j,1])]
            seen=list(dict.fromkeys([j for j,c in zip(I_,d) if c>=0]+seen))[:24];u=np.where(d>=0,150.,60.)
            e=1e-4;X=np.repeat(p[None],len(I)+1,0);X[np.arange(len(I)),I]+=e;Y=skin(b,X,np.array(I_))[...,1];J=((Y[:-1]-Y[-1])/e).T
            T=so.joints(b,X)[0]/100;t=T[:,ends][...,[0,2]].reshape(len(X),-1);H=((t[:-1]-t[-1])/e).T;ty=T[:,free,1]      # hands, knees and feet stay above the same spot if they can
            A=[J*u[:,None],H*6,np.diag(stiff)*.5,np.diag(stiff)*tie,((ty[:-1]-ty[-1])/e).T*25];r=[d*u,(e0-t[-1])*6,stiff*.5*(home-p[I]),stiff*tie*(near-p[I]),(g0[free,1]-ty[-1])*25]      # always measured from the pose itself, so that nothing drifts away from it
            for i,j,v in G:D=T[:,i]-T[:,j];A.append(((D[:-1]-D[-1])/e).T*40);r.append((v-D[-1])*40)
            A=np.concatenate(A);r=np.concatenate(r)
            while damp<=60:      # a step that makes the pose worse is taken back and tried again shorter
                q=p.copy();q[I]=p[I]+step(np.r_[A,np.eye(len(I))*damp*stiff],np.r_[r,np.zeros(len(I))],np.maximum(lo-p[I],-.3),np.minimum(hi-p[I],.3));new=touch(q)
                if new[3]<bad*.9995:slow=slow+1 if new[3]>bad*.97 else 0;p=q;V,I_,d,bad=new;damp=max(damp/2.5,.3);break
                damp*=3
        P[h]=p
    for h in range(len(P)):settle(h)
    below=lambda:np.array([max(0.,floor-.004-b.pose(p)[:,1].min()) for p in P])
    if len(P)>40:
        from scipy.ndimage import gaussian_filter1d,maximum_filter1d
        calm=lambda P,w=1.3:P0+gaussian_filter1d(P-P0,w,axis=0,mode='nearest')      # no trembling where a part just touches or leaves the floor
        P[:]=calm(P);sink=below()
        for r in range(5):      # where two neighbours found different ways to reach the floor, the smooth middle between them is the new start
            bad=np.nonzero(maximum_filter1d(sink,5)>.005)[0]
            if not len(bad):break
            old,was=P.copy(),sink;C=(P-P0)[:,I].copy()
            for h in bad:settle(h,C[h])
            P[:]=calm(P,.9);sink=below()
            if sink.max()>=was.max():P[:]=old;sink=was;break
    else:sink=below()
    if sink.max()>.003:P[:,b.pid['root_ty']]+=10*(gaussian_filter1d(maximum_filter1d(sink,5),1.2,mode='nearest') if len(P)>40 else sink)      # the little that is left below the floor for a moment in between
    return P
so_smooth=lambda t:np.clip(t,0,1)**2*(3-2*np.clip(t,0,1))
