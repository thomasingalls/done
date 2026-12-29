import Core
/-! What stands behind the interface for sealing has laws that do not contradict each other: one secret for each part and each set of endings keeps them, for any lawful way of
    deciding. A real one has a tree of secrets, so that a change costs little (`docs/keys`). Nothing that decides whether a record counts asks for a secret. -/
namespace Ecrdt.One
def plain (a : Deciding) : Sealing := ⟨Part × (Name → Prop), fun h p => (p, Endings a h p), fun k w x => a.now k w x.1 .read ∧ x.2 = Endings a k x.1, fun _ _ => False⟩
theorem plain_lawful {a : Deciding} (law : a.Lawful) : (plain a).Lawful a where
  opens h k w p s r := by
    have n := law.near (s.agree p)
    refine .own _ ⟨((n.2.2 w).2 .read).mp r, ?_⟩
    funext m; refine propext (exists_congr fun s => exists_congr fun w => ?_)
    exact ⟨fun ⟨x, y, z⟩ => ⟨(n.1 s y).mp x, y, z⟩, fun ⟨x, y, z⟩ => ⟨(n.1 s y).mpr x, y, z⟩⟩
  shut group h p none_ r := by
    cases r with
    | own _ x => obtain ⟨k, w, gw, _, e⟩ := x; exact none_ k w gw fun n => iff_of_eq (congrFun e n)
    | through _ _ _ w => exact w
end Ecrdt.One
