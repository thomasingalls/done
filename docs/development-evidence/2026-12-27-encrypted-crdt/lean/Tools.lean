import Correct
/-! Facts about the model used by the proofs that it meets the specification. -/
namespace Ecrdt.Model

theorem Same.said {a b : List Fact} (s : Same a b) (x : Edit) : Said a x ↔ Said b x := and_congr (s _) Iff.rfl
theorem Same.ruled {a b : List Fact} (s : Same a b) (x : Rule) : Ruled a x ↔ Ruled b x := and_congr (s _) Iff.rfl

theorem ok_iff (h : List Fact) (e : Edit) : ok h e = true ↔ Good h e := by
  rw [ok, beq_iff_eq, accepted_iff]

/-- Only the rules about a right matter for it. -/
theorem granted_near {a b : List Fact} {w p k n} (s : ∀ r, About r w p k → (Ruled a r ↔ Ruled b r)) : Granted a w p k n ↔ Granted b w p k n :=
  or_congr Iff.rfl (exists_congr fun r => ⟨fun ⟨x, y, q⟩ => ⟨(s r y).mp x, y, q⟩, fun ⟨x, y, q⟩ => ⟨(s r y).mpr x, y, q⟩⟩)
theorem ending_near {a b : List Fact} {w p k} (s : ∀ r, About r w p k → (Ruled a r ↔ Ruled b r)) (d : Rule) : Ending a w p k d ↔ Ending b w p k d :=
  ⟨fun ⟨x, y, al, no⟩ => ⟨(s d y).mp x, y, al, fun c hc ab => no c ((s c ab).mpr hc) ab⟩,
    fun ⟨x, y, al, no⟩ => ⟨(s d y).mpr x, y, al, fun c hc ab => no c ((s c ab).mp hc) ab⟩⟩
theorem stands_near {a b : List Fact} {w p k n} (s : ∀ r, About r w p k → (Ruled a r ↔ Ruled b r)) (r : Rule) : Stands a w p k n r ↔ Stands b w p k n r :=
  ⟨fun ⟨x, y, al, cv, no⟩ => ⟨(s r y).mp x, y, al, cv, fun d e => no d ((ending_near s d).mpr e)⟩,
    fun ⟨x, y, al, cv, no⟩ => ⟨(s r y).mpr x, y, al, cv, fun d e => no d ((ending_near s d).mp e)⟩⟩
theorem allowed_near {a b : List Fact} {w p k n} (s : ∀ r, About r w p k → (Ruled a r ↔ Ruled b r)) : Allowed a w p k n ↔ Allowed b w p k n :=
  or_congr Iff.rfl (exists_congr (stands_near s))
theorem recall_near {a b : List Fact} {w p n} (s : ∀ r, About r w p .read → (Ruled a r ↔ Ruled b r)) : MayRecall a w p n ↔ MayRecall b w p n :=
  or_congr Iff.rfl (exists_congr fun r => and_congr (stands_near s r) Iff.rfl)
/-- Whether a cited permission has arrived is a matter of all rules about that person and that part. -/
theorem barred_near {a b : List Fact} {w p k n} (s : ∀ r j, About r w p j → (Ruled a r ↔ Ruled b r)) : Barred a w p k n ↔ Barred b w p k n := by
  unfold Barred Arrived; rw [granted_near fun r => s r k]; simp only [ending_near fun r => s r k]
  have : ∀ m, (∃ r j, Ruled a r ∧ About r w p j ∧ r.name = m) ↔ ∃ r j, Ruled b r ∧ About r w p j ∧ r.name = m := fun m =>
    exists_congr fun r => exists_congr fun j => ⟨fun ⟨x, y, q⟩ => ⟨(s r j y).mp x, y, q⟩, fun ⟨x, y, q⟩ => ⟨(s r j y).mpr x, y, q⟩⟩
  simp only [this]
theorem heard_near {a b : List Fact} {p} (s : ∀ r : Rule, r.On p → (Ruled a r ↔ Ruled b r)) (n) : Heard a p n ↔ Heard b p n :=
  exists_congr fun r => ⟨fun ⟨x, y, q⟩ => ⟨(s r y).mp x, y, q⟩, fun ⟨x, y, q⟩ => ⟨(s r y).mpr x, y, q⟩⟩
theorem hole_near {a b : List Fact} {y : Edit} (s : ∀ r : Rule, r.On y.part → (Ruled a r ↔ Ruled b r)) : NoHole a y ↔ NoHole b y :=
  have half : ∀ {a b : List Fact}, (∀ r : Rule, r.On y.part → (Ruled a r ↔ Ruled b r)) → NoHole a y → NoHole b y := fun s q r hr o m n hn k =>
    q r ((s r o).mpr hr) o m n hn ((heard_near s n).mpr k)
  ⟨half s, half fun r o => (s r o).symm⟩

/-- The verdict in full, reasons included, depends only on which acts are present and on who had which right. -/
theorem judge_by {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (gr : ∀ w p k n, Granted a w p k n ↔ Granted b w p k n)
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
  judge_by acts (fun _ _ _ _ => granted_near fun x _ => rules x) (fun _ _ _ _ => allowed_near fun x _ => rules x) (fun _ _ _ => recall_near fun x _ => rules x)
    (fun _ _ _ _ => barred_near fun x _ _ => rules x) _ e

theorem said_by {y : Edit} {h : List Fact} {x : Edit} : Said (heardBy y h) x ↔ Said h x := by unfold Said heardBy; rw [List.mem_filter]; simp
theorem ruled_by {y : Edit} {h : List Fact} {r : Rule} : Ruled (heardBy y h) r ↔ Ruled h r ∧ r.name ∈ y.told ∧ r.part = y.part := by
  unfold Ruled heardBy; rw [List.mem_filter]; simp [and_right_comm]
theorem noHole_iff {h : List Fact} {y : Edit} : noHole h y = true ↔ NoHole h y := by
  classical
  unfold noHole NoHole
  simp only [everyRule_iff, Bool.or_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, Bool.and_eq_true, on_iff, heard_iff, List.contains_iff_mem, List.all_eq_true,
    ← Decidable.imp_iff_not_or, and_imp]
theorem past_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (rules : ∀ r, Ruled a r ↔ Ruled b r) (y x n) :
    wentPast a y x n = wentPast b y x n := by
  have r : ∀ r, Ruled (heardBy y a) r ↔ Ruled (heardBy y b) r := fun r => by rw [ruled_by, ruled_by, rules]
  have v : ∀ e, verdict (heardBy y a) e = verdict (heardBy y b) e := verdict_same (fun x => by rw [said_by, said_by, acts]) r
  have st : ∀ w p k n, stands (heardBy y a) w p k n = stands (heardBy y b) w p k n := fun w p k n => by
    rw [Bool.eq_iff_iff, stands_iff, stands_iff, (allowed_near fun x _ => r x)]
  have ho : noHole a y = noHole b y := by rw [Bool.eq_iff_iff, noHole_iff, noHole_iff, hole_near fun r _ => rules r]
  unfold wentPast; simp only [v, st, ho]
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
  rw [Bool.eq_iff_iff, stands_iff, stands_iff, (allowed_near fun x _ => rules x)]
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
    · refine .inr ⟨r, hr, ?_⟩
      rw [Bool.and_eq_true, beq_iff_eq, stands_iff, ab.1.2.1, ab.2.2]
      exact ⟨ab.2.1, .inr ⟨r, hr, ab, al, cv, no⟩⟩

theorem known_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (n : Name) : known a n = known b n := act_same acts fun _ => rfl
theorem final_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (e : Edit) : final a e = final b e := by
  have k : known a = known b := funext (known_same acts)
  have c : crosses a e = crosses b e := act_same acts fun _ => rfl
  unfold final; rw [k, c]
theorem rule_same {a b : List Fact} (rules : ∀ r, Ruled a r ↔ Ruled b r) {p q : Rule → Bool} (e : ∀ x, p x = q x) : someRule a p = someRule b q := by
  rw [Bool.eq_iff_iff, someRule_iff, someRule_iff]; simp only [rules, e]
theorem gap_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (rules : ∀ r, Ruled a r ↔ Ruled b r) (n : Name) : gap a n = gap b n := by
  have hd : ∀ p, heard a p n = heard b p n := fun p => rule_same rules fun _ => rfl
  unfold gap; rw [act_same acts fun x => by rw [verdict_same acts rules, stands_same rules, known_same acts, hd], rule_same rules fun r => by rw [hd]]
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
  unfold holdsIn; rw [Bool.or_eq_true, stands_iff, stands_iff]
  exact ⟨fun q => q.elim (fun a => ⟨_, a⟩) fun a => ⟨_, a⟩, fun ⟨k, a⟩ => by cases k <;> simp [a]⟩
theorem holdsIn_same {a b : List Fact} (rules : ∀ r, Ruled a r ↔ Ruled b r) (w p) : holdsIn a w p = holdsIn b w p := by
  unfold holdsIn; rw [stands_same rules, stands_same rules]
theorem released_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (rules : ∀ r, Ruled a r ↔ Ruled b r) (w : Who) (f : Fact) :
    released a w f = released b w f := by
  cases f with
  | content n c s =>
    have : ∀ w p n, recalls a w p n = recalls b w p n := fun w p n => by rw [Bool.eq_iff_iff, recalls_iff, recalls_iff, recall_near fun x _ => rules x]
    exact made_same acts n fun x => by rw [ok_same acts rules, stands_same rules, cell_same acts rules, this]
  | rule r => show (_ && (holdsIn a w r.part || _)) = (_ && (holdsIn b w r.part || _)); rw [holdsIn_same rules]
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
