"""Makes a solved movement look like a person did it. An exercise only says where hands, feet and hips go; here the rest of the body joins in, for every exercise alike:
the shoulder blades follow the arms and start before them, the upper back rounds when reaching and opens when pulling, and the hips shift a little against the weight.
Hands and feet stay exactly where the exercise put them."""
import numpy as np
import solve as so
from solve import unit
smooth=lambda t:np.clip(t,0,1)**2*(3-2*np.clip(t,0,1))
def measured(b,P):
    """What the arms do in each pose, seen from the chest: how high the upper arm is, how far it reaches forward (minus = behind), how stretched the arm is."""
    t,q=so.joints(b,P);g=so.Goals(b,t,q);up=unit(g.W('c_neck')-(g.W('l_upleg')+g.W('r_upleg'))/2);side=unit(g.W('l_uparm')-g.W('r_uparm'));side=unit(side-up*(side*up).sum(1,keepdims=True));front=np.cross(side,up);o={}
    for s,h in(('l_',1.),('r_',-1.)):
        a=unit(g.W(s+'lowarm')-g.W(s+'uparm'));w=g.W(s+'wrist')-g.W(s+'uparm');L=np.linalg.norm(g.W(s+'lowarm')-g.W(s+'uparm'),axis=1)+np.linalg.norm(g.W(s+'wrist')-g.W(s+'lowarm'),axis=1);e=np.linalg.norm(w,axis=1)/L
        o[s]=dict(high=np.arccos(np.clip(-(a*up).sum(1),-1,1)),fore=(a*front).sum(1),reach=(w*front).sum(1)/L,tall=(w*up).sum(1)/L,e=e)
    return o,g
def ahead(v,by=.16):
    """The same course, a little earlier in the lift: the shoulder blade starts before the arm, and comes back last."""
    n=len(v);i=np.arange(n)/(n-1);return np.interp(np.minimum(i*(1+by),1.),i,v)
PULL={'lats','mid_traps','rhomboids','rear_delts','lower_traps'};PRESS={'front_delts','side_delts','upper_chest','lower_chest'}
def effort(b,P,x,free):
    """-1/2 at full stretch … 1/2 fully contracted for a pull, the other way round for a press; and how strongly the trunk joins in (0 when it lies on something)."""
    o,g=measured(b,P);e=(o['l_']['e']+o['r_']['e'])/2;r=np.ptp(e);w=smooth((r-.08)/.25);s=((e.max()+e.min())/2-e)/max(r,1e-3);s=ahead(s,.10)*w;up=unit(g.W('c_neck')-(g.W('l_upleg')+g.W('r_upleg'))/2)[:,1];pull=len(PULL&set(x['main']))>0;press=not pull and len(PRESS&set(x['main']))>0
    return s,(1. if pull else -.35 if press else 0.)*(float(free) if up.min()>.62 else 0.)*x.get('human',1.)*(.4 if x.get('loose') else 1.),o
def refs(b,P,x,free=True):
    """Wanted shoulder blades and back for each pose."""
    o,g=measured(b,P);loose=bool(x.get('loose'));lying=np.abs((unit(g.W('c_neck')-g.W('l_upleg')))[:,1])<.45;out={};pull=[];a=x.get('human',1.)*(.5 if loose else 1.)
    for s in('l_','r_'):
        m=o[s];ry=P[:,b.pid[s+'clavicle_ry']];rz=P[:,b.pid[s+'clavicle_rz']];wy=.34*smooth((m['high']-.75)/1.9);k=a*np.where(lying,.35,.8);works=smooth(np.ptp(m['e'])/.22)      # only an arm that bends or stretches pulls or pushes; hanging arms leave the back alone
        wz=works*(.34*np.clip(m['reach'],0,1)-.30*smooth(-m['fore']/.75));wz=ahead(wz-(wz.max()+wz.min())/2);out[s+'clavicle_ry']=ry+k*np.maximum(ahead(wy)-ry,0)*smooth((wy-.02)/.08);out[s+'clavicle_rz']=rz+k*wz;pull.append(wz)
    pull=(pull[0]+pull[1])/2;high=(smooth((o['l_']['high']-1.2)/1.4)+smooth((o['r_']['high']-1.2)/1.4))/2;high=ahead(high-high.min());c=a*np.where(lying,.25,1.)
    out['spine_bend1']=P[:,b.pid['spine_bend1']]+c*(.45*pull-.09*high);out['spine_bend0']=P[:,b.pid['spine_bend0']]+c*.16*pull;s,w,_=effort(b,P,x,free);out['spine_bend1']=out['spine_bend1']-.26*w*s;out['spine_bend0']=out['spine_bend0']-.10*w*s;tall=np.clip((o['l_']['tall']+o['r_']['tall'])/2,0,1);
    if w>0:
        for q in 'lr':out[q+'_clavicle_ry']=out[q+'_clavicle_ry']-.22*w*s*np.max(tall);out[q+'_clavicle_rz']=out[q+'_clavicle_rz']-.16*w*s
    return out,g,-.20*w*s
def even(P,w=2.2):
    """Joint settings averaged over a few poses in time, so that an elbow or a wrist does not flick over near a stretched arm. The ends stay."""
    n=len(P)
    if n<20:return P
    P=np.unwrap(P,axis=0);i=np.arange(n);o=np.empty_like(P)
    for j in range(n):r=min(j,n-1-j,6);g=np.exp(-.5*((i[j-r:j+r+1]-j)/w)**2);o[j]=(g/g.sum())@P[j-r:j+r+1]
    return o
def calm(p,top=.0028):
    """A path in the room without sudden changes of speed (metres from pose to pose): only the poses around a flick are moved."""
    p=p.copy()
    if len(p)<20:return p
    for _ in range(4000):
        c=(p[:-2]+p[2:])/2-p[1:-1];hot=np.linalg.norm(c,axis=1)*2>top
        if not hot.any():break
        w=hot.astype(float);w=np.maximum(w,np.maximum(np.r_[0,w[:-1]],np.r_[w[1:],0])*.6);p[1:-1]+=.5*w[:,None]*c
    return p
LIMBS=(('',('spine_','neck_bend','head_bend'),('c_neck','c_head')),('l_',('clavicle','uparm','elbow','lowarm','wrist'),('l_lowarm','l_wrist','l_middle1')),('r_',('clavicle','uparm','elbow','lowarm','wrist'),('r_lowarm','r_wrist','r_middle1')),('l_',('upleg','knee','lowleg','foot'),('l_lowleg','l_foot')),('r_',('upleg','knee','lowleg','foot'),('r_lowleg','r_foot')))
def settle(b,P,top=5.):
    """An arm or leg that comes out of being fully stretched would have to bend very fast at first. It eases out of it over a few poses instead (top = largest change of speed in mm per pose)."""
    P=np.unwrap(P,axis=0);groups=[([i for q,i in b.pid.items() if i<P.shape[1] and q.startswith(s) and any(w in q for w in k)],[b.id[j] for j in J]) for s,k,J in LIMBS]
    for _ in range(80):
        t,_=so.joints(b,P);rest=True
        for I,J in groups:
            p=t[:,J]*10;a=np.linalg.norm(p[:-2]+p[2:]-2*p[1:-1],axis=2).max(1);hot=a>top
            if not hot.any():continue
            rest=False;w=hot.astype(float)
            for _ in range(2):w=np.maximum(w,.7*np.maximum(np.r_[0,w[:-1]],np.r_[w[1:],0]))
            Q=P[:,I];P[1:-1,I]=Q[1:-1]+.5*w[:,None]*((Q[:-2]+Q[2:])/2-Q[1:-1])
        if rest:break
    return P
def livelier(b,P,x,free=True):
    """Solves every pose again with hands, feet and gaze fixed and the shoulder blades and the back following the arms. Gives the poses and what was wanted."""
    E=even(P);two=x.get('one_sided',False);R,g,lean=refs(b,P,x,free);n=len(P);T,Q=so.joints(b,P);G=so.Goals(b,T,Q);T2,Q2=so.joints(b,E);G2=so.Goals(b,T2,Q2);P=E;out=[]
    # against the weight: only when standing on both feet
    pulls=bool(np.any(np.abs(lean)>.02))
    feet=np.stack([G.W(s+'_foot') for s in 'lr']);hipm=(G.W('l_upleg')+G.W('r_upleg'))/2;stands=np.ptp(feet,axis=1).max()<.02 and feet[...,1].max()<.2 and hipm[:,1].min()>.7 and not x.get('loose');hand=(G.W('l_wrist')+G.W('r_wrist'))[:,2]/2
    free=free and stands and unit(G.W('c_neck')-hipm)[:,1].min()>.93;way_=ahead(hand);travel=np.ptp(hand)+np.ptp(G.W('l_wrist')[:,1])      # an upright figure that lifts something: knees soft, a small dip to get going, chest up at the end
    away=-.10*(way_-hand.mean()) if stands else np.zeros(n);u_=np.linspace(0,1,n);join=float(smooth(travel/.35))*x.get('human',1.) if free else 0.;dip=-join*(.012+.010*np.sin(np.pi*np.clip(u_/.55,0,1))**2)
    def side(h,i):
        c,a,f=h.fist();return dict(c=c[i],a=a[i],elbow=h.P('l_lowarm')[i],wrist=h.P('l_wrist')[i],foot=h.P('l_foot')[i],ball=h.P('l_ball')[i],knee=h.P('l_lowleg')[i],mid=h.P('l_middle1')[i])
    L=[{q:calm(h.P(j)) for q,j in(('elbow','l_lowarm'),('knee','l_lowleg'))} for h in((G2,G2.r) if not x.get('cycle') else ())]
    S=[[side(G,i)|dict(elbow=G2.P('l_lowarm')[i],knee=G2.P('l_lowleg')[i],mid=G2.P('l_middle1')[i]),side(G.r,i)|dict(elbow=G2.r.P('l_lowarm')[i],knee=G2.r.P('l_lowleg')[i],mid=G2.r.P('l_middle1')[i])] for i in range(n)]
    for i in range(n if L else 0):
        for s in(0,1):S[i][s].update(elbow=L[s]['elbow'][i],knee=L[s]['knee'][i])
    look=unit(G.W('c_head_null')-G.W('c_neck'));line=unit(G.W('l_upleg')-G.W('r_upleg'));spine=unit(G.W('c_neck')-hipm)
    lean=lean+(-.13*(way_-hand.mean())-join*.035*np.sin(np.pi*np.clip(u_/.9,0,1))**2 if stands else 0.);fw=np.cross(line,spine);spine=unit(spine+np.tan(lean)[:,None]*fw)      # lean > 0 = forward
    # a pull keeps the arms as stretched as before: the hands go on along their way, or, when they hold on to something fixed, the hanging body does
    way=[np.array([S[i][s]['c'] for i in range(n)]) for s in(0,1)];axis=[];follow=[]
    for w in way:d=w[0]-w[-1];axis.append(unit(d));follow.append(pulls and np.linalg.norm(d)>.12)
    hang=pulls and not any(follow) and np.ptp(hipm[:,1])>.15 and np.ptp(feet[...,1],axis=0).min()>.15
    far=[np.linalg.norm(way[0]-G.P('l_uparm'),axis=1),np.linalg.norm(way[1]-G.r.P('l_uparm'),axis=1)];look=unit(look+np.tan(.45*lean)[:,None]*np.cross(line,look))
    for i in range(n):
        ref={k:v[i] for k,v in R.items()}
        if join:
            for m,v in(('spine_bend1',-.10*join*(smooth(u_[i]/.8)-.5)),('spine_bend0',-.04*join*(smooth(u_[i]/.8)-.5))):ref[m]=ref[m]+v
            for s in 'lr':ref[s+'_clavicle_rz']=ref[s+'_clavicle_rz']-.10*join*smooth(u_[i]/.6);ref[s+'_clavicle_ry']=ref[s+'_clavicle_ry']+.05*join*np.sin(np.pi*u_[i])
        for m in(so.MID+so.MORE):ref.setdefault(m,float(P[i][b.pid[m]]))
        for m in so.SIDE:
            for s in 'lr':ref.setdefault(s+'_'+m,float(P[i][b.pid[s+'_'+m]]))
        if not two:
            for m in so.SIDE:ref[m]=ref['l_'+m]
        def want(g):
            m=(g.W('l_upleg')+g.W('r_upleg'))/2;sunk=(m-(hipm[i]+[0,dip[i],away[i]]))*[0,1,0] if hang else 0.
            for j,(h,w) in enumerate(((g,S[i][0]),(g.r,S[i][1])) if two else ((g,S[i][0]),)):
                c,a,f=h.fist();d=c-w['c']
                if follow[j]:l=(d*axis[j]).sum(-1,keepdims=True);h.add(d-l*axis[j],40);h.add(l,2);h.add(np.linalg.norm(c-h.P('l_uparm'),axis=-1,keepdims=True)-far[j][i],30);d=l*axis[j]
                else:
                    h.add(d,40);d=0.
                    if hang:h.add(np.linalg.norm(c-h.P('l_uparm'),axis=-1,keepdims=True)-far[j][i],30)
                h.add(a-w['a'],4);h.add(h.P('l_wrist')-w['wrist']-d,14);h.add(h.P('l_middle1')-w['mid']-d,14);h.add(h.P('l_lowarm')-w['elbow']-d,9);h.add(h.P('l_foot')-w['foot']-sunk,30);h.add(h.P('l_ball')-w['ball']-sunk,30);h.add(h.P('l_lowleg')-w['knee']-sunk,6)
            g.add((m-(hipm[i]+[0,dip[i],away[i]]))*([1,.08,1] if hang else [1,1,1]),25);g.add(unit(g.W('l_upleg')-g.W('r_upleg'))-line[i],10);g.add(unit(g.W('c_neck')-m)-spine[i],12);g.add(unit(g.W('c_head_null')-g.W('c_neck'))-look[i],5)
        out.append(so.solve(b,want,P[i],ref,12,two=two))
    t=so.times(n);out=np.array(out);out=settle(b,out) if n>40 and not x.get('cycle') and not x.get('loose') else out;return out,lambda k:{q:float(np.interp(k,t,v)) for q,v in R.items()}|({q[2:]:float(np.interp(k,t,v)) for q,v in R.items() if q[:2]=='l_'} if not two else {})
