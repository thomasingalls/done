"""Checks the Lean and Veil files and says which requirements they carry.

    python3 check.py /path/to/lean/bin                  the Lean files
    python3 check.py /path/to/lean/bin /path/to/veil    and the step models, with a built Veil checkout
"""
import os, re, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

here = Path(__file__).resolve().parent
WHOLE = ['Words', 'Meaning', 'Spec', 'Model', 'Correct', 'Tools', 'Change', 'Meets1', 'Meets2', 'Breaks']
QUICK = ['Table', 'TableRight', 'Quick', 'Page', 'Told', 'Meets3']  # These use the files above, so they come after them.
THEORY = ['Survive', 'Limits', 'Types']  # Limits and Types use Survive.
PLACES = ['Order', 'Growth']  # Growth uses Order.
KEYS = ['Cover']
SMALL = ['Kinds', 'Trees', 'Marks', 'Roles', 'Managers', 'Members', 'Reports', 'Use', 'Costs']
ORDER = WHOLE + QUICK + THEORY + PLACES + KEYS + SMALL
PAIRED = SMALL + ['Types', 'Order']
VERSION = 'version 4.36.0,'
VEIL = 'd618dab314bf67d96f78e1ef226e9b2eb45f9080'
STEPS = {  # model: verdicts in order, each the property that must fail, or None for "holds"
    'Seals': [None, None, 'SECRET_40', 'SECRET_40', 'SECRET_17', 'GO_20', 'GO_20', 'GO_20', 'SECRET_40', 'SECRET_17'],
    'Author': [None, None, 'LOCAL_2', 'LOCAL_3', 'EDIT_11', 'CHEAT_10', 'CHEAT_10', 'LOCAL_12', 'LOCAL_10'],
    'Reader': [None, None, 'KNOW_1', 'KNOW_1', 'MERGE_4', 'GO_2', 'GO_7', 'GO_8', 'noTurns'],
    'Tidy': [None, None, 'FORGET_9', 'FORGET_9', 'FORGET_18', 'FORGET_18'],
    'Windows': [None, 'LOCAL_11', 'LOCAL_17', 'LOCAL_17', 'LOCAL_18', 'LOCAL_18'],
    'Interrupted': [None, None, 'EDIT_5', 'EDIT_5', 'LOCAL_14', 'EDIT_12', 'EDIT_12'],
    'Spread': [None, 'GO_9', 'GO_9', 'GO_9', 'GO_9', 'GO_20', 'GO_12', 'GO_12', 'JOIN_11'],
    'Turns': [None, 'GO_10', 'GO_10', 'GO_22', 'GO_22'],
    'Settle': [None, None, 'oneWinner', 'CLAIM_4', 'CLAIM_4', 'CLAIM_4', 'CLAIM_6', 'CLAIM_6', 'RIGHTS_28', 'RIGHTS_28', 'neverEven'],
    'Removal': [None, None, 'RIGHTS_26', 'RIGHTS_26', 'RIGHTS_32', 'RIGHTS_32', 'RIGHTS_25']}
ALLOWED = {'propext', 'Classical.choice', 'Quot.sound'}
if len(sys.argv) not in (2, 3):
    sys.exit(__doc__)
lean = Path(sys.argv[1]).resolve() / 'lean'
text = {n: (here / f'{n}.lean').read_text() for n in ORDER}
step = {n: (here / 'steps' / f'{n}.lean').read_text() for n in STEPS}


def need(ok, why):
    if not ok:
        sys.exit(why)


def run(cmd, **kw):
    r = subprocess.run([str(c) for c in cmd], text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=170, **kw)
    need(r.returncode == 0, r.stdout)
    return r.stdout.strip()


def names(kind, src):
    return re.findall(rf'^(?:noncomputable )?{kind} ([A-Z]+_\d+)\b', src, re.M)


def code(src):
    return re.sub(r'/-.*?-/|--[^\n]*', '', src, flags=re.S)


need({f.stem for f in here.glob('*.lean')} == set(ORDER) and {f.stem for f in (here / 'steps').glob('*.lean')} == set(STEPS), 'a file is not listed here')
need(VERSION in run([lean, '--version']), 'expected Lean 4.36.0')
for n, src in {**text, **step}.items():
    need(not re.search(r'\b(sorry|admit|axiom|native_decide|unsafe|implemented_by|linter)\b', code(src)), f'{n} has an unfinished step')
stated = names('def', text['Spec'])
need(len(set(stated)) == len(stated), 'a statement appears twice')
need(sorted(stated) == sorted(names('theorem', text['Meets1']) + names('theorem', text['Meets2'])), 'not every statement is met')
need(sorted(stated) == sorted(names('theorem', text['Breaks'])), 'not every statement is broken by something')
need(sorted(stated) == sorted(re.findall(r'^  ([A-Z]+_\d+) : Ecrdt\.\1 L$', text['Meets3'], re.M)) and
     'theorem Quick.meets : Meets Quick.library :=' in text['Meets3'], 'not every statement is met by the quick library')


def model(m):
    env = dict(os.environ, PATH=f'{lean.parent}:{os.environ["PATH"]}', LEAN_NUM_THREADS='2')
    said = run(['lake', 'env', 'lean', here / 'steps' / f'{m}.lean'], cwd=veil, env=env)
    need('error:' not in said and 'sorry' not in said, said)
    lines = [l for l in said.splitlines() if re.match('[✅❌]', l)]
    need(len(lines) == len(STEPS[m]), f'{m}: {len(lines)} verdicts\n{said}')
    for line, want in zip(lines, STEPS[m]):
        need(line.startswith('✅') if want is None else f'(violates: {want})' in line, f'{m}: wanted {want or "no violation"}, got {line}')
    return f'{m}: ' + ', '.join(re.search(r'explored \d+(?: product)? states', l)[0] for l in lines if l.startswith('✅'))


veil = Path(sys.argv[2]).resolve() if len(sys.argv) == 3 else None
if veil:  # These take longest, so they start first.
    need(run(['git', 'rev-parse', 'HEAD'], cwd=veil) == VEIL, f'expected Veil {VEIL}')
    pool = ThreadPoolExecutor(5)
    models = pool.map(model, STEPS)
both = {}
for n in PAIRED:
    for x in names('def', text[n]):
        need(re.search(rf'^theorem {x}_met\b', text[n], re.M) and re.search(rf'^theorem {x}_broken\b', text[n], re.M), f'{x} in {n} lacks an example')
        need(x not in both or x in stated, f'{x} is stated in {n} and {both.get(x)}')
        both[x] = n
with tempfile.TemporaryDirectory() as out:
    env = {'LEAN_PATH': out, 'PATH': '/usr/bin:/bin', 'HOME': out}

    def build(chain):
        for n in chain:
            said = run([lean, '-R', here, '-o', f'{out}/{n}.olean', here / f'{n}.lean'], env=env)
            need(not said, f'{n}:\n{said}')
    with ThreadPoolExecutor(4) as builders:
        list(builders.map(build, [WHOLE + QUICK, THEORY, PLACES, KEYS] + [[n] for n in SMALL]))
    # Every theorem, and the only things it may rest on.
    ask, count = ['import ' + n for n in ORDER], 0
    for n, src in text.items():
        space = []
        for line in src.splitlines():
            m = re.match(r'(namespace|end|(?:private )?theorem) ([\w.]+)', line)
            if not m:
                continue
            if m[1] == 'namespace':
                space += [m[2]]
            elif m[1] == 'end' and space and space[-1] == m[2]:
                space.pop()
            elif m[1] == 'theorem':
                ask.append('#print axioms ' + '.'.join(space + [m[2]]).split('_root_.')[-1]); count += 1
    probe = Path(out) / 'Probe.lean'
    probe.write_text('\n'.join(ask))
    used = set()
    for found in re.findall(r'depends on axioms: \[(.*?)\]', run([lean, probe], env=env), re.S):
        used |= {a.strip() for a in found.split(',')}
    need(used <= ALLOWED, f'unexpected assumptions: {used - ALLOWED}')
print(f'{len(stated)} statements about a whole library: all met by one model, each broken by another library')
print('The same statements are met by the quick library, which answers everything as the model does')
print(f'{len(both)} smaller statements: each met by one version and broken by another')
print(f'{count} theorems, resting only on {", ".join(sorted(used))}')

steps = set()
for m, src in step.items():
    steps |= set(re.findall(r'^(?:safety|temporal \(only := check\)) \[([A-Z]+_\d+)\]', src, re.M))
need(steps <= {x for v in STEPS.values() for x in v if x}, 'a step property is never seen to fail')
if veil:
    for line in models:
        print(line)
    pool.shutdown()
else:
    print('The step models were not run. Give the Veil checkout as well.')

# Which requirements are carried, by name or by a note saying "Also TYPE-4."
carried = {x.replace('_', '-') for x in set(stated) | set(both) | steps}
for src in [*text.values(), *step.values()]:
    for note in re.findall(r'\bAlso ([^.]*)\.', src):
        carried |= set(re.findall(r'[A-Z]+-\d+', note))
rows = {}
for f in sorted((here.parent / 'requirements').glob('*.md')) + [here.parent / '1041-types.md']:
    for m in re.finditer(r'^\| \**([A-Z]+-\d+)\** \|.*\| ([^|]*) \|$', f.read_text(), re.M):
        rows[m[1]] = m[2]
need(carried <= set(rows), f'no such requirement: {carried - set(rows)}')
marked = {n for n, how in rows.items() if 'Lean' in how or 'Veil' in how}
stray = carried - marked
need(not stray, f'carried but not marked Lean or Veil in the lists: {sorted(stray)}')
key = lambda n: (n.split('-')[0], int(n.split('-')[1]))
left = sorted(marked - carried, key=key)
print(f'{len(carried)} of the {len(marked)} requirements marked Lean or Veil are carried')
print('Not carried: ' + (' '.join(left) or 'none'))
listed = sorted(re.findall(r'^\| ([A-Z]+-\d+) \|', (here / 'README.md').read_text().split('## Not carried')[1], re.M), key=key)
need(listed == left, f'README.md lists other lines as not carried: {sorted(set(listed) ^ set(left))}')
