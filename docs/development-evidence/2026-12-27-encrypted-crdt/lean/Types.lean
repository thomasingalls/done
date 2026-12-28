import Survive
/-! What every type promises, alone and put together with others. Each requirement is a statement about any version of
    some small thing, followed by one version that keeps it (`_met`) and one that does not (`_broken`).
    A history here holds only the edits that count, in the order they arrived. An undone edit is not in it. -/
namespace Ecrdt.Types
open Survive (Enough enough_iff)

def Same {A : Type} (h k : List A) : Prop := ∀ x, x ∈ h ↔ x ∈ k

/-! ## Several objects in one document -/

/-- An edit names the objects it changes. -/
structure Edit where
  author : Nat
  names : List Nat
  letter : Char
/-- What one object shows. A link `(a, b)` declares that `b` shows something of `a`. -/
abbrev View := List (Nat × Nat) → List Edit → Nat → List Char
inductive Joined (links : List (Nat × Nat)) : Nat → Nat → Prop where
  | same (a : Nat) : Joined links a a
  | link (a b c : Nat) (l : (a, b) ∈ links) (rest : Joined links b c) : Joined links a c
def own : View := fun links h o => (h.filter fun e => e.names.any fun a => a == o || links.contains (a, o)).map (·.letter)
/-- Puts the letters of whoever wrote last, anywhere in the document, at the end. -/
def lastWriterLast : View := fun links h o =>
  let last (e : Edit) : Bool := h.getLast?.any (·.author == e.author)
  own links (h.filter (!last ·) ++ h.filter last) o
/-- An edit, however late, changes nothing in objects it does not name and no link joins to them. Any object can be changed by naming it. -/
def TYPE_5 (v : View) : Prop :=
  (∀ links h k e o, (∀ a ∈ e.names, ¬ Joined links a o) → v links (h ++ e :: k) o = v links (h ++ k) o) ∧
  ∀ o, ∃ h e, e.names = [o] ∧ v [] (h ++ [e]) o ≠ v [] h o
theorem TYPE_5_met : TYPE_5 own := by
  refine ⟨fun links h k e o off => ?_, fun o => ⟨[], ⟨1, [o], 'x'⟩, rfl, by simp [own]⟩⟩
  have : (e.names.any fun a => a == o || links.contains (a, o)) = false := by
    simp only [List.any_eq_false, Bool.or_eq_true, beq_iff_eq, List.contains_iff_mem]
    exact fun a ha t => off a ha (t.elim (· ▸ .same a) (.link a o o · (.same o)))
  simp only [own, List.filter_append, List.filter_cons, this]; rfl
theorem TYPE_5_broken : ¬ TYPE_5 lastWriterLast := fun all =>
  absurd (all.1 [] [⟨1, [1], 'x'⟩, ⟨2, [1], 'y'⟩] [] ⟨1, [2], 'z'⟩ 1 (by intro a m j; simp at m; subst m; cases j; contradiction)) (by decide)

/-! ## Entries of any type -/

/-- A change inside one entry of a map. `under` names the creation of the entry that its author knew. -/
structure Inside (A : Type) where
  entry : Nat
  under : Nat
  act : A
/-- Makes a map whose entries are of any type. A promise says what may be shown after given changes,
    and `lost` says which of the type's promises an entry does not keep. -/
structure Combination where
  view : {A X : Type} → (List A → X) → List (Inside A) → Nat → X
  lost : {A X : Type} → (List A → X → Prop) → Prop
def inEntry {A : Type} (h : List (Inside A)) (entry : Nat) : List A := (h.filter (·.entry == entry)).map (·.act)
/-- Of two creations of one entry the last to arrive replaces the other, with all that was done in it, and nothing says so. -/
def lastCreation : Combination := ⟨fun T h entry =>
  T (inEntry (h.filter fun i => (h.filter (·.entry == entry)).getLast?.any (·.under == i.under)) entry), fun _ => False⟩
/-- A promise that a type keeps is kept by its entries, or is declared lost. Only what can fail is declared lost,
    and an entry created once shows what the type alone would. -/
def TYPE_6 (c : Combination) : Prop := ∀ (A X : Type),
  (∀ (P : List A → X → Prop), ¬ c.lost P → ∀ T, (∀ l, P l (T l)) → ∀ h entry, P (inEntry h entry) (c.view T h entry)) ∧
  (∀ (P : List A → X → Prop), c.lost P → ∃ T h entry, (∀ l, P l (T l)) ∧ ¬ P (inEntry h entry) (c.view T h entry)) ∧
  ∀ (T : List A → X) h entry, (∀ i ∈ h, ∀ j ∈ h, i.entry = entry → j.entry = entry → i.under = j.under) → c.view T h entry = T (inEntry h entry)
theorem TYPE_6_met : TYPE_6 ⟨fun T h entry => T (inEntry h entry), fun _ => False⟩ := fun _ _ =>
  ⟨fun _ _ _ keeps _ _ => keeps _, fun _ l => l.elim, fun _ _ _ _ => rfl⟩
theorem TYPE_6_broken : ¬ TYPE_6 lastCreation := fun all =>
  absurd ((all Nat Nat).1 (fun l x => x = l.sum) id List.sum (fun _ => rfl) [⟨0, 1, 5⟩, ⟨0, 2, 3⟩] 0) (by decide)

/-! ## Values that belong together -/

structure Dose where
  name : Nat
  amount : Nat
  unit : Nat
/-- The amount and unit that a field shows after these writes. -/
abbrev Shows := List Dose → Option (Nat × Nat)
def whole : Shows := fun h => (h.maxOn? (·.name)).map fun d => (d.amount, d.unit)
/-- Settles the amount and the unit each by itself. The greater one wins. -/
def halves : Shows := fun h => (h.maxOn? (·.amount)).bind fun a => (h.maxOn? (·.unit)).map fun u => (a.amount, u.unit)
/-- What is shown was written by somebody as it stands. Once anything was written, something is shown. -/
def TYPE_8 (s : Shows) : Prop := (∀ h p, s h = some p → ∃ d ∈ h, p = (d.amount, d.unit)) ∧ ∀ h, h ≠ [] → s h ≠ none
theorem TYPE_8_met : TYPE_8 whole := by
  refine ⟨fun h p e => ?_, fun h ne => ?_⟩
  · obtain ⟨d, m, rfl⟩ := Option.map_eq_some_iff.mp e; exact ⟨d, List.maxOn?_mem m, rfl⟩
  · simpa [whole, ← Option.isSome_iff_ne_none, List.isSome_maxOn?_iff] using ne
/-- "5 mg" and "50 mcg" become "50 mg". Milligrams are 1 here and micrograms 0. -/
theorem TYPE_8_broken : ¬ TYPE_8 halves := fun all => absurd (all.1 [⟨1, 5, 1⟩, ⟨2, 50, 0⟩] (50, 1) (by decide)) (by simp)

/-! ## Containers -/

/-- `put` puts things into the container or changes them there, `move` moves the container, `cut` deletes one thing in it,
    and `drop` deletes the container and lists the acts its author had seen. -/
inductive Act where
  | put (name : Nat) (things : List Nat)
  | move (name : Nat)
  | cut (thing : Nat)
  | drop (seen : List Nat)
/-- What the author of a type chooses for a deletion and a change made at the same time. -/
inductive Choice where | changeWins | deletionWins
/-- Whether the container is there, and which things in it are shown. -/
structure Box where
  there : Choice → List Act → Prop
  shown : Choice → List Act → Nat → Prop
def Done (h : List Act) (n : Nat) : Prop := (∃ l, .put n l ∈ h) ∨ .move n ∈ h
def Unseen (h : List Act) (n : Nat) : Prop := ∀ seen, .drop seen ∈ h → n ∉ seen
def Lives : Choice → List Act → Prop
  | .changeWins, h => ∃ n, Done h n ∧ Unseen h n
  | .deletionWins, h => ∀ seen, .drop seen ∉ h
/-- Somebody deleted the container, having seen everything that was done to it. -/
def Settled (h : List Act) : Prop := ∃ seen, .drop seen ∈ h ∧ ∀ n, Done h n → n ∈ seen
def oneFate : Box := ⟨Lives, fun c h t => Lives c h ∧ (∃ n l, .put n l ∈ h ∧ t ∈ l) ∧ .cut t ∉ h⟩
/-- Deleting the container deletes each thing in it separately. -/
def piecemeal : Box := ⟨Lives, fun c h t => Lives c h ∧ (∃ n l, .put n l ∈ h ∧ t ∈ l ∧ Unseen h n) ∧ .cut t ∉ h⟩
/-- Parts put in together, none of them deleted by itself, are all shown or all hidden. They are shown if nobody deleted
    the whole, and hidden if somebody deleted it who had seen everything. -/
def TYPE_9 (b : Box) : Prop := ∀ c h n parts, .put n parts ∈ h → (∀ t ∈ parts, .cut t ∉ h) →
  ((∀ t ∈ parts, b.shown c h t) ∨ ∀ t ∈ parts, ¬ b.shown c h t) ∧
  ((∀ seen, .drop seen ∉ h) → ∀ t ∈ parts, b.shown c h t) ∧ (Settled h → ∀ t ∈ parts, ¬ b.shown c h t)
theorem settled_gone (c : Choice) (h : List Act) : Settled h → ¬ Lives c h := by cases c <;> grind [Settled, Lives, Unseen]
theorem TYPE_9_met : TYPE_9 oneFate := by
  intro c h n parts put uncut
  have full (l : Lives c h) (t) (m : t ∈ parts) : oneFate.shown c h t := ⟨l, ⟨n, parts, put, m⟩, uncut t m⟩
  refine ⟨(Classical.em (Lives c h)).imp full fun l t _ s => l s.1, fun none => full ?_, fun d t _ s => settled_gone c h d s.1⟩
  cases c
  · exact ⟨n, .inl ⟨parts, put⟩, fun seen d => absurd d (none seen)⟩
  · exact none
/-- Alice deletes a task, title 0 and tick 1, while Bob ticks it. A tick is left with no title. -/
theorem TYPE_9_broken : ¬ TYPE_9 piecemeal := fun all => by
  rcases (all .changeWins [.put 1 [0, 1], .drop [1], .put 2 [1]] 1 [0, 1] (by simp) (by simp)).1 with a | a
  · have := (a 0 (by simp)).2.1; simp [Unseen] at this; grind
  · exact a 1 (by simp) ⟨⟨2, by simp [Done, Unseen]⟩, ⟨2, [1], by simp [Unseen]⟩, by simp⟩
/-- What was put in, unseen by everyone who deleted the container and not itself deleted, stays under one choice
    and goes under the other. Everyone who holds the same acts shows the same. -/
def TYPE_12 (b : Box) : Prop := (∀ c h k, Same h k → ∀ t, b.shown c h t ↔ b.shown c k t) ∧
  ∀ h n l t seen, .put n l ∈ h → t ∈ l → .cut t ∉ h → .drop seen ∈ h → Unseen h n → b.shown .changeWins h t ∧ ¬ b.shown .deletionWins h t
theorem TYPE_12_met : TYPE_12 oneFate := by
  refine ⟨fun c h k s t => ?_, fun h n l t seen p m nc d un => ⟨⟨⟨n, .inl ⟨l, p⟩, un⟩, ⟨n, l, p, m⟩, nc⟩, fun x => x.1 seen d⟩⟩
  cases c <;> simp only [oneFate, Lives, Done, Unseen, s _]
/-- The change always wins, whatever the type chose. -/
theorem TYPE_12_broken : ¬ TYPE_12 ⟨Lives, fun _ => oneFate.shown .changeWins⟩ := fun all =>
  have x := all.2 [.put 1 [7], .drop [1], .put 2 [7]] 2 [7] 7 [1] (by simp) (by simp) (by simp) (by simp) (by simp [Unseen])
  x.2 x.1
/-- While the container is there, so is everything put into it except what was itself deleted. A deletion by somebody who had
    seen everything takes it away. Where changes win, any change that no deleter had seen brings it back, a move included. -/
def TYPE_13 (b : Box) : Prop :=
  (∀ c h n l t, b.there c h → .put n l ∈ h → t ∈ l → (b.shown c h t ↔ .cut t ∉ h)) ∧
  (∀ c h, Settled h → ¬ b.there c h) ∧ ∀ h n, Done h n → Unseen h n → b.there .changeWins h
theorem TYPE_13_met : TYPE_13 oneFate :=
  ⟨fun _ _ n l _ a p m => ⟨fun s => s.2.2, fun nc => ⟨a, ⟨n, l, p, m⟩, nc⟩⟩, settled_gone, fun _ n d un => ⟨n, d, un⟩⟩
/-- Bob deletes a folder while Carol moves it. It is there, and it is empty. -/
theorem TYPE_13_broken : ¬ TYPE_13 piecemeal := fun all => by
  have := (all.1 .changeWins [.put 1 [7], .drop [1], .move 2] 1 [7] 7 ⟨2, by simp [Done, Unseen]⟩ (by simp) (by simp)).mpr (by simp)
  simp [piecemeal, Unseen] at this; grind

/-! ## Operations over a whole collection -/

/-- `knew` names the sweeps its author had seen. -/
structure Item where
  name : Nat
  amount : Nat
  knew : List Nat := []
/-- One operation on many items, such as doubling. `alsoNew` declares that it covers what is added at the same time. -/
structure Sweep where
  name : Nat
  seen : List Nat
  alsoNew : Bool
  does : Nat → Nat
inductive Step where | add (i : Item) | sweep (s : Sweep)
def byWord (i : Item) : Nat → Step → Nat
  | n, .sweep s => if s.name ∉ i.knew ∧ (i.name ∈ s.seen ∨ s.alsoNew) then s.does n else n
  | n, .add _ => n
/-- Items its author saw are covered. Items added later are not. Items added at the same time are covered exactly when
    the operation says so. The order of arrival makes no difference. -/
def TYPE_19 (v : List Step → Item → Nat) : Prop := ∀ (l m : List Item) s, ∀ i ∈ l ++ m, ∀ n, v (l.map .add ++ .sweep s :: m.map .add) i = n →
  (i.name ∈ s.seen → s.name ∉ i.knew → n = s.does i.amount) ∧ (s.name ∈ i.knew → n = i.amount) ∧
  (i.name ∉ s.seen → s.name ∉ i.knew → n = if s.alsoNew then s.does i.amount else i.amount)
theorem TYPE_19_met : TYPE_19 fun h i => h.foldl (byWord i) i.amount := by
  rintro l m s i _ n rfl
  have adds (l : List Item) (n) : (l.map Step.add).foldl (byWord i) n = n := by induction l <;> simp_all [byWord]
  simp only [List.foldl_append, List.foldl_cons, adds, byWord]
  exact ⟨fun a b => by simp [a, b], fun a => by simp [a], fun a b => by simp [a, b]⟩
/-- Covers only what its author had listed, whatever it declares. Everything doubles except the flour. -/
theorem TYPE_19_broken : ¬ TYPE_19 fun h i => h.foldl (fun n x => match x with | .sweep s => if i.name ∈ s.seen then s.does n else n | _ => n) i.amount :=
  fun all => absurd ((all [⟨1, 2, []⟩] [⟨2, 3, []⟩] ⟨9, [1], true, (2 * ·)⟩ ⟨2, 3, []⟩ (by simp) _ rfl).2.2 (by simp) (by simp)) (by decide)

/-- One act that puts many objects in new places. `whole` says that it makes sense only as a whole. -/
structure Arrange where
  objects : List Nat
  place : Nat → Nat
  whole : Bool
/-- Where an object stands after these acts, if anywhere. `out` says which objects are excluded, however late that was learned. -/
abbrev Stand := (out : Nat → Bool) → List Arrange → Nat → Option Nat
/-- Whichever of its objects are excluded, each of the others stands where the act put it, until another act moves that one.
    With an act that makes sense only as a whole this is so if none is excluded, and otherwise the act changes nothing. An excluded object stands nowhere. -/
def EDIT_16 (s : Stand) : Prop := ∀ out h, (∀ o, out o = true → s out h o = none) ∧ ∀ a k,
  ((a.whole = true → ∀ o ∈ a.objects, out o = false) →
    ∀ o ∈ a.objects, out o = false → (∀ b ∈ k, o ∉ b.objects) → s out (h ++ a :: k) o = some (a.place o)) ∧
  (a.whole = true → (∃ o ∈ a.objects, out o = true) → ∀ o, s out (h ++ a :: k) o = s out (h ++ k) o)
/-- `falls` says that an act does not count at all. -/
def arranged (falls : (Nat → Bool) → Arrange → Bool) : Stand := fun out h o => if out o then none else
  h.foldl (fun was a => if o ∈ a.objects ∧ falls out a = false then some (a.place o) else was) none
theorem EDIT_16_met : EDIT_16 (arranged fun out a => a.whole && a.objects.any out) := by
  refine fun out h => ⟨fun o x => by simp [arranged, x], fun a k => ⟨fun fine o m i no => ?_, fun w ⟨x, m, gone⟩ o => ?_⟩⟩
  · have stays : ∀ k : List Arrange, (∀ b ∈ k, o ∉ b.objects) → ∀ was : Option Nat, k.foldl (fun was a =>
        if o ∈ a.objects ∧ (a.whole && a.objects.any out) = false then some (a.place o) else was) was = was := by
      intro k; induction k <;> simp_all
    have counts : (a.whole && a.objects.any out) = false := by cases w : a.whole <;> simp_all
    simp only [arranged, i, List.foldl_append, List.foldl_cons, m, counts, and_self, ite_true, stays k no]; rfl
  · have falls : (a.whole && a.objects.any out) = true := by simp [w]; exact ⟨x, m, gone⟩
    simp only [arranged, List.foldl_append, List.foldl_cons, falls, Bool.true_eq_false, and_false, ite_false]
/-- An act counts only if every object it names does. One dot by somebody just removed, and all the others jump back. -/
theorem EDIT_16_broken : ¬ EDIT_16 (arranged fun out a => a.objects.any out) := fun all =>
  absurd (((all (· == 2) []).2 ⟨[1, 2], fun _ => 9, false⟩ []).1 (by simp) 1 (by simp) (by simp) (by simp)) (by decide)

/-! ## Rules over several edits -/

structure Booking where
  name : Nat
  room : Nat
  deriving DecidableEq
/-- A rule about each booking by itself, or no two bookings of one room. -/
inductive Rule where | each (ok : Booking → Bool) | oneEach
def clash (a b : Booking) : Bool := a.room == b.room && a != b
def holds : Rule → List Booking → Bool
  | .each ok, h => h.all ok
  | .oneEach, h => h.all fun a => h.all fun b => !clash a b
/-- A rule that two edits, each fine alone, can break together is not called guaranteed. One about each edit by itself is. -/
def TYPE_23 (guaranteed : Rule → Bool) : Prop :=
  (∀ r, guaranteed r → ∀ h a b, holds r (a :: h) → holds r (b :: h) → holds r (a :: b :: h)) ∧ ∀ ok, guaranteed (.each ok)
theorem TYPE_23_met : TYPE_23 fun | .each _ => true | .oneEach => false :=
  ⟨fun r g h a b => by cases r <;> simp_all [holds], fun _ => rfl⟩
/-- Promises whatever each phone checks for itself. -/
theorem TYPE_23_broken : ¬ TYPE_23 fun _ => true := fun all => absurd (all.1 .oneEach rfl [] ⟨1, 5⟩ ⟨2, 5⟩) (by decide)
/-- Whether a booking is reported. -/
abbrev Reported := Rule → List Booking → Booking → Bool
def clashes : Reported := fun r h b => h.contains b && match r with | .each ok => !ok b | .oneEach => h.any (clash · b)
/-- Reports the booking that arrived second. -/
def latecomer : Reported := fun _ h b => h.contains b && (h.takeWhile (· != b)).any (clash · b)
/-- The same bookings give the same report, in whatever order they arrived. Of any two that break the rule together
    at least one is reported, and one that is reported breaks it by itself or with another. -/
def TYPE_24 (x : Reported) : Prop := ∀ r h, (∀ k, Same h k → ∀ b, x r h b = x r k b) ∧
  (∀ a ∈ h, ∀ b ∈ h, holds r [a, b] = false → x r h a ∨ x r h b) ∧
  ∀ b, x r h b → b ∈ h ∧ (holds r [b] = false ∨ ∃ a ∈ h, holds r [a] ∧ holds r [a, b] = false)
theorem TYPE_24_met : TYPE_24 clashes := by
  intro r h
  refine ⟨fun k s b => ?_, ?_, ?_⟩
  · rw [Bool.eq_iff_iff]; cases r <;> simp [clashes, s _]
  · cases r <;> simp [clashes, holds, clash] <;> grind
  · cases r <;> simp [clashes, holds, clash] <;> grind
/-- Reporting nothing fails too. -/
theorem TYPE_24_broken : ¬ TYPE_24 (fun _ _ _ => false) ∧ ¬ TYPE_24 latecomer :=
  ⟨fun all => absurd ((all .oneEach [⟨1, 5⟩, ⟨2, 5⟩]).2.1 ⟨1, 5⟩ (by simp) ⟨2, 5⟩ (by simp)) (by decide),
   fun all => absurd ((all .oneEach [⟨1, 5⟩, ⟨2, 5⟩]).1 [⟨2, 5⟩, ⟨1, 5⟩] (by intro x; simp [or_comm]) ⟨2, 5⟩) (by decide)⟩

/-! ## A total -/

/-- A change is a name and an amount. -/
abbrev Change := Nat × Int
/-- From a start, the changes as they arrived, resends included, and the names of those taken back. -/
abbrev Total := Int → List Change → List Nat → Int
def sum (l : List Change) : Int := (l.map (·.2)).sum
def once : List Change → List Change
  | [] => []
  | c :: l => if c ∈ l then once l else c :: once l
def counted : Total := fun start h back => start + sum (once (h.filter (·.1 ∉ back)))
theorem mem_once (l : List Change) (c : Change) : c ∈ once l ↔ c ∈ l := by
  induction l with
  | nil => simp [once]
  | cons a l ih => unfold once; split <;> grind
theorem nodup_once (l : List Change) : (once l).Nodup := by
  induction l with
  | nil => simp [once]
  | cons a l ih => unfold once; split <;> simp_all [mem_once]
theorem sum_perm {l m : List Change} (p : l.Perm m) : sum l = sum m := by
  induction p with
  | nil => rfl
  | _ => simp_all [sum] <;> omega
/-- The start plus every change once, in whatever order and however often each arrived. -/
def SUM_1 (t : Total) : Prop := ∀ start h ones, ones.Nodup → Same h ones → t start h [] = start + sum ones
theorem SUM_1_met : SUM_1 counted := by
  intro start h ones nd s
  have : (once h).Perm ones := (List.perm_ext_iff_of_nodup (nodup_once h) nd).mpr fun c => (mem_once h c).trans (s c)
  simp [counted, ← sum_perm this, List.filter_eq_self.mpr]
/-- Everybody writes the new total, and the last one written stays. -/
theorem SUM_1_broken : ¬ SUM_1 fun start h _ => start + (h.getLast?.map (·.2)).getD 0 := fun all =>
  absurd (all 0 [(1, 3), (2, 7)] [(1, 3), (2, 7)] (by decide) (fun _ => Iff.rfl)) (by decide)
/-- The total is right, and taking a contribution back makes it that of a history which never had it. -/
def SUM_2 (t : Total) : Prop := SUM_1 t ∧ ∀ start h n back, t start h (n :: back) = t start (h.filter (·.1 ≠ n)) back
theorem SUM_2_met : SUM_2 counted := ⟨SUM_1_met, fun start h n back => by simp [counted, List.filter_filter, Bool.and_comm]⟩
/-- What is already in the total stays there. -/
theorem SUM_2_broken : ¬ SUM_2 fun start h _ => counted start h [] := fun all => absurd (all.2 0 [(1, 3), (2, 7)] 1 []) (by decide)

/-! ## What a later action needs

Facts have numbers. In a total, fact 0 is the total itself and fact `i + 1` is what person `i` gave. -/

abbrev Past := Nat → Int
/-- Whoever has these facts right gets the result right. -/
def Suffice (facts : List Nat) (result : Past → Int) : Prop := ∀ p q : Past, (∀ f ∈ facts, p f = q f) → result p = result q
/-- What can be done to a total later. -/
inductive Later where | add (n : Int) | takeBack (person : Nat)
def after : Later → Past → Int
  | .add n, p => p 0 + n
  | .takeBack i, p => p 0 - p (i + 1)
/-- The facts stated for an action are all it needs, and it needs each of them. -/
def TYPE_16 (states : Later → List Nat) : Prop := ∀ a, Suffice (states a) (after a) ∧
  ∀ f ∈ states a, ∃ p q : Past, (∀ g, g ≠ f → p g = q g) ∧ after a p ≠ after a q
theorem TYPE_16_met : TYPE_16 fun | .add _ => [0] | .takeBack i => [0, i + 1] := fun a => by
  refine ⟨fun p q s => by cases a <;> simp_all [after], fun f m => ⟨fun _ => 0, fun x => if x = f then 1 else 0, fun g ne => by simp [ne], ?_⟩⟩
  cases a <;> simp at m
  · subst m; simp [after]; omega
  · rcases m with rfl | rfl <;> simp [after]
/-- States that the total is enough for everything. -/
theorem TYPE_16_broken : ¬ TYPE_16 fun _ => [0] := fun all =>
  absurd ((all (.takeBack 0)).1 (fun f => if f = 0 then 10 else 3) (fun f => if f = 0 then 10 else 7) (by simp)) (by decide)

/-- A guest list marks two guests of one name. The names are facts 0 and 1, and sealed. -/
def twice : Past → Bool := fun p => p 0 == p 1
/-- The facts a type says it must read are all it needs to show the mark, and it needs each of them.
    Whether an edit is accepted, `takes`, never depends on a sealed fact, so that whoever may not read it decides the same. -/
def TYPE_15 (states : List Nat) (takes : Past → Bool) : Prop := (∀ p q : Past, (∀ f ∈ states, p f = q f) → twice p = twice q) ∧
  (∀ f ∈ states, ∃ p q : Past, (∀ g, g ≠ f → p g = q g) ∧ twice p ≠ twice q) ∧ ∀ p q, takes p = takes q
theorem TYPE_15_met : TYPE_15 [0, 1] fun _ => true := by
  refine ⟨fun p q s => by simp [twice, s], fun f m => ⟨fun _ => 0, fun x => if x = f then 1 else 0, fun g ne => by simp [ne], ?_⟩, fun _ _ => rfl⟩
  simp at m; rcases m with rfl | rfl <;> simp [twice]
/-- One never says that it must read the names, so a reader who may not read them sees no mark and does not know why.
    The other refuses the second guest of a name, and such a reader cannot tell. -/
theorem TYPE_15_broken : ¬ TYPE_15 [] (fun _ => true) ∧ ¬ TYPE_15 [0, 1] fun p => !twice p :=
  ⟨fun all => absurd (all.1 (fun _ => 0) (fun f => f) (by simp)) (by decide), fun all => absurd (all.2.2 (fun _ => 0) fun f => f) (by decide)⟩

/-- `needs` is what it states, and `brings` is what it declares to carry with it. -/
structure Action where
  needs : List Nat
  brings : List Nat
  result : Past → Int
def only (facts : List Nat) (p : Past) : Nat → Option Int := fun f => if f ∈ facts then some (p f) else none
/-- `readers` lists the facts each intended reader may read, and every action states all it needs. In an accepted type each
    reader can work out every result from what they may read and what the action brings. A type in which nobody lacks
    anything is accepted. -/
def TYPE_17 (accepts : List (List Nat) → List Action → Bool) : Prop := ∀ readers type, (∀ a ∈ type, Suffice a.needs a.result) →
  (accepts readers type → ∀ r ∈ readers, ∀ a ∈ type, ∃ work : (Nat → Option Int) → Int, ∀ p, work (only (r ++ a.brings) p) = a.result p) ∧
  ((∀ r ∈ readers, ∀ a ∈ type, ∀ f ∈ a.needs, f ∈ r ++ a.brings) → accepts readers type)
theorem TYPE_17_met : TYPE_17 fun readers type => readers.all fun r => type.all fun a => a.needs.all (r ++ a.brings).contains := by
  intro readers type honest
  simp only [List.all_eq_true, List.contains_iff_mem]
  exact ⟨fun ok r hr a ha => ⟨fun has => a.result fun f => (has f).getD 0, fun p =>
    honest a ha _ _ fun f hf => by simp only [only, ite_eq_left (ok r hr a ha f hf), Option.getD_some]⟩, id⟩
def takeBackAlice : Action := ⟨[0, 1], [], after (.takeBack 0)⟩
theorem alice_suffices : Suffice takeBackAlice.needs takeBackAlice.result := fun p q s => by simp_all [takeBackAlice, after]
/-- Accepts every type. Dana may read the total and not the amounts. -/
theorem TYPE_17_broken : ¬ TYPE_17 fun _ _ => true := fun all => by
  obtain ⟨work, right⟩ := (all [[0]] [takeBackAlice] (by simp [alice_suffices])).1 rfl [0] (by simp) takeBackAlice (by simp)
  have same : only [0] (fun f => if f = 0 then 10 else 3) = only [0] fun f => if f = 0 then 10 else 7 := by
    funext f; by_cases z : f = 0 <;> simp [only, z]
  exact absurd ((right _).symm.trans ((congrArg work same).trans (right _))) (by decide)

/-- `has` is what a device still holds, and `none` as an answer says that it cannot tell. Whatever the action, so also for one
    added later, no answer is wrong, and there is one whenever everything the action needs is still held. -/
def FORGET_20 (answer : Action → (Nat → Option Int) → Option Int) : Prop := ∀ a (p : Past) has, Suffice a.needs a.result →
  (∀ f v, has f = some v → v = p f) → (∀ v, answer a has = some v → v = a.result p) ∧ ((∀ f ∈ a.needs, has f ≠ none) → answer a has ≠ none)
theorem FORGET_20_met : FORGET_20 fun a has => if ∀ f ∈ a.needs, has f ≠ none then some (a.result fun f => (has f).getD 0) else none := by
  intro a p has honest held
  refine ⟨fun v e => ?_, fun all => by simp only [ite_eq_left all]; simp⟩
  simp only [Option.ite_none_right_eq_some, Option.some.injEq] at e
  rw [← e.2]
  refine honest _ _ fun f m => ?_
  obtain ⟨w, hw⟩ := Option.ne_none_iff_exists'.mp (e.1 f m); rw [hw]; exact held f w hw
/-- Counts what it no longer has as nothing. -/
theorem FORGET_20_broken : ¬ FORGET_20 fun a has => some (a.result fun f => (has f).getD 0) := fun all =>
  absurd ((all takeBackAlice (fun f => if f = 0 then 10 else 3) (fun f => if f = 0 then some 10 else none)
    alice_suffices (by intro f v; split <;> simp_all)).1 10 (by decide)) (by decide)

/-! ## Text and comments together -/

/-- A letter has a place of its own. A comment names the letter it is about. -/
inductive Mark where
  | letter (name place : Nat) (c : Char)
  | gone (name : Nat)
  | comment (name about : Nat)
  deriving DecidableEq
def Text (h : List Mark) (p : Nat) (c : Char) : Prop := ∃ n, .letter n p c ∈ h ∧ .gone n ∉ h
/-- A comment stays at the place of its letter, even when the letter is deleted. -/
def Comments (h : List Mark) (n p : Nat) : Prop := ∃ a c, .comment n a ∈ h ∧ .letter a p c ∈ h
/-- Forgets which letter a deleted one was, and keeps its place. -/
def blank (h : List Mark) : List Mark := h.map fun | .letter n p c => .letter n p (if .gone n ∈ h then ' ' else c) | m => m
/-- Forgets deleted letters altogether. -/
def bare (h : List Mark) : List Mark := h.filter fun | .letter n _ _ => .gone n ∉ h | _ => true
/-- What is kept answers for text and comments together, whatever letters, deletions and comments arrive later.
    Nothing in it depends on which letter a deleted one was. Nobody takes a deletion back here. -/
def FORGET_19 (tidy : List Mark → List Mark) : Prop := Enough (fun h => (Text h, Comments h)) tidy ∧
  ∀ h k n p c d, .gone n ∈ h ++ k → tidy (h ++ .letter n p c :: k) = tidy (h ++ .letter n p d :: k)
theorem FORGET_19_met : FORGET_19 blank := by
  have gone (h n) : .gone n ∈ blank h ↔ .gone n ∈ h := by simp only [blank, List.mem_map]; grind
  have comment (h n a) : .comment n a ∈ blank h ↔ .comment n a ∈ h := by simp only [blank, List.mem_map]; grind
  have letter (h n p c) : .letter n p c ∈ blank h ↔ ∃ d, .letter n p d ∈ h ∧ c = if .gone n ∈ h then ' ' else d := by
    simp only [blank, List.mem_map]; grind
  refine ⟨⟨fun k later => (Text (k ++ later), Comments (k ++ later)), fun h later => ?_⟩, fun h k n p c d g => ?_⟩
  · refine Prod.ext ?_ ?_ <;> funext a b <;> simp only [Text, Comments, List.mem_append, gone, comment, letter] <;> grind
  · simp only [blank, List.map_append, List.map_cons, List.mem_append, List.mem_cons, reduceCtorEq, false_or, List.mem_append.mp g, ite_true]
/-- For text alone this is enough. -/
theorem bare_text_alone : Enough Text bare := ⟨fun k later => Text (k ++ later), fun h later => by
  funext p c; simp only [Text, bare, List.mem_append, List.mem_filter]; grind⟩
/-- A comment made elsewhere on the deleted letter arrives, and has no place. -/
theorem FORGET_19_broken : ¬ FORGET_19 bare := fun all => by
  have := congrFun (congrFun (congrArg Prod.snd ((enough_iff _ bare).mp all.1 [.letter 1 5 'x', .gone 1] [.letter 1 6 'x', .gone 1] (by decide) [.comment 2 1])) 2) 5
  simp [Comments] at this

/-! ## One conversion -/

structure Task where
  name : Nat
  text : Nat
/-- A task in the new layout. -/
structure Card where
  name : Nat
  title : Nat
  done : Bool := false
/-- What a device makes of the old data. -/
abbrev Convert := Nat → List Task → List Card
/-- Two devices that convert the same tasks on their own hold together what either made, in whatever order each had them.
    Every task comes through with its words, and two tasks stay two. -/
def EVOLVE_10 (c : Convert) : Prop := ∀ d e a b, Same a b → Same (c d a ++ c e b) (c d a) ∧
  (c d a).map (·.title) = a.map (·.text) ∧ ((a.map (·.name)).Nodup → (c d a).Nodup)
theorem EVOLVE_10_met : EVOLVE_10 fun _ a => a.map fun t => ⟨t.name, t.text, false⟩ := by
  intro d e a b s
  refine ⟨fun x => by simp [s _], by simp, fun nd => ?_⟩
  simp only [List.Nodup, List.pairwise_map] at *
  exact nd.imp fun ne e => ne (congrArg Card.name e)
/-- Each device names what it converts itself. Every task is there twice. -/
theorem EVOLVE_10_broken : ¬ EVOLVE_10 fun device a => a.map fun t => ⟨1000 * device + t.name, t.text, false⟩ := fun all => by
  have := (all 1 2 [⟨1, 7⟩] [⟨1, 7⟩] fun _ => Iff.rfl).1 ⟨2001, 7, false⟩
  simp at this
end Ecrdt.Types
