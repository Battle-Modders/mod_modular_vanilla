"""Shared parser for the review tools: hooks of a mod with their bodies, and functions of vanilla classes with inheritance."""
import re
from pathlib import Path

REVIEW = Path(__file__).resolve().parent.parent
SRC = REVIEW / 'src'
VAN = REVIEW.parent.parent / 'vanilla_battle_brothers'
HOOK = re.compile(r'\.(hook|hookTree|rawHook|rawHookTree)\(\s*"([^"]+)"')
FUNC = re.compile(r'^[ \t]*q\.([A-Za-z_]\w*)[ \t]*(<-|=(?!=))[ \t]*(@[ \t]*\(([^)]*)\))?', re.M)


def blank(text):
    """Same length, with strings and comments replaced by spaces, so braces can be counted and names searched."""
    out, i, n = list(text), 0, len(text)
    while i < n:
        two = text[i:i + 2]
        if two == '//' or text[i] == '#':
            j = text.find('\n', i)
            j = n if j < 0 else j
        elif two == '/*':
            j = text.find('*/', i + 2)
            j = n if j < 0 else j + 2
        elif text[i] in '"\'':
            j = i + 1
            while j < n and text[j] != text[i]:
                j += 2 if text[j] == '\\' else 1
            j += 1
        else:
            i += 1
            continue
        for k in range(i, min(j, n)):
            if out[k] != '\n':
                out[k] = ' '
        i = j
    return ''.join(out)


def block(blanked, start):
    """(open, end) of the brace block that starts at or after start."""
    o = blanked.find('{', start)
    d = 0
    for i in range(o, len(blanked)):
        if blanked[i] == '{':
            d += 1
        elif blanked[i] == '}':
            d -= 1
            if d == 0:
                return o, i + 1
    return o, len(blanked)


def inner_function(body):
    """The function's own block inside `{ function f(...) {...} }`; the text itself if it is already a plain block."""
    m = re.match(r'\{\s*function\s+\w+\s*\([^)]*\)', body)
    if not m:
        return body
    o, e = block(blank(body), m.end())
    return body[o:e]


def hooks(root):
    """dicts: file, line, target, kind, name, op, arg, body, how (adds, assigns, wraps, replaces, param-unused)"""
    res = []
    for f in sorted(Path(root).rglob('*.nut')):
        rel = f.relative_to(root).as_posix()
        if '/tests/' in '/' + rel:
            continue
        t = f.read_text(encoding='utf-8', errors='replace')
        b = blank(t)
        targets = [(m.start(), m.group(1), m.group(2)) for m in HOOK.finditer(t) if b[m.start()] == '.']
        for m in FUNC.finditer(b):
            prev = [x for x in targets if x[0] < m.start()]
            if not prev:
                continue
            _, kind, target = prev[-1]
            name, op, lam, arg = m.groups()
            eol = b.find('\n', m.end())
            eol = len(b) if eol < 0 else eol
            rest = b[m.end():eol].strip()
            # a function body starts on this line or on the next one; anything else is a plain expression
            if '{' in rest or (rest.startswith('function') and b[eol:].lstrip().startswith('{')):
                o, e = block(b, m.end())
                body = t[o:e]
            else:
                body = t[m.end():eol]
            arg = (arg or '').strip()
            if op == '<-':
                how = 'adds'
            elif lam is None:
                how = 'assigns'
            elif not arg:
                how = 'replaces'
            else:
                how = 'wraps' if re.search(r'\b%s\b' % re.escape(arg), blank(body)) else 'param-unused'
            res.append(dict(file=rel, line=t.count('\n', 0, m.start(1)) + 1, target=target, kind=kind, name=name, op=op,
                            arg=arg, body=body, how=how))
    return res


_cache = {}


def vclass(script):
    if script not in _cache:
        p = VAN / (script + '.nut')
        _cache[script] = p.read_text(encoding='utf-8', errors='replace') if p.is_file() else None
    return _cache[script]


def parent(script):
    m = re.search(r'inherit\(\s*"([^"]+)"', vclass(script) or '')
    return m.group(1) if m else None


def vfunc(script, name, inherited=True):
    """(class script, line, signature, body) of a vanilla function, looked up along the parents; None if there is none."""
    while script:
        t = vclass(script)
        if t is None:
            return None
        b = blank(t)
        m = re.search(r'^[ \t]*(?:function\s+%s\s*\(|%s\s*=\s*function\s*\()' % (name, name), b, re.M)
        if m:
            o, e = block(b, m.end())
            line = t.count('\n', 0, m.start()) + 1
            return script, line, t[m.start():o].strip(), t[o:e]
        if not inherited:
            return None
        script = parent(script)
    return None


def dedent(body):
    lines = body.replace('\r', '').split('\n')
    ind = [len(x) - len(x.lstrip('\t')) for x in lines[1:] if x.strip()]
    k = min(ind) if ind else 0
    return '\n'.join([lines[0]] + [x[k:] for x in lines[1:]])
