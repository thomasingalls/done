import Std

/- One pinned parent for one field. A "cut" identifies the entire signed
   proposal including its key and grant. Facts are authenticated row names.
   Histories include all old signatures even after reconsideration. -/
namespace Scoped

abbrev Seat := Fin 4

-- At least three of four. Name the one possibly absent position.
def three (p : Seat → Prop) : Prop :=
  ∃ missing : Seat, ∀ i, i ≠ missing → p i

theorem overlap {a b : Seat → Prop} (ha : three a) (hb : three b) (bad : Seat) :
    ∃ i, i ≠ bad ∧ a i ∧ b i := by
  obtain ⟨x, hx⟩ := ha
  obtain ⟨y, hy⟩ := hb
  have room : ∀ i j k : Seat, ∃ t : Seat, t ≠ k ∧ t ≠ i ∧ t ≠ j := by decide
  obtain ⟨i, good, ax, by'⟩ := room x y bad
  exact ⟨i, good, hx i ax, hy i by'⟩

variable {Cut Fact : Type}
-- The per-fact promise overapproximates the concrete evidence. Three
-- signatures on one exact set imply three acknowledgments of each member.
def registered (acks : Seat → Fact → Prop) (f : Fact) :=
  three (fun i => acks i f)

-- All acknowledgments in this log precede its first vote. The state
-- transition never reopens registration. We only need one row from a
-- conflicting receipt, and allow arbitrary further rows in the new cut.
inductive Log (has : Cut → Fact → Prop) (acks : Seat → Fact → Prop) (i : Seat)
    : List Cut → Prop where
  | none : Log has acks i []
  | first (c : Cut) (covers : ∀ f, acks i f → has c f) : Log has acks i [c]
  | change {old : Cut} {rest : List Cut} (next : Cut) (prior : Log has acks i (old :: rest))
      (exclusion : ∃ f, registered acks f ∧ ¬ has old f)
      (extendsOld : ∀ f, has old f → has next f) : Log has acks i (next :: old :: rest)

variable {has : Cut → Fact → Prop} {acks : Seat → Fact → Prop}
variable {i : Seat} {xs : List Cut}

theorem Log.remembers (h : Log has acks i xs) :
    ∀ c ∈ xs, ∀ f, acks i f → has c f := by
  induction h with
  | none => simp
  | first c covers => simpa
  | @change old rest next prior exclusion extendsOld ih =>
    intro c mem f ack
    rcases List.mem_cons.mp mem with eq | older
    · subst c
      exact extendsOld f (ih old (by simp) f ack)
    · exact ih c older f ack

def coversAll (has : Cut → Fact → Prop) (acks : Seat → Fact → Prop) (c : Cut) :=
  ∀ f, registered acks f → has c f

-- Every superseded choice is impossible under the same evidence.
theorem Log.oldImpossible {c : Cut} (h : Log has acks i (c :: xs)) :
    ∀ past ∈ xs, ¬ coversAll has acks past := by
  generalize eq : c :: xs = votes at h
  induction h generalizing c xs with
  | none => cases eq
  | first => cases eq; simp
  | @change old rest next prior exclusion extendsOld ih =>
    cases eq
    intro past mem possible
    rcases List.mem_cons.mp mem with eq' | tail
    · subst past
      obtain ⟨f, proof, omitted⟩ := exclusion
      exact omitted (possible f proof)
    · exact ih rfl past tail possible

variable {votes : Seat → List Cut}

def certified (votes : Seat → List Cut) (c : Cut) :=
  three (fun seat => c ∈ votes seat)

-- One possibly faulty position. All others preserve their serialized log.
def follows (bad : Seat) (has : Cut → Fact → Prop) (acks : Seat → Fact → Prop)
    (votes : Seat → List Cut) :=
  ∀ seat, seat ≠ bad → Log has acks seat (votes seat)

theorem includes {bad : Seat} (rule : follows bad has acks votes)
    {c : Cut} (hc : certified votes c) : coversAll has acks c := by
  intro f ack
  obtain ⟨seat, good, signed, promised⟩ := overlap hc ack bad
  exact (rule seat good).remembers c signed f promised

theorem unique {bad : Seat} (rule : follows bad has acks votes)
    {a b : Cut} (ha : certified votes a) (hb : certified votes b) : a = b := by
  obtain ⟨seat, good, va, vb⟩ := overlap ha hb bad
  have log := rule seat good
  cases h : votes seat with
  | nil => simp [h] at va
  | cons last rest =>
    rw [h] at log va vb
    have only : ∀ c ∈ last :: rest, coversAll has acks c → c = last := by
      intro c mem eligible
      rcases List.mem_cons.mp mem with eq | earlier
      · exact eq
      · exact False.elim (log.oldImpossible c earlier eligible)
    exact (only a va (includes rule ha)).trans (only b vb (includes rule hb)).symm

#print axioms includes
#print axioms unique
end Scoped
