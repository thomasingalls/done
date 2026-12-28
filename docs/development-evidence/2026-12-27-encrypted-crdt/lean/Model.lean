import Meaning
/-! The smallest library we could find that meets the specification.
    A state is the evidence itself, without what was made for another document. Every answer asks only what is in it. -/
namespace Ecrdt.Model

/-- The acts and the rules in the evidence, in the order in which they came. -/
def acts (h : List Fact) : List Edit := h.filterMap fun | .said x => if x.doc = home then some x else none | _ => none
def rules (h : List Fact) : List Rule := h.filterMap fun | .rule r => if r.doc = home then some r else none | _ => none
/-- These names in order, each once. Whatever a device lists in what it writes goes through this, so what came first does not show. -/
def inOrder (l : List Name) : List Name := (List.range (l.foldr max 0 + 1)).filter l.contains
/-- Is there an act or a rule like this? -/
def someAct (h : List Fact) (p : Edit → Bool) : Bool := (acts h).any p
def someRule (h : List Fact) (p : Rule → Bool) : Bool := (rules h).any p
def everyRule (h : List Fact) (p : Rule → Bool) : Bool := (rules h).all p

/-- A rule by the founder about this part, and about this right of this person. -/
def on (r : Rule) (p : Part) : Bool := r.by_ == founder && r.part == p && r.heard.all (decide <| · < r.name)
def concerns (r : Rule) (w : Who) (p : Part) (k : Kind) : Bool := on r p && r.who == w && r.kind == k
def covers (r : Rule) (n : Cited) : Bool := n.all fun c => c.permits.contains r.name || r.known.contains c.act
/-- Somebody entitled to say so allowed it, under a permission that covers it. -/
def granted (h : List Fact) (w : Who) (p : Part) (k : Kind) (n : Cited) : Bool :=
  w == founder || someRule h fun r => concerns r w p k && r.allow && covers r n
/-- It ends this right, and no other refusal took its place. -/
def ending (h : List Fact) (w : Who) (p : Part) (k : Kind) (d : Rule) : Bool :=
  concerns d w p k && !d.allow && everyRule h fun c => !(concerns c w p k && !c.allow && c.heard.contains d.name)
/-- Whoever gave this permission had heard of every ending, except of those that honour this act anyway. -/
def lasts (h : List Fact) (w : Who) (p : Part) (k : Kind) (n : Cited) (r : Rule) : Bool :=
  everyRule h fun d => !ending h w p k d || r.heard.contains d.name || n.any fun c => d.known.contains c.act
def stands (h : List Fact) (w : Who) (p : Part) (k : Kind) (n : Cited) : Bool :=
  w == founder || someRule h fun r => concerns r w p k && r.allow && covers r n && lasts h w p k n r
def recalls (h : List Fact) (w : Who) (p : Part) (n : Cited) : Bool :=
  w == founder || someRule h fun r => concerns r w p .read && r.allow && covers r n && lasts h w p .read n r && r.past
/-- The founder's rule of this name about this part is here. -/
def heard (h : List Fact) (p : Part) (n : Name) : Bool := someRule h fun r => on r p && r.name == n
def arrived (h : List Fact) (w : Who) (p : Part) (m : Name) : Bool := someRule h fun r => on r p && r.who == w && r.name == m
/-- An ending does not list this act, and a permission that covers it is here, or every one that it cites. -/
def barred (h : List Fact) (w : Who) (p : Part) (k : Kind) (n : Cited) : Bool :=
  someRule h (fun d => ending h w p k d && n.all fun c => !d.known.contains c.act) && (granted h w p k n || n.all fun c => c.permits.all (arrived h w p))
/-- An ending shuts this act out. -/
def out (h : List Fact) (e : Edit) : Kind → Bool
  | .write => barred h e.author e.part .write e.cited && !stands h e.author e.part .write e.cited
  | .read => barred h e.author e.part .read e.cited && !recalls h e.author e.part e.cited
def member (h : List Fact) (w : Who) : Bool := w == founder || someRule h fun r => r.who == w && stands h w r.part r.kind none

/-- Whether the act is well made, seen from the act alone. -/
def wellMade (e : Edit) : Bool :=
  e.names.all (decide <| · < e.name) &&
    e.permits.all (decide <| · ≤ e.name) && e.heard.all (decide <| · ≤ e.name) && e.undoes.all (fun m => e.hides == [m]) && (e.erases.isEmpty || e.author == founder)
/-- The act reaches into another part, or claims to undo somebody else's work. -/
def crosses (h : List Fact) (e : Edit) : Bool := someAct h fun x =>
  (e.covers.contains x.name && x.part != e.part) || (e.undoes == some x.name && x.author != e.author)
/-- It brings back what somebody else deleted, and its author may not read what was deleted there. -/
def peeks (h : List Fact) (e : Edit) : Bool := someAct h (fun x => e.lifts.contains x.name && x.author != e.author) && !recalls h e.author e.part e.cited
def known (h : List Fact) (n : Name) : Bool := someAct h (·.name == n)

def judge : Nat → List Fact → Edit → Verdict
  | 0, _, _ => .waiting .missing
  | k + 1, h, e =>
    let ok (n : Name) := someAct h fun x => x.name == n && judge k h x == .accepted
    let bad (n : Name) := someAct h fun x => x.name == n && (judge k h x).isRefused
    if e.doc != home then .refused .elsewhere
    else if !wellMade e then .refused .malformed
    else if crosses h e then .refused .falseClaim
    else if out h e .write then .refused .notAllowed
    else if e.needs.any fun n => bad n && !ok n then .refused .restsOnRefused
    else if !granted h e.author e.part .write e.cited || peeks h e then .waiting .noPermissionYet
    else if e.covers.all (known h) && e.needs.all ok then .accepted
    else .waiting .missing
def verdict (h : List Fact) (e : Edit) : Verdict := judge (e.name + 1) h e
def ok (h : List Fact) (e : Edit) : Bool := verdict h e == .accepted

def made (h : List Fact) (n : Name) (p : Edit → Bool) : Bool := someAct h fun x => x.name == n && x.makes && p x
def erased (h : List Fact) (n : Name) : Bool := someAct h fun x => x.erases.contains n && ok h x
/-- The author of `y` had heard of some rules. Whatever the makers of those had heard of, if it is here, is among them too. -/
def noHole (h : List Fact) (y : Edit) : Bool :=
  everyRule h fun r => !(on r y.part && y.told.contains r.name) || r.heard.all fun n => !heard h y.part n || y.told.contains n
/-- Whoever typed `y` in the item, or brought it back, went on past this deletion of it. -/
def wentPast (h : List Fact) (y x : Edit) (n : Name) : Bool := (y.needs.contains n || y.returns.contains n) && y.part == x.part && noHole h y &&
  (verdict (heardBy y h) x).isRefused && stands (heardBy y h) y.author y.part .read none
/-- The deletion counts, and nobody has reversed it or gone on past it. -/
def hides (h : List Fact) (n : Name) (x : Edit) : Bool := x.hides.contains n && ok h x &&
  !someAct h fun y => ok h y && (y.reverses.contains (x.name, n) || wentPast h y x n)
def hidden (h : List Fact) (n : Name) : Bool := someAct h (hides h n)
def cell (h : List Fact) (n : Name) : Cell :=
  if made h n (ok h) then
    if erased h n then .erased else if hidden h n then .hidden else .present
  else if made h n (verdict h · |>.isRefused) then .excluded
  else if made h n (fun _ => true) then .waiting
  else .unknown

def lockOf (c : Content) (salt : Int) : Int := c + salt
def holds (h : List Fact) (n : Name) (c : Content) : Bool := h.any fun
  | .content m d s => m == n && d == c && made h n (fun x => x.lock == lockOf d s && ok h x)
  | _ => false
def shows (h : List Fact) (n : Name) (c : Content) : Bool := cell h n == .present && holds h n c

/-- In order of name. A real library would order by place, which the files on particular kinds deal with. -/
def page (h : List Fact) (p : Part) : List Name :=
  inOrder (((acts h).filter fun x => x.makes && x.part == p && ok h x && cell h x.name == .present).map (·.name))
def credits (h : List Fact) (n : Name) (w : Who) : Bool := made h n fun x => ok h x && x.author == w

def final (h : List Fact) (e : Edit) : Bool :=
  e.doc != home || !wellMade e || crosses h e || (e.author == founder && e.needs.isEmpty && e.covers.all (known h))
/-- Here is an act that its author may make and that nothing refuses, and it mentions this name, or lists it among the rules that its author had heard of.
    Or a rule by the founder lists it. And no such act or rule is here. -/
def gap (h : List Fact) (n : Name) : Bool :=
  someAct h (fun x => stands h x.author x.part .write x.cited && !(verdict h x).isRefused &&
    (!known h n && (x.after == some n || x.names.contains n) || !heard h x.part n && x.heard.contains n)) ||
  someRule h fun r => on r r.part && !heard h r.part n && r.heard.contains n
/-- One gives a right and the other ends it, both by one person, and neither maker had heard of the other. -/
def clash (r d : Rule) : Bool :=
  d.by_ == r.by_ && d.who == r.who && d.part == r.part && d.kind == r.kind && d.allow != r.allow && !d.heard.contains r.name && !r.heard.contains d.name
def clashes (h : List Fact) (w : Who) : Bool := someRule h fun r => r.by_ == w && someRule h (clash r)
/-- Something unreadable, by somebody who was allowed to change this part, and no ending shuts it out. -/
def puzzled (h : List Fact) (p : Part) : Bool := h.any fun
  | .newer e => e.doc == home && e.part == p && granted h e.author p .write none && !out h e .write
  | _ => false

/-- An erasure by the founder that rests on nothing. No later evidence undoes it. -/
def goneForGood (h : List Fact) (n : Name) : Bool := someAct h fun x =>
  x.author == founder && x.erases.contains n && x.needs.isEmpty && x.undoes.isNone && wellMade x &&
  x.covers.all fun m => someAct h fun y => y.name == m && y.part == x.part
/-- One's own words, unless one erased them oneself. An erasure that is not well made, such as one by somebody who may not erase, takes nothing away. -/
def erasedBy (h : List Fact) (me : Who) (n : Name) : Bool := someAct h fun x => x.author == me && x.erases.contains n && wellMade x
def ownWords (h : List Fact) (me : Who) (n : Name) : Bool := made h n (·.author == me) && !erasedBy h me n
def kept (h : List Fact) (me : Who) : Fact → Bool
  | .content n _ _ => !goneForGood h n || ownWords h me n
  | .draft e _ => e.doc == home && (!goneForGood h e.name || (e.author == me && !erasedBy h me e.name))
  | .junk _ => false
  | f => !foreign f
def forget (me : Who) (h : List Fact) : List Fact := h.filter (kept h me)

/-- Holds some right in this part. -/
def holdsIn (h : List Fact) (w : Who) (p : Part) : Bool := stands h w p .read none || stands h w p .write none
/-- Whoever holds a right in a part gets its structure. If they may read it they get the content that is on view there, and if they may read
    what was deleted, also that. Anyone gets what was said about them. -/
def released (h : List Fact) (w : Who) : Fact → Bool
  | .said x | .newer x => x.doc == home && holdsIn h w x.part
  | .rule r => r.doc == home && (holdsIn h w r.part || r.who == w)
  | .content n c s => made h n fun x => ok h x && x.lock == lockOf c s && stands h w x.part .read none &&
      (cell h n == .present || cell h n == .hidden && recalls h w x.part none)
  | .draft _ _ | .junk _ => false
def give (h : List Fact) (w : Who) : List Fact := (h.filter (released h w)).eraseDups
/-- Only what is about parts in which both hold a right. -/
def digest (me : Who) (h : List Fact) (you : Who) (f : Fact) : Bool := h.contains f && (place f).any fun p => holdsIn h me p && holdsIn h you p

def mine (me : Who) (h : List Fact) (e : Edit) (c : Content) : Bool :=
  e.doc == home && e.author == me && !erasedBy h me e.name && h.any fun
    | .content n d s => n == e.name && d == c && lockOf d s == e.lock && e.makes && someAct h (· == e)
    | .draft x d => x == e && d == c
    | _ => false
/-- Every rule by the founder about this part that is here. -/
def news (h : List Fact) (p : Part) : List Name := inOrder (((rules h).filter (on · p)).map (·.name))
/-- What an ending of this right goes on honouring: everything by that person that is here, whether or not it can be judged yet, unless an earlier ending
    shuts it out, and what every earlier ending honours, whether or not it is here. -/
def honoured (h : List Fact) (w : Who) (p : Part) (k : Kind) : List Name :=
  let before := (rules h).filter (ending h w p k)
  inOrder (((acts h).filter fun x => x.author == w && x.part == p && !out h x k).map (·.name) ++
    (before.flatMap (·.known)).filter fun n => before.all (·.known.contains n))
def rule (h : List Fact) (w : Who) (p : Part) (k : Kind) (allow : Bool) (new : Name) (known : List Name) : Rule :=
  { name := new, who := w, part := p, kind := k, allow, known, heard := news h p }
def partOf (h : List Fact) (n : Name) : Part := (((acts h).filter (·.name == n)).map (·.part)).max?.getD 0
/-- A permission that holds now, by name, if there is one. Of several the one with the highest name, so that two devices with the same evidence cite the same. -/
def current (h : List Fact) (w : Who) (p : Part) (k : Kind) (also : Rule → Bool) : Option Name :=
  (((rules h).filter fun r => concerns r w p k && r.allow && lasts h w p k none r && also r).map (·.name)).max?
/-- The last act in this part that counts. -/
def last (h : List Fact) (p : Part) : Option Name := (((acts h).filter fun x => x.part == p && ok h x).map (·.name)).max?
/-- What everything has in common that `me` does to an item. -/
def act (me : Who) (h : List Fact) (item new : Name) : Edit :=
  let p := partOf h item
  { name := new, author := me, part := p, permits := (current h me p .write fun _ => true).toList, heard := news h p }
def write (me : Who) (h : List Fact) (item new : Name) : Edit :=
  { act me h item new with makes := true, needs := [item], after := last h (partOf h item) }
def remove (me : Who) (h : List Fact) (item new : Name) : Edit := { act me h item new with hides := [item] }
/-- Reverses every deletion that still hides the item, for that item only. -/
def bringBack (me : Who) (h : List Fact) (item new : Name) : Edit :=
  let e := act me h item new
  { e with
    permits := e.permits ++ (current h me e.part .read (·.past)).toList
    reverses := (inOrder (((acts h).filter (hides h item)).map (·.name))).map (·, item) }
def erase (me : Who) (h : List Fact) (item new : Name) : Edit := { act me h item new with erases := [item] }

def library : Library where
  State := List Fact
  start := []
  take s p := s ++ p.facts.filter (!foreign ·)
  verdict := verdict
  cell := cell
  shows := shows
  page := page
  credits := credits
  final := final
  gap := gap
  clashes := clashes
  puzzled := puzzled
  forget := forget
  pack s := { facts := s.eraseDups }
  give := give
  sealedTo h p w := stands h w p .read none
  holds h f := h.contains f
  digest := digest
  dismiss h w p new := rule h w p .write false new (honoured h w p .write)
  discard h w p new keep := rule h w p .write false new keep
  shut h w p new := rule h w p .read false new (honoured h w p .read)
  letIn h w p k past new take := { rule h w p k true new take with past }
  write := write
  remove := remove
  bringBack := bringBack
  erase := erase
  wire := listed
  mine := mine
end Ecrdt.Model
