"""Random histories for what an application chooses: how many it takes, and an owner. chosen.py seed seconds [name]. (What a cheat gets who tries many lies in one document: groups.py.)
Every statement is tried for takes 1, 2 and 3, with and without an owner, unless it is about one of them."""
from rule import *
import random, sys, time
P = 'ABCDE'
def grow(r, t, n, people, only=None, kinds='IIIOOOONNLH', base=0, second=.45, all_=.45):
    """n more statements by anybody. Often one says what somebody else had said and nobody had answered, because otherwise two hardly ever agree."""
    t = list(t)
    for _ in range(n):
        by = r.choice(only or people); full = (1 << len(t)) - 1; m = base; old = [i for i, x in enumerate(t) if x.kind in 'IOLH' and (x.by != by)]
        if old and r.random() < second:
            i = r.choice(old[-4:]); k, w = t[i].kind, t[i].whom
            if k == 'H': w = w if w == by else by
            m |= 1 << i | t[i].heard
        else:
            k = r.choice(kinds); w = None if k == 'N' else tuple(sorted(r.sample(people, min(len(people), r.randint(1, 4))))) if k == 'L' else r.choice(people)
        x = r.random()
        if x < all_: m = full
        elif x < all_ + .1: pass
        else:
            for j in r.sample(range(len(t)), min(len(t), r.choice([1, 1, 2]))): m |= 1 << j | t[j].heard
        if r.random() < .8:            # most people know what they themselves signed
            for j in range(len(t)):
                if t[j].by == by: m |= 1 << j | t[j].heard
        t.append(Say(by, k, w, m))
    return t
def ways(r, owner=None, takes=None):
    return dict(takes=takes or r.choice([1, 2, 2, 2, 3]), owner=r.choice([None, 'A']) if owner is None else owner or None)
def outs(x): return frozenset((e.has, e.owner) for e in x.out)
def onto(s, f): n = len(s); a = (1 << n) - 1; return list(s) + [Say(b, k, w, m << n | a) for b, k, w, m in f]
def quiet(x): return not x.rest and not x.waits()
def past(r, lo=0, hi=7, people=P, k=3, **c):
    c = c or ways(r); f = P[:r.randint(1, k)]; s = grow(r, [], r.randint(lo, hi), people); return f, s, Rule(s, f, **c), c
def torn(r, **c):
    """Something is open, mostly. Groups of as many as it takes say things apart from each other, and a few more things are said after that."""
    c = c or ways(r); f = P[:r.randint(max(2, c['takes']), 5)]; s = []; own = {}
    for _ in range(r.randint(2, 3)):
        k = r.choice('OOOI'); q = r.choice(P); m = 0; g = r.sample(f, min(len(f), c['takes']))
        for p in g: m |= own.get(p, 0) if r.random() < .8 else 0; s.append(Say(p, k, q, m)); m |= 1 << len(s) - 1; own[p] = own.get(p, 0) | m
    s = grow(r, s, r.randint(0, 2), P); return f, s, Rule(s, f, **c), c
def full(s): return (1 << len(s)) - 1
def row(s, ws):
    s = list(s)
    for b, k, w in ws: s.append(Say(b, k, w, full(s)))
    return s
# ---- for every choice
def t_somebody(r): f, s, x, c = past(r, 1, 9) if r.random() < .5 else torn(r); return all(o.has for o in x.out)
def t_strangers(r): f, s, x, c = past(r, 1, 6) if r.random() < .5 else torn(r); return outs(Rule(grow(r, s, r.randint(1, 3), P + 'XYZ', only='XYZ'), f, **c)) == outs(x)
def t_names(r):
    f, s, x, c = past(r, 1, 7) if r.random() < .5 else torn(r); q = dict(zip(P, r.sample(P, 5))); left = list(range(len(s))); o = []
    while left: n = r.choice([n for n in left if not any(s[n].heard >> m & 1 for m in left if m != n)]); left.remove(n); o.append(n)
    new = {n: i for i, n in enumerate(o)}
    t = [Say(q[s[n].by], s[n].kind, None if s[n].whom is None else tuple(sorted(q[x] for x in s[n].whom)) if s[n].kind == 'L' else q[s[n].whom], mask(new[m] for m in bits(s[n].heard))) for n in o]
    d = dict(c); d['owner'] = q.get(c['owner']); return outs(Rule(t, [q[p] for p in f], **d)) == {(frozenset(q[p] for p in h), q.get(w)) for h, w in outs(x)}
def t_today(r):
    """E2. Nothing is open and nothing waits. Then it goes on as if it had begun today with these people, and with this owner."""
    f, s, x, c = past(r)
    if not quiet(x): return None
    n = grow(r, [], r.randint(1, 6), P); d = dict(c); d['owner'] = x.roll.owner; y = Rule(n, x.roll.has, **d); z = Rule(onto(s, n), f, **c)
    return outs(z) == outs(y) and [z.edit(i + len(s)) for i in range(len(n))] == [y.edit(i) for i in range(len(n))]
def t_gets(r):
    """Nothing is open. As many as it takes say the same, one after the other, and it is done at once. Nothing else happens. One fewer changes nothing."""
    f, s, x, c = past(r); h = x.roll.has; o = x.roll.owner
    if x.rest or c['takes'] > len(h): return None
    k = r.choice('IO'); q = r.choice([p for p in P + 'XY' if p != o] or ['X']); who = [p for p in r.sample(sorted(h), len(h)) if p != q and p != o][:c['takes']]
    if len(who) < c['takes'] or any(s[m].kind == k and s[m].whom == q for m in bits(x.roll.said)): return None
    if k == 'O' and not h - {q}: return None
    a = Rule(row(s, [(p, k, q) for p in who[:-1]]), f, **c); b = Rule(row(s, [(p, k, q) for p in who]), f, **c)
    return outs(a) == {(h, o)} and outs(b) == {(h | {q} if k == 'I' else h - {q}, o)}
def t_apart(r):
    """The same, said apart from each other by one more than it takes, or by one of them again who has heard the others."""
    f, s, x, c = past(r); h = x.roll.has; o = x.roll.owner; m = c['takes']
    if x.rest or m > len(h): return None
    k = r.choice('IO'); q = r.choice([p for p in P + 'XY' if p != o] or ['X']); who = [p for p in r.sample(sorted(h), len(h)) if p != q and p != o][:m]
    if len(who) < m: return None
    if k == 'O' and not h - {q}: return None
    t = list(s) + [Say(p, k, q, full(s)) for p in who]; t = row(t, [(r.choice(who), k, q)]); return outs(Rule(t, f, **c)) == {(h | {q} if k == 'I' else h - {q}, o)}
def t_leaves(r):
    f, s, x, c = past(r); h = x.roll.has
    if x.rest or len(h) < 2: return None
    p = r.choice(sorted(h)); return outs(Rule(row(s, [(p, 'O', p)]), f, **c)) == {(h - {p}, None if p == x.roll.owner else x.roll.owner)}
def t_settle(r):
    """Whatever is open: as many as it takes, who are on every list, say of everybody else whether they are in, and each says all of it. Those who go are named first."""
    f, s, x, c = torn(r); a = x.surely(); b = sorted(x.maybe()); own = x.owners()
    if not x.rest or len(a) < c['takes']: return None
    d = r.sample(sorted(a), c['takes']); 
    if len(own) == 1 and None not in own and r.random() < .5: d = list(own)
    keep = set(d) | {p for p in b if r.random() < .5} | {p for p in own if p}
    t = row(s, [(p, 'O', q) for q in b if q not in keep for p in d] + [(p, 'I', q) for q in sorted(keep) for p in d]); return {h for h, _ in outs(Rule(t, f, **c))} == {frozenset(keep)}
def t_list(r):
    f, s, x, c = torn(r); h = sorted(x.roll.has)
    if not x.rest or len(h) < 2: return None
    k = max(len(h) // 2 + 1, min(c['takes'], len(h))); l = set(r.sample(P, r.randint(1, 4))) | ({x.roll.owner} - {None}); return {o for o, _ in outs(Rule(row(s, [(p, 'L', tuple(sorted(l))) for p in r.sample(h, k)]), f, **c))} == {frozenset(l)}
def t_everybody(r):
    """All whose place is open say of all that they are in, one after the other, and again (it may take two)."""
    f, s, x, c = torn(r); b = sorted(x.maybe())
    if not x.rest or len(b) > 4: return None
    return {h for h, _ in outs(Rule(row(s, [(p, 'I', q) for _ in range(c['takes']) for q in b for p in b]), f, **c))} == {frozenset(b)}
def t_row(r):
    """Everybody has heard everything. Then it is what anybody can work out: a list, whose it is, and who wants what. This is written down once more here, and nothing of `Rule` is used."""
    f, c = P[:r.randint(1, 3)], ways(r); s = []; has = set(f); own = c['owner'] if c['owner'] in has else None; want = set()
    for _ in range(r.randint(1, 12)): s = grow(r, s, 1, P, kinds='IOIOIOHN', all_=2, second=.6)
    for by, k, q, _ in s:
        if by not in has or k == 'N': continue
        if k == 'H':
            want -= {w for w in want if w[0] == by and w[1] == 'H'}
            if by == own and q != by: want.add((by, 'H', q))
            elif by == q and by != own and (own, 'H', q) in want: own = q; want = {w for w in want if w[1] != 'H' and w[1:] != ('O', q)}
            continue
        want.discard((by, 'O' if k == 'I' else 'I', q))
        if k == 'O' and q == by:
            if len(has) > 1: has.discard(q); want = {w for w in want if w[0] != q and w[1:] not in (('I', q), ('H', q))}; own = None if own == q else own
            continue
        if k == 'O' and q == own: continue
        want.add((by, k, q)); n = {w[0] for w in want if w[1:] == (k, q)}
        if not (by == own or len(n) >= c['takes'] or has <= n): continue
        if k == 'I' and q not in has: has.add(q); want = {w for w in want if w[1:] != ('O', q)}
        if k == 'O' and q in has and has != {q}: has.discard(q); want = {w for w in want if w[0] != q and w[1:] not in (('I', q), ('H', q))}
    x = Rule(s, f, **c); w = x.waits(); mine = {}
    for b, k, q in want:
        if k == 'H' or (k == 'I') != (q in has): mine.setdefault((k, q), set()).add(b)
    return outs(x) == {(frozenset(has), own)} and w == mine
# ---- how many it takes
def cheats(r, k): return 'MN'[:k - 1]
def t_alone(r):
    """**One fewer than it takes.** Honest people say what they like, in any mixture. Cheats sign whatever they like whenever they like, with friends whom they invent. Nobody is in whom no honest person
    let in, and nobody is out whom no honest person put out, unless they left. Carol is honest and nobody honest puts her out, so the cheats are never alone. Some of the cheats were there in the beginning, and honest
    people were deceived about others and let them in later."""
    k = r.choice([2, 2, 3]); che = cheats(r, k); f = 'ABC'[:r.randint(1, 3)] + 'C' + ''.join(c for c in che if r.random() < .6); f = ''.join(sorted(set(f))); s = []; people = 'ABCD' + che + 'XY'
    for _ in range(r.randint(2, 9)):
        if r.random() < .5: s = grow(r, s, 1, people, only='ABCD', kinds='IIOOON')
        else: s = grow(r, s, 1, people, only=che * 3 + 'XY', kinds='IIOOOLN')
        if s[-1].by in 'ABCD' and s[-1].kind != 'N' and (s[-1].whom == 'C' and s[-1].kind == 'O' or s[-1].kind == 'I' and s[-1].whom in 'XY' or s[-1].kind == 'L'): s[-1] = s[-1]._replace(kind='N', whom=None)
    x = Rule(s, f, takes=k); hin = {y.whom for y in s if y.by in 'ABCD' and y.kind == 'I'}; hout = {y.whom for y in s if y.by in 'ABCD' and y.kind == 'O'} | {y.by for y in s if y.kind == 'O' and y.whom == y.by}
    return all(o.has <= set(f) | hin and set(f) - hout <= o.has for o in x.out)
def t_late(r):
    """Changes one after the other by honest people. Then the cheats, one fewer than it takes, and friends whom they invent, sign whatever they like that they claim to be older, but they do not say what an honest
    person had said and they had heard. Nobody has confirmed anything. Nothing changes, not even for a moment."""
    k = r.choice([2, 2, 3]); che = cheats(r, k); f = 'ABCD'[:r.randint(k, 4)] + che; s = []
    some = r.sample('ABCDE' + che, 2)                                                    # mostly about two people, so that they are put out, let in again, and words taken back
    for _ in range(r.randint(1, 6)):
        kind = r.choice('IOO'); q = r.choice(some); x = Rule(s, f, takes=k); on = [p for p in sorted(x.surely()) if p not in che and p != q]
        if len(on) < k or kind == 'I' and q in che: continue
        s = row(s, [(p, kind, q) for p in r.sample(on, r.choice([k, 1, 1]))])
    x = Rule(s, f, takes=k)
    if x.rest or not s: return None
    t = grow(r, s, r.randint(1, 5), 'ABCDE' + che + 'XY', only=che * 3 + 'XY', kinds='IIOOOLN', second=.3)
    for i in range(len(s), len(t)):
        if any(t[i].heard >> j & 1 and s[j][1:3] == t[i][1:3] for j in range(len(s))) or t[i].kind == 'O' and t[i].by == t[i].whom: return None
    return outs(Rule(t, f, takes=k)) == outs(x)
def t_relay(r):
    """The same as `late`, with a relay that shows some honest people the lies and not what the others have said, who then sign something. (Not proved.)"""
    k = r.choice([2, 2, 3]); che = cheats(r, k); f = 'ABCD'[:r.randint(k, 4)] + che; s = []; some = r.sample('ABCDE' + che, 2); n0 = r.randint(0, 3)
    for _ in range(r.randint(1, 5)):
        kind = r.choice('IOO'); q = r.choice(some); x = Rule(s, f, takes=k); on = [p for p in sorted(x.surely()) if p not in che and p != q]
        if len(on) < k or kind == 'I' and q in che: continue
        s = row(s, [(p, kind, q) for p in r.sample(on, r.choice([k, 1, 1]))])
    if not s: return None
    n = len(s); t = list(s); cut = r.randint(0, n - 1); low = (1 << cut) - 1; seen = 0
    for _ in range(r.randint(2, 5)):
        if r.random() < .55:
            by = r.choice(che * 3 + 'XY'); kind = r.choice('IIOOO'); q = r.choice('ABCDEXY' + che); m = r.choice([low, 0]) | seen
            if kind == 'O' and q == by or any(m >> j & 1 and (t[j][1:3] == (kind, q) and t[j].by not in che + 'XY' or j < n and t[j].by == by and t[j].whom == q) for j in range(len(t))): continue
            t.append(Say(by, kind, q, m)); seen |= 1 << len(t) - 1
        else: p = r.choice('ABCD'); t.append(Say(p, 'N', None, low | seen))
    return outs(Rule(t, f, takes=k)) == outs(Rule(s, f, takes=k))
def settled(r, k, che):
    """Any history of honest people and of cheats, who are fewer than it takes, in any mixture and also apart, in which in the end nothing is open."""
    f = 'ABCD'[:r.randint(k, 4)] + che; s = grow(r, [], r.randint(2, 7), 'ABCDE' + che, only='ABCD' * 2 + che, kinds='IOOON', second=.55)
    s = [y._replace(kind='N', whom=None) if y.kind == 'I' and y.whom in che and y.by not in che else y for y in s]; return f, s, Rule(s, f, takes=k)
def lies(r, s, che, second, n=4):
    """What the cheats and friends whom they invent sign late. With `second` they also say what others had said before, and take back what they had said."""
    t = grow(r, s, r.randint(1, n), 'ABCDE' + che + 'XY', only=che * 3 + 'XY', kinds='IIOOOLN', second=.6 if second else .2)
    for i in range(len(s), len(t)):
        y = t[i]
        if y.kind == 'O' and y.by == y.whom: return None
        if not second and any(y.heard >> j & 1 and (s[j][1:3] == y[1:3] or s[j].by == y.by and s[j].kind in 'IO' and s[j].whom == y.whom) for j in range(len(s))): return None
    return t
def t_mixed(r):
    """The same as `late`, but after any history in which nothing is open any more, and not only after changes made one after the other. Somebody honest always stays. (Not proved.)"""
    k = r.choice([2, 2, 3]); che = cheats(r, k); f, s, x = settled(r, k, che)
    if x.rest or x.roll.has <= set(che): return None
    t = lies(r, s, che, False)
    if t is None: return None
    y = Rule(t, f, takes=k); return None if any(e.has <= set(che) for _, e in y.path) or any(e.has <= set(che) for e in y.out) else outs(y) == outs(x)
def t_seconds(r):
    """The cheats are out. Late they also say what somebody had said when they still managed, whom nobody had answered, and take back their own words. Then it was not one alone. At worst it is open: the list that
    was there is still possible. (Proved for changes made one after the other, `at_worst`.)"""
    k = r.choice([2, 2, 3]); che = cheats(r, k); f, s, x = settled(r, k, che)
    if x.rest or not che or set(che) & x.roll.has:
        on = sorted(x.surely() - set(che))
        if x.rest or len(on) < k: return None
        s = row(s, [(p, 'O', c) for c in che if c in x.roll.has for p in r.sample(on, k)]); x = Rule(s, f, takes=k)
        if x.rest or set(che) & x.roll.has: return None
    t = lies(r, s, che, True); return None if t is None else next(iter(outs(x))) in outs(Rule(t, f, takes=k))
def t_decided(r):
    """Something was open, was decided for everybody by as many as it takes, and all who are left confirmed that. Then late lies of those who are out, and of friends. (Not proved.)"""
    k = r.choice([2, 2, 3]); f, s, x, c = torn(r, takes=k, owner=''); a = sorted(x.surely()); b = sorted(x.maybe())
    if not x.rest or len(a) < k: return None
    d = r.sample(a, k); keep = set(d) | {p for p in b if r.random() < .5}; s = row(s, [(p, 'O', q) for q in b if q not in keep for p in d] + [(p, 'I', q) for q in sorted(keep) for p in d]); s = row(s, [(p, 'N', None) for p in sorted(keep)]); x = Rule(s, f, takes=k)
    if x.rest: return None
    o = ''.join(p for p in P if p not in keep); t = grow(r, s, r.randint(1, 4), P + 'XY', only=o * 2 + 'XY', kinds='IIOOOLN', second=.4); return outs(Rule(t, f, takes=k)) == outs(x)
def t_wins(r):
    """RIGHTS-39. Some put somebody out, and let them in again. As many others, who had not heard, put them out. They are out, whichever came first. (Not proved for more than one.)"""
    k = r.choice([1, 2, 2]); f = P + 'F'; q = r.choice(f); on = [p for p in f if p != q]; r.shuffle(on); a, b = on[:k], on[k:2 * k]; s = []
    for i, p in enumerate(a): s.append(Say(p, 'O', q, full(s)))
    for i, p in enumerate(a): s.append(Say(p, 'I', q, full(s)))
    n = len(s)
    for i, p in enumerate(b): s.append(Say(p, 'O', q, sum(1 << j for j in range(n, len(s)))))
    s = grow(r, s, r.randint(0, 2), P, only=[p for p in on if p not in a + b] or None, kinds='N', second=0)
    return {h for h, _ in outs(Rule(s, f, takes=k))} == {frozenset(on)}
# ---- an owner
def t_silent(r):
    """An owner who never says anything, because she has died. Then all goes on as if she were not there, and she is on every list besides. As long as the others are never fewer than it takes: she counts among those who are there."""
    k = r.choice([1, 1, 2]); f = 'BCDEF'[:r.randint(k + 1, 4)]
    if r.random() < .5: f, s, x, c = torn2(r, f, k)
    else: s = grow(r, [], r.randint(1, 8), 'BCDEF', kinds='IIIOOOONNL'); x = Rule(s, f, takes=k)
    if any(len(e.has) <= k for _, e in x.path) or any(len(e.has) <= k for e in x.out): return None
    y = Rule([z._replace(whom=tuple(sorted(z.whom + ('A',)))) if z.kind == 'L' else z for z in s], f + 'A', takes=k, owner='A')          # nobody can sign a list without her
    if any(len(e.has) <= k for _, e in y.path) or any(len(e.has) <= k for e in y.out): return None
    return {(h | {'A'}, 'A') for h, _ in outs(x)} == outs(y) and all(x.edit(i) == y.edit(i) for i in range(len(s)))
def torn2(r, f, k):
    s = []; own = {}
    for _ in range(r.randint(2, 3)):
        kk = r.choice('OOOI'); q = r.choice('BCDEF'); m = 0; g = r.sample(f, min(len(f), k))
        for p in g: m |= own.get(p, 0) if r.random() < .8 else 0; s.append(Say(p, kk, q, m)); m |= 1 << len(s) - 1; own[p] = own.get(p, 0) | m
    s = grow(r, s, r.randint(0, 3), 'BCDEF', kinds='IIOOONNL'); return f, s, Rule(s, f, takes=k), None
def t_owner_stays(r):
    f, s, x, c = past(r, 1, 9, owner='A', takes=r.choice([1, 1, 2])); 
    if any(y.by == 'A' and (y.kind in 'OH' and True or y.kind == 'L' and 'A' not in y.whom) and (y.kind != 'O' or y.whom == 'A') for y in s): return None
    return all('A' in e.has and e.owner == 'A' for e in x.out)
def t_owner_settles(r):
    f, s, x, c = torn(r, owner='A', takes=r.choice([1, 1, 2])); b = sorted(x.maybe())
    if not x.rest or x.owners() != {'A'}: return None
    keep = {'A'} | {p for p in b if r.random() < .5}; return outs(Rule(row(s, [('A', 'O', q) for q in b if q not in keep] + [('A', 'I', q) for q in sorted(keep)]), f, **c)) == {(frozenset(keep), 'A')}
def t_owner_confirms(r):
    """The owner is honest and has confirmed. Then whoever is out can sign what they like, however many they are and however many friends they had let in."""
    f = 'A' + ''.join(r.sample('BMN', r.randint(1, 3))); c = dict(takes=r.choice([1, 1, 2]), owner='A'); s = []
    for _ in range(r.randint(1, 6)):
        x = Rule(s, f, **c); s = row(s, [(r.choice(sorted(x.surely())), r.choice('IIO'), r.choice('BCDMNOPQ'))])
    x = Rule(row(s, [('A', 'O', q) for q in Rule(s, f, **c).surely() if q in 'MNOPQ']), f, **c); s = row(x.t, [('A', 'N', None)]); x = Rule(s, f, **c)
    if x.rest or any(y.by == 'A' and (y.kind, y.whom) == ('O', 'A') for y in s): return None
    t = grow(r, s, r.randint(1, 6), 'ABCDMNOPQ', only=[p for p in 'BCDMNOPQ' if p not in x.roll.has], kinds='IIOOOLHN', second=.2); return outs(Rule(t, f, **c)) == outs(x)
def t_hands(r):
    f, s, x, c = past(r, 0, 6, owner='A', takes=r.choice([1, 1, 2])); h = x.roll.has; o = x.roll.owner
    if x.rest or o is None or len(h) < 2: return None
    p = r.choice(sorted(h - {o})); a = Rule(row(s, [(o, 'H', p)]), f, **c); b = Rule(row(s, [(o, 'H', p), (p, 'H', p)]), f, **c); return outs(a) == {(h, o)} and outs(b) == {(h, p)}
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
        print(f'{w:15} {n} histories, {bad} failures, {skip} did not apply', flush=True)
