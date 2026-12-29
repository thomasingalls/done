"""Things.lean, line by line, in Python, for small scenes. Used only to look for histories in which a statement fails."""
from dataclasses import dataclass, field, replace
from typing import Optional
import itertools
Id = tuple  # (act, nth)
@dataclass(frozen=True)
class Slot:
    t: str = 'loose'; a: object = None; b: object = None; below: bool = True
    # under key=a ; beside to=a next=b below ; dated last=a ; over these=a
@dataclass(frozen=True)
class Spot:
    box: Optional[Id] = None; slot: Slot = Slot()
@dataclass(frozen=True)
class Scope:
    these: tuple = (); within: tuple = (); between: tuple = (); alike: tuple = ()
@dataclass(frozen=True)
class Eff:
    op: str; kind: int = 0; spot: Optional[Spot] = None; item: Optional[Id] = None; scope: Optional[Scope] = None; cover: Optional[Id] = None; maker: int = -1
    saw: tuple = (); label: Optional[int] = None; which: int = 0
@dataclass(frozen=True)
class Rec:
    name: int; who: int; effects: tuple; line: int = 0; above: Optional[int] = None; day: int = 0
@dataclass
class Kind:
    put: str = 'itself'; moved: bool = False; keep: bool = True
@dataclass
class Putting:
    at: Id; item: Id; spot: Spot; line: int; saw: tuple; first: bool
    def key(s): return (s.line, s.at[0], s.at[1])
class Scene:
    def __init__(c, recs, K, ok=None, once=None, recalls=None, knew=None):
        c.recs = list(recs); c.by = {r.name: r for r in recs}; c.K = K
        c.ok = ok or (lambda r: True); c.once = once or (lambda r: True)
        c.recalls = recalls or (lambda w: True); c.knew = knew or (lambda w, n: False); c.memo = {}
        c.run()
    def did(c):
        for r in c.recs:
            if c.ok(r):
                for n, e in enumerate(r.effects): yield r, n, e
    def run(c):
        c.D = list(c.did())
        # used
        used = set(e.spot.box for r, n, e in c.D if e.spot and e.spot.box)
        ch = True
        while ch:
            ch = False
            for r in c.recs:
                for n, e in enumerate(r.effects):
                    if e.op == 'make' and e.spot.box and c.once(r) and c.K[e.kind].keep and (r.name, n) in used and e.spot.box not in used: used.add(e.spot.box); ch = True
        c.used = used
        c.makes = []
        for r in c.recs:
            for n, e in enumerate(r.effects):
                if e.op == 'make' and (c.ok(r) or (c.once(r) and c.K[e.kind].keep and (r.name, n) in used)): c.makes.append(Putting((r.name, n), (r.name, n), e.spot, r.line, e.saw, True))
                if e.op == 'bring' and c.ok(r): c.makes.append(Putting((r.name, n), e.item, e.spot, r.line, e.saw, True))
        c.there = {m.item for m in c.makes}
        c.puts = c.makes + [Putting((r.name, n), e.item, e.spot, r.line, e.saw, False) for r, n, e in c.D if e.op == 'put' and e.item in c.there]
        c.puts.sort(key=Putting.key)
        c.lifts = {(e.cover, e.item) for r, n, e in c.D if e.op == 'lift'}
        c.hides = [((r.name, n), r, e) for r, n, e in c.D if e.op == 'hide']; c.erases = [((r.name, n), r, e) for r, n, e in c.D if e.op == 'erase']
        c.ids = sorted({p.item for p in c.puts} | {(r.name, n) for r in c.recs for n, e in enumerate(r.effects) if e.op == 'make'})
        c.puts1 = [m for m in c.puts if not c.undone(m)]
        c.L1 = c.tree(c.puts1)
        c.place = {}
        c.cutm = {i: c.cuts0(i) for i in c.ids}
        c.saves()
        c.L = c.tree([m for m in c.puts1 if not c.lost(m)])
        c.view = {i for i in c.ids if c.onview(i)}
    def undone(c, m): return (not m.first) and any(m.at in e.scope.these and (d, m.at) not in c.lifts for d, r, e in c.hides)
    def chain(c, t, i):
        out = []; m = t.get(i)
        while m and m.spot.box:
            out.append(m.spot.box); m = t.get(m.spot.box)
            assert len(out) < 99
        return out
    def tree(c, l):
        t = {}
        for m in l:
            b = m.spot.box; inside = False
            if b is not None: inside = (b == m.item) or m.item in c.chain(t, b)
            if inside:
                if m.item not in t: t[m.item] = replace(m, spot=Spot())
            else: t[m.item] = m
        return t
    def placeof(c, at):
        if at in c.place: return c.place[at]
        r = c.by.get(at[0]); p = None
        if r and at[1] < len(r.effects) and r.effects[at[1]].spot:
            s = r.effects[at[1]].spot.slot
            if s.t in ('beside', 'dated'):
                base = [] if s.a is None else c.placeof(s.a)
                if base is not None: p = base + [((1 if (s.t == 'dated' or s.below) else -1), r.day if s.t == 'dated' else 0) + at]
        c.place[at] = p; return p
    @staticmethod
    def before(p, q):
        f = lambda p: [x for s in p for x in s] + [0]
        return f(p) < f(q)
    def saw_acts(c, n): r = c.by.get(n); return {i[0] for e in r.effects for i in e.saw} if r else set()
    def label(c, i):
        r = c.by.get(i[0])
        return None if not r or i[1] >= len(r.effects) or not r.effects[i[1]].spot else (r.effects[i[1]].spot.box, r.effects[i[1]].label)
    old_rule = False  # as it was until somebody attacked it: a clearing goes by who made a thing, and by places alone
    def knew_of(c, n, d, seen=()):
        s = c.saw_acts(n) - set(seen)
        return d in s or any(c.knew_of(x, d, (*seen, n, *s)) for x in s)
    def unaware(c, d, i, b):
        '''It lies in there, and nobody who put it there, or put what it lies in there, had heard of `d`.'''
        m = c.L1.get(i)
        while m and m.spot.box and not c.knew_of(m.at[0], d):
            if m.spot.box == b: return True
            m = c.L1.get(m.spot.box)
        return False
    def covers(c, d, r, e, i):
        if i in e.scope.these: return True
        if c.old_rule and r.name in c.saw_acts(i[0]): return False
        if any(b in c.chain(c.L1, i) if c.old_rule else c.unaware(r.name, i, b) for b in e.scope.within): return True
        li = c.label(i)
        if li and li[1] is not None and not c.knew_of(i[0], r.name) and any(c.label(b) == li for b in e.scope.alike): return True
        m = c.L1.get(i); at = i if c.old_rule else m and m.at; q = at and c.placeof(at)
        if q is not None and (c.old_rule or not c.knew_of(at[0], r.name)):
            for x, y in e.scope.between:
                a, b = c.placeof(x), c.placeof(y)
                if a is not None and b is not None and c.before(a, q) and c.before(q, b) and (c.old_rule or c.boxat(x) == m.spot.box): return True
        return False
    def boxat(c, at): r = c.by.get(at[0]); return r.effects[at[1]].spot.box if r and at[1] < len(r.effects) and r.effects[at[1]].spot else -1
    def cuts0(c, i): return [(d, r, e) for d, r, e in c.hides if (d, i) not in c.lifts and c.covers(d, r, e, i)]
    def erased_by(c, i): return [(d, r, e) for d, r, e in c.erases if c.covers(d, r, e, i)]
    def seenby(c, r, e, n): return n in e.saw or n in e.scope.these
    def kind(c, i):
        for r in c.recs:
            for n, e in enumerate(r.effects):
                if e.op == 'make' and (r.name, n) == i: return c.K[e.kind]
                if e.op == 'bring' and e.item == i: return c.K[e.kind]
    def maker(c, i):
        for r in c.recs:
            for n, e in enumerate(r.effects):
                if e.op == 'make' and (r.name, n) == i: return r.who
                if e.op == 'bring' and e.item == i: return e.maker
    def movedon(c, b): return c.kind(b) and c.kind(b).moved and any(m.item == b and not m.first and all(not c.seenby(r, e, m.at) for d, r, e in c.cutm.get(b, [])) for m in c.puts)
    def couldread(c, w, r): return c.recalls(w) or c.knew(w, r.name)
    def reaches(c, inn, z, y, x):
        k = c.kind(z)
        if not k: return False
        return (k.put == 'everything' and all(c.couldread(c.maker(y), r) for d, r, e in c.cutm.get(z, []))) or (k.put != 'nothing' and (y == x or x in inn(y)))
    def saves(c):
        S = set(); P = set(); in1 = lambda y: c.chain(c.L1, y)
        ch = True
        while ch:
            ch = False
            for y in c.ids:
                for z in in1(y):
                    if (z, y) not in P and (not c.cutm.get(z) or c.movedon(z) or any((z, y2) in S and c.reaches(in1, z, y2, y) for y2 in c.ids)): P.add((z, y)); ch = True
                bx = in1(y)
                for k, b in enumerate(bx):
                    if (b, y) in S or c.cutm.get(y): continue
                    if not any(m.item == y and m.first and m.spot.box and (m.spot.box == b or b in in1(m.spot.box)) for m in c.puts): continue
                    if any(c.seenby(r, e, y) for d, r, e in c.cutm.get(b, [])): continue
                    if all((z, y) in P for z in bx[:k]): S.add((b, y)); ch = True
        c.S = S
    def gone(c, z): return bool(c.cutm.get(z)) and not c.movedon(z) and all(c.kind(z).put == 'nothing' for (b, y) in c.S if b == z)
    def lost(c, m):
        if m.first or m.spot.box is None: return False
        b = m.spot.box
        for z in [b] + c.chain(c.L1, b):
            if z not in c.L1: return True
            er = c.erased_by(z)
            if er and all(not c.seenby(r, e, m.at) for d, r, e in er): return True
            if c.gone(z) and all(not c.seenby(r, e, m.at) for d, r, e in c.cutm.get(z, [])): return True
        return False
    def inn(c, i): return c.chain(c.L, i)
    def letssee(c, b, x):
        if not c.cutm.get(b) or c.movedon(b): return True
        return any(z == b and ((x == b and c.kind(b).put != 'nothing') or c.reaches(c.inn, b, y, x)) for z, y in c.S)
    def onview(c, i): return i in c.L and all(b in c.L and not c.erased_by(b) and c.letssee(b, i) for b in [i] + c.inn(i))
    def page(c, b):
        l = [i for i in c.view if c.L[i].spot.box == b]
        f = lambda p: [x for s in p for x in s] + [0]
        a = sorted((i for i in l if c.placeof(c.L[i].at) is not None), key=lambda i: f(c.placeof(c.L[i].at)))
        return a + sorted((i for i in l if c.placeof(c.L[i].at) is None), key=lambda i: c.L[i].key())
    def field(c, b, key):
        l = [i for i in c.view if c.L[i].spot == Spot(b, Slot('under', key))]
        return sorted((v for v in l if not any(v in c.L[u].saw for u in l)), key=lambda i: c.L[i].key(), reverse=True)
