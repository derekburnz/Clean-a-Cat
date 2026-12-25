import json,sys,glob,collections
R=collections.defaultdict(set)
for f in sys.argv[1:]:
    try: d=json.load(open(f))
    except Exception: continue
    n=f.split('/')[-1][:-5]; size,sc=n.split('-',1); T=[]
    def w(o):
        if isinstance(o,dict):
            if o.get('text') and 'path' in o and o.get('tw'): T.append(o)
            for v in o.values(): w(v)
        elif isinstance(o,list):
            for v in o: w(v)
    w(d)
    def box(o):
        x=o['x'];tx=o.get('tx')
        if tx=='Center': x=o['x']+(o['w']-o['tw'])/2
        elif tx=='Right': x=o['x']+o['w']-o['tw']
        y=o['y']+(o['h']-o['th'])/2
        b=[x,y,x+o['tw'],y+o['th']]; c=o.get('clip')
        if c: b=[max(b[0],c[0]),max(b[1],c[1]),min(b[2],c[2]),min(b[3],c[3])]
        return b
    for i,a in enumerate(T):
        A=box(a)
        if A[2]-A[0]<2 or A[3]-A[1]<4: continue
        if a['tw']>a['w']+1 and '\n' not in a['text']: R[('OVER',a['text'][:28],a['path'].split('/')[2] if a['path'].count('/')>2 else '')].add((size,sc,round(a['tw']-a['w'],1)))
        pa=a['path'].split('/')[:3]
        for b in T[i+1:]:
            if b['path'].split('/')[:3]!=pa or a['text']==b['text']: continue
            B=box(b)
            if min(A[2],B[2])-max(A[0],B[0])>2 and min(A[3],B[3])-max(A[1],B[1])>4:
                R[('TT',a['text'][:22]+' | '+b['text'][:22],pa[-1])].add((size,sc,0))
for k,v in sorted(R.items(),key=lambda x:(x[0][2],x[0][0])):
    s=sorted({x[0] for x in v}); print(*k,'::',','.join(s),'::',sorted(v)[0][1],max(x[2] for x in v))
