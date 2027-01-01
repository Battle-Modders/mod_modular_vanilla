"""Checks that every `path:line` in a findings or report file exists in the frozen source.

Run: python -I -X utf8 check_citations.py <file.md> [--root <mod root>]
Paths may be relative to the mod, to src/ (mod_msu/...), to vanilla (scripts/...), or absolute. Exit 1 on a bad citation.
"""
import os
import re
import sys

REVIEW = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WS = os.path.dirname(os.path.dirname(REVIEW))
args = sys.argv[1:]
root = os.path.join(REVIEW, 'src', 'mod_modular_vanilla')
if '--root' in args:
    i = args.index('--root')
    root = args[i + 1]
    del args[i:i + 2]
roots = [root, os.path.join(REVIEW, 'src'), os.path.join(WS, 'vanilla_battle_brothers'), WS]
text = open(args[0], encoding='utf-8').read()
seen, bad = 0, 0
for m in re.finditer(r'((?:[A-Za-z]:)?[\w!./\\-]+\.(?:nut|js|css|md|json)):(\d+)(?:-(\d+))?', text):
    path, last = m.group(1).replace('\\', '/'), int(m.group(3) or m.group(2))
    hits = [p for p in ([path] if re.match(r'[A-Za-z]:', path) else [os.path.join(r, path) for r in roots]) if os.path.isfile(p)]
    seen += 1
    if not hits:
        bad += 1
        print('no such file: %s' % m.group(0))
    elif not any(last <= open(p, encoding='utf-8', errors='replace').read().count('\n') + 1 for p in hits):
        bad += 1
        print('line does not exist: %s' % m.group(0))
print('%d citations, %d bad' % (seen, bad))
sys.exit(1 if bad else 0)
