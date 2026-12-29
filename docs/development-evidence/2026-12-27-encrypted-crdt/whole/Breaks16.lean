import Breaks15
/-! **Bad libraries for the rest of the first layer** (`Layer1`): reasons, damage, conditions, claims that wait, gaps, faults of one's own and of others, contradictions, and reading. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing}

/-! ## What is needed for all of them -/

/-- Nothing speaks against an act that needs nothing and says nothing false, as long as nobody said anything against it. -/
theorem not_bad_if {S : Stage} {r : Record} (made : r.WellMade) (needs : r.needs = []) (whole : r.whole = false) (lost : ∀ c, r.claims = some c → ¬ Lost S r c) (undoes : r.undoes = false)
    (lifts : ∀ e ∈ r.effects, ∀ c i, e.does ≠ .lift c i) (out : ∀ x, ¬ S.out r x) (late : ¬ Behind S r) (off : ∀ e, ¬ ShutOff S r e) (over : ¬ Over S r) (flat : ¬ Raised S r) (ids : r.ids = []) (follows : r.follows = []) : ¬ Bad S r := fun bd => by
  cases bd with
  | unmade _ no => exact no made
  | rests _ _ _ need => rw [needs] at need; cases need
  | ground _ g _ is =>
    cases g with
    | untrue =>
      rcases is with ⟨i, mi, _⟩ | rs | ⟨i, mi, _⟩ | ⟨g, mg, c, i, d, _⟩ | ⟨u, _⟩
      · rw [follows] at mi; cases mi
      · exact flat rs
      · rw [ids] at mi; cases mi
      · exact lifts g mg c i d
      · rw [undoes] at u; cases u
    | right => obtain ⟨x, _, ou⟩ := is; exact out x ou
    | late => exact late is
    | bound => exact over is
    | closed =>
      rcases is with ⟨ne, all⟩ | ⟨w, _⟩
      · obtain ⟨e, me⟩ := List.exists_mem_of_ne_nil _ ne; exact off e (all e me)
      · rw [whole] at w; cases w
    | claim => obtain ⟨c, e, l⟩ := is; exact lost c e l
theorem typed_under {S : Stage} {y : Record} (u : Under S typed y) : y = typed := by induction u with | self => rfl | more _ _ _ _ m ih => rw [ih] at m; cases m
theorem typed_climbs {S : Stage} {y : Record} (u : Climbs S typed y) : y = typed := by induction u with | self => rfl | up _ _ _ _ m ih => rw [ih] at m; cases m
/-- An act that brings nothing and has another name has nothing to do with a typed letter. Nor has any word about something else than an amount. -/
theorem typed_apart {S : Stage} {x : Record} (n : x.name ≠ 1) (nb : ∀ e ∈ x.effects, ∀ b s, e.does ≠ .bring b s) : Apart S typed x where
  taken y c _ _ u e := by rw [typed_under u] at e; cases e
  terms y c _ _ _ _ _ u e := by rw [typed_under u] at e; cases e
  unnamed y u := ⟨by rw [typed_under u]; exact fun h => h.elim n fun h => (nomatch h), fun k e b s g d => (nb e (List.mem_of_getElem? g) b s d).elim⟩
  climbs y z u c e := by rw [typed_under u] at c; rw [typed_climbs c] at e; cases e
/-- A typed letter, in a small world with nothing against it, counts. -/
theorem typed_counts (law : a.Lawful) (b : Begins a) {h : List Fact} (st : Still h) (few : h.length < 1000) (one : OneName h) (gr : Grounded h) (free : ∀ s, Here h s → s.only = []) (nn : ∀ q x ns, .newer q x ns ∉ h)
    (says : ∀ s, (stage a h 1).says s → (∀ q l, s.body ≠ .says (.settle q l)) ∧ ∀ b' hs l, s.body ≠ .says (.close b' hs l)) (x : Here h typed) : Good (stage a h 1) typed ∧ right_ a h 1 typed = .accepted := by
  have g := typed_good law b st few one (fun ⟨_, _, _, i, _⟩ => nn _ _ _ i) (fun ⟨s, _, _, c, bd, _⟩ => (says s c).1 _ _ bd) fun _ ⟨_, _, _, ⟨c, s⟩, _⟩ => by obtain ⟨_, _, _, bd, _⟩ := s.1.2.2; exact (says c s.1.1).2 _ _ _ bd
  exact ⟨g, good_right (r := typed) gr free x g⟩
/-- Two records, and what is true of both. -/
theorem two_ground {x y : Record} (hx : ∀ n ∈ x.names ++ x.under ++ x.heard, Nat.lt n x.name) (hy : ∀ n ∈ y.names ++ y.under ++ y.heard, Nat.lt n y.name) : Grounded [.record x, .record y] := ⟨id, fun r h => by
  have := h.1; simp at this; rcases this with rfl | rfl
  · exact hx
  · exact hy⟩
theorem two_here {x y s : Record} (h : Here [.record x, .record y] s) : s = x ∨ s = y := by have := h.1; simpa using this
theorem two_one {x y : Record} (n : x.name ≠ y.name) : OneName [.record x, .record y] := fun s t hs ht e => by
  rcases two_here hs with rfl | rfl <;> rcases two_here ht with rfl | rfl
  · rfl
  · exact absurd e n
  · exact absurd e.symm n
  · rfl

/-! ## Damage -/

/-- **It never forgets that something broken came**, also when the whole message is there. -/
noncomputable def remembersDamage (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := meantBut K a o { meant K a o with puzzled := fun s _ => (has_ a s).any fun | .junk _ => true | _ => false }
theorem remembersDamage_breaks_KNOW_3 : ¬ KNOW_3 a (remembersDamage K a o) := fun line => by
  have e := (line.2.1 mine [] [] { to := [0], facts := [.junk 1] } (fun _ m => (List.not_mem_nil m).elim) fun f m => ⟨1, List.mem_singleton.mp m⟩).puzzled
  have e : ((has_ a ((asMeant K a o).run mine [.comes { to := [0], facts := [.junk 1] }])).any fun | .junk _ => true | _ => false) = ((has_ a ((asMeant K a o).run mine [])).any fun | .junk _ => true | _ => false) := congrFun e 1
  rw [ran, ran] at e
  have yes : ((has_ a (mine, [.comes { to := [0], facts := [.junk 1] }])).any fun | .junk _ => true | _ => false) = true := List.any_eq_true.mpr ⟨.junk 1, (got_same (a := a) [.junk 1] _).mpr (.head _), rfl⟩
  rw [yes] at e; cases e
theorem remembersDamage_keeps (law : a.Lawful) (order : o.Lawful) : KeepsBut K a o (comparing ++ notYet) (remembersDamage K a o) := fun x hx => by
  have e := asMeant_line (K := K) law order x fun m => hx (List.mem_append_right _ m)
  cases x <;> first | exact absurd (by decide) hx | exact e

/-! ## One reason for everything

    "Refused, something is wrong with it", says the library, whatever it was. **An application can show nothing else**, and Bob never hears that he has to ask for a right. -/
def Faulty (a : Deciding) (h : List Fact) (p : Part) (r : Record) : Prop := ¬ r.isWord ∧ Bad (stage a h p) r
noncomputable abbrev vague (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := judges K a o (saying (Faulty a) (.refused .form) a)
theorem vague_breaks_KNOW_5 (law : a.Lawful) : ¬ KNOW_5 a (vague K a o) := fun line => by
  have nw : ∀ s, Here badNote s → ¬ s.isWord := fun s x ⟨_, w⟩ => by rw [badNote_here x] at w; cases w
  have act : ¬ falseNote.isWord := fun ⟨_, e⟩ => nomatch e
  have := ((line mine (got badNote) falseNote (got_calm _)).1 ((got_here _).mpr ⟨.head _, rfl⟩)).1 act
  have lo : Local (saying (Faulty a) (.refused .form) a) := saying_local law fun g => by unfold Faulty; rw [stage_eq law g]
  rw [show (vague K a o).verdict ((vague K a o).run mine (got badNote)) falseNote = _ from got_verdict _ lo.evidence falseNote, saying_yes ⟨act, badNote_bad law nw⟩] at this
  exact this ⟨rfl, act, (fun e m b s d => by cases List.mem_singleton.mp m; cases d), fun _ => ⟨rfl, rfl, rfl⟩⟩
theorem vague_keeps (law : a.Lawful) (order : o.Lawful) : let L := vague K a o; Shows K a o L ∧ Steady K a o L ∧ ByPart a L ∧ COST_5 a L ∧ COST_8 a L ∧ CLAIM_3 a L ∧ FORGET_25 a L ∧ KNOW_7 a L ∧ RIGHTS_5 a L ∧ MOVE_4 a L ∧ Exact K a o L := by
  have lo : Local (saying (Faulty a) (.refused .form) a) := saying_local law fun g => by unfold Faulty; rw [stage_eq law g]
  -- It says yes where that is right, and no where that is right. Only the reason is another.
  have yes : ∀ h p r, saying (Faulty a) (.refused .form) a h p r = .accepted ↔ right_ a h p r = .accepted := fun h p r => by
    by_cases w : Faulty a h p r
    · rw [saying_yes w, show right_ a h p r = _ from answer_bad w.1 w.2]; exact ⟨nofun, nofun⟩
    · rw [saying_no w]
  have no : ∀ h p r, (saying (Faulty a) (.refused .form) a h p r).isRefused = true ↔ (right_ a h p r).isRefused = true := fun h p r => by
    by_cases w : Faulty a h p r
    · rw [saying_yes w, show right_ a h p r = _ from answer_bad w.1 w.2]; exact .rfl
    · rw [saying_no w]
  have good : ∀ h p r, Good (stage a h p) r → saying (Faulty a) (.refused .form) a h p r = right_ a h p r := fun h p r g => saying_no fun w => not_both w.2 g
  have up : ∀ h p r, At h p r → r.WellMade → Listed (stage a h p) r → saying (Faulty a) (.refused .form) a h p r = .accepted := fun h p r x m li => (yes h p r).mpr (right_listed x m li)
  refine ⟨shows_ law order, steady_ law lo.evidence, by_part law lo, over_COST_5 (fun h p r _ act nl ov => (no h p r).mpr (right_over act nl ov)) (saying_bound nofun), over_COST_8 fun h p r _ _ _ => (yes h p r).mp,
    over_CLAIM_3 law (fun h p r _ _ => (yes h p r).mp) fun h p r _ _ e => ?_, over_FORGET_25 law up fun h p r _ m be nl => (no h p r).mpr (bad_ref m.acts (.ground r .late nl be)),
    over_KNOW_7 law up (same_words fun _ _ _ w => w.1), over_RIGHTS_5 fun h p r _ _ => yes h p r, over_MOVE_4 order fun h p r _ act e => .inr (right_made act ((yes h p r).mp e)), ?_⟩
  · by_cases w : Faulty a h p r
    · rw [saying_yes w] at e; cases e
    · rwa [saying_no w] at e
  · refine ⟨over_MERGE_14 fun h p r x act => ?_, over_GO_1 law lo.evidence fun h r x _ _ _ _ _ _ _ old => ?_, over_RIGHTS_9 law lo.evidence fun h r x _ _ _ _ _ _ _ old => ?_, over_APP_6 fun h p r f => good h p r f.2.2, over_EVOLVE_12 fun h p r _ act => ?_,
      over_EDIT_16 order (fun h p r _ act ac => right_made act ((yes h p r).mp ac)) fun h p r x act ac nl n m => ?_⟩
    · have ⟨u1, u2, u3, u4⟩ := right_MERGE_14 (a := a) x act
      refine ⟨fun e => u1 ((yes h p r).mp e), fun bd => (no h p r).mpr (u2 bd), fun e => (u3 ((no h p r).mp e)).imp id fun q => ⟨q.1, ?_⟩, fun g f gd => (yes h p r).mpr (u4 g f gd)⟩
      rw [good h p r q.1]; exact q.2
    · exact ⟨(yes _ _ _).trans (old.1.trans (yes _ _ _).symm), (no _ _ _).trans (old.2.trans (no _ _ _).symm)⟩
    · exact ⟨(yes _ _ _).trans (old.1.trans (yes _ _ _).symm), (no _ _ _).trans (old.2.trans (no _ _ _).symm)⟩
    · by_cases w : Faulty a h p r
      · rw [saying_yes w, show right_ a h p r = _ from answer_bad w.1 w.2]; exact ⟨nofun, nofun⟩
      · rw [saying_no w]
    · obtain ⟨y, y1, y2, _, y4⟩ := right_needs x act ((yes h p r).mp ac) nl n m; exact ⟨y, y1, y2, (yes h p y).mpr y4⟩
end Ecrdt.One
