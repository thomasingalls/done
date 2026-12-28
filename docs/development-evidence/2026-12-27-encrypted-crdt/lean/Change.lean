import Tools
import Spec
/-! The model meets the specification, one theorem for each requirement. -/
namespace Ecrdt.Model
open Library

theorem said_cons {h : List Fact} {x y : Edit} : Said (.said x :: h) y ↔ (y = x ∧ x.doc = home) ∨ Said h y := by
  unfold Said; rw [List.mem_cons]; simp only [Fact.said.injEq]
  constructor
  · rintro ⟨rfl | m, d⟩
    · exact .inl ⟨rfl, d⟩
    · exact .inr ⟨m, d⟩
  · rintro (⟨rfl, d⟩ | ⟨m, d⟩)
    · exact ⟨.inl rfl, d⟩
    · exact ⟨.inr m, d⟩
theorem said_rule {h : List Fact} {r : Rule} {y : Edit} : Said (.rule r :: h) y ↔ Said h y := by simp [Said]
theorem ruled_said {h : List Fact} {x : Edit} {r : Rule} : Ruled (.said x :: h) r ↔ Ruled h r := by simp [Ruled]
theorem ruled_cases {h : List Fact} {d r : Rule} (m : Ruled (.rule d :: h) r) : r = d ∨ Ruled h r :=
  (List.mem_cons.mp m.1).imp (fun e => by cases e; rfl) fun q => ⟨q, m.2⟩
theorem ruled_old {h : List Fact} {d r : Rule} (m : Ruled h r) : Ruled (.rule d :: h) r := ⟨List.mem_cons_of_mem _ m.1, m.2⟩
theorem ruled_new {h : List Fact} {d : Rule} (doc : d.doc = home) : Ruled (.rule d :: h) d := ⟨List.mem_cons_self .., doc⟩
theorem said_append {a b : List Fact} {x : Edit} : Said (a ++ b) x ↔ Said a x ∨ Said b x := by
  unfold Said; rw [List.mem_append, or_and_right]
theorem ruled_append {a b : List Fact} {x : Rule} : Ruled (a ++ b) x ↔ Ruled a x ∨ Ruled b x := by
  unfold Ruled; rw [List.mem_append, or_and_right]

/-! ### What each cell means -/

theorem made_iff {h : List Fact} {n : Name} {p : Edit → Bool} :
    made h n p = true ↔ ∃ x, Said h x ∧ x.name = n ∧ x.makes = true ∧ p x = true := by
  unfold made; rw [someAct_iff]; simp [and_assoc]
theorem erased_iff {h : List Fact} {n : Name} : erased h n = true ↔ ∃ x, Said h x ∧ Good h x ∧ n ∈ x.erases := by
  unfold erased; rw [someAct_iff]; simp only [Bool.and_eq_true, List.contains_iff_mem, ok_iff, and_comm]
theorem past_iff {h : List Fact} {y x : Edit} {n : Name} : wentPast h y x n = true ↔ WentPast Bad h y x n := by
  unfold wentPast WentPast
  simp only [Bool.and_eq_true, Bool.or_eq_true, List.contains_iff_mem, beq_iff_eq, noHole_iff, refused_iff, stands_iff, and_assoc, seen_eq]
/-- What `Lifted` says, going by `Good` and `Bad`. -/
def Raised (h : List Fact) (x : Edit) (n : Name) : Prop := ∃ y, Said h y ∧ Good h y ∧ ((x.name, n) ∈ y.reverses ∨ WentPast Bad h y x n)
theorem hides_iff {h : List Fact} {n : Name} {x : Edit} : hides h n x = true ↔ n ∈ x.hides ∧ Good h x ∧ ¬ Raised h x n := by
  unfold hides
  rw [Bool.and_eq_true, Bool.and_eq_true, List.contains_iff_mem, ok_iff, Bool.not_eq_true', ← Bool.not_eq_true, someAct_iff, and_assoc]
  simp only [Raised, Bool.and_eq_true, Bool.or_eq_true, ok_iff, List.contains_iff_mem, past_iff]
theorem hidden_iff {h : List Fact} {n : Name} : hidden h n = true ↔ ∃ x, Said h x ∧ Good h x ∧ n ∈ x.hides ∧ ¬ Raised h x n := by
  unfold hidden; rw [someAct_iff]
  exact exists_congr fun x => and_congr Iff.rfl (hides_iff.trans and_left_comm)
theorem cell_made {h : List Fact} {n : Name} (c : made h n (ok h) = true) :
    cell h n = if erased h n then .erased else if hidden h n then .hidden else .present := by
  unfold cell; rw [c]; rfl
theorem live_iff {h : List Fact} {n : Name} : cell h n ∈ [Cell.present, .hidden, .erased] ↔ made h n (ok h) = true := by
  constructor
  · intro c
    unfold cell at c
    split at c
    · assumption
    · split at c
      · simp at c
      · split at c <;> simp at c
  · intro m; rw [cell_made m]; split
    · simp
    · split <;> simp
theorem cell_erased {h : List Fact} {n : Name} : cell h n = .erased ↔ made h n (ok h) = true ∧ erased h n = true := by
  constructor
  · intro c
    have m := live_iff.mp (show cell h n ∈ _ by rw [c]; simp)
    refine ⟨m, ?_⟩
    rw [cell_made m] at c
    split at c
    · assumption
    · split at c <;> cases c
  · rintro ⟨m, e⟩; rw [cell_made m, e]; rfl
theorem cell_hidden {h : List Fact} {n : Name} : cell h n = .hidden ↔
    made h n (ok h) = true ∧ erased h n = false ∧ hidden h n = true := by
  constructor
  · intro c
    have m := live_iff.mp (show cell h n ∈ _ by rw [c]; simp)
    refine ⟨m, ?_⟩
    rw [cell_made m] at c
    split at c
    · cases c
    · rename_i q
      split at c
      · exact ⟨by simpa using q, by assumption⟩
      · cases c
  · rintro ⟨m, e, i⟩; rw [cell_made m, e, i]; rfl
theorem cell_present {h : List Fact} {n : Name} : cell h n = .present ↔
    made h n (ok h) = true ∧ erased h n = false ∧ hidden h n = false := by
  constructor
  · intro c
    have m := live_iff.mp (show cell h n ∈ _ by rw [c]; simp)
    refine ⟨m, ?_⟩
    rw [cell_made m] at c
    split at c
    · cases c
    · rename_i q
      split at c
      · cases c
      · rename_i q'; exact ⟨by simpa using q, by simpa using q'⟩
  · rintro ⟨m, e, i⟩; rw [cell_made m, e, i]; rfl
/-- An item stands where it did if the acts that are here fare the same and lift the same. -/
theorem cell_by {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (good : ∀ x, Said b x → (Good a x ↔ Good b x)) (bad : ∀ x, Said b x → (Bad a x ↔ Bad b x))
    (up : ∀ x, Said b x → ∀ n, Raised a x n ↔ Raised b x n) (n : Name) : cell a n = cell b n := by
  have each : ∀ {P Q : Edit → Prop}, (∀ x, Said b x → (P x ↔ Q x)) → ((∃ x, Said a x ∧ P x) ↔ ∃ x, Said b x ∧ Q x) := fun s =>
    exists_congr fun x => (and_congr (acts x) Iff.rfl).trans (and_congr_right (s x))
  have md : ∀ {p q : Edit → Bool}, (∀ x, Said b x → (p x = true ↔ q x = true)) → made a n p = made b n q := fun s => by
    rw [Bool.eq_iff_iff, made_iff, made_iff]; exact each fun x sx => and_congr_right fun _ => and_congr_right fun _ => s x sx
  have er : erased a n = erased b n := by
    rw [Bool.eq_iff_iff, erased_iff, erased_iff]; exact each fun x sx => and_congr (good x sx) Iff.rfl
  have hi : hidden a n = hidden b n := by
    rw [Bool.eq_iff_iff, hidden_iff, hidden_iff]; exact each fun x sx => and_congr (good x sx) (and_congr Iff.rfl (not_congr (up x sx n)))
  unfold cell
  rw [er, hi, md (p := ok a) (q := ok b) fun x sx => by rw [ok_iff, ok_iff, good x sx], md (p := fun _ => true) (q := fun _ => true) fun _ _ => Iff.rfl,
    md (p := (verdict a · |>.isRefused)) (q := (verdict b · |>.isRefused)) fun x sx => by rw [refused_iff, refused_iff, bad x sx]]
theorem cell_excluded {h : List Fact} {n : Name} : cell h n = .excluded ↔
    made h n (ok h) = false ∧ made h n (verdict h · |>.isRefused) = true := by
  unfold cell
  split
  · rename_i m; rw [m]
    constructor
    · intro c; split at c
      · cases c
      · split at c <;> cases c
    · rintro ⟨f, _⟩; cases f
  · rename_i m
    split
    · rename_i m'; exact ⟨fun _ => ⟨by simpa using m, m'⟩, fun _ => rfl⟩
    · rename_i m'
      constructor
      · intro c; split at c <;> cases c
      · rintro ⟨_, f⟩; exact absurd f m'
theorem cell_unknown {h : List Fact} {n : Name} : cell h n = .unknown ↔ made h n (fun _ => true) = false := by
  have some : ∀ p, made h n p = true → made h n (fun _ => true) = true := fun p m => by
    obtain ⟨x, sx, nx, mk, _⟩ := made_iff.mp m; exact made_iff.mpr ⟨x, sx, nx, mk, rfl⟩
  unfold cell
  split
  · rename_i m; rw [some _ m]
    constructor
    · intro c; split at c
      · cases c
      · split at c <;> cases c
    · intro f; cases f
  · split
    · rename_i m; rw [some _ m]; exact ⟨fun c => (by cases c), fun f => (by cases f)⟩
    · split
      · rename_i m; rw [m]; exact ⟨fun c => (by cases c), fun f => (by cases f)⟩
      · rename_i m; exact ⟨fun _ => by simpa using m, fun _ => rfl⟩

/-! ### Being gone for good, and one's own words -/

theorem erasedBy_iff {h : List Fact} {me n} : erasedBy h me n = true ↔ ∃ x, Said h x ∧ x.author = me ∧ WellMade x ∧ n ∈ x.erases := by
  unfold erasedBy; rw [someAct_iff]
  refine exists_congr fun x => and_congr_right fun s => ?_
  have wm := wellMade_iff x
  rw [bne_eq_false_iff_eq, and_iff_right s.2] at wm
  simp only [Bool.and_eq_true, beq_iff_eq, List.contains_iff_mem, ← wm, and_assoc, and_comm (a := n ∈ x.erases)]
theorem not_erasedBy {h : List Fact} {me n} : erasedBy h me n = false ↔ ∀ x, Said h x → x.author = me → WellMade x → n ∉ x.erases := by
  rw [← Bool.not_eq_true, erasedBy_iff]
  exact ⟨fun q x s a w m => q ⟨x, s, a, w, m⟩, fun q ⟨x, s, a, w, m⟩ => q x s a w m⟩
theorem ownWords_iff {h : List Fact} {me n} : ownWords h me n = true ↔
    (∃ x, Said h x ∧ x.name = n ∧ x.makes = true ∧ x.author = me) ∧ ∀ x, Said h x → x.author = me → WellMade x → n ∉ x.erases := by
  unfold ownWords
  rw [Bool.and_eq_true, Bool.not_eq_true', not_erasedBy, made_iff]; simp only [beq_iff_eq]
theorem gone_iff (h : List Fact) (n : Name) : goneForGood h n = true ↔ ∃ x, Said h x ∧ x.author = founder ∧
    n ∈ x.erases ∧ x.needs = [] ∧ x.undoes = none ∧ WellMade x ∧ ∀ m ∈ x.covers, ∃ y, Said h y ∧ y.name = m ∧ y.part = x.part := by
  unfold goneForGood
  rw [someAct_iff]
  refine exists_congr fun x => and_congr_right fun s => ?_
  have wm := wellMade_iff x
  rw [bne_eq_false_iff_eq, and_iff_right s.2] at wm
  simp only [Bool.and_eq_true, beq_iff_eq, List.contains_iff_mem, List.isEmpty_iff, Option.isNone_iff_eq_none, List.all_eq_true,
    someAct_iff, and_assoc, ← wm]
theorem gone_known {h : List Fact} {n : Name} (g : goneForGood h n = true) : ∃ y, Said h y ∧ y.name = n := by
  obtain ⟨x, _, _, er, _, _, _, all⟩ := (gone_iff h n).mp g
  obtain ⟨y, sy, ny, _⟩ := all n (List.mem_append.mpr (.inr er)); exact ⟨y, sy, ny⟩
/-- What is gone for good is erased, if it ever counted. -/
theorem gone_erased_of {h : List Fact} (one : ∀ x y, Said h x → Said h y → x.name = y.name → x = y) {n : Name} (g : goneForGood h n = true) :
    cell h n ≠ .present ∧ cell h n ≠ .hidden := by
  obtain ⟨x, sx, au, er, ne, un, wm, all⟩ := (gone_iff h n).mp g
  have gx : Good h x := by
    refine .build wm ?_ (.inl au) (fun _ => .inl au) (fun m hm => ?_) (fun m hm => by rw [ne] at hm; cases hm)
    · intro t st
      refine ⟨fun q => ?_, fun q => by rw [un] at q; cases q⟩
      obtain ⟨y, sy, ny, py⟩ := all _ q
      rw [one _ _ st sy ny.symm]; exact py
    · obtain ⟨y, sy, ny, _⟩ := all m hm; exact ⟨y, sy, ny⟩
  have e := erased_iff.mpr ⟨x, sx, gx, er⟩
  refine ⟨fun p => ?_, fun p => ?_⟩
  · have := (cell_present.mp p).2.1; rw [e] at this; cases this
  · have := (cell_hidden.mp p).2.1; rw [e] at this; cases this
theorem gone_erased {h : List Fact} (one : OneName h) {n : Name} (g : goneForGood h n = true) : cell h n ≠ .present ∧ cell h n ≠ .hidden :=
  gone_erased_of (fun _ _ => one.said) g
theorem gone_not_present {h : List Fact} (one : OneName h) {n : Name} (g : goneForGood h n = true) : cell h n ≠ .present := (gone_erased one g).1
theorem gone_mono {a b : List Fact} (sub : ∀ x, Said a x → Said b x) {n : Name} (g : goneForGood a n = true) : goneForGood b n = true := by
  rw [gone_iff] at g ⊢
  obtain ⟨x, sx, au, er, ne, un, wm, all⟩ := g
  refine ⟨x, sub x sx, au, er, ne, un, wm, fun m hm => ?_⟩
  obtain ⟨y, sy, q⟩ := all m hm; exact ⟨y, sub y sy, q⟩
theorem gone_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (n) : goneForGood a n = goneForGood b n := by
  rw [Bool.eq_iff_iff]; exact ⟨gone_mono fun x => (acts x).mp, gone_mono fun x => (acts x).mpr⟩
theorem ownWords_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (me n) : ownWords a me n = ownWords b me n := by
  rw [Bool.eq_iff_iff, ownWords_iff, ownWords_iff]; simp only [acts]
theorem erasedBy_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (me n) : erasedBy a me n = erasedBy b me n := by
  rw [Bool.eq_iff_iff, erasedBy_iff, erasedBy_iff]; simp only [acts]
/-- Whether something is kept depends only on which acts are there. -/
theorem kept_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (me) : kept a me = kept b me := by
  funext f; cases f with
  | content n c k => show (!_ || _) = (!_ || _); rw [gone_same acts, ownWords_same acts]
  | draft e c => show (_ && (!_ || _)) = (_ && (!_ || _)); rw [gone_same acts, erasedBy_same acts]
  | _ => rfl
theorem mem_forget {me : Who} {h : List Fact} {f : Fact} : f ∈ forget me h ↔ f ∈ h ∧ kept h me f = true := List.mem_filter

/-! ### When two histories count as the same on somebody's device -/

structure Match (me : Who) (s h : List Fact) : Prop where
  acts : ∀ x, Said s x ↔ Said h x
  rules : ∀ r, Ruled s r ↔ Ruled h r
  newer : ∀ e, Newer s e ↔ Newer h e
  fewer : ∀ f ∈ s, f ∈ h
  content : ∀ n c k, Fact.content n c k ∈ h → Fact.content n c k ∈ s ∨ kept h me (.content n c k) = false
  draft : ∀ e c, Fact.draft e c ∈ h → Fact.draft e c ∈ s ∨ kept h me (.draft e c) = false

theorem Same.match {a b : List Fact} (s : Same a b) (me : Who) : Match me a b :=
  ⟨Same.said s, Same.ruled s, fun _ => and_congr (s _) Iff.rfl, fun _ => (s _).mp, fun _ _ _ m => .inl ((s _).mpr m), fun _ _ m => .inl ((s _).mpr m)⟩
theorem Match.refl (me) (h : List Fact) : Match me h h := Same.match (fun _ => Iff.rfl) me
theorem lost_gone {h : List Fact} {me n c k} (l : kept h me (.content n c k) = false) : goneForGood h n = true ∧ ownWords h me n = false := by
  have l : (!goneForGood h n || ownWords h me n) = false := l
  rw [Bool.or_eq_false_iff, Bool.not_eq_false'] at l; exact l
theorem lost_draft {h : List Fact} {me e c} (doc : e.doc = home) (l : kept h me (.draft e c) = false) :
    goneForGood h e.name = true ∧ (e.author = me → erasedBy h me e.name = true) := by
  have l : (e.doc == home && (!goneForGood h e.name || (e.author == me && !erasedBy h me e.name))) = false := l
  rw [beq_iff_eq.mpr doc, Bool.true_and, Bool.or_eq_false_iff, Bool.not_eq_false', Bool.and_eq_false_iff, Bool.not_eq_false'] at l
  exact ⟨l.1, fun a => l.2.resolve_left (by simp [a])⟩
theorem ours_match (me) (h : List Fact) : Match me (ours h) h where
  acts _ := said_ours
  rules _ := ruled_ours
  newer _ := newer_ours
  fewer _ m := (mem_ours.mp m).1
  content _ _ _ m := .inl (content_ours.mpr m)
  draft e c m := by
    by_cases d : e.doc = home
    · exact .inl (mem_ours.mpr ⟨m, by simp [foreign, d]⟩)
    · right; show (e.doc == home && _) = false; rw [show (e.doc == home) = false by simpa using d]; rfl

theorem both_iff {h : List Fact} {me you p} : (holdsIn h me p && holdsIn h you p) = true ↔ Both h me you p := by
  rw [Bool.and_eq_true, holdsIn_iff, holdsIn_iff]; rfl
theorem digest_iff {h : List Fact} {me you : Who} {f : Fact} : library.digest me h you f = true ↔ f ∈ h ∧ ∃ p, place f = some p ∧ Both h me you p := by
  show digest me h you f = true ↔ _
  simp only [digest, Bool.and_eq_true, List.contains_iff_mem, Option.any_eq_true, ← both_iff]
theorem puzzled_iff {h : List Fact} {p : Part} : puzzled h p = true ↔ ∃ e, Unreadable h e ∧ e.part = p := by
  unfold puzzled; rw [List.any_eq_true]
  constructor
  · rintro ⟨f, hf, pf⟩
    cases f <;> simp only [Bool.and_eq_true, beq_iff_eq, Bool.not_eq_true', ← Bool.not_eq_true, granted_iff, out_iff, reduceCtorEq] at pf
    obtain ⟨⟨⟨d, rfl⟩, g⟩, q⟩ := pf; exact ⟨_, ⟨⟨hf, d⟩, g, q⟩, rfl⟩
  · rintro ⟨e, ⟨⟨hf, d⟩, g, q⟩, rfl⟩
    refine ⟨_, hf, ?_⟩
    simp only [Bool.and_eq_true, beq_iff_eq, Bool.not_eq_true', ← Bool.not_eq_true, granted_iff, out_iff]
    exact ⟨⟨⟨d, trivial⟩, g⟩, q⟩
theorem place_home {f : Fact} {p} (e : place f = some p) : foreign f = false := by
  cases f <;> simp only [place] at e <;> first | (cases e; done) | skip
  all_goals split at e <;> first | (cases e; done) | (rename_i d; simp [foreign, d])
theorem place_said {x : Edit} (d : x.doc = home) : place (.said x) = some x.part := ite_eq_left d
theorem place_newer {x : Edit} (d : x.doc = home) : place (.newer x) = some x.part := ite_eq_left d
theorem place_rule {r : Rule} (d : r.doc = home) : place (.rule r) = some r.part := ite_eq_left d
/-- What everybody in a part has to know is here if the acts, the rules and the unreadable records are. -/
theorem same_shared {s h : List Fact} (acts : ∀ x, Said s x ↔ Said h x) (rules : ∀ r, Ruled s r ↔ Ruled h r) (newer : ∀ e, Newer s e ↔ Newer h e)
    {f : Fact} {p} (e : place f = some p) : f ∈ s ↔ f ∈ h := by
  have d := place_home e
  cases f with
  | said x => have q := acts x; simp only [foreign, bne_eq_false_iff_eq] at d; simpa [Said, d] using q
  | rule x => have q := rules x; simp only [foreign, bne_eq_false_iff_eq] at d; simpa [Ruled, d] using q
  | newer x => have q := newer x; simp only [foreign, bne_eq_false_iff_eq] at d; simpa [Newer, d] using q
  | _ => cases e
/-- The same acts, rules and unreadable records, and the same content for whatever is on view or only deleted, give the same answers. -/
theorem alike_of {s h : List Fact} (acts : ∀ x, Said s x ↔ Said h x) (rules : ∀ r, Ruled s r ↔ Ruled h r)
    (newer : ∀ e, Newer s e ↔ Newer h e)
    (here : ∀ {n c k}, cell h n = .present ∨ cell h n = .hidden → (Fact.content n c k ∈ s ↔ Fact.content n c k ∈ h)) : Alike library s h := by
  have cn : Counts s = Counts h := funext fun r => propext (counts_same rules r)
  have near {w p k n} : Allowed s w p k n ↔ Allowed h w p k n := by rw [allowed_eq fun r => counts_same rules r]
  refine ⟨verdict_same acts rules, cell_same acts rules, ?_, page_same acts rules, credits_same acts rules,
    final_same acts, gap_same acts rules, clashes_same rules, fun p => ?_, fun p w => stands_same rules w p .read none, ?_, ?_⟩
  · intro n c
    show shows s n c = shows h n c
    unfold shows
    rw [cell_same acts rules]
    by_cases p : cell h n = .present
    · congr 1
      rw [Bool.eq_iff_iff, holds_iff, holds_iff]
      simp only [acts, good_same acts rules]
      exact exists_congr fun k => and_congr (here (.inl p)) Iff.rfl
    · rw [show (cell h n == Cell.present) = false by simpa using p, Bool.false_and, Bool.false_and]
  · show puzzled s p = puzzled h p
    rw [Bool.eq_iff_iff, puzzled_iff, puzzled_iff]; unfold Unreadable Out
    simp only [newer, near, cn, barred_eq (counts_same rules) (backed_same rules)]
  · intro w f
    show f ∈ give s w ↔ f ∈ give h w
    unfold give; rw [List.mem_eraseDups, List.mem_eraseDups, List.mem_filter, List.mem_filter, released_same acts rules]
    refine and_congr_left fun b => ?_
    cases f with
    | said x | rule x | newer x =>
      have d := (Bool.and_eq_true_iff.mp b).1; rw [beq_iff_eq] at d
      first | exact same_shared acts rules newer (place_said d) | exact same_shared acts rules newer (place_rule d) | exact same_shared acts rules newer (place_newer d)
    | content n c k =>
      obtain ⟨x, _, _, _, q⟩ := made_iff.mp b
      simp only [Bool.and_eq_true, Bool.or_eq_true, beq_iff_eq] at q
      exact here (q.2.imp id And.left)
    | _ => cases b
  · intro me w f
    rw [Bool.eq_iff_iff, digest_iff, digest_iff]; unfold Both Holds_in; simp only [near]
    exact and_congr_left fun ⟨p, e, _⟩ => same_shared acts rules newer e
theorem Match.alike {me : Who} {s h : List Fact} (m : Match me s h) (one : OneName h ∨ ∀ n c k, Fact.content n c k ∈ h → Fact.content n c k ∈ s) :
    Alike library s h := alike_of m.acts m.rules m.newer fun {n c k} p => by
  refine ⟨m.fewer _, fun hc => ?_⟩
  rcases one with one | all
  · exact (m.content _ _ _ hc).resolve_right fun g => p.elim (gone_erased one (lost_gone g).1).1 (gone_erased one (lost_gone g).1).2
  · exact all _ _ _ hc

theorem mine_iff {me : Who} {h : List Fact} {e : Edit} {c : Content} : mine me h e c = true ↔ Own h me e c := by
  unfold mine Own
  rw [Bool.and_eq_true, Bool.and_eq_true, Bool.and_eq_true, beq_iff_eq, beq_iff_eq, Bool.not_eq_true', not_erasedBy, List.any_eq_true, and_assoc, and_assoc]
  refine and_congr Iff.rfl (and_congr Iff.rfl (and_congr Iff.rfl ⟨?_, ?_⟩))
  · rintro ⟨f, hf, pf⟩
    cases f with
    | content n d s =>
      simp only [Bool.and_eq_true, beq_iff_eq, someAct_iff] at pf
      obtain ⟨⟨⟨⟨rfl, rfl⟩, l⟩, mkd⟩, x, sx, rfl⟩ := pf
      exact .inr ⟨s, sx, mkd, hf, l.symm⟩
    | draft x d =>
      simp only [Bool.and_eq_true, beq_iff_eq] at pf
      obtain ⟨rfl, rfl⟩ := pf; exact .inl hf
    | _ => cases pf
  · rintro (m | ⟨s, sx, mkd, m, l⟩)
    · exact ⟨_, m, by simp⟩
    · refine ⟨_, m, ?_⟩
      simp only [Bool.and_eq_true, beq_iff_eq, someAct_iff]
      exact ⟨⟨⟨⟨trivial, trivial⟩, l.symm⟩, mkd⟩, e, sx, rfl⟩
theorem Match.own {me : Who} {s h : List Fact} (m : Match me s h) (e : Edit) (c : Content) : Own s me e c ↔ Own h me e c := by
  unfold Own
  simp only [m.acts]
  refine and_congr_right fun doc => and_congr_right fun au => and_congr_right fun free => ⟨?_, ?_⟩
  · rintro (d | ⟨k, a, b, d, l⟩)
    · exact .inl (m.fewer _ d)
    · exact .inr ⟨k, a, b, m.fewer _ d, l⟩
  · rintro (d | ⟨k, a, b, d, l⟩)
    · refine .inl ((m.draft _ _ d).resolve_right fun q => ?_)
      have := (lost_draft doc q).2 au; rw [not_erasedBy.mpr free] at this; cases this
    · refine .inr ⟨k, a, b, (m.content _ _ _ d).resolve_right fun q => ?_, l⟩
      have := (lost_gone q).2; rw [ownWords_iff.mpr ⟨⟨e, a, rfl, b, au⟩, free⟩] at this; cases this
theorem Match.alikeFor {me : Who} {s h : List Fact} (m : Match me s h) (one : OneName h ∨ ∀ n c k, Fact.content n c k ∈ h → Fact.content n c k ∈ s) :
    AlikeFor library me s h :=
  { toAlike := m.alike one, mine := fun e c => by rw [Bool.eq_iff_iff]; exact mine_iff.trans ((m.own e c).trans mine_iff.symm) }
theorem Same.alikeFor {a b : List Fact} (s : Same a b) (me : Who) : AlikeFor library me a b :=
  (Same.match s me).alikeFor (.inr fun _ _ _ => (s _).mpr)
theorem Same.alike {a b : List Fact} (s : Same a b) : Alike library a b := (Same.alikeFor s 0).toAlike

theorem Match.forget {me : Who} {s h : List Fact} (m : Match me s h) : Match me (forget me s) h := by
  have k := kept_same m.acts me
  refine ⟨fun x => ?_, fun r => ?_, fun j => ?_, fun f q => m.fewer f (mem_forget.mp q).1, fun n c j q => ?_, fun e c q => ?_⟩
  · rw [← m.acts]; unfold Said; rw [mem_forget]; exact ⟨fun q => ⟨q.1.1, q.2⟩, fun q => ⟨⟨q.1, by simp [kept, foreign, q.2]⟩, q.2⟩⟩
  · rw [← m.rules]; unfold Ruled; rw [mem_forget]; exact ⟨fun q => ⟨q.1.1, q.2⟩, fun q => ⟨⟨q.1, by simp [kept, foreign, q.2]⟩, q.2⟩⟩
  · rw [← m.newer]; unfold Newer; rw [mem_forget]; exact ⟨fun q => ⟨q.1.1, q.2⟩, fun q => ⟨⟨q.1, by simp [kept, foreign, q.2]⟩, q.2⟩⟩
  · rcases m.content n c j q with q | q
    · by_cases g : kept h me (.content n c j) = true
      · exact .inl (mem_forget.mpr ⟨q, k ▸ g⟩)
      · exact .inr (by simpa using g)
    · exact .inr q
  · rcases m.draft e c q with q | q
    · by_cases g : kept h me (.draft e c) = true
      · exact .inl (mem_forget.mpr ⟨q, k ▸ g⟩)
      · exact .inr (by simpa using g)
    · exact .inr q

/-! ### A device that has just received something answers as its evidence does -/

theorem on_alike (me) (h : List Fact) : AlikeFor library me (library.on h) h := by rw [on_eq]; exact (ours_match me h).alikeFor (.inr fun _ _ _ => content_ours.mpr)
theorem on_verdict (h e) : library.verdict (library.on h) e = verdict h e := (on_alike 0 h).verdict e
theorem on_cell (h n) : library.cell (library.on h) n = cell h n := (on_alike 0 h).cell n
theorem on_shows (h n c) : library.shows (library.on h) n c = shows h n c := (on_alike 0 h).shows n c
theorem on_page (h p) : library.page (library.on h) p = page h p := (on_alike 0 h).page p
theorem on_credits (h n w) : library.credits (library.on h) n w = credits h n w := (on_alike 0 h).credits n w
theorem on_final (h e) : library.final (library.on h) e = final h e := (on_alike 0 h).final e
theorem on_gap (h n) : library.gap (library.on h) n = gap h n := (on_alike 0 h).gap n
theorem on_clashes (h w) : library.clashes (library.on h) w = clashes h w := (on_alike 0 h).clashes w
theorem on_puzzled (h p) : library.puzzled (library.on h) p = puzzled h p := (on_alike 0 h).puzzled p
theorem on_sealed (h p w) : library.sealedTo (library.on h) p w = stands h w p .read none := (on_alike 0 h).sealedTo p w
theorem on_digest (h me w f) : library.digest me (library.on h) w f = digest me h w f := (on_alike 0 h).digest me w f
theorem released_home {h : List Fact} {w f} (q : released h w f = true) : foreign f = false := by
  cases f <;> simp only [released, Bool.and_eq_true, beq_iff_eq] at q <;> first | (cases q; done) | (simp [foreign, q.1]; done) | rfl
theorem on_give (h w) : library.give (library.on h) w = give h w := by
  rw [on_eq]; show ((ours h).filter _).eraseDups = _
  unfold give ours; rw [List.filter_filter, funext (released_same (a := h.filter (!foreign ·)) (b := h) (fun _ => said_ours) (fun _ => ruled_ours) w)]
  congr 2; funext f
  cases q : released h w f with
  | true => rw [released_home q]; rfl
  | false => rfl
/-- Whatever is asked of a device that has just received `h` is asked of `h`. -/
macro "as_here" loc:(Lean.Parser.Tactic.location)? : tactic => `(tactic| simp only [on_verdict, on_cell, on_shows, on_page, on_credits, on_final, on_gap,
  on_clashes, on_puzzled, on_sealed, on_digest, on_give] $[$loc]?)
theorem after_alike {ps qs : List Parcel} (s : Same (unpack ps) (unpack qs)) : Alike library (library.after ps) (library.after qs) := by
  rw [after_eq, after_eq]; exact Same.alike fun f => by rw [mem_ours, mem_ours, s f]
theorem acc (h : List Fact) (e : Edit) : Accepted library h e ↔ Good h e := by
  unfold Accepted; rw [on_verdict]; exact accepted_iff h e
theorem ref (h : List Fact) (e : Edit) : Refused library h e ↔ Bad h e := by
  unfold Refused; rw [on_verdict]; exact refused_iff h e
theorem lifted_iff {h : List Fact} {x : Edit} {n : Name} : Lifted library h x n ↔ Raised h x n := by
  unfold Lifted Raised WentPast; simp only [acc, ref]

theorem _root_.Ecrdt.OneName.fewer {a b : List Fact} (one : OneName b) (sub : ∀ f ∈ a, f ∈ b) : OneName a :=
  have to : ∀ x, Acted a x → Acted b x := fun _ s => s.imp (fun m => ⟨sub _ m.1, m.2⟩) fun ⟨⟨c, m⟩, d⟩ => ⟨⟨c, sub _ m⟩, d⟩
  fun x y sx sy => one x y (to x sx) (to y sy)
/-- What was rightly dropped from a part of a history is rightly dropped from the whole. -/
theorem lost_grows {me : Who} {a b : List Fact} (one : OneName b) (sub : ∀ f ∈ a, f ∈ b) {f : Fact} (l : kept a me f = false)
    (nj : ∀ k, f ≠ .junk k) : kept b me f = false := by
  have acts : ∀ x, Said a x → Said b x := fun x m => ⟨sub _ m.1, m.2⟩
  cases f with
  | content n c k =>
    obtain ⟨g, o⟩ := lost_gone l
    show (!_ || _) = false
    rw [gone_mono acts g, Bool.not_true, Bool.false_or, ← Bool.not_eq_true, ownWords_iff]
    rintro ⟨⟨x, sx, nx, mx, ax⟩, free⟩
    obtain ⟨y, sy, ny⟩ := gone_known g
    have : x = y := one.said sx (acts y sy) (nx.trans ny.symm)
    subst this
    rw [ownWords_iff.mpr ⟨⟨x, sy, nx, mx, ax⟩, fun z sz => free z (acts z sz)⟩] at o; cases o
  | draft e c =>
    by_cases doc : e.doc = home
    case neg => show (e.doc == home && _) = false; rw [show (e.doc == home) = false by simpa using doc]; rfl
    obtain ⟨g, o⟩ := lost_draft doc l
    show (_ && (!_ || (_ && !_))) = false
    rw [gone_mono acts g, Bool.not_true, Bool.false_or, beq_iff_eq.mpr doc, Bool.true_and, Bool.and_eq_false_iff, Bool.not_eq_false']
    by_cases au : e.author = me
    · obtain ⟨x, sx, q⟩ := erasedBy_iff.mp (o au); exact .inr (erasedBy_iff.mpr ⟨x, acts x sx, q⟩)
    · exact .inl (by simpa using au)
  | junk k => exact absurd rfl (nj k)
  | _ => exact l
theorem Match.append {me : Who} {s h t k : List Fact} (one : OneName (h ++ k)) (m : Match me s h) (m' : Match me t k) : Match me (s ++ t) (h ++ k) where
  acts x := by rw [said_append, said_append, m.acts, m'.acts]
  rules x := by rw [ruled_append, ruled_append, m.rules, m'.rules]
  newer x := by
    have q := m.newer x; have q' := m'.newer x
    unfold Newer at *; rw [List.mem_append, List.mem_append, or_and_right, or_and_right, q, q']
  fewer f q := by rw [List.mem_append] at q ⊢; exact q.imp (m.fewer f) (m'.fewer f)
  content n c j q := by
    rw [List.mem_append] at q
    rcases q with q | q
    · exact (m.content n c j q).imp (fun q => List.mem_append.mpr (.inl q)) fun l => lost_grows one (fun _ x => List.mem_append.mpr (.inl x)) l (by simp)
    · exact (m'.content n c j q).imp (fun q => List.mem_append.mpr (.inr q)) fun l => lost_grows one (fun _ x => List.mem_append.mpr (.inr x)) l (by simp)
  draft e c q := by
    rw [List.mem_append] at q
    rcases q with q | q
    · exact (m.draft e c q).imp (fun q => List.mem_append.mpr (.inl q)) fun l => lost_grows one (fun _ x => List.mem_append.mpr (.inl x)) l (by simp)
    · exact (m'.draft e c q).imp (fun q => List.mem_append.mpr (.inr q)) fun l => lost_grows one (fun _ x => List.mem_append.mpr (.inr x)) l (by simp)
/-- What a device of `me` holds that had `s` and then took these steps. -/
def now (me : Who) (s : List Fact) (steps : List Step) : List Fact := library.live me s steps
theorem live_match (me : Who) (steps : List Step) : ∀ {s h : List Fact}, OneName (h ++ taken steps) → Match me s h →
    Match me (library.live me s steps) (h ++ taken steps) := by
  induction steps with
  | nil => intro s h _ m; simpa [Library.live, taken] using m
  | cons t rest ih =>
    intro s h one m
    cases t with
    | take p =>
      have one' : OneName ((h ++ p.facts) ++ taken rest) := by rw [List.append_assoc]; exact one
      have := ih one' (m.append (one'.fewer fun f q => List.mem_append.mpr (.inl q)) (ours_match me p.facts))
      rw [List.append_assoc] at this
      exact this
    | forget => exact ih one m.forget
theorem live_from (me : Who) (steps : List Step) (one : OneName (taken steps)) : Match me (library.live me library.start steps) (taken steps) :=
  live_match me steps (h := []) one (.refl me [])
theorem shared_home {f : Fact} (s : shared f = true) : foreign f = false := by
  obtain ⟨p, e⟩ := Option.isSome_iff_exists.mp s; exact place_home e
/-- Without any assumption about names, the acts and rules are all there and nothing else has appeared. -/
theorem live_plain (me : Who) (steps : List Step) : ∀ {s h : List Fact}, (∀ f, shared f = true → (f ∈ s ↔ f ∈ h)) → (∀ f ∈ s, f ∈ h) →
    (∀ f, shared f = true → (f ∈ now me s steps ↔ f ∈ h ++ taken steps)) ∧ ∀ f ∈ now me s steps, f ∈ h ++ taken steps := by
  induction steps with
  | nil => intro s h a b; simpa [now, Library.live, taken] using ⟨a, b⟩
  | cons t rest ih =>
    intro s h a b
    cases t with
    | take p =>
      have := @ih (s ++ ours p.facts) (h ++ p.facts)
        (fun f sf => by rw [List.mem_append, List.mem_append, a f sf, mem_ours, and_iff_left (shared_home sf)])
        fun f q => List.mem_append.mpr ((List.mem_append.mp q).imp (b f) fun q => (mem_ours.mp q).1)
      rw [List.append_assoc] at this; exact this
    | forget =>
      refine @ih (forget me s) h (fun f sf => ?_) fun f q => b f (mem_forget.mp q).1
      rw [mem_forget, a f sf]
      refine ⟨fun q => q.1, fun q => ⟨q, ?_⟩⟩
      have d := shared_home sf
      cases f <;> first | (cases sf; done) | (show (!foreign _) = true; rw [d]; rfl)
theorem live_shared (me : Who) (steps : List Step) (f : Fact) (sf : shared f = true) : f ∈ now me [] steps ↔ f ∈ taken steps :=
  (live_plain me steps (s := []) (h := []) (fun _ _ => Iff.rfl) (fun _ => id)).1 f sf
theorem live_fewer (me : Who) (steps : List Step) (f : Fact) (m : f ∈ now me [] steps) : f ∈ taken steps :=
  (live_plain me steps (s := []) (h := []) (fun _ _ => Iff.rfl) (fun _ => id)).2 f m

theorem live_said {me : Who} {steps : List Step} {x : Edit} : Said (now me [] steps) x ↔ Said (taken steps) x :=
  and_congr_left fun d => live_shared me steps _ (by simp [shared, place, d])
theorem live_ruled {me : Who} {steps : List Step} {r : Rule} : Ruled (now me [] steps) r ↔ Ruled (taken steps) r :=
  and_congr_left fun d => live_shared me steps _ (by simp [shared, place, d])
theorem live_newer {me : Who} {steps : List Step} {x : Edit} : Newer (now me [] steps) x ↔ Newer (taken steps) x :=
  and_congr_left fun d => live_shared me steps _ (by simp [shared, place, d])

/-! ### What a new rule or a new act can change -/

theorem counts_act {h : List Fact} {x : Edit} (r : Rule) : Counts (.said x :: h) r ↔ Counts h r := counts_same (fun _ => ruled_said) r
theorem backed_act {h : List Fact} {x : Edit} (r : Rule) : Backed (.said x :: h) r ↔ Backed h r := backed_same (fun _ => ruled_said) r
/-- Acts that `e` and its foundations never mention change nothing for `e`, and neither do rules that do not count and never could. -/
theorem acts_elsewhere {h k : List Fact} {e : Edit} (cn : ∀ r, Counts h r ↔ Counts k r) (bk : ∀ r, Backed h r ↔ Backed k r) (more : ∀ x, Said h x → Said k x)
    (off : ∀ x, Said k x → ¬ Said h x → ¬ Mentions h e x.name) : (Good h e ↔ Good k e) ∧ (Bad h e ↔ Bad k e) := by
  refine local_answer (Under h e) (fun y u z m => ⟨more z, fun s => ?_⟩) (fun _ u _ m s => under_closed u m s)
    (fun y _ _ => by rw [barred_eq cn bk]) (fun y _ _ => by unfold MayWrite; rw [allowed_eq cn]) (fun y _ _ _ => by rw [recall_eq cn]) e (.inl rfl)
  exact Classical.byContradiction fun no => off z s no ⟨y, u, m⟩
theorem act_elsewhere {h : List Fact} {e x : Edit} (off : ¬ Mentions h e x.name) :
    (Good h e ↔ Good (.said x :: h) e) ∧ (Bad h e ↔ Bad (.said x :: h) e) :=
  acts_elsewhere (fun r => (counts_act r).symm) (fun r => (backed_act r).symm) (fun _ s => said_cons.mpr (.inr s))
    (fun _ s no => ((said_cons.mp s).resolve_right no).1 ▸ off)
theorem under_mono {a b : List Fact} (sub : ∀ x, Said a x → Said b x) {e y : Edit} (u : Under a e y) : Under b e y := by
  rcases u with e | ⟨r, s⟩
  · exact .inl e
  refine .inr ⟨?_, sub _ s⟩
  clear s; generalize y.name = n at r ⊢
  induction r with
  | here e n need => exact .here e n need
  | there e x n need said _ ih => exact .there e x n need (sub _ said) ih
theorem mentions_by {v : Edit} {h : List Fact} {e : Edit} {n : Name} (off : ¬ Mentions h e n) : ¬ Mentions (heardBy v h) e n :=
  fun ⟨y, u, m⟩ => off ⟨y, under_mono (fun _ => said_by.mp) u, m⟩
/-- Whatever something that counts rests on counts too. -/
theorem under_good_of {h : List Fact} (one : ∀ x y, Said h x → Said h y → x.name = y.name → x = y) {e y : Edit} (g : Good h e) (u : Under h e y) : Good h y := by
  rcases u with rfl | ⟨r, sy⟩
  · exact g
  · generalize hn : y.name = n at r
    induction r with
    | here e n need =>
      obtain ⟨z, sz, nz, gz⟩ := g.isMet n need
      exact one z y sz sy (nz.trans hn.symm) ▸ gz
    | there e x n need said _ ih =>
      obtain ⟨z, sz, nz, gz⟩ := g.isMet _ need
      exact ih (one z x sz said nz ▸ gz) hn
theorem under_good {h : List Fact} (one : OneName h) {e y : Edit} (g : Good h e) (u : Under h e y) : Good h y := under_good_of (fun _ _ => one.said) g u
theorem known_append {a b : List Fact} {n : Name} (k : Known a n) : Known (a ++ b) n := by
  obtain ⟨x, sx, nx⟩ := k; exact ⟨x, said_append.mpr (.inl sx), nx⟩
/-- What counts goes on counting when more arrives, unless a refusal comes to count. -/
theorem good_grows {a b : List Fact} (one : OneName (a ++ b)) (still : ∀ d, Counts (a ++ b) d → d.allow = false → Counts a d) :
    ∀ {e}, Good a e → Good (a ++ b) e := by
  intro e g
  have up := grows (fun _ hr => ruled_append.mpr (.inl hr)) still
  have st : ∀ {w p k n r}, Stands a w p k n r → Stands (a ++ b) w p k n r := stands_grows (fun q _ _ => up q) fun d _ _ => still d
  induction g with
  | mk e made straight may back covered found here rest ih =>
    have known : ∀ x, Said (a ++ b) x → x.name ∈ e.covers → Said a x := fun x sx m => by
      obtain ⟨y, sy, ny⟩ := covered _ m
      rw [one.said sx (said_append.mpr (.inl sy)) ny.symm]; exact sy
    refine .build made (fun x sx => ?_) ?_ (fun ⟨x, sx, m, ne⟩ => ?_) (fun n hn => known_append (covered n hn))
      fun n hn => ⟨found n, said_append.mpr (.inl (here n hn).1), (here n hn).2, ih n hn⟩
    · exact ⟨fun q => (straight x (known x sx q)).1 q, fun q => (straight x (known x sx (undone_covered made q))).2 q⟩
    · exact may.imp id fun ⟨r, s⟩ => ⟨r, st s⟩
    · exact (back ⟨x, known x sx (lifts_covers m), m, ne⟩).imp id fun ⟨r, s, pa⟩ => ⟨r, st s, pa⟩
theorem same_cons (h : List Fact) (f : Fact) : Same (f :: h) (h ++ [f]) := fun g => by simp [or_comm]
theorem good_after_act {h : List Fact} {x e : Edit} (one : OneName (.said x :: h)) (g : Good h e) : Good (.said x :: h) e := by
  have s := same_cons h (.said x)
  exact (good_same (Same.said s) (Same.ruled s) e).mpr (good_grows (one.fewer fun f => (s f).mpr) (fun d c _ => (counts_same (fun r => by simp [Ruled]) d).mp c) g)

/-- Rules that do not count leave those that do as they were, and rules that never could leave alone those that once could. -/
theorem counts_quiet {h more : List Fact} (quiet : ∀ r, Ruled more r → ¬ Counts (h ++ more) r) (r) : Counts (h ++ more) r ↔ Counts h r :=
  (between (fun _ hr => ruled_append.mpr (.inl hr)) (fun r c => (ruled_append.mp c.here).resolve_right fun hr => quiet r hr c) r).symm
theorem backed_between {h g : List Fact} (less : ∀ r, Ruled g r → Ruled h r) (all : ∀ r, Backed h r → Ruled g r) (r) : Backed g r ↔ Backed h r := by
  refine ⟨backed_mono less, fun b => ?_⟩
  induction b with
  | first r hr is f => exact .first r (all r (.first r hr is f)) is f
  | under r a hr is g wi b ih => exact .under r a (all r (.under r a hr is g wi b)) is g wi ih
theorem backed_quiet {h more : List Fact} (quiet : ∀ r, Ruled more r → ¬ Backed (h ++ more) r) (r) : Backed (h ++ more) r ↔ Backed h r :=
  (backed_between (fun _ hr => ruled_append.mpr (.inl hr)) (fun r c => (ruled_append.mp c.here).resolve_right fun hr => quiet r hr c) r).symm
/-- Acts that do not count, and that nobody was waiting to hear of, and rules that do not count leave every other judgement as it was. -/
theorem uncounted {h more : List Fact} (one : OneName (h ++ more)) (bad : ∀ x, Said more x → ¬ Good (h ++ more) x)
    (quiet : ∀ r, Ruled more r → ¬ Counts (h ++ more) r) (free : ∀ x, Said more x → Unawaited h x) :
    ∀ y, (Said (h ++ more) y ∧ Good (h ++ more) y) ↔ (Said h y ∧ Good h y) := by
  have back := counts_quiet quiet
  refine fun y => ⟨?_, fun ⟨s, g⟩ => ⟨said_append.mpr (.inl s), good_grows one (fun d c _ => (back d).mp c) g⟩⟩
  rintro ⟨sy, g⟩
  induction g with
  | mk e made straight may lift covered found here rest ih =>
    have ge : Good (h ++ more) e := .mk e made straight may lift covered found here rest
    have se : Said h e := (said_append.mp sy).resolve_right fun q => bad e q ge
    refine ⟨se, .build made (fun t st => straight t (said_append.mpr (.inl st))) (by unfold MayWrite; rw [← allowed_eq back]; exact may)
      (fun ⟨x, sx, q⟩ => by rw [← recall_eq back]; exact lift ⟨x, said_append.mpr (.inl sx), q⟩) ?_ ?_⟩
    · intro n hn
      obtain ⟨t, st, nt⟩ := covered n hn
      rcases said_append.mp st with st | st
      · exact ⟨t, st, nt⟩
      · exact absurd (nt ▸ hn) (free t st e se)
    · intro n hn
      have q := ih n hn (here n hn).1
      exact ⟨found n, q.1, (here n hn).2, q.2⟩
/-- What could once be made would count for somebody who had heard only of the permissions behind it. -/
theorem backed_counts {h : List Fact} {r : Rule} (b : Backed h r) : ∃ g, (∀ s, Ruled g s → Ruled h s) ∧ Counts g r := by
  let g := h.filter fun | .rule q => q.allow || q == r | _ => false
  have mem : ∀ q, Ruled g q ↔ Ruled h q ∧ (q.allow = true ∨ q = r) := fun q => by unfold Ruled g; rw [List.mem_filter]; simp [and_right_comm]
  have main : ∀ {q}, Backed h q → q.level ≤ r.level → q.allow = true ∨ q = r → Counts g q := by
    intro q b; induction b with
    | first q hr is f => exact fun _ x => _root_.Ecrdt.counts_iff.mpr ⟨⟨(mem q).mpr ⟨hr, x⟩, is⟩, .inl f⟩
    | under q a hr is gives wi _ ih =>
      intro le x
      have hi := lower gives.1.1 gives.2.1
      refine _root_.Ecrdt.counts_iff.mpr ⟨⟨(mem q).mpr ⟨hr, x⟩, is⟩, .inr ⟨a, ⟨ih (by have := wi.1; omega) (.inl gives.2.1), gives.1, gives.2.1,
        fun c hc => .inl (gives.2.2 c hc), a, .inl rfl, fun d hd en => ?_⟩, wi⟩⟩
      -- The only ending there is `r`, and it does not reach so high.
      have : d = r := ((mem d).mp hd.1.here).2.resolve_left (by rw [hd.2.2.1]; nofun)
      subst this; exact absurd en.1 (by have := wi.1; omega)
  exact ⟨g, fun s hs => ((mem s).mp hs).1, main b (Nat.le_refl _) (.inr rfl)⟩
/-- So whatever was lifted from an item still is, and nothing else. -/
theorem raised_uncounted {h more : List Fact} (one : OneName (h ++ more)) (bad : ∀ x, Said more x → ¬ Good (h ++ more) x)
    (never : ∀ r g, Ruled more r → (∀ s, Ruled g s → Ruled (h ++ more) s) → ¬ Counts g r) (free : ∀ x, Said more x → Unawaited h x)
    {x : Edit} (sx : Said h x) (gx : Good h x) (n : Name) : Raised (h ++ more) x n ↔ Raised h x n := by
  have both := uncounted one bad (fun r hr => never r _ hr fun _ => id) free
  -- What its author had heard of is the same, but for rules that never could be made.
  have old : ∀ {g : List Fact}, (∀ r, Ruled g r → Ruled (h ++ more) r) → ∀ r, Counts g r ∨ Backed g r → Ruled h r := fun s r b =>
    (ruled_append.mp (s r (b.elim Counts.here Backed.here))).resolve_right fun hr => b.elim (never r _ hr s) fun b =>
      have ⟨g, t, c⟩ := backed_counts b; never r g hr (fun q m => s q (t q m)) c
  have nm : ∀ {y : Edit} r, Counts (named y (h ++ more)) r ↔ Counts (named y h) r := fun {y} r => (between
    (fun r m => ruled_named.mpr ((ruled_named.mp m).imp (fun hr => ruled_append.mpr (.inl hr)) id))
    (fun r c => ruled_named.mpr ⟨old (fun r m => (ruled_named.mp m).1) r (.inl c), (ruled_named.mp c.here).2⟩) r).symm
  have cn : ∀ {y : Edit} r, Counts (heardBy y (h ++ more)) r ↔ Counts (heardBy y h) r := fun r => by
    rw [counts_heard, counts_heard, nm]
  have beside : ∀ {y : Edit} r, Counts (.rule r :: named y (h ++ more)) r ↔ Counts (.rule r :: named y h) r := fun {y} r => by
    rw [_root_.Ecrdt.counts_iff, _root_.Ecrdt.counts_iff]
    refine and_congr (by simp [Ruled]) (or_congr Iff.rfl (exists_congr fun a => and_congr_left fun wi => ?_))
    rw [above_stands wi.1, above_stands wi.1]; exact stands_level fun q _ => nm q
  have by_ : ∀ {y : Edit} r, Ruled h r → (Ruled (heardBy y (h ++ more)) r ↔ Ruled (heardBy y h) r) := fun r hr => by
    rw [ruled_by, ruled_by, beside]; exact and_congr (iff_of_true (ruled_append.mpr (.inl hr)) hr) Iff.rfl
  have less : ∀ {y : Edit} r, Ruled (heardBy y h) r → Ruled (heardBy y (h ++ more)) r := fun r m => (by_ r (ruled_by.mp m).1).mpr m
  have bk : ∀ {y : Edit} r, Backed (heardBy y (h ++ more)) r ↔ Backed (heardBy y h) r := fun {y} r => (backed_between less
    (fun r b => (by_ r (old (fun r m => (ruled_by.mp m).1) r (.inr b))).mp b.here) r).symm
  unfold Raised; simp only [← and_assoc, both]
  refine exists_congr fun y => and_congr Iff.rfl (or_congr Iff.rfl (and_congr Iff.rfl (and_congr Iff.rfl (and_congr ?_ (and_congr ?_ ?_)))))
  · unfold NoHole; simp only [cn]
    refine forall_congr' fun r => forall_congr' fun s => forall_congr' fun _ => ⟨fun q hs o m => ?_, fun q hs o m => ?_⟩
    · exact (by_ s hs).mp (q (ruled_append.mpr (.inl hs)) o m)
    · rcases ruled_append.mp hs with hs | hm
      · exact (by_ s hs).mpr (q hs o m)
      · refine ruled_by.mpr ⟨hs, o.1, .inr (never s _ hm fun t ht => ?_)⟩
        exact (ruled_cases ht).elim (fun e => e ▸ hs) fun ht => (ruled_named.mp ht).1
  · have one' : OneName h := one.fewer fun f q => List.mem_append.mpr (.inl q)
    refine (acts_elsewhere (h := heardBy y h) (k := heardBy y (h ++ more)) (fun r => (cn r).symm) (fun r => (bk r).symm)
      (fun z sz => said_by.mpr (said_append.mpr (.inl (said_by.mp sz)))) fun z sz no => mentions_by ?_).2.symm
    rintro ⟨v, u, m⟩
    have sz' := (said_append.mp (said_by.mp sz)).resolve_left fun q => no (said_by.mpr q)
    have sv : Said h v := u.elim (fun e => e ▸ sx) (·.2)
    rcases List.mem_append.mp m with m | m
    · obtain ⟨w, sw, nw, gw⟩ := (under_good one' gx u).isMet _ m
      have : z = w := one.said (said_append.mpr (.inr sz')) (said_append.mpr (.inl sw)) nw.symm
      exact no (said_by.mpr (this ▸ sw))
    · exact free z sz' v sv m
  · rw [allowed_eq cn]
theorem cell_after_uncounted {h : List Fact} {x : Edit} (one : OneName (.said x :: h)) (bad : ¬ Good (.said x :: h) x)
    (free : Unawaited h x) (n : Name) (live : made h n (ok h) = true) : cell (.said x :: h) n = cell h n := by
  have s := same_cons h (.said x)
  rw [cell_same (Same.said s) (Same.ruled s)]
  have only : ∀ y, Said [.said x] y → y = x := fun y sy => ((said_cons.mp sy).resolve_right fun q => (by cases q.1)).1
  have one' : OneName (h ++ [.said x]) := one.fewer fun f => (s f).mpr
  have bad' : ∀ y, Said [.said x] y → ¬ Good (h ++ [.said x]) y := fun y sy g => bad (only y sy ▸ (good_same (Same.said s) (Same.ruled s) y).mpr g)
  have quiet : ∀ {P : Rule → Prop} r, Ruled [.said x] r → P r := fun r hr => by simp [Ruled] at hr
  have free' : ∀ y, Said [.said x] y → Unawaited h y := fun y sy => only y sy ▸ free
  have both := uncounted one' bad' quiet free'
  have er : erased (h ++ [.said x]) n = erased h n := by
    rw [Bool.eq_iff_iff, erased_iff, erased_iff]; simp only [← and_assoc, both]
  have hi : hidden (h ++ [.said x]) n = hidden h n := by
    rw [Bool.eq_iff_iff, hidden_iff, hidden_iff]; simp only [← and_assoc, both]
    exact exists_congr fun y => and_congr_right fun q => not_congr (raised_uncounted one' bad' (fun r _ hr => (quiet (P := fun _ => False) r hr).elim) free' q.1.1 q.1.2 n)
  have md : made (h ++ [.said x]) n (ok (h ++ [.said x])) = true := by
    obtain ⟨y, sy, ny, my, oy⟩ := made_iff.mp live
    have q := (both y).mpr ⟨sy, (ok_iff ..).mp oy⟩
    exact made_iff.mpr ⟨y, q.1, ny, my, (ok_iff ..).mpr q.2⟩
  rw [cell_made live, cell_made md, er, hi]
end Ecrdt.Model
