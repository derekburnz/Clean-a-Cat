src=open('/tmp/w/export4.py').read().split("if 'cats' in only")[0];exec(src)
meta=json.load(open('/tmp/w/glb4/npc.json'))
l={**T.LOOKS['Bea'],'style':'bob','fine':False};n='BeaGirl';f=T.Frame(l['body']);meta[n]={'face':f.face,'h0':f.head0,'hh':l['body']['hh'],'hw':l['body']['hw'],'hand':f.hand,'sh':f.shoulder,'arm':f.arm_x,'top':T.top_of(l)}
tryit(lambda:T.build_figure(n,l,mat),'npc_'+n);json.dump(meta,open('/tmp/w/glb4/npc.json','w'))
