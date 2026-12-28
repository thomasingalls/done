"""Check the historical permission lemma and the intended Veil witnesses."""
from pathlib import Path
import os
import re
import subprocess as sp
import sys
import tempfile

root=Path(__file__).resolve().parent
veil=Path(sys.argv[1]).resolve()

def run(*args, **kw):
    p=sp.run(args, text=True, stdout=sp.PIPE, stderr=sp.STDOUT, timeout=180, **kw)
    if p.returncode or re.search(r'error:|warning:|sorryAx|Trusting SMT', p.stdout):
        sys.exit(p.stdout)
    return p.stdout

if run('git','rev-parse','HEAD',cwd=veil).strip()!='d618dab314bf67d96f78e1ef226e9b2eb45f9080' or run('git','status','--porcelain',cwd=veil):
    sys.exit('Expected the same clean Veil checkout as phase 895')
if 'version 4.36.0,' not in run('lake','env','lean','--version',cwd=veil):
    sys.exit('Expected Lean 4.36.0')
with tempfile.TemporaryDirectory() as output:
    env=dict(os.environ, LEAN_NUM_THREADS='4', LEAN_PATH=output)
    base=root.parent/'formal'
    run('lake','env','lean','-R',base,base/'Closure.lean','-o',Path(output)/'Closure.olean',cwd=veil,env=env)
    proof=run('lake','env','lean','-R',root,root/'Grants.lean',cwd=veil,env=env)
    for name in ['allowed','transfer','common','frozen']:
        lines=[s for s in proof.splitlines() if s.startswith("'Grants."+name+"' ")]
        if len(lines)!=1 or not re.fullmatch(r"'.*' (does not depend on any axioms|depends on axioms: \[(?:propext|Classical.choice|Quot.sound|, )+\])",lines[0]):
            sys.exit(proof)
    print(proof.strip())
    reports=run('lake','env','lean','-R',root,root/'Transition.lean',cwd=veil,env=env)
checks=re.findall(r'^[✅❌][^✅❌]*',reports,re.M)
want=[('history','early=true result=denied'),('permission','early=false result=applied'),('preserved','saved=false'),('isolated','other=waiting'),('noJustice','result=waiting available=true'),('noEvidence','early=true result=waiting available=false')]
if len(checks)!=8 or '✅ No violation' not in checks[0] or '✅ No liveness violation (checked 2 properties' not in checks[1]:
    sys.exit(reports)
print(checks[0].strip(),checks[1].strip())
for block,(name,tokens) in zip(checks[2:],want):
    states=block.rsplit('State ',1)[-1].replace(' ','')
    if not block.startswith('❌ Violation:') or '(violates: '+name+')' not in block or not all(t in states for t in tokens.split()):
        sys.exit(block)
    if name in ['isolated','noJustice','noEvidence'] and 'Loop (repeats)' not in block:
        sys.exit(block)
    print(name,tokens)
