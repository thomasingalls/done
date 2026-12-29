import Meets3
import Claims
import Places
import Ranked
import Equals
/-! The pieces put together: one library that keeps all the lines of `Spec` that are kept so far, for the managers of today, one way of giving places, and any kinds of data. Then one
    letter, to see that it does show something, and a library that says nothing, to see that this is not enough. -/
namespace Ecrdt.One

/-- What `Spec` asks for under "kept together". -/
structure Kept (K : Nat → Kind) (a : Deciding) (o : Placing) (L : Library) : Prop where
  merge_14 : MERGE_14 a L
  go_1 : GO_1 a L
  rights_9 : RIGHTS_9 a L
  merge_12 : MERGE_12 L
  merge_2 : MERGE_2 a L
  merge_13 : MERGE_13 L
  app_6 : APP_6 a L
  cost_5 : COST_5 a L
  cost_8 : COST_8 a L
  forget_25 : FORGET_25 a L
  know_6 : KNOW_6 a L
  know_7 : KNOW_7 a L
  edit_1 : EDIT_1 L
  merge_6 : MERGE_6 L
  claim_3 : CLAIM_3 a L
  evolve_12 : EVOLVE_12 a L
  rights_5 : RIGHTS_5 a L
  rights_2 : RIGHTS_2 a L
  rights_14 : RIGHTS_14 L
  secret_40 : SECRET_40 a L
  go_14 : GO_14 a L
  secret_26 : SECRET_26 a L
  cheat_7 : CHEAT_7 K a o L
  text_1 : TEXT_1 a L
  join_2 : JOIN_2 a L
  join_13 : JOIN_13 a L
  join_12 : JOIN_12 a L
  secret_35 : SECRET_35 a L
  secret_7 : SECRET_7 L
  secret_13 : SECRET_13 K a L
  edit_17 : EDIT_17 a L
  type_3 : TYPE_3 K a o L
  know_8 : KNOW_8 K a o L
  know_4 : KNOW_4 K a L
  edit_10 : EDIT_10 K a L
  type_1 : TYPE_1 K a L
  type_13 : TYPE_13 K a o L
  edit_16 : EDIT_16 K a o L
  tree_1 : TREE_1 a L
  tree_2 : TREE_2 K a o L
  reg_1 : REG_1 K a o L
  seq_2 : SEQ_2 K a o L
  seq_3 : SEQ_3 K a o L
  seq_8 : SEQ_8 K a o L
  mark_2 : MARK_2 K a o L
  move_4 : MOVE_4 a L
  know_19 : KNOW_19 a L
  cheat_1 : CHEAT_1 a L
  forget_5 : FORGET_5 K a o L
  local_3 : LOCAL_3 a L
  local_2 : LOCAL_2 L
  cost_18 : COST_18 L
  go_7 : GO_7 L
/-- **These lines do not contradict each other**, whoever decides, whatever the kinds of data choose, and however places are ordered. -/
theorem together {K : Nat → Kind} {a : Deciding} {o : Placing} (law : a.Lawful) (order : o.Lawful) : Kept K a o (asMeant K a o) where
  merge_14 := lines_MERGE_14
  go_1 := lines_GO_1 law
  rights_9 := lines_RIGHTS_9 law
  merge_12 := lines_MERGE_12 law
  merge_2 := lines_MERGE_2 law
  merge_13 := lines_MERGE_13 law
  app_6 := lines_APP_6
  cost_5 := lines_COST_5
  cost_8 := lines_COST_8
  forget_25 := lines_FORGET_25 law
  know_6 := lines_KNOW_6
  know_7 := lines_KNOW_7 law
  edit_1 := lines_EDIT_1 law
  merge_6 := lines_MERGE_6 law
  claim_3 := lines_CLAIM_3 law
  evolve_12 := lines_EVOLVE_12
  rights_5 := lines_RIGHTS_5
  rights_2 := lines_RIGHTS_2 law
  rights_14 := lines_RIGHTS_14 law
  secret_40 := lines_SECRET_40
  go_14 := lines_GO_14
  secret_26 := lines_SECRET_26
  cheat_7 := lines_CHEAT_7
  text_1 := lines_TEXT_1 law
  join_2 := lines_JOIN_2 law
  join_13 := lines_JOIN_13 law
  join_12 := lines_JOIN_12 law
  secret_35 := lines_SECRET_35
  secret_7 := lines_SECRET_7 law
  secret_13 := lines_SECRET_13
  edit_17 := lines_EDIT_17 law
  type_3 := lines_TYPE_3 order
  know_8 := lines_KNOW_8
  know_4 := lines_KNOW_4
  edit_10 := lines_EDIT_10 order
  type_1 := lines_TYPE_1 order
  type_13 := lines_TYPE_13 order
  edit_16 := lines_EDIT_16 order
  tree_1 := lines_TREE_1 order
  tree_2 := lines_TREE_2 order
  reg_1 := lines_REG_1
  seq_2 := lines_SEQ_2 order
  seq_3 := lines_SEQ_3 order
  seq_8 := lines_SEQ_8 order
  mark_2 := lines_MARK_2
  move_4 := lines_MOVE_4 order
  know_19 := lines_KNOW_19
  cheat_1 := lines_CHEAT_1
  forget_5 := lines_FORGET_5 law
  local_3 := lines_LOCAL_3 law
  local_2 := lines_LOCAL_2 law
  cost_18 := lines_COST_18
  go_7 := lines_GO_7
/-- With the managers of today, for whatever kinds of data. No verdict depends on these (`TYPE_18`), a ban on a label holds (`SET_2`), a clearing covers only what was put there without knowing of it (`TYPE_12`), nobody brings into view what they could not have read
    (`SECRET_12`), and whoever may only add things takes nothing away (`RIGHTS_1`). -/
theorem one_library (K : Nat → Kind) : (∃ L, Kept K ranked ways L) ∧ TYPE_18 (fun K => asMeant K ranked ways) ∧ SET_2 K ways ∧ TYPE_12 K ways ∧ SECRET_12 K ways ∧ RIGHTS_1 K ways :=
  ⟨⟨_, together ranked_lawful ways_lawful⟩, lines_TYPE_18 ranked_lawful, lines_SET_2, lines_TYPE_12, lines_SECRET_12, lines_RIGHTS_1⟩

/-- And with managers in ranks where each right is given and ended by itself. So somebody can add things and change nothing, or decide about claims and not manage. -/
theorem with_each (K : Nat → Kind) : ∃ L, Kept K (ranks .each) ways L := ⟨_, together (ranks_lawful _) ways_lawful⟩

/-- And with managers who are all equal (`../equal`), whoever they are at first, whichever parts have managers of their own, however many of them it takes, and whether or not somebody owns the document. There an edit can decide a quarrel. So nothing above leans
    on ranks. -/
theorem with_equals (K : Nat → Kind) (c : Equals.Choice) : ∃ L, Kept K (Equals.equal c) ways L := ⟨_, together (Equals.equal_lawful c) ways_lawful⟩

/-! ## It does show something -/

/-- The founder types one letter. -/
def letter : Record := { name := 1, who := 0, body := .does [{ does := .make 0 {} [5] }] }
theorem alone {x : Record} (h : Here [.record letter] x) : x = letter := by have := h.1; simp at this; exact this
theorem nothing_said {p : Part} {s : Record} : ¬ (stage ranked [.record letter] p).says s := fun ⟨⟨x, ⟨w, e⟩, _⟩, _⟩ => by rw [alone x] at e; cases e
theorem letter_good : Good (stage ranked [.record letter] 1) letter := by
  have made : letter.WellMade := ⟨rfl, (fun ⟨_, e⟩ => by cases e), (fun e m b s d => by cases List.mem_singleton.mp m; cases d), fun _ => ⟨rfl, rfl, rfl⟩⟩
  have may : ∀ x, (stage ranked [.record letter] 1).may letter x := fun x => ⟨rfl, by cases x <;> first | exact .inl rfl | rfl⟩
  have ids : letter.ids = [] := rfl
  refine .fit letter made ⟨fun x _ => may x, fun g => ?_, fun t e => by cases e⟩ (fun ⟨_, _, _, i, _⟩ => by simp at i) (fun i m => by rw [ids] at m; cases m) (.zero _ rfl rfl)
    (fun _ => letter) (fun n m => by cases m) fun n m => by cases m
  cases g with
  | untrue =>
    rintro (⟨i, m, _⟩ | r | ⟨i, m, _⟩ | ⟨f, m, c, i, d, _⟩ | ⟨e, _⟩)
    · cases m
    · cases r with | start _ _ nz => exact nz rfl | jump _ _ e => cases e | on _ _ e => cases e
    · rw [ids] at m; cases m
    · cases List.mem_singleton.mp m; cases d
    · cases e
  | right => exact fun ⟨x, _, o⟩ => o.2.2 (may x).2
  | bound =>
    rintro (le | ⟨l, nd, len, all⟩)
    · exact absurd le (by decide)
    · cases l with
      | nil => exact absurd len (by decide)
      | cons x l =>
        obtain ⟨t, _, _, _, h⟩ := all x (.head _)
        cases alone t.1
        rcases h with h | ⟨_, h⟩ <;> exact absurd h (by decide)
  | late => exact fun ⟨_, _, _, c, _⟩ => nothing_said c
  | closed =>
    rintro (⟨_, all⟩ | ⟨e, _⟩)
    · exact nothing_said (all _ (.head _)).2.2.2.1.choose_spec.1.1
    · cases e
  | claim => exact fun ⟨_, e, _⟩ => by cases e
theorem letter_ground : Grounded [.record letter] := ⟨id, fun r h n m => by rw [alone h] at m; cases m⟩
/-- Whatever library keeps these lines has it on the founder's page. -/
theorem letter_shows {K : Nat → Kind} {L : Library} (k : Kept K ranked ways L) (me : Owner) : (⟨1, 0⟩ : Id) ∈ L.page (L.on me [.record letter]) 0 1 none := by
  have cl := calm_bundle me [.record letter]
  have ev := evidence_bundle (a := ranked) me [.record letter]
  have st : stage ranked (held ranked me [Library.bundle me [.record letter]]) 1 = stage ranked [.record letter] 1 := stage_eq ranked_lawful (ev.agree 1)
  have here : ∀ r, Here (held ranked me [Library.bundle me [.record letter]]) r → r = letter := fun r x => alone ⟨(ev _).mp x.1, x.2⟩
  have it : Here (held ranked me [Library.bundle me [.record letter]]) letter := ⟨(ev _).mpr (.head _), rfl⟩
  have one : OneName (held ranked me [Library.bundle me [.record letter]]) := fun a b x y _ => (here a x).trans (here b y).symm
  have ground : Grounded (held ranked me [Library.bundle me [.record letter]]) := ⟨id, fun r h n m => by rw [here r h] at m; cases m⟩
  have ac : Acc L (L.run me [Library.bundle me [.record letter]]) letter := (k.merge_14 me _ letter cl it (fun ⟨_, e⟩ => by cases e)).2.2.2 ground
    (fun y u => by have : y = letter := by cases u with | self => rfl | more _ _ _ is _ => exact here y is.1
                   rw [this]; rfl) (by rw [show letter.part = 1 from rfl, st]; exact letter_good)
  have rd : Reads ranked (held ranked me [Library.bundle me [.record letter]]) 0 1 := .inl rfl
  let c := scene ranked L (L.run me [Library.bundle me [.record letter]]) (held ranked me [Library.bundle me [.record letter]]) 1
  have eff : ∀ (n : Nat) (e : Effect), letter.effects[n]? = some e → e = { does := .make 0 {} [5] } := fun n e m => by
    cases n with | zero => cases m; rfl | succ n => simp [letter, Record.effects] at m
  have did : ∀ {r n e}, Did c r n e → e.does = .make 0 {} [5] := fun {r n e} d => by have g := d.2.2.1; rw [here r d.1.1] at g; rw [eff n e g]
  have shut : ¬ c.shut letter { does := .make 0 {} [5] } := fun s => by obtain ⟨_, _, _, ⟨x, h⟩, _⟩ := s; rw [st] at h; exact nothing_said h.1.1
  have md : ∀ {n}, Made K c n → n = ⟨n.at_, n.at_, {}, 0, [], true⟩ := fun {n} ⟨r, k, e, a, li, sa, fi, d⟩ => by
    obtain ⟨na, ni, ns, nl, nw, nf⟩ := n; dsimp only at a li sa fi d ⊢
    have ⟨hr, get⟩ : c.there r ∧ r.effects[k]? = some e := by rcases d with ⟨_, _, _, _, h | h⟩ | ⟨_, _, _, _, h⟩ <;> first | exact ⟨h.1, h.2.2.1⟩ | exact ⟨h.1, h.2.1⟩
    cases here r hr.1; cases eff k e get
    rcases d with ⟨_, _, d, it, _⟩ | ⟨_, d, _⟩ <;> cases d
    rw [it, a, li, sa, fi]; rfl
  have mk : Makes K c ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ := ⟨⟨letter, 0, _, rfl, rfl, rfl, rfl, .inl ⟨0, [5], rfl, rfl, .inl ⟨⟨it, rfl⟩, ⟨⟨it, rfl⟩, ac⟩, rfl, shut⟩⟩⟩, fun n hn e =>
    .inl ((md hn).trans (by rw [show n.at_ = ⟨1, 0⟩ from (congrArg Putting.item (md hn)).symm.trans e]))⟩
  have clean : ∀ r n e x, Did c r n e → e.does ≠ .hide x ∧ e.does ≠ .erase x := fun r n e x d => by rw [did d]; exact ⟨nofun, nofun⟩
  have real : c.Real := real_of_scene one
  have loose : ∀ (q : Scene) i m, q.there = c.there → Lies K ways q i m → m.spot.slot = .loose := fun q i m e l => by
    obtain ⟨r, n, f, s0, hr, get, _, sp, _, lv⟩ := lies_put (o := ways) (K := K) (c := q) ⟨e ▸ real.few, fun a b x y => real.own a b (e ▸ x) (e ▸ y)⟩ l
    rcases lv with e' | e' <;> rw [e']
    rw [e] at hr; cases here r hr.1; rw [eff n f get] at sp; cases sp; rfl
  have fresh : ∀ u i, ¬ Passed K ways c u i := fun u i h => by
    rcases h with ⟨_, m, _, _, l, _, _, s, _⟩ | ⟨_, m, _, _, l, _, _, s, _⟩
    · rw [loose c u m rfl l] at s; cases s
    · rw [loose (c.readers u) u m rfl l] at s; cases s
  have boxes : ∀ m b, Makes K c m → m.spot.box = some b → ∃ n, Makes K c n ∧ n.item = b := fun m b h bx => by rw [md h.1] at bx; cases bx
  have shows := k.type_3 me _ 0 1 cl one rd
  have pres := (k.tree_2 me _ 0 1 cl one rd clean fresh boxes _ mk)
  have ov := (shows.1 ⟨1, 0⟩).mp pres
  refine ((shows.2.2 none).2.2 ⟨1, 0⟩).mpr ⟨ov, ov.1.1.1.choose, ov.1.1.1.choose_spec, ?_⟩
  obtain ⟨r, n, e, s0, hr, get, _, sp, _, lv⟩ := lies_put real ov.1.1.1.choose_spec
  rcases lv with e' | e' <;> rw [e']
  rw [here r hr.1] at get; rw [eff n e get] at sp; cases sp; rfl
where
  real_of_scene {L : Library} {s : L.State} {h : List Fact} (one : OneName h) : (scene ranked L s h 1).Real :=
    ⟨⟨h.filterMap fun | .record r => some r | _ => none, fun _ x => List.mem_filterMap.mpr ⟨_, x.1.1, rfl⟩⟩, fun r s x y e => one r s x.1 y.1 e⟩

/-! ## And saying nothing is not enough -/

/-- It says of everything that it cannot tell yet, and shows nothing. Many promises of the kind "never" are kept by that. -/
noncomputable def silent (K : Nat → Kind) : Library := { asMeant K ranked ways with verdict := fun _ _ => .waiting .missing, page := fun _ _ _ _ => [], look := fun _ _ _ _ => .waiting }
theorem not_silent (K : Nat → Kind) : ¬ Kept K ranked ways (silent K) := fun k => nomatch (show (⟨1, 0⟩ : Id) ∈ ([] : List Id) from letter_shows k ⟨0, 0, 0⟩)
#print axioms one_library
#print axioms not_silent
#print axioms with_equals
end Ecrdt.One
