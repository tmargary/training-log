"""Gym machines, put together the way real ones are: a frame of bent tubes that carries everything, upholstered pads, levers that turn on a hub, weights in a tower.

Every function takes the place of the plain equipment of the same name in exercises.py. Lengths in metres; the figure faces +z and +x is its left."""
import numpy as np
from numpy import sin,cos,pi
import exercises as X
from exercises import pt,handles,U,F_
from levers import ARMS
A=np.array;S2=(1,-1)
def T(*p,w=.05,h=.08,bend=.10,m='frame'):return('pipe',tuple(pt(q) for q in p),(w,h),bend,m)      # square tube; w = side to side, h = the other way
def R(*p,r=.016,bend=.05,m='steel'):return('pipe',tuple(pt(q) for q in p),r,bend,m)                 # round tube
def rod(a,b,r,m):return('rod',pt(a),pt(b),r,m)
def cross(z,x=.30,y=.035,w=.08,h=.055):
    """A foot of the frame, across, with rubber ends."""
    return[T((-x,y,z),(x,y,z),w=w,h=h)]+[('box',(s*x,y-.004,z),(.05,h+.006,w+.010),'grip') for s in S2]
def hub(p,axis=(1,0,0),r=.050,half=.035):
    """Housing of a bearing with a steel bolt."""
    p,a=A(p,float),A(axis,float);return[rod(p-a*half,p+a*half,r,'iron'),rod(p-a*(half+.008),p+a*(half+.008),r*.42,'steel')]
def held(c,axis,lo,hi,r=.0165):
    """Rubber grip on a steel end."""
    a=A(axis,float);return[rod(c+a*lo,c+a*hi,r,'grip')]
def cabinet(x,z,lift,h=1.45,along='x',n=14,back=0):
    """Weight tower: two uprights joined at the top, guide rods, a stack of plates of which the upper ones go up, and a cover. along = the direction of its width; back = the side of the cover."""
    L=(lambda a,y,b:(x+a,y,z+b)) if along=='x' else (lambda a,y,b:(x+b,y,z+a));Q=lambda a,y,b:(a,y,b) if along=='x' else (b,y,a);w=.185;o=[('pipe',(L(-w,.03,0),L(-w,h,0),L(w,h,0),L(w,.03,0)),(.10,.045),.09,'frame')]
    for s in S2:o+=[('box',L(s*w,.025,0),Q(.07,.05,.42),'frame'),rod(L(s*.075,.06,0),L(s*.075,h-.03,0),.0085,'steel')]
    o+=[('box',L(0,.07,0),Q(.31,.05,.12),'frame')]
    for i in range(n):up=max(0.,float(lift)) if i>=n//2-1 else 0.;o.append(('box',L(0,.113+.0305*i+up,0),Q(.27,.027,.105),'iron'))
    t=.113+.0305*(n-1)+max(0.,float(lift));o+=[rod(L(0,t,0),L(0,t+.07,0),.012,'steel'),rod(L(0,t+.06,0),L(0,h-.04,0),.004,'cable')]
    if back:o.append(('box',L(0,h*.5+.03,back*.085),Q(.33,h-.16,.012),'cover'))
    return o
def pulley(p,col=None):
    """Wheel in a fork, on a sleeve that slides along the column (col = the middle of the column)."""
    p=A(p,float);c=p+[0,0,.14*(1 if p[2]>=0 else -1)] if col is None else A(col,float);d=c-p;d[1]=0;L=np.linalg.norm(d);d=d/L;a=np.cross([0,1,0],d);o=[rod(p-a*.011,p+a*.011,.048,'iron'),rod(p-a*.026,p+a*.026,.013,'steel')]
    for s in S2:o.append(('pipe',(pt(p-d*.012,a*s*.019),pt(p+d*(L-.05),a*s*.019)),(.008,.05),.0,'frame'))
    return o+[('box',pt(c),(.125,.17,.135),'iron')]
def hanging(p,col,top=2.2):
    """Wheel at the end of an arm that reaches from the top of the column over the figure."""
    p,c=A(p,float),A(col,float);a=np.cross([0,1,0],d:=(c-p)*[1,0,1]/np.linalg.norm((c-p)*[1,0,1]));return[rod(p-a*.011+[0,.0,0],p+a*.011,.048,'iron'),rod(p-a*.03,p+a*.03,.013,'steel'),('pipe',(pt(p-d*.10,(0,.075,0)),(float(c[0]),float(p[1])+.075,float(c[2]))),(.06,.09),.1,'frame')]+[('pipe',(pt(p,a*s*.022,(0,-.01,0)),pt(p,a*s*.022,(0,.06,0))),(.05,.008) if abs(a[0])<.5 else (.008,.05),0.,'frame') for s in S2]
def stack(x,z,lift,y0=.12,top=2.12):
    """Cable station: a column for the pulley and the weight tower behind it, seen from the figure."""
    s=1 if z>=0 else -1;return[('pipe',((x,.03,z),(x,top,z)),(.09,.075),0.,'frame'),('box',(x,.03,z+s*.06),(.10,.055,.62),'frame')]+X.cross_(z-s*.20,x)+[T((x,top-.05,z),(x,top-.05,z+s*.24),w=.07,h=.07)]+cabinet(x,z+s*.25,max(0.,float(lift)),top)
def cross_(z,x):return[('pipe',((x-.25,.035,z),(x+.25,.035,z)),(.08,.055),0.,'frame')]+[('box',(x+s*.25,.031,z),(.05,.061,.09),'grip') for s in S2]
X.cross_=cross_
def seat(at,z0=-.16,z1=.24,w=.42,back=None,y=None):
    """Seat on a post, with the long foot of the machine under it. back = where a pad for the back ends, so that a bent tube can carry it."""
    s=at('seat') if y is None else y;o=[('box',(0,s-.042,(z0+z1)/2),(w,.084,z1-z0),'pad'),('box',(0,s-.092,(z0+z1)/2),(w*.62,.018,(z1-z0)*.72),'frame'),T((0,.05,.03),(0,s-.09,.03),w=.08,h=.10),rod((-.001,s-.20,.03),(.075,s-.20,.03),.016,'steel'),T((0,.045,.27),(0,.045,-.36),w=.08,h=.07)]
    return o+cross(.25,.26)+cross(-.36,.30)
def backed(at,spec='back:.02:.66:.38',z=-.36,top=None):
    """Pad for the back and the bent tube that carries it from the floor."""
    p=at(spec);c,a,h=A(p[1]),p[3],p[2][1];u=A([0,cos(a),sin(a)]);n=A([0,sin(-a),cos(a)]);b=c-n*.075;lo,hi=b-u*h*.30,b+u*h*.34;return[p,('slab',pt(c-n*.042),(p[2][0]*.6,h*.72,.018),a,'frame'),T((0,.05,z),(0,max(.14,float(lo[1])*.62),min(z,float(lo[2])-.02)),lo,hi,w=.07,h=.09,bend=.16)]
def side_grips(at,k=1.,seat_y=.55):
    """Handles beside the seat."""
    o=[]
    for s in S2:c=at('fist_'+('l' if s>0 else 'r'))[0];x=float(c[0]);y,z=float(c[1]),float(c[2]);o+=[R((s*.16,seat_y-.10,z-.13),(x,seat_y-.10,z-.13),(x,y,z-.13),(x,y,z+.095),r=.0135,bend=.035)]+held(A([x,y,z]),(0,0,1),-.075,.085)
    return o
def leg_machine(at,k,pivot,roller,reach,extra=()):
    """Leg extension and leg curl: a lever beside the knees, on the far side, with a foam roller across both legs."""
    x=-.30;v=A([x,pivot[0],pivot[1]]);p=A([x,*roller]);d=(p-v)/np.linalg.norm(p-v);o=[rod((-.215,p[1],p[2]),(.215,p[1],p[2]),.050,'pad'),rod((-.30,p[1],p[2]),(.232,p[1],p[2]),.012,'steel'),T(v-d*.10,v+d*.05,p,w=.035,h=.065,bend=.02)]+hub(v+[-.0,0,0],r=.075,half=.040)
    o+=[T((-.375,.05,-.10),(-.375,float(v[1])-.16,-.02),(-.375,float(v[1]),float(v[2])),w=.05,h=.08,bend=.14),rod((-.375,v[1],v[2]),(-.33,v[1],v[2]),.045,'frame'),T((-.375,.045,-.10),(0,.045,-.10),w=.08,h=.06)]
    return o+cabinet(-.60,-.10,.30*reach,1.42,along='z',back=-1)+[T((-.60,.045,-.10),(-.375,.045,-.10),w=.08,h=.06)]+list(extra)
def leg_extension_gear(k,at):
    a=ARMS['leg_extension'];d=A([0,-cos(.05),sin(.05)]);n=A([0,sin(.05),cos(.05)]);p=a.put(at('l_foot'))(a.axle+d*.37+n*.108);s=at('seat');return seat(at,-.14,.35)+backed(at)+side_grips(at,k,s)+leg_machine(at,k,a.axle[1:],p[1:],k)
def leg_curl_gear(k,at):
    v=A([0,.60,.42]);c=at('l_foot')*[0,1,1];u=(c-v)/np.linalg.norm(c-v);n=A([0,-u[2],u[1]]);n=n if n@A([0,-1,-1])>0 else -n;p=c-u*.05+n*.098;s=at('seat');y=at('knee')+.040
    hold=[rod((-.20,y,.315),(.20,y,.315),.050,'pad'),rod((-.31,y,.315),(.215,y,.315),.012,'steel'),T((-.345,.63,.40),(-.345,y+.02,.375),(-.345,y,.315),(-.30,y,.315),w=.03,h=.05,bend=.03)]
    return seat(at,-.16,.16)+backed(at)+side_grips(at,k,s)+leg_machine(at,k,(.60,.42),p[1:],k,hold)
def seated_calf_gear(k,at):
    """The lever turns in front, near the floor plate, and reaches over the knees; pads on the thighs, weight plates on both sides of the lever."""
    a=ARMS['seated_calf'];n=at('l_lowleg');p=a.put((0,float(n[1])+.120,float(n[2])-.070));c=p(a.start);y,z=float(c[1]),float(c[2]);o=seat(at,-.17,.20,.40)
    for s in S2:q=A([s*.115,0,0]);o+=[rod(c+q-[.090,0,0],c+q+[.090,0,0],.052,'pad')]
    g=y+.080;o+=[rod(c-[.215,0,0],c+[.215,0,0],.013,'steel'),R((-.225,y-.0,z),(-.225,g,z+.02),(.225,g,z+.02),(.225,y-.0,z),r=.0135,bend=.04)]+held(A([.145,g,z+.02]),(1,0,0),-.055,.06)+held(A([-.145,g,z+.02]),(1,0,0),-.06,.055)
    o+=[T(*p((0,.71,1.00),(0,.83,.86),(0,.80,.48),(0,.665,.355)),w=.05,h=.075,bend=.12)]+hub(a.axle,r=.055,half=.045);w=p((0,.86,.74))
    o+=[rod(w-[.30,0,0],w+[.30,0,0],.024,'steel')]
    for s in S2:o+=[rod(w+[s*.075,0,0],w+[s*.120,0,0],.175,'plate'),rod(w+[s*.125,0,0],w+[s*.160,0,0],.130,'plate')]
    o+=[T((0,.045,.25),(0,.045,1.14),w=.08,h=.07),T((-.045,.05,1.00),(-.045,.74,1.00),w=.022,h=.10),T((.045,.05,1.00),(.045,.74,1.00),w=.022,h=.10)]+cross(1.12,.30)
    # foot plate: a rubber edge for the balls of the feet
    return o+[('box',(0,.082,.545),(.50,.030,.20),'grip'),T((-.20,.04,.545),(.20,.04,.545),w=.12,h=.055)]
H=lambda at,s:A(at('fist_'+('l' if s>0 else 'r'))[0],float)
def side_lift(k,z=-.10,h=1.42):return cabinet(-.60,z,.30*k,h,along='z',back=-1)
def beam(z,y,to,r=.0):
    """Arm from the weight tower at z to the place where the levers turn."""
    d=1 if to>z else -1;return[T((0,y-.02,z),(0,y,to),w=.09,h=.08)]
def grip_on(c,axis,lo=-.07,hi=.07,steel=.02):
    a=A(axis,float);a=a/np.linalg.norm(a);return[rod(c+a*(lo-steel),c+a*(hi+steel),.0135,'steel'),rod(c+a*lo,c+a*hi,.0165,'grip')]
def discs(c,s,r=.18,n=2,first=.03):
    """Weight plates on a steel peg that points outwards."""
    c=A(c,float);o=[rod(c,c+[s*(first+.05*n+.05),0,0],.024,'steel')]
    for i in range(n):o.append(rod(c+[s*(first+i*.05),0,0],c+[s*(first+i*.05+.042),0,0],r*(1 if i==0 else .78),'plate'))
    return o
def single_leg(k,at):
    o=leg_extension_gear(k,at);return[('rod',(.02,*q[1][1:]),(.215,*q[2][1:]),*q[3:]) if q[0]=='rod' and q[-1]=='pad' else q for q in o]
def machine_press_gear(k,at):
    a=ARMS['machine_press'];o=seat(at)+backed(at,'back:.02:.70:.36')+cabinet(0,-.66,.28*k,1.95,back=-1)+[T((0,1.80,-.66),(0,1.80,.05),w=.09,h=.08),T((-.42,1.80,.05),(.42,1.80,.05),w=.07,h=.07)]
    for s in S2:p=a.put(H(at,s),s);o+=hub(p(a.axle),r=.055)+[T(*p((.46,1.80,.05),(.46,1.36,-.02),(.46,1.05,.12),(.46,.885,.16)),w=.04,h=.065,bend=.18),rod(*p((.38,.937,.16),(.46,.937,.16)),.0135,'steel')]+grip_on(p(a.start),(1,0,0),-.065,.065)
    return o
def machine_ohp_gear(k,at):
    a=ARMS['machine_ohp'];o=seat(at)+backed(at,'back:.02:.72:.36')+cabinet(0,-.88,.26*k,1.75,back=-1)+[T((0,1.30,-.88),(0,1.30,-.62),w=.09,h=.08),T((-.46,1.30,-.62),(.46,1.30,-.62),w=.08,h=.08),T((0,.045,-.36),(0,.045,-.88),w=.08,h=.06)]
    for s in S2:p=a.put(H(at,s),s);o+=hub(p(a.axle),r=.055)+[T(*p((.50,1.30,-.62),(.50,1.12,-.22),(.50,1.172,.115)),w=.04,h=.065,bend=.18),rod(*p((.39,1.172,.08),(.50,1.172,.08)),.0135,'steel')]+grip_on(p(a.start),(1,0,0),-.065,.065)
    return o
def machine_row_gear(k,at):
    a=ARMS['machine_row'];p=at('chest:.17:.48:.26');q=A(p[1]);o=seat(at,-.2,.18)+[p,T((0,.05,.36),(0,.05,.60),(0,float(q[1])-.16,.56),q+[0,0,.05],w=.07,h=.08,bend=.14)]+cabinet(0,1.02,.33*k,1.45,back=1)+[T((0,.05,.55),(0,.05,1.0),w=.08,h=.07),T((-.38,.045,.78),(.38,.045,.78),w=.08,h=.06)]
    for s in S2:
        r=a.put(H(at,s),s);o+=[T((s*.43,.045,.80),(s*.43,.045,.46),w=.05,h=.07),T((s*.43,.05,.52),(s*.43,.20,.52),w=.05,h=.08)]+hub(r(a.axle),r=.05)+[T(*r((.38,.15,.52),(.38,.62,.56),(.235,.80,.66),(.235,.955,.66)),w=.04,h=.06,bend=.12),R(*r((.235,.870,.58),(.235,.870,.655),(.235,1.025,.655),(.235,1.025,.58)),r=.012,bend=.03)]+grip_on(r(a.start),r.way((0,1,.19)),-.055,.055,.01)
    return o
def butterfly(k,at,back):
    """Pec deck, forwards or backwards: both arms turn on an axle above the head."""
    a=ARMS['pec_deck' if back else 'rev_pec'];ax,_,az=a.axle;hx,hy,hz=a.start;z=-.64 if back else .84;o=seat(at) if back else seat(at,-.2,.16);y=1.86;o+=cabinet(0,z,.30*k,y+.10,back=-1 if back else 1)+beam(z,y,az)+[('box',(0,y-.02,az),(.44,.10,.12),'frame')]
    if back:o+=backed(at,'back:.02:.64:.32')
    else:p=at('chest:.18:.50:.24');q=A(p[1]);o+=[p,T((0,.05,.26),(0,.05,.52),(0,float(q[1])-.16,.50),q+[0,0,.05],w=.07,h=.08,bend=.14),T((0,.05,.45),(0,.05,.82),w=.08,h=.07)]
    for s in S2:p=a.put(H(at,s),s);o+=[rod(*p((ax,1.75,az),(ax,1.87,az)),.05,'iron'),T(*p((ax,1.77,az),(hx,1.77,hz),(hx,hy+.10,hz)),w=.045,h=.06,bend=.13)]+grip_on(p(a.start),(0,1,0),-.07,.08)
    return o
pec_deck_gear=lambda k,at:butterfly(k,at,True)
rev_pec_gear=lambda k,at:butterfly(k,at,False)
def plate_arms(at,arm,way,peg,r=.19,out=.13,grip=(1,0,0)):
    """Levers of a machine that is loaded with plates: way = the bends between the axle and the handle, peg = where the plates hang."""
    a=ARMS[arm];o=[];e=a.start+[out,0,0]
    for s in S2:p=a.put(H(at,s),s);o+=hub(p(a.axle),r=.055)+[T(p(a.axle),*[p(q) for q in way],p(e),w=.045,h=.07,bend=.16)]+([rod(*p(a.start+[.06,0,0],e),.0135,'steel')] if out>.02 else [])+grip_on(p(a.start),grip,-.065,.065)+discs(p(peg),s,r)
    return o
def yoke(x,z,y,lean=.12,front=0.):
    """Two uprights that carry the hubs, on runners along the floor."""
    o=[T((-x,.045,z-lean),(x,.045,z-lean),w=.08,h=.06)]
    for s in S2:o+=[T((s*x,.045,front),(s*x,.045,z-lean),(s*x,y,z),w=.06,h=.08,bend=.16),('box',(s*x,.04,front),(.07,.07,.06),'grip')]
    return o
iso_lateral_press_gear=lambda k,at:X.flat_bench(at('under'),.10,-.86)+plate_arms(at,'iso_press',[(.50,.85,-.76)],(.54,.83,-.84),.18)+yoke(.46,-1.18,.76,.10,-.45)+[T((0,.03,-.74),(0,.03,-1.28),w=.07,h=.05)]
incline_machine_gear=lambda k,at:seat(at,-.14,.24)+backed(at,'back:.05:.74:.36')+plate_arms(at,'incline_machine',[(.54,1.34,-.40),(.50,1.02,-.16)],(.54,1.36,-.42))+yoke(.48,-.62,1.64,.10,.10)+[T((0,.045,-.30),(0,.045,-.74),w=.08,h=.06),T((-.48,1.60,-.63),(.48,1.60,-.63),w=.06,h=.06)]
def machine_shrug_gear(k,at):
    a=ARMS['shrug_machine'];o=yoke(.36,-.72,.76,.10,.18)+[('box',(0,.012,.02),(.64,.024,.50),'grip')]
    for s in S2:p=a.put(H(at,s),s);o+=hub(p(a.axle),r=.055)+[T(*p((.42,.76,-.72),(.42,.80,-.20),(.29,.834,-.09)),w=.045,h=.07,bend=.12)]+grip_on(p(a.start),(0,0,1),-.075,.075)+discs(p((.42,.782,-.44)),s,.19)
    return o
def lying_curl_gear(k,at):
    a=ARMS['lying_curl'];y=at('under');f=at('l_foot');v=A([0,sin(.10),-cos(.10)]);n=A([0,cos(.10),sin(.10)]);e=a.axle*[0,1,1];q=a.put(f);x=A([-.30,0,0]);r=e+v*.36+n*.098;p=q(r);z=.30
    o=[('box',(0,y-.042,.28),(.42,.084,.74),'pad'),('box',(0,.555-.042,-.26),(.42,.084,.34),'pad'),T((0,.05,.52),(0,y-.10,.50),w=.08,h=.09),T((0,.05,-.20),(0,.46,-.20),w=.08,h=.09),T((0,y-.115,.60),(0,y-.115,.10),(0,.45,-.16),(0,.45,-.40),w=.09,h=.06,bend=.12),T((0,.045,.72),(0,.045,-.46),w=.08,h=.07)]+cross(.72,.30)+cross(-.46,.30)
    o+=[rod((-.215,p[1],p[2]),(.215,p[1],p[2]),.050,'pad'),rod((-.30,p[1],p[2]),(.232,p[1],p[2]),.012,'steel'),T(*q(e+x-v*.10,e+x+v*.05,r+x),w=.035,h=.065,bend=.02)]+hub(e+x,r=.075,half=.04)+[T((-.375,.05,-.20),(-.375,float(e[1])-.14,-.24),e+[-.375,0,0],w=.05,h=.08,bend=.14),T((-.60,.045,-.20),(0,.045,-.20),w=.08,h=.06)]+cabinet(-.62,-.05,.30*k,1.35,along='z',back=-1)
    for s in S2:c=H(at,s);a_,b,g=map(float,c);o+=[R((s*.14,y-.10,g-.06),(a_,y-.10,g-.0),(a_,b+.09,g),r=.0135,bend=.04)]+held(c,(0,1,0),-.07,.075)
    return o
def rails(b,u,L,x,foot=.42,back=-.0,top=None):
    """Two steel rails on a frame that stands on the floor."""
    o=[]
    for s in S2:q=A([s*x,0,0]);e=b+u*L;o+=[rod(b+q,e+q,.024,'steel'),T((s*x,.045,foot),(s*x,.045,float(e[2])),e+q+[0,-.02,0],w=.06,h=.09,bend=.14),T((s*x,.05,float(b[2])),b+q,w=.06,h=.08)]
    e=b+u*L;return o+[T(e-[x,.03,0],e+[x,-.03,0],w=.07,h=.07),T((-x,.045,foot),(x,.045,foot),w=.08,h=.06),T((-x,.045,float(e[2])),(x,.045,float(e[2])),w=.08,h=.06)]
def leg_press_gear(k,at):
    d=A([0,sin(.8),cos(.8)]);t=A([0,cos(.8),-sin(.8)]);c=at('l_foot')*[0,1,1]+d*.103+t*.06;h=A([0,.42,0]);X_=.36;b=h-t*.13+d*.30;L=1.10;p=at('back:-.02:.70:.42');a=p[3];pc=A(p[1]);n=A([0,sin(-a),cos(a)]);u=A([0,cos(a),sin(a)])
    o=[p,('slab',pt(pc-n*.045),(.30,.52,.018),a,'frame'),('slab',pt(c),(.60,.022,.44),-(pi/2+.8),'grip'),('slab',pt(c+d*.028),(.64,.030,.47),-(pi/2+.8),'frame')]
    for s in S2:q=A([s*X_,0,0]);e=c+d*.20;w=e-t*(float((e-b)@t));o+=[T(w-d*.17+q,w+d*.17+q,w=.075,h=.075),T(c+d*.03+q*.72+t*.12,e+q*.72+t*.02,w+q*.98,w=.05,h=.06,bend=.08)]+discs(w+t*.0+q+[s*.02,0,0],s,.21,2,.02)
    for s in S2:g=H(at,s);y,z=float(g[1]),float(g[2]);o+=[R((s*.16,.20,z-.12),(s*.31,.20,z-.12),(s*.31,y,z-.12),(s*.31,y,z+.10),r=.0135,bend=.04)]+held(A([s*.31,y,z]),(0,0,1),-.075,.085)
    lo=pc-n*.07-u*.22;o+=rails(b,d,L,X_,-.30)+[T((0,.045,-.30),(0,.045,.60),w=.08,h=.07),T((0,.05,.02),lo+[0,-.02,0],lo+u*.45,w=.07,h=.09,bend=.12),T((0,.05,-.30),(0,float((lo+u*.40)[1])-.0,float((lo+u*.40)[2])-.02),w=.06,h=.07)]
    return o
single_leg_press_gear=leg_press_gear
def sled(k,at,fall=.36):
    """The part of a hack squat that moves: pad for the back, pads on the shoulders, handles, and the foot plate, which stays."""
    a=.50;f,u=F_(a),U(a);p=at('live:back:.0:.66:.36');c=A(p[1]);o=[p,('slab',pt(c-f*.045),(.30,.60,.018),p[3],'frame'),('slab',(0,.185,.50),(.66,.022,.46),-.30,'grip'),('slab',(0,.160,.50),(.68,.030,.48),-.30,'frame'),T((0,.05,.56),(0,.16,.54),w=.30,h=.08)];top=(at('l_uparm')+at('r_uparm'))/2+u*.10-f*.17
    for s in S2:
        q=at('l_uparm' if s>0 else 'r_uparm');g=H(at,s);m=q+u*.118-f*.0+[-s*.03,0,0];o+=[rod(m-f*.09,m+f*.09,.048,'pad'),T(m-f*.08+u*.02,m-f*.17+u*.02,w=.05,h=.04),R(m+f*.05+[s*.05,.035,0],g*[0,1,1]+[float(m[0])+s*.05,0,0]+u*.10,g+u*.075,r=.0125,bend=.05)]+grip_on(g,u,-.06,.055,.01)
    return o,c,top,f,u
def hack_squat_gear(k,at,L=1.42):
    o,c,top,f,u=sled(k,at);x=.31;b=A([0,.30,.16])-f*.34;w=c-f*(.055);w=w+f*float((b-w)@f)
    for s in S2:
        q=A([s*x,0,0]);j=w+u*.24;i=w-u*.12;o+=[T(i-u*.05+q,i+u*.07+q,w=.08,h=.08),T(j-u*.05+q,j+u*.07+q,w=.08,h=.08),T(c-f*.05+u*.20,j+q*.2,j+q,w=.05,h=.05,bend=.03),T(c-f*.05-u*.16,i+q*.2,i+q,w=.05,h=.05,bend=.03)]+discs(i+q+[s*.03,0,0],s,.19,2,.02)
    return o+rails(b,u,L,x,.66)
def bulgarian_hack_squat_gear(k,at):
    b=at('r_ball');h=float(b[1])-.03;return hack_squat_gear(k,at)+[('box',(-.12,h-.02,float(b[2])),(.24,.04,.20),'grip')]+[T((-.12+s*.08,.05,float(b[2])),(-.12+s*.08,h-.04,float(b[2])),w=.03,h=.12) for s in S2]
def pendulum_squat_gear(k,at):
    """The back pad hangs on two equal pairs of arms, one above the other, so it keeps its slope while it swings."""
    o,c,top,f,u=sled(k,at);x=.25;L=1.0;P=[A(PENDULUM),A(PENDULUM)-u*.34];E=[c-f*.07+u*.22,c-f*.07-u*.12];v=E[0]-P[0];v=v*[0,1,1]/np.linalg.norm(v[1:]);z=P[0][2]
    for i in range(2):
        e=P[i]+v*L;o+=[rod(P[i]-[.40,0,0],P[i]+[.40,0,0],.022,'steel'),rod(e-[x+.03,0,0],e+[x+.03,0,0],.020,'steel')]
        for s in S2:q=A([s*x,0,0]);o+=[T(P[i]-v*(.34 if i==0 else .05)+q,e+v*.03+q,w=.045,h=.07 if i==0 else .05,bend=.03)]+hub(P[i]+[s*.36,0,0],r=.055,half=.045)
    w=P[0]-v*.32;o+=[T(E[1]-u*.06,E[0]+u*.06,w=.30,h=.05)]
    for s in S2:o+=discs(w+[s*(x+.02),0,0],s,.17,2,.01)+[T((s*.42,.045,.66),(s*.42,.045,z-.40),w=.06,h=.08),T((s*.42,.05,z+.12),(s*.42,float(P[0][1])+.06,z),w=.05,h=.10)]
    return o+[T((-.42,.045,.66),(.42,.045,.66),w=.08,h=.06),T((-.42,.045,z-.38),(.42,.045,z-.38),w=.08,h=.06)]
PENDULUM=(0,.58,-1.34)
def hip_machine_gear(at,side,k=0.):
    o=seat(at,-.2,.12)+backed(at,'back:.16:.72:.32')+side_grips(at,k,at('seat'))+(cabinet(0,-.72,.26*k,1.30,back=-1)+[T((0,.045,-.36),(0,.045,-.72),w=.08,h=.06)] if side<0 else side_lift(k,-.16,1.30)+[T((-.60,.045,-.20),(0,.045,-.20),w=.08,h=.06)])+[('box',(0,.27,-.065),(.26,.07,.06),'frame')]
    for s in S2:
        q='l' if s>0 else 'r';h,n,f=at(q+'_upleg'),at(q+'_lowleg'),at(q+'_foot');d=n-h;d=d/np.linalg.norm(d);x=A([d[2],0,-d[0]])*s*side;a=ARMS['hip_machine'];v=a.axle*[s,1,1];p=v+(d*[1,0,1]/np.hypot(d[0],d[2]))*.37+x*.105+[0,.281,0];o+=[rod(p-[0,.11,0],p+[0,.10,0],.048,'pad'),rod(p-[0,.26,0],p+[0,.115,0],.012,'steel'),rod(v-[0,.05,0],v+[0,.05,0],.045,'iron'),T(v,(float(p[0]),float(v[1]),float(p[2])),w=.05,h=.06)]
    return o
hip_adduction_gear=lambda k,at:hip_machine_gear(at,-1,k)
hip_abduction_gear=lambda k,at:hip_machine_gear(at,1,k)
def hip_thrust_machine_gear(k,at):
    a=ARMS['hip_thrust'];h=at('fist_l')[0];p=a.put((0,float(h[1])+.040,float(h[2])+.012));c=p(a.start);y,z=float(c[1]),float(c[2]);o=[('slab',(0,.295,-.42),(.80,.20,.16),0.,'pad'),T((-.34,.05,-.46),(-.34,.24,-.46),(.34,.24,-.46),(.34,.05,-.46),w=.08,h=.06),rod((-.24,y,z),(.24,y,z),.055,'pad'),rod((-.52,y,z),(.52,y,z),.016,'steel')]
    for s in S2:q=a.put((0,float(h[1])+.040,float(h[2])+.012),s);o+=hub(q(a.axle),r=.06)+[T(*q(a.axle,(.50,.60,-.40),(.50,.462,.042)),w=.045,h=.07,bend=.2)]+discs(q((.53,.575,-.36)),s,.20)
    return o+yoke(.46,-.95,.54,.0,.62)+cross(.62,.46)[:1]+[T((-.46,.045,-.46),(.46,.045,-.46),w=.08,h=.06),('box',(0,.012,.52),(.80,.024,.36),'grip')]
def plate_tbar_gear(k,at):
    a=ARMS['plate_tbar'];o=X.prone_bench(at)+[T((-.38,.08,-.98),(.38,.08,-.98),w=.08,h=.08),T((0,.045,-.98),(0,.045,-.10),w=.07,h=.06)]
    for s in S2:p=a.put(H(at,s),s);o+=hub(p(a.axle),r=.045,half=.05)+[T(*p((.32,.16,-.95),(.32,.33,-.12),(.32,.375,.20)),w=.045,h=.06,bend=.1),R(*p((.32,.375,.17),(.235,.41,.17),(.235,.402,.05)),r=.013,bend=.03)]+grip_on(p(a.start),p.way((0,-.13,1)),-.065,.065,.01)+discs(p((.35,.37,.13)),s,.16)
    p=a.put(H(at,1));return o+[rod(*p((-.32,.375,.20),(.32,.375,.20)),.018,'steel')]
def ab_crunch_machine_gear(k,at):
    """The arms turn beside the hips, where the trunk bends."""
    a=ARMS['ab_crunch'];o=seat(at)+cabinet(0,-.68,.26*k,1.60,back=-1)+[T((0,.045,-.36),(0,.045,-.68),w=.08,h=.06),T((0,.05,-.34),(0,.96,-.34),w=.08,h=.09),('slab',(0,.84,-.235),(.34,.30,.075),0.,'pad'),T((0,.84,-.34),(0,.84,-.26),w=.08,h=.08),T((-.46,.045,-.20),(.46,.045,-.20),w=.08,h=.06)]
    for s in S2:h=H(at,s);p=a.put(h,s);o+=[T((s*.46,.045,-.24),(s*.46,.045,.10),w=.05,h=.07),T((s*.46,.05,-.10),(s*.46,.59,0),w=.05,h=.08)]+hub(p(a.axle),r=.055)+[T(*p((.40,.57,0),(.40,.95,.02),(.40,1.165,.17)),w=.04,h=.065,bend=.16),rod(*p((.25,1.113,.149),(.40,1.113,.149)),.0135,'steel')]+held(h,(1,0,0),-.055,.055)
    return o
def lateral_raise_machine_gear(k,at):
    """The arms turn behind the shoulders, on the line through the shoulder joints."""
    a=ARMS['lateral_raise'];ax,ay,az=a.axle;o=seat(at)+backed(at,'back:.02:.62:.32')+cabinet(0,-.70,.26*k,1.60,back=-1)+[T((0,ay,-.70),(0,ay,-.40),w=.09,h=.08),('box',(0,ay,-.38),(.46,.09,.07),'frame'),T((0,.045,-.36),(0,.045,-.70),w=.08,h=.06)]
    d=(a.start-a.axle)*[1,1,0];d=d/np.linalg.norm(d);n=A([-d[1],d[0],0]);c=a.axle*[1,1,0]+[0,0,-.04]+d*.20+n*.088
    for q,s in(('l',1),('r',-1)):p=a.put(at(q+'_lowarm'),s);e=a.axle*[1,1,0]+c*0;o+=[rod(*p(c-[0,0,.10],c+[0,0,.10]),.042,'pad'),rod(*p(c-[0,0,.26],c+[0,0,.112]),.012,'steel'),T(*p(a.axle-d*.03,c-[0,0,.26]+d*.02),w=.045,h=.05)]+hub(p(a.axle),(0,0,1),r=.050)
    return o
def preach_pad(at):
    """The post stands in front of the pad's lower edge, away from the belly."""
    q=X.preach_pad_(at)[0];c=A(q[1]);f=-q[3];e=c+A([0,-cos(f),sin(f)])*.125+A([0,sin(f),cos(f)])*.055;return[q,T((0,.05,.26),(0,float(e[1])-.09,.26),(0,float(e[1]),float(e[2])+.022),w=.06,h=.06,bend=.06)]
def lever_curl(at,k,arm):
    """Curl and triceps machines: both arms of the lever turn beside the elbows."""
    a=ARMS[arm];e=a.axle;c=a.start*[0,1,1]+[.24,0,0];o=seat(at,-.18,.16)+preach_pad(at)+side_lift(k,.30,1.42)+[T((-.60,.045,.30),(0,.045,.30),w=.08,h=.06)];y,z=float(e[1]),float(e[2])
    for s in S2:p=a.put(H(at,s),s);v=A([.34,y,z]);d=(c-v)*[0,1,1];o+=hub(p(v),r=.055)+[T(*p(v-d*.25,v+d*.3,c),w=.035,h=.055,bend=.06),T((0,y-.20,z+.10),(s*.385,y-.20,z+.06),(s*.385,y+.02,z),w=.045,h=.06,bend=.08)]
    return o
def preacher_curl_gear(k,at):
    l=H(at,1);return lever_curl(at,k,'preacher_curl')+[rod((-.24,l[1],l[2]),(.24,l[1],l[2]),.0135,'steel')]+held(H(at,1),(1,0,0),-.065,.06)+held(H(at,-1),(1,0,0),-.06,.065)
def triceps_machine(k,at):
    o=lever_curl(at,k,'triceps_machine')
    for s in S2:h=H(at,s);o+=[rod(h,(s*.24,h[1],h[2]),.0135,'steel')]+grip_on(h,(0,1,0),-.05,.05,.01)
    return o
def captain_gear(k,at):
    p=at('back:.12:.62:.32');o=[p]
    for s in S2:
        q='l' if s>0 else 'r';c=at('fist_'+q)[0];e=at(q+'_lowarm');x=float(e[0]);y=float(e[1])-.135;o+=[T((s*.33,.05,-.42),(s*.33,y,-.36),(s*.33,1.98,-.30),w=.06,h=.08,bend=.2),T((s*.33,.045,.40),(s*.33,.045,-.52),w=.07,h=.07),('box',(s*.33,.04,.40),(.08,.075,.05),'grip'),('box',(s*.33,.04,-.52),(.08,.075,.05),'grip'),('box',(x,y+.045,.09),(.115,.075,.36),'pad'),T((s*.33,y,-.36),(x,y,-.20),(x,y,.30),w=.05,h=.05,bend=.1),R((x,y,.29),(float(c[0]),y,float(c[2])),(float(c[0]),float(c[1])+.09,float(c[2])),r=.0135,bend=.03)]+held(c,(0,1,0),-.06,.08)
    n=float(p[1][1]);z=float(p[1][2]);return o+[T((-.33,1.98,-.30),(.33,1.98,-.30),w=.05,h=.05),T((-.33,n,-.345),(.33,n,-.345),w=.06,h=.06),T((0,n,-.345),(0,n,z),w=.10,h=.08),T((-.33,.045,-.44),(.33,.045,-.44),w=.08,h=.06)]
def dip_gear(k,at):
    x=float(at('fist_l')[0][0]);o=[T((-x-.06,.045,-.42),(x+.06,.045,-.42),w=.08,h=.06)]
    for s in S2:o+=[T((s*(x+.06),.045,.44),(s*(x+.06),.045,-.52),w=.07,h=.07),T((s*(x+.06),.05,-.42),(s*(x+.02),1.095,-.34),w=.06,h=.08,bend=.1),T((s*(x+.06),.05,.30),(s*(x+.02),1.09,.26),w=.045,h=.06),rod((s*x,1.10,-.40),(s*x,1.10,.40),.0165,'steel')]+held(A([s*x,1.10,0]),(0,0,1),-.08,.08,.0175)+[('box',(s*(x+.06),.04,z),(.08,.075,.05),'grip') for z in(.44,-.52)]
    return o
def repdb_seated_dip_machine_gear(k,at):
    a=ARMS['dip_machine'];o=seat(at)+backed(at,'back:.12:.66:.34')+cabinet(0,-.84,.28*k,1.45,back=-1)+[T((0,.045,-.36),(0,.045,-.84),w=.08,h=.06),T((-.38,.78,-.67),(.38,.78,-.67),w=.07,h=.07),T((0,.78,-.75),(0,.78,-.67),w=.09,h=.08)]
    for s in S2:p=a.put(H(at,s),s);o+=hub(p(a.axle),r=.055)+[T(*p((.42,.78,-.67),(.42,.88,-.22),(.29,.890,-.07)),w=.04,h=.065,bend=.14)]+grip_on(p(a.start),p.way((0,.18,1)),-.07,.08)
    return o
# ---- cable stations
def lat_pd_gear(k,at):
    y,z=map(float,at('fist_l')[0][1:]);o=[R((-.60,y-.10,z),(-.44,y,z),(.44,y,z),(.60,y-.10,z),r=.0145,bend=.06)]+sum([held(H(at,s),(1,0,0),-.07,.10) for s in S2],[])+[rod((0,y,z),(0,y+.05,z),.010,'steel'),rod((0,y+.04,z),(0,2.16,.16),.004,'cable')];return o+pulldown(k,at,1.62-y)
def pulldown(k,at,lift):
    """Seat, rollers over the thighs, and the tower with its arm over the head."""
    y=at('knee')+.050;s=at('seat');return[('box',(0,s-.042,.04),(.40,.084,.40),'pad'),('box',(0,s-.092,.04),(.24,.018,.28),'frame'),T((0,.05,.08),(0,s-.09,.05),w=.08,h=.10),T((0,.045,-.20),(0,.045,.98),w=.08,h=.07),rod((-.25,y,.33),(-.05,y,.33),.052,'pad'),rod((.05,y,.33),(.25,y,.33),.052,'pad'),rod((-.262,y,.33),(.262,y,.33),.012,'steel'),T((0,.05,.44),(0,y+.02,.44),(0,y+.01,.33),w=.06,h=.07,bend=.08)]+cross(-.20,.26)+stack(0,.86,max(0,lift),top=2.26)+hanging((0,2.20,.16),(0,2.2,.86))
def neutral_pd_gear(k,at):
    y,z=map(float,at('fist_l')[0][1:]);o=[]
    for s in S2:h=H(at,s);x=float(h[0]);o+=[R((0,y+.12,z),(x,y+.02,z+.085),(x,y,z+.075),r=.011,bend=.02),R((0,y+.12,z),(x,y+.02,z-.085),(x,y,z-.075),r=.011,bend=.02)]+grip_on(h,(0,0,1),-.06,.06,.012)
    return o+[rod((0,y+.10,z),(0,2.16,.16),.004,'cable')]+pulldown(k,at,1.62-y)
def seated_row_gear(k,at):
    """The first four parts are the handle and its cable; other handles take their place."""
    y,z=map(float,at('fist_l')[0][1:]);h=[grip_on(H(at,s),at('fist_l')[1],-.06,.06,.012)[1] for s in S2];s=at('seat');return h+[R((-.075,y-.07,z),(-.05,y-.02,z+.11),(.05,y-.02,z+.11),(.075,y-.07,z),r=.011,bend=.05),rod((0,y,z+.10),(0,.72,1.14),.004,'cable'),('box',(0,s-.042,.07),(.36,.084,.56),'pad'),T((0,s-.115,-.16),(0,s-.115,.36),(0,.12,.80),(0,.12,1.24),w=.09,h=.08,bend=.14),T((0,.05,-.10),(0,s-.10,-.10),w=.08,h=.10),('slab',(0,.27,.868),(.48,.026,.30),-.95,'grip'),('slab',(0,.255,.888),(.50,.022,.32),-.95,'frame'),T((-.16,.12,.92),(.16,.12,.92),w=.08,h=.08)]+cross(-.10,.26)+pulley((0,.72,1.16))+stack(0,1.30,.62-z)
def pushdown_gear(k,at):
    y,z=map(float,at('fist_l')[0][1:]);return[bar((0,y,z),.25),rod((0,y,z),(0,2.02,.42),.004,'cable')]+sum([held(H(at,s),(1,0,0),-.065,.065) for s in S2],[])+stack(0,.84,1.22-y)+hanging((0,2.04,.42),(0,2.04,.84))
def single_arm_pushdown_gear(k,at):
    c,a=at('fist_l');y=float(c[1]);return grip_on(c,a,-.055,.055,.01)+[rod(c-a*.06,c+A([0,.10,0]),.006,'cable'),rod(c+a*.06,c+A([0,.10,0]),.006,'cable'),rod(c+[0,.10,0],(.12,2.02,.42),.004,'cable')]+stack(.12,.84,1.22-y)+hanging((.12,2.04,.42),(.12,2.04,.84))
def cable_curl_gear(k,at):
    y,z=map(float,at('fist_l')[0][1:]);return[bar((0,y,z),.30),rod((0,y,z),(0,.17,.66),.004,'cable')]+sum([held(H(at,s),(1,0,0),-.065,.065) for s in S2],[])+pulley((0,.15,.68))+stack(0,.82,y-.62)
def straight_arm_pd_gear(k,at):
    y,z=map(float,at('fist_l')[0][1:]);return[bar((0,y,z),.32),rod((0,y,z),(0,2.0,.96),.004,'cable')]+sum([held(H(at,s),(1,0,0),-.065,.065) for s in S2],[])+pulley((0,2.0,1.0))+stack(0,1.14,.42*k)
def tower(s,z,k,y,x=.98,lift=.4):
    """One side of a cable crossover."""
    return[T((s*x,.03,z),(s*x,2.16,z),w=.075,h=.09)]+cabinet(s*(x+.24),z,lift*k,2.16,along='z')+[T((s*(x-.10),.03,z),(s*(x+.40),.03,z),w=.10,h=.055),T((s*x,2.12,z),(s*(x+.24),2.12,z),w=.07,h=.07)]
def crossover(at,k,z,y,swap=False,lift=.40):
    o=[T((-.98,2.13,z),(.98,2.13,z),w=.07,h=.09)]
    for s in S2:c=at('fist_'+('l' if s>0 else 'r'));m=-s if swap else s;p=A([m*.84,y,z]);d=(p-c[0])/np.linalg.norm(p-c[0]);o+=grip_on(c[0],c[1],-.055,.055,.01)+[rod(c[0]+c[1]*e*.06,c[0]+d*.10,.006,'cable') for e in S2]+[rod(c[0]+d*.10,p,.004,'cable')]+pulley(p,(m*.98,y,z))+tower(m,z,k,y,lift=lift)
    return o
cable_fly_gear=lambda k,at:crossover(at,k,-.12,1.78)
def face_pull_gear(k,at):
    a=rope_ring(H(at,1),H(at,-1),(0,1.64,1.06),.36);o=[rod(a,(0,1.64,1.06),.004,'cable')]+pulley((0,1.66,1.10))+stack(0,1.24,.36*k)
    for s in S2:o+=rope_end(a,H(at,s))
    return o
def rope_ring(l,r,p,L):
    """Where the ring of a rope is when both ends (each L long) are pulled tight towards the pulley p."""
    m=(l+r)/2;d=A(p)-m;d=d/np.linalg.norm(d);return m+d*(L*L-float((l-r)@(l-r))/4)**.5
def rope_end(a,c):
    d=(c-a)/np.linalg.norm(c-a);return[R(a,a*.5+c*.5,c+d*.04,r=.011,bend=.02,m='grip'),rod(c+d*.055,c+d*.095,.021,'grip')]
def lat_raise_gear(k,at):
    c,a=at('fist_l');p=A([-.76,.16,.14]);d=(p-c)/np.linalg.norm(p-c);return grip_on(c,a,-.055,.055,.01)+[rod(c+a*e*.06,c+d*.10,.006,'cable') for e in S2]+[rod(c+d*.10,p,.004,'cable')]+pulley(p,(-.90,.16,.14))+tower(-1,.14,k,.16,x=.90,lift=.45)
def pallof_gear(k,at):
    l,r=H(at,1),H(at,-1);m=(l+r)/2;p=A([.96,1.18,.20]);d=(p-m)/np.linalg.norm(p-m);return grip_on(m,(0,1,0),-.06,.06,.01)+[rod(m+[0,e*.065,0],m+d*.13,.006,'cable') for e in S2]+[rod(m+d*.13,p,.004,'cable')]+pulley(p,(1.10,1.18,.20))+tower(1,.20,k,1.18,x=1.10,lift=.10)
def cable_kickback_gear(k,at):
    f,n=at('l_foot'),at('l_lowleg');u=(f-n)/np.linalg.norm(f-n);c=f-u*.05;p=A([0,.12,.80]);o=[rod(c-u*.03,c+u*.03,.052,'pad'),rod(c+(p-c)/np.linalg.norm(p-c)*.05,p,.004,'cable')]+pulley(p)+stack(0,.94,.45*k)
    for s in S2:o+=[R((s*.04,1.06,.90),(s*.20,1.06,.52),(s*.20,1.36,.52),(s*.04,1.36,.90),r=.0145,bend=.05)]+held(H(at,s),(0,1,0),-.07,.07)
    return o
def cable_crunch_gear(k,at):
    a=(H(at,1)+H(at,-1))/2;p=A([0,1.95,.72]);d=(p-a)/np.linalg.norm(p-a);e=a+d*.16;return[rod(e,p,.004,'cable')]+pulley(p)+rope_end(e,H(at,1))+rope_end(e,H(at,-1))+stack(0,.86,.30*k)
def oh_ext_gear(k,at):
    m=(H(at,1)+H(at,-1))/2;p=A([0,1.15,-1.05]);d=(p-m)/np.linalg.norm(p-m);a=m+d*.15;return[rod(a,p,.004,'cable')]+pulley(p)+rope_end(a,H(at,1))+rope_end(a,H(at,-1))+stack(0,-1.19,.38*k)
# ---- racks and stations
def pull_up_gear(k,at):
    y,z=map(float,at('fist_l')[0][1:]);return[bar((0,y,z),.62,.0165),T((-.62,.05,z-.30),(-.62,y-.30,z-.30),(-.62,y,z),w=.06,h=.08,bend=.18),T((.62,.05,z-.30),(.62,y-.30,z-.30),(.62,y,z),w=.06,h=.08,bend=.18),T((-.62,.045,z-.46),(.62,.045,z-.46),w=.07,h=.06)]+sum([[T((s*.62,.045,z+.42),(s*.62,.045,z-.52),w=.07,h=.07),('box',(s*.62,.04,z+.42),(.08,.075,.05),'grip'),('box',(s*.62,.04,z-.52),(.08,.075,.05),'grip')] for s in S2],[])
def smith(at,z=None):
    y,z_=map(float,at('fist_l')[0][1:]);z=z_ if z is None else z;o=[bar((0,y,z_),.76)];b=1 if cos(np.radians(getattr(X,'VIEW',0)))>=-.2 else -1      # the frame stands on the far side of the figure
    for s in S2:o+=[rod((s*.62,.05,z),(s*.62,2.08,z),.017,'steel'),rod((s*.62,y-.035,z_),(s*.62,y+.035,z_),.032,'iron'),T((s*.64,.045,z+b*.48),(s*.64,.045,z-b*.40),(s*.64,2.11,z-b*.30),(s*.64,2.11,z+b*.05),w=.055,h=.08,bend=.14),('box',(s*.64,.04,z+b*.48),(.07,.075,.05),'grip'),rod((s*.70,y,z_),(s*.742,y,z_),.205,'plate'),rod((s*.746,y,z_),(s*.780,y,z_),.16,'plate')]
    return o+[T((-.64,2.11,z-b*.28),(.64,2.11,z-b*.28),w=.07,h=.08),T((-.64,.045,z-b*.38),(.64,.045,z-b*.38),w=.08,h=.06)]
def bench_gear(k,at):
    c=at('fist_l')[0];o=X.barbell((0,*c[1:]))+X.flat_bench(at('under'),.10,-.86)
    for s in S2:o+=[T((s*.58,.045,-.30),(s*.58,.045,-.82),(s*.58,1.12,-.74),w=.06,h=.08,bend=.12),('box',(s*.58,.04,-.30),(.07,.075,.05),'grip'),('pipe',((s*.58,.93,-.70),(s*.58,.93,-.62),(s*.58,1.0,-.60)),(.05,.018),.02,'iron')]
    return o+[T((-.58,.045,-.80),(.58,.045,-.80),w=.08,h=.06),T((-.58,.40,-.80),(.58,.40,-.80),w=.05,h=.06)]
def db_ohp_gear(k,at):return seat(at)+backed(at,'back:.02:.66:.34')+X.dumbbells(at)
bar=X.bar
def mcalf(k,at,step):
    """The yoke with the shoulder pads is a level arm that turns on the weight tower behind the head."""
    a=ARMS['calf_machine'];p=a.put(at('l_uparm')*[0,1,1]+[.18,.108,0]);h=float(a.axle[1]);o=step+cabinet(0,-.84,.12*k,1.95)+[T((0,h,-.84),(0,h,-.70),w=.09,h=.08),T((0,.045,.10),(0,.045,-.84),w=.09,h=.06)]+hub((0,h,-.66),r=.05,half=.06)
    c=p(a.start);y=float(c[1]);o+=[T(*p((0,h,-.66),(0,1.63,-.22)),w=.07,h=.08),T(*p((-.20,1.63,-.20),(.20,1.63,-.20)),w=.07,h=.06)]
    for q,s in(('l',1),('r',-1)):m=A([s*.15,1.587,-.049]);g=H(at,s);b,e,r=p(m-[0,0,.13],m+[0,0,.10],m-[0,0,.17]);o+=[rod(b,e,.050,'pad'),rod(r,p(m+[0,0,.112]),.014,'steel'),R(p(m+[0,0,.10]),(float(g[0]),y,float(g[2])),g-[0,.07,0],r=.0125,bend=.04)]+held(g,(0,1,0),-.06,.055)
    return o
X.preach_pad_=X.preach_pad
for n,f in list(globals().items()):
    if n.endswith('_gear') or n in('seat','stack','pulley','preach_pad','smith'):setattr(X,n,f)
X.repdb_single_leg_extension_gear=single_leg
