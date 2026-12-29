import Breaks27
/-! **Lines that follow from `TYPE_3`.** Whatever library shows just what is on view, and every page in its order, keeps these seven as well. They hold because of how `Things` says where a thing is and what is on view. **So they are tests of these
    definitions, and nobody who builds a library learns anything from them that `TYPE_3` had not said.** That is worth knowing, because a bad library that breaks one of them always breaks `TYPE_3` too.

    The proofs are those that `Meets2` and `Meets3` have for `asMeant`. Nothing in them asks which library it is. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing} {L : Library}

/-- The scene of any library is one that can be. -/
theorem real_any {s : L.State} {h : List Fact} (one : OneName h) (p : Part) : (scene a L s h p).Real :=
  ⟨⟨h.filterMap fun | .record r => some r | _ => none, fun _ x => List.mem_filterMap.mpr ⟨_, x.1.1, rfl⟩⟩, fun r s x y e => one r s x.1 y.1 e⟩
theorem follows_TREE_1 (t3 : TYPE_3 K a o L) : TREE_1 a L := by
  intro me l w p s cl one rd
  have t := t3 me l w p cl one rd
  refine ⟨fun i b b' x y => ?_, fun i t' => ?_⟩
  · obtain ⟨_, m, lm, rfl⟩ := ((t.2.2 b).2.2 i).mp x; obtain ⟨_, n, ln, rfl⟩ := ((t.2.2 b').2.2 i).mp y
    cases one_place lm ln; rfl
  · -- Each step up is a step in the scene.
    have step : ∀ {x b}, (∃ sp, L.where_ s w p x = some sp ∧ sp.box = some b) → In K o (scene a L s (held a me l) p) x b := fun ⟨sp, e, bx⟩ => by
      obtain ⟨_, m, lm, rfl⟩ := (t.2.1 _ _).mp e; exact .here _ m _ lm bx
    have all : ∀ {x b}, Relation.TransGen (fun x b => ∃ sp, L.where_ s w p x = some sp ∧ sp.box = some b) x b → In K o (scene a L s (held a me l) p) x b := fun t => by
      induction t with | single h => exact step h | tail _ h ih => exact ih.trans (step h)
    exact never_inside (all t')
theorem follows_SEQ_2 (t3 : TYPE_3 K a o L) (law : o.Lawful) : SEQ_2 K a o L := by
  intro me l w p b x y mx my below h s c cl one rd lx ly hang ⟨q, pq⟩
  have real : c.Real := real_any one p
  have page := (t3 me l w p cl one rd).2.2 b
  obtain ⟨r, n, f, s0, hr, get, at_, sp, _, lv⟩ := lies_put real lx
  have : mx.spot = s0 := lv.resolve_right fun z => by rw [z] at hang; cases hang
  rw [this] at hang
  have px : PlaceOf o c mx.at_ (o.go q (stepOf r s0 below mx.at_)) := by have := PlaceOf.next r n f s0 below my.at_ q hr get sp hang pq; rwa [← at_] at this
  have lands : if below then o.before q (o.go q (stepOf r s0 below mx.at_)) else o.before (o.go q (stepOf r s0 below mx.at_)) q := by
    cases hd : s0.slot with
    | beside to next b =>
      rw [hd] at hang; cases hang
      rw [show stepOf r s0 below mx.at_ = .hung below mx.at_ by unfold stepOf; rw [hd]]
      cases below with | true => exact (law.lands q _).2 | false => exact (law.lands q _).1
    | dated last =>
      rw [hd] at hang; cases hang
      rw [show stepOf r s0 true mx.at_ = .timed (r.day.getD 0) mx.at_ by unfold stepOf; rw [hd]]; exact law.later q _ _
    | _ => rw [hd] at hang; cases hang
  cases below with
  | true => exact fun sub => law.once _ (law.through ((on_page page lx ly sub).before real px pq) lands)
  | false => exact fun sub => law.once _ (law.through ((on_page page ly lx sub).before real pq px) lands)
theorem follows_SEQ_8 (t3 : TYPE_3 K a o L) (law : o.Lawful) : SEQ_8 K a o L := by
  intro me l w p b x y mx my z z' d e' h s c cl one rd lx ly sx sy dx dy lt known excuse sub
  have real : c.Real := real_any one p
  have page := (t3 me l w p cl one rd).2.2 b
  have place : ∀ {i m z t}, Lies K o c i m → m.spot.slot = .dated z → States c m.at_ t → (∀ u, z = some u → ∃ q, PlaceOf o c u q) →
      ∃ l, PlaceOf o c m.at_ (o.dated (o.way l) t m.at_) ∧ (z = none ∧ l = [] ∨ ∃ u, z = some u ∧ PlaceOf o c u (o.way l)) ∧
        ∀ a t n, a ++ [.timed t n] <+: l → Followed c m.at_ n ∧ States c n t ∧ PlaceOf o c n (o.way (a ++ [.timed t n])) := by
    intro i m z t lm sm ⟨r1, e1, s1, z1, h1, n1, g1, p1, sz1, day⟩ known
    obtain ⟨t0, n, f, s0, ht, get, at_, sp, _, lv⟩ := lies_put real lm
    have hs : m.spot = s0 := lv.resolve_right fun z => by rw [z] at sm; cases sm
    rw [hs] at sm
    cases real.own r1 t0 h1 ht (by rw [n1, at_])
    have step : ∀ b, stepOf r1 s0 b ⟨r1.name, n⟩ = .timed t ⟨r1.name, n⟩ := fun b => by unfold stepOf; rw [sm, day]
    cases z with
    | none =>
      refine ⟨[], ?_, .inl ⟨rfl, rfl⟩, fun a t n pre => absurd (List.prefix_nil.mp pre) (by simp)⟩
      have := PlaceOf.first (o := o) r1 n f s0 true ht get sp (by rw [sm]; rfl); rw [step] at this; rw [at_]; exact this
    | some u =>
      obtain ⟨q, pq⟩ := known u rfl
      obtain ⟨l, rfl, all⟩ := place_way pq
      refine ⟨l, ?_, .inr ⟨u, rfl, pq⟩, fun a t k pre => ?_⟩
      · have := PlaceOf.next (o := o) r1 n f s0 true u _ ht get sp (by rw [sm]; rfl) pq; rw [step] at this; rw [at_]; exact this
      · have ⟨fo, st, pl⟩ := all a t k pre
        exact ⟨at_ ▸ fo.elim (fun e' => e' ▸ .one r1 n f s0 true u ht get sp (by rw [sm]; rfl)) (.more r1 n f s0 true u k ht get sp (by rw [sm]; rfl)), st, pl⟩
  obtain ⟨lx', px, _, on_x⟩ := place lx sx dx fun u hu => known u (.inl hu)
  obtain ⟨ly', py, from_y, _⟩ := place ly sy dy fun u hu => known u (.inr hu)
  have f := (on_page page ly lx sub).before real py px
  refine law.once _ (law.through f (law.times _ _ lt fun a t n pre le before => ?_))
  have ⟨fo, st, pl⟩ := on_x a t n pre
  obtain ⟨v, hv, no⟩ := excuse n t fo st le
  rcases from_y with ⟨z0, _⟩ | ⟨u, hu, pu⟩
  · rw [z0] at hv; cases hv
  · rw [hu] at hv; cases hv; exact no ⟨_, _, pu, pl, before⟩
theorem follows_SEQ_3 (t3 : TYPE_3 K a o L) (law : o.Lawful) : SEQ_3 K a o L := by
  intro me l w p b f x i j mi mj mx qf qi qj qx h s c cl one rd li lj lx _ pi pj px hi hj hx sub
  have real : c.Real := real_any one p
  have page := (t3 me l w p cl one rd).2.2 b
  have ix := (on_page page li lx (((List.nil_sublist [j]).cons_cons x |>.cons_cons i).trans sub)).before real pi px
  have xj := (on_page page lx lj ((List.sublist_cons_self i [x, j]).trans sub)).before real px pj
  rcases law.whole hx with w | w
  · exact law.once _ (law.through ix (w _ hi))
  · exact law.once _ (law.through xj (w _ hj))
theorem follows_TREE_2 (t3 : TYPE_3 K a o L) : TREE_2 K a o L := by
  intro me l w p h s c cl one rd none_ new boxes m mk
  have shows := t3 me l w p cl one rd
  have real : c.Real := real_any one p
  obtain ⟨ps, t⟩ := in_turn (K := K) real
  have never : ∀ m, ¬ Undone c m := fun m ⟨_, r, n, e, s, d, hd, i, _⟩ => (none_ r n e s d).1 hd
  have somewhere : ∀ i, There K c i → ∃ n, Lies K o c i n := by
    rintro i ⟨n, mn, rfl⟩
    have free : ¬ Undone c n ∧ ¬ Lost_ K o c n := ⟨never n, fun h => by obtain ⟨⟨_, _, _, _, _, _, f', _⟩, _⟩ := mn; rw [h.moved.1] at f'; cases f'⟩
    have ⟨n', e⟩ := placed (sk := Sunk K o c) _ (List.mem_filter.mpr ⟨(t.2 n).mpr (.inl mn), @decide_eq_true _ (Classical.propDecidable _) free⟩ :
      n ∈ ps.filter fun m => @decide (¬ Undone c m ∧ ¬ Lost_ K o c m) (Classical.propDecidable _))
    exact ⟨n', (lies_iff t).mpr e⟩
  have up_ : ∀ i n b, Lies K o c i n → n.spot.box = some b → There K c b := by
    intro i n b ln bx
    obtain ⟨n0, pn, _, lv⟩ := tree_mem _ ((lies_iff t).mp ln)
    rcases lv with rfl | rfl
    · have ⟨inl, nl⟩ := List.mem_filter.mp pn
      rcases (t.2 n).mp inl with mn | ⟨⟨_, _, _, _, _, _, f, _⟩, _⟩
      · exact boxes n b mn bx
      · have nl := (@of_decide_eq_true _ (Classical.propDecidable _) nl).2
        exact Classical.byContradiction fun no => nl ⟨0, fun j _ => by cases j <;> exact ⟨f, b, b, bx, .inl rfl, .inl no⟩⟩
    · cases bx
  have all : ∀ i b, In K o c i b → There K c b := by
    intro i b w; induction w with
    | here i n b at_ box => exact up_ i n b at_ box
    | up _ _ _ _ _ _ _ ih => exact ih
  refine (shows.1 m.item).mpr ⟨⟨⟨somewhere _ ⟨m, mk, rfl⟩, fun b hb => ⟨?_, fun d ⟨⟨r, n, e, s, _, d', hd, _⟩, _⟩ => (none_ r n e s d').2 hd, .inl fun d ⟨⟨r, n, e, s, _, d', hd, _⟩, _⟩ => (none_ r n e s d').1 hd⟩⟩,
    fun b _ d ⟨⟨_, _, ⟨⟨r, n, e, s, _, d', hd, _⟩, _⟩, _⟩, _⟩ => (none_ r n e s ⟨d'.1, d'.2.1.1, d'.2.2⟩).1 hd⟩, fun b _ u => new u b⟩
  exact somewhere b (hb.elim (fun e => ⟨m, mk, e.symm⟩) (all _ b))
theorem follows_TYPE_1 (t3 : TYPE_3 K a o L) : TYPE_1 K a L := by
  intro me l w p i h s c cl one rd vi
  have real : c.Real := real_any one p
  obtain ⟨⟨⟨⟨m, lm⟩, _⟩, _⟩, _⟩ := ((t3 me l w p cl one rd).1 i).mp vi
  obtain ⟨n, ⟨⟨r, k, e, _, _, _, _, d⟩, _⟩, rfl⟩ := made_of real lm
  rcases d with ⟨k', l, d, it, h⟩ | ⟨b, d, it, _, h⟩
  · rcases h with h | ⟨h1, h2, h3, h4, h5⟩
    · exact ⟨r, k, e, h.1, h.2.2.1, .inl ⟨k', _, l, d, it, .inl h.2.1.2⟩⟩
    · exact ⟨r, k, e, h1, h2, .inl ⟨k', _, l, d, it, .inr ⟨h3.2, h4, it ▸ h5⟩⟩⟩
  · exact ⟨r, k, e, h.1, h.2.2.1, .inr ⟨b, _, d, it, h.2.1.2⟩⟩
theorem follows_TYPE_13 (t3 : TYPE_3 K a o L) : TYPE_13 K a o L := by
  intro me l w p b y k h s c shown sound cl one thing rd kb
  have ⟨look, where_, _⟩ := t3 me l w p cl one rd
  have kind : ∀ {k'}, KindOf c b k' → k' = k := fun ⟨_, h'⟩ => (thing _ _ _ _ _ h' kb.choose_spec).2
  refine ⟨fun i sp x vi wi bx => ?_, fun no mv ⟨d, cut⟩ vb => ?_, fun iy new made whole between there erased old around => ⟨fun op put => ?_, fun op ev x xb ok => ?_, fun it mv ⟨d, cut⟩ x vx xb => ?_⟩⟩
  · have ⟨⟨⟨⟨_, all⟩, free⟩, now_⟩, m, lm, e⟩ := (where_ i sp).mp wi
    have ix : In K o c i x := .here i m x lm (e ▸ bx)
    have up_ : ∀ z, z = x ∨ In K o c x z → In K o c i z := fun z hz => hz.elim (fun e => e ▸ ix) fun h => ix.trans h
    refine (look x).mpr ⟨⟨⟨(all x (.inr ix)).1, fun z hz => ?_⟩, fun z hz => free z (.inr (up_ z hz))⟩, fun z hz => now_ z (.inr (up_ z hz))⟩
    have ⟨a1, a2, a3⟩ := all z (.inr (up_ z hz))
    exact ⟨a1, a2, a3.box ix (hz.imp Eq.symm id)⟩
  · have ⟨_, _, see⟩ := ((look b).mp vb).1.1.2 b (.inl rfl)
    rcases see with h | ⟨k', _, kb', mv', _⟩ | ⟨_, k', kb', r⟩
    · exact h d cut
    · rw [kind kb', mv] at mv'; cases mv'
    · rw [kind kb', no] at r; simp at r
  · have sv : Saves K o c b y := .new b y made iy new whole fun z a1 a2 => .free z y (between z a1 a2)
    refine (look b).mpr ⟨Stays.free op ⟨there, fun z hz => hz.elim (fun e => ?_) fun h => ⟨(around z h).2.2.1, (around z h).2.1, .inl (around z h).1⟩⟩,
      fun z hz => hz.elim (fun e => e ▸ old) fun h => (around z h).2.2.2⟩
    subst e; exact ⟨there, erased, .inr (.inr ⟨⟨y, sv⟩, k, kb, .inr ⟨put, .inl rfl⟩⟩)⟩
  · have sv : Saves K o c b y := .new b y made iy new whole fun z a1 a2 => .free z y (between z a1 a2)
    -- What is around `x` lies in `b`, or `b` lies in it.
    have place : ∀ z, z = x ∨ In K o c x z → z = b ∨ sound z := fun z hz => by
      rcases hz with e | hz
      · exact .inr (ok z (.inl e))
      · rcases chain hz xb with h | h | h
        · exact .inl h
        · exact .inr (ok z (.inr ⟨hz, h⟩))
        · exact .inr (around z h)
    refine (look x).mpr ⟨Stays.free op ⟨(ok x (.inl rfl)).2.2.1, fun z hz => ?_⟩, fun z hz => (place z hz).elim (fun e => e ▸ old) fun h => h.2.2.2⟩
    rcases place z hz with zb | h
    · subst zb; exact ⟨there, erased, .inr (.inr ⟨⟨y, sv⟩, k, kb, .inl ev⟩)⟩
    · exact ⟨h.2.2.1, h.2.1, .inl h.1⟩
  · have ⟨_, _, see⟩ := ((look x).mp vx).1.1.2 b (.inr xb)
    rcases see with h | ⟨k', _, kb', mv', _⟩ | ⟨_, k', kb', r⟩
    · exact absurd cut (h d)
    · rw [kind kb', mv] at mv'; cases mv'
    · rw [kind kb', it] at r; simp only [reduceCtorEq, false_or, ne_eq, not_false_eq_true, true_and] at r
      rcases r with e | ⟨y', yx, _, m, lm, un⟩
      · subst e; exact absurd xb never_inside
      · exact ⟨y', m, yx, lm, un⟩
/-- All seven at once. -/
theorem follow_from_TYPE_3 (t3 : TYPE_3 K a o L) (law : o.Lawful) : TREE_1 a L ∧ TREE_2 K a o L ∧ TYPE_1 K a L ∧ TYPE_13 K a o L ∧ SEQ_2 K a o L ∧ SEQ_3 K a o L ∧ SEQ_8 K a o L :=
  ⟨follows_TREE_1 t3, follows_TREE_2 t3, follows_TYPE_1 t3, follows_TYPE_13 t3, follows_SEQ_2 t3 law, follows_SEQ_3 t3 law, follows_SEQ_8 t3 law⟩
end Ecrdt.One
