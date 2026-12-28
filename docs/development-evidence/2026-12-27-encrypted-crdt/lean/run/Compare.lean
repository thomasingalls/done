import Told
/-! The proof is about the definitions. This plays the compiled library against the compiled model on small histories made at random, and asks both every
    question after everything that arrives and after every tidying. Beside the library runs an application that began with nothing and does what it is told.
    After each step it has to have exactly what the model shows, and nothing may have been told that did not change.

    About two in three histories are thrown together: permissions, refusals and acts that refer to whatever came before, and now and then to what did not,
    to themselves, to another document or to a name that is taken, which nobody can do in earnest. In the others a note is deleted by somebody who is out,
    somebody goes on past that, or only says so, and later the deletion is taken in or not. All of it comes in random order, some of it twice, one by one
    or a few together.

    To see whether this would notice anything, 60 versions with one mistake each were tried: in the verdicts, in what is asked about again, in what there is to
    show, and in how that is told. It noticed all of them, most within 500 histories, and the rarest within 10,000. That one forgets, when a rule comes
    late, those deletions that rest on something. -/
open Ecrdt Quick Told

/-- A simple source of numbers that look random. The same start gives the same history. -/
abbrev Dice := StateM UInt64
def roll (n : Nat) : Dice Nat := do
  let s := (← get) + 0x9E3779B97F4A7C15
  set s
  let a := (s ^^^ (s >>> 30)) * 0xBF58476D1CE4E5B9
  let b := (a ^^^ (a >>> 27)) * 0x94D049BB133111EB
  return ((b ^^^ (b >>> 31)) >>> 3).toNat % max n 1
/-- True `k` times in `n`. -/
def odds (k n : Nat) : Dice Bool := return (← roll n) < k
def pick (l : List α) (other : α) : Dice α := return l.getD (← roll l.length) other
/-- Some of these, each with these odds. -/
def some_ (l : List α) (k n : Nat) : Dice (List α) := l.filterM fun _ => odds k n
def shuffled (l : List α) : Dice (List α) := do
  let mut a := l.toArray
  for i in [0:a.size] do
    a := a.swapIfInBounds i (i + (← roll (a.size - i)))
  return a.toList

/-- One fact more, by way of what is there so far. -/
def any (all : List Fact) (name : Name) : Dice Fact := do
  let rules := all.filterMap fun | .rule r => some r | _ => none
  let acts := all.filterMap fun | .said x => some x | _ => none
  let old := acts.map (·.name)
  let laws := rules.map (·.name)
  let doc := if ← odds 1 40 then 3 else home
  let part := if ← odds 1 8 then 1 else 0
  let who ← pick [0, 0, 1, 1, 1, 1, 2, 2, 3] 0
  let heard ← if ← odds 1 2 then pure laws else some_ laws 3 4
  let odd ← roll 12
  let heard := if ← odds 1 25 then odd :: heard else heard
  let kind ← roll 20
  if kind < 6 || all.length < 3 then
    let known ← some_ (List.range 10) 1 (if ← odds 1 2 then 3 else 12)
    let r : Rule := { name, who := (← pick (if all.length < 3 then [1, 2] else [1, 1, 1, 2, 2, 3, 0]) 0), by_ := if ← odds 1 15 then who else 0, doc, part, known, heard, allow := false }
    return .rule { r with
      past := (← odds 1 2), kind := if ← odds 1 4 then .read else .write, allow := (← odds 1 2) || all.length < 3 && (← odds 9 10) }
  if kind = 17 then return .content (← pick old 1) (← roll 2) ((← roll 2 : Nat) : Int)
  if kind = 18 && (← odds 1 2) then return .junk (← roll 3)
  let mine := (rules.filter fun r => r.who == who && r.part == part && r.allow).map (·.name)
  let permits ← if ← odds 1 8 then some_ laws 1 2 else some_ mine 3 4
  let aim : Dice Name := do if ← odds 1 30 then roll (name + 3) else pick old 1
  let a ← aim
  let b ← aim
  let after ← aim
  let e : Edit := { name, author := who, doc, part, permits, heard, lock := ((← roll 3 : Nat) : Int), after := if ← odds 1 3 then some after else none }
  let cuts := acts.flatMap fun x => x.hides.map (x.name, ·)
  let e ← match ← roll 14 with
    | 0 | 1 | 2 => pure { e with makes := true }
    | 3 | 4 | 11 => pure { e with makes := true, needs := [a] }
    | 5 => pure { e with makes := true, needs := [a, b] }
    | 6 | 7 => pure { e with hides := [a], undoes := if ← odds 1 6 then some a else none, needs := if ← odds 1 5 then [b] else [] }
    | 8 => pure { e with hides := [a, b], makes := (← odds 1 3), needs := if ← odds 1 4 then [a] else [] }
    | 9 | 12 => pure { e with reverses := [← pick cuts (a, b)], makes := (← odds 1 4) }
    | 10 => pure { e with reverses := cuts.take 2 ++ (if ← odds 1 5 then [(a, b)] else []) }
    | _ => pure { e with author := if ← odds 1 4 then who else 0, erases := if ← odds 1 5 then [a, b] else [a], needs := if ← odds 1 6 then [b] else [] }
  if kind = 18 then return .draft e (← roll 2)
  if kind = 19 then return .newer e
  return .said e
/-- The names go up, except that now and then one is taken again. -/
def thrown : Dice (List Fact) := do
  let mut all : List Fact := []
  for i in [1:7 + (← roll 5)] do
    let name ← if ← odds 1 25 then roll 10 else pure i
    all := all ++ [← any all name]
  return all
/-- Bob is out and deletes Alice's note, or Carol does, resting on something of Bob's. Somebody goes on past that. Then Alice says something about Bob.
    Here and there something is thrown in, changed or left out. In a few of them nobody was ever out, but two acts share a name (`bare`), and in a few what
    is said about Bob, what he did and what was typed later are in another part than the note (`apart`). In some a rule about Dave comes before all others,
    and whoever goes on past the deletion may leave it out of what they had heard of (`dave`). Now and then two rules share a name, or all but
    that one act say little about what they had heard of. -/
def goingPast (made : Bool) : Dice (List Fact) := do
  let M := Model.library
  let law (r : Rule) (l : List Fact) : List Fact := l ++ [.rule r]
  let let_ (w : Who) (k : Kind) (past : Bool) (new : Name) (take : List Name) (l : List Fact) := law (M.letIn (M.on l) w 0 k past new take) l
  let dave ← odds 1 2
  let start := let_ 2 .read (← odds 1 2) 3 [] (let_ 2 .write true 2 [] (let_ 1 .write true 1 [] (if dave then let_ 3 .read true 0 [] [] else [])))
  let note := start ++ [.said { M.write 0 (M.on start) 0 4 with needs := [] }]
  let bare ← odds 1 15
  let apart ← odds 1 12
  let known := if dave then [0, 1, 2, 3] else [1, 2, 3]
  let known ← if ← odds 1 6 then some_ known 1 2 else pure known
  let end_ := if ← odds 1 3 then M.discard (M.on note) 1 0 5 [] else M.dismiss (M.on note) 1 0 5
  let out := if bare then note else law { end_ with heard := known } note
  let out ← if ← odds 1 8 then pure (law { end_ with who := 3, heard := known } out) else pure out
  let below := bare || apart || (← odds 1 3)
  let twin := if bare || below && (← odds 1 6) then [Fact.said { name := 6, author := 3, needs := [6] }] else []
  let base := if below then Fact.said { M.write 1 (M.on note) 4 6 with needs := [] } :: twin else []
  let rests ← odds 1 6
  let who ← pick (if apart then [2] else if below then [1, 2] else [1]) 1
  let cut := { M.remove who (M.on note) 4 7 with needs := if below then [6] else if rests then [4] else [], makes := (← odds 1 8) }
  let all := out ++ base ++ [.said cut]
  let other ← roll 3
  let all := if ← odds 1 3 then all ++ [.said (M.remove other (M.on all) 4 8)] else all
  let me ← pick (if bare || apart then [0] else [2, 2, 2, 0, 0, 1]) 2
  let back ← odds 1 2
  let on ← if made then pure (Fact.said (if back then M.bringBack me (M.on all) 4 9 else M.write me (M.on all) 4 9)) else any all 9
  let on ← match on with
    | .said y => do
      let (heard, permits) ← match ← (if bare then pure 2 else roll 9) with
        | 0 | 1 => pure (← some_ y.heard 3 4, y.permits)
        | 2 => pure (← some_ (if bare then [] else [5]) 1 2, y.permits)
        | 3 | 5 => pure (y.heard.filter (· != 0), y.permits)
        | 4 => pure (y.heard.filter (· != 3), y.permits ++ [3])
        | _ => pure (y.heard, y.permits)
      let needs := if ← odds 1 5 then [] else y.needs
      pure (Fact.said { y with heard, permits, needs })
    | f => pure f
  let all := all ++ [on]
  let all ← match ← roll (if bare then 2 else 5) with
    | 0 => pure (let_ 1 .write true 10 [6, 7] all)
    | 1 => pure (let_ 1 .write true 10 [7] all)
    | 2 => pure (law (M.discard (M.on all) 1 0 10 [4, 6, 7]) all)
    | 3 => pure (law (M.discard (M.on note) 1 0 10 [6, 7]) all)
    | _ => pure (law { M.discard (M.on all) 1 0 10 [6, 7] with heard := (← some_ [1, 2, 3, 5] 2 3) } all)
  let more ← any all 11
  let all := if ← odds 1 3 then all ++ [more] else all
  -- Sometimes whoever went on past it is put out too, and all that they did goes. Then the deletion hides the note again.
  let all := if ← odds 1 5 then law (M.discard (M.on all) me 0 12 []) all else all
  let all := if !apart then all else all.map fun
    | .rule r => .rule (if r.who = 1 then { r with part := 1 } else r)
    | .said x => .said (if x.name = 6 || x.name = 9 then { x with part := 1 } else x)
    | f => f
  let short ← roll 6
  let all := if short > 1 then all else all.map fun
    | .rule r => .rule (if short = 0 then { r with heard := r.heard.filter (· != 3) } else r)
    | .said x => .said (if x.name = 9 then x else { x with heard := [] })
    | f => f
  if ← odds 1 3 then some_ all 7 8 else return all

/-- Two acts share a name in two parts, and one of them is erased. The erasure is refused, but tidying up drops the content. Only so does tidying change
    what there is to show. -/
def twins : Dice (List Fact) := do
  let mut all : List Fact := [.said { name := 1, author := founder, makes := true },
    .said { name := 1, author := (← roll 2), part := 1, makes := (← odds 1 2), lock := ((← roll 2 : Nat) : Int) }, .content 1 0 ((← roll 2 : Nat) : Int)]
  if ← odds 2 3 then all := all ++ [.said { name := 2, author := founder, erases := [1] }]
  for i in [3:6] do all := all ++ [← any all i]
  return all

/-- The two parts change places. Nearly everything above happens in the first. -/
def turned : Fact → Fact
  | .rule r => .rule { r with part := 1 - r.part }
  | .said x => .said { x with part := 1 - x.part }
  | .newer x => .newer { x with part := 1 - x.part }
  | .draft x c => .draft { x with part := 1 - x.part } c
  | f => f

/-- What is asked, one question after the other. The first that is answered differently is named. -/
def differs (M Q : Library) (m : M.State) (q : Q.State) (all : List Fact) (top : Nat) : Option String := Id.run do
  let names := List.range (top + 1)
  let who := [0, 1, 2, 3]
  let acts := all.filterMap fun | .said x | .newer x | .draft x _ => some x | _ => none
  if M.pack m != Q.pack q then return some "pack"
  for e in acts do
    if M.verdict m e != Q.verdict q e then return some s!"verdict {e.name}"
    if M.final m e != Q.final q e then return some s!"final {e.name}"
    for w in who do for c in [0, 1] do if M.mine w m e c != Q.mine w q e c then return some s!"mine {w} {e.name}"
  for n in names do
    if M.cell m n != Q.cell q n then return some s!"cell {n}"
    if M.gap m n != Q.gap q n then return some s!"gap {n}"
    for c in [0, 1] do if M.shows m n c != Q.shows q n c then return some s!"shows {n}"
    for w in who do
      if M.credits m n w != Q.credits q n w then return some s!"credits {n}"
      if M.write w m n 90 != Q.write w q n 90 then return some s!"write {w} {n}"
      if M.remove w m n 90 != Q.remove w q n 90 then return some s!"remove {w} {n}"
      if M.bringBack w m n 90 != Q.bringBack w q n 90 then return some s!"bringBack {w} {n}"
      if M.erase w m n 90 != Q.erase w q n 90 then return some s!"erase {w} {n}"
  for p in [0, 1] do
    if M.page m p != Q.page q p then return some s!"page {p}"
    if M.puzzled m p != Q.puzzled q p then return some s!"puzzled {p}"
    for w in who do
      if M.sealedTo m p w != Q.sealedTo q p w then return some s!"sealedTo {p} {w}"
      if M.dismiss m w p 90 != Q.dismiss q w p 90 then return some s!"dismiss {w} {p}"
      if M.shut m w p 90 != Q.shut q w p 90 then return some s!"shut {w} {p}"
      if M.discard m w p 90 [1] != Q.discard q w p 90 [1] then return some s!"discard {w} {p}"
      if M.letIn m w p .read true 90 [2] != Q.letIn q w p .read true 90 [2] then return some s!"letIn {w} {p}"
  for w in who do
    if M.clashes m w != Q.clashes q w then return some s!"clashes {w}"
    if M.give m w != Q.give q w then return some s!"give {w}"
  for f in all do
    if M.holds m f != Q.holds q f then return some "holds"
    for w in who do for v in who do if M.digest w m v f != Q.digest w q v f then return some s!"digest {w} {v}"
  return none

/-- What there is to show under this name to `me`, going by the model alone. -/
def shown (m : Model.library.State) (me : Who) (acts : List Edit) (n : Name) : Look :=
  let M := Model.library
  { cell := M.cell m n
    on := [0, 1].filter fun p => (M.page m p).contains n
    shows := [0, 1].filter (M.shows m n)
    credits := [0, 1, 2, 3].filter (M.credits m n)
    mine := everyVerdict.filter fun v => acts.any fun e => e.name == n && e.author == me && e.doc == home && M.holds m (.said e) && M.verdict m e == v }
/-- What is wrong with what an application was told, if anything. `was` is what it had and `a` what it has, `old` and `now` are what the model showed for
    each name before and shows now, and `m` and `m'` are the model before and now. -/
def misled (m m' : Model.library.State) (old now : List Look) (a : Screen) (told : List Change) : Option String := Id.run do
  let M := Model.library
  for p in [0, 1] do if a.page p != M.page m' p then return some s!"told page {p}"
  for (l, n) in now.zipIdx do if a.look n != l then return some s!"told look {n}"
  let changed := (now.zipIdx.filter fun (l, n) => l != old.getD n {}).map fun (_, n) => (0, 0, n)
  let pages := fun i (a b : Model.library.State) => [0, 1].flatMap fun p => ((M.page a p).filter fun n => !(M.page b p).contains n).map (i, p, ·)
  let right := changed ++ pages 1 m m' ++ pages 2 m' m
  let all := told.map Kept.what
  if all.length != right.length || all.any fun c => !right.contains c then return some "told what did not change"
  return none

/-- What the histories were like, to see that they are not all about nothing. -/
structure Seen where
  steps : Nat := 0
  told : Nat := 0
  counted : Nat := 0
  refused : Nat := 0
  waiting : Nat := 0
  hidden : Nat := 0
  erased : Nat := 0
  past : Nat := 0
  twice : Nat := 0
  deriving Repr
/-- Plays one history on one device, and stops at the first difference. -/
def play (seed : Nat) (seen : Seen) : Seen × Option String := Id.run do
  let M := Model.library
  let ((all, order, me), _) := (do
    let all ← match ← roll 24 with
      | 0 | 1 | 2 | 3 => goingPast true
      | 4 | 5 | 6 | 7 => goingPast false
      | 8 => twins
      | _ => thrown
    let all := if ← odds 1 6 then all.map turned else all
    let order ← shuffled (all ++ (← some_ all 1 8))
    -- Sometimes one rule comes after everything else.
    let rule ← pick (all.filter fun | .rule _ => true | _ => false) (.junk 0)
    let order := if ← odds 1 4 then order.filter (· != rule) ++ [rule] else order
    let me ← roll 4
    let mut steps : List Step := []
    let mut rest := order
    while !rest.isEmpty do
      let more ← roll 4
      let k := if ← odds 1 5 then 1 + more else 1
      steps := steps ++ [.take { facts := rest.take k }]
      rest := rest.drop k
      if ← odds 1 8 then steps := steps ++ [.forget]
    return (all, steps ++ [.forget, .take { facts := all }], me) : Dice _).run (UInt64.ofNat seed * 0xD1342543DE82EF95 + 77)
  let Q := Told.library me
  let mut m := M.start
  let mut q := Q.start
  let mut screen : Screen := {}
  let mut looks : List Look := []
  let mut seen := seen
  let top := 13
  let acts := all.filterMap fun | .said x => some x | _ => none
  for step in order do
    let m' := M.live me m [step]
    let (q', told) := tell me q step
    screen := told.foldl Change.on screen
    seen := { seen with steps := seen.steps + 1, told := seen.told + told.size }
    if let some what := differs M Q m' q' all top then return (seen, some what)
    if [0, 1].any fun p => Quick.library.page (down q') p != M.page m' p then return (seen, some "the page from the tables")
    let now := (List.range (top + 1)).map (shown m' me acts)
    if let some what := misled m m' looks now screen told.toList then return (seen, some what)
    m := m'; q := q'; looks := now
  let acts := (Model.acts m).eraseDups
  let cells := (List.range top).map (M.cell m)
  return ({ seen with
    counted := seen.counted + (acts.filter (Model.ok m)).length
    refused := seen.refused + (acts.filter fun x => (Model.verdict m x).isRefused).length
    waiting := seen.waiting + (acts.filter fun x => (Model.verdict m x).isWaiting).length
    hidden := seen.hidden + (cells.filter (· == .hidden)).length
    erased := seen.erased + (cells.filter (· == .erased)).length
    past := seen.past + (acts.filter fun x => x.hides.any fun n => Model.ok m x && Model.someAct m fun y => Model.ok m y && Model.wentPast m y x n).length
    twice := seen.twice + if (acts.map (·.name)).eraseDups.length < acts.length then 1 else 0 }, none)

def main (args : List String) : IO UInt32 := do
  let first := (args[0]?.bind (·.toNat?)).getD 0
  let count := (args[1]?.bind (·.toNat?)).getD 300
  let mut seen : Seen := {}
  let mut different := 0
  for seed in [first:first + count] do
    let (s, what) := play seed seen
    seen := s
    if let some what := what then
      different := different + 1
      if different ≤ 5 then IO.println s!"history {seed}: {what}"
  IO.println s!"{count} histories from {first} on, asked after each of {seen.steps} steps, {seen.told} changes told, {different} answered differently. At the end {seen.counted} acts counted, {seen.refused} were refused, {seen.waiting} waited, {seen.hidden} items were hidden, {seen.erased} erased, {seen.past} deletions counted that somebody had gone past, and {seen.twice} histories used a name twice."
  return if different = 0 then 0 else 1
