# The Achievements tab's trophy (issue 5174): python3 trophy.py out.svg, then render it at 512 x 512.
import math, sys

INK = "#662E37"


def star(cx, cy, R, r):
    pts = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        q = R if i % 2 == 0 else r
        pts.append("%.1f %.1f" % (cx + q * math.cos(a), cy + q * math.sin(a)))
    return "M" + "L".join(pts) + "Z"


CUP = "M122 66 H390 Q398 66 398 76 C398 206 352 300 256 300 C160 300 114 206 114 76 Q114 66 122 66Z"
LEFT = "M124 112 H58 C54 190 92 238 158 244"
RIGHT = "M388 112 H454 C458 190 420 238 354 244"
STEM = "M222 288 H290 L304 372 H208Z"
FOOT = "M150 366 H362 Q378 366 380 382 L390 446 Q392 462 376 462 H136 Q120 462 122 446 L132 382 Q134 366 150 366Z"
STAR = star(256, 172, 74, 34)
body = "".join(f'<path d="{d}" stroke-width="44"/>' for d in (CUP, STEM, FOOT))
svg = f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512"><defs>
<linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFF08A"/><stop offset=".45" stop-color="#FFD23A"/><stop offset="1" stop-color="#FF9F1C"/></linearGradient>
<linearGradient id="p" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FF7FA8"/><stop offset="1" stop-color="#D93F74"/></linearGradient>
<clipPath id="c"><path d="{CUP}"/></clipPath></defs>
<g fill="{INK}" stroke="{INK}" stroke-linejoin="round" stroke-linecap="round">{body}</g>
<g fill="none" stroke-linejoin="round" stroke-linecap="round">
<g stroke="{INK}" stroke-width="78"><path d="{LEFT}"/><path d="{RIGHT}"/></g>
<g stroke="#FFB52B" stroke-width="34"><path d="{LEFT}"/><path d="{RIGHT}"/></g></g>
<path d="{STEM}" fill="#F0901A"/>
<path d="{CUP}" fill="{INK}" stroke="{INK}" stroke-width="44" stroke-linejoin="round"/>
<path d="{CUP}" fill="url(#g)"/>
<g clip-path="url(#c)"><path d="M150 40 H206 C196 160 214 240 262 310 H190 C146 240 136 150 150 40Z" fill="#fff" opacity=".45"/>
<path d="M100 66 H412 V92 H100Z" fill="#FFF7B8" opacity=".9"/></g>
<path d="{STAR}" fill="{INK}" stroke="{INK}" stroke-width="30" stroke-linejoin="round"/>
<path d="{STAR}" fill="#fff" stroke="#fff" stroke-width="6" stroke-linejoin="round"/>
<path d="{FOOT}" fill="url(#p)"/><path d="M152 378 H360 L363 396 H149Z" fill="#fff" opacity=".4"/></svg>'''
open(sys.argv[1], "w").write(svg)
