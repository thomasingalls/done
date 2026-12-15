import Attribution

open Attribution
namespace Projection
abbrev R := Result_IndT

/-- Abstract observations of a single publisher pair, independent of queues and threads. -/
structure Account where
  own : Nat
  peer : Nat
  decided : R
  reported : R

inductive Event
  | internal
  | acknowledge
  | decidePeer (r : R)
  | publishStatus

def allows (v : Account) (e : Event) (w : Account) : Prop :=
  match e with
  | .internal => w = v
  | .acknowledge => w = { v with own := v.own + 1 }
  | .decidePeer r =>
    v.decided = .waiting ∧ r ≠ .waiting ∧
    w = { v with decided := r, peer := if r = .progress then v.peer + 1 else v.peer }
  | .publishStatus =>
    v.decided ≠ .waiting ∧ v.reported = .waiting ∧ w = { v with reported := v.decided }

abbrev S (s a : Bool) := State (FieldAbstractType s a R)
variable {s a : Bool}

def view (x : S s a) : Account := ⟨x.own, x.peer, x.outcome, x.report⟩
def visible : Label s a R → Event
  | .beginPeer => .internal
  | .ownReceipt => .acknowledge
  | .settlePeer r => .decidePeer r
  | .classify => .publishStatus

-- A sample is private to the attempt. It may lag an independent self commit.
def basis (x : S s a) : Prop :=
  (x.reading = true →
    x.report = Result_IndT.waiting ∧
    (s = true → x.own = x.startOwn) ∧
    x.peer = (if x.outcome = Result_IndT.progress then (x.startPeer : Nat) + 1 else x.startPeer)) ∧
  (x.reading = false → x.report = Result_IndT.waiting → x.outcome = Result_IndT.waiting)

variable (th : Theory s a R) (x y : S s a)

theorem initial (h : (relationalTransitionSystem s a R).init th x) :
    basis x ∧ view x = ⟨4,6,.waiting,.waiting⟩ := by
  change (⟨4, 6, 0, 0, false, Result_IndT.waiting, Result_IndT.waiting⟩ : S s a) = x at h
  subst x
  simp [basis, view]

set_option maxHeartbeats 1500000 in
theorem forward (policy : s = true ∨ a = false) (hx : basis x)
    (l : Label s a R) (h : NextTr _ _ s a R (FieldAbstractType s a R) th x l y) :
    basis y ∧ allows (view x) (visible l) (view y) := by
  unfold basis at hx
  cases l with
  | beginPeer =>
    change x.reading = false ∧ x.report = Result_IndT.waiting ∧
      {x with startOwn := x.own, startPeer := x.peer, reading := true} = y at h
    obtain ⟨h0,h1,rfl⟩ := h
    simp [basis, view, allows, visible, h1, hx.2 h0 h1]
  | ownReceipt =>
    change x.own = (4:Nat) ∧ (s = false ∨ x.reading = false) ∧
      {x with own := (x.own : Nat) + 1} = y at h
    obtain ⟨_,h0,rfl⟩ := h
    simp [basis, view, allows, visible]
    grind
  | settlePeer r =>
    change x.reading = true ∧ x.outcome = Result_IndT.waiting ∧ r ≠ Result_IndT.waiting ∧
      (if r = Result_IndT.progress then {x with peer := (x.peer : Nat) + 1, outcome := r} = y
       else {x with outcome := r} = y) at h
    obtain ⟨h0,h1,h2,h3⟩ := h
    obtain ⟨hr,hs,hp⟩ := hx.1 h0
    simp [h1] at hp
    split at h3 <;> rename_i eq <;> subst y <;>
      simp [basis, view, allows, visible, hr, hp, h0, h1, h2, eq] <;> exact hs
  | classify =>
    change x.reading = true ∧ x.outcome ≠ Result_IndT.waiting ∧
      (if x.outcome = Result_IndT.blocked then {x with reading := false, report := Result_IndT.blocked} = y
       else if (a = true ∧ (x.own : Nat) + x.peer > (x.startOwn : Nat) + x.startPeer) ∨
               (a = false ∧ (x.peer : Nat) > x.startPeer) then
         {x with reading := false, report := Result_IndT.progress} = y
       else if x.outcome = Result_IndT.progress then {x with reading := false, report := Result_IndT.unknown} = y
       else {x with reading := false, report := x.outcome} = y) at h
    obtain ⟨h0,h1,h2⟩ := h
    obtain ⟨hr,hs,hp⟩ := hx.1 h0
    have correct : ((a = true ∧ (x.own : Nat) + x.peer > (x.startOwn : Nat) + x.startPeer) ∨
                    (a = false ∧ (x.peer : Nat) > x.startPeer)) ↔ x.outcome = Result_IndT.progress := by
      grind
    simp only [correct] at h2
    split at h2
    · rename_i eq
      subst y
      simp [basis, allows, view, visible, hr, eq]
    · split at h2
      · rename_i eq
        subst y
        simp [basis, allows, view, visible, hr, eq]
      · subst y
        simp [basis, allows, view, visible, hr, h1]

theorem fromRelation (policy : s = true ∨ a = false) (hx : basis x)
    (l : Label s a R) (h : (relationalTransitionSystem s a R).tr th x l y) :
    basis y ∧ allows (view x) (visible l) (view y) := by
  apply forward th x y policy hx l
  -- The official relation chooses classical equality, the generated action
  -- predicates use the derived instance. They coincide by subsingleton.
  have decEq : (fun u v : R => Classical.propDecidable (u = v)) =
      (inferInstance : DecidableEq R) := Subsingleton.elim _ _
  change @NextTr _ _ s a R (inferInstance : DecidableEq R) _ _ (FieldAbstractType s a R)
    _ _ _ _ th x l y
  rw [← decEq]
  cases l <;>
    simpa only [relationalTransitionSystem, Next, NextAct, NextTr, beginPeer.ext.derived_eq,
      ownReceipt.ext.derived_eq, settlePeer.ext.derived_eq, classify.ext.derived_eq] using h

-- A witness in the removed-policy arm, including the path to its pre-state.
theorem wrongCredit (rd : Theory false true R) :
    ∃ i b u c f : S false true,
      (relationalTransitionSystem false true R).init rd i ∧
      NextTr _ _ false true R _ rd i .beginPeer b ∧
      NextTr _ _ false true R _ rd b .ownReceipt u ∧
      NextTr _ _ false true R _ rd u (.settlePeer .unknown) c ∧
      NextTr _ _ false true R _ rd c .classify f ∧
      ¬ allows (view c) .publishStatus (view f) := by
  let i : S false true := ⟨4,6,0,0,false,Result_IndT.waiting,Result_IndT.waiting⟩
  let b := {i with startOwn := (4 : Nat),startPeer := (6 : Nat),reading := true}
  let u := {b with own := (5 : Nat)}
  let c := {u with outcome := Result_IndT.unknown}
  let f := {c with reading := false, report := Result_IndT.progress}
  refine ⟨i,b,u,c,f,rfl,⟨rfl,rfl,rfl⟩,⟨rfl,.inl rfl,rfl⟩,⟨rfl,rfl,?_,?_⟩,⟨rfl,?_,?_⟩,?_⟩
  all_goals first | decide | simp [allows,view,c,u,b,i,f]

#print axioms wrongCredit
#print axioms fromRelation
#print axioms initial
#print axioms forward
end Projection
