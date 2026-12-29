/-! **Managers who are all equal: the rule.** Definitions only. What they keep is in `Keeps`, what no rule can do is in `Cannot`, and `Runs` is the same thing as a program.

    In four sentences:
    1. Read the changes one after the other. Whoever is not on the list when their change comes up has no say.
    2. Where nobody can say which of two came first, read them both ways. Whatever comes out the same either way counts, and the rest is *open*.
    3. Once more than half of the managers, and at least two, have signed something that names a change, and had heard of nothing that speaks against it, that change is *fixed*.
       Whatever turns up later and says that it is older is read after it.
    4. Where something is open, whoever is on the list either way decides it alone. If nobody is, more than half, and at least two, sign the same list. Or all of them say that all stay.

    There is no number, height, clock or name in it that would say who goes first.

    **What becomes of what somebody did** (`Roll.kept`) is asked beside this, and changes nothing about who manages. Whoever puts somebody out says what of theirs they let stand (`Signed.spares`), and everything else that this person did
    is gone. If somebody is out already, any manager who knows that can still say it (`Drops`). A list that more than half sign does the same for those who are there and not on it. Where it takes several, something goes only if as many let it
    go (`Gone`). -/
namespace Ecrdt.Equal
abbrev Who := Nat

/-- What somebody can say about who manages. -/
inductive Does where
  | in_ (p : Who)
  /-- Also about oneself: then it is leaving. -/
  | out (p : Who)
  /-- "These manage." It takes more than half, and at least two, who all sign the same list (`Most`). -/
  | these (l : List Who)
  /-- The owner hands their place to this person, who takes it by saying the same. (In the library no such word gets as far as this, `../whole/Handing.lean`.) -/
  | hand (p : Who)
  /-- Anything else, such as an edit. It changes nobody's rights, and says what its maker had heard of. -/
  | nothing
  deriving DecidableEq, Repr

/-- What an application chooses. The document says it at the beginning. -/
structure Choice where
  /-- **How many managers have to say the same** before somebody is let in or put out. With one it is the plain rule. -/
  takes : Nat := 1
  /-- **Whose the document is**, if it is anybody's. -/
  owner : Option Who := none
/-- What is read of a signed thing: who made it, what it says about managers, and what its maker had heard of. A thing names itself too. -/
structure Signed (S : Type) extends Choice where
  by_ : S → Who
  does : S → Does
  knows : S → S → Prop
  self : ∀ n, knows n n
  /-- **What an ending lets stand** of what this person did. To know of something is not to honour it: otherwise nobody could throw out all that somebody did (RIGHTS-33). Nobody asks this about who manages, only about
      whether an act still counts (`Roll.kept`). -/
  spares : S → S → Prop
  spares_self : ∀ n, spares n n
  /-- It cannot let stand what was made by somebody who had already heard of it. -/
  early : ∀ n m, spares n m → knows m n → knows n m
  /-- **They signed this themselves**, and no bot did it for them. What a bot had heard of is not what they had heard of, so nobody goes by it if it is asked what came first (`Went`, RIGHTS-18). -/
  own : S → Prop := fun _ => True
variable {S : Type} (w : Signed S)

/-- `g` would let `p` in. -/
def Signed.lets (g : S) (p : Who) : Prop := w.does g = .in_ p ∨ ∃ l, w.does g = .these l ∧ p ∈ l
/-- `n` was made by somebody who had heard of `m`. -/
def Signed.after (n m : S) : Prop := w.knows n m ∧ ¬ w.knows m n
/-- One is enough, and it is nobody's: all are equal, and nobody has to wait for anybody. -/
structure Signed.Simple : Prop where
  one : w.takes ≤ 1
  nobody : w.owner = none

/-- How things stand while one reads. -/
structure Roll (S : Type) where
  /-- The list: these manage. -/
  has : Who → Prop
  /-- Its maker is on the list, and knew by what they are there. -/
  may : S → Prop
  /-- Its maker had heard of every ending of this person's place. Only such a letting in brings somebody back (RIGHTS-39). Or it is one of the words that ended it. -/
  clear : Who → S → Prop
  /-- What somebody did while they managed, and that every ending since lets stand. This is for edits and for whatever else is not about managers. -/
  kept : S → Prop
  /-- What managers have said about managers and still stand by. It matters only where it takes several, or where an owner has offered their place. -/
  said : S → Prop
  /-- Whose the document is now. Nobody's, if the application did not choose that, or if the owner has left. -/
  owner : Who → Prop

/-- More than half of these are so, **and at least two**. Nobody says alone what came first, and nobody puts everybody else out alone by saying who manages. Otherwise whoever began a
    document alone, and was put out, could still take it: they are the only one who was there in the beginning, so nobody else could be asked about it. -/
def Most (L P : Who → Prop) : Prop :=
  ∃ all yes : List Who, (∀ p, p ∈ all ↔ L p) ∧ all.Nodup ∧ yes.Nodup ∧ (∀ p ∈ yes, L p ∧ P p) ∧ all.length < 2 * yes.length ∧ 2 ≤ yes.length
/-- So many of them are so, or all of them. -/
def Many (k : Nat) (L P : Who → Prop) : Prop := ∃ yes : List Who, yes.Nodup ∧ (∀ p ∈ yes, P p) ∧ (k ≤ yes.length ∨ ∀ p, L p → p ∈ yes)

/-- **Whose voices are counted** among `L`: everybody's, but an owner's only if they have spoken. Nobody can ever put out an owner. So if a silent one were counted, a group whose owner has died would
    have one voice against everything for ever, and of three others two could not be rid of the third for certain. -/
def Voices (r : Roll S) (L spoke : Who → Prop) (p : Who) : Prop := L p ∧ (r.owner p → spoke p)
/-- Said in favour of this person: that they are in, or that they get the owner's place. It is over when they are put out. -/
def Does.favours (d : Does) (p : Who) : Prop := d = .in_ p ∨ d = .hand p

section
/- `G` is what is read together, and `asked` are those who managed before all of it. -/
variable (G : S → Prop) (asked : Who → Prop)

/-- The owner has offered their place to whoever made this, who had heard of it. -/
def Offered (r : Roll S) (n : S) : Prop := ∃ m, r.said m ∧ r.owner (w.by_ m) ∧ w.does m = .hand (w.by_ n) ∧ w.knows n m
/-- This may have an effect here. An ending is about somebody who is on the list, or was when everything was last fixed. So if two put out the same person apart, whoever lets them in
    again has to know of both (RIGHTS-39). And an ending always leaves somebody, and an owner leaves only by their own word. -/
def May (r : Roll S) (n : S) : Prop := r.may n ∧ match w.does n with
  | .in_ p => r.clear p n
  | .out p => (r.has p ∨ asked p) ∧ (∃ q, q ≠ p ∧ r.has q) ∧ (r.owner p → w.by_ n = p)
  | .hand p => w.by_ n = p ∧ Offered w r n
  | _ => False
/-- As many as it takes have said the same, whoever made this among them, who had heard of the others. Or all who are there. The word of an owner is enough. -/
def Enough (r : Roll S) (n : S) : Prop := r.owner (w.by_ n) ∨ Many w.takes r.has fun p => p = w.by_ n ∨ ∃ m, r.said m ∧ w.by_ m = p ∧ w.does m = w.does n ∧ w.knows n m
/-- This change has its effect here. Leaving needs nobody else. -/
def Works (r : Roll S) (n : S) : Prop := match w.does n with
  | .in_ _ => May w asked r n ∧ Enough w r n
  | .out p => May w asked r n ∧ (w.by_ n = p ∨ Enough w r n)
  | .these l => l ≠ [] ∧ let signed := fun p => ∃ u, G u ∧ w.by_ u = p ∧ w.does u = .these l ∧ w.knows n u
      Most (Voices r asked signed) signed ∧ (Many w.takes asked fun p => asked p ∧ signed p) ∧ ∀ o, r.owner o → o ∈ l ∨ signed o
  | .hand _ => May w asked r n
  | .nothing => False
/-- **What somebody did goes only if as many let it go as it takes** to put somebody out, or all of `L`. `P` are the words that are asked: `u` says the same as `n`, whose maker had heard of it, and does not name `m` as something that stays. So where it
    takes two, whoever is the last to agree cannot throw out what the one before had named. What `n` itself names stays, unless it is about what its maker did themselves. An owner's word is enough, and so is one's own when one leaves. And nothing stays
    that was made by somebody who had already heard of this, or that none of them names (`unnamed_goes`). -/
def Gone (L : Who → Prop) (P : S → Prop) (r : Roll S) (n m : S) : Prop := (P n ∧ w.by_ n ≠ w.by_ m ∨ w.does n = .out (w.by_ n) → ¬ w.spares n m) ∧ (w.knows m n ∨ w.does n = .out (w.by_ n) ∨ P n ∧ r.owner (w.by_ n) ∧ ¬ w.spares n m ∨
  Many w.takes L fun p => ∃ u, P u ∧ w.by_ u = p ∧ w.does u = w.does n ∧ w.knows n u ∧ ¬ w.spares u m)
/-- And this is the effect. What was said against somebody is over when they are let in by whoever had heard it. What was said for them is over when they are put out, and what they said themselves. -/
def Roll.with_ (r : Roll S) (n : S) : Roll S := match w.does n with
  | .in_ p => ⟨fun q => q = p ∨ r.has q, fun m => w.by_ m = p ∧ w.knows m n ∨ r.may m, r.clear, fun m => w.by_ m = p ∧ w.knows m n ∨ r.kept m,
      fun m => r.said m ∧ (w.does m = .out p → w.knows n m → r.has p), r.owner⟩
  | .out p => ⟨fun q => q ≠ p ∧ r.has q, fun m => w.by_ m ≠ p ∧ r.may m, fun q m => r.clear q m ∧ (q = p → w.knows m n ∨ w.by_ n ≠ p ∧ w.does m = .out p ∧ w.knows n m), fun m => r.kept m ∧ (w.by_ m = p → ¬ Gone w r.has r.said r n m),
      fun m => r.said m ∧ w.by_ m ≠ p ∧ ((w.does m).favours p → ¬ r.has p ∧ w.knows n m), fun q => q ≠ p ∧ r.owner q⟩
  | .these l => ⟨(· ∈ l), fun m => w.by_ m ∈ l ∧ (r.may m ∨ w.knows m n), fun q m => r.clear q m ∧ (q ∈ l ∨ w.knows m n),
      fun m => (r.kept m ∨ w.by_ m ∈ l ∧ w.knows m n) ∧ (w.by_ m ∈ l ∨ ¬ r.has (w.by_ m) ∨ ¬ Gone w asked (fun u => G u ∧ asked (w.by_ u)) r n m),
      fun m => r.said m ∧ w.by_ m ∈ l ∧ ∀ q, ((w.does m).favours q → q ∈ l) ∧ (w.does m = .out q → w.knows n m → q ∉ l), fun q => q ∈ l ∧ r.owner q⟩
  | .hand p => ⟨r.has, r.may, r.clear, r.kept, fun m => r.said m ∧ w.does m ≠ .out p ∧ ∀ q, w.does m ≠ .hand q, (· = p)⟩
  | .nothing => r
/-- Whoever says the one takes back the other. -/
def Does.back : Does → Does → Prop
  | .in_ p, .out q => p = q
  | .out p, .in_ q => p = q
  | .hand _, .hand _ => True
  | _, _ => False
/-- This stands from now on, for others to say it too, also if it was enough. Nobody waits for whoever leaves, and nobody can wait for an owner to be put out. -/
def Stands (r : Roll S) (n : S) : Prop := r.may n ∧ match w.does n with
  | .in_ p => r.clear p n
  | .out p => p ≠ w.by_ n ∧ ¬ r.owner p
  | .hand p => p ≠ w.by_ n ∧ r.owner (w.by_ n) ∧ r.clear p n
  | _ => False
/-- **What somebody did who is no longer there can still be thrown out.** Any manager can, who knows that they are out: they say once more that this person is out, and name what stays. Otherwise whoever is about to be
    thrown out leaves first, names all that they ever did, and nobody can undo that. Whoever had not heard that they were out meant to put them out. If that is read together with what put them out, it counts as
    if they had been there (`Works`). If it was fixed before that they were out, it throws out nothing. -/
def Drops (r : Roll S) (n m : S) : Prop := r.may n ∧ w.does n = .out (w.by_ m) ∧ ¬ r.has (w.by_ m) ∧ r.clear (w.by_ m) n ∧ Gone w r.has (fun u => (u = n ∨ r.said u) ∧ r.clear (w.by_ m) u) r n m
def Roll.says (r : Roll S) (n : S) : Roll S := ⟨r.has, r.may, r.clear, fun m => r.kept m ∧ ¬ Drops w r n m,
  fun m => m = n ∧ Stands w r n ∨ r.said m ∧ ¬ (r.may n ∧ w.by_ m = w.by_ n ∧ w.knows n m ∧ (w.does n).back (w.does m)), r.owner⟩
open Classical in
noncomputable def Roll.then_ (r : Roll S) (n : S) : Roll S := if Works w G asked r n then (r.says w n).with_ w G asked n else r.says w n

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
/-- `p` signed something themselves when they had heard of `c` and not of `y`. **What an agent did for them says nothing here.** Alice has a bot that may only add things. She and Mallory put each other out, and nobody can say who was first. If the bot's "milk" said it, whoever runs the bot would decide who manages. -/
def Went (p : Who) (c y : S) : Prop := ∃ m, A m ∧ w.by_ m = p ∧ w.knows m c ∧ ¬ w.knows m y ∧ w.own m
/-- An owner has said the one, and not the other. -/
def Sure (own P Q : Who → Prop) : Prop := (∃ o, own o) ∧ ∀ o, own o → P o ∧ ¬ Q o
/-- What those who are asked say, if some say `P` and some say `Q`: the owner first. The others are asked where there is none, or where the owner has said nothing yet, or both. Then it takes more
    than half, and at least two, and an owner who has said nothing is not counted. If somebody has led more than half to the other answer as well, nobody can say. -/
def Says (r : Roll S) (P Q : Who → Prop) : Prop :=
  Sure r.owner P Q ∨ ¬ Sure r.owner Q P ∧ Most (Voices r r.has fun p => P p ∨ Q p) P ∧ ¬ Most (Voices r r.has fun p => P p ∨ Q p) Q
/-- **Whoever names a change has heard all that this one had heard**, if it can still matter (`L`), and so on back from there. Every honest device names all that it has, so for honest people this is no more than they name. But Mallory, who was put out, signs a year later that Alice is out, names only the word that let him in, and leaves out what that word had named: that Alice had let in Bob before. What Alice did while she was alone nobody else could
    confirm, so nobody could say whether his word came before Bob, and nobody could ever end that. In 359 of 451 documents that one person began he could stop everything for good, and with this in none of 459. -/
inductive Past (L : S → Prop) : S → S → Prop where
  | own (n m) (heard : w.knows n m) : Past L n m
  | by_ (n g m) (heard : w.knows n g) (live : L g) (more : Past L g m) : Past L n m
/-- `c` came first. The maker of `y` had heard of it, or names a change that rests on it. Or neither is so of the other, and those who are asked went on from `c` before they had heard of `y`. `L` is what can still matter. -/
def Before (L : S → Prop) (r : Roll S) (c y : S) : Prop :=
  w.after y c ∨ Past w L y c ∧ ¬ Past w L c y ∨ ¬ Past w L y c ∧ ¬ Past w L c y ∧ Says r (Went w A · c y) (Went w A · y c)
/-- All of `K` came before the rest, and whatever way one reads it the same people manage, and it is the same person's. -/
structure First (t : Point S) (K : S → Prop) : Prop where
  some : ∃ n, K n
  live : ∀ n, K n → Live w A t n
  before : ∀ c y, K c → Live w A t y → ¬ K y → Before w A (Live w A t) t.roll c y
  can : ∃ e, Ends w t.roll K e
  same : ∀ e e', Ends w t.roll K e → Ends w t.roll K e' → ∀ p, (e.has p ↔ e'.has p) ∧ (e.owner p ↔ e'.owner p)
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
  said m := ∀ e, Ends w r K e → e.said m
  owner p := ∃ e, Ends w r K e ∧ e.owner p
def Point.with_ (t : Point S) (K : S → Prop) : Point S := ⟨fun n => t.done n ∨ K n, t.roll.fix w K⟩
/-- From one fixed point to a later one. -/
inductive Goes (A : S → Prop) (s : Point S) : Point S → Prop where
  | here : Goes A s s
  | on (t) (K) (so_far : Goes A s t) (next : Next w A t K) : Goes A s (t.with_ w K)
/-- **What can come out**, from the point `s` on: go on as far as anything is fixed, and read the rest in any order that fits. -/
def Comes (A : S → Prop) (s : Point S) (e : Roll S) : Prop := ∃ t, Goes w A s t ∧ (∀ K, ¬ Next w A t K) ∧ Ends w t.roll (Live w A t) e
/-- These manage, it is this person's, and nothing was said yet. -/
def opening (first own : Who → Prop) : Point S := ⟨fun _ => False, ⟨first, fun m => first (w.by_ m), fun _ _ => True, fun m => first (w.by_ m), fun _ => False, own⟩⟩
/-- The beginning. The document names whoever manages at first, and an owner among them if there is one. -/
def start (first : Who → Prop) : Point S := opening w first fun p => w.owner = some p ∧ first p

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
