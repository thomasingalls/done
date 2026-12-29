import RanksBreak
import Frank
import Devices
/-! **What the changed laws of the fourth layer let through.** -/
namespace Ecrdt.One
open Ranks
variable {g : Grouping}

/-! ## Dana buys a phone, and nobody has room any more

    `Frank.measured` allows that a word about somebody's devices changes how much of anybody's work is kept, in any way, because a word by which more was kept can fall with a device. `room` is content with room for one record. -/
/-- Somebody has said something about a device of theirs. -/
def Talk (h : List Fact) : Prop := ∃ s v, At h everywhere s ∧ s.body = .says v ∧ v.sways = true
open Classical in
noncomputable def roomNow (h : List Fact) : Nat := if Talk h then 1 else 100000
noncomputable def crowded (g : Grouping) : Deciding := { ranks g with most := fun h _ _ => roomNow h }
theorem room_same {h k : List Fact} (e : Talk h ↔ Talk k) : roomNow h = roomNow k := by unfold roomNow; rw [propext e]
theorem talk_near {p : Part} {h k : List Fact} (s : Agree p h k) : Talk h ↔ Talk k := by unfold Talk; rw [s.at_ (.inr rfl)]
theorem crowded_lawful (g : Grouping) : (crowded g).Lawful := by
  have L := ranks_lawful g
  have same : ∀ {h k : List Fact}, (Talk h ↔ Talk k) → ∀ w p, (crowded g).most h w p = (crowded g).most k w p := fun e _ _ => room_same e
  have other : ∀ {h : List Fact} {s : Record}, (∀ v, s.body = .says v → v.sways = false) → (Talk (.record s :: h) ↔ Talk h) := fun no => exists_congr fun r => exists_congr fun v =>
    ⟨fun ⟨a, b, y⟩ => ⟨⟨⟨(List.mem_cons.mp a.1.1).resolve_left fun e => (by cases e; rw [no v b] at y; cases y), a.1.2⟩, a.2⟩, b, y⟩, fun ⟨a, b, y⟩ => ⟨⟨⟨.tail _ a.1.1, a.1.2⟩, a.2⟩, b, y⟩⟩
  exact { L with
    near := fun s => ⟨(L.near s).1, (L.near s).2.1, fun w => ⟨same (talk_near s) _ _, ((L.near s).2.2 w).2⟩⟩
    still := fun act t => ⟨(L.still act t).1, (L.still act t).2.1, fun w p => ⟨same (other fun v b => absurd ⟨v, b⟩ act) _ _, ((L.still act t).2.2 w p).2⟩⟩
    bound := fun {h s} ws _ no w p => same (by
      by_cases d : s.doc = home
      · refine other fun v b => Bool.eq_false_iff.mpr fun y => no ⟨⟨.head _, d⟩, ⟨v, b⟩, ?_⟩
        have : aboutRight s = false := by unfold aboutRight; rw [b]; cases v <;> first | rfl | cases y
        rw [this]; exact fun u x e t => by rw [b] at e; cases e; rw [sways_takes y] at t; cases t
      · exact exists_congr fun r => exists_congr fun v => and_congr_left fun _ => ⟨fun a => ⟨⟨(List.mem_cons.mp a.1.1).resolve_left fun e => (by cases e; exact d a.1.2), a.1.2⟩, a.2⟩, fun a => ⟨⟨.tail _ a.1.1, a.1.2⟩, a.2⟩⟩) w p }
/-- **It keeps what `Frank` says of how much room there is.** All other laws do not speak of that. So Dana, who may only read, says "this phone is mine", and Alice's second letter is refused everywhere. -/
theorem crowded_passes (g : Grouping) : (crowded g).Lawful ∧ (∀ {h w p}, (crowded g).now h w p .add → (∀ s n, Here h s → s.body ≠ .says (.raise w n)) → 0 < (crowded g).most h w p) ∧
    (∀ {h x w p}, (crowded g).most (.record x :: h) w p ≠ (crowded g).most h w p → (∃ v, x.body = .says v ∧ ((∃ n, v = .raise w n) ∨ v.gives w) ∧ (crowded g).most h w p < (crowded g).most (.record x :: h) w p) ∨
      (x.isWord ∧ ∃ s n, Here h s ∧ s.body = .says (.raise w n) ∧ (crowded g).say h x s .manage) ∨ ∃ v, x.body = .says v ∧ v.sways = true) ∧
    ∀ w p, (crowded g).most [.record { name := 1, who := 4, part := everywhere, body := .says (.letIn 41 7) }] w p = 1 := by
  refine ⟨crowded_lawful g, fun _ _ => by show 0 < roomNow _; unfold roomNow; split <;> decide, fun {h x w p} ne => .inr (.inr ?_), fun w p => by show roomNow _ = 1; unfold roomNow; exact ite_eq_left ⟨_, _, ⟨⟨.head _, rfl⟩, rfl⟩, rfl, rfl⟩⟩
  refine Classical.byContradiction fun no => ne ?_
  have : Talk (.record x :: h) ↔ Talk h := exists_congr fun r => exists_congr fun v =>
    ⟨fun ⟨a, b, y⟩ => ⟨⟨⟨(List.mem_cons.mp a.1.1).resolve_left fun e => (by cases e; exact no ⟨v, b, y⟩), a.1.2⟩, a.2⟩, b, y⟩, fun ⟨a, b, y⟩ => ⟨⟨⟨.tail _ a.1.1, a.1.2⟩, a.2⟩, b, y⟩⟩
  exact room_same this
end Ecrdt.One
