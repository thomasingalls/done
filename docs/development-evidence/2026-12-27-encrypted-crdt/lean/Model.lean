import Meaning
/-! The smallest library we could find that meets the specification.
    A state is the evidence itself. Every answer asks only what is in it. -/
namespace Ecrdt.Model

/-- Is there an act or a rule like this in the evidence? -/
def someAct (h : List Fact) (p : Edit → Bool) : Bool := h.any fun | .said x => p x | _ => false
def someRule (h : List Fact) (p : Rule → Bool) : Bool := h.any fun | .rule r => p r | _ => false
def everyRule (h : List Fact) (p : Rule → Bool) : Bool := h.all fun | .rule r => p r | _ => true

def concerns (r : Rule) (w : Who) (p : Part) (k : Kind) : Bool :=
  r.by_ == founder && r.doc == home && r.who == w && r.part == p && r.kind == k
def covers (r : Rule) (n : Cited) : Bool := n.all fun c => r.turn == c.2 || r.known.contains c.1
/-- Somebody entitled to say so allowed it, under a permission that covers it. -/
def granted (h : List Fact) (w : Who) (p : Part) (k : Kind) (n : Cited) : Bool :=
  w == founder || someRule h fun r => concerns r w p k && r.allow && covers r n
/-- A permission stands if every refusal at least as recent still honours this act. -/
def stands (h : List Fact) (w : Who) (p : Part) (k : Kind) (n : Cited) : Bool :=
  w == founder || someRule h fun r => concerns r w p k && r.allow && covers r n &&
    everyRule h fun d => !(concerns d w p k && !d.allow && decide (r.turn ≤ d.turn)) || n.any fun c => d.known.contains c.1
/-- Somebody entitled to has refused this, and did not list this act. -/
def barred (h : List Fact) (w : Who) (p : Part) (k : Kind) (n : Cited) : Bool :=
  someRule h fun d => concerns d w p k && !d.allow && n.all fun c => !d.known.contains c.1
def member (h : List Fact) (w : Who) : Bool := w == founder || someRule h fun r => r.who == w && stands h w r.part r.kind none

/-- Whether the act is well made, seen from the act alone. -/
def wellMade (e : Edit) : Bool :=
  e.names.all (decide <| · < e.name) && e.undoes.all (fun m => e.hides == [m]) && (e.erases.isEmpty || e.author == founder)
/-- The act reaches into another part, or claims to undo somebody else's work. -/
def crosses (h : List Fact) (e : Edit) : Bool := someAct h fun x =>
  (e.covers.contains x.name && x.part != e.part) || (e.undoes == some x.name && x.author != e.author)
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
    else if !granted h e.author e.part .write e.cited then .waiting .noPermissionYet
    else if e.covers.all (known h) && e.needs.all ok then .accepted
    else .waiting .missing
def verdict (h : List Fact) (e : Edit) : Verdict := judge (e.name + 1) h e
def ok (h : List Fact) (e : Edit) : Bool := verdict h e == .accepted

def made (h : List Fact) (n : Name) (p : Edit → Bool) : Bool := someAct h fun x => x.name == n && x.makes && p x
def erased (h : List Fact) (n : Name) : Bool := someAct h fun x => x.erases.contains n && ok h x
def reversed (h : List Fact) (n : Name) : Bool := someAct h fun x => x.reverses.contains n && ok h x
def hidden (h : List Fact) (n : Name) : Bool := someAct h fun x => x.hides.contains n && ok h x && !reversed h x.name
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
def topName (h : List Fact) : Nat := h.foldr (fun f t => match f with | .said x => max x.name t | _ => t) 0
def page (h : List Fact) (p : Part) : List Name :=
  (List.range (topName h + 1)).filter fun n => cell h n == .present && made h n fun x => x.part == p && ok h x
def credits (h : List Fact) (n : Name) (w : Who) : Bool := made h n fun x => ok h x && x.author == w

def final (h : List Fact) (e : Edit) : Bool :=
  e.doc != home || !wellMade e || crosses h e || (e.author == founder && e.needs.isEmpty && e.covers.all (known h))
def gap (h : List Fact) (n : Name) : Bool := someAct h (fun x => x.after == some n || x.names.contains n) && !known h n
def clash (r d : Rule) : Bool := d.by_ == r.by_ && d.turn == r.turn && d != r && r.doc == home && d.doc == home
def caught (h : List Fact) (w : Who) : Bool := someRule h fun r => r.by_ == w && someRule h (clash r)
def puzzled (h : List Fact) : Bool := h.any fun | .newer _ => true | _ => false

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
/-- Whoever holds a right in a part gets its structure, and content that is on view there if they may read it, and where the past is shared also what was only deleted. Anyone gets what was said about them. -/
def released (h : List Fact) (w : Who) : Fact → Bool
  | .said x => holdsIn h w x.part
  | .newer _ => member h w
  | .rule r => holdsIn h w r.part || r.who == w
  | .content n c s => made h n fun x => ok h x && x.lock == lockOf c s && stands h w x.part .read none &&
      (cell h n == .present || cell h n == .hidden && sharesPast x.part)
  | .draft _ _ | .junk _ => false
def give (h : List Fact) (w : Who) : List Fact := h.filter (released h w)

def mine (me : Who) (h : List Fact) (e : Edit) (c : Content) : Bool :=
  e.author == me && !erasedBy h me e.name && h.any fun
    | .content n d s => n == e.name && d == c && lockOf d s == e.lock && e.makes && someAct h (· == e)
    | .draft x d => x == e && d == c
    | _ => false
/-- Lists everything by that person that is here, whether or not it can be judged yet, so that whoever makes the removal loses nothing they had. -/
def dismiss (h : List Fact) (w : Who) (p : Part) (turn : Nat) : Rule :=
  { turn, who := w, part := p, allow := false
    known := h.filterMap fun | .said x => if x.author == w && x.part == p then some x.name else none | _ => none }
def discard (_ : List Fact) (w : Who) (p : Part) (turn : Nat) (keep : List Name) : Rule := { turn, who := w, part := p, allow := false, known := keep }
def shut (_ : List Fact) (w : Who) (p : Part) (turn : Nat) : Rule := { turn, who := w, part := p, kind := .read, allow := false }
def partOf (h : List Fact) (n : Name) : Part := (h.findSome? fun | .said x => if x.name == n then some x.part else none | _ => none).getD 0
/-- Deletions of an item that were refused, as far as is known here. -/
def refusedOn (h : List Fact) (n : Name) : List Name := h.filterMap fun
  | .said x => if x.hides.contains n && x.part == partOf h n && (verdict h x).isRefused then some x.name else none
  | _ => none
/-- The number of a permission of theirs that stands. -/
def standing (h : List Fact) (w : Who) (p : Part) : Nat := (h.findSome? fun
  | .rule r => if concerns r w p .write && r.allow && everyRule h (fun d => !(concerns d w p .write && !d.allow && decide (r.turn ≤ d.turn))) then some r.turn else none
  | _ => none).getD 0
/-- Whoever writes in an item although a deletion of it was refused says so. If that deletion ever counts again, this act has reversed it. -/
def write (me : Who) (h : List Fact) (item new : Name) : Edit :=
  { name := new, author := me, part := partOf h item, under := standing h me (partOf h item), makes := true, needs := [item], reverses := refusedOn h item }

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
  pack s := { facts := s }
  give := give
  sealedTo h p w := stands h w p .read none
  holds h f := h.contains f
  digest h f := shared f && h.contains f
  dismiss := dismiss
  discard := discard
  shut := shut
  write := write
  wire := listed
  mine := mine
end Ecrdt.Model
