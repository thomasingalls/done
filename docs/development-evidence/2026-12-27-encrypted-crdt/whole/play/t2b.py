"""Whatever came in, also from cheats: does whoever moves something find it where they put it? And MOVE_1 as stated."""
import sys
from hist import *
from world2 import Scene2 as Scene
K = [Kind('itself', False), Kind('everything', True), Kind('nothing', False)]
def cheat(rng, all_, n):
    c = Scene(all_, K)
    if not c.ids: return None
    y = rng.choice(all_)
    return Rec(n, 8, (Eff('put', item=rng.choice(c.ids), spot=Spot(rng.choice([None] + c.ids))),), line=y.line + 1, above=y.name)
bad = 0; n = 0; worst = None; m1 = 0; mw = None
for s in range(int(sys.argv[1]), int(sys.argv[2])):
    rng = random.Random(s); all_ = history(rng, K, 14)
    for k in range(rng.randrange(4)):
        r = cheat(rng, all_, 2000 + k)
        if r: all_.append(r)
    c = Scene(all_, K); vis = sorted(c.view)
    if not vis: continue
    # MOVE_1: the last move that counts holds, or it is lost, or by some of what came before it would be in itself
    for i in vis:
        l = [m for m in c.puts1 if m.item == i]; m = l[-1]
        if c.L[i].spot != m.spot and not c.lost(m) and m.spot.box is not None:
            # did the fold itself pass it over? then the ones before it, that are allowed, are the witness
            before = [q for q in c.puts1 if not c.lost(q) and q.key() < m.key()]
            t = c.tree(before)
            if not (m.spot.box == i or i in c.chain(t, m.spot.box)): m1 += 1; mw = (all_, i)
        if c.L[i].spot != m.spot and m.spot.box is None and not c.lost(m): m1 += 1; mw = (all_, i, 'top')
    i = rng.choice(vis); b = rng.choice([None] + vis)
    if b == i or (b and i in c.inn(b)): continue
    ar = [m for m in c.puts if m.item == i or m.item == b or (b and m.item in c.inn(b))]; ar = [m for m in ar if c.L.get(m.item) and c.L[m.item].at == m.at]
    top = max(ar, key=Putting.key); r = Rec(5000, 1, (Eff('put', item=i, spot=Spot(b), saw=(c.L[i].at,)),), line=top.line + 1, above=top.at[0])
    d = Scene(all_ + [r], K); n += 1
    if d.L[i].spot.box != b or i not in d.view:
        bad += 1
        if worst is None or len(all_) < len(worst[0]): worst = (all_, r, d.L[i].spot.box, i in d.view)
print(n, 'moves', bad, 'lost;', 'MOVE_1 fails', m1)
if worst:
    for r in worst[0]: print(r.name, r.who, r.line, [(e.op, e.kind, e.item, e.spot.box if e.spot else '', e.scope.these if e.scope else '', e.saw) for e in r.effects])
    print('own', worst[1:])
