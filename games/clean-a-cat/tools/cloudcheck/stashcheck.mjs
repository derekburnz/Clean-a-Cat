#!/usr/bin/env node
// Stash check (issues 4354, 4355, 4393): what does every client hold in ReplicatedStorage, and does it stay small?
//
//   node stashcheck.mjs [--verbose] [--on key,key] [--off key,key] [--hours n] [--selftest]
//
// Boots the UI gate's fake Roblox with the game's real models and every switch dev has on (all but
// dev-switch-hold.txt; --on and --off change that), runs the server's own AssetStashService, PlotService,
// StationService and TownMapService, and runs stashcheck.luau. That checks that the models only the server clones are out of Assets
// before anything else runs and that the street, the town and the spas still stand from them, that a cat comes back
// when it is needed, and that over --hours hours (1) of a full server's customers, rolled by the game's own CatRules,
// the cats held follow the last quarter hour and not the server's age, with no cat in play ever missing.
// --selftest turns stashMore and stashBack off and passes only when both are then reported.
// Read only: it changes no file. Exit code 1 on any failure. Under a minute.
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
const hours = Number(listArg('--hours')[0] ?? 1);
const SELFTEST_OFF = ['stashMore', 'stashBack'];
if (selftest) forcedOff.push(...SELFTEST_OFF);

const started = Date.now();
const tree = buildTree(path.join(gameRoot, 'default.project.json'));
const read = (f) => fs.readFileSync(path.join(here, f), 'utf8');
const held = new Set(
  fs.readFileSync(path.join(gameRoot, 'tools/opencloud/dev-switch-hold.txt'), 'utf8')
    .split('\n').map((l) => l.replace(/#.*/, '').trim()).filter(Boolean),
);
const switches = new Set(switchKeys(gameRoot, 'stashcheck').filter((k) => !held.has(k)));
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
for (const flag of switches) {
  lua.load(`local r = game:GetService("ReplicatedStorage") r:SetAttribute("LiveFlag_${flag}", true) r:SetAttribute("UIGatePin_${flag}", true)`, { environment: env }).call();
}
const run = (f, s) => ui.rawGet('run').call(f, s);
lua.gcRestart(); // scenecheck.mjs: with the collector off the wasm state runs out of memory
const check = lua.load(read('stashcheck.luau'), { name: 'stashcheck', environment: env });
// the run is one long call into Luau: `log` is how it says how far it is (shown with --verbose)
const log = lua.createFunction((line) => {
  if (verbose) console.log(`${((Date.now() - started) / 1000).toFixed(0)} s ${String(line)}`);
});
const wrapped = lua.load(
  'local f, a, b, c = ... return function() local ok, r = pcall(f, a, b, c) OUT = if ok then r else (OUT or "") .. "\\nCHECK ERROR " .. tostring(r) end',
  { environment: env },
).call(check, ui, log, hours)[0];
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
  const shown = errs.replace(/\0/g, ' | ').slice(0, 3000);
  if (verbose) console.error('ERRORS:', shown);
  if (/AssetStash/.test(errs)) fails.push(`CHECK ERROR the stash raised an error: ${shown.slice(0, 400)}`);
}
if (selftest) {
  const wanted = ['server', 'old'];
  const missed = wanted.filter((k) => !fails.some((l) => l.startsWith(`${k}:`)));
  if (missed.length > 0 || fails.some((l) => l.startsWith('CHECK ERROR'))) {
    for (const l of fails) console.error(`found: ${l}`);
    console.error(`Stash check self test: with ${SELFTEST_OFF.join(' and ')} off nothing was reported for: ${missed.join(', ')}`);
    process.exit(1);
  }
  console.log(`Stash check self test passed: with ${SELFTEST_OFF.join(' and ')} off ${fails.length} of ${checks} checks were reported (${seconds} s)`);
  process.exit(0);
}
for (const line of lines) if (line.startsWith('NOTE ') && !verbose) console.log(line);
if (fails.length > 0 || checks === 0) {
  for (const f of fails) console.error(`FAIL ${f}`);
  console.error(`Stash check: ${fails.length} failed of ${checks} checks (${seconds} s)`);
  process.exit(1);
}
console.log(`Stash check passed: ${checks} checks (${seconds} s)`);
