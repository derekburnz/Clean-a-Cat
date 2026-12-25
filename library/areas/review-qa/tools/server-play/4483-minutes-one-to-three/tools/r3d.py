import sys,json,math,time
sys.path.insert(0,'/home/user/live/assets/clean-a-cat/blender')
import numpy as np, bpy, mathutils
import rbx_render as R
W,H=[int(x) for x in sys.argv[1].split('x')]
for f in sys.argv[2:]:
    t=time.time(); d=json.load(open(f)); bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
    # one mesh per colour attribute: all parts of a shape joined
    mat=bpy.data.materials.new('m'); nt=mat.node_tree; bs=next(n for n in nt.nodes if n.type=='BSDF_PRINCIPLED'); at=nt.nodes.new('ShaderNodeVertexColor'); at.layer_name='c'
    em=nt.nodes.new('ShaderNodeEmission'); geo=nt.nodes.new('ShaderNodeNewGeometry'); dot=nt.nodes.new('ShaderNodeVectorMath'); dot.operation='DOT_PRODUCT'; dot.inputs[1].default_value=(.35,.25,.9); mr=nt.nodes.new('ShaderNodeMapRange'); mr.inputs['From Min'].default_value=-1; mr.inputs['From Max'].default_value=1; mr.inputs['To Min'].default_value=.5; mr.inputs['To Max'].default_value=.98; ao=nt.nodes.new('ShaderNodeAmbientOcclusion'); ao.inputs['Distance'].default_value=1.5; ao.samples=4
    mu=nt.nodes.new('ShaderNodeMath'); mu.operation='MULTIPLY'; pw=nt.nodes.new('ShaderNodeMapRange'); pw.inputs['To Min'].default_value=.6
    nt.links.new(geo.outputs['Normal'],dot.inputs[0]); nt.links.new(dot.outputs['Value'],mr.inputs['Value']); nt.links.new(ao.outputs['AO'],pw.inputs['Value']); nt.links.new(mr.outputs[0],mu.inputs[0]); nt.links.new(pw.outputs[0],mu.inputs[1]); nt.links.new(mu.outputs[0],em.inputs['Strength']); nt.links.new(at.outputs['Color'],em.inputs['Color'])
    tr=nt.nodes.new('ShaderNodeBsdfTransparent'); mx=nt.nodes.new('ShaderNodeMixShader'); nt.links.new(at.outputs['Alpha'],mx.inputs[0]); nt.links.new(tr.outputs[0],mx.inputs[1]); nt.links.new(em.outputs[0],mx.inputs[2]); out=next(n for n in nt.nodes if n.type=='OUTPUT_MATERIAL'); nt.links.new(mx.outputs[0],out.inputs['Surface'])
    nt.links.new(at.outputs['Color'],bs.inputs['Base Color']); nt.links.new(at.outputs['Alpha'],bs.inputs['Alpha']); bs.inputs['Roughness'].default_value=.7
    parts=d['parts']; m=d['me']
    if not d['hidden']:
        B=np.array(m[3:]).reshape(3,3); p0=np.array(m[:3])
        for off,s,k in (((0,0,0),(2,2,1),(.2,.45,.75)),((0,1.5,0),(1.2,1.2,1.2),(.98,.8,.55)),((-1.5,0,0),(.95,2,.95),(.98,.8,.55)),((1.5,0,0),(.95,2,.95),(.98,.8,.55)),((-.5,-2,0),(.95,2,.95),(.3,.35,.4)),((.5,-2,0),(.95,2,.95),(.3,.35,.4))):
            p=p0+B@np.array(off); parts.append(dict(c=list(p)+list(B.flatten()),s=s,k=k,a=1,h='box',n='me'))
    V=[];F=[];C=[];nv=0
    base={}
    for sh in ('box','ball','ell','cyl','wedge'):
        me=R._mesh_for(bpy,sh); base[sh]=(np.array([v.co[:] for v in me.vertices]),[tuple(p.vertices) for p in me.polygons])
    faces=[];L=[]
    for p in parts:
        if p['a']<=.02: continue
        qq=(np.array(d['cam'][:3])-np.array(p['c'][:3]))@np.array(p['c'][3:]).reshape(3,3)
        if (abs(qq)<=np.array(p['s'])/2+.05).all(): print('inside',p['n'],p['s']); continue
        s=np.array(p['s'],float)
        if p['h']=='ball': s[:]=s.min()
        if p['h']=='cyl': s[1]=s[2]=min(s[1],s[2])
        v,fs=base[p['h']]; M=np.array(p['c'][3:]).reshape(3,3); q=(v*s)@M.T+np.array(p['c'][:3])
        V.append(np.stack([q[:,0],-q[:,2],q[:,1]],1)); faces+= [tuple(i+nv for i in f) for f in fs]; nv+=len(v)
        C.append(np.tile(np.array(R._linear(p['k'],p['a'])),(len(v),1)))
    me=bpy.data.meshes.new('all'); me.from_pydata(np.concatenate(V).tolist(),[],faces); me.materials.append(mat)
    ca=me.color_attributes.new('c','FLOAT_COLOR','POINT'); ca.data.foreach_set('color',np.concatenate(C).astype(np.float32).flatten()); 
    ob=bpy.data.objects.new('all',me); sc.collection.objects.link(ob)
    c=d['cam']; M=np.array(c[3:]).reshape(3,3); S3=np.array([[1,0,0],[0,0,-1],[0,1,0]],float); rot=S3@M
    cd=bpy.data.cameras.new('c'); cd.sensor_fit='VERTICAL'; cd.angle=math.radians(d['fov']); cd.clip_end=600; cam=bpy.data.objects.new('c',cd); X=np.eye(4); X[:3,:3]=rot; X[:3,3]=S3@np.array(c[:3]); cam.matrix_world=mathutils.Matrix(X.tolist()); sc.collection.objects.link(cam); sc.camera=cam
    sun=bpy.data.objects.new('s',bpy.data.lights.new('s','SUN')); sun.data.energy=2.6; sun.data.angle=.15; sun.rotation_euler=(math.radians(40),math.radians(-20),math.radians(-30)); sc.collection.objects.link(sun)
    w=bpy.data.worlds.new('w'); sc.world=w; bg=next(n for n in w.node_tree.nodes if n.type=='BACKGROUND'); bg.inputs['Color'].default_value=(.6,.78,.95,1); bg.inputs['Strength'].default_value=1.0
    sc.render.engine='CYCLES'; sc.cycles.samples=8; sc.cycles.use_denoising=True; sc.cycles.max_bounces=3; sc.cycles.transparent_max_bounces=16; sc.view_settings.view_transform='Standard'
    sc.render.resolution_x,sc.render.resolution_y=W,H; sc.render.filepath=f.replace('.world.json','.3d.png'); bpy.ops.render.render(write_still=True); print(f,len(parts),round(time.time()-t,1),flush=True)
