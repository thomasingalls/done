import Coming4
/-! **Managers in ranks and managers who are all equal can both have people come by an invitation**: both say `Deciding.Ground` of themselves. -/
namespace Ecrdt.One
open Ranks

/-! ## Managers in ranks -/
section
variable {g : Grouping} {h : List Fact} {s t : Record}
/-- Whatever a word says that is about no right, it changes nothing. -/
theorem ranks_aside (n : aboutRight s = false) (ne : t ≠ s) : ((ranks g).counts (.record s :: h) t ↔ (ranks g).counts h t) ∧ ∀ y, (ranks g).may (.record s :: h) t y ↔ (ranks g).may h t y := by
  have m : ∀ y, (ranks g).may (.record s :: h) t y ↔ (ranks g).may h t y := fun y => has_all (fun q => (same_beside n t.part q).1) _ _ _
  refine ⟨and_congr (here_beside ne) (and_congr_right fun _ => ?_), m⟩
  cases aboutRight t with
  | true => exact (same_beside n t.part t).1
  | false => exact forall_congr' fun v => forall_congr' fun x => forall_congr' fun _ => forall_congr' fun _ => m x
/-- A word about a right gives it to somebody or ends it. -/
theorem about_over {v : Word} (b : s.body = .says v) {w k} (ab : About g s w k) : ∃ y, v.over w y ∧ g.of y = some k := by
  have t := ab.1; unfold target at t; rw [b] at t
  cases v <;> first | (cases t; done) | (obtain ⟨_, x, q⟩ := Option.map_eq_some_iff.mp t; cases q; exact ⟨_, ⟨rfl, rfl⟩, x⟩)
section
variable (ws : s.isWord) (no : ∀ v q y, s.body = .says v → v.over q y → ¬ (ranks g).joint y .manage)
include ws no
/-- A word about a right other than to manage switches no other one of these on or off. -/
theorem ranks_calm (p : Part) (q : Record) (ne : q ≠ s) : Counts g (At (.record s :: h) p) q ↔ Counts g (At h p) q := by
  obtain ⟨v, b⟩ := ws
  by_cases c : s.doc = home ∧ s.part = p
  · obtain ⟨d, rfl⟩ := c; rw [at_here d]
    exact counts_but (fun w ab => have ⟨y, o, e⟩ := about_over b ab; no v w y b o ⟨_, e, g.manage⟩) q ne
  · rw [at_other c]
theorem ranks_may (z : Right) (far : ∀ v y, s.body = .says v → v.over t.who y → ¬ (ranks g).joint y z) : (ranks g).may (.record s :: h) t z ↔ (ranks g).may h t z := by
  show Has g _ _ _ _ ↔ Has g _ _ _ _
  cases e : g.of z with
  | none => unfold Has; simp [e]
  | some k =>
    refine has_near (fun q ab => ranks_calm ws no _ q fun f => ?_) z e _
    obtain ⟨v, b⟩ := ws
    subst f; have ⟨y, o, ey⟩ := about_over b ab; exact far v y b o ⟨_, ey, e⟩
theorem ranks_count (ne : t ≠ s) (far : ∀ v y w z, s.body = .says v → v.over t.who y → t.body = .says w → w.takes = some z → ¬ (ranks g).joint y z) : (ranks g).counts (.record s :: h) t ↔ (ranks g).counts h t := by
  refine and_congr (here_beside ne) (and_congr_right fun _ => ?_)
  split
  · exact ranks_calm ws no _ t ne
  · exact forall_congr' fun v => forall_congr' fun x => forall_congr' fun b => forall_congr' fun tk => ranks_may ws no x fun v' y b' o => far v' y v x b' o b tk
end
/-- Whoever stands first settles, and nobody else. So a settling rests on nothing. -/
theorem ranks_lasting (g : Grouping) : (ranks g).Lasting := fun {h k s} b c up => by
  have ⟨_, w, _⟩ := c
  obtain ⟨z0, v, b, y, tk⟩ : s.who = 0 ∧ ∃ v, s.body = .says v ∧ v.lasts = true ∧ v.takes = some .settle := by
    rcases b with ⟨_, _, b⟩ | ⟨_, b⟩ <;> exact ⟨settles ((ranks_lawful g).entitled c b rfl), _, b, rfl, rfl⟩
  refine ⟨up s v c.1 b y, w, ?_⟩
  have : aboutRight s = false := by unfold aboutRight; rw [b]; cases v <;> first | rfl | cases y | cases tk
  rw [this]; exact fun _ _ _ _ => .inl z0
theorem ranks_ground (g : Grouping) : (ranks g).Ground := by
  have aside : ∀ {s : Record} {v : Word}, s.body = .says v → (∀ q y, ¬ v.over q y) ∨ (∃ u z, v = .lend u z) → aboutRight s = false := fun b n => by
    unfold aboutRight; rw [b]
    rename_i v; cases v <;> first | rfl | exact n.elim (fun n => absurd ⟨rfl, rfl⟩ (n _ _)) fun ⟨_, _, e⟩ => nomatch e
  have mum : ∀ {h : List Fact} {s t : Record}, t ≠ s.mum → ((ranks g).counts (.record s.mum :: h) t ↔ (ranks g).counts h t) := fun {h s t} ne => (ranks_aside (s := s.mum) rfl ne).1
  exact {
    lawful := ranks_lawful g
    frank := ranks_frank g
    writes := ranks_writes g
    acts := fun _ _ _ => trivial
    lasting := ranks_lasting g
    free := fun {h s v} hs b t _ _ => ⟨hs, ⟨_, b⟩, by rw [aside b (.inl fun q y o => by cases v <;> first | exact o.elim | (cases t; done))]; exact fun v x e e' => by rw [b] at e; cases e; rw [t] at e'; cases e'⟩
    floor := fun _ _ _ => by show 0 < 100000; decide
    comm := fun ⟨k, a, b⟩ => ⟨k, b, a⟩
    trans := fun ⟨k, a, b⟩ ⟨j, c, d⟩ => ⟨k, a, by rw [b] at c; cases c; exact d⟩
    sees := fun sx sy ⟨k, a, b⟩ => (g.sees _ _ sx sy).elim (fun z => z (b.trans a.symm)) fun z => by rw [b] at z; cases z
    ended := fun {h d w p x} _ e => by
      obtain ⟨dp, _, k, ek, en, _⟩ := e
      exact ⟨((counting (h := h) (p := p) (target_right en.2.1.1)).mpr en.1).1, dp, ⟨k, ek, ek⟩⟩
    place := fun _ => rfl
    acting := fun _ => rfl
    silent := fun {h s v} b y _ _ => by
      have n : aboutRight s = false := by unfold aboutRight; rw [b]; cases v <;> first | rfl | cases y
      exact ⟨fun r x => has_all (fun q => (same_beside n r.part q).1) _ _ _, fun w p x => has_all (fun q => (same_beside n p q).1) _ _ _, fun t ne => (ranks_aside n ne).1⟩
    close := fun _ => .inl rfl
    self := ⟨.manage, g.manage, g.manage⟩
    named := fun ne => absurd rfl ne
    over := fun {h s r x} e no may_ _ un => by
      obtain ⟨sp, _, k, ek, en, _⟩ := e
      refine ⟨fun k' e' => ?_, may_⟩
      rw [ek] at e'; cases e'
      obtain ⟨y, l, b, _⟩ := stop_of en.2.1 en.2.2.1
      refine .inl ⟨⟨s, en, fun c q m => ?_⟩, ?_⟩
      · cases q; unfold known at m; rw [b] at m; exact no (.inl (by unfold Record.honours; rw [b]; exact m))
      · rcases un with u | ⟨p, t, l', c, pp, m, bp⟩
        · exact .inr fun c q m mm => by cases q; rw [u] at mm; cases mm
        · refine .inl (.inr ⟨p, ?_⟩)
          have ar : aboutRight p = true := by unfold aboutRight; rw [bp]
          have c := c.2.2; rw [ite_eq_left ar, pp, sp] at c
          refine ⟨c, ⟨by unfold target; rw [bp]; simp [ek], c.is.choose_spec.choose_spec.2⟩, by unfold gives; rw [bp], fun c' q => by cases q; exact .inl m⟩
    idle := fun {h s t} ws _ nc ne => by
      have all := same_unless (h := h) nc ws
      refine and_congr (here_beside ne) (and_congr_right fun _ => ?_)
      split
      · exact all _ t
      · exact forall_congr' fun v => forall_congr' fun x => forall_congr' fun _ => forall_congr' fun _ => has_all (all _) _ _ _
    moved := fun {h s t} ws ne c => by
      obtain ⟨v, b⟩ := ws
      refine .inl ⟨v, b, Classical.byContradiction fun no => c ?_⟩
      by_cases o : ∃ q y, v.over q y
      · have no := fun q y o i => no (.inl ⟨q, y, o, i⟩)
        exact ranks_count ⟨v, b⟩ (fun v' q y b' o j => by rw [b] at b'; cases b'; exact no q y o (.inl j)) ne fun v' y w z b' o bt tz j => by rw [b] at b'; cases b'; exact no _ y o (.inr ⟨rfl, w, z, bt, tz, j⟩)
      · exact (ranks_aside (aside b (.inl fun q y i => o ⟨q, y, i⟩)) ne).1
    manages := fun {h s t} ws c => by
      obtain ⟨v, b⟩ := ws
      refine .inl ⟨v, b, Classical.byContradiction fun no => c ?_⟩
      by_cases o : ∃ q y, v.over q y
      · have no := fun q y o i => no (.inl ⟨q, y, o, i⟩)
        exact ranks_may ⟨v, b⟩ (fun v' q y b' o j => by rw [b] at b'; cases b'; exact no q y o j) _ fun v' y b' o j => by rw [b] at b'; cases b'; exact no _ y o j
      · exact has_all (fun q => (same_beside (aside b (.inl fun q y i => o ⟨q, y, i⟩)) t.part q).1) _ _ _
    beside := fun {h s v t} b kind _ ne => by
      have nm : ∀ v' q y, s.body = .says v' → v'.over q y → ¬ (ranks g).joint y .manage := fun v' q y b' o => by
        rw [b] at b'; cases b'
        rcases kind with ⟨q', y', o', n⟩ | ⟨_, _, _, rfl⟩
        · cases v <;> first | exact o.elim | (obtain ⟨rfl, rfl⟩ := o; obtain ⟨rfl, rfl⟩ := o'; exact n)
        · exact o.elim
      refine ⟨fun z far => (ranks_may ⟨v, b⟩ nm z fun v' y b' o => by rw [b] at b'; cases b'; exact far _ y o).trans (mum_may s t z).symm, fun far n2 => ?_⟩
      exact (ranks_count ⟨v, b⟩ nm ne fun v' y w z b' o bt tz => by rw [b] at b'; cases b'; exact far _ y w z o bt tz).trans (mum n2).symm
    lent := fun {h s x v} _ b k => by
      have kind : (∀ q y, ¬ v.over q y) ∨ ∃ u z, v = .lend u z := by cases v <;> first | exact .inr ⟨_, _, rfl⟩ | exact .inl fun _ _ => id | (rcases k with ⟨_, _, k⟩ | k <;> cases k)
      have as := aside b kind
      exact ⟨fun t ne => ranks_aside as ne, fun w p y => has_all (fun q => (same_beside as p q).1) _ _ _⟩
    gave := fun {h w p x} n => n.elim (fun e => .inr (.inl (by rw [e]; exact .head _))) fun ⟨k, _, r, st, _⟩ => by
      obtain ⟨y, t, l, b, _⟩ := give_of st.2.1 st.2.2.1
      exact .inr (.inr ⟨r, _, st.1.here.1, b, .inl rfl, nofun, fun y e => by cases e; exact counts_had r st.1⟩)
    joined := fun {h w x s t q} _ b pr _ tn r hr wr => by
      have ne : r ≠ s := fun e => (pr.new r ⟨.inl hr.1, hr.2⟩).1 (e ▸ rfl)
      have nt : r.name ∉ t := fun m => tn.elim (fun e => by rw [e] at m; cases m) fun e => e.2 r hr m wr
      have m : ∀ y, (ranks g).may (.record s :: h) r y ↔ (ranks g).may h r y := fun y => ranks_joins b pr.named.2 (tn.imp_right And.left) r y (fun i => (pr.named.2 r ⟨.inl hr.1, hr.2⟩).2 (List.mem_append_left _ i)) nt
      refine and_congr (here_beside ne) (and_congr_right fun _ => ?_)
      split
      · by_cases c : s.doc = home ∧ s.part = r.part
        · rw [← c.2, at_here c.1]
          have ⟨deaf, ns⟩ := at_new (p := s.part) pr.named.2
          have kn : known s = t := by unfold known; rw [b]
          refine new_permission (by unfold gives; rw [b]) deaf ns (tn.imp (fun e => kn.trans e) fun no v ab => no.1 ?_) r ne
          have := ab.1; unfold target at this; rw [b] at this
          cases e : g.of x with | none => simp [e] at this | some k => simp [e] at this; exact ⟨k, e, by rw [this.2]; exact g.manage⟩
        · rw [at_other c]
      · exact forall_congr' fun v => forall_congr' fun y => forall_congr' fun _ => forall_congr' fun _ => m y
    spared := fun _ hd b sp _ pr _ li il _ t ht nl => by
      have ⟨c1, _, c3⟩ := ranks_spared b sp li il hd pr.named.2
      exact ⟨fun _ => c3 t ht fun v y _ _ _ => nl v y, fun y al => c1 t y fun _ => .inl ⟨ht, .inr al⟩⟩ }
end

/-! ## Managers who are all equal -/
namespace Equals
open Ecrdt.Equal (Roll Point Goes Next Ends Live start)
open Choice
section
variable {c : Choice} {h : List Fact} {s t : Record}
/-- Whoever said something that counts about managers once managed. -/
theorem kept_was {p : Part} {t : Point Record} {e : Roll Record} (l : c.Last h p t) (en : c.End h p t e) {m : Record} (k : e.kept m) : ¬ nobody c h m.who := by
  have cl : ∀ s, At h (c.list p) s → ∀ q, (signed c (At h p)).lets s q → nobody c h q → nobody c h s.who := fun s a q i gp w => gp (.given s q a.1 w i)
  have st : Clean (nobody c h) t.roll := clean_goes rfl cl (s := start (signed c (At h p)) (· ∈ c.first)) ⟨fun q hq gq => gq (.first q hq), fun _ m => m, fun m hm gq => gq (.first _ hm)⟩ l.1
  exact (clean_ends rfl cl (fun n lv => lv.here) st en).2.2 m k
theorem split_tells (d : s.managers = .nothing) {q : Part} (sp : Ecrdt.Equal.Splits (people c) (At h q) s) : Tells h s := by
  obtain ⟨u, t, hu, ht, du, dt, _, _, ku, kt⟩ := sp
  exact ⟨u, t, hu.1, ht.1, does_word du, does_word dt, ku.resolve_left fun e => du (e ▸ d), fun z => kt.1 (.inr z)⟩
/-- What somebody may do changes only by a word about managers, by testimony, or by a word about that right of theirs. -/
theorem may_moves {z : Right} (ch : ¬ (mayDo c (.record s :: h) t z ↔ mayDo c h t z)) : s.managers ≠ .nothing ∨ Tells h s ∨ ¬ Far s t.who z := by
  refine Classical.byContradiction fun no => ch ?_
  have ⟨n1, n2⟩ := not_or.mp no
  have ⟨n2, n3⟩ := not_or.mp n2
  have n1 := Classical.not_not.mp n1; have n3 := Classical.not_not.mp n3
  exact (may_mute (dumb_mute (fun _ => no_stop n1) fun _ => ⟨n1, fun sp => n2 (split_tells n1 sp)⟩) fun _ _ => ⟨.inl n3, fun _ _ => .inl n3⟩).1
theorem counts_by {k k' : List Fact} (hr : Here k t ↔ Here k' t) (same : ∀ w y, t.body = .says w → w.takes = Option.some y → (mayDo c k t y ↔ mayDo c k' t y)) : (equal c).counts k t ↔ (equal c).counts k' t :=
  and_congr hr (exists_congr fun m => and_congr_right fun b => forall_congr' fun y => forall_congr' fun tk => same m y b tk)
/-- Which words are about managers. -/
theorem managers_over {v : Word} (b : s.body = .says v) (d : s.managers ≠ .nothing) : (∃ q y, v.over q y ∧ y = .manage) ∨ (∀ q y, ¬ v.over q y) ∧ v.rules = true := by
  unfold Record.managers at d; rw [b] at d
  cases v <;> first | (exact absurd rfl d) | (rename_i y _ _; cases y <;> first | exact .inl ⟨_, _, ⟨rfl, rfl⟩, rfl⟩ | exact absurd rfl d) | (rename_i y _; cases y <;> first | exact .inl ⟨_, _, ⟨rfl, rfl⟩, rfl⟩ | exact absurd rfl d) | exact .inr ⟨fun _ _ => id, rfl⟩
theorem far_over {v : Word} (b : s.body = .says v) {w : Who} {z : Right} (f : ¬ Far s w z) : v.over w z := by
  have : (∃ t l, s.body = .says (.give w z t l)) ∨ ∃ l, s.body = .says (.stop w z l) := Classical.byContradiction fun q => f ⟨fun t l e => q (.inl ⟨t, l, e⟩), fun l e => q (.inr ⟨l, e⟩)⟩
  rcases this with ⟨t, l, e⟩ | ⟨l, e⟩ <;> (rw [b] at e; cases e; exact ⟨rfl, rfl⟩)
/-- A word that is about no right of the same kind, and the same record if it said nothing. -/
theorem may_mum {z : Right} (d : s.managers = .nothing) (heard : ∀ m, Here h m → m.isWord → m.name ∈ s.honours → m.name ∈ s.heard) (far : ∀ w, Far s w z) : mayDo c (.record s :: h) t z ↔ mayDo c (.record s.mum :: h) t z := by
  have se := mum_end (c := c) (h := h) d (fun m hm dm i => heard m hm (does_word dm) i) t.part
  have old : ∀ {q n}, n ≠ s → n ≠ s.mum → (At (.record s :: h) q n ↔ At (.record s.mum :: h) q n) := fun n1 n2 => (at_beside n1).trans (at_beside n2).symm
  have gv : ∀ e w g l, Choice.Gives (At (.record s :: h) t.part) e w z g l ↔ Choice.Gives (At (.record s.mum :: h) t.part) e w z g l := fun e w g l => and_congr_left fun ⟨_, m, b⟩ =>
    old (fun f => (far w).1 _ _ (f ▸ b)) fun f => by subst f; cases b
  have st : ∀ e w g l, Choice.Stops (At (.record s :: h) t.part) e w z g l ↔ Choice.Stops (At (.record s.mum :: h) t.part) e w z g l := fun e w g l => and_congr_left fun ⟨_, b⟩ =>
    old (fun f => (far w).2 _ (f ▸ b)) fun f => by subst f; cases b
  have same : ∀ e, for_ (At (.record s :: h) t.part) t z e ↔ for_ (At (.record s.mum :: h) t.part) t z e := fun e => by cases z <;> simp only [Choice.for_, gv, st]
  have := (same_answer se fun e _ => ⟨(same e.roll).symm, fun e _ => (same e).symm⟩).1
  cases z <;> first | exact .rfl | exact this.symm
theorem equal_lasting (c : Choice) : (equal c).Lasting := fun {h k s} b n up => by
  have ⟨x, v, b', all⟩ := n
  have : v.lasts = true ∧ v.takes = Option.some .settle := by rcases b with ⟨_, _, b⟩ | ⟨_, b⟩ <;> (rw [b'] at b; cases b; exact ⟨rfl, rfl⟩)
  exact ⟨up s v x b' this.1, v, b', fun y e => by rw [this.2] at e; cases e; exact all _ this.2⟩
theorem equal_ground (c : Choice) : (equal c).Ground := by
  exact {
    lawful := equal_lawful c
    frank := equal_frank c
    writes := equal_writes c
    acts := fun _ _ _ => trivial
    lasting := equal_lasting c
    free := fun hs b t _ _ => ⟨hs, _, b, fun x e => by rw [t] at e; cases e⟩
    floor := fun _ _ _ => by show 0 < 100000; decide
    comm := fun e => Eq.symm e
    trans := fun e f => Eq.trans e f
    sees := fun {x y} sx sy e => by have e : y = x := e; rw [e, sx] at sy; cases sy
    ended := fun {h d w p x} g ⟨hd, dp, ⟨l, b⟩, ⟨_, ⟨t, lt, e, en, k⟩, nn⟩, _⟩ => by
      have place : c.saidIn p x = p := by cases x <;> first | rfl | cases g
      refine ⟨⟨hd, _, b, fun y e' => ?_⟩, dp, rfl⟩
      cases e'
      show c.Yes h d.part (·.kept d)
      rw [dp, place]
      exact ⟨t, lt, ⟨e, en, k⟩, .inl fun e' en' => Classical.byContradiction fun no => nn ⟨t, lt, e', en', no⟩⟩
    place := fun {p x} g => by show c.saidIn p x = p; cases x <;> first | rfl | cases g
    acting := fun {p x} g => by show c.saidIn p x = p; cases x <;> first | rfl | cases g
    silent := fun {h s v} b y hears new => by
      have d : s.managers = .nothing := by unfold Record.managers; rw [b]; cases v <;> first | rfl | cases y
      have st : s.stays = [] := by unfold Record.stays; rw [b]; cases v <;> first | rfl | cases y
      have far : ∀ w x, Far s w x := fun w x => ⟨fun q l e => (by rw [b] at e; cases e; cases y), fun l e => (by rw [b] at e; cases e; cases y)⟩
      have N : ∀ p, s.part = c.list p → New c h p [s] := fun p e =>
        ⟨fun v m t a w => by cases List.mem_singleton.mp m; exact hears t a.1 w (.inl (a.2.trans e.symm)), fun v m r a => by cases List.mem_singleton.mp m; exact new r ⟨.inl a.1, a.2⟩, fun v m u _ k => by cases List.mem_singleton.mp m; rw [st] at k; cases k⟩
      have se := fun p => other_same d (N) p
      have m : ∀ r x, (equal c).may (.record s :: h) r x ↔ (equal c).may h r x := fun r x => (Equals.may_mute (se r.part) fun t _ => ⟨.inl (far _ _), fun _ _ => .inl (far _ _)⟩).1
      exact ⟨m, fun w p x => now_mute (se p) fun t _ => ⟨.inl (far _ _), fun _ _ => .inl (far _ _)⟩, fun t ne => counts_by (here_beside ne) fun _ z _ _ => m t z⟩
    close := fun p => by rw [saidIn_manage]; exact list_near c p
    self := rfl
    named := fun {h s d w l m} _ hd cd bd i bs => by
      rw [saidIn_manage] at hd
      obtain ⟨_, k, bk, may_⟩ := cd
      rw [bd] at bk; cases bk
      obtain ⟨t, lt, e, en, kp⟩ := yes_maybe (may_ .manage rfl)
      exact .inl ⟨(fun e => by rw [stop_does bs] at e; cases e), d, hd, (by unfold Record.stays; rw [bd]; exact i), fun no => kept_was lt en kp no⟩
    over := fun {h s r x} e no _ ro _ => by
      obtain ⟨_, _, _, ⟨ns, _⟩, _, all⟩ := e
      have := all r rfl rfl no
      refine ⟨?_, .inr ro⟩
      cases x <;> first | exact absurd rfl ns | exact this
    idle := fun {h s t} ws nt nc ne => counts_by (here_beside ne) fun _ y _ _ => ((equal_lawful c).idle ws nt nc).1 t y
    moved := fun {h s t} ws ne ch => by
      obtain ⟨v, b⟩ := ws
      have ⟨w, z, bt, tz, mc⟩ : ∃ w z, t.body = .says w ∧ w.takes = Option.some z ∧ ¬ (mayDo c (.record s :: h) t z ↔ mayDo c h t z) := Classical.byContradiction fun no => ch (counts_by (here_beside ne) fun w z bt tz => Classical.byContradiction fun mc => no ⟨w, z, bt, tz, mc⟩)
      rcases may_moves mc with d | tl | f
      · exact .inl ⟨v, b, (managers_over b d).imp (fun ⟨q, y, o, e⟩ => ⟨q, y, o, .inl e⟩) id⟩
      · exact .inr tl
      · exact .inl ⟨v, b, .inl ⟨_, z, far_over b f, .inr ⟨rfl, w, z, bt, tz, rfl⟩⟩⟩
    manages := fun {h s t} ws mc => by
      obtain ⟨v, b⟩ := ws
      rcases may_moves (c := c) (h := h) (s := s) (t := t) (z := .manage) mc with d | tl | f
      · exact .inl ⟨v, b, managers_over b d⟩
      · exact .inr tl
      · exact .inl ⟨v, b, .inl ⟨_, _, far_over b f, rfl⟩⟩
    beside := fun {h s v t} b kind heard ne => by
      have d : s.managers = .nothing := Classical.byContradiction fun d => by
        rcases managers_over b d with ⟨q, y, o, rfl⟩ | ⟨no, _⟩
        · rcases kind with ⟨q', y', o', n⟩ | ⟨_, _, _, rfl⟩
          · refine n ?_; cases v <;> first | exact o.elim | (exact o'.2.symm.trans o.2)
          · exact o
        · rcases kind with ⟨q', y', o', n⟩ | ⟨_, _, _, rfl⟩
          · exact no _ _ o'
          · unfold Record.managers at d; rw [b] at d; exact d rfl
      have go : ∀ z, (∀ q y, v.over q y → ¬ (equal c).joint y z) → (mayDo c (.record s :: h) t z ↔ mayDo c (.record s.mum :: h) t z) := fun z far => may_mum d heard fun w => Classical.byContradiction fun f => far w z (far_over b f) rfl
      exact ⟨go, fun far n2 => counts_by ((here_beside ne).trans (here_beside n2).symm) fun w z bt tz => go z fun q y o => far q y w z o bt tz⟩
    lent := fun {h s x v} pr b k => by
      have d : s.managers = .nothing := Classical.byContradiction fun d => by
        unfold Record.managers at d; rw [b] at d
        rcases k with ⟨_, _, rfl⟩ | k
        · exact d rfl
        · cases v <;> first | exact d rfl | cases k
      have f : ∀ w y, Far s w y := fun w y => by constructor <;> intros <;> intro e <;> rw [b] at e <;> cases e <;> (rcases k with ⟨_, _, k⟩ | k <;> cases k)
      have se := other_same d (fun q e => new_one pr (by rw [← e]; exact .inl rfl))
      have go : ∀ (t : Record) y, mayDo c (.record s :: h) t y ↔ mayDo c h t y := fun t y => (may_mute (se t.part) fun _ _ => ⟨.inl (f _ _), fun _ _ => .inl (f _ _)⟩).1
      exact ⟨fun t ne => ⟨counts_by (here_beside ne) fun _ y _ _ => go t y, go t⟩, fun w p y => now_mute (se p) fun _ _ => ⟨.inl (f _ _), fun _ _ => .inl (f _ _)⟩⟩
    gave := fun {h w p x} n => by
      -- Whoever is on some list began the document, or somebody let them in who once managed.
      let G : Who → Prop := fun q => ¬ (q ∈ c.first ∨ ∃ s, Here h s ∧ (people c).lets s q ∧ (equal c).Had h s.who .manage)
      have cl : ∀ s, At h (c.list p) s → ∀ q, (signed c (At h p)).lets s q → G q → G s.who := fun s a q i gp g => gp (.inr ⟨s, a.1, i, g.elim (fun m => .first _ _ (List.mem_append_left _ m)) fun ⟨_, hs, i, hd⟩ => had_lets hs i hd⟩)
      have on : c.Maybe h p (·.has w) → w ∈ (equal c).first ∨ ∃ s v, Here h s ∧ s.body = .says v ∧ v.gives w ∧ (∀ u q, v ≠ .admit u q) ∧ ∀ y, v.takes = Option.some y → (equal c).Had h s.who y := fun ⟨t, l, e, en, hw⟩ => by
        have st : Clean G t.roll := clean_goes rfl cl (s := start (signed c (At h p)) (· ∈ c.first)) ⟨fun q hq gq => gq (.inl hq), fun _ m => m, fun m hm gq => gq (.inl hm)⟩ l.1
        have := Classical.not_not.mp ((clean_ends rfl cl (fun n lv => lv.here) st en).1 w hw)
        refine this.imp (List.mem_append_left _) fun ⟨s, hs, i, hd⟩ => ?_
        obtain ⟨_, _, _, b, g⟩ := lets_word i
        exact ⟨s, _, hs, b, g.imp id fun m => ⟨rfl, m⟩, nofun, fun y e => by cases e; exact hd⟩
      refine .inr ?_
      cases x with
      | settle => exact .inl (List.mem_append_right _ n)
      | manage => exact n.elim (fun y => on (yes_maybe y)) fun y => y.2.elim on fun z => .inl (List.mem_append_left _ z.2)
      | _ =>
        obtain ⟨t, l, e, en, hw | ⟨g, t', ⟨a, k, l', b⟩, _⟩⟩ := yes_maybe n
        · exact on ⟨t, l, e, en, hw⟩
        · exact .inr ⟨g, _, a.1, b, .inl rfl, nofun, fun y e => by cases e; exact (listed_had l en).2 _ k⟩
    joined := fun {h w x s t q} ti b pr un tn r hr wr => by
      have ne : r ≠ s := fun e => (pr.new r ⟨.inl hr.1, hr.2⟩).1 (e ▸ rfl)
      exact counts_by (here_beside ne) fun _ y _ _ => equal_joins c ti b pr un tn r y (pr.new r ⟨.inl hr.1, hr.2⟩).2 fun m => tn.elim (fun e => by rw [e] at m; cases m) fun e => e.2 r hr m wr
    spared := fun {h w p x s l} ti _ b sp si pr un li _ lists t ht _ => by
      have all := fun y => (equal_spares c ti b sp si pr un li (fun r a w n q m => have ⟨d, m, hd, ad, _, z⟩ := lists r a w n q (.inl m); ⟨d, m, hd, ad, z⟩) t y).1 (.inl ⟨.inl ht.1, ht.2⟩)
      exact ⟨fun _ => counts_is ht all, fun y _ => all y⟩ }
end
end Equals

/-- **People who came by an invitation, on top of managers in ranks or of managers who are all equal, whichever an application chose: all laws of the interface hold, what it says of itself, and those about what a device writes.** And another step can stand in front. -/
theorem both_with_entries (g : Grouping) (c : Equals.Choice) : (entries (ranks g)).Inner ∧ (entries (Equals.equal c)).Inner := ⟨entries_inner (ranks_ground g), entries_inner (Equals.equal_ground c)⟩
end Ecrdt.One
