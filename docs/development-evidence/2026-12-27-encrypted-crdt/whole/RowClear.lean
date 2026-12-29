import Telling1
import Together
import Clear
/-! **What people can do about a quarrel, and what goes on meanwhile, with everything of this layer in front.** `Telling1` shows that any step which puts evidence aside loses nothing of `Deciding.Clear`, and that ranks keep it, and `../equal/Clear` that equal managers do. Here are the others: managers who raise a bound, two who settle, people who came by an invitation, and ranks whose first place changes hands. So
    all that a screen says about people holds for the whole row (`standing_clear`, `standingEqual_clear`). -/
namespace Ecrdt.One

/-! ## A step that changes nothing about who may do what -/
section
variable {a b : Deciding} {h : List Fact} {p : Part}
/-- Whatever was written in front was written as it should be behind as well. -/
theorem written_as (pr : ∀ {h s x}, b.Proper h s x → a.Proper h s x) (sa : b.saidIn = a.saidIn) {ts : List Draft} {vs : List Record} (w : b.Written p h ts vs) : a.Written p h ts vs := by
  induction w with
  | none => exact .none
  | more t s ts vs _ who at_ e x ih => exact .more t s ts vs ih who (sa ▸ at_) e (pr x)
theorem raising_clear (C : a.Clear) : (raising a).Clear where
  placed o := (C.placed o).imp had_raise.mpr id
  keeps := C.keeps
  manned := C.manned
  said_near := C.said_near
  cites_near := C.cites_near
  decides ti n no oth en bt := have ⟨ts, each, so⟩ := C.decides ti n no oth en bt
    ⟨ts, each, fun vs w => so vs (written_as (a := a) (b := raising a) (fun pr => ⟨pr.here, pr.signs, pr.cites, pr.hears, pr.itself, pr.new⟩) rfl w)⟩
  together ti ne bt := have ⟨ts, each, so⟩ := C.together ti ne bt
    ⟨ts, each, fun vs w => so vs (written_as (a := a) (b := raising a) (fun pr => ⟨pr.here, pr.signs, pr.cites, pr.hears, pr.itself, pr.new⟩) rfl w)⟩
  meanwhile ti op e lo near pr := C.meanwhile ti op e lo near ⟨pr.here, pr.signs, pr.cites, pr.hears, pr.itself, pr.new⟩
  goes_on ti un ne bs bt ps pt rs rt := C.goes_on ti un ne bs bt ps pt ⟨rs.here, rs.signs, rs.cites, rs.hears, rs.itself, rs.new⟩ ⟨rt.here, rt.signs, rt.cites, rt.hears, rt.itself, rt.new⟩
  because ti un ne bs bt ps pt rs rt := C.because ti un ne bs bt ps pt ⟨rs.here, rs.signs, rs.cites, rs.hears, rs.itself, rs.new⟩ ⟨rt.here, rt.signs, rt.cites, rt.hears, rt.itself, rt.new⟩
theorem two_clear (named : List Who) (C : a.Clear) : (twoSettle named a).Clear where
  placed o := (C.placed o).imp had_two.mpr id
  keeps := C.keeps
  manned := C.manned
  said_near := C.said_near
  cites_near := C.cites_near
  decides ti n no oth en bt := have ⟨ts, each, so⟩ := C.decides ti n no oth en bt
    ⟨ts, each, fun vs w => so vs (written_as (a := a) (b := twoSettle named a) (fun pr => ⟨pr.here, pr.signs, pr.cites, pr.hears, pr.itself, pr.new⟩) rfl w)⟩
  together ti ne bt := have ⟨ts, each, so⟩ := C.together ti ne bt
    ⟨ts, each, fun vs w => so vs (written_as (a := a) (b := twoSettle named a) (fun pr => ⟨pr.here, pr.signs, pr.cites, pr.hears, pr.itself, pr.new⟩) rfl w)⟩
  meanwhile ti op e lo near pr := C.meanwhile ti op e lo near ⟨pr.here, pr.signs, pr.cites, pr.hears, pr.itself, pr.new⟩
  goes_on ti un ne bs bt ps pt rs rt := C.goes_on ti un ne bs bt ps pt ⟨rs.here, rs.signs, rs.cites, rs.hears, rs.itself, rs.new⟩ ⟨rt.here, rt.signs, rt.cites, rt.hears, rt.itself, rt.new⟩
  because ti un ne bs bt ps pt rs rt := C.because ti un ne bs bt ps pt ⟨rs.here, rs.signs, rs.cites, rs.hears, rs.itself, rs.new⟩ ⟨rt.here, rt.signs, rt.cites, rt.hears, rt.itself, rt.new⟩

/-! ## People who came by an invitation -/

/-- Nobody is in by an invitation of whom nobody said so. -/
theorem in_named {w : Who} {x : Right} (i : (desk a h p).InBy w x) : ∃ r u, Here h r ∧ r.body = .says (.admit u w) := by
  obtain ⟨s, ⟨_, _, ⟨at_, _⟩, ⟨_, _, u, _, _, _, bs⟩, _⟩, _⟩ := i
  exact ⟨s, _, at_.1, bs⟩
theorem in_plain {w : Who} {x : Right} (i : (desk a h p).InBy w x) : x ≠ .manage := fun e => by subst e; exact nomatch i.guest
/-- Who manages is not a matter of invitations. -/
theorem entries_manage {w : Who} : (entries a).now h w p .manage ↔ a.now h w p .manage := or_iff_left fun i => in_plain i rfl
theorem entries_open {w : Who} : (entries a).open_ h w p .manage ↔ a.open_ h w p .manage := and_iff_left fun i => in_plain i rfl
theorem entries_named {w : Who} {x : Right} (n : x = .manage ∨ ByName h w) : ((entries a).now h w p x ↔ a.now h w p x) ∧ ((entries a).open_ h w p x ↔ a.open_ h w p x) := by
  have no : ¬ (desk a h p).InBy w x := fun i => n.elim (in_plain i) fun n => let ⟨r, u, hr, b⟩ := in_named i; n r u hr b
  exact ⟨or_iff_left no, and_iff_left no⟩
theorem entries_these {X : List Who} : (entries a).Reached h p (.these X) ↔ a.Reached h p (.these X) :=
  forall_congr' fun _ => and_congr (not_congr entries_open) (iff_congr entries_manage .rfl)
theorem entries_calm : (entries a).Undisputed h p ↔ a.Undisputed h p := and_congr (forall_congr' fun _ => not_congr entries_open) .rfl
theorem entries_between {X : List Who} : (entries a).Between h p X ↔ a.Between h p X := by unfold Deciding.Between; simp only [entries_manage, entries_open]; exact .rfl
theorem entries_clear (L : a.Lawful) (C : a.Clear) : (entries a).Clear where
  placed o := (C.placed o.1).imp entries_had.mpr id
  keeps := C.keeps
  manned := have ⟨v, n⟩ := C.manned; ⟨v, .inl n⟩
  said_near := C.said_near
  cites_near {p h k} g w x n := by
    classical
    show n ∈ _ ++ _ ↔ n ∈ _ ++ _
    rw [List.mem_append, List.mem_append]
    have one : ∀ {h k : List Fact}, Agree p h k → n ∈ (h.filterMap fun | .record s => if (desk a h p).Enters w x s then some s.name else none | _ => none) → n ∈ (k.filterMap fun | .record s => if (desk a k p).Enters w x s then some s.name else none | _ => none) := fun {h k} g m => by
      obtain ⟨f, mf, z⟩ := List.mem_filterMap.mp m
      cases f with
      | record r =>
        dsimp only at z; split at z
        · rename_i c; cases z
          have c' := c; rw [desk_near L (fun p => C.said_near p .manage) g] at c'
          obtain ⟨_, _, ⟨at_, _⟩, _⟩ := c'
          exact List.mem_filterMap.mpr ⟨.record r, at_.1.1, ite_eq_left (by rw [← desk_near L (fun p => C.said_near p .manage) g]; exact c)⟩
        · cases z
      | _ => cases z
    exact or_congr (C.cites_near g w x n) ⟨one g, one fun f i => (g f i).symm⟩
  decides ti n no oth en bt := by
    have ⟨ts, each, so⟩ := C.decides ti (entries_manage.mp n) (fun o => no (entries_open.mpr o)) ⟨oth.1, fun d m => ⟨entries_manage.mp (oth.2 d m).1, fun o => (oth.2 d m).2 (entries_open.mpr o)⟩⟩
      (en.imp id fun f v o => f v (o.imp entries_manage.mpr entries_open.mpr)) (entries_between.mp bt)
    exact ⟨ts, each, fun vs w => entries_these.mpr (so vs (written_as entries_proper rfl w))⟩
  together ti ne bt := by
    have ⟨ts, each, so⟩ := C.together ti ne (entries_between.mp bt)
    exact ⟨ts, fun t m => ⟨(each t m).1.imp entries_manage.mpr entries_open.mpr, (each t m).2⟩, fun vs w => entries_these.mpr (so vs (written_as entries_proper rfl w))⟩
  meanwhile {h s y p v x w} ti op b lo near pr nv self name only no ne := by
    have ⟨e1, e2⟩ := entries_named (a := a) (h := .record s :: h) (p := p) name
    have ⟨f1, f2⟩ := entries_named (a := a) (h := h) (p := p) (name.imp id fun f r u hr => f r u ⟨.tail _ hr.1, hr.2⟩)
    exact e2.mpr (C.meanwhile ti (entries_open.mp op) b lo near (entries_proper pr) nv self name only (fun o => no (f2.mpr o)) fun z => ne (e1.trans (z.trans f1.symm)))
  goes_on {h s t p l m v x} ti un ne bs bt ps pt rs rt n1 n2 es et name n := by
    have f1 := (entries_named (a := a) (h := h) (p := p) name).1
    exact .inl (C.goes_on ti (entries_calm.mp un) ne bs bt ps pt (entries_proper rs) (entries_proper rt) n1 n2 es et name (f1.mp n))
  because ti un ne bs bt ps pt rs rt n1 n2 nn es et := by
    have ⟨a1, a2, a3, a4, a5, a6, a7, a8, v, o, z⟩ := C.because ti (entries_calm.mp un) ne bs bt ps pt (entries_proper rs) (entries_proper rt) n1 n2 nn es et
    exact ⟨a1, a2, a3, a4, a5, a6, a7, a8, v, entries_open.mpr o, z.imp (fun z o => z (entries_open.mp o)) fun z o => z (entries_open.mp o)⟩
end

/-! ## Ranks whose first place changes hands -/

theorem placed_clear (F : Founding) (g : Grouping) : (Placed.placed F g).Clear where
  placed := False.elim
  keeps _ _ _ := trivial
  manned {h p} := by
    obtain ⟨s, _, e, _⟩ := Placed.now_first (F := F) h p
    exact ⟨s.who, .inr ⟨nofun, .inl ⟨0, e, .inr fun _ d _ _ l => absurd l (Nat.not_lt_zero _)⟩⟩⟩
  said_near _ _ := .inl rfl
  cites_near {p h k} ag w x n := by
    classical
    have l := Placed.line_near (F := F) ag; have t : At h p = At k p := ag.at_ (.inl rfl); have s : Placed.all_ h = Placed.all_ k := ag.at_ (.inr rfl)
    have one : ∀ {h k : List Fact}, Placed.line F h p = Placed.line F k p → At h p = At k p → n ∈ (h.filterMap fun | .record r => if ∃ q, g.of x = some q ∧ Placed.Stands (Placed.line F h p) g (Placed.Counts (Placed.line F h p) g (At h p)) w q none r then some r.name else none | _ => none) →
        n ∈ (k.filterMap fun | .record r => if ∃ q, g.of x = some q ∧ Placed.Stands (Placed.line F k p) g (Placed.Counts (Placed.line F k p) g (At k p)) w q none r then some r.name else none | _ => none) := fun {h k} l t m => by
      obtain ⟨f, mf, z⟩ := List.mem_filterMap.mp m
      cases f with
      | record r =>
        dsimp only at z; split at z
        · rename_i c; cases z
          rw [l, t] at c
          obtain ⟨q, eq, st⟩ := c
          exact List.mem_filterMap.mpr ⟨.record r, st.1.here.1.1, ite_eq_left ⟨q, eq, st⟩⟩
        · cases z
      | _ => cases z
    show n ∈ _ ++ _ ↔ n ∈ _ ++ _
    rw [List.mem_append, List.mem_append, s]
    exact or_congr .rfl ⟨one l t, one l.symm t.symm⟩
  decides _ _ _ _ _ b := ⟨[], ⟨fun _ m => (nomatch m), fun vs w => by cases w; exact fun v => ⟨id, fun n => b.1 v n id, fun m => (b.2.1 v m).resolve_right id⟩⟩⟩
  together _ _ b := ⟨[], ⟨fun _ m => (nomatch m), fun vs w => by cases w; exact fun v => ⟨id, fun n => b.1 v n id, fun m => (b.2.1 v m).resolve_right id⟩⟩⟩
  meanwhile _ o := o.elim
  goes_on _ _ _ bs bt _ _ rs rt _ _ es et _ _ := (Placed.no_cross rs rt bs bt es et).elim
  because _ _ _ bs bt _ _ rs rt _ _ _ es et := (Placed.no_cross rs rt bs bt es et).elim

/-! ## The whole row -/

theorem standing_clear (F : Founding) (g : Grouping) : (standing F g).Clear := two_clear _ (raising_clear (entries_clear (Placed.placed_ground F g).lawful (placed_clear F g)))
theorem plainEqual_clear (named : List Who) (c : Equals.Choice) : (plainEqual named c).Clear := two_clear _ (raising_clear (entries_clear (Equals.equal_ground c).lawful (Equals.equal_clear c)))
theorem standingEqual_clear (named : List Who) (c : Equals.Choice) : (standingEqual named c).Clear := sieve_clear noHands_good (plainEqual_inner named c) (plainEqual_clear named c)
end Ecrdt.One
