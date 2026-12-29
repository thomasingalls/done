import Ranked
/-! **What a device writes about rights has the force that it should have, where managers stand in ranks** (`Deciding.Writes`). Then the three lines that speak of ranks themselves and of no library:
    RIGHTS-12, RIGHTS-13 and RIGHTS-39. -/
namespace Ecrdt.One
open Ranks
/-- Whoever had a right by the words of one way of deciding had it by those of another that names the same people at the beginning, and says of as many rights that they go together. -/
theorem had_to {a b : Deciding} (first : ∀ w ∈ a.first, w ∈ b.first) (joint : ∀ x y, a.joint x y → b.joint x y) {h : List Fact}
    (heir : ∀ {p w}, a.Heir h p w → b.Heir h p w) (took : ∀ {s}, a.TookOver h s → b.TookOver h s) {w : Who} {x : Right} (y : a.Had h w x) : b.Had h w x := by
  induction y with
  | first w x is => exact .first w x (first w is)
  | manages w x _ ih => exact .manages w x ih
  | given s w x v hs bv is _ _ t ih =>
    have car : ∀ {y x}, a.Carries y x → b.Carries y x := fun c => c.imp id (Or.imp id (joint _ _))
    obtain ⟨v', bv', z⟩ := is
    refine .given s w x v hs bv ⟨v', bv', ?_⟩ t ih
    cases v' <;> first | exact z | exact ⟨z.1, car z.2⟩ | exact ⟨z.1, z.2.imp fun _ => heir⟩ | exact ⟨z.1, car z.2.1, took z.2.2⟩ | (obtain ⟨u, y, m, k⟩ := z; exact ⟨u, y, m, car k⟩)
variable {g : Grouping} {T : Record → Prop}

/-! ## One permission more, that nobody has heard of yet -/

/-- What stands by another permission goes on standing, unless that one had heard of the new one. -/
theorem Ranks.stands_but {ok ok' : Record → Prop} {s a : Record} {w k n} (gs : gives s = true) (same : ∀ q, height q < seat a → About g q w k → q ≠ s → (ok q ↔ ok' q)) (ne : a ≠ s)
    (deaf : s.name ∉ a.heard) (x : Stands g ok w k n a) : Stands g ok' w k n a := by
  obtain ⟨ha, ab, al, cv, b, tb, all⟩ := x
  have no : ∀ {q}, gives q = false → q ≠ s := fun e f => by rw [f, gs] at e; cases e
  refine ⟨(same a (lower ab al) ab ne).mp ha, ab, al, cv, b, tb.imp id fun ⟨c, hb, go⟩ => ⟨c, (same b (goesOn_lower ab go) (go.about ab) fun e => deaf (e ▸ go.1)).mp hb, go⟩, fun d hd re => all d ?_ re⟩
  exact ⟨(same d re.1 hd.2.1 (no hd.2.2.1)).mpr hd.1, hd.2.1, hd.2.2.1, fun c hc abc alc ov => hd.2.2.2 c ((same c (Nat.lt_of_le_of_lt ov.2.1 re.1) abc (no alc)).mp hc) abc alc ov⟩
section
variable {s : Record} (gs : gives s = true) (deaf : ∀ r, T r → s.name ∉ r.under ++ r.heard) (new : ¬ T s)
include gs deaf new
/-- **A new permission changes nothing for any other word**, unless it is one to manage and takes in words. -/
theorem Ranks.new_permission (takes : known s = [] ∨ ∀ w, ¬ About g s w .manage) : ∀ q, q ≠ s → (Counts g (more s T) q ↔ Counts g T q) := by
  refine byHeight fun q ih ne => ?_
  rw [counts_iff, counts_iff, more_but ne]
  refine and_congr_right fun here => or_congr .rfl (exists_congr fun a => and_congr_left fun wi => ?_)
  have ds := deaf q here.1
  have near : ∀ x, height x < seat a → About g x q.who .manage → x ≠ s → (Counts g (more s T) x ↔ Counts g T x) := fun x l _ => ih x (Nat.lt_of_lt_of_le l wi.1)
  constructor <;> intro st
  · have na : a ≠ s := fun e => by
      subst e
      rcases takes with z | z
      · exact (st.2.2.2.1 q rfl).elim (fun m => ds (List.mem_append_left _ m)) fun m => by rw [z] at m; cases m
      · exact z _ st.2.1
    exact stands_but gs near na (fun m => deaf a ((more_but na).mp st.1.here) (List.mem_append_right _ m)) st
  · exact stands_but gs (fun x l ab n => (near x l ab n).symm) (fun e => new (e ▸ st.1.here)) (fun m => deaf a st.1.here (List.mem_append_right _ m)) st
theorem Ranks.new_has (takes : known s = [] ∨ ∀ w, ¬ About g s w .manage) {w c y} (nc : s.name ∉ c.under) (nt : c.name ∉ known s) : Has g (more s T) w (some c) y ↔ Has g T w (some c) y := by
  have same := new_permission (g := g) gs deaf new takes
  refine or_congr .rfl (exists_congr fun k => and_congr_right fun _ => exists_congr fun a => and_congr_left fun _ => ?_)
  constructor <;> intro st
  · have na : a ≠ s := fun e => by subst e; exact (st.2.2.2.1 c rfl).elim nc nt
    exact stands_but gs (fun x _ _ => same x) na (fun m => deaf a ((more_but na).mp st.1.here) (List.mem_append_right _ m)) st
  · exact stands_but gs (fun x _ _ n => (same x n).symm) (fun e => new (e ▸ st.1.here)) (fun m => deaf a st.1.here (List.mem_append_right _ m)) st
end

/-! ## One ending more, that lists just what is due -/

/-- A word that is not about managing changes nothing for any other. -/
theorem Ranks.others_count {s : Record} (no : ∀ w, ¬ About g s w .manage) : ∀ q, q ≠ s → (Counts g (more s T) q ↔ Counts g T q) := by
  refine byHeight fun q ih ne => ?_
  rw [counts_iff, counts_iff, more_but ne]
  exact and_congr_right fun _ => or_congr .rfl (exists_congr fun a => and_congr_left fun wi => stands_same fun x l ab => ih x (Nat.lt_of_lt_of_le l wi.1) fun e => no _ (e ▸ ab))
/-- An ending that nobody has heard of has no other in its place, and no permission gets past it that was here. -/
theorem Ranks.new_ending {s : Record} {w k} (c : Counts g (more s T) s) (ab : About g s w k) (al : gives s = false) (deaf : ∀ r, T r → s.name ∉ r.under ++ r.heard) :
    Ending g (Counts g (more s T)) w k s := ⟨c, ab, al, fun q hq _ _ ov => by
  rcases hq.here with e | m
  · subst e; exact ab.2.1 (List.mem_append_right _ ov.1)
  · exact deaf q m (List.mem_append_right _ ov.1)⟩
theorem Ranks.stands_or_barred {w k n r} (hr : Counts g T r) (ab : About g r w k) (al : gives r = true) (cv : Covers r n) (no : ¬ Barred g T w k n) : Stands g (Counts g T) w k n r :=
  ⟨hr, ab, al, cv, r, .inl rfl, fun d hd _ => Classical.byContradiction fun c => no (.inl ⟨⟨d, hd, fun m hm inn => c ⟨m, hm, inn⟩⟩, .inl (.inr ⟨r, hr, ab, al, cv⟩)⟩)⟩
/-- What stands by a permission with the new ending stood by it before, or it is on the list, and an ending that was here had shut it out. -/
theorem Ranks.let_stand {s : Record} {w k c a} (ab : About g s w k) (al : gives s = false) (deaf : ∀ r, T r → s.name ∉ r.under ++ r.heard) (new : ¬ T s)
    (cn : ∀ q, q ≠ s → (Counts g (more s T) q ↔ Counts g T q)) (st : Stands g (Counts g (more s T)) w k (some c) a) :
    Stands g (Counts g T) w k (some c) a ∨ c.name ∈ known s ∧ Counts g T a := by
  have na : a ≠ s := fun e => by have := st.2.2.1; rw [e, al] at this; cases this
  by_cases h : height s < seat a ∧ Counts g (more s T) s
  · obtain ⟨b, _, all⟩ := st.2.2.2.2
    obtain ⟨_, e, m⟩ := all s (new_ending h.2 ab al deaf) ⟨h.1, fun q => deaf a ((more_but na).mp st.1.here) (List.mem_append_right _ q.1)⟩
    cases e; exact .inr ⟨m, (cn a na).mp st.1⟩
  · refine .inl (stands_near (fun q l _ => ?_) st)
    by_cases e : q = s
    · subst e; exact iff_of_false (fun c => h ⟨l, c⟩) fun c => new c.here
    · exact cn q e
/-- What stood goes on standing if it is on the list. -/
theorem Ranks.let_go {s : Record} {w k c a} (al : gives s = false) (new : ¬ T s) (cn : ∀ q, q ≠ s → (Counts g (more s T) q ↔ Counts g T q))
    (li : c.name ∈ known s) (st : Stands g (Counts g T) w k (some c) a) : Stands g (Counts g (more s T)) w k (some c) a := by
  obtain ⟨ha, ab, al', cv, b, tb, all⟩ := st
  have old : ∀ {q}, Counts g T q → Counts g (more s T) q := fun {q} c => (cn q fun e => new (e ▸ c.here)).mpr c
  refine ⟨old ha, ab, al', cv, b, tb.imp id fun ⟨x, hb, go⟩ => ⟨x, old hb, go⟩, fun d en re => ?_⟩
  by_cases e : d = s
  · subst e; exact ⟨c, rfl, li⟩
  · exact all d ⟨(cn d e).mp en.1, en.2.1, en.2.2.1, fun c' hc' abc alc ov => en.2.2.2 c' (old hc') abc alc ov⟩ re
/-- **An ending that lists the words that count and what all endings before it honour leaves every other word as it was.** -/
theorem Ranks.dismissed {s : Record} {w k} (ab : About g s w k) (al : gives s = false) (deaf : ∀ r, T r → s.name ∉ r.under ++ r.heard) (new : ¬ T s)
    (lists : k = .manage → ∀ q, T q → q.who = w → (∃ v j, About g q v j) →
      (Counts g T q → q.name ∈ known s) ∧ (q.name ∈ known s → Counts g T q ∨ ∀ d, Ending g (Counts g T) w k d → q.name ∈ known d)) :
    ∀ q, q ≠ s → (Counts g (more s T) q ↔ Counts g T q) := by
  by_cases km : k = .manage
  case neg => exact others_count fun v a => km (ab.one a).2
  subst km
  by_cases cs : Counts g (more s T) s
  case neg => exact fun q _ => idle cs q
  refine byHeight fun q ih ne => ?_
  rw [counts_iff, counts_iff, more_but ne]
  refine and_congr_right fun here => ?_
  by_cases f : q.who = 0
  · exact iff_of_true (.inl f) (.inl f)
  refine or_congr .rfl ?_
  by_cases wq : w = q.who
  case neg =>
    exact exists_congr fun a => and_congr_left fun wi => stands_same fun x l abx => ih x (Nat.lt_of_lt_of_le l wi.1) fun e => wq (ab.one (e ▸ abx)).1
  subst wq
  have ⟨l1, l2⟩ := lists rfl q here.1 rfl here.2
  have gives_ : ∀ {x}, gives x = true → x ≠ s := fun a e => by rw [e, al] at a; cases a
  have below : ∀ {a x}, Within q a → height x < seat a → height x < height q := fun wi lt => Nat.lt_of_lt_of_le lt wi.1
  constructor
  · rintro ⟨a, ⟨ha, aba, ala, cv, b, tb, all⟩, wi⟩
    refine Classical.byContradiction fun no => ?_
    have nq : ¬ Counts g T q := fun c => no ((counts_iff.mp c).2.resolve_left f)
    refine no ⟨a, ⟨(ih a (below wi (lower aba ala)) (gives_ ala)).mp ha, aba, ala, cv, b, tb.imp id fun ⟨c, hb, go⟩ =>
      ⟨c, (ih b (below wi (goesOn_lower aba go)) (gives_ go.2.2.1)).mp hb, go⟩, fun c en re => ?_⟩, wi⟩
    have hc := (ih c (below wi re.1) fun e => new (e ▸ en.1.here)).mpr en.1
    by_cases x : ∃ c', Counts g (more s T) c' ∧ About g c' q.who .manage ∧ gives c' = false ∧ Lifts c' c
    case neg => exact all c ⟨hc, en.2.1, en.2.2.1, fun c' hc' abc alc ov => x ⟨c', hc', abc, alc, ov⟩⟩ re
    obtain ⟨c', hc', abc, alc, ov⟩ := x
    have e : c' = s := Classical.byContradiction fun ne => en.2.2.2 c' ((ih c' (Nat.lt_of_le_of_lt ov.2.1 (below wi re.1)) ne).mp hc') abc alc ov
    subst e
    -- It has taken the place of `c`, and lists what counted or what all the endings before it honoured.
    have ta : T a := (more_but (gives_ ala)).mp ha.here
    obtain ⟨y, hy, m⟩ := all c' (new_ending hc' abc al deaf) ⟨Nat.lt_of_le_of_lt ov.2.1 re.1, fun q => deaf a ta (List.mem_append_right _ q.1)⟩
    cases hy
    exact (l2 m).elim (fun c => absurd c nq) fun ow => ⟨_, rfl, ow c en⟩
  · rintro ⟨a, st, wi⟩
    have cq : Counts g T q := counts_iff.mpr ⟨here, .inr ⟨a, st, wi⟩⟩
    obtain ⟨ha, aba, ala, cv, b, tb, all⟩ := st
    refine ⟨a, ⟨(ih a (below wi (lower aba ala)) (gives_ ala)).mpr ha, aba, ala, cv, b, tb.imp id fun ⟨c, hb, go⟩ =>
      ⟨c, (ih b (below wi (goesOn_lower aba go)) (gives_ go.2.2.1)).mpr hb, go⟩, fun c en re => ?_⟩, wi⟩
    by_cases e : c = s
    · subst e; exact ⟨_, rfl, l1 cq⟩
    · exact all c ⟨(ih c (below wi re.1) e).mp en.1, en.2.1, en.2.2.1, fun c' hc' abc alc ov =>
        en.2.2.2 c' ((ih c' (Nat.lt_of_le_of_lt ov.2.1 (below wi re.1)) fun e => new (e ▸ hc'.here)).mpr hc') abc alc ov⟩ re

/-! ## The laws for what a device writes -/

theorem Ranks.stands_cited {ok : Record → Prop} {w k a r} (st : Stands g ok w k none a) (m : a.name ∈ r.under) : Stands g ok w k (some r) a := by
  obtain ⟨ha, ab, al, _, b, tb, all⟩ := st
  refine ⟨ha, ab, al, fun c e => by cases e; exact .inl m, b, tb.imp id fun ⟨_, z⟩ => ⟨fun c e => by cases e; exact m, z⟩, fun d hd re => ?_⟩
  obtain ⟨_, e, _⟩ := all d hd re; cases e
theorem Ranks.has_cited {w x r} (y : Has g T w none x) (m : ∀ k a, g.of x = some k → Stands g (Counts g T) w k none a → a.name ∈ r.under) : Has g T w (some r) x :=
  y.imp id fun ⟨k, e, a, st, z⟩ => ⟨k, e, a, stands_cited st (m k a e st), z⟩
/-- It names what its maker has the right to manage by, and claims no higher place. So it counts. -/
theorem Ranks.speaks {s : Record} (fair : Fair s) (is : ∃ q, target g s = some q)
    (may : s.who = 0 ∨ ∃ a, Stands g (Counts g T) s.who .manage none a ∧ a.name ∈ s.under ∧ seat a ≤ height s ∧ past s = false) : Counts g (more s T) s := by
  obtain ⟨⟨w, k⟩, e⟩ := is
  refine counts_iff.mpr ⟨⟨.inl rfl, w, k, e, fair⟩, may.imp id fun ⟨a, st, m, le, pa⟩ => ⟨a, (above_stands le).mpr (stands_cited st m), le, fun z => by rw [pa] at z; cases z⟩⟩
theorem Ranks.from_body (s : Record) (q) : (∀ w x t l, s.body = .says (.give w x t l) → (s.from_ q).body = .says (.give w x t q)) ∧ ((∀ w x t l, s.body ≠ .says (.give w x t l)) → (s.from_ q).body = s.body) := by
  constructor
  · intro w x t l e; show (match s.body with | .says (.give w x t _) => Body.says (.give w x t q) | b => b) = _; rw [e]
  · intro no; show (match s.body with | .says (.give w x t _) => Body.says (.give w x t q) | b => b) = _; split
    · exact absurd (by assumption) (no _ _ _ _)
    · rfl
theorem agreeing_nobody (E : List Name) (D : List Who) (on : Who → Device) (s : Record) : Agreeing E D on s [] := fun _ m => by cases m
theorem untold {n : Name} {r : Record} (no : n ∉ r.told) : n ∉ r.under ++ r.heard := fun m => no (by unfold Record.told; exact List.mem_append_left _ (List.mem_append_left _ (List.mem_append_left _ m)))
theorem Deciding.Proper.named {a : Deciding} {h : List Fact} {s : Record} {x : Right} (pr : a.Proper h s x) : s.name ∉ s.under ++ s.heard ∧ ∀ r, Head h r → r.name ≠ s.name ∧ s.name ∉ r.under ++ r.heard :=
  ⟨untold pr.itself, fun r a => ⟨(pr.new r a).1, untold (pr.new r a).2⟩⟩
theorem mem_cites {h : List Fact} {w p x k} {a : Record} (e : g.of x = some k) (st : Stands g (Counts g (At h p)) w k none a) : a.name ∈ (ranks g).cites h w p x := by
  classical
  exact List.mem_filterMap.mpr ⟨.record a, st.1.here.1.1, ite_eq_left ⟨k, e, st⟩⟩
theorem at_new {h : List Fact} {p : Part} {s : Record} (new : ∀ r, Head h r → r.name ≠ s.name ∧ s.name ∉ r.under ++ r.heard) : (∀ r, At h p r → s.name ∉ r.under ++ r.heard) ∧ ¬ At h p s :=
  ⟨fun r a => (new r ⟨.inl a.1.1, a.1.2⟩).2, fun a => (new s ⟨.inl a.1.1, a.1.2⟩).1 rfl⟩

theorem ranks_said {h : List Fact} {s : Record} {v x} (b : s.body = .says v) (t : v.takes = some x) (plain : ∀ w y, ((∃ t q, v = .give w y t q) ∨ ∃ l, v = .stop w y l) → y.plain = true)
    (now : (ranks g).now h s.who s.part x) (pr : (ranks g).Proper h s x) : ∃ q, (ranks g).counts (.record (s.from_ q) :: h) (s.from_ q) := by
  have now : Has g (At h s.part) s.who none x := now
  have names : ∀ k a, g.of x = some k → Stands g (Counts g (At h s.part)) s.who k none a → a.name ∈ s.under := fun k a e st => pr.cites _ (mem_cites e st)
  -- Where to say it from, for a word about a right.
  have from_ : x = .manage → ∃ n : Nat, (s.who = 0 → n = 0) ∧ (s.who = 0 ∨ ∃ a, Stands g (Counts g (At h s.part)) s.who .manage none a ∧ a.name ∈ s.under ∧ seat a ≤ n) := fun e => by
    subst e
    by_cases z : s.who = 0
    · exact ⟨0, fun _ => rfl, .inl z⟩
    · obtain ⟨k, e, a, st, _⟩ := now.resolve_left z
      rw [g.manage] at e; cases e
      exact ⟨seat a, fun f => absurd f z, .inr ⟨a, st, names _ a g.manage st, Nat.le_refl _⟩⟩
  have show_ : ∀ q, ((s.from_ q).isWord ∧ if aboutRight (s.from_ q) then Counts g (more (s.from_ q) (At h s.part)) (s.from_ q) else
      ∀ v x, (s.from_ q).body = .says v → v.takes = some x → Has g (more (s.from_ q) (At h s.part)) s.who (some (s.from_ q)) x) → (ranks g).counts (.record (s.from_ q) :: h) (s.from_ q) := fun q z => by
    refine ⟨⟨.head _, pr.here⟩, ?_⟩
    show Says g (At (.record (s.from_ q) :: h) (s.from_ q).part) _
    rw [at_here (s := s.from_ q) pr.here]; exact z
  by_cases r : (∃ w y l q, v = .give w y l q) ∨ ∃ w y l, v = .stop w y l
  · rcases r with ⟨w, y, l, q0, rfl⟩ | ⟨w, y, l, rfl⟩
    · obtain ⟨n, z, by_⟩ := from_ (by cases t; rfl)
      have pl := plain w y (.inl ⟨_, _, rfl⟩)
      have b' := (from_body s [n, n + 1, 0]).1 _ _ _ _ b
      refine ⟨[n, n + 1, 0], show_ _ ⟨⟨_, b'⟩, ?_⟩⟩
      have p : places (s.from_ [n, n + 1, 0]) = [n, n + 1, 0] := by unfold places; rw [b']
      have hh : height (s.from_ [n, n + 1, 0]) = n := by unfold height; rw [p]; rfl
      rw [ite_eq_left (by unfold aboutRight; rw [b'])]
      refine speaks ⟨pr.named.1, fun f => hh.trans (z f), fun _ => ?_⟩ ?_ (by_.imp id fun ⟨a, st, m, le⟩ => ⟨a, st, m, by rw [hh]; exact le, ?_⟩)
      · rw [hh]; unfold seat; rw [p]; exact Nat.lt_succ_self n
      · obtain ⟨k, e⟩ := g.plain y pl; exact ⟨(w, k), by unfold target; rw [b']; simp only [e, Option.map]⟩
      · unfold past; rw [b']; cases y <;> first | rfl | cases pl
    · obtain ⟨n, z, by_⟩ := from_ (by cases t; rfl)
      have pl := plain w y (.inr ⟨_, rfl⟩)
      have b' : (s.from_ [n]).body = .says (.stop w y l) := ((from_body s [n]).2 fun _ _ _ _ e => by rw [b] at e; cases e).trans b
      refine ⟨[n], show_ _ ⟨⟨_, b'⟩, ?_⟩⟩
      have p : places (s.from_ [n]) = [n] := by unfold places; rw [b']; rfl
      have hh : height (s.from_ [n]) = n := by unfold height; rw [p]; rfl
      rw [ite_eq_left (by unfold aboutRight; rw [b'])]
      refine speaks ⟨pr.named.1, fun f => hh.trans (z f), fun q => ?_⟩ ?_ (by_.imp id fun ⟨a, st, m, le⟩ => ⟨a, st, m, by rw [hh]; exact le, ?_⟩)
      · unfold gives at q; rw [b'] at q; cases q
      · obtain ⟨k, e⟩ := g.plain y pl; exact ⟨(w, k), by unfold target; rw [b']; simp only [e, Option.map]⟩
      · unfold past; rw [b']
  · have ⟨no1, no2⟩ := not_or.mp r
    have b' : (s.from_ []).body = .says v := ((from_body s []).2 fun w y l q e => by rw [b] at e; cases e; exact no1 ⟨_, _, _, _, rfl⟩).trans b
    have ab : aboutRight (s.from_ []) = false := by
      unfold aboutRight; rw [b']; cases v <;> first | rfl | exact absurd ⟨_, _, _, _, rfl⟩ no1 | exact absurd ⟨_, _, _, rfl⟩ no2
    refine ⟨[], show_ _ ⟨⟨_, b'⟩, ?_⟩⟩
    rw [ite_eq_right (by rw [ab]; exact nofun)]
    intro v' x' e t'
    rw [b'] at e; cases e; rw [t] at t'; cases t'
    exact (has_all (aside (no_target ab)) _ _ _).mpr (has_cited now names)

theorem ranks_able (h : List Fact) (p : Part) (s : Record) (w x) (me : s.who = 0) (sp : s.part = p) (ne : w ≠ 0) (pl : x.plain = true) (home_ : s.doc = home) (itself : s.name ∉ s.under ++ s.heard)
    (new : ∀ r, Head h r → r.name ≠ s.name ∧ s.name ∉ r.under ++ r.heard) (hears : ∀ t, aboutRight t = true → (ranks g).counts h t → Near s.part t.part → t.name ∈ s.heard) :
    (∀ ns, s.body = .says (.stop w x ns) → ∃ q, (ranks g).ends (.record (s.from_ q) :: h) (s.from_ q) w p x) ∧
    ∀ t q', s.body = .says (.give w x t q') → ∃ q, (ranks g).now (.record (s.from_ q) :: h) w p x := by
  subst sp
  obtain ⟨k, ek⟩ := g.plain x pl
  have ⟨deaf, _⟩ := at_new (p := s.part) new
  have here_ : ∀ q, At (.record (s.from_ q) :: h) s.part = more (s.from_ q) (At h s.part) := fun q => at_here (s := s.from_ q) home_
  constructor
  · intro ns b
    have b' : (s.from_ [0]).body = .says (.stop w x ns) := ((from_body s [0]).2 fun _ _ _ _ e => by rw [b] at e; cases e).trans b
    have p0 : height (s.from_ [0]) = 0 := by unfold height places; rw [b']; rfl
    have gv : gives (s.from_ [0]) = false := by unfold gives; rw [b']
    have tg : target g (s.from_ [0]) = some (w, k) := by unfold target; rw [b']; simp only [ek, Option.map]
    have fair : Fair (s.from_ [0]) := ⟨itself, fun _ => p0, fun e => by rw [gv] at e; cases e⟩
    refine ⟨[0], (show _ ∧ Reaching g (At (.record (s.from_ [0]) :: h) s.part) (s.from_ [0]) w x from ⟨rfl, ?_⟩)⟩
    show Reaching g (At (.record (s.from_ [0]) :: h) s.part) _ w x
    rw [here_ [0]]
    exact ⟨ne, k, ek, new_ending (speaks fair ⟨_, tg⟩ (.inl me)) ⟨tg, fair⟩ gv deaf, fun r _ ab al => by rw [p0]; exact Nat.lt_of_le_of_lt (Nat.zero_le _) (lower ab al)⟩
  · intro t q' b
    have b' : (s.from_ [0, 1, 0]).body = .says (.give w x t [0, 1, 0]) := (from_body s _).1 _ _ _ _ b
    have p0 : places (s.from_ [0, 1, 0]) = [0, 1, 0] := by unfold places; rw [b']
    have h0 : height (s.from_ [0, 1, 0]) = 0 := by unfold height; rw [p0]; rfl
    have s1 : seat (s.from_ [0, 1, 0]) = 1 := by unfold seat; rw [p0]; rfl
    have gv : gives (s.from_ [0, 1, 0]) = true := by unfold gives; rw [b']
    have tg : target g (s.from_ [0, 1, 0]) = some (w, k) := by unfold target; rw [b']; simp only [ek, Option.map]
    have fair : Fair (s.from_ [0, 1, 0]) := ⟨itself, fun _ => h0, fun _ => by rw [h0, s1]; decide⟩
    refine ⟨[0, 1, 0], ?_⟩
    show Has g (At (.record (s.from_ [0, 1, 0]) :: h) s.part) w none x
    rw [here_ [0, 1, 0]]
    refine .inr ⟨k, ek, _, ⟨speaks fair ⟨_, tg⟩ (.inl me), ⟨tg, fair⟩, gv, (fun c hc => by cases hc), _, .inl rfl, fun d en re => absurd ?_ re.2⟩, fun e => by subst e; cases pl⟩
    -- Only an ending by whoever stands first reaches that seat, and that one was known.
    have z : height d = 0 := by have := re.1; rw [s1] at this; omega
    have dw := top en.1 z
    have dT : At h s.part d := en.1.here.resolve_left fun e => by have := en.2.2.1; rw [e, gv] at this; cases this
    have cd : Counts g (At h s.part) d := counts_iff.mpr ⟨⟨dT, _, _, en.2.1⟩, .inl dw⟩
    have dp : d.part = s.part := dT.2
    have isw : aboutRight d = true := target_right en.2.1.1
    have m : d.name ∈ s.heard := hears d isw ⟨dT.1, by
      refine ⟨?_, ?_⟩
      · cases e : d.body with | says v => exact ⟨v, e⟩ | does l => unfold aboutRight at isw; rw [e] at isw; cases isw
      · rw [ite_eq_left isw, dp]; exact cd⟩ (.inl dp)
    exact ⟨m, .inl (first_lifts en.1 fair me m)⟩

theorem ranks_joins {h : List Fact} {w x s t q} (b : s.body = .says (.give w x t q)) (new : ∀ r, Head h r → r.name ≠ s.name ∧ s.name ∉ r.under ++ r.heard)
    (takes : t = [] ∨ ¬ (ranks g).joint x .manage) (r : Record) (y) (nu : s.name ∉ r.under) (nt : r.name ∉ t) : (ranks g).may (.record s :: h) r y ↔ (ranks g).may h r y := by
  show Has g (At (.record s :: h) r.part) _ _ _ ↔ Has g (At h r.part) _ _ _
  by_cases c : s.doc = home ∧ s.part = r.part
  · rw [← c.2, at_here c.1]
    have ⟨deaf, ns⟩ := at_new (p := s.part) new
    have kn : known s = t := by unfold known; rw [b]
    refine new_has (by unfold gives; rw [b]) deaf ns (takes.imp (fun e => kn.trans e) fun no v ab => no ?_) nu (kn ▸ nt)
    have := ab.1; unfold target at this; rw [b] at this
    cases e : g.of x with | none => simp [e] at this | some k => simp [e] at this; exact ⟨k, e, by rw [this.2]; exact g.manage⟩
  · rw [at_other c]

theorem ranks_listed (h : List Fact) (w p x) : ∃ l : List Name, ∀ n, n ∈ l ↔ (ranks g).due h w p x n := by
  classical
  let names (f : Fact) : List Name := match f with | .record r => r.name :: known r | .newer r _ _ => [r.name] | _ => []
  refine ⟨(h.flatMap names).filter fun n => decide ((ranks g).due h w p x n), fun n => ?_⟩
  rw [List.mem_filter]
  refine ⟨fun m => of_decide_eq_true m.2, fun d => ⟨List.mem_flatMap.mpr ?_, decide_eq_true d⟩⟩
  obtain ⟨k, _, ⟨r, y, _, rfl, _, _, _, m⟩ | ⟨r, _, _, a, rfl, _⟩ | ⟨⟨d, en⟩, all⟩⟩ := d
  · rcases m with ⟨hr, _⟩ | ⟨⟨m, i⟩, _⟩
    · exact ⟨_, hr.1, .head _⟩
    · exact ⟨_, i, .head _⟩
  · exact ⟨_, a.1.1, .head _⟩
  · exact ⟨_, en.1.here.1.1, .tail _ (all d en)⟩

/-- The words that count in this part. -/
def Counting (a : Deciding) (h : List Fact) (p : Part) : Record → Prop := fun s => a.counts h s ∧ s.part = p
theorem counting {h : List Fact} {p} {q : Record} (r : aboutRight q = true) : Counting (ranks g) h p q ↔ Counts g (At h p) q := by
  constructor
  · rintro ⟨⟨_, _, c⟩, rfl⟩; rwa [ite_eq_left r] at c
  · intro c
    obtain ⟨hq, rfl⟩ := c.here
    refine ⟨⟨hq, ?_, by rw [ite_eq_left r]; exact c⟩, rfl⟩
    cases e : q.body with | says v => exact ⟨v, e⟩ | does l => unfold aboutRight at r; rw [e] at r; cases r
theorem counting_about {h : List Fact} {p} {q : Record} {w k} (a : About g q w k) : Counting (ranks g) h p q ↔ Counts g (At h p) q := counting (target_right a.1)
theorem ranks_held {h : List Fact} {w p x s l} (b : s.body = .says (.stop w x l)) (e : (ranks g).ends h s w p x)
    (no : ∀ r, (ranks g).counts h r → (∃ y t q, (ranks g).joint x y ∧ r.body = .says (.give w y t q)) → s.name ∉ r.heard) : ¬ (ranks g).now h w p x ∧ ∀ r, r.who = w → r.part = p → r.name ∉ l → ¬ (ranks g).may h r x := by
  have ⟨_, nf, k, ek, en, low⟩ : s.part = p ∧ Reaching g (At h p) s w x := e
  have kn : known s = l := by unfold known; rw [b]
  have none_ : ∀ n, (∀ c, n = some c → c.name ∉ l) → ¬ Has g (At h p) w n x := by
    rintro n nk (f | ⟨k', e', a, st, _⟩)
    · exact nf f
    rw [ek] at e'; cases e'
    have deaf : s.name ∉ a.heard := by
      refine no a ((counting_about st.2.1).mpr st.1).1 ?_
      have t := st.2.1.1; have gv := st.2.2.1; unfold target at t; unfold gives at gv
      split at gv
      · rename_i v y t' q' ba; rw [ba] at t; cases ey : g.of y with
        | none => simp [ey] at t
        | some j => simp [ey] at t; obtain ⟨rfl, rfl⟩ := t; exact ⟨y, t', q', ⟨j, ek, ey⟩, ba⟩
      · cases gv
    obtain ⟨_, _, all⟩ := st.2.2.2.2
    obtain ⟨c, hc, m⟩ := all s en ⟨low a st.1 st.2.1 st.2.2.1, fun q => deaf q.1⟩
    exact nk c hc (kn ▸ m)
  exact ⟨none_ none (fun c hc => by cases hc), fun r e1 e2 nl m => none_ (some r) (fun c hc => by cases hc; exact nl) (e1 ▸ e2 ▸ (show Has g (At h r.part) r.who (some r) x from m))⟩

/-- Of two rights that go together one is there if the other is, but for looking at what was deleted. -/
theorem Ranks.has_with {w n x y k} (ex : g.of x = some k) (ey : g.of y = some k) (nx : x = .recall → y = .recall) (h : Has g T w n y) : Has g T w n x := by
  refine h.imp id fun ⟨j, e, r, st, z⟩ => ⟨k, ex, r, ?_, fun e => z (nx e)⟩
  rw [ey] at e; cases e; exact st
theorem Ranks.recalls {x k} (ex : g.of x = some k) (e : g.of .recall = some k) : x = .recall ∨ x = .read := by
  cases sx : x.sees with
  | true => cases x <;> first | exact .inl rfl | exact .inr rfl | cases sx
  | false => exact ((g.sees x .recall sx rfl).elim (fun z => z (ex.trans e.symm)) fun z => by rw [ex] at z; cases z).elim

/-- What takes the right to let people in is about nobody's right by itself. -/
theorem Ranks.admit_aside {r : Record} {v : Word} (b : r.body = .says v) (t : v.takes = some .admit) : aboutRight r = false := by unfold aboutRight; rw [b]; cases v <;> first | rfl | (exact absurd t nofun)
section
/- One ending more, that lists just what is due, for a record `r` that is here, or is not. -/
variable {h : List Fact} {p : Part} {s : Record} {w : Who} {k : Right}
/-- Whatever `s` lists of this name was allowed before, or every ending before it had honoured it. -/
theorem due_cases {r : Record} {y} (hd : OneHead h) (ey : g.of y = some k) (li : (∃ x, g.of x = some k ∧ Due g h p w x r.name) ∨ ∀ d, Ending g (Counts g (At h p)) w k d → r.name ∈ known d) (hr : ∀ t, Head h t → t.name = r.name → t = r)
    (kind : (Here h r ∧ (¬ r.isWord ∧ y.ofActs = true ∨ r.also y) ∨ (∃ m, .newer r y m ∈ h) ∧ r.doc = home ∧ .record r ∉ h) ∨ (∀ t, Head h t → t.name ≠ r.name)) :
    ¬ Shut g (At h p) w (some r) y ∨ ∀ d, Ending g (Counts g (At h p)) w k d → r.name ∈ known d := by
  rcases li with li | li
  case inr => exact .inr li
  obtain ⟨x, ex, k', ek, c⟩ := li
  rw [ex] at ek; cases ek
  rcases c with ⟨t, z, ez, nt, _, _, no, c⟩ | ⟨t, v, yy, a, nt, tw, b, tk, ek', _, sy⟩ | c
  · have ht : Head h t := c.elim (fun c => ⟨.inl c.1.1, c.1.2⟩) fun c => ⟨.inr ⟨z, c.1⟩, c.2.1⟩
    cases hr t ht nt
    rcases kind with kind | none_
    · refine .inl fun sh => no ⟨fun j e => sh.1 j (by rw [ez] at e; cases e; exact ey), fun hz => sh.2 (has_with ey ez (fun e => ?_) hz)⟩
      -- The same act, and the same newer record, take the same.
      subst e
      rcases kind with ⟨a, ka⟩ | ⟨⟨m, i⟩, _, n⟩ <;> rcases c with ⟨a', ka'⟩ | ⟨⟨m', i'⟩, _, n'⟩
      · have ⟨nw, _⟩ := ka.resolve_right fun z => (Record.also_word z).1 rfl
        have ⟨_, oz⟩ := ka'.resolve_right fun z => nw ⟨_, (Record.also_word z).2.choose_spec.1⟩
        exact (recalls ez ey).resolve_right fun e => by subst e; cases oz
      · exact absurd a.1 n'
      · exact absurd a'.1 n
      · exact hd.2 _ _ _ _ _ i' i
    · exact absurd rfl (none_ _ ht)
  · obtain rfl := hr t ⟨.inl a.1.1, a.1.2⟩ nt
    rcases kind with (⟨_, nw | z⟩ | ⟨_, _, n⟩) | none_
    · exact absurd ⟨v, b⟩ nw.1
    · -- An invitation of theirs that counted, because they could let people in, and this right goes together with that one.
      obtain ⟨z1, v0, b0, t0⟩ := (Record.also_word z)
      rw [b0] at b; cases b; rw [t0] at tk; cases tk
      have ar := admit_aside b0 t0
      have := sy.2; rw [ite_eq_right (by rw [ar]; exact nofun)] at this
      exact .inl fun sh => sh.2 (has_with ey ek' (fun e => absurd e z1) (tw ▸ this _ _ b0 t0))
    · exact absurd a.1.1 n
    · exact absurd rfl (none_ _ ⟨.inl a.1.1, a.1.2⟩)
  · exact .inr c.2
end
/-- Whatever the ending lists of somebody's keeps the right that it had, and gets none back, if that is how the list came about. -/
theorem Ranks.keeps {s : Record} {w k} (ab : About g s w k) (al : gives s = false) (deaf : ∀ r, T r → s.name ∉ r.under ++ r.heard) (new : ¬ T s)
    (cn : ∀ q, q ≠ s → (Counts g (more s T) q ↔ Counts g T q)) (r : Record) (y : Right) :
    ((r.who = w → g.of y = some k → r.name ∈ known s) → Has g T r.who (some r) y → Has g (more s T) r.who (some r) y) ∧
    ((r.who = w → g.of y = some k → r.name ∈ known s → ¬ Shut g T w (some r) y ∨ ∀ d, Ending g (Counts g T) w k d → r.name ∈ known d) →
      Has g (more s T) r.who (some r) y → Has g T r.who (some r) y) := by
  by_cases same : r.who = w ∧ g.of y = some k
  case neg =>
    have : Has g (more s T) r.who (some r) y ↔ Has g T r.who (some r) y := by
      refine or_congr .rfl (exists_congr fun j => and_congr_right fun ej => exists_congr fun a => and_congr_left fun _ => stands_same fun q _ aq => cn q fun e => same ?_)
      subst e; have := aq.one ab; exact ⟨this.1, ej.trans (congrArg some this.2)⟩
    exact ⟨fun _ => this.mpr, fun _ => this.mp⟩
  obtain ⟨rfl, ey⟩ := same
  refine ⟨fun li => Or.imp id fun ⟨j, e, a, st, z⟩ => ?_, fun li => ?_⟩
  · rw [ey] at e; cases e; exact ⟨_, ey, a, let_go al new cn (li rfl ey) st, z⟩
  · rintro (f | ⟨j, e, a, st, z⟩)
    · exact .inl f
    rw [ey] at e; cases e
    rcases let_stand ab al deaf new cn st with st' | ⟨m, ca⟩
    · exact .inr ⟨_, ey, a, st', z⟩
    have ⟨_, aba, ala, cv, _⟩ := st
    rcases li rfl ey m with no | ow
    · refine Classical.byContradiction fun nh => no ⟨fun j e => ?_, nh⟩
      rw [ey] at e; cases e
      exact Classical.byContradiction fun nb => nh (.inr ⟨_, ey, a, stands_or_barred ca aba ala cv nb, z⟩)
    · exact .inr ⟨_, ey, a, ⟨ca, aba, ala, cv, a, .inl rfl, fun d en _ => ⟨r, rfl, ow d en⟩⟩, z⟩
theorem ranks_spared {h : List Fact} {w p x} {s : Record} {l} (b : s.body = .says (.stop w x l)) (sp : s.part = p) (li : ∀ n, (ranks g).due h w p x n → n ∈ l) (il : ∀ n ∈ l, (ranks g).due h w p x n ∨ (ranks g).Harmless h w p x n) (hd : OneHead h)
    (new : ∀ r, Head h r → r.name ≠ s.name ∧ s.name ∉ r.under ++ r.heard) :
    (∀ r y, (r.who = w → Here h r ∧ (¬ r.isWord ∧ y.ofActs = true ∨ r.also y) ∨ (∃ m, .newer r y m ∈ h) ∧ r.doc = home ∧ .record r ∉ h) → ((ranks g).may (.record s :: h) r y ↔ (ranks g).may h r y)) ∧
    (∀ r y, ¬ r.isWord → (∀ t, Head h t → t.name ≠ r.name) → (r.name ∈ l → (ranks g).due h w p x r.name) → (ranks g).may (.record s :: h) r y → (ranks g).may h r y) ∧
    ∀ r, Here h r → (∀ v y, r.who = w → r.part = p → (ranks g).joint x y → r.body ≠ .says (.lend v y)) → ((ranks g).counts (.record s :: h) r ↔ (ranks g).counts h r) := by
  subst sp
  have li : ∀ n, Due g h s.part w x n → n ∈ l := li
  have kn : known s = l := by unfold known; rw [b]
  have al : gives s = false := by unfold gives; rw [b]
  have ⟨deaf, ns⟩ := at_new (p := s.part) new
  have fresh : ∀ {r}, Here h r → r ≠ s := fun a e => (new _ ⟨.inl a.1, a.2⟩).1 (e ▸ rfl)
  have head : ∀ {r}, Here h r → Head h r := fun a => ⟨.inl a.1, a.2⟩
  -- A word counts exactly if it did, once that is known of the rights that it takes and of the words about rights.
  have words : ∀ r, Here h r → (∀ q, q ≠ s → (Counts g (At (.record s :: h) r.part) q ↔ Counts g (At h r.part) q)) →
      (∀ v y, r.body = .says v → v.takes = some y → aboutRight r = false → (Has g (At (.record s :: h) r.part) r.who (some r) y ↔ Has g (At h r.part) r.who (some r) y)) →
      ((ranks g).counts (.record s :: h) r ↔ (ranks g).counts h r) := fun r hr cn has => by
    show Here _ r ∧ Says g _ r ↔ Here _ r ∧ Says g _ r
    refine and_congr ⟨fun _ => hr, fun _ => ⟨.tail _ hr.1, hr.2⟩⟩ (and_congr_right fun _ => ?_)
    cases a : aboutRight r with
    | true => exact cn r (fresh hr)
    | false => exact forall_congr' fun v => forall_congr' fun y => forall_congr' fun e => forall_congr' fun t => has v y e t a
  by_cases say : s.doc = home ∧ ∃ k, About g s w k
  case neg =>
    -- It is for another document, or a false word, or about something that nobody can be given.
    have cn : ∀ p q, Counts g (At (.record s :: h) p) q ↔ Counts g (At h p) q := fun p q => by
      by_cases c : s.doc = home ∧ s.part = p
      · obtain ⟨d, rfl⟩ := c
        rw [at_here d]
        refine idle (fun c => say ⟨d, ?_⟩) q
        obtain ⟨v, k, ab⟩ := c.is
        have := ab.1; unfold target at this; rw [b] at this
        cases e : g.of x with | none => simp [e] at this | some j => simp [e] at this; exact ⟨k, by rw [this.1]; exact ab⟩
      · rw [at_other c]
    exact ⟨fun r y _ => has_all (cn _) _ _ _, fun r y _ _ _ => (has_all (cn _) _ _ _).mp, fun r hr _ => words r hr (fun q _ => cn _ q) fun _ _ _ _ _ => has_all (cn _) _ _ _⟩
  obtain ⟨d, k, ab⟩ := say
  have ek : g.of x = some k := by
    have := ab.1; unfold target at this; rw [b] at this
    cases e : g.of x with | none => simp [e] at this | some j => simp [e] at this; rw [this]
  -- What no ending that counts had refused, every ending honours that is still standing.
  have free : ∀ n, (∀ d y m, (ranks g).counts h d → d.part = s.part → d.body = .says (.stop w y m) → (ranks g).joint x y → n ∈ m) → ∀ d, Ending g (Counts g (At h s.part)) w k d → n ∈ known d := fun n f d en => by
    have ar := target_right en.2.1.1
    have ⟨y, m, bd, ey⟩ : ∃ y m, d.body = .says (.stop w y m) ∧ g.of y = some k := by
      have t := en.2.1.1; have n := en.2.2.1; unfold target at t; unfold gives at n
      cases e : d.body with
      | does _ => rw [e] at t; cases t
      | says v => rw [e] at t n; cases v <;> first | (cases t; done) | (cases n; done) | (obtain ⟨_, x, q⟩ := Option.map_eq_some_iff.mp t; cases q; exact ⟨_, _, rfl, x⟩)
    have cd := (counting (h := h) (p := s.part) ar).mpr en.1
    unfold known; rw [bd]; exact f d y m cd.1 cd.2 bd ⟨k, ek, ey⟩
  have li' : ∀ r : Record, r.who = w → Head h r → r.name ∈ known s → (∃ x, g.of x = some k ∧ Due g h s.part w x r.name) ∨ ∀ d, Ending g (Counts g (At h s.part)) w k d → r.name ∈ known d := fun r e a m =>
    (il _ (kn ▸ m)).imp (fun d => ⟨x, ek, d⟩) (Or.elim · (fun no => absurd e (no r a rfl)) (free _))
  -- What it lists of somebody's words is what counted, or what every ending before it honoured.
  have word_cases : ∀ r, At h s.part r → r.isWord → r.who = w → r.name ∈ known s → (Says g (At h s.part) r ∨ ∃ z, r.also z ∧ g.of z = some k ∧ ¬ Shut g (At h s.part) w (some r) z) ∨ ∀ d, Ending g (Counts g (At h s.part)) w k d → r.name ∈ known d :=
    fun r a wr rw_ m => by
      rcases li' r rw_ (head a.1) m with li | li
      case inr => exact .inr li
      obtain ⟨x', ex', k', ek', c⟩ := li
      rw [ex'] at ek'; cases ek'
      rcases c with ⟨t, z, ez, nt, _, _, ns, c⟩ | ⟨t, v, _, a', nt, _, _, _, _, _, c⟩ | c
      · rcases c with ⟨ht, nw | z'⟩ | ⟨i, dt, no⟩
        · cases hd.1 t r (head ht) (head a.1) nt; exact absurd wr nw.1
        · cases hd.1 t r (head ht) (head a.1) nt; exact .inl (.inr ⟨z, z', ez, ns⟩)
        · cases hd.1 t r ⟨.inr ⟨z, i⟩, dt⟩ (head a.1) nt; exact absurd a.1.1 no
      · cases hd.1 t r (head a'.1) (head a.1) nt; exact .inl (.inl c)
      · exact .inr c.2
  have cn : ∀ q, q ≠ s → (Counts g (more s (At h s.part)) q ↔ Counts g (At h s.part) q) := dismissed ab al deaf ns fun km q tq qw ⟨v, j, aq⟩ => by
    have ar := target_right aq.1
    have wq : q.isWord := by cases e : q.body with | says v => exact ⟨v, e⟩ | does l => unfold aboutRight at ar; rw [e] at ar; cases ar
    have only : (Says g (At h s.part) q ∨ ∃ z, q.also z ∧ g.of z = some k ∧ ¬ Shut g (At h s.part) w (some q) z) → Counts g (At h s.part) q := fun c => by
      rcases c with c | ⟨_, z, _⟩
      · have := c.2; rwa [ite_eq_left ar] at this
      · obtain ⟨_, v0, b0, t0⟩ := (Record.also_word z); rw [admit_aside b0 t0] at ar; cases ar
    refine ⟨fun c => kn ▸ (li _) ⟨k, ek, .inr (.inl ?_)⟩, fun m => (word_cases q tq wq qw m).imp only id⟩
    obtain ⟨u, e⟩ := wq
    have tk : u.takes = some .manage ∧ ∀ v z, u ≠ .lend v z := by unfold aboutRight at ar; rw [e] at ar; cases u <;> first | exact ⟨rfl, nofun⟩ | cases ar
    exact ⟨q, u, .manage, tq, rfl, qw, e, tk.1, by rw [g.manage, km], tk.2, ⟨u, e⟩, by rw [ite_eq_left ar]; exact c⟩
  have both := keeps ab al deaf ns cn
  have part_ : ∀ {r : Record}, r.part = s.part → At (.record s :: h) r.part = more s (At h r.part) := fun e => by rw [e]; exact at_here d
  have other : ∀ {r : Record}, r.part ≠ s.part → At (.record s :: h) r.part = At h r.part := fun e => at_other fun c => e c.2.symm
  refine ⟨fun r y c => ?_, fun r y nw no il' hm => ?_, fun r hr nl => ?_⟩
  · show Has g _ _ _ _ ↔ Has g _ _ _ _
    by_cases pr : r.part = s.part
    case neg => rw [other pr]
    have hr : r.who = w → Head h r := fun e => (c e).elim (fun c => head c.1) fun c => ⟨.inr ⟨y, c.1⟩, c.2.1⟩
    rw [part_ pr, pr]
    refine ⟨(both r y).2 fun rw_ ey m => due_cases hd ey (li' r rw_ (hr rw_) m) (fun t ht => hd.1 t r ht (hr rw_)) (.inl (c rw_)), fun hh => (both r y).1 (fun rw_ ey => ?_) hh⟩
    exact kn ▸ (li _) ⟨k, ek, .inl ⟨r, y, ey, rfl, rw_, pr, fun sh => sh.2 (rw_ ▸ hh), c rw_⟩⟩
  · have hm : Has g (At (.record s :: h) r.part) r.who (some r) y := hm
    show Has g _ _ _ _
    by_cases pr : r.part = s.part
    case neg => rwa [other pr] at hm
    rw [part_ pr, pr] at hm; rw [pr]
    exact (both r y).2 (fun _ ey m => due_cases hd ey (.inl ⟨x, ek, il' (kn ▸ m)⟩) (fun t ht e => absurd e (no t ht)) (.inr no)) hm
  · by_cases pr : r.part = s.part
    case neg => exact words r hr (fun q _ => by rw [other pr]) fun _ _ _ _ _ => by rw [other pr]
    refine words r hr (fun q ne => by rw [part_ pr, pr]; exact cn q ne) fun v y e t ar => ?_
    rw [part_ pr, pr]
    refine ⟨(both r y).2 fun rw_ ey m => (word_cases r ⟨hr, pr⟩ ⟨v, e⟩ rw_ m).imp (fun c sh => ?_) id, fun hh => (both r y).1 (fun rw_ ey => ?_) hh⟩
    · rcases c with c | ⟨z, zz, ez, ns⟩
      · have := c.2; rw [ite_eq_right (by rw [ar]; exact nofun)] at this; exact sh.2 (rw_ ▸ this v y e t)
      · -- It is due because it rests on this right as well.
        have ty : y ≠ .recall := by obtain ⟨_, v0, b0, t0⟩ := (Record.also_word zz); rw [b0] at e; cases e; rw [t0] at t; cases t; exact nofun
        exact ns ⟨fun j ej => sh.1 j (by rw [ez] at ej; cases ej; exact ey), fun hz => sh.2 (has_with ey ez (fun e => absurd e ty) hz)⟩
    · refine kn ▸ (li _) ⟨k, ek, .inr (.inl ⟨r, v, y, ⟨hr, pr⟩, rfl, rw_, e, t, ey, fun u z f => ?_, ⟨v, e⟩, ?_⟩)⟩
      · subst f; cases t; exact nl u y rw_ pr ⟨k, ek, ey⟩ e
      · rw [ite_eq_right (by rw [ar]; exact nofun)]; intro v' y' e' t'; rw [e] at e'; cases e'; rw [t] at t'; cases t'; exact hh

/-- A word that does not say who manages switches no other one on or off. -/
theorem counts_but {T : Record → Prop} {s : Record} (no : ∀ v, ¬ About g s v .manage) : ∀ q, q ≠ s → (Counts g (more s T) q ↔ Counts g T q) := by
  refine byHeight fun q ih ne => ?_
  rw [counts_iff, counts_iff, more_but ne]
  exact and_congr .rfl (or_congr .rfl (exists_congr fun a => and_congr_left fun wi => stands_same fun x lt ab => ih x (Nat.lt_of_lt_of_le lt wi.1) fun e => no _ (e ▸ ab)))
/-- **An ending of one right takes only what that person did under it and what it does not list**, whatever its maker had heard. -/
theorem ending_narrow {h : List Fact} {s r : Record} {w : Who} {x y : Right} {l : List Name} (nj : ¬ (ranks g).joint x .manage) (b : s.body = .says (.stop w x l)) (li : r.who = w → r.part = s.part → (ranks g).joint x y → r.name ∈ l)
    (m : (ranks g).may h r y) : (ranks g).may (.record s :: h) r y := by
  show Has g _ _ _ _
  have m : Has g (At h r.part) r.who (some r) y := m
  by_cases c : s.doc = home ∧ s.part = r.part
  case neg => rwa [at_other c]
  obtain ⟨d, sp⟩ := c
  rw [← sp, at_here d]; rw [← sp] at m
  by_cases hs : At h s.part s
  · rwa [show more s (At h s.part) = At h s.part from funext fun q => propext ⟨fun z => z.elim (fun e => e ▸ hs) id, .inr⟩]
  have of_s : ∀ {v k}, About g s v k → v = w ∧ g.of x = some k := fun {v k} ab => by
    have t := ab.1; unfold target at t; rw [b] at t; obtain ⟨_, e, q⟩ := Option.map_eq_some_iff.mp t; cases q; exact ⟨rfl, e⟩
  have no : ∀ v, ¬ About g s v .manage := fun v ab => nj ⟨_, (of_s ab).2, g.manage⟩
  have same := counts_but (T := At h s.part) no
  have up : ∀ {q}, Counts g (At h s.part) q → Counts g (more s (At h s.part)) q := fun {q} c => (same q fun e => hs (e ▸ c.here)).mpr c
  have ends_ : gives s = false := by unfold gives; rw [b]
  refine m.imp id fun ⟨k, ek, a, ⟨ha, ab, al, cv, b', tb, all⟩, pa⟩ => ⟨k, ek, a, ⟨up ha, ab, al, cv, b', tb.imp id fun ⟨c, hb, z⟩ => ⟨c, up hb, z⟩, fun e en re => ?_⟩, pa⟩
  by_cases es : e = s
  · subst es
    have ⟨rw_, ex⟩ := of_s en.2.1
    exact ⟨r, rfl, by unfold known; rw [b]; exact li rw_ sp.symm ⟨k, ex, ek⟩⟩
  · exact all e ⟨(same e es).mp en.1, en.2.1, en.2.2.1, fun q hq => en.2.2.2 q (up hq)⟩ re
/-- The same record, if it says nothing, says nothing about any right. -/
theorem mum_may {h : List Fact} (s r : Record) (y : Right) : (ranks g).may (.record s.mum :: h) r y ↔ (ranks g).may h r y := has_all (fun q => (same_beside (s := s.mum) rfl r.part q).1) _ _ _
theorem ranks_narrow (g : Grouping) : (ranks g).Narrow := fun {_ s _ _} nj _ =>
  ⟨fun b _ r y li _ m => ending_narrow nj b li ((mum_may s r y).mp m), fun b _ new r y no nt => (ranks_joins b (fun q a => ⟨(new q a).1, fun m => (new q a).2 (by unfold Record.told; simp only [List.mem_append] at m ⊢; exact .inl (.inl (.inl m)))⟩) (.inr nj) r y
    (fun m => no (by unfold Record.told; simp [m])) nt).trans (mum_may s r y).symm⟩

/-- **What a device writes about rights has the force that it should have, where managers stand in ranks**, whichever rights go together. -/
theorem ranks_writes (g : Grouping) : (ranks g).Writes where
  cited := fun {_ _ _} _ now _ pr _ => has_cited now fun _ _ e st => pr.cites _ (mem_cites e st)
  said := fun _ b t _ plain now _ pr => ranks_said b t plain now pr
  able h p _ _ := ⟨h, .self, 0, .inl rfl, ⟨0, trivial⟩, .inr ⟨id, fun s w x D on me sp nw pl pr _ _ _ => have ⟨a, c⟩ := ranks_able h p s w x me sp (fun e => nw (e ▸ .head _)) pl pr.here pr.named.1 pr.named.2 fun t _ c => pr.hears t c.1 c.2.1
    ⟨fun ns b _ _ => have ⟨q, z⟩ := a ns b; ⟨q, [], agreeing_nobody _ _ _ _, z⟩, fun t q' b _ => have ⟨q, z⟩ := c t q' b; ⟨q, [], agreeing_nobody _ _ _ _, z, id⟩⟩⟩⟩
  listed h w p x := ranks_listed h w p x
  spared := fun _ hd b sp _ pr _ li il _ => have ⟨x, y, z⟩ := ranks_spared b sp li il hd pr.named.2; ⟨fun r y c _ => x r y c, y, fun r hr nl _ => z r hr nl⟩
  held := fun b e no => have ⟨x, y⟩ := ranks_held b e fun g c z => no g c (.inl z); ⟨x, id, fun r e1 e2 n _ _ => y r e1 e2 fun m => n (.inl (by unfold Record.honours; rw [b]; exact m))⟩
  shared := by
    intro x y j h s w p
    obtain ⟨k, ex, ey⟩ := j
    show _ ∧ Reaching g _ _ _ _ ↔ _ ∧ Reaching g _ _ _ _
    unfold Reaching; simp only [ex, ey]
  joins := fun _ b pr _ takes r y no nt => ranks_joins b pr.named.2 (takes.imp_right And.left) r y (fun m => no (by unfold Record.told; simp [m])) nt
  narrow := ranks_narrow g
theorem ranked_writes : ranked.Writes := ranks_writes _

/-! # The three lines about ranks

    They are said of any way of deciding, in the words of `Ranks`: what a word says about heights and seats, and what it had heard of. `Stands` and `Ending` go by which words count, and that they ask of
    whoever decides. So somebody else's managers in ranks can be held against them, and some that are plainly wrong are below. Where all managers are equal the three say nothing useful. -/

/-- This permission holds for `n`, and if the right is to look at what was deleted, it includes that. -/
def Gives (g : Grouping) (ok : Record → Prop) (w : Who) (n : Option Record) (x : Right) (r : Record) : Prop := ∃ k, g.of x = some k ∧ Stands g ok w k n r ∧ (x = .recall → past r = true)
/-- `d` ended this right of `w`, no other ending took its place, it reaches every seat that they were given, and nobody who may has set it aside. -/
def StaysOut (g : Grouping) (ok : Record → Prop) (w : Who) (k : Right) (d : Record) : Prop := w ≠ 0 ∧ Ending g ok w k d ∧ ∀ r, ok r → About g r w k → gives r = true → height d < seat r ∧ ¬ Lifts r d
/-- **One permission that names every ending still standing sets them aside, and nothing else does.** Exactly those have a right for whom one permission holds: it names each ending that reaches it, and whoever gave it made that
    ending too or stands above whoever did, or goes on from one earlier permission by somebody who may. And what somebody did counts if such a permission covers it, or if each of those endings honours it. That is the first clause. The others follow
    from it for ranks, and are what people would ask for.
    **An ending prevails over whoever had not heard of it**, unless they put somebody as high as whoever made the ending. Nobody can end what comes from up there (RIGHTS_13). So somebody who is out stays out, whatever else
    is said by however many people from no higher up who did not make that ending, or by whoever made it on a phone that has not heard of it, and whatever permissions turn up for them whose makers do not name it. That holds
    for all that they do, unless the ending lists it.
    **Of two endings made apart only what both honour counts.**
    **Permissions add up.** One more permission takes nothing from anybody, unless an ending begins to count by it. That can happen only where it lets somebody manage: Alice had let Bob manage, and later put him out and
    honoured that he had let Carol in. When the old permission turns up last, Carol counts, and so does whatever she ended.
    Left out: that whoever is concerned is told. -/
def RIGHTS_39 (g : Grouping) (a : Deciding) : Prop := ∀ h p w x k, g.of x = some k → let ok := Counting a h p
  ((a.now h w p x ↔ w = 0 ∨ ∃ r, Gives g ok w none x r) ∧ ∀ r, r.who = w → r.part = p → (a.may h r x ↔ w = 0 ∨ ∃ q, Gives g ok w (some r) x q)) ∧
  (∀ d more, StaysOut g ok w k d →
    (∀ s, Here more s → s.part = p → height d ≤ height s ∧ (s.who ≠ d.who ∨ d.name ∉ s.heard) ∨ About g s w k ∧ gives s = true ∧ d.name ∉ s.heard ∧ height d < seat s ∨ aboutRight s = false) →
    ¬ a.now (more ++ h) w p x ∧ ∀ r, r.who = w → r.part = p → r.name ∉ known d → ¬ a.may (more ++ h) r x) ∧
  (∀ r d e, StaysOut g ok w k d → StaysOut g ok w k e → r.who = w → r.part = p → a.may h r x → r.name ∈ known d ∧ r.name ∈ known e) ∧
  ∀ s, gives s = true → (∀ d, gives d = false → aboutRight d = true → a.counts (.record s :: h) d → a.counts h d) →
    (a.now h w p x → a.now (.record s :: h) w p x) ∧ ∀ r, r.who = w → r.part = p → a.may h r x → a.may (.record s :: h) r x
/-- **An old permission that arrives late gives nothing back that a known ending took**, be it an invitation from last year, or a new permission from a phone that was put back and has not heard. `d` is an ending that
    still stands, its maker stands above the seat that the permission gives, and the permission does not name it. Then nobody is in by it who was out, and nothing that they did comes back that `d` does not honour.
    The words about this right that count besides are the same as before. Where the right is not one to manage that is always so. Where it is, somebody's word can count again that an ending had honoured (as in RIGHTS_39), and what
    follows from that is no longer a matter of the old permission.
    An old one can be what a later permission, which is here already, goes on from. Then that later one holds, because its maker had seen it.
    **The line says "never", and there is this one exception, which RIGHTS_13 asks for.** Carol ended Bob's right, and knew only of a seat below her. Then a permission by Alice turns up that had put him beside Carol. He is in,
    because Carol could never have ended that. -/
def RIGHTS_12 (g : Grouping) (a : Deciding) : Prop := ∀ h s p w x k, g.of x = some k → s.part = p → About g s w k → gives s = true → w ≠ 0 →
  (k = .manage → ∀ q, q ≠ s → About g q w k → (Counting a (.record s :: h) p q ↔ Counting a h p q)) → (∀ r, Counting a h p r → GoesOn g r s → r.who = 0) →
  let New (d : Record) : Prop := Ending g (Counting a h p) w k d ∧ height d < seat s ∧ d.name ∉ s.heard
  ((∃ d, New d) → ¬ a.now h w p x → ¬ a.now (.record s :: h) w p x) ∧
  ∀ r, r.who = w → r.part = p → (∃ d, New d ∧ r.name ∉ known d) → ¬ a.may h r x → ¬ a.may (.record s :: h) r x
/-- **Nobody gives back a right that somebody else ended, unless they stand above whoever did. And nobody takes anything from somebody who stands as high as they do**, neither by a word about them nor by one about whoever let
    them in. How high somebody stands is what their word says, and that has to be true: some permission put them there, and holds for that very word. So Mallory, whom Alice put out, cannot put Alice out, whatever she claims.
    The last two clauses say that whoever does stand above can do both: put somebody out, and let them in again.
    Left out: whoever took over from somebody stands in their place. That is for the layer that has successors. -/
def RIGHTS_13 (g : Grouping) (a : Deciding) : Prop := ∀ h s, let p := s.part
  (∀ d w x k, g.of x = some k → StaysOut g (Counting a h p) w k d → height d ≤ height s → s.who ≠ d.who ∨ d.name ∉ s.heard →
    ¬ a.now (.record s :: h) w p x ∧ ∀ r, r.who = w → r.part = p → r.name ∉ known d → ¬ a.may (.record s :: h) r x) ∧
  (∀ w x, (w = 0 ∨ ∃ b, Gives g (Counting a h p) w none x b ∧ seat b ≤ height s) → a.now (.record s :: h) w p x) ∧
  (∀ r x, r.part = p → (r.who = 0 ∨ ∃ b, Gives g (Counting a h p) r.who (some r) x b ∧ seat b ≤ height s) → a.may (.record s :: h) r x) ∧
  (∀ q, aboutRight q = true → q.part = p → a.counts h q → height q ≤ height s → a.counts (.record s :: h) q) ∧
  (a.counts h s → aboutRight s = true → s.who = 0 ∨ ∃ b, Stands g (Counting a h p) s.who .manage (some s) b ∧ seat b ≤ height s) ∧
  (∀ w x k, g.of x = some k → a.counts (.record s :: h) s → About g s w k → (∀ r, Here h r → s.name ∉ r.heard) → w ≠ 0 →
    (gives s = false → (∀ r, Counting a (.record s :: h) p r → About g r w k → gives r = true → height s < seat r) → ¬ a.now (.record s :: h) w p x) ∧
    (gives s = true → (x = .recall → past s = true) → (∀ d, Ending g (Counting a (.record s :: h) p) w k d → height d < seat s → Lifts s d) → a.now (.record s :: h) w p x))

/-! ## Managers in ranks keep them -/

theorem gives_iff {h : List Fact} {p w n x r} : Gives g (Counting (ranks g) h p) w n x r ↔ Gives g (Counts g (At h p)) w n x r :=
  exists_congr fun _ => and_congr_right fun _ => and_congr (stands_same fun _ _ ab => counting_about ab) .rfl
theorem has_gives {w n x} : Has g T w n x ↔ w = 0 ∨ ∃ r, Gives g (Counts g T) w n x r :=
  or_congr .rfl ⟨fun ⟨k, e, r, z⟩ => ⟨r, k, e, z⟩, fun ⟨r, k, e, z⟩ => ⟨k, e, r, z⟩⟩
theorem stays_iff {h : List Fact} {p w k d} : StaysOut g (Counting (ranks g) h p) w k d ↔ StaysOut g (Counts g (At h p)) w k d := by
  refine and_congr .rfl (and_congr (ending_same fun _ ab => counting_about ab) (forall_congr' fun r => ?_))
  exact ⟨fun f c ab => f ((counting_about ab).mpr c) ab, fun f c ab => f ((counting_about ab).mp c) ab⟩
/-- **An ending that nobody who may has set aside goes on keeping somebody out**, whatever is said by others from no higher up, and by whoever does not name it. -/
theorem Ranks.stays_out {T U : Record → Prop} {w k d} (out : StaysOut g (Counts g T) w k d) (more : ∀ s, T s → U s)
    (new : ∀ s, U s → ¬ T s → aboutRight s = true → height d ≤ height s ∧ (s.who ≠ d.who ∨ d.name ∉ s.heard) ∨ About g s w k ∧ gives s = true ∧ d.name ∉ s.heard ∧ height d < seat s) (n : Option Record)
    (nk : ∀ c, n = some c → c.name ∉ known d) {x} (ex : g.of x = some k) : ¬ Has g U w n x := by
  obtain ⟨nf, en, all⟩ := out
  -- Words from above whoever made `d`, and other words of theirs, count as they did.
  have same : ∀ q, (U q ↔ T q) → height q ≤ height d ∧ (q.who = d.who ∨ height q < height d) → (Counts g U q ↔ Counts g T q) := by
    refine byHeight fun q ih tq hi => ?_
    rw [counts_iff, counts_iff, tq]
    refine and_congr_right fun _ => or_congr .rfl ?_
    by_cases me : q.who = w ∧ k = .manage
    · -- Somebody whom `d` reaches does not speak from up there.
      obtain ⟨e, rfl⟩ := me
      refine iff_of_false ?_ ?_ <;> rintro ⟨a, st, wi⟩ <;> rw [e] at st
      · have lo := lower st.2.1 st.2.2.1
        have : height d < seat a := by
          by_cases ta : T a
          · by_cases le : height a < height d
            · exact (all a ((ih a (Nat.lt_of_lt_of_le lo wi.1) ⟨fun _ => ta, more a⟩ ⟨Nat.le_of_lt le, .inr le⟩).mp st.1) st.2.1 st.2.2.1).1
            · omega
          · rcases new a st.1.here ta (target_right st.2.1.1) with z | z
            · omega
            · exact z.2.2.2
        have := wi.1; omega
      · have := (all a st.1 st.2.1 st.2.2.1).1; have := wi.1; omega
    · refine exists_congr fun a => and_congr_left fun wi => stands_same fun y lt ab => ?_
      have lt : height y < height q := Nat.lt_of_lt_of_le lt wi.1
      refine ih y lt ⟨fun uy => Classical.byContradiction fun ny => ?_, more y⟩ ⟨by omega, .inr (by omega)⟩
      rcases new y uy ny (target_right ab.1) with z | z
      · omega
      · exact me ⟨(ab.one z.1).1, (ab.one z.1).2.symm⟩
  have old : ∀ q, Counts g U q → About g q w k → d.name ∈ q.heard → height q ≤ height d ∧ (q.who = d.who ∨ height q < height d) → Counts g T q := fun q c ab hq hi => by
    refine (same q ⟨fun uq => Classical.byContradiction fun nq => ?_, more q⟩ hi).mp c
    rcases new q uq nq (target_right ab.1) with z | z
    · exact hi.2.elim (fun e => z.2.elim (fun n => n e) fun n => n hq) fun _ => by omega
    · exact z.2.2.1 hq
  have low : ∀ q, Counts g U q → About g q w k → gives q = true → height d < seat q := fun q c ab al => by
    have lo := lower ab al
    by_cases tq : T q
    · by_cases le : height q < height d
      · exact (all q ((same q ⟨fun _ => tq, more q⟩ ⟨Nat.le_of_lt le, .inr le⟩).mp c) ab al).1
      · omega
    · rcases new q c.here tq (target_right ab.1) with z | z
      · omega
      · exact z.2.2.2
  have en' : Ending g (Counts g U) w k d := ⟨(same d ⟨fun _ => en.1.here, more d⟩ ⟨Nat.le_refl _, .inl rfl⟩).mpr en.1, en.2.1, en.2.2.1, fun c hc abc alc ov => en.2.2.2 c (old c hc abc ov.1 ov.2) abc alc ov⟩
  rintro (f | ⟨j, e, r, ⟨hr, ab, al, _, b, tb, listed⟩, _⟩)
  · exact nf f
  rw [ex] at e; cases e
  have none_ : ∀ q, Counts g U q → About g q w k → gives q = true → ¬ Lifts q d := fun q c ab al o => (all q (old q c ab o.1 o.2) ab al).2 o
  obtain ⟨c, hc, m⟩ := listed d en' ⟨low r hr ab al, fun ⟨_, o⟩ => o.elim (none_ r hr ab al) (tb.elim (fun e => e ▸ none_ r hr ab al) fun ⟨_, cb, go⟩ => none_ b cb (go.about ab) go.2.2.1)⟩
  exact nk c hc m
theorem at_later {h more : List Fact} {p : Part} {s : Record} (a : At (more ++ h) p s) (n : ¬ At h p s) : Here more s ∧ s.part = p :=
  ⟨⟨(List.mem_append.mp a.1.1).resolve_right fun m => n ⟨⟨m, a.1.2⟩, a.2⟩, a.1.2⟩, a.2⟩
/-- What stood goes on standing when more words come, if no ending begins to count. -/
theorem Ranks.grows {T U : Record → Prop} (more : ∀ r, T r → U r) (still : ∀ d, Counts g U d → gives d = false → Counts g T d) {w k n a} (st : Stands g (Counts g T) w k n a) : Stands g (Counts g U) w k n a := by
  have step : ∀ {w k n a}, (∀ q, height q < seat a → Counts g T q → Counts g U q) → Stands g (Counts g T) w k n a → Stands g (Counts g U) w k n a := fun up ⟨ha, ab, al, cv, b, tb, all⟩ =>
    ⟨up _ (lower ab al) ha, ab, al, cv, b, through_up ab (fun q l _ => up q l) tb, fun d hd en => all d ⟨still d hd.1 hd.2.2.1, hd.2.1, hd.2.2.1, fun c hc abc alc ov =>
      hd.2.2.2 c (up c (Nat.lt_of_le_of_lt ov.2.1 en.1) hc) abc alc ov⟩ en⟩
  have up : ∀ q, Counts g T q → Counts g U q := by
    refine byHeight fun q ih c => ?_
    rw [counts_iff] at c ⊢
    exact ⟨⟨more q c.1.1, c.1.2⟩, c.2.imp id fun ⟨a, s, wi⟩ => ⟨a, step (fun x lt => ih x (Nat.lt_of_lt_of_le lt wi.1)) s, wi⟩⟩
  exact step (fun q _ => up q) st
theorem lines_RIGHTS_39 (g : Grouping) : RIGHTS_39 g (ranks g) := by
  intro h p w x k ex ok
  have exact_ : ∀ h n, Has g (At h p) w n x ↔ w = 0 ∨ ∃ r, Gives g (Counting (ranks g) h p) w n x r := fun h n => has_gives.trans (or_congr .rfl (exists_congr fun _ => gives_iff.symm))
  have prevails : ∀ d more, StaysOut g ok w k d →
      (∀ s, Here more s → s.part = p → height d ≤ height s ∧ (s.who ≠ d.who ∨ d.name ∉ s.heard) ∨ About g s w k ∧ gives s = true ∧ d.name ∉ s.heard ∧ height d < seat s ∨ aboutRight s = false) →
      ¬ (ranks g).now (more ++ h) w p x ∧ ∀ r, r.who = w → r.part = p → r.name ∉ known d → ¬ (ranks g).may (more ++ h) r x := fun d more so q => by
    have out := fun n nk => stays_out (U := At (more ++ h) p) (stays_iff.mp so) (fun s a => ⟨⟨List.mem_append_right _ a.1.1, a.1.2⟩, a.2⟩)
      (fun s a n r => (q s (at_later a n).1 a.2).imp id fun z => z.resolve_right fun e => by rw [e] at r; cases r) n nk ex
    exact ⟨out none (fun _ e => by cases e), fun r e1 e2 nk => by subst e1 e2; exact out (some r) (fun _ e => by cases e; exact nk)⟩
  refine ⟨⟨exact_ h none, fun r e1 e2 => ?_⟩, prevails, fun r d e sd se e1 e2 y => ?_, fun s al still => ?_⟩
  · subst e2; rw [← e1]; rw [← e1] at exact_; exact exact_ h (some r)
  · have one := fun d sd => Classical.byContradiction fun nk => (prevails d [] sd (fun _ m => by cases m.1)).2 r e1 e2 nk y
    exact ⟨one d sd, one e se⟩
  · have up : ∀ n, Has g (At h p) w n x → Has g (At (.record s :: h) p) w n x := fun n => Or.imp id fun ⟨j, e, a, st, z⟩ => ⟨j, e, a, grows (fun r a => ⟨⟨.tail _ a.1.1, a.1.2⟩, a.2⟩) (fun d c gd => ?_) st, z⟩
    · exact ⟨up none, fun r e1 e2 => by subst e1 e2; exact up (some r)⟩
    · have ar := target_right c.is.choose_spec.choose_spec.1
      have c' := (counting ar).mpr c
      exact (counting ar).mp ⟨still d gd ar c'.1, c'.2⟩
theorem lines_RIGHTS_12 (g : Grouping) : RIGHTS_12 g (ranks g) := by
  intro h s p w x k ex sp ab al nf others uf New
  subst sp
  -- Which other words count about this right is the same.
  have cn : ∀ q, q ≠ s → About g q w k → (Counts g (At (.record s :: h) s.part) q ↔ Counts g (At h s.part) q) := fun q ne aq => by
    by_cases km : k = .manage
    · exact ((counting_about aq).symm.trans (others km q ne aq)).trans (counting_about aq)
    · by_cases d : s.doc = home
      · rw [at_here d]; exact others_count (fun v a => km (ab.one a).2) q ne
      · rw [at_other fun c => d c.1]
  have uf : ∀ r, Counts g (At h s.part) r → About g r w k → GoesOn g r s → r.who = 0 := fun r c a => uf r ((counting_about a).mpr c)
  have ends : ∀ d, Ending g (Counting (ranks g) h s.part) w k d → Ending g (Counts g (At (.record s :: h) s.part)) w k d := fun d e => by
    have ne : ∀ {q}, gives q = false → q ≠ s := fun a e => by rw [e, al] at a; cases a
    exact ⟨(cn d (ne e.2.2.1) e.2.1).mpr ((counting_about e.2.1).mp e.1), e.2.1, e.2.2.1, fun c hc abc alc => e.2.2.2 c ((counting_about abc).mpr ((cn c (ne alc) abc).mp hc)) abc alc⟩
  have main : ∀ n, (∃ d, New d ∧ ∀ c, n = some c → c.name ∉ known d) → ¬ Has g (At h s.part) w n x → ¬ Has g (At (.record s :: h) s.part) w n x := by
    rintro n ⟨d, ⟨en, lt, deaf⟩, nk⟩ no (f | ⟨j, e, r, st, z⟩)
    · exact nf f
    rw [ex] at e; cases e
    by_cases rs : r = s
    · subst rs
      obtain ⟨_, _, all⟩ := st.2.2.2.2
      obtain ⟨c, hc, m⟩ := all d (ends d en) ⟨lt, fun q => deaf q.1⟩
      exact nk c hc m
    refine no (.inr ⟨k, ex, r, ?_, z⟩)
    obtain ⟨hr, abr, alr, cv, b, tb, all⟩ := st
    have hh := (cn r rs abr).mp hr
    have ends' : ∀ d, Ending g (Counts g (At h s.part)) w k d → Ending g (Counts g (At (.record s :: h) s.part)) w k d := fun d e => ends d ((ending_same fun _ a => counting_about a).mpr e)
    by_cases bs : b = s
    · subst bs
      refine ⟨hh, abr, alr, cv, r, .inl rfl, fun d e re => all d (ends' d e) ⟨re.1, fun q => re.2 ⟨q.1, .inl ?_⟩⟩⟩
      exact first_lifts e.1 abr.2 (tb.elim (fun e => absurd e.symm rs) fun ⟨_, _, go⟩ => uf r hh abr go) q.1
    · exact ⟨hh, abr, alr, cv, b, tb.imp id fun ⟨c, hb, go⟩ => ⟨c, (cn b bs (go.about abr)).mp hb, go⟩, fun d e => all d (ends' d e)⟩
  refine ⟨fun ⟨d, n⟩ => main none ⟨d, n, fun _ e => by cases e⟩, fun r e1 e2 ⟨d, n, nk⟩ no y => ?_⟩
  subst e1
  exact main (some r) ⟨d, n, fun _ e => by cases e; exact nk⟩ (e2 ▸ no) (e2 ▸ y)
theorem lines_RIGHTS_13 (g : Grouping) : RIGHTS_13 g (ranks g) := by
  intro h s p
  have up : ∀ w n x b, Gives g (Counting (ranks g) h p) w n x b → seat b ≤ height s → Has g (At (.record s :: h) p) w n x := fun w n x b gb le => by
    obtain ⟨k, e, st, z⟩ := gives_iff.mp gb
    refine .inr ⟨k, e, b, ?_, z⟩
    by_cases d : s.doc = home
    · rw [at_here d]; exact (above_stands le).mpr st
    · rw [at_other fun c => d c.1]; exact st
  refine ⟨fun d w x k ex so le ne => ?_, fun w x i => i.elim .inl fun ⟨b, gb, le⟩ => up w none x b gb le, fun r x e i => ?_, fun q ar e c le => ?_, fun c ar => ?_, fun w x k ex c ab new nf => ⟨fun al low => ?_, fun al pa all => ?_⟩⟩
  · exact ((lines_RIGHTS_39 g h p w x k ex).2.1 d [.record s] so fun t m _ => by cases List.mem_singleton.mp m.1; exact .inl ⟨le, ne⟩)
  · show Has g (At (.record s :: h) r.part) _ _ _; rw [e]; exact i.elim .inl fun ⟨b, gb, le⟩ => up _ _ _ b gb le
  · by_cases qs : q = s
    · subst qs
      by_cases d : q.doc = home
      · have hq : At h q.part q := ⟨c.1, rfl⟩
        have : At (.record q :: h) q.part = At h q.part := by rw [at_here d]; exact funext fun r => propext (or_iff_right_of_imp fun e => e ▸ hq)
        exact ⟨⟨.head _, d⟩, by show Says g (At (.record q :: h) q.part) q; rw [this]; exact c.2⟩
      · exact absurd c.1.2 d
    have c' := (counting (p := p) ar).mp ⟨c, e⟩
    refine ((counting (p := p) ar).mpr ?_).1
    by_cases d : s.doc = home
    · rw [at_here d]; exact (above_stays q qs le).mpr c'
    · rw [at_other fun c => d c.1]; exact c'
  · have c' := (counting (p := p) ar).mp ⟨c, rfl⟩
    exact (counts_iff.mp c').2.imp id fun ⟨b, st, wi⟩ => ⟨b, (stands_same fun _ _ ab => counting_about ab).mpr st, wi.1⟩
  · -- It ends whatever they have from below it.
    have c' := (counting_about (p := p) ab).mp ⟨c, rfl⟩
    rintro (f | ⟨j, e, r, st, _⟩)
    · exact nf f
    rw [ex] at e; cases e
    obtain ⟨_, _, all⟩ := st.2.2.2.2
    have old : ∀ q, At (.record s :: h) p q → s.name ∉ q.heard := fun q a m => by
      rcases List.mem_cons.mp a.1.1 with e | i
      · cases e; exact ab.2.1 (List.mem_append_right _ m)
      · exact new q ⟨i, a.1.2⟩ m
    obtain ⟨_, e, _⟩ := all s ⟨c', ab, al, fun q hq _ _ ov => old q hq.here ov.1⟩ ⟨low r ((counting_about st.2.1).mpr st.1) st.2.1 st.2.2.1, fun q => old r st.1.here q.1⟩
    cases e
  · have c' := (counting_about (p := p) ab).mp ⟨c, rfl⟩
    refine .inr ⟨k, ex, s, ⟨c', ab, al, fun _ e => (by cases e), s, .inl rfl, fun d en re => absurd ?_ re.2⟩, pa⟩
    have l := all d ((ending_same fun _ a => counting_about a).mpr en) re.1
    exact ⟨l.1, .inl l⟩
end Ecrdt.One
