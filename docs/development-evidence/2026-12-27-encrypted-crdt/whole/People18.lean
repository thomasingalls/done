import People17
import People6
import Letting
/-! **More of what the attacks on the fourth layer found** (see `People17`): rules and libraries that kept every line, each with the statement that refuses it now. And one thing that no rule can help. -/
namespace Ecrdt.One.Small
open Equals (Choice equal)
open Equals.Ask (here fine)

/-! ## Whoever began a document alone can always take it back

    Mallory began it alone, and let in others. He was put out years ago, everybody has confirmed it, and all that he did was to stay. Then he says "I begin again", with his own recovery secret, and lists nothing. So nothing that he ever signed is evidence any more, also that Alice manages. She was the one who had put him out, and she never managed. Neither did anybody whom she let in.

    **No rule can help against that as long as nobody else vouches for anything.** A thief who has Alice's phone lets himself in, puts her out, and a friend of his confirms it. Then she begins again with her sheet, lists nothing of what he did, and has to have her document back (JOIN-14). That is the very same history, with other names. So people are told (`RIGHTS_45_devices`), and are offered to go on in a new document that several begin. Question 9 says what else there is. -/
namespace Founder
/-- Mallory, 5, began it. How many it takes, and whether parts have lists of their own, makes no difference. -/
def alone (takes : Nat) (own : Part → Bool) : Choice := { first := [5], some := by simp, takes := takes, own := own }
/-- On a new device of his. It lists nothing. -/
def again (n : Name) (d : Device) (heard : List Name) : Record := { name := n, device := d, who := 5, part := everywhere, heard := heard, body := .says (.begin_ 105 []) }
section
variable {h T : List Fact} {n : Name} {d : Device} {heard : List Name} (plain : ∀ s, Here h s → s.who = 5 → ¬ s.always) (new : ∀ s, Here h s → n ∉ s.heard) (others : ∀ s, Here T s → s.who ≠ 5)
include plain others in
theorem his {s : Record} (a : Here (T ++ .record (again n d heard) :: h) s) (e : s.who = 5) (al : s.always) : s = again n d heard := by
  rcases List.mem_append.mp a.1 with m | m
  · exact absurd e (others s ⟨m, a.2⟩)
  · rcases List.mem_cons.mp m with q | m
    · cases q; rfl
    · exact absurd al (plain s ⟨m, a.2⟩ e)
include plain new others in
/-- **Of all that he ever signed only this word is evidence.** -/
theorem only_this {s : Record} (a : Here (sieve.sift (T ++ .record (again n d heard) :: h)) s) (e : s.who = 5) : s = again n d heard := by
  have ⟨a, k⟩ := Sieve.sift_here.mp a
  by_cases al : s.always
  · exact his plain others a e al
  refine absurd ?_ (new s ?_)
  · have begun : ∀ b, Mine.Begun names paper (T ++ .record (again n d heard) :: h) 5 b → b = again n d heard := fun b x => his plain others x.1.1.1 x.1.2.1 (let ⟨z, l, q, _⟩ := x.2; ⟨_, q, .inl rfl⟩)
    have is : Mine.Begun names paper (T ++ .record (again n d heard) :: h) 5 (again n d heard) := by
      have at_ : At (T ++ .record (again n d heard) :: h) everywhere (again n d heard) := ⟨⟨by simp, rfl⟩, rfl⟩
      refine ⟨⟨at_, rfl, ⟨rfl, _, rfl, rfl⟩, Mine.real_begin ⟨rfl, rfl⟩ rfl .secret⟩, 105, [], rfl, .secret, fun u z' th _ b _ => ?_⟩
      have := his plain others th.1.1 th.2.1 ⟨_, b, .inl rfl⟩
      subst this; cases b
    have after : Mine.After names paper (T ++ .record (again n d heard) :: h) 5 s := by
      rcases k.2 al with k | k
      · have := k.1.2.1; rw [e] at this
        rcases this with y | ⟨b, l, y⟩
        · exact .inl y
        · exact .inr ⟨b, l, y⟩
      · have := k.2.1.1; rw [e] at this; exact this
    rcases after with no | ⟨b, l, y⟩
    · exact absurd ⟨_, is⟩ no
    · have := begun b l.1; subst this
      rcases y with y | y | ⟨_, _, _, _, y, _⟩
      · exact y
      · exact absurd y List.not_mem_nil
      · exact absurd y List.not_mem_nil
  · rcases List.mem_append.mp a.1 with m | m
    · exact absurd e (others s ⟨m, a.2⟩)
    · rcases List.mem_cons.mp m with q | m
      · cases q; exact absurd ⟨_, rfl, .inl rfl⟩ al
      · exact ⟨m, a.2⟩
include plain new others in
/-- **He is alone, for certain, and for ever.** `h` is whatever was here, however many managed, whatever they had confirmed or said again, and however often. `T` is whatever anybody but he signs from then on, with whatever date. Nobody else has any right in any part, and nothing is undecided. -/
theorem takes_all (takes : Nat) (own : Part → Bool) (who : List Who) : let d' := withEquals names paper who (alone takes own); let k := T ++ .record (again n d heard) :: h
    (∀ w p x, w ≠ 5 → ¬ d'.now k w p x) ∧ d'.now k 5 everywhere .manage ∧ ∀ w p, ¬ d'.open_ k w p .manage := by
  intro d' k
  have I := standingEqual_inner who (alone takes own)
  let a := standingEqual who (alone takes own)
  have nothing : ∀ w p x, w ≠ 5 → ¬ a.now (sieve.sift k) w p x := fun w p x g => by
    refine (I.lawful.given (h := sieve.sift k) (G := (· ≠ 5)) (fun w g m => g ?_) fun s w hs f g e => ?_).1 w p x g fun _ => id
    · have : w ∈ [5] ++ ([] : List Who) := m
      simpa using this
    · have := only_this plain new others hs e; subst this
      obtain ⟨v, b, y⟩ := f; cases b
      rcases y with y | ⟨_, _, _, y, _⟩
      · exact y
      · cases y
  have no : ∀ w p x, w ≠ 5 → ¬ d'.now k w p x := fun w p x g y => nothing w p x g y.1
  refine ⟨no, ?_, fun w p o => ?_⟩
  · obtain ⟨w, y⟩ := (people_laws names paper I).1.somebody k
    by_cases e : w = 5
    · exact e ▸ y
    · exact absurd y (no w _ _ e)
  · obtain ⟨s, t, m, _⟩ := I.frank.cause (h := sieve.sift k) (p := p) (.inl ⟨w, o⟩)
    have had : ∀ {w y}, a.Had (sieve.sift k) w y → w = 5 := fun {w y} x => by
      induction x with
      | first w x is => have : w ∈ [5] ++ ([] : List Who) := is; simpa using this
      | given s w x v hs b is _ _ _ ih =>
        have := only_this plain new others hs ih; subst this
        obtain ⟨v', b', z⟩ := is; cases b'; exact z.elim
      | manages _ _ _ ih => exact ih
    have := only_this plain new others m.1 (had m.2.2); subst this
    obtain ⟨v, b, r⟩ := m.2.1; cases b; cases r
end

/-! ## The smallest story -/

/-- Mallory lets in Alice and Bob. Alice puts him out, and Bob says that he knows. -/
def years : List Record := [{ name := 4, device := 1, who := 1, part := everywhere, heard := [1, 2, 3], body := .says (.heardOf 3) }, { name := 3, device := 0, who := 0, part := everywhere, heard := [1, 2], body := .says (.stop 5 .manage []) },
  { name := 2, device := 5, who := 5, part := everywhere, heard := [1], body := .says (.give 1 .manage [] []) }, { name := 1, device := 5, who := 5, part := everywhere, body := .says (.give 0 .manage [] []) }]
theorem calm {t : Record} (m : Here (here years) t) : ¬ t.always ∧ (∀ z l, t.body ≠ .says (.begin_ z l)) ∧ (∀ d l, t.body ≠ .says (.shut d l)) ∧ (∀ k l, t.body ≠ .says (.leave k l)) ∧ 9 ∉ t.heard ∧ t.device = t.who ∧ t.shown = none := by
  obtain ⟨_, a, e⟩ := List.mem_map.mp m.1; cases e
  simp only [years, List.mem_cons, List.not_mem_nil, or_false] at a
  rcases a with e | e | e | e <;> subst e <;> exact ⟨(fun ⟨_, b, y⟩ => by cases b; rcases y with y | y <;> cases y), nofun, nofun, nofun, by decide, rfl, rfl⟩
/-- **He is out, for certain, and Alice and Bob manage.** -/
theorem he_is_out (who : List Who) : let d := withEquals names paper who (alone 1 fun _ => false); let h := here years
    d.Undisputed h everywhere ∧ ¬ d.now h 5 everywhere .manage ∧ d.now h 0 everywhere .manage ∧ d.now h 1 everywhere .manage := by
  intro d h
  have F : fine (alone 1 fun _ => false) years everywhere = true := by decide
  have ti : Timely (here years) := timely years (by decide)
  have all : within (here years) = here years := (within_here · fun r m => by simp only [years, List.mem_cons, List.not_mem_nil, or_false] at m; rcases m with e | e | e | e <;> subst e <;> exact nofun) <| sift_here fun r m => by
    have hr : Here (here years) r := ⟨List.mem_map.mpr ⟨r, m, rfl⟩, by simp only [years, List.mem_cons, List.not_mem_nil, or_false] at m; rcases m with e | e | e | e <;> subst e <;> rfl⟩
    exact kept_calm (never_plain fun s a _ => (calm a).2.1) (fun s a _ => ⟨(calm a).2.2.1, (calm a).2.2.2.1⟩) (calm hr).2.2.2.2.2.1 (calm hr).2.2.2.2.2.2
  have un := Equals.Ask.settled_right (c := alone 1 fun _ => false) (p := everywhere) F (by decide)
  refine ⟨⟨fun w x => un.1 w (by have := row_open.mp x; rwa [all] at this), fun o o' a b => un.2 o o' (by have := row_owner.mp a; rwa [all] at this) (by have := row_owner.mp b; rwa [all] at this)⟩, fun n => ?_, row_now.mpr ?_, row_now.mpr ?_⟩
  · have := row_now.mp n; rw [all, Equals.Ask.manages_right F ti] at this; exact absurd this (by decide)
  · rw [all, Equals.Ask.manages_right F ti]; decide
  · rw [all, Equals.Ask.manages_right F ti]; decide
/-- **One word, on a new phone, with his own sheet.** Whatever Alice and Bob sign after that, together with whomever they let in, he is the only one who has any right anywhere. -/
theorem he_has_it (who : List Who) (T : List Fact) (others : ∀ s, Here T s → s.who ≠ 5) : let d := withEquals names paper who (alone 1 fun _ => false); let k := T ++ .record (again 9 55 [1, 2, 3, 4]) :: here years
    (∀ w p x, w ≠ 5 → ¬ d.now k w p x) ∧ d.now k 5 everywhere .manage ∧ ∀ w p, ¬ d.open_ k w p .manage :=
  takes_all (fun _ a _ => (calm a).1) (fun _ a => (calm a).2.2.2.2.1) others 1 _ who
/-- **So he is one of those of whom everybody is warned**, as long as he has said nothing about his devices yet: whoever else manages is there by his word. -/
theorem founder_sweeps (takes : Nat) (own : Part → Bool) (who : List Who) {h : List Fact} (plain : ∀ s, Here h s → s.who = 5 → ¬ s.always) {p : Part} {u : Who} (ne : u ≠ 5) (n : (withEquals names paper who (alone takes own)).now h u p .manage) :
    (withEquals names paper who (alone takes own)).Sweeps h p 5 := by
  obtain ⟨N, lt⟩ := some_above (h.flatMap fun | .record r => r.heard | _ => [])
  refine ⟨u, ne, n, again N 0 [], rfl, rfl, ⟨_, rfl, rfl⟩, ?_⟩
  exact (takes_all (h := h) (T := []) (n := N) (d := 0) (heard := []) plain (fun s a m => Nat.lt_irrefl N (lt N (List.mem_flatMap.mpr ⟨.record s, a.1, m⟩))) (fun _ a => nomatch a.1) takes own who).1 u p .manage ne
end Founder

/-- **It warns of nobody.** Alice puts Mallory out, who began the club's page, and is told nothing. A year later all of it is his again. -/
theorem silent_breaks_RIGHTS_45_devices (K : Nat → Kind) (o : Placing) : ¬ RIGHTS_45_devices (withEquals names paper [] (Founder.alone 1 fun _ => false)) (asksFirst K (withEquals names paper [] (Founder.alone 1 fun _ => false)) o fun _ => .no .missing) := fun line => by
  have F := Founder.founder_sweeps 1 (fun _ => false) [] (h := here Founder.years) (fun s a _ => (Founder.calm a).1) (p := everywhere) (u := 0) (by decide) (Founder.he_is_out []).2.2.1
  have ⟨bs, e, _⟩ := (line ⟨0, 0, 0⟩ (here Founder.years) everywhere 0 5 (.remove 5 everywhere .manage .all) 0 (timely _ (by decide)) rfl rfl).mpr F
  cases e

/-! ## Whoever lets in a new phone loses all that they ever did -/

/-- What somebody signs is believed only if they had heard of every device that they ever let in. -/
def forgetful (a : Deciding) : Deciding := { a with may := fun h r x => a.may h r x ∧ ∀ t d k o, Here h t → t.body = .says (.letIn d k o) → t.who = r.who → t.name ∈ r.heard }
/-- **Alice gets a new phone, and her letter of yesterday is refused.** -/
theorem forgetful_breaks_RIGHTS_30_lets (g : Grouping) : ¬ RIGHTS_30_lets (forgetful (ranks g)) := fun line => by
  let letter : Record := { name := 1, who := 0, body := .does [] }
  let s : Record := { name := 2, who := 0, part := everywhere, heard := [1], body := .says (.letIn 7 70) }
  have only : ∀ {r}, Head [.record letter] r → r = letter := fun m => m.1.elim (fun m => by simpa using m) fun ⟨_, _, m⟩ => by cases List.mem_singleton.mp m
  have ⟨_, _, m, _⟩ := line (h := [.record letter]) (s := s) (w := 0) (d := 7) (k := 70) (o := none) (timely [letter] (by decide)) ⟨rfl, rfl, trivial, fun t a _ _ => by rw [only ⟨.inl a.1, a.2⟩]; decide, by decide, fun r a => by rw [only a]; decide⟩ rfl rfl
    fun r a _ => by rw [only a]; decide
  have := ((m letter .add fun _ => ⟨.inl (.head _), rfl⟩).mpr ⟨first_has rfl, fun t d k o a b _ => by rw [only ⟨.inl a.1, a.2⟩] at b; cases b⟩).2 s 7 70 none ⟨.head _, rfl⟩ rfl rfl
  exact absurd this (by decide)

/-! ## Every phone is everybody's first one -/

/-- **Mallory's phone is Alice's from the beginning**, without any word, and every other line is kept. -/
def anybodysFirst : Who → Device → Prop := fun _ _ => True
theorem anybodysFirst_breaks_RIGHTS_20_first (code : List Fact → Who → Key → Prop) : ¬ RIGHTS_20_first anybodysFirst code := fun line => absurd (line.1 0 1 0 trivial trivial) (by decide)

/-! ## Nobody ever gets off the list -/

/-- The list of managers is the one of the first day. -/
def firstDay (a : Deciding) : Deciding := { a with now := fun _ => a.now [], open_ := fun _ _ _ _ => False, owner := fun _ _ o => o = none }
/-- **Bob says that he manages no more, and is there as before.** Where it takes two, Alice needs his voice for ever. -/
theorem firstDay_breaks_RIGHTS_31_stops : ¬ RIGHTS_31_stops (firstDay (equal (pair4 2))) := fun line => by
  let s : Record := { name := 1, who := 1, part := everywhere, body := .says (.stop 1 .manage []) }
  have n : ∀ v ∈ [0, 1], (equal (pair4 2)).now [] v everywhere .manage := fun v m => (begins v everywhere).1.mpr m
  exact (line (h := []) (p := everywhere) (s := s) (l := []) ⟨id, fun _ a => nomatch a.1⟩ ⟨fun _ => id, fun _ _ a b => a.trans b.symm⟩ (n 1 (by simp)) ⟨0, by decide, n 0 (by simp)⟩ rfl rfl
    { here := rfl, signs := trivial, cites := fun _ m => (nomatch m), hears := fun _ a => (nomatch a.1), itself := by decide, new := fun _ a => a.1.elim (fun m => nomatch m) fun ⟨_, _, m⟩ => nomatch m }).1 (n 1 (by simp))
end Ecrdt.One.Small
