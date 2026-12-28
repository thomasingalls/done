import Told
/-! How long the quick library takes, for documents of 1,000, 10,000 and 100,000 letters, on the device of Carol. It keeps the page and says what changed
    each time, and that is in every number. Everything is asked of `library` itself, as an application would. The founder is 0. Bob, Carol and Dave are 1,
    2 and 3, and may type and read. -/
open Ecrdt
open Quick.Told (tell Change)

/-- The library on Carol's device. -/
def library : Library := Quick.Told.library 2

/-- Keeps the compiler from leaving work out, or from moving it out of the time that is measured. -/
@[noinline] def run (f : Unit → α) : IO α := do return f ()
/-- Milliseconds, to a thousandth. -/
def shown (ns : Nat) : String :=
  let us := ns / 1000
  s!"{us / 1000}.{((us % 1000 + 1000).repr.drop 1)} ms"
def timed (what : String) (f : Unit → α) (size : α → Nat) : IO α := do
  let a ← IO.monoNanosNow
  let r ← run f
  let n := size r
  let b ← IO.monoNanosNow
  IO.println s!"  {what}: {shown (b - a)}  ({n})"
  (← IO.getStdout).flush
  return r
def one (s : library.State) (f : Fact) : library.State := library.take s { facts := [f] }
/-- The same, and what the application is told. -/
def tellOne (s : library.State) (f : Fact) : library.State × Array Change := tell 2 s (.take { facts := [f] })
/-- An application that keeps its page in a list, as a simple one would. -/
def heed (page : List Name) (l : Array Change) : List Name := (l.foldl Change.on { page := fun _ => page }).page 0
@[noinline] def eachAlone (s : library.State) (l : List Fact) : library.State := l.foldl one s
/-- What a state is asked so that it has to be there: whether item `n` is on view. -/
def there (n : Name) (s : library.State) : Nat := if library.cell s n == .present then 1 else 0

/-- Keeps a state to the end, so that the time to throw it away is not counted. -/
@[noinline] def keep (s : library.State) : IO Unit := do if library.gap s 0 then IO.println "?"

/-- Everybody is let in, to type and to read. The names go up from 1. Each rule names all before it. -/
def letIn (people : Nat) (part : Part := 0) : List Fact := (List.range (2 * people)).map fun i =>
  .rule { name := i + 1, who := i / 2 + 1, part, kind := if i % 2 = 0 then .write else .read, allow := true, past := true, heard := (List.range i).map (· + 1) }
/-- `n` letters, typed in turn. With `chain` each rests on the one before it. Each comes with its content. -/
def letters (people n : Nat) (chain : Bool) : List Fact :=
  let first := 2 * people + 1
  let heard := (List.range (2 * people)).map (· + 1)
  (List.range n).flatMap fun i =>
    let who := i % people
    [.said { name := first + i, author := who + 1, permits := [2 * who + 1], heard, makes := true, lock := i,
             needs := if chain && i > 0 then [first + i - 1] else [], after := if i > 0 then some (first + i - 1) else none },
     .content (first + i) i 0]

def document (n : Nat) (chain : Bool) : IO Unit := do
  IO.println s!"{n} letters by three people{if chain then ", each resting on the one before it" else ""}"
  let rules := letIn 3
  let all := letters 3 n chain
  let start := eachAlone library.start rules
  let s ← timed "every letter and its content, one by one" (fun _ => eachAlone start all) (there 7)
  let new := n + 7
  let e ← timed "typing one letter: what is written" (fun _ => library.write 1 s (new - 1) new) (·.name)
  let (s, _) ← timed "one more letter arrives: how much is told" (fun _ => tellOne s (.said e)) (·.2.size)
  let s ← timed "a hundred more, each written and taken in" (fun _ => (List.range 100).foldl (fun s i =>
    one s (.said (library.write 2 s (new + i) (new + 1 + i)))) s) (there (new + 100))
  let new := new + 200
  let _ ← timed "the page" (fun _ => library.page s 0) (·.length)
  let _ ← timed "all that Dave is given" (fun _ => library.give s 3) (·.length)
  let r ← timed "Dave is let in again: what is written" (fun _ => library.letIn s 3 0 .write false new []) (·.heard.length)
  let s ← timed "that permission arrives" (fun _ => one s (.rule r)) (there 7)
  let r ← timed "Bob is put out, and what he did stays: what is written" (fun _ => library.dismiss s 1 0 (new + 1)) (·.known.length)
  let (s, _) ← timed "that refusal arrives: how much is told" (fun _ => tellOne s (.rule r)) (·.2.size)
  let (s, _) ← timed "Bob is put out, and what he did goes: how much is told" (fun _ => tellOne s (.rule (library.discard s 1 0 (new + 2) []))) (·.2.size)
  let _ ← timed "the page" (fun _ => library.page s 0) (·.length)
  let s ← timed "tidying up" (fun _ => library.forget 0 s) (there 8)
  let _ ← timed "a device starts from a stored copy, in one parcel" (fun _ => library.take library.start (library.pack s)) (there 8)
  let _ ← timed "the same evidence in one parcel, the newest first" (fun _ => library.take library.start { facts := (rules ++ all).reverse }) (there 7)
  let _ ← timed "the same evidence one by one, the newest first" (fun _ => eachAlone library.start (rules ++ all).reverse) (there 7)
  keep s

/-- What stays expensive, or might. -/
def corners (n : Nat) : IO Unit := do
  IO.println s!"Corners, with {n} letters"
  let rules := letIn 3
  let s := eachAlone library.start (rules ++ letters 3 n false)
  let new := n + 7
  let items := (List.range n).map (· + 7)
  let cut : Edit := { library.remove 0 s 7 new with hides := items }
  let (t, _) ← timed "one deletion of all of them arrives: how much is told" (fun _ => tellOne s (.said cut)) (·.2.size)
  let _ ← timed "the page after it" (fun _ => library.page t 0) (·.length)
  keep s
  let back : Edit := { library.bringBack 0 t 7 (new + 1) with reverses := items.map (new, ·) }
  let t ← timed "one act that brings all of them back arrives" (fun _ => one t (.said back)) (there 7)
  let _ ← timed "the page after it" (fun _ => library.page t 0) (·.length)
  keep t
  let t ← timed "one act that erases all of them arrives" (fun _ => one s (.said { library.erase 0 s 7 new with erases := items })) (there 7)
  let _ ← timed "tidying up after it" (fun _ => library.forget 0 t) (there 7)
  keep t
  -- Everything rests on one act that comes last.
  let on := (List.range n).map fun i => Fact.said { name := 1000 + i, author := 0, makes := true, needs := [if i = 0 then 999 else 999 + i] }
  let t := eachAlone library.start on
  let _ ← timed "all rest on one act, which comes last" (fun _ => one t (.said { name := 999, author := 0, makes := true })) (there (999 + n))
  -- Bob is put out and deletes a note. Carol, who knows, types in it. Then the deletion is taken in after all.
  let s := eachAlone library.start (rules ++ [.said { name := 7, author := 0, makes := true }])
  let out := library.dismiss s 1 0 8
  let s' := one s (.rule out)
  let s' := one s' (.said { library.remove 1 s 7 9 with permits := [1] })
  let unaware := library.write 2 s 7 0
  let s' := (List.range n).foldl (fun s i => one s (.said { unaware with name := 10 + i })) s'
  let s' ← timed "a refused deletion is taken in after all, and that many typed there without knowing of it" (fun _ =>
    one s' (.rule { library.dismiss s' 1 0 (n + 10) with known := [9] })) (there 7)
  let _ ← timed "the page after it" (fun _ => library.page s' 0) (·.length)
  keep s'
/-- A few of many letters go in one act, and come back. -/
def some_ (n k : Nat) : IO Unit := do
  IO.println s!"{k} of {n} letters"
  let s := eachAlone library.start (letIn 3 ++ letters 3 n false)
  let new := n + 7
  let items := (List.range k).map (· * (n / k) + 7)
  let page := library.page s 0
  let (t, l) ← timed "one deletion of them arrives: how much is told" (fun _ => tellOne s (.said { library.remove 0 s 7 new with hides := items })) (·.2.size)
  let _ ← timed "the page" (fun _ => library.page t 0) (·.length)
  if k ≤ 100 then
    let _ ← timed "an application that keeps its page in a plain list does what it is told" (fun _ => heed page l) (·.length)
  let (t, _) ← timed "one act that brings them back arrives: how much is told" (fun _ =>
    tellOne t (.said { library.bringBack 0 t 7 (new + 1) with reverses := items.map (new, ·) })) (·.2.size)
  keep t
/-- One item, deleted many times over. Then one act brings it back. Or its author is put out and types on past that, and all of it is taken in after all. -/
def cuts (n : Nat) : IO Unit := do
  IO.println s!"One item with {n} deletions"
  let s := eachAlone library.start (letIn 3 ++ letters 3 1 false)
  let s ← timed "they arrive one by one" (fun _ => (List.range n).foldl (fun s i => one s (.said (library.remove 1 s 7 (8 + i)))) s) (there 7)
  let e ← timed "bringing it back: what is written" (fun _ => library.bringBack 0 s 7 (n + 8)) (·.reverses.length)
  let t ← timed "that arrives" (fun _ => one s (.said e)) (there 7)
  let _ ← timed "what the item looks like" (fun _ => library.cell t 7) fun c => if c == .present then 1 else 0
  keep t
  let (t, _) ← timed "their author is put out, and all of them go: how much is told" (fun _ => tellOne s (.rule (library.discard s 1 0 (n + 9) [7]))) (·.2.size)
  let (t, _) ← timed "Carol types in the item: how much is told" (fun _ => tellOne t (.said (library.write 2 t 7 (n + 10)))) (·.2.size)
  let r := library.letIn t 1 0 .write false (n + 11) ((List.range (n + 2)).map (· + 7))
  let (t, _) ← timed "all of them are taken in after all: how much is told" (fun _ => tellOne t (.rule r)) (·.2.size)
  let (t, _) ← timed "Carol types in the item again: how much is told" (fun _ => tellOne t (.said (library.write 2 t 7 (n + 12)))) (·.2.size)
  keep t
/-- Bob was out for a while. Then he deletes notes that others have typed in, and whether one of them went on past that has to be asked. -/
def notes (count each times : Nat) : IO Unit := do
  IO.println s!"Bob, who was put out and let in {times} times, deletes {count} notes with {each} letters in each"
  let s := (List.range times).foldl (fun s i =>
    let s := one s (.rule (library.discard s 1 0 (10 + 2 * i) []))
    one s (.rule (library.letIn s 1 0 .write false (11 + 2 * i) []))) (eachAlone library.start (letIn 3))
  let first := 10 + 2 * times
  let e := library.write 2 s 0 0
  let s := (List.range count).foldl (fun s i => one s (.said { e with name := first + i, needs := [] })) s
  let s := (List.range (count * each)).foldl (fun s i => one s (.said { e with name := first + count + i, needs := [first + i % count] })) s
  let _ ← timed "the page before" (fun _ => library.page s 0) (·.length)
  let new := first + count * (each + 1)
  let s ← timed "the deletions, one by one" (fun _ => (List.range count).foldl (fun s i => one s (.said (library.remove 1 s (first + i) (new + i)))) s) (there (first + count))
  let _ ← timed "the page after" (fun _ => library.page s 0) (·.length)
  let (s, _) ← timed "one more letter in a note that he deleted: how much is told" (fun _ => tellOne s (.said { e with name := new + count, needs := [first] })) (·.2.size)
  keep s
/-- A deletion that rests on a long history, by somebody who was refused once. Nobody who uses this library writes one, but somebody could. -/
def deep (n : Nat) : IO Unit := do
  IO.println s!"A deletion that rests on {n} letters, each on the one before it, and deletes all of them. Its author was out once"
  let rules := letIn 3
  let s := eachAlone library.start (rules ++ letters 3 n true)
  let s := one s (.rule (library.dismiss s 1 0 (n + 7)))
  let s := one s (.rule (library.letIn s 1 0 .write false (n + 8) []))
  let s := one s (.rule (library.letIn s 1 0 .read true (n + 9) []))
  let e : Edit := { library.remove 1 s 7 (n + 10) with needs := [n + 6], hides := (List.range n).map (· + 7) }
  let (s, _) ← timed "it arrives: how much is told" (fun _ => tellOne s (.said e)) (·.2.size)
  keep s
/-- Rules that something here had heard of before they come, because the newest comes first. Bob has deleted `n` letters. As long as he was never refused
    anything, nothing has to be asked about. After that his deletions are gone through each time, to see whether anybody typed in what he deleted.
    Nobody who hears things in order ever meets this. -/
def tardy (rules n : Nat) (out : Bool) : IO Unit := do
  IO.println s!"{rules} rules come one by one, the newest first. Bob has deleted {n} letters{if out then ", and was put out once, and what he did stays" else ""}"
  let base := rules + 10
  let s := one library.start (.rule (library.letIn library.start 1 0 .write true 1 []))
  let s := (List.range n).foldl (fun s i =>
    one (one s (.said { name := base + 2 * i, author := 0, makes := true })) (.said (library.remove 1 s (base + 2 * i) (base + 2 * i + 1)))) s
  let s := if out then one s (.rule (library.dismiss s 1 0 (base + 2 * n))) else s
  let s ← timed "all of them" (fun _ => eachAlone s ((letIn (rules / 2)).drop 1).reverse) (there base)
  keep s
/-- Bob has typed `n` letters, and is put out and let in again, many times. Everything that he did stays. -/
def often (times n : Nat) : IO Unit := do
  IO.println s!"Bob is put out and let in again {times} times, with {n} letters of his"
  let s := eachAlone library.start (letIn 1 ++ letters 1 n false)
  let s ← timed "all of that, written and taken in" (fun _ => (List.range times).foldl (fun s i =>
    let s := one s (.rule (library.dismiss s 1 0 (n + 10 + 2 * i)))
    one s (.rule (library.letIn s 1 0 .write false (n + 11 + 2 * i) []))) s) (there 7)
  let _ ← timed "the page" (fun _ => library.page s 0) (·.length)
  keep s
/-- A part with many members. In this small world every act and every rule lists all rules that its maker had heard of. -/
def crowd (people n : Nat) : IO Unit := do
  IO.println s!"{people} members, so {2 * people} rules, and every act lists them all"
  let rules := letIn people
  let s ← timed "the rules, one by one" (fun _ => eachAlone library.start rules) (fun s => (library.write 1 s 0 0).heard.length)
  let s ← timed s!"{n} letters, one by one" (fun _ => eachAlone s (letters people n false)) (there (2 * people + 1))
  let _ ← timed "the page" (fun _ => library.page s 0) (·.length)
  keep s

/-- The model on much smaller documents, for comparison. -/
def model : IO Unit := do
  let L := Model.library
  for n in [100, 200, 400] do
    let h := L.on (letIn 3 ++ letters 3 n false)
    let _ ← timed s!"the model: the page of {n} letters" (fun _ => L.page h 0) (·.length)
  for n in [6, 8, 10] do
    let h := L.on (letIn 3 ++ letters 3 n true)
    let _ ← timed s!"the model: the last of {n} letters, each resting on the one before it" (fun _ => L.cell h (n + 6)) fun c => if c == .present then 1 else 0

def main : IO Unit := do
  for chain in [false, true] do
    for n in [1000, 10000, 100000] do document n chain
  for n in [1000, 10000] do corners n
  for k in [1, 100, 10000] do some_ 100000 k
  crowd 1000 1000
  often 100 10000
  cuts 10000
  for times in [1, 100] do notes 1000 10 times
  notes 1 10000 1
  for out in [false, true] do tardy 1000 10000 out
  for n in [100, 1000] do deep n
  model
