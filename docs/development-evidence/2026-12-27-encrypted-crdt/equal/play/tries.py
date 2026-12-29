"""Random histories against the statements that Equal.lean proves, and some that it does not. tries.py seed seconds [name]"""
from rule import *
import random, sys, time
P = 'ABCDE'
def grow(r, t, n, people, base=0, only=None, kinds='IIOOONNNL', first='A'):
    """n more statements by anybody, who name whatever they like of what is there, but always all of `base`."""
    t = list(t)
    for _ in range(n):
        by = r.choice(only or people); k = r.choice(kinds); w = None if k == 'N' else tuple(sorted(r.sample(people, min(len(people), r.randint(1, 3))))) if k == 'L' else r.choice(people)
        m = base
        if len(t):
            x = r.random()
            if x < .35: m = (1 << len(t)) - 1
            elif x < .45: pass
            else:
                for j in r.sample(range(len(t)), min(len(t), r.choice([1, 1, 2]))): m |= 1 << j | t[j].heard
        if r.random() < .7:            # most people know what they themselves signed
            for j in range(len(t)):
                if t[j].by == by: m |= 1 << j | t[j].heard
        t.append(Say(by, k, w, m))
    return t
def outs(rule): return frozenset(r.has for r in rule.out)
def onto(s, f):
    n = len(s); all_ = (1 << n) - 1; return list(s) + [Say(b, k, w, m << n | all_) for b, k, w, m in f]
def plain(h, v):
    if v.by not in h: return h
    return h | {v.whom} if v.kind == 'I' else h - {v.whom} if v.kind == 'O' and h - {v.whom} else h
def rest(s): return not s.rest
def t_somebody(r):
    x = Rule(grow(r, [], r.randint(1, 9), P[:r.randint(2, 5)]), P[:r.randint(1, 2)]); return all(o.has for o in x.out)
def t_plain(r):
    f = P[:r.randint(1, 3)]; s = grow(r, [], r.randint(0, 7), P); a = Rule(s, f); v = grow(r, s, 1, P, (1 << len(s)) - 1, kinds='IONO'); b = Rule(v, f); return outs(b) == {plain(h, v[-1]) for h in outs(a)}
def t_today(r):
    f = P[:r.randint(1, 3)]; s = grow(r, [], r.randint(0, 7), P); a = Rule(s, f)
    if a.rest: return None
    n = grow(r, [], r.randint(1, 5), P); return outs(Rule(onto(s, n), f)) == outs(Rule(n, a.roll.has))
def t_outsiders(r):
    f = P[:r.randint(1, 3)]; s = grow(r, [], r.randint(0, 6), P); a = Rule(s, f)
    if a.rest: return None
    o = [p for p in P + 'XYZ' if p not in a.roll.has]
    # the point stays if everything of s is before what is new: here everybody who is in has said that they know all of s
    for p in sorted(set(f) | a.maybe()): s = s + [Say(p, 'N', None, (1 << len(s)) - 1)]
    if r.random() < .5: s += []
    a = Rule(s, f)
    t = grow(r, s, r.randint(1, 5), P + 'XYZ', only=o); b = Rule(t, f)
    # is s still one of the fixed points?
    d = 0; at = False
    for k, roll in b.path:
        d |= k
        if d == a.done: at = True
    return None if not at else outs(b) == outs(a)
def t_strangers(r):
    f = P[:r.randint(1, 2)]; s = grow(r, [], r.randint(1, 7), P); a = Rule(s, f); t = s; perm = None
    t = grow(r, s, r.randint(1, 3), P + 'XYZ', only='XYZ')
    n = len(t); order = list(range(len(s))); return outs(Rule(t, f)) == outs(a)
def t_settles(r):
    """something is open, and more than half of those who are asked, and at least two, sign one list, one after the other"""
    f = P[:r.randint(1, 5)]; s = grow(r, [], r.randint(1, 8), P); a = Rule(s, f)
    if not a.rest or len(a.roll.has) < 2: return None
    asked = sorted(a.roll.has); l = tuple(sorted(r.sample(P, r.randint(1, 4)))); k = len(asked) // 2 + 1; t = s
    for p in r.sample(asked, k): t = t + [Say(p, 'L', l, (1 << len(t)) - 1)]
    return outs(Rule(t, f)) == {frozenset(l)}
def t_names(r):
    f = P[:r.randint(1, 3)]; s = grow(r, [], r.randint(1, 8), P); q = dict(zip(P, r.sample(P, 5)))
    # other names, and another order that fits
    left = list(range(len(s))); o = []
    while left:
        n = r.choice([n for n in left if not any(s[n].heard >> m & 1 for m in left if m != n)]); left.remove(n); o.append(n)
    new = {n: i for i, n in enumerate(o)}
    t = [Say(q[s[n].by], s[n].kind, None if s[n].whom is None else tuple(sorted(q[x] for x in s[n].whom)) if s[n].kind == 'L' else q[s[n].whom], mask(new[m] for m in bits(s[n].heard))) for n in o]
    return outs(Rule(t, [q[p] for p in f])) == {frozenset(q[p] for p in h) for h in outs(Rule(s, f))}
def t_stays(r):
    """E5. Honest people HH.. A history in which at every moment more than half of those who might manage then are honest, and have confirmed what came next."""
    hon = 'ABC'; che = 'MN'; s = [Say('A', 'I', 'B', 0)]
    def conf(ps):
        for p in ps: s.append(Say(p, 'N', None, (1 << len(s)) - 1))
    f = 'A' if r.random() < .5 else 'AB'
    if f == 'AB': s = []
    conf('AB'); s.append(Say(r.choice('AB'), 'I', 'C', (1 << len(s)) - 1)); conf('ABC')
    n0 = len(s)
    for _ in range(r.randint(1, 4)):
        roll = Rule(s, f)
        by = r.choice(sorted(roll.surely())); k = r.choice('IO'); w = r.choice(che); s.append(Say(by, k, w, (1 << len(s)) - 1)); conf([p for p in 'ABC' if r.random() < 1])
    a = Rule(s, f)
    if a.rest: return None
    o = [p for p in 'MNXYZ' if p not in a.roll.has]; t = grow(r, s, r.randint(1, 5), 'ABCMNXYZ', only=o); b = Rule(t, f)
    return outs(a) == outs(b)
def quarrel(r):
    """Three honest managers and two cheats. Some of them say things apart from each other. Then honest people have heard all of it, and somebody who is on every list, or most of them
    together, says of everybody whose place is open whether they are in. All honest people confirm that."""
    f = 'ABCMN'; s = []; full = lambda: (1 << len(s)) - 1
    apart = [r.choice(f) for _ in range(r.randint(2, 4))]; own = {}
    for p in apart:
        m = own.get(p, 0)
        if p in 'ABC' and r.random() < .3: m = full()
        s.append(Say(p, r.choice('OOI'), r.choice('ABCMNXY'), m)); own[p] = m | 1 << len(s) - 1
    for p in 'ABC':
        if r.random() < .5: s.append(Say(p, 'N', None, own.get(p, 0) | (1 << len(s)) - 1 if r.random() < .5 else own.get(p, 0)))
    a = Rule(s, f)
    if not a.rest: return None
    sure, may = a.surely(), a.maybe(); hon = [p for p in 'ABC' if p in sure]; keep = [p for p in 'ABC' if p in may]
    if hon:
        by = r.choice(hon)
        for q in sorted(may, key=lambda q: (q in keep, q)):      # those who go are named first
            if q != by: s.append(Say(by, 'I' if q in keep else 'O', q, full()))
    else:
        if len(keep) < 3: return None
        for p in keep: s.append(Say(p, 'L', tuple(keep), full()))
    b = Rule(s, f)
    if b.rest or b.roll.has != frozenset(keep): return None
    for _ in range(r.randint(1, 2)):
        for p in keep: s.append(Say(p, 'N', None, full()))
    return s, f, keep
def t_decided(r):
    """What was open and has been decided for everybody does not come up again, whatever those who are out sign later. (Not proved.)"""
    q = quarrel(r)
    if not q: return None
    s, f, keep = q; b = Rule(s, f)
    if len(keep) < 3: return None
    t = grow(r, s, r.randint(1, 4), 'ABCMNXYZ', only='MNXYZ'); return outs(Rule(t, f)) == outs(b)
def t_goes_on(r):
    """The same, while honest people go on, some of whom have heard of the lies. (Proved only for each half.)"""
    s = [Say('A', 'O', 'M', 0), Say('B', 'N', None, 1), Say('C', 'N', None, 1)]; f = 'ABCM'; plain_ = list(s); new = {0: 0, 1: 1, 2: 2}
    for _ in range(r.randint(1, 4)):
        s = grow(r, s, r.randint(0, 2), 'ABCMXYZ', only='MXYZ'); m = 0
        for j in range(len(s)):
            if j in new or r.random() < .5: m |= 1 << j | s[j].heard
        by = r.choice('ABC'); k = r.choice('IONN'); w = None if k == 'N' else r.choice('DE'); s.append(Say(by, k, w, m)); plain_.append(Say(by, k, w, (1 << len(plain_)) - 1)); new[len(s) - 1] = len(plain_) - 1
        for p in 'ABC': s.append(Say(p, 'N', None, m | 1 << len(s) - 1 if s[-1].kind != 'N' or True else 0)); plain_.append(Say(p, 'N', None, (1 << len(plain_)) - 1)); new[len(s) - 1] = len(plain_) - 1
    return outs(Rule(s, f)) == outs(Rule(plain_, f))
def t_owner(r):
    """With an owner: somebody always manages, strangers change nothing, the owner stays, and two managers are safe. The owner has put the other one out, and nobody confirmed it."""
    f = 'AB'; s = grow(r, [], r.randint(0, 5), P); a = Rule(s, f, owner='A')
    ok = all(o.has for o in a.out) and outs(a) == outs(Rule(grow(r, s, 2, P + 'XYZ', only='XYZ'), f, owner='A')) and ('A' in a.surely() or any(x.by == 'A' and (x.kind == 'O' and x.whom == 'A' or x.kind == 'L' and 'A' not in x.whom) for x in s))
    s = [Say('A', 'O', 'B', 0), Say('A', 'I', 'C', 1)]; b = Rule(grow(r, s, r.randint(1, 4), P + 'XYZ', only='BXYZ'), f, owner='A'); return ok and b.surely() == b.maybe() == frozenset('AC')
def t_two(r):
    """Where it takes two: somebody always manages, strangers change nothing, one manager alone puts out nobody, and **what two say, one after the other, is done**."""
    f = P[:r.randint(2, 4)]; s = grow(r, [], r.randint(0, 6), P); a = Rule(s, f, two=True)
    ok = all(o.has for o in a.out) and outs(a) == outs(Rule(grow(r, s, 2, P + 'XYZ', only='XYZ'), f, two=True))
    one = grow(r, [], r.randint(1, 5), P, only='A', kinds='IOON'); b = Rule(one, f, two=True); ok = ok and all(set(f) - {'A'} <= o.has <= set(f) for o in b.out)
    if a.rest or len(a.roll.has) < 2: return ok
    x, y = r.sample(sorted(a.roll.has), 2); k = r.choice('IO'); q = r.choice([p for p in P + 'XY' if p not in (x, y)]); n = len(s); t = s + [Say(x, k, q, (1 << n) - 1), Say(y, k, q, (2 << n) - 1)]
    return ok and outs(Rule(t, f, two=True)) == {a.roll.has | {q} if k == 'I' else a.roll.has - {q}}
def lies(r, s, n, who='MMMNPQ', kinds='IIOOLN'):
    s = list(s)
    for _ in range(n):
        k = r.choice(kinds); w = None if k == 'N' else tuple(sorted(r.sample('ABCMNPQ', r.randint(1, 4)))) if k == 'L' else r.choice('ABCNPQM'); m = 0
        for j in r.sample(range(len(s)), min(len(s), r.randint(0, 3))): m |= 1 << j | s[j].heard
        s.append(Say(r.choice(who), k, w, m))
    return s
def t_two_out(r):
    """Where it takes two, and two have put out the only cheat, and a third has confirmed it: nothing that he and invented friends sign changes anything."""
    s = [Say('A', 'O', 'M', 0), Say('B', 'O', 'M', 1), Say('C', 'N', None, 3)]; x = Rule(lies(r, s, r.randint(1, 7)), 'ABCM', two=True); return outs(x) == {frozenset('ABC')}
def t_two_in(r):
    """And while he is still there he can put out nobody and let in nobody, whomever he invents. He can leave."""
    x = Rule(lies(r, [], r.randint(1, 8), kinds='IIOON'), 'ABCM', two=True); return all(frozenset('ABC') <= o <= frozenset('ABCM') for o in outs(x))
ALL = {k[2:]: v for k, v in list(globals().items()) if k.startswith('t_')}
if __name__ == '__main__':
    seed, secs = int(sys.argv[1]), float(sys.argv[2]); which = sys.argv[3:] or list(ALL)
    for w in which:
        t0 = time.time(); n = skip = bad = i = 0
        while time.time() - t0 < secs / len(which):
            i += 1; r = random.Random(seed * 1000003 + i); x = ALL[w](r)
            if x is None: skip += 1; continue
            n += 1
            if not x:
                bad += 1
                if bad < 3: print('  FAILS', w, 'seed', seed * 1000003 + i)
        print(f'{w:10} {n} histories, {bad} failures, {skip} did not apply')
