# Layer audit (issue 1502): a pale fill on a pale fill on a pale fill, with nothing setting them apart.
import json,sys,os,glob
def lum(h):
    o=[]
    for i in (0,2,4):
        c=int(h[i:i+2],16)/255
        o.append(c/12.92 if c<=0.03928 else ((c+0.055)/1.055)**2.4)
    return 0.2126*o[0]+0.7152*o[1]+0.0722*o[2]
def ratio(a,b):
    x,y=sorted((lum(a),lum(b)),reverse=True); return (x+0.05)/(y+0.05)
PALE=0.62
def apart(child,parent):
    # set apart: fills differ 1.25 to 1, or an edge standing 3 to 1 against the parent's fill
    if ratio(child['bg'],parent['bg'])>=1.25: return True
    bs=child.get('bs')
    if bs:
        if ratio(bs[0],parent['bg'])>=3 and bs[1]>=1.5: return True
    return False
out={}
for f in sorted(glob.glob(sys.argv[1])):
    d=json.load(open(f))
    fills={p['path']:p for p in d if p.get('bg') and p.get('bgT',1)<0.3 and p['w']>=24 and p['h']>=24}
    def up(path):
        while '/' in path:
            path=path.rsplit('/',1)[0]
            if path in fills: return fills[path]
        return None
    hits=[]
    for path,p in fills.items():
        a=up(path)
        if not a: continue
        b=up(a['path'])
        if not b: continue
        if all(lum(x['bg'])>PALE for x in (p,a,b)) and not apart(p,a) and not apart(a,b):
            hits.append(f"{path.split('/Root/')[-1]} {p['bg']} on {a['bg']} on {b['bg']}")
    if hits: out[os.path.basename(f)]=hits
for k,v in out.items():
    print(k,len(v))
    for h in v[:4]: print('   ',h)
print('scenes with hits:',len(out))
