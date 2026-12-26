"""Replay the comparison. Check Lean output and Veil witnesses, never explore states here."""
from pathlib import Path
import os
import re
import resource
import subprocess
import sys
import tempfile
import time

root = Path(__file__).resolve().parent
pin = 'd618dab314bf67d96f78e1ef226e9b2eb45f9080'
if len(sys.argv) != 2:
    sys.exit('Usage: python3 check.py /path/to/built/veil')
veil = Path(sys.argv[1]).resolve()


def require(condition, reason):
    if not condition:
        sys.exit(reason)


def git(*args):
    return subprocess.check_output(['git', *args], cwd=veil, text=True).strip()


require(git('rev-parse', 'HEAD') == pin and not git('status', '--porcelain'),
        'Expected clean Veil ' + pin)
version = subprocess.check_output(['lake', 'env', 'lean', '--version'], cwd=veil, text=True)
require('version 4.36.0,' in version, 'Unexpected Lean version')
print(version.strip())
print('Veil', pin)

# Each row corresponds to one command. Negative rows require the named
# property and the material observations in its final state or repeating loop.
checks = [
    ('legacy', 'intact', 'correctTarget', 'reference=bare intended=letterA affected=letterB'),
    ('ranges', 'intact', 'correctTarget', 'history=restored reference=holder intended=letterB affected=letterA'),
    ('precise', 'intact', 'safe', '83'),
    ('legacy', 'intact', 'live', 'ordinaryDelete'),
    ('legacy', 'intact', 'commonCreation', 'chosen=letterB seenA=true'),
    ('legacy', 'intact', 'validDelete', 'intended=letterA affected=letterB'),
    ('ranges', 'intact', 'live', 'commonCreation validDelete ordinaryDelete outsideRestore'),
    ('precise', 'intact', 'live', 'commonCreation validDelete ordinaryDelete wrongBranchSettles settledForm'),
    ('precise', 'noGrant', 'safe', '97'),
    ('precise', 'noGrant', 'commonCreation', 'history=differentDevice chosen=letterB'),
    ('precise', 'noGrant', 'validDelete', 'intended=letterA reference=exactA chosen=letterB work=disputed'),
    ('precise', 'noPrefix', 'commonCreation', 'history=restored chosen=letterB'),
    ('precise', 'ignoreBasis', 'correctTarget', 'reference=exactB intended=letterB affected=letterA'),
    ('precise', 'falseBasis', 'correctTarget', 'reference=exactA intended=letterB affected=letterA'),
    ('precise', 'duplicateApply', 'onceOnly', 'applications=2 repeated=true'),
    ('precise', 'eraseLocal', 'keepLocal', 'history=restored localB=lost'),
    ('precise', 'dropPending', 'waitForEvidence', 'chosen=blank work=disputed'),
    ('precise', 'dropPending', 'validDelete', 'chosen=letterA work=disputed'),
    ('precise', 'holdForever', 'safe', '61'),
    ('precise', 'holdForever', 'validDelete', 'chosen=letterA work=queued'),
    ('precise', 'intact', 'withoutTurn', 'seenA=true work=queued'),
    ('precise', 'intact', 'noGoodDelete', 'history=ordinary repeated=true applications=1 affected=letterA'),
    ('precise', 'intact', 'noPreservedDispute', 'history=restored work=disputed localB=protectedCopy screen=letterA'),
]


def validate(text):
    source = (root / 'Admission.lean').read_text()
    receiver = source.split('-- Receiver.', 1)[1].split('-- Specification.', 1)[0]
    code = re.sub(r'--.*', '', receiver)
    require(not re.search(r'\b(intended|target)\b', code), 'Receiver uses oracle')
    commands = re.findall(r'^#(?:model|temporal)_check .*$', source, re.M)
    blocks = re.findall(r'^[✅❌][^✅❌]*', text, re.M)
    require(len(commands) == len(blocks) == len(checks), 'Missing or extra verdicts')
    for command, block, (scheme, change, expected, detail) in zip(commands, blocks, checks):
        label = f'{scheme}/{change} {expected}'
        require(f'policy := .{scheme}, change := .{change}' in command, 'Wrong trial ' + label)
        header = block.splitlines()[0]
        if expected == 'safe':
            require(header == f'✅ No violation (explored {detail} states)', label)
        elif expected == 'live':
            properties = detail.split()
            require(re.findall(r'\[(\w+)\]', command) == properties, label)
            require(header.startswith(f'✅ No liveness violation (checked {len(properties)} properties,'), label)
        else:
            temporal = command.startswith('#temporal')
            kind = 'liveness' if temporal else 'safety'
            require(header == f'❌ Violation: {kind}_failure (violates: {expected})', label)
            if temporal:
                require(f'[{expected}]' in command and 'Loop (repeats):' in block, label)
            last = block.rsplit('State ', 1)[-1]
            for field in detail.split():
                require(' = '.join(field.split('=')) in {line.strip() for line in last.splitlines()}, label + ': ' + field)
        print('checked', label, detail)


def axioms(name, text):
    basic = 'does not depend on any axioms'
    if name == 'Address':
        wanted = dict.fromkeys(('necessary', 'legacy', 'clone', 'separateDevices', 'exactOrigin'), basic)
        wanted['sufficient'] = 'depends on axioms: [propext]'
    else:
        wanted = dict.fromkeys(('consistentAt', 'noSubstitution', 'agree'),
                               'depends on axioms: [propext, Classical.choice, Quot.sound]')
    for theorem, expected in wanted.items():
        require(f"'{name}.{theorem}' {expected}" in text.splitlines(), 'Axiom check ' + theorem)


start = time.monotonic()
with tempfile.TemporaryDirectory() as output:
    env = dict(os.environ, LEAN_NUM_THREADS='4', LEAN_PATH=output)
    for name in ('Address', 'Admission', 'Agreement'):
        before = time.monotonic()
        command = ['lake', 'env', 'lean', '-R', str(root), str(root / (name + '.lean'))]
        if name == 'Admission':
            command.extend(['-o', str(Path(output) / 'Admission.olean')])
        run = subprocess.run(command, env=env, cwd=veil, text=True, stdout=subprocess.PIPE,
                             stderr=subprocess.STDOUT, timeout=300)
        print(f'\n== {name} ==', flush=True)
        print(run.stdout, end='', flush=True)
        run.check_returncode()
        require(not re.search(r'error:|warning:|sorryAx|Trusting SMT|failed to reconstruct', run.stdout), name)
        if name == 'Admission':
            validate(run.stdout)
        else:
            axioms(name, run.stdout)
        print(f'{name} passed in {time.monotonic()-before:.2f} s', flush=True)
rss = resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss
divisor = 1048576 if sys.platform == 'darwin' else 1024
print(f'Total {time.monotonic()-start:.2f} s. Largest reported child RSS {rss/divisor:.1f} MiB.')
