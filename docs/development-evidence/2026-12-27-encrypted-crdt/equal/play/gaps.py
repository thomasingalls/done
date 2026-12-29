"""One honest person began the document and let in everybody, one after the other. Mallory is put out, all confirm it, and a year later he lies. `closed`: whoever names a word names all that it had named. `gaps`: he names only what he likes.
python3 gaps.py seed seconds   that many seconds for each line. Without `reach` in rule.py the first line with gaps is one in four that they mend, and three in four that they cannot."""
import random, sys, time, collections, groups
from groups import *
def leaves_out(r, s, n, inn):
    t = list(s); n0 = len(t); low = 0
    g = [j for j in range(n) if s[j].kind == 'I' and s[j].whom == 'M']
    if g: low |= 1 << g[-1]                                     # the word by which he had come in, and nothing that it names
    for j in r.sample(range(n), min(n, r.randint(0, 2))): low |= 1 << j
    mine = [y for y in s[:n] if y.by == 'M' and y.kind != 'N']; theirs = [y for y in s[:n] if y.by != 'M' and y.kind != 'N']
    for i in range(r.randint(1, 4)):
        z = r.random()
        if z < .3 and mine: y = r.choice(mine); k, w = 'O' if y.kind == 'I' else 'I', y.whom
        elif z < .4 and theirs: y = r.choice(theirs); k, w = y.kind, y.whom
        else: k = 'O'; w = r.choice([p for p in inn if p != 'M'])
        t.append(Say('M', k, w, low | sum(1 << j for j in range(n0, len(t)))))
    return t
cases = {'one: Alice began it, 3 let in': G('A', 'BCM', confirms=1), 'one: Alice began it, 4 let in, M first': G('A', 'MBCD', confirms=1), 'one: Alice owns it': G('A', 'BCM', owner='A', confirms=1),
    'two: Alice began it, 3 let in': G('A', 'BCM', takes=2, confirms=1), 'two: Alice began it, 4 let in': G('A', 'BCDM', takes=2, confirms=1), 'one: three began it': G('ABC', 'DM', confirms=1)}
if __name__ == '__main__':
    seed, secs = int(sys.argv[1]), float(sys.argv[2]); closed = groups.lie
    for name, a in cases.items():
        for kind, f in (('closed', closed), ('gaps', leaves_out)):
            groups.lie = f; r = random.Random(seed); c = collections.Counter(); t0 = time.time()
            while time.time() - t0 < secs:
                x = worst(r, 40, after=2, **a)
                if x: c[x[0]] += 1
            print(f'{name:40}', kind, dict(c), flush=True)
