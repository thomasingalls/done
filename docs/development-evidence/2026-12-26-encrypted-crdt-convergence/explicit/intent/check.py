"""Reproduce the finite preservation check, correspondence and three Veil witnesses."""
from pathlib import Path
import os, re, subprocess as sp, sys, tempfile

here = Path(__file__).resolve().parent
veil = Path(sys.argv[1]).resolve()
x = here.parent
repo = x.parents[3]

def run(*args, cwd=veil, env=None):
    p = sp.run(args, cwd=cwd, env=env, text=True, stdout=sp.PIPE, stderr=sp.STDOUT, timeout=180)
    if p.returncode or re.search(r'error:|warning:|sorryAx|Trusting SMT', p.stdout):
        sys.exit(p.stdout)
    return p.stdout.strip()

if run('git','rev-parse','HEAD') != 'd618dab314bf67d96f78e1ef226e9b2eb45f9080' or run('git','status','--porcelain'):
    sys.exit('Expected the clean phase 895 Veil checkout')
if 'version 4.36.0,' not in run('lake','env','lean','--version'):
    sys.exit('Expected Lean 4.36.0')
with tempfile.TemporaryDirectory() as output:
    env = dict(os.environ, LEAN_NUM_THREADS='4', LEAN_PATH=output)
    for module, names in [('Close',['Close.twoNeeded']),('Intent',['Intent.unchanged','Intent.replaceDirty'])]:
        proof = run('lake','env','lean','-R',here,here/(module+'.lean'),'-o',Path(output)/(module+'.olean'),env=env)
        for name in names:
            if not re.search(r"^'"+re.escape(name)+r"' (does not depend on any axioms|depends on axioms: \[propext, Quot.sound\])$",proof,re.M):
                sys.exit(proof)
        print(proof,flush=True)
    data = Path(output)/'rows'
    run(repo/'node_modules/.bin/vitest','run','--config',x/'vitest.config.ts','--no-cache','intent.test.ts','-t','10 · compare',cwd=repo,env=dict(os.environ,INTENT_CASES=str(data)))
    answer = run('lake','env','lean','--run',here/'Differential.lean',data,env=env)
    if answer != '408 prefixes 2928 decisions 408 permission controls':
        sys.exit(answer)
    print(answer,flush=True)
    report = run('lake','env','lean','-R',here,here/'Revision.lean',env=env)
    sections = re.findall(r'^[✅❌][^✅❌]*', report, re.M)
    if len(sections)!=5 or '✅ No violation (explored 4 states)' not in sections[0] or '✅ No liveness violation (checked 1 properties, explored 7 product states)' not in sections[1]:
        sys.exit(report)
    for block, name in zip(sections[2:], ['hidden','drains','unfair']):
        if '(violates: '+name+')' not in block or 'withdrawn = true' not in block:
            sys.exit(block)
        if name=='hidden':
            if 'visible = true' not in block.rsplit('State ',1)[-1]:
                sys.exit(block)
        elif 'Loop (repeats)' not in block or 'settled = false' not in block.rsplit('State ',1)[-1]:
            sys.exit(block)
    print('Veil · 4 states, 7 product states, reproduced hidden, drains, unfair')
