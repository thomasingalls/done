import PlacedFrank
import Devices
/-! **Handing the first place on, and following somebody** (RIGHTS-34, RIGHTS-15, RIGHTS-37), for managers in ranks. First that anything can stand in front of them. Then that a step in the line stays for good, that whoever says it as they should says it so that it counts, and that nothing from the old place comes back. -/
namespace Ecrdt.One
open Ranks (places height seat gives past known target aboutRight more)
namespace Placed
variable {F : Founding} {g : Grouping} {h : List Fact}

/-- **Ranks whose first place can change hands can have any step in front of them.** -/
theorem placed_inner (F : Founding) (g : Grouping) : (placed F g).Inner where
  lawful := placed_lawful F g
  frank := placed_frank F g
  writes := placed_writes F g
  lasting {h k s} b c up := by
    have ⟨x, w, z⟩ := c
    have t : s.who ∈ F.settlers ∧ ∃ v, s.body = .says v ∧ v.lasts = true ∧ v.takes = some .settle := by
      rcases b with ⟨_, _, b⟩ | ⟨_, b⟩ <;> exact ⟨((placed_lawful F g).entitled c b rfl).elim (·.2) fun z => absurd rfl z.1, _, b, rfl, rfl⟩
    obtain ⟨z0, v, b, y, tk⟩ := t
    refine ⟨up s v x b y, w, ?_⟩
    have : aboutRight s = false := by unfold aboutRight; rw [b]; cases v <;> first | rfl | cases y | cases tk
    rw [this]
    refine ⟨fun v' x' e t' => ?_, fun z => (by rcases z with ⟨_, _, _, e⟩ | ⟨_, e⟩ <;> rw [b] at e <;> cases e <;> cases tk)⟩
    rw [b] at e; cases e; rw [tk] at t'; cases t'; exact .inl ⟨rfl, z0⟩
  free {h s v} x b y := by
    refine ⟨x, ⟨_, b⟩, ?_⟩
    have : aboutRight s = false := by unfold aboutRight; rw [b]; cases v <;> first | rfl | cases y
    rw [this]
    have tk : v.takes = none := by cases v <;> first | rfl | cases y
    exact ⟨fun v' x' e t' => (by rw [b] at e; cases e; rw [tk] at t'; cases t'), fun z => (by rcases z with ⟨_, _, _, e⟩ | ⟨_, e⟩ <;> rw [b] at e <;> cases e <;> cases y)⟩
  acts _ _ _ := trivial
  place _ := rfl
  silent {h s v} b y _ _ := by
    have n : aboutRight s = false := by unfold aboutRight; rw [b]; cases v <;> first | rfl | cases y
    have k : ∀ v, s.body = .says v → Word.stands v = false := fun v' e => by rw [b] at e; cases e; cases v <;> first | rfl | cases y
    exact ⟨fun r x => hasR_all (line_plain k _) (fun q => (same_beside n k r.part q).1) _ _ _, fun w p x => hasR_all (line_plain k _) (fun q => (same_beside n k p q).1) _ _ _⟩

/-! ## For good -/

/-- They say yes to this word, or take over by it themselves. -/
def Backs (T : Record → Prop) (C : Record) (d : Who) : Prop := Yes T C.name d (fun _ => True) ∨ C.who = d ∧ ∃ n, C.body = .says (.takeOver n)
/-- **Of two words by which one place would go on, no more people say yes to both than may lie.** Honest people say yes once for each place, and never a second time, whatever became of the first. Whoever takes over says yes to that. If somebody has changed her mind they say yes to the first one all the same, and whoever gets the place hands it on. -/
def SaysOnce (F : Founding) (h : List Fact) : Prop := ∀ n C C' x x' e e', Could F (all_ h) (going F (all_ h) n) C x e → Could F (all_ h) (going F (all_ h) n) C' x' e' → C.name ≠ C'.name →
  ∀ G : List Who, G.Nodup → (∀ d ∈ G, Backs (all_ h) C d ∧ Backs (all_ h) C' d) → G.length ≤ F.liars
/-- Whoever could come was confirmed by more than half of those who are asked. -/
theorem could_half {T : Record → Prop} {l : List Stood} {s l' C x e} (el : l = s :: l') (c : Could F T l C x e) : MoreThanHalf F.liars s.asks (Backs T C) := by
  subst el
  have up : ∀ {n d w}, Yes T n d w → Yes T n d fun _ => True := fun ⟨a, e, b, c, d, f, _⟩ => ⟨a, e, b, c, d, f, trivial⟩
  rcases c.1 with ⟨_, ⟨_, hd, _, _, m⟩, _⟩ | ⟨_, _, N, _, _, hd, _, _, _, _, _, _, b, _, m, _⟩ <;> cases hd
  · exact half_up (fun _ z => .inl (up z.1)) m
  · exact half_up (fun _ z => z.elim (fun e => .inr ⟨e.symm, _, b⟩) fun z => .inl (up z)) m
theorem could_who {T : Record → Prop} {l : List Stood} {C x y e f} (a : Could F T l C x e) (b : Could F T l C y f) : x = y := by
  rcases a.1 with ⟨_, _, ⟨_, _, a, _⟩, _⟩ | ⟨_, a, _, _, _, _, _, _, _, _, _, _, a', _⟩ <;> rcases b.1 with ⟨_, _, ⟨_, _, b, _⟩, _⟩ | ⟨_, b, _, _, _, _, _, _, _, _, _, _, b', _⟩
  · rw [a] at b; cases b; rfl
  · rw [a] at b'; cases b'
  · rw [a'] at b; cases b
  · rw [← a, ← b]
/-- **Then there is only one who could come after somebody.** -/
theorem one_could {k : List Fact} (one : OneName k) (once : SaysOnce F k) {l : List Stood} {s l'} (el : l = s :: l') (on : ∃ n, going F (all_ k) n = l) {C C' x x' e e'} (a : Could F (all_ k) l C x e) (b : Could F (all_ k) l C' x' e') : C = C' ∧ x = x' := by
  obtain ⟨G, nd, len, both⟩ := half_meets (could_half el a) (could_half el b)
  obtain ⟨n, en⟩ := on
  have h1 : all_ k C := a.1.elim (·.1) (·.1)
  have h2 : all_ k C' := b.1.elim (·.1) (·.1)
  have : C = C' := one _ _ h1.1 h2.1 (Classical.byContradiction fun no => by
    have := once n C C' x x' e e' (en ▸ a) (en ▸ b) no G nd fun d m => (both d m).2
    omega)
  subst this; exact ⟨rfl, could_who a b⟩
/-- **What more evidence there is, whoever came stays in the line**, in the same place. -/
theorem way_stays {k : List Fact} (sub : ∀ f ∈ h, f ∈ k) (one : OneName k) (once : SaysOnce F k) :
    ∀ n, (∀ i < n, next F (all_ h) (going F (all_ h) i) ≠ none) → going F (all_ k) n = going F (all_ h) n := by
  have up : ∀ r, all_ h r → all_ k r := fun r a => ⟨⟨sub _ a.1.1, a.1.2⟩, a.2⟩
  intro n
  induction n with
  | zero => exact fun _ => rfl
  | succ n ih =>
    intro all
    have e := ih fun i l => all i (Nat.lt_succ_of_lt l)
    have e' := e
    have nx := all n (Nat.lt_succ_self n)
    unfold going; rw [e]
    cases el : going F (all_ h) n with
    | nil => exact absurd el (going_ne n)
    | cons s l =>
      rw [el] at nx
      have same : Comes F (all_ k) (s :: l) = Comes F (all_ h) (s :: l) := by
        funext C x
        obtain ⟨t, et⟩ := Option.ne_none_iff_exists'.mp nx
        obtain ⟨D, _, c⟩ := next_some et
        have cD : ∀ {C x e}, Could F (all_ h) (s :: l) C x e → Could F (all_ k) (s :: l) C x e := fun c => ⟨c.1.imp (handed_up up _ _ _ _) (followed_up up _ _ _ _), c.2⟩
        have ⟨e0, c0, _⟩ := c
        -- Of one word alone the best is that one.
        have only : ∀ {T : Record → Prop}, (∀ C x e, Could F T (s :: l) C x e → C = D ∧ x = t.who) → (∃ e, Could F T (s :: l) D t.who e) → Best (Could F T (s :: l)) D t.who := fun {T} uni ex => by
          obtain ⟨B, y, b⟩ := best_ex ⟨_, _, ex⟩
          obtain ⟨rfl, rfl⟩ := uni B y b.choose b.choose_spec.1; exact b
        have uni : ∀ C x e, Could F (all_ k) (s :: l) C x e → C = D ∧ x = t.who := fun C x e z => one_could one once rfl ⟨n, e'.trans el⟩ z (cD c0)
        refine propext ⟨fun z => ?_, fun z => ?_⟩
        · obtain ⟨rfl, rfl⟩ := uni C x z.choose z.choose_spec.1; exact c
        · obtain ⟨rfl, rfl⟩ := uni C x z.choose (cD z.choose_spec.1); exact only uni ⟨e0, cD c0⟩
      unfold next; rw [same]
theorem stood_stays {k : List Fact} (sub : ∀ f ∈ h, f ∈ k) (one : OneName k) (once : SaysOnce F k) : stood F (all_ h) <:+ stood F (all_ k) ∧ ∀ C, Used F h C → Used F k C := by
  classical
  -- The number of steps until nobody comes any more.
  have ex : ∃ n, next F (all_ h) (going F (all_ h) n) = none ∧ ∀ i < n, next F (all_ h) (going F (all_ h) i) ≠ none := by
    have go : ∀ n, next F (all_ h) (going F (all_ h) n) = none → ∃ m, next F (all_ h) (going F (all_ h) m) = none ∧ ∀ i < m, next F (all_ h) (going F (all_ h) i) ≠ none := fun n => Nat.strongRecOn n fun n ih e => by
      by_cases q : ∃ i < n, next F (all_ h) (going F (all_ h) i) = none
      · obtain ⟨i, l, e⟩ := q; exact ih i l e
      · exact ⟨n, e, fun i l e => q ⟨i, l, e⟩⟩
    obtain ⟨n, e⟩ := comes_to_end (F := F) (few h); exact go n e
  obtain ⟨n, e, all⟩ := ex
  have es : stood F (all_ h) = going F (all_ h) n := by
    have ⟨st, _⟩ := ends_ (F := F) h
    obtain ⟨m, em⟩ := stood_going (F := F) (T := all_ h)
    rw [em] at st ⊢
    rcases Nat.le_total n m with l | l
    · obtain ⟨i, q⟩ := Nat.exists_eq_add_of_le l; rw [q, going_stuck e]
    · obtain ⟨i, q⟩ := Nat.exists_eq_add_of_le l; rw [q, going_stuck st]
  refine ⟨by rw [es, ← way_stays sub one once n all]; exact (ends_ k).2 n, fun C ⟨m, x, c⟩ => ?_⟩
  -- Whoever could come, came before that.
  have lt : m < n := Nat.lt_of_not_le fun l => by
    obtain ⟨i, q⟩ := Nat.exists_eq_add_of_le l
    rw [q, going_stuck e] at c; exact next_none.mp e C x c
  have em := way_stays sub one once m fun i l => all i (Nat.lt_trans l lt)
  have ⟨e0, c0, _⟩ := c
  have up : ∀ r, all_ h r → all_ k r := fun r a => ⟨⟨sub _ a.1.1, a.1.2⟩, a.2⟩
  have c1 : Could F (all_ k) (going F (all_ h) m) C x e0 := ⟨c0.1.imp (handed_up up _ _ _ _) (followed_up up _ _ _ _), c0.2⟩
  obtain ⟨B, y, b⟩ := best_ex ⟨_, _, _, c1⟩
  cases el : going F (all_ h) m with
  | nil => exact absurd el (going_ne m)
  | cons s l =>
    obtain ⟨rfl, rfl⟩ := one_could one once el ⟨m, em.trans rfl⟩ b.choose_spec.1 c1
    exact ⟨m, y, by rw [em]; exact b⟩
end Placed
end Ecrdt.One
