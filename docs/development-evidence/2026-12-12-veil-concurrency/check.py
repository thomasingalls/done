"""Run the pinned pilot in a built Veil checkout. Validate transcripts, never explore states here."""
import os
from pathlib import Path
import re
import resource
import subprocess
import sys
import tempfile
import time

root = Path(__file__).resolve().parent
veil = Path(sys.argv[1]).resolve()
pin = 'd618dab314bf67d96f78e1ef226e9b2eb45f9080'
if subprocess.check_output(['git', 'rev-parse', 'HEAD'], cwd=veil, text=True).strip() != pin:
    sys.exit('Expected Veil ' + pin)

safe = '✅ No violation'
live = '✅ No liveness violation'
sat = '✅ Satisfying trace found'
dead = '❌ Violation: deadlock'
failed = '❌ Violation: liveness_failure (violates: '
expected = {
    'Attribution': [safe, safe, '❌ Violation: safety_failure (violates: peerOnly)'],
    'Barrier': [sat, sat, safe, dead, dead],
    'Turns': [live, failed + 'bothTurns)', failed + 'bothTurns)', live] +
        [failed + n + ')' for n in ('bothTurns', 'withoutOffer', 'withoutDispatch',
                                   'withoutSettlement', 'noBusyRun')],
    'Refinement': [],
}
proofs = {
    'Barrier': ['Barrier.takePageHead_priorFlush'],
    'Refinement': ['Projection.' + s for s in ('initial', 'forward', 'fromRelation', 'wrongCredit')],
}

def check(name, text):
    def require(ok):
        if not ok:
            sys.exit('Unexpected transcript in ' + name)
    require(not re.search(r'error:|warning:|sorryAx|Trusting SMT|failed to reconstruct', text))
    verdicts = [x.split(' (explored')[0].split(' (checked')[0] for x in text.splitlines()
                if x.startswith(('✅', '❌'))]
    require(verdicts == expected[name])
    for theorem in proofs.get(name, []):
        require(f"'{theorem}' depends on axioms: [propext, Classical.choice, Quot.sound]" in text)
    if name == 'Attribution':
        require('settlePeer(r=unknown)' in text and 'report = progress' in text)
    if name == 'Barrier':
        require(text.count('priorFlush ... ✅') == 11)
        _, blocked, nested = text.split(dead)
        require('barrier = flushing' in blocked and 'page = queued' in blocked)
        require('page = finishing' in nested)
    if name == 'Turns':
        require(text.count('Loop (repeats):') == 7)

start = time.monotonic()
with tempfile.TemporaryDirectory() as output:
    env = dict(os.environ, LEAN_NUM_THREADS='4', LEAN_PATH=output)
    for name in expected:
        # lake lean supplies the native CVC5 plugin for symbolic queries.
        file = str(root / (name + '.lean'))
        cmd = ['lake', 'lean', file] if name == 'Barrier' else [
            'lake', 'env', 'lean', '-R', str(root), file]
        if name == 'Attribution':
            cmd += ['-o', str(Path(output) / 'Attribution.olean')]
        before = time.monotonic()
        result = subprocess.run(cmd, cwd=veil, env=env, text=True,
                                stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        elapsed = time.monotonic() - before
        print('==', name, '==')
        print(result.stdout, end='', flush=True)
        result.check_returncode()
        check(name, result.stdout)
        print(f'{name} passed in {elapsed:.2f} s', flush=True)
rss = resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss
divisor = 1048576 if sys.platform == 'darwin' else 1024
print(f'Total {time.monotonic() - start:.2f} s. Largest reported child RSS {rss/divisor:.1f} MiB.')
