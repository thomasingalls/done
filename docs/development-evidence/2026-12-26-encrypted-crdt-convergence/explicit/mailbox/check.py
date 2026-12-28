"""Run from the checkout with the phase 895 toolchain. Require actual negative traces."""
from pathlib import Path
import os
import re
import subprocess as sp
import sys

root=Path(__file__).resolve().parent
veil=Path(sys.argv[1]).resolve()

def run(*args):
    p=sp.run(args,text=True,stdout=sp.PIPE,stderr=sp.STDOUT,timeout=180,
             env=dict(os.environ,LEAN_NUM_THREADS="4"),cwd=veil)
    if p.returncode or re.search(r'error:|warning:|sorryAx|Trusting SMT',p.stdout):
        sys.exit(p.stdout)
    return p.stdout

if run('git','rev-parse','HEAD').strip()!='d618dab314bf67d96f78e1ef226e9b2eb45f9080' or run('git','status','--porcelain'):
    sys.exit('Expected a clean Veil checkout pinned as in phase 895')
if 'version 4.36.0,' not in run('lake','env','lean','--version'):
    sys.exit('Expected Lean 4.36.0')

def check(module):
    return run('lake','env','lean','-R',root,root/(module+'.lean'))

for module,scope,names in [('Policy','Mailbox',['noFinal','healed','aloneSafe','withdraw']),
                           ('Power','Power',['wallTime','merged'])]:
    proof=check(module)
    for name in names:
        lines=[s for s in proof.splitlines() if s.startswith("'"+scope+'.'+name+"' ")]
        if len(lines)!=1 or not re.fullmatch(r"'.*' (does not depend on any axioms|depends on axioms: \[(?:propext|Classical.choice|Quot.sound|, )+\])",lines[0]):
            sys.exit(proof)
    print(proof.strip(),flush=True)

for module,n,p,t,want in [
 ('Split',6,16,2,[('agree','left=a right=b settled=true'),('elsewhere','independent=false'),('noNetwork','shared=false')]),
 ('Delegation',30,65,2,[('permission','effective=true revoked=true')]*2),
 ('Flood',10,14,1,[('eventual','queued=false dependency=true done=false'),('noTurn','queued=true done=false dependency=true'),('noParent','queued=true done=false dependency=false')])]:
    reports=check(module)
    blocks=re.findall(r'^[✅❌][^✅❌]*',reports,re.M)
    if len(blocks)!=len(want)+2 or f'✅ No violation (explored {n} states)' not in blocks[0] or f'✅ No liveness violation (checked {t} properties, explored {p} product states)' not in blocks[1]:
        sys.exit(reports)
    print(module,blocks[0].strip(),blocks[1].strip(),flush=True)
    for block,(name,tokens) in zip(blocks[2:],want):
        state=block.rsplit('State ',1)[-1].replace(' ','')
        if not block.startswith('❌ Violation:') or '(violates: '+name+')' not in block or not all(q in state for q in tokens.split()):
            sys.exit(block)
        if name not in ['agree','permission'] and 'Loop (repeats)' not in block:
            sys.exit(block)
        print(name,tokens,flush=True)
