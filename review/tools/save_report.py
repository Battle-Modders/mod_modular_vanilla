"""save_report.py <transcript.jsonl> <out.md>: writes the last SubagentHandback report of an agent, unchanged."""
import json, sys
src, out = sys.argv[1:3]
last = None; n = 0; usage = {}
for line in open(src, encoding='utf-8'):
    try: d = json.loads(line)
    except ValueError: continue
    m = d.get('message') or {}
    if not isinstance(m, dict): continue
    if m.get('usage') and m.get('id'): usage[m['id']] = m['usage']
    c = m.get('content')
    if isinstance(c, list):
        for b in c:
            if isinstance(b, dict) and b.get('type') == 'tool_use' and b.get('name') == 'SubagentHandback':
                last = b['input']; n += 1
print('handbacks', n, 'keys', {k: len(str(v)) for k, v in (last or {}).items()})
tot = {}
for u in usage.values():
    for k, v in u.items():
        if isinstance(v, int): tot[k] = tot.get(k, 0) + v
print('api calls', len(usage), tot)
if last:
    text = max((v for v in last.values() if isinstance(v, str)), key=len)
    open(out, 'w', encoding='utf-8', newline='\n').write(text.rstrip('\n') + '\n')
    print('saved', len(text), 'chars; starts:', repr(text[:60]), 'ends:', repr(text[-60:]))
