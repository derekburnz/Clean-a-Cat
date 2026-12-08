# addflag.py <repo root> <key> '<what it does>' '<go-live line>'
# Adds an off-by-default live switch the issue 2246 way: two new files, no shared file touched.
#   games/clean-a-cat/src/shared/LiveFlagSwitches/<key>.luau   what it does, then return { default = "off" }
#   docs/growth/go-live/<key>.md                               its one go-live line (what it needs, when it may go live)
import os
import re
import sys
import textwrap

root, key, desc, golive = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
assert re.fullmatch(r'[A-Za-z0-9]+', key), 'a switch name is letters and digits only'
flags = os.path.join(root, 'games/clean-a-cat/src/shared/LiveFlags.luau')
assert f'"{key}"' not in open(flags).read(), f'{key} is already in the closed list in LiveFlags.luau'
switch = os.path.join(root, 'games/clean-a-cat/src/shared/LiveFlagSwitches', key + '.luau')
line = os.path.join(root, 'docs/growth/go-live', key + '.md')
for p in (switch, line):
    assert not os.path.exists(p), f'{p} exists already'
comment = textwrap.wrap(f'{key}: {desc}', 116)
with open(switch, 'w') as f:
    f.write('--!strict\n' + ''.join(f'-- {c}\n' for c in comment) + 'return { default = "off" }\n')
with open(line, 'w') as f:
    f.write(f'- `{key}` {golive}\n')
print(switch)
print(line)
