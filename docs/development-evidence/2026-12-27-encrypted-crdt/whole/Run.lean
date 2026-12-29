import Counts
import Ranks
import Settle
/-! **A judge that can be run.** It gives every record of a history its verdict, with the reason, and it always comes to an end: whatever people have signed, also with two records of one
    name, and with records that name each other in a circle.

    It goes by a `Desk`: what `Stage` says of a part, as lists. Whatever is meant by itself again and again (what counts, what is out, who had seen what) is found in rounds
    (`found`): a round takes in what follows from the rounds before it, and when a round finds nothing new it is over. That is all there is to circles. What waits only for itself is never
    found. Nothing here is a definition of anything: `RunRight` shows that each answer is what `Counts` says.

    It is written to be read and to be right, and not to be quick. -/
namespace Ecrdt.One

/-- Whatever of `l` follows from what was found before, round by round, until a round finds nothing new. There are never more rounds than things. -/
def more_ {A : Type} (step : List A → A → Bool) (l : List A) : Nat → List A → List A
  | 0, g => g
  | k + 1, g => let more := l.filter (step g); if more.length = g.length then g else more_ step l k more
def found {A : Type} (step : List A → A → Bool) (l : List A) : List A := more_ step l l.length []
/-- Whatever in `l` can be reached from `x`, in one step or more. -/
def reached {A : Type} (to_ : A → A → Bool) (l : List A) (x : A) : List A := found (fun g y => to_ x y || g.any (to_ · y)) l
/-- For each of these the answers to one question, worked out once. -/
abbrev Look_ (A : Type) := List (A × List A)
def looks {A : Type} (l : List A) (f : A → List A) : Look_ A := l.map fun x => (x, f x)
def Look_.has {A : Type} [BEq A] (t : Look_ A) (x y : A) : Bool := t.any fun e => e.1 == x && e.2.contains y
/-- The greatest sum of amounts, one for each name. -/
def total (l : List (Name × Nat)) : Nat := ((l.map (·.1)).eraseDups.map fun n => ((l.filter (·.1 == n)).map (·.2)).foldl max 0).sum

/-- **One part, as far as it matters for what counts**, written down. The same as `Stage`. -/
structure Desk where
  /-- Each once. -/
  there : List Record
  says : List Record
  may : Record → Right → Bool
  out : Record → Right → Bool
  once : Record → Bool
  most : Who → Nat
  clouded : Record → Bool
  /-- Of a word: there is no history at all in which it counts. -/
  never : Record → Bool

def rights : List Right := [.read, .recall, .add, .change, .erase, .manage, .admit, .settle, .close, .decide, .time]
def grounds : List Ground := [.untrue, .right, .late, .bound, .closed, .claim]
def Record.word (r : Record) : Bool := match r.body with | .says _ => true | .does _ => false
def Scope.broad (s : Scope) : Bool := !(s.within.isEmpty && s.between.isEmpty && s.alike.isEmpty)
/-- It made this thing, or brought it. -/
def Record.makes (x : Record) (i : Id) : Bool := x.effects.zipIdx.any fun e => i == ⟨x.name, e.2⟩ || match e.1.does with | .bring b _ => i == b.id && b.fits | _ => false
/-- And by whom it was made then. -/
def Record.maker (x : Record) (i : Id) : List Who := x.effects.zipIdx.filterMap fun e => match e.1.does with
  | .make .. => if i = ⟨x.name, e.2⟩ then some x.who else none
  | .bring b _ => if i = b.id ∧ b.fits = true then some b.maker else none
  | _ => none
/-- Seen from the record alone. -/
def Record.proper (r : Record) : Bool := r.doc == home && !r.word && r.effects.all (fun e => match e.does with | .bring b _ => b.fits | _ => true) &&
  (!r.effects.any (fun e => (match e.does with | .hide _ => true | _ => false) || e.does.erases) || r.needs.isEmpty && r.only.isEmpty && !r.whole)

/-- One of these words settles that name. -/
def settledIn (words : List Record) (n : Name) : Bool := words.any fun s => match s.body with | .says (.settle _ l) => l.contains n | _ => false

namespace Desk
variable (D : Desk)

/-! ## Rights -/

def knows (i : Id) : Bool := D.there.any (·.makes i)
def other (r : Record) (i : Id) : Bool := D.there.any fun x => (x.maker i).any (· != r.who) || x.name == i.act && x.who != r.who
def writesOver (r : Record) (e : Effect) : Bool := match e.does.spot with
  | some ⟨b, .under _⟩ => b.any (D.other r) || e.saw.any (D.other r)
  | _ => false
def takes (r : Record) : Right → Bool
  | .add => true
  | .change => r.effects.any fun e => !e.does.erases && (e.does.covers.any (D.other r) || (match e.does with | .hide s => s.broad | _ => false) || D.writesOver r e)
  | .erase => r.effects.any fun e => e.does.erases && (e.does.covers.any (D.other r) || match e.does with | .erase s => s.broad | _ => false)
  | .recall => r.effects.any fun e => match e.does with | .lift c _ => D.there.any fun x => x.name == c.act && x.who != r.who | _ => false
  | _ => false

/-! ## Settled, and late -/

/-- Somebody who may settle lists this name. -/
def settles (n : Name) : Bool := settledIn D.says n
def listed (r : Record) : Bool := D.settles r.name
def pointed (q : Name) : Bool := D.says.any fun m => m.name == q && match m.body with | .says (.point _) => true | _ => false
def behind (r : Record) : Bool := D.says.any fun s => match s.body with | .says (.settle (some q) _) => !r.heard.contains q && D.pointed q | _ => false
/-- The terms are settled, and either it lies in its maker's own share, or as many awards are settled as it takes. -/
def secured (r : Record) (c : Claim) : Bool := D.there.any fun t => D.listed t && t.name == c.terms && match t.body with
  | .says (.terms _ ds need _ sh) => sh.any (fun s => s.1 == r.who && decide (c.much ≤ s.2)) || decide (0 < need) &&
      decide (need ≤ (ds.eraseDups.filter fun d => D.there.any fun s => D.listed s && s.who == d && s.body == .says (.award c.terms r.name c.much)).length)
  | _ => false
def firmBy (g : List Record) (r : Record) : Bool := r.proper && D.listed r && r.under.all D.settles && r.claims.all (D.secured r) && r.needs.all fun n => g.any (·.name == n)
def firm (r : Record) : Bool := D.firmBy (found D.firmBy D.there) r

/-! ## Bounds -/

def ahead (r x : Record) : Bool := !x.word && x.who == r.who && D.once x && (decide (x.count < r.count) || x.count == r.count && decide (x.name < r.name))
def over (r : Record) : Bool := decide (D.most r.who ≤ r.count) || decide (D.most r.who ≤ (D.there.filter (D.ahead r)).length)

/-! ## Closings -/

def closes (e : Effect) (c : Record) : Bool := match c.body with
  | .says (.close b hs _) => !D.says.any (·.body == .says (.reopen c.name)) && b.all fun x => e.does.ids.any fun i => i == x || hs.contains i
  | _ => false
/-- The closings that decide about this: whoever made one knew of no other one about it. -/
def shuts (e : Effect) : List Record := let l := D.says.filter (D.closes e); l.filter fun c => l.all fun d => !c.heard.contains d.name
def preferred (c : Record) : Bool := D.says.any (·.body == .says (.prefer c.name))
def lists (c : Record) (n : Name) : Bool := match c.body with | .says (.close _ _ l) => l.contains n | _ => false
def shutOff (r : Record) (e : Effect) : Bool := !e.does.erases && !D.listed r && !D.says.any (·.body == .says (.final r.name)) &&
  let l := D.shuts e; !l.isEmpty && !l.any fun c => lists c r.name && (D.preferred c || l.all fun d => !D.preferred d)

/-! ## Things that only one can have, and amounts that run out -/

def holds (s : Record) (g : Id) : Bool := D.says.all fun t => match t.body with | .says (.terms g' _ _ _ _) => t.part == everywhere || g' != g || t.name == s.name || D.preferred s && !D.preferred t | _ => true
/-- What the terms of this name say, if they hold: who decides, how many of them it takes, what is left once everybody has taken their share, and the shares. -/
def terms (n : Name) : List (List Who × Nat × Nat × List (Who × Nat)) := D.says.filterMap fun s => match s.body with
  | .says (.terms g ds need most sh) => if s.part ≠ everywhere ∧ s.name = n ∧ D.holds s g = true ∧ (sh.map (·.1)).Nodup ∧ (sh.map (·.2)).sum ≤ most then some (ds, need, most - (sh.map (·.2)).sum, sh) else none
  | _ => none
/-- What this decider gave away under these terms. -/
def awards (n : Name) (d : Who) : List (Name × Nat) := D.says.filterMap fun s => match s.body with | .says (.award m c much) => if m = n ∧ s.who = d then some (c, much) else none | _ => none
def quorum (n : Name) (says : Who → Bool) : Bool := (D.terms n).any fun t => decide (0 < t.2.1) &&
  decide (t.2.1 ≤ (t.1.eraseDups.filter fun d => decide (total (D.awards n d) ≤ t.2.2.1) && says d).length)
def won (n : Name) (x : Name × Nat) : Bool := D.quorum n fun d => (D.awards n d).contains x
/-- All that was won under these terms. -/
def wins (n : Name) : List (Name × Nat) := (D.says.filterMap fun s => match s.body with | .says (.award m c much) => if m = n then some (c, much) else none | _ => none).filter (D.won n)
/-- What the terms of this name are about, by the words that are here, also if they are not in force. -/
def regarding (n : Name) : List Id := (D.there ++ D.says).filterMap fun t => match t.body with | .says (.terms g _ _ _ _) => if t.name = n then some g else none | _ => none
/-- `x` uses up its author's share before `r` does. What is settled goes first. -/
def sooner (r x : Record) : Bool := !x.word && x.who == r.who && (D.listed x && !D.listed r ||
  (D.listed x || !D.listed r && D.once x) && (decide (x.count < r.count) || x.count == r.count && decide (x.name < r.name)))
/-- How much this person had asked for under these terms before. -/
def asked (r : Record) (n : Name) : Nat := (D.there.filterMap fun x => match x.claims with | some c => if D.sooner r x = true ∧ c.terms = n then some c.much else none | none => none).sum
def shared (r : Record) (c : Claim) : Bool := (D.terms c.terms).any fun t => t.2.2.2.any fun s => s.1 == r.who && decide (D.asked r c.terms + c.much ≤ s.2)
/-- What is gone for good of the thing that these terms are about, and to which claim. -/
def spent (n : Name) : List (Name × Nat) := D.there.filterMap fun z => match z.claims with
  | some c => if z.word = false ∧ D.listed z = true ∧ ((D.regarding c.terms).any (D.regarding n).contains) = true ∧ D.shared z c = false then some (z.name, c.much) else none
  | none => none
def lost (r : Record) (c : Claim) : Bool := (D.terms c.terms).any (fun t =>
    !D.shared r c && decide (t.2.2.1 < c.much + total ((D.wins c.terms ++ D.spent c.terms).filter (·.1 != r.name))) || decide (t.2.2.1 < total ((D.spent c.terms).filter (·.1 != r.name)))) ||
  D.quorum c.terms fun d => D.says.any fun s => s.who == d && s.body == .says (.lapse r.name)

/-! ## False claims -/

def levelledBy (g : List Record) (r : Record) : Bool := D.listed r || match r.above with | none => r.line == 0 | some n => g.any fun y => y.name == n && r.line == y.line + 1
def raisedBy (g : List Record) (r : Record) : Bool := match r.above with
  | none => r.line != 0
  | some n => D.there.any (fun y => y.name == n && r.line != y.line + 1) || g.any fun y => y.name == n && !D.listed y
def untrue (raised : List Record) (r : Record) : Bool :=
  r.follows.any (fun i => D.there.any fun x => x.name == i.act && decide (r.line ≤ x.line)) || D.raisedBy raised r ||
  r.ids.any (fun i => D.there.any fun x => x.name == i.act && x.effects[i.nth]?.isNone) ||
  r.effects.any (fun f => match f.does with
    | .lift c _ => D.there.any fun x => x.name == c.act && match x.effects[c.nth]? with | some e => (match e.does with | .hide _ => false | _ => true) | none => false
    | _ => false) ||
  r.undoes && r.covers.any (D.other r)

/-! ## The one list -/

def against (raised : List Record) (r : Record) : Ground → Bool
  | .untrue => D.untrue raised r
  | .right => rights.any fun x => D.takes r x && D.out r x
  | .late => D.behind r
  | .bound => D.over r
  | .closed => !r.effects.isEmpty && r.effects.all (D.shutOff r) || r.whole && r.effects.any (D.shutOff r)
  | .claim => r.claims.any (D.lost r)
/-- The first ground that there is. What is settled has none. -/
def ground (raised : List Record) (r : Record) : Option Ground := if D.listed r then none else grounds.find? (D.against raised r)
def allowed (r : Record) : Bool := rights.all fun x => !D.takes r x || D.may r x
def awarded (r : Record) : Bool := r.claims.all fun c => D.won c.terms (r.name, c.much) || D.shared r c

/-- The names of what it takes its number from, one after another. -/
def climbs (r : Record) : List Record := r :: found (fun g y => r.above == some y.name || g.any (·.above == some y.name)) D.there
/-- It names something that it needs, or that it was put into or changes, or takes its number by way of it, and there is nothing of that name here. -/
def absent (r : Record) : Bool := (r.needs ++ (r.ids.filter fun i => !D.knows i).map (·.act) ++ (D.climbs r).filterMap (·.above)).any fun n => !D.there.any (·.name == n)
/-- A word, and its maker is known not to have the right to say it. -/
def denied (r : Record) : Bool := match r.body with | .says w => w.takes.any (D.out r) | _ => false
/-- What was found in rounds, each one from those before it. -/
structure Notes where
  levelled : List Record
  raised : List Record
  good : List Record
  bad : List Record
def goodBy (levelled raised g : List Record) (r : Record) : Bool := r.proper && (D.listed r || (D.ground raised r).isNone && D.allowed r && D.awarded r && !D.clouded r && r.ids.all D.knows &&
  D.levelledBy levelled r && r.needs.all fun n => g.any (·.name == n))
/-- It needs something that is refused, and no other record of that name counts. -/
def restsOnBad (good g : List Record) (r : Record) : Bool := r.needs.any fun n => g.any (·.name == n) && !good.any (·.name == n)
def badBy (raised good g : List Record) (r : Record) : Bool := !r.proper || !D.listed r && ((D.ground raised r).isSome || restsOnBad good g r)
def notes : Notes :=
  let levelled := found D.levelledBy D.there; let raised := found D.raisedBy D.there
  let good := found (D.goodBy levelled raised) D.there
  { levelled, raised, good, bad := found (D.badBy raised good) D.there }

/-! ## Conditions -/

/-- Those who had seen it, directly or by way of others. -/
def knewOf (e : Record) : List Record := found (fun g x => x.seen.contains e.name || g.any fun y => x.seen.contains y.name) D.there
/-- This was once put under this key of this box: when it was made, or brought here, or moved. -/
def stoodIn (i b : Id) (k : Lock) : Bool := D.there.any fun y => y.effects.zipIdx.any fun e =>
  (i == ⟨y.name, e.2⟩ || match e.1.does with | .bring p _ => i == p.id | .put j _ => i == j | _ => false) && match e.1.does.spot with | some s => s.box == some b && s.slot == .under k | none => false
/-- It does something to what the other one has a condition on: to that thing, to that field of it, or to what its author had seen there. To bring back something that stood in the field is one way. -/
def touches (x e : Record) : Bool := e.only.any (fun c => match c.2 with
    | none => x.ids.contains c.1
    | some k => x.effects.any fun f => (match f.does.spot with | some s => s.box == some c.1 && s.slot == .under k | none => false) || match f.does with | .lift _ i => D.stoodIn i c.1 k | _ => false) ||
  !e.only.isEmpty && e.knew.any x.covers.contains
def stops (x e : Record) : Bool := !D.listed e && D.touches x e && x.name != e.name && !(D.knewOf x).contains e && !(D.knewOf e).contains x
def rests (e n : Record) : Bool := !D.listed e && e.needs.contains n.name

end Desk

namespace Desk
variable (D : Desk)
/-- Everything that nothing else speaks against. -/
def fit (N : Notes) : List Record := D.there.filter N.good.contains
/-- Which of them stop each other, need each other and lead to each other, and those that stand. -/
structure Ties where
  stops : Look_ Record
  leads : Look_ Record
  fit : List Record
  stand : List Record
def ties (N : Notes) : Ties :=
  let l := D.fit N
  let stops := looks l fun x => l.filter (D.stops x)
  let rests := looks l fun x => l.filter (D.rests x)
  let leads := looks l (reached (fun x y => stops.has x y || rests.has y x) l)
  let needs := looks l (reached rests.has l)
  { stops, leads, fit := l, stand := settle Record.name leads.has needs.has stops.has l.length l [] }
/-- Something that stands stops it. Or something in its circle does, and somebody else in that circle stands. -/
def Ties.halted (T : Ties) (r : Record) : Bool := T.stand.any (T.stops.has · r) || T.fit.any (fun y => T.stops.has y r && T.leads.has r y) && T.stand.any fun x => T.leads.has x r && T.leads.has r x

/-- The verdict. If several reasons are true, the first one is given: the form, a ground, what it needs. And if nobody can say yet: something here that this release cannot read, a permission, an award,
    something that is not here, or something here that waits itself. -/
def judge (N : Notes) (T : Ties) (r : Record) : Verdict :=
  if r.word then (if D.says.contains r then .accepted else if D.denied r then .refused (.ground .right) else if D.never r then .refused (.ground .untrue) else .waiting .noPermissionYet)
  else if !r.proper then .refused .form
  else match D.ground N.raised r with
  | some g => .refused (.ground g)
  | none =>
    if !D.listed r && restsOnBad N.good N.bad r then .refused .rests
    else if D.goodBy N.levelled N.raised N.good r then
      -- Somebody may ask about something that has not come.
      if !D.there.contains r then .waiting .missing else if T.stand.contains r then .accepted else .refused (if T.halted r then .condition else .rests)
    else if D.clouded r then .waiting .newer else if !D.allowed r then .waiting .noPermissionYet else if !D.awarded r then .waiting .notAwarded else if D.absent r then .waiting .missing else .waiting .rests
end Desk

/-- A desk with all that was worked out on it. -/
structure Judge where
  desk : Desk
  notes : Desk.Notes
  ties : Desk.Ties
def Desk.sit (D : Desk) : Judge := let N := D.notes; ⟨D, N, D.ties N⟩
def Judge.verdict (J : Judge) (r : Record) : Verdict := J.desk.judge J.notes J.ties r

/-! ## The managers of today

    What a desk needs to know about rights, for managers in ranks (`Ranks`). `l` are the records of one part. Everything goes by two lists: the words about rights that count, and those that could
    once be said. -/
namespace Ranks
variable (g : Grouping)

def fair (r : Record) : Bool := !(r.under ++ r.heard).contains r.name && (r.who != 0 || height r == 0) && (!gives r || decide (height r < seat r))
def about (r : Record) (w : Who) (k : Right) : Bool := target g r == some (w, k) && fair r
/-- It can be a word about somebody's right. -/
def can (r : Record) : Bool := (target g r).isSome && fair r
def citedBy (r : Record) (n : Option Record) : Bool := n.all (·.under.contains r.name)
def covers (r : Record) (n : Option Record) : Bool := n.all fun c => c.under.contains r.name || (known r).contains c.name
def lifts (r d : Record) : Bool := r.heard.contains d.name && decide (height r ≤ height d) && (r.who == d.who || decide (height r < height d))
def goesOn (r b : Record) : Bool := r.heard.contains b.name && target g b == target g r && fair b && gives b && decide (seat b ≤ seat r) && (!past r || past b)
def reaches (d r b : Record) : Bool := decide (height d < seat r) && !(r.heard.contains d.name && (lifts r d || lifts b d))
def within (r a : Record) : Bool := decide (seat a ≤ height r) && (!past r || past a)
/-- The endings of this right that no other one took the place of. `ok` are the words that count. -/
def endings (ok : List Record) (w : Who) (k : Right) : List Record := let l := ok.filter fun d => about g d w k && !gives d; l.filter fun d => l.all fun c => !lifts c d
def stands (ok : List Record) (w : Who) (k : Right) (n : Option Record) (r : Record) : Bool := about g r w k && gives r && covers r n &&
  (r :: if citedBy r n then ok.filter (goesOn g r) else []).any fun b => (endings g ok w k).all fun d => !reaches d r b || n.any fun c => (known d).contains c.name
/-- From the top down, one height after another. Whether a word counts depends only on words from higher up. There are never more heights than words, however low somebody says that they stand. -/
def counting : Nat → List Record → List Record → List Record
  | 0, _, ok => ok
  | m + 1, l, ok =>
    let top := (l.map height).foldl min ((l.head?.map height).getD 0)
    counting m (l.filter (height · != top)) (ok ++ l.filter fun r => height r == top && (r.who == 0 || ok.any fun a => stands g ok r.who .manage (some r) a && within r a))
/-- What everything about rights in one part goes by. -/
structure Force where
  counts : List Record
  backed : List Record
def force (l : List Record) : Force :=
  let l := l.filter (can g)
  { counts := counting g l.length l []
    backed := found (fun b r => r.who == 0 || b.any fun a => about g a r.who .manage && gives a && citedBy a (some r) && within r a) l }
variable (F : Force)
def has (w : Who) (n : Option Record) (x : Right) : Bool := w == 0 || match g.of x with | none => false | some k => F.counts.any fun r => stands g F.counts w k n r && (x != .recall || past r)
def granted (w : Who) (k : Right) (n : Option Record) : Bool := w == 0 || F.counts.any fun r => about g r w k && gives r && covers r n
def fallen (w : Who) (k : Right) (n : Option Record) : Bool := F.backed.any fun r => !F.counts.contains r && about g r w k && gives r && citedBy r n
def barred (w : Who) (k : Right) (n : Option Record) : Bool :=
  (endings g F.counts w k).any (fun d => n.all fun c => !(known d).contains c.name) &&
    (granted g F w k n || n.all fun c => c.under.all fun m => F.backed.any fun r => r.name == m && (target g r).any (·.1 == w)) || fallen g F w k n
def shut (w : Who) (n : Option Record) (x : Right) : Bool := (match g.of x with | none => true | some k => barred g F w k n) && !has g F w n x
def says (s : Record) : Bool := match s.body with
  | .says v => if aboutRight s then F.counts.contains s else v.takes.all fun x => has g F s.who (some s) x
  | .does _ => false
def once (r : Record) : Bool := r.who == 0 || match g.of .add with | none => false | some k => F.backed.any fun q => about g q r.who k && gives q && r.under.contains q.name
/-- It says something that is never so (`Hopeless`), or it was made for another document. -/
def hopeless (s : Record) : Bool := s.doc != home || if aboutRight s then !can g s || s.who != 0 && height s == 0 else match s.body with | .says v => v.takes.any fun x => (g.of x).isNone && s.who != 0 | .does _ => false
end Ranks

/-- The records of this document that are here, each once. -/
def allRecords (h : List Fact) : List Record := (h.filterMap fun f => match f with | .record r => if r.doc = home then some r else none | _ => none).eraseDups
/-- The desk for one part. What is said about every part belongs on it as well. -/
def deskOf (g : Grouping) (h : List Fact) (p : Part) : Desk :=
  let here := (allRecords h).filter (·.part == p); let above := (allRecords h).filter (·.part == everywhere)
  let F := Ranks.force g here; let E := Ranks.force g above
  { there := here
    says := here.filter (Ranks.says g F) ++ above.filter (Ranks.says g E)
    may := fun r x => r.part == p && Ranks.has g F r.who (some r) x
    out := fun r x => r.part == p && Ranks.shut g F r.who (some r) x
    once := fun r => r.part == p && (Ranks.once g F r || Ranks.has g F r.who (some r) .add)
    most := fun _ => 100000
    clouded := fun r => h.any fun f => match f with
      | .newer q x l => q.doc == home && l.contains r.name && (x.reaches || q.who == r.who) && (q.part == p && Ranks.has g F q.who (some q) x || q.part == everywhere && Ranks.has g E q.who (some q) x)
      | _ => false
    never := Ranks.hopeless g }
/-- **The verdict about one record, for this history.** -/
def verdictOf (g : Grouping) (h : List Fact) (r : Record) : Verdict := (deskOf g h r.part).sit.verdict r
/-- Nothing that can still come changes that it counts. A word is for good if whoever stands first said it, or if it takes no right (`Ranks.for_good`). -/
def finalOf (g : Grouping) (h : List Fact) (r : Record) : Bool := let D := deskOf g h r.part
  if r.word then D.says.contains r && (r.who == 0 || match r.body with | .says v => v.takes.isNone | .does _ => false) else D.firm r

/-! ## From what came to a verdict

    A device holds messages. Which of them open is found in rounds as well, because news or a secret in one can open another. -/

/-- All the words in force, whatever part they are about. -/
def wordsOf (g : Grouping) (h : List Fact) : List Record := let l := allRecords h; l.filter fun s => Ranks.says g (Ranks.force g (l.filter (·.part == s.part))) s
/-- The message opens for whoever has these keys and holds this (`Opens`). -/
def opensOf (g : Grouping) (keys : List Key) (h : List Fact) (m : Message) : Bool :=
  let w := wordsOf g h
  m.to.any (fun k => keys.contains k || h.contains (.secret k)) && m.names.all fun n => (allRecords h).any (·.name == n) || m.facts.any (fun f => match f with | .record r => r.doc == home && r.name == n | _ => false) ||
    w.any (·.body == .says (.letGo n)) || settledIn w n && m.facts.all fun f => match f with | .record r => settledIn w r.name | _ => true
/-- **What a device may go by after these events**: all that is in messages that open in the end. -/
def heldOf (g : Grouping) (me : Owner) (l : List Event) : List Fact :=
  let keys := me.key :: typedKeys l
  let open_ := found (fun o m => opensOf g keys (o.flatMap (·.facts)) m) (mail l)
  ((mail l).filter open_.contains).flatMap (·.facts)
end Ecrdt.One
