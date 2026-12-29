import Core
/-! What stands behind the interface for sealing has laws that do not contradict each other: one secret for each part, each sealer and each set of endings keeps them, for any lawful way of
    deciding. A real one has a tree of secrets, so that a change costs little (`docs/keys`). Nothing that decides whether a record counts asks for a secret. -/
namespace Ecrdt.One
def plain (a : Deciding) : Sealing := ⟨Part × Who × (Name → Prop), fun h me p => (p, me, Endings a h p), fun k w x => a.sealsTo k x.2.1 w x.1 ∧ x.2.2 = Endings a k x.1, fun _ _ => False⟩
theorem plain_lawful {a : Deciding} (law : a.Lawful) : (plain a).Lawful a where
  opens h k me w p s r := by
    have r_ := s
    have n := law.near (s.agree p)
    refine .own _ ⟨((law.nearby (s.agree p) w).2 me).mp r, ?_⟩
    funext m; refine propext (exists_congr fun s => exists_congr fun w => ?_)
    have had : ∀ l x, a.now (leftOut s l h) s.who p x ↔ a.now (leftOut s l k) s.who p x := fun l x =>
      ((law.near (p := p) (h := leftOut s l h) (k := leftOut s l k) fun f _ => by unfold leftOut; rw [List.mem_filter, List.mem_filter, r_ f]).2.2 s.who).2 x
    simp only [had]
    exact ⟨fun ⟨x, y, z⟩ => ⟨(n.1 s y).mp x, y, z⟩, fun ⟨x, y, z⟩ => ⟨(n.1 s y).mpr x, y, z⟩⟩
  shut group h me p none_ r := by
    cases r with
    | own _ x => obtain ⟨k, w, gw, _, e⟩ := x; exact none_ k w gw fun n => iff_of_eq (congrFun e n)
    | through _ _ _ w => exact w
end Ecrdt.One
