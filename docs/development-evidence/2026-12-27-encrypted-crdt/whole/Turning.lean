import Settling
/-! **What has nothing to do with it does not turn the answer.** Two people each give a job away "if nobody has it", and one of the two stands. That it is this one follows from the two, from what stops them or carries them,
    and so on back, and from nothing else (`settle_part`). So nobody makes the job change hands by typing a letter somewhere, or by any other act that leads to neither of them. Without this a library could choose anew
    whenever anything comes in, and keep `APP_6`. -/
namespace Ecrdt.One
theorem imp_or_not {p q : Prop} : (¬ p ∨ q) ↔ (p → q) := ⟨fun h p => h.elim (absurd p) id, fun h => Classical.or_iff_not_imp_left.mpr fun n => h (Classical.not_not.mp n)⟩
section
variable {A : Type} [BEq A] [LawfulBEq A] {name : A → Nat}
  {Stops Needs : A → A → Prop} {S : A → Prop} (into : ∀ {e n}, Needs e n → S n) {leads needs stops : A → A → Bool}
  (hl : ∀ {x y}, S x → S y → (leads x y = true ↔ Leads Stops Needs S x y)) (hn : ∀ {x y}, S x → S y → (needs x y = true ↔ Relation.TransGen Needs x y)) (hs : ∀ {x y}, S x → S y → (stops x y = true ↔ Stops x y))
  {Stops' Needs' : A → A → Prop} {S' : A → Prop} (into' : ∀ {e n}, Needs' e n → S' n) {leads' needs' stops' : A → A → Bool}
  (hl' : ∀ {x y}, S' x → S' y → (leads' x y = true ↔ Leads Stops' Needs' S' x y)) (hn' : ∀ {x y}, S' x → S' y → (needs' x y = true ↔ Relation.TransGen Needs' x y))
  (hs' : ∀ {x y}, S' x → S' y → (stops' x y = true ↔ Stops' x y))
  {P : A → Prop} (closed : ∀ {x y}, S x → P y → Stops x y ∨ Needs y x → P x)
include closed in
omit [BEq A] [LawfulBEq A] in
/-- Whatever leads to one of these is one of them. -/
theorem leads_in {x y : A} (t : Leads Stops Needs S x y) (py : P y) : P x := by
  have : ∀ {x y}, Leads Stops Needs S x y → P y → P x := fun {x y} t => by
    induction t with
    | single h => exact fun p => closed h.1 p h.2
    | tail _ h ih => exact fun p => ih (closed h.1 p h.2)
  exact this t py
include closed into in
omit [BEq A] [LawfulBEq A] in
theorem needs_in {x y : A} (t : Relation.TransGen Needs x y) (px : P x) : P y := by
  induction t with
  | single h => exact closed (into h) px (.inr h)
  | tail _ h ih => exact closed (into h) ih (.inr h)
variable (sameS : ∀ {x y}, P x → P y → (Stops x y ↔ Stops' x y)) (sameN : ∀ {x y}, P x → P y → (Relation.TransGen Needs x y ↔ Relation.TransGen Needs' x y))
  (sameL : ∀ {x y}, P x → P y → (Leads Stops Needs S x y ↔ Leads Stops' Needs' S' x y))
include into hl hn hs into' hl' hn' hs' closed sameS sameN sameL in
/-- `P` holds of some, and of all that leads to them. Then it makes no difference to these who else there is. -/
theorem settle_part : ∀ k k' (l l' st st' : List A), l.length ≤ k → l'.length ≤ k' → (∀ e ∈ l, S e) → (∀ e ∈ l', S' e) → (∀ x, x ∈ l' ↔ x ∈ l ∧ P x) → (∀ x, P x → (x ∈ st ↔ x ∈ st')) →
    ∀ x, P x → (x ∈ settle name leads needs stops k l st ↔ x ∈ settle name leads' needs' stops' k' l' st') := by
  intro k; induction k with
  | zero =>
    intro k' l l' st st' len _ _ _ e e' x px
    have : l = [] := by cases l with | nil => rfl | cons => simp at len
    subst this; have : l' = [] := List.eq_nil_iff_forall_not_mem.mpr fun x m => by simpa using ((e x).mp m).1
    rw [this, settle_none, settle_none]; exact e' x px
  | succ k ih =>
    intro k' l l' st st' len len' sub sub' e e' x px
    by_cases ne : l = []
    · subst ne; have : l' = [] := List.eq_nil_iff_forall_not_mem.mpr fun x m => by simpa using ((e x).mp m).1
      rw [this, settle_none, settle_none]; exact e' x px
    have ro := round_is (name := name) hl hn hs sub into
    -- Whatever these need, or whatever stops it, is among them.
    have down : ∀ {x y}, P x → (x = y ∨ Relation.TransGen Needs x y) → P y := fun px h => h.elim (fun q => q ▸ px) fun t => needs_in (Stops := Stops) (Needs := Needs) (S := S) (P := P) into closed t px
    rw [show settle name leads needs stops (k + 1) l st = settle name leads needs stops k (l.filter fun x =>
        !(l.filter fun m => l.all fun y => !(m == y || needs m y) || !l.any (stops · y)).contains x &&
        !(if (l.filter fun m => l.all fun y => !(m == y || needs m y) || !l.any (stops · y)).isEmpty then
            (l.filter fun m => l.all fun y => (!leads y m || leads m y) && (!needs m y || needs y m)).filter (name · == low name (l.filter fun m => l.all fun y => (!leads y m || leads m y) && (!needs m y || needs y m)))
          else l.filter fun y => (l.filter fun m => l.all fun y => !(m == y || needs m y) || !l.any (stops · y)).any (stops · y)).any fun y => x == y || needs x y)
        (st ++ l.filter fun m => l.all fun y => !(m == y || needs m y) || !l.any (stops · y)) from rfl]
    dsimp only at ro
    have first_is : ∀ m, m ∈ (l.filter fun m => l.all fun y => (!leads y m || leads m y) && (!needs m y || needs y m)) ↔
        m ∈ l ∧ ∀ y ∈ l, (Leads Stops Needs S y m → Leads Stops Needs S m y) ∧ (Relation.TransGen Needs m y → Relation.TransGen Needs y m) := fun m => by
      rw [List.mem_filter, List.all_eq_true]
      refine and_congr_right fun im => forall_congr' fun y => forall_congr' fun iy => ?_
      rw [Bool.and_eq_true, Bool.or_eq_true, Bool.or_eq_true, Bool.not_eq_true', Bool.not_eq_true', ← Bool.not_eq_true, ← Bool.not_eq_true, hl (sub y iy) (sub m im), hl (sub m im) (sub y iy), hn (sub m im) (sub y iy), hn (sub y iy) (sub m im)]
      exact and_congr imp_or_not imp_or_not
    generalize (l.filter fun m => l.all fun y => (!leads y m || leads m y) && (!needs m y || needs y m)) = first at first_is ro ⊢
    generalize (l.filter fun m => l.all fun y => !(m == y || needs m y) || !l.any (stops · y)) = free at ro ⊢
    generalize hq : (if free.isEmpty then first.filter (name · == low name first) else l.filter fun y => free.any (stops · y)) = falls at ro ⊢
    generalize (l.filter fun x => !free.contains x && !falls.any fun y => x == y || needs x y) = rest at ro ⊢
    have short := ro.shorter ne len
    have subr : ∀ y ∈ rest, S y := fun y m => sub y ((ro.stays y).mp m).1
    -- If none of these stands now, and none falls, nothing happened to them.
    have wait : (∀ y, P y → y ∉ free) → (∀ y, P y → y ∉ falls) → (x ∈ settle name leads needs stops k rest (st ++ free) ↔ x ∈ settle name leads' needs' stops' k' l' st') := fun n1 n2 => by
      refine ih k' rest l' (st ++ free) st' short len' subr sub' (fun y => ?_) (fun y py => ?_) x px
      · rw [ro.stays, e y]
        exact ⟨fun ⟨i, p⟩ => ⟨⟨i, n1 y p, fun z iz h => n2 z (down p h) iz⟩, p⟩, fun ⟨h, p⟩ => ⟨h.1, p⟩⟩
      · rw [List.mem_append]; exact (or_iff_left (n1 y py)).trans (e' y py)
    by_cases ne' : l' = []
    · exact wait (fun y py m => by have := (e y).mpr ⟨((ro.now y).mp m).1, py⟩; rw [ne'] at this; cases this) fun y py m => by have := (e y).mpr ⟨ro.open_ y m, py⟩; rw [ne'] at this; cases this
    cases k' with
    | zero => exact absurd (by cases l' with | nil => rfl | cons => simp at len') ne'
    | succ k' =>
    have ro' := round_is (name := name) hl' hn' hs' sub' into'
    rw [show settle name leads' needs' stops' (k' + 1) l' st' = settle name leads' needs' stops' k' (l'.filter fun x =>
        !(l'.filter fun m => l'.all fun y => !(m == y || needs' m y) || !l'.any (stops' · y)).contains x &&
        !(if (l'.filter fun m => l'.all fun y => !(m == y || needs' m y) || !l'.any (stops' · y)).isEmpty then
            (l'.filter fun m => l'.all fun y => (!leads' y m || leads' m y) && (!needs' m y || needs' y m)).filter (name · == low name (l'.filter fun m => l'.all fun y => (!leads' y m || leads' m y) && (!needs' m y || needs' y m)))
          else l'.filter fun y => (l'.filter fun m => l'.all fun y => !(m == y || needs' m y) || !l'.any (stops' · y)).any (stops' · y)).any fun y => x == y || needs' x y)
        (st' ++ l'.filter fun m => l'.all fun y => !(m == y || needs' m y) || !l'.any (stops' · y)) from rfl] at wait ⊢
    dsimp only at ro'
    have first_is' : ∀ m, m ∈ (l'.filter fun m => l'.all fun y => (!leads' y m || leads' m y) && (!needs' m y || needs' y m)) ↔
        m ∈ l' ∧ ∀ y ∈ l', (Leads Stops' Needs' S' y m → Leads Stops' Needs' S' m y) ∧ (Relation.TransGen Needs' m y → Relation.TransGen Needs' y m) := fun m => by
      rw [List.mem_filter, List.all_eq_true]
      refine and_congr_right fun im => forall_congr' fun y => forall_congr' fun iy => ?_
      rw [Bool.and_eq_true, Bool.or_eq_true, Bool.or_eq_true, Bool.not_eq_true', Bool.not_eq_true', ← Bool.not_eq_true, ← Bool.not_eq_true, hl' (sub' y iy) (sub' m im), hl' (sub' m im) (sub' y iy),
        hn' (sub' m im) (sub' y iy), hn' (sub' y iy) (sub' m im)]
      exact and_congr imp_or_not imp_or_not
    generalize (l'.filter fun m => l'.all fun y => (!leads' y m || leads' m y) && (!needs' m y || needs' y m)) = first' at first_is' ro' wait ⊢
    generalize (l'.filter fun m => l'.all fun y => !(m == y || needs' m y) || !l'.any (stops' · y)) = free' at ro' wait ⊢
    generalize hq' : (if free'.isEmpty then first'.filter (name · == low name first') else l'.filter fun y => free'.any (stops' · y)) = falls' at ro' wait ⊢
    generalize (l'.filter fun x => !free'.contains x && !falls'.any fun y => x == y || needs' x y) = rest' at ro' wait ⊢
    have pl' : ∀ {y}, y ∈ l' → P y := fun {y} m => ((e y).mp m).2
    -- The same ones stand now.
    have E : ∀ y, P y → (y ∈ free ↔ y ∈ free') := fun y py => by
      rw [ro.now, ro'.now, e y]
      constructor
      · rintro ⟨i, h⟩; exact ⟨⟨i, py⟩, fun v iv hv z iz st => h v ((e v).mp iv).1 (hv.imp id (sameN py (pl' iv)).mpr) z ((e z).mp iz).1 ((sameS (pl' iz) (pl' iv)).mpr st)⟩
      · rintro ⟨⟨i, _⟩, h⟩
        refine ⟨i, fun v iv hv z iz st => ?_⟩
        have pv := down py hv; have pz := closed (sub z iz) pv (.inl st)
        exact h v ((e v).mpr ⟨iv, pv⟩) (hv.imp id (sameN py pv).mp) z ((e z).mpr ⟨iz, pz⟩) ((sameS pz pv).mp st)
    have go : (∀ y, P y → (y ∈ falls ↔ y ∈ falls')) → (x ∈ settle name leads needs stops k rest (st ++ free) ↔ x ∈ settle name leads' needs' stops' k' rest' (st' ++ free')) := fun G => by
      refine ih k' rest rest' _ _ short (ro'.shorter ne' len') subr (fun y m => sub' y ((ro'.stays y).mp m).1) (fun y => ?_) (fun y py => ?_) x px
      · rw [ro.stays, ro'.stays, e y]
        constructor
        · rintro ⟨⟨i, p⟩, nf, h⟩
          exact ⟨⟨i, fun m => nf ((E y p).mp m), fun z iz hz => have pz := down p hz; h z ((G z pz).mp iz) (hz.imp id (sameN p pz).mp)⟩, p⟩
        · rintro ⟨⟨i, nf, h⟩, p⟩
          exact ⟨⟨i, p⟩, fun m => nf ((E y p).mpr m), fun z iz hz => have pz := pl' (ro'.open_ z iz); h z ((G z pz).mpr iz) (hz.imp id (sameN p pz).mpr)⟩
      · rw [List.mem_append, List.mem_append, e' y py, E y py]
    by_cases f' : free' = []
    · have none_ : ∀ y, P y → y ∉ free := fun y py m => by have := (E y py).mp m; rw [f'] at this; cases this
      by_cases f : free = []
      · -- Nobody stands at once, here or there. Then the least name decides, and it may be somebody else's.
        have fl : ∀ y, y ∈ falls ↔ y ∈ first ∧ name y = low name first := fun y => by rw [← hq, ite_eq_left (by rw [f]; rfl), List.mem_filter, beq_iff_eq]
        have fl' : ∀ y, y ∈ falls' ↔ y ∈ first' ∧ name y = low name first' := fun y => by rw [← hq', ite_eq_left (by rw [f']; rfl), List.mem_filter, beq_iff_eq]
        have F : ∀ y, P y → (y ∈ first ↔ y ∈ first') := fun y py => by
          rw [first_is, first_is', e y]
          constructor
          · rintro ⟨i, h⟩; exact ⟨⟨i, py⟩, fun z iz => have pz := pl' iz; have h := h z ((e z).mp iz).1
              ⟨fun t => (sameL py pz).mp (h.1 ((sameL pz py).mpr t)), fun t => (sameN pz py).mp (h.2 ((sameN py pz).mpr t))⟩⟩
          · rintro ⟨⟨i, _⟩, h⟩
            refine ⟨i, fun z iz => ⟨fun t => ?_, fun t => ?_⟩⟩
            · have pz := leads_in (Stops := Stops) (Needs := Needs) (S := S) (P := P) closed t py; exact (sameL py pz).mpr ((h z ((e z).mpr ⟨iz, pz⟩)).1 ((sameL pz py).mp t))
            · have pz := needs_in (Stops := Stops) (Needs := Needs) (S := S) (P := P) into closed t py; exact (sameN pz py).mpr ((h z ((e z).mpr ⟨iz, pz⟩)).2 ((sameN py pz).mp t))
        by_cases some_ : ∃ y ∈ falls, P y
        · obtain ⟨m, im, pm⟩ := some_
          have ⟨fm, em⟩ := (fl m).mp im
          have fm' := (F m pm).mp fm
          have lows : low name first' = low name first := by
            have ⟨v, iv, ev⟩ := low_is name first' (List.ne_nil_of_mem fm')
            have pv := pl' ((first_is' v).mp iv).1
            have a := low_le name first v ((F v pv).mpr iv); have b := low_le name first' m fm'; omega
          exact go fun y py => by rw [fl, fl', F y py, lows]
        · exact wait none_ fun y py m => some_ ⟨y, m, py⟩
      · -- Others stand at once, and stop none of these.
        exact wait none_ fun y py m => by
          obtain ⟨iy, z, iz, st⟩ := (ro.one f y).mp m
          have := (E z (closed (sub z ((ro.now z).mp iz).1) py (.inl st))).mp iz
          rw [f'] at this; cases this
    · have f : free ≠ [] := fun f => f' (List.eq_nil_iff_forall_not_mem.mpr fun y m => by have := (E y (pl' ((ro'.now y).mp m).1)).mpr m; rw [f] at this; cases this)
      refine go fun y py => ?_
      rw [ro.one f, ro'.one f', e y]
      constructor
      · rintro ⟨i, m, im, st⟩; have pm := closed (sub m ((ro.now m).mp im).1) py (.inl st); exact ⟨⟨i, py⟩, m, (E m pm).mp im, (sameS pm py).mp st⟩
      · rintro ⟨⟨i, _⟩, m, im, st⟩; have pm := pl' ((ro'.now m).mp im).1; exact ⟨i, m, (E m pm).mpr im, (sameS pm py).mpr st⟩
end

/-! ## For records -/

theorem knew_on {S : Stage} {x y z : Record} (k : Knew S x y) (is : S.there y) (l : Knew S y z) : Knew S x z := by
  induction k with
  | sees x y n => exact .through x y z is n l
  | through x v y iv n _ ih => exact .through x v z iv n (ih is l)
/-- These are asked for the answer about `r`: itself, and whatever leads to it here or there. -/
def BearsOn (S T : Stage) (r e : Record) : Prop := e = r ∨ Leads (Stops S) (Rests S) (Fit S) e r ∨ Leads (Stops T) (Rests T) (Fit T) e r
theorem lead_same {S T : Stage} {Q : Record → Prop} (fit : ∀ e, Q e → Fit S e → Fit T e) (st : ∀ x y, Q x → Q y → Stops S x y → Stops T x y) (re : ∀ x y, Q x → Q y → Rests S x y → Rests T x y)
    (closed : ∀ {x y}, Fit S x → Q y → Stops S x y ∨ Rests S y x → Q x) {x y : Record} (t : Leads (Stops S) (Rests S) (Fit S) x y) : Q y → Leads (Stops T) (Rests T) (Fit T) x y := by
  have one : ∀ {x y}, Fit S x ∧ (Stops S x y ∨ Rests S y x) → Q y → Q x ∧ Fit T x ∧ (Stops T x y ∨ Rests T y x) := fun {x y} h qy =>
    have qx := closed h.1 qy h.2
    ⟨qx, fit x qx h.1, h.2.imp (st x y qx qy) (re y x qy qx)⟩
  induction t with
  | single h => exact fun qy => .single (one h qy).2
  | tail _ h ih => exact fun qy => have o := one h qy; .tail (ih o.1) o.2
/-- If two stages agree about all that is asked for the answer about `r`, they give the same answer. -/
theorem chosen_same {S T : Stage} {r : Record} (someS : ∃ l : List Record, ∀ x, x ∈ l ↔ Fit S x) (someT : ∃ l : List Record, ∀ x, x ∈ l ↔ Fit T x)
    (fit : ∀ e, BearsOn S T r e → (Fit T e ↔ Fit S e)) (st : ∀ x y, BearsOn S T r x → BearsOn S T r y → (Stops T x y ↔ Stops S x y)) (re : ∀ x y, BearsOn S T r x → BearsOn S T r y → (Rests T x y ↔ Rests S x y)) :
    Chosen T r ↔ Chosen S r := by
  classical
  -- Whatever leads to one of these is one of them.
  have toR : ∀ {U : Stage} {x y : Record}, Fit U x → Stops U x y ∨ Rests U y x → y = r ∨ Leads (Stops U) (Rests U) (Fit U) y r → Leads (Stops U) (Rests U) (Fit U) x r := fun fx h =>
    fun d => d.elim (fun e => e ▸ .single ⟨fx, h⟩) fun t => .trans (.single ⟨fx, h⟩) t
  have pathS : ∀ {e}, Leads (Stops T) (Rests T) (Fit T) e r → Leads (Stops S) (Rests S) (Fit S) e r := fun t =>
    lead_same (Q := fun e => e = r ∨ Leads (Stops T) (Rests T) (Fit T) e r) (fun e q => (fit e (q.imp id .inr)).mp) (fun x y p q => (st x y (p.imp id .inr) (q.imp id .inr)).mp)
      (fun x y p q => (re x y (p.imp id .inr) (q.imp id .inr)).mp) (fun fx q h => .inr (toR fx h q)) t (.inl rfl)
  have pathT : ∀ {e}, Leads (Stops S) (Rests S) (Fit S) e r → Leads (Stops T) (Rests T) (Fit T) e r := fun t =>
    lead_same (Q := fun e => e = r ∨ Leads (Stops S) (Rests S) (Fit S) e r) (fun e q => (fit e (q.imp id .inl)).mpr) (fun x y p q => (st x y (p.imp id .inl) (q.imp id .inl)).mpr)
      (fun x y p q => (re x y (p.imp id .inl) (q.imp id .inl)).mpr) (fun fx q h => .inr (toR fx h q)) t (.inl rfl)
  have cS : ∀ {x y}, Fit S x → BearsOn S T r y → Stops S x y ∨ Rests S y x → BearsOn S T r x := fun fx q h => .inr (.inl (toR fx h (q.imp id fun d => d.elim id pathS)))
  have cT : ∀ {x y}, Fit T x → BearsOn S T r y → Stops T x y ∨ Rests T y x → BearsOn S T r x := fun fx q h => .inr (.inr (toR fx h (q.imp id fun d => d.elim pathT id)))
  have leadsS : ∀ {x y}, BearsOn S T r x → BearsOn S T r y → (Leads (Stops T) (Rests T) (Fit T) x y ↔ Leads (Stops S) (Rests S) (Fit S) x y) := fun {x y} _ py =>
    ⟨fun t => lead_same (fun e q => (fit e q).mp) (fun x y p q => (st x y p q).mp) (fun x y p q => (re x y p q).mp) cT t py,
     fun t => lead_same (fun e q => (fit e q).mpr) (fun x y p q => (st x y p q).mpr) (fun x y p q => (re x y p q).mpr) cS t py⟩
  have needsS : ∀ {x y}, BearsOn S T r x → BearsOn S T r y → (Relation.TransGen (Rests T) x y ↔ Relation.TransGen (Rests S) x y) := fun {x y} px _ => by
    have go : ∀ {U V : Stage}, (∀ x y, BearsOn S T r x → Rests U x y → BearsOn S T r y ∧ Rests V x y) → ∀ {y}, Relation.TransGen (Rests U) x y → BearsOn S T r y ∧ Relation.TransGen (Rests V) x y := by
      intro U V f y t
      induction t with
      | single h => have := f _ _ px h; exact ⟨this.1, .single this.2⟩
      | tail _ h ih => have := f _ _ ih.1 h; exact ⟨this.1, .tail ih.2 this.2⟩
    exact ⟨fun t => (go (fun x y px h => have py := cT h.2.1 px (.inr h); ⟨py, (re x y px py).mp h⟩) t).2, fun t => (go (fun x y px h => have py := cS h.2.1 px (.inr h); ⟨py, (re x y px py).mpr h⟩) t).2⟩
  obtain ⟨lS, isS⟩ := someS; obtain ⟨lT, isT⟩ := someT
  have hl : ∀ (U : Stage) {x y}, Fit U x → Fit U y → (decide (Leads (Stops U) (Rests U) (Fit U) x y) = true ↔ Leads (Stops U) (Rests U) (Fit U) x y) := fun _ _ _ _ _ => decide_eq_true_iff
  have hn : ∀ (U : Stage) {x y}, Fit U x → Fit U y → (decide (Relation.TransGen (Rests U) x y) = true ↔ Relation.TransGen (Rests U) x y) := fun _ _ _ _ _ => decide_eq_true_iff
  have hs : ∀ (U : Stage) {x y}, Fit U x → Fit U y → (decide (Stops U x y) = true ↔ Stops U x y) := fun _ _ _ _ _ => decide_eq_true_iff
  let part := lS.filter fun x => decide (BearsOn S T r x)
  have mem : ∀ x, x ∈ part ↔ Fit S x ∧ BearsOn S T r x := fun x => by simp only [part, List.mem_filter, decide_eq_true_eq, isS]
  have one := settle_part (name := Record.name) (S := Fit T) (S' := Fit S) (P := BearsOn S T r) (fair T).into (hl T) (hn T) (hs T) (fair S).into (hl S) (hn S) (hs S) cT (fun {x y} px py => st x y px py) needsS leadsS
    lT.length part.length lT part [] [] (Nat.le_refl _) (Nat.le_refl _) (fun e m => (isT e).mp m) (fun e m => ((mem e).mp m).1)
    (fun x => (mem x).trans ⟨fun ⟨f, q⟩ => ⟨(isT x).mpr ((fit x q).mpr f), q⟩, fun ⟨m, q⟩ => ⟨(fit x q).mp ((isT x).mp m), q⟩⟩) (fun _ _ => .rfl) r (.inl rfl)
  have two := settle_part (name := Record.name) (S := Fit S) (S' := Fit S) (P := BearsOn S T r) (fair S).into (hl S) (hn S) (hs S) (fair S).into (hl S) (hn S) (hs S) cS (fun _ _ => .rfl) (fun _ _ => .rfl) (fun _ _ => .rfl)
    lS.length part.length lS part [] [] (Nat.le_refl _) (Nat.le_refl _) (fun e m => (isS e).mp m) (fun e m => ((mem e).mp m).1) (fun x => (mem x).trans (and_congr_left fun _ => (isS x).symm)) (fun _ _ => .rfl) r (.inl rfl)
  exact ((chosen_iff (hl T) (hn T) (hs T) isT r).symm.trans one).trans (two.symm.trans (chosen_iff (hl S) (hn S) (hs S) isS r))
end Ecrdt.One
