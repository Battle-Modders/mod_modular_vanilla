# Lists the lines of a slice's files that an agent never saw, neither through Read nor through Grep.
# Complements check_coverage.py, which only knows Read. Run it from the review folder:
# python -I -X utf8 tools\grep_coverage.py <transcript> <slice>
# It compares by text: a line that also stands in another file the agent saw counts as seen.
import json, re, sys

transcript, slice_name = sys.argv[1:3]
results = []


def walk(o):
    if isinstance(o, dict):
        if o.get('type') == 'tool_result':
            c = o.get('content')
            if isinstance(c, list):
                c = '\n'.join(x.get('text', '') for x in c if isinstance(x, dict))
            results.append(c or '')
        else:
            for v in o.values():
                walk(v)
    elif isinstance(o, list):
        for v in o:
            walk(v)


for line in open(transcript, encoding='utf-8'):
    m = json.loads(line).get('message', {})
    if isinstance(m, dict):
        walk(m.get('content'))
blob = '\n'.join(results)

files = open('slices/%s.files.txt' % slice_name, encoding='utf-8').read().split()
unseen = 0
for f in files:
    lines = [x.strip() for x in open('src/mod_modular_vanilla/' + f, encoding='utf-8') if re.search(r'\w', x)]
    miss = [x for x in lines if x not in blob]
    if miss:
        unseen += 1
        print('%s: %d of %d lines unseen, e.g. %s' % (f, len(miss), len(lines), miss[:3]))
print(slice_name, len(files), 'files,', unseen, 'with unseen lines')
