import Source

-- The edges are the *whole* declared sources of admitted events.
-- In particular, membership implies all dependencies of the member.
namespace Candidate
open Unseen
variable {E : Type} {edge : E → E → Prop}

def ClosedSources (edge : E → E → Prop) :=
  ∀ a b c, edge a b → edge b c → edge a c

def Comparable (edge : E → E → Prop) (x y : E) :=
  x = y ∨ edge x y ∨ edge y x

def OneStream (edge : E → E → Prop) (members : List E) :=
  ∀ x ∈ members, ∀ y ∈ members, Comparable edge x y

def Exact (edge : E → E → Prop) (t : E → Nat) (members : List E) :=
  ∀ x ∈ members, ∀ z, t z < t x ↔ edge x z

-- Stable partition at x. Put its declared source first, x next,
-- then the remainder. No ordering among unrelated writers is assumed.
noncomputable def prioritize (edge : E → E → Prop) (t : E → Nat)
    (n : Nat) (x z : E) : Nat := by
  classical
  exact if edge x z then t z else if z = x then n else t z + n + 1

variable {t : E → Nat} {n : Nat}

theorem promote (closed : ClosedSources edge) (legal : Delivery edge t)
    (small : ∀ a, t a < n) (x : E) :
    Delivery edge (prioritize edge t n x) ∧
    (∀ a, prioritize edge t n x a < 2*n+1) ∧
    (∀ z, prioritize edge t n x z < prioritize edge t n x x ↔ edge x z) := by
  have ir : ¬ edge x x := fun h => (Nat.lt_irrefl _) (legal.2 _ _ h)
  refine ⟨⟨?_, ?_⟩, ?_, ?_⟩
  · intro a b eq
    have := small a
    have := small b
    unfold prioritize at eq
    apply legal.1
    grind
  · intro a b ab
    have := legal.2 a b ab
    have := small b
    by_cases h : edge x a
    · simp [prioritize, closed x a b h ab, *]
    · by_cases eq : a = x
      · subst a
        simp [prioritize, *]
      · unfold prioritize
        grind
  · intro a
    have := small a
    unfold prioritize
    grind
  · intro z
    have := small z
    simp [prioritize, ir]
    grind

theorem preserve (closed : ClosedSources edge) (legal : Delivery edge t)
    (small : ∀ a, t a < n) (x y : E) (comparable : Comparable edge x y)
    (before : ∀ z, t z < t y ↔ edge y z) :
    ∀ z, prioritize edge t n x z < prioritize edge t n x y ↔ edge y z := by
  intro z
  constructor
  · intro lt
    rcases comparable with eq | xy | yx
    · subst y
      exact ((promote closed legal small x).2.2 z).mp lt
    · apply (before z).mp
      have := small y
      unfold prioritize at lt
      grind
    · by_cases xz : edge x z
      · exact closed y x z yx xz
      · by_cases eq : z = x
        · exact eq.symm ▸ yx
        · have rev : ¬edge x y := by
            intro bad
            exact (Nat.lt_irrefl _) (legal.2 _ _ (closed x y x bad yx))
          have ne : y ≠ x := fun h => (Nat.lt_irrefl _) (legal.2 _ _ (h ▸ yx : edge x x))
          simp [prioritize, ne, eq, xz, rev] at lt
          exact (before z).mp lt
  · exact (promote closed legal small x).1.2 y z

-- Exactly when one legal replay can reproduce every tracked event's
-- declared prefix. "OneStream" only asserts comparability of these facts.
theorem trackedReplay (closed : ClosedSources edge) (legal : Delivery edge t)
    (small : ∀ a, t a < n) (members : List E) :
    OneStream edge members ↔
      ∃ (order : E → Nat) (bound : Nat), Delivery edge order ∧
        (∀ a, order a < bound) ∧ Exact edge order members := by
  constructor
  · induction members with
    | nil => exact fun _ => ⟨t,n,legal,small,by simp [Exact]⟩
    | cons x xs ih =>
      intro stream
      have tail : OneStream edge xs := by
        intro a ha b hb
        exact stream a (by simp [ha]) b (by simp [hb])
      obtain ⟨u,k,ok,size,prior⟩ := ih tail
      obtain ⟨next,bnd,prefixAtX⟩ := promote closed ok size x
      refine ⟨_,_,next,bnd,?_⟩
      intro y hy
      rcases List.mem_cons.mp hy with eq | h
      · exact eq.symm ▸ prefixAtX
      · exact preserve closed ok size x y (stream x (by simp) y (by simp [h])) (prior y h)
  · rintro ⟨order,_,ok,_,exactly⟩ x hx y hy
    rcases Nat.lt_trichotomy (order x) (order y) with l | e | g
    · exact .inr (.inr ((exactly y hy x).mp l))
    · exact .inl (ok.1 e)
    · exact .inr (.inl ((exactly x hx y).mp g))

-- Dropping the chain condition cannot justify combining two concurrent
-- transactions, both made on empty documents, into one tracked replay.
example : ¬ ∃ (order : Bool → Nat), Delivery (fun _ _ => False) order ∧
    Exact (fun _ _ => False) order [true, false] := by
  rintro ⟨order, ok, exactness⟩
  have a := exactness true (by simp) false
  have b := exactness false (by simp) true
  have eq := Nat.le_antisymm (Nat.le_of_not_gt a.mp) (Nat.le_of_not_gt b.mp)
  cases ok.1 eq

#print axioms Candidate.trackedReplay
end Candidate
