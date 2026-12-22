#!/usr/bin/env node
// Scene check (issue 3944): is the camera of every build finish scene and Spa Level scene in the clear?
//
//   node scenecheck.mjs [--quick] [--verbose] [--detail] [--only id,id] [--screens phone,desktop,tablet]
//                       [--sides n] [--on key,key] [--off key,key] [--selftest]
//
// Boots the UI gate's fake Roblox with every switch dev has on (all but dev-switch-hold.txt; --on and --off change
// that), places the street and the player's spa with the server's own PlotService and StationService, stands every
// catalogue build where CatalogueService does, and runs scenecheck.luau. For every build the game offers, in a spa
// with only what the build needs and in a spa with everything built, from twelve camera sides on a phone, a desktop
// and a tablet screen, the game's own camera code (BuildScene.shotOf, BuildMoment.shotOf, BuildScene.levelShot) picks
// the shot, and the check judges it over every part a player sees: the camera buried in something, something near
// filling the screen, the build hidden behind something, the builder out of sight.
// Derek, 2026-12-22: "finishing builds still puts your camera in walls do a qa check for every build and level and
// make sure this is perfect".
// With no --screens the three screens run side by side, one process each (about 3 minutes on four cores; --quick
// tries six camera sides in place of twelve, as the pull request check does). --detail prints where each camera
// went (studs out, degrees up, degrees turned from the player's side); --verbose prints progress and every line.
// --selftest turns the clear view switches off and passes only when shots are then reported (proof it can fail);
// it runs three builds near walls on the phone screen unless --only or --screens say otherwise.
// Read only: it changes no file. Exit code 1 on any failure.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawn } from 'node:child_process';
import { Lua } from '@luau-rs/luau';
import { buildTree, jsonToLuau } from './rojo-tree.mjs';
import { switchKeys } from './switch-list.mjs';

const here = path.dirname(fileURLToPath(import.meta.url));
const gameRoot = path.resolve(here, '..', '..');
const args = process.argv.slice(2);
const verbose = args.includes('--verbose') || args.includes('--detail');
const selftest = args.includes('--selftest');
const valueOf = (name) => {
  const at = args.indexOf(name);
  return at >= 0 && args[at + 1] ? args[at + 1] : '';
};
const listArg = (name) => valueOf(name).split(',').map((s) => s.trim()).filter(Boolean);
const forcedOn = listArg('--on');
const forcedOff = listArg('--off');
const SELFTEST_OFF = ['sceneClear', 'sceneSure'];
if (selftest) forcedOff.push(...SELFTEST_OFF);
const ALL_SCREENS = ['phone', 'desktop', 'tablet'];
const onlyArg = valueOf('--only') || (selftest ? 'SpaSign1,WaitSeats2,Chandelier' : '');
const screensArg = valueOf('--screens') || (selftest ? 'phone' : '');
const sidesArg = valueOf('--sides') || (args.includes('--quick') ? '6' : '');

if (!screensArg) {
  // every screen, side by side: one process each (a run is one long call into Luau on one core)
  const began = Date.now();
  const results = await Promise.all(ALL_SCREENS.map((screen) => new Promise((resolve) => {
    const child = spawn(process.execPath, [fileURLToPath(import.meta.url), ...args, '--screens', screen], {
      stdio: ['ignore', 'pipe', 'pipe'],
    });
    let text = '';
    child.stdout.on('data', (d) => { text += d; });
    child.stderr.on('data', (d) => { text += d; });
    child.on('close', (code) => resolve({ screen, code, text }));
  })));
  let bad = 0;
  for (const r of results) {
    console.log(`== scene check, ${r.screen} screen`);
    process.stdout.write(r.text);
    if (r.code !== 0) bad += 1;
  }
  const took = ((Date.now() - began) / 1000).toFixed(1);
  if (bad > 0) {
    console.error(`Scene check failed on ${bad} of ${results.length} screens (${took} s)`);
    process.exit(1);
  }
  console.log(`Scene check passed on every screen (${took} s)`);
  process.exit(0);
}

const started = Date.now();
const tree = buildTree(path.join(gameRoot, 'default.project.json'));
const read = (f) => fs.readFileSync(path.join(here, f), 'utf8');
const held = new Set(
  fs.readFileSync(path.join(gameRoot, 'tools/opencloud/dev-switch-hold.txt'), 'utf8')
    .split('\n').map((l) => l.replace(/#.*/, '').trim()).filter(Boolean),
);
const switches = new Set(switchKeys(gameRoot, 'scenecheck').filter((k) => !held.has(k)));
for (const k of forcedOn) switches.add(k);
for (const k of forcedOff) switches.delete(k);

const lua = await Lua.create({ sandbox: false, libraries: 'all' });
lua.gcStop(); // run-tests.mjs: the wasm collector can fault on big states
lua.globals.set('print', lua.createFunction((...parts) => {
  if (verbose) console.log(parts.map(String).join(' '));
}));
const hostLoad = lua.createFunction((kind, key, env) => {
  const file = String(key);
  if (String(kind) === 'asset') return lua.load(jsonToLuau(fs.readFileSync(file, 'utf8')), { name: path.basename(file) });
  let source = fs.readFileSync(file, 'utf8');
  if (file.endsWith('.json')) source = jsonToLuau(source);
  return lua.load(source, { name: path.relative(gameRoot, file).split(path.sep).join('/'), environment: env });
});
const world = lua.load(read('world-shim.luau'), { name: 'world-shim' }).call(tree, hostLoad)[0];
const ui = lua.load(read('ui-shim.luau'), { name: 'ui-shim' }).call(world, { width: 844, height: 390, touch: true, inset: 58 })[0];
const env = world.rawGet('internals').rawGet('env');
const scenes = lua.load(read('uigate-scenes.luau'), { name: 'uigate-scenes', environment: env }).call(ui)[0];
const helpers = scenes.rawGet('helpers').call()[0];
for (const flag of switches) {
  lua.load(`local r = game:GetService("ReplicatedStorage") r:SetAttribute("LiveFlag_${flag}", true) r:SetAttribute("UIGatePin_${flag}", true)`, { environment: env }).call();
}
const run = (f, s) => ui.rawGet('run').call(f, s);
const tSetup = Date.now();
run(scenes.rawGet('setup'), 3);
run(scenes.rawGet('close'), 0.6);
lua.gcRestart();
if (verbose) console.log(`setup ${((Date.now() - tSetup) / 1000).toFixed(1)} s, boot ${((tSetup - started) / 1000).toFixed(1)} s`);
const check = lua.load(read('scenecheck.luau'), { name: 'scenecheck', environment: env });
// the run is one long call into Luau: `log` is how it says how far it is (shown with --verbose)
const log = lua.createFunction((line) => {
  if (verbose) console.log(`${((Date.now() - started) / 1000).toFixed(0)} s ${String(line)}`);
});
const opts = lua.load('local only, screens, sides, log, detail = ... return { only = only, screens = screens, sides = sides, log = log, detail = detail }', { environment: env })
  .call(onlyArg, screensArg, sidesArg, log, args.includes('--detail'))[0];
const wrapped = lua.load(
  'local f, a, b, c = ... return function() local ok, r = pcall(f, a, b, c) OUT = if ok then r else (OUT or "") .. "\\nCHECK ERROR " .. tostring(r) end',
  { environment: env },
).call(check, helpers, ui, opts)[0];
run(wrapped, 1);
const out = String(env.rawGet('OUT'));
const errs = String(ui.rawGet('takeErrors').call()[0] ?? '');
const seconds = ((Date.now() - started) / 1000).toFixed(1);

const lines = out.split('\n').filter(Boolean);
const fails = [];
let checks = 0;
for (const line of lines) {
  if (line.startsWith('CHECK ERROR')) fails.push(line);
  else if (line.startsWith('CHECK ')) checks += 1;
  else if (line.startsWith('FAIL ')) fails.push(line.slice(5));
  else if (verbose || line.startsWith('SUMMARY ')) console.log(line);
}
if (errs && verbose) console.error('ERRORS:', errs.replace(/\0/g, ' | ').slice(0, 3000));
if (selftest) {
  if (fails.length === 0 || fails.some((l) => l.startsWith('CHECK ERROR'))) {
    for (const l of fails) console.error(`found: ${l}`);
    console.error(`Scene check self test: with ${SELFTEST_OFF.join(' and ')} off no blocked shot was reported in ${checks} shots`);
    process.exit(1);
  }
  console.log(`Scene check self test passed: with ${SELFTEST_OFF.join(' and ')} off ${fails.length} of ${checks} shots were reported (${seconds} s)`);
  process.exit(0);
}
if (fails.length > 0 || checks === 0) {
  const shown = verbose ? fails : fails.slice(0, 40);
  for (const f of shown) console.error(`FAIL ${f}`);
  if (shown.length < fails.length) console.error(`... and ${fails.length - shown.length} more (--verbose lists all)`);
  console.error(`Scene check: ${fails.length} failed of ${checks} shots (${seconds} s)`);
  process.exit(1);
}
console.log(`Scene check passed: ${checks} shots, every build finish and Spa Level camera in the clear (${seconds} s)`);
