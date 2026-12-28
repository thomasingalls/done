import Retained

namespace Returning
open Closure Reader Retained

-- One independently scoped publisher stream. An edge relates a newer
-- head, the exact interpretation bound there, and its preceding head.
-- No assumption that the issuer has only ever signed one history.
variable {H F O : Type} {edge : H → F → H → Prop}

def Binding (edge : H → F → H → Prop) : Prop :=
  ∀ h f g p q, edge h f p → edge h g q → f = g ∧ p = q

-- d counts later positions of this publisher alone. Both the receiver's
-- prior replay and the supplied path have to start at the receiver's tip.
inductive At (edge : H → F → H → Prop) : H → Nat → F → Prop
  | here {h f p} (step : edge h f p) : At edge h 0 f
  | earlier {h f p d x} (step : edge h f p) (older : At edge p d x) :
      At edge h (d+1) x

theorem sameFact (bind : Binding edge) {h : H} {d : Nat} {f g : F}
    (seen : At edge h d f) (sent : At edge h d g) : f = g := by
  induction seen with
  | here a =>
      cases sent with
      | here b => exact (bind _ _ _ _ _ a b).1
  | earlier a _ ih =>
      cases sent with
      | earlier b w =>
          have same := (bind _ _ _ _ _ a b).2
          cases same
          exact ih w

-- Each positive fact supplies only the slot(s) it created, including
-- their offsets. It cannot certify an empty slot or an absent retry.
def add (small : Cut O) (fact : Slot → Option O) : Cut O :=
  fun k => match fact k with
    | none => small k
    | some v => some (some v)

theorem preserve {small : Cut O} {full fact : Slot → Option O}
    (ok : supported small full)
    (admitted : ∀ k v, fact k = some v → full k = some v) :
    supported (add small fact) full := by
  intro k v h
  unfold add at h
  split at h
  · exact ok k v h
  · rename_i x made
    cases h
    exact admitted k x made

theorem anchored [DecidableEq O] {small : Cut O} {full : Slot → Option O}
    (ok : supported small full) (meaning : F → Slot → Option O)
    (bind : Binding edge) {h : H} {d : Nat} {f g : F}
    (seen : At edge h d f)
    (admitted : ∀ k v, meaning f k = some v → full k = some v)
    (sent : At edge h d g) (es : List (Slot × O)) (v : Verdict)
    (answered : ask (add small (meaning g)) es = some v) :
    judge full es = v := by
  have eq := sameFact bind seen sent
  cases eq
  exact sound (preserve ok admitted) es v answered

-- Two locally unambiguous histories may have different heads. A signature
-- on either old fact (modelled by Signed) is compatible with this situation.
-- Dropping the common head lets exactly the same deletion get opposite answers.
def branch (h : Nat) (f : Bool) (p : Nat) : Prop :=
  (h = 1 ∧ f = true ∧ p = 0) ∨ (h = 2 ∧ f = false ∧ p = 0) ∨
  (h = 3 ∧ f = true ∧ p = 1) ∨ (h = 4 ∧ f = true ∧ p = 2)

-- The issuer acknowledges facts from both branches one position back.
def Signed (f : Bool) : Prop := ∃ h, At branch h 1 f

theorem splitHistory :
    Binding branch ∧ Signed true ∧ Signed false ∧
    At branch 3 1 true ∧ At branch 4 1 false ∧
    judge (fun _ => some true) [((73,0),true)] = .apply ∧
    judge (fun _ => some false) [((73,0),true)] = .dispute := by
  have first : At branch 3 1 true :=
    .earlier (p := 1) (f := true) (by simp [branch])
      (.here (p := 0) (by simp [branch]))
  have second : At branch 4 1 false :=
    .earlier (p := 2) (f := true) (by simp [branch])
      (.here (p := 0) (by simp [branch]))

  refine ⟨?_, ⟨3, first⟩, ⟨4, second⟩, first, second, by decide, by decide⟩
  intro h f g p q a b
  unfold branch at a b
  rcases a with a | a | a | a <;> rcases b with b | b | b | b <;> simp_all

#print axioms sameFact
#print axioms preserve
#print axioms anchored
#print axioms splitHistory

end Returning
