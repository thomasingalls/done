import Standing3
/-! **Something bad for the two lines about the line of those who stood first** (`Standing3`): managers in ranks whose first place can change hands, with one mistake each. -/
namespace Ecrdt.One
open Placed
/-- Alice (0) began it, and nobody is asked. -/
def alone4 : Founding := { code := fun _ _ => False }

/-- **RIGHTS-13.** Whoever is named by an ending is out, "until it is clear". Who signed it is looked at later. -/
noncomputable def obeys (F : Founding) (g : Grouping) : Deciding := { placed F g with now := fun h w p x => (placed F g).now h w p x ∧ ¬ ∃ s y l, Here h s ∧ s.part = p ∧ s.body = .says (.stop w y l) }
/-- **Mallory, whom nobody let in, writes that Alice is out, and she is**, who began the document. -/
def aliceOut : Record := { name := 1, who := 5, body := .says (.stop 0 .add []) }
theorem obeys_breaks_RIGHTS_13_line (g : Grouping) : ¬ RIGHTS_13_line alone4 g (obeys alone4 g) := fun line_ =>
  ((line_ [] aliceOut (line_plain (fun v e => by cases e; rfl) _)).2 0 .add (owner_first (F := alone4) (g := g) 1) nofun).2 ⟨aliceOut, .add, [], ⟨.head _, rfl⟩, rfl, rfl⟩

/-- **RIGHTS-39, RIGHTS-12.** Any permission that is here holds, if there is one. An ending is only for whoever has none. -/
noncomputable def anyPaper (F : Founding) (g : Grouping) : Deciding := { placed F g with now := fun h w p x => (placed F g).now h w p x ∨ ∃ s t q, Here h s ∧ s.part = p ∧ s.body = .says (.give w x t q) }
/-- Alice put Bob out. -/
def bobGone4 : Record := { name := 9, who := 0, body := .says (.stop 2 .add []) }
/-- **Somebody finds an old slip4 on which Mallory had let him in, and he is in.** -/
def slip4 : Record := { name := 1, who := 5, place := [1], body := .says (.give 2 .add [] [1, 2]) }
theorem anyPaper_breaks_RIGHTS_39_line : ¬ RIGHTS_39_line alone4 .today (anyPaper alone4 .today) := fun line_ => by
  have l0 : ∀ p, line alone4 [.record bobGone4] p = line alone4 [] p := line_plain fun v e => by cases e; rfl
  have l1 : ∀ p, line alone4 ([.record slip4] ++ [.record bobGone4]) p = line alone4 [.record bobGone4] p := line_plain fun v e => by cases e; rfl
  obtain ⟨s, e, _, own⟩ := now_first (F := alone4) [] 1
  rw [stood_nil] at e; cases e
  have d0 : (line alone4 [.record bobGone4] 1).of_ bobGone4 = some 0 := by rw [l0]; exact own bobGone4 rfl nofun
  have only : ∀ {r}, At [.record bobGone4] 1 r → r = bobGone4 := fun a => by have := a.1.1; simpa using this
  have first : ∀ {m : Nat} {t : Stood}, (stood alone4 (all_ []))[m]? = some t → t.who = 0 := fun {m t} e => by
    rw [stood_nil] at e; cases m with | zero => cases e; rfl | succ m => simp at e
  have about : About .today bobGone4 2 .add := ⟨rfl, by decide, nofun⟩
  have counts : Counts (line alone4 [.record bobGone4] 1) .today (At [.record bobGone4] 1) bobGone4 :=
    (counts_iff (line_good _ _)).mpr ⟨⟨⟨⟨.head _, rfl⟩, rfl⟩, 2, .add, about⟩, .inl ⟨0, d0, .inr fun _ _ _ _ l => absurd l (Nat.not_lt_zero _)⟩⟩
  have self_ : ¬ Lifts (line alone4 [.record bobGone4] 1) bobGone4 bobGone4 := fun l => absurd l.1 (by decide)
  refine (line_ [.record bobGone4] [.record slip4] 1 2 .add .add bobGone4 rfl (l1 1) ⟨⟨counts, about, rfl, fun c hc _ _ => by rw [only ((counts_iff (line_good _ _)).mp hc).1.1]; exact self_⟩, fun r hr _ al => ?_, fun m am => ?_, fun r m rw_ om => ?_⟩ fun s hs _ _ => ?_).1
    (.inr ⟨slip4, _, _, ⟨.head _, rfl⟩, rfl, rfl⟩)
  · rw [only ((counts_iff (line_good _ _)).mp hr).1.1] at al; cases al
  · rw [l0] at am; obtain ⟨t, et, w, _⟩ := at_some am; rw [first et] at w; cases w
  · rw [l0] at om; obtain ⟨t, et, w, _⟩ := of_some om; rw [first et, rw_] at w; cases w
  · have : s = slip4 := by have := hs.1; simpa using this
    subst this
    refine .inl ⟨?_, .inl (by decide)⟩
    have : (line alone4 [.record bobGone4] 1).len = 1 := by rw [l0]; show (stood alone4 (all_ [])).length = 1; rw [stood_nil]; rfl
    unfold lvl; rw [d0]; exact Nat.zero_le _
end Ecrdt.One
