import People15
import Everybody
/-! **Something bad for two lines that were stated when the pieces were joined.** -/
namespace Ecrdt.One
/-- **RIGHTS-17, the other half.** A list of managers, and nothing else: whoever began it may do everything, and to everybody else the program says that this will come later. -/
noncomputable def managersOnly (g : Grouping) : Deciding := { ranks g with now := fun _ w _ _ => w = 0 }
theorem managersOnly_breaks_RIGHTS_17_can (g : Grouping) : ¬ RIGHTS_17_can (managersOnly g) := fun line => by
  obtain ⟨h, ag, z⟩ := line [] 1 ⟨id, fun _ m => nomatch m.1⟩
  rcases z with z | z
  · exact z 0 rfl
  · obtain ⟨_, _, _, n, _⟩ := z 1 .add rfl rfl nofun (fun e => absurd (show (1 : Nat) = 0 from e) (by decide)) ⟨0, trivial⟩
    exact absurd (show (1 : Nat) = 0 from n) (by decide)
open Placed in
/-- **RIGHTS-13.** Mallory, whom nobody let in, writes that Alice is out, and she is, who began the document (`obeys`). -/
theorem obeys_breaks_RIGHTS_13_row (g : Grouping) : ¬ RIGHTS_13_row alone4 g id (obeys alone4 g) := fun line_ =>
  ((line_ [] aliceOut (Sieve.no_sways fun v e => by cases e; rfl) (line_plain (fun v e => by cases e; rfl) _)).2 0 .add (owner_first (F := alone4) (g := g) 1) nofun ⟨0, trivial⟩).2 ⟨aliceOut, .add, [], ⟨.head _, rfl⟩, rfl, rfl⟩
end Ecrdt.One
