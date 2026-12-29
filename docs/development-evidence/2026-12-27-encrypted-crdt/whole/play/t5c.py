from hist import *
from world2 import Scene2 as Scene
import sys
K = [Kind('itself', False), Kind('everything', True), Kind('nothing', False)]
def around(c, i): return [i] + c.chain(c.L1, i)
def about(cs, y, i):
    for c in cs:
        if i[0] == y.name or any(e.op == 'bring' and e.item == i for e in y.effects): return True
        for j in rec_ids(y):
            j = next((m.item for m in c.puts if m.at == j), j)
            if j == i or j in c.chain(c.L1, i) or i in c.chain(c.L1, j): return True
            # both lie in one box that somebody deleted
            if any(b in around(c, i) and c.cutm.get(b) for b in around(c, j)): return True
    return False
best = None; n = 0; count = 0
lo, hi = int(sys.argv[1]), int(sys.argv[2])
for s in range(lo, hi):
    rng = random.Random(s); all_ = history(rng, K, 16)
    if len(all_) < 3: continue
    x = rng.choice(all_); h = [r for r in all_ if r is not x and x.name not in names(r)]
    if rng.random() < .5: h = [r for r in h if rng.random() < .9]
    a = Scene(h, K); b = Scene(h + [x], K); n += 1
    for i in b.ids:
        if (i in a.view) != (i in b.view) and not about((a, b), x, i) and not any(x.name in names(y) and about((a, b), y, i) for y in h):
            count += 1
            if best is None or len(h) < len(best[0]): best = (h, x, i, i in a.view, a, b)
print(n, count)
def show(r):
    return f"{r.name} by {r.who} line {r.line}: " + '; '.join(f"{e.op} kind {e.kind} {e.item or ''} in {e.spot.box if e.spot else ''} {e.scope.these if e.scope else ''} saw {e.saw} {e.cover or ''}" for e in r.effects)
if best:
    for r in best[0]: print(show(r))
    print('x', show(best[1]), best[2:4]); print('before', {i: m.spot.box for i, m in best[4].L.items()}, 'on view', best[4].view); print('after', {i: m.spot.box for i, m in best[5].L.items()}, 'on view', best[5].view)
