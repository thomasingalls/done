import Keeps
/-! **How what is open is settled, and what two do who have not heard of each other.** -/
namespace Ecrdt.Equal
variable {S : Type} {w : Signed S} {A V : S → Prop} {first L : Who → Prop}

theorem same_list {X Y : Who → Prop} (h : ∀ p, X p ↔ Y p) : X = Y := funext fun p => propext (h p)

/-! ## Those who are on every list, and are as many as it takes, settle everything -/

section
variable {X C : List Who} {vs : List S} (few : Few A) (ground : Grounded w A) (cover : ∀ Y, Lists w A first Y → ∀ p, Y p → p ∈ C) (row : Row w A vs)
  (what : ∀ v ∈ vs, (∃ p ∈ X, w.does v = .in_ p) ∨ ∃ p, (p ∈ C ∧ p ∉ X) ∧ w.does v = .out p)
include few ground cover row what
/-- **E6.** Whatever is open, and however much. `D` are on every list that can come out, and as many as it takes, or `D` is the owner. They have heard everything, and each of them says of everybody
    whether they are in or out, all the same. Then that is the list, and nothing is open. (`C` names everybody who may be on it. An owner has to be on theirs, because nobody else can put them out.) -/
theorem settle {D : List Who} (nd : D.Nodup) (some : D ≠ []) (enough : w.takes ≤ D.length ∨ ∀ e, Comes w A (start w first) e → ∀ d ∈ D, e.owner d) (free : ∀ d ∈ D, Free w A first d) (dx : ∀ d ∈ D, d ∈ X)
    (own : ∀ e, Comes w A (start w first) e → ∀ p, e.owner p → p ∈ X) (by_ : ∀ v ∈ vs, w.by_ v ∈ D) (ins : ∀ p ∈ X, ∀ d ∈ D, ∃ v ∈ vs, w.by_ v = d ∧ w.does v = .in_ p)
    (outs : ∀ p ∈ C, p ∉ X → ∀ d ∈ D, ∃ v ∈ vs, w.by_ v = d ∧ w.does v = .out p) : Shows w (Both A (· ∈ vs)) first (· ∈ X) := by
  have res := agree (w := w) (first := first) (D := D) (In := (· ∈ X)) (Out := fun p => p ∈ C ∧ p ∉ X) few row nd some (enough.imp id .inl) (fun e c d m => free d m e.has ⟨e, c, fun _ => .rfl⟩) by_ what ins (fun p h => outs p h.1 h.2)
    (fun p i o => o.2 i) (fun d m o => o.2 (dx d m)) fun e c p o k => k.2 (own e c p o)
  have key : ∀ e, Comes w (Both A (· ∈ vs)) (start w first) e → ∀ p, e.has p ↔ p ∈ X := fun e c p => by
    obtain ⟨e0, c0, h⟩ := res e c
    rw [(h p).1]
    exact ⟨fun h => h.elim id fun ⟨h, no⟩ => Classical.byContradiction fun nx => no ⟨cover _ ⟨e0, c0, fun _ => .rfl⟩ p h, nx⟩, .inl⟩
  intro Y
  constructor
  · rintro ⟨e, c, hy⟩; exact fun p => (hy p).symm.trans (key e c p)
  · intro h; obtain ⟨e, c⟩ := exists_comes (few_both few (few_list vs)) (ground_row few ground row) (start w first); exact ⟨e, c, fun p => (key e c p).trans (h p).symm⟩
/-- **Where one is enough**, one who is on every list settles everything alone. -/
theorem alone (simple : w.Simple) {a : Who} (free : Free w A first a) (ax : a ∈ X) (by_ : ∀ v ∈ vs, w.by_ v = a) (ins : ∀ p ∈ X, ∃ v ∈ vs, w.does v = .in_ p) (outs : ∀ p ∈ C, p ∉ X → ∃ v ∈ vs, w.does v = .out p) :
    Shows w (Both A (· ∈ vs)) first (· ∈ X) :=
  settle few ground cover row what (D := [a]) (by simp) (by simp) (.inl simple.one) (by simpa using free) (by simpa using ax) (fun e c p o => absurd o (comes_nobody simple.nobody c p)) (by simpa using by_)
    (fun p m d md => let ⟨v, mv, dv⟩ := ins p m; ⟨v, mv, (by_ v mv).trans (List.mem_singleton.mp md).symm, dv⟩) fun p m nx d md => let ⟨v, mv, dv⟩ := outs p m nx; ⟨v, mv, (by_ v mv).trans (List.mem_singleton.mp md).symm, dv⟩
/-- **An owner settles everything alone**, however many it takes otherwise. -/
theorem owner_settles {o : Who} (own : ∀ e, Comes w A (start w first) e → ∀ p, e.owner p ↔ p = o) (ox : o ∈ X) (by_ : ∀ v ∈ vs, w.by_ v = o) (ins : ∀ p ∈ X, ∃ v ∈ vs, w.does v = .in_ p)
    (outs : ∀ p ∈ C, p ∉ X → ∃ v ∈ vs, w.does v = .out p) : Shows w (Both A (· ∈ vs)) first (· ∈ X) := by
  have on : ∀ e, Comes w A (start w first) e → e.has o := fun e c => by
    have ow := (own e c o).mpr rfl
    obtain ⟨t, g, _, x⟩ := c; exact ends_owned (goes_owned (start_owned first) (start_tidy first) g) (goes_tidy (start_tidy first) g) x o ow
  exact settle few ground cover row what (D := [o]) (by simp) (by simp) (.inr fun e c d m => (own e c d).mpr (List.mem_singleton.mp m)) (by rintro d m L ⟨e, c, h⟩; rw [List.mem_singleton.mp m]; exact (h o).mp (on e c))
    (by simpa using ox) (fun e c p h => (own e c p).mp h ▸ ox) (by simpa using by_)
    (fun p m d md => let ⟨v, mv, dv⟩ := ins p m; ⟨v, mv, (by_ v mv).trans (List.mem_singleton.mp md).symm, dv⟩) fun p m nx d md => let ⟨v, mv, dv⟩ := outs p m nx; ⟨v, mv, (by_ v mv).trans (List.mem_singleton.mp md).symm, dv⟩
end

/-! ## More than half settle everything together -/

theorem votes_read {G : S → Prop} {asked : Who → Prop} {l : List Who} {b : List S} (same : ∀ v ∈ b, w.does v = .these l) : ∀ r : Roll S, (∀ o, r.owner o → o ∈ l) →
    (r.has = (· ∈ l) ∨ ∃ v ∈ b, Works w G asked r v) → (b.foldl (Roll.then_ w G asked) r).has = (· ∈ l) ∧ (b.foldl (Roll.then_ w G asked) r).owner = r.owner := by
  induction b with
  | nil => exact fun r o h => ⟨h.resolve_right (by simp), rfl⟩
  | cons a b ih =>
    intro r ow h; rw [List.foldl_cons]
    have eff : ((r.says w a).with_ w G asked a).has = (· ∈ l) ∧ ((r.says w a).with_ w G asked a).owner = r.owner := by
      unfold Roll.with_; rw [same a (.head _)]; exact ⟨rfl, funext fun o => propext ⟨And.right, fun h => ⟨ow o h, h⟩⟩⟩
    have own : (r.then_ w G asked a).owner = r.owner := by unfold Roll.then_; split; exact eff.2; rfl
    rw [← own]
    refine ih (fun v m => same v (.tail _ m)) _ (own ▸ ow) ?_
    rcases h with h | ⟨v, m, wo⟩
    · left; unfold Roll.then_; split
      · exact eff.1
      · exact h
    · rcases List.mem_cons.mp m with rfl | m
      · left; unfold Roll.then_; rw [ite_eq_left wo]; exact eff.1
      · refine .inr ⟨v, m, ?_⟩
        unfold Works at wo ⊢; rw [same v (.tail _ m)] at wo ⊢; dsimp only at wo ⊢; rw [voices_owner own, own]; exact wo
theorem idle_read {G : S → Prop} {asked : Who → Prop} {l : List Who} {b : List S} (same : ∀ v ∈ b, w.does v = .these l) : ∀ r : Roll S, (∀ v ∈ b, ¬ Works w G asked r v) → b.foldl (Roll.then_ w G asked) r = r := by
  induction b with
  | nil => exact fun _ _ => rfl
  | cons a b ih =>
    intro r no; rw [List.foldl_cons, show Roll.then_ w G asked r a = r from (then_not (no a (.head _))).trans (says_list (same a (.head _)))]
    exact ih (fun v m => same v (.tail _ m)) r fun v m => no v (.tail _ m)
/-- **E6, more than half together.** Something is open, `t` is the point up to which everything is fixed, and those who managed there are asked. If more than half of them, and at
    least two, and as many as it takes, sign the same list, and the last of them had heard of the others, then that is the list, and nothing is open. An owner has to be on it, and is not counted if
    they have not signed it. So the others can go on when their owner has died. -/
theorem together (few : Few A) (fewV : Few V) (ground : Grounded w (Both A V)) {t : Point S} (g : Goes w A (start w first) t) (stop : ∀ K, ¬ Next w A t K) (open_ : ∃ n, Live w A t n)
    {l : List Who} (ne : l ≠ []) (own : ∀ e, Comes w A (start w first) e → ∀ o, e.owner o → o ∈ l) (votes : ∀ v, V v → w.does v = .these l ∧ t.roll.has (w.by_ v)) (fo : Follows w A V) {z : S} (last : V z)
    (heard : ∀ v, V v → w.knows z v) (most : ∀ e, Comes w A (start w first) e → Most (Voices e t.roll.has fun p => ∃ v, V v ∧ w.by_ v = p) fun p => ∃ v, V v ∧ w.by_ v = p) (many : Many w.takes t.roll.has fun p => t.roll.has p ∧ ∃ v, V v ∧ w.by_ v = p) :
    Shows w (Both A V) first (· ∈ l) := by
  classical
  have fewB := few_both few fewV
  have g' := goes_more fo g
  have full : ∀ v, V v → Full w t.roll v := fun v vv => goes_full (fun n a => (fo n v a vv).1) (start_full first v) g
  have na : ∀ v, V v → ¬ A v := fun v vv a => (fo v v a vv).2 (w.self v)
  have live : ∀ n, Live w (Both A V) t n ↔ Live w A t n ∨ V n := fun n =>
    ⟨fun h => h.here.imp (live_back fo.no h) id, fun h => h.elim live_more fun v => .on n (.inr v) (fun d => na n v (goes_done g n d)) (by rw [(votes n v).1]; simp) ((full n v).1.mpr (votes n v).2)⟩
  have split : ∀ {K : S → Prop}, (∀ n, K n → Live w (Both A V) t n) → (∀ n, Live w A t n → K n) → (∀ n, K n ↔ Live w A t n ∨ (K n ∧ V n)) := fun {K} sub sup n =>
    ⟨fun kn => ((live n).mp (sub n kn)).imp id fun v => ⟨kn, v⟩, fun h => h.elim (sup n) And.left⟩
  have apart : ∀ {K : S → Prop} n, Live w A t n → ¬ (K n ∧ V n) := fun n r kv => na n kv.2 r.here
  have aft : ∀ {K : S → Prop} r v, Live w A t r → (K v ∧ V v) → w.after v r := fun r v lr kv => fo r v lr.here kv.2
  have before : ∀ {K : S → Prop} {a : List S}, (∀ n, K n ↔ Live w A t n ∨ (K n ∧ V n)) → Reads w (Live w A t) a → Ends w t.roll (Live w A t) (a.foldl (Roll.then_ w K t.roll.has) t.roll) := fun all ha =>
    ⟨_, ha, read_same all (fun n m v kv => (fo n v ((ha.all n).mp m).here kv.2).2) _⟩
  -- in every order the votes carry, and then that is the list, or they do nothing
  have either : ∀ {K : S → Prop} {a b : List S}, (∀ n, K n ↔ Live w A t n ∨ (K n ∧ V n)) → Reads w (Live w A t) a → Reads w (fun n => K n ∧ V n) b →
      let r := a.foldl (Roll.then_ w K t.roll.has) t.roll; let e := b.foldl (Roll.then_ w K t.roll.has) r; (e.has = (· ∈ l) ∧ ∀ o, e.owner o → o ∈ l) ∨ e = r := by
    intro K a b all ha hb r e
    have ow := own _ ⟨t, g, stop, before all ha⟩
    by_cases h : ∃ v ∈ b, Works w K t.roll.has r v
    · have := votes_read (fun u m => (votes u ((hb.all u).mp m).2).1) r ow (.inr h); exact .inl ⟨this.1, fun o x => ow o (this.2 ▸ x)⟩
    · exact .inr (idle_read (fun u m => (votes u ((hb.all u).mp m).2).1) r fun v m wo => h ⟨v, m, wo⟩)
  have must : ∀ {K : S → Prop}, First w (Both A V) t K → ∀ e, Ends w t.roll K e → e.has = (· ∈ l) ∧ ∀ o, e.owner o → o ∈ l := by
    intro K k
    have all := split k.live (first_all few fo stop k)
    by_cases h : ∃ e, Ends w t.roll K e ∧ e.has = (· ∈ l) ∧ ∀ o, e.owner o → o ∈ l
    · obtain ⟨d, x, h1, h2⟩ := h
      exact fun e y => ⟨(same_list fun p => (k.same e d y x p).1).trans h1, fun o p => h2 o ((k.same e d y x o).2.mp p)⟩
    refine absurd (?_ : ∃ K', Next w A t K') fun ⟨K', k'⟩ => stop K' k'
    obtain ⟨_, o, ho, _⟩ := k.can
    obtain ⟨a0, b, _, h0, hb⟩ := split_order all apart aft ho
    have ends : ∀ {a}, Reads w (Live w A t) a → ∃ e, Ends w t.roll K e ∧ e = a.foldl (Roll.then_ w (Live w A t) t.roll.has) t.roll := by
      intro a ha
      have x : Ends w t.roll K ((a ++ b).foldl (Roll.then_ w K t.roll.has) t.roll) := ⟨a ++ b, join_order all apart aft ha hb, rfl⟩
      refine ⟨_, x, ?_⟩
      rw [List.foldl_append] at x ⊢
      rcases either all ha hb with y | y
      · exact absurd ⟨_, x, y⟩ h
      · exact y.trans (read_same all (fun n m v kv => (fo n v ((ha.all n).mp m).here kv.2).2) _)
    have f : First w A t (Live w A t) := by
      refine ⟨open_, fun _ h => h, fun _ _ _ h nh => absurd h nh, ⟨_, a0, h0, rfl⟩, ?_⟩
      rintro e e' ⟨a, ha, rfl⟩ ⟨a', ha', rfl⟩ p
      obtain ⟨d, x, ed⟩ := ends ha; obtain ⟨d', x', ed'⟩ := ends ha'
      rw [← ed, ← ed']; exact k.same d d' x x' p
    exact exists_next few f
  -- once anything more is fixed nothing is left but the same votes
  have rest : ∀ {u}, Goes w (Both A V) t u → u = t ∨ u.roll.has = (· ∈ l) ∧ (∀ o, u.roll.owner o → o ∈ l) ∧ ∀ n, Live w (Both A V) u n → V n := by
    intro u h; induction h with
    | here => exact .inl rfl
    | on u K _ k ih =>
      obtain ⟨e, x⟩ := k.can
      have hh := same_list (k.toFirst.has x); have oo := k.toFirst.owner x
      rcases ih with rfl | ⟨h1, h2, h3⟩
      · have c := must k.toFirst e x
        exact .inr ⟨hh.trans c.1, fun o h => c.2 o ((oo o).mp h), fun n h => ((live n).mp (live_less k.live k.can h)).resolve_left fun a => h.new (.inr (first_all few fo stop k.toFirst n a))⟩
      · obtain ⟨o, ho, rfl⟩ := x
        have c := votes_read (G := K) (asked := u.roll.has) (fun v m => (votes v (h3 v (k.live v ((ho.all v).mp m)))).1) u.roll h2 (.inl h1)
        exact .inr ⟨hh.trans c.1, fun o h => h2 o (c.2 ▸ (oo o).mp h), fun n h => h3 n (live_less k.live k.can h)⟩
  have fin : ∀ e, Comes w (Both A V) t e → e.has = (· ∈ l) := by
    rintro e ⟨u, h, _, x⟩
    rcases rest h with rfl | ⟨h1, h2, h3⟩
    · obtain ⟨o, ho, rfl⟩ := x
      have all := split (fun _ h => h) fun _ => live_more
      obtain ⟨a, b, rfl, ha, hb⟩ := split_order all apart aft ho
      rw [List.foldl_append]
      have c := (⟨u, g, stop, before all ha⟩ : Comes w A (start w first) _)
      refine (votes_read (fun v m => (votes v ((hb.all v).mp m).2).1) _ (own _ c) (.inr ⟨z, (hb.all z).mpr ⟨(live z).mpr (.inr last), last⟩, ?_⟩)).1
      have sig : ∀ p, (∃ v, V v ∧ w.by_ v = p) → ∃ v, Live w (Both A V) u v ∧ w.by_ v = p ∧ w.does v = .these l ∧ w.knows z v := fun p ⟨v, vv, b⟩ => ⟨v, (live v).mpr (.inr vv), b, (votes v vv).1, heard v vv⟩
      unfold Works; rw [(votes z last).1]
      exact ⟨ne, (most _ c).speak (ends_single (goes_single (start_single first) g) (before all ha)) fun p _ => sig p, many.mono fun p h => ⟨h.1, sig p h.2⟩, fun p x => .inl (own _ c p x)⟩
    · obtain ⟨o, ho, rfl⟩ := x
      exact (votes_read (fun v m => (votes v (h3 v ((ho.all v).mp m))).1) u.roll h2 (.inl h1)).1
  intro X
  rw [lists_from g' X]
  constructor
  · rintro ⟨e, c, hx⟩; exact fun p => (hx p).symm.trans (by rw [fin e c])
  · intro h; obtain ⟨e, c⟩ := exists_comes fewB ground t; exact ⟨e, c, fun p => by rw [fin e c]; exact (h p).symm⟩

/-! ## One lets somebody in while another, who has not heard, puts them out -/

section
variable {z d : S} {b : Who} (dz : w.does z = .in_ b) (dd : w.does d = .out b) (on : L (w.by_ d)) (other : w.by_ d ≠ b) (there : L b) (unheard : ¬ w.knows z d)
section
include dz dd
theorem out_stay {G : S → Prop} {asked : Who → Prop} (o : List S) (sub : ∀ n ∈ o, n = z ∨ n = d) : ∀ r : Roll S, r.has = (fun p => L p ∧ p ≠ b) → ¬ r.clear b z →
    (o.foldl (Roll.then_ w G asked) r).has = (fun p => L p ∧ p ≠ b) ∧ ¬ (o.foldl (Roll.then_ w G asked) r).clear b z := by
  induction o with
  | nil => exact fun r h1 h2 => ⟨h1, h2⟩
  | cons a o ih =>
    intro r h1 h2
    have : (r.then_ w G asked a).has = (fun p => L p ∧ p ≠ b) ∧ ¬ (r.then_ w G asked a).clear b z := by
      unfold Roll.then_; split
      · rename_i wo
        rcases sub a (.head _) with rfl | rfl
        · unfold Works May at wo; rw [dz] at wo; exact absurd wo.1.2 h2
        · unfold Roll.with_; rw [dd]; exact ⟨funext fun p => by simp only [Roll.says, h1]; exact propext ⟨And.right, fun h => ⟨h.2, h⟩⟩, fun h => h2 h.1⟩
      · exact ⟨h1, h2⟩
    rw [List.foldl_cons]; exact ih (fun n m => sub n (.tail _ m)) _ this.1 this.2
end
variable (simple : w.Simple)
include dz dd on other there unheard simple
open Classical in
theorem out_read {G : S → Prop} {asked : Who → Prop} (o : List S) (sub : ∀ n ∈ o, n = z ∨ n = d) : ∀ r : Roll S, (∀ p, ¬ r.owner p) → r.has = L → r.may d →
    if d ∈ o then (o.foldl (Roll.then_ w G asked) r).has = (fun p => L p ∧ p ≠ b) ∧ ¬ (o.foldl (Roll.then_ w G asked) r).clear b z
      else (o.foldl (Roll.then_ w G asked) r).has = L ∧ (o.foldl (Roll.then_ w G asked) r).may d := by
  induction o with
  | nil => intro r _ h1 h2; rw [ite_eq_right (by simp)]; exact ⟨h1, h2⟩
  | cons a o ih =>
    intro r ow h1 h2
    rw [List.foldl_cons]
    rcases sub a (.head _) with rfl | rfl
    · have keep : (r.then_ w G asked a).has = L ∧ (r.then_ w G asked a).may d := by
        unfold Roll.then_; split
        · unfold Roll.with_; rw [dz]; exact ⟨funext fun p => propext ⟨fun h => h.elim (fun e => e ▸ there) fun h => h1 ▸ h, fun h => .inr (show r.has p from h1 ▸ h)⟩, .inr h2⟩
        · exact ⟨h1, h2⟩
      have ne : d ≠ a := fun e => unheard (e ▸ w.self d)
      have := ih (fun n m => sub n (.tail _ m)) _ (then_nobody ow) keep.1 keep.2
      simpa only [List.mem_cons, ne, false_or] using this
    · have go : (r.then_ w G asked a).has = (fun p => L p ∧ p ≠ b) ∧ ¬ (r.then_ w G asked a).clear b z := by
        unfold Roll.then_
        rw [ite_eq_left (show Works w G asked r a by unfold Works May; rw [dd]; exact ⟨⟨h2, .inl (h1 ▸ there), ⟨w.by_ a, other, h1 ▸ on⟩, fun o => absurd o (ow _)⟩, .inr (enough_one simple.one _ _)⟩)]
        unfold Roll.with_; rw [dd]
        exact ⟨funext fun p => by simp only [Roll.says, h1]; exact propext And.comm, fun h => (h.2 rfl).elim unheard fun x => by have := x.2.1; rw [dz] at this; cases this⟩
      rw [ite_eq_left (List.mem_cons_self ..)]
      exact out_stay dz dd o (fun n m => sub n (.tail _ m)) _ go.1 go.2
/-- **Out goes before in** (E4, RIGHTS-39). Alice says that Bob stays, and Carol, who has not heard of that, puts him out. He is out, whichever came first, until somebody who knows
    both lets him in (`lets_in`). -/
theorem out_wins (few : Few A) (ground : Grounded w A) (h : Shows w A first L) (az : ∀ n, A n → w.after z n) (ad : ∀ n, A n → w.after d n) :
    Shows w (Both A fun n => n = z ∨ n = d) first fun p => L p ∧ p ≠ b := by
  classical
  let F : S → Prop := fun n => n = z ∨ n = d
  have ne : z ≠ d := fun e => unheard (e ▸ w.self z)
  have fo : Follows w A F := fun n m a f => f.elim (fun e => e ▸ az n a) fun e => e ▸ ad n a
  have fewF : Few F := ⟨[z, d], fun n f => by simpa using f⟩
  have groundF : Grounded w F := ⟨fun n => if n = d then 1 else 0, by
    rintro n m (rfl | rfl) (rfl | rfl) a
    · exact absurd a.1 a.2
    · exact absurd a.1 unheard
    · simp [ne]
    · exact absurd a.1 a.2⟩
  -- until `d` is read the list is `L`, and from then on Bob is out
  have inv : ∀ {u}, Goes w F (start w L) u → (u.roll.has = L ∧ u.roll.may d ∧ ¬ u.done d) ∨ (u.roll.has = (fun p => L p ∧ p ≠ b) ∧ ¬ u.roll.clear b z ∧ u.done d) := by
    intro u g; induction g with
    | here => exact .inl ⟨rfl, on, id⟩
    | on u K g k ih =>
      have ow := goes_nobody (start_nobody simple.nobody L) g
      have sub : ∀ {o}, Reads w K o → ∀ n ∈ o, n = z ∨ n = d := fun ho n m => (k.live n ((ho.all n).mp m)).here
      obtain ⟨e, o, ho, he⟩ := k.can
      have hx := same_list (k.toFirst.has ⟨o, ho, he⟩)
      rcases ih with ⟨h1, h2, h3⟩ | ⟨h1, h2, h3⟩
      · have read := fun {o} (ho : Reads w K o) => (out_read (G := K) dz dd on other there unheard simple (asked := u.roll.has) o (sub ho) u.roll) ow h1 h2
        by_cases kd : K d
        · refine .inr ⟨?_, fun c => ?_, .inr kd⟩
          · have := read ho; rw [ite_eq_left ((ho.all d).mpr kd), ← he] at this; exact hx.trans this.1
          · have := read ho; rw [ite_eq_left ((ho.all d).mpr kd), ← he] at this; exact this.2 (c e ⟨o, ho, he⟩)
        · refine .inl ⟨?_, .inl ?_, fun d => d.elim h3 kd⟩
          · have := read ho; rw [ite_eq_right (fun m => kd ((ho.all d).mp m)), ← he] at this; exact hx.trans this.1
          · rintro _ ⟨o, ho, rfl⟩; have := read ho; rw [ite_eq_right (fun m => kd ((ho.all d).mp m))] at this; exact this.2
      · have kd : ¬ K d := fun kd => (k.live d kd).new h3
        have := out_stay (G := K) (asked := u.roll.has) dz dd o (sub ho) u.roll h1 h2
        exact .inr ⟨hx.trans (he ▸ this.1), fun c => this.2 (he ▸ c e ⟨o, ho, he⟩), .inl h3⟩
  have fin : ∀ e, Comes w F (start w L) e → e.has = fun p => L p ∧ p ≠ b := by
    rintro e ⟨u, g, _, o, ho, rfl⟩
    have sub : ∀ n ∈ o, n = z ∨ n = d := fun n m => ((ho.all n).mp m).here
    rcases inv g with ⟨h1, h2, h3⟩ | ⟨h1, h2, _⟩
    · have ld : Live w F u d := .on d (.inr rfl) h3 (by rw [dd]; simp) h2
      have := (out_read (G := Live w F u) dz dd on other there unheard simple (asked := u.roll.has) o sub u.roll) (goes_nobody (start_nobody simple.nobody L) g) h1 h2
      rw [ite_eq_left ((ho.all d).mpr ld)] at this; exact this.1
    · exact (out_stay dz dd o sub u.roll h1 h2).1
  intro X
  rw [today simple few fewF ground h fo X]
  constructor
  · rintro ⟨e, c, hx⟩; exact fun p => (hx p).symm.trans (by rw [fin e c])
  · intro h; obtain ⟨e, c⟩ := exists_comes fewF groundF (start w L); exact ⟨e, c, fun p => by rw [fin e c]; exact (h p).symm⟩
end
end Ecrdt.Equal
