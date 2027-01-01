"""Every exercise is one short function. k runs from 0 (start) to 1 (end of the lift). Numbers are metres and radians;
x = to the side, y = up, z = forward. Only the left side is described; the right side mirrors it.
    g.hips g.trunk g.head g.foot g.hand g.elbow   where the body should be
    gear(k,at)                                    what stands around it, placed with at('l_wrist') and friends"""
import numpy as np
from solve import unit
from levers import ARMS
from math import sin,cos,pi
IN,OUT,FWD,UP=(-1,0,0),(1,0,0),(0,0,1),(0,1,0)      # where the thumb points: overhand, underhand, neutral
E={}
def exercise(main,help=(),view=35,work=1.,back=2.,**kw):
    """work and back = seconds of the lifting and the lowering half; starts_up = the lift begins at the top (k = 1 is the bottom); view = degrees around the figure, 0 = front, 180 = behind;
    one_sided = left (g.…) and right (g.r.…) move on their own; side = 'l' colours only the left side; cycle = seconds of a movement that goes round, such as walking, with even(k) as its clock."""
    def reg(f):E[f.__name__.replace('_','-') if f.__name__.startswith('repdb') else f.__name__]=dict(fn=f,main=main,help=list(help),view=view,work=work,back=back,**kw);return f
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
hip_thrust_gear=lambda k,at:barbell((0,*at('fist_l')[0][1:]))+[('box',(0,.1975,-.50),(1.1,.395,.34),'pad')]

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

@exercise(['calves'],[],view=70,sit=True,room=1.1)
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
    g.hips(.52,0);g.trunk(pi/2);g.head(pi/2-.05);g.foot(.24,.36,turn=.3);g.hand(*ARMS['iso_press'].hold(k),IN);g.elbow(.75,-.2,.65,w=1.2)
iso_lateral_press_gear=lambda k,at:flat_bench(at('under'),.10,-.86)+levers(at,(.56,.72,-1.18),.14,plates=.17)+post(.56,-1.18,.74)+base(.56,-1.18)

@exercise(['lower_chest','upper_chest'],['front_delts','triceps'],view=48,sit=True,ref=lambda k:{'clavicle_rz':-.12+.15*k})
def machine_press(g,k):
    g.hips(.55,0);g.trunk(.10);g.foot(.18,.42);g.hand(*ARMS['machine_press'].hold(k),IN);g.elbow(.9,-.45,-.1,w=1.)
machine_press_gear=lambda k,at:seat(at)+[at('back:.02:.70:.34')]+levers(at,(.50,1.86,.02),.12)+[('box',(0,1.88,.0),(1.07,.07,.07),'frame')]+post(0,-.28,1.92)+[('box',(0,1.88,-.14),(.07,.07,.30),'frame')]

@exercise(['upper_chest'],['lower_chest','front_delts','triceps'],view=48,tilt=.25,sit=True,ref=lambda k:{'clavicle_rz':-.12+.12*k})
def incline_machine(g,k):
    g.hips(.50,0);g.trunk(.62);g.head(.45);g.foot(.20,.44);g.hand(*ARMS['incline_machine'].hold(k),IN);g.elbow(.9,-.6,.1,w=1.)
incline_machine_gear=lambda k,at:seat(at,-.12,.26)+[at('back:.05:.74:.34')]+levers(at,(.56,1.18,-.80),.16,plates=.17)+post(.56,-.80,1.2)+base(.56,-.80)+[('box',(0,.32,-.34),(.07,.64,.07),'frame'),('box',(0,.03,-.40),(.07,.06,.8),'frame')]

@exercise(['lats','mid_traps'],['rear_delts','biceps','rotator_cuff','lower_traps'],view=140,sit=True,ref=lambda k:{'clavicle_rz':.2-.45*k})
def machine_row(g,k):
    g.hips(.55,0);g.trunk(-.05);g.foot(.20,.40);a=ARMS['machine_row'];g.hand(*a.hold(k),a.along((0,1,.19),k));g.elbow(.35,-1,-.2,w=1.)
machine_row_gear=lambda k,at:seat(at,-.2,.18)+[at('chest:.17:.48:.26'),('rod',(0,.90,.20),(0,.90,.66),.02,'frame')]+post(0,.66,.95)+handles(at,(0,1,.1))+levers(at,(.36,.16,.62),.0)+[('box',(0,.10,.64),(.79,.07,.07),'frame')]

@exercise(['front_delts','side_delts'],['triceps','upper_traps','upper_chest'],view=35,sit=True,ref=lambda k:{'clavicle_ry':.05+.3*k})
def machine_ohp(g,k):
    g.hips(.55,0);g.trunk(.08);g.foot(.20,.42);g.hand(*ARMS['machine_ohp'].hold(k),IN);g.elbow(.9,-.6,.2,w=1.)
machine_ohp_gear=lambda k,at:seat(at)+[at('back:.02:.72:.34')]+levers(at,(.50,1.10,-.62),.12)+post(.50,-.62,1.12)+base(.50,-.62)+[('box',(0,1.08,-.62),(1.0,.07,.07),'frame'),('box',(0,.55,-.36),(.07,1.1,.07),'frame')]

@exercise(['quads','glutes'],['hamstrings','adductors'],view=62,work=1.2,starts_up=True)
def hack_squat(g,k,arc=0.):
    a=.50;A=np.array([.15,.26,.42]);w=(.5-k)*2*arc;h=A-F_(a)*(.20+(1-cos(w))*(1. if arc else 0.))+U(a)*(.575+(sin(w) if arc else .20-.40*k));g.hips(h[1],h[2]);g.trunk(a);g.head(a-.15);g.foot(.15,A[2],A[1]-.074,turn=.25,pitch=.30);g.kneex(.19+.06*k,6);g.fistat(g.P('l_uparm')+np.array([.09,.02,.17]),25);g.thumb(0,.7,-.4,w=1.5,straight=.4);g.elbow(.5,-1,.1,w=.8)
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

@exercise(['triceps'],['forearm_extensors'],view=35,one_sided=True,ref=lambda k:{'l_clavicle_ry':.25,'r_clavicle_ry':.25})
def oh_ext(g,k):
    b=3.02-2.02*k;one_leg(g,.835,-.03,-.40,-.16);g.foot(.11,.26,turn=.05);g.r.foot(.11,-.40,y=.085,turn=.05,pitch=-.55)
    for s in both(g):s.upperarm(.17,.86,.56);s.forearm(-.10,sin(b),cos(b));s.thumb(-.3,sin(b-pi/2)*-1,cos(b-pi/2)*-1,w=1.5)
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

# ================= the rest of the main catalogue
A_=np.array
def rel(g,up,front,x):
    """A place that moves with the chest: up and front from the base of the neck, x to the side."""
    u,f=g.body();return g.P('c_neck')*[0,1,1]+u*up+f*front+A_([x,0,0])
def even(k):
    """Clock that runs evenly, for movements that go round (poses are otherwise closer together at both ends)."""
    from solve import SKEW as c;w=.5-sin(np.arcsin(np.clip(1-2*k,-1,1))/3);return ((1+c)-np.sqrt((1+c)**2-4*c*w))/(2*c)
def stand(g,x=.13,lean=0.,y=.90,z=0.,turn=.2):g.hips(y,z);g.trunk(lean);g.head(lean*.6);g.foot(x,0.,turn=turn)
def fists(g,dirn,w=6):
    """Which way the knuckles point, for movements of the wrist."""
    f=g.fist()[2];g.add(f-A_(dirn)/np.linalg.norm(dirn),w)
def reach(g,r,a,x,w=25):
    """Straight arms: hands at distance r from the shoulder, angle a from hanging (0) to forward (1.57) to overhead (3.14)."""
    s=g.P('l_uparm');c=g.fist()[0];g.add((c-s)[...,1:]-r*A_([-cos(a),sin(a)]),w);g.add(c[...,:1]-x,w)
def one_db(c,axis,r=.055,half=.07):
    c,a=A_(c,float),A_(axis,float);a=a/np.linalg.norm(a);return[('rod',pt(c,-a*half),pt(c,a*half),.015,'steel')]+[('rod',pt(c,a*s*half),pt(c,a*s*(half+.075)),r,'plate') for s in(1,-1)]
def kettlebell(at,both=True,q='l',down=(0,-1,0),r=.085):
    """Bell that hangs from the hands (or from one hand) in the direction down."""
    c=(at('fist_l')[0]+at('fist_r')[0])/2 if both else at('fist_'+q)[0];d=A_(down,float);d=d/np.linalg.norm(d);x=A_([1.,0,0]) if both else at('fist_'+q)[1];h=.075 if both else .055;e=c+d*.075;b=c+d*.145
    return[('rod',pt(c,-x*h),pt(c,x*h),.015,'steel'),('rod',pt(c,-x*h),pt(e,-x*h*.8),.013,'steel'),('rod',pt(c,x*h),pt(e,x*h*.8),.013,'steel'),('rod',pt(b,-d*.070),pt(b,d*.070),r,'plate'),('rod',pt(b,-d*.084),pt(b,d*.080),r*.72,'plate')]
def smith(at,z=None):
    y,z_=at('fist_l')[0][1:];z=z_ if z is None else z;return[bar((0,y,z_),.74)]+[('rod',(s*q,y,z_),(s*(q+.045),y,z_),.20,'plate') for s in(1,-1) for q in(.72,)]+[('rod',(s*.62,.05,z),(s*.62,2.1,z),.018,'steel') for s in(1,-1)]+[('box',(s*.62,1.06,z-.16),(.07,2.12,.07),'frame') for s in(1,-1)]+[('box',(s*.62,.03,z),(.07,.06,1.0),'frame') for s in(1,-1)]+[('box',(0,2.09,z-.16),(1.3,.07,.07),'frame')]
def incline_bench(at,a=.95):
    s=at('seat');return[('box',(0,s-.035,.13),(.32,.07,.36),'pad'),at('back:-.02:.68:.30'),('box',(0,(s-.07)/2,.12),(.07,s-.07,.07),'frame'),('box',(0,.22,-.36),(.07,.44,.07),'frame'),('box',(0,.02,-.12),(.08,.04,.86),'frame'),('box',(0,.02,.25),(.42,.04,.07),'frame'),('box',(0,.02,-.52),(.42,.04,.07),'frame')]
def floor_lying(g,y=.118,feet=.40,x=.16):g.hips(y,0);g.trunk(pi/2);g.head(pi/2-.12);g.foot(x,feet,y=.014,turn=.15);g.kneex(x+.03,6)
def flat_arms(g,x=.30,z=-.05):g.palm(x,z,w=20)

@exercise(['abs'],['obliques'],view=70,sit=True,ref=lambda k:{'spine_bend0':.24*k,'spine_bend1':.24*k})
def ab_crunch_machine(g,k):
    g.hips(.55,0);g.trunk(.02-.62*k);g.head(-.05-.75*k);g.foot(.16,.40);g.fistat(rel(g,.02,.16,.20),20);g.thumb(0,.7,-.5,w=1.5,straight=.4);g.elbow(.5,-1,.4,w=.7)
def ab_crunch_machine_gear(k,at):
    o=seat(at)+post(0,-.34,1.45);c=(at('fist_l')[0]+at('fist_r')[0])/2;p=A_([0,1.0,-.28])
    for s in(1,-1):x=A_([s*.30,0,0]);o+=[('rod',pt(p,x),pt(c,x),.02,'frame'),('rod',pt(c,x),pt(at('fist_'+('l' if s>0 else 'r'))[0],(-s*.05,0,0)),.015,'steel')]
    return o+[('rod',(-.30,1.0,-.28),(.30,1.0,-.28),.022,'frame'),('box',(0,.03,-.16),(.07,.06,.4),'frame'),('box',(0,.85,-.24),(.34,.30,.07),'pad')]
@exercise(['calves'],[],view=125)
def bw_calf(g,k):
    p=.0-.62*k;g.hips(.895+.085*k,.01);g.trunk(-.03);g.add(g.P('l_ball')-[.11,.040,.10],25);d=g.P('l_foot')-g.P('l_ball');g.add(d/np.linalg.norm(d,axis=-1,keepdims=True)-A_([0,.36*cos(p)-.93*sin(p),-(.93*cos(p)+.36*sin(p))]),8);g.hand(.20,1.10+.03*k,.44,IN,w=20);g.elbow(.5,-1,0,w=.8)
bw_calf_gear=lambda k,at:[bar((0,*at('fist_l')[0][1:]),.42,.016)]+post(.42,float(at('fist_l')[0][2]),float(at('fist_l')[0][1]))+[('box',(s*.42,.03,.40),(.07,.06,.6),'frame') for s in(1,-1)]
def kneel(g,hy,hz,x=.12,kz=.08):g.hips(hy,hz);g.add(g.P('l_lowleg')-[x,.086,kz],25);g.shin(0,.0,-1,w=6);g.toes(0,-.35,-1,w=2)
@exercise(['abs'],['obliques'],view=75,start={'root_rx':.4,'l_knee_bend':1.5,'r_knee_bend':1.5},ref=lambda k:{'spine_bend0':.08+.24*k,'spine_bend1':.08+.24*k})
def cable_crunch(g,k):
    kneel(g,.475,-.06-.03*k);g.trunk(-.18-.85*k);g.head(-.25-1.05*k);h=g.P('c_head')*[0,1,1];u,f=g.body();g.fistat(h+u*.06+f*.16+A_([.09,0,0]),20);g.thumb(-.2,.8,.3,w=1.,straight=.3);g.elbow(.5,-.6,.6,w=.7)
def cable_crunch_gear(k,at):
    a=(at('fist_l')[0]+at('fist_r')[0])/2;p=A_([0,1.95,.72]);d=(p-a)/np.linalg.norm(p-a);e=a+d*.16;return[('rod',pt(e),pt(p),.004,'cable')]+pulley(p)+[('rod',pt(e),pt(at('fist_'+q)[0]),.010,'pad') for q in 'lr']+stack(0,.86,.30*k)
@exercise(['biceps'],['brachialis','brachioradialis','forearm_flexors'],view=40)
def cable_curl(g,k):barbell_curl(g,k)
def cable_curl_gear(k,at):
    y,z=at('fist_l')[0][1:];return[bar((0,y,z),.30),('rod',(0,float(y),float(z)),(0,.14,.66),.004,'cable'),('rod',(-.02,.12,.68),(.02,.12,.68),.04,'steel')]+stack(0,.80,float(y)-.62)
@exercise(['abs'],['hip_flexors','obliques'],view=50,ref=lambda k:{'clavicle_ry':.12,'spine_bend0':.15*k,'spine_bend1':.15*k})
def captain(g,k):
    a=.08+1.62*k;g.hips(1.05+.02*k,0);g.trunk(.04+.05*k);g.thigh(.10,-cos(a),sin(a));g.shin(.02,-1,-.10);g.toes(.05,-.6,.8,w=2);g.add(g.P('l_lowarm')-[.27,1.29+.03*k,-.02],14);g.hand(.25,1.36+.02*k,.26,UP,w=12)
def captain_gear(k,at):
    o=[at('back:.12:.62:.30'),('box',(0,1.02,-.26),(.08,2.0,.08),'frame'),('box',(0,.03,-.05),(.90,.06,.8),'frame')]
    for q,s in(('l',1),('r',-1)):c=at('fist_'+q)[0];e=at(q+'_lowarm');o+=[('box',(float(e[0]),float(e[1])-.085,.09),(.10,.06,.34),'pad'),('box',(float(e[0]),float(e[1])-.14,-.02),(.05,.05,.52),'frame'),('rod',pt(c,(0,-.10,0)),pt(c,(0,.07,0)),.015,'steel')]
    return o+[('box',(0,1.15,-.27),(.60,.05,.05),'frame')]
def box_seat(y,z=-.30,w=.42,d=.38):return[('box',(0,y-.03,z),(w,.06,d),'pad')]+[('box',(s*(w/2-.04),(y-.06)/2,z+t*(d/2-.04)),(.045,y-.06,.045),'frame') for s in(1,-1) for t in(1,-1)]
@exercise(['quads','glutes'],['hamstrings','adductors'],view=60,work=1.2,starts_up=True)
def chair_squat(g,k):
    q=k;g.hips(.90-.375*q,-.02-.30*q);g.trunk(-.04-.62*sin(pi*min(1,k*.72)));g.head(-.25*sin(pi*k*.72));g.foot(.17,.06,turn=.25);g.knee(.2);g.hand(.11,1.12-.14*sin(pi*k*.72)-.36*k,.36+.0*k,(-.3,1,.2),w=15,turn=2);g.elbow(1,-.6,0,w=.8)
chair_squat_gear=lambda k,at:box_seat(.42,-.36)+[('box',(0,.72,-.545),(.40,.34,.03),'pad')]+[('box',(s*.17,.60,-.545),(.04,.36,.04),'frame') for s in(1,-1)]
@exercise(['lats','biceps'],['brachialis','rotator_cuff','rear_delts','lower_traps'],view=200,ref=lambda k:{'clavicle_ry':.35*(1-k),'clavicle_rz':-.1*k})
def chin_up(g,k):
    y=1.0+.46*k;g.hips(y,-.05-.05*k);g.trunk(.04+.14*k);g.foot(.08,-.24,y=y-.90+.13,pitch=-.7,turn=.05,w=12);g.hand(.19,2.08,.12,OUT);g.elbow(.25,-1,.25,w=.7)
chin_up_gear=lambda k,at:pull_up_gear(k,at)
def pulled(g,k,x,z,thumb,hy=.625,hz=-.30,y0=.235,y1=.815,feet=.13,turn=.12,a=1.0):
    q=k;g.hips(hy+(.90-hy)*q,hz*(1-q)-.01);y=y0+(y1-y0)*q;t=np.arccos(np.clip((y+.560-(hy+(.90-hy)*q))/.505,0,1))*(1-q**5);g.trunk(-t,w=8);g.head(-t*.55);g.foot(feet,.0,y=.008,turn=turn);g.kneex(feet+.01+.05*(1-q),3);g.hand(x,y,z,thumb);g.elbow(1,0,-.3,w=.4)
@exercise(['glutes','hamstrings','erectors'],['quads','lats','upper_traps','forearm_flexors'],view=62,work=1.3)
def conv_dl(g,k):pulled(g,k,.26,.150,IN,y1=.845)
conv_dl_gear=lambda k,at:barbell((0,*at('fist_l')[0][1:]))
@exercise(['glutes','quads'],['hamstrings','erectors','upper_traps','forearm_flexors'],view=55,work=1.3)
def trap_dl(g,k):pulled(g,k,.32,.03,FWD,hy=.575,hz=-.24,y0=.30,y1=.835,feet=.14,a=.75)
def trap_dl_gear(k,at):
    y,z=at('fist_l')[0][1:];y,z=float(y),float(z);h=y-.075;o=[]
    for s in(1,-1):
        x=s*.32;o+=[('rod',(x,y,z-.075),(x,y,z+.075),.015,'steel')]+[('rod',(x,y,z+t*.075),(x,h,z+t*.075),.012,'steel') for t in(1,-1)]+[('rod',(x,h,z+t*.075),(x,h,z+t*.20),.016,'steel') for t in(1,-1)]+[('rod',(x,h,z-.20),(x,h,z+.20),.012,'steel')]+[('rod',(x,h,z+t*.20),(s*.17,h,z+t*.37),.016,'steel') for t in(1,-1)]+[('rod',(x,h,z+t*.20),(s*.52,h,z),.016,'steel') for t in(1,-1)]+[('rod',(s*.52,h,z),(s*.80,h,z),.02,'steel'),('rod',(s*.62,h,z),(s*.665,h,z),.225,'plate'),('rod',(s*.67,h,z),(s*.71,h,z),.18,'plate')]
    return o+[('rod',(-.17,h,z+t*.37),(.17,h,z+t*.37),.016,'steel') for t in(1,-1)]
def prone_incline(g,k,x0,x1,thumb,a=.95,up=.30,back=.12,path=None):
    g.hips(.68,-.30);g.trunk(-a);g.head(-a*.8);g.at('l_ball',.15,.03,-.66);g.toes(0,-.75,.66,w=3);u,f=U(-a),F_(-a);s=A_([0,.68,-.30])+u*.48;lo=s-A_([0,.565,-.02]);hi=lo+A_([0,up,-back]);c=lo+(hi-lo)*k;g.hand(*((x0+(x1-x0)*k,c[1],c[2]) if path is None else path),thumb,w=30);g.elbow(.5,.5,-1,w=.9)
def prone_bench(at,a=.95):
    p=at('chest:-.02:.52:.28');c=A_(p[1]);return[p,('box',(0,float(c[1])/2-.03,float(c[2])-.02),(.07,float(c[1])-.06,.07),'frame'),('box',(0,.02,float(c[2])-.02),(.46,.04,.07),'frame'),('box',(0,.02,float(c[2])-.28),(.07,.04,.6),'frame')]
@exercise(['lats','mid_traps'],['rear_delts','biceps','rotator_cuff'],view=128,start={'root_rx':.9},ref=lambda k:{'clavicle_rz':.2-.45*k})
def cs_row(g,k):prone_incline(g,k,.20,.27,(-.3,0,1))
cs_row_gear=lambda k,at:prone_bench(at)+dumbbells(at)
@exercise(['lats','mid_traps'],['rear_delts','biceps','rotator_cuff'],view=128,start={'root_rx':.9},ref=lambda k:{'clavicle_rz':.2-.45*k})
def plate_tbar(g,k):a=ARMS['plate_tbar'];prone_incline(g,k,.22,.25,a.along((-.15,-.13,1),k),path=a.hold(k))
def plate_tbar_gear(k,at):
    l,r=at('fist_l')[0],at('fist_r')[0];m=(l+r)/2;e=m+A_([0,-.05,.10]);p=A_([0,.16,-.95]);d=(e-p)/np.linalg.norm(e-p);w=e+d*.10;o=prone_bench(at)+handles(at,(0,0,1),.065)
    for s in(1,-1):x=A_([s*.30,0,0]);o+=[('rod',pt(p,x),pt(e,x),.02,'frame'),('rod',pt(e,x),pt(l if s>0 else r,(0,0,.065)),.013,'steel')]
    return o+[('rod',pt(e,(-.42,0,0)),pt(e,(.42,0,0)),.018,'steel')]+[('rod',pt(e,(s*.35,0,0)),pt(e,(s*.41,0,0)),.17,'plate') for s in(1,-1)]+[('box',(0,.08,-.95),(.70,.07,.07),'frame'),('box',(0,.02,-.66),(.07,.04,.6),'frame')]
PRESS=dict(main=['lower_chest','upper_chest'],help=['front_delts','triceps'],lying=-pi/2,sit=True,ref=lambda k:{'clavicle_rz':-.12},starts_up=True)
@exercise(view=60,**PRESS)
def db_floor_press(g,k):floor_lying(g,feet=.42,x=.18);g.hand(.22+.18*k,.72-.325*k,-.49+.06*k,IN);g.elbow(.8,-.3,.6,w=1.2)
db_floor_press_gear=lambda k,at:dumbbells(at)
@exercise(view=60,**PRESS)
def flat_db(g,k):g.hips(.52,0);g.trunk(pi/2);g.head(pi/2-.05);g.foot(.24,.36,turn=.3);g.hand(.20+.20*k,1.10-.29*k,-.50+.09*k,IN);g.elbow(.75,-.2,.65,w=1.2)
flat_db_gear=lambda k,at:dumbbells(at)+flat_bench(at('under'),.10,-.86)
@exercise(view=60,**PRESS)
def smith_flat(g,k):g.hips(.52,0);g.trunk(pi/2);g.head(pi/2-.05);g.foot(.24,.36,turn=.3);g.hand(.40,1.09-.285*k,-.42,IN);g.elbow(.75,-.2,.65,w=1.2)
smith_flat_gear=lambda k,at:smith(at,-.42)+flat_bench(at('under'),.10,-.86)
@exercise(['lower_chest'],['front_delts','triceps','upper_chest'],view=62,lying=-pi/2,sit=True,ref=lambda k:{'clavicle_rz':-.12},starts_up=True)
def decline_bench(g,k):g.hips(.66,0);g.trunk(pi/2+.28);g.head(pi/2+.2);g.kneex(.15,6);g.foot(.15,.55,y=.24,turn=.05,pitch=-.3);g.hand(.40,1.07-.285*k,-.43+.12*k,IN);g.elbow(.75,-.2,.65,w=1.2)
def hooks(at):
    """Rolls that hold the legs: one behind the knees, one in front of the ankles."""
    kn,an=at('l_lowleg')*[0,1,1],at('l_foot')*[0,1,1];v=(an-kn)/np.linalg.norm(an-kn);h=at('l_upleg')*[0,1,1]-kn;c=h/np.linalg.norm(h)+v;a=kn+c/np.linalg.norm(c)*.165;n=A_([0,-v[2],v[1]]);n=n if n[2]>0 else -n;b=an-v*.06+n*.10;return[('rod',pt(a,(-.24,0,0)),pt(a,(.24,0,0)),.045,'pad'),('rod',pt(b,(-.24,0,0)),pt(b,(.24,0,0)),.045,'pad')]
def decline_bench_gear(k,at):
    a=pi/2+.28;h=A_([0,.66,0])-F_(a)*.13;return barbell((0,*at('fist_l')[0][1:]))+[('slab',pt(h+U(a)*.36),(.28,.92,.07),-a,'pad'),*hooks(at),('box',(0,.30,.46),(.06,.60,.06),'frame'),('box',(0,.18,-.56),(.07,.32,.07),'frame'),('box',(0,.03,-.05),(.07,.06,1.1),'frame')]+[('box',(0,.03,z),(.46,.06,.07),'frame') for z in(-.56,.46)]+[('box',(s*.58,.5,-.66),(.06,1.0,.06),'frame') for s in(1,-1)]+[('box',(0,.03,-.66),(1.22,.06,.06),'frame')]
INCL=dict(main=['upper_chest'],help=['front_delts','triceps','lower_chest'],tilt=.30,sit=True,lying=-.9,starts_up=True)
def incline_body(g):g.hips(.50,0);g.trunk(.95);g.head(.85);g.foot(.22,.42,turn=.3)
@exercise(view=40,**INCL)
def incline_barbell(g,k):incline_body(g);g.hand(.38,1.30-.27*k,-.36+.10*k,IN);g.elbow(.85,-.6,.3,w=1.2)
incline_barbell_gear=lambda k,at:barbell((0,*at('fist_l')[0][1:]))+incline_bench(at)
@exercise(view=40,**INCL)
def smith_incline(g,k):incline_body(g);g.hand(.38,1.30-.27*k,-.30,IN);g.elbow(.85,-.6,.3,w=1.2)
smith_incline_gear=lambda k,at:smith(at,-.30)+incline_bench(at)
@exercise(['upper_chest'],['front_delts','lower_chest'],view=28,tilt=.42,sit=True,lying=-.9,starts_up=True)
def incline_db_fly(g,k):incline_body(g);a=.12+1.18*k;g.upperarm(sin(a),cos(a)*.86,cos(a)*.42-.05,w=8);b=a-.30-.25*k;g.forearm(sin(b),cos(b)*.9,cos(b)*.3,w=8);g.thumb(0,-.4,1,w=3)
incline_db_fly_gear=lambda k,at:dumbbells(at)+incline_bench(at)
@exercise(['quads','glutes'],['hamstrings','adductors','erectors'],view=55,work=1.2,ref=lambda k:{'clavicle_rz':-.2},starts_up=True)
def smith_squat(g,k):
    q=k*k*(3-2*k)*.3+k*.7;g.hips(.90-.43*q,-.05-.12*q);g.trunk(-.08-.34*q,w=6);g.head(-.05-.1*q);g.foot(.19,.20,turn=.35);g.knee(.3);g.add(g.P('c_neck')[...,2:]-(.02),25);s=g.P('c_spine3');n=g.P('c_neck');u=n-s;u=u/np.linalg.norm(u,axis=-1,keepdims=True);b=np.cross(A_([1.,0,0]),u);c,a,f=g.fist();t=n+u*-.015-b*.095;g.add(c-(t*[0,1,1]+[.36,0,0]),30);g.add(a-[-1,0,0],3);g.elbow(.1,-1,-.35,w=1.)
smith_squat_gear=lambda k,at:smith(at,-.075)
@exercise(['triceps'],['forearm_extensors'],view=108,ref=lambda k:{'clavicle_ry':.47})
def db_oh_ext(g,k):
    b=3.55-2.05*k;g.hips(.90,0);g.trunk(.0);g.head(-.08);g.foot(.14,.0);g.upperarm(.24,1,.10);g.forearm(-.42,sin(b),cos(b),w=6);g.handx(.045);g.thumb(-.2,0,1,w=1.,straight=.4)
def db_oh_ext_gear(k,at):
    m=(at('fist_l')[0]+at('fist_r')[0])/2;w=(at('l_lowarm')+at('r_lowarm'))/2;d=m-w;d=d/np.linalg.norm(d);n=A_([0,-d[2],d[1]]);n=-n if n[1]>0 else n;return one_db(m+A_([0,-.075,-.035]),(0,1,0),.055,.055)
@exercise(['lats','lower_chest'],['triceps','serratus','upper_chest'],view=78,lying=-pi/2,sit=True,ref=lambda k:{'clavicle_ry':.25*(1-k)})
def db_pullover(g,k):
    g.hips(.52,0);g.trunk(pi/2);g.head(pi/2-.05);g.foot(.24,.36,turn=.3);a=1.45-1.37*k;s=g.P('l_uparm');c=g.fist()[0];g.add((c-s)[...,1:]-.53*A_([cos(a),-sin(a)]),25);g.handx(.045);g.thumb(-.1,-cos(a-1.57),sin(a-1.57),w=1.,straight=.4);g.elbow(1,.2,.2,w=.6)
def db_pullover_gear(k,at):
    m=(at('fist_l')[0]+at('fist_r')[0])/2;s=(at('l_uparm')+at('r_uparm'))/2;d=(m-s)/np.linalg.norm(m-s);return one_db(m+d*.03,d,.06,.06)+flat_bench(at('under'),.10,-.86)
@exercise(['forearm_extensors','brachioradialis'],['biceps','brachialis'],view=32)
def db_reverse_curl(g,k):
    a=.20+1.85*k;stand(g,.14,.02);g.upperarm(.30,-1,.02+.10*k);g.forearm(.22,-cos(a),sin(a));t=min(1,k*2.4);g.thumb(-.1-.9*t,0,1-t,w=4)
db_reverse_curl_gear=lambda k,at:dumbbells(at)
def wrists(g,k,far=0.,b=None,thumb=1,turn=8):
    """The forearms lie on the thighs the whole time, the wrists just past the knees: only the hands move."""
    b=-.75+1.45*k if b is None else b;g.hips(.52,0);g.trunk(-.76);g.head(-.58);g.foot(.17,.42);g.kneex(.17,40);n=g.P('l_lowleg');d=unit(n-g.P('l_upleg'));u=np.cross(d,A_([1.,0,0]));u=unit(u);e,r=g.P('l_lowarm'),g.P('l_wrist');g.add(r-(n+d*(.085+far)+u*REST[1]),25);g.add(e-(n+d*(far-.165)+u*REST[0]),12);fists(g,(0,sin(b),cos(b)),turn);g.add(g.fist()[1]-A_([thumb,0,0]),4)
REST=(.100,.062)      # height of the elbow and the wrist above the thigh bone
WR=dict(main=['forearm_flexors'],help=[],view=48,sit=True,tilt=.3)
@exercise(**WR)
def db_wrist_curl(g,k):wrists(g,k)
db_wrist_curl_gear=lambda k,at:dumbbells(at)+flat_bench(at('seat'),-.45,.22)
@exercise(**WR)
def repdb_barbell_wrist_curl(g,k):wrists(g,k)
repdb_barbell_wrist_curl_gear=lambda k,at:barbell((0,*at('fist_l')[0][1:]),.11,.62)[:3]+flat_bench(at('seat'),-.45,.22)
@exercise(['triceps','lower_chest'],['front_delts','upper_chest'],view=48,ref=lambda k:{'clavicle_ry':-.10},starts_up=True)
def dip(g,k):g.hips(1.11-.29*k,-.04-.04*k);g.trunk(-.12-.30*k);g.head(-.05-.1*k);g.hand(.27,1.10,.0,FWD);g.elbow(.35,.2,-1,w=1.);g.thigh(.06,-1,.0);g.shin(0,-.55,-.85);g.toes(0,-.8,-.5,w=2)
dip_gear=lambda k,at:[('rod',(s*float(at('fist_l')[0][0]),1.10,-.38),(s*float(at('fist_l')[0][0]),1.10,.38),.018,'steel') for s in(1,-1)]+[('box',(s*.275,.53,z),(.06,1.09,.06),'frame') for s in(1,-1) for z in(-.36,.36)]+[('box',(s*.275,.03,0),(.07,.06,1.0),'frame') for s in(1,-1)]
@exercise(['triceps','lower_chest'],['front_delts'],view=52,sit=True)
def repdb_seated_dip_machine(g,k):g.hips(.55,0);g.trunk(-.04-.05*k);g.foot(.18,.42);a=ARMS['dip_machine'];g.hand(*a.hold(k),a.along((0,.18,1),k));g.elbow(.3,.2,-1,w=1.)
def repdb_seated_dip_machine_gear(k,at):
    o=seat(at)+[at('back:.12:.66:.32')]+post(0,-.34,1.2)+handles(at,(0,0,1));p=A_([.29,1.0,-.62])
    for q,s in(('l',1),('r',-1)):c=at('fist_'+q)[0];e=pt(c,(0,0,-.07));o+=[('rod',e,(s*.29,1.0,-.62),.02,'frame')]
    return o+[('rod',(-.29,1.0,-.62),(.29,1.0,-.62),.02,'frame'),('box',(0,.5,-.62),(.07,1.0,.07),'frame'),('box',(0,.03,-.4),(.07,.06,.6),'frame')]
@exercise(['triceps'],['forearm_extensors'],view=70,lying=-pi/2,sit=True)
def ez_skullcrusher(g,k):
    b=3.75-2.0*k;g.hips(.52,0);g.trunk(pi/2);g.head(pi/2-.05);g.foot(.24,.36,turn=.3);g.upperarm(.04,1,-.22);g.forearm(-.10,sin(b),cos(b),w=8);g.handx(.13);g.thumb(-1,.3*cos(b),-.3,w=2)
def ez_skullcrusher_gear(k,at):return ez_curl_gear(k,at)+flat_bench(at('under'),.10,-.86)
def bridge(g,k,feet,pitch=0.):
    y=.118+.242*k;g.hips(y,0);g.trunk(pi/2+np.arcsin(min(.9,(y-.140)/.50)));g.head(pi/2-.14,w=8);g.foot(.15,feet,y=.012,turn=.12,pitch=pitch);g.kneex(.15,6);g.palm(.32,-.05,y=.040,w=20);g.add(g.P('l_lowarm')[...,1:2]-.060,15)
BR=dict(view=72,lying=-pi/2,sit=True,flat=True,hold=.6)
@exercise(['glutes'],['hamstrings','erectors'],**BR)
def glute_bridge(g,k):bridge(g,k,.36)
@exercise(['hamstrings','glutes'],['erectors'],**BR)
def heel_dig_bridge(g,k):bridge(g,k,.52,.45)
@exercise(['quads','glutes'],['adductors','hamstrings','abs'],view=48,work=1.2,starts_up=True)
def goblet(g,k):
    q=k;g.hips(.90-.46*q,-.02-.17*q);g.trunk(-.04-.34*q);g.head(-.1*q);g.foot(.21,.03,turn=.45);g.knee(.42);g.fistat(rel(g,-.13,.24,.055),25);g.thumb(-.3,1,.2,w=2,straight=.4);g.elbow(.5,-1,.1,w=.8)
def goblet_gear(k,at):m=(at('fist_l')[0]+at('fist_r')[0])/2;return one_db(m+A_([0,-.02,.0]),(0,1,0),.065,.055)
@exercise(['abs'],['obliques','hip_flexors','quads'],view=70,lying=-pi/2,flat=True,work=1.6,back=1.6,ref=lambda k:{'spine_bend0':.14,'spine_bend1':.14,'clavicle_ry':.5})
def hollow_hold(g,k):g.hips(.135,0);g.trunk(pi/2-.24-.02*k);g.head(pi/2-.45,w=4);a=.22+.03*k;g.thigh(.04,sin(a),cos(a),w=14);g.shin(.0,sin(a),cos(a),w=14);g.toes(0,.25,1,w=2);g.upperarm(.12,.42+.03*k,-1,w=8);g.forearm(.02,.36+.03*k,-1,w=8)
def crunch(g,k,base,hy,hz=0.,lift=.34):
    """Only the shoulder blades come up: the back rolls in and the lower back stays down (a sit-up goes all the way)."""
    g.hips(hy,hz);g.trunk(base-lift*k);g.head(base-.15-(lift+.42)*k,w=5);h=g.P('c_head');s=g.P('c_neck');u=(h-s)/np.linalg.norm(h-s,axis=-1,keepdims=True);g.fistat(h*[0,1,1]+u*.05+A_([.125,0,0]),18);g.elbow(1,.2,.1,w=.9)
CR=dict(main=['abs'],help=['obliques'],lying=-pi/2,sit=True,ref=lambda k:{'spine_bend0':.36*k,'spine_bend1':.50*k})
@exercise(view=62,**CR)
def repdb_crunches(g,k):crunch(g,k,pi/2,.118);g.foot(.15,.40,y=.014,turn=.1);g.kneex(.15,6)
@exercise(view=66,**CR)
def repdb_decline_crunch(g,k):crunch(g,k,pi/2+.28,.618,-.03,lift=.45);g.kneex(.14,6);g.foot(.14,.55,y=.24,turn=.05,pitch=-.3)
repdb_decline_crunch_gear=lambda k,at:decline_bench_gear(k,at)[5:-3]
@exercise(['glutes','hamstrings'],['erectors','quads','front_delts'],view=75,work=.55,back=.75,hold=.1,rest=.1)
def kettlebell_swing(g,k):
    q=k;g.hips(.74+.16*q,-.27*(1-q)-.005);g.trunk(-1.05*(1-q)+.04*q);g.head(-.5*(1-q));g.foot(.20,.0,turn=.3);g.knee(.2);a=-.22+1.72*k;s=g.P('l_uparm');c=g.fist()[0];g.add((c-s)[...,1:]-.555*A_([-cos(a),sin(a)]),20);g.handx(.045);g.thumb(-1,0,0,w=3)
def kettlebell_swing_gear(k,at):m=(at('fist_l')[0]+at('fist_r')[0])/2;s=(at('l_uparm')+at('r_uparm'))/2;return kettlebell(at,down=m-s)
@exercise(['side_delts','upper_traps'],['biceps','front_delts','mid_traps'],view=30,ref=lambda k:{'clavicle_ry':.32*k})
def kettlebell_upright_row(g,k):stand(g,.15,.0);g.hand(.055,.90+.38*k,.29-.06*k,IN,straight=.5);g.elbow(1,-.4+.75*k,.35-.3*k,w=1.5)
kettlebell_upright_row_gear=lambda k,at:kettlebell(at)
@exercise(['side_delts'],['upper_traps','front_delts'],view=25,sit=True,ref=lambda k:{'clavicle_ry':.12*k})
def lateral_raise_machine(g,k):
    a=.18+1.30*k;g.hips(.55,0);g.trunk(.02);g.foot(.18,.42);g.upperarm(sin(a),-cos(a),.10);g.forearm(.12,-.05,1);g.thumb(-cos(a),-sin(a)*.0+.2,0,w=1.5)
def lateral_raise_machine_gear(k,at):
    o=seat(at)+[at('back:.02:.62:.30')]+post(0,-.34,1.5)
    for q,s in(('l',1),('r',-1)):
        h,e=at(q+'_uparm'),at(q+'_lowarm');u=(e-h)/np.linalg.norm(e-h);n=A_([s*abs(u[1]),abs(u[0]),0]);n=n/np.linalg.norm(n);c=h+u*.17+n*.085;o+=[('rod',pt(c,(0,0,-.09)),pt(c,(0,0,.09)),.035,'pad'),('rod',pt(c,(0,0,-.09)),pt(c,(0,0,-.30)),.015,'steel'),('rod',pt(c,(0,0,-.30)),(s*.18,1.33,-.30),.02,'frame'),('rod',(s*.18,1.33,-.34),(s*.18,1.33,-.26),.03,'steel')]
    return o+[('box',(0,1.33,-.34),(.42,.06,.06),'frame')]
@exercise(['calves'],[],view=66,sit=True,lying=-.8)
def lp_calf(g,k):
    d=A_([0,sin(.8),cos(.8)]);t=A_([0,cos(.8),-sin(.8)]);g.hips(.42,0);g.trunk(.72);g.head(.45);p=-.30+.75*k;b=A_([.13,.42,0])+d*.875-t*.02;g.add(g.P('l_ball')-b,25);g.add((g.P('l_ball')-g.P('l_foot'))/.147-(t*cos(p)*.93+d*sin(p)*.93+d*.36*cos(p)-t*.36*sin(p)),6);g.kneex(.14,6);g.hand(.31,.38,.05,FWD,w=20,turn=2,straight=.6);g.elbow(.6,-.3,-.8,w=.6)
def lp_calf_gear(k,at):
    d=A_([0,sin(.8),cos(.8)]);b=at('l_ball');f=A_([.13,.42,0])+d*.875-A_([0,cos(.8),-sin(.8)])*.02;get=lambda n:(f*[1,1,1]-A_([0,cos(.8),-sin(.8)])*.10+d*(-.03)) if n=='l_foot' else at(n);return leg_press_gear(k,get)
@exercise(['hamstrings'],['calves'],view=112,start={'root_rx':pi/2})
def lying_curl(g,k):
    a=.10+1.80*k;g.hips(.66,0);g.trunk(-pi/2);g.head(-pi/2+.25);g.thigh(.05,-.04,-1,w=14);g.shin(0,sin(a),-cos(a),w=12);g.toes(0,-.5*cos(a)+.4*sin(a),-.6*sin(a)-.7*cos(a),w=3);g.kneex(.12,8);g.hand(.27,.50,.52,UP,w=20,turn=2);g.elbow(1,.0,-.1,w=.6)
def lying_curl_gear(k,at):
    y=at('under');kn=at('l_lowleg');f=at('l_foot');v=f-kn;v=v*[0,1,1]/np.linalg.norm(v[1:]);n=A_([0,-v[2],v[1]]);n=n if n[2]<0 or n[1]>0 and k<.4 else n;n=A_([0,abs(v[2]),-abs(v[1]) if v[1]>0 else 0.]);n=n/np.linalg.norm(n);p=kn*[0,1,1]+v*.36+n*.095;e=kn*[0,1,1];o=[('box',(0,y-.035,.28),(.40,.07,.74),'pad'),('box',(0,.555-.035,-.26),(.40,.07,.34),'pad'),('rod',pt(p,(-.2,0,0)),pt(p,(.2,0,0)),.045,'pad'),('box',(0,.25,.10),(.08,.46,.60),'frame'),('box',(0,.03,.05),(.50,.06,1.1),'frame')]
    for s in(1,-1):x=A_([s*.25,0,0]);o+=[('rod',pt(e,x),pt(p,x),.018,'frame'),('rod',pt(e,x),(s*.25,.05,float(e[2])),.022,'frame'),('rod',(s*.27,.42,.52),(s*.27,.58,.52),.015,'steel'),('rod',(s*.27,.44,.52),(s*.12,.44,.46),.013,'frame')]
    return o
@exercise(['upper_traps'],['mid_traps','forearm_flexors'],view=152,ref=sh)
def machine_shrug(g,k):shrug(g,k,.29,.03,(0,.1,1))
machine_shrug_gear=lambda k,at:handles(at,(0,0,1))+levers(at,(.40,.62,-.70),0,plates=.18)+post(.40,-.70,.66)+base(.40,-.70)+[('box',(s*.40,.03,-.35),(.07,.06,.8),'frame') for s in(1,-1)]
@exercise(['obliques','abs'],['front_delts','serratus'],view=20,hold=.6)
def pallof(g,k):stand(g,.17,-.04,.87,-.03,.1);g.hand(.045,1.18+.03*k,.24+.32*k,UP,straight=.8);g.elbow(1,-.7,0,w=.9)
def pallof_gear(k,at):
    l,r=at('fist_l')[0],at('fist_r')[0];return[('rod',pt(l,(0,-.06,0)),pt(l,(0,.06,0)),.015,'steel'),('rod',pt(r,(0,-.06,0)),pt(r,(0,.06,0)),.015,'steel'),('rod',pt(l,(0,.0,0)),pt(r),.012,'steel'),('rod',pt(l,(.02,0,0)),(1.05,1.18,.20),.004,'cable'),('rod',(1.05,1.18,.18),(1.05,1.18,.22),.04,'steel'),('box',(1.12,1.0,.20),(.08,2.0,.08),'frame'),('box',(1.12,.03,.20),(.5,.06,.5),'frame')]+[('box',(1.12,.14+.032*i+(.10*k if i>7 else 0),.33),(.20,.028,.11),'plate') for i in range(12)]
@exercise(['quads','glutes'],['hamstrings','adductors'],view=62,work=1.2,starts_up=True)
def pendulum_squat(g,k):hack_squat(g,k,.2014)
def pendulum_squat_gear(k,at):
    o=hack_squat_gear(k,at);u,f=U(.5),F_(.5);o=[q for q in o if not(q[0]=='rod' and q[4]=='steel' and np.linalg.norm(A_(q[1])-A_(q[2]))>1) and not(q[0]=='box' and q[2][1]>1)];p=A_([0,1.62,-1.02]);c=(at('l_uparm')+at('r_uparm'))/2-f*.15+u*.05;o=[q for q in o if not(q[0]=='box' and q[2][2]>1.2)]
    for s in(1,-1):x=A_([s*.30,0,0]);o+=[('rod',pt(p,x),pt(c,x),.026,'frame'),('rod',pt(p,x),pt(p,x,(p-c)*.42),.026,'frame'),('box',(s*.38,.83,-1.02),(.07,1.66,.07),'frame'),('box',(s*.38,.03,-.34),(.07,.06,1.6),'frame')]
    w=p+(p-c)*.38;return o+[('rod',pt(p,(-.42,0,0)),pt(p,(.42,0,0)),.03,'steel'),('rod',pt(c,(-.30,0,0)),pt(c,(.30,0,0)),.022,'frame'),('rod',pt(w,(-.36,0,0)),pt(w,(-.30,0,0)),.18,'plate'),('rod',pt(w,(.30,0,0)),pt(w,(.36,0,0)),.18,'plate')]
def preach(g,k,x=.16,thumb=OUT):
    a=.72;b=a+.12+1.75*k;g.hips(.55,0);g.trunk(-.16);g.head(-.15);g.foot(.20,.40);g.upperarm(.02,-cos(a),sin(a),w=14);g.forearm(-.03,-cos(b),sin(b),w=10);g.handx(x);g.thumb(*thumb,w=3)
def preach_pad(at):
    h,e=(at('live:l_uparm')+at('live:r_uparm'))/2,(at('live:l_lowarm')+at('live:r_lowarm'))/2;u=(e-h)/np.linalg.norm(e-h);n=A_([0,u[2],-u[1]]);n=-n if n[1]>0 else n;c=h+u*.17+n*.10;return[('slab',pt(c),(.50,.30,.07),float(np.arctan2(u[2],-u[1]))*-1+0.,'pad'),('box',(0,float(c[1])/2-.05,float(c[2])+.02),(.07,float(c[1])-.10,.07),'frame'),('box',(0,.02,.30),(.07,.04,.6),'frame')]
@exercise(['biceps','brachialis'],['forearm_flexors'],view=60,sit=True)
def preacher_curl(g,k):preach(g,k)
def preacher_curl_gear(k,at):
    e=(at('l_lowarm')+at('r_lowarm'))/2;l,r=at('fist_l')[0],at('fist_r')[0];o=seat(at,-.18,.16)+preach_pad(at)+[bar((0,*l[1:]),.24)]
    for s in(1,-1):o+=[('rod',(s*.34,float(e[1]),float(e[2])),(s*.24,float(l[1]),float(l[2])),.018,'frame'),('rod',(s*.29,float(e[1]),float(e[2])),(s*.39,float(e[1]),float(e[2])),.028,'steel'),('rod',(s*.36,float(e[1]),float(e[2])),(s*.36,.05,float(e[2])),.022,'frame')]
    return o
def prone_floor(g,lift,hy=.145):g.hips(hy,0);g.trunk(-(pi/2-lift),w=10);g.head(-(pi/2-lift*1.3),w=4);g.thigh(.09,-.03,-1,w=14);g.at('l_ball',.12,.05,-.90,w=15);g.toes(0,-.70,.0,w=1)
@exercise(['erectors'],['glutes','mid_traps'],view=68,flat=True,hold=.5,start={'root_rx':pi/2},ref=lambda k:{'spine_bend0':-.13*k,'spine_bend1':-.13*k})
def prone_back_extension(g,k):prone_floor(g,.04+.34*k);g.upperarm(.30,.02+.25*k,-1);g.forearm(.12,.0+.22*k,-1);g.add(g.fist()[1]-A_([-.2,-.9,0]),1.5)
@exercise(['mid_traps','rear_delts'],['lower_traps','rotator_cuff'],view=118,tilt=.38,flat=True,hold=.5,start={'root_rx':pi/2},ref=lambda k:{'clavicle_rz':-.35*k})
def prone_w(g,k):prone_floor(g,.10);g.upperarm(1,.10+.30*k,-.55);g.forearm(.35,.10+.32*k,1);g.add(g.fist()[1]-A_([0,.9,.2]),1.)
@exercise(['lats'],['triceps','rear_delts','lower_chest'],view=118,ref=lambda k:{'clavicle_ry':.18*(1-k)})
def straight_arm_pd(g,k):g.hips(.88,-.08);g.trunk(-.30);g.head(-.12);g.foot(.13,-.03);reach(g,.545,1.98-1.62*k,.20);g.thumb(*IN,w=3)
def straight_arm_pd_gear(k,at):
    y,z=at('fist_l')[0][1:];return[bar((0,y,z),.30),('rod',(0,float(y),float(z)),(0,2.0,.98),.004,'cable'),('rod',(-.02,2.0,1.0),(.02,2.0,1.0),.045,'steel')]+stack(0,1.14,.42*k)
def wallhand(g,x,y,z):
    g.at('l_wrist',x,y,z-.035,w=25);m=g.P('l_middle1')-g.P('l_wrist');g.add(m/np.linalg.norm(m,axis=-1,keepdims=True)-A_([-.1,1,.12]),5);t=g.P('l_index1')-g.P('l_pinky1');g.add(t/np.linalg.norm(t,axis=-1,keepdims=True)-A_([-1,0,0]),4)
@exercise(['lower_chest','upper_chest'],['triceps','front_delts'],view=98,flat=True,starts_up=True)
def wall_push(g,k):
    a=.30+.12*k;A=A_([.12,.10+.03*k,-.30]);h=A+A_([0,cos(a),sin(a)])*.835;g.hips(h[1],h[2]);g.trunk(-a);g.head(-a*.9);g.at('l_foot',*A);g.at('l_ball',.13,.030,-.17);wallhand(g,.27,1.27,.62);g.elbow(.8,-.7,-.3,w=1.)
wall_push_gear=lambda k,at:[('box',(0,1.05,.674),(1.5,2.1,.06),'frame')]
@exercise(['biceps'],['brachialis','forearm_flexors'],view=42,tilt=.25,sit=True,lying=-.7,ref=lambda k:{'clavicle_rz':-.12})
def incline_db_curl(g,k):
    a=.10+2.0*k;g.hips(.50,0);g.trunk(.72);g.head(.55);g.foot(.20,.42,turn=.2);g.upperarm(.30,-1,-.08+.10*k);g.forearm(.26,-cos(a),sin(a));g.thumb(1,sin(a)*.2,cos(a)*.2,w=3)
incline_db_curl_gear=lambda k,at:dumbbells(at)+incline_bench(at)
@exercise(['biceps'],['brachialis','brachioradialis','forearm_flexors'],view=32,sit=True)
def repdb_seated_dumbbell_curl(g,k):
    a=.20+2.05*k;g.hips(.52,0);g.trunk(.05);g.foot(.17,.42);g.upperarm(.33,-1,-.02+.14*k);g.forearm(.38,-cos(a),sin(a));t=min(1,k*1.4);g.thumb(.15+.85*t,0,1-t,w=3)
repdb_seated_dumbbell_curl_gear=lambda k,at:dumbbells(at)+seat(at)+[at('back:.02:.60:.32')]
@exercise(['upper_traps'],['mid_traps','forearm_flexors'],view=150,ref=sh)
def repdb_ez_bar_shrug(g,k):shrug(g,k,.17,.15,IN)
repdb_ez_bar_shrug_gear=lambda k,at:ez_curl_gear(k,at)

# ================= one side at a time: g = left (working) side, g.r = right side
both=lambda g:(g,g.r)
smo=lambda t:float(np.clip(t,0,1)**2*(3-2*np.clip(t,0,1)))
def hang(s,x=.20,z=0.,w=8.):s.upperarm(x,-1,z,w=w);s.forearm(x*.6,-1,z+.10,w=w);s.thumb(0,.1,1,w=2)
def one_leg(g,y,z,lean,look=None,x=0.,roll=0.):
    for s in both(g):s.hips(y,z)
    g.pelvis(x,0.,roll);g.trunk(lean);g.head(lean*.5 if look is None else look);g.add(g.W('c_neck')[...,:1]-x,10)
def onto_toes(s,x,z,r):
    """Foot that rolls up onto its toes: the ball stays at z, r = 0 flat, 1 heel high."""
    d=A_([.10,-(.36+.62*r),.93-.50*r]);d=d/np.linalg.norm(d);b=A_([x,.024+.020*r,z]);s.add(s.P('l_ball')-b,25);s.add(s.P('l_foot')-(b-.147*d),20)
def step(s,x,z,lift,r=0.):
    d=A_([.08,-(.36+.62*r),.93-.50*r]);d=d/np.linalg.norm(d);s.at('l_foot',x,.077+.10*r+lift,z);s.toes(*d,w=6)
ONE=dict(one_sided=True,side='l',starts_up=True,work=1.2)
LEG=(['quads','glutes'],['hamstrings','adductors'])
def ssquat(g,k,rear):
    """Split squat: left foot in front; rear = how the back foot stands."""
    one_leg(g,.83-.33*k,.0-.07*k,-.10-.16*k);g.foot(.09,.30,turn=.05);g.kneex(.10,6);rear(g.r)
def rear_bench(s):s.at('l_foot',.10,.515,-.60,w=20);s.toes(0,-.26,-1,w=5);s.kneex(.11,4)
def rear_floor(s):onto_toes(s,.10,-.42,1.);s.kneex(.11,4)
@exercise(*LEG,view=60,**ONE)
def bss(g,k):
    ssquat(g,k,rear_bench)
    for s in both(g):hang(s,.18)
BENCH_X=[('box',(0,.405,-.755),(.80,.07,.30),'pad')]+[('box',(s*.32,.18,-.755),(.06,.37,.06),'frame') for s in(1,-1)]+[('box',(s*.32,.02,-.755),(.06,.04,.40),'frame') for s in(1,-1)]
bss_gear=lambda k,at:dumbbells(at)+BENCH_X
def lunge_back(g,k):
    p=smo(k/.62);one_leg(g,.90-.39*smo(k*.9+.05)-.02*k,-.02-.27*k,-.03-.12*k);g.foot(.09,.0,turn=.05);g.kneex(.10,6);step(g.r,.09,-.70*p,.09*sin(pi*p),p);g.r.kneex(.10,4)
@exercise(*LEG,view=60,**ONE)
def reverse_lunge(g,k):
    lunge_back(g,k)
    for s in both(g):hang(s,.18)
reverse_lunge_gear=lambda k,at:dumbbells(at)
def gait(k,S,swing=(-.30,.35),sway=0.,roll=(.15,.35),lift=.10):
    """Walking on the spot. For each foot: how far it is in front of the body, how high, and how much it stands on its toes; and the clock t."""
    t=2*even(k);zb=lambda q:S*(q+sway*np.sin(2*pi*q));o=[]
    for q in(t,t+1):
        q=(q-swing[0])%2+swing[0];p=smo((q-swing[0])/(swing[1]-swing[0]));o.append((-S+2*S*p-zb(q),lift*sin(pi*p) if q<swing[1] else 0.,1-p if q<swing[1] else smo((q-roll[0]-.35*0)/roll[1]) if q>swing[1] else 0.))
    return t,o
@exercise(*LEG,view=62,one_sided=True,cycle=3.6,poses=109)
def lunge(g,k):
    t,f=gait(k,.64,sway=.12,roll=(.75,.55),lift=.12);one_leg(g,.90-.39*sin(pi*t)**2,0,-.06-.06*sin(pi*t)**2)
    for s,(z,up,r) in zip(both(g),f):step(s,.09,z,up,r);s.kneex(.10,5);hang(s,.18)
lunge_gear=lambda k,at:dumbbells(at)
WALK=dict(one_sided=True,cycle=1.4,poses=43)
def walk(g,k,lean=0.):
    t,f=gait(k,.33,swing=(-.36,.30),roll=(1.05,.6),lift=.055);one_leg(g,.885+.012*np.cos(2*pi*t),0,-.03,0.)
    for s,(z,up,r) in zip(both(g),f):step(s,.085,z,up,r*.8)
    return t
@exercise(['forearm_flexors','upper_traps'],['abs','obliques','glutes','calves'],view=38,**WALK)
def farmer(g,k):
    walk(g,k)
    for s in both(g):hang(s,.21)
farmer_gear=lambda k,at:dumbbells(at)
def held(at,q='l'):return one_db(*at('fist_'+q),.047,.07)
@exercise(['obliques','forearm_flexors'],['abs','upper_traps','glutes'],view=32,**WALK)
def carry(g,k):t=walk(g,k);hang(g,.21);a=.30*np.cos(pi*t);g.r.upperarm(.22,-1,-a);g.r.forearm(.12,-1,.25-a)
carry_gear=lambda k,at:held(at)
@exercise(['abs'],['obliques','hip_flexors'],view=66,tilt=.22,lying=-pi/2,sit=True,flat=True,one_sided=True,cycle=5.,poses=121)
def dead_bug(g,k):
    t=2*even(k);one_leg(g,.145,0,pi/2,pi/2-.14)
    for s,e,m in((g,sin(pi*t)**2*(t<1),sin(pi*t)**2*(t>=1)),(g.r,sin(pi*t)**2*(t>=1),sin(pi*t)**2*(t<1))):
        a=e*1.36;s.thigh(.05,cos(a),sin(a),w=12);s.shin(0,.02+.16*e,1,w=12);s.toes(0,.55,.8,w=2);b=m*1.42;s.upperarm(.05,cos(b),-sin(b),w=10);s.forearm(.0,cos(b),-sin(b),w=10)
@exercise(['erectors','glutes'],['abs','front_delts','hamstrings'],view=66,tilt=.18,flat=True,one_sided=True,cycle=5.,poses=121,start={'root_rx':1.45,'l_upleg_rz':-1.4,'r_upleg_rz':-1.4,'l_knee_bend':1.4,'r_knee_bend':1.4,'l_uparm_ry':0.,'r_uparm_ry':0.})
def hyper_bw(g,k):
    t=2*even(k);one_leg(g,.517,-.24,-1.50,-1.35)
    for s,e,m in((g,sin(pi*t)**2*(t<1),sin(pi*t)**2*(t>=1)),(g.r,sin(pi*t)**2*(t>=1),sin(pi*t)**2*(t<1))):
        a=e*1.60;s.thigh(.03,-cos(a),-sin(a),w=12);s.shin(0,-.02-.30*sin(pi*e),-1,w=10);s.toes(0,-.25-.5*e,-1,w=2);b=m*1.60;s.upperarm(.03,-cos(b),sin(b),w=10);s.forearm(-.02,-cos(b),sin(b),w=10);h=s.P('l_middle1')-s.P('l_wrist');s.add(h/np.linalg.norm(h,axis=-1,keepdims=True)-A_([0,-.12+.12*m,1]),4);c=s.P('l_index1')-s.P('l_pinky1');s.add(c/np.linalg.norm(c,axis=-1,keepdims=True)-A_([-1,0,0]),3)
@exercise(['side_delts'],['upper_traps','front_delts','rotator_cuff'],view=18,one_sided=True,side='l',ref=lambda k:{'l_clavicle_ry':.12*k})
def lat_raise(g,k):
    a=-.16+1.62*k;one_leg(g,.90,0,-.02,0.)
    for s in both(g):s.foot(.13,0.)
    g.upperarm(sin(a)+.20*(1-k),-cos(a),.14+.26*(1-k));g.forearm(sin(a+.02)-.28*(1-k),-cos(a+.02),.26+.40*(1-k));g.thumb(-.5*(1-k),.15,1);hang(g.r,.20)
def lat_raise_gear(k,at):
    c,a=at('fist_l');p=(-.78,.16,.14);return handles(lambda n:at('fist_l'),a,.06)[:1]+[('rod',pt(c),p,.004,'cable'),('rod',(-.78,.16,.12),(-.78,.16,.16),.04,'steel'),('box',(-.86,1.0,.14),(.08,2.0,.08),'frame'),('box',(-.86,.03,.14),(.5,.06,.5),'frame')]+[('box',(-.86,.14+.032*i+(.45*k if i>8 else 0),.27),(.20,.028,.11),'plate') for i in range(12)]
@exercise(['lats','mid_traps'],['rear_delts','biceps','rotator_cuff'],view=58,tilt=.16,one_sided=True,side='l',flat='r',start={'root_rx':1.2,'r_knee_bend':1.4,'r_upleg_rz':-1.},ref=lambda k:{'l_clavicle_rz':.2-.45*k})
def sa_row(g,k):
    one_leg(g,.905,-.24,-1.38,-1.10);g.foot(.17,-.22,turn=.1);g.r.at('l_lowleg',.14,.502,-.20,w=20);g.r.shin(0,-.03,-1,w=6);g.r.toes(0,-.3,-1,w=2);g.r.palm(.17,.27,y=.475,w=18);g.r.elbow(.8,0,-.5,w=.6);g.hand(.21+.02*k,.42+.24*k,.26-.17*k,(0,0,1),w=30);g.elbow(.25,.8,-.5,w=.8)
sa_row_gear=lambda k,at:held(at)+[(q[0],(q[1][0]-.16,*q[1][1:]),*q[2:]) for q in flat_bench(.455,-.72,.52)]
@exercise(['triceps'],['forearm_extensors'],view=62,one_sided=True,side='l')
def single_arm_pushdown(g,k):
    a=1.95-1.75*k;one_leg(g,.89,-.05,-.12,-.05)
    for s in both(g):s.foot(.12,-.03)
    g.upperarm(.14,-1,.20);g.forearm(.0,-cos(a),sin(a),w=6);g.thumb(-1,0,.1);hang(g.r,.20)
def single_arm_pushdown_gear(k,at):
    c,a=at('fist_l');return [('rod',pt(c,-a*.06),pt(c,a*.06),.015,'steel'),('rod',pt(c),(.12,2.05,.42),.004,'cable'),('rod',(.10,2.05,.46),(.14,2.05,.46),.045,'steel')]+stack(.12,.74,1.22-float(c[1]))
@exercise(*LEG,view=62,sit=True,lying=-.8,**ONE)
def single_leg_press(g,k):
    leg_press(g,k*.92);g.r.hips(.42,0);g.pelvis();g.r.foot(.20,.50,y=.014,turn=.15);g.r.kneex(.20,6);g.r.hand(.31,.38,.05,FWD,w=20,turn=2,straight=.6);g.r.elbow(.6,-.3,-.8,w=.6)
def single_leg_press_gear(k,at):return leg_press_gear(k,at)
@exercise(['quads'],[],view=60,sit=True,one_sided=True,side='l')
def repdb_single_leg_extension(g,k):
    leg_extension(g,k);g.pelvis();leg_extension(g.r,0.)
def repdb_single_leg_extension_gear(k,at):
    o=leg_extension_gear(k,at);p=o[0];o[0]=('rod',(.03,*p[1][1:]),p[2],*p[3:]);return [o[0],o[1]]+o[3:]
@exercise(['glutes'],['hamstrings','side_glutes'],view=112,one_sided=True,side='l')
def cable_kickback(g,k):
    a=-.12+.80*k;one_leg(g,.90,-.06*k,-.10-.22*k,-.1);g.r.foot(.09,.0,turn=.1);g.r.kneex(.10,3);g.thigh(.02,-cos(a),-sin(a),w=14);b=a+.10+.35*(1-k);g.shin(.0,-cos(b),-sin(b),w=14);g.toes(0,-.35,.9,w=3)
    for s in both(g):s.hand(.20,1.20,.52,UP,w=20);s.elbow(.6,-1,0,w=.8)
def cable_kickback_gear(k,at):
    f,n=at('l_foot'),at('l_lowleg');u=(f-n)/np.linalg.norm(f-n);c=f-u*.05;p=A_([.09,.10,.80]);o=[('rod',pt(c,-u*.03),pt(c,u*.03),.052,'pad'),('rod',pt(c,(p-c)/np.linalg.norm(p-c)*.05),pt(p),.004,'cable'),('rod',(.07,.10,.82),(.11,.10,.82),.04,'steel')]+stack(0,.94,.45*k)
    return o+[('rod',(s*.20,1.06,.52),(s*.20,1.36,.52),.016,'steel') for s in(1,-1)]+[('rod',(s*.20,y,.52),(s*.05,y,1.0),.014,'frame') for s in(1,-1) for y in(1.06,1.36)]
@exercise(*LEG,view=62,**ONE)
def bulgarian_hack_squat(g,k):
    a=.50;A=A_([.07,.26,.42]);h=A-F_(a)*.20+U(a)*(.775-.38*k);one_leg(g,h[1],h[2],a,a-.15);g.foot(.07,A[2],A[1]-.074,turn=.05,pitch=.30);g.kneex(.09,6);r=A+U(a)*.185-F_(a)*.30;g.r.at('l_foot',.12,r[1],r[2],w=12);g.r.toes(0,-.9,-.5,w=2);g.r.kneex(.13,4)
    for s in both(g):s.fistat(s.P('l_uparm')+A_([.09,.02,.17]),25);s.thumb(0,.7,-.4,w=1.5,straight=.4);s.elbow(.5,-1,.1,w=.8)
def bulgarian_hack_squat_gear(k,at):
    b=at('r_ball');h=float(b[1])-.03;return hack_squat_gear(k,at)+[('box',(-.12,h/2,float(b[2])),(.22,h,.18),'frame')]
def lay(g,c,line,up,w=25):
    """Lying on the side: middle of the hips, direction from the right hip to the left one, direction of the spine."""
    l,r=g.W('l_upleg'),g.W('r_upleg');g.add((l+r)/2-A_(c),w);d=l-r;g.add(d/np.linalg.norm(d,axis=-1,keepdims=True)-A_(line)/np.linalg.norm(line),12);g.spine(*up)
SIDE_=dict(one_sided=True,start={'root_rx':-pi/2,'root_rz':-pi/2})
@exercise(['adductors'],[],view=78,tilt=.30,side='l',flat=True,hold=.4,ref=lambda k:{'l_clavicle_ry':.25},**SIDE_)
def side_lying_adduction(g,k):
    a=.02+.40*k;lay(g,(0,.215,0),(0,-1,0),(0,.14,-1));g.look(0,.10,-1);g.thigh(0,sin(a),cos(a),w=14);g.shin(0,sin(a),cos(a),w=14);g.toes(.9,.0,.4,w=2);g.upperarm(.15,-.10,-1,w=8);g.forearm(.35,.10,-1,w=5)
    W=g.W;g.add(W('r_lowleg')-A_([.36,.135,.14]),14);g.add(W('r_foot')-A_([.34,.085,.54]),14);g.r.toes(-.8,-.1,.5,w=2);g.r.upperarm(-.75,-.35,.35,w=4);g.add(W('r_wrist')-A_([.36,.065,-.22]),8);g.add(W('r_middle1')-A_([.42,.045,-.30]),6)
@exercise(['obliques'],['abs','side_glutes','side_delts'],view=74,tilt=.10,flat=True,work=1.6,back=1.6,**SIDE_)
def side_plank(g,k):
    y=.335+.012*k;lay(g,(0,y,0),(0,-1,-.20),(0,.20,-1),20);g.look(0,.16,-1);W=g.W;g.add(W('l_foot')-A_([0,.072,.80]),18);g.add(W('r_foot')-A_([.0,.160,.80]),18);g.thigh(0,-.25,1,w=4);g.toes(1,.0,.25,w=2);g.r.toes(-1,.0,.25,w=2);g.add(W('l_lowarm')-A_([.0,.064,-.44]),20);g.add(W('l_wrist')-A_([.245,.056,-.46]),12);g.r.upperarm(.04,1,.02,w=8);g.r.forearm(.02,1,.0,w=8)
