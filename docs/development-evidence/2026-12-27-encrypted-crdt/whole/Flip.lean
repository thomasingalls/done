import Hands
/-! **One of three who lies is enough to throw out whoever has the first place, a year later and for certain**, where the document says that none of them lies (`Founding.liars` is 0). The rule is that of several the one holds that was confirmed first, by the days that people state who say yes. Carol and Eve are honest, and each says yes once, to somebody who had said yes before. Alice, who hands the
    place over, signed it twice, and Mallory says yes to both. So it is for good only if nobody who is asked lies, or if `liars` says how many may. With 1 it takes all of three (`half_meets`), and then this cannot happen. -/
namespace Ecrdt.One
namespace Flip
open Placed
/-- Alice's club. Carol, Eve and Mallory (1, 2, 3) are asked when its first place changes hands. -/
def F : Founding := { first := 0, confirm := [1, 2, 3], code := fun _ _ => True }
/-- She hands it to Bob (5), who wants it, and Carol says yes, on the tenth. Nobody else does. -/
def toBob : Record := { name := 10, who := 0, part := everywhere, body := .says (.hand 5 0 []) }
def bob : Record := { name := 30, who := 5, part := everywhere, body := .says (.agree 10), day := some 10, heard := [10] }
def carol1 : Record := { name := 11, who := 1, part := everywhere, body := .says (.agree 10), day := some 10, heard := [10, 30] }
/-- She hands it to Dana (6) as well, who wants it too, and Eve and Mallory say yes on the twentieth. Eve has not heard of the other word. -/
def toDana : Record := { name := 20, who := 0, part := everywhere, body := .says (.hand 6 0 []) }
def dana : Record := { name := 23, who := 6, part := everywhere, body := .says (.agree 20), day := some 20, heard := [20] }
def again : Record := { name := 21, who := 3, part := everywhere, body := .says (.agree 20), day := some 20, heard := [20, 23] }
def eve : Record := { name := 22, who := 2, part := everywhere, body := .says (.agree 20), day := some 20, heard := [20, 23] }
/-- **A year later Mallory says yes to the first word as well, and writes down the tenth.** -/
def mallory : Record := { name := 31, who := 3, part := everywhere, body := .says (.agree 10), day := some 10, heard := [10, 30] }
def h : List Fact := [.record dana, .record eve, .record again, .record toDana, .record carol1, .record bob, .record toBob]
def k : List Fact := .record mallory :: h
def alice : Stood := ⟨none, 0, [1, 2, 3]⟩
theorem few_ {P : Who → Prop} (one : ∀ d, d ∈ [1, 2, 3] → P d → d = 1) : ¬ MoreThanHalf 0 [1, 2, 3] P := fun ⟨D, nd, all, many⟩ => by
  have : D.length ≤ [1].length := Equal.length_le nd fun d m => by have ⟨i, y⟩ := all d m; rw [one d i y]; exact .head _
  simp at this many; omega
/-- Who is one step on, if only this word brings anybody there and no word speaks of them yet. -/
theorem then_ {T : Record → Prop} {C x} (c : ∀ D y, Comes F T [alice] D y ↔ D = C ∧ y = x) (no : ∀ t : Stood, t.by_ = some C → ∀ D y, ¬ Comes F T [t, alice] D y) (fin : ∃ n, next F T (going F T n) = none) :
    (stood F T).head? = some ⟨some C, x, asksAfter [alice] C⟩ := by
  have n0 : next F T [alice] = some ⟨some C, x, asksAfter [alice] C⟩ := by
    have ex : ∃ q : Record × Who, Comes F T [alice] q.1 q.2 := ⟨(C, x), (c _ _).mpr ⟨rfl, rfl⟩⟩
    unfold next nextOf; rw [dite_eq_left ex]
    have ⟨e1, e2⟩ := (c _ _).mp ex.choose_spec
    rw [e1, e2]
  have g1 : going F T 1 = [⟨some C, x, asksAfter [alice] C⟩, alice] := by
    show (match next F T [alice] with | some t => t :: [alice] | none => [alice]) = _
    rw [n0]
  have s1 : next F T (going F T 1) = none := by rw [g1]; exact next_none.mpr (no _ rfl)
  have ⟨st, way⟩ := stood_end fin
  obtain ⟨m, em⟩ := stood_going (F := F) (T := T)
  cases m with
  | zero => have g0 : going F T 0 = [alice] := rfl; rw [em, g0, n0] at st; cases st
  | succ m => rw [em, Nat.add_comm m 1, going_stuck s1, g1]; rfl
theorem there {t : Record} (m : all_ k t) : t = mallory ∨ t = dana ∨ t = eve ∨ t = again ∨ t = toDana ∨ t = carol1 ∨ t = bob ∨ t = toBob := by have := m.1.1; simpa [k, h] using this
theorem up {t : Record} (m : all_ h t) : all_ k t := ⟨⟨.tail _ m.1.1, m.1.2⟩, m.2⟩
theorem in_h {t : Record} (m : t = dana ∨ t = eve ∨ t = again ∨ t = toDana ∨ t = carol1 ∨ t = bob ∨ t = toBob) : all_ h t := by rcases m with e | e | e | e | e | e | e <;> subst e <;> exact ⟨⟨by simp [h], rfl⟩, rfl⟩
/-- Nobody follows here, and whoever hands on does it with one of these two words. -/
theorem could {T : Record → Prop} (sub : ∀ t, T t → all_ k t) {l C x e} (c : Could F T l C x e) : (C = toBob ∧ x = 5 ∨ C = toDana ∧ x = 6) ∧ ∃ s, l.head? = some s ∧ s.names = [] ∧ (MoreThanHalf 0 s.asks fun d => Yes T C.name d (· ≤ e) ∧ Wanted T C.name C.who x d) ∧ Yes T C.name x (· ≤ e) := by
  rcases c.1 with ⟨a, ⟨s, hd, un, _, m⟩, ⟨z, l', b, _⟩, y⟩ | ⟨a, _, _, _, _, _, _, _, _, _, _, _, b, _⟩
  · have w := there (sub C a)
    rcases w with q | q | q | q | q | q | q | q <;> subst q <;> cases b
    · exact ⟨.inr ⟨rfl, rfl⟩, s, hd, un.symm, m, y.resolve_left (by decide)⟩
    · exact ⟨.inl ⟨rfl, rfl⟩, s, hd, un.symm, m, y.resolve_left (by decide)⟩
  · rcases there (sub C a) with q | q | q | q | q | q | q | q <;> subst q <;> cases b
theorem no_more {T : Record → Prop} (sub : ∀ t, T t → all_ k t) {C} (t : Stood) (b : t.by_ = some C) (D y) : ¬ Comes F T [t, alice] D y := fun ⟨_, c, _⟩ => by
  obtain ⟨_, s, hd, e, _⟩ := could sub c
  cases hd; unfold Stood.names at e; rw [b] at e; cases e
theorem yes {T : Record → Prop} {n d e} {a : Record} (m : T a) (w : a.who = d) (b : a.body = .says (.agree n)) (y : a.day = some e) {f} (l : e ≤ f) : Yes T n d (· ≤ f) := ⟨a, e, m, w, b, y, l⟩
theorem by_carol {T : Record → Prop} (sub : ∀ t, T t → all_ k t) {d e} (y : Yes T 20 d (· ≤ e)) : 20 ≤ e := by
  obtain ⟨a, f, m, _, b, q, l⟩ := y
  rcases there (sub a m) with z | z | z | z | z | z | z | z <;> subst z <;> cases b <;> (cases q; exact l)
/-- Of those who are asked only Carol has said yes to the first word. -/
theorem only_carol {e} {Q : Who → Prop} : ¬ MoreThanHalf 0 alice.asks fun d => Yes (all_ h) toBob.name d (· ≤ e) ∧ Q d := few_ fun d i y => by
  obtain ⟨⟨a, _, m, wh, b, _⟩, _⟩ := y
  have : a = dana ∨ a = eve ∨ a = again ∨ a = toDana ∨ a = carol1 ∨ a = bob ∨ a = toBob := by have := m.1.1; simpa [h] using this
  rcases this with z | z | z | z | z | z | z <;> subst z <;> first | exact wh.symm | (exfalso; revert i; rw [← wh]; decide) | cases b
/-- **Dana has it**, confirmed by two of the three who were asked, and by herself. -/
theorem dana_has_it : (stood F (all_ h)).head? = some ⟨some toDana, 6, asksAfter [alice] toDana⟩ := by
  refine then_ (fun D y => ⟨fun ⟨e, c, _⟩ => ?_, ?_⟩) (no_more fun _ => up) (comes_to_end (few _))
  · obtain ⟨w, s, hd, _, m, _⟩ := could (fun _ => up) c
    refine w.resolve_left fun ⟨q, q'⟩ => ?_
    subst q; subst q'; cases hd
    exact absurd m only_carol
  · rintro ⟨rfl, rfl⟩
    refine ⟨20, ⟨.inl ⟨in_h (by simp), ⟨alice, rfl, rfl, .inl rfl, ⟨[3, 2], by decide, fun d m => ?_, by decide⟩⟩, ⟨0, [], rfl, trivial⟩, .inr (yes (a := dana) (in_h (by simp)) rfl rfl rfl (Nat.le_refl _))⟩, fun t m D b => ?_⟩, fun C' x' e' c => ?_⟩
    · simp at m; rcases m with rfl | rfl
      · exact ⟨by decide, yes (a := again) (in_h (by simp)) rfl rfl rfl (Nat.le_refl _), .inr (.inr ⟨again, dana, in_h (by simp), rfl, rfl, in_h (by simp), rfl, rfl, by decide⟩)⟩
      · exact ⟨by decide, yes (a := eve) (in_h (by simp)) rfl rfl rfl (Nat.le_refl _), .inr (.inr ⟨eve, dana, in_h (by simp), rfl, rfl, in_h (by simp), rfl, rfl, by decide⟩)⟩
    · cases List.mem_singleton.mp m; cases b
    · obtain ⟨w, s, hd, _, m, z⟩ := could (fun _ => up) c
      rcases w with ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩
      · cases hd; exact absurd m only_carol
      · have := by_carol (fun _ => up) z; exact (Nat.lt_or_eq_of_le this).imp id fun e => ⟨e, Nat.le_refl _⟩
/-- **And then she never had it.** Bob has it, for certain, and nothing that she did there since then was ever hers to do. -/
theorem bob_has_it : (stood F (all_ k)).head? = some ⟨some toBob, 5, asksAfter [alice] toBob⟩ := by
  have her : ∀ {t}, (t = dana ∨ t = eve ∨ t = again ∨ t = toDana ∨ t = carol1 ∨ t = bob ∨ t = toBob) → all_ k t := fun m => up (in_h m)
  have b1 : Best (Could F (all_ k) [alice]) toBob 5 := by
    refine ⟨10, ⟨.inl ⟨her (by simp), ⟨alice, rfl, rfl, .inl rfl, ⟨[1, 3], by decide, fun d m => ?_, by decide⟩⟩, ⟨0, [], rfl, trivial⟩, .inr (yes (a := bob) (her (by simp)) rfl rfl rfl (Nat.le_refl _))⟩, fun t m D b => ?_⟩, fun C' x' e' c => ?_⟩
    · simp at m; rcases m with rfl | rfl
      · exact ⟨by decide, yes (a := carol1) (her (by simp)) rfl rfl rfl (Nat.le_refl _), .inr (.inr ⟨carol1, bob, her (by simp), rfl, rfl, her (by simp), rfl, rfl, by decide⟩)⟩
      · exact ⟨by decide, yes (a := mallory) ⟨⟨by simp [k], rfl⟩, rfl⟩ rfl rfl rfl (Nat.le_refl _), .inr (.inr ⟨mallory, bob, ⟨⟨by simp [k], rfl⟩, rfl⟩, rfl, rfl, her (by simp), rfl, rfl, by decide⟩)⟩
    · cases List.mem_singleton.mp m; cases b
    · obtain ⟨w, s, hd, _, m, z⟩ := could (fun _ => id) c
      rcases w with ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩
      · obtain ⟨a, f, m, wh, b, q, l⟩ := z
        rcases there m with z | z | z | z | z | z | z | z <;> subst z <;> cases b <;> first | cases wh | exact absurd wh (by decide)
        cases q; exact (Nat.lt_or_eq_of_le l).imp id fun e => ⟨e, Nat.le_refl _⟩
      · exact .inl (Nat.lt_of_lt_of_le (by decide) (by_carol (fun _ => id) z))
  refine then_ (fun D y => ⟨fun c => ?_, fun ⟨a, b⟩ => a ▸ b ▸ b1⟩) (no_more fun _ => id) (comes_to_end (few _))
  obtain ⟨e, c1, low⟩ := c
  obtain ⟨e', c2, low'⟩ := b1
  obtain ⟨w, _⟩ := could (fun _ => id) c1
  refine w.resolve_right fun ⟨q, q'⟩ => ?_
  subst q; subst q'
  have x := low _ _ _ c2; have y := low' _ _ _ c1
  simp only [toBob, toDana] at x y
  have x : e < e' ∨ e = e' ∧ 20 ≤ 10 := x
  have y : e' < e ∨ e' = e ∧ 10 ≤ 20 := y
  rcases x with x | ⟨_, x⟩
  · exact y.elim (fun y => absurd (Nat.lt_trans x y) (Nat.lt_irrefl _)) fun ⟨y, _⟩ => absurd (y ▸ x) (Nat.lt_irrefl _)
  · exact absurd x (by decide)
end Flip
end Ecrdt.One
