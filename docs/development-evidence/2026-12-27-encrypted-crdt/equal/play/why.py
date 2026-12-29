"""Why a quarrel that was open, was decided for everybody and confirmed by all honest people is open again after late lies. why.py seed seconds"""
import sys
from tries import *
import collections
def go(seed, secs):
    t0=time.time(); i=n=0; C=collections.Counter()
    while time.time()-t0<secs:
        i+=1; sd=seed*1000003+i; r=random.Random(sd); q=quarrel(r)
        if not q: continue
        s,f,keep=q; b=Rule(s,f)
        if len(keep)<3: continue
        t=grow(r,s,r.randint(1,4),'ABCMNXYZ',only='MNXYZ'); n+=1; x=Rule(t,f)
        if outs(x)==outs(b): continue
        late={y.by for y in t[len(s):]}; hon=set('ABC')
        half=any(2*len(hon&e.has)<=len(e.has) for _,e in x.path+b.path); vote=any(y.kind=='L' for y in s)
        cert=not any(frozenset(keep)==o for o in outs(x))
        C[('honest were half or less at some fixed moment' if half else 'honest were always more', 'by vote' if vote else 'decided alone','the old list is no longer possible' if cert else 'open')]+=1
        if not half and C['shown']<2: C['shown']+=1; print(sd,show(b),'->',show(x))
    print(n,dict(C))
go(int(sys.argv[1]), float(sys.argv[2]))
