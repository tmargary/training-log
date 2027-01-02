"""Any position of the body from directions instead of places: for yoga, stretches, floor work and athletic movements.
    pose('id', dict(up=…, l=dict(T=…, S=…), …), to=dict(…))
The first dict is the start, `to` holds what is different at the end. Without `to` the figure holds the position and breathes.
    up     direction of the spine            line   direction from the right hip to the left one ((1,0,0) = facing forward)
    sh     the same for the shoulders        look   direction of the head from the neck
    z, x   where the hips are; y as well if the figure is not standing or lying on the floor by itself
    bend   how round the back is (minus = arched), lean = curved to the left side
    l r b  left side, right side, both: T thigh, S shin, F foot (heel to ball), A upper arm, B forearm, H hand, N thumb side,
           G=('l_foot',(x,y,z)) the hand holds that part of the body, K the same for the ankle; l_ = own side, r_ = the other one; the place is where the part is plus (x,y,z),
           (own=1: arms seen from the chest instead of the room), and places: foot ball knee elbow wrist fist. x points outwards on both sides.
A figure without any places in it is put on the floor (or on floor=height) by itself."""
import json,os;from pathlib import Path
from library import *
import exercises as X,solve as so
from solve import unit,joints
PACE={} if os.environ.get('NO_PACE') or not Path(__file__).with_name('pace.json').exists() else json.loads(Path(__file__).with_name('pace.json').read_text())      # when which part happens, measured by prepare/pace.py
ROLES=json.load(open(Path(__file__).with_name('roles.json')))
MUSCLES=dict(shoulders=['front_delts','side_delts'],glutes=['glutes'],core=['abs','obliques'],quads=['quads'],triceps=['triceps'],upperBack=['mid_traps','rear_delts'],hamstrings=['hamstrings'],lowerBack=['erectors'],chest=['lower_chest','upper_chest'],lats=['lats'],calves=['calves'],biceps=['biceps','brachialis'],forearms=['forearm_flexors'],adductors=['adductors'])
def trained(id):
    """Main and helping muscles from the app's list."""
    r=ROLES.get(id,{});return [m for a,w in r.items() if w>=1 for m in MUSCLES[a]],[m for a,w in r.items() if w<1 for m in MUSCLES[a]]
PLACE=dict(foot='l_foot',ball='l_ball',knee='l_lowleg',elbow='l_lowarm',wrist='l_wrist')
SEG=dict(T=('l_upleg','l_lowleg',14),S=('l_lowleg','l_foot',12),F=('l_foot','l_ball',4),A=('l_uparm','l_lowarm',10),B=('l_lowarm','l_wrist',10),H=('l_wrist','l_middle1',4))
def merge(a,b):
    o={k:(dict(v) if isinstance(v,dict) else v) for k,v in a.items()}
    for s in 'lr':
        if s in o and 'b' in b:o[s]={n:v for n,v in o[s].items() if n not in b['b']}      # what is said about both sides later counts more than what was said about one side before
    for k,v in b.items():o[k]={**o.get(k,{}),**v} if isinstance(v,dict) else v
    return o
def sides(p):
    """Written out for both sides."""
    o={k:v for k,v in p.items() if k not in 'lrb'};c=p.get('b',{});o['l'],o['r']={**c,**p.get('l',{})},{**c,**p.get('r',{})};return o
ZERO=('bend','lean','lift','back','own')
def misses(b,m):
    """Which place is missed by how much (mm)."""
    x=m['x'];o={}
    for i in range(0,len(m['P']),3):
        k=so.times(len(m['P']))[i];p=x['at'](k);t,q=joints(b,m['P'][i:i+1]);g=so.Goals(b,t,q);h=(g.P('l_upleg')+g.P('r_upleg'))[0]/2
        if p.get('firm'):
            for n,j in(('y',1),('z',2)):
                if p.get(n) is not None:o.setdefault('hips '+n,[]).append(abs(h[j]-p[n]))
        for s in 'lr':
            for n,v in p[s].items():
                if v is not None and (n in PLACE or n=='fist' and not p[s].get('_moving')):e=g if s=='l' else g.r;o.setdefault(s+' '+n,[]).append(np.linalg.norm((e.fist()[0] if n=='fist' else e.P(PLACE[n]))[0]-A_(v,float)))
    return ' '.join(f'{n}:{max(v)*1000:.0f}' for n,v in o.items() if max(v)>.03)
def between(a,b,k):
    if a is True:return a
    if a is None or b is None:return a if k<.5 else b
    a,b=A_(a,float),A_(b,float);return a+(b-a)*k
def grips(v):return [] if v is None else [(v[0],v[1] if len(v)>1 else (0,0,0),1.)] if isinstance(v[0],str) else v
CHAINS=(('ABHN',('elbow','wrist','fist')),('TSF',('foot','ball','knee')))
def blend(p,q,k):
    o={}
    for n in p.keys()|q.keys():
        a,b=p.get(n),q.get(n)
        if n in 'lr':o[n]=blend(a,b,k)
        elif n in 'GK':o[n]=[(i,f,c*(1-k)) for i,f,c in grips(a)]+[(i,f,c*k) for i,f,c in grips(b)]
        elif n in ZERO:o[n]=between(a or 0.,b or 0.,k)
        elif n in PLACE or n=='fist':
            if a is not None and b is not None:
                o[n]=between(a,b,k)
                if n=='fist' and .02<k<.98 and np.linalg.norm(A_(a,float)-A_(b,float))>.05:o['_moving']=1.     # on the way, the exact path does not matter
            elif k<.02 or k>.98:o[n]=a if k<.5 else b      # let go of (or reached) at once: the directions carry on from there
        else:o[n]=between(b if a is None else a,a if b is None else b,k)
    return o
def filled(b,K,start):
    """Where one key position holds a hand or foot in place and another one only gives directions, the directions of the first are measured, so that there is something to blend."""
    for s in 'lr':
        for D,Q in CHAINS:
            has=[{n for n in Q if p[s].get(n) is not None} for _,p in K];dirs=[{n for n in D if p[s].get(n) is not None} for _,p in K]
            own=[p[s].get('own',0.) if D[0]=='A' else 0. for _,p in K];mixed=any(o!=own[0] for o in own)
            if not mixed and (all(h==has[0] for h in has) and all(d==dirs[0] for d in dirs) or not any(dirs)):continue
            for (k,p),o in zip(K,own):
                if '_t' not in p:
                    x=so.path(b,lambda g,_:goals(g,p),1,lambda _:shape(p),0.,False,True,True,start)[0];t,q=joints(b,x[None]);p['_t']=so.Goals(b,t,q)
                g=p['_t'] if s=='l' else p['_t'].r
                for n in D:
                    if p[s].get(n) is not None and not(mixed and o):continue
                    if n=='N':f=unit(g.P('l_middle1')-g.P('l_wrist'));a=g.P('l_index1')-g.P('l_pinky1');v=unit(a-f*(a*f).sum(-1,keepdims=True))[0]
                    else:v=unit(g.P(SEG[n][1])-g.P(SEG[n][0]))[0]
                    if o and not mixed:continue
                    p[s][n]=tuple(v)
                if mixed:p[s]['own']=0.
    for _,p in K:p.pop('_t',None)
def shape(s,breath=0.):
    """Roundness of the back and position of the shoulder blades."""
    o={'spine_bend0':float(s.get('bend',0.))/2-breath/2,'spine_bend1':float(s.get('bend',0.))/2-breath,'spine_lean0':float(s.get('lean',0.))/2,'spine_lean1':float(s.get('lean',0.))/2}
    for n in 'lr':o[n+'_clavicle_ry']=float(s[n].get('lift',s.get('lift',0.)))+1.6*breath;o[n+'_clavicle_rz']=float(s[n].get('back',s.get('back',0.)))
    return o
def swap(p):
    """The same position with left and right exchanged."""
    p=sides(p);m=lambda v:(-v[0],*v[1:]);o=dict(p);o['l'],o['r']=dict(p['r']),dict(p['l'])
    for n in('up','look'):
        if n in p:o[n]=m(p[n])
    for n in('line','sh'):
        if n in p:o[n]=(p[n][0],-p[n][1],-p[n][2])
    o['full']=True
    if 'x' in p:o['x']=-p['x']
    if 'lean' in p:o['lean']=-p['lean']
    return o
def goals(g,p):
    l,r=g.W('l_upleg'),g.W('r_upleg');m=(l+r)/2;g.add(unit(l-r)-unit(A_(p.get('line',(1,0,0)),float)),12);g.spine(*p.get('up',(0,1,0)),w=14);g.look(*p.get('look',p.get('up',(0,1,0))),w=4)
    has=lambda *N:any(p[s].get(n) is not None for s in 'lr' for n in N);soft=has('foot','ball','knee') or has('wrist','elbow','fist') and p.get('hang');w=7 if soft and not p.get('firm') else 24 if soft else 20      # hands and feet that have a place win, the hips give way
    g.add(m[...,2:]-p.get('z',0.),w);g.add(m[...,:1]-p.get('x',0.),w)
    if p.get('y') is not None:g.add(m[...,1:2]-p['y'],w)
    s=p.get('sh')
    if s is not None:g.add(unit(g.W('l_uparm')-g.W('r_uparm'))-unit(A_(s,float)),12)
    sx=unit(g.W('l_uparm')-g.W('r_uparm'));su=unit(g.W('c_neck')-m);sf=np.cross(sx,su)
    for s,q in((g,p['l']),(g.r,p['r'])):
        o=q.get('own',0.);mx=A_([1.,1,1]) if s is g else A_([-1.,1,1])
        q={n:(A_(v,float)*(1-o)+o*((v[0]*sx*mx[0]+v[1]*su+v[2]*sf)*mx) if o and v is not None and n in 'ABHN' else v) for n,v in q.items()}
        held={n:min(1.,sum(c for *_,c in grips(q.get(n)))) for n in 'GK'};held['']=0.
        for n,v in q.items():
            if n in 'GK':
                for i,f,c in grips(v):
                    d=(s.fist()[0] if n=='G' else s.P('l_foot'))-s.spot(i)-A_(f,float);s.add(d,26) if c>.98 else s.add(d*c*26/14,14)      # on the way there, the exact place does not matter
                continue
            if v is None or n in ZERO or n=='_moving':continue
            if n in SEG:a,b,w=SEG[n];w*=1-.9*held['G' if n in 'AB' else 'K' if n in 'TS' else '']**2;d=unit(s.P(b)-s.P(a));s.add(d-unit(A_(v,float)),w)
            elif n=='N':
                f=unit(s.P('l_middle1')-s.P('l_wrist'));a=s.P('l_index1')-s.P('l_pinky1');a=unit(a-f*(a*f).sum(-1,keepdims=True));s.add(a-unit(A_(v,float)),3)
            elif n=='fist':s.add(s.fist()[0]-A_(v,float),14 if q.get('_moving') else 32)
            else:s.add(s.P(PLACE[n])-A_(v,float),32)
        if 'B' in q and 'H' not in q:s.add(unit(s.P('l_middle1')-s.P('l_wrist'))-unit(s.P('l_wrist')-s.P('l_lowarm')),1.6)
def turned(b,line,up):
    """Setting of the whole body that points the hips and the spine the right way, to start the search from."""
    I=[b.pid['root_r'+a] for a in 'xyz'];g=np.linspace(-pi,pi,12,endpoint=False);G=np.array(np.meshgrid(g,g,g)).reshape(3,-1).T
    def cost(G):
        p=np.repeat(b.zero[None],len(G),0);p[:,I]=G;t,_=joints(b,p);l,r,n=(t[:,b.id[q]] for q in('l_upleg','r_upleg','c_neck'));return ((unit(l-r)-unit(A_(line,float)))**2).sum(1)+((unit(n-(l+r)/2)-unit(A_(up,float)))**2).sum(1)+.002*np.abs(G).sum(1)
    x=G[cost(G).argmin()];s=.3
    for _ in range(12):D=np.array(np.meshgrid(*[[-s,0,s]]*3)).reshape(3,-1).T+x;x=D[cost(D).argmin()];s*=.62
    return dict(zip(('root_rx','root_ry','root_rz'),x))
def pose(id,a,to=None,gear=None,main=None,help=None,view=60,via=(),loop=None,**kw):
    """via = [(k, what is different there), …] positions in between; loop = [(part of the round, what is different there), …] with cycle=seconds for a movement that goes round."""
    tm,th=trained(id);start=lambda b:turned(b,a.get('line',(1,0,0)),a.get('up',(0,1,0)));done=[]
    if loop:K=[(k,d if d.get('full') else sides(merge(a,d))) for k,d in loop];K=K+[(1+K[0][0],K[0][1])]
    else:K=[(0.,sides(a))]+[(k,sides(merge(a,d))) for k,d in via]+([(1.,to if to.get('full') else sides(merge(a,to)))] if to else [(1.,sides(a))])
    if loop and gear:round_=gear;gear=lambda k,at:round_(X.even(k),at)      # wheels, steps and ropes follow the same even clock as the body
    t_floor=kw.get('floor',0.);ease=(lambda t:t*t*(3-2*t)) if loop and not kw.pop('even',False) else (lambda t:t)
    def at_(k):
        if loop:
            k=X.even(k)
            if k<K[0][0]:k+=1
        for (i,p),(j,q) in zip(K,K[1:]):
            if k<=j+1e-9:return blend(p,q,ease((k-i)/(j-i)))
        return K[-1][1]
    if t_floor is None:
        for _,p in K:p['hang']=True
    def fn(g,k):goals(g,at_(k))
    def ref(k):return shape(at_(k),0. if to or loop else .03*k)
    def begin(b):
        s=start(b)
        if not done:filled(b,K,s);done.append(1)
        return s
    t=dict(work=1.8,back=1.6,hold=1.2 if to else .3,rest=.3,loose=True);t.update(kw);t.setdefault('floor',0.);h=t['floor'];t['floor']=(lambda k:h(X.even(k))) if callable(h) and loop else h;t.setdefault('flat',True);pc=None if loop else PACE.get('repdb-'+id)
    if pc:
        w=lambda k,g=np.linspace(0,1,len(pc['k'])),v=np.array(pc['k']):float(np.interp(k,g,v));a0,g0,h0=at_,gear,t['floor'];at_=lambda k:a0(w(k));t.setdefault('poses',pc['poses'])
        if g0:gear=lambda k,at:g0(w(k),at)
        if callable(h0):t['floor']=lambda k:h0(w(k))
    X.E['repdb-'+id if not id.startswith('!') else id[1:]]=dict(fn=fn,main=list(main if main is not None else tm),help=list(help if help is not None else th),view=view,one_sided=True,ref=ref,gear=gear or none,start=begin,at=at_,**t)
