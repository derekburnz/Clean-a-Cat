import json,sys,collections,re
R=collections.defaultdict(set)
for f in sys.argv[1:]:
    if __import__("re").search("PassInfo|LegendPop|LegendCos|FuseAllSure|ResetAny|SongList|DropHud|OneListLeg|OwnerModeList|LockWhy|StartOver",f): continue
    try: N=json.load(open(f))
    except Exception: continue
    if not isinstance(N,list): N=N.get('nodes',[])
    size,sc=f.split('/')[-1][:-5].split('-',1)
    N=[n for _,n in sorted(enumerate(N),key=lambda t:(t[1]['order'],t[0]))]
    def clip(b,c):
        return [max(b[0],c[0]),max(b[1],c[1]),min(b[2],c[2]),min(b[3],c[3])] if c else b
    for i,a in enumerate(N):
        if not a.get('text') or not a.get('tw') or not a['text'].strip(): continue
        x=a['x'];tx=a.get('tx')
        if tx=='Center': x+=(a['w']-a['tw'])/2
        elif tx=='Right': x+=a['w']-a['tw']
        y=a['y']+(a['h']-a['th'])/2
        A=clip([x+1,y+a['th']*.18,x+a['tw']-1,y+a['th']*.85],a.get('clip'))
        W,H=A[2]-A[0],A[3]-A[1]
        if W<4 or H<3: continue
        for b in N[i+1:]:
            solid=(b['bgT']<.35 and b['class']!='TextLabel') or (b.get('image') and b.get('imageT',0)<.35) or (b['class']=='TextLabel' and b['bgT']<.35)
            if not solid or b['w']<3 or b['h']<3: continue
            if b['path'].startswith(a['path']+'/'): continue
            ins=2 if not b.get('image') else min(b['w'],b['h'])*.14
            B=clip([b['x']+ins,b['y']+ins,b['x']+b['w']-ins,b['y']+b['h']-ins],b.get('clip'))
            ox=min(A[2],B[2])-max(A[0],B[0]); oy=min(A[3],B[3])-max(A[1],B[1])
            if ox>2 and oy>3:
                fr=ox*oy/(W*H)
                pa,pb=a['path'].split('/'),b['path'].split('/')
                # windows over the HUD or another window are meant to cover
                if pa[:3]!=pb[:3]: 
                    if fr>.98 : continue
                    tag='X '
                else: tag='S '
                if "LockShade" in pb: continue
                key=(tag,re.sub(r'\d+','#',a['text'][:26]),re.sub(r'\d+','#','/'.join(pa[-2:])),re.sub(r'\d+','#','/'.join(pb[-3:])))
                R[key].add((size,sc,round(fr,2)))
for k,v in sorted(R.items(),key=lambda t:(t[0][0],t[0][3])):
    print(k[0],k[1],'|',k[2],'<=',k[3],'::',','.join(sorted({x[0] for x in v})),'::',sorted(v)[0][1],max(x[2] for x in v))
