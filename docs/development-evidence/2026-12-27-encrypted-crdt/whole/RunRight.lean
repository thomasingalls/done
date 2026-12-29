import Run
import RanksSure
import Meant
/-! **The judge of `Run` answers what the definitions say**, for every history whatever: also where two records have one name, or name each other in a circle.

    The way to it: whatever is found in rounds is exactly what has a way to it (`mem_found`, `found_only`). A desk that holds what a stage says (`Desk.Is`) answers each question of `Counts` as the definition does,
    one theorem for each. Then the verdict is `answer`, with its reason (`judge_is`). And for the managers of today the desk does hold what `ranks` says (`desk_right`). What it comes to stands at the end.

    Nothing here is a proof about how long it takes, but that it ends: every function in `Run` goes by the length of a list. -/
namespace Ecrdt.One

/-! ## Rounds -/

section
variable {A : Type}
theorem filter_back {p q : A → Bool} : ∀ l : List A, (∀ x ∈ l, p x = true → q x = true) → (l.filter q).length ≤ (l.filter p).length → ∀ x ∈ l, q x = true → p x = true
  | [], _, _ => by simp
  | a :: l, up, e => by
    have le : (l.filter p).length ≤ (l.filter q).length := by
      rw [← List.countP_eq_length_filter, ← List.countP_eq_length_filter]; exact List.countP_mono_left fun x m => up x (.tail _ m)
    have ha := up a (.head _)
    have rest : (l.filter q).length ≤ (l.filter p).length ∧ (q a = true → p a = true) := by
      cases hp : p a <;> cases hq : q a <;> simp_all <;> omega
    intro x m qx
    rcases List.mem_cons.mp m with rfl | m
    · exact rest.2 qx
    · exact filter_back l (fun x m => up x (.tail _ m)) rest.1 x m qx

/-- What was found can only help to find more. -/
def Mono (step : List A → A → Bool) : Prop := ∀ g g', (∀ x ∈ g, x ∈ g') → ∀ x, step g x = true → step g' x = true
theorem more_closed {step : List A → A → Bool} (up : Mono step) (l : List A) : ∀ k g, (∃ p, g = l.filter p) → (∀ x ∈ g, step g x = true) → l.length ≤ k + g.length →
    ∀ x, x ∈ more_ step l k g ↔ x ∈ l ∧ step (more_ step l k g) x = true := by
  intro k; induction k with
  | zero =>
    rintro g ⟨p, rfl⟩ b c x
    refine ⟨fun m => ⟨(List.mem_filter.mp m).1, b x m⟩, fun ⟨m, _⟩ => List.mem_filter.mpr ⟨m, ?_⟩⟩
    exact filter_back (q := fun _ => true) l (fun _ _ _ => rfl) (Nat.le_trans (List.length_filter_le _ _) (by omega)) x m rfl
  | succ k ih =>
    rintro g ⟨p, rfl⟩ b c
    have bigger : ∀ x ∈ l.filter p, x ∈ l.filter (step (l.filter p)) := fun x m => List.mem_filter.mpr ⟨(List.mem_filter.mp m).1, b x m⟩
    have at_ : ∀ x ∈ l, p x = true → step (l.filter p) x = true := fun x m h => b x (List.mem_filter.mpr ⟨m, h⟩)
    unfold more_; dsimp only; split
    · rename_i e; intro x
      exact ⟨fun m => ⟨(List.mem_filter.mp m).1, b x m⟩, fun ⟨m, s⟩ => List.mem_filter.mpr ⟨m, filter_back l at_ (Nat.le_of_eq e) x m s⟩⟩
    · rename_i e
      have le : (l.filter p).length ≤ (l.filter (step (l.filter p))).length := by
        rw [← List.countP_eq_length_filter, ← List.countP_eq_length_filter]; exact List.countP_mono_left at_
      exact ih _ ⟨_, rfl⟩ (fun x m => up _ _ bigger x (List.mem_filter.mp m).2) (by omega)
/-- **The rounds end where nothing new follows any more.** -/
theorem mem_found {step : List A → A → Bool} (up : Mono step) (l : List A) (x : A) : x ∈ found step l ↔ x ∈ l ∧ step (found step l) x = true :=
  more_closed up l l.length [] ⟨fun _ => false, by simp⟩ (by simp) (by simp) x
/-- And nothing is found that has no way to it. -/
theorem found_only {step : List A → A → Bool} {l : List A} {P : A → Prop} (ok : ∀ g x, (∀ y ∈ g, y ∈ l ∧ P y) → x ∈ l → step g x = true → P x) {x : A} (m : x ∈ found step l) : P x := by
  have : ∀ k g, (∀ y ∈ g, y ∈ l ∧ P y) → ∀ y ∈ more_ step l k g, y ∈ l ∧ P y := by
    intro k; induction k with
    | zero => exact fun g h => h
    | succ k ih =>
      intro g h; unfold more_; dsimp only; split
      · exact h
      · exact ih _ fun y m => ⟨(List.mem_filter.mp m).1, ok g y h (List.mem_filter.mp m).1 (List.mem_filter.mp m).2⟩
  exact (this l.length [] (by simp) x m).2
theorem reached_iff {to_ : A → A → Bool} {l : List A} {x y : A} (ix : x ∈ l) : y ∈ reached to_ l x ↔ y ∈ l ∧ Relation.TransGen (fun a b => a ∈ l ∧ to_ a b = true) x y := by
  have up : Mono fun g y => to_ x y || g.any (to_ · y) := fun g g' s y h => by
    simp only [Bool.or_eq_true, List.any_eq_true] at h ⊢; exact h.imp id fun ⟨z, m, e⟩ => ⟨z, s z m, e⟩
  have eq := mem_found up l
  constructor
  · refine fun m => ⟨((eq y).mp m).1, found_only (P := Relation.TransGen (fun a b => a ∈ l ∧ to_ a b = true) x) (fun g y old my h => ?_) m⟩
    simp only [Bool.or_eq_true, List.any_eq_true] at h
    exact h.elim (fun h => .single ⟨ix, h⟩) fun ⟨z, m, e⟩ => .tail (old z m).2 ⟨(old z m).1, e⟩
  · rintro ⟨my, t⟩
    induction t with
    | single h => exact (eq _).mpr ⟨my, by simp [h.2]⟩
    | tail _ h ih => exact (eq _).mpr ⟨my, by simp only [Bool.or_eq_true, List.any_eq_true]; exact .inr ⟨_, ih h.1, h.2⟩⟩
theorem looks_has [BEq A] [LawfulBEq A] {l : List A} {f : A → List A} {x y : A} : (looks l f).has x y = true ↔ x ∈ l ∧ y ∈ f x := by
  simp only [Look_.has, looks, List.any_eq_true, List.mem_map, Bool.and_eq_true, beq_iff_eq, List.contains_iff_mem]
  exact ⟨fun ⟨_, ⟨z, m, rfl⟩, e, h⟩ => by cases e; exact ⟨m, h⟩, fun ⟨m, h⟩ => ⟨_, ⟨x, m, rfl⟩, rfl, h⟩⟩

theorem le_top (name : A → Nat) (l : List A) : ∀ x ∈ l, name x ≤ (l.map name).foldl max 0 := by
  have : ∀ (l : List Nat) (a : Nat), a ≤ l.foldl max a ∧ ∀ x ∈ l, x ≤ l.foldl max a := by
    intro l; induction l with
    | nil => simp
    | cons b l ih =>
      intro a; have ⟨h, k⟩ := ih (max a b); rw [List.foldl_cons]
      exact ⟨by omega, fun x m => (List.mem_cons.mp m).elim (fun e => by subst e; omega) (k x)⟩
  exact fun x m => (this _ 0).2 _ (List.mem_map_of_mem m)
theorem top_is (name : A → Nat) (l : List A) (ne : l ≠ []) : ∃ x ∈ l, name x = (l.map name).foldl max 0 := by
  have : ∀ (l : List Nat) (a : Nat), l.foldl max a = a ∨ l.foldl max a ∈ l := by
    intro l; induction l with
    | nil => simp
    | cons b l ih =>
      intro a; rw [List.foldl_cons]
      rcases ih (max a b) with h | h
      · rw [h]; rcases Nat.le_total a b with q | q
        · exact .inr (by rw [Nat.max_eq_right q]; exact .head _)
        · exact .inl (Nat.max_eq_left q)
      · exact .inr (.tail _ h)
  rcases this (l.map name) 0 with h | h
  · cases l with
    | nil => exact absurd rfl ne
    | cons a l => exact ⟨a, .head _, by have := le_top name (a :: l) a (.head _); omega⟩
  · obtain ⟨x, m, e⟩ := List.mem_map.mp h; exact ⟨x, m, e⟩
end

/-- What is written down is what is so. -/
structure Desk.Is (D : Desk) (S : Stage) : Prop where
  there : ∀ r, r ∈ D.there ↔ S.there r
  once_ : D.there.Nodup
  says : ∀ s, s ∈ D.says ↔ S.says s
  may : ∀ r x, D.may r x = true ↔ S.may r x
  out : ∀ r x, D.out r x = true ↔ S.out r x
  once : ∀ r, D.once r = true ↔ S.once r
  most : D.most = S.most
  clouded : ∀ r, D.clouded r = true ↔ S.clouded r
  never : ∀ r, r.isWord → (D.never r = true ↔ S.never r)

/-! ## Reading a record -/

theorem word_iff {r : Record} : r.word = true ↔ r.isWord := by unfold Record.word Record.isWord; cases h : r.body <;> simp
theorem word_not {r : Record} : r.word = false ↔ ¬ r.isWord := by rw [← word_iff, Bool.not_eq_true]
theorem mem_zipIdx' {l : List Effect} {e : Effect} {n : Nat} : (e, n) ∈ l.zipIdx ↔ l[n]? = some e := by rw [List.mem_zipIdx_iff_getElem?]
theorem any_effect {x : Record} {P : Effect × Nat → Bool} : x.effects.zipIdx.any P = true ↔ ∃ n e, x.effects[n]? = some e ∧ P (e, n) = true := by
  rw [List.any_eq_true]
  exact ⟨fun ⟨⟨e, n⟩, m, h⟩ => ⟨n, e, mem_zipIdx'.mp m, h⟩, fun ⟨n, e, m, h⟩ => ⟨(e, n), mem_zipIdx'.mpr m, h⟩⟩
theorem makes_iff {x : Record} {i : Id} : x.makes i = true ↔ ∃ (n : Nat) (e : Effect), x.effects[n]? = some e ∧ (i = ⟨x.name, n⟩ ∨ ∃ b at_, e.does = .bring b at_ ∧ i = b.id ∧ b.fits = true) := by
  unfold Record.makes; rw [any_effect]
  refine exists_congr fun n => exists_congr fun e => and_congr_right fun _ => ?_
  rw [Bool.or_eq_true, beq_iff_eq]; refine or_congr .rfl ?_
  cases h : e.does <;> simp
theorem maker_iff {x : Record} {i : Id} {w : Who} : w ∈ x.maker i ↔ ∃ k n e, x.effects[n]? = some e ∧
    ((∃ at_ l, e.does = .make k at_ l ∧ i = ⟨x.name, n⟩ ∧ w = x.who) ∨ ∃ b at_, e.does = .bring b at_ ∧ i = b.id ∧ w = b.maker ∧ k = b.kind ∧ b.fits = true) := by
  unfold Record.maker; rw [List.mem_filterMap]
  constructor
  · rintro ⟨⟨e, n⟩, m, h⟩; dsimp only at h
    split at h
    · split at h
      · cases h; exact ⟨_, n, e, mem_zipIdx'.mp m, .inl ⟨_, _, ‹_›, ‹_›, rfl⟩⟩
      · cases h
    · split at h
      · rename_i c; cases h; exact ⟨_, n, e, mem_zipIdx'.mp m, .inr ⟨_, _, ‹_›, c.1, rfl, rfl, c.2⟩⟩
      · cases h
    · cases h
  · rintro ⟨k, n, e, m, ⟨at_, l, d, rfl, rfl⟩ | ⟨b, at_, d, rfl, rfl, _, f⟩⟩
    · exact ⟨(e, n), mem_zipIdx'.mpr m, by simp [d]⟩
    · exact ⟨(e, n), mem_zipIdx'.mpr m, by simp [d, f]⟩
theorem broad_iff {s : Scope} : s.broad = true ↔ s.wide := by
  unfold Scope.broad Scope.wide
  cases s.within <;> cases s.between <;> cases s.alike <;> simp
theorem proper_iff {r : Record} : r.proper = true ↔ r.WellMade := by
  unfold Record.proper
  simp only [Bool.and_eq_true, beq_iff_eq, Bool.not_eq_true', word_not, List.all_eq_true, Bool.or_eq_true, List.isEmpty_iff]
  constructor
  · rintro ⟨⟨⟨a, b⟩, c⟩, d⟩
    refine ⟨a, b, fun e m b s h => by have := c e m; rw [h] at this; exact this, fun ⟨e, m, h⟩ => ?_⟩
    rcases d with d | ⟨⟨x, y⟩, z⟩
    · rw [← Bool.not_eq_true, List.any_eq_true] at d
      exact absurd ⟨e, m, by rw [Bool.or_eq_true]; exact h.imp (fun ⟨s, h⟩ => by rw [h]) id⟩ d
    · exact ⟨x, y, z⟩
  · intro w
    refine ⟨⟨⟨w.here, w.acts⟩, fun e m => ?_⟩, ?_⟩
    · split
      · exact w.fits e m _ _ ‹_›
      · rfl
    · by_cases h : ∃ e ∈ r.effects, (∃ s, e.does = .hide s) ∨ e.does.erases = true
      · have ⟨x, y, z⟩ := w.alone h; exact .inr ⟨⟨x, y⟩, z⟩
      · refine .inl ?_
        rw [← Bool.not_eq_true, List.any_eq_true]
        rintro ⟨e, m, c⟩; rw [Bool.or_eq_true] at c
        refine h ⟨e, m, c.imp (fun c => ?_) id⟩
        split at c
        · exact ⟨_, ‹_›⟩
        · cases c
theorem mem_rights (x : Right) : x ∈ rights := by cases x <;> simp [rights]
theorem mem_grounds (g : Ground) : g ∈ grounds := by cases g <;> simp [grounds]

section
variable {D : Desk} {S : Stage} (is : D.Is S)
include is
theorem any_there {P : Record → Bool} : D.there.any P = true ↔ ∃ x, S.there x ∧ P x = true := by
  rw [List.any_eq_true]; exact exists_congr fun x => and_congr_left' (is.there x)
theorem any_says {P : Record → Bool} : D.says.any P = true ↔ ∃ x, S.says x ∧ P x = true := by
  rw [List.any_eq_true]; exact exists_congr fun x => and_congr_left' (is.says x)
theorem all_says {P : Record → Bool} : D.says.all P = true ↔ ∀ x, S.says x → P x = true := by
  rw [List.all_eq_true]; exact forall_congr' fun x => imp_congr_left (is.says x)

/-! ## Rights -/

theorem knows_iff {i : Id} : D.knows i = true ↔ Knows S.there i := by
  unfold Desk.knows; rw [any_there is]; exact exists_congr fun x => and_congr_right fun _ => makes_iff
theorem other_iff {r : Record} {i : Id} : D.other r i = true ↔ Other S r i := by
  unfold Desk.other Other; rw [any_there is]
  simp only [Bool.or_eq_true, List.any_eq_true, bne_iff_ne, Bool.and_eq_true, beq_iff_eq, maker_iff, MadeBy]
  constructor
  · rintro ⟨x, t, ⟨w, ⟨k, n, e, m, h⟩, ne⟩ | h⟩
    · exact .inl ⟨w, k, ⟨x, n, e, t, m, h⟩, ne⟩
    · exact .inr ⟨x, t, h⟩
  · rintro (⟨w, k, ⟨x, n, e, t, m, h⟩, ne⟩ | ⟨x, t, h⟩)
    · exact ⟨x, t, .inl ⟨w, ⟨k, n, e, m, h⟩, ne⟩⟩
    · exact ⟨x, t, .inr h⟩
theorem writesOver_iff {r : Record} {e : Effect} : D.writesOver r e = true ↔ WritesOver S r e := by
  unfold Desk.writesOver WritesOver
  split
  · rename_i b k h
    simp only [Bool.or_eq_true, List.any_eq_true, other_iff is, Option.any_eq_true]
    exact ⟨fun h' => ⟨_, k, h, rfl, h'⟩, fun ⟨s, k', h', _, q⟩ => by rw [h] at h'; cases h'; exact q⟩
  · rename_i no
    exact ⟨fun h => absurd h (by simp), fun ⟨⟨b, sl⟩, k, h, e, _⟩ => by cases e; exact absurd h (no b k)⟩
theorem takes_iff {r : Record} {x : Right} : D.takes r x = true ↔ Takes S r x := by
  have c {e : Effect} : e.does.covers.any (D.other r) = true ↔ ∃ i ∈ e.does.covers, Other S r i := by
    rw [List.any_eq_true]; exact exists_congr fun i => and_congr_right fun _ => other_iff is
  cases x
  case add => exact ⟨fun _ => trivial, fun _ => rfl⟩
  case «recall» =>
    simp only [Desk.takes, Takes, List.any_eq_true]
    refine exists_congr fun e => and_congr_right fun _ => ?_
    split
    · rename_i c' i h; rw [any_there is]; simp only [Bool.and_eq_true, beq_iff_eq, bne_iff_ne]
      exact ⟨fun h' => ⟨c', i, h, h'⟩, fun ⟨_, _, e, h'⟩ => by rw [h] at e; cases e; exact h'⟩
    · rename_i no; exact ⟨fun h => (by cases h), fun ⟨c, i, h, _⟩ => absurd h (no c i)⟩
  case change =>
    simp only [Desk.takes, Takes]; rw [List.any_eq_true]
    refine exists_congr fun e => and_congr_right fun _ => ?_
    rw [Bool.and_eq_true, Bool.not_eq_true', Bool.or_eq_true, Bool.or_eq_true, or_assoc, writesOver_iff is, c]
    refine and_congr_right fun _ => or_congr .rfl (or_congr ?_ .rfl)
    split
    · rename_i s h; rw [broad_iff]; exact ⟨fun b => ⟨s, h, b⟩, fun ⟨_, q, b⟩ => by rw [h] at q; cases q; exact b⟩
    · rename_i no; exact ⟨fun h => (by cases h), fun ⟨s, h, _⟩ => absurd h (no s)⟩
  case erase =>
    simp only [Desk.takes, Takes]; rw [List.any_eq_true]
    refine exists_congr fun e => and_congr_right fun _ => ?_
    rw [Bool.and_eq_true, Bool.or_eq_true, c]
    refine and_congr_right fun _ => or_congr .rfl ?_
    split
    · rename_i s h; rw [broad_iff]; exact ⟨fun b => ⟨s, h, b⟩, fun ⟨_, q, b⟩ => by rw [h] at q; cases q; exact b⟩
    · rename_i no; exact ⟨fun h => (by cases h), fun ⟨s, h, _⟩ => absurd h (no s)⟩
  all_goals exact ⟨fun h => (by cases h), False.elim⟩

/-! ## Settled, and late -/

theorem settles_iff {n : Name} : D.settles n = true ↔ ∃ s q l, S.says s ∧ s.body = .says (.settle q l) ∧ n ∈ l := by
  unfold Desk.settles settledIn; rw [any_says is]
  refine exists_congr fun s => ?_
  constructor
  · rintro ⟨h, e⟩; split at e
    · exact ⟨_, _, h, ‹_›, List.contains_iff_mem.mp e⟩
    · cases e
  · rintro ⟨q, l, h, e, m⟩; exact ⟨h, by rw [e]; exact List.contains_iff_mem.mpr m⟩
theorem listed_iff {r : Record} : D.listed r = true ↔ Listed S r := settles_iff is
theorem pointed_iff {q : Name} : D.pointed q = true ↔ ∃ m all, S.says m ∧ m.name = q ∧ m.body = .says (.point all) := by
  unfold Desk.pointed; rw [any_says is]
  refine exists_congr fun s => ?_
  rw [Bool.and_eq_true, beq_iff_eq]
  constructor
  · rintro ⟨h, n, e⟩; split at e
    · exact ⟨_, h, n, ‹_›⟩
    · cases e
  · rintro ⟨l, h, n, e⟩; exact ⟨h, n, by rw [e]⟩
theorem behind_iff {r : Record} : D.behind r = true ↔ Behind S r := by
  unfold Desk.behind; rw [any_says is]
  refine exists_congr fun s => ?_
  constructor
  · rintro ⟨h, e⟩; split at e
    · rw [Bool.and_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, List.contains_iff_mem, pointed_iff is] at e; exact ⟨_, _, h, ‹_›, e.1, e.2⟩
    · cases e
  · rintro ⟨q, l, h, e, no, p⟩; exact ⟨h, by rw [e]; dsimp only; rw [Bool.and_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, List.contains_iff_mem, pointed_iff is]; exact ⟨no, p⟩⟩
/-! ## Bounds -/

theorem ahead_iff {r x : Record} (t : S.there x) : D.ahead r x = true ↔ Ahead S r x := by
  simp only [Desk.ahead, Ahead, Bool.and_eq_true, Bool.not_eq_true', word_not, beq_iff_eq, is.once, Bool.or_eq_true, decide_eq_true_eq, and_assoc, t, true_and]
theorem over_iff {r : Record} : D.over r = true ↔ Over S r := by
  unfold Desk.over Over
  rw [Bool.or_eq_true, decide_eq_true_eq, decide_eq_true_eq, is.most]
  refine or_congr .rfl ⟨fun h => ⟨(D.there.filter (D.ahead r)).take (S.most r.who), (is.once_.filter _).sublist (List.take_sublist _ _), by rw [List.length_take]; omega, fun x m => ?_⟩, fun ⟨l, nd, len, all⟩ => ?_⟩
  · have ⟨a, b⟩ := List.mem_filter.mp (List.mem_of_mem_take m); exact (ahead_iff is ((is.there x).mp a)).mp b
  · rw [← len]; exact nd.length_le_of_subset fun x m => List.mem_filter.mpr ⟨(is.there x).mpr (all x m).1, (ahead_iff is (all x m).1).mpr (all x m)⟩
end

/-! ## The greatest sum, with one amount for each name -/

theorem nodup_once {A : Type} [BEq A] [LawfulBEq A] : ∀ (k : Nat) (l : List A), l.length ≤ k → l.eraseDups.Nodup
  | _, [], _ => by simp
  | k + 1, a :: l, h => by
    rw [List.eraseDups_cons, List.nodup_cons]
    exact ⟨by simp [List.mem_eraseDups], nodup_once k _ (Nat.le_trans (List.length_filter_le _ _) (by simpa using h))⟩
theorem nodup_dups {A : Type} [BEq A] [LawfulBEq A] (l : List A) : l.eraseDups.Nodup := nodup_once _ l (Nat.le_refl _)
theorem foldl_max_le {l : List Nat} {a b : Nat} : l.foldl max a ≤ b ↔ a ≤ b ∧ ∀ x ∈ l, x ≤ b := by
  induction l generalizing a with
  | nil => simp
  | cons c l ih => rw [List.foldl_cons, ih, Nat.max_le]; simp only [List.mem_cons, forall_eq_or_imp, and_assoc]
/-- The largest amount that goes with this name. -/
def most_ (l : List (Name × Nat)) (n : Name) : Nat := ((l.filter (·.1 == n)).map (·.2)).foldl max 0
theorem most_ge {l : List (Name × Nat)} {x : Name × Nat} (m : x ∈ l) : x.2 ≤ most_ l x.1 := (foldl_max_le.mp (Nat.le_refl _)).2 _ (List.mem_map_of_mem (List.mem_filter.mpr ⟨m, by simp⟩))
theorem most_in {l : List (Name × Nat)} {n : Name} (h : n ∈ l.map (·.1)) : (n, most_ l n) ∈ l := by
  have ⟨x, mx, e⟩ := List.mem_map.mp h
  have ⟨y, my, ey⟩ := top_is (·.2) (l.filter (·.1 == n)) (List.ne_nil_of_mem (List.mem_filter.mpr ⟨mx, by simp [e]⟩))
  have ⟨my, q⟩ := List.mem_filter.mp my; have q : y.1 = n := by simpa using q
  have : y = (n, most_ l n) := Prod.ext q ey
  exact this ▸ my
theorem sum_le_of {A : Type} (f : A → Nat) : ∀ (l m : List A), l.Nodup → (∀ x ∈ l, x ∈ m) → (l.map f).sum ≤ (m.map f).sum
  | [], _, _, _ => by simp
  | a :: l, m, nd, sub => by
    have ⟨s, t, e⟩ := List.append_of_mem (sub a (.head _)); subst e
    have ⟨na, nd⟩ := List.nodup_cons.mp nd
    have := sum_le_of f l (s ++ t) nd fun x mx => by
      have := sub x (.tail _ mx); simp only [List.mem_append, List.mem_cons] at this ⊢
      rcases this with h | rfl | h
      · exact .inl h
      · exact absurd mx na
      · exact .inr h
    simp only [List.map_append, List.map_cons, List.sum_append, List.sum_cons] at this ⊢; omega
theorem sum_mono {A : Type} (f g : A → Nat) : ∀ l : List A, (∀ x ∈ l, f x ≤ g x) → (l.map f).sum ≤ (l.map g).sum
  | [], _ => by simp
  | a :: l, h => by have := h a (.head _); have := sum_mono f g l fun x m => h x (.tail _ m); simp only [List.map_cons, List.sum_cons]; omega
theorem total_le {l : List (Name × Nat)} {b : Nat} : total l ≤ b ↔ ∀ c : List (Name × Nat), (c.map (·.1)).Nodup → (∀ x ∈ c, x ∈ l) → (c.map (·.2)).sum ≤ b := by
  have ndu : (l.map (·.1)).eraseDups.Nodup := nodup_dups _
  constructor
  · intro h c nd sub
    refine Nat.le_trans ?_ h
    have a : (c.map (·.2)).sum ≤ (c.map fun x => most_ l x.1).sum := sum_mono _ _ c fun x m => most_ge (sub x m)
    have b := sum_le_of (most_ l) (c.map (·.1)) (l.map (·.1)).eraseDups nd fun n m => by
      have ⟨x, mx, e⟩ := List.mem_map.mp m; exact List.mem_eraseDups.mpr (e ▸ List.mem_map_of_mem (sub x mx))
    rw [List.map_map] at b; exact Nat.le_trans a b
  · intro h
    have := h ((l.map (·.1)).eraseDups.map fun n => (n, most_ l n)) (by rw [List.map_map]; simpa [Function.comp_def] using ndu) fun x m => by
      have ⟨n, mn, e⟩ := List.mem_map.mp m; exact e ▸ most_in (List.mem_eraseDups.mp mn)
    rw [List.map_map] at this; exact this
/-- And there is one that comes to just that. -/
theorem total_is (l : List (Name × Nat)) : ∃ c : List (Name × Nat), (c.map (·.1)).Nodup ∧ (∀ x ∈ c, x ∈ l) ∧ (c.map (·.2)).sum = total l :=
  ⟨(l.map (·.1)).eraseDups.map fun n => (n, most_ l n), by rw [List.map_map]; simpa [Function.comp_def] using nodup_dups (l.map (·.1)), fun x m => by
      have ⟨n, mn, e⟩ := List.mem_map.mp m; exact e ▸ most_in (List.mem_eraseDups.mp mn), by rw [List.map_map]; rfl⟩

section
variable {D : Desk} {S : Stage} (is : D.Is S)
include is

/-! ## Closings -/

theorem closes_iff {e : Effect} {c : Record} (sc : S.says c) : D.closes e c = true ↔ Closes S e c := by
  unfold Desk.closes Closes
  split
  · rename_i b hs l h
    rw [Bool.and_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, any_says is, Option.all_eq_true]
    simp only [List.any_eq_true, Bool.or_eq_true, beq_iff_eq, List.contains_iff_mem]
    constructor
    · rintro ⟨no, h2⟩; exact ⟨sc, fun o so q => no ⟨o, so, q⟩, b, hs, l, h, h2⟩
    · rintro ⟨_, no, _, _, _, h', h2⟩; rw [h] at h'; cases h'; exact ⟨fun ⟨o, so, q⟩ => no o so q, h2⟩
  · rename_i no; exact ⟨fun h => (by cases h), fun ⟨_, _, _, _, _, h, _⟩ => absurd h (no _ _ _)⟩
theorem shuts_iff {e : Effect} {c : Record} : c ∈ D.shuts e ↔ Shuts S e c := by
  have m : ∀ c, c ∈ D.says.filter (D.closes e) ↔ Closes S e c := fun c => by
    rw [List.mem_filter, is.says]; exact ⟨fun ⟨s, h⟩ => (closes_iff is s).mp h, fun h => ⟨h.1, (closes_iff is h.1).mpr h⟩⟩
  unfold Desk.shuts Shuts; dsimp only
  rw [List.mem_filter, m, List.all_eq_true]
  exact and_congr_right fun _ => forall_congr' fun d => (imp_congr_left (m d)).trans (imp_congr_right fun _ => by rw [Bool.not_eq_true', ← Bool.not_eq_true, List.contains_iff_mem])
theorem preferred_iff {c : Record} : D.preferred c = true ↔ Preferred S c := by unfold Desk.preferred; rw [any_says is]; exact exists_congr fun s => and_congr_right fun _ => beq_iff_eq
omit is in
theorem lists_iff {c : Record} {n : Name} : Desk.lists c n = true ↔ c.lists n := by
  unfold Desk.lists Record.lists
  split
  · rename_i b hs l h; rw [List.contains_iff_mem]; exact ⟨fun m => ⟨b, hs, l, h, m⟩, fun ⟨_, _, _, h', m⟩ => by rw [h] at h'; cases h'; exact m⟩
  · rename_i no; exact ⟨fun h => (by cases h), fun ⟨_, _, _, h, _⟩ => absurd h (no _ _ _)⟩
theorem shutOff_iff {r : Record} {e : Effect} : D.shutOff r e = true ↔ ShutOff S r e := by
  unfold Desk.shutOff ShutOff; dsimp only
  have f : D.says.any (·.body == .says (.final r.name)) = true ↔ Final S r := by rw [any_says is]; exact exists_congr fun s => and_congr_right fun _ => beq_iff_eq
  rw [Bool.and_eq_true, Bool.and_eq_true, Bool.and_eq_true, Bool.and_eq_true, Bool.not_eq_true', Bool.not_eq_true', Bool.not_eq_true', Bool.not_eq_true', Bool.not_eq_true', ← Bool.not_eq_true (D.listed r), listed_iff is,
    ← Bool.not_eq_true (D.says.any _), f, and_assoc, and_assoc]
  refine and_congr_right fun _ => and_congr_right fun _ => and_congr_right fun _ => and_congr ?_ ?_
  · rw [← Bool.not_eq_true, List.isEmpty_iff]
    exact ⟨fun h => (List.exists_mem_of_ne_nil _ h).imp fun c m => (shuts_iff is).mp m, fun ⟨c, m⟩ h => by have := (shuts_iff is).mpr m; rw [h] at this; cases this⟩
  · rw [← Bool.not_eq_true, List.any_eq_true]
    refine not_congr (exists_congr fun c => and_congr (shuts_iff is) ?_)
    rw [Bool.and_eq_true, lists_iff, Bool.or_eq_true, preferred_iff is, List.all_eq_true]
    refine and_congr_right fun _ => or_congr .rfl (forall_congr' fun d => (imp_congr_left (shuts_iff is)).trans (imp_congr_right fun _ => ?_))
    rw [Bool.not_eq_true', ← Bool.not_eq_true, preferred_iff is]

/-! ## Things that only one can have -/

theorem holds_iff {s : Record} {g : Id} : D.holds s g = true ↔ Holds S s g := by
  unfold Desk.holds Holds; rw [all_says is]
  refine forall_congr' fun t => ⟨fun h ds need most sh st pt b => ?_, fun h st => ?_⟩
  · have := h st; rw [b] at this; simpa [preferred_iff is, ← Bool.not_eq_true, pt] using this
  · split
    · rename_i g' ds need most sh b
      by_cases pt : t.part = everywhere
      · simp [pt]
      by_cases e : g' = g
      · subst e; have := h ds need most sh st pt b; simpa [preferred_iff is, ← Bool.not_eq_true, pt] using this
      · simp [e]
    · rfl
theorem terms_iff {n : Name} {ds need left sh} : (ds, need, left, sh) ∈ D.terms n ↔ Terms S n ds need left sh := by
  unfold Desk.terms Terms; rw [List.mem_filterMap]
  constructor
  · rintro ⟨s, ms, h⟩; split at h
    · rename_i g ds' need' most sh' b
      split at h
      · rename_i c; cases h; exact ⟨s, g, most, ⟨(is.says s).mp ms, c.1⟩, c.2.1, b, (holds_iff is).mp c.2.2.1, c.2.2.2.1, by have := c.2.2.2.2; omega⟩
      · cases h
    · cases h
  · rintro ⟨s, g, most, ⟨ss, ps⟩, e, b, ho, nd, sum⟩
    refine ⟨s, (is.says s).mpr ss, ?_⟩
    rw [b]; dsimp only
    rw [ite_eq_left ⟨ps, e, (holds_iff is).mpr ho, nd, by omega⟩]
    have : most - (sh.map (·.2)).sum = left := by omega
    rw [this]
theorem awards_iff {n : Name} {d : Who} {x : Name × Nat} : x ∈ D.awards n d ↔ Awarded S n d x.1 x.2 := by
  unfold Desk.awards Awarded; rw [List.mem_filterMap]
  refine exists_congr fun s => ⟨fun ⟨ms, h⟩ => ?_, fun ⟨ss, e, b⟩ => ⟨(is.says s).mpr ss, by rw [b]; simp [e]⟩⟩
  split at h
  · rename_i m c much b; split at h
    · rename_i q; cases h; exact ⟨(is.says s).mp ms, q.2, q.1 ▸ b⟩
    · cases h
  · cases h
theorem quorum_iff {n : Name} {f : Who → Bool} {P : Who → Prop} (fp : ∀ d, f d = true ↔ P d) : D.quorum n f = true ↔ Quorum S n P := by
  unfold Desk.quorum Quorum; rw [List.any_eq_true]
  have sound : ∀ d left, decide (total (D.awards n d) ≤ left) = true ↔ Sound S n d left := fun d left => by
    rw [decide_eq_true_eq, total_le]; unfold Sound
    exact forall_congr' fun l => imp_congr_right fun _ => imp_congr_left (forall_congr' fun x => imp_congr_right fun _ => awards_iff is)
  constructor
  · rintro ⟨⟨ds, need, left, sh⟩, m, h⟩
    rw [Bool.and_eq_true, decide_eq_true_eq, decide_eq_true_eq] at h
    refine ⟨ds, need, left, sh, (terms_iff is).mp m, h.1, _, (nodup_dups _).filter _, h.2, fun d md => ?_⟩
    have ⟨a, b⟩ := List.mem_filter.mp md; rw [Bool.and_eq_true, sound, fp] at b
    exact ⟨List.mem_eraseDups.mp a, b⟩
  · rintro ⟨ds, need, left, sh, t, pos, l, nd, len, all⟩
    refine ⟨_, (terms_iff is).mpr t, ?_⟩
    rw [Bool.and_eq_true, decide_eq_true_eq, decide_eq_true_eq]
    exact ⟨pos, Nat.le_trans len (nd.length_le_of_subset fun d md => List.mem_filter.mpr ⟨List.mem_eraseDups.mpr (all d md).1, by rw [Bool.and_eq_true, sound, fp]; exact (all d md).2⟩)⟩
theorem won_iff {n : Name} {x : Name × Nat} : D.won n x = true ↔ Won S n x.1 x.2 := quorum_iff is fun d => by rw [List.contains_iff_mem, awards_iff is]
theorem wins_iff {n : Name} {x : Name × Nat} : x ∈ D.wins n ↔ Won S n x.1 x.2 := by
  unfold Desk.wins; rw [List.mem_filter, won_iff is]
  refine and_iff_right_of_imp fun ⟨ds, need, left, sh, _, pos, l, _, len, all⟩ => ?_
  have ⟨d, md⟩ : ∃ d, d ∈ l := List.exists_mem_of_ne_nil _ fun h => by rw [h] at len; exact absurd len (Nat.not_le.mpr pos)
  have ⟨s, ss, _, b⟩ := (all d md).2.2
  exact List.mem_filterMap.mpr ⟨s, (is.says s).mpr ss, by rw [b]; simp⟩
theorem regarding_iff {n : Name} {g : Id} : g ∈ D.regarding n ↔ Regarding S n g := by
  unfold Desk.regarding Regarding; rw [List.mem_filterMap]
  constructor
  · rintro ⟨t, m, h⟩; rw [List.mem_append, is.there, is.says] at m
    split at h
    · split at h
      · cases h; exact ⟨t, _, _, _, _, m, ‹_›, ‹_›⟩
      · cases h
    · cases h
  · rintro ⟨t, ds, need, most, sh, m, e, b⟩
    exact ⟨t, by rw [List.mem_append, is.there, is.says]; exact m, by rw [b]; simp [e]⟩
theorem sooner_iff {r x : Record} (t : S.there x) : D.sooner r x = true ↔ Sooner S r x := by
  have l : ∀ {r}, D.listed r = false ↔ ¬ Listed S r := by intro r; rw [← Bool.not_eq_true, listed_iff is]
  simp only [Desk.sooner, Sooner, Bool.and_eq_true, Bool.not_eq_true', word_not, beq_iff_eq, is.once, Bool.or_eq_true, decide_eq_true_eq, listed_iff is, l, and_assoc, t, true_and]
theorem asked_le {r : Record} {n : Name} {b : Nat} : D.asked r n ≤ b ↔
    ∀ l : List (Record × Nat), (l.map (·.1)).Nodup → (∀ x ∈ l, Sooner S r x.1 ∧ x.1.claims = some ⟨n, x.2⟩) → (l.map (·.2)).sum ≤ b := by
  let amount (x : Record) : Nat := (x.claims.map (·.much)).getD 0
  let l0 := D.there.filter fun x => D.sooner r x && x.claims.any (·.terms == n)
  have mem : ∀ x, x ∈ l0 ↔ Sooner S r x ∧ x.claims = some ⟨n, amount x⟩ := fun x => by
    rw [List.mem_filter, is.there, Bool.and_eq_true]
    constructor
    · rintro ⟨t, a, c⟩; refine ⟨(sooner_iff is t).mp a, ?_⟩
      cases e : x.claims with
      | none => simp [e] at c
      | some c' => simp only [e, Option.any_some, beq_iff_eq] at c; subst c; simp [amount, e]
    · rintro ⟨a, c⟩; exact ⟨a.1, (sooner_iff is a.1).mpr a, by rw [c]; simp⟩
  have eq : D.asked r n = (l0.map amount).sum := by
    show (D.there.filterMap _).sum = _
    congr 1
    show _ = (D.there.filter _).map amount
    induction D.there with
    | nil => rfl
    | cons x l ih =>
      rw [List.filterMap_cons, List.filter_cons, ih]
      cases c : x.claims with
      | none => simp
      | some c' => by_cases h1 : D.sooner r x = true <;> by_cases h2 : c'.terms = n <;> simp [h1, h2, amount, c]
  rw [eq]
  constructor
  · intro h l nd all
    refine Nat.le_trans ?_ h
    have e : (l.map (·.2)).sum = ((l.map (·.1)).map amount).sum := by
      rw [List.map_map]; congr 1; exact List.map_congr_left fun x m => by simp [amount, (all x m).2]
    rw [e]; exact sum_le_of amount _ _ nd fun x m => by
      have ⟨y, my, ey⟩ := List.mem_map.mp m; subst ey; exact (mem _).mpr ⟨(all y my).1, by simp [amount, (all y my).2]⟩
  · intro h
    have := h (l0.map fun x => (x, amount x)) (by rw [List.map_map]; simp only [Function.comp_def, List.map_id']; exact is.once_.filter _) fun x m => by
      have ⟨y, my, ey⟩ := List.mem_map.mp m; subst ey; exact (mem y).mp my
    rw [List.map_map] at this; exact this
theorem shared_iff {r : Record} {c : Claim} : D.shared r c = true ↔ Shared S r c := by
  unfold Desk.shared Shared; rw [List.any_eq_true]
  have sums : ∀ much, D.asked r c.terms + c.much ≤ much ↔ ∀ l : List (Record × Nat), (l.map (·.1)).Nodup → (∀ x ∈ l, Sooner S r x.1 ∧ x.1.claims = some ⟨c.terms, x.2⟩) → (l.map (·.2)).sum + c.much ≤ much := fun much => by
    constructor
    · intro h l nd all; have := (asked_le is).mp (Nat.le_refl (D.asked r c.terms)) l nd all; omega
    · intro h
      have a := h [] (by simp) (by simp); simp only [List.map_nil, List.sum_nil] at a
      have : D.asked r c.terms ≤ much - c.much := (asked_le is).mpr fun l nd all => by have := h l nd all; omega
      omega
  constructor
  · rintro ⟨⟨ds, need, left, sh⟩, m, h⟩
    have ⟨⟨w, much⟩, ms, q⟩ := List.any_eq_true.mp h; rw [Bool.and_eq_true, beq_iff_eq, decide_eq_true_eq] at q
    have q1 : w = r.who := q.1
    exact ⟨ds, need, left, sh, much, (terms_iff is).mp m, q1 ▸ ms, (sums much).mp q.2⟩
  · rintro ⟨ds, need, left, sh, much, t, ms, h⟩
    exact ⟨_, (terms_iff is).mpr t, List.any_eq_true.mpr ⟨_, ms, by rw [Bool.and_eq_true, beq_iff_eq, decide_eq_true_eq]; exact ⟨rfl, (sums much).mpr h⟩⟩⟩
theorem spent_iff {n : Name} {x : Name × Nat} : x ∈ D.spent n ↔ Spent S n x.1 x.2 := by
  unfold Desk.spent Spent; rw [List.mem_filterMap]
  have reg : ∀ m, (D.regarding m).any (D.regarding n).contains = true ↔ ∃ g, Regarding S m g ∧ Regarding S n g := fun m => by
    rw [List.any_eq_true]; exact exists_congr fun g => by rw [List.contains_iff_mem, regarding_iff is, regarding_iff is]
  constructor
  · rintro ⟨z, m, h⟩; split at h
    · rename_i c hc
      split at h
      · rename_i q; cases h
        have ⟨g, a, b⟩ := (reg _).mp q.2.2.1
        exact ⟨z, c.terms, g, (is.there z).mp m, word_not.mp q.1, rfl, (listed_iff is).mp q.2.1, hc, a, b, by rw [← shared_iff is, Bool.not_eq_true]; exact q.2.2.2⟩
      · cases h
    · cases h
  · rintro ⟨z, m, g, t, w, e, l, c, a, b, no⟩
    refine ⟨z, (is.there z).mpr t, ?_⟩
    rw [c]; dsimp only
    rw [ite_eq_left ⟨word_not.mpr w, (listed_iff is).mpr l, (reg m).mpr ⟨g, a, b⟩, by rw [← Bool.not_eq_true, shared_iff is]; exact no⟩, e]
theorem lost_iff {r : Record} {c : Claim} : D.lost r c = true ↔ Lost S r c := by
  have name {l : List (Name × Nat)} {k : List (Name × Nat)} (sub : ∀ x ∈ k, x ∈ l.filter (·.1 != r.name)) : r.name ∉ k.map (·.1) := fun i => by
    have ⟨x, mx, ex⟩ := List.mem_map.mp i; have := (List.mem_filter.mp (sub x mx)).2; simp [ex] at this
  have other {l k : List (Name × Nat)} (no : r.name ∉ k.map (·.1)) (sub : ∀ x ∈ k, x ∈ l) : ∀ x ∈ k, x ∈ l.filter (·.1 != r.name) := fun x i =>
    List.mem_filter.mpr ⟨sub x i, by simp only [bne_iff_ne]; exact fun e => no (e ▸ List.mem_map_of_mem i)⟩
  have ws : ∀ x, x ∈ D.wins c.terms ++ D.spent c.terms ↔ Won S c.terms x.1 x.2 ∨ Spent S c.terms x.1 x.2 := fun x => by rw [List.mem_append, wins_iff is, spent_iff is]
  unfold Desk.lost Lost; rw [Bool.or_eq_true, List.any_eq_true]
  refine or_congr ⟨fun ⟨⟨ds, need, left, sh⟩, m, h⟩ => ?_, fun ⟨ds, need, left, sh, t, l, nd, no, h⟩ => ⟨_, (terms_iff is).mpr t, ?_⟩⟩ (quorum_iff is fun d => ?_)
  · rw [Bool.or_eq_true, Bool.and_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, shared_iff is, decide_eq_true_eq, decide_eq_true_eq] at h
    refine ⟨ds, need, left, sh, (terms_iff is).mp m, ?_⟩
    rcases h with ⟨ns, h⟩ | h
    · have ⟨l, nd, sub, e⟩ := total_is ((D.wins c.terms ++ D.spent c.terms).filter (·.1 != r.name))
      exact ⟨l, nd, name sub, .inl ⟨ns, fun x i => (ws x).mp (List.mem_filter.mp (sub x i)).1, by rw [e]; exact h⟩⟩
    · have ⟨l, nd, sub, e⟩ := total_is ((D.spent c.terms).filter (·.1 != r.name))
      exact ⟨l, nd, name sub, .inr ⟨fun x i => (spent_iff is).mp (List.mem_filter.mp (sub x i)).1, by rw [e]; exact h⟩⟩
  · rw [Bool.or_eq_true, Bool.and_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, shared_iff is, decide_eq_true_eq, decide_eq_true_eq]
    refine h.imp (fun ⟨ns, all, lt⟩ => ⟨ns, ?_⟩) fun ⟨all, lt⟩ => ?_
    · have := (total_le (l := (D.wins c.terms ++ D.spent c.terms).filter (·.1 != r.name))).mp (Nat.le_refl _) l nd (other no fun x i => (ws x).mpr (all x i)); dsimp only; omega
    · have := (total_le (l := (D.spent c.terms).filter (·.1 != r.name))).mp (Nat.le_refl _) l nd (other no fun x i => (spent_iff is).mpr (all x i)); dsimp only; omega
  · rw [any_says is]; exact exists_congr fun s => and_congr_right fun _ => by rw [Bool.and_eq_true, beq_iff_eq, beq_iff_eq]

/-! ## Final -/

theorem secured_iff {r : Record} {c : Claim} : D.secured r c = true ↔ Secured S r c := by
  unfold Desk.secured Secured; rw [any_there is]
  refine exists_congr fun t => ?_
  constructor
  · rintro ⟨ht, h⟩; rw [Bool.and_eq_true, Bool.and_eq_true, listed_iff is, beq_iff_eq] at h
    obtain ⟨⟨l, n⟩, h⟩ := h
    split at h
    · rename_i g ds need most sh b
      refine ⟨g, ds, need, most, sh, ht, l, n, b, ?_⟩
      rw [Bool.or_eq_true, Bool.and_eq_true, decide_eq_true_eq, decide_eq_true_eq, List.any_eq_true] at h
      refine h.imp (fun ⟨⟨w, much⟩, m, q⟩ => ?_) fun ⟨pos, len⟩ => ⟨pos, _, (nodup_dups ds).filter _, len, fun d md => ?_⟩
      · rw [Bool.and_eq_true, beq_iff_eq, decide_eq_true_eq] at q; have q1 : w = r.who := q.1; exact ⟨much, q1 ▸ m, q.2⟩
      · have ⟨x, y⟩ := List.mem_filter.mp md; rw [any_there is] at y
        refine ⟨List.mem_eraseDups.mp x, y.imp fun s ⟨hs, q⟩ => ?_⟩
        rw [Bool.and_eq_true, Bool.and_eq_true, listed_iff is, beq_iff_eq, beq_iff_eq] at q; exact ⟨hs, q.1.1, q.1.2, q.2⟩
    · cases h
  · rintro ⟨g, ds, need, most, sh, ht, l, n, b, h⟩
    refine ⟨ht, ?_⟩
    rw [b, Bool.and_eq_true, Bool.and_eq_true, listed_iff is, beq_iff_eq]; refine ⟨⟨l, n⟩, ?_⟩; dsimp only
    rw [Bool.or_eq_true, Bool.and_eq_true, decide_eq_true_eq, decide_eq_true_eq, List.any_eq_true]
    refine h.imp (fun ⟨much, m, q⟩ => ⟨_, m, by rw [Bool.and_eq_true, beq_iff_eq, decide_eq_true_eq]; exact ⟨rfl, q⟩⟩) fun ⟨pos, k, nd, len, all⟩ => ⟨pos, Nat.le_trans len (nd.length_le_of_subset fun d md => ?_)⟩
    have ⟨x, s, hs, ls, w, e⟩ := all d md
    refine List.mem_filter.mpr ⟨List.mem_eraseDups.mpr x, ?_⟩
    rw [any_there is]; exact ⟨s, hs, by rw [Bool.and_eq_true, Bool.and_eq_true, listed_iff is, beq_iff_eq, beq_iff_eq]; exact ⟨⟨ls, w⟩, e⟩⟩
omit is in
theorem firm_finds : Mono D.firmBy := fun g g' s r h => by
  simp only [Desk.firmBy, Bool.and_eq_true, List.all_eq_true, List.any_eq_true] at h ⊢
  exact ⟨h.1, fun n m => (h.2 n m).imp fun x h => ⟨s x h.1, h.2⟩⟩
theorem firm_step {g : List Record} {r : Record} : D.firmBy g r = true ↔ r.WellMade ∧ Listed S r ∧ (∀ n ∈ r.under, ∃ s q ns, S.says s ∧ s.body = .says (.settle q ns) ∧ n ∈ ns) ∧ (∀ c, r.claims = some c → Secured S r c) ∧ ∀ n ∈ r.needs, ∃ x ∈ g, x.name = n := by
  simp only [Desk.firmBy, Bool.and_eq_true, List.all_eq_true, List.any_eq_true, beq_iff_eq, proper_iff, listed_iff is, settles_iff is, Option.all_eq_true, secured_iff is, and_assoc]
theorem firm_iff {r : Record} : D.firm r = true ↔ Firm S r := by
  have fix := mem_found (firm_finds (D := D)) D.there
  have only : ∀ x ∈ found D.firmBy D.there, Firm S x := fun x m => found_only (P := Firm S) (fun g x old mx h => by
    have ⟨w, l, u, c, n⟩ := (firm_step is).mp h
    classical
    refine .mk x w l u c (fun k => if q : ∃ y ∈ g, y.name = k then q.choose else x) (fun k mk => ?_) fun k mk => ?_
    · have q := n k mk; rw [dite_eq_left q]; exact ⟨(is.there _).mp (old _ q.choose_spec.1).1, q.choose_spec.2⟩
    · have q := n k mk; rw [dite_eq_left q]; exact (old _ q.choose_spec.1).2) m
  unfold Desk.firm
  constructor
  · intro h
    have ⟨w, l, u, c, n⟩ := (firm_step is).mp h
    classical
    refine .mk r w l u c (fun k => if q : ∃ y ∈ found D.firmBy D.there, y.name = k then q.choose else r) (fun k mk => ?_) fun k mk => ?_
    · have q := n k mk; rw [dite_eq_left q]; exact ⟨(is.there _).mp ((fix _).mp q.choose_spec.1).1, q.choose_spec.2⟩
    · have q := n k mk; rw [dite_eq_left q]; exact only _ q.choose_spec.1
  · intro f; induction f with
    | mk r w l u c found_ here _ ih => exact (firm_step is).mpr ⟨w, l, u, c, fun n m => ⟨found_ n, (fix _).mpr ⟨(is.there _).mpr (here n m).1, ih n m⟩, (here n m).2⟩⟩

end

section
variable {D : Desk} {S : Stage} (is : D.Is S)

/-! ## False claims -/

theorem level_finds : Mono D.levelledBy := fun g g' s r h => by
  unfold Desk.levelledBy at h ⊢; rw [Bool.or_eq_true] at h ⊢
  refine h.imp id fun h => ?_
  split at h
  · exact h
  · rw [List.any_eq_true] at h ⊢; exact h.imp fun y h => ⟨s y h.1, h.2⟩
theorem raised_finds : Mono D.raisedBy := fun g g' s r h => by
  unfold Desk.raisedBy at h ⊢
  split at h
  · exact h
  · rw [Bool.or_eq_true] at h ⊢; exact h.imp id fun h => by rw [List.any_eq_true] at h ⊢; exact h.imp fun y h => ⟨s y h.1, h.2⟩
include is
theorem level_step {g : List Record} {r : Record} : D.levelledBy g r = true ↔ Listed S r ∨ (r.above = none ∧ r.line = 0) ∨ ∃ y ∈ g, r.above = some y.name ∧ r.line = y.line + 1 := by
  unfold Desk.levelledBy; rw [Bool.or_eq_true, listed_iff is]
  refine or_congr .rfl ?_
  cases h : r.above with
  | none => simp
  | some n => simp only [List.any_eq_true, Bool.and_eq_true, beq_iff_eq]; simp [eq_comm]
theorem level_iff {r : Record} : D.levelledBy (found D.levelledBy D.there) r = true ↔ Levelled S r := by
  have fix := mem_found (level_finds (D := D)) D.there
  have only : ∀ x ∈ found D.levelledBy D.there, Levelled S x := fun x m => found_only (P := Levelled S) (fun g x old mx h => by
    rcases (level_step is).mp h with h | ⟨a, z⟩ | ⟨y, my, a, e⟩
    · exact .settled x h
    · exact .zero x a z
    · exact .next x y a ((is.there y).mp (old y my).1) e (old y my).2) m
  constructor
  · intro h
    rcases (level_step is).mp h with h | ⟨a, z⟩ | ⟨y, my, a, e⟩
    · exact .settled r h
    · exact .zero r a z
    · exact .next r y a ((is.there y).mp ((fix y).mp my).1) e (only y my)
  · intro l; induction l with
    | settled r l => exact (level_step is).mpr (.inl l)
    | zero r a z => exact (level_step is).mpr (.inr (.inl ⟨a, z⟩))
    | next r y a t e _ ih => exact (level_step is).mpr (.inr (.inr ⟨y, (fix y).mpr ⟨(is.there y).mpr t, ih⟩, a, e⟩))
theorem raised_step {g : List Record} {r : Record} : D.raisedBy g r = true ↔ (r.above = none ∧ r.line ≠ 0) ∨ (∃ y, S.there y ∧ r.above = some y.name ∧ r.line ≠ y.line + 1) ∨
    ∃ y ∈ g, r.above = some y.name ∧ ¬ Listed S y := by
  unfold Desk.raisedBy
  cases h : r.above with
  | none => simp
  | some n =>
    dsimp only; rw [Bool.or_eq_true, any_there is, List.any_eq_true]
    simp only [Bool.and_eq_true, beq_iff_eq, bne_iff_ne, Bool.not_eq_true', ← Bool.not_eq_true, listed_iff is, reduceCtorEq, false_and, false_or, Option.some.injEq]
    simp only [eq_comm]
theorem raised_iff {r : Record} : D.raisedBy (found D.raisedBy D.there) r = true ↔ Raised S r := by
  have fix := mem_found (raised_finds (D := D)) D.there
  have only : ∀ x ∈ found D.raisedBy D.there, Raised S x := fun x m => found_only (P := Raised S) (fun g x old mx h => by
    rcases (raised_step is).mp h with ⟨a, z⟩ | ⟨y, t, a, e⟩ | ⟨y, my, a, e⟩
    · exact .start x a z
    · exact .jump x y a t e
    · exact .on x y a ((is.there y).mp (old y my).1) e (old y my).2) m
  constructor
  · intro h
    rcases (raised_step is).mp h with ⟨a, z⟩ | ⟨y, t, a, e⟩ | ⟨y, my, a, e⟩
    · exact .start r a z
    · exact .jump r y a t e
    · exact .on r y a ((is.there y).mp ((fix y).mp my).1) e (only y my)
  · intro l; induction l with
    | start r a z => exact (raised_step is).mpr (.inl ⟨a, z⟩)
    | jump r y a t e => exact (raised_step is).mpr (.inr (.inl ⟨y, t, a, e⟩))
    | on r y a t e _ ih => exact (raised_step is).mpr (.inr (.inr ⟨y, (fix y).mpr ⟨(is.there y).mpr t, ih⟩, a, e⟩))
theorem untrue_iff {r : Record} : D.untrue (found D.raisedBy D.there) r = true ↔ Untrue S r := by
  unfold Desk.untrue Untrue
  rw [Bool.or_eq_true, Bool.or_eq_true, Bool.or_eq_true, Bool.or_eq_true, raised_iff is, or_assoc, or_assoc, or_assoc, List.any_eq_true, List.any_eq_true, List.any_eq_true, Bool.and_eq_true, List.any_eq_true]
  refine or_congr ?_ (or_congr .rfl (or_congr ?_ (or_congr ?_ ?_)))
  · refine exists_congr fun i => and_congr_right fun _ => ?_
    rw [any_there is]; simp only [Bool.and_eq_true, beq_iff_eq, decide_eq_true_eq]
  · refine exists_congr fun i => and_congr_right fun _ => ?_
    rw [any_there is]; simp only [Bool.and_eq_true, beq_iff_eq, Option.isNone_iff_eq_none]
  · refine exists_congr fun f => and_congr_right fun _ => ?_
    split
    · rename_i c i h; rw [any_there is, h]
      constructor
      · rintro ⟨x, t, h'⟩; rw [Bool.and_eq_true, beq_iff_eq] at h'
        have ⟨e, h'⟩ := h'; split at h'
        · rename_i f' q; refine ⟨c, i, rfl, x, f', t, e, q, fun s hs => ?_⟩; rw [hs] at h'; cases h'
        · cases h'
      · rintro ⟨_, _, e, x, f', t, n, q, no⟩; cases e
        refine ⟨x, t, ?_⟩; rw [Bool.and_eq_true, beq_iff_eq]; refine ⟨n, ?_⟩; rw [q]; dsimp only; split
        · exact absurd ‹_› (no _)
        · rfl
    · rename_i no; exact ⟨fun h => (by cases h), fun ⟨c, i, h, _⟩ => absurd h (no c i)⟩
  · exact and_congr_right fun _ => exists_congr fun i => and_congr_right fun _ => other_iff is

/-! ## The one list -/

theorem against_iff {r : Record} {g : Ground} : D.against (found D.raisedBy D.there) r g = true ↔ Against S r g := by
  cases g
  · exact untrue_iff is
  · simp only [Desk.against, Against, List.any_eq_true, Bool.and_eq_true, takes_iff is, is.out]; exact exists_congr fun x => and_iff_right (mem_rights x)
  · exact behind_iff is
  · exact over_iff is
  · simp only [Desk.against, Against]
    rw [Bool.or_eq_true, Bool.and_eq_true, Bool.and_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, List.isEmpty_iff, List.all_eq_true, List.any_eq_true]
    simp only [shutOff_iff is, ne_eq]
  · simp only [Desk.against, Against, Option.any_eq_true, lost_iff is]
/-- The reason that is given is one that there is. And if there is any, one is given. -/
theorem ground_some {r : Record} {g : Ground} (h : D.ground (found D.raisedBy D.there) r = some g) : ¬ Listed S r ∧ Against S r g := by
  unfold Desk.ground at h; split at h
  · cases h
  · rename_i l; exact ⟨fun h => l ((listed_iff is).mpr h), (against_iff is).mp (List.find?_some h)⟩
theorem ground_none {r : Record} : D.ground (found D.raisedBy D.there) r = none ↔ Listed S r ∨ ∀ g, ¬ Against S r g := by
  unfold Desk.ground; split
  · rename_i l; exact ⟨fun _ => .inl ((listed_iff is).mp l), fun _ => rfl⟩
  · rename_i l; rw [List.find?_eq_none]
    exact ⟨fun h => .inr fun g a => h g (mem_grounds g) ((against_iff is).mpr a), fun h g _ a => h.elim (fun h => l ((listed_iff is).mpr h)) fun h => h g ((against_iff is).mp a)⟩
theorem allowed_iff {r : Record} : D.allowed r = true ↔ ∀ x, Takes S r x → S.may r x := by
  unfold Desk.allowed; rw [List.all_eq_true]
  refine ⟨fun h x t => ?_, fun h x _ => ?_⟩
  · have := h x (mem_rights x); rw [(takes_iff is).mpr t] at this; simpa [is.may] using this
  · by_cases t : D.takes r x = true
    · rw [t, (is.may r x).mpr (h x ((takes_iff is).mp t))]; rfl
    · simp [t]
theorem awarded_iff {r : Record} : D.awarded r = true ↔ ∀ c, r.claims = some c → Won S c.terms r.name c.much ∨ Shared S r c := by
  unfold Desk.awarded; rw [Option.all_eq_true]
  exact forall_congr' fun c => imp_congr_right fun _ => by rw [Bool.or_eq_true, won_iff is, shared_iff is]

/-! ## What counts, as far as nothing has a condition -/

omit is in
theorem good_finds {lv ra : List Record} : Mono (D.goodBy lv ra) := fun g g' s r h => by
  simp only [Desk.goodBy, Bool.and_eq_true, Bool.or_eq_true, List.all_eq_true, List.any_eq_true] at h ⊢
  exact h.imp id (Or.imp id (And.imp id fun h n m => (h n m).imp fun x h => ⟨s x h.1, h.2⟩))
omit is in
theorem bad_finds {ra gs : List Record} : Mono (D.badBy ra gs) := fun g g' s r h => by
  simp only [Desk.badBy, Desk.restsOnBad, Bool.and_eq_true, Bool.or_eq_true, List.any_eq_true] at h ⊢
  exact h.imp id (And.imp id (Or.imp id fun ⟨n, m, ⟨x, y⟩, no⟩ => ⟨n, m, ⟨x, s x y.1, y.2⟩, no⟩))
abbrev Desk.levels (D : Desk) := found D.levelledBy D.there
abbrev Desk.raises (D : Desk) := found D.raisedBy D.there
abbrev Desk.goods (D : Desk) := found (D.goodBy D.levels D.raises) D.there
abbrev Desk.bads (D : Desk) := found (D.badBy D.raises D.goods) D.there
/-- What it takes to count, seen from the record, with what was found already. -/
structure Fits (S : Stage) (r : Record) : Prop where
  clear : Clear S r
  sky : ¬ S.clouded r
  known : ∀ i ∈ r.ids, Knows S.there i
  level : Levelled S r
theorem good_step {g : List Record} {r : Record} : D.goodBy D.levels D.raises g r = true ↔ r.WellMade ∧ (Listed S r ∨ Fits S r ∧ ∀ n ∈ r.needs, ∃ x ∈ g, x.name = n) := by
  unfold Desk.goodBy
  rw [Bool.and_eq_true, proper_iff, Bool.or_eq_true, listed_iff is]
  refine and_congr_right fun _ => ?_
  by_cases l : Listed S r
  · simp [l]
  refine or_congr .rfl ?_
  simp only [Bool.and_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, is.clouded, List.all_eq_true, List.any_eq_true, beq_iff_eq, Option.isNone_iff_eq_none, ground_none is, allowed_iff is, awarded_iff is,
    knows_iff is, level_iff is, l, false_or]
  exact ⟨fun ⟨⟨⟨⟨⟨⟨a, b⟩, c⟩, d⟩, e⟩, f⟩, g⟩ => ⟨⟨⟨b, a, c⟩, d, e, f⟩, g⟩, fun ⟨⟨⟨b, a, c⟩, d, e, f⟩, g⟩ => ⟨⟨⟨⟨⟨⟨a, b⟩, c⟩, d⟩, e⟩, f⟩, g⟩⟩
omit is in
theorem good_of {P : Record → Prop} {r : Record} (p : ∀ x, P x → S.there x ∧ Good S x) (h : r.WellMade ∧ (Listed S r ∨ Fits S r ∧ ∀ n ∈ r.needs, ∃ x, P x ∧ x.name = n)) : Good S r := by
  rcases h with ⟨w, l | ⟨f, n⟩⟩
  · exact .settled r w l
  · classical
    refine .fit r w f.clear f.sky f.known f.level (fun k => if q : ∃ y, P y ∧ y.name = k then q.choose else r) (fun k mk => ?_) fun k mk => ?_
    · have q := n k mk; rw [dite_eq_left q]; exact ⟨(p _ q.choose_spec.1).1, q.choose_spec.2⟩
    · have q := n k mk; rw [dite_eq_left q]; exact (p _ q.choose_spec.1).2
theorem good_is {r : Record} : D.goodBy D.levels D.raises D.goods r = true ↔ Good S r := by
  have fix := mem_found (good_finds (D := D) (lv := D.levels) (ra := D.raises)) D.there
  have only : ∀ x ∈ D.goods, S.there x ∧ Good S x := fun x m => found_only (P := fun x => S.there x ∧ Good S x)
    (fun g x old mx h => ⟨(is.there x).mp mx, good_of (P := (· ∈ g)) (fun y my => (old y my).2) ((good_step is).mp h)⟩) m
  constructor
  · exact fun h => good_of (P := (· ∈ D.goods)) only ((good_step is).mp h)
  · intro h; induction h with
    | settled r w l => exact (good_step is).mpr ⟨w, .inl l⟩
    | fit r w c sky k lv found_ here _ ih => exact (good_step is).mpr ⟨w, .inr ⟨⟨c, sky, k, lv⟩, fun n m => ⟨found_ n, (fix _).mpr ⟨(is.there _).mpr (here n m).1, ih n m⟩, (here n m).2⟩⟩⟩
theorem mem_good {r : Record} : r ∈ D.goods ↔ S.there r ∧ Good S r := by
  rw [mem_found (good_finds (D := D) (lv := D.levels) (ra := D.raises)) D.there, is.there]; exact and_congr_right fun _ => good_is is
theorem rests_step {g : List Record} {r : Record} : Desk.restsOnBad D.goods g r = true ↔ ∃ x ∈ g, x.name ∈ r.needs ∧ ∀ y, S.there y → y.name = x.name → ¬ Good S y := by
  unfold Desk.restsOnBad; rw [List.any_eq_true]
  simp only [Bool.and_eq_true, List.any_eq_true, beq_iff_eq, Bool.not_eq_true', ← Bool.not_eq_true]
  constructor
  · rintro ⟨n, m, ⟨x, mx, e⟩, no⟩; subst e; exact ⟨x, mx, m, fun y t e q => no ⟨y, (mem_good is).mpr ⟨t, q⟩, e⟩⟩
  · rintro ⟨x, mx, m, no⟩; exact ⟨_, m, ⟨x, mx, rfl⟩, fun ⟨y, my, e⟩ => no y ((mem_good is).mp my).1 e ((mem_good is).mp my).2⟩
theorem bad_step {g : List Record} {r : Record} : D.badBy D.raises D.goods g r = true ↔ ¬ r.WellMade ∨ ¬ Listed S r ∧ ((∃ c, Against S r c) ∨ ∃ x ∈ g, x.name ∈ r.needs ∧ ∀ y, S.there y → y.name = x.name → ¬ Good S y) := by
  unfold Desk.badBy
  rw [Bool.or_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, proper_iff, Bool.and_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, listed_iff is, Bool.or_eq_true, rests_step is]
  refine or_congr .rfl (and_congr_right fun l => or_congr ?_ .rfl)
  rw [Option.isSome_iff_ne_none, ne_eq, ground_none is]
  exact ⟨fun h => Classical.byContradiction fun no => h (.inr fun g a => no ⟨g, a⟩), fun ⟨c, a⟩ h => h.elim l fun h => h c a⟩
theorem bad_of {g : List Record} {r : Record} (p : ∀ x ∈ g, S.there x ∧ Bad S x) (h : D.badBy D.raises D.goods g r = true) : Bad S r := by
  rcases (bad_step is).mp h with h | ⟨l, ⟨c, a⟩ | ⟨x, mx, n, no⟩⟩
  · exact .unmade r h
  · exact .ground r c l a
  · exact .rests r x l n (p x mx).1 (p x mx).2 no
theorem bad_is {r : Record} : D.badBy D.raises D.goods D.bads r = true ↔ Bad S r := by
  have fix := mem_found (bad_finds (D := D) (ra := D.raises) (gs := D.goods)) D.there
  have only : ∀ x ∈ D.bads, S.there x ∧ Bad S x := fun x m => found_only (P := fun x => S.there x ∧ Bad S x)
    (fun g x old mx h => ⟨(is.there x).mp mx, bad_of is (fun y my => (old y my).2) h⟩) m
  constructor
  · exact fun h => bad_of is only h
  · intro h; induction h with
    | unmade r no => exact (bad_step is).mpr (.inl no)
    | ground r c l a => exact (bad_step is).mpr (.inr ⟨l, .inl ⟨c, a⟩⟩)
    | rests r x l n t _ no ih => exact (bad_step is).mpr (.inr ⟨l, .inr ⟨x, (fix x).mpr ⟨(is.there x).mpr t, ih⟩, n, no⟩⟩)
theorem mem_bad {r : Record} : r ∈ D.bads ↔ S.there r ∧ Bad S r := by
  rw [mem_found (bad_finds (D := D) (ra := D.raises) (gs := D.goods)) D.there, is.there]; exact and_congr_right fun _ => bad_is is

/-! ## Conditions -/

omit is in
theorem knew_finds {e : Record} : Mono fun (g : List Record) (x : Record) => x.seen.contains e.name || g.any fun y => x.seen.contains y.name := fun g g' s r h => by
  simp only [Bool.or_eq_true, List.any_eq_true] at h ⊢; exact h.imp id fun h => h.imp fun y h => ⟨s y h.1, h.2⟩
theorem knew_iff {x e : Record} (t : S.there x) : x ∈ D.knewOf e ↔ Knew S x e := by
  have fix := mem_found (knew_finds (e := e)) D.there
  constructor
  · refine fun m => found_only (P := fun x => Knew S x e) (fun g x old _ h => ?_) m
    simp only [Bool.or_eq_true, List.any_eq_true, List.contains_iff_mem] at h
    exact h.elim (.sees x e) fun ⟨y, my, n⟩ => .through x y e ((is.there y).mp (old y my).1) n (old y my).2
  · intro k; induction k with
    | sees x e n => exact (fix _).mpr ⟨(is.there x).mpr t, by simp only [Bool.or_eq_true, List.contains_iff_mem]; exact .inl n⟩
    | through x y e ty n _ ih => exact (fix _).mpr ⟨(is.there x).mpr t, by simp only [Bool.or_eq_true, List.any_eq_true, List.contains_iff_mem]; exact .inr ⟨y, ih ty fix, n⟩⟩
theorem stood_iff {i b : Id} {k : Lock} : D.stoodIn i b k = true ↔ StoodIn S i b k := by
  unfold Desk.stoodIn StoodIn; rw [any_there is]
  refine exists_congr fun y => ?_
  rw [any_effect]
  constructor
  · rintro ⟨t, n, g, e, h⟩; dsimp only at h; rw [Bool.and_eq_true, Bool.or_eq_true, beq_iff_eq] at h
    cases sp : g.does.spot with
    | none => rw [sp] at h; cases h.2
    | some s =>
      rw [sp] at h; have h2 := h.2; dsimp only at h2; rw [Bool.and_eq_true, beq_iff_eq, beq_iff_eq] at h2
      refine ⟨n, g, s, t, e, h.1.imp id fun h => ?_, sp, h2⟩
      split at h
      · exact .inl ⟨_, _, ‹_›, beq_iff_eq.mp h⟩
      · have q := beq_iff_eq.mp h; subst q; exact .inr ⟨_, ‹_›⟩
      · cases h
  · rintro ⟨n, g, s, t, e, h, sp, h2⟩
    refine ⟨t, n, g, e, ?_⟩; dsimp only; rw [Bool.and_eq_true, Bool.or_eq_true, beq_iff_eq]
    refine ⟨h.imp id fun h => ?_, by rw [sp]; dsimp only; rw [Bool.and_eq_true, beq_iff_eq, beq_iff_eq]; exact h2⟩
    rcases h with ⟨p, at_, d, q⟩ | ⟨at_, d⟩ <;> rw [d] <;> dsimp only <;> rw [beq_iff_eq]
    exact q
theorem touches_iff {x e : Record} : D.touches x e = true ↔ Touches S x e := by
  unfold Desk.touches Touches
  rw [Bool.or_eq_true, Bool.and_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, List.isEmpty_iff, List.any_eq_true, List.any_eq_true]
  refine or_congr (exists_congr fun c => and_congr_right fun _ => ?_) (and_congr_right fun _ => exists_congr fun i => and_congr_right fun _ => List.contains_iff_mem)
  cases c.2 with
  | none => simp
  | some k =>
    dsimp only; rw [List.any_eq_true]
    refine exists_congr fun f => and_congr_right fun _ => ?_
    rw [Bool.or_eq_true]
    refine or_congr ?_ ?_
    · cases f.does.spot <;> simp
    · split
      · rename_i d i h; rw [stood_iff is, h]; exact ⟨fun s => ⟨d, i, rfl, s⟩, fun ⟨_, _, q, s⟩ => by cases q; exact s⟩
      · rename_i no; exact ⟨fun h => (by cases h), fun ⟨d, i, h, _⟩ => absurd h (no d i)⟩
theorem stops_iff {x e : Record} (tx : S.there x) (te : S.there e) : D.stops x e = true ↔ Stops S x e := by
  unfold Desk.stops Stops
  simp only [Bool.and_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, listed_iff is, touches_iff is, bne_iff_ne, List.contains_iff_mem, knew_iff is tx, knew_iff is te, and_assoc]
end

section
variable {D : Desk} {S : Stage} (is : D.Is S)
include is
theorem mem_fit {r : Record} : r ∈ D.fit D.notes ↔ Fit S r := by
  show r ∈ D.there.filter D.goods.contains ↔ _
  rw [List.mem_filter, List.contains_iff_mem, mem_good is, is.there]
  refine ⟨fun ⟨t, _, g⟩ => ⟨t, ?_, g⟩, fun ⟨t, _, g⟩ => ⟨t, t, g⟩⟩
  cases g <;> exact Record.WellMade.acts ‹_›

/-- The four questions about any two that are fit, as they are asked in `Desk.ties`. -/
structure Asked (D : Desk) (S : Stage) (leads needs stops : Record → Record → Bool) : Prop where
  leads : ∀ {x y}, Fit S x → Fit S y → (leads x y = true ↔ Leads (Stops S) (Rests S) (Fit S) x y)
  needs : ∀ {x y}, Fit S x → Fit S y → (needs x y = true ↔ Relation.TransGen (Rests S) x y)
  stops : ∀ {x y}, Fit S x → Fit S y → (stops x y = true ↔ Stops S x y)
theorem asked_right : let l := D.fit D.notes
    let stops := looks l fun x => l.filter (D.stops x); let rests := looks l fun x => l.filter (D.rests x)
    let leads := looks l (reached (fun x y => stops.has x y || rests.has y x) l); let needs := looks l (reached rests.has l)
    Asked D S leads.has needs.has stops.has := by
  intro l stops rests leads needs
  have f : ∀ {x}, x ∈ l ↔ Fit S x := mem_fit is
  have hs : ∀ {x y}, Fit S x → Fit S y → (stops.has x y = true ↔ Stops S x y) := fun fx fy => by
    rw [looks_has, List.mem_filter, stops_iff is fx.1 fy.1]; exact ⟨fun h => h.2.2, fun h => ⟨f.mpr fx, f.mpr fy, h⟩⟩
  have hr : ∀ {x y}, Fit S x → (rests.has x y = true ↔ Rests S x y) := fun {x y} fx => by
    rw [looks_has, List.mem_filter, f, f]; unfold Desk.rests Rests
    rw [Bool.and_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, listed_iff is, List.contains_iff_mem]
    exact ⟨fun ⟨_, a, b, c⟩ => ⟨b, a, c⟩, fun ⟨b, a, c⟩ => ⟨fx, a, b, c⟩⟩
  have swap_ : ∀ {R R' : Record → Record → Prop} {x y}, (∀ a b, R a b → R' a b) → Relation.TransGen R x y → Relation.TransGen R' x y := fun up t => by
    induction t with | single h => exact .single (up _ _ h) | tail _ h ih => exact .tail ih (up _ _ h)
  refine ⟨fun {x y} fx fy => ?_, fun {x y} fx fy => ?_, hs⟩
  · rw [looks_has (l := l), reached_iff (f.mpr fx)]
    constructor
    · rintro ⟨_, _, t⟩
      -- Every step goes to something that is fit, because the next one starts there.
      have : ∀ {z}, Fit S z → Relation.TransGen (fun a b => a ∈ l ∧ (stops.has a b || rests.has b a) = true) x z → Leads (Stops S) (Rests S) (Fit S) x z := fun fz t => by
        induction t with
        | single h => exact .single ⟨fx, (Bool.or_eq_true ..|>.mp h.2).imp (hs fx fz).mp (hr fz).mp⟩
        | tail _ h ih => exact .tail (ih (f.mp h.1)) ⟨f.mp h.1, (Bool.or_eq_true ..|>.mp h.2).imp (hs (f.mp h.1) fz).mp (hr fz).mp⟩
      exact this fy t
    · intro t
      have : ∀ {z}, Fit S z → Leads (Stops S) (Rests S) (Fit S) x z → Relation.TransGen (fun a b => a ∈ l ∧ (stops.has a b || rests.has b a) = true) x z := fun fz t => by
        induction t with
        | single h => exact .single ⟨f.mpr fx, Bool.or_eq_true ..|>.mpr (h.2.imp (hs fx fz).mpr (hr fz).mpr)⟩
        | tail _ h ih => exact .tail (ih h.1) ⟨f.mpr h.1, Bool.or_eq_true ..|>.mpr (h.2.imp (hs h.1 fz).mpr (hr fz).mpr)⟩
      exact ⟨f.mpr fx, f.mpr fy, this fy t⟩
  · rw [looks_has, reached_iff (f.mpr fx)]
    constructor
    · rintro ⟨_, _, t⟩; exact swap_ (fun a b h => (hr (f.mp h.1)).mp h.2) t
    · intro t; refine ⟨f.mpr fx, f.mpr fy, ?_⟩
      have : ∀ {z}, Relation.TransGen (Rests S) x z → Relation.TransGen (fun a b => a ∈ l ∧ rests.has a b = true) x z := fun t => by
        induction t with
        | single h => exact .single ⟨f.mpr fx, (hr fx).mpr h⟩
        | tail t h ih => have fb := rested t; exact .tail ih ⟨f.mpr fb, (hr fb).mpr h⟩
      exact this t
/-- Those that are worked out are those that everybody finds. -/
theorem stand_iff {r : Record} : r ∈ (D.ties D.notes).stand ↔ Chosen S r := have q := asked_right is; chosen_iff q.leads q.needs q.stops (fun _ => mem_fit is) r
/-- What is fit and settled stands, because nothing stops it, and it rests on nothing. -/
theorem standing_iff {r : Record} (f : Fit S r) : r ∈ (D.ties D.notes).stand ↔ standing_ S r := by
  rw [stand_iff is]
  refine ⟨.inr, fun h => h.elim (fun l => Classical.byContradiction fun no => ?_) id⟩
  rcases ((chosen_right ⟨_, fun _ => mem_fit is⟩).2 r f).2 no with ⟨_, _, _, s⟩ | ⟨_, _, _, s, _⟩ | ⟨_, _, s, _⟩ <;> exact s.1 l
theorem halted_iff {r : Record} (fr : Fit S r) : (D.ties D.notes).halted r = true ↔ Halted S (standing_ S) r := by
  have q := asked_right is
  have fits : ∀ r ∈ (D.ties D.notes).stand, Fit S r := fun r m => (chosen_right ⟨_, fun _ => mem_fit is⟩).1 r ((stand_iff is).mp m)
  have l : ∀ {x}, x ∈ (D.ties D.notes).fit ↔ Fit S x := mem_fit is
  have hs : ∀ {x y}, Fit S x → Fit S y → ((D.ties D.notes).stops.has x y = true ↔ Stops S x y) := q.stops
  have hl : ∀ {x y}, Fit S x → Fit S y → ((D.ties D.notes).leads.has x y = true ↔ Leads (Stops S) (Rests S) (Fit S) x y) := q.leads
  unfold Desk.Ties.halted Halted
  rw [Bool.or_eq_true, Bool.and_eq_true, List.any_eq_true, List.any_eq_true, List.any_eq_true]
  refine or_congr (exists_congr fun x => ?_) ?_
  · exact ⟨fun ⟨m, h⟩ => ⟨fits x m, (standing_iff is (fits x m)).mp m, (hs (fits x m) fr).mp h⟩, fun ⟨fx, m, h⟩ => ⟨(standing_iff is fx).mpr m, (hs fx fr).mpr h⟩⟩
  · constructor
    · rintro ⟨⟨y, my, h⟩, x, mx, k⟩
      rw [Bool.and_eq_true] at h k; have fy := l.mp my; have fx := fits x mx
      have st := (hs fy fr).mp h.1
      exact ⟨y, x, fy, st, ⟨.single ⟨fy, .inl st⟩, (hl fr fy).mp h.2⟩, fx, (standing_iff is fx).mp mx, (hl fx fr).mp k.1, (hl fr fx).mp k.2⟩
    · rintro ⟨y, x, fy, st, r1, fx, mx, r2⟩
      exact ⟨⟨y, l.mpr fy, by rw [Bool.and_eq_true]; exact ⟨(hs fy fr).mpr st, (hl fr fy).mpr r1.2⟩⟩, x, (standing_iff is fx).mpr mx, by rw [Bool.and_eq_true]; exact ⟨(hl fx fr).mpr r2.1, (hl fr fx).mpr r2.2⟩⟩

/-! ## What is missing -/

theorem climbs_iff {r y : Record} : y ∈ D.climbs r ↔ Climbs S r y := by
  have up : Mono fun (g : List Record) (y : Record) => r.above == some y.name || g.any (·.above == some y.name) := fun g g' s y h => by
    simp only [Bool.or_eq_true, List.any_eq_true] at h ⊢; exact h.imp id fun h => h.imp fun z h => ⟨s z h.1, h.2⟩
  have fix := mem_found up D.there
  unfold Desk.climbs; rw [List.mem_cons]
  constructor
  · rintro (rfl | m)
    · exact .self
    · refine found_only (P := Climbs S r) (fun g y old my h => ?_) m
      simp only [Bool.or_eq_true, List.any_eq_true, beq_iff_eq] at h
      exact h.elim (fun h => .up r y .self ((is.there y).mp my) h) fun ⟨z, mz, h⟩ => .up z y (old z mz).2 ((is.there y).mp my) h
  · intro c; induction c with
    | self => exact .inl rfl
    | up y x _ t n ih =>
      refine .inr ((fix x).mpr ⟨(is.there x).mpr t, ?_⟩)
      simp only [Bool.or_eq_true, List.any_eq_true, beq_iff_eq]
      rcases ih with e | m
      · exact .inl (e ▸ n)
      · exact .inr ⟨y, m, n⟩
theorem absent_iff {r : Record} : D.absent r = true ↔ ∃ n, Absent S r n := by
  unfold Desk.absent Absent; rw [List.any_eq_true]
  refine exists_congr fun n => ?_
  rw [and_comm]
  refine and_congr ?_ ?_
  · rw [Bool.not_eq_true', ← Bool.not_eq_true, any_there is]; simp only [beq_iff_eq]
    exact ⟨fun h x t e => h ⟨x, t, e⟩, fun h ⟨x, t, e⟩ => h x t e⟩
  · rw [List.mem_append, List.mem_append, List.mem_map, List.mem_filterMap, or_assoc]
    refine or_congr .rfl (or_congr (exists_congr fun i => ?_) (exists_congr fun y => and_congr_left' (climbs_iff is)))
    rw [List.mem_filter, Bool.not_eq_true', ← Bool.not_eq_true, knows_iff is, and_assoc]; exact and_congr_right fun _ => and_comm
end

theorem find_same {A : Type} {p q : A → Bool} (l : List A) (h : ∀ x ∈ l, p x = q x) : l.find? p = l.find? q := by
  induction l with
  | nil => rfl
  | cons a l ih => rw [List.find?_cons, List.find?_cons, h a (.head _), ih fun x m => h x (.tail _ m)]

section
variable {D : Desk} {S : Stage} (is : D.Is S)
include is
theorem denied_iff {r : Record} : D.denied r = true ↔ Denied S r := by
  unfold Desk.denied Denied
  cases e : r.body with
  | does l => simp
  | says v =>
    dsimp only; rw [Option.any_eq_true]
    exact ⟨fun ⟨x, t, o⟩ => ⟨v, x, rfl, t, (is.out r x).mp o⟩, fun ⟨_, x, e', t, o⟩ => by cases e'; exact ⟨x, t, (is.out r x).mpr o⟩⟩
/-- **The verdict that is worked out is the one that the definitions give**, with its reason, for whatever people have signed. Nothing is asked of the history: not that a name stands for one record,
    and not that nothing is named before it is there. -/
theorem judge_is (r : Record) : D.sit.verdict r = answer S r := by
  show D.judge D.notes (D.ties D.notes) r = _
  have good : D.goodBy D.notes.levelled D.notes.raised D.notes.good r = true ↔ Good S r := good_is is
  have ground : D.ground D.notes.raised r = D.ground D.raises r := rfl
  have rests : (!D.listed r && Desk.restsOnBad D.notes.good D.notes.bad r) = true ↔ ¬ Listed S r ∧ ∃ x, S.there x ∧ x.name ∈ r.needs ∧ Bad S x ∧ ∀ y, S.there y → y.name = x.name → ¬ Good S y := by
    rw [Bool.and_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, listed_iff is]
    refine and_congr_right fun _ => (rests_step is).trans (exists_congr fun x => ?_)
    rw [show x ∈ D.notes.bad ↔ _ from mem_bad is]; exact ⟨fun ⟨⟨a, b⟩, c, d⟩ => ⟨a, c, b, d⟩, fun ⟨a, c, b, d⟩ => ⟨⟨a, b⟩, c, d⟩⟩
  by_cases w : r.isWord
  · unfold Desk.judge answer
    rw [ite_eq_left (word_iff.mpr w), ite_eq_left w]
    have d := denied_iff is (r := r)
    have s : D.says.contains r = true ↔ S.says r := by rw [List.contains_iff_mem, is.says]
    by_cases c : S.says r
    · rw [ite_eq_left c, ite_eq_left (s.mpr c)]
    · rw [ite_eq_right c, ite_eq_right fun h => c (s.mp h)]
      by_cases c : Denied S r
      · rw [ite_eq_left c, ite_eq_left (d.mpr c)]
      · rw [ite_eq_right c, ite_eq_right fun h => c (d.mp h)]
        by_cases c : S.never r
        · rw [ite_eq_left c, ite_eq_left ((is.never r w).mpr c)]
        · rw [ite_eq_right c, ite_eq_right fun h => c ((is.never r w).mp h)]
  unfold Desk.judge answer
  rw [ite_eq_right fun h => w (word_iff.mp h), ite_eq_right w]
  have form : (!r.proper) = true ↔ ¬ r.WellMade := by rw [Bool.not_eq_true', ← Bool.not_eq_true, proper_iff]
  -- The first ground is the same.
  have first : ∀ (_ : ¬ Listed S r), D.ground D.raises r = Ground.all.find? fun g => isSo (¬ Listed S r ∧ Against S r g) := fun l => by
    unfold Desk.ground; rw [ite_eq_right fun h => l ((listed_iff is).mp h)]
    refine find_same _ fun g _ => ?_
    have := against_iff is (r := r) (g := g); have q := so_iff (P := ¬ Listed S r ∧ Against S r g)
    rw [Bool.eq_iff_iff, this, q]; exact (and_iff_right l).symm
  rcases (Classical.em r.WellMade).symm with m | m
  · rw [ite_eq_left (form.mpr m), ite_eq_left (.unmade r m)]; unfold whyBad; rw [ite_eq_left m]
  rw [ite_eq_right fun h => form.mp h m, ground]
  cases g : D.ground D.raises r with
  | some c =>
    have ⟨l, a⟩ := ground_some is g
    dsimp only; rw [ite_eq_left (.ground r c l a)]; unfold whyBad; rw [ite_eq_right (not_not_intro m), ← first l, g]
  | none =>
    dsimp only
    have clear := (ground_none is).mp g
    by_cases b : ¬ Listed S r ∧ ∃ x, S.there x ∧ x.name ∈ r.needs ∧ Bad S x ∧ ∀ y, S.there y → y.name = x.name → ¬ Good S y
    · obtain ⟨l, x, tx, n, bx, no⟩ := b
      rw [ite_eq_left (rests.mpr ⟨l, x, tx, n, bx, no⟩), ite_eq_left (.rests r x l n tx bx no)]; unfold whyBad; rw [ite_eq_right (not_not_intro m), ← first l, g]
    rw [ite_eq_right fun h => b (rests.mp h), ite_eq_right fun bad : Bad S r => by
      cases bad with
      | unmade _ no => exact no m
      | ground _ c l a => exact clear.elim l fun h => h c a
      | rests _ x l n t bad no => exact b ⟨l, x, t, n, bad, no⟩]
    by_cases gd : Good S r
    · rw [ite_eq_left (good.mpr gd), ite_eq_left gd]
      have th : (!D.there.contains r) = true ↔ ¬ S.there r := by rw [Bool.not_eq_true', ← Bool.not_eq_true, List.contains_iff_mem, is.there]
      rcases (Classical.em (S.there r)).symm with t | t
      · rw [ite_eq_left (th.mpr t), ite_eq_left t]
      rw [ite_eq_right fun h => th.mp h t, ite_eq_right (not_not_intro t)]
      have same : (D.ties D.notes).stand.contains r = true ↔ standing_ S r := List.contains_iff_mem.trans (standing_iff is ⟨t, w, gd⟩)
      by_cases st : standing_ S r
      · rw [ite_eq_left (same.mpr st), ite_eq_left st]
      · rw [ite_eq_right fun h => st (same.mp h), ite_eq_right st]
        have h := halted_iff is ⟨t, w, gd⟩
        by_cases c : Halted S (standing_ S) r
        · rw [ite_eq_left c, ite_eq_left (h.mpr c)]
        · rw [ite_eq_right c, ite_eq_right fun x => c (h.mp x)]
    · rw [ite_eq_right fun h => gd (good.mp h), ite_eq_right gd]; unfold whyWaits
      by_cases c1 : S.clouded r
      · rw [ite_eq_left c1, ite_eq_left ((is.clouded r).mpr c1)]
      rw [ite_eq_right c1, ite_eq_right fun h => c1 ((is.clouded r).mp h)]
      have al : (!D.allowed r) = true ↔ ∃ x, Takes S r x ∧ ¬ S.may r x := by
        rw [Bool.not_eq_true', ← Bool.not_eq_true, allowed_iff is]
        exact ⟨fun h => Classical.byContradiction fun no => h fun x t => Classical.byContradiction fun nm => no ⟨x, t, nm⟩, fun ⟨x, t, nm⟩ h => nm (h x t)⟩
      by_cases c2 : ∃ x, Takes S r x ∧ ¬ S.may r x
      · rw [ite_eq_left c2, ite_eq_left (al.mpr c2)]
      rw [ite_eq_right c2, ite_eq_right fun h => c2 (al.mp h)]
      have aw : (!D.awarded r) = true ↔ ∃ c, r.claims = some c ∧ ¬ Won S c.terms r.name c.much ∧ ¬ Shared S r c := by
        rw [Bool.not_eq_true', ← Bool.not_eq_true, awarded_iff is]
        exact ⟨fun h => Classical.byContradiction fun no => h fun c e => Classical.byContradiction fun n => no ⟨c, e, fun x => n (.inl x), fun x => n (.inr x)⟩, fun ⟨c, e, n1, n2⟩ h => (h c e).elim n1 n2⟩
      by_cases c3 : ∃ c, r.claims = some c ∧ ¬ Won S c.terms r.name c.much ∧ ¬ Shared S r c
      · rw [ite_eq_left c3, ite_eq_left (aw.mpr c3)]
      rw [ite_eq_right c3, ite_eq_right fun h => c3 (aw.mp h)]
      by_cases c4 : ∃ n, Absent S r n
      · rw [ite_eq_left c4, ite_eq_left ((absent_iff is).mpr c4)]
      · rw [ite_eq_right c4, ite_eq_right fun h => c4 ((absent_iff is).mp h)]
end

/-! ## The managers of today -/

namespace Ranks
variable {g : Grouping}
theorem fair_iff {r : Record} : fair r = true ↔ Fair r := by
  unfold fair Fair
  rw [Bool.and_eq_true, Bool.and_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, List.contains_iff_mem, Bool.or_eq_true, Bool.or_eq_true, bne_iff_ne, beq_iff_eq, decide_eq_true_eq, Bool.not_eq_true', and_assoc]
  refine and_congr_right fun _ => and_congr ?_ ?_
  · exact ⟨fun h e => h.resolve_left fun ne => ne e, fun h => (Classical.em (r.who = 0)).symm.imp id h⟩
  · cases gives r <;> simp
theorem about_iff {r : Record} {w k} : about g r w k = true ↔ About g r w k := by unfold about About; rw [Bool.and_eq_true, beq_iff_eq, fair_iff]
theorem can_iff {r : Record} : can g r = true ↔ ∃ w k, About g r w k := by
  unfold can About; rw [Bool.and_eq_true, fair_iff, Option.isSome_iff_exists]
  exact ⟨fun ⟨⟨⟨w, k⟩, e⟩, f⟩ => ⟨w, k, e, f⟩, fun ⟨w, k, e, f⟩ => ⟨⟨_, e⟩, f⟩⟩
theorem citedBy_iff {r : Record} {n} : citedBy r n = true ↔ CitedBy r n := by unfold citedBy CitedBy; cases n <;> simp
theorem covers_iff {r : Record} {n} : covers r n = true ↔ Covers r n := by unfold covers Covers; cases n <;> simp
theorem lifts_iff {r d : Record} : lifts r d = true ↔ Lifts r d := by simp [lifts, Lifts, and_assoc]
theorem goesOn_iff {r b : Record} : goesOn g r b = true ↔ GoesOn g r b := by
  unfold goesOn GoesOn
  rw [Bool.and_eq_true, Bool.and_eq_true, Bool.and_eq_true, Bool.and_eq_true, Bool.and_eq_true, List.contains_iff_mem, beq_iff_eq, fair_iff, decide_eq_true_eq, Bool.or_eq_true, Bool.not_eq_true']
  constructor
  · rintro ⟨⟨⟨⟨⟨a, b⟩, c⟩, d⟩, e⟩, f⟩; exact ⟨a, ⟨b, c⟩, d, e, fun p => f.resolve_left (by rw [p]; simp)⟩
  · rintro ⟨a, ⟨b, c⟩, d, e, f⟩; refine ⟨⟨⟨⟨⟨a, b⟩, c⟩, d⟩, e⟩, ?_⟩; cases h : past r
    · exact .inl rfl
    · exact .inr (f h)
theorem reaches_iff {d r b : Record} : reaches d r b = true ↔ Reaches d r b := by
  unfold reaches Reaches; rw [Bool.and_eq_true, decide_eq_true_eq, Bool.not_eq_true', ← Bool.not_eq_true, Bool.and_eq_true, List.contains_iff_mem, Bool.or_eq_true, lifts_iff, lifts_iff]
theorem within_iff {r a : Record} : within r a = true ↔ Within r a := by unfold within Within; cases past r <;> simp
theorem endings_iff {ok : List Record} {w k d} : d ∈ endings g ok w k ↔ Ending g (· ∈ ok) w k d := by
  have m : ∀ d, d ∈ ok.filter (fun d => about g d w k && !gives d) ↔ d ∈ ok ∧ About g d w k ∧ gives d = false := fun d => by rw [List.mem_filter, Bool.and_eq_true, about_iff, Bool.not_eq_true']
  unfold endings Ending; dsimp only
  rw [List.mem_filter, m, List.all_eq_true, and_assoc, and_assoc]
  refine and_congr_right fun _ => and_congr_right fun _ => and_congr_right fun _ => forall_congr' fun c => ?_
  have no : (!lifts c d) = true ↔ ¬ Lifts c d := by rw [← lifts_iff]; cases lifts c d <;> simp
  rw [m, no]
  exact ⟨fun h a b c => h ⟨a, b, c⟩, fun h ⟨a, b, c⟩ => h a b c⟩
theorem stands_iff {ok : List Record} {w k n r} (m : r ∈ ok) : stands g ok w k n r = true ↔ Stands g (· ∈ ok) w k n r := by
  unfold stands Stands
  rw [Bool.and_eq_true, Bool.and_eq_true, Bool.and_eq_true, about_iff, covers_iff, and_assoc, and_assoc, List.any_eq_true]
  refine ((and_iff_right m).symm).trans (and_congr_right fun _ => and_congr_right fun _ => and_congr_right fun _ => and_congr_right fun _ => exists_congr fun b => and_congr ?_ ?_)
  · unfold Through; rw [List.mem_cons]; refine or_congr .rfl ?_
    by_cases c : citedBy r n = true
    · rw [ite_eq_left c, List.mem_filter, goesOn_iff]; exact (and_iff_right (citedBy_iff.mp c)).symm
    · rw [ite_eq_right c]; exact ⟨fun h => (by cases h), fun h => absurd (citedBy_iff.mpr h.1) c⟩
  · rw [List.all_eq_true]
    refine forall_congr' fun d => (imp_congr_left endings_iff).trans (imp_congr_right fun _ => ?_)
    rw [Bool.or_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, reaches_iff, Option.any_eq_true]
    simp only [List.contains_iff_mem]
    exact ⟨fun h r => h.resolve_left fun no => no r, fun h => (Classical.em (Reaches d r b)).symm.imp id h⟩

theorem counting_right {T : Record → Prop} : ∀ m (l ok : List Record), l.length ≤ m → (∀ r ∈ l, T r ∧ ∃ w k, About g r w k) → (∀ r ∈ ok, Counts g T r) → (∀ r, Counts g T r → r ∈ ok ∨ r ∈ l) →
    ∀ r, r ∈ counting g m l ok ↔ Counts g T r := by
  intro m; induction m with
  | zero =>
    intro l ok len _ yes all r
    have : l = [] := by cases l with | nil => rfl | cons => simp at len
    subst this; exact ⟨yes r, fun c => (all r c).resolve_right (by simp)⟩
  | succ m ih =>
    intro l ok len is yes all
    unfold counting; dsimp only
    generalize ht : (l.map height).foldl min ((l.head?.map height).getD 0) = top
    have low : ∀ q ∈ l, top ≤ height q := fun q mq => by rw [← ht]; exact (min_le _ _).2 _ (List.mem_map_of_mem mq)
    have same : ∀ r, height r = top → ∀ a, Within r a → (Stands g (· ∈ ok) r.who .manage (some r) a ↔ Stands g (Counts g T) r.who .manage (some r) a) := fun r e a wi =>
      stands_same fun q lt _ => ⟨yes q, fun c => (all q c).resolve_right fun mq => by have := low q mq; have := wi.1; omega⟩
    have now : ∀ r ∈ l, height r = top → ((r.who == 0 || ok.any fun a => stands g ok r.who .manage (some r) a && within r a) = true ↔ Counts g T r) := fun r mr e => by
      rw [counts_iff, and_iff_right (is r mr), Bool.or_eq_true, beq_iff_eq, List.any_eq_true]
      refine or_congr .rfl (exists_congr fun a => ?_)
      constructor
      · rintro ⟨ma, h⟩; rw [Bool.and_eq_true, stands_iff ma, within_iff] at h; exact ⟨(same r e a h.2).mp h.1, h.2⟩
      · rintro ⟨st, wi⟩; have st := (same r e a wi).mpr st; exact ⟨st.1, by rw [Bool.and_eq_true, stands_iff st.1, within_iff]; exact ⟨st, wi⟩⟩
    refine ih _ _ ?_ (fun r mr => is r (List.mem_filter.mp mr).1) (fun r mr => ?_) fun r c => ?_
    · cases l with
      | nil => simp
      | cons a l =>
        have ⟨x, mx, ex⟩ : ∃ x ∈ a :: l, height x = top := by
          rcases min_in ((a :: l).map height) (((a :: l).head?.map height).getD 0) with h | h
          · exact ⟨a, .head _, by rw [← ht, h]; rfl⟩
          · have ⟨x, mx, e⟩ := List.mem_map.mp h; exact ⟨x, mx, by rw [← ht, e]⟩
        have := (List.length_filter_lt_length_iff_exists (p := fun r => height r != top)).mpr ⟨x, mx, by simp [ex]⟩
        omega
    · rcases List.mem_append.mp mr with h | h
      · exact yes r h
      · have ⟨ml, h⟩ := List.mem_filter.mp h; rw [Bool.and_eq_true, beq_iff_eq] at h; exact (now r ml h.1).mp h.2
    · rcases all r c with h | h
      · exact .inl (List.mem_append_left _ h)
      · by_cases e : height r = top
        · exact .inl (List.mem_append_right _ (List.mem_filter.mpr ⟨h, by rw [Bool.and_eq_true, beq_iff_eq]; exact ⟨e, (now r h e).mpr c⟩⟩))
        · exact .inr (List.mem_filter.mpr ⟨h, by simp [e]⟩)

/-- The two lists hold what they should. -/
structure Force.Is (F : Force) (g : Grouping) (T : Record → Prop) : Prop where
  counts : ∀ r, r ∈ F.counts ↔ Counts g T r
  backed : ∀ r, r ∈ F.backed ↔ Backed g T r
theorem force_right {l : List Record} {T : Record → Prop} (is : ∀ r, r ∈ l ↔ T r) : (force g l).Is g T where
  counts r := counting_right _ _ [] (Nat.le_refl _) (fun r m => by have ⟨a, b⟩ := List.mem_filter.mp m; exact ⟨(is r).mp a, can_iff.mp b⟩) (by simp)
    (fun r c => .inr (List.mem_filter.mpr ⟨(is r).mpr c.here, can_iff.mpr c.is⟩)) r
  backed r := by
    have m0 : ∀ r, r ∈ l.filter (can g) ↔ T r ∧ ∃ w k, About g r w k := fun r => by rw [List.mem_filter, is, can_iff]
    have up : Mono fun b r => r.who == 0 || b.any fun a => about g a r.who .manage && gives a && citedBy a (some r) && within r a := fun b b' s r h => by
      simp only [Bool.or_eq_true, List.any_eq_true] at h ⊢; exact h.imp id fun ⟨a, m, h⟩ => ⟨a, s a m, h⟩
    have fix := mem_found up (l.filter (can g))
    unfold force; dsimp only
    constructor
    · refine fun m => found_only (P := Backed g T) (fun b r old mr h => ?_) m
      have ⟨t, i⟩ := (m0 r).mp mr
      simp only [Bool.or_eq_true, List.any_eq_true, beq_iff_eq, Bool.and_eq_true, about_iff, citedBy_iff, within_iff] at h
      exact h.elim (.first r t i) fun ⟨a, ma, ⟨⟨to, yes⟩, ci⟩, wi⟩ => .under r a t i to yes ci wi (old a ma).2
    · intro b; induction b with
      | first r t i f => exact (fix r).mpr ⟨(m0 r).mpr ⟨t, i⟩, by simp [f]⟩
      | under r a t i to yes ci wi _ ih =>
        refine (fix r).mpr ⟨(m0 r).mpr ⟨t, i⟩, ?_⟩
        simp only [Bool.or_eq_true, List.any_eq_true, Bool.and_eq_true, about_iff, citedBy_iff, within_iff]; exact .inr ⟨a, ih, ⟨⟨to, yes⟩, ci⟩, wi⟩
section
variable {F : Force} {T : Record → Prop} (is : F.Is g T)
include is
theorem same_counts : (· ∈ F.counts) = Counts g T := funext fun r => propext (is.counts r)
theorem has_iff {w n x} : has g F w n x = true ↔ Has g T w n x := by
  unfold has Has; rw [Bool.or_eq_true, beq_iff_eq]; refine or_congr .rfl ?_
  cases h : g.of x with
  | none => simp
  | some k =>
    dsimp only; rw [List.any_eq_true]; simp only [Option.some.injEq, exists_eq_left']
    refine exists_congr fun r => ?_
    rw [Bool.and_eq_true, Bool.or_eq_true, bne_iff_ne, ← same_counts is]
    constructor
    · rintro ⟨m, h, p⟩; exact ⟨(stands_iff m).mp h, fun e => p.resolve_left fun ne => ne e⟩
    · rintro ⟨h, p⟩; exact ⟨h.1, (stands_iff h.1).mpr h, (Classical.em (x = .recall)).symm.imp id p⟩
theorem granted_iff {w k n} : granted g F w k n = true ↔ Granted g T w k n := by
  unfold granted Granted; rw [Bool.or_eq_true, beq_iff_eq, List.any_eq_true]
  simp only [is.counts, Bool.and_eq_true, about_iff, covers_iff, and_assoc]
theorem fallen_iff {w k n} : fallen g F w k n = true ↔ Fallen g T w k n := by
  unfold fallen Fallen; rw [List.any_eq_true]
  simp only [is.backed, Bool.and_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, List.contains_iff_mem, is.counts, about_iff, citedBy_iff, and_assoc]
theorem barred_iff {w k n} : barred g F w k n = true ↔ Barred g T w k n := by
  unfold barred Barred
  rw [Bool.or_eq_true, Bool.and_eq_true, Bool.or_eq_true, granted_iff is, fallen_iff is, List.any_eq_true]
  refine or_congr (and_congr (exists_congr fun d => ?_) (or_congr .rfl ?_)) .rfl
  · rw [endings_iff, same_counts is, Option.all_eq_true]; simp only [Bool.not_eq_true', ← Bool.not_eq_true, List.contains_iff_mem]
  · rw [Option.all_eq_true]
    refine forall_congr' fun c => imp_congr_right fun _ => ?_
    rw [List.all_eq_true]
    refine forall_congr' fun m => imp_congr_right fun _ => ?_
    rw [List.any_eq_true]
    refine exists_congr fun r => ?_
    rw [is.backed, Bool.and_eq_true, beq_iff_eq, Option.any_eq_true]
    constructor
    · rintro ⟨b, e, ⟨v, j⟩, t, q⟩
      have q : v = w := by simpa using q
      have ⟨_, _, a⟩ : ∃ w k, About g r w k := by cases b <;> assumption
      exact ⟨j, b, ⟨q ▸ t, a.2⟩, e⟩
    · rintro ⟨j, b, a, e⟩; exact ⟨b, e, _, a.1, by simp⟩
theorem shut_iff {w n x} : shut g F w n x = true ↔ Shut g T w n x := by
  unfold shut Shut; rw [Bool.and_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, has_iff is]
  refine and_congr_left fun _ => ?_
  cases g.of x with
  | none => simp
  | some k => simp [barred_iff is]
theorem says_iff {s : Record} : says g F s = true ↔ Says g T s := by
  unfold says Says
  cases h : s.body with
  | does l => exact ⟨fun h => (by cases h), fun ⟨⟨_, e⟩, _⟩ => by rw [h] at e; cases e⟩
  | says v =>
    dsimp only; rw [and_iff_right (show s.isWord from ⟨v, h⟩)]
    cases a : aboutRight s with
    | true => simp only [ite_true]; rw [List.contains_iff_mem, is.counts]
    | false =>
      simp only [Bool.false_eq_true, ite_false]; rw [Option.all_eq_true]
      exact ⟨fun h' v' x e t => by cases e; exact (has_iff is).mp (h' x t), fun h' x t => (has_iff is).mpr (h' v x rfl t)⟩
theorem once_iff {r : Record} : once g F r = true ↔ r.who = 0 ∨ ∃ k q, g.of .add = some k ∧ Backed g T q ∧ About g q r.who k ∧ gives q = true ∧ q.name ∈ r.under := by
  unfold once; rw [Bool.or_eq_true, beq_iff_eq]; refine or_congr .rfl ?_
  cases g.of .add with
  | none => simp
  | some k => dsimp only; rw [List.any_eq_true]; simp only [is.backed, Bool.and_eq_true, about_iff, List.contains_iff_mem, and_assoc, Option.some.injEq, exists_and_left, exists_eq_left']
end
end Ranks

theorem mem_allRecords {h : List Fact} {r : Record} : r ∈ allRecords h ↔ Here h r := by
  unfold allRecords Here; rw [List.mem_eraseDups, List.mem_filterMap]
  constructor
  · rintro ⟨f, m, e⟩; split at e
    · split at e
      · cases e; exact ⟨m, ‹_›⟩
      · cases e
    · cases e
  · rintro ⟨m, d⟩; exact ⟨_, m, by simp [d]⟩
theorem mem_part {h : List Fact} {p : Part} {r : Record} : r ∈ (allRecords h).filter (·.part == p) ↔ At h p r := by rw [List.mem_filter, mem_allRecords, beq_iff_eq]; rfl
theorem Ranks.hopeless_iff {g : Grouping} {s : Record} (w : s.isWord) : Ranks.hopeless g s = true ↔ ∀ h, ¬ (ranks g).counts h s := by
  by_cases d : s.doc = home
  · rw [Ranks.never_iff w d]
    unfold Ranks.hopeless Ranks.Hopeless
    simp only [d, bne_self_eq_false, Bool.false_or]
    cases Ranks.aboutRight s with
    | true =>
      simp only [↓reduceIte, Bool.or_eq_true, Bool.not_eq_true', Bool.and_eq_true, bne_iff_ne, ne_eq, beq_iff_eq]
      rw [← Bool.not_eq_true, Ranks.can_iff]
      exact or_congr ⟨fun n w k h => n ⟨w, k, h⟩, fun n ⟨w, k, h⟩ => n w k h⟩ .rfl
    | false =>
      simp only [Bool.false_eq_true, ↓reduceIte]
      obtain ⟨v, e⟩ := w; rw [e]; simp only [Option.any_eq_true, Bool.and_eq_true, Option.isNone_iff_eq_none, bne_iff_ne, ne_eq]
      exact ⟨fun ⟨x, t, n, z⟩ => ⟨v, x, rfl, t, n, z⟩, fun ⟨v', x, b, t, n, z⟩ => by cases b; exact ⟨x, t, n, z⟩⟩
  · unfold Ranks.hopeless; simp only [bne_iff_ne.mpr d, Bool.true_or, true_iff]
    exact fun h c => d c.1.2
/-- **The desk says what the managers of today say.** -/
theorem desk_right (g : Grouping) (h : List Fact) (p : Part) : (deskOf g h p).Is (stage (ranks g) h p) := by
  have F := Ranks.force_right (g := g) (fun r => mem_part (h := h) (p := p) (r := r)); have E := Ranks.force_right (g := g) (fun r => mem_part (h := h) (p := everywhere) (r := r))
  have here : ∀ {q r}, At h q r → r.part = q := fun a => a.2
  refine ⟨fun r => mem_part, (nodup_dups _).filter _, fun s => ?_, fun r x => ?_, fun r x => ?_, fun r => ?_, rfl, fun r => ?_, fun r w => Ranks.hopeless_iff w⟩
  · show s ∈ List.filter _ _ ++ List.filter _ _ ↔ (Here h s ∧ Ranks.Says g (At h s.part) s) ∧ Near p s.part
    rw [List.mem_append, List.mem_filter (as := (allRecords h).filter (·.part == p)), List.mem_filter (as := (allRecords h).filter (·.part == everywhere)), mem_part, mem_part, Ranks.says_iff F, Ranks.says_iff E]
    constructor
    · rintro (⟨a, b⟩ | ⟨a, b⟩)
      · exact ⟨⟨a.1, by rw [a.2]; exact b⟩, .inl a.2⟩
      · exact ⟨⟨a.1, by rw [a.2]; exact b⟩, .inr a.2⟩
    · rintro ⟨⟨a, b⟩, e | e⟩ <;> rw [e] at b
      · exact .inl ⟨⟨a, e⟩, b⟩
      · exact .inr ⟨⟨a, e⟩, b⟩
  · show (r.part == p && _) = true ↔ r.part = p ∧ Ranks.Has g (At h r.part) r.who (some r) x
    rw [Bool.and_eq_true, beq_iff_eq, Ranks.has_iff F]; exact and_congr_right fun e => by rw [e]
  · show (r.part == p && _) = true ↔ r.part = p ∧ Ranks.Shut g (At h r.part) r.who (some r) x
    rw [Bool.and_eq_true, beq_iff_eq, Ranks.shut_iff F]; exact and_congr_right fun e => by rw [e]
  · show (r.part == p && _) = true ↔ r.part = p ∧ ((r.who = 0 ∨ ∃ k q, g.of .add = some k ∧ Ranks.Backed g (At h r.part) q ∧ Ranks.About g q r.who k ∧ Ranks.gives q = true ∧ q.name ∈ r.under) ∨ Ranks.Has g (At h r.part) r.who (some r) .add)
    rw [Bool.and_eq_true, beq_iff_eq, Bool.or_eq_true, Ranks.once_iff F, Ranks.has_iff F]; exact and_congr_right fun e => by rw [e]
  · show (h.any _) = true ↔ ∃ q x l, .newer q x l ∈ h ∧ q.doc = home ∧ Near p q.part ∧ Ranks.Has g (At h q.part) q.who (some q) x ∧ r.name ∈ l ∧ (x.reaches = true ∨ q.who = r.who)
    rw [List.any_eq_true]
    constructor
    · rintro ⟨f, m, e⟩; split at e
      · rename_i q x l
        rw [Bool.and_eq_true, Bool.and_eq_true, Bool.and_eq_true, Bool.or_eq_true, Bool.or_eq_true, Bool.and_eq_true, Bool.and_eq_true, beq_iff_eq, beq_iff_eq, beq_iff_eq, beq_iff_eq, List.contains_iff_mem, Ranks.has_iff F, Ranks.has_iff E] at e
        obtain ⟨⟨⟨d, n⟩, z⟩, ⟨a, b⟩ | ⟨a, b⟩⟩ := e
        · exact ⟨q, x, l, m, d, .inl a, by rw [a]; exact b, n, z⟩
        · exact ⟨q, x, l, m, d, .inr a, by rw [a]; exact b, n, z⟩
      · cases e
    · rintro ⟨q, x, l, m, d, n, b, i, z⟩; refine ⟨_, m, ?_⟩; dsimp only
      rw [Bool.and_eq_true, Bool.and_eq_true, Bool.and_eq_true, Bool.or_eq_true, Bool.or_eq_true, Bool.and_eq_true, Bool.and_eq_true, beq_iff_eq, beq_iff_eq, beq_iff_eq, beq_iff_eq, List.contains_iff_mem, Ranks.has_iff F, Ranks.has_iff E]
      exact ⟨⟨⟨d, i⟩, z⟩, n.imp (fun e => ⟨e, by rw [← e]; exact b⟩) fun e => ⟨e, by rw [← e]; exact b⟩⟩

/-! ## The judge -/

variable {g : Grouping} {h k : List Fact} {p : Part} {r : Record}

/-- **The judge gives the verdict that the definitions give**, for every history and every record, with the reason. -/
theorem verdict_right (g : Grouping) (h : List Fact) (r : Record) : verdictOf g h r = answer (stage (ranks g) h r.part) r := judge_is (desk_right g h r.part) r
/-- And it says that something is final exactly if the definitions do. -/
theorem final_right (g : Grouping) (h : List Fact) (r : Record) : finalOf g h r = true ↔ Lasts (ranks g) h r := by
  have is := desk_right g h r.part
  unfold finalOf Lasts; dsimp only
  by_cases w : r.isWord
  · rw [ite_eq_left (word_iff.mpr w), Bool.and_eq_true, Bool.or_eq_true, List.contains_iff_mem, is.says, beq_iff_eq]
    refine Iff.trans ?_ ((or_iff_right fun h => h.1 w).trans (and_iff_right w)).symm
    rw [Ranks.for_good w]
    refine and_congr (and_iff_left (.inl rfl)) (or_congr .rfl ?_)
    obtain ⟨v, e⟩ := w; rw [e]; exact ⟨fun h => ⟨v, rfl, Option.isNone_iff_eq_none.mp h⟩, fun ⟨v', b, t⟩ => by cases b; exact Option.isNone_iff_eq_none.mpr t⟩
  · rw [ite_eq_right fun h => w (word_iff.mp h), firm_iff is]
    exact ⟨fun h => .inl ⟨w, h⟩, fun h => h.elim And.right fun h => absurd h.1 w⟩
/-- Only the records of that part matter, and those about every part, whatever came first and however often. -/
theorem verdict_near (s : Agree r.part h k) : verdictOf g h r = verdictOf g k r := by rw [verdict_right, verdict_right, stage_eq (ranks_lawful g) s]
theorem verdict_same (s : Same h k) (r : Record) : verdictOf g h r = verdictOf g k r := verdict_near (s.agree r.part)

/-! ## From what came to a verdict -/

theorem words_iff {s : Record} : s ∈ wordsOf g h ↔ (ranks g).counts h s := by
  unfold wordsOf; dsimp only; rw [List.mem_filter, mem_allRecords, Ranks.says_iff (Ranks.force_right fun r => mem_part)]; rfl
theorem opens_iff {keys : List Key} {m : Message} : opensOf g keys h m = true ↔ Opens (ranks g) keys h m := by
  have settled : ∀ n, settledIn (wordsOf g h) n = true ↔ SettledHere (ranks g) h n := fun n => by
    unfold settledIn SettledHere; rw [List.any_eq_true]
    refine exists_congr fun s => ?_
    rw [words_iff]
    constructor
    · rintro ⟨c, e⟩; split at e
      · exact ⟨_, _, c, ‹_›, List.contains_iff_mem.mp e⟩
      · cases e
    · rintro ⟨q, l, c, e, i⟩; exact ⟨c, by rw [e]; exact List.contains_iff_mem.mpr i⟩
  unfold opensOf Opens; dsimp only
  rw [Bool.and_eq_true, List.any_eq_true, List.all_eq_true]
  refine and_congr (exists_congr fun k => and_congr_right fun _ => by rw [Bool.or_eq_true, List.contains_iff_mem, List.contains_iff_mem]) (forall_congr' fun n => imp_congr_right fun _ => ?_)
  rw [Bool.or_eq_true, Bool.or_eq_true, Bool.or_eq_true, Bool.and_eq_true, settled n, or_assoc, or_assoc, List.any_eq_true, List.any_eq_true, List.any_eq_true, List.all_eq_true]
  refine or_congr (exists_congr fun r => and_congr mem_allRecords beq_iff_eq) (or_congr ?_ (or_congr (exists_congr fun s => and_congr words_iff beq_iff_eq) (and_congr_right fun _ => ?_)))
  · constructor
    · rintro ⟨f, i, e⟩; split at e
      · rw [Bool.and_eq_true, beq_iff_eq, beq_iff_eq] at e; exact ⟨_, i, e⟩
      · cases e
    · rintro ⟨r, i, e⟩; exact ⟨_, i, by dsimp only; rw [Bool.and_eq_true, beq_iff_eq, beq_iff_eq]; exact e⟩
  · refine ⟨fun h r i => (settled r.name).mp (h _ i), fun h f i => ?_⟩
    split
    · exact (settled _).mpr (h _ i)
    · rfl
/-- **It holds what a device may go by**, message by message. -/
theorem held_right (g : Grouping) (me : Owner) (l : List Event) : heldOf g me l = held (ranks g) me l := by
  classical
  have law := ranks_lawful g
  let ks := me.key :: typedKeys l
  have up : Mono fun o m => opensOf g ks (o.flatMap (·.facts)) m := fun o o' s m => by
    rw [opens_iff, opens_iff]; refine opens_up law (fun _ => id) fun f i => ?_
    have ⟨x, ix, y⟩ := List.mem_flatMap.mp i; exact List.mem_flatMap.mpr ⟨x, s x ix, y⟩
  have fix := mem_found up (mail l)
  have same : ∀ m ∈ mail l, (found (fun o m => opensOf g ks (o.flatMap (·.facts)) m) (mail l)).contains m = decide (∃ k, Opens (ranks g) ks (openedBy (ranks g) ks (mail l) k) m) := fun m im => by
    rw [Bool.eq_iff_iff, List.contains_iff_mem, decide_eq_true_eq]
    constructor
    · refine found_only (P := fun m => ∃ k, Opens (ranks g) ks (openedBy (ranks g) ks (mail l) k) m) fun o m old _ h => ?_
      refine (open_iff law ks (mail l)).mp (opens_up law (fun _ => id) (fun f i => ?_) (opens_iff.mp h))
      have ⟨x, ix, y⟩ := List.mem_flatMap.mp i; exact mem_evidence.mpr ⟨x, (old x ix).1, (old x ix).2, y⟩
    · rintro ⟨k, o⟩
      induction k generalizing m with
      | zero => exact (fix m).mpr ⟨im, opens_iff.mpr (opens_up law (fun _ => id) (fun f i => by cases i) o)⟩
      | succ k ih =>
        refine (fix m).mpr ⟨im, opens_iff.mpr (opens_up law (fun _ => id) (fun f i => ?_) o)⟩
        have ⟨x, ix, o', y⟩ := mem_opened.mp i; exact List.mem_flatMap.mpr ⟨x, ih x ix o', y⟩
  unfold heldOf held evidence; dsimp only
  rw [List.filter_congr same]
/-- **So the library that keeps the lines of the first layer gives the verdicts of the judge**, whatever happened to a device: messages, secrets, crashes, an older copy put back. Whatever a line says about verdicts, or about what is final, it
    says of the judge. -/
theorem meant_runs (K : Nat → Kind) (o : Placing) (me : Owner) (l : List Event) (r : Record) : let L := asMeant K (ranks g) o; let h := heldOf g me (remembers l)
    L.verdict (L.run me l) r = verdictOf g h r ∧ (L.final (L.run me l) r = finalOf g h r) := by
  intro L h
  have e : h = held (ranks g) me (remembers l) := held_right g me (remembers l)
  rw [e]
  refine ⟨?_, ?_⟩
  · rw [verdict_right]; show (asMeant K (ranks g) o).verdict ((asMeant K (ranks g) o).run me l) r = _; rw [ran]; rfl
  · rw [Bool.eq_iff_iff, final_right]; show (asMeant K (ranks g) o).final ((asMeant K (ranks g) o).run me l) r = true ↔ _; rw [ran]; exact so_iff
end Ecrdt.One
