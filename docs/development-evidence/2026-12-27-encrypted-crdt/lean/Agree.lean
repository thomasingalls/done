import Managers
import Force
/-! `Managers` and `Meaning` say the same where they speak of the same thing: one part, the right to manage it, and one height for each person. There each person has
    a rank that never changes. Here a permission says how far down it puts somebody, and a rule how far down its maker stands. -/
namespace Ecrdt.Agree

/-- A rule of the small world, as one of the whole library. -/
def big (rank : Nat → Nat) (r : Managers.Rule) : Rule :=
  { name := r.name, by_ := r.by_, permits := [r.under], level := rank r.by_, who := r.who, kind := .manage, allow := r.allow, seat := rank r.who, known := r.known,
      heard := r.heard }
def world (rank : Nat → Nat) (h : List Managers.Rule) : List Fact := h.map fun r => .rule (big rank r)
/-- Only the founder stands first, and no rule names one that is not older. -/
structure Sound (rank : Nat → Nat) (h : List Managers.Rule) : Prop where
  first : ∀ w, rank w = 0 ↔ w = founder
  names : ∀ r ∈ h, ∀ n ∈ r.under :: r.heard, n < r.name
/-- It lets somebody in who stands below its maker, or it ends a right. -/
def Down (rank : Nat → Nat) (r : Managers.Rule) : Prop := r.allow = true → rank r.by_ < rank r.who

section
variable {rank : Nat → Nat} {h : List Managers.Rule}
theorem ruled {q : Rule} : Ruled (world rank h) q ↔ ∃ r ∈ h, q = big rank r := by
  unfold Ruled world; rw [List.mem_map]
  exact ⟨fun ⟨⟨r, m, e⟩, _⟩ => ⟨r, m, by cases e; rfl⟩, fun ⟨r, m, e⟩ => ⟨⟨r, m, by rw [e]⟩, by rw [e]; rfl⟩⟩
theorem on_ (s : Sound rank h) {r} (m : r ∈ h) (d : Down rank r) : (big rank r).On 0 := ⟨rfl, s.names r m, (s.first _).mpr, d⟩
theorem over {r d : Managers.Rule} : Over (big rank r) (big rank d) ↔ Managers.Lifts rank r d :=
  and_congr_right fun _ => ⟨And.right, fun q => ⟨q.elim (fun e => Nat.le_of_eq (congrArg rank e)) Nat.le_of_lt, q⟩⟩
/-- What it is for a permission to hold is the same in both, if the same rules from above that place count. -/
theorem holds (s : Sound rank h) {w : Nat} (same : ∀ q ∈ h, rank q.by_ < rank w → Down rank q → (Counts (world rank h) (big rank q) ↔ Managers.Counts rank h q)) {n a} :
    Stands (world rank h) w 0 .manage n a ↔ ∃ x, a = big rank x ∧ Managers.Gives rank h w x ∧ Covers a n ∧ Managers.Counts rank h x ∧
      ∃ b, (b = x ∨ CitedBy a n ∧ b.name ∈ x.heard ∧ Managers.Gives rank h w b ∧ Managers.Counts rank h b) ∧
        ∀ d, Managers.Ends rank h w d → Managers.Counts rank h d → Managers.Past rank x b d ∨ (∃ c, n = some c ∧ c.act ∈ d.known) ∨ Managers.Replaced rank h w d := by
  have gives : ∀ {x : Managers.Rule}, Counts (world rank h) (big rank x) → x.allow = true → x.who = w → Managers.Gives rank h w x ∧ Managers.Counts rank h x :=
      fun {x} c al wh => by
    obtain ⟨y, m, e⟩ := ruled.mp c.here
    have lt : rank x.by_ < rank x.who := c.is.2.2.2 al
    have : y.allow = x.allow ∧ y.who = x.who ∧ y.by_ = x.by_ ∧ y = x := by
      cases x; cases y; simp only [big, Rule.mk.injEq, List.cons.injEq] at e; simp_all
    rw [this.2.2.2] at m
    exact ⟨⟨m, al, wh, wh ▸ lt⟩, (same x m (wh ▸ lt) fun _ => lt).mp c⟩
  have back : ∀ {x}, Managers.Gives rank h w x → Managers.Counts rank h x → Counts (world rank h) (big rank x) ∧ About (big rank x) w 0 .manage := fun g c =>
    have d : Down rank _ := fun _ => g.2.2.1.symm ▸ g.2.2.2
    ⟨(same _ g.1 g.2.2.2 d).mpr c, on_ s g.1 d, g.2.2.1, rfl⟩
  have down : ∀ {d : Managers.Rule}, d.allow = false → Down rank d := fun e al => by rw [e] at al; cases al
  have ends : ∀ {d}, Managers.Ends rank h w d → (Counts (world rank h) (big rank d) ↔ Managers.Counts rank h d) := fun e => same _ e.1 e.2.2.2 (down e.2.1)
  have about_ : ∀ {d}, Managers.Ends rank h w d → About (big rank d) w 0 .manage := fun e => ⟨on_ s e.1 (down e.2.1), e.2.2.1, rfl⟩
  constructor
  · rintro ⟨ca, ab, al, cv, b, tb, all⟩
    obtain ⟨x, _, rfl⟩ := ruled.mp ca.here
    have ⟨gx, cx⟩ := gives ca al ab.2.1
    have : ∃ y, b = big rank y ∧ (y = x ∨ CitedBy (big rank x) n ∧ y.name ∈ x.heard ∧ Managers.Gives rank h w y ∧ Managers.Counts rank h y) := by
      rcases tb with rfl | ⟨ci, cb, g⟩
      · exact ⟨x, rfl, .inl rfl⟩
      · obtain ⟨y, _, rfl⟩ := ruled.mp cb.here
        exact ⟨y, rfl, .inr ⟨ci, g.1, gives cb g.2.2.1 (g.2.1.2.1.trans ab.2.1)⟩⟩
    obtain ⟨y, rfl, ty⟩ := this
    refine ⟨x, rfl, gx, cv, cx, y, ty, fun d e cd => ?_⟩
    refine Classical.byContradiction fun no => no (.inr (.inl (all _ ⟨(ends e).mpr cd, about_ e, e.2.1, fun c cc abc alc ov => no (.inr (.inr ?_))⟩
      ⟨by show rank d.by_ < rank x.who; rw [gx.2.2.1]; exact e.2.2.2, fun ⟨m, o⟩ => no (.inl ⟨m, o.imp over.mp over.mp⟩)⟩)))
    obtain ⟨c, m, rfl⟩ := ruled.mp cc.here
    have ec : Managers.Ends rank h w c := ⟨m, alc, abc.2.1, Nat.lt_of_le_of_lt ov.2.1 e.2.2.2⟩
    exact ⟨c, ec, over.mp ov, (ends ec).mp cc⟩
  · rintro ⟨x, rfl, gx, cv, cx, y, ty, all⟩
    have ⟨ca, ab⟩ := back gx cx
    have go : ∀ {z}, z.name ∈ x.heard → Managers.Gives rank h w z → Managers.Counts rank h z → Counts (world rank h) (big rank z) ∧ (big rank x).GoesOn
        (big rank z) := fun m g c =>
      have ⟨cb, abb⟩ := back g c
      ⟨cb, m, by rw [show (big rank x).who = w from ab.2.1]; exact abb, g.2.1, Nat.le_of_eq (congrArg rank (g.2.2.1.trans gx.2.2.1.symm)), nofun⟩
    refine ⟨ca, ab, gx.2.1, cv, big rank y, ty.imp (congrArg _) fun ⟨ci, m, g, c⟩ => ⟨ci, go m g c⟩, fun d en re => ?_⟩
    obtain ⟨d, m, rfl⟩ := ruled.mp en.1.here
    have e : Managers.Ends rank h w d := ⟨m, en.2.2.1, en.2.1.2.1, by rw [← gx.2.2.1]; exact re.1⟩
    rcases all d e ((ends e).mp en.1) with p | l | ⟨c, ec, lf, cc⟩
    · exact absurd ⟨p.1, p.2.imp over.mpr over.mpr⟩ re.2
    · exact l
    · exact absurd (over.mpr lf) (en.2.2.2 _ ((ends ec).mpr cc) (about_ ec) ec.2.1)
/-- The same rules count. -/
theorem same_rules (s : Sound rank h) : ∀ r ∈ h, Down rank r → (Counts (world rank h) (big rank r) ↔ Managers.Counts rank h r) := by
  refine Managers.byRank (rank := rank) fun r ih m d => ?_
  rw [counts_iff, Managers.Counts]
  refine (and_iff_right ⟨ruled.mpr ⟨r, m, rfl⟩, on_ s m d⟩).trans (or_congr (s.first r.by_).symm ?_)
  refine (exists_congr fun a => and_congr_left fun _ => holds s fun q mq lt d => ih q lt mq d).trans ?_
  constructor
  · rintro ⟨_, ⟨x, rfl, g, cv, c, b, tb, all⟩, _⟩
    refine ⟨x, g, (cv _ rfl).imp List.mem_singleton.mp id, c, b, tb.imp id fun ⟨ci, m, g, c⟩ => ⟨List.mem_singleton.mp (ci _ rfl), m, g, c⟩, fun d e c => ?_⟩
    exact (all d e c).imp id (Or.imp (fun ⟨_, e, m⟩ => by cases e; exact m) fun ⟨c, e, l, cc⟩ => ⟨c, e, l, cc⟩)
  · rintro ⟨x, g, cv, c, b, tb, all⟩
    refine ⟨_, ⟨x, rfl, g, fun _ e => by cases e; exact cv.imp List.mem_singleton.mpr id, c, b, tb.imp id fun ⟨ci, m, g, c⟩ => ⟨fun _ e => by cases e; exact List.mem_singleton.mpr ci, m, g, c⟩,
      fun d e c => ?_⟩, Nat.le_of_eq (congrArg rank g.2.2.1), nofun⟩
    exact (all d e c).imp id (Or.imp (fun m => ⟨_, rfl, m⟩) fun ⟨c, e, l, cc⟩ => ⟨c, e, l, cc⟩)
/-- **And the same people are in.** -/
theorem same_people (s : Sound rank h) (w : Nat) : Allowed (world rank h) w 0 .manage none ↔ Managers.isIn rank h w := by
  refine or_congr (s.first w).symm ((exists_congr fun a => holds s fun q mq _ d => same_rules s q mq d).trans ?_)
  constructor
  · rintro ⟨_, x, rfl, g, _, c, b, tb, all⟩
    exact ⟨x, g, c, b, tb.imp id And.right, fun d e c => (all d e c).imp id fun q => q.elim (fun ⟨_, e, _⟩ => by cases e) id⟩
  · rintro ⟨x, g, c, b, tb, all⟩
    exact ⟨_, x, rfl, g, nofun, c, b, tb.imp id fun q => ⟨nofun, q⟩, fun d e c => (all d e c).imp id .inr⟩
end
end Ecrdt.Agree
