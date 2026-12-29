"""The repaired version of Things."""
from world import *
import world
class Scene2(Scene):
    def __init__(c, recs, K, ok=None, once=None, recalls=None, knew=None, wide=None, base=False):
        c.wide = wide or (lambda r: True); c.base = base; c.args = dict(once=once, recalls=recalls, knew=knew, wide=wide)
        super().__init__(recs, K, ok, once, recalls, knew)
    def lost_in(c, m, chain):
        if m.first or m.spot.box is None: return False
        b = m.spot.box
        for z in [b] + chain(b):
            if z not in c.there: return True
            er = c.erased_by(z)
            if er and all(not c.seenby(r, e, m.at) for d, r, e in er): return True
            if c.gone(z) and all(not c.seenby(r, e, m.at) for d, r, e in c.cutm.get(z, [])): return True
        return False
    def lost(c, m):
        if not hasattr(c, 'lostset'):
            rounds = []; cur = frozenset(p.at for p in c.puts1 if c.lost_in(p, lambda b: []))
            while cur not in rounds:
                rounds.append(cur); t = c.tree([p for p in c.puts1 if p.at not in cur])
                cur = frozenset(p.at for p in c.puts1 if c.lost_in(p, lambda b: c.chain(t, b)))
            c.lostset = frozenset.intersection(*rounds[rounds.index(cur):]); c.swings = len(rounds) - rounds.index(cur) > 1
        return m.at in c.lostset
    def run(c):
        super().run()
        if not c.base: c.view = {i for i in c.view if c.open(i)}
    def did(c):
        # a bringing puts its thing somewhere only if nothing that counts made it here, and no bringing comes before it
        l = list(super().did()); own = {(r.name, n) for r, n, e in l if e.op == 'make'}; br = {}
        for r, n, e in l:
            if e.op == 'bring': br.setdefault(e.item, []).append((r.line, r.name, n))
        for r, n, e in l:
            if e.op == 'bring' and (e.item in own or min(br[e.item]) != (r.line, r.name, n)): continue
            yield r, n, e
    def whole(c, r, i):
        if c.wide(r): return True
        return all(c.maker(y) == r.who for y in c.ids if i in c.chain(c.L1, y))
    def cuts0(c, i): return [x for x in super().cuts0(i) if c.whole(x[1], i)]
    def erased_by(c, i): return [x for x in super().erased_by(i) if c.whole(x[1], i)]
    def couldread(c, w, r): return w == r.who or super().couldread(w, r)
    def reaches(c, inn, z, y, x):
        k = c.kind(z); return bool(k) and (k.put == 'everything' or (k.put != 'nothing' and (y == x or x in inn(y))))
    def readers(c, d):
        q = c.by[d[0]]; return Scene2(c.recs, c.K, ok=lambda r: c.ok(r) and c.couldread(r.who, q), base=True, **c.args)
    def open(c, i):
        for d, r, e in c.hides:
            if not hasattr(c, 'R'): c.R = {}
            if d not in c.R: c.R[d] = c.readers(d)
            q = c.R[d]
            for b in [i] + c.inn(i):
                for z in [b] + q.inn(b):
                    if any(x[0] == d for x in q.cutm.get(z, [])) and not q.letssee(z, b): return False
        return True
    def letssee(c, b, x):
        cu = c.cutm.get(b)
        if not cu or c.movedon(b): return True
        k = c.kind(b)
        if not k or k.put == 'nothing' or not any(z == b for z, y in c.S): return False
        if x == b or k.put == 'everything': return True
        return any((y == x or x in c.inn(y)) and b in c.inn(y) and all(not c.seenby(r, e, c.L[y].at) for d, r, e in cu) for y in c.L)
    def tree(c, l, sunk=False):
        t = {}
        for m in l:
            b = m.spot.box
            if b is not None and (b == m.item or m.item in c.chain(t, b)):
                if m.item not in t or (sunk and any(c.gone(z) and all(not c.seenby(r, e, m.at) for d, r, e in c.cutm.get(z, [])) for z in c.chain(t, m.item))): t[m.item] = replace(m, spot=Spot())
            else: t[m.item] = m
        return t
    def run(c):
        c.lost_ready = False
        Scene.run(c)
        c.L = c.tree([m for m in c.puts1 if not c.lost(m)], True)
        c.view = {i for i in c.ids if c.onview(i)}
        if not c.base: c.view = {i for i in c.view if c.open(i)}
    def did(c):
        l = [x for x in Scene.did(c) if (x[0].name, x[1]) not in getattr(c, 'off', ())]; own = {(r.name, n) for r, n, e in l if e.op == 'make'}; br = {}
        for r, n, e in l:
            if e.op == 'bring': br.setdefault(e.item, []).append((r.line, r.name, n))
        for r, n, e in l:
            if e.op == 'bring' and (e.item in own or min(br[e.item]) != (r.line, r.name, n)): continue
            yield r, n, e
    def world(c, who, off=()):
        s = Scene2.__new__(Scene2); s.off = off
        Scene2.__init__(s, c.recs, c.K, ok=lambda r: c.ok(r) and who(r.who), base=True, **c.args); return s
    def hid(q, d, b): return any(any(x[0] == d for x in q.cutm.get(z, [])) and not q.letssee(z, b) for z in [b] + q.inn(b))
    def open(c, i):
        by = {d: c.by[d[0]] for d, r, e in c.hides}
        for d in by:
            q = c.world(lambda w: c.couldread(w, by[d]))
            for b in [i] + c.inn(i):
                if not q.hid(d, b): continue
                more = [by[x] for x in by if x != d and not c.world(lambda w: c.couldread(w, by[d]), (x,)).hid(d, b)]
                if not more or c.world(lambda w: c.couldread(w, by[d]) or any(c.couldread(w, m) for m in more)).hid(d, b): return False
        return True
