import RowHands
/-! **Late words, where managers have ranks and the first place can change hands.** Whoever is out says nothing that counts, whatever date it claims, and whoever had named it. What is not a matter of this are the words by which the first place itself goes on (`Word.passes`): these are said by whoever is asked, and who need not manage (`RIGHTS_34`, `RIGHTS_15`). -/
namespace Ecrdt.One
open Ranks (places height seat gives past known target aboutRight more)
namespace Placed
variable {F : Founding} {g : Grouping} {h : List Fact} {p : Part}
/-- One more word that passes no place on, and that nobody who handed theirs on has listed, says nothing about who stands first, nor about what stays of those who stood there. -/
theorem line_late {s : Record} (no : ∀ v, s.body = .says v → v.passes = false) (un : ∀ r x k l, Here h r → r.body = .says (.hand x k l) → s.name ∉ l) (p) : line F (.record s :: h) p = line F h p := by
  have up : ∀ r, all_ h r → all_ (.record s :: h) r := fun r a => at_cons.mpr (.inr a)
  have down : ∀ {r v}, all_ (.record s :: h) r → r.body = .says v → v.passes = true → all_ h r := fun a b t => (at_cons.mp a).resolve_left fun ⟨e, _⟩ => by subst e; rw [no _ b] at t; cases t
  have yes : ∀ n d w, Yes (all_ (.record s :: h)) n d w → Yes (all_ h) n d w := fun n d w ⟨a, e, x, y, b, z⟩ => ⟨a, e, down x b rfl, y, b, z⟩
  have less := going_less (F := F) (handed_up up) (followed_up up) fun n C x _ e => ⟨fun ⟨a, ⟨t, b, c, q, m⟩, ⟨k, l, d⟩, y⟩ => ⟨down a d.1 rfl, ⟨t, b, c, q, half_up (fun _ => And.imp (yes _ _ _) (wanted_of fun _ a b => down a b rfl)) m⟩, ⟨k, l, d⟩, y.imp id (yes _ _ _)⟩,
    fun ⟨a, b, N, c, t, d, i, j, k, tk⟩ => ⟨down a tk.choose_spec.choose_spec.2.1 rfl, b, N, down c tk.choose_spec.choose_spec.1 rfl, t, d, i, j, k, took_up yes tk⟩⟩
  refine line_same less fun m t C r at_ af => ?_
  refine forall_congr' fun x => forall_congr' fun k => forall_congr' fun l => forall_congr' fun bC => or_congr .rfl (exists_congr fun d => exists_congr fun m => ?_)
  constructor
  · rintro ⟨a, c1, c2, c3, c4, c5, b, z⟩
    refine ⟨⟨(List.mem_cons.mp a.1).resolve_left fun e => ?_, a.2⟩, c1, c2, c3, c4, c5, b, z⟩
    cases e
    obtain ⟨n, t', u, _, a1, a2, a3, _⟩ := af
    obtain ⟨i, _, c⟩ := came a2 a3
    have hC : all_ h C := by
      rcases c.choose_spec.1.1 with c | c
      · exact c.1
      · exact c.1
    exact un C x k l hC.1 bC c5
  · rintro ⟨a, z⟩; exact ⟨⟨.tail _ a.1, a.2⟩, z⟩
theorem line_lates (p) : ∀ {T : List Record}, (∀ t ∈ T, ∀ v, t.body = .says v → v.passes = false) → (∀ t ∈ T, ∀ r x k l, Here h r → r.body = .says (.hand x k l) → t.name ∉ l) → line F (T.map .record ++ h) p = line F h p
  | [], _, _ => rfl
  | t :: T, no, un => by
    have ih := line_lates p (T := T) (fun u m => no u (.tail _ m)) fun u m => un u (.tail _ m)
    have one : line F (.record t :: (T.map .record ++ h)) p = line F (T.map .record ++ h) p := line_late (no t (.head _)) (fun r x k l hr b => by
      rcases List.mem_append.mp hr.1 with m | m
      · obtain ⟨u, i, e⟩ := List.mem_map.mp m
        injection e with e; subst e
        have := no u (.tail _ i) _ b; cases this
      · exact un t (.head _) r x k l ⟨m, hr.2⟩ b) p
    rw [List.map_cons, List.cons_append, one, ih]
open Classical in
/-- Whoever said it from the first place, and handed nothing on, still stands there, or was followed. -/
theorem stands_low {m : Nat} {w : Who} (s : Stands_ F h m w) : ∃ k, (line F h p).at_ w = some k ∧ k ≤ m := by
  obtain ⟨k, e⟩ := stands_at (p := p) s
  refine ⟨k, e, Nat.le_of_not_lt fun l => ?_⟩
  have e' : (List.range (stood F (all_ h)).length).find? (fun m => decide (Stands_ F h m w)) = some k := e
  have := (List.find?_eq_some_iff_append.mp e').2
  obtain ⟨as, bs, eq, no⟩ := this
  have mk : m ∈ as := by
    have lk : k < (stood F (all_ h)).length := get_lt s.choose_spec.1 |> fun _ => (line_good h p).at_lt e
    have mr : m ∈ as ++ k :: bs := eq ▸ List.mem_range.mpr (Nat.lt_trans l lk)
    have sorted : (as ++ k :: bs).Pairwise (· < ·) := eq ▸ List.pairwise_lt_range
    rcases List.mem_append.mp mr with x | x
    · exact x
    · rcases List.mem_cons.mp x with x | x
      · omega
      · have := (List.pairwise_cons.mp (List.pairwise_append.mp sorted).2.1).1 m x; omega
  have := no m mk; simp [s] at this
/-- **Whoever is out says nothing that counts.** So nothing changes. -/
theorem placed_late {T : List Record} (late : (placed F g).Late h p T) : line F (T.map .record ++ h) p = line F h p ∧ ∀ q, Counts (line F h p) g (At (T.map .record ++ h) p) q ↔ Counts (line F h p) g (At h p) q := by
  obtain ⟨_, out, new, no⟩ := late
  have ln := line_lates (F := F) (h := h) p (fun t m v b => (no t m v b).2) (fun t m r x k l hr b i => (new t m r hr).2.2.2 (by unfold Record.speaksOf; rw [b]; exact i))
  refine ⟨ln, ?_⟩
  have G := line_good (F := F) h p
  have mem : ∀ {q}, At (T.map .record ++ h) p q ↔ At h p q ∨ q ∈ T ∧ q.part = p := fun {q} => by
    constructor
    · rintro ⟨⟨m, d⟩, e⟩
      rcases List.mem_append.mp m with m | m
      · obtain ⟨_, m, z⟩ := List.mem_map.mp m; cases z; exact .inr ⟨m, e⟩
      · exact .inl ⟨⟨m, d⟩, e⟩
    · rintro (⟨⟨m, d⟩, e⟩ | ⟨m, e⟩)
      · exact ⟨⟨List.mem_append_right _ m, d⟩, e⟩
      · exact ⟨⟨List.mem_append_left _ (List.mem_map.mpr ⟨q, m, rfl⟩), (out q m).1⟩, e⟩
  have not_ : ∀ {q}, q ∈ T → ¬ At h p q := fun {q} m a => (new q m q a.1).1 rfl
  have known_ : ∀ {t d}, t ∈ T → Here h d → t.name ∉ known d := fun {t d} m a k => by
    have ⟨_, n1, n2, _⟩ := new t m d a
    unfold known at k; unfold Record.honours at n1; unfold Record.takesIn at n2
    split at k
    · rename_i b; rw [b] at n2; exact n2 k
    · rename_i b; rw [b] at n1; exact n1 k
    · cases k
  refine byHeight (S := line F h p) fun q ih => ?_
  by_cases mt : q ∈ T
  · refine ⟨fun k => ?_, fun k => absurd k.here (not_ mt)⟩
    exfalso
    have ⟨_, up⟩ := (counts_iff G).mp k
    -- What ends their place, from higher up, is as it was.
    have en_ : ∀ {d w}, lvl (line F h p) d < lvl (line F h p) q → Ending (line F h p) g (Counts (line F h p) g (At h p)) w .manage d → Ending (line F h p) g (Counts (line F h p) g (At (T.map .record ++ h) p)) w .manage d := fun {d w} l en =>
      ⟨(ih d l).mpr en.1, en.2.1, en.2.2.1, fun c kc abc alc li => en.2.2.2 c ((ih c (Nat.lt_of_le_of_lt li.2.1 l)).mp kc) abc alc li⟩
    refine (out q mt).2.1 (.inr ⟨nofun, ?_⟩)
    rcases up with ⟨m, e, z⟩ | ⟨a, st, wi⟩
    · refine .inl ?_
      obtain ⟨s, at_, w, nm, y⟩ := of_some e
      have free : ¬ Fixed F h q := by
        rintro (⟨V, ⟨_, _, c⟩, b, _⟩ | ⟨C, x, k, l, _, ⟨_, _, c⟩, b, i, _⟩)
        · have hV : all_ h V := by rcases c.choose_spec.1.1 with c | c <;> exact c.1
          exact (new q mt V hV.1).2.2.2 (by unfold Record.speaksOf; rw [b]; exact .head _)
        · have hC : all_ h C := by rcases c.choose_spec.1.1 with c | c <;> exact c.1
          exact (new q mt C hC.1).2.2.2 (by unfold Record.speaksOf; rw [b]; exact i)
      have still : ∀ C, ¬ Gave (stood F (all_ h)) m C := fun C gv => by
        have st := y.resolve_left free C gv
        obtain ⟨n, t, u, _, a1, a2, a3, ⟨x, k, l, b⟩, _⟩ := gv
        obtain ⟨_, _, c⟩ := came a2 a3
        have hC : all_ h C := by rcases c.choose_spec.1.1 with c | c <;> exact c.1
        rcases st x k l b with i | ⟨d, m', hd, _, _, _, _, _, bd, i⟩
        · exact (new q mt C hC.1).2.2.2 (by unfold Record.speaksOf; rw [b]; exact i)
        · exact (new q mt d hd).2.1 (by unfold Record.honours; rw [bd]; exact i)
      obtain ⟨k', ek, le⟩ := stands_low (p := p) ⟨s, at_, w, still⟩
      refine ⟨k', ek, .inr fun j d ej en l => ?_⟩
      rw [g.manage] at ej; cases ej
      have ld : lvl (line F h p) d < m := Nat.lt_of_lt_of_le l le
      rcases z with ⟨c, ec, f⟩ | z
      · cases ec; exact absurd f free
      · obtain ⟨c, ec, kn⟩ := z .manage d rfl (en_ (Nat.lt_of_lt_of_le ld (lvl_from G e)) en) ld
        cases ec; exact absurd kn (known_ mt en.1.here.1)
    · refine .inr ⟨.manage, g.manage, a, ?_, nofun⟩
      obtain ⟨ka, ab, al, _, b, tb, all⟩ := st
      have low : ∀ {c}, lvl (line F h p) c < top (line F h p) a → (Counts (line F h p) g (At (T.map .record ++ h) p) c ↔ Counts (line F h p) g (At h p) c) := fun {c} l => ih c (Nat.lt_of_lt_of_le l wi.1)
      refine ⟨(low (lower G ab al)).mp ka, ab, al, none_some, b, tb.imp id fun ⟨_, kb, go⟩ => ⟨none_some, (low (goesOn_lower G ab go)).mp kb, go⟩, fun d en re => ?_⟩
      obtain ⟨c, e, kn⟩ := all d (en_ (Nat.lt_of_lt_of_le re.1 wi.1) en) re
      cases e; exact absurd kn (known_ mt en.1.here.1)
  · rw [counts_iff G, counts_iff G]
    refine and_congr (and_congr_left fun _ => mem.trans (or_iff_left fun z => mt z.1)) (or_congr (keeps_own G fun c l _ _ _ => ih c l) (exists_congr fun a => and_congr_left fun wi => stands_same G fun c l _ => ih c (Nat.lt_of_lt_of_le l wi.1)))
theorem placed_same {T : List Record} (late : (placed F g).Late h p T) (v : Who) (x : Right) : (placed F g).now (T.map .record ++ h) v p x ↔ (placed F g).now h v p x := by
  have ⟨l, c⟩ := placed_late late
  exact hasR_all l (fun q => by rw [l]; exact c q) v none x
end Placed
/-- **So these lines hold for ranks as well**, whoever stands first, also if somebody had named what turns up. That it takes several is a choice for managers who are all equal. -/
theorem placed_hands (F : Founding) (g : Grouping) : (Placed.placed F g).Hands true where
  worst _ _ late _ _ v := ⟨fun z => .inl ⟨(Placed.placed_same late v .manage).mpr z.1, id⟩, fun z => .inl ⟨fun n => z.1 ((Placed.placed_same late v .manage).mp n), id⟩⟩
  half _ _ _ _ late _ _ v := ⟨Placed.placed_same late v .manage, .rfl⟩
  many two := absurd two (Nat.lt_irrefl 1)
theorem standing_hands (F : Founding) (g : Grouping) : (standing F g).Hands true := (two_hands _ _).hands ((raising_hands _).hands ((entries_hands _).hands (placed_hands F g)))
end Ecrdt.One
