"""One step, undo, redo, on top of any history. Is the page what it was, and then what it had become?"""
import sys, collections
from hist import *
from world2 import Scene2 as S
K = [Kind('itself', False), Kind('everything', True), Kind('nothing', False)]
bad = collections.Counter(); first = {}; n = 0
def state(c): return {i: c.L[i].spot for i in c.view}
for s in range(int(sys.argv[1]), int(sys.argv[2])):
    rng = random.Random(s); all_ = history(rng, K, 12); c = S(all_, K); vis = sorted(c.view)
    if not vis: continue
    op = rng.choice(['make', 'move', 'hide', 'lift']); i = rng.choice(vis); b = rng.choice([None] + vis); me = 1
    if op == 'make': x = Rec(5000, me, (make(b, kind=rng.randrange(3)),)); undo = Eff('hide', scope=Scope(((5000, 0),))); redo = Eff('lift', cover=(5001, 0), item=(5000, 0))
    elif op == 'move':
        if b == i or (b and i in c.inn(b)): continue
        ar = [m for m in c.L.values() if m.item == i or m.item == b or (b and m.item in c.inn(b))]; top = max(ar, key=Putting.key)
        x = Rec(5000, me, (Eff('put', item=i, spot=Spot(b), saw=(c.L[i].at,)),), line=top.line + 1, above=top.at[0]); undo = Eff('hide', scope=Scope(((5000, 0),))); redo = Eff('lift', cover=(5001, 0), item=(5000, 0))
    elif op == 'hide':
        ins = [j for j in vis if i in c.inn(j)]; x = Rec(5000, me, (Eff('hide', scope=Scope((i,)), saw=tuple(sorted({y for j in ins for y in (j, c.L[j].at)}))),)); undo = Eff('lift', cover=(5000, 0), item=i); redo = Eff('hide', scope=Scope((i,)), saw=x.effects[0].saw)
    else:
        l = [(d, j) for j in c.ids for d, _, _ in c.cutm[j]]
        if not l: continue
        d, j = rng.choice(l); x = Rec(5000, me, (Eff('lift', cover=d, item=j),)); undo = None
        old = c.by[d[0]].effects[d[1]]; undo = Eff('hide', scope=Scope((j,)), saw=old.saw); redo = Eff('lift', cover=(5001, 0), item=j)
    n += 1
    s0 = state(c); s1 = state(S(all_ + [x], K)); s2 = state(S(all_ + [x, Rec(5001, me, (undo,))], K)); s3 = state(S(all_ + [x, Rec(5001, me, (undo,)), Rec(5002, me, (redo,))], K))
    for name, u, v in (('undo', s0, s2), ('redo', s1, s3)):
        if u != v:
            bad[(op, name)] += 1
            if (op, name) not in first or len(all_) < len(first[(op, name)][0]): first[(op, name)] = (all_, x, undo, redo, u, v)
print(n, dict(bad))
show = lambda r: f"{r.name} by {r.who} line {r.line}: " + '; '.join(f"{e.op} kind {e.kind} {e.item or ''} in {e.spot.box if e.spot else ''} {e.scope.these if e.scope else ''} saw {e.saw} {e.cover or ''}" for e in r.effects)
for k, (h, x, u, r, a, b) in first.items():
    print(k); [print('  ', show(q)) for q in h]; print('  x', show(x), '| before', {i: v.box for i, v in a.items()}, '| now', {i: v.box for i, v in b.items()})
