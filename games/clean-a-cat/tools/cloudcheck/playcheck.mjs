#!/usr/bin/env node
// Play check (issue 4457): the real server, played at random, against sums worked out here.
//
//   node playcheck.mjs [--full] [--play wash,pets,shop,builds,town,group,first,epic,funnel,wait,quests,shampoo,supporters,daily,prompts] [--seed n] [--on key,key] [--off key,key] [--selftest] [--verbose]
//
// Every other check looks at one rule or one screen. This one starts all the server's services together, as
// Main.server does, on the fake Roblox (server-shim.luau) with every switch dev has on, lets players do what players
// do in random order, and compares what happened with its own sums (playcheck.luau). Fifteen plays, a worker each, side
// by side: wash, pets, shop, builds (bought is built, issue 4733), town, group (what a group join pays, issue 4507), first (a new player's first
// customer, issue 4576), epic (that customer's cat is an Epic, issue 4732), funnel (what onboarding_v4 sends for a new player, issue 4601), wait
// (an empty heart bar during a wash, issue 4633), quests (a finished Main Quest is paid at once, issue 4722), shampoo (the first
// Bubble Shampoo pack's price, issue 4700), supporters (the Top
// Supporters board during purchases, issue 4712) and daily (each Daily gift paid as its card says, issue 4739). And prompts (which purchase prompts the
// Shop's funnel counts, issue 4711). The same seed plays the same game, so a red is red again on any machine.
// An error raised anywhere in the server's code fails the check too.
// --full plays longer with three seeds. --selftest turns fixes off that this check would have caught before they
// shipped and passes only when each one is reported.
// Read only: it changes no file. Exit code 1 on any failure.
import { createHash } from 'node:crypto';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { Worker } from 'node:worker_threads';

const here = path.dirname(fileURLToPath(import.meta.url));
const gameRoot = path.resolve(here, '..', '..');
const args = process.argv.slice(2);
const has = (name) => args.includes(name);
const list = (name) => {
  const at = args.indexOf(name);
  return at >= 0 && args[at + 1] ? args[at + 1].split(',').map((s) => s.trim()).filter(Boolean) : [];
};
const verbose = has('--verbose');
// what the server says on dev too and is right to
const KNOWN_WARNINGS = ['no event_next message id'];
// the longest first, so that no lane is left playing one of them alone at the end
const PLAYS = ['town', 'wash', 'shop', 'pets', 'builds', 'wait', 'first', 'epic', 'supporters', 'funnel', 'group', 'shampoo', 'daily', 'quests', 'prompts'];

if (has('--one')) await playOne(list('--one')[0]);
else await playAll();

async function playAll() {
  const started = Date.now();
  const only = list('--play');
  for (const p of only) {
    if (!PLAYS.includes(p)) {
      console.error(`Play check: no play ${p} (${PLAYS.join(', ')})`);
      process.exit(2);
    }
  }
  const jobs = [];
  const seeds = list('--seed').length ? list('--seed') : has('--full') ? ['1', '2', '3'] : ['1'];
  if (has('--selftest')) {
    jobs.push({ play: 'town', seed: '1', off: ['closedAll'], want: ['a stranger stays'] });
    jobs.push({ play: 'town', seed: '1', off: ['visitSpas'], want: ['a visitor is left in a spa'] });
    jobs.push({ play: 'wash', seed: '1', off: ['photoSure', 'washOwn'], want: ['a finished wash never paid', 'the time stars do not fit'] });
    jobs.push({ play: 'shop', seed: '1', off: ['roomsGone', 'crateWalls'], want: ['a build that changes nothing', "a Decor Crate's piece never showed"] });
    jobs.push({ play: 'first', seed: '1', off: ['firstSooner'], want: ['the first customer comes too late'] });
    jobs.push({ play: 'epic', seed: '1', off: ['firstEpic'], want: ['the first cat after Suds is no Epic'] });
    jobs.push({ play: 'quests', seed: '1', off: ['mainQuestNow'], want: ['a finished quest is paid late'] });
    jobs.push({ play: 'shampoo', seed: '1', off: ['shampooFirst'], want: ['the first shampoo'] });
    jobs.push({ play: 'wait', seed: '1', off: ['emptyLeaves'], want: ['a cat stays at an empty heart bar'] });
    jobs.push({ play: 'supporters', seed: '1', off: ['supporterAmounts'], want: ['the board did not move at a purchase'] });
    jobs.push({ play: 'prompts', seed: '1', off: ['shopFunnelV2'], want: ["the Shop's funnel counts wrong"] });
  } else {
    for (const play of only.length ? only : PLAYS) for (const seed of seeds) jobs.push({ play, seed, off: [], want: null });
  }
  const lanes = Math.max(1, Math.min(jobs.length, Number(process.env.CLOUDCHECK_JOBS) || os.availableParallelism()));
  // Every play builds the same thousand models. More plays than lanes: they are compiled once here and each play reads the
  // compiled files, which halves its start (issue 4844). The models themselves are the same, all of them, in every play.
  const compiled = jobs.length > lanes ? await compileModels() : '';
  let bad = 0;
  const run = (job) => new Promise((resolve) => {
    const pass = ['--one', job.play, '--seed', job.seed, '--off', [...list('--off'), ...job.off].join(','), '--on', list('--on').join(',')];
    if (has('--full')) pass.push('--full');
    if (verbose) pass.push('--verbose');
    // a worker, not a process: its Luau state is as much its own, but the engine's machine code is made once for all of
    // them. As processes every play made it again on the same cores, a third of a short play (issue 4844).
    const child = new Worker(fileURLToPath(import.meta.url), { argv: pass, env: { ...process.env, PLAYCHECK_COMPILED: compiled }, stdout: true, stderr: true });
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
  if (compiled) fs.rmSync(compiled, { recursive: true, force: true });
  const seconds = ((Date.now() - started) / 1000).toFixed(0);
  if (bad) {
    console.error(`Play check: ${bad} of ${jobs.length} plays failed (${seconds} s). Play one again with: node playcheck.mjs --play <play> --seed <seed> --verbose`);
    process.exit(1);
  }
  console.log(`Play check${has('--selftest') ? ' self test' : ''} passed: ${jobs.length} plays (${seconds} s)`);
}

// The project's models (every *.model.json Rojo syncs), compiled into a new folder: its path. A file is named by the
// sha1 of the model's own path, so two models of one name never mix.
async function compileModels() {
  const { Lua } = await import('@luau-rs/luau');
  const { buildTree, jsonToLuau, walk } = await import('./rojo-tree.mjs');
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'playcheck-'));
  const lua = await Lua.create({ sandbox: false, libraries: 'all' });
  for (const node of walk(buildTree(path.join(gameRoot, 'default.project.json')))) {
    if (!node.json || !node.name.endsWith('.model')) continue;
    fs.writeFileSync(path.join(dir, compiledName(node.path)), lua.compile(jsonToLuau(fs.readFileSync(node.path, 'utf8'))));
  }
  return dir;
}

function compiledName(file) {
  return createHash('sha1').update(file).digest('hex');
}

async function playOne(play) {
  const { Lua } = await import('@luau-rs/luau');
  const { buildTree, jsonToLuau } = await import('./rojo-tree.mjs');
  const { switchKeys } = await import('./switch-list.mjs');
  const started = Date.now();
  const seed = Number(list('--seed')[0] ?? 1);
  const full = has('--full');
  const compiled = process.env.PLAYCHECK_COMPILED;
  const tree = buildTree(path.join(gameRoot, 'default.project.json'));
  const read = (f) => fs.readFileSync(path.join(here, f), 'utf8');
  const lines = (f) => fs.readFileSync(f, 'utf8').split('\n').map((l) => l.replace(/#.*/, '').trim()).filter(Boolean);
  const held = new Set(lines(path.join(gameRoot, 'tools/opencloud/dev-switch-hold.txt')));
  const switches = new Set(switchKeys(gameRoot, 'playcheck').filter((k) => !held.has(k)));
  for (const k of list('--on')) switches.add(k);
  for (const k of list('--off')) switches.delete(k);
  const lua = await Lua.create({ sandbox: false, libraries: 'all' });
  lua.gcStop(); // run-tests.mjs: the wasm collector can fault on big states
  lua.globals.set('print', lua.createFunction((...p) => { if (verbose) console.log(p.map(String).join(' ')); }));
  const hostLoad = lua.createFunction((kind, key, env) => {
    const file = String(key);
    if (String(kind) === 'asset' && compiled) return lua.loadBytecode(fs.readFileSync(path.join(compiled, compiledName(file))), { name: path.basename(file) });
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
    seed = ${seed}, minutes = ${{ wash: full ? 25 : 10, town: full ? 6 : 1.5 }[play] ?? 0}, steps = ${full ? 400 : 150},
    players = 4, restocks = ${full ? 60 : 20}, tried = {}, noise = { "Coins", "PlayGiftStart", "PlaySeconds", "TownBoardPlaces" },
    known = { ${known.map((k) => `["${k}"] = true`).join(', ')} },
  }`).call()[0];
  const log = lua.createFunction((line) => { if (verbose) fs.writeSync(1, `${((Date.now() - started) / 1000).toFixed(0)} s ${String(line)}\n`); });
  const check = lua.load(read('playcheck.luau'), { name: 'playcheck', environment: env });
  const wrapped = lua.load(
    'local f, a, b, c, d, e = ... return function() local ok, r = xpcall(f, function(m) return tostring(m) .. " " .. debug.traceback() end, a, b, c, d, e) OUT = if ok then r else "FAIL the check itself stopped: " .. tostring(r) end',
    { environment: env },
  ).call(check, ui, server, play, log, options)[0];
  ui.rawGet('run').call(wrapped, 0.1);
  const errors = new Map(); // an error to how often it came
  const take = () => {
    const text = String(ui.rawGet('takeErrors').call()[0] ?? '');
    for (const entry of text ? text.split('\0\0') : []) {
      const said = entry.slice(entry.indexOf('\0') + 1);
      if (KNOWN_WARNINGS.some((w) => said.includes(w))) continue;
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
