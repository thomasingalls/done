import Cut

/- Cut.lean assumes `Honest`. This file says which facts about devices give it,
   what the application's comparison can and cannot conclude from it, and when
   an identifier may be called settled. The ledger lists everything the service
   accepted in order: uploads, and also each handoff to a new device. -/
namespace Evidence
open Cut

variable {Slot Creation Content : Type}

-- The only ways a device can hold a creation before its upload at place i.
inductive Knows (base : List (Slot × Creation)) (ledger : List (Upload Slot Creation))
    (own : Slot × Creation → Prop) (i : Nat) : Slot × Creation → Prop
  | start {p : Slot × Creation} : p ∈ base → Knows base ledger own i p
  | received {p : Slot × Creation} (j : Nat) (v : Upload Slot Creation) :
      j < i → ledger[j]? = some v → p ∈ v.makes → Knows base ledger own i p
  | typed {p : Slot × Creation} : own p → Knows base ledger own i p

-- A device sends its own originals in the order it made them.
def InOrder (ledger : List (Upload Slot Creation)) (own : Slot × Creation → Prop)
    (i : Nat) (u : Upload Slot Creation) : Prop :=
  ∀ p ∈ u.names, own p → p ∈ u.makes ∨
    ∃ (j : Nat) (v : Upload Slot Creation), j < i ∧ ledger[j]? = some v ∧ p ∈ v.makes

theorem honest {base : List (Slot × Creation)} {ledger : List (Upload Slot Creation)}
    (devices : ∀ (i : Nat) (u : Upload Slot Creation), ledger[i]? = some u →
      ∃ own : Slot × Creation → Prop,
        (∀ p ∈ u.names, Knows base ledger own i p) ∧ InOrder ledger own i u) :
    Honest base ledger := by
  intro i u at_ p hp
  obtain ⟨own, knows, order⟩ := devices i u at_
  cases knows p hp with
  | start h => exact Or.inl h
  | received j v lt h m => exact Or.inr (Or.inr ⟨j, v, lt, h, m⟩)
  | typed h =>
    rcases order p hp h with m | e
    · exact Or.inr (Or.inl m)
    · exact Or.inr (Or.inr e)

-- A receiver has to read EVERY stream in the cut, its own included. Stream 2 is
-- this device's own, written by another life of a restored copy.
def sibling : Upload Nat Bool := ⟨2, [(73, true)], []⟩
def reply : Upload Nat Bool := ⟨1, [], [(73, true)]⟩

theorem ownStream : ∃ read : Nat → Nat, (∀ s, s ≠ 2 → 2 ≤ read s) ∧
    ¬ Seen [] [sibling, reply] read (73, true) := by
  refine ⟨fun s => if s = 2 then 0 else 2, by intro s h; simp [h], ?_⟩
  rintro (h | ⟨j, v, lt, at_, h⟩)
  · simp at h
  · match j with
    | 0 => simp at at_; subst at_; simp [sibling] at lt
    | 1 => simp at at_; subst at_; simp [reply] at h
    | n + 2 => simp at at_

-- The application compares what creations look like, not which creation they are.
-- A clean comparison therefore proves equal content at the slot and no more.
theorem sameLook {base : List (Slot × Creation)} {ledger : List (Upload Slot Creation)}
    {look : Creation → Content} {read : Nat → Nat} {i : Nat} {u : Upload Slot Creation}
    {kept : Slot → Creation → Prop} {s : Slot} {c d : Creation}
    (premise : Honest base ledger) (page : ledger[i]? = some u) (after : ∀ s, i < read s)
    (clean : ∀ x y, (kept s x ∨ Seen base ledger read (s, x)) →
      (kept s y ∨ Seen base ledger read (s, y)) → look x = look y)
    (named : (s, c) ∈ u.names) (here : kept s d) : look c = look d :=
  clean c d (Or.inr (closed premise page after _ named)) (Or.inl here)

-- Writing nobody was offered is the exception. Whatever the author named, it was
-- not this, however alike the two look.
theorem neverOffered {base : List (Slot × Creation)} {ledger : List (Upload Slot Creation)}
    {read : Nat → Nat} {i : Nat} {u : Upload Slot Creation} {s : Slot} {c d : Creation}
    (premise : Honest base ledger) (page : ledger[i]? = some u) (after : ∀ s, i < read s)
    (named : (s, c) ∈ u.names) (secret : ¬ Seen base ledger read (s, d)) : c ≠ d := by
  intro same
  subst same
  exact secret (closed premise page after _ named)

-- A slot is settled for an author who already held its creation and never holds
-- two meanings. Starting text qualifies because every device begins with it.
theorem settled {view : Slot × Creation → Prop} {common : List (Slot × Creation)}
    {s : Slot} {b c : Creation} (had : ∀ p ∈ common, view p)
    (single : ∀ x y, view (s, x) → view (s, y) → x = y)
    (named : view (s, c)) (inCommon : (s, b) ∈ common) : c = b :=
  single c b named (had _ inCommon)

-- Admission of a snapshot says nothing about what an offline author held. Both
-- uploads below satisfy the premise and the author's view has one meaning.
def covered : Upload Nat Bool := ⟨0, [(73, true)], []⟩
def rival : Upload Nat Bool := ⟨1, [(73, false)], []⟩
def later : Upload Nat Bool := ⟨2, [], [(73, false)]⟩

theorem snapshotDoesNotSettle : Honest [] [covered, rival, later] ∧
    ∃ view : Nat × Bool → Prop, (∀ p ∈ later.names, view p) ∧
      (∀ s x y, view (s, x) → view (s, y) → x = y) ∧
      ∃ p ∈ covered.makes, ∃ q ∈ later.names, p.1 = q.1 ∧ p.2 ≠ q.2 := by
  constructor
  · intro i u page p hp
    match i with
    | 0 => simp at page; subst page; simp [covered] at hp
    | 1 => simp at page; subst page; simp [rival] at hp
    | 2 =>
      simp at page; subst page
      exact Or.inr (Or.inr ⟨1, rival, by decide, rfl, by simpa [rival, later] using hp⟩)
    | n + 3 => simp at page
  · refine ⟨fun p => p = (73, false), by simp [later], ?_, ?_⟩
    · intro s x y h k
      simp at h k
      rw [h.2, k.2]
    · exact ⟨(73, true), by simp [covered], (73, false), by simp [later], rfl, by decide⟩

end Evidence
#print axioms Evidence.honest
#print axioms Evidence.ownStream
#print axioms Evidence.sameLook
#print axioms Evidence.neverOffered
#print axioms Evidence.settled
#print axioms Evidence.snapshotDoesNotSettle
