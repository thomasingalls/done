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
  rcases h.before v n kv (live_more l) no with b | b | b
  · exact a.2 b.1
  · exact b.1.no fo.no (fun _ l => l.here) l.here fv
  · exact b.2.1 (.own _ _ a.1)

theorem goes_done {first : Who → Prop} {t : Point S} (g : Goes w A (start w first) t) : ∀ n, t.done n → A n := by
  induction g with | here => exact fun _ h => h.elim | on u K _ next ih => exact fun n d => d.elim (ih n) fun k => (next.live n k).here
/-- **Where one is enough and there is no owner**, a change by somebody who had heard everything does just what it says. -/
theorem then_plain {G : S → Prop} {asked : Who → Prop} {r : Roll S} {v : S} (simple : w.takes ≤ 1) (nobody : ∀ p, ¬ r.owner p) (one : ∀ l, w.does v ≠ .these l) (full : Full w r v) (p : Who) :
    (r.then_ w G asked v).has p ↔ Plain w v r.has p := by
  have en := enough_one simple r v
  unfold Roll.then_ Plain
  cases d : w.does v with
  | in_ q =>
    have e : Works w G asked r v ↔ r.has (w.by_ v) := by
      unfold Works May; rw [d]; exact ⟨fun h => full.1.mp h.1.1, fun h => ⟨⟨full.1.mpr h, full.2 q⟩, en⟩⟩
    by_cases h : r.has (w.by_ v)
    · rw [ite_eq_left (e.mpr h)]; simp only [Roll.with_, Roll.says, d, h, true_and]; exact Or.comm
    · rw [ite_eq_right fun x => h (e.mp x)]; simp only [Roll.says, h, false_and, or_false]
  | out q =>
    by_cases h : Works w G asked r v
    · rw [ite_eq_left h]; unfold Works May at h; rw [d] at h
      have h1 := full.1.mp h.1.1; have h2 := h.1.2.2.1
      simp only [Roll.with_, Roll.says, d, h1, h2, true_and, and_true]; exact And.comm
    · rw [ite_eq_right h]
      refine ⟨fun hp => ⟨hp, ?_⟩, And.left⟩
      rintro ⟨h1, rfl, h2⟩
      exact h (by unfold Works May; rw [d]; exact ⟨⟨full.1.mpr h1, .inl hp, h2, fun o => absurd o (nobody _)⟩, .inr en⟩)
  | these l => exact absurd d (one l)
  | hand q => have : ¬ Works w G asked r v := by unfold Works; unfold May; rw [d]; rintro ⟨_, _, _, _, o, _⟩; exact nobody _ o
              rw [ite_eq_right this]; exact .rfl
  | nothing => have : ¬ Works w G asked r v := by unfold Works; rw [d]; exact id
               rw [ite_eq_right this]; exact .rfl
/-- What a change does to the list, and to whose it is, does not depend on what is read together with it. -/
theorem then_same {G G' : S → Prop} {asked asked' : Who → Prop} {r : Roll S} {v : S} (owned : Owned r) (one : ∀ l, w.does v ≠ .these l) :
    (r.then_ w G asked v).has = (r.then_ w G' asked' v).has ∧ (r.then_ w G asked v).owner = (r.then_ w G' asked' v).owner := by
  have key : ∀ {G G' : S → Prop} {asked asked' : Who → Prop}, Works w G asked r v → ¬ Works w G' asked' r v → ((r.says w v).with_ w G asked v).has = r.has ∧ ((r.says w v).with_ w G asked v).owner = r.owner := by
    intro G G' asked asked' x no
    unfold Works May at x no; unfold Roll.with_
    cases d : w.does v with
    | in_ q => rw [d] at x no; exact absurd x no
    | out q =>
      rw [d] at x no
      have off : ¬ r.has q := fun h => no ⟨⟨x.1.1, .inl h, x.1.2.2⟩, x.2⟩
      exact ⟨funext fun p => propext ⟨And.right, fun h => ⟨fun e => off (e ▸ h), h⟩⟩, funext fun p => propext ⟨And.right, fun h => ⟨fun e => off (e ▸ owned p h), h⟩⟩⟩
    | these l => exact absurd d (one l)
    | hand q => rw [d] at x no; exact absurd x no
    | nothing => rw [d] at x; exact x.elim
  by_cases x : Works w G asked r v <;> by_cases y : Works w G' asked' r v
  · rw [then_works x, then_works y]; unfold Roll.with_; cases d : w.does v with | these l => exact absurd d (one l) | _ => exact ⟨rfl, rfl⟩
  · rw [then_works x, then_not y]; exact key x y
  · rw [then_not x, then_works y]; exact ⟨(key y x).1.symm, (key y x).2.symm⟩
  · rw [then_not x, then_not y]; exact ⟨rfl, rfl⟩
/-- Whoever has no say changes nothing. -/
theorem then_idle {G : S → Prop} {asked : Who → Prop} {r : Roll S} {v : S} (one : ∀ l, w.does v ≠ .these l) (off : w.does v ≠ .nothing → ¬ r.may v) : r.then_ w G asked v = r := by
  by_cases d : w.does v = .nothing
  · have nw : ¬ Works w G asked r v := by unfold Works; rw [d]; exact id
    rw [then_not nw]; unfold Roll.says Stands; rw [d]
    rw [show (fun m => m = v ∧ r.may v ∧ False ∨ r.said m ∧ ¬ (r.may v ∧ w.by_ m = w.by_ v ∧ w.knows v m ∧ Does.nothing.back (w.does m))) = r.said from
      funext fun m => propext ⟨fun h => h.elim (fun h => h.2.2.elim) And.left, fun h => .inr ⟨h, fun k => k.2.2.2⟩⟩, drops_none fun _ p e => by rw [d] at e; cases e]
  · have no := off d
    have nw : ¬ Works w G asked r v := by
      unfold Works; split
      · exact fun h => no h.1.1
      · exact fun h => no h.1.1
      · rename_i l d; exact absurd d (one l)
      · exact fun h => no h.1
      · exact id
    rw [then_not nw, says_not no]
/-- **What one more change does.** Whoever made it had heard of everything. Then what can come out is what this change makes of what could come out before, and nothing else happens. -/
theorem one_more (few : Few A) {first : Who → Prop} {v : S} (one : ∀ l, w.does v ≠ .these l) (aft : ∀ n, A n → w.after v n) (X : (Who → Prop) → (Who → Prop) → Prop) :
    (∃ e, Comes w (Both A (· = v)) (start w first) e ∧ X e.has e.owner) ↔
      ∃ e, Comes w A (start w first) e ∧ let d := e.then_ w (fun _ => False) e.has v; X d.has d.owner := by
  classical
  obtain ⟨t, g, stop⟩ := exists_last (w := w) few (start w first)
  have fo : Follows w A (· = v) := fun n m a e => e ▸ aft n a
  have full : Full w t.roll v := goes_full (fun n a => (aft n a).1) (start_full first v) g
  have owned : ∀ {e}, Ends w t.roll (Live w A t) e → Owned e := fun x => ends_owned (goes_owned (start_owned first) (start_tidy first) g) (goes_tidy (start_tidy first) g) x
  have from_ : ∀ {B : S → Prop}, Goes w B (start w first) t → ∀ Z : Roll S → Prop, (∃ e, Comes w B (start w first) e ∧ Z e) ↔ ∃ e, Comes w B t e ∧ Z e := fun g Z =>
    exists_congr fun e => and_congr_left fun _ => comes_from g e
  rw [from_ (goes_more fo g) fun e => X e.has e.owner, from_ g fun e => let d := e.then_ w (fun _ => False) e.has v; X d.has d.owner]
  have na : ¬ A v := fun a => (aft v a).2 (w.self v)
  by_cases lv : Live w (Both A (· = v)) t v
  · -- the rest and then `v`
    have all : ∀ n, Live w (Both A (· = v)) t n ↔ Live w A t n ∨ n = v := fun n =>
      ⟨fun l => l.here.imp (live_back fo.no l) id, fun h => h.elim live_more fun e => e ▸ lv⟩
    have apart : ∀ n, Live w A t n → ¬ n = v := fun n l e => na (e ▸ l.here)
    have after' : ∀ r u, Live w A t r → u = v → w.after u r := fun r u l e => e ▸ aft r l.here
    rw [comes_whole' (fun K k n l => (all n).mp l |>.elim (first_all few fo stop k n) fun e => by obtain ⟨u, ku, fu⟩ := first_new few fo stop k; exact e.trans fu.symm ▸ ku) X]
    have ends : ∀ e, Ends w t.roll (Live w (Both A (· = v)) t) e ↔ ∃ e0, Ends w t.roll (Live w A t) e0 ∧ e = e0.then_ w (Live w (Both A (· = v)) t) t.roll.has v := by
      intro e
      constructor
      · rintro ⟨o, h, rfl⟩
        obtain ⟨a, b, rfl, ha, hb⟩ := split_order all apart after' h
        rw [(reads_one b).mp hb, List.foldl_append, read_same all fun n mn u e k => (aft n ((ha.all n).mp mn).here).2 (e ▸ k)]
        exact ⟨_, ⟨a, ha, rfl⟩, rfl⟩
      · rintro ⟨_, ⟨a, ha, rfl⟩, rfl⟩
        refine ⟨a ++ [v], join_order all apart after' ha ((reads_one _).mpr rfl), ?_⟩
        rw [List.foldl_append, read_same all fun n mn u e k => (aft n ((ha.all n).mp mn).here).2 (e ▸ k)]; rfl
    constructor
    · rintro ⟨e, x, hx⟩; obtain ⟨e0, x0, rfl⟩ := (ends e).mp x
      have s := then_same (w := w) (G := Live w (Both A (· = v)) t) (G' := fun _ => False) (asked := t.roll.has) (asked' := e0.has) (owned x0) one
      exact ⟨e0, (comes_stop stop e0).mpr x0, by rw [s.1, s.2] at hx; exact hx⟩
    · rintro ⟨e0, c, hx⟩; have x0 := (comes_stop stop e0).mp c
      have s := then_same (w := w) (G := Live w (Both A (· = v)) t) (G' := fun _ => False) (asked := t.roll.has) (asked' := e0.has) (owned x0) one
      exact ⟨_, (ends _).mpr ⟨e0, x0, rfl⟩, by rw [s.1, s.2]; exact hx⟩
  · -- `v` changes nothing
    have eq : Live w (Both A (· = v)) t = Live w A t := funext fun n => propext
      ⟨fun l => l.here.elim (live_back fo.no l) fun e => absurd (e ▸ l) lv, live_more⟩
    have stop' : ∀ K, ¬ Next w (Both A (· = v)) t K := fun K k => by
      obtain ⟨u, ku, fu⟩ := first_new few fo stop k.toFirst; exact lv (fu ▸ k.live u ku)
    have none : ∀ e, Ends w t.roll (Live w A t) e → e.then_ w (fun _ => False) e.has v = e := by
      intro e x
      refine then_idle one fun d h => lv ?_
      have new : ¬ t.done v := fun d => na (goes_done g v d)
      rcases ends_may x h with h | ⟨u, l, le, k⟩
      · exact .on v (.inr rfl) new d h
      · exact .through v u (.inr rfl) new d (live_more l) le k
    refine exists_congr fun e => ?_
    rw [comes_stop stop', comes_stop stop, eq]
    exact and_congr_right fun x => by rw [none e x]
/-- **Where one is enough** every possible list becomes what this change makes of it. -/
theorem talk (simple : w.Simple) (few : Few A) {first : Who → Prop} {v : S} (one : ∀ l, w.does v ≠ .these l) (aft : ∀ n, A n → w.after v n) (X : Who → Prop) :
    Lists w (Both A (· = v)) first X ↔ ∃ Y, Lists w A first Y ∧ ∀ p, X p ↔ Plain w v Y p := by
  refine (one_more few one aft fun h _ => ∀ p, h p ↔ X p).trans ?_
  have plain : ∀ {e}, Comes w A (start w first) e → ∀ p, (e.then_ w (fun _ => False) e.has v).has p ↔ Plain w v e.has p := by
    rintro e ⟨t, g, _, x⟩
    exact then_plain simple.one (ends_nobody (goes_nobody (start_nobody simple.nobody first) g) x) one (ends_full (fun n l => (aft n l.here).1) (goes_full (fun n a => (aft n a).1) (start_full first v) g) x)
  constructor
  · rintro ⟨e, c, hx⟩; exact ⟨e.has, ⟨e, c, fun _ => .rfl⟩, fun p => (hx p).symm.trans (plain c p)⟩
  · rintro ⟨Y, ⟨e, c, hy⟩, hx⟩
    have : e.has = Y := funext fun p => propext (hy p)
    subst this; exact ⟨e, c, fun p => (plain c p).trans (hx p).symm⟩
end Ecrdt.Equal
