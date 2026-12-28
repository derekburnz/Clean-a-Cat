import math
# Rounded five point star as an SVG path: straight sides, corners cut by quadratic curves.
def star(cx,cy,R,r,tip,dip):
    pts=[]
    for i in range(10):
        a=-math.pi/2+i*math.pi/5; q=R if i%2==0 else r
        pts.append((cx+q*math.cos(a),cy+q*math.sin(a)))
    d=''
    for i,p in enumerate(pts):
        a,b=pts[i-1],pts[(i+1)%10]; c=tip if i%2==0 else dip
        def to(q):
            L=math.dist(p,q); return (p[0]+(q[0]-p[0])*c/L,p[1]+(q[1]-p[1])*c/L)
        s,e=to(a),to(b)
        d+=('M' if i==0 else 'L')+'%.1f %.1f Q%.1f %.1f %.1f %.1f '%(*s,*p,*e)
    return d+'Z'
P=star(256,274,238,136,70,26)
gold=f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512"><defs>
<linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFF08A"/><stop offset=".45" stop-color="#FFD23A"/><stop offset="1" stop-color="#FF9F1C"/></linearGradient>
<linearGradient id="h" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFFFFF" stop-opacity=".95"/><stop offset="1" stop-color="#FFFFFF" stop-opacity=".1"/></linearGradient>
<clipPath id="c"><path d="{P}"/></clipPath></defs>
<path d="{P}" fill="#662E37" stroke="#662E37" stroke-width="58" stroke-linejoin="round"/>
<path d="{P}" fill="url(#g)" stroke="url(#g)" stroke-width="8" stroke-linejoin="round"/>
<g clip-path="url(#c)"><path d="{P}" fill="none" stroke="#FFF7B8" stroke-width="22" transform="translate(0,9)" opacity=".85"/>
<path d="{P}" fill="none" stroke="#E87A0C" stroke-width="26" transform="translate(0,-13)" opacity=".0"/>
<path d="M60 40 L300 40 L120 500 L-40 500Z" fill="url(#h)" opacity=".38"/></g>
<ellipse cx="196" cy="206" rx="30" ry="17" transform="rotate(-38 196 206)" fill="#fff"/><circle cx="163" cy="238" r="9" fill="#fff"/></svg>'''
empty=f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512">
<path d="{P}" fill="#7F7F7F" stroke="#7F7F7F" stroke-width="58" stroke-linejoin="round"/>
<path d="{P}" fill="#EFEFEF" stroke="#EFEFEF" stroke-width="2" stroke-linejoin="round"/></svg>'''
open('/tmp/art/gold.svg','w').write(gold);open('/tmp/art/empty.svg','w').write(empty)
