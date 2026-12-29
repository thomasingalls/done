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
theorem acts_count (few : Few A) (ground : Grounded w A) (h : Shows w A first L) {m : S} (aft : ∀ n, A n → w.after m n) : Stays w A first m ↔ L (w.by_ m) := by
  obtain ⟨t, g, none, rfl⟩ := shows_rest few ground h
  rw [stays_rest g none]; exact goes_own aft (show Own w (start w first).roll m from Iff.rfl) g
/-- **What an ending takes away is what its person did and it does not name, and nothing else** (E3). Not what others did, whoever let them in. And what it names stays. So a removal keeps all
    that whoever removes somebody had heard of, unless they leave it out on purpose. -/
theorem removal_keeps (few : Few A) (ground : Grounded w A) (h : Shows w A first L) {v : S} {q : Who} (aft : ∀ n, A n → w.after v n) (on : L (w.by_ v)) (d : w.does v = .out q)
    (there : L q) (left : ∃ o, o ≠ q ∧ L o) (m : S) : Stays w (Both A (· = v)) first m ↔ Stays w A first m ∧ (w.by_ m = q → w.knows v m) := by
  obtain ⟨t, g, none, rfl⟩ := shows_rest few ground h
  have fo : Follows w A (· = v) := fun n m a e => e ▸ aft n a
  have na : ¬ A v := fun a => (aft v a).2 (w.self v)
  have full : Full w t.roll v := goes_full (fun n a => (aft n a).1) (start_full first v) g
  have lvv : Live w (Both A (· = v)) t v := .on v (.inr rfl) (fun d => na (goes_done g v d)) (by rw [d]; simp) (full.1.mpr on)
  have lv : ∀ n, Live w (Both A (· = v)) t n ↔ n = v := fun n =>
    ⟨fun l => l.here.elim (fun a => absurd (live_back fo.no l a) (none n)) id, fun e => by rw [e]; exact lvv⟩
  have ends : ∀ e, Ends w t.roll (· = v) e ↔ e = t.roll.then_ w (· = v) t.roll.has v := by
    intro e; constructor
    · rintro ⟨o, h, x⟩
      have : o = [v] := by
        cases o with
        | nil => exact absurd ((h.all v).mpr rfl) (by simp)
        | cons a o =>
          have ea := (h.all a).mp (.head _); subst ea
          cases o with
          | nil => rfl
          | cons b o => have := (h.all b).mp (.tail _ (.head _)); subst this; exact absurd (.head _) (List.nodup_cons.mp h.once).1
      rw [this] at x; exact x
    · rintro rfl; exact ⟨[v], ⟨by simp, by simp, by simp⟩, rfl⟩
  have f : First w (Both A (· = v)) t (· = v) := ⟨⟨v, rfl⟩, fun n e => (lv n).mpr e, fun c y _ ly ny => absurd ((lv y).mp ly) ny, ⟨_, (ends _).mpr rfl⟩, fun e e' x x' p => by rw [(ends e).mp x, (ends e').mp x']⟩
  have next : Next w (Both A (· = v)) t (· = v) := ⟨f, fun K' k n e => by obtain ⟨u, ku⟩ := k.some; exact e ▸ (lv u).mp (k.live u ku) ▸ ku⟩
  rw [stays_rest g none, stays_rest ((goes_more fo g).on t _ next) (live_gone f fun n l => (lv n).mp l)]
  have wo : Works w (· = v) t.roll.has t.roll v := by unfold Works; rw [d]; exact ⟨full.1.mpr on, .inl there, left⟩
  have k : (t.roll.then_ w (· = v) t.roll.has v).kept m ↔ t.roll.kept m ∧ (w.by_ m = q → w.knows v m) := by
    unfold Roll.then_; rw [ite_eq_left wo]; unfold Roll.with_; rw [d]
  show (_ ∨ _) ↔ _
  rw [← k]
  constructor
  · rintro (a | ⟨_, e, x, a⟩)
    · exact a _ ((ends _).mpr rfl)
    · exact (ends e).mp x ▸ a
  · exact fun a => .inl fun e x => (ends e).mp x ▸ a
/-- **An act that says it is older, by somebody who is out, does not count** (RIGHTS-6). -/
theorem late_act (few : Few A) (ground : Grounded w A) (h : Shows w A first L) {v : S} {q : Who} (aft : ∀ n, A n → w.after v n) (on : L (w.by_ v)) (d : w.does v = .out q)
    (there : L q) (left : ∃ o, o ≠ q ∧ L o) {m : S} (his : w.by_ m = q) (unheard : ¬ w.knows v m) : ¬ Stays w (Both A (· = v)) first m := fun s =>
  unheard (((removal_keeps few ground h aft on d there left m).mp s).2 his)
end Ecrdt.Equal
