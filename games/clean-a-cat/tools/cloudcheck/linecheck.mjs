#!/usr/bin/env node
// Line check: the customers each device builds for itself (switch localCustomers, issue 1579), run in the fake game.
//
//   node linecheck.mjs [--motion] [--jointed] [--verbose]
//
// --motion also starts the game's own EffectsController, so Motion-FX's poses, the crate's set-down and the cats'
// idles play on the customers the device built, and the dev game's own split counter judges them.
//
// --jointed turns flatCustomers off (step one alone, which is what turning step two off leaves): the records name the
// jointed models and the walk moves each whole customer, so without --motion no part may move against its customer at
// all. Without --jointed the switches are dev's: the flat models, drawn by Motion-FX's CustomerFigure, limbs swinging.
//
// Boots the same fake Roblox the UI gate uses (world-shim.luau and ui-shim.luau: real instances, working signals, a
// virtual clock) and runs linecheck.luau in it: every customer look is built from a record with the game's own code
// and walked with the game's own walk, and the run fails if a customer is built before all of it has arrived, is
// short of a piece, or has a part that moves against it at any moment. Exit code 1 on any failure.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { Lua } from '@luau-rs/luau';
import { buildTree, jsonToLuau } from './rojo-tree.mjs';

const here = path.dirname(fileURLToPath(import.meta.url));
const gameRoot = path.resolve(here, '..', '..');
const verbose = process.argv.includes('--verbose');
const motion = process.argv.includes('--motion');
const jointed = process.argv.includes('--jointed');
const VIRTUAL_SECONDS = 160; // longer than everything linecheck.luau waits for, added up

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
// customers are built and walked with the switches the published dev game has (localCustomers among them)
function devSwitches() {
  const flagsFile = fs.readFileSync(path.join(gameRoot, 'src', 'shared', 'LiveFlags.luau'), 'utf8');
  const list = /\nLiveFlags\.KEYS = \{\n([\s\S]*?)\n\}/.exec(flagsFile);
  if (!list) throw new Error('Line check: LiveFlags.KEYS not found');
  const keys = [...list[1].matchAll(/^\s*"([A-Za-z0-9]+)"/gm)].map((m) => m[1]);
  const held = new Set(
    fs
      .readFileSync(path.join(gameRoot, 'tools', 'opencloud', 'dev-switch-hold.txt'), 'utf8')
      .split('\n')
      .map((line) => line.replace(/#.*/, '').trim())
      .filter(Boolean),
  );
  if (keys.length < 50) throw new Error(`Line check: only ${keys.length} switches read from LiveFlags.KEYS`);
  return keys.filter((key) => !held.has(key));
}
const switches = devSwitches().filter((flag) => !(jointed && flag === 'flatCustomers'));
const flat = switches.includes('flatCustomers') && switches.includes('localCustomers');
for (const flag of switches) {
  lua.load(`game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_${flag}", true)`, { name: 'linecheck-flag', environment: env }).call();
}
// as LiveFlagService marks its first read done: FigureService draws no line before it
lua.load('game:GetService("ReplicatedStorage"):SetAttribute("LiveFlagsRead", true)', { name: 'linecheck-read', environment: env }).call();
const check = lua.load(read('linecheck.luau'), { name: 'linecheck', environment: env }).call(ui, motion, flat)[0];

const label = `${flat ? ', flat customers' : ', jointed customers'}${motion ? ', the poses on' : ''}`;
const started = Date.now();
ui.rawGet('run').call(check.rawGet('run'), VIRTUAL_SECONDS);
const [checks, failed] = check.rawGet('report').call();
const errors = String(ui.rawGet('takeErrors').call()[0])
  .split('\0\0')
  .filter(Boolean)
  .map((pair) => pair.replace('\0', ': '));
// the counter names the one customer the check splits the old way on purpose: that one warning is expected
const named = errors.filter((line) => line.startsWith('warn: [FigureWatch] '));
const others = errors.filter((line) => !line.startsWith('warn: [FigureWatch] '));
if (named.length !== 1) others.push(...named, `the dev counter named ${named.length} split customers; exactly one is split on purpose`);
const failures = String(failed).split('\n').filter(Boolean).concat(others);
const seconds = ((Date.now() - started) / 1000).toFixed(1);
if (failures.length > 0 || Number(checks) === 0) {
  for (const line of failures) console.error(`FAIL ${line}`);
  console.error(`Line check${label}: ${failures.length} of ${checks} checks failed (${seconds} s)`);
  process.exit(1);
}
console.log(`Line check${label} passed: ${checks} checks, every customer whole at every moment (${seconds} s)`);
