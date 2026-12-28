import Meaning
/-! What follows about the rules that count, and that it all comes to what stood here before where the founder alone manages. -/
namespace Ecrdt

theorem About.of {r q : Rule} {w p k} (ab : About r w p k) (x : About q r.who r.part r.kind) : About q w p k := by
  obtain ⟨o, rfl, rfl⟩ := ab; rw [o.1] at x; exact x
theorem lower {r : Rule} {p : Part} (o : r.On p) (al : r.allow = true) : r.level < r.seat := o.2.2.2 al
theorem goesOn_lower {r b : Rule} (g : r.GoesOn b) : b.level < r.seat := Nat.lt_of_lt_of_le (lower g.2.1.1 g.2.2.1) g.2.2.2.1
/-- The more rules count, the more there is to go on from. -/
theorem through_up {ok ok' : Rule → Prop} {r b : Rule} {n} (s : ∀ q : Rule, q.level < r.seat → About q r.who r.part r.kind → ok q → ok' q) :
    ThroughBy ok r n b → ThroughBy ok' r n b := Or.imp id fun ⟨c, hb, g⟩ => ⟨c, s b (goesOn_lower g) g.2.1 hb, g⟩
/-- What a permission gives depends only on the rules about that right from above the place that it gives. -/
theorem stands_near {ok ok' : Rule → Prop} {w p k n a} (s : ∀ q : Rule, q.level < a.seat → About q w p k → (ok q ↔ ok' q)) (x : StandsBy ok w p k n a) :
    StandsBy ok' w p k n a := by
  obtain ⟨ha, ab, al, cv, b, tb, all⟩ := x
  exact ⟨(s a (lower ab.1 al) ab).mp ha, ab, al, cv, b, through_up (fun q l b => (s q l (ab.of b)).mp) tb, fun d hd en =>
    all d ⟨(s d en.1 hd.2.1).mpr hd.1, hd.2.1, hd.2.2.1, fun c hc abc alc ov => hd.2.2.2 c ((s c (Nat.lt_of_le_of_lt ov.2.1 en.1) abc).mp hc) abc alc ov⟩ en⟩
theorem stands_by {ok ok' : Rule → Prop} {w p k n r} {m : Nat} (s : ∀ q : Rule, q.level < m → (ok q ↔ ok' q)) (a : r.seat ≤ m) (x : StandsBy ok w p k n r) :
    StandsBy ok' w p k n r := stands_near (fun q l _ => s q (Nat.lt_of_lt_of_le l a)) x
theorem counts_to {h : List Fact} : ∀ m r, r.level < m → (CountsTo h m r ↔ Counts h r) := by
  have both : ∀ l m m' r, r.level < l → r.level < m → r.level < m' → CountsTo h m r → CountsTo h m' r := by
    intro l; induction l with
    | zero => exact fun _ _ _ a => absurd a (Nat.not_lt_zero _)
    | succ l ih =>
      intro m m' r a b b' c
      cases m with | zero => cases c | succ m => cases m' with | zero => cases Nat.not_lt_zero _ b' | succ m' =>
      refine ⟨c.1, c.2.imp id fun ⟨a', st, wi⟩ => ⟨a', stands_by (m := r.level) (fun q lt => ?_) wi.1 st, wi⟩⟩
      exact ⟨ih m m' q (by omega) (by omega) (by omega), ih m' m q (by omega) (by omega) (by omega)⟩
  exact fun m r a => ⟨both (r.level + 1) _ _ r (by omega) a (by omega), both (r.level + 1) _ _ r (by omega) (by omega) a⟩
/-- **What it is for a rule to count, in one sentence.** It is here and can be a rule, and its maker is the founder, or a permission to manage that part stands
    for them, for this very rule, and the rule stays within it. -/
theorem counts_iff {h : List Fact} {r : Rule} :
    Counts h r ↔ (Ruled h r ∧ r.On r.part) ∧ (r.by_ = founder ∨ ∃ a, Stands h r.by_ r.part .manage r.cited a ∧ r.Within a) := by
  refine and_congr Iff.rfl (or_congr Iff.rfl (exists_congr fun a => and_congr_left fun wi => ?_))
  have s : ∀ q : Rule, q.level < r.level → (CountsTo h r.level q ↔ Counts h q) := fun q => counts_to _ q
  exact ⟨stands_by s wi.1, stands_by (fun q lt => (s q lt).symm) wi.1⟩
theorem Counts.here {h : List Fact} {r : Rule} (c : Counts h r) : Ruled h r := c.1.1
theorem Counts.is {h : List Fact} {r : Rule} (c : Counts h r) : r.On r.part := c.1.2
/-- Nobody but the founder speaks from the top. -/
theorem top_level {h : List Fact} {r : Rule} (c : Counts h r) (z : r.level = 0) : r.by_ = founder :=
  (counts_iff.mp c).2.resolve_right fun ⟨_, st, wi⟩ => absurd (Nat.lt_of_lt_of_le (lower st.2.1.1 st.2.2.1) wi.1) (by rw [z]; exact Nat.not_lt_zero _)
/-- So a rule by the founder sets aside whatever ending it names. -/
theorem founder_over {h : List Fact} {r d : Rule} {p : Part} (c : Counts h d) (o : r.On p) (f : r.by_ = founder) (m : d.name ∈ r.heard) : Over r d :=
  have z := o.2.2.1 f
  ⟨m, by rw [z]; exact Nat.zero_le _, (Nat.eq_zero_or_pos d.level).imp (fun e => f.trans (top_level c e).symm) fun lt => by rw [z]; exact lt⟩
/-- By going up from height to height. -/
theorem byLevel {P : Rule → Prop} (step : ∀ r, (∀ q : Rule, q.level < r.level → P q) → P r) (r : Rule) : P r := (measure Rule.level).wf.induction r step
theorem Backed.here {h : List Fact} {r : Rule} (b : Backed h r) : Ruled h r := by cases b <;> assumption

/-- Two histories in which the same rules count up to a height give the same rights to whoever was let in there. -/
theorem stands_level {h k : List Fact} {w p j n a} (s : ∀ q : Rule, q.level < a.seat → (Counts h q ↔ Counts k q)) : Stands h w p j n a ↔ Stands k w p j n a :=
  ⟨stands_by s (Nat.le_refl _), stands_by (fun q lt => (s q lt).symm) (Nat.le_refl _)⟩
/-- **Nobody touches what comes from higher up**, whether they give or end a right (RIGHTS-13). -/
theorem above_stays {h : List Fact} {r : Rule} : ∀ q : Rule, q ≠ r → q.level ≤ r.level → (Counts (.rule r :: h) q ↔ Counts h q) := by
  refine byLevel fun q ih ne le => ?_
  rw [counts_iff, counts_iff]
  have ru : Ruled (.rule r :: h) q ↔ Ruled h q := by simp [Ruled, ne]
  refine and_congr (and_congr ru Iff.rfl) (or_congr Iff.rfl (exists_congr fun a => and_congr_left fun wi => stands_level fun c lt => ?_))
  have : c.level < q.level := Nat.lt_of_lt_of_le lt wi.1
  exact ih c this (fun e => by subst e; omega) (by omega)
theorem above_stands {h : List Fact} {r a : Rule} {w p k n} (le : a.seat ≤ r.level) : Stands (.rule r :: h) w p k n a ↔ Stands h w p k n a :=
  stands_level fun q lt => above_stays q (fun e => by subst e; omega) (by omega)

/-- **Where the founder alone manages, all this says what stood here before there were managers.** Just the founder's rules count. A permission holds if its
    maker had heard of every ending that no later one replaced, except those that honour the act. And no permission ever falls. -/
theorem one_manager {h : List Fact} (alone : ∀ r, Ruled h r → r.by_ = founder → r.kind = .manage → r.allow = false) :
    let Says (r : Rule) (w : Who) (p : Part) (k : Kind) : Prop := Ruled h r ∧ r.by_ = founder ∧ About r w p k
    let Last (w : Who) (p : Part) (k : Kind) (d : Rule) : Prop := Says d w p k ∧ d.allow = false ∧ ∀ c, Says c w p k → c.allow = false → d.name ∉ c.heard
    (∀ r, Counts h r ↔ (Ruled h r ∧ r.On r.part) ∧ r.by_ = founder) ∧ (∀ w p k d, Ending h w p k d ↔ Last w p k d) ∧ (∀ w p k n, ¬ Fallen h w p k n) ∧
      ∀ w p k n r, Stands h w p k n r ↔ Says r w p k ∧ r.allow = true ∧ Covers r n ∧ ∀ d, Last w p k d → d.name ∈ r.heard ∨ ∃ c, n = some c ∧ c.act ∈ d.known := by
  intro Says Last
  have counts : ∀ r, Counts h r ↔ (Ruled h r ∧ r.On r.part) ∧ r.by_ = founder := byLevel fun r ih => by
    rw [counts_iff]
    refine and_congr_right fun _ => or_iff_left fun ⟨a, st, wi⟩ => ?_
    have := (ih a (Nat.lt_of_lt_of_le (lower st.2.1.1 st.2.2.1) wi.1)).mp st.1
    exact absurd st.2.2.1 (by rw [alone a this.1.1 this.2 st.2.1.2.2]; nofun)
  have backed : ∀ r, Backed h r → Counts h r := fun r b => by
    induction b with
    | first r hr is f => exact (counts r).mpr ⟨⟨hr, is⟩, f⟩
    | under r a _ _ gives _ _ ih => have := (counts a).mp ih; exact absurd gives.2.1 (by rw [alone a this.1.1 this.2 gives.1.2.2]; nofun)
  have says : ∀ {r w p k}, Counts h r ∧ About r w p k ↔ Says r w p k := fun {r w p k} =>
    ⟨fun ⟨c, ab⟩ => ⟨c.here, ((counts r).mp c).2, ab⟩, fun ⟨hr, f, ab⟩ => ⟨(counts r).mpr ⟨⟨hr, ab.1.1 ▸ ab.1⟩, f⟩, ab⟩⟩
  -- All of them speak from the same height, so whoever had heard of another may set it aside.
  have top : ∀ {r w p k}, Says r w p k → r.level = 0 := fun s => s.2.2.1.2.2.1 s.2.1
  have over : ∀ {r d w p k}, Says r w p k → Says d w p k → (Over r d ↔ d.name ∈ r.heard) := fun r d =>
    ⟨And.left, fun m => ⟨m, by rw [top r]; exact Nat.zero_le _, .inl (r.2.1.trans d.2.1.symm)⟩⟩
  have ends : ∀ w p k d, Ending h w p k d ↔ Last w p k d := fun w p k d => by
    refine ⟨fun ⟨c, ab, al, no⟩ => ⟨says.mp ⟨c, ab⟩, al, fun c' s ac m => ?_⟩, fun ⟨s, al, no⟩ => ⟨(says.mpr s).1, s.2.2, al, fun c hc ab ac ov => no c (says.mp ⟨hc,
        ab⟩) ac ov.1⟩⟩
    exact no c' (says.mpr s).1 s.2.2 ac ((over s (says.mp ⟨c, ab⟩)).mpr m)
  refine ⟨counts, ends, fun w p k n ⟨r, b, no, _⟩ => no (backed r b), fun w p k n r => ⟨fun ⟨c, ab, al, cv, b, _, all⟩ => ?_, fun ⟨s, al, cv, all⟩ => ?_⟩⟩
  · exact ⟨says.mp ⟨c, ab⟩, al, cv, fun d l => Classical.or_iff_not_imp_left.mpr fun no => all d ((ends ..).mpr l)
      ⟨by rw [top l.1]; have := lower ab.1 al; omega, fun f => no f.1⟩⟩
  · exact ⟨(says.mpr s).1, s.2.2, al, cv, r, .inl rfl, fun d e en => (all d ((ends ..).mp e)).resolve_left fun m => en.2 ⟨m, .inl ((over s ((ends ..).mp e).1).mpr m)⟩⟩

/-- Whatever lies between the rules that count and all that are here leaves the same ones counting. So nothing is lost by naming only what counts. -/
theorem between {h g : List Fact} (less : ∀ r, Ruled g r → Ruled h r) (all : ∀ r, Counts h r → Ruled g r) : ∀ r, Counts g r ↔ Counts h r := by
  refine byLevel fun r ih => ?_
  have st : ∀ a, r.Within a → (Stands g r.by_ r.part .manage r.cited a ↔ Stands h r.by_ r.part .manage r.cited a) := fun a wi =>
    stands_level fun q lt => ih q (Nat.lt_of_lt_of_le lt wi.1)
  constructor
  · intro c; rw [counts_iff] at c ⊢
    exact ⟨⟨less r c.1.1, c.1.2⟩, c.2.imp id fun ⟨a, x, wi⟩ => ⟨a, (st a wi).mp x, wi⟩⟩
  · intro c; have here := all r c; rw [counts_iff] at c ⊢
    exact ⟨⟨here, c.1.2⟩, c.2.imp id fun ⟨a, x, wi⟩ => ⟨a, (st a wi).mpr x, wi⟩⟩
/-- What does not count changes nothing. -/
theorem idle {h : List Fact} {r : Rule} (no : ¬ Counts (.rule r :: h) r) (q : Rule) : Counts (.rule r :: h) q ↔ Counts h q :=
  (between (fun s m => ⟨List.mem_cons_of_mem _ m.1, m.2⟩) (fun s c => by
    refine ⟨(List.mem_cons.mp c.here.1).resolve_left fun e => ?_, c.here.2⟩
    cases e; exact no c) q).symm

/-! ### Which rules matter for what -/

theorem allowed_eq {h k : List Fact} (c : ∀ r, Counts h r ↔ Counts k r) : Allowed h = Allowed k := by
  have : Counts h = Counts k := funext fun r => propext (c r)
  unfold Allowed Stands; rw [this]
theorem recall_eq {h k : List Fact} (c : ∀ r, Counts h r ↔ Counts k r) : MayRecall h = MayRecall k := by
  have : Counts h = Counts k := funext fun r => propext (c r)
  unfold MayRecall Stands; rw [this]
theorem barred_eq {h k : List Fact} (c : ∀ r, Counts h r ↔ Counts k r) (b : ∀ r, Backed h r ↔ Backed k r) : Barred h = Barred k := by
  have : Counts h = Counts k := funext fun r => propext (c r)
  have : Backed h = Backed k := funext fun r => propext (b r)
  unfold Barred Ending Arrived Fallen; simp only [*]
/-- Whoever could once make a rule still could, whatever else arrives. -/
theorem backed_mono {h k : List Fact} (m : ∀ r, Ruled h r → Ruled k r) {r : Rule} (b : Backed h r) : Backed k r := by
  induction b with
  | first r hr is f => exact .first r (m r hr) is f
  | under r a hr is g wi _ ih => exact .under r a (m r hr) is g wi ih

/-! ### What the author of an act had heard of -/

theorem said_by {y : Edit} {h : List Fact} {x : Edit} : Said (heardBy y h) x ↔ Said h x := by unfold Said heardBy; rw [List.mem_filter]; simp
theorem ruled_named {y : Edit} {h : List Fact} {r : Rule} : Ruled (named y h) r ↔ Ruled h r ∧ r.name ∈ y.told ∧ r.part = y.part := by
  unfold Ruled named; rw [List.mem_filter]; simp [and_right_comm]
theorem ruled_by {y : Edit} {h : List Fact} {r : Rule} :
    Ruled (heardBy y h) r ↔ Ruled h r ∧ r.part = y.part ∧ (r.name ∈ y.told ∨ ¬ Counts (.rule r :: named y h) r) := by
  unfold Ruled heardBy; rw [List.mem_filter]; simp [and_right_comm]
/-- What stays although nobody named it does not count, neither alone beside the others nor all of it together. -/
theorem counts_heard {y : Edit} {h : List Fact} : ∀ r, Counts (heardBy y h) r ↔ Counts (named y h) r := by
  have sub : ∀ r, Ruled (named y h) r → Ruled (heardBy y h) r := fun r m => by
    have m := ruled_named.mp m; exact ruled_by.mpr ⟨m.1, m.2.2, .inl m.2.1⟩
  have only : ∀ r, Counts (heardBy y h) r → Ruled (named y h) r := by
    refine byLevel fun r ih c => ?_
    have ⟨hr, pr, why⟩ := ruled_by.mp c.here
    rcases why with t | no
    · exact ruled_named.mpr ⟨hr, t, pr⟩
    refine absurd ?_ no
    -- Beside the named ones it would count for the same reason.
    have near : ∀ q : Rule, q.level < r.level → (Counts (heardBy y h) q ↔ Counts (.rule r :: named y h) q) := by
      refine byLevel fun q iq lt => ?_
      rw [counts_iff, counts_iff]
      have st : ∀ a, q.Within a → (Stands (heardBy y h) q.by_ q.part .manage q.cited a ↔ Stands (.rule r :: named y h) q.by_ q.part .manage q.cited a) := fun a wi =>
        stands_level fun s ls => iq s (Nat.lt_of_lt_of_le ls wi.1) (Nat.lt_trans (Nat.lt_of_lt_of_le ls wi.1) lt)
      constructor
      · rintro ⟨x, z⟩
        have := ih q lt (counts_iff.mpr ⟨x, z⟩)
        exact ⟨⟨⟨List.mem_cons_of_mem _ this.1, this.2⟩, x.2⟩, z.imp id fun ⟨a, s, wi⟩ => ⟨a, (st a wi).mp s, wi⟩⟩
      · rintro ⟨x, z⟩
        have : Ruled (named y h) q := ⟨(List.mem_cons.mp x.1.1).resolve_left fun e => by cases e; exact Nat.lt_irrefl _ lt, x.1.2⟩
        exact ⟨⟨sub q this, x.2⟩, z.imp id fun ⟨a, s, wi⟩ => ⟨a, (st a wi).mpr s, wi⟩⟩
    rw [counts_iff] at c ⊢
    exact ⟨⟨⟨List.mem_cons_self .., c.1.1.2⟩, c.1.2⟩, c.2.imp id fun ⟨a, s, wi⟩ => ⟨a, (stands_level fun q lt => near q (Nat.lt_of_lt_of_le lt wi.1)).mp s, wi⟩⟩
  exact fun r => (between sub only r).symm
/-- **An honest list loses nothing.** If `y` names just the rules about its part that count, then what it had heard is the whole history as far as that part
    goes: the same rules count, and nothing that is here is gone, although it names nothing that does not count. -/
theorem honest {y : Edit} {h : List Fact} (all : ∀ n, n ∈ y.told ↔ InForce h y.part n) :
    (∀ r, r.part = y.part → (Counts (heardBy y h) r ↔ Counts h r)) ∧ (∀ r, r.part = y.part → (Ruled (heardBy y h) r ↔ Ruled h r)) := by
  have cn : ∀ r, r.part = y.part → (Counts (named y h) r ↔ Counts h r) := by
    refine byLevel fun r ih pr => ?_
    have ru : Counts h r → Ruled (named y h) r := fun c => ruled_named.mpr ⟨c.here, (all _).mpr ⟨r, c, pr, rfl⟩, pr⟩
    have st : ∀ a, r.Within a → (Stands (named y h) r.by_ r.part .manage r.cited a ↔ Stands h r.by_ r.part .manage r.cited a) := fun a wi =>
      have near : ∀ q : Rule, q.level < a.seat → About q r.by_ r.part .manage → (Counts (named y h) q ↔ Counts h q) := fun q lt ab =>
        ih q (Nat.lt_of_lt_of_le lt wi.1) (ab.1.1.trans pr)
      ⟨stands_near near, stands_near fun q lt ab => (near q lt ab).symm⟩
    constructor
    · intro c; rw [counts_iff] at c ⊢
      exact ⟨⟨(ruled_named.mp c.1.1).1, c.1.2⟩, c.2.imp id fun ⟨a, s, wi⟩ => ⟨a, (st a wi).mp s, wi⟩⟩
    · intro c; have here := ru c; rw [counts_iff] at c ⊢
      exact ⟨⟨here, c.1.2⟩, c.2.imp id fun ⟨a, s, wi⟩ => ⟨a, (st a wi).mpr s, wi⟩⟩
  refine ⟨fun r pr => (counts_heard r).trans (cn r pr), fun r pr => ⟨fun m => (ruled_by.mp m).1, fun hr => ruled_by.mpr ⟨hr, pr, ?_⟩⟩⟩
  by_cases t : r.name ∈ y.told
  · exact .inl t
  refine .inr fun c => t ?_
  have : Counts h r := by
    -- It would count beside the named ones, so it counts here.
    rw [counts_iff] at c ⊢
    refine ⟨⟨hr, c.1.2⟩, c.2.imp id fun ⟨a, s, wi⟩ => ⟨a, stands_near (fun q lt ab => ?_) s, wi⟩⟩
    have lt := Nat.lt_of_lt_of_le lt wi.1
    exact (above_stays q (fun e => by subst e; exact Nat.lt_irrefl _ lt) (Nat.le_of_lt lt)).trans (cn q (ab.1.1.trans pr))
  exact (all _).mpr ⟨r, this, pr, rfl⟩

/-! ### One rule more -/

theorem ruled_more {h : List Fact} {r q : Rule} (ne : q ≠ r) : Ruled (.rule r :: h) q ↔ Ruled h q := by simp [Ruled, ne]
/-- **A rule matters only for what takes the right that it is about.** Everything said about a right that `first` takes counts as it did, unless the new rule is
    about such a right. -/
theorem beyond {h : List Fact} {ok : Rule → Prop} {first : Who → Part → Kind → Cite → Prop} {r : Rule} (all : ∀ q, Counts h q ∨ Counts (.rule r :: h) q → ok q)
    (no : ∀ c, ¬ Takes ok first r.who r.part r.kind c) : ∀ q : Rule, (∃ c, Takes ok first q.who q.part q.kind c) → (Counts (.rule r :: h) q ↔ Counts h q) := by
  refine byLevel fun q ih ⟨c, t⟩ => ?_
  refine (Classical.em (Counts h q ∨ Counts (.rule r :: h) q)).elim (fun either => ?_) fun x => iff_of_false (fun c => x (.inr c)) fun c => x (.inl c)
  rw [counts_iff, counts_iff, ruled_more fun (e : q = r) => no c (e ▸ t)]
  refine and_congr_right fun here => or_congr Iff.rfl (exists_congr fun a => and_congr_left fun wi => ?_)
  have near : ∀ s : Rule, s.level < a.seat → About s q.by_ q.part .manage → (Counts (.rule r :: h) s ↔ Counts h s) := fun s lt ab =>
    ih s (Nat.lt_of_lt_of_le lt wi.1) ⟨_, by rw [ab.2.1, ab.1.1, ab.2.2]; exact .rule q c t (all q either)⟩
  exact ⟨stands_near near, stands_near fun s lt ab => (near s lt ab).symm⟩
/-- So a right that `first` takes stands for the same people, by the same permissions. -/
theorem beyond_right {h : List Fact} {ok : Rule → Prop} {first : Who → Part → Kind → Cite → Prop} {r : Rule}
    (all : ∀ q, Counts h q ∨ Counts (.rule r :: h) q → ok q) (no : ∀ c, ¬ Takes ok first r.who r.part r.kind c) {w p k n c} (t : Takes ok first w p k c) (a : Rule) :
    Stands (.rule r :: h) w p k n a ↔ Stands h w p k n a := by
  have near : ∀ s : Rule, About s w p k → (Counts (.rule r :: h) s ↔ Counts h s) := fun s ab => beyond all no s ⟨c, by rw [ab.2.1, ab.1.1, ab.2.2]; exact t⟩
  exact ⟨stands_near fun s _ ab => near s ab, stands_near fun s _ ab => (near s ab).symm⟩
/-- What `y`, on which `e` rests, takes by itself. -/
theorem uses_first {h k : List Fact} {e y : Edit} (u : Under h e y) : Uses h k e y.author y.part .write ⟨y.name, y.permits⟩ ∧
    (Recalls h y → Uses h k e y.author y.part .read ⟨y.name, y.permits⟩) :=
  ⟨.first _ _ _ _ ⟨y, u, rfl, rfl, rfl, .inl rfl⟩, fun re => .first _ _ _ _ ⟨y, u, rfl, rfl, rfl, .inr ⟨rfl, re⟩⟩⟩
/-- `CHEAT_3` for what counts: a rule touches only work that used the right that it is about. -/
theorem touches_only {h : List Fact} {r : Rule} {e : Edit} (no : ∀ c, ¬ Uses h (.rule r :: h) e r.who r.part r.kind c) : Good (.rule r :: h) e ↔ Good h e := by
  have acts : ∀ x, Said (.rule r :: h) x ↔ Said h x := fun x => by simp [Said]
  refine local_good (Under h e) (fun _ _ x _ => acts x) (fun y u x m s => under_closed u m ((acts x).mp s)) (fun y u _ => ?_) (fun y u _ re => ?_) e (.inl rfl)
  · exact or_congr Iff.rfl (exists_congr fun a => beyond_right (fun _ => id) no (uses_first u).1 a)
  · have re : Recalls h y := by obtain ⟨x, sx, q⟩ := re; exact ⟨x, (acts x).mp sx, q⟩
    exact or_congr Iff.rfl (exists_congr fun a => and_congr (beyond_right (fun _ => id) no ((uses_first u).2 re) a) Iff.rfl)
/-- `RIGHTS_16` for what counts: whoever may not manage that part, for this very rule and all that it claims, changes nothing by it. -/
theorem no_right {h : List Fact} {r : Rule} (nf : r.by_ ≠ founder) (no : ∀ a, Stands h r.by_ r.part .manage r.cited a → ¬ r.Within a) :
    ∀ q, Counts (.rule r :: h) q ↔ Counts h q := idle fun c =>
  have ⟨a, st, wi⟩ := (counts_iff.mp c).2.resolve_left nf; no a ((above_stands (r := r) wi.1).mp st) wi
/-- What counts goes on counting where its rights do, for it and all that it rests on. -/
theorem good_on {h k : List Fact} (P : Edit → Prop) (acts : ∀ x, Said h x ↔ Said k x) (closed : ∀ y, P y → ∀ x, x.name ∈ y.needs → Said h x → P x)
    (may : ∀ y, P y → Good h y → MayWrite k y) (back : ∀ y, P y → Good h y → Recalls h y → MayRecall k y.author y.part y.cited) {e : Edit} (g : Good h e) :
    P e → Good k e := by
  induction g with
  | mk e made straight may' back' covered found here rest ih =>
    intro pe
    have g : Good h e := .mk e made straight may' back' covered found here rest
    exact .build made (fun x sx => straight x ((acts x).mpr sx)) (may e pe g) (fun ⟨x, sx, q⟩ => back e pe g ⟨x, (acts x).mpr sx, q⟩)
      (fun n hn => (covered n hn).imp fun x q => ⟨(acts x).mp q.1, q.2⟩)
      fun n hn => ⟨found n, (acts _).mp (here n hn).1, (here n hn).2, ih n hn (closed e pe _ ((here n hn).2.symm ▸ hn) (here n hn).1)⟩
/-- A permission goes on standing when more rules count, and no more endings. -/
theorem stands_grows {ok ok' : Rule → Prop} {w p k n a} (up : ∀ q : Rule, q.level < a.seat → About q w p k → ok q → ok' q)
    (still : ∀ d : Rule, d.level < a.seat → About d w p k → ok' d → d.allow = false → ok d) (x : StandsBy ok w p k n a) : StandsBy ok' w p k n a := by
  obtain ⟨ha, ab, al, cv, b, tb, all⟩ := x
  exact ⟨up a (lower ab.1 al) ab ha, ab, al, cv, b, through_up (fun q l b => up q l (ab.of b)) tb, fun d hd en =>
    all d ⟨still d en.1 hd.2.1 hd.1 hd.2.2.1, hd.2.1, hd.2.2.1, fun c hc abc alc ov => hd.2.2.2 c (up c (Nat.lt_of_le_of_lt ov.2.1 en.1) abc hc) abc alc ov⟩ en⟩
/-- `CHEAT_5` for what counts: what stood goes on standing when more rules come, if no refusal comes and none that was here takes effect. -/
theorem grows {h k : List Fact} (more : ∀ r, Ruled h r → Ruled k r) (still : ∀ d, Counts k d → d.allow = false → Counts h d) : ∀ r, Counts h r → Counts k r := by
  refine byLevel fun r ih c => ?_
  rw [counts_iff] at c ⊢
  exact ⟨⟨more r c.1.1, c.1.2⟩, c.2.imp id fun ⟨a, s, wi⟩ => ⟨a, stands_grows (fun q lt _ => ih q (Nat.lt_of_lt_of_le lt wi.1)) (fun d _ _ => still d) s, wi⟩⟩
/-- `RIGHTS_8` for what counts: an ending costs nothing that it lists, down to the rules that something rests on, unless it makes a refusal count again. -/
theorem listed_stays {h : List Fact} {d : Rule} {e : Edit} (ending : d.allow = false) (quiet : ¬ Wakes h (.rule d :: h)) (g : Good h e)
    (lists : ∀ c, Uses h h e d.who d.part d.kind c → c.act ∈ d.known) : Good (.rule d :: h) e := by
  have acts : ∀ x, Said (.rule d :: h) x ↔ Said h x := fun x => by simp [Said]
  -- What refuses with `d` there is `d`, or refused before.
  have old : ∀ q, Counts (.rule d :: h) q → q.allow = false → q = d ∨ Counts h q := fun q c al => by
    refine (Classical.em (q = d)).imp_right fun ne => Classical.byContradiction fun no => quiet ⟨q, (ruled_more ne).mp c.here, al, no, c⟩
  have step : ∀ {w p k n a} {c : Cite}, Uses h h e w p k c → n = some c →
      (∀ q : Rule, q.level < a.seat → About q w p k → Counts h q → Counts (.rule d :: h) q) → Stands h w p k n a → Stands (.rule d :: h) w p k n a := by
    intro w p k n a c u is up ⟨ha, ab, al, cv, b, tb, all⟩
    refine ⟨up a (ab.1.2.2.2 al) ab ha, ab, al, cv, b, through_up (fun q l b => up q l (ab.of b)) tb, fun x hx en => ?_⟩
    rcases old x hx.1 hx.2.2.1 with rfl | hc
    · have ⟨o, wh, ki⟩ := hx.2.1
      have := o.1; subst this wh ki
      exact ⟨c, is, lists c u⟩
    · exact all x ⟨hc, hx.2.1, hx.2.2.1, fun c hc abc alc ov => hx.2.2.2 c (up c (Nat.lt_of_le_of_lt ov.2.1 en.1) abc hc) abc alc ov⟩ en
  have up : ∀ q : Rule, (∃ c, Uses h h e q.who q.part q.kind c) → Counts h q → Counts (.rule d :: h) q := by
    refine byLevel fun q ih ⟨c, t⟩ hq => ?_
    have t' : Uses h h e q.by_ q.part .manage ⟨q.name, q.permits⟩ := .rule q c t (.inl hq)
    rw [counts_iff] at hq ⊢
    refine ⟨⟨⟨List.mem_cons_of_mem _ hq.1.1.1, hq.1.1.2⟩, hq.1.2⟩, hq.2.imp id fun ⟨a, st, wi⟩ => ⟨a, ?_, wi⟩⟩
    exact step t' rfl (fun s lt ab hs => ih s (Nat.lt_of_lt_of_le lt wi.1) ⟨_, by rw [ab.2.1, ab.1.1, ab.2.2]; exact t'⟩ hs) st
  have right : ∀ {y : Edit} {k a}, Uses h h e y.author y.part k ⟨y.name, y.permits⟩ → Stands h y.author y.part k y.cited a →
      Stands (.rule d :: h) y.author y.part k y.cited a := fun {y k a} u st =>
    step u rfl (fun s _ ab hs => up s ⟨_, by rw [ab.2.1, ab.1.1, ab.2.2]; exact u⟩ hs) st
  exact good_on (Under h e) (fun x => (acts x).symm) (fun _ u _ m s => under_closed u m s) (fun y u g => g.isMay.imp id fun ⟨a, st⟩ => ⟨a, right (uses_first u).1 st⟩)
    (fun y u g re => (g.isBack re).imp id fun ⟨a, st, pa⟩ => ⟨a, right ((uses_first u).2 re) st, pa⟩) g (.inl rfl)
end Ecrdt
