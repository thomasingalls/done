/-! What particular kinds of data promise. Each requirement is a statement about any version of the kind,
    followed by one version that keeps it (`_met`) and one that does not (`_broken`).
    A history here holds only the edits that count, so an excluded edit is simply not in it. Only in REG_3
    does a device also hear that something no longer counts. -/
namespace Ecrdt.Kinds

def Same {A : Type} (h k : List A) : Prop := ∀ x, x ∈ h ↔ x ∈ k

/-! ## Values that replace each other -/

/-- A write says which earlier writes its author had seen. -/
structure Write where
  name : Nat
  seen : List Nat := []
  value : Nat := 0
  /-- What the author's clock said. -/
  stamp : Nat := 0
  deriving DecidableEq, Repr
/-- Which writes a field shows. -/
abbrev Field := List Write → Nat → Prop
def Unseen (h : List Write) (n : Nat) : Prop := (∃ a ∈ h, a.name = n) ∧ ∀ b ∈ h, n ∉ b.seen
/-- Shows every write nobody has seen and replaced. -/
def rivals : Field := Unseen
/-- Shows one of those, the one with the greatest name. -/
def single : Field := fun h n => Unseen h n ∧ ∀ m, Unseen h m → m ≤ n
/-- Shows the write with the greatest stamp. -/
def byClock : Field := fun h n => ∃ a ∈ h, a.name = n ∧ ∀ b ∈ h, b.stamp ≤ a.stamp

theorem unseen_same {h k : List Write} (s : Same h k) (n : Nat) : Unseen h n ↔ Unseen k n := by unfold Unseen; simp only [s _]
theorem greatest (P : Nat → Prop) (top : Nat) (under : ∀ n, P n → n ≤ top) (some : ∃ n, P n) : ∃ n, P n ∧ ∀ m, P m → m ≤ n := by
  induction top with
  | zero => obtain ⟨n, p⟩ := some; exact ⟨n, p, fun m q => by have := under m q; omega⟩
  | succ t ih =>
    by_cases p : P (t + 1)
    · exact ⟨t + 1, p, under⟩
    · exact ih fun n q => Nat.le_of_lt_succ (Nat.lt_of_le_of_ne (under n q) fun e => by subst e; exact p q)
/-- A write replaces every value its author had seen. So a field shows only what somebody wrote and nobody replaced. It shows something
    if there is any such value, and the same in whatever order the writes came. Also TYPE-4.
    Changes that add up do not replace each other, and SUM-1 is about those. -/
def REG_1 (f : Field) : Prop := (∀ h k, Same h k → ∀ n, f h n ↔ f k n) ∧ ∀ h, (∀ n, f h n → Unseen h n) ∧ ((∃ n, Unseen h n) → ∃ n, f h n)
theorem REG_1_met : REG_1 rivals ∧ REG_1 single := by
  refine ⟨⟨fun h k s => unseen_same s, fun h => ⟨fun _ => id, id⟩⟩, fun h k s n => ?_,
    fun h => ⟨fun _ u => u.1, greatest _ (h.foldr (fun w t => max w.name t) 0) fun n u => ?_⟩⟩
  · unfold single; simp only [unseen_same s]
  · obtain ⟨⟨a, ha, rfl⟩, un⟩ := u
    clear un
    induction h with
    | nil => cases ha
    | cons b h ih =>
      rcases List.mem_cons.mp ha with rfl | ha
      · exact Nat.le_max_left _ _
      · exact Nat.le_trans (ih ha) (Nat.le_max_right _ _)
/-- Alice sees red and sets blue. The clock of whoever set red was fast, and everyone settles on red. -/
theorem REG_1_broken : ¬ REG_1 byClock := fun all =>
  ((all.2 [{ name := 1, stamp := 5 }, { name := 2, seen := [1], stamp := 4 }]).1 1 ⟨{ name := 1, stamp := 5 }, by simp, rfl, by simp⟩).2
    { name := 2, seen := [1], stamp := 4 } (by simp) (by simp)
/-- A field that keeps rivals shows every value that nobody has seen and replaced, and no other. -/
def REG_2 (f : Field) : Prop := ∀ h n, f h n ↔ Unseen h n
theorem REG_2_met : REG_2 rivals := fun _ _ => Iff.rfl
theorem REG_2_broken : ¬ REG_2 single := fun all =>
  absurd (((all [{ name := 1 }, { name := 2 }] 1).mpr ⟨⟨{ name := 1 }, by simp, rfl⟩, by simp⟩).2 2 ⟨⟨{ name := 2 }, by simp, rfl⟩, by simp⟩) (by decide)
/-- What a device hears: a write, or that a write no longer counts. -/
inductive News where | write (w : Write) | drop (name : Nat)
  deriving DecidableEq
def counting (h : List News) : List Write := h.filterMap fun | .write w => if .drop w.name ∈ h then none else some w | _ => none
/-- A field that shows one value shows one that is left, whichever writes were dropped, and everyone who has heard the same shows the same,
    in whatever order they heard it. -/
def REG_3 (f : List News → Nat → Prop) : Prop := (∀ h k, Same h k → ∀ n, f h n ↔ f k n) ∧
  ∀ h, (∀ n, f h n → Unseen (counting h) n) ∧ ((∃ n, Unseen (counting h) n) → ∃ n, f h n) ∧ ∀ n m, f h n → f h m → n = m
theorem REG_3_met : REG_3 fun h => single (counting h) := by
  refine ⟨fun h k s => REG_1_met.2.1 _ _ fun w => ?_, fun h => ⟨(REG_1_met.2.2 _).1, (REG_1_met.2.2 _).2, fun n m a b => Nat.le_antisymm (b.2 n a.1) (a.2 m b.1)⟩⟩
  simp only [counting, List.mem_filterMap, s _]
/-- Throws a value away as soon as it is replaced. Blue replaced red, and blue is dropped later. Whoever heard it in that order shows nothing. -/
theorem REG_3_broken : ¬ REG_3 fun h n => n ∈ (h.foldl (fun kept x => match x with
    | .write w => w :: kept.filter (·.name ∉ w.seen) | .drop n => kept.filter (·.name ≠ n)) ([] : List Write)).map (·.name) := fun all => by
  obtain ⟨n, m⟩ := (all.2 [.write { name := 1 }, .write { name := 2, seen := [1] }, .drop 2]).2.1 ⟨1, ⟨{ name := 1 }, by decide, rfl⟩, by decide⟩
  simp at m
/-- Whatever is there already, someone who stamps honestly can still put any value in its place, in whatever order things arrive.
    The clock reads 10 at most. That the person may change it is taken for granted. This is about a field. For moves it follows from MOVE_1. -/
def TYPE_14 (f : Field) : Prop := ∀ (h : List Write) v, ∃ w : Write, w.value = v ∧ w.stamp ≤ 10 ∧ (∀ a ∈ h, a.name ≠ w.name) ∧
  ∀ k, Same k (w :: h) → ∀ n, f k n ↔ n = w.name
def top (h : List Write) : Nat := h.foldr (fun w t => max (max w.name (w.seen.foldr max 0)) t) 0
theorem in_seen {l : List Nat} {n : Nat} (m : n ∈ l) : n ≤ l.foldr max 0 := by
  induction l with
  | nil => cases m
  | cons a l ih => rcases List.mem_cons.mp m with rfl | m
                   · exact Nat.le_max_left _ _
                   · exact Nat.le_trans (ih m) (Nat.le_max_right _ _)
theorem under_top {h : List Write} {w : Write} (m : w ∈ h) : w.name ≤ top h ∧ ∀ n ∈ w.seen, n ≤ top h := by
  induction h with
  | nil => cases m
  | cons a h ih =>
    rcases List.mem_cons.mp m with rfl | m
    · refine ⟨Nat.le_trans (Nat.le_max_left _ _) (Nat.le_max_left _ _), fun n hn => ?_⟩
      exact Nat.le_trans (in_seen hn) (Nat.le_trans (Nat.le_max_right _ _) (Nat.le_max_left _ _))
    · exact ⟨Nat.le_trans (ih m).1 (Nat.le_max_right _ _), fun n hn => Nat.le_trans ((ih m).2 n hn) (Nat.le_max_right _ _)⟩
theorem TYPE_14_met : TYPE_14 rivals := by
  intro h v
  refine ⟨{ name := top h + 1, seen := h.map (·.name), value := v }, rfl, Nat.zero_le _,
    fun a ha e => by have := (under_top ha).1; simp only at e; omega, fun k s n => (unseen_same s n).trans ⟨?_, ?_⟩⟩
  · rintro ⟨⟨a, ha, rfl⟩, un⟩
    rcases List.mem_cons.mp ha with rfl | ha
    · rfl
    · exact absurd (List.mem_map.mpr ⟨a, ha, rfl⟩) (un _ List.mem_cons_self)
  · rintro rfl
    refine ⟨⟨_, List.mem_cons_self, rfl⟩, fun b hb m => ?_⟩
    rcases List.mem_cons.mp hb with rfl | hb
    · obtain ⟨a, ha, e⟩ := List.mem_map.mp m
      have := (under_top ha).1; simp only at e; omega
    · have := (under_top hb).2 _ m; simp only at this; omega
theorem TYPE_14_broken : ¬ TYPE_14 byClock := fun all => by
  obtain ⟨w, _, le, new, only⟩ := all [{ name := 1, stamp := 9999 }] 7
  refine new { name := 1, stamp := 9999 } (by simp) ((only _ (fun _ => Iff.rfl) 1).mp ⟨{ name := 1, stamp := 9999 }, by simp, rfl, fun b hb => ?_⟩)
  rcases List.mem_cons.mp hb with rfl | hb
  · exact Nat.le_trans le (by decide)
  · simp at hb; subst hb; exact Nat.le_refl _

/-! ## Sets -/

/-- Adding names a new thing. Removing lists the additions its author had seen. -/
inductive Change where
  | add (name value : Nat) (sawRemovals : List Nat := [])
  | remove (name : Nat) (value : Nat) (seen : List Nat)
  deriving DecidableEq, Repr
abbrev Bag := List Change → Nat → Prop
/-- Somebody added it, and no removal had seen it. -/
def Stays : Bag := fun h n => (∃ v s, .add n v s ∈ h) ∧ ∀ r v seen, .remove r v seen ∈ h → n ∉ seen
/-- It stays, and its author had seen every removal of its value. -/
def Undisputed : Bag := fun h n => Stays h n ∧ ∃ v s, .add n v s ∈ h ∧ ∀ r seen, .remove r v seen ∈ h → r ∈ s
theorem same_set {h k : List Change} (s : Same h k) (n : Nat) : (Stays h n ↔ Stays k n) ∧ (Undisputed h n ↔ Undisputed k n) := by
  unfold Undisputed Stays; simp only [s _, and_self]
/-- Whatever the application chose, a set shows only what somebody added and no removal had seen. It does show an addition
    whose author had also seen every removal of that value. The order of arrival makes no difference. -/
def SET_1 (b : Bag) : Prop := (∀ h k, Same h k → ∀ n, b h n ↔ b k n) ∧ ∀ h n, (b h n → Stays h n) ∧ (Undisputed h n → b h n)
theorem SET_1_met : SET_1 Stays ∧ SET_1 Undisputed :=
  ⟨⟨fun _ _ s n => (same_set s n).1, fun _ _ => ⟨id, (·.1)⟩⟩, fun _ _ s n => (same_set s n).2, fun _ _ => ⟨(·.1), id⟩⟩
/-- Removes only the first addition it had seen. Alice and Bob each add milk, Carol sees both and removes it, and one stays. -/
theorem SET_1_broken : ¬ SET_1 fun h n => (∃ v s, .add n v s ∈ h) ∧ ∀ r v seen, .remove r v seen ∈ h → seen.head? ≠ some n := fun all =>
  ((all.2 [.add 1 7, .add 2 7, .remove 3 7 [1, 2]] 2).1 ⟨⟨7, [], by simp⟩, by intro r v seen m; simp at m; simp [m]⟩).2 3 7 [1, 2] (by simp) (by simp)
/-- The application chooses. Under one choice an addition stays unless a removal had seen it. Under the other its author must also have seen
    every removal of its value, so a removal made at the same time wins. -/
def SET_2 (choice : (addition : Bool) → Bag) : Prop := ∀ h n, (choice true h n ↔ Stays h n) ∧ (choice false h n ↔ Undisputed h n)
theorem SET_2_met : SET_2 fun | true => Stays | false => Undisputed := fun _ _ => ⟨Iff.rfl, Iff.rfl⟩
/-- Lets additions win whatever was chosen. Alice bars a guest while Bob adds the same guest, and the guest is let in. -/
theorem SET_2_broken : ¬ SET_2 fun _ => Stays := fun all => by
  have := (all [.remove 2 7 [], .add 1 7] 1).2.mp ⟨⟨7, [], by simp⟩, by intro r v seen m; simp at m; simp [m]⟩
  obtain ⟨v, s, a, saw⟩ := this.2
  simp at a; exact absurd (saw 2 [] (by simp [a.1])) (by simp [a.2])

/-! ## Edits one after another -/

/-- Writes to a field, newest first, each by someone who had seen all before it. -/
def Chain : List Write → Prop
  | [] => True
  | w :: older => (∀ a ∈ older, a.name ∈ w.seen ∧ w.name ∉ a.seen) ∧ w.name ∉ w.seen ∧ Chain older
/-- The same for a set. An addition has seen every removal, and a removal lists every addition of its value. -/
def InTurn : List Change → Prop
  | [] => True
  | c :: older => InTurn older ∧ match c with
    | .add n _ s => ∀ r u seen, .remove r u seen ∈ older → r ∈ s ∧ n ∉ seen
    | .remove _ v seen => ∀ n, n ∈ seen ↔ ∃ s, .add n v s ∈ older
/-- When no two edits overlap in time, a field shows the last write. A set starts empty, adding puts one more thing in and leaves the rest,
    and removing takes out everything with that value and nothing else. The order of arrival makes no difference.
    Other kinds are left to their own lines, such as SEQ-2 for a text and SUM-1 for a total. -/
def TYPE_2 (f : Field) (b : Bag) : Prop :=
  (∀ w older k, Chain (w :: older) → Same k (w :: older) → ∀ n, f k n ↔ n = w.name) ∧ (∀ n, ¬ b [] n) ∧
  ∀ c older k, InTurn (c :: older) → Same k (c :: older) → ∀ n, b k n ↔ match c with
    | .add m _ _ => n = m ∨ b older n
    | .remove _ v _ => b older n ∧ ∀ s, .add n v s ∉ older
theorem TYPE_2_met : TYPE_2 rivals Stays ∧ TYPE_2 rivals Undisputed := by
  have field : ∀ w older k, Chain (w :: older) → Same k (w :: older) → ∀ n, rivals k n ↔ n = w.name := by
    refine fun w older k c s n => (unseen_same s n).trans ⟨?_, ?_⟩
    · rintro ⟨⟨a, ha, rfl⟩, un⟩
      exact (List.mem_cons.mp ha).elim (· ▸ rfl) fun ha => absurd (c.1 a ha).1 (un w (by simp))
    · rintro rfl
      exact ⟨⟨w, by simp, rfl⟩, fun b hb => (List.mem_cons.mp hb).elim (· ▸ c.2.1) fun hb => (c.1 b hb).2⟩
  refine ⟨⟨field, by simp [Stays], fun c older k t s n => (same_set s n).1.trans ?_⟩,
    field, by simp [Undisputed, Stays], fun c older k t s n => (same_set s n).2.trans ?_⟩ <;>
  cases c <;> simp only [InTurn] at t <;> simp only [Undisputed, Stays, List.mem_cons] <;> grind
/-- One goes by the clock. In the other what was once removed can never come back: Alice adds milk, Bob removes it, Alice adds it again,
    and the set stays empty. -/
theorem TYPE_2_broken : ¬ TYPE_2 byClock Stays ∧ ¬ TYPE_2 rivals fun h n => ∃ v s, .add n v s ∈ h ∧ ∀ r seen, .remove r v seen ∉ h := by
  refine ⟨fun all => ?_, fun all => ?_⟩
  · exact absurd ((all.1 { name := 2, seen := [1], stamp := 4 } [{ name := 1, stamp := 5 }] _ (by simp [Chain]) (fun _ => Iff.rfl) 1).mp
      ⟨{ name := 1, stamp := 5 }, by simp, rfl, by simp⟩) (by decide)
  · obtain ⟨v, s, a, no⟩ := (all.2.2 (.add 3 7 [2]) [.remove 2 7 [1], .add 1 7] _ (by simp [InTurn]; grind) (fun _ => Iff.rfl) 3).mpr (.inl rfl)
    simp at a; exact no 2 [1] (by simp [a.1])

/-! ## Equal things -/

/-- As long as nothing is removed every addition is there, equal ones too, and nothing else. Two coffees are two coffees.
    A type that says equal labels are one item is left out here. TYPE-11 is about those. -/
def TYPE_10 (b : Bag) : Prop := ∀ h, (∀ r v seen, .remove r v seen ∉ h) → ∀ n, b h n ↔ ∃ v s, .add n v s ∈ h
theorem TYPE_10_met : TYPE_10 Stays := fun _ none _ => ⟨(·.1), fun a => ⟨a, fun r v seen m => absurd m (none r v seen)⟩⟩
/-- Shows one of each. -/
theorem TYPE_10_broken : ¬ TYPE_10 fun h n => ∃ v s, .add n v s ∈ h ∧ ∀ m s', .add m v s' ∈ h → n ≤ m := fun all => by
  obtain ⟨v, s, ha, le⟩ := (all [.add 1 7, .add 2 7] (by simp) 2).mpr ⟨7, [], by simp⟩
  simp at ha; exact absurd (le 1 [] (by simp [ha.1])) (by decide)
/-- Where a type goes by label, each label that somebody added is there once. An addition is a name and a label. One payment, imported
    on two laptops, is one payment. Removing is left out, and so is the order in which they stand. -/
def TYPE_11 (items : List (Nat × Nat) → List Nat) : Prop := ∀ h, (items h).Nodup ∧ ∀ v, v ∈ items h ↔ ∃ n, (n, v) ∈ h
theorem TYPE_11_met : TYPE_11 fun h => (h.map (·.2)).foldr (fun v l => if v ∈ l then l else v :: l) [] := by
  intro h
  induction h with
  | nil => simp
  | cons a h ih => simp only [List.map_cons, List.foldr_cons]; split <;> grind
/-- Counts it twice. -/
theorem TYPE_11_broken : ¬ TYPE_11 fun h => h.map (·.2) := fun all => absurd (all [(1, 7), (2, 7)]).1 (by decide)

/-! ## Maps -/

/-- A map is a field for each entry. `label` says which entry a write belongs to. The type declares which entries belong together,
    as in TYPE-8 and TYPE-9, by giving them one `group`. -/
abbrev Map := (group : Nat → Nat) → (label : Write → Nat) → List Write → Nat → Nat → Prop
def entries : Map := fun _ label h k n => rivals (h.filter (label · = k)) n
/-- Nothing else belongs with this entry. -/
def Alone (group : Nat → Nat) (k : Nat) : Prop := ∀ j, group j = group k → j = k
/-- Two devices that hold the same writes for an entry, and for those the type declares to belong with it, show the same there. What else
    each of them holds makes no difference, nor does the order of arrival. If nothing belongs with the entry, it is a field by itself,
    which keeps REG_1 whatever is written elsewhere. Also TYPE-7. -/
def MAP_1 (m : Map) : Prop := ∀ group label k,
  (∀ h h', (∀ w, group (label w) = group k → (w ∈ h ↔ w ∈ h')) → ∀ n, m group label h k n ↔ m group label h' k n) ∧
  (Alone group k → ∃ f, REG_1 f ∧ ∀ h n, m group label h k n ↔ f (h.filter (label · = k)) n)
theorem MAP_1_met : MAP_1 entries := by
  refine fun group label k => ⟨fun h h' same n => unseen_same (fun w => ?_) n, fun _ => ⟨rivals, REG_1_met.1, fun _ _ => Iff.rfl⟩⟩
  simp only [List.mem_filter, decide_eq_true_eq]
  exact ⟨fun ⟨a, b⟩ => ⟨(same w (by rw [b])).mp a, b⟩, fun ⟨a, b⟩ => ⟨(same w (by rw [b])).mpr a, b⟩⟩
/-- One value for the whole object, so moving it undoes resizing it. -/
theorem MAP_1_broken : ¬ MAP_1 fun _ label h k n => single h n ∧ ∃ w ∈ h, w.name = n ∧ label w = k := fun all => by
  obtain ⟨f, reg, is⟩ := (all id (·.value) 0).2 fun _ e => e
  have ⟨n, h⟩ := (reg.2 [{ name := 1 }]).2 ⟨1, ⟨_, .head _, rfl⟩, by simp⟩
  obtain ⟨⟨a, ha, rfl⟩, _⟩ := (reg.2 _).1 n h
  simp at ha; subst ha
  exact absurd (((is [{ name := 1 }, { name := 2, value := 1 }] 1).mpr h).1.2 2 ⟨⟨{ name := 2, value := 1 }, by simp, rfl⟩, by simp⟩) (by decide)
/-- However many people make one entry at once, everything that each put there is there, unless somebody had seen and replaced it, and nothing else is.
    An entry with others inside it is several entries here. What belongs together is left to TYPE-8 and TYPE-9. -/
def MAP_2 (m : Map) : Prop := ∀ group label h k n, Alone group k → (m group label h k n ↔ Unseen (h.filter (label · = k)) n)
theorem MAP_2_met : MAP_2 entries := fun _ _ _ _ _ _ => Iff.rfl
/-- Shows one of them. Both create today's page offline, and one page is gone. -/
theorem MAP_2_broken : ¬ MAP_2 fun _ label h k n => single (h.filter (label · = k)) n := fun all =>
  absurd (((all id (fun _ => 0) [{ name := 1 }, { name := 2 }] 0 1 fun _ e => e).mpr ⟨⟨{ name := 1 }, by simp, rfl⟩, by simp⟩).2 2
    ⟨⟨{ name := 2 }, by simp, rfl⟩, by simp⟩) (by decide)
end Ecrdt.Kinds
