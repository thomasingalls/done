import Stories
import Names
/-! **Bad rules, and the statement that refuses each.** For every statement about people here is a rule that somebody could really make, and a story in which that statement is false for it. Each
    check is one instance of the theorem that it is named after, worked out by a program, and our rule passes every one of them (as it has to, by `lists_right`).

    Two of these rules got past the statements that there were before the check of 29 December. `lone` believes whoever is the only one that can be asked. That was our own rule until then, so
    all of them had been proved of it, and with it whoever began a document alone, and was put out, could take it. `unsure` leaves everything open that two people do apart, and no story of the
    older statements here notices. `at_worst_open` and `apart` were added because of them. -/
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
def came : Any := fun a f => [(a.foldl (Roll.then_ a f) (start f)).has]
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

/-! The same program with three things that can be changed: how many it takes at least to say what came first (`need`), whether anybody is asked at all (`ask`), and whether strangers are asked too. -/
structure Way where
  need : Nat := 2
  ask : Bool := true
  strangers : Bool := false
section
variable (o : Way) (a : List Said)
def beforeBy (asked : List Who) (c y : Said) : Bool :=
  let voters := if o.strangers then each (asked ++ a.map (·.by_)) else asked
  let most := fun p => let n := (voters.filter p).length; voters.length < 2 * n && o.need ≤ n
  after y c || o.ask && !y.knows c && !c.knows y && most (went a · c y) && !most (went a · y c)
def nextBy (l : List Said) (r : Roll) : Option (List Said) :=
  let close := fun k => l.filter fun y => k.contains y || k.any fun c => !beforeBy o a r.has c y
  shortest ((l.map fun c => Nat.repeat close l.length (l.filter (· == c))).filter fun k => settled (ends r k))
def goBy : Nat → List Said → Roll → List Said × Roll
  | 0, done, r => (done, r)
  | k + 1, done, r => match nextBy o a (live a done r) r with | none => (done, r) | some k' => goBy k (done ++ k') (r.fix (ends r k'))
def listsBy : Any := fun a f => let (done, r) := goBy o a a.length [] (start f); (ends r (live a done r)).map (·.has)
end
/-- It is enough if one says what came first, if they are the only one who can be asked. -/
def lone : Any := listsBy { need := 1 }
/-- Nobody is asked what came first. -/
def silent : Any := listsBy { ask := false }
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
def nth (rows : List Line) (n : Nat) : Said := ((tell rows)[n]?).getD ⟨0, 0, .nothing, []⟩
-- What Bob did and Alice had heard stays (`removal_keeps`). What he says he did before does not count (`late_act`).
#guard erases (tell typedThen) [alice, bob] (nth typedThen 0) != 1
#guard trusts (tell typedThen) [alice, bob] (nth typedThen 2) == 1
#guard stays (tell typedThen) [alice, bob] (nth typedThen 0) == 1 && stays (tell typedThen) [alice, bob] (nth typedThen 2) == 2
end Ecrdt.Equal.Runs
