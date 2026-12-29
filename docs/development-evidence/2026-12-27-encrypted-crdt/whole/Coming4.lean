import Coming3
/-! **What a device writes has the force that it should have**, also for people who came by an invitation, and for those who let them in. -/
namespace Ecrdt.One
section
variable {a : Deciding} {h k : List Fact} {p : Part} {w : Who} {x : Right} {r s : Record}

theorem mem_entry (e : (desk a h p).Enters w x s) (hs : .record s ∈ h) : s.name ∈ (entries a).cites h w p x := by
  classical
  exact List.mem_append_right _ (List.mem_filterMap.mpr ⟨_, hs, ite_eq_left e⟩)
theorem enters_here (e : (desk a h p).Enters w x s) : Here h s ∧ s.part = p ∧ a.counts h s := let ⟨_, _, am, _⟩ := e; ⟨am.1.1, am.1.2, am.2.1⟩
/-- What somebody did there by such a right, seen from an ending of that right that honours it. -/
theorem by_or {d : Record} {l : List Name} {C : Prop} (en : Entrance.Enters (desk a h p) = Entrance.Enters (desk a k p)) (old : ∀ v y d l, (desk a h p).ends v y d l → (desk a k p).ends v y d l) (up : ∀ v m, (desk a h p).gone v m → (desk a k p).gone v m)
    (new : ∀ v y e m, (desk a k p).ends v y e m → (desk a h p).ends v y e m ∨ e = d ∧ m = l ∧ v = w ∧ a.joint y x ∧ C) (r : Record) (y : Right) :
    ((desk a k p).ByEntry r y → (desk a h p).ByEntry r y) ∧ ((desk a h p).ByEntry r y → (r.who = w → a.joint y x → C → r.name ∈ l) → (∀ m, (desk a h p).Enters r.who y m → (desk a k p).gone r.who m → (desk a h p).gone r.who m) → (desk a k p).ByEntry r y) := by
  unfold Entrance.ByEntry; rw [en]
  exact ⟨fun ⟨s, e, m, g, z⟩ => ⟨s, e, m, fun g' => g (up _ _ g'), fun d l o => z d l (old _ _ _ _ o)⟩,
    fun ⟨s, e, m, g, z⟩ li down => ⟨s, e, m, fun g' => g (down s e g'), fun d l o => (new _ _ _ _ o).elim (z d l) fun ⟨_, e2, rw_, j, c⟩ => e2 ▸ li rw_ j c⟩⟩
/-- The desk after a word about one right, and after the same record that says nothing: it goes by who manages and who may let people in, and says the same, but for that very ending and that very right. -/
theorem beside_desk (B : a.Ground) {q : Part} {v : Word} (b : s.body = .says v) (kind : (∃ q y, v.over q y ∧ ¬ a.joint y .manage) ∨ ∃ c l u, v = .invite c l u) (heard : ∀ m, Here h m → m.isWord → m.name ∈ s.honours → m.name ∈ s.heard)
    (no : ∀ q y, v.over q y → ¬ a.joint y .manage ∧ ¬ a.joint y .admit) (ni : ∀ c l u, v ≠ .invite c l u) :
    ((∀ u, (desk a (.record s :: h) q).use u ↔ (desk a (.record s.mum :: h) q).use u) ∧ (∀ u, (desk a (.record s :: h) q).adm u ↔ (desk a (.record s.mum :: h) q).adm u) ∧ (∀ u, (desk a (.record s :: h) q).str u ↔ (desk a (.record s.mum :: h) q).str u) ∧
      (∀ u, (desk a (.record s :: h) q).wdr u ↔ (desk a (.record s.mum :: h) q).wdr u) ∧ ∀ u, (desk a (.record s :: h) q).wst u ↔ (desk a (.record s.mum :: h) q).wst u) ∧
    (∀ i y, (desk a (.record s.mum :: h) q).inv i y → (a.may (.record s.mum :: h) i y → a.may (.record s :: h) i y) → (desk a (.record s :: h) q).inv i y) ∧
    (∀ w y d l, d ≠ s → ((desk a (.record s :: h) q).ends w y d l ↔ (desk a (.record s.mum :: h) q).ends w y d l)) ∧ ∀ w m, (desk a (.record s :: h) q).gone w m ↔ (desk a (.record s.mum :: h) q).gone w m := by
  have over : ∃ q y, v.over q y := kind.elim (fun ⟨q, y, o, _⟩ => ⟨q, y, o⟩) fun ⟨c, l, u, e⟩ => absurd e (ni c l u)
  -- Any word that takes one of these two rights, or none.
  have same : ∀ {t : Record} {v'}, t.body = .says v' → t ≠ s → (∀ n, v' ≠ .heardOf n) → (∀ z, v'.takes = some z → z = .manage ∨ z = .admit) →
      (At (.record s :: h) q t ↔ At (.record s.mum :: h) q t) ∧ (a.counts (.record s :: h) t ↔ a.counts (.record s.mum :: h) t) ∧ (a.may (.record s :: h) t .manage ↔ a.may (.record s.mum :: h) t .manage) := fun {t v'} bt ne nm tk => by
    have n2 : t ≠ s.mum := fun e => by rw [e] at bt; cases bt; exact nm _ rfl
    have ⟨c1, c2⟩ := B.beside b kind heard ne
    refine ⟨(at_beside ne).trans (at_beside n2).symm, c2 (fun q y w z o bw tz => ?_) n2, c1 .manage fun q y o => (no q y o).1⟩
    rw [bt] at bw; cases bw
    rcases tk z tz with rfl | rfl
    · exact (no q y o).1
    · exact (no q y o).2
  have not_s : ∀ {t : Record} {v'}, t.body = .says v' → (∀ q y, ¬ v'.over q y) → t ≠ s := fun bt n e => by rw [e, b] at bt; cases bt; obtain ⟨q, y, o⟩ := over; exact n q y o
  have three : ∀ {t : Record} {v'}, t.body = .says v' → (∀ q y, ¬ v'.over q y) → (∀ n, v' ≠ .heardOf n) → v'.takes = some .admit → ∀ {Q : Prop}, (At (.record s :: h) q t ∧ a.counts (.record s :: h) t ∧ Q ↔ At (.record s.mum :: h) q t ∧ a.counts (.record s.mum :: h) t ∧ Q) := fun {t v'} bt n nm tk {Q} => by
    have ⟨x1, x2, _⟩ := same bt (not_s bt n) nm fun z e => by rw [tk] at e; cases e; exact .inr rfl
    rw [x1, x2]
  refine ⟨⟨fun u => ?_, fun u => ?_, fun u => ?_, fun u => ?_, fun u => ?_⟩, fun i y iv m => ?_, fun w y d l ne => ?_, fun w m => ?_⟩
  · exact ⟨fun ⟨z, _, _, _, b'⟩ => ⟨(same b' (not_s b' fun _ _ => id) nofun nofun).1.mp z, _, _, _, b'⟩, fun ⟨z, _, _, _, b'⟩ => ⟨(same b' (not_s b' fun _ _ => id) nofun nofun).1.mpr z, _, _, _, b'⟩⟩
  · by_cases i : ∃ u' w, u.body = .says (.admit u' w)
    · obtain ⟨_, _, b'⟩ := i; exact three b' (fun _ _ => id) nofun rfl
    · exact ⟨fun z => absurd z.2.2 i, fun z => absurd z.2.2 i⟩
  · by_cases i : ∃ u' w, u.body = .says (.admit u' w)
    · have ⟨_, _, b'⟩ := i; exact and_congr (three b' (fun _ _ => id) nofun rfl) (same b' (not_s b' fun _ _ => id) nofun fun z e => by cases e; exact .inr rfl).2.2
    · exact ⟨fun z => absurd z.1.2.2 i, fun z => absurd z.1.2.2 i⟩
  · by_cases i : ∃ u' w, u.body = .says (.withdraw u' w)
    · obtain ⟨_, _, b'⟩ := i; exact three b' (fun _ _ => id) nofun rfl
    · exact ⟨fun z => absurd z.2.2 i, fun z => absurd z.2.2 i⟩
  · by_cases i : ∃ u' w, u.body = .says (.withdraw u' w)
    · have ⟨_, _, b'⟩ := i; exact and_congr (three b' (fun _ _ => id) nofun rfl) (same b' (not_s b' fun _ _ => id) nofun fun z e => by cases e; exact .inr rfl).2.2
    · exact ⟨fun z => absurd z.1.2.2 i, fun z => absurd z.1.2.2 i⟩
  · have ⟨g, c, l, u, bi, yl⟩ := iv.2.2.1
    have ⟨x1, x2, _⟩ := three (Q := True) bi (fun _ _ => id) nofun rfl |>.mpr ⟨iv.1, iv.2.1, trivial⟩
    exact ⟨x1, x2, ⟨g, c, l, u, bi, yl⟩, m iv.2.2.2⟩
  · by_cases i : ∃ z, d.body = .says (.stop w z l) ∧ a.joint y z
    · have ⟨z, b', _⟩ := i
      have ⟨x1, x2, _⟩ := same b' ne nofun fun z e => by cases e; exact .inl rfl
      show _ ∧ _ ∧ _ ↔ _ ∧ _ ∧ _
      rw [x1, x2]
    · exact ⟨fun z => absurd z.2.2 i, fun z => absurd z.2.2 i⟩
  · have ne : ∀ {d : Record} {l}, d.body = .says (.stop w .manage l) → d ≠ s := fun b' e => by
      rw [e, b] at b'; cases b'; exact (no w .manage ⟨rfl, rfl⟩).1 B.self
    have nm : ∀ {d : Record} {l}, d.body = .says (.stop w .manage l) → d ≠ s.mum := fun b' e => by rw [e] at b'; cases b'
    refine gone_like (fun d l b' => ?_) (fun _ _ _ _ _ _ _ _ _ b' => (at_beside (ne b')).trans (at_beside (nm b')).symm) m
    refine and_congr ((at_beside (ne b')).trans (at_beside (nm b')).symm) ((B.beside b kind heard (ne b')).2 (fun q y u z o bu tz => ?_) (nm b'))
    rw [b'] at bu; cases bu; cases tz; exact (no q y o).1
theorem beside_back (B : a.Ground) {q : Part} {v : Word} (b : s.body = .says v) (kind : (∃ q y, v.over q y ∧ ¬ a.joint y .manage) ∨ ∃ c l u, v = .invite c l u) (heard : ∀ m, Here h m → m.isWord → m.name ∈ s.honours → m.name ∈ s.heard)
    (no : ∀ q y, v.over q y → ¬ a.joint y .manage ∧ ¬ a.joint y .admit) (ni : ∀ c l u, v ≠ .invite c l u) (i : Record) (y : Right) (iv : (desk a (.record s :: h) q).inv i y) (m : a.may (.record s :: h) i y → a.may (.record s.mum :: h) i y) :
    (desk a (.record s.mum :: h) q).inv i y := by
  have ⟨g, c, l, u, bi, yl⟩ := iv.2.2.1
  have ne : i ≠ s := fun e => by rw [e, b] at bi; cases bi; exact ni _ _ _ rfl
  have n2 : i ≠ s.mum := fun e => by rw [e] at bi; cases bi
  have ⟨_, c2⟩ := B.beside b kind heard ne
  refine ⟨((at_beside ne).trans (at_beside n2).symm).mp iv.1, (c2 (fun q y w z o bw tz => ?_) n2).mp iv.2.1, ⟨g, c, l, u, bi, yl⟩, m iv.2.2.2⟩
  rw [bi] at bw; cases bw; cases tz; exact (no q y o).2
theorem entries_writes (B : a.Ground) : (entries a).Writes where
  cited {h r x} ti n no pr bare := by
    rcases n with n | ⟨s, e, z⟩
    · exact .inl (B.writes.cited ti n (fun e o => no e ⟨o, fun m => by subst e; exact no_manage m⟩) (entries_proper pr) bare)
    · exact .inr ⟨s, e, pr.cites _ (mem_entry e (enters_here e).1.1), z.1, fun d l o => absurd o (z.2 d l)⟩
  said {h s v x} ti b t nx pl n no pr := by
    rcases n with n | n
    · exact (B.writes.said ti b t nx pl n (fun e o => no e ⟨o, fun m => by subst e; exact no_manage m⟩) (entries_proper pr)).imp fun _ => .inl
    -- Only a loan takes a right that an invitation can give.
    have ⟨v', bl⟩ : ∃ v', v = .lend v' x := by
      have g := n.guest
      cases v <;> first | (cases t; done) | (cases t; cases g; done) | (cases t; exact ⟨_, rfl⟩)
    subst bl
    refine ⟨s.place, .inr ⟨⟨.head _, pr.here⟩, v', x, by unfold Record.from_; rw [b], ?_⟩⟩
    have same : s.from_ s.place = s := by cases s; simp only [Record.from_] at b ⊢; subst b; rfl
    rw [same]
    have apr := entries_proper pr
    have like : (desk a (.record s :: h) s.part).Like (desk a h s.part) s.who x := more_like (fun c => c.no_loan _ _ b) (fun _ e => by rw [b] at e; cases e) (fun t _ _ b' => ((B.lent apr b (.inl ⟨_, _, rfl⟩)).1 t fun e => by rw [e, b] at b'; cases b').1) (fun t c _ => ((B.lent apr b (.inl ⟨_, _, rfl⟩)).1 t fun e => c.no_loan _ _ (e ▸ b)).1) fun t y c _ _ _ => ((B.lent apr b (.inl ⟨_, _, rfl⟩)).1 t fun e => c.no_loan _ _ (e ▸ b)).2 y
    obtain ⟨m, e, g, z⟩ := n
    exact like.by_.mpr ⟨m, e, pr.cites _ (mem_entry e (enters_here e).1.1), g, fun d l o => absurd o (z d l)⟩
  able h p E ti := by
    have man : ∀ {h w p}, (entries a).now h w p .manage ↔ a.now h w p .manage := fun {_ _ _} => or_iff_left no_manage
    have opn : ∀ {h w p}, (entries a).open_ h w p .manage ↔ a.open_ h w p .manage := fun {_ _ _} => and_iff_left no_manage
    obtain ⟨k, ag, me, n, d, rest⟩ := B.writes.able h p E ti
    cases again_self B.acts ag
    refine ⟨h, .self, me, .inl n, d, rest.imp (fun all v x => opn.mpr (all v (man.mp x))) fun ⟨no, all⟩ => ⟨fun o => no o.1, fun s w x D on by_ at_ nw pl pr oth en sign => ?_⟩⟩
    have ⟨a1, a2⟩ := all s w x D on by_ at_ nw pl (entries_proper pr) ⟨oth.1, fun d m => have ⟨x, y⟩ := oth.2 d m; ⟨man.mp x, fun o => y (opn.mpr o)⟩⟩ (fun e => (en e).imp id fun f v o => f v (o.imp man.mpr opn.mpr)) sign
    exact ⟨fun ns b ow side => a1 ns b ow (side.imp id fun f y => f (entries_had.mpr y)), fun t q' b dv => have ⟨q, l, ag, n, o⟩ := a2 t q' b dv; ⟨q, l, ag, .inl n, fun y => o y.1⟩⟩
  listed h w p x := by
    classical
    obtain ⟨l, li⟩ := B.writes.listed h w p x
    refine ⟨l ++ (h.filterMap fun | .record r => some r.name | .newer r _ _ => some r.name | _ => none).filter fun n => decide ((entries a).due h w p x n), fun n => ?_⟩
    rw [List.mem_append, List.mem_filter, decide_eq_true_eq]
    refine ⟨fun m => m.elim (fun m => .inl ((li n).mp m)) And.right, fun d => d.elim (fun d => .inl ((li n).mpr d)) fun d => .inr ⟨?_, .inr d⟩⟩
    obtain ⟨r, _, hr, rfl, _⟩ := d
    exact List.mem_filterMap.mpr (hr.1.elim (fun m => ⟨_, m, rfl⟩) fun ⟨_, _, m⟩ => ⟨_, m, rfl⟩)
  spared {h w p x s l} ti hd b sp si pr un li il lists := by
    have apr := entries_proper pr
    -- What stands behind is asked with the same list. What it does not know about had been refused by nobody.
    have il' : ∀ n ∈ l, a.due h w p x n ∨ a.Harmless h w p x n := fun n m => (il n m).elim (fun d => d.imp id fun ⟨r, y, _, nm, rw_, rp, j, _, e⟩ => .inr fun d y' m' cd dp bd j' => by
        obtain ⟨_, _, _, _, z⟩ := e; rw [← nm]; exact z d m' ⟨⟨(B.lawful.here cd).1, dp⟩, cd, y', by rw [rw_]; exact bd, B.trans (B.comm j) j'⟩)
      fun f => .inr (f.imp id fun f d y m c => f d y m (.inl c))
    have lists' : ∀ r, Head h r → r.who = w → r.part ≠ p → a.saidIn r.part x = p → (∃ y, (entries a).may h r y) ∨ r.run ≠ none → ∃ d m, Here h d ∧ a.acts h d.who d.device ∧ (∀ t v, Here h t → t.body = .says v → v.sways = true ∨ (∃ u, v = .admit u w) → Near d.part t.part → t.name ∈ d.heard) ∧ d.part = r.part ∧ d.body = .says (.stop w x m) ∧ (a.may h r x → r.name ∈ m) ∧ a.due h w p x d.name := fun r hr rw_ rp rs m => by
      obtain ⟨d, m', hd', ad, kn, dp, bd, i, du⟩ := lists r hr rw_ rp rs m
      refine ⟨d, m', hd', ad, kn, dp, bd, fun m => i (.inl m), du.resolve_right fun ⟨r', _, hr', nm, _, rp', _⟩ => ?_⟩
      have := hd.1 r' d hr' ⟨.inl hd'.1, hd'.2⟩ nm; subst this; exact rp (dp.symm.trans rp')
    have li' : ∀ n, a.due h w p x n → n ∈ l := fun n d => li n (.inl d)
    have ⟨c1, c2, c3⟩ := B.writes.spared ti hd b sp si apr (fun e => entries_undisputed.mp (un e)) li' il' fun r a b c d m => lists' r a b c d (m.imp (fun ⟨y, m⟩ => ⟨y, .inl m⟩) id)
    have words := B.spared ti hd b sp si apr (fun e => entries_undisputed.mp (un e)) li' il' fun r a b c d m => lists' r a b c d (m.imp (fun ⟨y, m⟩ => ⟨y, .inl m⟩) id)
    have news : ∀ {t}, Here h t → t ≠ s := fun ht e => (pr.new _ ⟨.inl ht.1, ht.2⟩).1 (e ▸ rfl)
    -- Nothing changes at the desk but that there is one ending more.
    have en : ∀ q, Entrance.Enters (desk a h q) = Entrance.Enters (desk a (.record s :: h) q) := fun q => funext fun v => funext fun y => funext fun m => propext (by
      have same : ∀ {t : Record} {v'}, t.body = .says v' → (∀ u z l, v' ≠ .stop u z l) → (∀ u z, v' ≠ .lend u z) → (At h q t ↔ At (.record s :: h) q t) ∧ (At h q t → (a.counts h t ↔ a.counts (.record s :: h) t) ∧ ∀ y, t.also y → (a.may h t y ↔ a.may (.record s :: h) t y)) := fun {t v'} bt n1 n2 => by
        have ne : t ≠ s := fun e => by rw [e, b] at bt; cases bt; exact n1 _ _ _ rfl
        refine ⟨(at_beside ne).symm, fun z => ?_⟩
        have ⟨x1, x2⟩ := words t z.1 fun u z e => by rw [bt] at e; cases e; exact n2 _ _ rfl
        exact ⟨(x1 ⟨_, bt⟩).symm, fun y al => (x2 y al).symm⟩
      have three : ∀ {t : Record} {v'}, t.body = .says v' → (∀ u z l, v' ≠ .stop u z l) → (∀ u z, v' ≠ .lend u z) → ∀ {Q : Prop}, (At h q t ∧ a.counts h t ∧ Q ↔ At (.record s :: h) q t ∧ a.counts (.record s :: h) t ∧ Q) := fun {t v'} bt n1 n2 {Q} => by
        have ⟨x1, x2⟩ := same bt n1 n2
        exact ⟨fun ⟨a, b, c⟩ => ⟨x1.mp a, (x2 a).1.mp b, c⟩, fun ⟨a, b, c⟩ => have a := x1.mpr a; ⟨a, (x2 a).1.mpr b, c⟩⟩
      refine Entrance.enters_like (fun i => ?_) (fun u => ?_) (fun t => ?_) (fun t => ?_) (fun t => ?_) (fun t => ?_) m
      · show (_ ∧ _ ∧ _ ∧ _) ↔ (_ ∧ _ ∧ _ ∧ _)
        refine ⟨fun z => ?_, fun z => ?_⟩
        all_goals obtain ⟨g, c, l', u, bi, yl⟩ := z.2.2.1; have ⟨x1, x2⟩ := same bi nofun nofun
        · exact ⟨x1.mp z.1, (x2 z.1).1.mp z.2.1, z.2.2.1, ((x2 z.1).2 y (.inl z.2.2.1)).mp z.2.2.2⟩
        · have a1 := x1.mpr z.1; exact ⟨a1, (x2 a1).1.mpr z.2.1, z.2.2.1, ((x2 a1).2 y (.inl z.2.2.1)).mpr z.2.2.2⟩
      · exact ⟨fun ⟨z, _, _, _, b'⟩ => ⟨(same b' nofun nofun).1.mp z, _, _, _, b'⟩, fun ⟨z, _, _, _, b'⟩ => ⟨(same b' nofun nofun).1.mpr z, _, _, _, b'⟩⟩
      · by_cases i : ∃ u w, t.body = .says (.admit u w)
        · obtain ⟨u, w, b'⟩ := i; exact three b' nofun nofun
        · exact ⟨fun z => absurd z.2.2 i, fun z => absurd z.2.2 i⟩
      · by_cases i : ∃ u w, t.body = .says (.admit u w)
        · have ⟨u, w, b'⟩ := i
          have ⟨x1, x2⟩ := same b' nofun nofun
          exact ⟨fun z => ⟨(three b' nofun nofun).mp z.1, ((x2 z.1.1).2 .manage (.inr ⟨rfl, .inl i⟩)).mp z.2⟩, fun z => have y := (three b' nofun nofun).mpr z.1; ⟨y, ((x2 y.1).2 .manage (.inr ⟨rfl, .inl i⟩)).mpr z.2⟩⟩
        · exact ⟨fun z => absurd z.1.2.2 i, fun z => absurd z.1.2.2 i⟩
      · by_cases i : ∃ u w, t.body = .says (.withdraw u w)
        · obtain ⟨u, w, b'⟩ := i; exact three b' nofun nofun
        · exact ⟨fun z => absurd z.2.2 i, fun z => absurd z.2.2 i⟩
      · by_cases i : ∃ u w, t.body = .says (.withdraw u w)
        · have ⟨u, w, b'⟩ := i
          have ⟨x1, x2⟩ := same b' nofun nofun
          exact ⟨fun z => ⟨(three b' nofun nofun).mp z.1, ((x2 z.1.1).2 .manage (.inr ⟨rfl, .inr i⟩)).mp z.2⟩, fun z => have y := (three b' nofun nofun).mpr z.1; ⟨y, ((x2 y.1).2 .manage (.inr ⟨rfl, .inr i⟩)).mpr z.2⟩⟩
        · exact ⟨fun z => absurd z.1.2.2 i, fun z => absurd z.1.2.2 i⟩)
    have old : ∀ q v y d l, (desk a h q).ends v y d l → (desk a (.record s :: h) q).ends v y d l := fun q v y d l' ⟨z, c, y', bd, j⟩ => ⟨(at_beside (news z.1)).mpr z, ((words d z.1 fun _ _ e => by rw [bd] at e; cases e).1 ⟨_, bd⟩).mpr c, y', bd, j⟩
    have new : ∀ q v y e m, (desk a (.record s :: h) q).ends v y e m → (desk a h q).ends v y e m ∨ e = s ∧ m = l ∧ v = w ∧ a.joint y x ∧ q = p := fun q v y e m ⟨z, c, y', bd, j⟩ => by
      by_cases es : e = s
      · subst es; rw [b] at bd; cases bd; exact .inr ⟨rfl, rfl, rfl, j, z.2.symm.trans sp⟩
      · have z := (at_beside es).mp z; exact .inl ⟨z, ((words e z.1 fun _ _ e' => by rw [bd] at e'; cases e').1 ⟨_, bd⟩).mp c, y', bd, j⟩
    have stops : ∀ {d : Record} {v z m}, d.body = .says (.stop v z m) → Here h d → (a.counts (.record s :: h) d ↔ a.counts h d) := fun bd hd => (words _ hd fun _ _ e => by rw [bd] at e; cases e).1 ⟨_, bd⟩
    have up : ∀ q v m, (desk a h q).gone v m → (desk a (.record s :: h) q).gone v m := fun q v m ⟨d, l', z, c, bd, no, f⟩ => by
      refine ⟨d, l', (at_beside (news z.1)).mpr z, (stops bd z.1).mpr c, bd, no, fun ns e m' ze i be => f ns e m' ((at_beside fun es => ?_).mp ze) i be⟩
      subst es
      exact (pr.new d ⟨.inl z.1.1, z.1.2⟩).2 (by unfold Record.told Record.honours; rw [bd]; simp [i])
    -- Whoever says that somebody manages no more says of each part, by a list, that they had heard who had let them in there.
    have down : ∀ (r : Record) y, (r.who = w → Head h r) → (desk a h r.part).ByEntry r y → ∀ m, (desk a h r.part).Enters r.who y m → (desk a (.record s :: h) r.part).gone r.who m → (desk a h r.part).gone r.who m := fun r y hr by_ m ent ⟨d, l', z, c, bd, no, f⟩ => by
      by_cases ds : d = s
      case neg =>
        have z := (at_beside ds).mp z
        exact ⟨d, l', z, (stops bd z.1).mp c, bd, no, fun ns e m' ze i be => f ns e m' ⟨⟨.tail _ ze.1.1, ze.1.2⟩, ze.2⟩ i be⟩
      subst ds
      have ⟨_, _, am, ⟨_, _, u, _, uw, _, bm⟩, _⟩ := ent
      rw [b] at bd; cases bd
      have sq : a.saidIn r.part .manage = p := z.2.symm.trans sp
      by_cases rp : r.part = p
      · exact absurd (pr.hears m am.1.1 ⟨_, bm⟩ (.inl (am.1.2.trans (rp.trans sp.symm)))) no
      · obtain ⟨e, m', he, _, kn, ep, be, _, du⟩ := lists r (hr rfl) rfl rp sq (.inl ⟨y, .inr by_⟩)
        exact absurd (kn m (.admit u.name r.who) am.1.1 (uw ▸ bm) (.inr ⟨_, rfl⟩) (.inl (am.1.2.trans ep.symm))) (f (fun e => rp (e.symm.trans sq)) e m' ⟨⟨.tail _ he.1, he.2⟩, ep⟩ (li _ du) be)
    have both := fun q => by_or (a := a) (C := q = p) (en q) (old q) (up q) (new q)
    refine ⟨fun r y i nt => or_congr (c1 r y i nt) ⟨(both _ r y).1, fun m => (both _ r y).2 m (fun rw_ j rp => ?_) (down r y (fun e => (i e).elim (fun i => ⟨.inl i.1.1, i.1.2⟩) fun i => ⟨.inr ⟨_, i.1⟩, i.2.1⟩) m)⟩, fun r y nw no il' => Or.imp (c2 r y nw no fun m => (il' m).resolve_right fun ⟨r', _, hr', nm, _⟩ => no r' hr' nm) (both _ r y).1,
      fun r hr nl nt => or_congr (c3 r hr nl nt) (and_congr ⟨fun _ => hr, fun _ => ⟨.tail _ hr.1, hr.2⟩⟩ (exists_congr fun v => exists_congr fun y => and_congr_right fun br => ⟨(both _ r y).1, fun m => (both _ r y).2 m (fun rw_ j rp => ?_) (down r y (fun _ => ⟨.inl hr.1, hr.2⟩) m)⟩))⟩
    · -- What they did there by such a right is due.
      have i := i rw_
      have hr : Head h r := i.elim (fun i => ⟨.inl i.1.1, i.1.2⟩) fun i => ⟨.inr ⟨_, i.1⟩, i.2.1⟩
      refine li _ (.inr ⟨r, y, hr, rfl, rw_, rp, B.comm j, fun hh v z e => ?_, rp ▸ m⟩)
      rcases i with ⟨_, ⟨nw, _⟩ | al⟩ | ⟨_, _, nh⟩
      · exact nw ⟨_, e⟩
      · rcases al with ⟨_, _, _, _, b', _⟩ | ⟨_, ⟨_, _, b'⟩ | ⟨_, _, b'⟩⟩ <;> (rw [e] at b'; cases b')
      · exact nh hh.1
    · exact absurd br (nl v y rw_ rp (B.comm j))
  held {h w p x s l} b e no := by
    have ⟨x1, xo, x2⟩ := B.writes.held b e fun g c z => no g (.inl c) (z.imp id fun ⟨n, z⟩ => ⟨n, entries_brings.mpr z⟩)
    -- An ending that counts bars whoever came by an invitation as well.
    have bars : ∀ {g : x.guest = true}, (desk a h p).ends w x s l := fun {g} => have ⟨cs, sp, jx⟩ := B.ended g e; ⟨⟨(B.lawful.here cs).1, sp.trans (B.place g)⟩, cs, x, b, jx⟩
    refine ⟨fun n => n.elim x1 fun m => ?_, fun o => xo o.1, fun r rw_ rp nh nt nb m => m.elim (x2 r rw_ rp nh (fun t l c => nt t l (.inl c)) fun ⟨t, c, z⟩ => nb ⟨t, .inl c, z⟩) fun m => ?_⟩
    · have g := m.guest; obtain ⟨_, _, _, z⟩ := m; exact z s l (bars (g := g))
    · have g := m.guest; obtain ⟨_, _, _, _, z⟩ := m; rw [rw_, rp] at z
      exact nh (.inl (by unfold Record.honours; rw [b]; exact z s l (bars (g := g))))
  shared j h s w p := B.writes.shared j h s w p
  joins {h w x s t q} ti b pr un tn r y nu nt := by
    have apr := entries_proper pr
    have un' : x = .manage → a.Undisputed h s.part := fun e => entries_undisputed.mp (un e)
    refine or_congr (B.writes.joins ti b apr un' tn r y nu nt) (by_same fun _ => more_like (fun c => ?_) (fun _ e => by rw [b] at e; cases e) (fun t _ ht b' => B.joined ti b apr un' tn t ht ⟨_, b'⟩) (fun t c z => B.joined ti b apr un' tn t z.1 c.word) fun t y' c z _ _ => ?_)
    · rcases c with c | c | ⟨_, _, _, b'⟩ | ⟨_, _, _, b', _⟩
      · obtain ⟨_, _, b', e⟩ := Record.also_word c; rw [b] at b'; cases b'; cases e
      · obtain ⟨_, _, b', e⟩ := Record.also_word c; rw [b] at b'; cases b'; cases e
      · rw [b] at b'; cases b'
      · rw [b] at b'; cases b'
    · refine B.writes.joins ti b apr un' tn t y' (pr.new t ⟨.inl z.1.1, z.1.2⟩).2 fun m => tn.elim (fun e => by rw [e] at m; cases m) fun e => e.2 t z.1 m c.word
  narrow {h s w x} nj na := by
    have ⟨n1, n2⟩ := B.writes.narrow (h := h) (s := s) (w := w) (x := x) nj na
    constructor
    · intro l b li r y nl le m
      have hon : s.honours = l := by unfold Record.honours; rw [b]
      have ⟨f1, f2, f3, f4⟩ := beside_desk (h := h) B (q := r.part) b (.inl ⟨w, x, ⟨rfl, rfl⟩, nj⟩) (fun m hm wm i => li m hm wm (hon ▸ i)) (fun q y o => by obtain ⟨_, rfl⟩ := o; exact ⟨nj, na⟩) nofun
      refine m.imp (n1 b li r y nl le) fun ⟨t, ⟨i, iv, am, nm, ch, wi⟩, m, gn, z⟩ => ⟨t, ⟨i, ?_, (f1.2.1 t).mpr am, ?_, ?_, ?_⟩, m, fun g => gn ((f4 _ t).mp g), fun d l' o => ?_⟩
      · -- Whoever wrote the invitation is not the one whose right ends. What they had they have still.
        have hi : At h r.part i := (at_beside fun e => by obtain ⟨_, _, _, _, b', _⟩ := iv.2.2.1; rw [e] at b'; cases b').mp iv.1
        have ln : Leans (.record s.mum :: h) r i.name := .on t _ am.1.1 (.inl am.1.2) (let ⟨_, _, b⟩ := am.2.2; ⟨_, b⟩) (.own _ m) nm.1
        have wi : i.isWord := let ⟨_, _, _, _, b, _⟩ := iv.2.2.1; ⟨_, b⟩
        refine f2 i y iv fun mi => n1 b li i y (fun e _ _ => absurd ln (le i hi.1 e)) (fun g hg gw k => le g hg gw (ln.trans ⟨.tail _ hi.1.1, hi.1.2⟩ (.inl hi.2) wi k)) mi
      · rw [Entrance.names_like f1.1]; exact nm
      · rw [Entrance.chosen_like f1.1 f1.2.2.1]; exact ch
      · rw [Entrance.withdrawn_like f1.2.2.2.2 fun d _ => f1.2.2.2.1 d]; exact wi
      · by_cases e : d = s
        · subst e; obtain ⟨zz, _, y', bd, j⟩ := o; rw [b] at bd; cases bd; exact nl rfl zz.2.symm (B.comm j)
        · exact z d l' ((f3 _ _ d l' e).mp o)
    · intro t q b tw new r y nu nt
      have hon : s.honours = [] := by unfold Record.honours; rw [b]
      have ⟨f1, f2, f3, f4⟩ := beside_desk (h := h) B (q := r.part) b (.inl ⟨w, x, ⟨rfl, rfl⟩, nj⟩) (fun m _ _ i => by rw [hon] at i; cases i) (fun q y o => by obtain ⟨_, rfl⟩ := o; exact ⟨nj, na⟩) nofun
      have f5 := beside_back (h := h) B (q := r.part) b (.inl ⟨w, x, ⟨rfl, rfl⟩, nj⟩) (fun m _ _ i => by rw [hon] at i; cases i) (fun q y o => by obtain ⟨_, rfl⟩ := o; exact ⟨nj, na⟩) nofun
      have mi : ∀ i, At h r.part i → i.isWord → ∀ y, a.may (.record s :: h) i y ↔ a.may (.record s.mum :: h) i y := fun i hi wi y => n2 b tw new i y (new i ⟨.inl hi.1.1, hi.1.2⟩).2 fun m => tw i hi.1 m wi
      refine or_congr (n2 b tw new r y nu nt) (Entrance.Like.by_ ⟨fun i => ⟨fun iv => ?_, fun iv => ?_⟩, f1.1, f1.2.1, f1.2.2.1, f1.2.2.2.1, f1.2.2.2.2, fun d l => ?_, f4 _⟩)
      · have hi : At h r.part i := (at_beside fun e => by obtain ⟨_, _, _, _, b', _⟩ := iv.2.2.1; rw [e, b] at b'; cases b').mp iv.1
        exact f5 i y iv (mi i hi (let ⟨_, _, _, _, b, _⟩ := iv.2.2.1; ⟨_, b⟩) y).mp
      · have hi : At h r.part i := (at_beside fun e => by obtain ⟨_, _, _, _, b', _⟩ := iv.2.2.1; rw [e] at b'; cases b').mp iv.1
        exact f2 i y iv (mi i hi (let ⟨_, _, _, _, b, _⟩ := iv.2.2.1; ⟨_, b⟩) y).mpr
      · by_cases e : d = s
        · subst e; exact ⟨fun ⟨_, _, _, bd, _⟩ => (by rw [b] at bd; cases bd), fun ⟨_, _, _, bd, _⟩ => (by rw [b] at bd; cases bd)⟩
        · exact f3 _ _ d l e
/-- **All laws, and what a step in front asks for.** So another step can stand in front of people who came by an invitation, such as one that asks whose device it is. -/
theorem entries_inner (B : a.Ground) : (entries a).Inner where
  lawful := entries_lawful B
  frank := entries_frank B
  writes := entries_writes B
  lasting := fun i c w => .inl (B.lasting i ((entries_counts fun _ _ e => by rcases i with ⟨_, _, b⟩ | ⟨_, b⟩ <;> (rw [b] at e; cases e)).mp c) w)
  free := fun hs b y => .inl (B.free hs b (by rename_i v; cases v <;> first | rfl | cases y) (fun _ _ _ e => by subst e; cases y) fun _ e => by subst e; cases y)
  acts := B.acts
  place := B.acting
  silent := fun {h s v} b y hears new => by
    have ⟨m, n, c⟩ := B.silent b y hears new
    have like : ∀ {p w z}, z.guest = true → (desk a (.record s :: h) p).Like (desk a h p) w z := fun _ => by
      have old : ∀ {t}, Here h t → t ≠ s := fun ht e => (new _ ⟨.inl ht.1, ht.2⟩).1 (e ▸ rfl)
      refine more_like (fun c => ?_) (fun _ e => by rw [b] at e; cases e; cases y) (fun t _ ht _ => c t (old ht)) (fun t _ ht => c t (old ht.1)) fun t z _ _ _ _ => m t z
      rcases c with c | c | ⟨_, _, _, e⟩ | ⟨_, _, _, e, _⟩
      · obtain ⟨u, e, t⟩ := (Record.also_word c).2; rw [b] at e; cases e; rw [sways_takes y] at t; cases t
      · obtain ⟨u, e, t⟩ := (Record.also_word c).2; rw [b] at e; cases e; rw [sways_takes y] at t; cases t
      · rw [b] at e; cases e; cases y
      · rw [b] at e; cases e; cases y
    exact ⟨fun r x => or_congr (m r x) (by_same like), fun w p x => or_congr (n w p x) (in_same like)⟩
end
end Ecrdt.One
