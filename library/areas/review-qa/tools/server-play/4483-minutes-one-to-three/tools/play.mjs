import fs from 'node:fs'; import path from 'node:path'; import { pathToFileURL } from 'node:url';
const here = process.cwd(); const imp = (f) => import(pathToFileURL(path.join(here, f)).href);
const { Lua } = await import('@luau-rs/luau');
const { buildTree, jsonToLuau } = await imp('rojo-tree.mjs'); const { switchKeys } = await imp('switch-list.mjs');
const gameRoot = path.resolve(here, '..', '..');
const [,, script, out, args = '', total = '200'] = process.argv; fs.mkdirSync(out + '/scenes', { recursive: true });
const list = (k) => (process.env[k] ?? '').split(',').filter(Boolean);
const [W, H] = (process.env.SIZE ?? '844x390').split('x').map(Number);
const tree = buildTree(path.join(gameRoot, 'default.project.json'));
const read = (f) => fs.readFileSync(path.join(here, f), 'utf8');
const held = new Set(fs.readFileSync(path.join(gameRoot, 'tools/opencloud/dev-switch-hold.txt'), 'utf8').split('\n').map((l) => l.replace(/#.*/, '').trim()).filter(Boolean));
const switches = new Set(switchKeys(gameRoot, 'play').filter((k) => !held.has(k)));
for (const k of list('ON')) switches.add(k); for (const k of list('OFF')) switches.delete(k);
const lua = await Lua.create({ sandbox: false, libraries: 'all' }); lua.gcStop();
const say = (...p) => console.log(p.map(String).join(' '));
lua.globals.set('print', lua.createFunction((...p) => { say(...p); }));
const hostLoad = lua.createFunction((kind, key, env) => {
  const file = String(key);
  if (String(kind) === 'asset') return lua.load(jsonToLuau(fs.readFileSync(file, 'utf8')), { name: path.basename(file) });
  let s = fs.readFileSync(file.endsWith('Services/DataService.luau') ? '/tmp/w/DataService.stub.luau' : file, 'utf8');
  if (file.endsWith('ScrubController.luau')) s = s.replace('\tif RunService:IsStudio() then', '\tif true then').replace('\tif v.step == "dry" then\n\t\tScrubController.dryDone', `\tprint("   stage", v.stage, v.step, v.rinsing, #v.later)
\tif v.rinsing then task.spawn(function() for _ = 1, 200 do if visit ~= v or not v.rinsing then break end local puff for _, x in v.suds do if not v.popped[x] and x.Parent then puff = x break end end if puff == nil then break end rinseAt(v, cat, puff:GetPivot().Position, Vector3.yAxis) task.wait(0.05) end print("   rinse out", v.stage, v.step, v.rinsing) end) return end
\tif v.stage == "fluffed" and v.step == nil then for _, b in {"Bow1"} do chooseBow(v, cat, next(v.bowButtons) and (function() for k, x in v.bowButtons do return if type(k) == "string" then k else x:GetAttribute("BowId") or x.Name end end)() or "red") end return end
\tif v.stage == "styled" and v.step == nil then ScrubController.snap(v) return end
\tif v.step == "dry" then\n\t\tScrubController.dryDone`);
  if (file.endsWith('GuideService.luau')) s = s.replace('if select("#", ...) > 0 then', 'if false then');
  if (file.endsWith('.json')) s = jsonToLuau(s);
  return lua.load(s, { name: path.relative(gameRoot, file).split(path.sep).join('/'), environment: env });
});
const world = lua.load(read('world-shim.luau'), { name: 'world-shim' }).call(tree, hostLoad)[0];
const ui = lua.load(read('ui-shim.luau'), { name: 'ui-shim' }).call(world, { width: W, height: H, touch: true, inset: 58, sideInset: Number(process.env.SIDE ?? 0) })[0];
const env = world.rawGet('internals').rawGet('env');
env.rawSet('ARGS', args); env.rawSet('print', lua.createFunction((...p) => { say(...p); }));
env.rawSet('SAVEFILE', lua.createFunction((name, ui, world) => { const n = String(name); fs.writeFileSync(`${out}/scenes/La06-${n}.json`, '[' + String(ui).split('\n').filter(Boolean).join(',') + ']'); fs.writeFileSync(`${out}/${n}.world.json`, String(world)); }));
if (process.env.NORAY !== '0') env.rawSet('NORAY', true);
for (const f of switches) lua.load(`local r = game:GetService("ReplicatedStorage") r:SetAttribute("LiveFlag_${f}", true)`, { environment: env }).call();
lua.gcRestart();
const f = lua.load(fs.readFileSync(script, 'utf8'), { name: path.basename(script), environment: env });
const w = lua.load('local f,a = ... return function() local ok,e = xpcall(f, function(m) return tostring(m) .. "\\n" .. debug.traceback() end, a) if not ok then print("SCRIPT ERROR " .. e) end DONE = true end', { environment: env }).call(f, ui)[0];
const t0 = Date.now(); const seen = new Map();
const flush = () => { const e = String(ui.rawGet('takeErrors').call()[0] ?? ''); if (e) for (const l of e.split('\0\0')) { const k = l.replace(/\d+/g, '#').slice(0, 120); const n = (seen.get(k) ?? 0) + 1; seen.set(k, n); if (n <= 1) console.log('ERR', l.slice(0, Number(process.env.ERRLEN ?? 300))); } };
ui.rawGet('run').call(w, 0.1); flush();
for (let t = 0; t < Number(total) && env.rawGet('DONE') == null; t += 1) { ui.rawGet('advance').call(1, Number(process.env.FRAME ?? 0.05)); flush(); if (process.env.TICK) console.log('tick', t, ((Date.now() - t0) / 1000).toFixed(0)); }
console.log(`(${((Date.now() - t0) / 1000).toFixed(0)} s real) done=${env.rawGet('DONE')}`);
