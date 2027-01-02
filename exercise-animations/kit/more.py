"""Everything that is not a lift: yoga, stretches, floor work, athletic movements, cardio."""
import balls
from pose import *
from pose import pose as P
PART={};_n=[len(X.E)]
ST=lambda *m:dict(main=list(m),help=[])
def part(name):PART[name]=(_n[0],len(X.E));_n[0]=len(X.E)
UPR=(0,1,0);BACK=(0,0,-1)
ARMS=dict(A=(.18,-1,0),B=(.10,-1,.10),N=(0,.1,1))
LEG_=dict(T=(.06,-1,0),S=(.02,-1,-.02),F=(.2,-.36,.92))
STAND=dict(up=UPR,b=dict(LEG_,**ARMS))
OVER=dict(A=(.12,1,.10),B=(.0,1,.0),H=(0,1,0),N=(0,0,-1),lift=.42)       # arms overhead
AROUND=dict(own=0,A=(1,.05,.15),B=(.72,.69,.10),H=(.6,.8,.05),N=(0,.3,-.9),lift=.2)      # on the way up: out to the side, not past the face
PRAY=dict(own=1,A=(.38,-1,.50),B=(-.80,.28,.50),H=(-.12,1,.10),N=(.1,.0,-1))   # palms together in front of the chest
PALM=dict(H=(-.05,-.12,1),N=(-1,0,0))                                    # hand flat on the floor, fingers forward
flat_=lambda x,z,out=.12:dict(foot=(x,.080,z),F=(out,-.36,.92))         # foot flat on the floor
toe_=lambda x,z:dict(ball=(x,.055,z),F=(0,-.90,.42))                     # on the toes, heel behind
onknee=lambda x,z:dict(knee=(x,.080,z),S=(0,-.02,-1),F=(0,-.25,-1))
hand_=lambda x,z:dict(wrist=(x,.075,z),**PALM)
FLOOR=dict(up=BACK,look=(0,.10,-1),b=dict(T=(.10,.02,1),S=(.02,-.01,1),F=(.25,.90,.35),A=(.35,-.06,1),B=(.20,-.03,1),N=(-.2,.6,0)))
LSIT=dict(up=UPR,b=dict(T=(.08,.0,1),S=(.0,-.02,1),F=(.08,.93,.36),A=(.25,-1,-.10),B=(.05,-1,.05),H=(0,-.3,1),N=(-1,0,0)))
FOURS=dict(up=(0,.075,1),look=(0,.18,1),b=dict(T=(.05,-1,0),S=(0,0,-1),F=(0,-.25,-1),A=(.03,-1,.02),B=(-.02,-1,.0),**PALM))
DOG=dict(y=.82,z=0,up=(0,-.70,.72),look=(0,-.80,.35),b=dict(foot=(.10,.085,-.40),F=(.03,-.36,.92),wrist=(.19,.075,.76),lift=.35,**PALM))
KNEEL=dict(up=UPR,b=dict(T=(.10,-1,0),S=(0,0,-1),F=(0,-.25,-1),**ARMS))
SITH=dict(up=UPR,b=dict(T=(.12,-.33,.94),S=(0,.0,-1),F=(0,-.1,-1),A=(.12,-1,.12),B=(-.05,-.62,.8),H=(-.05,-.2,1),N=(-1,0,0)))
def lunge(y,zf,zb,zh=0.,**k):return dict(y=y,z=zh,up=UPR,l=flat_(.09,zf),r=toe_(.10,zb),**k)
def low(y,zf,zk,zh=0.,**k):return dict(y=y,z=zh,up=UPR,l=flat_(.09,zf),r=onknee(.10,zk),**k)
ON_HIPS=dict(own=1,A=(.78,-.66,-.22),B=(-.60,-.74,.32),N=(0,.2,1),H=(-.12,-.75,.65))
Z='adductors'
# ---- standing
P('mountain-pose',STAND,main=['quads','glutes'],help=['abs','erectors'],view=20)
P('chair-pose',STAND,merge(STAND,dict(z=-.16,up=(0,.88,.48),look=(0,1,.2),b=dict(OVER,T=(.05,-.60,.80),S=(.0,-.93,-.38),A=(.08,.88,.48),B=(0,.90,.44)))),view=70)
P('tree-pose',dict(up=UPR,l=dict(LEG_,T=(-.10,-1,0)),r=dict(T=(.78,-.50,.30),S=(-.86,-.50,-.10),F=(-.05,-1,.1),K=('r_thigh',(.100,.09,-.01))),b=PRAY),view=22)
P('eagle-pose',dict(up=(0,1,.10),z=-.05,l=dict(T=(-.10,-.93,.36),S=(-.02,-.93,-.36),F=(.05,-.36,.92),A=(-.42,.0,.9),B=(.22,1,.15),N=(0,0,-1)),r=dict(T=(-.38,-.62,.70),S=(-.55,-.80,-.30),F=(-.2,-.75,-.5),A=(-.40,-.28,.88),B=(.15,1,.25),N=(0,0,-1))),view=25)
W1=dict(y=.66,z=0,up=UPR,l=flat_(.09,.40),r=dict(foot=(.16,.085,-.62),F=(.62,-.36,.70)),b=ON_HIPS)
P('warrior-one',W1,dict(y=.60,b=dict(own=0,**OVER)),via=[(.5,dict(y=.63,b=AROUND))],view=62)
P('warrior-two',dict(up=UPR,look=(0,1,0),l=dict(T=(.60,-.8,0),S=(.35,-.94,0),F=(1,-.36,0)),r=dict(T=(.62,-.78,0),S=(.62,-.78,0),F=(.5,-.36,.8)),b=dict(A=(1,0,0),B=(1,.0,0),N=(0,0,1))),dict(l=dict(T=(.95,-.31,.02),S=(0,-1,0)),r=dict(T=(.80,-.62,0),S=(.80,-.62,0))),view=14)
P('warrior-three',merge(STAND,dict(b=OVER,r=dict(S=(.02,-1,-.05)))),dict(z=-.10,up=(0,.05,1),look=(0,.12,1),l=dict(T=(-.05,-1,.12)),r=dict(T=(0,-.03,-1),S=(0,-.0,-1),F=(0,-.9,-.3)),b=dict(A=(.05,.05,1),B=(0,.05,1))),view=78)
TRI=dict(up=UPR,l=dict(T=(.50,-.86,0),S=(.50,-.86,0),F=(1,-.36,.1)),r=dict(T=(.52,-.86,0),S=(.52,-.86,0),F=(.3,-.36,.88)),b=dict(A=(1,0,0),B=(1,0,0),N=(0,.0,1)))
P('triangle-pose',TRI,dict(up=(.95,.22,.0),line=(.80,-.45,0),look=(.95,.25,0),l=dict(A=(.05,-1,.05),B=(.0,-1,.03),N=(0,0,1)),r=dict(A=(.0,1,0),B=(0,1,0),N=(0,0,1))),view=12,**ST('hamstrings','adductors','obliques'))
P('extended-side-angle',dict(up=UPR,l=dict(T=(.95,-.31,.02),S=(0,-1,0),F=(1,-.36,0)),r=dict(T=(.80,-.62,0),S=(.80,-.62,0),F=(.5,-.36,.8)),b=dict(A=(1,0,0),B=(1,0,0),N=(0,0,1))),dict(up=(.80,.58,.03),line=(.92,-.30,0),l=dict(A=(-.05,-1,.35),B=(.95,-.05,.25)),r=dict(A=(-.72,.70,0),B=(-.76,.65,0),N=(0,0,1),lift=.3)),view=14)
P('half-moon-pose',TRI,dict(up=(.86,-.46,0),line=(.46,-.86,0),look=(.9,-.3,.2),l=dict(T=(0,-1,.05),S=(0,-1,-.03),F=(1,-.36,.2),A=(.1,-1,.03),B=(.05,-1,.03)),r=dict(T=(1,.12,0),S=(1,.12,0),F=(.25,-.2,.95),A=(0,1,0),B=(0,1,0))),view=14)
P('dancer-pose',STAND,dict(up=(0,.80,.60),look=(0,1,.35),bend=-.35,z=-.05,l=dict(A=(0,.32,1),B=(0,.38,1),N=(-1,0,0)),r=dict(T=(.10,-.10,-1),S=(-.05,1,-.32),F=(0,.8,-.6),A=(.15,-.02,-1),B=(0,.12,-1),N=(0,1,0),G=('l_foot',(.0,.0,-.0)))),view=80,flat=.5)
P('crescent-lunge',lunge(.68,.40,-.72,b=ON_HIPS),dict(y=.56,b=dict(own=0,**OVER)),via=[(.5,dict(y=.62,b=AROUND))],view=66)
P('revolved-crescent-lunge',lunge(.58,.40,-.74,lift=.12,b=PRAY),dict(up=(0,.66,.75),sh=(.35,.62,-.70),look=(.3,.6,.7)),view=66)
P('revolved-chair-pose',dict(z=-.16,up=(0,.86,.50),b=dict(PRAY,T=(.05,-.45,.9),S=(.0,-.93,-.42),F=(.05,-.36,.92))),dict(up=(.05,.70,.70),sh=(.40,.62,-.68),look=(.4,.7,.5)),view=58)
P('pyramid-pose',dict(y=.86,up=UPR,l=flat_(.08,.24),r=dict(foot=(.12,.08,-.26),F=(.3,-.36,.88)),b=ON_HIPS),dict(z=-.08,up=(0,-.42,.90),bend=.35,look=(0,-1,.3),b=dict(own=0,A=(.05,-1,.10),B=(-.02,-1,.10),wrist=(.15,.13,.38),H=(0,-.6,.8),N=(-1,0,0))),view=78,**ST('hamstrings','calves'))
P('standing-split',dict(y=.84,z=-.12,up=(0,-.55,.84),bend=.1,l=flat_(.07,0),r=dict(T=(0,-.80,-.6),S=(0,-.80,-.6),F=(0,-.9,.3)),b=dict(wrist=(.17,.10,.43),H=(0,-.4,.9),N=(-1,0,0))),dict(up=(0,-.72,.70),look=(0,-1,.1),line=(.93,-.36,0),r=dict(wrist=(.17,.10,.36),T=(0,.55,-.84),S=(0,.58,-.81),F=(0,.3,-.95))),view=80,**ST('hamstrings','glutes'),near=36)
FOLD=dict(y=.885,z=-.12,up=(0,-.42,.90),bend=.60,look=(0,-1,-.1),b=dict(foot=(.09,.08,0),F=(.12,-.36,.92),wrist=(.17,.17,.24),H=(0,-.5,.85),N=(-1,0,0)))
STANDF=dict(y=.90,z=0,up=UPR,b=dict(ARMS,foot=(.09,.08,0),F=(.12,-.36,.92)))
P('standing-forward-fold',STANDF,FOLD,main=['hamstrings'],help=['erectors','calves'],view=82)
P('standing-forward-fold-to-half-lift',FOLD,dict(up=(0,.02,1),bend=0.,look=(0,.2,1),b=dict(wrist=(.12,.42,.12))),view=82,**ST('hamstrings','erectors'))
P('wide-legged-forward-fold',dict(y=.78,z=0,up=UPR,b=dict(ON_HIPS,foot=(.42,.08,0),F=(.15,-.36,.92))),dict(z=-.16,up=(0,-.74,.68),bend=.35,look=(0,-1,-.1),b=dict(own=0,wrist=(.17,.11,.18),H=(0,-.2,.9),N=(-1,0,0))),view=48,**ST('adductors','hamstrings'))
DEEP=dict(y=.30,z=-.21,up=(0,.90,.42),b=dict(PRAY,foot=(.20,.082,.03),F=(.45,-.36,.82),T=(.62,.38,.68)))
P('garland-pose',DEEP,view=30,**ST('adductors','glutes'));P('deep-squat-hold',merge(DEEP,dict(y=.36,z=-.25,b=dict(T=(.36,.29,.9),F=(.3,-.36,.88)))),main=['quads','glutes'],help=['adductors','erectors'],view=48)
part('a')
def leg_to(y,z,p,fold=1):
    """Thigh and shin directions for hips at (y,z) and a foot (or ball) at a given place; fold = -1 bends the knee the other way."""
    a=A_(p['foot'],float)[1:] if p.get('foot') is not None else A_(p['ball'],float)[1:]-unit(A_(p['F'],float))[1:]*.147
    d=a-A_([y,z],float);L=min(float(np.linalg.norm(d)),.83);u=d/np.linalg.norm(d);c=(L*L+.425**2-.41**2)/(2*L*.425);c=max(-1.,min(1.,c));n=A_([u[1],-u[0]])*fold;t=u*c+n*(1-c*c)**.5;s_=(d-t*.425);s_=s_/np.linalg.norm(s_)
    return dict(p,T=(.05,float(t[0]),float(t[1])),S=(.0,float(s_[0]),float(s_[1])))
# ---- hands and feet on the floor
P('downward-dog',DOG,view=74,main=['hamstrings','calves'],help=['lats','front_delts'])
P('three-legged-dog',DOG,dict(r=dict(foot=None,T=(0,.62,-.78),S=(0,.64,-.77),F=(0,.3,-.95))),view=78)
PLANKP=dict(y=.42,z=.08,up=(0,.36,.93),look=(0,.1,1),b=dict(wrist=(.20,.075,.55),ball=(.09,.055,-.76),F=(0,-.93,.36),**PALM))
DOGT=merge(DOG,dict(y=.76,z=-.20,b=dict(foot=None,ball=(.09,.055,-.76),F=(0,-.75,.65),wrist=(.20,.075,.55))))
P('downward-dog-to-plank',DOGT,PLANKP,view=74)
P('downward-dog-to-upward-dog',DOGT,dict(y=.25,z=.17,up=(0,.80,.60),bend=-.45,look=(0,1,.15),b=dict(lift=0.,ball=(.09,.055,-.68))),view=74)
UPDOG=dict(y=.205,z=0,up=(0,.86,.50),bend=-.55,look=(0,1,.05),b=dict(wrist=(.21,.075,.20),T=(.06,-.09,-1),S=(0,-.11,-1),F=(0,-.12,-1),**PALM))
PRONE=dict(y=.13,z=0,up=(0,.04,1),look=(0,.1,1),b=dict(T=(.07,-.03,-1),S=(0,-.05,-1),F=(0,-.12,-1)))
P('upward-dog',merge(PRONE,dict(b=dict(wrist=(.25,.075,.24),**PALM))),dict(UPDOG),view=70,**ST('abs','hip_flexors'),near=75)
COBRA=dict(y=.13,z=0,up=(0,.66,.76),bend=-.55,look=(0,1,.35),b=dict(wrist=(.25,.075,.32),T=(.07,-.03,-1),S=(0,-.05,-1),F=(0,-.12,-1),**PALM))
P('cobra-stretch',merge(PRONE,dict(b=dict(wrist=(.25,.075,.32),**PALM))),COBRA,main=['abs'],help=['hip_flexors','erectors'],view=70)
P('sphinx-pose',dict(up=(0,.50,.86),bend=-.50,look=(0,1,.4),b=dict(T=(.07,-.03,-1),S=(0,-.03,-1),F=(0,-.1,-1),A=(.05,-1,.05),B=(-.05,-.12,1),**PALM)),view=66,**ST('abs','erectors'))
P('dolphin-pose',dict(y=.76,z=0,up=(0,-.78,.62),look=(0,-1,.1),b=dict(foot=(.10,.10,-.42),F=(.03,-.45,.90),A=(.02,-1,.10),elbow=(.19,.07,.30),B=(-.12,-.02,1),lift=.35,**PALM)),view=76)
P('puppy-pose',FOURS,dict(z=-.15,up=(0,-.50,.87),look=(0,-.55,.84),bend=-.45,b=dict(A=(.05,-.10,1),B=(.0,-.12,1),H=(0,-.05,1),lift=.45)),view=76,**ST('lats','front_delts'))
P('childs-pose',merge(FOURS,dict(z=-.10)),dict(z=-.52,up=(0,-.10,1),bend=.75,look=(0,-.45,.9),b=dict(T=(.28,-.28,.92),S=(-.10,.0,-1),A=(.05,-.05,1),B=(-.02,-.20,1),H=(0,-.05,1),lift=.45)),main=['lats','erectors'],help=['glutes'],view=74)
P('cat-cow',merge(FOURS,dict(bend=-.8,look=(0,.8,.6))),dict(bend=1.30,look=(0,-.95,.3)),view=80,main=['erectors','abs'],help=['mid_traps'],hold=.4)
P('cat-stretch',FOURS,dict(bend=1.35,look=(0,-.95,.25)),main=['erectors','mid_traps'],help=['abs'],view=80)
THR=dict(up=(0,-.46,.89),lift=.2,sh=(.70,.70,0),look=(.55,-.35,.75),bend=-.1,r=dict(A=(-.95,-.25,.25),B=(-1,-.12,.15),H=(-1,0,.1),N=(0,.0,1)),l=dict(A=(.30,-.10,.95),B=(.0,-.75,.66),H=(0,-.1,1),lift=.35))
P('thread-the-needle-flow',FOURS,THR,via=[(.45,dict(up=(0,-.20,.98),sh=(.90,.42,0),look=(.2,-.3,.9),r=dict(A=(-.50,-.72,.35),B=(-.92,-.30,.22),H=(-1,0,.1),N=(0,0,1)),l=dict(A=(.45,-.60,.66),B=(.05,-.55,.84),H=(0,-.1,1),lift=.15)))],view=52,**ST('mid_traps','rear_delts'));P('thread-the-needle',merge(FOURS,THR),view=52,main=['mid_traps','rear_delts'],help=['obliques'])
P('frog-stretch',dict(up=(0,.12,1),look=(0,.35,1),b=dict(T=(.92,-.38,.10),S=(.05,-.02,-1),F=(.9,-.1,-.2),A=(.10,-.95,.30),B=(-.25,-.10,1),H=(0,-.05,1),N=(-1,0,0))),view=48,tilt=.3,**ST('adductors'))
P('crow-pose',dict(firm=True,y=.58,z=-.33,up=(0,-.34,.94),bend=.6,look=(0,.25,1),b=dict(wrist=(.19,.075,0),elbow=(.235,.30,-.11),knee=(.245,.385,-.05),S=(-.32,.14,-1),F=(0,.2,-1),**PALM)),view=62,near=45)
P('thoracic-bridge',dict(y=.60,z=0,up=(0,.02,-1),bend=-.95,look=(0,-1,-.30),b=dict(foot=(.17,.08,.40),F=(.12,-.36,.92),wrist=(.22,.085,-.62),H=(.0,-.12,1),N=(-1,0,0),lift=.40)),view=78)
P('locust-pose',merge(PRONE,dict(y=None,b=dict(A=(.25,.0,-1),B=(.10,.02,-1),N=(-1,0,0)))),dict(up=(0,.36,.93),bend=-.35,look=(0,.55,.85),b=dict(T=(.07,.22,-1),S=(0,.18,-1),A=(.25,.22,-1),B=(.10,.24,-1))),view=72)
P('bow-pose',merge(PRONE,dict(y=None,b=dict(S=(0,.9,.2),A=(.15,.30,-1),B=(0,.32,-1),N=(0,1,0)))),dict(up=(0,.62,.78),bend=-.55,look=(0,1,.3),b=dict(T=(.18,.42,-.9),S=(-.12,.90,.42),F=(0,.8,-.5),A=(.12,.24,-1),B=(-.03,.36,-1),G=('l_foot',(0,0,0)))),view=74,flat=.5)
part('b')
# ---- sitting, kneeling and lying stretches
w=lambda x,y,z:(-x,y,z)                                                  # a direction in the room, for the right side
REST=dict(A=(.22,-.95,.22),B=(-.05,-.64,.77),H=(0,-.45,.9),N=(-1,.2,0))      # hands on the thighs
PROP=dict(A=(.30,-.90,-.45),B=(.10,-1,-.12),H=(.6,-.1,-.8),N=(.8,0,-.6)) # leaning on the hands behind the hips
UPA=dict(A=(.45,-.06,-1),B=(.30,-.04,-1),N=(0,1,0))                      # lying: arms beside the head
SIDEA=dict(A=(.45,-.05,1),B=(.30,-.03,1),H=(.2,0,1),N=(-1,0,0))          # lying: arms beside the hips, palms down
TARM=dict(A=(1,-.05,.02),B=(1,-.03,0),H=(1,0,0),N=(0,0,-1))              # lying: arms out to the sides
N9=dict(up=UPR,l=dict(T=(.62,-.12,.78),S=(-.78,-.02,.62),F=(-.6,-.1,.8)),r=dict(T=(.92,-.12,.36),S=(.35,-.04,-.93),F=(.8,-.1,-.6)),b=PROP)
P('90-90-hold',merge(N9,dict(up=(0,.97,.24),b=dict(A=(.30,-.80,.55),B=(-.2,-.60,.75),H=(-.2,-.1,1),N=(-1,0,0)))),view=28,tilt=.25,**ST('glutes','side_glutes','hip_flexors'))
N9S=merge(N9,dict(y=.13,firm=True,up=(0,.95,-.3),l=dict(S=None,foot=(.01,.072,.58),F=(-.6,-.1,.8)),r=dict(S=None,foot=(.62,.078,-.24),F=(.8,-.04,-.6))))      # the hips stay down and the heels slide over the floor while the knees swing over
P('90-90-switch',N9S,swap(N9S),via=[(.5,dict(y=.105,b=dict(T=(.38,.68,.62),foot=(.40,.085,.52),F=(.30,-.36,.88))))],floor=None,flat=False,view=20,tilt=.25,**ST('glutes','side_glutes','hip_flexors'))
P('lean-back-90-90-hold',merge(N9,dict(up=(0,.86,-.5))),view=28,tilt=.25,**ST('glutes','side_glutes','hip_flexors'))
BUT=dict(up=UPR,b=dict(T=(.78,.02,.62),S=(-.93,-.12,.18),F=(-.3,-.2,.93),A=(.22,-1,.35),B=(-.42,-.62,.75),H=(-.3,-.5,.8)))
P('butterfly-stretch',merge(BUT,dict(b=dict(T=(.70,.40,.58),S=(-.86,-.48,.14)))),BUT,view=26,**ST('adductors'))
P('easy-pose',dict(up=UPR,l=dict(T=(.76,-.12,.64),S=(-.96,-.18,.10),F=(-.6,-.5,.5)),r=dict(T=(.76,-.05,.64),S=(-.93,-.18,-.25),F=(-.6,-.5,.5)),b=dict(A=(.35,-.92,.22),B=(.18,-.62,.76),H=(0,-.6,.8),N=(-1,0,0))),view=24)
P('reclined-butterfly',merge(FLOOR,dict(b=dict(T=(.80,.22,.55),S=(-.90,-.24,.30),F=(-.3,.0,.95),**SIDEA))),view=62,tilt=.38,**ST('adductors'))
P('hero-pose',merge(SITH,dict(b=dict(REST,T=(.10,-.10,.98),S=(.22,-.05,-1),F=(.1,-.1,-1)))),view=62,**ST('quads'))
P('camel-pose',KNEEL,dict(z=.14,up=(0,.52,-.85),bend=-.80,look=(0,.0,-1),b=dict(T=(.10,-1,-.16),A=(.15,-.90,-.3),B=(-.05,-1,-.02),H=(0,-.5,-.85),N=(-1,0,0),G=('l_foot',(.0,.065,-.03)))),view=76,**ST('hip_flexors','abs'))
CF=dict(up=UPR,l=dict(T=(-.18,.10,.98),S=(-.62,-.45,-.50),F=(-.2,-.4,-.9),A=(.15,1,-.05),B=(-.35,-.85,-.40),H=(-.1,-1,-.1),N=(-1,0,0),lift=.4),r=dict(T=(-.12,-.12,.99),S=(-.62,-.10,-.75),F=(-.2,-.1,-1),A=(.30,-.95,-.20),B=(-.55,.80,-.25),H=(-.2,1,-.1),N=(1,0,0)))
P('cow-face-pose',CF,view=30,hidden=True,**ST('glutes','triceps','side_glutes'))
P('cross-body-shoulder-stretch',merge(STAND,dict(l=dict(A=(.1,-.45,.9),B=(-.2,-.2,.95)),r=dict(A=(.2,-.5,.85),B=(-.6,.3,.75)))),dict(l=dict(A=(-.78,-.05,.62),B=(-.98,.0,.18),N=(0,1,.2),H=(-1,0,0)),r=dict(A=(.10,-.60,.8),B=(-.60,.80,-.05),H=(-.6,.8,-.1),N=(0,0,-1),G=('r_lowarm',(.06,-.01,.055)))),flat=.5,view=20,**ST('rear_delts','rotator_cuff'))
P('fish-pose',merge(FLOOR,dict(up=(0,.42,-.91),bend=-.75,look=(0,-.25,-1),b=dict(A=(.18,-.72,.70),B=(-.05,-.05,1),H=(0,0,1),N=(-1,0,0)))),view=76,**ST('abs','lower_chest','neck'))
P('happy-baby',merge(FLOOR,dict(b=dict(T=(.62,.30,-.70),S=(-.08,1,.02),F=(.05,.3,-.95),A=(.35,.55,.62),B=(.0,.95,.28),H=(-.5,.8,0),N=(0,0,-1),G=('l_foot',(.03,.03,-.06))))),flat=.5,view=52,tilt=.22,**ST('adductors','glutes','hamstrings'))
REACH=dict(up=(0,.72,.69),bend=.75,look=(0,-.1,1),b=dict(A=(.25,-.55,.80),B=(-.15,-.35,.92),H=(0,-.1,1),N=(-1,0,0),lift=.2,G=('l_ball',(.02,.03,.0))))
P('seated-forward-fold',LSIT,merge(LSIT,REACH),flat=.5,view=72,**ST('hamstrings','erectors','calves'))
P('head-to-knee-pose',merge(LSIT,dict(r=dict(T=(.80,-.12,.58),S=(-.95,.04,.28),F=(-.4,.05,.9)))),merge(REACH,dict(b=dict(G=None),l=dict(G=('l_ball',(.03,.03,.0))),r=dict(G=('r_ball',(.03,.03,.0))))),flat=.5,view=58,**ST('hamstrings','erectors'))
P('seated-spinal-twist',dict(up=UPR,sh=(1,0,0),l=dict(T=(-.10,.58,.80),S=(-.20,-.95,-.15),F=(.1,-.36,.92)),r=dict(T=(.10,.0,1),S=(.0,-.02,1),F=(.08,.93,.36),A=(-.2,-.6,.8),B=(-.5,-.2,.85)),b=PROP),dict(sh=(.42,0,-.90),look=(.55,.85,-.1),l=dict(A=(.40,-.88,-.55),B=(.1,-1,-.1)),r=dict(A=(-.72,-.35,.55),B=(-.15,.88,.35),H=(0,1,.1),N=(0,0,-1))),view=30,**ST('obliques','erectors','glutes'))
STR=dict(up=UPR,b=dict(T=(.80,.0,.60),S=(.80,-.02,.60),F=(.28,.93,.22),A=(.2,-.85,.5),B=(-.1,-.62,.78),H=(0,-.1,1),N=(-1,0,0)))
P('seated-straddle-stretch',STR,dict(up=(0,.50,.86),bend=.35,look=(0,.2,1),b=dict(A=(.05,-.45,.9),B=(.0,-.30,.95),lift=.2)),view=24,tilt=.2,**ST('adductors','hamstrings'))
PIG=dict(up=(0,.92,.40),l=dict(T=(.45,-.22,.86),S=(-.92,.0,.38),F=(-.7,0,.7)),r=dict(T=(.05,-.12,-1),S=(.0,-.03,-1),F=(0,-.1,-1)),b=dict(A=(.18,-.95,.25),B=(.05,-1,.10),H=(.2,-.1,1),N=(-1,0,0)))
P('pigeon-stretch',PIG,dict(up=(0,.55,.83),bend=.25,look=(0,.5,.85),b=dict(A=(.10,-.75,.65),B=(.0,-.75,.65))),view=56,**ST('glutes','side_glutes','hip_flexors'))
LIZ=dict(y=.40,z=0,up=(0,.34,.94),look=(0,.55,.83),l=dict(foot=(.25,.08,.45),F=(.12,-.36,.92),knee=(.25,.485,.37)),r=dict(ball=(.10,.055,-.76),F=(0,-.90,.42)),b=dict(wrist=(.10,.075,.50),**PALM))
P('lizard-stretch',LIZ,dict(y=.33,z=.03,up=(0,.26,.97),l=dict(knee=(.26,.48,.38)),b=dict(wrist=(.10,.075,.53),A=(.35,-.75,.2))),view=54,**ST('hip_flexors','adductors','hamstrings'),near=45)
LOW=low(.52,.36,-.18,b=dict(own=0,**OVER))
P('low-lunge',low(.52,.36,-.18,b=ON_HIPS),dict(y=.40,z=.08,bend=-.25,b=dict(own=0,**OVER)),via=[(.5,dict(y=.46,z=.04,bend=-.12,b=AROUND))],view=66,**ST('hip_flexors','quads'))
P('low-lunge-to-half-split',dict(y=.38,z=.06,up=(0,.32,.95),look=(0,.7,.7),l=dict(foot=(.09,.08,.42),F=(.1,-.36,.92)),r=onknee(.10,-.30),b=dict(wrist=(.22,.15,.44),H=(.1,-.6,.8),N=(-1,0,0))),dict(y=.47,z=-.26,up=(0,.30,.95),bend=.3,look=(0,.0,1),l=dict(foot=(.09,.08,.50),F=(.05,.90,.42))),view=70,**ST('hip_flexors','hamstrings'))
HK=low(.50,.38,-.04,b=ON_HIPS)
P('half-kneeling-hip-flexor-rock',merge(HK,dict(z=-.03)),dict(y=.46,z=.14),view=72,hold=.5,**ST('hip_flexors','quads'))
P('kneeling-hip-flexor-stretch',HK,dict(y=.45,z=.15,bend=-.15),view=66,**ST('hip_flexors','quads'))
P('kneeling-wrist-stretch',merge(FOURS,dict(b=dict(H=(.0,-.12,-1),N=(1,0,0),A=(.03,-.92,-.38),B=(-.02,-.92,-.38)))),dict(b=dict(A=(.03,-1,-.05),B=(-.02,-1,-.05))),view=62,**ST('forearm_flexors'))
P('knee-to-chest-stretch',merge(FLOOR,dict(l=dict(T=(.10,.85,.5),S=(0,-.2,1),A=(.1,.35,.9),B=(-.15,.5,.8)))),dict(l=dict(T=(.05,.72,-.68),S=(.0,-.10,1),A=(.72,.40,.55),B=(-.60,.72,.35),H=(-.9,.2,-.2),G=('l_shin',(.02,.065,.03))),r=dict(A=(.72,.35,.6),B=(-.72,.66,.22),H=(-.9,.1,-.3),G=('r_shin',(.01,.065,.10)))),flat=.5,view=72,**ST('glutes','erectors'))
LSD=dict(up=(-1,.03,0),line=(0,1,0),look=(-1,.12,0),l=dict(T=(1,-.05,.03),S=(1,-.05,-.03),F=(.4,-.1,.9),A=(.9,.36,.22),B=(.95,-.15,.12),H=(1,-.1,0)),r=dict(T=w(1,-.02,.05),S=w(1,-.02,-.05),F=w(.4,-.1,.9),A=w(-.80,-.05,.58),B=w(-.62,.45,-.62),H=w(-.8,.5,-.3)))
P('lying-quad-stretch',merge(LSD,dict(l=dict(S=(.6,0,-.8)))),dict(l=dict(T=(1,-.02,-.10),S=(-.80,.05,-.62),F=(-.8,0,-.6),A=(.85,.22,-.48),B=(.94,-.05,-.35),H=(.9,-.1,-.4),N=(0,1,0),G=('l_foot',(0,0,0)))),flat=.5,view=18,tilt=.25,**ST('quads','hip_flexors'))
P('savasana',merge(FLOOR,dict(b=dict(T=(.18,.02,1),S=(.10,-.01,1),F=(.55,.75,.3),A=(.55,-.06,.85),B=(.45,-.03,.9),H=(.3,.1,1),N=(.9,.3,0)))),view=56,tilt=.38)
P('supine-spinal-twist',merge(FLOOR,dict(b=dict(TARM,T=(.05,.95,.10),S=(0,-.1,1)))),dict(up=(-.10,.03,-1),line=(.30,.95,0),sh=(1,.05,0),look=(.35,.1,-1),l=dict(T=(-.86,-.42,.30),S=(-.40,-.18,.90),F=(-.4,-.1,.9)),r=dict(T=w(-.93,-.10,.34),S=w(-.38,-.04,.92),F=w(-.4,-.1,.9))),via=[(.5,dict(line=(.80,.60,0),l=dict(T=(-.55,.78,.28),S=(-.25,-.10,.96)),r=dict(T=w(-.60,.74,.28),S=w(-.25,-.10,.96))))],view=40,tilt=.45,**ST('obliques','erectors','glutes'))
P('plow-pose',merge(FLOOR,dict(b=dict(SIDEA,T=(.05,1,.2),S=(.0,1,.1)))),dict(up=(0,-.90,-.45),bend=.85,look=(0,.25,-1),b=dict(A=(.35,-.45,.8),B=(.2,-.03,1),T=(.05,-.58,-.82),S=(.0,-.58,-.82),F=(0,-.85,.5))),view=78,**ST('erectors','hamstrings'))
P('supported-shoulderstand',merge(FLOOR,dict(b=dict(SIDEA,T=(.05,.95,.3),S=(.0,.2,1)))),dict(up=(0,-.97,-.22),bend=.35,look=(0,.25,-1),b=dict(T=(.05,1,-.05),S=(.0,1,.0),F=(0,.8,.5),A=(.32,-.30,.9),B=(-.28,.88,-.40),H=(-.2,.9,.0),N=(.6,.3,.6))),view=74)
part('c')
# ---- core and floor work
CRL=merge(FLOOR,dict(b=dict(T=(.10,.62,.78),S=(.02,-.72,.70),F=(.1,-.36,.92),foot=None)))       # lying, knees bent, feet flat: heels near the hips
CRL['b'].update(T=(.10,.80,.60),S=(.02,-.86,.50));CRL['b'].pop('foot')
EARS=dict(own=1,A=(.88,.44,.18),B=(-.93,.34,-.10),H=(-.95,.25,-.1),N=(0,-.7,-.7))                  # hands beside the head
TT=dict(T=(.06,1,.06),S=(.0,.0,1),F=(.05,.9,.4))                                               # legs in the table-top position
LEGF=lambda a,b=None:dict(T=(.05,sin(a),cos(a)),S=(.0,sin(b if b is not None else a),cos(b if b is not None else a)),F=(.05,.5,.86) if a<1.2 else (0,.9,.4))
P('bicycle-crunch',merge(FLOOR,dict(up=(0,.42,-.91),bend=.55,look=(0,.75,-.65),b=EARS)),loop=[(0,dict(sh=(.88,.36,.30),l=LEGF(2.05,.05),r=LEGF(.28))),(.5,dict(sh=(.88,-.36,-.30),l=LEGF(.28),r=LEGF(2.05,.05)))],cycle=2.4,poses=61,view=68)
P('sit-ups',merge(CRL,dict(b=EARS)),dict(up=(0,.90,.42),bend=.8,look=(0,.85,.5)),view=72)
P('reverse-crunches',merge(FLOOR,dict(b=dict(SIDEA,**TT))),dict(up=(0,-.42,-.91),bend=.55,look=(0,.1,-1),b=dict(T=(.06,.60,-.80),S=(.0,.86,.50))),view=72)
P('cocoons',merge(FLOOR,dict(b=dict(LEGF(.12),A=(.15,.12,-1),B=(.05,.12,-1),N=(0,1,0),lift=.4))),dict(up=(0,.62,-.78),bend=.6,look=(0,.8,-.5),b=dict(T=(.06,.95,.12),S=(.0,-.12,1),lift=0.,A=(.18,.10,1),B=(.0,.18,1),N=(-1,0,0))),view=72)
P('jackknife-sit-up',merge(FLOOR,dict(b=dict(LEGF(.04),A=(.15,.05,-1),B=(.05,.05,-1),N=(0,1,0),lift=.4))),dict(up=(0,.86,-.51),bend=.4,look=(0,.9,.2),b=dict(T=(.05,.72,.69),S=(.0,.62,.78),lift=0.,A=(.05,.25,.97),B=(0,.40,.92),N=(-1,0,0))),view=74)
P('v-ups',merge(FLOOR,dict(b=dict(LEGF(.10),A=(.15,.08,-1),B=(.05,.08,-1),N=(0,1,0),lift=.4))),dict(up=(0,.80,-.60),bend=.4,look=(0,.9,.1),b=dict(LEGF(.95),lift=0.,A=(.05,.45,.9),B=(0,.55,.84),N=(-1,0,0))),view=74)
P('v-sit',merge(LSIT,dict(b=dict(T=(.08,.35,.94),S=(0,-.55,.84),F=(0,-.2,1)))),dict(up=(0,.84,-.54),look=(0,1,.1),b=dict(LEGF(.78),A=(.12,-.05,1),B=(0,.10,1),H=(0,.1,1),N=(-.4,.9,0))),view=72)
BOAT=dict(up=(0,.86,-.50),look=(0,1,0),b=dict(LEGF(.80),A=(.12,-.20,1),B=(0,.02,1),H=(0,0,1),N=(-.4,.9,0)))
P('boat-pose',merge(BOAT,dict(b=dict(T=(.05,.72,.69),S=(0,.0,1)))),BOAT,view=70)
P('dead-bug-hold',merge(FLOOR,dict(b=dict(TT,A=(.05,1,.0),B=(0,1,0),N=(-1,0,0),H=(0,1,0)),l=LEGF(.14),r=dict(A=(.12,.10,-1),B=(.03,.08,-1),N=(0,1,0),H=(0,.05,-1),lift=.35))),view=62)
P('six-inch-hold',merge(FLOOR,dict(b=dict(LEGF(.22),**SIDEA))),view=70)
P('lying-leg-raise',merge(FLOOR,dict(b=dict(LEGF(.10),**SIDEA))),dict(b=dict(T=(.05,1,.05),S=(0,1,.02),F=(0,.8,.6))),view=72)
HALF=merge(FLOOR,dict(up=(0,.12,-.99),bend=.25,look=(0,.5,-.86),b=SIDEA))
P('flutter-kicks',HALF,loop=[(0,dict(l=LEGF(.42),r=LEGF(.14))),(.5,dict(l=LEGF(.14),r=LEGF(.42)))],cycle=1.0,poses=31,view=68)
SC=lambda x,y:dict(T=(x,y,.96),S=(x,y,.96),F=(.05,.5,.86))
P('scissor-kicks',HALF,loop=[(0,dict(l=LEGF(.80),r=LEGF(.14))),(.5,dict(l=LEGF(.14),r=LEGF(.80)))],cycle=1.8,poses=49,view=66)
P('heel-touches',merge(CRL,dict(up=(0,.26,-.97),bend=.45,look=(0,.7,-.7),b=dict(T=(.12,.72,.69),S=(.02,-.94,.33),A=(.36,.02,.94),B=(.10,.0,1),N=(0,1,0),H=(0,0,1)))),loop=[(0,dict(up=(.30,.26,-.92),lean=-.75,sh=(.90,-.05,-.43),l=dict(G=('l_foot',(.06,.02,-.03)),back=.3))),(.5,dict(up=(-.30,.26,-.92),lean=.75,sh=(.90,.05,.43),r=dict(G=('l_foot',(.06,.02,-.03)),back=.3)))],cycle=2.4,poses=61,view=35,tilt=.45)
P('cross-body-crunch',merge(FLOOR,dict(l=dict(T=(.10,.80,.60),S=(.02,-.86,.50),F=(.1,-.36,.92)),r=dict(T=(.62,.50,.60),S=(-.92,.12,.36),F=(-.5,.6,.6)),b=EARS)),dict(up=(0,.42,-.91),sh=(.74,.52,.42),bend=.55,look=(-.3,.75,-.6),r=dict(T=(.45,.80,.36),S=(-.90,.30,.30))),view=50)
P('supine-windshield-wipers',merge(FLOOR,dict(b=dict(TARM,T=(.03,1,.02),S=(0,1,0),F=(0,.9,.4)))),loop=[(0,dict(line=(.62,-.78,0),sh=(1,-.02,0),l=dict(T=(.80,.60,.02),S=(.80,.60,0)),r=dict(T=w(.80,.60,.02),S=w(.80,.60,0)))),(.5,dict(line=(.62,.78,0),sh=(1,.02,0),l=dict(T=(-.80,.60,.02),S=(-.80,.60,0)),r=dict(T=w(-.80,.60,.02),S=w(-.80,.60,0))))],cycle=5.,poses=97,view=20,tilt=.4)
RT=dict(up=(0,.88,-.48),look=(0,1,.1),bend=.25,b=dict(T=(.10,.42,.90),S=(0,-.35,.94),F=(0,.25,.97)))
def twist(a,x):
    """Hands clasped in front of the chest; the shoulders turn and take them along."""
    return dict(sh=(cos(a),0,-sin(a)),look=(.7*sin(a),1,.3),b=dict(own=1,A=(.28,-.78,.56),B=(-.62,.10,.78),H=(-.5,.1,.85),N=(-.1,1,.1)))
P('russian-twist',RT,loop=[(0,twist(.95,.9)),(.5,twist(-.95,-.9))],cycle=2.6,poses=61,view=30)
P('superman',merge(PRONE,dict(y=None,b=dict(A=(.18,.05,1),B=(.05,.03,1),N=(-1,0,0),H=(0,0,1),lift=.3))),dict(up=(0,.24,.97),bend=-.30,look=(0,.35,.94),b=dict(T=(.07,.16,-1),S=(0,.14,-1),A=(.18,.34,1),B=(.05,.36,1))),view=74)
P('bird-dog-hold',merge(FOURS,dict(l=dict(lift=.4,A=(.05,.10,1),B=(0,.08,1),H=(0,.08,1),N=(-1,0,0)),r=dict(T=(0,.02,-1),S=(0,.05,-1),F=(0,-.7,-.5)))),view=72)
P('bear-plank-hold',dict(up=(0,.08,1),look=(0,.1,1),b=dict(T=(.05,-.86,.50),S=(0,-.16,-1),F=(0,-.90,.44),A=(.03,-1,.02),B=(-.02,-1,.0),**PALM)),view=70)
BEAR=dict(up=(0,.10,1),look=(0,.2,1),y=.50,b=dict(F=(0,-.80,.6),**PALM))
def bear(zf,zh,s):return {s:dict(ball=(.12,.055,zf),wrist=None),('r' if s=='l' else 'l'):{}}
P('fire-hydrant',FOURS,dict(line=(.96,-.28,0),l=dict(T=(.92,-.18,.10),S=(.25,-.05,-1))),view=20,hold=.4)
P('glute-kickback',merge(FOURS,dict(l=dict(T=(.05,-1,.30)))),dict(l=dict(T=(.05,.12,-1),S=(0,1,-.10),F=(0,.2,1))),view=74,hold=.5)
P('glute-kickback-hold',merge(FOURS,dict(l=dict(T=(.05,.10,-1),S=(0,1,-.10),F=(0,.2,1)))),view=74)
PLANKD=dict(up=(0,.33,.94),look=(0,.2,1),b=dict(T=(.04,-.33,-.94),S=(0,-.33,-.94),F=(0,-.93,.36),A=(.03,-1,.04),B=(-.02,-1,.0),**PALM))
P('single-arm-plank',merge(PLANKD,dict(b=dict(T=(.14,-.33,-.94)))),dict(sh=(1,.03,0),r=dict(A=(.30,-.06,-.95),B=(.02,-.22,-.97),H=(0,-.3,-.95),N=(0,-1,0))),view=48)
def climb(p):
    q=(1+cos(2*pi*p))/2;q=q*q*(3-2*q);return leg_to(.47,.06,dict(foot=(.09,.19-.02*q+.05*sin(pi*q),-.71+.81*q),F=(0,-.93+.13*q,.36-.81*q)))      # 1 = knee under the chest, 0 = leg back
PKT=merge(PLANKP,dict(y=.45,z=.07,firm=True,up=(0,.30,.95),b=dict(ball=None)))
P('plank-knee-tuck',merge(PKT,dict(l=climb(.5),r=climb(.5))),dict(up=(0,.24,.97),bend=.35,look=(0,-.2,1),l=climb(1.)),via=[(j/4,dict(l=climb(.5+j/8),bend=.35*j/4)) for j in(1,2,3)],view=72,near=45)
P('mountain-climbers',merge(PLANKP,dict(y=.47,z=.06,firm=True,up=(0,.27,.96),b=dict(ball=None))),loop=[(j/12,dict(l=climb(j/12),r=climb(j/12+.5))) for j in range(12)],even=True,cycle=1.2,poses=37,view=70,main=['abs','hip_flexors'],help=['front_delts','quads'],near=45)
SPL=dict(line=(0,1,0),up=(-.94,.33,0),look=(-.94,.33,0),l=dict(T=(.94,-.33,.0),S=(.94,-.33,0),F=(.35,-.1,.93),A=(.96,-.08,.08),B=(.94,-.36,.0),N=(0,0,1)),r=dict(T=w(.94,-.33,0),S=w(.94,-.33,0),F=w(.35,-.1,.93),A=w(0,-1,.03),B=w(0,-.05,1),H=w(0,-.05,1),N=w(0,1,0)))
P('side-plank-leg-lift',SPL,dict(l=dict(T=(.90,.42,0),S=(.90,.42,0))),view=12)
P('side-plank-leg-lift-hold',merge(SPL,dict(l=dict(T=(.90,.42,0),S=(.90,.42,0)))),view=12)
part('d')
# ---- push-ups, handstands, side lying, pilates
PU=dict(y=.42,z=.08,up=(0,.38,.925),look=(0,.30,.95),b=dict(ball=(.09,.055,-.76),F=(0,-.93,.36),T=None,S=None,wrist=(.27,.075,.52),A=(.20,-1,.0),**PALM))
PD=dict(y=.165,z=.05,up=(0,.09,1),b=dict(A=(.74,.25,-.62),T=(.04,-.03,-1),S=(0,-.0,-1)))
def pd(**k):return merge(PD,k)
P('archer-push-ups',merge(PU,dict(b=dict(wrist=(.54,.075,.50),A=(.6,-.8,0)))),dict(x=.24,y=.18,z=.05,up=(0,.09,1),l=dict(A=(.80,.25,-.55),T=(-.27,-.03,-1),S=(-.27,0,-1)),r=dict(A=(1,-.28,.05),T=(.27,-.03,-1),S=(.27,0,-1))),view=28,tilt=.2)
AIR=merge(PU,dict(y=.50,up=(0,.50,.86),b=dict(T=(0,-.40,-.92),S=(0,-.40,-.92),wrist=(.27,.20,.52))))
P('plyo-push-up',merge(PU,PD),AIR,via=[(.55,merge(PU,{}))],view=62,work=.55,back=.6,hold=0.,rest=.5)
P('clap-push-ups',merge(PU,PD),merge(AIR,dict(b=dict(wrist=(.045,.32,.62),H=(-.1,-.35,.95),N=(0,1,.2)))),via=[(.55,merge(PU,{}))],view=50,work=.6,back=.65,hold=0.,rest=.5)
P('pseudo-planche-push-ups',merge(PU,dict(b=dict(wrist=(.25,.075,.30),H=(.7,-.1,-.7),N=(.7,0,.7),A=(.1,-.92,-.4)))),dict(y=.165,z=.05,up=(0,.09,1),b=dict(A=(.45,.55,-.70),T=(.04,-.03,-1),S=(0,0,-1))),view=66)
P('planche-lean-floor',merge(PU,dict(z=.12,b=dict(wrist=(.22,.075,.33),H=(.7,-.1,-.7),N=(.7,0,.7),A=(.1,-.90,-.45)))),view=70)
P('planche',dict(up=(0,.10,1),look=(0,.35,1),b=dict(T=(.04,.04,-1),S=(0,.04,-1),F=(0,-.1,-1),A=(.12,-.84,-.52),B=(.0,-.84,-.52),H=(.7,-.1,-.7),N=(.7,0,.7))),view=72)
P('spiderman-push-up',PU,merge(PD,dict(l=dict(ball=None,T=(.85,-.10,.52),S=(-.10,-.05,-1),F=(.1,-.2,-1)))),view=48,tilt=.2)
PIKE=dict(y=.80,z=-.12,up=(0,-.72,.69),look=(0,-.9,.1),b=dict(ball=(.10,.055,-.52),F=(0,-.80,.6),wrist=(.25,.075,.55),A=(.2,-.7,.7),lift=.35,**PALM))
P('pike-push-ups',PIKE,dict(y=.70,z=-.10,up=(0,-.76,.65),b=dict(A=(.75,-.1,.35),lift=.15)),view=66)
HS=dict(up=(0,-1,0),look=(0,-1,-.25),b=dict(T=(.04,1,0),S=(0,1,0),F=(0,.9,-.3),A=(.05,-1,0),B=(0,-1,.03),H=(0,-.12,-1),N=(-1,0,0),lift=.42))
P('handstand-hold',HS,view=128)
P('handstand-push-ups',HS,dict(up=(0,-1,-.14),b=dict(T=(.04,1,.10),S=(0,1,.05),A=(.72,-.25,-.55),B=(-.38,-.88,.30),lift=.1)),view=128)
REVP=dict(up=(0,.36,-.93),look=(0,.6,-.8),b=dict(T=(.04,-.34,.94),S=(0,-.34,.94),F=(.05,.05,1),A=(.10,-1,-.02),B=(.0,-1,.02),H=(.1,-.1,1),N=(-1,0,0)))
P('reverse-plank',merge(REVP,dict(up=(0,.80,-.6),b=dict(T=(.04,-.10,.99),S=(0,-.06,1),F=(.05,.5,.85),A=(.1,-1,.02)))),REVP,view=70)
P('reverse-plank-dips',REVP,dict(up=(0,.22,-.97),b=dict(T=(.04,-.18,.98),S=(0,-.18,.98),A=(.18,-.50,-.85),B=(-.05,-.80,.6),lift=.12)),view=70)
TAB=dict(up=(0,.04,-1),look=(0,.3,-1),b=dict(T=(.10,.02,1),S=(0,-1,.02),F=(.12,-.36,.92),A=(.10,-1,-.02),B=(.0,-1,.02),H=(.1,-.1,1),N=(-1,0,0)))
P('reverse-tabletop-hold',TAB,view=66)
P('reverse-tabletop-hip-pulses',merge(TAB,dict(up=(0,.42,-.9),b=dict(T=(.10,.34,.94)))),TAB,view=66,work=.8,back=.8,hold=.3)
P('crab-dips',merge(TAB,dict(up=(0,.40,-.91),b=dict(T=(.12,.30,.95),S=(0,-1,.05)))),dict(up=(0,.22,-.97),b=dict(T=(.12,.36,.93),A=(.18,-.50,-.85),B=(-.05,-.80,.6),lift=.12)),view=62)
P('pilates-leg-pull-back',REVP,dict(l=dict(T=(.03,.60,.8),S=(0,.60,.8),F=(0,.9,.4))),view=68)
P('pilates-leg-pull-front',PLANKD,dict(l=dict(T=(.04,.10,-1),S=(0,.10,-1),F=(0,-.3,-.95))),view=70)
SLY=dict(up=(-1,.03,0),line=(0,1,0),look=(-1,.10,0),l=dict(A=(.72,-.25,.65),B=(.10,-.80,.6),H=(-.3,-.3,.9)),r=dict(A=w(-.80,-.05,.58),B=w(-.62,.45,-.62),H=w(-.8,.5,-.3)))
CLM=merge(SLY,dict(l=dict(T=(.70,-.04,.71),S=(.70,-.05,-.71),F=(.6,-.1,.8)),r=dict(T=w(.70,-.03,.71),S=w(.70,-.02,-.71),F=w(.6,-.1,.8))))
OPEN=dict(line=(0,1,-.10),l=dict(T=(.62,.55,.56),S=(.62,-.52,-.58),F=(.55,-.4,.75)))
P('clamshells',CLM,OPEN,view=14,tilt=.2,hold=.5);P('clamshells-hold',merge(CLM,OPEN),view=14,tilt=.2)
STL=merge(SLY,dict(l=dict(T=(1,-.04,.02),S=(1,-.05,-.02),F=(.35,-.1,.93)),r=dict(T=w(1,-.02,.02),S=w(1,-.02,-.02),F=w(.35,-.1,.93))))
P('side-lying-hip-abduction',STL,dict(l=dict(T=(.80,.60,0),S=(.80,.60,0))),view=14,tilt=.16,hold=.4,main=['side_glutes','glutes'])
P('side-lying-hip-abduction-hold',merge(STL,dict(l=dict(T=(.80,.60,0),S=(.80,.60,0)))),view=14,tilt=.16,main=['side_glutes','glutes'])
like('side-lying-hip-adduction-hold','side_lying_adduction',None,fixed(f('side_lying_adduction'),.92),**HOLD)
P('pilates-kneeling-side-kick',dict(up=(-.90,.44,0),line=(.44,.90,0),look=(-.8,.6,0),l=dict(T=(.98,.10,.0),S=(.98,.10,0),F=(.6,-.1,.8),A=(.20,.90,.35),B=(-.80,-.55,-.25),H=(-.8,-.5,-.2)),r=dict(T=w(0,-1,0),S=w(0,-.02,-1),F=w(0,-.2,-1),A=w(-.12,-1,.02),B=w(0,-1,.02),H=w(-.8,-.1,.6),N=w(.6,0,.8))),dict(l=dict(T=(.62,.12,.78),S=(.62,.12,.78))),view=18)
SPH=dict(up=(-.82,.57,0),line=(.57,.82,0),look=(-.82,.57,0),l=dict(T=(.93,-.37,.05),S=(.93,-.37,0),F=(.4,-.2,.9),A=(.95,-.10,.05),B=(.95,-.3,0),N=(0,0,1)),r=dict(T=w(.93,-.36,-.05),S=w(.93,-.36,0),F=w(.4,-.2,.9),A=w(-.10,-1,0),B=w(.05,-1,0),H=w(-.8,-.12,.6),N=w(.6,0,.8)))
P('pilates-side-bend',merge(SPH,dict(up=(-.55,.83,0),line=(.83,.55,0),look=(-.4,.9,0),l=dict(T=(.80,-.05,.60),S=(.70,-.30,-.65)),r=dict(T=w(.80,-.12,.58),S=w(.75,-.02,-.66)))),merge(SPH,dict(up=(-.86,.50,0),lean=-.25,l=dict(A=(-.35,.93,.05),B=(-.95,.30,.05),lift=.4))),view=14)
P('pilates-roll-down',STAND,dict(z=-.10,up=(0,-.35,.94),bend=1.05,look=(0,-1,-.2),b=dict(A=(.05,-1,.05),B=(-.02,-1,.05),H=(0,-1,.1))),view=80,**ST('erectors','hamstrings','abs'))
P('pilates-roll-over',merge(FLOOR,dict(b=dict(SIDEA,**LEGF(1.5)))),dict(up=(0,-.75,-.66),bend=.8,look=(0,.2,-1),b=dict(T=(.05,.02,-1),S=(0,.02,-1),F=(0,0,-1),A=(.3,-.3,.9))),view=76)
SAW=dict(up=UPR,b=dict(T=(.55,.0,.84),S=(.55,-.02,.84),F=(.1,.93,.3),A=(1,.02,0),B=(1,0,0),N=(0,0,1)))
P('pilates-saw',SAW,dict(up=(.42,.62,.66),sh=(.45,-.10,-.89),bend=.35,look=(.5,.2,.8),l=dict(A=(.25,.25,-.95),B=(.1,.25,-.95)),r=dict(A=w(.45,-.45,.80),B=w(.55,-.30,.80),lift=.2)),via=[(.45,dict(sh=(.35,0,-.93)))],view=28,tilt=.2,**ST('obliques','hamstrings','erectors'))
P('pilates-spine-stretch-forward',merge(SAW,dict(up=(0,1,-.06),look=(0,.12,1),b=dict(T=(.32,.0,.95),S=(.32,-.02,.95),A=(.05,-.05,1),B=(0,0,1),N=(-1,0,0)))),dict(up=(0,.80,.60),bend=1.05,look=(0,-.5,.8),b=dict(A=(.05,-.12,1),B=(0,-.05,1))),view=66,**ST('erectors','hamstrings'))
P('pilates-spine-twist',merge(LSIT,dict(b=dict(A=(1,0,0),B=(1,0,0),H=(1,0,0),N=(0,0,1),own=1))),loop=[(0,dict(sh=(.35,0,-.93),look=(.5,.9,0))),(.5,dict(sh=(.35,0,.93),look=(-.5,.9,0)))],cycle=4.,poses=81,view=30,tilt=.2,**ST('obliques','erectors'))
part('e')
# ---- standing stretches and balance
HANG=dict(ARMS)
SIDEB=dict(up=(-.42,.91,0),lean=-.30,look=(-.45,.9,0),l=dict(A=(-.18,1,.05),B=(-.75,.66,.05),H=(-.8,.5,0),N=(0,0,-1),lift=.4))
SBS=merge(STAND,dict(b=dict(T=(.16,-1,0),S=(.12,-1,0)),r=dict(ARMS)))
P('standing-side-bend',merge(SBS,dict(l=dict(OVER))),merge(SIDEB,dict(x=.05)),view=12,**ST('obliques','lats','side_glutes'))
SBF=merge(STAND,dict(b=dict(T=(.16,-1,0),S=(.12,-1,0),**OVER)))
SBL=dict(up=(-.36,.93,0),lean=-.25,look=(-.4,.9,0),x=.05,l=dict(A=(-.22,1,.05),B=(-.5,.85,.05)),r=dict(A=w(-.55,.85,.05),B=w(-.5,.85,.05)))
P('standing-side-bend-flow',SBF,loop=[(0,SBL),(.5,swap(merge(SBF,SBL)))],cycle=4.,poses=81,view=12,**ST('obliques','lats'))
P('torso-twists',merge(STAND,dict(b=dict(T=(.16,-1,0),S=(.08,-1,0),own=1,A=(.85,-.45,.35),B=(-.85,.05,.55),H=(-1,0,.1),N=(0,1,.3)))),loop=[(0,dict(sh=(.35,0,-.93),line=(.93,0,-.36),look=(.45,.9,.1))),(.5,dict(sh=(.35,0,.93),line=(.93,0,.36),look=(-.45,.9,.1)))],cycle=2.6,poses=61,view=20,**ST('obliques','erectors'))
P('overhead-triceps-stretch',merge(STAND,dict(l=dict(A=(.10,1,.0),B=(-.05,1,0),lift=.4),r=dict(A=(.35,.8,.2),B=(-.5,.85,0),lift=.3))),dict(up=(-.05,1,0),l=dict(A=(-.02,1,-.10),B=(-.34,-.90,-.28),H=(-.2,-1,-.1),N=(-.5,0,.8)),r=dict(A=(.62,.76,-.10),B=(-.90,.42,-.10),H=(-1,.1,-.1),N=(0,-.6,-.8))),view=158,**ST('triceps','lats'))
P('neck-side-stretch',merge(STAND,dict(l=dict(A=(.2,-1,-.1),B=(.1,-1,0)),r=dict(A=(.7,.55,.3),B=(-.5,.85,0),H=(-.8,.5,0)))),dict(look=(-.72,.69,.03),lean=.0,r=dict(A=(.86,.50,.12),B=(-.88,.48,-.02),H=(-.9,-.45,0),N=(0,.0,-1),G=('c_head_null',(-.060,.02,.0)))),extra=('neck_lean','head_lean'),view=8,**ST('neck','upper_traps'))
P('isometric-neck-side',merge(STAND,dict(look=(.03,1,0),l=dict(A=(.86,.12,.30),B=(-.62,.76,-.18),H=(-.25,1,-.1),N=(0,-.3,-1),G=('c_head_null',(.115,-.09,.02))))),view=12,**ST('neck','upper_traps'))
P('chin-tuck-hold',merge(STAND,dict(look=(0,1,.22))),dict(look=(0,1,-.10)),view=78,main=['neck'],help=['upper_traps'],hold=1.6)
P('standing-quad-stretch',merge(STAND,dict(l=dict(S=(0,-.2,-1),F=(0,-1,0)))),dict(l=dict(T=(.05,-1,-.06),S=(.0,.82,-.57),F=(0,.6,-.8),A=(.10,-.90,-.42),B=(-.12,-.93,-.35),H=(-.1,-.8,-.6),N=(-.4,.3,-1),G=('l_foot',(0,0,0)))),flat=.5,view=66,**ST('quads','hip_flexors'))
WIDE=dict(y=.78,z=0,up=UPR,l=dict(foot=(.45,.08,0),F=(.45,-.36,.82)),r=dict(foot=(.45,.08,0),F=(.35,-.36,.86)),b=ON_HIPS)
P('standing-adductor-stretch',WIDE,dict(y=.64,x=.22,z=-.12,up=(.05,.88,.46)),view=18,**ST('adductors'))
SLU=dict(y=.89,z=0,x=.44,up=UPR,l=dict(foot=(.52,.08,0),F=(.3,-.36,.88)),r=dict(foot=(-.36,.08,0),F=(.15,-.36,.92)),b=PRAY)
P('side-lunge',SLU,dict(y=.50,x=.34,z=-.24,up=(0,.74,.67),r=dict(foot=(.47,.08,0))),via=[(.35,dict(y=.78,x=.38,z=-.06,up=(0,.95,.3),r=dict(foot=(.25,.18,0))))],view=30)
P('cossack-squat',merge(WIDE,dict(y=.72,b=PRAY,l=dict(foot=(.49,.08,0)),r=dict(foot=(.49,.08,0)))),dict(y=.27,x=.34,z=-.17,up=(0,.86,.50),l=dict(F=(.55,-.36,.75),T=(.55,.30,.78)),r=dict(foot=(.58,.085,0),F=(.25,.93,.25))),view=20)
OUTA=dict(A=(.85,-.55,0),B=(.7,-.7,.2),H=(1,-.2,0),N=(0,0,1))
P('standing-hip-abduction',merge(STAND,dict(b=ON_HIPS)),dict(up=(-.10,1,0),line=(.99,.12,0),l=dict(T=(.62,-.78,.0),S=(.62,-.78,0),F=(.3,-.36,.88))),view=14,main=['side_glutes','glutes'],hold=.4)
SUP=lambda x,z=.0,y=1.06:lambda k,at:[('rod',(x,.03,z),(x,y,z),.022,'frame'),('box',(x,.02,z),(.34,.04,.34),'frame'),('rod',(x,y,z-.10),(x,y,z+.10),.022,'frame')]     # something to hold on to
HOLDR=lambda x,z,y:dict(A=(.4,-.8,-.45),fist=(x,y,z),B=None,H=None,N=None)
P('lateral-leg-swing',merge(STAND,dict(l=dict(OUTA),r=dict(OUTA))),loop=[(0,dict(line=(.98,.2,0),l=dict(T=(.72,-.69,.05),S=(.72,-.69,.05)))),(.5,dict(line=(.98,-.12,0),l=dict(T=(-.45,-.86,.28),S=(-.45,-.86,.28))))],cycle=1.9,poses=49,view=12,**ST('adductors','side_glutes'))
P('leg-swing-front-to-back',merge(STAND,dict(l=dict(OUTA),r=dict(OUTA))),loop=[(0,dict(up=(0,1,-.12),l=dict(T=(.04,-.50,.87),S=(0,-.60,.8)))),(.5,dict(up=(0,1,.22),l=dict(T=(.04,-.80,-.6),S=(0,-.62,-.78))))],cycle=1.9,poses=49,view=74,**ST('hamstrings','hip_flexors'))
FOLLOW=dict(T=(.08,-.92,.35),S=(0,-.62,-.78),F=(0,-.8,-.3))
P('single-leg-calf-raise',merge(STAND,dict(l=dict(T=(.0,-1,0)),r=FOLLOW,b=ON_HIPS)),dict(l=dict(F=(.03,-.86,.52))),view=58,hold=.4)
SSL=merge(STAND,dict(l=dict(T=(-.02,-1,0)),r=dict(T=(.06,-.42,.9),S=(0,-1,-.05),F=(0,-.36,.92))))
P('supported-single-leg-stand',merge(SSL,dict(r=dict(HOLDR(.44,.10,1.05)))),gear=lambda k,at:SUP(-.44,.10)(k,at),view=35)
TND=dict(y=.885,z=0,x=0,up=UPR,look=(0,1,.05),l=dict(foot=(.0,.08,.15),F=(0,-.36,.93)),r=dict(foot=(.0,.08,-.15),F=(0,-.36,.93)),b=OUTA)
P('tandem-stance',TND,view=42)
P('heel-to-toe-walk',TND,loop=[(0,{}),(.25,dict(l=dict(foot=(.0,.08,.0)),r=dict(foot=(.12,.17,.0)))),(.5,dict(l=dict(foot=(0,.08,-.15)),r=dict(foot=(0,.08,.15)))),(.75,dict(r=dict(foot=(.0,.08,.0)),l=dict(foot=(.12,.17,.0))))],cycle=3.,poses=73,view=36)
FWDA=dict(A=(.05,-.05,1),B=(0,.0,1),H=(0,0,1),N=(-.5,.9,0))
PIS=dict(y=.89,z=0,x=.03,up=UPR,l=dict(foot=(.05,.08,0),F=(.12,-.36,.92)),r=dict(T=(.06,-.92,.4),S=(0,-.92,.4),F=(0,.1,1)),b=FWDA)
P('pistol-squat',PIS,dict(y=.30,z=-.20,up=(0,.74,.67),look=(0,.9,.4),r=dict(T=(.02,.10,1),S=(0,.05,1),F=(0,.93,.36))),view=58)
P('shrimp-squat',merge(PIS,dict(r=dict(T=(.06,-1,-.05),S=(0,.75,-.66),F=(0,.5,-.85),A=(.12,-.88,-.45),B=(-.1,-.95,-.3),H=(0,-.8,-.6),N=(-.4,.3,-1)))),dict(y=.46,z=-.17,up=(0,.78,.62),r=dict(T=(.05,-.97,-.24),S=(0,.90,-.42),F=(0,.6,-.8),A=(.12,-.55,-.83),B=(-.1,-.35,-.93),G=('l_foot',(0,0,0)))),flat=.5,view=66)
P('sissy-squat',merge(STAND,dict(b=ON_HIPS)),dict(up=(0,.72,-.69),look=(0,.85,-.5),b=dict(T=(.10,-.70,.71),S=(.02,-.55,-.84),F=(.08,-.92,.40))),view=72)
P('nordic-hamstring-curl',merge(KNEEL,dict(b=dict(A=(.25,-.75,.6),B=(-.1,.25,.95),H=(0,.5,.85)))),dict(up=(0,.40,.92),look=(0,.55,.83),b=dict(T=(.10,-.40,-.92),A=(.25,-.55,.8),B=(.05,-.25,.97),H=(0,.4,.9),N=(-1,0,0))),gear=lambda k,at:[('rod',(-.34,.215,-.45),(.34,.215,-.45),.045,'pad')]+[('box',(s_*.36,.11,-.45),(.05,.22,.07),'frame') for s_ in(1,-1)],view=72)
P('reverse-nordic-curl',merge(KNEEL,dict(b=dict(PRAY))),dict(up=(0,.50,-.87),look=(0,.62,-.78),b=dict(T=(.10,-.50,.87))),view=72)
P('donkey-calf-raise',merge(STAND,dict(z=-.05,y=.915,up=(0,.02,1),look=(0,.1,1),b=dict(fist=(.20,.74,.88),A=(.1,-.35,.94),B=None,H=None,N=None))),dict(y=1.0,b=dict(F=(.05,-.86,.52))),gear=lambda k,at:[('rod',(-.45,.74,.90),(.45,.74,.90),.022,'steel')]+[('box',(s_*.45,.37,.90),(.06,.74,.06),'frame') for s_ in(1,-1)]+[('box',(s_*.45,.02,.90),(.06,.04,.5),'frame') for s_ in(1,-1)],view=70,hold=.4,flat=False)
# ---- jumps and running on the spot
hop=lambda h,a=.55:lambda k:h*max(0.,(k-a)/(1-a))**.8
SQD=dict(z=-.22,up=(0,.72,.70),look=(0,.9,.45),b=dict(T=(.25,-.18,.95),S=(.0,-.92,-.40),F=(.2,-.36,.92),A=(.12,-.55,-.83),B=(0,-.75,-.66)))
JMP=merge(STAND,dict(b=dict(T=(.08,-1,.04),F=(.03,-.95,.3),A=(.12,-.55,.83),B=(0,-.1,1))))
P('jump-squat',merge(JMP,SQD),JMP,via=[(.55,dict(b=dict(F=(.12,-.6,.8),A=(.12,-.95,.3),B=(0,-.8,.6))))],floor=hop(.30),work=.55,back=.65,hold=0.,rest=.35,view=55)
BOX=.50
P('box-jump',merge(JMP,dict(SQD,z=-.62)),merge(STAND,dict(z=.10)),via=[(.5,merge(JMP,dict(z=-.42,b=dict(A=(.12,.2,1),B=(0,.3,1))))),(.64,dict(z=-.36,up=(0,.88,.48),b=dict(T=(.16,.10,.99),S=(0,-1,-.25),F=(.08,-.2,.98),A=(.2,-.1,1),B=(0,.1,1)))),(.80,dict(z=.0,up=(0,.80,.6),b=dict(T=(.2,.25,.95),S=(0,-1,-.3),F=(.1,-.36,.92),A=(.2,-.3,.9),B=(0,.0,1))))],floor=lambda k:0. if k<.42 else .0+(BOX+.08)*smo((k-.42)/.24)-.08*smo((k-.74)/.10),gear=lambda k,at:[('box',(0,BOX/2,.20),(.70,BOX,.55),'frame')],work=1.1,back=1.3,hold=.5,view=66)
LJ=lunge(.42,.36,-.44,b={});LJ=dict(up=(0,1,.12),l=dict(T=(.05,-.25,.97),S=(0,-1,-.05),F=(.1,-.36,.92),A=(.12,-.85,-.5),B=(0,-.3,.95)),r=dict(T=(.05,-.95,-.32),S=(0,-.42,-.91),F=(0,-.90,.42),A=(.12,-.75,.66),B=(0,.6,.8)))
MIDJ=dict(up=UPR,b=dict(T=(.05,-1,0),S=(0,-1,-.1),F=(.03,-.92,.4),A=(.12,-1,0),B=(0,-.1,1)))
P('plyo-lunge',LJ,loop=[(0,{}),(.10,{}),(.34,merge(LJ,MIDJ)),(.5,swap(LJ)),(.60,swap(LJ)),(.84,merge(LJ,MIDJ))],floor=lambda p:.22*max(0.,sin(pi*min(1,max(0,((p%.5)-.17)/.30)))),cycle=2.6,poses=79,view=62)
JACK0=merge(STAND,{});JACK1=dict(b=dict(T=(.42,-.92,0),S=(.40,-.92,0),F=(.3,-.45,.85),A=(.42,.92,.05),B=(.05,1,.05),N=(0,0,-1),lift=.3))
P('jumping-jacks',JACK0,loop=[(0,{}),(.25,dict(b=dict(T=(.22,-1,0),S=(.2,-1,0),F=(.1,-.8,.6),A=(1,.0,.05),B=(1,.1,.05),N=(0,.6,.6),lift=.1))),(.5,JACK1),(.75,dict(b=dict(T=(.22,-1,0),S=(.2,-1,0),F=(.1,-.8,.6),A=(1,.0,.05),B=(1,.1,.05),N=(0,.6,.6),lift=.1)))],floor=lambda p:.09*abs(sin(2*pi*p)),cycle=1.2,poses=37,view=14,main=['side_delts','calves'],help=['side_glutes','quads'])
def runner(T,S,F,T2,S2,F2,a=1.,up=(0,1,.10)):
    """Half a stride: left knee in front; arms swing the other way round."""
    return dict(up=up,l=dict(T=T,S=S,F=F,A=(.14,-.80,-.62*a),B=(-.05,-.30,.95)),r=dict(T=T2,S=S2,F=F2,A=(.10,-.82,.56*a),B=(-.22,.62,.75)),b=dict(N=(0,1,.2)))
HKN=runner((.05,-.05,1),(0,-1,-.12),(0,-.36,.92),(.03,-1,0),(0,-1,-.05),(.03,-.75,.65))
P('high-knees',HKN,loop=[(0,{}),(.25,dict(b=dict(T=(.04,-.90,.42),S=(0,-.92,-.4),F=(0,-.7,.7),A=(.12,-1,0)))),(.5,swap(HKN)),(.75,dict(b=dict(T=(.04,-.90,.42),S=(0,-.92,-.4),F=(0,-.7,.7),A=(.12,-1,0))))],floor=lambda p:.05*abs(sin(2*pi*p)),cycle=.75,poses=25,view=62,main=['hip_flexors','quads'],help=['calves','abs'],flat=False)
HFL=runner((.03,-1,.05),(0,.55,-.84),(0,.2,-1),(.03,-1,0),(0,-1,-.05),(.03,-.75,.65),.5)
P('heel-flicks',HFL,loop=[(0,{}),(.25,dict(b=dict(T=(.04,-1,.1),S=(0,-.80,-.6),F=(0,-.9,.4),A=(.12,-1,0)))),(.5,swap(HFL)),(.75,dict(b=dict(T=(.04,-1,.1),S=(0,-.80,-.6),F=(0,-.9,.4),A=(.12,-1,0))))],floor=lambda p:.05*abs(sin(2*pi*p)),cycle=.75,poses=25,view=72,main=['hamstrings'],help=['calves','quads'],flat=False)
RUN=runner((.04,-.45,.89),(0,-.80,-.6),(0,-.5,.86),(.03,-.80,-.60),(0,-.50,-.87),(0,-.95,-.3),1.,(0,1,.16))
RUN2=dict(l=dict(T=(.03,-.95,.30),S=(0,-.97,-.24),F=(0,-.36,.92),A=(.12,-1,-.1)),r=dict(T=(.04,-.97,.18),S=(0,.10,-1),F=(0,-.4,-.9),A=(.12,-1,.05)))
def RUNLOOP(R,R2):return[(0,{}),(.25,R2),(.5,swap(R)),(.75,swap(merge(R,R2)))]
P('running',RUN,loop=RUNLOOP(RUN,RUN2),floor=lambda p:.06*abs(cos(2*pi*p)),cycle=.72,poses=25,view=66,main=['quads','hamstrings','calves'],help=['glutes','hip_flexors'],flat=False)
def tread(k,at,up=0.):
    a=up;c,s_=cos(a),sin(a);P_=lambda y,z:(0,y*c+(z+.8)*s_,z*c-y*s_);o=[('slab',P_(-.05,.05),(.56,.06,1.75),-a,'pad'),('slab',P_(-.13,.05),(.68,.10,1.85),-a,'frame')]
    return o+[('rod',(q*.36,P_(0,.80)[1]-.08,.80),(q*.36,P_(0,.80)[1]+1.10,.95),.03,'frame') for q in(1,-1)]+[('slab',(0,P_(0,.80)[1]+1.15,.97),(.78,.30,.05),-.5,'plate')]+[('rod',(q*.36,P_(0,.80)[1]+1.0,.93),(q*.36,P_(0,.80)[1]+.92,.50),.02,'steel') for q in(1,-1)]
P('treadmill-running',RUN,loop=RUNLOOP(RUN,RUN2),floor=lambda p:.20+.05*abs(cos(2*pi*p)),gear=lambda k,at:[(o[0],pt(A_(o[1])+[0,.22,0]),*( (pt(A_(o[2])+[0,.22,0]),) if o[0]=='rod' else (o[2],)),*o[3:]) for o in tread(k,at)],cycle=.72,poses=25,view=66,main=['quads','hamstrings','calves'],help=['glutes','hip_flexors'],flat=False)
part('f')
# ---- hanging, rings, suspension straps
BARY=2.20
HNG=dict(up=(0,1,.0),z=0,b=dict(fist=(.27,BARY,.10),N=(-1,0,0),A=(.12,1,.05),T=(.04,-1,.02),S=(0,-1,-.02),F=(.05,-.8,.6),lift=.3))
hbar=lambda k,at:[bar((0,*at('fist_l')[0][1:]),.62,.016)]+[('box',(s_*.62,1.12,.10),(.07,2.24,.07),'frame') for s_ in(1,-1)]+[('box',(s_*.62,.03,.10),(.07,.06,.9),'frame') for s_ in(1,-1)];air=dict(floor=None,flat=False)
P('hanging-tuck-hold',merge(HNG,dict(b=dict(T=(.06,.25,.97),S=(0,-1,-.02)))),gear=hbar,view=55,**air)
P('hanging-l-sit',merge(HNG,dict(up=(0,1,-.12),b=dict(LEGF(.0)))),gear=hbar,view=60,**air)
P('hanging-leg-raise',HNG,dict(up=(0,.97,-.24),b=dict(LEGF(.12))),gear=hbar,view=60,**air)
P('hanging-pike',merge(HNG,dict(up=(0,.97,-.24),b=dict(LEGF(.0)))),dict(up=(0,.80,-.60),bend=.3,b=dict(LEGF(.95))),gear=hbar,view=64,**air)
P('toes-to-bar',HNG,dict(up=(0,.62,-.78),bend=.3,b=dict(T=(.04,.93,.36),S=(0,.98,.20),F=(0,.9,.4))),via=[(.5,dict(up=(0,.95,-.3),b=dict(LEGF(.1))))],gear=hbar,view=66,**air)
P('front-lever',dict(up=(0,.03,-1),look=(0,.35,-.93),z=0,b=dict(T=(.04,-.0,1),S=(0,-.0,1),F=(0,.3,.95),fist=(.24,BARY,-.10),A=(.06,.86,.52),B=(.0,.86,.52),N=(-1,0,0),back=-.1)),gear=hbar,view=72,**air)
P('back-lever',dict(y=1.72,up=(0,.0,1),look=(0,.3,.95),z=0,b=dict(T=(.04,.02,-1),S=(0,.02,-1),F=(0,-.1,-1),fist=(.24,BARY,.22),A=(.10,.85,-.5),B=(.0,.85,-.5),N=(-1,0,0))),gear=hbar,view=72,**air)
APU=merge(HNG,dict(y=1.20,b=dict(fist=(.50,BARY,.10),A=(.55,.83,.1),lift=.15)))
P('archer-pull-ups',APU,dict(y=1.48,x=.20,z=-.03,up=(0,.98,-.18),l=dict(A=(.55,-.78,.30)),r=dict(A=(.86,.45,.2),lift=.2),b=dict(T=(.04,-1,-.1),S=(0,-.8,-.6))),gear=hbar,view=200,**air)
like('behind-the-neck-pull-ups','pull_up',None,mod(f('pull_up'),hand=lambda g,k,x,y,z,t=IN,**kw:g.hand(.46,y,-.10,t,**kw),trunk=lambda g,k,a:g.trunk(-.16-.08*k),head=lambda g,k,a:g.head(-.4)))
zbar=lambda k,at:[('rod',(0,BARY,-.75),(0,BARY,1.05),.016,'steel')]+[('box',(0,BARY/2+.02,z),(.07,BARY+.04,.07),'frame') for z in(-.75,1.05)]+[('box',(0,.03,z),(.9,.06,.07),'frame') for z in(-.75,1.05)]
P('commando-pull-up',dict(y=1.09,z=0,up=(0,1,-.02),l=dict(fist=(.0,BARY,.20),N=(0,0,-1)),r=dict(fist=(.0,BARY,.06),N=(0,0,-1)),b=dict(T=(.04,-1,.02),S=(.0,-.55,-.83),F=(0,-.7,-.6),lift=.3)),dict(y=1.50,x=-.125,z=-.20,up=(0,1,-.14),b=dict(lift=0.,A=(.55,-.70,.45))),gear=zbar,view=60,**air,hidden=True,touch=6)
def one_rope(k,at):return [('rod',(0,.10,.24),(0,2.75,.24),.021,'cable'),('rod',(0,.02,.24),(0,.12,.24),.035,'cable')]
P('rope-climb',dict(y=1.10,z=0,up=(0,1,-.06),l=dict(fist=(.0,2.06,.235),N=(0,1,0)),r=dict(fist=(.0,1.93,.235),N=(0,1,0)),b=dict(T=(.12,.18,.97),S=(-.18,-.95,-.10),F=(-.1,-.7,.7),lift=.3)),dict(y=1.35,z=-.03,b=dict(T=(.10,-.85,.5),S=(-.08,-.98,-.05),lift=0.,A=(.4,-.7,.6))),gear=one_rope,view=52,**air)
P('human-flag',dict(up=(-1,.0,0),line=(0,1,0),look=(-1,.1,.1),y=1.20,z=0,x=.10,l=dict(T=(1,.04,0),S=(1,.03,0),F=(.8,-.1,.5),fist=(-.86,1.72,.0),A=(-.75,.65,.05),N=(0,.4,1)),r=dict(T=w(1,-.0,0),S=w(1,0,0),F=w(.8,-.1,.5),fist=(.86,.80,.0),A=w(-.75,-.65,.05),N=w(0,1,.4))),gear=lambda k,at:[('rod',(-.86,.02,0),(-.86,2.3,0),.024,'steel'),('box',(-.86,.03,0),(.5,.06,.5),'frame')],view=12,**air)
MU=[(.45,dict(y=1.58,z=-.16,up=(0,.96,-.28),b=dict(A=(.45,-.75,.48),T=(.04,-.96,.28),lift=0.))),(.66,dict(y=1.79,z=-.20,up=(0,.82,.57),b=dict(A=(.55,.25,-.80),T=(.04,-.92,.40),lift=0.)))]
def mu(id,g,x,N,z=.10):P(id,merge(HNG,dict(y=1.10,b=dict(fist=(x,BARY,z),N=(-1,0,0),S=(0,-.85,-.5)))),dict(y=2.23,z=-.03,up=(0,.99,.14),b=dict(A=(.15,-1,-.05),T=(.04,-1,.12),N=N,lift=0.)),via=MU,gear=g,view=62,work=1.6,back=1.8,hold=.5,**air)
mu('muscle-ups',hbar,.27,(-1,0,0))
def rings(top=2.95,drop=1.):
    """Two gymnastic rings on straps."""
    def h(k,at):
        o=[]
        for q in 'lr':
            c,a=at('fist_'+q);u=A_([0.,1,0]);a=a-u*(a@u);a=a/max(np.linalg.norm(a),1e-6);m=c+u*.105*drop;P_=[m+.105*(cos(t)*u+sin(t)*a) for t in np.linspace(0,2*pi,15)];o+=[('rod',pt(p),pt(z),.013,'steel') for p,z in zip(P_,P_[1:])];o.append(strap(m+u*.105,(c[0],max(top,c[1]+.6),c[2]),.010))
        return o
    return h
mu('ring-muscle-up',rings(),.27,(-1,0,0))
for n_ in('muscle-ups','ring-muscle-up'):X.E['repdb-'+n_]['near']=60
X.E['repdb-muscle-ups']['hang']=(BARY,.10)
P('ring-dead-hang',merge(HNG,dict(y=1.08,b=dict(fist=(.22,BARY,.08),N=(-.5,0,.9)))),gear=rings(),view=30,**air,room=1.15)
SUPP=dict(y=1.30,z=0,up=(0,1,.05),look=(0,1,.1),b=dict(fist=(.25,1.235,.03),A=(.10,-1,-.05),N=(0,0,1),T=(.04,-1,.06),S=(0,-1,.02),F=(.05,-.8,.6)))
P('ring-support-hold',SUPP,gear=rings(2.6),view=36,**air)
P('ring-dips',SUPP,dict(y=1.04,z=-.13,up=(0,.90,.43),b=dict(A=(.38,.30,-.87),T=(.04,-.92,.4),S=(0,-.85,-.5))),gear=rings(2.6),view=52,**air)
P('ring-l-sit',merge(SUPP,dict(b=dict(LEGF(.02)))),gear=rings(2.6),view=52,**air)
BARS=lambda k,at:[q for s in(1,-1) for q in[('rod',(s*.27,.15,-.13),(s*.27,.15,.19),.016,'grip')]+[('rod',(s*.27,.15,z),(s*.27,.02,z),.013,'frame') for z in(-.10,.16)]+[('box',(s*.27,.012,z),(.20,.024,.05),'frame') for z in(-.10,.16)]]      # low handles on the floor
P('l-sit',dict(firm=True,y=.275,z=-.03,up=(0,.99,.16),look=(0,1,.1),b=dict(LEGF(.04),fist=(.27,.168,.03),A=(.20,-1,-.10),B=(.02,-1,.06),H=(0,-1,.1),N=(-1,0,0),back=.0,lift=-.30)),gear=BARS,flat=False,floor=None,view=62)
def leaning(a,back=True):
    """A straight body on its heels (back) or its toes, a radians away from upright; the feet stay at z = 0."""
    s_=-1 if back else 1;return dict(z=s_*.90*sin(a),up=(0,cos(a),s_*sin(a)),look=(0,cos(a),s_*sin(a)),b=dict(T=(.07,-cos(a),-s_*sin(a)),S=(.0,-cos(a),-s_*sin(a)),F=(.08,.25,.97) if back else (0,-.36*cos(a)-.92*sin(a),.92*cos(a)-.36*sin(a))))
def trx(z,y=2.35,feet=False,apart=0.):
    """Suspension straps that hang from the point (0,y,z); handles in the hands or loops around the feet."""
    def h(k,at):
        o=[('rod',(-.3-apart,y+.02,z),(.3+apart,y+.02,z),.022,'frame')]
        for q in 'lr':
            X_=apart*(1 if q=='l' else -1)
            if feet:c=at(q+'_foot');o+=[strap(c+A_([0,-.055,.0]),(0,y,z),.009),('rod',pt(c+A_([-.05,-.055,0])),pt(c+A_([.05,-.055,0])),.013,'steel')]
            else:c,a=at('fist_'+q);o+=[('rod',pt(c-a*.075),pt(c+a*.075),.016,'plate'),strap(c-a*.07,(X_,y,z),.007),strap(c+a*.07,(X_,y,z),.007)]
        return o
    return h
SG=dict(flat=False)
def rowing(id,a,g,N=(0,1,0),**k):P(id,merge(leaning(a),dict(b=dict(A=(.10,.62,.78),B=(-.05,.62,.78),N=N,back=.1))),merge(leaning(a-.10),dict(b=dict(A=(.45,-.85,-.22),B=(-.12,.62,.78),back=-.25))),gear=g,view=62,**SG,**k)
rowing('trx-row',.95,trx(.15));rowing('ring-row',.95,rings())
def inverted(id,g,x,N,A=(.60,-.62,-.50),h=.93,y=.375):
    A0,A1=leaning(1.25),leaning(.95);P(id,merge(A0,dict(y=y,b=dict(fist=(x,h,-.94),A=(.10,.72,.70),N=N,back=.1))),merge(A1,dict(y=.66,z=-.70,b=dict(A=A,back=-.25))),gear=g,view=60,floor=None,**SG)
inverted('rings-inverted-row',rings(2.2),.28,(-.6,0,.8),(.60,-.62,-.50),.85,.33);X.E['repdb-rings-inverted-row'].update(floor=0.,near=110)
inverted('inverted-row',lambda k,at:[bar((0,*at('fist_l')[0][1:]),.62,.016)]+[('box',(s_*.64,.62,at('fist_l')[0][2]),(.07,1.24,.07),'frame') for s_ in(1,-1)]+[('box',(s_*.64,.03,at('fist_l')[0][2]),(.07,.06,.8),'frame') for s_ in(1,-1)],.36,(-1,0,0))
def pulling(id,g,A,B,N,a0=.70,a1=.52,**k):P(id,merge(leaning(a0),dict(b=dict(A=(.10,.40,.91),B=(-.05,.40,.91),N=N,back=.1))),merge(leaning(a1),dict(b=dict(A=A,B=B,back=-.2))),gear=g,view=50,**SG,**k)
pulling('trx-face-pull',trx(.45),(.93,.10,-.10),(-.10,.72,.70),(-1,.3,0));pulling('ring-face-pull',rings(),(.93,.10,-.10),(-.10,.72,.70),(-1,.3,0),room=1.08)
pulling('trx-y-fly',trx(.45),(.62,.78,.05),(.45,.89,.05),(-1,.3,0),.62,.45)
P('trx-bicep-curl',merge(leaning(.75),dict(b=dict(A=(.02,.42,.9),B=(.0,.45,.9),N=(1,0,0)))),merge(leaning(.52),dict(b=dict(A=(.05,.42,.9),B=(-.12,.55,-.83)))),gear=trx(.45),view=62,**SG)
P('trx-tricep-extension',merge(leaning(.42,False),dict(b=dict(A=(.02,-.10,1),B=(.0,-.12,1),N=(-1,0,0)))),merge(leaning(.72,False),dict(b=dict(A=(.05,.25,.97),B=(-.05,.72,-.69)))),gear=trx(-.1,apart=.34),view=62,**SG)
P('trx-chest-press',merge(leaning(.62,False),dict(b=dict(A=(.10,-.55,.83),B=(-.05,-.55,.83),N=(-1,0,0)))),merge(leaning(.92,False),dict(b=dict(A=(.86,-.38,-.33),B=(-.12,-.42,.9)))),gear=trx(-.25,apart=.42),view=52,**SG)
P('trx-squat',merge(STAND,dict(z=-.05,b=dict(F=(.2,-.36,.92),A=(.10,-.25,.95),B=(-.05,.15,1),N=(0,1,0)))),dict(z=-.42,up=(0,.86,.50),look=(0,1,.1),b=dict(T=(.25,.02,1),S=(.0,-.97,-.24),A=(.05,.28,.96),B=(-.05,.45,.9))),gear=trx(.75),view=56,**SG)
P('trx-pistol-squat',merge(STAND,dict(z=-.05,x=.03,l=dict(T=(-.02,-1,0)),r=dict(T=(.05,-.88,.46),S=(0,-.88,.46),F=(0,.2,1)),b=dict(F=(.12,-.36,.92),A=(.10,-.25,.95),B=(-.05,.15,1),N=(0,1,0)))),dict(z=-.38,up=(0,.84,.54),look=(0,1,.1),l=dict(T=(.08,.18,.98),S=(.0,-.90,-.42)),r=dict(T=(.05,.18,1),S=(0,.12,1),F=(0,.93,.36)),b=dict(A=(.05,.28,.96),B=(-.05,.5,.86))),gear=trx(.75),view=56,**SG)
def trx_foot(k,at):c=at('r_foot');return [strap(c+A_([0,-.05,0]),(-.10,2.35,-.62),.009),('rod',pt(c+A_([-.05,-.055,0])),pt(c+A_([.05,-.055,0])),.013,'steel'),('rod',(-.35,2.37,-.62),(.15,2.37,-.62),.022,'frame')]
P('trx-lunge',merge(STAND,dict(l=dict(T=(-.0,-1,0)),r=dict(T=(.05,-.98,-.18),S=(0,-.18,-.98),F=(0,-.7,-.7)),b=dict(ON_HIPS))),dict(z=-.14,up=(0,.95,.30),l=dict(T=(.04,-.38,.92),S=(.0,-.98,-.18)),r=dict(T=(.05,-.93,-.36),S=(0,.12,-.99))),gear=trx_foot,view=62)
P('trx-hamstring-curl',dict(y=.24,z=0,up=(0,-.20,-.98),look=(0,.1,-1),b=dict(foot=(.09,.36,.80),F=(0,.9,.35),**SIDEA)),dict(y=.42,z=-.04,up=(0,-.52,-.85),b=dict(foot=(.09,.36,.34),T=(.06,.75,.66))),gear=trx(.40,2.0,True),view=66,floor=None)
P('trx-plank',dict(y=.42,z=.05,up=(0,.34,.94),look=(0,.2,1),b=dict(foot=(.09,.36,-.77),F=(0,-.80,-.55),T=(.04,-.05,-1),S=(0,-.05,-1),wrist=(.20,.075,.52),A=(.05,-1,0),**PALM)),gear=trx(-.77,2.0,True),view=62,floor=None)
P('trx-side-plank',merge(SPL,dict(up=(-.99,.05,0),line=(.05,1,0),look=(-1,.08,0),l=dict(T=(1,-.03,.08),S=(1,-.03,.08),F=(.5,-.1,.85),A=(.05,1,.03),B=(0,1,.03)),r=dict(T=w(1,-.0,-.08),S=w(1,-.0,-.08),F=w(.5,-.1,.85)))),gear=lambda k,at:[strap(at(q+'_foot')+A_([0,-.055,0]),(.83,2.0,0),.009) for q in 'lr']+[('rod',(.53,2.02,0),(1.13,2.02,0),.022,'frame')],view=14)
P('ring-push-up',dict(y=.44,z=.08,up=(0,.42,.90),look=(0,.3,.95),b=dict(ball=(.09,.055,-.76),F=(0,-.93,.36),T=(0,-.35,-.94),S=(0,-.35,-.94),fist=(.24,.13,.52),A=(.15,-1,.0),N=(-.7,0,.7))),dict(y=.22,z=.05,up=(0,.16,.99),b=dict(T=(.02,-.08,-1),S=(0,-.05,-1),A=(.70,.35,-.62),fist=(.27,.13,.50))),gear=rings(1.7),view=48,floor=None,flat=False)
P('ring-plank',dict(y=.44,z=.08,up=(0,.42,.90),look=(0,.3,.95),b=dict(ball=(.09,.055,-.76),F=(0,-.93,.36),T=(0,-.35,-.94),S=(0,-.35,-.94),fist=(.22,.13,.52),A=(.1,-1,.0),N=(-.7,0,.7))),gear=rings(1.7),view=52,floor=None,flat=False)
part('g')
# ---- barbell and kettlebell lifts from the floor to overhead
def at_shoulder(y,z,u,dx,dy,dz):
    """Place of a hand seen from the shoulders, for hips at (y,z) and a spine along u."""
    n=(u[1]**2+u[2]**2)**.5;return(dx,y+.505*u[1]/n+dy,z+.505*u[2]/n+dz)
FT=dict(foot=(.13,.08,0),F=(.25,-.36,.92))
TIP=dict(foot=(.13,.135,.0),F=(.15,-.80,.58))                            # on the toes at the end of the pull
OVH=dict(N=(-1,0,0),lift=.35)
def bent(y,z,u,h,x=.26,**k):return dict(y=y,z=z,up=(0,*u[1:]),look=(0,1,.35),b=dict(FT,fist=(x,*h),N=(-1,0,0),lift=0.,**k))
def racked(y,z,u=(0,1,.04),x=.24):return dict(y=y,z=z,up=u,look=(0,1,.05),b=dict(FT,fist=at_shoulder(y,z,u,x,.03,.155),A=(.25,-.72,.68),N=(-1,0,0),lift=.05))
def over(y,z,u=(0,1,.04),x=.25,**k):return dict(y=y,z=z,up=u,look=(0,1,.10),b=dict(FT,fist=at_shoulder(y,z,u,x,.60 if x<.35 else .54,-.01),A=(.15,1,.05) if x<.35 else (.5,.86,0),**{**OVH,**k}))
FLOORB=lambda x=.26:bent(.495 if x<.35 else .478,-.30,(0,.72,.69),(.235,.09),x)
KNEEB=lambda x=.26:bent(.70,-.29,(0,.66,.75),(.55,.09),x)
HANGB=lambda x=.26:bent(.80,-.20,(0,.80,.60),(.72,.10),x)
def EXT(x=.26,h=.95):return dict(y=.955,z=.02,up=(0,1,-.10),look=(0,1,0),b=dict(TIP,fist=(x,h,.17),A=(.5,-.8,.0),N=(-1,0,0),lift=.35))
def PULLED(x=.26,h=1.24):return dict(y=.84,z=-.03,up=(0,1,.04),look=(0,1,0),b=dict(FT,fist=(x,h,.16),A=(.90,.10,-.1),N=(-1,0,0),lift=.35))
def flow(id,seq,gear=bb,view=55,work=2.2,back=2.6,**k):
    """seq = [(k, whole position), …]"""
    P(id,dict(seq[0][1],firm=True),seq[-1][1],via=[(t,p) for t,p in seq[1:-1]],gear=gear,view=view,work=work,back=back,hold=k.pop('hold',.6),flat=False,**k)
CATCH=racked(.45,-.20,(0,.97,.24));CATCHP=racked(.74,-.12,(0,.99,.14));RACK=racked(.90,0)
flow('clean',[(0,FLOORB()),(.26,KNEEB()),(.42,EXT()),(.52,PULLED()),(.64,CATCH),(.70,CATCH),(1,RACK)],work=2.8,back=2.6,touch=6)
flow('hang-clean',[(0,HANGB()),(.24,EXT()),(.36,PULLED()),(.50,CATCH),(.58,CATCH),(1,RACK)],work=2.4)
flow('hang-power-clean',[(0,HANGB()),(.32,EXT()),(.50,PULLED()),(.68,CATCHP),(1,RACK)],work=1.8)
W=.42;OHS=over(.44,-.17,(0,.96,.28),W);OHT=over(.90,0,x=W)
flow('snatch',[(0,FLOORB(W)),(.26,KNEEB(W)),(.42,EXT(W,1.02)),(.52,PULLED(W,1.34)),(.65,OHS),(.71,OHS),(1,OHT)],work=2.8,near=36)
flow('hang-snatch',[(0,HANGB(W)),(.24,EXT(W,1.02)),(.36,PULLED(W,1.34)),(.52,OHS),(.60,OHS),(1,OHT)],work=2.4)
flow('muscle-snatch',[(0,FLOORB(W)),(.32,KNEEB(W)),(.55,EXT(W,1.04)),(.74,dict(y=.90,z=0,up=UPR,look=(0,1,0),b=dict(FT,fist=(W,1.46,.16),A=(.95,.25,.05),N=(-1,0,0),lift=.35))),(1,OHT)],work=2.2,near=36)
DIP=racked(.80,-.05,(0,1,.0))
flow('push-jerk',[(0,RACK),(.26,DIP),(.46,racked(.94,0)),(.62,over(.80,-.06)),(.70,over(.80,-.06)),(1,over(.90,0))],work=1.8,back=1.8,touch=6)
def split(p):return merge(p,dict(l=dict(foot=(.10,.08,.36),F=(.05,-.36,.93)),r=dict(foot=(.12,.155,-.48),F=(.05,-.86,.5))))
SPLT=split(over(.70,-.06))
flow('split-jerk',[(0,RACK),(.24,DIP),(.42,racked(.94,0)),(.58,SPLT),(.68,SPLT),(1,over(.90,0))],work=2.2,back=1.8,view=62)
flow('clean-and-jerk',[(0,FLOORB()),(.14,KNEEB()),(.22,EXT()),(.28,PULLED()),(.35,CATCH),(.38,CATCH),(.54,RACK),(.60,RACK),(.68,DIP),(.76,racked(.94,0)),(.83,SPLT),(.87,SPLT),(1,over(.90,0))],work=5.,back=3.)
flow('thruster',[(0,CATCH),(.55,RACK),(1,over(.90,0))],work=1.5,back=1.7,touch=6,near=36)
def kbell(q,k,at,swing=False):
    """A kettlebell that hangs from the hand and lies against the outside of the forearm when the hand is up."""
    c=at('fist_'+q)[0];f=c-at(q+'_lowarm');f=f/np.linalg.norm(f);o=A_([1. if q=='l' else -1.,0,0]);t=min(1,max(0,(f[1]+.25)/.55));t=t*t*(3-2*t);d=(1-t)*(f*.75+A_([0,-.25,0]))+t*(o*.72-f*.50+A_([0,0,-.30]));return kettlebell(at,False,q,down=tuple(d))
kb2=lambda k,at:kbell('l',k,at)+kbell('r',k,at)
kbl=lambda k,at:kbell('l',k,at)
KN_=dict(N=(-.75,0,-.65))
def kback(y=.74,z=-.27,x=.10,h=(.50,-.12)):return dict(y=y,z=z,up=(0,.52,.86),look=(0,.85,.5),b=dict(foot=(.27,.08,0),F=(.40,-.36,.84),fist=(x,*h),lift=0.,N=(-1,0,.2)))
KPASS=lambda x=.09:merge(kext(x,.66,.16),dict(y=.80,z=-.16,up=(0,.72,.69)))      # the bells come forward between the legs
KFLOOR=lambda x=.12:dict(y=.55,z=-.28,up=(0,.66,.75),look=(0,.85,.5),b=dict(foot=(.27,.08,0),F=(.40,-.36,.84),fist=(x,.27,.02),lift=0.,N=(-.4,0,.9)))
def kext(x=.19,h=1.0,z=.27):return dict(y=.895,z=.01,up=(0,1,-.06),look=(0,1,0),b=dict(foot=(.27,.08,0),F=(.40,-.36,.84),fist=(x,h,z),A=(.30,-.95,.0),lift=.15,N=(-.8,0,.6)))
def krack(y=.89,z=0,u=(0,1,-.02),x=.13):return dict(y=y,z=z,up=u,look=(0,1,.05),b=dict(foot=(.27,.08,0),F=(.40,-.36,.84),fist=at_shoulder(y,z,u,x,-.03,.115),A=(.12,-1,.30),lift=0.,**KN_))
def kover(y=.89,z=0,u=(0,1,.03),x=.20):return dict(y=y,z=z,up=u,look=(0,1,.1),b=dict(foot=(.27,.08,0),F=(.40,-.36,.84),fist=at_shoulder(y,z,u,x,.60,-.01),A=(.1,1,.05),lift=.35,N=(-1,0,-.2)))
khigh=lambda x=.18:merge(kext(x+.07,1.26,.27),dict(b=dict(A=(.75,-.3,.1))))
flow('double-kettlebell-clean',[(0,kback()),(.45,kext()),(.72,khigh(.16)),(1,krack())],kb2,view=48,work=1.3,back=1.5,touch=25)
flow('kettlebell-swing-clean',[(0,kback()),(.45,kext()),(.72,khigh(.16)),(1,krack())],kb2,view=48,work=1.3,back=1.5,touch=25)
flow('double-kettlebell-dead-clean',[(0,KFLOOR()),(.22,merge(KPASS(.11),dict(y=.70,z=-.22,b=dict(fist=(.11,.50,.20))))),(.50,kext(.17)),(.74,khigh(.16)),(1,krack())],kb2,view=48,work=1.4,back=1.6)
flow('double-kettlebell-clean-and-press',[(0,kback()),(.09,KPASS()),(.24,kext()),(.38,khigh(.16)),(.52,krack()),(.60,krack()),(1,kover())],kb2,view=44,work=2.6,back=2.4)
flow('double-kettlebell-swing-snatch',[(0,kback()),(.14,KPASS()),(.36,kext(.17)),(.60,khigh(.22)),(1,kover(x=.22))],kb2,view=44,work=1.5,back=1.7)
KDIP=krack(.79,-.05,(0,1,.0))
flow('double-kettlebell-jerk',[(0,krack()),(.26,KDIP),(.46,krack(.93)),(.62,kover(.80,-.05)),(.70,kover(.80,-.05)),(1,kover())],kb2,view=44,work=1.8,back=1.8,near=80)
def ksplit(p):return merge(p,dict(l=dict(foot=(.11,.08,.36),F=(.05,-.36,.93)),r=dict(foot=(.13,.155,-.48),F=(.05,-.86,.5))))
KSP=ksplit(kover(.70,-.06))
flow('double-kettlebell-split-jerk',[(0,krack()),(.24,KDIP),(.42,krack(.93)),(.58,KSP),(.68,KSP),(1,kover())],kb2,view=58,work=2.2,back=1.8)
flow('double-kettlebell-dead-split-snatch',[(0,KFLOOR()),(.34,kext(.17)),(.50,khigh(.22)),(.66,KSP),(.74,KSP),(1,kover(x=.22))],kb2,view=55,work=2.2,back=2.,touch=30)
DN=dict(N=(0,0,1))
DBF=merge(KFLOOR(.24),dict(y=.50,b=dict(fist=(.31,.16,.05),foot=(.14,.08,0),**DN)));DBE=merge(kext(.30,.96,.10),dict(b=dict(foot=(.14,.08,0),N=(-.3,0,1))));DBR=merge(krack(),dict(b=dict(foot=(.14,.08,0),fist=at_shoulder(.89,0,(0,1,0),.25,.02,.12),A=(.35,-.7,.7),N=(-.8,0,.6))));DBO=merge(kover(x=.24),dict(b=dict(foot=(.14,.08,0),N=(-1,0,0))))
flow('dumbbell-clean-and-press',[(0,DBF),(.09,merge(DBF,dict(y=.62,z=-.17,b=dict(T=(.45,.05,.9),fist=(.42,.48,.12),N=(-1,0,0),A=(.45,-1,.1))))),(.18,merge(DBF,dict(y=.75,z=-.10,up=(0,.86,.5),b=dict(fist=(.38,.64,.07),N=(-1,0,0),A=(.45,-1,.1))))),(.30,DBE),(.44,merge(DBE,dict(b=dict(fist=(.27,1.22,.18),A=(.8,-.2,.1))))),(.58,DBR),(.64,DBR),(1,DBO)],db,view=40,work=2.6,back=2.4,near=70,touch=45)
CURL0=merge(STAND,dict(b=dict(A=(.24,-1,.02),B=(.16,-1,.12),N=(.2,.0,1))))
flow('dumbbell-curl-and-press',[(0,CURL0),(.42,merge(STAND,dict(b=dict(A=(.12,-1,.15),B=(.05,.92,.45),N=(1,0,0))))),(.55,merge(STAND,dict(b=dict(A=(.75,-.55,.40),B=(.0,1,.05),N=(-.6,0,.8))))),(1,merge(STAND,dict(b=dict(A=(.22,1,.05),B=(-.15,1,.0),N=(-1,0,0),lift=.35))))],db,view=26,work=2.6,back=2.4)
one_dumb=lambda k,at:X.held(at);HIPR=dict(r=dict(ON_HIPS,fist=None))
def left_only(p,rest):
    """Only the left hand works; the right arm gets its own instructions."""
    p=sides(p);p['r']={**{n:v for n,v in p['r'].items() if n in('foot','F','T','S','ball','knee')},**rest};return p
FREE=dict(A=(.35,-1,.12),B=(.18,-1,.35));SNF=merge(KFLOOR(.02),dict(y=.50,b=dict(foot=(.27,.08,0),fist=(.03,.16,.12),N=(-1,0,0))))
flow('dumbbell-snatch',[(0,left_only(SNF,FREE)),(.15,left_only(merge(KPASS(.05),dict(y=.68,z=-.22,b=dict(fist=(.05,.52,.22),N=(-1,0,0)))),FREE)),(.34,left_only(merge(kext(.14,1.0,.26),dict(b=dict(N=(-1,0,0)))),FREE)),(.55,left_only(merge(khigh(.18),dict(b=dict(N=(-1,0,0)))),FREE)),(1,left_only(kover(x=.20),FREE))],one_dumb,view=40,work=1.5,back=1.9)
# ---- dumbbells, plates and single kettlebells
like('kettlebell-farmers-walk','farmer',kbs,touch=10)
def aloft(s,a=0.):s.upperarm(.22,.97,.08,w=10);s.forearm(.02,1,.02+a,w=14);s.thumb(-1,0,0)
def carry_up(both_):
    def h(g,k):
        t=X.walk(g,k);aloft(g)
        if both_:aloft(g.r)
        else:a=.30*np.cos(pi*t);g.r.upperarm(.22,-1,-a);g.r.forearm(.12,-1,.25-a)
    return h
UPL=lambda k:{'l_clavicle_ry':.35};UPB=lambda k:{'l_clavicle_ry':.35,'r_clavicle_ry':.35}
CM=lambda id:dict(main=trained('double-db-overhead-carry')[0],help=['abs','triceps','upper_traps'])
like('db-overhead-carry','carry',one_dumb,carry_up(False),ref=UPL,**CM(0));like('kettlebell-overhead-carry','carry',kbl,carry_up(False),ref=UPL,**CM(0))
like('double-db-overhead-carry','farmer',db,carry_up(True),ref=UPB,view=30,**CM(0));like('double-kettlebell-overhead-carry','farmer',kb2,carry_up(True),ref=UPB,view=30,**CM(0))
def bag(k,at):
    a,b=at('l_wrist'),at('r_wrist');c=(at('l_uparm')+at('r_uparm'))/2+A_([0,-.13,.30]);return [('rod',pt(c,(0,-.27,0)),pt(c,(0,.27,0)),.125,'pad'),('rod',pt(c,(0,-.29,0)),pt(c,(0,.29,0)),.10,'pad')]
def hug(g,k):
    X.walk(g,k)
    for s,h in((g,.0),(g.r,-.10)):s.upperarm(.34,-.80,.62,w=10);s.forearm(-.55,.05+h,.72,w=10);s.thumb(0,1,0)
like('sandbag-carry','farmer',bag,hug,main=['quads','glutes'],help=['biceps','erectors','abs'],view=48)
BENT=dict(z=-.24,up=(0,.42,.91),look=(0,.75,.66),b=dict(T=(.08,-.92,.40),S=(.02,-.98,-.20),F=(.2,-.36,.92)))
LOWA=dict(A=(.08,-1,.02),B=(-.05,-1,.05),N=(0,0,1),back=.15)
P('dumbbell-reverse-fly',merge(BENT,dict(b=LOWA)),dict(b=dict(A=(1,.10,-.05),B=(.98,.05,.2),N=(0,-.2,1),back=-.2)),gear=db,view=30,flat=False,hold=.4,room=1.08)
P('rear-delt-fly',merge(BENT,dict(up=(0,.52,.85),b=LOWA)),dict(b=dict(A=(.94,.12,-.25),B=(.95,.06,.05),N=(0,-.2,1),back=-.2)),gear=db,view=38,flat=False,hold=.4,main=['rear_delts','mid_traps'],help=['rotator_cuff'],room=1.13)
P('dumbbell-face-pull',merge(BENT,dict(b=dict(LOWA,N=(-1,0,0)))),dict(b=dict(A=(.96,.20,.02),B=(-.10,.10,.98),N=(-1,.2,0),back=-.2)),gear=db,view=36,flat=False,hold=.4)
def on_bench(h):
    """High bench for a figure that lies on its front, from the chin to the shins. Its legs stand at both ends, so that a bar has room under it."""
    T=machines.T;o=[('box',(0,h-.030,-.13),(.27,.06,1.80),'pad'),T((0,h-.071,.74),(0,h-.071,-1.00),w=.12,h=.022)]
    for z in(.72,-.94):o+=[T((0,.05,z),(0,h-.07,z),w=.08,h=.08)]+machines.cross(z,.30)
    return o+[T((0,.045,.72),(0,.045,-.94),w=.07,h=.06)]
BP=dict(up=(0,.03,1),look=(0,.45,.9),b=dict(T=(.02,-.05,-1),S=(-.01,-.05,-1),F=(0,-.45,-.90),A=(.20,-1,.0),B=(.0,-1,.0),N=(-1,0,0),back=.12))
PB=dict(floor=(.72,('spine',)),flat=False,view=52,hold=.4)
P('bench-pull',BP,dict(b=dict(A=(.72,.22,-.60),B=(.0,-1,.02),back=-.2)),gear=lambda k,at:bb(k,at)+on_bench(.72),**PB)
P('dumbbell-bench-pull',merge(BP,dict(b=dict(N=(-.4,0,.9)))),dict(b=dict(A=(.55,.42,-.72),B=(.0,-1,.02),back=-.2)),gear=lambda k,at:db(k,at)+on_bench(.72),**PB)
CH=lambda d,dy=-.13,x=.03,**k:dict(A=(.75,-.70,.25) if d<.3 else (.45,-.50,.74),fist=(x,1.405+dy,d),N=(0,1,0),H=(-.15,0,1),B=None,**k)
def squeeze(id,g,x):P(id,merge(STAND,dict(b=CH(.24,x=x))),dict(b=CH(.49,-.09,x=x)),gear=g,view=32,hold=.4,near=40)
mid=lambda at:(at('fist_l')[0]+at('fist_r')[0])/2
squeeze('svend-press',lambda k,at:[('rod',pt(mid(at),(s_*.004,0,.04)),pt(mid(at),(s_*.028,0,.04)),.11,'plate') for s_ in(1,-1)],.045)
squeeze('db-svend-press',lambda k,at:one_db(mid(at)+A_([0,0,.04]),(0,1,0),.05,.075),.06);squeeze('single-db-svend-press',lambda k,at:one_db(mid(at)+A_([0,0,.04]),(0,1,0),.05,.075),.05)
squeeze('kettlebell-svend-press',lambda k,at:kettlebell(at,down=(0,-1,.1)),.065)
def lying_bench(at):return flat_bench(at('under'),.10,-.86)
PO=lambda x,N:(dict(b=dict(fist=(x,1.13,-.50),A=(.05,1,.1),N=N,lift=.0)),dict(b=dict(fist=(x,.62,-1.02),A=(.10,.35,-.93),lift=.4)))
LYB=dict(y=.52,z=0,up=(0,.02,-1),look=(0,.12,-1),b=dict(foot=(.24,.08,.36),F=(.3,-.36,.88),T=(.25,-.05,.97)))
def pullover(id,g,x,N,y0=1.13,**k):a,b=PO(x,N);P(id,merge(LYB,b),merge(a,dict(b=dict(fist=(x,y0,-.50)))),gear=lambda k,at:g(k,at)+lying_bench(at),view=62,flat=k.pop('flat',False),work=1.4,back=1.8,**k)
pullover('plate-pullover',lambda k,at:[('rod',pt(mid(at),tuple(-n_(at)*.014)),pt(mid(at),tuple(n_(at)*.014)),.17,'plate')],.15,(0,1,0))
def n_(at):f=(at('fist_l')[0]-at('l_uparm'))*A_([0,1,1]);f=f/np.linalg.norm(f);return A_([0,-f[2],f[1]])
BA=lambda x:(dict(b=dict(fist=(x,.93,-.36),A=(.45,.30,.55),N=(-1,0,0))),dict(b=dict(fist=(x,.50,-.98),A=(.18,.62,-.75),lift=.3)))
def bentarm(id,g,x):a,b=BA(x);P(id,merge(LYB,b),a,via=[(.5,dict(b=dict(fist=(x,.83,-.78),A=(.35,.62,.1),lift=.15)))],gear=lambda k,at:g(k,at)+lying_bench(at),view=62,flat=False,work=1.4,back=1.8)
bentarm('bent-arm-barbell-pullover',small,.24);bentarm('bent-arm-ez-bar-pullover',ezbig,.17)
P('floor-kettlebell-pullover',merge(CRL,dict(b=dict(A=(.05,.42,-.92),B=(-.12,.30,-.95),N=(-1,0,0),lift=.35))),dict(b=dict(A=(.05,1,.05),B=(-.12,1,.0),lift=0.)),gear=lambda k,at:kettlebell(at,down=tuple((mid(at)-(at('l_uparm')+at('r_uparm'))/2))),view=64,flat=False,work=1.4,back=1.8)
def pinched(k,at):c=at('fist_l')[0]+A_([0,-.12,0]);return [('rod',pt(c,(-.028,0,0)),pt(c,(-.004,0,0)),.17,'plate'),('rod',pt(c,(.004,0,0)),pt(c,(.028,0,0)),.17,'plate')]
P('plate-pinch',merge(STAND,dict(l=dict(A=(.18,-1,.0),B=(.12,-1,.02),H=(0,-1,.02),N=(-.3,0,1)))),gear=pinched,view=36,main=['forearm_flexors'],help=['upper_traps'])
P('jefferson-curl',merge(STAND,dict(b=dict(A=(-.04,-.94,.36),B=(-.20,-.94,.30),N=(-1,0,0)))),dict(z=-.14,up=(0,-.42,.91),bend=1.15,look=(0,-1,-.2),b=dict(T=(.10,-.98,.16),A=(-.10,-1,.05),B=(-.16,-1,.08))),gear=lambda k,at:kettlebell(at),view=80,flat=False,work=2.4,back=2.2)
SUM=dict(b=dict(foot=(.36,.08,0),F=(.60,-.36,.70)))
P('kettlebell-sumo-high-pull',merge(SUM,dict(y=.56,z=-.20,up=(0,.80,.6),look=(0,1,.3),b=dict(fist=(.05,.34,.06),N=(-1,0,0)))),dict(y=.83,z=.0,up=UPR,b=dict(fist=(.055,1.20,.29),A=(.95,-.05,.15),lift=.3)),near=60,touch=25,via=[(.55,dict(y=.81,z=-.01,up=UPR,b=dict(fist=(.055,.82,.36))))],gear=lambda k,at:kettlebell(at,down=(0,-1,.45*k*k)),view=28,flat=False,work=1.2,back=1.5)
def halo(p):a=2*pi*p;h=(1-cos(a))/2;return A_([-.20*sin(a),1.40+.39*min(1,h*3)-.14*max(0,2*h-1),.075+.28*cos(a)])
def halo_hand(p,s):c=halo(p);a=2*pi*p;return tuple((c+s*.065*A_([cos(a),0,sin(a)]))*A_([1 if s>0 else -1,1,1]))
def halo_arm(p):h=(1-cos(2*pi*p))/2;t=min(1,h*3);return(.20+.30*t,-.75+1.05*t+.55*h,.60+.05*t-.60*h)
P('kettlebell-halo',merge(STAND,dict(firm=True,x=0.,up=(0,1,0))),loop=[(j/12,dict(l=dict(fist=halo_hand(j/12,1),A=halo_arm(j/12),B=None),r=dict(fist=halo_hand(j/12,-1),A=halo_arm(j/12),B=None))) for j in range(12)],even=True,gear=lambda k,at:kettlebell(at,down=(0,1,0)),cycle=3.6,poses=91,view=22,flat=False,near=90,touch=85)
part('h')
# ---- steps, single legs with weights
def stepbox(h=.40,z=.40):return [('box',(0,h-.03,z),(.62,.06,.40),'pad')]+[('box',(q*.26,(h-.06)/2,z+t*.14),(.05,h-.06,.05),'frame') for q in(1,-1) for t in(1,-1)]
def stepup(id,g,arms,h=.40,knee=True,both_feet=False,view=60,box=None,**k):
    a=dict(y=.84,z=.06,firm=True,up=(0,.96,.28),l=dict(foot=(.10,.08+h,.38),F=(.05,-.36,.93)),r=dict(foot=(.10,.10,-.10),F=(.05,-.50,.86)),b=arms)
    m=dict(y=.98,z=.24,up=(0,.92,.38),r=dict(foot=(.10,.24,-.06),F=(.05,-.85,.5)))
    e=dict(y=.895+h,z=.38,up=UPR,r=dict(foot=(.10,.08+h,.38),F=(.05,-.36,.93)) if both_feet else dict(foot=(.09,.47+h,.62) if knee else (.10,.40,.22),F=(0,-.36,.92),T=(.05,-.10,1) if knee else (.05,-.98,.15)))
    P(id,a,e,via=[(.45,m)]+([(.75,dict(y=.80+h,z=.33,up=(0,.98,.2),r=dict(foot=(.10,.18+h,.20),F=(.05,-.6,.8))))] if both_feet else []),gear=lambda k,at:g(k,at)+(box or stepbox)(h),view=view,work=1.4,back=1.5,floor=None,**k)
DBH=dict(A=(.16,-1,.02),B=(.10,-1,.10),N=(0,0,1))
stepup('step-ups',none,ON_HIPS,knee=True);stepup('step-up-to-balance',none,ON_HIPS)
stepup('db-step-up-to-balance',db,DBH,flat=False);stepup('kb-step-up-to-balance',kbs,dict(DBH,A=(.34,-1,.0),B=(.22,-1,.12)),flat=False,touch=12)
dome_=lambda top,z=.38:lambda *a:library.dome(None,top,z)
def domed(z,top=.20):return [('rod',(0,.0,z),(0,.035,z),.30,'frame')]+balls.dome(z,.285,.035,top)
stepup('balance-dome-step-up',none,DBH,h=.20,both_feet=True,box=lambda h:domed(.38,h))
P('balance-dome-single-leg-stand',merge(SSL,dict(b=OUTA)),gear=lambda k,at:domed(.05),floor=.20,view=35)
P('balance-dome-push-up',merge(PU,dict(y=.52,b=dict(wrist=(.24,.275,.50)))),dict(y=.345,z=.05,up=(0,.27,.96),b=dict(A=(.74,.25,-.62))),gear=lambda k,at:[('rod',(0,.215,.55),(0,.235,.55),.33,'frame')]+balls.dome(.55,.30,.215,0.),view=52,starts_up=True,touch=300,room=1.12)
P('balance-dome-plank',dict(y=.40,z=.05,up=(0,.16,.99),look=(0,.2,1),b=dict(ball=(.10,.055,-.80),F=(0,-.93,.36),elbow=(.17,.245,.52),A=(.05,-1,.05),B=(-.35,.0,1),H=(-.2,0,1),N=(0,1,.1))),gear=lambda k,at:domed(.60),view=62)
P('balance-dome-crunch',dict(y=.255,z=.13,up=(0,.10,-1),bend=-.35,look=(0,.10,-1),b=dict(foot=(.15,.08,.55),F=(.1,-.36,.92),T=(.10,.35,.94),**EARS)),dict(up=(0,.40,-.92),bend=.55,look=(0,.80,-.6)),gear=lambda k,at:domed(-.10),view=66)
def heart(k,at):c=mid(at);return one_db(c+A_([0,-.02,.05]),(0,1,0),.055,.085)
PCH=dict(A=(.40,-.95,.35),B=None,H=None,N=(-.2,.9,.2),lift=0.)
def pist(id,g,x):
    a=merge(PIS,dict(firm=True,b=dict(PCH,fist=at_shoulder(.89,0,(0,1,0),x,-.14,.22))));P(id,a,dict(y=.32,z=-.17,up=(0,.80,.60),look=(0,.95,.3),r=dict(T=(.02,.10,1),S=(0,.05,1),F=(0,.93,.36)),b=dict(fist=at_shoulder(.32,-.17,(0,.80,.60),x,-.03,.42),A=(.25,-.35,.9))),gear=g,view=56,flat=False)
pist('dumbbell-pistol-squat',heart,.05);pist('kettlebell-pistol-squat',lambda k,at:kettlebell(at),.06)
def sls(k,at):return box_seat(.44,-.36)
P('single-leg-box-squat',PIS,dict(y=.535,z=-.33,up=(0,.80,.60),look=(0,.9,.4),r=dict(T=(.02,-.08,1),S=(0,-.02,1),F=(0,.93,.36))),gear=sls,view=58)
P('db-somersault-squat',merge(STAND,dict(z=-.18,up=(0,.80,.6),look=(0,1,.3),b=dict(T=(.42,-.05,.90),S=(-.05,-.96,-.30),F=(.45,-.36,.82),A=(-.05,-1,.35),B=(-.28,-1,.10),N=(-.2,1,.2)))),dict(z=-.22,up=(0,-.12,.99),bend=.5,look=(0,-.6,.7),b=dict(T=(.12,-.97,.25),S=(.05,-.98,-.12),F=(.45,-.36,.82),A=(-.12,-1,-.05),B=(-.20,-1,-.05))),gear=lambda k,at:one_db(mid(at),(1,0,0),.055,.09),view=48,flat=False)
LNG=dict(firm=True,y=.52,z=0,up=(0,1,.10),l=dict(foot=(.09,.08,.38),F=(.05,-.36,.93)),r=dict(foot=(.10,.155,-.42),F=(.02,-.90,.43)))
STF=dict(firm=True,y=.89,z=0,up=UPR,l=dict(foot=(.10,.08,.0),F=(.1,-.36,.92)),r=dict(foot=(.10,.08,.0),F=(.1,-.36,.92)))
KR=lambda y,z,u:dict(fist=at_shoulder(y,z,u,.13,-.06,.165),A=(.22,-1,.20),N=(-.75,0,-.65))
KO=lambda y,z,u:dict(fist=at_shoulder(y,z,u,.20,.575,-.01),A=(.1,1,.05),lift=.35,N=(-1,0,-.2))
SIDEW=dict(A=(.60,-.80,.05),B=(.55,-.80,.2),N=(0,.1,1))
def lunge_press(id,fwd):
    m=merge(LNG,dict(z=0 if fwd else -.36));sh=0. if fwd else -.36;st=merge(STF,{});
    if not fwd:m['l']=dict(foot=(.09,.08,.0),F=(.05,-.36,.93));m['r']=dict(foot=(.10,.155,-.80),F=(.02,-.90,.43))
    P(id,merge(st,dict(l=KR(.89,0,(0,1,0)),r=SIDEW)),merge(m,dict(l=dict(KO(.52,sh,(0,1,.1)),B=(0,1,0)))),near=52,via=[(.55,merge(m,dict(l=KR(.52,sh,(0,1,.1)))))],gear=kbl,view=50,flat=False,work=2.4,back=2.4)
lunge_press('kettlebell-lunge-press',True);lunge_press('kettlebell-offset-reverse-lunge-and-press',False)
P('kettlebell-rotational-lunge',merge(STF,dict(b=dict(PCH,fist=at_shoulder(.89,0,(0,1,0),.06,-.16,.34),A=(.6,-.8,.45)))),merge(LNG,dict(sh=(.55,0,-.83),look=(.35,1,.2),l=dict(fist=(.36,.80,.20),A=(.6,-.7,-.1)),r=dict(fist=(-.27,.80,.28),A=(.05,-.7,.7)))),gear=lambda k,at:kettlebell(at),view=46,flat=False)
def windmill(id,g):P(id,merge(STAND,dict(l=dict(T=(.26,-1,0),S=(.24,-1,0),F=(.2,-.36,.92),A=(.1,1,0),B=(-.02,1,0),N=(-1,0,-.1),lift=.35),r=dict(T=(.26,-1,0),S=(.24,-1,0),F=(.55,-.36,.8),A=(.3,-1,.1),B=(.15,-1,.15)))),dict(up=(-.80,.55,.25),line=(.82,.50,.1),sh=(.30,.94,-.12),look=(-.4,.9,.3),x=.10,l=dict(A=(.04,1,0),B=(-.02,1,0)),r=dict(A=w(-.10,-1,.10),B=w(-.12,-1,.08),H=w(0,-1,.1),N=(0,.1,1))),gear=g,view=14,flat='l')
windmill('dumbbell-windmill',one_dumb);windmill('kettlebell-windmills',kbl)
TG=[(0,merge(FLOOR,dict(l=dict(T=(.12,.80,.60),S=(.02,-.86,.50),F=(.1,-.36,.92),A=(.02,1,.0),B=(0,1,0),N=(-1,0,0),lift=.42),r=dict(T=(.45,.0,.9),S=(.45,0,.9),A=(.75,-.05,.65),B=(.75,-.03,.65))))),
 (.22,dict(up=(-.25,.52,-.80),sh=(.72,.66,.2),look=(.1,1,-.2),r=dict(A=w(-.50,-.85,-.10),B=w(-.55,-.10,.80)))),
 (.38,dict(up=(-.22,.82,-.52),sh=(.70,.70,.1),r=dict(A=w(-.45,-.88,-.12),B=w(-.18,-1,-.10),H=w(-.5,-.2,-.8)))),
 (.47,dict(up=(-.36,.70,-.62),sh=(.66,.74,.1),l=dict(T=(.18,-.42,.89),S=(0,-1,-.05)),r=dict(T=w(.10,-.52,.84),S=w(.06,-.55,.83),F=w(.1,.3,.95),A=w(-.38,-.90,-.20),B=w(-.18,-1,-.10),H=w(-.5,-.2,-.8)))),
 (.51,dict(up=(-.46,.73,-.52),line=(.98,.10,.05),sh=(.64,.76,.08),l=dict(T=(.16,-.34,.92),S=(0,-1,-.05)),r=dict(T=w(.10,-.12,.98),S=w(.10,-.80,-.55),F=w(.1,-.3,.95),A=w(-.36,-.92,-.15),B=w(-.16,-1,-.08)))),
 (.55,dict(up=(-.52,.74,-.42),line=(.96,.22,.1),sh=(.62,.78,.05),l=dict(T=(.15,-.32,.93),S=(0,-1,-.05)),r=dict(T=w(.06,-.72,.62),S=w(.2,-.25,-.93),F=w(0,-.4,-.9),A=w(-.34,-.93,-.10),B=w(-.15,-1,-.05)))),
 (.62,dict(up=(-.55,.80,-.15),line=(.92,.35,.1),sh=(.62,.78,.0),l=dict(T=(.15,-.10,.98),S=(0,-1,-.05)),r=dict(T=w(.05,-1,-.10),S=w(.3,-.02,-.95),F=w(0,-.3,-1),A=w(-.30,-.95,0),B=w(-.12,-1,0)))),
 (.78,dict(up=(0,1,.03),line=(1,0,0),sh=(1,.17,0),look=(.1,1,0),l=dict(T=(.08,-.10,1),S=(0,-1,-.02)),r=dict(T=(.05,-1,-.10),S=(0,-.05,-1),F=(0,-.8,-.6),A=(.5,-.85,0),B=(.4,-.85,.3)))),
 (1,dict(up=(0,1,.0),sh=(1,.17,0),look=(0,1,0),l=dict(LEG_),r=dict(LEG_,A=(.4,-.9,0),B=(.3,-.9,.3))))]
for _,p in TG:p.setdefault('l',{})['lift']=.42
P('kettlebell-turkish-get-ups',TG[0][1],TG[-1][1],via=TG[1:-1],gear=kbl,view=30,tilt=.2,flat='r',work=6.,back=4.5,hold=.6)
SEATB=lambda y,z0=-.18,z1=.20:flat_bench(y,z0,z1)
def side_bench(y,z=0.,d=.30,w_=1.1):return [('box',(0,y-.035,z),(w_,.07,d),'pad')]+[('box',(q*(w_/2-.12),(y-.07)/2,z),(.07,y-.07,.07),'frame') for q in(1,-1)]+[('box',(q*(w_/2-.12),.02,z),(.07,.04,d+.1),'frame') for q in(1,-1)]
def on_toe(k,at):
    c=at('l_ball')+A_([0,.03,.0]);b=c+A_([0,-.16,.0]);return[('rod',pt(c,(-.05,0,0)),pt(c,(.05,0,0)),.014,'steel'),('rod',pt(c,(-.05,0,0)),pt(b,(-.04,.05,0)),.012,'steel'),('rod',pt(c,(.05,0,0)),pt(b,(.04,.05,0)),.012,'steel'),('rod',pt(b,(0,-.065,0)),pt(b,(0,.065,0)),.08,'plate')]
P('kettlebell-tibialis-raise',dict(y=.60,z=0,firm=True,up=UPR,l=dict(T=(.10,-.05,1),S=(.02,-.30,.95),F=(.0,-.10,1)),r=dict(T=(.12,-.10,.99),S=(0,-1,-.05),F=(.1,-.36,.92)),b=dict(A=(.35,-.93,-.05),B=(.05,-1,.05),H=(.2,-.3,.9),N=(-.9,0,.3))),dict(l=dict(F=(0,.86,.5))),gear=lambda k,at:side_bench(.50,.02)+on_toe(k,at),view=48,floor=None,main=['shins'],help=['quads'],hold=.4)
P('weighted-wall-crunch',merge(FLOOR,dict(b=dict(TT,F=(.02,1,.0),A=(.12,1,.05),B=(-.05,1,0),N=(-1,0,0)))),dict(up=(0,.34,-.94),bend=.55,look=(0,.7,-.7),b=dict(A=(.12,1,.10))),gear=lambda k,at:db(k,at)+[('box',(0,.70,float(at('l_ball')[2])+.10),(1.1,1.4,.05),'frame')],view=100,flat=False)
P('renegade-row',merge(PLANKD,dict(b=dict(T=(.18,-.33,-.94),H=(0,-1,.15),N=(0,0,1)))),dict(sh=(1,.14,0),l=dict(A=(.22,.55,-.80),B=(.02,-1,.05))),gear=db,view=42,flat=False)
SLB=merge(STL,dict(l=dict(A=(.55,-.25,.80),B=(.50,-.65,.55),N=(-.2,.3,1),H=None)))
P('side-lying-lateral-raise',SLB,dict(l=dict(A=(.42,.90,.10),B=(.45,.89,.0),N=(-.3,0,1))),gear=lambda k,at:one_dumb(k,at)+[('box',(-.10,.465,.0),(1.75,.07,.34),'pad')]+[('box',(x_,.215,0),(.07,.43,.07),'frame') for x_ in(-.70,.50)]+[('box',(x_,.02,0),(.07,.04,.5),'frame') for x_ in(-.70,.50)],floor=.50,view=16,tilt=.18,flat='r')
# ---- landmine, medicine ball, roller
def land(k,at,both_=False,L=None):
    """L = length of the bar where the hand holds its end."""
    c=mid(at) if both_ else at('fist_l')[0];p=A_([0,.06,1.75]);d=c-p;d=d/np.linalg.norm(d);e=p+d*(L+.06) if L else c+d*.06;return[('rod',pt(p),pt(e),.014,'steel'),('rod',pt(c-d*.34),pt(c-d*.10),.025,'steel'),('rod',pt(c-d*.30),pt(c-d*.25),.17,'plate'),('box',(0,.03,1.78),(.30,.06,.30),'frame'),('rod',(0,.02,1.75),(0,.09,1.75),.035,'frame')]
LMS=dict(firm=True,y=.87,z=-.02,up=(0,1,.08),l=dict(foot=(.13,.08,-.16),F=(.15,-.40,.9),fist=(.17,1.30,.22),A=(.30,-1,.10),N=(-1,0,0)),r=dict(foot=(.12,.08,.20),F=(.1,-.36,.92),A=(.4,-.9,.05),B=(.2,-.75,.6)))
LME=dict(y=.88,z=.05,up=(0,1,.25),l=dict(fist=(.16,1.70,.655),A=(.1,.5,.85),lift=.25))
P('landmine-press',merge(LMS,dict(l=dict(fist=(.035,1.26,.30),A=(.3,-.9,.3)),r=dict(fist=(.035,1.26,.30),A=(.3,-.9,.3),B=None,N=(-1,0,0)))),merge(LME,dict(b=dict(lift=.25),l=dict(fist=(.035,1.60,.668),A=(-.05,.12,1)),r=dict(fist=(.035,1.60,.668),A=(-.05,.12,1)))),gear=lambda k,at:land(k,at,True,1.882),view=48,flat=False,near=40)
P('one-arm-landmine-press',LMS,LME,gear=lambda k,at:land(k,at,False,1.977),view=48,flat='r');P('landmine-single-arm-overhead-hold',merge(LMS,LME),gear=lambda k,at:land(k,at,False,1.977),view=48,flat='r')
def globe(c,r=.13):
    return balls.ball(c,r,'pad',7)
MB=dict(H=(-.1,.2,1),N=(0,1,0))
def fly_(p0,v,k,k0,T,g=9.8):t=max(0.,k-k0)*T;return p0+A_(v,float)*t+A_([0,-g/2*t*t,0])
SLAM=[(0,dict(firm=True,y=.93,z=0,up=(0,1,-.05),look=(0,1,0),b=dict(foot=(.17,.12,0),F=(.15,-.72,.65),fist=(.12,2.0,.05),A=(.2,1,.1),lift=.35,**MB))),(.55,dict(y=.72,z=-.22,up=(0,.62,.78),look=(0,.6,.8),b=dict(foot=(.17,.08,0),F=(.2,-.36,.92),fist=(.12,.62,.42),A=(.1,-.8,.6),lift=0.))),(1,dict(y=.62,z=-.26,up=(0,.50,.87),b=dict(foot=(.17,.08,0),F=(.2,-.36,.92),fist=(.16,.40,.34),A=(.1,-.9,.4),lift=0.)))]
def slam_ball(k,at):
    if k<=.55:return globe(mid(at)+A_([0,.03,.05]))
    q=(k-.55)/.45;return globe(A_([0,max(.13,.65-1.9*q) if q<.28 else .13+.30*sin(pi*min(1,(q-.28)/.72)),.47]))
P('medicine-ball-slam',SLAM[0][1],SLAM[2][1],via=[(.26,merge(SLAM[0][1],dict(y=.88,z=-.05,up=(0,.98,.2),b=dict(foot=(.17,.08,0),F=(.2,-.36,.92),fist=(.12,1.52,.52),A=(.1,.2,1),lift=.1)))),SLAM[1]],gear=slam_ball,view=52,work=.9,back=1.5,hold=.1,near=42)
THR=dict(firm=True,y=.80,z=0,up=(-.10,1,.10),line=(.85,0,.52),sh=(.25,0,.97),look=(.2,1,.2),l=dict(foot=(.30,.08,.0),F=(.5,-.36,.75),fist=(-.32,1.05,.28),A=(-.45,-.65,.6)),r=dict(foot=(.30,.08,.0),F=(.6,-.36,.7),fist=(.54,1.05,.14),A=(.6,-.75,.1)),b=MB)
def thrown(k,at):
    if k<=.72:return globe(mid(at))
    q=(k-.72)/.28;return globe(A_([.62+1.1*q,1.28+.10*q,.18]))
P('medicine-ball-side-throw',THR,dict(y=.82,x=.10,up=(.14,1,.06),line=(.75,0,-.66),sh=(.45,0,-.89),look=(.5,.9,0),l=dict(fist=(.56,1.28,.08),A=(.85,-.2,.1)),r=dict(foot=(.30,.13,.0),F=(-.1,-.75,.65),fist=(-.44,1.28,.26),A=(-.6,-.3,.7))),gear=thrown,view=14,work=.8,back=1.4,hold=.1,near=62,hidden=True)
WB=dict(CATCH,firm=True);WB=merge(WB,dict(b=dict(fist=at_shoulder(.45,-.20,(0,.97,.24),.13,-.02,.24),A=(.3,-.9,.3),lift=0.,**MB)))
def wall_(k,at):
    o=[('box',(0,1.45,.78),(1.0,2.9,.05),'frame')]
    if k<=.72:return o+globe(mid(at)+A_([0,.03,.05]))
    q=(k-.72)/.28;return o+globe(A_([0,1.98+.52*q,.26+.36*q]))
P('wall-ball',WB,merge(over(.90,0),dict(b=dict(fist=(.13,1.93,.18),A=(.2,1,.2),**MB))),via=[(.45,merge(RACK,dict(b=dict(fist=at_shoulder(.90,0,(0,1,.04),.13,.02,.24),A=(.3,-.8,.4),**MB)))),(.72,merge(over(.92,0),dict(b=dict(fist=(.13,1.95,.18),A=(.2,1,.2),**MB))))],gear=wall_,view=66,work=1.1,back=1.5,hold=.1,near=45)
def roller(k,at):
    y,z=at('fist_l')[0][1:];b=(0,y-.95+.72*k,z+.02);return[bar((0,y,z),.30,.017),('rod',(0,y,z),b,.005,'cable'),('rod',pt(b,(0,-.09,-.02)),pt(b,(0,-.09,.02)),.09,'plate')]
def rolling(q):t=2*pi*q*3;return (.28*sin(t),-.25)
P('wrist-roller',merge(STAND,dict(firm=True,y=.90,b=dict(fist=(.17,1.32,.50),A=(.05,-.15,1),B=None,N=(-1,0,0),H=(0,.25,1)))),dict(b=dict(H=(0,-.45,.9))),via=[(i/12,dict(b=dict(H=(0,.25,1) if i%2==0 else (0,-.45,.9)))) for i in range(1,12)],gear=roller,view=34,flat=False,work=5.,back=4.)
part('i')
# ---- bands
pole=lambda x,z,h=1.7:[('box',(x,h/2,z),(.07,h,.07),'frame'),('box',(x,.02,z),(.40,.04,.40),'frame')]
def ankle_band(at):
    """A band around both ankles."""
    o=[];m=[]
    for q in 'lr':a,h=at(q+'_foot'),at(q+'_lowleg');u=(h-a)/np.linalg.norm(h-a);c=a+u*.07;n=np.cross(u,A_([1.,0,0]));m.append((c,n/np.linalg.norm(n)));o.append(('rod',pt(c,-u*.02),pt(c,u*.02),.056,'cable'))
    return o+[strap(m[0][0]+m[0][1]*s_*.045,m[1][0]+m[1][1]*s_*.045,.011) for s_ in(1,-1)]
AB=lambda k,at:ankle_band(at);TB=lambda k,at:thigh_band(at)
grip=lambda at,q='l':at('fist_'+q)[0]
band=lambda a,b,r=.010:strap(a,b,r)
sole=lambda at,q='l':(at(q+'_foot')+at(q+'_ball'))/2
def looped(q='l'):
    """A band around the sole, both ends in the hands."""
    def g(k,at):
        f,a=at(q+'_foot'),at(q+'_ball');u=(a-f)/np.linalg.norm(a-f);n=at(q+'_lowleg')-f;n=n-u*(n@u);n=n/np.linalg.norm(n);c=f+u*.12-n*.045;x=np.cross(u,n);w_=[c+x*.05,c-x*.05];w_=w_ if np.linalg.norm(w_[0]-grip(at,'l'))+np.linalg.norm(w_[1]-grip(at,'r'))<np.linalg.norm(w_[1]-grip(at,'l'))+np.linalg.norm(w_[0]-grip(at,'r')) else w_[::-1]
        return [strap(w_[0],w_[1],.012),strap(w_[0],grip(at,'l')),strap(w_[1],grip(at,'r'))]
    return g
hands_band=lambda k,at:[strap(grip(at,'l'),grip(at,'r'),.011)]
P('band-pull-apart',merge(STAND,dict(b=dict(A=(.02,-.10,1),B=(0,-.02,1),N=(-1,0,0)))),dict(b=dict(A=(1,-.08,.32),B=(1,.0,.22),N=(0,0,1),back=-.25)),gear=hands_band,view=24,flat=False,main=['rear_delts','mid_traps'],help=['rhomboids','rotator_cuff'])
ROT0=merge(STAND,dict(l=dict(A=(.12,-1,.02),B=(-.48,.0,.88),N=(0,1,0))));ROT1=dict(l=dict(B=(.80,0,.60)))
P('band-shoulder-external-rotation',ROT0,ROT1,gear=lambda k,at:pole(-.95,.36)+[strap(grip(at),(-.92,1.12,.36))],view=18,flat='r',**ST('rotator_cuff','rear_delts'))
P('cable-external-rotation',ROT0,ROT1,gear=lambda k,at:handles(lambda n:at('fist_l'),(0,1,0),.055)[:1]+[strap(grip(at),(-.86,1.12,.36),.004),('rod',(-.86,1.12,.34),(-.86,1.12,.38),.04,'steel'),('box',(-.94,1.0,.36),(.08,2.0,.08),'frame'),('box',(-.94,.03,.36),(.5,.06,.5),'frame')]+[('box',(-.94,.14+.032*i+(.35*k if i>8 else 0),.49),(.20,.028,.11),'plate') for i in range(12)],view=18,flat='r',**ST('rotator_cuff','rear_delts'))
LEGUP=lambda T,F=(0,.40,-.92),**k:merge(FLOOR,dict(up=(0,.05,-1),l=dict(T=T,S=T,F=F),b=dict(A=(.22,.10,.95),B=(-.12,.65,.75),N=(-.5,.6,.3)),**k))
P('banded-calf-stretch',merge(LEGUP((.03,.93,.36)),dict(r=dict(T=(.10,.80,.60),S=(.02,-.86,.50),F=(.1,-.36,.92)))),gear=looped(),view=66,flat=False,**ST('calves','hamstrings'))
P('banded-hamstring-stretch',LEGUP((.03,1,.10),(0,.30,-.95),bend=.1,look=(0,.2,-1)),gear=looped(),view=66,flat=False,**ST('hamstrings','calves'))
P('banded-it-band-stretch',merge(LEGUP((-.42,.88,.22),(-.2,.35,-.9)),dict(line=(.93,.36,0),l=dict(TARM),r=dict(A=(.10,.25,.95),B=(.22,.70,.66)))),gear=lambda k,at:[looped()(k,at)[0],strap(sole(at),grip(at,'r'))],view=28,tilt=.45,flat='l',**ST('outer_thigh','side_glutes'))
P('banded-adductor-stretch',merge(LEGUP((.80,.58,.12),(.35,.55,-.75)),dict(line=(1,0,0),l=dict(A=(.50,.10,.86),B=(.45,.60,.66)),r=dict(TARM))),gear=lambda k,at:[looped()(k,at)[0],strap(sole(at),grip(at))],view=24,tilt=.42,flat='r',**ST('adductors','hamstrings'))
P('banded-figure-4-stretch',merge(FLOOR,dict(l=dict(T=(.66,.58,.48),S=(-.92,.22,.32),F=(-.35,.85,.4)),r=dict(T=(.06,.92,.38),S=(0,-.05,1),F=(0,.8,.6)),b=dict(A=(.22,.15,.95),B=(-.05,.72,.70),N=(-.5,.6,.3)))),gear=lambda k,at:[strap(at('r_upleg')*.35+at('r_lowleg')*.65+A_([s_*.06,-.075,.055]),grip(at,q)) for q,s_ in(('l',1),('r',-1))]+[strap(at('r_upleg')*.35+at('r_lowleg')*.65+A_([.06,-.075,.055]),at('r_upleg')*.35+at('r_lowleg')*.65+A_([-.06,-.075,.055]),.012)],view=52,flat=False,**ST('glutes','side_glutes'))
P('banded-ankle-stretch',merge(LSIT,dict(up=(0,.99,-.10),b=dict(F=(.04,.98,-.18),A=(.10,-.80,.60),B=(-.12,-.05,1),N=(-.3,.95,0),H=None))),gear=lambda k,at:sum(([strap(at(q+'_ball')+A_([-.045 if q=='l' else .045,.0,.05]),at(q+'_ball')+A_([.045 if q=='l' else -.045,.0,.05]),.012),strap(at(q+'_ball')+A_([0,.0,.05]),grip(at,q))] for q in 'lr'),[]),view=66,flat=False,**ST('calves'))
P('banded-chest-stretch',merge(STAND,dict(bend=-.12,b=dict(A=(.62,-.72,-.42),B=(.50,-.80,-.30),N=(-.5,0,.8),back=-.3))),gear=hands_band,view=22,flat=False,**ST('lower_chest','front_delts'))
like('banded-clamshell','repdb-clamshells',TB);like('banded-fire-hydrant','repdb-fire-hydrant',TB)
def hip_belt(k,at):
    h=(at('l_upleg')+at('r_upleg'))/2+A_([0,.06,0]);o=[]
    for s_ in(1,-1):o+=[strap(h+A_([s_*.12,0,.135]),h+A_([s_*.20,0,.02]),.012),strap(h+A_([s_*.20,0,.02]),(s_*.03,.62,-1.22),.012)]
    return o+[strap(h+A_([.12,0,.135]),h+A_([-.12,0,.135]),.012)]+pole(0,-1.26,1.5)
P('banded-kneeling-hip-thrust',merge(KNEEL,dict(up=(0,.80,.60),b=dict(PRAY,T=(.13,-.72,.69),S=(0,0,-1),F=(0,-.25,-1)))),dict(up=(0,1,-.05),b=dict(T=(.13,-1,-.06))),gear=hip_belt,view=62,hold=.4,room=1.15)
P('banded-lat-stretch',merge(STAND,dict(z=-.30,up=(0,.32,.95),look=(0,.35,.94),bend=-.1,b=dict(T=(.06,-.96,.27),S=(.02,-.99,-.14),A=(.10,.38,.92),B=(-.02,.42,.91),N=(-1,0,0),lift=.4))),gear=lambda k,at:pole(0,1.25,1.9)+[strap(grip(at,q),(s_*.03,1.72,1.22)) for q,s_ in(('l',1),('r',-1))],view=74,flat=False,**ST('lats'))
WALK0=merge(STAND,dict(z=-.08,up=(0,.98,.20),look=(0,1,.05),b=dict(ON_HIPS,T=(.16,-.95,.30),S=(.03,-.97,-.20))))
def sidestep(id,p,g,wide,narrow,view=20):P(id,merge(p,dict(b=narrow)),loop=[(0,{}),(.25,dict(l=wide)),(.5,dict(b=wide)),(.75,dict(b=wide,l=narrow))],gear=g,view=view,cycle=2.6,poses=61,flat='r' if False else True,**ST('side_glutes','glutes'))
sidestep('banded-lateral-walk',WALK0,AB,dict(T=(.46,-.86,.28),S=(.26,-.96,-.18)),dict(T=(.12,-.95,.30),S=(.03,-.97,-.20)))
sidestep('banded-sumo-walk',merge(STAND,dict(z=-.24,up=(0,.84,.55),look=(0,1,.25),b=dict(PRAY,F=(.35,-.36,.86)))),AB,dict(T=(.62,-.45,.62),S=(.10,-.93,-.32)),dict(T=(.36,-.50,.75),S=(-.02,-.93,-.36)),view=32)
like('banded-pallof-press','pallof',lambda k,at:pole(1.05,.20)+[strap(grip(at,q),(1.02,1.18,.20)) for q in 'lr'])
def back_band(k,at):
    c=[at(q+'_uparm')*[.9,1,1]+A_([0,.095,-.05]) for q in 'lr'];return [strap(c[0],c[1],.013)]+[strap(c[i],at(q+'_uparm')+A_([.055*(1-2*i),.02,.075]),.013) for i,q in enumerate('lr')]+[strap(at(q+'_uparm')+A_([.055*(1-2*i),.02,.075]),at(q+'_wrist')+A_([.03*(1-2*i),-.03,.02]),.013) for i,q in enumerate('lr')]
like('banded-push-up','push_up',back_band)
like('banded-rear-delt-stretch','repdb-cross-body-shoulder-stretch',lambda k,at:[strap(grip(at),(-.69,1.36,.05))]+pole(-.72,.05,1.8),room=1.08)
SITB=dict(firm=True,y=.545,z=0,up=UPR,b=dict(T=(.12,-.05,1),foot=(.13,.08,.40),F=(.12,-.36,.92),A=(.45,-.90,-.12),B=(.20,-1,.05),H=(.3,-.4,.85),N=(-1,0,.2)))
P('banded-seated-hip-abduction',SITB,dict(b=dict(T=(.48,-.10,.87),foot=(.24,.095,.39),F=(.30,-.36,.88))),gear=lambda k,at:TB(k,at)+side_bench(.455,-.02),floor=None,view=22,hold=.4,**ST('side_glutes','glutes'))
UPDN=merge(STAND,dict(bend=.15,l=CF['l'],r=CF['r'],b=dict(LEG_)));UPDN['l']={n:v for n,v in UPDN['l'].items() if n not in 'TSF'};UPDN['r']={n:v for n,v in UPDN['r'].items() if n not in 'TSF'};UPDN['l'].update(B=(-.18,-.70,-.60));UPDN['r'].update(A=(.26,-.84,-.48),B=(-.90,.10,-.06))
P('banded-shoulder-stretch',UPDN,gear=hands_band,view=150,flat=False,hidden=True,**ST('front_delts','triceps','rotator_cuff'))
P('banded-triceps-stretch',merge(UPDN,dict(l=dict(A=(.06,1,-.02),B=(-.10,-.85,-.52)),r=dict(A=(.26,-.86,-.46),B=(-.92,-.02,-.06)))),gear=hands_band,view=118,flat=False,hidden=True,**ST('triceps','lats'))
P('banded-standing-curl',merge(STAND,dict(z=-.06,up=(0,.93,.36),look=(0,1,.15),b=ON_HIPS)),dict(l=dict(T=(.04,-1,-.10),S=(0,-.10,-1),F=(0,-.75,-.4))),gear=AB,view=74,hold=.3,**ST('hamstrings','calves'))
P('banded-standing-hip-abduction',merge(STAND,dict(b=PRAY)),dict(up=(-.12,1,0),x=.02,l=dict(T=(.62,-.80,.0),S=(.60,-.80,0),F=(.3,-.4,.86)),r=dict(T=(.0,-1,0))),gear=AB,view=16,hold=.3,**ST('side_glutes','glutes'))
P('banded-standing-hip-adduction',merge(STAND,dict(l=dict(T=(.50,-.86,.0),S=(.50,-.86,0),F=(.3,-.4,.86),A=(.45,-.9,.05)),r=dict(HOLDR(.44,.16,1.02),A=(.62,-.75,.30)))),dict(l=dict(T=(-.02,-1,.10),S=(-.02,-1,.06))),gear=lambda k,at:SUP(-.44,.16,1.0)(k,at)+[ankle_band(at)[0]]+[strap(at('l_foot')+A_([.05,.06,0]),(1.20,.14,.0))]+pole(1.23,0,.5),view=14,flat='l',hold=.3,room=1.2,**ST('adductors'))
P('banded-standing-row',merge(STAND,dict(z=-.03,up=(0,1,-.04),b=dict(A=(.05,-.28,.96),B=(-.05,-.12,1),N=(0,1,0),back=.15))),dict(b=dict(A=(.22,-.85,-.50),B=(-.05,-.05,1),back=-.25)),gear=lambda k,at:pole(0,1.30,1.5)+[strap(grip(at,q),(s_*.03,1.18,1.27)) for q,s_ in(('l',1),('r',-1))],view=118,flat=False,main=['lats','mid_traps'],help=['rear_delts','biceps'])
TKE=dict(firm=True,y=.80,z=.02,up=(0,1,.04),l=dict(foot=(.10,.08,.16),F=(.06,-.36,.93)),r=dict(foot=(.12,.085,-.30),F=(.2,-.45,.87)),b=PRAY)
P('banded-terminal-knee-extension',TKE,dict(y=.872,z=.0),gear=lambda k,at:(lambda n:[strap(n+A_([s_*.055,.01,.02]),(s_*.02,.50,1.17),.011) for s_ in(1,-1)]+[strap(n+A_([.055,.01,-.055]),n+A_([-.055,.01,-.055]),.012)]+[strap(n+A_([s_*.055,.01,.02]),n+A_([s_*.055,.01,-.055]),.012) for s_ in(1,-1)])(at('l_lowleg'))+pole(0,1.20,1.3),view=70,hold=.4,room=1.12,**ST('quads'))
part('j')
# ---- benches
shift=lambda G,x=0.,z=0.:[(o[0],pt(o[1],(x,0,z)),pt(o[2],(x,0,z)) if o[0]=='rod' else o[2],*o[3:]) for o in G]
sb=lambda z,y=.455,d=.32,w_=1.0:lambda k,at:side_bench(y,z,d,w_)
up_foot=lambda x,z,F=(.08,-.36,.93),y=.535:dict(foot=(x,y,z),F=F)
KNEEH=dict(A=(.22,-.80,.55),B=(-.12,-.55,.82),H=(0,-.6,.8),N=(-1,0,0))       # hands on the thigh in front
BK=dict(firm=True,floor_=0)
P('bench-adductor-stretch',dict(y=.86,z=0,up=UPR,l=dict(foot=(.80,.53,.03),F=(.25,.10,.96)),r=flat_(.10,.0),b=ON_HIPS),dict(y=.76,x=-.10,up=(-.05,1,.12),r=dict(F=(.35,-.36,.86))),gear=lambda k,at:shift(flat_bench(.455,-.55,.55),.80),view=14,**ST('adductors','hamstrings'))
P('bench-ankle-stretch',dict(y=.87,z=-.02,up=UPR,l=up_foot(.10,.40),r=dict(foot=(.10,.085,-.18),F=(.12,-.40,.9)),b=KNEEH),dict(y=.85,z=.14,up=(0,.97,.25)),gear=sb(.44),view=72,**ST('calves','shins'))
P('bench-calf-stretch',dict(y=.88,z=-.05,up=UPR,l=up_foot(.10,.44,(0,.40,.92)),r=flat_(.10,-.02),b=ON_HIPS),dict(y=.875,z=.06,up=(0,.95,.30)),gear=sb(.60),view=72,**ST('calves'))
P('bench-bulgarian-split-stretch',dict(y=.70,z=-.05,up=UPR,l=flat_(.10,.40),r=dict(ball=(.10,.49,-.72),F=(0,-.25,-1),T=(.05,-.9,-.35)),b=ON_HIPS),dict(y=.54,z=-.02,up=(0,1,-.05)),gear=sb(-.74),view=68,**ST('hip_flexors','quads'))
P('bench-couch-stretch',dict(y=.49,z=.06,up=(0,.94,.34),l=flat_(.10,.48),r=dict(knee=(.10,.08,-.10),S=(0,1,-.12),F=(0,.85,-.5)),b=ON_HIPS),dict(y=.48,z=.12,up=(0,1,-.04)),gear=sb(-.36,.42),view=68,**ST('quads','hip_flexors'))
P('bench-chest-stretch',dict(y=.49,z=0,up=(0,1,.05),l=flat_(.09,.40),r=onknee(.10,-.05),b=dict(wrist=(.24,.50,-.40),H=(.1,-.1,-1),N=(1,0,0),back=-.2)),dict(y=.46,z=.10,up=(0,1,-.10),bend=-.2),gear=sb(-.50),view=62,**ST('lower_chest','front_delts'),near=35)
hand_bench=lambda k,at:side_bench(float(at('l_wrist')[1])-.045,float(at('l_wrist')[2])+.06,.34)
P('bench-childs-pose',merge(SITH,dict(up=(0,.55,.84),look=(0,.35,.94),b=dict(A=(.02,.06,1),B=(0,.0,1),H=(0,-.05,1),N=(-1,0,0),lift=.2))),dict(up=(0,.42,.91),bend=-.15,look=(0,.0,1)),gear=lambda k,at:side_bench(.40,.98,.34) if 0 else hand_bench(1,at),view=72,**ST('lats','erectors'))
P('bench-lat-stretch',merge(KNEEL,dict(up=(0,.45,.89),look=(0,.4,.9),b=dict(A=(.05,.02,1),B=(-.03,-.05,1),H=(0,-.1,1),N=(-1,0,0),lift=.3))),dict(z=-.10,up=(0,.16,.99),look=(0,-.05,1),bend=-.25,b=dict(T=(.10,-.96,.26),A=(.05,.16,1),B=(-.03,.12,1))),gear=hand_bench,view=72,**ST('lats'))
P('bench-decline-plank-hold',dict(y=.62,z=.04,up=(0,.02,1),look=(0,.12,1),b=dict(wrist=(.20,.075,.55),ball=(.09,.51,-.80),F=(0,-.93,.36),**PALM)),gear=sb(-.83),view=66,floor=None,main=['abs'],help=['front_delts','obliques'])
P('bench-figure-4-glute-stretch',dict(firm=True,y=.545,z=0,up=(0,.98,.2),look=(0,1,.1),l=dict(KNEEH,T=(.74,-.02,.66),S=(-.88,.16,.42),F=(-.35,-.1,.9),G=('l_lowleg',(-.02,.085,.0))),r=dict(KNEEH,foot=(.12,.08,.42),F=(.1,-.36,.92),G=('r_foot',(.0,.075,-.02)))),dict(up=(0,.78,.62)),gear=lambda k,at:side_bench(.455,-.02),floor=None,view=40,**ST('glutes','side_glutes'))
P('bench-hamstring-stretch',dict(y=.88,z=-.04,up=UPR,l=up_foot(.10,.66,(0,.93,.36),.545),r=flat_(.10,.0),b=ON_HIPS),dict(z=-.10,up=(0,.52,.85),look=(0,.45,.9),b=dict(own=0,A=(.05,-.42,.9),B=(-.06,-.30,.95),H=(0,-.2,1))),gear=sb(.68),view=74,**ST('hamstrings','calves'))
P('bench-hollow-hold',merge(FLOOR,dict(up=(0,.24,-.97),bend=.35,look=(0,.45,-.9),b=dict(LEGF(.26),A=(.12,.52,-.85),B=(0,.45,-.9),N=(0,1,0),lift=.3))),gear=lambda k,at:flat_bench(.455,-.55,.42),floor=.455,view=72,main=['abs'],help=['hip_flexors'])
P('bench-leg-pull-in',dict(firm=True,y=.55,z=0,up=(0,.86,-.51),look=(0,1,-.05),bend=.15,b=dict(T=(.06,.04,1),S=(0,.02,1),F=(.05,.55,.84),wrist=(.19,.50,-.36),A=(.3,-.8,-.4),H=(.2,-.4,.8),N=(-1,0,.1))),dict(up=(0,.94,-.33),bend=.35,b=dict(T=(.06,.78,.62),S=(0,-.42,.9),F=(0,.2,1))),gear=lambda k,at:flat_bench(.455,-.80,.16),floor=None,view=66,main=['abs','hip_flexors'],help=['obliques'])
def cop_bench(k,at,n='l_foot'):
    c=at(n);y=float(c[1])-.055;return shift(flat_bench(y,-.45,.45),float(c[0])+(.02 if n=='l_foot' else .16))
COP=dict(line=(0,1,0),up=(-1,.06,0),look=(-1,.10,0),l=dict(T=(1,.10,.0),S=(1,.10,0),F=(.30,-.1,.94),A=(.96,.02,.10),B=(.97,-.04,.0),N=(0,0,1)),r=dict(T=w(.86,-.10,.50),S=w(.80,-.12,-.55),F=w(.5,-.1,.8),A=w(0,-1,.03),B=w(-.05,-.0,1),H=w(0,0,1),N=(1,0,0)))
CP=dict(view=16,main=['adductors'],help=['obliques','abs'])
P('copenhagen-plank',COP,gear=cop_bench,**CP)
P('copenhagen-plank-raises',merge(COP,dict(up=(-.92,.38,0),l=dict(T=(.95,.32,0),S=(.95,.32,0)),r=dict(T=w(.86,-.02,.50),S=w(.80,-.02,-.55)))),dict(up=(-1,.06,0),l=dict(T=(1,.10,.0),S=(1,.10,0)),r=dict(T=w(.86,-.10,.50),S=w(.80,-.12,-.55))),gear=cop_bench,hold=.4,**CP)
BKC=dict(S=(.12,-.02,-1),F=(.2,-.1,-.95))
P('bent-knee-copenhagen-raises',merge(COP,dict(up=(-.88,.46,0),l=dict(BKC,T=(.80,.60,0)),r=dict(T=w(.86,-.0,.50),S=w(.80,-.0,-.55)))),dict(up=(-1,.10,0),l=dict(T=(1,.12,0)),r=dict(T=w(.86,.10,.50),S=w(.80,-.12,-.55))),gear=lambda k,at:cop_bench(k,at,'l_lowleg'),hold=.4,**CP)
like('hyperextension-hold-bench','back_ext',fn=fixed(f('back_ext'),.97,.02),**HOLD)
part('k')
# ---- balls, wall, floor
under=lambda q='l_foot',dz=0.:lambda k,at:ball(float(at(q)[2])+dz)
SIDEA_=dict(SIDEA)
P('ball-leg-curl',dict(firm=True,y=.325,z=0,up=(0,-.42,-.91),look=(0,-.05,-1),b=dict(SIDEA,**leg_to(.325,0,dict(foot=(.09,.61,.74),F=(.05,.88,.45))),A=(.40,.0,1),B=(.28,.0,1))),dict(y=.485,z=-.09,up=(0,-.70,-.71),bend=.15,look=(0,.0,-1),b=dict(**leg_to(.485,-.09,dict(foot=(.09,.62,.33),F=(.05,.25,.96))),A=(.40,-.04,1))),gear=lambda k,at:ball(float(at('l_foot')[2])+.02+.05*k),floor=None,view=70,room=1.2)
BPK=dict(firm=True,y=.645,z=.0,up=(0,-.04,1),look=(0,.15,1),b=dict(wrist=(.20,.075,.52),foot=(.09,.63,-.80),F=(0,-.25,-1),**PALM))
P('ball-pike',BPK,dict(y=1.06,z=.26,up=(0,-.86,.50),look=(0,-1,.05),b=dict(foot=(.09,.66,-.44),F=(0,-.92,-.4),lift=.3)),gear=under('l_foot',.02),floor=None,view=72)
P('stability-ball-knee-tuck',BPK,dict(y=.78,z=-.05,up=(0,-.24,.97),bend=.6,look=(0,-.2,1),b=dict(foot=(.09,.65,-.24),F=(0,-.45,-.9),T=(.06,-.75,.62))),gear=under('l_foot',.02),floor=None,view=70,near=70,touch=25)
P('stability-ball-push-up',merge(BPK,dict(b=dict(wrist=(.27,.075,.50)))),dict(y=.40,z=.05,up=(0,-.40,.92),look=(0,-.15,1),b=dict(A=(.74,.25,-.62))),gear=under('l_foot',.02),floor=None,starts_up=True,view=62)
P('stability-ball-push-up-hands-on-ball',dict(firm=True,y=.66,z=.16,up=(0,.64,.77),look=(0,.5,.87),b=dict(ball=(.12,.055,-.50),F=(0,-.80,.6),wrist=(.20,.44,.60),H=(-.10,-.45,.9),N=(-1,.1,0))),dict(y=.53,z=.20,up=(0,.56,.83),b=dict(A=(.80,.05,-.55),F=(0,-.93,.36))),gear=lambda k,at:ball(.62,.255,.255),floor=None,starts_up=True,view=58,near=95,touch=50)
def ball_wall(k,at):h=(at('l_upleg')+at('r_upleg'))/2;return ball(-.40,float(h[1])+.22,.265)+[('box',(0,1.05,-.70),(1.3,2.1,.05),'frame')]
BWS=dict(firm=True,y=.86,z=0,up=(0,1,.02),look=(0,1,.05),b=dict(ARMS,foot=(.15,.08,.20),F=(.2,-.36,.92)))
P('stability-ball-wall-squat',BWS,dict(y=.46,z=0,b=dict(T=(.12,-.02,1),A=(.18,-1,.25))),gear=ball_wall,starts_up=True,view=70)
P('bodyweight-overhead-press',merge(STAND,dict(b=dict(A=(.62,-.78,.12),B=(-.02,1,.10),N=(-1,0,0)))),dict(b=dict(A=(.18,1,.05),B=(.0,1,.0),lift=.35)),view=24,flat=False)
P('doorway-chest-stretch',merge(STAND,dict(l=dict(foot=(.12,.08,.10),F=(.1,-.36,.92)),r=dict(foot=(.12,.08,-.18),F=(.15,-.36,.92)),b=dict(T=None,S=None,A=(1,-.05,-.02),B=(.02,1,.0),H=(0,1,.05),N=(-1,0,0)),firm=True,y=.868,z=-.05)),dict(y=.865,z=.01,up=(0,1,.06),b=dict(A=(.93,-.02,-.30),back=-.3)),gear=lambda k,at:[('box',(s_*(abs(float(at('l_wrist')[0]))+.055),1.05,float(at('l_wrist')[2])+.095),(.10,2.1,.09),'frame') for s_ in(1,-1)]+[('box',(0,2.13,float(at('l_wrist')[2])+.085),(1.15,.10,.09),'frame')],view=26,**ST('lower_chest','front_delts'))
P('wall-hamstring-stretch',merge(FLOOR,dict(l=dict(T=(.02,.93,.36),S=(.0,.93,.36),F=(.05,.35,-.94)),b=SIDEA)),gear=lambda k,at:[('box',(.17,.75,float(at('l_foot')[2])+.10),(.20,1.5,.07),'frame')],view=100,**ST('hamstrings'))
P('legs-up-the-wall',merge(FLOOR,dict(b=dict(LEGF(1.50),F=(.05,.35,-.94)),l=SIDEA,r=SIDEA)),gear=lambda k,at:[('box',(0,.70,float(at('l_foot')[2])+.105),(1.1,1.4,.05),'frame')],view=102,**ST('hamstrings'))
def palm_wall(k,at):return [('box',(0,1.05,float(at('l_wrist')[2])+.065),(1.2,2.1,.05),'frame')]
P('standing-calf-stretch',dict(y=.86,z=-.12,up=(0,1,.12),l=flat_(.10,.22),r=dict(foot=(.10,.085,-.42),F=(.05,-.36,.93)),b=dict(lift=.2,wrist=(.18,1.30,.58),H=(0,1,.05),N=(-1,0,0),A=(.3,-.6,.7))),dict(y=.80,z=.02,up=(0,.96,.28),b=dict(A=(.45,-.75,.5))),gear=palm_wall,view=100,**ST('calves'))
def gait(p,z,a,h):
    """Where a hand or foot is: half of the time on the floor and moving back, half of the time in the air and moving forward."""
    p%=1.;return (z+a*(1-4*p),0.) if p<.5 else (z+a*(4*p-3),h*sin(2*pi*(p-.5)))
def crawl(p):
    o=dict(l={},r={})
    for s_,d in(('l',0.),('r',.5)):
        zf,hf=gait(p+d,-.40,.07,.06);zh,hh=gait(p+d+.5,.50,.07,.06);o[s_]=dict(leg_to(.60,-.02,dict(ball=(.13,.055+hf,zf),F=(0,-.80,.6))),wrist=(.19,.075+hh,zh))
    return o
P('bear-crawl',dict(y=.60,z=-.02,up=(0,.06,1),look=(0,.35,.94),b=dict(PALM)),loop=[(j/12,crawl(j/12)) for j in range(12)],even=True,floor=None,cycle=1.4,poses=37,view=58)
INCH=dict(y=.90,z=0,up=UPR,b=dict(ARMS,foot=(.09,.08,0),F=(.12,-.36,.92)))
P('inchworm',INCH,dict(y=.44,z=.80,up=(0,.32,.95),bend=0.,look=(0,.2,1),b=dict(wrist=(.20,.075,1.28),foot=(.09,.19,-.0),F=(0,-.90,.45),**PALM)),via=[(.30,merge(FOLD,dict(b=dict(wrist=(.18,.10,.32))))),(.62,dict(y=.82,z=.32,up=(0,-.70,.72),look=(0,-.8,.35),bend=0.,b=dict(wrist=(.20,.075,1.02),foot=(.09,.12,0),F=(0,-.5,.87),**PALM)))],floor=None,view=74,work=2.8,back=2.6)
BU=dict(firm=True,y=.89,z=0,up=UPR,b=dict(lift=0.,N=(0,.1,1),A=(.15,-1,.05),B=(.08,-1,.15),foot=(.13,.08,0),F=(.15,-.36,.92)))
P('burpees',merge(BU,dict(y=.92,b=dict(OVER,foot=(.13,.16,0),F=(.1,-.70,.7)))),dict(y=.17,z=-.46,up=(0,.09,1),look=(0,.3,.95),b=dict(B=None,lift=0.,foot=(.10,.19,-1.28),F=(0,-.93,.36),wrist=(.27,.075,.0),A=(.74,.25,-.62),H=(0,-.1,1),N=(-1,0,0))),via=[(.18,{**BU}),(.45,dict(y=.38,z=-.27,up=(0,.42,.91),look=(0,.3,.95),bend=.3,b=dict(B=None,lift=0.,foot=(.15,.21,-.10),F=(.15,-.75,.65),T=(.35,.10,.93),wrist=(.22,.075,.26),A=(.1,-1,.1),H=(0,-.1,1),N=(-1,0,0)))),(.75,dict(y=.42,z=-.42,up=(0,.38,.925),look=(0,.30,.95),b=dict(B=None,lift=0.,foot=(.10,.19,-1.20),F=(0,-.93,.36),wrist=(.27,.075,.02),A=(.20,-1,.0),H=(0,-.1,1),N=(-1,0,0))))],floor=lambda k:.08*max(0.,1-k/.15),view=66,work=2.6,back=2.4,hold=.1,main=['quads','lower_chest'],help=['abs','front_delts','triceps','glutes'],near=65)
LIZH=merge(LIZ,dict(bend=.3,y=.43,up=(0,.28,.96),r=dict(ball=(.10,.055,-.72)),l=dict(foot=(.24,.09,.46)),b=dict(wrist=(.14,.075,.60))))
P('worlds-greatest-stretch',LIZH,dict(up=(0,.36,.93),sh=(.35,.92,-.10),look=(.5,.75,.45),l=dict(lift=.3,wrist=None,A=(.06,1,-.08),B=(.02,1,-.05),H=(0,1,0),N=(0,0,1))),view=40,**ST('hip_flexors','obliques','mid_traps'),near=75)
TUCKV=[(.3,dict(y=.77,z=.05,l=dict(foot=(.10,.125,-.40),F=(.03,-.5,.86)),r=dict(T=(.05,-.88,-.25),S=(0,-.30,-.95),F=(0,-.9,-.2))))]
P('downward-dog-knee-tuck',merge(DOG,dict(r=dict(foot=None,T=(.05,-.80,-.55),S=(0,-.86,-.50)))),dict(y=.77,z=.05,up=(0,-.66,.75),bend=.5,b=dict(foot=None),l=dict(foot=(.10,.145,-.40),F=(.03,-.60,.8)),r=dict(T=(.05,-.97,.25),S=(0,-.02,-1),F=(0,-.7,-.6))),view=76,main=['abs','hip_flexors'],help=['front_delts','hamstrings'],floor=0.,via=TUCKV)
P('downward-dog-to-knee-drive',merge(DOG,dict(r=dict(foot=None,T=(.05,-.80,-.55),S=(0,-.86,-.50)))),dict(y=.55,z=.24,up=(0,.02,1),look=(0,-.2,1),bend=.4,b=dict(foot=None,wrist=(.19,.075,.76)),l=dict(foot=(.10,.18,-.44),F=(.03,-.85,.5)),r=dict(T=(.05,-.35,.94),S=(0,-.50,-.86),F=(0,-.8,-.4))),view=76,main=['abs','hip_flexors'],help=['front_delts','hamstrings'],floor=0.,via=TUCKV+[(.65,dict(y=.63,z=.16,up=(0,-.20,.98),bend=.3,l=dict(foot=(.10,.16,-.43),F=(.03,-.75,.66)),r=dict(T=(.05,-.66,.55),S=(0,-.04,-1),F=(0,-.7,-.7))))])
def pedal(p):
    o={}
    for s_,d in(('l',0.),('r',.5)):h=max(0.,sin(2*pi*(p+d)));o[s_]=dict(foot=None,ball=(.10,.055,-.27),F=(.03,-.36-.40*h,.92-.30*h),T=(.05,-.80+.06*h,-.40+.52*h))
    return o
P('downward-dog-pedal',DOG,loop=[(j/12,pedal(j/12)) for j in range(12)],even=True,floor=None,cycle=2.4,poses=49,view=70,**ST('calves','hamstrings'))
P('downward-dog-to-low-lunge',merge(DOG,dict(l=dict(foot=(.10,.085,-.40)),r=dict(foot=None,ball=(.10,.055,-.27)))),dict(y=.36,z=.28,up=(0,.36,.91),look=(0,.8,.6),b=dict(lift=0.,wrist=(.22,.075,.66)),l=dict(foot=(.10,.09,.74),F=(.05,-.36,.93)),r=dict(ball=(.10,.115,-.46),F=(0,-.80,.6),T=(.05,-.24,-.97),S=(0,-.13,-1))),via=[(.45,dict(y=.60,z=.10,up=(0,-.38,.92),look=(0,-.1,1),bend=.3,l=dict(foot=(.10,.24,.12),F=(.05,-.6,.8))))],floor=0.,view=74,**ST('hip_flexors','hamstrings'),near=65)
DRG=dict(b=dict(A=(.40,.42,-.82),B=(-.25,-.65,-.72),N=(-.8,0,-.4),F=(0,.95,.3)))
P('dragon-flag',merge(DRG,dict(z=.505,up=(0,-.16,-.99),look=(0,.1,-1),b=dict(T=(.04,.14,.99),S=(0,.14,.99)))),dict(z=.17,up=(0,-.94,-.34),bend=.1,look=(0,.10,-1),b=dict(T=(.04,.96,.28),S=(0,.96,.28))),gear=lambda k,at:flat_bench(.455,-.52,.80),floor=(.455,('spine','neck','head')),view=72,flat=False)
def wheel(k,at):c=A_([0,*grip(at)[1:]]);return[bar(c,.17,.014),('rod',pt(c,(-.035,0,0)),pt(c,(.035,0,0)),.10,'plate'),('rod',pt(c,(-.045,0,0)),pt(c,(.045,0,0)),.05,'pad')]
def rollout(id,x,y,g):P(id,dict(firm=True,y=.50,z=-.04,up=(0,.32,.95),bend=.35,look=(0,.1,1),b=dict(knee=(.12,.08,0),S=(0,.10,-1),F=(0,-.1,-1),fist=(x,y,.50),A=(.08,-1,.0),N=(-1,0,0))),dict(y=.36,z=.31,up=(0,.02,1),bend=.05,look=(0,.05,1),b=dict(fist=(x,y,1.32),A=(.10,-.35,.93),lift=.3)),gear=g,floor=None,view=70,flat=False,work=2.,back=1.8,main=['abs'],help=['lats','serratus','front_delts'])
rollout('ab-wheel-rollout',.11,.105,wheel);rollout('barbell-ab-rollout',.25,.225,bb)
def waves(amp,far,both_):
    def g(k,at):
        o=[]
        for q,s_ in(('l',1),('r',-1)):
            c=grip(at,q);e=A_([s_*.10,.03,far]);n=26;P_=[]
            for i in range(n+1):
                t=i/n;p=c+(e-c)*A_([t,1-(1-t)**1.6,t]);p[1]=max(.025,p[1]+amp*(1-t)**.7*t**.35*1.6*sin(2*pi*(k+(0 if both_ or s_>0 else .5))-2*pi*t*2.4));P_.append(p)
            o+=[('rod',pt(a),pt(b_),.017,'pad') for a,b_ in zip(P_,P_[1:])]
        return o+[('box',(0,.05,far+.04),(.34,.10,.10),'frame')]
    return g
ROPE=merge(STAND,dict(z=-.18,up=(0,.88,.47),look=(0,1,.1),b=dict(T=(.24,-.70,.66),S=(.05,-.93,-.36),F=(.3,-.36,.88),N=(0,1,.2))))
RH=dict(A=(.18,-.55,.82),B=(-.05,.25,.97));RL=dict(A=(.18,-.98,.18),B=(-.05,-.42,.91))
P('battle-ropes',ROPE,loop=[(0,dict(l=RH,r=RL)),(.5,dict(l=RL,r=RH))],gear=waves(.22,1.9,False),cycle=.62,poses=20,view=48,flat=False,main=['front_delts','abs'],help=['lats','biceps','quads','forearm_flexors'],room=1.25)
P('battle-rope-double-slam',ROPE,loop=[(0,dict(y=None,z=-.10,up=(0,.98,.2),b=dict(A=(.20,.10,.98),B=(-.05,.75,.66),T=(.20,-.90,.40),S=(.05,-.97,-.24)))),(.5,dict(z=-.26,up=(0,.76,.65),b=dict(A=(.18,-.95,.25),B=(-.05,-.70,.70),T=(.26,-.45,.85),S=(.05,-.91,-.42))))],gear=waves(.34,1.9,True),cycle=1.0,poses=31,view=48,flat=False,main=['front_delts','abs'],help=['lats','biceps','quads','forearm_flexors'],room=1.25)
def jrope(k,at):
    l,r=grip(at,'l'),grip(at,'r');c=(l+r)/2;q=2*pi*k;d=A_([0,-cos(q),-sin(q)]);n=30;h=abs(float(l[0]-r[0]))/2;P_=[]
    for i in range(n+1):t=pi*i/n;e=sin(t)**.75;P_.append(c+A_([h*cos(t)*(1+.12*sin(t)),0,0])+d*e*(float(c[1])-.012 if cos(q)>0 else .92+.0*k))
    return[('rod',pt(a),pt(b_),.006,'cable') for a,b_ in zip(P_,P_[1:])]+[('rod',pt(p),pt(p,(s_*-.10,0,0)),.013,'pad') for p,s_ in((l,1),(r,-1))]
JR=merge(STAND,dict(b=dict(T=(.05,-1,.05),S=(.0,-1,-.10),F=(.05,-.72,.7),A=(.30,-.95,-.05),B=(.55,-.62,.56),N=(.3,.1,.9))))
P('jump-rope',JR,loop=[(0,{}),(.5,dict(b=dict(T=(.05,-.99,.14),S=(0,-.97,-.24),F=(.05,-.60,.8),B=(.62,-.66,.42))))],gear=jrope,floor=lambda p:.075*max(0.,cos(2*pi*p))**.8,cycle=.62,poses=20,view=26,flat=False,main=['calves'],help=['quads','front_delts','forearm_flexors'],room=1.15)
KRT=lambda a:dict(sh=(cos(a),0,-sin(a)),look=(.4*sin(a),1,.2))
P('kettlebell-russian-twist',merge(RT,dict(b=dict(own=1,A=(.30,-.90,.42),B=(-.36,.12,.93),N=(-.2,.95,.1)))),loop=[(0,KRT(.85)),(.5,KRT(-.85))],gear=lambda k,at:kettlebell(at),cycle=2.6,poses=61,view=30,flat=False)
part('l')
# ---- cables and machines
P('cable-chest-press',merge(STAND,dict(z=-.04,up=(0,.98,.20),look=(0,1,.05),l=dict(T=(.05,-.92,.38),S=(0,-.99,.0),F=(.1,-.36,.92)),r=dict(T=(.08,-.95,-.28),S=(0,-.93,-.36),F=(.1,-.45,.88)),b=dict(A=(.86,-.38,-.25),B=(-.20,.0,1),N=(-1,0,0),back=-.2))),dict(b=dict(A=(.20,-.18,1),B=(-.20,-.05,1),back=.15)),gear=cable_fly_gear,view=26,flat=False)
def low_cable(q,z,y=.16):
    def g(k,at):c,a=at('fist_'+q);x=float(at('l_uparm')[0]);p=(x*.8,y,z);return [('rod',pt(c,-a*.06),pt(c,a*.06),.015,'steel'),strap(c,p,.004)]+pulley(p)+stack(x*.8,z-.14,.45*k)
    return g
P('cable-front-raise',merge(STAND,dict(z=.0,l=dict(A=(.10,-1,-.18),B=(.03,-1,-.05),N=(-1,0,0)))),dict(l=dict(A=(.06,.04,1),B=(.0,.08,1))),gear=low_cable('l',-.62),view=62,flat='r')
crossed=lambda k,at:machines.crossover(at,k,.42,1.86,True)
P('cable-reverse-fly',merge(STAND,dict(l=dict(A=(-.10,.02,1),B=(-.12,.05,1)),r=dict(A=(-.10,-.06,1),B=(-.12,-.10,1)),b=dict(N=(0,1,0),back=.15))),dict(b=dict(A=(1,-.06,.12),B=(1,-.04,.22),N=(0,.8,.5),back=-.25)),gear=crossed,view=152,flat=False)
like('chest-supported-smith-machine-row','cs_row',lambda k,at:prone_bench(at)+smith(at,.06),mod(f('cs_row'),hand=lambda g,k,x,y,z,t=IN,**kw:g.hand(.36,y,.06,IN,**kw)))
LP=f('leg_press');lpg=gear_of('leg_press')
like('close-stance-leg-press','leg_press',lpg,mod(LP,foot=fx(.065,.02),kneex=lambda g,k,x,w=6:g.kneex(.08+.02*k,w)))
like('wide-stance-leg-press','leg_press',lpg,mod(LP,foot=fx(.23,.35),kneex=lambda g,k,x,w=6:g.kneex(.24+.10*k,w)),near=26)
like('high-foot-leg-press','leg_press',lambda k,at:lpg(k,lambda n:at(n)-A_([0,cos(.8),-sin(.8)])*.075 if n=='l_foot' else at(n)),(lambda fn:lambda g,k:fn(g,k*.8))(mod(LP,foot=lambda g,k,x,z,y,**kw:g.foot(.17,z-.075*sin(.8)+.02,y+.075*cos(.8)+.02,**kw))))
def hlp(g,k):
    a=.22;d=A_([0,sin(a),cos(a)]);L=.80-.40*k;c=A_([.14,.46,0])+d*L;g.hips(.44,0);g.trunk(.50);g.head(.25);g.foot(.14,c[2],c[1]-.074,turn=.12,pitch=pi/2+a);g.kneex(.15+.03*k,6);g.hand(.29,.46,.06,FWD,w=20,turn=2,straight=.6);g.elbow(.6,-.4,-.7,w=.6)
def hlp_gear(k,at):
    a=.22;d=A_([0,sin(a),cos(a)]);t=A_([0,cos(a),-sin(a)]);c=at('l_foot')*[0,1,1]+d*.10+t*.03;z=float(c[2]);o=[at('back:-.02:.66:.40'),('slab',pt(c),(.50,.035,.38),-(pi/2+a),'frame'),('box',(0,.335,.10),(.40,.07,.34),'pad'),('box',(0,.16,.05),(.08,.30,.08),'frame'),('box',(0,.05,.45),(.16,.10,1.9),'frame'),('box',(0,.02,-.45),(.6,.04,.07),'frame'),('box',(0,.02,1.38),(.6,.04,.07),'frame')]
    q=c-t*.30+d*.05;q0=q-d*float((q-[0,0,.38])@d);T=machines.T;o+=[('rod',pt(q0,d*-.02),pt(q0,d*.98),.024,'steel'),T(q-d*.13,q+d*.13,w=.09,h=.09),T(c+d*.03+t*.10,q+t*.02,w=.10,h=.07),T(q0*[1,0,1]+[0,.05,0],q0+d*0,w=.07,h=.07),T((0,.05,float((q0+d*.96)[2])),q0+d*.96,w=.07,h=.07)]
    e=c+d*.10;o+=[('rod',pt(e,(-.40,0,0)),pt(e,(.40,0,0)),.02,'steel')]+[('rod',pt(e,(s_*.33,0,0)),pt(e,(s_*.39,0,0)),.16,'plate') for s_ in(1,-1)]
    return o+[('rod',(s_*.29,.46,-.04),(s_*.29,.46,.16),.014,'steel') for s_ in(1,-1)]+[('rod',(s_*.29,.46,.0),(s_*.05,.30,.05),.014,'frame') for s_ in(1,-1)]
like('horizontal-leg-press','leg_press',hlp_gear,hlp,lying=-.5)
like('decline-bench-press','decline_bench',lambda k,at:decl(k,at)+db(k,at),mod(f('decline_bench'),hand=lambda g,k,x,y,z,t=IN,**kw:g.hand(.22+.18*k,y,z,t,**kw)))
like('smith-machine-decline-bench-press','decline_bench',lambda k,at:[o for o in decl(k,at) if not(o[0]=='box' and abs(o[1][2]+.66)<.02)]+smith(at,-.36),mod(f('decline_bench'),hand=lambda g,k,x,y,z,t=IN,**kw:g.hand(.40,y,-.36,t,**kw)))
def front_cable(y,z,x=0.):return lambda k,at:handles(at,(0,1,0),.055)+[strap(mid(at)+A_([0,0,.05]),(x,y,z),.004)]+[strap(grip(at,q),mid(at)+A_([0,0,.05]),.006) for q in 'lr']+pulley((x,y,z))+stack(x,z+.14,.40*k)
P('kneeling-cable-row',merge(KNEEL,dict(up=(0,.97,.22),b=dict(T=(.12,-.93,.36),S=(0,0,-1),F=(0,-.25,-1),A=(.05,-.45,.90),B=(-.12,-.15,1),N=(0,1,0),back=.15,lift=.0))),dict(up=(0,1,-.04),b=dict(A=(.22,-.88,-.46),B=(-.18,.0,1),back=-.25)),gear=front_cable(.80,1.10),view=110,flat=False)
like('wide-grip-seated-cable-row','seated_row',lambda k,at:(lambda c:[bar((0,*c[1:]),.52),strap((0,float(c[1]),float(c[2])),(0,.72,1.14),.004)])(at('fist_l')[0])+gear_of('seated_row')(k,at)[4:],mod(f('seated_row'),hand=lambda g,k,x,y,z,t,**kw:g.hand(.40,y+.03,z-.02+.05*k,IN,**kw),elbow=el(.8,-.5,-.6)))
def sitm(y=.545,**b):return dict(firm=True,y=y,z=0,up=UPR,b=dict(dict(T=(.16,-.04,1),foot=(.18,.08,.40),F=(.15,-.36,.92)),**b))
def back_pad(k,at):
    h=(at('l_upleg')+at('r_upleg'))/2;n=(at('l_uparm')+at('r_uparm'))/2;u=(n-h)/np.linalg.norm(n-h);f_=np.cross(A_([1.,0,0]),u);e=h*[0,1,1]+[0,0,-.04];w=h-f_*.185-e;w=w*[0,1,1];c=e+w+u*(-(w@u)+((w@u)**2-w@w+.38**2)**.5);o=[('rod',pt(c,(-.22,0,0)),pt(c,(.22,0,0)),.06,'pad')]
    for s_ in(1,-1):o+=[('rod',pt(c,(s_*.22,0,0)),(s_*.30,float(h[1]),float(h[2])-.04),.02,'frame'),('box',(s_*.33,.28,-.04),(.06,.56,.07),'frame'),('box',(s_*.33,.03,.0),(.06,.06,.7),'frame')]
    return seat_at(.412,-.16,.20)+o+machines.cabinet(0,-.70,.28*k,1.45,back=-1)
seat_at=lambda y,z0=-.16,z1=.24:machines.seat(None,z0,z1,y=y)
P('machine-back-extension',merge(sitm(own=1,A=(.30,-.80,.52),B=(-.86,.42,.28),H=(-.9,.3,.1),N=(0,1,.2)),dict(up=(0,.72,.70),bend=.15,look=(0,.85,.55))),dict(up=(0,.95,-.30),bend=0.,look=(0,1,-.1)),gear=back_pad,floor=None,view=70,main=['erectors'],help=['glutes'])
SAME['repdb-machine-chest-fly']='pec_deck'
def mte(g,k):preach(g,1.-.96*k,.13,(-.2,1,.3))
mte_gear=machines.triceps_machine
like('machine-triceps-extension','preacher_curl',mte_gear,mte,**ST('triceps'))
def donkey(k,at):
    h=(at('l_upleg')+at('r_upleg'))/2;y=float(h[1])+.175;z=float(h[2])+.02;p=(0,1.12,-.95);o=X.E['repdb-donkey-calf-raise']['gear'](k,at)+[('rod',(-.17,y,z),(.17,y,z),.055,'pad')]
    d=A_([y-p[1],z-p[2]]);d=d/np.linalg.norm(d)*.905
    for s_ in(1,-1):o+=[('rod',(s_*.17,y,z),(s_*.36,y,z),.018,'steel'),machines.T((s_*.34,p[1],p[2]),(s_*.34,p[1]+d[0],p[2]+d[1]),w=.045,h=.06),('box',(s_*.34,p[1]/2,p[2]),(.07,p[1],.07),'frame'),('box',(s_*.34,.03,-.1),(.07,.06,1.9),'frame'),('rod',(s_*.36,(y+p[1])/2,(z+p[2])/2),(s_*.43,(y+p[1])/2,(z+p[2])/2),.17,'plate')]
    return o+[('box',(0,.03,p[2]),(.75,.06,.07),'frame')]
like('plate-loaded-donkey-calf-raise','repdb-donkey-calf-raise',donkey)
def dip_plates(k,at):
    o=gear_of('repdb-seated-dip-machine')(k,at)
    for q,s_ in(('l',1),('r',-1)):m=machines.ARMS['dip_machine'].put(grip(at,q),s_)((.42,.86,-.30));o+=[('rod',pt(m),pt(m,(s_*.09,0,0)),.016,'steel'),('rod',pt(m,(s_*.03,0,0)),pt(m,(s_*.08,0,0)),.15,'plate')]
    return o
like('plate-loaded-seated-dip-machine','repdb-seated-dip-machine',dip_plates)
def half(fn):
    """Only the left side works, the right one stays at the start."""
    def h(g,k):fn(g,k);g.pelvis();fn(g.r,0.)
    return h
like('single-arm-machine-shoulder-press','machine_ohp',None,half(f('machine_ohp')),**L1)
def lat_plates(k,at):
    o=gear_of('lateral_raise_machine')(k,at)
    a=machines.ARMS['lateral_raise'];d=(a.start-a.axle)*[1,1,0];d=d/np.linalg.norm(d);n=A_([-d[1],d[0],0])
    for q,s_ in(('l',1),('r',-1)):c,e=a.put(at(q+'_lowarm'),s_)(a.axle,a.axle+n*.25);o+=[machines.T(c,e,w=.04,h=.05),('rod',pt(e,(0,0,-.09)),pt(e,(0,0,0)),.016,'steel'),('rod',pt(e,(0,0,-.07)),pt(e,(0,0,-.03)),.12,'plate')]
    return o
like('single-arm-plate-loaded-lateral-raise','lateral_raise_machine',lat_plates,half(f('lateral_raise_machine')),**L1)
like('single-leg-lying-leg-curl','lying_curl',None,half(f('lying_curl')),loose=True,**L1)
def sled(z,h=1.05,load=3):
    """A low sled with two poles and plates in the middle."""
    return [('box',(s_*.26,.05,z+.22),(.07,.10,1.0),'frame') for s_ in(1,-1)]+[('box',(0,.12,z+.30),(.50,.05,.50),'frame')]+[('rod',(s_*.24,.08,z),(s_*.24,h,z),.022,'steel') for s_ in(1,-1)]+[('rod',(0,.14,z+.32),(0,.62,z+.32),.022,'steel')]+[('rod',(0,.15+.06*i,z+.32),(0,.20+.06*i,z+.32),.21,'plate') for i in range(load)]
PSH=dict(up=(0,.52,.85),look=(0,.55,.83),b=dict(A=(.16,-.02,1),B=(-.05,.0,1),N=(0,1,0)),l=dict(T=(.04,-.42,.91),S=(0,-.66,-.75),F=(0,-.65,.76)),r=dict(T=(.04,-.66,-.75),S=(0,-.60,-.80),F=(0,-.95,.3)))
PSH2=dict(l=dict(T=(.04,-.92,.40),S=(0,-.55,-.83),F=(0,-.80,.6)),r=dict(T=(.04,-.80,.60),S=(0,-.15,-1),F=(0,-.6,-.8)))
P('sled-push',PSH,loop=RUNLOOP(PSH,PSH2),gear=lambda k,at:sled(float(mid(at)[2]),1.12),cycle=1.15,poses=37,view=72,flat=False,main=['quads','glutes'],help=['calves','hamstrings','front_delts'],room=1.3)
SLR=merge(STAND,dict(z=-.40,up=(0,.80,.60),look=(0,.95,.3),b=dict(T=(.16,-.30,.94),S=(.05,-.93,-.36),F=(.2,-.36,.92),A=(.04,-.62,.78),B=(-.05,-.45,.9),N=(0,1,0),back=.15)))
P('sled-row',SLR,dict(z=-.30,up=(0,.98,-.20),look=(0,1,.05),b=dict(T=(.14,-.80,.58),S=(.05,-.97,-.24),A=(.24,-.85,-.50),B=(-.05,.0,1),back=-.25)),gear=lambda k,at:sled(1.25-.22*k,.95)+[strap(grip(at,q),(s_*.24,.36,1.25-.22*k)) for q,s_ in(('l',1),('r',-1))]+handles(at,(0,1,0),.05),view=70,flat=False,main=['lats','mid_traps'],help=['rear_delts','biceps','quads'],room=1.3)
part('m')
# ---- cardio
def ring(y,z,R,r=.015,m='frame',x=0.,n=22):
    P_=[(x,y+R*cos(2*pi*i/n),z+R*sin(2*pi*i/n)) for i in range(n+1)];return [('rod',a,b_,r,m) for a,b_ in zip(P_,P_[1:])]
def walker(up=(0,1,.04)):
    a=dict(up=up,b=dict(N=(0,.1,1),H=None),l=dict(T=(.03,-.92,.38),S=(0,-.96,.26),F=(.05,.02,1),A=(.16,-.94,-.36),B=(.05,-.98,-.10)),r=dict(T=(.03,-.95,-.30),S=(0,-.86,-.50),F=(.02,-.80,.58),A=(.14,-.95,.26),B=(.0,-.80,.60)))
    b=dict(l=dict(T=(.02,-1,.05),S=(0,-1,-.10),F=(.05,-.36,.93),A=(.16,-1,-.06),B=(.05,-.98,.18)),r=dict(T=(.03,-.93,.36),S=(0,-.70,-.72),F=(.02,-.62,.78),A=(.16,-1,-.06),B=(.05,-.98,.18)))
    return a,b
WK,WK2=walker();CARD=dict(main=['quads','glutes','hamstrings','calves'],help=['hip_flexors'])
P('walking',WK,loop=RUNLOOP(WK,WK2),cycle=1.10,poses=37,view=52,flat=True,**CARD)
WI,WI2=walker((0,.99,.12));WI=merge(WI,dict(l=dict(T=(.03,-.80,.60),S=(0,-1,.05),F=(.05,-.14,1))));WI2=merge(WI2,dict(l=dict(T=(.02,-.98,.18),S=(0,-.98,-.20),F=(.05,-.20,.97)),r=dict(T=(.03,-.80,.60),S=(0,-.75,-.66))))
INC=.15;lifted_=lambda G,h:[(o[0],pt(A_(o[1])+[0,h,0]),*((pt(A_(o[2])+[0,h,0]),) if o[0]=='rod' else (o[2],)),*o[3:]) for o in G]
P('incline-treadmill-walk',WI,loop=RUNLOOP(WI,WI2),floor=lambda p:.235+sin(INC)*(.62+.20*(1-abs(cos(2*pi*p)))),gear=lambda k,at:lifted_(tread(k,at,INC),.22)+[('box',(s_*.33,.09,.65),(.06,.18,.10),'frame') for s_ in(1,-1)],cycle=1.15,poses=37,view=66,flat=True,**CARD,room=1.12)
def pedal_at(C,R,p,q):
    a=2*pi*(p+(0 if q=='l' else .5));return C[0]+R*cos(a),C[1]+R*sin(a)
def crank(C,R,k,w_=.10):
    o=[('rod',(-w_*.7,*C),(w_*.7,*C),.03,'steel'),('rod',(-.02,*C),(.02,*C),.095,'steel')]
    for q,s_ in(('l',1),('r',-1)):y,z=pedal_at(C,R,k,q);o+=[('rod',(s_*w_*.7,*C),(s_*w_*.7,y,z),.015,'steel'),('box',(s_*(w_*.7+.055),y,z),(.10,.025,.09),'plate')]
    return o
def cycling(C,R,hy,hz,up,hand,**k):
    """One round of the pedals in twelve steps."""
    d={}
    for j in range(12):
        o={}
        for q in 'lr':y,z=pedal_at(C,R,j/12,q);a=2*pi*(j/12+(0 if q=='l' else .5));t=.45+.25*cos(a+.8);o[q]=leg_to(hy,hz,dict(ball=(.125,y+.045,z+.0),F=(0,-t,.9)))
        d[j/12]=o
    return dict(firm=True,y=hy,z=hz,up=up,look=k.pop('look',(0,1,.2)),b=hand,**k),sorted(d.items())
def on_bike(id,C,R,hy,hz,up,hand,g,cyc=.85,arms=None,look=(0,1,.2),view=68,room=1.):
    a,L=cycling(C,R,hy,hz,up,hand,look=look)
    if arms:L=[(p,{q:{**d[q],**arms(p,q)} for q in 'lr'}) for p,d in L]
    P(id,a,loop=L,even=True,gear=lambda k,at:crank(C,R,k)+g(k,at),floor=None,cycle=cyc,poses=round(cyc*30)+1,view=view,flat=False,room=room,pedals=lambda k,q:pedal_at(C,R,even(k),q),main=['quads','glutes'],help=['hamstrings','calves'])      # one pose for each frame, or the wheels turn in uneven steps
def saddle(y,z,post_=None):return [('box',(0,y-.03,z-.03),(.17,.06,.17),'pad'),('box',(0,y-.03,z+.10),(.07,.05,.14),'pad')]+([('rod',(0,y-.06,z),post_,.022,'frame')] if post_ else [])
def road(k,at):
    y,z=grip(at)[1:];rb,cb=(0,.35,-.42),(0,.30,.06);h=(0,.86,.50);fw=(0,.35,.66);o=ring(.35,-.42,.33,.016,'plate')+ring(.35,.66,.33,.016,'plate')+saddle(.875,-.20,cb)
    st=(0,.80,-.165);o+=[('rod',cb,h,.022,'frame'),('rod',st,h,.018,'frame'),*[('rod',(s_*.012,*a[1:]),(s_*.045,*z[1:]),r_,'frame') for s_ in(1,-1) for a,z,r_ in((cb,rb,.010),(st,rb,.008),(h,fw,.012))],('rod',h,(0,.93,.49),.018,'frame'),('rod',(0,.93,.49),(0,float(y)+.01,.53),.016,'steel'),('rod',(-.17,float(y)+.01,.53),(.17,float(y)+.01,.53),.014,'steel')]+[('rod',(s_*.17,float(y)+.01,.53),(s_*.17,float(y),float(z)+.05),.017,'pad') for s_ in(1,-1)]
    for c in(rb,fw):
        for i in range(9):a=2*pi*(i/9+k);o.append(('rod',c,(0,c[1]+.32*cos(a),c[2]-.32*sin(a) if 0 else c[2]+.32*sin(a)),.0025,'steel'))
    return o
on_bike('cycling',(.30,.06),.165,.945,-.20,(0,.70,.71),dict(fist=(.17,1.00,.56),A=(.25,-.75,.6),N=(-.2,1,.2)),road,look=(0,.75,.66),room=1.22)
def spin(k,at):
    y,z=grip(at)[1:];turn=[('rod',(s_*.030,.36+.05*cos(a),.42+.05*sin(a)),(s_*.030,.36+.175*cos(a),.42+.175*sin(a)),.011,'plate') for s_ in(1,-1) for a in(2*pi*(i/5+k) for i in range(5))]      # shows that the flywheel turns
    return turn+saddle(.875,-.20,(0,.12,-.06))+ring(.36,.42,.21,.03,'plate')+[('rod',(-.025,.36,.42),(.025,.36,.42),.19,'steel'),('box',(0,.03,.12),(.12,.06,1.0),'frame'),('box',(0,.03,-.36),(.50,.06,.07),'frame'),('box',(0,.03,.60),(.50,.06,.07),'frame'),('rod',(0,.05,.10),(0,.34,.08),.045,'frame'),('rod',(0,.30,.08),(0,1.06,.48),.03,'frame'),('box',(0,1.22,.56),(.20,.14,.03),'plate'),('rod',(0,1.06,.48),(0,1.18,.55),.02,'frame'),('rod',(-.20,1.06,.48),(.20,1.06,.48),.014,'steel')]+[('rod',(s_*.20,1.06,.48),pt(grip(at,q),(0,.02,.03)),.016,'pad') for q,s_ in(('l',1),('r',-1))]
on_bike('stationary-bike',(.30,.06),.165,.945,-.20,(0,.95,.31),dict(fist=(.20,1.09,.40),A=(.25,-.85,.5),N=(-.2,1,.1)),spin,room=1.12)
AIR=lambda p,q:dict(fist=(lambda z:(.24,.34+(.85**2-(z-.22)**2)**.5,z))(.345-.12*cos(2*pi*(p+(0 if q=='l' else .5)))),A=(.35,-.9,.05))
def fan(k,at):
    o=saddle(.875,-.20,(0,.12,-.14))+ring(.46,.62,.36,.022,'frame')+[('box',(0,.03,.15),(.12,.06,1.3),'frame'),('box',(0,.03,-.46),(.55,.06,.07),'frame'),('box',(0,.03,.78),(.55,.06,.07),'frame'),('rod',(0,.05,.12),(0,.36,.06),.045,'frame'),('rod',(-.03,.46,.62),(.03,.46,.62),.06,'plate'),('rod',(0,.06,.62),(0,.12,.62),.04,'frame')]
    for i in range(8):a=2*pi*(i/8+k*.5);o.append(('rod',(0,.46+.05*cos(a),.62+.05*sin(a)),(0,.46+.325*cos(a),.62+.325*sin(a)),.007,'plate'))
    for q,s_ in(('l',1),('r',-1)):c=grip(at,q);b_=A_([s_*.19,.34,.22]);o+=[('rod',pt(c,(0,-.05,0)),pt(c,(0,.09,.0)),.017,'pad'),('rod',pt(b_),pt(b_+(c-b_)/np.linalg.norm(c-b_)*.80),.016,'steel')]
    return o+[('box',(0,1.22,.44),(.20,.13,.03),'plate'),('rod',(0,.80,.55),(0,1.16,.45),.02,'frame')]
on_bike('air-bike',(.30,.06),.165,.945,-.20,(0,.97,.24),dict(N=(-.1,1,0)),fan,arms=AIR,room=1.15)
def cross_trainer(p,q):
    """Where the parts of one side are at the moment p of a turn: crank, back wheel and pedal of the long bar, and the foot, axle and top of the swinging handle, which a link of fixed length moves. All (height, depth)."""
    a=2*pi*(p+(0 if q=='l' else .5));C=A_([.42,.82]);c=C+A_([-sin(a),cos(a)])*.21;w=A_([.1875,c[1]-(1.08**2-(c[0]-.1875)**2)**.5]);v=A_([.92,.56]);b=w+(c-w)*.55
    e=b-v;d=np.linalg.norm(e);e=e/d;m=(d*d+.68**2-.424**2)/(2*d);s=(.68**2-m*m)**.5;n=v+e*m+A_([-e[1],e[0]])*s*SIDE;return dict(C=C,c=c,w=w,f=w+(c-w)/3,b=b,n=n,v=v,h=v+(v-n)*.47/.68)
SIDE=-1.
def ellip(p,q):m=cross_trainer(p,q);a=2*pi*(p+(0 if q=='l' else .5));f_,h=m['f'],m['h'];return leg_to(1.13,0,dict(foot=(.13,float(f_[0])+.095,float(f_[1])-.02),F=(.03,-.36-.18*max(0,-cos(a)),.92))),dict(fist=(.27,float(h[0]),float(h[1])),A=(.35,-.85,.2),N=(-.1,1,0))
EL=[(j/12,{q:{**ellip(j/12,q)[0],**ellip(j/12,q)[1]} for q in 'lr'}) for j in range(12)]
def ell(k,at):
    T=machines.T;o=[T((0,.045,-.72),(0,.045,1.00),w=.10,h=.07),T((0,.05,.84),(0,.45,.82),w=.05,h=.10),('rod',(-.05,.42,.82),(.05,.42,.82),.25,'plate'),('rod',(-.152,.42,.82),(.152,.42,.82),.022,'steel'),T((0,.05,.62),(0,.92,.56),(0,1.50,.66),w=.06,h=.08,bend=.2),('box',(0,1.55,.64),(.26,.18,.04),'plate'),('rod',(-.29,.92,.56),(.29,.92,.56),.018,'steel')]+machines.cross(-.62,.30)+machines.cross(.96,.30)
    for q,s_ in(('l',1),('r',-1)):
        m=cross_trainer(k,q);P_=lambda n,x:(s_*x,float(m[n][0]),float(m[n][1]));f_=P_('f',.13);h=at('fist_'+q)[0];u=A_([0,*(m['h']-m['v'])])/.47
        o+=[('rod',(s_*.205,.1375,-.62),(s_*.205,.1375,.14),.018,'steel'),T((s_*.205,.05,-.62),(s_*.205,.1375,-.62),w=.04,h=.05),T((s_*.205,.05,.12),(s_*.205,.1375,.12),w=.04,h=.05),T((0,.045,.12),(s_*.205,.045,.12),w=.06,h=.05)]
        o+=[('rod',P_('w',.19),P_('w',.22),.034,'iron'),T(P_('w',.205),P_('c',.205),w=.03,h=.05),('rod',P_('c',.19),P_('c',.23),.03,'iron'),T(P_('C',.165),P_('c',.165),w=.025,h=.05),('rod',P_('c',.15),P_('c',.205),.014,'steel'),('box',(f_[0],f_[1]+.02,f_[2]+.05),(.14,.03,.36),'grip')]
        o+=[('rod',P_('b',.21),P_('b',.265),.012,'steel'),T(P_('b',.245),P_('n',.245),w=.02,h=.035),('rod',P_('n',.235),P_('n',.29),.012,'steel'),T(P_('n',.275),P_('v',.275),P_('h',.275),w=.03,h=.045),('rod',pt(A_(P_('h',.27)),u*-.06),pt(A_(P_('h',.27)),u*.10),.018,'grip')]
    return o
P('elliptical-trainer',dict(firm=True,y=1.13,z=.0,up=(0,1,.10),look=(0,1,.1)),loop=EL,even=True,gear=ell,floor=None,cycle=1.2,poses=37,view=64,flat=False,main=['quads','glutes'],help=['hamstrings','calves','lats'],room=1.15)
RISE,RUNS=.19,.24
def stairs(p,q):
    p=(p+(0 if q=='l' else .5))%1.
    if p<.5:u=1-p/.5;y,z=.42+RISE*u,-.02+RUNS*u;h=0.
    else:u=(p-.5)/.5;u=u*u*(3-2*u);y,z=.42+RISE*u,-.02+RUNS*u;h=.13*sin(pi*(p-.5)/.5)
    return leg_to(1.20,-.02,dict(foot=(.12,y+h,z-.0),F=(.03,-.36-.25*(h/.13),.92)))
def steps_(k,at):
    o=[];f_=(2*k)%1.
    for i in range(-2,4):
        # every moment has the same number of parts: a step comes out of the housing at the top and sinks into the base at the bottom
        y,z=min(max(.42-.095+RISE*(i+1-f_),.06),1.),min(max(-.02+.04+RUNS*(i+1-f_),-.29),.93)
        o+=[('box',(0,y-.02,z),(.46,.04,.25),'plate'),('box',(0,y-RISE/2-.02,z+.12),(.46,RISE,.02),'frame')]
    o+=[('slab',(s_*.27,.33,.24),(.05,.09,1.15),-.67,'frame') for s_ in(1,-1)]+[('box',(0,.04,.33),(.66,.08,1.51),'frame'),('box',(0,.55,.935),(.56,1.0,.27),'frame'),('box',(0,1.60,.74),(.34,.24,.05),'plate'),('rod',(0,1.0,.86),(0,1.55,.76),.04,'frame')]
    for q,s_ in(('l',1),('r',-1)):o+=[('rod',(s_*.30,1.47,.62),(s_*.30,1.27,-.10),.018,'steel'),('rod',(s_*.30,1.27,-.10),(s_*.30,.45,.08),.018,'steel'),('rod',(s_*.30,1.47,.62),(s_*.27,1.0,.84),.018,'steel')]
    return o
P('stair-climber',dict(firm=True,y=1.20,z=-.02,up=(0,.98,.20),look=(0,1,.1),b=dict(fist=(.30,1.385,.31),A=(.4,-.85,.2),N=(-1,.2,.2))),loop=[(j/16,{q:stairs(j/16,q) for q in 'lr'}) for j in range(16)],even=True,gear=steps_,floor=None,cycle=1.5,poses=46,view=66,flat=False,main=['quads','glutes'],help=['hamstrings','calves'],room=1.18,enters=True)
RWF=dict(foot=(.11,.27,.42),F=(.03,.45,.89))
def rower(k,at):
    h=(at('l_upleg')+at('r_upleg'))/2;c=grip(at);z=float(h[2]);o=[('box',(0,z*0+.27,z-.02),(.30,.05,.26),'pad'),('box',(0,.225,-.05),(.07,.05,1.70),'frame'),('box',(0,.11,-.84),(.08,.22,.08),'frame'),('box',(0,.02,-.84),(.40,.04,.10),'frame'),('box',(0,.02,1.07),(.50,.04,.10),'frame'),('box',(0,.14,.93),(.08,.24,.30),'frame'),('rod',(-.05,.42,1.05),(.05,.42,1.05),.25,'frame'),('rod',(-.06,.42,1.05),(.06,.42,1.05),.10,'plate'),strap((0,*c[1:]),(0,.60,.87),.005),('rod',(-.24,*c[1:]),(.24,*c[1:]),.016,'pad'),('rod',(0,.60,.87),(0,.98,.81),.018,'frame'),('box',(0,1.03,.80),(.20,.14,.03),'plate')]
    return o+[('slab',(s_*.11,.23,.52),(.11,.02,.30),-.95+.0,'plate') for s_ in(1,-1)]
P('rowing-machine',dict(firm=True,y=.385,z=.0,up=(0,.88,.47),bend=.1,look=(0,1,.1),b=dict(leg_to(.385,.0,RWF),fist=(.13,.68,.72),A=(.05,-.45,.9),N=(-1,0,0))),dict(z=-.35,up=(0,.93,-.36),bend=0.,look=(0,1,-.1),b=dict(leg_to(.385,-.35,RWF),fist=(.15,.66,-.20),A=(.45,-.70,-.55),back=-.2)),via=[(.55,dict(z=-.35,up=(0,.96,.28),b=dict(leg_to(.385,-.35,RWF),fist=(.13,.64,.34))))],gear=rower,floor=None,view=72,flat=False,work=1.0,back=1.5,hold=.1,rest=.1,main=['lats','quads','mid_traps'],help=['glutes','hamstrings','biceps','erectors'],room=1.25,near=45)
def ski(k,at):
    o=[('box',(0,1.12,.72),(.16,2.24,.09),'frame'),('box',(0,.03,.55),(.60,.06,.80),'frame'),('rod',(-.06,.44,.62),(.06,.44,.62),.22,'frame'),('rod',(-.07,.44,.62),(.07,.44,.62),.09,'plate'),('box',(0,2.20,.62),(.42,.08,.20),'frame'),('box',(0,1.45,.65),(.20,.14,.03),'plate')]
    for q,s_ in(('l',1),('r',-1)):c,a=at('fist_'+q);o+=[strap(c,(s_*.16,2.18,.56),.005),('rod',pt(c,-a*.07),pt(c,a*.07),.017,'pad')]
    return o
P('ski-erg',merge(STAND,dict(z=-.02,up=(0,1,.05),look=(0,1,.15),b=dict(A=(.10,.78,.62),B=(-.02,1,.20),N=(-1,0,0),lift=.3))),dict(z=-.24,up=(0,.50,.86),bend=.25,look=(0,.4,.9),b=dict(T=(.10,-.80,.58),S=(.03,-.95,-.32),A=(.16,-.88,-.46),B=(.05,-.75,-.66),lift=0.)),via=[(.45,dict(z=-.12,up=(0,.86,.50),b=dict(A=(.16,-.45,.88),B=(-.02,.10,1),lift=0.)))],gear=ski,view=62,flat=False,work=.9,back=1.2,hold=.1,rest=.1,main=['lats','triceps'],help=['abs','rear_delts','quads'],room=1.15)
P('incline-plank-hold',dict(y=.55,z=.03,up=(0,.43,.90),look=(0,.3,1),b=dict(ball=(.09,.055,-.80),F=(0,-.90,.44),elbow=(.19,.485,.47),A=(.05,-1,.05),B=(-.25,.0,1),H=(-.1,0,1),N=(0,1,.1))),gear=lambda k,at:stool(.42,.60),view=62,floor=None,main=['abs'],help=['front_delts','obliques'])
part('n')
# ---- what lies on the floor and stays there (kit/ground.py)
ON={'90-90-hold':'seat knees feet','90-90-switch':'seat knees heels hands','lean-back-90-90-hold':'seat knees feet hands','butterfly-stretch':'seat feet','easy-pose':'seat l_feet','reclined-butterfly':'seat back head hands elbows feet','hero-pose':'knees toes',
    'camel-pose':'knees toes','fish-pose':'seat hands elbows head','seated-forward-fold':'seat heels! knees!','head-to-knee-pose':'seat l_heels! knees! r_feet','seated-spinal-twist':'seat l_feet r_heels l_hands','seated-straddle-stretch':'seat heels! knees! hands',
    'pigeon-stretch':'l_seat knees l_feet r_toes hands','lizard-stretch':'l_feet r_toes hands','kneeling-hip-flexor-stretch':'l_feet r_knees r_toes','half-kneeling-hip-flexor-rock':'l_feet r_knees r_toes','low-lunge':'l_feet r_knees r_toes','low-lunge-to-half-split':'l_heels r_knees r_toes hands',
    'kneeling-wrist-stretch':'hands knees toes','cat-stretch':'hands knees toes','cat-cow':'hands knees toes','childs-pose':'hands elbows knees toes head','puppy-pose':'hands elbows knees toes head','thread-the-needle-flow':'hands r_elbows knees! toes! head','thread-the-needle':'hands r_elbows knees! toes! head',
    'frog-stretch':'hands elbows knees feet','sphinx-pose':'hands elbows belly knees toes','cobra-stretch':'hands belly knees toes','upward-dog':'hands toes','downward-dog-to-upward-dog':'hands toes','dolphin-pose':'hands elbows feet','thoracic-bridge':'hands feet','crow-pose':'hands','plow-pose':'back head hands elbows toes',
    'heel-touches':'seat feet','supine-spinal-twist':'back head hands elbows knees feet','locust-pose':'belly'}
for i_,v_ in ON.items():X.E['repdb-'+i_]['on']=v_
# the same for other floor work: what should rest there, so that no foot, knee or hand floats
REST={'db_floor_press':'back head seat feet', 'repdb-floor-press':'back head seat feet', 'repdb-floor-ez-bar-press':'back head seat feet', 'repdb-kettlebell-floor-press':'back head seat feet', 'repdb-kettlebell-close-grip-floor-press':'back head seat feet', 'repdb-one-arm-kettlebell-floor-press':'back head seat feet',
    'repdb-warrior-two':'heels toes', 'repdb-triangle-pose':'heels toes', 'repdb-extended-side-angle':'heels toes', 'repdb-half-moon-pose':'hands l_heels l_toes',
    'repdb-side-lunge':'heels! toes', 'repdb-cossack-squat':'heels!', 'repdb-reverse-plank':'hands heels', 'repdb-reverse-plank-dips':'hands heels',
    'repdb-pilates-leg-pull-back':'hands heels', 'repdb-reverse-tabletop-hold':'hands heels toes', 'repdb-reverse-tabletop-hip-pulses':'hands heels toes', 'repdb-crab-dips':'hands heels toes',
    'repdb-pilates-leg-pull-front':'hands toes', 'repdb-spiderman-push-up':'hands toes', 'repdb-bear-plank-hold':'hands toes', 'repdb-single-arm-plank':'hands toes',
    'repdb-mountain-climbers':'hands! toes', 'repdb-pike-push-ups':'hands! toes', 'repdb-downward-dog-knee-tuck':'hands! l_toes! r_toes',
    'repdb-inchworm':'hands toes', 'repdb-downward-dog-to-low-lunge':'hands l_heels l_toes r_toes', 'repdb-worlds-greatest-stretch':'hands l_heels l_toes r_toes',
    'repdb-bird-dog-hold':'r_hands l_knees l_toes', 'repdb-fire-hydrant':'hands! r_knees! r_toes! l_knees l_toes', 'repdb-banded-fire-hydrant':'hands! r_knees! r_toes! l_knees l_toes', 'repdb-glute-kickback':'hands! r_knees! r_toes! l_knees l_toes',
    'repdb-glute-kickback-hold':'hands! r_knees! r_toes! l_knees l_toes', 'repdb-sit-ups':'seat heels toes', 'repdb-v-sit':'seat hands heels', 'repdb-cow-face-pose':'seat feet',
    'repdb-supported-shoulderstand':'back head hands elbows', 'repdb-pilates-roll-over':'back head hands elbows', 'prone_back_extension':'belly knees toes', 'prone_w':'belly knees toes',
    'repdb-bench-couch-stretch':'r_knees r_toes l_heels l_toes', 'repdb-bench-chest-stretch':'r_knees r_toes l_heels l_toes', 'repdb-pilates-saw':'seat heels! knees!',
    'repdb-pilates-spine-stretch-forward':'seat heels', 'repdb-pilates-spine-twist':'seat heels', 'repdb-banded-ankle-stretch':'seat heels', 'repdb-banded-hamstring-stretch':'seat back head elbows r_heels',
    'repdb-banded-it-band-stretch':'seat back head elbows r_heels', 'repdb-banded-adductor-stretch':'seat back head elbows r_heels', 'repdb-banded-figure-4-stretch':'seat back head elbows', 'repdb-banded-calf-stretch':'seat back head elbows',
    'repdb-trx-side-plank':'r_hands r_elbows', 'repdb-cross-body-crunch':'seat heels! toes! elbows back', 'repdb-savasana':'back head seat heels hands elbows',
    'repdb-six-inch-hold':'back head seat hands elbows', 'repdb-lying-leg-raise':'back head seat hands elbows', 'repdb-flutter-kicks':'back head seat hands elbows', 'repdb-scissor-kicks':'back head seat hands elbows',
    'repdb-reverse-crunches':'back head hands elbows', 'repdb-wall-hamstring-stretch':'back head seat hands elbows heels', 'repdb-legs-up-the-wall':'back head seat hands elbows heels', 'cable_crunch':'knees toes',
    'repdb-nordic-hamstring-curl':'knees toes', 'repdb-reverse-nordic-curl':'knees toes', 'repdb-kneeling-cable-row':'knees toes', 'repdb-banded-kneeling-hip-thrust':'knees toes',
    'repdb-ab-wheel-rollout':'knees toes', 'repdb-barbell-ab-rollout':'knees toes', 'repdb-bench-childs-pose':'knees toes', 'repdb-bench-lat-stretch':'knees toes',
    'repdb-pilates-kneeling-side-kick':'knees toes', 'repdb-knee-push-ups':'hands knees', 'repdb-glute-bridge-hold':'back head hands feet', 'repdb-single-leg-glute-bridge-hold':'back head hands feet',
    'repdb-one-arm-kettlebell-floor-glute-bridge-press':'back head hands feet', 'glute_bridge':'back head hands feet', 'plank':'hands elbows toes', 'repdb-copenhagen-plank':'r_hands',
    'repdb-copenhagen-plank-raises':'r_hands', 'repdb-bent-knee-copenhagen-raises':'r_hands'}
for i_,v_ in REST.items():X.E[i_]['on']=v_
