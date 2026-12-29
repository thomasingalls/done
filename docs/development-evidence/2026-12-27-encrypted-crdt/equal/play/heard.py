"""Has the second to have heard of the first? heard.py seed seconds
  rule   yes. If two say the same apart from each other, it is done as soon as somebody who has heard both says it again, which a device of one of them can do by itself.
  deaf   no. Two have said it, and that is enough.
Honest managers only, who have often not heard of each other. How often is something open?"""
import random, sys, time, collections
from rule import *
class Deaf(Rule):
    def enough(s, r, n):
        t = s.t[n]; yes = {s.t[x].by for x in bits(r.said & s.kind(t.kind, t.whom))} | {t.by}; return t.by == r.owner or len(yes) >= s.takes or r.has <= yes
    def then(s, r, n, asked, group):
        q = super().then(r, n, asked, group); t = s.t[n]
        if t.kind == 'O' and q.clear != r.clear:           # whoever lets them in again has to know of both
            c = dict(q.clear)
            for m in bits(r.said & s.kind('O', t.whom)): c[t.whom] &= s.known[m]
            q = q._replace(clear=tuple(sorted(c.items())))
        return q
def honest(r):
    f = 'ABCD'[:r.randint(3, 4)]; s = []; own = {p: 0 for p in 'ABCDE'}
    for _ in range(r.randint(3, 7)):
        by = r.choice(f)
        for q in f:
            if q != by and r.random() < .45: own[by] |= own[q]
        old = [i for i, x in enumerate(s) if own[by] >> i & 1 and x.by != by and x.whom != by]
        k, w = s[r.choice(old[-2:])][1:3] if old and r.random() < .6 else (r.choice('OOI'), r.choice([p for p in 'ABCDE' if p != by])); s.append(Say(by, k, w, own[by])); own[by] |= 1 << len(s) - 1
    return s, f
if __name__ == '__main__':
    seed, secs = int(sys.argv[1]), float(sys.argv[2]); C = collections.Counter(); t0 = time.time(); i = 0
    while time.time() - t0 < secs:
        i += 1; r = random.Random(seed * 1000003 + i); s, f = honest(r); C['honest histories'] += 1
        for K in (Rule, Deaf): x = K(s, f, takes=2); C[K.__name__.lower() + ' leaves something open'] += x.surely() != x.maybe()
    for k, v in C.items(): print(v, k)
