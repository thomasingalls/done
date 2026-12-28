import Std
namespace Close
inductive Vote where | lost | left | right | both deriving DecidableEq
def policy (a b c d : Vote) : Bool :=
  let v := [a,b,c,d]
  let l := (v.filter fun s => s == .left || s == .both).length
  let r := (v.filter fun s => s == .right || s == .both).length
  l < 3 || r < 3 || (v.filter (· == .both)).length ≥ 2

theorem twoNeeded (a b c d : Vote) : policy a b c d = true := by
  cases a <;> cases b <;> cases c <;> cases d <;> decide
#print axioms twoNeeded
end Close
