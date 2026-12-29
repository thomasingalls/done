import Spec
import Core
import Shape
import Settling
/-! One library that keeps many of the lines at once, for any lawful way of deciding, any kinds of data and any lawful places.

    It answers by the meaning itself, keeps every message that ever came and tidies up nothing. So it shows that these lines do not contradict each other, and nothing about how a library
    could be built. It signs nothing for its owner (`ask`), so the lines about that are only stated. -/
namespace Ecrdt.One
/-- One right answer about conditions, the same for whoever holds the same acts. What is settled stands in any case. **Everybody can work it out** (`Chosen`). -/
def standing_ (S : Stage) : Record → Prop := fun r => Listed S r ∨ Chosen S r
noncomputable def isSo (P : Prop) : Bool := @decide P (Classical.propDecidable P)
theorem so_iff {P : Prop} : isSo P = true ↔ P := @decide_eq_true_iff P (Classical.propDecidable P)

/-! ### The reason that is given

    More than one can be true. Then the first counts, in this order. -/
def Ground.all : List Ground := [.untrue, .right, .late, .bound, .closed, .claim]
/-- Something that stands tells against the condition of `r`. Or something in its circle does, and somebody else in that circle stands. -/
def Halted (S : Stage) (ok : Record → Prop) (r : Record) : Prop := (∃ x, Fit S x ∧ ok x ∧ Stops S x r) ∨
  ∃ y x, Fit S y ∧ Stops S y r ∧ Round (Stops S) (Rests S) (Fit S) y r ∧ Fit S x ∧ ok x ∧ Round (Stops S) (Rests S) (Fit S) x r
/-- `r` names `n` as something that it needs, or that it was put into or changes, or takes its number by way of it, and there is nothing of that name here. -/
def Absent (S : Stage) (r : Record) (n : Name) : Prop := (∀ x, S.there x → x.name ≠ n) ∧ (n ∈ r.needs ∨ (∃ i ∈ r.ids, i.act = n ∧ ¬ Knows S.there i) ∨ ∃ y, Climbs S r y ∧ y.above = some n)
/-- Its maker is known not to have the right to say this. -/
def Denied (S : Stage) (r : Record) : Prop := ∃ w x, r.body = .says w ∧ w.takes = some x ∧ S.out r x
open Classical in
noncomputable def whyBad (S : Stage) (r : Record) : Why :=
  if ¬ r.WellMade then .form else match Ground.all.find? fun g => isSo (¬ Listed S r ∧ Against S r g) with | some g => .ground g | none => .rests
open Classical in
noncomputable def whyWaits (S : Stage) (r : Record) : Why :=
  if S.clouded r then .newer else if ∃ x, Takes S r x ∧ ¬ S.may r x then .noPermissionYet else if ∃ c, r.claims = some c ∧ ¬ Won S c.terms r.name c.much ∧ ¬ Shared S r c then .notAwarded else
    if ∃ n, Absent S r n then .missing else .rests
open Classical in
/-- A word counts if whoever decides says so. About everything else the definitions decide. Of an act that has not come, and that nothing speaks against, it is said just that. -/
noncomputable def answer (S : Stage) (r : Record) : Verdict :=
  if r.isWord then (if S.says r then .accepted else if Denied S r then .refused (.ground .right) else if S.never r then .refused (.ground .untrue) else .waiting .noPermissionYet) else if Bad S r then .refused (whyBad S r) else
    if Good S r then (if ¬ S.there r then .waiting .missing else if standing_ S r then .accepted else .refused (if Halted S (standing_ S) r then .condition else .rests)) else .waiting (whyWaits S r)
open Classical in
noncomputable def pick {A : Type} (P : A → Prop) : Option A := if h : ∃ x, P x then some h.choose else none
/-- Nothing that can still come takes this back: an act that is settled with all that it rests on, or a word that is in force whatever comes. A permission or a removal that somebody settled will be one too, as soon as whoever
    decides keeps `FORGET_26`. -/
def Lasts (a : Deciding) (h : List Fact) (r : Record) : Prop := ¬ r.isWord ∧ Firm (stage a h r.part) r ∨ r.isWord ∧ ∀ more, a.counts (h ++ more) r
theorem pick_some {A : Type} {P : A → Prop} {x : A} (h : pick P = some x) : P x := by
  unfold pick at h; split at h
  · rename_i e; cases h; exact e.choose_spec
  · cases h
theorem pick_there {A : Type} {P : A → Prop} (h : ∃ x, P x) : ∃ x, pick P = some x ∧ P x := by unfold pick; rw [dite_eq_left h]; exact ⟨_, rfl, h.choose_spec⟩
theorem pick_none {A : Type} {P : A → Prop} (h : pick P = none) (x : A) : ¬ P x := fun p => by obtain ⟨y, e, _⟩ := pick_there ⟨x, p⟩; rw [h] at e; cases e
theorem pick_one {A : Type} {P : A → Prop} (one : ∀ x y, P x → P y → x = y) {x : A} : pick P = some x ↔ P x :=
  ⟨pick_some, fun h => by obtain ⟨y, e, p⟩ := pick_there ⟨x, h⟩; rw [e, one _ _ p h]⟩

section
variable (K : Nat → Kind) (a : Deciding) (o : Placing)
/-- The scene that this verdict gives. -/
noncomputable def sceneOf (h : List Fact) (p : Part) : Scene := sceneWith a h p fun r => At h p r ∧ answer (stage a h p) r = .accepted

/-! What is shown follows from whether somebody may read there, and from the scene. -/
open Classical in
noncomputable def lookAt (S : Stage) (reads : Prop) (c : Scene) (i : Id) : Look :=
  if ¬ reads then .mayNotRead else if ¬ Knows c.there i then (if ∃ r, c.there r ∧ i.act ∈ r.names then .notHere else .unknown)
  else if ¬ There K c i then (if ∃ x, Source c.there i x ∧ (answer S x).isWaiting = true then .waiting else .excluded)
  else if OnView K o c i then .present else if Erased K o c i then .erased else if Free K o c i then .replaced else if LetsSee K o c i i then .inside else .hidden
open Classical in
noncomputable def pageAt (reads : Prop) (c : Scene) (b : Option Id) : List Id := if reads then (pick (Page K o c b)).getD [] else []
open Classical in
noncomputable def whereAt (reads : Prop) (c : Scene) (i : Id) : Option Spot := if reads then pick fun sp => OnView K o c i ∧ ∃ m, Lies K o c i m ∧ m.spot = sp else none
open Classical in
noncomputable def fieldAt (reads : Prop) (c : Scene) (b : Id) (k : Lock) : List Id := if reads then (pick (Field K o c b k)).getD [] else []
open Classical in
noncomputable def wordsAt (reads : Prop) (c : Scene) (h : List Fact) (w : Who) (i : Id) (n : Nat) : Words :=
  if reads ∧ (Speaks K o c i ∨ MayLook K o c w i) ∧ ¬ Blanked K o c i n then (match pick (ContentOf K c h i n) with | some x => .says x | none => .notHere) else .mayNotRead
/-- What somebody is given: the records of every part in which they hold a right, those about every part if they hold one anywhere, and the words that they may read. -/
def Given (h : List Fact) (w : Who) : Fact → Prop
  | .record r | .newer r _ _ => r.doc = home ∧ ((∃ x, a.now h w r.part x) ∨ r.part = everywhere ∧ ∃ q x, a.now h w q x)
  | .content i n c _ => ∃ p m, Makes K (sceneOf a h p) m ∧ m.at_ = i ∧ wordsAt K o (a.now h w p .read) (sceneOf a h p) h w m.item n = .says c
  | .extract _ _ p _ => ∃ x, a.now h w p x
  | _ => False
open Classical in
noncomputable def gives_ (h : List Fact) (w : Who) : List Fact := h.filter fun f => decide (Given K a o h w f)
open Classical in
/-- Which endings a message still waits for. -/
noncomputable def awaited (h : List Fact) (m : Message) : List Name := m.names.filter fun n => decide ((∀ r, Here h r → r.name ≠ n) ∧ ¬ LetGo a h n)
/-- This device has a secret for it, and it is shut. -/
def StillShut (keys : List Key) (h : List Fact) (m : Message) : Prop := ¬ Opens a keys h m ∧ ∃ k ∈ m.to, k ∈ keys ∨ .secret k ∈ h

open Classical in
/-- What becomes of one thing that a record did. -/
noncomputable def fateAt (S : Stage) (c : Scene) (r : Record) (n : Nat) (e : Effect) : Fate :=
  if Did c r n e ∧ ∀ i ∈ e.does.on, There K c i then .works
  else if (answer S r).isWaiting = true ∨ ∃ i ∈ e.does.on, ¬ Knows c.there i ∨ ∃ x, Source c.there i x ∧ (answer S x).isWaiting = true then .notYet
  else .nothing (pick fun i => i ∈ e.does.on ∧ ¬ There K c i)
/-- Who made it, by which agent, and who brought it. -/
def Credit (c : Scene) (i : Id) (x : Who × Option Nat × Option Who) : Prop := ∃ m r n e, Makes K c m ∧ m.item = i ∧ m.at_ = ⟨r.name, n⟩ ∧ c.there r ∧ r.effects[n]? = some e ∧
  ((∃ k sp ls, e.does = .make k sp ls ∧ x = (r.who, r.run, none)) ∨ ∃ b sp, e.does = .bring b sp ∧ b.id = i ∧ Did c r n e ∧ x = (b.maker, b.run, some r.who))
open Classical in
/-- The last that each device sent of what somebody is typing there, if it belongs to somebody who may write there. -/
noncomputable def livesOf (h : List Fact) (p : Part) : List (Device × Content) := h.filterMap fun
  | .live d q n c => if q = p ∧ (∀ m x, .live d p m x ∈ h → m ≤ n) ∧ ∃ w, a.acts h w d ∧ a.now h w p .add then some (d, c) else none
  | _ => none
def comes_ (s : Owner × List Event) (e : Event) : Owner × List Event := (s.1, s.2 ++ [e])
noncomputable def asMeant : Library where
  State := Owner × List Event
  new me := (me, [])
  step := comes_
  verdict s r := answer (stage a (held a s.1 (remembers s.2)) r.part) r
  final s r := isSo (Lasts a (held a s.1 (remembers s.2)) r)
  fate s i := let h := held a s.1 (remembers s.2)
    match pick fun x : Record × Effect => Here h x.1 ∧ x.1.name = i.act ∧ x.1.effects[i.nth]? = some x.2 with
    | some x => fateAt K (stage a h x.1.part) (sceneOf a h x.1.part) x.1 i.nth x.2
    | none => .notYet
  gap _ _ _ := false
  clashes s n m := isSo (∃ r t, Here (held a s.1 (remembers s.2)) r ∧ Here (held a s.1 (remembers s.2)) t ∧ r.name = n ∧ t.name = m ∧ Contradict (held a s.1 (remembers s.2)) r t)
  look s w p i := let h := held a s.1 (remembers s.2); lookAt K o (stage a h p) (a.now h w p .read) (sceneOf a h p) i
  shows s w p i n := let h := held a s.1 (remembers s.2); wordsAt K o (a.now h w p .read) (sceneOf a h p) h w i n
  page s w p b := let h := held a s.1 (remembers s.2); pageAt K o (a.now h w p .read) (sceneOf a h p) b
  where_ s w p i := let h := held a s.1 (remembers s.2); whereAt K o (a.now h w p .read) (sceneOf a h p) i
  field s w p b k := let h := held a s.1 (remembers s.2); fieldAt K o (a.now h w p .read) (sceneOf a h p) b k
  marked s w p m x := let h := held a s.1 (remembers s.2); isSo (a.now h w p .read ∧ OnView K o (sceneOf a h p) x ∧ MarkedBy K o (sceneOf a h p) m x)
  view _ _ _ _ := .fault 0
  credits s p i := let h := held a s.1 (remembers s.2)
    pick (Credit K (sceneOf a h p) i)
  before _ _ _ _ := []
  title _ _ _ _ := .notHere
  lacks s p i w := let h := held a s.1 (remembers s.2)
    isSo (∃ later n, let k := h ++ later; (∀ s, .record s ∈ later → ¬ s.isWord) ∧ OneName k ∧ StillStands a k p i w n ∧ ¬ StillStands a h p i w n ∧
      ((∃ s v ns, a.counts h s ∧ Near p s.part ∧ s.body = .says v ∧ v.endsWriting w ns) ∨ ∃ f, TellsOf h p i w f n ∨ Newest h p w f ∧ TellsOf k p i w f n))
  standing _ _ := ⟨false, [], false, []⟩
  puzzled _ _ := false
  shut s := let h := held a s.1 (remembers s.2); ((mail (remembers s.2)).filter fun m => isSo (StillShut a (s.1.key :: typedKeys (remembers s.2)) h m)).map fun m => (m.by_, awaited a h m)
  opens s m := isSo (Opens a (s.1.key :: typedKeys (remembers s.2)) (held a s.1 (remembers s.2)) m)
  may s w p x := isSo (a.now (held a s.1 (remembers s.2)) w p x)
  open_ s w p x := isSo (a.open_ (held a s.1 (remembers s.2)) w p x)
  sealsTo s p d w := isSo (a.sealsTo (held a s.1 (remembers s.2)) s.1.who w p ∧ a.acts (held a s.1 (remembers s.2)) w d)
  everRead _ _ _ := false
  unconfirmed _ _ := []
  room _ _ _ := 0
  ask _ _ _ _ := .no .noPermissionYet
  answered s n := if s.2.any fun | .asks _ m _ _ => m == n | _ => false then some (.no .noPermissionYet) else none
  tells _ := []
  changes _ _ := []
  log _ _ := []
  drafts _ := []
  lives s p := livesOf a (held a s.1 (remembers s.2)) p
  sent _ := []
  gives s w := gives_ K a o (held a s.1 (remembers s.2)) w
  copy s := { to := [s.1.key], facts := held a s.1 (remembers s.2) }
  export_ _ := []
  compares _ _ _ := false
  holds s f := isSo (f ∈ held a s.1 (remembers s.2))
  held _ _ := []
  wire m := { size := (m.facts.length + 7) / 8, label := m.label, readers := m.to.length }
end

variable {K : Nat → Kind} {a : Deciding} {o : Placing}

/-! ## What a device holds after some events -/

theorem came : ∀ (l : List Event) (s : Owner × List Event), l.foldl comes_ s = (s.1, s.2 ++ l)
  | [], s => by simp
  | x :: l, s => by rw [List.foldl_cons, came l]; simp [comes_]
theorem ran (me : Owner) (l : List Event) : (asMeant K a o).run me l = (me, l) := (came l (me, [])).trans (by simp)
theorem Calm.quiet {l : List Event} (c : Calm l) : Quiet l := fun e m => by have := c e m; cases e <;> first | trivial | exact this.elim
theorem disk_calm : ∀ (l : List Event) (d : Disk), Quiet l → (l.foldl Disk.step d).memory = d.memory ++ l.filter fun | .saved => false | _ => true := by
  intro l; induction l with
  | nil => intro d _; simp
  | cons x l ih =>
    intro d c
    rw [List.foldl_cons, ih _ fun e m => c e (.tail _ m)]
    have := c x (.head _)
    cases x <;> first | exact absurd this id | simp [Disk.step]
theorem mail_quiet {l : List Event} (c : Quiet l) : mail (remembers l) = mail l ∧ typedKeys (remembers l) = typedKeys l := by
  unfold remembers; rw [disk_calm l {} c]
  constructor
  · simp only [mail, List.nil_append]; rw [List.filterMap_filter]; congr 1; funext x; cases x <;> rfl
  · simp only [typedKeys, List.nil_append]; rw [List.filterMap_filter]; congr 1; funext x; cases x <;> rfl
/-- After calm events the library has just what they brought. -/
theorem held_quiet (me : Owner) {l : List Event} (c : Quiet l) : held a me (remembers l) = held a me l := by unfold held; rw [(mail_quiet c).1, (mail_quiet c).2]
theorem held_calm (me : Owner) {l : List Event} (c : Calm l) : held a me (remembers l) = held a me l := held_quiet me c.quiet
theorem calm_bundle (me : Owner) (h : List Fact) : Calm [Library.bundle me h] := fun e m => by cases List.mem_singleton.mp m; trivial
theorem held_on (me : Owner) (h : List Fact) : Same (held a me (remembers [Library.bundle me h])) h := by rw [held_calm me (calm_bundle me h)]; exact evidence_bundle me h

/-! ## The answers follow from the part -/

section
variable (law : a.Lawful) {h k : List Fact} {p : Part} (g : Agree p h k)
include law g
omit law in
theorem heard_agrees (y : Record) : Agree p (asHeard y h) (asHeard y k) := by
  intro f i; unfold asHeard; rw [List.mem_filter, List.mem_filter, g f i]
theorem past_eq {ok ok' : Record → Prop} (oks : ok = ok') : Past a h p ok = Past a k p ok' := by
  subst oks; funext d i
  have w : ∀ y s, Near p s.part → (a.counts (asHeard y h) s ↔ a.counts (asHeard y k) s) := fun y s n => (law.near (heard_agrees g y)).1 s n
  have at_ : At h p = At k p := congrArg Stage.there (stage_eq law g)
  refine propext (exists_congr fun y => exists_congr fun n => exists_congr fun e => exists_congr fun x => ?_)
  rw [at_, stage_eq law (heard_agrees g y)]
  refine and_congr_right fun ay => and_congr_right fun _ => and_congr_right fun _ => and_congr_right fun _ => and_congr_right fun ax => and_congr_right fun _ => and_congr_right fun _ => and_congr ?_ ?_
  · exact ((law.near (heard_agrees g y)).2.2 y.who).2 .read
  · refine forall_congr' fun s => forall_congr' fun t => ⟨fun q c n ht wt nt m => ?_, fun q c n ht wt nt m => ?_⟩
    · exact ((heard_agrees g y).here nt).mp (q ((w y s n).mpr c) n ((g.here nt).mpr ht) wt nt m)
    · exact ((heard_agrees g y).here nt).mpr (q ((w y s n).mp c) n ((g.here nt).mp ht) wt nt m)
theorem scene_eq : sceneOf a h p = sceneOf a k p := by
  have at_ : At h p = At k p := congrArg Stage.there (stage_eq law g)
  have ok : (fun r => At h p r ∧ answer (stage a h p) r = .accepted) = fun r => At k p r ∧ answer (stage a k p) r = .accepted := by rw [at_, stage_eq law g]
  have once : (fun r => At h p r ∧ a.once h r) = fun r => At k p r ∧ a.once k r := by
    funext r; rw [at_]; exact propext (and_congr_right fun x => ((law.near g).2.1 r x.2).2)
  have rec_ : (fun w => a.now h w p .recall) = fun w => a.now k w p .recall := funext fun w => propext (((law.near g).2.2 w).2 .recall)
  have knew : KnewReader a h p = KnewReader a k p := by
    funext w n; refine propext (exists_congr fun r => ?_)
    rw [at_]; exact and_congr_right fun _ => and_congr_right fun _ => ((law.near (heard_agrees g r)).2.2 w).2 .read
  unfold sceneOf sceneWith; rw [ok, once, at_, past_eq law g rfl, rec_, knew, stage_eq law g]
theorem reads_eq (w : Who) (x : Right) : a.now h w p x = a.now k w p x := propext (((law.near g).2.2 w).2 x)
end
theorem scene_is (me : Owner) {l : List Event} (c : Calm l) (p : Part) : scene a (asMeant K a o) ((asMeant K a o).run me l) (held a me l) p = sceneOf a (held a me l) p := by
  unfold scene sceneOf; congr 1; funext r
  refine propext (and_congr_right fun x => ?_)
  rw [ran]; show answer (stage a (held a me (remembers l)) r.part) r = _ ↔ _
  rw [held_calm me c, x.2]

open Classical in
theorem answer_act {S : Stage} {r : Record} (act : ¬ r.isWord) : answer S r = if Bad S r then .refused (whyBad S r) else
    if Good S r then (if ¬ S.there r then .waiting .missing else if standing_ S r then .accepted else .refused (if Halted S (standing_ S) r then .condition else .rests)) else .waiting (whyWaits S r) := ite_eq_right act
theorem answer_bad {S : Stage} {r : Record} (act : ¬ r.isWord) (b : Bad S r) : answer S r = .refused (whyBad S r) := by rw [answer_act act, ite_eq_left b]
theorem answer_waits {S : Stage} {r : Record} (act : ¬ r.isWord) (b : ¬ Bad S r) (g : ¬ Good S r) : answer S r = .waiting (whyWaits S r) := by rw [answer_act act, ite_eq_right b, ite_eq_right g]
theorem answer_yes {S : Stage} {r : Record} (act : ¬ r.isWord) (x : answer S r = .accepted) : Good S r ∧ standing_ S r := by
  unfold answer at x; rw [ite_eq_right act] at x; repeat' split at x
  all_goals first | exact ⟨‹_›, ‹_›⟩ | cases x
theorem Good.act {S : Stage} {r : Record} (g : Good S r) : ¬ r.isWord := by cases g <;> exact Record.WellMade.acts ‹_›
theorem Good.made {S : Stage} {r : Record} (g : Good S r) : r.WellMade := by cases g <;> assumption
theorem answer_good {S : Stage} {r : Record} (g : Good S r) (t : S.there r) : answer S r = .accepted ∧ standing_ S r ∨
    ¬ standing_ S r ∧ (answer S r = .refused .condition ∧ Halted S (standing_ S) r ∨ answer S r = .refused .rests ∧ ¬ Halted S (standing_ S) r) := by
  rw [answer_act g.act, ite_eq_right fun b => not_both b g, ite_eq_left g, ite_eq_right (not_not_intro t)]; split
  · exact .inl ⟨rfl, ‹_›⟩
  · refine .inr ⟨‹_›, ?_⟩
    split
    · exact .inl ⟨rfl, ‹_›⟩
    · exact .inr ⟨rfl, ‹_›⟩

/-! ## Conditions -/

theorem fits (h : List Fact) (p : Part) : ∃ l : List Record, ∀ r, r ∈ l ↔ Fit (stage a h p) r := by
  classical
  refine ⟨(h.filterMap fun | .record r => some r | _ => none).filter fun r => Fit (stage a h p) r, fun r => ?_⟩
  simp only [List.mem_filter, List.mem_filterMap, decide_eq_true_eq]
  exact ⟨And.right, fun f => ⟨⟨.record r, f.1.1.1, rfl⟩, f⟩⟩
/-- Time in which whatever a record names was there before it. -/
abbrev Timed (h : List Fact) (time : Name → Nat) : Prop := ∀ r, Here h r → ∀ n ∈ r.names ++ r.under ++ r.heard, time n < time r.name
theorem Timed.names {h : List Fact} {time : Name → Nat} (t : Timed h time) {r : Record} (i : Here h r) {n : Name} (m : n ∈ r.names) : time n < time r.name :=
  t r i n (List.mem_append_left _ (List.mem_append_left _ m))
theorem needs_back {h : List Fact} {p : Part} {time : Name → Nat} (t : Timed h time) (e n : Record) (q : Fit (stage a h p) e ∧ Rests (stage a h p) e n) : time n.name < time e.name :=
  t.names q.1.1.1 (needs_names q.2.2.2)
theorem leads_mono {A : Type} {r r' : A → A → Prop} (up : ∀ x y, r x y → r' x y) {x y : A} (t : Relation.TransGen r x y) : Relation.TransGen r' x y := by
  induction t with | single s => exact .single (up _ _ s) | tail _ s ih => exact .tail ih (up _ _ s)
/-- Nothing stops what is settled, and it needs nothing. -/
theorem right_answer (h : List Fact) (p : Part) : let S := stage a h p; Judged (Stops S) (Rests S) (Fit S) (standing_ S) := by
  intro S
  have j := (chosen_right (fits (a := a) h p)).2
  have same : ∀ e, Fit S e → (standing_ S e ↔ Chosen S e) := fun e he =>
    ⟨fun x => x.elim (fun l => Classical.byContradiction fun no => by
      rcases (j e he).2 no with ⟨_, _, _, s⟩ | ⟨_, _, _, s, _⟩ | ⟨_, _, s, _⟩ <;> exact s.1 l) id, .inr⟩
  intro e he
  rw [same e he]
  refine ⟨fun h => ⟨fun x hx sx => by rw [same x hx]; exact ((j e he).1 h).1 x hx sx, fun n hn => ⟨(((j e he).1 h).2 n hn).1, .inr (((j e he).1 h).2 n hn).2⟩⟩, fun h => ?_⟩
  exact ((j e he).2 h).imp (fun ⟨x, hx, sx, r⟩ => ⟨x, hx, .inr sx, r⟩) (Or.imp (fun ⟨y, x, hy, st, r, hx, sx, r'⟩ => ⟨y, x, hy, st, r, hx, .inr sx, r'⟩)
    fun ⟨n, hn, r, no⟩ => ⟨n, hn, r, by rw [same n hn]; exact no⟩)

/-! ## The reasons are true -/

theorem bad_reason {S : Stage} {r : Record} (b : Bad S r) : (whyBad S r = .form ∧ ¬ r.WellMade) ∨ (∃ g, whyBad S r = .ground g ∧ ¬ Listed S r ∧ Against S r g) ∨
    whyBad S r = .rests ∧ ¬ Listed S r ∧ ∃ x, S.there x ∧ x.name ∈ r.needs ∧ Bad S x := by
  unfold whyBad
  by_cases m : r.WellMade
  · rw [ite_eq_right (not_not_intro m)]
    cases e : Ground.all.find? fun g => isSo (¬ Listed S r ∧ Against S r g) with
    | some g => exact .inr (.inl ⟨g, rfl, so_iff.mp (List.find?_some (p := fun g => isSo (¬ Listed S r ∧ Against S r g)) e)⟩)
    | none =>
      refine .inr (.inr ⟨rfl, ?_⟩)
      have none_ : ∀ g, ¬ (¬ Listed S r ∧ Against S r g) := fun g h => List.find?_eq_none.mp e g (by cases g <;> simp [Ground.all]) (so_iff.mpr h)
      cases b with
      | unmade _ no => exact absurd m no
      | ground _ g o is => exact absurd ⟨o, is⟩ (none_ g)
      | rests _ x o need is bad => exact ⟨o, x, is, need, bad⟩
  · rw [ite_eq_left m]; exact .inl ⟨rfl, m⟩
theorem answer_ground {S : Stage} {r : Record} {g : Ground} (t : S.there r) (act : ¬ r.isWord) (e : answer S r = .refused (.ground g)) : ¬ Listed S r ∧ Against S r g := by
  by_cases b : Bad S r
  · rw [answer_bad act b] at e
    have e := Verdict.refused.inj e
    rcases bad_reason b with ⟨x, _⟩ | ⟨g', x, y⟩ | ⟨x, _⟩ <;> rw [x] at e <;> cases e
    exact y
  · by_cases k : Good S r
    · rcases answer_good k t with ⟨x, _⟩ | ⟨_, ⟨x, _⟩ | ⟨x, _⟩⟩ <;> rw [x] at e <;> cases e
    · rw [answer_waits act b k] at e; cases e
/-- If it cannot be said that its number is right or wrong, then something on the way down from it is not here. -/
theorem climb_ends {S : Stage} : ∀ (k : Nat) (r : Record), r.line = k → ¬ Levelled S r → ¬ Raised S r → ∃ y n, Climbs S r y ∧ y.above = some n ∧ ∀ x, S.there x → x.name ≠ n := by
  intro k; induction k with
  | zero =>
    intro r z nl nr
    cases e : r.above with
    | none => exact absurd (.zero r e z) nl
    | some n => exact ⟨r, n, .self, e, fun x hx xn => nr (.jump r x (xn ▸ e) hx (by omega))⟩
  | succ k ih =>
    intro r z nl nr
    cases e : r.above with
    | none => exact absurd (.start r e (by omega)) nr
    | some n =>
      by_cases c : ∃ x, S.there x ∧ x.name = n
      · obtain ⟨x, hx, rfl⟩ := c
        have one : r.line = x.line + 1 := Classical.byContradiction fun q => nr (.jump r x e hx q)
        have lx : ¬ Levelled S x := fun l => nl (.next r x e hx one l)
        have ⟨y, n, cl, ab, no⟩ := ih x (by omega) lx fun ra => nr (.on r x e hx (fun l => lx (.settled x l)) ra)
        refine ⟨y, n, ?_, ab, no⟩
        clear ab no
        induction cl with
        | self => exact .up r x .self hx e
        | up v w _ is n ih => exact .up v w ih is n
      · exact ⟨r, n, .self, e, fun x hx xn => c ⟨x, hx, xn⟩⟩
theorem wait_reason {S : Stage} {r : Record} (nb : ¬ Bad S r) (ng : ¬ Good S r) : whyWaits S r = .newer ∧ S.clouded r ∨
    whyWaits S r = .noPermissionYet ∧ (∃ x, Takes S r x ∧ ¬ S.may r x ∧ ¬ S.out r x) ∨
    whyWaits S r = .notAwarded ∧ (∃ c, r.claims = some c ∧ ¬ Won S c.terms r.name c.much ∧ ¬ Shared S r c) ∨
    whyWaits S r = .missing ∧ (∃ n, Absent S r n) ∨
    whyWaits S r = .rests ∧ ∃ x, S.there x ∧ x.name ∈ r.needs ∧ ¬ Good S x ∧ ¬ Bad S x := by
  have made : r.WellMade := Classical.byContradiction fun no => nb (.unmade r no)
  have nl : ¬ Listed S r := fun l => ng (.settled r made l)
  have no : ∀ g, ¬ Against S r g := fun g is => nb (.ground r g nl is)
  unfold whyWaits
  by_cases c1 : S.clouded r
  · exact .inl ⟨by rw [ite_eq_left c1], c1⟩
  rw [ite_eq_right c1]
  by_cases c2 : ∃ x, Takes S r x ∧ ¬ S.may r x
  · refine .inr (.inl ⟨by rw [ite_eq_left c2], ?_⟩)
    obtain ⟨x, t, m⟩ := c2; exact ⟨x, t, m, fun o => no .right ⟨x, t, o⟩⟩
  rw [ite_eq_right c2]
  by_cases c3 : ∃ c, r.claims = some c ∧ ¬ Won S c.terms r.name c.much ∧ ¬ Shared S r c
  · exact .inr (.inr (.inl ⟨by rw [ite_eq_left c3], c3⟩))
  rw [ite_eq_right c3]
  by_cases c4 : ∃ n, Absent S r n
  · exact .inr (.inr (.inr (.inl ⟨by rw [ite_eq_left c4], c4⟩)))
  rw [ite_eq_right c4]
  refine .inr (.inr (.inr (.inr ⟨rfl, Classical.byContradiction fun none_ => ?_⟩)))
  -- Then nothing at all is lacking.
  have untrue : ¬ Untrue S r := no .untrue
  have known : ∀ i ∈ r.ids, Knows S.there i := fun i mi => Classical.byContradiction fun nk => c4 ⟨i.act, fun x hx xn => ?_, .inr (.inl ⟨i, mi, rfl, nk⟩)⟩
  have level : Levelled S r := Classical.byContradiction fun nl => by
    obtain ⟨y, n, cl, ab, e⟩ := climb_ends r.line r rfl nl fun ra => untrue (.inr (.inl ra))
    exact c4 ⟨n, e, .inr (.inr ⟨y, cl, ab⟩)⟩
  have needs : ∀ n ∈ r.needs, ∃ x, S.there x ∧ x.name = n ∧ Good S x := fun n mn => Classical.byContradiction fun ne => by
    by_cases th : ∃ x, S.there x ∧ x.name = n
    · obtain ⟨x, hx, xn⟩ := th
      have gx : ∀ y, S.there y → y.name = x.name → ¬ Good S y := fun y hy yn g => ne ⟨y, hy, yn.trans xn, g⟩
      by_cases bx : Bad S x
      · exact nb (.rests r x nl (xn ▸ mn) hx bx gx)
      · exact none_ ⟨x, hx, xn ▸ mn, gx x hx rfl, bx⟩
    · exact c4 ⟨n, fun x hx xn => th ⟨x, hx, xn⟩, .inl mn⟩
  · classical
    let f : Name → Record := fun n => if m : n ∈ r.needs then (needs n m).choose else r
    have fn : ∀ n, n ∈ r.needs → S.there (f n) ∧ (f n).name = n ∧ Good S (f n) := fun n m => by show S.there (dite _ _ _) ∧ (dite _ _ _ : Record).name = n ∧ Good S (dite _ _ _); rw [dite_eq_left m]; exact (needs n m).choose_spec
    refine ng (.fit r made ⟨fun x t => Classical.byContradiction fun m => c2 ⟨x, t, m⟩, no, fun c cl => Classical.byContradiction fun w => c3 ⟨c, cl, fun x => w (.inl x), fun x => w (.inr x)⟩⟩ c1 known level f
      (fun n m => ⟨(fn n m).1, (fn n m).2.1⟩) fun n m => (fn n m).2.2)
  · have e : x.effects[i.nth]? = none := Classical.byContradiction fun ne => by
      obtain ⟨e, he⟩ := Option.ne_none_iff_exists'.mp ne
      exact nk ⟨x, hx, i.nth, e, he, .inl (by rw [xn])⟩
    exact untrue (.inr (.inr (.inl ⟨i, mi, x, hx, xn, e⟩)))
end Ecrdt.One
