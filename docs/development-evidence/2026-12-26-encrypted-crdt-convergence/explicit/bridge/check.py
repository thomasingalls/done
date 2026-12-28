"""Run with the earlier standalone Lean 4.36 and an already built Veil."""
from pathlib import Path
import os
import re
import subprocess as sp
import sys
import tempfile

here = Path(__file__).resolve().parent
veil = Path(sys.argv[1]).resolve()
formal = here.parent/'formal'
pin = 'd618dab314bf67d96f78e1ef226e9b2eb45f9080'


def require(ok, label):
    if not ok:
        raise SystemExit(label)


def run(*args, cwd=here, env=None):
    p = sp.run(args, cwd=cwd, text=True, stdout=sp.PIPE, stderr=sp.STDOUT,
               env=env, timeout=120)
    require(p.returncode == 0 and not re.search(
        r'warning:|error:|sorryAx|Trusting SMT|failed to reconstruct', p.stdout), p.stdout)
    return p.stdout.strip()


require(run('git', 'rev-parse', 'HEAD', cwd=veil) == pin and
        not run('git', 'status', '--porcelain', cwd=veil), 'Veil checkout')
require('version 4.36.0,' in run('lean', '--version'), 'Lean version')
with tempfile.TemporaryDirectory() as output:
    env = dict(os.environ, LEAN_PATH=output, LEAN_NUM_THREADS='4')
    for unit in ('Closure', 'Reader', 'Retained'):
        run('lean', '-R', formal, formal/(unit+'.lean'),
            '-o', Path(output)/(unit+'.olean'), env=env)
    proofs = run('lean', 'Targets.lean', env=env)
    for name in ('exactTargets', 'sufficientEvidence', 'stale'):
        lines = [line for line in proofs.splitlines() if line.startswith("'Bridge."+name+"' ")]
        require(len(lines) == 1 and lines[0].split("' ")[1] in [
            'does not depend on any axioms',
            'depends on axioms: [propext, Classical.choice, Quot.sound]'], proofs)
    print(proofs)
    traces = run('lake', 'env', 'lean', here/'Turns.lean', cwd=veil, env=env)
    blocks = re.findall(r'^[✅❌][^✅❌]*', traces, re.M)
    commands = re.findall(r'^#(?:model|temporal)_check .*$', (here/'Turns.lean').read_text(), re.M)
    require(len(blocks) == len(commands) == 8, traces)
    require(blocks[0].strip() == '✅ No violation (explored 32 states)' and
            blocks[1].strip() == '✅ No liveness violation (checked 3 properties, explored 108 product states)' and
            '[onceSupplied] [unrelated] [resupply]' in commands[1] and
            all('.checked' in cmd for cmd in commands[:2]), traces)
    for block, command, (policy, prop) in zip(blocks[2:], commands[2:], (
            ('stale', 'exact'), ('skip', 'position'), ('forget', 'resupply'),
            ('obstruct', 'unrelated'), ('checked', 'withoutSupply'), ('checked', 'withoutTurn'))):
        require('policy := .'+policy+'}' in command and 'violates: '+prop+')' in block, block)
        if 'temporal_check' in command:
            require('Loop (repeats)' in block and '['+prop+']' in command, block)
        if policy == 'forget':
            cycle = block.split('Loop (repeats):')[1]
            require('evidence = true' in cycle and 'evidence = false' in cycle and
                    'done = true' not in cycle, cycle)
    print(traces)
