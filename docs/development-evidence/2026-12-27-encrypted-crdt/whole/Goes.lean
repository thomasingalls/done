import Meets3
/-! **A library that shows whatever it lets count.** `asMeant` answers by the definitions. Here two things of it are left open: what a device goes by (`H`), and how it judges a record (`J`).
    Everything that is shown follows from these, just as in `asMeant`. So a mistake in one place is made in one place, and the rest of the library stays right.

    What comes out is worth knowing for itself: **however a library judges, it can keep every line about things**, because these speak of what the library itself lets count. So no line about
    things ever notices a wrong verdict, and each wrong verdict has to be noticed by the lines about what counts. `Breaks1` shows by which. -/
namespace Ecrdt.One
section
variable (K : Nat → Kind) (a : Deciding) (o : Placing) (H : Owner → List Event → List Fact) (J : List Fact → Part → Record → Verdict)
/-- What is shown of a part, if this verdict decides. -/
def sceneBy (h : List Fact) (p : Part) : Scene := sceneWith a h p fun r => At h p r ∧ J h p r = .accepted
open Classical in
noncomputable def lookBy (h : List Fact) (p : Part) (reads : Prop) (c : Scene) (i : Id) : Look :=
  if ¬ reads then .mayNotRead else if ¬ Knows c.there i then (if ∃ r, c.there r ∧ i.act ∈ r.names then .notHere else .unknown)
  else if ¬ There K c i then (if ∃ x, Source c.there i x ∧ (J h p x).isWaiting = true then .waiting else .excluded)
  else if OnView K o c i then .present else if Erased K o c i then .erased else if Free K o c i then .replaced else if LetsSee K o c i i then .inside else .hidden
def GivenBy (h : List Fact) (w : Who) : Fact → Prop
  | .record r | .newer r _ _ => r.doc = home ∧ ((∃ x, a.now h w r.part x) ∨ r.part = everywhere ∧ ∃ q x, a.now h w q x)
  | .content i n c _ => ∃ p m, Makes K (sceneBy a J h p) m ∧ m.at_ = i ∧ wordsAt K o (a.now h w p .read) (sceneBy a J h p) h w m.item n = .says c
  | .extract _ _ p _ => ∃ x, a.now h w p x
  | _ => False
open Classical in
noncomputable def givesBy (h : List Fact) (w : Who) : List Fact := h.filter fun f => decide (GivenBy K a o J h w f)
open Classical in
noncomputable def fateBy (h : List Fact) (p : Part) (c : Scene) (r : Record) (n : Nat) (e : Effect) : Fate :=
  if Did c r n e ∧ ∀ i ∈ e.does.on, There K c i then .works
  else if (J h p r).isWaiting = true ∨ ∃ i ∈ e.does.on, ¬ Knows c.there i ∨ ∃ x, Source c.there i x ∧ (J h p x).isWaiting = true then .notYet
  else .nothing (pick fun i => i ∈ e.does.on ∧ ¬ There K c i)
noncomputable def goes : Library where
  State := Owner × List Event
  new me := (me, [])
  step := comes_
  verdict s r := J (H s.1 s.2) r.part r
  final s r := isSo (Lasts a (H s.1 s.2) r)
  fate s i := let h := H s.1 s.2
    match pick fun x : Record × Effect => Here h x.1 ∧ x.1.name = i.act ∧ x.1.effects[i.nth]? = some x.2 with
    | some x => fateBy K J h x.1.part (sceneBy a J h x.1.part) x.1 i.nth x.2
    | none => .notYet
  gap _ _ _ := false
  clashes s n m := isSo (∃ r t, Here (H s.1 s.2) r ∧ Here (H s.1 s.2) t ∧ r.name = n ∧ t.name = m ∧ Contradict (H s.1 s.2) r t)
  look s w p i := let h := H s.1 s.2; lookBy K o J h p (a.now h w p .read) (sceneBy a J h p) i
  shows s w p i n := let h := H s.1 s.2; wordsAt K o (a.now h w p .read) (sceneBy a J h p) h w i n
  page s w p b := let h := H s.1 s.2; pageAt K o (a.now h w p .read) (sceneBy a J h p) b
  where_ s w p i := let h := H s.1 s.2; whereAt K o (a.now h w p .read) (sceneBy a J h p) i
  field s w p b k := let h := H s.1 s.2; fieldAt K o (a.now h w p .read) (sceneBy a J h p) b k
  marked s w p m x := let h := H s.1 s.2; isSo (a.now h w p .read ∧ OnView K o (sceneBy a J h p) x ∧ MarkedBy K o (sceneBy a J h p) m x)
  view _ _ _ _ := .fault 0
  credits s p i := pick (Credit K (sceneBy a J (H s.1 s.2) p) i)
  before _ _ _ _ := []
  title _ _ _ _ := .notHere
  lacks s p i w := let h := H s.1 s.2
    isSo (∃ later n, let k := h ++ later; (∀ s, .record s ∈ later → ¬ s.isWord) ∧ OneName k ∧ StillStands a k p i w n ∧ ¬ StillStands a h p i w n ∧
      ((∃ s v ns, a.counts h s ∧ Near p s.part ∧ s.body = .says v ∧ v.endsWriting w ns) ∨ ∃ f, TellsOf h p i w f n ∨ Newest h p w f ∧ TellsOf k p i w f n))
  standing _ _ := ⟨false, [], false, []⟩
  puzzled _ _ := false
  shut s := let h := H s.1 s.2; ((mail (remembers s.2)).filter fun m => isSo (StillShut a (s.1.key :: typedKeys (remembers s.2)) h m)).map fun m => (m.by_, awaited a h m)
  opens s m := isSo (Opens a (s.1.key :: typedKeys (remembers s.2)) (H s.1 s.2) m)
  may s w p x := isSo (a.now (H s.1 s.2) w p x)
  open_ s w p x := isSo (a.open_ (H s.1 s.2) w p x)
  sealsTo s p d w := isSo (a.sealsTo (H s.1 s.2) s.1.who w p ∧ a.acts (H s.1 s.2) w d)
  everRead _ _ _ := false
  unconfirmed _ _ := []
  room _ _ _ := 0
  ask _ _ _ _ := .no .noPermissionYet
  answered s n := if s.2.any fun | .asks _ m _ _ => m == n | _ => false then some (.no .noPermissionYet) else none
  tells _ := []
  changes _ _ := []
  log _ _ := []
  drafts _ := []
  lives s p := livesOf a (H s.1 s.2) p
  sent _ := []
  gives s w := givesBy K a o J (H s.1 s.2) w
  copy s := { to := [s.1.key], facts := H s.1 s.2 }
  export_ _ := []
  compares _ _ _ := false
  holds s f := isSo (f ∈ H s.1 s.2)
  held _ _ := []
  wire m := { size := (m.facts.length + 7) / 8, label := m.label, readers := m.to.length }
/-- By all that is open among what it remembers, as `asMeant` does. -/
noncomputable abbrev kept_ : Owner → List Event → List Fact := fun me l => held a me (remembers l)
/-- It goes by the right evidence, and judges in this way. -/
noncomputable abbrev judges : Library := goes K a o (kept_ a) J
end
/-- `asMeant` is one of these. -/
theorem asMeant_goes (K : Nat → Kind) (a : Deciding) (o : Placing) : asMeant K a o = judges K a o fun h p r => answer (stage a h p) r := rfl
end Ecrdt.One
