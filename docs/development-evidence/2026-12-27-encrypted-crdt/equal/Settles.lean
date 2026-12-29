import Keeps
/-! **How what is open is settled, and what two do who have not heard of each other.** -/
namespace Ecrdt.Equal
variable {S : Type} {w : Signed S} {A V : S → Prop} {first L : Who → Prop}

theorem few_both (a : Few A) (b : Few V) : Few (Both A V) := by
  obtain ⟨l, h⟩ := a; obtain ⟨m, k⟩ := b; exact ⟨l ++ m, fun n h' => List.mem_append.mpr (h'.imp (h n) (k n))⟩
theorem few_one (v : S) : Few (· = v) := ⟨[v], fun n e => by simp [e]⟩
theorem same_list {X Y : Who → Prop} (h : ∀ p, X p ↔ Y p) : X = Y := funext fun p => propext (h p)

/-! ## Somebody who is on every list settles everything alone -/

/-- These are said one after the other, each by somebody who had heard everything before it. -/
def Row (w : Signed S) : (S → Prop) → List S → Prop
  | _, [] => True
  | A, v :: vs => (∀ n, A n → w.after v n) ∧ Row w (Both A (· = v)) vs
def With (A : S → Prop) : List S → S → Prop
  | [] => A
  | v :: vs => With (Both A (· = v)) vs
theorem row (vs : List S) (one : ∀ v ∈ vs, ∀ l, w.does v ≠ .these l) : ∀ {A}, Few A → Row w A vs → ∀ X, Lists w (With A vs) first X ↔ ∃ Y, Lists w A first Y ∧ X = vs.foldl (fun L v => Plain w v L) Y := by
  induction vs with
  | nil => exact fun _ _ X => ⟨fun h => ⟨X, h, rfl⟩, fun ⟨_, h, e⟩ => e ▸ h⟩
  | cons v vs ih =>
    intro A few r X
    show Lists w (With (Both A (· = v)) vs) first X ↔ _
    rw [ih (fun u m => one u (.tail _ m)) (few_both few (few_one v)) r.2 X]
    constructor
    · rintro ⟨Y, h, e⟩; obtain ⟨Z, z, hy⟩ := (talk few (one v (.head _)) r.1 Y).mp h; exact ⟨Z, z, by rw [e, same_list hy]; rfl⟩
    · rintro ⟨Z, z, e⟩; exact ⟨_, (talk few (one v (.head _)) r.1 _).mpr ⟨Z, z, fun _ => .rfl⟩, e⟩
theorem outs (a : Who) : ∀ (vs : List S) (D : List Who), vs.map w.does = D.map .out → (∀ v ∈ vs, w.by_ v = a) → a ∉ D → ∀ Y : Who → Prop, Y a →
    vs.foldl (fun L v => Plain w v L) Y = fun p => Y p ∧ p ∉ D
  | [], [], _, _, _, Y, _ => by simp
  | v :: vs, q :: D, e, b, na, Y, ya => by
    simp only [List.map_cons, List.cons.injEq] at e
    simp only [List.mem_cons, not_or] at na
    have bv := b v (.head _)
    have : Plain w v Y = fun p => Y p ∧ p ≠ q := funext fun p => by unfold Plain; rw [e.1]; simp only [bv, ya, true_and, show (∃ o, o ≠ q ∧ Y o) from ⟨a, na.1, ya⟩, and_true]
    rw [List.foldl_cons, this, outs a vs D e.2 (fun u m => b u (.tail _ m)) na.2 _ ⟨ya, na.1⟩]
    funext p; simp only [List.mem_cons, not_or, and_assoc]
theorem ins (a : Who) : ∀ (vs : List S) (D : List Who), vs.map w.does = D.map .in_ → (∀ v ∈ vs, w.by_ v = a) → ∀ Y : Who → Prop, Y a →
    vs.foldl (fun L v => Plain w v L) Y = fun p => Y p ∨ p ∈ D
  | [], [], _, _, Y, _ => by simp
  | v :: vs, q :: D, e, b, Y, ya => by
    simp only [List.map_cons, List.cons.injEq] at e
    have bv := b v (.head _)
    have : Plain w v Y = fun p => Y p ∨ p = q := funext fun p => by unfold Plain; rw [e.1]; simp only [bv, ya, true_and]
    rw [List.foldl_cons, this, ins a vs D e.2 (fun u m => b u (.tail _ m)) _ (.inl ya)]
    funext p; simp only [List.mem_cons, or_assoc]
/-- **E6, one alone.** Whatever is open, and however much: whoever is on every list, and has heard everything, says of everybody else whether they are in or out. Then that is the list,
    and nothing is open. (`C` names everybody who may be on it. Those who go are named first.) -/
theorem alone (few : Few A) (ground : Grounded w A) {a : Who} (free : Free w A first a) {X C : List Who} (ax : a ∈ X) (cover : ∀ Y, Lists w A first Y → ∀ p, Y p → p ∈ C)
    {us vs : List S} (by_u : ∀ v ∈ us, w.by_ v = a) (by_v : ∀ v ∈ vs, w.by_ v = a) (du : us.map w.does = (C.filter (· ∉ X)).map .out) (dv : vs.map w.does = X.map .in_)
    (r : Row w A (us ++ vs)) : Shows w (With A (us ++ vs)) first (· ∈ X) := fun Z => by
  have one : ∀ v ∈ us ++ vs, ∀ l, w.does v ≠ .these l := by
    intro v m l e
    rcases List.mem_append.mp m with m | m
    · have := List.mem_map_of_mem (f := w.does) m; rw [du] at this; obtain ⟨_, _, h⟩ := List.mem_map.mp this; rw [e] at h; cases h
    · have := List.mem_map_of_mem (f := w.does) m; rw [dv] at this; obtain ⟨_, _, h⟩ := List.mem_map.mp this; rw [e] at h; cases h
  have fold : ∀ Y, Lists w A first Y → (us ++ vs).foldl (fun L v => Plain w v L) Y = (· ∈ X) := by
    intro Y y
    rw [List.foldl_append, outs a us _ du by_u (by simp [ax]) Y (free Y y), ins a vs X dv by_v _ ⟨free Y y, by simp [ax]⟩]
    funext p; refine propext ⟨fun h => h.elim (fun ⟨yp, no⟩ => ?_) id, .inr⟩
    simp only [List.mem_filter, decide_eq_true_eq, not_and, Classical.not_not] at no; exact no (cover Y y p yp)
  rw [row _ one few r Z]
  constructor
  · rintro ⟨Y, y, e⟩; rw [e, fold Y y]; exact fun _ => .rfl
  · intro h; obtain ⟨e, c⟩ := exists_comes few ground (start w first)
    have y : Lists w A first e.has := ⟨e, c, fun _ => .rfl⟩
    exact ⟨_, y, by rw [fold _ y]; exact same_list h⟩

/-! ## More than half settle everything together -/

theorem votes_read {G : S → Prop} {asked : Who → Prop} {l : List Who} {b : List S} (same : ∀ v ∈ b, w.does v = .these l) : ∀ r : Roll S,
    (r.has = (· ∈ l) ∨ ∃ v ∈ b, ∀ r', Works w G asked r' v) → (b.foldl (Roll.then_ w G asked) r).has = (· ∈ l) := by
  induction b with
  | nil => exact fun r h => h.resolve_right fun ⟨_, m, _⟩ => by cases m
  | cons a b ih =>
    intro r h; rw [List.foldl_cons]; refine ih (fun v m => same v (.tail _ m)) _ ?_
    have eff : (r.with_ w a).has = (· ∈ l) := by unfold Roll.with_; rw [same a (.head _)]
    rcases h with h | ⟨v, m, wo⟩
    · left; unfold Roll.then_; split
      · exact eff
      · exact h
    · rcases List.mem_cons.mp m with rfl | m
      · left; unfold Roll.then_; rw [ite_eq_left (wo r)]; exact eff
      · exact .inr ⟨v, m, wo⟩
theorem idle_read {G : S → Prop} {asked : Who → Prop} {b : List S} (no : ∀ v ∈ b, ∀ r', ¬ Works w G asked r' v) : ∀ r : Roll S, b.foldl (Roll.then_ w G asked) r = r := by
  induction b with
  | nil => exact fun _ => rfl
  | cons a b ih => intro r; rw [List.foldl_cons, show Roll.then_ w G asked r a = r from ite_eq_right (no a (.head _) r)]; exact ih (fun v m => no v (.tail _ m)) r
/-- **E6, more than half together.** Something is open, `t` is the point up to which everything is fixed, and those who managed there are asked. If more than half of them, and at
    least two, sign the same list, and the last of them had heard of the others, then that is the list, and nothing is open. -/
theorem together (few : Few A) (fewV : Few V) (ground : Grounded w (Both A V)) {t : Point S} (g : Goes w A (start w first) t) (stop : ∀ K, ¬ Next w A t K) (open_ : ∃ n, Live w A t n)
    {l : List Who} (ne : l ≠ []) (votes : ∀ v, V v → w.does v = .these l ∧ t.roll.has (w.by_ v)) (fo : Follows w A V) {z : S} (last : V z) (heard : ∀ v, V v → w.knows z v)
    (most : Most t.roll.has fun p => ∃ v, V v ∧ w.by_ v = p) : Shows w (Both A V) first (· ∈ l) := by
  classical
  have fewB := few_both few fewV
  have g' := goes_more fo g
  have full : ∀ v, V v → Full w t.roll v := fun v vv => goes_full (fun n a => (fo n v a vv).1) (start_full first v) g
  have na : ∀ v, V v → ¬ A v := fun v vv a => (fo v v a vv).2 (w.self v)
  have live : ∀ n, Live w (Both A V) t n ↔ Live w A t n ∨ V n := fun n =>
    ⟨fun h => h.here.imp (live_back fo.no h) id, fun h => h.elim live_more fun v => .on n (.inr v) (fun d => na n v (goes_done g n d)) (by rw [(votes n v).1]; simp) ((full n v).1.mpr (votes n v).2)⟩
  -- whether a vote carries does not depend on the order
  have carry : ∀ {G : S → Prop} {v : S}, V v → ∀ {r r' : Roll S}, Works w G t.roll.has r v → Works w G t.roll.has r' v := by
    intro G v vv r r' h; unfold Works at h ⊢; rw [(votes v vv).1] at h ⊢; exact h
  have split : ∀ {K : S → Prop}, First w (Both A V) t K → (∀ n, K n ↔ Live w A t n ∨ (K n ∧ V n)) := fun {K} k n =>
    ⟨fun kn => ((live n).mp (k.live n kn)).imp id fun v => ⟨kn, v⟩, fun h => h.elim (first_all few fo stop k n) And.left⟩
  have apart : ∀ {K : S → Prop} n, Live w A t n → ¬ (K n ∧ V n) := fun n r kv => na n kv.2 r.here
  have aft : ∀ {K : S → Prop} r v, Live w A t r → (K v ∧ V v) → w.after v r := fun r v lr kv => fo r v lr.here kv.2
  -- every end of a group that carries is the list
  have carried : ∀ {K : S → Prop}, (∀ n, K n ↔ Live w A t n ∨ (K n ∧ V n)) → (∃ v, (K v ∧ V v) ∧ ∀ r', Works w K t.roll.has r' v) → ∀ e, Ends w t.roll K e → e.has = (· ∈ l) := by
    rintro K all ⟨v, kv, wo⟩ e ⟨o, h, rfl⟩
    obtain ⟨a, b, rfl, _, hb⟩ := split_order all apart aft h
    rw [List.foldl_append]
    exact votes_read (fun u m => (votes u ((hb.all u).mp m).2).1) _ (.inr ⟨v, (hb.all v).mpr kv, wo⟩)
  have must : ∀ {K : S → Prop}, First w (Both A V) t K → ∃ v, (K v ∧ V v) ∧ ∀ r', Works w K t.roll.has r' v := by
    intro K k
    refine Classical.byContradiction fun no => ?_
    have all := split k
    have none : ∀ v, K v ∧ V v → ∀ r', ¬ Works w K t.roll.has r' v := fun v kv r' h => no ⟨v, kv, fun _ => carry kv.2 h⟩
    obtain ⟨_, o, ho, _⟩ := k.can
    obtain ⟨a0, b, _, h0, hb⟩ := split_order all apart aft ho
    have ends : ∀ {a}, Reads w (Live w A t) a → ∃ e, Ends w t.roll K e ∧ e = a.foldl (Roll.then_ w (Live w A t) t.roll.has) t.roll := by
      intro a ha
      refine ⟨_, ⟨a ++ b, join_order all apart aft ha hb, rfl⟩, ?_⟩
      rw [List.foldl_append, idle_read (fun v m => none v ((hb.all v).mp m))]
      exact read_same all (fun n m v kv => (fo n v ((ha.all n).mp m).here kv.2).2) _
    have f : First w A t (Live w A t) := by
      refine ⟨open_, fun _ h => h, fun _ _ _ h nh => absurd h nh, ⟨_, a0, h0, rfl⟩, ?_⟩
      rintro e e' ⟨a, ha, rfl⟩ ⟨a', ha', rfl⟩ p
      obtain ⟨d, x, ed⟩ := ends ha; obtain ⟨d', x', ed'⟩ := ends ha'
      rw [← ed, ← ed']; exact k.same d d' x x' p
    obtain ⟨K', k'⟩ := exists_next few f; exact stop K' k'
  -- all of it together carries
  have whole : First w (Both A V) t (Live w (Both A V) t) := by
    have all : ∀ n, Live w (Both A V) t n ↔ Live w A t n ∨ (Live w (Both A V) t n ∧ V n) := fun n =>
      ⟨fun h => ((live n).mp h).imp id fun v => ⟨h, v⟩, fun h => h.elim live_more And.left⟩
    have c := carried all ⟨z, ⟨(live z).mpr (.inr last), last⟩, fun r' => by
      unfold Works; rw [(votes z last).1]
      exact ⟨ne, most.mono fun p _ ⟨v, vv, b⟩ => ⟨v, (live v).mpr (.inr vv), b, (votes v vv).1, heard v vv⟩⟩⟩
    exact ⟨⟨z, (live z).mpr (.inr last)⟩, fun _ h => h, fun _ _ _ h nh => absurd h nh, exists_ends fewB ground (fun _ h => h.here) _, fun e e' x x' p => by rw [c e x, c e' x']⟩
  obtain ⟨K, k⟩ := exists_next fewB whole
  have ends := carried (split k.toFirst) (must k.toFirst)
  -- and from then on nothing is left but the same votes
  have rest : ∀ {u}, Goes w (Both A V) (t.with_ w K) u → u.roll.has = (· ∈ l) ∧ ∀ n, Live w (Both A V) u n → V n := by
    intro u h; induction h with
    | here =>
      obtain ⟨e, x⟩ := k.can
      exact ⟨by rw [← ends e x]; exact same_list (k.toFirst.has x), fun n h => ((live n).mp (live_less k.live k.can h)).resolve_left fun a => h.new (.inr (first_all few fo stop k.toFirst n a))⟩
    | on u K' _ k' ih =>
      obtain ⟨e, x⟩ := k'.can
      refine ⟨?_, fun n h => ih.2 n (live_less k'.live k'.can h)⟩
      obtain ⟨o, ho, rfl⟩ := x
      show (Roll.fix w u.roll K').has = _
      rw [same_list (k'.toFirst.has ⟨o, ho, rfl⟩)]
      exact votes_read (fun v m => (votes v (ih.2 v (k'.live v ((ho.all v).mp m)))).1) _ (.inl ih.1)
  have fin : ∀ e, Comes w (Both A V) (t.with_ w K) e → e.has = (· ∈ l) := by
    rintro e ⟨u, h, _, o, ho, rfl⟩
    have := rest h
    exact votes_read (fun v m => (votes v (this.2 v ((ho.all v).mp m))).1) _ (.inl this.1)
  have there := g'.trans (.on t K .here k)
  intro X
  rw [lists_from there X]
  constructor
  · rintro ⟨e, c, hx⟩; exact fun p => (hx p).symm.trans (by rw [fin e c])
  · intro h; obtain ⟨e, c⟩ := exists_comes fewB ground (t.with_ w K); exact ⟨e, c, fun p => by rw [fin e c]; exact (h p).symm⟩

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
        · unfold Works at wo; rw [dz] at wo; exact absurd wo.2 h2
        · unfold Roll.with_; rw [dd]; exact ⟨funext fun p => by simp only [h1]; exact propext ⟨And.right, fun h => ⟨h.2, h⟩⟩, fun h => h2 h.1⟩
      · exact ⟨h1, h2⟩
    rw [List.foldl_cons]; exact ih (fun n m => sub n (.tail _ m)) _ this.1 this.2
end
include dz dd on other there unheard
open Classical in
theorem out_read {G : S → Prop} {asked : Who → Prop} (o : List S) (sub : ∀ n ∈ o, n = z ∨ n = d) : ∀ r : Roll S, r.has = L → r.may d →
    if d ∈ o then (o.foldl (Roll.then_ w G asked) r).has = (fun p => L p ∧ p ≠ b) ∧ ¬ (o.foldl (Roll.then_ w G asked) r).clear b z
      else (o.foldl (Roll.then_ w G asked) r).has = L ∧ (o.foldl (Roll.then_ w G asked) r).may d := by
  induction o with
  | nil => intro r h1 h2; rw [ite_eq_right (by simp)]; exact ⟨h1, h2⟩
  | cons a o ih =>
    intro r h1 h2
    rw [List.foldl_cons]
    rcases sub a (.head _) with rfl | rfl
    · have keep : (r.then_ w G asked a).has = L ∧ (r.then_ w G asked a).may d := by
        unfold Roll.then_; split
        · unfold Roll.with_; rw [dz]; exact ⟨funext fun p => propext ⟨fun h => h.elim (fun e => e ▸ there) fun h => h1 ▸ h, fun h => .inr (h1 ▸ h)⟩, .inr h2⟩
        · exact ⟨h1, h2⟩
      have ne : d ≠ a := fun e => unheard (e ▸ w.self d)
      have := ih (fun n m => sub n (.tail _ m)) _ keep.1 keep.2
      simpa only [List.mem_cons, ne, false_or] using this
    · have go : (r.then_ w G asked a).has = (fun p => L p ∧ p ≠ b) ∧ ¬ (r.then_ w G asked a).clear b z := by
        unfold Roll.then_
        rw [ite_eq_left (show Works w G asked r a by unfold Works; rw [dd]; exact ⟨h2, .inl (h1 ▸ there), w.by_ a, other, h1 ▸ on⟩)]
        unfold Roll.with_; rw [dd]
        exact ⟨funext fun p => by simp only [h1]; exact propext And.comm, fun h => unheard (h.2 rfl)⟩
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
    | on u K _ k ih =>
      have sub : ∀ {o}, Reads w K o → ∀ n ∈ o, n = z ∨ n = d := fun ho n m => (k.live n ((ho.all n).mp m)).here
      obtain ⟨e, o, ho, he⟩ := k.can
      have hx := same_list (k.toFirst.has ⟨o, ho, he⟩)
      rcases ih with ⟨h1, h2, h3⟩ | ⟨h1, h2, h3⟩
      · have read := fun {o} (ho : Reads w K o) => (out_read (G := K) dz dd on other there unheard (asked := u.roll.has) o (sub ho) u.roll) h1 h2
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
      have := (out_read (G := Live w F u) dz dd on other there unheard (asked := u.roll.has) o sub u.roll) h1 h2
      rw [ite_eq_left ((ho.all d).mpr ld)] at this; exact this.1
    · exact (out_stay dz dd o sub u.roll h1 h2).1
  intro X
  rw [today few fewF ground h fo X]
  constructor
  · rintro ⟨e, c, hx⟩; exact fun p => (hx p).symm.trans (by rw [fin e c])
  · intro h; obtain ⟨e, c⟩ := exists_comes fewF groundF (start w L); exact ⟨e, c, fun p => by rw [fin e c]; exact (h p).symm⟩
end
end Ecrdt.Equal
