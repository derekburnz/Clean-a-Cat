src=open('/tmp/w/export4.py').read().split("if 'cats' in only")[0];exec(src)
for n in ('Ember','Thunder','Comet','Glacier'): tryit(lambda:dirty(n),'dirty_'+n)
tryit(lambda:cats.build_cat('Ember',mat,body='walk'),'walk_Ember')
tryit(lambda:dirty('Ember','walk'),'dwalk_Ember')
