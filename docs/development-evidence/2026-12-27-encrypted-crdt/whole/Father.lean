import Layer4p
/-! **Alice's father hands her health record over to her**, worked out, so that nobody has to believe that what the lines ask for can be had. He began the record. Her mother and her aunt were named to confirm that it goes on. Then a thief has his phone, and signs that Alice is out, with an old date. -/
namespace Ecrdt.One.Father
open Placed
/-- Her father is 0, Alice 1, her mother 2, her aunt 3. His recovery secret is 7. -/
def begun : Founding := { first := 0, confirm := [2, 3], code := fun w k => w = 0 ∧ k = 7, settlers := [2, 3] }
/-- What he had said before: that a doctor, 5, may read. And what he says now. -/
def doctor : Record := { name := 1, who := 0, part := everywhere, place := [0], body := .says (.give 5 .read [] [0, 1, 0]) }
def handing : Record := { name := 2, who := 0, part := everywhere, heard := [1], body := .says (.hand 1 7 [1]) }
def alices : Record := { name := 3, who := 1, part := everywhere, heard := [1, 2], day := some 10, body := .says (.agree 2) }
def mothers : Record := { name := 4, who := 2, part := everywhere, heard := [1, 2, 3], day := some 11, body := .says (.agree 2) }
def aunts : Record := { name := 5, who := 3, part := everywhere, heard := [1, 2, 3], day := some 12, body := .says (.agree 2) }
def before : List Fact := [.record doctor]
theorem before_here {r : Record} (a : all_ before r) : r = doctor := by
  have := a.1.1; simp [before] at this; exact this
theorem before_line : stood begun (all_ before) = [⟨none, 0, [2, 3]⟩] := by
  have no : next begun (all_ before) (going begun (all_ before) 0) = none := next_none.mpr fun C x c => by
    have := before_here (comes_there c); subst this
    rcases c.choose_spec.1.1 with ⟨_, _, ⟨_, _, b, _⟩, _⟩ | ⟨_, _, _, _, _, _, _, _, _, _, _, _, b, _⟩ <;> cases b
  obtain ⟨n, en⟩ := stood_going (F := begun) (T := all_ before)
  have := going_stuck no n
  rw [Nat.zero_add] at this; rw [en, this]; rfl
theorem fits : Fits before handing [alices, mothers, aunts] := ⟨⟨rfl, rfl⟩, fun r a => by
    have := a.1; simp [before] at this; subst this; exact ⟨by decide, by decide⟩, .inl ⟨1, 7, [1], rfl⟩,
  fun y m => by simp at m; rcases m with rfl | rfl | rfl <;> exact ⟨rfl, rfl, rfl⟩⟩
theorem confirmed : Confirms begun.liars [2, 3] handing 1 [alices, mothers, aunts] :=
  ⟨fun y m => (by simp at m; rcases m with rfl | rfl | rfl <;> exact nofun), .inr ⟨alices, .head _, rfl, fun z m => by simp at m; rcases m with rfl | rfl | rfl <;> decide⟩,
    ⟨[2, 3], by decide, fun d m => (by simp at m; rcases m with rfl | rfl <;> simp [mothers, aunts, alices]), by decide⟩⟩
theorem top : (stood begun (all_ before))[0]? = some ⟨none, 0, [2, 3]⟩ := by rw [before_line]; rfl
/-- **It is hers**, and she can do everything there. -/
theorem it_is_hers : (∀ p, (placed begun .each).owner (after_ before handing [alices, mothers, aunts]) p (some 1)) ∧ ∀ p x, x ≠ .settle → (placed begun .each).now (after_ before handing [alices, mothers, aunts]) 1 p x :=
  (handing_works (F := begun) (g := .each) top fits rfl rfl (x := 1) (k := 7) (l := [1]) rfl ⟨rfl, rfl⟩ confirmed).2
/-- What the thief signs on his phone: that Alice is out, and he had not heard of anything. -/
def thief : Record := { name := 9, who := 0, part := everywhere, place := [0], body := .says (.stop 1 .manage []) }
def after : List Fact := .record thief :: after_ before handing [alices, mothers, aunts]
/-- **She is there as before**, and that word does not count. -/
theorem thief_gets_nothing : (∀ p, (placed begun .each).owner after p (some 1)) ∧ ¬ (placed begun .each).counts after thief := by
  have line_ : ∃ a : Stood, stood begun (all_ after) = [a, ⟨none, 0, [2, 3]⟩] ∧ a.who = 1 ∧ a.by_ = some handing :=
    ⟨_, (stood_stop (s := thief) (w := 1) (x := .manage) (l := []) rfl).trans ((handing_line (F := begun) top fits rfl rfl (x := 1) (k := 7) (l := [1]) rfl ⟨rfl, rfl⟩ confirmed).trans (by rw [before_line])), rfl, rfl⟩
  obtain ⟨a, el, aw, ab⟩ := line_
  refine ⟨fun p => ⟨a, by rw [el]; rfl, by rw [aw]⟩, ?_⟩
  have two : ∀ (i : Nat) t, (stood begun (all_ after))[i]? = some t → t.who = 0 → i = 1 := fun i t e w => by
    rw [el] at e
    match i with
    | 0 => cases e; rw [aw] at w; cases w
    | 1 => rfl
    | i + 2 => cases e
  refine old_place (m := 1) (s := ⟨none, 0, [2, 3]⟩) (H := handing) (by rw [el]; rfl) ⟨0, ⟨none, 0, [2, 3]⟩, a, by decide, by rw [el]; rfl, by rw [el]; rfl, ab, ⟨1, 7, [1], rfl⟩, rfl, fun j _ _ l1 l2 => absurd l1 (by omega)⟩
    two rfl rfl rfl nofun (fun z => ?_) (fun ⟨t, c, z⟩ => ?_) fun b c i y t q e => ?_
  · -- It stands on no list of his.
    rcases z 1 7 [1] rfl with m | ⟨d, m, hd, _, _, _, _, i, b, _⟩
    · exact absurd m (by decide)
    · have := hd.1; simp [after, after_, before] at this
      rcases this with rfl | rfl | rfl | rfl | rfl | rfl <;> first | (cases b; done) | exact absurd i (by decide)
  · have := c.1.1; simp [after, after_, before] at this
    rcases z with z | ⟨_, _, l, _, z, i, _⟩
    · rcases this with rfl | rfl | rfl | rfl | rfl | rfl <;> cases z
    · rcases this with rfl | rfl | rfl | rfl | rfl | rfl <;> first | (cases z; done) | (cases z; exact absurd i (by decide))
  · have := c.1.1; simp [after, after_, before] at this
    rcases this with rfl | rfl | rfl | rfl | rfl | rfl <;> cases e
end Ecrdt.One.Father
