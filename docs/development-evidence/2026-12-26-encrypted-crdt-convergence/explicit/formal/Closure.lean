/- Admission after authenticated decoding, over a fixed set of delivered rows.
   A row name is a publisher and a zero-based position. Origin includes the
   occurrence, offset, exact original and its full ancestry. This proof works
   for any such type. It does not interpret Yjs, signatures or encryption. -/
namespace Closure

abbrev Row := Nat × Nat
abbrev Slot := Nat × Nat
abbrev Accepted := Row → Prop

structure History (Origin : Type) where
  delivered : Row → Prop
  wellFormed : Row → Prop
  owner : Nat → Option Nat
  makes : Row → Slot → Option Origin
  needs : Row → List (Slot × Origin)

variable {O : Type} {h : History O} {a b : Accepted} {r : Row}

def earlier (p r : Row) := p.1 = r.1 ∧ p.2 < r.2

def supplies (h : History O) (a : Accepted) (k : Slot) (v : O) :=
  ∃ p, a p ∧ h.makes p k = some v

-- For a replay at another position, supplying the exact same birth again
-- does not redefine it. A different occurrence at the same slot is a conflict.
structure Ready (h : History O) (a : Accepted) (r : Row) : Prop where
  seen : h.delivered r
  valid : h.wellFormed r
  prior : ∀ p, earlier p r → a p
  grant : ∀ k v, h.makes r k = some v → h.owner k.1 = some r.1
  bound : ∀ e ∈ h.needs r, supplies h a e.1 e.2
  free : ∀ k v w, h.makes r k = some v → supplies h a k w → v = w

-- No scheduler premise. A finite path records successful grants only.
-- Receives, attempts, duplicates and unrelated work can stutter in this projection.
inductive Run (h : History O) : Accepted → Prop
  | start : Run h (fun _ => False)
  | add {a : Accepted} {r : Row} (prev : Run h a) (ok : Ready h a r) :
      Run h (fun p => a p ∨ p = r)

def Unique (h : History O) (a : Accepted) :=
  ∀ k v w, supplies h a k v → supplies h a k w → v = w

theorem unique (path : Run h a) : Unique h a := by
  induction path with
  | start => rintro _ _ _ ⟨_, hn, _⟩; exact hn.elim
  | add _ ok ih =>
    rintro k v w ⟨p,hp,pv⟩ ⟨q,hq,qw⟩
    rcases hp with hp | rfl <;> rcases hq with hq | rfl
    · exact ih k v w ⟨p,hp,pv⟩ ⟨q,hq,qw⟩
    · exact (ok.free k w v qw ⟨p,hp,pv⟩).symm
    · exact ok.free k v w pv ⟨q,hq,qw⟩
    · exact Option.some.inj (pv.symm.trans qw)

theorem justified (path : Run h a) : ∀ p, a p → Ready h a p := by
  have u := unique path
  induction path with
  | start => intro p hp; exact hp.elim
  | @add a r prev ok ih =>
    specialize ih (unique prev)
    intro p hp
    have old : Ready h a p := by
      rcases hp with hp | rfl
      · exact ih p hp
      · exact ok
    refine ⟨old.seen, old.valid, fun q hq => .inl (old.prior q hq), old.grant, ?_, ?_⟩
    · intro e he
      obtain ⟨q,hq,m⟩ := old.bound e he
      exact ⟨q,.inl hq,m⟩
    · intro k v w hv hw
      exact u k v w ⟨p,hp,hv⟩ hw

-- At any prefix, including after arbitrary later admissions, every edge
-- names exactly its creation. Requires neither settlement nor delivery fairness.
theorem noSubstitution (path : Run h a) (admitted : a r) :
    ∀ e ∈ h.needs r, ∀ actual, supplies h a e.1 actual → actual = e.2 := by
  intro e he actual found
  exact unique path e.1 actual e.2 found ((justified path r admitted).bound e he)

def Closed (h : History O) (a : Accepted) := ∀ p, Ready h a p → a p

-- The absence test in Ready.free is not monotone for arbitrary sets. Show
-- that any *new* occupier in the right path had to be an earlier position,
-- already checked in the left path. No assumption of equal decisions.
theorem included (left : Run h a) (right : Run h b) (done : Closed h b) :
    ∀ p, a p → b p := by
  induction left with
  | start => intro p hp; exact hp.elim
  | @add a r _ ok ih =>
    rintro p (hp | rfl)
    · exact ih p hp
    by_cases already : b p
    · exact already
    apply done
    refine ⟨ok.seen, ok.valid, fun q hq => ih q (ok.prior q hq), ok.grant, ?_, ?_⟩
    · intro e he
      obtain ⟨q,hq,m⟩ := ok.bound e he
      exact ⟨q,ih q hq,m⟩
    · rintro k v w hv ⟨q,hq,hw⟩
      have other := justified right q hq
      have actor := Option.some.inj ((other.grant k w hw).symm.trans (ok.grant k v hv))
      rcases Nat.lt_trichotomy q.2 p.2 with lt | eq | gt
      · exact ok.free k v w hv ⟨q,ok.prior q ⟨actor,lt⟩,hw⟩
      · exact (already ((Prod.ext actor eq : q = p) ▸ hq)).elim
      · exact (already (other.prior p ⟨actor.symm,gt⟩)).elim

theorem agree (left : Run h a) (right : Run h b) (l : Closed h a) (r : Closed h b) :
    a = b := by
  funext p
  exact propext ⟨included left right r p, included right left l p⟩

#print axioms unique
#print axioms justified
#print axioms noSubstitution
#print axioms included
#print axioms agree
end Closure
