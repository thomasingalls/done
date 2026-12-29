import Runs
import Talk
/-! **The program is the rule.** `lists_right`: what `Runs.lists` works out are the lists of `Rule.Lists`, no more and no fewer, for every history. So what is proved of the rule holds of the
    program, and what the program shows of a story is so. -/
namespace Ecrdt.Equal.Runs
open Ecrdt.Equal (Who Does Signed Choice)

abbrev w (ch : Choice) := signed ch
variable {ch : Choice}
theorem knows_iff (n m : Said) : (w ch).knows n m ↔ n.knows m = true := .rfl
theorem after_iff (n m : Said) : after n m = true ↔ (w ch).after n m := by unfold after Signed.after; simp [knows_iff]
theorem lets_iff (g : Said) (p : Who) : lets g p = true ↔ (w ch).lets g p := by
  unfold lets Signed.lets
  show _ ↔ g.does = .in_ p ∨ ∃ l, g.does = .these l ∧ p ∈ l
  cases g.does with
  | in_ q => simp only [beq_iff_eq, Does.in_.injEq, reduceCtorEq, false_and, exists_false, or_false]; exact eq_comm
  | out q => simp
  | these l => simp only [List.contains_iff_mem, reduceCtorEq, false_or, Does.these.injEq]; exact ⟨fun h => ⟨l, rfl, h⟩, fun ⟨_, e, h⟩ => e ▸ h⟩
  | hand q => simp
  | nothing => simp
theorem each_mem (l : List Who) (p : Who) : p ∈ each l ↔ p ∈ l := by
  induction l with
  | nil => simp [each]
  | cons a l ih =>
    show p ∈ (if (each l).contains a then each l else a :: each l) ↔ _
    split
    · rename_i c; rw [ih, List.mem_cons]; exact ⟨.inr, fun h => h.elim (fun e => e ▸ ih.mp (e ▸ (by simpa using c))) id⟩
    · rw [List.mem_cons, List.mem_cons, ih]
theorem each_nodup (l : List Who) : (each l).Nodup := by
  induction l with
  | nil => exact List.nodup_nil
  | cons a l ih =>
    show (if (each l).contains a then each l else a :: each l).Nodup
    split
    · exact ih
    · rename_i c; exact List.nodup_cons.mpr ⟨fun m => c (by simpa using m), ih⟩
theorem most_iff {l : List Who} (nd : l.Nodup) (P : Who → Bool) : most l P = true ↔ Most (· ∈ l) fun p => P p = true := by
  unfold most Most; rw [Bool.and_eq_true, decide_eq_true_eq, decide_eq_true_eq]
  constructor
  · exact fun h => ⟨l, l.filter P, fun _ => .rfl, nd, nd.sublist List.filter_sublist, fun p m => List.mem_filter.mp m, h⟩
  · rintro ⟨a, y, h1, h2, h3, h4, h5, h6⟩
    have := length_le h3 (m := l.filter P) fun p m => List.mem_filter.mpr (h4 p m)
    have := length_le nd (m := a) fun p m => (h1 p).mpr m
    omega

theorem many_iff {k : Nat} {l : List Who} {yes : List Who} (nd : yes.Nodup) {P : Who → Prop} (h : ∀ p, p ∈ yes ↔ P p) : many k l yes = true ↔ Many k (· ∈ l) P := by
  unfold many Many; rw [Bool.or_eq_true, decide_eq_true_eq, List.all_eq_true]; simp only [List.contains_iff_mem]
  constructor
  · exact fun x => ⟨yes, nd, fun p m => (h p).mp m, x⟩
  · rintro ⟨y, h1, h2, h3⟩
    have sub := length_le h1 (m := yes) fun p m => (h p).mpr (h2 p m)
    exact h3.imp (fun x => by omega) fun x p m => (h p).mpr (h2 p (x p m))

/-- A roll of the program stands for one of the rule. -/
structure Rep (r : Roll) (R : Equal.Roll Said) : Prop where
  nodup : r.has.Nodup
  has : ∀ p, R.has p ↔ p ∈ r.has
  may : ∀ m, R.may m ↔ r.may m = true
  clear : ∀ p m, R.clear p m ↔ r.clear p m = true
  kept : ∀ m, R.kept m ↔ r.kept m = true
  said : ∀ m, R.said m ↔ m ∈ r.said
  owner : ∀ p, R.owner p ↔ r.owner = some p
section
variable {r : Roll} {R : Equal.Roll Said} (h : Rep r R)
include h
theorem offered_iff (n : Said) : offered r n = true ↔ Offered (w ch) R n := by
  unfold offered Offered; simp only [List.any_eq_true, Bool.and_eq_true, beq_iff_eq, h.said, h.owner, and_assoc]; exact .rfl
theorem may_iff {asked : List Who} (n : Said) : may_ asked r n = true ↔ May (w ch) (· ∈ asked) R n := by
  unfold may_ May; rw [Bool.and_eq_true, h.may]; refine and_congr_right fun _ => ?_
  show _ ↔ (match n.does with | .in_ _ => _ | .out _ => _ | .hand _ => _ | _ => _ : Prop)
  cases n.does with
  | in_ p => exact (h.clear p n).symm
  | out p =>
    simp only [Bool.and_eq_true, Bool.or_eq_true, List.contains_iff_mem, List.any_eq_true, bne_iff_ne, h.has, h.owner, and_assoc, ne_eq, beq_iff_eq]
    refine and_congr_right fun _ => and_congr (by simp only [and_comm]) ⟨fun x o => x.resolve_left fun no => no o, fun x => (Classical.em (r.owner = some p)).symm.imp id x⟩
  | these l => simp
  | hand p => simp only [Bool.and_eq_true, beq_iff_eq, offered_iff (ch := ch) h]; exact .rfl
  | nothing => simp
theorem enough_iff (n : Said) : enough ch r n = true ↔ Enough (w ch) R n := by
  have has : R.has = (· ∈ r.has) := funext fun p => propext (h.has p)
  unfold enough Enough; rw [Bool.or_eq_true, beq_iff_eq, h.owner, has]
  refine or_congr .rfl (many_iff (each_nodup _) fun p => ?_)
  rw [each_mem, List.mem_cons]; refine or_congr .rfl ?_
  simp only [List.mem_map, List.mem_filter, Bool.and_eq_true, beq_iff_eq, h.said]
  exact ⟨fun ⟨m, ⟨a, b, c⟩, d⟩ => ⟨m, a, d, b, c⟩, fun ⟨m, a, d, b, c⟩ => ⟨m, ⟨a, b, c⟩, d⟩⟩
omit h in
theorem favours_iff (d : Does) (p : Who) : favours d p = true ↔ d.favours p := by unfold favours Does.favours; rw [Bool.or_eq_true, beq_iff_eq, beq_iff_eq]
theorem voices_iff {l : List Who} {s : Who → Bool} {S' : Who → Prop} (e : ∀ p, s p = true ↔ S' p) (p : Who) : p ∈ voices r l s ↔ Voices R (· ∈ l) S' p := by
  unfold voices Voices; rw [List.mem_filter, Bool.or_eq_true, bne_iff_ne, h.owner, ← e, ← Decidable.imp_iff_not_or]
theorem works_iff {g : List Said} {asked : List Who} (nd : asked.Nodup) (n : Said) : works ch g asked r n = true ↔ Works (w ch) (· ∈ g) (· ∈ asked) R n := by
  unfold works Works; show _ ↔ (match n.does with | .in_ _ => _ | .out _ => _ | .these _ => _ | .hand _ => _ | .nothing => _ : Prop)
  cases n.does with
  | in_ p => simp only [Bool.and_eq_true, may_iff (ch := ch) h, enough_iff h]
  | out p => simp only [Bool.and_eq_true, Bool.or_eq_true, beq_iff_eq, may_iff (ch := ch) h, enough_iff h]; exact .rfl
  | these l =>
    have sig : ∀ p, (g.any fun u => u.by_ == p && u.does == .these l && n.knows u) = true ↔ ∃ u, u ∈ g ∧ (w ch).by_ u = p ∧ (w ch).does u = .these l ∧ (w ch).knows n u := fun p => by
      simp only [List.any_eq_true, Bool.and_eq_true, beq_iff_eq, and_assoc]; exact .rfl
    simp only [Bool.and_eq_true, Bool.not_eq_true', List.isEmpty_eq_false_iff, most_iff (l := voices r asked _) (nd.sublist List.filter_sublist), ne_eq, and_assoc]
    refine and_congr_right fun _ => and_congr (most_congr (voices_iff h sig) fun p _ => sig p) (and_congr (many_iff (nd.sublist List.filter_sublist) fun p => ?_) ?_)
    · rw [List.mem_filter, sig]
    · cases e : r.owner with
      | none => simp only [true_iff]; intro o x; rw [h.owner, e] at x; cases x
      | some o =>
        simp only [Bool.or_eq_true, List.contains_iff_mem, sig]
        exact ⟨fun x o' y => by rw [h.owner, e] at y; cases y; exact x, fun x => x o ((h.owner o).mpr e)⟩
  | hand p => exact may_iff (ch := ch) h n
  | nothing => simp
theorem gone_iff {who : List Who} {L : Who → Prop} (hl : L = (· ∈ who)) {l : List Said} {P : Said → Prop} (lp : ∀ u, u ∈ l ↔ P u) (n m : Said) : gone_ ch who l r n m = true ↔ Gone (w ch) L P R n m := by
  subst hl
  have pn : (l.contains n && n.by_ != m.by_ || n.does == .out n.by_) = true ↔ P n ∧ n.by_ ≠ m.by_ ∨ n.does = .out n.by_ := by rw [Bool.or_eq_true, Bool.and_eq_true, List.contains_iff_mem, lp, beq_iff_eq, bne_iff_ne]
  have many := many_iff (k := ch.takes) (l := who) (yes := each ((l.filter fun u => u.does == n.does && n.knows u && !u.spares m).map (·.by_))) (each_nodup _)
    (P := fun p => ∃ u, P u ∧ u.by_ = p ∧ u.does = n.does ∧ n.knows u = true ∧ ¬ u.spares m = true) fun p => by
      rw [each_mem]; simp only [List.mem_map, List.mem_filter, Bool.and_eq_true, beq_iff_eq, lp, Bool.not_eq_true', ← Bool.not_eq_true]
      exact ⟨fun ⟨m, ⟨a, ⟨b, c⟩, x⟩, d⟩ => ⟨m, a, d, b, c, x⟩, fun ⟨m, a, d, b, c, x⟩ => ⟨m, ⟨a, ⟨b, c⟩, x⟩, d⟩⟩
  unfold gone_ Gone
  show _ ↔ (P n ∧ n.by_ ≠ m.by_ ∨ n.does = .out n.by_ → ¬ n.spares m = true) ∧ (m.knows n = true ∨ n.does = .out n.by_ ∨ P n ∧ R.owner n.by_ ∧ ¬ n.spares m = true ∨ Many ch.takes (· ∈ who) fun p => ∃ u, P u ∧ u.by_ = p ∧ u.does = n.does ∧ n.knows u = true ∧ ¬ u.spares m = true)
  rw [Bool.and_eq_true]; refine and_congr ?_ ?_
  · rw [Bool.or_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, pn, Bool.not_eq_true', ← Bool.not_eq_true]; exact ⟨fun x y => x.resolve_left fun k => k y, fun x => (Classical.em _).symm.imp id x⟩
  · rw [← many]; simp only [Bool.or_eq_true, Bool.and_eq_true, beq_iff_eq, List.contains_iff_mem, lp, h.owner, Bool.not_eq_true', ← Bool.not_eq_true, or_assoc, and_assoc]
theorem with_rep (g : List Said) (asked : List Who) (n : Said) : Rep (r.with_ ch g asked n) (R.with_ (w ch) (· ∈ g) (· ∈ asked) n) := by
  unfold Roll.with_ Equal.Roll.with_; show Rep _ (match n.does with | .in_ _ => _ | .out _ => _ | .these _ => _ | .hand _ => _ | .nothing => _)
  have ow : ∀ (P : Who → Bool) (p : Who), r.owner.filter P = some p ↔ P p = true ∧ r.owner = some p := fun P p => by
    cases r.owner with
    | none => simp
    | some o =>
      by_cases x : P o = true
      · simp only [Option.filter, x, ite_true, Option.some.injEq]; exact ⟨fun e => ⟨e ▸ x, e⟩, And.right⟩
      · simp only [Option.filter, x, ite_false, Option.some.injEq, reduceCtorEq, false_iff]; exact fun ⟨a, b⟩ => x (b ▸ a)
  cases n.does with
  | in_ p =>
    refine ⟨?_, fun q => ?_, fun m => ?_, h.clear, fun m => ?_, fun m => ?_, h.owner⟩
    · dsimp only; split
      · exact h.nodup
      · rename_i c; exact List.nodup_cons.mpr ⟨fun m => c (by simpa using m), h.nodup⟩
    · dsimp only; split
      · rename_i c; rw [h.has]; exact ⟨fun e => e.elim (fun e => e ▸ (by simpa using c)) id, .inr⟩
      · rw [h.has, List.mem_cons]
    · simp only [Bool.or_eq_true, Bool.and_eq_true, beq_iff_eq, h.may]; exact .rfl
    · simp only [Bool.or_eq_true, Bool.and_eq_true, beq_iff_eq, h.kept]; exact .rfl
    · simp only [List.mem_filter, h.said, h.has, Bool.or_eq_true, bne_iff_ne, ne_eq, Bool.not_eq_true', ← Bool.not_eq_true, List.contains_iff_mem, or_assoc]
      refine and_congr_right fun _ => ⟨fun x => ?_, fun x a b => (x.resolve_left fun y => y a).resolve_left fun y => y b⟩
      by_cases a : m.does = .out p
      · by_cases b : n.knows m = true
        · exact .inr (.inr (x a b))
        · exact .inr (.inl b)
      · exact .inl a
  | out p =>
    have has : R.has = (· ∈ r.has) := funext fun p => propext (h.has p)
    refine ⟨h.nodup.sublist List.filter_sublist, fun q => ?_, fun m => ?_, fun q m => ?_, fun m => ?_, fun m => ?_, fun q => ?_⟩
    · simp only [List.mem_filter, h.has, bne_iff_ne, ne_eq]; exact And.comm
    · simp only [Bool.and_eq_true, bne_iff_ne, h.may]; exact .rfl
    · simp only [Bool.and_eq_true, Bool.or_eq_true, bne_iff_ne, beq_iff_eq, h.clear, ne_eq, and_assoc]
      exact and_congr_right fun _ => ⟨fun x => (Decidable.em (q = p)).elim (fun e => (x e).imp .inr id) fun e => .inl (.inl e), fun x e => x.imp (fun x => x.resolve_left fun y => y e) id⟩
    · simp only [Bool.and_eq_true, Bool.or_eq_true, bne_iff_ne, h.kept, ne_eq, ← Decidable.imp_iff_not_or, Bool.not_eq_true', ← Bool.not_eq_true, gone_iff (ch := ch) h has fun u => (h.said u).symm]; exact .rfl
    · simp only [List.mem_filter, h.said, h.has, Bool.and_eq_true, Bool.or_eq_true, bne_iff_ne, ne_eq, Bool.not_eq_true', ← Bool.not_eq_true, List.contains_iff_mem]
      exact and_congr_right fun _ => and_congr_right fun _ => (imp_congr_left (favours_iff m.does p).symm).trans Decidable.imp_iff_not_or
    · show q ≠ p ∧ R.owner q ↔ _; rw [ow, h.owner, bne_iff_ne]
  | these l =>
    have gi := fun m => gone_iff (ch := ch) h (who := asked) rfl (l := g.filter fun u => asked.contains u.by_) (P := fun u => u ∈ g ∧ (w ch).by_ u ∈ asked) (fun u => by rw [List.mem_filter, List.contains_iff_mem]; exact .rfl) n m
    refine ⟨each_nodup l, fun q => ?_, fun m => ?_, fun q m => ?_, fun m => ?_, fun m => ?_, fun q => ?_⟩
    · exact (each_mem l q).symm
    · simp only [Bool.and_eq_true, Bool.or_eq_true, List.contains_iff_mem, h.may]; exact .rfl
    · simp only [Bool.and_eq_true, Bool.or_eq_true, List.contains_iff_mem, h.clear]; exact .rfl
    · simp only [Bool.and_eq_true, Bool.or_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, List.contains_iff_mem, h.kept, h.has, or_assoc, gi]; exact .rfl
    · simp only [List.mem_filter, h.said, Bool.and_eq_true, List.contains_iff_mem]
      refine and_congr_right fun _ => and_congr_right fun _ => ?_
      show (∀ q, (m.does.favours q → q ∈ l) ∧ (m.does = .out q → n.knows m = true → q ∉ l)) ↔ _
      cases m.does with
      | in_ q => simp only [favours_in, forall_eq', reduceCtorEq, false_implies, and_true, List.contains_iff_mem]
      | hand q => simp only [favours_hand, forall_eq', reduceCtorEq, false_implies, and_true, List.contains_iff_mem]
      | out q => simp only [favours_out, false_implies, true_and, Does.out.injEq, forall_eq', Bool.or_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, List.contains_iff_mem]; exact Decidable.imp_iff_not_or
      | _ => simp [Does.favours]
    · show q ∈ l ∧ R.owner q ↔ _; rw [ow, h.owner, List.contains_iff_mem]
  | hand p =>
    refine ⟨h.nodup, h.has, h.may, h.clear, h.kept, fun m => ?_, fun q => ?_⟩
    · simp only [List.mem_filter, h.said]
      refine and_congr_right fun _ => ?_
      show (m.does ≠ .out p ∧ ∀ q, m.does ≠ .hand q) ↔ _
      cases m.does <;> simp
    · simp only [Option.some.injEq]; exact eq_comm
  | nothing => exact h
omit h in
theorem back_iff (d e : Does) : back d e = true ↔ d.back e := by cases d <;> cases e <;> simp [back, Does.back]
theorem stands_iff (n : Said) : stands r n = true ↔ Stands (w ch) R n := by
  unfold stands Stands; rw [Bool.and_eq_true, h.may]; refine and_congr_right fun _ => ?_
  show _ ↔ (match n.does with | .in_ _ => _ | .out _ => _ | .hand _ => _ | _ => _ : Prop)
  cases n.does with
  | in_ p => exact (h.clear p n).symm
  | out p => simp only [Bool.and_eq_true, bne_iff_ne, ne_eq, h.owner]; exact .rfl
  | these l => simp
  | hand p => simp only [Bool.and_eq_true, bne_iff_ne, ne_eq, beq_iff_eq, h.owner, h.clear, and_assoc]; exact .rfl
  | nothing => simp
theorem says_rep (n : Said) : Rep (r.says ch n) (R.says (w ch) n) := by
  unfold Roll.says Equal.Roll.says
  by_cases c : r.may n = true
  · have m := (h.may n).mpr c
    rw [ite_eq_left c]; refine ⟨h.nodup, h.has, h.may, h.clear, fun u => ?_, fun u => ?_, h.owner⟩
    · show _ ∧ ¬ (_ ∧ n.does = .out u.by_ ∧ ¬ R.has u.by_ ∧ R.clear u.by_ n ∧ Gone (w ch) R.has (fun z => (z = n ∨ R.said z) ∧ R.clear u.by_ z) R n u) ↔ _
      rw [← gone_iff (ch := ch) (l := (n :: r.said).filter (r.clear u.by_)) h (funext fun p => propext (h.has p)) fun z => by rw [List.mem_filter, List.mem_cons, h.said, h.clear]]
      simp only [drops, h.kept, h.has, h.clear, m, true_and, Bool.and_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, beq_iff_eq, List.contains_iff_mem, and_assoc]
    simp only [m, true_and, List.mem_append, List.mem_filter, h.said]
    refine or_congr ?_ (and_congr_right fun _ => ?_)
    · rw [← stands_iff (ch := ch) h]
      by_cases x : stands r n = true <;> simp [x]
    · rw [Bool.not_eq_true', ← Bool.not_eq_true, Bool.and_eq_true, Bool.and_eq_true, beq_iff_eq, back_iff, and_assoc]; exact .rfl
  · have m := fun x => c ((h.may n).mp x)
    rw [ite_eq_right c]; exact ⟨h.nodup, h.has, h.may, h.clear, fun u => ⟨fun x => (h.kept u).mp x.1, fun x => ⟨(h.kept u).mpr x, fun d => m d.1⟩⟩, fun u => ⟨fun x => x.elim (fun x => absurd x.2.1 m) fun x => (h.said u).mp x.1, fun x => .inr ⟨(h.said u).mpr x, fun k => m k.1⟩⟩, h.owner⟩
theorem then_rep {g : List Said} {asked : List Who} (nd : asked.Nodup) (n : Said) : Rep (r.then_ ch g asked n) (R.then_ (w ch) (· ∈ g) (· ∈ asked) n) := by
  unfold Roll.then_ Equal.Roll.then_
  by_cases c : works ch g asked r n = true
  · rw [ite_eq_left c, ite_eq_left ((works_iff h nd n).mp c)]; exact with_rep (says_rep h n) g asked n
  · rw [ite_eq_right c, ite_eq_right fun x => c ((works_iff h nd n).mpr x)]; exact says_rep h n
end
theorem read_rep {g : List Said} {asked : List Who} (nd : asked.Nodup) (o : List Said) : ∀ {r R}, Rep r R →
    Rep (o.foldl (Roll.then_ ch g asked) r) (o.foldl (Equal.Roll.then_ (w ch) (· ∈ g) (· ∈ asked)) R) := by
  induction o with | nil => exact fun h => h | cons a o ih => intro r R h; rw [List.foldl_cons, List.foldl_cons]; exact ih (then_rep h nd a)

theorem orders_iff : ∀ (k : Nat) (g : List Said), g.length = k → g.Nodup → ∀ o, o ∈ orders k g ↔ Reads (w ch) (· ∈ g) o
  | 0, g, e, _, o => by
    have : g = [] := List.length_eq_zero_iff.mp e
    subst this
    simp only [orders, List.isEmpty_nil, ite_true, List.mem_singleton]
    exact ⟨fun e => by rw [e]; exact ⟨List.nodup_nil, by simp, .nil⟩, fun h => List.eq_nil_iff_forall_not_mem.mpr fun n m => by simpa using (h.all n).mp m⟩
  | k + 1, g, e, nd, o => by
    have ne : g.isEmpty = false := by cases g with | nil => cases e | cons => rfl
    have step : ∀ n ∈ g, ∀ o', o' ∈ orders k (g.erase n) ↔ Reads (w ch) (· ∈ g.erase n) o' := fun n m o' => orders_iff k _ (by rw [List.length_erase_of_mem m, e]; rfl) (nd.erase n) o'
    simp only [orders, ne, Bool.false_eq_true, ite_false, List.mem_flatMap]
    constructor
    · rintro ⟨n, mn, h⟩
      split at h
      · cases h
      · rename_i c
        obtain ⟨o', mo, rfl⟩ := List.mem_map.mp h
        have r := (step n mn o').mp mo
        refine ⟨List.nodup_cons.mpr ⟨fun m => ((nd.mem_erase_iff).mp ((r.all n).mp m)).1 rfl, r.once⟩, fun m => ?_, List.pairwise_cons.mpr ⟨fun m mo a => c ?_, r.fits⟩⟩
        · rw [List.mem_cons, r.all, nd.mem_erase_iff]
          exact ⟨fun h => h.elim (fun e => e ▸ mn) And.right, fun h => (Classical.em (m = n)).imp id fun ne => ⟨ne, h⟩⟩
        · exact List.any_eq_true.mpr ⟨m, List.mem_of_mem_erase ((r.all m).mp mo), (after_iff n m).mpr a⟩
    · intro r
      cases o with
      | nil => have : ∀ n, n ∉ g := fun n m => by simpa using (r.all n).mpr m
               cases g with | nil => cases e | cons a g => exact absurd (.head _) (this a)
      | cons n o =>
        have mn := (r.all n).mp (.head _)
        have nd' := List.nodup_cons.mp r.once
        have pw := List.pairwise_cons.mp r.fits
        refine ⟨n, mn, ?_⟩
        rw [ite_eq_right fun c => ?_]
        · refine List.mem_map.mpr ⟨o, (step n mn o).mpr ⟨nd'.2, fun m => ?_, pw.2⟩, rfl⟩
          rw [nd.mem_erase_iff, ← r.all m, List.mem_cons]
          exact ⟨fun h => ⟨fun e => nd'.1 (e ▸ h), .inr h⟩, fun ⟨ne, h⟩ => h.resolve_left ne⟩
        · obtain ⟨m, mm, a⟩ := List.any_eq_true.mp c
          have a := (after_iff (ch := ch) n m).mp a
          rcases List.mem_cons.mp ((r.all m).mpr mm) with rfl | mo
          · exact a.2 a.1
          · exact pw.1 m mo a
theorem ends_iff {r : Roll} {R : Equal.Roll Said} (h : Rep r R) {g : List Said} (nd : g.Nodup) :
    (∀ E, Ends (w ch) R (· ∈ g) E → ∃ e ∈ ends ch r g, Rep e E) ∧ ∀ e ∈ ends ch r g, ∃ E, Ends (w ch) R (· ∈ g) E ∧ Rep e E := by
  have has : R.has = (· ∈ r.has) := funext fun p => propext (h.has p)
  constructor
  · rintro E ⟨o, ho, rfl⟩
    exact ⟨_, List.mem_map.mpr ⟨o, (orders_iff _ g rfl nd o).mpr ho, rfl⟩, by rw [has]; exact read_rep h.nodup o h⟩
  · intro e m; obtain ⟨o, mo, rfl⟩ := List.mem_map.mp m
    exact ⟨_, ⟨o, (orders_iff _ g rfl nd o).mp mo, rfl⟩, by rw [has]; exact read_rep h.nodup o h⟩

/-! ## Going on until nothing changes -/

/-- `f` picks from `rs`, and never drops what it had picked. After as many rounds as there are things nothing changes any more. -/
theorem repeat_stops {rs : List Said} {f : List Said → List Said} (P : List Said → Said → Bool) (pick : ∀ l, f l = rs.filter (P l)) (keep : ∀ l, (∀ n ∈ l, n ∈ rs) → ∀ n ∈ l, P l n = true) :
    ∀ (Q : Said → Bool), let l := Nat.repeat f rs.length (rs.filter Q); f l = l ∧ ∃ Q, l = rs.filter Q := by
  have sub : ∀ (Q R : Said → Bool), (∀ n ∈ rs, Q n = true → R n = true) → (rs.filter Q).length = (rs.filter R).length → rs.filter Q = rs.filter R := by
    intro Q R
    generalize rs = l
    have le : ∀ l : List Said, (∀ n ∈ l, Q n = true → R n = true) → (l.filter Q).length ≤ (l.filter R).length := by
      intro l; induction l with
      | nil => exact fun _ => Nat.le_refl _
      | cons a l ih =>
        intro h; have := ih fun n m => h n (.tail _ m); simp only [List.filter_cons]
        by_cases q : Q a = true
        · simp [q, h a (.head _) q, this]
        · by_cases r : R a = true <;> simp [q, r] <;> omega
    induction l with
    | nil => exact fun _ _ => rfl
    | cons a l ih =>
      intro h e; have h' := fun n m => h n (.tail _ m); have := le l h'; simp only [List.filter_cons] at e ⊢
      by_cases q : Q a = true
      · simp only [q, h a (.head _) q, ite_true, List.length_cons] at e ⊢; rw [ih h' (by omega)]
      · by_cases r : R a = true
        · simp [q, r] at e; omega
        · simp only [q, r, Bool.false_eq_true, ite_false] at e ⊢; exact ih h' e
  have up : ∀ Q : Said → Bool, ∀ n ∈ rs, Q n = true → P (rs.filter Q) n = true := fun Q n m q => keep _ (fun n m => (List.mem_filter.mp m).1) n (List.mem_filter.mpr ⟨m, q⟩)
  have go : ∀ (k : Nat) (Q : Said → Bool), (∃ R, Nat.repeat f k (rs.filter Q) = rs.filter R) ∧
      (f (Nat.repeat f k (rs.filter Q)) = Nat.repeat f k (rs.filter Q) ∨ k ≤ (Nat.repeat f k (rs.filter Q)).length) := by
    intro k; induction k with
    | zero => exact fun Q => ⟨⟨Q, rfl⟩, .inr (Nat.zero_le _)⟩
    | succ k ih =>
      intro Q
      obtain ⟨⟨R, e⟩, h⟩ := ih Q
      have eq : Nat.repeat f (k + 1) (rs.filter Q) = f (Nat.repeat f k (rs.filter Q)) := rfl
      refine ⟨⟨_, eq.trans (pick _)⟩, ?_⟩
      rw [eq]
      rcases h with h | h
      · rw [h]; exact .inl h
      · by_cases len : (f (Nat.repeat f k (rs.filter Q))).length = (Nat.repeat f k (rs.filter Q)).length
        · left; rw [e, pick] at len; have s : f (rs.filter R) = rs.filter R := (pick _).trans (sub R _ (up R) len.symm).symm; rw [e, s, s]
        · right
          have : (rs.filter R).length ≤ (rs.filter (P (rs.filter R))).length := by
            have : (rs.filter R).Sublist (rs.filter (P (rs.filter R))) := by
              have := List.filter_sublist (l := rs.filter (P (rs.filter R))) (p := R)
              rwa [List.filter_filter, List.filter_congr (q := R) fun n m => by by_cases r : R n = true <;> simp [r, up R n m]] at this
            exact this.length_le
          rw [e, pick] at len ⊢; rw [e] at h; omega
  intro Q l
  obtain ⟨⟨R, e⟩, h⟩ := go rs.length Q
  refine ⟨?_, R, e⟩
  rcases h with h | h
  · exact h
  · have full : rs.filter R = rs := List.Sublist.eq_of_length_le List.filter_sublist (e ▸ h)
    show f (Nat.repeat f rs.length (rs.filter Q)) = Nat.repeat f rs.length (rs.filter Q)
    rw [e, full, pick]; exact List.filter_eq_self.mpr (keep rs fun _ h => h)
/-- And whatever holds of the first, and goes on holding, holds of the last. -/
theorem repeat_keeps {f : List Said → List Said} {I : List Said → Prop} (one : ∀ l, I l → I (f l)) : ∀ (k : Nat) (l : List Said), I l → I (Nat.repeat f k l)
  | 0, _, h => h
  | k + 1, l, h => one _ (repeat_keeps one k l h)

section
variable {a : List Said}
theorem rest_iff (done : List Said) (n : Said) : n ∈ rest a done ↔ n ∈ a ∧ n.does ≠ .nothing ∧ n ∉ done := by simp [rest, List.mem_filter]
theorem live_iff {t : Point Said} {done : List Said} {r : Roll} (h : Rep r t.roll) (d : ∀ n, t.done n ↔ n ∈ done) (n : Said) : n ∈ live a done r ↔ Live (w ch) (· ∈ a) t n := by
  let rs := rest a done
  have pick : ∀ l, grow rs l = rs.filter fun n => l.contains n || l.any fun g => lets g n.by_ && n.knows g := fun _ => rfl
  have stop := repeat_stops _ pick (fun l sub n m => by simp [m]) r.may
  have base : ∀ n ∈ rs.filter r.may, Live (w ch) (· ∈ a) t n := fun n m => by
    have ⟨m, k⟩ := List.mem_filter.mp m; have ⟨x, y, z⟩ := (rest_iff done n).mp m
    exact .on n x (fun d' => z ((d n).mp d')) y ((h.may n).mpr k)
  constructor
  · refine repeat_keeps (f := grow rs) (I := fun l => ∀ n ∈ l, Live (w ch) (· ∈ a) t n) (fun l il n m => ?_) _ _ base n
    rw [pick] at m
    have ⟨m, k⟩ := List.mem_filter.mp m
    rcases Bool.or_eq_true _ _ ▸ k with k | k
    · exact il n (by simpa using k)
    · obtain ⟨g, mg, k⟩ := List.any_eq_true.mp k
      have ⟨k1, k2⟩ := Bool.and_eq_true _ _ ▸ k
      have ⟨x, y, z⟩ := (rest_iff done n).mp m
      exact .through n g x (fun d' => z ((d n).mp d')) y (il g mg) ((lets_iff g _).mp k1) k2
  · intro l
    have first : ∀ n ∈ rs.filter r.may, n ∈ live a done r := by
      have : ∀ k, ∀ n ∈ rs.filter r.may, n ∈ Nat.repeat (grow rs) k (rs.filter r.may) := by
        intro k; induction k with
        | zero => exact fun _ h => h
        | succ k ih => intro n m; show n ∈ grow rs _; rw [pick]; exact List.mem_filter.mpr ⟨(List.mem_filter.mp m).1, by simp [ih n m]⟩
      exact this _
    induction l with
    | on n here new change may => exact first n (List.mem_filter.mpr ⟨(rest_iff done n).mpr ⟨here, change, fun m => new ((d n).mpr m)⟩, (h.may n).mp may⟩)
    | through n g here new change _ lt hd ih =>
      show n ∈ Nat.repeat (grow rs) rs.length (rs.filter r.may)
      rw [← stop.1, pick]
      exact List.mem_filter.mpr ⟨(rest_iff done n).mpr ⟨here, change, fun m => new ((d n).mpr m)⟩, by
        rw [Bool.or_eq_true]; exact .inr (List.any_eq_true.mpr ⟨g, ih, by rw [Bool.and_eq_true]; exact ⟨(lets_iff g _).mpr lt, hd⟩⟩)⟩
theorem went_iff (p : Who) (c y : Said) : went a p c y = true ↔ Went (w ch) (· ∈ a) p c y := by
  unfold went Went; rw [List.any_eq_true]
  exact exists_congr fun m => and_congr_right fun _ => by simp only [Bool.and_eq_true, beq_iff_eq, Bool.not_eq_true', ← Bool.not_eq_true, and_assoc]; exact .rfl
theorem reach_iff (l : List Said) (n m : Said) : reach l n m = true ↔ Past (w ch) (· ∈ l) n m := by
  let step := fun (s : List Said) => l.filter fun g => s.contains g || s.any fun u => u.knows g
  have pick : ∀ s, step s = l.filter fun g => s.contains g || s.any fun u => u.knows g := fun _ => rfl
  have stop := repeat_stops _ pick (fun s _ n h => by simp [h]) (fun g => n.knows g)
  let all := Nat.repeat step l.length (l.filter fun g => n.knows g)
  have e : reach l n m = (n.knows m || all.any fun g => g.knows m) := rfl
  rw [e, Bool.or_eq_true, List.any_eq_true]
  have inl : ∀ g ∈ all, g ∈ l := fun g mg => by obtain ⟨Q, q⟩ := stop.2; have : g ∈ l.filter Q := q ▸ mg; exact (List.mem_filter.mp this).1
  have first : ∀ g ∈ l, n.knows g = true → g ∈ all := by
    have : ∀ k, ∀ g ∈ l, n.knows g = true → g ∈ Nat.repeat step k (l.filter fun g => n.knows g) := by
      intro k; induction k with
      | zero => exact fun g mg kg => List.mem_filter.mpr ⟨mg, kg⟩
      | succ k ih => intro g mg kg; show g ∈ step _; rw [pick]; exact List.mem_filter.mpr ⟨mg, by simp [ih g mg kg]⟩
    exact this _
  have more : ∀ u ∈ all, ∀ g ∈ l, u.knows g = true → g ∈ all := fun u mu g mg kg => by
    show g ∈ Nat.repeat _ _ _; rw [← stop.1, pick]
    exact List.mem_filter.mpr ⟨mg, by rw [Bool.or_eq_true]; exact .inr (List.any_eq_true.mpr ⟨u, mu, kg⟩)⟩
  constructor
  · rintro (k | ⟨g, mg, k⟩)
    · exact .own _ _ k
    · have come : ∀ g ∈ all, ∀ m, Past (w ch) (· ∈ l) g m → Past (w ch) (· ∈ l) n m := by
        refine repeat_keeps (f := step) (I := fun s => ∀ g ∈ s, ∀ m, Past (w ch) (· ∈ l) g m → Past (w ch) (· ∈ l) n m) (fun s is g mg m p => ?_) _ _ fun g mg m p => ?_
        · rw [pick] at mg; have ⟨lg, h⟩ := List.mem_filter.mp mg
          rcases Bool.or_eq_true _ _ ▸ h with h | h
          · exact is g (by simpa using h) m p
          · obtain ⟨u, mu, k⟩ := List.any_eq_true.mp h; exact is u mu m (.by_ _ _ _ k lg p)
        · have ⟨lg, k⟩ := List.mem_filter.mp mg; exact .by_ _ _ _ k lg p
      exact come g mg m (.own _ _ k)
  · intro p
    have inner : ∀ {u m}, Past (w ch) (· ∈ l) u m → u ∈ all → ∃ g ∈ all, g.knows m = true := fun p => by
      induction p with
      | own u m k => exact fun mu => ⟨u, mu, k⟩
      | by_ u g m k lg _ ih => exact fun mu => ih (more u mu g lg k)
    cases p with
    | own _ _ k => exact .inl k
    | by_ _ g _ k lg q => exact .inr (inner q (first g lg k))
theorem before_iff {r : Roll} {R : Equal.Roll Said} (h : Rep r R) (l : List Said) (c y : Said) : before a l r c y = true ↔ Before (w ch) (· ∈ a) (· ∈ l) R c y := by
  have has : R.has = (· ∈ r.has) := funext fun p => propext (h.has p)
  have v := voices_iff h (l := r.has) (s := fun p => went a p c y || went a p y c) (S' := fun p => Went (w ch) (· ∈ a) p c y ∨ Went (w ch) (· ∈ a) p y c) fun p => by rw [Bool.or_eq_true, went_iff (ch := ch), went_iff (ch := ch)]
  have e : ∀ c' y', (most (voices r r.has fun p => went a p c y || went a p y c) fun p => went a p c' y') = true ↔
      Most (Voices R (· ∈ r.has) fun p => Went (w ch) (· ∈ a) p c y ∨ Went (w ch) (· ∈ a) p y c) (Went (w ch) (· ∈ a) · c' y') := fun c' y' =>
    (most_iff (h.nodup.sublist List.filter_sublist) _).trans (most_congr v fun p _ => went_iff p c' y')
  have s : ∀ c y, sure r.owner (went a · c y) (went a · y c) = true ↔ Sure R.owner (Went (w ch) (· ∈ a) · c y) (Went (w ch) (· ∈ a) · y c) := fun c y => by
    unfold sure Sure
    cases o : r.owner with
    | none => simp only [Bool.false_eq_true, false_iff]; rintro ⟨⟨p, x⟩, _⟩; rw [h.owner, o] at x; cases x
    | some p =>
      simp only [Bool.and_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, went_iff (ch := ch)]
      exact ⟨fun x => ⟨⟨p, (h.owner p).mpr o⟩, fun q y => by rw [h.owner, o] at y; cases y; exact x⟩, fun x => x.2 p ((h.owner p).mpr o)⟩
  unfold before Before says Says
  simp only [Bool.or_eq_true, Bool.and_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, e, s, after_iff (ch := ch), reach_iff (ch := ch), has, and_assoc, or_assoc]

theorem same_iff (l m : List Who) : same l m = true ↔ ∀ p, p ∈ l ↔ p ∈ m := by
  unfold same; simp only [Bool.and_eq_true, List.all_eq_true, List.contains_iff_mem]
  exact ⟨fun h p => ⟨h.1 p, h.2 p⟩, fun h => ⟨fun p => (h p).mp, fun p => (h p).mpr⟩⟩
theorem settled_iff {r : Roll} {R : Equal.Roll Said} (h : Rep r R) {g : List Said} (nd : g.Nodup) :
    settled (ends ch r g) = true ↔ (∃ E, Ends (w ch) R (· ∈ g) E) ∧ ∀ E E', Ends (w ch) R (· ∈ g) E → Ends (w ch) R (· ∈ g) E' → ∀ p, (E.has p ↔ E'.has p) ∧ (E.owner p ↔ E'.owner p) := by
  have ⟨to, fro⟩ := ends_iff (ch := ch) h nd
  cases e : ends ch r g with
  | nil => rw [e] at to; simp only [settled, Bool.false_eq_true, false_iff]; rintro ⟨⟨E, x⟩, _⟩; obtain ⟨_, m, _⟩ := to E x; cases m
  | cons a l =>
    rw [e] at to fro
    simp only [settled, List.all_eq_true, Bool.and_eq_true, same_iff, beq_iff_eq]
    constructor
    · intro s
      obtain ⟨A, xa, ra⟩ := fro a (.head _)
      have all : ∀ d ∈ a :: l, (∀ p, p ∈ a.has ↔ p ∈ d.has) ∧ a.owner = d.owner := fun d m => (List.mem_cons.mp m).elim (fun e => by rw [e]; exact ⟨fun _ => .rfl, rfl⟩) (s d)
      refine ⟨⟨A, xa⟩, fun E E' x x' p => ?_⟩
      obtain ⟨d, md, rd⟩ := to E x; obtain ⟨d', md', rd'⟩ := to E' x'
      rw [rd.has, rd'.has, ← (all d md).1, ← (all d' md').1, rd.owner, rd'.owner, ← (all d md).2, ← (all d' md').2]; exact ⟨.rfl, .rfl⟩
    · rintro ⟨_, s⟩ d md
      obtain ⟨A, xa, ra⟩ := fro a (.head _); obtain ⟨D, xd, rd⟩ := fro d (.tail _ md)
      refine ⟨fun p => by rw [← ra.has, ← rd.has]; exact (s A D xa xd p).1, ?_⟩
      have o : ∀ p, a.owner = some p ↔ d.owner = some p := fun p => by rw [← ra.owner, ← rd.owner]; exact (s A D xa xd p).2
      cases ea : a.owner with
      | some p => exact ((o p).mp ea).symm
      | none => cases ed : d.owner with | none => rfl | some p => rw [(o p).mpr ed] at ea; cases ea
theorem fix_rep {r : Roll} {R : Equal.Roll Said} (h : Rep r R) {g : List Said} (nd : g.Nodup) (s : settled (ends ch r g) = true) : Rep (r.fix (ends ch r g)) (R.fix (w ch) (· ∈ g)) := by
  have ⟨to, fro⟩ := ends_iff (ch := ch) h nd
  have ⟨_, one⟩ := (settled_iff (ch := ch) h nd).mp s
  cases e : ends ch r g with
  | nil => rw [e] at s; cases s
  | cons a l =>
    rw [e] at to fro
    obtain ⟨A, xa, ra⟩ := fro a (.head _)
    refine ⟨ra.nodup, fun p => ?_, fun m => ?_, fun p m => ?_, fun m => ?_, fun m => ?_, fun p => ?_⟩
    · show (∃ E, _) ↔ p ∈ a.has; rw [← ra.has]; exact ⟨fun ⟨E, x, hp⟩ => (one E A x xa p).1.mp hp, fun hp => ⟨A, xa, hp⟩⟩
    · show (∀ E, _) ∨ _ ↔ ((a :: l).all (·.may m) || r.may m && (a :: l).any (·.may m)) = true
      rw [Bool.or_eq_true, Bool.and_eq_true, List.all_eq_true, List.any_eq_true, h.may]
      refine or_congr ⟨fun f d md => ?_, fun f E x => ?_⟩ (and_congr_right fun _ => ⟨fun ⟨E, x, k⟩ => ?_, fun ⟨d, md, k⟩ => ?_⟩)
      · obtain ⟨D, x, rd⟩ := fro d md; exact (rd.may m).mp (f D x)
      · obtain ⟨d, md, rd⟩ := to E x; exact (rd.may m).mpr (f d md)
      · obtain ⟨d, md, rd⟩ := to E x; exact ⟨d, md, (rd.may m).mp k⟩
      · obtain ⟨D, x, rd⟩ := fro d md; exact ⟨D, x, (rd.may m).mpr k⟩
    · show (∀ E, _) ↔ ((a :: l).all (·.clear p m)) = true
      rw [List.all_eq_true]
      refine ⟨fun f d md => ?_, fun f E x => ?_⟩
      · obtain ⟨D, x, rd⟩ := fro d md; exact (rd.clear p m).mp (f D x)
      · obtain ⟨d, md, rd⟩ := to E x; exact (rd.clear p m).mpr (f d md)
    · show (∀ E, _) ∨ _ ↔ ((a :: l).all (·.kept m) || r.kept m && (a :: l).any (·.kept m)) = true
      rw [Bool.or_eq_true, Bool.and_eq_true, List.all_eq_true, List.any_eq_true, h.kept]
      refine or_congr ⟨fun f d md => ?_, fun f E x => ?_⟩ (and_congr_right fun _ => ⟨fun ⟨E, x, k⟩ => ?_, fun ⟨d, md, k⟩ => ?_⟩)
      · obtain ⟨D, x, rd⟩ := fro d md; exact (rd.kept m).mp (f D x)
      · obtain ⟨d, md, rd⟩ := to E x; exact (rd.kept m).mpr (f d md)
      · obtain ⟨d, md, rd⟩ := to E x; exact ⟨d, md, (rd.kept m).mp k⟩
      · obtain ⟨D, x, rd⟩ := fro d md; exact ⟨D, x, (rd.kept m).mpr k⟩
    · show (∀ E, _) ↔ m ∈ a.said.filter fun m => (a :: l).all (·.said.contains m)
      rw [List.mem_filter, List.all_eq_true]; simp only [List.contains_iff_mem]
      refine ⟨fun f => ⟨(ra.said m).mp (f A xa), fun d md => ?_⟩, fun f E x => ?_⟩
      · obtain ⟨D, x, rd⟩ := fro d md; exact (rd.said m).mp (f D x)
      · obtain ⟨d, md, rd⟩ := to E x; exact (rd.said m).mpr (f.2 d md)
    · show (∃ E, _) ↔ a.owner = some p
      rw [← ra.owner]; exact ⟨fun ⟨E, x, hp⟩ => (one E A x xa p).2.mp hp, fun hp => ⟨A, xa, hp⟩⟩

theorem shortest_iff : ∀ (ks : List (List Said)), (shortest ks = none ↔ ks = []) ∧ ∀ k, shortest ks = some k → k ∈ ks ∧ ∀ k' ∈ ks, k.length ≤ k'.length
  | [] => ⟨by simp [shortest], by simp [shortest]⟩
  | k :: ks => by
    have ⟨i1, i2⟩ := shortest_iff ks
    unfold shortest
    cases e : shortest ks with
    | none => have := i1.mp e; subst this; exact ⟨by simp, fun k' h => by cases h; exact ⟨.head _, fun k' m => by simp at m; rw [m]; exact Nat.le_refl _⟩⟩
    | some b =>
      have ⟨mb, lb⟩ := i2 b e
      refine ⟨by simp, fun k' h => ?_⟩
      dsimp only at h; split at h <;> cases h
      · rename_i le; exact ⟨.head _, fun k' m => (List.mem_cons.mp m).elim (fun e => by rw [e]; exact Nat.le_refl _) fun m => Nat.le_trans le (lb k' m)⟩
      · rename_i nle; exact ⟨.tail _ mb, fun k' m => (List.mem_cons.mp m).elim (fun e => by rw [e]; omega) (lb k')⟩

/-- `K` comes before the rest. -/
def Dom (a : List Said) (l : List Said) (r : Roll) (K : Said → Prop) : Prop := ∀ c y, K c → y ∈ l → ¬ K y → before a l r c y = true
theorem closed {l : List Said} {r : Roll} {c : Said} (mc : c ∈ l) : let k := Nat.repeat (close a r l) l.length (l.filter (· == c))
    c ∈ k ∧ (∀ n ∈ k, n ∈ l) ∧ Dom a l r (· ∈ k) ∧ (∃ Q, k = l.filter Q) ∧ ∀ K : Said → Prop, Dom a l r K → K c → ∀ n ∈ k, K n := by
  intro k
  have pick : ∀ m, close a r l m = l.filter fun y => m.contains y || m.any fun c => !before a l r c y := fun _ => rfl
  have stop := repeat_stops _ pick (fun m sub n h => by simp [h]) (· == c)
  have base : c ∈ l.filter (· == c) := List.mem_filter.mpr ⟨mc, by simp⟩
  have inc : ∀ j, c ∈ Nat.repeat (close a r l) j (l.filter (· == c)) := by
    intro j; induction j with
    | zero => exact base
    | succ j ih => show c ∈ close a r l _; rw [pick]; exact List.mem_filter.mpr ⟨mc, by simp [ih]⟩
  obtain ⟨Q, eQ⟩ := stop.2
  refine ⟨inc _, fun n m => ?_, fun x y kx ly ny => ?_, ⟨Q, eQ⟩, fun K dom kc => ?_⟩
  · have m : n ∈ l.filter Q := eQ ▸ m; exact (List.mem_filter.mp m).1
  · refine Classical.byContradiction fun nb => ny ?_
    show y ∈ Nat.repeat _ _ _; rw [← stop.1, pick]
    exact List.mem_filter.mpr ⟨ly, by rw [Bool.or_eq_true]; exact .inr (List.any_eq_true.mpr ⟨x, kx, by simpa using nb⟩)⟩
  · refine repeat_keeps (f := close a r l) (I := fun m => ∀ n ∈ m, K n) (fun m im n h => ?_) _ _ fun n h => ?_
    · rw [pick] at h; have ⟨ln, h⟩ := List.mem_filter.mp h
      rcases Bool.or_eq_true _ _ ▸ h with h | h
      · exact im n (by simpa using h)
      · obtain ⟨x, mx, h⟩ := List.any_eq_true.mp h
        exact Classical.byContradiction fun no => by have := dom x n (im x mx) ln no; simp [this] at h
    · have := (List.mem_filter.mp h).2; simp only [beq_iff_eq] at this; exact this ▸ kc
theorem next_iff {t : Point Said} {done : List Said} {r : Roll} (h : Rep r t.roll) (d : ∀ n, t.done n ↔ n ∈ done) (nd : a.Nodup) :
    (next ch a (live a done r) r = none → ∀ K, ¬ Next (w ch) (· ∈ a) t K) ∧ ∀ k, next ch a (live a done r) r = some k → Next (w ch) (· ∈ a) t (· ∈ k) ∧ k.Nodup ∧ settled (ends ch r k) = true := by
  let l := live a done r
  have lv := live_iff (ch := ch) (a := a) h d
  have eL : Live (w ch) (· ∈ a) t = (· ∈ l) := funext fun n => propext (lv n).symm
  have bef : ∀ c y, before a l r c y = true ↔ Before (w ch) (· ∈ a) (Live (w ch) (· ∈ a) t) t.roll c y := fun c y => by rw [eL]; exact before_iff h l c y
  have ndr : (rest a done).Nodup := nd.sublist List.filter_sublist
  have ndl : l.Nodup := by
    have := (repeat_stops (rs := rest a done) (f := grow (rest a done)) _ (fun _ => rfl) (fun l sub n m => by simp [m]) r.may).2
    obtain ⟨Q, e⟩ := this
    show (Nat.repeat (grow (rest a done)) (rest a done).length ((rest a done).filter r.may)).Nodup
    rw [e]; exact ndr.sublist List.filter_sublist
  let kc := fun c => Nat.repeat (close a r l) l.length (l.filter (· == c))
  have kn : ∀ c ∈ l, (kc c).Nodup := fun c m => by obtain ⟨Q, e⟩ := (closed (a := a) (r := r) m).2.2.2.1; rw [show kc c = l.filter Q from e]; exact ndl.sublist List.filter_sublist
  let good := (l.map kc).filter fun k => settled (ends ch r k)
  have ne : next ch a l r = shortest good := rfl
  have isFirst : ∀ k ∈ good, First (w ch) (· ∈ a) t (· ∈ k) ∧ k.Nodup ∧ settled (ends ch r k) = true := by
    intro k m
    have ⟨m, s⟩ := List.mem_filter.mp m
    obtain ⟨c, mc, rfl⟩ := List.mem_map.mp m
    have ⟨c1, c2, c3, _, _⟩ := closed (a := a) (r := r) mc
    have ⟨s1, s2⟩ := (settled_iff (ch := ch) h (kn c mc)).mp s
    exact ⟨⟨⟨c, c1⟩, fun n m => (lv n).mp (c2 n m), fun x y kx ly ny => (bef x y).mp (c3 x y kx ((lv y).mpr ly) ny), s1, s2⟩, kn c mc, s⟩
  -- every group that can be fixed is one of these
  have among : ∀ K, First (w ch) (· ∈ a) t K → ∃ k ∈ good, ∀ n, K n ↔ n ∈ k := by
    intro K f
    have dom : Dom a l r K := fun c y kc' ly ny => (bef c y).mpr (f.before c y kc' ((lv y).mp ly) ny)
    have inl : ∀ n, K n → n ∈ l := fun n k => (lv n).mpr (f.live n k)
    -- the longest of those that begin in `K`
    have longest : ∃ c, K c ∧ ∀ c', K c' → (kc c').length ≤ (kc c).length := by
      obtain ⟨c0, k0⟩ := f.some
      suffices go : ∀ m, ∀ c, K c → l.length - (kc c).length = m → ∃ c, K c ∧ ∀ c', K c' → (kc c').length ≤ (kc c).length from go _ c0 k0 rfl
      intro m; induction m using Nat.strongRecOn with
      | _ m ih =>
        intro c k e
        by_cases top : ∀ c', K c' → (kc c').length ≤ (kc c).length
        · exact ⟨c, k, top⟩
        · simp only [Classical.not_forall, Nat.not_le] at top
          obtain ⟨c', k', lt⟩ := top
          have : (kc c').length ≤ l.length := by
            obtain ⟨Q, e⟩ := (closed (a := a) (r := r) (inl c' k')).2.2.2.1
            rw [show kc c' = l.filter Q from e]; exact List.length_filter_le ..
          exact ih _ (by omega) c' k' rfl
    obtain ⟨c, k, top⟩ := longest
    have ⟨c1, c2, c3, _, c5⟩ := closed (a := a) (r := r) (inl c k)
    have eq : ∀ n, K n ↔ n ∈ kc c := by
      refine fun n => ⟨fun kn' => ?_, c5 K dom k n⟩
      have ⟨n1, n2, n3, ⟨Qn, en⟩, n5⟩ := closed (a := a) (r := r) (inl n kn')
      obtain ⟨Qc, ec⟩ := (closed (a := a) (r := r) (inl c k)).2.2.2.1
      refine Classical.byContradiction fun no => ?_
      -- then all that begins in `c` lies within what begins in `n`, and that is longer
      have sub : ∀ x ∈ kc c, x ∈ kc n := fun x mx => Classical.byContradiction fun nx =>
        before_one ((bef n x).mp (n3 n x n1 (c2 x mx) nx)) ((bef x n).mp (c3 x n mx (inl n kn') no))
      have lt := count_lt (P := (· ∈ kc c)) (Q := (· ∈ kc n)) sub (inl n kn') n1 no
      have cnt : ∀ (Q : Said → Bool) (m : List Said), m = l.filter Q → (l.filter fun x => @decide (x ∈ m) (Classical.propDecidable _)).length = m.length := by
        intro Q m e; subst e; congr 1; refine List.filter_congr fun x mx => ?_
        by_cases q : Q x = true <;> simp [List.mem_filter, mx, q]
      have a1 := cnt Qc (kc c) ec; have a2 := cnt Qn (kc n) en; have a3 := top n kn'
      omega
    have ek : K = (· ∈ kc c) := funext fun n => propext (eq n)
    exact ⟨kc c, List.mem_filter.mpr ⟨List.mem_map.mpr ⟨c, inl c k, rfl⟩, (settled_iff (ch := ch) h (kn c (inl c k))).mpr (ek ▸ ⟨f.can, f.same⟩)⟩, eq⟩
  have ⟨s1, s2⟩ := shortest_iff good
  constructor
  · intro e K k
    obtain ⟨k', m, _⟩ := among K k.toFirst; rw [s1.mp (ne ▸ e)] at m; cases m
  · intro k e
    have ⟨m, le⟩ := s2 k (ne ▸ e)
    have ⟨f, nk, s⟩ := isFirst k m
    refine ⟨⟨f, fun K' f' n mn => ?_⟩, nk, s⟩
    obtain ⟨k', m', e'⟩ := among K' f'
    refine (f.nested f').elim (fun i => i n mn) fun i => ?_
    refine Classical.byContradiction fun no => ?_
    have nd' := (isFirst k' m').2.1
    have := le k' m'
    -- `k'` lies within `k` and lacks `n`
    have nd2 : (n :: k').Nodup := List.nodup_cons.mpr ⟨fun x => no ((e' n).mpr x), nd'⟩
    have sub : (n :: k').length ≤ k.length := length_le nd2 fun x mx => (List.mem_cons.mp mx).elim (fun e => e ▸ mn) fun mx => i x ((e' x).mpr mx)
    simp only [List.length_cons] at sub; omega

theorem go_right (nd : a.Nodup) : ∀ (k : Nat) (done : List Said) (r : Roll) (t : Point Said), Rep r t.roll → (∀ n, t.done n ↔ n ∈ done) → done.Nodup → (∀ n ∈ done, n ∈ a) → a.length ≤ k + done.length →
    ∃ t', Goes (w ch) (· ∈ a) t t' ∧ (∀ K, ¬ Next (w ch) (· ∈ a) t' K) ∧ Rep (go ch a k done r).2 t'.roll ∧ ∀ n, t'.done n ↔ n ∈ (go ch a k done r).1
  | 0, done, r, t, h, d, nd', sub, len => by
    refine ⟨t, .here, no_next fun n l => l.new ((d n).mpr ?_), h, d⟩
    refine Classical.byContradiction fun no => ?_
    have := length_le (List.nodup_cons.mpr ⟨no, nd'⟩) (m := a) fun x m => (List.mem_cons.mp m).elim (fun e => e ▸ l.here) (sub x)
    simp only [List.length_cons] at this; omega
  | k + 1, done, r, t, h, d, nd', sub, len => by
    have ⟨n1, n2⟩ := next_iff (ch := ch) h d nd
    unfold go
    cases e : next ch a (live a done r) r with
    | none => exact ⟨t, .here, n1 e, h, d⟩
    | some k' =>
      have ⟨nx, nk, s⟩ := n2 k' e
      obtain ⟨c, kc⟩ := nx.some
      have pos : 0 < k'.length := List.length_pos_of_mem kc
      obtain ⟨t', g, stop, rep, d'⟩ := go_right nd k (done ++ k') (r.fix (ends ch r k')) (t.with_ (w ch) (· ∈ k')) (fix_rep h nk s)
        (fun n => by rw [List.mem_append, ← d]; exact .rfl) (List.nodup_append.mpr ⟨nd', nk, fun x mx y my e => (nx.live y my).new ((d y).mpr (e ▸ mx))⟩)
        (fun n m => (List.mem_append.mp m).elim (sub n) fun m => (nx.live n m).here) (by rw [List.length_append]; omega)
      exact ⟨t', (Goes.on t _ .here nx).trans g, stop, rep, d'⟩
theorem start_rep {f : List Who} (nf : f.Nodup) : Rep (start ch f) (Equal.start (w ch) (· ∈ f)).roll :=
  ⟨nf, fun _ => .rfl, fun m => (List.contains_iff_mem (as := f) (a := m.by_)).symm, fun _ _ => ⟨fun _ => rfl, fun _ => trivial⟩, fun m => (List.contains_iff_mem (as := f) (a := m.by_)).symm, fun _ => ⟨fun x => x.elim, fun x => by cases x⟩, fun p => by
    show ch.owner = some p ∧ p ∈ f ↔ ch.owner.filter f.contains = some p
    cases ch.owner with
    | none => simp
    | some o =>
      by_cases x : f.contains o = true
      · simp only [Option.filter, x, ite_true, Option.some.injEq]; exact ⟨And.left, fun e => ⟨e, e ▸ (List.contains_iff_mem ..).mp x⟩⟩
      · simp only [Option.filter, x, ite_false, Option.some.injEq, reduceCtorEq, iff_false]; exact fun ⟨a, b⟩ => x ((List.contains_iff_mem ..).mpr (a ▸ b))⟩
/-- The last point that the program comes to is the one of the rule, and the same can come out from there. -/
theorem last_right (nd : a.Nodup) {f : List Who} (nf : f.Nodup) : ∃ t, Goes (w ch) (· ∈ a) (Equal.start (w ch) (· ∈ f)) t ∧ (∀ K, ¬ Next (w ch) (· ∈ a) t K) ∧ let (done, r) := go ch a a.length [] (start ch f)
    Rep r t.roll ∧ (∀ E, Ends (w ch) t.roll (Live (w ch) (· ∈ a) t) E → ∃ e ∈ ends ch r (live a done r), Rep e E) ∧ ∀ e ∈ ends ch r (live a done r), ∃ E, Ends (w ch) t.roll (Live (w ch) (· ∈ a) t) E ∧ Rep e E := by
  obtain ⟨t, g, stop, rep, d⟩ := go_right nd a.length [] (start ch f) (Equal.start (w ch) (· ∈ f)) (start_rep nf) (fun n => by simp [Equal.start, opening]) List.nodup_nil (fun n m => by cases m) (by simp)
  have lv : (Live (w ch) (· ∈ a) t) = (· ∈ live a (go ch a a.length [] (start ch f)).1 (go ch a a.length [] (start ch f)).2) := funext fun n => propext (live_iff rep d n).symm
  have ndl : (live a (go ch a a.length [] (start ch f)).1 (go ch a a.length [] (start ch f)).2).Nodup := by
    obtain ⟨Q, e⟩ := (repeat_stops (rs := rest a (go ch a a.length [] (start ch f)).1) (f := grow (rest a (go ch a a.length [] (start ch f)).1)) _ (fun _ => rfl) (fun l sub n m => by simp [m]) (go ch a a.length [] (start ch f)).2.may).2
    unfold live; dsimp only; rw [e]; exact (nd.sublist List.filter_sublist).sublist List.filter_sublist
  have ⟨to, fro⟩ := ends_iff (ch := ch) rep ndl
  exact ⟨t, g, stop, rep, fun E x => to E (lv ▸ x), fun e m => let ⟨E, x, re⟩ := fro e m; ⟨E, lv ▸ x, re⟩⟩
/-- **What the program works out is what the rule says.** -/
theorem lists_right (nd : a.Nodup) {f : List Who} (nf : f.Nodup) (X : Who → Prop) : Lists (w ch) (· ∈ a) (· ∈ f) X ↔ ∃ l ∈ lists a f ch, ∀ p, p ∈ l ↔ X p := by
  obtain ⟨t, g, stop, _, to, fro⟩ := last_right (ch := ch) nd nf
  rw [lists_from g X]
  constructor
  · rintro ⟨E, c, hx⟩
    obtain ⟨e, m, re⟩ := to E ((comes_stop stop E).mp c)
    exact ⟨e.has, List.mem_map.mpr ⟨e, m, rfl⟩, fun p => (re.has p).symm.trans (hx p)⟩
  · rintro ⟨l, ml, hx⟩
    obtain ⟨e, me, rfl⟩ := List.mem_map.mp ml
    obtain ⟨E, x, re⟩ := fro e me
    exact ⟨E, (comes_stop stop E).mpr x, fun p => (re.has p).trans (hx p)⟩
/-- And so is whether an act counts. -/
theorem stays_right (nd : a.Nodup) {f : List Who} (nf : f.Nodup) (m : Said) : stays a f m ch = 1 ↔ Stays (w ch) (· ∈ a) (· ∈ f) m := by
  obtain ⟨t, g, stop, rep, to, fro⟩ := last_right (ch := ch) nd nf
  have any : (ends ch (go ch a a.length [] (start ch f)).2 (live a (go ch a a.length [] (start ch f)).1 (go ch a a.length [] (start ch f)).2)).any (·.kept m) = true ↔ ∃ e, Ends (w ch) t.roll (Live (w ch) (· ∈ a) t) e ∧ e.kept m := by
    rw [List.any_eq_true]
    exact ⟨fun ⟨e, h, k⟩ => let ⟨E, x, re⟩ := fro e h; ⟨E, x, (re.kept m).mpr k⟩, fun ⟨E, x, k⟩ => let ⟨e, h, re⟩ := to E x; ⟨e, h, (re.kept m).mp k⟩⟩
  have all : (ends ch (go ch a a.length [] (start ch f)).2 (live a (go ch a a.length [] (start ch f)).1 (go ch a a.length [] (start ch f)).2)).all (·.kept m) = true ↔ ∀ e, Ends (w ch) t.roll (Live (w ch) (· ∈ a) t) e → e.kept m := by
    rw [List.all_eq_true]
    exact ⟨fun h E x => let ⟨e, h', re⟩ := to E x; (re.kept m).mpr (h e h'), fun h e h' => let ⟨E, x, re⟩ := fro e h'; (re.kept m).mp (h E x)⟩
  have one : stays a f m ch = 1 ↔ ((ends ch (go ch a a.length [] (start ch f)).2 (live a (go ch a a.length [] (start ch f)).1 (go ch a a.length [] (start ch f)).2)).any (·.kept m) &&
      ((ends ch (go ch a a.length [] (start ch f)).2 (live a (go ch a a.length [] (start ch f)).1 (go ch a a.length [] (start ch f)).2)).all (·.kept m) || (go ch a a.length [] (start ch f)).2.kept m)) = true := by
    unfold stays; dsimp only; split
    · simp [*]
    · rename_i no; split <;> simp [no]
  rw [one, Bool.and_eq_true, Bool.or_eq_true, any, all, ← rep.kept m]
  exact ⟨fun x => ⟨t, g, stop, x⟩, fun ⟨u, h, stop', x⟩ => by
    have : u = t := by rcases h.either g with i | i; exact (i.stops stop').symm; exact i.stops stop
    exact this ▸ x⟩
end
end Ecrdt.Equal.Runs
