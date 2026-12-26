import Address

/- The receiver can use a public name only if it resolves to the same creation
   as the sender froze. Names are abstract. This checks no encoding or receipt
   implementation. Only complete, authenticated resolution counts as evidence. -/
namespace Transfer

-- Identity of one clock unit. Extend a source occurrence with the ordered
-- evidence of any external dependencies of its exact original frame.
inductive Creation where
  | anchor (checkpoint offset : Nat)
  | birth (locator original offset : Nat)
  | binds (source predecessor : Creation)
  deriving DecidableEq

variable {Key : Type}

-- All lookups succeed or the observation is incomplete. In particular two
-- missing observations never give permission to apply anything.
def resolve (index : Key → Option Creation) : List Key → Option (List Creation)
  | [] => some []
  | k :: ks => do
    let x ← index k
    let xs ← resolve index ks
    return x :: xs

theorem pointwise {left right : Key → Option Creation} {xs : List Key} {facts : List Creation}
    (l : resolve left xs = some facts) (r : resolve right xs = some facts) :
    ∀ k ∈ xs, ∃ c, left k = some c ∧ right k = some c := by
  induction xs generalizing facts with
  | nil => simp
  | cons h t ih =>
    cases a : left h <;> cases b : right h <;>
      cases u : resolve left t <;> cases v : resolve right t <;>
      simp [resolve, a, b, u, v] at l r
    rw [← l] at r
    simp at r
    obtain ⟨rfl,rfl⟩ := r
    exact List.forall_mem_cons.mpr ⟨⟨_, a, b⟩, ih u v⟩

-- An arbitrary sequence of (role, slot) lookups, including repeated
-- references and each covered unit in an interval. The recipient derives
-- this same sequence from the authenticated original under pinned rules.
variable {Edge Name : Type}

def ready (lookup : Name → Option Creation) (names : List Name)
    (basis : Option (List Creation)) : Prop :=
  ∃ facts, basis = some facts ∧ resolve lookup names = some facts

private theorem congruent {left right : Key → Option Creation} {xs : List Key}
    (stable : ∀ k ∈ xs, left k = right k) : resolve left xs = resolve right xs := by
  induction xs with
  | nil => rfl
  | cons h t ih =>
    obtain ⟨hh, ht⟩ := List.forall_mem_cons.mp stable
    simp only [resolve, hh, ih ht]

-- Capture once, against the admitted pre-state. Translation may be delayed,
-- arbitrarily retried and checked in different local views. Agreement on
-- verified names is required only on the proposed references.
theorem transfer {origin current : Edge → Option Creation} {footprint : List Edge}
    {sender receiver : Name → Option Creation} {names : List Name}
    (release : ready sender names (resolve origin footprint))
    (admit : ready receiver names (resolve current footprint))
    (stable : ∀ n ∈ names, sender n = receiver n) :
    ∀ e ∈ footprint, ∃ c, origin e = some c ∧ current e = some c := by
  have eq := congruent stable
  obtain ⟨a, pre, frozen⟩ := release
  obtain ⟨b, now, checked⟩ := admit
  rw [eq, checked] at frozen
  cases frozen
  exact pointwise pre now

-- When all participants enforce both checks and a validated prefix assigns
-- at most one meaning per slot, the sequence of slots CAN itself be the
-- public reference. This does not let a receiver tell whether the writer
-- actually performed the release check. "fixed" is a relation, not a way
-- to reconstruct a creator from the receiver's current document.
theorem slots {origin current sent arrived : Edge → Option Creation}
    {edges : List Edge} {fixed : Edge → Creation → Prop}
    (release : ready sent edges (resolve origin edges))
    (admit : ready arrived edges (resolve current edges))
    (outgoing : ∀ k c, sent k = some c → fixed k c)
    (incoming : ∀ k c, arrived k = some c → fixed k c)
    (unique : ∀ k c d, fixed k c → fixed k d → c = d) :
    ∀ k ∈ edges, ∃ c, origin k = some c ∧ current k = some c := by
  apply transfer release admit
  intro k hk
  obtain ⟨_, pre, ok⟩ := release
  obtain ⟨_, now, valid⟩ := admit
  obtain ⟨c, _, l⟩ := pointwise pre ok k hk
  obtain ⟨d, _, r⟩ := pointwise now valid k hk
  rw [l, r, unique k c d (outgoing k c l) (incoming k d r)]

-- With eventual matching complete information, the original slots need
-- no new identifiers. This statement has no delivery/scheduling premise.
theorem available {basis known : Edge → Option Creation} {edges : List Edge}
    {facts : List Creation} (complete : resolve basis edges = some facts)
    (consistent : ∀ k ∈ edges, basis k = known k) :
    ready known edges (resolve basis edges) := by
  exact ⟨facts, complete, (congruent consistent).symm.trans complete⟩

theorem absent {index : Edge → Option Creation} {edges : List Edge}
    {request : Option (List Creation)} {e : Edge} (used : e ∈ edges)
    (missing : index e = none) : ¬ ready index edges request := by
  rintro ⟨_, _, h⟩
  obtain ⟨_,known,_⟩ := pointwise h h e used
  rw [missing] at known
  contradiction

-- The two checks can actually release every complete ordinary dependency
-- list, even after duplicate names. A definition that always stalls fails.
theorem usable {before : Edge → Option Creation} {edges : List Edge}
    {facts : List Creation} {lookup : Name → Option Creation}
    (alias : Creation → Name) (known : ∀ c ∈ facts, lookup (alias c) = some c)
    (observed : resolve before edges = some facts) :
    ready lookup (facts.map alias) (resolve before edges) := by
  refine ⟨facts, observed, ?_⟩
  clear observed
  induction facts with
  | nil => rfl
  | cons c cs ih =>
    obtain ⟨hc, hcs⟩ := List.forall_mem_cons.mp known
    simp [resolve, hc, ih hcs]

-- An inverse on the possible origins proves phase 858's precise requirement.
-- Neither a global naming scheme nor injectivity outside that set is needed.
theorem distinguishes (here : Creation) (possible : Creation → Prop)
    (alias : Creation → Name) (lookup : Name → Option Creation)
    (present : possible here) (ok : ∀ c, possible c → lookup (alias c) = some c) :
    Address.Separates here possible alias := by
  intro target hp same
  have h := ok target hp
  rw [same, ok here present] at h
  exact (Option.some.inj h).symm

-- Two worlds have an identical child locator, update and offset. A different
-- creation at its anchor is still a different dependency of the next edit.
def a := Creation.birth 1 10 0
def b := Creation.birth 2 11 0
def child := Creation.birth 3 12 0

theorem ancestry : Creation.binds child a ≠ Creation.binds child b := by decide

-- Negative controls on the connection between the two decisions.
def table (c : Creation) : Unit → Option Creation := fun _ => some c
def permits (observed opened : Creation) : Prop :=
  ready (table opened) [()] (resolve (table observed) [()])

theorem restore : permits a a ∧ ¬ permits b a ∧ ¬ permits a b := by
  simp [permits, ready, table, resolve, a, b]

-- If a restored sender translates against the later table instead of its
-- frozen basis, a dependent edit born against B can pass against A.
def via (declared settled occupant : Creation) : Prop :=
  permits declared settled ∧ permits occupant settled

theorem rebound : ∃ frozen declared settled occupant : Creation,
    via declared settled occupant ∧ ¬ via frozen settled occupant ∧ frozen ≠ occupant := by
  exact ⟨b, a, a, a, ⟨restore.1, restore.1⟩, fun h => restore.2.1 h.1, by decide⟩

-- Even two individually successful checks are insufficient if the same
-- shared name can denote B at release and A at receive.
theorem unstable : permits b b ∧ permits a a ∧ b ≠ a := by
  simp [permits, ready, table, resolve, a, b]

#print axioms pointwise
#print axioms transfer
#print axioms slots
#print axioms available
#print axioms absent
#print axioms usable
#print axioms distinguishes
#print axioms ancestry
#print axioms restore
#print axioms rebound
#print axioms unstable
end Transfer
