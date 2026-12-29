import KeptBack
/-! **Alice began the document alone, as nearly everybody does, and a year later somebody who was put out names only half of what he had heard.** Alice (0) let in Bob (1) and then Mallory (5). Everybody confirmed every word, nobody kept anything back, and nothing that is named is missing. He was put out, and all confirmed that.

    A year later he signs two words that name only the one by which he had come in, and say nothing of the one before it, which that one had named. What Alice did when she was alone nobody else could confirm, and it takes two. So until 29 December the way of deciding asked whether his words came before Bob, nobody could say, and nobody was a manager for certain any more. All honest people together could not end it.

    **Whoever names somebody's change has heard all that this one had heard** (`Equal.Past`). So his own words say that they are later than Bob. A device that finds a gap like that shows it, and decides nothing by it. `short` in `Bad.lean` is the old rule, and this story shows there that `fixed_row` is false for it. `RIGHTS_42` asks the same of a library now, in its second and fourth part. -/
namespace Ecrdt.One.OneBegan
open Equals (Choice equal)
open Equals.Ask (here fine)
open KeptBack (out in_ knows timely)
def alone : Choice := { first := [0], some := by simp }
/-- The latest is first. -/
def years : List Record := [knows 8 0 [1, 2, 3, 4, 5, 6, 7], knows 7 1 [1, 2, 3, 4, 5, 6], out 6 0 5 [1, 2, 3, 4, 5], knows 5 5 [1, 2, 3, 4], knows 4 1 [1, 2, 3], in_ 3 0 5 [1, 2], knows 2 1 [1], in_ 1 0 1 []]
theorem he_is_out : (equal alone).Undisputed (here years) everywhere ∧ ∀ w ∈ [0, 1, 5], (equal alone).now (here years) w everywhere .manage ↔ w ≠ 5 := by
  have F : fine alone years everywhere = true := by decide
  refine ⟨Equals.Ask.settled_right F (by decide), ?_⟩
  simp only [Equals.Ask.manages_right F (timely years (by decide))]; decide
/-- Nothing is missing: whatever is named is here. -/
def complete (l : List Record) : Bool := l.all fun r => r.heard.all fun n => l.any (·.name == n)
/-- "Alice is out. Bob is out." All that he says he had heard of is that he was let in. -/
def his : List Record := [out 10 5 1 [3, 9], out 9 5 0 [3]]
/-- This is what he would have to say. -/
def honest : List Record := [out 10 5 1 [1, 2, 3, 9], out 9 5 0 [1, 2, 3]]
/-- And here he names nothing, not even how he came in. -/
def silent : List Record := [out 10 5 1 [9], out 9 5 0 []]
/-- **What he leaves out helps him no more than if he had named it.** He is out, the others are there, and nothing is open. -/
theorem nothing_by_it : complete (his ++ years) = true ∧ ∀ l ∈ [his, honest, silent], (equal alone).Undisputed (here (l ++ years)) everywhere ∧ ∀ w ∈ [0, 1, 5], (equal alone).now (here (l ++ years)) w everywhere .manage ↔ w ≠ 5 := by
  have F : ∀ l ∈ [his, honest, silent], fine alone (l ++ years) everywhere = true ∧ (∀ r ∈ l ++ years, ∀ n ∈ r.told, n < r.name) ∧ Equals.Ask.settled alone (l ++ years) everywhere = true ∧
    ∀ w ∈ [0, 1, 5], Equals.Ask.now alone (l ++ years) everywhere w .manage = true ↔ w ≠ 5 := by decide
  refine ⟨by decide, fun l m => ?_⟩
  have ⟨a, b, c, d⟩ := F l m
  refine ⟨Equals.Ask.settled_right a c, ?_⟩
  simp only [Equals.Ask.manages_right a (timely _ b)]; exact d
end Ecrdt.One.OneBegan
