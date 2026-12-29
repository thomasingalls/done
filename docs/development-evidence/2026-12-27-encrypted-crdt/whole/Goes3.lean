import Goes2
import Claims
/-! **When a wrong verdict passes a line about what counts.** Each of these compares a library that judges by `J` with `asMeant`, and says how far the two may differ before that line breaks. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing} {J : List Fact → Part → Record → Verdict}

/-- What is right, by the definitions. -/
noncomputable abbrev right_ (a : Deciding) (h : List Fact) (p : Part) (r : Record) : Verdict := answer (stage a h p) r
section
variable (me : Owner) {l : List Event} (c : Calm l)
include c
theorem ref_by (r : Record) : Ref (judges K a o J) ((judges K a o J).run me l) r ↔ (J (held a me l) r.part r).isRefused = true := by unfold Ref; rw [by_verdict me c.quiet]
theorem acc_by (r : Record) : Acc (judges K a o J) ((judges K a o J).run me l) r ↔ J (held a me l) r.part r = .accepted := by unfold Acc; rw [by_verdict me c.quiet]
theorem ref_is (r : Record) : Ref (asMeant K a o) ((asMeant K a o).run me l) r ↔ (right_ a (held a me l) r.part r).isRefused = true := by unfold Ref; rw [verdict_is me c]
theorem acc_is (r : Record) : Acc (asMeant K a o) ((asMeant K a o).run me l) r ↔ right_ a (held a me l) r.part r = .accepted := by unfold Acc; rw [verdict_is me c]
end
/-- Bounds hold as long as whatever is over one is refused, for whatever else that may be wrong. -/
theorem over_COST_5 (up : ∀ h p r, At h p r → ¬ r.isWord → ¬ Listed (stage a h p) r → Over (stage a h p) r → (J h p r).isRefused = true)
    (no : ∀ h p r, At h p r → J h p r = .refused (.ground .bound) → Over (stage a h p) r) : COST_5 a (judges K a o J) := by
  intro me l w p h s S c one
  have old := lines_COST_5 (K := K) (a := a) (o := o) me l w p c one
  refine ⟨fun rs nd all => Classical.byContradiction fun big => ?_, fun r hr hw lt low one_ => ?_⟩
  rotate_left
  · have ov := (old.2 r hr hw lt low one_).1
    refine ⟨ov, fun e => ov ?_⟩
    have pe : r.part = p := hr.2
    subst pe
    rw [show (judges K a o J).verdict s r = _ from by_verdict me c.quiet r] at e; exact no _ _ r hr e
  have ne : rs ≠ [] := by rintro rfl; exact big (Nat.zero_le _)
  obtain ⟨r, m, top⟩ := last_of rs ne fun x hx y hy e => one x y (all x hx).1.1 (all y hy).1.1 e
  have ⟨hr, rw_, act, _, nl, nr⟩ := all r m
  have pe : r.part = p := hr.2
  have over : Over S r := by
    refine .inr ⟨(rs.erase r).take (S.most r.who), (nd.erase r).sublist (List.take_sublist _ _), ?_, ?_⟩
    · rw [List.length_take, List.length_erase_of_mem m, rw_]; show min (a.most h w p) _ = a.most h w p; omega
    · intro x hx
      have mx := (List.Nodup.mem_erase_iff nd).mp (List.mem_of_mem_take hx)
      have ⟨x1, x3, x4, x5, _⟩ := all x mx.2
      exact ⟨x1, x4, x3.trans rw_.symm, x5, top x mx.2 mx.1⟩
  subst pe
  exact nr ((ref_by me c r).mpr (up _ _ r hr act nl over))
/-- Numbers stay in reach, and nothing is given away twice, as long as nothing counts that ought not to. -/
theorem over_COST_8 (up : ∀ h p r, At h p r → ¬ r.isWord → ¬ Listed (stage a h p) r → J h p r = .accepted → right_ a h p r = .accepted) : COST_8 a (judges K a o J) := by
  intro me l r h S c he act ac nl
  exact lines_COST_8 (K := K) (a := a) (o := o) me l r c he act ((acc_is me c r).mpr (up _ _ r ⟨he, rfl⟩ act nl ((acc_by me c r).mp ac))) nl
theorem over_CLAIM_3 (law : a.Lawful) (up : ∀ h p r, At h p r → ¬ r.isWord → J h p r = .accepted → right_ a h p r = .accepted)
    (no : ∀ h p r, At h p r → ¬ r.isWord → J h p r = .refused (.ground .claim) → right_ a h p r = .refused (.ground .claim)) : CLAIM_3 a (judges K a o J) := by
  have old := lines_CLAIM_3 (K := K) (a := a) (o := o) law
  refine ⟨?_, ?_⟩
  · intro me l p g most h s S c one bound cs nd all
    refine old.1 me l p g most c one bound cs nd fun x m => ?_
    have ⟨t, act, ac, rest⟩ := all x m
    exact ⟨t, act, (acc_is me c x.1).mpr (up _ _ _ ⟨t.1, rfl⟩ act ((acc_by me c x.1).mp ac)), rest⟩
  · intro me l r c h S cl he act e sh free lapse bad
    rw [by_verdict me cl.quiet] at bad
    refine old.2 me l r c cl he act e sh free lapse ?_
    rw [verdict_is me cl]; exact no _ _ _ ⟨he, rfl⟩ act bad
/-- What is settled counts, and what is late does not. -/
theorem over_FORGET_25 (law : a.Lawful) (up : ∀ h p r, At h p r → r.WellMade → Listed (stage a h p) r → J h p r = .accepted)
    (dn : ∀ h p r, At h p r → r.WellMade → Behind (stage a h p) r → ¬ Listed (stage a h p) r → (J h p r).isRefused = true) : FORGET_25 a (judges K a o J) := by
  intro me l r h S made c he
  refine ⟨fun li more d => ?_, fun b nl => (ref_by me c r).mpr (dn _ _ r ⟨he, rfl⟩ made b nl)⟩
  exact (acc_by me (calm_append c d) r).mpr (up _ _ r ⟨⟨held_grows law me l more _ he.1, he.2⟩, rfl⟩ made (listed_grows law me l more li))
theorem over_KNOW_7 (law : a.Lawful) (up : ∀ h p r, At h p r → r.WellMade → Listed (stage a h p) r → J h p r = .accepted) (word : ∀ h p r, At h p r → r.isWord → right_ a h p r = .accepted → J h p r = .accepted) :
    KNOW_7 a (judges K a o J) := by
  intro me l r c he f more d
  have fin := (by_final me c r).mp f
  have old := lines_KNOW_7 (K := K) (a := a) (o := o) law me l r c he f more d
  have he' : Here (held a me (l ++ more)) r := ⟨held_grows law me l more _ he.1, he.2⟩
  rcases fin with ⟨_, f⟩ | ⟨w, _⟩
  · have ⟨made, li⟩ : r.WellMade ∧ Listed (stage a (held a me l) r.part) r := by cases f; exact ⟨‹_›, ‹_›⟩
    exact ⟨(acc_by me c r).mpr (up _ _ r ⟨he, rfl⟩ made li), (acc_by me (calm_append c d) r).mpr (up _ _ r ⟨he', rfl⟩ made (listed_grows law me l more li)), old.2.2⟩
  · exact ⟨(acc_by me c r).mpr (word _ _ r ⟨he, rfl⟩ w ((acc_is me c r).mp old.1)), (acc_by me (calm_append c d) r).mpr (word _ _ r ⟨he', rfl⟩ w ((acc_is me (calm_append c d) r).mp old.2.1)), old.2.2⟩
theorem over_RIGHTS_5 (up : ∀ h p r, At h p r → r.isWord → (J h p r = .accepted ↔ right_ a h p r = .accepted)) : RIGHTS_5 a (judges K a o J) := by
  intro me l h s c
  have old := lines_RIGHTS_5 (K := K) (a := a) (o := o) me l c
  refine ⟨old.1, fun r he w => ?_⟩
  exact (acc_by me c r).trans ((up _ _ r ⟨he, rfl⟩ w).trans ((acc_is me c r).symm.trans (old.2 r he w)))
theorem over_EVOLVE_12 (up : ∀ h p r, At h p r → ¬ r.isWord → (J h p r = .waiting .newer ↔ right_ a h p r = .waiting .newer)) : EVOLVE_12 a (judges K a o J) := by
  intro me l r h S s c he act
  have old := lines_EVOLVE_12 (K := K) (a := a) (o := o) me l r c he act
  have same : (judges K a o J).verdict s r = .waiting .newer ↔ (asMeant K a o).verdict ((asMeant K a o).run me l) r = .waiting .newer := by
    rw [show (judges K a o J).verdict s r = _ from by_verdict me c.quiet r, verdict_is me c]; exact up _ _ r ⟨he, rfl⟩ act
  exact ⟨fun x y z => same.mpr (old.1 x y z), fun x => old.2 (same.mp x)⟩
/-- Conditions are only asked of acts that nothing else stands against. -/
theorem over_APP_6 (up : ∀ h p r, Fit (stage a h p) r → J h p r = right_ a h p r) : APP_6 a (judges K a o J) := by
  intro me l p h s S c
  have ⟨j, old⟩ := lines_APP_6 (K := K) (a := a) (o := o) me l p c
  have ve : ∀ e, Fit S e → (judges K a o J).verdict s e = (asMeant K a o).verdict ((asMeant K a o).run me l) e := fun e he => by
    rw [show (judges K a o J).verdict s e = _ from by_verdict me c.quiet e, verdict_is me c]
    have q : e.part = p := he.1.2
    subst q; exact up _ _ e he
  have same : ∀ e, Fit S e → (Acc (judges K a o J) s e ↔ Acc (asMeant K a o) ((asMeant K a o).run me l) e) := fun e he => by unfold Acc; rw [ve e he]
  refine ⟨fun e he => ?_, fun e he => ⟨fun ac nl n m => ?_, fun na => (by rw [ve e he]; exact (old e he).2 fun q => na ((same e he).mpr q))⟩⟩
  · have ⟨yes, no⟩ := j e he
    refine ⟨fun y => ⟨fun x fx sx ax => (yes ((same e he).mp y)).1 x fx sx ((same x fx).mp ax), fun n hn => ⟨((yes ((same e he).mp y)).2 n hn).1, (same n ((yes ((same e he).mp y)).2 n hn).1).mpr ((yes ((same e he).mp y)).2 n hn).2⟩⟩, fun y => ?_⟩
    exact (no fun q => y ((same e he).mpr q)).imp (fun ⟨x, fx, ax, q⟩ => ⟨x, fx, (same x fx).mpr ax, q⟩) (Or.imp (fun ⟨y, x, fy, st, q, fx, ax, q'⟩ => ⟨y, x, fy, st, q, fx, (same x fx).mpr ax, q'⟩)
      fun ⟨n, fn, q, na⟩ => ⟨n, fn, q, fun q => na ((same n fn).mp q)⟩)
  · obtain ⟨x, fx, e, ax⟩ := (old e he).1 ((same e he).mp ac) nl n m; exact ⟨x, fx, e, (same x fx).mpr ax⟩
/-- Work from elsewhere: it is enough that nothing counts that is not well made. -/
theorem over_MOVE_4 (law : o.Lawful) (up : ∀ h p r, At h p r → ¬ r.isWord → J h p r = .accepted → Listed (stage a h p) r ∨ r.WellMade) : MOVE_4 a (judges K a o J) := by
  refine ⟨?_, fun me l w p b cl one rd => ?_, fun me l win f i t b u v d g _ _ _ e => nomatch e⟩
  · intro me l p i w run v h c cl e
    have ec : c = sceneBy a J h p := by_scene me cl.quiet p
    rw [show (judges K a o J).credits _ p i = _ from by_credits me cl.quiet p i, ← ec] at e
    obtain ⟨m, r, n, f, mk, it, at_, hr, get, d⟩ := pick_some e
    obtain ⟨_, _, _, d, ex⟩ | ⟨b, sp, d, bi, did, ex⟩ := d
    · cases ex
    · cases ex
      have pe : r.part = p := did.1.2
      have := up _ _ r ⟨did.1.1, rfl⟩ (fun ⟨w, b⟩ => by have := did.2.2.1; simp [Record.effects, b] at this) ((acc_by me cl r).mp did.2.1.2)
      exact ⟨r, n, f, b, sp, did, d, bi, rfl, rfl, this.imp (fun q => pe ▸ q) fun q => q.fits f (List.mem_of_getElem? get) b sp d⟩
  · exact ((by_TYPE_3 (K := K) (a := a) (J := J) law me l w p cl one rd).2.2 b).1
/-- An act over many things keeps each. It is enough that nothing counts that is not well made, or that needs something that does not count. -/
theorem over_EDIT_16 (law : o.Lawful) (up : ∀ h p r, At h p r → ¬ r.isWord → J h p r = .accepted → r.WellMade)
    (need : ∀ h p r, At h p r → ¬ r.isWord → J h p r = .accepted → ¬ Listed (stage a h p) r → ∀ n ∈ r.needs, ∃ x, At h p x ∧ x.name = n ∧ J h p x = .accepted) : EDIT_16 K a o (judges K a o J) := by
  intro me l w p r n i sp e h s c cl one rd m did op put top there live old last uncut kept
  have shows := by_TYPE_3 (K := K) (a := a) (J := J) law me l w p cl one rd
  have real : c.Real := scene_by me cl.quiet one p
  have act : ¬ r.isWord := fun ⟨w, b⟩ => by have := did.2.2.1; simp [Record.effects, b] at this
  have pe : r.part = p := did.1.2
  have ac : J h p r = .accepted := pe ▸ (acc_by me cl r).mp did.2.1.2
  have good : r.WellMade := up h p r did.1 act ac
  obtain ⟨ps, t⟩ := in_turn (K := K) real
  have pm : Puts K c m := .inr ⟨⟨r, n, e, rfl, rfl, rfl, rfl, put, did⟩, there⟩
  have lies : Lies K o c i m := by
    have free : ¬ Lost_ K o c m := fun h => by obtain ⟨_, b, e⟩ := h.moved; rw [show m.spot.box = none from top] at e; cases e
    have mem : m ∈ ps.filter fun m => @decide (¬ Undone c m ∧ ¬ Lost_ K o c m) (Classical.propDecidable _) :=
      List.mem_filter.mpr ⟨(t.2 m).mpr pm, @decide_eq_true _ (Classical.propDecidable _) ⟨live, free⟩⟩
    obtain ⟨l1, l2, e⟩ := List.append_of_mem mem
    refine (lies_iff t).mpr ?_
    have ord : (l1 ++ m :: l2).Pairwise fun a b => Earlier (a.line, a.at_) (b.line, b.at_) := e ▸ t.1.filter _
    have := tree_last (sk := Sunk K o c) l1 l2 m top fun x hx xi => by
      have lt := (List.pairwise_cons.mp (List.pairwise_append.mp ord).2.1).1 x hx
      have px : Puts K c x := (t.2 x).mp (List.mem_filter.mp (e ▸ List.mem_append_right _ (List.mem_cons_of_mem _ hx) : x ∈ ps.filter _)).1
      rcases last x px xi with f | f
      · cases puts_one real px pm f; exact Earlier.once _ lt
      · exact Earlier.once _ (Earlier.through lt f)
    rw [e]; exact this
  have alone : ∀ b, ¬ In K o c i b := fun b hb => by
    cases hb with
    | here _ m' _ at_ box => cases one_place lies at_; rw [show m.spot.box = none from top] at box; cases box
    | up _ m' _ _ at_ box _ => cases one_place lies at_; rw [show m.spot.box = none from top] at box; cases box
  refine ⟨(shows.2.1 i sp).mpr ⟨⟨Stays.free op ⟨⟨m, lies⟩, fun b hb => ?_⟩, fun b hb => hb.elim (fun e => e ▸ old) fun h => absurd h (alone b)⟩, m, lies, rfl⟩, fun x => (good.alone x).1, fun nl x hx => ?_⟩
  · rcases hb with rfl | hb
    · exact ⟨⟨m, lies⟩, kept, .inl uncut⟩
    · exact absurd hb (alone b)
  · obtain ⟨y, fy, e, ay⟩ := need h p r did.1 act ac nl x hx
    have : y.part = p := fy.2
    exact ⟨y, fy, e, (acc_by me cl y).mpr (by rw [this]; exact ay)⟩
/-- `asMeant` has both. -/
theorem right_made {h : List Fact} {p : Part} {r : Record} (act : ¬ r.isWord) (ac : right_ a h p r = .accepted) : r.WellMade := (answer_yes act ac).1.made
theorem right_needs {h : List Fact} {p : Part} {r : Record} (at_ : At h p r) (act : ¬ r.isWord) (ac : right_ a h p r = .accepted) (nl : ¬ Listed (stage a h p) r) :
    ∀ n ∈ r.needs, ∃ x, At h p x ∧ x.name = n ∧ Good (stage a h p) x ∧ right_ a h p x = .accepted := by
  intro n m
  have ⟨good, sn⟩ := answer_yes act ac
  have j := right_answer (a := a) h p
  cases id good with
  | settled _ _ l => exact absurd l nl
  | fit _ _ _ _ _ _ found here rest =>
    have ⟨x, z⟩ := here n m
    have f : Fit (stage a h p) (found n) := ⟨x, (rest n m).act, rest n m⟩
    have s2 := ((j r ⟨at_, act, good⟩).1 sn).2 (found n) ⟨nl, f, z.symm ▸ m⟩
    exact ⟨found n, x, z, rest n m, ((answer_good (rest n m) x).resolve_right fun q => q.1 s2.2).1⟩
/-- One more act that has no say, or one more word that does not concern it, leaves a record alone, if the difference to what is right does not come from there. -/
theorem over_GO_1 (law : a.Lawful) (loc : ByEvidence J) (up : ∀ h r x, Grounded (.record x :: h) → Here h r → ¬ r.isWord → ¬ x.isWord → ¬ a.tells h x → NoSay (stage a h r.part) r x → (∀ y, Under (stage a h r.part) r y → y.only = []) →
    ((right_ a (.record x :: h) r.part r = .accepted ↔ right_ a h r.part r = .accepted) ∧ ((right_ a (.record x :: h) r.part r).isRefused = true ↔ (right_ a h r.part r).isRefused = true)) →
    (J (.record x :: h) r.part r = .accepted ↔ J h r.part r = .accepted) ∧ ((J (.record x :: h) r.part r).isRefused = true ↔ (J h r.part r).isRefused = true)) : GO_1 a (judges K a o J) := by
  intro me h r x gr he ra xa te no un s t
  have old := lines_GO_1 (K := K) (a := a) (o := o) law me h r x gr he ra xa te no un
  unfold Acc Ref at *; dsimp only at old
  rw [verdict_on law, verdict_on law] at old
  rw [show (judges K a o J).verdict s r = _ from verdictBy_on law loc me _ r, show (judges K a o J).verdict t r = _ from verdictBy_on law loc me _ r]
  exact up h r x gr he ra xa te no un old
theorem over_RIGHTS_9 (law : a.Lawful) (loc : ByEvidence J) (up : ∀ h r s, Grounded (.record s :: h) → OneName (.record s :: h) → Here h r → ¬ r.isWord → s.isWord → ¬ Concerns a h r s → (∀ y, Under (stage a h r.part) r y → y.only = []) →
    ((right_ a (.record s :: h) r.part r = .accepted ↔ right_ a h r.part r = .accepted) ∧ ((right_ a (.record s :: h) r.part r).isRefused = true ↔ (right_ a h r.part r).isRefused = true)) →
    (J (.record s :: h) r.part r = .accepted ↔ J h r.part r = .accepted) ∧ ((J (.record s :: h) r.part r).isRefused = true ↔ (J h r.part r).isRefused = true)) : RIGHTS_9 a (judges K a o J) := by
  intro me h r x gr on_ he ra xa no un s t
  have old := lines_RIGHTS_9 (K := K) (a := a) (o := o) law me h r x gr on_ he ra xa no un
  unfold Acc Ref at *; dsimp only at old
  rw [verdict_on law, verdict_on law] at old
  rw [show (judges K a o J).verdict s r = _ from verdictBy_on law loc me _ r, show (judges K a o J).verdict t r = _ from verdictBy_on law loc me _ r]
  exact up h r x gr on_ he ra xa no un old
/-- What counts, exactly. Acts may differ from what is right only where they have a condition, or wait. -/
theorem over_MERGE_14 (up : ∀ h p r, At h p r → ¬ r.isWord → (J h p r = .accepted → Good (stage a h p) r) ∧ (Bad (stage a h p) r → (J h p r).isRefused = true) ∧
    ((J h p r).isRefused = true → Bad (stage a h p) r ∨ Good (stage a h p) r ∧ (J h p r = .refused .condition ∨ J h p r = .refused .rests)) ∧ (Grounded h → (∀ y, Under (stage a h p) r y → y.only = []) → Good (stage a h p) r → J h p r = .accepted)) :
    MERGE_14 a (judges K a o J) := by
  intro me l r h s S c he act
  have ⟨u1, u2, u3, u4⟩ := up h r.part r ⟨he, rfl⟩ act
  refine ⟨fun x => u1 ((acc_by me c r).mp x), fun x => (ref_by me c r).mpr (u2 x), fun x => ?_, fun g f x => (acc_by me c r).mpr (u4 g f x)⟩
  rw [show (judges K a o J).verdict s r = _ from by_verdict me c.quiet r]; exact u3 ((ref_by me c r).mp x)
/-- What `asMeant` does about it. -/
theorem right_MERGE_14 {h : List Fact} {p : Part} {r : Record} (at_ : At h p r) (act : ¬ r.isWord) : (right_ a h p r = .accepted → Good (stage a h p) r) ∧ (Bad (stage a h p) r → (right_ a h p r).isRefused = true) ∧
    ((right_ a h p r).isRefused = true → Bad (stage a h p) r ∨ Good (stage a h p) r ∧ (right_ a h p r = .refused .condition ∨ right_ a h p r = .refused .rests)) ∧
    (Grounded h → (∀ y, Under (stage a h p) r y → y.only = []) → Good (stage a h p) r → right_ a h p r = .accepted) := by
  refine ⟨fun x => (answer_yes act x).1, fun b => (by rw [show right_ a h p r = _ from answer_bad act b]; rfl), fun x => ?_, fun ⟨time, t⟩ free g =>
    ((answer_good g at_).resolve_right fun x => x.1 (free_stands t _ r (Nat.le_refl _) ⟨at_, act, g⟩ free)).1⟩
  refine (Classical.em (Bad (stage a h p) r)).imp id fun nb => ?_
  by_cases g : Good (stage a h p) r
  · exact ⟨g, (answer_good g at_).elim (fun q => by rw [show right_ a h p r = _ from q.1] at x; cases x) fun q => q.2.imp And.left And.left⟩
  · rw [show right_ a h p r = _ from answer_waits act nb g] at x; cases x
end Ecrdt.One
