import Keeps
/-! **What becomes of what people did** (E3, RIGHTS-6 to RIGHTS-9, RIGHTS-36). `Stays` says of an edit, or of any other act that is not about managers, whether it counts. -/
namespace Ecrdt.Equal
variable {S : Type} {w : Signed S} {A T : S → Prop} {first L : Who → Prop}

theorem stays_rest {t : Point S} (g : Goes w A (start w first) t) (none : ∀ n, ¬ Live w A t n) (m : S) : Stays w A first m ↔ t.roll.kept m := by
  constructor
  · rintro ⟨u, h, stop, ⟨e, x, k⟩, _⟩
    have : u = t := by
      rcases h.either g with i | i
      · exact (i.stops stop).symm
      · exact i.stops (no_next none)
    subst this; rw [ends_none none] at x; exact x ▸ k
  · exact fun k => ⟨t, g, no_next none, ⟨_, (ends_none none).mpr rfl, k⟩, .inr k⟩
/-- **Whoever is on the list may act, and nobody else.** Nothing is open, and somebody who had heard everything does something. It counts exactly if they are on the list. -/
theorem acts_count {own : Who → Prop} (few : Few A) (ground : Grounded w A) (h : Shown w A first L own) {m : S} (aft : ∀ n, A n → w.after m n) : Stays w A first m ↔ L (w.by_ m) := by
  obtain ⟨t, g, none, rfl, _⟩ := shown_rest few ground h
  rw [stays_rest g none]; exact goes_own aft (show Own w (start w first).roll m from Iff.rfl) g
/-- **What an ending takes away is what its person did and it does not name, and nothing else** (E3). Not what others did, whoever let them in. And what it names stays. So a removal keeps all
    that whoever removes somebody had heard of, unless they leave it out on purpose. Where it takes several, it is the last word that counts, with which it is done. -/
theorem ending_keeps {own : Who → Prop} (few : Few A) (ground : Grounded w A) (h : Shown w A first L own) {v : S} {q : Who} (aft : ∀ n, A n → w.after v n) (on : L (w.by_ v)) (d : w.does v = .out q)
    (there : L q) (done : ∀ e, Comes w A (start w first) e → Works w (· = v) e.has e v) (m : S) : Stays w (Both A (· = v)) first m ↔ Stays w A first m ∧ (w.by_ m = q → w.knows v m) := by
  obtain ⟨t, g, none, rfl, rfl⟩ := shown_rest few ground h
  have fo : Follows w A (· = v) := fun n m a e => e ▸ aft n a
  have na : ¬ A v := fun a => (aft v a).2 (w.self v)
  have full : Full w t.roll v := goes_full (fun n a => (aft n a).1) (start_full first v) g
  have lvv : Live w (Both A (· = v)) t v := .on v (.inr rfl) (fun d => na (goes_done g v d)) (by rw [d]; simp) (full.1.mpr on)
  have lv : ∀ n, Live w (Both A (· = v)) t n ↔ n = v := fun n =>
    ⟨fun l => l.here.elim (fun a => absurd (live_back fo.no l a) (none n)) id, fun e => by rw [e]; exact lvv⟩
  have f : First w (Both A (· = v)) t (· = v) := ⟨⟨v, rfl⟩, fun n e => (lv n).mpr e, fun c y _ ly ny => absurd ((lv y).mp ly) ny, ⟨_, (ends_one _).mpr rfl⟩,
    fun e e' x x' p => by rw [(ends_one e).mp x, (ends_one e').mp x']; exact ⟨.rfl, .rfl⟩⟩
  have next : Next w (Both A (· = v)) t (· = v) := ⟨f, fun K' k n e => by obtain ⟨u, ku⟩ := k.some; exact e ▸ (lv u).mp (k.live u ku) ▸ ku⟩
  rw [stays_rest g none, stays_rest ((goes_more fo g).on t _ next) (live_gone f fun n l => (lv n).mp l)]
  have wo := done t.roll ((rest_comes g none).mpr rfl)
  show (t.roll.fix w (· = v)).kept m ↔ _
  rw [fix_one, then_works wo]; unfold Roll.with_; rw [d]; exact .rfl
theorem removal_keeps (simple : w.Simple) (few : Few A) (ground : Grounded w A) (h : Shows w A first L) {v : S} {q : Who} (aft : ∀ n, A n → w.after v n) (on : L (w.by_ v)) (d : w.does v = .out q)
    (there : L q) (left : ∃ o, o ≠ q ∧ L o) (m : S) : Stays w (Both A (· = v)) first m ↔ Stays w A first m ∧ (w.by_ m = q → w.knows v m) := by
  have h' := (shown simple.nobody).mp h
  refine ending_keeps few ground h' aft on d there (fun e c => ?_) m
  have hs := (h'.2 e c).1
  have full : Full w e v := by obtain ⟨t, g, _, x⟩ := c; exact ends_full (fun n l => (aft n l.here).1) (goes_full (fun n a => (aft n a).1) (start_full first v) g) x
  unfold Works May; rw [d]
  exact ⟨⟨full.1.mpr (hs ▸ on), .inl (hs ▸ there), hs ▸ left, fun o => absurd o (comes_nobody simple.nobody c _)⟩, .inr (enough_one simple.one _ _)⟩
/-- **An act that says it is older, by somebody who is out, does not count** (RIGHTS-6). -/
theorem late_act (simple : w.Simple) (few : Few A) (ground : Grounded w A) (h : Shows w A first L) {v : S} {q : Who} (aft : ∀ n, A n → w.after v n) (on : L (w.by_ v)) (d : w.does v = .out q)
    (there : L q) (left : ∃ o, o ≠ q ∧ L o) {m : S} (his : w.by_ m = q) (unheard : ¬ w.knows v m) : ¬ Stays w (Both A (· = v)) first m := fun s =>
  unheard (((removal_keeps simple few ground h aft on d there left m).mp s).2 his)
end Ecrdt.Equal
