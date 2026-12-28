"""Round balls and half balls. Everywhere else a ball is a stack of discs (easy to measure and to preview); for the picture the stack becomes one smooth ball."""
import numpy as np
class Disc(tuple):
    """One disc of a ball; remembers which ball it belongs to."""
    ball=None
def ball(c,r,mat,n=9):
    c=np.array(c,float);x=lambda i:float(c[0]-r*np.cos(np.pi*i/n));o=[]
    for i in range(n):
        d=Disc(('rod',(x(i),float(c[1]),float(c[2])),(x(i+1),float(c[1]),float(c[2])),float(r*np.sin(np.pi*(i+.5)/n)),mat));d.ball=(tuple(c.tolist()),(float(r),)*3,mat,0) if i==0 else ();o.append(d)
    return o
def dome(z,r,y0,y1,mat='pad',n=5):
    """Half a ball: flat side at height y0, round top (or bottom, if y1 is lower) at y1."""
    o=[]
    for i in range(n):
        a,b=y0+(y1-y0)*i/n,y0+(y1-y0)*(i+1)/n;d=Disc(('rod',(0,a,z),(0,b,z),float(r*(1-((i+.5)/n)**2)**.5),mat));d.ball=((0.,y0,z),(r,r,abs(y1-y0)),mat,1 if y1>y0 else -1) if i==0 else ();o.append(d)
    return o
has=lambda gear:any(isinstance(q,Disc) for g in gear for q in g)
def draw(s,parts):
    """Shows one moment's equipment on the stage, balls as real balls."""
    s.gear([q for q in parts if not isinstance(q,Disc)]);B=[q.ball for q in parts if isinstance(q,Disc) and q.ball]
    if not B:return
    import bpy;from mathutils import Matrix,Vector;import stage
    if not hasattr(s,'balls'):s.balls=[]
    while len(s.balls)<len(B):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=96,ring_count=48,radius=1);o=bpy.context.object;half=B[len(s.balls)][3]
        if half:
            for v in o.data.vertices:v.co.z=max(v.co.z*half,0)*half
        o.data.materials.append(s.mats[B[len(s.balls)][2]]);o.data.shade_smooth();s.balls.append(o)
    for o,(c,r,_,_) in zip(s.balls,B):o.matrix_world=Matrix.Translation(Vector(stage.B(np.array(c,float))))@Matrix.Diagonal((*r,1))
