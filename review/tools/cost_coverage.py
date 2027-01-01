"""Which of the 81 converted actives appear in the cost facts of a run of tests/review_facts.nut, and with a mastery effect.

Run: python -I -X utf8 cost_coverage.py <run.txt>
"""
import os
import re
import sys

REVIEW = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
V = os.path.join(os.path.dirname(os.path.dirname(REVIEW)), 'vanilla_battle_brothers', 'scripts', 'skills', 'actives')
seen = {}
for m in re.finditer(r'FACT cost (.*) (\S+) (actives\.\S+) (AP.*)', open(sys.argv[1], encoding='utf-8').read()):
    seen.setdefault(m.group(3), {}).setdefault(m.group(1), {})[m.group(2)] = m.group(4)
missing, no_effect = [], []
for line in open(os.path.join(REVIEW, 'leads', 'replaced.tsv'), encoding='utf-8'):
    m = re.match(r'scripts/skills/actives/(\w+) :: onAfterUpdate', line)
    if not m:
        continue
    i = re.search(r'm\.ID = "([^"]+)"', open(os.path.join(V, m.group(1) + '.nut'), encoding='utf-8').read()).group(1)
    if i not in seen:
        missing.append(m.group(1))
    elif not any(v.get('none') != v.get('mastery') for v in seen[i].values()):
        no_effect.append(m.group(1))
print('converted, but not measured (%d): %s' % (len(missing), ', '.join(missing)))
print('measured, but a mastery changes nothing (%d): %s' % (len(no_effect), ', '.join(no_effect)))
