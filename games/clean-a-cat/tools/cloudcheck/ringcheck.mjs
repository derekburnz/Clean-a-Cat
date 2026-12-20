#!/usr/bin/env node
// Ring check (issue 3593): walk onto and off every town station ring and see its window open and close.
//
//   node ringcheck.mjs [--verbose] [--on key,key] [--off key,key] [--selftest]
//
// Boots the UI gate's fake Roblox with every switch dev has on (all but dev-switch-hold.txt; --on and --off change
// that), places the town square with the server's own TownMapService (so the stations are the ones the code stands,
// at the spots the code picks), starts the real WalkUpController with the controllers its stations open, and runs
// ringcheck.luau. That walks a character onto every ring WalkUpController draws and off it again, in two player
// states (before and after the free pet gift is claimed), with a cat waiting at the door as in a running spa, and
// presses every hand prompt a station still shows and walks away. Fails when a ring opens no window, or a window
// stays open after walking off. The UI gate and the navigation crawler never start WalkUpController, so this is the
// only cloud check that sees a dead ring (vault page library/vault/recurring/station-ring-broken.md).
// Known findings with an open issue are in ringcheck-known.txt: listed there they warn and do not fail.
// --selftest turns ringDoorCat off (the rule that held every ring shut on live, issue 3309) and passes only when every
// ring is then reported. Read only: it changes no file. Exit code 1 on any failure.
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
if (selftest) forcedOff.push('ringDoorCat');

const started = Date.now();
const tree = buildTree(path.join(gameRoot, 'default.project.json'));
const read = (f) => fs.readFileSync(path.join(here, f), 'utf8');
const held = new Set(
  fs.readFileSync(path.join(gameRoot, 'tools/opencloud/dev-switch-hold.txt'), 'utf8')
    .split('\n').map((l) => l.replace(/#.*/, '').trim()).filter(Boolean),
);
const switches = new Set(switchKeys(gameRoot, 'ringcheck').filter((k) => !held.has(k)));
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
const check = lua.load(read('ringcheck.luau'), { name: 'ringcheck', environment: env });
const wrapped = lua.load(
  'local f, a, b = ... return function() local ok, r = pcall(f, a, b) OUT = if ok then r else (OUT or "") .. "\\nCHECK ERROR " .. tostring(r) end',
  { environment: env },
).call(check, helpers, ui)[0];
run(wrapped, 1);
const out = String(env.rawGet('OUT'));
const errs = String(ui.rawGet('takeErrors').call()[0] ?? '');
const seconds = ((Date.now() - started) / 1000).toFixed(1);

const lines = out.split('\n').filter(Boolean);
const known = fs.existsSync(path.join(here, 'ringcheck-known.txt'))
  ? read('ringcheck-known.txt').split('\n').map((l) => l.trim()).filter((l) => l && !l.startsWith('#'))
    .map((l) => { const [key, ...why] = l.split(/\s+/); return { key, why: why.join(' ') }; })
  : [];
const fails = [];
const warns = [];
let checks = 0;
for (const line of lines) {
  if (verbose && !line.startsWith('FAIL ')) console.log(line);
  if (line.startsWith('CHECK ')) checks += 1;
  if (line.startsWith('CHECK ERROR')) fails.push(line);
  if (!line.startsWith('FAIL ')) continue;
  const body = line.slice(5);
  const key = body.split(' ')[0];
  const hit = known.find((k) => k.key === key);
  if (hit && !selftest) warns.push(`${body}   (known: ${hit.why})`);
  else fails.push(body);
}
if (errs && verbose) console.error('ERRORS:', errs.replace(/\0/g, ' | ').slice(0, 3000));
if (selftest) {
  const rings = lines.filter((l) => l.startsWith('RING ')).length;
  const dead = fails.filter((l) => l.includes(':open')).length;
  if (rings === 0 || dead < rings) {
    for (const l of fails) console.error(`found: ${l}`);
    console.error(`Ring check self test: with ringDoorCat off ${dead} of ${rings} ring visits were reported`);
    process.exit(1);
  }
  console.log(`Ring check self test passed: with ringDoorCat off all ${rings} ring visits were reported (${seconds} s)`);
  process.exit(0);
}
for (const w of warns) console.log(`KNOWN ${w}`);
const failedKeys = new Set(lines.filter((l) => l.startsWith('FAIL ')).map((l) => l.slice(5).split(' ')[0]));
for (const k of known) {
  if (!failedKeys.has(k.key)) console.log(`NOTE ringcheck-known.txt: ${k.key} passes now; remove its line (${k.why})`);
}
if (fails.length > 0 || checks === 0) {
  for (const f of fails) console.error(`FAIL ${f}`);
  console.error(`Ring check: ${fails.length} failed of ${checks} checks (${seconds} s)`);
  process.exit(1);
}
console.log(`Ring check passed: ${checks} checks, every station ring opens and closes its window (${seconds} s)`);
