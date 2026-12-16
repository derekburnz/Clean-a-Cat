// navcrawl: the UI navigation crawler (issue 2714). It starts the real UI in the UI gate's fake Roblox with every
// switch dev has on, runs crawl.luau (taps every HUD button and every button in every window) and prints the map.
// It runs from here and reads the gate's own files in games/clean-a-cat/tools/cloudcheck (run `npm ci` there once):
//   W=667 H=375 node library/areas/review-qa/tools/navcrawl/navcrawl.mjs > /tmp/nav-667x375.txt
// W and H are the screen (default 844 x 390), TOUCH=0 is a mouse, an argument names another crawl file.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
const self = path.dirname(fileURLToPath(import.meta.url));
const here = process.env.CLOUDCHECK || path.resolve(self, '../../../../../games/clean-a-cat/tools/cloudcheck');
const from = (f) => import(pathToFileURL(path.join(here, f)).href);
// The Luau package is import-only, so find its entry file in the gate's node_modules by hand.
const pkgDir = path.join(here, 'node_modules', '@luau-rs', 'luau');
const pkg = JSON.parse(fs.readFileSync(path.join(pkgDir, 'package.json'), 'utf8'));
const dot = pkg.exports?.['.'] ?? pkg.exports ?? pkg.module ?? pkg.main;
const entry = typeof dot === 'string' ? dot : (dot.import?.default ?? dot.import ?? dot.default);
const { Lua } = await import(pathToFileURL(path.join(pkgDir, entry)).href);
const { buildTree, jsonToLuau } = await from('rojo-tree.mjs');
const { switchKeys } = await from('switch-list.mjs');
const gameRoot = path.resolve(here, '..', '..');
const W = Number(process.env.W || 844), H = Number(process.env.H || 390), TOUCH = process.env.TOUCH !== '0';
const tree = buildTree(path.join(gameRoot, 'default.project.json'));
const read = (f) => fs.readFileSync(path.join(here, f), 'utf8');
function devSwitches() {
  const keys = switchKeys(gameRoot, 'navcrawl');
  const held = new Set(fs.readFileSync(path.join(gameRoot, 'tools/opencloud/dev-switch-hold.txt'), 'utf8').split('\n').map((l) => l.replace(/#.*/, '').trim()).filter(Boolean));
  return keys.filter((k) => !held.has(k));
}
const lua = await Lua.create({ sandbox: false, libraries: 'all' });
lua.gcStop();
lua.globals.set('print', lua.createFunction(() => {}));
const hostLoad = lua.createFunction((kind, key, env) => {
  const file = String(key);
  if (String(kind) === 'asset') return lua.load(jsonToLuau(fs.readFileSync(file, 'utf8')), { name: path.basename(file) });
  let source = fs.readFileSync(file, 'utf8');
  if (file.endsWith('.json')) source = jsonToLuau(source);
  return lua.load(source, { name: path.relative(gameRoot, file), environment: env });
});
const world = lua.load(read('world-shim.luau'), { name: 'world-shim' }).call(tree, hostLoad)[0];
const ui = lua.load(read('ui-shim.luau'), { name: 'ui-shim' }).call(world, { width: W, height: H, touch: TOUCH, inset: 58 })[0];
const env = world.rawGet('internals').rawGet('env');
const scenes = lua.load(read('uigate-scenes.luau'), { name: 'uigate-scenes', environment: env }).call(ui)[0];
const helpers = scenes.rawGet('helpers').call()[0];
for (const flag of devSwitches()) {
  lua.load(`local r = game:GetService("ReplicatedStorage") r:SetAttribute("LiveFlag_${flag}", true) r:SetAttribute("UIGatePin_${flag}", true)`, { environment: env }).call();
}
const run = (f, s) => ui.rawGet('run').call(f, s);
run(scenes.rawGet('setup'), 3);
run(scenes.rawGet('close'), 0.6);
lua.gcRestart();
const crawl = lua.load(fs.readFileSync(process.argv[2] || path.join(self, 'crawl.luau'), 'utf8'), { name: 'crawl', environment: env });
let out = '';
const wrapped = lua.load('local f, a, b = ... return function() local ok, r = pcall(f, a, b) OUT = if ok then r else "CRAWL ERROR " .. tostring(r) end', { environment: env }).call(crawl, helpers, ui)[0];
run(wrapped, 1);
out = String(env.rawGet('OUT'));
const errs = String(ui.rawGet('takeErrors').call()[0]);
console.log(out);
if (errs) console.error('ERRORS:', errs.replace(/\0/g, ' | ').slice(0, 3000));
