import Standing3
import Coming5
/-! **People can come by an invitation where the first place changes hands** (`Deciding.Ground`, what `entries` asks of whatever stands behind it). And then all of it together: managers in ranks whose first place can be handed on and can pass to a successor, invitations, room that managers can raise, two for whatever is settled, and devices in front. -/
namespace Ecrdt.One
open Ranks (places height seat gives past known target aboutRight more)
namespace Placed
variable {F : Founding} {g : Grouping} {h : List Fact} {s t : Record}

/-- Whatever a word says that is about no right and about nobody's place, it changes nothing. -/
theorem placed_aside (n : aboutRight s = false) (k : ∀ v, s.body = .says v → Word.stands v = false) (ne : t ≠ s) : ((placed F g).counts (.record s :: h) t ↔ (placed F g).counts h t) ∧ ∀ y, (placed F g).may (.record s :: h) t y ↔ (placed F g).may h t y := by
  have m : ∀ y, (placed F g).may (.record s :: h) t y ↔ (placed F g).may h t y := fun y => hasR_all (line_plain k _) (fun q => (same_beside n k t.part q).1) _ _ _
  refine ⟨and_congr (here_beside ne) (and_congr_right fun _ => ?_), m⟩
  cases aboutRight t with
  | true => exact (same_beside n k t.part t).1
  | false => exact and_congr (forall_congr' fun v => forall_congr' fun x => forall_congr' fun _ => forall_congr' fun _ => m x) (inForce_plain k)
/-- A word about a right gives it to somebody or ends it. -/
theorem about_over {v : Word} (b : s.body = .says v) {w k} (ab : About g s w k) : ∃ y, v.over w y ∧ g.of y = some k := by
  have t := ab.1; unfold target at t; rw [b] at t
  cases v <;> first | (cases t; done) | (obtain ⟨_, x, q⟩ := Option.map_eq_some_iff.mp t; cases q; exact ⟨_, ⟨rfl, rfl⟩, x⟩)
section
variable {v : Word} (b : s.body = .says v) (k : Word.stands v = false) (no : ∀ q y, v.over q y → ¬ (placed F g).joint y .manage)
include b k no
/-- A word about a right other than to manage switches no other one of these on or off. -/
theorem placed_calm (p : Part) (q : Record) (ne : q ≠ s) : Counts (line F (.record s :: h) p) g (At (.record s :: h) p) q ↔ Counts (line F h p) g (At h p) q := by
  rw [line_plain (fun v' e => by rw [b] at e; cases e; exact k) p]
  by_cases c : s.doc = home ∧ s.part = p
  · obtain ⟨d, rfl⟩ := c; rw [at_here d]
    exact others_count (line_good h _) (fun w ab => have ⟨y, o, e⟩ := about_over b ab; no w y o ⟨_, e, g.manage⟩) q ne
  · rw [at_other c]
theorem placed_may (z : Right) (far : ∀ y, v.over t.who y → ¬ (placed F g).joint y z) : (placed F g).may (.record s :: h) t z ↔ (placed F g).may h t z := by
  show HasR F g _ _ _ _ _ ↔ HasR F g _ _ _ _ _
  have ln := line_plain (F := F) (h := h) (fun v' e => by rw [b] at e; cases e; exact k) t.part
  unfold HasR
  refine or_congr .rfl (and_congr_right fun _ => ?_)
  have cs := fun q ne => placed_calm (h := h) b k no t.part q ne
  rw [ln] at cs ⊢
  cases e : g.of z with
  | none => unfold Has; rw [e]; exact or_congr keeps_free (by simp)
  | some j =>
    refine has_near (line_good h _) (fun q ab => cs q fun f => ?_) z e _
    subst f; have ⟨y, o, ey⟩ := about_over b ab; exact far y o ⟨_, ey, e⟩
theorem placed_count (ne : t ≠ s) (far : ∀ y w z, v.over t.who y → t.body = .says w → w.takes = some z → ¬ (placed F g).joint y z) : (placed F g).counts (.record s :: h) t ↔ (placed F g).counts h t := by
  refine and_congr (here_beside ne) (and_congr_right fun _ => ?_)
  split
  · exact placed_calm b k no _ t ne
  · exact and_congr (forall_congr' fun w => forall_congr' fun x => forall_congr' fun b' => forall_congr' fun tk => placed_may b k no x fun y o => far y w x o b' tk) (inForce_plain fun v' e => by rw [b] at e; cases e; exact k)
end
/-- By a word that does not count nobody else comes to stand there. -/
theorem idle_used (w : s.isWord) (no : ¬ Counting_ F g (.record s :: h) s) {C : Record} (_ : C ≠ s) : InForce F (.record s :: h) C ↔ InForce F h C := by
  exact forall_congr' fun _ => and_congr .rfl (exists_congr fun n => exists_congr fun x => by rw [(idle_less w no n).2])
/-- Whoever stood in the first place is named by the beginning, or somebody gave it to them who could. -/
theorem stood_gave : ∀ n, ∀ t ∈ going F (all_ h) n, t.who ∈ (placed F g).first ∨ ∃ s v, Here h s ∧ s.body = .says v ∧ v.gives t.who ∧ (∀ u q, v ≠ .admit u q) ∧ ∀ y, v.takes = some y → (placed F g).Had h s.who y
  | 0, t, m => by simp [going] at m; subst m; exact .inl (List.mem_cons_self ..)
  | n + 1, t, m => by
    unfold going at m; split at m
    · rename_i u e
      rcases List.mem_cons.mp m with rfl | m
      · obtain ⟨C, b, c⟩ := next_some e
        rcases c.choose_spec.1.1 with c | c
        · obtain ⟨a, _, ⟨k, l, bd, _⟩, _⟩ := c
          exact .inr ⟨C, _, a.1, bd, rfl, nofun, nofun⟩
        · obtain ⟨_, vw, N, hN, s, hd, e, _, _, wait, _, bN, _⟩ := c
          exact .inr ⟨N, _, hN.1, bN, vw.symm, nofun, fun y _ => e ▸ (stood_had n s (List.mem_of_mem_head? hd)).1 y⟩
      · exact stood_gave n t m
    · exact stood_gave n t m
theorem placed_ground (F : Founding) (g : Grouping) : (placed F g).Ground := by
  have plain : ∀ {v : Word}, (∀ q y, ¬ v.over q y) → v.rules = false → Word.stands v = false := fun {v} n r => by cases v <;> first | rfl | cases r | exact absurd ⟨rfl, rfl⟩ (n _ _)
  have kind_ : ∀ {v : Word} {q y}, v.over q y → ¬ (placed F g).joint y .manage → Word.stands v = false ∧ ∀ q y, v.over q y → ¬ (placed F g).joint y .manage := fun {v q y} o n => by
    have nm : y ≠ .manage := fun e => n (by rw [e]; exact ⟨.manage, g.manage, g.manage⟩)
    cases v <;> first | exact o.elim | (obtain ⟨rfl, rfl⟩ := o; exact ⟨by rename_i y' _; cases y' <;> first | rfl | exact absurd rfl nm, fun q y o' => by obtain ⟨rfl, rfl⟩ := o'; exact n⟩) | (obtain ⟨rfl, rfl⟩ := o; exact ⟨rfl, fun q y o' => by obtain ⟨rfl, rfl⟩ := o'; exact n⟩)
  have aside : ∀ {s : Record} {v : Word}, s.body = .says v → (∀ q y, ¬ v.over q y) ∨ (∃ u z, v = .lend u z) → aboutRight s = false := fun b n => by
    unfold aboutRight; rw [b]
    rename_i v; cases v <;> first | rfl | exact n.elim (fun n => absurd ⟨rfl, rfl⟩ (n _ _)) fun ⟨_, _, e⟩ => nomatch e
  have mum : ∀ {h : List Fact} {s t : Record}, t ≠ s.mum → ((placed F g).counts (.record s.mum :: h) t ↔ (placed F g).counts h t) := fun {h s t} ne => (placed_aside (s := s.mum) rfl (fun v e => by cases e; rfl) ne).1
  exact {
    lawful := placed_lawful F g
    frank := placed_frank F g
    writes := placed_writes F g
    acts := fun _ _ _ => trivial
    lasting := (placed_inner F g).lasting
    free := fun {h s v} hs b t n1 n2 => ⟨hs, ⟨_, b⟩, by
      rw [aside b (.inl fun q y o => by cases v <;> first | exact o.elim | (cases t; done))]
      exact ⟨fun v x e e' => (by rw [b] at e; cases e; rw [t] at e'; cases e'), fun z => (by rcases z with ⟨_, _, _, e⟩ | ⟨_, e⟩ <;> rw [b] at e <;> cases e <;> first | exact absurd rfl (n1 _ _ _) | exact absurd rfl (n2 _))⟩⟩
    floor := fun _ _ _ => by show 0 < 100000; decide
    comm := fun ⟨k, a, b⟩ => ⟨k, b, a⟩
    trans := fun ⟨k, a, b⟩ ⟨j, c, d⟩ => ⟨k, a, by rw [b] at c; cases c; exact d⟩
    sees := fun sx sy ⟨k, a, b⟩ => (g.sees _ _ sx sy).elim (fun z => z (b.trans a.symm)) fun z => by rw [b] at z; cases z
    ended := fun {h d w p x} _ e => by
      obtain ⟨dp, _, k, ek, en, _⟩ := e
      exact ⟨⟨en.1.here.1, about_word en.2.1, by rw [ite_eq_left (Ranks.target_right en.2.1.1), dp]; exact en.1⟩, dp, ⟨k, ek, ek⟩⟩
    place := fun _ => rfl
    acting := fun _ => rfl
    silent := fun {h s v} b y hears new => by
      have n : aboutRight s = false := by unfold aboutRight; rw [b]; cases v <;> first | rfl | cases y
      have k : ∀ v, s.body = .says v → Word.stands v = false := fun v' e => by rw [b] at e; cases e; cases v <;> first | rfl | cases y
      have z := (placed_inner F g).silent b y hears new
      exact ⟨z.1, z.2, fun t ne => (placed_aside n k ne).1⟩
    close := fun _ => .inl rfl
    self := ⟨.manage, g.manage, g.manage⟩
    named := fun ne => absurd rfl ne
    over := fun {h s r x} e no may_ ro _ => by
      obtain ⟨sp, _, k, ek, en, _⟩ := e
      refine ⟨fun _ k' e' => ?_, may_⟩
      rw [ek] at e'; cases e'
      obtain ⟨y, l, b, _⟩ := stop_of en.2.1 en.2.2.1
      exact .inr ⟨ro, .inl ⟨s, en, fun c q m => by cases q; unfold known at m; rw [b] at m; exact no (.inl (by unfold Record.honours; rw [b]; exact m))⟩⟩
    idle := fun {h s t} ws _ nc ne => by
      have all := fun p => same_unless (h := h) ws nc p
      refine and_congr (here_beside ne) (and_congr_right fun _ => ?_)
      split
      · exact all _ t
      · exact and_congr (forall_congr' fun v => forall_congr' fun x => forall_congr' fun _ => forall_congr' fun _ => hasR_all (line_idle ws nc _) (all _) _ _ _) (idle_used ws nc ne)
    moved := fun {h s t} ws ne c => by
      obtain ⟨v, b⟩ := ws
      refine .inl ⟨v, b, Classical.byContradiction fun no => c ?_⟩
      by_cases o : ∃ q y, v.over q y
      · have no := fun q y o i => no (.inl ⟨q, y, o, i⟩)
        obtain ⟨q, y, o⟩ := o
        have ⟨k, nm⟩ := kind_ o fun j => no q y o (.inl j)
        exact placed_count b k nm ne fun y w z o bt tz j => no _ y o (.inr ⟨rfl, w, z, bt, tz, j⟩)
      · have o' : ∀ q y, ¬ v.over q y := fun q y i => o ⟨q, y, i⟩
        exact (placed_aside (aside b (.inl o')) (fun v' e => by rw [b] at e; cases e; exact plain o' (by cases r : v.rules with | false => rfl | true => exact absurd (.inr ⟨o', r⟩) no)) ne).1
    manages := fun {h s t} ws c => by
      obtain ⟨v, b⟩ := ws
      refine .inl ⟨v, b, Classical.byContradiction fun no => c ?_⟩
      by_cases o : ∃ q y, v.over q y
      · have no := fun q y o i => no (.inl ⟨q, y, o, i⟩)
        obtain ⟨q, y, o⟩ := o
        have ⟨k, nm⟩ := kind_ o fun j => no q y o j
        exact placed_may b k nm _ fun y o j => no _ y o j
      · have o' : ∀ q y, ¬ v.over q y := fun q y i => o ⟨q, y, i⟩
        have k : ∀ v', s.body = .says v' → Word.stands v' = false := fun v' e => by rw [b] at e; cases e; exact plain o' (by cases r : v.rules with | false => rfl | true => exact absurd (.inr ⟨o', r⟩) no)
        exact hasR_all (line_plain k _) (fun q => (same_beside (aside b (.inl o')) k t.part q).1) _ _ _
    beside := fun {h s v t} b kind _ ne => by
      have ⟨k, nm⟩ : Word.stands v = false ∧ ∀ q y, v.over q y → ¬ (placed F g).joint y .manage := by
        rcases kind with ⟨q', y', o', n⟩ | ⟨_, _, _, rfl⟩
        · exact kind_ o' n
        · exact ⟨rfl, fun _ _ o => o.elim⟩
      refine ⟨fun z far => (placed_may b k nm z fun y o => far _ y o).trans (mum_may s t z).symm, fun far n2 => ?_⟩
      exact (placed_count b k nm ne fun y w z o bt tz => far _ y w z o bt tz).trans (mum n2).symm
    lent := fun {h s x v} _ b k => by
      have kind : (∀ q y, ¬ v.over q y) ∨ ∃ u z, v = .lend u z := by cases v <;> first | exact .inr ⟨_, _, rfl⟩ | exact .inl fun _ _ => id | (rcases k with ⟨_, _, k⟩ | k <;> cases k)
      have as := aside b kind
      have st : ∀ v', s.body = .says v' → Word.stands v' = false := fun v' e => by rw [b] at e; cases e; cases v <;> first | rfl | (rcases k with ⟨_, _, k⟩ | k <;> cases k)
      exact ⟨fun t ne => placed_aside as st ne, fun w p y => hasR_all (line_plain st _) (fun q => (same_beside as st p q).1) _ _ _⟩
    gave := fun {h w p x} n => by
      rcases n with ⟨_, m⟩ | ⟨_, ⟨_, e, _⟩ | ⟨k, _, r, st, _⟩⟩
      · exact .inr (.inl (List.mem_cons_of_mem _ m))
      · obtain ⟨t, m, e⟩ := from_who e none_some
        obtain ⟨i, ei⟩ := stood_going (F := F) (T := all_ h)
        exact .inr (e ▸ stood_gave i t (ei ▸ m))
      · obtain ⟨y, t, l, b, _⟩ := give_of st.2.1 st.2.2.1
        exact .inr (.inr ⟨r, _, st.1.here.1, b, .inl rfl, nofun, fun y e => by cases e; exact counts_had r st.1⟩)
    joined := fun {h w x s t q} _ b pr _ tn r hr wr => by
      have ne : r ≠ s := fun e => (pr.new r ⟨.inl hr.1, hr.2⟩).1 (e ▸ rfl)
      have nt : r.name ∉ t := fun m => tn.elim (fun e => by rw [e] at m; cases m) fun e => e.2 r hr m wr
      have m : ∀ y, (placed F g).may (.record s :: h) r y ↔ (placed F g).may h r y := fun y => placed_joins b pr.named.2 (tn.imp_right And.left) r y (fun i => (pr.named.2 r ⟨.inl hr.1, hr.2⟩).2 (List.mem_append_left _ i)) nt
      have k : ∀ v, s.body = .says v → Word.stands v = false := fun v e => by rw [b] at e; cases e; rfl
      refine and_congr (here_beside ne) (and_congr_right fun _ => ?_)
      split
      · rw [line_plain k]
        by_cases c : s.doc = home ∧ s.part = r.part
        · rw [← c.2, at_here c.1]
          have ⟨deaf, ns⟩ := at_new (p := s.part) pr.named.2
          have kn : known s = t := by unfold known; rw [b]
          refine new_permission (line_good h _) (by unfold gives; rw [b]) deaf ns (tn.imp (fun e => kn.trans e) fun no v ab => no.1 ?_) r ne
          have := ab.1; unfold target at this; rw [b] at this
          cases e : g.of x with | none => simp [e] at this | some k => simp [e] at this; exact ⟨k, e, by rw [this.2]; exact g.manage⟩
        · rw [at_other c]
      · exact and_congr (forall_congr' fun v => forall_congr' fun y => forall_congr' fun _ => forall_congr' fun _ => m y) (inForce_plain k)
    spared := fun _ hd b sp _ pr _ li il _ t ht nl => by
      have ⟨c1, _, c3⟩ := placed_spared b sp li il hd pr.named.2 fun r a => (untold_ (pr.new r ⟨.inl a.1, a.2⟩).2).1
      exact ⟨fun _ => c3 t ht fun v y _ _ _ => nl v y, fun y al => c1 t y fun _ => .inl ⟨ht, .inr al⟩⟩ }
end Placed
end Ecrdt.One
