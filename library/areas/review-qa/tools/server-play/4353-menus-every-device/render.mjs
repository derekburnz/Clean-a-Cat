import fs from 'node:fs';import path from 'node:path';
export const PROFILES = [
  { name: 'desktop', width: 1280, height: 720, touch: false, inset: 58 },
  { name: 'laptop', width: 1366, height: 768, touch: false, inset: 58 },
  { name: 'phone', width: 844, height: 390, touch: true, inset: 58 },
  // the phone again with the player's comfort settings at their limits (#181): Roblox's largest text size and fully
  // solid backgrounds (GuiService.PreferredTextSize = Largest, PreferredTransparency = 0), with the comfortSettings
  // switch on so the screens' answer to those settings is what gets checked
  { name: 'phonecomfort', width: 844, height: 390, touch: true, inset: 58, textSize: 'Largest', transparency: 0, flags: ['comfortSettings'] },
];

// More devices, run on their own with --devices: a tablet held
// sideways (iPad Air, 1180 x 820 points), the smallest phone still sold (iPhone SE, 667 x 375) and a console on a
// 1080p TV, which plays with a gamepad (no tap floor, the mouse one stands in for a cursor).
// (issues 2275 and 2380) The two ends of the device range, gated (each on its own machine in check.yml): an iPhone 14
// held sideways with its notch, where 47 points at each side are out of the safe area, so every ScreenGui but a full
// screen cover (ScreenInsets None) is laid out between them and nothing pressable may sit there; and a console on a
// 1080p TV, which plays with a gamepad (no tap floor, the mouse one stands in for a cursor).
const NOTCH_PHONE = { name: 'notchphone', width: 844, height: 390, touch: true, inset: 58, sideInset: 47 };
const CONSOLE = { name: 'console', width: 1920, height: 1080, touch: false, inset: 58, displaySize: 'Large' }; // GuiService.ViewportDisplaySize on a TV
export const EDGE_PROFILES = [NOTCH_PHONE, CONSOLE];

export const DEVICE_PROFILES = [
  { name: 'tablet', width: 1180, height: 820, touch: true, inset: 58 },
  { name: 'smallphone', width: 667, height: 375, touch: true, inset: 58 },
  CONSOLE,
  { name: 'a06', width: 705, height: 338, touch: true, inset: 58 }, // a Galaxy A06's game view in Studio's Device Simulator (800 x 360 screen)
  NOTCH_PHONE,
];

// Dev's switch state (issue 1465), run on their own with --devstate. The scenes above build each window with only
// the switches their own scene names, but dev (and later live) runs with every switch on at once, and that is where
// the #1446 pass found a grid running off a phone, X buttons over the coin pill and cut words. devState: every
// switch in LiveFlags.KEYS except the ones dev holds off (tools/opencloud/dev-switch-hold.txt) reads true for every
// scene; a scene's own flag(name, false) cannot turn one off. The small phone is here at its default switches too,
// so the size iPhone 7 and SE players see is gated on every pull request.
export const DEVSTATE_PROFILES = [
  { name: 'Lphone', width: 844, height: 390, touch: true, inset: 58, sideInset: 47, devState: true },
  { name: 'Lsmall', width: 667, height: 375, touch: true, inset: 58, devState: true },
  { name: 'La06', width: 705, height: 338, touch: true, inset: 58, devState: true },
  { name: 'Lipad', width: 1180, height: 820, touch: true, inset: 58, devState: true },
  { name: 'Lpc', width: 1366, height: 768, touch: false, inset: 58, devState: true },
  { name: 'Lhd', width: 1920, height: 1080, touch: false, inset: 58, devState: true },
  { name: 'Ltv', width: 1920, height: 1080, touch: false, inset: 58, displaySize: 'Large', devState: true },
  { name: 'LphoneXL', width: 844, height: 390, touch: true, inset: 58, sideInset: 47, textSize: 'Largest', devState: true },
  { name: 'LsmallXL', width: 667, height: 375, touch: true, inset: 58, textSize: 'Largest', devState: true },
  { name: 'LipadXL', width: 1180, height: 820, touch: true, inset: 58, textSize: 'Largest', devState: true },
  { name: 'LpcXL', width: 1366, height: 768, touch: false, inset: 58, textSize: 'Largest', devState: true },

  { name: 'phonedev', width: 844, height: 390, touch: true, inset: 58, devState: true },
  { name: 'smallphonedev', width: 667, height: 375, touch: true, inset: 58, devState: true },
  { name: 'smallphone', width: 667, height: 375, touch: true, inset: 58 },
  // (issue 2745) the shortest phone (a Galaxy A06's game view, as a06 above) and the smallest iPad (as ipadmini below)
  // in dev's switch state: the #2714 QA pass found windows running off both that no other size saw
  { name: 'a06dev', width: 705, height: 338, touch: true, inset: 58, devState: true },
  { name: 'ipadminidev', width: 1133, height: 744, touch: true, inset: 58, devState: true },
  // (issue 2873) the Fire 7 (as fire7 below) and the phone with a notch (as notchphone above) in dev's switch state:
  // the #2714 QA pass checked both by hand only; the Fire 7 cut the Cat Index's claimed goal that no other size saw
  { name: 'fire7dev', width: 1024, height: 600, touch: true, inset: 58, devState: true },
  { name: 'notchdev', width: 844, height: 390, touch: true, inset: 58, sideInset: 47, devState: true },
];

// Tablets (players on tablets can leave sooner than on phones), run on their own with --tablets. The
// place keeps Roblox's default landscape orientation, so each is held sideways, in points: iPad mini (1133 x 744),
// a 4:3 iPad (1024 x 768), iPad Pro 12.9 (1366 x 1024), a 16:10 Android tablet (1280 x 800) and a Fire 7 (1024 x 600).
// The 10th-gen iPad (1180 x 820) is 'tablet' in DEVICE_PROFILES.
export const TABLET_PROFILES = [
  { name: 'ipadmini', width: 1133, height: 744, touch: true, inset: 58 },
  { name: 'ipad43', width: 1024, height: 768, touch: true, inset: 58 },
  { name: 'ipadpro', width: 1366, height: 1024, touch: true, inset: 58 },
  { name: 'tab1610', width: 1280, height: 800, touch: true, inset: 58 },
  { name: 'fire7', width: 1024, height: 600, touch: true, inset: 58 },
];

export const LIMITS = {
  tapTouch: 44, // Theme.sizes.touchMin, Apple and Google's own floor
  tapMouse: 36,
  tapSlack: 0.5,
  text: 9, // textTiny 12 at the phone's 0.75 scale
  textSlack: 0.25,
  edge: 2, // px past the screen edge before it counts
  fonts: 2, // Fredoka One and Nunito
  topbarLeft: 184, // Roblox's menu and chat buttons sit left of TopbarInset.Min.X
  overlap: 0.25, // share of the smaller pressable covered by another
  near: 1, // px between what two buttons draw (outlines left out: touching outlines are a look), or text under one
  catcher: 0.2, // a pressable this share of the screen or more is a catcher or a cover (a dim, a reel), not a button
  textInk: 0.2, // a word's outline over its text size with the switch textInk (shared/TextInkViewRules.luau SHARE)
  textInkPale: 1.5, // a solid box under this contrast with its words hides their holes (TextInkViewRules PALE)
  inkFold: 0.04, // an outline thicker than this share of its words' size folds in their holes (TextInkViewRules FOLD)
  coverPic: 0.15, // share of a window's picture a word or button on top of it may hide (issue 2317)
  centre: 2, // px a window's middle may sit from the screen's middle, across (issue 2317)
  cardfit: 2, // px a window's card may run past the screen's bottom or up under the top bar (issue 2483)
  pillMargin: 2, // px between an outlined word and the round end of its pill
  capHeight: 0.72, // a capital's height as a share of the text size (Fredoka One 0.70, Nunito 0.71)
  // (issue 3594) loadsin: what a window gains between the first frame it is drawn and half a second on
  loadsShare: 0.2, // shown pieces, as a share of the first frame's
  loadsPieces: 4, // and at least this many
  loadsPictures: 2, // pictures that arrive late
  loadsWords: 3, // words that arrive late
  coldPictures: 3, // distinct pictures on the first frame that were not preloaded before the window opened
  // (issue 3594) emptyspace: a band across a window's body with nothing drawn in it, taller than a row: more than
  // emptyMin px (a 44 px tap row and its padding) and more than emptyShare of the body
  emptyMin: 56,
  emptyShare: 0.18,
  // (issue 4283) sidespace: a strip down one side of a window's body with nothing drawn in it, this many px and this
  // share of the card wider than the strip at its other side (a block in the middle leaves two alike and is fine)
  sideMin: 56,
  sideShare: 0.1,
};
const px = (n) => `${Math.round(n * 10) / 10}`;
function visibleRect(node) {
  let x1 = node.x;
  let y1 = node.y;
  let x2 = node.x + node.w;
  let y2 = node.y + node.h;
  if (node.clip) {
    x1 = Math.max(x1, node.clip[0]);
    y1 = Math.max(y1, node.clip[1]);
    x2 = Math.min(x2, node.clip[2]);
    y2 = Math.min(y2, node.clip[3]);
  }
  if (x2 - x1 <= 0.5 || y2 - y1 <= 0.5) return null;
  return { x1, y1, x2, y2 };
}
const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]);
const FONT_CSS = {
  FredokaOne: "'Fredoka One', 'Fredoka', 'Arial Rounded MT Bold', sans-serif",
  Nunito: "'Nunito', 'Segoe UI', sans-serif",
};

const IDMAP = JSON.parse(fs.readFileSync('/tmp/idmap.json', 'utf8'));
function sceneSvg(profile, result) {
  const W = profile.width;
  const H = profile.height;
  const parts = [
    `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${W} ${H}" width="${W}" height="${H}" font-family="sans-serif">`,
    `<rect width="${W}" height="${H}" fill="#6d8a6a"/>`,
    `<rect width="${LIMITS.topbarLeft}" height="${profile.inset}" fill="#000" fill-opacity="0.35"/>`,
  ];
  if (profile.touch && result.touchControls !== false) {
    parts.push(`<circle cx="100" cy="${H - 90}" r="60" fill="#fff" fill-opacity="0.18"/>`);
    parts.push(`<circle cx="${W - 60}" cy="${H - 55}" r="35" fill="#fff" fill-opacity="0.18"/>`);
  }
  const ordered = [...result.nodes].map((n, i) => ({ n, i })).sort((a, b) => a.n.order - b.n.order || a.i - b.i);
  let clipId = 0;
  for (const { n } of ordered) {
    const r = visibleRect(n);
    if (!r) continue;
    const rw = r.x2 - r.x1;
    const rh = r.y2 - r.y1;
    const rx = n.r ? ` rx="${px(Math.min(n.r, rw / 2, rh / 2))}"` : '';
    const rotAt = n.rot && !n.image ? ` transform="rotate(${n.rot} ${n.x + n.w / 2} ${n.y + n.h / 2})"` : '';
    const at = `x="${px(r.x1)}" y="${px(r.y1)}" width="${px(rw)}" height="${px(rh)}"${rx}`;
    if (n.bgT < 0.98) parts.push(`<rect ${at} fill="#${n.bg}" fill-opacity="${(1 - n.bgT).toFixed(2)}"${rotAt}/>`);
    // pictures are not downloaded: a tinted box stands in (9-slice faces come out right, icons as a square)
    const pic = n.image && IDMAP[(/(\d{6,})/.exec(n.img || '') || [])[1]];
    if (n.class === 'ViewportFrame') parts.push(`<rect ${at} fill="#8a5" fill-opacity="0.35" stroke="#040" stroke-dasharray="6 3"/>`);
    if (pic && n.imageT < 0.98) {
      const par = n.st === 'Fit' ? 'xMidYMid meet' : n.st === 'Crop' ? 'xMidYMid slice' : 'none';
      clipId += 1;
      parts.push(`<clipPath id="p${clipId}"><rect ${at}/></clipPath>`);
      const rot = n.rot ? ` transform="rotate(${n.rot} ${n.x + n.w / 2} ${n.y + n.h / 2})"` : '';
      let filt = '';
      if (n.ic && n.ic.toLowerCase() !== 'ffffff') {
        const c = [0, 2, 4].map((i) => parseInt(n.ic.slice(i, i + 2), 16) / 255);
        parts.push(`<filter id="f${clipId}" color-interpolation-filters="sRGB"><feColorMatrix values="${c[0]} 0 0 0 0 0 ${c[1]} 0 0 0 0 0 ${c[2]} 0 0 0 0 0 1 0"/></filter>`);
        filt = ` filter="url(#f${clipId})"`;
      }
      parts.push(`<g clip-path="url(#p${clipId})"><image href="file://${pic[0]}" x="${px(n.x)}" y="${px(n.y)}" width="${px(n.w)}" height="${px(n.h)}" preserveAspectRatio="${par}" opacity="${(1 - n.imageT).toFixed(2)}"${rot}${filt}/></g>`);
    } else if (n.image && n.imageT < 0.98) {
      parts.push(
        `<rect ${at} fill="#${n.ic || 'ffffff'}" fill-opacity="${(0.55 * (1 - n.imageT)).toFixed(2)}" stroke="#ffffff" stroke-opacity="0.3" stroke-dasharray="3 3"/>`,
      );
    }
    if (n.bs) {
      const o = n.bs[1] / 2; const r2 = n.r ? ` rx="${px(Math.min(n.r, rw / 2, rh / 2) + o)}"` : '';
      const cl = n.clip ? (clipId += 1, parts.push(`<clipPath id="b${clipId}"><rect x="${px(n.clip[0])}" y="${px(n.clip[1])}" width="${px(n.clip[2] - n.clip[0])}" height="${px(n.clip[3] - n.clip[1])}"/></clipPath>`), `clip-path="url(#b${clipId})"`) : '';
      parts.push(`<g ${cl}><rect x="${px(n.x - o)}" y="${px(n.y - o)}" width="${px(n.w + n.bs[1])}" height="${px(n.h + n.bs[1])}"${r2} fill="none" stroke="#${n.bs[0]}" stroke-width="${px(n.bs[1])}" stroke-opacity="${n.bs[2]}"${rotAt}/></g>`);
    }
    if (n.text !== undefined) {
      const anchor = n.tx === 'Left' ? 'start' : n.tx === 'Right' ? 'end' : 'middle';
      // the words sit inside the label's UIPadding, as Roblox draws them (wordsRect)
      const [pl, pr, pt = 0, pb = 0] = n.pad || [0, 0];
      const tx = n.tx === 'Left' ? n.x + pl : n.tx === 'Right' ? n.x + n.w - pr : n.x + pl + (n.w - pl - pr) / 2;
      const clipped = n.clip !== undefined;
      let open = '';
      if (clipped) {
        clipId += 1;
        parts.push(`<clipPath id="c${clipId}"><rect x="${px(r.x1)}" y="${px(r.y1)}" width="${px(rw)}" height="${px(rh)}"/></clipPath>`);
        open = ` clip-path="url(#c${clipId})"`;
      }
      const outline = n.ts2
        ? ` stroke="#${n.ts2[0]}" stroke-width="${px(n.ts2[1] * 2)}" stroke-opacity="${n.ts2[2]}" paint-order="stroke" stroke-linejoin="round"`
        : '';
      // wrapped text: one line under the other, from the top, the middle or the bottom as the label aligns it
      const rows = n.lines || wrapRows(n);
      const step = rows.length > 1 ? n.th / rows.length : n.th || n.ts;
      const top =
        n.ty === 'Center' || n.ty === undefined
          ? n.y + pt + (n.h - pt - pb) / 2 - (step * (rows.length - 1)) / 2
          : n.ty === 'Top'
            ? n.y + pt + step / 2
            : n.y + n.h - pb - n.th + step / 2;
      rows.forEach((row, i) => {
        parts.push(
          `<text x="${px(tx)}" y="${px(top + i * step)}" dominant-baseline="central" text-anchor="${anchor}" font-size="${px(n.ts)}" fill="#${n.tc}" fill-opacity="${n.ta ?? 1}"${outline} style="font-family:${FONT_CSS[n.font] || 'sans-serif'}"${open}>${esc(row)}</text>`,
        );
      });
    }
  }
  for (const f of process.env.BOXES ? result.findings : []) {
    if (!f.box) continue;
    const colour = f.gated ? (f.fresh ? '#ff2d2d' : '#ff9a2d') : '#2db6ff';
    const [x, y, w, h] = f.box;
    parts.push(
      `<rect x="${px(x)}" y="${px(y)}" width="${px(Math.max(w, 2))}" height="${px(Math.max(h, 2))}" fill="none" stroke="${colour}" stroke-width="2"><title>${esc(`${f.check}: ${f.path} ${f.message}`)}</title></rect>`,
    );
  }
  parts.push('</svg>');
  return parts.join('\n');
}


const P=new Map([...PROFILES,...DEVICE_PROFILES,...TABLET_PROFILES,...DEVSTATE_PROFILES].map(p=>[p.name,p]));
for (const [w,h] of [[1366,705],[1280,720],[1440,820],[1536,800],[1600,900],[1920,1017]]) P.set(`K${w}x${h}`,{name:`K${w}x${h}`,width:w,height:h,touch:false,inset:58});
function wrapRows(n){ const base=String(n.text).split("\n"); const k=Math.round((n.th||0)/(n.ts||1)); if(base.length>1||!n.wrap||k<2) return base; const w=base[0].split(' '); for(let L=1;L<200;L++){ const rows=[]; let c=''; for(const x of w){ if(c&&(c+' '+x).length>L){rows.push(c);c=x}else c=c?c+' '+x:x } rows.push(c); if(rows.length<=k) return rows; } return base; }
for (const d of process.argv.slice(2)) { const sd=path.join(d,'scenes'); for (const f of fs.readdirSync(sd)) { const [name,...r]=f.replace('.json','').split('-'); const nodes=JSON.parse(fs.readFileSync(path.join(sd,f),'utf8')); fs.writeFileSync(path.join(d,f.replace('.json','.svg')),sceneSvg(P.get(name),{nodes,findings:[],scene:r.join('-')})); } }
