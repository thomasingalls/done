"""Managers who are all equal. The rule in one piece, as Rule.lean says it, for trying it out. Nothing here is quick.

A statement is (by, kind, whom, heard). heard is a bit mask of the earlier statements that its maker had heard, and it is closed: whatever they name is in it too.
  I  lets whom in as a manager       O  puts whom out, or by is whom, and leaves
  L  "these manage" (whom is a tuple). It takes more than half of those who are asked, and at least two, who each sign the same list
  H  hands the owner's place to whom. If by is whom, takes it
  N  anything else, such as an edit. It changes no rights, and says what its maker had heard.

What an application chooses:
  takes  how many managers have to say the same before somebody is let in or put out. One is the plain rule. The last of them has heard of the others.
         Leaving needs nobody. Where fewer than that manage, all of them. The word of an owner is enough.
  owner  one person whom nobody else can put out, and who is asked first what came first. The others are asked only where the owner has said nothing, or both. An owner who has said nothing is not counted."""
from collections import namedtuple
import sys
sys.setrecursionlimit(100000)
Say = namedtuple('Say', 'by kind whom heard')
# has: who manages. lets: for which statements their maker had the right to make them. clear: for each person who was put out, who knows of all of that.
# said: which words about managers still stand. owner: whose the document is.
Roll = namedtuple('Roll', 'has lets clear said owner', defaults=[0, None])
def bits(m):
    while m:
        b = m & -m; yield b.bit_length() - 1; m ^= b
def mask(xs):
    m = 0
    for x in xs: m |= 1 << x
    return m
class Rule:
    alone = False       # the owner alone is asked, as it was in the first sketch
    def __init__(s, says, first, here=None, owner=None, takes=1, two=False):
        s.owner, s.takes = owner, 2 if two else takes
        s.t, s.first = says, frozenset(first); s.here = (1 << len(says)) - 1 if here is None else here; s.all = list(bits(s.here))
        s.knows = {n: (says[n].heard & s.here) | 1 << n for n in s.all}
        s.known = {n: mask(m for m in s.all if s.knows[m] >> n & 1) for n in s.all}              # who knows it
        s.of = {}
        for n in s.all: s.of[says[n].by] = s.of.get(says[n].by, 0) | 1 << n
        s.like = {}
        for n in s.all: s.like[says[n][1:3]] = s.like.get(says[n][1:3], 0) | 1 << n              # who says the same
        s.path = s.run()
    def kind(s, k, p): return s.like.get((k, p), 0)
    def favours(s, p): return s.kind('I', p) | s.kind('H', p)
    def every(s, k): return mask(n for n in s.all if s.t[n].kind == k)
    def most(s, asked, says):
        n = sum(1 for p in asked if says(p)); return 2 * n > len(asked) and n > 1
    # one after the other
    def carried(s, asked, owner, group, n):
        """More than half of those who are asked have signed this same list, whoever signed last knew of the others, and an owner is on it or has signed it."""
        t = s.t; signed = {t[m].by for m in bits(group & s.knows[n]) if t[m].kind == 'L' and t[m].whom == t[n].whom} & asked
        return s.most(asked if owner is None or owner in signed else asked - {owner}, signed.__contains__) and (len(signed) >= s.takes or signed == asked) and (owner is None or owner in t[n].whom or owner in signed)
    def offered(s, r, n): return any(s.t[m].by == r.owner for m in bits(r.said & s.knows[n] & s.kind('H', s.t[n].by)) if m != n)
    def says(s, r, n):
        """What still stands once this is said. Whoever says the opposite takes their own word back. Nobody has to wait who leaves, and nobody waits for an owner to be put out."""
        by, kind, p, _ = s.t[n]
        if kind in 'LN' or by not in r.has or not r.lets >> n & 1: return r
        back = s.kind('O', p) if kind == 'I' else s.kind('I', p) if kind == 'O' else s.every('H')
        clear = dict(r.clear).get(p, -1) >> n & 1; stands = clear if kind == 'I' else by != p != r.owner if kind == 'O' else by != p and by == r.owner and clear
        return r._replace(said=r.said & ~(back & s.of[by] & s.knows[n]) | (1 << n if stands else 0))
    def enough(s, r, n):
        t = s.t[n]; m = r.said & s.knows[n] & s.kind(t.kind, t.whom); yes = {s.t[x].by for x in bits(m)} | {t.by}
        return t.by == r.owner or len(yes) >= s.takes or r.has <= yes
    def then(s, r, n, asked, group):
        by, kind, p, _ = s.t[n]
        if kind == 'L':
            l = frozenset(p)
            if not l or not s.carried(asked, r.owner, group, n): return r
            lets = r.lets | s.known[n]; clear = dict(r.clear); said = r.said
            for q, m in s.of.items():
                if q not in l: lets &= ~m | s.knows[n]; clear[q] = clear.get(q, -1) & s.known[n]; said &= ~m
            for q in s.first | r.has | {x.whom for x in s.t if x.kind in 'IOH'}:
                if q not in l: clear[q] = clear.get(q, -1) & s.known[n]; said &= ~s.favours(q)
                else: said &= ~(s.kind('O', q) & s.knows[n])
            return Roll(l, lets, tuple(sorted(clear.items())), said, r.owner if r.owner in l else None)
        q = s.says(r, n)
        if kind == 'N' or by not in r.has or not r.lets >> n & 1: return q
        if kind == 'H': return q._replace(said=q.said & ~s.every('H') & ~s.kind('O', p), owner=p) if by == p and s.offered(r, n) else q
        if kind == 'I':
            if not dict(r.clear).get(p, -1) >> n & 1 or not s.enough(r, n): return q
            return q._replace(has=r.has | {p}, lets=r.lets | s.of.get(p, 0) & s.known[n], said=q.said if p in r.has else q.said & ~(s.kind('O', p) & s.knows[n]))
        if p not in r.has | asked or not r.has - {p} or by != p and (p == r.owner or not s.enough(r, n)): return q
        clear = dict(r.clear); clear[p] = clear.get(p, -1) & s.known[n]
        return Roll(r.has - {p}, r.lets & (~s.of.get(p, 0) | s.knows[n]), tuple(sorted(clear.items())), q.said & ~s.of.get(p, 0) & ~(s.favours(p) if p in r.has else s.favours(p) & ~s.knows[n]), None if r.owner == p else r.owner)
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
    def before(s, r, c, y):
        if s.knows[y] >> c & 1: return True
        if s.knows[c] >> y & 1: return False
        if r.owner is not None:
            a, b = s.went(r.owner, c, y), s.went(r.owner, y, c)
            if a != b: return a
            if s.alone: return False
        l = r.has if r.owner is None or a else r.has - {r.owner}
        return s.most(l, lambda p: s.went(p, c, y)) and not s.most(l, lambda p: s.went(p, y, c))
    def live(s, done, r):
        """What can still matter: whoever made it is in, or was let in by something that can, and that they knew of."""
        rest = [n for n in s.all if s.t[n].kind != 'N' and not done >> n & 1]; l = {n for n in rest if s.t[n].by in r.has and r.lets >> n & 1}
        while 1:
            more = {n for n in rest if n not in l and any(s.knows[n] >> g & 1 and (s.t[g].kind == 'I' and s.t[g].whom == s.t[n].by or s.t[g].kind == 'L' and s.t[n].by in s.t[g].whom) for g in l)}
            if not more: return mask(l)
            l |= more
    def groups(s, done, r, live):
        """The sets that come before all the rest, from the smallest. Each contains the one before."""
        l = list(bits(live)); out = set(); not_after = {c: mask(y for y in l if y != c and not s.before(r, c, y)) for c in l}
        for c in l:
            k = 1 << c; todo = [c]
            while todo:
                new = not_after[todo.pop()] & ~k; k |= new; todo += bits(new)
            out.add(k)
        return sorted(out, key=lambda k: bin(k).count('1'))
    def settle(s, r, ends):
        a = next(iter(ends)); every = some = None; said = -1
        for e in ends: every = e.lets if every is None else every & e.lets; some = e.lets if some is None else some | e.lets; said &= e.said
        clear = {}
        for e in ends:
            for p, m in e.clear: clear[p] = clear.get(p, -1) & m
        return Roll(a.has, every | r.lets & some, tuple(sorted(clear.items())), said, a.owner)
    def run(s):
        r = Roll(s.first, mask(n for n in s.all if s.t[n].by in s.first), (), 0, s.owner if s.owner in s.first else None); done = 0; path = [(0, r)]
        while 1:
            live = s.live(done, r); s.rest = live
            for k in s.groups(done, r, live):
                e = s.ends(r, k)
                if len({(x.has, x.owner) for x in e}) == 1: done |= k; r = s.settle(r, e); path.append((k, r)); break
            else: break
        s.done, s.roll = done, r; s.out = s.ends(r, s.rest); return path
    # answers
    def surely(s): return frozenset.intersection(*[r.has for r in s.out])
    def maybe(s): return frozenset.union(*[r.has for r in s.out])
    def owners(s): return frozenset(r.owner for r in s.out)
    def waits(s):
        """What has been said, and still needs others: (whom, in or out, who says so). Only where the answer is the same whatever came first."""
        w = {}
        for r in s.out:
            for m in bits(r.said):
                b, k, p, _ = s.t[m]
                if k == 'H' or (k == 'I') != (p in r.has): w.setdefault((k, p), set()).add(b)
        return w
    def edit(s, n):
        """1 it counts, -1 it does not, 0 nobody can say yet"""
        e = [r.lets >> n & 1 for r in s.out]
        return 1 if all(e) or any(e) and s.roll.lets >> n & 1 else -1 if not any(e) else 0
    def firm(s, k_index):
        """Who was asked has signed something that names all of it. Nobody can come before it any more, unless some of them contradict themselves."""
        k, r = s.path[k_index][0], s.path[k_index - 1][1]
        yes = lambda p, c: any(s.knows[w] >> c & 1 for w in bits(s.of.get(p, 0)))
        return all(r.owner is not None and yes(r.owner, c) or r.owner is None and s.most(r.has, lambda p: yes(p, c)) for c in bits(k))
def tell(text, first='A'):
    """'A I B | A I C 0 | M O A all'. The numbers are what its maker had heard."""
    t = []
    for line in text.split('|'):
        w = line.split(); by, kind = w[0][0], w[1]; who = None if kind == 'N' else tuple(w[2]) if kind == 'L' else w[2]; r = w[2:] if kind == 'N' else w[3:]; m = 0
        for x in (range(len(t)) if r == ['all'] else [int(x) for x in r[0].split(',')] if r else []): m |= 1 << x | t[x].heard
        t.append(Say(by, kind, who, m))
    return t
def show(r):
    a, b = r.surely(), r.maybe(); w = '; '.join(sorted(f"{''.join(sorted(v))} {'in' if k == 'I' else 'out' if k == 'O' else 'hands to'} {p}" for (k, p), v in r.waits().items())); o = r.owners()
    return ''.join(sorted(a)) + (' open:' + ''.join(sorted(b - a)) if b - a else '') + (' owner ' + ' or '.join(sorted(str(x) for x in o)) if o != {None} else '') + (f' ({w})' if w else '')
def play(text, first='A', **k): return show(Rule(tell(text, first), first, **k))
if __name__ == '__main__':
    for l in sys.stdin: print(play(l))
