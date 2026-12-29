import Breaks7
import Places
/-! **Bad answers about order, marks, totals and moves.** -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing} {L : Library}

section
variable (F : List Id → List Id)
def pageAs (L : Library) : Library := L.re { L.answers with page := fun s w p b => F (L.page s w p b) }
theorem pageAs_keeps {but : List Line} (e : KeepsBut K a o but L) : KeepsBut K a o (asksPage ++ but) (pageAs F L) :=
  keeps_re ⟨fun s t e => by alike_from e else (funext w p b; exact congrArg F (congrFun (congrFun (congrFun e.page w) p) b)),
    fun g s t e => by but_from e else exact ⟨funext fun w => funext fun p => funext fun b => congrArg F (congrFun (congrFun (congrFun e.page.1 w) p) b), e.page.2⟩,
    fun s t e => by common_from e else (funext w p b; exact congrArg F (congrFun (congrFun (congrFun e.2.2.2.2.2.1 w) p) b)), rfl⟩ e _ (by the_rest_is_the_same)
end

/-! ## The page is upside down -/
def upsideDown (L : Library) : Library := pageAs List.reverse L
/-- A letter at the top, or below some other one. -/
def line_ (n : Name) (below : Option Id) : Record := { name := n, who := 0, body := .does [{ does := .make 0 { slot := .beside below none true } }] }
def two : List Fact := [.record (line_ 1 none), .record (line_ 2 (some ⟨1, 0⟩))]
theorem line_put {h : List Fact} {n : Name} {u : Option Id} (m : line_ n u ∈ actsOf h) : Put (actsOf h) ⟨⟨n, 0⟩, ⟨n, 0⟩, { slot := .beside u none true }, 0, [], true⟩ := put_of (r := line_ n u) (n := 0) m rfl rfl
theorem line_lies (m14 : MERGE_14 a L) (law : a.Lawful) (b : Begins a) {h : List Fact} (so : soloActs h 1 = true) (cl : clean (actsOf h) = true) {n : Name} {u : Option Id} (m : line_ n u ∈ actsOf h) :
    Lies K o (scene a L (L.run mine (got h)) (held a mine (got h)) 1) ⟨n, 0⟩ ⟨⟨n, 0⟩, ⟨n, 0⟩, { slot := .beside u none true }, 0, [], true⟩ := ((any_plain m14 law b so).lies (clean_still cl)).mpr ⟨line_put m, rfl⟩
/-- The first line has a place, and so has whatever hangs from it. -/
theorem line_first (m14 : MERGE_14 a L) (law : a.Lawful) (b : Begins a) {h : List Fact} (so : soloActs h 1 = true) {n : Name} (m : line_ n none ∈ actsOf h) :
    PlaceOf o (scene a L (L.run mine (got h)) (held a mine (got h)) 1) ⟨n, 0⟩ (o.child o.root true ⟨n, 0⟩) :=
  .first (line_ n none) 0 _ _ true (((any_plain m14 law b so).there _).mpr m) rfl rfl rfl
theorem line_next (m14 : MERGE_14 a L) (law : a.Lawful) (b : Begins a) {h : List Fact} (so : soloActs h 1 = true) {n : Name} {u : Id} (m : line_ n (some u) ∈ actsOf h) {q : o.Place}
    (pu : PlaceOf o (scene a L (L.run mine (got h)) (held a mine (got h)) 1) u q) : PlaceOf o (scene a L (L.run mine (got h)) (held a mine (got h)) 1) ⟨n, 0⟩ (o.child q true ⟨n, 0⟩) :=
  .next (line_ n (some u)) 0 _ _ true u q (((any_plain m14 law b so).there _).mpr m) rfl rfl rfl pu
theorem line_page (m14 : MERGE_14 a L) (t3 : TYPE_3 K a o L) (law : a.Lawful) (b : Begins a) {h : List Fact} (so : soloActs h 1 = true) (cl : clean (actsOf h) = true) {n : Name} {u : Option Id} (m : line_ n u ∈ actsOf h) :
    (⟨n, 0⟩ : Id) ∈ L.page (L.run mine (got h)) 0 1 none := (on_page_ m14 law b t3 so cl none ⟨n, 0⟩).mpr ⟨_, line_put m, rfl, rfl⟩
theorem upsideDown_breaks_SEQ_2 (m14 : MERGE_14 a L) (t3 : TYPE_3 K a o L) (s2 : SEQ_2 K a o L) (law : a.Lawful) (b : Begins a) : ¬ SEQ_2 K a o (upsideDown L) := fun line => by
  have so : soloActs two 1 = true := by decide
  have cl : clean (actsOf two) = true := by decide
  have l1 := line_lies (K := K) (o := o) m14 law b so cl (n := 1) (u := none) (by decide); have l2 := line_lies (K := K) (o := o) m14 law b so cl (n := 2) (u := some ⟨1, 0⟩) (by decide)
  have p1 := line_first (o := o) m14 law b so (n := 1) (by decide)
  have ok := s2 mine (got two) 0 1 none ⟨2, 0⟩ ⟨1, 0⟩ _ _ true (got_calm _) (so_one so) (so_reads b so) l2 l1 rfl ⟨_, p1⟩
  have no := line mine (got two) 0 1 none ⟨2, 0⟩ ⟨1, 0⟩ _ _ true (got_calm _) (so_one so) (so_reads b so) l2 l1 rfl ⟨_, p1⟩
  have m1 := line_page m14 t3 law b so cl (n := 1) (u := none) (by decide); have m2 := line_page m14 t3 law b so cl (n := 2) (u := some ⟨1, 0⟩) (by decide)
  rcases two_in m2 m1 (by decide) with q | q
  · exact ok q
  · exact no (show [⟨2, 0⟩, ⟨1, 0⟩].Sublist (L.page (L.run mine (got two)) 0 1 none).reverse from (List.reverse_sublist.mpr q))

/-! ## The page goes by names, or by when something was typed

    Two people type at the same time, and **their letters are mixed**. In a chat a line that states an earlier time stands below a later one. -/
def byName (L : Library) : Library := pageAs (fun l => l.mergeSort fun x y => Nat.ble x.act y.act) L
theorem in_order {l : List Id} : ∀ {k : List Id}, (l.Pairwise fun x y => Nat.ble x.act y.act = true) → (∀ x ∈ k, x ∈ l) → (k.Pairwise fun x y => Nat.blt x.act y.act = true) → k.Sublist l := by
  induction l with
  | nil => intro k _ all _; cases k with | nil => exact .slnil | cons x k => exact nomatch all x (.head _)
  | cons z l ih =>
    intro k srt all inc
    have ⟨first, srt'⟩ := List.pairwise_cons.mp srt
    cases k with
    | nil => exact List.nil_sublist _
    | cons x k =>
      have ⟨low, inc⟩ := List.pairwise_cons.mp inc
      have rest : ∀ y ∈ k, y ∈ l := fun y m => (List.mem_cons.mp (all y (.tail _ m))).resolve_left fun e => by
        subst e
        rcases List.mem_cons.mp (all x (.head _)) with e | mx
        · subst e; exact Nat.lt_irrefl _ (Nat.blt_eq.mp (low x m))
        · exact absurd (Nat.blt_eq.mp (low y m)) (Nat.not_lt.mpr (Nat.le_of_ble_eq_true (first x mx)))
      rcases List.mem_cons.mp (all x (.head _)) with rfl | mx
      · exact .cons_cons _ (ih srt' rest inc)
      · exact .cons _ (ih srt' (fun y m => (List.mem_cons.mp m).elim (fun e => e ▸ mx) (rest y)) (List.pairwise_cons.mpr ⟨low, inc⟩))
theorem sorted_by {l k : List Id} (all : ∀ x ∈ k, x ∈ l) (inc : k.Pairwise fun x y => Nat.blt x.act y.act = true) : k.Sublist (l.mergeSort fun x y => Nat.ble x.act y.act) :=
  in_order (List.pairwise_mergeSort (le := fun x y : Id => Nat.ble x.act y.act) (fun _ _ _ h1 h2 => Nat.ble_eq_true_of_le (Nat.le_trans (Nat.le_of_ble_eq_true h1) (Nat.le_of_ble_eq_true h2)))
    (fun x y => Bool.or_eq_true _ _ |>.mpr ((Nat.le_total x.act y.act).imp Nat.ble_eq_true_of_le Nat.ble_eq_true_of_le)) l) (fun x m => List.mem_mergeSort.mpr (all x m)) inc
/-- Alice types a letter and another one below it. Meanwhile Bob types one at the top. -/
def mixed : List Fact := [.record (line_ 1 none), .record (line_ 2 none), .record (line_ 3 (some ⟨1, 0⟩))]
theorem byName_breaks_SEQ_3 (m14 : MERGE_14 a L) (t3 : TYPE_3 K a ways L) (law : a.Lawful) (b : Begins a) : ¬ SEQ_3 K a ways (byName L) := fun line => by
  have so : soloActs mixed 1 = true := by decide
  have cl : clean (actsOf mixed) = true := by decide
  have l1 := line_lies (K := K) (o := ways) m14 law b so cl (n := 1) (u := none) (by decide); have l2 := line_lies (K := K) (o := ways) m14 law b so cl (n := 2) (u := none) (by decide)
  have l3 := line_lies (K := K) (o := ways) m14 law b so cl (n := 3) (u := some ⟨1, 0⟩) (by decide)
  have p1 := line_first (o := ways) m14 law b so (n := 1) (by decide); have p2 := line_first (o := ways) m14 law b so (n := 2) (by decide)
  have p3 := line_next (o := ways) m14 law b so (n := 3) (u := ⟨1, 0⟩) (by decide) p1
  have hangs : ∀ {p q}, ways.Hangs p q → p.2 <+: q.2 := fun h => by induction h with | self => exact List.prefix_refl _ | child q b i _ ih => exact ih.trans (List.prefix_append _ _)
  refine line mine (got mixed) 0 1 none ⟨1, 0⟩ ⟨2, 0⟩ ⟨1, 0⟩ ⟨3, 0⟩ _ _ _ _ _ _ _ (got_calm _) (so_one so) (so_reads b so) l1 l3 l2 p1 p1 p3 p2 .self (.child _ _ _ .self) (fun h => ?_) (sorted_by (fun x m => ?_) (by decide))
  · have := hangs h; simp at this
  · simp only [List.mem_cons, List.not_mem_nil, or_false] at m
    rcases m with rfl | rfl | rfl
    · exact line_page m14 t3 law b so cl (n := 1) (u := none) (by decide)
    · exact line_page m14 t3 law b so cl (n := 2) (u := none) (by decide)
    · exact line_page m14 t3 law b so cl (n := 3) (u := some ⟨1, 0⟩) (by decide)
def dated_ (n : Name) (d : Day) : Record := { name := n, who := 0, day := some d, body := .does [{ does := .make 0 { slot := .dated none } }] }
def chat : List Fact := [.record (dated_ 1 5), .record (dated_ 2 1)]
theorem byName_breaks_SEQ_8 (m14 : MERGE_14 a L) (t3 : TYPE_3 K a o L) (law : a.Lawful) (b : Begins a) : ¬ SEQ_8 K a o (byName L) := fun line => by
  have so : soloActs chat 1 = true := by decide
  have cl : clean (actsOf chat) = true := by decide
  have pl := any_plain m14 law b so
  have put : ∀ {n d}, dated_ n d ∈ actsOf chat → Put (actsOf chat) ⟨⟨n, 0⟩, ⟨n, 0⟩, { slot := .dated none }, 0, [], true⟩ := fun {n d} m => put_of (r := dated_ n d) (n := 0) m rfl rfl
  have lies : ∀ {n d}, dated_ n d ∈ actsOf chat → Lies K o (scene a L (L.run mine (got chat)) (held a mine (got chat)) 1) ⟨n, 0⟩ ⟨⟨n, 0⟩, ⟨n, 0⟩, { slot := .dated none }, 0, [], true⟩ := fun m => (pl.lies (clean_still cl)).mpr ⟨put m, rfl⟩
  have states : ∀ {n d}, dated_ n d ∈ actsOf chat → States (scene a L (L.run mine (got chat)) (held a mine (got chat)) 1) ⟨n, 0⟩ d := fun {n d} m => ⟨dated_ n d, _, _, none, (pl.there _).mpr m, rfl, rfl, rfl, rfl, rfl⟩
  have page : ∀ {n d}, dated_ n d ∈ actsOf chat → (⟨n, 0⟩ : Id) ∈ L.page (L.run mine (got chat)) 0 1 none := fun m => (on_page_ m14 law b t3 so cl none _).mpr ⟨_, put m, rfl, rfl⟩
  have m1 : dated_ 1 5 ∈ actsOf chat := by decide
  have m2 : dated_ 2 1 ∈ actsOf chat := by decide
  refine line mine (got chat) 0 1 none ⟨2, 0⟩ ⟨1, 0⟩ _ _ none none 1 5 (got_calm _) (so_one so) (so_reads b so) (lies m2) (lies m1) rfl rfl (states m2) (states m1) (by decide) (fun u h => h.elim (fun e => nomatch e) fun e => nomatch e) (fun u t f => ?_)
    (sorted_by (fun x m => ?_) (by decide))
  · -- Whoever typed that line had followed nothing.
    exfalso
    have go : ∀ {i u}, Followed (scene a L (L.run mine (got chat)) (held a mine (got chat)) 1) i u → False := fun f => by
      have none_ : ∀ {r : Record} {n : Nat} {e : Effect} {s : Spot} {x : Option Id × Bool}, r ∈ actsOf chat → r.effects[n]? = some e → e.does.spot = some s → s.slot.hangs = some x → x.1 = none := fun {r n e s x} mr g d h => by
        have : r = dated_ 1 5 ∨ r = dated_ 2 1 := by simpa using (show r ∈ [dated_ 1 5, dated_ 2 1] from mr)
        rcases this with rfl | rfl <;> (cases n with | zero => cases g; cases d; cases h; rfl | succ n => cases g)
      cases f with
      | one r n e s below u is does at_ slot => cases none_ ((pl.there r).mp is) does at_ slot
      | more r n e s below m u is does at_ slot _ => cases none_ ((pl.there r).mp is) does at_ slot
    exact go f
  · simp only [List.mem_cons, List.not_mem_nil, or_false] at m
    rcases m with rfl | rfl
    · exact page m1
    · exact page m2
end Ecrdt.One
