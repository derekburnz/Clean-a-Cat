import json,sys,collections,re
R=collections.defaultdict(set)
for f in sys.argv[1:]:
    try: N=json.load(open(f))
    except Exception: continue
    size,sc=f.split('/')[-1][:-5].split('-',1)
    P={}; C=collections.defaultdict(list)
    for n in N:
        P[n['path']]=n; C[n['path'].rsplit('/',1)[0]].append(n)
    for p,ch in C.items():
        par=P.get(p)
        vis=[c for c in ch if (c['bgT']<.9 or c.get('image')) and c['class']!='TextLabel' and c['w']>6 and c['h']>6]
        # rows of same size
        g=collections.defaultdict(list)
        for c in vis: g[(round(c['w']),round(c['h']))].append(c)
        for k,l in g.items():
            if len(l)<3: continue
            for ax,ot,dm in (('x','y','w'),('y','x','h')):
                byo=collections.defaultdict(list)
                for c in l: byo[round(c[ot])].append(c)
                for o,row in byo.items():
                    row.sort(key=lambda c:c[ax])
                    if len(row)<3: continue
                    gaps=[row[i+1][ax]-row[i][ax] for i in range(len(row)-1)]
                    if max(gaps)-min(gaps)>1.6 and max(gaps)-min(gaps)<14: R[('GAP',ax,re.sub(r'\d+','#',p[-46:]))].add((size,sc,round(max(gaps)-min(gaps),1)))
        if par and (par['bgT']<.5):
            for c in vis:
                if c['w']>par['w']*.82 and c['w']<=par['w']-1:
                    l=c['x']-par['x']; r=par['x']+par['w']-c['x']-c['w']
                    if l>=-1 and r>=-1 and abs(l-r)>2.2 and abs(l-r)<20: R[('INSET',re.sub(r'\d+','#',c['path'][-50:]))].add((size,sc,round(l-r,1)))
for k,v in sorted(R.items()): print(*k,'::',','.join(sorted({x[0] for x in v})),'::',sorted(v)[0][1:],len(v))
