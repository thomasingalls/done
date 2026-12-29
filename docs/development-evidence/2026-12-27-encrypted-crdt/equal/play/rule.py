"""Managers who are all equal. The rule in one piece, as Equal.lean says it, for trying it out. Nothing here is quick.

A statement is (by, kind, whom, heard). heard is a bit mask of the earlier statements that its maker had heard, and it is closed: whatever they name is in it too.
  I  lets whom in as a manager       O  puts whom out, or by is whom, and leaves
  L  "these manage" (whom is a tuple). It takes more than half of those who are asked, and at least two, who each sign the same list
  N  anything else, such as an edit. It changes no rights, and says what its maker had heard.

Two variations, which Equal.lean does not have:
  owner  one person whom nobody else can put out, and who alone is asked what came first
  two    letting a manager in or putting one out works only once a second manager, who had heard of the first, has said the same, and nothing became of that person in between. Leaving needs
         nobody, and whoever manages alone acts alone. (Until 29 December the second was only looked for among what was read together, so it was never found, and nobody could be put out at all.)"""
from collections import namedtuple
import sys
sys.setrecursionlimit(100000)
Say = namedtuple('Say', 'by kind whom heard')
# has: who manages. lets: for which statements their maker had the right to make them. clear: for each person who was put out, who knows of all of that.
# since: only with `two`. For each person who was let in or put out, which statements know of the last time.
Roll = namedtuple('Roll', 'has lets clear since', defaults=[()])
def bits(m):
    while m:
        b = m & -m; yield b.bit_length() - 1; m ^= b
def mask(xs):
    m = 0
    for x in xs: m |= 1 << x
    return m
class Rule:
    def __init__(s, says, first, here=None, owner=None, two=False):
        s.owner, s.two = owner, two
        s.t, s.first = says, frozenset(first); s.here = (1 << len(says)) - 1 if here is None else here; s.all = list(bits(s.here))
        s.knows = {n: (says[n].heard & s.here) | 1 << n for n in s.all}
        s.known = {n: mask(m for m in s.all if s.knows[m] >> n & 1) for n in s.all}              # who knows it
        s.of = {}
        for n in s.all: s.of[says[n].by] = s.of.get(says[n].by, 0) | 1 << n
        s.path = s.run()
    def most(s, asked, says):
        if s.owner in asked: return says(s.owner)
        n = sum(1 for p in asked if says(p)); return 2 * n > len(asked) and n > 1
    # one after the other
    def carried(s, asked, group, n):
        """More than half of those who are asked have signed this same list, and whoever signed last knew of the others."""
        t = s.t; signed = {t[m].by for m in bits(group & s.knows[n]) if t[m].kind == 'L' and t[m].whom == t[n].whom}; return s.most(asked, signed.__contains__)
    def then(s, r, n, asked, group):
        by, kind, p, _ = s.t[n]
        if kind == 'L':
            l = frozenset(p)
            if not l or not s.carried(asked, group, n): return r
            lets = r.lets | s.known[n]; clear = dict(r.clear)
            for q, m in s.of.items():
                if q not in l: lets &= ~m | s.knows[n]; clear[q] = clear.get(q, -1) & s.known[n]
            for q in s.first | r.has | {x.whom for x in s.t if x.kind in 'IO'}:
                if q not in l: clear[q] = clear.get(q, -1) & s.known[n]
            return Roll(l, lets, tuple(sorted(clear.items())), tuple((q, s.known[n]) for q in sorted(l | r.has)) if s.two else ())
        if by not in r.has or not r.lets >> n & 1: return r
        new = dict(r.since).get(p, -1)
        if s.two and len(r.has) > 1 and not (kind == 'O' and by == p) and not any(s.t[m].by != by and s.t[m][1:3] == (kind, p) and s.t[m].by in r.has and r.lets >> m & new >> m & 1 for m in bits(s.knows[n])): return r
        since = tuple(sorted({**dict(r.since), p: new & s.known[n]}.items())) if s.two else ()
        if s.owner == p and kind == 'O' and by != p: return r
        clear = dict(r.clear)
        if kind == 'I':
            if not clear.get(p, -1) >> n & 1: return r
            return Roll(r.has | {p}, r.lets | s.of.get(p, 0) & s.known[n], r.clear, since)
        if p not in r.has | asked or not r.has - {p}: return r
        clear[p] = clear.get(p, -1) & s.known[n]
        return Roll(r.has - {p}, r.lets & (~s.of.get(p, 0) | s.knows[n]), tuple(sorted(clear.items())), since)
    def ends(s, r, group):
        """What can come out, over all orders that fit with what their makers had heard."""
        at = {0: {r}}; g = list(bits(group))
        for _ in g:
            nxt = {}
            for d, rs in at.items():
                for n in g:
                    if not d >> n & 1 and not s.knows[n] & group & ~d & ~(1 << n): nxt.setdefault(d | 1 << n, set()).update(s.then(x, n, r.has, group) for x in rs)
            at = nxt
        return set().union(*at.values())
    # what most had heard first
    def went(s, p, c, y): return any(s.knows[w] >> c & 1 and not s.knows[w] >> y & 1 for w in bits(s.of.get(p, 0)))
    def before(s, asked, c, y):
        if s.knows[y] >> c & 1: return True
        if s.knows[c] >> y & 1: return False
        return s.most(asked, lambda p: s.went(p, c, y)) and not s.most(asked, lambda p: s.went(p, y, c))
    def live(s, done, r):
        """What can still matter: whoever made it is in, or was let in by something that can, and that they knew of."""
        rest = [n for n in s.all if s.t[n].kind != 'N' and not done >> n & 1]; l = {n for n in rest if s.t[n].by in r.has and r.lets >> n & 1}
        while 1:
            more = {n for n in rest if n not in l and any(s.knows[n] >> g & 1 and (s.t[g].kind == 'I' and s.t[g].whom == s.t[n].by or s.t[g].kind == 'L' and s.t[n].by in s.t[g].whom) for g in l)}
            if not more: return mask(l)
            l |= more
    def groups(s, done, r, live):
        """The sets that come before all the rest, from the smallest. Each contains the one before."""
        l = list(bits(live)); out = set(); not_after = {c: mask(y for y in l if y != c and not s.before(r.has, c, y)) for c in l}
        for c in l:
            k = 1 << c; todo = [c]
            while todo:
                new = not_after[todo.pop()] & ~k; k |= new; todo += bits(new)
            out.add(k)
        return sorted(out, key=lambda k: bin(k).count('1'))
    def settle(s, r, ends):
        has = next(iter(ends)).has; every = some = None
        for e in ends: every = e.lets if every is None else every & e.lets; some = e.lets if some is None else some | e.lets
        clear = {}
        for e in ends:
            for p, m in e.clear: clear[p] = clear.get(p, -1) & m
        since = {}
        for e in ends:
            for p, m in e.since: since[p] = since.get(p, -1) & m
        return Roll(has, every | r.lets & some, tuple(sorted(clear.items())), tuple(sorted(since.items())))
    def run(s):
        r = Roll(s.first, mask(n for n in s.all if s.t[n].by in s.first), ()); done = 0; path = [(0, r)]
        while 1:
            live = s.live(done, r); s.rest = live
            for k in s.groups(done, r, live):
                e = s.ends(r, k)
                if len({x.has for x in e}) == 1: done |= k; r = s.settle(r, e); path.append((k, r)); break
            else: break
        s.done, s.roll = done, r; s.out = s.ends(r, s.rest); return path
    # answers
    def surely(s): return frozenset.intersection(*[r.has for r in s.out])
    def maybe(s): return frozenset.union(*[r.has for r in s.out])
    def edit(s, n):
        """1 it counts, -1 it does not, 0 nobody can say yet"""
        e = [r.lets >> n & 1 for r in s.out]
        return 1 if all(e) or any(e) and s.roll.lets >> n & 1 else -1 if not any(e) else 0
    def firm(s, k_index):
        """More than half of those who were asked have signed something that names all of it. Nobody can come before it any more, unless some of them contradict themselves."""
        k, asked = s.path[k_index][0], s.path[k_index - 1][1].has
        return all(s.most(asked, lambda p: any(s.knows[w] >> c & 1 for w in bits(s.of.get(p, 0)))) for c in bits(k))
def tell(text, first='A'):
    """'A I B | A I C 0 | M O A all'. The numbers are what its maker had heard."""
    t = []
    for line in text.split('|'):
        w = line.split(); by, kind = w[0][0], w[1]; who = None if kind == 'N' else tuple(w[2]) if kind == 'L' else w[2]; r = w[2:] if kind == 'N' else w[3:]; m = 0
        for x in (range(len(t)) if r == ['all'] else [int(x) for x in r[0].split(',')] if r else []): m |= 1 << x | t[x].heard
        t.append(Say(by, kind, who, m))
    return t
def show(r):
    a, b = r.surely(), r.maybe(); return ''.join(sorted(a)) + (' open:' + ''.join(sorted(b - a)) if b - a else '')
def play(text, first='A'): r = Rule(tell(text, first), first); return show(r)
if __name__ == '__main__':
    for l in sys.stdin: print(play(l))
