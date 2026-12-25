#!/usr/bin/env node
// The line checks side by side, one process each: what CI's tests and tools/prepush.sh run.
//
//   node linechecks.mjs [--quick]
//
// The three runs of linecheck.mjs (--jointed, dev's switches, --motion) and the two short ones of seatcheck.mjs: the
// first three each fill one core for one to two minutes and
// share nothing, so in turn they took four minutes of every check run (2026-12-06) and side by side they take as long
// as the slowest. Each run's own lines are printed whole, in the same order as before, once all are done. Exit code 1
// when any of them failed. --quick leaves --motion out, as prepush.sh --quick always has.
//
// A run that hangs is stopped after LIMIT_MINUTES and fails by name, instead of using up the whole job.
import { spawn } from 'node:child_process';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

// 6 was too short on a slower machine: the owner's PC timed out here on 2026-12-06 with nothing hung (a cloud run
// takes about 3.5 minutes with the UI gate beside it). LINECHECK_LIMIT_MINUTES overrides it.
const LIMIT_MINUTES = Number(process.env.LINECHECK_LIMIT_MINUTES) > 0 ? Number(process.env.LINECHECK_LIMIT_MINUTES) : 15;
const here = path.dirname(fileURLToPath(import.meta.url));
const quick = process.argv.includes('--quick');
const runs = [
  { name: 'jointed customers (step one alone)', args: ['--jointed'] },
  { name: 'flat customers (as dev has them)', args: [] },
  { name: 'flat customers, every effect running', args: ['--motion'] },
  // (issue 4636) the owners waiting on the seats, with the clean cat gone in a puff and with it walking back to them
  { name: 'waiting owners on the seats', script: 'seatcheck.mjs', args: [] },
  { name: 'waiting owners on the seats, the cat walks back', script: 'seatcheck.mjs', args: ['--off', 'catPoof'] },
].filter((run) => !(quick && run.args.includes('--motion')));

const started = Date.now();
const done = await Promise.all(
  runs.map(
    (run) =>
      new Promise((resolve) => {
        const child = spawn(process.execPath, [path.join(here, run.script ?? 'linecheck.mjs'), ...run.args], { stdio: ['ignore', 'pipe', 'pipe'] });
        let text = '';
        child.stdout.on('data', (chunk) => (text += chunk));
        child.stderr.on('data', (chunk) => (text += chunk));
        const limit = setTimeout(() => {
          text += `FAIL stopped after ${LIMIT_MINUTES} minutes\n`;
          child.kill('SIGKILL');
        }, LIMIT_MINUTES * 60000);
        child.on('error', (err) => {
          clearTimeout(limit);
          resolve({ run, code: 1, text: `${text}${err}\n` });
        });
        child.on('exit', (code) => {
          clearTimeout(limit);
          resolve({ run, code: code ?? 1, text });
        });
      }),
  ),
);
let failed = 0;
for (const { run, code, text } of done) {
  console.log(`== line check, ${run.name}`);
  process.stdout.write(text.endsWith('\n') || text === '' ? text : `${text}\n`);
  if (code !== 0) {
    failed += 1;
    console.log(`Line check, ${run.name}: FAILED (exit ${code})`);
  }
}
console.log(`${done.length} line checks ran side by side in ${((Date.now() - started) / 1000).toFixed(1)} s`);
process.exit(failed > 0 ? 1 : 0);
