import Intent
import Lean.Data.Json
open Lean Intent
namespace Differential

structure Input where
  id : String
  who : String
  op : List String
  permit : Bool
  deriving FromJson

structure Trial where
  rows : List Input
  expected : List String
  deriving FromJson

def byName (t : Trial) (id : String) := t.rows.find? (·.id == id)
def node (t : Trial) (id : String) : Bool :=
  match (byName t id).map (·.op) with
  | some ["node", _] => true
  | _ => false
def character (t : Trial) (id parent : String) : Bool :=
  match (byName t id).map (·.op) with
  | some ["put", f, _, _] => f == parent
  | _ => false

def model (t : Trial) (id : String) : Option (Row String) := do
  let r ← byName t id
  let (ds, valid) := match r.op with
    | ["node", _] => ([],true)
    | ["put", f, "", _] => ([f], node t f)
    | ["put", f, p, _] | ["erase", f, p] => ([f,p],node t f && character t p f)
    | ["move", a, b] => ([a,b], a != b && node t a && node t b)
    | ["undo", target] =>
      let valid := match byName t target with
        | some x => x.who == r.who && ["erase","put"].contains (x.op.headD "")
        | none => false
      ([target],valid)
    | _ => ([],false)
  return ⟨ds,r.permit,valid⟩

def compute (t : Trial) (extra : Nat) := t.rows.map fun x =>
  match judge (model t) (t.rows.length + extra) x.id with
  | .accepted => "accepted"
  | .denied => "denied"
  | .pending => "pending"

end Differential

def main (args : List String) : IO Unit := do
  let data ← IO.FS.readFile args.head!
  let mut count := 0
  let mut total := 0
  let mut changes := 0
  for line in data.splitOn "\n" do
    if line.isEmpty then continue
    let t : Differential.Trial ← IO.ofExcept (Json.parse line >>= fromJson?)
    let got := Differential.compute t 0
    if got != t.expected || got != Differential.compute t 1 then
      throw <| IO.userError s!"case {count}: {got} vs {t.expected}"
    let flipped := t.rows.map (fun x => {x with permit := !x.permit})
    if Differential.compute { t with rows := flipped } 0 != got then changes := changes + 1
    total := total + got.length
    count := count + 1
  IO.println s!"{count} prefixes {total} decisions {changes} permission controls"
