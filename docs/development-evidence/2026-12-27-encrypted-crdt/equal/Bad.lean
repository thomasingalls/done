import Stories
import Names
/-! **Bad rules, and the statement that refuses each.** For every statement about people here is a rule that somebody could really make, and a story in which that statement is false for it. Each
    check is one instance of the theorem that it is named after, worked out by a program, and our rule passes every one of them (as it has to, by `lists_right`).

    Two of these rules got past the statements that there were before the check of 29 December. `lone` believes whoever is the only one that can be asked. That was our own rule until then, so
    all of them had been proved of it, and with it whoever began a document alone, and was put out, could take it. `unsure` leaves everything open that two people do apart, and no story of the
    older statements here notices. `at_worst_open` and `apart` were added because of them. And four are about what becomes of what somebody did (`honours`, `slips`, `wipes`, `last_word`). They too were our own rule, until it was put behind
    the interface of the whole library, and `ending_keeps`, `thrown`, `list_keeps` and `one_keeps` refuse them. -/
namespace Ecrdt.Equal.Runs
open Ecrdt.Equal.Does Heard
local notation "typed" => Does.nothing

/-! ## The statements, for one story -/

abbrev Any := List Said → List Who → List (List Who)
def alike (x y : List (List Who)) : Bool := x.all (fun l => y.any (same l)) && y.all fun l => x.any (same l)
def rename (f : Who → Who) (s : Said) : Said := { s with by_ := f s.by_, does := s.does.named f }
def plain (v : Said) (l : List Who) : List Who := match v.does with
  | .in_ q => if l.contains v.by_ then each (q :: l) else l
  | .out q => if l.contains v.by_ && l.any (· != q) then l.filter (· != q) else l
  | _ => l
section
variable (r : Any) (first : List Who)
/-- E1, `names`. -/
def names_ (f : Who → Who) (a : List Said) : Bool := alike (r (a.map (rename f)) (first.map f)) ((r a first).map (·.map f))
/-- E1 and E3, `talk`, of which `equal`, `lets_in`, `puts_out` and `others_cannot` are special cases. The last line knows of all the others. -/
def talk_ (rows : List Line) : Bool := let t := tell rows; match t.getLast? with
  | some v => alike (r t first) ((r t.dropLast first).map (plain v)) | none => false
/-- These manage, and nothing is open. -/
def shows_ (rows : List Line) (l : List Who) : Bool := let ls := r (tell rows) first; !ls.isEmpty && ls.all (same l)
/-- E2, `today`. What follows is the same lines as in a document that begins with the people on the list. In `later` the numbers count from there. -/
def today_ (past later : List Line) : Bool :=
  let n := past.length
  let all := past ++ later.map fun (b, d, h) => (b, d, match h with | .all => .all | .only k => .only (List.range n ++ k.map (· + n)))
  match r (tell past) first with | l :: ls => ls.all (same l) && alike (r (tell all) first) (r (tell later) l) | [] => false
/-- E4, `same_evidence`. -/
def order_ (rows : List Line) : Bool := let t := tell rows; alike (r t first) (r t.reverse first)
/-- E6, `somebody`. -/
def somebody_ (rows : List Line) : Bool := let ls := r (tell rows) first; !ls.isEmpty && ls.all fun l => !l.isEmpty
/-- `at_worst_open`. After the late words the list that was there is still a possible one. -/
def worst_ (rows late : List Line) : Bool := match r (tell rows) first with | l :: _ => (r (tell (rows ++ late)) first).any (same l) | [] => false
end

/-! ## The bad rules -/

/-- Read them as they came. -/
def came : Any := fun a f => [(a.foldl (Roll.then_ {} a f) (start {} f)).has]
/-- If it is open, the lowest name wins. It could as well be the oldest account, or the one with the smallest key. -/
def lowest : Any := fun a f => let ls := lists a f; let all := ls.flatMap id
  match ls.filter (·.contains (all.foldl min (all.headD 0))) with | l :: _ => [l] | [] => ls
/-- If it is open, whoever began the document wins. -/
def founders : Any := fun a f => let ls := lists a f; match ls.filter fun l => f.all l.contains || ls.all fun m => (m.filter f.contains).length ≤ (l.filter f.contains).length with | l :: _ => [l] | [] => ls
/-- Whoever was let in by somebody who is out goes too. -/
def cascade : Any := fun a f => (lists a f).map fun l => l.filter fun p => f.contains p || a.any fun s => s.does == .in_ p && l.contains s.by_
/-- Nobody puts out whoever let them in. -/
def grateful : Any := fun a f => lists (a.filter fun s => match s.does with | .out p => !a.any fun g => g.does == .in_ s.by_ && g.by_ == p | _ => true) f
/-- Every removal counts that was allowed as far as its maker had heard. -/
def believed : Any := fun a f =>
  let there := fun (s : Said) (p : Who) => (f.contains p || a.any fun g => s.knows g && g.does == .in_ p) && !a.any fun d => d.name != s.name && s.knows d && d.does == .out p
  let ps := each (f ++ a.filterMap fun s => match s.does with | .in_ p => some p | _ => none)
  [ps.filter fun p => !a.any fun d => d.does == .out p && there d d.by_ && !a.any fun g => g.does == .in_ p && there g g.by_ && g.knows d]
/-- Whoever was let in is in, even if somebody else put them out who had not heard. -/
def welcome : Any := fun a f => let ls := lists a f; ls.map fun l => each (l ++ a.filterMap fun s => match s.does with
  | .in_ p => if l.contains s.by_ && !a.any (fun d => d.does == .out p && d.knows s) then some p else none | _ => none)
/-- As soon as two people change something apart from each other, and nobody has confirmed either, it is open which of the two counts. Unless both are about the same person. -/
def unsure : Any := fun a f =>
  let about := fun (s : Said) => match s.does with | .in_ p => some p | .out p => some p | _ => none
  let new := a.filter fun s => s.does != .nothing && !a.any fun m => m.by_ != s.by_ && m.knows s
  match new.flatMap fun x => (new.filter fun y => !x.knows y && !y.knows x && x.name < y.name && about x != about y).map fun y => (x, y) with
  | (x, y) :: _ => lists (a.erase x) f ++ lists (a.erase y) f | [] => lists a f
/-- What is open can be decided by nobody. -/
def stuck : Any := fun a f => match a.getLast? with | some v => if 1 < (lists a.dropLast f).length && a.dropLast.all v.knows then lists a.dropLast f else lists a f | none => lists a f

/-! The same program again, in which how one thing is read, and who says what came first, can be exchanged. -/
structure Machine where
  step : Choice → List Said → List Who → Roll → Said → Roll := Roll.then_
  before : List Said → List Said → Roll → Said → Said → Bool := before
section
variable (o : Machine) (c : Choice) (a : List Said)
def Machine.ends (r : Roll) (g : List Said) : List Roll := (orders g.length g).map (·.foldl (o.step c g r.has) r)
def Machine.next (l : List Said) (r : Roll) : Option (List Said) :=
  let close := fun k => l.filter fun y => k.contains y || k.any fun x => !o.before a l r x y
  shortest ((l.map fun x => Nat.repeat close l.length (l.filter (· == x))).filter fun k => settled (o.ends c r k))
def Machine.go : Nat → List Said → Roll → List Said × Roll
  | 0, done, r => (done, r)
  | k + 1, done, r => match o.next c a (live a done r) r with | none => (done, r) | some k' => Machine.go k (done ++ k') (r.fix (o.ends c r k'))
def Machine.comes (f : List Who) : List Roll := let (done, r) := o.go c a a.length [] (start c f); o.ends c r (live a done r)
end
/-- Four things that can be changed in who says what came first: how many it takes at least (`need`), whether anybody is asked at all (`ask`), and whether strangers are asked too. And whether whoever names somebody's change has heard all that this one had heard (`named`). -/
structure Way where
  need : Nat := 2
  ask : Bool := true
  strangers : Bool := false
  named : Bool := true
def beforeBy (o : Way) (a l : List Said) (r : Roll) (c y : Said) : Bool :=
  let voters := if o.strangers then each (r.has ++ a.map (·.by_)) else r.has
  let most := fun p => let n := (voters.filter p).length; voters.length < 2 * n && o.need ≤ n
  let past := fun n m => if o.named then reach l n m else n.knows m
  after y c || past y c && !past c y || o.ask && !past y c && !past c y && most (went a · c y) && !most (went a · y c)
def listsBy (o : Way) : Any := fun a f => ({ before := beforeBy o } : Machine).comes {} a f |>.map (·.has)
/-- It is enough if one says what came first, if they are the only one who can be asked. -/
def lone : Any := listsBy { need := 1 }
/-- Nobody is asked what came first. -/
def silent : Any := listsBy { ask := false }
/-- A word speaks for no more than it names itself. That was our own rule until 29 December. -/
def short : Any := listsBy { named := false }
/-- Everybody is asked, whoever they are. -/
def crowd : Any := listsBy { strangers := true }

/-! ## Who refuses whom. First the bad rule fails, and then ours passes -/

def swap : Who → Who | 0 => 1 | 1 => 0 | p => p
def later_ : List Line := [(bob, out alice, only []), (alice, out bob, only [])]
#guard !order_ came [alice, bob, carol] [(alice, out bob, only []), (bob, out carol, only [])]
#guard order_ lists [alice, bob, carol] [(alice, out bob, only []), (bob, out carol, only [])]
#guard !names_ lowest [alice, bob] swap (tell duel)
#guard names_ lists [alice, bob] swap (tell duel)
#guard !today_ founders [alice] [(alice, in_ bob, all)] later_
#guard today_ lists [alice] [(alice, in_ bob, all)] later_
#guard !talk_ cascade [alice] [(alice, in_ bob, all), (bob, in_ carol, all), (alice, out bob, all)]
#guard talk_ lists [alice] [(alice, in_ bob, all), (bob, in_ carol, all), (alice, out bob, all)]
#guard !talk_ grateful [alice] [(alice, in_ bob, all), (bob, out alice, all)]
#guard talk_ lists [alice] [(alice, in_ bob, all), (bob, out alice, all)]
-- `out_is_out`, and `somebody`
def lies : List Line := [(mallory, out alice, only []), (mallory, out carol, only [3])]
#guard !shows_ believed [alice, bob, carol, mallory] (gone ++ lies) [alice, bob, carol]
#guard !shows_ silent [alice, bob, carol, mallory] (gone ++ lies) [alice, bob, carol]
#guard shows_ lists [alice, bob, carol, mallory] (gone ++ lies) [alice, bob, carol]
#guard !somebody_ believed [alice, bob] duel
#guard somebody_ lists [alice, bob] duel
-- `out_wins`
def crossed : List Line := [(alice, in_ bob, only []), (carol, out bob, only [])]
#guard !shows_ welcome [alice, bob, carol] crossed [alice, carol]
#guard shows_ lists [alice, bob, carol] crossed [alice, carol]
-- `strangers`. Nick, whom nobody let in, has many invented friends who all say that they had heard Mallory first
def chorus : List Line := gone ++ [(mallory, out alice, only [])] ++ (List.range 6).map fun i => (20 + i, typed, only [3])
#guard !shows_ crowd [alice, bob, carol, mallory] chorus [alice, bob, carol]
#guard shows_ lists [alice, bob, carol, mallory] chorus [alice, bob, carol]
-- `alone`. Carol, who is there for certain, ends what is open
def decided : List Line := duel ++ [(carol, out bob, all), (carol, in_ alice, all)]
#guard !shows_ stuck [alice, bob, carol] decided [alice, carol]
#guard shows_ lists [alice, bob, carol] decided [alice, carol]
-- `apart`. Alice lets in Dave while Bob lets in Eve
def busy : List Line := [(alice, in_ dave, only []), (bob, in_ eve, only [])]
#guard !shows_ unsure [alice, bob] busy [alice, bob, dave, eve]
#guard shows_ lists [alice, bob] busy [alice, bob, dave, eve]
-- `at_worst_open`. Alice began the document alone, and was put out
def founded : List Line := [(alice, in_ bob, all), (alice, in_ carol, all), (bob, out alice, all), (carol, typed, all)]
def takes : List Line := [(alice, in_ nick, only []), (nick, out bob, all), (nick, out carol, all)]
#guard !worst_ lone [alice] founded takes
#guard shows_ lone [alice] (founded ++ takes) [nick]
#guard worst_ lists [alice] founded takes
-- `fixed_row`. Alice began the document alone. She let in Bob and then Mallory, put out Mallory, and everybody confirmed it all. A year later he names only the word by which he had come in, and says nothing of the one before it
def years : List Line := [(alice, in_ bob, all), (bob, typed, all), (alice, in_ mallory, all), (bob, typed, all), (mallory, typed, all), (alice, out mallory, all), (bob, typed, all), (alice, typed, all)]
def gaps : List Said := tell years ++ [⟨8, mallory, out alice, [2], [], true⟩, ⟨9, mallory, out bob, [2, 8], [], true⟩]
#guard !alike (short gaps [alice]) [[alice, bob]]
#guard alike (lists gaps [alice]) [[alice, bob]]
-- And our rule is that program as it is
#guard alike (listsBy {} (tell (founded ++ takes)) [alice]) (lists (tell (founded ++ takes)) [alice])

/-! What `unsure` and `lone` do in the stories of the other statements: nothing that these would notice. -/
#guard names_ lone [alice, bob] swap (tell duel) && today_ lone [alice] [(alice, in_ bob, all)] later_ && shows_ lone [alice, bob, carol, mallory] (gone ++ lies) [alice, bob, carol] &&
  somebody_ lone [alice, bob] duel && shows_ lone [alice, bob, carol] crossed [alice, carol] && shows_ lone [alice, bob, carol, mallory] chorus [alice, bob, carol] && shows_ lone [alice, bob, carol] decided [alice, carol]
#guard names_ unsure [alice, bob] swap (tell duel) && today_ unsure [alice] [(alice, in_ bob, all)] later_ && shows_ unsure [alice, bob, carol, mallory] (gone ++ lies) [alice, bob, carol] &&
  somebody_ unsure [alice, bob] duel && shows_ unsure [alice, bob, carol] crossed [alice, carol] && shows_ unsure [alice, bob, carol, mallory] chorus [alice, bob, carol] &&
  shows_ unsure [alice, bob, carol] decided [alice, carol] && talk_ unsure [alice] [(alice, in_ bob, all), (bob, out alice, all)] && order_ unsure [alice, bob, carol] later_

/-! ## The same for what becomes of what people did -/

/-- A removal takes away everything that its person ever did. -/
def erases (a : List Said) (f : List Who) (m : Said) : Nat := if (lists a f).all (·.contains m.by_) then stays a f m else 2
/-- A removal takes away nothing that says that it is older. -/
def trusts (a : List Said) (f : List Who) (m : Said) : Nat := if f.contains m.by_ && !a.any (fun d => d.does == .out m.by_ && m.knows d) then 1 else stays a f m
def typedThen : List Line := [(bob, typed, all), (alice, out bob, all), (bob, typed, only [0])]
def nth (rows : List Line) (n : Nat) : Said := ((tell rows)[n]?).getD ⟨0, 0, .nothing, [], [], true⟩
-- What Bob did and Alice had heard stays (`removal_keeps`). What he says he did before does not count (`late_act`).
#guard erases (tell typedThen) [alice, bob] (nth typedThen 0) != 1
#guard trusts (tell typedThen) [alice, bob] (nth typedThen 2) == 1
#guard stays (tell typedThen) [alice, bob] (nth typedThen 0) == 1 && stays (tell typedThen) [alice, bob] (nth typedThen 2) == 2

def Machine.stays (o : Machine) (a : List Said) (f : List Who) (m : Said) (c : Choice := {}) : Nat :=
  let (done, r) := o.go c a a.length [] (start c f); let es := o.ends c r (live a done r)
  if es.any (·.kept m) && (es.all (·.kept m) || r.kept m) then 1 else if es.any (·.kept m) then 0 else 2
def becomes_ (st : List Said → List Who → Said → Nat) (a : List Said) (f : List Who) (k : Nat) : List Nat := (a.take k).map (st a f)
/-- Whoever puts somebody out lets everything stand that they had heard of. So nobody can throw out what they have read. That was so here until the rule was put behind the interface (RIGHTS-33). -/
def honours (a : List Said) (f : List Who) (m : Said) : Nat := stays (a.map fun s => { s with leaves := [] }) f m
/-- What somebody did who has gone cannot be thrown out any more. That was so here too. Whoever is about to be thrown out leaves first. -/
def slips : Machine := { step := fun c g asked r n => let q := Roll.then_ c g asked r n
  match n.does with | .out p => if r.has.contains p then q else { q with kept := fun m => q.kept m || m.by_ == p && r.kept m && !works c g asked r n } | _ => q }
/-- A list that more than half sign ends the place of everybody who is not on it, also of those who had gone years before. So what these did is gone as well, unless it is named. That was so here too. -/
def wipes : Machine := { step := fun c g asked r n => let q := Roll.then_ c g asked r n
  match n.does with | .these l => if works c g asked r n then { q with kept := fun m => q.kept m && (l.contains m.by_ || n.spares m) } else q | _ => q }
-- `ending_keeps`. Alice throws out two of Rolf's three ratings, which she has read
#guard becomes_ honours (without ratings [(3, [1, 2])]) [alice, bob, rolf] 3 == [1, 1, 1]
#guard becomes_ (fun a f m => stays a f m) (without ratings [(3, [1, 2])]) [alice, bob, rolf] 3 == [1, 2, 2]
-- `thrown`. Mallory leaves a minute before he is thrown out
#guard becomes_ (fun a f m => slips.stays a f m) (without slipped [(3, [0, 1])]) [alice, bob, mallory] 2 == [1, 1]
#guard becomes_ (fun a f m => stays a f m) (without slipped [(3, [0, 1])]) [alice, bob, mallory] 2 == [2, 2]
-- `list_keeps`. Zoe left years ago, and a quarrel is ended by a list
def ended : List Said := without settled_ [(5, [0, 1]), (6, [0, 1]), (7, [0, 1])]
#guard becomes_ (fun a f m => wipes.stays a f m) ended [alice, bob, carol, mallory, zoe] 2 == [2, 2]
#guard becomes_ (fun a f m => stays a f m) ended [alice, bob, carol, mallory, zoe] 2 == [1, 2]
/-- Where it takes two, whoever is the last to agree says alone what stays, and one alone can throw out what somebody did who has gone. That was so here for a day, after the three above had been mended. -/
def last_word : Machine := { step := fun c g asked r n => let one := { c with takes := 1 }
  { Roll.then_ c g asked r n with kept := if works c g asked r n then ((r.says one n).with_ one g asked n).kept else (r.says one n).kept } }
-- `one_keeps`. Alice names what stays of Zoe's work, and Mallory is quick to agree and names nothing. Or she has left, and he says it alone
#guard becomes_ (fun a f m => last_word.stays a f m two) (without agreed [(3, [0, 1])]) [alice, bob, mallory, zoe] 2 == [2, 2]
#guard becomes_ (fun a f m => stays a f m two) (without agreed [(3, [0, 1])]) [alice, bob, mallory, zoe] 2 == [1, 1]
#guard becomes_ (fun a f m => last_word.stays a f m two) (without friend [(2, [0])]) [alice, bob, mallory, zoe] 1 == [2]
#guard becomes_ (fun a f m => stays a f m two) (without friend [(2, [0])]) [alice, bob, mallory, zoe] 1 == [1]
-- And that program as it is says what the rule says
#guard becomes_ (fun a f m => ({} : Machine).stays a f m) ended [alice, bob, carol, mallory, zoe] 2 == [1, 2]

/-! ## Where it takes two. Each of these is a way in which somebody could really build it -/

/-- Somebody who says the same is looked for only among what is read together. That was how the first sketch of this did it, and no test noticed: nobody could be let in or put out at all, because Alice's word was long fixed
    when Bob said the same. -/
def together_ : Machine := { step := fun c g asked r n => Roll.then_ c g asked { r with said := r.said.filter g.contains } n }
/-- Words are counted, and not people. Mallory has two devices. -/
def words : Machine := { step := fun c g asked r n =>
  let many := (r.said.filter fun m => m.does == n.does && n.knows m).length + 1
  if (match n.does with | .in_ _ | .out _ => may_ asked r n && c.takes ≤ many | _ => works c g asked r n) then (r.says c n).with_ c g asked n else r.says c n }
/-- Whoever says the same counts, whether or not they manage. -/
def strangers_ (a : List Said) : Machine := { step := fun c g asked r n =>
  let yes := each (n.by_ :: (a.filter fun m => m.does == n.does && n.knows m).map (·.by_))
  if (match n.does with | .in_ _ | .out _ => may_ asked r n && c.takes ≤ yes.length | _ => works c g asked r n) then (r.says c n).with_ c g asked n else r.says c n }
/-- What somebody has said cannot be taken back. In our rule this was so for a while for somebody who was not on the list: "Dave is out" had no effect, because he was not in. -/
def forever : Machine := { step := fun c g asked r n =>
  let q : Roll := { r with said := if stands r n then n :: r.said else r.said }; if works c g asked r n then q.with_ c g asked n else q }
/-- What somebody wanted goes on waiting when they have gone. -/
def ghosts : Machine := { step := fun c g asked r n => let q := Roll.then_ c g asked r n; { q with said := q.said ++ r.said.filter fun m => !q.said.contains m && !q.has.contains m.by_ && r.has.contains m.by_ } }
/-- It is enough when two have said it, whether or not one had heard of the other. This is no bad rule, but more is open with it (`play/heard.py`): which two it was depends on what one reads first. -/
def deaf : Machine := { step := fun c g asked r n =>
  let yes := each (n.by_ :: (r.said.filter fun m => m.does == n.does).map (·.by_))
  if (match n.does with | .in_ _ | .out _ => may_ asked r n && c.takes ≤ yes.length | _ => works c g asked r n) then (r.says c n).with_ c g asked n else r.says c n }
/-- Leaving takes two as well. -/
def kept_ : Machine := { step := fun c g asked r n => if works c g asked r n && (n.does != .out n.by_ || enough c r n) then (r.says c n).with_ c g asked n else r.says c n }
/-- Whoever is alone cannot let in anybody, because there is nobody to say the same. -/
def lonely : Machine := { step := fun c g asked r n =>
  let yes := each (n.by_ :: (r.said.filter fun m => m.does == n.does && n.knows m).map (·.by_))
  let lets_ := match n.does with | .in_ _ => true | _ => false
  if (works c g asked r n && (!lets_ || c.takes ≤ yes.length)) then (r.says c n).with_ c g asked n else r.says c n }
/-- These manage for certain, and nothing is open. -/
def shows2 (o : Machine) (first : List Who) (rows : List Line) (l : List Who) (c : Choice := two) : Bool := let es := o.comes c (tell rows) first; !es.isEmpty && es.all fun e => same l e.has
def ours : Machine := {}
-- `two_let_in`, `two_put_out`: two who want the same get it
#guard !shows2 together_ [alice, bob, carol, mallory] gone2 [alice, bob, carol]
#guard shows2 ours [alice, bob, carol, mallory] gone2 [alice, bob, carol]
-- `one_alone`: one with two devices, or with friends whom he invents, can do nothing
def twice : List Line := [(mallory, out alice, all), (mallory, out alice, all)]
def chorus2 : List Line := [(mallory, in_ nick, all), (nick, out alice, all), (mallory, out alice, all)]
#guard !shows2 words [alice, bob, mallory] twice [alice, bob, mallory] && shows2 ours [alice, bob, mallory] twice [alice, bob, mallory]
#guard !shows2 (strangers_ (tell chorus2)) [alice, bob, mallory] chorus2 [alice, bob, mallory] && shows2 ours [alice, bob, mallory] chorus2 [alice, bob, mallory]
-- `taken_back`
def regrets : List Line := [(alice, in_ dave, all), (alice, out dave, all), (bob, in_ dave, all)]
#guard !shows2 forever [alice, bob, carol] regrets [alice, bob, carol] && shows2 ours [alice, bob, carol] regrets [alice, bob, carol]
-- `waits_there`. Mallory wanted Nick in, and is put out. Then Carol alone gets Nick in
def leftover : List Line := [(mallory, in_ nick, all), (alice, out mallory, all), (bob, out mallory, all), (carol, in_ nick, all)]
#guard !shows2 ghosts [alice, bob, carol, mallory] leftover [alice, bob, carol] && shows2 ours [alice, bob, carol, mallory] leftover [alice, bob, carol]
-- `apart_waits`: whoever acts together with somebody knows it
#guard !shows2 deaf [alice, bob, carol, mallory] [(alice, out bob, all), (mallory, out bob, only [])] [alice, bob, carol, mallory]
#guard shows2 ours [alice, bob, carol, mallory] [(alice, out bob, all), (mallory, out bob, only [])] [alice, bob, carol, mallory]
-- `leaves`, `alone_there`
#guard !shows2 kept_ [alice, bob, carol] [(alice, out alice, all)] [bob, carol] && shows2 ours [alice, bob, carol] [(alice, out alice, all)] [bob, carol]
#guard !shows2 lonely [alice] [(alice, in_ bob, all)] [alice, bob] && shows2 ours [alice] [(alice, in_ bob, all)] [alice, bob]
-- `late_nothing`. If one were enough, what Mallory says late would open it
#guard !shows2 ours [alice, bob, carol, mallory] [(alice, out mallory, all), (mallory, out alice, only [])] [alice, bob, carol] {} && shows2 ours [alice, bob, carol, mallory] (gone2 ++ [(mallory, out alice, only [])]) [alice, bob, carol]

/-! ## One owner -/

/-- What is written comes first, as our rule reads it, and where nothing is written `o` is asked. -/
def asking (o : List Said → Roll → Said → Said → Bool) : Machine := { before := fun a l r c y => after y c || reach l y c && !reach l c y || !reach l y c && !reach l c y && o a r c y }
/-- Only the owner is ever asked. When she has died nothing can be fixed any more, and when she has left, and says that she had not, nobody can say anything. That is how the first sketch did it. -/
def oracle : Machine := asking fun a r c y => match r.owner with | some o => went a o c y && !went a o y c | none => says r (went a · c y) (went a · y c)
/-- The owner is one voice among all others. -/
def voice : Machine := asking fun a r c y => most r.has (went a · c y) && !most r.has (went a · y c)
/-- Whom the document names in the beginning is its owner for ever, also when they had left and somebody let them in again. -/
def crown : Machine := { step := fun c g asked r n => let q := Roll.then_ c g asked r n; { q with owner := c.owner.filter q.has.contains } }
/-- To hand over takes nobody's consent. -/
def dumped : Machine := { step := fun c g asked r n => match n.does with | .hand p => if r.may n && r.owner == some n.by_ then { r with owner := some p } else r | _ => Roll.then_ c g asked r n }
/-- An owner who says nothing is counted as one who has not confirmed. That was so in our own rule until it was checked. With a dead owner, three others and one cheat among them, he could stop everything for good. -/
def counted : Machine := asking fun a r c y => sure r.owner (went a · c y) (went a · y c) ||
  !sure r.owner (went a · y c) (went a · c y) && most r.has (went a · c y) && !most r.has (went a · y c)
/-- What was offered to somebody stands also when they have been put out since. That was so in our own rule too. -/
def lasting : Machine := { step := fun c g asked r n => let q := Roll.then_ c g asked r n
  match n.does with | .out p => { q with said := q.said ++ r.said.filter fun m => m.does == .hand p && m.by_ != p && !q.said.contains m } | _ => q }
/-- More than half can sign a list without the owner. -/
def deposed : Machine := { step := fun c g asked r n => match n.does with | .these _ => let q := Roll.then_ c g asked { r with owner := none } n; { q with owner := r.owner.filter q.has.contains } | _ => Roll.then_ c g asked r n }
def whose2 (o : Machine) (first : List Who) (rows : List Line) : List (Option Who) := (o.comes hers (tell rows) first).map (·.owner)
-- `fixed_row`. She has died, and more than half have confirmed. She has left, and has confirmed that herself
def dead : List Line := [(bob, out mallory, all), (carol, typed, all), (dave, typed, all), (mallory, out bob, only [])]
def returns : List Line := [(alice, out alice, all), (bob, typed, all), (carol, typed, all), (alice, in_ nick, only []), (nick, out bob, all), (nick, out carol, all)]
#guard !shows2 oracle [alice, bob, carol, dave, mallory] dead [alice, bob, carol, dave] hers && shows2 ours [alice, bob, carol, dave, mallory] dead [alice, bob, carol, dave] hers
#guard !shows2 oracle [alice, bob, carol] returns [bob, carol] hers && shows2 ours [alice, bob, carol] returns [bob, carol] hers
-- `fixed_row` again. She has died, and two of the three others have confirmed
#guard !shows2 counted [alice, bob, carol, mallory] (widow ++ [(mallory, out bob, only []), (mallory, out carol, only [3])]) [alice, bob, carol] hers
#guard shows2 ours [alice, bob, carol, mallory] (widow ++ [(mallory, out bob, only []), (mallory, out carol, only [3])]) [alice, bob, carol] hers
-- `offer_over`
def forgiven : List Line := [(alice, hand mallory, all), (alice, out mallory, all), (alice, in_ mallory, all), (mallory, hand mallory, all)]
#guard whose2 lasting [alice, mallory] forgiven == [some mallory] && whose2 ours [alice, mallory] forgiven == [some alice]
-- `two_with_owner`
def year : List Line := [(alice, out mallory, all), (mallory, in_ nick, only [])]
#guard !shows2 voice [alice, mallory] year [alice] hers && shows2 ours [alice, mallory] year [alice] hers
-- `leaves`: from then on it is nobody's
#guard whose2 crown [alice, bob] [(alice, out alice, all), (bob, in_ alice, all)] == [some alice] && whose2 ours [alice, bob] [(alice, out alice, all), (bob, in_ alice, all)] == [none]
-- `hands_over`: an offer changes nothing
#guard whose2 dumped [alice, bob] [(alice, hand bob, all)] == [some bob] && whose2 ours [alice, bob] [(alice, hand bob, all)] == [some alice]
-- `owner_stays`
def list_ : List Line := [(bob, out dave, only []), (dave, out bob, only []), (bob, these [bob, carol, dave], all), (carol, these [bob, carol, dave], all), (dave, these [bob, carol, dave], all)]
def there_ (o : Machine) : Bool := (o.comes hers (tell list_) [alice, bob, carol, dave]).all fun e => e.has.contains alice
#guard !there_ deposed && there_ ours
end Ecrdt.Equal.Runs
