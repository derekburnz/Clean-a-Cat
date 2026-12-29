import sys
src=open('/tmp/w/export4.py').read().split("if 'cats' in only")[0];exec(src)
S_=list(cats.SPECIAL_CATS);print('SPECIAL',S_)
for n in ['Thunder','Glacier','Comet','Galaxy','Cosmo','Pharaoh','HarvestMoon','Wisp','Sunbeam','Starcoat','Lullaby']+S_: tryit(lambda:dirty(n),'dirty_'+n)
