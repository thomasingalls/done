import Correct
/-! Facts about the model used by the proofs that it meets the specification. -/
namespace Ecrdt.Model

theorem Same.said {a b : List Fact} (s : Same a b) (x : Edit) : Said a x ↔ Said b x := and_congr (s _) Iff.rfl
theorem Same.ruled {a b : List Fact} (s : Same a b) (x : Rule) : Ruled a x ↔ Ruled b x := and_congr (s _) Iff.rfl

theorem ok_iff (h : List Fact) (e : Edit) : ok h e = true ↔ Good h e := by
  rw [ok, beq_iff_eq, accepted_iff]

/-- Only the rules about a right matter for it: which of them count, and which could once be made. -/
theorem granted_near {a b : List Fact} {w p k n} (s : ∀ r, About r w p k → (Counts a r ↔ Counts b r)) :
    GrantedBy (Counts a) w p k n ↔ GrantedBy (Counts b) w p k n :=
  or_congr Iff.rfl (exists_congr fun r => ⟨fun ⟨x, y, q⟩ => ⟨(s r y).mp x, y, q⟩, fun ⟨x, y, q⟩ => ⟨(s r y).mpr x, y, q⟩⟩)
theorem ending_near {a b : List Fact} {w p k} (s : ∀ r, About r w p k → (Counts a r ↔ Counts b r)) (d : Rule) : Ending a w p k d ↔ Ending b w p k d :=
  ⟨fun ⟨x, y, al, no⟩ => ⟨(s d y).mp x, y, al, fun c hc ab => no c ((s c ab).mpr hc) ab⟩,
    fun ⟨x, y, al, no⟩ => ⟨(s d y).mpr x, y, al, fun c hc ab => no c ((s c ab).mp hc) ab⟩⟩
theorem stands_alike {a b : List Fact} {w p k n} (s : ∀ r, About r w p k → (Counts a r ↔ Counts b r)) (r : Rule) : Stands a w p k n r ↔ Stands b w p k n r :=
  ⟨stands_near fun q _ => s q, stands_near fun q _ ab => (s q ab).symm⟩
theorem allowed_near {a b : List Fact} {w p k n} (s : ∀ r, About r w p k → (Counts a r ↔ Counts b r)) : Allowed a w p k n ↔ Allowed b w p k n :=
  or_congr Iff.rfl (exists_congr (stands_alike s))
theorem recall_near {a b : List Fact} {w p n} (s : ∀ r, About r w p .read → (Counts a r ↔ Counts b r)) : MayRecall a w p n ↔ MayRecall b w p n :=
  or_congr Iff.rfl (exists_congr fun r => and_congr (stands_alike s r) Iff.rfl)
/-- Whether a cited permission has arrived is a matter of all rules about that person and that part. -/
theorem barred_near {a b : List Fact} {w p k n} (s : ∀ r j, About r w p j → (Counts a r ↔ Counts b r)) (t : ∀ r j, About r w p j → (Backed a r ↔ Backed b r)) :
    Barred a w p k n ↔ Barred b w p k n := by
  unfold Barred Arrived Fallen; rw [granted_near fun r => s r k]; simp only [ending_near fun r => s r k]
  have : ∀ m, (∃ r j, Backed a r ∧ About r w p j ∧ r.name = m) ↔ ∃ r j, Backed b r ∧ About r w p j ∧ r.name = m := fun m =>
    exists_congr fun r => exists_congr fun j => ⟨fun ⟨x, y, q⟩ => ⟨(t r j y).mp x, y, q⟩, fun ⟨x, y, q⟩ => ⟨(t r j y).mpr x, y, q⟩⟩
  simp only [this]
  refine or_congr Iff.rfl (exists_congr fun r => ?_)
  exact ⟨fun ⟨x, c, y, q⟩ => ⟨(t r k y).mp x, fun d => c ((s r k y).mpr d), y, q⟩, fun ⟨x, c, y, q⟩ => ⟨(t r k y).mpr x, fun d => c ((s r k y).mp d), y, q⟩⟩
/-- The same rules about a part here, the same ones count. What is said about other parts makes no difference. -/
theorem counts_part {a b : List Fact} {p} (rules : ∀ r : Rule, r.part = p → (Ruled a r ↔ Ruled b r)) : ∀ r : Rule, r.part = p → (Counts a r ↔ Counts b r) := by
  refine byLevel fun r ih pr => ?_
  rw [_root_.Ecrdt.counts_iff, _root_.Ecrdt.counts_iff, rules r pr]
  refine and_congr_right fun _ => or_congr Iff.rfl (exists_congr fun a => and_congr_left fun wi => ?_)
  have near : ∀ s : Rule, s.level < a.seat → About s r.by_ r.part .manage → _ := fun s lt ab => ih s (Nat.lt_of_lt_of_le lt wi.1) (ab.1.1.trans pr)
  exact ⟨stands_near near, stands_near fun s lt ab => (near s lt ab).symm⟩
theorem backed_part {a b : List Fact} {p} (rules : ∀ r : Rule, r.part = p → (Ruled a r ↔ Ruled b r)) (r : Rule) (pr : r.part = p) : Backed a r ↔ Backed b r := by
  have half : ∀ {a b : List Fact}, (∀ r : Rule, r.part = p → (Ruled a r ↔ Ruled b r)) → ∀ {r}, Backed a r → r.part = p → Backed b r := by
    intro a b rules r x; induction x with
    | first r hr is f => exact fun pr => .first r ((rules r pr).mp hr) is f
    | under r a hr is g wi _ ih => exact fun pr => .under r a ((rules r pr).mp hr) is g wi (ih (g.1.1.1.trans pr))
  exact ⟨fun x => half rules x pr, fun x => half (fun r pr => (rules r pr).symm) x pr⟩
/-- The same rules here, the same rules count. -/
theorem counts_same {a b : List Fact} (rules : ∀ r, Ruled a r ↔ Ruled b r) (r : Rule) : Counts a r ↔ Counts b r := counts_part (fun r _ => rules r) r rfl
theorem backed_same {a b : List Fact} (rules : ∀ r, Ruled a r ↔ Ruled b r) (r : Rule) : Backed a r ↔ Backed b r := backed_part (fun r _ => rules r) r rfl

/-- The verdict in full, reasons included, depends only on which acts are present and on who had which right. -/
theorem judge_by {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (gr : ∀ w p k n, GrantedBy (Counts a) w p k n ↔ GrantedBy (Counts b) w p k n)
    (al : ∀ w p k n, Allowed a w p k n ↔ Allowed b w p k n) (re : ∀ w p n, MayRecall a w p n ↔ MayRecall b w p n)
    (ba : ∀ w p k n, Barred a w p k n ↔ Barred b w p k n) : ∀ k e, judge k a e = judge k b e := by
  have act : ∀ p, someAct a p = someAct b p := fun p => by
    rw [Bool.eq_iff_iff, someAct_iff, someAct_iff]; simp only [acts]
  have gr : ∀ w p k n, granted a w p k n = granted b w p k n := fun w p k n => by rw [Bool.eq_iff_iff, granted_iff, granted_iff, gr]
  have pe : ∀ e, peeks a e = peeks b e := fun e => by
    have : ∀ w p n, recalls a w p n = recalls b w p n := fun w p n => by rw [Bool.eq_iff_iff, recalls_iff, recalls_iff, re]
    unfold peeks; simp only [this, act]
  have ou : ∀ e, out a e .write = out b e .write := fun e => by
    rw [Bool.eq_iff_iff, out_iff, out_iff]; exact and_congr (ba ..) (not_congr (al ..))
  intro k
  induction k with
  | zero => intro e; rfl
  | succ k ih =>
    have kn : known a = known b := funext fun n => act _
    intro e; unfold judge; simp only [act, gr, ou, ih, crosses, kn, pe]
theorem verdict_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (rules : ∀ r, Ruled a r ↔ Ruled b r) (e : Edit) :
    verdict a e = verdict b e :=
  judge_by acts (fun _ _ _ _ => granted_near fun x _ => counts_same rules x) (fun _ _ _ _ => allowed_near fun x _ => counts_same rules x)
    (fun _ _ _ => recall_near fun x _ => counts_same rules x) (fun _ _ _ _ => barred_near (fun x _ _ => counts_same rules x) fun x _ _ => backed_same rules x) _ e

theorem seen_eq (y : Edit) (h : List Fact) : seenBy y h = heardBy y h := by
  unfold seenBy heardBy; dsimp only
  refine congrFun (congrArg _ (funext fun f => ?_)) h
  cases f <;> simp [← counts_iff]
  rename_i r; by_cases q : r.part = y.part <;> simp [q]
theorem noHole_iff {h : List Fact} {y : Edit} : noHole h y = true ↔ NoHole h y := by
  unfold noHole NoHole; dsimp only
  simp only [everyRule_iff, Bool.or_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, counts_iff, Bool.and_eq_true, on_iff, List.contains_iff_mem, mem_rules, seen_eq]
  exact ⟨fun q r s c hs o m => ((q r c.here).resolve_left (not_not_intro c) s hs).resolve_left (not_not_intro ⟨o, m⟩),
    fun q r _ => (Classical.em _).symm.imp id fun c s hs => (Classical.em _).symm.imp id fun ⟨o, m⟩ => q r s c hs o m⟩
/-- What somebody had heard of depends only on the rules about their own part. -/
theorem heard_alike {a b : List Fact} {y : Edit} (rules : ∀ r : Rule, r.part = y.part → (Ruled a r ↔ Ruled b r)) :
    (∀ r, Ruled (heardBy y a) r ↔ Ruled (heardBy y b) r) ∧ (NoHole a y ↔ NoHole b y) := by
  have nm : ∀ q, Ruled (named y a) q ↔ Ruled (named y b) q := fun q => by
    rw [ruled_named, ruled_named]; exact and_congr_left fun x => rules q x.2
  have hb : ∀ r, Ruled (heardBy y a) r ↔ Ruled (heardBy y b) r := fun r => by
    have : ∀ q, Ruled (.rule r :: named y a) q ↔ Ruled (.rule r :: named y b) q := fun q => by
      have nm := nm q; unfold Ruled at nm ⊢; rw [List.mem_cons, List.mem_cons, or_and_right, or_and_right, nm]
    rw [ruled_by, ruled_by, counts_same this]; exact and_congr_left fun x => rules r x.1
  refine ⟨hb, forall_congr' fun r => forall_congr' fun s => ?_⟩
  simp only [counts_same hb, hb]
  exact forall_congr' fun _ => ⟨fun q hs o => q ((rules s o.1).mpr hs) o, fun q hs o => q ((rules s o.1).mp hs) o⟩
theorem past_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (rules : ∀ r, Ruled a r ↔ Ruled b r) (y x n) :
    wentPast a y x n = wentPast b y x n := by
  obtain ⟨r, hole⟩ := heard_alike (y := y) fun r _ => rules r
  have v : ∀ e, verdict (heardBy y a) e = verdict (heardBy y b) e := verdict_same (fun x => by rw [said_by, said_by, acts]) r
  have st : ∀ w p k n, stands (heardBy y a) w p k n = stands (heardBy y b) w p k n := fun w p k n => by
    rw [Bool.eq_iff_iff, stands_iff, stands_iff, (allowed_near fun x _ => counts_same r x)]
  have ho : noHole a y = noHole b y := by rw [Bool.eq_iff_iff, noHole_iff, noHole_iff, hole]
  unfold wentPast; simp only [seen_eq, v, st, ho]
theorem hides_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (rules : ∀ r, Ruled a r ↔ Ruled b r) (n x) : hides a n x = hides b n x := by
  have act : ∀ p, someAct a p = someAct b p := fun p => by
    rw [Bool.eq_iff_iff, someAct_iff, someAct_iff]; simp only [acts]
  unfold hides ok; simp only [act, verdict_same acts rules, past_same acts rules]
theorem cell_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (rules : ∀ r, Ruled a r ↔ Ruled b r) (n : Name) :
    cell a n = cell b n := by
  have act : ∀ p, someAct a p = someAct b p := fun p => by
    rw [Bool.eq_iff_iff, someAct_iff, someAct_iff]; simp only [acts]
  have v : ∀ e, verdict a e = verdict b e := verdict_same acts rules
  unfold cell made erased hidden ok
  have hd : ∀ n, hides a n = hides b n := fun n => funext (hides_same acts rules n)
  simp only [act, v, hd]

theorem made_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (n : Name) {p q : Edit → Bool} (e : ∀ x, p x = q x) :
    made a n p = made b n q := by
  unfold made
  rw [Bool.eq_iff_iff, someAct_iff, someAct_iff]; simp only [acts, e]

theorem act_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) {p q : Edit → Bool} (e : ∀ x, p x = q x) :
    someAct a p = someAct b q := by rw [Bool.eq_iff_iff, someAct_iff, someAct_iff]; simp only [acts, e]
theorem stands_same {a b : List Fact} (rules : ∀ r, Ruled a r ↔ Ruled b r) (w p k n) : stands a w p k n = stands b w p k n := by
  rw [Bool.eq_iff_iff, stands_iff, stands_iff, (allowed_near fun x _ => counts_same rules x)]
theorem ok_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (rules : ∀ r, Ruled a r ↔ Ruled b r) (e : Edit) :
    ok a e = ok b e := by unfold ok; rw [verdict_same acts rules]
theorem good_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (rules : ∀ r, Ruled a r ↔ Ruled b r) (e : Edit) :
    Good a e ↔ Good b e := by rw [← accepted_iff, ← accepted_iff, verdict_same acts rules]
theorem member_iff (h : List Fact) (w : Who) : member h w = true ↔ Member h w := by
  unfold member Member
  rw [Bool.or_eq_true, beq_iff_eq, someRule_iff]
  constructor
  · rintro (f | ⟨r, _, q⟩)
    · exact .inl f
    · rw [Bool.and_eq_true] at q; exact .inr ⟨r.part, r.kind, (stands_iff ..).mp q.2⟩
  · rintro (f | ⟨p, k, f | ⟨r, hr, ab, al, cv, no⟩⟩)
    · exact .inl f
    · exact .inl f
    · refine .inr ⟨r, hr.here, ?_⟩
      rw [Bool.and_eq_true, beq_iff_eq, stands_iff, ab.1.1, ab.2.2]
      exact ⟨ab.2.1, .inr ⟨r, hr, ab, al, cv, no⟩⟩

theorem known_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (n : Name) : known a n = known b n := act_same acts fun _ => rfl
theorem final_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (e : Edit) : final a e = final b e := by
  have k : known a = known b := funext (known_same acts)
  have c : crosses a e = crosses b e := act_same acts fun _ => rfl
  unfold final; rw [k, c]
theorem rule_same {a b : List Fact} (rules : ∀ r, Ruled a r ↔ Ruled b r) {p q : Rule → Bool} (e : ∀ x, p x = q x) : someRule a p = someRule b q := by
  rw [Bool.eq_iff_iff, someRule_iff, someRule_iff]; simp only [rules, e]
theorem counts_eq {a b : List Fact} (rules : ∀ r, Ruled a r ↔ Ruled b r) (r : Rule) : counts a r = counts b r := by
  rw [Bool.eq_iff_iff, counts_iff, counts_iff, counts_same rules]
theorem gap_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (rules : ∀ r, Ruled a r ↔ Ruled b r) (n : Name) : gap a n = gap b n := by
  have hd : ∀ p, heard a p n = heard b p n := fun p => rule_same rules fun _ => rfl
  unfold gap; rw [act_same acts fun x => by rw [verdict_same acts rules, stands_same rules, known_same acts, hd], rule_same rules fun r => by rw [counts_eq rules, hd]]
theorem clashes_same {a b : List Fact} (rules : ∀ r, Ruled a r ↔ Ruled b r) (w : Who) : clashes a w = clashes b w :=
  rule_same rules fun _ => by rw [rule_same rules fun _ => rfl]

/-! ### Names in order -/

theorem le_top {l : List Name} {n : Name} (m : n ∈ l) : n ≤ l.foldr max 0 := by
  induction l with
  | nil => cases m
  | cons y l ih =>
    rcases List.mem_cons.mp m with e | m
    · subst e; exact Nat.le_max_left _ _
    · exact Nat.le_trans (ih m) (Nat.le_max_right _ _)
theorem top_le {l : List Name} {m : Nat} (all : ∀ n ∈ l, n ≤ m) : l.foldr max 0 ≤ m := by
  induction l with
  | nil => exact Nat.zero_le _
  | cons y l ih => exact Nat.max_le.mpr ⟨all y (List.mem_cons.mpr (.inl rfl)), ih fun x hx => all x (List.mem_cons.mpr (.inr hx))⟩
theorem mem_inOrder {l : List Name} {n : Name} : n ∈ inOrder l ↔ n ∈ l := by
  unfold inOrder; rw [List.mem_filter, List.contains_iff_mem, List.mem_range]
  exact ⟨And.right, fun m => ⟨Nat.lt_succ_of_le (le_top m), m⟩⟩
theorem inOrder_sorted (l : List Name) : (inOrder l).Pairwise (· < ·) := List.pairwise_lt_range.filter _
theorem inOrder_nodup (l : List Name) : (inOrder l).Nodup := List.nodup_range.filter _
theorem inOrder_same {a b : List Name} (s : ∀ n, n ∈ a ↔ n ∈ b) : inOrder a = inOrder b := by
  have t : a.foldr max 0 = b.foldr max 0 := Nat.le_antisymm (top_le fun n m => le_top ((s n).mp m)) (top_le fun n m => le_top ((s n).mpr m))
  have c : a.contains = b.contains := funext fun n => by rw [Bool.eq_iff_iff, List.contains_iff_mem, List.contains_iff_mem, s]
  unfold inOrder; rw [t, c]
theorem names_of {α} {l : List α} {f : α → Name} {p : α → Bool} {n : Name} : n ∈ (l.filter p).map f ↔ ∃ x, (x ∈ l ∧ p x = true) ∧ f x = n := by
  simp only [List.mem_map, List.mem_filter]
/-- The highest name is there whenever anything is, nothing is higher, and it does not matter in what order the names came. -/
theorem highest {l : List Nat} {m : Nat} : l.max? = some m ↔ m ∈ l ∧ ∀ n ∈ l, n ≤ m := List.max?_eq_some_iff
theorem some_highest {l : List Nat} {n : Nat} (m : n ∈ l) : ∃ t, l.max? = some t := by
  cases l with
  | nil => cases m
  | cons a l => exact ⟨_, rfl⟩
theorem highest_same {a b : List Nat} (s : ∀ n, n ∈ a ↔ n ∈ b) : a.max? = b.max? := by
  have half : ∀ {a b : List Nat}, (∀ n, n ∈ a ↔ n ∈ b) → ∀ t, a.max? = some t → b.max? = some t := fun s t e =>
    have q := highest.mp e; highest.mpr ⟨(s t).mp q.1, fun n m => q.2 n ((s n).mpr m)⟩
  cases x : a.max? with
  | some t => exact (half s t x).symm
  | none => cases y : b.max? with
    | none => rfl
    | some t => rw [half (fun n => (s n).symm) t y] at x; cases x

theorem mem_page {h : List Fact} {p : Part} {n : Name} : n ∈ page h p ↔
    cell h n = .present ∧ ∃ x, Said h x ∧ x.name = n ∧ x.makes = true ∧ x.part = p ∧ Good h x := by
  unfold page; rw [mem_inOrder, names_of]
  simp only [mem_acts, Bool.and_eq_true, beq_iff_eq, ok_iff]
  constructor
  · rintro ⟨x, ⟨s, ⟨⟨a, b⟩, c⟩, d⟩, rfl⟩; exact ⟨d, x, s, rfl, a, b, c⟩
  · rintro ⟨d, x, s, rfl, a, b, c⟩; exact ⟨x, ⟨s, ⟨⟨a, b⟩, c⟩, d⟩, rfl⟩
theorem page_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (rules : ∀ r, Ruled a r ↔ Ruled b r) (p : Part) : page a p = page b p :=
  inOrder_same fun n => by
    have := mem_page (h := a) (p := p) (n := n); have := mem_page (h := b) (p := p) (n := n)
    unfold page at *; rw [mem_inOrder] at *; simp_all only [cell_same acts rules, good_same acts rules]
theorem credits_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (rules : ∀ r, Ruled a r ↔ Ruled b r) (n w) :
    credits a n w = credits b n w := made_same acts n fun x => by rw [ok_same acts rules]
theorem holdsIn_iff (h : List Fact) (w p) : holdsIn h w p = true ↔ ∃ k, Allowed h w p k none := by
  unfold holdsIn; rw [Bool.or_eq_true, Bool.or_eq_true, stands_iff, stands_iff, stands_iff]
  exact ⟨fun q => q.elim (·.elim (fun a => ⟨_, a⟩) fun a => ⟨_, a⟩) fun a => ⟨_, a⟩, fun ⟨k, a⟩ => by cases k <;> simp [a]⟩
theorem holdsIn_same {a b : List Fact} (rules : ∀ r, Ruled a r ↔ Ruled b r) (w p) : holdsIn a w p = holdsIn b w p := by
  unfold holdsIn; rw [stands_same rules, stands_same rules, stands_same rules]
theorem near_iff {w p l r} : near w p l r = true ↔ r.part = p ∧ (r.who = w ∨ r.kind = .manage ∧ r.who ∈ l) := by simp [near]
theorem mem_behind {h : List Fact} {w p m v} : v ∈ behind h w p (m + 1) ↔ ∃ r, Ruled h r ∧ near w p (behind h w p m) r = true ∧ r.by_ = v := by
  rw [behind, names_of]; simp only [mem_rules, and_assoc]
theorem more_there {α} {p q : α → Bool} : ∀ {l : List α} {x}, (∀ y ∈ l, p y = true → q y = true) → x ∈ l → q x = true → p x = false →
    (l.filter p).length < (l.filter q).length
  | y :: l, x, s, m, qx, px => by
    have le : (l.filter p).length ≤ (l.filter q).length := by
      rw [← List.countP_eq_length_filter, ← List.countP_eq_length_filter]; exact List.countP_mono_left fun z m => s z (List.mem_cons_of_mem _ m)
    have sy := s y (List.mem_cons_self ..)
    rcases List.mem_cons.mp m with rfl | m
    · simp only [List.filter_cons, px, qx, ite_true, List.length_cons]; exact Nat.lt_succ_of_le le
    · have := more_there (fun z m => s z (List.mem_cons_of_mem _ m)) m qx px
      cases e : p y <;> cases f : q y <;> simp_all; omega
/-- After as many rounds as there are rules nothing new is found. -/
theorem behind_done (h : List Fact) (w p) : ∀ v, v ∈ behind h w p ((rules h).length + 2) → v ∈ behind h w p ((rules h).length + 1) := by
  have up : ∀ m v, v ∈ behind h w p m → v ∈ behind h w p (m + 1) := by
    intro m; induction m with
    | zero => exact fun v m => by cases m
    | succ m ih =>
      intro v q
      obtain ⟨r, hr, n, e⟩ := mem_behind.mp q; have n := near_iff.mp n
      exact mem_behind.mpr ⟨r, hr, near_iff.mpr ⟨n.1, n.2.imp id fun x => ⟨x.1, ih _ x.2⟩⟩, e⟩
  have on : ∀ m, (∀ v, v ∈ behind h w p (m + 1) → v ∈ behind h w p m) → ∀ v, v ∈ behind h w p (m + 2) → v ∈ behind h w p (m + 1) := fun m s v q => by
    obtain ⟨r, hr, n, e⟩ := mem_behind.mp q; have n := near_iff.mp n
    exact mem_behind.mpr ⟨r, hr, near_iff.mpr ⟨n.1, n.2.imp id fun x => ⟨x.1, s _ x.2⟩⟩, e⟩
  have grow : ∀ m, (∀ v, v ∈ behind h w p (m + 1) → v ∈ behind h w p m) ∨ m < ((rules h).filter (near w p (behind h w p m))).length := by
    intro m; induction m with
    | zero =>
      refine Classical.or_iff_not_imp_right.mpr fun no v q => ?_
      obtain ⟨r, hr, n, _⟩ := mem_behind.mp q
      exact absurd (List.length_pos_of_mem (List.mem_filter.mpr ⟨mem_rules.mpr hr, n⟩)) no
    | succ m ih =>
      refine ih.elim (fun s => .inl (on m s)) fun lt => Classical.or_iff_not_imp_right.mpr fun no v q => Classical.byContradiction fun nv => no ?_
      obtain ⟨r, hr, n, e⟩ := mem_behind.mp q
      refine Nat.lt_of_le_of_lt lt (more_there (x := r) (fun r _ n => ?_) (mem_rules.mpr hr) n ?_)
      · have n := near_iff.mp n; exact near_iff.mpr ⟨n.1, n.2.imp id fun x => ⟨x.1, up _ _ x.2⟩⟩
      · exact Bool.eq_false_iff.mpr fun n => nv (mem_behind.mpr ⟨r, hr, n, e⟩)
  exact on _ ((grow _).resolve_right fun lt => absurd (List.length_filter_le ..) (Nat.not_le.mpr lt))
theorem about_iff {h : List Fact} {w r} : about h w r = true ↔ Concerns h w r := by
  constructor
  · have sound : ∀ m r, near w r.part (behind h w r.part m) r = true → Concerns h w r := by
      intro m; induction m with
      | zero => exact fun r n => .about r ((near_iff.mp n).2.resolve_right fun x => by cases x.2)
      | succ m ih =>
        intro r n
        rcases (near_iff.mp n).2 with e | ⟨k, i⟩
        · exact .about r e
        · obtain ⟨s, hs, n, e⟩ := mem_behind.mp i
          have := (near_iff.mp n).1
          exact .decides r s e.symm this.symm k hs (ih s (this ▸ n))
    exact sound _ r
  · intro c; induction c with
    | about r e => exact near_iff.mpr ⟨rfl, .inl e⟩
    | decides r s e pt k hs _ ih =>
      refine near_iff.mpr ⟨rfl, .inr ⟨k, behind_done h w _ _ (mem_behind.mpr ⟨s, hs, ?_, e.symm⟩)⟩⟩
      rw [pt]; exact ih
theorem concerns_mono {a b : List Fact} (rules : ∀ r, Ruled a r → Ruled b r) {w r} (c : Concerns a w r) : Concerns b w r := by
  induction c with
  | about r e => exact .about r e
  | decides r s e pt k hs _ ih => exact .decides r s e pt k (rules s hs) ih
theorem about_same {a b : List Fact} (rules : ∀ r, Ruled a r ↔ Ruled b r) (r w) : about a w r = about b w r := by
  rw [Bool.eq_iff_iff, about_iff, about_iff]; exact ⟨concerns_mono fun r => (rules r).mp, concerns_mono fun r => (rules r).mpr⟩
theorem released_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (rules : ∀ r, Ruled a r ↔ Ruled b r) (w : Who) (f : Fact) :
    released a w f = released b w f := by
  cases f with
  | content n c s =>
    have : ∀ w p n, recalls a w p n = recalls b w p n := fun w p n => by rw [Bool.eq_iff_iff, recalls_iff, recalls_iff, recall_near fun x _ => counts_same rules x]
    exact made_same acts n fun x => by rw [ok_same acts rules, stands_same rules, cell_same acts rules, this]
  | rule r => show (_ && (holdsIn a w r.part || _)) = (_ && (holdsIn b w r.part || _)); rw [holdsIn_same rules, about_same rules]
  | said x => exact congrArg (x.doc == home && ·) (holdsIn_same rules w x.part)
  | newer x => exact congrArg (x.doc == home && ·) (holdsIn_same rules w x.part)
  | _ => rfl

theorem holds_iff (h : List Fact) (n : Name) (c : Content) : holds h n c = true ↔
    ∃ s, Fact.content n c s ∈ h ∧ ∃ x, Said h x ∧ x.name = n ∧ x.makes = true ∧ x.lock = lockOf c s ∧ Good h x := by
  unfold holds
  rw [List.any_eq_true]
  constructor
  · rintro ⟨f, hf, pf⟩
    cases f <;> simp only [Bool.and_eq_true, beq_iff_eq, reduceCtorEq, made, someAct_iff, ok_iff] at pf
    obtain ⟨⟨rfl, rfl⟩, x, hx, ⟨hn, hm⟩, hl, hg⟩ := pf
    exact ⟨_, hf, x, hx, hn, hm, hl, hg⟩
  · rintro ⟨s, hf, x, hx, hn, hm, hl, hg⟩
    refine ⟨_, hf, ?_⟩
    rw [Bool.and_eq_true, Bool.and_eq_true, made, someAct_iff]
    refine ⟨⟨beq_self_eq_true _, beq_self_eq_true _⟩, x, hx, ?_⟩
    rw [Bool.and_eq_true, Bool.and_eq_true, Bool.and_eq_true, ok_iff]
    exact ⟨⟨beq_iff_eq.mpr hn, hm⟩, beq_iff_eq.mpr hl, hg⟩

/-- What is kept of what arrives: everything but what was made for another document. -/
def ours (h : List Fact) : List Fact := h.filter (!foreign ·)
theorem mem_ours {h : List Fact} {f} : f ∈ ours h ↔ f ∈ h ∧ foreign f = false := by unfold ours; rw [List.mem_filter, Bool.not_eq_true']
theorem said_ours {h : List Fact} {x} : Said (ours h) x ↔ Said h x := by
  unfold Said; rw [mem_ours]; simp only [foreign, bne_eq_false_iff_eq, and_assoc, and_self]
theorem ruled_ours {h : List Fact} {r} : Ruled (ours h) r ↔ Ruled h r := by
  unfold Ruled; rw [mem_ours]; simp only [foreign, bne_eq_false_iff_eq, and_assoc, and_self]
theorem newer_ours {h : List Fact} {e} : Newer (ours h) e ↔ Newer h e := by
  unfold Newer; rw [mem_ours]; simp only [foreign, bne_eq_false_iff_eq, and_assoc, and_self]
theorem content_ours {h : List Fact} {n c s} : Fact.content n c s ∈ ours h ↔ Fact.content n c s ∈ h := by rw [mem_ours]; simp [foreign]
theorem ours_append (a b : List Fact) : ours (a ++ b) = ours a ++ ours b := List.filter_append ..
theorem goOn_eq (s : List Fact) (ps : List Parcel) : library.goOn s ps = s ++ ours (unpack ps) := by
  induction ps generalizing s with
  | nil => exact (List.append_nil s).symm
  | cons p ps ih =>
    show library.goOn (s ++ ours p.facts) ps = _
    rw [ih, show unpack (p :: ps) = p.facts ++ unpack ps from rfl, ours_append, List.append_assoc]
theorem after_eq (ps : List Parcel) : library.after ps = ours (unpack ps) := by
  show library.goOn [] ps = _
  rw [goOn_eq]; rfl
theorem on_eq (h : List Fact) : library.on h = ours h := by
  show library.after [{ facts := h }] = ours h
  rw [after_eq]; exact congrArg ours (List.append_nil h)
end Ecrdt.Model
