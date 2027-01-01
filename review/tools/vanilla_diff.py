"""Normalized diff of every substantial replacement against today's vanilla function.

Run from the review folder: python -I -X utf8 tools/vanilla_diff.py
Writes leads/vanilla_diff.md (diffs) and leads/replaced.tsv (the table to tick off, only if it doesn't exist yet).
Normalized away: comments, blank lines, indentation, spaces, "this." and "::" in front of names, m.Skills / getSkills().
Logic that MV moved into its own MV_ functions shows as removed lines: that is expected and has to be compared by hand.
"""
import difflib
import re
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
import hooklib as H
from hook_map import classify


def strip_comments(t):
    t = re.sub(r'/\*.*?\*/', '', t, flags=re.S)
    out = []
    for line in t.replace('\r', '').split('\n'):
        b = H.blank(line)
        # cut at a // that is not inside a string: blank() removes strings too, so find it in a copy without strings
        k = re.sub(r'"(?:\\.|[^"\\])*"', lambda m: 'x' * len(m.group(0)), line).find('//')
        out.append(line if k < 0 else line[:k])
    return out


def norm(t):
    res = []
    for x in strip_comments(t):
        x = re.sub(r'\bthis\.|::', '', x)
        x = re.sub(r'\bm\.Skills\b', 'getSkills()', x)
        x = re.sub(r'\s+', '', x)
        if x and x not in '{}':
            res.append(x)
    return res


if __name__ == '__main__':
    kinds = classify(H.hooks(H.SRC / 'mod_modular_vanilla'))
    rows = kinds['replaces vanilla: substantial']
    out = ['# Substantial replacements against vanilla', '',
           'Normalized diff: `-` only in vanilla, `+` only in MV. Leads, not findings: code moved into `MV_` functions shows as removed.', '']
    for h, v in rows:
        a, b = norm(v[3]), norm(H.inner_function(h['body']))
        d = [x for x in difflib.unified_diff(a, b, lineterm='', n=1) if not x.startswith(('---', '+++'))]
        n = sum(x[0] in '+-' for x in d)
        out += [f"## {h['target'].replace('scripts/', '')} :: {h['name']}", '',
                f"MV `{h['file']}:{h['line']}`, vanilla `{v[0]}.nut:{v[1]}`; {len(a)} vanilla lines, {n} differing lines", '']
        out += ['```diff'] + d + ['```', ''] if d else ['identical after normalization', '']
    (H.REVIEW / 'leads' / 'vanilla_diff.md').write_text('\n'.join(out), encoding='utf-8')
    tsv = H.REVIEW / 'leads' / 'replaced.tsv'
    if not tsv.exists():
        allrows = rows + kinds['replaces vanilla: cost conversion in actives']
        lines = ['function\tMV\tvanilla\tresult (identical, changed on purpose, finding ID)\tneeds replacing or could be a wrapper']
        lines += [f"{h['target']} :: {h['name']}\t{h['file']}:{h['line']}\t{v[0]}.nut:{v[1]}\t\t" for h, v in allrows]
        tsv.write_text('\n'.join(lines) + '\n', encoding='utf-8')
    print(len(rows), 'substantial replacements written')
