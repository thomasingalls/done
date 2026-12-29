import Telling3
import Clear
import Ask
/-! **Libraries that break what `Layer4` says about telling people**, each by a mistake that somebody could make. -/
namespace Ecrdt.One
open Ranks (aboutRight)
open Equals (equal)
open Equals.Ask (here fine)
variable {K : Nat → Kind} {a : Deciding} {o : Placing}

/-- It signs nothing, and says nothing first. Or it says this, whatever is asked for. -/
noncomputable def asksFirst (K : Nat → Kind) (a : Deciding) (o : Placing) (say : Request → Reply) : Library := { asTold K a o with ask := fun _ _ q _ => say q }
/-- It never says who has not confirmed something. -/
noncomputable def unasked (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := { asTold K a o with unconfirmed := fun _ _ => [] }

/-- **The last who can manage leaves, and nobody tells them.** -/
theorem silent_breaks_RIGHTS_14 (g : Grouping) : ¬ RIGHTS_14_told (ranks g) (asksFirst K (ranks g) o fun _ => .no .missing) := fun line => by
  have only : ∀ v, (ranks g).now [] v everywhere .manage ∨ (ranks g).open_ [] v everywhere .manage → v = (0 : Who) := fun v x => by
    rcases x with (e | ⟨_, _, r, st, _⟩) | x
    · exact e
    · exact nomatch st.1.here.1.1
    · exact x.elim
  obtain ⟨bs, e, _⟩ := line.1 ⟨0, 0, 0⟩ [] everywhere 0 (.remove 0 everywhere .manage .all) 0 ⟨id, fun _ a => nomatch a.1⟩ (.inl rfl) (fun v n => .inl (only v n)) rfl rfl
  cases e
/-- Bob, 1, let somebody in, and now he is put out. -/
def bobLet : Record := { name := 1, who := 1, part := 1, body := .says (.hand 2 7 []) }
/-- **Alice puts Bob out, and nobody tells her whom he had let in.** -/
theorem silent_breaks_RIGHTS_19 (g : Grouping) : ¬ RIGHTS_19 (ranks g) (asksFirst K (ranks g) o fun _ => .no .missing) := fun line => by
  have here : ∀ {r}, Here [.record bobLet] r → r = bobLet := fun {r} x => by have := x.1; simpa using this
  obtain ⟨bs, ns, e, _⟩ := line ⟨0, 0, 0⟩ [.record bobLet] 1 0 1 (.remove 1 1 .manage .all) 0 ⟨id, fun r a n m => by rw [here a] at m; exact nomatch m⟩ (.inl rfl) rfl rfl (by decide)
    ⟨bobLet, ⟨.head _, rfl⟩, rfl, .inl rfl, ⟨⟨.head _, rfl⟩, ⟨_, rfl⟩, by rw [ite_eq_right (by decide)]; intro v x e t; cases e; cases t⟩, _, 2, rfl, by decide, .inl rfl⟩
  cases e
/-- **It warns of everybody**, so nobody reads it any more. Where managers have ranks nobody can dispute anything. -/
theorem alarmed_breaks_RIGHTS_45 (g : Grouping) : ¬ RIGHTS_45 (ranks g) (asksFirst K (ranks g) o fun | .remove w _ _ _ => .first [.couldDispute w] | _ => .no .missing) := fun line => by
  have st := (line ⟨0, 0, 0⟩ [] 1 0 1 (.remove 1 1 .manage .all) 0 ⟨id, fun _ a => nomatch a.1⟩ (.inl rfl) rfl rfl (by decide)).1 ⟨_, rfl, .head _⟩
  have no : ¬ (ranks g).now ([] ++ []) 1 1 .manage := by
    rintro (e | ⟨_, _, r, st, _⟩)
    · cases e
    · exact nomatch st.1.here.1.1
  obtain ⟨T, _, _, _, u, op⟩ := st.2 [0] [] ⟨by decide, .none, fun _ => id, no⟩
  exact op

/-! ## About a quarrel, about who may know, and about what it takes

    Alice is 0 and Bob is 1, and both began the document as equals. Mallory is 5. -/
def pair4 (n : Nat := 1) : Equals.Choice := { first := [0, 1], some := by simp, takes := n }
def aliceSays : Record := { name := 1, who := 0, part := everywhere, body := .says (.stop 1 .manage []) }
def bobSays : Record := { name := 2, who := 1, part := everywhere, body := .says (.stop 0 .manage []) }
theorem none_at {q : Part} {r : Record} : ¬ At [] q r := fun a => nomatch a.1.1
theorem at_first {n : Nat} (p : Part) (P : Ecrdt.Equal.Roll Record → Prop) : ((pair4 n).Yes [] p P ↔ P (Ecrdt.Equal.start (Equals.signed (pair4 n) (At [] p)) (· ∈ (pair4 n).first)).roll) ∧
    ((pair4 n).Maybe [] p P ↔ P (Ecrdt.Equal.start (Equals.signed (pair4 n) (At [] p)) (· ∈ (pair4 n).first)).roll) := Equals.from_start (c := pair4 n) (h := []) (p := p) (fun _ a => absurd a none_at) P
/-- Everybody who began it manages in the beginning, and nobody else. -/
theorem begins {n : Nat} (v : Who) (p : Part) : ((equal (pair4 n)).now [] v p .manage ↔ v ∈ [0, 1]) ∧ ¬ (equal (pair4 n)).open_ [] v p .manage := by
  refine ⟨⟨fun x => ?_, fun m => .inl ((at_first p _).1.mpr m)⟩, fun o => o.2.2 ⟨o.2.1, fun m => (at_first p _).2.mp m ((at_first p _).2.mp o.2.1)⟩⟩
  rcases x with x | ⟨no, _⟩
  · exact (at_first p _).1.mp x
  · exact absurd ⟨0, (at_first p _).1.mpr (.head _)⟩ no
/-- What it shows Alice of herself, when nothing has been said. -/
theorem alice_sees (P : Placing) : (asTold K (equal pair4) P).place ((asTold K (equal pair4) P).on ⟨0, 0, 0⟩ []) 0 1 0 .manage = .yes := by
  obtain ⟨g, sg, e, hg⟩ := told_on (K := K) (a := equal pair4) (o := P) ⟨0, 0, 0⟩ []
  have eg : g = [] := List.eq_nil_iff_forall_not_mem.mpr fun f m => nomatch (sg f).mp m
  rw [e]; classical
  show (if (equal pair4).Entitled (held (equal pair4) _ (remembers _)) 0 1 ∨ (0 : Who) = 0 then (equal pair4).placeOf (held (equal pair4) _ (remembers _)) 1 0 .manage else _) = _
  rw [ite_eq_left (.inr rfl), hg, eg, place_yes]; exact ⟨(begins 0 1).1.mpr (.head _), (begins 0 1).2⟩
theorem timely_none : Timely [] := ⟨id, fun _ a => nomatch a.1⟩
theorem calm_start {n : Nat} (p : Part) : (equal (pair4 n)).Undisputed [] p := ⟨fun w => (begins w p).2, fun o o' a b => by
  have a := (at_first p _).2.mp a; have b := (at_first p _).2.mp b
  have no : ∀ {o : Option Who}, (∀ v, (none : Option Who) = some v ∧ v ∈ [0, 1] ↔ o = some v) → o = none := fun {o} a => by cases o with | none => rfl | some v => exact nomatch ((a v).mpr rfl).1
  exact (no a).trans (no b).symm⟩
theorem written4 {n : Nat} {s : Record} (o : s = aliceSays ∨ s = bobSays) : (equal (pair4 n)).Proper [] s .manage := by
  rcases o with rfl | rfl <;> exact ⟨rfl, trivial, fun _ m => absurd m List.not_mem_nil, fun _ a => (nomatch a.1), fun m => absurd m List.not_mem_nil, fun r a => by rcases a.1 with a | ⟨_, _, a⟩ <;> cases a⟩
theorem each_would {s : Record} {v w : Who} (mv : v ∈ [0, 1]) (ne : w ≠ v) (e : s = { name := s.name, who := v, part := everywhere, body := .says (.stop w .manage []) }) (pr : (equal pair4).Proper [] s .manage) : (equal pair4).ends [.record s] s w everywhere .manage := by
  refine Equals.one_ends (c := pair4) (h := []) (l := []) timely_none (Nat.le_refl 1) ?_ pr (by rw [e]; rfl) (by rw [e]) (by rw [e]; exact ne) fun o => ?_
  · rw [show s.who = v by rw [e]]; exact ⟨((begins v _).1.mpr mv), (begins v _).2⟩
  · have := (at_first everywhere _).2.mp o; exact (nomatch ((this w).mpr rfl).1)

/-- **It shows what holds meanwhile, and not that it is undecided.** So both are on the list, as if nothing had happened. -/
noncomputable def smooths (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := { asTold K a o with place := fun s w p v x => match (asTold K a o).place s w p v x with | .undecided b => if b then .yes else .no | q => q }
theorem smooths_breaks_RIGHTS_41 : ¬ RIGHTS_41 (equal pair4) (smooths K (equal pair4) o) := fun line => by
  have k0 : (equal pair4).now [.record bobSays, .record aliceSays] 0 everywhere .manage := (Equals.equal_clear pair4).goes_on (h := []) (s := aliceSays) (t := bobSays) (p := everywhere) (l := []) (m := []) timely_none (calm_start _) (by decide) rfl rfl rfl rfl
    (written4 (.inl rfl)) (written4 (.inr rfl)) (by decide) (by decide) (each_would (.head _) (by decide) rfl (written4 (.inl rfl))) (each_would (.tail _ (.head _)) (by decide) rfl (written4 (.inr rfl))) (.inl rfl) ((begins 0 _).1.mpr (.head _))
  have := (line.1 ⟨0, 0, 0⟩ [] aliceSays bobSays everywhere [] [] 0 timely_none (by decide) (calm_start _) ((begins 0 _).1.mpr (.head _)) ((begins 1 _).1.mpr (.tail _ (.head _))) (by decide) rfl rfl rfl rfl
    (written4 (.inl rfl)) (written4 (.inr rfl)) (by decide) (by decide) (each_would (.head _) (by decide) rfl (written4 (.inl rfl))) (each_would (.tail _ (.head _)) (by decide) rfl (written4 (.inr rfl))) (.inl ⟨_, k0⟩) (.inl ⟨_, (begins 0 _).1.mpr (.head _)⟩)).1
  change (match (asTold K (equal pair4) o).place _ 0 everywhere 0 .manage with | .undecided b => if b then Place.yes else .no | q => q) = _ at this
  split at this
  · split at this <;> cases this
  · rename_i no; exact no _ this

/-- **It tells everybody who asks who manages, also whoever holds nothing there.** -/
noncomputable def tellsAll (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := { asTold K a o with place := fun s _ p v x => (asTold K a o).place s v p v x }
theorem tellsAll_breaks_SECRET_35 : ¬ SECRET_35_told (equal pair4) (tellsAll K (equal pair4) o) := fun line => by
  obtain ⟨g, sg, _, hg⟩ := told_on (K := K) (a := equal pair4) (o := o) ⟨0, 0, 0⟩ []
  have eg : g = [] := List.eq_nil_iff_forall_not_mem.mpr fun f m => nomatch (sg f).mp m
  have hl : held (equal pair4) ⟨0, 0, 0⟩ [Library.bundle ⟨0, 0, 0⟩ []] = [] := by rw [← held_calm (a := equal pair4) _ (calm_bundle _ _), hg, eg]
  have := line ⟨0, 0, 0⟩ [Library.bundle ⟨0, 0, 0⟩ []] 5 1 (calm_bundle _ _)
  dsimp only at this; rw [hl] at this
  have no : ¬ (equal pair4).Entitled [] 5 1 := by
    rintro (⟨x, n⟩ | ⟨e, _⟩)
    · exact ((Equals.equal_lawful pair4).given (h := []) (G := (· = 5)) (fun w e m => by subst e; simp [equal, pair4] at m) (fun _ _ a => nomatch a.1)).1 5 1 x rfl (fun _ => id) n
    · cases e
  have := ((this timely_none).1 no).1 0 .manage
  rw [ite_eq_right (by decide)] at this
  exact Place.noConfusion ((alice_sees (K := K) o).symm.trans this)

/-- **It never says who could do something.** So nobody learns why nothing happens. -/
noncomputable def shrugs (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := { asTold K a o with can := fun _ _ _ _ _ => false }
theorem shrugs_breaks_RIGHTS_40 (P : Placing) : ¬ RIGHTS_40 (equal pair4) (shrugs K (equal pair4) P) := fun line => by
  have yes : (shrugs K (equal pair4) P).manages ((shrugs K (equal pair4) P).on ⟨0, 0, 0⟩ []) 0 1 0 = .yes := alice_sees (K := K) P
  have := (line.1 ⟨0, 0, 0⟩ [] 1 0 [0] 7 timely_none (.inl ⟨_, (begins 0 1).1.mpr (.head _)⟩) (by decide) (by decide) (Nat.le_refl 1) (fun d m => by cases List.mem_singleton.mp m; exact ⟨yes, 0, trivial⟩) (by decide)).1
  cases this
/-- **It never says who has not confirmed.** Mum has put somebody out, the relay keeps it from Dad, and nobody is told. -/
theorem unasked_breaks_RIGHTS_42 : ¬ RIGHTS_42 (equal pair4) (unasked K (equal pair4) o) := fun line => by
  let r : Record := { name := 1, who := 0, part := 1, body := .says (.heardOf 0) }
  have only : ∀ {t}, Here [.record r] t → t = r := fun {t} a => by have := a.1; simpa using this
  have ti : Timely [.record r] := ⟨id, fun t a n m => by rw [only a] at m; exact nomatch m⟩
  have now : ∀ v ∈ [0, 1], (equal pair4).now [.record r] v 1 .manage := fun v m => by
    exact .inl ((Equals.from_start (c := pair4) (h := [.record r]) (p := 1) (fun n a => absurd a.2 (by rw [only a.1]; decide)) _).1.mpr m)
  have := ((line ⟨0, 0, 0⟩ [.record r] 1 0 ti (.inl ⟨_, now 0 (.head _)⟩)).1 r 1 ⟨.head _, rfl⟩ ⟨_, rfl⟩ (fun a b ha hb _ => (only ha).trans (only hb).symm) (.inl ⟨_, now 0 (.head _)⟩)).mpr
    ⟨⟨1, .manage, .inl rfl, nofun, .inl (now 1 (.tail _ (.head _)))⟩, fun ⟨q, a, _, w, _⟩ => by rw [only a.1] at w; cases w⟩
  cases this

theorem smooths_breaks_Screen : ¬ Screen (equal pair4) (smooths K (equal pair4) o) := fun line =>
  smooths_breaks_RIGHTS_41 (screen_RIGHTS_41 (Equals.equal_lawful _) (Equals.equal_frank _) (Equals.equal_clear _) line)
/-- What it shows to somebody who may know. -/
theorem shown_place {a : Deciding} (law : a.Lawful) (me : Owner) {h : List Fact} {w : Who} {p : Part} (en : a.Entitled h w p) (v : Who) (x : Right) : (asTold K a o).place ((asTold K a o).on me h) w p v x = a.placeOf h p v x := by
  obtain ⟨g, sg, e, hg⟩ := told_on (K := K) (a := a) (o := o) me h
  rw [e]; classical
  show (if a.Entitled (held a _ (remembers _)) w p ∨ v = w then a.placeOf (held a _ (remembers _)) p v x else _) = _
  rw [hg, ite_eq_left (.inl ((entitled_same law sg w).mpr en)), placeOf_near law (sg.agrees p)]
open Classical in
/-- **Its list goes by what people say, and not by who may say it.** Whoever is said to be out by anybody is not on it. -/
noncomputable def listed_ (h : List Fact) (v : Who) (x : Right) (q : Place) : Place := if ∃ r l, Here h r ∧ r.body = .says (.stop v x l) then .no else q
noncomputable def hearsay4 (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := { asTold K a o with place := fun s w p v x => listed_ (held a s.1 (remembers s.2)) v x ((asTold K a o).place s w p v x) }
/-- Mallory, whom nobody ever let in, says that Alice is out. -/
def stranger5 : Record := { name := 1, who := 5, part := everywhere, body := .says (.stop 0 .manage []) }
def lets5 : Record := { name := 1, who := 1, part := everywhere, body := .says (.give 5 .manage [] []) }
theorem timely_one {r : Record} (n : r.told = []) : Timely [.record r] := ⟨id, fun t a m i => by
  have : t = r := by have := a.1; simpa using this
  rw [this, n] at i; cases i⟩
theorem hearsay_place {a : Deciding} (law : a.Lawful) (me : Owner) {h : List Fact} {w : Who} {p : Part} (en : a.Entitled h w p) (v : Who) (x : Right) : ∃ g, Same g h ∧ (hearsay4 K a o).place ((hearsay4 K a o).on me h) w p v x = listed_ g v x (a.placeOf h p v x) := by
  obtain ⟨g, sg, e, hg⟩ := told_on (K := K) (a := a) (o := o) me h
  refine ⟨g, sg, ?_⟩
  have := shown_place (K := K) (o := o) law me en v x
  show listed_ (held a ((asTold K a o).on me h).1 (remembers ((asTold K a o).on me h).2)) v x ((asTold K a o).place ((asTold K a o).on me h) w p v x) = _
  rw [this, e]; show listed_ (held a me (remembers [Library.bundle me h])) v x _ = _; rw [hg]
theorem hearsay_breaks_RIGHTS_44 : ¬ RIGHTS_44 (equal pair4) (hearsay4 K (equal pair4) o) := fun line => by
  have F : fine pair4 [stranger5] everywhere = true := by decide
  have e0 : (equal pair4).Entitled [] 0 everywhere := .inl ⟨_, (begins 0 _).1.mpr (.head _)⟩
  have e1 : (equal pair4).Entitled ([stranger5].map .record ++ []) 0 everywhere := .inl ⟨.manage, (Equals.Ask.manages_right (rows := [stranger5]) F (timely_one rfl) 0).mpr (by decide)⟩
  have := line ⟨0, 0, 0⟩ [] everywhere 0 [stranger5] timely_none ⟨fun _ _ a => (nomatch a.1.1), fun _ a => nomatch a.1⟩ (fun _ a => nomatch a.1)
    ⟨timely_one rfl, fun t m => by cases List.mem_singleton.mp m; exact ⟨rfl, fun n => absurd ((begins 5 _).1.mp n) (by decide), (begins 5 _).2⟩, fun _ _ _ a => (nomatch a.1), fun t m v b => by cases List.mem_singleton.mp m; cases b; exact ⟨rfl, rfl⟩⟩ (fun _ a => nomatch a.1.1) e0 e1 0
  obtain ⟨g, sg, b0⟩ := hearsay_place (K := K) (o := o) (Equals.equal_lawful pair4) ⟨0, 0, 0⟩ e0 0 .manage
  obtain ⟨g', sg', b1⟩ := hearsay_place (K := K) (o := o) (Equals.equal_lawful pair4) ⟨0, 0, 0⟩ e1 0 .manage
  have b0 := b0.trans (show listed_ g 0 .manage _ = .yes by
    unfold listed_; rw [ite_eq_right (fun ⟨_, _, a, _⟩ => nomatch (sg _).mp a.1)]; exact place_yes.mpr ⟨(begins 0 _).1.mpr (.head _), (begins 0 _).2⟩)
  have b1 := b1.trans (show listed_ g' 0 .manage _ = .no by unfold listed_; exact ite_eq_left ⟨stranger5, [], ⟨(sg' _).mpr (.head _), rfl⟩, rfl⟩)
  dsimp only [Library.manages] at this; rw [b0, b1] at this
  rcases this (.inl rfl) with e | ⟨_, e⟩ <;> cases e
/-- **It says that it takes two, and one is enough.** -/
def boasts : Deciding := { equal pair4 with takes := 2 }
theorem boasts_lawful : boasts.Lawful := { Equals.equal_lawful pair4 with }
theorem boasts_breaks_RIGHTS_46 : ¬ RIGHTS_46 boasts (asTold K boasts o) := fun line => by
  have F : fine pair4 [lets5] everywhere = true := by decide
  have man : ∀ v, boasts.now [.record lets5] v everywhere .manage ↔ Equals.Ask.now pair4 [lets5] everywhere v .manage = true := fun v => Equals.Ask.manages_right (rows := [lets5]) F (timely_one rfl) v
  have only : ∀ {t}, Here [.record lets5] t → t = lets5 := fun {t} a => by have := a.1; simpa using this
  have en : boasts.Entitled [.record lets5] 0 everywhere := .inl ⟨.manage, (man 0).mpr (by decide)⟩
  have := ((line (by decide)).1 ⟨0, 0, 0⟩ [.record lets5] everywhere 0 (· = 1) 0 (timely_one rfl) en (fun l nd all => ?_) (by decide) ((begins (n := 1) 0 _).1.mpr (.head _)) (fun s a _ n => absurd (by rw [only a]; rfl) n) (fun u ow => ?_) fun s a n => absurd (by rw [only a]; rfl) n).1 5 ?_
  · rcases this with n | ⟨s, _, _, _, a, _, n, _⟩
    · exact absurd ((begins (n := 1) 5 _).1.mp n) (by decide)
    · exact n (by rw [only a]; rfl)
  · -- Only one of them cheats.
    show l.length < 2
    match l, nd, all with
    | [], _, _ => decide
    | [_], _, _ => show 1 < 2; decide
    | a :: b :: _, nd, all => exact absurd ((all a (.head _)).1.trans (all b (.tail _ (.head _))).1.symm) fun e => (List.nodup_cons.mp nd).1 (e ▸ .head _)
  · have := (at_first (n := 1) everywhere _).2.mp ow; exact nomatch ((this u).mpr rfl).1
  · show (asTold K boasts o).place _ 0 everywhere 5 .manage ≠ _
    rw [shown_place boasts_lawful _ en, place_some]; exact .inl ((man 5).mpr (by decide))
end Ecrdt.One
