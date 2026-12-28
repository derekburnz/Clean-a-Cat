#!/usr/bin/env node
// Finish check (issue 4142): does the first build's finish show, from the server's BuildFinished to the last frame?
//
//   node finishcheck.mjs [--verbose] [--on key,key] [--off key,key] [--only id,id] [--selftest]
//
// Boots the UI gate's fake Roblox with every switch dev has on (all but dev-switch-hold.txt; --on and --off change
// that), places the street and the player's spa with the server's own PlotService and StationService, stands the
// player's own wash tub, starts the game's own Effects, BuildScene, BuilderRounds and BuilderPuff, and runs
// finishcheck.luau. That plays the Second Tub as the server does (it runs, waits for its tap, the tap) on a new save
// and a later one, with no camera to take, and cut short, and watches every frame: a camera scene, a builder who
// hammers, the tub dropping in, the landed pieces lit, dust, the pill, and the real tub, the camera and the scene
// folder as before afterwards (Derek, 2026-12-23: "the first build tub upgrade shows nothing dropping in or
// highlighting when landing and no builder hitting animation to finish").
// Then every other build the game offers is played the same way on a new save (issue 4159; --only id,id plays
// just those): a camera scene, a builder who hammers, pieces dropping in, light on landing, dust.
// Each build's pieces are measured too (issue 4177): the shortest way any piece came in from (0: it popped in on
// its spot), pieces that came in out of order along the build, and the copy against the server's own model.
// With buildInstant on (issue 4733) builds are finished as they are bought: no builder or building area may be seen,
// and three builds bought in a row play one after another (--only row plays just those). --off buildInstant plays the
// builds that take time.
// The Main Quest's final scene (issue 4761) is played there too: --only finale plays just that.
// --selftest turns finishShow, finishEvery, dropClean and ghostGone (and buildInstant) off and passes only when the new save's finish is then
// reported as showing nothing and the Wood Counter's as showing no light, popping in and a blue copy (proof the check can fail).
// Read only: it changes no file. Exit code 1 on any failure. A few minutes; about 1 with --only.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { Lua } from '@luau-rs/luau';
import { buildTree, jsonToLuau } from './rojo-tree.mjs';
import { switchKeys } from './switch-list.mjs';

const here = path.dirname(fileURLToPath(import.meta.url));
const gameRoot = path.resolve(here, '..', '..');
const args = process.argv.slice(2);
const verbose = args.includes('--verbose');
const selftest = args.includes('--selftest');
const listArg = (name) => {
  const at = args.indexOf(name);
  return at >= 0 && args[at + 1] ? args[at + 1].split(',').map((s) => s.trim()).filter(Boolean) : [];
};
const forcedOn = listArg('--on');
const forcedOff = listArg('--off');
// the self test plays one other build: enough to prove a finish with no light on landing is reported
const onlyArg = listArg('--only').join(',') || (selftest ? 'Counter1' : '');
// buildInstant off too: builds then run and wait, which is where the blue copy stood
const SELFTEST_OFF = ['finishShow', 'finishEvery', 'dropClean', 'ghostGone', 'buildInstant'];
if (selftest) forcedOff.push(...SELFTEST_OFF);

const started = Date.now();
const tree = buildTree(path.join(gameRoot, 'default.project.json'));
const read = (f) => fs.readFileSync(path.join(here, f), 'utf8');
const held = new Set(
  fs.readFileSync(path.join(gameRoot, 'tools/opencloud/dev-switch-hold.txt'), 'utf8')
    .split('\n').map((l) => l.replace(/#.*/, '').trim()).filter(Boolean),
);
const switches = new Set(switchKeys(gameRoot, 'finishcheck').filter((k) => !held.has(k)));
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
lua.gcRestart(); // scenecheck.mjs: with the collector off the wasm state runs out of memory
if (verbose) console.log(`setup ${((Date.now() - tSetup) / 1000).toFixed(1)} s, boot ${((tSetup - started) / 1000).toFixed(1)} s`);
const check = lua.load(read('finishcheck.luau'), { name: 'finishcheck', environment: env });
// the run is one long call into Luau: `log` is how it says how far it is (shown with --verbose)
const log = lua.createFunction((line) => {
  if (verbose) console.log(`${((Date.now() - started) / 1000).toFixed(0)} s ${String(line)}`);
});
const wrapped = lua.load(
  'local f, a, b, c, d = ... return function() local ok, r = pcall(f, a, b, c, d) OUT = if ok then r else (OUT or "") .. "\\nCHECK ERROR " .. tostring(r) end',
  { environment: env },
).call(check, helpers, ui, log, onlyArg)[0];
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
  else if (verbose) console.log(line);
}
if (errs) {
  // an error thrown inside the game's own code while the check ran: the check did not see what it thinks it saw
  const shown = errs.replace(/\0/g, ' | ').slice(0, 3000);
  if (verbose) console.error('ERRORS:', shown);
  if (/BuildScene|BuildMoment|BuilderRounds|BuilderPuff|GainPop|QuestFinale|MainQuestPayController|Effects\/init/.test(errs)) fails.push(`CHECK ERROR the finish scene's code raised an error: ${shown.slice(0, 400)}`);
}
if (selftest) {
  const nothing = fails.filter((l) => l.startsWith('first:scene') || l.startsWith('first:drop'));
  const other = fails.filter((l) => l.startsWith('Counter1:finish') && l.includes('no light on landing') && l.includes('popping in') && l.includes('blue copy'));
  if (nothing.length < 2 || other.length === 0 || fails.some((l) => l.startsWith('CHECK ERROR'))) {
    for (const l of fails) console.error(`found: ${l}`);
    console.error(`Finish check self test: with ${SELFTEST_OFF.join(' and ')} off the new save's finish was not reported as showing nothing, or the Wood Counter's as showing no light and popping in on its spot (${checks} checks)`);
    process.exit(1);
  }
  console.log(`Finish check self test passed: with ${SELFTEST_OFF.join(' and ')} off ${fails.length} of ${checks} checks were reported (${seconds} s)`);
  process.exit(0);
}
if (fails.length > 0 || checks === 0) {
  for (const f of fails) console.error(`FAIL ${f}`);
  console.error(`Finish check: ${fails.length} failed of ${checks} checks (${seconds} s)`);
  process.exit(1);
}
if (onlyArg === 'finale') {
  console.log(`Finish check passed: ${checks} checks of the final scene (${seconds} s)`);
  process.exit(0);
}
console.log(`Finish check passed: ${checks} checks, every build's finish shows its scene, ${switches.has('buildInstant') ? 'no builder' : 'builder'}, drop and light (${seconds} s)`);
