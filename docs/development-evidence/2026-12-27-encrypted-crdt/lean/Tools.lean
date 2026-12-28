import Correct
/-! Facts about the model used by the proofs that it meets the specification. -/
namespace Ecrdt.Model

theorem Same.said {a b : List Fact} (s : Same a b) (x : Edit) : Said a x ↔ Said b x := s _
theorem Same.ruled {a b : List Fact} (s : Same a b) (x : Rule) : Ruled a x ↔ Ruled b x := s _

theorem ok_iff (h : List Fact) (e : Edit) : ok h e = true ↔ Good h e := by
  rw [ok, beq_iff_eq, accepted_iff]

theorem granted_same {a b : List Fact} (s : ∀ r, Ruled a r ↔ Ruled b r) (w p k n) : Granted a w p k n ↔ Granted b w p k n := by
  unfold Granted; simp only [s]
theorem barred_same {a b : List Fact} (s : ∀ r, Ruled a r ↔ Ruled b r) (w p k n) : Barred a w p k n ↔ Barred b w p k n := by
  unfold Barred; simp only [s]
theorem allowed_same {a b : List Fact} (s : ∀ r, Ruled a r ↔ Ruled b r) (w p k n) : Allowed a w p k n ↔ Allowed b w p k n := by
  unfold Allowed; simp only [s]

/-- The verdict in full, reasons included, depends only on which acts and rules are present. -/
theorem judge_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (rules : ∀ r, Ruled a r ↔ Ruled b r) :
    ∀ k e, judge k a e = judge k b e := by
  have act : ∀ p, someAct a p = someAct b p := fun p => by
    rw [Bool.eq_iff_iff, someAct_iff, someAct_iff]; simp only [acts]
  have gr : ∀ w p k n, granted a w p k n = granted b w p k n := fun w p k n => by
    rw [Bool.eq_iff_iff, granted_iff, granted_iff, granted_same rules]
  have st : ∀ w p k n, stands a w p k n = stands b w p k n := fun w p k n => by
    rw [Bool.eq_iff_iff, stands_iff, stands_iff, allowed_same rules]
  have ba : ∀ w p k n, barred a w p k n = barred b w p k n := fun w p k n => by
    rw [Bool.eq_iff_iff, barred_iff, barred_iff, barred_same rules]
  intro k
  induction k with
  | zero => intro e; rfl
  | succ k ih =>
    have kn : known a = known b := funext fun n => act _
    intro e; unfold judge; simp only [act, gr, st, ba, ih, crosses, kn]

theorem verdict_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (rules : ∀ r, Ruled a r ↔ Ruled b r) (e : Edit) :
    verdict a e = verdict b e := judge_same acts rules _ e

theorem cell_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (rules : ∀ r, Ruled a r ↔ Ruled b r) (n : Name) :
    cell a n = cell b n := by
  have act : ∀ p, someAct a p = someAct b p := fun p => by
    rw [Bool.eq_iff_iff, someAct_iff, someAct_iff]; simp only [acts]
  have v : ∀ e, verdict a e = verdict b e := verdict_same acts rules
  unfold cell made erased hidden reversed ok
  simp only [act, v]

theorem made_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (n : Name) {p q : Edit → Bool} (e : ∀ x, p x = q x) :
    made a n p = made b n q := by
  unfold made
  rw [Bool.eq_iff_iff, someAct_iff, someAct_iff]; simp only [acts, e]

theorem act_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) {p q : Edit → Bool} (e : ∀ x, p x = q x) :
    someAct a p = someAct b q := by rw [Bool.eq_iff_iff, someAct_iff, someAct_iff]; simp only [acts, e]
theorem stands_same {a b : List Fact} (rules : ∀ r, Ruled a r ↔ Ruled b r) (w p k n) : stands a w p k n = stands b w p k n := by
  rw [Bool.eq_iff_iff, stands_iff, stands_iff, allowed_same rules]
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
theorem member_same {a b : List Fact} (rules : ∀ r, Ruled a r ↔ Ruled b r) (w) : member a w = member b w := by
  rw [Bool.eq_iff_iff, member_iff, member_iff]; unfold Member; simp only [allowed_same rules]

theorem known_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (n : Name) : known a n = known b n := act_same acts fun _ => rfl
theorem final_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (e : Edit) : final a e = final b e := by
  have k : known a = known b := funext (known_same acts)
  have c : crosses a e = crosses b e := act_same acts fun _ => rfl
  unfold final; rw [k, c]
theorem gap_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (n : Name) : gap a n = gap b n := by
  unfold gap; rw [known_same acts, act_same acts fun _ => rfl]
theorem caught_same {a b : List Fact} (rules : ∀ r, Ruled a r ↔ Ruled b r) (w : Who) : caught a w = caught b w := by
  have act : ∀ p, someRule a p = someRule b p := fun p => by
    rw [Bool.eq_iff_iff, someRule_iff, someRule_iff]; simp only [rules]
  unfold caught; simp only [act]

theorem le_top {h : List Fact} {x : Edit} (m : Said h x) : x.name ≤ topName h := by
  induction h with
  | nil => cases m
  | cons f h ih =>
    rcases List.mem_cons.mp m with e | m
    · subst e; exact Nat.le_max_left _ _
    · have := ih m
      cases f <;> simp only [topName, List.foldr_cons] at * <;> first | exact this | exact Nat.le_trans this (Nat.le_max_right _ _)
theorem top_le {h : List Fact} {m : Nat} (all : ∀ x, Said h x → x.name ≤ m) : topName h ≤ m := by
  induction h with
  | nil => exact Nat.zero_le _
  | cons f h ih =>
    have rest := ih fun x hx => all x (List.mem_cons.mpr (.inr hx))
    cases f with
    | said y => exact Nat.max_le.mpr ⟨all y (List.mem_cons.mpr (.inl rfl)), rest⟩
    | _ => exact rest
theorem top_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) : topName a = topName b :=
  Nat.le_antisymm (top_le fun x hx => le_top ((acts x).mp hx)) (top_le fun x hx => le_top ((acts x).mpr hx))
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
    exact made_same acts n fun x => by rw [ok_same acts rules, stands_same rules, cell_same acts rules]
  | rule r => show (holdsIn a w r.part || _) = (holdsIn b w r.part || _); rw [holdsIn_same rules]
  | said x => exact holdsIn_same rules w x.part
  | newer k => exact member_same rules w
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

theorem shows_same {a b : List Fact} (s : Same a b) (n : Name) (c : Content) : shows a n c = shows b n c := by
  have acts := Same.said s; have rules := Same.ruled s
  have g : ∀ e, Good a e ↔ Good b e := fun e => by rw [← accepted_iff, ← accepted_iff, verdict_same acts rules]
  unfold shows
  rw [cell_same acts rules]
  congr 1
  rw [Bool.eq_iff_iff, holds_iff, holds_iff]
  simp only [acts, g, s _]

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
