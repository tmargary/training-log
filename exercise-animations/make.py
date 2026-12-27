"""python make.py                    every exercise: solve, check, draw, save out/<name>.mp4
python make.py lat_pd              only this one
python make.py --check             only solve and check (seconds per exercise, no drawing)
python make.py --still 0 1         only pictures: 0 = start, 1 = end of the lift
  --size 480 --quality 10          quick preview
Finished frames are kept, so it can be stopped and started again, and only what changed is drawn again."""
import argparse,hashlib,json,os,pickle,subprocess,sys;from pathlib import Path
R=Path(__file__).resolve().parent;sys.path.insert(0,str(R/'kit'));FPS=30;N=61
import numpy as np
def timeline(x):
    """One repetition. Pulls and curls lift first; with starts_up (squat, bench press) k=1 is the bottom, so it is lowered first, slowly. Gives the pose number of each frame."""
    a,h,b,r=(max(1,round(FPS*t)) for t in(x['work'],x.get('hold',.25),x['back'],x.get('rest',.2)));k=np.r_[np.arange(a)/a,np.ones(h),1-np.arange(b)/b,np.zeros(r)]
    if x.get('starts_up'):k=np.r_[np.arange(b)/b,np.ones(h),1-np.arange(a)/a,np.zeros(r)]
    return np.round(k*(N-1)).astype(int)
def main():
    p=argparse.ArgumentParser(description=__doc__,formatter_class=argparse.RawDescriptionHelpFormatter);p.add_argument('names',nargs='*');p.add_argument('--check',action='store_true');p.add_argument('--still',nargs='*',type=float);p.add_argument('--size',type=int);p.add_argument('--quality',type=int);p.add_argument('--part',nargs=2,type=int,default=(0,1),help=argparse.SUPPRESS);o=p.parse_args()
    import move,exercises;look=json.load(open(R/'look.json'));look['size']=o.size or look['size'];look['quality']=o.quality or look['quality'];names=o.names or list(exercises.E);bad=[n for n in names if n not in exercises.E]
    if bad:sys.exit(f"unknown: {', '.join(bad)}. Known: {', '.join(exercises.E)}")
    b=move.figure();code=lambda *f:b''.join((R/x).read_bytes() for x in f);problems=0;(R/'out').mkdir(exist_ok=True)
    for name in names:
        m=move.movement(b,name,N)
        if o.part[0]==0:pr=move.check(b,m);problems+=bool(pr);print(f'{name:26s}',' ; '.join(pr) or 'ok',flush=True)
        if o.check:continue
        import stage
        x=m['x'];key=hashlib.sha256(code('kit/stage.py','kit/fine.py','kit/body.py','assets/muscles.npz','shape.npy')+json.dumps(look,sort_keys=True).encode()+m['P'].round(5).tobytes()+repr((m['gear'],x['main'],x['help'],x['view'],x.get('tilt'))).encode()).hexdigest()[:12];d=R/'cache'/f'{name}-{key}';d.mkdir(parents=True,exist_ok=True)
        need=sorted({round(k*(N-1)) for k in o.still}) if o.still is not None else sorted(set(timeline(x)));todo=[i for i in need if not (d/f'{i:03d}.png').exists()][o.part[0]::o.part[1]]
        if todo:
            s=stage.Stage(look);s.muscles(x['main'],x['help']);s.aim(x['view'],stage.framing(m),x.get('tilt',.12))
            for i in todo:
                k=move.so.times(N)[i];s.show(s.b.pose(m['P'][i]),.3+.7*(1-k if x.get('starts_up') else k)**.7);s.gear(m['gear'][i]);t=d/f'.{i:03d}.{os.getpid()}.png';s.shoot(t);t.rename(d/f'{i:03d}.png')
        if o.part[1]>1 or not all((d/f'{i:03d}.png').exists() for i in need):continue
        if o.still is not None:
            from PIL import Image
            for i in need:Image.open(d/f'{i:03d}.png').save(R/'out'/f'{name}-{round(i/(N-1)*100):03d}.png')
            print('  pictures in out/');continue
        import imageio_ffmpeg;f=d/'list.txt';T=np.tile(timeline(x),2);f.write_text(''.join(f"file '{i:03d}.png'\nduration {1/FPS:.6f}\n" for i in T)+f"file '{T[-1]:03d}.png'\n")
        subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(),'-y','-v','error','-f','concat','-safe','0','-i',str(f),'-r',str(FPS),'-c:v','libx264','-crf','17','-pix_fmt','yuv420p','-movflags','+faststart',str(R/'out'/f'{name}.mp4')],check=True);print(f'  out/{name}.mp4 ({len(T)/FPS:.1f} s)',flush=True)
    if problems:print(f'{problems} exercise(s) need a look')
if __name__=='__main__':main()
