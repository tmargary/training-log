"""The extended list. Most entries are a movement from exercises.py with another weight, grip or stance:
    like(id, base, gear, **changes)      a copy of base with other things in the hands or around the figure
    mod(movement, hand=…, foot=…)        a movement in which some of the instructions are replaced
SAME maps an id to the exercise whose animation shows exactly the same thing."""
import machines      # first: its machines take the place of the plain ones
from exercises import *
import balls
import exercises as X
SAME={'repdb-goblet-squat': 'goblet', 'repdb-lunge': 'lunge', 'repdb-preacher-curl': 'preacher_curl', 'repdb-v-bar-lat-pulldown': 'neutral_pd', 'repdb-kettlebell-upright-row': 'kettlebell_upright_row'}
def like(id,base,gear=None,fn=None,**kw):
    b=X.E[base];e=dict(b);e.pop('gear',None);e.update(fn=fn or b['fn'],gear=gear if gear is not None else gear_of(base),**kw);e['help']=list(e['help']);e['fn']=soles(e['fn']) if kw.get('one_sided') else e['fn'];X.E['repdb-'+id]=e
def gear_of(n):return X.E[n].get('gear') or getattr(X,n.replace('-','_')+'_gear',lambda k,at:[])
class With:
    """Passes everything on to g, except the instructions that are replaced."""
    def __init__(s,g,k,o):s._g,s._k,s._o=g,k,o
    def __getattr__(s,n):
        o=s._o.get(n)
        if o is None:return getattr(s._g,n)
        return (lambda *a,**kw:None) if o==0 else lambda *a,**kw:o(s._g,s._k,*a,**kw)
def mod(fn,**o):return lambda g,k:fn(With(g,k,o),k)
f=lambda n:X.E[n]['fn']
def soles(fn):
    """One-sided movements: soles a little higher, because the feet press into the floor otherwise."""
    def h(g,k):up=dict(foot=lambda g,_,x,z,y=0.,**kw:g.foot(x,z,y=max(y,.014),**kw));w=With(g,k,up);w.r=With(g.r,k,up);fn(w,k)
    return h
def hx(x,thumb=None):
    """Hands at another width (and with another grip)."""
    return lambda g,k,_,y,z,t=IN,**kw:g.hand(x,y,z,thumb or t,**kw)
def fx(x,turn=.2):return lambda g,k,_,*a,**kw:g.foot(x,*a,**dict(kw,turn=turn))
def el(*to):return lambda g,k,*a,**kw:g.elbow(*to,**kw)
def fixed(fn,k0,d=.012):return lambda g,k:fn(g,k0+d*k)
HOLD=dict(work=1.6,back=1.6,hold=.3,starts_up=False)
none=lambda k,at:[]
yz=lambda at:(0,*at('fist_l')[0][1:])
bb=lambda k,at:barbell(yz(at))
small=lambda k,at:barbell(yz(at),.15,.85)
ez=X.ez_curl_gear
def ezbig(k,at):
    o=ez_big_bar(at);return o
def ez_big_bar(at):
    y,z=yz(at)[1:];o=[]
    for s in(1,-1):o+=[('rod',(0,y,z),(s*.10,y-.02,z),.014,'steel'),('rod',(s*.10,y-.02,z),(s*.22,y+.0,z),.014,'steel'),('rod',(s*.22,y,z),(s*.72,y,z),.014,'steel'),('rod',(s*.55,y,z),(s*.60,y,z),.17,'plate')]
    return o
db=lambda k,at:dumbbells(at)
kbs=lambda k,at:kettlebell(at,False,'l')+kettlebell(at,False,'r')
def rack(k,at):
    """Kettlebells that lean against the outside of the forearms."""
    return kettlebell(at,False,'l',down=(.75,-.45,-.35))+kettlebell(at,False,'r',down=(-.75,-.45,-.35))
def plus(*gs):return lambda k,at:sum((g(k,at) for g in gs),[])
flat=lambda k,at:flat_bench(at('under'),.10,-.86)
incl=lambda k,at:incline_bench(at)
strap=lambda a,b,r=.007:('rod',pt(a),pt(b),r,'cable')
under_feet=lambda k,at:[strap(at('fist_'+q)[0],at(q+'_ball')*[1,0,1]+A_([0,.012,-.02])) for q in 'lr']+[strap(at('l_ball')*[1,0,1]+A_([0,.012,-.02]),at('r_ball')*[1,0,1]+A_([0,.012,-.02]))]
def cable(p,x=0.):
    """A straight bar on a cable from the point p."""
    b=p[2]+(.14 if p[2]>0 else -.14);return lambda k,at:[bar(yz(at),.26),('rod',yz(at),p,.004,'cable')]+pulley(p)+stack(p[0],b,.40*k)

# ---------------- lying presses
like('floor-press','db_floor_press',bb,mod(f('db_floor_press'),hand=lambda g,k,x,y,z,t=IN:g.hand(.38,y,z,t)))
like('floor-ez-bar-press','db_floor_press',ezbig,mod(f('db_floor_press'),hand=lambda g,k,x,y,z,t=IN:g.hand(.33,y,z,t)))
like('kettlebell-floor-press','db_floor_press',rack)
like('kettlebell-close-grip-floor-press','db_floor_press',rack,mod(f('db_floor_press'),hand=hx(.20,(0,0,-1)),elbow=el(.35,-.3,.9)),main=['triceps','lower_chest'],help=['front_delts','upper_chest'])
CLOSE=dict(main=['triceps','lower_chest'],help=['front_delts','upper_chest'])
like('close-grip-bench-press','bench',None,mod(f('bench'),hand=lambda g,k,x,y,z,t:g.hand(.20,y+.03*k,z-.02+.06*k,t),elbow=el(.3,-.4,.9)),**CLOSE)
like('ez-bar-bench-press','bench',plus(ezbig,flat),mod(f('bench'),hand=hx(.34)))
like('close-grip-ez-bar-bench-press','bench',plus(ezbig,flat),mod(f('bench'),hand=lambda g,k,x,y,z,t:g.hand(.17,y+.03*k,z-.02+.06*k,t),elbow=el(.3,-.4,.9)),**CLOSE)
like('wide-grip-bench-press','bench',None,mod(f('bench'),hand=lambda g,k,x,y,z,t:g.hand(.47,y-.04*(1-k),z,t)))
like('paused-bench-press','bench',hold=1.3)
like('spoto-press','bench',fn=lambda g,k:f('bench')(g,.86*k),hold=1.)
like('close-grip-db-bench-press','flat_db',None,mod(f('flat_db'),hand=lambda g,k,x,y,z,t=IN:g.hand(.075+.02*k,y,z+.02*k,(0,0,-1)),elbow=el(.45,-.3,.9)),**CLOSE)
def db_fly(g,k):g.hips(.52,0);g.trunk(pi/2);g.head(pi/2-.05);g.foot(.24,.36,turn=.3);a=.12+1.20*k;g.upperarm(sin(a),cos(a),.10);g.forearm(sin(a-.42),cos(a-.42),.06);g.thumb(0,.1,-1,w=3)
like('db-fly','flat_db',None,db_fly,main=['lower_chest','upper_chest'],help=['front_delts'])
def decline_fly(g,k):f('decline_bench')(With(g,k,dict(hand=0,elbow=0)),k);a=.12+1.15*k;g.upperarm(sin(a),cos(a),.18);g.forearm(sin(a-.42),cos(a-.42),.14);g.thumb(0,.1,-1,w=3)
decl=lambda k,at:gear_of('decline_bench')(k,at)[5:]
like('decline-db-fly','decline_bench',plus(db,decl),decline_fly,help=['front_delts','upper_chest'])
like('decline-bench-press-ez-bar','decline_bench',plus(ezbig,decl),mod(f('decline_bench'),hand=hx(.33)))
like('paused-incline-bench-press','incline_barbell',hold=1.3)
like('close-grip-incline-bench','incline_barbell',None,mod(f('incline_barbell'),hand=lambda g,k,x,y,z,t=IN:g.hand(.20,y,z+.05*k,t),elbow=el(.3,-.8,.6)),main=['triceps','upper_chest'],help=['front_delts','lower_chest'])
like('incline-bench-ez-bar-press','incline_barbell',plus(ezbig,incl),mod(f('incline_barbell'),hand=hx(.33)))
TRI=dict(main=['triceps'],help=['forearm_extensors'])
def skull(g,k):f('ez_skullcrusher')(With(g,k,dict(thumb=0,handx=0)),k);g.handx(.17);b=3.75-2.0*k;g.thumb(0,cos(b),-sin(b),w=2)
like('skull-crusher','ez_skullcrusher',plus(small,flat),mod(f('ez_skullcrusher'),handx=lambda g,k,x:g.handx(.17),thumb=lambda g,k,*a,**kw:g.thumb(-1,0,0,w=2)))
like('db-skull-crusher','ez_skullcrusher',plus(db,flat),skull)
like('kettlebell-skull-crusher','ez_skullcrusher',plus(lambda k,at:kettlebell(at,down=(0,-.25,-1)),flat),mod(f('ez_skullcrusher'),handx=lambda g,k,x:g.handx(.07,18),upperarm=lambda g,k,x,y,z:g.upperarm(-.12,y,z,w=2)))
SAME['repdb-lying-tricep-extension']='ez_skullcrusher'
like('barbell-pullover','db_pullover',plus(small,flat),mod(f('db_pullover'),handx=lambda g,k,x:g.handx(.20),thumb=lambda g,k,*a,**kw:g.thumb(-1,0,0,w=2)))
like('ez-bar-pullover','db_pullover',plus(ez,flat),mod(f('db_pullover'),handx=lambda g,k,x:g.handx(.17),thumb=lambda g,k,*a,**kw:g.thumb(-1,0,0,w=2)))
like('kettlebell-pullover','db_pullover',plus(lambda k,at:kettlebell(at,down=(at('fist_l')[0]-at('l_uparm'))*[0,1,1]),flat))
# ---------------- shoulders
def press(g,k,x0=.27,x1=.27,y0=1.42,y1=1.955,z0=.17,z1=.01,lean=.04,elb=(.5,-1,.5),thumb=IN):
    stand(g,.14,lean*(1-.4*k));g.hand(x0+(x1-x0)*k,y0+(y1-y0)*k,z0+(z1-z0)*k,thumb);g.elbow(*elb,w=1.)
like('ohp','standing_db_ohp',bb,press);like('paused-ohp','standing_db_ohp',bb,press,rest=.9)
like('banded-overhead-press','standing_db_ohp',under_feet,lambda g,k:press(g,k,.25,.22))
like('behind-the-neck-press','standing_db_ohp',bb,lambda g,k:press(g,k,.42,.38,1.50,1.90,-.13,-.03,-.06,(.9,-.8,-.1)))
like('double-kettlebell-overhead-press','standing_db_ohp',rack,lambda g,k:press(g,k,.165,.20,1.40,2.02,.125,.0,.02,(.15,-1,.45),(-1,0,-.8*(1-k))))
def sit_press(g,k,x=.30):g.hips(.52,0);g.trunk(.08);g.foot(.20,.42);g.hand(x,1.07+.51*k,.19-.15*k,IN);g.elbow(.6,-1,.3,w=1.)
like('seated-barbell-overhead-press','db_ohp',plus(bb,lambda k,at:seat(at)+[at('back:.02:.60:.32')]),sit_press)
like('seated-smith-machine-shoulder-press','db_ohp',plus(lambda k,at:smith(at,.12),lambda k,at:seat(at)+[at('back:.02:.60:.32')]),mod(sit_press,hand=lambda g,k,x,y,z,t:g.hand(.33,y,.12,t)))
SAME['repdb-smith-machine-shoulder-press']='repdb-seated-smith-machine-shoulder-press';SAME['repdb-dumbbell-shoulder-press']='standing_db_ohp'
def arnold(g,k):
    q=smo(k/.75);stand(g,.14,.03);g.hand(.15+.17*sin(pi*min(1,k*1.1))*.9+.06*k,1.37+.55*k,.29-.29*q,(cos(pi*(1-q))*-1,0,-.55*sin(pi*q)));g.elbow(.25+.7*q,-1+.3*q,.6*(1-q),w=1.)
like('arnold-press','standing_db_ohp',db,arnold)
def dipped(pr,d=.10):
    """Push press: a short dip of the knees throws the weight up."""
    def fn(g,k):
        s=d*sin(pi*min(1,k/.42))**2 if k<.42 else 0.;q=smo((k-.22)/.78);w=With(g,k,dict(hips=lambda g,_,y,z,**kw:g.hips(y-s,z-.03*s/d),hand=lambda g,_,x,y,z,t,**kw:g.hand(x,y-s*(1-q),z,t,**kw)));pr(w,q)
    return fn
like('push-press','standing_db_ohp',bb,dipped(press),work=1.1);like('dumbbell-push-press','standing_db_ohp',db,dipped(f('standing_db_ohp')),work=1.1)
like('double-kettlebell-push-press','standing_db_ohp',rack,dipped(X.E['repdb-double-kettlebell-overhead-press']['fn']),work=1.1)
FR=dict(main=['front_delts'],help=['side_delts','upper_chest','upper_traps'],view=38)
def front(x,r=.555,thumb=IN):
    def fn(g,k):stand(g,.13,-.0);reach(g,r,.33+1.30*k,x);g.thumb(*thumb,w=3);g.elbow(1,-.2,0,w=.5)
    return fn
like('dumbbell-front-raise','db_lat_raise',db,front(.29),**FR);like('barbell-front-raise','db_lat_raise',small,front(.22),**FR);like('ez-bar-front-raise','db_lat_raise',ez,front(.17),**FR)
like('straight-bar-cable-front-raise','db_lat_raise',cable((0,.10,-.55)),mod(front(.20),foot=fx(.24,.1)),**FR)
def seated_lat(g,k):f('db_lat_raise')(With(g,k,dict(hips=lambda g,k,y,z:g.hips(.52,0),foot=lambda g,k,*a:g.foot(.17,.42),trunk=lambda g,k,a:g.trunk(-.05),upperarm=lambda g,k,x,y,z:g.upperarm(max(x,.42),y,z))),k)
like('seated-dumbbell-lateral-raise','db_lat_raise',plus(db,lambda k,at:seat(at)),seated_lat,sit=True)
like('bodyweight-lateral-raise','db_lat_raise',none)
UR=dict(main=['side_delts','upper_traps'],help=['biceps','front_delts','mid_traps'])
def upright(x=.16):
    def fn(g,k):stand(g,.14);g.hand(x,.845+.44*k,.185-.03*k,IN,straight=.4);g.elbow(1,-.2+.7*k,.1,w=1.5)
    return fn
like('upright-row','kettlebell_upright_row',small,upright(),**UR);like('ez-bar-upright-row','kettlebell_upright_row',ez,upright(.14),**UR);like('cable-upright-row','kettlebell_upright_row',cable((0,.12,.62)),upright(.15),view=55,**UR)
like('smith-machine-upright-row','kettlebell_upright_row',lambda k,at:smith(at,.18),mod(upright(.18),hand=lambda g,k,x,y,z,t,**kw:g.hand(x,y,.18,t,**kw)),**UR);like('dumbbell-upright-row','kettlebell_upright_row',db,upright(.19),**UR)
like('kettlebell-shrug','db_shrug',kbs);like('smith-machine-shrug','barbell_shrug',lambda k,at:smith(at,.14))
def back_shrug(g,k):X.shrug(g,k,.25,-.20,IN)
like('behind-the-back-barbell-shrug','barbell_shrug',bb,back_shrug,view=140)
# ---------------- rows and pulls
row=f('bent_barbell_row')
def pendlay(g,k):
    a=1.42;h=A_([0,.76,-.30]);g.hips(h[1],h[2]);g.trunk(-a);g.head(-a*.8);g.foot(.14,.0,turn=.15);s=h+U(-a)*.47;top=A_([0,.255,.13]);end=h+U(-a)*.22+F_(-a)*.165;c=top+(end-top)*k;g.hand(.33,c[1],c[2],IN,w=30,straight=1.);g.elbow(.45,.6,-1,w=1.)
like('pendlay-row','bent_barbell_row',None,pendlay)
like('bent-over-ez-bar-row','bent_barbell_row',ezbig,mod(row,hand=hx(.24)));UG=dict(main=['lats','mid_traps','biceps'],help=['rear_delts','rotator_cuff','erectors'])
like('reverse-grip-bent-over-row','bent_barbell_row',None,mod(row,hand=hx(.25,OUT),elbow=el(.1,.7,-1)),**UG);like('ez-bar-reverse-grip-row','bent_barbell_row',ezbig,mod(row,hand=hx(.22,OUT),elbow=el(.1,.7,-1)),**UG)
like('smith-machine-bent-over-row','bent_barbell_row',lambda k,at:smith(at,.20),mod(row,hand=lambda g,k,x,y,z,t,**kw:g.hand(.30,y,.20,t,**kw)))
like('smith-machine-reverse-grip-bent-over-row','bent_barbell_row',lambda k,at:smith(at,.20),mod(row,hand=lambda g,k,x,y,z,t,**kw:g.hand(.25,y,.20,OUT,**kw),elbow=el(.1,.7,-1)),**UG)
NEU=lambda x:mod(row,hand=lambda g,k,_,y,z,t,**kw:g.hand(x,y+.02*k,z-.02*k,FWD,**kw),elbow=el(.2,.7,-1))
like('bent-over-db-row','bent_barbell_row',db,NEU(.24));like('double-kettlebell-row','bent_barbell_row',kbs,mod(row,hand=lambda g,k,x,y,z,t,**kw:g.hand(.29+.07*k,y-.03*k,z,FWD,**kw),elbow=el(.3,.7,-1)));like('cable-bent-over-row','bent_barbell_row',cable((0,.12,.85)),mod(row,hand=hx(.21)))
like('barbell-rear-delt-row','bent_barbell_row',None,mod(row,hand=lambda g,k,_,y,z,t,**kw:g.hand(.42,y-.02*(1-k),z+.12*k,t,**kw),elbow=el(1,.5,-.1)),main=['rear_delts','mid_traps'],help=['side_delts','biceps','rotator_cuff','erectors'])
like('double-kettlebell-rear-delt-row','bent_barbell_row',kbs,mod(row,hand=lambda g,k,_,y,z,t,**kw:g.hand(.30+.14*k,y,z+.12*k,t,**kw),elbow=el(1,.5,-.1)),main=['rear_delts','mid_traps'],help=['side_delts','biceps','rotator_cuff','erectors'])
def tbar(k,at):
    y,z=[float(v) for v in yz(at)[1:]];e=A_(TBAR);d=A_([0,y,z])-e;n=d/np.linalg.norm(d);c=e+n*TBAR_L;o=[('rod',pt(e),pt(c,n*.42),.018,'steel'),('rod',pt(c,n*.32),pt(c,n*.38),.14,'plate')];return o+handles(at,n,.07)+[('rod',pt(at('fist_l')[0]),pt(at('fist_r')[0]),.012,'steel')]
TBAR=(0,.05,-1.50);TBAR_L=1.804      # where the bar turns, and how far from there the hands hold it
like('t-bar-row','bent_barbell_row',tbar,mod(row,foot=fx(.27,.25),hand=lambda g,k,_,y,z,t,**kw:g.hand(.11,y-.06*k,TBAR[2]+(TBAR_L**2-(y-.06*k-TBAR[1])**2)**.5,FWD,**kw),elbow=el(.5,.7,-1)))
like('chest-supported-kettlebell-row','cs_row',plus(kbs,lambda k,at:prone_bench(at)))
like('chest-supported-dumbbell-shrug','cs_row',None,lambda g,k:prone_incline(g,k*.18,.20,.21,FWD),main=['upper_traps','mid_traps'],help=['lower_traps','rear_delts'])
LAT=f('lat_pd')
like('wide-grip-pull-ups','pull_up',None,mod(f('pull_up'),hand=hx(.50),hips=lambda g,k,y,z:g.hips(y+.05*(1-k),z)));like('close-grip-pull-ups','pull_up',None,mod(f('pull_up'),hand=hx(.13),elbow=el(.6,-1,.2)))
def par(k,at):return handles(at,(0,0,1),.09)+[('rod',(s*float(at('fist_l')[0][0]),2.08,.21),(s*float(at('fist_l')[0][0]),2.08,-.05),.016,'steel') for s in(1,-1)]+[('rod',(-.62,2.10,.22),(.62,2.10,.22),.016,'steel')]+[('box',(s*.62,1.06,.22),(.07,2.12,.07),'frame') for s in(1,-1)]+[('box',(s*.62,.03,.12),(.07,.06,.9),'frame') for s in(1,-1)]
like('neutral-grip-pull-ups','pull_up',par,mod(f('pull_up'),hand=hx(.24,FWD),elbow=el(.3,-1,.1)))
SAME.update({'repdb-negative-pull-ups':'pull_up','repdb-captains-chair-leg-raise':'captain','repdb-pause-pull-up':'pull_up'})
like('dead-hang','pull_up',None,fixed(f('pull_up'),.0),**HOLD);like('flexed-arm-hang','pull_up',None,fixed(f('chin_up'),.96),**HOLD)
like('scapular-pull-ups','pull_up',None,lambda g,k:f('pull_up')(With(g,k,dict(hips=lambda g,_,y,z:g.hips(.975+.055*k,-.03))),.05*k),main=['lower_traps','lats'],help=['mid_traps','rotator_cuff'],ref=lambda k:{'clavicle_ry':.5*(1-k),'clavicle_rz':-.1*k})
like('weighted-pull-up','pull_up',lambda k,at:pull_up_gear(k,at)+hung(at),view=140);like('weighted-dips','dip',lambda k,at:dip_gear(k,at)+hung(at))
def hung(at):
    """A plate on a chain from the belt."""
    h=(at('l_upleg')+at('r_upleg'))/2;c=A_([0,float(h[1])-.40,max(float(at('l_lowleg')[2]),float(h[2]))+.125]);return[('rod',pt(c,(0,0,-.022)),pt(c,(0,0,.022)),.14,'plate')]+[('rod',pt(h,(s*.10,.05,.12)),pt(c,(0,.10,0)),.005,'steel') for s in(1,-1)]
like('reverse-grip-lat-pulldown','lat_pd',None,mod(LAT,hand=lambda g,k,x,y,z,t:g.hand(.21,y-.01,z+.04,OUT),elbow=el(.15,-1,.25)),main=['lats','biceps'])
like('behind-the-neck-lat-pulldown','lat_pd',None,mod(LAT,hand=lambda g,k,x,y,z,t:g.hand(.44,1.58-.36*k,.06-.18*k,t),trunk=lambda g,k,a:g.trunk(-.05-.12*k),head=0,elbow=el(.7,-1,-.2)))

# ---------------- squats
SQ=f('squat')
def free_squat(d=.46,x=.21,turn=.45,arms=1):
    def fn(g,k):
        q=k;g.hips(.90-d*q,-.02-.22*q*d/.46);g.trunk(-.04-.50*q);g.head(-.12*q);g.foot(x,.02,turn=turn);g.knee(turn)
        if arms:a=.22+1.23*k;g.upperarm(.30-.20*k,-cos(a),sin(a));g.forearm(.22-.32*k,-cos(a),sin(a));g.thumb(-.2,1,.2,w=1.5)
    return fn
like('bodyweight-squat','squat',none,free_squat());like('squat-pulse','squat',none,lambda g,k:free_squat()(g,.72+.28*k),work=.6,back=.6,hold=.05,rest=.05)
like('squat-hold','squat',none,fixed(free_squat(.42),.97),**HOLD);like('sumo-squat','squat',none,free_squat(.42,.36,.85),main=['quads','glutes','adductors'],help=['hamstrings'])
like('balance-dome-squat','squat',lambda k,at:dome(at),lambda g,k:lifted(g,free_squat(.40,.16),k,.17));like('balance-dome-squat-hold','squat',lambda k,at:dome(at),lambda g,k:lifted(g,free_squat(.40,.16),.95+.02*k,.17),**HOLD);like('balance-dome-stand','squat',lambda k,at:dome(at),lambda g,k:lifted(g,free_squat(.40,.16),.03+.03*k,.17),main=['calves','quads'],help=['glutes','abs'],**HOLD)
def lifted(g,fn,k,h):
    """The same movement on something of height h."""
    fn(With(g,k,dict(hips=lambda g,_,y,z,**kw:g.hips(y+h,z,**kw),foot=lambda g,_,x,z,y=0.,**kw:g.foot(x,z,y=y+h,**kw),hand=lambda g,_,x,y,z,*a,**kw:g.hand(x,y+h,z,*a,**kw))),k)
def dome(at,top=.17,z=.06):return [('box',(0,top-.012,z),(.62,.024,.62),'frame'),('rod',(0,.02,z),(0,.05,z),.24,'pad'),('rod',(0,.05,z),(0,.10,z),.22,'pad'),('rod',(0,.10,z),(0,top-.02,z),.16,'pad')]
def side_db(g,k):
    q=k;g.hips(.90-.43*q,-.02-.22*q);g.trunk(-.05-.58*q);g.head(-.14*q);g.foot(.17,.02,turn=.3);g.knee(.2);s=g.P('l_uparm');c=g.fist()[0];g.add((c-s)[...,1]+.57,25);g.add((c-s)[...,2]-.06*q,15);g.handx(.33);g.thumb(0,.0,1);g.forearm(.15,-1,.12,w=2)
like('db-squat','squat',db,side_db);like('kettlebell-squat','goblet',lambda k,at:kettlebell(at,down=(0,-1,.15)))
def held_low(fn,x,z=.02,r=.53,thumb=FWD):
    """A squat with straight hanging arms between or beside the legs."""
    def h(g,k):
        fn(g,k);s=g.P('l_uparm');c=g.fist()[0];g.add((c-s)[...,1]+r-.025*(1-k),25);g.add((c-s)[...,2]-z-.24*(1-k),15);g.handx(x);g.thumb(*thumb,w=3)
    return h
like('db-sumo-squat','squat',lambda k,at:one_db((at('fist_l')[0]+at('fist_r')[0])/2+A_([0,-.075,0]),(0,1,0),.06,.06),held_low(free_squat(.38,.36,.85,0),.05,.05),main=['quads','glutes','adductors'],help=['hamstrings'])
def front_rack(g,k,x=.235):
    """Bar on the front of the shoulders, elbows high."""
    g.fistat(rel(g,-.06,.13,x),25);g.thumb(-1,.0,0,w=3,straight=.0);g.elbow(.2,-.25,1,w=1.)
def fsq(g,k):
    q=k*k*(3-2*k)*.3+k*.7;g.hips(.90-.45*q,-.02-.17*q);g.trunk(-.03-.30*q);g.head(-.05*q);g.foot(.20,.02,turn=.45);g.knee(.4);front_rack(g,k)
like('front-squat','squat',bb,fsq,view=48);like('smith-machine-front-squat','squat',lambda k,at:smith(at,.10),lambda g,k:(fsq(With(g,k,dict(foot=lambda g,k,x,z,**kw:g.foot(x,.12,**kw),hips=lambda g,k,y,z:g.hips(y,-.02-.06*(.90-y)/.45),trunk=lambda g,k,a:g.trunk(-.03-.22*k))),k)),view=48)
def dfs(g,k):fsq(With(g,k,dict(fistat=0,thumb=0,elbow=0)),k);g.fistat(rel(g,-.02,.165,.250),25);g.thumb(-.25,.1,1,w=3,straight=.5);g.elbow(.35,-.9,.9,w=1.)
like('dumbbell-front-squat','squat',db,dfs)
def boxed(fn,top,d):return lambda k,at:fn(k,at)+box_seat(top,-.40)
def bsq(g,k):free_squat(.37)(With(g,k,dict(hips=lambda g,_,y,z:g.hips(y,-.02-.30*k),trunk=lambda g,_,a:g.trunk(-.05-.55*k))),k)
like('box-squat','squat',boxed(none,.425,0),bsq,hold=.5)
def bbsq(g,k):SQ(With(g,k,dict(hips=lambda g,_,y,z:g.hips(.90-.37*k,-.02-.31*k),trunk=lambda g,_,a:g.trunk(-.10-.62*k))),k)
like('barbell-box-squat','squat',boxed(bb,.425,0),bbsq,hold=.6)
like('pause-squat','squat',hold=1.3);like('barbell-isometric-squat-hold','squat',None,fixed(SQ,.86),**HOLD)
def thigh_band(at,t=.24):
    """A band around both thighs, just above the knees."""
    o=[];m=[]
    for q in 'lr':a,h=at(q+'_lowleg'),at(q+'_upleg');u=(h-a)/np.linalg.norm(h-a);c=a+u*.10;n=np.cross(u,A_([1.,0,0]));m.append((c,n/np.linalg.norm(n)));o.append(('rod',pt(c,-u*.022),pt(c,u*.022),.084,'pad'))
    return o+[strap(m[0][0]+m[0][1]*s*.066,m[1][0]+m[1][1]*s*.066,.012) for s in(1,-1)]
like('banded-squat','squat',lambda k,at:thigh_band(at),free_squat(.44,.24),main=['quads','glutes','side_glutes'])
like('heel-elevated-squat','goblet',lambda k,at:goblet_gear(k,at)+[('slab',(0,.022,-.06),(.70,.018,.13),.36,'frame')],mod(f('goblet'),foot=lambda g,k,x,z,**kw:g.foot(.15,.02,y=.052,turn=.25,pitch=-.36),hips=lambda g,k,y,z:g.hips(y+.045,z+.06*k),trunk=lambda g,k,a:g.trunk(-.03-.22*k),knee=0),main=['quads'],help=['glutes','adductors'])
def ohs(g,k):SQ(With(g,k,dict(add=0,elbow=0,P=lambda g,_,n:g.P(n),trunk=lambda g,_,a:g.trunk(-.04-.42*k))),k);s=g.P('l_uparm');c=g.fist()[0];g.add((c-s)[...,1]-.47,25);g.add(g.P('c_neck')[...,2:]*0+c[...,2:]-(-.02-.02*k),20);g.handx(.52);g.thumb(*IN,w=3)
like('overhead-squat','squat',bb,ohs,ref=lambda k:{'clavicle_ry':.4},help=['hamstrings','adductors','erectors','upper_traps','side_delts'])
def zerch(g,k):fsq(With(g,k,dict(fistat=0,thumb=0,elbow=0,trunk=lambda g,_,a:g.trunk(-.05-.38*k))),k);g.add(g.P('l_lowarm')-rel(g,-.27,.03,.25),14);g.fistat(rel(g,-.13,.25,.13),14);g.thumb(-.3,.8,.3,w=1,straight=.5)
def zg(k,at):c=(at('l_lowarm')+at('r_lowarm'))/2+A_([0,.052,.045]);return barbell((0,float(c[1]),float(c[2])))
like('zercher-squat','squat',zg,zerch,view=48);like('barbell-zercher-squat-hold','squat',zg,fixed(zerch,.80),view=48,**HOLD);like('barbell-zercher-hold','squat',zg,fixed(zerch,.02),view=48,main=['abs','biceps'],help=['erectors','quads','glutes'],**HOLD)
def wall_sit(g,k):g.hips(.50+.004*k,0);g.trunk(.02);g.head(.0);g.foot(.15,.44,turn=.1);g.upperarm(.16,-1,.10);g.forearm(-.05,-.35,1,w=6);g.thumb(-.8,0,.3,w=1,straight=.6)
like('wall-sit','squat',lambda k,at:[('box',(0,1.05,-.185),(1.3,2.1,.06),'frame')],wall_sit,**HOLD)
def hsc(g,k):
    p=.30-.85*k;f('hack_squat')(With(g,k,dict(foot=0,hips=0)),0.);a=.50;A=A_([.13,.26,.42]);h=A-F_(a)*.20+U(a)*(.80+.075*k);g.hips(h[1],h[2]);g.at('l_ball',.13,float(A[1])-.01,float(A[2])+.12,w=25);g.toes(.05,-.36-.55*k+.25*(1-k),.93-.25*k,w=6)
like('hack-squat-calf-raise','hack_squat',lambda k,at:machines.hack_squat_gear(k,at,1.60),hsc,main=['calves'],help=[],starts_up=False,view=70)
# ---------------- hinges
DL=f('conv_dl');GM=dict(view=62)
def sumo(x=.18):
    def fn(g,k):X.pulled(With(g,k,dict(kneex=lambda g,_,x,w=3:g.kneex(.44-.10*k,4),hips=lambda g,_,y,z:g.hips(y-.062*k,z),hand=lambda g,_,x,y,z,t:g.hand(x,y-.062*k,z,t))),k,x,.135,IN,hy=.53,hz=-.18,y0=.235,y1=.84,feet=.40,turn=.75)
    return fn
like('sumo-deadlift','conv_dl',bb,sumo(),main=['glutes','quads','adductors'],help=['hamstrings','erectors','upper_traps','forearm_flexors'],view=48)
like('kettlebell-sumo-deadlift','conv_dl',lambda k,at:kettlebell(at),lambda g,k:X.pulled(With(g,k,dict(kneex=lambda g,_,x,w=3:g.kneex(.42-.12*k,4),hips=lambda g,_,y,z:g.hips(y-.045*k,z),hand=lambda g,_,x,y,z,t:g.hand(x,y+.03*k,z+.27*smo(k*1.4),t,straight=.3))),k,.05,.02,IN,hy=.53,hz=-.24,y0=.30,y1=.83,feet=.36,turn=.7),main=['glutes','quads','adductors'],help=['hamstrings','erectors'],view=48)
like('kettlebell-deadlift','conv_dl',lambda k,at:kettlebell(at),lambda g,k:X.pulled(With(g,k,dict(foot=lambda g,_,x,z,y=0.,**kw:g.foot(x,z,y=.016,**kw),hand=lambda g,_,x,y,z,t:g.hand(x,y,z+.17*k*k,t,straight=.3),trunk=lambda g,_,a,**kw:g.trunk(a-.16*sin(pi*k*.93),**kw))),k,.06,.10,IN,hy=.655,hz=-.28,y0=.29,y1=.865,feet=.15),view=62)
like('dumbbell-deadlift','conv_dl',db,lambda g,k:X.pulled(g,k,.29,.06,(-.25,0,1),hy=.63,y0=.27,y1=.835,feet=.13),view=62)
like('pause-deadlift','conv_dl');like('rack-pull','conv_dl',lambda k,at:barbell(yz(at))+[('box',(s*.55,.235,.15),(.10,.47,.30),'frame') for s in(1,-1)],lambda g,k:DL(g,.42+.58*k),main=['glutes','erectors','upper_traps'],help=['hamstrings','lats','forearm_flexors'])
like('deficit-deadlift','conv_dl',lambda k,at:barbell(yz(at))+[('box',(0,.024,.04),(.52,.048,.42),'frame')],lambda g,k:X.pulled(With(g,k,dict(foot=lambda g,_,x,z,y=0.,**kw:g.foot(x,z,y=.06,**kw))),k,.26,.15,IN,hy=.665,hz=-.30,y0=.235,y1=.84))
RD=f('rdl');like('stiff-leg-deadlift','rdl',None,mod(RD,hips=lambda g,k,y,z:g.hips(.90-.025*k,-.02-.17*k),trunk=lambda g,k,a:g.trunk(a*1.05)))
like('ez-bar-romanian-deadlift','rdl',ezbig);like('banded-romanian-deadlift','rdl',under_feet)
like('smith-machine-rdl','rdl',lambda k,at:smith(at,.13),lambda g,k:g.add(g.fist()[0][...,2:]-.13,30) or RD(With(g,k,dict(hips=lambda g,_,y,z:g.hips(y,z-.02*k))),k))
def gm(g,k):SQ(With(g,k,dict(hips=lambda g,_,y,z:g.hips(.90-.05*k,-.02-.21*k),trunk=lambda g,_,a:g.trunk(-.08-1.12*k),head=lambda g,_,a:g.head(-.08-.85*k),foot=lambda g,_,*a,**kw:g.foot(.14,.0,turn=.1),knee=lambda g,_,a:g.knee(.05))),k)
HG=dict(main=['hamstrings','glutes'],help=['erectors','adductors'],view=68)
like('good-morning','squat',bb,gm,**HG);like('smith-machine-good-morning','squat',lambda k,at:smith(at),mod(gm,hips=lambda g,k,y,z:g.hips(.90-.05*k,-.05-.37*k),foot=lambda g,k,*a,**kw:g.foot(.14,-.05,turn=.1)),**HG)
def bgm(g,k):gm(With(g,k,dict(add=0,elbow=0)),k);g.fistat(rel(g,.03,.02,.17),22);g.elbow(1,-.4,.2,w=1.);g.thumb(-.2,.6,-.4,w=.6,straight=.3)
like('bodyweight-good-morning','squat',none,bgm,**HG)
def neck_band(k,at):
    """From under the feet to the hands in front of the shoulders, and round the back of the neck."""
    n,s=at('c_neck'),at('c_spine3');u=(n-s)*[0,1,1];u=u/np.linalg.norm(u);f=np.array([0,-u[2],u[1]]);P=[at('fist_l')[0]]+[n*[0,1,1]+u*a+f*b+A_([x,0,0]) for x,a,b in [(x,a,b-(.045*k if b<0 else 0)) for x,a,b in NECK]]+[at('fist_r')[0]]
    return [strap(at('fist_'+q)[0],at(q+'_ball')*[1,0,1]+A_([0,.012,.01])) for q in 'lr']+[strap(a,b) for a,b in zip(P,P[1:])]
NECK=[(.115,.055,.045),(.085,.07,-.03),(.05,.08,-.09),(0,.085,-.112),(-.05,.08,-.09),(-.085,.07,-.03),(-.115,.055,.045)]
def ngm(g,k):gm(With(g,k,dict(add=0,elbow=0)),k);g.fistat(rel(g,-.04,.12,.17),22);g.elbow(1,-.6,.1,w=1.);g.thumb(-.2,.8,-.2,w=.6,straight=.3)
like('banded-good-morning','squat',neck_band,ngm,**HG)
def pull_thr(p):
    def fn(g,k):
        q=k;g.hips(.80+.10*q,-.24*(1-q));g.trunk(-1.10*(1-q)+.02);g.head(-.6*(1-q));g.foot(.23,.0,turn=.25);g.knee(.15);a=-.24+.90*k;s=g.P('l_uparm');c=g.fist()[0];g.add((c-s)[...,1:]-(.555+.026*k)*A_([-cos(a),sin(a)]),20);g.handx(.055);g.thumb(-1,0,0,w=2)
    return fn
def thr_gear(st):
    def fn(k,at):l,r=at('fist_l')[0],at('fist_r')[0];m=(l+r)/2;p=A_([0,.14,-1.0]);return [('rod',pt(m),pt(p),.008 if not st else .004,'cable'),('rod',pt(l),pt(r),.013,'pad')]+(pulley(p)+stack(0,-1.14,.36*k) if st else post(0,-1.05,1.0)+[('box',(0,.03,-1.05),(.5,.06,.4),'frame')])
    return fn
like('cable-pull-through','rdl',thr_gear(1),pull_thr(0),main=['glutes','hamstrings'],help=['erectors'],starts_up=False,view=75);like('band-pull-through','rdl',thr_gear(0),pull_thr(0),main=['glutes','hamstrings'],help=['erectors'],starts_up=False,view=75)
# ---------------- bridges and thrusts
HT=f('hip_thrust');GB=f('glute_bridge');shoulder_bench=[('box',(0,.1975,-.50),(1.1,.395,.34),'pad')]
def on_hips(g,y,x,thumb,w=22):g.hand(x,y,.03,thumb,w=w,straight=.4);g.elbow(.8,-.1,-.5,w=.6)
HTx=lambda x,th,up=0.:mod(HT,hand=lambda g,k,_,y,z,t,**kw:g.hand(x,y+up+.025*(1-k),z,th,**kw))
like('dumbbell-hip-thrust','hip_thrust',lambda k,at:one_db((at('fist_l')[0]+at('fist_r')[0])/2,(1,0,0),.065,.105)+shoulder_bench,HTx(.17,IN,.035));like('kettlebell-hip-thrust','hip_thrust',lambda k,at:kettlebell(at,down=(0,-.05,1))+shoulder_bench,mod(HT,hand=lambda g,k,_,y,z,t,**kw:g.hand(.10,y+.06+.03*(1-k),-.09,IN,**kw)))
like('smith-machine-hip-thrust','hip_thrust',lambda k,at:smith(at,.03)+shoulder_bench);knees=lambda k,at:[('rod',pt(at(q+'_lowleg'),(0,0,-.10)),pt(at(q+'_lowleg'),(0,.0,-.055)),.090,'pad') for q in 'lr']+[strap(pt(at('l_lowleg'),(0,.08,-.08)),pt(at('r_lowleg'),(0,.08,-.08)),.012)]
like('banded-hip-thrust','hip_thrust',plus(knees,lambda k,at:shoulder_bench),lambda g,k:(HT(With(g,k,dict(hand=0,elbow=0)),k),g.at('l_wrist',.42,.475,-.40,w=12),g.elbow(1,.35,-.1,w=1.5)),main=['glutes','side_glutes'],help=['hamstrings','quads'])
like('banded-glute-bridge','glute_bridge',knees,main=['glutes','side_glutes'],help=['hamstrings']);like('glute-bridge-hold','glute_bridge',None,fixed(GB,.97),**HOLD)
like('barbell-glute-bridge','glute_bridge',bb,lambda g,k:(GB(With(g,k,dict(palm=0,add=0)),k),g.hand(.34,.118+.242*k+.165,.0,IN,w=22,straight=.4),g.elbow(1,-.3,-.2,w=.6)))
like('balance-dome-glute-bridge','glute_bridge',lambda k,at:dome(at,.17,.42),lambda g,k:GB(With(g,k,dict(foot=lambda g,_,x,z,y=0.,**kw:g.foot(x,.38,y=.175,**kw))),k))
def ball(z,y=.275,r=.275,x=0.):
    """An exercise ball."""
    return balls.ball((x,y,z),r,'frame')
like('stability-ball-hip-bridge','glute_bridge',lambda k,at:ball(-.42,.25,.25),lambda g,k:(g.hips(.375+.21*k,.0),g.trunk(pi/2-.50+.47*k),g.head(pi/2-.60+.42*k,w=8),g.foot(.15,.42-.0*k,y=.012,turn=.12),g.kneex(.15,6),g.fistat(rel(g,-.16,.185,.13),20),g.elbow(1,-.2,-.1,w=1.)))

# ---------------- curls
BC=f('barbell_curl');DC=f('db_curl');HC=f('hammer_curl');RC=dict(main=['brachioradialis','forearm_extensors'],help=['biceps','brachialis'])
SAME.update({'repdb-barbell-curl':'barbell_curl','repdb-machine-bicep-curl':'preacher_curl'})
like('close-grip-barbell-curl','barbell_curl',None,mod(BC,handx=lambda g,k,x:g.handx(.19),upperarm=lambda g,k,x,y,z:g.upperarm(x+.09,y,z+.30-.06*k)));like('close-grip-ez-bar-curl','ez_curl',None,mod(f('ez_curl'),handx=lambda g,k,x:g.handx(.14),upperarm=lambda g,k,x,y,z:g.upperarm(x+.06,y,z+.17+.04*k)))
like('strict-curl','barbell_curl',lambda k,at:small(k,at)+[('box',(0,1.05,-.20),(1.2,2.1,.06),'frame')])
def cheat(g,k):BC(With(g,k,dict(trunk=lambda g,_,a:g.trunk(-.22+.40*smo(k*1.3)),hips=lambda g,_,y,z:g.hips(.89+.01*k,-.05+.06*k))),k)
like('cheat-curl','barbell_curl',None,cheat,help=['brachialis','brachioradialis','erectors','front_delts'])
def drag(g,k):stand(g,.14,.02+.03*k);g.hand(.23,.86+.29*k,.135+.02*k,OUT,straight=.6);g.elbow(.3,-.2,-1,w=1.5)
like('drag-curl','barbell_curl',None,drag)
like('kettlebell-curl','db_curl',kbs);like('double-kettlebell-bicep-curl','db_curl',kbs);like('kettlebell-curl-iso-hold','db_curl',kbs,fixed(DC,.52),**HOLD);like('kettlebell-hammer-curl','hammer_curl',kbs,mod(HC,upperarm=lambda g,k,x,y,z:g.upperarm(.34,y,z),forearm=lambda g,k,x,y,z:g.forearm(.24,y,z)))
def rope(p,L=.26):
    def fn(k,at):
        l,r=at('fist_l')[0],at('fist_r')[0];m=(l+r)/2;d=A_(p)-m;d=d/np.linalg.norm(d);a=m+d*(L*L-((l-r)@(l-r))/4)**.5;return [('rod',pt(a),pt(p),.004,'cable')]+pulley(p)+[('rod',pt(a),pt(q),.010,'pad') for q in(l,r)]
    return fn
like('cable-hammer-curl','hammer_curl',plus(rope((0,.12,.62)),lambda k,at:stack(0,.75,.45*k)),mod(HC,forearm=lambda g,k,x,y,z:g.forearm(.12-.37*smo(k*1.6),y,z+.12*(1-k)),upperarm=lambda g,k,x,y,z:g.upperarm(.20,y,z+.10)))
like('incline-hammer-curl','incline_db_curl',None,mod(f('incline_db_curl'),thumb=lambda g,k,*a,**kw:g.thumb(0,sin(.1+2*k),cos(.1+2*k),w=3)),main=['brachialis','brachioradialis','biceps'],help=[])
like('reverse-curl','barbell_curl',None,mod(BC,thumb=lambda g,k,*a,**kw:g.thumb(*IN)),**RC);like('ez-bar-reverse-curl','ez_curl',None,mod(f('ez_curl'),upperarm=lambda g,k,x,y,z:g.upperarm(x,y,z+.10),thumb=lambda g,k,*a,**kw:g.thumb(-1,sin(.3+2*k)*.35,cos(.3+2*k)*.35,w=3)),**RC)
def pre(gear):return lambda k,at:gear(k,at)+seat(at,-.18,.16)+preach_pad(at)
like('barbell-preacher-curl','preacher_curl',pre(small));like('db-preacher-curl','preacher_curl',pre(db),lambda g,k:preach(g,k,.18))
like('preacher-hammer-curl','preacher_curl',pre(db),lambda g,k:preach(With(g,k,dict(thumb=lambda g,_,*a,**kw:g.thumb(0,sin(.95+1.65*k),cos(.95+1.65*k),w=3))),.10+.90*k,.21),main=['brachialis','brachioradialis','biceps'],help=[])
def spider(x,th):
    def fn(g,k):b=.12+1.85*k;prone_incline(With(g,k,dict(hand=0,elbow=0)),k,.2,.2,th);g.upperarm(.02,-1,.05);g.forearm(-.02,-cos(b),sin(b),w=6);g.handx(x);g.thumb(*th,w=3)
    return fn
SPI=dict(main=['biceps'],help=['brachialis','brachioradialis'],view=70,ref=None)
like('spider-curl','cs_row',lambda k,at:dumbbells(at)+[at('chest:-.02:.52:.28')]+prone_bench(at)[1:],spider(.19,OUT),**SPI);like('ez-bar-spider-curl','cs_row',lambda k,at:ez(k,at)+prone_bench(at),spider(.13,(1,0,.3)),**SPI)
def zott(g,k):
    """Palms up on the way up, palms down on the way down."""
    t=2*even(k);t=t if t<1 else t-1;q=smo(t/.40) if t<.40 else 1-smo((t-.60)/.38);ph=pi*smo((t-.36)/.28)*(t<.8)+pi*(1-smo((t-.90)/.10))*(t>=.8);a=.20+1.95*q;g.hips(.90,0);g.trunk(.02);g.foot(.14,.0);g.upperarm(.26,-1,-.02+.14*q);g.forearm(.26,-cos(a),sin(a));w=min(1,q*2.2);s=(1-w)+sin(ph)*w;g.thumb(cos(ph)*w,s*sin(a),s*cos(a),w=3)
like('zottman-curl','db_curl',None,zott,cycle=7.,poses=121)
# ---------------- triceps
SAME.update({'repdb-overhead-tricep-extension':'db_oh_ext','repdb-dumbbell-tricep-extension':'db_oh_ext'})
OX=f('db_oh_ext')
like('barbell-overhead-extension','db_oh_ext',small,mod(OX,handx=lambda g,k,x:g.handx(.15),forearm=lambda g,k,x,y,z,w=6:g.forearm(-.12,y,z,w=w),thumb=lambda g,k,*a,**kw:g.thumb(-1,0,0,w=2)));like('ez-bar-overhead-extension','db_oh_ext',ez,mod(OX,handx=lambda g,k,x:g.handx(.13),forearm=lambda g,k,x,y,z,w=6:g.forearm(-.14,y,z,w=w),thumb=lambda g,k,*a,**kw:g.thumb(-1,0,.2,w=2)))
like('kettlebell-overhead-tricep-extension','db_oh_ext',lambda k,at:kettlebell(at,down=(0,-1,-.45)),mod(OX,handx=lambda g,k,x:g.handx(.05)))
like('v-bar-tricep-pushdown','pushdown',lambda k,at:[('rod',(0,yz(at)[1]+.07,yz(at)[2]),(s*.10,yz(at)[1]-.02,yz(at)[2]),.014,'steel') for s in(1,-1)]+gear_of('pushdown')(k,at)[1:],mod(f('pushdown'),handx=lambda g,k,x:g.handx(.09),upperarm=lambda g,k,x,y,z:g.upperarm(x,y,z+.08),forearm=lambda g,k,x,y,z,w=5:g.forearm(-.28,y,z,w=w),thumb=lambda g,k,*a,**kw:g.thumb(-.9,.45,0)))
def kick(g,k):a=1.05;b=.10+1.45*k;row(With(g,k,dict(hand=0,elbow=0)),0);g.upperarm(.34,.12,-1,w=8);g.forearm(.16,-cos(b),-sin(b),w=8);g.thumb(-.1,-sin(b),cos(b),w=2)
like('tricep-kickback','bent_barbell_row',db,kick,view=95,**dict(TRI,ref=lambda k:{'clavicle_rz':-.1}))
def kc(k,at):p=(0,.42,.95);return [q for s in 'lr' for q in handles(at,at('fist_'+s)[1],.06)[(s=='r'):(s=='r')+1]+[('rod',pt(at('fist_'+s)[0]),p,.004,'cable')]]+pulley(p)+stack(0,1.10,.42*k)
like('cable-tricep-kickback','bent_barbell_row',kc,kick,view=95,**dict(TRI,ref=lambda k:{'clavicle_rz':-.1}))
def bench_dips(g,k):g.hips(.425-.17*k,.04+.06*k);g.trunk(-.02);g.foot(.13,.82,y=.0,turn=.1,pitch=.55);g.kneex(.13,4);g.palm(.27,-.10,y=.475,w=30);g.elbow(.3,.2,-1,w=1.5)
like('bench-dips','dip',main=['triceps'],help=['lower_chest','front_delts'],gear=lambda k,at:[(q[0],(q[1][2],q[1][1],q[1][0]-.24),(q[2][2],q[2][1],q[2][0]),q[3]) for q in flat_bench(.445,-.6,.6)],fn=bench_dips,view=62)
like('straight-bar-dips','dip',lambda k,at:[('rod',(-.62,1.10,.10),(.62,1.10,.10),.018,'steel')]+[('box',(s*.62,.55,.10),(.07,1.12,.07),'frame') for s in(1,-1)]+[('box',(s*.62,.03,.10),(.07,.06,.8),'frame') for s in(1,-1)],mod(f('dip'),hips=lambda g,k,y,z:g.hips(1.11-.24*k,-.12-.15*k),trunk=lambda g,k,a:g.trunk(-.10-.50*k),hand=lambda g,k,x,y,z,t:g.hand(.25,y,.10,IN)),main=['triceps','lower_chest'])
like('triceps-dip-hold-bars','dip',None,fixed(f('dip'),.06),**HOLD);like('triceps-dip-hold-bench','dip',gear_of('repdb-bench-dips'),fixed(bench_dips,.10),view=62,main=['triceps'],help=['lower_chest','front_delts'],**HOLD)
def assist(axle,L=.85):
    """Pad for the knees at the end of an arm that the weight tower pushes up. axle = its height, halfway the pad's way."""
    def fn(k,at):
        y=float(at('l_lowleg')[1])-.075;p=A_([0,axle,-.88]);dy=y-.10-axle;e=A_([0,y-.10,p[2]+(L*L-dy*dy)**.5]);u=(e-p)/L;T=machines.T;hi=axle+.10
        return [('box',(0,y,e[2]),(.38,.07,.44),'pad'),('box',(0,y-.045,e[2]),(.24,.02,.30),'frame'),T(p,e,w=.06,h=.07),*machines.hub(p,r=.06),*machines.hub(e,r=.045),*[T((s*.05,.05,-.88),(s*.05,hi,-.88),w=.022,h=.10) for s in(1,-1)],T((0,.045,-.42),(0,.045,-1.16),w=.08,h=.06)]+machines.cabinet(0,-1.16,.30*(1-k),1.55)
    return fn
KN=dict(thigh=lambda g,k,*a,**kw:g.thigh(.06,-1,.03),shin=lambda g,k,*a,**kw:g.shin(0,-.02,-1),toes=lambda g,k,*a,**kw:g.toes(0,-.35,-1,w=2))
like('assisted-dips','dip',lambda k,at:gear_of('dip')(k,at)+assist(.375)(k,at),mod(f('dip'),hips=lambda g,k,y,z:g.hips(y+.0,z),**KN))
like('assisted-pull-ups','pull_up',lambda k,at:pull_up_gear(k,at)+assist(.63)(k,at),mod(f('pull_up'),foot=lambda g,k,*a,**kw:(g.thigh(.06,-1,.03),g.shin(0,-.02,-1),g.toes(0,-.35,-1,w=2))))
like('band-assisted-pull-ups','pull_up',lambda k,at:pull_up_gear(k,at)+[strap((s*.05,2.08,.12),pt((at('l_lowleg')+at('r_lowleg'))/2*[0,1,1],(s*.10,-.06,-.02)),.009) for s in(1,-1)]+[strap(*[pt((at('l_lowleg')+at('r_lowleg'))/2*[0,1,1],(s*.16,-.065,-.02)) for s in(1,-1)],.012)],X.E['repdb-assisted-pull-ups']['fn'])
# ---------------- calves
CA=f('calf');step_=lambda k,at:[('box',(0,.05,.16),(.56,.10,.24),'frame')]
SAME['repdb-dumbbell-calf-raise']='calf'
def bar_calf(g,k):CA(With(g,k,dict(upperarm=0,forearm=0,thumb=0)),k);n=g.P('c_neck');g.fistat((n*[0,1,1])+A_([.36,-.02,-.095]),28);g.add(g.fist()[1]-A_([-1,0,0]),3);g.elbow(.1,-1,-.35,w=1.)
like('barbell-calf-raise','calf',plus(bb,step_),bar_calf);like('smith-machine-calf-raise','calf',plus(lambda k,at:smith(at),step_),bar_calf)
like('calf-raise-hold','calf',step_,fixed(CA,.97),**HOLD)
def mcalf(g,k):CA(With(g,k,dict(upperarm=0,forearm=0,thumb=0)),k);g.fistat(g.P('l_uparm')+A_([.03,.03,.17]),25);g.thumb(0,.3,1,w=1,straight=.4);g.elbow(.5,-1,.1,w=.8)
def mcalf_gear(k,at):
    return machines.mcalf(k,at,step_(k,at))
like('machine-calf-raise','calf',mcalf_gear,mcalf)
# ---------------- wrists
SAME['repdb-wrist-curl']='db_wrist_curl'
KW=lambda k,at:[q for s in 'lr' for q in kettlebell(at,False,s,down=(0,-.75,.75))]
like('kettlebell-wrist-curl','db_wrist_curl',lambda k,at:KW(k,at)+flat_bench(at('seat'),-.45,.22),lambda g,k:X.wrists(g,k,far=.03));like('ez-bar-wrist-curl','repdb-barbell-wrist-curl',lambda k,at:ez(k,at)+flat_bench(at('seat'),-.45,.22))
def rwrist(g,k,far=0.):X.wrists(g,k,far,-.85+1.05*k,-1,4)
like('db-reverse-wrist-curl','db_wrist_curl',None,rwrist,main=['forearm_extensors']);like('kettlebell-reverse-wrist-curl','db_wrist_curl',gear_of('repdb-kettlebell-wrist-curl'),lambda g,k:rwrist(g,k,.03),main=['forearm_extensors'])
like('cable-wrist-curl','repdb-barbell-wrist-curl',lambda k,at:cable((0,.10,1.05))(k,at)+flat_bench(at('seat'),-.45,.22))
# ---------------- push-ups and planks
PU=f('push_up');PL=f('plank');pal=lambda x,e=(.75,.5,-.65),z=.04,y=.048:dict(palm=lambda g,k,_,z0,**kw:g.palm(x,z,y=y),elbow=el(*e))
like('close-grip-push-ups','push_up',None,mod(PU,**pal(.20,(.45,.4,-1))),main=['triceps','lower_chest'],help=['front_delts','upper_chest']);like('diamond-push-ups','push_up',None,mod(lambda g,k:PU(g,.66*k),**pal(.09,(1,.3,-.6),.03)),main=['triceps','lower_chest'],help=['front_delts','upper_chest']);like('wide-grip-push-ups','push_up',None,mod(PU,**pal(.40,(1,.5,-.2))))
like('high-plank','plank',none,fixed(PU,.02),starts_up=False,flat=True,**{k:v for k,v in HOLD.items() if k!='starts_up'})
def raised(h,top=0.,z=-1.26):
    """Push-up with the feet on something of height h or the hands on something of height top."""
    def fn(g,k):
        a=.315-.255*k+np.arcsin((top-h)/1.35);d=A_([0,sin(a),cos(a)]);A=A_([.08,.190+h,z]);H=A+d*.835;g.hips(H[1],H[2]);g.trunk(-(pi/2-a));g.head(-(pi/2-a)+.1);g.add(g.P('l_foot')-A,25);g.add(g.P('l_ball')-A-A_([0,-.132,.050]),20);g.shin(0,-sin(a),-cos(a),w=4);g.palm(.27,z+1.30*cos(np.arcsin((top-h)/1.35)),y=.048+top);g.elbow(.75,.5,-.65,w=1.)
    return fn
def stool(y,z,d=.34):return [('box',(0,y-.035,z),(1.0,.07,d),'pad')]+[('box',(s*.42,(y-.07)/2,z),(.07,y-.07,.07),'frame') for s in(1,-1)]+[('box',(s*.42,.02,z),(.07,.04,d+.1),'frame') for s in(1,-1)]
like('decline-push-up','push_up',lambda k,at:stool(.42,-1.28),raised(.42),main=['upper_chest','front_delts'],help=['triceps','lower_chest']);like('incline-push-ups','push_up',lambda k,at:stool(.42,float((at('l_wrist')[2]+at('l_middle1')[2])/2)),raised(0,.42),main=['lower_chest'],help=['triceps','front_delts','upper_chest'])
like('incline-plank-hold','plank',gear_of('repdb-incline-push-ups'),fixed(raised(0,.42),.02),flat=True,**HOLD)
def knee_pu(g,k):a=.45-.36*k;d=A_([0,sin(a),cos(a)]);K=A_([.09,.075,-.86]);H=K+d*.425;g.hips(H[1],H[2]);g.trunk(-(pi/2-a));g.head(-(pi/2-a)+.1);g.at('l_lowleg',*K);g.shin(0,.55,-.85);g.toes(0,.6,-.8,w=2);g.palm(.27,.04,y=.048);g.elbow(.75,.5,-.65,w=1.)
like('knee-push-ups','push_up',None,knee_pu)
like('deficit-push-ups','push_up',lambda k,at:[('box',(s*.27,.05,.07),(.20,.10,.26),'frame') for s in(1,-1)],mod(lambda g,k:PU(g,k*1.18),palm=lambda g,k,x,z,y:g.palm(.27,z,y=y+.10)))

# ---------------- one arm: the left arm works, the legs stand as in the base movement
NOARM=dict(hand=0,upperarm=0,forearm=0,thumb=0,handx=0,elbow=0,fistat=0,palm=0)
def on_hip(s):s.add(s.P('l_wrist')-s.P('l_upleg')-A_([.145,.11,.05]),12);s.elbow(1,.1,-.5,w=1.5);s.add(s.fist()[1]-A_([0,-.2,1]),1)
def one(fn,rest=hang,k0=0.):
    def h(g,k):fn(g,k);fn(With(g.r,k,NOARM),k);g.pelvis();rest(g.r)
    return h
L1=dict(one_sided=True,side='l')
kb1=lambda k,at:kettlebell(at,False,'l');rk1=lambda k,at:kettlebell(at,False,'l',down=(.75,-.45,-.35));db1=lambda k,at:held(at)
like('one-arm-kettlebell-bicep-curl','db_curl',kb1,one(DC),**L1);like('single-arm-hammer-curl','hammer_curl',db1,one(HC),**L1)
def cross(g,k):a=.15+1.95*k;stand(g,.14,.02);g.upperarm(.34,-1,.14+.22*k);g.forearm(.18-.80*smo(k*1.1),-cos(a),sin(a));g.thumb(-.25*k,sin(a),cos(a))
like('cross-body-hammer-curl','hammer_curl',lambda k,at:db1(k,at),one(cross),**L1)
ohp1=f('standing_db_ohp');like('one-arm-dumbbell-shoulder-press','standing_db_ohp',db1,one(ohp1,on_hip),**L1);like('one-arm-dumbbell-push-press','standing_db_ohp',db1,one(dipped(ohp1),on_hip),work=1.1,**L1)
KP=X.E['repdb-double-kettlebell-overhead-press']['fn'];like('one-arm-kettlebell-shoulder-press','standing_db_ohp',rk1,one(KP,on_hip),**L1);like('one-arm-kettlebell-push-press','standing_db_ohp',rk1,one(dipped(KP),on_hip),work=1.1,**L1)
like('one-arm-kettlebell-bottoms-up-press','standing_db_ohp',lambda k,at:kettlebell(at,False,'l',down=(0,1,0)),one(lambda g,k:press(g,k,.23,.21,1.37,1.95,.20,.0,.02,(.15,-1,.35),(-1,0,-.8*(1-k))),on_hip),main=['front_delts','side_delts','forearm_flexors'],help=['triceps','rotator_cuff','upper_traps'],room=1.2,**L1)
like('kettlebell-bottoms-up-hold','standing_db_ohp',lambda k,at:kettlebell(at,False,'l',down=(0,1,0)),one(fixed(lambda g,k:press(g,k,.23,.21,1.37,1.95,.20,.0,.02,(.15,-1,.35),(-1,0,-.8*(1-k))),.02),on_hip),main=['forearm_flexors','front_delts'],help=['biceps','rotator_cuff'],**dict(HOLD,**L1))
like('kettlebell-rack-hold','standing_db_ohp',rack,fixed(KP,.0),main=['abs','forearm_flexors'],help=['front_delts','upper_traps','erectors'],**HOLD);like('kettlebell-overhead-hold','standing_db_ohp',lambda k,at:kettlebell(at,False,'l',down=(.35,-.9,-.35)),one(fixed(KP,.97),on_hip),**dict(HOLD,**L1))
def pressing(fn,rest):
    def h(g,k):fn(g,k);fn(With(g.r,k,NOARM),k);g.pelvis();rest(g.r)
    return h
on_belly=lambda s:(s.at('l_wrist',.13,.715,-.20,w=14),s.elbow(1,-.1,0,w=1.),s.add(s.fist()[1]-A_([0,.2,-1]),1))
like('single-arm-dumbbell-bench-press','flat_db',lambda k,at:db1(k,at)+flat(k,at),pressing(f('flat_db'),on_belly),**L1);like('one-arm-kettlebell-floor-press','db_floor_press',rk1,pressing(f('db_floor_press'),lambda s:(s.palm(.42,-.12,y=.045,w=12),s.add(s.P('l_lowarm')[...,1:2]-.070,20),s.elbow(1,0,0,w=.5))),room=1.15,**L1)
def fgb(g,k):
    y=.36;
    for s in(g,g.r):s.hips(y,0);s.trunk(pi/2+np.arcsin((y-.165)/.50));s.head(pi/2-.14,w=8);s.foot(.15,.36,y=.012,turn=.12);s.kneex(.15,6)
    g.hand(.24+.10*k,.70-.27*k,-.46+.05*k,IN);g.elbow(.75,-.2,.65,w=1.2);r=g.r;g.pelvis();r.palm(.38,-.12,y=.040,w=12);r.add(r.P('l_lowarm')[...,1:2]-.070,20)
like('one-arm-kettlebell-floor-glute-bridge-press','db_floor_press',rk1,fgb,flat='r',main=['lower_chest','glutes'],help=['triceps','front_delts','hamstrings'],room=1.15,**L1)
def supp(fn):
    """One hand rows, the other one rests on the thigh."""
    def h(g,k):fn(g,k);fn(With(g.r,k,NOARM),k);g.pelvis();r=g.r;r.add(r.P('l_wrist')-(r.P('l_lowleg')*.75+r.P('l_upleg')*.25)-A_([.02,.09,.02]),14);r.elbow(1,.2,-.3,w=1.)
    return h
like('one-arm-kettlebell-row','bent_barbell_row',kb1,supp(mod(row,hand=lambda g,k,x,y,z,t,**kw:g.hand(.29+.08*k,y-.03*k,z,FWD,**kw),elbow=el(.3,.7,-1))),**L1)
like('single-arm-chest-supported-dumbbell-row','cs_row',lambda k,at:db1(k,at)+prone_bench(at),one(f('cs_row'),lambda s:s.upperarm(.20,-1,.08) or s.forearm(.10,-1,.1)),**L1)
def lat1(g,k):
    f('lat_pd')(With(g,k,dict(hand=lambda g,_,x,y,z,t:g.hand(.22+.04*k,y,z,(-1+k,0,.2+k)),elbow=el(.35,-1,-.1))),k);f('lat_pd')(With(g.r,k,NOARM),k);g.pelvis();s=g.r;s.upperarm(.3,-1,.2);s.forearm(-.1,-.35,1);s.thumb(-.7,.1,.4,w=1)
def lat1_gear(k,at):c,a=at('fist_l');y=float(c[1]);return [('rod',pt(c,-a*.06),pt(c,a*.06),.015,'steel'),('rod',pt(c),(0,2.16,.16),.004,'cable')]+machines.pulldown(k,at,1.62-y)
like('one-arm-lat-pulldown','lat_pd',lat1_gear,lat1,ref=lambda k:{'l_clavicle_ry':.35*(1-k),'l_clavicle_rz':-.1*k},**L1)
SR=f('seated_row')
def sr1(g,k):SR(g,k);SR(With(g.r,k,NOARM),k);g.pelvis();s=g.r;s.upperarm(.15,-1,.35);s.forearm(-.05,-.45,1);s.thumb(-.7,.3,.3,w=1)
def sr1_gear(k,at):c,a=at('fist_l');return [('rod',pt(c,-a*.06),pt(c,a*.06),.015,'steel'),('rod',pt(c),(0,.72,1.14),.004,'cable')]+gear_of('seated_row')(k,at)[4:]
like('one-arm-seated-cable-row','seated_row',sr1_gear,sr1,ref=lambda k:{'l_clavicle_rz':.2-.45*k},**L1)
like('one-arm-dumbbell-preacher-curl','preacher_curl',lambda k,at:db1(k,at)+seat(at,-.18,.16)+preach_pad(at),lambda g,k:(preach(g,k,.18),preach(With(g.r,k,dict(forearm=0,handx=0,thumb=0)),k,.18),g.r.forearm(-.9,-.3,.5)),**L1)
def conc(g,k):
    for s in both(g):s.hips(.50,0);s.foot(.30,.30,turn=.45);s.kneex(.33,8)
    g.pelvis();g.trunk(-.62);g.head(-.75);b=.20+1.95*k;g.at('l_lowarm',.22,.53,.27,w=12);g.forearm(-.05-.25*k,-cos(b),sin(b)*.9);g.thumb(1,.3*k,.2,w=3);r=g.r;r.add(r.P('l_wrist')-(r.P('l_lowleg')*.8+r.P('l_upleg')*.2)-A_([0,.10,0]),14);r.elbow(1,.3,-.2,w=1.)
CN=dict(view=28,sit=True,**L1)
like('concentration-curl','db_curl',lambda k,at:db1(k,at)+flat_bench(at('seat'),-.45,.10),conc,room=1.07,**CN);like('kettlebell-concentration-curl','db_curl',lambda k,at:kb1(k,at)+flat_bench(at('seat'),-.45,.10),conc,room=1.07,**CN)
def ext1(g,k):OX(With(g,k,dict(handx=0,forearm=lambda g,_,x,y,z,w=6:g.forearm(-.30,y,z,w=w),thumb=lambda g,_,*a,**kw:g.thumb(-1,0,.3,w=1.5))),k)
like('single-arm-dumbbell-overhead-tricep-extension','db_oh_ext',db1,one(ext1,on_hip),**L1)
like('one-arm-kettlebell-tricep-kickback','bent_barbell_row',kb1,supp(kick),view=95,ref=lambda k:{'l_clavicle_rz':-.1},**TRI,**L1)
like('one-arm-kettlebell-front-squat','goblet',rk1,lambda g,k:([f('goblet')(With(s,k,dict(NOARM,foot=lambda g,_,x,z,y=0.,**kw:g.foot(x,z,y=.020,**kw))),k) for s in both(g)],g.pelvis(),g.fistat(rel(g,-.03,.115,.165),25),g.thumb(-.6,0,-.8,w=2,straight=.8),g.elbow(.2,-1,.45),g.r.upperarm(.7,-.3,.5),g.r.forearm(.5,-.1,1)),main=['quads','glutes'],help=['adductors','abs','front_delts'],**L1)
def sw1(fn):
    def h(g,k):fn(g,k);fn(With(g.r,k,dict(NOARM,add=0)),k);g.pelvis();g.r.upperarm(.55,-1,-.35+.5*k);g.r.forearm(.40,-1,-.1+.4*k)
    return h
KS=f('kettlebell_swing');kswg=lambda gr:lambda k,at:gr(at,at('fist_l')[0]-at('l_uparm'))
like('one-arm-kettlebell-swing','kettlebell_swing',kswg(lambda at,d:kettlebell(at,False,'l',down=d)),sw1(mod(KS,handx=lambda g,k,x:g.handx(.01+.12*k))),**L1)
def along(k,at):c=at('fist_l')[0];d=c-at('l_uparm');d=d/np.linalg.norm(d);return one_db(c+d*.09,d,.047,.05)
like('one-arm-dumbbell-swing','kettlebell_swing',along,sw1(mod(KS,handx=lambda g,k,x:g.handx(.01+.12*k))),**L1)
def bend(g,k):
    for s in both(g):s.hips(.90,0);s.foot(.14,.0)
    r=.42*k;g.spine(sin(r)-.10*(1-k),cos(r),0);g.look(sin(r),cos(r),0);g.pelvis();g.add(g.W('c_neck')[...,2:]+.0,5);W=g.P('l_uparm');c=g.fist()[0];g.add((c-W)[...,1:]-A_([-.565,.03]),18);g.add(c[...,:1]-(.27+.02*k),12);g.thumb(0,0,1);on_hip(g.r)
like('dumbbell-side-bend','db_shrug',db1,bend,view=10,main=['obliques'],help=['abs','erectors'],ref=None,**L1)
for i in('one-arm-kettlebell-front-squat','one-arm-kettlebell-swing','one-arm-dumbbell-swing'):X.E['repdb-'+i]['side']=None
# ---------------- one leg
SAME.update({'repdb-lunge':'lunge','repdb-db-lunge':'lunge'})
def back_bar(g,s):s.fistat(rel(s,-.015,-.095,.36),25);s.add(s.fist()[1]-A_([-1,0,0]),3);s.elbow(.1,-1,-.35,w=1.)
def legs(fn,arms):
    """fn(g,k) only for the legs and the trunk, then arms(g,s) for each side."""
    def h(g,k):
        fn(g,k)
        for s in both(g):arms(g,s)
    return h
ss_floor=lambda g,k:ssquat(g,k,rear_floor);ss_bench=lambda g,k:ssquat(g,k,rear_bench);hips_=lambda g,s:on_hip(s);dbh=lambda g,s:hang(s,.18)
like('split-squat','bss',none,legs(ss_floor,hips_));like('isometric-split-squat','bss',none,fixed(legs(ss_floor,hips_),.92),**{**HOLD});like('dumbbell-split-squat','bss',db,legs(ss_floor,dbh));like('smith-machine-split-squat','bss',lambda k,at:smith(at),legs(ss_floor,back_bar))
BX=lambda k,at:list(BENCH_X)
like('barbell-bulgarian-split-squat','bss',plus(bb,BX),legs(ss_bench,back_bar));like('kettlebell-bulgarian-split-squat','bss',plus(kbs,BX),legs(ss_bench,lambda g,s:hang(s,.24)));like('smith-machine-bulgarian-split','bss',plus(lambda k,at:smith(at),BX),legs(ss_bench,back_bar))
like('bodyweight-reverse-lunge','reverse_lunge',none,legs(lunge_back,hips_));like('barbell-reverse-lunge','reverse_lunge',bb,legs(lunge_back,back_bar));like('smith-machine-reverse-lunge','reverse_lunge',lambda k,at:smith(at),legs(lunge_back,back_bar));like('kettlebell-reverse-lunge','reverse_lunge',kbs,legs(lunge_back,lambda g,s:hang(s,.24)))
def gob(g,s):s.fistat(rel(s,-.11,.285,.06),22);s.thumb(-.8,.3,.1,w=1,straight=.4);s.elbow(.5,-1,.1,w=.8)
def lunge_arms(arms):
    def h(g,k):
        t,q=X.gait(k,.64,sway=.12,roll=(.75,.55),lift=.12);one_leg(g,.90-.39*sin(pi*t)**2,0,-.06-.06*sin(pi*t)**2)
        for s,(z,up,r) in zip(both(g),q):step(s,.09,z,up,r);s.kneex(.10,5);arms(g,s)
    return h
like('barbell-lunge','lunge',bb,lunge_arms(back_bar));like('kettlebell-goblet-lunge','lunge',lambda k,at:kettlebell(at,down=(0,-1,.1)),lunge_arms(gob))
def rdl1(g,k):
    a=.05+1.28*k;one_leg(g,.90-.02*k,-.10*k,-a,-a*.8);g.foot(.07,.0,turn=.02);g.kneex(.075,5);c=a-.03;r=g.r;r.thigh(.02,-cos(c),-sin(c),w=10);r.shin(0,-cos(c)-.15*(1-k),-sin(c)-1.05*(1-k)**1.5,w=9);r.toes(0,-.75-.1*k,.55-.7*k,w=2)
def drop(s,x,z=.10):o=s.P('l_uparm');c=s.fist()[0];s.add((c-o)[...,1]+.57,22);s.add((c-o)[...,2]-.03,12);s.add(c[...,:1]-x,12);s.thumb(0,0,1,w=3)
R1=dict(main=['hamstrings','glutes'],help=['erectors','side_glutes','adductors'],view=74,starts_up=True,**L1)
like('single-leg-romanian-deadlift','rdl',none,legs(rdl1,lambda g,s:drop(s,.17)),**R1);like('single-leg-rdl-hold','rdl',none,fixed(legs(rdl1,lambda g,s:drop(s,.17)),.96),**dict(R1,**HOLD));like('kettlebell-single-leg-deadlift','rdl',kbs,legs(rdl1,lambda g,s:drop(s,.27)),**R1)
opp=lambda at:one_db(*at('fist_r'),.047,.07)
like('one-arm-single-leg-dumbbell-romanian-deadlift','rdl',lambda k,at:opp(at),legs(rdl1,lambda g,s:drop(s,.24)),**R1);like('one-arm-single-leg-kettlebell-romanian-deadlift','rdl',lambda k,at:kettlebell(at,False,'r'),legs(rdl1,lambda g,s:drop(s,.27)),**R1)
def kick1(g,k):
    a=.05+1.12*k;one_leg(g,.90-.08*k,-.18*k,-a,-a*.75);g.foot(.09,.05,turn=.05);g.kneex(.10,5);onto_toes(g.r,.10,-.24,.55);g.r.kneex(.10,4)
like('double-db-kickstand-deadlift','rdl',db,legs(kick1,lambda g,s:drop(s,.25)),**R1);like('db-kickstand-deadlift','rdl',lambda k,at:db1(k,at),legs(kick1,lambda g,s:drop(s,.25) if s is g else on_hip(s)),**R1);like('kettlebell-kickstand-deadlift','rdl',kb1,legs(kick1,lambda g,s:drop(s,.25) if s is g else on_hip(s)),**R1)
def bridge1(fn,lift):
    def h(g,k):
        fn(g,k);fn(With(g.r,k,dict(foot=0,kneex=0,hand=0,elbow=0)),k);g.r.thigh(.03,.62+.0*k,.78,w=12);g.r.shin(0,.5,.86,w=10);g.r.toes(0,.7,.5,w=1)
    return h
def gb1(g,k):bridge1(GB,0)(g,k);r=g.r;r.add(r.P('l_lowarm')[...,1:2]-.060,10)
like('single-leg-glute-bridge','glute_bridge',none,gb1,**L1);like('single-leg-glute-bridge-hold','glute_bridge',none,fixed(gb1,.97),**dict(HOLD,**L1))
def ht1(g,k):
    y=.27+.24*k;t=.95+.62*k
    for s in both(g):s.hips(y,0);s.trunk(t);s.head(t-.75-.05*k);s.at('l_wrist',.42,.485,-.40,w=20);s.upperarm(.80,.05+.30*(1-k),-.60,w=4);s.forearm(.10,-.05,.99,w=.01+4*k**4)
    g.pelvis();g.foot(.12,.47,y=.014,turn=.1);g.kneex(.13);r=g.r;r.thigh(.03,.45+.0*k,.85,w=12);r.shin(0,-.55,.75,w=8);r.toes(0,.3,.9,w=1)
like('single-leg-hip-thrust','hip_thrust',lambda k,at:list(shoulder_bench),ht1,**L1);like('single-leg-hip-thrust-hold','hip_thrust',lambda k,at:list(shoulder_bench),fixed(ht1,.97),**dict(HOLD,**L1))
