"""Compares the FACT lines of two runs of tests/review_facts.nut (with MV and the vanilla baseline).

Run: python -I -X utf8 compare_facts.py <mv run.txt> <baseline run.txt> [--max N]
Prints the number of equal lines per group and every line that differs. Lists ("name #0: a b c") are compared entry by entry.
"""
import re
import sys

args = sys.argv[1:]
limit = 60
if '--max' in args:
    i = args.index('--max')
    limit = int(args[i + 1])
    del args[i:i + 2]


def load(path):
    ret = {}
    for line in open(path, encoding='utf-8', errors='replace'):
        m = re.search(r'FACT (.*)$', line.rstrip())
        if not m:
            continue
        text = m.group(1)
        if text.startswith('cost '):
            # cost <file or label> <none|mastery> <skill id> AP.. F.. R.. D..
            key, value = re.match(r'(cost .*? \S+) (AP\S+ F\S+ R\S+ D\S+)$', text).groups()
        else:
            key, _, value = text.partition(': ')
        n = 0
        base = key
        while key in ret:   # the same key twice
            n += 1
            key = '%s (%d)' % (base, n)
        ret[key] = value
    return ret


a, b = load(args[0]), load(args[1])
groups, shown = {}, 0
for key in sorted(set(a) | set(b)):
    group = 'cost' if key.startswith('cost ') else re.sub(r' #\d+$', '', key)
    same = a.get(key) == b.get(key)
    g = groups.setdefault(group, [0, 0])
    g[0 if same else 1] += 1
    if same:
        continue
    shown += 1
    if shown > limit:
        continue
    if key in a and key in b and ' #' in key:
        x, y = a[key].split(' '), b[key].split(' ')
        diffs = ['[%d] MV %s | vanilla %s' % (i, p, q) for i, (p, q) in enumerate(zip(x, y)) if p != q]
        print('DIFF %s: %d of %d entries, e.g. %s' % (key, len(diffs), len(x), '; '.join(diffs[:3])))
    else:
        print('DIFF %s\n     MV      %s\n     vanilla %s' % (key, a.get(key, '(missing)'), b.get(key, '(missing)')))
print('\ngroup: equal lines, different lines')
for g, (same, diff) in sorted(groups.items()):
    print('%-60s %5d %5d' % (g[:60], same, diff))
print('%d lines with MV, %d in the baseline' % (len(a), len(b)))
