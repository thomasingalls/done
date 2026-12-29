import Settle
import Stopping
import Counts
/-! **For acts that stop each other and need each other there is always one right answer that everybody finds**, and `settle` finds it.

    Nothing is asked of a history for that. Two records can have one name, and some can need each other in a circle, although neither can happen as long as names are drawn by chance. Those that need each
    other in a circle and count stand or fall together, and of two that share a name both go the same way. Which came first, and how often, makes no difference (`settle_same`). -/
namespace Ecrdt.One
section
variable {A : Type}
/-- Of finitely many things there is one to which nothing leads but what it leads to itself. -/
theorem first_in (r : A → A → Prop) (tr : ∀ {x y z}, r x y → r y z → r x z) : ∀ l : List A, l ≠ [] → ∃ m ∈ l, ∀ y ∈ l, r y m → r m y
  | [a], _ => ⟨a, by simp⟩
  | a :: b :: l, _ => by
    obtain ⟨m, i, lead⟩ := first_in r tr (b :: l) (by simp)
    by_cases h : r a m ∧ ¬ r m a
    · refine ⟨a, .head _, fun y my ya => ?_⟩
      rcases List.mem_cons.mp my with rfl | my
      · exact ya
      · exact tr h.1 (lead y my (tr ya h.1))
    · refine ⟨m, .tail _ i, fun y my ym => ?_⟩
      rcases List.mem_cons.mp my with rfl | my
      · exact Classical.byContradiction fun no => h ⟨ym, no⟩
      · exact lead y my ym
end
section
variable {A : Type} [BEq A] [LawfulBEq A] (name : A → Nat) (Stops Needs : A → A → Prop) (S : A → Prop)
/-- What is asked of acts that stop each other and need each other: whatever needs a name needs every act of that name; two of one name do not stop each other; and nobody stops what they had
    seen, or needs something that stops them. That holds of all records there can be, so nothing is asked of a history. -/
structure Fair : Prop where
  into : ∀ {e n}, Needs e n → S n
  twin : ∀ {e n m}, Needs e n → S m → name m = name n → Needs e m
  apart : ∀ {x e}, Stops x e → name x ≠ name e
  knew : ∀ {x y}, S x → Relation.TransGen Needs x y → ¬ Stops x y ∧ ¬ Stops y x
variable {name Stops Needs S} (fair : Fair name Stops Needs S) {leads needs stops : A → A → Bool}
  (hl : ∀ {x y}, S x → S y → (leads x y = true ↔ Leads Stops Needs S x y)) (hn : ∀ {x y}, S x → S y → (needs x y = true ↔ Relation.TransGen Needs x y))
  (hs : ∀ {x y}, S x → S y → (stops x y = true ↔ Stops x y))

omit [BEq A] [LawfulBEq A] in
theorem needs_leads {x y : A} (sub : S y) (into : ∀ {e n}, Needs e n → S n) (t : Relation.TransGen Needs x y) : Leads Stops Needs S y x := by
  induction t with
  | single h => exact .single ⟨sub, .inr h⟩
  | tail t h ih => exact Relation.TransGen.trans (.single ⟨sub, .inr h⟩) (ih (by cases t <;> exact into ‹_›))
omit [BEq A] [LawfulBEq A] in
/-- Nothing outside leads to it, and it needs nothing but what needs it. There is always one like that. -/
theorem some_first (into : ∀ {e n}, Needs e n → S n) (l : List A) (sub : ∀ e ∈ l, S e) (ne : l ≠ []) :
    ∃ m ∈ l, ∀ y ∈ l, (Leads Stops Needs S y m → Leads Stops Needs S m y) ∧ (Relation.TransGen Needs m y → Relation.TransGen Needs y m) := by
  have ⟨f, jf, lead⟩ := first_in (Leads Stops Needs S) (fun a b => Relation.TransGen.trans a b) l ne
  classical
  have ⟨m, jm, deep⟩ := first_in (fun x y => Relation.TransGen Needs y x) (fun a b => Relation.TransGen.trans b a) (l.filter fun m => decide (∀ y ∈ l, Leads Stops Needs S y m → Leads Stops Needs S m y))
    (List.ne_nil_of_mem (List.mem_filter.mpr ⟨jf, by simpa using lead⟩))
  have ⟨im, fm⟩ := List.mem_filter.mp jm; simp only [decide_eq_true_eq] at fm
  refine ⟨m, im, fun y iy => ⟨fm y iy, fun t => deep y (List.mem_filter.mpr ⟨iy, ?_⟩) t⟩⟩
  have ym := needs_leads (Stops := Stops) (sub y iy) into t
  simp only [decide_eq_true_eq]
  exact fun z iz zy => ym.trans (fm z iz (zy.trans ym))

theorem min_le (l : List Nat) (a : Nat) : l.foldl min a ≤ a ∧ ∀ x ∈ l, l.foldl min a ≤ x := by
  induction l generalizing a with
  | nil => simp
  | cons b l ih =>
    have ⟨h, k⟩ := ih (min a b); rw [List.foldl_cons]
    exact ⟨by omega, fun x m => (List.mem_cons.mp m).elim (fun e => by subst e; omega) (k x)⟩
theorem min_in (l : List Nat) (a : Nat) : l.foldl min a = a ∨ l.foldl min a ∈ l := by
  induction l generalizing a with
  | nil => simp
  | cons b l ih =>
    rw [List.foldl_cons]
    rcases ih (min a b) with h | h
    · rw [h]; rcases Nat.le_total a b with q | q
      · exact .inl (Nat.min_eq_left q)
      · exact .inr (by rw [Nat.min_eq_right q]; exact .head _)
    · exact .inr (.tail _ h)
/-- The least name in a list, as `settle` and `Ranks.counting` ask for it. -/
abbrev low (name : A → Nat) (l : List A) : Nat := (l.map name).foldl min ((l.head?.map name).getD 0)
omit [BEq A] [LawfulBEq A] in
theorem low_le (name : A → Nat) (l : List A) : ∀ x ∈ l, low name l ≤ name x := fun _ m => (min_le _ _).2 _ (List.mem_map_of_mem m)
omit [BEq A] [LawfulBEq A] in
theorem low_is (name : A → Nat) (l : List A) (ne : l ≠ []) : ∃ x ∈ l, name x = low name l := by
  cases l with
  | nil => exact absurd rfl ne
  | cons a l =>
    rcases min_in ((a :: l).map name) (((a :: l).head?.map name).getD 0) with h | h
    · exact ⟨a, .head _, by unfold low; rw [h]; rfl⟩
    · have ⟨x, mx, e⟩ := List.mem_map.mp h; exact ⟨x, mx, e⟩
omit [BEq A] [LawfulBEq A] in
theorem low_same {l l' : List A} (e : ∀ x, x ∈ l ↔ x ∈ l') : low name l = low name l' := by
  by_cases ne : l = []
  · subst ne; have : l' = [] := List.eq_nil_iff_forall_not_mem.mpr fun x m => by simpa using (e x).mpr m
    rw [this]
  have ne' : l' ≠ [] := fun h => ne (List.eq_nil_iff_forall_not_mem.mpr fun x m => by simpa [h] using (e x).mp m)
  have ⟨x, ix, ex⟩ := low_is name l ne; have ⟨y, iy, ey⟩ := low_is name l' ne'
  have := low_le name l' x ((e x).mp ix); have := low_le name l y ((e y).mpr iy); omega

/-- What the rounds before leave. `l` is still open, and `st` stands. -/
structure Open (Stops Needs : A → A → Prop) (S : A → Prop) (l st : List A) : Prop where
  sub : ∀ e ∈ l, S e
  is : ∀ e ∈ st, S e
  off : ∀ e ∈ l, e ∉ st
  needs : ∀ e ∈ l, ∀ n, Needs e n → n ∈ l ∨ n ∈ st
  closed : ∀ e ∈ st, ∀ n, Needs e n → n ∈ st
  still : ∀ x ∈ st, ∀ e ∈ l, ¬ Stops x e ∧ ¬ Stops e x

/-- One round. `free` stands now, and what is in `falls` falls, with all that needs it. -/
structure Turn (name : A → Nat) (Stops Needs : A → A → Prop) (S : A → Prop) (l free falls rest : List A) : Prop where
  now : ∀ x, x ∈ free ↔ x ∈ l ∧ ∀ y ∈ l, (x = y ∨ Relation.TransGen Needs x y) → ∀ z ∈ l, ¬ Stops z y
  stays : ∀ x, x ∈ rest ↔ x ∈ l ∧ x ∉ free ∧ ∀ y ∈ falls, ¬ (x = y ∨ Relation.TransGen Needs x y)
  open_ : ∀ y ∈ falls, y ∈ l
  less : ∀ m ∈ l, m ∉ rest → rest.length < l.length
  /-- Either somebody who stands now stops it. -/
  one : free ≠ [] → ∀ y, y ∈ falls ↔ y ∈ l ∧ ∃ m ∈ free, Stops m y
  /-- Or nobody stands, and it is one of those that nothing outside leads to, and that need nothing but what needs them. All of these have one name. -/
  tie : free = [] → l ≠ [] → falls ≠ [] ∧ (∀ x ∈ falls, ∀ y ∈ falls, name x = name y) ∧
    ∀ m ∈ falls, ∀ y ∈ l, (Leads Stops Needs S y m → Leads Stops Needs S m y) ∧ (Relation.TransGen Needs m y → Relation.TransGen Needs y m)
omit [BEq A] [LawfulBEq A] in
theorem Turn.shorter {l free falls rest : List A} (ro : Turn name Stops Needs S l free falls rest) (ne : l ≠ []) {k : Nat} (len : l.length ≤ k + 1) : rest.length ≤ k := by
  have ⟨m, ml, no⟩ : ∃ m ∈ l, m ∉ rest := by
    by_cases f : free = []
    · have ⟨m, im⟩ := List.exists_mem_of_ne_nil _ (ro.tie f ne).1
      exact ⟨m, ro.open_ m im, fun h => ((ro.stays m).mp h).2.2 m im (.inl rfl)⟩
    · have ⟨m, im⟩ := List.exists_mem_of_ne_nil _ f
      exact ⟨m, ((ro.now m).mp im).1, fun h => ((ro.stays m).mp h).2.1 im⟩
  have := ro.less m ml no; omega
include hl hn hs in
theorem round_is {l : List A} (sub : ∀ e ∈ l, S e) (into : ∀ {e n}, Needs e n → S n) :
    let free := l.filter fun m => l.all fun y => !(m == y || needs m y) || !l.any (stops · y)
    let first := l.filter fun m => l.all fun y => (!leads y m || leads m y) && (!needs m y || needs y m)
    let falls := if free.isEmpty then first.filter (name · == low name first) else l.filter fun y => free.any (stops · y)
    Turn name Stops Needs S l free falls (l.filter fun x => !free.contains x && !falls.any fun y => x == y || needs x y) := by
  intro free first falls
  have fr : ∀ x, x ∈ free ↔ x ∈ l ∧ ∀ y ∈ l, (x = y ∨ Relation.TransGen Needs x y) → ∀ z ∈ l, ¬ Stops z y := fun x => by
    rw [List.mem_filter, List.all_eq_true]
    refine and_congr_right fun ix => forall_congr' fun y => forall_congr' fun iy => ?_
    have a : (x == y || needs x y) = true ↔ (x = y ∨ Relation.TransGen Needs x y) := by rw [Bool.or_eq_true, beq_iff_eq, hn (sub x ix) (sub y iy)]
    have b : l.any (stops · y) = true ↔ ∃ z ∈ l, Stops z y := by rw [List.any_eq_true]; exact exists_congr fun z => and_congr_right fun iz => hs (sub z iz) (sub y iy)
    rw [← a, Bool.or_eq_true, Bool.not_eq_true', Bool.not_eq_true', ← Bool.not_eq_true, ← Bool.not_eq_true, b]
    exact ⟨fun h r z iz s => h.elim (fun h => h r) fun h => h ⟨z, iz, s⟩, fun h => (Classical.em _).symm.imp id fun r ⟨z, iz, s⟩ => h r z iz s⟩
  have fi : ∀ m, m ∈ first ↔ m ∈ l ∧ ∀ y ∈ l, (Leads Stops Needs S y m → Leads Stops Needs S m y) ∧ (Relation.TransGen Needs m y → Relation.TransGen Needs y m) := fun m => by
    rw [List.mem_filter, List.all_eq_true]
    refine and_congr_right fun im => forall_congr' fun y => forall_congr' fun iy => ?_
    rw [Bool.and_eq_true, ← hl (sub y iy) (sub m im), ← hl (sub m im) (sub y iy), ← hn (sub y iy) (sub m im), ← hn (sub m im) (sub y iy)]
    cases leads y m <;> cases leads m y <;> cases needs m y <;> cases needs y m <;> simp
  have fa : ∀ y ∈ falls, y ∈ l := fun y m => by
    simp only [falls] at m; split at m
    · exact ((fi y).mp (List.mem_filter.mp m).1).1
    · exact (List.mem_filter.mp m).1
  refine ⟨fr, fun x => ?_, fa, fun m im no => List.length_filter_lt_length_iff_exists.mpr ⟨m, im, fun h => no (List.mem_filter.mpr ⟨im, h⟩)⟩, fun ne y => ?_, fun e ne => ?_⟩
  · rw [List.mem_filter, Bool.and_eq_true, Bool.not_eq_true', Bool.not_eq_true', ← Bool.not_eq_true, ← Bool.not_eq_true, List.contains_iff_mem, List.any_eq_true]
    refine and_congr_right fun ix => and_congr_right fun _ => ⟨fun h y my r => h ⟨y, my, ?_⟩, fun h ⟨y, my, r⟩ => h y my ?_⟩
    · rw [Bool.or_eq_true, beq_iff_eq, hn (sub x ix) (sub y (fa y my))]; exact r
    · rw [Bool.or_eq_true, beq_iff_eq, hn (sub x ix) (sub y (fa y my))] at r; exact r
  · simp only [falls]; rw [ite_eq_right (by rw [List.isEmpty_iff]; exact ne), List.mem_filter, List.any_eq_true]
    exact and_congr_right fun iy => exists_congr fun m => and_congr_right fun im => hs (sub m ((fr m).mp im).1) (sub y iy)
  · have q : falls = first.filter (name · == low name first) := by simp only [falls]; rw [ite_eq_left (by rw [e]; rfl)]
    have ⟨m, im, h⟩ := some_first (Stops := Stops) (Needs := Needs) (S := S) into l sub ne
    have ⟨m0, i0, n0⟩ := low_is name first (List.ne_nil_of_mem ((fi m).mpr ⟨im, h⟩))
    rw [q]
    refine ⟨List.ne_nil_of_mem (List.mem_filter.mpr ⟨i0, by simp [n0]⟩), fun x mx y my => ?_, fun m im => ((fi m).mp (List.mem_filter.mp im).1).2⟩
    have a := (List.mem_filter.mp mx).2; have b := (List.mem_filter.mp my).2; rw [beq_iff_eq] at a b; exact a.trans b.symm

section
variable {l st free falls rest : List A} (op : Open Stops Needs S l st) (ro : Turn name Stops Needs S l free falls rest)
include fair op ro
omit [BEq A] [LawfulBEq A] fair in
theorem round_open : Open Stops Needs S rest (st ++ free) where
  sub e i := op.sub e ((ro.stays e).mp i).1
  is e i := (List.mem_append.mp i).elim (op.is e) fun i => op.sub e ((ro.now e).mp i).1
  off e i j := (List.mem_append.mp j).elim (op.off e ((ro.stays e).mp i).1) ((ro.stays e).mp i).2.1
  needs e i n h := by
    have ⟨il, _, ng⟩ := (ro.stays e).mp i
    rcases op.needs e il n h with j | j
    · by_cases w : n ∈ free
      · exact .inr (List.mem_append_right _ w)
      · exact .inl ((ro.stays n).mpr ⟨j, w, fun y my r => ng y my (.inr (r.elim (fun q => q ▸ .single h) fun r => .trans (.single h) r))⟩)
    · exact .inr (List.mem_append_left _ j)
  closed e i n h := by
    rcases List.mem_append.mp i with i | i
    · exact List.mem_append_left _ (op.closed e i n h)
    · have ⟨il, q⟩ := (ro.now e).mp i
      rcases op.needs e il n h with j | j
      · exact List.mem_append_right _ ((ro.now n).mpr ⟨j, fun y iy r => q y iy (.inr (r.elim (fun q => q ▸ .single h) fun r => .trans (.single h) r))⟩)
      · exact List.mem_append_left _ j
  still x i e j := by
    have ⟨il, _, ng⟩ := (ro.stays e).mp j
    rcases List.mem_append.mp i with i | i
    · exact op.still x i e il
    · refine ⟨fun h => ng e ((ro.one (List.ne_nil_of_mem i) e).mpr ⟨il, x, i, h⟩) (.inl rfl), ((ro.now x).mp i).2 x ((ro.now x).mp i).1 (.inl rfl) e il⟩
omit [BEq A] [LawfulBEq A] in
/-- Whoever falls because of a circle is stopped by somebody in that circle, or needs somebody who is. And whoever stops them stays open. -/
theorem round_tie (none_ : free = []) {m : A} (im : m ∈ falls) : ∃ y ∈ l, (m = y ∨ Relation.TransGen Needs m y ∧ Relation.TransGen Needs y m) ∧ ∃ z ∈ rest, Stops z y := by
  have ml := ro.open_ m im
  have ⟨_, names, first⟩ := ro.tie none_ (List.ne_nil_of_mem ml)
  have nf : m ∉ free := by rw [none_]; simp
  have ⟨y, iy, r, z, iz, s⟩ : ∃ y ∈ l, (m = y ∨ Relation.TransGen Needs m y) ∧ ∃ z ∈ l, Stops z y := Classical.byContradiction fun no =>
    nf ((ro.now m).mpr ⟨ml, fun y iy r z iz s => no ⟨y, iy, r, z, iz, s⟩⟩)
  refine ⟨y, iy, r.imp id fun r => ⟨r, (first m im y iy).2 r⟩, z, (ro.stays z).mpr ⟨iz, by rw [none_]; simp, fun m' im' q => ?_⟩, s⟩
  have ml' := ro.open_ m' im'
  -- Whoever stops one of them neither is nor needs another of that name.
  have reach : ∀ {a}, Relation.TransGen Needs a m' → Relation.TransGen Needs a m := fun t => by
    cases t with
    | single h => exact .single (fair.twin h (op.sub m ml) (names m im m' im'))
    | tail t h => exact .tail t (fair.twin h (op.sub m ml) (names m im m' im'))
  have clash : Relation.TransGen Needs z m → False := fun t => (fair.knew (op.sub z iz) (r.elim (fun q => q ▸ t) t.trans)).1 s
  rcases q with rfl | t
  · rcases r with rfl | r
    · exact fair.apart s (names z im' m im)
    · -- Then somebody needs a record of that name, so the two need each other.
      have mm := r.trans ((first m im y iy).2 r)
      have mz : Relation.TransGen Needs m z := by
        cases mm with
        | single h => exact .single (fair.twin h (op.sub z iz) (names z im' m im))
        | tail t h => exact .tail t (fair.twin h (op.sub z iz) (names z im' m im))
      exact clash ((first m im z iz).2 mz)
  · exact clash (reach t)
end

include fair hl hn hs in
theorem settle_right : ∀ k (l st : List A), l.length ≤ k → Open Stops Needs S l st → let r := settle name leads needs stops k l st
    (∀ x ∈ st, x ∈ r) ∧ (∀ x ∈ r, x ∈ st ∨ x ∈ l) ∧
    (∀ e, (∀ y ∈ l, Leads Stops Needs S y e → Leads Stops Needs S e y) → (∃ x ∈ l, Leads Stops Needs S x e ∧ Leads Stops Needs S e x) → ∃ x ∈ r, Leads Stops Needs S x e ∧ Leads Stops Needs S e x) ∧
    ∀ e ∈ l, (e ∈ r → (∀ x ∈ r, ¬ Stops x e) ∧ ∀ n, Needs e n → n ∈ r) ∧
      (e ∉ r → (∃ x ∈ r, Stops x e) ∨ (∃ n ∈ l, Needs e n ∧ n ∉ r) ∨ (∃ z, S z ∧ Stops z e ∧ Leads Stops Needs S e z) ∧ ∃ x ∈ r, Leads Stops Needs S x e ∧ Leads Stops Needs S e x) := by
  intro k; induction k with
  | zero => intro l st len _; cases l with | nil => simp [settle] | cons => simp at len
  | succ k ih =>
    intro l st len op
    have ro := round_is (name := name) hl hn hs op.sub fair.into
    unfold settle; dsimp only at ro ⊢
    generalize (l.filter fun m => l.all fun y => !(m == y || needs m y) || !l.any (stops · y)) = free at ro ⊢
    generalize (if free.isEmpty then _ else _ : List A) = falls at ro ⊢
    generalize (l.filter fun x => !free.contains x && !falls.any fun y => x == y || needs x y) = rest at ro ⊢
    by_cases ne : l = []
    · subst ne
      have : free = [] ∧ rest = [] := ⟨List.eq_nil_iff_forall_not_mem.mpr fun _ m => by simpa using ((ro.now _).mp m).1, List.eq_nil_iff_forall_not_mem.mpr fun _ m => by simpa using ((ro.stays _).mp m).1⟩
      rw [this.1, this.2, List.append_nil]; exact ih [] st (by simp) op
    have op' := round_open op ro
    have less := ro.shorter ne len
    have ⟨old, only, mates, all⟩ := ih rest (st ++ free) less op'
    generalize settle name leads needs stops k rest (st ++ free) = r at old only mates all
    have rl : ∀ x ∈ rest, x ∈ l := fun x i => ((ro.stays x).mp i).1
    have fl : ∀ x ∈ free, x ∈ l := fun x i => ((ro.now x).mp i).1
    -- What is neither standing now nor open any more has fallen.
    have fell : ∀ x ∈ l, x ∉ free → x ∉ rest → ∃ y ∈ falls, x = y ∨ Relation.TransGen Needs x y := fun x ix nf nr =>
      Classical.byContradiction fun no => nr ((ro.stays x).mpr ⟨ix, nf, fun y iy r => no ⟨y, iy, r⟩⟩)
    have out : ∀ x ∈ l, (∃ y ∈ falls, x = y ∨ Relation.TransGen Needs x y) → x ∉ r := fun x ix ⟨y, iy, q⟩ ir => by
      rcases only x ir with i | i
      · rcases List.mem_append.mp i with i | i
        · exact op.off x ix i
        · have ⟨m, im, s⟩ := ((ro.one (List.ne_nil_of_mem i) y).mp iy).2
          exact ((ro.now x).mp i).2 y (ro.open_ y iy) q m (fl m im) s
      · exact ((ro.stays x).mp i).2.2 y iy q
    -- Whoever needs something that was open needs it by way of something that was open.
    have step : ∀ {e y}, e ∈ l → y ∈ l → Relation.TransGen Needs e y → ∃ n ∈ l, Needs e n ∧ (n = y ∨ Relation.TransGen Needs n y) := fun {e y} ie iy t => by
      have ⟨n, h, on⟩ : ∃ n, Needs e n ∧ (n = y ∨ Relation.TransGen Needs n y) := by
        clear iy
        induction t with
        | single h => exact ⟨_, h, .inl rfl⟩
        | tail _ h ih => obtain ⟨n, a, b⟩ := ih; exact ⟨n, a, .inr (b.elim (fun q => q ▸ .single h) fun b => .tail b h)⟩
      have stay : ∀ {x y}, x ∈ st → Relation.TransGen Needs x y → y ∈ st := fun ix t => by
        induction t with | single h => exact op.closed _ ix _ h | tail _ h ih => exact op.closed _ ih _ h
      exact ⟨n, (op.needs e ie n h).resolve_right fun j => op.off y iy (on.elim (fun q => q ▸ j) (stay j)), h, on⟩
    have lead : ∀ {x y}, y ∈ l → (x = y ∨ Relation.TransGen Needs x y) → ∀ {z}, Leads Stops Needs S z y → Leads Stops Needs S z x := fun iy q _ t =>
      q.elim (fun q => q ▸ t) fun q => t.trans (needs_leads (op.sub _ iy) fair.into q)
    refine ⟨fun x i => old x (List.mem_append_left _ i), fun x i => (only x i).elim (fun i => (List.mem_append.mp i).imp id (fl x)) fun i => .inr (rl x i), fun e src ⟨x, ix, xe, ex⟩ => ?_, fun e ie => ?_⟩
    · -- In that circle somebody is still open, or stands now.
      by_cases xf : x ∈ free
      · exact ⟨x, old x (List.mem_append_right _ xf), xe, ex⟩
      by_cases xr : x ∈ rest
      · exact mates e (fun y iy => src y (rl y iy)) ⟨x, xr, xe, ex⟩
      have ⟨y, iy, q⟩ := fell x ix xf xr
      by_cases f : free = []
      · have ⟨y', iy', q', z, iz, s⟩ := round_tie fair op ro f iy
        have ze := (lead (ro.open_ y iy) q (lead iy' (q'.imp id And.left) (.single ⟨op.sub z (rl z iz), .inl s⟩))).trans xe
        exact mates e (fun y iy => src y (rl y iy)) ⟨z, iz, ze, src z (rl z iz) ze⟩
      · have ⟨m, im, s⟩ := ((ro.one f y).mp iy).2
        have me := (lead (ro.open_ y iy) q (.single ⟨op.sub m (fl m im), .inl s⟩)).trans xe
        exact ⟨m, old m (List.mem_append_right _ im), me, src m (fl m im) me⟩
    by_cases er : e ∈ rest
    · have ⟨yes, no⟩ := all e er
      exact ⟨yes, fun h => (no h).imp id (Or.imp (fun ⟨n, i, q⟩ => ⟨n, rl n i, q⟩) id)⟩
    by_cases ef : e ∈ free
    · refine ⟨fun _ => ⟨fun x ix s => ?_, fun n h => old n (op'.closed e (List.mem_append_right _ ef) n h)⟩, fun no => absurd (old e (List.mem_append_right _ ef)) no⟩
      have q := ((ro.now e).mp ef).2 e ie (.inl rfl)
      rcases only x ix with i | i
      · exact (List.mem_append.mp i).elim (fun i => (op.still x i e ie).1 s) fun i => q x (fl x i) s
      · exact q x (rl x i) s
    have ⟨y, iy, q⟩ := fell e ie ef er
    refine ⟨fun h => absurd h (out e ie ⟨y, iy, q⟩), fun _ => ?_⟩
    rcases q with rfl | q
    · by_cases f : free = []
      · have ⟨y', iy', q', z, iz, s⟩ := round_tie fair op ro f iy
        rcases q' with rfl | ⟨q', q2⟩
        · have src := fun y iy' => ((ro.tie f ne).2.2 e iy y iy').1
          have ze : Leads Stops Needs S z e := .single ⟨op.sub z (rl z iz), .inl s⟩
          have ez := src z (rl z iz) ze
          exact .inr (.inr ⟨⟨z, op.sub z (rl z iz), s, ez⟩, mates e (fun y iy => src y (rl y iy)) ⟨z, iz, ze, ez⟩⟩)
        · have ⟨n, inn, h, on⟩ := step ie iy' q'
          exact .inr (.inl ⟨n, inn, h, out n inn ⟨e, iy, .inr (on.elim (fun e => e ▸ q2) fun t => t.trans q2)⟩⟩)
      · have ⟨m, im, s⟩ := ((ro.one f e).mp iy).2
        exact .inl ⟨m, old m (List.mem_append_right _ im), s⟩
    · have ⟨n, inn, h, on⟩ := step ie (ro.open_ y iy) q
      exact .inr (.inl ⟨n, inn, h, out n inn ⟨y, iy, on⟩⟩)
omit [LawfulBEq A] in
theorem settle_none (k : Nat) (st : List A) : settle name leads needs stops k [] st = st := by
  induction k generalizing st with | zero => rfl | succ k ih => simp only [settle, List.filter_nil, List.append_nil]; exact ih st
include fair hl hn hs in
/-- **Which came first makes no difference**, nor does how often something came. -/
theorem settle_same {leads' needs' stops' : A → A → Bool} (same : ∀ {x y}, S x → S y → leads x y = leads' x y ∧ needs x y = needs' x y ∧ stops x y = stops' x y) :
    ∀ k k' (l l' st st' : List A), l.length ≤ k → l'.length ≤ k' → (∀ e ∈ l, S e) → (∀ x, x ∈ l ↔ x ∈ l') → (∀ x, x ∈ st ↔ x ∈ st') →
      ∀ x, x ∈ settle name leads needs stops k l st ↔ x ∈ settle name leads' needs' stops' k' l' st' := by
  intro k; induction k with
  | zero =>
    intro k' l l' st st' len _ _ e e' x
    have : l = [] := by cases l with | nil => rfl | cons => simp at len
    subst this; have : l' = [] := List.eq_nil_iff_forall_not_mem.mpr fun x m => by simpa using (e x).mpr m
    rw [this, settle_none, settle_none]; exact e' x
  | succ k ih =>
    intro k' l l' st st' len len' sub e e' x
    by_cases ne : l = []
    · subst ne; have : l' = [] := List.eq_nil_iff_forall_not_mem.mpr fun x m => by simpa using (e x).mpr m
      rw [this, settle_none, settle_none]; exact e' x
    cases k' with
    | zero => exact absurd (List.eq_nil_iff_forall_not_mem.mpr fun x m => by
        have : l' = [] := by cases l' with | nil => rfl | cons => simp at len'
        simpa [this] using (e x).mp m) ne
    | succ k' =>
    have ne' : l' ≠ [] := fun h => ne (List.eq_nil_iff_forall_not_mem.mpr fun x m => by simpa [h] using (e x).mp m)
    have ro := round_is (name := name) hl hn hs sub fair.into
    have ro' := round_is (name := name) (leads := leads') (needs := needs') (stops := stops') (l := l') (fun x y => by rw [← (same x y).1]; exact hl x y) (fun x y => by rw [← (same x y).2.1]; exact hn x y)
      (fun x y => by rw [← (same x y).2.2]; exact hs x y) (fun y m => sub y ((e y).mpr m)) fair.into
    unfold settle; dsimp only at ro ro' ⊢
    have F : ∀ m, m ∈ (l.filter fun m => l.all fun y => (!leads y m || leads m y) && (!needs m y || needs y m)) ↔ m ∈ (l'.filter fun m => l'.all fun y => (!leads' y m || leads' m y) && (!needs' m y || needs' y m)) := fun m => by
      rw [List.mem_filter, List.mem_filter, List.all_eq_true, List.all_eq_true, e m]
      refine and_congr_right fun im => forall_congr' fun y => (imp_congr_left (e y)).trans (forall_congr' fun iy => ?_)
      have a := same (sub y ((e y).mpr iy)) (sub m ((e m).mpr im)); have b := same (sub m ((e m).mpr im)) (sub y ((e y).mpr iy))
      rw [a.1, a.2.1, b.1, b.2.1]
    generalize (l.filter fun m => l.all fun y => (!leads y m || leads m y) && (!needs m y || needs y m)) = first at F ro ⊢
    generalize (l'.filter fun m => l'.all fun y => (!leads' y m || leads' m y) && (!needs' m y || needs' y m)) = first' at F ro' ⊢
    generalize (l.filter fun m => l.all fun y => !(m == y || needs m y) || !l.any (stops · y)) = free at ro ⊢
    generalize (l'.filter fun m => l'.all fun y => !(m == y || needs' m y) || !l'.any (stops' · y)) = free' at ro' ⊢
    have E : ∀ x, x ∈ free ↔ x ∈ free' := fun x => by
      rw [ro.now, ro'.now, e x]
      exact and_congr_right fun _ => forall_congr' fun y => (imp_congr_left (e y)).trans (forall_congr' fun _ => forall_congr' fun _ => forall_congr' fun z => imp_congr_left (e z))
    have eq : free = [] ↔ free' = [] := by
      constructor <;> exact fun h => List.eq_nil_iff_forall_not_mem.mpr fun x m => by first | simpa [h] using (E x).mpr m | simpa [h] using (E x).mp m
    generalize hq : (if free.isEmpty then first.filter (name · == low name first) else l.filter fun y => free.any (stops · y)) = falls at ro ⊢
    generalize hq' : (if free'.isEmpty then first'.filter (name · == low name first') else l'.filter fun y => free'.any (stops' · y)) = falls' at ro' ⊢
    have G : ∀ x, x ∈ falls ↔ x ∈ falls' := fun x => by
      by_cases f : free = []
      · rw [← hq, ← hq', ite_eq_left (by rw [f]; rfl), ite_eq_left (by rw [eq.mp f]; rfl), List.mem_filter, List.mem_filter, F x, low_same F]
      · rw [ro.one f, ro'.one (fun h => f (eq.mpr h)), e x]; exact and_congr_right fun _ => exists_congr fun m => and_congr_left' (E m)
    generalize (l.filter fun x => !free.contains x && !falls.any fun y => x == y || needs x y) = rest at ro ⊢
    generalize (l'.filter fun x => !free'.contains x && !falls'.any fun y => x == y || needs' x y) = rest' at ro' ⊢
    refine ih k' rest rest' _ _ (ro.shorter ne len) (ro'.shorter ne' len') (fun y m => sub y ((ro.stays y).mp m).1) (fun y => ?_) (fun y => ?_) x
    · rw [ro.stays, ro'.stays, e y, E y]
      exact and_congr_right fun _ => and_congr_right fun _ => forall_congr' fun z => imp_congr_left (G z)
    · rw [List.mem_append, List.mem_append, e' y, E y]
end

/-! ## For records -/

theorem rested {S : Stage} {x y : Record} (t : Relation.TransGen (Rests S) x y) : Fit S y := by cases t <;> rename_i q <;> exact q.2.1
/-- Whoever needs something had seen it, and so on back. Records that count and need each other therefore never stop each other. That holds for any records there can be, also where two have one
    name, or where they name each other in a circle. -/
theorem fair (S : Stage) : Fair Record.name (Stops S) (Rests S) (Fit S) where
  into h := h.2.1
  twin h f e := ⟨h.1, f, e ▸ h.2.2⟩
  apart h := h.2.2.1
  knew {x y} fx t := by
    have : Knew S x y := by
      have seen : ∀ {e n : Record}, Rests S e n → n.name ∈ e.seen := fun h => List.mem_append_left _ (List.mem_append_left _ (List.mem_append_left _ h.2.2))
      have more : ∀ {x y z}, Knew S x y → S.there y → Rests S y z → Knew S x z := fun k => by
        induction k with
        | sees x e n => exact fun t r => .through x e _ t n (.sees _ _ (seen r))
        | through x y e ty n _ ih => exact fun t r => .through x y _ ty n (ih t r)
      induction t with
      | single h => exact .sees _ _ (seen h)
      | tail t h ih => exact more ih (rested t).1 h
    exact ⟨fun s => s.2.2.2.2 this, fun s => s.2.2.2.1 this⟩

open Classical in
/-- Those that stand, of the acts that nothing else speaks against. `l` is any list of them. -/
noncomputable def settled_ (S : Stage) (l : List Record) : List Record :=
  settle Record.name (fun x y => decide (Leads (Stops S) (Rests S) (Fit S) x y)) (fun x y => decide (Relation.TransGen (Rests S) x y)) (fun x y => decide (Stops S x y)) l.length l []
/-- **The one answer that everybody finds**, whatever order they have these acts in. -/
def Chosen (S : Stage) (r : Record) : Prop := ∃ l : List Record, (∀ x, x ∈ l ↔ Fit S x) ∧ r ∈ settled_ S l
section
variable {S : Stage}
/-- Whoever can answer these three questions about acts that are fit finds the same. -/
theorem chosen_iff {leads needs stops : Record → Record → Bool} (hl : ∀ {x y}, Fit S x → Fit S y → (leads x y = true ↔ Leads (Stops S) (Rests S) (Fit S) x y))
    (hn : ∀ {x y}, Fit S x → Fit S y → (needs x y = true ↔ Relation.TransGen (Rests S) x y)) (hs : ∀ {x y}, Fit S x → Fit S y → (stops x y = true ↔ Stops S x y))
    {l : List Record} (is : ∀ x, x ∈ l ↔ Fit S x) (r : Record) : r ∈ settle Record.name leads needs stops l.length l [] ↔ Chosen S r := by
  classical
  have one : ∀ l' : List Record, (∀ x, x ∈ l' ↔ Fit S x) → (r ∈ settle Record.name leads needs stops l.length l [] ↔ r ∈ settled_ S l') := fun l' is' =>
    settle_same (Stops := Stops S) (Needs := Rests S) (S := Fit S) (fair S) hl hn hs (fun {x y} fx fy => ⟨by rw [Bool.eq_iff_iff, hl fx fy, decide_eq_true_eq], by rw [Bool.eq_iff_iff, hn fx fy, decide_eq_true_eq],
      by rw [Bool.eq_iff_iff, hs fx fy, decide_eq_true_eq]⟩) _ _ l l' [] [] (Nat.le_refl _) (Nat.le_refl _) (fun e m => (is e).mp m) (fun x => (is x).trans (is' x).symm) (fun _ => .rfl) r
  exact ⟨fun h => ⟨l, is, (one l is).mp h⟩, fun ⟨l', is', h⟩ => (one l' is').mpr h⟩
/-- **And it is right.** -/
theorem chosen_right (some_ : ∃ l : List Record, ∀ x, x ∈ l ↔ Fit S x) : (∀ r, Chosen S r → Fit S r) ∧ Judged (Stops S) (Rests S) (Fit S) (Chosen S) := by
  classical
  obtain ⟨l, is⟩ := some_
  have hl : ∀ {x y}, Fit S x → Fit S y → (decide (Leads (Stops S) (Rests S) (Fit S) x y) = true ↔ Leads (Stops S) (Rests S) (Fit S) x y) := fun _ _ => decide_eq_true_iff
  have hn : ∀ {x y}, Fit S x → Fit S y → (decide (Relation.TransGen (Rests S) x y) = true ↔ Relation.TransGen (Rests S) x y) := fun _ _ => decide_eq_true_iff
  have hs : ∀ {x y}, Fit S x → Fit S y → (decide (Stops S x y) = true ↔ Stops S x y) := fun _ _ => decide_eq_true_iff
  have eq := chosen_iff hl hn hs is
  have ⟨_, only, _, all⟩ := settle_right (fair S) hl hn hs _ l [] (Nat.le_refl _)
    ⟨fun e m => (is e).mp m, by simp, by simp, fun e _ n h => .inl ((is n).mpr h.2.1), by simp, by simp⟩
  have fits : ∀ r, Chosen S r → Fit S r := fun r c => (is r).mp ((only r ((eq r).mpr c)).resolve_left (by simp))
  refine ⟨fits, fun e fe => ?_⟩
  have ⟨yes, no⟩ := all e ((is e).mpr fe)
  refine ⟨fun m => ⟨fun x _ h mx => (yes ((eq e).mpr m)).1 x ((eq x).mpr mx) h, fun n h => ⟨h.2.1, (eq n).mp ((yes ((eq e).mpr m)).2 n h)⟩⟩, fun m => ?_⟩
  rcases no fun h => m ((eq e).mp h) with ⟨x, mx, h⟩ | ⟨n, mn, h, no⟩ | ⟨⟨z, fz, st, ez⟩, x, mx, h⟩
  · exact .inl ⟨x, fits x ((eq x).mp mx), (eq x).mp mx, h⟩
  · exact .inr (.inr ⟨n, (is n).mp mn, h, fun q => no ((eq n).mpr q)⟩)
  · exact .inr (.inl ⟨z, x, fz, st, ⟨.single ⟨fz, .inl st⟩, ez⟩, fits x ((eq x).mp mx), (eq x).mp mx, h⟩)
end
end Ecrdt.One
