"""Who uses what MV adds: functions, fields and constants, with every use in Reforged and Hardened, and their workarounds.

Run from the review folder: python -I -X utf8 tools/api_use.py > leads/api_use.txt
"""
import re
import sys
from collections import defaultdict
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
import hooklib as H
from hook_map import classify

USERS = ('mod_reforged', 'mod_hardened')

if __name__ == '__main__':
    root = H.SRC / 'mod_modular_vanilla'
    mv = H.hooks(root)
    names = defaultdict(set)
    for h in mv:
        if h['op'] == '<-':
            names[h['name']].add(f"{h['file']}:{h['line']}")
    for f in sorted(root.rglob('*.nut')):
        rel = f.relative_to(root).as_posix()
        if rel.startswith('tests/'):
            continue
        b = H.blank(f.read_text(encoding='utf-8', errors='replace'))
        for n, line in enumerate(b.split('\n'), 1):
            for m in re.finditer(r'\bq\.m\.(\w+)\s*<-|^\s*(_{0,2}MV_\w+)\s*(?:=|<-)|\bfunction\s+(_{0,2}MV_\w+)', line):
                names[next(x for x in m.groups() if x)].add(f'{rel}:{n}')
    replaced = {(h['target'], h['name']) for k, v in classify(mv).items() if k.startswith('replaces') for h, _ in v}

    texts = {}
    for u in USERS:
        for f in sorted((H.SRC / u).rglob('*.nut')):
            rel = f.relative_to(H.SRC / u).as_posix()
            if '/tests/' not in '/' + rel:
                texts[(u, rel)] = f.read_text(encoding='utf-8', errors='replace').split('\n')

    print('# What MV adds, and where Reforged and Hardened use it\n')
    unused = []
    for name in sorted(names, key=lambda x: x.strip('_').lower()):
        rx = re.compile(r'(?<!\w)%s(?!\w)' % re.escape(name))
        hits = [(u, rel, n, line.strip()) for (u, rel), ls in texts.items() for n, line in enumerate(ls, 1)
                if rx.search(line) and not line.lstrip().startswith('//')]
        if not hits:
            unused.append(name)
            continue
        print(f"{name}  (MV: {', '.join(sorted(names[name])[:3])})")
        for u, rel, n, line in hits:
            print(f'    {u[4:]:9}{rel}:{n}  {line[:150]}')
    print('\n## Added by MV, used by neither mod\n' + ', '.join(unused))

    print('\n## Their hooks on functions that MV replaces')
    for u in USERS:
        for h in H.hooks(H.SRC / u):
            if (h['target'], h['name']) in replaced:
                print(f"    {u[4:]:9}{h['how']:13}{h['target'].replace('scripts/', '')} :: {h['name']}  {h['file']}:{h['line']}")

    print('\n## Mocks, temporary swaps and mentions of MV in comments')
    rx = re.compile(r'mockFunction|[Ss]witcheroo|[Mm]odular\s?[Vv]an')
    for (u, rel), ls in texts.items():
        for n, line in enumerate(ls, 1):
            if rx.search(line):
                print(f'    {u[4:]:9}{rel}:{n}  {line.strip()[:170]}')
