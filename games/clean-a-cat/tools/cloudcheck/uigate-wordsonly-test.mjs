#!/usr/bin/env node
// Test of the UI gate's `wordsonly` rule (issue 4242): made-up buttons, no game needed, under a second.
//   node uigate-wordsonly-test.mjs
// A button with words and no picture must be reported; the same button with a picture inside it, or beside it on
// the same row, must not; a sign with no letters (an X, a number) is its own picture. The allow list
// (uigate-wordsonly-allow.txt, issue 4263) is read as written and names a button by its path and words.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { allowedWords, checkScene, PROFILES, readWordsAllow } from './uigate-checks.mjs';

const profile = PROFILES[0];
const piece = (path, x, y, w, h, more = {}) => ({ gui: 'HUD', order: 1, path, class: 'Frame', x, y, w, h, depth: path.split('/').length, z: 1, ...more });
const words = (path, x, y, text) => piece(path, x, y, 80, 20, { class: 'TextLabel', text, ts: 16, font: 'FredokaOne', tc: '000000', ta: 1, tw: 60, th: 16, tx: 'Center', ty: 'Center' });
const picture = (path, x, y) => piece(path, x, y, 24, 24, { class: 'ImageLabel', image: true, imageT: 0, ic: 'ffffff' });
const button = (path, x, y) => piece(path, x, y, 120, 48, { class: 'TextButton', press: true, bg: 'ffffff', bgT: 0 });
const found = (nodes) =>
  checkScene(profile, { scene: 'Made', nodes, errors: [], jitter: [], loads: [], touchControls: [] }).filter((f) => f.check === 'wordsonly');

const row = 'HUD/Root/Card/Row';
const cases = [
  ['words and no picture is reported', 1, [button(`${row}/Hold/Claim`, 100, 100), words(`${row}/Hold/Claim/Label`, 120, 114, 'Claim all')]],
  ['a picture inside the button passes', 0, [button(`${row}/Hold/Claim`, 100, 100), words(`${row}/Hold/Claim/Label`, 130, 114, 'Claim all'), picture(`${row}/Hold/Claim/Icon`, 104, 112)]],
  ['a picture beside it on the same row passes', 0, [button(`${row}/Hold/Claim`, 100, 100), words(`${row}/Hold/Claim/Label`, 120, 114, 'Claim all'), picture(`${row}/Icon`, 60, 112)]],
  ['a picture far away on the same row does not count', 1, [button(`${row}/Hold/Claim`, 100, 100), words(`${row}/Hold/Claim/Label`, 120, 114, 'Claim all'), picture(`${row}/Icon`, 500, 112)]],
  ['a picture on another card does not count', 1, [button(`${row}/Hold/Claim`, 100, 100), words(`${row}/Hold/Claim/Label`, 120, 114, 'Claim all'), picture('HUD/Root/Other/Icon', 60, 112)]],
  ['a sign with no letters passes', 0, [button(`${row}/Hold/Close`, 100, 100), words(`${row}/Hold/Close/Label`, 120, 114, 'X')]],
  ['a number alone passes', 0, [button(`${row}/Hold/Buy`, 100, 100), words(`${row}/Hold/Buy/Label`, 120, 114, '250')]],
  ['words that take no press pass', 0, [piece(`${row}/Hold/Title`, 100, 100, 120, 48), words(`${row}/Hold/Title/Label`, 120, 114, 'Daily gifts')]],
];
let bad = 0;
for (const [name, want, nodes] of cases) {
  let got;
  try {
    got = found(nodes).length;
  } catch (err) {
    got = `error: ${err.message}`;
  }
  if (got !== want) {
    bad += 1;
    console.error(`wordsonly test FAILED: ${name}: ${got} finding(s), expected ${want}`);
  }
}
// (issue 4263) the allow list: `where "words" # reason`. A line names a button by a part of its path and its words
// (`*` for any run of letters); a line with no reason, or no quoted words, is refused.
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'wordsonly-'));
const allowFile = path.join(tmp, 'allow.txt');
fs.writeFileSync(allowFile, '# a comment\n\nGiveUpBar/GiveUp "Give up" # drawn arrow\n* "* Robux" # a price\n');
const allow = readWordsAllow(allowFile);
const allowCases = [
  ['a line is read with its reason', allow.length === 2 && allow[0].reason === 'drawn arrow'],
  ['a button named by path and words is allowed', Boolean(allowedWords('GiveUpBar/GiveUp', 'Give up', allow))],
  ['the same words on another button are not', !allowedWords('HUD/Root/Shop/Card/GiveUp2', 'Give up', allow)],
  ['other words on the named button are not', !allowedWords('GiveUpBar/GiveUp', 'Sure?', allow)],
  ['a star stands for any run of letters', Boolean(allowedWords('HUD/Root/Shop/Buy', '599 Robux', allow))],
  ['the words must match whole', !allowedWords('HUD/Root/Shop/Buy', '599 Robux now', allow)],
  ['a dot in the words is a dot, not any letter', !allowedWords('X', 'aXb', [{ where: '*', words: readWordsAllowLine(tmp, '* "a.b" # r').words, reason: 'r' }])],
  ['a line with no reason is refused', throws(() => readWordsAllowLine(tmp, 'Shop "Buy"'))],
  ['a line with no quoted words is refused', throws(() => readWordsAllowLine(tmp, 'Shop Buy # why'))],
];
function readWordsAllowLine(dir, line) {
  const file = path.join(dir, 'one.txt');
  fs.writeFileSync(file, `${line}\n`);
  return readWordsAllow(file)[0];
}
function throws(fn) {
  try {
    fn();
    return false;
  } catch {
    return true;
  }
}
for (const [name, ok] of allowCases) {
  if (!ok) {
    bad += 1;
    console.error(`wordsonly test FAILED: allow list: ${name}`);
  }
}
fs.rmSync(tmp, { recursive: true, force: true });
if (bad > 0) process.exit(1);
console.log(`wordsonly test passed (${cases.length + allowCases.length} cases).`);
