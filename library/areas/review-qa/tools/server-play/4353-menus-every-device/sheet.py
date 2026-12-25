# sheet.py out cols scale file...
import sys
from PIL import Image,ImageDraw
out,cols,sc=sys.argv[1],int(sys.argv[2]),float(sys.argv[3]); fs=sys.argv[4:]
ims=[Image.open(f).convert('RGB') for f in fs]
ims=[i.resize((int(i.width*sc),int(i.height*sc)),Image.LANCZOS) for i in ims]
w=max(i.width for i in ims);h=max(i.height for i in ims)+16
rows=(len(ims)+cols-1)//cols
S=Image.new('RGB',(cols*(w+4),rows*h),'#222');d=ImageDraw.Draw(S)
for k,(i,f) in enumerate(zip(ims,fs)):
    x=(k%cols)*(w+4);y=(k//cols)*h
    d.text((x+3,y+2),f.split('/')[-1][:-4],fill='white');S.paste(i,(x,y+15))
S.save(out,quality=88)
