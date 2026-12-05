#!/usr/bin/env python3
"""Collect player facing lines from the Luau source (issue 1445).
collect.py <src folder> > lines.tsv   (file, line number, kind, text)"""
import os, re, sys
root = sys.argv[1]
SKIP_DIRS = ('Vendor',)
STR = re.compile(r'"((?:[^"\\\n]|\\.)*)"|`((?:[^`\\]|\\.)*)`')
NOT_TEXT_CALL = re.compile(r'(WaitForChild|FindFirstChild|GetAttribute|SetAttribute|GetAttributeChangedSignal|Instance\.new|GetService|IsA|flag|isOn|require|warn|error|assert|print|GetPropertyChangedSignal|fromHex|Telemetry\.\w+|string\.\w+|typeof|type)\s*\(\s*$')
def strip_comment(line):
    out, i, q = '', 0, None
    while i < len(line):
        c = line[i]
        if q:
            out += c
            if c == '\\': out += line[i+1:i+2]; i += 1
            elif c == q: q = None
        else:
            if c in '"`': q = c; out += c
            elif line.startswith('--', i): break
            else: out += c
        i += 1
    return out
rows = []
for d, dirs, files in os.walk(root):
    dirs[:] = [x for x in dirs if x not in SKIP_DIRS]
    for f in sorted(files):
        if not f.endswith('.luau'): continue
        p = os.path.join(d, f)
        for n, raw in enumerate(open(p, encoding='utf8'), 1):
            line = strip_comment(raw)
            for m in STR.finditer(line):
                s = m.group(1) if m.group(1) is not None else m.group(2)
                before = line[:m.start()]
                if NOT_TEXT_CALL.search(before): continue
                if not re.search(r'[A-Za-z]{2}', s): continue
                words = re.findall(r"[A-Za-z']+", re.sub(r'\{[^}]*\}', ' ', s))
                texty = bool(re.search(r'(\.Text\s*=|[Tt]ext\s*=|say\s*=|[Ss]ays|title\s*=|label\s*=|note\s*=|hint\s*=|line\s*=|words\s*=|Window\.(new|button)\(|toast|Toast|tip\s*=|desc\w*\s*=|name\s*=|return\s*$|return\s+if|then\s*$|else\s*$)', before))
                if len(words) >= 2 and (' ' in s.strip()):
                    kind = 'sentence'
                elif texty and len(words) >= 1 and re.match(r'^[A-Z]', s.strip()):
                    kind = 'word'
                else:
                    continue
                if re.fullmatch(r'[\w./:%-]+', s) and kind == 'sentence': continue
                rows.append((os.path.relpath(p, root), n, kind, s))
for r in rows:
    print('\t'.join(map(str, r)))
