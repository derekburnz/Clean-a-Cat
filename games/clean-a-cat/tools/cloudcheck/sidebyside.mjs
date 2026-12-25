#!/usr/bin/env node
// Runs several checks of this folder at the same time and prints each one's lines whole, in the order given.
//
//   node sidebyside.mjs ringcheck.mjs stashcheck.mjs "playcheck.mjs --seed 2"
//
// Issue 4457: the pull request check took its short checks in turn while most of the machine's four cores stood idle.
// Every check still runs whole, whatever the others say. Exit code 1 when any of them failed, with its name last.
import { spawn } from 'node:child_process';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const checks = process.argv.slice(2);
if (checks.length === 0) {
  console.error('usage: node sidebyside.mjs <check.mjs> ["<check.mjs> --option"] ...');
  process.exit(2);
}
const started = Date.now();
const run = (line) => new Promise((resolve) => {
  const [file, ...args] = line.split(/\s+/);
  const child = spawn(process.execPath, [path.join(here, file), ...args], { cwd: here, stdio: ['ignore', 'pipe', 'pipe'] });
  const output = [];
  child.stdout.on('data', (chunk) => output.push(chunk));
  child.stderr.on('data', (chunk) => output.push(chunk));
  // a check that was killed (signal) has no exit code: that is a failure too
  child.on('close', (code) => resolve({ line, code: code ?? 1, printed: Buffer.concat(output).toString('utf8'), seconds: (Date.now() - started) / 1000 }));
});
const done = await Promise.all(checks.map(run));
for (const { line, code, printed, seconds } of done) {
  console.log(`== ${line} (${seconds.toFixed(0)} s)${code === 0 ? '' : ` FAILED, exit ${code}`}`);
  process.stdout.write(printed.endsWith('\n') || printed === '' ? printed : `${printed}\n`);
}
const failed = done.filter((d) => d.code !== 0).map((d) => d.line);
console.log(failed.length ? `FAILED: ${failed.join(', ')}` : `All ${done.length} passed`);
process.exitCode = failed.length ? 1 : 0;
