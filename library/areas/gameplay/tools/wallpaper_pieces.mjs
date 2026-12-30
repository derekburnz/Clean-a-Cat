#!/usr/bin/env node
// The pattern pieces of every pattern look on given walls, from the game's own WallPatternRules (for wallpaper_sheet.py).
//
//   node wallpaper_pieces.mjs < walls.json > pieces.json
//
// In: [[min x,y,z, max x,y,z], ...], the plot's shell walls in its pivot frame. Out: { look: { wall: [r,g,b],
// pieces: [{ at, size, right, up, color, round }] } }, colours 0 to 1. Needs `npm ci` in tools/cloudcheck.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const gameRoot = path.resolve(here, '../../../../games/clean-a-cat');
const cloud = path.join(gameRoot, 'tools/cloudcheck');
const luau = path.join(cloud, 'node_modules/@luau-rs/luau');
const entry = JSON.parse(fs.readFileSync(path.join(luau, 'package.json'), 'utf8')).exports['.'];
const { Lua } = await import(pathToFileURL(path.join(luau, entry.node?.import ?? entry.import?.default ?? entry.import ?? entry.default)).href);
const { buildTree, jsonToLuau } = await import(pathToFileURL(path.join(cloud, 'rojo-tree.mjs')).href);

const tree = buildTree(path.join(gameRoot, 'default.project.json'));
const read = (f) => fs.readFileSync(path.join(cloud, f), 'utf8');
const lua = await Lua.create({ sandbox: false, libraries: 'all' });
lua.gcStop();
lua.globals.set('print', lua.createFunction((...parts) => console.error(parts.map(String).join(' '))));
const hostLoad = lua.createFunction((kind, key, env) => {
  const file = String(key);
  const text = fs.readFileSync(file, 'utf8');
  if (String(kind) === 'asset') return lua.load(jsonToLuau(text), { name: path.basename(file) });
  return lua.load(file.endsWith('.json') ? jsonToLuau(text) : text, { name: path.relative(gameRoot, file), environment: env });
});
const world = lua.load(read('world-shim.luau'), { name: 'world-shim' }).call(tree, hostLoad)[0];
const ui = lua.load(read('ui-shim.luau'), { name: 'ui-shim' }).call(world, { width: 844, height: 390, touch: true, inset: 58 })[0];
const env = world.rawGet('internals').rawGet('env');
const walls = JSON.parse(fs.readFileSync(0, 'utf8'));
const out = lua.load(`
local UIShim = ...
local need = function(name) return UIShim.require("ReplicatedStorage.Shared." .. name) end
local Pattern, Inside, Outside, Looks = need("WallPatternRules"), need("ThemeInsideRules"), need("ThemeOutsideRules"), need("PatternLookRules")
local walls = {${walls.map((w) => `{min=Vector3.new(${w.slice(0, 3)}),max=Vector3.new(${w.slice(3)})}`).join(',')}}
local shell = Outside.shell(walls)
local inners = {}
for _, wall in walls do
	local inner = Inside.inner(wall, shell)
	if inner then table.insert(inners, inner) end
end
local room = Inside.room(inners)
local function v(p) return string.format("[%.4f,%.4f,%.4f]", p.X, p.Y, p.Z) end
local function c(p) return string.format("[%.4f,%.4f,%.4f]", p.R, p.G, p.B) end
local all = {}
for _, look in Looks.LOOKS do
	local list = {}
	for _, p in Pattern.pieces(look.id, inners, room, {}, true) do
		table.insert(list, string.format('{"at":%s,"size":%s,"right":%s,"up":%s,"color":%s,"round":%s}', v(p.at), v(p.size), v(p.right), v(p.up), c(p.color), tostring(p.round == true)))
	end
	table.insert(all, string.format('"%s":{"wall":%s,"pieces":[%s]}', look.id, c(Inside.wallColor(look.id)), table.concat(list, ",")))
end
return "{" .. table.concat(all, ",") .. "}"
`, { name: 'pieces', environment: env }).call(ui)[0];
process.stdout.write(String(out));
