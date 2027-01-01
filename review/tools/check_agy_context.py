"""check_agy_context.py <agy session or conversation id>...: context size per call and compactions of an agy run.

A compaction is a SYSTEM/CHECKPOINT entry ("Resuming from a compaction") in agy's own transcript, or a sharp drop of
the context size. For a run that hasn't finished yet, pass the conversation id.
"""
import json, os, re, sys

SESSIONS = 'C:/Users/phila/.claude/tools/agy/sessions/'
BRAIN = 'C:/Users/phila/.gemini/antigravity-cli/brain/'


def conversation(name):
    if re.fullmatch(r'[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}', name):
        return name
    with open(f'{SESSIONS}{name}.json', encoding='utf-8') as f:
        return json.load(f)['conversationId']


for name in sys.argv[1:]:
    conv = conversation(name)
    print('==', name, conv)
    prev = peak = calls = compactions = bad = 0
    status = None
    with open(f'{BRAIN}{conv}/.system_generated/logs/transcript_full.jsonl', encoding='utf-8') as f:
        for line in f:
            try:
                d = json.loads(line)
            except ValueError:
                bad += 1
                continue
            size = (d.get('input_tokens') or 0) + (d.get('cache_read_tokens') or 0)
            if d.get('type') == 'CHECKPOINT':
                compactions += 1
                print(f'  step {d["step_index"]} {d["created_at"]} COMPACTION at {size}')
                prev = 0
            elif d.get('type') == 'PLANNER_RESPONSE' and size:
                calls += 1
                peak = max(peak, size)
                if size < prev * 0.7:
                    print(f'  step {d["step_index"]} {d["created_at"]} DROP {prev} -> {size}')
                prev = size
    print(f'  calls {calls}, compactions {compactions}, peak context {peak}, last {prev}, unreadable lines {bad}')
