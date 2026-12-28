// modelpack (issue 4844): every model Rojo syncs as numbers, so that a check which starts the world many times
// (playcheck.mjs) reads the 1,111 files once. world-shim.luau (fromPack) makes the same instances from it as from the files.
//   nodes  8 byte numbers, a model's parts one after the other, each before its children: its look, its name, how many
//          children, what follows (1 a CFrame, 2 a world pivot, 4 a size), then those
//   code   compiled Luau that returns the looks (all that parts share: class, colour, material, attributes and so on, as
//          in the file) and the names
//   at     file -> where its model starts in nodes, in bytes
// A model with a tag stays out and is read from its file: a tag has to be told to CollectionService.
import fs from 'node:fs';
import { Lua } from '@luau-rs/luau';
import { jsonToLuau, walk } from './rojo-tree.mjs';

export async function packModels(tree) {
  const nodes = [];
  const at = new Map();
  const looks = new Map();
  const names = new Map();
  const numberOf = (map, key) => {
    if (!map.has(key)) map.set(key, map.size + 1);
    return map.get(key);
  };
  const frame = ({ position, orientation }) => nodes.push(...position, ...orientation[0], ...orientation[1], ...orientation[2]);
  const add = (data) => {
    const { name, children = [], properties = {}, ...rest } = data;
    const { CFrame, WorldPivotData, Size, ...same } = properties;
    const pivot = WorldPivotData?.OptionalCFrame;
    const look = numberOf(looks, JSON.stringify({ ...rest, properties: same }));
    nodes.push(look, numberOf(names, name ?? data.className ?? 'Folder'), children.length, (CFrame ? 1 : 0) + (pivot ? 2 : 0) + (Size ? 4 : 0));
    if (CFrame) frame(CFrame.CFrame);
    if (pivot) frame(pivot);
    if (Size) nodes.push(...Size);
    children.forEach(add);
  };
  for (const node of walk(tree)) {
    if (!node.json || !node.name.endsWith('.model')) continue;
    const text = fs.readFileSync(node.path, 'utf8');
    if (text.includes('"Tags"')) continue;
    at.set(node.path, nodes.length * 8);
    add(JSON.parse(text));
  }
  const lua = await Lua.create({ sandbox: false, libraries: 'all' });
  const code = lua.compile(jsonToLuau(`{"looks":[${[...looks.keys()].join(',')}],"names":${JSON.stringify([...names.keys()])}}`));
  const shared = new Float64Array(new SharedArrayBuffer(nodes.length * 8)); // the workers read one copy
  shared.set(nodes);
  return { nodes: shared, code, at };
}

// The pack as world-shim.luau takes it, and each packed model's place marked in the tree.
export function givePack(lua, tree, pack) {
  for (const node of walk(tree)) if (pack.at.has(node.path)) node.packed = pack.at.get(node.path);
  const bytes = new Uint8Array(pack.nodes.byteLength);
  bytes.set(new Uint8Array(pack.nodes.buffer));
  const table = lua.loadBytecode(pack.code, { name: 'modelpack' }).call()[0];
  table.rawSet('nodes', lua.createBuffer(bytes));
  table.rawSet('made', lua.createTable());
  return table;
}
