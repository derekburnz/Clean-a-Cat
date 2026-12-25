import re,glob,os,json,collections
R='/home/user/Clean-a-Cat/'
m={}
for f in glob.glob('library/areas/review-qa/upload-ids/*.txt'):
    for l in open(f,errors='ignore'):
        a=re.search(r'(\d{10,})\s+(assets/\S+\.(?:png|jpg))',l) 
        if a and os.path.exists(R+a[2]): m[a[1]]=R+a[2]
files=collections.defaultdict(list)
for f in glob.glob(R+'assets/**/*.png',recursive=True)+glob.glob(R+'assets/**/*.jpg',recursive=True):
    b=os.path.basename(f)[:-4].lower(); files[b].append(f)
    for p in ('cleanacat_icon_hud_','cleanacat_ui_portrait_pet_','cleanacat_ui_portrait_','cleanacat_ui_','cleanacat_icon_','cleanacat_'):
        if b.startswith(p): files[b[len(p):]].append(f)
        if b.startswith(p): files[b[len(p):].replace('_','')].append(f)
miss=[]
used={}
for f in glob.glob(R+'games/clean-a-cat/src/**/*.luau',recursive=True):
    if '/Audio/' in f: continue
    for l in open(f):
        for a in re.finditer(r'(?:\["([^"]+)"\]|(\w+))\s*=\s*"rbxassetid://(\d+)"',l):
            k=(a[1] or a[2]); used[a[3]]=(k,f[len(R):],l.strip()[:200])
        for i in re.findall(r'rbxassetid://(\d+)',l): used.setdefault(i,('?',f[len(R):],l.strip()[:200]))
for i,(k,f,l) in used.items():
    if i in m: continue
    c=re.search(r'(CleanACat_\w+)',l)
    ks=[k.lower(),k.lower().replace('_','')]
    if c: ks.insert(0,c[1].lower())
    for q in ks:
        if files.get(q): m[i]=files[q][0];break
    else: miss.append((i,k,f,l))
json.dump(m,open('/tmp/idmap.json','w'))
print(len(used),len(m),len(miss))
for x in miss[:70]: print(x[0],x[1],x[2][-30:],x[3][:110])
allf=[f for v in files.values() for f in v]
allf=list(dict.fromkeys(allf))
left=[]
for i,k,f,l in miss:
    cands=[]
    kk=re.sub(r'(?<!^)([A-Z])',r'_\1',k).split('_')
    for s in range(0,len(kk)):
        t=''.join(kk[s:]).lower()
        if len(t)<4: break
        c=[x for x in allf if os.path.basename(x)[:-4].lower().replace('_','').endswith(t) and '/ui/' in x]
        if c: cands=c;break
    if cands: m[i]=cands[0]
    else: left.append(k)
m['118282050361608']=R+'assets/clean-a-cat/ui/icons/hud/CleanACat_Icon_Hud_Settings.png'
h=[x for x in allf if 'Heart' in x and '/hud/' in x]; m['76458853696811']=h[0]
from PIL import Image
os.makedirs('/tmp/pics',exist_ok=True)
out={}
for i,p in m.items():
    if not os.path.exists(p): continue
    o=f'/tmp/pics/{i}.png'
    im=Image.open(p); out[i]=[o,im.size[0],im.size[1]]
    if not os.path.exists(o):
        im=im.convert('RGBA'); im.thumbnail((256,256)); im.save(o)
json.dump(out,open('/tmp/idmap.json','w'))
print(len(out),'left',left)
