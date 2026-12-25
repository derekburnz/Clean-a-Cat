#!/usr/bin/env node
// Seat check: owners waiting on the spa's seats never sit in each other (switch seatApart, issue 4636).
//
//   node seatcheck.mjs [--off <switch>] [--verbose]
//
// Boots the fake Roblox linecheck.mjs uses with dev's switches and runs seatcheck.luau in it: the game's own
// Spa/OwnerPickup with the real seat and customer models. --off turns one switch off: "--off seatApart" shows the
// overlaps the switch ends, and fails. Exit code 1 on any failure.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { Lua } from '@luau-rs/luau';
import { buildTree, jsonToLuau } from './rojo-tree.mjs';
import { switchKeys } from './switch-list.mjs';

const here = path.dirname(fileURLToPath(import.meta.url));
const gameRoot = path.resolve(here, '..', '..');
const verbose = process.argv.includes('--verbose');
const offAt = process.argv.indexOf('--off');
const off = offAt > 0 ? process.argv[offAt + 1] : null;
const VIRTUAL_SECONDS = 600; // longer than everything seatcheck.luau waits for, added up

const tree = buildTree(path.join(gameRoot, 'default.project.json'));
const read = (name) => fs.readFileSync(path.join(here, name), 'utf8');

const lua = await Lua.create({ sandbox: false, libraries: 'all' });
lua.gcStop(); // run-tests.mjs: the wasm collector can fault on big states
lua.globals.set(
  'print',
  lua.createFunction((...parts) => {
    if (verbose) console.log(parts.map(String).join(' '));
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
const world = lua.load(read('world-shim.luau'), { name: 'world-shim' }).call(tree, hostLoad)[0];
const ui = lua.load(read('ui-shim.luau'), { name: 'ui-shim' }).call(world, { width: 844, height: 390, touch: true })[0];
const env = world.rawGet('internals').rawGet('env');
// dev's switch state, as uigate.mjs --devstate: every switch on but the ones dev-switch-hold.txt keeps off, so the
// owners wait as in the published dev game
function devSwitches() {
  const keys = switchKeys(gameRoot, 'Seat check');
  const held = new Set(
    fs
      .readFileSync(path.join(gameRoot, 'tools', 'opencloud', 'dev-switch-hold.txt'), 'utf8')
      .split('\n')
      .map((line) => line.replace(/#.*/, '').trim())
      .filter(Boolean),
  );
  if (keys.length < 50) throw new Error(`Seat check: only ${keys.length} switches read from LiveFlags.KEYS`);
  return keys.filter((key) => !held.has(key));
}
const switches = devSwitches().filter((flag) => flag !== off);
for (const flag of switches) {
  lua.load(`game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_${flag}", true)`, { name: 'seatcheck-flag', environment: env }).call();
}
const check = lua.load(read('seatcheck.luau'), { name: 'seatcheck', environment: env }).call(ui)[0];

const started = Date.now();
ui.rawGet('run').call(check.rawGet('run'), VIRTUAL_SECONDS);
const [checks, failed] = check.rawGet('report').call();
const errors = String(ui.rawGet('takeErrors').call()[0])
  .split('\0\0')
  .filter(Boolean)
  .map((pair) => pair.replace('\0', ': '));
const failures = String(failed).split('\n').filter(Boolean).concat(errors);
const seconds = ((Date.now() - started) / 1000).toFixed(1);
if (failures.length > 0 || Number(checks) === 0) {
  for (const line of failures) console.error(`FAIL ${line}`);
  console.error(`Seat check: ${failures.length} of ${checks} checks failed (${seconds} s)`);
  process.exit(1);
}
console.log(`Seat check passed: ${checks} checks, no two waiting owners in each other (${seconds} s)`);
