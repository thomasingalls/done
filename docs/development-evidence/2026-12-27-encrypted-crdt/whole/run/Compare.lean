import Run
import Stories
import OldModel
/-! **The judge against the model of today, on histories made at random.** The proof in `RunRight` is about the definitions. This is a second look, from outside: does the judge, compiled, say of the
    records what `Model` says of the same acts and rules as they are written today?

    Each history is made in the words of today, by several managers in ranks and by people who cheat, and then written in the new words (`Told`). Its names are drawn anew there, because
    names no longer say what came first. Some of it has not arrived, some came twice, and it all comes in any order.

    Where the two differ, `Changed` says why. It is the `judge` of `Model`, line by line, with ten changes that can be switched on one by one. With all of them it has to say exactly what
    the new judge says, with the same reason, of every act of every history. So each difference is one of these changes, or several of them together, and there is no other. -/
open Ecrdt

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
  for i in [0:a.size] do a := a.swapIfInBounds i (i + (← roll (a.size - i)))
  return a.toList

/-! ## Histories, in the words of today -/

def people : List Who := [0, 1, 2, 3, 4]
/-- Somebody says something about rights. Mostly it is somebody who manages, who says how high they stand and names what they have heard. Now and then not. -/
def aRule (all : List Fact) (name : Name) (calm : Bool) : Dice Rule := do
  let part := if ← odds 1 10 then 1 else 0
  let able := people.filter fun w => Model.stands all w part .manage none
  let me ← if ← odds 7 8 then pick (if ← odds 1 3 then able.drop 1 else able) 0 else pick people 0
  -- Today's model works everything out anew for each manager above another. So there are never more than five heights.
  let me := if (Model.rule me all 1 part .manage true false name []).level > 4 then 0 else me
  let who ← pick ((people.drop 1).filter (· != me)) 1
  let kind ← pick (if calm then [.manage, .manage, .write, .write, .read] else [.manage, .manage, .manage, .write, .write, .write, .read, .read]) Kind.write
  let allow ← if calm then pure true else odds 1 2
  let past ← odds 1 2
  let seat := (Model.rule me all who part kind allow past name []).level + 1 + (← roll 3)
  let acts := (Model.acts all).filter (·.author == who) |>.map (·.name)
  let laws := (Model.rules all).filter (·.by_ == who) |>.map (·.name)
  let theirs := if kind = .manage then laws else acts
  let r ← if allow then
      let take ← if ← odds 1 3 then some_ theirs 1 2 else pure []
      pure { Model.rule me all who part kind true past name take with seat }
    else if ← odds 2 5 then pure (Model.rule me all who part kind false false name (Model.honoured all who part kind))
    else pure (Model.rule me all who part kind false false name (← if ← odds 1 3 then some_ theirs 1 2 else pure []))
  let r ← if ← odds 1 5 then pure { r with heard := ← some_ r.heard 2 3 } else pure r
  let r ← if ← odds 1 12 then pure { r with heard := ← some_ ((Model.rules all).map (·.name)) 3 4 } else pure r
  match ← roll 40 with
  | 0 => return { r with level := r.level - 1 }
  | 1 => return { r with level := r.level + 1 }
  | 2 => return { r with permits := [] }
  | 3 => return { r with permits := ← some_ ((Model.rules all).map (·.name)) 1 2 }
  | 4 => return { r with seat := r.level }
  | 5 => return { r with by_ := ← pick people 0 }
  | 6 => return { r with doc := 3 }
  | 7 => return if ← odds 1 3 then { r with heard := name :: r.heard } else r
  | 8 => return { r with past := r.past || r.allow }
  | _ => return r
/-- Somebody does something. -/
def anAct (all : List Fact) (name : Name) : Dice Edit := do
  let acts := Model.acts all; let laws := Model.rules all
  let part := if ← odds 1 8 then 1 else 0
  let able := people.filter fun w => Model.stands all w part .write none
  let me ← if ← odds 9 10 then pick (if ← odds 1 2 then able.drop 1 else able) 0 else pick people 0
  let mine := (laws.filter fun r => r.who == me && r.part == part && r.allow).map (·.name)
  let now := (Model.current all me part .write fun _ => true).toList ++ (Model.current all me part .read (·.past)).toList
  let permits ← match ← roll 12 with | 0 | 1 => some_ mine 1 2 | 2 => some_ (laws.map (·.name)) 1 2 | 3 => pure [] | _ => pure now
  let near := (acts.filter (·.part == part)).map (·.name); let old := acts.map (·.name)
  let things := (acts.filter fun x => x.part == part && x.makes).map (·.name)
  let aim (l : List Name) : Dice Name := do if ← odds 1 25 then pick old 1 else if ← odds 1 150 then roll (name + 3) else pick l (← roll name)
  let a ← aim things; let b ← aim things; let c ← aim near
  let heard ← if ← odds 1 2 then pure (Model.news all part) else some_ (laws.map (·.name)) 2 3
  let e : Edit := { name, author := me, part, permits, heard, after := if ← odds 1 3 then near.getLast? else none }
  let e := if ← odds 1 60 then { e with doc := 3 } else e
  let cuts := acts.flatMap fun x => if x.part == part then x.hides.map (x.name, ·) else []
  match ← roll 16 with
  | 0 | 1 | 2 => return { e with makes := true }
  | 3 | 4 | 5 => return { e with makes := true, needs := [a] }
  | 6 => return { e with makes := true, needs := [a, c] }
  | 7 | 8 =>
    let odd ← odds 1 12
    return { e with hides := [a], undoes := if ← odds 1 4 then some (if odd then b else a) else none }
  | 9 => return { e with hides := [a, c], makes := (← odds 1 3), needs := if ← odds 1 5 then [b] else [] }
  | 10 | 11 =>
    let one ← if ← odds 1 12 then pure (c, a) else pick cuts (c, a)
    let also ← odds 1 4
    let odd ← odds 1 6
    return if cuts.isEmpty && !odd then { e with makes := true } else { e with reverses := [one], makes := also }
  | 12 =>
    let more ← if ← odds 1 12 then pure [(c, a)] else pure []
    let also ← odds 1 4
    return if cuts.isEmpty then { e with makes := true, needs := [b] } else { e with reverses := cuts.take 2 ++ more, needs := if also then [b] else [] }
  | 13 => return { e with needs := [c], makes := (← odds 2 3) }
  | 14 => return { e with author := 0, permits := [], erases := if ← odds 1 4 then [a, c] else [a], needs := if ← odds 1 6 then [b] else [] }
  | _ => return { e with erases := [a] }
/-- It names only what has a smaller name. Whoever takes a name that is taken would otherwise nearly always make a circle. -/
def early (name : Name) : Fact → Fact
  | .rule r => .rule { r with permits := r.permits.filter (· < name), heard := r.heard.filter (· < name) }
  | .said e => .said { e with permits := e.permits.filter (· < name), heard := e.heard.filter (· < name), needs := e.needs.filter (· < name), hides := e.hides.filter (· < name),
                              reverses := e.reverses.filter (fun x => x.1 < name && x.2 < name), erases := e.erases.filter (· < name) }
  | f => f
def history : Dice (List Fact) := do
  let mut all : List Fact := []
  -- Who is let in first, so that there are managers below managers.
  for i in [1:3 + (← roll 3)] do all := all ++ [.rule (← aRule all i true)]
  for i in [all.length + 1:all.length + 2 + (← roll 2)] do all := all ++ [.said { ← anAct all i with makes := true, needs := [], hides := [], reverses := [], erases := [], undoes := none, doc := home }]
  for i in [all.length + 1:all.length + 6 + (← roll 9)] do
    -- Now and then a name is taken already.
    let twin ← odds 1 40
    let name ← if twin then roll i else pure i
    let new ← if ← odds 2 5 then Fact.rule <$> aRule all name false else Fact.said <$> anAct all name
    all := all ++ [if twin then early name new else new]
  return all

/-- One person, whom several managers let in and put out again and again. Some stand above others and some beside them, and each has heard of most of it. That is where the fine print is needed: an ending takes the place of
    another, and a permission goes on from an earlier one. By chance alone it hardly ever comes to that. -/
def tug : Dice (List Fact) := do
  let mut all : List Fact := []
  let seats ← pick [[1, 2, 3], [1, 2, 2], [2, 2, 2], [1, 1, 3], [2, 1, 1]] [1, 2, 3]
  for (w, seat) in [2, 3, 4].zip seats do all := all ++ [.rule { Model.rule 0 all w 0 .manage true (← odds 3 4) all.length [] with seat }]
  let kind ← pick [Kind.write, .write, .write, .read, .manage] .write
  for i in [3:9 + (← roll 5)] do
    let laws := (Model.rules all).map (·.name)
    let mine := ((Model.rules all).filter fun r => r.who == 1 && r.allow).map (·.name)
    let acts := ((Model.acts all).filter (·.author == 1)).map (·.name)
    let bobs := if kind = .manage then ((Model.rules all).filter (·.by_ == 1)).map (·.name) else acts
    if (← odds 2 3) || mine.isEmpty then
      let me ← pick [0, 2, 2, 3, 3, 4, 4] 0
      let allow ← odds 1 2
      let past ← odds 1 2
      let known ← if ← odds 1 2 then some_ bobs 1 2 else pure []
      let r := Model.rule me all 1 0 kind allow (past && allow) i known
      let heard ← if ← odds 1 2 then pure laws else some_ laws 3 4
      all := all ++ [.rule { r with heard, seat := r.level + 1 + (← roll 3) }]
    else if kind = .manage then
      let from_ ← pick mine 0
      let seat := (((Model.rules all).find? (·.name == from_)).map (·.seat)).getD 1
      all := all ++ [.rule { name := i, by_ := 1, permits := [from_], level := seat, who := 4, kind := .write, allow := true, seat := seat + 1, heard := laws }]
    else
      let permits ← if ← odds 2 3 then pure [← pick mine 0] else some_ mine 1 2
      let gives := (Model.current all 1 0 .write fun _ => true).toList
      let cuts := (Model.acts all).flatMap fun x => if x.author != 1 then x.hides.map (x.name, ·) else []
      if kind = .read && !cuts.isEmpty then all := all ++ [.said { name := i, author := 1, permits := permits ++ gives, heard := laws, reverses := [← pick cuts (0, 0)] }]
      else if kind = .read then all := all ++ [.said { name := i, author := 0, makes := true, hides := [i - 1] }]
      else all := all ++ [.said { name := i, author := 1, permits, heard := laws, makes := true, needs := ← some_ acts 1 5 }]
  return all

/-- The same with names that go up from what is named to what names it, if there is no circle. Today that is asked of names. -/
def inTurn (all : List Fact) : Option (List Fact) := Id.run do
  let laws := Model.rules all ++ all.filterMap fun | .rule r => if r.doc = home then none else some r | _ => none
  let acts := all.filterMap fun | .said x => some x | _ => none
  -- Pairs of a name, with whether it is that of a rule, and what it names.
  let refs : List ((Bool × Name) × List (Bool × Name)) := laws.map (fun r => ((true, r.name), (r.permits ++ r.heard).map (true, ·))) ++
    acts.map fun e => ((false, e.name), (e.permits ++ e.heard).map (true, ·) ++ e.names.map (false, ·))
  let mut open_ := (refs.map (·.1)).eraseDups
  let mut done : List (Bool × Name) := (refs.flatMap (·.2)).filter fun n => !open_.contains n
  for _ in refs do
    let now := open_.filter fun n => refs.all fun r => r.1 != n || r.2.all fun m => done.contains m
    done := done ++ now
    open_ := open_.filter fun n => !now.contains n
  if !open_.isEmpty then return none
  let new (rule : Bool) (n : Name) : Name := (done.idxOf (rule, n))
  return some (all.map fun
    | .rule r => .rule { r with name := new true r.name, permits := r.permits.map (new true), heard := r.heard.map (new true), known := r.known.map (new (r.kind == .manage)) }
    | .said e => .said { e with name := new false e.name, permits := e.permits.map (new true), heard := e.heard.map (new true), needs := e.needs.map (new false), hides := e.hides.map (new false),
                                reverses := e.reverses.map fun x => (new false x.1, new false x.2), erases := e.erases.map (new false), undoes := e.undoes.map (new false), after := e.after.map (new false) }
    | f => f)

/-! ## The same history in the new words -/

/-- What has to be known to write it: the new name of each act and of each rule, and all acts there are. -/
structure Told where
  act : Name → Name
  law : Name → Name
  all : List Edit
/-- Which thing that is. What an act makes is the first thing that it does. -/
def Told.thing (t : Told) (n : Name) : One.Id := ⟨t.act n, 0⟩
/-- And which deletion. That comes right after what it makes. -/
def Told.cut (t : Told) (p : Part) (n : Name) : One.Id := ⟨t.act n, if (t.all.find? fun x => x.name == n && x.part == p).any fun x => x.makes && !x.hides.isEmpty then 1 else 0⟩
/-- What was typed into something lies in it. That has to be known and need not count. Everything else that an act needs has to count. -/
def boxOf (e : Edit) : Option Name := if e.makes then e.needs.head? else none
def restOf (e : Edit) : List Name := if e.makes then e.needs.drop 1 else e.needs
def Told.edit (t : Told) (e : Edit) : One.Record := {
  name := t.act e.name, who := e.author, device := e.author, doc := e.doc, part := e.part + 1, under := e.permits.map t.law, heard := e.heard.map t.law, count := e.name
  after := e.after.map t.act, needs := (restOf e).map t.act, undoes := e.undoes.isSome
  body := .does ((if e.makes then [{ does := .make 0 { box := (boxOf e).map t.thing } [e.lock] }] else []) ++
    (if e.hides.isEmpty then [] else [{ does := .hide { these := e.hides.map t.thing } }]) ++ e.reverses.map (fun x => { does := .lift (t.cut e.part x.1) (t.thing x.2) }) ++
    if e.erases.isEmpty then [] else [{ does := .erase { these := e.erases.map t.thing } }]) }
/-- A right that one word stood for may be named by either of the two that it stands for now. Which one makes no difference, so chance decides (by the name). -/
def Told.right (t : Told) (r : Rule) : One.Right := let one := t.law r.name % 2 == 0; match r.kind with
  | .read => if r.allow then (if r.past && one then .recall else .read) else if one then .recall else .read
  | .write => if one then .add else .change
  | .manage => if one then .manage else .admit
def Told.rule (t : Told) (r : Rule) : One.Record :=
  let names := r.known.map (if r.kind == .manage then t.law else t.act)
  { name := t.law r.name, who := r.by_, device := r.by_, doc := r.doc, part := r.part + 1, under := r.permits.map t.law, heard := r.heard.map t.law, place := if r.allow then [] else [r.level]
    body := .says (if r.allow then .give r.who (t.right r) names [r.level, r.seat, if r.past then 1 else 0] else .stop r.who (t.right r) names) }
def Told.fact (t : Told) : Fact → One.Fact
  | .said e => .record (t.edit e)
  | .rule r => .record (t.rule r)
  | .content n c s => .content (t.thing n) 0 c s
  | .draft e c => .live e.author (e.part + 1) 0 c
  | .junk n => .junk n
  | .newer e => .newer (t.edit { e with needs := [] }) .add []

/-! ## What has changed -/

structure Changes where
  /-- The note that a word was typed into has to be known, and need not count. -/
  box : Bool := false
  /-- A name is looked up in the act's own part. So whatever names something in another part waits, and is not refused for it. Nor does it count by it. -/
  part : Bool := false
  /-- Whoever may write may erase what is their own. To erase what others made takes the right to, and whoever lacks it has no right, where before the act was malformed. -/
  own : Bool := false
  /-- Whoever lost the right to read, and brings back what somebody else deleted, is refused, and does not wait. -/
  look : Bool := false
  /-- A deletion or an erasure that says that it needs something is malformed. -/
  alone : Bool := false
  /-- Whoever says that something is a deletion which is none says something false. -/
  cut : Bool := false
  /-- And so does whoever says that an act made something which made nothing. -/
  thing : Bool := false
  /-- What is brought back has to be here, and not only the deletion that it is brought back from. -/
  back : Bool := false
  /-- If what an act needs is here and waits itself, that is said, and not that something is missing. -/
  wait : Bool := false
  /-- Whoever says that they undo their own work no longer says what. It is false if they change anything that somebody else made. -/
  undo : Bool := false
  deriving Repr, BEq
def Changes.all : Changes := ⟨true, true, true, true, true, true, true, true, true, true⟩
def Changes.names : List (String × Changes) := [("box", { box := true }), ("part", { part := true }), ("own", { own := true }), ("look", { look := true }), ("alone", { alone := true }), ("cut", { cut := true }), ("thing", { thing := true }), ("back", { back := true }), ("wait", { wait := true }), ("undo", { undo := true })]
def Changes.or (a b : Changes) : Changes := ⟨a.box || b.box, a.part || b.part, a.own || b.own, a.look || b.look, a.alone || b.alone, a.cut || b.cut, a.thing || b.thing, a.back || b.back, a.wait || b.wait, a.undo || b.undo⟩

/-- `Model.judge`, with these changes. -/
def Changed.judge (c : Changes) : Nat → List Fact → Edit → Verdict
  | 0, _, _ => .waiting .missing
  | k + 1, h, e =>
    let there (p : Edit → Bool) := Model.someAct h fun x => (!c.part || x.part == e.part) && p x
    let ok (n : Name) := there fun x => x.name == n && judge c k h x == .accepted
    let bad (n : Name) := there fun x => x.name == n && (judge c k h x).isRefused
    let known (n : Name) := there (·.name == n)
    let needs := if c.box then restOf e else e.needs
    let boxes := if c.box then (boxOf e).toList else []
    let nothing (x : Edit) := !x.makes && x.hides.isEmpty && x.reverses.isEmpty && x.erases.isEmpty
    let theirs := there fun x => e.erases.contains x.name && x.author != e.author
    if e.doc != home then .refused .elsewhere
    else if !Model.wellMade { e with erases := if c.own then [] else e.erases, undoes := if c.undo then none else e.undoes } || c.alone && !(e.hides.isEmpty && e.erases.isEmpty) && !restOf e == [] then .refused .malformed
    else if (!c.part && Model.someAct h fun x => e.covers.contains x.name && x.part != e.part) || there (fun x => (if c.undo then e.undoes.isSome && e.covers.contains x.name else e.undoes == some x.name) && x.author != e.author) ||
      c.cut && there (fun x => e.lifts.contains x.name && x.hides.isEmpty) || c.thing && there (fun x => (e.hides ++ e.returns ++ e.erases ++ e.lifts ++ boxes).contains x.name && nothing x) then .refused .falseClaim
    else if Model.out h e .write || c.own && theirs && e.author != founder then .refused .notAllowed
    else if c.look && there (fun x => e.lifts.contains x.name && x.author != e.author) && Model.out h e .read then .refused .notAllowed
    else if needs.any fun n => bad n && !ok n then .refused .restsOnRefused
    else if !Model.granted h e.author e.part .write e.cited || (there (fun x => e.lifts.contains x.name && x.author != e.author) && !Model.recalls h e.author e.part e.cited) then .waiting .noPermissionYet
    else if (e.covers ++ (if c.back then e.returns else []) ++ boxes).all known && needs.all ok then .accepted
    else if c.wait && (e.covers ++ (if c.back then e.returns else []) ++ boxes ++ needs).all known then .waiting .restsOnRefused
    else .waiting .missing
def Changed.verdict (c : Changes) (h : List Fact) (e : Edit) : Verdict := judge c (e.name + 1) h e
/-- The reasons, in the new words. -/
def same : Verdict → One.Verdict
  | .accepted => .accepted
  | .refused .elsewhere | .refused .malformed => .refused .form
  | .refused .falseClaim => .refused (.ground .untrue)
  | .refused .notAllowed => .refused (.ground .right)
  | .refused .restsOnRefused => .refused .rests
  | .refused _ => .refused .condition
  | .waiting .noPermissionYet => .waiting .noPermissionYet
  | .waiting .restsOnRefused => .waiting .rests
  | .waiting _ => .waiting .missing

/-! ## The play -/

/-- What the histories were like, to see that they are not all about nothing. -/
structure Seen where
  histories : Nat := 0
  circles : Nat := 0
  acts : Nat := 0
  words : Nat := 0
  /-- Words by others than whoever stands first that count, and histories where words from three heights or more do. -/
  others : Nat := 0
  deep : Nat := 0
  accepted : Nat := 0
  refused : List (One.Why × Nat) := []
  waiting : List (One.Why × Nat) := []
  twins : Nat := 0
  /-- A name stands for two acts here, in one of them the deletion is the first thing that it does and in the other the second, and somebody takes a deletion of that name back. The words of
      today do not say which one they mean, so nothing can be compared with them. -/
  unclear : Nat := 0
  /-- What the model of today says otherwise, by what it takes to explain it. -/
  apart : List (List String × Nat) := []
  /-- Acts that count although the note is out, and among them those where the thing that they were put into is there all the same, because it lies itself in something that is out. -/
  inOut : Nat := 0
  further : Nat := 0
  deriving Repr
def bump [BEq A] (l : List (A × Nat)) (a : A) : List (A × Nat) := if l.any (·.1 == a) then l.map fun x => if x.1 == a then (x.1, x.2 + 1) else x else l ++ [(a, 1)]
/-- The fewest changes that make one verdict of the other. -/
def reasons (h : List Fact) (e : Edit) (now : One.Verdict) : Option (List String) :=
  let sets (n : Nat) : List (List (String × Changes)) := ((List.range (2 ^ Changes.names.length)).map fun m => (Changes.names.zipIdx.filter fun x => (m >>> x.2) % 2 == 1).map (·.1)).filter (·.length == n)
  (List.range (Changes.names.length + 1)).findSome? fun n => (sets n).findSome? fun s =>
    if same (Changed.verdict (s.foldl (fun c x => c.or x.2) {}) h e) == now then some (s.map (·.1)) else none
def nick (r : Rule) : String := s!"rule {r.name} by {r.by_} at {r.level}: {if r.allow then "gives" else "ends"} {r.who} {reprStr r.kind} part {r.part} seat {r.seat} past {r.past} under {r.permits} heard {r.heard} known {r.known}"
def nickE (e : Edit) : String := s!"act {e.name} by {e.author} part {e.part} doc {e.doc} makes {e.makes} needs {e.needs} hides {e.hides} reverses {e.reverses} erases {e.erases} undoes {e.undoes} under {e.permits}"

/-- One history. What is wrong, if anything, and what there was. -/
def play (seed : Nat) (seen : Seen) : Seen × Option String := Id.run do
  let ((all, arrived, again, names), _) := (do
    let all ← if ← odds 1 4 then tug else history
    let part ← if ← odds 1 2 then pure all else some_ all 9 10
    let part := (inTurn part).getD part; let all := part
    let names ← shuffled ((List.range 200).map (· + 1))
    return (all, ← shuffled part, ← shuffled (part ++ (← some_ part 1 3)), names) : Dice _).run (UInt64.ofNat seed * 0xD1342543DE82EF95 + 77)
  let mut seen := { seen with histories := seen.histories + 1 }
  let t : Told := { act := fun n => names.getD (2 * n) 0, law := fun n => names.getD (2 * n + 1) 0, all := all.filterMap fun | .said x => some x | _ => none }
  let new := arrived.map t.fact; let new2 := again.map t.fact
  let judge (h : List One.Fact) : List (Nat × One.Judge) := [1, 2].map fun p => (p, (One.deskOf .today h p).sit)
  let J := judge new; let J2 := judge new2
  let say (J : List (Nat × One.Judge)) (r : One.Record) : One.Verdict := ((J.find? (·.1 == r.part)).map (·.2.verdict r)).getD (.waiting .missing)
  let acts := (arrived.filterMap fun | .said x => some x | _ => none).eraseDups; let laws := (arrived.filterMap fun | .rule r => some r | _ => none).eraseDups
  let tell (what : String) := some (s!"{what}\n    " ++ String.intercalate "\n    " (arrived.map fun | .rule r => nick r ++ (if Model.counts arrived r then " COUNTS" else "") | .said e => nickE e ++ s!"  old {reprStr (Model.verdict arrived e)} new {reprStr (say J (t.edit e))}" | _ => "?"))
  -- In a circle nothing can be told about names, and today's model says that all in it is malformed. The judge has to give an answer, the same one in any order.
  let circle := (inTurn arrived).isNone
  if circle then seen := { seen with circles := seen.circles + 1 }
  let unclear := acts.any fun e => e.lifts.any fun n => ((t.all.filter fun x => x.name == n && x.part == e.part).map fun x => x.makes && !x.hides.isEmpty).eraseDups.length > 1
  if unclear then seen := { seen with unclear := seen.unclear + 1 }
  for e in acts do
    let r := t.edit e; let v := say J r
    if v != say J2 r then return (seen, tell s!"act {e.name}: the order makes a difference")
    seen := { seen with acts := seen.acts + 1 }
    match v with
    | .accepted => seen := { seen with accepted := seen.accepted + 1 }
    | .refused w => seen := { seen with refused := bump seen.refused w }
    | .waiting w => seen := { seen with waiting := bump seen.waiting w }
    if !circle && !unclear then
      let old := same (Model.verdict arrived e); let want := same (Changed.verdict .all arrived e)
      if v != want then return (seen, tell s!"act {e.name}: today {reprStr old}, with the changes {reprStr want}, and the judge says {reprStr v}")
      if v != old then
        match reasons arrived e v with
        | some w => seen := { seen with apart := bump seen.apart w }
        | none => return (seen, tell s!"act {e.name}: nothing explains the difference")
        if v == .accepted && old == .refused .rests then
          let there := (boxOf e).any fun n => acts.any fun x => x.name == n && x.part == e.part && say J (t.edit x) == .accepted
          seen := { seen with inOut := seen.inOut + 1, further := seen.further + if there then 1 else 0 }
  if !circle then
    for r in laws do
      let v := say J (t.rule r)
      if v != say J2 (t.rule r) then return (seen, tell s!"rule {r.name}: the order makes a difference")
      seen := { seen with words := seen.words + 1 }
      if (v == .accepted) != (Model.rules arrived |>.contains r) && Model.counts arrived r || v == .accepted && !Model.counts arrived r then return (seen, tell s!"rule {r.name}: today {Model.counts arrived r}, now {reprStr v}")
      if v == .accepted && r.by_ != 0 then seen := { seen with others := seen.others + 1 }
    -- And what everybody may do from now on.
    for p in [0, 1] do
      let F := One.Ranks.force .today ((One.allRecords new).filter (·.part == p + 1))
      for w in people do
        for (k, x) in [(Kind.read, One.Right.read), (.write, .add), (.write, .change), (.manage, .manage), (.manage, .admit)] do
          if Model.stands arrived w p k none != One.Ranks.has .today F w none x then return (seen, tell s!"{w} may {reprStr x} in {p}: today {Model.stands arrived w p k none}")
        if Model.recalls arrived w p none != One.Ranks.has .today F w none .recall then return (seen, tell s!"{w} may look back in {p}: today {Model.recalls arrived w p none}")
    let heights := ((laws.filter (Model.counts arrived)).map (·.level)).eraseDups
    if heights.length ≥ 3 then seen := { seen with deep := seen.deep + 1 }
  if (acts.map (·.name)).eraseDups.length < acts.length || (laws.map (·.name)).eraseDups.length < laws.length then seen := { seen with twins := seen.twins + 1 }
  return (seen, none)

def main (args : List String) : IO UInt32 := do
  if args == ["stories"] then
    for w in One.Stories.wrong do IO.println s!"story: {w}"
    return if One.Stories.wrong.isEmpty then 0 else 1
  let first := (args[0]?.bind (·.toNat?)).getD 0
  let count := (args[1]?.bind (·.toNat?)).getD 300
  let mut seen : Seen := {}
  let mut different := 0
  for seed in [first:first + count] do
    let (s, what) := play seed seen
    seen := s
    if let some what := what then
      different := different + 1
      if different ≤ 3 then IO.println s!"history {seed}: {what}"
  let row {A} [Repr A] (what : String) (l : List (A × Nat)) : List (String × Nat) := l.map fun x => (what ++ ((reprStr x.1).replace "Ecrdt.One.Why." "" |>.replace "Ecrdt.One.Ground." "" |>.replace "\"" ""), x.2)
  let line (l : List (String × Nat)) : String := String.intercalate "; " (l.map fun x => s!"{x.1}: {x.2}")
  IO.println ("= " ++ line ([("histories", count), ("of them with something that nothing explains", different), ("histories with a circle, where only the order of arrival is tried", seen.circles), ("histories where a name stands for two acts and nobody can say which deletion is taken back, where only the order is tried", seen.unclear), ("histories that use a name twice", seen.twins),
    ("histories where words from three heights or more count", seen.deep), ("words about rights", seen.words), ("of them by others than whoever stands first, and they count", seen.others), ("acts", seen.acts), ("acts that count", seen.accepted)] ++
    row "refused, " seen.refused ++ row "waiting, " seen.waiting ++
    [("acts that count and were typed into something that is out", seen.inOut), ("of these, into something that counts itself, and lies in something that is out", seen.further)]))
  IO.println ("~ " ++ line (row "" seen.apart))
  return if different = 0 then 0 else 1
