import Meets1
import Places
/-! `asMeant` keeps the lines about things as well. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing}

/-! ## Places and pages -/
section
variable {c : Scene} (law : o.Lawful) (real : c.Real)
include real
/-- A putting has one place. -/
theorem place_one {m : Id} {q q' : o.Place} (x : PlaceOf o c m q) (y : PlaceOf o c m q') : q = q' := by
  have key : ∀ {r r' : Record} {n n' : Nat} {e e' : Effect} {s s' : Spot}, c.there r → c.there r' → r.effects[n]? = some e → r'.effects[n']? = some e' →
      e.does.spot = some s → e'.does.spot = some s' → (⟨r.name, n⟩ : Id) = ⟨r'.name, n'⟩ → r = r' ∧ s = s' := by
    intro r r' n n' e e' s s' h1 h2 d1 d2 s1 s2 eq
    obtain ⟨e1, e2⟩ := Id.mk.injEq _ _ _ _ ▸ eq
    cases real.own r r' h1 h2 e1; subst e2; rw [d1] at d2; cases d2; rw [s1] at s2; exact ⟨rfl, Option.some.inj s2⟩
  induction x generalizing q' with
  | first r n e s below is does at_ slot =>
    generalize hm : (⟨r.name, n⟩ : Id) = m at y ⊢
    cases y with
    | first r' n' e' s' below' is' does' at_' slot' =>
      obtain ⟨rfl, rfl⟩ := key is is' does does' at_ at_' hm; rw [slot] at slot'; cases slot'; rfl
    | next r' n' e' s' below' m' q2 is' does' at_' slot' one' =>
      obtain ⟨rfl, rfl⟩ := key is is' does does' at_ at_' hm; rw [slot] at slot'; cases slot'
  | next r n e s below m1 q1 is does at_ slot one ih =>
    generalize hm : (⟨r.name, n⟩ : Id) = m at y ⊢
    cases y with
    | first r' n' e' s' below' is' does' at_' slot' =>
      obtain ⟨rfl, rfl⟩ := key is is' does does' at_ at_' hm; rw [slot] at slot'; cases slot'
    | next r' n' e' s' below' m' q2 is' does' at_' slot' one' =>
      obtain ⟨rfl, rfl⟩ := key is is' does does' at_ at_' hm; rw [slot] at slot'; cases slot'; rw [ih one']
omit real in
theorem step_id (r : Record) (s : Spot) (b : Bool) (i : Id) : (stepOf r s b i).id = i := by unfold stepOf; split <;> rfl
omit real in
theorem place_last {m : Id} {q : o.Place} (x : PlaceOf o c m q) : ∃ q' t, q = o.go q' t ∧ t.id = m := by cases x with | first => exact ⟨_, _, rfl, step_id ..⟩ | next => exact ⟨_, _, rfl, step_id ..⟩

/-- Which of two puttings comes first. -/
def FirstP (o : Placing) (c : Scene) (m n : Putting) : Prop := (∃ q r, PlaceOf o c m.at_ q ∧ PlaceOf o c n.at_ r ∧ o.before q r) ∨
  (∃ q, PlaceOf o c m.at_ q) ∧ (∀ r, ¬ PlaceOf o c n.at_ r) ∨ (∀ q, ¬ PlaceOf o c m.at_ q) ∧ (∀ r, ¬ PlaceOf o c n.at_ r) ∧ Earlier (m.line, m.at_) (n.line, n.at_)
include law
theorem firstP_once (m : Putting) : ¬ FirstP o c m m := by
  rintro (⟨q, r, a, b, l⟩ | ⟨⟨q, a⟩, b⟩ | ⟨_, _, e⟩)
  · cases place_one real a b; exact law.once _ l
  · exact b q a
  · exact Earlier.once _ e
theorem firstP_through {x y z : Putting} (a : FirstP o c x y) (b : FirstP o c y z) : FirstP o c x z := by
  rcases a with ⟨q, r, a1, a2, l⟩ | ⟨a1, a2⟩ | ⟨a1, a2, l⟩ <;> rcases b with ⟨q', r', b1, b2, l'⟩ | ⟨b1, b2⟩ | ⟨b1, b2, l'⟩
  · cases place_one real a2 b1; exact .inl ⟨q, r', a1, b2, law.through l l'⟩
  · exact .inr (.inl ⟨⟨q, a1⟩, b2⟩)
  · exact absurd a2 (b1 r)
  · exact absurd b1 (a2 q')
  · exact absurd b1.choose_spec (a2 _)
  · exact .inr (.inl ⟨a1, b2⟩)
  · exact absurd b1 (a2 q')
  · exact absurd b1.choose_spec (a2 _)
  · exact .inr (.inr ⟨a1, b2, Earlier.through l l'⟩)
omit real in
theorem firstP_either {m n : Putting} (ne : m.at_ ≠ n.at_) : FirstP o c m n ∨ FirstP o c n m := by
  by_cases x : ∃ q, PlaceOf o c m.at_ q <;> by_cases y : ∃ q, PlaceOf o c n.at_ q
  · obtain ⟨q, x⟩ := x; obtain ⟨r, y⟩ := y
    have : q ≠ r := by
      rintro rfl
      obtain ⟨_, _, e, e'⟩ := place_last x; obtain ⟨_, _, f, f'⟩ := place_last y
      exact ne (e'.symm.trans ((law.own (e.symm.trans f)).trans f'))
    exact (law.either this).imp (fun h => .inl ⟨q, r, x, y, h⟩) fun h => .inl ⟨r, q, y, x, h⟩
  · exact .inl (.inr (.inl ⟨x, fun r h => y ⟨r, h⟩⟩))
  · exact .inr (.inr (.inl ⟨y, fun r h => x ⟨r, h⟩⟩))
  · have x := not_exists.mp x; have y := not_exists.mp y
    exact (Earlier.either (x := (m.line, m.at_)) (y := (n.line, n.at_)) fun e => ne (congrArg Prod.snd e)).imp (fun h => .inr (.inr ⟨x, y, h⟩)) fun h => .inr (.inr ⟨y, x, h⟩)
omit law in
/-- Two things are never at one putting. -/
theorem lies_apart {x y : Id} {m n : Putting} (lx : Lies K o c x m) (ly : Lies K o c y n) (ne : x ≠ y) : m.at_ ≠ n.at_ := fun e => by
  obtain ⟨ps, t⟩ := in_turn (K := K) real
  have ⟨m0, pm, im, am⟩ := tree_mem _ ((lies_iff t).mp lx); have ⟨n0, pn, iN, an⟩ := tree_mem _ ((lies_iff t).mp ly)
  have at0 {x y : Putting} (h : Leaves_ x y) : y.at_ = x.at_ := by rcases h with rfl | rfl <;> rfl
  have := puts_one real ((t.2 m0).mp (List.mem_filter.mp pm).1) ((t.2 n0).mp (List.mem_filter.mp pn).1) ((at0 am).symm.trans (e.trans (at0 an)))
  exact ne (im.symm.trans ((congrArg Putting.item this).trans iN))
/-- Every box has a page. -/
theorem page_there (b : Option Id) : ∃ l, Page K o c b l := by
  obtain ⟨ps, t⟩ := in_turn (K := K) real
  have lt_once : ∀ x, ¬ First K o c x x := fun x ⟨m, n, a, b, f⟩ => by cases one_place a b; exact firstP_once law real m f
  obtain ⟨l, s, m⟩ := sorted (lt := First K o c) (fun {x y z} ⟨m, n, a, b, f⟩ ⟨n', k, b', d, f'⟩ => by cases one_place b b'; exact ⟨m, k, a, d, firstP_through law real f f'⟩)
    (fun i => OnView K o c i ∧ ∃ m, Lies K o c i m ∧ m.spot.box = b)
    (fun x y ⟨_, m, lx, _⟩ ⟨_, n, ly, _⟩ ne => (firstP_either (c := c) law (lies_apart real lx ly ne)).imp (fun f => ⟨m, n, lx, ly, f⟩) fun f => ⟨n, m, ly, lx, f⟩)
    (ps.map (·.item)) (fun _ ⟨_, m, lx, _⟩ => by
      have ⟨m0, pm, im, _⟩ := tree_mem _ ((lies_iff t).mp lx); exact List.mem_map.mpr ⟨m0, (List.mem_filter.mp pm).1, im⟩)
  exact ⟨l, s.imp fun {x y} (h : First K o c x y) (e : x = y) => lt_once y (e ▸ h), s, m⟩
omit law in
/-- And every field its values. -/
theorem field_there (b : Id) (k : Lock) : ∃ l, Field K o c b k l := by
  obtain ⟨ps, t⟩ := in_turn (K := K) real
  obtain ⟨l, s, m⟩ := sorted (lt := fun u v => ∃ m n, Lies K o c u m ∧ Lies K o c v n ∧ Earlier (n.line, n.at_) (m.line, m.at_))
    (fun {x y z} ⟨m, n, a, b, f⟩ ⟨n', k, b', d, f'⟩ => by cases one_place b b'; exact ⟨m, k, a, d, Earlier.through f' f⟩)
    (Stands K o c b k)
    (fun x y ⟨_, m, lx, _⟩ ⟨_, n, ly, _⟩ ne => (Earlier.either (x := (n.line, n.at_)) (y := (m.line, m.at_)) fun e => lies_apart real lx ly ne (congrArg Prod.snd e).symm).imp
      (fun f => ⟨m, n, lx, ly, f⟩) fun f => ⟨n, m, ly, lx, f⟩)
    (ps.map (·.item)) (fun _ ⟨_, m, lx, _⟩ => by
      have ⟨m0, pm, im, _⟩ := tree_mem _ ((lies_iff t).mp lx); exact List.mem_map.mpr ⟨m0, (List.mem_filter.mp pm).1, im⟩)
  exact ⟨l, m, s⟩
omit law in
theorem made_of {sk : Tree → Putting → Prop} {ok : Putting → Prop} {i : Id} {m : Putting} (x : LiesIn K c sk ok i m) : There K c i := by
  obtain ⟨l, t⟩ := in_turn (K := K) real
  obtain ⟨m0, pm, im, _⟩ := tree_mem _ ((lies_iff t).mp x)
  rcases (t.2 m0).mp (List.mem_filter.mp pm).1 with h | ⟨_, n, h, e⟩
  · exact ⟨m0, h, im⟩
  · exact ⟨n, h, e.trans im⟩
end
theorem made_known {c : Scene} {i : Id} (h : There K c i) : Knows c.there i := by
  obtain ⟨m, ⟨⟨r, n, e, _, _, _, _, d⟩, _⟩, rfl⟩ := h
  rcases d with ⟨k, l, d, it, h⟩ | ⟨b, d, it, f, h⟩
  · exact ⟨r, h.elim (·.1) (·.1), n, e, h.elim (·.2.2.1) (·.2.1), .inl it⟩
  · exact ⟨r, h.1, n, e, h.2.2.1, .inr ⟨b, _, d, it, f⟩⟩
theorem real_of {h : List Fact} (one : OneName h) (p : Part) : (sceneOf a h p).Real where
  few := ⟨h.filterMap fun | .record r => some r | _ => none, fun _ x => List.mem_filterMap.mpr ⟨_, x.1.1, rfl⟩⟩
  own r s x y e := one r s x.1 y.1 e

theorem lines_TYPE_3 (law : o.Lawful) : TYPE_3 K a o (asMeant K a o) := by
  intro me l w p h s c cl one rd
  have e : c = sceneOf a h p := scene_is me cl p
  have real : c.Real := e ▸ real_of one p
  refine ⟨fun i => ?_, fun i sp => ?_, fun b => ?_⟩
  · rw [show (asMeant K a o).look s w p i = lookAt K o (stage a h p) (a.now h w p .read) c i from e ▸ look_is me cl w p i]
    unfold lookAt; rw [ite_eq_right (not_not_intro rd)]
    by_cases ov : OnView K o c i
    · have th := made_of real ov.1.1.1.choose_spec
      rw [ite_eq_right (not_not_intro (made_known th)), ite_eq_right (not_not_intro th), ite_eq_left ov]; exact ⟨fun _ => ov, fun _ => rfl⟩
    · refine ⟨fun x => ?_, fun x => absurd x ov⟩
      repeat' split at x
      all_goals first | exact absurd ‹_› ov | cases x
  · rw [show (asMeant K a o).where_ s w p i = whereAt K o (a.now h w p .read) c i from e ▸ where_is me cl w p i]
    unfold whereAt; rw [ite_eq_left rd]
    exact pick_one fun x y ⟨_, m, l, e⟩ ⟨_, n, l', e'⟩ => by cases one_place l l'; exact e.symm.trans e'
  · rw [show (asMeant K a o).page s w p b = pageAt K o (a.now h w p .read) c b from e ▸ page_is me cl w p b]
    unfold pageAt; rw [ite_eq_left rd]
    obtain ⟨l, e, q⟩ := pick_there (page_there (K := K) law real b)
    rw [e]; exact q
theorem lines_REG_1 : REG_1 K a o (asMeant K a o) := by
  intro me l w p b k h s cl one rd
  have e : scene a (asMeant K a o) s h p = sceneOf a h p := scene_is me cl p
  rw [e, show (asMeant K a o).field s w p b k = _ from field_is me cl w p b k]
  unfold fieldAt; rw [ite_eq_left rd]
  obtain ⟨l, e, q⟩ := pick_there (field_there (K := K) (o := o) (real_of (a := a) one p) b k)
  rw [e]; exact q
open Classical in
theorem look_cases {kn na th wa ov er fr le : Prop} (tk : th → kn) :
    let l : Look := if ¬ kn then (if na then .notHere else .unknown) else if ¬ th then (if wa then .waiting else .excluded) else if ov then .present else if er then .erased else if fr then .replaced else if le then .inside else .hidden
    (l = .unknown ↔ ¬ kn ∧ ¬ na) ∧ (l = .notHere ↔ ¬ kn ∧ na) ∧ (l = .waiting ↔ kn ∧ ¬ th ∧ wa) ∧ (l = .excluded ↔ kn ∧ ¬ th ∧ ¬ wa) ∧ (l = .erased ↔ th ∧ ¬ ov ∧ er) ∧
      (l = .replaced ↔ th ∧ ¬ ov ∧ ¬ er ∧ fr) ∧ (l = .hidden ↔ th ∧ ¬ ov ∧ ¬ er ∧ ¬ fr ∧ ¬ le) ∧ (l = .inside ↔ th ∧ ¬ ov ∧ ¬ er ∧ ¬ fr ∧ le) := by
  intro l
  by_cases h1 : kn <;> by_cases h2 : th <;> by_cases h3 : na <;> by_cases h4 : wa <;> by_cases h5 : ov <;> by_cases h6 : er <;> by_cases h7 : le <;> by_cases h8 : fr <;> simp [l, *] <;> exact h1 (tk h2)
theorem lines_KNOW_8 : KNOW_8 K a o (asMeant K a o) := by
  intro me l w p i h s c cl rd named known there
  have e : c = sceneOf a h p := scene_is me cl p
  have v : ∀ x, Source c.there i x → ((asMeant K a o).verdict s x).isWaiting = (answer (stage a h p) x).isWaiting := fun x sx => by
    rw [show (asMeant K a o).verdict s x = _ from verdict_is me cl x, show x.part = p from sx.1.2]
  have w1 : (∃ x, Source c.there i x ∧ ((asMeant K a o).verdict s x).isWaiting = true) ↔ ∃ x, Source c.there i x ∧ (answer (stage a h p) x).isWaiting = true :=
    exists_congr fun x => and_congr_right fun sx => by rw [v x sx]
  have w2 : (∀ x, Source c.there i x → ¬ ((asMeant K a o).verdict s x).isWaiting = true) ↔ ¬ ∃ x, Source c.there i x ∧ (answer (stage a h p) x).isWaiting = true := by
    rw [← w1]; exact ⟨fun f ⟨x, sx, y⟩ => f x sx y, fun f x sx y => f ⟨x, sx, y⟩⟩
  have tk : there → known := made_known
  rw [w1, w2, show (asMeant K a o).look s w p i = lookAt K o (stage a h p) (a.now h w p .read) c i from e ▸ look_is me cl w p i]
  unfold lookAt; rw [ite_eq_right (not_not_intro rd)]
  exact look_cases tk
theorem lines_KNOW_4 : KNOW_4 K a (asMeant K a o) := by
  intro me l r n e h s c f cl one hr get waits
  have ec : c = sceneOf a h r.part := scene_is me cl r.part
  have w : ∀ x, x.part = r.part → (waits x ↔ (answer (stage a h r.part) x).isWaiting = true) := fun x p => by
    show ((asMeant K a o).verdict s x).isWaiting = true ↔ _; rw [show (asMeant K a o).verdict s x = _ from verdict_is me cl x, p]
  have ef : f = fateAt K (stage a h r.part) c r n e := by
    show (asMeant K a o).fate ((asMeant K a o).run me l) ⟨r.name, n⟩ = _
    rw [ran]
    show (match pick (fun x : Record × Effect => Here (held a me (remembers l)) x.1 ∧ x.1.name = r.name ∧ x.1.effects[n]? = some x.2) with
      | some x => fateAt K (stage a (held a me (remembers l)) x.1.part) (sceneOf a (held a me (remembers l)) x.1.part) x.1 n x.2 | none => .notYet) = _
    rw [held_calm me cl, (pick_one (P := fun x : Record × Effect => Here h x.1 ∧ x.1.name = r.name ∧ x.1.effects[n]? = some x.2) (x := (r, e)) fun x y ⟨h1, n1, g1⟩ ⟨h2, n2, g2⟩ => by
      obtain ⟨x, ex⟩ := x; obtain ⟨y, ey⟩ := y; cases one x y h1 h2 (n1.trans n2.symm); rw [show x.effects[n]? = some ex from g1] at g2; cases g2; rfl).mpr ⟨hr, rfl, get⟩, ec]
  have src : (waits r ∨ ∃ i ∈ e.does.on, ¬ Knows c.there i ∨ ∃ x, Source c.there i x ∧ waits x) ↔
      ((answer (stage a h r.part) r).isWaiting = true ∨ ∃ i ∈ e.does.on, ¬ Knows c.there i ∨ ∃ x, Source c.there i x ∧ (answer (stage a h r.part) x).isWaiting = true) :=
    or_congr (w r rfl) (exists_congr fun i => and_congr_right fun _ => or_congr .rfl (exists_congr fun x => and_congr_right fun sx => w x sx.1.2))
  rw [ef, src]; unfold fateAt
  by_cases p : Did c r n e ∧ ∀ i ∈ e.does.on, There K c i
  · rw [ite_eq_left p]; exact ⟨⟨fun _ => p, fun _ => rfl⟩, ⟨nofun, fun x => absurd rfl x.1⟩, nofun, nofun⟩
  · rw [ite_eq_right p]
    by_cases q : (answer (stage a h r.part) r).isWaiting = true ∨ ∃ i ∈ e.does.on, ¬ Knows c.there i ∨ ∃ x, Source c.there i x ∧ (answer (stage a h r.part) x).isWaiting = true
    · rw [ite_eq_left q]; exact ⟨⟨nofun, fun x => absurd x p⟩, ⟨fun _ => ⟨nofun, q⟩, fun _ => rfl⟩, nofun, nofun⟩
    · rw [ite_eq_right q]
      refine ⟨⟨nofun, fun x => absurd x p⟩, ⟨nofun, fun x => absurd x.2 q⟩, fun i x => ?_, fun x d => ?_⟩
      · have := pick_some (Fate.nothing.inj x)
        exact ⟨this.1, Classical.byContradiction fun k => q (.inr ⟨i, this.1, .inl k⟩), this.2⟩
      · exact p ⟨d, fun i m => Classical.byContradiction fun t => pick_none (Fate.nothing.inj x) i ⟨m, t⟩⟩
theorem Within.trans {l : Id → Putting → Prop} {x y z : Id} (a : Within l x y) (b : Within l y z) : Within l x z := by
  induction a with | here i m b' at_ box => exact .up i m b' z at_ box b | up i m x b' at_ box _ ih => exact .up i m x z at_ box (ih b)
theorem lines_TREE_1 (law : o.Lawful) : TREE_1 a (asMeant K a o) := by
  intro me l w p s cl one rd
  have t := lines_TYPE_3 (K := K) (a := a) law me l w p cl one rd
  refine ⟨fun i b b' x y => ?_, fun i t' => ?_⟩
  · obtain ⟨_, m, lm, rfl⟩ := ((t.2.2 b).2.2 i).mp x; obtain ⟨_, n, ln, rfl⟩ := ((t.2.2 b').2.2 i).mp y
    cases one_place lm ln; rfl
  · -- Each step up is a step in the scene.
    have step : ∀ {x b}, (∃ sp, (asMeant K a o).where_ s w p x = some sp ∧ sp.box = some b) → In K o (scene a (asMeant K a o) s (held a me l) p) x b := fun ⟨sp, e, bx⟩ => by
      obtain ⟨_, m, lm, rfl⟩ := (t.2.1 _ _).mp e; exact .here _ m _ lm bx
    have all : ∀ {x b}, Relation.TransGen (fun x b => ∃ sp, (asMeant K a o).where_ s w p x = some sp ∧ sp.box = some b) x b → In K o (scene a (asMeant K a o) s (held a me l) p) x b := fun t => by
      induction t with | single h => exact step h | tail _ h ih => exact ih.trans (step h)
    exact never_inside (all t')
/-- One thing stands before another on a page only if its putting comes first. -/
theorem on_page {c : Scene} {b : Option Id} {l : List Id} (page : Page K o c b l) {x y : Id} {mx my : Putting} (lx : Lies K o c x mx) (ly : Lies K o c y my)
    (sub : [x, y].Sublist l) : FirstP o c mx my := by
  have := page.2.1.sublist sub
  simp only [List.pairwise_cons, List.mem_cons, List.not_mem_nil, or_false, forall_eq] at this
  obtain ⟨m, n, lm, ln, f⟩ := this.1; cases one_place lx lm; cases one_place ly ln; exact f
theorem FirstP.before {c : Scene} (real : c.Real) {m n : Putting} {q r : o.Place} (f : FirstP o c m n) (pq : PlaceOf o c m.at_ q) (pr : PlaceOf o c n.at_ r) : o.before q r := by
  rcases f with ⟨_, _, a, b, l⟩ | ⟨_, b⟩ | ⟨a, _⟩
  · cases place_one real a pq; cases place_one real b pr; exact l
  · exact absurd pr (b r)
  · exact absurd pq (a q)
/-- A thing lies where some putting put it, unless that would have gone round in a circle and it is at the top. -/
theorem lies_put {c : Scene} (real : c.Real) {i : Id} {m : Putting} (x : Lies K o c i m) : ∃ r n e s0, c.there r ∧ r.effects[n]? = some e ∧ m.at_ = ⟨r.name, n⟩ ∧ e.does.spot = some s0 ∧
    m.line = r.line ∧ (m.spot = s0 ∨ m.spot = {}) := by
  obtain ⟨l, t⟩ := in_turn (K := K) real
  obtain ⟨m0, pm, _, lv⟩ := tree_mem _ ((lies_iff t).mp x)
  obtain ⟨r, n, e, hr, get, a0, p⟩ := puts_of ((t.2 m0).mp (List.mem_filter.mp pm).1)
  have : ∃ s0, e.does.spot = some s0 ∧ m0.spot = s0 ∧ m0.line = r.line := by
    cases hd : e.does with
    | make k s l => simp only [puttingOf, hd, Option.some.injEq] at p; subst p; exact ⟨s, rfl, rfl, rfl⟩
    | bring b s => simp only [puttingOf, hd, Option.some.injEq] at p; subst p; exact ⟨s, rfl, rfl, rfl⟩
    | put i s => simp only [puttingOf, hd, Option.some.injEq] at p; subst p; exact ⟨s, rfl, rfl, rfl⟩
    | _ => simp [puttingOf, hd] at p
  obtain ⟨s0, sp, e0, ln⟩ := this
  rcases lv with rfl | rfl
  · exact ⟨r, n, e, s0, hr, get, a0, sp, ln, .inl e0⟩
  · exact ⟨r, n, e, s0, hr, get, a0, sp, ln, .inr rfl⟩
theorem lines_SEQ_2 (law : o.Lawful) : SEQ_2 K a o (asMeant K a o) := by
  intro me l w p b x y mx my below h s c cl one rd lx ly hang ⟨q, pq⟩
  have e : c = sceneOf a h p := scene_is me cl p
  have real : c.Real := e ▸ real_of one p
  have page := (lines_TYPE_3 (K := K) (a := a) law me l w p cl one rd).2.2 b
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
/-- The way to a place, and what was followed on it. -/
theorem place_way {c : Scene} {m : Id} {q : o.Place} (x : PlaceOf o c m q) :
    ∃ l, o.way l = q ∧ ∀ a t n, a ++ [.timed t n] <+: l → (n = m ∨ Followed c m n) ∧ States c n t ∧ PlaceOf o c n (o.way (a ++ [.timed t n])) := by
  have timed : ∀ {r : Record} {s : Spot} {b : Bool} {i n : Id} {t : Day}, stepOf r s b i = .timed t n → (∃ z, s.slot = .dated z) ∧ t = r.day.getD 0 ∧ n = i := fun {r s b i n t} h => by
    unfold stepOf at h; split at h
    · cases h; exact ⟨⟨_, ‹_›⟩, rfl, rfl⟩
    · cases h
  induction x with
  | first r n e s below is does at_ slot =>
    refine ⟨[stepOf r s below ⟨r.name, n⟩], rfl, fun a t k pre => ?_⟩
    rcases List.prefix_concat_iff (l₂ := []) |>.mp pre with h | h
    · have ⟨e1, e2⟩ := List.append_inj' h rfl; subst e1
      have e2 := List.singleton_inj.mp e2
      obtain ⟨⟨z, sz⟩, rfl, rfl⟩ := timed e2.symm
      refine ⟨.inl rfl, ⟨r, e, s, z, is, rfl, does, at_, sz, rfl⟩, ?_⟩
      have := PlaceOf.first (o := o) r n e s below is does at_ slot; rwa [← e2] at this
    · exact absurd (List.prefix_nil.mp h) (by simp)
  | next r n e s below m q is does at_ slot one ih =>
    obtain ⟨l, rfl, all⟩ := ih
    refine ⟨l ++ [stepOf r s below ⟨r.name, n⟩], way_more .., fun a t k pre => ?_⟩
    rcases List.prefix_concat_iff.mp pre with h | h
    · have ⟨e1, e2⟩ := List.append_inj' h rfl; subst e1
      have e2 := List.singleton_inj.mp e2
      obtain ⟨⟨z, sz⟩, rfl, rfl⟩ := timed e2.symm
      refine ⟨.inl rfl, ⟨r, e, s, z, is, rfl, does, at_, sz, rfl⟩, ?_⟩
      have := PlaceOf.next (o := o) r n e s below m _ is does at_ slot one; rwa [← e2, ← way_more] at this
    · have ⟨f, st, pl⟩ := all a t k h
      exact ⟨.inr (f.elim (fun e' => e' ▸ .one r n e s below m is does at_ slot) (.more r n e s below m k is does at_ slot)), st, pl⟩
theorem lines_SEQ_8 (law : o.Lawful) : SEQ_8 K a o (asMeant K a o) := by
  intro me l w p b x y mx my z z' d e' h s c cl one rd lx ly sx sy dx dy lt known excuse sub
  have e : c = sceneOf a h p := scene_is me cl p
  have real : c.Real := e ▸ real_of one p
  have page := (lines_TYPE_3 (K := K) (a := a) law me l w p cl one rd).2.2 b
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
end Ecrdt.One
