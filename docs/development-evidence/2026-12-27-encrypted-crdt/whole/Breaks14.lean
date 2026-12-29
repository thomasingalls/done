import Breaks13
/-! **What `asMeant` itself does not do**, an act that counts without what it needs, and bad libraries that write. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing}

/-! ## An act counts although what it needs was refused

    Alice sells what was delivered this morning. The delivery is refused, and **the sale counts all the same**. -/
def Hasty (S : Stage) (r : Record) : Prop := r.WellMade ∧ ¬ Listed S r ∧ r.needs ≠ [] ∧ Good S { r with needs := [] }
noncomputable abbrev hasty (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := judges K a o (saying (fun h p => Hasty (stage a h p)) .accepted a)
def base3 : Record := { typed with name := 3, line := 7 }
def rests : Record := { name := 4, who := 0, needs := [3], body := .does [{ does := .put ⟨1, 0⟩ { slot := .under 7 } }] }
def Hasty.world : List Fact := [.record typed, .record base3, .record rests]
theorem Hasty.here {s : Record} (x : Here world s) : s = typed ∨ s = base3 ∨ s = rests := by have := x.1; simpa [world] using this
theorem hasty_breaks_EDIT_16 (law : a.Lawful) (b : Begins a) : ¬ EDIT_16 K a o (hasty K a o) := fun line => by
  have nw : ∀ s, Here Hasty.world s → ¬ s.isWord := fun s x ⟨_, w⟩ => by rcases Hasty.here x with rfl | rfl | rfl <;> cases w
  have nn : ∀ q x ns, .newer q x ns ∉ Hasty.world := fun q x ns i => by simp [Hasty.world] at i
  have own : OneName Hasty.world := fun x y hx hy e => by rcases Hasty.here hx with rfl | rfl | rfl <;> rcases Hasty.here hy with rfl | rfl | rfl <;> first | rfl | exact nomatch e
  have st : Still Hasty.world := fun s w x e => (nw s x ⟨w, e⟩).elim
  have silent : ∀ {q s}, ¬ (stage a Hasty.world q).says s := fun c => nw _ (law.here c.1).1 (law.here c.1).2
  have h1 : Here Hasty.world typed := ⟨.head _, rfl⟩
  have h3 : Here Hasty.world base3 := ⟨.tail _ (.head _), rfl⟩
  have h4 : Here Hasty.world rests := ⟨.tail _ (.tail _ (.head _)), rfl⟩
  have gr : Grounded Hasty.world := ⟨id, fun r x n m => by
    rcases Hasty.here x with rfl | rfl | rfl
    · cases m
    · cases m
    · rcases (by simpa using (show n ∈ [3, 1] from m) : n = 3 ∨ n = 1) with rfl | rfl
      · exact (by decide : (3 : Nat) < 4)
      · exact (by decide : (1 : Nat) < 4)⟩
  have g1 := typed_good law b st (by decide) own (fun ⟨_, _, _, i, _⟩ => nn _ _ _ i) (fun ⟨_, _, _, c, _⟩ => silent c) fun _ ⟨_, _, _, ⟨_, s⟩, _⟩ => silent s.1.1
  have ok1 := good_right (r := typed) gr (fun s x => by rcases Hasty.here x with rfl | rfl | rfl <;> rfl) h1 g1
  have g4 := names_good law b nw nn (by decide) own (n := typed) (r := { rests with needs := [] }) ⟨h1, rfl⟩ rfl rfl
    ⟨⟨rfl, (fun ⟨_, e⟩ => nomatch e), (fun e m b s d => by cases List.mem_singleton.mp m; cases d), fun _ => ⟨rfl, rfl, rfl⟩⟩, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩ (fun e m c i d => by cases List.mem_singleton.mp m; cases d)
    (fun i m => List.mem_singleton.mp (show i ∈ [⟨1, 0⟩] from m)) rfl
  have lo := (saying_stage law Hasty .accepted).evidence
  have j1 : Acc (hasty K a o) ((hasty K a o).run mine (got Hasty.world)) typed := by unfold Acc; rw [got_verdict _ lo, saying_no fun w => w.2.2.1 rfl]; exact ok1
  have j4 : Acc (hasty K a o) ((hasty K a o).run mine (got Hasty.world)) rests := by unfold Acc; rw [got_verdict _ lo]; exact saying_yes ⟨⟨rfl, nw _ h4, (fun e m b s d => by cases List.mem_singleton.mp m; cases d), fun ⟨e, m, h⟩ => by cases List.mem_singleton.mp m; rcases h with ⟨_, h⟩ | h <;> cases h⟩, fun ⟨_, _, _, c, _⟩ => silent c, by decide, g4⟩
  have j3 : ¬ Acc (hasty K a o) ((hasty K a o).run mine (got Hasty.world)) base3 := fun e => by
    unfold Acc at e; rw [got_verdict _ lo, saying_no fun w => w.2.2.1 rfl] at e
    exact not_both (.ground _ .untrue (fun ⟨_, _, _, c, _⟩ => silent c) (.inr (.inl (.start _ rfl (by decide))))) (answer_yes (nw _ h3) e).1
  let c := scene a (hasty K a o) ((hasty K a o).run mine (got Hasty.world)) (held a mine (got Hasty.world)) 1
  have there : ∀ {r}, c.there r → r = typed ∨ r = base3 ∨ r = rests := fun t => Hasty.here ((got_here _).mp t.1)
  have shut : ∀ {r e}, ¬ c.shut r e := fun ⟨_, _, _, ⟨_, s⟩, _⟩ => by have s := s.1.1; rw [got_stage law] at s; exact silent s
  have eff : ∀ {r : Record} {n : Nat} {e : Effect}, c.there r → r.effects[n]? = some e → n = 0 ∧ ((r = typed ∨ r = base3) ∧ e = { does := .make 0 {} [5] } ∨ r = rests ∧ e = { does := .put ⟨1, 0⟩ { slot := .under 7 } }) := fun {r n e} t g => by
    rcases there t with rfl | rfl | rfl <;> (cases n with | zero => cases g; (first | exact ⟨rfl, .inl ⟨.inl rfl, rfl⟩⟩ | exact ⟨rfl, .inl ⟨.inr rfl, rfl⟩⟩ | exact ⟨rfl, .inr ⟨rfl, rfl⟩⟩) | succ n => cases g)
  have t1 : c.there typed := ⟨(got_here _).mpr h1, rfl⟩
  have t4 : c.there rests := ⟨(got_here _).mpr h4, rfl⟩
  have real : c.Real := ⟨⟨recordsOf (held a mine (got Hasty.world)), fun _ x => mem_records.mpr x.1⟩, fun r s x y e => got_one _ own r s x.1 y.1 e⟩
  have made1 : ∀ {m}, Made K c m → m.item = ⟨1, 0⟩ → m = ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ := fun {m} ⟨r, n, e, a1, l1, s1, f1, d⟩ im => by
    obtain ⟨na, ni, ns, nl, nw, nf⟩ := m; dsimp only at a1 l1 s1 f1 d im
    rcases d with ⟨_, _, d, it, h⟩ | ⟨b', d, _, _, h⟩
    · obtain ⟨rfl, ⟨rfl | rfl, rfl⟩ | ⟨rfl, rfl⟩⟩ := eff (h.elim (·.1) (·.1)) (h.elim (·.2.2.1) (·.2.1))
      · cases d; rw [a1, l1, s1, f1, it]; rfl
      · rw [it] at im; cases im
      · cases d
    · obtain ⟨rfl, ⟨rfl | rfl, rfl⟩ | ⟨rfl, rfl⟩⟩ := eff h.1 h.2.2.1 <;> cases d
  have mk : Makes K c ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ := ⟨⟨typed, 0, _, rfl, rfl, rfl, rfl, .inl ⟨0, [5], rfl, rfl, .inl ⟨t1, ⟨t1, j1⟩, rfl, shut⟩⟩⟩, fun n hn e => .inl (made1 hn e)⟩
  have none_ : ∀ {how d i}, (∀ s, how s ≠ .make 0 {} [5] ∧ how s ≠ .put ⟨1, 0⟩ { slot := .under 7 }) → ¬ Covers K o c how d i := fun ne ⟨r, n, e, s, _, did, d, _⟩ => by
    obtain ⟨rfl, ⟨_, rfl⟩ | ⟨_, rfl⟩⟩ := eff did.1 did.2.2.1
    · exact (ne s).1 d.symm
    · exact (ne s).2 d.symm
  have res := (line mine (got Hasty.world) 0 1 rests 0 ⟨1, 0⟩ { slot := .under 7 } { does := .put ⟨1, 0⟩ { slot := .under 7 } } (got_calm _) (got_one _ own) (b.now (got_still st) 1 .read) ⟨t4, ⟨t4, j4⟩, rfl, shut⟩
    (fun r d x => .inl (by
      have : r.who = 0 := by rcases there x.1 with rfl | rfl | rfl <;> rfl
      show a.now _ r.who 1 .recall; rw [this]; exact b.now (got_still st) 1 .recall)) rfl rfl ⟨_, mk, rfl⟩ (fun ⟨_, r, n, e, s, d, hd, _⟩ => by
        obtain ⟨rfl, ⟨_, rfl⟩ | ⟨_, rfl⟩⟩ := eff d.1 d.2.2.1 <;> cases hd)
    (fun u => no_pass real (fun r n e t g => by obtain ⟨rfl, ⟨_, rfl⟩ | ⟨_, rfl⟩⟩ := eff t g <;> rfl) u _) (fun x px it => ?_)
    (fun d h => none_ (how := .hide) (fun s => ⟨nofun, nofun⟩) h.1) fun d h => none_ (how := .erase) (fun s => ⟨nofun, nofun⟩) h.1).2.2 (by
      rw [show stage a (held a mine (got Hasty.world)) 1 = _ from got_stage law _ 1]; exact fun ⟨_, _, _, c, _⟩ => silent c) 3 (.head _)
  · obtain ⟨x, hx, e, ac⟩ := res
    rcases there hx with rfl | rfl | rfl
    · cases e
    · exact j3 ac
    · cases e
  · rcases px with h | ⟨⟨r, n, e, a1, l1, s1, f1, d, did⟩, _⟩
    · rw [made1 h.1 it]; exact .inr (.inr ⟨rfl, .inl (by decide : (1 : Nat) < 4)⟩)
    · obtain ⟨rfl, ⟨_, rfl⟩ | ⟨rfl, rfl⟩⟩ := eff did.1 did.2.2.1
      · cases d
      · exact .inl a1
theorem hasty_keeps (law : a.Lawful) (order : o.Lawful) : let L := hasty K a o; Shows K a o L ∧ Steady K a o L ∧ ByPart a L ∧ RIGHTS_5 a L ∧ KNOW_7 a L ∧ FORGET_25 a L ∧ COST_5 a L ∧ MOVE_4 a L := by
  have lo := saying_stage law Hasty .accepted
  have up : ∀ h p r, At h p r → r.WellMade → Listed (stage a h p) r → saying (fun h p => Hasty (stage a h p)) .accepted a h p r = .accepted := fun h p r x m li => by
    rw [saying_no fun w => w.2.1 li]; exact right_listed x m li
  have clear : ∀ {S r}, Hasty S r → ¬ Behind S r ∧ ¬ Over S r := fun w => by
    cases w.2.2.2 with
    | settled _ _ l => exact absurd l w.2.1
    | fit _ _ cl => exact ⟨cl.2.1 .late, cl.2.1 .bound⟩
  refine ⟨shows_ law order, steady_ law lo.evidence, by_part law lo, over_RIGHTS_5 fun h p r _ w => ?_, over_KNOW_7 law up (same_words fun _ _ _ w => w.1.acts), over_FORGET_25 law up fun h p r _ m be nl => ?_,
    over_COST_5 (fun h p r x act nl ov => ?_) (saying_bound nofun), over_MOVE_4 order fun h p r _ act e => .inr ?_⟩
  · rw [saying_no fun q => q.1.acts w]
  · rw [saying_no fun w => (clear w).1 be]; exact bad_ref m.acts (.ground r .late nl be)
  · rw [saying_no fun w => (clear w).2 ov]; exact right_over act nl ov
  · by_cases w : Hasty (stage a h p) r
    · exact w.1
    · rw [saying_no w] at e; exact right_made act e

/-! ## What `asMeant` does not do

    It answers "no" to whatever it is asked for, destroys nothing, and works nothing out. **So the library that keeps all the other lines breaks these**, and they are not kept by saying nothing. -/

theorem asMeant_asks_no (s : Owner × List Event) (w : Nat) (q : Request) (d : Name) : (asMeant K a o).ask s w q d = .no .noPermissionYet := rfl
/-- What person 0 needs so as to write in a small world. -/
theorem may_all {h : List Fact} (st : Still h) (b : Begins a) (p : Part) : (∀ x ∈ [Right.read, .add, .change, .recall], a.now (held a mine (got h)) 0 p x) ∧ a.acts (held a mine (got h)) 0 0 ∧
    ∀ w p, 1000 ≤ a.most (held a mine (got h)) w p := ⟨fun x _ => b.now (got_still st) p x, b.acts _ _, b.room (got_still st)⟩
theorem has_room {h : List Fact} (st : Still h) (b : Begins a) (few : h.length < 1000) (w : Who) (p : Part) : HasRoom a (held a mine (got h)) w p := fun rs nd all => by
  have sub : rs.map Fact.record ⊆ h := fun g mg => by obtain ⟨x, mx, rfl⟩ := List.mem_map.mp mg; exact ((got_here h).mp (all x mx).1.1).1
  have nd' : (rs.map Fact.record).Nodup := List.pairwise_map.mpr (nd.imp fun {x y} ne e => ne (by cases e; rfl))
  have := nd'.length_le_of_subset sub
  rw [List.length_map] at this
  exact Nat.lt_of_le_of_lt this (Nat.lt_of_lt_of_le few (b.room (got_still st) w p))
/-- A name that nothing here bears or names. -/
theorem unused {h : List Fact} {d : Name} (all : ∀ r, Here h r → ¬ r.near d) (nn : ∀ q x ns, .newer q x ns ∉ h) : Unused (held a mine (got h)) d :=
  ⟨fun r x => all r ((got_here h).mp x), fun q x ns i => (nn q x ns ((got_same h _).mp i)).elim⟩
theorem none_said {h : List Fact} (law : a.Lawful) (nw : ∀ s, Here h s → ¬ s.isWord) {p : Part} {s : Record} : ¬ (stage a (held a mine (got h)) p).says s := fun c => nw s ((got_here h).mp (law.here c.1).1) (law.here c.1).2
theorem asMeant_breaks_EDIT_15 (law : a.Lawful) (b : Begins a) : ¬ EDIT_15 K a o (asMeant K a o) := fun line => by
  have so : soloActs [.record typed] 1 = true := by decide
  have st := am_still (al_ so).1
  have ⟨mm, ma, _⟩ := may_all st b 1
  have p1 : Put (actsOf [.record typed]) ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ := put_of (r := typed) (n := 0) (by decide) rfl rfl
  obtain ⟨f, h | ⟨_, h, _⟩, _⟩ := line.2 mine (got [.record typed]) 0 (.delete 1 { these := [⟨1, 0⟩] }) 1 9 (got_calm _) (so_one so) mm ma (unused (fun r x => by have := x.1; simp at this; subst this; decide) (al_ so).2.2)
    (has_room st b (by decide) 0 1) (fun y c => (none_said law (fun s x => ((al_ so).2.1 s x).1) c).elim) ⟨rfl, by decide, fun i m => by
      cases List.mem_singleton.mp (show i ∈ [⟨1, 0⟩] from m); exact (any_plain (lines_MERGE_14 (K := K) (o := o)) law b so).shown (by decide) p1⟩
  · cases h
  · cases h
theorem asMeant_breaks_LOCAL_1 (law : a.Lawful) (b : Begins a) : ¬ LOCAL_1 K a o (asMeant K a o) := noRoom_breaks_LOCAL_1 (L := asMeant K a o) law b
theorem asMeant_breaks_LOCAL_22 : ¬ LOCAL_22 a (asMeant K a o) := fun line => by
  have := (line mine [] 0 0 ⟨1, 0⟩ 0 (got written) (fun _ m => (List.not_mem_nil m).elim) (got_calm _) (got_one _ (am_one (by decide : solo written 1 = true))) rfl).1 0 3 2
  have e : (got written).foldl (asMeant K a o).step ((asMeant K a o).step ((asMeant K a o).run mine []) (.asks 0 0 (.forbid ⟨1, 0⟩) 0)) = (mine, .asks 0 0 (.forbid ⟨1, 0⟩) 0 :: got written) := rfl
  rw [e] at this
  have yes : (asMeant K a o).holds (mine, .asks 0 0 (.forbid ⟨1, 0⟩) 0 :: got written) (.content ⟨1, 0⟩ 0 3 2) = true := so_iff.mpr (by
    show _ ∈ held a mine (remembers (.asks 0 0 (.forbid ⟨1, 0⟩) 0 :: got written))
    rw [show remembers (.asks 0 0 (.forbid ⟨1, 0⟩) 0 :: got written) = got written from rfl]; exact (got_same _ _).mpr (.tail _ (.head _)))
  rw [yes] at this; cases this
theorem asMeant_breaks_SUM_1 (law : a.Lawful) (order : o.Lawful) (b : Begins a) : ¬ SUM_1 K a o (asMeant K a o) := fun line => by
  have so : soloActs [.record typed] 1 = true := by decide
  have m14 := lines_MERGE_14 (K := K) (a := a) (o := o)
  have p1 : Put (actsOf [.record typed]) ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ := put_of (r := typed) (n := 0) (by decide) rfl rfl
  obtain ⟨_, _, _, ⟨_, _, _, _, e⟩, _⟩ := line mine (got [.record typed]) 0 1 ⟨1, 0⟩ 0 (got_calm _) (so_one so) (one_thing (fun x y hx hy => so_one so x y hx.1 hy.1) fun r hr e m b s d => by
      have : r = typed := by have := ((got_here [.record typed]).mp hr.1).1; simpa using this
      subst this; cases List.mem_singleton.mp m; cases d) (so_reads b so) (on_view m14 law b (lines_TYPE_3 order) so (by decide) p1)
    ⟨0, typed, 0, _, ((any_plain m14 law b so).there _).mpr (by decide), rfl, .inl ⟨_, _, rfl, rfl, rfl⟩⟩
  cases e
/-- Alice is asked to throw Mallory out with everything. Something of hers has not come. **It says "no"**, and not what has to be fetched. -/
def lackingWorld : List Fact := [.record typed, .record inside, .extract 3 5 1 (.trail ⟨1, 0⟩ [9] [9])]
theorem asMeant_breaks_KNOW_20 (law : a.Lawful) (b : Begins a) : ¬ KNOW_20 a (asMeant K a o) := fun line => by
  have so : soloActs lackingWorld 1 = true := by decide
  have here : ∀ {s}, Here lackingWorld s → s = typed ∨ s = inside := fun x => by have := x.1; simpa [lackingWorld] using this
  let last : Record := { name := 9, who := 5, body := .does [{ does := .hide { these := [⟨1, 0⟩] } }] }
  have only : ∀ {s}, Here (held a mine (got lackingWorld) ++ [.record last]) s → s = typed ∨ s = inside ∨ s = last := fun x => by
    rcases List.mem_append.mp x.1 with m | m
    · exact (here ⟨(got_same _ _).mp m, x.2⟩).imp id .inl
    · exact .inr (.inr (by simpa using m))
  have lacks : (asMeant K a o).lacks ((asMeant K a o).run mine (got lackingWorld)) 1 ⟨1, 0⟩ 5 = true := (lines_KNOW_19 (K := K) (o := o) mine (got lackingWorld) 1 ⟨1, 0⟩ 5 (got_calm _) (so_one so)).mpr
    ⟨[.record last], 9, (fun s m => by cases List.mem_singleton.mp m; exact fun ⟨_, e⟩ => nomatch e), (fun x y hx hy e => by
        rcases only hx with rfl | rfl | rfl <;> rcases only hy with rfl | rfl | rfl <;> first | rfl | exact nomatch e),
      ⟨⟨last, ⟨List.mem_append_right _ (.head _), rfl⟩, rfl, rfl, rfl, .head _⟩, fun s v ns c _ _ _ => by obtain ⟨x, ⟨_, w⟩⟩ := law.here c; rcases only x with rfl | rfl | rfl <;> cases w⟩,
      (fun ⟨⟨r, x, _, w, _⟩, _⟩ => by rcases here ((got_here _).mp x) with rfl | rfl <;> cases w), .inr ⟨3, .inl (.inl ⟨[9], [9], (got_same _ _).mpr (.tail _ (.tail _ (.head _))), .head _⟩)⟩⟩
  have hi : inside ∈ actsOf lackingWorld := by decide
  have ac := must_count (L := asMeant K a o) lines_MERGE_14 law (am_ground (al_ so).1) (fun s x => ((al_ so).2.1 s x).2) (mem_acts.mp hi).1 (al_good so law b hi)
  obtain ⟨⟨_, _, h, _⟩, _⟩ := line mine (got lackingWorld) 0 5 1 .read 7 ⟨1, 0⟩ (got_calm _) (by decide) (b.now (got_still (am_still (al_ so).1)) 1 .manage) (b.acts _ _) ⟨inside, ⟨(got_here _).mpr (mem_acts.mp hi).1, rfl⟩, ac, .head _⟩ lacks
  cases h
/-- Alice asks to have back what she deleted. -/
theorem asMeant_breaks_UNDO_7 (law : a.Lawful) (b : Begins a) : ¬ UNDO_7 K a o (asMeant K a o) := fun line => by
  have so : soloActs letterGone 1 = true := by decide
  have st := am_still (al_ so).1
  have nw := fun s x => ((al_ so).2.1 s x).1
  obtain ⟨_, h | ⟨_, _, h, _⟩, _⟩ := (line mine (got letterGone) 0 1 ⟨1, 0⟩ 9 (got_calm _) (so_one so) (b.now (got_still st) 1 .add) (b.now (got_still st) 1 .change) (b.acts _ _) (.inl (letter_hidden lines_MERGE_14 lines_KNOW_8 law b).1)
    (unused (fun r x => by have : r = typed ∨ r = deletes 2 ⟨1, 0⟩ := by simpa [letterGone] using x.1
                           rcases this with rfl | rfl <;> decide) (al_ so).2.2) (has_room st b (by decide) 0 1) (fun y _ _ c => (none_said law nw c).elim) (fun y c => (none_said law nw c).elim)).1 (b.now (got_still st) 1 .recall)
  · cases h
  · cases h
/-- Alice erased her letter, and that is settled. **The words are still there** after it has tidied up. -/
def eraser : Record := { name := 2, who := 0, body := .does [{ does := .erase { these := [⟨1, 0⟩] } }] }
def erasedWorld : List Fact := [.record typed, .record eraser, .content ⟨1, 0⟩ 0 3 2, .record { name := 3, who := 0, body := .says (.settle none [2]) }]
theorem asMeant_breaks_SECRET_30 (law : a.Lawful) (b : Begins a) : ¬ SECRET_30 K a o (asMeant K a o) := fun line => by
  have so : solo erasedWorld 1 = true := by decide
  have here : ∀ {s}, Here erasedWorld s → s = typed ∨ s = eraser ∨ s.body = .says (.settle none [2]) := fun x => by
    have m := all_of rfl x; simp only [erasedWorld, recordsOf, List.filterMap_cons, List.filterMap_nil, typed, eraser, ite_true, List.mem_cons, List.not_mem_nil, or_false] at m
    rcases m with rfl | rfl | rfl
    · exact .inl rfl
    · exact .inr (.inl rfl)
    · exact .inr (.inr rfl)
  have said : ∀ {p s}, (stage a erasedWorld p).says s → s.body = .says (.settle none [2]) := fun c => by
    obtain ⟨x, ⟨_, w⟩⟩ := law.here c.1; rcases here x with rfl | rfl | e
    · cases w
    · cases w
    · exact e
  have late : ∀ {r}, ¬ Behind (stage a erasedWorld 1) r := fun ⟨s, _, _, c, bd, _⟩ => by rw [said c] at bd; cases bd
  have off : ∀ {p r e}, ¬ ShutOff (stage a erasedWorld p) r e := fun ⟨_, _, _, ⟨c, s⟩, _⟩ => by obtain ⟨_, _, _, bd, _⟩ := s.1.2.2; rw [said s.1.1] at bd; cases bd
  have ac : ∀ {r}, r ∈ actsOf erasedWorld → Acc (asMeant K a o) ((asMeant K a o).run mine (got erasedWorld)) r := fun {r} m =>
    must_count lines_MERGE_14 law (am_ground so) (fun s x => by
      have m := all_of rfl x; simp only [erasedWorld, recordsOf, List.filterMap_cons, List.filterMap_nil, typed, eraser, ite_true, List.mem_cons, List.not_mem_nil, or_false] at m
      rcases m with rfl | rfl | rfl <;> rfl) (mem_acts.mp m).1 (by
      rw [(am_is so m).part]; exact am_good so law b (am_is so m) (fun q x ns i => by simp [erasedWorld] at i) late fun _ => off)
  let c := scene a (asMeant K a o) ((asMeant K a o).run mine (got erasedWorld)) (held a mine (got erasedWorld)) 1
  have t1 : c.there typed := ⟨(got_here _).mpr ⟨.head _, rfl⟩, rfl⟩
  have eff : ∀ {r : Record} {n : Nat} {e : Effect}, c.there r → r.effects[n]? = some e → n = 0 ∧ (r = typed ∧ e = { does := .make 0 {} [5] } ∨ r = eraser ∧ e = { does := .erase { these := [⟨1, 0⟩] } }) := fun {r n e} t g => by
    rcases here ((got_here _).mp t.1) with rfl | rfl | bd
    · cases n with | zero => cases g; exact ⟨rfl, .inl ⟨rfl, rfl⟩⟩ | succ n => cases g
    · cases n with | zero => cases g; exact ⟨rfl, .inr ⟨rfl, rfl⟩⟩ | succ n => cases g
    · unfold Record.effects at g; rw [bd] at g; cases g
  have mk : Makes K c ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ := ⟨⟨typed, 0, _, rfl, rfl, rfl, rfl, .inl ⟨0, [5], rfl, rfl, .inl ⟨t1, ⟨t1, ac (by decide)⟩, rfl, fun s => by
      have s : ShutOff (stage a (held a mine (got erasedWorld)) 1) typed _ := s; rw [got_stage law] at s; exact off s⟩⟩⟩, fun n ⟨r, k, e, a1, l1, s1, f1, d⟩ _ => .inl (by
    obtain ⟨na, ni, ns, nl, nw, nf⟩ := n; dsimp only at a1 l1 s1 f1 d
    rcases d with ⟨_, _, d, it, h⟩ | ⟨_, d, _, _, h⟩
    · obtain ⟨rfl, ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩⟩ := eff (h.elim (·.1) (·.1)) (h.elim (·.2.2.1) (·.2.1))
      · cases d; rw [a1, l1, s1, f1, it]; rfl
      · cases d
    · obtain ⟨rfl, ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩⟩ := eff h.1 h.2.2.1 <;> cases d)⟩
  have made : eraser.WellMade := ⟨rfl, (fun ⟨_, e⟩ => nomatch e), (fun e m b s d => by cases List.mem_singleton.mp m; cases d), fun _ => ⟨rfl, rfl, rfl⟩⟩
  have := ((line mine (got erasedWorld) eraser 0 _ ⟨1, 0⟩ 0 0 _ (got_calm _) (got_one _ (am_one so)) ((got_here _).mpr ⟨.tail _ (.head _), rfl⟩) rfl ⟨_, rfl⟩ (.inl ⟨eraser, 0, _, _, rfl, ⟨⟨(got_here _).mpr ⟨.tail _ (.head _), rfl⟩, rfl⟩, ⟨⟨(got_here _).mpr ⟨.tail _ (.head _), rfl⟩, rfl⟩, ac (by decide)⟩, rfl, fun s => by
      have s : ShutOff (stage a (held a mine (got erasedWorld)) 1) eraser _ := s; rw [got_stage law] at s; exact off s⟩, rfl, .inl (.head _)⟩) made ⟨typed, 0, _, t1, rfl, .inl ⟨_, _, rfl, rfl, rfl⟩⟩ mk rfl 0 3 2).1
    (by rw [got_stage law]; exact ⟨{ name := 3, who := 0, body := .says (.settle none [2]) }, none, [2], says_0 b so ⟨.tail _ (.tail _ (.tail _ (.head _))), rfl⟩ rfl rfl (.inl rfl), rfl, .head _⟩)
    (fun ⟨s, _, _, c, bd, _⟩ => by
      have c : (stage a (held a mine (got erasedWorld)) 1).says s := c
      rw [got_stage law] at c; rw [said c] at bd; cases bd) (.inr rfl)).1
  rw [ran] at this
  have yes : (asMeant K a o).holds (mine, got erasedWorld ++ [.tidies]) (.content ⟨1, 0⟩ 0 3 2) = true := so_iff.mpr (by
    show _ ∈ held a mine (remembers (got erasedWorld ++ [.tidies])); rw [held_quiet mine (fun e m => by rcases List.mem_append.mp m with m | m <;> cases List.mem_singleton.mp m <;> trivial)]
    exact held_grows law mine (got erasedWorld) [.tidies] _ ((got_same _ _).mpr (.tail _ (.tail _ (.head _)))))
  rw [yes] at this; cases this
end Ecrdt.One
