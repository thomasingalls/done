import Model
import Std.Data.HashMap
import Std.Data.HashSet
import Std.Data.TreeSet
/-! The answers of the model from tables, so that nothing is worked out twice.
    The model goes through all the evidence for every answer, and judges an act by judging all that it rests on, again each time. Here each act is
    judged once, and the verdict is written down beside it. An act that is well made refers only to smaller names. So whoever goes through the acts in
    order of name finds every verdict that the next one takes already written down.
    This file holds the tables, how a verdict is worked out from them, the loop that does it, and every question. `TableRight` proves that the answers are
    those of the model. `Quick` keeps the tables up to date while things arrive.

    Nothing is assumed about names. If two acts come under one name, both are kept in a list under that name, and the answers are still those of the
    model. As long as nobody can make two, each of those lists holds one act, and no time is lost on them.
    `HashMap` and `HashSet` find a thing in about the same time however many there are. `TreeSet` keeps names in order. -/
namespace Ecrdt
deriving instance Hashable for Kind, Edit, Rule, Fact
namespace Quick
open Model (on wellMade lockOf)

/-- A set of names, in order. -/
abbrev Names := Std.TreeSet Name
/-- Under each key a list. -/
abbrev Many (κ α : Type) [BEq κ] [Hashable κ] := Std.HashMap κ (List α)
section
variable {κ α : Type} [BEq κ] [Hashable κ]
def Many.at (m : Many κ α) (k : κ) : List α := m.getD k []
def Many.add (m : Many κ α) (x : α) (k : κ) : Many κ α := m.insert k (x :: m.at k)
def Many.addAll (m : Many κ α) (x : α) (ks : List κ) : Many κ α := ks.foldl (fun m k => m.add x k) m
/-- Changes what stands under one key, or `d` if nothing does. It is taken out for that, so that a set can be changed in place and is not copied. -/
@[inline] def inPlace [LawfulBEq κ] (m : Std.HashMap κ α) (d : α) (k : κ) (f : α → α) : Std.HashMap κ α := m.alter k fun q => some (f (q.getD d))
end
def addNames (s : Names) (l : List Name) : Names := l.foldl (fun s n => s.insert n) s
/-- These names in order, each once. The same as `inOrder` in the model, without counting up to the highest. -/
def sorted (l : List Name) : List Name := (addNames ∅ l).toList

/-! ## One right of one person in one part -/

/-- A rule whose two lists are ready to be looked up in. -/
structure Held where
  rule : Rule
  known : Std.HashSet Name
  heard : Std.HashSet Name
def hold (r : Rule) : Held := ⟨r, .ofList r.known, .ofList r.heard⟩
/-- The permissions, the refusals, and those refusals that hold: no other refusal took their place. -/
structure Right where
  yes : List Held := []
  no : List Held := []
  ends : List Held := []
def Right.of (yes no : List Held) : Right := ⟨yes, no, no.filter fun d => no.all fun c => !c.heard.contains d.rule.name⟩
/-- One rule more. A refusal takes the place of those that its maker had heard of, and holds unless one that is here already takes its place. -/
def Right.add (a : Right) (r : Held) : Right :=
  if r.rule.allow then { a with yes := r :: a.yes } else
    let left := a.ends.filter fun d => !r.heard.contains d.rule.name
    { a with no := r :: a.no, ends := if a.no.any (·.heard.contains r.rule.name) then left else r :: left }

def Held.covers (r : Held) (n : Cited) : Bool := n.all fun c => c.permits.contains r.rule.name || r.known.contains c.act
/-- Whoever gave this permission had heard of every refusal that holds, except of those that honour this act anyway. -/
def Right.lasts (a : Right) (n : Cited) (r : Held) : Bool := a.ends.all fun d => r.heard.contains d.rule.name || n.any fun c => d.known.contains c.act
def Right.granted (a : Right) (n : Cited) : Bool := a.yes.any (·.covers n)
def Right.stands (a : Right) (n : Cited) : Bool := a.yes.any fun r => r.covers n && a.lasts n r
def Right.recalls (a : Right) (n : Cited) : Bool := a.yes.any fun r => r.rule.past && r.covers n && a.lasts n r
/-- One gives a right and the other ends it, both by one person, and neither maker had heard of the other. -/
def Held.clash (r d : Held) : Bool :=
  d.rule.by_ == r.rule.by_ && d.rule.who == r.rule.who && d.rule.part == r.rule.part && d.rule.kind == r.rule.kind && d.rule.allow != r.rule.allow &&
    !d.heard.contains r.rule.name && !r.heard.contains d.rule.name
/-- A refusal that holds does not honour this act. -/
def Right.ended (a : Right) (n : Cited) : Bool := a.ends.any fun d => n.all fun c => !d.known.contains c.act

/-! ## Judging one act -/

/-- All that judging an act asks of the evidence. -/
structure View where
  /-- Is there an act of this name that is like this? -/
  act : Name → (Edit → Bool) → Bool
  /-- What the founder's rules say about this right. -/
  right : Who → Part → Kind → Right
  /-- Is there a rule of this name by the founder about this person and this part? -/
  arrived : Who → Part → Name → Bool
namespace View
variable (v : View)
def granted (w : Who) (p : Part) (k : Kind) (n : Cited) : Bool := w == founder || (v.right w p k).granted n
def stands (w : Who) (p : Part) (k : Kind) (n : Cited) : Bool := w == founder || (v.right w p k).stands n
def recalls (w : Who) (p : Part) (n : Cited) : Bool := w == founder || (v.right w p .read).recalls n
def barred (w : Who) (p : Part) (k : Kind) (n : Cited) : Bool :=
  (v.right w p k).ended n && (v.granted w p k n || n.all fun c => c.permits.all (v.arrived w p))
def out (e : Edit) : Kind → Bool
  | .write => v.barred e.author e.part .write e.cited && !v.stands e.author e.part .write e.cited
  | .read => v.barred e.author e.part .read e.cited && !v.recalls e.author e.part e.cited
def known (n : Name) : Bool := v.act n fun _ => true
def crosses (e : Edit) : Bool :=
  e.covers.any (fun n => v.act n (·.part != e.part)) || e.undoes.any fun n => v.act n (·.author != e.author)
def peeks (e : Edit) : Bool := e.lifts.any (fun n => v.act n (·.author != e.author)) && !v.recalls e.author e.part e.cited
end View

/-- The verdict on one act. `ok n` says whether an act named `n` counts, and `bad n` whether one is refused. Only what the act needs is asked, so only
    names smaller than its own. The grounds, and their order, are those of the model. -/
def next (v : View) (ok bad : Name → Bool) (e : Edit) : Verdict :=
  if e.doc != home then .refused .elsewhere
  else if !wellMade e then .refused .malformed
  else if v.crosses e then .refused .falseClaim
  else if v.out e .write then .refused .notAllowed
  else if e.needs.any fun n => bad n && !ok n then .refused .restsOnRefused
  else if !v.granted e.author e.part .write e.cited || v.peeks e then .waiting .noPermissionYet
  else if e.covers.all v.known && e.needs.all ok then .accepted
  else .waiting .missing

/-! ## The tables -/

/-- All that a device holds. The first two are the evidence itself. Everything else can be worked out from it, and is there so that it need not be. -/
structure Tables where
  /-- Every fact once, in the order in which they came. -/
  log : Array Fact := #[]
  here : Std.HashSet Fact := {}
  /-- Every act for this document under its name, with its verdict beside it. -/
  acts : Many Name (Edit × Verdict) := {}
  /-- The acts by what they name. The first says who needs an act of this name, the second who covers it, and so on. -/
  needers : Many Name Edit := {}
  coverers : Many Name Edit := {}
  hiders : Many Name Edit := {}
  erasers : Many Name Edit := {}
  /-- By the deletion that they reverse and the item that this brings back. -/
  reversers : Many (Name × Name) Edit := {}
  /-- By that item alone. -/
  returners : Many Name Edit := {}
  /-- By the permissions that they cite. -/
  citers : Many Name Edit := {}
  /-- By author and part. -/
  theirs : Many (Who × Part) Edit := {}
  /-- The acts that mention something, or had heard of a rule, that was not here when they came, by what was lacking. It may have come since. -/
  lacking : Many Name Edit := {}
  /-- The well-made acts that erase something. -/
  erasures : List Edit := []
  /-- The deletions, by author and part. And those that rest on something, which nobody writes who uses this library. -/
  cutters : Many (Who × Part) Edit := {}
  leaning : List Edit := []
  /-- The names of the acts that count, for each part. -/
  counting : Std.HashMap Part Names := {}
  /-- No act here has a higher name. -/
  top : Name := 0
  /-- Two acts here came under one name. As long as nobody can make two, it never says so. -/
  twice : Bool := false
  /-- The names under which an act or a verdict was written down anew since the last arrival began, and whether an act there had counted until then. -/
  fresh : List (Name × Bool) := []
  /-- The founder's rules by name. One that says it had heard of a rule with a name as large as its own is no rule, and is not here. -/
  rules : Many Name Rule := {}
  /-- The same rules, by the right that they are about. -/
  rights : Std.HashMap (Who × Part × Kind) Right := {}
  /-- Everybody who was ever refused the right to change this part, by part. -/
  refused : Many Part Who := {}
  /-- The names of the founder's rules about each part. -/
  news : Std.HashMap Part Names := {}
  /-- As with acts, the rules that had heard of one which was not here when they came. -/
  lackingRule : Many Name Rule := {}
  /-- Everybody's rules, by who made them, about whom, and for which part. And who has contradicted themselves. -/
  said : Many (Who × Who × Part) Held := {}
  clashing : Std.HashSet Who := {}
  /-- The contents by item and by the lock that they fit, so that nobody ever looks at those that fit no act. And the records that cannot be read here, by
      part. -/
  contents : Many (Name × Int) (Content × Int) := {}
  strange : Many Part Edit := {}

namespace Tables
variable (t : Tables)
def act (n : Name) (p : Edit → Bool) : Bool := (t.acts.at n).any fun q => p q.1
def right (w : Who) (p : Part) (k : Kind) : Right := t.rights.getD (w, p, k) {}
def heard (p : Part) (n : Name) : Bool := (t.rules.at n).any (·.part == p)
def arrived (w : Who) (p : Part) (n : Name) : Bool := (t.rules.at n).any fun r => r.part == p && r.who == w
def view : View := ⟨t.act, t.right, t.arrived⟩
def ok (n : Name) : Bool := (t.acts.at n).any (·.2 == .accepted)
def bad (n : Name) : Bool := (t.acts.at n).any (·.2.isRefused)
/-- The verdict that stands beside an act that is here. Nearly always the act is alone under its name, and need not be compared. -/
def judged (x : Edit) : Verdict := match t.acts.at x.name with
  | [(_, v)] => v
  | l => ((l.find? (·.1 == x)).map (·.2)).getD (.waiting .missing)
def counts (x : Edit) : Bool := t.judged x == .accepted

/-! ## Writing down what arrives. No verdict is worked out here

    What is asked of the old tables comes first in each of these. After that nobody needs them any more, and Lean changes them in place instead of copying
    them. In another language that goes without saying. -/

def fileAct (x : Edit) : Tables :=
  let lacks := (x.after.toList ++ x.names).filter (fun n => !t.act n fun _ => true) ++ x.heard.filter fun n => !t.heard x.part n
  let twice := t.twice || !(t.acts.at x.name).isEmpty
  { t with
    acts := t.acts.add (x, .waiting .missing) x.name
    needers := t.needers.addAll x x.needs
    coverers := t.coverers.addAll x x.covers
    hiders := t.hiders.addAll x x.hides
    erasers := t.erasers.addAll x x.erases
    reversers := t.reversers.addAll x x.reverses
    returners := t.returners.addAll x x.returns
    citers := t.citers.addAll x x.permits
    theirs := t.theirs.add x (x.author, x.part)
    lacking := t.lacking.addAll x lacks
    erasures := if x.erases.isEmpty || !wellMade x then t.erasures else x :: t.erasures
    cutters := if x.hides.isEmpty then t.cutters else t.cutters.add x (x.author, x.part)
    leaning := if x.hides.isEmpty || x.needs.isEmpty then t.leaning else x :: t.leaning
    top := max t.top x.name
    twice
    fresh := (x.name, false) :: t.fresh }
def fileSaid (r : Held) : Tables :=
  let { by_, who, part, .. } := r.rule
  let clashes := (t.said.at (by_, who, part)).any r.clash
  { t with said := t.said.add r (by_, who, part), clashing := if clashes then t.clashing.insert by_ else t.clashing }
def fileRule (q : Held) : Tables :=
  let r := q.rule
  let lacks := r.heard.filter fun n => !t.heard r.part n
  let first := !r.allow && r.kind == .write && (t.right r.who r.part .write).no.isEmpty
  { t with
    rules := t.rules.add r r.name
    rights := t.rights.insert (r.who, r.part, r.kind) ((t.right r.who r.part r.kind).add q)
    refused := if first then t.refused.add r.who r.part else t.refused
    news := t.news.insert r.part ((t.news.getD r.part ∅).insert r.name)
    lackingRule := t.lackingRule.addAll r lacks }
/-- What was made for another document goes into no table but the first two, and `Quick` does not even let it in. -/
def fileFact (t : Tables) : Fact → Tables
  | .said x => if x.doc == home then t.fileAct x else t
  | .rule r => if r.doc != home then t else
    let q := hold r
    if on r r.part then (t.fileSaid q).fileRule q else t.fileSaid q
  | .content n c s => { t with contents := t.contents.add (c, s) (n, lockOf c s) }
  | .newer x => if x.doc == home then { t with strange := t.strange.add x x.part } else t
  | .draft .. | .junk _ => t
def file (f : Fact) : Tables :=
  let t := t.fileFact f
  { t with log := t.log.push f, here := t.here.insert f }

/-! ## Working verdicts out, each once -/

/-- The part of this act has an act of this name that counts, or it has not. -/
def count (n : Name) (l : List (Edit × Verdict)) (c : Std.HashMap Part Names) (p : Part) : Std.HashMap Part Names :=
  inPlace c ∅ p fun s => if l.any fun q => q.1.part == p && q.2 == .accepted then s.insert n else s.erase n
/-- Judges what is here under this name, writes the verdict down, and says whether it changed. -/
def judge (n : Name) : Tables × Bool :=
  let was := t.acts.at n
  let now := was.map fun q => (q.1, next t.view t.ok t.bad q.1)
  if now.map (·.2) == was.map (·.2) then (t, false)
  else ({ t with acts := t.acts.insert n now, counting := (now.map (·.1.part)).foldl (count n now) t.counting,
                 fresh := (n, was.any (·.2 == .accepted)) :: t.fresh }, true)
/-- Judges the acts with the names in `todo`, the lowest name first. If a verdict changes, whatever needs that act has to be judged too. It has a higher
    name, so nothing is judged twice. `done` lists the names under which something was judged, and `low` is above all of them.
    That every name lies between `low` and `top` is always so. It is asked only to make plain that this ends. -/
def settle (top : Name) (t : Tables) (todo : Names) (low : Name) (done : List Name) : Tables × List Name :=
  match todo.min? with
  | none => (t, done)
  | some n =>
    if _fits : low ≤ n ∧ n ≤ top then
      match t.judge n with
      | (t, true) => settle top t (addNames (todo.erase n) (((t.needers.at n).map (·.name)).filter (n < ·))) (n + 1) (n :: done)
      | (t, false) => settle top t (todo.erase n) (n + 1) (n :: done)
    else (t, done)
termination_by top + 1 - low
decreasing_by all_goals exact Nat.sub_lt_sub_left (Nat.lt_succ_of_le (Nat.le_trans _fits.1 _fits.2)) (Nat.lt_succ_of_le _fits.1)

/-! ## Questions about items -/

def made (n : Name) (p : Edit × Verdict → Bool) : Bool := (t.acts.at n).any fun q => q.1.makes && p q
def erased (n : Name) : Bool := (t.erasers.at n).any t.counts

/-- The names of everything that is needed from here on down, in order, the lowest first. `todo` holds those that have not been looked at. -/
def below (todo : Names) (found : List Name) (high : Name) : List Name :=
  match todo.max? with
  | none => found
  | some n =>
    if _ : n < high then
      below (((t.acts.at n).filter (wellMade ·.1)).foldl (fun s q => addNames s q.1.needs) (todo.erase n)) (n :: found) n
    else found
termination_by high
/-- What `x` rests on, in order of name. -/
def under (x : Edit) : List Name := t.below (addNames ∅ (x.needs.filter (· < x.name))) [] x.name
/-- What the evidence would say if of all the rules only these were here, and only if they are about this part. -/
def viewBy (p : Part) (told : Std.HashSet Name) : View where
  act := t.act
  right w q k := if q == p then
      let a := t.right w q k
      .of (a.yes.filter fun r => told.contains r.rule.name) (a.no.filter fun r => told.contains r.rule.name)
    else {}
  arrived w q n := q == p && told.contains n && t.arrived w q n
/-- One pass through these names, in this order. Beside each stand the verdicts on what is here under it. -/
def pass (v : View) (names : List Name) : Many Name Verdict :=
  names.foldl (fun done n => done.insert n ((t.acts.at n).map fun q => next v (okIn done) (badIn done) q.1)) {}
where
  okIn (done : Many Name Verdict) (n : Name) : Bool := (done.at n).any (· == .accepted)
  badIn (done : Many Name Verdict) (n : Name) : Bool := (done.at n).any (·.isRefused)
/-- Whatever the makers of these rules about this part had heard of, if it is here, is among them too. -/
def noHole (p : Part) (told : List Name) (among : Std.HashSet Name) : Bool :=
  told.all fun m => (t.rules.at m).all fun r => r.part != p || r.heard.all fun n => among.contains n || !t.heard p n
/-- Somebody who typed in an item or brought it back: in which part, and what the rules say that they had heard of. `fair` says whether they could read
    there, going by those, and left out none that belongs to them. It is worked out only when it is asked for. -/
structure Later where
  part : Part
  view : View
  fair : Unit → Bool
/-- Everybody who typed in this item or brought it back by an act that counts. Of an act only its author, its part and the rules that its author had heard
    of matter here. So what one person typed there between two changes of the rules stands here once, however much it was. -/
def later (n : Name) : List Later :=
  (Std.HashSet.ofList (((t.needers.at n ++ t.returners.at n).filter t.counts).map fun y => (y.author, y.part, y.told))).toList.map fun (w, p, told) =>
    let among := .ofList told
    let view := t.viewBy p among
    ⟨p, view, fun _ => view.stands w p .read none && t.noHole p told among⟩
/-- Did they go on past the deletion `x` of it? `low` is what `x` rests on. -/
def wentPast (x : Edit) (low : List Name) (y : Later) : Bool := y.part == x.part &&
  (let done := t.pass y.view low
   (next y.view (pass.okIn done) (pass.badIn done) x).isRefused) && y.fair ()
/-- Was anybody whose work this is, or rests on, ever refused the right to change that part? If not, nobody can have gone on past it, because it was never
    refused, and nothing has to be asked about all that was ever typed in the item. If two acts share a name, that is not relied on. -/
def shaky (x : Edit) (low : List Name) : Bool :=
  let ever (z : Edit) := !(t.right z.author z.part .write).no.isEmpty
  ever x || low.any fun n => (t.acts.at n).length > 1 || t.act n ever
/-- The deletion `x` of this item counts, and nobody has reversed it. -/
def stays (n : Name) (x : Edit) : Bool := t.counts x && !(t.reversers.at (x.name, n)).any t.counts
/-- And nobody has gone on past it. What the rules said before others came is worked out only here, and only for a deletion that counts now and that may
    once have been refused. `later` serves for every deletion of the item. -/
def hides (n : Name) (later : List Later) (x : Edit) : Bool := t.stays n x &&
  !(let low := t.under x
    t.shaky x low && later.any (t.wentPast x low))
/-- Does one of these deletions hide the item? It stops at the first that does. `later` is worked out when it is first needed, and handed on. Lean could do
    that by itself with a `Thunk`, but then it marks everything that the tables hold as shared, and copies them whole at the next arrival. -/
def hiddenBy (n : Name) : Option (List Later) → List Edit → Bool
  | _, [] => false
  | later, x :: l =>
    if !t.stays n x then hiddenBy n later l else
    let low := t.under x
    if !t.shaky x low then true else
    let later := match later with | some l => l | none => t.later n
    if later.any (t.wentPast x low) then hiddenBy n (some later) l else true
def hidden (n : Name) : Bool := t.hiddenBy n none (t.hiders.at n)
def cell (n : Name) : Cell :=
  if t.made n (·.2 == .accepted) then
    if t.erased n then .erased else if t.hidden n then .hidden else .present
  else if t.made n (·.2.isRefused) then .excluded
  else if t.made n (fun _ => true) then .waiting
  else .unknown
def shows (n : Name) (c : Content) : Bool := t.cell n == .present && t.made n fun x => x.2 == .accepted && (t.contents.at (n, x.1.lock)).any (·.1 == c)
/-- The items on view in this part. It goes through the acts there that count, which are in order already, and through no others. -/
def page (p : Part) : List Name := (t.counting.getD p ∅).toList.filter fun n =>
  t.made n (fun q => q.1.part == p && q.2 == .accepted) && t.cell n == .present
def credits (n : Name) (w : Who) : Bool := t.made n fun q => q.2 == .accepted && q.1.author == w

/-! ## Other questions -/

def final (e : Edit) : Bool :=
  e.doc != home || !wellMade e || t.view.crosses e || (e.author == founder && e.needs.isEmpty && e.covers.all t.view.known)
def gap (n : Name) : Bool :=
  (t.lacking.at n).any (fun x => t.view.stands x.author x.part .write x.cited && !(t.judged x).isRefused &&
    (!t.view.known n && (x.after == some n || x.names.contains n) || !t.heard x.part n && x.heard.contains n)) ||
  (t.lackingRule.at n).any fun r => !t.heard r.part n
def puzzled (p : Part) : Bool := (t.strange.at p).any fun e => t.view.granted e.author p .write none && !t.view.out e .write
def holdsIn (w : Who) (p : Part) : Bool := t.view.stands w p .read none || t.view.stands w p .write none
def digest (me : Who) (you : Who) (f : Fact) : Bool := t.here.contains f && (place f).any fun p => t.holdsIn me p && t.holdsIn you p
def released (w : Who) : Fact → Bool
  | .said x | .newer x => x.doc == home && t.holdsIn w x.part
  | .rule r => r.doc == home && (t.holdsIn w r.part || r.who == w)
  | .content n c s => t.made n fun q => q.2 == .accepted && q.1.lock == lockOf c s && t.view.stands w q.1.part .read none &&
      (t.cell n == .present || t.cell n == .hidden && t.view.recalls w q.1.part none)
  | .draft _ _ | .junk _ => false
/-- What this person is given. It looks once at everything that is here. -/
def give (w : Who) : List Fact := t.log.toList.filter (t.released w)

/-! ## One's own words, and tidying up -/

def erasedBy (me : Who) (n : Name) : Bool := (t.erasers.at n).any fun x => x.author == me && wellMade x
def ownWords (me : Who) (n : Name) : Bool := t.made n (·.1.author == me) && !t.erasedBy me n
def mine (me : Who) (e : Edit) (c : Content) : Bool :=
  e.doc == home && e.author == me && !t.erasedBy me e.name &&
    (e.makes && t.here.contains (.said e) && (t.contents.at (e.name, e.lock)).any (·.1 == c) || t.here.contains (.draft e c))
/-- The items that are erased for good. Each erasure is looked at once, however much it erased. -/
def gone : Std.HashSet Name := t.erasures.foldl (fun s x =>
  if x.author == founder && x.needs.isEmpty && x.undoes.isNone && x.covers.all fun m => t.act m (·.part == x.part) then s.insertMany x.erases else s) {}
def kept (me : Who) (gone : Std.HashSet Name) : Fact → Bool
  | .content n _ _ => !gone.contains n || t.ownWords me n
  | .draft e _ => e.doc == home && (!gone.contains e.name || (e.author == me && !t.erasedBy me e.name))
  | .junk _ => false
  | f => !foreign f
/-- Tidying up touches no act and no rule, so no verdict either. Only the evidence and the contents are gone through once. -/
def forget (me : Who) : Tables :=
  let gone := t.gone
  let log := t.log.filter (t.kept me gone)
  if log.size == t.log.size then t
  else { t with log, here := .ofList log.toList, contents := t.contents.filter fun k _ => !gone.contains k.1 || t.ownWords me k.1 }

/-! ## What it writes for its owner -/

/-- Every rule by the founder about this part that is here. -/
def newsOf (p : Part) : List Name := (t.news.getD p ∅).toList
/-- What an ending of this right goes on honouring. It looks once at everything by that person in that part, and at one of the lists that they are on. -/
def honoured (w : Who) (p : Part) (k : Kind) : List Name :=
  sorted (((t.theirs.at (w, p)).filter fun x => !t.view.out x k).map (·.name) ++ match (t.right w p k).ends with
    | [] => []
    | d :: more => d.rule.known.filter fun n => more.all (·.known.contains n))
def rule (w : Who) (p : Part) (k : Kind) (allow : Bool) (new : Name) (known : List Name) : Rule :=
  { name := new, who := w, part := p, kind := k, allow, known, heard := t.newsOf p }
def partOf (n : Name) : Part := ((t.acts.at n).map (·.1.part)).max?.getD 0
def current (w : Who) (p : Part) (k : Kind) (also : Rule → Bool) : Option Name :=
  let a := t.right w p k
  ((a.yes.filter fun r => a.lasts none r && also r.rule).map (·.rule.name)).max?
def last (p : Part) : Option Name := (t.counting.getD p ∅).max?
def deed (me : Who) (item new : Name) : Edit :=
  let p := t.partOf item
  { name := new, author := me, part := p, permits := (t.current me p .write fun _ => true).toList, heard := t.newsOf p }
def write (me : Who) (item new : Name) : Edit := { t.deed me item new with makes := true, needs := [item], after := t.last (t.partOf item) }
def remove (me : Who) (item new : Name) : Edit := { t.deed me item new with hides := [item] }
def bringBack (me : Who) (item new : Name) : Edit :=
  let e := t.deed me item new
  let later := t.later item
  { e with
    permits := e.permits ++ (t.current me e.part .read (·.past)).toList
    reverses := (sorted (((t.hiders.at item).filter (t.hides item later)).map (·.name))).map (·, item) }
def erase (me : Who) (item new : Name) : Edit := { t.deed me item new with erases := [item] }
end Tables
end Quick
end Ecrdt
