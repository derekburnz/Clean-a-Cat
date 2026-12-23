import sys,math,traceback; sys.path.insert(0,'/home/user/Clean-a-Cat/assets/clean-a-cat/blender')
import bpy,common,palette,dirt,cats,props,tools,townsfolk as T,plot,town,street,xmas,winter_kit as WK,spa_props,town_kit as TK,store_art as S,busy_spa
from common import Builder
common.reset_scene(); mat=common.palette_material('/tmp/w/pal.png')
import json; meta={}
def out(objs,name):
    if not isinstance(objs,(list,tuple)): objs=[objs]
    objs=list(objs)
    for o in objs: o.hide_render=False; o.hide_viewport=False; o.hide_set(False)
    lo=[min(common.bounds([o])[0][i] for o in objs) for i in range(3)]; hi=[max(common.bounds([o])[1][i] for o in objs) for i in range(3)]
    print('OUT',name,len(objs),[round(v,1) for v in lo],[round(v,1) for v in hi],[o.name for o in objs][:12])
    common.export_asset(objs,name,'/tmp/w/glb2')
    for o in objs: bpy.data.objects.remove(o,do_unlink=True)
def tryit(f,n):
    try: out(f(),n)
    except Exception as e: print('FAIL',n,repr(e)); traceback.print_exc(limit=-2)
only=sys.argv[1:]
_f=T._face
def noface(h,f,look):
    if look.get('beard') or look.get('glasses'):
        l=dict(look); 
        keep=h.box
        def box(c,s,sw,bevel=True,rot=None):
            if sw in (T.FACE_INK,'milk','nose_brick'): return
            keep(c,s,sw,bevel,rot)
        h.box=box; _f(h,f,{**l,'brows':False}); h.box=keep
T._face=noface
_h0=T._hair
def girlhair(h,f,look):
    _h0(h,f,look); bn=look.get('catband')
    if not bn: return
    d=f.d; hw,hd,top,h0=d['hw'],d['hd'],f.head1,f.head0; hc=look['hair']
    for sx in (1,-1):  # locks in front of the shoulders, then the cat ears of the band
        h.box_base((sx*(hw/2-0.1),-d['td']/2-0.1,h0-0.62),(0.3,0.2,0.98),hc)
        h.box_base((sx*(hw/2+0.05),-0.28,h0-0.02),(0.2,0.62,1.2),hc)
        h.pyramid((sx*0.5,-0.05,top+0.1),0.46,0.44,bn,rot=T._ry(-10*sx)); h.pyramid((sx*0.5,-0.18,top+0.11),0.2,0.2,'offwhite',rot=T._ry(-10*sx))
    h.box_base((0,-0.3,top+0.07),(hw+0.2,0.28,0.2),bn)
    for sx in (1,-1): h.box_base((sx*(hw/2+0.13),-0.3,h0+0.75),(0.13,0.28,top+0.26-h0-0.75),bn)
T._hair=girlhair
if not only or 'npc' in only:
    looks={'Me':{**T.LOOKS['Kit'],'beanie':'spa_bubblegum','top':'spa_mint','patch_sw':'offwhite','backpack':None,'brows':False},**{n:T.LOOKS[n] for n in('Bea','Mo','Rae','Theo','Pip','Sunny','Juno')},**T.WINTER_LOOKS}
    looks['MeWinter']={**looks['Me'],'scarf':'shirt_red','scarf_end':False}
    looks['MeGirl']={**looks['Me'],'style':'long','beanie':None,'ears':False,'skirt':'spa_bubblegum','legs':'skin_tan','catband':'spa_bubblegum','pants':None}
    looks['MeGirlWinter']={**looks['MeGirl'],'scarf':'shirt_red','scarf_end':False}
    if 'girl' in only: looks={k:v for k,v in looks.items() if 'Girl' in k}; meta.update(json.load(open('/tmp/w/glb2/npc.json')))
    for n,l in looks.items():
        l={**l,'fine':False}
        f=T.Frame(l['body']); meta[n]={'face':f.face,'h0':f.head0,'hh':l['body']['hh'],'hw':l['body']['hw'],'hand':f.hand,'sh':f.shoulder,'arm':f.arm_x,'top':T.top_of(l)}
        tryit(lambda:T.build_figure(n,l,mat),'npc_'+n)
    json.dump(meta,open('/tmp/w/glb2/npc.json','w'))
if not only or 'cats' in only:
    for n in ('Comet','Ember','Rainbow','Thunder','Lullaby','Starcoat','Sunbeam','Cosmo','HarvestMoon','Pharaoh','Wisp','Galaxy','Peppermint','Glacier'):
        tryit(lambda:cats.build_cat(n,mat,body='sit'),'cat_'+n)
    for n in ('Ember','Rainbow','Lullaby','Cosmo'): tryit(lambda:cats.build_cat(n,mat,body='walk'),'walk_'+n)
if not only or 'dirty' in only:
    def d(n,body):
        objs,_,_=dirt.build_dirty(n,mat,body); keep=[]
        for o in objs:
            if any(t in o.name for t in ('_Claw','_Fluff','_Tangle','_Lather')): bpy.data.objects.remove(o,do_unlink=True)
            else: keep.append(o)
        return keep
    for n in ('Rainbow','Ember'): tryit(lambda:d(n,'sit'),'cat_'+n+'_dirty')
    tryit(lambda:d('Rainbow','walk'),'walk_Rainbow_dirty')
if not only or 'sets' in only:
    tryit(lambda:plot.build_plot_inside(mat),'plot_inside')
    tryit(lambda:plot.build_plot_big(mat),'plot_big')
    tryit(lambda:town.build_town_ring(mat),'town_ring')
    tryit(lambda:street.build_street_wide(mat),'street_wide')
    tryit(lambda:xmas.build_town_winter(mat),'town_winter')
    tryit(lambda:xmas.build_lit_tree(mat),'lit_tree')
    tryit(lambda:spa_props.build_carrier(mat),'carrier')
    tryit(lambda:busy_spa.build_front_desk(mat),'desk')
    import wash_room; tryit(lambda:wash_room.build_wash_room(mat),'wash_room')
if 'more' in only:
    def d(n,body):
        objs,_,_=dirt.build_dirty(n,mat,body); keep=[]
        for o in objs:
            if any(t in o.name for t in ('_Claw','_Fluff','_Tangle','_Lather')): bpy.data.objects.remove(o,do_unlink=True)
            else: keep.append(o)
        return keep
    tryit(lambda:d('Wisp','sit'),'cat_Wisp_dirty'); tryit(lambda:d('Wisp','walk'),'walk_Wisp_dirty')
    for n in ('Wisp','Peppermint'): tryit(lambda:cats.build_cat(n,mat,body='walk'),'walk_'+n)
    for n in ('Frosty','Snowdrop','Marshmallow','Candyfloss','Cherry'): tryit(lambda:cats.build_cat(n,mat,body='sit'),'cat_'+n)
    tryit(lambda:spa_props.build_wait_seats(mat,1),'seats')
    import winter_dress; tryit(lambda:winter_dress.build_spa_front(mat),'front_winter')
