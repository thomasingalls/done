"""Compares rule.py with the program in Runs.lean on random histories. LEAN=/path/to/lean/bin/lean BUILD=/the/folder/of/mk.sh python3 same.py seed n"""
import random, subprocess, sys, os
from rule import *
from chosen import grow, torn, ways, P
L, D = os.environ.get('LEAN', 'lean'), os.environ['BUILD']
r = random.Random(int(sys.argv[1])); n = int(sys.argv[2]); num = {p: i for i, p in enumerate('ABCDEXYZ')}
def one(r):
    c = dict(takes=r.choice([1, 1, 2, 2, 3]), owner=r.choice([None, None, 'A']))
    if r.random() < .3: return P[:r.randint(1, 4)], grow(r, [], r.randint(1, 7), P), c
    while 1:
        f, s, _, c = torn(r, **c)
        if len(s) < 9: return f, s, c
hs = [one(r) for _ in range(n)]
line = lambda f, t, c: '|'.join([','.join(str(num[p]) for p in f) + f" {c['takes']} {'-' if c['owner'] is None else num[c['owner']]}"] + [f"{num[s.by]} {s.kind} {'-' if s.whom is None else ','.join(str(num[x]) for x in s.whom)} {','.join(map(str, bits(s.heard))) or '-'}" for s in t])
out = subprocess.run([L, '--run', D + '/Runs.lean'], input='\n'.join(line(*h) for h in hs) + '\n', capture_output=True, text=True, env={**os.environ, 'LEAN_PATH': D})
if out.stderr: print(out.stderr[:800])
bad = opened = 0
for h, l in zip(hs, out.stdout.splitlines()):
    f, t, c = h; x = Rule(t, f, **c); s = x.surely(); o = x.maybe() - s
    mine = (','.join(map(str, sorted(num[p] for p in s))), ','.join(map(str, sorted(num[p] for p in o))), ''.join({1: '1', 0: '0', -1: '2'}[x.edit(i)] for i in range(len(t))), ','.join(map(str, sorted(num[p] for p in x.owners() if p)))); opened += bool(o)
    if mine != tuple(l.split('|')):
        bad += 1
        if bad < 4: print('DIFFERENT', line(*h), mine, l)
print(n, 'histories,', opened, 'with something open,', bad, 'different,', len(out.stdout.splitlines()), 'answers')
