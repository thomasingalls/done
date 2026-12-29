/-! **Managers who are all equal: the rule.** Definitions only. What they keep is in `Keeps`, what no rule can do is in `Cannot`, and `Runs` is the same thing as a program.

    In four sentences:
    1. Read the changes one after the other. Whoever is not on the list when their change comes up has no say.
    2. Where nobody can say which of two came first, read them both ways. Whatever comes out the same either way counts, and the rest is *open*.
    3. Once more than half of the managers, and at least two, have signed something that names a change, and had heard of nothing that speaks against it, that change is *fixed*.
       Whatever turns up later and says that it is older is read after it.
    4. Where something is open, whoever is on the list either way decides it alone. If nobody is, more than half, and at least two, sign the same list. Or all of them say that all stay.

    There is no number, height, clock or name in it that would say who goes first. -/
namespace Ecrdt.Equal
abbrev Who := Nat

/-- What somebody can say about who manages. -/
inductive Does where
  | in_ (p : Who)
  /-- Also about oneself: then it is leaving. -/
  | out (p : Who)
  /-- "These manage." It takes more than half, and at least two, who all sign the same list (`Most`). -/
  | these (l : List Who)
  /-- Anything else, such as an edit. It changes nobody's rights, and says what its maker had heard of. -/
  | nothing
  deriving DecidableEq, Repr

/-- What is read of a signed thing: who made it, what it says about managers, and what its maker had heard of. A thing names itself too. -/
structure Signed (S : Type) where
  by_ : S → Who
  does : S → Does
  knows : S → S → Prop
  self : ∀ n, knows n n
variable {S : Type} (w : Signed S)

/-- `g` would let `p` in. -/
def Signed.lets (g : S) (p : Who) : Prop := w.does g = .in_ p ∨ ∃ l, w.does g = .these l ∧ p ∈ l
/-- `n` was made by somebody who had heard of `m`. -/
def Signed.after (n m : S) : Prop := w.knows n m ∧ ¬ w.knows m n

/-- How things stand while one reads. -/
structure Roll (S : Type) where
  /-- The list: these manage. -/
  has : Who → Prop
  /-- Its maker is on the list, and knew by what they are there. -/
  may : S → Prop
  /-- Its maker had heard of every ending of this person's place. Only such a letting in brings somebody back (RIGHTS-39). -/
  clear : Who → S → Prop
  /-- What somebody did while they managed, and that no ending left out. This is for edits and for whatever else is not about managers. -/
  kept : S → Prop

/-- More than half of these are so, **and at least two**. Nobody says alone what came first, and nobody puts everybody else out alone by saying who manages. Otherwise whoever began a
    document alone, and was put out, could still take it: they are the only one who was there in the beginning, so nobody else could be asked about it. -/
def Most (L P : Who → Prop) : Prop :=
  ∃ all yes : List Who, (∀ p, p ∈ all ↔ L p) ∧ all.Nodup ∧ yes.Nodup ∧ (∀ p ∈ yes, L p ∧ P p) ∧ all.length < 2 * yes.length ∧ 2 ≤ yes.length

section
/- `G` is what is read together, and `asked` are those who managed before all of it. -/
variable (G : S → Prop) (asked : Who → Prop)

/-- This change has its effect here. An ending is about somebody who is on the list, or was when everything was last fixed. So if two put out the same person apart, whoever lets
    them in again has to know of both (RIGHTS-39). And an ending always leaves somebody. -/
def Works (r : Roll S) (n : S) : Prop := match w.does n with
  | .in_ p => r.may n ∧ r.clear p n
  | .out p => r.may n ∧ (r.has p ∨ asked p) ∧ ∃ q, q ≠ p ∧ r.has q
  | .these l => l ≠ [] ∧ Most asked fun p => ∃ u, G u ∧ w.by_ u = p ∧ w.does u = .these l ∧ w.knows n u
  | .nothing => False
/-- And this is the effect. -/
def Roll.with_ (r : Roll S) (n : S) : Roll S := match w.does n with
  | .in_ p => ⟨fun q => q = p ∨ r.has q, fun m => w.by_ m = p ∧ w.knows m n ∨ r.may m, r.clear, fun m => w.by_ m = p ∧ w.knows m n ∨ r.kept m⟩
  | .out p => ⟨fun q => q ≠ p ∧ r.has q, fun m => w.by_ m ≠ p ∧ r.may m, fun q m => r.clear q m ∧ (q = p → w.knows m n), fun m => r.kept m ∧ (w.by_ m = p → w.knows n m)⟩
  | .these l => ⟨(· ∈ l), fun m => w.by_ m ∈ l ∧ (r.may m ∨ w.knows m n), fun q m => r.clear q m ∧ (q ∈ l ∨ w.knows m n),
      fun m => (r.kept m ∨ w.by_ m ∈ l ∧ w.knows m n) ∧ (w.by_ m ∈ l ∨ w.knows n m)⟩
  | .nothing => r
open Classical in
noncomputable def Roll.then_ (r : Roll S) (n : S) : Roll S := if Works w G asked r n then r.with_ w n else r

/-- One order of all of `G` that fits with what their makers had heard. -/
structure Reads (o : List S) : Prop where
  once : o.Nodup
  all : ∀ n, n ∈ o ↔ G n
  fits : o.Pairwise fun a b => ¬ w.after a b
end
/-- What can come out when `G` is read from `r` on. -/
def Ends (r : Roll S) (G : S → Prop) (e : Roll S) : Prop := ∃ o, Reads w G o ∧ e = o.foldl (Roll.then_ w G r.has) r

/-- A point up to which everything is fixed: what was read, and how things stand. -/
structure Point (S : Type) where
  done : S → Prop
  roll : Roll S

section
variable (A : S → Prop)     -- everything that is here
/-- It can still matter: whoever made it is on the list, or was let in by something that can still matter, and that they had heard of. What strangers sign never matters, and
    neither does what somebody signs who is out by what is fixed. -/
inductive Live (t : Point S) : S → Prop where
  | on (n) (here : A n) (new : ¬ t.done n) (change : w.does n ≠ .nothing) (may : t.roll.may n) : Live t n
  | through (n g) (here : A n) (new : ¬ t.done n) (change : w.does n ≠ .nothing) (more : Live t g) (lets : w.lets g (w.by_ n)) (heard : w.knows n g) : Live t n
/-- `p` signed something when they had heard of `c` and not of `y`. -/
def Went (p : Who) (c y : S) : Prop := ∃ m, A m ∧ w.by_ m = p ∧ w.knows m c ∧ ¬ w.knows m y
/-- `c` came first. The maker of `y` had heard of it. Or neither had heard of the other, and more than half of those who are asked, and at least two, went on from `c` before they had
    heard of `y`. If somebody has led more than half to the other answer as well, nobody can say. -/
def Before (asked : Who → Prop) (c y : S) : Prop :=
  w.after y c ∨ ¬ w.knows y c ∧ ¬ w.knows c y ∧ Most asked (Went w A · c y) ∧ ¬ Most asked (Went w A · y c)
/-- All of `K` came before the rest, and whatever way one reads it the same people manage. -/
structure First (t : Point S) (K : S → Prop) : Prop where
  some : ∃ n, K n
  live : ∀ n, K n → Live w A t n
  before : ∀ c y, K c → Live w A t y → ¬ K y → Before w A t.roll.has c y
  can : ∃ e, Ends w t.roll K e
  same : ∀ e e', Ends w t.roll K e → Ends w t.roll K e' → ∀ p, e.has p ↔ e'.has p
/-- The next that is fixed is the smallest such. -/
structure Next (t : Point S) (K : S → Prop) : Prop extends First w A t K where
  least : ∀ K', First w A t K' → ∀ n, K n → K' n
end
/-- How things stand once `K` is fixed. The list is the same in every order. An older claim about it holds if it does in every order, or if it did before and still does in one. -/
def Roll.fix (r : Roll S) (K : S → Prop) : Roll S where
  has p := ∃ e, Ends w r K e ∧ e.has p
  may m := (∀ e, Ends w r K e → e.may m) ∨ r.may m ∧ ∃ e, Ends w r K e ∧ e.may m
  clear p m := ∀ e, Ends w r K e → e.clear p m
  kept m := (∀ e, Ends w r K e → e.kept m) ∨ r.kept m ∧ ∃ e, Ends w r K e ∧ e.kept m
def Point.with_ (t : Point S) (K : S → Prop) : Point S := ⟨fun n => t.done n ∨ K n, t.roll.fix w K⟩
/-- From one fixed point to a later one. -/
inductive Goes (A : S → Prop) (s : Point S) : Point S → Prop where
  | here : Goes A s s
  | on (t) (K) (so_far : Goes A s t) (next : Next w A t K) : Goes A s (t.with_ w K)
/-- **What can come out**, from the point `s` on: go on as far as anything is fixed, and read the rest in any order that fits. -/
def Comes (A : S → Prop) (s : Point S) (e : Roll S) : Prop := ∃ t, Goes w A s t ∧ (∀ K, ¬ Next w A t K) ∧ Ends w t.roll (Live w A t) e
/-- The beginning. The document names whoever manages at first. -/
def start (first : Who → Prop) : Point S := ⟨fun _ => False, ⟨first, fun m => first (w.by_ m), fun _ _ => True, fun m => first (w.by_ m)⟩⟩

/-- **These are the possible lists.** If there is one only, nothing is open. -/
def Lists (A : S → Prop) (first : Who → Prop) (L : Who → Prop) : Prop := ∃ e, Comes w A (start w first) e ∧ ∀ p, e.has p ↔ L p
/-- Whoever is on every one of them can change who manages, alone. -/
def Free (A : S → Prop) (first : Who → Prop) (p : Who) : Prop := ∀ L, Lists w A first L → L p
/-- Whoever is on some and not on all is there and open. -/
def Open (A : S → Prop) (first : Who → Prop) (p : Who) : Prop := (∃ L, Lists w A first L ∧ L p) ∧ ¬ Free w A first p
/-- An act counts. It does whichever came first, or it did when everything was last fixed and still does in one case. So whoever is caught in a quarrel goes on writing, and
    whoever was only let in by something open has to wait. -/
def StaysFrom (A : S → Prop) (s : Point S) (m : S) : Prop := ∃ t, Goes w A s t ∧ (∀ K, ¬ Next w A t K) ∧
  (∃ e, Ends w t.roll (Live w A t) e ∧ e.kept m) ∧ ((∀ e, Ends w t.roll (Live w A t) e → e.kept m) ∨ t.roll.kept m)
def Stays (A : S → Prop) (first : Who → Prop) (m : S) : Prop := StaysFrom w A (start w first) m

/-! ## What is assumed of everything that is there -/

/-- There are only so many. -/
def Few (A : S → Prop) : Prop := ∃ l : List S, ∀ n, A n → n ∈ l
/-- Nobody can name something before it is there. -/
def Grounded (A : S → Prop) : Prop := ∃ time : S → Nat, ∀ n m, A n → A m → w.after n m → time m < time n
/-- Everybody who makes something of `F` had heard everything in `A`. -/
def Follows (A F : S → Prop) : Prop := ∀ n m, A n → F m → w.after m n
def Both (A F : S → Prop) (n : S) : Prop := A n ∨ F n
end Ecrdt.Equal
