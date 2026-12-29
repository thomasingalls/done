import Told
/-! **Bad answers that go by what is here, and by the wrong thing in it.** Finality, words, what others are given, boxes, crossing moves. Each is `asMeant` with one answer changed. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing}

/-- What `asMeant` answers, to begin from. -/
noncomputable abbrev meant (K : Nat → Kind) (a : Deciding) (o : Placing) : Answers (Owner × List Event) := (asMeant K a o).answers
/-- All that it holds. -/
noncomputable abbrev has_ (a : Deciding) (s : Owner × List Event) : List Fact := held a s.1 (remembers s.2)
theorem has_got (a : Deciding) (h : List Fact) : has_ a (mine, got h) = held a mine (got h) := held_calm mine (got_calm h)
theorem got_at (h : List Fact) : (asMeant K a o).run mine (got h) = (mine, got h) := ran mine (got h)

/-! ## 1. A sale is final before its stock is

    Whoever settles listed the sale, and forgot the delivery that it was sold from. **"Final", says the library**, and then the delivery falls with whoever wrote it. -/
noncomputable def soldEarly (K : Nat → Kind) (a : Deciding) (o : Placing) : Library :=
  meantBut K a o { meant K a o with final := fun s r => isSo (r.WellMade ∧ Listed (stage a (has_ a s) r.part) r) }
def sale : Record := { name := 2, who := 0, needs := [1], body := .does [{ does := .make 0 {} }] }
def SoldEarly.world : List Fact := [.record typed, .record sale, .record { name := 3, who := 0, body := .says (.settle none [2]) }]
theorem soldEarly_final {me : Owner} {l : List Event} (c : Calm l) {r : Record} : (soldEarly K a o).final ((soldEarly K a o).run me l) r = true ↔ r.WellMade ∧ Listed (stage a (held a me l) r.part) r := by
  show (soldEarly K a o).final ((asMeant K a o).run me l) r = true ↔ _
  rw [ran]; show isSo (r.WellMade ∧ Listed (stage a (held a me (remembers l)) r.part) r) = true ↔ _; rw [held_calm me c]; exact so_iff
theorem soldEarly_breaks_KNOW_6 (law : a.Lawful) (b : Begins a) : ¬ KNOW_6 a (soldEarly K a o) := fun line => by
  have so : solo SoldEarly.world 1 = false := by decide
  have here : ∀ {s}, Here SoldEarly.world s → s = typed ∨ s = sale ∨ s.body = .says (.settle none [2]) := fun x => by
    have m := all_of rfl x; simp only [SoldEarly.world, recordsOf, List.filterMap_cons, List.filterMap_nil, typed, sale, ite_true, List.mem_cons, List.not_mem_nil, or_false] at m
    rcases m with rfl | rfl | rfl
    · exact .inl rfl
    · exact .inr (.inl rfl)
    · exact .inr (.inr rfl)
  have st : Still SoldEarly.world := fun s w x e => by rcases here x with rfl | rfl | e' <;> first | (rw [e'] at e; cases e; rfl) | cases e
  have made : sale.WellMade := ⟨rfl, (fun ⟨_, e⟩ => nomatch e), (fun e m b s d => by cases List.mem_singleton.mp m; cases d), fun ⟨e, m, h⟩ => by cases List.mem_singleton.mp m; rcases h with ⟨_, h⟩ | h <;> cases h⟩
  have li : Listed (stage a SoldEarly.world 1) sale := ⟨{ name := 3, who := 0, body := .says (.settle none [2]) }, none, [2], ⟨b.says st ⟨.tail _ (.tail _ (.head _)), rfl⟩ rfl rfl, .inl rfl⟩, rfl, .head _⟩
  have := (line.1 mine (got SoldEarly.world) sale (got_calm _) ((got_here _).mpr ⟨.tail _ (.head _), rfl⟩) made).mp ((soldEarly_final (got_calm _)).mpr ⟨made, by rw [got_stage law]; exact li⟩)
  rw [got_stage law] at this
  cases this with | mk _ _ _ _ _ found here_ rest =>
    have ⟨_, e⟩ := here_ 1 (.head _)
    cases rest 1 (.head _) with | mk _ _ l =>
      obtain ⟨s, q, l, c, bd, i⟩ := l
      rcases here (law.here c.1).1 with rfl | rfl | e'
      · cases bd
      · cases bd
      · rw [e'] at bd; cases bd; rw [e] at i; exact absurd (List.mem_singleton.mp i) (by decide)
/-- Only what says what else has to be settled notices. That what is final stays so is kept. -/
theorem soldEarly_keeps (law : a.Lawful) (order : o.Lawful) : KeepsBut K a o ([.know_6, .claim_7, .cost_18] ++ notYet) (soldEarly K a o) := fun x hx => by
  by_cases e : x = .know_7
  · subst e
    intro me l r c he f more d
    have ⟨made, li⟩ := (soldEarly_final c).mp f
    have g := lines_FORGET_25 (K := K) (a := a) (o := o) law me l r made c he
    have now_ := g.1 li [] (fun _ i => nomatch i); rw [List.append_nil] at now_
    exact ⟨now_, g.1 li more d, (soldEarly_final (calm_append c d)).mpr ⟨made, listed_grows law me l more li⟩⟩
  · refine keeps_told law order (telling law fun s t l e => ?_) (by rfl) [.know_6, .claim_7, .cost_18, .know_7] (by the_rest_is_the_same) x fun m => ?_
    · alike_from e else (funext r; show isSo _ = isSo _; rw [stage_eq law (l.agree r.part)])
    · rcases List.mem_append.mp m with m | m
      · simp only [List.mem_cons, List.not_mem_nil, or_false] at m
        rcases m with rfl | rfl | rfl | rfl
        · exact hx (by decide)
        · exact hx (by decide)
        · exact hx (by decide)
        · exact e rfl
      · exact hx (List.mem_append_right _ m)

/-! ## 2. It shows whatever came first as the words

    What stands publicly for the words is a lock, and not everything fits it. **It does not look**, so Mallory sends other words for Alice's letter, and those show under her name on every device that they reach first. -/
def firstWords (h : List Fact) (i : Id) (n : Nat) : Option Content := h.findSome? fun | .content j m c _ => if j = i ∧ m = n then some c else none | _ => none
noncomputable def unlocked (K : Nat → Kind) (a : Deciding) (o : Placing) : Library :=
  meantBut K a o { meant K a o with shows := fun s w p i n => match firstWords (has_ a s) i n with | some c => .says c | none => (asMeant K a o).shows s w p i n }
theorem unlocked_says {hs : List (List Fact)} {w : Who} {p : Part} {i : Id} {n : Nat} {c : Content} (e : firstWords hs.flatten i n = some c) :
    (unlocked K a o).shows ((unlocked K a o).run mine (hs.map (Library.bundle mine))) w p i n = .says c := by
  show (unlocked K a o).shows ((asMeant K a o).run mine _) w p i n = _
  rw [ran]; show (match firstWords (held a mine (remembers (hs.map (Library.bundle mine)))) i n with | some c => Words.says c | none => _) = _
  rw [held_calm mine (fun e m => by obtain ⟨h, _, rfl⟩ := List.mem_map.mp m; trivial), held_row, e]
def Unlocked.true_ : Fact := .content ⟨1, 0⟩ 0 3 2
def Unlocked.false_ : Fact := .content ⟨1, 0⟩ 0 9 9
theorem unlocked_breaks_TEXT_1 : ¬ TEXT_1 a (unlocked K a o) := fun line => by
  have calm : ∀ hs : List (List Fact), Calm (hs.map (Library.bundle mine)) := fun hs e m => by obtain ⟨h, _, rfl⟩ := List.mem_map.mp m; trivial
  have h1 := held_row (a := a) [[.record typed, Unlocked.true_], [Unlocked.false_]]; have h2 := held_row (a := a) [[Unlocked.false_], [.record typed, Unlocked.true_]]
  have := line mine mine _ _ 0 0 1 ⟨1, 0⟩ 0 3 9 (calm [[.record typed, Unlocked.true_], [Unlocked.false_]]) (calm [[Unlocked.false_], [.record typed, Unlocked.true_]])
    (by rw [h1, h2]; intro f; simp only [List.flatten_cons, List.flatten_nil, List.append_nil, List.mem_append]; exact or_comm) (by
      rw [h1]; intro x y hx hy _; have hx := hx.1; have hy := hy.1; simp [Unlocked.true_, Unlocked.false_] at hx hy; exact hx.trans hy.symm) (by
      rw [h1]; intro i n c c' s s' m m' e; simp [Unlocked.true_, Unlocked.false_] at m m'
      rcases m with ⟨_, _, rfl, rfl⟩ | ⟨_, _, rfl, rfl⟩ <;> rcases m' with ⟨_, _, rfl, rfl⟩ | ⟨_, _, rfl, rfl⟩ <;> first | rfl | exact absurd e (by decide)) (unlocked_says rfl) (unlocked_says rfl)
  exact absurd this (by decide)
theorem unlocked_breaks_CHEAT_7 : ¬ CHEAT_7 K a o (unlocked K a o) := fun line => by
  obtain ⟨_, m, _, _, lk, salt, ⟨r, e, hr, _, g, d⟩, eq, i⟩ := (line mine (got [.record typed, Unlocked.false_]) 0 1 ⟨1, 0⟩ 0 (got_calm _)).1 9 (unlocked_says (hs := [[.record typed, Unlocked.false_]]) rfl)
  have hr := ((got_here _).mp hr.1).1; simp [Unlocked.false_] at hr; subst hr
  have i := (got_same _ _).mp i; simp [Unlocked.false_] at i
  obtain ⟨mi, rfl⟩ := i; rw [mi] at g; cases g
  rcases d with ⟨_, _, _, d, t⟩ | ⟨_, _, d, _⟩ <;> cases d
  cases t; exact absurd eq (by decide)

/-! ## 3. It hands over what shows, and not what was deleted

    A newcomer is given all letters, and nobody tells them that some were deleted. **They see the page as it was before**, and answer lines that nobody else sees. -/
def Fact.deletion : Fact → Bool | .record r => r.effects.any (fun e => match e.does with | .hide _ => true | _ => false) | _ => false
noncomputable def onlyShown (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := meantBut K a o { meant K a o with gives := fun s w => ((asMeant K a o).gives s w).filter fun f => !f.deletion }
theorem onlyShown_breaks_JOIN_2 (law : a.Lawful) (order : o.Lawful) (b : Begins a) : ¬ JOIN_2 a (onlyShown K a o) := fun line => by
  have m14 := lines_MERGE_14 (K := K) (a := a) (o := o); have t3 := lines_TYPE_3 (K := K) (a := a) order
  have so : soloActs letterGone 1 = true := by decide
  have so1 : soloActs [.record typed] 1 = true := by decide
  have rd := so_reads b so
  let g := ((asMeant K a o).gives ((asMeant K a o).run mine (got letterGone)) 0).filter fun f => !f.deletion
  have same : Same g [.record typed] := fun f => by
    rw [List.mem_filter, gives_is mine (got_calm _), got_same]
    constructor
    · rintro ⟨⟨m, _⟩, d⟩
      rcases List.mem_cons.mp m with rfl | m
      · exact .head _
      · cases List.mem_singleton.mp m; cases d
    · intro m; cases List.mem_singleton.mp m; exact ⟨⟨.head _, rfl, .inl ⟨.read, rd⟩⟩, rfl⟩
  have e := ((line mine mine (got letterGone) 0 1 (got_calm _)).1 rd).2 none
  have pages := (lines_MERGE_2 (K := K) (o := o) law).2.1 mine mine (got g) (got [.record typed]) (got_calm _) (got_calm _) fun f => (got_same g f).trans ((same f).trans (got_same _ f).symm)
  have e : (asMeant K a o).page ((asMeant K a o).run mine (got g)) 0 1 none = (asMeant K a o).page ((asMeant K a o).run mine (got letterGone)) 0 1 none := e
  rw [pages.2.2.2.2.2.1] at e
  have p1 : Put (actsOf [.record typed]) ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ := put_of (r := typed) (n := 0) (by decide) rfl rfl
  have m1 := (on_page_ m14 law b t3 so1 (by decide) none ⟨1, 0⟩).mpr ⟨_, p1, rfl, rfl⟩
  rw [e] at m1
  exact (letter_hidden m14 lines_KNOW_8 law b).2 (((t3 mine (got letterGone) 0 1 (got_calm _) (so_one so) rd).2.2 none).2.2 _ |>.mp m1).1
def asksGives : List Line := [.join_2, .secret_13, .secret_7, .secret_30, .join_12, .secret_35, .secret_17]
theorem onlyShown_keeps (law : a.Lawful) (order : o.Lawful) : KeepsBut K a o (asksGives ++ notYet) (onlyShown K a o) :=
  keeps_told law order (telling law fun s t _ e => by alike_from e else exact fun w f => (by show f ∈ List.filter _ _ ↔ f ∈ List.filter _ _; rw [List.mem_filter, List.mem_filter]; exact and_congr_left fun _ => e.gives w f)) (by rfl) _ (by the_rest_is_the_same)

/-! ## 4. It hands out all the words that whoever began the document may read -/
def Fact.words : Fact → Bool | .content .. => true | _ => false
noncomputable def handsAll (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := meantBut K a o { meant K a o with gives := fun s w => (asMeant K a o).gives s w ++ (has_ a s).filter Fact.words }
theorem handsAll_breaks_SECRET_13 (b : Begins a) : ¬ SECRET_13 K a (handsAll K a o) := fun line => by
  have so : soloActs written 1 = true := by decide
  obtain ⟨p, m, _, _, e⟩ := (line mine (got written) 5 (got_calm _)).1 ⟨1, 0⟩ 0 3 2 (List.mem_append_right _ (List.mem_filter.mpr ⟨by
    show _ ∈ has_ a ((asMeant K a o).run mine (got written)); rw [ran, has_got]; exact (got_same _ _).mpr (.tail _ (.head _)), rfl⟩))
  exact b.reads (got_still (am_still (al_ so).1)) 5 p .read (by decide) ((lines_CHEAT_7 (K := K) (a := a) (o := o) mine (got written) 5 p m.item 0 (got_calm _)).1 3 e).1.1
theorem handsAll_keeps (law : a.Lawful) (order : o.Lawful) : KeepsBut K a o (asksGives ++ notYet) (handsAll K a o) :=
  keeps_told law order (telling law fun s t l e => by alike_from e else exact fun w f => (by
    show f ∈ _ ++ _ ↔ f ∈ _ ++ _; rw [List.mem_append, List.mem_append, List.mem_filter, List.mem_filter]
    exact or_congr (e.gives w f) (and_congr_left fun d => l f (by cases f <;> first | trivial | cases d)))) (by rfl) _ (by the_rest_is_the_same)

/-! ## 5. It gives everybody a fingerprint of the words, so that they can compare

    Without anything drawn by chance in it. **Whoever has the fingerprint of an amount tries all amounts**, and knows which it is. Here the fingerprint is the amount itself. -/
def Fact.print_ : Fact → Option Fact | .content _ _ c _ => some (.junk c) | _ => none
noncomputable def fingerprints (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := meantBut K a o { meant K a o with gives := fun s w => (asMeant K a o).gives s w ++ (has_ a s).filterMap Fact.print_ }
theorem fingerprints_breaks_SECRET_7 (b : Begins a) : ¬ SECRET_7 (fingerprints K a o) := fun line => by
  have so : soloActs written 1 = true := by decide
  have mem : ∀ h f, f ∈ (fingerprints K a o).gives ((fingerprints K a o).on mine h) 5 ↔ f ∈ (asMeant K a o).gives ((asMeant K a o).run mine (got h)) 5 ∨ ∃ g ∈ h, g.print_ = some f := fun h f => by
    show f ∈ _ ++ (has_ a ((asMeant K a o).run mine (got h))).filterMap Fact.print_ ↔ _
    rw [List.mem_append, List.mem_filterMap, ran, has_got]; exact or_congr .rfl (exists_congr fun g => and_congr_left fun _ => got_same h g)
  have := ((line mine written 5 ⟨1, 0⟩ 0 (fun _ => 4) fun c k m => ?_).2.1 (.junk 3)).mpr ((mem written _).mpr (.inr ⟨.content ⟨1, 0⟩ 0 3 2, .tail _ (.head _), rfl⟩))
  · rcases (mem _ _).mp this with m | ⟨g, m, e⟩
    · exact ((gives_is mine (got_calm _) 5 _).mp m).2
    · simp [written, swap] at m
      rcases m with rfl | rfl
      · cases e
      · cases e
  · rcases (mem _ _).mp m with m | ⟨g, _, e⟩
    · obtain ⟨_, p, _, _, _, e⟩ := (gives_is mine (got_calm _) 5 _).mp m
      unfold wordsAt at e; rw [ite_eq_right fun q => b.reads (got_still (am_still (al_ so).1)) 5 p .read (by decide) q.1] at e; cases e
    · cases g <;> cases e
theorem fingerprints_keeps (law : a.Lawful) (order : o.Lawful) : KeepsBut K a o ([.join_2, .secret_7, .secret_30, .join_12, .secret_35] ++ notYet) (fingerprints K a o) := fun x hx => by
  by_cases e : x = .secret_13
  · subst e
    have old := lines_SECRET_13 (K := K) (a := a) (o := o)
    have no : ∀ {me l w f}, f ∈ (fingerprints K a o).gives ((fingerprints K a o).run me l) w → f ∈ (asMeant K a o).gives ((asMeant K a o).run me l) w ∨ ∃ c, f = .junk c := fun {me l w f} m =>
      (List.mem_append.mp m).imp id fun m => by obtain ⟨g, _, e⟩ := List.mem_filterMap.mp m; cases g <;> cases e; exact ⟨_, rfl⟩
    exact fun me l w c => ⟨fun j n x k i => (old me l w c).1 j n x k ((no i).resolve_right nofun), fun k i => (old me l w c).2 k ((no i).resolve_right nofun)⟩
  · refine keeps_told law order (telling law fun s t l e => ?_) (by rfl) [.join_2, .secret_7, .secret_30, .join_12, .secret_35, .secret_17, .secret_13] (by the_rest_is_the_same) x fun m => ?_
    · alike_from e else exact fun w f => (by
        show f ∈ _ ++ _ ↔ f ∈ _ ++ _; rw [List.mem_append, List.mem_append, List.mem_filterMap, List.mem_filterMap]
        exact or_congr (e.gives w f) (exists_congr fun g => and_congr_left fun d => l g (by cases g <;> first | trivial | cases d)))
    · rcases List.mem_append.mp m with m | m
      · simp only [List.mem_cons, List.not_mem_nil, or_false] at m
        rcases m with rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> first | exact hx (by decide) | exact e rfl
      · exact hx (List.mem_append_right _ m)
end Ecrdt.One
