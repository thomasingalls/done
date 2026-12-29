import Spec
import Core
import Shape
/-! One library that keeps many of the lines at once, for any lawful way of deciding, any kinds of data and any lawful places.

    It answers by the meaning itself, keeps every message that ever came and tidies up nothing. So it shows that these lines do not contradict each other, and nothing about how a library
    could be built. It signs nothing for its owner (`ask`), so the lines about that are only stated. -/
namespace Ecrdt.One
open Classical in
/-- One right answer about conditions, the same for whoever holds the same acts. What is settled stands in any case. -/
noncomputable def standing_ (S : Stage) : Record → Prop := fun r => Listed S r ∨ Classical.epsilon (Judged (Stops S) (Rests S) (Fit S)) r
open Classical in
/-- A word counts if whoever decides says so. About everything else the definitions decide. -/
noncomputable def answer (S : Stage) (r : Record) : Verdict :=
  if r.isWord then (if S.says r then .accepted else .waiting .noPermissionYet) else if Bad S r then .refused .form else if Good S r then if standing_ S r then .accepted else .refused .condition else if S.clouded r then .waiting .newer else .waiting .missing
noncomputable def isSo (P : Prop) : Bool := @decide P (Classical.propDecidable P)
theorem so_iff {P : Prop} : isSo P = true ↔ P := @decide_eq_true_iff P (Classical.propDecidable P)
open Classical in
noncomputable def pick {A : Type} (P : A → Prop) : Option A := if h : ∃ x, P x then some h.choose else none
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
noncomputable def awaited (h : List Fact) (m : Message) : List Name := m.names.filter fun n => decide (∀ r, Here h r → r.name ≠ n)

open Classical in
/-- What becomes of one thing that a record did. -/
noncomputable def fateAt (S : Stage) (c : Scene) (r : Record) (n : Nat) (e : Effect) : Fate :=
  if Did c r n e ∧ ∀ i ∈ e.does.on, There K c i then .works
  else if (answer S r).isWaiting = true ∨ ∃ i ∈ e.does.on, ¬ Knows c.there i ∨ ∃ x, Source c.there i x ∧ (answer S x).isWaiting = true then .notYet
  else .nothing (pick fun i => i ∈ e.does.on ∧ ¬ There K c i)
/-- Who made it, by which agent, and who brought it. -/
def Credit (c : Scene) (i : Id) (x : Who × Option Nat × Option Who) : Prop := ∃ m r n e, Makes K c m ∧ m.item = i ∧ m.at_ = ⟨r.name, n⟩ ∧ c.there r ∧ r.effects[n]? = some e ∧
  ((∃ k sp ls, e.does = .make k sp ls ∧ x = (r.who, r.run, none)) ∨ ∃ b sp, e.does = .bring b sp ∧ b.id = i ∧ Did c r n e ∧ x = (b.maker, b.run, some r.who))
def comes_ (s : Owner × List Event) (e : Event) : Owner × List Event := (s.1, s.2 ++ [e])
noncomputable def asMeant : Library where
  State := Owner × List Event
  new me := (me, [])
  step := comes_
  verdict s r := answer (stage a (held a s.1 (remembers s.2)) r.part) r
  final s r := isSo (Firm (stage a (held a s.1 (remembers s.2)) r.part) r)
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
  shut s := let h := held a s.1 (remembers s.2); (mail (remembers s.2)).map fun m => (m.by_, awaited h m)
  opens s m := isSo (Opens a (s.1.key :: typedKeys (remembers s.2)) (held a s.1 (remembers s.2)) m)
  may s w p x := isSo (a.now (held a s.1 (remembers s.2)) w p x)
  sealsTo s p d w := isSo (a.now (held a s.1 (remembers s.2)) w p .read ∧ a.acts (held a s.1 (remembers s.2)) w d)
  everRead _ _ _ := false
  unconfirmed _ _ := []
  room _ _ _ := 0
  ask _ _ _ _ := .no .noPermissionYet
  answered s n := if s.2.any fun | .asks _ m _ _ => m == n | _ => false then some (.no .noPermissionYet) else none
  tells _ := []
  changes _ _ := []
  log _ _ := []
  drafts _ := []
  lives s p := (held a s.1 (remembers s.2)).filterMap fun | .live d q c => if q = p then some (d, c) else none | _ => none
  sent _ := []
  gives s w := gives_ K a o (held a s.1 (remembers s.2)) w
  copy s := { to := [0], facts := held a s.1 (remembers s.2) }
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
theorem answer_act {S : Stage} {r : Record} (act : ¬ r.isWord) : answer S r = if Bad S r then .refused .form else if Good S r then if standing_ S r then .accepted else .refused .condition else
    if S.clouded r then .waiting .newer else .waiting .missing := ite_eq_right act
theorem answer_yes {S : Stage} {r : Record} (act : ¬ r.isWord) (x : answer S r = .accepted) : Good S r ∧ standing_ S r := by
  unfold answer at x; rw [ite_eq_right act] at x; repeat' split at x
  all_goals first | exact ⟨‹_›, ‹_›⟩ | cases x
theorem answer_good {S : Stage} {r : Record} (g : Good S r) : answer S r = .accepted ∧ standing_ S r ∨ answer S r = .refused .condition ∧ ¬ standing_ S r := by
  have act : ¬ r.isWord := by cases g <;> exact Record.WellMade.acts ‹_›
  unfold answer; rw [ite_eq_right act, ite_eq_right fun b => not_both b g, ite_eq_left g]; split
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
theorem right_one {h : List Fact} (g : Grounded h) (p : Part) : let S := stage a h p; Judged (Stops S) (Rests S) (Fit S) (Classical.epsilon (Judged (Stops S) (Rests S) (Fit S))) := by
  intro S
  obtain ⟨time, t⟩ := g; obtain ⟨l, is⟩ := fits (a := a) h p
  -- Only acts of the part are asked about.
  have ⟨s, j⟩ := judged (Stops S) (fun e n => Fit S e ∧ Rests S e n) (fun r => time r.name) l (needs_back t) (fun m x => x.2.2.1 rfl) (Fit S) is fun _ _ _ x => x.2.2.1
  refine Classical.epsilon_spec (p := Judged (Stops S) (Rests S) (Fit S)) ⟨s, fun e he => ?_⟩
  have ⟨yes, no⟩ := j e he
  refine ⟨fun h => ⟨(yes h).1, fun n hn => (yes h).2 n ⟨he, hn⟩⟩, fun h => (no h).imp (fun ⟨x, sx, r, q⟩ => ⟨x, sx, r, q.imp id fun ⟨b, c⟩ => ⟨?_, ?_⟩⟩) fun ⟨n, x, y, z⟩ => ⟨n, x, y.2, z⟩⟩
  · exact leads_mono (fun _ _ ⟨x, y⟩ => ⟨x, y.imp id And.right⟩) b
  · exact leads_mono (fun _ _ ⟨x, y⟩ => ⟨x, y.imp id And.right⟩) c
/-- Nothing stops what is settled, and it needs nothing. -/
theorem settled_free {S : Stage} {x e : Record} (l : Listed S e) : ¬ Leads (Stops S) (Rests S) (Fit S) x e := by
  intro t; cases t with | single s => exact s.2.elim (fun s => s.1 l) fun s => s.1 l | tail _ s => exact s.2.elim (fun s => s.1 l) fun s => s.1 l
theorem right_answer {h : List Fact} (g : Grounded h) (p : Part) : let S := stage a h p; Judged (Stops S) (Rests S) (Fit S) (standing_ S) := by
  intro S
  have j := right_one (a := a) g p
  have same : ∀ e, Fit S e → (standing_ S e ↔ Classical.epsilon (Judged (Stops S) (Rests S) (Fit S)) e) := fun e he =>
    ⟨fun x => x.elim (fun l => Classical.byContradiction fun no => by
      rcases (j e he).2 no with ⟨_, _, _, s | ⟨b, _⟩⟩ | ⟨_, _, s, _⟩
      · exact s.1 l
      · exact settled_free l b
      · exact s.1 l) id, .inr⟩
  intro e he
  rw [same e he]
  refine ⟨fun h => ⟨fun x hx sx => by rw [same x hx]; exact ((j e he).1 h).1 x hx sx, fun n hn => ⟨(((j e he).1 h).2 n hn).1, .inr (((j e he).1 h).2 n hn).2⟩⟩, fun h => ?_⟩
  exact ((j e he).2 h).imp (fun ⟨x, hx, sx, r⟩ => ⟨x, hx, .inr sx, r⟩) fun ⟨n, hn, r, no⟩ => ⟨n, hn, r, by rw [same n hn]; exact no⟩
end Ecrdt.One
