"""Holds the documents of this folder against the lists and against Lean.   python3 check.py /path/to/lean/bin          about two minutes. WORKERS=3 says how many files are compiled at once (6 if nothing is said).

    whole.tsv   every line of the lists once, each with a layer or with a reason, and every line that is marked with more than Lean says what stays outside.
    words.tsv   whatever the five readers said that the world needs has words here, and Lean knows each of these words.
    clashes.tsv where two lines as they are stated today cannot both hold, and what becomes of each.
    breaks.tsv  every statement has a library, a way of deciding or a way of showing that breaks it, and Lean has shown that it does. So no statement says nothing.
    Spec.lean   what it states is either kept together by one library (One.lean), or named in STATED below. The rest of the first layer stands in Layer1.lean, and is kept by the same library. The three lines about ranks stand in
                RanksMeet.lean and are shown there.
    Layer4*.lean  the lines about people, with Standing3, TwoSettle and Raising. Everybody.lean has one theorem that says who keeps them: one library, with managers of either kind.

    There are no unfinished proofs, here or in ../equal, and all theorems together rest on Lean's three standard axioms. mk.py compiles every file as soon as what it imports is there, several side by side.
"""
import os, re, subprocess, sys, tempfile, time
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import mk
H = Path(__file__).resolve().parent; D = H.parent
if len(sys.argv) != 2: sys.exit(__doc__)
BIN = Path(sys.argv[1]).resolve(); LEAN = BIN / 'lean'; begun = time.time()
keep = tempfile.TemporaryDirectory(); BUILD = Path(keep.name)
STATED = 'LOCAL_1 EDIT_14 TYPE_14 UNDO_7 UNDO_2 TYPE_5 MAP_1 SUM_1 MOVE_1 SECRET_30 KNOW_20 LOCAL_22 TYPE_2 SECRET_17 EDIT_15 FORGET_26'.split()
# Of the fourth layer. `RIGHTS_30_wished` is a line word for word, and no rule keeps it. For the other four no library keeps them yet, nor is anything bad written down. They belong to other layers now.
STATED4 = 'RIGHTS_30_wished RIGHTS_31_written RIGHTS_37_written RIGHTS_8_awaited TYPE_27'.split(); UNBROKEN = 'RIGHTS_31_written RIGHTS_37_written RIGHTS_8_awaited TYPE_27'.split()
# Shown of managers in ranks by themselves, and not of the whole row (`Layer4p.rights_who`).
ALONE4 = 'RIGHTS_13_line RIGHTS_39_line'.split()
# Lines of a finished layer that no statement can carry: an argument, an example, and a wish.
NO_LEAN = {'RIGHTS-21', 'APP-1', 'OPEN-13'}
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
need(len(marked) == 377, f'the lists have {len(marked)} lines')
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

# What is stated, and what is kept. A statement bears the number of its line. Of several about one line each says in its name which part it is.
text = {n: (H / f'{n}.lean').read_text() for n in ['Spec', 'One', 'RanksMeet', 'Layer1', 'Everybody', 'Layer4', 'Layer4c', 'Layer4d', 'Layer4p', 'Standing3', 'TwoSettle', 'Raising']}
NAME = r'(?:[A-Z]+_\d+(?:_[a-z]\w*)?|TWO_SETTLE|Screen)'
defs = re.findall(r'^def ([A-Z]+_\d+)\b', text['Spec'] + text['RanksMeet'] + text['Layer1'], re.M)
four = re.findall(rf'^(?:def|structure) ({NAME})(?![\w\'])', ''.join(text[n] for n in ['Layer4', 'Layer4c', 'Layer4d', 'Layer4p', 'Standing3', 'TwoSettle', 'Raising']), re.M)
together = [n.upper() for n in re.findall(r'^  ([a-z]+_\d+) : ', text['One'] + text['Layer1'], re.M)]
people = re.findall(rf'^  \w+ : ({NAME}) ', text['Everybody'], re.M)
kept = together + ['TYPE_18', 'SET_2', 'TYPE_12', 'SECRET_12', 'RIGHTS_1'] + re.findall(r'^theorem lines_([A-Z]+_\d+)\b', text['RanksMeet'], re.M)
need(sorted(defs) == sorted(kept + STATED), f'neither kept nor named as stated: {sorted(set(defs) ^ set(kept + STATED))}')
need(sorted(four) == sorted(people + ALONE4 + STATED4), f'about people, neither kept nor named as stated: {sorted(set(four) ^ set(people + ALONE4 + STATED4))}')
line_of = lambda n: {'TWO_SETTLE': 'RIGHTS-15', 'Screen': 'RIGHTS-26'}.get(n) or '-'.join(n.split('_')[:2])
need(all(line_of(n) in marked for n in defs + four), 'a statement about no line')
kept, defs = set(kept + people + ALONE4), defs + four
for i, _, _, _, layer, here, _, _ in rows:
    mine = [n for n in defs if line_of(n) == i]; word = 'kept: ' if any(n in kept for n in mine) else 'stated: '
    if i == 'RIGHTS-26': mine = []
    need(any(re.match(word + n + r'\b', here) for n in mine) if mine else not here.startswith(('kept', 'stated')), f'{i}: what stands here is out of date')
    need(layer not in ('1', '4') or word == 'kept: ' or i in NO_LEAN, f'{i} belongs to a finished layer and is not kept')
    need(set(re.findall(rf'\b{NAME}\b', here)) <= set(defs), f'{i}: names a statement that is not here')

# Compiled anew, all files that stand here and what they need from ../equal. The comparison with the managers of today is among them.
for f in [*H.glob('*.lean'), *(H / 'run').glob('*.lean'), *(D / 'equal').glob('*.lean')]:
    code = re.sub(r'/-.*?-/|--[^\n]*', '', f.read_text(), flags=re.S)
    need(not re.search(r'\b(sorry|axiom|native_decide|unsafe|implemented_by)\b', code), f'{f.name} has an unfinished step')
wrong, said_, took, left = mk.make(BIN, BUILD)
for n, x in said_.items(): need(n not in wrong and 'warning' not in x, f'{n}\n{x[:3000]}')
if left: sys.exit('\n'.join(bad))
def ask(name, text):
    f = BUILD / f'{name}.lean'; f.write_text(text)
    r = subprocess.run([str(LEAN), str(f)], env={'LEAN_PATH': str(BUILD)}, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=300)
    need(r.returncode == 0, '\n'.join(l for l in r.stdout.splitlines() if 'error' in l)); return r.stdout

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
seen = {f.stem for f in H.glob('*.lean')} - {'RanksToday'} | {'Written', 'OneBegan'}; ALL = ''.join(f'import {n}\n' for n in sorted(seen))
# For every statement something bad, and the theorem that says so.
breaks = table('breaks.tsv')
need(sorted(r[0] for r in breaks) == sorted(set(defs) - set(UNBROKEN)), f'broken by nothing, or unknown: {sorted((set(defs) - set(UNBROKEN)) ^ {r[0] for r in breaks})}, or twice')
named = {t for r in breaks for t in [r[2], r[4], *re.findall(r'\((\w+)\)', r[3])] if t != '-'}
# What is shown besides: what every line together forbids, what passes all the same, and which laws stand alone.
named |= set('''for_all_three others_break all_at_once all_at_once_meant mischief_breaks_EDIT_15 still_shown same_verdicts same_screen follow_from_TYPE_3 RIGHTS_14_follows each_law_alone once_alone through_alone lands_alone own_alone whole_alone
  later_alone times_alone either_follows honest_alone forgets_alone opens_alone shut_alone anyOdd_keeps anyOdd_writes anyOdd_RIGHTS_12 anyOdd_RIGHTS_13 anyOdd_RIGHTS_39 anyOdd_not_given ranks_given anybody_not_given anybody_refused
  lasting_keeps_FORGET_26 able_alone listed_alone spared_alone held_alone shared_alone cited_alone said_alone joins_too joins_and_spared first_layer_for ranks_writes verdict_right final_right held_right meant_runs
  sours_keeps sours_breaks_LOCAL_3 sours_does unsure_keeps unsure_breaks_KNOW_6 ranks_frank Equals.equal_frank each_frank_alone homeless_alone louder_refused stranger_wins full_refuses hurried_refuses gentle_never moody_refuses sly_erases lonely_does hushed_lawful
  hushed_frank says_so reader_stops_nobody took_away_unseen stranger_ends_nothing no_key_of_hers carol_may_know anybody_is_alice nobody_asks_whose_device mallory_is_not_alice hers_now devices_inner devices_owned both_with_devices with_devices Ranks.never_iff Ranks.for_good
  Equals.equal_lawful Equals.equal_writes Equals.equal_cited Equals.equal_said Equals.equal_able Equals.equal_listed Equals.equal_spared Equals.equal_held Equals.equal_shared Equals.equal_joins Equals.equal_shown Equals.equal_whose
  Equals.equal_cause Equals.equal_calm Equals.equal_waits Equals.bob_is_out Equals.kitchen_stays Equals.kitchen_gone Equals.list_idle Equals.nothing_lost hushed_breaks nobodys_alone undecided_alone squatter_alone touchy_alone jumpy_alone lenient_alone narrow_alone no_cross ranks_turns ranks_certain
  sly_refused brazen_refused stubborn_refused stranger_opens Equals.equal_narrow Equals.equal_heir Equals.equal_certain Equals.equal_turns Equals.equal_mends Equals.Ask.disputed_right Equals.Ask.owner_right Equals.Ask.manages_right Equals.Ask.now_right Equals.Ask.may_right
  Equals.Ask.settled_right Played.crossed_equal Played.crossed_ranks Played.chain_equal Played.all_gone Played.one_part Played.parts_ranks Played.two_agree Played.two_and_two Played.hushed_pair Played.hushed_not_able Played.handed_over Played.taken_in Played.forged Played.cited_was_false'''.split())
# And of people: what holds of the whole row, what cannot be had, and what somebody can still do.
named |= set('''everybody for_people first_stays_with_devices no_rule_for_both both_out stolen_again standing_inner standingEqual_inner Placed.placed_inner entries_inner people_laws Sieve.lawful Sieve.inner half_meets not_stuck ranks_never_stuck
  Equals.equal_first_waits KeptBack.he_is_back OneBegan.he_is_out OneBegan.nothing_by_it KeptBack.friend_too KeptBack.phone_too KeptBack.whole_unheard told_ranks told_equals KeptBack.cured KeptBack.founder_opens KeptBack.one_of_two_opens Flip.dana_has_it Flip.bob_has_it OldPhone.settled_by_one
  Small.Bot.still_undecided Small.Bot.owners_bot Small.Reads.reads_no_more Small.Reads.noAdmit_refused Small.Spy.hears_no_more Small.Spy.asTheySay_refused Small.oneSheet_breaks_TWO_SETTLE Small.Owner.still_hers Small.Confirm.blocked Small.Confirm.nobody_asked Small.Confirm.heir_has_it
  Small.Founder.takes_all Small.Founder.he_has_it Small.Founder.founder_sweeps alone_is_for_ever botsSay_alone never_handed
  Father.thief_gets_nothing airy_alone taking_back_does_nothing Clerk.entry_right Clerk.now_right'''.split())
clash = table('clashes.tsv')
need(len({c[0] for c in clash}) == len(clash) and all(len(c) == 4 and re.fullmatch(r'kept|layer ([1-9]|10)|open ([1-9]|10)|question ([1-9]|10)|-', c[2]) for c in clash), 'clashes.tsv is not in order')
need(all(i in marked for c in clash for i in c[1].split()), 'clashes.tsv names an unknown line')
told = {n for c in clash for n in re.findall(rf'\b{NAME}\b', c[3])}
need(told <= set(defs), f'clashes.tsv names statements that are not here: {sorted(told - set(defs))}')
known = sorted({w for v in words.values() for w in v.split() if w != '-'} | {w for c in clash for w in re.findall(r'`([^`]+)`', c[3])})
with ThreadPoolExecutor(4) as pool:
    axioms, today, out, _ = [f.result() for f in [pool.submit(ask, 'All', ALL + AXIOMS), pool.submit(ask, 'Today', 'import RanksToday\n' + AXIOMS),
        pool.submit(ask, 'Bad', ALL + ''.join(f'#check @Ecrdt.One.{t}\n' for t in sorted(named))), pool.submit(ask, 'Probe', ALL + ''.join(f'#check @Ecrdt.One.{w}\n' for w in known))]]
theorems = 0
for name, x in [('All', axioms), ('Today', today)]:
    m = re.search(r'(\d+) theorems in \[(.*)\] rest on \[(.*)\]', x)
    if not m: need(False, 'nothing is known about the axioms'); continue
    need(set(m[3].split(', ')) <= FINE, f'something rests on {m[3]}')
    if name == 'All': theorems = int(m[1]); need(seen <= set(m[2].split(', ')), f'nobody looked at {sorted(seen - set(m[2].split(", ")))}')
said = {m[1]: ' '.join(m[2].split()) for m in re.finditer(r'^@?Ecrdt\.One\.([\w.]+) :(.*?)(?=^@?Ecrdt\.One\.[\w.]+ :|\Z)', out, re.M | re.S)}
for s, _, t, wrong_, _ in breaks:
    need(re.search(rf'¬\(?(Ecrdt\.One\.)?(Placed\.)?{s}_?\b', said.get(t, '')), f'{t} does not say that something breaks {s}')
    need(wrong_, f'{s}: what the mistake is, is not said')
if bad: sys.exit('\n'.join(bad))
print(len(ids), 'lines, each once.', len(defs), 'statements:', len(set(together)), 'of the first layer and', len(set(people)), 'about people kept together by one library,', len(kept) - len(set(together) | set(people)), 'more shown of whoever decides or of what is shown, and', len(STATED + STATED4), 'only stated.', len(breaks), 'have something that breaks them.')
print(len(words), 'needs of the readers with', len(known), 'words, and Lean knows them all.', theorems, 'theorems, and nothing assumed but', ', '.join(sorted(FINE)) + '.')
print(len(clash), 'clashes:', dict(Counter(c[2].split()[0] for c in clash)))
print('in layer:', dict(sorted(Counter(r[4] for r in rows).items(), key=lambda x: (x[0] == '-', int(x[0]) if x[0] != '-' else 0))))
print(f'{len(took)} files, {time.time() - begun:.0f} seconds.')
