"""python make.py                    every exercise: solve, check, draw, save out/<name>.mp4
python make.py lat_pd              only this one
python make.py --check             only solve and check (seconds per exercise, no drawing)
python make.py --mistakes          the common mistakes of kit/mistakes.py (lat_pd--lean is one of them)
python make.py --still 0 1         only pictures: 0 = start, 1 = end of the lift
  --size 480 --quality 10          quick preview
  --app                            also put one repetition of each into the app, ios/App/Clips (720 pixels and quality 12 unless --size and --quality say otherwise)
Finished frames are kept, so it can be stopped and started again, and only what changed is drawn again."""
import argparse,hashlib,json,os,pickle,subprocess,sys;from pathlib import Path
R=Path(__file__).resolve().parent;sys.path.insert(0,str(R/'kit'));FPS=30;N=61
import numpy as np
def one_side(s,side):
    """Colours only the working side of a one-sided exercise."""
    x=(s.S@s.b.pose(s.b.zero))[:,0]*(1 if side=='l' else -1);w=np.clip((x+.004)/.012,0,1).astype('f4')
    for o in(s.body,s.short):
        for a in('main','help','seam'):v=np.empty(len(w),'f4');d=o.data.attributes[a].data;d.foreach_get('value',v);d.foreach_set('value',v*w)
    s.belly=s.belly*w
from fine import framing
def wide(m):
    """How much wider the picture must be so that no part of the figure is cut off (1 = it already fits). Near parts look bigger than the plain framing expects."""
    x=m['x'];y,t=np.radians(x['view']),x.get('tilt',.12);d=np.array([np.sin(y)*np.cos(t),np.sin(t),np.cos(y)*np.cos(t)]);r=np.array([np.cos(y),0,-np.sin(y)]);u=np.cross(d,r)
    F=np.c_[r,u,d];p=framing(m)@F;lo,hi=p.min(0),p.max(0);size=max(hi[0]-lo[0],hi[1]-lo[1])*1.12;q=np.concatenate([v[::9] for v in m['V'][::4]])@F-(lo+hi)/2
    v=float((np.abs(q[:,:2]).max(1)/(size/2)*3.2*size/(3.2*size-q[:,2])).max());return round((v*1.05 if v>1 else 1.)*x.get('room',1.),2)
def timeline(x):
    """One repetition. Pulls and curls lift first; with starts_up (squat, bench press) k=1 is the bottom, so it is lowered first, slowly. Gives the pose number of each frame."""
    n=x.get('poses',N)
    if x.get('cycle'):return np.round(np.arange(round(x['cycle']*FPS))/round(x['cycle']*FPS)*(n-1)).astype(int)
    a,h,b,r=(max(1,round(FPS*t)) for t in(x['work'],x.get('hold',.25),x['back'],x.get('rest',.2)));up,down,top,zero=np.arange(a)/a*(n-1),np.arange(b)/b*(n-1),np.full(h,n-1.),np.zeros(r)
    return np.round(np.r_[down,top,n-1-up,zero] if x.get('starts_up') else np.r_[up,top,n-1-down,zero]).astype(int)
APP=R.parent/'ios'/'App'/'Clips'
def for_app(d,name,x):
    """One repetition without a pause at the seam, because the app repeats it, and small enough to ship hundreds. Quick ones come several times, so that the app never has to repeat a file that is over at once: at least 2 seconds."""
    import imageio_ffmpeg;APP.mkdir(parents=True,exist_ok=True);import library;(APP/'ExerciseClips.json').write_text(json.dumps(library.SAME,indent=1)+'\n');T=timeline(x);T=np.tile(T,-(-2*FPS//len(T)));f=d/'app.txt';f.write_text(''.join(f"file '{i:03d}.png'\nduration {1/FPS:.6f}\n" for i in T)+f"file '{T[-1]:03d}.png'\n")
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(),'-y','-v','error','-f','concat','-safe','0','-i',str(f),'-r',str(FPS),'-frames:v',str(len(T)),'-c:v','libx264','-preset','slow','-crf','23','-pix_fmt','yuv420p','-movflags','+faststart',str(APP/f'{name}.mp4')],check=True);print(f'  ios/App/Clips/{name}.mp4')
def main():
    p=argparse.ArgumentParser(description=__doc__,formatter_class=argparse.RawDescriptionHelpFormatter);p.add_argument('names',nargs='*');p.add_argument('--check',action='store_true');p.add_argument('--app',action='store_true');p.add_argument('--mistakes',action='store_true');p.add_argument('--still',nargs='*',type=float);p.add_argument('--size',type=int);p.add_argument('--quality',type=int);p.add_argument('--part',nargs=2,type=int,default=(0,1),help=argparse.SUPPRESS);o=p.parse_args()
    import move,exercises,library,balls,mistakes;right=[n for n in exercises.E if '--' not in n];look=json.load(open(R/'look.json'));look['size']=o.size or (720 if o.app else look['size']);look['quality']=o.quality or (12 if o.app else look['quality']);names=list(dict.fromkeys(library.SAME.get(n,n) for n in o.names)) or ([n for n in exercises.E if '--' in n] if o.mistakes else right);bad=[n for n in names if n not in exercises.E]
    if bad:sys.exit(f"unknown: {', '.join(bad)}. Known: {', '.join(exercises.E)}")
    b=move.figure();code=lambda *f:b''.join((R/x).read_bytes() for x in f);problems=0;(R/'out').mkdir(exist_ok=True);(R/'out'/'ids.json').write_text(json.dumps({n:n+'.mp4' for n in right}|{i:n+'.mp4' for i,n in library.SAME.items()},indent=1))
    usual=look
    for name in names:
        look=usual|mistakes.LOOK if '--' in name else usual;N=exercises.E[name].get('poses',61);m=move.movement(b,name,N)
        if o.part[0]==0:pr=move.check(b,m);problems+=bool(pr);print(f'{name:26s}',' ; '.join(pr) or 'ok',flush=True)
        if o.check:continue
        import stage
        x=m['x'];w=wide(m);key=hashlib.sha256(code('kit/stage.py','kit/fine.py','kit/shapes.py','kit/body.py','assets/muscles.npz','assets/sculpt.npz','shape.npy')+json.dumps(look,sort_keys=True).encode()+m['P'].round(5).tobytes()+repr((m['gear'],x['main'],x['help'],x['view'],x.get('tilt'))+((x['side'],) if x.get('side') else ())+((w,) if w!=1 else ())+(('ball',) if balls.has(m['gear']) else ())+((x['mark'],) if x.get('mark') else ())).encode()).hexdigest()[:12];d=R/'cache'/f'{name}-{key}';d.mkdir(parents=True,exist_ok=True)
        need=sorted({round(k*(N-1)) for k in o.still}) if o.still is not None else sorted(set(timeline(x)));todo=[i for i in need if not (d/f'{i:03d}.png').exists()][o.part[0]::o.part[1]]
        if todo:
            s=stage.Stage(look);s.muscles(x['main'],x['help']);x.get('side') and one_side(s,x['side']);s.aim(x['view'],stage.framing(m),x.get('tilt',.12));a=s.cam.data;a.angle=2*np.arctan(np.tan(a.angle/2)*w)
            for i in todo:
                k=move.so.times(N)[i];s.show(s.b.pose(m['P'][i]),.85 if x.get('cycle') else .3+.7*(1-k if x.get('starts_up') else k)**.7,m['P'][i]);balls.draw(s,m['gear'][i]);t=d/f'.{i:03d}.{os.getpid()}.png';s.shoot(t)
                if x.get('mark'):mistakes.rings(t,s.cam,[move.so.joints(b,m['P'][i:i+1])[0][0][b.id[j]]/100 for j in x['mark']])
                t.rename(d/f'{i:03d}.png')
        if o.part[1]>1 or not all((d/f'{i:03d}.png').exists() for i in need):continue
        if o.still is not None:
            from PIL import Image
            for i in need:Image.open(d/f'{i:03d}.png').save(R/'out'/f'{name}-{round(i/(N-1)*100):03d}.png')
            print('  pictures in out/');continue
        import imageio_ffmpeg;f=d/'list.txt';T=np.tile(timeline(x),2);f.write_text(''.join(f"file '{i:03d}.png'\nduration {1/FPS:.6f}\n" for i in T)+f"file '{T[-1]:03d}.png'\n")
        subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(),'-y','-v','error','-f','concat','-safe','0','-i',str(f),'-r',str(FPS),'-c:v','libx264','-crf','17','-pix_fmt','yuv420p','-movflags','+faststart',str(R/'out'/f'{name}.mp4')],check=True);print(f'  out/{name}.mp4 ({len(T)/FPS:.1f} s)',flush=True)
        if o.app:for_app(d,name,x)
    if problems:print(f'{problems} exercise(s) need a look')
if __name__=='__main__':main()
