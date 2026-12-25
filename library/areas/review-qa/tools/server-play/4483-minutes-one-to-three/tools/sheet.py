import sys
from PIL import Image
o,*f=sys.argv[1:]; r=(len(f)+1)//2; im=Image.new('RGB',(1690,393*r))
for i,x in enumerate(f): im.paste(Image.open(x).convert('RGB'),((i%2)*846,i//2*393))
im.save(o)
