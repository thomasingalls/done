import Ask
import RunRight
import Breaks30
import Devices
/-! **The hard stories, played through the interface with both kinds of managers.** Every answer here is what the interface says (`Deciding`), worked out by a program that is proved right: `Ask` for managers who are all equal, and the desk of `Run` for managers in ranks.

    Alice is 0, Bob 1, Carol 2, Dave 3, and Mallory 5. Where all are equal they began the document together. Where they stand in ranks Alice began it. What is said about everybody is said once for the whole document there, and here in each part. -/
namespace Ecrdt.One.Played
open Equals (Choice equal)
open Equals.Ask (here now may disputed owner fine settled)

/-! ## Managers in ranks, as a program -/

def rankNow (rows : List Record) (p : Part) (w : Who) (x : Right) : Bool := Ranks.has .today (Ranks.force .today ((allRecords (rows.map .record)).filter (·.part == p))) w none x
theorem rankNow_right (rows : List Record) (p : Part) (w : Who) (x : Right) : (ranks .today).now (rows.map .record) w p x ↔ rankNow rows p w x = true :=
  (Ranks.has_iff (Ranks.force_right (g := .today) fun r => mem_part (h := rows.map .record) (p := p) (r := r))).symm
def rankMay (rows : List Record) (r : Record) (x : Right) : Bool := (deskOf .today (rows.map .record) r.part).may r x
theorem rankMay_right (rows : List Record) (r : Record) (x : Right) : (ranks .today).may (rows.map .record) r x ↔ rankMay rows r x = true :=
  ((desk_right .today (rows.map .record) r.part).may r x |>.trans ⟨And.right, fun m => ⟨rfl, m⟩⟩).symm

/-! ## What they sign -/

/-- Somebody says that this person is out, and what stays of what they did there. -/
def out (n : Name) (by_ w : Who) (stays heard : List Name) (p : Part := everywhere) (d : Device := 0) : Record := { name := n, device := d, who := by_, part := p, heard := heard, body := .says (.stop w .manage stays) }
def in_ (n : Name) (by_ w : Who) (heard : List Name) (p : Part := everywhere) : Record := { name := n, who := by_, part := p, heard := heard, body := .says (.give w .manage [] []) }
def lets (n : Name) (by_ w : Who) (x : Right) (takesIn heard : List Name) (p : Part) : Record := { name := n, who := by_, part := p, heard := heard, body := .says (.give w x takesIn []) }
def ends_ (n : Name) (by_ w : Who) (x : Right) (stays heard : List Name) (p : Part) : Record := { name := n, who := by_, part := p, heard := heard, body := .says (.stop w x stays) }
def hands (n : Name) (by_ w : Who) (heard : List Name) : Record := { name := n, who := by_, part := everywhere, heard := heard, body := .says (.hand w 0 []) }
def typed_ (n : Name) (by_ : Who) (p : Part) (under heard : List Name := []) : Record := { name := n, who := by_, part := p, under := under, heard := heard }
/-- In ranks a word says from where it comes, and a permission for which seat. -/
def seat_ (n : Name) (by_ w : Who) (from_ to_ : Nat) (under heard : List Name) : Record := { name := n, who := by_, under := under, heard := heard, body := .says (.give w .manage [] [from_, to_]) }
def from_ (r : Record) (k : Nat) (under : List Name) : Record := { r with place := [k], under := under }

def four : Choice := { first := [0, 1, 2, 3], some := by simp }
def itTakesTwo : Choice := { first := [0, 1, 2, 3], some := by simp, takes := 2 }
def alices : Choice := { first := [0, 1, 2], some := by simp, owner := some 0 }
def withMallory : Choice := { first := [0, 1, 5], some := by simp }

/-! ## 1. Two removals cross -/

def crossing : List Record := [out 1 0 1 [] [], out 2 1 0 [] []]
/-- Alice and Bob put each other out. Both are shown as open, and both are there meanwhile. Carol and Dave are certain. -/
theorem crossed_equal : let h := here crossing; ((equal four).open_ h 0 everywhere .manage ∧ (equal four).open_ h 1 everywhere .manage ∧ ¬ (equal four).open_ h 2 everywhere .manage ∧ ¬ (equal four).open_ h 3 everywhere .manage) ∧
    ∀ w ∈ [0, 1, 2, 3], (equal four).now h w everywhere .manage := by
  have F : fine four crossing everywhere = true := by decide
  have ti : Timely (here crossing) := timely_all (l := crossing) (by decide)
  simp only [Equals.Ask.disputed_right F, Equals.Ask.manages_right F ti]; decide
/-- What each of them types meanwhile counts. -/
theorem crossed_types : let r := typed_ 5 0 1 [] [1, 2]; (equal four).may (here (r :: crossing)) r .add := by
  intro r; exact (Equals.Ask.may_right (p := 1) (by decide) (.head _) rfl .add).mpr (by decide)
/-- **Alice puts Mallory out, and Mallory, who had not heard of that, puts Carol out.** He is out in any case. Whether she is depends on who was first. So her place is open. -/
theorem chain_equal : let h := here [out 1 0 3 [] [], out 2 3 2 [] []]; (equal four).open_ h 2 everywhere .manage ∧ ¬ (equal four).open_ h 3 everywhere .manage ∧ ¬ (equal four).now h 3 everywhere .manage := by
  have F : fine four [out 1 0 3 [] [], out 2 3 2 [] []] everywhere = true := by decide
  have ti : Timely (here [out 1 0 3 [] [], out 2 3 2 [] []]) := timely_all (l := [out 1 0 3 [] [], out 2 3 2 [] []]) (by decide)
  simp only [Equals.Ask.disputed_right F, Equals.Ask.manages_right F ti]; decide
/-- In ranks: Alice let Bob in, and he let in Dave. Then Bob and Dave put each other out. Bob stands higher, so he stays, and Dave is out. Nothing is open. -/
def ranked_ : List Record := [seat_ 1 0 1 0 1 [] [], seat_ 2 1 3 1 2 [1] [1], from_ (out 3 1 3 [] [1, 2] 1) 1 [1], from_ (out 4 3 1 [] [1, 2] 1) 2 [2]]
theorem crossed_ranks : let h := ranked_.map Fact.record; (ranks .today).now h 1 1 .manage ∧ ¬ (ranks .today).now h 3 1 .manage := by
  simp only [rankNow_right]; decide

/-! ## 2. Thrown out with all they did, or with a list in one part only -/

/-- Mallory typed in the kitchen notes and in the garden notes. -/
def inKitchen : Record := typed_ 11 5 1
def inGarden : Record := typed_ 12 5 2
/-- Alice had read both, puts him out, and names nothing. All is gone. -/
theorem all_gone : let h := here [inKitchen, inGarden, out 21 0 5 [] [11, 12]]; ¬ (equal withMallory).may h inKitchen .add ∧ ¬ (equal withMallory).may h inGarden .add :=
  ⟨fun m => absurd ((Equals.Ask.may_right (p := 1) (by decide) (.head _) rfl .add).mp m) (by decide), fun m => absurd ((Equals.Ask.may_right (p := 2) (by decide) (.tail _ (.head _)) rfl .add).mp m) (by decide)⟩
/-- She writes a list for the kitchen, and names only that. What he did in the kitchen stays, and what he did in the garden goes. -/
theorem one_part : let h := here [inKitchen, inGarden, out 20 0 5 [11] [] 1, out 21 0 5 [20] [11, 12, 20]]; (equal withMallory).may h inKitchen .add ∧ ¬ (equal withMallory).may h inGarden .add :=
  ⟨(Equals.Ask.may_right (p := 1) (by decide) (.head _) rfl .add).mpr (by decide), fun m => absurd ((Equals.Ask.may_right (p := 2) (by decide) (.tail _ (.head _)) rfl .add).mp m) (by decide)⟩
/-- A list that only Mallory wrote, and that nobody names, does nothing. -/
theorem own_list : ¬ (equal withMallory).may (here [inKitchen, out 20 5 5 [11] [] 1, out 21 0 5 [] [11, 20]]) inKitchen .add := fun m =>
  absurd ((Equals.Ask.may_right (p := 1) (by decide) (.head _) rfl .add).mp m) (by decide)
/-- In ranks a right is ended part by part, and each ending has its own list. -/
def ranksParts : List Record := [{ inKitchen with under := [1] }, { inGarden with under := [2] }, seat_ 1 0 5 0 1 [] [], { seat_ 2 0 5 0 1 [] [] with part := 2 }, out 21 0 5 [11] [1, 11] 1, out 22 0 5 [] [2, 12] 2]
theorem parts_ranks : let h := ranksParts.map Fact.record; (ranks .today).may h { inKitchen with under := [1] } .manage ∧ ¬ (ranks .today).may h { inGarden with under := [2] } .manage := by
  simp only [rankMay_right]; decide

/-! ## 3. It takes two -/

/-- **One alone changes nothing**, also from two devices. -/
theorem one_alone_ : let h := here [out 1 0 3 [] [], out 2 0 3 [] [1] everywhere 7]; (equal itTakesTwo).now h 3 everywhere .manage ∧ ¬ (equal itTakesTwo).open_ h 3 everywhere .manage := by
  have F : fine itTakesTwo [out 1 0 3 [] [], out 2 0 3 [] [1] everywhere 7] everywhere = true := by decide
  have ti : Timely (here [out 1 0 3 [] [], out 2 0 3 [] [1] everywhere 7]) := timely_all (l := [out 1 0 3 [] [], out 2 0 3 [] [1] everywhere 7]) (by decide)
  simp only [Equals.Ask.disputed_right F, Equals.Ask.manages_right F ti]; decide
/-- Bob says the same, having heard it. Then Dave is out for certain. -/
theorem two_agree : let h := here [out 1 0 3 [] [], out 2 1 3 [] [1]]; ¬ (equal itTakesTwo).now h 3 everywhere .manage ∧ ¬ (equal itTakesTwo).open_ h 3 everywhere .manage := by
  have F : fine itTakesTwo [out 1 0 3 [] [], out 2 1 3 [] [1]] everywhere = true := by decide
  have ti : Timely (here [out 1 0 3 [] [], out 2 1 3 [] [1]]) := timely_all (l := [out 1 0 3 [] [], out 2 1 3 [] [1]]) (by decide)
  simp only [Equals.Ask.disputed_right F, Equals.Ask.manages_right F ti]; decide
/-- **What one of the two names stays**, whoever was the last to agree. What neither names goes. -/
theorem two_name : let z := typed_ 31 3 1; let y := typed_ 32 3 1; let h := here [z, y, out 40 0 3 [41] [31, 32, 41], out 41 0 3 [31] [31, 32] 1, out 42 1 3 [] [40]]; (equal itTakesTwo).may h z .add ∧ ¬ (equal itTakesTwo).may h y .add :=
  ⟨(Equals.Ask.may_right (p := 1) (by decide) (.head _) rfl .add).mpr (by decide), fun m => absurd ((Equals.Ask.may_right (p := 1) (by decide) (.tail _ (.head _)) rfl .add).mp m) (by decide)⟩

/-- Alice wants Carol out, and Carol wants Alice out. Neither has any effect yet. -/
def halves : List Record := [out 1 0 2 [] [], out 2 2 0 [] []]
/-- Bob agrees with Alice, and Dave with Carol, and neither has heard of the other. -/
def bobAgrees : Record := out 3 1 2 [] [1, 2]
def daveAgrees : Record := out 4 3 0 [] [1, 2]
/-- **The places of Alice and Carol are open**, and Bob and Dave are certain. -/
theorem two_and_two : let h := here (daveAgrees :: bobAgrees :: halves); (equal itTakesTwo).open_ h 0 everywhere .manage ∧ (equal itTakesTwo).open_ h 2 everywhere .manage ∧ ¬ (equal itTakesTwo).open_ h 1 everywhere .manage ∧ ¬ (equal itTakesTwo).open_ h 3 everywhere .manage := by
  have F : fine itTakesTwo (daveAgrees :: bobAgrees :: halves) everywhere = true := by decide
  simp only [Equals.Ask.disputed_right F]; decide
/-- And the two end it together. -/
theorem two_end_it : let rows := in_ 8 3 0 [1, 2, 3, 4, 5, 6, 7] :: in_ 7 1 0 [1, 2, 3, 4, 5, 6] :: out 6 3 2 [] [1, 2, 3, 4, 5] :: out 5 1 2 [] [1, 2, 3, 4] :: daveAgrees :: bobAgrees :: halves
    (equal itTakesTwo).Undisputed (here rows) everywhere ∧ (equal itTakesTwo).now (here rows) 0 everywhere .manage ∧ ¬ (equal itTakesTwo).now (here rows) 2 everywhere .manage := by
  intro rows
  have F : fine itTakesTwo rows everywhere = true := by decide
  have ti : Timely (here rows) := timely_all (l := rows) (by decide)
  exact ⟨Equals.Ask.settled_right F (by decide), (Equals.Ask.manages_right F ti 0).mpr (by decide), fun n => absurd ((Equals.Ask.manages_right F ti 2).mp n) (by decide)⟩
/-- `time` says when each was signed. -/
theorem timely_by {l : List Record} (time : Name → Nat) (t : ∀ r ∈ l, ∀ n ∈ r.told, time n < time r.name) : Timely (l.map .record) := ⟨time, fun r a => by obtain ⟨_, m, e⟩ := List.mem_map.mp a.1; cases e; exact t r m⟩
/-- **Whoever hides this breaks `turns`.** `shown` alone does not ask for it, because Bob and Dave, whose words did it, did not put each other out. -/
theorem hushed_pair : ¬ FrankLaw.turns.holds (hushed (equal itTakesTwo)) := fun H => by
  have F : fine itTakesTwo halves everywhere = true := by decide
  have ti : Timely (here halves) := timely_all (l := halves) (by decide)
  have only : ∀ {r}, Head (here halves) r → r ∈ halves := fun a => listed_here a
  have pr : ∀ {s : Record}, s = bobAgrees ∨ s = daveAgrees → (hushed (equal itTakesTwo)).Proper (here halves) s .manage := fun {s} o => by
    refine ⟨by rcases o with rfl | rfl <;> rfl, trivial, fun n m => ?_, fun t a _ _ => ?_, by rcases o with rfl | rfl <;> decide, fun r a => ?_⟩
    · rcases o with rfl | rfl <;> exact absurd (show n ∈ ([] : List Name) from m) List.not_mem_nil
    · have := only ⟨.inl a.1, a.2⟩
      simp only [halves, List.mem_cons, List.not_mem_nil, or_false] at this
      rcases this with rfl | rfl <;> rcases o with rfl | rfl <;> decide
    · have := only a
      simp only [halves, List.mem_cons, List.not_mem_nil, or_false] at this
      rcases this with rfl | rfl <;> rcases o with rfl | rfl <;> decide
  have un := Equals.Ask.settled_right F (by decide)
  have no : ∀ w, w ∈ [1, 3] → ¬ (equal itTakesTwo).owner (here halves) everywhere (some w) := fun w m o => by
    have o := (Equals.Ask.owner_right F (some w)).mp o
    simp only [List.mem_cons, List.not_mem_nil, or_false] at m
    rcases m with rfl | rfl <;> exact absurd o (by decide)
  let ab := daveAgrees.hearing bobAgrees :: bobAgrees :: halves; let ba := bobAgrees.hearing daveAgrees :: daveAgrees :: halves
  have Fa : fine itTakesTwo ab everywhere = true := by decide
  have Fb : fine itTakesTwo ba everywhere = true := by decide
  refine H (h := here halves) (p := everywhere) (s := bobAgrees) (t := daveAgrees) (q := 2) (u := 0) (v := 0) ti ⟨fun _ => id, un.2⟩ rfl rfl (by decide) rfl rfl (pr (.inl rfl)) (pr (.inr rfl)) (by decide) (by decide) (by decide) (no 1 (by decide)) (no 3 (by decide)) fun k => ?_
  have a := (Equals.Ask.manages_right Fa (timely_all (l := ab) (by decide)) 0).mpr (by decide)
  exact absurd ((Equals.Ask.manages_right Fb (timely_by (l := ba) (fun n => if n = 3 then 5 else n) (by decide)) 0).mp (k.mp a)) (by decide)

section
variable (s : Record) (q : List Nat) (rest : List Record) (p : Part)
/-- From where somebody says something is asked of ranks, and never here. -/
theorem said_place (r : Record) : Equals.Ask.said ({ s with place := q } :: rest) p r = Equals.Ask.said (s :: rest) p r := by
  have go : ∀ P : Record → Bool, P { s with place := q } = P s → ((({ s with place := q } : Record) :: rest).filter P).map (·.name) = ((s :: rest).filter P).map (·.name) := fun P e => by
    rw [List.filter_cons, List.filter_cons, e]; split <;> rfl
  unfold Equals.Ask.said; congr 1
  · exact congrArg _ (go (fun m => m.managers == .nothing && Equals.Ask.spares (s :: rest) p r m) rfl)
  · exact go (fun m => !Equals.Ask.spares (s :: rest) p r m) rfl
theorem maybe_place (c : Choice) (Q : Ecrdt.Equal.Runs.Roll → Bool) : Equals.Ask.maybe c ({ s with place := q } :: rest) p Q = Equals.Ask.maybe c (s :: rest) p Q := by
  have e : (Equals.Ask.list c ({ s with place := q } :: rest) p).map (Equals.Ask.said ({ s with place := q } :: rest) p) = (Equals.Ask.list c (s :: rest) p).map (Equals.Ask.said (s :: rest) p) := by
    rw [show Equals.Ask.said ({ s with place := q } :: rest) p = Equals.Ask.said (s :: rest) p from funext fun r => said_place s q rest p r]
    unfold Equals.Ask.list; rw [List.filter_cons, List.filter_cons]
    show (if (s.part == c.list p) = true then _ else _ : List Record).map _ = (if (s.part == c.list p) = true then _ else _ : List Record).map _
    split <;> rfl
  unfold Equals.Ask.maybe Equals.Ask.rolls; rw [e]
end
/-- **And where two are alone, whoever hides it breaks `Able` as well.** Nobody's place is said to be open, and yet neither of the two can put the other out. -/
theorem hushed_not_able : ¬ (hushed (equal twoOfThem)).Able := fun A => by
  have F : fine twoOfThem crossing everywhere = true := by decide
  have ti : Timely (here crossing) := timely_all (l := crossing) (by decide)
  obtain ⟨h', ag, me, n, _, all | ⟨_, all⟩⟩ := A (here crossing) everywhere [] ti
  all_goals
    obtain rfl : h' = here crossing := by cases ag with | self => rfl | more _ _ _ _ _ _ none_ => exact absurd trivial (none_ 0)
  · exact all me n
  -- Whatever one of the two says about the other one now, it may be that they were out before.
  have fails : ∀ other, me ≠ other → (∀ q, fine twoOfThem ((out 9 me other [] [1, 2]).from_ q :: crossing) everywhere = true ∧ Equals.Ask.maybe twoOfThem ((out 9 me other [] [1, 2]).from_ q :: crossing) everywhere (·.has.contains other) = true) → False := fun other ne ok => by
    let s := out 9 me other [] [1, 2]
    have pr : (hushed (equal twoOfThem)).Proper (here crossing) s .manage := by
      have only : ∀ {r}, Head (here crossing) r → r = out 1 0 1 [] [] ∨ r = out 2 1 0 [] [] := fun a => by have := listed_here (l := crossing) a; simpa [crossing] using this
      refine ⟨rfl, trivial, fun k m => absurd (show k ∈ ([] : List Name) from m) List.not_mem_nil, fun t a _ _ => ?_, (by decide : 9 ∉ [] ++ [1, 2] ++ [] ++ []), fun r a => ?_⟩
      · rcases only ⟨.inl a.1, a.2⟩ with rfl | rfl; exact .head _; exact .tail _ (.head _)
      · rcases only a with rfl | rfl <;> exact ⟨(by decide : _ ≠ 9), (by decide : 9 ∉ ([] ++ [] ++ [] ++ [] : List Name))⟩
    obtain ⟨q, l, ag, e⟩ := (all s other .manage [] (fun _ => 0) rfl rfl (by simpa using ne.symm) rfl pr ⟨by simp, fun _ m => absurd m List.not_mem_nil⟩ (fun _ => .inl (Nat.le_refl 1)) fun _ m => absurd m List.not_mem_nil).1 [] rfl
      (fun o => by
        have := (Equals.Ask.owner_right F (some other)).mp o
        unfold Equals.Ask.owner Equals.Ask.maybe at this; rw [List.any_eq_true] at this
        obtain ⟨e, me, z⟩ := this
        have none_ : ∀ e ∈ (Equals.Ask.rolls twoOfThem crossing everywhere).2, e.owner = none := by
          have : (Equals.Ask.rolls twoOfThem crossing everywhere).2.all (fun e => e.owner == none) = true := by decide
          exact fun e m => beq_iff_eq.mp (List.all_eq_true.mp this e m)
        rw [none_ e me] at z; cases beq_iff_eq.mp z) (.inl rfl)
    have : l = [] := List.eq_nil_iff_forall_not_mem.mpr fun f m => by obtain ⟨_, _, w, _⟩ := ag f m; exact absurd w List.not_mem_nil
    subst this
    exact e.2.2.2.2.1 ((Equals.Ask.ask_right (ok q).1 (Equals.Ask.reads_has other)).2.mpr (ok q).2)
  have is : me = 0 ∨ me = 1 := by
    have := Equals.Ask.now_listed ((Equals.Ask.manages_right F ti me).mp n)
    rw [show (Equals.Ask.rolls twoOfThem crossing everywhere).2.flatMap (·.has) = [0, 1] by decide] at this
    simpa using this
  rcases is with rfl | rfl
  · exact fails 1 (by decide) fun q => ⟨rfl, (maybe_place (out 9 0 1 [] [1, 2]) q crossing everywhere _ _).trans (by decide)⟩
  · exact fails 0 (by decide) fun q => ⟨rfl, (maybe_place (out 9 1 0 [] [1, 2]) q crossing everywhere _ _).trans (by decide)⟩

/-! ## 4. The document is Alice's, and she hands it over

    This is what the rule for equal managers does with such words. **An application does not get that**: they are put aside before they reach it (`Handing.lean`), because one sheet of paper was enough, and a photograph of an old one as well (`Small.Owner.photograph`). -/

/-- She offers it to Bob. It is still hers. He takes it, and it is his. -/
theorem handed_over : ((equal alices).owner (here [hands 1 0 1 []]) everywhere (some 0) ∧ ¬ (equal alices).owner (here [hands 1 0 1 []]) everywhere (some 1)) ∧
    (equal alices).owner (here [hands 1 0 1 [], hands 2 1 1 [1]]) everywhere (some 1) ∧ ¬ (equal alices).owner (here [hands 1 0 1 [], hands 2 1 1 [1]]) everywhere (some 0) := by
  have F1 : fine alices [hands 1 0 1 []] everywhere = true := by decide
  have F2 : fine alices [hands 1 0 1 [], hands 2 1 1 [1]] everywhere = true := by decide
  simp only [Equals.Ask.owner_right F1, Equals.Ask.owner_right F2]; decide
/-- From then on she cannot put him out, and he can put her out. -/
theorem after_handing : (equal alices).now (here [hands 1 0 1 [], hands 2 1 1 [1], out 3 0 1 [] [1, 2]]) 1 everywhere .manage ∧ ¬ (equal alices).now (here [hands 1 0 1 [], hands 2 1 1 [1], out 3 1 0 [] [1, 2]]) 0 everywhere .manage := by
  have F1 : fine alices [hands 1 0 1 [], hands 2 1 1 [1], out 3 0 1 [] [1, 2]] everywhere = true := by decide
  have F2 : fine alices [hands 1 0 1 [], hands 2 1 1 [1], out 3 1 0 [] [1, 2]] everywhere = true := by decide
  have t1 : Timely (here [hands 1 0 1 [], hands 2 1 1 [1], out 3 0 1 [] [1, 2]]) := timely_all (l := [hands 1 0 1 [], hands 2 1 1 [1], out 3 0 1 [] [1, 2]]) (by decide)
  have t2 : Timely (here [hands 1 0 1 [], hands 2 1 1 [1], out 3 1 0 [] [1, 2]]) := timely_all (l := [hands 1 0 1 [], hands 2 1 1 [1], out 3 1 0 [] [1, 2]]) (by decide)
  simp only [Equals.Ask.manages_right F1 t1, Equals.Ask.manages_right F2 t2]; decide
/-- On two devices she offers it to Bob and to Carol, and each takes it. Then it is Bob's or Carol's, and nobody can say. Who manages is not open. -/
theorem handed_twice : let h := here [hands 1 0 1 [], hands 2 0 2 [], hands 3 1 1 [1], hands 4 2 2 [2]]; (equal alices).owner h everywhere (some 1) ∧ (equal alices).owner h everywhere (some 2) ∧ ¬ (equal alices).owner h everywhere (some 0) ∧
    ∀ w ∈ [0, 1, 2], ¬ (equal alices).open_ h w everywhere .manage := by
  have F : fine alices [hands 1 0 1 [], hands 2 0 2 [], hands 3 1 1 [1], hands 4 2 2 [2]] everywhere = true := by decide
  simp only [Equals.Ask.owner_right F, Equals.Ask.disputed_right F]; decide
/-- **Until she has said something that names it, whoever handed it over can take that back.** A day later she says that she had put Bob out before. She was the owner then, so she is believed, and nothing is even open. So whoever takes a document over would have to ask for that word, and for one that is for good (`Word.lasts`): an ordinary yes is gone as soon as she begins again with her sheet. -/
theorem taken_back_ : let h := here [hands 1 0 1 [], hands 2 1 1 [1], out 3 0 1 [] []]; (equal alices).owner h everywhere (some 0) ∧ ¬ (equal alices).now h 1 everywhere .manage ∧ (equal alices).Undisputed h everywhere := by
  have F : fine alices [hands 1 0 1 [], hands 2 1 1 [1], out 3 0 1 [] []] everywhere = true := by decide
  have ti : Timely (here [hands 1 0 1 [], hands 2 1 1 [1], out 3 0 1 [] []]) := timely_all (l := [hands 1 0 1 [], hands 2 1 1 [1], out 3 0 1 [] []]) (by decide)
  exact ⟨(Equals.Ask.owner_right F _).mpr (by decide), fun n => absurd ((Equals.Ask.manages_right F ti 1).mp n) (by decide), Equals.Ask.settled_right F (by decide)⟩

/-! ## 5. One manager throws out the work of others -/

def recipe : Record := typed_ 13 1 1
/-- **Mallory puts Bob out and names nothing.** Then Alice throws Mallory out, with all that he did. Bob's recipe does not come back by that where all are equal. -/
def vandal : List Record := [recipe, out 22 5 1 [] [13], out 23 0 5 [] [22]]
theorem vandal_equal : ¬ (equal withMallory).may (here vandal) recipe .add := fun m => absurd ((Equals.Ask.may_right (p := 1) (by decide) (.head _) rfl .add).mp m) (by decide)
/-- **But she can take it in again, with Bob's name on it**: she lets him add things there, and that permission names the recipe. If he is to stay out, she ends that right once more and names it again. -/
theorem taken_in : (equal withMallory).may (here (lets 24 0 1 .add [13] [22, 23] 1 :: vandal)) recipe .add ∧ let h := here (ends_ 25 0 1 .add [13] [22, 23, 24] 1 :: lets 24 0 1 .add [13] [22, 23] 1 :: vandal);
    (equal withMallory).may h recipe .add ∧ ¬ (equal withMallory).now h 1 1 .add := by
  refine ⟨(Equals.Ask.may_right (p := 1) (by decide) (by decide) rfl .add).mpr (by decide), (Equals.Ask.may_right (p := 1) (by decide) (by decide) rfl .add).mpr (by decide), fun n => ?_⟩
  exact absurd ((Equals.Ask.now_right (p := 1) (by decide) (by decide) 1).mp n) (by decide)
/-- In ranks it comes back by itself, because the word that took it away is gone. -/
def vandalRanks : List Record := [{ recipe with under := [2] }, seat_ 1 0 5 0 1 [] [], seat_ 2 5 1 1 2 [1] [1], from_ (out 22 5 1 [] [1, 2, 13] 1) 1 [1], seat_ 3 0 1 0 2 [] [1, 2, 22], out 23 0 5 [22] [1, 2, 3, 22] 1]
theorem vandal_ranks : ¬ rankMay (vandalRanks.take 4) { recipe with under := [2] } .add = true := by decide

/-! ## 6. A signature in somebody else's name

    Mallory's device is number 13, and Alice's is number 1. He writes "Alice" into a word that puts Bob out, and into a letter. -/
def named : Who → Device → Prop := fun w d => d = w + 1
def forgedOut : Record := { out 1 0 1 [] [] with device := 13 }
def forgedLetter : Record := { typed_ 2 0 1 with device := 13 }
/-- **With devices in front neither is evidence of anything**, whoever decides behind them. So it is as if nothing had been signed, and that holds for both kinds of managers. -/
theorem forged (secret : Who → Key) (a : Deciding) : let h : List Fact := [.record forgedOut, .record forgedLetter]; (∀ w p x, (devices named secret a).now h w p x ↔ a.now [] w p x) ∧ (∀ r x, r = forgedOut ∨ r = forgedLetter → ¬ (devices named secret a).may h r x) ∧ ¬ (devices named secret a).counts h forgedOut := by
  intro h
  have two : ∀ {r s}, r = forgedOut ∨ r = forgedLetter → Here (.record r :: h) s → s = forgedOut ∨ s = forgedLetter := fun {r s} o x => by
    have := x.1; simp only [h, List.mem_cons, List.not_mem_nil, or_false, Fact.record.injEq] at this
    rcases this with rfl | rfl | rfl
    · exact o
    · exact .inl rfl
    · exact .inr rfl
  have no : ∀ {r}, r = forgedOut ∨ r = forgedLetter → ¬ (ownDevices named secret).keeps h r := fun {r} o k => by
    have rn : r.run = none := by rcases o with rfl | rfl <;> rfl
    have c := Mine.kept_came k fun x => x.1.1 rn
    have d13 : r.device = 13 := by rcases o with rfl | rfl <;> rfl
    have w0 : r.who = 0 := by rcases o with rfl | rfl <;> rfl
    rw [d13, w0] at c
    generalize q : (13 : Device) = d at c
    cases c with
    | first _ is => subst q; exact absurd (show (13 : Nat) = 0 + 1 from is) (by decide)
    | letIn s _ _ x _ _ b => rcases two o x.1 with rfl | rfl <;> cases b
    | again s _ _ x _ b => rcases two o x.1 with rfl | rfl <;> cases b
  have empty : (ownDevices named secret).sift h = [] := List.eq_nil_iff_forall_not_mem.mpr fun f m => by
    have ⟨i, o⟩ := Sieve.mem_sift.mp m
    have : f = .record forgedOut ∨ f = .record forgedLetter := by simpa [h] using i
    rcases this with rfl | rfl
    · exact no (.inl rfl) (o _ (.inl rfl))
    · exact no (.inr rfl) (o _ (.inl rfl))
  exact ⟨fun w p x => by show a.now ((ownDevices named secret).sift h) w p x ↔ _; rw [empty], fun r x o m => no o m.1.1, fun c => no (.inl rfl) c.1⟩

/-! ## 7. Who leaves out what they had heard

    Bob lets Dana in to manage, and she is number 4. Alice, who has heard that, puts him out with all he did. Then his word does not count any more, and Dana manages all the same: whom somebody let in stays. Now she types a letter, and names every word that counts. She leaves
    out the one by which she is there. -/
def danaComes : List Record := [out 2 0 1 [] [1], in_ 1 1 4 []]
def herLetter : Record := typed_ 5 4 everywhere [] [2]
/-- **So the first words of `Cited` were false where all managers are equal**: it is not enough to name every word that counts. A device names every word that it has heard (`Deciding.Proper`). -/
theorem cited_was_false : ¬ ∀ {h w p x r}, (equal four).now h w p x → r.who = w → r.part = p → (equal four).acts h w r.device → ¬ Here h r → (∀ n ∈ (equal four).cites h w p x, n ∈ r.under) →
    (∀ s, (equal four).counts h s → Near p s.part → s.name ∈ r.heard) → (equal four).may h r x := fun all => by
  have F : fine four danaComes everywhere = true := by decide
  have only : ∀ {r}, Here (here danaComes) r → r = out 2 0 1 [] [1] ∨ r = in_ 1 1 4 [] := fun a => by have := listed_here (l := danaComes) ⟨.inl a.1, a.2⟩; simpa [danaComes] using this
  have act : ¬ herLetter.isWord := fun ⟨_, e⟩ => by cases e
  have m := all (h := here danaComes) (w := 4) (p := everywhere) (x := .add) (r := herLetter) ((Equals.Ask.now_right F (by decide) 4).mpr (by decide)) rfl rfl trivial (fun a => by rcases only a with e | e <;> cases e)
    (fun n m => absurd (show n ∈ ([] : List Name) from m) List.not_mem_nil) fun s c _ => by
      rcases only c.1 with rfl | rfl
      · exact .head _
      · -- What Bob had said does not count.
        obtain ⟨_, v, b, k⟩ := c; cases b
        exact absurd ((Equals.Ask.may_right F (r := in_ 1 1 4 []) (.tail _ (.head _)) rfl .manage).mp (k .manage rfl)) (by decide)
  -- That she had typed it changes nothing by itself, because of the two words one maker had heard of the other.
  have quiet := Equals.calm (c := four) (h := here danaComes) act fun a b ha hb _ _ => by
    rcases only ha.1 with rfl | rfl <;> rcases only hb.1 with rfl | rfl
    · exact .inl (.inl rfl)
    · exact .inl (.inr (.inl (.head _)))
    · exact .inr (.inr (.inl (.head _)))
    · exact .inl (.inl rfl)
  have m := (((Equals.equal_lawful four).still act quiet).2.1 herLetter |>.1 .add).1.mpr m
  exact absurd ((Equals.Ask.may_right (c := four) (rows := herLetter :: danaComes) (p := everywhere) (by decide) (.head _) rfl .add).mp m) (by decide)
end Ecrdt.One.Played
