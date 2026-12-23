import sys,math; sys.path.insert(0,'/home/user/Clean-a-Cat/assets/clean-a-cat/blender')
import bpy,common,palette,dirt,cats,props,tools,foam_puffs,stations
import store_art as S, town_gift as G
from common import Builder
from mathutils import Matrix
common.reset_scene(); mat=common.palette_material('/tmp/w/pal.png')
def out(objs,name):
    for o in objs: o.hide_render=False; o.hide_viewport=False; o.hide_set(False)
    common.export_asset(objs,name,'/tmp/w/glb')
    for o in objs: bpy.data.objects.remove(o,do_unlink=True)
import json
out(tools.build_shower(mat),'shower')
meta={}
def cat(name,dirty=False):
    if dirty:
        objs,_,_=dirt.build_dirty(name,mat,'sit'); keep=[]
        for o in objs:
            if any(t in o.name for t in ('_Claw','_Fluff','_Tangle')): bpy.data.objects.remove(o,do_unlink=True)
            else: keep.append(o)
        objs=keep
        for o in objs: 
            if '_Lather' in o.name: common.shade_smooth(o)
    else: objs=cats.build_cat(name,mat,body='sit')
    spec=cats.spec_of(name); k=cats.scale_of(spec,'sit')
    at,tip=props.bow_corner(spec,'sit',name)
    meta[name]={'k':k,'bow':list(at),'bowk':props.bow_scale(name)}
    print(name,meta[name],[o.name for o in objs][:14]); out(objs,'cat_'+name+('_dirty' if dirty else ''))
cat('Marshmallow',True)
for n in ('Ember','Glacier','Rainbow','Frosty'): cat(n)
out(props.build_bow('CleanACat_Bow_Pink',mat),'bow_pink')
out(props.build_bow('CleanACat_Bow_Mint',mat),'bow_mint')
objs,wz=S.clawfoot_bath(mat); meta['wz']=wz; meta['bk']=S.BATH_K; meta['b']=[[o.name]+[list(v) for v in common.bounds([o])] for o in objs]; out(objs,'bath')
out(tools.build_sponge('CleanACat_Tool_Sponge',mat),'sponge')
for i,n in enumerate(foam_puffs.SHAPES): 
    ob=foam_puffs._build(n)(mat); bpy.data.objects.remove(ob[1],do_unlink=True); out(ob[:1],f'puff{i+1}')
fm=Builder(); stations.foam_mound(fm,0,0,0,0.4); out([common.shade_smooth(fm.finalize('Mound',mat,bevel=0))],'mound')
# gift, box and lid apart, same sizes as town_gift.py, hollow so a cat fits
W,H=G.W,G.H
b=Builder(); t=.12
for s in(-1,1):
    b.box_base((s*(W/2-t/2),0,0),(t,W,H),G.BOX); b.box_base((0,s*(W/2-t/2),0),(W-2*t,t,H),G.BOX)
b.box_base((0,0,0),(W-2*t,W-2*t,.1),G.BOX)
for s in(-1,1):
    b.box_base((0,s*(W/2+.012),0.02),(.44,.05,H-.02),G.RIBBON,bevel=False); b.box_base((s*(W/2+.012),0,0.02),(.05,.44,H-.02),G.RIBBON,bevel=False)
box=b.finalize('GiftBox',mat)
l=Builder(); z=G.LID_Z
l.box_base((0,0,0),(G.LID_W,G.LID_W,G.LID_H),G.BOX)
l.box_base((0,0,-.03),(.48,G.LID_W+.06,.5),G.RIBBON,bevel=False); l.box_base((0,0,-.02),(G.LID_W+.08,.44,.52),G.RIBBON,bevel=False)
R=lambda d,a:Matrix.Rotation(math.radians(d),3,a)
for sx in(-1,1): l.sphere((sx*.46,0,2.22-z),.44,G.RIBBON,segments=20,rings=12,scale=(1,.45,.68),rot=R(-28*sx,'Y'))
for sy in(-1,1): l.sphere((0,sy*.42,2.15-z),.38,G.RIBBON,segments=20,rings=12,scale=(.45,1,.68),rot=R(28*sy,'X'))
l.box_base((0,0,1.8-z),(.38,.38,.42),G.KNOT)
lid=l.finalize('GiftLid',mat,location=(0,0,z)); out([box,lid],'gift')
json.dump(meta,open('/tmp/w/glb/meta.json','w'))
