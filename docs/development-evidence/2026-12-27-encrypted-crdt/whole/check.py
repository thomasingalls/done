"""Holds the documents of this folder against the lists and against Lean.   python3 check.py /path/to/lean/bin          a minute and a half to two

    whole.tsv   every line of the lists once, each with a layer or with a reason, and every line that is marked with more than Lean says what stays outside.
    words.tsv   whatever the five readers said that the world needs has words here, and Lean knows each of these words.
    clashes.tsv where two lines as they are stated today cannot both hold, and what becomes of each.
    breaks.tsv  every statement has a library, a way of deciding or a way of showing that breaks it, and Lean has shown that it does. So no statement says nothing.
    Spec.lean   what it states is either kept together by one library (One.lean), or named in STATED below. The rest of the first layer stands in Layer1.lean, and is kept by the same library. The three lines about ranks stand in
                RanksMeet.lean and are shown there.

    There are no unfinished proofs, here or in ../equal, and all theorems together rest on Lean's three standard axioms.
"""
import re, subprocess, sys, tempfile
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
H = Path(__file__).resolve().parent; D = H.parent
if len(sys.argv) != 2: sys.exit(__doc__)
LEAN = Path(sys.argv[1]).resolve() / 'lean'
keep = tempfile.TemporaryDirectory(); BUILD = Path(keep.name)
STATED = 'LOCAL_1 EDIT_14 TYPE_14 UNDO_7 UNDO_2 TYPE_5 MAP_1 SUM_1 MOVE_1 SECRET_30 KNOW_20 LOCAL_22 RIGHTS_30 RIGHTS_34 TYPE_2 SECRET_17 EDIT_15 FORGET_26'.split()
FINE = {'propext', 'Classical.choice', 'Quot.sound'}
bad = []
def need(ok, why):
    if not ok: bad.append(why)
def table(name): return [l.split('\t') for l in (H / name).read_text().splitlines()[1:]]

# The lists, and where each line stands.
marked = {}
for f in [*sorted((D / 'requirements').glob('*.md')), D / '1041-types.md']:
    for l in f.read_text().splitlines():
        m = re.match(r'\| \**([A-Z]+-\d+)\** \|', l)
        if m: marked[m[1]] = 'none' if m[1].startswith('OPEN') else l.strip().strip('|').split('|')[-1].strip()
rows = table('whole.tsv'); ids = [r[0] for r in rows]
need(len(marked) == 370, f'the lists have {len(marked)} lines')
need(sorted(ids) == sorted(marked), f'missing {sorted(set(marked) - set(ids))}, unknown {sorted(set(ids) - set(marked))}, twice {sorted({i for i in ids if ids.count(i) > 1})}')
words = dict(table('words.tsv'))
for i, mark, now, where, layer, here, outside, needs in rows:
    need(mark == marked.get(i), f'{i}: marked {marked.get(i)}, not {mark}')
    need(layer == '-' and outside or layer.isdigit() and 1 <= int(layer) <= 10, f'{i}: neither a layer nor a reason')
    need(not re.search('Lean|Veil', mark) or layer != '-', f'{i} is for Lean and has no layer')
    need(re.fullmatch(r'(Lean|Veil|, )+', mark) or outside, f'{i}: marked {mark}, and nothing says what stays outside')
    for t in filter(None, needs.split(', ')): need(t in words, f'{i}: no words for "{t}"')
    need(needs or layer == '-', f'{i}: needs nothing')
    need(now != 'nowhere' or not where, f'{i}: nowhere, and yet {where}')

# What is stated, and what is kept.
spec, one, ranks, first = [(H / f'{n}.lean').read_text() for n in ['Spec', 'One', 'RanksMeet', 'Layer1']]
defs = re.findall(r'^def ([A-Z]+_\d+)\b', spec + ranks + first, re.M)
together = [n.upper() for n in re.findall(r'^  ([a-z]+_\d+) : ', one + first, re.M)]
kept = together + ['TYPE_18', 'SET_2', 'TYPE_12', 'SECRET_12', 'RIGHTS_1'] + re.findall(r'^theorem lines_([A-Z]+_\d+)\b', ranks, re.M)
need(sorted(defs) == sorted(kept + STATED), f'neither kept nor named as stated: {sorted(set(defs) ^ set(kept + STATED))}')
need(all(n.replace('_', '-') in marked for n in defs), 'a statement about no line')
for i, _, _, _, layer, here, _, _ in rows:
    n = i.replace('-', '_')
    need(re.match(('kept: ' if n in kept else 'stated: ') + n + r'\b', here) if n in defs else not here.startswith(('kept', 'stated')), f'{i}: what stands here is out of date')
    need(layer != '1' or n in kept, f'{i} belongs to the first layer and is not kept')
    need(set(re.findall(r'\b[A-Z]+_\d+\b', here)) <= set(defs), f'{i}: names a statement that is not here')

# Compiled anew: first what everything rests on, then the bad libraries, and beside them the comparison with the managers of today.
sources = [*H.glob('*.lean'), *(H / 'run').glob('*.lean'), *(D / 'equal').glob('*.lean')]
for f in sources:
    code = re.sub(r'/-.*?-/|--[^\n]*', '', f.read_text(), flags=re.S)
    need(not re.search(r'\b(sorry|axiom|native_decide|unsafe|implemented_by)\b', code), f'{f.name} has an unfinished step')
def made(*what):
    r = subprocess.run([str(H / 'mk.sh'), *what], env={'LEAN': str(LEAN), 'BUILD': str(BUILD), 'PATH': '/usr/bin:/bin', 'MAX': '6000'}, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=400)
    need(r.returncode == 0 and 'warning' not in r.stdout, r.stdout); return r.returncode == 0
def ask(name, text):
    f = BUILD / f'{name}.lean'; f.write_text(text)
    r = subprocess.run([str(LEAN), str(f)], env={'LEAN_PATH': str(BUILD)}, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=170)
    need(r.returncode == 0, '\n'.join(l for l in r.stdout.splitlines() if 'error' in l)); return r.stdout
if not made(): sys.exit('\n'.join(bad))
with ThreadPoolExecutor(2) as pool: ok = [f.result() for f in [pool.submit(made, 'breaks'), pool.submit(made, 'today')]]
if not all(ok): sys.exit('\n'.join(bad))

# What every theorem rests on, in all files at once. The comparison with today stands apart, because it has the words of today beside those of here.
AXIOMS = """import Lean.Elab.Command
open Lean Elab Command in
run_cmd do
  let env ← getEnv
  let ours := (env.allImportedModuleNames.filter fun m => ! [`Lean, `Init, `Std].any (·.isPrefixOf m)).toList
  let mut n := 0
  let mut all : NameSet := {}
  for (c, i) in env.constants.toList do
    match env.getModuleIdxFor? c with
    | some m => if ours.contains env.header.moduleNames[m.toNat]! then
        if i matches .thmInfo _ then n := n + 1
        if i matches .axiomInfo _ then all := all.insert c
        for x in ← liftCoreM (collectAxioms c) do all := all.insert x
    | none => pure ()
  IO.println s!"{n} theorems in {ours} rest on {all.toList}"
"""
ALL = 'Layer1 RunRight Written Frank RanksBreak Breaks28 Breaks31 BreaksAll Sealed Played'
theorems, seen = 0, {f.stem for f in H.glob('*.lean')} - {'RanksToday'}
for name, files in [('All', ALL), ('Today', 'RanksToday')]:
    m = re.search(r'(\d+) theorems in \[(.*)\] rest on \[(.*)\]', ask(name, ''.join(f'import {f}\n' for f in files.split()) + AXIOMS))
    if not m: need(False, 'nothing is known about the axioms'); continue
    need(set(m[3].split(', ')) <= FINE, f'something rests on {m[3]}')
    theorems += int(m[1]) if name == 'All' else 0
    need(name != 'All' or seen <= set(m[2].split(', ')), f'nobody looked at {sorted(seen - set(m[2].split(", ")))}')

# For every statement something bad, and the theorem that says so.
breaks = table('breaks.tsv')
need(sorted(r[0] for r in breaks) == sorted(defs), f'broken by nothing, or unknown: {sorted(set(defs) ^ {r[0] for r in breaks})}')
named = {t for r in breaks for t in [r[2], r[4], *re.findall(r'\((\w+)\)', r[3])] if t != '-'}
# What is shown besides: what every line together forbids, what passes all the same, and which laws stand alone.
named |= set('''for_all_three others_break all_at_once all_at_once_meant mischief_breaks_EDIT_15 still_shown same_verdicts same_screen follow_from_TYPE_3 RIGHTS_14_follows each_law_alone once_alone through_alone lands_alone own_alone whole_alone
  later_alone times_alone either_follows honest_alone forgets_alone opens_alone shut_alone anyOdd_keeps anyOdd_writes anyOdd_RIGHTS_12 anyOdd_RIGHTS_13 anyOdd_RIGHTS_39 anyOdd_not_given ranks_given anybody_not_given anybody_refused
  lasting_keeps_FORGET_26 able_alone listed_alone spared_alone held_alone shared_alone cited_alone said_alone joins_too joins_and_spared first_layer_for ranks_writes verdict_right final_right held_right meant_runs
  sours_keeps sours_breaks_LOCAL_3 sours_does unsure_keeps unsure_breaks_KNOW_6 ranks_frank Equals.equal_frank each_frank_alone homeless_alone louder_refused stranger_wins full_refuses hurried_refuses gentle_never moody_refuses sly_erases lonely_does hushed_lawful
  hushed_frank says_so reader_stops_nobody took_away_unseen stranger_ends_nothing no_key_of_hers carol_may_know anybody_is_alice nobody_asks_whose_device mallory_is_not_alice hers_now devices_lawful devices_owned both_with_devices with_devices Ranks.never_iff Ranks.for_good
  Equals.equal_lawful Equals.equal_writes Equals.equal_cited Equals.equal_said Equals.equal_able Equals.equal_listed Equals.equal_spared Equals.equal_held Equals.equal_shared Equals.equal_joins Equals.equal_shown Equals.equal_whose
  Equals.equal_cause Equals.equal_calm Equals.equal_waits Equals.bob_is_out Equals.kitchen_stays Equals.kitchen_gone Equals.list_idle Equals.nothing_lost devices_writes devices_frank hushed_breaks nobodys_alone undecided_alone squatter_alone touchy_alone jumpy_alone lenient_alone narrow_alone no_cross ranks_turns ranks_certain
  sly_refused brazen_refused stubborn_refused stranger_opens Equals.equal_narrow Equals.equal_heir Equals.equal_certain Equals.equal_turns Equals.equal_mends Equals.Ask.disputed_right Equals.Ask.owner_right Equals.Ask.manages_right Equals.Ask.now_right Equals.Ask.may_right
  Equals.Ask.settled_right Played.crossed_equal Played.crossed_ranks Played.chain_equal Played.all_gone Played.one_part Played.parts_ranks Played.two_agree Played.two_and_two Played.hushed_pair Played.hushed_not_able Played.handed_over Played.taken_in Played.forged Played.cited_was_false'''.split())
out = ask('Bad', ''.join(f'import {f}\n' for f in ALL.split()) + ''.join(f'#check @Ecrdt.One.{t}\n' for t in sorted(named)))
said = {m[1]: ' '.join(m[2].split()) for m in re.finditer(r'^@?Ecrdt\.One\.([\w.]+) :(.*?)(?=^@?Ecrdt\.One\.[\w.]+ :|\Z)', out, re.M | re.S)}
for s, _, t, wrong, _ in breaks:
    need(re.search(rf'¬\(?(Ecrdt\.One\.)?{s}_?\b', said.get(t, '')), f'{t} does not say that something breaks {s}')
    need(wrong, f'{s}: what the mistake is, is not said')

clash = table('clashes.tsv')
need(len(clash) == 238 and all(re.fullmatch(r'kept|layer ([1-9]|10)|open ([1-9]|10)|question [1-8]|-', c[2]) for c in clash), f'clashes.tsv is not in order, with {len(clash)} rows')
need(all(i in marked for c in clash for i in c[1].split()), 'clashes.tsv names an unknown line')
told = {n for c in clash for n in re.findall(r'\b[A-Z]+_\d+\b', c[3])}
need(told <= set(defs), f'clashes.tsv names statements that are not here: {sorted(told - set(defs))}')
known = sorted({w for v in words.values() for w in v.split() if w != '-'} | {w for c in clash for w in re.findall(r'`([^`]+)`', c[3])})
ask('Probe', 'import BreaksAll\nimport Written\nimport Played\n' + ''.join(f'#check @Ecrdt.One.{w}\n' for w in known))
if bad: sys.exit('\n'.join(bad))
print(len(ids), 'lines, each once.', len(defs), 'statements:', len(together), 'kept together by one library,', len(kept) - len(together), 'more shown of whoever decides or of what is shown, and', len(STATED), 'only stated.', len(breaks), 'have something that breaks them.')
print(len(words), 'needs of the readers with', len(known), 'words, and Lean knows them all.', theorems, 'theorems, and nothing assumed but', ', '.join(sorted(FINE)) + '.')
print(len(clash), 'clashes:', dict(Counter(c[2].split()[0] for c in clash)))
print('in layer:', dict(sorted(Counter(r[4] for r in rows).items(), key=lambda x: (x[0] == '-', int(x[0]) if x[0] != '-' else 0))))
