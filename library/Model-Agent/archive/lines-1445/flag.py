#!/usr/bin/env python3
"""Flag lines that are not short plain words (issue 1445). flag.py lines.tsv > flagged.tsv"""
import re, sys, collections
def syll(w):
    w = w.lower()
    w = re.sub(r"'s$|'", '', w)
    if len(w) <= 3: return 1
    w2 = re.sub(r'(?:[^laeiouy]es|ed|[^laeiouy]e)$', '', w)
    w2 = re.sub(r'^y', '', w2)
    return max(1, len(re.findall(r'[aeiouy]{1,2}', w2)))
seen = collections.OrderedDict()
for row in open(sys.argv[1], encoding='utf8'):
    f, n, kind, s = row.rstrip('\n').split('\t', 3)
    seen.setdefault(s, []).append(f'{f}:{n}')
out = []
for s, where in seen.items():
    plain = re.sub(r'\{[^}]*\}', 'N', s)
    plain = plain.replace('\\n', ' ')
    words = re.findall(r"[A-Za-z']+", plain)
    words = [w for w in words if w != 'N']
    if not words: continue
    sentences = max(1, len(re.findall(r'[.!?]+(?:\s|$)', plain)) or 1)
    sy = [syll(w) for w in words]
    grade = 0.39 * len(words) / sentences + 11.8 * sum(sy) / len(words) - 15.59
    hard = sorted({w.lower() for w, k in zip(words, sy) if (k >= 3 or len(w) >= 9) and not w[0].isupper()})
    hardcap = sorted({w for w, k in zip(words, sy) if (k >= 3 or len(w) >= 9) and w[0].isupper()})
    why = []
    if len(words) / sentences > 12: why.append(f'{len(words)//sentences} words a sentence')
    if len(plain) > 70: why.append(f'{len(plain)} letters')
    if hard: why.append('long words: ' + ', '.join(hard))
    if len(words) >= 5 and grade > 4.5: why.append(f'grade {grade:.1f}')
    if re.search(r'[;()]', plain): why.append('brackets or ;')
    out.append((s, where, why, hardcap, len(words)))
flagged = [o for o in out if o[2]]
print(f'# {len(out)} distinct lines, {len(flagged)} flagged', file=sys.stderr)
for s, where, why, hardcap, n in flagged:
    print('\t'.join([s, ' | '.join(why), where[0], str(len(where))]))
