// Every live switch key in LiveFlags.KEYS order (issue 2246): the closed KEYS list in src/shared/LiveFlags.luau first,
// then one switch per file in src/shared/LiveFlagSwitches/ in name order, the same rule LiveFlags.luau follows at run
// time and tools/opencloud/switch-list.sh prints. `what` names the caller in an error.
import fs from 'node:fs';
import path from 'node:path';

export function switchKeys(gameRoot, what) {
  const shared = path.join(gameRoot, 'src', 'shared');
  const flagsFile = fs.readFileSync(path.join(shared, 'LiveFlags.luau'), 'utf8');
  const list = /\nLiveFlags\.KEYS = \{\n([\s\S]*?)\n\}/.exec(flagsFile);
  if (!list) throw new Error(`${what}: LiveFlags.KEYS not found`);
  const keys = [...list[1].matchAll(/^\s*"([A-Za-z0-9]+)"/gm)].map((m) => m[1]);
  const folder = path.join(shared, 'LiveFlagSwitches');
  if (fs.existsSync(folder)) {
    const names = fs
      .readdirSync(folder)
      .filter((name) => name.endsWith('.luau'))
      .map((name) => name.slice(0, -'.luau'.length))
      .sort((a, b) => (a < b ? -1 : a > b ? 1 : 0));
    keys.push(...names);
  }
  return keys;
}
