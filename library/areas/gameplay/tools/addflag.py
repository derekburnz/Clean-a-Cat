import sys
p, key, desc = sys.argv[1], sys.argv[2], sys.argv[3]
s = open(p).read()
a = '\n}\n\nLiveFlags.OFF_BY_DEFAULT'
assert s.count(a) == 1
s = s.replace(a, f'\n\t"{key}", -- {desc}' + a)
a = '} :: { [string]: boolean }\n\n-- What a stored value means'
assert s.count(a) == 1
s = s.replace(a, f'\t{key} = true,\n' + a)
open(p, 'w').write(s)
