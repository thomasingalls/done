"""Compares rule.py with the program in Runs.lean on random histories. LEAN=/path/to/lean/bin/lean BUILD=/the/folder/of/mk.sh python3 same.py seed n"""
import random, subprocess, sys, os
from rule import *
from tries import grow, P
L, D = os.environ.get('LEAN', 'lean'), os.environ['BUILD']
r = random.Random(int(sys.argv[1])); n = int(sys.argv[2]); num = {p: i for i, p in enumerate('ABCDEXYZ')}
def apart(r):
    """Three to five managers who say things apart, and a few more things after that."""
    f = P[:r.randint(3, 5)]; s = []; own = {}
    for _ in range(r.randint(2, 4)): p = r.choice(f); s.append(Say(p, r.choice('OOI'), r.choice(P), own.get(p, 0))); own[p] = own.get(p, 0) | 1 << len(s) - 1
    return f, grow(r, s, r.randint(0, 3), P)
hs = [(P[:r.randint(1, 4)], grow(r, [], r.randint(1, 7), P)) if r.random() < .3 else apart(r) for _ in range(n)]
line = lambda f, t: '|'.join([','.join(str(num[p]) for p in f)] + [f"{num[s.by]} {s.kind} {'-' if s.whom is None else ','.join(str(num[x]) for x in s.whom)} {','.join(map(str, bits(s.heard))) or '-'}" for s in t])
out = subprocess.run([L, '--run', D + '/Runs.lean'], input='\n'.join(line(*h) for h in hs) + '\n', capture_output=True, text=True, env={**os.environ, 'LEAN_PATH': D})
if out.stderr: print(out.stderr[:800])
bad = opened = 0
for h, l in zip(hs, out.stdout.splitlines()):
    a, b, c = l.split('|'); f, t = h; x = Rule(t, f); s = x.surely(); o = x.maybe() - s
    mine = (','.join(map(str, sorted(num[p] for p in s))), ','.join(map(str, sorted(num[p] for p in o))), ''.join({1: '1', 0: '0', -1: '2'}[x.edit(i)] for i in range(len(t)))); opened += bool(o)
    if mine != (a, b, c):
        bad += 1
        if bad < 4: print('DIFFERENT', line(*h), mine, (a, b, c))
print(n, 'histories,', opened, 'with something open,', bad, 'different,', len(out.stdout.splitlines()), 'answers')
