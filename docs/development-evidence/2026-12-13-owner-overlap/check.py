"""Validate the saved packet, or rerun both models with an existing built Veil checkout."""
from pathlib import Path
import json
import os
import re
import subprocess
import sys
import time

root = Path(__file__).resolve().parent
pin = 'd618dab314bf67d96f78e1ef226e9b2eb45f9080'
safe = '✅ No violation'
live = '✅ No liveness violation'
temporal = '❌ Violation: liveness_failure (violates: {})'
guard = '❌ Violation: safety_failure (violates: {})'
expected = {
    'Composed': [safe, live, temporal.format('service'), live, live,
                 temporal.format('service'), temporal.format('neverOverlap'),
                 temporal.format('neverBothQueued')],
    'Replacement': [safe] + [guard.format(x) for x in
                             ('drained', 'generation', 'retainUntilKnown', 'reopened',
                              'noRetryRace', 'noLateCommit', 'noRecoveredPage')]
}


def require(condition, label):
    if not condition:
        raise ValueError(label)


def validate(name, output):
    require(not re.search('error:|warning:|sorry|Trusting SMT', output), 'unexpected diagnostics')
    verdicts = [x.split(' (explored')[0].split(' (checked')[0] for x in output.splitlines()
                if x.startswith(('✅', '❌'))]
    require(verdicts == expected[name], name + ' verdicts')
    if name == 'Composed':
        loops = [block.split('Loop (repeats):')[1] for block in output.split('❌')[1:]]
        require('inbound = applied' in loops[0] and 'outbound = requested' in loops[0]
                and 'outbound = submitting' not in loops[0], 'overtaking')
        require('inbound = queued' in loops[1] and 'outbound = flushing' in loops[1], 'cycle')
    else:
        require('lateDrain = true' in output and 'creditedOldReply = true' in output,
                'replacement controls')


for name in expected:
    validate(name, (root / (name.lower() + '.txt')).read_text())
if len(sys.argv) > 1:
    veil = Path(sys.argv[1]).resolve()
    require(subprocess.check_output(['git', 'rev-parse', 'HEAD'], cwd=veil,
                                    text=True).strip() == pin, 'Veil revision')
    for name in expected:
        start = time.monotonic()
        result = subprocess.run(['lake', 'env', 'lean', str(root / (name + '.lean'))],
                                env=dict(os.environ, LEAN_NUM_THREADS='4'), cwd=veil, check=True,
                                text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        validate(name, result.stdout)
        print(name, round(time.monotonic() - start, 2), 'seconds')

trace = json.loads((root / 'force.json').read_text())
require(trace['flushFirst'] == ['armed', 'ready', 'flushing', 'registered', 'head-flush',
                               'flushed', 'durable', 'apply'], 'flush first')
require(trace['pageFirst'] == ['registered', 'attached', 'head-none', 'apply', 'durable'],
        'page first')
require(trace['closeBeforeApply'] == ['registered'] and trace['onceOffline'] == 4
        and trace['retained'] and sum(trace['rowCounts'].values()) == 2724, 'replay')
require(trace['closeBeforeRecord'] == ['losing', 'reply'] and trace['newAcceptances'] == 2
        and trace['oncePerDevice'] == 6, 'lost reply')

for run in ('first', 'repeat'):
    summary = json.loads((root / (run + '.json')).read_text())
    for s in summary['sides']:
        n, m = s['counts'], s['ms']
        require(list(n.values()) == sorted(n.values(), reverse=True), 'filters')
        require(n['productive'] == m['productiveWindow']['n'] == m['prelude']['n'], 'matches')
        require(n['fits'] == m.get('margin', {}).get('n', 0), 'fits')
        require(s['peak']['pairedSerialized'] <= 4194304, 'byte screen')
        print(run, s['role'], s['cards'], n['productive'], n['fits'])
print('Packet checks passed')
