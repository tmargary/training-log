"""Common mistakes: an exercise the way it often goes wrong. The colour is red instead of orange and shows where the load goes instead.
    wrong('rdl','knees', movement, main=[...])     the exercise 'rdl' with another movement; everything not named stays as in the right one
The clip is called rdl--knees. Pace and length stay the same, so that it can play beside the right one."""
from exercises import *
import exercises as X,library
from library import With,mod,f
LOOK=dict(main_muscle='#ff1236',main_core='#ff4a5e',main_dark='#7d0418',helping_muscle='#d8303f',background='#26191d',background_glow='#40282d')
MISTAKES={}
def wrong(base,name,fn,main,help=(),**kw):
    e=dict(X.E[base]);e.update(fn=fn,gear=kw.pop('gear',None) or library.gear_of(base),main=main,help=list(help),**kw);X.E[f'{base}--{name}']=e;MISTAKES.setdefault(base,[]).append(name)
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
