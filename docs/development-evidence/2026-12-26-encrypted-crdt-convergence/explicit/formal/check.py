"""Run in a disposable output directory. No model search happens in Python."""
from pathlib import Path
import os
import re
import subprocess as sp
import sys
import tempfile

root = Path(__file__).resolve().parent
pin = 'd618dab314bf67d96f78e1ef226e9b2eb45f9080'
if len(sys.argv) != 2:
    sys.exit('Usage: python3 check.py /path/to/built/veil')
veil = Path(sys.argv[1]).resolve()


def require(condition, reason):
    if not condition:
        sys.exit(reason)


def run(*cmd, **kw):
    result = sp.run(cmd, text=True, stdout=sp.PIPE, stderr=sp.STDOUT, timeout=240, **kw)
    if result.returncode:
        sys.exit(result.stdout)
    return result.stdout.strip()


def proofs(text, names):
    allowed = {'propext', 'Classical.choice', 'Quot.sound'}
    for name in names.split():
        lines = [s for s in text.splitlines() if s.startswith("'" + name + "' ")]
        require(len(lines) == 1, name)
        line = lines[0].split("' ")[1]
        match = re.fullmatch(r'depends on axioms: \[(.*)\]', line)
        require(line == 'does not depend on any axioms' or
                (match and set(match[1].split(', ')) <= allowed), name)
    print(text)


def traces(text):
    blocks = re.findall(r'^[✅❌][^✅❌]*', text, re.M)
    expected = [
        ('arrivalWins', 'priority', 'chosen=restored sawA2=true'),
        ('shallow', 'target', 'parent=original basis=restored effects=1'),
        ('skip', 'keepPrefix', 'removal=disputed later=admitted'),
        ('double', 'atMostOnce', 'again=true effects=2'),
        ('park', 'goodChain', 'basis=original child=admitted removal=waiting later=waiting'),
        ('intact', 'noTurn', 'basis=original child=admitted removal=waiting effects=0'),
        ('intact', 'noExample', 'removal=disputed later=waiting other=admitted sawA2=true'),
    ]
    commands = re.findall(r'^#(?:model|temporal)_check .*$', (root/'Branches.lean').read_text(), re.M)
    require(len(blocks) == len(commands) == len(expected)+2, 'missing or extra verdicts')
    require(all('change := .intact' in cmd for cmd in commands[:2]), 'wrong policy')
    require('[goodChain] [otherBranch] [badChild] [otherTurns]' in commands[1], 'properties')
    require(blocks[0].strip() == '✅ No violation (explored 540 states)', 'safety')
    require(blocks[1].strip() ==
            '✅ No liveness violation (checked 4 properties, explored 2760 product states)', 'liveness')
    print(blocks[0].strip())
    print(blocks[1].strip())
    for cmd, block, (mode, name, fields) in zip(commands[2:], blocks[2:], expected):
        require('change := .'+mode+'}' in cmd, name)
        temporal = cmd.startswith('#temporal')
        kind = 'liveness' if temporal else 'safety'
        require(block.startswith(f'❌ Violation: {kind}_failure (violates: {name})'), name)
        if temporal:
            require('Loop (repeats):' in block and f'[{name}]' in cmd, name)
        last = {t.strip() for t in block.rsplit('State ', 1)[-1].splitlines()}
        require(all(f.replace('=', ' = ') in last for f in fields.split()), name)
        print(mode, name, fields)


require(run('git', 'rev-parse', 'HEAD', cwd=veil) == pin and
        not run('git', 'status', '--porcelain', cwd=veil), 'expected clean Veil '+pin)
version = run('lake', 'env', 'lean', '--version', cwd=veil)
require('version 4.36.0,' in version, version)
print(version, pin)
with tempfile.TemporaryDirectory() as output:
    env = dict(os.environ, LEAN_NUM_THREADS='4', LEAN_PATH=output)

    def check(unit):
        code = root / (unit+'.lean')
        cmd = ['lake', 'env', 'lean', '-R', str(root), str(code)]
        if unit != 'Branches':
            cmd.extend(['-o', str(Path(output)/(unit+'.olean'))])
        text = run(*cmd, cwd=veil, env=env)
        require(not re.search(r'error:|warning:|sorryAx|Trusting SMT|failed to reconstruct', text), text)
        return text

    proofs(check('Closure'), 'Closure.unique Closure.justified Closure.noSubstitution Closure.included Closure.agree')
    proofs(check('Reader'), 'Reader.dispute_iff Reader.apply_iff Reader.refines')
    proofs(check('Retained'), 'Retained.sameEdges Retained.sound Retained.sufficient Retained.mustWithhold')
    traces(check('Branches'))
    # Produce only numeric, generated observations. No code generated from input.
    x = root.parent
    data = Path(output)/'rows.jsonl'
    repo = x.parents[3]
    run(str(repo/'node_modules/.bin/vitest'), 'run', '--config', str(x/'vitest.config.ts'),
        '--no-cache', 'projection.test.ts', cwd=repo,
        env=dict(os.environ, DONE_EXPLICIT_PROJECTIONS=str(data)))
    answer = run('lake', 'env', 'lean', '--run', str(root/'Replay.lean'), str(data),
                 cwd=veil, env=env)
    require(answer == '845 projections agree, 837 changed decisions detected', answer)
    print(answer)
