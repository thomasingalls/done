/-! Which acts stand that stop each other and need each other, worked out. `Settling` shows that the answer is right, always, and `Run` uses it. Nothing here knows what a record is. -/
namespace Ecrdt.One
/-- **Which of those stand that stop each other and need each other.** `leads`, `needs` and `stops` say of any two whether the one leads to the other, needs it, or stops it, the first two also by
    way of others. In each round those of `l` stand that nobody in `l` stops, neither them nor anything that they need. Whatever they stop falls, and so does whatever needs that. If there is
    nobody like that, some stop each other in a circle. Then of those that nothing leads to but what they lead to themselves, and that need nothing but what needs them, the one with the least
    name falls, with all that needs it. So the greater of two names settles a tie. Records that share a name go together, so it makes no difference which came first. -/
def settle {A : Type} [BEq A] (name : A → Nat) (leads needs stops : A → A → Bool) : Nat → List A → List A → List A
  | 0, _, stand => stand
  | k + 1, l, stand =>
    let free := l.filter fun m => l.all fun y => !(m == y || needs m y) || !l.any (stops · y)
    let first := l.filter fun m => l.all fun y => (!leads y m || leads m y) && (!needs m y || needs y m)
    let least := (first.map name).foldl min ((first.head?.map name).getD 0)
    let falls := if free.isEmpty then first.filter (name · == least) else l.filter fun y => free.any (stops · y)
    settle name leads needs stops k (l.filter fun x => !free.contains x && !falls.any fun y => x == y || needs x y) (stand ++ free)
end Ecrdt.One
