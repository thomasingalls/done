"""Checks the enumeration itself. Run: python3 check.py"""
import re, sys
from pathlib import Path

here = Path(__file__).resolve().parent
files = sorted((here / 'requirements').glob('*.md')) + [here / '1041-types.md', here / '1044-showing.md']
WAYS = {'Lean', 'Veil', 'argument', 'test', 'measure', 'example', 'review'}
WHO = {'cheating member', 'relay', 'removed member', 'newcomer', 'limited reader', 'thief', 'outsider', 'hostile code',
       'restored copy', 'absence', 'interruption', 'flood', 'old software', 'our own mistakes', 'everyone', 'honest'}
# Words that would mean a construction has crept into a requirement.
BANNED = r'\b(Yjs|Automerge|RGA|Lamport|quorum|hub|IndexedDB|OPFS|Rust|WASM|WebAssembly|MLS|zero-knowledge|Merkle|vector clock|tombstone)\b'
problems, ids, bold, ways = [], {}, set(), {}
for f in files:
    head = None
    for line in f.read_text().splitlines():
        if not line.startswith('|'):
            head = None
            continue
        cells = [c.strip() for c in line.strip('|').split('|')]
        if head is None:
            head = cells
            continue
        m = re.fullmatch(r'(\**)([A-Z]+-\d+)\1', cells[0])
        if not m:
            continue
        name = m[2]
        if len(cells) != len(head):
            problems.append(f'{name}: {len(cells)} cells under {len(head)} headings')
            continue
        if name in ids:
            problems.append(f'{name} appears twice')
        ids[name] = f.name
        if m[1]:
            bold.add(name)
        row = dict(zip(head, cells))
        if any(not c for c in cells):
            problems.append(f'{name} has an empty cell')
        must = cells[1]
        if len(must.split()) > 50:
            problems.append(f'{name} is {len(must.split())} words long')
        if f.name != '1044-showing.md' and re.search(BANNED, must + cells[2], re.I):
            problems.append(f'{name} names a mechanism')
        for w in filter(None, (x.strip() for x in row.get('Shown by', '').split(','))):
            ways.setdefault(w, []).append(name)
            if w not in WAYS:
                problems.append(f'{name}: unknown way "{w}"')
        for w in filter(None, (x.strip() for x in row.get('Against', '').split(','))):
            if w not in WHO:
                problems.append(f'{name}: unknown "{w}"')
families = {}
for name in ids:
    fam, n = name.split('-')
    families.setdefault(fam, []).append(int(n))
for fam, ns in families.items():
    if sorted(ns) != list(range(1, len(ns) + 1)):
        problems.append(f'{fam} is not numbered 1 to {len(ns)}')
refs = 0
for f in here.rglob('*.md'):
    for r in re.findall(r'\b([A-Z]{2,}-\d+)\b', f.read_text()):
        refs += 1
        if r not in ids:
            problems.append(f'{f.name} refers to {r}, which does not exist')
    for target in re.findall(r'\]\(([^)#]+?)(?:#[^)]*)?\)', f.read_text()):
        if '://' not in target and not (f.parent / target).exists():
            problems.append(f'{f.name} links to missing {target}')
start = (here / '1039-scope.md').read_text().split('## Start here')[1].split('## Words')[0].split('| List |')[0]
if set(re.findall(r'[A-Z]+-\d+', start)) != bold:
    problems.append('Start here and the bold lines differ: ' + str(set(re.findall(r'[A-Z]+-\d+', start)) ^ bold))
if len(bold) != 20:
    problems.append(f'{len(bold)} bold lines')
rows = (here / 'coverage.tsv').read_text().splitlines()[1:]
covered = set()
for row in rows:
    who, _, lines = row.split('\t')
    found = re.findall(r'[A-Z]+-\d+', lines)
    if not found:
        problems.append(f'{who} goes nowhere')
    for r in found:
        covered.add(r)
        if r not in ids:
            problems.append(f'coverage of {who}: {r} does not exist')
own = [n for n in ids if not n.startswith('PROOF-')]
print(f'{len(own)} requirements in {len(families) - 1} families, {len(ids) - len(own)} lines about showing them')
print(', '.join(f'{w} {len([n for n in v if not n.startswith("PROOF-")])}' for w, v in sorted(ways.items())))
print(f'{len(rows)} candidates traced, {len(refs * [0])} references resolved')
print('Lines no candidate asked for:', ' '.join(sorted((n for n in own if n not in covered), key=lambda n: (n.split('-')[0], int(n.split('-')[1])))))
if problems:
    sys.exit('\n'.join(problems))
