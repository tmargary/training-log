"""Draws a movement with Blender (Cycles). Colours and style come from look.json, the same for every exercise."""
import sys,json,math,pickle;from pathlib import Path;sys.path.insert(0,str(Path(__file__).parent))
import numpy as np,bpy
from mathutils import Vector,Matrix
from PIL import Image
from body import Body,qrot,qmul
import fine as fi
ROOT=Path(__file__).resolve().parent.parent
def col(h):c=np.array([int(h[i:i+2],16) for i in(1,3,5)])/255;return tuple(np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4))+(1.,)
B=lambda v:np.stack([v[...,0],-v[...,2],v[...,1]],-1)
smooth=lambda t:np.clip(t,0,1)**2*(3-2*np.clip(t,0,1))
class Stage:
    def __init__(s,look):
        s.look=look;b=s.b=Body(shape=np.load(ROOT/'shape.npy'));n=len(b.rest);s.S,s.F=fi.fine(b.faces,n);d=np.load(ROOT/'assets/muscles.npz');s.names=[str(x) for x in d['names']];s.vote=d['vote'].astype('f4')/255;s.fib=d['fibre']
        R=b.pose(b.zero);J=b.joints(b.zero)[0]/100;P=s.S@R;W=np.zeros((n,127));np.add.at(W,(np.arange(n)[:,None],b.si),b.sw);W0=W;b.part_=lambda *k:W0[:,[i for i,x in enumerate(b.names) if any(q in x for q in k)]].sum(1);W=s.S@W;part=lambda *k:W[:,[i for i,x in enumerate(b.names) if any(q in x for q in k)]].sum(1)
        M=s.M=fi.spread(s.F,len(P));s.b_leg=smooth(part('upleg','lowleg')*2-.5);s.height=np.load(ROOT/'assets/sculpt.npz')['height'].astype(float);s.up=smooth((s.height+1)/7);s.bulge(P)
        # shorts: where they end, as a smooth number that is 0 at the hem
        hip,kn=J[b.id['l_upleg']],J[b.id['l_lowleg']];u=(kn-hip)/np.linalg.norm(kn-hip);A=np.abs(P[:,0]);leg=np.where(A>-1,((np.c_[A,P[:,1:]]-hip)@u)/np.linalg.norm(kn-hip),0)
        arms=part('uparm','lowarm','wrist','clavicle','index','middle','ring','pinky','thumb');s.sh=np.minimum((look['shorts_leg']-leg)*.42,(hip[1]+look['shorts_waist']-P[:,1]))-10*(arms>.3)
        for _ in range(4):s.sh=np.where(s.sh<-5,s.sh,M@np.maximum(s.sh,-1))
        s.cover=smooth((s.sh+.004)/.012);s.inside=s.sh>-.012;s.sF=s.F[s.inside[s.F].all(1)]
        # a plain head without a face
        c=J[b.id['c_head']]+np.array([0,.075,.018]);h=smooth((part('head','jaw','eye','teeth','tongue')-.35)/.5);v=P-c;r=np.linalg.norm(v,axis=1);s.head=h
        s.plainhead(R);bpy.ops.wm.read_factory_settings(use_empty=True);s.scene=bpy.context.scene;s.setup();s.mats={}
        for k in('steel','plate','pad','frame','cable'):s.mats[k]=s.plain(k,col(look[k]),{'steel':.28,'cable':.4}.get(k,.55),1. if k in('steel','cable') else 0.)
        s.discs(s.mats['plate']);s.leather(s.mats['pad']);s.body=s.mesh('body',s.F,s.skin());s.short=s.mesh('shorts',s.sF,s.cloth());s.objs=[]
    def bulge(s,P):
        """Which joint shortens which muscle, for each side."""
        d=np.load(ROOT/'assets/sculpt.npz');H=[str(x) for x in d['heads']];h=d['head'];R=P[:,0]<0;G=dict(elbow=('bi_long','bi_short','brach','br'),straight=('tri_long','tri_lat','tri_med'),raised=('rear','side','front'),across=('pec','pec_up'),down=('lat','teres'),back=('infra','rhom'),knee=('ham_o','ham_i'),stand=('rf','vl','vm'),toes=('gas_m','gas_l','sol'),hip=('glute',),shrug=('traps',));s.muscle=[]
        for k,g in G.items():
            for j,q in((0,'l_'),(1,'r_')):
                w=(np.isin(h,[H.index(x) for x in g])&(R==bool(j))).astype(float)
                for _ in range(6):w=.4*w+.6*(s.M@w)
                s.muscle.append((k,q,np.nonzero(w>.01)[0],w[w>.01]))
    def tension(s,p):
        """How far each muscle is shortened in this pose, 0 to 1."""
        b=s.b;t,_,_,_=b.joints(p);J=lambda n:t[b.id[n]];U=lambda v:v/np.linalg.norm(v);up=U(J('c_neck')-(J('l_upleg')+J('r_upleg'))/2);o={}
        for q,h in(('l_',1.),('r_',-1.)):
            a,f=U(J(q+'lowarm')-J(q+'uparm')),U(J(q+'wrist')-J(q+'lowarm'));l,c=U(J(q+'lowleg')-J(q+'upleg')),U(J(q+'foot')-J(q+'lowleg'));side=U(J('l_uparm')-J('r_uparm'))*h;ang=lambda x,y:float(np.arccos(np.clip(x@y,-1,1)));e=ang(a,f);k=ang(l,c);hi=ang(a,-up);front=np.cross(side,up)*h;foot=U(J(q+'ball')-J(q+'foot'))
            o.update({('elbow',q):e/2.2,('straight',q):1-e/1.6,('raised',q):hi/1.7,('across',q):.5-.9*float(a@side)+.4*float(a@front),('down',q):1-hi/2.4,('back',q):.35-.9*float(a@front),('knee',q):k/1.6,('stand',q):1-k/1.7,('toes',q):.15+1.1*float(foot@c)-.4,('hip',q):.5-.5*float(l@np.cross(side,up)*h)+.2,('shrug',q):.3+2.2*float(p[b.pid[q+'clavicle_ry']])})
        return o
    def plainhead(s,R):
        """Smooth head without a face: how far the head reaches in each direction, smoothed over directions."""
        from scipy.special import sph_harm_y
        b=s.b;h=smooth((b.part_('head','jaw','eye','teeth','tongue')-.45)/.4);J=b.joints(b.zero)[0]/100;c=J[b.id['c_head']]+np.array([0,.085,.022]);v=R-c;r=np.linalg.norm(v,axis=1);u=v/r[:,None];th=np.arccos(np.clip(u[:,1],-1,1));ph=np.arctan2(u[:,0],u[:,2])
        A=np.stack([(sph_harm_y(l,abs(m),th,ph).real if m>=0 else sph_harm_y(l,abs(m),th,ph).imag) for l in range(6) for m in range(-l,l+1)],1);ear=np.abs(R[:,0])>.074;w=(h>0)*np.where(ear,0.,1.)
        for _ in range(8):x=np.linalg.lstsq(A*w[:,None],r*w,rcond=None)[0];f=A@x;w=(h>0)*np.where(ear,0.,1.)*np.where(r<f-.004,.02,np.where(r>f+.010,.25,1.))
        fc=s.look.get('face',0.);new=c+u*np.where(r<f*.80,f*.93,f)[:,None];new=new+(R-new)*fc*np.where(r<f*.80,0.,1.)[:,None];p,q,k,_=b.joints(b.zero);i=b.id['c_head']
        b.rest=b.rest+qrot(qmul(q[[i]],b.bind[[i],3:7])*np.array([-1,-1,-1,1]),(new-R)*h[:,None]*100)      # carried back to the resting surface
    def setup(s):
        c=s.scene;l=s.look;c.render.engine='CYCLES';c.render.threads_mode='FIXED';c.render.threads=max(1,(__import__('os').cpu_count() or 2)//int(__import__('os').environ.get('SHARE','1')));c.cycles.samples=l['quality'];c.cycles.use_denoising=True;c.cycles.denoising_prefilter='FAST';c.cycles.denoising_quality='BALANCED';c.cycles.denoising_input_passes='RGB_ALBEDO';c.cycles.diffuse_bounces=2;c.cycles.glossy_bounces=2;c.render.film_transparent=True;c.render.resolution_x=c.render.resolution_y=l['size'];c.view_settings.view_transform='AgX';c.view_settings.look='AgX - Medium High Contrast';c.render.image_settings.color_mode='RGBA';c.render.use_persistent_data=True;c.cycles.max_bounces=4
        try:
            p=bpy.context.preferences.addons['cycles'].preferences
            for k in('METAL','OPTIX','CUDA','HIP'):
                try:p.compute_device_type=k;p.get_devices()
                except Exception:continue
                g=[d for d in p.devices if d.type==k]
                if g:
                    for d in p.devices:d.use=d.type==k
                    c.cycles.device='GPU';break
        except Exception:pass
        w=bpy.data.worlds.new('w');c.world=w;w.use_nodes=True;q=w.node_tree.nodes['Background'];q.inputs[0].default_value=(.30,.36,.46,1);q.inputs[1].default_value=l.get('fill',.16)
        bpy.ops.mesh.primitive_plane_add(size=30);f=bpy.context.object;f.is_shadow_catcher=True;s.cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam'));c.collection.objects.link(s.cam);c.camera=s.cam;s.lights=[]
        for e,z,k in l['lights']:
            a=bpy.data.lights.new('l','AREA');a.energy=e;a.size=z;a.color=k;o=bpy.data.objects.new('l',a);c.collection.objects.link(o);s.lights.append(o)
    def plain(s,n,c,rough,metal=0.):
        m=bpy.data.materials.new(n);m.use_nodes=True;b=m.node_tree.nodes['Principled BSDF'];b.inputs['Base Color'].default_value=c;b.inputs['Roughness'].default_value=rough;b.inputs['Metallic'].default_value=metal;return m
    def discs(s,m):
        """Raised rim, hub and two rings on every round weight, drawn from the distance to its middle."""
        t=m.node_tree;N=t.nodes;K=t.links.new;p=N['Principled BSDF'];c=N.new('ShaderNodeTexCoord');q=N.new('ShaderNodeSeparateXYZ');K(c.outputs['Generated'],q.inputs[0]);w=N.new('ShaderNodeCombineXYZ')
        for i in(0,1):K(q.outputs[i],w.inputs[i])
        d=N.new('ShaderNodeVectorMath');d.operation='DISTANCE';d.inputs[1].default_value=(.5,.5,0);K(w.outputs[0],d.inputs[0]);r=N.new('ShaderNodeValToRGB');e=r.color_ramp.elements;e[0].position=0.;e[0].color=(1,1,1,1);e[1].position=.5;e[1].color=(1,1,1,1)
        for x,v in((.09,1),(.105,.35),(.28,.35),(.29,.0),(.305,.0),(.315,.35),(.40,.35),(.42,1)):z=e.new(x);z.color=(v,v,v,1)
        K(d.outputs['Value'],r.inputs[0]);b=N.new('ShaderNodeBump');b.inputs['Distance'].default_value=.012;b.inputs['Strength'].default_value=.8;K(r.outputs[0],b.inputs['Height']);K(b.outputs[0],p.inputs['Normal']);p.inputs['Roughness'].default_value=.42
    def leather(s,m):
        t=m.node_tree;N=t.nodes;c=N.new('ShaderNodeTexCoord');v=N.new('ShaderNodeTexVoronoi');v.inputs['Scale'].default_value=260.;t.links.new(c.outputs['Object'],v.inputs['Vector']);b=N.new('ShaderNodeBump');b.inputs['Distance'].default_value=.0008;b.inputs['Strength'].default_value=.4;t.links.new(v.outputs['Distance'],b.inputs['Height']);t.links.new(b.outputs[0],N['Principled BSDF'].inputs['Normal']);N['Principled BSDF'].inputs['Roughness'].default_value=.42
    def mesh(s,n,F,mat):
        m=bpy.data.meshes.new(n);k=len(s.S.indptr)-1;m.vertices.add(k);m.loops.add(len(F)*3);m.polygons.add(len(F));m.loops.foreach_set('vertex_index',F.ravel().astype('i4'));m.polygons.foreach_set('loop_start',np.arange(len(F),dtype='i4')*3);m.update();m.shade_smooth();m.materials.append(mat);o=bpy.data.objects.new(n,m);s.scene.collection.objects.link(o)
        g=s.height
        for _ in range(14):g=g*.4+.6*(s.M@g)
        for a in('main','help','hem','cav','core','seam'):m.attributes.new(a,'FLOAT','POINT')
        m.attributes.new('fibre','FLOAT_VECTOR','POINT').data.foreach_set('vector',s.fib.astype('f4').ravel());m.attributes['hem'].data.foreach_set('value',s.sh.astype('f4'));m.attributes['cav'].data.foreach_set('value',np.clip((g-s.height)*.45,0,1).astype('f4'));return o
    def skin(s):
        l=s.look;m=bpy.data.materials.new('body');m.use_nodes=True;t=m.node_tree;N=t.nodes;K=t.links.new;p=N['Principled BSDF'];p.inputs['Roughness'].default_value=.46
        at=lambda n,o='Fac':(lambda q:(setattr(q,'attribute_name',n),q.outputs[o])[1])(N.new('ShaderNodeAttribute'))
        def math_(op,a,b=None,c=None):
            q=N.new('ShaderNodeMath');q.operation=op
            for i,v in enumerate((a,b,c)):
                if v is None:continue
                if isinstance(v,(int,float)):q.inputs[i].default_value=v
                else:K(v,q.inputs[i])
            return q.outputs[0]
        def mix(f,a,b):
            q=N.new('ShaderNodeMix');q.data_type='RGBA'
            K(f,q.inputs[0]) if not isinstance(f,float) else setattr(q.inputs[0],'default_value',f)
            for i,v in((6,a),(7,b)):
                if isinstance(v,tuple):q.inputs[i].default_value=v
                else:K(v,q.inputs[i])
            return q.outputs[2]
        mp=N.new('ShaderNodeMapping');mp.vector_type='POINT';mp.inputs['Scale'].default_value=l.get('fibre_scale',(330,60,14));K(at('fibre','Vector'),mp.inputs[0]);no=N.new('ShaderNodeTexNoise');no.inputs['Scale'].default_value=1.;no.inputs['Detail'].default_value=3.;K(mp.outputs[0],no.inputs[0]);f=no.outputs[0]
        level=N.new('ShaderNodeValue');level.name='level';level.outputs[0].default_value=1.;lv=level.outputs[0]
        a=at('main');on=math_('GREATER_THAN',a,.5);h=math_('SMOOTH_MIN',at('help'),1.,.1);h=math_('MULTIPLY',math_('MULTIPLY',h,lv),l['helping_strength'])
        q=N.new('ShaderNodeMapRange');q.inputs[1].default_value=.34;q.inputs[2].default_value=.60;K(f,q.inputs[0]);hot=mix(q.outputs[0],col(l['main_dark']),col(l['main_muscle']));hot=mix(math_('MULTIPLY',at('core'),math_('MULTIPLY',math_('MULTIPLY',lv,lv),l['core_strength'])),hot,col(l['main_core']));rest=mix(q.outputs[0],tuple(np.array(col(l['main_dark']))*.8),tuple(np.array(col(l['main_muscle']))*np.array([.62,.6,.7,1])))
        tc=N.new('ShaderNodeTexCoord');bl=N.new('ShaderNodeTexNoise');bl.inputs['Scale'].default_value=9.;bl.inputs['Detail'].default_value=4.;K(tc.outputs['Object'],bl.inputs[0]);po=N.new('ShaderNodeTexNoise');po.inputs['Scale'].default_value=420.;po.inputs['Detail'].default_value=2.;K(tc.outputs['Object'],po.inputs[0])
        base=np.array(col(l['mannequin']));tone=mix(bl.outputs[0],tuple(base*np.array([.90,.89,.89,1])),tuple(np.minimum(base*np.array([1.08,1.07,1.06,1]),1)));tone=mix(math_('MULTIPLY',at('cav'),float(l.get('groove_shade',.0))),tone,tuple(base*np.array([.42,.36,.35,1])))
        K(mix(on,mix(h,tone,col(l['helping_muscle'])),mix(lv,rest,hot)),p.inputs['Base Color']);K(math_('ADD',math_('MULTIPLY',bl.outputs[0],.22),.36),p.inputs['Roughness']);p.inputs['Subsurface Weight'].default_value=.18;p.inputs['Subsurface Radius'].default_value=(1.,.45,.3);p.inputs['Subsurface Scale'].default_value=.012
        edge=math_('MAXIMUM',math_('LESS_THAN',math_('ABSOLUTE',math_('SUBTRACT',a,.5)),.06),math_('GREATER_THAN',at('seam'),.5));glow=mix(math_('MULTIPLY',on,lv),(0,0,0,1),tuple(np.array(col(l['main_muscle']))*l['muscle_light']))
        # light along the outline of the figure, stronger from above
        fr=N.new('ShaderNodeLayerWeight');fr.inputs['Blend'].default_value=.5;ge=N.new('ShaderNodeNewGeometry');sx=N.new('ShaderNodeSeparateXYZ');K(ge.outputs['Normal'],sx.inputs[0]);rim=math_('MULTIPLY',math_('POWER',fr.outputs['Facing'],l['rim_width']),math_('MULTIPLY_ADD',sx.outputs[2],.5,.62));ad=N.new('ShaderNodeMix');ad.data_type='RGBA';ad.blend_type='ADD';ad.inputs[0].default_value=1.;K(glow,ad.inputs[6]);K(mix(rim,(0,0,0,1),tuple(np.array(col(l['rim_colour']))*l['rim_light'])),ad.inputs[7]);glow=mix(edge,ad.outputs[2],tuple(np.array(col(l['edge_glow']))*l['edge_light']));K(glow,p.inputs['Emission Color']);p.inputs['Emission Strength'].default_value=1.
        bu=N.new('ShaderNodeBump');bu.inputs['Distance'].default_value=.0016;K(on,bu.inputs['Strength']);K(f,bu.inputs['Height']);b2=N.new('ShaderNodeBump');b2.inputs['Distance'].default_value=.0003;b2.inputs['Strength'].default_value=.5;K(po.outputs[0],b2.inputs['Height']);K(b2.outputs[0],bu.inputs['Normal']);K(bu.outputs[0],p.inputs['Normal']);s.level=level;return m
    def cloth(s):
        m=s.plain('shorts',col(s.look['shorts']),.8);t=m.node_tree;N=t.nodes;a=N.new('ShaderNodeAttribute');a.attribute_name='hem';g=N.new('ShaderNodeMath');g.operation='GREATER_THAN';g.inputs[1].default_value=0.;t.links.new(a.outputs['Fac'],g.inputs[0]);t.links.new(g.outputs[0],N['Principled BSDF'].inputs['Alpha'])
        # a working muscle under the shorts is shown as a printed panel on the cloth
        a=N.new('ShaderNodeAttribute');a.attribute_name='main';q=N.new('ShaderNodeMapRange');q.inputs[1].default_value=.49;q.inputs[2].default_value=.51;x=N.new('ShaderNodeMix');x.data_type='RGBA';x.inputs[6].default_value=col(s.look['shorts']);x.inputs[7].default_value=tuple(np.array(col(s.look['main_muscle']))*np.array([.72,.6,.6,1]));t.links.new(a.outputs['Fac'],q.inputs[0]);t.links.new(q.outputs[0],x.inputs[0]);t.links.new(x.outputs[2],N['Principled BSDF'].inputs['Base Color'])
        tc=N.new('ShaderNodeTexCoord');P=N['Principled BSDF'];last=None
        for scale,stretch,dist in((1.,(26,26,5),.0045),(1.,(900,900,900),.0003)):
            mp=N.new('ShaderNodeMapping');mp.inputs['Scale'].default_value=stretch;t.links.new(tc.outputs['Object'],mp.inputs[0]);no=N.new('ShaderNodeTexNoise');no.inputs['Scale'].default_value=scale;no.inputs['Detail'].default_value=1.5;t.links.new(mp.outputs[0],no.inputs[0]);bu=N.new('ShaderNodeBump');bu.inputs['Distance'].default_value=dist;bu.inputs['Strength'].default_value=.55;t.links.new(no.outputs[0],bu.inputs['Height'])
            if last:t.links.new(last,bu.inputs['Normal'])
            last=bu.outputs[0]
        t.links.new(last,P.inputs['Normal']);P.inputs['Sheen Weight'].default_value=.25;P.inputs['Sheen Roughness'].default_value=.5;return m
    def muscles(s,main,help):
        G=lambda k:s.vote[:,[s.names.index(x) for x in k]].sum(1) if k else np.zeros(len(s.vote),'f4')
        for o,k in((s.body,main),(s.short,[x for x in main if x in('glutes','side_glutes','quads','hamstrings')])):o.data.attributes['main'].data.foreach_set('value',G(k).astype('f4'))
        a=G(main)
        for _ in range(30):a=a*.4+.6*(s.M@a)
        s.belly=smooth((a-.45)/.55);s.body.data.attributes['core'].data.foreach_set('value',(s.belly*s.up).astype('f4'))
        # a bright line also between two working muscles
        one=[('lower_traps','mid_traps','upper_traps','rhomboids'),('upper_chest','lower_chest'),('rear_delts','side_delts','front_delts'),('biceps',),('brachialis','brachioradialis'),('abs',),('obliques','serratus'),('side_glutes','outer_thigh')];one+=[(n,) for n in s.names if not any(n in g for g in one)]
        v=np.sort(np.stack([G([x for x in main if x in g]) for g in one],1),1)[:,-2:];s.body.data.attributes['seam'].data.foreach_set('value',(np.clip(1-(v[:,1]-v[:,0])/.36,0,1)*(v.sum(1)>.7)).astype('f4'))
        s.body.data.attributes['help'].data.foreach_set('value',(G(help)*(.45+.55*s.up)).astype('f4'))
    def show(s,V,level=1.,pose=None):
        hh=s.height
        if pose is not None:
            hh=hh.copy();o=s.tension(pose)
            for k,q,i,w in s.muscle:hh[i]+=s.height[i]*w*(float(smooth(o[k,q]))-.35)*s.look['bulge']
        P=s.S@V.astype(float);n=fi.normals(P,s.F);P=P+n*((hh*s.look['muscle_relief']+s.belly*level*s.look.get('swell_mm',0.))/1000*(1-s.cover))[:,None]
        # shorts lie over the body, smoothed so that they hang like cloth
        C=P+n*.004
        for _ in range(28):C=C+(s.M@C-C)*(s.inside*.6)[:,None]
        nc=fi.normals(C,s.F);gap=((C-P)*n).sum(1);C=C+nc*np.maximum(.005-gap,0)[:,None];C=C+(s.M@C-C)*(s.inside*.5)[:,None]
        P=P-n*(.006*s.cover)[:,None];s.level.outputs[0].default_value=level
        for o,q in((s.body,P),(s.short,C)):o.data.vertices.foreach_set('co',B(q).astype('f4').ravel());o.data.update()
    def gear(s,parts):
        while len(s.objs)<len(parts):
            k=parts[len(s.objs)][0]
            if k=='rod':bpy.ops.mesh.primitive_cylinder_add(vertices=48,radius=1,depth=1)
            else:bpy.ops.mesh.primitive_cube_add(size=1)
            o=bpy.context.object;o.data.materials.append(s.mats[parts[len(s.objs)][-1]]);o.data.shade_smooth() if k=='rod' else None;v=o.modifiers.new('b','BEVEL');v.width=.016 if parts[len(s.objs)][-1]=='pad' else .006;v.segments=4;v.limit_method='ANGLE'
            if k=='rod':v.width=.0025
            o['kind']=k;s.objs.append(o);s.solid(o,parts[len(s.objs)-1])
        for o,q in zip(s.objs,parts):s.place(o,q)
    def solid(s,o,q):
        """Real size goes into the mesh, so that bevels stay round."""
        S=Matrix.Diagonal((q[3],q[3],1,1)) if q[0]=='rod' else Matrix.Diagonal((q[2][0],q[2][2],q[2][1],1));o.data.transform(S)
    def place(s,o,q):
        if q[0]=='rod':
            a,b=Vector(B(np.array(q[1],float))),Vector(B(np.array(q[2],float)));d=b-a;o.matrix_world=Matrix.Translation((a+b)/2)@d.to_track_quat('Z','Y').to_matrix().to_4x4()@Matrix.Diagonal((1,1,d.length,1))
        else:o.matrix_world=Matrix.Translation(Vector(B(np.array(q[1],float))))@(Matrix.Rotation(q[3],4,'X') if q[0]=='slab' else Matrix.Identity(4))
    def aim(s,yaw,pts,tilt=.12):
        """Camera on a circle around the figure, framed so that everything important stays in the picture."""
        y=math.radians(yaw);dir_=Vector((math.sin(y)*math.cos(tilt),-math.cos(y)*math.cos(tilt),math.sin(tilt)));q=dir_.to_track_quat('Z','Y');R=np.array(q.to_matrix());p=B(pts)@R;lo,hi=p.min(0),p.max(0);c=(lo+hi)/2;size=max(hi[0]-lo[0],hi[1]-lo[1])*1.12;d=size*3.2;cen=R@np.array([c[0],c[1],c[2]])
        s.cam.data.lens_unit='FOV';s.cam.data.angle=2*math.atan(size/2/d);s.cam.matrix_world=Matrix.Translation(Vector(cen)+dir_*d)@q.to_matrix().to_4x4()
        rot=lambda a,e,r:Vector(cen)+Vector((math.sin(y+a)*math.cos(e),-math.cos(y+a)*math.cos(e),math.sin(e)))*r
        for o,(a,e,r) in zip(s.lights,s.look['light_places']):o.location=rot(a,e,r);o.rotation_euler=(Vector(cen)-o.location).to_track_quat('-Z','Y').to_euler()
    def shoot(s,file):
        s.scene.render.filepath=str(file);bpy.ops.render.render(write_still=True);im=Image.open(file).convert('RGBA');w=im.width;y,x=np.mgrid[0:w,0:w]/w-.5;g=np.exp(-((x*1.5)**2+((y-.12)*1.7)**2)*3)[...,None];h=lambda k:np.array([int(s.look[k][i:i+2],16) for i in(1,3,5)],float);bg=h('background')*(1-g)+h('background_glow')*g;bg=np.random.default_rng(1).uniform(-.5,.5,bg.shape)+bg;im=Image.alpha_composite(Image.fromarray(np.dstack([np.clip(bg,0,255),np.full(x.shape,255)]).astype('u1')),im).convert('RGB');s.bloom(im).save(file)
    def bloom(s,im):
        """Soft light around everything that glows: the bright lines, the outline and the working muscles."""
        from PIL import ImageFilter
        a=np.asarray(im,float)/255;hi,lo=a.max(2),a.min(2);w=a*np.clip((hi-lo-.16)/.3,0,1)[...,None]*hi[...,None];g=Image.fromarray(np.clip(w*255,0,255).astype('u1'));z=im.width;o=a
        for r,k in((.006,.55),(.018,.40),(.045,.30)):o=1-(1-o)*(1-np.clip(np.asarray(g.filter(ImageFilter.GaussianBlur(r*z)),float)/255*k*s.look['glow'],0,1))
        return Image.fromarray(np.clip(o*255+.5,0,255).astype('u1'))
def framing(m,every=5):
    p=[v[::20] for v in m['V'][::every]]
    for g in m['gear'][::every]:
        for q in g:
            if q[-1] in('steel','pad','plate') and q[0]=='rod' and max(abs(q[1][0]),abs(q[2][0]))<1.05 and max(q[1][1],q[2][1])<2:
                    p.append(np.array([q[1],q[2]],'f4'))
                    if q[-1]=='plate':p.append(np.array([np.add(q[1],(0,a,c)) for a,c in((q[3],0),(-q[3],0),(0,q[3]),(0,-q[3]))],'f4'))
    return np.concatenate(p)
if __name__=='__main__':
    import time;look=json.load(open(ROOT/'look.json'));look['size']=int(sys.argv[1]);look['quality']=int(sys.argv[2]);out=ROOT/'img';st=None
    for a in sys.argv[3:]:
        name,*ks=a.split(':');m=pickle.load(open(ROOT/f'moves/{name}.pkl','rb'));t=time.time();st=Stage(look);x=m['x'];st.muscles(x['main'],x['help']);st.aim(x['view'],framing(m));n=len(m['V'])
        for k in ks:i=round(float(k)*(n-1));st.show(st.b.pose(m['P'][i]),.35+.65*float(k));st.gear(m['gear'][i]);st.shoot(out/f'{name}-{int(float(k)*100):03d}.png')
        print('DREW',name,round(time.time()-t,1),flush=True)
