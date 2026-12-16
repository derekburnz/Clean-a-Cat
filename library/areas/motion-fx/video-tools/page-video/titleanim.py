#!/usr/bin/env python3
"""Title letter drop as RGBA PNG frames (1920x1080, 30 fps): the letters fall in one by one with a small bounce,
outlined, with the closed parts of letters (A, the hole in a D) filled in the outline colour.

Run: python3 titleanim.py FONT.ttf OUT_DIR FRAMES START "TITLE TEXT"
  FONT    a font you may use in a video. The page video uses Fredoka (OFL) from the google/fonts repo, the
          variable file ofl/fredoka/Fredoka[wdth,wght].ttf; set AXES="700,100" for bold (weight, width).
  FRAMES  how many frames to write (the rest of the outro: the last one is held by the overlay)
  START   seconds into the outro when the first letter starts to fall
Timing: letter k starts at START + 0.08 k, falls for 0.32 s and first reaches its place 41.67% into the fall, so
the last of n letters lands at START + 0.08 (n - 1) + 0.133 s. Put the music's big hit on that frame.
Environment: AXES (variable font axes), SIZE (font size, default 177), TOP, BOTTOM, OUTLINE, SHADOW (r,g,b).
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage as nd

font_path, outdir, nframes, start, text = sys.argv[1], sys.argv[2], int(sys.argv[3]), float(sys.argv[4]), sys.argv[5]
rgb = lambda key, default: tuple(int(v) for v in os.environ.get(key, default).split(","))  # noqa: E731
W, H, fps = 1920, 1080, 30
f = ImageFont.truetype(font_path, int(os.environ.get("SIZE", "177")))
if os.environ.get("AXES"):
    f.set_variation_by_axes([float(v) for v in os.environ["AXES"].split(",")])
d0=ImageDraw.Draw(Image.new('L',(W,H)))
bb=d0.textbbox((0,0),text,font=f); tw,th=bb[2]-bb[0],bb[3]-bb[1]
x0=(W-tw)//2-bb[0]; y0=(H-th)//2-bb[1]-30
yy,xx=np.mgrid[-21:22,-21:22]; disk=xx**2+yy**2<=21**2
letters=[]
for i,ch in enumerate(text):
    if ch==' ': continue
    m=Image.new('L',(W,H),0); d=ImageDraw.Draw(m)
    d.text((x0+d0.textlength(text[:i],font=f),y0),ch,font=f,fill=255)
    G=np.asarray(m)>127; S=nd.binary_fill_holes(nd.binary_dilation(G,disk))
    letters.append((G,S))
ylo,yhi=y0+bb[1]-y0+y0, y0+th
top=np.array(rgb("TOP","255,236,244"));bot=np.array(rgb("BOTTOM","240,128,180"))
Gall=np.zeros((H,W),bool)
for G,S in letters: Gall|=G
r=np.where(Gall.any(1))[0]; t=np.clip((np.arange(H)-r[0])/(r[-1]-r[0]),0,1)[:,None,None]
grad=Image.fromarray(((top*(1-t)+bot*t)*np.ones((1,W,1))).astype('uint8'),'RGB').convert('RGBA')
def lay(mask,blur): return Image.fromarray((mask*255).astype('uint8')).filter(ImageFilter.GaussianBlur(blur))
def sh(a,dy):
    o=np.zeros_like(a)
    if dy>=0: o[dy:]=a[:a.shape[0]-dy]
    else: o[:dy]=a[-dy:]
    return o
def ease(p):  # ease out back
    c=1.4; p=p-1; return 1+(c+1)*p**3+c*p**2
os.makedirs(outdir,exist_ok=True)
fall=0.32; stagger=0.08; drop=-630
for n in range(nframes):
    ts=n/fps-start
    S_all=np.zeros((H,W),bool); G_all=np.zeros((H,W),bool)
    for k,(G,S) in enumerate(letters):
        p=(ts-k*stagger)/fall
        if p<=0: continue
        dy=0 if p>=1 else int(round(drop*(1-ease(p))))
        S_all|=sh(S,dy)
        G_all|=sh(G,dy)
    out=Image.new('RGBA',(W,H),(0,0,0,0))
    if S_all.any():
        out.paste(Image.new('RGBA',(W,H),rgb("SHADOW","48,20,70")+(255,)),(0,0),lay(sh(S_all,15),2.5))
        out.paste(Image.new('RGBA',(W,H),rgb("OUTLINE","92,45,128")+(255,)),(0,0),lay(S_all,0.7))
        out.paste(grad,(0,0),lay(G_all,0.5))
    out.save(f"{outdir}/t{n:04d}.png")
