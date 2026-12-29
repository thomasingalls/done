"""Histories by somebody who had not made the rule. checked.py seed seconds [name]
  founder  one cheat began the document alone, let in two to four honest people, was put out, and all confirmed. Then he and a friend whom he invents sign up to five lies.
           `lone` is the rule as it was until 29 December: one voice was enough if nobody else could be asked.
  devices  the price of that change. The founder is honest, and lets people in on a phone and a laptop, apart from each other. One of these turns bad.
  friends  one of four managers lets in as many friends as he likes, all are put out, and all honest people confirm. Then they lie.
  worst    any history in which nothing is open, by anybody and in any mixture. Then late words by people who are not on the list, and who were never more than half of those who managed.
           Is the list that was there still a possible one? Proved for changes made one after the other (`at_worst_open`).
  apart    `Apart.apart`. everybody  `Apart.everybody`. quarrel  `Apart.quarrel`."""
from rule import *
from tries import grow, outs, P
import random, sys, time, collections
class Lone(Rule):
    def most(s, asked, says): return says(s.owner) if s.owner in asked else 2 * sum(1 for p in asked if says(p)) > len(asked)
class Hist:
    def __init__(s): s.t = []
    def all(s): return (1 << len(s.t)) - 1
    def up(s, ns):
        m = 0
        for n in ns: m |= 1 << n | s.t[n].heard
        return m
    def say(s, by, k, w=None, m=None): s.t.append(Say(by, k, w, s.all() if m is None else m)); return len(s.t) - 1
def founder(r):
    h = Hist(); hon = 'ABCD'[:r.randint(2, 4)]; inn = ['M']
    for q in hon:
        h.say(r.choice(inn), 'I', q); inn.append(q)
        for p in inn:
            if r.random() < .4: h.say(p, 'N')
    x = len(h.t); h.say(r.choice(hon), 'O', 'M')
    for _ in range(r.randint(1, 2)):
        for p in hon: h.say(p, 'N')
    n0 = len(h.t); low = h.up(r.sample(range(x), r.randint(0, min(2, x))))
    for i in range(r.randint(1, 5)):
        by = r.choice('MMN') if i else 'M'; k = r.choice('OOOI') if by == 'N' else r.choice('IIO')
        h.say(by, k, r.choice(hon) if k == 'O' else 'N', h.all() if by == 'N' and r.random() < .5 else low | h.up(range(n0, len(h.t))))
    return h.t, 'M', hon, n0
def devices(r):
    h = Hist(); people = ['B', 'C', 'M']; r.shuffle(people); own = [0, 0]; k = r.randint(2, 3)
    for q in people[:k]:
        d = r.randint(0, 1); n = h.say('A', 'I', q, own[d]); own[d] |= h.up([n])
        if r.random() < .3: own = [own[0] | own[1]] * 2
    if 'M' not in people[:k]: h.say('A', 'I', 'M')
    hon = ['A'] + [p for p in people[:k] if p != 'M']
    for p in hon + ['M']:
        if r.random() < .5: h.say(p, 'N')
    h.say(r.choice(hon), 'O', 'M')
    for p in hon: h.say(p, 'N')
    n0 = len(h.t); low = h.up([i for i in range(n0) if h.t[i].kind == 'I' and h.t[i].whom == 'M'][:1])
    for _ in range(r.randint(1, 4)): k = r.choice('OOOI'); h.say('M', k, r.choice(hon) if k == 'O' else 'N', low | h.up(range(n0, len(h.t))))
    return h.t, 'A', ''.join(hon), n0
def friends(r):
    h = Hist(); hon = 'ABC'; f = 'NOPQ'[:r.randint(1, 4)]; che = 'M' + f
    for q in f: h.say('M', 'I', q)
    base = h.all(); who = r.choice(hon)
    for q in che: h.say(who, 'O', q)
    for p in hon: h.say(p, 'N')
    n0 = len(h.t); m = base
    for q in r.sample(hon, 3): m |= h.up([h.say('M', 'O', q, m)])
    for q in f: h.say(q, 'N', None, m)
    return h.t, 'ABCM', hon, n0
def judge(x, hon):
    a, b, hon = x.surely(), x.maybe(), set(hon)
    if a == b == hon: return '1 as before'
    if not hon & b: return '5 taken: no honest person is there any more'
    if a >= hon: return '2 all honest people are certain, and somebody else is open or in'
    if a & hon: return '3 open, and somebody honest decides alone'
    return '4 open, and nobody honest decides alone'
def compare(gen, secs, seed):
    T = {k: collections.Counter() for k in (Lone, Rule)}; t0 = time.time(); i = 0
    while time.time() - t0 < secs:
        i += 1; s, f, hon, n0 = gen(random.Random(seed * 1000003 + i)); b = Rule(s[:n0], f)
        if not b.surely() == b.maybe() == set(hon): continue
        for K in T: T[K][judge(K(s, f), hon)] += 1
    for K in T: print(f'{gen.__name__:9} {K.__name__.lower():5} {sum(T[K].values())} histories:', '; '.join(f'{k}: {n}' for k, n in sorted(T[K].items())))
def worst(r):
    f = P[:r.randint(1, 3)]; s = grow(r, [], r.randint(1, 7), P); a = Rule(s, f)
    if a.rest: return None
    l = a.roll.has; o = [p for p in P + 'XY' if p not in l]
    if not o: return None
    t = grow(r, s, r.randint(1, 4), P + 'XY', only=o, kinds='IIOOONN'); late = {x.by for x in t[len(s):]}
    if any(2 * len(late & x.has) > len(x.has) and len(late & x.has) > 1 for _, x in a.path): return None
    return l in outs(Rule(t, f))
def past(r):
    f = P[:r.randint(1, 3)]; s = grow(r, [], r.randint(0, 6), P); return f, s, Rule(s, f)
def apart(r):
    f, s, a = past(r)
    if a.rest: return None
    l = sorted(a.roll.has); by = r.sample(l, r.randint(1, len(l))); m = (1 << len(s)) - 1; v = []
    for p in by:
        for _ in range(r.randint(1, 2)):
            k = r.choice('IO'); w = r.choice(P + 'XY') if k == 'I' else r.choice([q for q in l if q not in by] or [None]); v.append(Say(p, k, w, m) if w else Say(p, 'N', None, m))
    gone = {x.whom for x in v if x.kind == 'O'}; return outs(Rule(s + v, f)) == {frozenset((set(l) | {x.whom for x in v if x.kind == 'I'}) - gone)}
def everybody(r):
    f, s, a = past(r); c = sorted(a.maybe()); t = list(s)
    if not a.rest: return None
    for p in r.sample(c, len(c)):
        for q in c: t.append(Say(p, 'I', q, (1 << len(t)) - 1))
    return outs(Rule(t, f)) == {frozenset(c)}
def quarrel(r):
    f, s, a = past(r)
    if a.rest or len(a.roll.has) < 2: return None
    x, y = r.sample(sorted(a.roll.has), 2); m = (1 << len(s)) - 1; return outs(Rule(s + [Say(x, 'O', y, m), Say(y, 'O', x, m)], f)) == {a.roll.has - {x}, a.roll.has - {y}}
if __name__ == '__main__':
    seed, secs = int(sys.argv[1]), float(sys.argv[2]); which = sys.argv[3:] or ['founder', 'devices', 'friends', 'worst', 'apart', 'everybody', 'quarrel']
    for w in which:
        g = globals()[w]
        if w in ('founder', 'devices', 'friends'): compare(g, secs / len(which), seed); continue
        t0 = time.time(); n = bad = skip = i = 0
        while time.time() - t0 < secs / len(which):
            i += 1; x = g(random.Random(seed * 1000003 + i)); n += x is not None; skip += x is None; bad += x is False
            if x is False and bad < 3: print('  FAILS', w, seed * 1000003 + i)
        print(f'{w:9} {n} histories, {bad} failures, {skip} did not apply')
