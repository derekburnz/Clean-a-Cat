#!/usr/bin/env node
// uigate-switch-test: a UI gate scene file can no longer leak a switch into the scene files after it (issue 2855).
//
//   node uigate-switch-test.mjs
//
// Runs the real gate on the desktop size with three probe scene files in place of uigate-scenes/ (UIGATE_SCENE_DIR),
// after the scene SettingsGrid of uigate-scenes.luau, which turns settingsGrid on and leaves it on (issue 3822: that
// file's own list is put back before the first scene file too):
//   A_Leak.luau   must see settingsGrid off; turns the switch uigateProbe on in its first scene and leaves it on; its second scene must still
//                 see it on (scenes in one file share their switches)
//   B_Check.luau  must see it off again (uigate.mjs put back what A found), turns on uigateProbeTwo and turns off
//                 uigateProbeOff, which was on before any scene file ran
//   C_Check.luau  must see uigateProbeTwo gone and uigateProbeOff on again
// A probe that finds the wrong state raises an error, which the gate reports as an 'error' finding and fails on.
// It then runs once more with a probe that must fail, so a gate that stopped reporting scene errors can't pass this,
// and with D_Wait.luau, a scene that waits for something that never comes: it must fail too, by the line it waits on
// (issue 5128: such a scene passed, and nothing after its wait was checked).
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'uigate-switch-test-'));
const sceneDir = path.join(dir, 'scenes');
fs.mkdirSync(sceneDir);
const leakScenes = 'SettingsGrid,ProbeLeakOn,ProbeLeakSameFile,ProbeLeakCheckB,ProbeLeakCheckC';

const probe = (name, body) => `--!nocheck
local h = ...
local function on(key)
	return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. key) == true
end
local function want(key, value)
	if on(key) ~= value then
		error("uigate-switch-test: " .. key .. " should be " .. tostring(value) .. " in ${name}")
	end
end
return { scenes = { ${body} } }
`;

function write(files) {
  for (const file of fs.readdirSync(sceneDir)) fs.rmSync(path.join(sceneDir, file));
  for (const [file, text] of Object.entries(files)) fs.writeFileSync(path.join(sceneDir, file), text);
}

function gate(label, scenes = leakScenes) {
  const out = path.join(dir, 'out');
  const res = spawnSync(
    process.execPath,
    [path.join(here, 'uigate.mjs'), '--profile', 'desktop', '--scene', scenes, '--flag', 'uigateProbeOff', '--out', out],
    { env: { ...process.env, UIGATE_SCENE_DIR: sceneDir }, encoding: 'utf8' },
  );
  const text = `${res.stdout}${res.stderr}`;
  fs.rmSync(out, { recursive: true, force: true });
  return { status: res.status, text, label };
}

const leakFiles = {
  'A_Leak.luau': probe(
    'A_Leak',
    `{ "ProbeLeakOn", function() want("settingsGrid", false) want("uigateProbe", false) h.flag("uigateProbe", true) end },
	{ "ProbeLeakSameFile", function() want("uigateProbe", true) end }`,
  ),
  'B_Check.luau': probe(
    'B_Check',
    `{ "ProbeLeakCheckB", function()
		want("uigateProbe", false)
		want("uigateProbeOff", true)
		h.flag("uigateProbeTwo", true)
		h.flag("uigateProbeOff", false)
	end }`,
  ),
  'C_Check.luau': probe(
    'C_Check',
    `{ "ProbeLeakCheckC", function()
		want("uigateProbe", false)
		want("uigateProbeTwo", false)
		want("uigateProbeOff", true)
	end }`,
  ),
};

let failed = 0;
try {
  write(leakFiles);
  const pass = gate('switches put back between scene files and after uigate-scenes.luau');
  const ok = pass.status === 0 && !/uigate-switch-test:/.test(pass.text);
  console.log(`${ok ? 'ok  ' : 'FAIL'} ${pass.label}`);
  if (!ok) {
    failed++;
    console.log(pass.text);
  }

  // the same probes with C expecting the leak: the gate must fail on it
  write({
    ...leakFiles,
    'C_Check.luau': probe('C_Check', `{ "ProbeLeakCheckC", function() want("uigateProbeTwo", true) end }`),
    'D_Wait.luau': probe(
      'D_Wait',
      `{ "ProbeWait", function()
		game:GetService("ReplicatedStorage"):WaitForChild("NeverThere")
		error("after the wait", 0)
	end }`,
    ),
  });
  const fail = gate('a probe that finds the wrong state fails the gate', `${leakScenes},ProbeWait`);
  const caught = fail.status !== 0 && /uigateProbeTwo should be true/.test(fail.text);
  console.log(`${caught ? 'ok  ' : 'FAIL'} ${fail.label}`);
  if (!caught) {
    failed++;
    console.log(fail.text);
  }
  const waited = /desktop ProbeWait error: never finished.*D_Wait\.luau:12\b/.test(fail.text);
  console.log(`${waited ? 'ok  ' : 'FAIL'} a scene that waits for good fails the gate, by its line`);
  if (!waited) {
    failed++;
    console.log(fail.text);
  }

  // (issue 5244) a size that does not exist builds nothing: that is no pass
  const none = spawnSync(process.execPath, [path.join(here, 'uigate.mjs'), '--profile', 'nosuchsize'], { encoding: 'utf8' });
  const refused = none.status !== 0 && /no size named nosuchsize/.test(none.stderr);
  console.log(`${refused ? 'ok  ' : 'FAIL'} a size that does not exist fails the gate`);
  if (!refused) {
    failed++;
    console.log(`${none.stdout}${none.stderr}`);
  }
} finally {
  fs.rmSync(dir, { recursive: true, force: true });
}
if (failed > 0) {
  console.log(`uigate-switch-test: ${failed} failed`);
  process.exit(1);
}
console.log('uigate-switch-test: passed');
