#!/usr/bin/env node
// UI gate: a cloud check that fails tiny buttons,
// small text and off-screen windows.
//
//   node uigate.mjs [--out dir] [--devices] [--tablets] [--devstate] [--profile phone] [--scene Example] [--update-baseline] [--verbose]
//   node uigate.mjs --shard 2/4 --save dir     (build one quarter of the scenes, write them to dir, check nothing)
//   node uigate.mjs --merge dir                (read every shard back in order and check them together)
//       Not used by CI, and not the same as a full run: a shard starts its slice of the scene list in a fresh
//       state, and some scenes come out differently without the scenes before them. Measured 2026-12-06 with two
//       shards: 681 of 3,348 scene files differed from the full run's. CI splits by set of sizes instead (check.yml),
//       where every size still runs the whole list in its own process and comes out byte for byte the same.
//   node uigate.mjs --gated [--jobs 4]         (prepush.sh: the three sets a pull request is gated on, in one run)
//   node uigate.mjs --sizes phone,fire7        (CI: these gated sizes only, each checked in full; check.yml gives every
//                                               gated size to one machine, and tools/check-sizes-test.sh proves it)
//   node uigate.mjs --gated --list             (the names of the gated sizes, one a line)
//
// Builds the real UI (src/client/UI) in the cloud at three screen sizes, the ones the ui-review skill names:
// desktop 1280 x 720, laptop 1366 x 768 and a phone at 844 x 390 with touch; --devices runs a tablet, a small phone
// and a console instead (DEVICE_PROFILES), which CI leaves out to keep its time. ui-shim.luau gives world-shim.luau a
// client (PlayerGui, camera, input), working signals on a virtual clock, and Roblox's 2D layout. uigate-scenes.luau
// starts the UI as UIController does with a mid-game player, then opens each window the way the game does.
// After each scene every GuiObject a player would see is read back in screen pixels and checked
// (uigate-checks.mjs):
//   tap      something pressable smaller than 44 px on a phone or 36 px with a mouse, after UIScale
//   text     text that renders under 9 px
//   offscreen  a button, text or scroll list partly past the screen edge or under Roblox's top bar
//   fonts    more than two font families on screen
//   jitter   a property that flips between two or three values every few frames once the scene has settled
//            (rows that shake back and forth)
//   error    a script error or warning while the scene built
//   tiles    two HUD tiles, both in the left column or the bottom right corner, whose drawn edges (outline, key cap,
//            dot, glow) come closer than their outline; any other pair is 'tilesnear', a warning
// Warnings only (in the report, never a fail): pressables that overlap, and on the phone anything pressable under
// the thumbstick or the jump button. 'crowd': two buttons whose faces (outlines left out) touch or overlap by
// more than 1 px, or a button over a line of text that isn't its own. Anything under a solid cover in the same gui,
// and screen-size tap catchers, are skipped.
// A finding already in uigate-baseline.json does not fail; a new one does. --update-baseline writes the current
// findings as the new baseline. The report, a picture of each scene (SVG) and an index.html go to <out> (default
// <system temp>/game-uigate), never into the repo.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawn } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { Lua } from '@luau-rs/luau';
import { buildTree, jsonToLuau } from './rojo-tree.mjs';
import { DEVICE_PROFILES, DEVSTATE_PROFILES, EDGE_PROFILES, PROFILES, TABLET_PROFILES, checkScene, compareBaseline, writeReport } from './uigate-checks.mjs';
import { switchKeys } from './switch-list.mjs';

const here = path.dirname(fileURLToPath(import.meta.url));
const gameRoot = path.resolve(here, '..', '..');
const args = parseArgs(process.argv.slice(2));
const outDir = path.resolve(args.out || path.join(os.tmpdir(), 'game-uigate'));
const baselineFile = path.join(here, 'uigate-baseline.json');

const tree = buildTree(path.join(gameRoot, 'default.project.json'));
const worldSource = fs.readFileSync(path.join(here, 'world-shim.luau'), 'utf8');
const uiSource = fs.readFileSync(path.join(here, 'ui-shim.luau'), 'utf8');
const scenesSource = fs.readFileSync(path.join(here, 'uigate-scenes.luau'), 'utf8');
// UIGATE_SCENE_DIR swaps in another folder of scene files (uigate-switch-test.mjs uses it for its probe files)
const sceneFolder = process.env.UIGATE_SCENE_DIR ? path.resolve(process.env.UIGATE_SCENE_DIR) : path.join(here, 'uigate-scenes');
const sceneFiles = fs.existsSync(sceneFolder)
  ? fs
      .readdirSync(sceneFolder)
      .filter((name) => name.endsWith('.luau'))
      .sort((a, b) => (a < b ? -1 : a > b ? 1 : 0))
      .map((name) => [`uigate-scenes/${name}`, fs.readFileSync(path.join(sceneFolder, name), 'utf8')])
  : [];

// The state runs with its collector off (run-tests.mjs: the wasm collector can fault mid-run), so every scene's
// garbage stayed until the end; by (2026-11-06) the desktop run's one state passed the wasm's memory ceiling
// ("not enough memory" in watch(), about 24 minutes in). A full collection between scenes, when no Luau code is
// running, frees it; --mem prints the heap after each scene.
//
// A full collection walks the whole heap (150 MB at the first scene, near 500 MB at the last), so one after every
// scene was 45% of the gate's time (2026-12-06: 82 of 180 s for the phone alone). It now runs only once the heap has
// grown GC_ROOM_MB past what the last collection left, about one scene in forty; the heap peaks under 800 MB (the
// run with no collection at all died past 24 minutes of scenes) and the scenes come out byte for byte the same. UIGATE_GC_ROOM_MB=0 collects after every scene again.
// (issue 2745) That peak was a leak: destroyed windows kept their connections, so nothing closed was ever freed and
// a dev-state size climbed about 5 MB a scene (3.9 GB by its 594th scene, a06dev died at the ceiling). Since
// Destroy drops them (ui-shim.luau), the heap stays near 410 MB for the whole run.
const GC_ROOM_MB = Number(process.env.UIGATE_GC_ROOM_MB ?? 256);
let heapAfterCollect = 0;
function collect(lua, name) {
  if (heapAfterCollect > 0 && lua.usedMemory < heapAfterCollect + GC_ROOM_MB * 1048576) {
    if (args.mem) console.error(`uigate mem ${name}: ${(lua.usedMemory / 1048576).toFixed(1)} MB (not collected)`);
    return;
  }
  lua.gcRestart();
  lua.gcCollect();
  lua.gcStop();
  heapAfterCollect = lua.usedMemory;
  if (args.mem) console.error(`uigate mem ${name}: ${(lua.usedMemory / 1048576).toFixed(1)} MB`);
}

// One fresh Luau state per screen size, so nothing one size left behind leaks into the next.
async function runProfile(profile) {
  heapAfterCollect = 0;
  const lua = await Lua.create({ sandbox: false, libraries: 'all' });
  lua.gcStop(); // run-tests.mjs: the wasm collector can fault on big states
  lua.globals.set(
    'print',
    lua.createFunction((...parts) => {
      if (args.verbose) console.log(parts.map(String).join(' '));
    }),
  );
  const hostLoad = lua.createFunction((kind, key, env) => {
    const file = String(key);
    if (String(kind) === 'asset') {
      return lua.load(jsonToLuau(fs.readFileSync(file, 'utf8')), { name: path.basename(file) });
    }
    let source = fs.readFileSync(file, 'utf8');
    if (file.endsWith('.json')) source = jsonToLuau(source);
    const chunkName = path.relative(gameRoot, file).split(path.sep).join('/');
    return lua.load(source, { name: chunkName, environment: env });
  });
  const world = lua.load(worldSource, { name: 'world-shim' }).call(tree, hostLoad)[0];
  const ui = lua
    .load(uiSource, { name: 'ui-shim' })
    .call(world, {
      width: profile.width,
      height: profile.height,
      touch: profile.touch,
      inset: profile.inset,
      sideInset: profile.sideInset,
      textSize: profile.textSize,
      transparency: profile.transparency,
      displaySize: profile.displaySize,
    })[0];
  // the scenes run with the game's globals (workspace, the virtual os.time), as a LocalScript would
  const env = world.rawGet('internals').rawGet('env');
  const scenes = lua.load(scenesSource, { name: 'uigate-scenes', environment: env }).call(ui)[0];
  // (issue 2246) one file per scene in uigate-scenes/, in name order, added after the whole list above
  const helpers = scenes.rawGet('helpers').call()[0];
  const fileOf = new Map(); // scene name -> the scene file that added it (none for the scenes in uigate-scenes.luau)
  for (const [file, source] of sceneFiles) {
    const entry = lua.load(source, { name: file, environment: env }).call(helpers)[0];
    const before = scenes.rawGet('names').toArray().length;
    scenes.rawGet('add').call(file, entry);
    for (const name of scenes.rawGet('names').toArray().slice(before)) fileOf.set(String(name), file);
  }
  // (issue 2855) Every switch as it stands before a scene file's first scene, put back after its last one, so a
  // file that turns a switch on and leaves it on can no longer change the scene files after it. Scenes in one file
  // still share their switches, in order, as the file wrote them.
  const saveSwitches = lua.load(SAVE_SWITCHES, { name: 'uigate-save-switches', environment: env }).call()[0];
  const fn = (name) => ui.rawGet(name);
  const run = (f, settle) => fn('run').call(f, settle);
  const takeErrors = () => {
    const raw = String(fn('takeErrors').call()[0]);
    if (raw === '') return [];
    return raw.split('\0\0').map((pair) => {
      const cut = pair.indexOf('\0');
      return { kind: pair.slice(0, cut), text: pair.slice(cut + 1) };
    });
  };
  const snapshot = () =>
    String(fn('snapshot').call()[0])
      .split('\n')
      .filter(Boolean)
      .map((line) => JSON.parse(line));

  // one settled second with every property write recorded: what flips back and forth is jitter
  const watch = () =>
    String(fn('watch').call(1, 6)[0])
      .split('\n')
      .filter(Boolean)
      .map((line) => {
        const [where, prop, changes, distinct] = line.split('\t');
        return { path: where, prop, changes: Number(changes), distinct: Number(distinct) };
      });
  const results = [];
  // --flag a,b: those live switches read true from the start, as on a server that has them on (the UI builds its
  // windows once, at setup)
  // a profile can name its own switches too (phonecomfort turns on comfortSettings)
  const flags = [process.env.UIGATE_FLAG || '', ...(profile.flags || [])].join(',');
  for (const flag of flags.split(',').filter((f) => /^[A-Za-z0-9]+$/.test(f))) {
    lua.load(`game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_${flag}", true)`, { name: 'uigate-flag', environment: env }).call();
  }
  // --devstate (issue 1465): every switch dev has on reads true, and stays true; the scenes' flag() reads the pin
  for (const flag of profile.devState ? devSwitches() : []) {
    lua
      .load(
        `local r = game:GetService("ReplicatedStorage") r:SetAttribute("LiveFlag_${flag}", true) r:SetAttribute("UIGatePin_${flag}", true)`,
        { name: 'uigate-devstate', environment: env },
      )
      .call();
  }
  // (issue 2715) the inkplugs check holds only where the switch is on: dev's state unless dev-switch-hold.txt keeps
  // it off, or --flag
  profile.inkPlugs =
    flags.split(',').includes('inkPlugs') || (Boolean(profile.devState) && devSwitches().includes('inkPlugs'));
  run(scenes.rawGet('setup'), 3);
  run(scenes.rawGet('close'), 0.6); // a window the login opens by itself (a Daily Treat that is due)
  const hudJitter = watch();
  const hud = { scene: 'HUD', nodes: snapshot(), errors: takeErrors(), jitter: hudJitter };
  // --shard k/n: a contiguous slice of the sorted scene list, in its own fresh state after the same setup. Only the
  // first shard keeps the HUD scene, so the merged run reads exactly like one full run.
  const shard = parseShard(args.shard);
  if (!shard || shard.k === 1) results.push(hud);
  let names = scenes.rawGet('names').toArray().map(String);
  if (shard) {
    const size = Math.ceil(names.length / shard.n);
    names = names.slice((shard.k - 1) * size, shard.k * size);
  }
  let fileOpen = null;
  let restore = null;
  const leaveFile = () => {
    if (restore) run(restore, 0);
    restore = null;
    fileOpen = null;
  };
  for (const name of names) {
    if (args.scene && !args.scene.split(',').includes(name)) continue; // one scene, or several in list order: A,B,C
    const file = fileOf.get(name) ?? null;
    if (file !== fileOpen) {
      leaveFile();
      if (file) restore = saveSwitches.call()[0];
      fileOpen = file;
    }
    // a Lua closure, not a host function: a pcall under a JS callback fails in luau-rs ("invalid async callback
    // continuation"), and UI code may guard its first draw with one
    const open = lua.load('local open, name = ... return function() return open(name) end').call(scenes.rawGet('open'), name)[0];
    run(open, 1.5);
    const jitter = watch();
    const touchControls = fn('touchControls').call()[0] !== false;
    results.push({ scene: name, nodes: snapshot(), errors: takeErrors(), jitter, touchControls });
    run(scenes.rawGet('close'), 0.6);
    takeErrors();
    collect(lua, name);
  }
  leaveFile();
  return results;
}

// Luau: returns a function that reads every switch (ReplicatedStorage's LiveFlag_ attributes, and the UIGatePin_ pins
// of --devstate) and returns another that sets them back exactly, clearing any the file added.
const SAVE_SWITCHES = `
local storage = game:GetService("ReplicatedStorage")
local function isSwitch(key)
	return string.sub(key, 1, 9) == "LiveFlag_" or string.sub(key, 1, 10) == "UIGatePin_"
end
return function()
	local saved = {}
	for key, value in storage:GetAttributes() do
		if isSwitch(key) then
			saved[key] = value
		end
	end
	return function()
		for key in storage:GetAttributes() do
			if isSwitch(key) and saved[key] == nil then
				storage:SetAttribute(key, nil)
			end
		end
		for key, value in saved do
			if storage:GetAttribute(key) ~= value then
				storage:SetAttribute(key, value)
			end
		end
	end
end
`;

const started = Date.now();
const all = [];
// --devices runs the three device sizes on their own. Each size also runs in its own node process (--emit), so
// every size gets a fresh wasm heap: three Luau states in one process sat at the wasm's memory ceiling, and on
// 2026-11-03 CI's phone run died with "not enough memory" after desktop and laptop.
// --gated is the sets a pull request is gated on (the usual sizes, --tablets, --devstate and EDGE_PROFILES) as one run:
// CI runs each set on a machine of its own, prepush.sh has one machine and fills its cores with this instead.
//
// --sizes is some of those sizes by name, for one CI machine. A size's scenes, findings and baseline keys are its
// own (each size is one process with the whole scene list, and every baseline key starts with the size's name), so
// the sizes checked on separate machines add up to exactly the --gated run.
const GATED_PROFILES = [...PROFILES, ...TABLET_PROFILES, ...DEVSTATE_PROFILES, ...EDGE_PROFILES];
if (args.list) {
  for (const profile of GATED_PROFILES) console.log(profile.name);
  process.exit(0);
}
const sizeNames = args.sizes ? args.sizes.split(',').filter(Boolean) : null;
if (sizeNames) {
  const unknown = sizeNames.filter((name) => !GATED_PROFILES.some((p) => p.name === name));
  if (unknown.length > 0 || sizeNames.length === 0 || new Set(sizeNames).size !== sizeNames.length) {
    throw new Error(`--sizes wants gated sizes, each once (${GATED_PROFILES.map((p) => p.name).join(', ')}); got ${args.sizes}`);
  }
}
const profiles = sizeNames
  ? GATED_PROFILES.filter((p) => sizeNames.includes(p.name))
  : args.gated
  ? GATED_PROFILES
  : args.tablets
  ? TABLET_PROFILES
  : args.devices
    ? DEVICE_PROFILES
    : args.devstate
      ? DEVSTATE_PROFILES
      : args.profile
        ? [...PROFILES, ...DEVICE_PROFILES, ...TABLET_PROFILES, ...DEVSTATE_PROFILES]
        : PROFILES;
// the small phone is in two lists (--devices and --devstate): one run of it is enough
const wanted = profiles.filter(
  (profile, i) => (!args.profile || args.profile === profile.name) && profiles.findIndex((p) => p.name === profile.name) === i,
);
// The sizes run side by side, one child process each (CI has 4 cores; run in turn they took about 25 minutes of the
// job's 31, 2026-11-06). Their scenes are read back in order below, so the report and the baseline check are the same.
const childScenes = new Map();
if (args.save && !args.emit) {
  // CI shard: every size side by side over this shard's scenes, saved for the --merge job; nothing is checked here.
  const shard = parseShard(args.shard);
  if (!shard) throw new Error('--save needs --shard k/n');
  fs.mkdirSync(args.save, { recursive: true });
  await Promise.all(
    wanted.map((profile) => runChild(profile, path.join(args.save, `${profile.name}-${shard.k}-of-${shard.n}.json`), true)),
  );
  console.log(`Shard ${shard.k}/${shard.n}: ${wanted.length} sizes ran side by side in ${((Date.now() - started) / 1000).toFixed(1)} s`);
  process.exit(0);
}
if (args.merge) {
  // CI: the shards' scenes in shard order are the full run, so the dedupe, the report and the baseline check below
  // are the same as one run's. A missing shard fails, so a lost artifact can never pass the gate.
  for (const profile of wanted) {
    const parts = fs.readdirSync(args.merge).flatMap((file) => {
      const m = file.match(new RegExp(`^${profile.name}-(\\d+)-of-(\\d+)\\.json$`));
      return m ? [{ file, k: Number(m[1]), n: Number(m[2]) }] : [];
    });
    parts.sort((a, b) => a.k - b.k);
    const n = parts[0]?.n;
    if (!n || parts.length !== n || parts.some((p, i) => p.k !== i + 1 || p.n !== n)) {
      throw new Error(`UI gate --merge: ${profile.name} has shards ${parts.map((p) => `${p.k}/${p.n}`).join(', ') || 'none'} in ${args.merge}`);
    }
    childScenes.set(profile.name, parts.flatMap((p) => JSON.parse(fs.readFileSync(path.join(args.merge, p.file), 'utf8'))));
  }
} else if (!args.emit && wanted.length > 1) {
  // every size at once, or --jobs N at a time (--gated: one per core, twelve at once would only fight for them)
  const jobs = Math.max(1, Number(args.jobs) || (args.gated ? os.availableParallelism() : wanted.length));
  // the sizes in dev's switch state take about twice as long as the others, so they start first
  const queue = [...wanted].sort((a, b) => Number(Boolean(b.devState)) - Number(Boolean(a.devState)));
  await Promise.all(
    Array.from({ length: Math.min(jobs, queue.length) }, async () => {
      for (let profile = queue.shift(); profile; profile = queue.shift()) {
        childScenes.set(profile.name, await runChild(profile));
      }
    }),
  );
  console.log(`${wanted.length} sizes ran ${Math.min(jobs, wanted.length)} at a time in ${((Date.now() - started) / 1000).toFixed(1)} s`);
}
for (const profile of wanted) {
  const t0 = Date.now();
  const scenes =
    !args.merge && (args.emit || wanted.length === 1) ? await runProfile(profile) : childScenes.get(profile.name);
  if (args.emit) {
    fs.writeFileSync(args.emit, JSON.stringify(scenes));
    process.exit(0);
  }
  // The HUD stays on screen behind every window: a finding is listed once, in the first scene that shows it.
  const seen = new Set();
  for (const scene of scenes) {
    const findings = checkScene(profile, scene).filter((f) => {
      if (f.check === 'error' || f.check === 'warning') return true;
      const key = `${f.check}|${f.path}|${f.message}`;
      if (seen.has(key) && scene.scene !== 'HUD') return false;
      seen.add(key);
      return true;
    });
    all.push({ profile, scene: scene.scene, nodes: scene.nodes, errors: scene.errors, findings, touchControls: scene.touchControls });
  }
  const nodes = scenes.reduce((n, s) => n + s.nodes.length, 0);
  console.log(
    `${profile.name} ${profile.width} x ${profile.height}: ${scenes.length} scenes, ${nodes} pieces, ${((Date.now() - t0) / 1000).toFixed(1)} s`,
  );
}

const baseline = fs.existsSync(baselineFile) ? JSON.parse(fs.readFileSync(baselineFile, 'utf8')) : { findings: {} };
const filtered = Boolean(args.profile || args.scene);
const { fresh, fixed, counts } = compareBaseline(all, baseline, filtered);
if (args.updateBaseline) {
  if (filtered) throw new Error('--update-baseline needs the full run (no --profile or --scene)');
  // the sizes this run left out (the device sizes, or the usual three under --devices) keep their accepted findings
  const ran = new Set(all.map((r) => r.profile.name));
  const kept = {};
  for (const [key, count] of Object.entries({ ...(baseline.findings || {}), ...counts })) {
    if (key in counts || !ran.has(key.split('|')[0])) kept[key] = counts[key] ?? count;
  }
  const findings = {};
  for (const key of Object.keys(kept).sort()) findings[key] = kept[key];
  const out = { note: 'UI gate findings accepted on 2026-11-01; fix them and shrink this file, never grow it by hand.', findings };
  fs.writeFileSync(baselineFile, JSON.stringify(out, null, 2) + '\n');
  console.log(`Wrote ${path.relative(process.cwd(), baselineFile)} (${Object.keys(findings).length} keys)`);
}
fs.mkdirSync(path.join(outDir, 'scenes'), { recursive: true });
for (const r of all) {
  // every piece of each scene, for a closer look at a finding
  fs.writeFileSync(path.join(outDir, 'scenes', `${r.profile.name}-${r.scene}.json`), JSON.stringify(r.nodes) + '\n');
}
writeReport(outDir, { results: all, fresh, fixed, seconds: (Date.now() - started) / 1000 });
console.log(`Report: ${path.join(outDir, 'index.html')}`);
if (fixed.length > 0 && !filtered) {
  console.log(`${fixed.length} baseline finding(s) are gone; run with --update-baseline to lock that in.`);
}
if (fresh.length > 0 && !args.updateBaseline) {
  console.log(`\nUI gate: ${fresh.length} new finding(s):`);
  for (const f of fresh.slice(0, 60)) console.log(`  ${f.profile} ${f.scene} ${f.check}: ${f.message}`);
  if (fresh.length > 60) console.log(`  ... and ${fresh.length - 60} more in the report`);
  process.exit(1);
}
console.log('UI gate passed');

// One screen size in a child process: the same script with --profile and --emit, its scenes read back from a file.
// Resolves when the child is done, so the sizes can run at once.
async function runChild(profile, file = path.join(os.tmpdir(), `game-uigate-${process.pid}-${profile.name}.json`), keep = false) {
  const childArgs = [...process.execArgv, fileURLToPath(import.meta.url), '--profile', profile.name, '--emit', file];
  if (args.scene) childArgs.push('--scene', args.scene);
  if (args.shard) childArgs.push('--shard', args.shard);
  if (args.verbose) childArgs.push('--verbose');
  if (args.mem) childArgs.push('--mem');
  const status = await new Promise((resolve, reject) => {
    const child = spawn(process.execPath, childArgs, { stdio: 'inherit' });
    child.on('error', reject);
    child.on('exit', (code) => resolve(code));
  });
  if (status !== 0) throw new Error(`UI gate: the ${profile.name} run failed (exit ${status})`);
  if (keep) return null;
  const scenes = JSON.parse(fs.readFileSync(file, 'utf8'));
  fs.rmSync(file, { force: true });
  return scenes;
}

// '2/4' -> { k: 2, n: 4 }; nothing -> null.
function parseShard(text) {
  if (!text) return null;
  const m = /^(\d+)\/(\d+)$/.exec(text);
  const k = m && Number(m[1]);
  const n = m && Number(m[2]);
  if (!m || n < 1 || k < 1 || k > n) throw new Error(`--shard wants k/n with 1 <= k <= n, got ${text}`);
  return { k, n };
}

// The switches dev has on (issue 1465): every key in LiveFlags.KEYS but the ones dev-switch-hold.txt keeps off. Since
// issue 1436 the dev publish turns on each new switch by itself unless it is held, so this is dev's state.
function devSwitches() {
  const keys = switchKeys(gameRoot, 'UI gate --devstate');
  const held = new Set(
    fs
      .readFileSync(path.join(gameRoot, 'tools', 'opencloud', 'dev-switch-hold.txt'), 'utf8')
      .split('\n')
      .map((line) => line.replace(/#.*/, '').trim())
      .filter(Boolean),
  );
  if (keys.length < 50) throw new Error(`UI gate --devstate: only ${keys.length} switches read from LiveFlags.KEYS`);
  return keys.filter((key) => !held.has(key));
}

function parseArgs(argv) {
  const out = {};
  for (let i = 0; i < argv.length; i++) {
    const arg = argv[i];
    if (arg === '--out') out.out = argv[++i];
    else if (arg === '--profile') out.profile = argv[++i];
    else if (arg === '--devices') out.devices = true;
    else if (arg === '--tablets') out.tablets = true;
    else if (arg === '--devstate') out.devstate = true;
    else if (arg === '--scene') out.scene = argv[++i];
    else if (arg === '--flag') process.env.UIGATE_FLAG = argv[++i]; // live switches set true before the UI is built, comma separated (menuFamily)
    else if (arg === '--update-baseline') out.updateBaseline = true;
    else if (arg === '--verbose' || arg === '-v') out.verbose = true;
    else if (arg === '--mem') out.mem = true; // the Luau heap after each scene, on stderr
    else if (arg === '--emit') out.emit = argv[++i]; // internal: run one --profile and write its scenes as JSON
    else if (arg === '--shard') out.shard = argv[++i]; // k/n: only the k-th of n slices of the scenes
    else if (arg === '--save') out.save = argv[++i]; // with --shard: write each size's scenes to this folder
    else if (arg === '--gated') out.gated = true; // the usual sizes, the tablets and dev's switch state in one run
    else if (arg === '--sizes') out.sizes = argv[++i]; // gated sizes by name, comma separated: only these run
    else if (arg === '--list') out.list = true; // print the gated sizes' names and stop
    else if (arg === '--jobs') out.jobs = argv[++i]; // how many sizes run at once
    else if (arg === '--merge') out.merge = argv[++i]; // check the scenes every --save shard wrote to this folder
    else if (arg === '--help' || arg === '-h') {
      console.log('usage: node uigate.mjs [--out dir] [--devices] [--tablets] [--devstate] [--profile desktop|laptop|phone|phonecomfort|tablet|smallphone|console|a06|ipadmini|ipad43|ipadpro|tab1610|fire7|phonedev|smallphonedev|a06dev|ipadminidev|fire7dev|notchdev] [--scene Name] [--flag menuFamily] [--update-baseline] [--verbose]');
      process.exit(0);
    } else throw new Error(`unknown argument ${arg}`);
  }
  return out;
}
