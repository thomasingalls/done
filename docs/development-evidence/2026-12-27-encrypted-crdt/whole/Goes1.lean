import Goes
/-! What a library keeps **however it judges** (`judges`): every line about things, and every line that only asks for the same answer to the same evidence. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing} {J : List Fact → Part → Record → Verdict}

/-! ## Reading off its answers -/
theorem goes_ran {H : Owner → List Event → List Fact} (me : Owner) (l : List Event) : (goes K a o H J).run me l = (me, l) := (came l (me, [])).trans (by simp)
section
variable (me : Owner) {l : List Event} (c : Quiet l)
include c
theorem by_held : kept_ a me l = held a me l := held_quiet me c
theorem by_verdict (r : Record) : (judges K a o J).verdict ((judges K a o J).run me l) r = J (held a me l) r.part r := by
  rw [goes_ran]; show J (held a me (remembers l)) r.part r = _; rw [held_quiet me c]
theorem by_scene (p : Part) : scene a (judges K a o J) ((judges K a o J).run me l) (held a me l) p = sceneBy a J (held a me l) p := by
  unfold scene sceneBy; congr 1; funext r
  exact propext (and_congr_right fun x => by unfold Acc; rw [by_verdict me c, x.2])
theorem by_look (w : Who) (p : Part) (i : Id) : (judges K a o J).look ((judges K a o J).run me l) w p i =
    lookBy K o J (held a me l) p (a.now (held a me l) w p .read) (sceneBy a J (held a me l) p) i := by
  rw [goes_ran]; show lookBy K o J (kept_ a me l) p (a.now (kept_ a me l) w p .read) (sceneBy a J (kept_ a me l) p) i = _; rw [by_held me c]
theorem by_page (w : Who) (p : Part) (b : Option Id) : (judges K a o J).page ((judges K a o J).run me l) w p b = pageAt K o (a.now (held a me l) w p .read) (sceneBy a J (held a me l) p) b := by
  rw [goes_ran]; show pageAt K o (a.now (kept_ a me l) w p .read) (sceneBy a J (kept_ a me l) p) b = _; rw [by_held me c]
theorem by_where (w : Who) (p : Part) (i : Id) : (judges K a o J).where_ ((judges K a o J).run me l) w p i = whereAt K o (a.now (held a me l) w p .read) (sceneBy a J (held a me l) p) i := by
  rw [goes_ran]; show whereAt K o (a.now (kept_ a me l) w p .read) (sceneBy a J (kept_ a me l) p) i = _; rw [by_held me c]
theorem by_field (w : Who) (p : Part) (b : Id) (k : Lock) : (judges K a o J).field ((judges K a o J).run me l) w p b k =
    fieldAt K o (a.now (held a me l) w p .read) (sceneBy a J (held a me l) p) b k := by
  rw [goes_ran]; show fieldAt K o (a.now (kept_ a me l) w p .read) (sceneBy a J (kept_ a me l) p) b k = _; rw [by_held me c]
theorem by_shows (w : Who) (p : Part) (i : Id) (n : Nat) : (judges K a o J).shows ((judges K a o J).run me l) w p i n =
    wordsAt K o (a.now (held a me l) w p .read) (sceneBy a J (held a me l) p) (held a me l) w i n := by
  rw [goes_ran]; show wordsAt K o (a.now (kept_ a me l) w p .read) (sceneBy a J (kept_ a me l) p) (kept_ a me l) w i n = _; rw [by_held me c]
theorem by_marked (w : Who) (p : Part) (m x : Id) : (judges K a o J).marked ((judges K a o J).run me l) w p m x =
    isSo (a.now (held a me l) w p .read ∧ OnView K o (sceneBy a J (held a me l) p) x ∧ MarkedBy K o (sceneBy a J (held a me l) p) m x) := by
  rw [goes_ran]; show isSo (a.now (kept_ a me l) w p .read ∧ OnView K o (sceneBy a J (kept_ a me l) p) x ∧ MarkedBy K o (sceneBy a J (kept_ a me l) p) m x) = _; rw [by_held me c]
theorem by_credits (p : Part) (i : Id) : (judges K a o J).credits ((judges K a o J).run me l) p i = pick (Credit K (sceneBy a J (held a me l) p) i) := by
  rw [goes_ran]; show pick (Credit K (sceneBy a J (held a me (remembers l)) p) i) = _; rw [held_quiet me c]
theorem by_gives (w : Who) (f : Fact) : f ∈ (judges K a o J).gives ((judges K a o J).run me l) w ↔ f ∈ held a me l ∧ GivenBy K a o J (held a me l) w f := by
  rw [goes_ran]; show f ∈ givesBy K a o J (held a me (remembers l)) w ↔ _; rw [held_quiet me c]; classical
  unfold givesBy; rw [List.mem_filter, decide_eq_true_eq]
end
theorem real_by {h : List Fact} (one : OneName h) (p : Part) : (sceneBy a J h p).Real where
  few := ⟨h.filterMap fun | .record r => some r | _ => none, fun _ x => List.mem_filterMap.mpr ⟨_, x.1.1, rfl⟩⟩
  own r s x y e := one r s x.1 y.1 e
theorem scene_by (me : Owner) {l : List Event} (cl : Quiet l) (one : OneName (held a me l)) (p : Part) :
    (scene a (judges K a o J) ((judges K a o J).run me l) (held a me l) p).Real := by rw [by_scene me cl p]; exact real_by one p

/-! ## Things: whatever it lets count -/

theorem by_TYPE_3 (law : o.Lawful) : TYPE_3 K a o (judges K a o J) := by
  intro me l w p h s c cl one rd
  have e : c = sceneBy a J h p := by_scene me cl.quiet p
  have real : c.Real := e ▸ real_by one p
  refine ⟨fun i => ?_, fun i sp => ?_, fun b => ?_⟩
  · rw [show (judges K a o J).look s w p i = lookBy K o J h p (a.now h w p .read) c i from e ▸ by_look me cl.quiet w p i]
    unfold lookBy; rw [ite_eq_right (not_not_intro rd)]
    by_cases ov : OnView K o c i
    · have th := made_of real ov.1.1.1.choose_spec
      rw [ite_eq_right (not_not_intro (made_known th)), ite_eq_right (not_not_intro th), ite_eq_left ov]; exact ⟨fun _ => ov, fun _ => rfl⟩
    · refine ⟨fun x => ?_, fun x => absurd x ov⟩
      repeat' split at x
      all_goals first | exact absurd ‹_› ov | cases x
  · rw [show (judges K a o J).where_ s w p i = whereAt K o (a.now h w p .read) c i from e ▸ by_where me cl.quiet w p i]
    unfold whereAt; rw [ite_eq_left rd]
    exact pick_one fun x y ⟨_, m, l, e⟩ ⟨_, n, l', e'⟩ => by cases one_place l l'; exact e.symm.trans e'
  · rw [show (judges K a o J).page s w p b = pageAt K o (a.now h w p .read) c b from e ▸ by_page me cl.quiet w p b]
    unfold pageAt; rw [ite_eq_left rd]
    obtain ⟨l, e, q⟩ := pick_there (page_there (K := K) law real b)
    rw [e]; exact q
theorem by_REG_1 : REG_1 K a o (judges K a o J) := by
  intro me l w p b k h s cl one rd
  have e : scene a (judges K a o J) s h p = sceneBy a J h p := by_scene me cl.quiet p
  rw [e, show (judges K a o J).field s w p b k = _ from by_field me cl.quiet w p b k]
  unfold fieldAt; rw [ite_eq_left rd]
  obtain ⟨l, e, q⟩ := pick_there (field_there (K := K) (o := o) (real_by (a := a) (J := J) one p) b k)
  rw [e]; exact q
theorem by_KNOW_8 : KNOW_8 K a o (judges K a o J) := by
  intro me l w p i h s c cl rd named known there
  have e : c = sceneBy a J h p := by_scene me cl.quiet p
  have v : ∀ x, Source c.there i x → ((judges K a o J).verdict s x).isWaiting = (J h p x).isWaiting := fun x sx => by
    rw [show (judges K a o J).verdict s x = _ from by_verdict me cl.quiet x, show x.part = p from sx.1.2]
  have w1 : (∃ x, Source c.there i x ∧ ((judges K a o J).verdict s x).isWaiting = true) ↔ ∃ x, Source c.there i x ∧ (J h p x).isWaiting = true :=
    exists_congr fun x => and_congr_right fun sx => by rw [v x sx]
  have w2 : (∀ x, Source c.there i x → ¬ ((judges K a o J).verdict s x).isWaiting = true) ↔ ¬ ∃ x, Source c.there i x ∧ (J h p x).isWaiting = true := by
    rw [← w1]; exact ⟨fun f ⟨x, sx, y⟩ => f x sx y, fun f x sx y => f ⟨x, sx, y⟩⟩
  have tk : there → known := made_known
  rw [w1, w2, show (judges K a o J).look s w p i = lookBy K o J h p (a.now h w p .read) c i from e ▸ by_look me cl.quiet w p i]
  unfold lookBy; rw [ite_eq_right (not_not_intro rd)]
  exact look_cases tk
theorem by_KNOW_4 : KNOW_4 K a (judges K a o J) := by
  intro me l r n e h s c f cl one hr get waits
  have ec : c = sceneBy a J h r.part := by_scene me cl.quiet r.part
  have w : ∀ x, x.part = r.part → (waits x ↔ (J h r.part x).isWaiting = true) := fun x p => by
    show ((judges K a o J).verdict s x).isWaiting = true ↔ _; rw [show (judges K a o J).verdict s x = _ from by_verdict me cl.quiet x, p]
  have ef : f = fateBy K J h r.part c r n e := by
    show (judges K a o J).fate ((judges K a o J).run me l) ⟨r.name, n⟩ = _
    rw [goes_ran]
    show (match pick (fun x : Record × Effect => Here (held a me (remembers l)) x.1 ∧ x.1.name = r.name ∧ x.1.effects[n]? = some x.2) with
      | some x => fateBy K J (held a me (remembers l)) x.1.part (sceneBy a J (held a me (remembers l)) x.1.part) x.1 n x.2 | none => .notYet) = _
    rw [held_calm me cl, (pick_one (P := fun x : Record × Effect => Here h x.1 ∧ x.1.name = r.name ∧ x.1.effects[n]? = some x.2) (x := (r, e)) fun x y ⟨h1, n1, g1⟩ ⟨h2, n2, g2⟩ => by
      obtain ⟨x, ex⟩ := x; obtain ⟨y, ey⟩ := y; cases one x y h1 h2 (n1.trans n2.symm); rw [show x.effects[n]? = some ex from g1] at g2; cases g2; rfl).mpr ⟨hr, rfl, get⟩, ec]
  have src : (waits r ∨ ∃ i ∈ e.does.on, ¬ Knows c.there i ∨ ∃ x, Source c.there i x ∧ waits x) ↔
      ((J h r.part r).isWaiting = true ∨ ∃ i ∈ e.does.on, ¬ Knows c.there i ∨ ∃ x, Source c.there i x ∧ (J h r.part x).isWaiting = true) :=
    or_congr (w r rfl) (exists_congr fun i => and_congr_right fun _ => or_congr .rfl (exists_congr fun x => and_congr_right fun sx => w x sx.1.2))
  rw [ef, src]; unfold fateBy
  by_cases p : Did c r n e ∧ ∀ i ∈ e.does.on, There K c i
  · rw [ite_eq_left p]; exact ⟨⟨fun _ => p, fun _ => rfl⟩, ⟨nofun, fun x => absurd rfl x.1⟩, nofun, nofun⟩
  · rw [ite_eq_right p]
    by_cases q : (J h r.part r).isWaiting = true ∨ ∃ i ∈ e.does.on, ¬ Knows c.there i ∨ ∃ x, Source c.there i x ∧ (J h r.part x).isWaiting = true
    · rw [ite_eq_left q]; exact ⟨⟨nofun, fun x => absurd x p⟩, ⟨fun _ => ⟨nofun, q⟩, fun _ => rfl⟩, nofun, nofun⟩
    · rw [ite_eq_right q]
      refine ⟨⟨nofun, fun x => absurd x p⟩, ⟨nofun, fun x => absurd x.2 q⟩, fun i x => ?_, fun x d => ?_⟩
      · have := pick_some (Fate.nothing.inj x)
        exact ⟨this.1, Classical.byContradiction fun k => q (.inr ⟨i, this.1, .inl k⟩), this.2⟩
      · exact p ⟨d, fun i m => Classical.byContradiction fun t => pick_none (Fate.nothing.inj x) i ⟨m, t⟩⟩
theorem by_TREE_1 (law : o.Lawful) : TREE_1 a (judges K a o J) := by
  intro me l w p s cl one rd
  have t := by_TYPE_3 (K := K) (a := a) (J := J) law me l w p cl one rd
  refine ⟨fun i b b' x y => ?_, fun i t' => ?_⟩
  · obtain ⟨_, m, lm, rfl⟩ := ((t.2.2 b).2.2 i).mp x; obtain ⟨_, n, ln, rfl⟩ := ((t.2.2 b').2.2 i).mp y
    cases one_place lm ln; rfl
  · -- Each step up is a step in the scene.
    have step : ∀ {x b}, (∃ sp, (judges K a o J).where_ s w p x = some sp ∧ sp.box = some b) → In K o (scene a (judges K a o J) s (held a me l) p) x b := fun ⟨sp, e, bx⟩ => by
      obtain ⟨_, m, lm, rfl⟩ := (t.2.1 _ _).mp e; exact .here _ m _ lm bx
    have all : ∀ {x b}, Relation.TransGen (fun x b => ∃ sp, (judges K a o J).where_ s w p x = some sp ∧ sp.box = some b) x b → In K o (scene a (judges K a o J) s (held a me l) p) x b := fun t => by
      induction t with | single h => exact step h | tail _ h ih => exact ih.trans (step h)
    exact never_inside (all t')
theorem by_SEQ_2 (law : o.Lawful) : SEQ_2 K a o (judges K a o J) := by
  intro me l w p b x y mx my below h s c cl one rd lx ly hang ⟨q, pq⟩
  have e : c = sceneBy a J h p := by_scene me cl.quiet p
  have real : c.Real := e ▸ real_by one p
  have page := (by_TYPE_3 (K := K) (a := a) (J := J) law me l w p cl one rd).2.2 b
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
theorem by_SEQ_8 (law : o.Lawful) : SEQ_8 K a o (judges K a o J) := by
  intro me l w p b x y mx my z z' d e' h s c cl one rd lx ly sx sy dx dy lt known excuse sub
  have e : c = sceneBy a J h p := by_scene me cl.quiet p
  have real : c.Real := e ▸ real_by one p
  have page := (by_TYPE_3 (K := K) (a := a) (J := J) law me l w p cl one rd).2.2 b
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
theorem by_SEQ_3 (law : o.Lawful) : SEQ_3 K a o (judges K a o J) := by
  intro me l w p b f x i j mi mj mx qf qi qj qx h s c cl one rd li lj lx _ pi pj px hi hj hx sub
  have real : c.Real := scene_by me cl.quiet one p
  have page := (by_TYPE_3 (K := K) (a := a) (J := J) law me l w p cl one rd).2.2 b
  have ix := (on_page page li lx (((List.nil_sublist [j]).cons_cons x |>.cons_cons i).trans sub)).before real pi px
  have xj := (on_page page lx lj ((List.sublist_cons_self i [x, j]).trans sub)).before real px pj
  rcases law.whole hx with w | w
  · exact law.once _ (law.through ix (w _ hi))
  · exact law.once _ (law.through xj (w _ hj))

theorem by_TYPE_13 (law : o.Lawful) : TYPE_13 K a o (judges K a o J) := by
  intro me l w p b y k h s c shown sound cl one thing rd kb
  have ⟨look, where_, _⟩ := by_TYPE_3 (K := K) (a := a) (J := J) law me l w p cl one rd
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

theorem by_TYPE_1 (law : o.Lawful) : TYPE_1 K a (judges K a o J) := by
  intro me l w p i h s c cl one rd vi
  have real : c.Real := scene_by me cl.quiet one p
  obtain ⟨⟨⟨⟨m, lm⟩, _⟩, _⟩, _⟩ := ((by_TYPE_3 (K := K) (a := a) (J := J) law me l w p cl one rd).1 i).mp vi
  obtain ⟨n, ⟨⟨r, k, e, _, _, _, _, d⟩, _⟩, rfl⟩ := made_of real lm
  rcases d with ⟨k', l, d, it, h⟩ | ⟨b, d, it, _, h⟩
  · rcases h with h | ⟨h1, h2, h3, h4, h5⟩
    · exact ⟨r, k, e, h.1, h.2.2.1, .inl ⟨k', _, l, d, it, .inl h.2.1.2⟩⟩
    · exact ⟨r, k, e, h1, h2, .inl ⟨k', _, l, d, it, .inr ⟨h3.2, h4, it ▸ h5⟩⟩⟩
  · exact ⟨r, k, e, h.1, h.2.2.1, .inr ⟨b, _, d, it, h.2.1.2⟩⟩
theorem by_TREE_2 (law : o.Lawful) : TREE_2 K a o (judges K a o J) := by
  intro me l w p h s c cl one rd none_ new boxes m mk
  have shows := by_TYPE_3 (K := K) (a := a) (J := J) law me l w p cl one rd
  have real : c.Real := scene_by me cl.quiet one p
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

theorem by_MARK_2 : MARK_2 K a o (judges K a o J) := by
  intro me l w p m x h s c cl rd
  have e : c = sceneBy a J h p := by_scene me cl.quiet p
  have on_ : (judges K a o J).marked s w p m x = true ↔ a.now h w p .read ∧ OnView K o c x ∧ MarkedBy K o c m x := by
    rw [e, show (judges K a o J).marked s w p m x = _ from by_marked me cl.quiet w p m x]; exact so_iff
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

theorem by_EDIT_10 (law : o.Lawful) : EDIT_10 K a (judges K a o J) := by
  intro me l w p i h s c cl one rd vi
  have ec : c = sceneBy a J h p := by_scene me cl.quiet p
  have real : c.Real := scene_by me cl.quiet one p
  obtain ⟨⟨⟨⟨m, lm⟩, _⟩, _⟩, _⟩ := ((by_TYPE_3 (K := K) (a := a) (J := J) law me l w p cl one rd).1 i).mp vi
  obtain ⟨n, mk, it⟩ := made_of real lm
  obtain ⟨r, k, e, at_, _, _, _, d⟩ := id mk.1
  have ⟨hr, get⟩ : c.there r ∧ r.effects[k]? = some e := by rcases d with ⟨_, _, _, _, h | h⟩ | ⟨_, _, _, _, h⟩ <;> first | exact ⟨h.1, h.2.2.1⟩ | exact ⟨h.1, h.2.1⟩
  refine ⟨n, r, k, e, mk, it, at_, hr, get, ?_⟩
  have cr : ∀ x, Credit K c i x → (judges K a o J).credits s p i = some x := fun x hx => by
    rw [show (judges K a o J).credits s p i = _ from by_credits me cl.quiet p i, ← ec]; exact (pick_one (credit_one real)).mpr hx
  rcases d with ⟨k', ls, d, _⟩ | ⟨b, d, bi, _, did⟩
  · exact .inl ⟨k', _, ls, d, cr _ ⟨n, r, k, e, mk, it, at_, hr, get, .inl ⟨k', _, ls, d, rfl⟩⟩⟩
  · exact .inr ⟨b, _, d, cr _ ⟨n, r, k, e, mk, it, at_, hr, get, .inr ⟨b, _, d, bi.symm.trans it, did, rfl⟩⟩⟩
theorem by_SECRET_13 : SECRET_13 K a (judges K a o J) := by
  intro me l w h s cl
  refine ⟨fun j n x k i => ?_, fun k i => ((by_gives me cl.quiet w _).mp i).2⟩
  obtain ⟨_, p, m, mk, at_, e⟩ := (by_gives me cl.quiet w _).mp i
  exact ⟨p, m, by rw [show scene a (judges K a o J) s h p = sceneBy a J h p from by_scene me cl.quiet p]; exact mk, at_, (by_shows me cl.quiet w p m.item n).trans e⟩
theorem by_CHEAT_7 : CHEAT_7 K a o (judges K a o J) := by
  intro me l w p i n h s c cl ok
  have e : c = sceneBy a J h p := by_scene me cl.quiet p
  rw [show (judges K a o J).shows s w p i n = wordsAt K o (a.now h w p .read) c h w i n by rw [e]; exact by_shows me cl.quiet w p i n]
  unfold wordsAt
  refine ⟨fun x q => ?_, fun y ex => ?_⟩
  · split at q
    · split at q
      · cases q; exact ⟨‹_›, pick_some ‹_›⟩
      · cases q
    · cases q
  · rw [ite_eq_left y]; obtain ⟨x, e, _⟩ := pick_there ex; rw [e]; exact ⟨x, rfl⟩
end Ecrdt.One
