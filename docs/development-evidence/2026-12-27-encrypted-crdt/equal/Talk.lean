import Later
/-! What one more change does that knows of everything there is. Everything that an ordinary person sees is of this kind. -/
namespace Ecrdt.Equal
variable {S : Type} {w : Signed S} {A F : S → Prop}

/-- What a change does to a list: whoever is on it may do anything, and nobody else may do anything. The last one cannot be put out. -/
def Plain (w : Signed S) (v : S) (L : Who → Prop) (p : Who) : Prop := match w.does v with
  | .in_ q => L p ∨ L (w.by_ v) ∧ p = q
  | .out q => L p ∧ ¬ (L (w.by_ v) ∧ p = q ∧ ∃ o, o ≠ q ∧ L o)
  | _ => L p

theorem comes_stop {t : Point S} (stop : ∀ K, ¬ Next w A t K) (e : Roll S) : Comes w A t e ↔ Ends w t.roll (Live w A t) e :=
  ⟨fun ⟨_, g, _, x⟩ => by have := g.stops stop; subst this; exact x, fun x => ⟨t, .here, stop, x⟩⟩
/-- What is fixed next, once nothing more could be fixed without `F`, has something of `F` in it. -/
theorem first_new (few : Few A) (fo : Follows w A F) {t : Point S} (stop : ∀ K, ¬ Next w A t K) {K : S → Prop} (h : First w (Both A F) t K) : ∃ n, K n ∧ F n :=
  Classical.byContradiction fun no =>
    let ⟨K', k⟩ := exists_next few (first_back fo h fun n kn => (h.live n kn).here.resolve_right fun f => no ⟨n, kn, f⟩); stop K' k
/-- And so all of `A` that can still matter. -/
theorem first_all (few : Few A) (fo : Follows w A F) {t : Point S} (stop : ∀ K, ¬ Next w A t K) {K : S → Prop} (h : First w (Both A F) t K) : ∀ n, Live w A t n → K n := by
  obtain ⟨v, kv, fv⟩ := first_new few fo stop h
  intro n l
  refine Classical.byContradiction fun no => ?_
  have a := fo n v l.here fv
  rcases h.before v n kv (live_more l) no with b | b
  · exact a.2 b.1
  · exact b.2.1 a.1

theorem goes_done {first : Who → Prop} {t : Point S} (g : Goes w A (start w first) t) : ∀ n, t.done n → A n := by
  induction g with | here => exact fun _ h => h.elim | on u K _ next ih => exact fun n d => d.elim (ih n) fun k => (next.live n k).here
theorem then_plain {G : S → Prop} {asked : Who → Prop} {r : Roll S} {v : S} (one : ∀ l, w.does v ≠ .these l) (full : Full w r v) (p : Who) : (r.then_ w G asked v).has p ↔ Plain w v r.has p := by
  unfold Roll.then_ Plain
  cases d : w.does v with
  | in_ q =>
    have e : Works w G asked r v ↔ r.has (w.by_ v) := by unfold Works; rw [d]; exact ⟨fun h => full.1.mp h.1, fun h => ⟨full.1.mpr h, full.2 q⟩⟩
    by_cases h : r.has (w.by_ v)
    · rw [ite_eq_left (e.mpr h)]; simp only [Roll.with_, d, h, true_and]; exact Or.comm
    · rw [ite_eq_right fun x => h (e.mp x)]; simp only [h, false_and, or_false]
  | out q =>
    by_cases h : Works w G asked r v
    · rw [ite_eq_left h]; unfold Works at h; rw [d] at h
      have h1 := full.1.mp h.1; have h2 := h.2.2
      simp only [Roll.with_, d, h1, h2, true_and, and_true]; exact And.comm
    · rw [ite_eq_right h]
      refine ⟨fun hp => ⟨hp, ?_⟩, And.left⟩
      rintro ⟨h1, rfl, h2⟩
      exact h (by unfold Works; rw [d]; exact ⟨full.1.mpr h1, .inl hp, h2⟩)
  | these l => exact absurd d (one l)
  | nothing => have : ¬ Works w G asked r v := by unfold Works; rw [d]; exact id
               rw [ite_eq_right this]
/-- **What one more change does.** Whoever made it had heard of everything. Then every possible list becomes what this change makes of it, and nothing else happens. -/
theorem talk (few : Few A) {first : Who → Prop} {v : S} (one : ∀ l, w.does v ≠ .these l) (aft : ∀ n, A n → w.after v n) (X : Who → Prop) :
    Lists w (Both A (· = v)) first X ↔ ∃ Y, Lists w A first Y ∧ ∀ p, X p ↔ Plain w v Y p := by
  classical
  obtain ⟨t, g, stop⟩ := exists_last (w := w) few (start w first)
  have fo : Follows w A (· = v) := fun n m a e => e ▸ aft n a
  have full : Full w t.roll v := goes_full (fun n a => (aft n a).1) (start_full first v) g
  rw [lists_from (goes_more fo g) X]
  have right : (∃ Y, Lists w A first Y ∧ ∀ p, X p ↔ Plain w v Y p) ↔ ∃ e, Ends w t.roll (Live w A t) e ∧ ∀ p, X p ↔ Plain w v e.has p := by
    constructor
    · rintro ⟨Y, h, hx⟩
      obtain ⟨e, c, hy⟩ := (lists_from g Y).mp h
      have : e.has = Y := funext fun p => propext (hy p)
      exact ⟨e, (comes_stop stop e).mp c, this ▸ hx⟩
    · rintro ⟨e, x, hx⟩; exact ⟨e.has, (lists_from g _).mpr ⟨e, (comes_stop stop e).mpr x, fun _ => .rfl⟩, hx⟩
  rw [right]
  have na : ¬ A v := fun a => (aft v a).2 (w.self v)
  by_cases lv : Live w (Both A (· = v)) t v
  · -- the rest and then `v`
    have all : ∀ n, Live w (Both A (· = v)) t n ↔ Live w A t n ∨ n = v := fun n =>
      ⟨fun l => l.here.imp (live_back fo.no l) id, fun h => h.elim live_more fun e => e ▸ lv⟩
    have apart : ∀ n, Live w A t n → ¬ n = v := fun n l e => na (e ▸ l.here)
    have after' : ∀ r u, Live w A t r → u = v → w.after u r := fun r u l e => e ▸ aft r l.here
    rw [comes_whole fun K k n l => (all n).mp l |>.elim (first_all few fo stop k n) fun e => by obtain ⟨u, ku, fu⟩ := first_new few fo stop k; exact e.trans fu.symm ▸ ku]
    have ends : ∀ e, Ends w t.roll (Live w (Both A (· = v)) t) e ↔ ∃ e0, Ends w t.roll (Live w A t) e0 ∧ e = e0.then_ w (Live w (Both A (· = v)) t) t.roll.has v := by
      intro e
      have single : ∀ b, Reads w (· = v) b → b = [v] := by
        intro b h
        cases b with
        | nil => exact absurd ((h.all v).mpr rfl) (by simp)
        | cons a b =>
          have ea := (h.all a).mp (.head _); subst ea
          cases b with
          | nil => rfl
          | cons c b => have := (h.all c).mp (.tail _ (.head _)); subst this; exact absurd (.head _) (List.nodup_cons.mp h.once).1
      constructor
      · rintro ⟨o, h, rfl⟩
        obtain ⟨a, b, rfl, ha, hb⟩ := split_order all apart after' h
        rw [single b hb, List.foldl_append, read_same all fun n mn u e k => (aft n ((ha.all n).mp mn).here).2 (e ▸ k)]
        exact ⟨_, ⟨a, ha, rfl⟩, rfl⟩
      · rintro ⟨_, ⟨a, ha, rfl⟩, rfl⟩
        refine ⟨a ++ [v], join_order all apart after' ha ⟨by simp, by simp, by simp⟩, ?_⟩
        rw [List.foldl_append, read_same all fun n mn u e k => (aft n ((ha.all n).mp mn).here).2 (e ▸ k)]; rfl
    have plain : ∀ e0, Ends w t.roll (Live w A t) e0 → ∀ p, (e0.then_ w (Live w (Both A (· = v)) t) t.roll.has v).has p ↔ Plain w v e0.has p := fun e0 x =>
      then_plain one (ends_full (fun n l => (aft n l.here).1) full x)
    constructor
    · rintro ⟨e, x, hx⟩; obtain ⟨e0, x0, rfl⟩ := (ends e).mp x; exact ⟨e0, x0, fun p => (hx p).symm.trans (plain e0 x0 p)⟩
    · rintro ⟨e0, x0, hx⟩; exact ⟨_, (ends _).mpr ⟨e0, x0, rfl⟩, fun p => (plain e0 x0 p).trans (hx p).symm⟩
  · -- `v` changes nothing
    have eq : Live w (Both A (· = v)) t = Live w A t := funext fun n => propext
      ⟨fun l => l.here.elim (live_back fo.no l) fun e => absurd (e ▸ l) lv, live_more⟩
    have stop' : ∀ K, ¬ Next w (Both A (· = v)) t K := fun K k => by
      obtain ⟨u, ku, fu⟩ := first_new few fo stop k.toFirst; exact lv (fu ▸ k.live u ku)
    have none : ∀ e, Ends w t.roll (Live w A t) e → ∀ p, Plain w v e.has p ↔ e.has p := by
      intro e x p
      have nb : w.does v ≠ .nothing → ¬ e.has (w.by_ v) := by
        intro d h
        refine lv ?_
        have new : ¬ t.done v := fun d => na (goes_done g v d)
        rcases ends_has x h with h | ⟨u, l, le⟩
        · exact .on v (.inr rfl) new d (full.1.mpr h)
        · exact .through v u (.inr rfl) new d (live_more l) le (aft u l.here).1
      unfold Plain
      cases d : w.does v with
      | in_ q => have := nb (by rw [d]; simp); simp only [this, false_and, or_false]
      | out q => have := nb (by rw [d]; simp); simp only [this, false_and, not_false_eq_true, and_true]
      | these l => exact .rfl
      | nothing => exact .rfl
    constructor
    · rintro ⟨e, c, hx⟩; have x := (comes_stop stop' e).mp c; rw [eq] at x; exact ⟨e, x, fun p => (hx p).symm.trans (none e x p).symm⟩
    · rintro ⟨e, x, hx⟩; exact ⟨e, (comes_stop stop' e).mpr (eq ▸ x), fun p => (none e x p).symm.trans (hx p).symm⟩
end Ecrdt.Equal
