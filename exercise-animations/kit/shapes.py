"""Shapes that equipment is made of, as points and faces: bent tubes, upholstered pads, foam rollers and plates.

A piece of equipment is a list of parts, the material always last:
  ('rod', a, b, radius, material)                  a straight round bar; a roller or a weight plate, depending on the material
  ('box', middle, size, material)                  a block, or an upholstered pad
  ('slab', middle, size, angle, material)          the same, tilted forwards or backwards
  ('pipe', points, (width, depth) or radius, bend, material)    a tube along the points, bent round at the corners"""
import numpy as np
A=np.array
def rounded(w,h,r,n=5):
    """Outline of a rectangle with round corners, middle at 0."""
    r=min(r,w/2-1e-5,h/2-1e-5);o=[]
    for i,(x,y) in enumerate(((1,1),(-1,1),(-1,-1),(1,-1))):
        for t in np.linspace(0,np.pi/2,n):a=t+i*np.pi/2;o.append((x*(w/2-r)+r*np.cos(a),y*(h/2-r)+r*np.sin(a)))
    return A(o)
def sides(rings,n,close=True):
    """Faces between rings of n points that follow each other, with a lid at both ends."""
    F=[(i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j) for i in range(rings-1) for j in range(n)]
    return F+([tuple(range(n))[::-1],tuple(range((rings-1)*n,rings*n))] if close else [])
def corners(P,bend,n=7):
    """The way along the points with round corners: places and directions."""
    P=A(P,float);X=[P[0]]
    for i in range(1,len(P)-1):
        a,b=P[i-1]-P[i],P[i+1]-P[i];la,lb=np.linalg.norm(a),np.linalg.norm(b);a,b=a/max(la,1e-9),b/max(lb,1e-9);d=min(bend,la*.49,lb*.49);p,q=P[i]+a*d,P[i]+b*d
        for t in np.linspace(0,1,n):X.append((1-t)**2*p+2*t*(1-t)*P[i]+t*t*q)
    X=A(X+[P[-1]]);D=np.gradient(X,axis=0);D[0],D[-1]=X[1]-X[0],X[-1]-X[-2]
    return X,D/np.maximum(np.linalg.norm(D,axis=1,keepdims=True),1e-9)
def pipe(P,size,bend):
    """Points of a bent tube. The width lies along the axis that the tube follows least (side to side for a tube that goes up, down or forwards)."""
    X,D=corners(P,bend);S=A(P,float);S=np.diff(S,axis=0);S=S/np.maximum(np.linalg.norm(S,axis=1,keepdims=True),1e-9);k=np.abs(S).max(0);ax=min((0,2,1),key=lambda i:round(k[i],3));ref=np.eye(3)[ax]
    o=rounded(*size,min(size)*.32) if isinstance(size,tuple) else size*np.c_[np.cos(t:=np.linspace(0,2*np.pi,21)[:-1]),np.sin(t)];e=min(size)*.12 if isinstance(size,tuple) else size*.25
    s=ref-(D@ref)[:,None]*D;s=s/np.maximum(np.linalg.norm(s,axis=1,keepdims=True),1e-9);u=np.cross(D,s);X=np.r_[X[:1],X[:1]+D[:1]*e,X[1:-1],X[-1:]-D[-1:]*e,X[-1:]];s=np.r_[s[:1],s,s[-1:]];u=np.r_[u[:1],u,u[-1:]];m=np.ones(len(X));f=1-e/(min(size)/2 if isinstance(size,tuple) else size);m[[0,-1]]=f
    return (X[:,None]+m[:,None,None]*(o[None,:,:1]*s[:,None]+o[None,:,1:]*u[:,None])).reshape(-1,3),sides(len(X),len(o))
def pad(x,y,z):
    """Upholstery: round corners, soft edges, a seam and a slightly domed face. The thinnest side is its thickness."""
    d=A([x,y,z],float);t=int(np.argmin(d));a,b=[i for i in range(3) if i!=t];w,h,T=d[a],d[b],d[t];r=min(.026,T*.42);R=min(.065,.30*min(w,h));R=max(R,r+.002);Q=[]
    def ring(inset,height):o=rounded(w-2*inset,h-2*inset,max(R-inset,.002),6);Q.append(np.c_[o,np.full(len(o),height)])
    top=[(r*(1-np.cos(p)),T/2-r+r*np.sin(p)) for p in np.linspace(0,np.pi/2,6)];top[4]=(top[4][0],top[4][1]-.0035)
    ring(0,0)
    for i,z_ in top:ring(i,z_)
    for f in(.88,.68,.42,.15,.02):o=rounded(w-2*r,h-2*r,max(R-r,.002),6)*f;Q.append(np.c_[o,np.full(len(o),T/2+min(.007,T*.09)*(1-f*f))])
    n=len(Q[0]);U=Q[::-1];L=[np.c_[q[:,:2],-q[:,2]] for q in Q[1:]];V=np.concatenate(U+L);out=np.zeros_like(V);out[:,a],out[:,b],out[:,t]=V.T;F=sides(len(U)+len(L),n);turn=np.linalg.det(np.eye(3)[[a,b,t]])>0
    return out,[f if turn else f[::-1] for f in F] if turn else [f[::-1] for f in F]
def lathe(profile,n=56):
    """Turned part around the axis z: profile = (radius, height) from one end to the other."""
    P=A(profile,float);t=np.arange(n)*2*np.pi/n;return np.concatenate([np.c_[r*np.cos(t),r*np.sin(t),np.full(n,z)] for r,z in P]),sides(len(P),n)
def turned(r,L,kind):
    """A bar, a foam roller or a weight plate, middle at 0 along z."""
    h=L/2
    if kind=='plate' and r>.10 and L<.12:       # rim, sunk web and hub
        e=min(.007,h*.4);d=min(.010,h*.45);half=[(.001,h*1.02),(.034,h*1.02),(.040,h),(.044,h-d),(r*.40,h-d),(r*.42,h-d*.72),(r*.70,h-d*.72),(r*.72,h-d),(r*.80,h-d),(r*.83,h),(r-e,h),(r-e*.3,h-e*.3),(r,h-e)]
        return lathe([(a,-b) for a,b in half]+[(a,b) for a,b in half[::-1]],72)
    e={'pad':min(.014,r*.35,h*.5),'grip':min(.004,h*.5),'plate':min(.010,r*.25,h*.4),'iron':min(.006,h*.4,r*.3)}.get(kind,min(.0025,h*.4,r*.4));q=[(r-e*(1-np.sin(a)),h-e*(1-np.cos(a))) for a in np.linspace(0,np.pi/2,5)];q=[(max(q[0][0]*.02,1e-4),h)]+q
    return lathe([(a,-b) for a,b in q]+[(a,b) for a,b in q[::-1]],48)
def block(x,y,z,r=.008):
    """A block with soft edges."""
    r=min(r,min(x,y,z)*.35);Q=[]
    for p in np.linspace(0,np.pi/2,4):i=r*(1-np.cos(p));Q.append(np.c_[rounded(x-2*i,y-2*i,max(r-i,.0005),3),np.full(12,z/2-r+r*np.sin(p))])
    Q=[np.c_[q[:,:2],-q[:,2]] for q in Q[::-1]]+Q;return np.concatenate(Q),sides(len(Q),12)
def segments(q):
    """A tube as straight round bars, to measure whether it touches the body."""
    X,_=corners(q[1],q[3],3);r=min(q[2])/2 if isinstance(q[2],tuple) else q[2];return[('rod',tuple(a),tuple(b),r,q[-1]) for a,b in zip(X[:-1],X[1:]) if np.linalg.norm(b-a)>.004]
