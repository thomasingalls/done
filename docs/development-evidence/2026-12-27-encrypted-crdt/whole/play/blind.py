"""Somebody let in without the past signs one thing that her rights allow. What comes on view that was not?"""
import sys, collections
from hist import *
def attack(rng, c, K, n, w):
    ids = list(c.ids) + [m.at for m in c.puts]; op = rng.choice(['put', 'make', 'hide', 'bring', 'erase', 'value'])
    top = max(c.puts, key=Putting.key) if c.puts else None
    line, above = (top.line + 1, top.at[0]) if top and rng.random() < .8 else (0, None)
    box = rng.choice([None] + c.ids)
    if op == 'put': e = Eff('put', item=rng.choice(c.ids), spot=Spot(box), saw=())
    elif op == 'make': e = make(box, kind=rng.randrange(len(K)))
    elif op == 'value': e = Eff('put', item=rng.choice(c.ids), spot=Spot(rng.choice(c.ids), Slot('under', 1)), saw=())
    elif op == 'hide': e = Eff('hide', scope=Scope((rng.choice(ids),)))
    elif op == 'erase': e = Eff('erase', scope=Scope((rng.choice(ids),)))
    else: i = rng.choice(c.ids); e = Eff('bring', item=i, spot=Spot(box), maker=c.maker(i))
    return Rec(n, w, (e,), line=line, above=above)
def allowed(c, r):
    for e in r.effects:
        if e.op == 'hide':
            for i in e.scope.these:
                x = c.by.get(i[0])
                if x and x.who != r.who and x.effects[i[1]].spot and x.effects[i[1]].spot.slot.t == 'under' and x.effects[i[1]].saw: return False
    return True
def main(S, lo, hi):
    K = [Kind('itself', False), Kind('everything', True), Kind('nothing', False)]
    found = collections.Counter(); first = {}
    for s in range(lo, hi):
        rng = random.Random(s); all_ = history(rng, K, 12, people=2, sync=.5)
        if not all_: continue
        rec = lambda w: w != 9
        a = S(all_, K, recalls=rec); r = attack(rng, a, K, 5000, 9)
        if not allowed(a, r): continue
        b = S(all_ + [r], K, recalls=rec)
        new = {i for i in b.view - a.view if i[0] != 5000 and i in a.there}
        if new:
            t = (r.effects[0].op, 'title of the box' if r.effects[0].op == 'make' else ''); found[t] += 1; first.setdefault(t, (s, new))
    print(dict(found), first)
if __name__ == '__main__': main(Scene, int(sys.argv[1]), int(sys.argv[2]))
