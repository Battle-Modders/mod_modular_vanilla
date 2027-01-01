"""check_context.py <transcript.jsonl>...: context size per API call, compactions and handbacks of an agent, in order.

A compaction shows as a boundary/summary entry, or as a sharp drop of the context size.
"""
import json, os, sys

for path in sys.argv[1:]:
    print('==', os.path.basename(path))
    seen, prev, peak = set(), 0, 0
    for n, line in enumerate(open(path, encoding='utf-8'), 1):
        try:
            d = json.loads(line)
        except ValueError:
            continue
        ts = str(d.get('timestamp', ''))[:19]
        if 'compact' in str(d.get('subtype', '')).lower() or d.get('isCompactSummary'):
            print(f'  line {n} {ts} COMPACTION subtype={d.get("subtype")} meta={json.dumps(d.get("compactMetadata"))[:300]}')
        m = d.get('message')
        if not isinstance(m, dict):
            continue
        u = m.get('usage')
        if u and m.get('id') not in seen:
            seen.add(m.get('id'))
            size = sum(u.get(k) or 0 for k in ('input_tokens', 'cache_creation_input_tokens', 'cache_read_input_tokens'))
            peak = max(peak, size)
            if size < prev * 0.7:
                print(f'  line {n} {ts} DROP {prev} -> {size}')
            prev = size
        c = m.get('content')
        for b in c if isinstance(c, list) else []:
            if isinstance(b, dict) and b.get('type') == 'tool_use' and b.get('name') == 'SubagentHandback':
                print(f'  line {n} {ts} HANDBACK {len(str(b.get("input")))} chars, context {prev}')
    print(f'  calls {len(seen)}, peak context {peak}, last {prev}')
