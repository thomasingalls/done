import Placed
import Facts
/-! **How the first place goes from one to the next.** Two words do that, and both are said about every part.

    *Handing over* (`Word.hand`), with the recovery secret. *Following* (`Word.takeOver`), by whoever was named beforehand (`Word.follows`) in one's own place, which is seat 0. **Both hold once more than half of those say yes who were named for this when the document began** (or more, if one of them may lie: `Founding.liars`), and each says on which day. Whoever gets the place says yes first, and nobody's yes counts who had not heard of that one.
    So nobody gives the first place away by themselves, and nobody with a stolen phone or a stolen sheet: neither by handing it over, for that takes the secret, nor by naming a friend and that friend's friends (`Stood.asks`). And nobody follows on the first day: each who says yes to a successor states a day that is at least so many days after the one on which they were named (RIGHTS-15).
    Whoever hands the place on can name others who say yes from then on (`place` of that word). So can whoever hands it to themselves. A club that lasts for twenty years needs that.

    **Of several the one that was confirmed first holds**, by the days that those state who said yes (`Best`). Honest people say yes once for each place, and never a second time, whatever became of the first. So whoever comes a year later with an older word, and gets some to say yes to it as well, comes too late (RIGHTS-34). Two on the same day: the smaller name.

    What was said and done from the old place stays as far as a handing over lists it, by itself or on a list in that part (`stop` of oneself, with what stays). Nothing else from there counts, however old it says that it is. Whoever is followed loses nothing, and whoever stands there now can end it like anything else.
    **Whoever was followed and comes back can take the place again**, by handing it to themselves, or to somebody else, with their secret. They say in `under` after whom, as everybody does who hands on. So what was done without them stays. (Alice was in hospital for three months. Dave followed her, let five people in and put a thief out. She is back.)

    **If nobody was named to say yes, the place never goes on**, neither by handing it over nor to a successor. At first the secret was enough then, with a yes of whoever gets it. So whoever had photographed a sheet that Alice had replaced years ago gave himself her place, on a phone that was never hers (`Small.photograph`). Nothing here can tell that sheet from the last one: whoever hands on, and is sorry later, could say as well that the sheet had been replaced before that.
    Those who confirm vouch for it.
    Left out here: that days have really passed, and that somebody was silent. That is what those who say yes vouch for. That a secret was replaced is for whoever knows about devices. -/
namespace Ecrdt.One
open Ranks (places height seat gives past known target aboutRight)

/-- **More than half of these, and so many more that two such groups always have more than `k` people in common.** With `k` = 0 it is more than half. Of three with `k` = 1 it is all three, of five it is four. Of nobody nobody is more than half. -/
def MoreThanHalf (k : Nat) (l : List Who) (P : Who → Prop) : Prop := ∃ D : List Who, D.Nodup ∧ (∀ d ∈ D, d ∈ l ∧ P d) ∧ l.length + k < 2 * D.length
/-- **More than `k` people were in both groups.** So if at most `k` of those who are asked lie, one of them was honest. -/
theorem half_meets {k : Nat} {l : List Who} {P Q : Who → Prop} (p : MoreThanHalf k l P) (q : MoreThanHalf k l Q) : ∃ C : List Who, C.Nodup ∧ k < C.length ∧ ∀ d ∈ C, d ∈ l ∧ P d ∧ Q d := by
  obtain ⟨D, nD, aD, hD⟩ := p; obtain ⟨E, nE, aE, hE⟩ := q
  have dis : (D ++ E.filter fun e => !decide (e ∈ D)).Nodup := List.nodup_append.mpr ⟨nD, nE.filter _, fun a ha b hb e => by
    have := (List.mem_filter.mp hb).2; subst e; simp [ha] at this⟩
  have len := Equal.length_le dis fun a m => (List.mem_append.mp m).elim (fun m => (aD a m).1) fun m => (aE a (List.mem_filter.mp m).1).1
  have two : (E.filter fun e => decide (e ∈ D)).length + (E.filter fun e => !decide (e ∈ D)).length = E.length := by
    clear hE aE nE dis len
    induction E with
    | nil => rfl
    | cons a E ih => by_cases m : a ∈ D <;> simp [m] <;> omega
  rw [List.length_append] at len
  exact ⟨_, nE.filter _, by omega, fun d m => have ⟨a, b⟩ := List.mem_filter.mp m; ⟨(aE d a).1, (aD d (of_decide_eq_true b)).2, (aE d a).2⟩⟩

/-- What a document says about its first place when it begins. -/
structure Founding where
  first : Who := 0
  /-- Who has to say yes when that place goes to somebody else. If it is nobody the place never does. -/
  confirm : List Who := []
  /-- How many of them may lie, so that what they confirmed is for good all the same (`half_meets`). With 0 one who says yes to two words can turn it back a year later. With 1 it takes all of three, or four of five. -/
  liars : Nat := 0
  /-- Whose recovery secret something is. That it was replaced is for the step that knows about devices. -/
  code : Who → Key → Prop
  /-- Who may settle. Nobody can be given that later, and nobody can ever be put out of it (`Deciding.Lawful.settled`). It always takes two of them (`twoSettle`). **So a document that names fewer than two never settles anything**, and that is what it says if it says nothing. It named whoever began it at first. -/
  settlers : List Who := []
/-- One who stood in the first place, the word by which they came there, and who has to say yes before somebody comes after them. Whoever began the document came by no word. -/
structure Stood where
  by_ : Option Record
  who : Who
  asks : List Who
/-- What a word from there names as its reason. -/
def Stood.names (s : Stood) : List Name := (s.by_.map (·.name)).toList
/-- `d` says yes to `n`, on a day that `when_` allows. -/
def Yes (T : Record → Prop) (n : Name) (d : Who) (when_ : Day → Prop) : Prop := ∃ a e, T a ∧ a.who = d ∧ a.body = .says (.agree n) ∧ a.day = some e ∧ when_ e
/-- Those whom a naming for any other right asks: they stand after the two numbers in its head. -/
def Record.witnesses (N : Record) : List Who := N.place.drop 2
/-- `d` had heard that `x`, who gets the place by the word `n`, wants it. So nobody says yes to something of which nothing comes, and that somebody makes use of a year later. (`w` hands it on. If that is to themselves, that is their yes.) -/
def Wanted (T : Record → Prop) (n : Name) (w x d : Who) : Prop := x = w ∨ d = x ∨ ∃ a y, T a ∧ a.who = d ∧ a.body = .says (.agree n) ∧ T y ∧ y.who = x ∧ y.body = .says (.agree n) ∧ y.name ∈ a.heard
/-- **`V` takes over by the naming `N`, and more than half of `asks` say yes to that**, on days up to `e`. **If whoever takes over is one of those who are asked, that is their yes**, and it takes somebody else besides. At first theirs did not count. Then of three of whom one may lie, as question 10 recommends where somebody inherits something, the daughter who was to follow and was one of the three never could, whatever anybody signed, and nobody had
    been told. (They gain nothing by it. Whoever lies can have a friend named instead, and say yes to that.) -/
def Took (T : Record → Prop) (k : Nat) (asks : List Who) (N V : Record) (y : Right) (e : Day) : Prop := ∃ wait day, N.body = .says (.follows y V.who wait) ∧ V.body = .says (.takeOver N.name) ∧ N.day = some day ∧
  (MoreThanHalf k asks fun d => d = V.who ∨ Yes T V.name d fun a => day + wait ≤ a ∧ a ≤ e) ∧ ∃ d ∈ asks, d ≠ V.who ∧ Yes T V.name d fun a => day + wait ≤ a ∧ a ≤ e

namespace Placed
variable (F : Founding) (T : Record → Prop)
def Record.hands (C : Record) : Prop := ∃ x k l, C.body = .says (.hand x k l)
/-- They stood there and were followed, and have not handed the place on since. So it is still theirs to hand on, once they are back. -/
def Back (l : List Stood) (w : Who) : Prop := ∃ pre t v l', l = pre ++ t :: v :: l' ∧ v.who = w ∧ (∀ C, t.by_ = some C → ¬ Record.hands C) ∧ ∀ q ∈ pre, ∀ C, q.by_ = some C → Record.hands C → C.who ≠ w
/-- By the word `H` the place goes from whoever stands there to `x`, and that was confirmed by the day `e`. Whoever stands there says it, or somebody who was followed. -/
def Handed (l : List Stood) (H : Record) (x : Who) (e : Day) : Prop := T H ∧ (∃ s, l.head? = some s ∧ H.under = s.names ∧ (H.who = s.who ∨ Back l H.who) ∧
    MoreThanHalf F.liars s.asks fun d => Yes T H.name d (· ≤ e) ∧ Wanted T H.name H.who x d) ∧
  (∃ k m, H.body = .says (.hand x k m) ∧ F.code H.who k) ∧ (x = H.who ∨ Yes T H.name x (· ≤ e))
/-- By the word `V` somebody follows whom whoever stands there had named in their own place, and that was confirmed by the day `e`. -/
def Followed (k : Nat) (l : List Stood) (V : Record) (x : Who) (e : Day) : Prop := T V ∧ V.who = x ∧ ∃ N, T N ∧ ∃ s, l.head? = some s ∧ N.who = s.who ∧ N.under = s.names ∧ seat N = 0 ∧ Took T k s.asks N V .manage e
/-- No word is used twice. -/
def Fresh (l : List Stood) (C : Record) : Prop := ∀ t ∈ l, ∀ D, t.by_ = some D → D.name ≠ C.name
/-- Of several the one that was confirmed first, and of these the one with the smallest name. -/
def Best (P : Record → Who → Day → Prop) (C : Record) (x : Who) : Prop := ∃ e, P C x e ∧ ∀ C' x' e', P C' x' e' → e < e' ∨ e = e' ∧ C.name ≤ C'.name
/-- `C` could bring `x` into the first place, after these, on the day `e`. -/
def Could (l : List Stood) (C : Record) (x : Who) (e : Day) : Prop := (Handed F T l C x e ∨ Followed T F.liars l C x e) ∧ Fresh l C
/-- `C` brings `x` into the first place, after these. -/
def Comes (l : List Stood) (C : Record) (x : Who) : Prop := Best (Could F T l) C x
open Classical in
/-- Who has to say yes from then on: whom a handing over names, or as before. -/
noncomputable def asksAfter (l : List Stood) (C : Record) : List Who := if Record.hands C ∧ C.place ≠ [] then C.place else (l.head?.map (·.asks)).getD []
open Classical in
/-- One of these, if there is any, and always the same one. -/
noncomputable def nextOf (P : Record → Who → Prop) (l : List Stood) : Option Stood := if h : ∃ q : Record × Who, P q.1 q.2 then some ⟨some h.choose.1, h.choose.2, asksAfter l h.choose.1⟩ else none
noncomputable def next (l : List Stood) : Option Stood := nextOf (Comes F T l) l
/-- Who stood there, the last one first, after so many steps. -/
noncomputable def going : Nat → List Stood | 0 => [⟨none, F.first, F.confirm⟩] | n + 1 => match next F T (going n) with | some t => t :: going n | none => going n
open Classical in
noncomputable def endOf (stop : Nat → Prop) (l : Nat → List Stood) : List Stood := if h : ∃ n, stop n then l h.choose else l 0
/-- **Who stands there now, and who stood there before**: all who came, until nobody comes any more. -/
noncomputable def stood : List Stood := endOf (fun n => next F T (going F T n) = none) (going F T)

section
variable {F : Founding} {T U : Record → Prop}
theorem next_some {l : List Stood} {t : Stood} (e : next F T l = some t) : ∃ C, t.by_ = some C ∧ Comes F T l C t.who := by
  unfold next nextOf at e; split at e
  · rename_i h; cases e; exact ⟨_, rfl, h.choose_spec⟩
  · cases e
theorem next_none {l : List Stood} : next F T l = none ↔ ∀ C x, ¬ Comes F T l C x := by
  unfold next nextOf; split
  · rename_i h; exact ⟨nofun, fun no => absurd h.choose_spec (no _ _)⟩
  · rename_i h; exact ⟨fun _ C x c => h ⟨⟨C, x⟩, c⟩, fun _ => rfl⟩
theorem going_ne : ∀ n, going F T n ≠ []
  | 0 => by simp [going]
  | n + 1 => by unfold going; split <;> first | exact List.cons_ne_nil _ _ | exact going_ne n
/-- Once nobody comes any more, that stays so. -/
theorem going_stuck {n} (e : next F T (going F T n) = none) : ∀ k, going F T (n + k) = going F T n
  | 0 => rfl
  | k + 1 => by show (match next F T (going F T (n + k)) with | some t => t :: going F T (n + k) | none => going F T (n + k)) = _; rw [going_stuck e k, e]
theorem going_way (n k) : going F T n <:+ going F T (n + k) := by
  induction k with
  | zero => exact List.suffix_refl _
  | succ k ih => refine ih.trans ?_; show _ <:+ (match next F T (going F T (n + k)) with | some t => t :: going F T (n + k) | none => going F T (n + k)); split
                 · exact List.suffix_cons _ _
                 · exact List.suffix_refl _
theorem stood_going : ∃ n, stood F T = going F T n := by unfold stood endOf; split <;> exact ⟨_, rfl⟩
theorem stood_ne : stood F T ≠ [] := by obtain ⟨n, e⟩ := stood_going (F := F) (T := T); rw [e]; exact going_ne n
open Classical in
/-- If it comes to an end, that is the end, and all that was there on the way is in it. -/
theorem stood_end (fin : ∃ n, next F T (going F T n) = none) : next F T (stood F T) = none ∧ ∀ n, going F T n <:+ stood F T := by
  unfold stood endOf; rw [dite_eq_left fin]
  refine ⟨fin.choose_spec, fun n => ?_⟩
  rcases Nat.le_total n fin.choose with l | l
  · obtain ⟨k, e⟩ := Nat.exists_eq_add_of_le l; rw [e]; exact going_way n k
  · obtain ⟨k, e⟩ := Nat.exists_eq_add_of_le l; rw [e, going_stuck fin.choose_spec]; exact List.suffix_refl _
/-- No word stands there twice. -/
theorem going_once : ∀ n, ((going F T n).filterMap fun t => t.by_.map (·.name)).Nodup
  | 0 => by simp [going]
  | n + 1 => by
    unfold going; split
    · rename_i t e
      obtain ⟨C, b, c⟩ := next_some e
      rw [List.filterMap_cons]; simp only [b, Option.map]
      refine List.nodup_cons.mpr ⟨fun m => ?_, going_once n⟩
      obtain ⟨u, mu, eu⟩ := List.mem_filterMap.mp m
      obtain ⟨D, eD, nD⟩ := Option.map_eq_some_iff.mp eu
      have fr : Fresh (going F T n) C := c.choose_spec.1.2
      exact fr u mu D eD nD
    · exact going_once n
theorem comes_there {l C x} (c : Comes F T l C x) : T C := c.choose_spec.1.1.elim (·.1) (·.1)
theorem going_there : ∀ n, ∀ t ∈ going F T n, ∀ C, t.by_ = some C → T C
  | 0, t, m, C, e => by simp [going] at m; subst m; cases e
  | n + 1, t, m, C, e => by
    unfold going at m; split at m
    · rename_i t' e'
      rcases List.mem_cons.mp m with rfl | m
      · obtain ⟨C', b, c⟩ := next_some e'; rw [e] at b; cases b; exact comes_there c
      · exact going_there n t m C e
    · exact going_there n t m C e
theorem going_long : ∀ n, (∀ k < n, next F T (going F T k) ≠ none) → ((going F T n).filterMap fun t => t.by_.map (·.name)).length = n
  | 0, _ => by simp [going]
  | n + 1, all => by
    unfold going
    cases e : next F T (going F T n) with
    | none => exact absurd e (all n (Nat.lt_succ_self n))
    | some t =>
      obtain ⟨C, b, _⟩ := next_some e
      have := going_long n fun k l => all k (Nat.lt_succ_of_lt l)
      show (List.filterMap _ (t :: _)).length = _
      rw [List.filterMap_cons_some (b := C.name) (by rw [b]; rfl), List.length_cons, this]
/-- **Among finitely many words it always comes to an end.** -/
theorem comes_to_end {l : List Name} (few : ∀ r, T r → r.name ∈ l) : ∃ n, next F T (going F T n) = none := by
  refine Classical.byContradiction fun no => ?_
  have all : ∀ k < l.length + 1, next F T (going F T k) ≠ none := fun k _ e => no ⟨k, e⟩
  have len := going_long _ all
  have := Equal.length_le (going_once (F := F) (T := T) (l.length + 1)) fun n m => by
    obtain ⟨u, mu, eu⟩ := List.mem_filterMap.mp m
    obtain ⟨D, eD, nD⟩ := Option.map_eq_some_iff.mp eu
    exact nD ▸ few D (going_there _ u mu D eD)
  rw [len] at this; omega
theorem stood_all : ∀ t ∈ stood F T, ∀ C, t.by_ = some C → T C := by obtain ⟨n, e⟩ := stood_going (F := F) (T := T); rw [e]; exact going_there n
end

/-! ### More words, and the same line -/

theorem key_total {e n e' n' : Nat} (h : ¬ (e' < e ∨ e' = e ∧ n' < n)) : e < e' ∨ e = e' ∧ n ≤ n' := by omega
theorem key_trans {e n f m e' n' : Nat} (a : e < f ∨ e = f ∧ n ≤ m) (b : f < e' ∨ f = e' ∧ m ≤ n') : e < e' ∨ e = e' ∧ n ≤ n' := by omega
theorem best_ex {P : Record → Who → Day → Prop} (h : ∃ C x e, P C x e) : ∃ C x, Best P C x := by
  have go : ∀ e n C x, C.name = n → P C x e → ∃ C x, Best P C x := fun e => Nat.strongRecOn e fun e ihe n => Nat.strongRecOn n fun n ihn C x en h => by
    by_cases q : ∃ C' x' e', P C' x' e' ∧ (e' < e ∨ e' = e ∧ C'.name < C.name)
    · obtain ⟨C', x', e', h', l | ⟨rfl, l⟩⟩ := q
      · exact ihe e' l _ C' x' rfl h'
      · exact ihn C'.name (en ▸ l) C' x' rfl h'
    · refine ⟨C, x, e, h, fun C' x' e' h' => ?_⟩
      exact key_total fun l => q ⟨C', x', e', h', l⟩
  obtain ⟨C, x, e, h⟩ := h; exact go e _ C x rfl h
theorem best_less {P Q : Record → Who → Day → Prop} (sub : ∀ C x e, Q C x e → P C x e) (no : ∀ C x, Best P C x → ∀ e, P C x e → Q C x e) (C x) : Best P C x ↔ Best Q C x := by
  constructor
  · intro b; obtain ⟨e, h, all⟩ := b; exact ⟨e, no C x ⟨e, h, all⟩ e h, fun C' x' e' h' => all C' x' e' (sub _ _ _ h')⟩
  · rintro ⟨e, h, all⟩
    refine ⟨e, sub _ _ _ h, fun C' x' e' h' => ?_⟩
    obtain ⟨B, y, bb⟩ := best_ex ⟨C', x', e', h'⟩
    have ⟨f, hb, allb⟩ := bb
    exact key_trans (all B y f (no B y bb f hb)) (allb C' x' e' h')
section
variable {F : Founding} {T U : Record → Prop}
/-- **Words by which nobody comes change nothing about who comes.** -/
theorem comes_less {l : List Stood} (h1 : ∀ C x e, Handed F T l C x e → Handed F U l C x e) (h2 : ∀ C x e, Followed T F.liars l C x e → Followed U F.liars l C x e)
    (used : ∀ C x, Comes F U l C x → ∀ e, (Handed F U l C x e → Handed F T l C x e) ∧ (Followed U F.liars l C x e → Followed T F.liars l C x e)) : Comes F U l = Comes F T l :=
  funext fun C => funext fun x => propext (best_less (fun C x e => And.imp (Or.imp (h1 C x e) (h2 C x e)) id) (fun C x b e => And.imp (Or.imp (used C x b e).1 (used C x b e).2) id) C x)
theorem going_less (h1 : ∀ l C x e, Handed F T l C x e → Handed F U l C x e) (h2 : ∀ l C x e, Followed T F.liars l C x e → Followed U F.liars l C x e)
    (used : ∀ n C x, Comes F U (going F U n) C x → ∀ e, (Handed F U (going F U n) C x e → Handed F T (going F U n) C x e) ∧ (Followed U F.liars (going F U n) C x e → Followed T F.liars (going F U n) C x e)) :
    ∀ n, going F U n = going F T n ∧ Comes F U (going F U n) = Comes F T (going F T n)
  | 0 => ⟨rfl, comes_less (h1 _) (h2 _) (used 0)⟩
  | n + 1 => by
    have ⟨e, c⟩ := going_less h1 h2 used n
    have : going F U (n + 1) = going F T (n + 1) := by unfold going next; rw [c, e]
    exact ⟨this, by rw [← this]; exact comes_less (h1 _) (h2 _) (used (n + 1))⟩
theorem stood_same (e : ∀ n, going F U n = going F T n ∧ Comes F U (going F U n) = Comes F T (going F T n)) : stood F U = stood F T := by
  have nx : ∀ n, next F U (going F U n) = next F T (going F T n) := fun n => by unfold next; rw [(e n).2, (e n).1]
  unfold stood
  rw [show (fun n => next F U (going F U n) = none) = fun n => next F T (going F T n) = none from funext fun n => by rw [nx n], show going F U = going F T from funext fun n => (e n).1]
/-- Whatever stands on the way has come after what stands below it. -/
theorem way_next {t : Stood} {l : List Stood} (ne : l ≠ []) : ∀ n, t :: l <:+ going F T n → next F T l = some t ∧ ∃ j, going F T j = l
  | 0, s => by
    have := s.length_le; cases l with | nil => exact absurd rfl ne | cons _ _ => simp [going] at this
  | n + 1, s => by
    unfold going at s; split at s
    · rename_i u e
      rcases List.suffix_cons_iff.mp s with e' | s'
      · cases e'; exact ⟨e, n, rfl⟩
      · exact way_next ne n s'
    · exact way_next ne n s
end

/-! ## The line -/

/-- What is said about every part. -/
abbrev all_ (h : List Fact) : Record → Prop := At h everywhere
/-- **`C` lets it stay.** Whoever hands their place on lists what stays, in the word itself or on a list in that part that the word names. -/
def Stays (h : List Fact) (p : Part) (s : Stood) (C r : Record) : Prop := ∀ x k l, C.body = .says (.hand x k l) → r.name ∈ l ∨
  ∃ d m, Here h d ∧ Near p d.part ∧ d.who = s.who ∧ (∀ n ∈ s.names, n ∈ d.under) ∧ Fair d ∧ d.name ∈ l ∧ d.body = .says (.stop s.who .manage m) ∧ r.name ∈ m
/-- By this word whoever stood there as number `m` handed the place on: the first such word of theirs after they had come. Whoever is followed has handed on nothing, and loses nothing by it. -/
def Gave (l : List Stood) (m : Nat) (C : Record) : Prop := ∃ n s t, n < m ∧ l[m]? = some s ∧ l[n]? = some t ∧ t.by_ = some C ∧ Record.hands C ∧ C.who = s.who ∧ ∀ j u D, n < j → j < m → l[j]? = some u → u.by_ = some D → Record.hands D → D.who ≠ s.who
/-- On the way there somebody came, or could have, by this word. -/
def Used (h : List Fact) (C : Record) : Prop := ∃ n x, Comes F (all_ h) (going F (all_ h) n) C x
/-- **Somebody's place rests on this word** (RIGHTS-37): they were named by it and took over, or it is the list of what stays of whoever handed their place on. -/
def Fixed (h : List Fact) (r : Record) : Prop := (∃ V, Used F h V ∧ V.body = .says (.takeOver r.name) ∧ ∃ w d, r.body = .says (.follows .manage w d)) ∨
  ∃ C x k l m, Used F h C ∧ C.body = .says (.hand x k l) ∧ r.name ∈ l ∧ r.who = C.who ∧ r.body = .says (.stop r.who .manage m)
/-- `r` was said or done from the first place, by the one with that number, and stays. -/
def Said (h : List Fact) (p : Part) (m : Nat) (r : Record) : Prop := ∃ s, (stood F (all_ h))[m]? = some s ∧ r.who = s.who ∧ (∀ n ∈ s.names, n ∈ r.under) ∧ (Fixed F h r ∨ ∀ C, Gave (stood F (all_ h)) m C → Stays h p s C r)
def Stands_ (h : List Fact) (m : Nat) (w : Who) : Prop := ∃ s, (stood F (all_ h))[m]? = some s ∧ w = s.who ∧ ∀ C, ¬ Gave (stood F (all_ h)) m C
open Classical in
/-- **The line of a history**, as one part sees it: the lists of what stays are said in that part. -/
noncomputable def line (h : List Fact) (p : Part) : Succession where
  len := (stood F (all_ h)).length
  of_ r := (List.range (stood F (all_ h)).length).find? fun m => decide (Said F h p m r)
  at_ w := (List.range (stood F (all_ h)).length).find? fun m => decide (Stands_ F h m w)
  once r := ∃ s ∈ stood F (all_ h), r.who = s.who ∧ ∀ n ∈ s.names, n ∈ r.under
  fixed := Fixed F h
section
variable {F : Founding}
open Classical in
theorem of_some {h p r m} (e : (line F h p).of_ r = some m) : Said F h p m r := by
  have := List.find?_some e; exact of_decide_eq_true this
open Classical in
theorem at_some {h p w m} (e : (line F h p).at_ w = some m) : Stands_ F h m w := by
  have := List.find?_some e; exact of_decide_eq_true this
theorem get_lt {l : List Stood} {m s} (e : l[m]? = some s) : m < l.length := (List.getElem?_eq_some_iff.mp e).1
open Classical in
theorem said_of {h p r m} (s : Said F h p m r) : ∃ k, (line F h p).of_ r = some k := by
  cases e : (line F h p).of_ r with
  | some k => exact ⟨k, rfl⟩
  | none => exact absurd (decide_eq_true s) (by
      have := List.find?_eq_none.mp e m (List.mem_range.mpr (get_lt s.choose_spec.1)); exact this)
open Classical in
theorem stands_at {h p w m} (s : Stands_ F h m w) : ∃ k, (line F h p).at_ w = some k := by
  cases e : (line F h p).at_ w with
  | some k => exact ⟨k, rfl⟩
  | none => exact absurd (decide_eq_true s) (by
      have := List.find?_eq_none.mp e m (List.mem_range.mpr (get_lt s.choose_spec.1)); exact this)
theorem line_good (h : List Fact) (p : Part) : (line F h p).Good where
  of_lt e := get_lt (of_some e).choose_spec.1
  at_lt e := get_lt (at_some e).choose_spec.1
  same a b := by
    obtain ⟨s, e, w, _⟩ := of_some a; obtain ⟨t, e', w', _⟩ := of_some b
    rw [e] at e'; cases e'; rw [w, w']
  once e := by obtain ⟨s, e, w, c, _⟩ := of_some e; exact ⟨s, List.mem_of_getElem? e, w, c⟩
open Classical in
/-- Whoever stands there now is the first in the list. -/
theorem now_first (h : List Fact) (p : Part) : ∃ s, (stood F (all_ h))[0]? = some s ∧ (line F h p).at_ s.who = some 0 ∧ ∀ r, r.who = s.who → (∀ n ∈ s.names, n ∈ r.under) → (line F h p).of_ r = some 0 := by
  cases e : stood F (all_ h) with
  | nil => exact absurd e stood_ne
  | cons s l =>
    have none_ : ∀ C, ¬ Gave (stood F (all_ h)) 0 C := fun C ⟨n, _, _, e, _⟩ => by omega
    have got : (stood F (all_ h))[0]? = some s := by rw [e]; rfl
    have len : ∃ k, (stood F (all_ h)).length = k + 1 := ⟨l.length, by rw [e]; rfl⟩
    obtain ⟨k, len⟩ := len
    refine ⟨s, rfl, ?_, fun r w c => ?_⟩
    · show (List.range _).find? _ = _
      rw [len, List.range_succ_eq_map, List.find?_cons_of_pos]; exact decide_eq_true ⟨s, got, rfl, none_⟩
    · show (List.range _).find? _ = _
      rw [len, List.range_succ_eq_map, List.find?_cons_of_pos]; exact decide_eq_true ⟨s, got, w, c, .inr fun C a => absurd a (none_ C)⟩
theorem few (h : List Fact) : ∀ r, all_ h r → r.name ∈ h.filterMap fun | .record r => some r.name | _ => none := fun _ a => List.mem_filterMap.mpr ⟨_, a.1.1, rfl⟩
/-- It always comes to an end. -/
theorem ends_ (h : List Fact) : next F (all_ h) (stood F (all_ h)) = none ∧ ∀ n, going F (all_ h) n <:+ stood F (all_ h) := stood_end (comes_to_end (few h))
/-- Whoever stands on the way stands in the line. -/
theorem way_said {h : List Fact} {n s l} (e : going F (all_ h) n = s :: l) : ∃ m : Nat, (stood F (all_ h))[m]? = some s := by
  obtain ⟨pre, ep⟩ : s :: l <:+ stood F (all_ h) := e ▸ (ends_ h).2 n
  exact ⟨pre.length, by rw [← ep, List.getElem?_append_right (Nat.le_refl _), Nat.sub_self]; rfl⟩
/-- Whoever stands there came by a word that was used, after those below. -/
theorem came {h : List Fact} {m : Nat} {t C} (e : (stood F (all_ h))[m]? = some t) (b : t.by_ = some C) : ∃ n, going F (all_ h) n = (stood F (all_ h)).drop (m + 1) ∧ Comes F (all_ h) (going F (all_ h) n) C t.who := by
  obtain ⟨j, ej⟩ := stood_going (F := F) (T := all_ h)
  have h1 := List.drop_eq_getElem_cons (List.getElem?_eq_some_iff.mp e).1
  rw [(List.getElem?_eq_some_iff.mp e).2] at h1
  have sub : t :: (stood F (all_ h)).drop (m + 1) <:+ going F (all_ h) j := by rw [← ej, ← h1]; exact List.drop_suffix _ _
  -- The last one came by no word.
  have ne : (stood F (all_ h)).drop (m + 1) ≠ [] := fun z => by
    rw [z] at h1
    have : ∀ n u, u ∈ (going F (all_ h) n).getLast? → u.by_ = none := fun n => by
      induction n with
      | zero => intro u m; simp [going] at m; subst m; rfl
      | succ n ih => intro u m; unfold going at m; split at m
                     · rename_i a _; rw [List.getLast?_cons_of_ne_nil (going_ne n)] at m; exact ih u m
                     · exact ih u m
    have l : (stood F (all_ h)).getLast? = some t := by
      rw [← List.take_append_drop m (stood F (all_ h)), h1]; simp
    rw [ej] at l
    rw [this j t (by rw [l]; exact rfl)] at b; cases b
  obtain ⟨nx, i, ei⟩ := way_next ne j sub
  obtain ⟨C', b', c⟩ := next_some nx
  rw [b] at b'; cases b'
  exact ⟨i, ei, ei ▸ c⟩
end
end Placed
end Ecrdt.One
