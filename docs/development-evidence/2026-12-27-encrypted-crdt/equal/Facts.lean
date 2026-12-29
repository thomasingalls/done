import Rule
/-! What follows from the rule alone, for any histories. The statements that people care about are in `Keeps`. -/
namespace Ecrdt.Equal
variable {S : Type} {w : Signed S} {A B : S → Prop}

/-! ## Counting -/

theorem Most.mono {L P Q : Who → Prop} (h : Most L P) (i : ∀ p, L p → P p → Q p) : Most L Q := by
  obtain ⟨a, y, h1, h2, h3, h4, h5⟩ := h
  exact ⟨a, y, h1, h2, h3, fun p m => ⟨(h4 p m).1, i p (h4 p m).1 (h4 p m).2⟩, h5⟩
/-- A list without repetitions that lies in another is no longer. -/
theorem length_le {α : Type} {l m : List α} (nd : l.Nodup) (sub : ∀ p ∈ l, p ∈ m) : l.length ≤ m.length := by
  induction l generalizing m with
  | nil => exact Nat.zero_le _
  | cons a l ih =>
    have ma := sub a (.head _)
    obtain ⟨m1, m2, rfl⟩ := List.append_of_mem ma
    have nd := List.nodup_cons.mp nd
    have := ih (m := m1 ++ m2) nd.2 fun p mp => by
      have := sub p (.tail _ mp)
      have ne : p ≠ a := fun e => nd.1 (e ▸ mp)
      simp only [List.mem_append, List.mem_cons] at this ⊢; rcases this with h | h | h
      · exact .inl h
      · exact absurd h ne
      · exact .inr h
    simp only [List.length_append, List.length_cons] at this ⊢; omega
/-- Two groups of more than half have somebody in common. -/
theorem Most.meet {L P Q : Who → Prop} (h : Most L P) (k : Most L Q) : ∃ p, L p ∧ P p ∧ Q p := by
  obtain ⟨a, y, a1, a2, a3, a4, a5, _⟩ := h
  obtain ⟨b, z, b1, b2, b3, b4, b5, _⟩ := k
  refine Classical.byContradiction fun no => ?_
  have nd : (y ++ z).Nodup := List.nodup_append.mpr ⟨a3, b3, fun p mp q mq e => no ⟨p, (a4 p mp).1, (a4 p mp).2, (b4 p (e ▸ mq)).2⟩⟩
  have := length_le nd (m := a) fun p mp => (a1 p).mpr ((List.mem_append.mp mp).elim (fun m => (a4 p m).1) fun m => (b4 p m).1)
  have e := length_le a2 (m := b) fun p mp => (b1 p).mpr ((a1 p).mp mp)
  simp only [List.length_append] at this; omega
theorem most_congr {L L' P Q : Who → Prop} (e : ∀ p, L p ↔ L' p) (i : ∀ p, L p → (P p ↔ Q p)) : Most L P ↔ Most L' Q := by
  have : L = L' := funext fun p => propext (e p)
  subst this; exact ⟨fun h => h.mono fun p l => (i p l).mp, fun h => h.mono fun p l => (i p l).mpr⟩

/-! ## What is fixed next is one thing, and what is fixed stays -/

theorem before_one {asked : Who → Prop} {c y : S} (h : Before w A asked c y) : ¬ Before w A asked y c := by
  rintro (k | ⟨k1, k2, k3, k4⟩) <;> rcases h with h | ⟨h1, h2, h3, h4⟩
  · exact h.2 k.1
  · exact h2 k.1
  · exact k2 h.1
  · exact k4 h3
theorem First.nested {t : Point S} {K K' : S → Prop} (h : First w A t K) (k : First w A t K') : (∀ n, K n → K' n) ∨ ∀ n, K' n → K n := by
  refine Classical.or_iff_not_imp_left.mpr fun no y ky => Classical.byContradiction fun ny => no fun c kc => Classical.byContradiction fun nc => ?_
  exact before_one (h.before c y kc (k.live y ky) ny) (k.before y c ky (h.live c kc) nc)
theorem Next.one {t : Point S} {K K' : S → Prop} (h : Next w A t K) (k : Next w A t K') : K = K' :=
  funext fun n => propext ⟨h.least K' k.toFirst n, k.least K h.toFirst n⟩

open Classical in
theorem count_lt {l : List S} {P Q : S → Prop} (sub : ∀ n, P n → Q n) {n : S} (m : n ∈ l) (q : Q n) (p : ¬ P n) :
    (l.filter fun n => decide (P n)).length < (l.filter fun n => decide (Q n)).length := by
  have le : ∀ l : List S, (l.filter fun n => decide (P n)).length ≤ (l.filter fun n => decide (Q n)).length := by
    intro l; induction l with
    | nil => exact Nat.le_refl _
    | cons a l ih =>
      simp only [List.filter_cons]; by_cases h : P a
      · simp [h, sub a h, ih]
      · by_cases k : Q a <;> simp [h, k] <;> omega
  induction l with
  | nil => cases m
  | cons a l ih =>
    simp only [List.filter_cons]
    rcases List.mem_cons.mp m with rfl | m
    · have := le l; simp [q, p]; omega
    · have := ih m; by_cases h : P a
      · simp [h, sub a h, this]
      · by_cases k : Q a <;> simp [h, k] <;> omega
theorem Live.here {t : Point S} {n : S} (h : Live w A t n) : A n := by cases h <;> assumption
theorem Live.new {t : Point S} {n : S} (h : Live w A t n) : ¬ t.done n := by cases h <;> assumption
theorem Live.change {t : Point S} {n : S} (h : Live w A t n) : w.does n ≠ .nothing := by cases h <;> assumption
theorem exists_next (few : Few A) {t : Point S} {K : S → Prop} (h : First w A t K) : ∃ K, Next w A t K := by
  classical
  obtain ⟨l, hl⟩ := few
  generalize e : (l.filter fun n => decide (K n)).length = m
  induction m using Nat.strongRecOn generalizing K with
  | _ m ih =>
    by_cases least : ∀ K', First w A t K' → ∀ n, K n → K' n
    · exact ⟨K, h, least⟩
    · simp only [Classical.not_forall] at least
      obtain ⟨K', h', n, kn, nk⟩ := least
      have sub := (h.nested h').resolve_left fun s => nk (s n kn)
      exact ih _ (by rw [← e]; exact count_lt sub (hl n (h.live n kn).here) kn nk) h' rfl
theorem Goes.trans {s t u : Point S} (h : Goes w A s t) (k : Goes w A t u) : Goes w A s u := by
  induction k with | here => exact h | on t K _ next ih => exact .on t K ih next
theorem Goes.first {s u : Point S} (h : Goes w A s u) : u = s ∨ ∃ K, Next w A s K ∧ Goes w A (s.with_ w K) u := by
  induction h with
  | here => exact .inl rfl
  | on t K _ next ih =>
    refine .inr ?_
    rcases ih with rfl | ⟨K', n, g⟩
    · exact ⟨K, next, .here⟩
    · exact ⟨K', n, .on t K g next⟩
theorem Goes.either {s t u : Point S} (h : Goes w A s t) (k : Goes w A s u) : Goes w A t u ∨ Goes w A u t := by
  induction h with
  | here => exact .inl k
  | on t K _ next ih =>
    rcases ih with g | g
    · rcases g.first with rfl | ⟨K', n, g⟩
      · exact .inr (.on _ K .here next)
      · rw [next.one n]; exact .inl g
    · exact .inr (.on t K g next)
theorem Goes.stops {t u : Point S} (h : Goes w A t u) (stop : ∀ K, ¬ Next w A t K) : u = t := h.first.resolve_right fun ⟨K, n, _⟩ => stop K n
/-- Whatever comes out from a fixed point comes out from every earlier one, and nothing else does. -/
theorem comes_from {s t : Point S} (g : Goes w A s t) (e : Roll S) : Comes w A s e ↔ Comes w A t e := by
  constructor
  · rintro ⟨u, h, stop, x⟩
    rcases g.either h with k | k
    · exact ⟨u, k, stop, x⟩
    · have := k.stops stop; subst this; exact ⟨t, .here, stop, x⟩
  · rintro ⟨u, h, x⟩; exact ⟨u, g.trans h, x⟩
theorem stays_from {s t : Point S} (g : Goes w A s t) (m : S) : StaysFrom w A s m ↔ StaysFrom w A t m := by
  constructor
  · rintro ⟨u, h, stop, x⟩; rcases h.either g with i | i
    · have := i.stops stop; subst this; exact ⟨_, .here, stop, x⟩
    · exact ⟨u, i, stop, x⟩
  · rintro ⟨u, h, x⟩; exact ⟨u, g.trans h, x⟩
/-- There are only so many changes, so it comes to an end. -/
theorem exists_last (few : Few A) (s : Point S) : ∃ t, Goes w A s t ∧ ∀ K, ¬ Next w A t K := by
  classical
  obtain ⟨l, hl⟩ := few
  generalize e : (l.filter fun n => @decide (¬ s.done n) (Classical.propDecidable _)).length = m
  induction m using Nat.strongRecOn generalizing s with
  | _ m ih =>
    by_cases stop : ∀ K, ¬ Next w A s K
    · exact ⟨s, .here, stop⟩
    · simp only [Classical.not_forall, Classical.not_not] at stop
      obtain ⟨K, n⟩ := stop
      obtain ⟨c, kc⟩ := n.some
      have lc := n.live c kc
      obtain ⟨t, g, st⟩ := ih _ (by rw [← e]; exact count_lt (P := fun n => ¬ (s.with_ w K).done n) (fun x h d => h (.inl d)) (hl c lc.here) lc.new fun h => h (.inr kc)) (s.with_ w K) rfl
      exact ⟨t, (Goes.on s K .here n).trans g, st⟩

/-! ## There is always an order, and somebody on every list -/

theorem insert_order (time : S → Nat) (a : S) (l : List S) (sorted : l.Pairwise fun a b => time a ≤ time b) :
    ∃ m : List S, (∀ n, n ∈ m ↔ n = a ∨ n ∈ l) ∧ (a ∉ l → l.Nodup → m.Nodup) ∧ m.Pairwise fun a b => time a ≤ time b := by
  induction l with
  | nil => exact ⟨[a], by simp, by simp, by simp⟩
  | cons b l ih =>
    have p := List.pairwise_cons.mp sorted
    by_cases le : time a ≤ time b
    · refine ⟨a :: b :: l, by simp, fun na nd => List.nodup_cons.mpr ⟨na, nd⟩, List.pairwise_cons.mpr ⟨fun c mc => ?_, sorted⟩⟩
      rcases List.mem_cons.mp mc with rfl | mc
      · exact le
      · exact Nat.le_trans le (p.1 c mc)
    · obtain ⟨m, h1, h2, h3⟩ := ih p.2
      refine ⟨b :: m, fun n => ?_, fun na nd => ?_, List.pairwise_cons.mpr ⟨fun c mc => ?_, h3⟩⟩
      · simp only [List.mem_cons, h1]
        constructor
        · rintro (h | h | h) <;> simp [h]
        · rintro (h | h | h) <;> simp [h]
      · have nd := List.nodup_cons.mp nd; simp only [List.mem_cons, not_or] at na
        refine List.nodup_cons.mpr ⟨fun mb => ?_, h2 na.2 nd.2⟩
        rcases (h1 b).mp mb with e | e
        · exact na.1 e.symm
        · exact nd.1 e
      · rcases (h1 c).mp mc with rfl | mc
        · omega
        · exact p.1 c mc
theorem exists_order (time : S → Nat) (l : List S) : ∃ m : List S, (∀ n, n ∈ m ↔ n ∈ l) ∧ m.Nodup ∧ m.Pairwise fun a b => time a ≤ time b := by
  induction l with
  | nil => exact ⟨[], by simp, by simp, by simp⟩
  | cons a l ih =>
    obtain ⟨m, h1, h2, h3⟩ := ih
    by_cases ma : a ∈ m
    · refine ⟨m, fun n => ?_, h2, h3⟩
      rw [h1, List.mem_cons]; exact ⟨.inr, fun h => h.elim (fun e => e ▸ (h1 a).mp ma) id⟩
    · obtain ⟨k, k1, k2, k3⟩ := insert_order time a m h3
      exact ⟨k, fun n => by rw [k1, h1, List.mem_cons], k2 ma h2, k3⟩
theorem exists_reads (few : Few A) (ground : Grounded w A) {G : S → Prop} (sub : ∀ n, G n → A n) : ∃ o, Reads w G o := by
  classical
  obtain ⟨l, hl⟩ := few
  obtain ⟨time, ht⟩ := ground
  obtain ⟨m, h1, h2, h3⟩ := exists_order time (l.filter fun n => decide (G n))
  have all : ∀ n, n ∈ m ↔ G n := fun n => by rw [h1]; simp; exact fun g => hl n (sub n g)
  exact ⟨m, h2, all, h3.imp_of_mem fun {a b} ma mb le aft => by
    have := ht a b (sub a ((all a).mp ma)) (sub b ((all b).mp mb)) aft; omega⟩
theorem exists_ends (few : Few A) (ground : Grounded w A) {G : S → Prop} (sub : ∀ n, G n → A n) (r : Roll S) : ∃ e, Ends w r G e :=
  let ⟨o, h⟩ := exists_reads few ground sub; ⟨_, o, h, rfl⟩
theorem exists_comes (few : Few A) (ground : Grounded w A) (s : Point S) : ∃ e, Comes w A s e := by
  obtain ⟨t, g, stop⟩ := exists_last (w := w) few s
  obtain ⟨e, h⟩ := exists_ends few ground (G := Live w A t) (fun _ h => h.here) t.roll
  exact ⟨e, t, g, stop, h⟩

/-- One thing by itself can be read in one way only. -/
theorem reads_one {c : S} (o : List S) : Reads w (· = c) o ↔ o = [c] := by
  constructor
  · intro h
    cases o with
    | nil => exact absurd ((h.all c).mpr rfl) (by simp)
    | cons a o =>
      have ea := (h.all a).mp (.head _); subst ea
      cases o with
      | nil => rfl
      | cons b o => have := (h.all b).mp (.tail _ (.head _)); subst this; exact absurd (.head _) (List.nodup_cons.mp h.once).1
  · rintro rfl; exact ⟨by simp, by simp, by simp⟩
theorem ends_one {r : Roll S} {c : S} (e : Roll S) : Ends w r (· = c) e ↔ e = r.then_ w (· = c) r.has c :=
  ⟨fun ⟨o, h, x⟩ => by rw [(reads_one o).mp h] at x; exact x, fun x => ⟨[c], (reads_one _).mpr rfl, x⟩⟩
/-- What holds at the start and after every change holds at the end. -/
theorem read_keeps {G : S → Prop} {asked : Who → Prop} {P : Roll S → Prop} {o : List S} (one : ∀ n ∈ o, ∀ r, P r → Works w G asked r n → P (r.with_ w n)) :
    ∀ r, P r → P (o.foldl (Roll.then_ w G asked) r) := by
  induction o with
  | nil => exact fun r h => h
  | cons a o ih =>
    intro r h; rw [List.foldl_cons]; refine ih (fun n m => one n (.tail _ m)) _ ?_
    unfold Roll.then_; split
    · exact one a (.head _) r h ‹_›
    · exact h
theorem ends_keeps {G : S → Prop} {r e : Roll S} {P : Roll S → Prop} (one : ∀ n, G n → ∀ r', P r' → Works w G r.has r' n → P (r'.with_ w n)) (h : P r) (x : Ends w r G e) : P e := by
  obtain ⟨o, ho, rfl⟩ := x; exact read_keeps (fun n m => one n ((ho.all n).mp m)) r h
theorem works_somebody {G : S → Prop} {asked : Who → Prop} {r : Roll S} {n : S} (h : ∃ p, r.has p) (x : Works w G asked r n) : ∃ p, (r.with_ w n).has p := by
  unfold Works at x; unfold Roll.with_; split at x
  · exact h.imp fun p hp => .inr hp
  · exact x.2.2
  · rename_i l e; obtain ⟨ne, _⟩ := x
    cases l with | nil => exact absurd rfl ne | cons a l => exact ⟨a, by simp⟩
  · exact x.elim
theorem ends_somebody {G : S → Prop} {r e : Roll S} (h : ∃ p, r.has p) (x : Ends w r G e) : ∃ p, e.has p := ends_keeps (fun _ _ _ h x => works_somebody h x) h x
theorem goes_somebody {s t : Point S} (h : ∃ p, s.roll.has p) (g : Goes w A s t) : ∃ p, t.roll.has p := by
  induction g with
  | here => exact h
  | on t K _ next ih => obtain ⟨e, x⟩ := next.can; obtain ⟨p, hp⟩ := ends_somebody ih x; exact ⟨p, e, x, hp⟩

/-! ## Whoever may do something is on the list -/

/-- Nothing is left of an old right once its maker is out. -/
def Tidy (w : Signed S) (r : Roll S) : Prop := ∀ m, r.may m → r.has (w.by_ m)
theorem works_tidy {G : S → Prop} {asked : Who → Prop} {r : Roll S} {n : S} (h : Tidy w r) (_ : Works w G asked r n) : Tidy w (r.with_ w n) := by
  intro m; unfold Roll.with_; split
  · rintro (⟨e, _⟩ | k)
    · exact .inl e
    · exact .inr (h m k)
  · exact fun ⟨a, b⟩ => ⟨a, h m b⟩
  · exact fun ⟨a, _⟩ => a
  · exact h m
theorem ends_tidy {G : S → Prop} {r e : Roll S} (h : Tidy w r) (x : Ends w r G e) : Tidy w e := ends_keeps (fun _ _ _ h x => works_tidy h x) h x
theorem fix_tidy {t : Point S} {K : S → Prop} (h : Tidy w t.roll) (n : First w A t K) : Tidy w (t.with_ w K).roll := by
  rintro m (a | ⟨_, e, x, a⟩)
  · obtain ⟨e, x⟩ := n.can; exact ⟨e, x, ends_tidy h x m (a e x)⟩
  · exact ⟨e, x, ends_tidy h x m a⟩
theorem goes_tidy {s t : Point S} (h : Tidy w s.roll) (g : Goes w A s t) : Tidy w t.roll := by
  induction g with | here => exact h | on t K _ next ih => exact fix_tidy ih next.toFirst
theorem start_tidy (first : Who → Prop) : Tidy w (start w first).roll := fun _ h => h
theorem First.has {t : Point S} {K : S → Prop} (h : First w A t K) {e : Roll S} (x : Ends w t.roll K e) (p : Who) : (t.roll.fix w K).has p ↔ e.has p :=
  ⟨fun ⟨e', x', hp⟩ => (h.same e' e x' x p).mp hp, fun hp => ⟨e, x, hp⟩⟩
end Ecrdt.Equal
