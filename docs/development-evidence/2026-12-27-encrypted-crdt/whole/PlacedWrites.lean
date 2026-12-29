import PlacedMeets
/-! The second half of `PlacedMeets`: the nine laws about what a device writes, one by one, and all of them together. -/
namespace Ecrdt.One
open Ranks (places height seat gives past known target aboutRight more)
namespace Placed
variable {F : Founding} {g : Grouping} {h : List Fact}

/-- **A word that takes a right, and that nobody had named, changes nothing about who stands first**, nor about any handing over. -/
theorem new_same {s : Record} {v x} (b : s.body = .says v) (t : v.takes = some x) (new : ∀ r, Here h r → s.name ∉ r.speaksOf) :
    (∀ p, line F (.record s :: h) p = line F h p) ∧ ∀ r, Here h r → (InForce F (.record s :: h) r ↔ InForce F h r) := by
  have up : ∀ {p} r, At h p r → At (.record s :: h) p r := fun r a => at_cons.mpr (.inr a)
  have not_s : ∀ {r w}, r.body = .says w → w.takes = none → r ≠ s := fun e n q => by subst q; rw [b] at e; cases e; rw [t] at n; cases n
  have down : ∀ {p r w}, At (.record s :: h) p r → r.body = .says w → w.takes = none → At h p r := fun a e n => (at_cons.mp a).resolve_left fun q => not_s e n q.1
  have yes : ∀ {p n d w}, Yes (At (.record s :: h) p) n d w → Yes (At h p) n d w := fun ⟨a, e', b, c, d, e⟩ => ⟨a, e', down b d rfl, c, d, e⟩
  -- What it names cannot be this one.
  have naming : ∀ {p N V}, Here h V → At (.record s :: h) p N → V.body = .says (.takeOver N.name) → At h p N := fun hV a bV => (at_cons.mp a).resolve_left fun ⟨e, _⟩ => by
    subst e; exact new _ hV (by unfold Record.speaksOf; rw [bV]; exact .head _)
  have less := going_less (F := F) (T := all_ h) (U := all_ (.record s :: h)) (handed_up up) (followed_up up) fun n C z _ e => ⟨fun ⟨a, ⟨u, b, c, q, m⟩, ⟨k, l, d⟩, y⟩ => ⟨down a d.1 rfl, ⟨u, b, c, q, half_up (fun _ => And.imp yes (wanted_of fun _ a b => down a b rfl)) m⟩, ⟨k, l, d⟩, y.imp id yes⟩,
    fun ⟨a, b, N, c, u, d, i, j, k, tk⟩ => have a' := down a tk.choose_spec.choose_spec.2.1 rfl; ⟨a', b, N, naming a'.1 c tk.choose_spec.choose_spec.2.1, u, d, i, j, k, took_up (fun _ _ _ => yes) tk⟩⟩
  refine ⟨fun p => line_same less fun m st C r at_ af => forall_congr' fun x => forall_congr' fun k => forall_congr' fun l => forall_congr' fun bC => or_congr .rfl (exists_congr fun d => exists_congr fun m' => ?_), fun r hr => ?_⟩
  · refine ⟨fun ⟨a, c1, c2, c3, c4, c5, z⟩ => ⟨⟨(List.mem_cons.mp a.1).resolve_left fun e => ?_, a.2⟩, c1, c2, c3, c4, c5, z⟩, fun ⟨a, z⟩ => ⟨⟨.tail _ a.1, a.2⟩, z⟩⟩
    cases e
    obtain ⟨n, _, u, _, _, a2, a3, _⟩ := af
    exact new C (stood_all u (List.mem_of_getElem? a2) C a3).1 (by unfold Record.speaksOf; rw [bC]; exact c5)
  · have used : Used F (.record s :: h) r ↔ Used F h r := exists_congr fun n => exists_congr fun y => by rw [(less n).2]
    unfold InForce; rw [used]
/-- By a word that was used somebody came, and it counts. -/
theorem used_counts {C : Record} (u : Used F h C) : Counting_ F g h C := by
  obtain ⟨n, x, c⟩ := u
  have c0 := c
  rcases c.choose_spec.1.1 with c | c
  · obtain ⟨a, _, ⟨k, l, b, _⟩, _⟩ := c
    refine ⟨a.1, ⟨_, b⟩, ?_⟩
    rw [ite_eq_right (by unfold aboutRight; rw [b]; exact nofun)]
    exact ⟨fun v x e t => (by rw [b] at e; cases e; cases t), fun _ => ⟨a.2, n, x, c0⟩⟩
  · obtain ⟨a, _, N, hN, _, _, _, _, z, tk⟩ := c
    have b := tk.choose_spec.choose_spec.2.1
    refine ⟨a.1, ⟨_, b⟩, ?_⟩
    rw [ite_eq_right (by unfold aboutRight; rw [b]; exact nofun)]
    exact ⟨fun v x e t => (by rw [b] at e; cases e; cases t), fun _ => ⟨a.2, n, x, c0⟩⟩
theorem fixed_bears {r : Record} (f : Fixed F h r) : (placed F g).Bears h r := by
  rcases f with ⟨V, u, b, _⟩ | ⟨C, x, k, l, m, u, b, i, w, z⟩
  · exact ⟨V, used_counts u, .inl b⟩
  · exact ⟨C, used_counts u, .inr ⟨x, k, l, m, b, i, w.symm, z⟩⟩
/-- Whoever stands in the first place, and names that place, says it from there, if nobody had spoken of what they say. -/
theorem own_of {p : Part} {r : Record} {m} (e : (line F h p).at_ r.who = some m) (ci : ∀ t ∈ stood F (all_ h), t.who = r.who → ∀ n ∈ t.names, n ∈ r.under)
    (new : ∀ q, Here h q → r.name ∉ q.speaksOf ∧ r.name ∉ q.honours) : (line F h p).of_ r = some m := by
  classical
  have ⟨s, a, w, no⟩ := at_some e
  have sm : Said F h p m r := ⟨s, a, w, ci s (List.mem_of_getElem? a) w.symm, .inr fun C g => absurd g (no C)⟩
  have least := (List.find?_range_eq_some.mp (show (List.range _).find? (fun m => decide (Stands_ F h m r.who)) = some m from e)).2.2
  refine List.find?_range_eq_some.mpr ⟨decide_eq_true sm, List.mem_range.mpr (get_lt a), fun j l => ?_⟩
  have nj := least j l
  simp only [Bool.not_eq_true', decide_eq_false_iff_not] at nj ⊢
  rintro ⟨s', a', w', _, z⟩
  -- Then somebody handed that place on, and would have listed this.
  refine nj ⟨s', a', w', fun C gC => ?_⟩
  have ⟨_, _, u, _, _, a2, a3, ⟨x, k, l', b⟩, _⟩ := gC
  have hC : Here h C := (stood_all u (List.mem_of_getElem? a2) C a3).1
  rcases z with (⟨V, ⟨n, y, c⟩, bV, _⟩ | ⟨V, x, k, l, _, ⟨n, y, c⟩, bV, i, _⟩) | z
  · exact (new V (comes_there c).1).1 (by unfold Record.speaksOf; rw [bV]; exact .head _)
  · exact (new V (comes_there c).1).1 (by unfold Record.speaksOf; rw [bV]; exact i)
  · rcases z C gC x k l' b with i | ⟨d, m', hd, _, _, _, _, _, bd, i⟩
    · exact (new C hC).1 (by unfold Record.speaksOf; rw [b]; exact i)
    · exact (new d hd).2 (by unfold Record.honours; rw [bd]; exact i)
theorem mem_cites {w p x k} {a : Record} (e : g.of x = some k) (st : Stands (line F h p) g (Counts (line F h p) g (At h p)) w k none a) : a.name ∈ (placed F g).cites h w p x := by
  classical
  exact List.mem_append_right _ (List.mem_filterMap.mpr ⟨.record a, st.1.here.1.1, ite_eq_left ⟨k, e, st⟩⟩)
theorem name_cites {w p x} {t : Stood} (m : t ∈ stood F (all_ h)) (e : t.who = w) {n} (i : n ∈ t.names) : n ∈ (placed F g).cites h w p x := by
  classical
  exact List.mem_append_left _ (List.mem_flatMap.mpr ⟨t, List.mem_filter.mpr ⟨m, decide_eq_true e⟩, i⟩)
theorem untold_ {n : Name} {r : Record} (no : n ∉ r.told) : n ∉ r.speaksOf ∧ n ∉ r.honours := by
  unfold Record.told at no; simp only [List.mem_append, not_or] at no; exact ⟨no.2, no.1.1.2⟩
/-- Whoever has it from the first place has it for what they write as they should. -/
theorem keeps_cited {r : Record} {y : Right} (pr : (placed F g).Proper h r y) {k ok} (z : Keeps (line F h r.part) g ok r.who k none) :
    ∃ m, (line F h r.part).of_ r = some m ∧ ∀ j d, k = some j → Ending (line F h r.part) g ok r.who j d → ¬ lvl (line F h r.part) d < m := by
  obtain ⟨m, e, z⟩ := z
  refine ⟨m, own_of e (fun t mt et n i => pr.cites n (name_cites mt et i)) fun q hq => untold_ (pr.new q ⟨.inl hq.1, hq.2⟩).2, fun j d ej en l => ?_⟩
  rcases z with ⟨_, e, _⟩ | z
  · cases e
  · obtain ⟨_, e, _⟩ := z j d ej en l; cases e
theorem cited_ {r : Record} {x} (now : HasR F g h r.part r.who none x) (pr : (placed F g).Proper h r x) : HasR F g h r.part r.who (some r) x := by
  rcases now with z | ⟨ne, z | ⟨k, e, a, st, z⟩⟩
  · exact .inl z
  · obtain ⟨m, e, no⟩ := keeps_cited pr z
    exact .inr ⟨ne, .inl ⟨m, e, .inr fun j d ej en l => absurd l (no j d ej en)⟩⟩
  · exact .inr ⟨ne, .inr ⟨k, e, a, speaks.stands_cited st (pr.cites _ (mem_cites e st)), z⟩⟩
/-- The same record, said from another place, is written as it should be too. -/
theorem from_told (s : Record) (q : List Nat) : (s.from_ q).told = s.told := by
  unfold Record.told Record.honours Record.takesIn Record.speaksOf Record.from_
  cases b : s.body with
  | does _ => rfl
  | says v => cases v <;> rfl
theorem from_proper {s : Record} {x : Right} (pr : (placed F g).Proper h s x) (q : List Nat) : (placed F g).Proper h (s.from_ q) x :=
  ⟨pr.here, trivial, pr.cites, pr.hears, by rw [from_told]; exact pr.itself, pr.new⟩
theorem placed_said {s : Record} {v x} (b : s.body = .says v) (t : v.takes = some x) (plain : ∀ w y, ((∃ t q, v = .give w y t q) ∨ ∃ l, v = .stop w y l) → y.plain = true)
    (now : HasR F g h s.part s.who none x) (pr : (placed F g).Proper h s x) : ∃ q, (placed F g).counts (.record (s.from_ q) :: h) (s.from_ q) := by
  have G := line_good (F := F) h s.part
  have newR : ∀ q r, Here h r → (s.from_ q).name ∉ r.speaksOf := fun q r a => (untold_ (pr.new r ⟨.inl a.1, a.2⟩).2).1
  have bodies := fun q => Ranks.from_body s q
  have keep_t : ∀ q, ∃ v', (s.from_ q).body = .says v' ∧ v'.takes = some x := fun q => by
    by_cases r : ∃ w y l q0, v = .give w y l q0
    · obtain ⟨w, y, l, q0, rfl⟩ := r; exact ⟨_, (bodies q).1 _ _ _ _ b, t⟩
    · exact ⟨v, ((bodies q).2 fun w y l q0 e => by rw [b] at e; cases e; exact r ⟨_, _, _, _, rfl⟩).trans b, t⟩
  have ln : ∀ q p, line F (.record (s.from_ q) :: h) p = line F h p := fun q p => by obtain ⟨v', b', t'⟩ := keep_t q; exact (new_same b' t' (newR q)).1 p
  have here_ : ∀ q, At (.record (s.from_ q) :: h) s.part = more (s.from_ q) (At h s.part) := fun q => at_here (s := s.from_ q) pr.here
  -- Where to say it from, for a word about a right.
  have from_ : x = .manage → ∃ n : Nat, ∀ q, height (s.from_ q) = n → past (s.from_ q) = false → (∃ m, (line F h s.part).of_ (s.from_ q) = some m ∧ ∀ d, Ending (line F h s.part) g (Counts (line F h s.part) g (At h s.part)) s.who .manage d → ¬ lvl (line F h s.part) d < m) ∨
      ∃ a, Stands (line F h s.part) g (Counts (line F h s.part) g (At h s.part)) s.who .manage none a ∧ a.name ∈ s.under ∧ top (line F h s.part) a ≤ lvl (line F h s.part) (s.from_ q) ∧ past (s.from_ q) = false := fun e => by
    subst e
    rcases now with ⟨e, _⟩ | ⟨_, z | ⟨k, e, a, st, _⟩⟩
    · cases e
    · rw [g.manage] at z
      exact ⟨0, fun q _ _ => .inl (have ⟨m, e, no⟩ := keeps_cited (from_proper pr q) z; ⟨m, e, fun d => no _ d rfl⟩)⟩
    · rw [g.manage] at e; cases e
      have up := st.2.1.2.2 st.2.2.1
      refine ⟨seat a, fun q hq pa => .inr ⟨a, st, pr.cites _ (mem_cites g.manage st), ?_, pa⟩⟩
      rw [lvl_low (by omega), hq]; exact Nat.le_refl _
  by_cases r : (∃ w y l q, v = .give w y l q) ∨ ∃ w y l, v = .stop w y l
  · have about_ : ∀ q w y, x = .manage → (∃ k, g.of y = some k ∧ target g (s.from_ q) = some (w, k)) → aboutRight (s.from_ q) = true → Fair (s.from_ q) → past (s.from_ q) = false →
        (∀ n, height (s.from_ q) = n → (∃ m, (line F h s.part).of_ (s.from_ q) = some m ∧ ∀ d, Ending (line F h s.part) g (Counts (line F h s.part) g (At h s.part)) s.who .manage d → ¬ lvl (line F h s.part) d < m) ∨
          ∃ a, Stands (line F h s.part) g (Counts (line F h s.part) g (At h s.part)) s.who .manage none a ∧ a.name ∈ s.under ∧ top (line F h s.part) a ≤ lvl (line F h s.part) (s.from_ q) ∧ past (s.from_ q) = false) →
        (placed F g).counts (.record (s.from_ q) :: h) (s.from_ q) := fun q w y _ ⟨k, _, tg⟩ ar fair _ by_ => by
      obtain ⟨v', b', _⟩ := keep_t q
      refine ⟨⟨.head _, pr.here⟩, ⟨_, b'⟩, ?_⟩
      rw [ite_eq_left ar]
      show Counts (line F (.record (s.from_ q) :: h) s.part) g (At (.record (s.from_ q) :: h) s.part) _
      rw [ln, here_]
      exact speaks G fair ⟨_, tg⟩ (by_ _ rfl)
    rcases r with ⟨w, y, l, q0, rfl⟩ | ⟨w, y, l, rfl⟩
    · obtain ⟨n, by_⟩ := from_ (by cases t; rfl)
      have pl := plain w y (.inl ⟨_, _, rfl⟩)
      have b' := (bodies [n, n + 1, 0]).1 _ _ _ _ b
      have p : places (s.from_ [n, n + 1, 0]) = [n, n + 1, 0] := by unfold places; rw [b']
      have hh : height (s.from_ [n, n + 1, 0]) = n := by unfold height; rw [p]; rfl
      have pa : past (s.from_ [n, n + 1, 0]) = false := by unfold past; rw [b']; cases y <;> first | rfl | cases pl
      obtain ⟨k, e⟩ := g.plain y pl
      refine ⟨_, about_ [n, n + 1, 0] w y (by cases t; rfl) ⟨k, e, by unfold target; rw [b']; simp only [e, Option.map]⟩ (by unfold aboutRight; rw [b']) ⟨pr.named.1, fun _ => ?_⟩ pa fun _ _ => by_ _ hh pa⟩
      rw [hh]; unfold seat; rw [p]; exact Nat.lt_succ_self n
    · obtain ⟨n, by_⟩ := from_ (by cases t; rfl)
      have pl := plain w y (.inr ⟨_, rfl⟩)
      have b' : (s.from_ [n]).body = .says (.stop w y l) := ((bodies [n]).2 fun _ _ _ _ e => by rw [b] at e; cases e).trans b
      have p : places (s.from_ [n]) = [n] := by unfold places; rw [b']; rfl
      have hh : height (s.from_ [n]) = n := by unfold height; rw [p]; rfl
      have pa : past (s.from_ [n]) = false := by unfold past; rw [b']
      obtain ⟨k, e⟩ := g.plain y pl
      exact ⟨_, about_ [n] w y (by cases t; rfl) ⟨k, e, by unfold target; rw [b']; simp only [e, Option.map]⟩ (by unfold aboutRight; rw [b']) ⟨pr.named.1, fun q => by unfold gives at q; rw [b'] at q; cases q⟩ pa fun _ _ => by_ _ hh pa⟩
  · have ⟨no1, no2⟩ := not_or.mp r
    have b' : (s.from_ []).body = .says v := ((bodies []).2 fun w y l q e => by rw [b] at e; cases e; exact no1 ⟨_, _, _, _, rfl⟩).trans b
    have ab : aboutRight (s.from_ []) = false := by
      unfold aboutRight; rw [b']; cases v <;> first | rfl | exact absurd ⟨_, _, _, _, rfl⟩ no1 | exact absurd ⟨_, _, _, rfl⟩ no2
    refine ⟨[], ⟨.head _, pr.here⟩, ⟨_, b'⟩, ?_⟩
    rw [ite_eq_right (by rw [ab]; exact nofun)]
    refine ⟨fun v' x' e t' => ?_, fun z => (by rcases z with ⟨_, _, _, e⟩ | ⟨_, e⟩ <;> rw [b'] at e <;> cases e <;> cases t)⟩
    rw [b'] at e; cases e; rw [t] at t'; cases t'
    refine (hasR_all (ln [] _) (fun q => ?_) _ _ _).mpr (cited_ (r := s.from_ []) now (from_proper pr []))
    show Counts (line F (.record (s.from_ []) :: h) s.part) g (At (.record (s.from_ []) :: h) s.part) q ↔ _
    rw [ln, here_]; exact aside G (no_target ab) q

/-- Whoever stands in the first place can put out anybody else, and let anybody in. -/
theorem placed_able (h : List Fact) (p : Part) (s : Record) (w x) {t0 : Stood} (e0 : (stood F (all_ h))[0]? = some t0) (at0 : (line F h p).at_ t0.who = some 0) (me : s.who = t0.who) (sp : s.part = p) (ne : w ≠ t0.who) (pl : x.plain = true) (pr : (placed F g).Proper h s .manage) :
    (∀ ns, s.body = .says (.stop w x ns) → ∃ q, (placed F g).ends (.record (s.from_ q) :: h) (s.from_ q) w p x) ∧
    ∀ t q', s.body = .says (.give w x t q') → ∃ q, (placed F g).now (.record (s.from_ q) :: h) w p x := by
  subst sp
  obtain ⟨k, ek⟩ := g.plain x pl
  have xs : x ≠ .settle := fun e => by subst e; cases pl
  have G := line_good (F := F) h s.part
  have newR : ∀ q r, Here h r → (s.from_ q).name ∉ r.speaksOf := fun q r a => (untold_ (pr.new r ⟨.inl a.1, a.2⟩).2).1
  have ⟨deaf, _⟩ := at_new (p := s.part) pr.named.2
  have here_ : ∀ q, At (.record (s.from_ q) :: h) s.part = more (s.from_ q) (At h s.part) := fun q => at_here (s := s.from_ q) pr.here
  have own0 : ∀ q, (line F h s.part).of_ (s.from_ q) = some 0 := fun q =>
    own_of (r := s.from_ q) (by rw [show (s.from_ q).who = t0.who from me]; exact at0) (fun t mt et n i => pr.cites n (name_cites mt et i)) fun r hr => untold_ (pr.new r ⟨.inl hr.1, hr.2⟩).2
  have none_ : ∀ d, Ending (line F h s.part) g (Counts (line F h s.part) g (At h s.part)) s.who .manage d → ¬ lvl (line F h s.part) d < 0 := fun _ _ => Nat.not_lt_zero _
  constructor
  · intro ns b
    have b' : (s.from_ [0]).body = .says (.stop w x ns) := ((Ranks.from_body s [0]).2 fun _ _ _ _ e => by rw [b] at e; cases e).trans b
    have p0 : height (s.from_ [0]) = 0 := by unfold height places; rw [b']; rfl
    have gv : gives (s.from_ [0]) = false := by unfold gives; rw [b']
    have tg : target g (s.from_ [0]) = some (w, k) := by unfold target; rw [b']; simp only [ek, Option.map]
    have fair : Fair (s.from_ [0]) := ⟨pr.named.1, fun e => by rw [gv] at e; cases e⟩
    have ln := (new_same (F := F) b' rfl (newR [0])).1 s.part
    have z := lvl_of (own0 [0]) p0
    refine ⟨[0], (show _ ∧ Reaching F g (.record (s.from_ [0]) :: h) s.part (s.from_ [0]) w x from ⟨rfl, xs, k, ek, ?_⟩)⟩
    rw [ln, here_ [0]]
    refine ⟨new_ending (speaks G fair ⟨_, tg⟩ (.inl ⟨0, own0 _, none_⟩)) ⟨tg, fair⟩ gv deaf, fun r _ ab al => ?_, fun m e => ?_, fun r m rw_ e => ?_⟩
    · rw [z]; exact Nat.lt_of_le_of_lt (Nat.zero_le _) (lower G ab al)
    · rw [z]; refine Nat.pos_of_ne_zero fun m0 => ?_
      subst m0; obtain ⟨_, a, b, _⟩ := at_some e; rw [e0] at a; cases a; exact ne b
    · rw [z]; refine Nat.pos_of_ne_zero fun m0 => ?_
      subst m0; obtain ⟨_, a, b, _⟩ := of_some e; rw [e0] at a; cases a; exact ne (rw_.symm.trans b)
  · intro t q' b
    have b' : (s.from_ [0, 1, 0]).body = .says (.give w x t [0, 1, 0]) := (Ranks.from_body s _).1 _ _ _ _ b
    have p0 : places (s.from_ [0, 1, 0]) = [0, 1, 0] := by unfold places; rw [b']
    have h0 : height (s.from_ [0, 1, 0]) = 0 := by unfold height; rw [p0]; rfl
    have s1 : seat (s.from_ [0, 1, 0]) = 1 := by unfold seat; rw [p0]; rfl
    have gv : gives (s.from_ [0, 1, 0]) = true := by unfold gives; rw [b']
    have tg : target g (s.from_ [0, 1, 0]) = some (w, k) := by unfold target; rw [b']; simp only [ek, Option.map]
    have fair : Fair (s.from_ [0, 1, 0]) := ⟨pr.named.1, fun _ => by rw [h0, s1]; decide⟩
    have ln := (new_same (F := F) b' rfl (newR [0, 1, 0])).1 s.part
    refine ⟨[0, 1, 0], .inr ⟨xs, .inr ?_⟩⟩
    show ∃ k, _ ∧ ∃ r, Stands (line F (.record (s.from_ [0, 1, 0]) :: h) s.part) g (Counts (line F (.record (s.from_ [0, 1, 0]) :: h) s.part) g (At (.record (s.from_ [0, 1, 0]) :: h) s.part)) w k none r ∧ _
    rw [ln, here_ [0, 1, 0]]
    refine ⟨k, ek, _, ⟨speaks G fair ⟨_, tg⟩ (.inl ⟨0, own0 _, none_⟩), ⟨tg, fair⟩, gv, (fun c hc => by cases hc), _, .inl rfl, fun d en re => absurd ?_ re.2⟩, fun e => by subst e; cases pl⟩
    -- Only an ending from the first place reaches that seat, and that one was known.
    have dT : At h s.part d := en.1.here.resolve_left fun e => by have := en.2.2.1; rw [e, gv] at this; cases this
    have m : d.name ∈ s.heard := pr.hears d dT.1 (about_word en.2.1) (.inl dT.2)
    exact ⟨m, .inl (first_lifts G (own0 _) h0 m)⟩
theorem placed_joins {w x s t q} (b : s.body = .says (.give w x t q)) (new : ∀ r, Head h r → r.name ≠ s.name ∧ s.name ∉ r.under ++ r.heard)
    (takes : t = [] ∨ ¬ (placed F g).joint x .manage) (r : Record) (y) (nu : s.name ∉ r.under) (nt : r.name ∉ t) : (placed F g).may (.record s :: h) r y ↔ (placed F g).may h r y := by
  have ln := line_plain (F := F) (h := h) (s := s) (fun v e => by rw [b] at e; cases e; rfl) r.part
  show HasR F g _ _ _ _ _ ↔ HasR F g _ _ _ _ _
  unfold HasR
  rw [ln]
  by_cases c : s.doc = home ∧ s.part = r.part
  · rw [← c.2, at_here c.1]
    have ⟨deaf, ns⟩ := at_new (p := s.part) new
    have kn : known s = t := by unfold known; rw [b]
    refine or_congr .rfl (and_congr .rfl (new_has (line_good h _) (by unfold gives; rw [b]) deaf ns (takes.imp (fun e => kn.trans e) fun no v ab => no ?_) nu (kn ▸ nt)))
    have := ab.1; unfold target at this; rw [b] at this
    cases e : g.of x with | none => simp [e] at this | some k => simp [e] at this; exact ⟨k, e, by rw [this.2]; exact g.manage⟩
  · rw [at_other c]
theorem placed_listed (h : List Fact) (w p x) : ∃ l : List Name, ∀ n, n ∈ l ↔ (placed F g).due h w p x n := by
  classical
  let names (f : Fact) : List Name := match f with | .record r => r.name :: known r | .newer r _ _ => [r.name] | _ => []
  refine ⟨(h.flatMap names).filter fun n => decide ((placed F g).due h w p x n), fun n => ?_⟩
  rw [List.mem_filter]
  refine ⟨fun m => of_decide_eq_true m.2, fun d => ⟨List.mem_flatMap.mpr ?_, decide_eq_true d⟩⟩
  obtain ⟨k, _, ⟨r, y, _, rfl, _, _, _, m⟩ | ⟨r, _, _, a, rfl, _⟩ | ⟨⟨d, en⟩, all⟩⟩ := d
  · rcases m with ⟨hr, _⟩ | ⟨⟨m, i⟩, _⟩
    · exact ⟨_, hr.1, .head _⟩
    · exact ⟨_, i, .head _⟩
  · exact ⟨_, a.1.1, .head _⟩
  · exact ⟨_, en.1.here.1.1, .tail _ (all d en)⟩
theorem placed_held {w p x s l} (b : s.body = .says (.stop w x l)) (e : (placed F g).ends h s w p x)
    (no : ∀ r, (placed F g).counts h r → (∃ y t q, (placed F g).joint x y ∧ r.body = .says (.give w y t q)) → s.name ∉ r.heard) :
    ¬ HasR F g h p w none x ∧ ∀ r, r.who = w → r.part = p → r.name ∉ l → ¬ Fixed F h r → ¬ HasR F g h r.part r.who (some r) x := by
  have ⟨_, xs, k, ek, en, low, a1, a2⟩ : s.part = p ∧ Reaching F g h p s w x := e
  have kn : known s = l := by unfold known; rw [b]
  have none_ : ∀ n, (∀ c, n = some c → c.who = w ∧ c.name ∉ l ∧ ¬ Fixed F h c) → ¬ HasR F g h p w n x := by
    rintro n nk (⟨f, _⟩ | ⟨_, z | ⟨k', e', a, st, _⟩⟩)
    · exact xs f
    · rw [ek] at z
      obtain ⟨m, e', z⟩ := z
      have lt : lvl (line F h p) s < m := by cases n with
        | none => exact a1 m e'
        | some c => exact a2 c m (nk c rfl).1 e'
      rcases z with ⟨c, hc, f⟩ | all
      · exact (nk c hc).2.2 f
      · obtain ⟨c, hc, i⟩ := all k s rfl en lt; exact (nk c hc).2.1 (kn ▸ i)
    rw [ek] at e'; cases e'
    have deaf : s.name ∉ a.heard := by
      have ar := Ranks.target_right st.2.1.1
      refine no a ⟨st.1.here.1, about_word st.2.1, by rw [ite_eq_left ar, show a.part = p from st.1.here.2]; exact st.1⟩ ?_
      have t := st.2.1.1; have gv := st.2.2.1; unfold target at t; unfold gives at gv
      split at gv
      · rename_i v y t' q' ba; rw [ba] at t; cases ey : g.of y with
        | none => simp [ey] at t
        | some j => simp [ey] at t; obtain ⟨rfl, rfl⟩ := t; exact ⟨y, t', q', ⟨j, ek, ey⟩, ba⟩
      · cases gv
    obtain ⟨_, _, all⟩ := st.2.2.2.2
    obtain ⟨c, hc, m⟩ := all s en ⟨low a st.1 st.2.1 st.2.2.1, fun q => deaf q.1⟩
    exact (nk c hc).2.1 (kn ▸ m)
  exact ⟨none_ none (fun c hc => by cases hc), fun r e1 e2 nl nf m => none_ (some r) (fun c hc => by cases hc; exact ⟨e1, nl, nf⟩) (e1 ▸ e2 ▸ m)⟩

/-! ## An ending that lists what is due -/

/-- Whatever it lists of this name was allowed before, or every ending before it had honoured it. -/
theorem due_cases {p : Part} {w : Who} {k : Right} {r : Record} {y} (hd : OneHead h) (ey : g.of y = some k)
    (li : (∃ x, g.of x = some k ∧ Due F g h p w x r.name) ∨ ∀ d, Ending (line F h p) g (Counts (line F h p) g (At h p)) w k d → r.name ∈ known d) (hr : ∀ t, Head h t → t.name = r.name → t = r)
    (kind : (Here h r ∧ (¬ r.isWord ∧ y.ofActs = true ∨ r.also y) ∨ (∃ m, .newer r y m ∈ h) ∧ r.doc = home ∧ .record r ∉ h) ∨ (∀ t, Head h t → t.name ≠ r.name)) :
    (Has (line F h p) g (At h p) w (some r) y ∨ ¬ Barred (line F h p) g (At h p) (Rooted (Here h) r) w k (some r)) ∨
      ∀ d, Ending (line F h p) g (Counts (line F h p) g (At h p)) w k d → r.name ∈ known d := by
  rcases li with li | li
  case inr => exact .inr li
  obtain ⟨x, ex, k', ek, c⟩ := li
  rw [ex] at ek; cases ek
  rcases c with ⟨t, z, ez, nt, tw, tp, no, c⟩ | ⟨t, v, yy, a, nt, tw, b, tk, ek', _, sy⟩ | c
  · have ht : Head h t := c.elim (fun c => ⟨.inl c.1.1, c.1.2⟩) fun c => ⟨.inr ⟨z, c.1⟩, c.2.1⟩
    cases hr t ht nt
    rcases kind with kind | none_
    · refine .inl (Classical.byContradiction fun q => no ⟨fun _ j e => ?_, fun hz => ?_⟩)
      · rw [ez] at e; cases e; rw [tw, tp]; exact Classical.not_not.mp fun n => q (.inr n)
      · have zs : z ≠ .settle := fun e => by subst e; rw [g.settle] at ez; cases ez
        have hz : Has (line F h p) g (At h p) w (some r) z := by rcases hz with ⟨e, _⟩ | ⟨_, hz⟩; exact absurd e zs; rw [tw, tp] at hz; exact hz
        refine q (.inl (has_with ey ez (fun e => ?_) hz))
        -- The same act, and the same newer record, take the same.
        subst e
        rcases kind with ⟨a, ka⟩ | ⟨⟨m, i⟩, _, n⟩ <;> rcases c with ⟨a', ka'⟩ | ⟨⟨m', i'⟩, _, n'⟩
        · have ⟨nw, _⟩ := ka.resolve_right fun z => (Record.also_word z).1 rfl
          have ⟨_, oz⟩ := ka'.resolve_right fun z => nw ⟨_, (Record.also_word z).2.choose_spec.1⟩
          exact (Ranks.recalls ez ey).resolve_right fun e => by subst e; cases oz
        · exact absurd a.1 n'
        · exact absurd a'.1 n
        · exact hd.2 _ _ _ _ _ i' i
    · exact absurd rfl (none_ _ ht)
  · obtain rfl := hr t ⟨.inl a.1.1, a.1.2⟩ nt
    rcases kind with (⟨_, nw | z⟩ | ⟨_, _, n⟩) | none_
    · exact absurd ⟨v, b⟩ nw.1
    · -- An invitation of theirs that counted, because they could let people in, and this right goes together with that one.
      obtain ⟨z1, v0, b0, t0⟩ := Record.also_word z
      rw [b0] at b; cases b; rw [t0] at tk; cases tk
      have := sy.2.2; rw [ite_eq_right (by rw [Ranks.admit_aside b0 t0]; exact nofun)] at this
      rcases this.1 _ _ b0 t0 with ⟨e, _⟩ | ⟨_, h1⟩
      · cases e
      · exact .inl (.inl (has_with ey ek' (fun e => absurd e z1) (by rw [tw, a.2] at h1; exact h1)))
    · exact absurd a.1.1 n
    · exact absurd rfl (none_ _ ⟨.inl a.1.1, a.1.2⟩)
  · exact .inr c.2
theorem placed_spared {w p x} {s : Record} {l} (b : s.body = .says (.stop w x l)) (sp : s.part = p) (li : ∀ n, (placed F g).due h w p x n → n ∈ l) (il : ∀ n ∈ l, (placed F g).due h w p x n ∨ (placed F g).Harmless h w p x n) (hd : OneHead h)
    (new : ∀ r, Head h r → r.name ≠ s.name ∧ s.name ∉ r.under ++ r.heard) (newS : ∀ r, Here h r → s.name ∉ r.speaksOf) :
    (∀ r y, (r.who = w → Here h r ∧ (¬ r.isWord ∧ y.ofActs = true ∨ r.also y) ∨ (∃ m, .newer r y m ∈ h) ∧ r.doc = home ∧ .record r ∉ h) → ((placed F g).may (.record s :: h) r y ↔ (placed F g).may h r y)) ∧
    (∀ r y, ¬ r.isWord → (∀ t, Head h t → t.name ≠ r.name) → (r.name ∈ l → (placed F g).due h w p x r.name) → (placed F g).may (.record s :: h) r y → (placed F g).may h r y) ∧
    ∀ r, Here h r → (∀ v y, r.who = w → r.part = p → (placed F g).joint x y → r.body ≠ .says (.lend v y)) → ((placed F g).counts (.record s :: h) r ↔ (placed F g).counts h r) := by
  subst sp
  have li : ∀ n, Due F g h s.part w x n → n ∈ l := li
  have G := line_good (F := F) h s.part
  have ⟨ln, fc⟩ := new_same (F := F) b rfl newS
  have kn : known s = l := by unfold known; rw [b]
  have al : gives s = false := by unfold gives; rw [b]
  have ⟨deaf, ns⟩ := at_new (p := s.part) new
  have fresh : ∀ {r}, Here h r → r ≠ s := fun a e => (new _ ⟨.inl a.1, a.2⟩).1 (e ▸ rfl)
  have head : ∀ {r}, Here h r → Head h r := fun a => ⟨.inl a.1, a.2⟩
  -- A word counts exactly if it did, once that is known of the rights that it takes and of the words about rights.
  have words : ∀ r, Here h r → (∀ q, q ≠ s → (Counts (line F h r.part) g (At (.record s :: h) r.part) q ↔ Counts (line F h r.part) g (At h r.part) q)) →
      (∀ v y, r.body = .says v → v.takes = some y → aboutRight r = false → (HasR F g (.record s :: h) r.part r.who (some r) y ↔ HasR F g h r.part r.who (some r) y)) →
      ((placed F g).counts (.record s :: h) r ↔ (placed F g).counts h r) := fun r hr cn has => by
    show Here _ r ∧ _ ∧ _ ↔ Here _ r ∧ _ ∧ _
    refine and_congr ⟨fun _ => hr, fun _ => ⟨.tail _ hr.1, hr.2⟩⟩ (and_congr_right fun _ => ?_)
    cases a : aboutRight r with
    | true => show Counts _ g _ r ↔ Counts _ g _ r; rw [ln]; exact cn r (fresh hr)
    | false => exact and_congr (forall_congr' fun v => forall_congr' fun y => forall_congr' fun e => forall_congr' fun t => has v y e t a) (fc r hr)
  by_cases say : s.doc = home ∧ ∃ k, About g s w k
  case neg =>
    -- It is for another document, or a false word, or about something that nobody can be given.
    have cn : ∀ p q, Counts (line F h p) g (At (.record s :: h) p) q ↔ Counts (line F h p) g (At h p) q := fun p q => by
      by_cases c : s.doc = home ∧ s.part = p
      · obtain ⟨d, rfl⟩ := c
        rw [at_here d]
        refine idle G (fun c => say ⟨d, ?_⟩) q
        obtain ⟨v, k, ab⟩ := c.is
        have := ab.1; unfold target at this; rw [b] at this
        cases e : g.of x with | none => simp [e] at this | some j => simp [e] at this; exact ⟨k, by rw [this.1]; exact ab⟩
      · rw [at_other c]
    have all : ∀ p v n y, HasR F g (.record s :: h) p v n y ↔ HasR F g h p v n y := fun p v n y => by unfold HasR; rw [ln]; exact or_congr .rfl (and_congr .rfl (has_all (cn p) _ _ _))
    exact ⟨fun r y _ => all _ _ _ _, fun r y _ _ _ => (all _ _ _ _).mp, fun r hr _ => words r hr (fun q _ => cn _ q) fun _ _ _ _ _ => all _ _ _ _⟩
  obtain ⟨d, k, ab⟩ := say
  have ek : g.of x = some k := by
    have := ab.1; unfold target at this; rw [b] at this
    cases e : g.of x with | none => simp [e] at this | some j => simp [e] at this; rw [this]
  -- What no ending that counts had refused, every ending honours that is still standing.
  have free : ∀ n, (∀ d y m, (placed F g).counts h d → d.part = s.part → d.body = .says (.stop w y m) → (placed F g).joint x y → n ∈ m) → ∀ d, Ending (line F h s.part) g (Counts (line F h s.part) g (At h s.part)) w k d → n ∈ known d := fun n f d en => by
    have ar := Ranks.target_right en.2.1.1
    have ⟨y, m, bd, ey⟩ : ∃ y m, d.body = .says (.stop w y m) ∧ g.of y = some k := by
      have t := en.2.1.1; have n := en.2.2.1; unfold target at t; unfold gives at n
      cases e : d.body with
      | does _ => rw [e] at t; cases t
      | says v => rw [e] at t n; cases v <;> first | (cases t; done) | (cases n; done) | (obtain ⟨_, x, q⟩ := Option.map_eq_some_iff.mp t; cases q; exact ⟨_, _, rfl, x⟩)
    have cd : Counting_ F g h d := ⟨en.1.here.1, ⟨_, bd⟩, by rw [ite_eq_left ar, show d.part = s.part from en.1.here.2]; exact en.1⟩
    unfold known; rw [bd]; exact f d y m cd en.1.here.2 bd ⟨k, ek, ey⟩
  have li' : ∀ r : Record, r.who = w → Head h r → r.name ∈ known s → (∃ x, g.of x = some k ∧ Due F g h s.part w x r.name) ∨ ∀ d, Ending (line F h s.part) g (Counts (line F h s.part) g (At h s.part)) w k d → r.name ∈ known d := fun r e a m =>
    (il _ (kn ▸ m)).imp (fun d => ⟨x, ek, d⟩) (Or.elim · (fun no => absurd e (no r a rfl)) (free _))
  -- What it lists of somebody's words is what counted, or what every ending before it honoured.
  have word_cases : ∀ r, At h s.part r → r.isWord → r.who = w → r.name ∈ known s → (Counting_ F g h r ∨ ∃ z, r.also z ∧ g.of z = some k ∧ ¬ Shut F g h r z) ∨ ∀ d, Ending (line F h s.part) g (Counts (line F h s.part) g (At h s.part)) w k d → r.name ∈ known d :=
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
  have cn : ∀ q, q ≠ s → (Counts (line F h s.part) g (more s (At h s.part)) q ↔ Counts (line F h s.part) g (At h s.part) q) := dismissed G ab al deaf ns fun km q tq qw ⟨v, j, aq⟩ => by
    have ar := Ranks.target_right aq.1
    have wq : q.isWord := about_word aq
    have only : (Counting_ F g h q ∨ ∃ z, q.also z ∧ g.of z = some k ∧ ¬ Shut F g h q z) → Counts (line F h s.part) g (At h s.part) q := fun c => by
      rcases c with c | ⟨_, z, _⟩
      · have := c.2.2; rw [ite_eq_left ar, show q.part = s.part from tq.2] at this; exact this
      · obtain ⟨_, v0, b0, t0⟩ := Record.also_word z; rw [Ranks.admit_aside b0 t0] at ar; cases ar
    refine ⟨fun c => kn ▸ (li _) ⟨k, ek, .inr (.inl ?_)⟩, fun m => (word_cases q tq wq qw m).imp only id⟩
    obtain ⟨u, e⟩ := wq
    have tk : u.takes = some .manage ∧ ∀ v z, u ≠ .lend v z := by unfold aboutRight at ar; rw [e] at ar; cases u <;> first | exact ⟨rfl, nofun⟩ | cases ar
    exact ⟨q, u, .manage, tq, rfl, qw, e, tk.1, by rw [g.manage, km], tk.2, tq.1, ⟨u, e⟩, by rw [ite_eq_left ar, show q.part = s.part from tq.2]; exact c⟩
  have both := fun r y => kept (R := Rooted (Here h) r) G ab al deaf ns cn r y
  have part_ : ∀ {r : Record}, r.part = s.part → At (.record s :: h) r.part = more s (At h r.part) := fun e => by rw [e]; exact at_here d
  have other : ∀ {r : Record}, r.part ≠ s.part → At (.record s :: h) r.part = At h r.part := fun e => at_other fun c => e c.2.symm
  refine ⟨fun r y c => ?_, fun r y nw no il' hm => ?_, fun r hr nl => ?_⟩
  · show HasR F g _ _ _ _ _ ↔ HasR F g _ _ _ _ _
    unfold HasR; rw [ln]
    by_cases pr : r.part = s.part
    case neg => rw [other pr]
    have hr : r.who = w → Head h r := fun e => (c e).elim (fun c => head c.1) fun c => ⟨.inr ⟨y, c.1⟩, c.2.1⟩
    rw [part_ pr, pr]
    refine or_congr .rfl (and_congr_right fun ys => ⟨(both r y).2 fun rw_ ey m => due_cases hd ey (li' r rw_ (hr rw_) m) (fun t ht => hd.1 t r ht (hr rw_)) (.inl (c rw_)), fun hh => (both r y).1 (fun rw_ ey => ?_) hh⟩)
    exact kn ▸ (li _) ⟨k, ek, .inl ⟨r, y, ey, rfl, rw_, pr, fun sh => sh.2 (.inr ⟨ys, by rw [pr]; exact hh⟩), c rw_⟩⟩
  · have hm : HasR F g (.record s :: h) r.part r.who (some r) y := hm
    show HasR F g _ _ _ _ _
    unfold HasR at hm ⊢; rw [ln] at hm
    by_cases pr : r.part = s.part
    case neg => rwa [other pr] at hm
    rw [part_ pr, pr] at hm; rw [pr]
    exact hm.imp id (And.imp id ((both r y).2 (fun _ ey m => due_cases hd ey (.inl ⟨x, ek, il' (kn ▸ m)⟩) (fun t ht e => absurd e (no t ht)) (.inr no))))
  · by_cases pr : r.part = s.part
    case neg => exact words r hr (fun q _ => by rw [other pr]) fun _ _ _ _ _ => by unfold HasR; rw [ln, other pr]
    refine words r hr (fun q ne => by rw [part_ pr, pr]; exact cn q ne) fun v y e t ar => ?_
    unfold HasR; rw [ln, part_ pr, pr]
    refine or_congr .rfl (and_congr_right fun ys => ⟨(both r y).2 fun rw_ ey m => (word_cases r ⟨hr, pr⟩ ⟨v, e⟩ rw_ m).imp (fun c => ?_) id, fun hh => (both r y).1 (fun rw_ ey => ?_) hh⟩)
    · rcases c with c | ⟨z, zz, ez, ns⟩
      · have := c.2.2; rw [ite_eq_right (by rw [ar]; exact nofun)] at this
        rcases this.1 v y e t with ⟨z, _⟩ | ⟨_, z⟩
        · exact absurd z ys
        · rw [rw_, pr] at z; exact .inl z
      · -- It is due because it rests on this right as well.
        have ty : y ≠ .recall := by obtain ⟨_, v0, b0, t0⟩ := Record.also_word zz; rw [b0] at e; cases e; rw [t0] at t; cases t; exact nofun
        refine Classical.byContradiction fun q => ns ⟨fun _ j ej => ?_, fun hz => ?_⟩
        · rw [ez] at ej; cases ej; rw [rw_, pr]; exact Classical.not_not.mp fun n => q (.inr n)
        · rcases hz with ⟨e', _⟩ | ⟨_, hz⟩
          · subst e'; rw [g.settle] at ez; cases ez
          · rw [rw_, pr] at hz; exact q (.inl (has_with ey ez (fun e => absurd e ty) hz))
    · refine kn ▸ (li _) ⟨k, ek, .inr (.inl ⟨r, v, y, ⟨hr, pr⟩, rfl, rw_, e, t, ey, fun u z f => ?_, hr, ⟨v, e⟩, ?_⟩)⟩
      · subst f; cases t; exact nl u y rw_ pr ⟨k, ek, ey⟩ e
      · rw [ite_eq_right (by rw [ar]; exact nofun)]
        exact ⟨fun v' y' e' t' => (by rw [e] at e'; cases e'; rw [t] at t'; cases t'; exact .inr ⟨ys, by rw [pr]; exact hh⟩), fun z => (by rcases z with ⟨_, _, _, e'⟩ | ⟨_, e'⟩ <;> rw [e] at e' <;> cases e' <;> cases t)⟩
theorem mum_may (s r : Record) (y : Right) : (placed F g).may (.record s.mum :: h) r y ↔ (placed F g).may h r y :=
  have k : ∀ v, s.mum.body = .says v → Word.stands v = false := fun v e => by cases e; rfl
  hasR_all (line_plain k _) (fun q => (same_beside (s := s.mum) rfl k r.part q).1) _ _ _
theorem placed_narrow (F : Founding) (g : Grouping) : (placed F g).Narrow := fun {h s w x} nj _ =>
  ⟨fun {l} b _ r y li _ m => by
      have m := (mum_may s r y).mp m
      have xm : x ≠ .manage := fun e => nj ⟨.manage, by rw [e]; exact g.manage, g.manage⟩
      have ln := line_plain (F := F) (h := h) (s := s) (fun v e => by rw [b] at e; cases e; cases x <;> first | rfl | exact absurd rfl xm) r.part
      have m : HasR F g h r.part r.who (some r) y := m
      show HasR F g _ _ _ _ _
      unfold HasR at m ⊢; rw [ln]
      by_cases c : s.doc = home ∧ s.part = r.part
      case neg => rwa [at_other c]
      obtain ⟨d, sp⟩ := c
      rw [← sp, at_here d]; rw [← sp] at m
      by_cases hs : At h s.part s
      · rwa [show more s (At h s.part) = At h s.part from funext fun q => propext ⟨fun z => z.elim (fun e => e ▸ hs) id, .inr⟩]
      refine m.imp id (And.imp id (narrow_ (line_good h _) hs (fun v ab => nj ?_) b fun k rw_ ex ey => li rw_ sp.symm ⟨k, ex, ey⟩))
      have t := ab.1; unfold target at t; rw [b] at t; obtain ⟨_, e, q⟩ := Option.map_eq_some_iff.mp t; cases q; exact ⟨_, e, g.manage⟩,
    fun b _ new r y no nt => (placed_joins b (fun q a => ⟨(new q a).1, fun m => (new q a).2 (by unfold Record.told; simp only [List.mem_append] at m ⊢; exact .inl (.inl (.inl m)))⟩) (.inr nj) r y
      (fun m => no (by unfold Record.told; simp [m])) nt).trans (mum_may s r y).symm⟩
/-- **What a device writes about rights has the force that it should have**, whoever stands in the first place now. -/
theorem placed_writes (F : Founding) (g : Grouping) : (placed F g).Writes where
  cited := fun {h r x} _ now _ pr _ => cited_ now pr
  said := fun _ b t _ plain now _ pr => placed_said b t plain now pr
  able h p _ _ := by
    obtain ⟨t0, e0, at0, _⟩ := now_first (F := F) h p
    have now : HasR F g h p t0.who none .manage := .inr ⟨nofun, .inl ⟨0, at0, .inr fun _ d _ _ l => absurd l (Nat.not_lt_zero _)⟩⟩
    refine ⟨h, .self, t0.who, now, ⟨0, trivial⟩, .inr ⟨id, fun s w x D on me sp nw pl pr _ _ _ => ?_⟩⟩
    have ⟨a, c⟩ := placed_able h p s w x e0 at0 me sp (fun e => nw (e ▸ .head _)) pl pr
    exact ⟨fun ns b _ _ => have ⟨q, z⟩ := a ns b; ⟨q, [], agreeing_nobody _ _ _ _, z⟩, fun t q' b _ => have ⟨q, z⟩ := c t q' b; ⟨q, [], agreeing_nobody _ _ _ _, z, id⟩⟩
  listed h w p x := placed_listed h w p x
  spared := fun _ hd b sp _ pr _ li il _ => have ⟨x, y, z⟩ := placed_spared b sp li il hd pr.named.2 fun r a => (untold_ (pr.new r ⟨.inl a.1, a.2⟩).2).1; ⟨fun r y c _ => x r y c, y, fun r hr nl _ => z r hr nl⟩
  held := fun b e no => have ⟨x, y⟩ := placed_held b e fun g c z => no g c (.inl z)
    ⟨x, id, fun r e1 e2 n _ nb => y r e1 e2 (fun m => n (.inl (by unfold Record.honours; rw [b]; exact m))) fun f => nb (fixed_bears f)⟩
  shared := by
    intro x y j h s w p
    obtain ⟨k, ex, ey⟩ := j
    have xs : x ≠ .settle := fun e => by subst e; rw [g.settle] at ex; cases ex
    have ys : y ≠ .settle := fun e => by subst e; rw [g.settle] at ey; cases ey
    show _ ∧ Reaching F g _ _ _ _ _ ↔ _ ∧ Reaching F g _ _ _ _ _
    unfold Reaching; simp only [ex, ey, xs, ys, ne_eq, not_false_eq_true, true_and]
  joins := fun _ b pr _ takes r y no nt => placed_joins b pr.named.2 (takes.imp_right And.left) r y (fun m => no (by unfold Record.told; simp [m])) nt
  narrow := placed_narrow F g
end Placed
end Ecrdt.One
