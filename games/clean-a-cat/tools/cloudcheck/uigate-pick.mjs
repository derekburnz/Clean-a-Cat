#!/usr/bin/env node
// The quick screen check (issues 3702 and 4271): the UI gate scenes a change can reach, picked from its diff against
// main, plus a small smoke set, with the same checks and baseline as the full gate. The scenes of a changed scene
// file and the strongest other picks up to TOUCHED are built at every gated size; the rest and the smoke set at KEY_SIZES. The run says what it left out. A new finding is
// built again on its own before it fails the check (see the end of this file).
// The full gate (prepush.sh --full, or check.yml) still runs every night on GitHub and on the commit of a live
// publish; this is what a UI, effects or customer motion pull request runs before it opens.
//
//   node uigate-pick.mjs                 pick and run (prepush.sh --screens calls this)
//   node uigate-pick.mjs --dry           print the picked scenes and why, run nothing
//   node uigate-pick.mjs --base <ref>    compare with another commit than origin/main (the merge base is used)
//   node uigate-pick.mjs --max 40        a bigger cap (the added scenes are built at the key sizes)
//   node uigate-pick.mjs --add A,B       scenes of your own on top of the picked ones, at every gated size
//   node uigate-pick.mjs --out dir       report folder (default <temp>/uigate-pick)
//   node uigate-pick.mjs --jobs 3        sizes built at once (default one per core; more runs out of memory)
//
// What picks a scene, strongest first (a scene is listed once, with its first reason):
//   1. file     a scene file under uigate-scenes/ the change adds or edits: all its scenes
//   2. switch   a live switch key on a changed line of src/ (or a new LiveFlagSwitches file): scenes naming "key"
//   3. module   a changed module under src/client/UI (or a src/ module one of them requires): scenes naming the module,
//               its window ("ShopWindow" -> "Shop"), or a UI.<function> whose body in UI/init.luau names it
//   4. smoke    SMOKE below, always: the HUD (always built) and the busiest windows
// Past the cap the strongest reasons are kept whole where they fit. Of a reason that does not fit, half the room goes to
// the scenes that share the most and rarest names with the changed code (one a scene file first), the other half is
// taken evenly spread (issue 4271: PR 4154's info card fault sat in a scene the even spread had skipped). A change to the gate itself, the shims or a module most windows use (Window, Kit, init) reaches every scene:
// what room is left under the cap goes to an even sample of all of them, the run says so, and the nightly full gate is
// the real check there.
// No change under src/ or the gate: nothing to build, it passes at once.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { execFileSync, spawn } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { switchKeys } from './switch-list.mjs';

const here = path.dirname(fileURLToPath(import.meta.url));
const gameRoot = path.resolve(here, '..', '..');
const repoRoot = path.resolve(gameRoot, '..', '..');
const GAME_REL = 'games/clean-a-cat/';
const CLOUD_REL = `${GAME_REL}tools/cloudcheck/`;

// The smoke set: windows with the most pieces, drawn on every run so a change that reaches them by a path the picker
// cannot read still shows. Keep it short: each adds 15 to 20 s.
const SMOKE = ['Shop', 'Pets', 'Settings', 'Quests'];
// How many picks are built at every gated size (more when the changed scene files alone have more). The rest, and the
// smoke set, are built at KEY_SIZES:
// the smallest phone in the shipped switch state, and in dev's switch state (what players get) a laptop (issue 4482:
// the PC here had default switches, so a window too tall for a laptop passed), a phone, the shortest phone and the
// smallest iPad; and the shortest phone with Roblox's largest text (issue 4512).
const TOUCHED = 8;
const KEY_SIZES = ['laptopdev', 'smallphone', 'phonedev', 'a06dev', 'a06bigdev', 'ipadminidev'];
// Files of the gate itself: a change here reaches every scene.
const GATE_FILES = /^games\/clean-a-cat\/(tools\/cloudcheck\/(uigate\.mjs|uigate-checks\.mjs|uigate-scenes\.luau|ui-shim\.luau|world-shim\.luau|rojo-tree\.mjs|uigate-baseline\.json|uigate-window-allow\.txt|uigate-wordsonly-allow\.txt)|default\.project\.json)$/;
// A window module's name without these ends is the window's own name ("ShopWindow" opens as "Shop").
const WINDOW_ENDS = /(Window|Card|View|Panel|Screen|Page|Board)$/;

const args = parseArgs(process.argv.slice(2));
const git = (...a) => execFileSync('git', a, { cwd: repoRoot, encoding: 'utf8', maxBuffer: 64 * 1024 * 1024 });

const baseRef = args.base || 'origin/main';
let base;
try {
  base = git('merge-base', baseRef, 'HEAD').trim();
} catch {
  console.error(`uigate-pick: no merge base with ${baseRef} (git fetch origin main first)`);
  process.exit(2);
}
// the working tree against the merge base: committed and uncommitted changes alike
const changed = git('diff', '--name-only', base).split('\n').filter(Boolean);
const added = git('ls-files', '--others', '--exclude-standard').split('\n').filter(Boolean);
const files = [...new Set([...changed, ...added])];
const srcFiles = files.filter((f) => f.startsWith(`${GAME_REL}src/`) && f.endsWith('.luau'));
const sceneFiles = files.filter((f) => f.startsWith(`${CLOUD_REL}uigate-scenes/`) && f.endsWith('.luau'));
const gateFiles = files.filter((f) => GATE_FILES.test(f));

if (srcFiles.length === 0 && sceneFiles.length === 0 && gateFiles.length === 0) {
  console.log('Screen check: no change under src/ or the UI gate, nothing on screen to build. Passed.');
  process.exit(0);
}

// every scene in run order, with the file that adds it
const names = execFileSync(process.execPath, [path.join(here, 'uigate.mjs'), '--names'], { cwd: here, encoding: 'utf8', maxBuffer: 16 * 1024 * 1024 })
  .split('\n')
  .filter(Boolean)
  .map((line) => {
    const [name, file] = line.split('\t');
    return { name, file };
  });
const order = new Map(names.map((s, i) => [s.name, i]));

// each scene's text: its whole file for a scene file, its own entry for a scene of uigate-scenes.luau (from its name
// line to the next scene's), nothing for one made in a loop (the Contrast copies)
const fileText = new Map();
const readCloud = (file) => {
  if (!fileText.has(file)) {
    const full = path.join(here, file);
    fileText.set(file, fs.existsSync(full) ? fs.readFileSync(full, 'utf8') : '');
  }
  return fileText.get(file);
};
const coreText = readCloud('uigate-scenes.luau');
const coreEntries = new Map();
{
  const marks = [...coreText.matchAll(/^\t\t"([A-Za-z0-9_]+)",\s*$/gm)];
  marks.forEach((m, i) => coreEntries.set(m[1], coreText.slice(m.index, i + 1 < marks.length ? marks[i + 1].index : coreText.length)));
}
const textOf = (scene) => (scene.file === 'uigate-scenes.luau' ? coreEntries.get(scene.name) || '' : readCloud(scene.file));

const picked = new Map(); // name -> reason
const tiers = { file: [], switch: [], module: [], call: [] };
const why = { file: new Set(), switch: new Set(), module: new Set() };
const want = (tier, scene, reason) => {
  if (picked.has(scene)) return;
  tiers[tier].push(scene);
  picked.set(scene, reason);
};

// 1. changed scene files
for (const f of sceneFiles) {
  const rel = f.slice(CLOUD_REL.length);
  const own = names.filter((n) => n.file === rel);
  if (own.length === 0 && fs.existsSync(path.join(here, rel))) {
    console.error(`uigate-pick: ${rel} changed but adds no scene to the gate's list (${names.length} scenes read), so nothing would check it`);
    process.exit(2);
  }
  for (const s of own) want('file', s.name, `scene file ${path.basename(f)}`);
  why.file.add(path.basename(f));
}

// 2. switch keys on changed lines of src/
const keys = new Set(switchKeys(gameRoot, 'uigate-pick'));
const touchedKeys = new Set();
if (srcFiles.length > 0) {
  const diff = git('diff', '-U0', base, '--', ...srcFiles.filter((f) => !added.includes(f)));
  for (const line of diff.split('\n')) {
    if (!/^[+-]/.test(line) || /^(\+\+\+|---) /.test(line)) continue;
    for (const m of line.matchAll(/"([A-Za-z0-9]+)"/g)) if (keys.has(m[1])) touchedKeys.add(m[1]);
  }
  for (const f of srcFiles) {
    const m = /src\/shared\/LiveFlagSwitches\/([A-Za-z0-9]+)\.luau$/.exec(f);
    if (m) touchedKeys.add(m[1]);
    if (added.includes(f)) {
      const text = fs.readFileSync(path.join(repoRoot, f), 'utf8');
      for (const k of text.matchAll(/"([A-Za-z0-9]+)"/g)) if (keys.has(k[1])) touchedKeys.add(k[1]);
    }
  }
}
for (const key of touchedKeys) {
  why.switch.add(key);
  for (const s of names) if (textOf(s).includes(`"${key}"`)) want('switch', s.name, `switch ${key}`);
}

// 3. changed modules: those under src/client/UI, and the UI modules that require any other changed src/ module
const uiDir = path.join(gameRoot, 'src', 'client', 'UI');
const uiModules = listLuau(uiDir);
const moduleName = (file) => {
  const base = path.basename(file, '.luau');
  return base === 'init' ? path.basename(path.dirname(file)) : base;
};
const tokens = new Set();
for (const f of srcFiles) {
  const name = moduleName(f);
  if (f.startsWith(`${GAME_REL}src/client/UI/`)) {
    tokens.add(name);
    continue;
  }
  // one step back along require: the UI modules that name this one
  const word = new RegExp(`\\b${name}\\b`);
  for (const m of uiModules) if (word.test(fs.readFileSync(m, 'utf8'))) tokens.add(moduleName(m));
}
const initText = fs.existsSync(path.join(uiDir, 'init.luau')) ? fs.readFileSync(path.join(uiDir, 'init.luau'), 'utf8') : '';
const uiFunctions = [...initText.matchAll(/^function UI\.([A-Za-z0-9_]+)\(/gm)].map((m, i, all) => ({
  name: m[1],
  body: initText.slice(m.index, i + 1 < all.length ? all[i + 1].index : initText.length),
}));
// modules most windows use: a change there reaches every scene (HUD is UI/HUD/init.luau, whose name is in every path)
const WIDE = new Set(['UI', 'HUD', 'Window', 'Kit', 'WindowTabs', 'MenuFrame', 'WarmTheme', 'TextInk', 'Motion']);
const wideTokens = [...tokens].filter((t) => WIDE.has(t));
// a UI.<function> that most scenes call (open, closeAll, setCoins) says nothing about which window a module draws
const GENERIC = 40;
const callers = (fn) => new RegExp(`UI\\.${fn.name}\\(`);
const usedBy = new Map(uiFunctions.map((fn) => [fn.name, names.filter((s) => callers(fn).test(textOf(s))).length]));
for (const token of [...tokens].filter((t) => !WIDE.has(t))) {
  why.module.add(token);
  const word = new RegExp(`\\b${token}\\b`);
  const direct = [word];
  const stem = token.replace(WINDOW_ENDS, '');
  if (stem && stem !== token) direct.push(new RegExp(`"${stem}"`));
  const calls = uiFunctions.filter((fn) => usedBy.get(fn.name) <= GENERIC && word.test(fn.body)).map(callers);
  for (const s of names) if (direct.some((p) => p.test(textOf(s)))) want('module', s.name, `module ${token}`);
  for (const s of names) if (calls.some((p) => p.test(textOf(s)))) want('call', s.name, `module ${token}, through UI`);
}

// The names on the changed lines of src/ and in their hunks' own functions, each with its weight: a name few scenes use
// says more about which scene draws the change than one many use.
const changedNames = new Map();
if (srcFiles.length > 0) {
  const diff = git('diff', '-U0', base, '--', ...srcFiles.filter((f) => !f.includes('/LiveFlagSwitches/')));
  const found = new Set();
  for (const line of diff.split('\n')) {
    if (/^(\+\+\+|---) /.test(line) || !/^([+-]|@@)/.test(line)) continue;
    const code = line.replace(/^@@.*?@@/, '').replace(/--.*$/, ''); // no comments: their words are plain English
    for (const m of code.matchAll(/[A-Za-z][A-Za-z0-9]{4,}/g)) found.add(m[0]);
  }
  for (const name of found) {
    const word = new RegExp(`\\b${name}\\b`);
    const uses = names.filter((s) => word.test(textOf(s))).length;
    if (uses > 0 && uses <= GENERIC) changedNames.set(name, { word, weight: Math.log(names.length / uses) });
  }
}
const sceneOf = new Map(names.map((s) => [s.name, s]));
const score = (name) => {
  const text = textOf(sceneOf.get(name));
  let sum = 0;
  for (const { word, weight } of changedNames.values()) if (word.test(text)) sum += weight;
  return sum;
};
function nearest(list, count) {
  const ranked = list.map((name) => ({ name, score: score(name) })).filter((s) => s.score > 0).sort((a, b) => b.score - a.score || order.get(a.name) - order.get(b.name));
  const files = new Set();
  const first = ranked.filter(({ name }) => {
    const { file } = sceneOf.get(name);
    if (file === 'uigate-scenes.luau') return true; // each scene there has a text of its own
    if (files.has(file)) return false;
    files.add(file);
    return true;
  });
  return [...first, ...ranked.filter((s) => !first.includes(s))].slice(0, count).map((s) => s.name);
}

// the cap: the strongest tiers whole where they fit, the rest of a tier evenly spread
const max = args.max !== undefined && Number(args.max) >= 0 ? Number(args.max) : 16;
const smoke = SMOKE.filter((n) => order.has(n));
const room = Math.max(0, max - smoke.length);
const chosen = [];
const left = [];
for (const tier of ['file', 'switch', 'module', 'call']) {
  const list = tiers[tier].filter((n) => !smoke.includes(n));
  const space = room - chosen.length;
  if (list.length <= space) chosen.push(...list);
  else {
    const close = nearest(list, Math.ceil(space / 2));
    const take = [...close, ...spread(list.filter((n) => !close.includes(n)), space - close.length)];
    chosen.push(...take);
    left.push(...list.filter((n) => !take.includes(n)));
  }
}
const wide = gateFiles.length > 0 || wideTokens.length > 0;
if (wide && chosen.length < room) {
  const rest = names.map((s) => s.name).filter((n) => !picked.has(n) && !smoke.includes(n));
  for (const n of spread(rest, room - chosen.length)) {
    chosen.push(n);
    picked.set(n, 'sample of a wide change');
  }
}
for (const n of smoke) if (!picked.has(n)) picked.set(n, 'smoke');
const extra = (args.add || '').split(',').filter(Boolean);
for (const n of extra) {
  if (!order.has(n)) {
    console.error(`uigate-pick --add: no scene named ${n} (node uigate.mjs --names lists them)`);
    process.exit(2);
  }
  if (!picked.has(n)) picked.set(n, 'asked');
}
const byOrder = (list) => [...new Set(list)].sort((a, b) => order.get(a) - order.get(b));
const run = byOrder([...chosen, ...smoke, ...extra]);
const everySize = byOrder([...chosen.filter((n) => picked.get(n) !== 'sample of a wide change').slice(0, Math.max(TOUCHED, chosen.filter((n) => tiers.file.includes(n)).length)), ...extra]);
const keyOnly = run.filter((n) => !everySize.includes(n));
const sizes = execFileSync(process.execPath, [path.join(here, 'uigate.mjs'), '--gated', '--list'], { cwd: here, encoding: 'utf8' })
  .split('\n')
  .filter(Boolean);
const unknownSize = KEY_SIZES.filter((s) => !sizes.includes(s));
if (unknownSize.length > 0) throw new Error(`uigate-pick: KEY_SIZES names no gated size: ${unknownSize.join(', ')}`);
const otherSizes = sizes.filter((s) => !KEY_SIZES.includes(s));

console.log(`Screen check (issue 3702): ${files.length} file(s) differ from ${baseRef}; ${run.length} of ${names.length} scenes`);
if (why.file.size) console.log(`  scene files: ${[...why.file].join(', ')}`);
if (why.switch.size) console.log(`  switches: ${[...why.switch].join(', ')}`);
if (why.module.size) console.log(`  modules: ${[...why.module].join(', ')}`);
if (everySize.length > 0) console.log(`At all ${sizes.length} gated sizes (${everySize.length}):`);
for (const n of everySize) console.log(`  ${n}  (${picked.get(n)})`);
if (keyOnly.length > 0) console.log(`At ${KEY_SIZES.length} key sizes, ${KEY_SIZES.join(', ')} (${keyOnly.length}):`);
for (const n of keyOnly) console.log(`  ${n}  (${picked.get(n)})`);
if (wide) {
  console.log(
    `  WIDE: ${[...gateFiles.map((f) => path.basename(f)), ...wideTokens].join(', ')} reach every scene; this run is a sample. The nightly full gate is the real check (prepush.sh --full to run it here).`,
  );
}
console.log('Left out (the nightly full gate and the check before a live publish build them):');
if (keyOnly.length > 0) console.log(`  the ${keyOnly.length} key size scenes at ${otherSizes.join(', ')}`);
if (left.length > 0) {
  console.log(`  ${left.length} more scene(s) the change reaches, past the cap of ${max} (--max ${max + left.length} runs them all, --add A,B the ones you name):`);
  console.log(`    ${left.join(', ')}`);
}
console.log(`  ${names.length - run.length - left.length} scene(s) the change was not seen to reach`);
if (args.dry) process.exit(0);

const started = Date.now();
const proofAtStart = proofCode();
const out = path.resolve(args.out || path.join(os.tmpdir(), 'uigate-pick'));
// one size per core: all of them at once ran a 4 core, 16 GB cloud box out of memory (each size's state holds about 1 GB)
const jobs = Number(args.jobs) > 0 ? Number(args.jobs) : os.availableParallelism();
// --short-close: the closes of scene files this run draws nothing of do not wait on the clock (uigate.mjs)
const build = (list, scenes, dir) => gate(['--sizes', list.join(','), '--scene', scenes.join(','), '--short-close', '--jobs', String(jobs), '--out', dir], true);
const runs = [await build(KEY_SIZES, run, path.join(out, 'key'))];
if (everySize.length > 0) runs.push(await build(otherSizes, everySize, path.join(out, 'other')));
const reports = `${path.join(out, 'key', 'index.html')}${everySize.length > 0 ? ` and ${path.join(out, 'other', 'index.html')}` : ''}`;
const ran = `${everySize.length} scenes at all ${sizes.length} gated sizes, ${keyOnly.length} at ${KEY_SIZES.length} key sizes${wide ? ', a sample of a wide change' : ''}`;
const minutes = () => ((Date.now() - started) / 60000).toFixed(1);
if (runs.every((r) => r.status === 0)) {
  console.log(`Screen check passed in ${minutes()} min (${ran}).`);
  printProof();
  process.exit(0);
}
// A picked list is a scene order the full gate never runs, and some scenes read state an earlier one left (the order
// leaks of issues 3270 and 3561). Each new finding is built again on its own, after only the scenes before it in its
// own file (a file's scenes share their switches), at its own size: one that holds there fails the check; one that
// goes away is an order note, left to the nightly full gate.
const failed = new Map(); // "size scene" -> lines
let unread = false; // a run that failed with no finding to read (a crash), or with more than the log lists
for (const { status, text } of runs) {
  if (status === 0) continue;
  const cut = text.indexOf('new finding(s):');
  const tail = cut < 0 ? '' : text.slice(cut);
  let found = 0;
  for (const m of tail.matchAll(/^ {2}(\S+) (\S+) [a-z]+: .*$/gm)) {
    const key = `${m[1]} ${m[2]}`;
    if (!failed.has(key)) failed.set(key, []);
    failed.get(key).push(m[0].trim());
    found += 1;
  }
  if (found === 0 || /^ {2}\.\.\. and \d+ more/m.test(tail)) unread = true;
}
if (unread || failed.size > 12) {
  console.log(`Screen check FAILED in ${minutes()} min (${ran}). Report: ${reports}`);
  process.exit(1);
}
console.log(`\nScreen check: ${failed.size} size and scene pair(s) with new findings; each is built again on its own`);
const held = [];
const queue = [...failed.keys()];
await Promise.all(
  Array.from({ length: Math.min(jobs, queue.length) }, async () => {
    for (let key = queue.shift(); key; key = queue.shift()) {
      const [size, scene] = key.split(' ');
      const file = names.find((n) => n.name === scene)?.file;
      const before = file && file !== 'uigate-scenes.luau' ? names.filter((n) => n.file === file).map((n) => n.name) : [scene];
      const alone = before.slice(0, before.indexOf(scene) + 1);
      const res = await gate(['--sizes', size, '--scene', alone.join(','), '--out', path.join(out, 'alone', `${size}-${scene}`)], false);
      const at = res.text.indexOf('new finding(s):');
      if (res.status !== 0 && (at < 0 || res.text.slice(at).includes(` ${scene} `))) held.push(key);
    }
  }),
);
for (const key of failed.keys()) {
  const tag = held.includes(key) ? 'FAIL (holds on its own)' : 'order note (gone on its own; the nightly full gate has the real order)';
  console.log(`  ${tag}: ${key}`);
  for (const line of failed.get(key)) console.log(`      ${line}`);
}
if (held.length > 0) {
  console.log(`Screen check FAILED in ${minutes()} min: ${held.length} finding(s) hold on their own. Report: ${reports}`);
  process.exit(1);
}
console.log(`Screen check passed in ${minutes()} min with order notes only (${ran}).`);
printProof();
process.exit(0);

// The line for the pull request body (issue 4538): the code of the very change this run built, worked out by
// vault-checks.sh, which the pull request check works out again. Only after a pass, only for the usual run (no --base,
// no smaller --max) and only when what was built is what is committed, at the start and still at the end: a commit made
// while the scenes ran is code this run never built.
function printProof() {
  if (args.base || (args.max !== undefined && Number(args.max) < 16)) return;
  const code = proofCode();
  if (code === undefined || code !== proofAtStart) {
    console.log('No proof code: src/ had changes that were not committed, or changed while this ran. Commit them and run this again for the line the pull request needs.');
    return;
  }
  if (code) console.log(`For the pull request body: prepush --screens passed, proof ${code}`);
}

// the code of what is committed now ('' when no client or shared code changed), undefined while src/ has other changes
function proofCode() {
  if (git('status', '--porcelain', '--', `${GAME_REL}src`).trim() !== '') return undefined;
  return execFileSync('bash', [path.join(gameRoot, 'tools', 'vault-checks.sh'), '--proof'], { cwd: repoRoot, encoding: 'utf8' }).trim();
}

// uigate.mjs with these arguments, its lines shown as they come (show) and kept for reading back
function gate(gateArgs, show) {
  return new Promise((resolve, reject) => {
    const child = spawn(process.execPath, [path.join(here, 'uigate.mjs'), ...gateArgs], { cwd: here, stdio: ['ignore', 'pipe', 'inherit'] });
    let text = '';
    child.stdout.on('data', (chunk) => {
      text += chunk;
      if (show) process.stdout.write(chunk);
    });
    child.on('error', reject);
    child.on('exit', (status) => resolve({ status, text }));
  });
}

function spread(list, count) {
  if (count <= 0) return [];
  if (count >= list.length) return list.slice();
  const step = list.length / count;
  return Array.from({ length: count }, (_, i) => list[Math.floor(i * step)]);
}

function listLuau(dir) {
  if (!fs.existsSync(dir)) return [];
  return fs.readdirSync(dir, { withFileTypes: true }).flatMap((entry) => {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) return listLuau(full);
    return entry.name.endsWith('.luau') ? [full] : [];
  });
}

function parseArgs(argv) {
  const out = {};
  for (let i = 0; i < argv.length; i++) {
    const arg = argv[i];
    if (arg === '--dry') out.dry = true;
    else if (arg === '--base') out.base = argv[++i];
    else if (arg === '--max') out.max = argv[++i];
    else if (arg === '--add') out.add = argv[++i];
    else if (arg === '--out') out.out = argv[++i];
    else if (arg === '--jobs') out.jobs = argv[++i];
    else if (arg === '--help' || arg === '-h') {
      console.log('usage: node uigate-pick.mjs [--dry] [--base origin/main] [--max 16] [--add SceneA,SceneB] [--jobs n] [--out dir]');
      process.exit(0);
    } else throw new Error(`unknown argument ${arg}`);
  }
  return out;
}
