import Reader
import Lean.Data.Json
open Lean
namespace Replay

-- Equality labels are local to a generated history. The TS adapter interns
-- *whole* terms before settling the reader. No verdict is an input to decideRow.
structure Grant where
  writer : Nat
  actor : Nat
  deriving FromJson
structure Edge where
  writer : Nat
  clock : Nat
  origin : Nat
  deriving FromJson
structure Input where
  actor : Nat
  position : Nat
  event : Nat
  made : List Edge
  needs : List Edge
  deriving FromJson
structure Trial where
  grants : List Grant
  rows : List Input
  expected : List String
  effects : Nat
  deriving FromJson

def sameRow (r s : Input) : Bool := r.actor == s.actor && r.position == s.position

def lookup (done : List Input) (slot : Closure.Slot) : Option Nat := do
  let edge ← (done.flatMap (·.made)).find? (fun e => (e.writer,e.clock) == slot)
  return edge.origin

def decideRow (grants : List Grant) (done : List Input) (r : Input) : String := Id.run do
  if !(List.range r.position).all (fun n =>
    done.any (fun row => row.actor == r.actor && row.position == n)) then
    return "waiting-position"
  if done.any (fun s => s.actor == r.actor && s.position < r.position && s.event == r.event) then
    return "repeat"
  for e in r.made do
    if !(grants.any (fun g => g.writer == e.writer && g.actor == r.actor)) then
      return "disputed"
    if let some previous := lookup done (e.writer,e.clock) then
      if previous != e.origin then return "disputed"
  let edges := r.needs.map (fun e => ((e.writer,e.clock),e.origin))
  match Reader.judge (lookup done) edges with
  | .dispute => return "disputed"
  | .wait => return "waiting-evidence"
  | .apply => return "admitted"

-- Recompute from scratch in simultaneous rounds, without the reader's scan
-- order. Every productive round consumes at least one of the finite rows.
def answers (t : Trial) : List String := Id.run do
  let mut done := []
  for _ in [:t.rows.length] do
    let more := t.rows.filter fun r =>
      !(done.any (sameRow r)) && ["admitted","repeat"].contains (decideRow t.grants done r)
    if more.isEmpty then break
    done := more ++ done
  return t.rows.map (decideRow t.grants done)

def agrees (t : Trial) : Bool :=
  let verdicts := answers t
  verdicts == t.expected && verdicts.count "admitted" == t.effects

end Replay

def main (args : List String) : IO Unit := do
  let file ← IO.FS.readFile args.head!
  let mut n := 0
  let mut negative := 0
  for line in file.splitOn "\n" do
    if line.isEmpty then continue
    let t : Replay.Trial ← IO.ofExcept (Json.parse line >>= fromJson?)
    if !Replay.agrees t then
      throw <| IO.userError s!"projection {n} disagrees {Replay.answers t} vs {t.expected}"
    if let v :: vs := t.expected then
      let wrong := if v == "admitted" then "disputed" else "admitted"
      if Replay.agrees { t with expected := wrong :: vs } then
        throw <| IO.userError "changed decision went undetected"
      negative := negative + 1
    n := n + 1
  IO.println s!"{n} projections agree, {negative} changed decisions detected"
