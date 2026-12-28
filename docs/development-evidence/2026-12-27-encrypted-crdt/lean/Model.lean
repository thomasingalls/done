import Meaning
/-! The smallest library we could find that meets the specification.
    A state is the evidence itself. Every answer asks only what is in it. -/
namespace Ecrdt.Model

/-- The acts and the rules in the evidence, in the order in which they came. -/
def acts (h : List Fact) : List Edit := h.filterMap fun | .said x => some x | _ => none
def rules (h : List Fact) : List Rule := h.filterMap fun | .rule r => some r | _ => none
/-- Is there an act or a rule like this? -/
def someAct (h : List Fact) (p : Edit → Bool) : Bool := (acts h).any p
def someRule (h : List Fact) (p : Rule → Bool) : Bool := (rules h).any p
def everyRule (h : List Fact) (p : Rule → Bool) : Bool := (rules h).all p

def concerns (r : Rule) (w : Who) (p : Part) (k : Kind) : Bool :=
  r.by_ == founder && r.doc == home && r.who == w && r.part == p && r.kind == k
def covers (r : Rule) (n : Cited) : Bool := n.all fun c => c.permits.contains r.name || r.known.contains c.act
/-- Somebody entitled to say so allowed it, under a permission that covers it. -/
def granted (h : List Fact) (w : Who) (p : Part) (k : Kind) (n : Cited) : Bool :=
  w == founder || someRule h fun r => concerns r w p k && r.allow && covers r n
/-- Every refusal of this right that is no older than `r` still honours this act. -/
def lasts (h : List Fact) (w : Who) (p : Part) (k : Kind) (n : Cited) (r : Rule) : Bool :=
  everyRule h fun d => !(concerns d w p k && !d.allow && decide (r.turn ≤ d.turn)) || n.any fun c => d.known.contains c.act
def stands (h : List Fact) (w : Who) (p : Part) (k : Kind) (n : Cited) : Bool :=
  w == founder || someRule h fun r => concerns r w p k && r.allow && covers r n && lasts h w p k n r
def recalls (h : List Fact) (w : Who) (p : Part) (n : Cited) : Bool :=
  w == founder || someRule h fun r => concerns r w p .read && r.allow && covers r n && lasts h w p .read n r && r.past
/-- Somebody entitled to has refused this, and did not list this act. -/
def barred (h : List Fact) (w : Who) (p : Part) (k : Kind) (n : Cited) : Bool :=
  someRule h fun d => concerns d w p k && !d.allow && (n.all fun c => !d.known.contains c.act) &&
    (granted h w p k n || n.all fun c => decide (c.under ≤ d.turn))
def member (h : List Fact) (w : Who) : Bool := w == founder || someRule h fun r => r.who == w && stands h w r.part r.kind none

/-- Whether the act is well made, seen from the act alone. -/
def wellMade (e : Edit) : Bool :=
  e.names.all (decide <| · < e.name) && e.permits.all (decide <| · ≤ e.name) && e.undoes.all (fun m => e.hides == [m]) && (e.erases.isEmpty || e.author == founder)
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
    else if barred h e.author e.part .write e.cited && !stands h e.author e.part .write e.cited then
      .refused .notAllowed
    else if e.needs.any fun n => bad n && !ok n then .refused .restsOnRefused
    else if !granted h e.author e.part .write e.cited || peeks h e then .waiting .noPermissionYet
    else if e.covers.all (known h) && e.needs.all ok then .accepted
    else .waiting .missing
def verdict (h : List Fact) (e : Edit) : Verdict := judge (e.name + 1) h e
def ok (h : List Fact) (e : Edit) : Bool := verdict h e == .accepted

def made (h : List Fact) (n : Name) (p : Edit → Bool) : Bool := someAct h fun x => x.name == n && x.makes && p x
def erased (h : List Fact) (n : Name) : Bool := someAct h fun x => x.erases.contains n && ok h x
/-- Whoever typed `y` in the item, or brought it back, went on past this deletion of it. -/
def wentPast (h : List Fact) (y x : Edit) (n : Name) : Bool := (y.needs.contains n || y.returns.contains n) && y.part == x.part &&
  y.despite.any fun t => (List.range (t + 1)).any fun s => (verdict (upTo s h) x).isRefused && stands (upTo s h) y.author y.part .read none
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
def topName (h : List Fact) : Nat := (acts h).foldr (fun x t => max x.name t) 0
def page (h : List Fact) (p : Part) : List Name :=
  (List.range (topName h + 1)).filter fun n => cell h n == .present && made h n fun x => x.part == p && ok h x
def credits (h : List Fact) (n : Name) (w : Who) : Bool := made h n fun x => ok h x && x.author == w

def final (h : List Fact) (e : Edit) : Bool :=
  e.doc != home || !wellMade e || crosses h e || (e.author == founder && e.needs.isEmpty && e.covers.all (known h))
def gap (h : List Fact) (n : Name) : Bool := !known h n && someAct h fun x =>
  stands h x.author x.part .write x.cited && !(verdict h x).isRefused && (x.after == some n || x.names.contains n)
def clash (r d : Rule) : Bool := d.by_ == r.by_ && d.turn == r.turn && d != r && r.doc == home && d.doc == home
def caught (h : List Fact) (w : Who) : Bool := someRule h fun r => r.by_ == w && someRule h (clash r)
/-- Something unreadable, by somebody who was allowed to change this part, and nothing on record refuses it. -/
def puzzled (h : List Fact) (p : Part) : Bool := h.any fun
  | .newer e => e.part == p && granted h e.author p .write none && (stands h e.author p .write e.cited || !barred h e.author p .write e.cited)
  | _ => false

/-- An erasure by the founder that rests on nothing. No later evidence undoes it. -/
def goneForGood (h : List Fact) (n : Name) : Bool := someAct h fun x =>
  x.author == founder && x.erases.contains n && x.needs.isEmpty && x.undoes.isNone && x.doc == home && wellMade x &&
  x.covers.all fun m => someAct h fun y => y.name == m && y.part == x.part
/-- One's own words, unless one erased them oneself. -/
def erasedBy (h : List Fact) (me : Who) (n : Name) : Bool := someAct h fun x => x.author == me && x.erases.contains n
def ownWords (h : List Fact) (me : Who) (n : Name) : Bool := made h n (·.author == me) && !erasedBy h me n
def kept (h : List Fact) (me : Who) : Fact → Bool
  | .content n _ _ => !goneForGood h n || ownWords h me n
  | .draft e _ => !goneForGood h e.name || (e.author == me && !erasedBy h me e.name)
  | .junk _ => false
  | _ => true
def forget (me : Who) (h : List Fact) : List Fact := h.filter (kept h me)

/-- Holds some right in this part. -/
def holdsIn (h : List Fact) (w : Who) (p : Part) : Bool := stands h w p .read none || stands h w p .write none
/-- Whoever holds a right in a part gets its structure. If they may read it they get the content that is on view there, and if they may read
    what was deleted, also that. Anyone gets what was said about them. -/
def released (h : List Fact) (w : Who) : Fact → Bool
  | .said x | .newer x => holdsIn h w x.part
  | .rule r => holdsIn h w r.part || r.who == w
  | .content n c s => made h n fun x => ok h x && x.lock == lockOf c s && stands h w x.part .read none &&
      (cell h n == .present || cell h n == .hidden && recalls h w x.part none)
  | .draft _ _ | .junk _ => false
def give (h : List Fact) (w : Who) : List Fact := (h.filter (released h w)).eraseDups
/-- Only what is about parts in which both hold a right. -/
def digest (me : Who) (h : List Fact) (you : Who) (f : Fact) : Bool := h.contains f && (place f).any fun p => holdsIn h me p && holdsIn h you p

def mine (me : Who) (h : List Fact) (e : Edit) (c : Content) : Bool :=
  e.author == me && !erasedBy h me e.name && h.any fun
    | .content n d s => n == e.name && d == c && lockOf d s == e.lock && e.makes && someAct h (· == e)
    | .draft x d => x == e && d == c
    | _ => false
/-- Lists everything by that person that is here, whether or not it can be judged yet, so that whoever makes the removal loses nothing they had. -/
def dismiss (h : List Fact) (w : Who) (p : Part) (new : Name) (turn : Nat) : Rule :=
  { name := new, turn, who := w, part := p, allow := false, known := (((acts h).filter fun x => x.author == w && x.part == p).map (·.name)).eraseDups }
def partOf (h : List Fact) (n : Name) : Part := ((acts h).find? (·.name == n)).elim 0 (·.part)
/-- The newest rule of this kind, and the last act in this part that counts. -/
def newest (h : List Fact) (p : Rule → Bool) : Option Rule := ((rules h).filter p).maxOn? (·.turn)
def last (h : List Fact) (p : Part) : Option Edit := ((acts h).filter fun x => x.part == p && ok h x).maxOn? (·.name)
/-- What everything has in common that `me` does to an item. -/
def act (me : Who) (h : List Fact) (item new : Name) : Edit :=
  let r := newest h fun r => concerns r me (partOf h item) .write && r.allow
  { name := new, author := me, part := partOf h item, permits := (r.map (·.name)).toList, under := r.elim 0 (·.turn) }
/-- The highest number of a rule about this part. -/
def highest (h : List Fact) (p : Part) : Option Nat := (newest h fun r => r.by_ == founder && r.doc == home && r.part == p).map (·.turn)
def write (me : Who) (h : List Fact) (item new : Name) : Edit :=
  { act me h item new with makes := true, needs := [item], despite := highest h (partOf h item), after := (last h (partOf h item)).map (·.name) }
def remove (me : Who) (h : List Fact) (item new : Name) : Edit := { act me h item new with hides := [item] }
/-- Reverses every deletion that still hides the item, for that item only. -/
def bringBack (me : Who) (h : List Fact) (item new : Name) : Edit :=
  let e := act me h item new
  { e with
    permits := e.permits ++ ((newest h fun r => concerns r me e.part .read && r.allow && r.past).map (·.name)).toList
    reverses := (((acts h).filter (hides h item)).map fun x => (x.name, item)).eraseDups
    despite := highest h e.part }
def erase (me : Who) (h : List Fact) (item new : Name) : Edit := { act me h item new with erases := [item] }

def library : Library where
  State := List Fact
  start := []
  take s p := s ++ p.facts
  verdict := verdict
  cell := cell
  shows := shows
  page := page
  credits := credits
  final := final
  gap := gap
  caught := caught
  puzzled := puzzled
  forget := forget
  pack s := { facts := s.eraseDups }
  give := give
  sealedTo h p w := stands h w p .read none
  holds h f := h.contains f
  digest := digest
  dismiss := dismiss
  discard _ w p new turn keep := { name := new, turn, who := w, part := p, allow := false, known := keep }
  shut h w p new turn := { dismiss h w p new turn with kind := .read }
  letIn _ w p k past new turn take := { name := new, turn, who := w, part := p, kind := k, allow := true, past, known := take }
  write := write
  remove := remove
  bringBack := bringBack
  erase := erase
  wire := listed
  mine := mine
end Ecrdt.Model
