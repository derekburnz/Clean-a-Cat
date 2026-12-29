#!/usr/bin/env node
// UI gate: a cloud check that fails tiny buttons,
// small text and off-screen windows.
//
//   node uigate.mjs [--out dir] [--devices] [--tablets] [--devstate] [--profile phone] [--scene Example] [--update-baseline] [--verbose]
//   node uigate.mjs --shard 2/4 --save dir     (build one quarter of the scenes, write them to dir, check nothing)
//   node uigate.mjs --merge dir                (read every shard back in order and check them together)
//       Not used by CI, and not the same as a full run: a shard starts its slice of the scene list in a fresh
//       state, and some scenes come out differently without the scenes before them. Measured 2026-12-06 with two
//       shards: 681 of 3,348 scene files differed from the full run's. CI uses
//       --sizes and --parts instead (check.yml), which check what they build.
//   Every size is always built in parts (issues 3311, 3865), here and on GitHub alike: see partsOf below.
//   node uigate.mjs --sizes phonedev --parts 1-4   (CI: only these parts of the size, side by side, checked in full;
//                                               --parts 6 is one part, --shard 6/8 the same)
//   node uigate.mjs --names --plan             (size, part and scene, one a line: what every part of every gated size
//                                               builds; tools/check-sizes-test.sh adds up check.yml's machines with it)
//   node uigate.mjs --gated [--jobs 4]         (prepush.sh: the three sets a pull request is gated on, in one run)
//   node uigate.mjs --sizes phone,fire7        (CI: these gated sizes only, each checked in full; check.yml gives every
//                                               gated size to one machine, and tools/check-sizes-test.sh proves it)
//   node uigate.mjs --gated --list             (the names of the gated sizes, one a line)
//   node uigate.mjs --names                    (every scene name and the file that adds it, one a line; issue 3702)
//   A --scene name that is no scene fails (issue 3702): a misspelt list used to run nothing at every size and pass.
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
//   error    a script error or warning while the scene built, or a scene that still waits when the gate looks
//   tiles    two HUD tiles, both in the left column or the bottom right corner, whose drawn edges (outline, key cap,
//            dot, glow) come closer than their outline; any other pair is 'tilesnear', a warning
// Warnings only (in the report, never a fail): 'wordsonly' (issue 4242), a button that shows words and no picture
// inside it or beside it on its card (every action has a picture; uigate-wordsonly-test.mjs); pressables that overlap, and on the phone anything pressable under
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
if (args.shortClose && !args.scene) throw new Error('--short-close goes with --scene');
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
async function runProfile(profile, shard = parseShard(args.shard)) {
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
    if (args.shortClose) shortClose(lua, ui, entry, env);
    else longFrames(lua, ui, entry, env, file);
    const before = scenes.rawGet('names').toArray().length;
    scenes.rawGet('add').call(file, entry);
    for (const name of scenes.rawGet('names').toArray().slice(before)) fileOf.set(String(name), file);
  }
  if (args.names && args.plan) {
    const all = scenes.rawGet('names').toArray().map(String);
    const lines = [];
    for (const size of GATED_PROFILES) {
      for (let k = 1; k <= partsOf(size); k++) {
        for (const name of partNames(all, fileOf, size, { k, n: partsOf(size) })) lines.push(`${size.name}\t${k}\t${name}`);
      }
    }
    await printAndExit(lines);
  }
  if (args.names) {
    // (issue 3702) every scene name in run order with the file that adds it, for uigate-pick.mjs; nothing is built.
    await printAndExit(scenes.rawGet('names').toArray().map(String).map((name) => `${name}\t${fileOf.get(name) ?? 'uigate-scenes.luau'}`));
  }
  // (issue 2855) Every switch as it stands before a scene file's first scene, put back after its last one, so a
  // file that turns a switch on and leaves it on can no longer change the scene files after it. Scenes in one file
  // still share their switches, in order, as the file wrote them. Since issue 3822 uigate-scenes.luau's own list is
  // put back the same way before the first scene file.
  const saveSwitches = lua.load(SAVE_SWITCHES, { name: 'uigate-save-switches', environment: env }).call()[0];
  // (issue 4946) What only the server makes in the game goes with the file that stood in for it: see SAVE_SERVER.
  const saveServer = lua.load(SAVE_SERVER, { name: 'uigate-save-server', environment: env }).call()[0];
  const fn = (name) => ui.rawGet(name);
  const run = (f, settle) => String(fn('run').call(f, settle)[0]);
  // (issue 5128) a wait that never ends passed as green, with every check after it unrun: it is an error of the scene
  const stuck = (at) =>
    at === '' ? [] : [{ kind: 'error', text: `never finished: it still waits, so nothing after this line ran\n${at}` }];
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
  // (issue 4517) textFloorTrue at every size: without it a phone's small words draw larger than their screens have room
  // for, which is what the switch is there to end
  const flags = [process.env.UIGATE_FLAG || '', 'textFloorTrue', ...(profile.flags || [])].join(',');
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
  // (issue 3649) the switches are read before the UI starts, as on a device: the server reads them first and the
  // client finds them replicated on join. Without it LiveFlags.waitForRead held UI/Preload's join batch for its 8 s
  // wait, past the window watch's join snapshot, and every icon read as cold
  lua.load('game:GetService("ReplicatedStorage"):SetAttribute("LiveFlagsRead", true)', { name: 'uigate-read', environment: env }).call();
  const setupStuck = stuck(run(scenes.rawGet('setup'), 3));
  run(scenes.rawGet('close'), 0.6); // a window the login opens by itself (a Daily Treat that is due)
  const hudJitter = watch();
  const hud = { scene: 'HUD', nodes: snapshot(), errors: [...setupStuck, ...takeErrors()], jitter: hudJitter };
  // --shard k/n: a contiguous slice of the sorted scene list, in its own fresh state after the same setup. Only the
  // first shard keeps the HUD scene, so the merged run reads exactly like one full run. A later shard hands its HUD
  // over marked `carry`: the check reads it to know what the HUD already showed (a finding is listed once, in the
  // first scene that shows it) and lists nothing for it.
  results.push(!shard || shard.k === 1 ? hud : { ...hud, carry: true });
  let names = scenes.rawGet('names').toArray().map(String);
  if (args.scene) {
    const known = new Set(names);
    const missing = args.scene.split(',').filter((name) => !known.has(name));
    if (missing.length > 0) throw new Error(`UI gate --scene: no scene named ${missing.join(', ')} (node uigate.mjs --names lists them)`);
  }
  if (shard) names = partNames(names, fileOf, profile, shard);
  const lastPicked = args.scene ? names.filter((name) => args.scene.split(',').includes(name)).at(-1) : null;
  let fileOpen = null;
  let restore = null;
  let clear = null;
  const leaveFile = () => {
    if (restore) run(restore, 0);
    if (clear) run(clear, 0);
    restore = null;
    clear = null;
    fileOpen = null;
  };
  for (const name of names) {
    if (args.scene && !args.scene.split(',').includes(name)) continue; // one scene, or several in list order: A,B,C
    // (issue 3822) the scenes of uigate-scenes.luau count as one file: they share their switches in order, as the
    // file wrote them (about 50 of them leave one on for the scenes after), and the scene files after them start
    // from the switches as setup left them
    const file = fileOf.get(name) ?? 'uigate-scenes.luau';
    if (file !== fileOpen) {
      leaveFile();
      restore = saveSwitches.call()[0];
      clear = saveServer.call()[0];
      fileOpen = file;
    }
    // a Lua closure, not a host function: a pcall under a JS callback fails in luau-rs ("invalid async callback
    // continuation"), and UI code may guard its first draw with one
    const open = lua.load('local open, name = ... return function() return open(name) end').call(scenes.rawGet('open'), name)[0];
    // (issue 3594) each window the scene shows, counted on its first frame and half a second on (ui-shim windowWatch)
    fn('windowWatch').call(true);
    const sceneStuck = stuck(run(open, 1.5));
    const loads = readLoads(String(fn('windowWatch').call(false)[0]));
    const jitter = watch();
    const touchControls = fn('touchControls').call()[0] !== false;
    results.push({ scene: name, nodes: snapshot(), errors: [...sceneStuck, ...takeErrors()], jitter, touchControls, loads });
    if (args.shortClose && name === lastPicked) break; // nothing is drawn after it, so nothing needs putting back
    ui.rawSet('closingFile', file); // longFrames: this file's own close keeps its short frames
    run(scenes.rawGet('close'), 0.6);
    takeErrors();
    collect(lua, name);
  }
  leaveFile();
  return results;
}

// (issue 4337) Every scene file's close step runs after every scene of the gate, and four of them wait for the clock:
// HudStaged and JoinFast 12 s each, WashTidy 4 s, TabFill 1.5 s. In frames of 1/20 s that was 590 full layout passes
// after each scene, about four fifths of a scene's time. After a scene of another file those waits now run in frames
// of a second, as a scene that waits out a long gap does (UIShim.advance's `frame`). The same time passes: every due
// thread still runs at its own moment, notes still leave and tweens still end; only the frames nobody looks at are
// gone. After a scene of its own file a close keeps the short frames.
function longFrames(lua, ui, entry, env, file) {
  lua
    .load(
      `local ui, entry, file = ...
if entry.close == nil then return end
local close = entry.close
entry.close = function()
	if ui.closingFile == file then
		close()
		return
	end
	local advance = ui.advance
	ui.advance = function(seconds, frame) advance(seconds, frame or 1) end
	local ok, err = pcall(close)
	ui.advance = advance
	if not ok then error(err, 0) end
end`,
      { name: 'uigate-long-frames', environment: env },
    )
    .call(ui, entry, file);
}

// (issue 4271) --short-close, only with --scene (uigate-pick.mjs): every scene file's close step runs after every scene,
// and four of them wait for the clock (HudStaged and JoinFast 12 s each, WashTidy 4 s, TabFill 1.5 s: 590 frames of
// layout after each scene, four fifths of a scene's time). A close still runs whole when one of its own file's scenes
// is in this run. The other files' closes run too, since scenes lean on each other's resets, but their waits pass no
// time: there is nothing of theirs on screen to wait for. (Leaving them out, even between two scenes of one file, moved
// windows: tried 2026-12-24.) The whole gate never uses it.
function shortClose(lua, ui, entry, env) {
  lua
    .load(
      `local ui, entry, picked = ...
if entry.close == nil then return end
for _, scene in entry.scenes do
	if string.find(picked, "," .. scene[1] .. ",", 1, true) then return end
end
local close = entry.close
entry.close = function()
	local advance = ui.advance
	ui.advance = function() end
	local ok, err = pcall(close)
	ui.advance = advance
	if not ok then error(err, 0) end
end`,
      { name: 'uigate-short-close', environment: env },
    )
    .call(ui, entry, `,${args.scene},`);
}

// (issue 4271) A list another script reads through a pipe, written whole before the exit: after console.log, process.exit
// cut it at a random place (201 to 986 of 1,259 scenes), so uigate-pick.mjs never saw the later scene files.
async function printAndExit(lines) {
  await new Promise((resolve) => process.stdout.write(`${lines.join('\n')}\n`, resolve));
  process.exit(0);
}

// The scenes of part k of n: a contiguous slice, so the parts in order are the whole list, each scene once.
// A cut never falls inside a scene file: its scenes share their switches, in order (issue 2855). uigate-scenes.luau's
// own list counts as one file too, since about 50 of its scenes leave a switch on for the ones after (issue 3822),
// except in dev's switch state, where every switch is pinned on from the start and nothing is left on.
function partNames(names, fileOf, profile, { k, n }) {
  const fileAt = (i) => fileOf.get(names[i]) ?? (profile.devState ? null : 'uigate-scenes.luau');
  const cut = (part) => {
    let at = Math.min(names.length, Math.ceil(names.length / n) * part);
    while (at > 0 && at < names.length && fileAt(at) !== null && fileAt(at) === fileAt(at - 1)) at += 1;
    return at;
  };
  return names.slice(cut(k - 1), cut(k));
}

// ui-shim windowWatch's lines: window TAB seconds TAB first pieces, pictures, words TAB later pieces, pictures, words
// TAB touched (the scene's own code changed it in between) TAB cold (distinct picture ids on the first frame that
// were not preloaded before the window opened)
function readLoads(raw) {
  return raw
    .split('\n')
    .filter(Boolean)
    .map((line) => {
      const [window, dt, p0, i0, w0, p1, i1, w1, touched, cold] = line.split('\t');
      return {
        window,
        dt: Number(dt),
        first: { pieces: Number(p0), pictures: Number(i0), words: Number(w0), cold: Number(cold) },
        later: { pieces: Number(p1), pictures: Number(i1), words: Number(w1) },
        touched: touched === '1',
      };
    });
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

// (issue 4946) The remotes folder, the plots folder and other players are the server's: the gate has none, and a scene
// file that needs one makes it. Left behind, it changed the files after it: controllers that had stood still for want of
// a remote woke up in another file's scene, a doorway was looked for in an empty plots folder. It happened with FirstEpic,
// SupporterAmounts and SpectateTime within two days, each red only in the full set, an hour in. So whatever of these was
// not there before a file is taken away after it. The local player stays.
const SAVE_SERVER = `
local storage, players = game:GetService("ReplicatedStorage"), game:GetService("Players")
local function made()
	local list = {}
	for _, child in storage:GetChildren() do
		if child.Name == "Remotes" then
			table.insert(list, child)
			for _, remote in child:GetChildren() do
				table.insert(list, remote)
			end
		end
	end
	for _, child in workspace:GetChildren() do
		if child.Name == "SpaPlots" then
			table.insert(list, child)
		end
	end
	for _, child in players:GetChildren() do
		if child:IsA("Player") and child ~= players.LocalPlayer then
			table.insert(list, child)
		end
	end
	return list
end
return function()
	local before = {}
	for _, item in made() do
		before[item] = true
	end
	return function()
		for _, item in made() do
			if not before[item] then
				item:Destroy()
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
// Every size is built in contiguous parts of the scene list, each in a process and fresh state of its own, side by
// side on the machine's cores, and the parts' scenes are read back in order. This is how a size is always built, on
// GitHub and on a PC, whole or some parts at a time (--parts, each part checked against its own scenes' baseline
// keys), so every way of running it gives the same scenes and the same findings. A run of chosen scenes (--scene) is
// one state.
// - Dev's switch state (issue 3311) takes four to five times as long as the others: two thirds of it is the close
//   step after each scene, the real UI putting about 300 things back with every switch on. Eight parts since issue
//   3865, four to a machine: in four parts on one machine it took 50 to 90 minutes.
// - The others (issue 3865) in two: one process took 32 to 85 minutes on GitHub and left most of the machine idle.
//   Two, not more, because uigate-scenes.luau's list (461 of 1,028 scenes) cannot be cut (partNames).
const DEV_PARTS = 8;
const SIZE_PARTS = 2;
// - A size may name its own number (phonecomfort, issue 4512: four, as its later half alone took two hours).
const partsOf = (profile) => (args.scene ? 1 : (profile.parts ?? (profile.devState ? DEV_PARTS : SIZE_PARTS)));
if (args.list) {
  await printAndExit(GATED_PROFILES.map((profile) => profile.name));
}
if (args.names) await runProfile(PROFILES[0]); // prints the scene names and exits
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
// (issue 5244) a misspelt --profile built nothing and passed
if (wanted.length === 0) throw new Error(`UI gate --profile: no size named ${args.profile}`);
if (sizeNames && args.shard && !args.save) {
  const shard = parseShard(args.shard);
  const odd = wanted.filter((profile) => partsOf(profile) !== shard.n);
  if (odd.length > 0) {
    throw new Error(`--sizes with --shard k/${shard.n}: ${odd.map((p) => `${p.name} is built in ${partsOf(p)}`).join(', ')}`);
  }
}
const partRange = parseParts(args.parts);
if (partRange) {
  if (!sizeNames || args.shard || args.scene) throw new Error('--parts goes with --sizes, and not with --shard or --scene');
  const short = wanted.filter((profile) => partsOf(profile) < partRange.to);
  if (short.length > 0) {
    throw new Error(`--parts ${args.parts}: ${short.map((p) => `${p.name} is built in ${partsOf(p)}`).join(', ')}`);
  }
}
if ((args.shard || partRange) && args.updateBaseline) throw new Error('--update-baseline needs every part of a size (no --shard or --parts)');
// what to build: every size, and for a size built in parts each part
const tasks = wanted.flatMap((profile) => {
  if (args.shard || args.merge || partsOf(profile) === 1) return [{ profile, shard: args.shard || null }];
  const parts = Array.from({ length: partsOf(profile) }, (_, i) => i + 1);
  return parts
    .filter((k) => !partRange || (k >= partRange.from && k <= partRange.to))
    .map((k) => ({ profile, shard: `${k}/${partsOf(profile)}` }));
});
// The sizes run side by side, one child process each (CI has 4 cores; run in turn they took about 25 minutes of the
// job's 31, 2026-11-06). Their scenes are read back in order below, so the report and the baseline check are the same.
const childScenes = new Map();
if (args.save && !args.emit) {
  // CI shard: every size side by side over this shard's scenes, saved for the --merge job; nothing is checked here.
  const shard = parseShard(args.shard);
  if (!shard) throw new Error('--save needs --shard k/n');
  fs.mkdirSync(args.save, { recursive: true });
  await Promise.all(
    wanted.map((profile) => runChild(profile, args.shard, path.join(args.save, `${profile.name}-${shard.k}-of-${shard.n}.json`), true)),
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
} else if (!args.emit && tasks.length > 1) {
  // every size at once, or --jobs N at a time (--gated, or a size built in parts: one per core, more would only
  // fight for them)
  const perCore = args.gated || tasks.length > wanted.length;
  const jobs = Math.max(1, Number(args.jobs) || (perCore ? os.availableParallelism() : tasks.length));
  // the sizes in dev's switch state take the longest, and their later parts longer than their first, so they start
  // first, last part first
  const queue = tasks
    .map((task, i) => ({ ...task, i }))
    .sort((a, b) => Number(Boolean(b.profile.devState)) - Number(Boolean(a.profile.devState)) || (a.profile.devState ? b.i - a.i : a.i - b.i));
  const built = new Map();
  await Promise.all(
    Array.from({ length: Math.min(jobs, queue.length) }, async () => {
      for (let task = queue.shift(); task; task = queue.shift()) {
        built.set(task.i, await runChild(task.profile, task.shard));
      }
    }),
  );
  // a size's parts back in order: together they are its scenes
  tasks.forEach((task, i) => childScenes.set(task.profile.name, [...(childScenes.get(task.profile.name) || []), ...built.get(i)]));
  console.log(`${wanted.length} sizes (${tasks.length} runs) ran ${Math.min(jobs, tasks.length)} at a time in ${((Date.now() - started) / 1000).toFixed(1)} s`);
}
for (const profile of wanted) {
  const t0 = Date.now();
  const scenes =
    !args.merge && (args.emit || tasks.length === 1) ? await runProfile(profile, parseShard(tasks[0].shard)) : childScenes.get(profile.name);
  if (args.emit) {
    fs.writeFileSync(args.emit, JSON.stringify(scenes));
    process.exit(0);
  }
  // The HUD stays on screen behind every window: a finding is listed once, in the first scene that shows it.
  // A part's own HUD (`carry`, the second part on) starts the list again from what that HUD shows, and is not a
  // scene itself: the part reads the same checked alone and after the parts before it.
  let seen = new Set();
  for (const scene of scenes) {
    if (scene.carry) seen = new Set();
    const findings = checkScene(profile, scene).filter((f) => {
      if (f.check === 'error' || f.check === 'warning') return true;
      // (issue 3856) allowed scene by scene, so each scene's band is listed: hidden behind the first, one allow line
      // only showed the next scene, a full check at a time
      if (f.check === 'emptyspace' || f.check === 'sidespace') return true;
      const key = `${f.check}|${f.path}|${f.message}`;
      if (seen.has(key) && scene.scene !== 'HUD') return false;
      seen.add(key);
      return true;
    });
    if (scene.carry) continue;
    all.push({ profile, scene: scene.scene, nodes: scene.nodes, errors: scene.errors, findings, touchControls: scene.touchControls });
  }
  const shown = scenes.filter((s) => !s.carry);
  const nodes = shown.reduce((n, s) => n + s.nodes.length, 0);
  console.log(
    `${profile.name} ${profile.width} x ${profile.height}: ${shown.length} scenes, ${nodes} pieces, ${((Date.now() - t0) / 1000).toFixed(1)} s`,
  );
}

const baseline = fs.existsSync(baselineFile) ? JSON.parse(fs.readFileSync(baselineFile, 'utf8')) : { findings: {} };
const filtered = Boolean(args.profile || args.scene);
// some parts of a size (--parts, --shard) are strict about the scenes they ran, like a whole run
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
// (issue 3594) the window checks' findings, allowed or not, in the log too: CI's report artifacts are not readable
// from every machine, and the list of today's offenders is what the allow list is kept from
const windowFindings = all.flatMap((r) => r.findings.filter((f) => f.check === 'loadsin' || f.check === 'emptyspace' || f.check === 'sidespace'));
if (windowFindings.length > 0) {
  console.log(`\nWindow checks (loadsin, emptyspace, sidespace): ${windowFindings.length} finding(s)`);
  for (const f of windowFindings) console.log(`  ${f.gated ? 'FAIL' : 'note'} ${f.profile} ${f.scene} ${f.check} ${f.path}: ${f.message}`);
}
// (issue 4242) how many buttons show words and no picture, so a run's log says it without the report
const wordsOnlyOf = (allowed) => new Set(all.flatMap((r) => r.findings.filter((f) => f.check === 'wordsonly' && Boolean(f.allowed) === allowed).map((f) => `${f.path}|${f.message}`)));
const wordsOnly = wordsOnlyOf(false);
const wordsAllowed = wordsOnlyOf(true);
if (wordsOnly.size + wordsAllowed.size > 0) console.log(`\nwordsonly (a warning, issue 4242): ${wordsOnly.size} button(s) show words and no picture, and ${wordsAllowed.size} more are allowed with a reason (uigate-wordsonly-allow.txt, issue 4263); they are listed in the report.`);
if (fresh.length > 0 && !args.updateBaseline) {
  console.log(`\nUI gate: ${fresh.length} new finding(s):`);
  for (const f of fresh.slice(0, 60)) console.log(`  ${f.profile} ${f.scene} ${f.check}: ${f.message}`);
  if (fresh.length > 60) console.log(`  ... and ${fresh.length - 60} more in the report`);
  process.exit(1);
}
console.log('UI gate passed');

// One screen size in a child process: the same script with --profile and --emit, its scenes read back from a file.
// Resolves when the child is done, so the sizes can run at once.
async function runChild(
  profile,
  shard = null,
  file = path.join(os.tmpdir(), `game-uigate-${process.pid}-${profile.name}${shard ? `-${shard.replace('/', '-of-')}` : ''}.json`),
  keep = false,
) {
  const childArgs = [...process.execArgv, fileURLToPath(import.meta.url), '--profile', profile.name, '--emit', file];
  if (args.scene) childArgs.push('--scene', args.scene);
  if (args.shortClose) childArgs.push('--short-close');
  if (shard) childArgs.push('--shard', shard);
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

// '3-5' -> { from: 3, to: 5 }; '3' -> { from: 3, to: 3 }; nothing -> null.
function parseParts(text) {
  if (text === undefined) return null;
  const m = /^(\d+)(?:-(\d+))?$/.exec(text);
  const from = m ? Number(m[1]) : 0;
  const to = m ? Number(m[2] ?? m[1]) : 0;
  if (from < 1 || to < from) throw new Error(`--parts wants k or k-m, got ${text}`);
  return { from, to };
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
    else if (arg === '--short-close') out.shortClose = true; // with --scene: no waiting in the closes of files it draws nothing of
    else if (arg === '--parts') out.parts = argv[++i] ?? ''; // with --sizes: only these parts of each size, k or k-m
    else if (arg === '--plan') out.plan = true; // with --names: every part of every gated size and its scenes
    else if (arg === '--save') out.save = argv[++i]; // with --shard: write each size's scenes to this folder
    else if (arg === '--gated') out.gated = true; // the usual sizes, the tablets and dev's switch state in one run
    else if (arg === '--sizes') out.sizes = argv[++i]; // gated sizes by name, comma separated: only these run
    else if (arg === '--list') out.list = true; // print the gated sizes' names and stop
    else if (arg === '--names') out.names = true; // print every scene name and the file that adds it, and stop
    else if (arg === '--jobs') out.jobs = argv[++i]; // how many sizes run at once
    else if (arg === '--merge') out.merge = argv[++i]; // check the scenes every --save shard wrote to this folder
    else if (arg === '--help' || arg === '-h') {
      console.log('usage: node uigate.mjs [--out dir] [--devices] [--tablets] [--devstate] [--profile desktop|laptop|phone|phonecomfort|tablet|smallphone|console|a06|ipadmini|ipad43|ipadpro|tab1610|fire7|phonedev|smallphonedev|a06dev|ipadminidev|fire7dev|notchdev|laptopdev|a06bigdev] [--scene Name] [--flag menuFamily] [--update-baseline] [--verbose]');
      process.exit(0);
    } else throw new Error(`unknown argument ${arg}`);
  }
  return out;
}
