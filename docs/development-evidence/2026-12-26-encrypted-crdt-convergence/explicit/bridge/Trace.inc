import LeanYjs.Network.Yjs.Progress
import LeanYjs.Indirect.Network.Yjs.YjsNetwork

#print axioms YjsOperationNetwork_converge'
#print axioms LeanYjs.Progress.YjsOperationNetwork_progress
#print axioms Indirect.YjsOperationNetwork_converge

-- Calls the pinned interpreters. Expected rows and delete set come from JS.
def check (ops : List (YjsOperation String))
    (expected : List (IntegrateInput String)) (deleted : List YjsId) : IO Unit := do
  let .ok a := interpOps ops (YjsEmptyState (A := String))
    | throw (IO.userError "direct failed")
  let .ok b := Indirect.interpOps ops Indirect.YjsEmptyState
    | throw (IO.userError "indirect failed")
  let projected := Indirect.ofDirectState a
  unless projected.items == b.items && projected.deletedIds.toList == b.deletedIds.toList do
    throw (IO.userError "direct and indirect disagree")
  unless b.items.toList == expected.map Indirect.mkItem &&
      b.deletedIds.size == deleted.length && deleted.all (fun k => b.deletedIds.contains k) do
    throw (IO.userError s!"native rows or targets differ {repr b.items}")

open InconsistencyExample in
def main : IO Unit := do
  let .ok x := inconsistent1 | throw (IO.userError "first control")
  let .ok y := inconsistent2 | throw (IO.userError "second control")
  unless x.toString != y.toString do
    throw (IO.userError "invalid origin control disappeared")
  IO.println s!"unvalidated origins {x.toString} / {y.toString}"
  let unknown : YjsId := ⟨404, 9⟩
  let .ok d := Indirect.interpOps [.delete ⟨99,0⟩ unknown] (Indirect.YjsEmptyState (A := String))
    | throw (IO.userError "unexpected delete refusal")
  unless d.deletedIds.contains unknown do
    throw (IO.userError "unobserved delete control disappeared")
