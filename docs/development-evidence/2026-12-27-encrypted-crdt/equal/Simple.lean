import Facts
/-! **What the rule says where one is enough and there is no owner.** Nothing of the two choices is left in it: this is the plain rule as it stood before they were added, line by line. So everything that is proved for every choice is proved for
    that one too, and what is said only of that one asks for `Signed.Simple`. -/
namespace Ecrdt.Equal
variable {S : Type} {w : Signed S} {A G : S → Prop} {asked : Who → Prop} {r : Roll S}

/-- A change has its effect if its maker manages, and nothing else is asked but what an ending has to be about. -/
theorem simple_works (simple : w.Simple) (nobody : ∀ p, ¬ r.owner p) (n : S) : Works w G asked r n ↔ match w.does n with
    | .in_ p => r.may n ∧ r.clear p n
    | .out p => r.may n ∧ (r.has p ∨ asked p) ∧ ∃ q, q ≠ p ∧ r.has q
    | .these l => l ≠ [] ∧ Most asked fun p => ∃ u, G u ∧ w.by_ u = p ∧ w.does u = .these l ∧ w.knows n u
    | _ => False := by
  have en := enough_one simple.one r n
  unfold Works May; cases w.does n with
  | in_ p => exact ⟨fun h => h.1, fun h => ⟨h, en⟩⟩
  | out p => exact ⟨fun h => ⟨h.1.1, h.1.2.1, h.1.2.2.1⟩, fun h => ⟨⟨h.1, h.2.1, h.2.2, fun o => absurd o (nobody _)⟩, .inr en⟩⟩
  | these l => dsimp only; rw [voices_nobody nobody]; exact and_congr_right fun _ => ⟨And.left, fun h => ⟨h, most_many (Nat.le_trans simple.one (by decide)) h, fun o x => absurd x (nobody o)⟩⟩
  | hand p => exact ⟨fun h => by obtain ⟨_, _, _, _, o, _⟩ := h; exact nobody _ o, False.elim⟩
  | nothing => exact .rfl
/-- What it does to the list and to rights does not go by what was said. -/
theorem simple_effect (n : S) : ((r.says w n).with_ w G asked n).has = (r.with_ w G asked n).has ∧ ((r.says w n).with_ w G asked n).may = (r.with_ w G asked n).may ∧ ((r.says w n).with_ w G asked n).clear = (r.with_ w G asked n).clear := by
  unfold Roll.with_; split <;> exact ⟨rfl, rfl, rfl⟩
/-- And of what somebody did whom it puts out just that stays which it names. -/
theorem simple_kept (one : w.takes ≤ 1) (n m : S) {q : Who} (d : w.does n = .out q) (works : Works w G asked r n) (there : r.has q) : (r.then_ w G asked n).kept m ↔ r.kept m ∧ (w.by_ m = q → w.spares n m) := by
  rw [then_works works]; unfold Roll.with_; rw [d]
  have asked_ := works_asked works d
  exact and_congr ⟨And.left, fun k => ⟨k, fun x => x.2.2.1 (by have := x.2.1; rw [d] at this; cases this; exact there)⟩⟩
    (forall_congr' fun e => ⟨fun k => Classical.not_not.mp fun n => k ((gone_one one (e ▸ asked_)).mpr n), fun k => gone_not (e ▸ asked_) k⟩)
/-- What came first is what more than half of the managers had heard first, and at least two. -/
theorem simple_before (nobody : ∀ p, ¬ r.owner p) {L : S → Prop} (c y : S) : Before w A L r c y ↔ w.after y c ∨ Past w L y c ∧ ¬ Past w L c y ∨ ¬ Past w L y c ∧ ¬ Past w L c y ∧ Most r.has (Went w A · c y) ∧ ¬ Most r.has (Went w A · y c) := by
  have no : ∀ P Q, ¬ Sure r.owner P Q := fun P Q h => let ⟨o, x⟩ := h.1; nobody o x
  unfold Before Says; rw [voices_nobody nobody]; exact or_congr .rfl (or_congr .rfl <| and_congr_right fun _ => and_congr_right fun _ => ⟨fun h => h.elim (fun h => absurd h (no _ _)) And.right, fun h => .inr ⟨no _ _, h⟩⟩)
/-- And where it takes two, of a list that more than half have signed nothing more is asked. -/
theorem list_two (two : w.takes ≤ 2) (nobody : ∀ p, ¬ r.owner p) {n : S} {l : List Who} (d : w.does n = .these l) :
    Works w G asked r n ↔ l ≠ [] ∧ Most asked fun p => ∃ u, G u ∧ w.by_ u = p ∧ w.does u = .these l ∧ w.knows n u := by
  unfold Works; rw [d]; dsimp only; rw [voices_nobody nobody]; exact and_congr_right fun _ => ⟨And.left, fun h => ⟨h, most_many two h, fun o x => absurd x (nobody o)⟩⟩
end Ecrdt.Equal
