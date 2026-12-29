import Noise
/-! **Where it takes several to let a manager in, or to put one out** (`Signed.takes`). What one says stands, and changes nothing, until enough others who had heard of it say the same. Then it is done at once.

    So nobody can do anything alone, whatever they sign and whenever, and whatever friends they invent (`one_alone`), nobody throws out alone what somebody did (`one_keeps`), and nobody can take back alone what the others have done, even where nobody has confirmed anything
    (`late_nothing`). The price is that of two managers nobody gets around one who refuses (`refuses`), and that as many cheats as it takes can do everything (`they_let_in`, `they_put_out`). -/
namespace Ecrdt.Equal
variable {S : Type} {w : Signed S} {A B T V : S → Prop} {first L own : Who → Prop}

/-- One word by somebody who is not the owner is not enough where others are there and it takes more than one. -/
theorem not_enough {r : Roll S} {v : S} (two : 1 < w.takes) (no : ¬ r.owner (w.by_ v)) (other : ∃ p, r.has p ∧ p ≠ w.by_ v) (new : ∀ m, r.said m → w.knows v m → w.does m ≠ w.does v) : ¬ Enough w r v := by
  rintro (o | ⟨y, nd, yes, e⟩)
  · exact no o
  · have all : ∀ p ∈ y, p = w.by_ v := fun p m => (yes p m).resolve_right fun ⟨m, s, _, dm, k⟩ => new m s k dm
    rcases e with e | e
    · match y, nd, e with
      | [], _, e => simp at e; omega
      | [a], _, e => simp at e; omega
      | a :: b :: _, nd, _ => exact (List.nodup_cons.mp nd).1 (by rw [all a (.head _), ← all b (.tail _ (.head _))]; exact .head _)
    · obtain ⟨p, hp, ne⟩ := other; exact ne (all p (e p hp))
/-! ## One word waits -/

/-- **What one says waits for others, and changes nothing.** Nothing is open, and somebody who is not the owner, and not alone there, wants to let somebody in, or to put somebody else out, and nobody else
    is waiting for that. -/
theorem first_word (few : Few A) (ground : Grounded w A) (h : Shown w A first L own) (two : 1 < w.takes) {v : S} {q : Who} (aft : ∀ n, A n → w.after v n) (d : w.does v = .in_ q ∨ w.does v = .out q ∧ w.by_ v ≠ q)
    (no : ¬ own (w.by_ v)) (other : ∃ p, L p ∧ p ≠ w.by_ v) (new : ∀ m, A m → w.does m ≠ w.does v) : Shown w (Both A (· = v)) first L own := by
  obtain ⟨r, rest, rfl, rfl⟩ := h.rest few ground
  have one : ∀ l, w.does v ≠ .these l := fun l e => by rcases d with d | ⟨d, _⟩ <;> rw [e] at d <;> cases d
  have en : ¬ Enough w r v := by
    rintro (o | ⟨y, nd, yes, e⟩)
    · exact no o
    · have all : ∀ p ∈ y, p = w.by_ v := fun p m => (yes p m).resolve_right fun ⟨m, s, _, dm, _⟩ => new m (rest.said s) dm
      rcases e with e | e
      · match y, nd, e with
        | [], _, e => simp at e; omega
        | [a], _, e => simp at e; omega
        | a :: b :: _, nd, _ => exact (List.nodup_cons.mp nd).1 (by rw [all a (.head _), ← all b (.tail _ (.head _))]; exact .head _)
      · obtain ⟨p, hp, ne⟩ := other; exact ne (all p (e p hp))
  have nw : ¬ Works w (· = v) r.has r v := by
    unfold Works; rcases d with d | ⟨d, ne⟩ <;> rw [d]
    · exact fun h => en h.2
    · exact fun h => h.2.elim ne en
  have := (rest.step one aft).shown
  rwa [show r.step w v = r.says w v from then_not nw] at this

/-! ## As many as it takes say the same, and it is done at once -/

section
variable {vs : List S} {D : List Who} {q : Who} (few : Few A) (ground : Grounded w A) (h : Shown w A first L own) (row : Row w A vs) (nd : D.Nodup) (some : D ≠ []) (enough : w.takes ≤ D.length) (on : ∀ d ∈ D, L d)
  (by_ : ∀ v ∈ vs, w.by_ v ∈ D)
include few ground h row nd some enough on by_
/-- **Several who want the same get it, at once**, one after the other: this person is in. Nothing else happens. -/
theorem they_let_in (what : ∀ v ∈ vs, w.does v = .in_ q) (each : ∀ d ∈ D, ∃ v ∈ vs, w.by_ v = d) : Shown w (Both A (· ∈ vs)) first (fun p => L p ∨ p = q) own := by
  have res := agree (w := w) (first := first) (D := D) (In := (· = q)) (Out := fun _ => False) few row nd some (.inl enough) (fun e c d m => by rw [(h.2 e c).1]; exact on d m) by_ (fun v m => .inl ⟨q, rfl, what v m⟩)
    (fun p e d m => let ⟨v, mv, b⟩ := each d m; ⟨v, mv, b, e ▸ what v mv⟩) (fun _ => False.elim) (fun _ _ => id) (fun _ _ => id) fun _ _ _ _ => id
  refine ⟨exists_comes (few_both few (few_list vs)) (ground_row few ground row) _, fun e c => ?_⟩
  obtain ⟨e0, c0, k⟩ := res e c
  have ⟨a, b⟩ := h.2 e0 c0
  exact ⟨funext fun p => propext (by rw [(k p).1, a]; exact ⟨fun h => h.elim .inr fun h => .inl h.1, fun h => h.elim (fun h => .inr ⟨h, id⟩) .inl⟩), funext fun p => propext (by rw [(k p).2, b])⟩
/-- And so is a removal, of anybody but an owner. -/
theorem they_put_out (what : ∀ v ∈ vs, w.does v = .out q) (each : ∀ d ∈ D, ∃ v ∈ vs, w.by_ v = d) (nq : q ∉ D) (no : ¬ own q) : Shown w (Both A (· ∈ vs)) first (fun p => L p ∧ p ≠ q) own := by
  have res := agree (w := w) (first := first) (D := D) (In := fun _ => False) (Out := (· = q)) few row nd some (.inl enough) (fun e c d m => by rw [(h.2 e c).1]; exact on d m) by_ (fun v m => .inr ⟨q, rfl, what v m⟩)
    (fun _ => False.elim) (fun p e d m => let ⟨v, mv, b⟩ := each d m; ⟨v, mv, b, e ▸ what v mv⟩) (fun _ => False.elim) (fun d m e => nq (e ▸ m)) fun e c p o k => no (by rw [(h.2 e c).2, k] at o; exact o)
  refine ⟨exists_comes (few_both few (few_list vs)) (ground_row few ground row) _, fun e c => ?_⟩
  obtain ⟨e0, c0, k⟩ := res e c
  have ⟨a, b⟩ := h.2 e0 c0
  exact ⟨funext fun p => propext (by rw [(k p).1, a]; exact ⟨fun h => h.elim False.elim id, .inr⟩), funext fun p => propext (by rw [(k p).2, b])⟩
end
/-- **Two honest managers who want the same get it**: Alice says it, and Bob, who had heard that, says it too. -/
theorem two_let_in (few : Few A) (ground : Grounded w A) (h : Shown w A first L own) (two : w.takes ≤ 2) {x y : S} {q : Who} (ax : ∀ n, A n → w.after x n) (ay : ∀ n, A n → w.after y n) (yx : w.after y x)
    (lx : L (w.by_ x)) (ly : L (w.by_ y)) (ne : w.by_ x ≠ w.by_ y) (dx : w.does x = .in_ q) (dy : w.does y = .in_ q) : Shown w (Both A (· ∈ [x, y])) first (fun p => L p ∨ p = q) own :=
  they_let_in (D := [w.by_ x, w.by_ y]) few ground h ⟨by simpa using ⟨ax, ay⟩, by simpa using yx⟩ (by simpa using ne) (by simp) (by simpa using two) (by simpa using ⟨lx, ly⟩) (by simp) (by simpa using ⟨dx, dy⟩) (by simp)
theorem two_put_out (few : Few A) (ground : Grounded w A) (h : Shown w A first L own) (two : w.takes ≤ 2) {x y : S} {q : Who} (ax : ∀ n, A n → w.after x n) (ay : ∀ n, A n → w.after y n) (yx : w.after y x)
    (lx : L (w.by_ x)) (ly : L (w.by_ y)) (ne : w.by_ x ≠ w.by_ y) (dx : w.does x = .out q) (dy : w.does y = .out q) (nx : q ≠ w.by_ x) (ny : q ≠ w.by_ y) (no : ¬ own q) :
    Shown w (Both A (· ∈ [x, y])) first (fun p => L p ∧ p ≠ q) own :=
  they_put_out (D := [w.by_ x, w.by_ y]) few ground h ⟨by simpa using ⟨ax, ay⟩, by simpa using yx⟩ (by simpa using ne) (by simp) (by simpa using two) (by simpa using ⟨lx, ly⟩) (by simp) (by simpa using ⟨dx, dy⟩) (by simp)
    (by simpa using ⟨nx, ny⟩) no
/-- **Whoever wants to leaves alone**, however many it takes otherwise, as long as somebody stays. If it was the owner, it is nobody's from then on, and all are equal. -/
theorem leaves (few : Few A) (ground : Grounded w A) (h : Shown w A first L own) {v : S} (aft : ∀ n, A n → w.after v n) (on : L (w.by_ v)) (d : w.does v = .out (w.by_ v)) (left : ∃ o, o ≠ w.by_ v ∧ L o) :
    Shown w (Both A (· = v)) first (fun p => p ≠ w.by_ v ∧ L p) fun p => p ≠ w.by_ v ∧ own p := by
  obtain ⟨r, rest, rfl, rfl⟩ := h.rest few ground
  have wo : Works w (· = v) r.has r v := by unfold Works May; rw [d]; exact ⟨⟨(rest.full aft).1.mpr on, .inl on, left, fun _ => rfl⟩, .inl rfl⟩
  have := (rest.step (fun l e => by rw [d] at e; cases e) aft).shown
  rw [show r.step w v = (r.says w v).with_ w (· = v) r.has v from then_works wo] at this
  unfold Roll.with_ at this; rw [d] at this; exact this

/-- Whoever waits for others manages. Nothing is kept of what somebody wanted who has gone. -/
theorem waits_there {e : Roll S} (c : Comes w B (start w first) e) : ∀ m, e.said m → e.has (w.by_ m) := by
  have ends : ∀ {G : S → Prop} {r e : Roll S}, Tidy w r → (∀ m, r.said m → r.has (w.by_ m)) → Ends w r G e → ∀ m, e.said m → e.has (w.by_ m) := by
    intro G r e t h x
    have say : ∀ {n : S} {r : Roll S}, Tidy w r → (∀ m, r.said m → r.has (w.by_ m)) → ∀ m, (r.says w n).said m → r.has (w.by_ m) := fun t h m s => s.elim (fun s => by rw [s.1]; exact t _ s.2.1) fun s => h m s.1
    refine (ends_keeps (P := fun r => Tidy w r ∧ ∀ m, r.said m → r.has (w.by_ m)) (fun n _ r ⟨t, h⟩ x => ⟨works_tidy t x, fun m s => ?_⟩) (fun n _ r ⟨t, h⟩ => ⟨t, say t h⟩) ⟨t, h⟩ x).2
    unfold Roll.with_ at s ⊢; split at s
    · exact .inr (say t h m s.1)
    · exact ⟨s.2.1, say t h m s.1⟩
    · exact s.2.1
    · exact say t h m s.1
    · exact say t h m s
  obtain ⟨t, g, stop, x⟩ := c
  refine ends (goes_tidy (start_tidy first) g) ?_ x
  have : Tidy w t.roll ∧ ∀ m, t.roll.said m → t.roll.has (w.by_ m) := by
    clear x stop; induction g with
    | here => exact ⟨start_tidy first, fun _ => False.elim⟩
    | on u K _ k ih =>
      obtain ⟨e, x⟩ := k.can; exact ⟨fix_tidy ih.1 k.toFirst, fun m s => (k.toFirst.has x _).mpr (ends ih.1 ih.2 x m (s e x))⟩
  exact this.2
/-- **Whoever has changed their mind says so, and it is as if they had never said it.** Alice wants somebody in, or somebody out (`x`), and takes that back (`y`). Then Bob says it (`z`). He is alone with it, and
    nothing changes. -/
theorem taken_back (few : Few A) (ground : Grounded w A) (h : Shown w A first L own) (two : 1 < w.takes) {x y z : S} {q : Who} (ax : ∀ n, A n → w.after x n) (ay : ∀ n, Both A (· = x) n → w.after y n)
    (az : ∀ n, Both (Both A (· = x)) (· = y) n → w.after z n) (d : w.does x = .in_ q ∧ w.does y = .out q ∧ ¬ L q ∨ w.does x = .out q ∧ w.does y = .in_ q ∧ L q) (xy : w.by_ y = w.by_ x) (zx : w.by_ z ≠ w.by_ x)
    (dz : w.does z = w.does x) (nx : q ≠ w.by_ x) (nz : q ≠ w.by_ z) (lx : L (w.by_ x)) (lz : L (w.by_ z)) (ox : ¬ own (w.by_ x)) (oz : ¬ own (w.by_ z)) (new : ∀ m, A m → w.does m ≠ .in_ q ∧ w.does m ≠ .out q) :
    Shown w (Both (Both (Both A (· = x)) (· = y)) (· = z)) first L own := by
  obtain ⟨r, rest, rfl, rfl⟩ := h.rest few ground
  have dd : ∀ {n}, n = x ∨ n = y ∨ n = z → w.does n = .in_ q ∨ w.does n = .out q := by
    rintro n (rfl | rfl | rfl) <;> rcases d with ⟨a, b, _⟩ | ⟨a, b, _⟩ <;> simp [a, b, dz]
  have one : ∀ {n}, n = x ∨ n = y ∨ n = z → ∀ l, w.does n ≠ .these l := fun h l e => by rcases dd h with k | k <;> rw [k] at e <;> cases e
  have nw : ∀ {n : S} {r' : Roll S}, w.does n = .in_ q ∨ w.does n = .out q → w.by_ n ≠ q → ¬ Enough w r' n → ¬ Works w (· = n) r'.has r' n := fun {n r'} d ne en => by
    unfold Works; rcases d with d | d <;> rw [d]
    · exact fun h => en h.2
    · exact fun h => h.2.elim ne en
  have said : ∀ m, r.said m → w.does m ≠ .in_ q ∧ w.does m ≠ .out q := fun m s => new m (rest.said s)
  have w1 : r.step w x = r.says w x := by
    refine then_not (nw (dd (.inl rfl)) nx.symm (not_enough two ox ⟨_, lz, zx⟩ fun m s _ e => ?_))
    rcases d with ⟨a, _⟩ | ⟨a, _⟩ <;> rw [a] at e
    · exact (said m s).1 e
    · exact (said m s).2 e
  have w2 : (r.says w x).step w y = (r.says w x).says w y := by
    rcases d with ⟨a, b, nq⟩ | ⟨a, b, lq⟩
    · refine then_not ?_; unfold Works May; rw [b]; exact fun h => h.1.2.1.elim nq nq
    · refine then_not (nw (.inl b) (by rw [xy]; exact nx.symm) (not_enough two (by rw [xy]; exact ox) ⟨_, lz, by rw [xy]; exact zx⟩ fun m s _ e => ?_))
      rw [b] at e; rcases s with s | ⟨s, _⟩
      · rw [s.1, a] at e; cases e
      · exact (said m s).1 e
  have rx := rest.step (one (.inl rfl)) ax; rw [w1] at rx
  have ry := rx.step (one (.inr (.inl rfl))) ay; rw [w2] at ry
  have w3 : ((r.says w x).says w y).step w z = ((r.says w x).says w y).says w z := by
    refine then_not (nw (dd (.inr (.inr rfl))) nz.symm (not_enough two oz ⟨_, lx, zx.symm⟩ fun m s _ e => ?_))
    have ky : w.knows y x := (ay x (.inr rfl)).1
    have my : ((r.says w x)).may y := (rx.full ay).1.mpr (by rw [xy]; exact lx)
    rcases s with s | ⟨s | ⟨s, _⟩, no⟩
    · rw [s.1, dz] at e; rcases d with ⟨a, b, _⟩ | ⟨a, b, _⟩ <;> rw [b, a] at e <;> cases e
    · exact no (by rw [s.1]; exact ⟨my, xy.symm, ky, by rcases d with ⟨a, b, _⟩ | ⟨a, b, _⟩ <;> rw [a, b] <;> rfl⟩)
    · rw [dz] at e; rcases d with ⟨a, _⟩ | ⟨a, _⟩ <;> rw [a] at e
      · exact (said m s).1 e
      · exact (said m s).2 e
  have := (ry.step (one (.inr (.inr rfl))) az).shown; rwa [w3] at this
/-- **Whoever manages alone needs nobody**, however many it takes otherwise. So a document that one person began can be shared, and it goes on when all others have left. -/
theorem alone_there (few : Few A) (ground : Grounded w A) {a q : Who} (h : Shown w A first (· = a) own) {v : S} (aft : ∀ n, A n → w.after v n) (b : w.by_ v = a) (d : w.does v = .in_ q) :
    Shown w (Both A (· = v)) first (fun p => p = q ∨ p = a) own := by
  obtain ⟨r, rest, hl, rfl⟩ := h.rest few ground
  have full := rest.full aft
  have wo : Works w (· = v) r.has r v := by
    unfold Works May; rw [d]; exact ⟨⟨full.1.mpr (by rw [hl, b]), full.2 q⟩, .inr ⟨[a], by simp, fun p m => .inl ((List.mem_singleton.mp m).trans b.symm), .inr fun p h => by rw [hl] at h; simpa using h⟩⟩
  have := (rest.step (fun l e => by rw [d] at e; cases e) aft).shown
  rw [show r.step w v = _ from then_works wo] at this; unfold Roll.with_ at this; rw [d] at this
  rw [show (fun p => p = q ∨ p = a) = fun p => p = q ∨ r.has p from funext fun p => by rw [hl]]; exact this

/-! ## One alone can do nothing -/

section
/- `C` are the cheats, among them all friends whom they invent. -/
variable {C : Who → Prop}
/-- They were there in the beginning, or somebody honest let them in. -/
def Let (w : Signed S) (B : S → Prop) (first C : Who → Prop) (p : Who) : Prop := first p ∨ ∃ n, B n ∧ ¬ C (w.by_ n) ∧ w.lets n p
/-- What is so at every moment, whatever the cheats sign. -/
structure Safe (w : Signed S) (B : S → Prop) (first C : Who → Prop) (h : Who) (r : Roll S) : Prop where
  tidy : Tidy w r
  inn : ∀ p, r.has p → Let w B first C p
  out : ∀ p, first p → ¬ r.has p → ∃ n, B n ∧ (¬ C (w.by_ n) ∧ (w.does n = .out p ∨ ∃ l, w.does n = .these l ∧ p ∉ l) ∨ w.by_ n = p ∧ w.does n = .out p)
  there : r.has h
  own : ∀ o, r.owner o → ¬ C o
  said : ∀ m, r.said m → B m ∧ r.has (w.by_ m)
variable (less : ∀ l : List Who, l.Nodup → (∀ p ∈ l, C p ∧ Let w B first C p) → l.length < w.takes) (hands : ∀ n, B n → ¬ C (w.by_ n) → ∀ c, C c → w.does n ≠ .hand c)
  {h : Who} (hh : ¬ C h) (stays : ∀ n, B n → ¬ C (w.by_ n) → w.does n ≠ .out h ∧ ∀ l, w.does n = .these l → h ∈ l)
include less hh in
/-- Among as many as it takes somebody is honest. -/
theorem somebody_honest {L P : Who → Prop} (cheat : ∀ c, L c → Let w B first C c) (there : L h) (m : Many w.takes L P) (sub : ∀ p, P p → L p) : ∃ p, P p ∧ ¬ C p := by
  obtain ⟨y, nd, yes, e⟩ := m
  refine Classical.byContradiction fun no => ?_
  have all : ∀ p ∈ y, C p := fun p mp => Classical.byContradiction fun nc => no ⟨p, yes p mp, nc⟩
  rcases e with e | e
  · have := less y nd fun p mp => ⟨all p mp, cheat p (sub p (yes p mp))⟩; omega
  · exact hh (all h (e h there))
include less hands hh stays
theorem safe_step {asked : Who → Prop} {G : S → Prop} (gb : ∀ n, G n → B n) (ac : ∀ c, asked c → Let w B first C c) (ah : asked h) {r : Roll S} (i : Safe w B first C h r) {n : S} (bn : B n) :
    Safe w B first C h (r.then_ w G asked n) := by
  have says : ∀ {n}, B n → Safe w B first C h (r.says w n) := fun {n} bn =>
    ⟨i.tidy, i.inn, i.out, i.there, i.own, fun m s => s.elim (fun s => by rw [s.1]; exact ⟨bn, i.tidy n s.2.1⟩) fun s => i.said m s.1⟩
  -- somebody honest said the same
  have honest : May w asked r n → Enough w r n → ∃ m, B m ∧ ¬ C (w.by_ m) ∧ w.does m = w.does n := fun ma en => by
    by_cases c : C (w.by_ n)
    · rcases en with o | en
      · exact absurd c (i.own _ o)
      · obtain ⟨p, e | ⟨m, s, b, d, _⟩, nc⟩ := somebody_honest less hh i.inn i.there en fun p e => e.elim (fun e => e ▸ ma.on i.tidy) fun ⟨m, s, b, _⟩ => b ▸ (i.said m s).2
        · exact absurd (e ▸ c) nc
        · exact ⟨m, (i.said m s).1, b ▸ nc, d⟩
    · exact ⟨n, bn, c, rfl⟩
  unfold Roll.then_; split
  · rename_i wo
    have i' := says bn
    have td := works_tidy (w := w) i.tidy wo
    unfold Works at wo; unfold Roll.with_ at td ⊢
    split at wo <;> rename_i d <;> rw [d] at td <;> dsimp only at td ⊢
    · rename_i p
      obtain ⟨m, bm, nc, dm⟩ := honest wo.1 wo.2
      have l : w.lets m p := .inl (dm.trans d)
      exact ⟨td, fun q hq => hq.elim (fun e => .inr ⟨m, bm, nc, e ▸ l⟩) (i.inn q),
        fun q fq nq => i.out q fq fun hq => nq (.inr hq), .inr i.there, i.own, fun m s => ⟨(i'.said m s.1).1, .inr (i'.said m s.1).2⟩⟩
    · rename_i p
      have why : ∃ m, B m ∧ (¬ C (w.by_ m) ∧ (w.does m = .out p ∨ ∃ l, w.does m = .these l ∧ p ∉ l) ∨ w.by_ m = p ∧ w.does m = .out p) := by
        rcases wo.2 with e | en
        · exact ⟨n, bn, .inr ⟨e, d⟩⟩
        · obtain ⟨m, bm, nc, dm⟩ := honest wo.1 en; exact ⟨m, bm, .inl ⟨nc, .inl (dm.trans d)⟩⟩
      have ne : h ≠ p := by
        rintro rfl; obtain ⟨m, bm, ⟨nc, k⟩ | ⟨b, k⟩⟩ := why
        · exact k.elim (stays m bm nc).1 fun ⟨l, dl, nl⟩ => nl ((stays m bm nc).2 l dl)
        · exact (stays m bm (b ▸ hh)).1 k
      refine ⟨td, fun q hq => i.inn q hq.2, fun q fq nq => ?_, ⟨ne, i.there⟩, fun o ho => i.own o ho.2, fun m s => ⟨(i'.said m s.1).1, s.2.1, (i'.said m s.1).2⟩⟩
      by_cases e : q = p
      · exact e ▸ why
      · exact i.out q fq fun hq => nq ⟨e, hq⟩
    · rename_i l
      obtain ⟨p, ⟨ap, u, gu, bu, du, _⟩, nc⟩ := somebody_honest less hh ac ah wo.2.2.1 fun p e => e.1
      have nc : ¬ C (w.by_ u) := bu ▸ nc
      exact ⟨td, fun q hq => .inr ⟨u, gb u gu, nc, .inr ⟨l, du, hq⟩⟩, fun q _ nq => ⟨u, gb u gu, .inl ⟨nc, .inr ⟨l, du, nq⟩⟩⟩,
        (stays u (gb u gu) nc).2 l du, fun o ho => i.own o ho.2, fun m s => ⟨(i'.said m s.1).1, s.2.1⟩⟩
    · rename_i p
      have y := wo.2; rw [d] at y; obtain ⟨b, m, s, o, dm, _⟩ := y
      have : ¬ C p := fun c => hands m (i.said m s).1 (i.own _ o) p c (b ▸ dm)
      exact ⟨td, i.inn, i.out, i.there, fun q e => (show q = p from e) ▸ this, fun m s => i'.said m s.1⟩
    · exact wo.elim
  · exact says bn
theorem safe_ends {G : S → Prop} (gb : ∀ n, G n → B n) {r e : Roll S} (i : Safe w B first C h r) (x : Ends w r G e) : Safe w B first C h e := by
  obtain ⟨o, ho, rfl⟩ := x
  have go : ∀ (o : List S) (r' : Roll S), (∀ n ∈ o, G n) → Safe w B first C h r' → Safe w B first C h (o.foldl (Roll.then_ w G r.has) r') := by
    intro o; induction o with
    | nil => exact fun _ _ i => i
    | cons a o ih => intro r' sub i'; rw [List.foldl_cons]; exact ih _ (fun n m => sub n (.tail _ m)) (safe_step less hands hh stays gb i.inn i.there i' (gb a (sub a (.head _))))
  exact go o r (fun n m => (ho.all n).mp m) i
/-- **One alone can do nothing, and neither can fewer than it takes.** `C` are cheats, and they sign whatever they like, whenever they like, and say that they had heard whatever they like. All friends whom they
    invent are among them. Fewer of them than it takes were there in the beginning or were ever let in by honest people, who may have been deceived about them. What honest people say is not restricted in any
    way, and may be said apart from each other, and be open, except that one honest person stays. (And an honest owner does not hand over to a cheat.) Then on every list that can come out:

    nobody is on it whom no honest person let in, and nobody is off it whom no honest person put out, unless they left. So none of the invented friends is ever on it. -/
theorem one_alone (hf : first h) (own : ∀ o, w.owner = some o → ¬ C o) {e : Roll S} (c : Comes w B (start w first) e) :
    (∀ p, e.has p → first p ∨ ∃ n, B n ∧ ¬ C (w.by_ n) ∧ w.lets n p) ∧
      ∀ p, first p → ¬ e.has p → ∃ n, B n ∧ (¬ C (w.by_ n) ∧ (w.does n = .out p ∨ ∃ l, w.does n = .these l ∧ p ∉ l) ∨ w.by_ n = p ∧ w.does n = .out p) := by
  obtain ⟨t, g, stop, x⟩ := c
  have i0 : Safe w B first C h (start w first).roll := ⟨start_tidy first, fun _ h => .inl h, fun _ h n => absurd h n, hf, fun o x => own o x.1, fun _ => False.elim⟩
  have it : Safe w B first C h t.roll := by
    clear x stop
    induction g with
    | here => exact i0
    | on u K _ k ih =>
      have each := fun {e} (x : Ends w u.roll K e) => safe_ends less hands hh stays (fun n kn => (k.live n kn).here) ih x
      obtain ⟨e, x⟩ := k.can
      have i := each x
      have hh' := fun p => k.toFirst.has x p
      exact ⟨fix_tidy ih.tidy k.toFirst, fun p hp => i.inn p ((hh' p).mp hp), fun p fp np => i.out p fp fun h => np ((hh' p).mpr h), (hh' h).mpr i.there,
        fun o ho => i.own o ((k.toFirst.owner x o).mp ho), fun m s => ⟨(i.said m (s e x)).1, (hh' _).mpr (i.said m (s e x)).2⟩⟩
  have i := safe_ends less hands hh stays (fun n (l : Live w B t n) => l.here) it x
  exact ⟨i.inn, i.out⟩

/-- This says that whoever made `m` is out. -/
def Against (w : Signed S) (m n : S) : Prop := w.does n = .out (w.by_ m) ∨ ∃ l, w.does n = .these l ∧ w.by_ m ∉ l
section
variable {m : S} (named : ∀ n, B n → Against w m n → ¬ C (w.by_ n) ∨ w.by_ n = w.by_ m → w.spares n m) (before : ∀ n, B n → Against w m n → ¬ w.knows m n)
omit stays hands in
include named before in
/-- As many as it takes do not let it go, because somebody honest is among them. -/
theorem honest_stays {L : Who → Prop} {P : S → Prop} {r : Roll S} (i : Safe w B first C h r) {n : S} (bn : B n) (ag : Against w m n) (there : L h) (p : ∀ u, P u → B u ∧ Let w B first C (w.by_ u)) : ¬ Gone w L P r n m := fun ⟨g1, g2⟩ => by
  rcases g2 with k | d | ⟨pn, o⟩ | ⟨y, nd, yes, en⟩
  · exact before n bn ag k
  · refine g1 (.inr d) (named n bn ag (.inr ?_))
    rcases ag with a | ⟨l, a, _⟩
    · rw [d] at a; injection a
    · rw [d] at a; cases a
  · exact o.2 (named n bn ag (.inl (i.own _ o.1)))
  · have no : ∀ q ∈ y, C q := fun q mq => Classical.byContradiction fun nc => by
      obtain ⟨u, pu, bu, du, _, ns⟩ := yes q mq
      exact ns (named u (p u pu).1 (by unfold Against; rw [du]; exact ag) (.inl (bu ▸ nc)))
    rcases en with e | e
    · have := less y nd fun q mq => ⟨no q mq, let ⟨u, pu, bu, _⟩ := yes q mq; bu ▸ (p u pu).2⟩; omega
    · exact hh (no h (e h there))
omit hands stays in
include named before in
theorem kept_step {asked : Who → Prop} {G : S → Prop} (gb : ∀ n, G n → B n) (ac : ∀ c, asked c → Let w B first C c) (ah : asked h) {r : Roll S} (i : Safe w B first C h r) (k : r.kept m) {n : S} (bn : B n) : (r.then_ w G asked n).kept m := by
  have says : (r.says w n).kept m := ⟨k, fun ⟨may, d, _, _, g⟩ => honest_stays less hh named before i bn (.inl d) i.there (fun u x => x.1.elim (fun e => e ▸ ⟨bn, i.inn _ (i.tidy n may)⟩) fun s => ⟨(i.said u s).1, i.inn _ (i.said u s).2⟩) g⟩
  unfold Roll.then_; split
  · have j : ∀ u, (r.says w n).said u → B u ∧ Let w B first C (w.by_ u) := fun u s => s.elim (fun s => s.1 ▸ ⟨bn, i.inn _ (i.tidy n s.2.1)⟩) fun s => ⟨(i.said u s.1).1, i.inn _ (i.said u s.1).2⟩
    unfold Roll.with_; split <;> rename_i d
    · exact .inr says
    · exact ⟨says, fun e => honest_stays less hh named before i bn (.inl (e ▸ d)) i.there j⟩
    · rename_i l; refine ⟨.inl says, ?_⟩
      by_cases on : w.by_ m ∈ l
      · exact .inl on
      · exact .inr (.inr (honest_stays (P := fun u => G u ∧ asked (w.by_ u)) (r := r.says w n) less hh named before ⟨i.tidy, i.inn, i.out, i.there, i.own, fun m s => by rw [says_list d] at s; exact i.said m s⟩ bn (.inr ⟨l, d, on⟩) ah fun u x => ⟨gb u x.1, ac _ x.2⟩))
    · exact says
    · exact says
  · exact says
include named before
theorem kept_ends {G : S → Prop} (gb : ∀ n, G n → B n) {r e : Roll S} (i : Safe w B first C h r) (k : r.kept m) (x : Ends w r G e) : e.kept m := by
  obtain ⟨o, ho, rfl⟩ := x
  have go : ∀ (o : List S) (r' : Roll S), (∀ n ∈ o, G n) → Safe w B first C h r' → r'.kept m → (o.foldl (Roll.then_ w G r.has) r').kept m := by
    intro o; induction o with
    | nil => exact fun _ _ _ k => k
    | cons a o ih =>
      intro r' sub i' k'; rw [List.foldl_cons]
      exact ih _ (fun n m => sub n (.tail _ m)) (safe_step less hands hh stays gb i.inn i.there i' (gb a (sub a (.head _)))) (kept_step less hh named before gb i.inn i.there i' k' (gb a (sub a (.head _))))
  exact go o r (fun n m => (ho.all n).mp m) i k
/-- **And one alone throws out nothing.** `m` is something that somebody did who was there from the beginning, before they had heard that anybody wanted them out. If every honest person who ever says that they are out names it, and so do they themselves if they
    leave, then it counts whatever came first, whatever the cheats sign, and though one of them was the last to agree. -/
theorem one_keeps (hf : first h) (own : ∀ o, w.owner = some o → ¬ C o) (there : first (w.by_ m)) {e : Roll S} (c : Comes w B (start w first) e) : e.kept m := by
  obtain ⟨t, g, stop, x⟩ := c
  have i0 : Safe w B first C h (start w first).roll := ⟨start_tidy first, fun _ h => .inl h, fun _ h n => absurd h n, hf, fun o x => own o x.1, fun _ => False.elim⟩
  have it : Safe w B first C h t.roll ∧ t.roll.kept m := by
    clear x stop
    induction g with
    | here => exact ⟨i0, there⟩
    | on u K _ k ih =>
      obtain ⟨ih, kp⟩ := ih
      have each := fun {e} (x : Ends w u.roll K e) => safe_ends less hands hh stays (fun n kn => (k.live n kn).here) ih x
      obtain ⟨e, x⟩ := k.can
      have i := each x
      have hh' := fun p => k.toFirst.has x p
      exact ⟨⟨fix_tidy ih.tidy k.toFirst, fun p hp => i.inn p ((hh' p).mp hp), fun p fp np => i.out p fp fun h => np ((hh' p).mpr h), (hh' h).mpr i.there,
        fun o ho => i.own o ((k.toFirst.owner x o).mp ho), fun m s => ⟨(i.said m (s e x)).1, (hh' _).mpr (i.said m (s e x)).2⟩⟩,
        .inl fun e' x' => kept_ends less hands hh stays named before (fun n kn => (k.live n kn).here) ih kp x'⟩
  exact kept_ends less hands hh stays named before (fun n (l : Live w B t n) => l.here) it.1 it.2 x
end
end

/-- **Of two managers nobody gets around one who refuses.** Alice and Bob manage, and Bob says nothing about managers. Then whatever Alice signs, and whomever she invents, he stays, and nobody comes in. She can
    only leave, or begin a new document. (Unless the document is hers.) -/
theorem refuses {alice bob : Who} (two : 1 < w.takes) (own : ∀ o, w.owner = some o → o = bob) (silent : ∀ n, B n → w.by_ n = bob → w.does n = .nothing) {e : Roll S} (c : Comes w B (start w (· ∈ [alice, bob])) e) :
    e.has bob ∧ ∀ p, e.has p → p = alice ∨ p = bob := by
  have still : ∀ n, B n → ¬ w.by_ n ≠ bob → w.does n = .nothing := fun n b no => silent n b (Classical.not_not.mp no)
  have k := one_alone (w := w) (B := B) (first := (· ∈ [alice, bob])) (C := (· ≠ bob)) (h := bob) (fun l nd all => by
      have m : ∀ p ∈ l, p = alice := fun p mp => by
        have ⟨a, b⟩ := all p mp
        rcases b with b | ⟨n, bn, nc, l⟩
        · simp only [List.mem_cons, List.not_mem_nil, or_false] at b; exact b.resolve_right a
        · have d := still n bn nc; rcases l with l | ⟨_, l, _⟩ <;> rw [d] at l <;> cases l
      match l, nd, m with
      | [], _, _ => simp; omega
      | [a], _, _ => simpa using two
      | a :: b :: _, nd, m => exact absurd (List.nodup_cons.mp nd).1 (by rw [m a (.head _), ← m b (.tail _ (.head _))]; simp))
    (fun n b no c _ => by rw [still n b no]; simp) (by simp) (fun n b no => by rw [still n b no]; simp) (by simp) (fun o x => by simpa using own o x) c
  constructor
  · refine Classical.byContradiction fun no => ?_
    obtain ⟨n, b, ⟨nc, d⟩ | ⟨b', d⟩⟩ := k.2 bob (by simp) no
    · have e := still n b nc; rcases d with d | ⟨_, d, _⟩ <;> rw [e] at d <;> cases d
    · rw [silent n b b'] at d; cases d
  · intro p hp
    rcases k.1 p hp with f | ⟨n, b, nc, l⟩
    · simpa using f
    · have e := still n b nc; rcases l with l | ⟨_, l, _⟩ <;> rw [e] at l <;> cases l

/-! ## And what one says late changes nothing, whether or not anybody has confirmed anything -/

section
variable {C : Who → Prop} {cs : List S} (few : Few (Both A T)) (ground : Grounded w (Both A T)) (changes : ∀ n, n ∈ cs ↔ A n ∧ w.does n ≠ .nothing) (one : ∀ c ∈ cs, ∀ l, w.does c ≠ .these l)
  (row : cs.Pairwise fun a b => w.after b a) (new : ∀ n m, A n → T m → ¬ w.knows n m) (late : ∀ m, T m → C (w.by_ m))
  (less : ∀ a b, cs = a ++ b → let r := a.foldl (Roll.step w) (start w first).roll
    (∀ l : List Who, l.Nodup → (∀ p ∈ l, C p ∧ r.has p) → l.length < w.takes) ∧ (∃ h, r.has h ∧ ¬ C h) ∧ ∀ o, r.owner o → ¬ C o)
  (second : ∀ m n, T m → A n → w.knows m n → w.does m ≠ w.does n) (back : ∀ m n, T m → A n → w.knows m n → w.by_ n = w.by_ m → ¬ (w.does m).back (w.does n)) (goes : ∀ m, T m → w.does m ≠ .out (w.by_ m))
include few ground changes one row new late less second back goes
/-- **Nobody undoes alone what the others have done** (E5, where it takes several). Changes were made one after the other, by whomever, and nobody has confirmed anything. Then late words turn up (`T`), by
    cheats, who were at no moment as many as it takes, and by friends whom they invent. They may name whatever they like, and may be mixed in however one likes.

    Then nothing changes, and nothing is even open. Only this has to be said: they do not say the same as somebody had said before whom they had heard (then it is not one alone who says it), do not take
    back a word of their own that somebody had relied on, and do not leave. If they do, it is at worst open (`Worst.at_worst`). -/
theorem late_nothing : let r := cs.foldl (Roll.step w) (start w first).roll; Shown w (Both A T) first r.has r.owner := by
  intro r
  let r0 := (start w first).roll
  have an : ∀ {n}, n ∈ cs → A n := fun m => ((changes _).mp m).1
  have disj : ∀ {n}, A n → T n → False := fun a t => new _ _ a t (w.self _)
  let I := fun (b : List S) (r : Roll S) => ∃ a, cs = a ++ b ∧ let q := a.foldl (Roll.step w) r0
    Beside w A T b r q
  -- they are never as many as it takes
  have weak : ∀ {b r}, I b r → ∀ {P : Who → Prop}, Many w.takes r.has P → (∀ p, P p → C p ∧ r.has p) → False := by
    rintro b r ⟨a, e, ⟨hh, _, _, _, _, _, _, _⟩⟩ P ⟨y, nd, yes, k⟩ all
    have ⟨l, ⟨h, hh', nc⟩, _⟩ := less a b e
    rcases k with k | k
    · have := l y nd fun p m => ⟨(all p (yes p m)).1, by rw [← hh]; exact (all p (yes p m)).2⟩; omega
    · exact nc (all h (yes h (k h (by rw [hh]; exact hh')))).1
  have own : ∀ {b r}, I b r → ∀ o, r.owner o → ¬ C o := by rintro b r ⟨a, e, ⟨_, ho, _, _, _, _, _, _⟩⟩ o x; exact (less a b e).2.2 o (ho ▸ x)
  have res := noisy (w := w) (B := Both A T) (T := T) (I := I) (cs := cs) (s := start w first) ?step ?noise row one (fun v m t => new v t (an m)) (fun n b d => b.imp (fun a => (changes n).mpr ⟨a, d⟩) id)
    (fun v m => .inl (an m)) (fun _ _ => id) ?fix ?base
  · have key : ∀ e, Comes w (Both A T) (start w first) e → e.has = r.has ∧ e.owner = r.owner := fun e c => by
      obtain ⟨a, e', ⟨h1, h2, _, _, _, _, _, _⟩⟩ := res e c
      rw [List.append_nil] at e'; subst e'; exact ⟨h1, h2⟩
    exact ⟨exists_comes few ground _, key⟩
  case base => exact ⟨[], rfl, .start first⟩
  case fix =>
    rintro b r K ⟨e, x⟩ same all
    obtain ⟨a, ea, h1, h2, h3, h4, h0, h5, h6, h7⟩ := all e x
    have each : ∀ e', Ends w r K e' → Beside w A T b e' (a.foldl (Roll.step w) r0) := fun e' x' => by
      obtain ⟨a', ea', h⟩ := all e' x'
      have : a' = a := List.append_cancel_right (ea'.symm.trans ea)
      subst this; exact h
    have hh : (r.fix w K).has = e.has := funext fun p => propext ⟨fun ⟨e', x', h⟩ => (same e' e x' x p).1.mp h, fun h => ⟨e, x, h⟩⟩
    have oo : (r.fix w K).owner = e.owner := funext fun p => propext ⟨fun ⟨e', x', h⟩ => (same e' e x' x p).2.mp h, fun h => ⟨e, x, h⟩⟩
    refine ⟨a, ea, hh.trans h1, oo.trans h2, fun n an => ⟨fun s => ((each e x).said n an).mp (s e x), fun s e' x' => ((each e' x').said n an).mpr s⟩, fun m s => ⟨(h4 m (s e x)).1, by rw [hh]; exact (h4 m (s e x)).2⟩, h0,
      fun m h => ?_, fun p h => by rw [hh]; rw [oo] at h; exact h6 p h, fun v m => ⟨full_fix ⟨e, x⟩ same fun e' x' => ((each e' x').full v m).1, (h7 v m).2⟩⟩
    rcases h with h | ⟨_, e', x', h⟩
    · rw [hh]; exact h5 m (h e x)
    · exact ⟨e', x', (each e' x').tidy m h⟩
  case step =>
    rintro v b G asked r _ ⟨a, ea, h⟩
    have mv : v ∈ cs := by rw [ea]; simp
    have pw := List.pairwise_cons.mp (List.pairwise_append.mp (ea ▸ row)).2.1
    refine ⟨a ++ [v], by rw [ea]; simp, ?_⟩
    dsimp only; rw [List.foldl_append]
    exact h.step new (an mv) pw.1 (one v mv) ((changes v).mp mv).2
  case noise =>
    intro b b0 ra G r m tm ia gb ir
    have ir' := ir
    obtain ⟨a, ea, h1, h2, h3, h4, h0, h5, h6, h7⟩ := ir
    have cm := late m tm
    by_cases vo : w.does m ≠ .nothing ∧ (∀ l, w.does m ≠ .these l) ∧ r.may m
    · obtain ⟨dn, dt, may⟩ := vo
      have hm := h5 m may
      have weakE : ¬ Enough w r m := by
        rintro (o | en)
        · exact own ir' _ o cm
        · refine weak ir' en fun p e => e.elim (fun e => e ▸ ⟨cm, hm⟩) fun ⟨u, s, bu, du, k⟩ => bu ▸ ⟨?_, (h4 u s).2⟩
          exact (h4 u s).1.elim (fun ma => absurd du.symm (second m u tm ma.1 k)) (late u)
      have nw : ¬ Works w G ra.has r m := by
        unfold Works
        cases d : w.does m with
        | in_ p => exact fun h => weakE h.2
        | out p => exact fun h => h.2.elim (fun e => goes m tm (e ▸ d)) weakE
        | these l => exact absurd d (dt l)
        | hand p =>
          intro h; unfold May at h; rw [d] at h
          obtain ⟨_, b', u, s, o, du, k⟩ := h
          rcases (h4 u s).1 with ma | tu
          · exact second m u tm ma.1 k (by rw [d, du, b'])
          · exact own ir' _ o (late u tu)
        | nothing => exact id
      rw [then_not nw]
      refine ⟨a, ea, h1, h2, fun n a => ?_, fun u s => s.elim (fun s => by rw [s.1]; exact ⟨.inr tm, hm⟩) fun s => h4 u s.1, h0, h5, h6, h7⟩
      rw [← h3 n a]
      exact ⟨fun s => s.elim (fun s => (disj a (s.1 ▸ tm)).elim) And.left, fun s => .inr ⟨s, fun k => back m n tm a k.2.2.1 k.2.1 k.2.2.2⟩⟩
    · have : r.then_ w G ra.has m = r := by
        by_cases dt : ∃ l, w.does m = .these l
        · obtain ⟨l, d⟩ := dt
          have nw : ¬ Works w G ra.has r m := by
            unfold Works; rw [d]; intro h
            refine weak ia h.2.2.1 fun p e => ⟨?_, e.1⟩
            obtain ⟨u, gu, bu, du, _⟩ := e.2
            exact (gb u gu).elim (fun a => absurd du (one u ((changes u).mpr ⟨a, by rw [du]; simp⟩) l)) fun t => bu ▸ late u t
          rw [then_not nw, says_list d]
        · exact then_idle (fun l d => dt ⟨l, d⟩) fun d h => vo ⟨d, fun l d => dt ⟨l, d⟩, h⟩
      rw [this]; exact ir'
end

/-- **Mallory, a year later, where it takes two.** Alice, Bob, Carol and Mallory manage. Alice wants him out (`x`), and Bob says so too (`y`). Nobody has confirmed anything. Then whatever he and anybody else
    signs who is not one of the three, whatever they say that they had heard, and however late: the three manage, nobody else does, and nothing is open. (That he leaves himself he may say too, but this is
    not said here.) With one word instead of two he could open a quarrel (`Stories.disputed`). -/
theorem two_were_enough {alice bob carol mallory : Who} (four : [alice, bob, carol, mallory].Nodup) (two : w.takes = 2) (nobody : w.owner = none) {x y : S} (dx : w.does x = .out mallory) (dy : w.does y = .out mallory)
    (bx : w.by_ x = alice) (by_ : w.by_ y = bob) (yx : w.after y x) (few : Few T) (ground : Grounded w (Both (· ∈ [x, y]) T)) (new : ∀ m, T m → ¬ w.knows x m ∧ ¬ w.knows y m)
    (his : ∀ m, T m → w.by_ m ∉ [alice, bob, carol] ∧ w.does m ≠ .out mallory ∧ w.does m ≠ .out (w.by_ m)) : Shows w (Both (· ∈ [x, y]) T) (· ∈ [alice, bob, carol, mallory]) (· ∈ [alice, bob, carol]) := by
  simp only [List.nodup_cons, List.mem_cons, List.not_mem_nil, or_false, not_or, not_false_eq_true, List.nodup_nil, and_true] at four
  obtain ⟨⟨h1, h2, h3⟩, ⟨h4, h5⟩, h6⟩ := four
  let r0 := (start w (· ∈ [alice, bob, carol, mallory])).roll
  have no0 : ∀ p, ¬ r0.owner p := start_nobody nobody _
  have w1 : ¬ Works w (· = x) r0.has r0 x := by
    unfold Works; rw [dx]; rintro ⟨_, e | e⟩
    · exact h3 (bx.symm.trans e)
    · exact not_enough (by omega) (no0 _) ⟨bob, by simp [r0, start, opening], by rw [bx]; exact fun e => h1 e.symm⟩ (fun _ => False.elim) e
  have r1 : r0.step w x = r0.says w x := then_not w1
  have fy : Full w (r0.says w x) y := ⟨Iff.rfl, fun _ => trivial⟩
  have w2 : Works w (· = y) r0.has (r0.says w x) y := by
    have m : r0.has mallory := by simp [r0, start, opening]
    unfold Works May; rw [dy]
    refine ⟨⟨fy.1.mpr (by rw [by_]; simp [Roll.says, r0, start, opening]), .inl m, ⟨alice, h3, by simp [Roll.says, r0, start, opening]⟩, fun o => absurd o (no0 _)⟩, .inr (.inr ⟨[bob, alice], by simpa using fun e => h1 e.symm, fun p mp => ?_, .inl (by simp [two])⟩)⟩
    simp only [List.mem_cons, List.not_mem_nil, or_false] at mp
    rcases mp with rfl | rfl
    · exact .inl by_.symm
    · exact .inr ⟨x, .inl ⟨rfl, by unfold Stands; rw [dx]; exact ⟨by show w.by_ x ∈ _; rw [bx]; simp, by rw [bx]; exact fun e => h3 e.symm, no0 _⟩⟩, bx, dx.trans dy.symm, yx.1⟩
  have r2 : (r0.step w x).step w y = ((r0.says w x).says w y).with_ w (· = y) (r0.step w x).has y := by rw [r1]; exact then_works w2
  have has2 : ((r0.step w x).step w y).has = (· ∈ [alice, bob, carol]) := by
    rw [r2]; unfold Roll.with_; rw [dy]; funext p
    simp only [Roll.says, r0, start, opening, List.mem_cons, List.not_mem_nil, or_false, eq_iff_iff]
    exact ⟨fun ⟨n, h⟩ => h.imp id (Or.imp id fun h => h.resolve_right n), fun h => ⟨fun e => by subst e; rcases h with h | h | h <;> simp_all, h.imp id (Or.imp id .inl)⟩⟩
  have own2 : ∀ p, ¬ ((r0.step w x).step w y).owner p := by rw [r2]; unfold Roll.with_; rw [dy]; exact fun p o => no0 p o.2
  have cheat : ∀ l : List Who, l.Nodup → (∀ p ∈ l, p ∉ [alice, bob, carol] ∧ p ∈ [alice, bob, carol, mallory]) → l.length < w.takes := fun l nd all => by
    have m : ∀ p ∈ l, p = mallory := fun p mp => by have := all p mp; simp only [List.mem_cons, List.not_mem_nil, or_false, not_or] at this; simp_all
    match l, nd, m with
    | [], _, _ => simp [two]
    | [a], _, _ => simp [two]
    | a :: b :: _, nd, m => exact absurd (List.nodup_cons.mp nd).1 (by rw [m a (.head _), ← m b (.tail _ (.head _))]; simp)
  have res := late_nothing (w := w) (A := (· ∈ [x, y])) (T := T) (first := (· ∈ [alice, bob, carol, mallory])) (C := (· ∉ [alice, bob, carol])) (cs := [x, y]) (few_both (few_list _) few) ground
    (fun n => ⟨fun m => ⟨m, by simp only [List.mem_cons, List.not_mem_nil, or_false] at m; rcases m with rfl | rfl <;> simp [dx, dy]⟩, And.left⟩) (by simp [dx, dy]) (by simpa using yx)
    (fun n m a t => by simp only [List.mem_cons, List.not_mem_nil, or_false] at a; rcases a with rfl | rfl; exact (new m t).1; exact (new m t).2) (fun m t => (his m t).1) ?_
    (fun m n t a _ e => (his m t).2.1 (by simp only [List.mem_cons, List.not_mem_nil, or_false] at a; rcases a with rfl | rfl; exact e.trans dx; exact e.trans dy))
    (fun m n t a _ b => absurd (by simp only [List.mem_cons, List.not_mem_nil, or_false] at a; rcases a with rfl | rfl; rw [← b, bx]; simp; rw [← b, by_]; simp) (his m t).1) (fun m t => (his m t).2.2)
  · have e := shown_list res; rwa [show ([x, y].foldl (Roll.step w) (start w (· ∈ [alice, bob, carol, mallory])).roll).has = _ from has2] at e
  · intro a b e
    have three : a = [] ∨ a = [x] ∨ a = [x, y] := by
      match a, b, e with
      | [], _, _ => exact .inl rfl
      | [_], _, e => simp at e; exact .inr (.inl (by rw [e.1]))
      | [_, _], _, e => simp at e; exact .inr (.inr (by rw [e.1, e.2.1]))
      | _ :: _ :: _ :: _, _, e => simp at e
    rcases three with rfl | rfl | rfl
    · exact ⟨cheat, ⟨alice, by simp [start, opening], by simp⟩, fun o x => absurd x (no0 o)⟩
    · show _ ∧ (∃ h, (r0.step w x).has h ∧ _) ∧ ∀ o, (r0.step w x).owner o → _
      rw [r1]; exact ⟨fun l nd all => cheat l nd fun p m => by have := all p m; rwa [show (List.foldl (Roll.step w) (start w fun x => x ∈ [alice, bob, carol, mallory]).roll [x]) = r0.says w x from r1] at this,
        ⟨alice, by simp [Roll.says, r0, start, opening], by simp⟩, fun o x => absurd x (no0 o)⟩
    · show _ ∧ (∃ h, ((r0.step w x).step w y).has h ∧ _) ∧ ∀ o, ((r0.step w x).step w y).owner o → _
      rw [has2]; exact ⟨fun l nd all => cheat l nd fun p m => by
          have := all p m; rw [show (List.foldl (Roll.step w) (start w fun x => x ∈ [alice, bob, carol, mallory]).roll [x, y]).has = _ from has2] at this
          exact absurd this.2 this.1, ⟨alice, by simp, by simp⟩, fun o x => absurd x (own2 o)⟩

/-! ## Said apart from each other -/

/-- **What several people want, who had not heard of each other, waits, all of it.** Nothing is open, and everybody who says something had heard all of `A`, but none of the others. Then nothing changes, and
    what each of them said stands, whichever came first. So no two of them have done something together without knowing it. -/
theorem apart_waits (few : Few A) (ground : Grounded w A) (h : Shown w A first L own) (two : 1 < w.takes) (aft : Follows w A V) (on : ∀ v, V v → L (w.by_ v) ∧ ¬ own (w.by_ v) ∧ ∃ p, L p ∧ p ≠ w.by_ v)
    (kind : ∀ v, V v → (∃ q, w.does v = .in_ q) ∨ ∃ q, w.does v = .out q ∧ q ≠ w.by_ v ∧ ¬ own q) (unheard : ∀ v u, V v → V u → v ≠ u → ¬ w.knows v u) (new : ∀ m v, A m → V v → w.does m ≠ w.does v) :
    ∀ e, Comes w (Both A V) (start w first) e → e.has = L ∧ e.owner = own ∧ ∀ v, V v → e.said v := by
  obtain ⟨r0, rest, rfl, rfl⟩ := h.rest few ground
  have full0 : ∀ v, V v → Full w r0 v := fun v vv => rest.full fun n a => aft n v a vv
  have said0 : ∀ m, r0.said m → A m := fun m => rest.said
  obtain ⟨t, g, none, e0⟩ := rest
  let J := fun (D : S → Prop) (r : Roll S) => r.has = r0.has ∧ r.owner = r0.owner ∧ (∀ v, V v → D v → r.said v) ∧ (∀ m, r.said m → (V m ∧ D m) ∨ A m) ∧ ∀ v, V v → Full w r v
  have one : ∀ {G : S → Prop} {asked : Who → Prop} {D : S → Prop} {r : Roll S} {v : S}, J D r → V v → ¬ D v → J (fun m => D m ∨ m = v) (r.then_ w G asked v) := by
    rintro G asked D r v ⟨h1, h2, h3, h4, h5⟩ vv nd
    have ⟨o1, o2, o3⟩ := on v vv
    have en : ¬ Enough w r v := not_enough two (by rw [h2]; exact o2) (by rw [h1]; exact o3) fun m s k => (h4 m s).elim (fun ⟨vm, dm⟩ => absurd k (unheard v m vv vm fun e => nd (e ▸ dm))) fun a => new m v a vv
    have nw : ¬ Works w G asked r v := by
      unfold Works; rcases kind v vv with ⟨q, d⟩ | ⟨q, d, ne, _⟩ <;> rw [d]
      · exact fun h => en h.2
      · exact fun h => h.2.elim (fun e => ne e.symm) en
    rw [then_not nw]
    refine ⟨h1, h2, fun u vu du => ?_, fun m s => s.elim (fun s => .inl ⟨s.1 ▸ vv, .inr s.1⟩) fun s => (h4 m s.1).imp (And.imp id .inl) id, h5⟩
    rcases du with du | rfl
    · exact .inr ⟨h3 u vu du, fun k => unheard v u vv vu (fun e => nd (e ▸ du)) k.2.2.1⟩
    · refine .inl ⟨rfl, ?_⟩
      unfold Stands; refine ⟨(h5 u vu).1.mpr (by rw [h1]; exact o1), ?_⟩
      rcases kind u vu with ⟨q, d⟩ | ⟨q, d, ne, no⟩ <;> rw [d]
      · exact (h5 u vu).2 q
      · exact ⟨ne, by rw [h2]; exact no⟩
  have ends : ∀ {D : S → Prop} {r e : Roll S} {K : S → Prop}, J D r → (∀ n, K n → V n ∧ ¬ D n) → Ends w r K e → J (fun m => D m ∨ K m) e := by
    have go : ∀ {G : S → Prop} {asked : Who → Prop} (o : List S) (D : S → Prop) (r : Roll S), J D r → o.Nodup → (∀ n ∈ o, V n ∧ ¬ D n) → J (fun m => D m ∨ m ∈ o) (o.foldl (Roll.then_ w G asked) r) := by
      intro G asked o; induction o with
      | nil => intro D r h _ _; simpa using h
      | cons a o ih =>
        intro D r h nd m
        have nd := List.nodup_cons.mp nd
        have := ih (fun m => D m ∨ m = a) (r.then_ w G asked a) (one h (m a (.head _)).1 (m a (.head _)).2) nd.2 fun n mn => ⟨(m n (.tail _ mn)).1, fun x => x.elim (m n (.tail _ mn)).2 fun e => nd.1 (e ▸ mn)⟩
        rw [List.foldl_cons]; simpa only [List.mem_cons, or_assoc] using this
    rintro D r e K h kv ⟨o, ho, rfl⟩
    have := go (G := K) (asked := r.has) o D r h ho.once fun n m => kv n ((ho.all n).mp m)
    simpa only [ho.all] using this
  have na : ∀ v, V v → ¬ A v := fun v vv a => (aft v v a vv).2 (w.self v)
  have lv : ∀ {u}, Goes w (Both A V) t u → ∀ n, Live w (Both A V) u n → V n ∧ ¬ u.done n := by
    intro u gu; induction gu with
    | here => exact fun n l => ⟨l.here.resolve_left fun a => none n (live_back aft.no l a), l.new⟩
    | on u K _ k ih => exact fun n l => ⟨(ih n (live_less k.live k.can l)).1, l.new⟩
  have inv : ∀ {u}, Goes w (Both A V) t u → J u.done u.roll := by
    intro u gu; induction gu with
    | here => subst e0; exact ⟨rfl, rfl, fun v vv d => absurd (goes_done g v d) (na v vv), fun m s => .inr (said0 m s), full0⟩
    | on u K gu k ih =>
      have each := fun {e} (x : Ends w u.roll K e) => ends ih (fun n kn => lv gu n (k.live n kn)) x
      obtain ⟨e, x⟩ := k.can
      have i := each x
      exact ⟨(funext fun p => propext (k.toFirst.has x p)).trans i.1, (funext fun p => propext (k.toFirst.owner x p)).trans i.2.1, fun v vv d e x => (each x).2.2.1 v vv d, fun m s => i.2.2.2.1 m (s e x),
        fun v vv => full_fix k.can k.same fun e x => (each x).2.2.2.2 v vv⟩
  intro e c
  obtain ⟨u, gu, _, x⟩ := (comes_from (goes_more aft g) e).mp c
  have i := inv gu
  have j := ends i (lv gu) x
  refine ⟨j.1, j.2.1, fun v vv => j.2.2.1 v vv ?_⟩
  refine (Classical.em (u.done v)).imp id fun nd => .on v (.inr vv) nd ?_ ((i.2.2.2.2 v vv).1.mpr (by rw [i.1]; exact (on v vv).1))
  rcases kind v vv with ⟨q, d⟩ | ⟨q, d, _⟩ <;> rw [d] <;> simp
/-- **Two who said it apart, and it is done as soon as anybody who had heard both says it again**, one of the two or somebody else who manages. A device of one of the two can do that by itself, because its owner has said so. -/
theorem said_apart (few : Few A) (ground : Grounded w A) (h : Shown w A first L own) (two : w.takes = 2) {x y z : S} {q : Who} {d : Does} (dq : d = .in_ q ∨ d = .out q) (ax : ∀ n, A n → w.after x n) (ay : ∀ n, A n → w.after y n)
    (nxy : ¬ w.knows x y) (nyx : ¬ w.knows y x) (az : ∀ n, Both A (· ∈ [x, y]) n → w.after z n) (dx : w.does x = d) (dy : w.does y = d) (dz : w.does z = d) (lx : L (w.by_ x)) (ly : L (w.by_ y)) (lz : L (w.by_ z))
    (ne : w.by_ x ≠ w.by_ y) (ox : ¬ own (w.by_ x)) (oy : ¬ own (w.by_ y)) (nq : d = .out q → ¬ own q ∧ q ≠ w.by_ x ∧ q ≠ w.by_ y ∧ L q) (new : ∀ m, A m → w.does m ≠ d) :
    Shown w (Both (Both A (· ∈ [x, y])) (· = z)) first (fun p => if d = .in_ q then L p ∨ p = q else L p ∧ p ≠ q) own := by
  have mem : ∀ {v}, v ∈ [x, y] → v = x ∨ v = y := fun m => by simpa using m
  have wait := apart_waits (V := (· ∈ [x, y])) few ground h (by omega) (fun n m a v => (mem v).elim (fun e => e ▸ ax n a) fun e => e ▸ ay n a)
    (fun v m => (mem m).elim (fun e => by rw [e]; exact ⟨lx, ox, _, ly, fun e => ne e.symm⟩) fun e => by rw [e]; exact ⟨ly, oy, _, lx, ne⟩)
    (fun v m => by
      have dv : w.does v = d := (mem m).elim (fun e => e ▸ dx) fun e => e ▸ dy
      rcases dq with e | e
      · exact .inl ⟨q, dv.trans e⟩
      · have ⟨a, b, c, _⟩ := nq e; exact .inr ⟨q, dv.trans e, (mem m).elim (fun e => e ▸ b) fun e => e ▸ c, a⟩)
    (fun v u m n k => by rcases mem m with rfl | rfl <;> rcases mem n with rfl | rfl <;> first | exact absurd rfl k | assumption) fun m v a mv => by
      rw [show w.does v = d from (mem mv).elim (fun e => e ▸ dx) fun e => e ▸ dy]; exact new m a
  have few' := few_both few (few_list [x, y])
  have one : ∀ l, w.does z ≠ .these l := fun l e => by rcases dq with k | k <;> rw [dz, k] at e <;> cases e
  have key : ∀ e, Comes w (Both A (· ∈ [x, y])) (start w first) e → let r := e.then_ w (fun _ => False) e.has z; r.has = (fun p => if d = .in_ q then L p ∨ p = q else L p ∧ p ≠ q) ∧ r.owner = own := by
    intro e c
    obtain ⟨h1, h2, h3⟩ := wait e c
    have full : Full w e z := by obtain ⟨t, g, _, x⟩ := c; exact ends_full (fun n l => (az n l.here).1) (goes_full (fun n a => (az n a).1) (start_full first z) g) x
    have may := full.1.mpr (by rw [h1]; exact lz)
    -- one of the two is somebody else
    have en : Enough w e z := by
      have go : ∀ {u}, u ∈ [x, y] → w.by_ u ≠ w.by_ z → Enough w e z := fun {u} m k => .inr ⟨[w.by_ z, w.by_ u], by simpa using fun e => k e.symm, fun p mp => by
        simp only [List.mem_cons, List.not_mem_nil, or_false] at mp
        exact mp.imp id fun e' => ⟨u, h3 u m, e'.symm, ((mem m).elim (fun e => e ▸ dx) fun e => e ▸ dy).trans dz.symm, (az u (.inr m)).1⟩, .inl (by simp [two])⟩
      by_cases k : w.by_ x = w.by_ z
      · exact go (u := y) (by simp) fun e => ne (k.trans e.symm)
      · exact go (u := x) (by simp) k
    rcases dq with k | k
    · subst k
      have wo : Works w (fun _ => False) e.has e z := by unfold Works May; rw [dz]; exact ⟨⟨may, full.2 q⟩, en⟩
      dsimp only; rw [then_works wo]; unfold Roll.with_; rw [dz]
      exact ⟨funext fun p => propext (by simp only [Roll.says, h1, ite_true]; exact Or.comm), h2⟩
    · subst k
      have ⟨a, b, _, lq⟩ := nq rfl
      have wo : Works w (fun _ => False) e.has e z := by
        unfold Works May; rw [dz]; exact ⟨⟨may, .inl (by rw [h1]; exact lq), ⟨_, b.symm, by rw [h1]; exact lx⟩, fun o => absurd (h2 ▸ o) a⟩, .inr en⟩
      dsimp only; rw [then_works wo]; unfold Roll.with_; rw [dz]
      exact ⟨funext fun p => propext (by simp only [Roll.says, h1, reduceCtorEq, ite_false]; exact And.comm),
        funext fun p => propext (by simp only [Roll.says, h2]; exact ⟨And.right, fun o => ⟨fun e => a (e ▸ o), o⟩⟩)⟩
  have m := fun X => one_more (w := w) few' (first := first) one az X
  constructor
  · obtain ⟨e, c⟩ := exists_comes few' (ground_flat few ground (fun n m a v => (mem v).elim (fun e => e ▸ ax n a) fun e => e ▸ ay n a) fun v u mv mu k => by
      rcases mem mv with rfl | rfl <;> rcases mem mu with rfl | rfl <;> first | exact k.2 k.1 | exact nxy k.1 | exact nyx k.1) (start w first)
    exact let ⟨e', c', _⟩ := (m fun _ _ => True).mpr ⟨e, c, trivial⟩; ⟨e', c'⟩
  · intro e c
    obtain ⟨e0, c0, x⟩ := (m fun a b => a = e.has ∧ b = e.owner).mp ⟨e, c, rfl, rfl⟩
    have := key e0 c0
    exact ⟨x.1 ▸ this.1, x.2 ▸ this.2⟩
end Ecrdt.Equal
