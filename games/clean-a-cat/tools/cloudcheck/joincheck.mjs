#!/usr/bin/env node
// Join check (issue 4241): no window opens by itself after a join.
//
//   node joincheck.mjs [--verbose] [--on key,key] [--off key,key] [--selftest]
//
// Boots the UI gate's fake Roblox with every switch dev has on (all but dev-switch-hold.txt; --on and --off change
// that), starts every client controller the way Main.client does, taps nothing and lets four minutes pass, once as a
// new player and once as a returning player with everything offered. Fails when a window is open at 5 seconds, 30
// seconds or 4 minutes: a window opens from a tap or from a ring the player walked into, never from joining or
// waiting (vault page library/vault/recurring/menu-opens-by-itself.md). The character stands far from every ring.
// What it does not see: cards and pop-ups that are not windows (UI.windowNames), and what the server sends at a
// join (no server runs here; the controllers start with empty state). Those stay with the reader.
// A window that may open by itself, or a finding with an open issue, is a line in joincheck-known.txt
// ("<state>:<seconds>:<Window> <why>"): listed there it warns and does not fail.
// Then two dates pass in the returning player's open game (issues 4388 and 4389): the launch sale's end, after which
// the Shop shows no sale tag, and the CatPass season's end, after which the Index still shows the looks owned
// and a Shop open on its CatPass tab shows Featured with that tab gone (issue 4804), or keeps the tab when the next
// season starts at once (issue 4769).
// --selftest opens a window from a timer and passes only when the check reports it.
// Read only: it changes no file. Exit code 1 on any failure.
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

const started = Date.now();
const tree = buildTree(path.join(gameRoot, 'default.project.json'));
const read = (f) => fs.readFileSync(path.join(here, f), 'utf8');
const held = new Set(
  fs.readFileSync(path.join(gameRoot, 'tools/opencloud/dev-switch-hold.txt'), 'utf8')
    .split('\n').map((l) => l.replace(/#.*/, '').trim()).filter(Boolean),
);
const switches = new Set(switchKeys(gameRoot, 'joincheck').filter((k) => !held.has(k)));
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
// dev's own product and pass ids (Products.IDS_BY_GAME), before anything loads: in no game every id is 0 and a card such
// as Every Pass never shows
lua.load('game.GameId = 10778775478', { environment: env }).call();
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
const check = lua.load(read('joincheck.luau'), { name: 'joincheck', environment: env });
const wrapped = lua.load(
  'local f, a, b, c = ... return function() local ok, r = pcall(f, a, b, c) OUT = if ok then r else (OUT or "") .. "\\nCHECK ERROR " .. tostring(r) end',
  { environment: env },
).call(check, helpers, ui, selftest)[0];
run(wrapped, 1);
// a controller that waits at start (a remote, a child, a timer) parks the script: let time pass until it has ended
for (let i = 0; i < 900 && env.rawGet('OUT') == null; i += 1) ui.rawGet('advance').call(1, 0.5);
const out = String(env.rawGet('OUT'));
const errs = String(ui.rawGet('takeErrors').call()[0] ?? '');
const seconds = ((Date.now() - started) / 1000).toFixed(1);

const lines = out.split('\n').filter(Boolean);
const known = fs.existsSync(path.join(here, 'joincheck-known.txt'))
  ? read('joincheck-known.txt').split('\n').map((l) => l.trim()).filter((l) => l && !l.startsWith('#'))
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
const startedLine = lines.find((l) => l.startsWith('STARTED ')) ?? 'STARTED 0 of 0';
const [, ran, of] = startedLine.match(/STARTED (\d+) of (\d+)/).map(Number);
if (selftest) {
  if (fails.filter((l) => l.includes('open with no tap')).length === 0) {
    console.error('Join check self test: a window opened from a timer was not reported');
    process.exit(1);
  }
  console.log(`Join check self test passed: a window opened from a timer is reported (${seconds} s)`);
  process.exit(0);
}
for (const l of lines.filter((x) => x.startsWith('NOTE '))) console.log(l.slice(0, 300));
// most controllers must start, or the check sees nothing: fewer than nine in ten is a failure of the check itself
if (ran < of * 0.9) fails.push(`only ${ran} of ${of} controllers started in the cloud's stand-in for Roblox`);
for (const w of warns) console.log(`KNOWN ${w}`);
const failedKeys = new Set(lines.filter((l) => l.startsWith('FAIL ')).map((l) => l.slice(5).split(' ')[0]));
for (const k of known) {
  if (!failedKeys.has(k.key)) console.log(`NOTE joincheck-known.txt: ${k.key} passes now; remove its line (${k.why})`);
}
if (fails.length > 0 || checks === 0) {
  for (const f of fails) console.error(`FAIL ${f}`);
  console.error(`Join check: ${fails.length} failed of ${checks} looks (${seconds} s). A window may open from a tap or a ring the player walked into, never by itself: open it from the button, or put a gentle mark on the thing instead. A "sale" or "season" line: a screen went stale when that date passed in an open game. A "starter" line: one tap on the Starter Pack's pile did not ask the server for exactly one buy prompt.`);
  process.exit(1);
}
console.log(`Join check passed: ${ran} of ${of} controllers started, ${checks} looks over four minutes, no window opened by itself, no screen stale after the sale or the season ended (${seconds} s)`);
