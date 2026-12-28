#!/usr/bin/env node
// Builder check (issue 4016): is one builder seen, and only one, while a build runs?
//
//   node buildercheck.mjs [--verbose] [--on key,key] [--off key,key] [--selftest]
//
// With buildInstant on nobody builds (issue 4733; finishcheck.mjs watches that), so this check turns it off: it keeps the
// builder right for as long as the switch can go back.
//
// Boots the UI gate's fake Roblox with every switch dev has on (all but dev-switch-hold.txt; --on and --off change
// that), places the street and the player's spa with the server's own PlotService and StationService (which draws
// the builder), starts the game's own Effects/BuilderRounds and Effects/BuilderPuff, and runs buildercheck.luau.
// That plays a build through the moments that showed a second builder (Derek, 2026-12-22: "only 1 build going but i
// have 2 builders 1 is just bugged in corner"): the spa drawn again mid-build with the builder's Model here before
// his parts, a finish scene holding his copy or playing one of its own, a scene that never gives it back, a build
// started while the player is far away, a second build ending, a copy nobody owns. After each it counts the builders
// a player can see, frame by frame. Fails when two are seen, or none while a build runs.
// Then the player gets the Second Builder pass (issue 4050, switch builderTwo): with two builds running a builder
// must stand at each, the finish scene must get the builder of its own build, and never more than two are seen;
// one build or no pass: one builder. With builderTwo off the pass shows one builder, as before.
// --selftest turns builderOne off and passes only when the second builder is then reported, and a two builder
// check with it (proof both parts can fail).
// Read only: it changes no file. Exit code 1 on any failure. About 2 minutes.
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
const SELFTEST_OFF = ['builderOne'];
if (selftest) forcedOff.push(...SELFTEST_OFF);

const started = Date.now();
const tree = buildTree(path.join(gameRoot, 'default.project.json'));
const read = (f) => fs.readFileSync(path.join(here, f), 'utf8');
const held = new Set(
  fs.readFileSync(path.join(gameRoot, 'tools/opencloud/dev-switch-hold.txt'), 'utf8')
    .split('\n').map((l) => l.replace(/#.*/, '').trim()).filter(Boolean),
);
const switches = new Set(switchKeys(gameRoot, 'buildercheck').filter((k) => !held.has(k)));
for (const k of forcedOn) switches.add(k);
if (!forcedOn.includes('buildInstant')) switches.delete('buildInstant');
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
const check = lua.load(read('buildercheck.luau'), { name: 'buildercheck', environment: env });
// the run is one long call into Luau: `log` is how it says how far it is (shown with --verbose)
const log = lua.createFunction((line) => {
  if (verbose) console.log(`${((Date.now() - started) / 1000).toFixed(0)} s ${String(line)}`);
});
const wrapped = lua.load(
  'local f, a, b, c = ... return function() local ok, r = pcall(f, a, b, c) OUT = if ok then r else (OUT or "") .. "\\nCHECK ERROR " .. tostring(r) end',
  { environment: env },
).call(check, helpers, ui, log)[0];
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
  if (/BuilderRounds|BuilderPuff/.test(errs)) fails.push(`CHECK ERROR the builder's code raised an error: ${shown.slice(0, 400)}`);
}
if (selftest) {
  const two = fails.filter((l) => l.includes('builders seen') && !l.startsWith('two:'));
  const pass = fails.filter((l) => l.startsWith('two:'));
  if (two.length === 0 || pass.length === 0 || fails.some((l) => l.startsWith('CHECK ERROR'))) {
    for (const l of fails) console.error(`found: ${l}`);
    console.error(`Builder check self test: with ${SELFTEST_OFF.join(' and ')} off ${two.length === 0 ? 'no second builder' : 'no two builder check'} was reported in ${checks} checks`);
    process.exit(1);
  }
  console.log(`Builder check self test passed: with ${SELFTEST_OFF.join(' and ')} off ${fails.length} of ${checks} checks were reported (${seconds} s)`);
  process.exit(0);
}
if (fails.length > 0 || checks === 0) {
  for (const f of fails) console.error(`FAIL ${f}`);
  console.error(`Builder check: ${fails.length} failed of ${checks} checks (${seconds} s)`);
  process.exit(1);
}
console.log(`Builder check passed: ${checks} checks, one builder seen at every build, two with the Second Builder pass (${seconds} s)`);
