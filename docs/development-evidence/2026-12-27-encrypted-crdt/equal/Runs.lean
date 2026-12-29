import Rule
/-! **The same rule as a program.** `lists` works out what `Rule.Lists` says, by trying every order. It is meant for small histories and for comparing with `rule.py`, and is no way to build
    a library. Each function stands beside the definition of the same name in `Rule`. -/
namespace Ecrdt.Equal.Runs
open Ecrdt.Equal (Who Does)

structure Said where
  name : Nat
  by_ : Who
  does : Does := .nothing
  /-- The names of all that its maker had heard of. -/
  heard : List Nat := []
  deriving DecidableEq, Repr
def Said.knows (n m : Said) : Bool := m.name == n.name || n.heard.contains m.name
/-- As `Rule` wants to have it. -/
def signed : Signed Said := ⟨Said.by_, Said.does, fun n m => n.knows m = true, fun n => by simp [Said.knows]⟩

def lets (g : Said) (p : Who) : Bool := match g.does with | .in_ q => p == q | .these l => l.contains p | _ => false
def after (n m : Said) : Bool := n.knows m && !m.knows n
structure Roll where
  has : List Who
  may : Said → Bool
  clear : Who → Said → Bool
  kept : Said → Bool
/-- Each once. -/
def each (l : List Who) : List Who := l.foldr (fun a b => if b.contains a then b else a :: b) []
def most (l : List Who) (p : Who → Bool) : Bool := l.length < 2 * (l.filter p).length && 1 < (l.filter p).length
section
variable (g : List Said) (asked : List Who)
def works (r : Roll) (n : Said) : Bool := match n.does with
  | .in_ p => r.may n && r.clear p n
  | .out p => r.may n && (r.has.contains p || asked.contains p) && r.has.any (· != p)
  | .these l => !l.isEmpty && most asked fun p => g.any fun u => u.by_ == p && u.does == .these l && n.knows u
  | .nothing => false
def Roll.with_ (r : Roll) (n : Said) : Roll := match n.does with
  | .in_ p => ⟨if r.has.contains p then r.has else p :: r.has, fun m => m.by_ == p && m.knows n || r.may m, r.clear, fun m => m.by_ == p && m.knows n || r.kept m⟩
  | .out p => ⟨r.has.filter (· != p), fun m => m.by_ != p && r.may m, fun q m => r.clear q m && (q != p || m.knows n), fun m => r.kept m && (m.by_ != p || n.knows m)⟩
  | .these l => ⟨each l, fun m => l.contains m.by_ && (r.may m || m.knows n), fun q m => r.clear q m && (l.contains q || m.knows n),
      fun m => (r.kept m || l.contains m.by_ && m.knows n) && (l.contains m.by_ || n.knows m)⟩
  | .nothing => r
def Roll.then_ (r : Roll) (n : Said) : Roll := if works g asked r n then r.with_ n else r
end
/-- Every order that fits. The first is one whose maker had heard of none of the others. -/
def orders : Nat → List Said → List (List Said)
  | 0, g => if g.isEmpty then [[]] else []
  | k + 1, g => if g.isEmpty then [[]] else g.flatMap fun n => if g.any (after n) then [] else (orders k (g.erase n)).map (n :: ·)
def ends (r : Roll) (g : List Said) : List Roll := (orders g.length g).map (·.foldl (Roll.then_ g r.has) r)
section
variable (a : List Said)
def rest (done : List Said) : List Said := a.filter fun n => n.does != .nothing && !done.contains n
def grow (rs : List Said) (l : List Said) : List Said := rs.filter fun n => l.contains n || l.any fun g => lets g n.by_ && n.knows g
def live (done : List Said) (r : Roll) : List Said := let rs := rest a done; Nat.repeat (grow rs) rs.length (rs.filter r.may)
def went (p : Who) (c y : Said) : Bool := a.any fun m => m.by_ == p && m.knows c && !m.knows y
def before (asked : List Who) (c y : Said) : Bool :=
  after y c || !y.knows c && !c.knows y && most asked (went a · c y) && !most asked (went a · y c)
/-- All that has to go with this, because it does not come after it. -/
def close (asked : List Who) (l : List Said) (k : List Said) : List Said := l.filter fun y => k.contains y || k.any fun c => !before a asked c y
def same (l m : List Who) : Bool := l.all m.contains && m.all l.contains
def settled (es : List Roll) : Bool := match es with | [] => false | e :: es => es.all fun d => same e.has d.has
def shortest : List (List Said) → Option (List Said)
  | [] => none
  | k :: ks => match shortest ks with | none => some k | some b => some (if k.length ≤ b.length then k else b)
/-- The smallest group that comes before the rest and reads the same in every order. -/
def next (l : List Said) (r : Roll) : Option (List Said) :=
  let ks := l.map fun c => Nat.repeat (close a r.has l) l.length (l.filter (· == c))
  let good := ks.filter fun k => settled (ends r k)
  shortest good
end
def Roll.fix (r : Roll) (es : List Roll) : Roll :=
  ⟨(es.head?.map (·.has)).getD [], fun m => es.all (·.may m) || r.may m && es.any (·.may m), fun p m => es.all (·.clear p m), fun m => es.all (·.kept m) || r.kept m && es.any (·.kept m)⟩
def go (a : List Said) : Nat → List Said → Roll → List Said × Roll
  | 0, done, r => (done, r)
  | k + 1, done, r => match next a (live a done r) r with
    | none => (done, r)
    | some k' => go a k (done ++ k') (r.fix (ends r k'))
def start (first : List Who) : Roll := ⟨first, fun m => first.contains m.by_, fun _ _ => true, fun m => first.contains m.by_⟩
/-- What can come out. -/
def comes (a : List Said) (first : List Who) : List Roll := let (done, r) := go a a.length [] (start first); ends r (live a done r)
def lists (a : List Said) (first : List Who) : List (List Who) := (comes a first).map (·.has)
/-- What an application shows: who manages, and who is there and open. -/
def show_ (a : List Said) (first : List Who) : List Who × List Who :=
  let ls := lists a first; let all := (ls.flatMap id).eraseDups.mergeSort
  (all.filter fun p => ls.all (·.contains p), all.filter fun p => !ls.all (·.contains p))
/-- An act counts (1), does not (2), or nobody can say yet (0). -/
def stays (a : List Said) (first : List Who) (m : Said) : Nat :=
  let (done, r) := go a a.length [] (start first); let es := ends r (live a done r)
  if es.any (·.kept m) && (es.all (·.kept m) || r.kept m) then 1 else if es.any (·.kept m) then 0 else 2

/-! Histories come in as numbers: `first|by does who heard|...`, where `does` is I, O, L or N, and `who` and `heard` are lists with commas, or `-`. The names are the places in the list. -/
def nums (s : String) : List Nat := if s == "-" then [] else (s.splitOn ",").filterMap String.toNat?
def read (line : String) : List Who × List Said :=
  match line.trimAscii.toString.splitOn "|" with
  | f :: rows => (nums f, rows.zipIdx.map fun (x, i) => match x.splitOn " " with
    | [b, k, w, h] => ⟨i, b.toNat?.getD 0, match k with | "I" => .in_ ((nums w).headD 0) | "O" => .out ((nums w).headD 0) | "L" => .these (nums w) | _ => .nothing, nums h⟩
    | _ => ⟨i, 0, .nothing, []⟩)
  | [] => ([], [])
end Ecrdt.Equal.Runs
open Ecrdt.Equal.Runs in
def main : IO Unit := do
  let i ← IO.getStdin
  repeat
    let l ← i.getLine
    if l.isEmpty then break
    let (f, a) := read l
    let (s, o) := show_ a f
    IO.println s!"{",".intercalate (s.map toString)}|{",".intercalate (o.map toString)}|{"".intercalate (a.map fun m => toString (stays a f m))}"
