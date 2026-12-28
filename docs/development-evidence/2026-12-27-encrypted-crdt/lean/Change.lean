import Tools
import Spec
/-! The model meets the specification, one theorem for each requirement. -/
namespace Ecrdt.Model
open Library

theorem acc (h : List Fact) (e : Edit) : Accepted library h e ↔ Good h e := by
  unfold Accepted; rw [on_eq]; exact accepted_iff h e
theorem ref (h : List Fact) (e : Edit) : Refused library h e ↔ Bad h e := by
  unfold Refused; rw [on_eq]; exact refused_iff h e

theorem said_cons {h : List Fact} {x y : Edit} : Said (.said x :: h) y ↔ y = x ∨ Said h y := by
  unfold Said; rw [List.mem_cons]; exact or_congr (by simp) Iff.rfl
theorem said_rule {h : List Fact} {r : Rule} {y : Edit} : Said (.rule r :: h) y ↔ Said h y := by simp [Said]
theorem ruled_said {h : List Fact} {x : Edit} {r : Rule} : Ruled (.said x :: h) r ↔ Ruled h r := by simp [Ruled]
theorem ruled_cons {h : List Fact} {d r : Rule} : Ruled (.rule d :: h) r ↔ r = d ∨ Ruled h r := by
  unfold Ruled; rw [List.mem_cons]; exact or_congr (by simp) Iff.rfl
theorem said_append {a b : List Fact} {x : Edit} : Said (a ++ b) x ↔ Said a x ∨ Said b x := List.mem_append
theorem ruled_append {a b : List Fact} {x : Rule} : Ruled (a ++ b) x ↔ Ruled a x ∨ Ruled b x := List.mem_append

/-! ### What each cell means -/

theorem made_iff {h : List Fact} {n : Name} {p : Edit → Bool} :
    made h n p = true ↔ ∃ x, Said h x ∧ x.name = n ∧ x.makes = true ∧ p x = true := by
  unfold made; rw [someAct_iff]; simp [and_assoc]
theorem erased_iff {h : List Fact} {n : Name} : erased h n = true ↔ ∃ x, Said h x ∧ Good h x ∧ n ∈ x.erases := by
  unfold erased; rw [someAct_iff]; simp only [Bool.and_eq_true, List.contains_iff_mem, ok_iff, and_comm]
theorem past_iff {h : List Fact} {y x : Edit} {n : Name} : wentPast h y x n = true ↔ WentPast Bad h y x n := by
  unfold wentPast WentPast
  simp only [Bool.and_eq_true, Bool.or_eq_true, List.contains_iff_mem, beq_iff_eq, Option.any_eq_true, List.any_eq_true, List.mem_range, Nat.lt_succ_iff,
      refused_iff, stands_iff, and_assoc]
  refine and_congr Iff.rfl (and_congr Iff.rfl ⟨fun ⟨t, e, s, le, q⟩ => ⟨s, ⟨t, e, le⟩, q⟩, fun ⟨s, ⟨t, e, le⟩, q⟩ => ⟨t, e, s, le, q⟩⟩)
/-- What `Lifted` says, going by `Good` and `Bad`. -/
theorem lifted_iff {h : List Fact} {x : Edit} {n : Name} : Lifted library h x n ↔ ∃ y, Said h y ∧ Good h y ∧ ((x.name, n) ∈ y.reverses ∨ WentPast Bad h y x n) := by
  unfold Lifted WentPast; simp only [acc, ref]
theorem hides_iff {h : List Fact} {n : Name} {x : Edit} : hides h n x = true ↔ n ∈ x.hides ∧ Good h x ∧ ¬ Lifted library h x n := by
  unfold hides
  rw [Bool.and_eq_true, Bool.and_eq_true, List.contains_iff_mem, ok_iff, Bool.not_eq_true', ← Bool.not_eq_true, someAct_iff, lifted_iff, and_assoc]
  simp only [Bool.and_eq_true, Bool.or_eq_true, ok_iff, List.contains_iff_mem, past_iff]
theorem hidden_iff {h : List Fact} {n : Name} : hidden h n = true ↔ ∃ x, Said h x ∧ Good h x ∧ n ∈ x.hides ∧ ¬ Lifted library h x n := by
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

theorem erasedBy_iff {h : List Fact} {me n} : erasedBy h me n = true ↔ ∃ x, Said h x ∧ x.author = me ∧ n ∈ x.erases := by
  unfold erasedBy; rw [someAct_iff]; simp only [Bool.and_eq_true, beq_iff_eq, List.contains_iff_mem]
theorem not_erasedBy {h : List Fact} {me n} : erasedBy h me n = false ↔ ∀ x, Said h x → x.author = me → n ∉ x.erases := by
  rw [← Bool.not_eq_true, erasedBy_iff]
  exact ⟨fun q x s a m => q ⟨x, s, a, m⟩, fun q ⟨x, s, a, m⟩ => q x s a m⟩
theorem ownWords_iff {h : List Fact} {me n} : ownWords h me n = true ↔
    (∃ x, Said h x ∧ x.name = n ∧ x.makes = true ∧ x.author = me) ∧ ∀ x, Said h x → x.author = me → n ∉ x.erases := by
  unfold ownWords
  rw [Bool.and_eq_true, Bool.not_eq_true', not_erasedBy, made_iff]; simp only [beq_iff_eq]
theorem gone_iff (h : List Fact) (n : Name) : goneForGood h n = true ↔ ∃ x, Said h x ∧ x.author = founder ∧
    n ∈ x.erases ∧ x.needs = [] ∧ x.undoes = none ∧ WellMade x ∧ ∀ m ∈ x.covers, ∃ y, Said h y ∧ y.name = m ∧ y.part = x.part := by
  unfold goneForGood
  rw [someAct_iff]
  refine exists_congr fun x => and_congr Iff.rfl ?_
  have wm := wellMade_iff x
  rw [bne_eq_false_iff_eq] at wm
  simp only [Bool.and_eq_true, beq_iff_eq, List.contains_iff_mem, List.isEmpty_iff, Option.isNone_iff_eq_none, List.all_eq_true,
    someAct_iff, and_assoc, ← wm]
theorem gone_known {h : List Fact} {n : Name} (g : goneForGood h n = true) : ∃ y, Said h y ∧ y.name = n := by
  obtain ⟨x, _, _, er, _, _, _, all⟩ := (gone_iff h n).mp g
  obtain ⟨y, sy, ny, _⟩ := all n (List.mem_append.mpr (.inr er)); exact ⟨y, sy, ny⟩
/-- What is gone for good is erased, if it ever counted. -/
theorem gone_erased {h : List Fact} (one : OneName h) {n : Name} (g : goneForGood h n = true) : cell h n ≠ .present ∧ cell h n ≠ .hidden := by
  obtain ⟨x, sx, au, er, ne, un, wm, all⟩ := (gone_iff h n).mp g
  have gx : Good h x := by
    refine .build wm ?_ (.inl au) (fun _ => .inl au) (fun m hm => ?_) (fun m hm => by rw [ne] at hm; cases hm)
    · intro t st
      refine ⟨fun q => ?_, fun q => by rw [un] at q; cases q⟩
      obtain ⟨y, sy, ny, py⟩ := all _ q
      rw [one.said st sy ny.symm]; exact py
    · obtain ⟨y, sy, ny, _⟩ := all m hm; exact ⟨y, sy, ny⟩
  have e := erased_iff.mpr ⟨x, sx, gx, er⟩
  refine ⟨fun p => ?_, fun p => ?_⟩
  · have := (cell_present.mp p).2.1; rw [e] at this; cases this
  · have := (cell_hidden.mp p).2.1; rw [e] at this; cases this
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
  | draft e c => show (!_ || _) = (!_ || _); rw [gone_same acts, erasedBy_same acts]
  | _ => rfl
theorem mem_forget {me : Who} {h : List Fact} {f : Fact} : f ∈ forget me h ↔ f ∈ h ∧ kept h me f = true := List.mem_filter

/-! ### When two histories count as the same on somebody's device -/

structure Match (me : Who) (s h : List Fact) : Prop where
  acts : ∀ x, Said s x ↔ Said h x
  rules : ∀ r, Ruled s r ↔ Ruled h r
  newer : ∀ e, Fact.newer e ∈ s ↔ Fact.newer e ∈ h
  fewer : ∀ f ∈ s, f ∈ h
  content : ∀ n c k, Fact.content n c k ∈ h → Fact.content n c k ∈ s ∨ kept h me (.content n c k) = false
  draft : ∀ e c, Fact.draft e c ∈ h → Fact.draft e c ∈ s ∨ kept h me (.draft e c) = false

theorem Same.match {a b : List Fact} (s : Same a b) (me : Who) : Match me a b :=
  ⟨Same.said s, Same.ruled s, fun _ => s _, fun _ => (s _).mp, fun _ _ _ m => .inl ((s _).mpr m), fun _ _ m => .inl ((s _).mpr m)⟩
theorem Match.refl (me) (h : List Fact) : Match me h h := Same.match (fun _ => Iff.rfl) me
theorem lost_gone {h : List Fact} {me n c k} (l : kept h me (.content n c k) = false) : goneForGood h n = true ∧ ownWords h me n = false := by
  have l : (!goneForGood h n || ownWords h me n) = false := l
  rw [Bool.or_eq_false_iff, Bool.not_eq_false'] at l; exact l
theorem lost_draft {h : List Fact} {me e c} (l : kept h me (.draft e c) = false) :
    goneForGood h e.name = true ∧ (e.author = me → erasedBy h me e.name = true) := by
  have l : (!goneForGood h e.name || (e.author == me && !erasedBy h me e.name)) = false := l
  rw [Bool.or_eq_false_iff, Bool.not_eq_false', Bool.and_eq_false_iff, Bool.not_eq_false'] at l
  exact ⟨l.1, fun a => l.2.resolve_left (by simp [a])⟩

theorem both_iff {h : List Fact} {me you p} : (holdsIn h me p && holdsIn h you p) = true ↔ Both h me you p := by
  rw [Bool.and_eq_true, holdsIn_iff, holdsIn_iff]; rfl
theorem digest_iff {h : List Fact} {me you : Who} {f : Fact} : library.digest me h you f = true ↔ f ∈ h ∧ ∃ p, place f = some p ∧ Both h me you p := by
  show digest me h you f = true ↔ _
  simp only [digest, Bool.and_eq_true, List.contains_iff_mem, Option.any_eq_true, ← both_iff]
theorem puzzled_iff {h : List Fact} {p : Part} : puzzled h p = true ↔ ∃ e, Unreadable h e ∧ e.part = p := by
  unfold puzzled; rw [List.any_eq_true]
  constructor
  · rintro ⟨f, hf, pf⟩
    cases f <;> simp only [Bool.and_eq_true, beq_iff_eq, Bool.or_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, granted_iff, stands_iff, barred_iff,
        reduceCtorEq] at pf
    obtain ⟨⟨rfl, g⟩, q⟩ := pf; exact ⟨_, ⟨hf, g, q⟩, rfl⟩
  · rintro ⟨e, ⟨hf, g, q⟩, rfl⟩
    refine ⟨_, hf, ?_⟩
    simp only [Bool.and_eq_true, beq_iff_eq, Bool.or_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, granted_iff, stands_iff, barred_iff]
    exact ⟨⟨trivial, g⟩, q⟩
/-- The same acts, rules and unreadable records, and the same content for whatever is on view or only deleted, give the same answers. -/
theorem alike_of {s h : List Fact} (acts : ∀ x, Said s x ↔ Said h x) (rules : ∀ r, Ruled s r ↔ Ruled h r)
    (newer : ∀ e, Fact.newer e ∈ s ↔ Fact.newer e ∈ h)
    (here : ∀ {n c k}, cell h n = .present ∨ cell h n = .hidden → (Fact.content n c k ∈ s ↔ Fact.content n c k ∈ h)) : Alike library s h := by
  have near {w p k n} : Allowed s w p k n ↔ Allowed h w p k n := allowed_near fun r _ => rules r
  refine ⟨verdict_same acts rules, cell_same acts rules, ?_, page_same acts rules, credits_same acts rules,
    final_same acts, gap_same acts rules, caught_same rules, fun p => ?_, fun p w => stands_same rules w p .read none, ?_, ?_⟩
  · intro n c
    show shows s n c = shows h n c
    unfold shows
    rw [cell_same acts rules]
    by_cases p : cell h n = .present
    · congr 1
      rw [Bool.eq_iff_iff, holds_iff, holds_iff]
      simp only [acts, good_same acts rules]
      exact exists_congr fun k => and_congr (here (.inl p)) Iff.rfl
    · have : (cell h n == Cell.present) = false := by simpa using p
      rw [this]; rfl
  · show puzzled s p = puzzled h p
    rw [Bool.eq_iff_iff, puzzled_iff, puzzled_iff]; unfold Unreadable MayWrite
    simp only [newer, near, granted_near (a := s) (b := h) fun r _ => rules r, barred_near (a := s) (b := h) fun r _ => rules r]
  · intro w f
    show f ∈ give s w ↔ f ∈ give h w
    unfold give; rw [List.mem_eraseDups, List.mem_eraseDups, List.mem_filter, List.mem_filter, released_same acts rules]
    refine and_congr_left fun b => ?_
    cases f with
    | said x => exact acts x
    | rule x => exact rules x
    | newer k => exact newer k
    | content n c k =>
      obtain ⟨x, _, _, _, q⟩ := made_iff.mp b
      simp only [Bool.and_eq_true, Bool.or_eq_true, beq_iff_eq] at q
      exact here (q.2.imp id And.left)
    | _ => cases b
  · intro me w f
    rw [Bool.eq_iff_iff, digest_iff, digest_iff]; unfold Both Holds_in; simp only [near]
    refine and_congr_left fun ⟨p, e, _⟩ => ?_
    cases f <;> first | cases e; done | exact acts _ | exact rules _ | exact newer _
theorem Match.alike {me : Who} {s h : List Fact} (m : Match me s h) (one : OneName h ∨ ∀ n c k, Fact.content n c k ∈ h → Fact.content n c k ∈ s) :
    Alike library s h := alike_of m.acts m.rules m.newer fun {n c k} p => by
  refine ⟨m.fewer _, fun hc => ?_⟩
  rcases one with one | all
  · exact (m.content _ _ _ hc).resolve_right fun g => p.elim (gone_erased one (lost_gone g).1).1 (gone_erased one (lost_gone g).1).2
  · exact all _ _ _ hc

theorem mine_iff {me : Who} {h : List Fact} {e : Edit} {c : Content} : mine me h e c = true ↔ Own h me e c := by
  unfold mine Own
  rw [Bool.and_eq_true, Bool.and_eq_true, beq_iff_eq, Bool.not_eq_true', not_erasedBy, List.any_eq_true, and_assoc]
  refine and_congr Iff.rfl (and_congr Iff.rfl ⟨?_, ?_⟩)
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
  refine and_congr_right fun au => and_congr_right fun free => ⟨?_, ?_⟩
  · rintro (d | ⟨k, a, b, d, l⟩)
    · exact .inl (m.fewer _ d)
    · exact .inr ⟨k, a, b, m.fewer _ d, l⟩
  · rintro (d | ⟨k, a, b, d, l⟩)
    · refine .inl ((m.draft _ _ d).resolve_right fun q => ?_)
      have := (lost_draft q).2 au; rw [not_erasedBy.mpr free] at this; cases this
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
  · rw [← m.acts]; unfold Said; rw [mem_forget]; exact ⟨fun q => q.1, fun q => ⟨q, rfl⟩⟩
  · rw [← m.rules]; unfold Ruled; rw [mem_forget]; exact ⟨fun q => q.1, fun q => ⟨q, rfl⟩⟩
  · rw [← m.newer, mem_forget]; exact ⟨fun q => q.1, fun q => ⟨q, rfl⟩⟩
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
theorem _root_.Ecrdt.OneName.fewer {a b : List Fact} (one : OneName b) (sub : ∀ f ∈ a, f ∈ b) : OneName a :=
  fun x y sx sy => one x y (sx.imp (sub _) fun ⟨c, m⟩ => ⟨c, sub _ m⟩) (sy.imp (sub _) fun ⟨c, m⟩ => ⟨c, sub _ m⟩)
/-- What was rightly dropped from a part of a history is rightly dropped from the whole. -/
theorem lost_grows {me : Who} {a b : List Fact} (one : OneName b) (sub : ∀ f ∈ a, f ∈ b) {f : Fact} (l : kept a me f = false)
    (nj : ∀ k, f ≠ .junk k) : kept b me f = false := by
  have acts : ∀ x, Said a x → Said b x := fun x => sub _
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
    obtain ⟨g, o⟩ := lost_draft l
    show (!_ || (_ && !_)) = false
    rw [gone_mono acts g, Bool.not_true, Bool.false_or, Bool.and_eq_false_iff, Bool.not_eq_false']
    by_cases au : e.author = me
    · obtain ⟨x, sx, q⟩ := erasedBy_iff.mp (o au); exact .inr (erasedBy_iff.mpr ⟨x, acts x sx, q⟩)
    · exact .inl (by simpa using au)
  | junk k => exact absurd rfl (nj k)
  | _ => cases l
theorem Match.append {me : Who} {s h t k : List Fact} (one : OneName (h ++ k)) (m : Match me s h) (m' : Match me t k) : Match me (s ++ t) (h ++ k) where
  acts x := by rw [said_append, said_append, m.acts, m'.acts]
  rules x := by rw [ruled_append, ruled_append, m.rules, m'.rules]
  newer x := by rw [List.mem_append, List.mem_append, m.newer, m'.newer]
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
      have := ih one' (m.append (one'.fewer fun f q => List.mem_append.mpr (.inl q)) (.refl me p.facts))
      rw [List.append_assoc] at this
      exact this
    | forget => exact ih one m.forget
theorem live_from (me : Who) (steps : List Step) (one : OneName (taken steps)) : Match me (library.live me library.start steps) (taken steps) :=
  live_match me steps (h := []) one (.refl me [])
/-- Without any assumption about names, the acts and rules are all there and nothing else has appeared. -/
theorem live_plain (me : Who) (steps : List Step) : ∀ {s h : List Fact}, (∀ f, shared f = true → (f ∈ s ↔ f ∈ h)) → (∀ f ∈ s, f ∈ h) →
    (∀ f, shared f = true → (f ∈ now me s steps ↔ f ∈ h ++ taken steps)) ∧ ∀ f ∈ now me s steps, f ∈ h ++ taken steps := by
  induction steps with
  | nil => intro s h a b; simpa [now, Library.live, taken] using ⟨a, b⟩
  | cons t rest ih =>
    intro s h a b
    cases t with
    | take p =>
      have := @ih (s ++ p.facts) (h ++ p.facts) (fun f sf => by rw [List.mem_append, List.mem_append, a f sf])
        fun f q => List.mem_append.mpr ((List.mem_append.mp q).imp (b f) id)
      rw [List.append_assoc] at this; exact this
    | forget =>
      refine @ih (forget me s) h (fun f sf => ?_) fun f q => b f (mem_forget.mp q).1
      rw [mem_forget, a f sf]
      refine ⟨fun q => q.1, fun q => ⟨q, ?_⟩⟩
      cases f <;> first | rfl | cases sf
theorem live_shared (me : Who) (steps : List Step) (f : Fact) (sf : shared f = true) : f ∈ now me [] steps ↔ f ∈ taken steps :=
  (live_plain me steps (s := []) (h := []) (fun _ _ => Iff.rfl) (fun _ => id)).1 f sf
theorem live_fewer (me : Who) (steps : List Step) (f : Fact) (m : f ∈ now me [] steps) : f ∈ taken steps :=
  (live_plain me steps (s := []) (h := []) (fun _ _ => Iff.rfl) (fun _ => id)).2 f m

/-! ### What a new rule or a new act can change -/

theorem skip {h : List Fact} {r : Rule} {Q : Rule → Prop} (no : ¬ Q r) : ∀ s, Q s → (Ruled h s ↔ Ruled (.rule r :: h) s) := fun _ q =>
  ⟨fun hs => ruled_cons.mpr (.inr hs), fun hs => (ruled_cons.mp hs).resolve_left fun e => no (e ▸ q)⟩
/-- A rule that touches nothing that `e` rests on changes nothing for `e`. -/
theorem rule_elsewhere {h : List Fact} {e : Edit} {r : Rule} (off : ∀ y, Under h e y → ¬ Touches h r y) :
    (Good h e ↔ Good (.rule r :: h) e) ∧ (Bad h e ↔ Bad (.rule r :: h) e) :=
  local_answer (Under h e) (fun _ _ _ _ => said_rule.symm) (fun _ u _ m s => under_closed u m s)
    (fun y u _ => barred_near (skip fun a => off y u (.inl a))) (fun y u _ => allowed_near (skip fun a => off y u (.inl a)))
    (fun y u _ some => recall_near (skip fun a => off y u (.inr ⟨a, some⟩))) e (.inl rfl)
theorem not_theirs {h : List Fact} {r : Rule} {y : Edit} (ne : y.author ≠ r.who) : ¬ Touches h r y := fun t => ne (t.elim (·.2.2.1.symm) (·.1.2.2.1.symm))
/-- Acts that `e` and its foundations never mention, and rules that are not the founder's, change nothing for `e`. -/
theorem acts_elsewhere {h k : List Fact} {e : Edit} (rules : ∀ r, r.by_ = founder → (Ruled h r ↔ Ruled k r)) (more : ∀ x, Said h x → Said k x)
    (off : ∀ x, Said k x → ¬ Said h x → ¬ Mentions h e x.name) : (Good h e ↔ Good k e) ∧ (Bad h e ↔ Bad k e) := by
  refine local_answer (Under h e) (fun y u z m => ⟨more z, fun s => ?_⟩) (fun _ u _ m s => under_closed u m s)
    (fun y _ _ => barred_near fun r a => rules r a.1) (fun y _ _ => allowed_near fun r a => rules r a.1)
    (fun y _ _ _ => recall_near fun r a => rules r a.1) e (.inl rfl)
  exact Classical.byContradiction fun no => off z s no ⟨y, u, m⟩
theorem act_elsewhere {h : List Fact} {e x : Edit} (off : ¬ Mentions h e x.name) :
    (Good h e ↔ Good (.said x :: h) e) ∧ (Bad h e ↔ Bad (.said x :: h) e) :=
  acts_elsewhere (fun _ _ => ruled_said.symm) (fun _ s => said_cons.mpr (.inr s))
    (fun _ s no => (said_cons.mp s).resolve_right no ▸ off)
theorem under_mono {a b : List Fact} (sub : ∀ x, Said a x → Said b x) {e y : Edit} (u : Under a e y) : Under b e y := by
  rcases u with e | ⟨r, s⟩
  · exact .inl e
  refine .inr ⟨?_, sub _ s⟩
  clear s; generalize y.name = n at r ⊢
  induction r with
  | here e n need => exact .here e n need
  | there e x n need said _ ih => exact .there e x n need (sub _ said) ih
theorem mentions_upTo {s : Nat} {h : List Fact} {e : Edit} {n : Name} (off : ¬ Mentions h e n) : ¬ Mentions (upTo s h) e n :=
  fun ⟨y, u, m⟩ => off ⟨y, under_mono (fun _ => said_upTo.mp) u, m⟩
/-- Whatever something that counts rests on counts too. -/
theorem under_good {h : List Fact} (one : OneName h) {e y : Edit} (g : Good h e) (u : Under h e y) : Good h y := by
  rcases u with rfl | ⟨r, sy⟩
  · exact g
  · generalize hn : y.name = n at r
    induction r with
    | here e n need =>
      obtain ⟨z, sz, nz, gz⟩ := g.isMet n need
      exact one.said sz sy (nz.trans hn.symm) ▸ gz
    | there e x n need said _ ih =>
      obtain ⟨z, sz, nz, gz⟩ := g.isMet _ need
      exact ih (one.said sz said nz ▸ gz) hn
theorem known_append {a b : List Fact} {n : Name} (k : Known a n) : Known (a ++ b) n := by
  obtain ⟨x, sx, nx⟩ := k; exact ⟨x, said_append.mpr (.inl sx), nx⟩
/-- What counts goes on counting when more arrives, unless a refusal by the founder does. -/
theorem good_grows {a b : List Fact} (one : OneName (a ++ b)) (only : ∀ r, Ruled b r → r.allow = true ∨ r.by_ ≠ founder) :
    ∀ {e}, Good a e → Good (a ++ b) e := by
  intro e g
  have still : ∀ {w p k} {d : Rule}, Ruled (a ++ b) d → About d w p k → d.allow = false → Ruled a d := fun hd ab al =>
    (ruled_append.mp hd).resolve_right fun hd => (only _ hd).elim (fun t => by rw [al] at t; cases t) fun nf => nf ab.1
  induction g with
  | mk e made straight may back covered found here rest ih =>
    have known : ∀ x, Said (a ++ b) x → x.name ∈ e.covers → Said a x := fun x sx m => by
      obtain ⟨y, sy, ny⟩ := covered _ m
      rw [one.said sx (said_append.mpr (.inl sy)) ny.symm]; exact sy
    refine .build made (fun x sx => ?_) ?_ (fun ⟨x, sx, m, ne⟩ => ?_) (fun n hn => known_append (covered n hn))
      fun n hn => ⟨found n, said_append.mpr (.inl (here n hn).1), (here n hn).2, ih n hn⟩
    · exact ⟨fun q => (straight x (known x sx q)).1 q, fun q => (straight x (known x sx (undone_covered made q))).2 q⟩
    · exact may.imp id fun ⟨r, hr, ab, al, cv, no⟩ => ⟨r, ruled_append.mpr (.inl hr), ab, al, cv, fun d hd abd ald => no d (still hd abd ald) abd ald⟩
    · exact (back ⟨x, known x sx (lifts_covers m), m, ne⟩).imp id fun ⟨r, ⟨hr, ab, al, cv, no⟩, pa⟩ =>
        ⟨r, ⟨ruled_append.mpr (.inl hr), ab, al, cv, fun d hd abd ald => no d (still hd abd ald) abd ald⟩, pa⟩
/-- A right that is there with more refusals is there without them. -/
theorem allowed_shrinks {a b : List Fact} (less : ∀ r, Ruled b r → Ruled a r) (only : ∀ r, Ruled a r → r.allow = true → Ruled b r) {w p k n}
    (q : Allowed a w p k n) : Allowed b w p k n :=
  q.imp id fun ⟨r, hr, ab, al, cv, no⟩ => ⟨r, only r hr al, ab, al, cv, fun d hd => no d (less d hd)⟩
/-- One refusal more never makes anything count. -/
theorem good_shrinks {h : List Fact} {d : Rule} (al : d.allow = false) : ∀ {e}, Good (.rule d :: h) e → Good h e := by
  intro e g
  have less : ∀ r, Ruled h r → Ruled (.rule d :: h) r := fun _ hr => ruled_cons.mpr (.inr hr)
  have only : ∀ r, Ruled (.rule d :: h) r → r.allow = true → Ruled h r := fun r hr t => (ruled_cons.mp hr).resolve_left fun e => by rw [e, al] at t; cases t
  induction g with
  | mk e made straight may back covered found here rest ih =>
    refine .build made (fun x sx => straight x (said_rule.mpr sx)) (allowed_shrinks less only may) (fun ⟨x, sx, q⟩ => ?_)
      (fun n hn => ?_) fun n hn => ⟨found n, said_rule.mp (here n hn).1, (here n hn).2, ih n hn⟩
    · exact (back ⟨x, said_rule.mpr sx, q⟩).imp id fun ⟨r, ⟨hr, ab, alr, cv, no⟩, pa⟩ => ⟨r, ⟨only r hr alr, ab, alr, cv, fun d hd => no d (less d hd)⟩, pa⟩
    · obtain ⟨x, sx, nx⟩ := covered n hn; exact ⟨x, said_rule.mp sx, nx⟩
theorem same_cons (h : List Fact) (f : Fact) : Same (f :: h) (h ++ [f]) := fun g => by simp [or_comm]
theorem good_after_act {h : List Fact} {x e : Edit} (one : OneName (.said x :: h)) (g : Good h e) : Good (.said x :: h) e := by
  have s := same_cons h (.said x)
  exact (good_same (Same.said s) (Same.ruled s) e).mpr (good_grows (one.fewer fun f => (s f).mpr) (fun r m => by simp [Ruled] at m) g)

/-- Acts that do not count, and that nobody was waiting to hear of, and rules that are not the founder's leave every other judgement as it was. -/
theorem uncounted {h more : List Fact} (one : OneName (h ++ more)) (bad : ∀ x, Said more x → ¬ Good (h ++ more) x)
    (quiet : ∀ r, Ruled more r → r.by_ ≠ founder) (free : ∀ x, Said more x → Unawaited h x) :
    ∀ y, (Said (h ++ more) y ∧ Good (h ++ more) y) ↔ (Said h y ∧ Good h y) := by
  have back : ∀ r, r.by_ = founder → (Ruled (h ++ more) r ↔ Ruled h r) := fun r f =>
    ⟨fun hr => (ruled_append.mp hr).resolve_right fun hr => quiet r hr f, fun hr => ruled_append.mpr (.inl hr)⟩
  refine fun y => ⟨?_, fun ⟨s, g⟩ => ⟨said_append.mpr (.inl s), good_grows one (fun r hr => .inr (quiet r hr)) g⟩⟩
  rintro ⟨sy, g⟩
  induction g with
  | mk e made straight may lift covered found here rest ih =>
    have ge : Good (h ++ more) e := .mk e made straight may lift covered found here rest
    have se : Said h e := (said_append.mp sy).resolve_right fun q => bad e q ge
    refine ⟨se, .build made (fun t st => straight t (said_append.mpr (.inl st))) ((allowed_near fun r a => back r a.1).mp may)
      (fun ⟨x, sx, q⟩ => (recall_near fun r a => back r a.1).mp (lift ⟨x, said_append.mpr (.inl sx), q⟩)) ?_ ?_⟩
    · intro n hn
      obtain ⟨t, st, nt⟩ := covered n hn
      rcases said_append.mp st with st | st
      · exact ⟨t, st, nt⟩
      · exact absurd (nt ▸ hn) (free t st e se)
    · intro n hn
      have q := ih n hn (here n hn).1
      exact ⟨found n, q.1, (here n hn).2, q.2⟩
/-- So whatever was lifted from an item still is, and nothing else. -/
theorem lifted_uncounted {h more : List Fact} (one : OneName (h ++ more)) (bad : ∀ x, Said more x → ¬ Good (h ++ more) x)
    (quiet : ∀ r, Ruled more r → r.by_ ≠ founder) (free : ∀ x, Said more x → Unawaited h x) {x : Edit} (sx : Said h x) (gx : Good h x) (n : Name) :
    Lifted library (h ++ more) x n ↔ Lifted library h x n := by
  have both := uncounted one bad quiet free
  rw [lifted_iff, lifted_iff]; simp only [← and_assoc, both]
  refine exists_congr fun y => and_congr Iff.rfl (or_congr Iff.rfl (and_congr Iff.rfl (and_congr Iff.rfl (exists_congr fun s => and_congr Iff.rfl (and_congr ?_ ?_)))))
  · have one' : OneName h := one.fewer fun f q => List.mem_append.mpr (.inl q)
    refine (acts_elsewhere (h := upTo s h) (k := upTo s (h ++ more)) (fun r f => ?_) (fun z sz => said_upTo.mpr (said_append.mpr (.inl (said_upTo.mp sz))))
      fun z sz no => mentions_upTo ?_).2.symm
    · rw [ruled_upTo, ruled_upTo, ruled_append]
      exact ⟨fun ⟨a, b⟩ => ⟨.inl a, b⟩, fun ⟨a, b⟩ => ⟨a.resolve_right fun q => quiet r q f, b⟩⟩
    · rintro ⟨v, u, m⟩
      have sz' := (said_append.mp (said_upTo.mp sz)).resolve_left fun q => no (said_upTo.mpr q)
      have sv : Said h v := u.elim (fun e => e ▸ sx) (·.2)
      rcases List.mem_append.mp m with m | m
      · obtain ⟨w, sw, nw, gw⟩ := (under_good one' gx u).isMet _ m
        have : z = w := one.said (said_append.mpr (.inr sz')) (said_append.mpr (.inl sw)) nw.symm
        exact no (said_upTo.mpr (this ▸ sw))
      · exact free z sz' v sv m
  · refine allowed_near fun r a => ?_
    rw [ruled_upTo, ruled_upTo, ruled_append]
    exact ⟨fun ⟨q, b⟩ => ⟨q.resolve_right fun q => quiet r q a.1, b⟩, fun ⟨q, b⟩ => ⟨.inl q, b⟩⟩
theorem cell_after_uncounted {h : List Fact} {x : Edit} (one : OneName (.said x :: h)) (bad : ¬ Good (.said x :: h) x)
    (free : Unawaited h x) (n : Name) (live : made h n (ok h) = true) : cell (.said x :: h) n = cell h n := by
  have s := same_cons h (.said x)
  rw [cell_same (Same.said s) (Same.ruled s)]
  have only : ∀ y, Said [.said x] y → y = x := fun y sy => by simpa [Said] using sy
  have one' : OneName (h ++ [.said x]) := one.fewer fun f => (s f).mpr
  have bad' : ∀ y, Said [.said x] y → ¬ Good (h ++ [.said x]) y := fun y sy g => bad (only y sy ▸ (good_same (Same.said s) (Same.ruled s) y).mpr g)
  have quiet : ∀ r, Ruled [.said x] r → r.by_ ≠ founder := fun r hr => by simp [Ruled] at hr
  have free' : ∀ y, Said [.said x] y → Unawaited h y := fun y sy => only y sy ▸ free
  have both := uncounted one' bad' quiet free'
  have er : erased (h ++ [.said x]) n = erased h n := by
    rw [Bool.eq_iff_iff, erased_iff, erased_iff]; simp only [← and_assoc, both]
  have hi : hidden (h ++ [.said x]) n = hidden h n := by
    rw [Bool.eq_iff_iff, hidden_iff, hidden_iff]; simp only [← and_assoc, both]
    exact exists_congr fun y => and_congr_right fun q => not_congr (lifted_uncounted one' bad' quiet free' q.1.1 q.1.2 n)
  have md : made (h ++ [.said x]) n (ok (h ++ [.said x])) = true := by
    obtain ⟨y, sy, ny, my, oy⟩ := made_iff.mp live
    have q := (both y).mpr ⟨sy, (ok_iff ..).mp oy⟩
    exact made_iff.mpr ⟨y, q.1, ny, my, (ok_iff ..).mpr q.2⟩
  rw [cell_made live, cell_made md, er, hi]
end Ecrdt.Model
