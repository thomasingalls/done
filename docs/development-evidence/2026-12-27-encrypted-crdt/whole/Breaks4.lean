import Breaks3
/-! Bad libraries for what counts: amounts that run out, bounds, what lies behind a lock, and kinds of data. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing}

/-! ## 11 and 12. One seat is given away twice

    Alice's phone gives the seat to Bob and her laptop gives it to Carol. **Both sit on it**, if nobody adds up what one decider gave away. The same happens if two words each say that there is one, and one is given
    away under each. -/

/-- Something that claims is judged as if it claimed nothing, once it was given what it asks for. `won` says when it was. -/
def Granted (won : Stage → Name → Name → Nat → Prop) (S : Stage) (r : Record) : Prop := ¬ r.isWord ∧ ¬ Listed S r ∧ ∃ c, r.claims = some c ∧ won S c.terms r.name c.much ∧ Good S { r with claims := none }
/-- As `Won`, but nobody asks whether a decider gave away more than there is. -/
def Twice (S : Stage) (n c : Name) (much : Nat) : Prop := ∃ s g ds need most sh, S.says s ∧ s.name = n ∧ s.body = .says (.terms g ds need most sh) ∧ Holds S s g ∧ 0 < need ∧
  ∃ l : List Who, l.Nodup ∧ need ≤ l.length ∧ ∀ d ∈ l, d ∈ ds ∧ Awarded S n d c much
/-- As `Won`, but nobody asks whether another word says how much there is of the same thing. -/
def Apart_ (S : Stage) (n c : Name) (much : Nat) : Prop := ∃ s g ds need left sh most, S.says s ∧ s.name = n ∧ s.body = .says (.terms g ds need most sh) ∧ (sh.map (·.1)).Nodup ∧ left + (sh.map (·.2)).sum = most ∧ 0 < need ∧
  ∃ l : List Who, l.Nodup ∧ need ≤ l.length ∧ ∀ d ∈ l, d ∈ ds ∧ Sound S n d left ∧ Awarded S n d c much
noncomputable abbrev grants (won : Stage → Name → Name → Nat → Prop) (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := judges K a o (saying (fun h p => Granted won (stage a h p)) .accepted a)
/-- Whoever asks for it. -/
def asks (n t : Name) : Record := { name := n, who := 0, claims := some ⟨t, 1⟩, body := .does [{ does := .make 0 {} }] }
def seats (n : Name) : Record := { name := n, who := 0, body := .says (.terms ⟨1, 0⟩ [0] 1 1 []) }
def awardOf (n t c : Name) : Record := { name := n, who := 0, body := .says (.award t c 1) }
section
variable {h : List Fact} (law : a.Lawful) (b : Begins a) (st : Still h) (few : h.length < 1000) (one : OneName h) (none_ : ∀ q x ns, .newer q x ns ∉ h)
  (plain : ∀ s w, Here h s → s.body = .says w → (∃ g ds n m sh, w = .terms g ds n m sh) ∨ ∃ t c k, w = .award t c k)
include law plain
theorem no_settle {p : Part} {s : Record} {q l} : (stage a h p).says s → s.body ≠ .says (.settle q l) := fun c bd => by
  rcases plain s _ (law.here c.1).1 bd with ⟨_, _, _, _, _, e⟩ | ⟨_, _, _, e⟩ <;> cases e
theorem asks_free {p : Part} {r : Record} : ¬ Listed (stage a h p) r := fun ⟨_, _, _, c, bd, _⟩ => no_settle law plain c bd
include b st few one none_
theorem asks_good (n t : Name) : Good (stage a h 1) { asks n t with claims := none } := by
  have mo := first_may law b st (r := { asks n t with claims := none }) rfl
  have big := b.room st (a := a) 0 1
  refine good_if ⟨rfl, (fun ⟨_, e⟩ => nomatch e), (fun e m b s d => by cases List.mem_singleton.mp m; cases d), fun _ => ⟨rfl, rfl, rfl⟩⟩ rfl rfl rfl rfl (fun e m c i d => by cases List.mem_singleton.mp m; cases d) mo.1 mo.2
    (fun ⟨_, _, _, i, _⟩ => none_ _ _ _ i) (fun ⟨_, _, _, c, bd, _⟩ => no_settle law plain c bd) (fun _ ⟨_, _, _, ⟨_, s⟩, _⟩ => ?_)
    (room_of (r := { asks n t with claims := none }) (Nat.lt_of_lt_of_le (show 0 < 1000 by decide) big) (Nat.lt_of_lt_of_le few big)) (fun x y tx ty => one x y tx.1 ty.1) (.zero _ rfl rfl) (flat_of rfl rfl) (fun i m => nomatch m) fun i m => nomatch m
  obtain ⟨_, _, _, bd, _⟩ := s.1.2.2
  rcases plain _ _ (law.here s.1.1.1).1 bd with ⟨_, _, _, _, _, e⟩ | ⟨_, _, _, e⟩ <;> cases e
/-- Two of them count, and there is one seat. -/
theorem grants_breaks {won : Stage → Name → Name → Nat → Prop} (hw : ∀ s w g ds n m sh, Here h s → s.body = .says w → w = .terms g ds n m sh → m ≤ 1) {n m t u : Name} (ne : n ≠ m)
    (hn : Here h (asks n t)) (hm : Here h (asks m u)) (tn : (stage a h 1).says (seats t)) (tu : (stage a h 1).says (seats u)) (wn : won (stage a h 1) t n 1) (wm : won (stage a h 1) u m 1) :
    ¬ CLAIM_3 a (grants won K a o) := by
  intro line
  have act : ∀ n t, ¬ (asks n t).isWord := fun _ _ ⟨_, e⟩ => nomatch e
  have acc : ∀ n t, Here h (asks n t) → won (stage a h 1) t n 1 → Acc (grants won K a o) ((grants won K a o).run mine (got h)) (asks n t) := fun n t _ w => by
    unfold Acc; rw [got_verdict _ (saying_stage law _ _).evidence]
    exact saying_yes ⟨act n t, asks_free law plain, _, rfl, w, asks_good law b st few one none_ plain n t⟩
  have about : ∀ v, (stage a h 1).says (seats v) → Regarding (stage a h 1) v ⟨1, 0⟩ := fun v x => ⟨seats v, [0], 1, 1, [], .inr x, rfl, rfl⟩
  have := line.1 mine (got h) 1 ⟨1, 0⟩ 1 (got_calm _) (got_one _ one) (by
    rw [got_stage law]; intro s ds need m sh c _ bd; exact hw s _ _ _ _ _ _ (law.here c.1).1 bd rfl) [(asks n t, 1), (asks m u, 1)] (by simp [asks, ne]) (by
    rw [got_stage law]
    intro x mx
    rcases List.mem_cons.mp mx with rfl | mx
    · exact ⟨⟨hn, rfl⟩, act n t, acc n t hn wn, t, rfl, about t tn⟩
    · cases List.mem_singleton.mp mx; exact ⟨⟨hm, rfl⟩, act m u, acc m u hm wm, u, rfl, about u tu⟩)
  rcases this with le | all
  · exact absurd le (show ¬ 2 ≤ 1 by decide)
  · have := all _ (.head _); rw [got_stage law] at this; exact asks_free law plain this
end
def Twice.world : List Fact := [.record (seats 2), .record (asks 3 2), .record (asks 4 2), .record (awardOf 5 2 3), .record (awardOf 6 2 4)]
theorem twice_breaks_CLAIM_3 (law : a.Lawful) (b : Begins a) : ¬ CLAIM_3 a (grants Twice K a o) := by
  have here : ∀ {s}, Here Twice.world s → s = seats 2 ∨ s = asks 3 2 ∨ s = asks 4 2 ∨ s = awardOf 5 2 3 ∨ s = awardOf 6 2 4 := fun x => by have := x.1; simpa [Twice.world] using this
  have st : Still Twice.world := fun s w x e => by rcases here x with rfl | rfl | rfl | rfl | rfl <;> cases e <;> rfl
  have own : OneName Twice.world := fun x y hx hy e => by rcases here hx with rfl | rfl | rfl | rfl | rfl <;> rcases here hy with rfl | rfl | rfl | rfl | rfl <;> first | rfl | exact nomatch e
  have plain : ∀ s w, Here Twice.world s → s.body = .says w → (∃ g ds n m sh, w = .terms g ds n m sh) ∨ ∃ t c k, w = .award t c k := fun s w x e => by
    rcases here x with rfl | rfl | rfl | rfl | rfl <;> cases e <;> first | exact .inl ⟨_, _, _, _, _, rfl⟩ | exact .inr ⟨_, _, _, rfl⟩
  have say : ∀ {s w}, .record s ∈ Twice.world → s.body = .says w → s.doc = home → s.who = 0 → s.part = 1 → (stage a Twice.world 1).says s := fun m e d w p => ⟨b.says st ⟨m, d⟩ e w, .inl p⟩
  have t2 := say (s := seats 2) (.head _) rfl rfl rfl rfl
  have won : ∀ n c, .record (awardOf n 2 c) ∈ Twice.world → Twice (stage a Twice.world 1) 2 c 1 := fun n c m =>
    ⟨seats 2, _, [0], 1, 1, [], t2, rfl, rfl, fun t _ _ _ _ c _ bd => .inl (by rcases here (law.here c.1).1 with rfl | rfl | rfl | rfl | rfl <;> cases bd; rfl), by decide, [0], by simp, by decide,
      fun d md => by cases List.mem_singleton.mp md; exact ⟨.head _, _, say m rfl rfl rfl rfl, rfl, rfl⟩⟩
  exact grants_breaks law b st (by decide) own (fun q x ns i => by simp [Twice.world] at i) plain (fun s w g ds n m sh x e e' => by subst e'; rcases here x with rfl | rfl | rfl | rfl | rfl <;> cases e; decide) (n := 3) (m := 4) (by decide)
    ⟨.tail _ (.head _), rfl⟩ ⟨.tail _ (.tail _ (.head _)), rfl⟩ t2 t2 (won 5 3 (by simp [Twice.world])) (won 6 4 (by simp [Twice.world]))
def Apart_.world : List Fact := [.record (seats 2), .record (seats 3), .record (asks 4 2), .record (asks 5 3), .record (awardOf 6 2 4), .record (awardOf 7 3 5)]
theorem apart_breaks_CLAIM_3 (law : a.Lawful) (b : Begins a) : ¬ CLAIM_3 a (grants Apart_ K a o) := by
  have here : ∀ {s}, Here Apart_.world s → s = seats 2 ∨ s = seats 3 ∨ s = asks 4 2 ∨ s = asks 5 3 ∨ s = awardOf 6 2 4 ∨ s = awardOf 7 3 5 := fun x => by have := x.1; simpa [Apart_.world] using this
  have st : Still Apart_.world := fun s w x e => by rcases here x with rfl | rfl | rfl | rfl | rfl | rfl <;> cases e <;> rfl
  have own : OneName Apart_.world := fun x y hx hy e => by rcases here hx with rfl | rfl | rfl | rfl | rfl | rfl <;> rcases here hy with rfl | rfl | rfl | rfl | rfl | rfl <;> first | rfl | exact nomatch e
  have plain : ∀ s w, Here Apart_.world s → s.body = .says w → (∃ g ds n m sh, w = .terms g ds n m sh) ∨ ∃ t c k, w = .award t c k := fun s w x e => by
    rcases here x with rfl | rfl | rfl | rfl | rfl | rfl <;> cases e <;> first | exact .inl ⟨_, _, _, _, _, rfl⟩ | exact .inr ⟨_, _, _, rfl⟩
  have say : ∀ {s w}, .record s ∈ Apart_.world → s.body = .says w → s.doc = home → s.who = 0 → s.part = 1 → (stage a Apart_.world 1).says s := fun m e d w p => ⟨b.says st ⟨m, d⟩ e w, .inl p⟩
  have won : ∀ n t c, .record (seats t) ∈ Apart_.world → .record (awardOf n t c) ∈ Apart_.world → (∀ d k, Awarded (stage a Apart_.world 1) t 0 d k → d = c ∧ k = 1) → Apart_ (stage a Apart_.world 1) t c 1 := fun n t c mt m only =>
    ⟨seats t, _, [0], 1, 1, [], 1, say mt rfl rfl rfl rfl, rfl, rfl, by simp, rfl, by decide, [0], by simp, by decide, fun d md => by
      cases List.mem_singleton.mp md
      refine ⟨.head _, fun l nd all => ?_, _, say m rfl rfl rfl rfl, rfl, rfl⟩
      match l, nd, all with
      | [], _, _ => exact Nat.zero_le _
      | [x], _, all => have := (only _ _ (all x (.head _))).2; simp [this]
      | x :: y :: _, nd, all =>
        have e1 := (only _ _ (all x (.head _))).1; have e2 := (only _ _ (all y (.tail _ (.head _)))).1
        simp [e1, e2] at nd⟩
  have aw : ∀ {t d c k}, Awarded (stage a Apart_.world 1) t d c k → (t = 2 ∧ c = 4 ∨ t = 3 ∧ c = 5) ∧ k = 1 := fun ⟨s, c, _, bd⟩ => by
    rcases here (law.here c.1).1 with rfl | rfl | rfl | rfl | rfl | rfl <;> cases bd <;> decide
  exact grants_breaks law b st (by decide) own (fun q x ns i => by simp [Apart_.world] at i) plain (fun s w g ds n m sh x e e' => by subst e'; rcases here x with rfl | rfl | rfl | rfl | rfl | rfl <;> cases e <;> decide) (n := 4) (m := 5) (by decide)
    ⟨.tail _ (.tail _ (.head _)), rfl⟩ ⟨.tail _ (.tail _ (.tail _ (.head _))), rfl⟩ (say (.head _) rfl rfl rfl rfl) (say (.tail _ (.head _)) rfl rfl rfl rfl)
    (won 6 2 4 (.head _) (by simp [Apart_.world]) fun d k q => ⟨((aw q).1.resolve_right fun e => nomatch e.1).2, (aw q).2⟩)
    (won 7 3 5 (.tail _ (.head _)) (by simp [Apart_.world]) fun d k q => ⟨((aw q).1.resolve_left fun e => nomatch e.1).2, (aw q).2⟩)
/-- Whatever it takes for a claim to be won, everything but CLAIM_3 and what says exactly what counts is kept. -/
theorem grants_keeps (won : Stage → Name → Name → Nat → Prop) (law : a.Lawful) (order : o.Lawful) : let L := grants won K a o; Shows K a o L ∧ Steady K a o L ∧ ByPart a L ∧ RIGHTS_5 a L ∧ KNOW_7 a L ∧ FORGET_25 a L ∧ COST_5 a L ∧ MOVE_4 a L := by
  have lo := saying_stage law (Granted won) .accepted
  have up : ∀ h p r, At h p r → r.WellMade → Listed (stage a h p) r → saying (fun h p => Granted won (stage a h p)) .accepted a h p r = .accepted := fun h p r x m li => by
    rw [saying_no fun w => w.2.1 li]; exact right_listed x m li
  have clear : ∀ {S r}, Granted won S r → ¬ Behind S r ∧ ¬ Over S r := fun w => by
    obtain ⟨c, _, _, g⟩ := w.2.2
    cases g with
    | settled _ _ l => exact absurd l w.2.1
    | fit _ _ cl => exact ⟨cl.2.1 .late, cl.2.1 .bound⟩
  refine ⟨shows_ law order, steady_ law lo.evidence, by_part law lo, over_RIGHTS_5 fun h p r _ w => ?_, over_KNOW_7 law up (same_words fun _ _ _ w => w.1), over_FORGET_25 law up fun h p r _ m be nl => ?_, over_COST_5 (fun h p r x act nl ov => ?_) (saying_bound nofun), over_MOVE_4 order fun h p r _ act e => .inr ?_⟩
  · rw [saying_no fun q => q.1 w]
  · rw [saying_no fun w => (clear w).1 be]; exact bad_ref m.acts (.ground r .late nl be)
  · rw [saying_no fun w => (clear w).2 ov]; exact right_over act nl ov
  · by_cases w : Granted won (stage a h p) r
    · obtain ⟨c, _, _, g⟩ := w.2.2; have := g.made; exact ⟨this.here, this.acts, this.fits, this.alone⟩
    · rw [saying_no w] at e; exact right_made act e
end Ecrdt.One
