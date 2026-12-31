// The UI gate's checks, baseline and report (uigate.mjs). Every number is in real screen pixels, after UIScale.
import fs from 'node:fs';
import path from 'node:path';

// The ui-review skill's three sizes. inset is Roblox's top bar (GuiService:GetGuiInset()).
export const PROFILES = [
  { name: 'desktop', width: 1280, height: 720, touch: false, inset: 58 },
  { name: 'laptop', width: 1366, height: 768, touch: false, inset: 58 },
  { name: 'phone', width: 844, height: 390, touch: true, inset: 58 },
  // the phone again with the player's comfort settings at their limits (#181): Roblox's largest text size and fully
  // solid backgrounds (GuiService.PreferredTextSize = Largest, PreferredTransparency = 0), with the comfortSettings
  // switch on so the screens' answer to those settings is what gets checked
  { name: 'phonecomfort', width: 844, height: 390, touch: true, inset: 58, textSize: 'Largest', transparency: 0, flags: ['comfortSettings', 'textSizeFit', 'bigTextMenus', 'bigTextTrue'], parts: 4 },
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
  // (issue 4482) the laptop in dev's switch state: every size above is a touch screen, and between 720 and 1080 px high
  // a mouse window has the least room. The Christmas Pass's Paid row was cut there on live (issue 4476), unseen here
  { name: 'laptopdev', width: 1366, height: 768, touch: false, inset: 58, devState: true },
  // (issue 4512) the shortest phone with Roblox's largest text, in dev's switch state. Only phonecomfort drew the
  // largest text, on a taller phone with the default switches, so Studio's Galaxy A06 showed words over half of every
  // menu picture that no size here had seen
  { name: 'a06bigdev', width: 705, height: 338, touch: true, inset: 58, textSize: 'Largest', devState: true },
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
  textInkMost: 0.6, // the widest outline words may have, as a share of their size (issue 4512)
  textInkPale: 1.5, // a solid box under this contrast with its words hides their holes (TextInkViewRules PALE)
  inkFold: 0.04, // an outline thicker than this share of its words' size folds in their holes (TextInkViewRules FOLD)
  coverPic: 0.15, // share of a window's picture a word or button on top of it may hide (issue 2317)
  coverOwn: 0.34, // share of a HUD button's own picture its word may hide (issue 4512): up to 31% at the normal text size (the text floor on the smallest phone)
  centre: 2, // px a window's middle may sit from the screen's middle, across (issue 2317)
  cardfit: 2, // px a window's card may run past the screen's bottom or up under the top bar (issue 2483)
  outwindow: 3, // px a word or button may stick out of its window's card (issue 4615)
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

// (issue 5166) What Roblox writes on a new TextLabel, TextButton and TextBox until a script sets Text. Each class
// against its own word: a cat is called Button, and that name on a TextLabel was written.
const UNWRITTEN = { TextLabel: 'Label', TextButton: 'Button', TextBox: 'TextBox' };

// gate: fails the run when new; warn: in the report only
const GATED = new Set(['centre', 'corners', 'closecoins', 'tap', 'text', 'offscreen', 'topbar', 'notch', 'fonts', 'jitter', 'error', 'tiles', 'strokeclip', 'darkstroke', 'cut', 'coverpic', 'unwritten']);

// The HUD's buttons (a tile can sit on its neighbours, or a key badge half under one): a Components/Button is a holder with a Depth frame (the outlined shape) and a Face. What a
// tile draws is every piece under it, each grown by its outline (UIStroke Border draws outside the box): the
// square, its label, a key cap, a red dot, a glow. The invisible Hit pad that grows a tap target is
// left out. Two tiles fail when what they draw comes closer than the larger of their two outlines.
// Two tiles both in the left column (a menu grid, a store button, an arrow tab) or the bottom right corner are gated;
// any other pair (the top right icons, the bottom row, the carry banner's Drop) is reported as 'tilesnear', a
// warning, until those rows get the same pass. A
// list that opens over the icon row (Pop) sits over it on purpose and is left out.
export const HUD_GUI = 'HUD'; // the ScreenGui name of the always-on HUD (src/client/UI)
const STARTER_PIECES = /^HUD\/(Root\/(Menu|Toast)|Example)(\/|$)/; // the template's live starter UI, still in Gotham
// Gated only at the sizes that run in dev's switch state (phonedev, smallphonedev): there the pills are what a
// player on dev sees. At the default switches a pill is still the older one until its switch goes on, so there it
// stays a warning. cardfit (issue 2483) too: with switch windowRoom off a few windows still run 2 to 13 px past the
// bottom at the default switches (Settings, Crate, CatPass, Looks, Cat Index, Hotel; full run 2026-12-09).
// (issue 3594) loadsin and emptyspace join this list once their offenders are fixed or listed (warnings first); then
// a scene known to show one waits in uigate-window-allow.txt, with the issue that fixes it, until that lands.
// (issue 3646, switch roomFill) emptyspace is gated: the windows it flagged fill their room or are allow-listed.
// loadsin stays a warning until the windows' pictures are preloaded (18 windows, its own issue).
const WINDOW_CHECKS_GATED = { loadsin: false, emptyspace: true };
const GATED_AS_DEV = new Set([
  'pillfit', 'coverpct', 'textink', 'cardfit', 'inkplugs', 'coverhud',
  ...Object.keys(WINDOW_CHECKS_GATED).filter((check) => WINDOW_CHECKS_GATED[check]),
]);

// (issue 3594) uigate-window-allow.txt: `check scene window # reason`, one a line; `*` for any scene or window. A
// finding it names stays in the report, marked allowed, and never fails. A window that grows in on purpose, or a
// known case waiting for its fix, goes here with its reason; take the line out when the fix lands.
const ALLOW_FILE = path.join(path.dirname(new URL(import.meta.url).pathname), 'uigate-window-allow.txt');
export function readWindowAllow(file = ALLOW_FILE) {
  if (!fs.existsSync(file)) return [];
  return fs
    .readFileSync(file, 'utf8')
    .split('\n')
    .map((line) => {
      const hash = line.indexOf('#');
      const body = (hash >= 0 ? line.slice(0, hash) : line).trim();
      if (!body) return null;
      const reason = hash >= 0 ? line.slice(hash + 1).trim() : '';
      const [check, scene, window] = body.split(/\s+/);
      if (!check || !scene || !window || !reason) throw new Error(`${path.basename(file)}: wants "check scene window # reason", got: ${line}`);
      return { check, scene, window, reason };
    })
    .filter(Boolean);
}
const WINDOW_ALLOW = readWindowAllow();
const allowedWindow = (check, scene, window) =>
  WINDOW_ALLOW.find((a) => a.check === check && (a.scene === '*' || a.scene === scene) && (a.window === '*' || a.window === window));
// (issue 4263) uigate-wordsonly-allow.txt: `where "words" # reason`, one a line. `where` is a part of the button's
// path (`*` for any button), "words" its words with `*` for any run of letters. A button it names stays in the
// report, marked allowed, and is left out of the count: one whose picture is drawn in code (the rule sees only image
// pieces), a price on a card that carries the picture, or a known case waiting for its fix, each with its reason.
const WORDS_ALLOW_FILE = path.join(path.dirname(new URL(import.meta.url).pathname), 'uigate-wordsonly-allow.txt');
export function readWordsAllow(file = WORDS_ALLOW_FILE) {
  if (!fs.existsSync(file)) return [];
  return fs
    .readFileSync(file, 'utf8')
    .split('\n')
    .map((line) => {
      const text = line.trim();
      if (!text || text.startsWith('#')) return null;
      const m = /^(\S+)\s+"([^"]+)"\s*#\s*(\S.*)$/.exec(text);
      if (!m) throw new Error(`${path.basename(file)}: wants 'where "words" # reason', got: ${line}`);
      const words = new RegExp(`^${m[2].split('*').map((part) => part.replace(/[.+?^${}()|[\]\\]/g, '\\$&')).join('.*')}$`);
      return { where: m[1], words, reason: m[3].trim() };
    })
    .filter(Boolean);
}
const WORDS_ALLOW = readWordsAllow();
export const allowedWords = (nodePath, words, list = WORDS_ALLOW) =>
  list.find((a) => (a.where === '*' || nodePath.includes(a.where)) && a.words.test(words));
const DEV_STATE = /dev$/;
const GATED_TILES = /^HUD\/Root\/[^/]+$/; // HUD tiles that must keep their outline apart
const SKIPPED_TILES = /^HUD\/Root\/Pop\//; // pop ups that sit over the HUD on purpose

// What one piece draws, or null for an empty holder: its box grown by its outline, or for a label with no fill its
// text (a label's box is often wider than its words), grown by the text's outline.
// `bare`: without the outlines ('s crowd check: outlines that touch are a look, not an overlap).
function drawnRect(node, bare = false) {
  const filled = node.bgT !== undefined && node.bgT < 0.95;
  if (node.bs || filled || (node.image && node.imageT < 0.95)) {
    const grow = node.bs && !bare ? node.bs[1] : 0;
    return { x1: node.x - grow, y1: node.y - grow, x2: node.x + node.w + grow, y2: node.y + node.h + grow };
  }
  if (node.text === undefined) return null;
  const w = Math.min(node.w, node.tw);
  const h = Math.min(node.h, node.th);
  const x = node.tx === 'Left' ? node.x : node.tx === 'Right' ? node.x + node.w - w : node.x + (node.w - w) / 2;
  const y = node.ty === 'Top' ? node.y : node.ty === 'Bottom' ? node.y + node.h - h : node.y + (node.h - h) / 2;
  const grow = node.ts2 && !bare ? node.ts2[1] : 0;
  return { x1: x - grow, y1: y - grow, x2: x + w + grow, y2: y + h + grow };
}

// where a label's words sit: inside its UIPadding, at their measured size and alignment, without the outline.
// A filled label's box is wider than its words (a card's banner can pad them clear of its X).
function wordsRect(node) {
  const [pl, pr, pt, pb] = node.pad || [0, 0, 0, 0];
  const iw = Math.max(0, node.w - pl - pr);
  const ih = Math.max(0, node.h - pt - pb);
  const w = Math.min(iw, node.tw);
  const h = Math.min(ih, node.th);
  const left = node.x + pl;
  const top = node.y + pt;
  const x = node.tx === 'Left' ? left : node.tx === 'Right' ? left + iw - w : left + (iw - w) / 2;
  const y = node.ty === 'Top' ? top : node.ty === 'Bottom' ? top + ih - h : top + (ih - h) / 2;
  return { x1: x, y1: y, x2: x + w, y2: y + h };
}

export function hudTiles(nodes) {
  const byPath = new Map(nodes.map((n) => [n.path, n]));
  const tiles = [];
  for (const node of nodes) {
    if (node.gui !== HUD_GUI) continue;
    const depth = byPath.get(node.path + '/Depth');
    if (!depth || !depth.bs || !byPath.has(node.path + '/Face')) continue;
    if (SKIPPED_TILES.test(node.path)) continue;
    tiles.push({ node, outline: depth.bs[1], rect: null });
  }
  for (const tile of tiles) {
    const prefix = tile.node.path + '/';
    let r = drawnRect(tile.node);
    for (const part of nodes) {
      if (!part.path.startsWith(prefix)) continue;
      const rest = part.path.slice(prefix.length);
      if (rest === 'Hit' || rest.startsWith('Hit/')) continue;
      const d = drawnRect(part);
      if (!d) continue;
      r = r ? { x1: Math.min(r.x1, d.x1), y1: Math.min(r.y1, d.y1), x2: Math.max(r.x2, d.x2), y2: Math.max(r.y2, d.y2) } : d;
    }
    tile.rect = r;
  }
  return tiles;
}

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

function intersect(a, b) {
  const x1 = Math.max(a.x1, b.x1);
  const y1 = Math.max(a.y1, b.y1);
  const x2 = Math.min(a.x2, b.x2);
  const y2 = Math.min(a.y2, b.y2);
  if (x2 - x1 <= 0 || y2 - y1 <= 0) return null;
  return { x1, y1, x2, y2, w: x2 - x1, h: y2 - y1 };
}

const area = (r) => (r.x2 - r.x1) * (r.y2 - r.y1);
const px = (n) => `${Math.round(n * 10) / 10}`;
const label = (node) => (node.text ? ` "${node.text.slice(0, 40)}"` : '');

// Every finding for one scene at one screen size.
// Hard to read bold text: dark letters inside a
// dark text outline run together into a blob. Relative luminance (WCAG) of a hex colour, and the contrast of two.
function luminance(hex) {
  const [r, g, b] = [0, 2, 4].map((i) => {
    const c = parseInt(hex.slice(i, i + 2), 16) / 255;
    return c <= 0.03928 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4;
  });
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}
const contrast = (a, b) => {
  const [hi, lo] = [luminance(a), luminance(b)].sort((x, y) => y - x);
  return (hi + 0.05) / (lo + 0.05);
};

export function checkScene(profile, scene) {
  const W = profile.width;
  const H = profile.height;
  const findings = [];
  const add = (check, node, message, where) =>
    findings.push({
      profile: profile.name,
      scene: scene.scene,
      check,
      gated: GATED.has(check) || (GATED_AS_DEV.has(check) && DEV_STATE.test(profile.name)),
      path: where ?? (node ? node.path : ''),
      box: node ? [node.x, node.y, node.w, node.h] : null,
      message,
    });

  const screen = { x1: 0, y1: 0, x2: W, y2: H };
  const dev = DEV_STATE.test(profile.name);
  // the row of the nearest scrolling list a piece sits in (the list's own child): null while that row is scrolled
  // part way out, else the sides on which the list's content ends (nothing more to scroll to), so a row that only
  // happens to sit flush with the window mid-scroll is not counted
  const byPath = new Map(scene.nodes.map((n) => [n.path, n]));
  const boxesAt = new Map();
  for (const n of scene.nodes) {
    if (!boxesAt.has(n.path)) boxesAt.set(n.path, []);
    boxesAt.get(n.path).push(n);
  }
  const rowsOf = new Map();
  for (const n of scene.nodes) {
    const cut = n.path.lastIndexOf('/');
    const parent = byPath.get(n.path.slice(0, cut));
    if (!parent || !parent.scroller) continue;
    if (!rowsOf.has(parent.path)) rowsOf.set(parent.path, []);
    rowsOf.get(parent.path).push(n);
  }
  const listEnds = (node) => {
    const parts = node.path.split('/');
    for (let i = parts.length - 1; i > 0; i--) {
      const list = byPath.get(parts.slice(0, i).join('/'));
      if (!list || !list.scroller) continue;
      const row = byPath.get(parts.slice(0, i + 1).join('/'));
      if (!row || !row.clip) break;
      const [c1, c2, c3, c4] = row.clip;
      if (row.x < c1 - 0.5 || row.y < c2 - 0.5 || row.x + row.w > c3 + 0.5 || row.y + row.h > c4 + 0.5) return null;
      const rows = rowsOf.get(list.path) || [row];
      return {
        left: rows.every((r) => r.x >= c1 - 0.5),
        top: rows.every((r) => r.y >= c2 - 0.5),
        // a list that scrolls on past its window cuts the row at that edge on purpose (scroll to see it)
        right: !list.moreX && rows.every((r) => r.x + r.w <= c3 + 0.5),
        bottom: !list.moreY && rows.every((r) => r.y + r.h <= c4 + 0.5),
      };
    }
    // no list, but a strip that slides behind its window (the crate reel) runs on past the window's edge, so
    // the tile at that edge is cut on purpose as it rolls by
    const out = { left: true, top: true, right: true, bottom: true };
    if (node.clip) {
      const [c1, c2, c3, c4] = node.clip;
      for (let i = parts.length - 1; i > 0; i--) {
        const strip = byPath.get(parts.slice(0, i).join('/'));
        if (!strip || !strip.clip || strip.clip.some((edge, k) => Math.abs(edge - node.clip[k]) > 0.5)) continue;
        // by more than the tile itself: a box a pixel or two too big for its window is still a finding
        if (c1 - strip.x > node.w) out.left = false;
        if (c2 - strip.y > node.h) out.top = false;
        if (strip.x + strip.w - c3 > node.w) out.right = false;
        if (strip.y + strip.h - c4 > node.h) out.bottom = false;
      }
    }
    return out;
  };
  const shown = [];
  for (const node of scene.nodes) {
    const rect = visibleRect(node);
    if (!rect) continue; // scrolled out of its list or clipped away
    shown.push({ node, rect });
  }

  const tapMin = profile.touch ? LIMITS.tapTouch : LIMITS.tapMouse;
  for (const { node, rect } of shown) {
    if (node.press && (node.w < tapMin - LIMITS.tapSlack || node.h < tapMin - LIMITS.tapSlack)) {
      add('tap', node, `${px(node.w)} x ${px(node.h)} px, needs ${tapMin}${label(node)}`);
    }
    if (node.text !== undefined && node.text === UNWRITTEN[node.class]) {
      add('unwritten', node, `shows Roblox's own default word "${node.text}": nothing was ever written on it (an empty one needs Text = "")`);
    }
    if (node.text !== undefined && node.ts < LIMITS.text - LIMITS.textSlack) {
      add('text', node, `text renders at ${px(node.ts)} px, needs ${LIMITS.text}${label(node)}`);
    }
    // a word that runs past its box (TextScaled and wrapped text shrink or break instead)
    if (node.text !== undefined && !node.scaled && !node.trunc) {
      const inner = node.w;
      // glyph widths are averages, so only a clear miss counts
      if (node.tw > inner + 4 && node.tw > inner * 1.15 && !node.wrap) {
        add('fit', node, `text about ${px(node.tw)} px wide in a ${px(inner)} px box${label(node)}`);
      } else if (node.wrap && node.th > node.h + 4 && node.th > node.h * 1.15) {
        add('fit', node, `wrapped text about ${px(node.th)} px tall in a ${px(node.h)} px box${label(node)}`);
      }
    }
    // a label that ends its words with "..." (TextTruncate) because they do not fit: "Uncom..." on an iPhone 14
    // (#262). FredokaOne is measured letter by letter, so a miss of half a pixel counts for it; other fonts use average
    // widths and need the same clear miss as 'fit'.
    if (node.text !== undefined && node.trunc && !node.wrap && node.iw !== undefined) {
      const exact = node.font === 'FredokaOne';
      if (exact ? node.twx > node.iw + 0.5 : node.twx > node.iw + 4 && node.twx > node.iw * 1.15) {
        add('cut', node, `text about ${px(node.twx)} px wide is cut off with "..." in a ${px(node.iw)} px box${label(node)}`);
      }
    }
    // (issue 4861) a TextScaled label shrinks to its box as far as its UITextSizeConstraint's floor. Where even that
    // is too big, Roblox leaves out the line that does not fit and draws no "...": "Legendary King" for a "Legendary
    // King pet" (measured in Studio).
    if (node.text !== undefined && node.scaled && node.iw !== undefined) {
      const exact = node.font === 'FredokaOne' || node.font === 'Nunito'; // ui-shim's DRAWN: measured widths
      const wide = exact ? node.twx > node.iw + 0.5 : node.twx > node.iw + 4 && node.twx > node.iw * 1.15;
      // one line taller than its box is still drawn whole (measured too); of more lines, the last is left out
      const tall = node.th > node.ts * 1.5 && (exact ? node.th > node.ih + 0.5 : node.th > node.ih + 4 && node.th > node.ih * 1.15);
      if (wide || tall) {
        add('cut', node, `at its smallest size (${px(node.ts)} px) the text needs ${px(node.twx)} x ${px(node.th)} px and has ${px(node.iw)} x ${px(node.ih)}, so words are left out${label(node)}`);
      }
    }
    // (issue 4861) a script that turns TextWrapped off on words that shrink turns the shrinking off: the free pet sign's
    // "Claim", meant to be up to 64 px, stood at Roblox's 14. Fine where the script gave the words a size and they fit.
    if (node.text !== undefined && node.unshrunk && !node.trunc && (node.unshrunk === 'unsized' || node.twx > node.iw + 4)) {
      const why = node.unshrunk === 'unsized' ? 'it has no TextSize of its own' : `about ${px(node.twx)} px wide in a ${px(node.iw)} px box`;
      add('cut', node, `TextWrapped = false turned its TextScaled off, and ${why}${label(node)}`);
    }
    // Cut off outlines: a Border stroke draws outside
    // its box, so a card flush with the edge of the list or grid that clips it loses that side of its outline. Only
    // an edge whose box is inside the clip counts, and only while the list's row it sits in is all in view; a row
    // scrolled part way out is cut on purpose.
    const ends = node.bs && node.clip && node.bs[2] > 0.3 ? listEnds(node) : null;
    if (ends) {
      const t = node.bs[1];
      const [c1, c2, c3, c4] = node.clip;
      const cut = [
        ['left', node.x - c1],
        ['top', node.y - c2],
        ['right', c3 - (node.x + node.w)],
        ['bottom', c4 - (node.y + node.h)],
      ].filter(([side, room]) => ends[side] && room > -0.5 && room < t - 0.75);
      const inside = node.x >= c1 - 0.5 && node.y >= c2 - 0.5 && node.x + node.w <= c3 + 0.5 && node.y + node.h <= c4 + 0.5;
      if (cut.length > 0 && inside) {
        add('strokeclip', node, `its ${px(t)} px outline is cut off on the ${cut.map(([side]) => side).join(' and ')} by the list's edge`);
      }
    }
    // a dark text with a dark outline (less than 3:1 between the letters and their stroke) reads as a blob
    if (node.text !== undefined && node.tc && node.ts2 && node.ts2[1] >= 0.5 && node.ts2[2] > 0.3 && /[\p{L}\p{N}]/u.test(node.text)) {
      if (luminance(node.tc) < 0.2 && contrast(node.tc, node.ts2[0]) < 3) {
        add('darkstroke', node, `dark text #${node.tc} inside a dark #${node.ts2[0]} outline${label(node)}`);
      }
    }
    // textink (issue 2313): in dev's switch state every outlined word has the one outline TextInk gives it, at least
    // TEXT_INK of its size, so no letter's hole is left half open (an 8 filled at the bottom and hollow at the top)
    // (words on a solid box and dark words with a pale halo keep their window's outline, as TextInk leaves them)
    // (two siblings can share a name, two rarity chips in a row: any solid box of the parent's path under the middle)
    const middleX = node.x + node.w / 2;
    const middleY = node.y + node.h / 2;
    // (a box as pale as the words, white on the cream coin pill, shows no hole: its words count as over the world)
    const showsHoles = (box) => !box.bg || !node.tc || contrast(box.bg, node.tc) >= LIMITS.textInkPale;
    const onBox =
      ((node.bgT ?? 1) < 0.5 && showsHoles(node)) ||
      (boxesAt.get(node.path.slice(0, node.path.lastIndexOf('/'))) ?? []).some(
        (box) =>
          (box.bgT ?? 1) < 0.5 &&
          showsHoles(box) &&
          middleX >= box.x &&
          middleX <= box.x + box.w &&
          middleY >= box.y &&
          middleY <= box.y + box.h,
      );
    const lightWords = node.tc && node.ts2 && luminance(node.ts2[0]) < luminance(node.tc);
    if (dev && !onBox && lightWords && node.text !== undefined && node.ts && node.ts2[2] > 0.3 && /[\p{L}\p{N}]/u.test(node.text)) {
      if (node.ts2[1] + 1 < LIMITS.textInk * node.ts) {
        add('textink', node, `its ${px(node.ts2[1])} px outline on ${px(node.ts)} px words is under ${LIMITS.textInk} of the size: letter holes stay open${label(node)}`);
      } else if (node.ts2[1] > LIMITS.textInkMost * node.ts) {
        // (issue 4512) an outline worked out while its button still popped open was hundreds of px wide and stayed
        add('textink', node, `its ${px(node.ts2[1])} px outline on ${px(node.ts)} px words is over ${LIMITS.textInkMost} of the size: it covers what is round the words${label(node)}`);
      }
    }
    // inkplugs (issue 2715): wherever the switch inkPlugs is on (dev's state, or --flag), every word whose outline is thick enough to fold in its holes (a
    // light dot inside a, e, o, 9) has TextInkPlugs' two plugs filling them (a TextBox is left alone on purpose, and words
    // fading in or out hide theirs)
    if (profile.inkPlugs && node.text !== undefined && node.class !== 'TextBox' && node.ts && node.ts2 && node.ts2[2] > 0.3 && (node.ta ?? 1) > 0.95 && /[\p{L}\p{N}]/u.test(node.text)) {
      if (node.ts2[1] >= 2 && node.ts2[1] > LIMITS.inkFold * node.ts * 1.05 && (node.plugs ?? 0) < 2) {
        add('inkplugs', node, `its ${px(node.ts2[1])} px outline folds in the holes of its ${px(node.ts)} px words and has ${node.plugs ?? 0} of 2 plugs${label(node)}`);
      }
    }
    const matters = node.press || node.text !== undefined || node.scroller;
    if (matters) {
      const onScreen = intersect(rect, screen);
      if (onScreen) {
        const past = Math.max(-rect.x1, -rect.y1, rect.x2 - W, rect.y2 - H);
        if (past > LIMITS.edge) add('offscreen', node, `${px(past)} px past the screen edge${label(node)}`);
        const bar = intersect(rect, { x1: 0, y1: 0, x2: LIMITS.topbarLeft, y2: profile.inset });
        // a tap catcher over the whole screen (the rescue bar, the catch circles) is under Roblox's buttons by design:
        // they take their own taps first and every other spot still counts
        const catcher = node.press && !node.text && rect.x1 <= 0 && rect.y1 <= 0 && rect.x2 >= W && rect.y2 >= H;
        if (bar && bar.w > LIMITS.edge && bar.h > LIMITS.edge && !catcher) {
          add('topbar', node, `under Roblox's menu buttons (top left ${LIMITS.topbarLeft} x ${profile.inset})${label(node)}`);
        }
        // (issue 2275) a notch phone held sideways: a button or a word in a side strip out of the safe area sits
        // under the notch (only a ScreenGui with ScreenInsets None reaches there; covers may, buttons may not)
        const side = profile.sideInset || 0;
        // words riding a strip clipped edge to edge (the pet roll's cards) slide under the notch on their way past
        const riding = !node.press && node.clip && (node.clip[0] < side || node.clip[2] > W - side);
        if (side > 0 && !catcher && !riding) {
          // a word's own width, not its label's box: a centred line in a full width label is clear of the notch
          // (and only the part its list or window still shows)
          const words = !node.press && node.text !== undefined ? wordsRect(node) : null;
          const area = words ? intersect(words, rect) : rect;
          const notch = area ? Math.max(side - area.x1, area.x2 - (W - side)) : 0;
          if (notch > LIMITS.edge) add('notch', node, `${px(notch)} px into the ${side} px notch strip${label(node)}`);
        }
      }
      // fully off-screen is parked (slid out, or waiting to tween in), not broken
    }
  }

  const families = new Map();
  for (const { node } of shown) {
    // an emoji or a symbol draws from the emoji font whatever the label's font
    if (node.text === undefined || !/[\p{L}\p{N}]/u.test(node.text)) continue;
    // the template's starter Menu, toast and example window keep Gotham: they are live with every switch off, so
    // their font changes only behind a switch (rule 16; Review-QA on #263). The HUD's own pieces replace them.
    if (STARTER_PIECES.test(node.path)) continue;
    if (!families.has(node.font)) families.set(node.font, node);
  }
  if (families.size > LIMITS.fonts) {
    const extra = [...families.keys()].filter((f) => f !== 'FredokaOne' && f !== 'Nunito');
    for (const family of extra) {
      add('fonts', families.get(family), `font ${family} on screen besides Fredoka One and Nunito`);
    }
  }

  // a window's X never on the coin pill (issue 873): the X box stays clear of HUD/Root/Coins
  const coins = shown.find(({ node }) => node.path === 'HUD/Root/Coins');
  if (coins) {
    for (const { node, rect } of shown) {
      if (!/\/Card\/Close$/.test(node.path)) continue;
      const both = intersect(rect, coins.rect);
      if (both && area(both) > 0) add('closecoins', node, `the window's X covers the coin pill${label(node)}`);
    }
  }

  // on top: drawn later at the same ZIndex or higher, or at a higher ZIndex wherever it sits
  const indexOf = new Map(scene.nodes.map((n, i) => [n.path, i]));
  const under = (list, node, r) => {
    const at = indexOf.get(node.path) ?? -1;
    for (const c of list) {
      if (c.n.gui !== node.gui || c.i === at) continue;
      const cz = c.n.z ?? 1;
      const nz = node.z ?? 1;
      if (!(cz > nz || (c.i > at && cz >= nz))) continue;
      if (node.path.startsWith(c.n.path + '/')) continue;
      if (c.r.x1 <= r.x1 + 1 && c.r.y1 <= r.y1 + 1 && c.r.x2 >= r.x2 - 1 && c.r.y2 >= r.y2 - 1) return true;
    }
    return false;
  };
  // a frame with Active on (a card's dim backdrop) takes every press that lands on it, so a button whole under one
  // cannot be pressed: it neither loses a tap to the card's own buttons nor crowds them (issue 1816, the Shop's info card)
  const sinks = scene.nodes.map((n, i) => ({ n, i, r: visibleRect(n) })).filter(({ n, r }) => n.sink && r);
  const shielded = (node, r) => under(sinks, node, r);

  // Issue 2317 (Derek's phone test: "percentage labels cover the item pictures", the X over day 7): inside a window,
  // no word or button drawn on top of a picture may hide more than LIMITS.coverPic of it. A small plate in a corner
  // (a tick, a count) stays under it; a button's own picture is part of the button and left out.
  const WINDOW_PART = /^(HUD\/Root\/[^/]+\/Holder\/Card)\//;
  const pictures = shown.filter(
    ({ node, rect }) =>
      node.image && (node.imageT ?? 0) < 0.95 && WINDOW_PART.test(node.path) && rect.x2 - rect.x1 >= 24 && rect.y2 - rect.y1 >= 24,
  );
  if (pictures.length) {
    const covers = shown.filter(
      ({ node }) => WINDOW_PART.test(node.path) && (node.press || (node.text !== undefined && node.text.trim() !== '')),
    );
    const byPath = new Map(scene.nodes.map((n) => [n.path, n]));
    // whether a solid piece drawn after `node`, and not part of it, lies over all of `box`
    const sheeted = (node, at, box) =>
      scene.nodes.some((n, i) => {
        if (i <= at || n.bgT === undefined || n.bgT > 0.05 || n.path.startsWith(node.path + '/')) return false;
        const r = visibleRect(n);
        return r && r.x1 <= box.x1 && r.y1 <= box.y1 && r.x2 >= box.x2 && r.y2 >= box.y2;
      });
    // whether an opaque ancestor of `node`, inside the window, is drawn over the picture and lies over all of `box`
    const onPanel = (node, picNode, picAt, box) => {
      let path = node.path;
      for (;;) {
        const cut = path.lastIndexOf('/');
        if (cut < 0) return false;
        path = path.slice(0, cut);
        if (!WINDOW_PART.test(path + '/') || picNode.path.startsWith(path + '/')) return false;
        const panel = byPath.get(path);
        if (!panel || panel.bgT === undefined || panel.bgT > 0.05) continue;
        if (!((indexOf.get(path) ?? -1) > picAt)) continue; // painted before the picture: under it
        const r = visibleRect(panel);
        if (r && r.x1 <= box.x1 + 1 && r.y1 <= box.y1 + 1 && r.x2 >= box.x2 - 1 && r.y2 >= box.y2 - 1) return true;
      }
    };
    for (const pic of pictures) {
      const card = WINDOW_PART.exec(pic.node.path)[1];
      const at = indexOf.get(pic.node.path) ?? -1;
      for (const cover of covers) {
        if (!cover.node.path.startsWith(card + '/')) continue;
        if (pic.node.path.startsWith(cover.node.path + '/') || cover.node.path.startsWith(pic.node.path + '/')) continue;
        // the HUD draws siblings by ZIndex and then in order (ZIndexBehavior Sibling), and the snapshot lists pieces in
        // that paint order: a later piece is drawn over an earlier one, whatever their ZIndex across parents (issue
        // 2398: the CatPass's "Next big reward" sits under its crown, a sibling with a higher ZIndex)
        const ci = indexOf.get(cover.node.path) ?? -1;
        if (!(ci > at)) continue; // drawn under the picture
        // what the cover draws: a see-through tap pad over a picture draws nothing and hides nothing
        const drawn = drawnRect(cover.node, true);
        if (!drawn) continue;
        // only the part its scroller or clipping frame lets through: a card scrolled up out of a list, a sliver still
        // in view, drew nothing over the title band's side pictures above the list (nightly 2026-12-19, menuFrame)
        const c = cover.node.clip;
        const r = c ? intersect(drawn, { x1: c[0], y1: c[1], x2: c[2], y2: c[3] }) : drawn;
        if (!r) continue;
        const both = intersect(r, pic.rect);
        // (issue 5382) both lie under a solid panel drawn after them (Fuse all's sheet over the Pets list): not seen
        if (both && sheeted(cover.node, ci, both)) continue;
        // a word on a solid panel that already lies over the picture (a card that pops up over a map) hides nothing
        // the panel does not (issue 2398: the town map's Go on the picked place's card over the other pins)
        if (both && onPanel(cover.node, pic.node, at, both)) continue;
        if (both && area(both) > LIMITS.coverPic * area(pic.rect)) {
          const share = Math.round((100 * area(both)) / area(pic.rect));
          // a percent (odds, a bonus) over a picture is gated in dev's switch state; any other word or button fails
          // the gate at every size (issue 2398)
          const check = /%/.test(cover.node.text ?? '') ? 'coverpct' : 'coverpic';
          add(check, cover.node, `hides ${share}% of the picture ${pic.node.path}${label(cover.node)}`);
        }
      }
    }
  }

  // Issue 4512: a HUD button's word stands on the foot of its own picture (Shop, Build, Pets), and little kids read the
  // picture. The rule above leaves a button's own picture out, so the largest text hid over a third of each and nothing
  // said so. The picture is every image piece of the button together; words drawn inside the picture ("x2") are part of it.
  for (const { node: button } of shown) {
    if (!button.press || !button.path.startsWith(`${HUD_GUI}/`) || WINDOW_PART.test(button.path)) continue;
    const inside = shown.filter(({ node }) => node.path.startsWith(`${button.path}/`));
    const images = inside.filter(({ node, rect }) => node.image && (node.imageT ?? 0) < 0.95 && rect.x2 - rect.x1 >= 20 && rect.y2 - rect.y1 >= 20);
    if (images.length === 0) continue;
    const whole = images.reduce(
      (box, { rect: r }) => ({ x1: Math.min(box.x1, r.x1), y1: Math.min(box.y1, r.y1), x2: Math.max(box.x2, r.x2), y2: Math.max(box.y2, r.y2) }),
      { x1: Infinity, y1: Infinity, x2: -Infinity, y2: -Infinity },
    );
    for (const { node } of inside) {
      if (!node.text?.trim() || node.path.slice(button.path.length + 1).includes('/')) continue;
      const drawn = drawnRect(node, true);
      const both = drawn && intersect(drawn, whole);
      if (both && area(both) > LIMITS.coverOwn * area(whole)) {
        add('coverhud', node, `hides ${Math.round((100 * area(both)) / area(whole))}% of its button's picture${label(node)}`);
      }
    }
  }

  // Issue 2317 ("menus are a little off center on a phone"): a window's card sits in the middle of the screen across
  const cardShown = shown.filter(({ node }) => /^HUD\/Root\/[^/]+\/Holder\/Card$/.test(node.path));
  for (const { node } of cardShown) {
    // (issue 5340) a window that stands beside Roblox's menu buttons, at the top of the screen, fills the free room there:
    // its middle is that room's, and it may start in the top bar's row. The topbar check still keeps what is in it clear
    const side = profile.sideInset || 0;
    // (issue 5382) one with a short list is lower than the bar, in the middle of the same room
    const roomMiddle = (LIMITS.topbarLeft + side + W - side) / 2;
    const beside =
      node.y >= 0 &&
      node.x >= LIMITS.topbarLeft + side &&
      (node.y < profile.inset || Math.abs(node.x + node.w / 2 - roomMiddle) <= LIMITS.centre);
    const middle = beside ? roomMiddle : W / 2;
    const off = node.x + node.w / 2 - middle;
    if (Math.abs(off) > LIMITS.centre) add('centre', node, `the window's middle is ${px(off)} px from the ${beside ? "free room's" : "screen's"} middle`);
    // Issue 2483 (Studio look check on dev, 667 x 375: Shop, Build, Cats and Looks ran off the bottom): the
    // card itself, outline and all, stays between Roblox's top bar and the screen's bottom. The offscreen check sees
    // only words and buttons, so a card whose last row was cut passed it.
    const below = node.y + node.h - H;
    if (below > LIMITS.cardfit) add('cardfit', node, `the window runs ${px(below)} px past the screen's bottom`);
    const under = beside ? 0 : profile.inset - node.y;
    if (under > LIMITS.cardfit) add('cardfit', node, `the window starts ${px(under)} px up under Roblox's top bar`);
  }

  // (issue 4615) A card drawn over its window (the Shop's info card) keeps to the screen as the window does, and no
  // word or button sticks out of its window's sides or foot (the X stands on the corner on purpose). What a list
  // scrolls out of view is clipped and does not count.
  // 'outwindow' is a warning until the nightly run's list is empty, then it joins GATED.
  const popups = shown.filter(({ node }) => /^HUD\/Root\/[^/]+\/Holder\/[^/]+\/Card$/.test(node.path) && !node.path.includes('/Holder/Card/'));
  for (const { node } of popups) {
    const below = node.y + node.h - H;
    if (below > LIMITS.cardfit) add('cardfit', node, `the card runs ${px(below)} px past the screen's bottom`);
    const under = profile.inset - node.y;
    if (under > LIMITS.cardfit) add('cardfit', node, `the card starts ${px(under)} px up under Roblox's top bar`);
  }
  for (const { node: card } of [...cardShown, ...popups]) {
    for (const { node, rect } of shown) {
      if (!node.path.startsWith(card.path + '/') || !(node.press || node.text !== undefined)) continue;
      if (/\/Close(\/|$)/.test(node.path)) continue;
      const area = node.press ? rect : intersect(wordsRect(node), rect);
      if (!area) continue;
      const out = Math.max(card.x - area.x1, area.x2 - (card.x + card.w), area.y2 - (card.y + card.h));
      if (out > LIMITS.outwindow) add('outwindow', node, `${px(out)} px outside its window${label(node)}`);
    }
  }

  // pressables on top of each other in the same screen (one may steal the other's taps)
  const presses = shown.filter(({ node }) => node.press);
  for (let i = 0; i < presses.length; i++) {
    for (let j = i + 1; j < presses.length; j++) {
      const a = presses[i];
      const b = presses[j];
      if (a.node.gui !== b.node.gui) continue;
      if (b.node.path.startsWith(a.node.path + '/') || a.node.path.startsWith(b.node.path + '/')) continue;
      const both = intersect(a.rect, b.rect);
      if (!both) continue;
      if (shielded(a.node, a.rect) || shielded(b.node, b.rect)) continue;
      if (area(both) > LIMITS.overlap * Math.min(area(a.rect), area(b.rect))) {
        add('overlap', b.node, `covers ${a.node.path}${label(a.node)}`);
      }
    }
  }

  // Crowded buttons: what two buttons draw (the button and its pieces, without their outlines, never the invisible Hit pad)
  // comes closer than LIMITS.near, or a button draws over a line of words that is not its own. 'crowd' is a warning for
  // now; the audit's fixes come first, then it joins GATED.
  const pathed = new Map(scene.nodes.map((n) => [n.path, n]));
  const drawnOf = new Map();
  const drawnPress = (node) => {
    if (drawnOf.has(node.path)) return drawnOf.get(node.path);
    let r = drawnRect(node, true);
    const prefix = node.path + '/';
    for (const part of scene.nodes) {
      if (!part.path.startsWith(prefix)) continue;
      const rest = part.path.slice(prefix.length);
      if (rest === 'Hit' || rest.startsWith('Hit/')) continue;
      if (!visibleRect(part)) continue;
      const d = drawnRect(part, true);
      if (!d) continue;
      r = r ? { x1: Math.min(r.x1, d.x1), y1: Math.min(r.y1, d.y1), x2: Math.max(r.x2, d.x2), y2: Math.max(r.y2, d.y2) } : d;
    }
    // what a list or a window clips away is not drawn
    if (r && node.clip) r = intersect(r, { x1: node.clip[0] - 4, y1: node.clip[1] - 4, x2: node.clip[2] + 4, y2: node.clip[3] + 4 });
    drawnOf.set(node.path, r || null);
    return r || null;
  };
  // what a later, solid piece lies over whole (a sheet, a cover, a detail card) is out of sight, so it can't crowd
  const screenArea = area(screen);
  const catcher = (n, r) => n.press && r && area(r) >= LIMITS.catcher * screenArea;
  const covers = scene.nodes
    .map((n, i) => ({ n, i, r: visibleRect(n) }))
    .filter(({ n, r }) => r && ((n.bgT !== undefined && n.bgT <= 0.05 && area(r) >= 2500) || catcher(n, r) || n.sink));
  const hidden = (node, r) => !r || under(covers, node, r);
  // a touch Button's pressable is its invisible Hit pad: the button is the holder it grows
  const seen = new Set();
  const buttons = [];
  for (const { node } of presses) {
    // a Components/Button presses through its Face (or its Hit pad on touch): the button is the holder of both
    const part = node.path.match(/\/(Hit|Face)$/);
    const owner = part ? pathed.get(node.path.slice(0, -part[0].length)) || node : node;
    if (!owner || seen.has(owner.path) || !drawnPress(owner)) continue;
    seen.add(owner.path);
    if (catcher(owner, visibleRect(owner)) || hidden(owner, drawnPress(owner))) continue;
    buttons.push({ node: owner });
  }
  for (let i = 0; i < buttons.length; i++) {
    for (let j = i + 1; j < buttons.length; j++) {
      const a = buttons[i].node;
      const b = buttons[j].node;
      if (a.gui !== b.gui) continue;
      if (b.path.startsWith(a.path + '/') || a.path.startsWith(b.path + '/')) continue;
      const ra = drawnPress(a);
      const rb = drawnPress(b);
      const gapX = Math.max(rb.x1 - ra.x2, ra.x1 - rb.x2);
      const gapY = Math.max(rb.y1 - ra.y2, ra.y1 - rb.y2);
      const gap = Math.max(gapX, gapY);
      if (gap >= LIMITS.near) continue;
      // one inside the other's drawn box (a badge on a card, a full-screen catcher) is 'overlap's to report
      const both = intersect(ra, rb);
      if (both && area(both) > 0.9 * Math.min(area(ra), area(rb))) continue;
      const what = gap < 0 ? `overlaps ${a.path}${label(a)} by ${px(-gap)} px` : `${px(gap)} px from ${a.path}${label(a)}, needs ${LIMITS.near}`;
      add('crowd', b, `button ${what}`);
    }
  }
  for (const { node: text } of shown) {
    if (text.press || text.text === undefined || !/[\p{L}\p{N}]/u.test(text.text)) continue;
    const rt = wordsRect(text);
    if (rt.x2 - rt.x1 <= 0 || rt.y2 - rt.y1 <= 0 || hidden(text, rt)) continue;
    for (const { node: button } of buttons) {
      if (button.gui !== text.gui) continue;
      if (text.path.startsWith(button.path + '/') || button.path.startsWith(text.path + '/')) continue;
      const both = intersect(rt, drawnPress(button));
      if (both && both.w > LIMITS.near && both.h > LIMITS.near) {
        add('crowd', text, `text ${JSON.stringify(text.text.slice(0, 24))} under ${button.path}${label(button)}`);
      }
    }
  }

  // HUD tiles that run into each other: a tile inside another (a key cap's button) is part of it
  const tiles = hudTiles(scene.nodes).filter(({ rect }) => rect && intersect(rect, screen));
  for (let i = 0; i < tiles.length; i++) {
    for (let j = i + 1; j < tiles.length; j++) {
      const a = tiles[i];
      const b = tiles[j];
      if (b.node.path.startsWith(a.node.path + '/') || a.node.path.startsWith(b.node.path + '/')) continue;
      const clear = Math.max(a.outline, b.outline);
      const grown = { x1: a.rect.x1 - clear, y1: a.rect.y1 - clear, x2: a.rect.x2 + clear, y2: a.rect.y2 + clear };
      const both = intersect(grown, b.rect);
      if (both && both.w > 0.5 && both.h > 0.5) {
        const gapX = Math.max(b.rect.x1 - a.rect.x2, a.rect.x1 - b.rect.x2);
        const gapY = Math.max(b.rect.y1 - a.rect.y2, a.rect.y1 - b.rect.y2);
        const gap = Math.max(gapX, gapY);
        const what = gap < 0 ? `overlaps ${a.node.path} by ${px(-gap)} px` : `${px(gap)} px from ${a.node.path}, needs ${px(clear)}`;
        const gated = GATED_TILES.test(a.node.path) && GATED_TILES.test(b.node.path);
        add(gated ? 'tiles' : 'tilesnear', b.node, `HUD tile ${what}`);
      }
    }
  }

  // a view that hides Roblox's touch controls (GuiService.TouchControlsEnabled, the Edit lawn view) has none to check
  if (profile.touch && scene.touchControls !== false) {
    // Roblox's own touch controls: thumbstick bottom left; the jump button 70 px at (W-95, H-90) on a small screen
    // (short side 500 or less), else 120 px at (W-170, H-210), as Components/NetButtonPlace.jump has it
    const small = Math.min(W, H) <= 500;
    const jump = small
      ? { x1: W - 95, y1: H - 90, x2: W - 25, y2: H - 20 }
      : { x1: W - 170, y1: H - 210, x2: W - 50, y2: H - 90 };
    const zones = [
      // on a bigger screen PlayerModule's thumbstick is 120 px with its top at H - 220 (TouchThumbstick:
      // thumbstickSize * 1.75 + 10 up from the bottom), so a tablet's zone reaches higher than a phone's
      { name: 'the thumbstick', r: small ? { x1: 0, y1: H - 180, x2: 200, y2: H } : { x1: 0, y1: H - 230, x2: 200, y2: H } },
      { name: 'the jump button', r: jump },
    ];
    for (const { node, rect } of presses) {
      for (const zone of zones) {
        const hit = intersect(rect, zone.r);
        if (hit && hit.w > 6 && hit.h > 6) add('thumbs', node, `under ${zone.name}${label(node)}`);
      }
    }
  }

  // autoscale (issue 2836): a box grown by AutomaticSize whose child is sized by Scale on that axis. The shim sizes the
  // child from the box before it grows, so it never sees Roblox feed the child back into the box; on dev the Upgrade
  // window's chosen tab (its InkWords and their ink plugs at full size) stretched across the row and pushed the other
  // tabs off every screen while this gate drew them in place. Give the box a measured size, or the child an offset one.
  for (const node of scene.nodes) {
    if (node.autoScale) add('autoscale', node, `grows by AutomaticSize ${node.autoScale.split(' ')[0]} around a child sized by Scale (${node.autoScale.split(' ').slice(1).join(' ')})${label(node)}`);
  }

  // a settled screen that keeps changing between the same few values shakes (rows that shake)
  const boxes = new Map(scene.nodes.map((n) => [n.path, n]));
  for (const j of scene.jitter || []) {
    const owner = boxes.get(j.path) || boxes.get(j.path.split('/').slice(0, -1).join('/')) || null;
    add('jitter', owner, `${j.prop} changed ${j.changes} times in 1 s between ${j.distinct} values`, `${j.path}.${j.prop}`);
  }

  // corners (issue 1062, Derek: "ui that is supposed to be circular has problem around the edges ... because its a
  // rectangle"): Roblox never clips a child to its parent's UICorner, so a filled child that sits in a rounded
  // parent's corner with a smaller corner of its own pokes square ends out past the round edge (a slider's fill)
  for (const n of scene.nodes) {
    if (n.bgT === undefined || n.bgT > 0.9 || n.w < 4 || n.h < 4) continue;
    const parent = byPath.get(n.path.slice(0, n.path.lastIndexOf('/')));
    if (!parent || !parent.r || parent.r < 4 || parent.bgT === undefined || parent.bgT > 0.9) continue;
    const own = n.r || 0;
    if (own >= parent.r - 2) continue;
    const near = 1.5;
    const left = Math.abs(n.x - parent.x) <= near;
    const right = Math.abs(n.x + n.w - (parent.x + parent.w)) <= near;
    const top = Math.abs(n.y - parent.y) <= near;
    const bottom = Math.abs(n.y + n.h - (parent.y + parent.h)) <= near;
    if ((left || right) && (top || bottom)) {
      add('corners', n, `square corner ${own.toFixed(0)} px in a parent rounded ${parent.r.toFixed(0)} px: give it its own UICorner`);
    }
  }

  // pillfit (issue 1599; Derek on dev, issue 1586: "text sticks out of bubbles a little bit like U in uncommon"). The
  // fit checks measure a label's text box. A round pill (UICorner at half its height) is narrower than its box at
  // the height of the letters' tops and bottoms, and an outline (UIStroke on the label) draws outside the letters, so
  // a word can fit its box and still cross the rim. Here the word, grown by its outline, must sit inside the pill's
  // curve at the height its capitals reach, with LIMITS.pillMargin to spare.
  // The dump lists a piece right after its parent, and two pieces can share a path (three "Rarity" pills in one row),
  // so a word's own ancestors are the last pieces listed before it under each path, not the last in the scene.
  const before = new Map();
  const pillOf = new Map();
  for (const n of scene.nodes) {
    before.set(n.path, n);
    if (n.text === undefined) continue;
    for (let at = n.path; at.includes('/'); at = at.slice(0, at.lastIndexOf('/'))) {
      const box = before.get(at);
      if (!box || box.bgT === undefined || box.bgT > 0.9) continue; // not drawn: look further out
      const round = box.r && box.r >= 4 && box.r >= Math.min(box.w, box.h) / 2 - 1 && box.w >= box.h;
      if (round) pillOf.set(n, box);
      break; // the nearest filled box is what the word sits on
    }
  }
  for (const { node } of shown) {
    if (node.text === undefined || !/[\p{L}\p{N}]/u.test(node.text) || node.lines) continue;
    const pill = pillOf.get(node);
    if (!pill) continue;
    const words = wordsRect(node);
    const stroke = node.ts2 && node.ts2[2] > 0.3 ? node.ts2[1] : 0;
    const middle = (words.y1 + words.y2) / 2;
    // a caption under a round button is the button's child but does not sit on it
    if (middle < pill.y || middle > pill.y + pill.h) continue;
    const half = (node.ts * LIMITS.capHeight) / 2 + stroke;
    const centre = pill.y + pill.h / 2;
    const reach = Math.max(Math.abs(middle - half - centre), Math.abs(middle + half - centre));
    const r = pill.r;
    // how far in from the pill's end its edge is at the height the letters reach
    const inset = reach >= r ? r : r - Math.sqrt(r * r - reach * reach);
    const room = pill.w - 2 * inset - 2 * LIMITS.pillMargin;
    const need = words.x2 - words.x1 + 2 * stroke;
    const over = Math.max(pill.x + inset + LIMITS.pillMargin - (words.x1 - stroke), words.x2 + stroke - (pill.x + pill.w - inset - LIMITS.pillMargin));
    if (over > 0.5) {
      const why = reach >= r ? `reaches ${px(reach)} px from the pill's middle line, its ends are round from ${px(r)}` : `with its ${px(stroke)} px outline needs ${px(need)} px, the pill is ${px(room)} px wide at that height`;
      add('pillfit', node, `word ${why} (${px(over)} px over the rim)${label(node)}`);
    }
  }

  // (issue 3594) Derek: "crates menu when opened you can see everything load in quickly but its weird seeing it all
  // load in". A window should be whole on the first frame it is drawn: what it gains in the next half second (rows,
  // pictures, words) pops in in front of the player. ui-shim's windowWatch counts it; a scene whose own code changed
  // the window in between (a tab tap, new data) is `touched` and skipped.
  for (const load of scene.loads || []) {
    if (load.touched) continue;
    const { first, later } = load;
    const gained = later.pieces - first.pieces;
    const why = [];
    if (gained >= LIMITS.loadsPieces && gained >= LIMITS.loadsShare * first.pieces) why.push(`${first.pieces} pieces then ${later.pieces}`);
    if (later.pictures - first.pictures >= LIMITS.loadsPictures) why.push(`${first.pictures} pictures then ${later.pictures}`);
    if (later.words - first.words >= LIMITS.loadsWords) why.push(`${first.words} words then ${later.words}`);
    // on a device a picture shows only once it has come down: ids the game never preloaded before the open pop in
    // one by one however whole the window is (Derek's Crates window, issue 3584)
    if ((first.cold ?? 0) >= LIMITS.coldPictures) why.push(`${first.cold} pictures not preloaded before it opened`);
    if (why.length === 0) continue;
    const where = `HUD/Root/${load.window}/Holder/Card`;
    const allow = allowedWindow('loadsin', scene.scene, load.window);
    const message = `the window builds in view: ${why.join(', ')} (${px(load.dt)} s watched)${allow ? ` (allowed: ${allow.reason})` : ''}`;
    add('loadsin', byPath.get(where) ?? null, message, where);
    if (allow) findings[findings.length - 1].gated = false;
  }

  // (issue 3594) Derek: "sometimes menus like the daily reward menu show a bunch of empty space and it looks weird".
  // From the top of a window's body to the bottom of its card, every band across it with nothing drawn (no word,
  // picture, button, or filled box with nothing in it) is measured; one taller than a row fails: more than
  // LIMITS.emptyMin px and more than LIMITS.emptyShare of that height (a window's own padding and the gaps between its
  // blocks stay under both).
  for (const { node: card, rect: cardRect } of cardShown) {
    const window = card.path.split('/')[2];
    const body = byPath.get(`${card.path}/Stack/Body`);
    const bodyRect = body && visibleRect(body);
    if (!bodyRect) continue;
    const top = bodyRect.y1;
    const bottom = cardRect.y2;
    const span = bottom - top;
    if (span <= 0) continue;
    const inside = shown.filter(({ node }) => node.path.startsWith(`${card.path}/Stack/Body/`));
    const hasKids = new Set();
    for (const { node } of inside) hasKids.add(node.path.slice(0, node.path.lastIndexOf('/')));
    const spanArea = (cardRect.x2 - cardRect.x1) * span;
    const bands = [];
    let left = cardRect.x2;
    let right = cardRect.x1;
    for (const { node, rect } of inside) {
      const leaf = !hasKids.has(node.path) && area(rect) < 0.5 * spanArea;
      const drawn =
        (node.text !== undefined && (node.ta ?? 1) > 0.05) ||
        (node.image && (node.imageT ?? 0) < 0.95) ||
        (node.press && (node.bgT ?? 1) < 0.9) ||
        (leaf && node.bgT !== undefined && node.bgT < 0.9) ||
        (leaf && node.bs && node.bs[2] > 0.3) ||
        // a filled box with something in it counts where it is drawn: a card, a row
        (hasKids.has(node.path) && node.bgT !== undefined && node.bgT < 0.9 && area(rect) < 0.5 * spanArea);
      if (!drawn) continue;
      const y1 = Math.max(top, rect.y1);
      const y2 = Math.min(bottom, rect.y2);
      if (y2 > y1) {
        bands.push([y1, y2]);
        left = Math.min(left, Math.max(cardRect.x1, rect.x1));
        right = Math.max(right, Math.min(cardRect.x2, rect.x2));
      }
    }
    // (issue 4283) Derek: "white space on right side menu of supplies". The rows kept the width their window asked for
    // in a card its tab group had made wider; the bands below never saw it, as every one had a row in it. A warning.
    if (right > left) {
      const wide = cardRect.x2 - cardRect.x1;
      const [atLeft, atRight] = [left - cardRect.x1, cardRect.x2 - right];
      const more = Math.abs(atRight - atLeft);
      if (more > Math.max(LIMITS.sideMin, LIMITS.sideShare * wide)) {
        const side = atRight > atLeft ? 'right' : 'left';
        add('sidespace', card, `a ${px(Math.max(atLeft, atRight))} px strip with nothing in it down the ${side} side (${px(Math.min(atLeft, atRight))} px at the other)`);
      }
    }
    const limit = Math.max(LIMITS.emptyMin, LIMITS.emptyShare * span);
    bands.sort((a, b) => a[0] - b[0]);
    let at = top;
    let worst = null;
    const consider = (from, to) => {
      if (to - from > limit && (!worst || to - from > worst.to - worst.from)) worst = { from, to };
    };
    for (const [y1, y2] of bands) {
      if (y1 > at) consider(at, y1);
      at = Math.max(at, y2);
    }
    if (bottom > at) consider(at, bottom);
    if (!worst) continue;
    const gap = worst.to - worst.from;
    const allow = allowedWindow('emptyspace', scene.scene, window);
    const share = Math.round((100 * gap) / span);
    const message = `a ${px(gap)} px band (${share}% of the body) with nothing in it, from y ${px(worst.from)} to ${px(worst.to)}; more than ${px(limit)} px is a row${allow ? ` (allowed: ${allow.reason})` : ''}`;
    add('emptyspace', card, message);
    if (allow) findings[findings.length - 1].gated = false;
  }

  // (issue 4242) wordsonly: a button that shows words and no picture (vault page text-only-for-kids: every action has
  // a picture, the words go with it, never alone). A button is a piece that takes a press. Its words are the letters
  // drawn inside it. Its picture is an image drawn inside it, or one drawn right beside it on the same card or row
  // (two steps up the tree, no further away than the button is tall): a row's icon beside its Claim button counts. A sign made of symbols
  // and no letters (an X, a tick, an arrow, a number) is its own picture. The cloud gate cannot load asset images,
  // but an image piece is there all the same, so a real picture counts. A warning for now: the buttons main has
  // today are listed on issue 4242; it joins the gate once they are fixed or allow-listed.
  {
    const hasLetters = (text) => /\p{L}{2,}/u.test(text);
    const isPicture = (node, rect) => node.image && (node.imageT ?? 0) < 0.95 && rect.x2 - rect.x1 >= 10 && rect.y2 - rect.y1 >= 10;
    const pictures = shown.filter(({ node, rect }) => isPicture(node, rect));
    const said = new Set();
    for (const { node, rect } of shown) {
      if (!node.press || rect.x2 - rect.x1 < 20 || rect.y2 - rect.y1 < 16) continue;
      const under = `${node.path}/`;
      const words = shown
        .filter(({ node: n }) => (n === node || n.path.startsWith(under)) && n.text !== undefined && (n.ta ?? 1) > 0.3 && hasLetters(n.text))
        .map(({ node: n }) => n.text.replace(/\s+/g, ' ').trim());
      if (words.length === 0) continue;
      if (pictures.some(({ node: n }) => n === node || n.path.startsWith(under))) continue;
      // the card the button sits on: two steps up (a Button holder, then its card or row)
      const parent = `${node.path.split('/').slice(0, -2).join('/')}/`;
      const reach = Math.max(24, rect.y2 - rect.y1);
      const beside = pictures.some(
        ({ node: n, rect: r }) =>
          n.path.startsWith(parent) &&
          r.x1 <= rect.x2 + reach && r.x2 >= rect.x1 - reach && r.y1 <= rect.y2 + reach && r.y2 >= rect.y1 - reach,
      );
      if (beside) continue;
      const key = `${node.path}|${words[0]}`;
      if (said.has(key)) continue;
      said.add(key);
      const allow = allowedWords(node.path, words[0]);
      add('wordsonly', node, `button "${words[0].slice(0, 40)}" shows words and no picture: put its picture inside it or right beside it${allow ? ` (allowed: ${allow.reason})` : ''}`);
      if (allow) findings[findings.length - 1].allowed = true;
    }
  }

  for (const e of scene.errors) {
    if (e.kind === 'error') add('error', null, e.text.split('\n').slice(0, 6).join(' | '));
    else add('warning', null, e.text.split('\n')[0]);
  }
  return findings;
}

const keyOf = (f) => `${f.profile}|${f.scene}|${f.check}|${f.path || f.message.slice(0, 80)}`;

// New findings are the ones over the baseline's count for their key; fixed are baseline keys with fewer now.
// A run limited to one scene cannot tell which earlier window first showed a shared piece (the window frame, the
// HUD behind it), so there a finding the baseline holds under any scene of the same size passes (review N275).
export function compareBaseline(results, baseline, filtered = false) {
  const counts = {};
  const byKey = new Map();
  for (const r of results) {
    for (const f of r.findings) {
      if (!f.gated) continue;
      const key = keyOf(f);
      counts[key] = (counts[key] || 0) + 1;
      if (!byKey.has(key)) byKey.set(key, []);
      byKey.get(key).push(f);
    }
  }
  const accepted = baseline.findings || {};
  const anyScene = new Map();
  for (const [key, count] of Object.entries(accepted)) {
    const [profile, , check, ...rest] = key.split('|');
    const loose = `${profile}|${check}|${rest.join('|')}`;
    anyScene.set(loose, (anyScene.get(loose) || 0) + count);
  }
  const fresh = [];
  for (const [key, list] of byKey) {
    let allowed = accepted[key] || 0;
    if (filtered && allowed === 0) {
      const [profile, , check, ...rest] = key.split('|');
      allowed = anyScene.get(`${profile}|${check}|${rest.join('|')}`) || 0;
    }
    for (const f of list.slice(allowed)) {
      f.fresh = true;
      fresh.push(f);
    }
  }
  const ran = new Set(results.map((r) => `${r.profile.name}|${r.scene}`));
  const fixed = Object.keys(accepted).filter((key) => {
    const [profile, scene] = key.split('|');
    return ran.has(`${profile}|${scene}`) && (counts[key] || 0) < accepted[key];
  });
  const sorted = {};
  for (const key of Object.keys(counts).sort()) sorted[key] = counts[key];
  return { fresh, fixed, counts: sorted };
}

// ---------------------------------------------------------------------------------------------------------------
// Report: index.html with every scene's picture, report.md with the findings

const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]);
const FONT_CSS = {
  FredokaOne: "'Fredoka One', 'Fredoka', 'Arial Rounded MT Bold', sans-serif",
  Nunito: "'Nunito', 'Segoe UI', sans-serif",
};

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
    const at = `x="${px(r.x1)}" y="${px(r.y1)}" width="${px(rw)}" height="${px(rh)}"${rx}`;
    if (n.bgT < 0.98) parts.push(`<rect ${at} fill="#${n.bg}" fill-opacity="${(1 - n.bgT).toFixed(2)}"/>`);
    // pictures are not downloaded: a tinted box stands in (9-slice faces come out right, icons as a square)
    if (n.image && n.imageT < 0.98) {
      parts.push(
        `<rect ${at} fill="#${n.ic || 'ffffff'}" fill-opacity="${(0.55 * (1 - n.imageT)).toFixed(2)}" stroke="#ffffff" stroke-opacity="0.3" stroke-dasharray="3 3"/>`,
      );
    }
    if (n.bs) {
      parts.push(`<rect ${at} fill="none" stroke="#${n.bs[0]}" stroke-width="${px(n.bs[1])}" stroke-opacity="${n.bs[2]}"/>`);
    }
    if (n.text !== undefined) {
      const anchor = n.tx === 'Left' ? 'start' : n.tx === 'Right' ? 'end' : 'middle';
      // the words sit inside the label's UIPadding, as Roblox draws them (wordsRect)
      const [pl, pr] = n.pad || [0, 0];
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
      const rows = n.lines || [n.text];
      const step = n.lines ? n.th / rows.length : n.th || n.ts;
      const top =
        n.ty === 'Center' || n.ty === undefined
          ? n.y + n.h / 2 - (step * (rows.length - 1)) / 2
          : n.ty === 'Top'
            ? n.y + step / 2
            : n.y + n.h - n.th + step / 2;
      rows.forEach((row, i) => {
        parts.push(
          `<text x="${px(tx)}" y="${px(top + i * step)}" dominant-baseline="central" text-anchor="${anchor}" font-size="${px(n.ts)}" fill="#${n.tc}" fill-opacity="${n.ta ?? 1}"${outline} style="font-family:${FONT_CSS[n.font] || 'sans-serif'}"${open}>${esc(row)}</text>`,
        );
      });
    }
  }
  for (const f of result.findings) {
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

export function writeReport(outDir, { results, fresh, fixed, seconds }) {
  const md = [
    '# UI gate report',
    '',
    `${results.length} scenes in ${seconds.toFixed(1)} s. ${fresh.length} new finding(s) fail the gate; baseline findings are listed but pass.`,
    '',
  ];
  if (fixed.length) {
    md.push(`Gone since the baseline (shrink it with --update-baseline): ${fixed.length}`, '');
    for (const key of fixed) md.push(`- ${key}`);
    md.push('');
  }
  const html = [
    '<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">',
    '<title>UI gate</title>',
    '<style>body{font-family:system-ui,sans-serif;margin:16px;background:#fdf7ee;color:#3b2a20}h2{margin-top:32px}',
    'img{max-width:100%;border:1px solid #c9b8a6}li.new{color:#c01616;font-weight:600}li.base{color:#9a5a00}li.warn{color:#26627e}',
    '.key{font-size:13px}</style></head><body>',
    '<h1>UI gate</h1>',
    `<p>${results.length} scenes, ${fresh.length} new finding(s). Red: new, fails the gate. Orange: in the baseline. Blue: warning only. Hover a box for its finding.</p>`,
  ];
  for (const result of results) {
    const file = `${result.profile.name}-${result.scene}.svg`;
    fs.writeFileSync(path.join(outDir, file), sceneSvg(result.profile, result));
    const title = `${result.scene} at ${result.profile.name} (${result.profile.width} x ${result.profile.height})`;
    md.push(`## ${title}`, '');
    html.push(`<h2>${esc(title)}</h2><img src="${file}" alt="${esc(title)}">`);
    if (result.findings.length === 0) {
      md.push('Nothing found.', '');
      continue;
    }
    html.push('<ul class="key">');
    for (const f of result.findings) {
      const kind = !f.gated ? 'warn' : f.fresh ? 'new' : 'base';
      const tag = kind === 'new' ? 'NEW' : kind === 'base' ? 'baseline' : 'warning';
      md.push(`- **${f.check}** (${tag}) \`${f.path}\`: ${f.message}`);
      html.push(`<li class="${kind}"><b>${esc(f.check)}</b> ${esc(f.path)}: ${esc(f.message)}</li>`);
    }
    md.push('');
    html.push('</ul>');
  }
  html.push('</body></html>');
  fs.writeFileSync(path.join(outDir, 'report.md'), md.join('\n') + '\n');
  fs.writeFileSync(path.join(outDir, 'index.html'), html.join('\n') + '\n');
  fs.writeFileSync(
    path.join(outDir, 'findings.json'),
    JSON.stringify(results.flatMap((r) => r.findings), null, 1) + '\n',
  );
}
