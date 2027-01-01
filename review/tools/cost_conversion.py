"""All converted onAfterUpdate functions of vanilla actives next to vanilla, and vanilla skills that MV didn't convert.

Run from the review folder: python -I -X utf8 tools/cost_conversion.py   (writes leads/cost_conversion.md)
"""
import re
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
import hooklib as H
from hook_map import classify

FIELDS = 'ActionPointCost|FatigueCost|FatigueCostMult|MinRange|MaxRange'  # reset by MSU before each update
SETS = re.compile(r'this\.m\.(\w+)\s*=(?!=)')
EVENTS = ('onAfterUpdate', 'onUpdate')


def names(body):
    b = H.blank(body)
    return (set(re.findall(r'_properties\.(\w+)', b)), set(re.findall(r'Const\.[\w.]+', b)),
            set(re.findall(r'\bm\.(\w+)\s*(?:[-+*/]?=(?!=)|\+\+|--)', b)))


def code(body):
    return H.dedent(body).replace('\t', '  ')


if __name__ == '__main__':
    mv = H.hooks(H.SRC / 'mod_modular_vanilla')
    rows = classify(mv)['replaces vanilla: cost conversion in actives']
    out = ['# Cost conversions in actives', '',
           'Every `onAfterUpdate` of a vanilla active that MV replaces, next to vanilla (whole bodies). `Differs` compares only the '
           'names used (properties, constants, fields that are written): a lead, not a finding. Values need a look at both bodies.', '']
    diff = 0
    for h, v in rows:
        body = H.inner_function(h['body'])
        a, b = names(v[3]), names(body)
        notes = [f"{what}: vanilla {sorted(x - y)}, MV {sorted(y - x)}"
                 for what, x, y in zip(('properties', 'constants', 'fields written'), a, b) if x != y]
        diff += bool(notes)
        inherited = '' if v[0] == h['target'] else f" (inherited from `{v[0]}`)"
        out += [f"## {h['target'].split('/')[-1]}", '',
                f"MV `{h['file']}:{h['line']}`, vanilla `{v[0]}.nut:{v[1]}`{inherited}" + (f"  \n**Differs:** {'; '.join(notes)}" if notes else ''),
                '', '```squirrel', '// vanilla', code(v[3]), '// MV', code(body), '```', '']

    done = {(h['target'], h['name']) for h in mv}
    todo = []
    for p in sorted((H.VAN / 'scripts' / 'skills').rglob('*.nut')):
        s = p.relative_to(H.VAN).as_posix()[:-4]
        for ev in EVENTS:
            v = H.vfunc(s, ev, inherited=False)
            if not v or (s, ev) in done:
                continue
            hits = sorted({x for x in SETS.findall(H.blank(v[3])) if re.fullmatch(FIELDS, x)})
            if hits:
                todo.append((s, ev, v[1], hits, v[3]))
    out += ['# Not converted', '', f'{len(todo)} vanilla functions still set one of these fields absolutely: {FIELDS.replace("|", ", ")}.', '']
    for s, ev, line, hits, body in todo:
        out += [f'## {s} :: {ev}', '', f"`{s}.nut:{line}`, sets {', '.join(hits)}", '', '```squirrel', code(body), '```', '']
    (H.REVIEW / 'leads' / 'cost_conversion.md').write_text('\n'.join(out), encoding='utf-8')
    print(f'{len(rows)} conversions, {diff} with differing names, {len(todo)} not converted')
    for t in todo:
        print('  not converted:', t[0], t[1], t[3])
