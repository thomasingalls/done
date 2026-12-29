import Rule
/-! **The same rule as a program.** `lists` works out what `Rule.Lists` says, by trying every order. It is meant for small histories and for comparing with `rule.py`, and is no way to build
    a library. Each function stands beside the definition of the same name in `Rule`. -/
namespace Ecrdt.Equal.Runs
open Ecrdt.Equal (Who Does Choice)

structure Said where
  name : Nat
  by_ : Who
  does : Does := .nothing
  /-- The names of all that its maker had heard of. -/
  heard : List Nat := []
  /-- And what of that this ending does not let stand. -/
  leaves : List Nat := []
  /-- Signed by themselves, and not by an agent for them. -/
  own : Bool := true
  deriving DecidableEq, Repr
def Said.knows (n m : Said) : Bool := m.name == n.name || n.heard.contains m.name
def Said.spares (n m : Said) : Bool := n.knows m && (m.name == n.name || !n.leaves.contains m.name)
theorem Said.spares_knows {n m : Said} (h : n.spares m = true) : n.knows m = true := ((Bool.and_eq_true _ _).mp h).1
/-- As `Rule` wants to have it. -/
def signed (c : Choice := {}) : Signed Said :=
  { c with by_ := Said.by_, does := Said.does, knows := fun n m => n.knows m = true, self := fun n => by simp [Said.knows], spares := fun n m => n.spares m = true,
           spares_self := fun n => by simp [Said.spares, Said.knows], early := fun _ _ h _ => Said.spares_knows h, own := fun n => n.own = true }

def lets (g : Said) (p : Who) : Bool := match g.does with | .in_ q => p == q | .these l => l.contains p | _ => false
def after (n m : Said) : Bool := n.knows m && !m.knows n
structure Roll where
  has : List Who
  may : Said → Bool
  clear : Who → Said → Bool
  kept : Said → Bool
  said : List Said
  owner : Option Who
/-- Each once. -/
def each (l : List Who) : List Who := l.foldr (fun a b => if b.contains a then b else a :: b) []
def most (l : List Who) (p : Who → Bool) : Bool := l.length < 2 * (l.filter p).length && 1 < (l.filter p).length
def many (k : Nat) (l yes : List Who) : Bool := k ≤ yes.length || l.all yes.contains
def voices (r : Roll) (l : List Who) (spoke : Who → Bool) : List Who := l.filter fun p => r.owner != some p || spoke p
def favours (d : Does) (p : Who) : Bool := d == .in_ p || d == .hand p
section
variable (c : Choice) (g : List Said) (asked : List Who)
def offered (r : Roll) (n : Said) : Bool := r.said.any fun m => r.owner == some m.by_ && m.does == .hand n.by_ && n.knows m
def may_ (r : Roll) (n : Said) : Bool := r.may n && match n.does with
  | .in_ p => r.clear p n
  | .out p => (r.has.contains p || asked.contains p) && r.has.any (· != p) && (r.owner != some p || n.by_ == p)
  | .hand p => n.by_ == p && offered r n
  | _ => false
def enough (r : Roll) (n : Said) : Bool := r.owner == some n.by_ || many c.takes r.has (each (n.by_ :: (r.said.filter fun m => m.does == n.does && n.knows m).map (·.by_)))
def works (r : Roll) (n : Said) : Bool := match n.does with
  | .in_ _ => may_ asked r n && enough c r n
  | .out p => may_ asked r n && (n.by_ == p || enough c r n)
  | .these l => let signed := fun p => g.any fun u => u.by_ == p && u.does == .these l && n.knows u
      !l.isEmpty && most (voices r asked signed) signed && many c.takes asked (asked.filter signed) && match r.owner with | none => true | some o => l.contains o || signed o
  | .hand _ => may_ asked r n
  | .nothing => false
/-- `l` are the words that are asked, and `who` all who could have one. -/
def gone_ (who : List Who) (l : List Said) (r : Roll) (n m : Said) : Bool := (!(l.contains n && n.by_ != m.by_ || n.does == .out n.by_) || !n.spares m) && (m.knows n || n.does == .out n.by_ || l.contains n && r.owner == some n.by_ && !n.spares m ||
  many c.takes who (each ((l.filter fun u => u.does == n.does && n.knows u && !u.spares m).map (·.by_))))
def Roll.with_ (r : Roll) (n : Said) : Roll := match n.does with
  | .in_ p => ⟨if r.has.contains p then r.has else p :: r.has, fun m => m.by_ == p && m.knows n || r.may m, r.clear, fun m => m.by_ == p && m.knows n || r.kept m,
      r.said.filter fun m => m.does != .out p || !n.knows m || r.has.contains p, r.owner⟩
  | .out p => ⟨r.has.filter (· != p), fun m => m.by_ != p && r.may m, fun q m => r.clear q m && (q != p || m.knows n || n.by_ != p && m.does == .out p && n.knows m), fun m => r.kept m && (m.by_ != p || !gone_ c r.has r.said r n m),
      r.said.filter fun m => m.by_ != p && (!favours m.does p || !r.has.contains p && n.knows m), r.owner.filter (· != p)⟩
  | .these l => ⟨each l, fun m => l.contains m.by_ && (r.may m || m.knows n), fun q m => r.clear q m && (l.contains q || m.knows n),
      fun m => (r.kept m || l.contains m.by_ && m.knows n) && (l.contains m.by_ || !r.has.contains m.by_ || !gone_ c asked (g.filter fun u => asked.contains u.by_) r n m),
      r.said.filter fun m => l.contains m.by_ && match m.does with | .in_ q => l.contains q | .hand q => l.contains q | .out q => !n.knows m || !l.contains q | _ => true, r.owner.filter l.contains⟩
  | .hand p => ⟨r.has, r.may, r.clear, r.kept, r.said.filter fun m => match m.does with | .hand _ => false | .out q => q != p | _ => true, some p⟩
  | .nothing => r
def back : Does → Does → Bool | .in_ p, .out q => p == q | .out p, .in_ q => p == q | .hand _, .hand _ => true | _, _ => false
def stands (r : Roll) (n : Said) : Bool := r.may n && match n.does with
  | .in_ p => r.clear p n
  | .out p => p != n.by_ && r.owner != some p
  | .hand p => p != n.by_ && r.owner == some n.by_ && r.clear p n
  | _ => false
def drops (r : Roll) (n m : Said) : Bool := n.does == .out m.by_ && !r.has.contains m.by_ && r.clear m.by_ n && gone_ c r.has ((n :: r.said).filter (r.clear m.by_)) r n m
def Roll.says (r : Roll) (n : Said) : Roll := if r.may n then
    ⟨r.has, r.may, r.clear, fun m => r.kept m && !drops c r n m, (if stands r n then [n] else []) ++ r.said.filter fun m => !(m.by_ == n.by_ && n.knows m && back n.does m.does), r.owner⟩ else r
def Roll.then_ (r : Roll) (n : Said) : Roll := if works c g asked r n then (r.says c n).with_ c g asked n else r.says c n
end
/-- Every order that fits. The first is one whose maker had heard of none of the others. -/
def orders : Nat → List Said → List (List Said)
  | 0, g => if g.isEmpty then [[]] else []
  | k + 1, g => if g.isEmpty then [[]] else g.flatMap fun n => if g.any (after n) then [] else (orders k (g.erase n)).map (n :: ·)
def ends (c : Choice) (r : Roll) (g : List Said) : List Roll := (orders g.length g).map (·.foldl (Roll.then_ c g r.has) r)
section
variable (c : Choice) (a : List Said)
def rest (done : List Said) : List Said := a.filter fun n => n.does != .nothing && !done.contains n
def grow (rs : List Said) (l : List Said) : List Said := rs.filter fun n => l.contains n || l.any fun g => lets g n.by_ && n.knows g
def live (done : List Said) (r : Roll) : List Said := let rs := rest a done; Nat.repeat (grow rs) rs.length (rs.filter r.may)
def went (p : Who) (c y : Said) : Bool := a.any fun m => m.by_ == p && m.knows c && !m.knows y && m.own
def sure (own : Option Who) (p q : Who → Bool) : Bool := match own with | some o => p o && !q o | none => false
def says (r : Roll) (p q : Who → Bool) : Bool := let l := voices r r.has fun x => p x || q x; sure r.owner p q || !sure r.owner q p && most l p && !most l q
/-- `n` had heard of `m`, or names somebody's change among `l` that had, and so on: whoever names a change says that it was there, and with it all that it had heard. -/
def reach (l : List Said) (n m : Said) : Bool :=
  let step := fun (s : List Said) => l.filter fun g => s.contains g || s.any fun u => u.knows g
  n.knows m || (Nat.repeat step l.length (l.filter fun g => n.knows g)).any fun g => g.knows m
/-- `l` is what can still happen. -/
def before (l : List Said) (r : Roll) (x y : Said) : Bool :=
  after y x || reach l y x && !reach l x y || !reach l y x && !reach l x y && says r (went a · x y) (went a · y x)
/-- All that has to go with this, because it does not come after it. -/
def close (r : Roll) (l : List Said) (k : List Said) : List Said := l.filter fun y => k.contains y || k.any fun x => !before a l r x y
def same (l m : List Who) : Bool := l.all m.contains && m.all l.contains
def settled (es : List Roll) : Bool := match es with | [] => false | e :: es => es.all fun d => same e.has d.has && e.owner == d.owner
def shortest : List (List Said) → Option (List Said)
  | [] => none
  | k :: ks => match shortest ks with | none => some k | some b => some (if k.length ≤ b.length then k else b)
/-- The smallest group that comes before the rest and reads the same in every order. -/
def next (l : List Said) (r : Roll) : Option (List Said) :=
  let ks := l.map fun x => Nat.repeat (close a r l) l.length (l.filter (· == x))
  let good := ks.filter fun k => settled (ends c r k)
  shortest good
end
def Roll.fix (r : Roll) (es : List Roll) : Roll :=
  ⟨(es.head?.map (·.has)).getD [], fun m => es.all (·.may m) || r.may m && es.any (·.may m), fun p m => es.all (·.clear p m), fun m => es.all (·.kept m) || r.kept m && es.any (·.kept m),
    ((es.head?.map (·.said)).getD []).filter fun m => es.all (·.said.contains m), es.head?.bind (·.owner)⟩
def go (c : Choice) (a : List Said) : Nat → List Said → Roll → List Said × Roll
  | 0, done, r => (done, r)
  | k + 1, done, r => match next c a (live a done r) r with
    | none => (done, r)
    | some k' => go c a k (done ++ k') (r.fix (ends c r k'))
def start (c : Choice) (first : List Who) : Roll := ⟨first, fun m => first.contains m.by_, fun _ _ => true, fun m => first.contains m.by_, [], c.owner.filter first.contains⟩
/-- What can come out. -/
def comes (a : List Said) (first : List Who) (c : Choice := {}) : List Roll := let (done, r) := go c a a.length [] (start c first); ends c r (live a done r)
def lists (a : List Said) (first : List Who) (c : Choice := {}) : List (List Who) := (comes a first c).map (·.has)
/-- What an application shows: who manages, and who is there and open. -/
def show_ (a : List Said) (first : List Who) (c : Choice := {}) : List Who × List Who :=
  let ls := lists a first c; let all := (ls.flatMap id).eraseDups.mergeSort
  (all.filter fun p => ls.all (·.contains p), all.filter fun p => !ls.all (·.contains p))
/-- Whose the document may be. -/
def owners (a : List Said) (first : List Who) (c : Choice := {}) : List Who := ((comes a first c).filterMap (·.owner)).eraseDups.mergeSort
/-- What somebody has said, and still needs others, whichever came first: who says it, and what. -/
def waits (a : List Said) (first : List Who) (c : Choice := {}) : List (Who × Does) := let es := comes a first c
  (a.filter fun m => es.all fun e => e.said.contains m && match m.does with | .in_ p => !e.has.contains p | .out p => e.has.contains p | _ => true).map fun m => (m.by_, m.does)
/-- An act counts (1), does not (2), or nobody can say yet (0). -/
def stays (a : List Said) (first : List Who) (m : Said) (c : Choice := {}) : Nat :=
  let (done, r) := go c a a.length [] (start c first); let es := ends c r (live a done r)
  if es.any (·.kept m) && (es.all (·.kept m) || r.kept m) then 1 else if es.any (·.kept m) then 0 else 2

/-! Histories come in as numbers: `first takes owner|by does who heard leaves|...`, where `does` is I, O, L, H or N, and `first`, `who`, `heard` and `leaves` are lists with commas, or `-`. The names are the places in the list. -/
def nums (s : String) : List Nat := if s == "-" then [] else (s.splitOn ",").filterMap String.toNat?
def read (line : String) : (List Who × Choice) × List Said :=
  match line.trimAscii.toString.splitOn "|" with
  | f :: rows => (match f.splitOn " " with | [f, k, o] => (nums f, ⟨k.toNat?.getD 1, o.toNat?⟩) | _ => (nums f, {}), rows.zipIdx.map fun (x, i) => match x.splitOn " " with
    | b :: k :: w :: h :: l => ⟨i, b.toNat?.getD 0, match k with | "I" => .in_ ((nums w).headD 0) | "O" => .out ((nums w).headD 0) | "L" => .these (nums w) | "H" => .hand ((nums w).headD 0) | _ => .nothing, nums h, nums (l.headD "-"), true⟩
    | _ => ⟨i, 0, .nothing, [], [], true⟩)
  | [] => (([], {}), [])
end Ecrdt.Equal.Runs
open Ecrdt.Equal.Runs in
def main : IO Unit := do
  let i ← IO.getStdin
  repeat
    let l ← i.getLine
    if l.isEmpty then break
    let ((f, c), a) := read l
    let (s, o) := show_ a f c
    IO.println s!"{",".intercalate (s.map toString)}|{",".intercalate (o.map toString)}|{"".intercalate (a.map fun m => toString (stays a f m c))}|{",".intercalate ((owners a f c).map toString)}"
