"""Measures how much the body moves during each part of the exercises in kit/more.py and writes kit/pace.json, so that long ways get more time than short ones.
Run it again for an exercise whose positions changed a lot:  .venv/bin/python prepare/pace.py some-id …   (no names: all)"""
import os
for v in('OMP_NUM_THREADS','OPENBLAS_NUM_THREADS'):os.environ[v]='1'
os.environ['NO_PACE']='1'
import sys,json;from pathlib import Path;R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'kit'))
import numpy as np,move,exercises,solve as so
from multiprocessing import Pool
b=move.figure();FILE=R/'kit'/'pace.json'
def one(id):
    x=exercises.E[id];n=121;st=x.get('start');K=np.linspace(0,1,n);t,move.so.times=move.so.times,lambda n:np.linspace(0,1,n)
    try:P=move.so.path(b,x['fn'],n,x.get('ref'),x.get('lying',0.),x.get('sit',False),x.get('flat',False),x.get('one_sided',False),st(b) if callable(st) else st)
    finally:move.so.times=t
    s=move.steps(b,P,False)/1000;far=float(s.sum())
    if s.max()<.03 and far<2.3:return id,None      # even enough as it is
    w=.35/(n-1)*far+.65*s;w=np.convolve(np.pad(w,3,'edge'),np.ones(7)/7,'valid');c=np.r_[0,np.cumsum(w)];c/=c[-1];g=np.linspace(0,1,41);k=np.interp(g,c,K);k[0],k[-1]=0,1
    return id,dict(poses=int(np.clip(np.ceil(1.7*(1+so.SKEW)*far/.055),61,181))|1,k=k.round(4).tolist())
if __name__=='__main__':
    names=['repdb-'+n.removeprefix('repdb-') for n in sys.argv[1:]] or [n for n,x in exercises.E.items() if x.get('loose') and 'at' in x and not x.get('cycle')];o=json.loads(FILE.read_text()) if FILE.exists() else {}
    with Pool(max(1,(os.cpu_count() or 2))) as p:
        for n,v in p.imap_unordered(one,names):
            o.pop(n,None)
            if v:o[n]=v;print(n,v['poses'],flush=True)
    FILE.write_text('{'+',\n'.join(f'{json.dumps(n)}:{json.dumps(o[n],separators=(",",":"))}' for n in sorted(o))+'}\n')
