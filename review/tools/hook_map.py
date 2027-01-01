"""Lists what MV hooks and how, judged from the hook bodies; then the functions that MV and other mods both hook.

Run from the review folder: python -I -X utf8 tools/hook_map.py > leads/hook_map.txt
"Replaces" means that the original is never called, also when the hook takes __original and ignores it.
"""
import sys
from collections import defaultdict
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
import hooklib as H


def classify(mv):
    """kind of hook -> [(hook, vanilla function or None)]"""
    own = {h['name'] for h in mv if h['op'] == '<-'}
    kinds = defaultdict(list)
    for h in mv:
        v = H.vfunc(h['target'], h['name'])
        if h['how'] in ('replaces', 'param-unused', 'assigns'):
            if h['name'] in own and not v:
                k = "overrides one of MV's own functions"
            elif not v:
                k = 'replaces a function that is not in vanilla (from MSU, or a mistake)'
            elif '/actives/' in h['file'] and h['name'] == 'onAfterUpdate':
                k = 'replaces vanilla: cost conversion in actives'
            else:
                k = 'replaces vanilla: substantial'
        else:
            k = h['how']
        kinds[k].append((h, v))
    return kinds


if __name__ == '__main__':
    mv = H.hooks(H.SRC / 'mod_modular_vanilla')
    kinds = classify(mv)
    print('# Hooks of Modular Vanilla\n')
    for k, v in sorted(kinds.items()):
        print(f'{len(v):4} {k}')
    for k, rows in sorted(kinds.items()):
        print(f'\n## {k}: {len(rows)}')
        if 'cost conversion' in k:
            print('see cost_conversion.md')
            continue
        for h, v in rows:
            where = f'vanilla {v[0]}.nut:{v[1]}' if v else '-'
            note = '  (takes __original, never calls it)' if h['how'] == 'param-unused' else ''
            print(f"{h['target']} :: {h['name']}  [{h['kind']}]  {h['file']}:{h['line']}  {where}{note}")

    print('\n## Functions that MV and other mods both hook')
    other = defaultdict(list)
    for m in ('mod_modern_hooks', 'mod_msu', 'mod_reforged', 'mod_hardened'):
        for h in H.hooks(H.SRC / m):
            other[(h['target'], h['name'])].append((m, h))
    seen = set()
    for h in mv:
        key = (h['target'], h['name'])
        if key in other and key not in seen:
            seen.add(key)
            print(f'{key[0]} :: {key[1]}')
            for x in mv:
                if (x['target'], x['name']) == key:
                    print(f"    MV       {x['kind']:9}{x['how']:13}{x['file']}:{x['line']}")
            for m, x in other[key]:
                print(f"    {m[4:]:9}{x['kind']:9}{x['how']:13}{x['file']}:{x['line']}")
