"""Common mistakes: an exercise the way it often goes wrong. The colour is red instead of orange and shows where the load goes instead.
    wrong('rdl','knees', movement, main=[...])     the exercise 'rdl' with another movement; everything not named stays as in the right one
    mark=['l_lowleg']                              rings around these joints, where the colour of a muscle does not explain the mistake
The clip is called rdl--knees. Pace and length stay the same, so that it can play beside the right one."""
from exercises import *
import exercises as X,library
from library import With,mod,f
LOOK=dict(main_muscle='#ff1236',main_core='#ff4a5e',main_dark='#7d0418',helping_muscle='#d8303f',background='#26191d',background_glow='#40282d')
MISTAKES={}
def wrong(base,name,fn,main,help=(),**kw):
    e=dict(X.E[base]);e.update(fn=fn,gear=kw.pop('gear',None) or library.gear_of(base),main=main,help=list(help),**kw);X.E[f'{base}--{name}']=e;MISTAKES.setdefault(base,[]).append(name)
def rings(file,cam,points,radius=.085):
    """Draws a glowing ring around each point (metres, y up) on a finished picture."""
    from PIL import Image,ImageDraw,ImageFilter
    im=Image.open(file).convert('RGB');w=im.width;n=3;M=np.linalg.inv(np.array(cam.matrix_world));f=w/2/np.tan(cam.data.angle/2);o=Image.new('L',(w*n,w*n));d=ImageDraw.Draw(o)
    for x,y,z in points:
        a,b,c,_=M@[x,-z,y,1.];u,v,r=w/2-f*a/c,w/2+f*b/c,-f*radius/c;d.ellipse([(u-r)*n,(v-r)*n,(u+r)*n,(v+r)*n],outline=255,width=round(w*n*.008))
    o=o.resize((w,w),Image.LANCZOS);line=np.asarray(o,float)[...,None]/255;glow=np.asarray(o.filter(ImageFilter.GaussianBlur(w*.014)),float)[...,None]/255*1.5;a=np.asarray(im,float);red=np.array([255,42,70.])
    a=a+(255-a)*np.clip(glow,0,1)*red/255*.8;a=a*(1-line)+np.array([255,96,112.])*line;Image.fromarray(np.clip(a,0,255).astype('u1')).save(file)
ease=lambda t:(lambda t:t*t*(3-2*t))(np.clip(t,0,1))

# ---------------- Romanian deadlift
def rdl_knees(g,k):
    """A squat with the bar in the hands: the hips go down instead of back."""
    a=.05+.72*k;g.hips(.90-.36*k,-.02-.17*k);g.trunk(-a);g.head(-a*.6);g.foot(.12,.0,turn=.1);s=g.P('l_uparm');c,t,_=g.fist();g.add((c-[.26,0,.13+.17*k])[...,[0,2]],30);g.add((c-s)[...,1]+.585,30);g.add(t-[-1,0,0],4);g.elbow(1,0,-.4,w=.5)
wrong('rdl','knees',rdl_knees,['quads'])
def rdl_back(g,k):
    """The hips stop early and the back rounds to get the bar lower."""
    a=.05+1.12*k;g.hips(.90-.04*k,-.02-.12*k);g.trunk(-a);g.head(-a*1.25);g.foot(.12,.0,turn=.1);s=g.P('l_uparm');c,t,_=g.fist();g.add((c-[.26,0,.13+.09*k])[...,[0,2]],30);g.add((c-s)[...,1]+.585,30);g.add(t-[-1,0,0],4);g.elbow(1,0,-.4,w=.5)
wrong('rdl','back',rdl_back,['erectors'],['mid_traps'],view=112,ref=lambda k:{'spine_bend0':.60*k,'spine_bend1':.72*k,'clavicle_rz':.35*k})

# ---------------- lat pulldown
def lat_pd_lean(g,k):
    """The body falls back and pulls the bar along: a row with momentum."""
    q=ease(k*1.25);g.hips(.55,0);g.trunk(.02+.72*q);g.head(.02+.5*q);g.foot(.17,.40);g.hand(.37,1.62-.56*k,.12+.05*k,IN);g.elbow(.45,-.8,-.5,w=.7)
wrong('lat_pd','lean',lat_pd_lean,['erectors'],['mid_traps','rhomboids'])
def lat_pd_shrug(g,k):
    """The shoulders stay at the ears and the arms do the work."""
    g.hips(.55,0);g.trunk(.02+.02*k);g.head(-.12*k);g.foot(.17,.40);g.hand(.37,1.62-.33*k,.12+.05*k,IN);g.elbow(.9,-.6,-.35,w=.7)
wrong('lat_pd','shrug',lat_pd_shrug,['upper_traps'],['biceps','brachialis'],ref=lambda k:{'clavicle_ry':.42,'clavicle_rz':.12*k})

# ---------------- lateral raise
def raise_swing(g,k):
    """A swing from the hips throws the weights up."""
    q=ease(k*1.6);a=.10+1.46*k;g.hips(.875+.025*q,-.07+.13*q);g.trunk(-.34+.56*q);g.head(-.2+.25*q);g.foot(.12,.0);g.upperarm(sin(a),-cos(a),.30-.2*k);g.forearm(sin(a+.02),-cos(a+.02),.45-.2*k);g.thumb(0,.15,1)
wrong('db_lat_raise','swing',raise_swing,['front_delts','erectors'],['upper_traps'],view=55)
def raise_shrug(g,k):
    """The shoulders go up with the weights, which end above the shoulders."""
    a=.12+1.78*k;g.hips(.90,0);g.trunk(-.03);g.head(-.05);g.foot(.12,.0);g.upperarm(sin(a),-cos(a),.12);g.forearm(sin(a+.02),-cos(a+.02),.28);g.thumb(0,.15,1)
wrong('db_lat_raise','shrug',raise_shrug,['upper_traps'],['front_delts'],ref=lambda k:{'clavicle_ry':.62*k})

# ---------------- deadlift and squat
wrong('conv_dl','back',f('conv_dl'),['erectors'],['mid_traps'],view=122,ref=lambda k:{'spine_bend0':.55*(1-k),'spine_bend1':.70*(1-k),'clavicle_rz':.3*(1-k)})
def on_back(g):
    """The bar on the upper back, as in the right squat."""
    s=g.P('c_spine3');n=g.P('c_neck');u=n-s;u=u/np.linalg.norm(u,axis=-1,keepdims=True);b=np.cross(np.array([1.,0,0]),u);c,a,_=g.fist();t=n+u*-.015-b*.095;g.add(c-(t*[0,1,1]+[.36,0,0]),30);g.add(a-[-1,0,0],3);g.elbow(.1,-1,-.35,w=1.)
def squat_knees(g,k):
    """The knees fall towards each other."""
    q=k*k*(3-2*k)*.3+k*.7;g.hips(.90-.40*q,-.02-.22*q);g.trunk(-.10-.52*q);g.head(-.05-.2*q);g.foot(.20,.02,y=.008*q,turn=.4,w=60);g.kneex(.185-.095*q,14);on_back(g)
wrong('squat','knees',squat_knees,['quads'],view=28,mark=['l_lowleg','r_lowleg'])
def squat_hips(g,k):
    """The hips come up first and the chest stays down, so the back has to lift the bar."""
    q=k*k*(3-2*k)*.3+k*.7;s=sin(pi*k)**1.3;g.hips(.90-.44*q**1.7,-.02-.24*q-.14*s);g.trunk(-.10-.60*q-.62*s);g.head(-.05-.3*q-.35*s);g.foot(.20,.02,turn=.4);g.knee(.35);on_back(g)
wrong('squat','hips',squat_hips,['erectors'],['hamstrings'],view=128)

# ---------------- presses
def bench_shoulders(g,k):
    """The shoulders come off the bench and roll forward, the elbows point straight out."""
    g.hips(.52,0);g.trunk(pi/2);g.head(pi/2-.05);g.foot(.24,.36,turn=.3);g.hand(.40,1.13-.31*k,-.52+.05*k,IN);g.elbow(1.,-.1,-.05,w=1.4)
wrong('bench','shoulders',bench_shoulders,['front_delts'],['triceps'],view=22,tilt=.42,mark=['l_uparm','r_uparm'],ref=lambda k:{'clavicle_rz':.38,'clavicle_ry':.16})
def push_up_sag(g,k):
    """The hips hang down between shoulders and feet."""
    a=.315-.255*k;sag=.15-.075*k;d=np.array([0,sin(a),cos(a)]);A=np.array([.08,.190,-1.26]);h=A+d*.835-[0,sag,.0];t=d*.50+[0,sag,0];r=np.arctan2(t[2],t[1]);g.hips(h[1],h[2]);g.trunk(-r);g.head(-r+.25)
    g.add(g.P('l_foot')-A,25);g.add(g.P('l_ball')-A-np.array([.0,-.132,.050]),20);g.palm(.27,.04,y=.048);g.elbow(.75,.5,-.65,w=1.)
wrong('push_up','hips',push_up_sag,['erectors'],['hip_flexors'],view=72,mark=['c_spine0'],ref=lambda k:{'spine_bend0':-.24+.10*k,'spine_bend1':-.16+.06*k})
def push_up_elbows(g,k):g_=.315-.235*k;X.prone(g,g_);g.palm(.34,.10,y=.048);g.elbow(1.,.25,.15,w=1.6)
wrong('push_up','elbows',push_up_elbows,['front_delts'],['triceps'],view=22,tilt=.30,ref=lambda k:{'clavicle_ry':.14*k})

# ---------------- rows and pulls
def seated_row_rock(g,k):
    """The whole body rocks forwards and back."""
    q=ease(k*1.15);g.hips(.42,0);g.trunk(-.48+1.02*q);g.head(-.3+.75*q);g.foot(.13,.70,.17,pitch=.95,turn=.05);g.hand(.075,.74+.04*k,.76-.62*k,(0,1,.15));g.elbow(.35,-1,-.2,w=1.)
wrong('seated_row','rock',seated_row_rock,['erectors'],['biceps','upper_traps'],view=112,ref=lambda k:{'clavicle_rz':.25-.25*k,'spine_bend1':.22*(1-k)})
def row_rise(g,k):
    """The chest comes up with the bar."""
    A=X.A_;a=1.05-.72*k;h=A([0,.82+.05*k,-.20+.13*k]);g.hips(h[1],h[2]);g.trunk(-a);g.head(-a*.8);g.foot(.14,.0,turn=.15)
    s=A([0,.82,-.20])+X.U(-1.05)*.47;c0=s-A([0,.555,-.04]);e=1.05-.72;c1=A([0,.87,-.07])+X.U(-e)*.09+X.F_(-e)*.18;c=c0+(c1-c0)*k;g.hand(.30,c[1],c[2],IN,w=30,straight=1.);g.elbow(.45,.2,-1,w=1.)
wrong('bent_barbell_row','rise',row_rise,['erectors'],['upper_traps','glutes'],view=112,ref=lambda k:{'clavicle_rz':.15-.3*k,'clavicle_ry':.12*k})
wrong('bent_barbell_row','back',mod(f('bent_barbell_row'),head=lambda g,k,a:g.head(a*1.35)),['erectors'],['biceps'],view=112,ref=lambda k:{'spine_bend0':.55,'spine_bend1':.72,'clavicle_rz':.35-.25*k})
def face_pull_lean(g,k):
    """The body leans back and pulls with its weight."""
    q=ease(k*1.2);g.hips(.895,-.06+.09*q);g.trunk(-.02+.52*q);g.head(-.05+.42*q);g.foot(.13,-.02);g.hand(.06+.17*k,1.45+.05*k,.55-.55*k,(-.2,.9,-.5+.1*k),turn=2.5);g.elbow(1,-.1,-.3,w=1.5)
wrong('face_pull','lean',face_pull_lean,['erectors'],['biceps','lats'],view=120,ref=lambda k:{'clavicle_rz':.15-.2*k})
def face_pull_elbows(g,k):
    """The elbows drop and the rope comes to the chest: a row."""
    g.hips(.90,-.04);g.trunk(.05);g.foot(.13,-.02);g.hand(.06+.10*k,1.43-.20*k,.55-.34*k,(-.1,1,-.1),turn=2.5);g.elbow(.35,-1,-.3,w=1.5)
wrong('face_pull','elbows',face_pull_elbows,['lats','biceps'],['brachialis'],ref=lambda k:{'clavicle_rz':.15-.25*k})
def pec_deck_shoulders(g,k):
    """The shoulders roll forward and squeeze the handles together."""
    from levers import ARMS
    a=ARMS['pec_deck'];h=a.hold(k);g.hips(.52,0);g.trunk(.05-.10*k);g.head(-.22*k);g.foot(.18,.42);g.hand(float(h[0]),float(h[1]),float(h[2]),UP,w=30,turn=4);g.elbow(1,-.1-.35*k,-.2,w=.9)
wrong('pec_deck','shoulders',pec_deck_shoulders,['front_delts'],['upper_traps','biceps'],view=40,mark=['l_uparm','r_uparm'],ref=lambda k:{'clavicle_rz':-.05+.55*k,'clavicle_ry':.18*k,'spine_bend1':.24*k})

# ---------------- hips and legs
def thrust_arch(g,k):
    """The back arches to get the bar higher, the hips are not really open."""
    y=.27+.255*k;g.hips(y,-.0);t=.95+.66*k;g.trunk(t);g.head(t-.75+.42*k);g.foot(.17,.47,y=.014,turn=.25);g.kneex(.19);g.hand(.33,y+.152,.03,IN,w=25,straight=.4);g.elbow(.8,-.1,-.5,w=.6)
# A bare bar, because the plate would hide the back.
wrong('hip_thrust','arch',thrust_arch,['erectors'],view=80,gear=lambda k,at:[bar((0,*at('fist_l')[0][1:]),.80)]+library.gear_of('hip_thrust')(k,at)[-1:],mark=['c_spine1'],ref=lambda k:{'spine_bend0':-.42*k,'spine_bend1':-.34*k})
def thrust_feet(g,k):
    """The feet stand too far away, so the hamstrings pull."""
    y=.27+.20*k;g.hips(y,-.0);t=.95+.54*k;g.trunk(t);g.head(t-.75-.05*k);g.foot(.17,.70,y=.014,turn=.25);g.kneex(.19);g.hand(.33,y+.152,.03,IN,w=25,straight=.4);g.elbow(.8,-.1,-.5,w=.6)
wrong('hip_thrust','feet',thrust_feet,['hamstrings'],['erectors'],view=70)
def leg_press_hips(g,k):
    """Too deep: the pelvis rolls off the pad and the lower back rounds."""
    d=np.array([0,sin(.8),cos(.8)]);L=.795-.42*k;c=np.array([.15,.42,0])+d*L;q=ease((k-.45)/.55);g.hips(.42+.045*q,.035*q);g.trunk(.72-.02*q);g.head(.45-.1*q);g.foot(.15,c[2],c[1]-.074,turn=.12,pitch=pi/2+.8);g.kneex(.17+.08*k,6);g.hand(.31,.38,.05,FWD,w=20,turn=2,straight=.6);g.elbow(.6,-.3,-.8,w=.6)
wrong('leg_press','hips',leg_press_hips,['erectors'],['hamstrings'],view=80,mark=['c_spine0'],ref=lambda k:{'spine_bend0':.50*ease((k-.45)/.55),'spine_bend1':.10*k})
def leg_press_knees(g,k):f('leg_press')(With(g,k,dict(kneex=lambda g,k,*a,**kw:g.kneex(.135-.055*k,9))),k)
wrong('leg_press','knees',leg_press_knees,['quads'],view=150,tilt=.55,mark=['l_lowleg','r_lowleg'])
def bss_close(g,k):
    """The front foot stands too close: the knee goes far over the toes and the heel comes up."""
    X.one_leg(g,.84-.31*k,-.10+.05*k,-.10-.20*k);X.onto_toes(g,.09,.20,.55*ease(k*1.3-.3));g.kneex(.10,6);X.rear_bench(g.r)
    for s in X.both(g):X.hang(s,.18)
wrong('bss','close',bss_close,['quads'],view=75)
def bss_knee(g,k):
    """The front knee falls inwards."""
    X.one_leg(g,.83-.31*k,.0-.07*k,-.10-.18*k,x=.02*k,roll=-.10*k);g.foot(.09,.30,turn=.05);g.kneex(.10-.15*k,14);X.rear_bench(g.r)
    for s in X.both(g):X.hang(s,.18)
wrong('bss','knee',bss_knee,['quads'],view=22,mark=['l_lowleg'])
wrong('calf','bounce',lambda g,k:f('calf')(g,.36+.26*sin(1.5*pi*k)**2),['calves'])
def back_ext_arch(g,k):
    """The body goes far past a straight line."""
    f('back_ext')(With(g,k,dict(trunk=lambda g,k,p:g.trunk(-(2.15-1.78*k)),head=lambda g,k,p:g.head(-(2.15-2.15*k)))),k)
wrong('back_ext','arch',back_ext_arch,['erectors'],ref=lambda k:{'spine_bend0':-.38*k,'spine_bend1':-.38*k})

# ---------------- arms and shoulders
def curl_swing(g,k):
    """The body throws the weights up."""
    q=ease(k*1.5);a=.15+2.05*k;g.hips(.88+.02*q,-.07+.13*q);g.trunk(-.28+.58*q);g.head(-.15+.25*q);g.foot(.14,.0);g.upperarm(.24,-1,-.05+.30*k);g.forearm(.22,-cos(a),sin(a));t=min(1,k*2.2);g.thumb(.15+.85*t,0,1-t,w=3)
wrong('db_curl','swing',curl_swing,['erectors','front_delts'],['glutes'],view=68)
def curl_elbows(g,k):
    """The elbows travel forward and the shoulders lift."""
    a=.20+2.45*k;g.hips(.90,0);g.trunk(.02+.05*k);g.foot(.14,.0);g.upperarm(.22,-1,-.02+1.30*k**1.3);g.forearm(.16,-cos(a),sin(a));t=min(1,k*2.2);g.thumb(.15+.85*t,0,1-t,w=3)
wrong('db_curl','elbows',curl_elbows,['front_delts'],['upper_traps'],view=68)
def pushdown_elbows(g,k):
    """The elbows point out and travel, so chest and shoulders push."""
    a=1.95-1.70*k;g.hips(.89,-.05);g.trunk(-.18);g.foot(.12,-.03);g.upperarm(.95-.35*k,-1,.62-.45*k);g.forearm(-.85+.45*k,-cos(a),sin(a),w=5);g.handx(.17);g.thumb(*IN)
wrong('pushdown','elbows',pushdown_elbows,['lower_chest','front_delts'],['lats'],view=35)
def pushdown_lean(g,k):
    """The body hangs over the bar and presses it down with its weight."""
    q=ease(k*1.1);a=1.75-1.55*k;g.hips(.89-.03*q,-.08-.13*q);g.trunk(-.22-.52*q);g.head(-.15-.40*q);g.foot(.12,-.03);g.upperarm(.45,-1,.30-.42*q);g.forearm(-.25,-cos(a),sin(a),w=5);g.handx(.17);g.thumb(*IN)
wrong('pushdown','lean',pushdown_lean,['lats','lower_chest'],['abs'],view=75,ref=lambda k:{'spine_bend1':.22*k,'clavicle_ry':.12*k})
def upright_high(g,k):
    """The elbows go far above the shoulders."""
    X.stand(g,.15,.0);g.hand(.055,.90+.47*k,.29-.05*k,IN,straight=.5);g.elbow(1,-.4+1.10*k,.35-.30*k,w=1.6)
wrong('kettlebell_upright_row','high',upright_high,['upper_traps'],['front_delts','biceps'],ref=lambda k:{'clavicle_ry':.50*k})
def knee_raise_swing(g,k):
    """The body swings and the legs fly up."""
    a=-.45+2.05*k;g.hips(1.03-.03*abs(2*k-1),-.24+.48*k);g.trunk(-.22+.50*k);g.head(-.05+.1*k);g.thigh(.12,-cos(a),sin(a));g.shin(.02,-cos(.7*(1-k)),-sin(.7*(1-k)));g.toes(.05,-.75,.6,w=2);g.hand(.33,2.08,.10,IN)
wrong('knee_raise','swing',knee_raise_swing,['hip_flexors'],['lats'],view=75,ref=lambda k:{'clavicle_ry':.33})
def knee_raise_pelvis(g,k):
    """Only the thighs move: the back stays arched and the belly never shortens."""
    a=.05+1.25*k;g.hips(.985,-.03);g.trunk(-.04);g.thigh(.12,-cos(a),sin(a));g.shin(.02,-1,-.12);g.toes(.05,-.75,.6,w=2);g.hand(.33,2.08,.10,IN)
wrong('knee_raise','pelvis',knee_raise_pelvis,['hip_flexors'],['quads'],view=75,ref=lambda k:{'clavicle_ry':.33,'spine_bend0':-.22,'spine_bend1':-.05})
