import random
from world import *
make = lambda box=None, **k: Eff('make', spot=Spot(box), **k)
def history(rng, K, steps, people=3, sync=.35, ops=('make','move','hide','lift','undo')):
    """Honest devices that work apart and meet now and then."""
    have = [dict() for _ in range(people)]; all_ = []; used = set()
    def new():
        while True:
            n = rng.randrange(1, 1000)
            if n not in used: used.add(n); return n
    for _ in range(steps):
        w = rng.randrange(people); h = have[w]
        if rng.random() < sync:
            o = rng.randrange(people); h.update(have[o]); continue
        c = Scene(list(h.values()), K); vis = sorted(c.view); op = rng.choice(ops); n = new(); r = None
        if op == 'make' or not vis:
            b = rng.choice([None] + vis); r = Rec(n, w, (make(b, kind=rng.randrange(len(K))),))
        elif op == 'move':
            i = rng.choice(vis); b = rng.choice([None] + vis)
            if b == i or (b and i in c.inn(b)) or c.L[i].spot.box == b: continue
            ar = [m for m in c.puts if m.item == i or m.item == b or (b and m.item in c.inn(b))]; top = max(ar, key=Putting.key)
            r = Rec(n, w, (Eff('put', item=i, spot=Spot(b), saw=(c.L[i].at,)),), line=top.line + 1, above=top.at[0])
        elif op == 'hide':
            i = rng.choice(vis); ins = [j for j in vis if i in c.inn(j)]
            r = Rec(n, w, (Eff('hide', scope=Scope((i,)), saw=tuple(sorted({x for j in ins for x in (j, c.L[j].at)}))),))
        elif op == 'lift':
            l = [(d, i) for i in c.ids for d, _, _ in c.cutm[i]]
            if not l: continue
            d, i = rng.choice(l); r = Rec(n, w, (Eff('lift', cover=d, item=i),))
        elif op == 'undo':
            l = [m for m in c.puts1 if not m.first and c.by[m.at[0]].who == w]
            if not l: continue
            r = Rec(n, w, (Eff('hide', scope=Scope((max(l, key=Putting.key).at,))),))
        h[n] = r; all_.append(r)
    return all_
def ids_of(e):
    o = []
    if e.spot and e.spot.box: o.append(e.spot.box)
    if e.op == 'put': o.append(e.item)
    if e.scope: o += list(e.scope.these + e.scope.within + e.scope.alike)
    if e.op == 'lift': o += [e.cover, e.item]
    return o
def rec_ids(r): return [i for e in r.effects for i in ids_of(e)]
def names(r): return {i[0] for i in rec_ids(r)} | {i[0] for e in r.effects for i in e.saw} | ({r.above} if r.above else set())
