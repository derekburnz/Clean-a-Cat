#!/usr/bin/env node
// Leak check (issue 4031; Derek: "lots of the menus seem to get more laggy overtime"). Builds the real UI as the UI
// gate does (uigate.mjs: the same shims, scenes and switches, dev's switch state), then does one thing many times
// over, a window opened and closed or redrawn from new data, and counts what is still alive after a full
// collection: instances, connections, waiting threads and endless tweens (ui-shim.luau, "The leak counts"). A count
// that keeps growing from round to round is a leak: on a device it is what makes a long session slow.
//
//   node leakcheck.mjs                      every case of leakcheck.luau, 20 rounds each (the full set, nightly)
//   node leakcheck.mjs --quick              the same cases, 5 rounds each (every pull request, prepush)
//   node leakcheck.mjs --case PetsOpen      some cases (a comma list, or a /pattern/)
//   node leakcheck.mjs --scenes '^Shop'     gate scenes by pattern instead: each opened and closed over and over
//   node leakcheck.mjs --selftest           proves it catches a leak: cases that pile up on purpose must be reported
//   --rounds 20  --profile desktop  --plain (the shipped switch defaults)  --verbose (more lines of what grew)
//   --jobs 4 (processes side by side; one per core, four at most)
//
// A case's line: what grew over the rounds, how many instances one round builds ("builds", the same on any
// machine) and how long a round took here at the start and at the end.
//
// The build cap (issue 4273): every case of leakcheck.luau carries a cap, the most instances one round of it may
// build, and the check fails with OVER when a round builds more: a window that costs more to open or to draw again
// than it did. The caps are today's numbers plus a tenth, read at the phone size in dev's switch state, so they are
// only held to there (not with --plain, another --profile or --scenes). The Windows cases
// open every other window once to warm up and once to count, with no leak counts. Raising a cap: leakcheck.luau, "The build caps".
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fork } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const gameRoot = path.resolve(here, '..', '..');
const args = parseArgs(process.argv.slice(2));
const rounds = Number(args.rounds) || (args.quick || args.selftest ? 5 : 20);
const WARM = 2; // rounds before the first count: a window may build itself once, lazily, and keep that
// game seconds before each count, so a toast, a fade or a delayed tidy-up has ended (a game second costs half a
// real one: the HUD's own loops run). A count with more waiting threads than the first waits the long time before
// it is believed: a timer still waiting (the crate shelf keeps its pictures 60 s) is no leak.
const SETTLE = 6;
const SETTLE_LONG = 120;
// handed out first, longest first, so no process is left alone with a long case at the end; any other case after them
const LONGEST = ['IndexNewStamp', 'IndexTabTaps', 'BuildOpen', 'WindowsA', 'WindowsB', 'WindowsC', 'QuestsOpen'];

function parseArgs(argv) {
  const out = {};
  for (let i = 0; i < argv.length; i++) {
    const arg = argv[i];
    if (arg === '--case') out.case = argv[++i];
    else if (arg === '--scenes') out.scenes = argv[++i];
    else if (arg === '--rounds') out.rounds = argv[++i];
    else if (arg === '--profile') out.profile = argv[++i];
    else if (arg === '--jobs') out.jobs = argv[++i];
    else if (arg === '--quick') out.quick = true;
    else if (arg === '--plain') out.plain = true;
    else if (arg === '--verbose') out.verbose = true;
    else if (arg === '--selftest') out.selftest = true;
    else if (arg === '--worker') out.worker = true;
    else throw new Error(`leakcheck: unknown argument ${arg}`);
  }
  return out;
}

if (args.worker) await worker();
else await lead();

// The lead starts the workers, hears from the first which cases there are and hands each worker its next case as
// it asks: the cases take from a quarter of a second to four seconds a round, so no fixed split is even.
async function lead() {
  const started = Date.now();
  let most = Math.max(1, Number(args.jobs) || Math.min(4, os.availableParallelism()));
  if (args.case && !args.case.startsWith('/')) most = Math.min(most, args.case.split(',').length);
  const workers = [];
  let queue = null;
  let total = 0;
  let failed = 0;
  let leaks = 0;
  let over = 0;
  let stuck = 0;
  let done = 0;
  let stopping = false;
  const finish = () => {
    const took = ((Date.now() - started) / 1000).toFixed(0);
    const size = args.profile || 'phonedev';
    if (args.selftest) {
      if (failed !== total) {
        console.error(`Leak check self test FAILED: ${total - failed} of ${total} leaks, build cap breaks and endless waits made on purpose went unseen`);
        process.exit(1);
      }
      console.log(`Leak check self test passed: ${failed} leaks, build cap breaks and endless waits made on purpose, all reported (${took} s)`);
      process.exit(0);
    }
    if (failed > 0) {
      const what = [];
      if (leaks > 0) what.push(`${leaks} of ${total} cases keep growing over ${rounds} rounds`);
      if (over > 0) what.push(`${over} of ${total} cases build more than their cap (leakcheck.luau, "The build caps")`);
      if (stuck > 0) what.push(`${stuck} of ${total} cases wait for something that never comes, so they did not run whole`);
      console.error(`Leak check FAILED: ${what.join('; ')} (${size}, ${took} s)`);
      process.exit(1);
    }
    const capped = capsHold(args) ? ', every case within its build cap' : ' (build caps not held to: they are for phonedev in dev\'s switch state)';
    console.log(`Leak check passed: ${total} cases, nothing keeps growing over ${rounds} rounds${capped} (${size}, ${took} s)`);
    process.exit(0);
  };
  const start = () => {
    const child = fork(fileURLToPath(import.meta.url), [...process.argv.slice(2), '--worker'], { stdio: 'inherit' });
    workers.push(child);
    child.on('message', (message) => {
      if (message.type === 'ready' && queue === null) {
        const place = (name) => (LONGEST.includes(name) ? LONGEST.indexOf(name) : LONGEST.length);
        queue = message.names.sort((a, b) => place(a) - place(b));
        total = queue.length;
        if (total === 0) {
          console.error('leakcheck: no case to run');
          process.exit(1);
        }
      }
      if (message.type === 'done') {
        done += 1;
        if (message.leak || message.over || message.stuck) failed += 1;
        if (message.leak) leaks += 1;
        if (message.over) over += 1;
        if (message.stuck) stuck += 1;
        process.stdout.write(message.text);
      }
      if (queue !== null && queue.length > 0) {
        child.send({ type: 'run', name: queue.shift() });
      } else {
        child.send({ type: 'exit' });
        if (done === total && !stopping) {
          stopping = true;
          finish();
        }
      }
    });
    child.on('exit', (code) => {
      if (code !== 0 && !stopping) {
        console.error(`leakcheck: a worker stopped with code ${code}`);
        process.exit(1);
      }
    });
  };
  for (let i = 0; i < most; i++) start();
}

// The caps were read at the phone size with dev's switches on; a gate scene has none.
function capsHold(a) {
  return !a.plain && !a.scenes && (!a.profile || a.profile === 'phonedev');
}

async function worker() {
  const born = performance.now();
  const { Lua } = await import('@luau-rs/luau');
  const { buildTree, jsonToLuau } = await import('./rojo-tree.mjs');
  const { DEVICE_PROFILES, DEVSTATE_PROFILES, PROFILES, TABLET_PROFILES } = await import('./uigate-checks.mjs');
  const { switchKeys } = await import('./switch-list.mjs');

  const devSwitches = () => {
    const keys = switchKeys(gameRoot, 'leak check');
    const held = new Set(
      fs
        .readFileSync(path.join(gameRoot, 'tools', 'opencloud', 'dev-switch-hold.txt'), 'utf8')
        .split('\n')
        .map((line) => line.replace(/#.*/, '').trim())
        .filter(Boolean),
    );
    if (keys.length < 50) throw new Error(`leak check: only ${keys.length} switches read from LiveFlags.KEYS`);
    return keys.filter((key) => !held.has(key));
  };

  const all = [...PROFILES, ...DEVICE_PROFILES, ...TABLET_PROFILES, ...DEVSTATE_PROFILES];
  const profile = all.find((p) => p.name === (args.profile || 'phonedev'));
  if (!profile) throw new Error(`leakcheck: no size named ${args.profile}`);

  const lua = await Lua.create({ sandbox: false, libraries: 'all' });
  lua.gcStop(); // as uigate.mjs: the wasm collector can fault while Luau code runs
  lua.globals.set(
    'print',
    lua.createFunction(() => {}),
  );
  const hostLoad = lua.createFunction((kind, key, env) => {
    const file = String(key);
    if (String(kind) === 'asset') return lua.load(jsonToLuau(fs.readFileSync(file, 'utf8')), { name: path.basename(file) });
    let source = fs.readFileSync(file, 'utf8');
    if (file.endsWith('.json')) source = jsonToLuau(source);
    return lua.load(source, { name: path.relative(gameRoot, file).split(path.sep).join('/'), environment: env });
  });
  const tree = buildTree(path.join(gameRoot, 'default.project.json'));
  const world = lua.load(fs.readFileSync(path.join(here, 'world-shim.luau'), 'utf8'), { name: 'world-shim' }).call(tree, hostLoad)[0];
  const ui = lua
    .load(fs.readFileSync(path.join(here, 'ui-shim.luau'), 'utf8'), { name: 'ui-shim' })
    .call(world, { width: profile.width, height: profile.height, touch: profile.touch, inset: profile.inset, sideInset: profile.sideInset })[0];
  const env = world.rawGet('internals').rawGet('env');
  const scenes = lua.load(fs.readFileSync(path.join(here, 'uigate-scenes.luau'), 'utf8'), { name: 'uigate-scenes', environment: env }).call(ui)[0];
  const helpers = scenes.rawGet('helpers').call()[0];
  const sceneFolder = path.join(here, 'uigate-scenes');
  for (const name of fs.readdirSync(sceneFolder).filter((n) => n.endsWith('.luau')).sort((a, b) => (a < b ? -1 : a > b ? 1 : 0))) {
    const entry = lua.load(fs.readFileSync(path.join(sceneFolder, name), 'utf8'), { name: `uigate-scenes/${name}`, environment: env }).call(helpers)[0];
    scenes.rawGet('add').call(`uigate-scenes/${name}`, entry);
  }
  const fn = (name) => ui.rawGet(name);
  // (issue 5128) a setup or a round that waits for good did nothing after its wait: no leak seen there is no pass
  let stuck = '';
  const run = (f, settle) => {
    const at = String(fn('run').call(f, settle)[0]);
    if (at !== '') stuck += `       never finished, it still waits at: ${at.trim().split('\n').slice(0, 4).join(' | ')}\n`;
  };
  const takeErrors = () => String(fn('takeErrors').call()[0]);
  const exec = (source) => lua.load(source, { name: 'leakcheck', environment: env }).call();
  for (const flag of args.plain ? [] : devSwitches()) {
    exec(`local r = game:GetService("ReplicatedStorage") r:SetAttribute("LiveFlag_${flag}", true) r:SetAttribute("UIGatePin_${flag}", true)`);
  }
  exec('game:GetService("ReplicatedStorage"):SetAttribute("LiveFlagsRead", true)');
  ui.rawSet('leakWhere', true); // every connection, waiting thread and instance remembers the game line that made it
  run(scenes.rawGet('setup'), 3);
  run(scenes.rawGet('close'), 0.6);
  takeErrors();

  let collecting = 0;
  const collect = () => {
    const t0 = performance.now();
    lua.gcRestart();
    lua.gcCollect();
    lua.gcStop();
    collecting += performance.now() - t0;
  };
  const KEYS = ['instances', 'held', 'connections', 'threads', 'tweens'];
  const read = () => {
    collect();
    const [instances, held, connections, threads, tweens] = fn('leakCount').call().map(Number);
    return { instances, held, connections, threads, tweens };
  };
  const count = (base) => {
    fn('advance').call(SETTLE, 1);
    let now = read();
    if (base && now.threads > base.threads) {
      fn('advance').call(SETTLE_LONG, 5);
      now = read();
    }
    return now;
  };

  // the cases: leakcheck.luau's own, or gate scenes opened and closed
  const cases = new Map();
  if (args.scenes) {
    const pattern = new RegExp(args.scenes);
    const open = scenes.rawGet('open');
    const advance = fn('advance');
    // the scene's own code (its switches, its data, its window), a short look, every window shut, a short rest; the
    // gate's full close step (uigate-scenes.luau, 1.5 s of real time in dev's state) runs once, after the last round.
    // A scene that keeps what it made for its own close (RewardBurst's closers) reads as a leak here: not for a sweep.
    const make = lua.load(
      'local open, ui, advance, name = ... return function() open(name) advance(0.3) ui().closeAll() advance(0.2) end',
      { name: 'leakcheck-scene' },
    );
    const uiOf = lua.load('local h = ... return function() return h.UI end', { name: 'leakcheck-ui' }).call(helpers)[0];
    for (const name of scenes.rawGet('names').toArray().map(String)) {
      if (pattern.test(name)) cases.set(name, { name, round: make.call(open, uiOf, advance, name)[0] });
    }
  } else {
    const file = path.join(here, 'leakcheck.luau');
    const list = lua.load(fs.readFileSync(file, 'utf8'), { name: 'leakcheck.luau', environment: env }).call(ui, helpers, scenes)[0];
    const wanted = args.case;
    const pattern = wanted && wanted.startsWith('/') ? new RegExp(wanted.slice(1, wanted.lastIndexOf('/'))) : null;
    for (const entry of list.toArray()) {
      const name = String(entry.rawGet(1));
      const self = name.startsWith('SelfTest');
      if (args.selftest ? !self : self && !wanted) continue;
      if (wanted && !(pattern ? pattern.test(name) : wanted.split(',').includes(name))) continue;
      const read = (row) => {
        const cap = row.rawGet(4);
        return { name: String(row.rawGet(1)), setup: row.rawGet(2), round: row.rawGet(3), cap: cap == null ? null : Number(cap), self };
      };
      const windows = entry.rawGet(5);
      cases.set(name, windows == null ? read(entry) : { name, windows: windows.toArray().map(read) });
    }
  }

  const ready = performance.now() - born;
  // The build cap of a case: OVER when its dearest round built more than the cap, and a case with no cap fails too,
  // so a new case cannot come in unmeasured (the self test's own leaks carry none).
  const held = capsHold(args);
  const capOf = (item, built) => {
    const most = Math.max(...built);
    if (item.self && item.cap === null) return { over: false, most, note: '' };
    if (item.cap === null) {
      return { over: !args.scenes, most, note: args.scenes ? '' : `       no build cap: give this case one in leakcheck.luau (it builds ${most})\n` };
    }
    if (!held || most <= item.cap) return { over: false, most, note: '' };
    return {
      over: true,
      most,
      note:
        `       ${item.name} builds ${most} instances, its cap is ${item.cap} (${most - item.cap} over).` +
        ` Build less, or raise the cap with the reason on the pull request (leakcheck.luau, "The build caps")\n`,
    };
  };
  // the gate's full close step takes 15 to 20 s in dev's state, so it runs before a worker's next case, not after its last
  let used = false;
  const tidy = () => {
    if (used) run(scenes.rawGet('close'), 0.6);
    used = true;
    takeErrors();
  };
  // a Windows case: each window given its data, opened and closed once to warm up, then once counted
  const measure = (item, began) => {
    let text = '';
    let over = false;
    for (const window of item.windows) {
      run(window.setup, 0.5);
      run(window.round, 0);
      takeErrors();
      collect();
      const made0 = Number(ui.rawGet('made'));
      run(window.round, 0);
      const cap = capOf(window, [Number(ui.rawGet('made')) - made0]);
      const errors = takeErrors();
      // a window that did not open built nothing: that is no pass
      const shut = errors.includes('did not open');
      if (cap.over || shut) over = true;
      text += `${cap.over || shut ? 'OVER' : 'ok  '} ${`${item.name} ${window.name}`.padEnd(22)} builds ${cap.most} an open (cap ${window.cap ?? 'none'})\n${cap.note}`;
      if (shut) text += `       ${window.name} did not open: its scene in leakcheck.luau no longer gives it what it needs\n`;
      if (errors !== '' && args.verbose) text += `       errors: ${errors.replace(/\0/g, ' ').slice(0, 600)}\n`;
    }
    if (args.verbose) text += `       took ${((performance.now() - began) / 1000).toFixed(1)} s\n`;
    return { leak: false, over, text };
  };
  const one = (item) => {
    const began = performance.now();
    tidy();
    if (item.windows) return measure(item, began);
    if (item.setup) run(item.setup, 1.5);
    for (let i = 0; i < WARM; i++) run(item.round, 0);
    const errors0 = takeErrors();
    const before = count(null);
    fn('leakMark').call();
    const times = [];
    const built = [];
    const half = Math.floor(rounds / 2);
    let middle = before;
    for (let i = 0; i < rounds; i++) {
      if (i === half && half > 0) middle = count(before);
      // a collection before each timed round: the game keeps weak lists (every outline TextInk follows) that only a
      // collection empties, and walking the garbage in them would read as a round that slows down
      collect();
      const made0 = Number(ui.rawGet('made'));
      const t0 = performance.now();
      run(item.round, 0);
      times.push(performance.now() - t0);
      built.push(Number(ui.rawGet('made')) - made0);
    }
    const after = count(before);
    // a leak grows in both halves of the rounds; something built once, late, and kept grows in one
    const grew = KEYS.filter((key) => after[key] > middle[key] && (half === 0 || middle[key] > before[key]));
    const mean = (list) => list.reduce((a, b) => a + b, 0) / list.length;
    const part = Math.min(5, Math.ceil(rounds / 2));
    const early = mean(times.slice(0, part));
    const late = mean(times.slice(-part));
    const cap = capOf(item, built);
    let text =
      `${grew.length > 0 ? 'LEAK' : cap.over ? 'OVER' : 'ok  '} ${item.name.padEnd(22)} ` +
      KEYS.map((key) => `${key} ${after[key] - before[key] >= 0 ? '+' : ''}${after[key] - before[key]}`).join('  ') +
      `  builds ${mean(built.slice(0, part)).toFixed(0)} -> ${mean(built.slice(-part)).toFixed(0)} a round` +
      (item.cap === null ? '' : ` (cap ${item.cap})`) +
      `  ${early.toFixed(0)} -> ${late.toFixed(0)} ms\n${cap.note}`;
    if (grew.length > 0) {
      const what = String(fn('leakNew').call(args.verbose ? 60 : 12)[0]);
      for (const row of what.split('\n').filter(Boolean)) {
        const [kind, n, where] = row.split('\t');
        text += `       ${kind.padEnd(10)} ${String(n).padStart(5)}  ${where}\n`;
      }
    }
    const errors = errors0 + takeErrors();
    if (errors !== '' && args.verbose) text += `       errors: ${errors.replace(/\0/g, ' ').slice(0, 600)}\n`;
    if (args.verbose) {
      const secs = (ms) => (ms / 1000).toFixed(1);
      text += `       took ${secs(performance.now() - began)} s; this worker: ready in ${secs(ready)} s, collections ${secs(collecting)} s so far\n`;
    }
    return { leak: grew.length > 0, over: cap.over, text };
  };

  process.on('message', (message) => {
    if (message.type === 'exit') process.exit(0);
    if (message.type === 'run') {
      const result = one(cases.get(message.name));
      if (stuck !== '') result.text += `STUCK ${message.name}\n${stuck}`;
      process.send({ type: 'done', name: message.name, leak: result.leak, over: result.over, stuck: stuck !== '', text: result.text });
      stuck = '';
    }
  });
  process.send({ type: 'ready', names: [...cases.keys()] });
}
