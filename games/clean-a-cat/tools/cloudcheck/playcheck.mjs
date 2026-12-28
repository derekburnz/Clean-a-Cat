#!/usr/bin/env node
// Play check (issue 4457): the real server, played at random, against sums worked out here.
//
//   node playcheck.mjs [--full] [--play a,b] [--seed n] [--on key,key] [--off key,key] [--selftest] [--list] [--verbose]
//
// Every other check looks at one rule or one screen. This one starts all the server's services together, as
// Main.server does, on the fake Roblox (server-shim.luau) with every switch dev has on, lets players do what players
// do in random order, and compares what happened with its own sums. Each play is a file in playcheck-plays/ (issue
// 4808), found by reading the folder, and runs in a worker of its own, side by side with the others. --list prints
// them all with what each one plays. The same seed plays the same game, so a red is red again on any machine.
// An error raised anywhere in the server's code fails the check too.
// --full plays longer with three seeds. --selftest turns fixes off that this check would have caught before they
// shipped and passes only when each one is reported.
// Read only: it changes no file. Exit code 1 on any failure.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { Worker, workerData } from 'node:worker_threads';

const here = path.dirname(fileURLToPath(import.meta.url));
const gameRoot = path.resolve(here, '..', '..');
const args = process.argv.slice(2);
const has = (name) => args.includes(name);
const list = (name) => {
  const at = args.indexOf(name);
  return at >= 0 && args[at + 1] ? args[at + 1].split(',').map((s) => s.trim()).filter(Boolean) : [];
};
const verbose = has('--verbose');
// what the server says on dev too and is right to; a warning only one play causes stands in that play's own file
const KNOWN_WARNINGS = ['no event_next message id'];
const PLAYS_DIR = path.join(here, 'playcheck-plays');
// Reads what a play file says about itself, without running it, and hands it over as JSON.
const DESCRIBE = String.raw`
  local function json(value)
    if type(value) == "string" then
      return '"' .. string.gsub(value, '[\\"]', '\\%0') .. '"'
    elseif type(value) ~= "table" then
      return tostring(value)
    end
    local out = {}
    if #value > 0 or next(value) == nil then
      for _, one in value do table.insert(out, json(one)) end
      return "[" .. table.concat(out, ",") .. "]"
    end
    for key, one in value do
      if type(one) ~= "function" then table.insert(out, json(key) .. ":" .. json(one)) end
    end
    return "{" .. table.concat(out, ",") .. "}"
  end
  local Play = (...)()
  assert(type(Play) == "table" and type(Play.run) == "function", "it returns no Play with a run function")
  assert(type(Play.issue) == "number" and type(Play.about) == "string" and type(Play.seconds) == "number", "it needs issue, about and seconds")
  for _, test in Play.selftest or {} do
    assert(type(test.off) == "table" and #test.off > 0 and type(test.want) == "table" and #test.want > 0, "a self test needs off and want")
  end
  return json(Play)`;

if (has('--list')) await listPlays();
else if (has('--one')) await playOne(list('--one')[0]);
else await playAll();

function playNames() {
  return fs.readdirSync(PLAYS_DIR).filter((f) => f.endsWith('.luau')).map((f) => f.slice(0, -'.luau'.length)).sort();
}

// By name: { issue, about, seconds, minutes?, shadows?, warnings?, selftest? } (README.md, "A new play").
async function readPlays(names) {
  const { Lua } = await import('@luau-rs/luau');
  const lua = await Lua.create({ sandbox: false, libraries: 'all' });
  const describe = lua.load(DESCRIBE, { name: 'describe' });
  const plays = new Map();
  for (const name of names) {
    try {
      const chunk = lua.load(fs.readFileSync(path.join(PLAYS_DIR, `${name}.luau`), 'utf8'), { name });
      plays.set(name, JSON.parse(String(describe.call(chunk)[0])));
    } catch (e) {
      console.error(`Play check: playcheck-plays/${name}.luau cannot be read: ${e.message}`);
      process.exit(2);
    }
  }
  return plays;
}

async function listPlays() {
  for (const [name, p] of await readPlays(playNames())) console.log(`${name.padEnd(12)}${p.about} (issue ${p.issue})`);
}

async function playAll() {
  const started = Date.now();
  const names = playNames();
  const only = list('--play');
  for (const p of only) {
    if (!names.includes(p)) {
      console.error(`Play check: no play ${p} (${names.join(', ')})`);
      process.exit(2);
    }
  }
  const plays = await readPlays(only.length ? only : names);
  // the longest first, so none is left to run alone at the end
  const order = [...plays.keys()].sort((a, b) => plays.get(b).seconds - plays.get(a).seconds);
  const jobs = [];
  const seeds = list('--seed').length ? list('--seed') : has('--full') ? ['1', '2', '3'] : ['1'];
  if (has('--selftest')) {
    for (const play of order) for (const test of plays.get(play).selftest ?? []) jobs.push({ play, seed: '1', ...test });
  } else {
    for (const play of order) for (const seed of seeds) jobs.push({ play, seed, off: [], want: null });
  }
  const lanes = Math.max(1, Math.min(jobs.length, Number(process.env.CLOUDCHECK_JOBS) || os.availableParallelism()));
  const later = await modelsForLater();
  let bad = 0;
  const run = (job) => new Promise((resolve) => {
    const pass = ['--one', job.play, '--seed', job.seed, '--off', [...list('--off'), ...job.off].join(','), '--on', list('--on').join(',')];
    if (has('--full')) pass.push('--full');
    if (verbose) pass.push('--verbose');
    // a worker, not a process: its Luau state is as much its own, but the engine's machine code is made once for all of
    // them. As processes every play made it again on the same cores, a third of a short play (issue 4844).
    const child = new Worker(fileURLToPath(import.meta.url), { argv: pass, workerData: { later }, stdout: true, stderr: true });
    let out = '';
    child.stdout.on('data', (d) => { out += d; });
    child.stderr.on('data', (d) => { out += d; });
    child.on('error', (e) => { out += `${e.stack ?? e}\n`; });
    child.on('exit', (code) => {
      if (job.want) {
        const missed = job.want.filter((w) => !out.includes(w));
        if (missed.length || code !== 1) {
          bad += 1;
          console.error(`Play check self test, ${job.play} with ${job.off.join(' and ')} off: not reported: ${missed.join('; ') || 'nothing'} (exit ${code})\n${out}`);
        } else console.log(`Play check self test, ${job.play} with ${job.off.join(' and ')} off: reported, as it must be`);
      } else {
        process.stdout.write(out);
        if (code !== 0) bad += 1;
      }
      resolve();
    });
  });
  const waiting = [...jobs];
  await Promise.all(Array.from({ length: lanes }, async () => {
    while (waiting.length) await run(waiting.shift());
  }));
  const seconds = ((Date.now() - started) / 1000).toFixed(0);
  if (bad) {
    console.error(`Play check: ${bad} of ${jobs.length} plays failed (${seconds} s). Play one again with: node playcheck.mjs --play <play> --seed <seed> --verbose`);
    process.exit(1);
  }
  console.log(`Play check${has('--selftest') ? ' self test' : ''} passed: ${jobs.length} plays (${seconds} s)`);
}

// The models a play may read when it first needs them (world-shim.luau, buildLater): file to class. One with a tag is left
// out, as a search by tag has to find it from the start.
async function modelsForLater() {
  const { buildTree, walk } = await import('./rojo-tree.mjs');
  const later = new Map();
  for (const node of walk(buildTree(path.join(gameRoot, 'default.project.json')))) {
    if (!node.json || !node.name.endsWith('.model')) continue;
    const text = fs.readFileSync(node.path, 'utf8');
    if (!text.includes('"Tags"')) later.set(node.path, JSON.parse(text).className ?? 'Folder');
  }
  return later;
}

async function playOne(play) {
  const { Lua } = await import('@luau-rs/luau');
  const { buildTree, jsonToLuau, walk } = await import('./rojo-tree.mjs');
  const { switchKeys } = await import('./switch-list.mjs');
  const started = Date.now();
  const about = (await readPlays([play])).get(play);
  const seed = Number(list('--seed')[0] ?? 1);
  const full = has('--full');
  const tree = buildTree(path.join(gameRoot, 'default.project.json'));
  const later = workerData?.later ?? await modelsForLater();
  for (const node of walk(tree)) if (later.has(node.path)) node.later = later.get(node.path);
  const read = (f) => fs.readFileSync(path.join(here, f), 'utf8');
  const lines = (f) => fs.readFileSync(f, 'utf8').split('\n').map((l) => l.replace(/#.*/, '').trim()).filter(Boolean);
  const held = new Set(lines(path.join(gameRoot, 'tools/opencloud/dev-switch-hold.txt')));
  const switches = new Set(switchKeys(gameRoot, 'playcheck').filter((k) => !held.has(k)));
  // shadowTrim takes the shadow off small parts, and for that the server walks every part of every model once at its start:
  // most of a short play's time (issue 4844). No play judges a shadow, so only the plays that say so run that walk.
  if (!about.shadows) switches.delete('shadowTrim');
  for (const k of list('--on')) switches.add(k);
  for (const k of list('--off')) switches.delete(k);
  const lua = await Lua.create({ sandbox: false, libraries: 'all' });
  lua.gcStop(); // run-tests.mjs: the wasm collector can fault on big states
  lua.globals.set('print', lua.createFunction((...p) => { if (verbose) console.log(p.map(String).join(' ')); }));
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
  ui.rawGet('setDate').call(1798167600); // 2026-12-25 03:00 UTC: Winter Bells and the CatPass season both run
  lua.load(`local folder = game:GetService("ReplicatedStorage")
    for flag in string.gmatch("${[...switches].join(' ')}", "%w+") do folder:SetAttribute("LiveFlag_" .. flag, true) end`, { environment: env }).call();
  const server = lua.load(read('server-shim.luau'), { name: 'server-shim' }).call(ui, seed)[0];
  lua.gcRestart(); // scenecheck.mjs: with the collector off the wasm state runs out of memory
  const known = lines(path.join(here, 'playcheck-known.txt')).map((l) => l.split(/\s+/)[0]);
  const options = lua.load(`return {
    seed = ${seed}, minutes = ${about.minutes?.[full ? 'full' : 'quick'] ?? 0}, steps = ${full ? 400 : 150},
    players = 4, restocks = ${full ? 60 : 20}, tried = {}, noise = { "Coins", "PlayGiftStart", "PlaySeconds", "TownBoardPlaces" },
    known = { ${known.map((k) => `["${k}"] = true`).join(', ')} },
  }`).call()[0];
  const log = lua.createFunction((line) => { if (verbose) fs.writeSync(1, `${((Date.now() - started) / 1000).toFixed(0)} s ${String(line)}\n`); });
  const check = lua.load(read('playcheck.luau'), { name: 'playcheck', environment: env });
  const loadPlay = lua.createFunction((kit) => lua.load(read(`playcheck-plays/${play}.luau`), { name: `playcheck-plays/${play}`, environment: kit }));
  const wrapped = lua.load(
    'local f = ... local given = table.pack(select(2, ...)) return function() local ok, r = xpcall(f, function(m) return tostring(m) .. " " .. debug.traceback() end, table.unpack(given, 1, given.n)) OUT = if ok then r else "FAIL the check itself stopped: " .. tostring(r) end',
    { environment: env },
  ).call(check, ui, server, play, log, options, loadPlay, env)[0];
  ui.rawGet('run').call(wrapped, 0.1);
  const warnings = [...KNOWN_WARNINGS, ...(about.warnings ?? [])];
  const errors = new Map(); // an error to how often it came
  const take = () => {
    const text = String(ui.rawGet('takeErrors').call()[0] ?? '');
    for (const entry of text ? text.split('\0\0') : []) {
      const said = entry.slice(entry.indexOf('\0') + 1);
      if (warnings.some((w) => said.includes(w))) continue;
      const key = said.split('\n').slice(0, 4).join(' | ').slice(0, 500);
      errors.set(key, (errors.get(key) ?? 0) + 1);
    }
  };
  take();
  // two hours of the game at most; a play ends by itself long before
  for (let i = 0; i < 7200 && env.rawGet('OUT') == null; i += 1) {
    ui.rawGet('advance').call(1, 0.1);
    take();
  }
  const out = String(env.rawGet('OUT') ?? 'FAIL the play never ended');
  const fails = out.split('\n').filter((l) => l.startsWith('FAIL ')).map((l) => l.slice(5));
  for (const [e, n] of errors) fails.push(`${play}: server error${n > 1 ? ` (${n} times)` : ''}: ${e}`);
  const did = out.split('\n').find((l) => l.startsWith('DID '))?.slice(4) ?? '';
  for (const l of out.split('\n').filter((x) => x.startsWith('NOTE '))) console.log(l);
  for (const f of fails) console.error(`FAIL ${f}`);
  console.log(`${play}, seed ${seed}: ${fails.length ? `${fails.length} findings` : 'fine'}; ${did} (${((Date.now() - started) / 1000).toFixed(0)} s)`);
  process.exitCode = fails.length ? 1 : 0; // not process.exit(): a worker's last lines would be lost
}
