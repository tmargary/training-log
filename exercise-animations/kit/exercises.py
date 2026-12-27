"""Every exercise is one short function. k runs from 0 (start) to 1 (end of the lift). Numbers are metres and radians;
x = to the side, y = up, z = forward. Only the left side is described; the right side mirrors it.
    g.hips g.trunk g.head g.foot g.hand g.elbow   where the body should be
    gear(k,at)                                    what stands around it, placed with at('l_wrist') and friends"""
import numpy as np
from math import sin,cos,pi
IN,OUT,FWD,UP=(-1,0,0),(1,0,0),(0,0,1),(0,1,0)      # where the thumb points: overhand, underhand, neutral
E={}
def exercise(main,help=(),view=35,work=1.,back=2.,**kw):
    """work and back = seconds of the lifting and the lowering half; starts_up = the lift begins at the top (k = 1 is the bottom); view = degrees around the figure, 0 = front, 180 = behind."""
    def reg(f):E[f.__name__]=dict(fn=f,main=main,help=list(help),view=view,work=work,back=back,**kw);return f
    return reg
bar=lambda c,half,r=.014,m='steel':('rod',(c[0]-half,c[1],c[2]),(c[0]+half,c[1],c[2]),r,m)
def barbell(c,plate=.225,half=1.0):
    y,z=c[1:];return[bar(c,half)]+[('rod',(s*.70,y,z),(s*.745,y,z),plate,'plate') for s in(1,-1)]+[('rod',(s*.75,y,z),(s*.79,y,z),plate*.8,'plate') for s in(1,-1)]
def dumbbells(at):
    o=[]
    for s in 'lr':
        c,a=at('fist_'+s);p=lambda t:tuple(c+a*t);o+=[('rod',p(-.075),p(.075),.014,'steel')]+[('rod',p(q*.07),p(q*.135),.047,'plate') for q in(1,-1)]
    return o
def flat_bench(y,z0,z1,w=.14):return[('box',(0,y-.035,(z0+z1)/2),(w*2,.07,abs(z1-z0)),'pad'),('box',(0,(y-.07)/2,z0+.12*np.sign(z1-z0)),(.07,y-.07,.07),'frame'),('box',(0,(y-.07)/2,z1-.12*np.sign(z1-z0)),(.07,y-.07,.07),'frame'),('box',(0,.02,z0+.12*np.sign(z1-z0)),(.42,.04,.07),'frame'),('box',(0,.02,z1-.12*np.sign(z1-z0)),(.42,.04,.07),'frame')]
def stack(x,z,lift,y0=.12):
    """Weight stack: the plates in use go up by lift."""
    return[('box',(x,1.06,z+.13),(.09,2.12,.07),'frame'),('box',(x,.03,z),(.42,.06,.5),'frame')]+[('box',(x,y0+.032*i+(lift if i>4 else 0),z),(.24,.028,.11),'plate') for i in range(12)]+[('rod',(x+s*.07,.06,z),(x+s*.07,2.1,z),.008,'steel') for s in(1,-1)]
arm=lambda a,r,y,z:(y-r*cos(a),z+r*sin(a))

@exercise(['lats'],['rotator_cuff','rear_delts','biceps','brachialis','mid_traps','lower_traps'],view=215,sit=True,ref=lambda k:{'clavicle_ry':.35*(1-k),'clavicle_rz':-.1*k})
def lat_pd(g,k):
    g.hips(.55,0);g.trunk(.08+.13*k);g.foot(.17,.40);g.hand(.37,1.62-.49*k,.12+.02*k,IN);g.elbow(.35,-1,-.15,w=.7)
def lat_pd_gear(k,at):
    c,_=at('fist_l');y,z=c[1:];return[bar((0,y,z),.42)]+[('rod',(s*.42,y,z),(s*.53,y-.05,z),.014,'steel') for s in(1,-1)]+[('rod',(0,y,z),(0,2.2,.16),.004,'cable'),('rod',(-.22,at('knee')+.055,.33),(.22,at('knee')+.055,.33),.05,'pad')]+flat_bench(at('seat'),-.16,.24)+stack(0,.80,1.62-y)

@exercise(['lats','mid_traps'],['rear_delts','biceps','lower_traps','rotator_cuff'],view=130,sit=True,ref=lambda k:{'clavicle_rz':.2-.45*k})
def seated_row(g,k):
    g.hips(.42,0);g.trunk(-.12+.16*k);g.foot(.13,.70,.17,pitch=.95,turn=.05);g.hand(.075,.79-.05*k,.62-.32*k,(0,1,.15));g.elbow(.35,-1,-.2,w=1.)
def seated_row_gear(k,at):
    c,a=at('fist_l');y,z=c[1:];return[('rod',tuple(at('fist_'+s)[0]-a*.06),tuple(at('fist_'+s)[0]+a*.06),.015,'steel') for s in 'lr']+[('rod',(-.06,y,z+.05),(.06,y,z+.05),.01,'steel'),('rod',(0,y,z+.05),(0,.72,1.22),.004,'cable'),('slab',(0,.27,.865),(.46,.03,.30),-.95,'frame'),('box',(0,.10,.90),(.08,.20,.08),'frame'),('box',(0,.02,.9),(.42,.04,.3),'frame')]+flat_bench(at('seat'),-.2,.34)+stack(0,1.22,.62-z)

@exercise(['lower_chest','upper_chest'],['front_delts','triceps'],view=60,lying=-pi/2,sit=True,ref=lambda k:{'clavicle_rz':-.12},starts_up=True)
def bench(g,k):
    g.hips(.52,0);g.trunk(pi/2);g.head(pi/2-.05);g.foot(.24,.36,turn=.3);g.hand(.40,1.10-.30*k,-.50+.13*k,IN);g.elbow(.75,-.2,.65,w=1.2)
def bench_gear(k,at):
    c,_=at('fist_l');b=at('under');return barbell((0,*c[1:]))+flat_bench(b,.10,-.86)+[('box',(s*.58,.5,-.62),(.06,1.0,.06),'frame') for s in(1,-1)]+[('box',(0,.03,-.62),(1.22,.06,.06),'frame')]

@exercise(['front_delts','side_delts'],['triceps','upper_traps','upper_chest'],view=25,ref=lambda k:{'clavicle_ry':.1+.3*k})
def standing_db_ohp(g,k):
    g.hips(.90,0);g.trunk(.03);g.foot(.15,.0);g.hand(.36-.15*k,1.50+.42*k,.05-.03*k,IN);g.elbow(.9,-.5,.3,w=1.)
standing_db_ohp_gear=lambda k,at:dumbbells(at)

@exercise(['biceps'],['brachialis','brachioradialis','forearm_flexors'],view=35)
def barbell_curl(g,k):
    a=.30+2.0*k;g.hips(.90,0);g.trunk(.02);g.foot(.14,.0);g.upperarm(.10,-1,-.02+.16*k);g.forearm(0,-cos(a),sin(a),w=4);g.handx(.23);g.thumb(*OUT)
barbell_curl_gear=lambda k,at:barbell((0,*at('fist_l')[0][1:]),.15,.85)

@exercise(['quads','glutes'],['hamstrings','adductors','erectors','calves'],view=55,work=1.2,ref=lambda k:{'clavicle_rz':-.2},starts_up=True)
def squat(g,k):
    q=k*k*(3-2*k)*.3+k*.7;g.hips(.90-.44*q,-.02-.24*q);g.trunk(-.10-.52*q);g.head(-.05-.2*q);g.foot(.20,.02,turn=.4);g.knee(.35);s=g.P('c_spine3');n=g.P('c_neck');u=n-s;u=u/np.linalg.norm(u,axis=-1,keepdims=True);b=np.cross(np.array([1.,0,0]),u)
    c,a,f=g.fist();t=n+u*-.015-b*.095;g.add(c-(t*[0,1,1]+[.36,0,0]),30);g.add(a-[-1,0,0],3);g.elbow(.1,-1,-.35,w=1.)
squat_gear=lambda k,at:barbell((0,*at('fist_l')[0][1:]))

@exercise(['hamstrings','glutes'],['erectors','lats','forearm_flexors'],view=125,work=1.2,starts_up=True)
def rdl(g,k,z=.13):
    a=.05+1.15*k;g.hips(.90-.07*k,-.02-.20*k);g.trunk(-a);g.head(-a*.75);g.foot(.12,.0,turn=.1);s=g.P('l_uparm');c,t,f=g.fist();g.add((c-[.26,0,z+.02*k])[...,[0,2]],30);g.add((c-s)[...,1]+.585,30);g.add(t-[-1,0,0],4);g.elbow(1,0,-.4,w=.5)
rdl_gear=lambda k,at:barbell((0,*at('fist_l')[0][1:]))

@exercise(['triceps'],['forearm_extensors'],view=70)
def pushdown(g,k):
    a=1.95-1.75*k;g.hips(.89,-.05);g.trunk(-.12);g.foot(.12,-.03);g.upperarm(.16,-1,.24);g.forearm(-.1,-cos(a),sin(a),w=5);g.handx(.17);g.thumb(*IN)
def pushdown_gear(k,at):
    c,_=at('fist_l');return[bar((0,*c[1:]),.24),('rod',(0,*c[1:]),(0,2.05,.42),.004,'cable'),('rod',(-.02,2.05,.46),(.02,2.05,.46),.045,'steel')]+stack(0,.74,1.22-c[1])

@exercise(['side_delts'],['upper_traps','front_delts','rotator_cuff'],view=20,ref=lambda k:{'clavicle_ry':.12*k})
def db_lat_raise(g,k):
    a=.12+1.42*k;g.hips(.90,0);g.trunk(-.03);g.foot(.12,.0);g.upperarm(sin(a),-cos(a),.12);g.forearm(sin(a+.02),-cos(a+.02),.28);g.thumb(0,.15,1)
db_lat_raise_gear=lambda k,at:dumbbells(at)

@exercise(['quads'],[],view=60,sit=True)
def leg_extension(g,k):
    a=.05+1.45*k;kn=np.array([.12,.60,.40]);d=np.array([0,-cos(a),sin(a)]);g.hips(.60,0);g.trunk(.22);g.head(.1);g.add(g.P('l_lowleg')-kn,14);f=g.P('l_foot');u=f-g.P('l_lowleg');g.add(u/np.linalg.norm(u,axis=-1,keepdims=True)-d,14);t=g.P('l_ball')-f;g.add(t/np.linalg.norm(t,axis=-1,keepdims=True)-np.array([0,-.2*cos(a)+.7*sin(a),cos(a)*.95+.2*sin(a)]),4);g.hand(.31,.62,.08,FWD,w=25,turn=2,straight=.6);g.elbow(.5,0,-1,w=.8)
def leg_extension_gear(k,at):
    a=.05+1.45*k;c=at('l_foot');s=at('seat');d=np.array([0,-cos(a),sin(a)]);n=np.array([0,sin(a),cos(a)]);p=c-d*.05+n*.105;v=np.array([.27,.58,.42]);e=v+d*.36
    return[('rod',(-.2,p[1],p[2]),(.2,p[1],p[2]),.045,'pad')]+[('rod',(q*.24,v[1],v[2]),(q*.24,p[1],p[2]),.018,'frame') for q in(1,-1)]+[('rod',(-.29,v[1],v[2]),(-.21,v[1],v[2]),.022,'steel'),('rod',(.21,v[1],v[2]),(.29,v[1],v[2]),.022,'steel'),('box',(0,s-.035,.12),(.42,.07,.46),'pad'),('slab',(0,s+.36,at('back')-.035),(.40,.66,.07),-.22,'pad'),('box',(0,.27,.0),(.08,s*2-.65,.08),'frame'),('box',(0,.02,.05),(.5,.04,.8),'frame')]+[('rod',(q*.31,.62,-.02),(q*.31,.62,.18),.014,'steel') for q in(1,-1)]

@exercise(['biceps','brachialis','brachioradialis'],['forearm_extensors'],view=30)
def hammer_curl(g,k):
    a=.15+2.05*k;g.hips(.90,0);g.trunk(.02);g.foot(.14,.0);g.upperarm(.20,-1,-.02+.14*k);g.forearm(.17,-cos(a),sin(a));g.thumb(0,sin(a),cos(a))
hammer_curl_gear=lambda k,at:dumbbells(at)

@exercise(['lats'],['biceps','brachialis','rotator_cuff','rear_delts','lower_traps'],view=205,ref=lambda k:{'clavicle_ry':.35*(1-k),'clavicle_rz':-.1*k})
def pull_up(g,k):
    y=.99+.47*k;g.hips(y,-.03-.04*k);g.trunk(.05+.12*k);g.foot(.08,-.22,y=y-.90+.13,pitch=-.7,turn=.05,w=12);g.hand(.36,2.08,.12,IN);g.elbow(.35,-1,-.1,w=.7)
pull_up_gear=lambda k,at:[bar((0,*at('fist_l')[0][1:]),.62,.016)]+[('box',(s*.62,1.06,.12),(.07,2.12,.07),'frame') for s in(1,-1)]+[('box',(s*.62,.03,.12),(.07,.06,.9),'frame') for s in(1,-1)]

@exercise(['calves'],[],view=125)
def calf(g,k):
    p=.25-.85*k;g.hips(.965+.085*k,-.01);g.trunk(.0);g.add(g.P('l_ball')-[.11,.121,.10],25);d=g.P('l_foot')-g.P('l_ball');g.add(d/np.linalg.norm(d,axis=-1,keepdims=True)-np.array([0,.36*cos(p)-.93*sin(p),-(.93*cos(p)+.36*sin(p))]),8);g.upperarm(.22,-1,0);g.forearm(.17,-1,.12);g.thumb(0,.1,1)
calf_gear=lambda k,at:dumbbells(at)+[('box',(0,.05,.16),(.56,.10,.24),'frame')]

@exercise(['upper_chest'],['front_delts','triceps','lower_chest'],view=28,tilt=.42,sit=True,lying=-.9,starts_up=True)
def incline_db(g,k):
    g.hips(.50,0);g.trunk(.95);g.head(.85);g.foot(.22,.42,turn=.3);g.hand(.20+.17*k,1.34-.30*k,-.33+.06*k,IN);g.elbow(.85,-.6,.3,w=1.2)
def incline_db_gear(k,at):
    s=at('seat');h=at('c_spine1');n=np.array([0,cos(.95-pi/2+pi/2),0]);u=np.array([0,cos(.95),-sin(.95)]);b=np.array([0,-sin(.95),-cos(.95)]);c=np.array([0,.50,0])+u*.42+b*.155
    return dumbbells(at)+[('box',(0,s-.035,.13),(.32,.07,.36),'pad'),('slab',tuple(c),(.30,.84,.07),-.95,'pad'),('box',(0,(s-.07)/2,.12),(.07,s-.07,.07),'frame'),('box',(0,.24,-.42),(.07,.48,.07),'frame'),('box',(0,.02,-.15),(.08,.04,.9),'frame'),('box',(0,.02,.25),(.42,.04,.07),'frame'),('box',(0,.02,-.56),(.42,.04,.07),'frame')]

@exercise(['glutes'],['hamstrings','quads','adductors'],view=70,lying=-pi/2,sit=True)
def hip_thrust(g,k):
    y=.27+.24*k;g.hips(y,-.0);t=.95+.62*k;g.trunk(t);g.head(t-.75-.05*k);g.foot(.17,.47,y=.014,turn=.25);g.kneex(.19);g.hand(.33,y+.152,.03,IN,w=25,straight=.4);g.elbow(.8,-.1,-.5,w=.6)
hip_thrust_gear=lambda k,at:barbell((0,*at('fist_l')[0][1:]))+[('box',(0,.21,-.50),(1.1,.42,.34),'pad')]

# ---- machines
U=lambda a:np.array([0,cos(a),-sin(a)])            # up along a trunk that leans back by a
F_=lambda a:np.array([0,sin(a),cos(a)])            # out of its chest
pt=lambda *v:tuple(float(x) for x in np.sum(v,0))
def seat(at,z0=-.16,z1=.24,w=.40):
    s=at('seat');return[('box',(0,s-.035,(z0+z1)/2),(w,.07,z1-z0),'pad'),('box',(0,(s-.07)/2,.02),(.08,s-.07,.08),'frame'),('box',(0,.02,.0),(.46,.04,.60),'frame')]
def handles(at,axis=(1,0,0),half=.07):
    a=np.array(axis,float);return[('rod',pt(at('fist_'+q)[0],-a*half),pt(at('fist_'+q)[0],a*half),.015,'steel') for q in 'lr']
def levers(at,pivot,out=.10,axis=(1,0,0),plates=0.):
    """An arm from each handle to its turning point (given for the left side)."""
    o=[];n=np.array([-1,1,1]);p=np.array(pivot,float)
    for q in 'lr':
        m=1 if q=='l' else n;c=at('fist_'+q)[0];e=c+np.array(axis,float)*out*m;o+=([('rod',pt(c),pt(e),.015,'steel')] if out else [])+[('rod',pt(e),pt(p*m),.022,'frame')]
        if plates:h=e*.45+p*m*.55;d=np.array([.07,0,0])*(1 if q=='l' else -1);o+=[('rod',pt(h),pt(h,d),plates,'plate')]
    return o
post=lambda x,z,h,w=.07:[('box',(s*x,h/2,z),(w,h,w),'frame') for s in((1,-1) if x else (1,))]
base=lambda x,z:[('box',(0,.03,z),(2*x+.07,.06,.07),'frame')]

@exercise(['quads','glutes'],['hamstrings','adductors'],view=62,sit=True,lying=-.8,work=1.2,starts_up=True)
def leg_press(g,k):
    d=np.array([0,sin(.8),cos(.8)]);L=.795-.36*k;c=np.array([.15,.42,0])+d*L;g.hips(.42,0);g.trunk(.72);g.head(.45);g.foot(.15,c[2],c[1]-.074,turn=.12,pitch=pi/2+.8);g.kneex(.17+.06*k,6);g.hand(.31,.38,.05,FWD,w=20,turn=2,straight=.6);g.elbow(.6,-.3,-.8,w=.6)
def leg_press_gear(k,at):
    d=np.array([0,sin(.8),cos(.8)]);t=np.array([0,cos(.8),-sin(.8)]);c=at('l_foot')*[0,1,1]+d*.10+t*.06;h=np.array([0,.42,0]);o=[at('back:-.02:.70:.40'),('slab',pt(c),(.56,.035,.40),-(pi/2+.8),'frame')]
    for s in(1,-1):
        x=np.array([s*.36,0,0]);o+=[('rod',pt(h-t*.12+d*.25,x),pt(h-t*.12+d*1.35,x),.022,'steel'),('rod',pt(c+d*.24,x*.6),pt(c+d*.24,x*1.35),.02,'steel'),('rod',pt(c+d*.24,x*1.1),pt(c+d*.24,x*1.38),.15,'plate'),('rod',(s*.31,.38,-.05),(s*.31,.38,.15),.014,'steel')]
        e=h-t*.12+d*1.3+x;o+=[('box',(s*.36,float(e[1])/2,float(e[2])),(.06,float(e[1]),.06),'frame'),('box',(s*.36,.03,.42),(.07,.06,1.5),'frame')]
    return o+[('box',(0,.03,-.28),(.79,.06,.07),'frame'),('box',(0,.17,-.10),(.08,.34,.08),'frame')]

@exercise(['calves'],[],view=70,sit=True)
def seated_calf(g,k):
    p=.30-.85*k;g.hips(.56,0);g.trunk(-.03);g.add(g.P('l_ball')-[.11,.121,.47],25);d=g.P('l_foot')-g.P('l_ball');g.add(d/np.linalg.norm(d,axis=-1,keepdims=True)-np.array([0,.36*cos(p)-.93*sin(p),-(.93*cos(p)+.36*sin(p))]),8);g.kneex(.12);g.fistat(g.P('l_lowleg')+np.array([.02,.165,-.05]),20);g.thumb(*IN,w=2);g.elbow(.5,-1,-.3,w=.6)
def seated_calf_gear(k,at):
    n=at('l_lowleg');y,z=n[1]+.115,n[2]-.07;return seat(at)+[('rod',(-.24,y,z),(.24,y,z),.048,'pad'),('rod',(-.24,y+.075,z+.02),(.24,y+.075,z+.02),.014,'steel'),('box',(0,.05,.53),(.5,.10,.22),'frame')]+[('rod',(s*.27,y,z),(s*.27,.42,.86),.02,'frame') for s in(1,-1)]+[('rod',(s*.27,y,z),(s*.27,y+.075,z+.02),.016,'frame') for s in(1,-1)]+post(.27,.86,.44)+base(.27,.86)+[('rod',(-.10,.60,.68),(.10,.60,.68),.13,'plate')]

def fly(g,a,lift=-.10,bend=.38):
    """Arms open by a (0 = straight ahead, 1.5 = out to the side), elbows softly bent."""
    g.upperarm(sin(a),lift,cos(a));g.forearm(sin(a-bend),lift*.6,cos(a-bend))
@exercise(['lower_chest','upper_chest'],['front_delts'],view=25,sit=True,ref=lambda k:{'clavicle_rz':-.15+.25*k})
def pec_deck(g,k):g.hips(.52,0);g.trunk(.05);g.foot(.18,.42);fly(g,1.45-1.22*k);g.thumb(*UP)
def pec_deck_gear(k,at):
    o=seat(at)+[at('back:.02:.62:.30')]+post(0,-.30,1.95)+[('box',(0,1.92,-.12),(.30,.07,.44),'frame')]
    for q,s in(('l',1),('r',-1)):c=at('fist_'+q)[0];o+=[('rod',pt(c,(0,-.09,0)),pt(c,(0,.10,0)),.016,'steel'),('rod',pt(c,(0,.10,0)),(float(c[0]),1.80,float(c[2])),.02,'frame'),('rod',(float(c[0]),1.80,float(c[2])),(s*.14,1.80,.02),.022,'frame'),('rod',(s*.14,1.80,.02),(s*.14,1.92,.02),.022,'frame')]
    return o

@exercise(['rear_delts'],['mid_traps','rotator_cuff','side_delts'],view=150,sit=True,ref=lambda k:{'clavicle_rz':.12-.30*k})
def rev_pec(g,k):g.hips(.52,0);g.trunk(-.04);g.foot(.18,.42);fly(g,.18+1.32*k,-.06,.12);g.thumb(*UP)
def rev_pec_gear(k,at):
    o=seat(at,-.2,.16)+[at('chest:.18:.50:.24')]+post(0,.44,1.95)+[('box',(0,1.92,.24),(.30,.07,.46),'frame'),('rod',(0,.95,.20),(0,.95,.44),.02,'frame')]
    for q,s in(('l',1),('r',-1)):c=at('fist_'+q)[0];o+=[('rod',pt(c,(0,-.09,0)),pt(c,(0,.10,0)),.016,'steel'),('rod',pt(c,(0,.10,0)),(float(c[0]),1.80,float(c[2])),.02,'frame'),('rod',(float(c[0]),1.80,float(c[2])),(s*.14,1.80,.02),.022,'frame'),('rod',(s*.14,1.80,.02),(s*.14,1.92,.02),.022,'frame')]
    return o

@exercise(['hamstrings'],['calves'],view=104,tilt=.0,sit=True)
def leg_curl(g,k):
    a=1.38-1.72*k;kn=np.array([.12,.62,.40]);g.hips(.62,0);g.trunk(.18);g.head(.06);g.add(g.P('l_lowleg')-kn,14);g.shin(0,-cos(a),sin(a));g.toes(0,-.25*cos(a)+.95*sin(a),.95*cos(a)+.25*sin(a),w=3);g.hand(.31,.66,.10,FWD,w=25,turn=2,straight=.6);g.elbow(.5,0,-1,w=.8)
def leg_curl_gear(k,at):
    c=at('l_foot');v=np.array([0,.60,.42]);u=c*[0,1,1]-v;u=u/np.linalg.norm(u);n=np.array([0,-u[2],u[1]]);n=n if n@[0,-1,-1]>0 else -n;p=c*[0,1,1]-u*.05+n*.095;o=seat(at,-.2,.13)+[at('back:.02:.66:.38'),('rod',(-.2,float(p[1]),float(p[2])),(.2,float(p[1]),float(p[2])),.045,'pad'),('rod',(-.2,at('knee')+.05,.32),(.2,at('knee')+.05,.32),.045,'pad')]
    for q in(1,-1):o+=[('rod',(q*.25,.60,.42),(q*.25,float(p[1]),float(p[2])),.018,'frame'),('rod',(q*.21,.60,.42),(q*.29,.60,.42),.022,'steel'),('rod',(q*.31,.66,.0),(q*.31,.66,.20),.014,'steel'),('rod',(q*.20,float(p[1]),float(p[2])),(q*.25,float(p[1]),float(p[2])),.018,'frame')]
    return o

@exercise(['lower_chest','upper_chest'],['front_delts','triceps'],view=60,lying=-pi/2,sit=True,ref=lambda k:{'clavicle_rz':-.12})
def iso_lateral_press(g,k):
    g.hips(.52,0);g.trunk(pi/2);g.head(pi/2-.05);g.foot(.24,.36,turn=.3);g.hand(.40-.08*k,.80+.29*k,-.38-.08*k,IN);g.elbow(.75,-.2,.65,w=1.2)
iso_lateral_press_gear=lambda k,at:flat_bench(at('under'),.10,-.86)+levers(at,(.56,.72,-1.18),.14,plates=.17)+post(.56,-1.18,.74)+base(.56,-1.18)

@exercise(['lower_chest','upper_chest'],['front_delts','triceps'],view=48,sit=True,ref=lambda k:{'clavicle_rz':-.12+.15*k})
def machine_press(g,k):
    g.hips(.55,0);g.trunk(.10);g.foot(.18,.42);g.hand(.37-.10*k,.93+.02*k,.16+.34*k,IN);g.elbow(.9,-.45,-.1,w=1.)
machine_press_gear=lambda k,at:seat(at)+[at('back:.02:.70:.34')]+levers(at,(.50,1.86,.02),.12)+[('box',(0,1.88,.0),(1.07,.07,.07),'frame')]+post(0,-.28,1.92)+[('box',(0,1.88,-.14),(.07,.07,.30),'frame')]

@exercise(['upper_chest'],['lower_chest','front_delts','triceps'],view=48,tilt=.25,sit=True,ref=lambda k:{'clavicle_rz':-.12+.12*k})
def incline_machine(g,k):
    g.hips(.50,0);g.trunk(.62);g.head(.45);g.foot(.20,.44);b=np.array([.38,.97,-.03]);c=b+np.array([-.10,.27,.20])*k;g.hand(*c,IN);g.elbow(.9,-.6,.1,w=1.)
incline_machine_gear=lambda k,at:seat(at,-.12,.26)+[at('back:.05:.74:.34')]+levers(at,(.56,1.18,-.80),.16,plates=.17)+post(.56,-.80,1.2)+base(.56,-.80)+[('box',(0,.32,-.34),(.07,.64,.07),'frame'),('box',(0,.03,-.40),(.07,.06,.8),'frame')]

@exercise(['lats','mid_traps'],['rear_delts','biceps','rotator_cuff','lower_traps'],view=140,sit=True,ref=lambda k:{'clavicle_rz':.2-.45*k})
def machine_row(g,k):
    g.hips(.55,0);g.trunk(-.05);g.foot(.20,.40);g.hand(.21+.05*k,.95-.04*k,.58-.36*k,(0,1,.1));g.elbow(.35,-1,-.2,w=1.)
machine_row_gear=lambda k,at:seat(at,-.2,.18)+[at('chest:.17:.48:.26'),('rod',(0,.90,.20),(0,.90,.66),.02,'frame')]+post(0,.66,.95)+handles(at,(0,1,.1))+levers(at,(.36,.16,.62),.0)+[('box',(0,.10,.64),(.79,.07,.07),'frame')]

@exercise(['front_delts','side_delts'],['triceps','upper_traps','upper_chest'],view=35,sit=True,ref=lambda k:{'clavicle_ry':.05+.3*k})
def machine_ohp(g,k):
    g.hips(.55,0);g.trunk(.08);g.foot(.20,.42);g.hand(.36-.08*k,1.17+.42*k,.08-.05*k,IN);g.elbow(.9,-.6,.2,w=1.)
machine_ohp_gear=lambda k,at:seat(at)+[at('back:.02:.72:.34')]+levers(at,(.50,1.10,-.62),.12)+post(.50,-.62,1.12)+base(.50,-.62)+[('box',(0,1.08,-.62),(1.0,.07,.07),'frame'),('box',(0,.55,-.36),(.07,1.1,.07),'frame')]

@exercise(['quads','glutes'],['hamstrings','adductors'],view=62,work=1.2,starts_up=True)
def hack_squat(g,k):
    a=.50;A=np.array([.15,.26,.42]);h=A-F_(a)*.20+U(a)*(.775-.40*k);g.hips(h[1],h[2]);g.trunk(a);g.head(a-.15);g.foot(.15,A[2],A[1]-.074,turn=.25,pitch=.30);g.kneex(.19+.06*k,6);g.fistat(g.P('l_uparm')+np.array([.09,.02,.17]),25);g.thumb(0,.7,-.4,w=1.5,straight=.4);g.elbow(.5,-1,.1,w=.8)
def hack_squat_gear(k,at):
    a=.50;o=[at('live:back:.0:.66:.36'),('slab',(0,.17,.50),(.62,.035,.42),-.30,'frame'),('box',(0,.08,.52),(.10,.16,.10),'frame')];f=F_(a);u=U(a);b=np.array([0,.30,.18])-f*.30
    for q,s in(('l',1),('r',-1)):
        c,x=at('l_uparm' if s>0 else 'r_uparm'),np.array([s*.30,0,0]);o+=[('rod',pt(c,u*.105,-f*.07,(-s*.03,0,0)),pt(c,u*.105,f*.09,(-s*.03,0,0)),.04,'pad'),('rod',pt(at('fist_'+q)[0],-f*.02-u*.07),pt(at('fist_'+q)[0],f*.02+u*.07),.014,'steel'),('rod',pt(b,x),pt(b+u*1.55,x),.022,'steel'),('box',(s*.30,.80,float((b+u*1.5)[2])),(.06,1.60,.06),'frame'),('box',(s*.30,.03,-.25),(.07,.06,1.3),'frame')]
    return o+[('box',(0,.03,.38),(.67,.06,.07),'frame')]

def hip_machine(g,a):
    s,c=sin(a),cos(a);g.hips(.55,0);g.trunk(.22);g.head(.05);g.thigh(s,.0,c);g.shin(.0,-1,.12);g.toes(.35*s+.05,-.36,.93);g.hand(.31,.60,-.02,FWD,w=20,turn=2,straight=.5);g.elbow(.5,0,-1,w=.8)
def hip_machine_gear(at,side):
    o=seat(at,-.2,.12)+[at('back:.16:.70:.26')]
    for q,s in(('l',1),('r',-1)):
        h,n,f=at(q+'_upleg'),at(q+'_lowleg'),at(q+'_foot');d=n-h;d=d/np.linalg.norm(d);x=np.array([d[2],0,-d[0]])*s*side;p=n-d*.05+x*.10;o+=[('rod',pt(p,(0,-.10,0)),pt(p,(0,.09,0)),.04,'pad'),('rod',pt(p,(0,-.10,0)),(float(p[0]),.36,float(p[2])),.018,'frame'),('rod',(float(p[0]),.36,float(p[2])),(s*.06,.36,.02),.022,'frame'),('rod',(s*.31,.60,-.12),(s*.31,.60,.08),.014,'steel')]
    return o
@exercise(['adductors'],[],view=38,tilt=.42,sit=True)
def hip_adduction(g,k):hip_machine(g,.80-.66*k)
hip_adduction_gear=lambda k,at:hip_machine_gear(at,-1)
@exercise(['side_glutes','glutes'],['outer_thigh'],view=140,tilt=.2,sit=True)
def hip_abduction(g,k):hip_machine(g,.12+.66*k)
hip_abduction_gear=lambda k,at:hip_machine_gear(at,1)

@exercise(['glutes'],['hamstrings','quads','adductors'],view=70,lying=-pi/2,sit=True)
def hip_thrust_machine(g,k):hip_thrust(g,k)
def hip_thrust_machine_gear(k,at):
    h=(at('l_upleg')+at('r_upleg'))/2;c=at('fist_l')[0];y,z=float(c[1])+.040,float(c[2])+.012;return[('box',(0,.21,-.50),(.9,.42,.34),'pad'),('rod',(-.26,y,z),(.26,y,z),.05,'pad')]+[('rod',(s*.26,y,z),(s*.52,y,z),.018,'steel') for s in(1,-1)]+[('rod',(s*.52,y,z),(s*.52,.30,-.95),.024,'frame') for s in(1,-1)]+[('rod',(s*.54,y*.75+.075,z*.75-.2375),(s*.62,y*.75+.075,z*.75-.2375),.19,'plate') for s in(1,-1)]+post(.52,-.95,.32)+base(.52,-.95)

# ---- cables, bars, dumbbells
def pulley(p):return[('rod',(p[0]-.02,p[1],p[2]),(p[0]+.02,p[1],p[2]),.04,'steel')]
@exercise(['lower_chest','upper_chest'],['front_delts'],view=22,ref=lambda k:{'clavicle_rz':-.15+.3*k})
def cable_fly(g,k):g.hips(.89,-.03);g.trunk(-.14);g.head(-.05);g.foot(.12,-.02);fly(g,1.42-1.12*k,-.30-.25*k,.35);g.thumb(0,1,.2,w=2)
def cable_fly_gear(k,at):
    o=base(.98,-.12)
    for q,s in(('l',1),('r',-1)):
        c,p=at('fist_'+q)[0],(s*.94,1.78,-.12);o+=handles(lambda n,c=c:(c,0),(0,1,0),.055)[:1]+[('rod',pt(c),p,.004,'cable')]+pulley(p)+[('box',(s*.98,.98,-.12),(.07,1.96,.07),'frame'),('box',(s*.98,.03,-.12),(.07,.06,.7),'frame')]
    return o

@exercise(['rear_delts','rotator_cuff'],['mid_traps','side_delts','biceps'],view=145,ref=lambda k:{'clavicle_rz':.15-.4*k})
def face_pull(g,k):
    g.hips(.90,-.04);g.trunk(.05);g.foot(.13,-.02);g.hand(.06+.20*k,1.45+.10*k,.55-.42*k,(-.2,.9,-.5+.1*k),turn=2.5);g.elbow(1,.05-.1*k,-.2,w=1.5)
def face_pull_gear(k,at):
    a=np.array([0,1.52,float(at('fist_l')[0][2])+.16+.10*k]);o=[('rod',pt(a),(0,1.66,1.08),.004,'cable')]+pulley((0,1.66,1.10))+stack(0,1.24,.36*k)
    for q in 'lr':c=at('fist_'+q)[0];o+=[('rod',pt(a),pt(c),.010,'pad'),('rod',pt(c),pt(c,(c-a)/np.linalg.norm(c-a)*.06),.017,'pad')]
    return o

@exercise(['triceps'],['forearm_extensors'],view=108,ref=lambda k:{'clavicle_ry':.3})
def oh_ext(g,k):
    b=2.95-1.85*k;g.hips(.89,-.02);g.trunk(-.22);g.head(-.12);g.foot(.13,-.04);g.upperarm(.22,.90,.42);g.forearm(-.10,sin(b),cos(b));g.thumb(-.3,sin(b-pi/2)*-1,cos(b-pi/2)*-1,w=1.5)
def oh_ext_gear(k,at):
    l,r=at('fist_l')[0],at('fist_r')[0];m=(l+r)/2;p=np.array([0,1.15,-1.05]);d=(p-m)/np.linalg.norm(p-m);a=m+d*.14;return[('rod',pt(a),pt(p),.004,'cable')]+pulley(p)+[('rod',pt(a),pt(l),.010,'pad'),('rod',pt(a),pt(r),.010,'pad')]+stack(0,-1.18,.38*k)

@exercise(['biceps'],['brachialis','brachioradialis','forearm_flexors'],view=35)
def ez_curl(g,k):
    a=.30+2.0*k;g.hips(.90,0);g.trunk(.02);g.foot(.14,.0);g.upperarm(.10,-1,.10+.06*k);g.forearm(-.02,-cos(a),sin(a),w=4);g.handx(.20);g.thumb(1,sin(a)*.45,cos(a)*.45,w=3)
def ez_curl_gear(k,at):
    l,al=at('fist_l');r,ar=at('fist_r');y,z=l[1:];o=[]
    for c,a,s in((l,al,1),(r,ar,-1)):i,e=c-a*.055,c+a*.055;o+=[('rod',pt(i),pt(e),.014,'steel'),('rod',pt(i),(0,float(i[1]),float(i[2])),.014,'steel'),('rod',pt(e),(s*.30,y,z),.014,'steel'),('rod',(s*.30,y,z),(s*.60,y,z),.014,'steel'),('rod',(s*.44,y,z),(s*.48,y,z),.12,'plate')]
    return o

@exercise(['biceps'],['brachialis','brachioradialis','forearm_flexors'],view=32)
def db_curl(g,k):
    a=.20+2.05*k;g.hips(.90,0);g.trunk(.02);g.foot(.14,.0);g.upperarm(.24,-1,-.02+.14*k);g.forearm(.22,-cos(a),sin(a));t=min(1,k*2.2);g.thumb(.15+.85*t,0,1-t,w=3)
db_curl_gear=lambda k,at:dumbbells(at)

@exercise(['lats','mid_traps'],['rear_delts','biceps','rotator_cuff','erectors'],view=128,ref=lambda k:{'clavicle_rz':.15-.4*k})
def bent_barbell_row(g,k):
    a=1.05;g.hips(.82,-.20);g.trunk(-a);g.head(-a*.8);g.foot(.14,.0,turn=.15);u,f=U(-a),F_(-a);s=np.array([0,.82,-.20])+u*.47;top=s-np.array([0,.555,-.04]);end=np.array([0,.82,-.20])+u*.15+f*.17;c=top+(end-top)*k;g.hand(.30,c[1],c[2],IN,w=30,straight=1.);g.elbow(.45,.6,-1,w=1.)
bent_barbell_row_gear=lambda k,at:barbell((0,*at('fist_l')[0][1:]))

def shrug(g,k,x,z,t):
    g.hips(.90,0);g.trunk(.0);g.foot(.13,.0);g.add(g.P('l_uparm')[...,1]-(1.405+.075*k),25);g.add(g.fist()[0][...,[0,2]]-[x,z],20);g.forearm((x-.21)*1.2,-1,z*.9,w=3);g.thumb(*t)
sh=lambda k:{'clavicle_ry':.45*k}
@exercise(['upper_traps'],['mid_traps','forearm_flexors'],view=155,ref=sh)
def db_shrug(g,k):shrug(g,k,.27,.02,(0,.1,1))
db_shrug_gear=lambda k,at:dumbbells(at)
@exercise(['upper_traps'],['mid_traps','forearm_flexors'],view=150,ref=sh)
def barbell_shrug(g,k):shrug(g,k,.24,.14,IN)
barbell_shrug_gear=lambda k,at:barbell((0,*at('fist_l')[0][1:]))

@exercise(['hamstrings','glutes'],['erectors','lats','forearm_flexors'],view=125,work=1.2,starts_up=True)
def db_rdl(g,k):
    rdl(g,k,.165)
db_rdl_gear=lambda k,at:dumbbells(at)

@exercise(['lats'],['biceps','brachialis','rotator_cuff','rear_delts','mid_traps','lower_traps'],view=205,sit=True,ref=lambda k:{'clavicle_ry':.35*(1-k),'clavicle_rz':-.1*k})
def neutral_pd(g,k):
    g.hips(.55,0);g.trunk(.10+.16*k);g.foot(.17,.40);g.hand(.10,1.62-.52*k,.14+.12*k,(0,.1,1),straight=.5);g.elbow(.45,-1,.25,w=.8)
def neutral_pd_gear(k,at):
    y,z=at('fist_l')[0][1:];return handles(at,(0,0,1),.06)+[('rod',(-.10,y+.0,z+.06),(0,y+.10,z),.010,'steel'),('rod',(.10,y,z+.06),(0,y+.10,z),.010,'steel'),('rod',(0,y+.10,z),(0,2.2,.16),.004,'cable'),('rod',(-.22,at('knee')+.055,.33),(.22,at('knee')+.055,.33),.05,'pad')]+flat_bench(at('seat'),-.16,.24)+stack(0,.80,1.62-y)

# ---- body weight
@exercise(['erectors'],['glutes','hamstrings'],view=108,tilt=.42,lying=.8)
def back_ext(g,k):
    d=np.array([0,.707,.707]);A=np.array([.12,.36,-.56]);h=A+d*.822;p=2.15-1.36*k;g.hips(h[1],h[2]);g.trunk(-p);g.head(-p);g.foot(.12,A[2],A[1]-.074,turn=.05,pitch=-.785);u,f=g.body();g.fistat(g.P('c_neck')*[0,1,1]-u*.13+f*.17+np.array([.075,0,0]),20);g.elbow(1,0,0,w=1.);g.thumb(-.4,.6,.2,w=.8,straight=.4)
def back_ext_gear(k,at):
    d=np.array([0,.707,.707]);n=np.array([0,-.707,.707]);A=np.array([0,.36,-.56]);h=A+d*.822;x=np.array([.20,0,0]);p=h-d*.17+n*.145;q=A+d*.06-n*.095;c=A-d*.105+n*.07
    return[('slab',pt(p),(.40,.26,.07),.785,'pad'),('rod',pt(q,-x),pt(q,x),.045,'pad'),('slab',pt(c),(.42,.03,.30),.785,'frame'),('rod',pt(c),pt(p,-d*.1,n*.03),.028,'frame'),('box',(0,.30,float(p[2])-.02),(.07,.60,.07),'frame'),('box',(0,.03,-.20),(.07,.06,1.0),'frame'),('box',(0,.03,.26),(.50,.06,.07),'frame'),('box',(0,.03,-.68),(.50,.06,.07),'frame')]

def prone(g,a,z=-1.26):
    """A straight body on the toes, tilted by a."""
    d=np.array([0,sin(a),cos(a)]);A=np.array([.08,.190,z]);h=A+d*.835;g.hips(h[1],h[2]);g.trunk(-(pi/2-a));g.head(-(pi/2-a)+.1);g.add(g.P('l_foot')-A,25);g.add(g.P('l_ball')-A-np.array([.0,-.132,.050]),20);g.shin(0,-sin(a),-cos(a),w=4)
@exercise(['lower_chest','upper_chest'],['triceps','front_delts','abs'],view=48,tilt=.05,lying=pi/2-.2,flat=True,starts_up=True)
def push_up(g,k):prone(g,.315-.255*k);g.palm(.27,.04,y=.048);g.elbow(.75,.5,-.65,w=1.)
push_up_gear=lambda k,at:[]
@exercise(['abs'],['obliques','front_delts','glutes','quads'],view=62,tilt=.03,lying=pi/2-.1,work=1.6,back=1.6)
def plank(g,k):prone(g,.112+.010*k);g.add(g.P('l_lowarm')-[.19,.066,.02],25);g.add(g.P('l_wrist')-[.13,.052,.28],14);g.thumb(0,1,0,w=2,straight=1.)
plank_gear=lambda k,at:[]

@exercise(['abs'],['hip_flexors','obliques'],view=52,ref=lambda k:{'clavicle_ry':.33,'spine_bend0':.18*k,'spine_bend1':.18*k})
def knee_raise(g,k):
    a=.10+1.75*k;g.hips(.99+.01*k,-.02+.05*k);g.trunk(.05+.10*k);g.thigh(.12,-cos(a),sin(a));g.shin(.02,-cos(.05*k-.10),-.10+.05*k);g.toes(.05,-.75,.6,w=2);g.hand(.33,2.08,.10,IN)
knee_raise_gear=lambda k,at:pull_up_gear(k,at)

@exercise(['front_delts','side_delts'],['triceps','upper_traps','upper_chest'],view=30,sit=True,ref=lambda k:{'clavicle_ry':.05+.3*k})
def db_ohp(g,k):
    g.hips(.52,0);g.trunk(.10);g.foot(.20,.42);g.hand(.37-.13*k,1.14+.42*k,.05-.02*k,IN);g.elbow(.9,-.6,.2,w=1.)
db_ohp_gear=lambda k,at:seat(at)+[at('back:.02:.66:.32')]+dumbbells(at)
