"""check_coverage.py <transcript.jsonl> <slice>: did the agent open every file it owns, and any only in part?

Run it from the review folder. The transcript path is described in status.md, "Verification notes".
"""
import json, sys

transcript, name = sys.argv[1:3]
reads = {}
for line in open(transcript, encoding='utf-8'):
    try:
        content = (json.loads(line).get('message') or {}).get('content')
    except (ValueError, AttributeError):
        continue
    for b in content if isinstance(content, list) else []:
        if isinstance(b, dict) and b.get('type') == 'tool_use' and b.get('name') == 'Read':
            path = b['input'].get('file_path', '').replace('\\', '/').lower()
            reads.setdefault(path, []).append(bool(b['input'].get('offset') or b['input'].get('limit')))

owned = [x.strip() for x in open(f'slices/{name}.files.txt', encoding='utf-8') if x.strip()]
never, partly = [], []
for f in owned:
    hits = [part for p, parts in reads.items() if p.endswith('src/mod_modular_vanilla/' + f.lower()) for part in parts]
    if not hits:
        never.append(f)
    elif all(hits):
        partly.append(f)
print(f'{name}: {len(owned)} files, never opened: {never or "none"}, only opened in part: {partly or "none"}')
