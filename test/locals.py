# The game's Lua (Cobalt) allows 200 local variables in use at once, counting every enclosing function together.
# Ordinary Lua counts them per function, so the simulator loads files that the game refuses.
import re, sys
TOKEN = re.compile(r'--\[(=*)\[.*?\]\1\]|--[^\n]*|\[(=*)\[.*?\]\2\]|"(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])*\'|[A-Za-z_]\w*|\n|\S', re.S)
def most(code):
    """the most locals in use at any point, and the line of that point"""
    toks, line = [], 1
    for m in TOKEN.finditer(code):
        t = m.group()
        if not t.startswith('--') and t != '\n': toks.append((t, line))
        line += t.count('\n')
    stack, best, loop, i = [0], (0, 0), False, 0
    def names(i): # a, b <const>, c
        n = 1
        while True:
            i += 1
            if toks[i][0] == '<': i += 3
            if toks[i][0] != ',': return n, i
            n, i = n + 1, i + 1
    while i < len(toks):
        t, line = toks[i]; i += 1
        if t == 'local':
            if toks[i][0] == 'function': stack[-1] += 1
            else: n, i = names(i); stack[-1] += n
        elif t == 'function':
            own = 0
            while toks[i][0] != '(': own += toks[i][0] == ':'; i += 1
            i += 1
            while toks[i][0] != ')': own += toks[i][0] not in ',.'; i += 1
            stack.append(own)
        elif t == 'for': n, i = names(i); stack.append(3 + n); loop = True
        elif t == 'do':
            if not loop: stack.append(0)
            loop = False
        elif t in ('then', 'repeat'): stack.append(0)
        elif t == 'else': stack[-1] = 0
        elif t in ('elseif', 'end', 'until'): stack.pop()
        best = max(best, (sum(stack), -line))
    assert len(stack) == 1, 'blocks do not match'
    return best[0], -best[1]
if __name__ == '__main__': print('%d locals at most, at line %d' % most(open(sys.argv[1]).read()))
