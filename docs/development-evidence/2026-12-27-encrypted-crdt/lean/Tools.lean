import Correct
/-! Facts about the model used by the proofs that it meets the specification. -/
namespace Ecrdt.Model

theorem Same.said {a b : List Fact} (s : Same a b) (x : Edit) : Said a x ↔ Said b x := s _
theorem Same.ruled {a b : List Fact} (s : Same a b) (x : Rule) : Ruled a x ↔ Ruled b x := s _

theorem ok_iff (h : List Fact) (e : Edit) : ok h e = true ↔ Good h e := by
  rw [ok, beq_iff_eq, accepted_iff]

/-- Only the rules about a right matter for it. -/
theorem granted_near {a b : List Fact} {w p k n} (s : ∀ r, About r w p k → (Ruled a r ↔ Ruled b r)) : Granted a w p k n ↔ Granted b w p k n :=
  or_congr Iff.rfl (exists_congr fun r => ⟨fun ⟨x, y, q⟩ => ⟨(s r y).mp x, y, q⟩, fun ⟨x, y, q⟩ => ⟨(s r y).mpr x, y, q⟩⟩)
theorem barred_near {a b : List Fact} {w p k n} (s : ∀ r, About r w p k → (Ruled a r ↔ Ruled b r)) : Barred a w p k n ↔ Barred b w p k n := by
  unfold Barred; rw [granted_near s]
  exact exists_congr fun r => ⟨fun ⟨x, y, q⟩ => ⟨(s r y).mp x, y, q⟩, fun ⟨x, y, q⟩ => ⟨(s r y).mpr x, y, q⟩⟩
theorem stands_near {a b : List Fact} {w p k n} (s : ∀ r, About r w p k → (Ruled a r ↔ Ruled b r)) (r : Rule) : Stands a w p k n r ↔ Stands b w p k n r :=
  ⟨fun ⟨x, y, al, cv, no⟩ => ⟨(s r y).mp x, y, al, cv, fun d hd ab => no d ((s d ab).mpr hd) ab⟩,
    fun ⟨x, y, al, cv, no⟩ => ⟨(s r y).mpr x, y, al, cv, fun d hd ab => no d ((s d ab).mp hd) ab⟩⟩
theorem allowed_near {a b : List Fact} {w p k n} (s : ∀ r, About r w p k → (Ruled a r ↔ Ruled b r)) : Allowed a w p k n ↔ Allowed b w p k n :=
  or_congr Iff.rfl (exists_congr (stands_near s))
theorem recall_near {a b : List Fact} {w p n} (s : ∀ r, About r w p .read → (Ruled a r ↔ Ruled b r)) : MayRecall a w p n ↔ MayRecall b w p n :=
  or_congr Iff.rfl (exists_congr fun r => and_congr (stands_near s r) Iff.rfl)

/-- The verdict in full, reasons included, depends only on which acts and rules are present. -/
theorem judge_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (rules : ∀ r, Ruled a r ↔ Ruled b r) :
    ∀ k e, judge k a e = judge k b e := by
  have act : ∀ p, someAct a p = someAct b p := fun p => by
    rw [Bool.eq_iff_iff, someAct_iff, someAct_iff]; simp only [acts]
  have gr : ∀ w p k n, granted a w p k n = granted b w p k n := fun w p k n => by
    rw [Bool.eq_iff_iff, granted_iff, granted_iff, (granted_near fun x _ => rules x)]
  have st : ∀ w p k n, stands a w p k n = stands b w p k n := fun w p k n => by
    rw [Bool.eq_iff_iff, stands_iff, stands_iff, (allowed_near fun x _ => rules x)]
  have pe : ∀ e, peeks a e = peeks b e := fun e => by
    have : ∀ w p n, recalls a w p n = recalls b w p n := fun w p n => by rw [Bool.eq_iff_iff, recalls_iff, recalls_iff, recall_near fun x _ => rules x]
    unfold peeks; simp only [this, act]
  have ba : ∀ w p k n, barred a w p k n = barred b w p k n := fun w p k n => by
    rw [Bool.eq_iff_iff, barred_iff, barred_iff, (barred_near fun x _ => rules x)]
  intro k
  induction k with
  | zero => intro e; rfl
  | succ k ih =>
    have kn : known a = known b := funext fun n => act _
    intro e; unfold judge; simp only [act, gr, st, ba, ih, crosses, kn, pe]

theorem verdict_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (rules : ∀ r, Ruled a r ↔ Ruled b r) (e : Edit) :
    verdict a e = verdict b e := judge_same acts rules _ e

theorem said_upTo {s : Nat} {h : List Fact} {x : Edit} : Said (upTo s h) x ↔ Said h x := by unfold Said upTo; rw [List.mem_filter]; simp
theorem ruled_upTo {s : Nat} {h : List Fact} {r : Rule} : Ruled (upTo s h) r ↔ Ruled h r ∧ r.turn ≤ s := by
  unfold Ruled upTo; rw [List.mem_filter]; simp
theorem past_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (rules : ∀ r, Ruled a r ↔ Ruled b r) (y x n) :
    wentPast a y x n = wentPast b y x n := by
  have r : ∀ s r, Ruled (upTo s a) r ↔ Ruled (upTo s b) r := fun s r => by rw [ruled_upTo, ruled_upTo, rules]
  have v : ∀ s e, verdict (upTo s a) e = verdict (upTo s b) e := fun s e => verdict_same (fun x => by rw [said_upTo, said_upTo, acts]) (r s) e
  have st : ∀ s w p k n, stands (upTo s a) w p k n = stands (upTo s b) w p k n := fun s w p k n => by
    rw [Bool.eq_iff_iff, stands_iff, stands_iff, (allowed_near fun x _ => (r s) x)]
  unfold wentPast; simp only [v, st]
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
      rw [Bool.and_eq_true, beq_iff_eq, stands_iff, ab.2.2.2.1, ab.2.2.2.2]
      exact ⟨ab.2.2.1, .inr ⟨r, hr, ab, al, cv, no⟩⟩

theorem known_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (n : Name) : known a n = known b n := act_same acts fun _ => rfl
theorem final_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (e : Edit) : final a e = final b e := by
  have k : known a = known b := funext (known_same acts)
  have c : crosses a e = crosses b e := act_same acts fun _ => rfl
  unfold final; rw [k, c]
theorem gap_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (rules : ∀ r, Ruled a r ↔ Ruled b r) (n : Name) : gap a n = gap b n := by
  unfold gap; rw [known_same acts, act_same acts fun x => by rw [verdict_same acts rules, stands_same rules]]
theorem caught_same {a b : List Fact} (rules : ∀ r, Ruled a r ↔ Ruled b r) (w : Who) : caught a w = caught b w := by
  have act : ∀ p, someRule a p = someRule b p := fun p => by
    rw [Bool.eq_iff_iff, someRule_iff, someRule_iff]; simp only [rules]
  unfold caught; simp only [act]

theorem le_top {h : List Fact} {x : Edit} (m : Said h x) : x.name ≤ topName h := by
  unfold topName; rw [← mem_acts] at m
  generalize acts h = l at m ⊢
  induction l with
  | nil => cases m
  | cons y l ih =>
    rcases List.mem_cons.mp m with e | m
    · subst e; exact Nat.le_max_left _ _
    · exact Nat.le_trans (ih m) (Nat.le_max_right _ _)
theorem top_le {h : List Fact} {m : Nat} (all : ∀ x, Said h x → x.name ≤ m) : topName h ≤ m := by
  unfold topName; simp only [← mem_acts] at all
  generalize acts h = l at all ⊢
  induction l with
  | nil => exact Nat.zero_le _
  | cons y l ih => exact Nat.max_le.mpr ⟨all y (List.mem_cons.mpr (.inl rfl)), ih fun x hx => all x (List.mem_cons.mpr (.inr hx))⟩
theorem top_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) : topName a = topName b :=
  Nat.le_antisymm (top_le fun x hx => le_top ((acts x).mp hx)) (top_le fun x hx => le_top ((acts x).mpr hx))
/-- The one with the highest number is there whenever anything is, and nothing has a higher one. -/
theorem most {α} {f : α → Nat} {l : List α} {x : α} (m : x ∈ l) : ∃ y, l.maxOn? f = some y ∧ y ∈ l ∧ f x ≤ f y :=
  have some := List.isSome_maxOn?_of_mem (f := f) m
  ⟨_, (Option.some_get some).symm, List.maxOn?_mem (Option.some_get some).symm, List.le_apply_get_maxOn?_of_mem m⟩
theorem newest_spec (h : List Fact) (p : Rule → Bool) : (∀ r, newest h p = some r → Ruled h r ∧ p r = true) ∧
    ∀ s, Ruled h s → p s = true → ∃ r, newest h p = some r ∧ s.turn ≤ r.turn := by
  have mem : ∀ r, r ∈ (rules h).filter p ↔ Ruled h r ∧ p r = true := fun r => by rw [List.mem_filter, mem_rules]
  exact ⟨fun r e => (mem r).mp (List.maxOn?_mem e), fun s hs ps => by obtain ⟨r, e, _, le⟩ := most ((mem s).mpr ⟨hs, ps⟩); exact ⟨r, e, le⟩⟩
theorem page_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (rules : ∀ r, Ruled a r ↔ Ruled b r) (p : Part) :
    page a p = page b p := by
  unfold page; rw [top_same acts]
  congr 1; funext n
  rw [cell_same acts rules, made_same acts n fun x => by rw [ok_same acts rules]]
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
  | rule r => show (holdsIn a w r.part || _) = (holdsIn b w r.part || _); rw [holdsIn_same rules]
  | said x => exact holdsIn_same rules w x.part
  | newer x => exact holdsIn_same rules w x.part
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

theorem goOn_eq (s : List Fact) (ps : List Parcel) : library.goOn s ps = s ++ unpack ps := by
  induction ps generalizing s with
  | nil => exact (List.append_nil s).symm
  | cons p ps ih =>
    show library.goOn (s ++ p.facts) ps = _
    rw [ih]; simp only [unpack, List.flatMap_cons, List.append_assoc]; rfl
theorem after_eq (ps : List Parcel) : library.after ps = unpack ps := by
  show library.goOn [] ps = _
  rw [goOn_eq]; rfl
theorem on_eq (h : List Fact) : library.on h = h := by
  show library.after [{ facts := h }] = h
  rw [after_eq]; exact List.append_nil h
end Ecrdt.Model
