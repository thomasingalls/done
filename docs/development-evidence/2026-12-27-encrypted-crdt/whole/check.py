"""Holds the documents of this folder against the lists and against Lean.   python3 check.py /path/to/lean/bin

    whole.tsv   every line of the lists once, each with a layer or with a reason, and every line that is marked with more than Lean says what stays outside.
    words.tsv   whatever the five readers said that the world needs has words here, and Lean knows each of these words.
    clashes.tsv where two lines as they are stated today cannot both hold, and what becomes of each.
    Spec.lean   what it states is either kept together in One.lean, or named in STATED below. No unfinished proofs, and only Lean's three standard axioms.
"""
import re, subprocess, sys, tempfile
from pathlib import Path
H = Path(__file__).resolve().parent; D = H.parent
if len(sys.argv) != 2: sys.exit(__doc__)
LEAN = Path(sys.argv[1]).resolve() / 'lean'
keep = tempfile.TemporaryDirectory(); BUILD = Path(keep.name)
STATED = 'LOCAL_1 EDIT_14 TYPE_14 UNDO_7 UNDO_2 TYPE_5 MAP_1 SUM_1 MOVE_1 SECRET_30 KNOW_20 LOCAL_22 RIGHTS_30 RIGHTS_34 TYPE_2 SECRET_17 EDIT_15 FORGET_26'.split()
bad = []
def need(ok, why):
    if not ok: bad.append(why)
marked = {}
for f in [*sorted((D / 'requirements').glob('*.md')), D / '1041-types.md']:
    for l in f.read_text().splitlines():
        m = re.match(r'\| \**([A-Z]+-\d+)\** \|', l)
        if m: marked[m[1]] = 'none' if m[1].startswith('OPEN') else l.strip().strip('|').split('|')[-1].strip()
rows = [l.split('\t') for l in (H / 'whole.tsv').read_text().splitlines()[1:]]
ids = [r[0] for r in rows]
need(len(marked) == 370, f'the lists have {len(marked)} lines')
need(sorted(ids) == sorted(marked), f'missing {sorted(set(marked) - set(ids))}, unknown {sorted(set(ids) - set(marked))}, twice {sorted({i for i in ids if ids.count(i) > 1})}')
words = dict(l.split('\t') for l in (H / 'words.tsv').read_text().splitlines()[1:])
for i, mark, now, where, layer, here, outside, needs in rows:
    need(mark == marked.get(i), f'{i}: marked {marked.get(i)}, not {mark}')
    need(layer == '-' and outside or layer.isdigit() and 1 <= int(layer) <= 10, f'{i}: neither a layer nor a reason')
    need(not re.search('Lean|Veil', mark) or layer != '-', f'{i} is for Lean and has no layer')
    need(re.fullmatch(r'(Lean|Veil|, )+', mark) or outside, f'{i}: marked {mark}, and nothing says what stays outside')
    for t in filter(None, needs.split(', ')): need(t in words, f'{i}: no words for "{t}"')
    need(needs or layer == '-', f'{i}: needs nothing')
    need(now != 'nowhere' or not where, f'{i}: nowhere, and yet {where}')
spec, one = (H / 'Spec.lean').read_text(), (H / 'One.lean').read_text()
defs = re.findall(r'^def ([A-Z]+_\d+)\b', spec, re.M)
kept = [n.upper() for n in re.findall(r'^  ([a-z]+_\d+) : ', one, re.M)] + ['TYPE_18', 'SET_2', 'SECRET_12', 'RIGHTS_1']
need(sorted(defs) == sorted(kept + STATED), f'neither kept nor named as stated: {sorted(set(defs) ^ set(kept + STATED))}')
need(all(n.replace('_', '-') in marked for n in defs), 'a statement about no line')
for i, _, _, _, _, here, _, _ in rows:
    n = i.replace('-', '_')
    need(here.startswith(('kept: ' if n in kept else 'stated: ') + n) if n in defs else not here.startswith(('kept', 'stated')), f'{i}: what stands here is out of date')
for f in H.glob('*.lean'):
    code = re.sub(r'/-.*?-/|--[^\n]*', '', f.read_text(), flags=re.S)
    need(not re.search(r'\b(sorry|axiom|native_decide|unsafe|implemented_by)\b', code), f'{f.name} has an unfinished step')
r = subprocess.run([str(H / 'mk.sh')], env={'LEAN': str(LEAN), 'BUILD': str(BUILD), 'PATH': '/usr/bin:/bin', 'MAX': '6000'}, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=170)
need(r.returncode == 0 and 'warning' not in r.stdout, r.stdout)
axioms = re.findall(r"'([^']+)' depends on axioms: \[([^\]]*)\]", r.stdout)
need(len(axioms) == 3 and all(set(a.split(', ')) <= {'propext', 'Classical.choice', 'Quot.sound'} for _, a in axioms), r.stdout)
clash = [l.split('\t') for l in (H / 'clashes.tsv').read_text().splitlines()[1:]]
need(len(clash) == 161 and all(re.fullmatch(r'kept|layer ([1-9]|10)|open ([1-9]|10)|question [1-8]|-', c[2]) for c in clash), 'clashes.tsv is not in order')
need(all(i in marked for c in clash for i in c[1].split()), 'clashes.tsv names an unknown line')
told = {n for c in clash for n in re.findall(r'\b[A-Z]+_\d+\b', c[3])}
need(told <= set(defs), f'clashes.tsv names statements that are not here: {sorted(told - set(defs))}')
named = sorted({w for v in words.values() for w in v.split() if w != '-'} | {w for c in clash for w in re.findall(r'`([^`]+)`', c[3])})
probe = BUILD / 'Probe.lean'
probe.write_text('import One\n' + ''.join(f'#check @Ecrdt.One.{w}\n' for w in named))
r = subprocess.run([str(LEAN), str(probe)], env={'LEAN_PATH': str(BUILD)}, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=170)
need(r.returncode == 0, '\n'.join(l for l in r.stdout.splitlines() if 'error' in l))
if bad: sys.exit('\n'.join(bad))
from collections import Counter
print(len(ids), 'lines, each once.', len(defs), 'statements,', len(kept), 'kept together by one library.', len(words), 'needs of the readers with', len(named), 'words, and Lean knows them all.')
print(len(clash), 'clashes:', dict(Counter(c[2].split()[0] for c in clash)))
print('in layer:', dict(sorted(Counter(r[4] for r in rows).items(), key=lambda x: (x[0] == '-', int(x[0]) if x[0] != '-' else 0))))
