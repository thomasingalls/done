"""One mistake at a time is planted in the judge, and it is seen whether the play against today's model notices (`Compare`), and whether a story ends otherwise (`Stories`).

    python3 play.py /path/to/lean/bin mistakes       about three minutes

A mistake is a piece of text in Run.lean or Settle.lean and what stands there instead. Today's model knows nothing of settled points, closings, seats, conditions, bounds, numbers and newer releases, so for
these (`NEW`) only the stories can notice anything.
"""
from concurrent.futures import ThreadPoolExecutor
S, R = 'Settle', 'Run'
# What today's model knows as well.
KNOWN = [
    (R, 'a piece with a false signature passes', '| .bring b _ => b.fits | _ => true) &&', '| .bring b _ => b.fits || true | _ => true) &&'),
    (R, 'a deletion may need something', '|| r.needs.isEmpty && r.only.isEmpty && !r.whole)', '|| true)'),
    (R, 'records of other documents count', 'r.doc == home && !r.word && r.effects', '!r.word && r.effects'),
    (R, 'a thing that is known has to count too', 'def knows (i : Id) : Bool := D.there.any (·.makes i)', 'def knows (i : Id) : Bool := D.there.any fun x => x.makes i && D.may x .add'),
    (R, 'what somebody else made passes for one\'s own', '|| x.name == i.act && x.who != r.who\ndef writesOver', '\ndef writesOver'),
    (R, 'whoever may write may erase anything', 'def rights : List Right := [.read, .recall, .add, .change, .erase,', 'def rights : List Right := [.read, .recall, .add, .change,'),
    (R, 'whoever may write may look back', 'def rights : List Right := [.read, .recall, .add,', 'def rights : List Right := [.read, .add,'),
    (R, 'taking back one\'s own deletion takes the right to look back', 'D.there.any fun x => x.name == c.act && x.who != r.who | _ => false\n', 'D.there.any fun x => x.name == c.act | _ => false\n'),
    (R, 'a false claim about whose work it undoes passes', 'r.undoes && r.covers.any (D.other r)', 'r.undoes && false'),
    (R, 'a thing that was never made passes', 'x.name == i.act && x.effects[i.nth]?.isNone', 'x.name == i.act && false'),
    (R, 'what is no deletion passes for one', '(match e.does with | .hide _ => false | _ => true) | none => false', '(match e.does with | .hide _ => false | _ => false) | none => false'),
    (R, 'whatever somebody needs has only to be here', 'r.needs.all fun n => g.any (·.name == n))\n', 'r.needs.all fun n => D.there.any (·.name == n))\n'),
    (R, 'whatever something needs may be refused', 'def restsOnBad (good g : List Record) (r : Record) : Bool := r.needs.any fun n => g.any', 'def restsOnBad (good g : List Record) (r : Record) : Bool := r.needs.any fun n => false && g.any'),
    (R, 'of two with one name both have to count', 'g.any (·.name == n) && !good.any (·.name == n)', 'g.any (·.name == n)'),
    (R, 'something missing is a reason to refuse', '|| restsOnBad good g r)', '|| restsOnBad good g r || !r.ids.all D.knows)'),
    (R, 'a missing permission is a reason to refuse', '| .right => rights.any fun x => D.takes r x && D.out r x', '| .right => rights.any fun x => D.takes r x && !D.may r x'),
    (R, 'a ground has to stand against all rights', '| .right => rights.any fun x => D.takes r x && D.out r x', '| .right => rights.all fun x => !D.takes r x || D.out r x'),
    (R, 'one right is enough', 'def allowed (r : Record) : Bool := rights.all fun x => !D.takes r x || D.may r x', 'def allowed (r : Record) : Bool := rights.any fun x => D.takes r x && D.may r x'),
    (R, 'only one round is made', 'def found {A : Type} (step : List A → A → Bool) (l : List A) : List A := more_ step l l.length []', 'def found {A : Type} (step : List A → A → Bool) (l : List A) : List A := more_ step l 1 []'),
    (R, 'the rounds end one too early', 'if more.length = g.length then g else', 'if more.length ≤ g.length + 1 then g else'),
    (R, 'a word that names itself counts', '!(r.under ++ r.heard).contains r.name && (r.who', '(r.who'),
    (R, 'somebody may seat others as high as they stand', 'decide (height r < seat r))', 'decide (height r ≤ seat r))'),
    (R, 'whoever stands first may say any height', '(r.who != 0 || height r == 0) &&', ''),
    (R, 'an ending needs no standing', 'decide (seat a ≤ height r) && (!past r || past a)', '(!past r || past a)'),
    (R, 'whoever may not look back can give that', 'decide (seat a ≤ height r) && (!past r || past a)', 'decide (seat a ≤ height r)'),
    (R, 'a permission sets aside endings that it had not heard of', '!(r.heard.contains d.name && (lifts r d || lifts b d))', '!(height r < height d || lifts b d)'),
    (R, 'a permission sets aside any ending that it had heard of', '!(r.heard.contains d.name && (lifts r d || lifts b d))', '!r.heard.contains d.name'),
    (R, 'an ending from below reaches a permission from above', 'decide (height d < seat r) && !(r.heard', '!(r.heard'),
    (R, 'nothing goes on from an earlier permission', '(r :: if citedBy r n then ok.filter (goesOn g r) else [])', '[r]'),
    (R, 'what a permission only takes in goes on as well', '(r :: if citedBy r n then ok.filter (goesOn g r) else [])', '(r :: ok.filter (goesOn g r))'),
    (R, 'it goes on from a permission that gave less', 'decide (seat b ≤ seat r) && (!past r || past b)', 'true'),
    (R, 'what an ending honours is lost', '|| n.any fun c => (known d).contains c.name', ''),
    (R, 'a permission covers only what names it', 'c.under.contains r.name || (known r).contains c.name', 'c.under.contains r.name'),
    (R, 'the later ending does not take the place of the earlier', 'l.filter fun d => l.all fun c => !lifts c d', 'l'),
    (R, 'endings of equal height set each other aside', '(r.who == d.who || decide (height r < height d))', 'true'),
    (R, 'words from the same height decide about each other', 'counting m (l.filter (height · != top)) (ok ++ l.filter fun r => height r == top &&', 'counting m (l.filter (height · != top)) (ok ++ l.filter fun r => (height r == top || height r == top + 1) &&'),
    (R, 'a permission that fell is as good as none', '(granted g F w k n || n.all fun c => c.under.all fun m => F.backed.any fun r => r.name == m && (target g r).any (·.1 == w)) || fallen g F w k n', '(granted g F w k n || n.all fun c => c.under.all fun m => F.backed.any fun r => r.name == m && (target g r).any (·.1 == w))'),
    (R, 'an ending refuses also what names a permission that is not here', '(granted g F w k n || n.all fun c => c.under.all fun m => F.backed.any fun r => r.name == m && (target g r).any (·.1 == w)) || fallen', 'true || fallen'),
    (R, 'nothing is refused while its permission is not here', '(granted g F w k n || n.all fun c => c.under.all fun m => F.backed.any fun r => r.name == m && (target g r).any (·.1 == w)) || fallen', 'granted g F w k n || fallen'),
    (R, 'a permission of any kind fell with its maker', '!F.counts.contains r && about g r w k && gives r && citedBy r n', '!F.counts.contains r && (about g r w k || true) && gives r && citedBy r n'),
    (R, 'whoever may read may look back', '&& (x != .recall || past r)', ''),
    (R, 'names are looked up in the whole document', 'let here := (allRecords h).filter (·.part == p);', 'let here := (allRecords h);'),
    (R, 'twice is twice', "| _ => none).eraseDups\n/-- The desk", "| _ => none)\n/-- The desk"),
    (R, 'it is not said that what it needs is here', 'if D.absent r then .waiting .missing else .waiting .rests', '.waiting .missing'),
    (R, 'something that is missing goes for a missing permission', 'else if !D.allowed r then .waiting .noPermissionYet else if', 'else if'),
]
# What it does not know.
NEW = [
    (R, 'writing over somebody else\'s value takes no right', '| some ⟨b, .under _⟩ => b.any (D.other r) || e.saw.any (D.other r)', '| some ⟨b, .under _⟩ => false && (b.any (D.other r) || e.saw.any (D.other r))'),
    (R, 'a wide deletion takes no right', 'def Scope.broad (s : Scope) : Bool := !(s.within.isEmpty && s.between.isEmpty && s.alike.isEmpty)', 'def Scope.broad (_ : Scope) : Bool := false'),
    (R, 'a point that is not here makes others late', '!r.heard.contains q && D.pointed q', '!r.heard.contains q'),
    (R, 'any settling makes others late', '| .says (.settle (some q) _) => !r.heard.contains q && D.pointed q', '| .says (.settle q _) => !q.any fun q => r.heard.contains q || !D.pointed q'),
    (R, 'a claim is settled, and its share is not counted first', '(D.listed x && !D.listed r ||\n', '(\n'),
    (R, 'what is settled can still be refused', 'def ground (raised : List Record) (r : Record) : Option Ground := if D.listed r then none else', 'def ground (raised : List Record) (r : Record) : Option Ground :='),
    (R, 'final before its permission is', 'D.listed r && r.under.all D.settles && r.claims', 'D.listed r && r.claims'),
    (R, 'final before its award is', '&& r.claims.all (D.secured r) &&', '&&'),
    (R, 'a bound goes by the count that somebody states', '|| decide (D.most r.who ≤ (D.there.filter (D.ahead r)).length)', ''),
    (R, 'and by what others did', '!x.word && x.who == r.who && D.once x && (decide', '!x.word && D.once x && (decide'),
    (R, 'and by what was never allowed', 'x.who == r.who && D.once x && (decide', 'x.who == r.who && (D.once x || true) && (decide'),
    (R, 'nothing opens a closing again', '!D.says.any (·.body == .says (.reopen c.name)) && b.all', '(true || D.says.any (·.body == .says (.reopen c.name))) && b.all'),
    (R, 'closing one card closes all', 'b.all fun x => e.does.ids.any fun i => i == x || hs.contains i', 'true'),
    (R, 'what lies in a closed box stays open', 'i == x || hs.contains i', 'i == x'),
    (R, 'the last closing decides', 'l.filter fun c => l.all fun d => !c.heard.contains d.name', 'l.filter fun c => l.all fun d => !d.heard.contains c.name'),
    (R, 'nobody can say which closing stands', '(D.preferred c || l.all fun d => !D.preferred d)', 'true'),
    (R, 'closing stops erasing', 'def shutOff (r : Record) (e : Effect) : Bool := !e.does.erases &&', 'def shutOff (r : Record) (e : Effect) : Bool :='),
    (R, 'one closed card stops all ten', 'r.effects.all (D.shutOff r) || r.whole', 'r.effects.any (D.shutOff r) || r.whole'),
    (R, 'a seat is given away under each of two words', 'g\' != g || t.name == s.name || D.preferred s && !D.preferred t', 'true || g\' != g || D.preferred t'),
    (R, 'the word of somebody who gave it away twice holds', 'decide (total (D.awards n d) ≤ t.2.2.1) && says d', 'says d'),
    (R, 'whoever says so decides', 'if m = n ∧ s.who = d then some (c, much)', 'if m = n ∧ d = d then some (c, much)'),
    (R, 'one decider is enough', 'decide (t.2.1 ≤ (t.1.eraseDups.filter', 'decide (1 ≤ (t.1.eraseDups.filter'),
    (R, 'what others were given refuses one\'s own share', '!D.shared r c && decide (t.2.2.1 < c.much', 'decide (t.2.2.1 < c.much'),
    (R, 'a settled seat is given away again', 'total ((D.wins c.terms ++ D.spent c.terms).filter (·.1 != r.name))) || decide', 'total ((D.wins c.terms).filter (·.1 != r.name))) || decide'),
    (R, 'a share is there again each time', 'decide (D.asked r c.terms + c.much ≤ s.2)', 'decide (c.much ≤ s.2)'),
    (R, 'a claim can never be let go', 's.who == d && s.body == .says (.lapse r.name)', 'false && s.who == d && s.body == .says (.lapse r.name)'),
    (R, 'any number is believed', 'D.there.any (fun y => y.name == n && r.line != y.line + 1) || g.any fun y => y.name == n && !D.listed y', 'false && (g.any fun y => y.name == n && !D.listed y)'),
    (R, 'a number that stands on a false one is believed', '|| g.any fun y => y.name == n && !D.listed y', '|| (false && g.any fun y => y.name == n && !D.listed y)'),
    (R, 'a value may stand below one that its author saw', 'r.follows.any (fun i => D.there.any fun x => x.name == i.act && decide (r.line ≤ x.line)) ||', ''),
    (R, 'whoever had seen it is stopped by it', '&& !(D.knewOf x).contains e && !(D.knewOf e).contains x', ''),
    (R, 'any other field stops it', 's.box == some c.1 && s.slot == .under k', 's.box == some c.1'),
    (R, 'what is settled can be stopped', 'def stops (x e : Record) : Bool := !D.listed e && D.touches', 'def stops (x e : Record) : Bool := D.touches'),
    (R, 'conditions are never asked about', 'def touches (x e : Record) : Bool :=', 'def touches (x e : Record) : Bool := false &&'),
    (S, 'of two that stop each other none stands', 'first.filter (name · == least)', 'first'),
    (S, 'the greatest name falls first', '(first.map name).foldl min ((first.head?.map name).getD 0)', '(first.map name).foldl max 0'),
    (S, 'whatever needs something that falls stands', '!falls.any fun y => x == y || needs x y', '!falls.any fun y => x == y'),
    (R, 'the wrong reason: its condition, although it has none', '.refused (if T.halted r then .condition else .rests)', '.refused .condition'),
    (R, 'a record that nobody here can read stops others, whoever signed it', '(q.part == p && Ranks.has g F q.who (some q) x || q.part == everywhere && Ranks.has g E q.who (some q) x)', '(q.part == p || q.part == everywhere)'),
    (R, 'what is said about every part at once holds in each', 'if s.part ≠ everywhere ∧ s.name = n ∧', 'if s.name = n ∧'),
    (R, 'whoever may read stops others with something that nobody can read', '(x.reaches || q.who == r.who) && ', ''),
    (R, 'whoever says something false waits for a permission', 'else if D.never r then .refused (.ground .untrue) else .waiting', 'else .waiting'),
    (R, 'somebody else may say that they stand first', '|| s.who != 0 && height s == 0 else', 'else'),
    (R, 'every word is for good', '(r.who == 0 || match r.body with | .says v => v.takes.isNone | .does _ => false)', 'true'),
    (R, 'a record that nobody here can read is passed over', 'else if D.clouded r then .waiting .newer else', 'else'),
    (R, 'a message opens although it names an ending that nobody here knows', 'm.names.all fun n => (allRecords h).any', 'm.names.all fun n => true || (allRecords h).any'),
    (R, 'news in one message does not open another', 'found (fun o m => opensOf g keys (o.flatMap (·.facts)) m) (mail l)', 'found (fun _ m => opensOf g keys [] m) (mail l)'),
    (R, 'nobody can let go of news', 'w.any (·.body == .says (.letGo n)) ||', ''),
    (R, 'words about every part are not heard', 'here.filter (Ranks.says g F) ++ above.filter (Ranks.says g E)', 'here.filter (Ranks.says g F)'),
]


def one(a):
    tools, out, env, texts, program, run, (n, (where, what, old, new)) = a
    text = dict(zip((S, R), texts))
    if text[where].count(old) != 1: return what, f'the text is there {text[where].count(old)} times', '', []
    text[where] = text[where].replace(old, new)
    play, wrong = program(tools, out, env, text[S], text[R], out / f'mistake{n}', out / 'right')
    if not play: return what, 'Lean: ' + wrong[:300], '', []
    after = ''
    for first in range(0, 3000 if n < len(KNOWN) else 500, 500):
        r = run([play, first, 500], env)
        if r.returncode:
            m = [l for l in r.stdout.splitlines() if l.startswith('history')]
            after = m[0].split(':')[0] if m else f'stopped with {r.returncode}'
            break
    return what, '', after, [l[7:] for l in run([play, 'stories'], env).stdout.splitlines() if l.startswith('story: ')]
def all_(tools, out, env, texts, program, run):
    missed = broken = both = 0
    with ThreadPoolExecutor(3) as pool:
        for what, trouble, after, stories in pool.map(one, [(tools, out, env, texts, program, run, m) for m in enumerate(KNOWN + NEW)]):
            if trouble: broken += 1; print(f'NOT PLANTED  {what}: {trouble}', flush=True); continue
            if not after and not stories: missed += 1
            both += bool(after and stories)
            print(f"{'ok ' if after or stories else 'NOT NOTICED'} {what}. Play: {after or 'nothing'}. Stories: {len(stories)}{', such as ' + repr(stories[0]) if stories else ''}", flush=True)
    print(f'{len(KNOWN) + len(NEW)} mistakes, {broken} not planted, {missed} not noticed, {both} noticed by both.')
    return 1 if missed or broken else 0
