"""The moving arms of the machines: each has a fixed size and a fixed axle, whoever sits in the machine.

A machine comes first, the figure second: the movement in exercises.py asks the arm where its handle is (`hold`), and the drawing in machines.py turns the same arm until its handle is in the hand (`put`). So steel never stretches, and a machine that fits once fits in every exercise that uses it.
All measures are for the figure's left side in metres; the right side is the mirror image."""
import numpy as np
A=lambda p:np.array(p,float)
class Arm:
    """axle = a point on the axle; hold = where the handle (or pad) is at the start; end = roughly where it is at the end; axis = the direction of the axle."""
    def __init__(s,axle,hold,end,axis=(1,0,0)):
        s.axle,s.start,s.axis=A(axle),A(hold),A(axis)/np.linalg.norm(axis);s.sweep=s.angle(A(end))
    def flat(s,p):v=A(p)-s.axle;return v-s.axis*(v@s.axis)
    def angle(s,p):
        a,b=s.flat(s.start),s.flat(p);return float(np.arctan2(s.axis@np.cross(a,b),a@b))
    def turn(s,v,w):v=A(v);return v*np.cos(w)+np.cross(s.axis,v)*np.sin(w)+s.axis*(s.axis@v)*(1-np.cos(w))
    def hold(s,k):return s.axle+s.turn(s.start-s.axle,s.sweep*k)
    def along(s,v,k):
        """A direction that turns with the arm, such as that of its handle."""
        return tuple(float(x) for x in s.turn(v,s.sweep*k))
    def put(s,p,side=1):
        """The arm turned so that its handle points at p. Gives a function that takes points on the arm as they are at the start."""
        m=A([side,1,1]);w=s.angle(A(p)*m)
        def at(*q):r=[(s.axle+s.turn(A(x)-s.axle,w))*m for x in q];return r if len(r)>1 else r[0]
        at.way=lambda v:s.turn(v,w)*m
        return at
ARMS=dict(
    machine_press=Arm((.46,1.80,.05),(.32,.937,.16),(.32,1.055,.50)),
    machine_ohp=Arm((.50,1.30,-.62),(.33,1.172,.080),(.33,1.590,.029)),
    machine_row=Arm((.38,.15,.52),(.235,.948,.580),(.235,.892,.220)),
    incline_machine=Arm((.54,1.62,-.62),(.34,.971,-.029),(.34,1.239,.169)),
    iso_press=Arm((.52,.74,-1.18),(.36,.80,-.38),(.36,1.09,-.46)),
    dip_machine=Arm((.42,.78,-.67),(.29,.898,.045),(.29,.588,.02)),
    shrug_machine=Arm((.42,.76,-.72),(.29,.834,.026),(.29,.922,.028)),
    plate_tbar=Arm((.32,.16,-.95),(.235,.393,.110),(.235,.663,.028)),
    ab_crunch=Arm((.40,.57,0),(.199,1.113,.149),(.197,.916,.443)),
    hip_thrust=Arm((.50,.54,-.95),(.24,.462,.042),(.24,.702,.042)),
    calf_machine=Arm((.18,1.62,-.66),(.18,1.587,-.049),(.18,1.672,-.049)),
    seated_calf=Arm((0,.71,1.00),(0,.660,.347),(0,.777,.336)),
    leg_extension=Arm((-.30,.600,.414),(-.30,.179,.435),(-.30,.572,.834)),
    lying_curl=Arm((-.30,.644,-.428),(-.30,.686,-.846),(-.30,1.042,-.292)),
    preacher_curl=Arm((.34,.872,.208),(.165,.669,.486),(.165,1.181,.358)),
    triceps_machine=Arm((.34,.853,.250),(.136,1.091,.427),(.131,.674,.487)),
    lateral_raise=Arm((.176,1.075,-.30),(.222,.812,-.024),(.428,1.061,-.022),(0,0,1)),
    hip_machine=Arm((.082,.27,.001),(.132,.551,.417),(.362,.551,.313),(0,1,0)),
    pec_deck=Arm((.145,1.80,-.049),(.70,.99,.14),(.16,.99,.53),(0,1,0)),
    rev_pec=Arm((.138,1.80,-.006),(.22,1.01,.60),(.74,1.01,.07),(0,1,0)),
)
