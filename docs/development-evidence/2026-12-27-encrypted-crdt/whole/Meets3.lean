import Meets2
/-! The rest of the lines that `asMeant` keeps: containers, runs of letters, marks, work from elsewhere, words and who is given them, and a device over time. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing}

theorem real_scene (me : Owner) {l : List Event} (cl : Calm l) (one : OneName (held a me l)) (p : Part) :
    (scene a (asMeant K a o) ((asMeant K a o).run me l) (held a me l) p).Real := by rw [scene_is me cl p]; exact real_of one p
theorem lines_SEQ_3 (law : o.Lawful) : SEQ_3 K a o (asMeant K a o) := by
  intro me l w p b f x i j mi mj mx qf qi qj qx h s c cl one rd li lj lx _ pi pj px hi hj hx sub
  have real : c.Real := real_scene me cl one p
  have page := (lines_TYPE_3 (K := K) (a := a) law me l w p cl one rd).2.2 b
  have ix := (on_page page li lx (((List.nil_sublist [j]).cons_cons x |>.cons_cons i).trans sub)).before real pi px
  have xj := (on_page page lx lj ((List.sublist_cons_self i [x, j]).trans sub)).before real px pj
  rcases law.whole hx with w | w
  · exact law.once _ (law.through ix (w _ hi))
  · exact law.once _ (law.through xj (w _ hj))

/-! ## Boxes -/
/-- Two boxes around one thing: one is in the other. -/
theorem chain {c : Scene} {x y z : Id} (a : In K o c x y) : In K o c x z → y = z ∨ In K o c y z ∨ In K o c z y := by
  induction a with
  | here i m b at_ box =>
    intro h; cases h with
    | here _ m' _ at_' box' => cases one_place at_ at_'; rw [box] at box'; exact .inl (Option.some.inj box')
    | up _ m' x' _ at_' box' more => cases one_place at_ at_'; rw [box] at box'; cases box'; exact .inr (.inl more)
  | up i m x' b at_ box more ih =>
    intro h; cases h with
    | here _ m' _ at_' box' => cases one_place at_ at_'; rw [box] at box'; cases box'; exact .inr (.inr more)
    | up _ m' x'' _ at_' box' more' => cases one_place at_ at_'; rw [box] at box'; cases box'; exact ih more'
/-- Whatever lets something in a box be seen lets the box be seen as well. -/
theorem LetsSee.box {c : Scene} {b x i : Id} (h : LetsSee K o c b i) (ix : In K o c i x) (xb : x = b ∨ In K o c x b) : LetsSee K o c b x := by
  rcases h with h | h | ⟨sv, k, kb, h⟩
  · exact .inl h
  · exact .inr (.inl h)
  · refine .inr (.inr ⟨sv, k, kb, h.imp id fun g => ⟨g.1, .inr ?_⟩⟩)
    rcases g.2 with rfl | ⟨z, zi, came⟩
    · exact absurd (xb.elim (fun e => e ▸ ix) fun h => ix.trans h) never_inside
    · exact ⟨z, .inr (zi.elim (fun e => e ▸ ix) fun h => h.trans ix), came⟩
/-- Where everybody could have read what was deleted, nothing changes if only those are heard who could. -/
theorem Scene.Open.same {c : Scene} (op : c.Open) (d : Id) : c.readers d = c := by
  unfold Scene.readers Scene.world; congr 1; funext r; exact propext ⟨And.left, fun h => ⟨h, op r d h⟩⟩
theorem Stays.free {c : Scene} (op : c.Open) {i : Id} (s : Stays K o c i) : Free K o c i := by
  refine ⟨s, fun b hb d ⟨⟨z, hz, cut, no⟩, _⟩ => ?_⟩
  rw [op.same] at hz cut no
  have zi : z = i ∨ In K o c i z := by
    rcases hb with rfl | hb
    · exact hz
    · exact .inr (hz.elim (fun e => e ▸ hb) hb.trans)
  have see := (s.2 z zi).2.2
  rcases hb with rfl | hb
  · exact no see
  · exact no (see.box hb (hz.imp Eq.symm id))
theorem made_by {c : Scene} {y b' : Id} (h : ∃ m b1, Puts K c m ∧ m.item = y ∧ m.first = true ∧ m.spot.box = some b1 ∧ (b1 = b' ∨ In1 K c b1 b')) : ∃ w j, MadeBy c.there y w j := by
  obtain ⟨m, _, p, rfl, f, _⟩ := h
  rcases p with ⟨⟨r, n, e, _, _, _, _, ⟨k, l, d, it, h⟩ | ⟨b, d, it, ft, h⟩⟩, _⟩ | ⟨⟨_, _, _, _, _, _, f', _⟩, _⟩
  · exact ⟨r.who, k, r, n, e, h.elim (·.1) (·.1), h.elim (·.2.2.1) (·.2.1), .inl ⟨_, l, d, it, rfl⟩⟩
  · exact ⟨b.maker, b.kind, r, n, e, h.1, h.2.2.1, .inr ⟨b, _, d, it, rfl, rfl, ft⟩⟩
  · rw [f] at f'; cases f'
theorem lines_TYPE_13 (law : o.Lawful) : TYPE_13 K a o (asMeant K a o) := by
  intro me l w p b y k h s c shown sound cl one thing rd kb
  have ⟨look, where_, _⟩ := lines_TYPE_3 (K := K) (a := a) law me l w p cl one rd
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

/-! ## Many things at once -/
theorem Lost_.moved {c : Scene} {m : Putting} (h : Lost_ K o c m) : m.first = false ∧ ∃ b, m.spot.box = some b := by
  obtain ⟨k, h⟩ := h; have := h k (Nat.le_refl _)
  cases k <;> exact ⟨this.1, this.2.choose, this.2.choose_spec.choose_spec.1⟩
/-- After the last putting of a thing that goes to the top, the thing is where that put it. -/
theorem tree_last {sk : Tree → Putting → Prop} (l1 l2 : List Putting) (m : Putting) (top : m.spot.box = none) (later : ∀ n ∈ l2, n.item ≠ m.item) : treeOf sk (l1 ++ m :: l2) m.item = some m := by
  unfold treeOf; rw [List.foldl_append, List.foldl_cons]
  have one : ∀ t, putIn sk t m m.item = some m := fun t => by
    unfold putIn; rw [ite_eq_right (by rintro ⟨b, _, e, _⟩; rw [top] at e; cases e)]; simp
  have rest : ∀ (l : List Putting) (t : Tree), (∀ n ∈ l, n.item ≠ m.item) → l.foldl (putIn sk) t m.item = t m.item := by
    intro l; induction l with
    | nil => exact fun _ _ => rfl
    | cons n l ih =>
      intro t no
      rw [List.foldl_cons, ih _ fun x hx => no x (.tail _ hx)]
      exact (putIn_cases t n m.item).resolve_right fun h => no n (.head _) h.1.symm
  rw [rest l2 _ later]; exact one _
/-- Whatever is on view counts, as this library says. -/
theorem acc_iff (me : Owner) {l : List Event} (cl : Calm l) {p : Part} {r : Record} (e : r.part = p) :
    Acc (asMeant K a o) ((asMeant K a o).run me l) r ↔ answer (stage a (held a me l) p) r = .accepted := by unfold Acc; rw [verdict_is me cl r, e]
theorem lines_EDIT_16 (law : o.Lawful) : EDIT_16 K a o (asMeant K a o) := by
  intro me l w p r n i sp e h s c cl one rd m did op put top there live old last uncut kept
  have shows := lines_TYPE_3 (K := K) (a := a) law me l w p cl one rd
  have real : c.Real := real_scene me cl one p
  have good : Good (stage a h p) r := (answer_yes (fun ⟨w, b⟩ => by have := did.2.2.1; simp [Record.effects, b] at this) ((acc_iff me cl did.1.2).mp did.2.1.2)).1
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
  refine ⟨(shows.2.1 i sp).mpr ⟨⟨Stays.free op ⟨⟨m, lies⟩, fun b hb => ?_⟩, fun b hb => hb.elim (fun e => e ▸ old) fun h => absurd h (alone b)⟩, m, lies, rfl⟩, fun x => (good.made.alone x).1, fun nl x hx => ?_⟩
  · rcases hb with rfl | hb
    · exact ⟨⟨m, lies⟩, kept, .inl uncut⟩
    · exact absurd hb (alone b)
  · obtain ⟨y, fy, e, ac⟩ := ((lines_APP_6 (K := K) (a := a) (o := o) me l p cl).2 r ⟨did.1, good.made.acts, good⟩).1 did.2.1.2 nl x hx
    exact ⟨y, fy.1, e, ac⟩
theorem lines_TYPE_1 (law : o.Lawful) : TYPE_1 K a (asMeant K a o) := by
  intro me l w p i h s c cl one rd vi
  have real : c.Real := real_scene me cl one p
  obtain ⟨⟨⟨⟨m, lm⟩, _⟩, _⟩, _⟩ := ((lines_TYPE_3 (K := K) (a := a) law me l w p cl one rd).1 i).mp vi
  obtain ⟨n, ⟨⟨r, k, e, _, _, _, _, d⟩, _⟩, rfl⟩ := made_of real lm
  rcases d with ⟨k', l, d, it, h⟩ | ⟨b, d, it, _, h⟩
  · rcases h with h | ⟨h1, h2, h3, h4, h5⟩
    · exact ⟨r, k, e, h.1, h.2.2.1, .inl ⟨k', _, l, d, it, .inl h.2.1.2⟩⟩
    · exact ⟨r, k, e, h1, h2, .inl ⟨k', _, l, d, it, .inr ⟨h3.2, h4, it ▸ h5⟩⟩⟩
  · exact ⟨r, k, e, h.1, h.2.2.1, .inr ⟨b, _, d, it, h.2.1.2⟩⟩
theorem lines_TREE_2 (law : o.Lawful) : TREE_2 K a o (asMeant K a o) := by
  intro me l w p h s c cl one rd none_ new boxes m mk
  have shows := lines_TYPE_3 (K := K) (a := a) law me l w p cl one rd
  have real : c.Real := real_scene me cl one p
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

/-! ## Marks -/
section
variable {c : Scene} (real : c.Real)
include real
omit real in
theorem beside_one {x : Id} {u v u' v' : Option Id} (a : Beside K c x u v) (b : Beside K c x u' v') : u = u' ∧ v = v' := by
  obtain ⟨m, to, next, d, mm, im, fm, sm, rfl, rfl⟩ := a; obtain ⟨m', to', next', d', mm', im', fm', sm', rfl, rfl⟩ := b
  have : m = m' := by
    rcases fm m' mm' im' with e | e
    · exact e.symm
    · rcases fm' m mm im with e' | e'
      · exact e'
      · exact absurd (Earlier.through e e') (Earlier.once _)
  subst this; rw [sm] at sm'; cases sm'; exact ⟨rfl, rfl⟩
theorem putby_one {p y z : Id} (a : PutBy c p y) (b : PutBy c p z) : y = z := by
  obtain ⟨r, e, hr, nr, g, d⟩ := a; obtain ⟨r', e', hr', nr', g', d'⟩ := b
  cases real.own r r' hr hr' (nr.trans nr'.symm); rw [g] at g'; cases g'
  rcases d with ⟨_, _, _, d, rfl⟩ | ⟨_, _, d, rfl⟩ | ⟨_, d⟩ <;> rcases d' with ⟨_, _, _, d', rfl⟩ | ⟨_, _, d', rfl⟩ | ⟨_, d'⟩ <;> rw [d] at d' <;> cases d' <;> rfl
/-- **A mark covers a letter or it does not**, for everybody the same. -/
theorem covered_one {k : Kind} {t saw : List Id} {x : Id} {u v : Bool} (a : Covered K c k t saw x u) (b : Covered K c k t saw x v) : u = v := by
  induction a generalizing v with
  | on x is => cases b <;> first | rfl | exact absurd is ‹_›
  | left x no seen => cases b <;> first | rfl | exact absurd ‹_› no | exact absurd seen ‹_›
  | loose x no new free => cases b <;> first | rfl | exact absurd ‹_› no | exact absurd ‹Beside K c x _ _› (free _ _)
  | alone x no new at_ =>
    cases b with
    | on _ is => exact absurd is no
    | left | loose | alone => rfl
    | upper _ p y u _ _ at' => cases (beside_one at_ at').1
    | lower _ p y u _ _ at' => cases (beside_one at_ at').2
    | between _ p q y z u v _ _ at' => cases (beside_one at_ at').1
  | upper x p y u no new at_ by_ _ ih =>
    cases b with
    | on _ is => exact absurd is no
    | left _ _ seen => exact absurd seen new
    | loose _ _ _ free => exact absurd at_ (free _ _)
    | alone _ _ _ at' => cases (beside_one at_ at').1
    | upper _ p' y' u' _ _ at' by' more' => cases (beside_one at_ at').1; cases putby_one real by_ by'; rw [ih more']
    | lower _ p' y' u' _ _ at' => cases (beside_one at_ at').1
    | between _ p' q y z u v _ _ at' => cases (beside_one at_ at').2
  | lower x p y u no new at_ by_ _ ih =>
    cases b with
    | on _ is => exact absurd is no
    | left _ _ seen => exact absurd seen new
    | loose _ _ _ free => exact absurd at_ (free _ _)
    | alone _ _ _ at' => cases (beside_one at_ at').2
    | upper _ p' y' u' _ _ at' => cases (beside_one at_ at').1
    | lower _ p' y' u' _ _ at' by' more' => cases (beside_one at_ at').2; cases putby_one real by_ by'; rw [ih more']
    | between _ p' q y z u v _ _ at' => cases (beside_one at_ at').1
  | between x p q y z u v no new at_ by_ by2 _ _ ih ih2 =>
    cases b with
    | on _ is => exact absurd is no
    | left _ _ seen => exact absurd seen new
    | loose _ _ _ free => exact absurd at_ (free _ _)
    | alone _ _ _ at' => cases (beside_one at_ at').1
    | upper _ p' y' u' _ _ at' => cases (beside_one at_ at').2
    | lower _ p' y' u' _ _ at' => cases (beside_one at_ at').1
    | between _ p' q' y' z' u' v' _ _ at' by1' by2' more more2 =>
      obtain ⟨e1, e2⟩ := beside_one at_ at'; cases e1; cases e2
      cases putby_one real by_ by1'; cases putby_one real by2 by2'; rw [ih more, ih2 more2]
end
theorem lines_MARK_2 : MARK_2 K a o (asMeant K a o) := by
  intro me l w p m x h s c cl rd
  have e : c = sceneOf a h p := scene_is me cl p
  have on_ : (asMeant K a o).marked s w p m x = true ↔ a.now h w p .read ∧ OnView K o c x ∧ MarkedBy K o c m x := by
    rw [e]; show (asMeant K a o).marked ((asMeant K a o).run me l) w p m x = true ↔ _; rw [ran]
    show isSo (a.now (held a me (remembers l)) w p .read ∧ _) = true ↔ _; rw [held_calm me cl]; exact so_iff
  refine ⟨on_.trans (and_iff_right rd), fun mp t u v mk ly sl seen => ?_⟩
  obtain ⟨_, _, _, ⟨k, t', l', r', mp', _, ly', sl', cov⟩, _⟩ := on_.mp mk
  cases one_place ly ly'
  rw [sl] at sl'; cases sl'
  generalize hu : true = u at cov
  cases cov with
  | on _ is => exact is
  | left => cases hu
  | loose _ _ _ => cases hu
  | alone => cases hu
  | upper _ _ _ _ _ new => exact absurd seen new
  | lower _ _ _ _ _ new => exact absurd seen new
  | between _ _ _ _ _ _ _ _ new => exact absurd seen new

/-! ## From elsewhere, and words -/

theorem credits_is (me : Owner) {l : List Event} (cl : Calm l) (p : Part) (i : Id) : (asMeant K a o).credits ((asMeant K a o).run me l) p i = pick (Credit K (sceneOf a (held a me l) p) i) := by
  rw [ran]; show pick (Credit K (sceneOf a (held a me (remembers l)) p) i) = _; rw [held_calm me cl]
theorem credit_one {c : Scene} (real : c.Real) {i : Id} (x y) (hx : Credit K c i x) (hy : Credit K c i y) : x = y := by
  obtain ⟨m, r, n, e, mk, it, at_, hr, get, d⟩ := hx; obtain ⟨m', r', n', e', mk', it', at_', hr', get', d'⟩ := hy
  cases makes_one mk mk' (it.trans it'.symm)
  obtain ⟨e1, e2⟩ := Id.mk.injEq _ _ _ _ ▸ at_.symm.trans at_'
  cases real.own r r' hr hr' e1; subst e2; rw [get] at get'; cases get'
  rcases d with ⟨_, _, _, d, rfl⟩ | ⟨_, _, d, _, _, rfl⟩ <;> rcases d' with ⟨_, _, _, d', rfl⟩ | ⟨_, _, d', _, _, rfl⟩ <;> rw [d] at d' <;> cases d' <;> rfl
theorem lines_EDIT_10 (law : o.Lawful) : EDIT_10 K a (asMeant K a o) := by
  intro me l w p i h s c cl one rd vi
  have ec : c = sceneOf a h p := scene_is me cl p
  have real : c.Real := real_scene me cl one p
  obtain ⟨⟨⟨⟨m, lm⟩, _⟩, _⟩, _⟩ := ((lines_TYPE_3 (K := K) (a := a) law me l w p cl one rd).1 i).mp vi
  obtain ⟨n, mk, it⟩ := made_of real lm
  obtain ⟨r, k, e, at_, _, _, _, d⟩ := id mk.1
  have ⟨hr, get⟩ : c.there r ∧ r.effects[k]? = some e := by rcases d with ⟨_, _, _, _, h | h⟩ | ⟨_, _, _, _, h⟩ <;> first | exact ⟨h.1, h.2.2.1⟩ | exact ⟨h.1, h.2.1⟩
  refine ⟨n, r, k, e, mk, it, at_, hr, get, ?_⟩
  have cr : ∀ x, Credit K c i x → (asMeant K a o).credits s p i = some x := fun x hx => by
    rw [show (asMeant K a o).credits s p i = _ from credits_is me cl p i, ← ec]; exact (pick_one (credit_one real)).mpr hx
  rcases d with ⟨k', ls, d, _⟩ | ⟨b, d, bi, _, did⟩
  · exact .inl ⟨k', _, ls, d, cr _ ⟨n, r, k, e, mk, it, at_, hr, get, .inl ⟨k', _, ls, d, rfl⟩⟩⟩
  · exact .inr ⟨b, _, d, cr _ ⟨n, r, k, e, mk, it, at_, hr, get, .inr ⟨b, _, d, bi.symm.trans it, did, rfl⟩⟩⟩
theorem lines_SECRET_13 : SECRET_13 K a (asMeant K a o) := by
  intro me l w h s cl
  refine ⟨fun j n x k i => ?_, fun k i => ((gives_is me cl w _).mp i).2⟩
  obtain ⟨_, p, m, mk, at_, e⟩ := (gives_is me cl w _).mp i
  exact ⟨p, m, by rw [show scene a (asMeant K a o) s h p = sceneOf a h p from scene_is me cl p]; exact mk, at_, (shows_is me cl w p m.item n).trans e⟩
/-- What `asMeant` signs when somebody moves something to another part is not in this: it signs nothing at all. -/
theorem lines_MOVE_4 (law : o.Lawful) : MOVE_4 a (asMeant K a o) := by
  refine ⟨?_, fun me l w p b cl one rd => ?_, fun me l win f i t b u v d g _ _ _ e => nomatch e⟩
  · intro me l p i w run v h c cl e
    have ec : c = sceneOf a h p := scene_is me cl p
    rw [show (asMeant K a o).credits _ p i = _ from credits_is me cl p i, ← ec] at e
    obtain ⟨m, r, n, f, mk, it, at_, hr, get, d⟩ := pick_some e
    obtain ⟨_, _, _, d, ex⟩ | ⟨b, sp, d, bi, did, ex⟩ := d
    · cases ex
    · cases ex
      have good : Good (stage a h p) r := (answer_yes (fun ⟨w, b⟩ => by have := did.2.2.1; simp [Record.effects, b] at this) ((acc_iff me cl did.1.2).mp did.2.1.2)).1
      exact ⟨r, n, f, b, sp, did, d, bi, rfl, rfl, .inr (good.made.fits f (List.mem_of_getElem? get) b sp d)⟩
  · exact ((lines_TYPE_3 (K := K) (a := a) law me l w p cl one rd).2.2 b).1
theorem lines_CHEAT_7 : CHEAT_7 K a o (asMeant K a o) := by
  intro me l w p i n h s c cl ok
  have e : c = sceneOf a h p := scene_is me cl p
  rw [show (asMeant K a o).shows s w p i n = wordsAt K o (a.now h w p .read) c h w i n by rw [e]; exact shows_is me cl w p i n]
  unfold wordsAt
  refine ⟨fun x q => ?_, fun y ex => ?_⟩
  · split at q
    · split at q
      · cases q; exact ⟨‹_›, pick_some ‹_›⟩
      · cases q
    · cases q
  · rw [ite_eq_left y]; obtain ⟨x, e, _⟩ := pick_there ex; rw [e]; exact ⟨x, rfl⟩
theorem lines_TEXT_1 (law : a.Lawful) : TEXT_1 a (asMeant K a o) := by
  intro me you l m w v p i n x y cl cm s one open_ sx sy
  have cx := ((lines_CHEAT_7 (K := K) (a := a) (o := o) me l w p i n cl).1 x sx).2
  have cy := ((lines_CHEAT_7 (K := K) (a := a) (o := o) you m v p i n cm).1 y sy).2
  rw [scene_is me cl p] at cx; rw [scene_is you cm p, ← scene_eq law (s.agree p), ← content_eq s.like] at cy
  obtain ⟨g, mg, ig, lk, salt, ⟨r, e, hr, nr, er, d⟩, ex, mx⟩ := cx; obtain ⟨g', mg', ig', lk', salt', ⟨r', e', hr', nr', er', d'⟩, ey, my⟩ := cy
  cases makes_one mg mg' (ig.trans ig'.symm)
  cases one r r' hr.1 hr'.1 (nr.trans nr'.symm); rw [er] at er'; cases er'
  have : lk = lk' := by
    rcases d with ⟨_, _, _, d, t⟩ | ⟨_, _, d, t⟩ <;> rcases d' with ⟨_, _, _, d', t'⟩ | ⟨_, _, d', t'⟩ <;> rw [d] at d' <;> cases d' <;> rw [t] at t' <;> exact Option.some.inj t'
  subst this
  exact open_ g.at_ n x y salt salt' mx my (ex.symm.trans ey)
theorem page_on (law : a.Lawful) (me : Owner) (h : List Fact) (w : Who) (p : Part) (b : Option Id) :
    (asMeant K a o).page ((asMeant K a o).on me h) w p b = pageAt K o (a.now h w p .read) (sceneOf a h p) b := by
  unfold Library.on; rw [page_is me (calm_bundle me h), scene_eq law ((evidence_bundle me h).agree p), reads_eq law ((evidence_bundle me h).agree p)]
theorem lines_JOIN_2 (law : a.Lawful) : JOIN_2 a (asMeant K a o) := by
  intro me you l w p h g cl
  have mem : ∀ f, f ∈ g ↔ f ∈ h ∧ Given K a o h w f := gives_is me cl w
  refine ⟨fun rd => ?_, fun r i ne => ?_⟩
  · have giv : ∀ r : Record, r.doc = home → Near p r.part → r.doc = home ∧ ((∃ x, a.now h w r.part x) ∨ r.part = everywhere ∧ ∃ q x, a.now h w q x) := fun r d n =>
      ⟨d, n.elim (fun e => .inl ⟨.read, by rw [e]; exact rd⟩) fun e => .inr ⟨e, p, .read, rd⟩⟩
    have ag : Agree p g h := fun f i => by
      rw [mem]; refine and_iff_left ?_
      cases f with
      | record r => exact giv r i.1 i.2
      | newer r _ _ => exact giv r i.1 i.2
      | _ => exact i.elim
    refine ⟨fun r e => ?_, fun b => ?_⟩
    · rw [verdict_on law, verdict_is me cl, e, stage_eq law ag]
    · rw [page_on law, page_is me cl, scene_eq law ag, reads_eq law ag]
  · exact .inl (((mem _).mp i).2.2.resolve_right fun x => ne x.1)
theorem lines_JOIN_12 (law : a.Lawful) : JOIN_12 a (asMeant K a o) := fun me you l w p i n => by
  intro h g c one rd x
  have mem : ∀ f, f ∈ g ↔ f ∈ h ∧ Given K a o h w f := gives_is me c w
  have ag : Agree p g h := fun f u => (mem f).trans (and_iff_left (by
    cases f with
    | record r => exact ⟨u.1, u.2.elim (fun e => .inl ⟨.read, by rw [e]; exact rd⟩) fun e => .inr ⟨e, p, .read, rd⟩⟩
    | newer r _ _ => exact ⟨u.1, u.2.elim (fun e => .inl ⟨.read, by rw [e]; exact rd⟩) fun e => .inr ⟨e, p, .read, rd⟩⟩
    | _ => exact u.elim))
  have ls : (asMeant K a o).shows ((asMeant K a o).on you g) w p i n = wordsAt K o (a.now h w p .read) (sceneOf a h p) g w i n := by
    unfold Library.on; rw [shows_is you (calm_bundle you g), words_eq law (evidence_bundle you g).like, scene_eq law ag, reads_eq law ag]
  rw [ls, shows_is me c]
  -- Whatever words of this are in what was given are those that show.
  have back : ∀ {y}, ContentOf K (sceneOf a h p) g i n y → wordsAt K o (a.now h w p .read) (sceneOf a h p) h w i n = .says y := fun {y} ⟨m, mk, it, lk, salt, lock, e, cm⟩ => by
    obtain ⟨_, q, m', mk', at_, ws⟩ := (mem _).mp cm
    obtain ⟨⟨r, k, f, a1, _, _, _, d⟩, _⟩ := id mk; obtain ⟨⟨r', k', f', a1', _, _, _, d'⟩, _⟩ := id mk'
    have hr : At h p r := by rcases d with ⟨_, _, _, _, d | d⟩ | ⟨_, _, _, _, d⟩ <;> exact d.1
    have hr' : At h q r' := by rcases d' with ⟨_, _, _, _, d | d⟩ | ⟨_, _, _, _, d⟩ <;> exact d.1
    have : r' = r := one r' r hr'.1 hr.1 (congrArg Id.act (a1'.symm.trans (at_.trans a1)))
    subst this
    have : q = p := hr'.2.symm.trans hr.2
    subst this
    have : m' = m := puts_one (real_of one _) (.inl mk') (.inl mk) at_
    subst this; rw [it] at ws; exact ws
  constructor
  · intro e; unfold wordsAt at e; split at e
    · split at e
      · cases e; exact back (pick_some ‹_›)
      · cases e
    · cases e
  · intro e
    have yes : ContentOf K (sceneOf a h p) g i n x := by
      have e' := e
      unfold wordsAt at e'; split at e'
      · split at e'
        · cases e'
          obtain ⟨m, mk, it, lk, salt, lock, q, cm⟩ := pick_some ‹_›
          exact ⟨m, mk, it, lk, salt, lock, q, (mem _).mpr ⟨cm, p, m, mk, rfl, by rw [it]; exact e⟩⟩
        · cases e'
      · cases e'
    obtain ⟨y, py, cy⟩ := pick_there ⟨x, yes⟩
    have : y = x := by have := (back cy).symm.trans e; injection this
    subst this
    unfold wordsAt at e ⊢; split at e
    · rw [ite_eq_left ‹_›, py]
    · cases e
theorem lines_SECRET_35 : SECRET_35 a (asMeant K a o) := by
  intro me l w p h s c
  refine ⟨fun no i => ?_, fun f i e ne => ?_⟩
  · have no : ¬ a.now (held a me (remembers l)) w p .read := by rw [held_calm me c]; exact no
    rw [show s = (me, l) from ran me l]
    exact ⟨ite_eq_left no, ite_eq_right no, fun _ => ite_eq_right no, fun _ => ite_eq_right no, fun m => Bool.eq_false_iff.mpr fun y => no (so_iff.mp y).1, fun n => ite_eq_right fun y => no y.1⟩
  · have ⟨_, g⟩ := (gives_is me c w f).mp i
    cases f <;> cases e <;> first | exact .inl (g.2.resolve_right fun x => ne x.1) | exact .inl g | exact g.elim

/-! ## Somebody else's words -/
section
variable {h : List Fact} {i : Id} {n : Nat} {g : Content → Content}
theorem swap_other {f : Fact} (no : ∀ c k, f ≠ .content i n c k) : f ∈ h.map (swap i n g) ↔ f ∈ h := by
  rw [List.mem_map]
  constructor
  · rintro ⟨x, m, rfl⟩
    cases x with
    | content j k c s =>
      simp only [swap] at no ⊢; split
      · rename_i e; rw [ite_eq_left e] at no; exact absurd (by rw [e.1, e.2]) (no (g c) ((c : Int) + s - g c))
      · exact m
    | _ => exact m
  · intro m; refine ⟨f, m, ?_⟩
    cases f with
    | content j k c s => simp only [swap]; exact ite_eq_right fun e => no c s (by rw [e.1, e.2])
    | _ => rfl
theorem swap_one {c : Content} {k : Int} : .content i n c k ∈ h.map (swap i n g) → ∃ (d : Content) (s : Int), .content i n d s ∈ h ∧ (d : Int) + s = c + k := by
  intro m0; obtain ⟨x, m, e⟩ := List.mem_map.mp m0
  cases x with
  | content j q d s =>
    simp only [swap] at e; split at e
    · rename_i eq; cases eq.1; cases eq.2; cases e; exact ⟨d, s, m, by omega⟩
    · cases e; exact ⟨c, k, m, rfl⟩
  | _ => cases e
theorem swap_back {d : Content} {s : Int} (m : .content i n d s ∈ h) : ∃ (c : Content) (k : Int), .content i n c k ∈ h.map (swap i n g) ∧ (d : Int) + s = c + k :=
  ⟨g d, (d : Int) + s - g d, List.mem_map.mpr ⟨_, m, by simp [swap]⟩, by omega⟩
end
theorem lines_SECRET_7 (law : a.Lawful) : SECRET_7 (asMeant K a o) := by
  intro me h w i n g denied s t
  have ag : ∀ p, Agree p (h.map (swap i n g)) h := fun p f u => swap_other fun c k e => by rw [e] at u; exact u
  have st := fun p => stage_eq law (ag p); have sc := fun p => scene_eq law (ag p); have rd := fun p w x => reads_eq law (ag p) w x
  -- The device has all of this and nothing else, so one may look at the list itself.
  have words : ∀ (h : List Fact) p j m, (asMeant K a o).shows ((asMeant K a o).on me h) w p j m = wordsAt K o (a.now h w p .read) (sceneOf a h p) h w j m := fun h p j m => by
    unfold Library.on; rw [shows_is me (calm_bundle me h), words_eq law (evidence_bundle me h).like]
  have giv : ∀ (h : List Fact) f, f ∈ (asMeant K a o).gives ((asMeant K a o).on me h) w ↔ f ∈ h ∧ Given K a o h w f := fun h f => by
    unfold Library.on; rw [gives_is me (calm_bundle me h), given_eq law (evidence_bundle me h).like]
  -- The words of `j` lie behind that lock if what made or brought it here is `i`.
  have cont : ∀ (c : Scene) j m, ¬ (m = n ∧ ∃ g, Makes K c g ∧ g.item = j ∧ g.at_ = i) → ContentOf K c (h.map (swap i n g)) j m = ContentOf K c h j m := fun c j m ne => by
    funext x; refine propext (exists_congr fun q => and_congr_right fun mk => and_congr_right fun it => exists_congr fun lk => exists_congr fun salt => ?_)
    rw [swap_other (f := .content q.at_ m x salt) fun c' k' e => ne (by cases e; exact ⟨rfl, q, mk, it, rfl⟩)]
  have some_ : ∀ (c : Scene) j g', Makes K c g' → g'.item = j → g'.at_ = i → (∃ x, ContentOf K c (h.map (swap i n g)) j n x) → ∃ x, ContentOf K c h j n x := fun c j g' mk it at_ ⟨x, q, mq, iq, lk, salt, lock, z, m⟩ => by
    cases makes_one mk mq (it.trans iq.symm); rw [at_] at m
    obtain ⟨d, s, m', eq⟩ := swap_one m
    exact ⟨d, g', mk, it, lk, s, lock, by rw [z, eq], at_ ▸ m'⟩
  have none_ : ∀ p j g', Makes K (sceneOf a h p) g' → g'.item = j → g'.at_ = i →
      a.now h w p .read ∧ (Speaks K o (sceneOf a h p) j ∨ MayLook K o (sceneOf a h p) w j) ∧ ¬ Blanked K o (sceneOf a h p) j n → ¬ ∃ c, ContentOf K (sceneOf a h p) h j n c := fun p j g' mk it at_ ok ex => by
    obtain ⟨c, e, m⟩ := pick_there ex
    obtain ⟨q, mq, iq, lk, salt, lock, z, m⟩ := m
    cases makes_one mk mq (it.trans iq.symm)
    refine denied c salt ((giv h _).mpr ⟨at_ ▸ m, p, g', mk, at_, ?_⟩)
    unfold wordsAt; rw [it, ite_eq_left ok, e]
  have w1 : ∀ p j m, wordsAt K o (a.now (h.map (swap i n g)) w p .read) (sceneOf a (h.map (swap i n g)) p) (h.map (swap i n g)) w j m =
      wordsAt K o (a.now h w p .read) (sceneOf a h p) h w j m := fun p j m => by
    rw [sc p, rd p]; unfold wordsAt
    by_cases ne : m = n ∧ ∃ g, Makes K (sceneOf a h p) g ∧ g.item = j ∧ g.at_ = i
    · obtain ⟨rfl, g', mk, it, at_⟩ := ne
      split
      · have n1 := none_ p j g' mk it at_ ‹_›
        rw [Option.eq_none_iff_forall_ne_some.mpr fun x e => n1 (some_ _ j g' mk it at_ ⟨x, pick_some e⟩), Option.eq_none_iff_forall_ne_some.mpr fun x e => n1 ⟨x, pick_some e⟩]
      · rfl
    · rw [cont _ j m ne]
  refine ⟨fun p j m => (words _ p j m).trans ((w1 p j m).trans (words h p j m).symm), fun f => ?_, ?_, ?_⟩
  · rw [giv, giv]
    have ge : Given K a o (h.map (swap i n g)) w f = Given K a o h w f := by
      cases f with
      | content j m c k => exact propext (exists_congr fun p => exists_congr fun q => by rw [w1, sc p])
      | _ => simp only [Given, fun p x => rd p w x]
    rw [ge]
    by_cases ne : ∃ c k, f = .content i n c k
    · obtain ⟨c, k, rfl⟩ := ne
      refine ⟨fun ⟨m, p, g', mk, at_, q⟩ => ?_, fun x => absurd ((giv h _).mpr x) (denied c k)⟩
      unfold wordsAt at q; split at q
      · split at q
        · exact absurd ⟨_, pick_some ‹_›⟩ (none_ p _ g' mk rfl at_ ‹_›)
        · cases q
      · cases q
    · rw [swap_other fun c k e => ne ⟨c, k, e⟩]
  · funext r; exact (verdict_on law me _ r).trans ((congrArg (answer · r) (st r.part)).trans (verdict_on law me h r).symm)
  · funext p b; exact (page_on law me _ w p b).trans ((by rw [sc p, rd p] : pageAt K o _ _ b = _).trans (page_on law me h w p b).symm)

/-! ## A device over time -/

/-- Leaving out events that bring nothing. -/
theorem held_filter (me : Owner) {l : List Event} (cl : Quiet l) (q : Event → Bool) (m : ∀ x, q (.comes x) = true) (k : ∀ x, q (.key x) = true) :
    held a me (remembers (l.filter q)) = held a me l := by
  rw [held_quiet me fun e m => cl e (List.mem_filter.mp m).1]; unfold held
  have e1 : mail (l.filter q) = mail l := by
    unfold mail; rw [List.filterMap_filter]; congr 1; funext x; cases x <;> simp [m]
  have e2 : typedKeys (l.filter q) = typedKeys l := by
    unfold typedKeys; rw [List.filterMap_filter]; congr 1; funext x; cases x <;> simp [k]
  rw [e1, e2]
theorem Alike.but {L : Library} {s t : L.State} (e : Alike L s t) (gone : Name → Prop) : AlikeBut L gone s t where
  verdict r _ := ⟨by rw [e.verdict], by rw [e.final]⟩
  fate i _ := ⟨by rw [e.fate], by rw [e.held], fun w => by rw [e.everRead]⟩
  names n _ := ⟨fun p => by rw [e.gap], fun m _ => by rw [e.clashes]⟩
  thing w p i _ := ⟨by rw [e.look], by rw [e.where_], by rw [e.shows], by rw [e.view], by rw [e.title], by rw [e.credits], by rw [e.lacks], by rw [e.field], fun j _ => by rw [e.marked]⟩
  page := ⟨e.page, e.before⟩
  people := ⟨e.puzzled, e.may, e.open_, e.sealsTo, e.room⟩
  gives f _ w := ⟨e.gives w f, by rw [e.compares]⟩
/-- `asMeant` lets go of nothing, so there is nothing to leave out. -/
theorem lines_FORGET_5 (law : a.Lawful) : FORGET_5 K a o (asMeant K a o) := by
  intro me l q m
  have cm : Calm m := fun e i => by have ⟨i, t⟩ := List.mem_filter.mp i; have := q e i; cases e <;> first | trivial | exact this.elim | cases t
  refine ⟨cm, fun _ => False, fun _ x => x.elim, Alike.but ?_ _, fun _ x => x.elim⟩
  rw [ran, ran]; refine alike law _ _ ?_
  show Like (held a me (remembers l)) (held a me (remembers m))
  rw [held_quiet me q, show held a me (remembers m) = _ from held_filter me q _ (fun _ => rfl) fun _ => rfl]; exact fun _ _ => .rfl
def Brings : Event → Prop | .comes _ | .key _ | .shown .. | .tidies => True | _ => False
theorem disk_brings : ∀ (l : List Event) (d : Disk), (∀ e ∈ d.memory, Brings e) → (∀ s ∈ d.stored, ∀ e ∈ s, Brings e) → ∀ e ∈ (l.foldl Disk.step d).memory, Brings e
  | [], _, a, _ => a
  | x :: l, d, a, b => by
    rw [List.foldl_cons]
    have h0 : ∀ s : List (List Event), (∀ t ∈ s, ∀ e ∈ t, Brings e) → ∀ e ∈ s.headD [], Brings e := fun s h => by cases s with | nil => exact fun _ i => nomatch i | cons t s => exact h t (.head _)
    have ap : ∀ y, Brings y → ∀ e ∈ d.memory ++ [y], Brings e := fun y hy e i => (List.mem_append.mp i).elim (a e) fun i => by cases List.mem_singleton.mp i; exact hy
    refine disk_brings l _ ?_ ?_ <;> cases x <;> try first | exact a | exact b
    · exact ap _ trivial
    · exact ap _ trivial
    · exact ap _ trivial
    · exact ap _ trivial
    · exact h0 _ b
    · exact h0 _ fun s i => b s (List.mem_of_mem_drop i)
    · exact fun s i => (List.mem_cons.mp i).elim (fun e => e ▸ a) (b s)
    · exact fun s i => b s (List.mem_of_mem_drop i)
theorem brings_quiet {l : List Event} (h : ∀ e ∈ l, Brings e) : Quiet l ∧ remembers l = l := by
  have c : Quiet l := fun e i => by have := h e i; cases e <;> first | trivial | exact this.elim
  refine ⟨c, ?_⟩
  unfold remembers; rw [disk_calm l {} c]
  refine (List.nil_append _).trans (List.filter_eq_self.mpr fun e i => ?_)
  have := h e i; cases e <;> first | rfl | exact this.elim
/-- Whoever signs nothing remembers what came, and no request. -/
def Event.asked : Event → Bool | .asks .. => true | _ => false
theorem replaced_none {did : List Event → Nat → Nat → Request → Name → List Event} (none_ : ∀ p w n q d, did p w n q d = []) : ∀ past l, replaced did past l = l.filter fun e => !e.asked
  | _, [] => rfl
  | past, e :: l => by
    have ih := fun p => replaced_none none_ p l
    cases e <;> simp only [replaced, ih, none_, List.filter_cons, Event.asked, Bool.not_true, Bool.not_false, Bool.false_eq_true, ↓reduceIte, List.nil_append]
theorem did_none {L : Library} (none_ : ∀ s w q d f, L.ask s w q d ≠ .done f) (me : Owner) (p : List Event) (w n : Nat) (q : Request) (d : Name) : L.did me p w n q d = [] := by
  unfold Library.did; split
  · rename_i h; exact absurd h (none_ _ _ _ _ _)
  · rfl
/-- What the disk takes no notice of can be left out. -/
theorem disk_filter (q : Event → Bool) (dumb : ∀ e, q e = false → ∀ d : Disk, d.step e = d) : ∀ (l : List Event) (d : Disk), (l.filter q).foldl Disk.step d = l.foldl Disk.step d
  | [], _ => rfl
  | e :: l, d => by
    cases h : q e with
    | true => rw [List.filter_cons_of_pos h, List.foldl_cons, List.foldl_cons]; exact disk_filter q dumb l _
    | false => rw [List.filter_cons_of_neg (by simp [h]), List.foldl_cons, dumb e h]; exact disk_filter q dumb l _
theorem remembers_filter {q : Event → Bool} (dumb : ∀ e, q e = false → ∀ d : Disk, d.step e = d) (l : List Event) : remembers (l.filter q) = remembers l := congrArg Disk.memory (disk_filter q dumb l {})
theorem meant_came (me : Owner) (l : List Event) : asCame (asMeant K a o) me l = l.filter fun e => !e.asked := replaced_none (did_none (fun _ _ _ _ _ x => by cases x) me) [] l
theorem asked_dumb : ∀ e : Event, (!e.asked) = false → ∀ d : Disk, d.step e = d := fun e h d => by cases e <;> first | rfl | cases h
/-- What is remembered came once. -/
theorem disk_sub (l0 : List Event) : ∀ (l : List Event) (d : Disk), (∀ e ∈ l, e ∈ l0) → (∀ e ∈ d.memory, e ∈ l0) → (∀ s ∈ d.stored, ∀ e ∈ s, e ∈ l0) → ∀ e ∈ (l.foldl Disk.step d).memory, e ∈ l0
  | [], _, _, a, _ => a
  | x :: l, d, sub, a, b => by
    rw [List.foldl_cons]
    have h0 : ∀ s : List (List Event), (∀ t ∈ s, ∀ e ∈ t, e ∈ l0) → ∀ e ∈ s.headD [], e ∈ l0 := fun s h => by cases s with | nil => exact fun _ i => nomatch i | cons t s => exact h t (.head _)
    have ap : ∀ e ∈ d.memory ++ [x], e ∈ l0 := fun e i => (List.mem_append.mp i).elim (a e) fun i => by cases List.mem_singleton.mp i; exact sub _ (.head _)
    refine disk_sub l0 l _ (fun e i => sub e (.tail _ i)) ?_ ?_ <;> cases x <;> try first | exact a | exact b | exact ap
    · exact h0 _ b
    · exact h0 _ fun s i => b s (List.mem_of_mem_drop i)
    · exact fun s i => (List.mem_cons.mp i).elim (fun e => e ▸ a) (b s)
    · exact fun s i => b s (List.mem_of_mem_drop i)
theorem held_remembers (law : a.Lawful) (me : Owner) (l : List Event) : ∀ f ∈ held a me (remembers l), f ∈ held a me l := fun f i => by
  have sub := disk_sub l l {} (fun _ i => i) (fun _ i => nomatch i) fun _ i => nomatch i
  refine evidence_grows law (fun k m => ?_) (fun m i => ?_) i
  · refine (List.mem_cons.mp m).elim (fun e => e ▸ .head _) fun m => .tail _ ?_
    obtain ⟨e, i, q⟩ := List.mem_filterMap.mp m; exact List.mem_filterMap.mpr ⟨e, sub e i, q⟩
  · obtain ⟨e, i, q⟩ := List.mem_filterMap.mp i; exact List.mem_filterMap.mpr ⟨e, sub e i, q⟩
theorem Alike.common {L : Library} {s t : L.State} (e : Alike L s t) : Common L s t :=
  ⟨e.verdict, e.final, e.fate, e.look, e.shows, e.page, e.where_, e.field, e.marked, e.view, e.credits, e.may, e.open_⟩
/-- After anything whatever it is as if only what it remembers had come. -/
theorem meant_remembers (law : a.Lawful) (me : Owner) (l : List Event) : Alike (asMeant K a o) ((asMeant K a o).run me l) ((asMeant K a o).run me (remembers l)) := by
  have ⟨_, e⟩ := brings_quiet (disk_brings l {} (fun _ i => nomatch i) fun _ i => nomatch i)
  rw [ran, ran]; refine alike law _ _ ?_
  show Like (held a me (remembers l)) (held a me (remembers (remembers l)))
  rw [show remembers (remembers l) = remembers l from e]; exact fun _ _ => .rfl
theorem held_unasked (me : Owner) (l : List Event) : held a me (l.filter fun e => !e.asked) = held a me l := by
  have ms : mail (l.filter fun e => !e.asked) = mail l := by unfold mail; rw [List.filterMap_filter]; congr 1; funext x; cases x <;> rfl
  have ks : typedKeys (l.filter fun e => !e.asked) = typedKeys l := by unfold typedKeys; rw [List.filterMap_filter]; congr 1; funext x; cases x <;> rfl
  unfold held; rw [ms, ks]
theorem lines_LOCAL_3 (law : a.Lawful) : LOCAL_3 a (asMeant K a o) := by
  have same : ∀ me l, remembers (asCame (asMeant K a o) me l) = remembers l := fun me l => by rw [meant_came, remembers_filter asked_dumb]
  refine ⟨fun me l _ => ?_, fun me l _ => ?_, fun me l _ => ⟨held a me (remembers l), fun f i => ?_, ?_⟩⟩
  · exact ⟨(brings_quiet (disk_brings l {} (fun _ i => nomatch i) fun _ i => nomatch i)).1, meant_remembers law me l⟩
  · intro m; rw [show m = remembers l from same me l]
    exact ⟨(brings_quiet (disk_brings l {} (fun _ i => nomatch i) fun _ i => nomatch i)).1, (meant_remembers law me l).but _⟩
  · rw [meant_came, held_unasked]; exact held_remembers law me l f i
  · unfold Library.on; rw [ran, ran]
    exact (alike law (me, l) (me, [Library.bundle me (held a me (remembers l))]) (Same.like (held_on me _).symm)).common
/-- Nor are looks at the clock. -/
theorem unclocked {did : List Event → Nat → Nat → Request → Name → List Event} (none_ : ∀ p w n q d, did p w n q d = []) (l : List Event) :
    remembers ((replaced did [] l).filter fun | .clock _ => false | _ => true) = remembers l := by
  rw [remembers_filter (fun e h d => by cases e <;> first | rfl | cases h), replaced_none none_, remembers_filter asked_dumb]
theorem lines_COST_18 : COST_18 (asMeant K a o) := by
  intro me l _
  -- The clock is not among what it remembers, and nor is any request.
  have q : remembers ((asCame (asMeant K a o) me l).filter fun | .clock _ => false | _ => true) = remembers l := unclocked (did_none (fun _ _ _ _ _ x => by cases x) me) l
  have go : ∀ {A : Type} (f : List Event → A), f (remembers l) = f (remembers ((asCame (asMeant K a o) me l).filter fun | .clock _ => false | _ => true)) := fun f => (congrArg f q).symm
  intro t s
  rw [show t = (me, l) from ran me l, show s = (me, _) from ran me _]
  exact ⟨go fun m => fun r : Record => answer (stage a (held a me m) r.part) r, go fun m => fun r : Record => isSo (Lasts a (held a me m) r), go fun m => fun w p x => isSo (a.now (held a me m) w p x),
    go fun m => fun f => isSo (f ∈ held a me m), fun w p i y => (go fun m => lookAt K o (stage a (held a me m) p) (a.now (held a me m) w p .read) (sceneOf a (held a me m) p) i).symm.trans y⟩
/-- What was stored once is a beginning of all that is remembered later. -/
theorem disk_keeps (m0 : List Event) : ∀ (m : List Event) (d : Disk), (∀ x ∈ m, ∀ n, x ≠ .turnsBack n) → m0 <+: d.memory → (d.stored ≠ [] ∧ m0 <+: d.stored.headD []) →
    let e := m.foldl Disk.step d; m0 <+: e.memory ∧ e.stored ≠ [] ∧ m0 <+: e.stored.headD []
  | [], _, _, a, b => ⟨a, b⟩
  | x :: m, d, no, a, b => by
    rw [List.foldl_cons]
    refine disk_keeps m0 m _ (fun y i => no y (.tail _ i)) ?_ ?_ <;> cases x <;> try first | exact a | exact b | exact a.trans (List.prefix_append _ _)
    · exact b.2
    · exact absurd rfl (no _ (.head _) _)
    · exact ⟨by simp [Disk.step], a⟩
    · exact absurd rfl (no _ (.head _) _)
theorem lines_LOCAL_2 (law : a.Lawful) : LOCAL_2 (asMeant K a o) := by
  refine ⟨fun me l m no => ?_, fun _ _ m i => absurd (show m ∈ ([] : List Message) from i) (by simp), fun me l w n q d => ?_, fun _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ x => nomatch x⟩
  · rw [ran, ran]
    refine ⟨fun f hf => ?_, fun n hn => ?_⟩
    · have hf : f ∈ held a me (remembers l) := so_iff.mp hf
      refine so_iff.mpr ?_
      show f ∈ held a me (remembers (l ++ .saved :: m ++ [.crash]))
      have := disk_keeps (remembers l) m ((l.foldl Disk.step {}).step .saved) (fun x i => (no x i).2.1) (List.prefix_refl _) ⟨by simp [Disk.step], List.prefix_refl _⟩
      have e : remembers (l ++ .saved :: m ++ [.crash]) = (m.foldl Disk.step ((l.foldl Disk.step {}).step .saved)).stored.headD [] := by
        unfold remembers; rw [List.foldl_append, List.foldl_append]; rfl
      rw [e]; obtain ⟨t, et⟩ := this.2.2
      rw [← et]; exact held_grows law me _ t f hf
    · have ans : ∀ k : List Event, (asMeant K a o).answered (me, k) n = if k.any (fun | .asks _ m _ _ => m == n | _ => false) then some (.no .noPermissionYet) else none := fun _ => rfl
      rw [ans] at hn; rw [ans, ans]
      have : l.any (fun | .asks _ m _ _ => m == n | _ => false) = true := Classical.byContradiction fun x => hn (by rw [ite_eq_right x])
      rw [ite_eq_left this, ite_eq_left]; simp only [List.any_append, List.any_cons, this, Bool.true_or]
  · have st : (asMeant K a o).step ((asMeant K a o).run me l) (.asks w n q d) = (me, l ++ [.asks w n q d]) := by rw [ran]; rfl
    intro s t; rw [show t = (me, l ++ [.asks w n q d]) from st, show s = (me, l) from ran me l]
    have ans : ∀ k : List Event, (asMeant K a o).answered (me, k) n = if k.any (fun | .asks _ m _ _ => m == n | _ => false) then some (.no .noPermissionYet) else none := fun _ => rfl
    have now_ : (asMeant K a o).answered (me, l ++ [.asks w n q d]) n = some (.no .noPermissionYet) := by rw [ans, ite_eq_left]; simp
    refine ⟨fun x => ⟨alike law _ _ ?_, ?_⟩, fun _ => ⟨now_, fun _ _ x => nomatch x⟩⟩
    · show Like (held a me (remembers (l ++ [.asks w n q d]))) (held a me (remembers l))
      rw [show remembers (l ++ [.asks w n q d]) = remembers l by unfold remembers; rw [List.foldl_append]; rfl]; exact fun _ _ => .rfl
    · rw [now_]; rw [ans] at x ⊢
      exact (ite_eq_left (Classical.byContradiction fun y => x (ite_eq_right y))).symm
theorem lines_GO_7 : GO_7 (asMeant K a o) := fun _ _ m i => absurd (show m ∈ ([] : List Message) from i) (by simp)

/-! ## Labels -/
theorem lines_SET_2 : SET_2 K o := by
  intro c r n e s b i k thing own did d kd put mv
  have kind : ∀ {k'}, KindOf c i k' → k' = k := fun ⟨_, h'⟩ => (thing _ _ _ _ _ h' kd.choose_spec).2
  refine ⟨fun may mb same new nl ov => ?_, fun w al bt j ⟨r', n', e', s', eq, did', d', cov⟩ => ?_⟩
  · have cut : Cuts K o c ⟨r.name, n⟩ i := ⟨⟨r, n, e, s, rfl, did, d, .inr (.inr (.inl ⟨new, b, mb, same⟩))⟩, nl, fun r' h' e' => .inl (own r' h' e' ▸ may)⟩
    rcases (ov.1.1.2 i (.inl rfl)).2.2 with h | ⟨k', _, kb, mv', _⟩ | ⟨_, k', kb, q⟩
    · exact h _ cut
    · rw [kind kb, mv] at mv'; cases mv'
    · rw [kind kb, put] at q; simp at q
  · obtain ⟨e1, e2⟩ := Id.mk.injEq _ _ _ _ ▸ eq
    have rr := own r' did'.1 e1.symm; subst rr; subst e2
    have g := did'.2.2.1; rw [did.2.2.1] at g; cases g; rw [d] at d'; cases d'
    rcases cov with h | ⟨_, m, _⟩ | ⟨_, _, m, _⟩ | ⟨_, m, _⟩
    · exact h
    · rw [w] at m; cases m
    · rw [al] at m; cases m
    · rw [bt] at m; cases m
theorem unaware_in {c : Scene} {d : Name} {i b : Id} (u : Unaware K c d i b) : In1 K c i b := by
  induction u with
  | here i m b at_ box _ => exact .here i m b at_ box
  | up i m x b at_ box _ _ ih => exact .up i m x b at_ box ih
theorem lines_TYPE_12 : TYPE_12 K o := by
  intro c r n e s j how own g hw eh ⟨r', n', e', s', eq, did', d', cov⟩
  obtain ⟨e1, e2⟩ := Id.mk.injEq _ _ _ _ ▸ eq
  have rr := own r' did'.1 e1.symm; subst rr; subst e2
  have g' := did'.2.2.1; rw [g] at g'; cases g'
  have : s' = s := by rw [eh] at d'; rcases hw with rfl | rfl <;> cases d' <;> rfl
  subst this
  rcases cov with h | ⟨b, m, u⟩ | ⟨_, b, m, same⟩ | ⟨x, m, z, lz, no, into, _⟩
  · exact .inl h
  · refine .inr (.inr ?_)
    cases u with
    | here _ z _ at_ box no => exact ⟨z, at_, no, .inl ⟨b, m, .here _ z _ at_ box⟩⟩
    | up _ z x _ at_ box no more => exact ⟨z, at_, no, .inl ⟨b, m, .up _ z x _ at_ box (unaware_in more)⟩⟩
  · exact .inr (.inl ⟨b, m, same⟩)
  · exact .inr (.inr ⟨z, lz, no, .inr ⟨x, m, into⟩⟩)
/-! ## Who takes nothing away, and who brings nothing back -/
theorem lines_SECRET_12 : SECRET_12 K o := fun _ _ _ _ hb h ov => h.elim (fun h => ov.1.2 _ hb _ h) fun h => ov.2 _ hb _ (.inr h)
theorem lines_RIGHTS_1 : RIGHTS_1 K o := fun _ r _ _ _ _ _ hr no iy my ne =>
  ⟨fun h => (h.2.2 r hr rfl).elim (no _) fun f => ne (f _ _ _ iy my), fun h => (h.2 r hr rfl).elim (no _) fun f => ne (f _ _ _ iy my)⟩
end Ecrdt.One
