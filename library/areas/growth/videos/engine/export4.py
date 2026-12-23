import sys
src=open('/tmp/w/export2.py').read().split("if not only or 'npc' in only:")[0].replace("'/tmp/w/glb2'","'/tmp/w/glb4'")
exec(src)
import tools,stations,store_art as S,wash_room,json
def dirty(n,body='sit'):
    objs,_,_=dirt.build_dirty(n,mat,body); keep=[]
    for o in objs:
        if any(t in o.name for t in ('_Claw','_Tangle')): bpy.data.objects.remove(o,do_unlink=True)
        else:
            if '_Lather' in o.name or '_Fluff' in o.name: common.shade_smooth(o)
            keep.append(o)
    return keep
if 'cats' in only:
    for n in ('Rainbow','Galaxy','Candyfloss'): tryit(lambda:dirty(n),'dirty_'+n)
if 'rest' in only:
    tryit(lambda:cats.build_cat('Rainbow',mat,body='sit'),'cat_Rainbow'); tryit(lambda:cats.build_cat('Rainbow',mat,body='walk'),'walk_Rainbow')
    looks={'Me':{**T.LOOKS['Kit'],'beanie':'spa_bubblegum','top':'spa_mint','patch_sw':'offwhite','backpack':None,'brows':False},'Bea':T.LOOKS['Bea'],'Mo':T.LOOKS['Mo'],'Rae':T.LOOKS['Rae'],'Theo':T.LOOKS['Theo']}
    for n,l in looks.items():
        l={**l,'fine':False}; f=T.Frame(l['body']); meta[n]={'face':f.face,'h0':f.head0,'hh':l['body']['hh'],'hw':l['body']['hw'],'hand':f.hand,'sh':f.shoulder,'arm':f.arm_x,'top':T.top_of(l)}
        tryit(lambda:T.build_figure(n,l,mat),'npc_'+n)
    json.dump(meta,open('/tmp/w/glb4/npc.json','w'))
    tryit(lambda:plot.build_plot_inside(mat),'plot_inside'); tryit(lambda:wash_room.build_wash_room(mat),'wash_room')
    tryit(lambda:tools.build_dryer(mat),'dryer'); tryit(lambda:tools.build_shower(mat),'shower'); tryit(lambda:tools.build_sponge('CleanACat_Tool_Sponge',mat),'sponge'); tryit(lambda:tools.build_towel(mat),'towel')
    tryit(lambda:S.clawfoot_bath(mat)[0],'bath'); tryit(lambda:busy_spa.build_front_desk(mat),'desk'); tryit(lambda:spa_props.build_wait_seats(mat,1),'seats')
