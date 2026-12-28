import Std
import Lean.Data.Json

-- One writer, immutable labels and prior edges. Children and siblings
-- are in label order. An earlier input omits complete subtrees only.
namespace Writer
inductive Forest where
  | empty
  | node (name : String) (children siblings : Forest)
open Forest

def visit : Forest → List String
  | empty => []
  | node a c s => a :: (visit c ++ visit s)

def earlier (keep : String → Bool) : Forest → Forest
  | empty => empty
  | node a c s =>
    if keep a then node a (earlier keep c) (earlier keep s) else earlier keep s

def absent (keep : String → Bool) : Forest → Prop
  | empty => True
  | node a c s => keep a = false ∧ absent keep c ∧ absent keep s

def closed (keep : String → Bool) : Forest → Prop
  | empty => True
  | node a c s =>
    (keep a = false → absent keep c) ∧ closed keep c ∧ closed keep s

theorem noneKept (k : String → Bool) (f : Forest) (h : absent k f) :
    (visit f).filter k = [] := by
  induction f with
  | empty => rfl
  | node a c s left right =>
    obtain ⟨gone, hc, hs⟩ := h
    simp [visit, gone, left hc, right hs]

theorem stable (k : String → Bool) (f : Forest) (h : closed k f) :
    visit (earlier k f) = (visit f).filter k := by
  induction f with
  | empty => rfl
  | node a c s left right =>
    obtain ⟨noDesc, hc, hs⟩ := h
    cases ha : k a with
    | true => simp [earlier, ha, visit, left hc, right hs]
    | false => simp [earlier, ha, visit, noneKept k c (noDesc ha), right hs]

#print axioms stable
open Lean
structure Row where
  name : String
  parent : String
  deriving FromJson
structure Trial where
  rows : List Row
  candidate : List String
  initial : List String
  deriving FromJson

-- Reconstruct from raw edges, without the JS allocation or client numbers.
def build (rows : List Row) : Nat → String → Forest
  | 0, _ => empty
  | n+1, parent =>
    let children := (rows.filter (·.parent == parent)).map (·.name)
    (children.mergeSort).foldr (fun a s => node a (build rows n a) s) empty
end Writer

open Lean Writer
def main (args : List String) : IO Unit := do
  let data ← IO.FS.readFile args.head!
  let trials : Array Trial ← IO.ofExcept (Json.parse data >>= fromJson?)
  let mut disagreements := 0
  let mut n := 0
  for t in trials do
    let got := visit (build t.rows t.rows.length "")
    if got.length != t.rows.length || got != t.candidate then
      throw <| IO.userError s!"projection mismatch {t.candidate} versus {got}"
    if got != t.initial then disagreements := disagreements + 1
    n := n + got.length
  if trials.size != 63 || disagreements == 0 then throw <| IO.userError "ineffective control"
  IO.println s!"{trials.size} delivery sets, {n} ranks, {disagreements} initial mismatches"
