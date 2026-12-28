import Model
import Lean.Elab.Deriving.FromToJson
/-! Reads one case from each line and writes one line of answers, all worked out by the functions of `Ecrdt.Model`.
    The readers and writers of `Edit`, `Rule` and `Ask` are derived by Lean from the field names, so none of them is typed twice.
    oracle.mjs says what a case and an answer look like. -/
open Lean (Json FromJson ToJson toJson fromJson?)
namespace Ecrdt.Oracle

deriving instance FromJson, ToJson for Kind
deriving instance ToJson for Cell, Why
deriving instance FromJson, ToJson for Edit, Rule

/-- What is left out gets its usual value. A field that must be there and is not, or that nobody has heard of, is a mistake. -/
def fill (must : List String) (usual j : Json) : Except String Json := do
  for (field, _) in (← j.getObj?).toList do
    if !must.contains field && (usual.getObjVal? field).toOption.isNone then throw s!"nothing is called {field}"
  for field in must do discard <| j.getObjVal? field
  return usual.mergeObj j
def readEdit (j : Json) : Except String Edit := do
  fromJson? (← fill ["name", "author"] (toJson ({ name := 0, author := 0 } : Edit)) j)
def readRule (j : Json) : Except String Rule := do
  fromJson? (← fill ["name", "turn", "who", "allow"] (toJson ({ name := 0, turn := 0, who := 0, allow := true } : Rule)) j)
instance : FromJson Fact where
  fromJson? j := do
    match (← j.getObj?).toList with
    | [("said", e)] => return .said (← readEdit e)
    | [("newer", e)] => return .newer (← readEdit e)
    | [("rule", r)] => return .rule (← readRule r)
    | [("junk", n)] => return .junk (← fromJson? n)
    | [("content", x)] =>
      let x ← fill ["n", "c", "salt"] (.mkObj []) x
      return .content (← x.getObjValAs? _ "n") (← x.getObjValAs? _ "c") (← x.getObjValAs? _ "salt")
    | [("draft", x)] =>
      let x ← fill ["e", "c"] (.mkObj []) x
      return .draft (← readEdit (← x.getObjVal? "e")) (← x.getObjValAs? _ "c")
    | _ => throw s!"this is no fact: {j.compress}"

/-- What the owner of the device asks it to write. -/
inductive Ask where
  | write (item new : Name)
  | remove (item new : Name)
  | bringBack (item new : Name)
  | erase (item new : Name)
  | letIn (who : Who) (part : Part) (kind : Kind) (past : Bool) (new : Name) (turn : Nat) (take : List Name)
  | dismiss (who : Who) (part : Part) (new : Name) (turn : Nat)
  | discard (who : Who) (part : Part) (new : Name) (turn : Nat) (keep : List Name)
  | shut (who : Who) (part : Part) (new : Name) (turn : Nat)
  deriving FromJson
structure Case where
  me : Who
  people : Nat
  facts : List Fact
  ask : List Ask
  deriving FromJson

def written (me : Who) (h : List Fact) (a : Ask) : Json :=
  let said (e : Edit) := Json.mkObj [("said", toJson e)]
  let rule (r : Rule) := Json.mkObj [("rule", toJson r)]
  match a with
  | .write item new => said (Model.write me h item new)
  | .remove item new => said (Model.remove me h item new)
  | .bringBack item new => said (Model.bringBack me h item new)
  | .erase item new => said (Model.erase me h item new)
  | .letIn who part kind past new turn take => rule (Model.library.letIn h who part kind past new turn take)
  | .dismiss who part new turn => rule (Model.dismiss h who part new turn)
  | .discard who part new turn keep => rule (Model.library.discard h who part new turn keep)
  | .shut who part new turn => rule (Model.library.shut h who part new turn)

def plain : Json → String | .str s => s | j => j.compress
def words : Verdict → String
  | .accepted => "accepted"
  | .refused why => s!"refused {plain (toJson why)}"
  | .waiting why => s!"waiting {plain (toJson why)}"
def highest (ns : List Nat) : Nat := ns.foldl max 0
def contentsOf (h : List Fact) (n : Name) : List Content :=
  (h.filterMap fun | .content m c _ => if m == n then some c else none | _ => none).eraseDups
/-- Every name of an act or an item that turns up in a fact. -/
def named : Fact → List Name
  | .said e | .newer e | .draft e _ => e.name :: e.after.toList ++ e.names
  | .content n .. => [n]
  | _ => []
def partOf : Fact → Part
  | .said e | .newer e | .draft e _ => e.part
  | .rule r => r.part
  | _ => 0

def answer (line : String) : Except String String := do
  let { me, people, facts := h, ask } : Case ← fromJson? (← Json.parse line)
  let names := List.range (highest (h.flatMap named) + 1)
  let parts := List.range (highest (h.map partOf) + 1)
  let people := List.range people
  let edits := (h.filterMap fun | .said e | .draft e _ => some e | _ => none).eraseDups
  let authors := (edits.map (·.author)).eraseDups
  let contents := (h.filterMap fun | .content _ c _ | .draft _ c => some c | _ => none).eraseDups
  let ofActs (f : Edit → Json) := h.map fun | .said e => f e | _ => .null
  let places (fs : List Fact) := fs.map h.idxOf
  return Json.compress <| .mkObj [
    ("verdict", toJson (ofActs fun e => words (Model.verdict h e))),
    ("final", toJson (ofActs fun e => Model.final h e)),
    ("cell", toJson (names.map (Model.cell h))),
    ("shows", toJson (names.map fun n => (contentsOf h n).filter (Model.shows h n))),
    ("credits", toJson (names.map fun n => authors.filter (Model.credits h n))),
    ("page", toJson (parts.map (Model.page h))),
    ("gap", toJson (names.filter (Model.gap h))),
    ("caught", toJson (people.filter (Model.caught h))),
    ("puzzled", toJson (parts.filter (Model.puzzled h))),
    ("sealedTo", toJson (parts.map fun p => people.filter (Model.library.sealedTo h p))),
    ("give", toJson (people.map fun w => places (Model.give h w))),
    ("digest", toJson (people.map fun w => places (h.eraseDups.filter (Model.digest me h w)))),
    ("forget", toJson (places (Model.forget me h))),
    ("mine", toJson (edits.flatMap fun e => (contents.filter (Model.mine me h e)).map (e.name, ·))),
    ("written", toJson (ask.map (written me h)))]

/-- When the case in hand was begun. Whoever takes this away, the answer or the clock, is the one to say how the case ended. -/
abbrev Begun := IO.Ref (Option Nat)
partial def clock (begun : Begun) : IO Unit := do
  IO.sleep 50
  let now ← IO.monoMsNow
  if ← begun.modifyGet fun t => if t.any (· + 2000 < now) then (true, none) else (false, t) then IO.Process.exit 2
  clock begun
partial def answerAll (begun : Begun) (input output : IO.FS.Stream) : IO Unit := do
  let line ← input.getLine
  if line.isEmpty then return
  begun.set (some (← IO.monoMsNow))
  let text ← IO.ofExcept (answer line)
  if (← begun.swap none).isNone then IO.sleep 60000 -- The clock is ending the program.
  output.putStrLn text
  output.flush
  answerAll begun input output
end Ecrdt.Oracle

open Ecrdt.Oracle in
def main : IO Unit := do
  let begun ← IO.mkRef none
  discard <| IO.asTask (clock begun) .dedicated
  -- Without `exit` the program would wait for the clock, which never stops.
  try answerAll begun (← IO.getStdin) (← IO.getStdout) catch mistake =>
    try IO.eprint mistake catch _ => pure () -- Whoever asked is gone.
    IO.Process.exit 1
  IO.Process.exit 0
