import Rule
/-! What follows from the rule alone, for any histories. The statements that people care about are in `Keeps`. -/
namespace Ecrdt.Equal
variable {S : Type} {w : Signed S} {A B : S → Prop}

theorem favours_in {p q : Who} : (Does.in_ q).favours p ↔ q = p := ⟨fun h => h.elim (fun e => by cases e; rfl) nofun, fun e => .inl (e ▸ rfl)⟩
theorem favours_hand {p q : Who} : (Does.hand q).favours p ↔ q = p := ⟨fun h => h.elim nofun fun e => by cases e; rfl, fun e => .inr (e ▸ rfl)⟩
theorem favours_out {p q : Who} : ¬ (Does.out q).favours p := fun h => h.elim nofun nofun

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

theorem sure_one {own P Q : Who → Prop} (h : Sure own P Q) : ¬ Sure own Q P := fun k => let ⟨o, x⟩ := h.1; (k.2 o x).2 (h.2 o x).1
theorem voices_owner {r r' : Roll S} (own : r.owner = r'.owner) : Voices r = Voices r' := by funext L s p; unfold Voices; rw [own]
/-- Where nobody owns it every voice counts. -/
theorem voices_nobody {r : Roll S} (nobody : ∀ p, ¬ r.owner p) (L s : Who → Prop) : Voices r L s = L := funext fun p => propext ⟨And.left, fun h => ⟨h, fun o => absurd o (nobody p)⟩⟩
theorem voices_swap {r : Roll S} {L P Q : Who → Prop} : Voices r L (fun p => P p ∨ Q p) = Voices r L fun p => Q p ∨ P p := funext fun _ => propext (and_congr_right fun _ => imp_congr_right fun _ => or_comm)
theorem says_one {r : Roll S} {P Q : Who → Prop} (h : Says r P Q) : ¬ Says r Q P := by
  unfold Says; rw [voices_swap]
  rintro (k | ⟨k1, k2, k3⟩) <;> rcases h with h | ⟨h1, h2, h3⟩
  · exact sure_one h k
  · exact h1 k
  · exact k1 h
  · exact k3 h2
theorem before_one {L : S → Prop} {r : Roll S} {c y : S} (h : Before w A L r c y) : ¬ Before w A L r y c := by
  rintro (k | ⟨k1, k2⟩ | ⟨k1, k2, k3⟩) <;> rcases h with h | ⟨h1, h2⟩ | ⟨h1, h2, h3⟩
  · exact h.2 k.1
  · exact h2 (.own _ _ k.1)
  · exact h2 (.own _ _ k.1)
  · exact k2 (.own _ _ h.1)
  · exact h2 k1
  · exact h2 k1
  · exact k2 (.own _ _ h.1)
  · exact k2 h1
  · exact says_one h3 k3
/-- If more can matter, nothing is unsaid. -/
theorem Past.mono {L L' : S → Prop} (up : ∀ n, L n → L' n) {n m : S} (p : Past w L n m) : Past w L' n m := by
  induction p with
  | own n m k => exact .own n m k
  | by_ n g m k l _ ih => exact .by_ n g m k (up g l) ih
/-- Where nothing of `F` is known to what is here, and nothing of it is live there, it makes no difference to what is here. -/
theorem Past.back {L L' : S → Prop} {A F : S → Prop} (no : ∀ n m, A n → F m → ¬ w.knows n m) (there : ∀ n, L n → A n ∨ F n) (down : ∀ n, A n → L n → L' n) {n m : S} (p : Past w L n m) : A n → Past w L' n m := by
  induction p with
  | own n m k => exact fun _ => .own n m k
  | by_ n g m k l _ ih => exact fun a => have ag := (there g l).resolve_right fun f => no n g a f k; .by_ n g m k (down g ag l) (ih ag)
/-- What is here knows nothing of what came later, neither by itself nor by way of others. -/
theorem Past.no {L : S → Prop} {A F : S → Prop} (no : ∀ n m, A n → F m → ¬ w.knows n m) (there : ∀ n, L n → A n ∨ F n) {n m : S} (p : Past w L n m) : A n → ¬ F m := by
  induction p with
  | own n m k => exact fun a f => no n m a f k
  | by_ n g m k l _ ih => exact fun a => ih ((there g l).resolve_right fun f => no n g a f k)
/-- Of two that nobody else names, the one names the other by itself or not at all. -/
theorem Past.two {L A F : S → Prop} (no : ∀ n m, A n → F m → ¬ w.knows n m) (there : ∀ n, L n → A n ∨ F n) {c c' : S} (only : ∀ n, F n → n = c ∨ n = c') (fc : F c) {n m : S} (p : Past w L n m) : m = c → n = c' → w.knows c' c := by
  induction p with
  | own n m k => rintro rfl rfl; exact k
  | by_ n g m k l more ih =>
    rintro rfl rfl
    rcases there g l with a | f
    · exact absurd fc (more.no no there a)
    · rcases only g f with e | e
      · exact e ▸ k
      · exact ih rfl e
/-- Who is asked, and what they say, is all that matters. -/
theorem says_congr {r r' : Roll S} {P Q P' Q' : Who → Prop} (has : ∀ p, r.has p ↔ r'.has p) (own : ∀ p, r.owner p ↔ r'.owner p) (p : ∀ p, r.has p ∨ r.owner p → (P p ↔ P' p))
    (q : ∀ p, r.has p ∨ r.owner p → (Q p ↔ Q' p)) : Says r P Q ↔ Says r' P' Q' := by
  have sure : ∀ {P Q P' Q' : Who → Prop}, (∀ p, r.has p ∨ r.owner p → (P p ↔ P' p)) → (∀ p, r.has p ∨ r.owner p → (Q p ↔ Q' p)) → (Sure r.owner P Q ↔ Sure r'.owner P' Q') := fun p q =>
    and_congr (exists_congr own) (forall_congr' fun o => ⟨fun h x => let x := (own o).mpr x; ⟨(p o (.inr x)).mp (h x).1, fun y => (h x).2 ((q o (.inr x)).mpr y)⟩,
      fun h x => ⟨(p o (.inr x)).mpr (h ((own o).mp x)).1, fun y => (h ((own o).mp x)).2 ((q o (.inr x)).mp y)⟩⟩)
  have voi : ∀ x, Voices r r.has (fun p => P p ∨ Q p) x ↔ Voices r' r'.has (fun p => P' p ∨ Q' p) x := fun x =>
    and_congr (has x) ⟨fun h o => (or_congr (p x (.inr ((own x).mpr o))) (q x (.inr ((own x).mpr o)))).mp (h ((own x).mpr o)), fun h o => (or_congr (p x (.inr o)) (q x (.inr o))).mpr (h ((own x).mp o))⟩
  unfold Says; rw [sure p q, sure q p, most_congr voi fun x l => p x (.inl l.1), most_congr voi fun x l => q x (.inl l.1)]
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
/-- Whoever puts somebody out has a word in what goes, or leaves by it. -/
theorem works_asked {G : S → Prop} {asked : Who → Prop} {r : Roll S} {n : S} {q : Who} (h : Works w G asked r n) (d : w.does n = .out q) : (r.says w n).said n ∧ w.by_ n ≠ q ∨ w.does n = .out (w.by_ n) := by
  unfold Works May at h; rw [d] at h
  by_cases e : w.by_ n = q
  · exact .inr (e ▸ d)
  · exact .inl ⟨.inl ⟨rfl, h.1.1, by rw [d]; exact ⟨fun k => e k.symm, fun o => e (h.1.2.2.2 o)⟩⟩, e⟩
/-- Whether something works does not change by its being said. -/
theorem then_works {G : S → Prop} {asked : Who → Prop} {r : Roll S} {n : S} (h : Works w G asked r n) : r.then_ w G asked n = (r.says w n).with_ w G asked n := ite_eq_left h
theorem then_not {G : S → Prop} {asked : Who → Prop} {r : Roll S} {n : S} (h : ¬ Works w G asked r n) : r.then_ w G asked n = r.says w n := ite_eq_right h
/-- What is named stays, if whoever names it is asked. -/
theorem gone_not {L : Who → Prop} {P : S → Prop} {r : Roll S} {n m : S} (p : P n ∧ w.by_ n ≠ w.by_ m ∨ w.does n = .out (w.by_ n)) (s : w.spares n m) : ¬ Gone w L P r n m := fun g => g.1 p s
/-- Where one is enough it goes by what that one says. -/
theorem gone_one (one : w.takes ≤ 1) {L : Who → Prop} {P : S → Prop} {r : Roll S} {n m : S} (p : P n ∧ w.by_ n ≠ w.by_ m ∨ w.does n = .out (w.by_ n)) : Gone w L P r n m ↔ ¬ w.spares n m :=
  ⟨fun g => g.1 p, fun s => ⟨fun _ => s, .inr (p.symm.imp id fun p => .inr ⟨[w.by_ n], by simp, fun q m => ⟨n, p.1, (List.mem_singleton.mp m).symm, rfl, w.self n, s⟩, .inl one⟩)⟩⟩
/-- Nothing stays that was made by somebody who had already heard of it. -/
theorem gone_late {L : Who → Prop} {P : S → Prop} {r : Roll S} {n m : S} (a : w.after m n) : Gone w L P r n m := ⟨fun _ s => a.2 (w.early n m s a.1), .inl a.1⟩
/-- Only those matter who said the same, and of whom whoever made this had heard. -/
theorem gone_same {L L' : Who → Prop} {P P' : S → Prop} {r r' : Roll S} {n m : S} (has : L = L') (owner : r.owner = r'.owner) (same : ∀ u, w.does u = w.does n → w.knows n u → (P u ↔ P' u)) : Gone w L P r n m ↔ Gone w L' P' r' n m := by
  unfold Gone; rw [has, owner, same n rfl (w.self n)]
  have : ∀ p, (∃ u, P u ∧ w.by_ u = p ∧ w.does u = w.does n ∧ w.knows n u ∧ ¬ w.spares u m) ↔ ∃ u, P' u ∧ w.by_ u = p ∧ w.does u = w.does n ∧ w.knows n u ∧ ¬ w.spares u m := fun p =>
    exists_congr fun u => ⟨fun ⟨a, b, c, d, e⟩ => ⟨(same u c d).mp a, b, c, d, e⟩, fun ⟨a, b, c, d, e⟩ => ⟨(same u c d).mpr a, b, c, d, e⟩⟩
  simp only [this]
/-- Only somebody who has a voice, and speaks of an ending, throws anything out by saying it. -/
theorem drops_none {r : Roll S} {n : S} (no : r.may n → ∀ p, w.does n ≠ .out p) : (fun m => r.kept m ∧ ¬ Drops w r n m) = r.kept := funext fun _ => propext ⟨And.left, fun h => ⟨h, fun d => no d.1 _ d.2.1⟩⟩
/-- Whoever has no voice says nothing. -/
theorem says_not {r : Roll S} {n : S} (no : ¬ r.may n) : r.says w n = r := by
  unfold Roll.says
  rw [show (fun m => m = n ∧ Stands w r n ∨ r.said m ∧ ¬ (r.may n ∧ w.by_ m = w.by_ n ∧ w.knows n m ∧ (w.does n).back (w.does m))) = r.said from
    funext fun m => propext ⟨fun h => h.elim (fun h => absurd h.2.1 no) And.left, fun h => .inr ⟨h, fun k => no k.1⟩⟩, drops_none fun h => absurd h no]
/-- A list is not something that one says alone. -/
theorem says_list {r : Roll S} {n : S} {l : List Who} (d : w.does n = .these l) : r.says w n = r := by
  unfold Roll.says Stands; rw [d]
  rw [show (fun m => m = n ∧ r.may n ∧ False ∨ r.said m ∧ ¬ (r.may n ∧ w.by_ m = w.by_ n ∧ w.knows n m ∧ (Does.these l).back (w.does m))) = r.said from
    funext fun m => propext ⟨fun h => h.elim (fun h => h.2.2.elim) And.left, fun h => .inr ⟨h, fun k => k.2.2.2⟩⟩, drops_none fun _ p e => by rw [d] at e; cases e]
/-- Whoever says once more that somebody is out has a word in what goes. -/
theorem again_asked {r : Roll S} {n m : S} (x : Drops w r n m) : ((n = n ∨ r.said n) ∧ r.clear (w.by_ m) n) ∧ w.by_ n ≠ w.by_ m ∨ w.does n = .out (w.by_ n) := by
  by_cases e : w.by_ n = w.by_ m
  · exact .inr (by rw [e]; exact x.2.1)
  · exact .inl ⟨⟨.inl rfl, x.2.2.2.1⟩, e⟩
/-- What holds at the start and after every change, and does not go by what was only said, holds at the end. -/
theorem read_keeps {G : S → Prop} {asked : Who → Prop} {P : Roll S → Prop} {o : List S} (one : ∀ n ∈ o, ∀ r, P r → Works w G asked r n → P ((r.says w n).with_ w G asked n))
    (say : ∀ n ∈ o, ∀ r, P r → P (r.says w n)) : ∀ r, P r → P (o.foldl (Roll.then_ w G asked) r) := by
  induction o with
  | nil => exact fun r h => h
  | cons a o ih =>
    intro r h; rw [List.foldl_cons]; refine ih (fun n m => one n (.tail _ m)) (fun n m => say n (.tail _ m)) _ ?_
    unfold Roll.then_; split
    · exact one a (.head _) r h ‹_›
    · exact say a (.head _) r h
theorem ends_keeps {G : S → Prop} {r e : Roll S} {P : Roll S → Prop} (one : ∀ n, G n → ∀ r', P r' → Works w G r.has r' n → P ((r'.says w n).with_ w G r.has n))
    (say : ∀ n, G n → ∀ r', P r' → P (r'.says w n)) (h : P r) (x : Ends w r G e) : P e := by
  obtain ⟨o, ho, rfl⟩ := x; exact read_keeps (fun n m => one n ((ho.all n).mp m)) (fun n m => say n ((ho.all n).mp m)) r h
theorem works_somebody {G : S → Prop} {asked : Who → Prop} {r : Roll S} {n : S} (h : ∃ p, r.has p) (x : Works w G asked r n) : ∃ p, ((r.says w n).with_ w G asked n).has p := by
  unfold Works at x; unfold Roll.with_; split at x
  · exact h.imp fun p hp => .inr hp
  · rename_i p d; have := x.1.2; rw [d] at this; exact this.2.1
  · rename_i l e; obtain ⟨ne, _⟩ := x
    cases l with | nil => exact absurd rfl ne | cons a l => exact ⟨a, by simp⟩
  · exact h
  · exact x.elim
theorem ends_somebody {G : S → Prop} {r e : Roll S} (h : ∃ p, r.has p) (x : Ends w r G e) : ∃ p, e.has p := ends_keeps (fun _ _ _ h x => works_somebody h x) (fun _ _ _ h => h) h x
theorem goes_somebody {s t : Point S} (h : ∃ p, s.roll.has p) (g : Goes w A s t) : ∃ p, t.roll.has p := by
  induction g with
  | here => exact h
  | on t K _ next ih => obtain ⟨e, x⟩ := next.can; obtain ⟨p, hp⟩ := ends_somebody ih x; exact ⟨p, e, x, hp⟩

/-! ## Whoever may do something is on the list -/

/-- Nothing is left of an old right once its maker is out. -/
def Tidy (w : Signed S) (r : Roll S) : Prop := ∀ m, r.may m → r.has (w.by_ m)
theorem works_tidy {G : S → Prop} {asked : Who → Prop} {r : Roll S} {n : S} (h : Tidy w r) (_ : Works w G asked r n) : Tidy w ((r.says w n).with_ w G asked n) := by
  intro m; unfold Roll.with_; split
  · rintro (⟨e, _⟩ | k)
    · exact .inl e
    · exact .inr (h m k)
  · exact fun ⟨a, b⟩ => ⟨a, h m b⟩
  · exact fun ⟨a, _⟩ => a
  · exact h m
  · exact h m
theorem ends_tidy {G : S → Prop} {r e : Roll S} (h : Tidy w r) (x : Ends w r G e) : Tidy w e := ends_keeps (fun _ _ _ h x => works_tidy h x) (fun _ _ _ h => h) h x
theorem fix_tidy {t : Point S} {K : S → Prop} (h : Tidy w t.roll) (n : First w A t K) : Tidy w (t.with_ w K).roll := by
  rintro m (a | ⟨_, e, x, a⟩)
  · obtain ⟨e, x⟩ := n.can; exact ⟨e, x, ends_tidy h x m (a e x)⟩
  · exact ⟨e, x, ends_tidy h x m a⟩
theorem goes_tidy {s t : Point S} (h : Tidy w s.roll) (g : Goes w A s t) : Tidy w t.roll := by
  induction g with | here => exact h | on t K _ next ih => exact fix_tidy ih next.toFirst
theorem start_tidy (first : Who → Prop) : Tidy w (start w first).roll := fun _ h => h
theorem First.has {t : Point S} {K : S → Prop} (h : First w A t K) {e : Roll S} (x : Ends w t.roll K e) (p : Who) : (t.roll.fix w K).has p ↔ e.has p :=
  ⟨fun ⟨e', x', hp⟩ => (h.same e' e x' x p).1.mp hp, fun hp => ⟨e, x, hp⟩⟩
theorem First.owner {t : Point S} {K : S → Prop} (h : First w A t K) {e : Roll S} (x : Ends w t.roll K e) (p : Who) : (t.roll.fix w K).owner p ↔ e.owner p :=
  ⟨fun ⟨e', x', hp⟩ => (h.same e' e x' x p).2.mp hp, fun hp => ⟨e, x, hp⟩⟩

/-! ## The owner is on the list, and where nobody was chosen there is none -/

def Owned (r : Roll S) : Prop := ∀ p, r.owner p → r.has p
/-- Whoever has an effect here is on the list, unless they all sign one. -/
theorem May.on {asked : Who → Prop} {r : Roll S} {n : S} (h : May w asked r n) (t : Tidy w r) : r.has (w.by_ n) := t n h.1
theorem ends_owned {G : S → Prop} {r e : Roll S} (h : Owned r) (t : Tidy w r) (x : Ends w r G e) : Owned e := by
  refine (ends_keeps (P := fun r => Owned r ∧ Tidy w r) (fun n _ r' ⟨h, t⟩ x => ⟨?_, works_tidy t x⟩) (fun _ _ _ h => h) ⟨h, t⟩ x).1
  unfold Works at x; intro p; unfold Roll.with_; split at x
  · exact fun o => .inr (h p o)
  · exact fun ⟨a, o⟩ => ⟨a, h p o⟩
  · exact fun o => o.1
  · rename_i q d; have y := x.2; rw [d] at y; rintro rfl; exact y.1 ▸ t n x.1
  · exact h p
theorem fix_owned {t : Point S} {K : S → Prop} (h : Owned t.roll) (ti : Tidy w t.roll) : Owned (t.with_ w K).roll := fun p ⟨e, x, o⟩ => ⟨e, x, ends_owned h ti x p o⟩
theorem goes_owned {s t : Point S} (h : Owned s.roll) (ti : Tidy w s.roll) (g : Goes w A s t) : Owned t.roll := by
  have : Owned t.roll ∧ Tidy w t.roll := by induction g with | here => exact ⟨h, ti⟩ | on t K _ next ih => exact ⟨fix_owned ih.1 ih.2, fix_tidy ih.2 next.toFirst⟩
  exact this.1
theorem start_owned (first : Who → Prop) : Owned (start w first).roll := fun _ h => h.2
/-- There is one owner at most. -/
def Single (r : Roll S) : Prop := ∀ p q, r.owner p → r.owner q → p = q
theorem with_single {G : S → Prop} {asked : Who → Prop} {r : Roll S} {n : S} (h : Single r) : Single (r.with_ w G asked n) := by
  intro p q; unfold Roll.with_; split
  · exact h p q
  · exact fun a b => h p q a.2 b.2
  · exact fun a b => h p q a.2 b.2
  · exact fun (a : p = _) (b : q = _) => a.trans b.symm
  · exact h p q
theorem ends_single {G : S → Prop} {r e : Roll S} (h : Single r) (x : Ends w r G e) : Single e := ends_keeps (fun _ _ _ h _ => with_single (r := Roll.says w _ _) h) (fun _ _ _ h => h) h x
theorem fix_single {t : Point S} {K : S → Prop} (h : Single t.roll) (n : First w A t K) : Single (t.with_ w K).roll := fun p q a b =>
  let ⟨_, x⟩ := n.can; ends_single h x p q ((n.owner x p).mp a) ((n.owner x q).mp b)
theorem goes_single {s t : Point S} (h : Single s.roll) (g : Goes w A s t) : Single t.roll := by
  induction g with | here => exact h | on t K _ next ih => exact fix_single ih next.toFirst
theorem start_single (first : Who → Prop) : Single (start w first).roll := fun _ _ a b => Option.some.inj (a.1.symm.trans b.1)
/-- If more people speak it is still more than half, also if the owner is among them, who was not counted before. -/
theorem Most.speak {r : Roll S} (single : Single r) {L s s' : Who → Prop} (h : Most (Voices r L s) s) (i : ∀ p, L p → s p → s' p) : Most (Voices r L s') s' := by
  by_cases x : ∃ o, L o ∧ r.owner o ∧ s' o ∧ ¬ s o
  · obtain ⟨o, lo, ro, so, no⟩ := x
    obtain ⟨a, y, h1, h2, h3, h4, h5, h6⟩ := h
    have oa : o ∉ a := fun m => no (((h1 o).mp m).2 ro)
    have oy : o ∉ y := fun m => no (h4 o m).2
    refine ⟨o :: a, o :: y, fun p => ⟨fun m => ?_, fun ⟨l, k⟩ => ?_⟩, List.nodup_cons.mpr ⟨oa, h2⟩, List.nodup_cons.mpr ⟨oy, h3⟩, fun p m => ?_, by simp only [List.length_cons]; omega, by simp only [List.length_cons]; omega⟩
    · rcases List.mem_cons.mp m with rfl | m
      · exact ⟨lo, fun _ => so⟩
      · have ⟨l, k⟩ := (h1 p).mp m; exact ⟨l, fun q => i p l (k q)⟩
    · by_cases q : r.owner p
      · rw [single p o q ro]; exact .head _
      · exact .tail _ ((h1 p).mpr ⟨l, fun x => absurd x q⟩)
    · rcases List.mem_cons.mp m with rfl | m
      · exact ⟨⟨lo, fun _ => so⟩, so⟩
      · have ⟨⟨l, k⟩, sp⟩ := h4 p m; exact ⟨⟨l, fun _ => i p l sp⟩, i p l sp⟩
  · rw [show Voices r L s' = Voices r L s from funext fun p => propext ⟨fun ⟨l, k⟩ => ⟨l, fun o => Classical.byContradiction fun no => x ⟨p, l, o, k o, no⟩⟩, fun ⟨l, k⟩ => ⟨l, fun o => i p l (k o)⟩⟩]
    exact h.mono fun p l => i p l.1
open Classical in
/-- And more than half of all are more than half of those who are counted. -/
theorem Most.voices {r : Roll S} {L s : Who → Prop} (h : Most L s) : Most (Voices r L s) s := by
  obtain ⟨a, y, h1, h2, h3, h4, h5, h6⟩ := h
  refine ⟨a.filter fun p => decide (r.owner p → s p), y, fun p => ?_, h2.sublist List.filter_sublist, h3, fun p m => ⟨⟨(h4 p m).1, fun _ => (h4 p m).2⟩, (h4 p m).2⟩, ?_, h6⟩
  · rw [List.mem_filter, decide_eq_true_eq, h1]; exact .rfl
  · have := List.length_filter_le (fun p => decide (r.owner p → s p)) a; omega
/-- Only an owner makes an owner. -/
theorem then_nobody {G : S → Prop} {asked : Who → Prop} {r : Roll S} {n : S} (h : ∀ p, ¬ r.owner p) : ∀ p, ¬ (r.then_ w G asked n).owner p := by
  unfold Roll.then_; split
  · rename_i x; unfold Works at x; intro p; unfold Roll.with_; split at x
    · exact h p
    · exact fun o => h p o.2
    · exact fun o => h p o.2
    · rename_i q d; have y := x.2; rw [d] at y; obtain ⟨_, m, _, o, _⟩ := y; exact absurd o (h _)
    · exact h p
  · exact h
theorem ends_nobody {G : S → Prop} {r e : Roll S} (h : ∀ p, ¬ r.owner p) (x : Ends w r G e) : ∀ p, ¬ e.owner p :=
  ends_keeps (P := fun r => ∀ p, ¬ r.owner p) (fun _ _ _ h x => then_works x ▸ then_nobody h) (fun _ _ _ h => h) h x
theorem goes_nobody {s t : Point S} (h : ∀ p, ¬ s.roll.owner p) (g : Goes w A s t) : ∀ p, ¬ t.roll.owner p := by
  induction g with | here => exact h | on t K _ next ih => exact fun p ⟨e, x, o⟩ => ends_nobody ih x p o
theorem start_nobody (none : w.owner = none) (first : Who → Prop) : ∀ p, ¬ (start w first).roll.owner p := fun p h => by have := h.1; rw [none] at this; cases this

/-! ## Where one is enough -/

theorem many_one {k : Nat} (h : k ≤ 1) {L P : Who → Prop} {p : Who} (x : P p) : Many k L P := ⟨[p], by simp, by simpa using x, .inl h⟩
theorem enough_one (h : w.takes ≤ 1) (r : Roll S) (n : S) : Enough w r n := .inr (many_one h (.inl rfl))
theorem Many.mono {k : Nat} {L P Q : Who → Prop} (h : Many k L P) (i : ∀ p, P p → Q p) : Many k L Q := let ⟨y, a, b, c⟩ := h; ⟨y, a, fun p m => i p (b p m), c⟩
theorem most_many {k : Nat} (h : k ≤ 2) {L P : Who → Prop} (x : Most L P) : Many k L fun p => L p ∧ P p := let ⟨_, y, _, _, a, b, _, c⟩ := x; ⟨y, a, b, .inl (Nat.le_trans h c)⟩
end Ecrdt.Equal
