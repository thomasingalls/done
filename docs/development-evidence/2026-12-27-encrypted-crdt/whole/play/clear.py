"""Lists that are cleared, with whatever others are putting there meanwhile, and what is moved or typed into them later.   python3 clear.py 0 2000 [old]

Honest people work apart and meet now and then. Then one of them, who has everything, moves a thing into a box, or makes one there, or brings one, and names each clearing that is in force. It has to be there. With `old` a clearing goes by who made a thing,
as it did until somebody attacked it, and hundreds are gone at once.
"""
import random, sys
from world2 import *; from world2 import Scene2 as Scene
from hist import make
a, b = int(sys.argv[1]), int(sys.argv[2]); Scene.old_rule = len(sys.argv) > 3
K = [Kind('itself', False), Kind('everything', True), Kind('nothing', False)]
def play(seed):
    rng = random.Random(seed); have = [dict(), dict(), dict()]; n = 0
    for _ in range(rng.randrange(6, 26)):
        w = rng.randrange(3); h = have[w]
        if rng.random() < .35: h.update(have[rng.randrange(3)]); continue
        c = Scene(list(h.values()), K); vis = sorted(c.view); n += 1; op = rng.choice(['make', 'make', 'move', 'clear', 'hide'])
        clears = tuple(d for d, r, e in c.hides if e.scope.within)
        if op == 'make' or not vis: r = Rec(1000 - n if rng.random() < .5 else n, w, (make(rng.choice([None] + vis), kind=rng.randrange(3), saw=clears[-1:]),))
        elif op == 'move':
            i, b = rng.choice(vis), rng.choice([None] + vis)
            if b == i or b and i in c.inn(b): continue
            top = max([m for m in c.puts if m.item in (i, b) or b and m.item in c.inn(b)], key=Putting.key)
            r = Rec(1000 - n, w, (Eff('put', item=i, spot=Spot(b), saw=(c.L[i].at,) + clears),), line=top.line + 1, above=top.at[0])
        elif op == 'clear': i = rng.choice(vis); r = Rec(n, w, (Eff('hide', scope=Scope(tuple(j for j in vis if i in c.inn(j)), within=(i,)), saw=clears),))
        else: r = Rec(n, w, (Eff('hide', scope=Scope((rng.choice(vis),))),))
        if any(r.name == x.name for y in have for x in y.values()): continue
        h[r.name] = r
    h = {**have[0], **have[1], **have[2]}; c = Scene(list(h.values()), K); vis = sorted(c.view); tried = lost = 0
    clears = tuple(d for d, r, e in c.hides if e.scope.within)
    for b in vis:
        for i in vis:
            if i == b or i in c.inn(b): continue
            top = max([m for m in c.puts if m.item in (i, b) or m.item in c.inn(b)], key=Putting.key)
            d = Scene([*h.values(), Rec(5000, 0, (Eff('put', item=i, spot=Spot(b), saw=(c.L[i].at,) + clears),), line=top.line + 1, above=top.at[0])], K); tried += 1; lost += not (i in d.view and d.L[i].spot.box == b)
        for e in (make(b, saw=clears), Eff('bring', item=(7000, 0), spot=Spot(b), saw=clears)):
            d = Scene([*h.values(), Rec(5000, 0, (e,))], K); i = (5000, 0) if e.op == 'make' else (7000, 0); tried += 1; lost += i not in d.view
    return tried, lost, len(clears)
t = [play(s) for s in range(a, b)]
print(b - a, 'histories,', sum(x[2] for x in t), 'clearings,', sum(x[0] for x in t), 'things put into a box by somebody who knew all of them,', sum(x[1] for x in t), 'of them gone at once')
