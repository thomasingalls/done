import Sieve
/-! **Where all managers are equal and one of them owns the document, the document stays with whoever owned it at the beginning, or is nobody's.** She can go, and then it is nobody's and all are equal. She cannot hand it to somebody else.

    The rule for equal managers knows how to hand a document over (`../equal/Rule.lean`, `../equal/Owner.lean`), and the library did that at first: she signs it with her recovery secret, whoever gets it says the same, and it is theirs. That was no more than one person and a sheet of paper. **Mallory manages with Alice, and has a photograph of a sheet that she replaced years ago.** On a phone that was never hers he signs in her name that the document is his,
    takes it, and puts her out. It was his, for certain, with nothing undecided, and she had all her phones. Nobody can tell that sheet from the last one. If the newer sheet could undo it, whoever had sold a document would take it back like that.
    So somebody else has to vouch for it, as those do who confirm where managers stand in ranks (`Founding.confirm`). More than half of the managers are no such people: Mallory manages, and lets in as many friends as he likes. It has to be people whom the document names when it begins. As long as equal managers have nobody like that, every word by which an owner hands on is put aside here. (`RIGHTS_34_stays`. An application that wants to hand a document over
    takes ranks. Two people who share one as equals can do it all the same: she lets the other one in, and goes.) -/
namespace Ecrdt.One
def noHands : Sieve where
  keeps _ r := ∀ x k l, r.body ≠ .says (.hand x k l)
  gone _ r := ¬ ∀ x k l, r.body ≠ .says (.hand x k l)
theorem noHands_still {h : List Fact} {s t : Record} : ¬ noHands.Turns h s t := fun z => z ⟨.rfl, .rfl, fun _ => .rfl⟩
theorem noHands_good : noHands.Good where
  near _ _ _ := ⟨.rfl, .rfl, fun _ => .rfl⟩
  device _ _ _ := .rfl
  rest _ := ⟨fun _ => noHands_still, fun _ _ => .rfl⟩
  own _ := noHands_still
  gone g := g
  why _ n := n
  lasts _ _ _ k := k
  new _ _ n := ⟨fun x k l b => (by unfold Record.shown at n; rw [b] at n; cases n), fun _ => trivial⟩
  alone _ _ _ := trivial
  does _ := trivial
  word _ _ _ := trivial
  mum {_ s v} b _ l := ⟨fun _ _ _ _ e => (by cases e), fun _ _ _ _ e => (by rw [b] at e; cases e; cases l)⟩
  other _ := .rfl
  again _ no := absurd trivial (no 0)
theorem noHands_between : noHands.Between where
  acts _ _ _ := trivial
  sways _ b y := fun _ _ _ e => (by rw [b] at e; cases e; cases y)
  mute _ _ _ := noHands_still
  lasts _ _ k _ := k
/-- Where nobody hands anything on this step changes nothing. -/
theorem noHands_same {h : List Fact} (no : ∀ r x k l, (.record r ∈ h ∨ ∃ y m, .newer r y m ∈ h) → r.body ≠ .says (.hand x k l)) : noHands.sift h = h := by
  classical
  unfold Sieve.sift
  refine List.filter_eq_self.mpr fun f m => ?_
  cases f with
  | record r => exact decide_eq_true fun x k l => no r x k l (.inl m)
  | newer r y l => exact decide_eq_true fun x k l' => no r x k l' (.inr ⟨y, l, m⟩)
  | _ => rfl
end Ecrdt.One
