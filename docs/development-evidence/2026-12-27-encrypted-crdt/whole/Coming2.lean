import Coming1
/-! **What stands on top of whoever decides keeps every law**: people who came by an invitation (`entries`). Here for whatever says `Deciding.Ground` of itself. -/
namespace Ecrdt.One
section
variable {a : Deciding} {h k : List Fact} {p : Part} {w : Who} {x : Right} {r s : Record}

/-- It is one of the words that the desk goes by, as far as this right is asked about. -/
def Counter (a : Deciding) (x : Right) (t : Record) : Prop := t.also x ∨ t.also .manage ∨ (∃ i c k, t.body = .says (.useOf i c k)) ∨ ∃ v y l, t.body = .says (.stop v y l) ∧ a.joint x y
theorem Counter.word {t : Record} (c : Counter a x t) : t.isWord := by
  rcases c with c | c | ⟨_, _, _, b⟩ | ⟨_, _, _, b, _⟩
  · exact ⟨_, (Record.also_word c).2.choose_spec.1⟩
  · exact ⟨_, (Record.also_word c).2.choose_spec.1⟩
  · exact ⟨_, b⟩
  · exact ⟨_, b⟩
theorem Counter.no_loan {t : Record} (c : Counter a x t) (v z) : t.body ≠ .says (.lend v z) := fun e => by
  rcases c with c | c | ⟨_, _, _, b⟩ | ⟨_, _, _, b, _⟩
  · obtain ⟨u, b, t⟩ := (Record.also_word c).2; rw [e] at b; cases b; cases t; rcases c with ⟨_, _, _, _, b, _⟩ | ⟨_, ⟨_, _, b⟩ | ⟨_, _, b⟩⟩ <;> (rw [e] at b; cases b)
  · obtain ⟨u, b, t⟩ := (Record.also_word c).2; rw [e] at b; cases b; cases t; rcases c with ⟨_, _, _, _, b, _⟩ | ⟨_, ⟨_, _, b⟩ | ⟨_, _, b⟩⟩ <;> (rw [e] at b; cases b)
  · rw [e] at b; cases b
  · rw [e] at b; cases b
theorem not_guest_manage {x : Right} (g : x.guest = true) : x ≠ .manage := fun e => by subst e; cases g
/-- The same of who is out as somebody who manages. -/
theorem gone_like (z : ∀ d l, d.body = .says (.stop w .manage l) → (At h (a.saidIn p .manage) d ∧ a.counts h d ↔ At k (a.saidIn p .manage) d ∧ a.counts k d))
    (e : a.saidIn p .manage ≠ p → ∀ d l e m, At h (a.saidIn p .manage) d → a.counts h d → d.body = .says (.stop w .manage l) → e.name ∈ l → e.body = .says (.stop w .manage m) → (At h p e ↔ At k p e)) (s : Record) : (desk a h p).gone w s ↔ (desk a k p).gone w s := by
  constructor
  · rintro ⟨d, l, x, c, b, no, f⟩
    have ⟨x', c'⟩ := (z d l b).mp ⟨x, c⟩
    exact ⟨d, l, x', c', b, no, fun n q m y i bq => f n q m ((e n d l q m x c b i bq).mpr y) i bq⟩
  · rintro ⟨d, l, x, c, b, no, f⟩
    have ⟨x', c'⟩ := (z d l b).mpr ⟨x, c⟩
    exact ⟨d, l, x', c', b, no, fun n q m y i bq => f n q m ((e n d l q m x' c' b i bq).mp y) i bq⟩
/-- **Where the same of these words are here, count, and rest on as much, the desk says the same.** -/
theorem desk_like (go : ∀ s, (desk a h p).gone w s ↔ (desk a k p).gone w s) (at_ : ∀ t, Counter a x t → (At h p t ↔ At k p t)) (c : ∀ t, Counter a x t → At h p t → At k p t → (a.counts h t ↔ a.counts k t))
    (m : ∀ t y, Counter a x t → At h p t → At k p t → t.also y → y = x ∨ y = .manage → (a.may h t y ↔ a.may k t y)) : (desk a h p).Like (desk a k p) w x := by
  have both : ∀ {t}, Counter a x t → ∀ {P Q : Prop}, (At h p t → At k p t → (P ↔ Q)) → (At h p t ∧ P ↔ At k p t ∧ Q) := fun {t} i {P Q} f =>
    ⟨fun ⟨y, z⟩ => have y' := (at_ t i).mp y; ⟨y', (f y y').mp z⟩, fun ⟨y, z⟩ => have y' := (at_ t i).mpr y; ⟨y', (f y' y).mpr z⟩⟩
  have adm : ∀ s, (desk a h p).adm s ↔ (desk a k p).adm s := fun s => by
    by_cases i : ∃ u w, s.body = .says (.admit u w)
    · have ca : Counter a x s := .inr (.inl (.inr ⟨rfl, .inl i⟩))
      exact both ca fun y z => and_congr (c s ca y z) .rfl
    · exact ⟨fun z => absurd z.2.2 i, fun z => absurd z.2.2 i⟩
  have wdr : ∀ d, (desk a h p).wdr d ↔ (desk a k p).wdr d := fun d => by
    by_cases i : ∃ u l, d.body = .says (.withdraw u l)
    · have ca : Counter a x d := .inr (.inl (.inr ⟨rfl, .inr i⟩))
      exact both ca fun y z => and_congr (c d ca y z) .rfl
    · exact ⟨fun z => absurd z.2.2 i, fun z => absurd z.2.2 i⟩
  refine ⟨fun i => ?_, fun u => ?_, adm, fun s => ?_, wdr, fun d => ?_, fun d l => ?_, go⟩
  · by_cases l : i.also x
    · have ca : Counter a x i := .inl l
      exact both ca fun y z => and_congr (c i ca y z) (and_congr .rfl (m i x ca y z l (.inl rfl)))
    · exact ⟨fun z => absurd (.inl z.2.2.1) l, fun z => absurd (.inl z.2.2.1) l⟩
  · by_cases i : ∃ i c k, u.body = .says (.useOf i c k)
    · exact both (.inr (.inr (.inl i))) fun _ _ => .rfl
    · exact ⟨fun z => absurd z.2 i, fun z => absurd z.2 i⟩
  · by_cases i : ∃ u w, s.body = .says (.admit u w)
    · have al : s.also .manage := .inr ⟨rfl, .inl i⟩
      exact ⟨fun z => have y := (adm s).mp z.1; ⟨y, (m s .manage (.inr (.inl al)) z.1.1 y.1 al (.inr rfl)).mp z.2⟩, fun z => have y := (adm s).mpr z.1; ⟨y, (m s .manage (.inr (.inl al)) y.1 z.1.1 al (.inr rfl)).mpr z.2⟩⟩
    · exact ⟨fun z => absurd z.1.2.2 i, fun z => absurd z.1.2.2 i⟩
  · by_cases i : ∃ u l, d.body = .says (.withdraw u l)
    · have al : d.also .manage := .inr ⟨rfl, .inr i⟩
      exact ⟨fun z => have y := (wdr d).mp z.1; ⟨y, (m d .manage (.inr (.inl al)) z.1.1 y.1 al (.inr rfl)).mp z.2⟩, fun z => have y := (wdr d).mpr z.1; ⟨y, (m d .manage (.inr (.inl al)) y.1 z.1.1 al (.inr rfl)).mpr z.2⟩⟩
    · exact ⟨fun z => absurd z.1.2.2 i, fun z => absurd z.1.2.2 i⟩
  · by_cases i : ∃ y, d.body = .says (.stop w y l) ∧ a.joint x y
    · obtain ⟨y, b, j⟩ := i
      have ca : Counter a x d := .inr (.inr (.inr ⟨w, y, l, b, j⟩))
      exact both ca fun y z => and_congr (c d ca y z) .rfl
    · exact ⟨fun z => absurd z.2.2 i, fun z => absurd z.2.2 i⟩
theorem Entrance.ByEntry.guest (m : (desk a h p).ByEntry r x) : x.guest = true := let ⟨_, ⟨_, i, _⟩, _⟩ := m; i.2.2.1.1
theorem Entrance.InBy.guest (m : (desk a h p).InBy w x) : x.guest = true := let ⟨_, ⟨_, i, _⟩, _⟩ := m; i.2.2.1.1
/-- The same, where nothing has to be shown for a right that no invitation gives. -/
theorem by_same (f : x.guest = true → (desk a h p).Like (desk a k p) r.who x) : (desk a h p).ByEntry r x ↔ (desk a k p).ByEntry r x :=
  ⟨fun m => (f m.guest).by_.mp m, fun m => (f m.guest).by_.mpr m⟩
theorem in_same (f : x.guest = true → (desk a h p).Like (desk a k p) w x) : (desk a h p).InBy w x ↔ (desk a k p).InBy w x :=
  ⟨fun m => (f m.guest).in_.mp m, fun m => (f m.guest).in_.mpr m⟩
theorem Agree.down {p q : Part} (g : Agree p h k) (n : Near p q) : Agree q h k := fun f i => g f (by
  cases f <;> first | exact i.elim | exact ⟨i.1, i.2.elim (fun e => by rw [e]; exact n) .inr⟩)
theorem Agree.of_mem {s : Record} (m : .record s ∈ h) (p : Part) : Agree p (.record s :: h) h := fun _ _ => ⟨fun i => (List.mem_cons.mp i).elim (fun e => e ▸ m) id, .tail _⟩
theorem desk_near (L : a.Lawful) (cl : ∀ p, Near p (a.saidIn p .manage)) (g : Agree p h k) : desk a h p = desk a k p := by
  have at_ := g.at_ (.inl rfl)
  have ma := g.at_ (cl p)
  have cm : ∀ t, At k (a.saidIn p .manage) t → (a.counts h t ↔ a.counts k t) := fun t z => (L.near g).1 t (z.2 ▸ cl p)
  have c : ∀ t, At k p t → (a.counts h t ↔ a.counts k t) := fun t z => (L.near g).1 t (.inl z.2)
  have m : ∀ t y, At k p t → (a.may h t y ↔ a.may k t y) := fun t y z => ((L.near g).2.1 t z.2).1 y |>.1
  unfold desk; rw [at_, ma]
  congr 1 <;> funext i <;> first
    | (funext x; exact propext (exists_congr fun d => exists_congr fun l => and_congr_right fun z => and_congr (cm d z) .rfl))
    | (funext x; first
      | (funext d l; exact propext (and_congr_right fun z => and_congr (c d z) .rfl))
      | exact propext (and_congr_right fun z => and_congr (c i z) (and_congr .rfl (m i x z))))
    | exact propext (and_congr_right fun z => and_congr (c i z) .rfl)
    | exact propext ⟨fun z => ⟨⟨z.1.1, (c i z.1.1).mp z.1.2.1, z.1.2.2⟩, (m i _ z.1.1).mp z.2⟩, fun z => ⟨⟨z.1.1, (c i z.1.1).mpr z.1.2.1, z.1.2.2⟩, (m i _ z.1.1).mpr z.2⟩⟩
/-- One more record that is none of these words. -/
theorem at_beside {q : Record} (n : q ≠ s) : At (.record s :: h) p q ↔ At h p q := ⟨fun z => ⟨⟨(List.mem_cons.mp z.1.1).resolve_left fun e => n (by cases e; rfl), z.1.2⟩, z.2⟩, fun z => ⟨⟨.tail _ z.1.1, z.1.2⟩, z.2⟩⟩
theorem here_beside {t : Record} (n : t ≠ s) : Here (.record s :: h) t ↔ Here h t := ⟨fun z => ⟨(List.mem_cons.mp z.1).resolve_left fun e => n (by cases e; rfl), z.2⟩, fun z => ⟨.tail _ z.1, z.2⟩⟩
theorem more_like (no : ¬ Counter a x s) (ns : ∀ l, s.body ≠ .says (.stop w .manage l)) (cg : ∀ t l, Here h t → t.body = .says (.stop w .manage l) → (a.counts (.record s :: h) t ↔ a.counts h t)) (c : ∀ t, Counter a x t → At h p t → (a.counts (.record s :: h) t ↔ a.counts h t))
    (m : ∀ t y, Counter a x t → At h p t → t.also y → y = x ∨ y = .manage → (a.may (.record s :: h) t y ↔ a.may h t y)) : (desk a (.record s :: h) p).Like (desk a h p) w x :=
  desk_like (gone_like (fun d l b => have ne : d ≠ s := fun e => ns l (e ▸ b); ⟨fun ⟨z, y⟩ => have z := (at_beside ne).mp z; ⟨z, (cg d l z.1 b).mp y⟩, fun ⟨z, y⟩ => ⟨(at_beside ne).mpr z, (cg d l z.1 b).mpr y⟩⟩)
    fun _ _ _ _ m _ _ _ _ b => at_beside fun e => ns m (e ▸ b)) (fun _ i => at_beside fun e => no (e ▸ i)) (fun t i _ => c t i) fun t y i _ z l o => m t y i z l o

/-- It names a word by which they came in. -/
theorem entry_same (no : s.name ∉ r.under) : (∃ t u, At (.record s :: h) p t ∧ t.name ∈ r.under ∧ t.body = .says (.admit u r.who)) ↔ ∃ t u, At h p t ∧ t.name ∈ r.under ∧ t.body = .says (.admit u r.who) :=
  exists_congr fun _ => exists_congr fun _ => ⟨fun ⟨z, m, b⟩ => ⟨(at_beside fun e => no (by rw [← e]; exact m)).mp z, m, b⟩, fun ⟨z, m, b⟩ => ⟨(at_beside fun e => no (by rw [← e]; exact m)).mpr z, m, b⟩⟩

theorem entry_act (act : ¬ s.isWord) : (∃ t u, At (.record s :: h) p t ∧ t.name ∈ r.under ∧ t.body = .says (.admit u r.who)) ↔ ∃ t u, At h p t ∧ t.name ∈ r.under ∧ t.body = .says (.admit u r.who) :=
  exists_congr fun _ => exists_congr fun _ => ⟨fun ⟨z, m, b⟩ => ⟨(at_beside fun e => act ⟨_, e ▸ b⟩).mp z, m, b⟩, fun ⟨z, m, b⟩ => ⟨(at_beside fun e => act ⟨_, e ▸ b⟩).mpr z, m, b⟩⟩

/-! ## Whoever once had something had it as before -/

theorem entries_counts (nl : ∀ v z, s.body ≠ .says (.lend v z)) : (entries a).counts h s ↔ a.counts h s := ⟨fun c => c.resolve_right fun ⟨_, v, x, b, _⟩ => nl v x b, .inl⟩
theorem entries_took : (entries a).TookOver h s ↔ a.TookOver h s :=
  exists_congr fun _ => exists_congr fun _ => exists_congr fun _ => ⟨fun ⟨c, b, e⟩ => ⟨(entries_counts fun _ _ q => by rw [e] at q; cases q).mp c, b, e⟩, fun ⟨c, b, e⟩ => ⟨.inl c, b, e⟩⟩
theorem entries_heir : (entries a).Heir h p w ↔ a.Heir h p w := by
  constructor <;> intro i <;> induction i with
  | first w is => exact .first w is
  | handed s w k l hs b _ ih => exact .handed s w k l hs b ih
  | followed s w d hs b _ t ih => first | exact .followed s w d hs b ih (entries_took.mp t) | exact .followed s w d hs b ih (entries_took.mpr t)
theorem entries_had : (entries a).Had h w x ↔ a.Had h w x :=
  ⟨had_to (a := entries a) (b := a) (fun _ => id) (fun _ _ => id) entries_heir.mp entries_took.mp, had_to (a := a) (b := entries a) (fun _ => id) (fun _ _ => id) entries_heir.mpr entries_took.mpr⟩
theorem entries_moves : (entries a).Moves h s ↔ a.Moves h s := and_congr .rfl (and_congr .rfl entries_had)
theorem entries_against : (entries a).Against h w ↔ a.Against h w := by unfold Deciding.Against; simp only [entries_moves]; exact .rfl
theorem entries_succeeds : (entries a).Succeeds h s ↔ a.Succeeds h s := by unfold Deciding.Succeeds; simp only [entries_moves]
theorem no_manage : ¬ (desk a h p).InBy w .manage := fun m => nomatch m.guest
theorem entries_undisputed : (entries a).Undisputed h p ↔ a.Undisputed h p := and_congr (forall_congr' fun _ => not_congr ⟨And.left, fun o => ⟨o, no_manage⟩⟩) .rfl
theorem entries_proper (pr : (entries a).Proper h s x) : a.Proper h s x := ⟨pr.here, pr.signs, fun n m => pr.cites n (List.mem_append_left _ m), pr.hears, pr.itself, pr.new⟩

/-! ## The laws of the interface -/

theorem entries_lawful (B : a.Ground) : (entries a).Lawful := by
  have L := B.lawful
  exact {
    entitled := fun {h s w x} c b t => c.elim (fun c => .inl (L.entitled c b t)) fun ⟨_, v, y, e, m⟩ => .inr (by rw [e] at b; cases b; cases t; exact m)
    here := fun c => c.elim L.here fun ⟨hs, _, _, b, _⟩ => ⟨hs, ⟨_, b⟩⟩
    near := fun {p h k} g => by
      have ⟨c, m, n⟩ := L.near g
      have d : ∀ {q}, Near p q → desk a h q = desk a k q := fun n => desk_near L B.close (g.down n)
      refine ⟨fun s ns => or_congr (c s ns) (and_congr (g.here ns) (by rw [d ns])), fun r e => ⟨fun x => ?_, (m r e).2⟩, fun w => ⟨(n w).1, fun x => ?_⟩⟩
      · have d := d (q := r.part) (.inl e)
        refine ⟨or_congr ((m r e).1 x).1 (by rw [d]), and_congr (or_congr ((m r e).1 x).2 (and_congr (rooted_near (by rw [e]; exact g)) (and_congr (not_congr ((m r e).1 x).1) ?_))) (by rw [d])⟩
        rw [g.at_ (q := r.part) (.inl e)]
      · exact or_congr ((n w).2 x) (by rw [d (.inl rfl)])
    device := L.device
    one := fun m o => m.elim (fun m => o.1.elim (L.one m) fun z => z.2.1 m) o.2
    idle := fun {h s} ws nt nc => by
      have nc' : ¬ a.counts (.record s :: h) s := fun c => nc (.inl c)
      have ⟨m, n⟩ := L.idle ws nt nc'
      by_cases dup : .record s ∈ h
      · have e : ∀ p, desk a (.record s :: h) p = desk a h p := fun p => desk_near L B.close (.of_mem dup p)
        exact ⟨fun r x => or_congr (m r x) (by rw [e]), fun w p x => or_congr (n w p x) (by rw [e])⟩
      -- It is not here before, and it does not count now. So of all these words it is none that says something.
      have like : ∀ {p w x}, x.guest = true → (desk a (.record s :: h) p).Like (desk a h p) w x := fun {p w x} gx => by
        have new : ∀ q, ¬ At h q s := fun _ z => dup z.1.1
        have cs : ∀ t, At (.record s :: h) p t → a.counts (.record s :: h) t → At h p t ∧ a.counts h t := fun t z c => by
          have ne : t ≠ s := fun e => nc' (e ▸ c)
          exact ⟨(at_beside ne).mp z, (B.idle ws nt nc' ne).mp c⟩
        have sc : ∀ t, At h p t → a.counts h t → At (.record s :: h) p t ∧ a.counts (.record s :: h) t := fun t z c => by
          have ne : t ≠ s := fun e => new _ (e ▸ z)
          exact ⟨(at_beside ne).mpr z, (B.idle ws nt nc' ne).mpr c⟩
        have both : ∀ {t P}, At (.record s :: h) p t ∧ a.counts (.record s :: h) t ∧ P ↔ At h p t ∧ a.counts h t ∧ P := fun {t P} =>
          ⟨fun ⟨a, b, c⟩ => have ⟨x, y⟩ := cs t a b; ⟨x, y, c⟩, fun ⟨a, b, c⟩ => have ⟨x, y⟩ := sc t a b; ⟨x, y, c⟩⟩
        refine ⟨fun i => ?_, fun u => ?_, fun _ => both, fun t => and_congr both (m t _), fun _ => both, fun t => and_congr both (m t _), fun _ _ => both, gone_like (fun d l b => ?_) fun ns d l e m z c b i be => ?_⟩
        · show _ ∧ _ ∧ _ ∧ a.may _ i x ↔ _ ∧ _ ∧ _ ∧ a.may _ i x; rw [m i x]; exact both
        · refine ⟨fun ⟨z, b⟩ => ⟨(at_beside fun e => ?_).mp z, b⟩, fun ⟨z, b⟩ => ⟨⟨⟨.tail _ z.1.1, z.1.2⟩, z.2⟩, b⟩⟩
          obtain ⟨i, c, k, b⟩ := b; subst e; exact nc' (B.free z.1 b rfl nofun nofun)
        · have cs' : ∀ q t, At (.record s :: h) q t → a.counts (.record s :: h) t → At h q t ∧ a.counts h t := fun q t z c => by
            have ne : t ≠ s := fun e => nc' (e ▸ c)
            exact ⟨(at_beside ne).mp z, (B.idle ws nt nc' ne).mp c⟩
          refine ⟨fun ⟨z, c⟩ => cs' _ d z c, fun ⟨z, c⟩ => ?_⟩
          have ne : d ≠ s := fun e => new _ (e ▸ z)
          exact ⟨(at_beside ne).mpr z, (B.idle ws nt nc' ne).mpr c⟩
        · -- A list that an ending names is testimony.
          by_cases q : e = s
          case neg => exact at_beside q
          subst q
          by_cases pe : e.part = p
          · subst pe
            have ne : d ≠ e := fun q => nc' (q ▸ c)
            exact absurd (B.named ns ((at_beside ne).mp z) ((B.idle ws nt nc' ne).mp c) b i be) nt
          · exact ⟨fun z => absurd z.2 pe, fun z => absurd z.2 pe⟩
      exact ⟨fun r x => or_congr (m r x) (by_same like), fun w p x => or_congr (n w p x) (in_same like)⟩
    quiet := fun {h s r x} ws no => by
      have ⟨n1, n2⟩ := not_or.mp no
      have ⟨n2, n3⟩ := not_or.mp n2
      have n2 := Classical.not_not.mp n2
      have ⟨q1, q2, q3⟩ := L.quiet ws n1
      exact ⟨or_congr q1 n2, and_congr (or_congr q2 (and_congr (rooted_past fun _ => n3) (and_congr (not_congr q1) (entry_same fun e => n3 (.own _ e))))) (not_congr n2), q3⟩
    steady := fun {h s t} ws ne no => by
      refine or_congr (L.steady ws ne fun x y => no x (.inl y)) (and_congr (here_beside ne) (exists_congr fun v => exists_congr fun x => and_congr_right fun _ => ?_))
      exact Classical.not_not.mp (not_or.mp (not_or.mp (no x)).2).1
    reading := fun {h s v} b sh x sx => by
      have ⟨m, n⟩ := L.reading (h := h) b sh x sx
      have over : ∀ q y, v.over q y → y.sees = true := fun q y o => by cases v <;> first | exact o.elim | (cases sh; done) | (obtain ⟨_, rfl⟩ := o; exact sh)
      have hon : s.honours = [] := by unfold Record.honours; rw [b]; cases v <;> first | rfl | cases sh
      have kind : (∃ q y, v.over q y ∧ ¬ a.joint y .manage) ∨ ∃ c l u, v = .invite c l u := by
        cases v <;> first | (cases sh; done) | exact .inr ⟨_, _, _, rfl⟩ | exact .inl ⟨_, _, ⟨rfl, rfl⟩, B.sees rfl sh⟩
      have like : ∀ {p w}, x.guest = true → (desk a (.record s :: h) p).Like (desk a (.record s.mum :: h) p) w x := fun {p w} gx => by
        have no1 : ¬ Counter a x s := fun c => by
          rcases c with (⟨_, _, _, _, b', i⟩ | ⟨e, _⟩) | (⟨g, _⟩ | ⟨_, ⟨_, _, b'⟩ | ⟨_, _, b'⟩⟩) | ⟨_, _, _, b'⟩ | ⟨_, _, _, b', _⟩
          · rw [b] at b'; cases b'; rw [List.all_eq_true.mp sh x i] at sx; cases sx
          · subst e; cases gx
          · cases g
          all_goals (rw [b] at b'; cases b'; cases sh)
        have no2 : ¬ Counter a x s.mum := fun c => by
          rcases c with c | c | ⟨_, _, _, b'⟩ | ⟨_, _, _, b', _⟩
          · obtain ⟨_, _, b', t⟩ := (Record.also_word c); cases b'; cases t
          · obtain ⟨_, _, b', t⟩ := (Record.also_word c); cases b'; cases t
          · cases b'
          · cases b'
        have same : ∀ t, Counter a x t → t ≠ s ∧ t ≠ s.mum := fun t c => ⟨fun e => no1 (e ▸ c), fun e => no2 (e ▸ c)⟩
        have heard : ∀ m, Here h m → m.isWord → m.name ∈ s.honours → m.name ∈ s.heard := fun m _ _ i => by rw [hon] at i; cases i
        have go : ∀ m, (desk a (.record s :: h) p).gone w m ↔ (desk a (.record s.mum :: h) p).gone w m := by
          have ne : ∀ {d : Record} {v l}, d.body = .says (.stop v .manage l) → d ≠ s ∧ d ≠ s.mum := fun b' => ⟨fun e => (by rw [e, b] at b'; cases b'; cases sh), fun e => (by rw [e] at b'; cases b')⟩
          refine gone_like (fun d l b' => ?_) fun _ _ _ _ _ _ _ _ _ b' => (at_beside (ne b').1).trans (at_beside (ne b').2).symm
          refine and_congr ((at_beside (ne b').1).trans (at_beside (ne b').2).symm) ((B.beside b kind heard (ne b').1).2 (fun q y w z o b2 t2 => ?_) (ne b').2)
          rw [b'] at b2; cases b2; cases t2; exact B.sees rfl (over q y o)
        refine desk_like go (fun t c => (at_beside (same t c).1).trans (at_beside (same t c).2).symm) (fun t c _ _ => ?_) fun t y c _ _ _ o => ?_
        · obtain ⟨v', b'⟩ := c.word
          cases tk : v'.takes with
          | none =>
            rename_i z z'
            have nh : (∀ x k l, v' ≠ .hand x k l) ∧ ∀ n, v' ≠ .takeOver n := by
              rcases c with c | c | ⟨_, _, _, b3⟩ | ⟨_, _, _, b3, _⟩
              · obtain ⟨_, _, b3, t3⟩ := (Record.also_word c); rw [b3] at b'; cases b'; rw [t3] at tk; cases tk
              · obtain ⟨_, _, b3, t3⟩ := (Record.also_word c); rw [b3] at b'; cases b'; rw [t3] at tk; cases tk
              · rw [b3] at b'; cases b'; exact ⟨nofun, nofun⟩
              · rw [b3] at b'; cases b'; exact ⟨nofun, nofun⟩
            exact ⟨fun _ => B.free z'.1 b' tk nh.1 nh.2, fun _ => B.free z.1 b' tk nh.1 nh.2⟩
          | some z =>
            refine (B.beside b kind heard (same t c).1).2 (fun q y w z o b2 t2 => ?_) (same t c).2
            have zs : z.sees = false := by
              rcases c with c | c | ⟨_, _, _, b3⟩ | ⟨_, _, _, b3, _⟩
              · obtain ⟨_, _, b3, t3⟩ := (Record.also_word c); rw [b3] at b2; cases b2; rw [t3] at t2; cases t2; rfl
              · obtain ⟨_, _, b3, t3⟩ := (Record.also_word c); rw [b3] at b2; cases b2; rw [t3] at t2; cases t2; rfl
              · rw [b3] at b2; cases b2; cases t2
              · rw [b3] at b2; cases b2; cases t2; rfl
            exact B.sees zs (over q y o)
        · exact (B.beside b kind heard (same t c).1).1 y fun q z oz => B.sees (o.elim (fun e => e ▸ sx) fun e => e ▸ rfl) (over q z oz)
      exact ⟨fun r => Or.imp (m r) (by_same like).mp, fun w p => Or.imp (n w p) (in_same like).mp⟩
    still := fun {h x} act nt => by
      have ⟨c, m, n⟩ := L.still act nt
      have like : ∀ {p w y}, y.guest = true → (desk a (.record x :: h) p).Like (desk a h p) w y := fun _ => more_like (fun c => act c.word) (fun _ e => act ⟨_, e⟩) (fun t _ _ _ => c t) (fun t _ _ => c t) fun t y _ _ _ _ => ((m t).1 y).1
      refine ⟨fun s => ?_, fun r => ⟨fun y => ⟨or_congr ((m r).1 y).1 (by_same like), and_congr (or_congr ((m r).1 y).2 (and_congr (rooted_past fun w => absurd w act) (and_congr (not_congr ((m r).1 y).1) (entry_act act)))) (not_congr (by_same like))⟩, (m r).2⟩, fun w p => ⟨(n w p).1, fun y => or_congr ((n w p).2 y) (in_same like)⟩⟩
      refine or_congr (c s) ?_
      by_cases e : s = x
      · subst e; exact ⟨fun ⟨_, _, _, b, _⟩ => absurd ⟨_, b⟩ act, fun ⟨_, _, _, b, _⟩ => absurd ⟨_, b⟩ act⟩
      · exact and_congr (here_beside e) (exists_congr fun v => exists_congr fun y => and_congr_right fun _ => by_same like)
    somebody := fun h => (L.somebody h).imp fun _ => .inl
    settled := fun b c later => .inl (L.settled b ((entries_counts fun _ _ e => by rw [b] at e; cases e).mp c) later)
    dropped := fun b c later => .inl (L.dropped b ((entries_counts fun _ _ e => by rw [b] at e; cases e).mp c) later)
    bound := fun ws t no => L.bound ws t fun c => no (.inl c)
    given := fun {h G} nf cl => by
      have ⟨n, m⟩ := L.given nf cl
      -- Whoever came by an invitation came by the word of somebody who may let people in.
      have none_ : ∀ {p w x s}, G w → ¬ (desk a h p).Enters w x s := fun {p w x s} gw ⟨i, ⟨hi, ci, ⟨_, c, l, u, b, _⟩, _⟩, _, ⟨_, _, t, ⟨⟨ht, _⟩, c', k', l', n', b', bt⟩, tw, _⟩, _⟩ => by
        have gi : G i.who := cl i w hi.1 ⟨_, b, .inr ⟨c, l, u, rfl, t, k', ht.1, tw, by rw [b] at b'; cases b'; exact bt⟩⟩ gw
        exact m i .admit gi nofun (L.entitled ci b rfl)
      exact ⟨fun w p x gw no y => y.elim (n w p x gw no) fun ⟨_, e, _⟩ => none_ gw e, fun r x gr no y => y.elim (m r x gr no) fun ⟨_, e, _⟩ => none_ gr e⟩
    nearby := fun {p h k} g w => by
      have ⟨o, s⟩ := L.nearby g w
      have d := desk_near L B.close g
      exact ⟨fun x => and_congr (o x) (by rw [d]), fun me => or_congr (s me) (by rw [d])⟩
    apart := fun o => L.apart o.1
    readers := ⟨Or.imp L.readers.1 id, fun n no => n.imp (fun n => L.readers.2 n no) id⟩ }
end
end Ecrdt.One
