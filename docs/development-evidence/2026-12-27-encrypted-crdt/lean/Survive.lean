/-! What must survive forgetting, what must be readable, and where the two meet.
    A history is a list of events and `observe` is everything one person is entitled to be told about it,
    waiting and refusals included. Nothing here says how anything is stored. -/
namespace Ecrdt.Survive
variable {Event Answer Kept View : Type}

/-! ## Keeping -/

/-- No later event ever makes a difference between these two pasts. -/
def Indistinct (observe : List Event → Answer) (a b : List Event) : Prop :=
  ∀ later, observe (a ++ later) = observe (b ++ later)

/-- What is kept answers every later question as the full history would. -/
def Enough (observe : List Event → Answer) (keep : List Event → Kept) : Prop :=
  ∃ answer : Kept → List Event → Answer, ∀ h later, answer (keep h) later = observe (h ++ later)

theorem factor {A B C : Type} [Nonempty C] (f : A → B) (g : A → C) :
    (∃ r : B → C, ∀ a, r (f a) = g a) ↔ ∀ x y, f x = f y → g x = g y := by
  classical
  constructor
  · rintro ⟨r, h⟩ x y e; rw [← h, ← h, e]
  · intro sep
    let r (b : B) : C := if q : ∃ a, f a = b then g q.choose else Classical.ofNonempty
    refine ⟨r, fun a => ?_⟩
    have q : ∃ z, f z = f a := ⟨a, rfl⟩
    have e : r (f a) = g q.choose := dite_eq_left q
    rw [e]; exact sep _ _ q.choose_spec

/-- **What must survive.** Keeping is enough exactly when two pasts that some later event
    could tell apart are never kept as the same thing. This is about facts held by everyone who can be asked. -/
theorem enough_iff [Nonempty Answer] (observe : List Event → Answer) (keep : List Event → Kept) :
    Enough observe keep ↔ ∀ a b, keep a = keep b → Indistinct observe a b := by
  constructor
  · rintro ⟨answer, right⟩ a b same later; rw [← right a, ← right b, same]
  · intro sep
    obtain ⟨r, ok⟩ := (factor keep fun h later => observe (h ++ later)).mpr fun a b e => funext (sep a b e)
    exact ⟨r, fun h later => congrFun (ok h) later⟩

/-- Supporting one more kind of later event can only raise what must be kept. -/
theorem more_events_more_kept (observe : List Event → Answer) (P Q : Event → Prop) (wider : ∀ e, P e → Q e) (a b : List Event)
    (same : ∀ later, (∀ e ∈ later, Q e) → observe (a ++ later) = observe (b ++ later)) :
    ∀ later, (∀ e ∈ later, P e) → observe (a ++ later) = observe (b ++ later) :=
  fun later small => same later fun e m => wider e (small e m)

/-! ## Reading -/

/-- `see` never separates two pasts that this person must not be able to tell apart. -/
def Hides (secret : List Event → List Event → Prop) (see : List Event → View) : Prop := ∀ a b, secret a b → see a = see b

/-- **Where keeping and hiding meet.** Someone who works alone, and can read all they hold, can answer everything
    and still know nothing they must not, exactly when no later event ever depends on the difference. -/
theorem alone_and_private_iff [Nonempty Answer] (observe : List Event → Answer) (secret : List Event → List Event → Prop) :
    (∃ (View : Type) (see : List Event → View), Hides secret see ∧ Enough observe see) ↔ ∀ a b, secret a b → Indistinct observe a b := by
  constructor
  · rintro ⟨_, see, hides, enough⟩ a b s; exact (enough_iff observe see).mp enough a b (hides a b s)
  · intro fine
    exact ⟨List Event → Answer, fun h later => observe (h ++ later), fun a b s => funext (fine a b s), fun k => k, fun _ _ => rfl⟩

/-- A right answer gives away the difference it depends on, whatever hid it before. Limit 1. -/
theorem answer_reveals (observe : List Event → Answer) (a b later : List Event) (differ : observe (a ++ later) ≠ observe (b ++ later))
    (see : List Event → View) (read : View → Answer) (right : ∀ h, read (see h) = observe h) : see (a ++ later) ≠ see (b ++ later) :=
  fun same => differ (by rw [← right, ← right, same])

/-- **The way out.** Someone who sees only the present answer learns nothing they must not, if the present answer does not depend on it.
    And whoever knows the rest can hand over, when the question comes, no more than the new answer. The price is that they must be there. -/
theorem told_when_asked (observe : List Event → Answer) (secret : List Event → List Event → Prop)
    (now : ∀ a b, secret a b → observe a = observe b) : Hides secret observe ∧
    ∃ (gift : List Event → List Event → Answer) (answer : Answer → Answer → Answer), (∀ h later, answer (observe h) (gift h later) = observe (h ++ later)) ∧
      ∀ a b later, observe (a ++ later) = observe (b ++ later) → gift a later = gift b later :=
  ⟨now, fun h later => observe (h ++ later), fun _ g => g, fun _ _ => rfl, fun _ _ _ e => e⟩

/-! ## Which sealed contents a type must read -/

variable {Shape Content Decision Fact : Type}
def shape (h : List (Shape × Content)) : List Shape := h.map (·.1)
/-- Changing sealed contents never changes a decision. -/
def Blind (decide : List (Shape × Content) → Decision) : Prop := ∀ a b, shape a = shape b → decide a = decide b

/-- A type runs on shapes alone exactly when it is blind to contents. -/
theorem blind_iff [Nonempty Decision] (decide : List (Shape × Content) → Decision) :
    (∃ rule : List Shape → Decision, ∀ h, rule (shape h) = decide h) ↔ Blind decide := factor shape decide
/-- Otherwise it needs some fact about contents, and this says when a given fact will do. -/
theorem needs_iff [Nonempty Decision] (decide : List (Shape × Content) → Decision) (fact : List (Shape × Content) → Fact) :
    (∃ rule : List Shape → Fact → Decision, ∀ h, rule (shape h) (fact h) = decide h) ↔
      ∀ a b, shape a = shape b → fact a = fact b → decide a = decide b := by
  constructor
  · rintro ⟨rule, h⟩ a b s f; rw [← h, ← h, s, f]
  · intro sep
    obtain ⟨r, h⟩ := (factor (fun x => (shape x, fact x)) decide).mpr fun x y e => sep x y (congrArg Prod.fst e) (congrArg Prod.snd e)
    exact ⟨fun s f => r (s, f), h⟩
/-- And no fact that will do hides what the decision shows. No proof system goes below this. -/
theorem least_disclosure (decide : List (Shape × Content) → Decision) (fact : List (Shape × Content) → Fact)
    (rule : List Shape → Fact → Decision) (enough : ∀ h, rule (shape h) (fact h) = decide h) (a b) (s : shape a = shape b)
    (differ : decide a ≠ decide b) : fact a ≠ fact b := fun f => differ (by rw [← enough, ← enough, s, f])

/-! ## A total -/
namespace Total
inductive Change where | add (id : Nat) (n : Int) | takeBack (id : Nat)
  deriving DecidableEq, Repr
/-- The first statement under an identity counts, and a repeat is a resend. -/
def parts (h : List Change) : List (Nat × Int) :=
  h.foldl (fun acc e => match e with | .add i n => if acc.any (·.1 == i) then acc else acc ++ [(i, n)] | .takeBack _ => acc) []
def total (h : List Change) : Int := ((parts h).filter fun p => !h.contains (.takeBack p.1)).foldl (fun s p => s + p.2) 0
def aliceThree := [Change.add 1 3, Change.add 2 7]
def aliceSeven := [Change.add 1 7, Change.add 2 3]
example : total aliceThree = 10 ∧ total aliceSeven = 10 := by decide
/-- With "take back Alice's part", ten is not enough and cannot stay secret either. SUM-2, TYPE-16. -/
theorem taking_back_needs_amounts : ¬ Indistinct total aliceThree aliceSeven := fun h => absurd (h [.takeBack 1]) (by decide)
theorem no_private_taking_back (secret : List Change → List Change → Prop) (s : secret aliceThree aliceSeven) :
    ¬ ∃ (View : Type) (see : List Change → View), Hides secret see ∧ Enough total see :=
  fun e => taking_back_needs_amounts ((alone_and_private_iff total secret).mp e _ _ s)
/-- Even with nothing but additions the bare total is not enough: a resend looks like new money. SUM-1, FORGET-3. -/
theorem total_forgets_resends : ¬ Enough total total := fun h =>
  absurd ((enough_iff total total).mp h [.add 1 3] [.add 2 3] (by decide) [.add 1 3]) (by decide)
/-- The total with the identities it already includes is enough for additions. Seen once, it does not tell apart
    two pasts whose parts add up the same. Seen before and after an addition, it gives that amount away. -/
def step (k : List Nat × Int) (e : Nat × Int) : List Nat × Int := if k.1.contains e.1 then k else (k.1 ++ [e.1], k.2 + e.2)
def keep (h : List (Nat × Int)) : List Nat × Int := h.foldl step ([], 0)
theorem additions_need_only_names : Enough (fun h => (keep h).2) keep :=
  ⟨fun k later => (later.foldl step k).2, fun h later => by simp [keep, List.foldl_append]⟩
example : keep [(1, 3), (2, 7)] = keep [(1, 7), (2, 3)] := by decide
end Total

/-! ## A letter beside a deleted one -/
namespace Letters
/-- Placed by naming the letter it follows, 0 being the start. -/
inductive Ref where | put (id after : Nat) (c : Char) | del (id : Nat)
  deriving DecidableEq, Repr
def known (h : List Ref) (n : Nat) : Bool := n == 0 || h.any fun | .put i _ _ => i == n | _ => false
/-- The letters that can be placed and are not deleted. -/
def shown (h : List Ref) : List Char := h.filterMap fun
  | .put i a c => if known h a && !h.contains (.del i) then some c else none
  | _ => none
/-- Dropping all trace of a deleted letter leaves the same page, and a late neighbour is then lost. -/
theorem by_reference_needs_the_record : shown [.put 1 0 'x', .del 1] = shown [] ∧ ¬ Indistinct shown [.put 1 0 'x', .del 1] [] :=
  ⟨by decide, fun h => absurd (h [.put 2 1 'z']) (by decide)⟩

/-- Placed by a position of its own. -/
inductive Own (Place : Type) where | put (id : Nat) (at_ : Place) (c : Char) | del (id : Nat)
variable {Place : Type}
def Shown (h : List (Own Place)) (i : Nat) (p : Place) (c : Char) : Prop := .put i p c ∈ h ∧ .del i ∉ h
open Classical in
/-- Keeps nothing of a deleted letter but its identity. -/
noncomputable def tidy (h : List (Own Place)) : List (Own Place) := h.filter fun | .put i _ _ => decide (.del i ∉ h) | .del _ => true
/-- Neither the place nor the letter is ever needed again, whatever arrives, the deleted letter itself included. -/
theorem own_place_needs_only_the_name (h later : List (Own Place)) (i p c) : Shown (tidy h ++ later) i p c ↔ Shown (h ++ later) i p c := by
  classical
  unfold Shown tidy
  simp only [List.mem_append, List.mem_filter, not_or]
  constructor
  · rintro ⟨a, b, c'⟩
    exact ⟨a.imp And.left id, fun m => b ⟨m, trivial⟩, c'⟩
  · rintro ⟨a, b, c'⟩
    exact ⟨a.imp (fun m => ⟨m, by simpa using b⟩) id, fun m => b m.1, c'⟩
end Letters
end Ecrdt.Survive
