import Carry
import Laws
/-! **The answers that the whole library gets, as a program.** `Runs` works out who manages in the words of the rule. Here the same program is asked what the interface asks (`Deciding`), about records as they are, for whatever an application chose: who may do something now, whether
    this record counts, whether somebody's place is open, and whose the document may be. Each answer is proved to be the one of `equal`. So the stories in `Played` are results.

    It tries every order of what is not fixed yet, and is meant for small histories. -/
namespace Ecrdt.One.Equals
open Ecrdt.Equal (Signed Point Goes Next Ends Live Carried Mirror Img)
open Ecrdt.Equal.Runs (Said Rep)
open Choice
namespace Ask
section
variable (c : Choice) (rows : List Record) (p : Part)

/-- What is here. -/
def here : List Fact := rows.map .record
/-- What it leaves standing of what another did in this part. -/
def leaves (n m : Record) : Bool := n.stays.contains m.name || rows.any fun d => d.part == p && n.stays.contains d.name && match d.body with | .says (.stop w .manage l) => w == m.who && l.contains m.name | _ => false
def heeds (n m : Record) : Bool := n.heard.contains m.name || n.honours.contains m.name
def spares (n m : Record) : Bool := n.name == m.name || leaves rows p n m && (!heeds m n || heeds n m)
/-- A record as the program reads it. An act that this lets stand counts as heard of. That matters for nothing else. -/
def said (r : Record) : Said :=
  { name := r.name, by_ := r.who, does := r.managers, heard := r.heard ++ r.honours ++ (rows.filter fun m => m.managers == .nothing && spares rows p r m).map (·.name), leaves := (rows.filter fun m => !spares rows p r m).map (·.name), own := r.run == none }
def how : Ecrdt.Equal.Choice := ⟨c.takes, c.owner⟩
def list : List Record := rows.filter (·.part == c.list p)
/-- The last roll that is fixed, and those that can come out from there. -/
def rolls : Ecrdt.Equal.Runs.Roll × List Ecrdt.Equal.Runs.Roll :=
  let a := (list c rows p).map (said rows p); let (done, r) := Ecrdt.Equal.Runs.go (how c) a a.length [] (Ecrdt.Equal.Runs.start (how c) c.first)
  (r, Ecrdt.Equal.Runs.ends (how c) r (Ecrdt.Equal.Runs.live a done r))
def yes (P : Ecrdt.Equal.Runs.Roll → Bool) : Bool := let (r, es) := rolls c rows p; es.any P && (es.all P || P r)
def maybe (P : Ecrdt.Equal.Runs.Roll → Bool) : Bool := (rolls c rows p).2.any P
/-- A permission that counts, and that had heard of every ending which counts. -/
def gives_ (w : Who) (x : Right) (e : Ecrdt.Equal.Runs.Roll) (covers : Record → List Name → Bool) (honours : List Name → Bool) : Bool :=
  rows.any fun g => g.part == p && e.kept (said rows p g) && match g.body with
    | .says (.give v y t _) => v == w && y == x && covers g t && rows.all fun d => !(d.part == p && e.kept (said rows p d)) || match d.body with | .says (.stop v y l) => !(v == w && y == x) || (g == d || heeds g d) || honours l | _ => true
    | _ => false
/-- They have this right from now on. -/
def now (w : Who) : Right → Bool
  | .manage => yes c rows p (·.has.contains w) || !((rolls c rows p).2.flatMap (·.has)).any (fun v => yes c rows p (·.has.contains v)) && maybe c rows p (·.has.contains w)
  | .settle => c.settlers.contains w
  | x => yes c rows p fun e => e.has.contains w || gives_ rows p w x e (fun _ _ => true) fun _ => false
/-- Whoever made this record had this right for it. -/
def may (r : Record) : Right → Bool
  | .manage => yes c rows p (·.kept (said rows p r))
  | .settle => c.settlers.contains r.who
  | x => yes c rows p fun e => e.kept (said rows p r) || gives_ rows p r.who x e (fun g t => r.under.contains g.name || t.contains r.name) (·.contains r.name)
/-- It is open whether they manage. -/
def disputed (w : Who) : Bool := maybe c rows p (·.has.contains w) && maybe c rows p fun e => !e.has.contains w
/-- Whose the document may be. -/
def owner (o : Option Who) : Bool := maybe c rows p (·.owner == o)
/-- Nothing is open about who manages, nor whose the document is. -/
def settled : Bool := let es := (rolls c rows p).2; (es.flatMap (·.has)).all (fun w => !disputed c rows p w) && es.all fun e => es.all fun d => e.owner == d.owner
/-- Everything that this program asks for: names are given once, whoever began the document is named once, all of it is for this document, and whoever lets a word about managers stand had heard of it. -/
def fine : Bool := decide (rows.map (·.name)).Nodup && decide c.first.Nodup && rows.all (·.doc == home) && rows.all fun n => rows.all fun m => m.managers == .nothing || !spares rows p n m || n.name == m.name || heeds n m
end

variable {c : Choice} {rows : List Record} {p : Part}
theorem here_iff (d : ∀ r ∈ rows, r.doc = home) {r : Record} : Here (here rows) r ↔ r ∈ rows :=
  ⟨fun x => by obtain ⟨_, m, e⟩ := List.mem_map.mp x.1; cases e; exact m, fun m => ⟨List.mem_map.mpr ⟨r, m, rfl⟩, d r m⟩⟩
theorem heeds_iff {n m : Record} : heeds n m = true ↔ n.heeds m := by unfold heeds Record.heeds; simp
section
variable (F : fine c rows p = true)
include F
theorem fine_iff : (rows.map (·.name)).Nodup ∧ c.first.Nodup ∧ (∀ r ∈ rows, r.doc = home) ∧ ∀ n ∈ rows, ∀ m ∈ rows, m.managers ≠ .nothing → spares rows p n m = true → n.name = m.name ∨ n.heeds m := by
  unfold fine at F
  simp only [Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true, beq_iff_eq, Bool.or_eq_true, Bool.not_eq_true'] at F
  refine ⟨F.1.1.1, F.1.1.2, F.1.2, fun n mn m mm d s => ?_⟩
  rcases F.2 n mn m mm with ((e | e) | e) | e
  · exact absurd e d
  · rw [e] at s; cases s
  · exact .inl e
  · exact .inr (heeds_iff.mp e)
theorem one_name {a b : Record} (ma : a ∈ rows) (mb : b ∈ rows) (e : a.name = b.name) : a = b := by
  have go : ∀ {l : List Record}, (l.map (·.name)).Nodup → a ∈ l → b ∈ l → a = b := fun {l} => by
    induction l with
    | nil => exact fun _ m => nomatch m
    | cons x l ih =>
      intro nd ma mb; have ⟨n1, n2⟩ := List.nodup_cons.mp nd
      rcases List.mem_cons.mp ma with ea | ma <;> rcases List.mem_cons.mp mb with eb | mb
      · exact ea.trans eb.symm
      · exact absurd (ea ▸ List.mem_map.mpr ⟨b, mb, e.symm⟩) n1
      · exact absurd (eb ▸ List.mem_map.mpr ⟨a, ma, e⟩) n1
      · exact ih n2 ma mb
  exact go (fine_iff F).1 ma mb
theorem at_iff {q : Part} {r : Record} : At (here rows) q r ↔ r ∈ rows ∧ r.part = q := and_congr (here_iff (fine_iff F).2.2.1) .rfl
theorem leaves_iff {n m : Record} : leaves rows p n m = true ↔ Leaves (At (here rows) p) n m := by
  unfold leaves Leaves
  rw [Bool.or_eq_true, List.contains_iff_mem, List.any_eq_true]
  refine or_congr .rfl ⟨fun ⟨d, md, h⟩ => ?_, fun ⟨d, l, a, i, b, ml⟩ => ⟨d, ((at_iff F).mp a).1, ?_⟩⟩
  · simp only [Bool.and_eq_true, beq_iff_eq, List.contains_iff_mem] at h
    obtain ⟨⟨dp, i⟩, b⟩ := h
    split at b
    · rename_i w l b'; simp only [Bool.and_eq_true, beq_iff_eq, List.contains_iff_mem] at b
      exact ⟨d, l, (at_iff F).mpr ⟨md, dp⟩, i, by rw [b', b.1], b.2⟩
    · cases b
  · simp only [Bool.and_eq_true, beq_iff_eq, List.contains_iff_mem]
    exact ⟨⟨((at_iff F).mp a).2, i⟩, by rw [b]; simp [ml]⟩
theorem spares_iff {n m : Record} (mn : n ∈ rows) (mm : m ∈ rows) : spares rows p n m = true ↔ (signed c (At (here rows) p)).spares n m := by
  show _ ↔ n = m ∨ Leaves (At (here rows) p) n m ∧ ((m = n ∨ m.heeds n) → n = m ∨ n.heeds m)
  unfold spares
  rw [Bool.or_eq_true, beq_iff_eq, Bool.and_eq_true, leaves_iff F, Bool.or_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, heeds_iff, heeds_iff]
  constructor
  · exact fun h => h.imp (one_name F mn mm) fun ⟨a, b⟩ => ⟨a, fun k => k.elim (fun e => .inl e.symm) fun k => .inr (b.resolve_left fun n => n k)⟩
  · rintro (e | ⟨a, b⟩)
    · exact .inl (congrArg _ e)
    · exact (Classical.em (m.heeds n)).elim (fun k => (b (.inr k)).imp (congrArg _) fun z => ⟨a, .inr z⟩) fun k => .inr ⟨a, .inl k⟩
/-- The program reads the same history. -/
theorem carried : Carried (signed c (At (here rows) p)) (Ecrdt.Equal.Runs.signed (how c)) (At (here rows) (c.list p)) (· ∈ rows) (said rows p) := by
  have inn : ∀ {n m : Record} {l : List Record}, m ∈ rows → (∀ x ∈ l, x ∈ rows) → (m.name ∈ l.map (·.name) ↔ m ∈ l) := fun {_ m l} mm sub =>
    ⟨fun h => by obtain ⟨x, mx, e⟩ := List.mem_map.mp h; exact one_name F (sub x mx) mm e ▸ mx, fun h => List.mem_map.mpr ⟨m, h, rfl⟩⟩
  have kn : ∀ n ∈ rows, ∀ m ∈ rows, ((said rows p n).knows (said rows p m) = true ↔ (n = m ∨ n.heeds m) ∨ m.managers = .nothing ∧ spares rows p n m = true) := fun n mn m mm => by
    unfold Said.knows
    rw [Bool.or_eq_true, beq_iff_eq, List.contains_iff_mem]
    show m.name = n.name ∨ m.name ∈ n.heard ++ n.honours ++ _ ↔ _
    rw [List.mem_append, List.mem_append, inn (n := n) mm (fun x h => (List.mem_filter.mp h).1), List.mem_filter, Bool.and_eq_true, beq_iff_eq]
    constructor
    · rintro (e | k | k)
      · exact .inl (.inl (one_name F mm mn e).symm)
      · exact .inl (.inr k)
      · exact .inr k.2
    · rintro ((e | k) | k)
      · exact .inl (by rw [e])
      · exact .inr (.inl k)
      · exact .inr (.inr ⟨mm, k⟩)
  refine ⟨fun n a => ((at_iff F).mp a).1, fun a b ma mb e => one_name F ((at_iff F).mp ma).1 ((at_iff F).mp mb).1 (congrArg Said.name e), rfl, rfl, fun _ _ => rfl, fun _ _ => rfl, fun n _ => ⟨eq_of_beq, fun (e : n.run = none) => by show (n.run == none) = true; rw [e]; rfl⟩, fun n m mn mm d => ?_, fun n m an mm _ => ?_⟩
  · refine (kn n mn m mm).trans ⟨fun h => h.resolve_right fun h => d h.1, .inl⟩
  · have mn := ((at_iff F).mp an).1
    rw [← spares_iff (c := c) F mn mm]
    show (said rows p n).spares (said rows p m) = true ↔ _
    unfold Said.spares
    rw [Bool.and_eq_true, kn n mn m mm, Bool.or_eq_true, beq_iff_eq, Bool.not_eq_true', ← Bool.not_eq_true, List.contains_iff_mem]
    show _ ∧ (m.name = n.name ∨ ¬ m.name ∈ (rows.filter fun m => !spares rows p n m).map (·.name)) ↔ _
    rw [inn (n := n) mm (fun x h => (List.mem_filter.mp h).1), List.mem_filter, Bool.not_eq_true', ← Bool.not_eq_true]
    constructor
    · rintro ⟨_, e | no⟩
      · rw [one_name F mm mn e]; unfold spares; simp
      · exact Classical.byContradiction fun s => no ⟨mm, s⟩
    · intro s
      refine ⟨?_, .inr fun z => z.2 s⟩
      by_cases d : m.managers = .nothing
      · exact .inr ⟨d, s⟩
      · exact .inl (((fine_iff F).2.2.2 n mn m mm d s).imp (one_name F mn mm) id)
/-- What is asked of the roll of the program is asked of the one of the rule. -/
def Reads (rows : List Record) (p : Part) (P : Ecrdt.Equal.Roll Record → Prop) (Q : Ecrdt.Equal.Runs.Roll → Bool) : Prop :=
  ∀ e E q, Mirror (fun r => At (here rows) (c.list p) r) (· ∈ rows) (said rows p) e E → Rep q E → (P e ↔ Q q = true)
omit F in
/-- **Yes and perhaps are what the interface means by that.** -/
theorem ask_right (F : fine c rows p = true) {P : Ecrdt.Equal.Roll Record → Prop} {Q : Ecrdt.Equal.Runs.Roll → Bool} (same : Reads (c := c) rows p P Q) : (c.Yes (here rows) p P ↔ yes c rows p Q = true) ∧ (c.Maybe (here rows) p P ↔ maybe c rows p Q = true) := by
  have C := carried F
  have f := fine_iff F
  let a := (list c rows p).map (said rows p)
  have ina : ∀ s, s ∈ a ↔ Img (said rows p) (At (here rows) (c.list p)) s := fun s => by
    simp only [a, list, List.mem_map, List.mem_filter, beq_iff_eq]; exact exists_congr fun r => and_congr_left fun _ => (at_iff F).symm
  have nda : a.Nodup := by
    have h : (list c rows p).Pairwise fun a b => a.name ≠ b.name := (List.pairwise_map.mp f.1).sublist List.filter_sublist
    exact List.pairwise_map.mpr (h.imp fun n e => n (congrArg Said.name e))
  obtain ⟨t, g, stop, rep, to, fro⟩ := Ecrdt.Equal.Runs.last_right (ch := how c) nda f.2.1
  have A : (fun s => s ∈ a) = Img (said rows p) (At (here rows) (c.list p)) := funext fun s => propext (ina s)
  rw [show (Ecrdt.Equal.Runs.w (how c)) = Ecrdt.Equal.Runs.signed (how c) from rfl, A] at g stop to fro
  have ⟨_, back⟩ := Ecrdt.Equal.same_last C (Ecrdt.Equal.same_start C (· ∈ c.first))
  obtain ⟨t0, l0, M⟩ := back t ⟨g, stop⟩
  have ⟨e1, e2⟩ := Ecrdt.Equal.same_ends C M
  have l0 : c.Last (here rows) p t0 := l0
  have rolls_ : rolls c rows p = ((Ecrdt.Equal.Runs.go (how c) a a.length [] (Ecrdt.Equal.Runs.start (how c) c.first)).2, Ecrdt.Equal.Runs.ends (how c) (Ecrdt.Equal.Runs.go (how c) a a.length [] (Ecrdt.Equal.Runs.start (how c) c.first)).2
      (Ecrdt.Equal.Runs.live a (Ecrdt.Equal.Runs.go (how c) a a.length [] (Ecrdt.Equal.Runs.start (how c) c.first)).1 (Ecrdt.Equal.Runs.go (how c) a a.length [] (Ecrdt.Equal.Runs.start (how c) c.first)).2)) := rfl
  have some_ : (∃ e, c.End (here rows) p t0 e ∧ P e) ↔ (rolls c rows p).2.any Q = true := by
    rw [List.any_eq_true, rolls_]
    exact ⟨fun ⟨e, x, y⟩ => let ⟨E, x', m⟩ := e1 e x; let ⟨q, mq, r⟩ := to E x'; ⟨q, mq, (same e E q m r).mp y⟩, fun ⟨q, mq, y⟩ => let ⟨E, x', r⟩ := fro q mq; let ⟨e, x, m⟩ := e2 E x'; ⟨e, x, (same e E q m r).mpr y⟩⟩
  have all_ : (∀ e, c.End (here rows) p t0 e → P e) ↔ (rolls c rows p).2.all Q = true := by
    rw [List.all_eq_true, rolls_]
    exact ⟨fun h q mq => let ⟨E, x', r⟩ := fro q mq; let ⟨e, x, m⟩ := e2 E x'; (same e E q m r).mp (h e x), fun h e x => let ⟨E, x', m⟩ := e1 e x; let ⟨q, mq, r⟩ := to E x'; (same e E q m r).mpr (h q mq)⟩
  have at0 : P t0.roll ↔ Q (rolls c rows p).1 = true := same _ _ _ M.roll rep
  constructor
  · unfold yes; dsimp only
    rw [Bool.and_eq_true, Bool.or_eq_true, ← some_, ← all_, ← at0]
    exact ⟨fun ⟨t, l, x⟩ => last_one l l0 ▸ x, fun x => ⟨t0, l0, x⟩⟩
  · unfold maybe; rw [← some_]
    exact ⟨fun ⟨t, l, x⟩ => last_one l l0 ▸ x, fun x => ⟨t0, l0, x⟩⟩
omit F in
theorem reads_has (w : Who) : Reads (c := c) rows p (·.has w) (·.has.contains w) := fun _ _ _ m r => by dsimp only; rw [m.has, r.has, List.contains_iff_mem]
omit F in
theorem reads_kept {r : Record} (mr : r ∈ rows) : Reads (c := c) rows p (·.kept r) (·.kept (said rows p r)) := fun _ _ _ m q => (m.kept r mr).trans (q.kept _)
omit F in
theorem reads_owner (o : Option Who) : Reads (c := c) rows p (fun e => ∀ v, e.owner v ↔ o = some v) (·.owner == o) := fun _ _ q m r => by
  dsimp only; rw [m.owner, beq_iff_eq]; simp only [r.owner]
  cases h : q.owner with
  | none => cases o with | none => simp | some u => exact ⟨fun x => (nomatch (x u).mpr rfl), nofun⟩
  | some v => exact ⟨fun x => ((x v).mp rfl).symm, fun e v => by rw [e]⟩
/-- **Whether somebody's place is open.** -/
theorem disputed_right (w : Who) : (equal c).open_ (here rows) w p .manage ↔ disputed c rows p w = true := by
  show (_ ∧ c.Maybe _ _ _ ∧ ¬ (c.Maybe _ _ _ ∧ ¬ c.Maybe _ _ _)) ↔ _
  have a := (ask_right F (reads_has w)).2
  have b := (ask_right F (P := fun e => ¬ e.has w) (Q := fun e => !e.has.contains w) fun e E q m r => by have := reads_has (c := c) w e E q m r; dsimp only at this ⊢; rw [this]; simp).2
  unfold disputed; rw [Bool.and_eq_true, ← a, ← b]
  exact ⟨fun ⟨_, x, y⟩ => ⟨x, Classical.byContradiction fun n => y ⟨x, n⟩⟩, fun ⟨x, y⟩ => ⟨nofun, x, fun z => z.2 y⟩⟩
/-- **Whose the document may be.** -/
theorem owner_right (o : Option Who) : (equal c).owner (here rows) p o ↔ owner c rows p o = true := (ask_right F (reads_owner o)).2
/-- **Whether nothing is open.** -/
theorem settled_right (h : settled c rows p = true) : (equal c).Undisputed (here rows) p := by
  unfold settled at h; dsimp only at h; rw [Bool.and_eq_true, List.all_eq_true, List.all_eq_true] at h
  refine ⟨fun w o => ?_, fun o o' a b => ?_⟩
  · have o := (disputed_right F w).mp o
    have m : maybe c rows p (·.has.contains w) = true := by unfold disputed at o; rw [Bool.and_eq_true] at o; exact o.1
    unfold maybe at m; rw [List.any_eq_true] at m
    obtain ⟨q, mq, i⟩ := m
    have := h.1 w (List.mem_flatMap.mpr ⟨q, mq, List.contains_iff_mem.mp i⟩)
    rw [o] at this; cases this
  · have a := (owner_right F o).mp a; have b := (owner_right F o').mp b
    unfold owner maybe at a b; rw [List.any_eq_true] at a b
    obtain ⟨d, md, ed⟩ := a; obtain ⟨e, me, ee⟩ := b
    have := h.2 d md; rw [List.all_eq_true] at this
    rw [← beq_iff_eq.mp ed, ← beq_iff_eq.mp ee]; exact beq_iff_eq.mp (this e me)
/-- **Who manages.** -/
theorem manages_right (ti : Timely (here rows)) (w : Who) : (equal c).now (here rows) w p .manage ↔ now c rows p w .manage = true := by
  show c.Yes _ _ _ ∨ (¬ ∃ v, c.Yes _ _ _) ∧ (c.Maybe _ _ _ ∨ ¬ c.Maybe _ _ _ ∧ _) ↔ _
  have y := fun v => (ask_right F (reads_has v)).1
  have ⟨t, e, l, x⟩ := exists_end c ti p
  unfold now; rw [Bool.or_eq_true, Bool.and_eq_true, ← y w, ← (ask_right F (reads_has w)).2, Bool.not_eq_true', ← Bool.not_eq_true, List.any_eq_true]
  refine or_congr .rfl (and_congr (not_congr ⟨fun ⟨v, h⟩ => ⟨v, ?_, (y v).mp h⟩, fun ⟨v, _, h⟩ => ⟨v, (y v).mpr h⟩⟩) ⟨fun h => h.resolve_right fun z => z.1 ⟨t, l, e, x, trivial⟩, .inl⟩)
  have := (ask_right F (reads_has v)).2.mp (yes_maybe h)
  unfold maybe at this; rw [List.any_eq_true] at this
  obtain ⟨q, mq, i⟩ := this; exact List.mem_flatMap.mpr ⟨q, mq, List.contains_iff_mem.mp i⟩
omit F in
/-- Whoever manages is on one of the lists. -/
theorem now_listed {w : Who} (h : now c rows p w .manage = true) : w ∈ (rolls c rows p).2.flatMap (·.has) := by
  have any : maybe c rows p (·.has.contains w) = true := by
    unfold now at h; rw [Bool.or_eq_true, Bool.and_eq_true] at h
    refine h.elim (fun h => ?_) And.right
    unfold yes at h; dsimp only at h; rw [Bool.and_eq_true] at h; exact h.1
  unfold maybe at any; rw [List.any_eq_true] at any
  obtain ⟨q, mq, i⟩ := any; exact List.mem_flatMap.mpr ⟨q, mq, List.contains_iff_mem.mp i⟩
omit F in
theorem gives_right (F : fine c rows p = true) {w : Who} {x : Right} {cov : Record → List Name → Prop} {covb : Record → List Name → Bool} {hon : List Name → Prop} {honb : List Name → Bool} (hc : ∀ g t, cov g t ↔ covb g t = true) (hh : ∀ l, hon l ↔ honb l = true) :
    Reads (c := c) rows p (fun e => ∃ g t, Gives (At (here rows) p) e w x g t ∧ cov g t ∧ ∀ d l, Stops (At (here rows) p) e w x d l → (g = d ∨ g.heeds d) ∨ hon l) fun e => gives_ rows p w x e covb honb := by
  intro e E q m r
  have k : ∀ {n}, n ∈ rows → (e.kept n ↔ q.kept (said rows p n) = true) := fun mn => reads_kept (c := c) mn e E q m r
  unfold gives_; rw [List.any_eq_true]
  constructor
  · rintro ⟨g, t, ⟨a, kg, l, b⟩, cv, all⟩
    have ⟨mg, gp⟩ := (at_iff F).mp a
    refine ⟨g, mg, ?_⟩
    rw [Bool.and_eq_true, Bool.and_eq_true, beq_iff_eq, b]
    refine ⟨⟨gp, (k mg).mp kg⟩, ?_⟩
    dsimp only; rw [Bool.and_eq_true, Bool.and_eq_true, Bool.and_eq_true, beq_iff_eq, beq_iff_eq, List.all_eq_true]
    refine ⟨⟨⟨rfl, rfl⟩, (hc g t).mp cv⟩, fun d md => ?_⟩
    rw [Bool.or_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, Bool.and_eq_true, beq_iff_eq]
    by_cases s : d.part = p ∧ q.kept (said rows p d) = true
    · refine .inr ?_
      split
      · rename_i v y l' b'
        rw [Bool.or_eq_true, Bool.or_eq_true, Bool.or_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, Bool.and_eq_true, beq_iff_eq, beq_iff_eq, beq_iff_eq, heeds_iff, ← hh]
        by_cases z : v = w ∧ y = x
        · obtain ⟨rfl, rfl⟩ := z
          exact (all d l' ⟨(at_iff F).mpr ⟨md, s.1⟩, (k md).mpr s.2, b'⟩).imp .inr id
        · exact .inl (.inl z)
      · rfl
    · exact .inl s
  · rintro ⟨g, mg, h⟩
    rw [Bool.and_eq_true, Bool.and_eq_true, beq_iff_eq] at h
    obtain ⟨⟨gp, kg⟩, h⟩ := h
    split at h
    · rename_i v y t l b
      rw [Bool.and_eq_true, Bool.and_eq_true, Bool.and_eq_true, beq_iff_eq, beq_iff_eq, List.all_eq_true] at h
      obtain ⟨⟨⟨rfl, rfl⟩, cv⟩, all⟩ := h
      refine ⟨g, t, ⟨(at_iff F).mpr ⟨mg, gp⟩, (k mg).mpr kg, l, b⟩, (hc g t).mpr cv, fun d l' ⟨a, kd, b'⟩ => ?_⟩
      have ⟨md, dp⟩ := (at_iff F).mp a
      have h := all d md
      rw [Bool.or_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, Bool.and_eq_true, beq_iff_eq] at h
      have h := h.resolve_left fun n => n ⟨dp, (k md).mp kd⟩
      rw [b'] at h; dsimp only at h
      rw [Bool.or_eq_true, Bool.or_eq_true, Bool.or_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, Bool.and_eq_true, beq_iff_eq, beq_iff_eq, beq_iff_eq, heeds_iff, ← hh] at h
      exact h.imp (fun h => h.resolve_left fun n => n ⟨rfl, rfl⟩) id
    · cases h
/-- **Every other right**, of somebody. -/
theorem now_right {x : Right} (n : x ≠ .manage) (w : Who) : (equal c).now (here rows) w p x ↔ now c rows p w x = true := by
  have main : ∀ {x}, c.Yes (here rows) p (fun e => e.has w ∨ ∃ g t, Gives (At (here rows) p) e w x g t ∧ ∀ d l, Stops (At (here rows) p) e w x d l → g = d ∨ g.heeds d) ↔ yes c rows p (fun e => e.has.contains w || gives_ rows p w x e (fun _ _ => true) fun _ => false) = true := fun {x} =>
    (ask_right F fun e E q m r => by
      have a := reads_has (c := c) w e E q m r
      have b := gives_right (w := w) (x := x) F (cov := fun _ _ => True) (covb := fun _ _ => true) (hon := fun _ => False) (honb := fun _ => false) (fun _ _ => ⟨fun _ => rfl, fun _ => trivial⟩) (fun _ => ⟨False.elim, fun e => nomatch e⟩) e E q m r
      dsimp only at a b ⊢; simp only [true_and, or_false] at b
      rw [Bool.or_eq_true, ← a, ← b]).1
  cases x <;> first | exact absurd rfl n | exact List.contains_iff_mem.symm | exact main
/-- **And whether this record counts**, for each right. -/
theorem may_right {r : Record} (mr : r ∈ rows) (rp : r.part = p) (x : Right) : (equal c).may (here rows) r x ↔ may c rows p r x = true := by
  subst rp
  have main : ∀ {x}, c.Yes (here rows) r.part (fun e => e.kept r ∨ ∃ g t, Gives (At (here rows) r.part) e r.who x g t ∧ (g.name ∈ r.under ∨ r.name ∈ t) ∧ ∀ d l, Stops (At (here rows) r.part) e r.who x d l → (g = d ∨ g.heeds d) ∨ r.name ∈ l) ↔
      yes c rows r.part (fun e => e.kept (said rows r.part r) || gives_ rows r.part r.who x e (fun g t => r.under.contains g.name || t.contains r.name) (·.contains r.name)) = true := fun {x} =>
    (ask_right F fun e E q m z => by
      rw [Bool.or_eq_true, ← reads_kept (c := c) mr e E q m z, ← gives_right F (cov := fun g t => g.name ∈ r.under ∨ r.name ∈ t) (hon := fun l => r.name ∈ l) (fun _ _ => by simp) (fun _ => by simp) e E q m z]).1
  cases x <;> first | exact (ask_right F (reads_kept mr)).1 | exact List.contains_iff_mem.symm | exact main
end
end Ask
end Ecrdt.One.Equals
