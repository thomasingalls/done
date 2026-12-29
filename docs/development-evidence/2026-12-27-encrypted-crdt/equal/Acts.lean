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
/-- **What an ending takes away is what its person did and nobody lets stand, and nothing else** (E3, RIGHTS-33). Not what others did, whoever let them in. So a removal keeps just what whoever removes somebody wants to keep: all that
    they had heard of, or part of it, or nothing. Where it takes several, something goes only if as many as it takes let it go (`Gone`). So whoever is the last to agree cannot throw out what the first had named. -/
theorem ending_keeps {own : Who → Prop} (few : Few A) (ground : Grounded w A) (h : Shown w A first L own) {v : S} {q : Who} (aft : ∀ n, A n → w.after v n) (on : L (w.by_ v)) (d : w.does v = .out q)
    (there : L q) (done : ∀ e, Comes w A (start w first) e → Works w (· = v) e.has e v) (m : S) :
    Stays w (Both A (· = v)) first m ↔ Stays w A first m ∧ (w.by_ m = q → ∀ e, Comes w A (start w first) e → ¬ Gone w e.has (e.says w v).said e v m) := by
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
  rw [fix_one, then_works wo]; unfold Roll.with_; rw [d]
  refine and_congr ⟨And.left, fun k => ⟨k, fun x => x.2.2.1 (by have := x.2.1; rw [d] at this; cases this; exact there)⟩⟩ (forall_congr' fun _ => ⟨fun k e x => ?_, fun k => k _ ((rest_comes g none).mpr rfl)⟩)
  rw [(rest_comes g none).mp x]; exact k
theorem removal_keeps (simple : w.Simple) (few : Few A) (ground : Grounded w A) (h : Shows w A first L) {v : S} {q : Who} (aft : ∀ n, A n → w.after v n) (on : L (w.by_ v)) (d : w.does v = .out q)
    (there : L q) (left : ∃ o, o ≠ q ∧ L o) (m : S) : Stays w (Both A (· = v)) first m ↔ Stays w A first m ∧ (w.by_ m = q → w.spares v m) := by
  have h' := (shown simple.nobody).mp h
  have wo : ∀ e, Comes w A (start w first) e → Works w (· = v) e.has e v := fun e c => by
    have hs := (h'.2 e c).1
    have full : Full w e v := by obtain ⟨t, g, _, x⟩ := c; exact ends_full (fun n l => (aft n l.here).1) (goes_full (fun n a => (aft n a).1) (start_full first v) g) x
    unfold Works May; rw [d]
    exact ⟨⟨full.1.mpr (hs ▸ on), .inl (hs ▸ there), hs ▸ left, fun o => absurd o (comes_nobody simple.nobody c _)⟩, .inr (enough_one simple.one _ _)⟩
  refine (ending_keeps few ground h' aft on d there wo m).trans (and_congr_right fun _ => forall_congr' fun b => ?_)
  exact ⟨fun k => have ⟨e, c⟩ := h'.1; Classical.not_not.mp fun n => k e c ((gone_one simple.one (b ▸ works_asked (wo e c) d)).mpr n), fun k e c => gone_not (b ▸ works_asked (wo e c) d) k⟩
/-- **An act that says it is older, by somebody who is out, does not count** (RIGHTS-6). -/
theorem late_act (simple : w.Simple) (few : Few A) (ground : Grounded w A) (h : Shows w A first L) {v : S} {q : Who} (aft : ∀ n, A n → w.after v n) (on : L (w.by_ v)) (d : w.does v = .out q)
    (there : L q) (left : ∃ o, o ≠ q ∧ L o) {m : S} (his : w.by_ m = q) (unheard : ¬ w.spares v m) : ¬ Stays w (Both A (· = v)) first m := fun s =>
  unheard (((removal_keeps simple few ground h aft on d there left m).mp s).2 his)
/-- **A list that more than half sign touches nothing of whoever had gone before.** Wherever it is read, what still counted of somebody who was not there counts as before. So nobody who signs has to think of Zoe, who left years ago. -/
theorem list_keeps {G : S → Prop} {asked : Who → Prop} {r : Roll S} {n m : S} {l : List Who} (d : w.does n = .these l) (gone : ¬ r.has (w.by_ m)) (k : r.kept m) : (r.then_ w G asked n).kept m := by
  have no : ¬ Drops w r n m := fun x => by have := x.2.1; rw [d] at this; cases this
  unfold Roll.then_; split
  · unfold Roll.with_; rw [d]; exact ⟨.inl ⟨k, no⟩, .inr (.inl gone)⟩
  · exact ⟨k, no⟩
/-- And of whoever is there and not on it just that goes which as many as it takes of those who signed it let go. -/
theorem list_ends {G : S → Prop} {asked : Who → Prop} {r : Roll S} {n m : S} {l : List Who} (d : w.does n = .these l) (works : Works w G asked r n) (there : r.has (w.by_ m)) (off : w.by_ m ∉ l) :
    (r.then_ w G asked n).kept m ↔ r.kept m ∧ ¬ Gone w asked (fun u => G u ∧ asked (w.by_ u)) r n m := by
  rw [then_works works, says_list d]; unfold Roll.with_; rw [d]
  exact ⟨fun ⟨a, b⟩ => ⟨a.elim id fun x => absurd x.1 off, b.elim (absurd · off) (·.elim (absurd there) id)⟩, fun ⟨a, b⟩ => ⟨.inl a, .inr (.inr b)⟩⟩
/-- **What nobody names goes, however many it takes** (RIGHTS-6). `n` is the word with which it is done that somebody is out. What this person did, and neither `n` names nor anybody who had said the same, does not count any more. So nobody can come
    a year later and say that something is older, if none of them had seen it. -/
theorem unnamed_goes {G : S → Prop} {asked : Who → Prop} {r : Roll S} {n m : S} {q : Who} (d : w.does n = .out q) (works : Works w G asked r n) (his : w.by_ m = q) (no : ∀ u, u = n ∨ r.said u → ¬ w.spares u m) :
    ¬ (r.then_ w G asked n).kept m := by
  have word := works_asked works d
  rw [then_works works]; unfold Roll.with_; rw [d]
  refine fun k => k.2 his ⟨fun _ => no n (.inl rfl), .inr ?_⟩
  rcases word with ⟨sn, ne⟩ | x
  rotate_left
  · exact .inl x
  unfold Works at works; rw [d] at works
  rcases works.2.resolve_left ne with o | ⟨yes, nd, all, en⟩
  · exact .inr (.inl ⟨sn, o, no n (.inl rfl)⟩)
  · refine .inr (.inr ⟨yes, nd, fun p mp => ?_, en⟩)
    rcases all p mp with e | ⟨u, s, b, du, k⟩
    · exact ⟨n, sn, e.symm, rfl, w.self n, no n (.inl rfl)⟩
    · exact ⟨u, .inr ⟨s, fun x => by have := x.2.2.2; rw [du, d] at this; exact this⟩, b, du, k, no u (.inr s)⟩
/-- The same for a list, of whoever is there and not on it. -/
theorem unnamed_ends {G : S → Prop} {asked : Who → Prop} {r : Roll S} {n m : S} {l : List Who} (d : w.does n = .these l) (works : Works w G asked r n) (gn : G n) (there : r.has (w.by_ m)) (off : w.by_ m ∉ l) (no : ∀ u, G u → ¬ w.spares u m) :
    ¬ (r.then_ w G asked n).kept m := fun k => by
  refine ((list_ends d works there off).mp k).2 ⟨fun _ => no n gn, .inr (.inr (.inr ?_))⟩
  unfold Works at works; rw [d] at works
  obtain ⟨yes, nd, all, en⟩ := works.2.2.1
  exact ⟨yes, nd, fun p mp => let ⟨a, u, gu, b, du, k⟩ := all p mp; ⟨u, ⟨gu, b ▸ a⟩, b, du.trans d.symm, k, no u gu⟩, en⟩
end Ecrdt.Equal
