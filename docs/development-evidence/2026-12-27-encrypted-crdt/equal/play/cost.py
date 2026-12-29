"""How long one answer takes. Mallory was just put out, nobody has confirmed, and he signs k old claims, one after the other. Then the same with friends who each sign some apart. Then k by strangers, and k after it was confirmed."""
from rule import *
import time
def chain(t, by, k, low=0):
    m = low
    for i in range(k): t.append(Say(by, 'IO'[i % 2], 'ABCDEXYZ'[i % 8], m)); m |= 1 << len(t) - 1
def go(name, t, f):
    t0 = time.time(); r = Rule(t, f); print(f'{name:58} {time.time() - t0:7.2f} s   {show(r)}', flush=True)
f = 'ABCDMNO'; x = [Say('A', 'O', 'M', 0), Say('A', 'O', 'N', 1), Say('A', 'O', 'O', 3)]
for k in (5, 10, 20, 40): t = list(x); chain(t, 'M', k); go(f'{k} by Mallory', t, f)
for k in (3, 5, 7): t = list(x); chain(t, 'M', k); chain(t, 'N', k); go(f'{k} each by Mallory and Nick, apart', t, f)
for k in (3, 4): t = list(x); chain(t, 'M', k); chain(t, 'N', k); chain(t, 'O', k); go(f'{k} each by three, apart', t, f)
t = list(x); chain(t, 'Y', 40); go('40 by a stranger', t, f)
t = list(x) + [Say(p, 'N', None, 7) for p in 'BCD']; chain(t, 'M', 40); go('40 by Mallory after more than half had confirmed', t, f)
t = []
for i in range(300): t.append(Say('ABCD'[i % 4], 'IO'[i % 2], 'EFGH'[i // 2 % 4], (1 << len(t)) - 1))
go('300 honest changes, one after the other', t, f)
