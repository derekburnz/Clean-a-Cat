#!/usr/bin/env node
// Freeze check (issue 4542): no single frame of a join does so much that a slow device stands still.
//
//   node freezecheck.mjs [--verbose] [--on key,key] [--off key,key] [--state new|returning] [--selftest]
//
// Ads brought slow devices that stood still for over 15 seconds while joining (issue 4514), and every check here was
// green: the stand-in for Roblox named only the top piece of an arriving tree and no step of it ever took time. This
// one runs the game's own Main.client in a fresh client, every switch dev has on, as a new and as a returning player,
// with every piece named as Roblox does, and counts the work of each frame: every read, write or method call on an
// instance and every piece a GetDescendants or GetChildren hands out (ui-shim.luau, "The work count"). A count is the
// same on every machine to within a thousandth; the seconds beside it are this machine's and only information.
// Fails when the dearest frame does more than MOST, and names the files that did it.
//
// Over MOST? Look at the files it names. The usual causes: a DescendantAdded listener that walks GetDescendants (it
// runs for every piece already: shared/LookOnce), a long list done in one go (shared/FrameShare spreads it), a window
// built at the join instead of at its first open. Raise MOST only for something players get for it, with the reason
// on the pull request; lower it when the join gets cheaper.
//
// What it does not see: what the server's models and first remotes make the client do (the Workspace is bare and no
// server answers) and engine time (layout, drawing, pictures). --verbose lists every busy frame.
// --selftest turns the fixes of issue 4514 off one at a time (SELFTEST) and passes only when each goes over MOST.
//
// Then a wash's pay (issue 5192): the coins and all they count towards reach the client in one frame, with the photo's
// big print on the screen, and that frame may do no more than MOST_PAY. Over it? A shut window drew itself again for
// the news, or a button was laid out again with nothing changed: draw it when it opens, or when it differs.
// Read only: it changes no file. Exit code 1 on any failure.
import fs from 'node:fs';
import path from 'node:path';
import { fork } from 'node:child_process';
import { fileURLToPath } from 'node:url';

// the most looks and writes one frame of a join may do: main's dearest on 2026-12-28 (issue 4685) and a tenth more
const MOST = 300000;
// the most the frame a wash's pay lands in may do: about 5,000 on 2026-12-29 with
// payLight on, 42,700 without it
const MOST_PAY = 8000;
// a join that builds fewer pieces than this under the PlayerGui (about 10,000 on 2026-12-25) was not the whole UI
const FEWEST_PIECES = 5000;
const SELFTEST = ['lookOnce', 'inkSpread', 'joinBreath', 'lookSpread'];
const PAY_SELFTEST = 'payLight'; // off, the pay's frame goes over MOST_PAY
const JOIN_SECONDS = 5; // game time watched after Main.client starts
// what one look or write takes on the game's os.clock: 8 ms, a frame's part of a long job, is 4,000 of them
const WORK_SECONDS = 2e-6;

const here = path.dirname(fileURLToPath(import.meta.url));
const gameRoot = path.resolve(here, '..', '..');
const args = process.argv.slice(2);
const verbose = args.includes('--verbose');
const listArg = (name) => {
  const at = args.indexOf(name);
  return at >= 0 && args[at + 1] ? args[at + 1].split(',').map((s) => s.trim()).filter(Boolean) : [];
};

if (args.includes('--worker')) await worker();
else await lead();

async function lead() {
  const started = Date.now();
  const join = (state, off) => new Promise((resolve) => {
    const child = fork(fileURLToPath(import.meta.url), ['--worker', '--state', state, '--on', listArg('--on').join(','), '--off', off.join(',')], { stdio: 'inherit' });
    let result = null;
    child.on('message', (message) => { result = message; });
    child.on('close', () => resolve(result));
  });
  const took = () => `${((Date.now() - started) / 1000).toFixed(0)} s`;
  const n = (x) => x.toLocaleString('en-US');

  // reads one join: its dearest frame, and why the join is no proof of anything (null when it is)
  const readJoin = (result) => {
    if (result === null) return { broken: 'the join stopped with an error (above)' };
    const lines = result.out.split('\n');
    const frames = lines.filter((l) => l.startsWith('FRAME ')).map((l) => {
      const [, frame, work, built, ms, ...files] = l.split(' ');
      return { frame: Number(frame), work: Number(work), built: Number(built), ms: Number(ms), files };
    });
    const [, ended, pieces] = lines.find((l) => l.startsWith('JOINED ')).split(' ');
    const dearest = frames.reduce((a, b) => (b.work > a.work ? b : a), { frame: 0, work: 0, built: 0, ms: 0, files: [] });
    let broken = null;
    if (ended !== 'true') broken = 'Main.client did not come to its end in the stand-in for Roblox, so the join was not seen whole';
    else if (Number(pieces) < FEWEST_PIECES) broken = `only ${n(Number(pieces))} pieces under the PlayerGui, so the UI was not built`;
    const [, work, built, ms, ...files] = lines.find((l) => l.startsWith('PAY ')).split(' ');
    const pay = { work: Number(work), built: Number(built), ms: Number(ms), files };
    return { broken, pay, dearest, frames, errors: result.errors };
  };
  const show = ({ frame, work, built, ms, files }) =>
    `${frame === undefined ? "a wash's pay" : `frame ${frame}`} did ${n(work)} looks and writes and built ${n(built)} pieces (${(ms / 1000).toFixed(1)} s here); most by ${files.join(', ')}`;
  const tell = (name, seen) => {
    if (seen.frames === undefined) return;
    // a controller that stops with an error at its start does less than on a device: worth knowing, not a freeze
    if (seen.errors) console.log(`NOTE ${name}: an error was raised during the join: ${verbose ? `\n${seen.errors}` : seen.errors.split('\n').find((l) => l.includes(':'))}`);
    if (verbose) for (const f of seen.frames) console.log(`${name}: ${show(f)}`);
  };

  if (args.includes('--selftest')) {
    const results = await Promise.all([...SELFTEST, PAY_SELFTEST].map((key) => join('new', [key]).then(readJoin)));
    const paid = results.pop();
    let missed = 0;
    SELFTEST.forEach((key, i) => {
      const seen = results[i];
      tell(`${key} off`, seen);
      if (seen.broken || seen.dearest.work <= MOST) {
        missed += 1;
        console.error(`FAIL ${key} off: ${seen.broken ?? `${n(seen.dearest.work)} looks and writes in one frame, not over ${n(MOST)}`}`);
      }
    });
    tell(`${PAY_SELFTEST} off`, paid);
    if (paid.broken || paid.pay.work <= MOST_PAY) {
      missed += 1;
      console.error(`FAIL ${PAY_SELFTEST} off: ${paid.broken ?? `${n(paid.pay.work)} looks and writes in the frame of a wash's pay, not over ${n(MOST_PAY)}`}`);
    }
    if (missed > 0) {
      console.error(`Freeze check self test FAILED: ${missed} of ${SELFTEST.length + 1} old freezes went unseen (${took()}). A switch taken out of the code comes off the SELFTEST list; else MOST is too high to catch it.`);
      process.exit(1);
    }
    console.log(`Freeze check self test passed: with each of ${SELFTEST.join(', ')} off a frame goes over ${n(MOST)} (${results.map((r) => n(r.dearest.work)).join(', ')}), and with ${PAY_SELFTEST} off a wash's pay goes over ${n(MOST_PAY)} (${n(paid.pay.work)}; ${took()})`);
    process.exit(0);
  }

  const states = listArg('--state').length > 0 ? listArg('--state') : ['new', 'returning'];
  const results = await Promise.all(states.map((state) => join(state, listArg('--off')).then(readJoin)));
  let failed = 0;
  states.forEach((state, i) => {
    const seen = results[i];
    tell(state, seen);
    if (seen.broken) {
      failed += 1;
      console.error(`FAIL ${state} player: ${seen.broken}`);
    } else if (seen.dearest.work > MOST) {
      failed += 1;
      console.error(`FAIL ${state} player: ${show(seen.dearest)}. The most a frame of a join may do is ${n(MOST)}`);
    } else if (seen.pay.work > MOST_PAY) {
      failed += 1;
      console.error(`FAIL ${state} player: ${show(seen.pay)}. The most the frame of a wash's pay may do is ${n(MOST_PAY)}: the photo stands still on the screen meanwhile`);
    } else {
      console.log(`ok   ${state} player: ${show(seen.dearest)}`);
      console.log(`ok   ${state} player: ${show(seen.pay)}`);
    }
  });
  if (failed > 0) {
    console.error(`Freeze check FAILED: ${failed} of ${states.length} players (${took()}). So much in one frame stands a slow phone still; what to do is at the top of tools/cloudcheck/freezecheck.mjs.`);
    process.exit(1);
  }
  console.log(`Freeze check passed: no frame of a join does more than ${n(MOST)} looks and writes, and no wash's pay more than ${n(MOST_PAY)} (${took()})`);
}

async function worker() {
  const { Lua } = await import('@luau-rs/luau');
  const { buildTree, jsonToLuau } = await import('./rojo-tree.mjs');
  const { switchKeys } = await import('./switch-list.mjs');
  const read = (f) => fs.readFileSync(path.join(here, f), 'utf8');
  const held = new Set(
    fs.readFileSync(path.join(gameRoot, 'tools/opencloud/dev-switch-hold.txt'), 'utf8')
      .split('\n').map((l) => l.replace(/#.*/, '').trim()).filter(Boolean),
  );
  const switches = new Set(switchKeys(gameRoot, 'freezecheck').filter((k) => !held.has(k)));
  for (const k of listArg('--on')) switches.add(k);
  for (const k of listArg('--off')) switches.delete(k);

  const lua = await Lua.create({ sandbox: false, libraries: 'all' });
  lua.gcStop(); // run-tests.mjs: the wasm collector can fault on big states; and no weak list empties mid-count
  const hostLoad = lua.createFunction((kind, key, env) => {
    const file = String(key);
    if (String(kind) === 'asset') return lua.load(jsonToLuau(fs.readFileSync(file, 'utf8')), { name: path.basename(file) });
    let source = fs.readFileSync(file, 'utf8');
    if (file.endsWith('.json')) source = jsonToLuau(source);
    return lua.load(source, { name: path.relative(gameRoot, file).split(path.sep).join('/'), environment: env });
  });
  const tree = buildTree(path.join(gameRoot, 'default.project.json'));
  const world = lua.load(read('world-shim.luau'), { name: 'world-shim' }).call(tree, hostLoad)[0];
  const ui = lua.load(read('ui-shim.luau'), { name: 'ui-shim' }).call(world, { width: 844, height: 390, touch: true, inset: 58 })[0];
  const env = world.rawGet('internals').rawGet('env');
  // the server has read its switches before the client starts
  lua.load(
    `local r = game:GetService("ReplicatedStorage") for key in string.gmatch("${[...switches].join(' ')}", "%S+") do r:SetAttribute("LiveFlag_" .. key, true) end r:SetAttribute("LiveFlagsRead", true)`,
    { environment: env },
  ).call();
  // Main.client with its own `script`, as World.require gives a module its own
  const main = lua.load(
    'local load, file, base = ... local client = game:GetService("StarterPlayer").StarterPlayerScripts.Client'
      + ' return load("module", file, setmetatable({ script = client:FindFirstChildOfClass("LocalScript") }, { __index = base }))',
    { environment: env },
  ).call(hostLoad, path.join(gameRoot, 'src/client/Main.client.luau'), env)[0];
  ui.rawGet('countWork').call(WORK_SECONDS);
  const now = lua.createFunction(() => performance.now());
  const out = lua.load(read('freezecheck.luau'), { name: 'freezecheck', environment: env })
    .call(ui, listArg('--state')[0], main, JOIN_SECONDS, now)[0];
  const raised = String(ui.rawGet('takeErrors').call()[0] ?? '').split('\0').map((e) => e.trim()).filter(Boolean);
  const errors = [...new Set(raised)].join('\n').slice(0, 6000);
  process.send({ out: String(out), errors }, () => process.exit(0));
}
