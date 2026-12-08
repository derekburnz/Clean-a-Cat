#!/usr/bin/env node
// Map check (issue 1803 item 16, a one week trial from 2026-12-08): can a player walk the spa?
//
//   node mapcheck.mjs [--verbose] [--selftest]
//
// Boots the same fake Roblox the UI gate and the line check use (world-shim.luau: real instances, Model pivots,
// Attachment world frames, Workspace:Raycast against part boxes) and runs mapcheck.luau in it, which places each spa
// plot model on its own and checks, with a 1 stud grid walked from the player's spawn:
//   - every place a person stands (spawn, door, line mats, the opening) has floor under it and room for a body,
//   - every one of them can be walked to from the spawn, stepping at most a stair's height,
//   - every station, stand and board can be reached close enough for its prompt.
// Read only: it changes no file. Exit code 1 on any failure. --selftest blocks each first line mat and passes only when
// every plot's mat is then reported, so the check is shown to catch a blocked spot.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { Lua } from '@luau-rs/luau';
import { buildTree, jsonToLuau } from './rojo-tree.mjs';

const here = path.dirname(fileURLToPath(import.meta.url));
const gameRoot = path.resolve(here, '..', '..');
const verbose = process.argv.includes('--verbose');
const selftest = process.argv.includes('--selftest');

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
const started = Date.now();
const world = lua.load(read('world-shim.luau'), { name: 'world-shim' }).call(tree, hostLoad)[0];
const env = world.rawGet('internals').rawGet('env');
const [checks, failed, notes] = lua.load(read('mapcheck.luau'), { name: 'mapcheck', environment: env }).call(selftest);
const failures = String(failed).split('\n').filter(Boolean);
const seconds = ((Date.now() - started) / 1000).toFixed(1);
if (verbose) for (const line of String(notes).split('\n').filter(Boolean)) console.log(line);
if (selftest) {
  const doors = failures.filter((line) => line.includes('SpotQueue1'));
  if (doors.length < 3) {
    for (const line of failures) console.error(`found: ${line}`);
    console.error(`Map check self test: the blocked mats were not all reported (${doors.length} lines)`);
    process.exit(1);
  }
  console.log(`Map check self test passed: the blocked mats were reported (${doors.length} lines)`);
  process.exit(0);
}
if (failures.length > 0 || Number(checks) === 0) {
  for (const line of failures) console.error(`FAIL ${line}`);
  console.error(`Map check: ${failures.length} of ${checks} checks failed (${seconds} s)`);
  process.exit(1);
}
console.log(`Map check passed: ${checks} checks, every spa walkable from its spawn (${seconds} s)`);
