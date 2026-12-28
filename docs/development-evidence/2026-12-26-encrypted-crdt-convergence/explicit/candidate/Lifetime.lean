-- Candidate 2. One fixed document, roster, parent and generation.
-- Names are exact request identities after signature and key checks.
namespace Lifetime

structure Seen (N : Type) where
  petitions : N → Bool
  approvals : N → Bool

variable {N : Type}

def join (l r : Seen N) : Seen N where
  petitions := fun x => l.petitions x || r.petitions x
  approvals := fun x => l.approvals x || r.approvals x

def complete (s : Seen N) (x : N) : Prop :=
  s.petitions x = true ∧ s.approvals x = true

-- Authority gate only. The first command can still fail native replay.
def sole (s : Seen N) (x : N) : Prop :=
  complete s x ∧ ∀ y, complete s y → y = x

def grows (l r : Seen N) : Prop :=
  ∀ x, (l.petitions x = true → r.petitions x = true) ∧
       (l.approvals x = true → r.approvals x = true)

theorem leftGrows (l r : Seen N) : grows l (join l r) := by
  intro x
  constructor <;> intro h <;> simp [join, h]

theorem rightGrows (l r : Seen N) : grows r (join l r) := by
  intro x
  constructor <;> intro h <;> simp [join, h]

theorem keepPair {l r : Seen N} {x : N} (g : grows l r)
    (h : complete l x) : complete r x :=
  ⟨(g x).1 h.1, (g x).2 h.2⟩

-- A decision may become unavailable, but it can never silently switch
-- to another start so long as the union preserves both kinds of evidence.
theorem noSwitch {l r : Seen N} {x y : N}
    (g : grows l r) (first : sole l x) (next : sole r y) : x = y :=
  next.2 x (keepPair g first.1)

theorem stopOnMerge {l r u : Seen N} {x y : N}
    (one : sole l x) (two : sole r y) (different : x ≠ y)
    (all : grows (join l r) u) : ¬ ∃ z, sole u z := by
  rintro ⟨z, win⟩
  have xz := win.2 x (keepPair all (keepPair (leftGrows l r) one.1))
  have yz := win.2 y (keepPair all (keepPair (rightGrows l r) two.1))
  exact different (xz.trans yz.symm)

-- The assumption covers the approver's combined history, not each
-- disconnected peer's partial evidence by itself.
theorem staysSole {l r : Seen N} {x : N} (g : grows l r)
    (one : sole l x)
    (unique : ∀ a b, r.approvals a = true → r.approvals b = true → a = b) :
    sole r x := by
  have c := keepPair g one.1
  exact ⟨c, fun y h => unique y x h.2 c.2⟩

-- Two competing proposals. Connect the executable table to the abstract gate.
def table (s : Seen Bool) (x : Bool) :=
  s.petitions x && s.approvals x && !(s.petitions (!x) && s.approvals (!x))

theorem agrees (s : Seen Bool) (x : Bool) : table s x = true ↔ sole s x := by
  cases x <;> simp [sole, complete, table, Bool.forall_bool] <;> grind

-- Merging only completed grants loses a pair neither side could see.
def onlyRequest : Seen Bool := ⟨id, fun _ => false⟩
def onlyApproval : Seen Bool := ⟨fun _ => false, id⟩
example : table onlyRequest true = false ∧ table onlyApproval true = false ∧
    table (join onlyRequest onlyApproval) true = true := by decide

-- If old evidence can be forgotten, the same reserved slot can switch.
def partition (b : Bool) : Seen Bool := ⟨(· == b), (· == b)⟩
example : table (partition true) true = true ∧ table (partition false) false = true := by decide

-- Bit 0 and 1 are the first request and approval, bit 2 and 3 the rival.
def cases16 := (List.range 16).map fun mask =>
  let s : Seen Bool := ⟨fun b => mask.testBit (if b then 2 else 0),
                        fun b => mask.testBit (if b then 3 else 1)⟩
  if table s false then 1 else if table s true then 2 else 0

#eval cases16

end Lifetime