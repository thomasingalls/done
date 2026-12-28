/-! What particular kinds of data promise. Each requirement is a statement about any version of the kind,
    followed by one version that keeps it (`_met`) and one that does not (`_broken`).
    A history here holds only the edits that count, so an excluded edit is simply not in it. -/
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

/-- A write replaces every value its author had seen. Also TYPE-4. -/
def REG_1 (f : Field) : Prop := ∀ h b n, b ∈ h → n ∈ b.seen → ¬ f h n
theorem REG_1_met : REG_1 rivals ∧ REG_1 single := ⟨fun _ b _ hb s u => u.2 b hb s, fun _ b _ hb s u => u.1.2 b hb s⟩
theorem REG_1_broken : ¬ REG_1 byClock := fun all =>
  all [{ name := 1, stamp := 5 }, { name := 2, seen := [1], stamp := 4 }] { name := 2, seen := [1], stamp := 4 } 1 (by simp) (by simp)
    ⟨{ name := 1, stamp := 5 }, by simp, rfl, by simp⟩
/-- Everything nobody has replaced is shown. -/
def REG_2 (f : Field) : Prop := ∀ h n, Unseen h n → f h n
theorem REG_2_met : REG_2 rivals := fun _ _ u => u
theorem REG_2_broken : ¬ REG_2 single := fun all =>
  absurd ((all [{ name := 1 }, { name := 2 }] 1 ⟨⟨{ name := 1 }, by simp, rfl⟩, by simp⟩).2 2 ⟨⟨{ name := 2 }, by simp, rfl⟩, by simp⟩) (by decide)
/-- Whichever write was dropped, one of those that nobody replaced is shown, and the same one by everyone who counts the same writes. -/
def REG_3 (f : Field) : Prop := (∀ h k x, Same h k → ∀ n, f (h.filter (· ≠ x)) n ↔ f (k.filter (· ≠ x)) n) ∧
  (∀ h n m, f h n → f h m → n = m) ∧ (∀ h, (∃ n, Unseen h n) → ∃ n, f h n) ∧ ∀ h n, f h n → Unseen h n
theorem unseen_same {h k : List Write} (s : Same h k) (n : Nat) : Unseen h n ↔ Unseen k n := by unfold Unseen; simp only [s _]
theorem greatest (P : Nat → Prop) (top : Nat) (under : ∀ n, P n → n ≤ top) (some : ∃ n, P n) : ∃ n, P n ∧ ∀ m, P m → m ≤ n := by
  induction top with
  | zero => obtain ⟨n, p⟩ := some; exact ⟨n, p, fun m q => by have := under m q; omega⟩
  | succ t ih =>
    by_cases p : P (t + 1)
    · exact ⟨t + 1, p, under⟩
    · exact ih fun n q => Nat.le_of_lt_succ (Nat.lt_of_le_of_ne (under n q) fun e => by subst e; exact p q)
theorem REG_3_met : REG_3 single := by
  refine ⟨fun h k x s n => ?_, fun h n m a b => Nat.le_antisymm (b.2 n a.1) (a.2 m b.1),
    fun h => greatest _ (h.foldr (fun w t => max w.name t) 0) fun n u => ?_, fun _ _ s => s.1⟩
  · have s' : Same (h.filter (· ≠ x)) (k.filter (· ≠ x)) := fun a => by simp only [List.mem_filter, s a]
    unfold single; simp only [unseen_same s']
  · obtain ⟨⟨a, ha, rfl⟩, un⟩ := u
    clear un
    induction h with
    | nil => cases ha
    | cons b h ih =>
      rcases List.mem_cons.mp ha with rfl | ha
      · exact Nat.le_max_left _ _
      · exact Nat.le_trans (ih ha) (Nat.le_max_right _ _)
theorem REG_3_broken : ¬ REG_3 fun h n => h.head?.map (·.name) = some n := fun all =>
  absurd ((all.1 [{ name := 1 }, { name := 2 }, { name := 3 }] [{ name := 2 }, { name := 1 }, { name := 3 }] { name := 3 }
    (fun a => by simp; constructor <;> rintro (h | h | h) <;> simp [h]) 1).mp (by decide)) (by decide)
/-- When everyone had seen everything before, the last write is what shows. -/
def Chain : List Write → Prop
  | [] => True
  | w :: older => (∀ a ∈ older, a.name ∈ w.seen ∧ w.name ∉ a.seen) ∧ w.name ∉ w.seen ∧ Chain older
def TYPE_2 (f : Field) : Prop := ∀ w older, Chain (w :: older) → ∀ n, f (w :: older) n ↔ n = w.name
theorem TYPE_2_met : TYPE_2 rivals := by
  intro w older c n
  constructor
  · rintro ⟨⟨a, ha, rfl⟩, un⟩
    rcases List.mem_cons.mp ha with rfl | ha
    · rfl
    · exact absurd (c.1 a ha).1 (un w (by simp))
  · rintro rfl
    refine ⟨⟨w, by simp, rfl⟩, fun b hb => ?_⟩
    rcases List.mem_cons.mp hb with rfl | hb
    · exact c.2.1
    · exact (c.1 b hb).2
theorem TYPE_2_broken : ¬ TYPE_2 byClock := fun all =>
  absurd ((all { name := 2, seen := [1], stamp := 4 } [{ name := 1, stamp := 5 }] (by simp [Chain]) 1).mp
    ⟨{ name := 1, stamp := 5 }, by simp, rfl, by simp⟩) (by decide)
/-- Whatever is there already, someone who stamps honestly can still replace it. The clock reads 10 at most. -/
def TYPE_14 (f : Field) : Prop := ∀ h : List Write, ∃ w : Write, w.stamp ≤ 10 ∧ (∀ a ∈ h, a.name ≠ w.name) ∧ ∀ n, f (w :: h) n ↔ n = w.name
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
  intro h
  refine ⟨{ name := top h + 1, seen := h.map (·.name) }, Nat.zero_le _,
    fun a ha e => by have := (under_top ha).1; simp only at e; omega, fun n => ⟨?_, ?_⟩⟩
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
  obtain ⟨w, le, new, only⟩ := all [{ name := 1, stamp := 9999 }]
  refine new { name := 1, stamp := 9999 } (by simp) ((only 1).mp ⟨{ name := 1, stamp := 9999 }, by simp, rfl, fun b hb => ?_⟩)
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
/-- An addition stays unless some removal had seen it. -/
def addWins : Bag := fun h n => (∃ v s, .add n v s ∈ h) ∧ ∀ r v seen, .remove r v seen ∈ h → n ∉ seen
/-- An addition stays only if it had seen every removal of its value. -/
def removeWins : Bag := fun h n => ∃ v s, .add n v s ∈ h ∧ ∀ r seen, .remove r v seen ∈ h → r ∈ s ∧ n ∉ seen
/-- A removal takes away every addition its author had seen. -/
def SET_1 (b : Bag) : Prop := ∀ h r v seen n, .remove r v seen ∈ h → n ∈ seen → (∀ w s, .add n w s ∈ h → w = v) → ¬ b h n
theorem SET_1_met : SET_1 addWins ∧ SET_1 removeWins :=
  ⟨fun _ r v seen n hr hn _ b => b.2 r v seen hr hn,
   fun _ r v seen n hr hn same ⟨w, s, ha, no⟩ => by have := same w s ha; subst this; exact (no r seen hr).2 hn⟩
/-- Removes only the first addition it had seen. -/
theorem SET_1_broken : ¬ SET_1 fun h n => (∃ v s, .add n v s ∈ h) ∧ ∀ r v seen, .remove r v seen ∈ h → seen.head? ≠ some n := fun all =>
  all [.add 1 7, .add 2 7, .remove 3 7 [1, 2]] 3 7 [1, 2] 2 (by simp) (by simp) (by simp) ⟨⟨7, [], by simp⟩, by intro r v seen m; simp at m; simp [m]⟩
/-- An application can have it either way when neither had seen the other, in whatever order they arrived. -/
def Apart (h : List Change) (n r v : Nat) : Prop := .add n v [] ∈ h ∧ ∃ seen, .remove r v seen ∈ h ∧ n ∉ seen
def SET_2 (choice : Bool → Bag) : Prop := ∀ h v n r, Apart h n r v → (∀ w s, .add n w s ∈ h → w = v ∧ s = []) →
  (∀ r v seen, .remove r v seen ∈ h → n ∉ seen) → choice true h n ∧ ¬ choice false h n
theorem SET_2_met : SET_2 fun addition => if addition then addWins else removeWins := by
  rintro h v n r ⟨a, seen, m, _⟩ one unseen
  refine ⟨⟨⟨v, [], a⟩, unseen⟩, ?_⟩
  rintro ⟨w, s, ha, no⟩
  obtain ⟨rfl, rfl⟩ := one w s ha
  exact absurd (no r seen m).1 (by simp)
/-- Lets additions win whatever was chosen. -/
theorem SET_2_broken : ¬ SET_2 fun _ => addWins := fun all =>
  have x := all [.remove 2 7 [], .add 1 7] 7 1 2 (by simp [Apart]) (by simp) (by intro r v seen m; simp at m; simp [m])
  x.2 x.1
/-- Two coffees are two coffees. -/
def TYPE_10 (b : Bag) : Prop := ∀ v n m, n ≠ m → b [.add n v, .add m v] n ∧ b [.add n v, .add m v] m
theorem TYPE_10_met : TYPE_10 addWins := fun v _ _ _ => ⟨⟨⟨v, [], by simp⟩, by simp⟩, ⟨⟨v, [], by simp⟩, by simp⟩⟩
theorem TYPE_10_broken : ¬ TYPE_10 fun h n => ∃ v s, .add n v s ∈ h ∧ ∀ m s', .add m v s' ∈ h → n ≤ m := fun all => by
  obtain ⟨v, s, ha, le⟩ := (all 7 1 2 (by decide)).2
  simp at ha; exact absurd (le 1 [] (by simp [ha.1])) (by decide)
/-- One payment, imported on two laptops, is one payment when the type goes by label. -/
def TYPE_11 (items : List Change → List Nat) : Prop := ∀ v w n m, items [.add n v, .add m w] = if v = w then [v] else [v, w]
def labels (h : List Change) : List Nat := h.foldl (fun l c => match c with | .add _ v _ => if l.contains v then l else l ++ [v] | _ => l) []
theorem TYPE_11_met : TYPE_11 labels := fun v w n m => by by_cases e : v = w <;> simp [labels, e, Ne.symm]
theorem TYPE_11_broken : ¬ TYPE_11 fun h => h.filterMap fun | .add _ v _ => some v | _ => none := fun all => absurd (all 7 7 1 2) (by decide)

/-! ## Maps -/

/-- A map is a field for each entry. `label` says which entry a write belongs to. -/
abbrev Map := (Write → Nat) → List Write → Nat → Nat → Prop
def entries : Map := fun label h k n => rivals (h.filter (label · = k)) n
/-- Nothing done under one label matters under another, whenever it arrives. Also TYPE-7. -/
def MAP_1 (m : Map) : Prop := ∀ label h k extra rest, (∀ w ∈ extra, label w ≠ k) → ∀ n, m label (h ++ extra ++ rest) k n ↔ m label (h ++ rest) k n
theorem MAP_1_met : MAP_1 entries := by
  intro label h k extra rest off n
  have none : extra.filter (label · = k) = [] := List.filter_eq_nil_iff.mpr fun w hw => by simpa using off w hw
  unfold entries; simp only [List.filter_append, none, List.append_nil]
/-- One value for the whole object, so moving it undoes resizing it. -/
theorem MAP_1_broken : ¬ MAP_1 fun label h k n => single h n ∧ ∃ w ∈ h, w.name = n ∧ label w = k := fun all => by
  have := (all (·.value) [{ name := 1, value := 0 }] 0 [{ name := 2, value := 1 }] [] (by simp) 1).mpr
    ⟨⟨⟨⟨{ name := 1, value := 0 }, by simp, rfl⟩, by simp⟩, by rintro m ⟨⟨a, ha, rfl⟩, _⟩; simp at ha; simp [ha]⟩, ⟨{ name := 1, value := 0 }, by simp, rfl, rfl⟩⟩
  exact absurd (this.1.2 2 ⟨⟨{ name := 2, value := 1 }, by simp, rfl⟩, by simp⟩) (by decide)
/-- Two people create the same entry at once. What each put there can still be found. -/
def MAP_2 (m : Map) : Prop := ∀ label (a b : Write), label a = label b → a.name ≠ b.name → a.seen = [] → b.seen = [] →
  m label [a, b] (label a) a.name ∧ m label [a, b] (label a) b.name
theorem MAP_2_met : MAP_2 entries := by
  intro label a b same _ sa sb
  have : [a, b].filter (label · = label a) = [a, b] := by simp [same]
  unfold entries; rw [this]
  exact ⟨⟨⟨a, by simp, rfl⟩, by simp [sa, sb]⟩, ⟨⟨b, by simp, rfl⟩, by simp [sa, sb]⟩⟩
theorem MAP_2_broken : ¬ MAP_2 fun label h k n => single (h.filter (label · = k)) n := fun all =>
  absurd ((all (fun _ => 0) { name := 1 } { name := 2 } rfl (by decide) rfl rfl).1.2 2 ⟨⟨{ name := 2 }, by simp, rfl⟩, by simp⟩) (by decide)
end Ecrdt.Kinds
