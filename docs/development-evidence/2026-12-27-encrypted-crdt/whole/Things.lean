import Counts
/-! What the records that count add up to: where each thing is, whether it is on view, in which order things stand, which value a field has, and which letters a mark covers.

    **A `Scene` is all that is seen from here**: the records of one part, which of them count, which effects are shut off, and who may look at what was deleted. So this is written
    without knowing about rights, and `Counts` without knowing about things. Two devices whose scenes are the same show the same, whatever else they hold.

    **A thing lies somewhere, and it may be covered.** That is all that kinds of data have in common. A letter lies beside a letter, a value in a field, an amount in a total, a mark
    on letters. A move puts a thing somewhere else. A value covers those that its author saw in that field. Taking three dollars back hides that amount.

    **Bringing something back is a way of reading it.** Taking back a deletion does that, but so does typing in a deleted note, moving something out of a deleted folder, taking back
    somebody else's move, or deleting the value that had replaced another. No record shows it, and no verdict can go by it. So what is on view is asked twice: of all that counts, and,
    for each deletion, of what is left if only those are heard who could have read what it took away (`Scene.readers`). -/
namespace Ecrdt.One

/-- One part of a document, as far as it matters for what is shown. -/
structure Scene where
  there : Record → Prop
  /-- Which acts count. -/
  ok : Record → Prop
  /-- Whose maker could once do that, whatever became of them since. -/
  once : Record → Prop
  /-- This effect comes to nothing, because that is closed. -/
  shut : Record → Effect → Prop
  /-- Somebody went on past this deletion of this thing when it was refused (RIGHTS-11). -/
  past : Id → Id → Prop
  /-- Who may read there what was deleted. And of whom the maker of that record knew that they could read there (SECRET-39). -/
  recalls : Who → Prop
  knew : Who → Name → Prop
  /-- Whose maker may do that to what others made. -/
  may : Record → Right → Prop

section
variable (K : Nat → Kind) (o : Placing) (c : Scene)

/-- The last step of the way to a putting. -/
def stepOf (r : Record) (s : Spot) (below : Bool) (i : Id) : Step := match s.slot with | .dated _ => .timed (r.day.getD 0) i | _ => .hung below i
/-- The place of the putting `m`. It goes by the records that are here, whether or not they count. So nothing moves when something beside it is refused. -/
inductive PlaceOf : Id → o.Place → Prop where
  | first (r n e s) (below : Bool) (is : c.there r) (does : r.effects[n]? = some e) (at_ : e.does.spot = some s) (slot : s.slot.hangs = some (none, below)) :
      PlaceOf ⟨r.name, n⟩ (o.go o.root (stepOf r s below ⟨r.name, n⟩))
  | next (r n e s) (below : Bool) (m : Id) (q : o.Place) (is : c.there r) (does : r.effects[n]? = some e) (at_ : e.does.spot = some s) (slot : s.slot.hangs = some (some m, below))
      (one : PlaceOf m q) : PlaceOf ⟨r.name, n⟩ (o.go q (stepOf r s below ⟨r.name, n⟩))
/-- Whoever put `a` there named `u` as the last thing that they had seen there, or what they put it beside. Or that was so of something that they named, and so on. -/
inductive Followed : Id → Id → Prop where
  | one (r n e s) (below : Bool) (u : Id) (is : c.there r) (does : r.effects[n]? = some e) (at_ : e.does.spot = some s) (slot : s.slot.hangs = some (some u, below)) : Followed ⟨r.name, n⟩ u
  | more (r n e s) (below : Bool) (m u : Id) (is : c.there r) (does : r.effects[n]? = some e) (at_ : e.does.spot = some s) (slot : s.slot.hangs = some (some m, below)) (rest : Followed m u) :
      Followed ⟨r.name, n⟩ u
/-- This goes by time, and states that one. -/
def States (a : Id) (t : Day) : Prop := ∃ r e s z, c.there r ∧ r.name = a.act ∧ r.effects[a.nth]? = some e ∧ e.does.spot = some s ∧ s.slot = .dated z ∧ t = r.day.getD 0

/-- Effect number `n` of an act that counts, unless that is shut off. -/
def Did (r : Record) (n : Nat) (e : Effect) : Prop := c.there r ∧ c.ok r ∧ r.effects[n]? = some e ∧ ¬ c.shut r e

/-! ## Where things are -/

/-- The one order in which things that compete are taken. Whatever its author saw comes before it (`Untrue` sees to that), and the rest goes by the name. -/
def Earlier (a b : Nat × Id) : Prop := a.1 < b.1 ∨ a.1 = b.1 ∧ (a.2.act < b.2.act ∨ a.2.act = b.2.act ∧ a.2.nth < b.2.nth)
/-- Thing `item` was put into this spot. The first putting of a thing is its making, or the bringing of it into this part. `at_` names the putting. -/
structure Putting where
  at_ : Id
  item : Id
  spot : Spot
  line : Nat
  saw : List Id
  first : Bool
  deriving DecidableEq, Repr
/-- Something that counts lies in this box, or in a box in it that stays for the sake of that. -/
inductive Used : Id → Prop where
  | here (r n e s b) (did : Did c r n e) (at_ : e.does.spot = some s) (box : s.box = some b) : Used b
  | up (r n e k s l b) (is : c.there r) (does : r.effects[n]? = some e) (made : e.does = .make k s l) (box : s.box = some b) (once : c.once r) (keep : (K k).keep = true)
      (more : Used ⟨r.name, n⟩) : Used b
/-- The making of a thing, or the bringing of it, that counts. The making of a box counts also when its maker is out with all they did, if its kind says that it stays for the
    sake of what others put into it (TYPE-12). -/
def Made (m : Putting) : Prop := ∃ r n e, m.at_ = ⟨r.name, n⟩ ∧ m.line = r.line ∧ m.saw = e.saw ∧ m.first = true ∧
  ((∃ k l, e.does = .make k m.spot l ∧ m.item = ⟨r.name, n⟩ ∧
      (Did c r n e ∨ c.there r ∧ r.effects[n]? = some e ∧ c.once r ∧ (K k).keep = true ∧ Used K c ⟨r.name, n⟩)) ∨
    ∃ b, e.does = .bring b m.spot ∧ m.item = b.id ∧ b.fits = true ∧ Did c r n e)
/-- **Of several, one puts it somewhere**: its own making if that counts, and otherwise the first bringing in the one order. So nobody moves something, or brings it out of a deleted
    box, by saying that they bring it. That would take no more than the right to add something. Every later move goes before a bringing. -/
def Makes (m : Putting) : Prop := Made K c m ∧ ∀ n, Made K c n → n.item = m.item →
  n = m ∨ m.at_ = m.item ∧ n.at_ ≠ n.item ∨ (m.at_ = m.item ↔ n.at_ = n.item) ∧ Earlier (m.line, m.at_) (n.line, n.at_)
/-- Every putting that counts. Moving something whose making does not count puts nothing anywhere. -/
def Puts (m : Putting) : Prop := Makes K c m ∨ (∃ r n e, m.at_ = ⟨r.name, n⟩ ∧ m.line = r.line ∧ m.saw = e.saw ∧ m.first = false ∧ e.does = .put m.item m.spot ∧ Did c r n e) ∧
  ∃ m0, Makes K c m0 ∧ m0.item = m.item
/-- Somebody took this one thing back from this deletion, or went on past it when it was refused. -/
def Lifted (d i : Id) : Prop := (∃ r n e, Did c r n e ∧ e.does = .lift d i) ∨ c.past d i
/-- This move was itself taken back. Then the thing is where it was before (UNDO-2). -/
def Undone (m : Putting) : Prop := m.first = false ∧ ∃ r n e s, Did c r n e ∧ e.does = .hide s ∧ m.at_ ∈ s.these ∧ ¬ Lifted c ⟨r.name, n⟩ m.at_

/-- These are the puttings, each once, in that order. -/
def InTurn (l : List Putting) : Prop := l.Pairwise (fun a b => Earlier (a.line, a.at_) (b.line, b.at_)) ∧ ∀ m, m ∈ l ↔ Puts K c m
abbrev Tree := Id → Option Putting
/-- The box that something is in. -/
def boxOf (t : Tree) (i : Id) : Option Id := (t i).bind (·.spot.box)
/-- Going up `k` boxes. -/
def up (f : Id → Option Id) : Nat → Id → Option Id
  | 0, x => some x
  | k + 1, x => (f x).bind (up f k)
open Classical in
/-- A putting that would put something inside itself is passed over (TREE-1). If the thing is nowhere yet, or where it is does not count any more (`sunk`), it goes to the top, so that nothing
    is ever lost by that (TREE-2). -/
noncomputable def putIn (sunk : Tree → Putting → Prop) (t : Tree) (m : Putting) : Tree :=
  if ∃ b k, m.spot.box = some b ∧ up (boxOf t) k b = some m.item then
    if t m.item = none ∨ sunk t m then fun i => if i = m.item then some { m with spot := {} } else t i else t
  else fun i => if i = m.item then some m else t i
noncomputable def treeOf (sunk : Tree → Putting → Prop) (l : List Putting) : Tree := l.foldl (putIn sunk) fun _ => none
/-- By the last of the puttings that `l` allows, and that could be carried out, `i` is here. -/
def LiesIn (sunk : Tree → Putting → Prop) (allowed : Putting → Prop) (i : Id) (m : Putting) : Prop := ∃ l l' : List Putting, InTurn K c l ∧
  l'.Sublist l ∧ (∀ m, m ∈ l' ↔ m ∈ l ∧ allowed m) ∧ treeOf sunk l' i = some m
abbrev never : Tree → Putting → Prop := fun _ _ => False
/-- `i` is somewhere inside `b`, if things lie as `lies` says. -/
inductive Within (lies : Id → Putting → Prop) : Id → Id → Prop where
  | here (i m b) (at_ : lies i m) (box : m.spot.box = some b) : Within lies i b
  | up (i m x b) (at_ : lies i m) (box : m.spot.box = some x) (more : Within lies x b) : Within lies i b
/-- Where things would be if nothing had been deleted. What saves a deleted box, and what a deletion covers, goes by this. -/
abbrev Lies1 : Id → Putting → Prop := LiesIn K c never fun m => ¬ Undone c m
abbrev In1 : Id → Id → Prop := Within (Lies1 K c)

/-! ## What is on view -/

/-- Whoever made or changed something by the record `n` had seen something of the act `d`, or of something whose maker had seen that. So whoever names the last clearing of a list knows of all before it, and a list that is cleared
    every evening does not make every later letter longer. -/
inductive KnewOf : Name → Name → Prop where
  | saw (r d) (is : c.there r) (m : d ∈ r.saw.map (·.act)) : KnewOf r.name d
  | through (r e d) (is : c.there r) (m : e ∈ r.saw.map (·.act)) (more : KnewOf e d) : KnewOf r.name d
/-- `i` lies in the box `b`, or in a box in it, and nobody who put it there, or put what it lies in there, had seen anything of `d`. **What counts is who put it there, and not who made it.** Otherwise a list that was once cleared
    would swallow every old card that is moved into it, for ever. -/
inductive Unaware (d : Name) : Id → Id → Prop where
  | here (i m b) (at_ : Lies1 K c i m) (box : m.spot.box = some b) (no : ¬ KnewOf c m.at_.act d) : Unaware d i b
  | up (i m x b) (at_ : Lies1 K c i m) (box : m.spot.box = some x) (no : ¬ KnewOf c m.at_.act d) (more : Unaware d x b) : Unaware d i b
/-- Into this box something was put by the putting `p`. -/
def IntoBox (p : Id) (b : Option Id) : Prop := ∃ r e s, c.there r ∧ r.name = p.act ∧ r.effects[p.nth]? = some e ∧ e.does.spot = some s ∧ s.box = b
/-- `i` stands between these two now, in the same text, and whoever put it there had not seen anything of `d`. -/
def Amid (d : Name) (x : Id × Id) (i : Id) : Prop := ∃ m, Lies1 K c i m ∧ ¬ KnewOf c m.at_.act d ∧ IntoBox c x.1 m.spot.box ∧
  ∃ q q1 q2, PlaceOf o c m.at_ q ∧ PlaceOf o c x.1 q1 ∧ PlaceOf o c x.2 q2 ∧ o.before q1 q ∧ o.before q q2
/-- The two were made in one box, with one label (SET-2, TYPE-11). -/
def SameLabel (i j : Id) : Prop := ∃ r n e s r' n' e' s' l, i = ⟨r.name, n⟩ ∧ j = ⟨r'.name, n'⟩ ∧ c.there r ∧ c.there r' ∧ r.effects[n]? = some e ∧ r'.effects[n']? = some e' ∧
  e.does.spot = some s ∧ e'.does.spot = some s' ∧ s.box = s'.box ∧ e.label = some l ∧ e'.label = some l
/-- Effect `d` of an act that counts covers `i`: it names it, or openly covers what others put into a box or a stretch or under a label, and whoever put this there had not seen
    the deletion. `how` picks deletions or erasures. -/
def Covers (how : Scope → Does) (d i : Id) : Prop := ∃ r n e s, d = ⟨r.name, n⟩ ∧ Did c r n e ∧ e.does = how s ∧
  (i ∈ s.these ∨ (∃ b ∈ s.within, Unaware K c r.name i b) ∨ (¬ KnewOf c i.act r.name ∧ ∃ b ∈ s.alike, SameLabel c b i) ∨ ∃ x ∈ s.between, Amid K o c r.name x i)
/-- Whoever did `d` may do that to what others made, or nothing that others made lies in `i`. **Somebody who may only add things does not take away what others put into their box.**
    What they wrote themselves goes all the same (`Veiled`, `Blanked`), and the box stays for the sake of what lies in it. -/
def Whole (x : Right) (d i : Id) : Prop := ∀ r, c.there r → r.name = d.act → c.may r x ∨ ∀ y w k, In1 K c y i → MadeBy c.there y w k → w = r.who
/-- A deletion that hides it, by itself. -/
def Cuts (d i : Id) : Prop := Covers K o c .hide d i ∧ ¬ Lifted c d i ∧ Whole K c .change d i
/-- An erasure that takes it away, and whatever lies in it. -/
def Wipes (d i : Id) : Prop := Covers K o c .erase d i ∧ Whole K c .erase d i
/-- Its own words are deleted, and it stays for the sake of what others put into it. -/
def Veiled (i : Id) : Prop := ∃ d, Covers K o c .hide d i ∧ ¬ Lifted c d i ∧ ¬ Whole K c .change d i
/-- Whoever made this deletion had seen `n` in what they deleted. -/
def SeenBy (d n : Id) : Prop := ∃ r e, d.act = r.name ∧ c.there r ∧ r.effects[d.nth]? = some e ∧ (n ∈ e.saw ∨ ∃ s, (e.does = .hide s ∨ e.does = .erase s) ∧ n ∈ s.these)
def KindOf (i : Id) (k : Nat) : Prop := ∃ w, MadeBy c.there i w k
/-- Somebody moved the box, nobody who deleted it had seen that, and its kind says that this saves it. -/
def MovedOn (b : Id) : Prop := ∃ k m, KindOf c b k ∧ (K k).moved = true ∧ Puts K c m ∧ m.item = b ∧ m.first = false ∧ ∀ d, Cuts K o c d b → ¬ SeenBy c d m.at_
/-- `w` could read what `d` took away: they may read what was deleted there, or whoever deleted or replaced it knew that they were a reader, or did it themselves. That is all it takes
    to say who could read it then, and it stands in the deletion itself (SECRET-39). -/
def CouldRead (w : Who) (d : Id) : Prop := c.recalls w ∨ c.knew w d.act ∨ ∃ r, c.there r ∧ r.name = d.act ∧ r.who = w
/-- What is left if only these people are heard. Or if that one thing that somebody did comes to nothing. -/
def Scene.world (c : Scene) (who : Who → Prop) : Scene := { c with ok := fun r => c.ok r ∧ who r.who }
def Scene.without (c : Scene) (d : Id) : Scene := { c with shut := fun r e => c.shut r e ∨ ∃ n, d = ⟨r.name, n⟩ ∧ r.effects[n]? = some e }
/-- What is left if only those are heard who could have read what `d` took away. -/
def Scene.readers (c : Scene) (d : Id) : Scene := c.world fun w => CouldRead c w d
/-- Everybody who did something there could have. In most documents that is so. -/
def Scene.Open (c : Scene) : Prop := ∀ r d, c.ok r → CouldRead c r.who d
/-- What becomes of `x`, when it lies in a box `z` that something new in it, `y`, saves: everything in it is saved, or only `y` and what `y` stands in. The kind of the box says
    which. -/
def Reaches (in_ : Id → Id → Prop) (z y x : Id) : Prop := ∃ k, KindOf c z k ∧ ((K k).put = .everything ∨ (K k).put ≠ .nothing ∧ (y = x ∨ in_ y x))
mutual
/-- `y` was made inside the box `b`, at any depth, and is still in it. Nobody who deleted `b` had seen it, nobody deleted `y` itself, and every box between the two lets it
    through. A thing that was only moved in saves nothing (TYPE-13). -/
inductive Saves : Id → Id → Prop where
  | new (b y) (made : ∃ m b1, Puts K c m ∧ m.item = y ∧ m.first = true ∧ m.spot.box = some b1 ∧ (b1 = b ∨ In1 K c b1 b)) (in_ : In1 K c y b)
      (unseen : ∀ d, Cuts K o c d b → ¬ SeenBy c d y) (whole : ∀ d, ¬ Cuts K o c d y) (between : ∀ z, In1 K c y z → In1 K c z b → Passes z y) : Saves b y
inductive Passes : Id → Id → Prop where
  | free (z x) (none_ : ∀ d, ¬ Cuts K o c d z) : Passes z x
  | moved (z x) (is : MovedOn K o c z) : Passes z x
  | saved (z x y) (by_ : Saves z y) (reach : Reaches K c (In1 K c) z y x) : Passes z x
end
/-- Somebody deleted it, and nothing saves it. -/
def Gone (z : Id) : Prop := (∃ d, Cuts K o c d z) ∧ ¬ MovedOn K o c z ∧ ∀ y, Saves K o c z y → ∀ k, KindOf c z k → (K k).put = .nothing
/-- It was made here by somebody who could, or it is a box that stays. -/
def There (i : Id) : Prop := ∃ m, Makes K c m ∧ m.item = i
/-- Something was only moved into a box that is gone, and whoever deleted that had not seen it there. Or the box was erased, or its maker is out, or it never was one. `in_` says what lies in
    what. -/
def LostIn (in_ : Id → Id → Prop) (m : Putting) : Prop := m.first = false ∧ ∃ b z, m.spot.box = some b ∧ (z = b ∨ in_ b z) ∧
  (¬ There K c z ∨ (∃ d, Wipes K o c d z) ∧ (∀ d, Wipes K o c d z → ¬ SeenBy c d m.at_) ∨ Gone K o c z ∧ ∀ d, Cuts K o c d z → ¬ SeenBy c d m.at_)
/-- The same, asked again with what was found before. Carol moves a box into a folder that is being deleted, and it goes back. So what somebody else moves into that box is not in the folder
    either, and stays. That is only seen in the second round. -/
def LostAt : Nat → Putting → Prop
  | 0 => LostIn K o c fun _ _ => False
  | k + 1 => LostIn K o c (Within (LiesIn K c never fun m => ¬ Undone c m ∧ ¬ LostAt k m))
/-- Such a putting is passed over, and the thing is back where it was before (TYPE-12, TREE-2). It is one if that is so in every round from some round on. -/
def Lost_ (m : Putting) : Prop := ∃ k, ∀ j, k ≤ j → LostAt K o c j m
/-- Where it is, as the tree `t` has it, is gone, and whoever deleted that had not seen this move of it. So if the move cannot be carried out, the thing does not go down with the folder that
    somebody had taken it out of. -/
def Sunk (t : Tree) (m : Putting) : Prop := ∃ z k, up (boxOf t) (k + 1) m.item = some z ∧ Gone K o c z ∧ ∀ d, Cuts K o c d z → ¬ SeenBy c d m.at_
/-- **Where a thing is.** There is one such place, for everybody (MOVE-1). -/
def Lies : Id → Putting → Prop := LiesIn K c (Sunk K o c) fun m => ¬ Undone c m ∧ ¬ Lost_ K o c m
abbrev In : Id → Id → Prop := Within (Lies K o c)
/-- `y` came into the box `b`, or was made there, and nobody who deleted `b` had seen it there. -/
def CameIn (b y : Id) : Prop := In K o c y b ∧ ∃ m, Lies K o c y m ∧ ∀ d, Cuts K o c d b → ¬ SeenBy c d m.at_
/-- The box `b` lets `x`, which is `b` or lies in it, be seen. Nobody deleted it, or somebody moved it and that saves it. Or something new was made in it, and that saves it: with everything
    in it, or with what has come in since, as its kind says. What is only moved in saves no box. But once the box is there, it shows. -/
def LetsSee (b x : Id) : Prop := (∀ d, ¬ Cuts K o c d b) ∨ MovedOn K o c b ∨ (∃ y, Saves K o c b y) ∧ ∃ k, KindOf c b k ∧
  ((K k).put = .everything ∨ (K k).put ≠ .nothing ∧ (x = b ∨ ∃ y, (y = x ∨ In K o c y x) ∧ CameIn K o c b y))
/-- Going by all that counts, it is on view. It is somewhere, nobody erased it or anything around it, and it and every box around it lets it be seen. So what somebody who had not heard
    wrote inside something erased is out of sight at once (SECRET-38). -/
def Stays (i : Id) : Prop := (∃ m, Lies K o c i m) ∧
  ∀ b, b = i ∨ In K o c i b → (∃ m, Lies K o c b m) ∧ (∀ d, ¬ Wipes K o c d b) ∧ LetsSee K o c b i
/-- The deletion `d` keeps `b` from being seen, or a box that `b` lies in. -/
def Hides (d b : Id) : Prop := ∃ z, (z = b ∨ In K o c b z) ∧ Cuts K o c d z ∧ ¬ LetsSee K o c z b
end
section
variable (K : Nat → Kind) (o : Placing) (c : Scene)
/-- `w` could have read `b` before the deletion `d` of it. Or before some other deletion `d'` without which `b` would still be there for all that `d` did. Alice deleted a note years ago, and a
    word of Bob's saved it. Dana came later, read it, and wrote on in it. Now Bob deletes his word. That leaves the note to Dana's words, and she had read it by then. -/
def HadRead (b d : Id) (w : Who) : Prop := CouldRead c w d ∨ ∃ d', CouldRead c w d' ∧ ¬ Hides K o ((c.readers d).without d') d b
/-- **`d` hides `b` for good**, whatever those sign who could not have read it. -/
def Buries (d b : Id) : Prop := Hides K o (c.readers d) d b ∧ Hides K o (c.world (HadRead K o c b d)) d b
/-- Nothing that was deleted keeps it from being seen: **no deletion hides it, or anything around it, once only those are heard who could have read what that took away.** So nobody
    brings anything into view that they could not have read, whatever they sign (UNDO-7, SECRET-12, SECRET-39). An honest newcomer who typed in a note while it was being deleted, by
    somebody who had not heard of them, is told that the note is gone. -/
def Free (i : Id) : Prop := Stays K o c i ∧ ∀ b, b = i ∨ In K o c i b → ∀ d, ¬ Buries K o c d b
/-- `u` stands where `v` stands, in one field, and its maker had seen `v` there. `seen` are the things that show. -/
def Replaces (seen : Id → Prop) (u v : Id) : Prop := seen u ∧ ∃ m n k, Lies K o c u m ∧ Lies K o c v n ∧ m.spot = n.spot ∧ m.spot.slot = .under k ∧ v ∈ m.saw
/-- `u` took its place. Somebody who could not have read the old value does not get it by deleting the new one, or by moving it away. -/
def Passed (u v : Id) : Prop := Replaces K o c (Free K o c) u v ∨ Replaces K o (c.readers u) (Stays K o (c.readers u)) u v
/-- **What is on view.** Nothing deleted it, or a box around it, and no newer value took the place of either. -/
def OnView (i : Id) : Prop := Free K o c i ∧ ∀ b, b = i ∨ In K o c i b → ∀ u, ¬ Passed K o c u b

/-- It, or something that it lies in, was erased. -/
def Erased (i : Id) : Prop := ∃ b d, (b = i ∨ In K o c i b) ∧ Wipes K o c d b
/-- This keeps it, or its words, from being seen. -/
def Keeps (d i : Id) : Prop := ∃ b, (b = i ∨ In K o c i b) ∧ (Covers K o c .hide d b ∧ ¬ Lifted c d b ∨ Buries K o c d b ∨ Passed K o c d b)
/-- `w` may look at it although it was deleted or replaced: they may read what was deleted there, or its kind says that those may who could read it then, or everybody (SECRET-39, row 7). -/
def MayLook (w : Who) (i : Id) : Prop := There K c i ∧ ¬ Erased K o c i ∧
  (c.recalls w ∨ ∀ d, Keeps K o c d i → ∃ k, KindOf c i k ∧ ((K k).looks = .everybody ∨ (K k).looks = .readersThen ∧ CouldRead c w d))
/-- **Whose words show to everybody who may read there.** Not those of a box that is only there still for what others put into it. -/
def Speaks (i : Id) : Prop := OnView K o c i ∧ ¬ Veiled K o c i
/-- One of its contents was erased by itself, and the thing stays (TYPE-26). Or the whole thing was, and it stays only for what others put into it. -/
def Blanked (i : Id) (n : Nat) : Prop := (∃ r m e, Did c r m e ∧ e.does = .blank i n) ∨ ∃ d, Covers K o c .erase d i
/-- What stands publicly for content number `n` of what that putting made or brought. -/
def LockAt (at_ : Id) (n : Nat) (lk : Lock) : Prop := ∃ r e, c.there r ∧ r.name = at_.act ∧ r.effects[at_.nth]? = some e ∧
  ((∃ k s ls, e.does = .make k s ls ∧ ls[n]? = some lk) ∨ ∃ b s, e.does = .bring b s ∧ b.locks[n]? = some lk)

/-- In which order two things of one box stand. The one whose place comes first is first. What has no place comes after, in the one order of all. -/
def First (x y : Id) : Prop := ∃ m n, Lies K o c x m ∧ Lies K o c y n ∧
  ((∃ q r, PlaceOf o c m.at_ q ∧ PlaceOf o c n.at_ r ∧ o.before q r) ∨ (∃ q, PlaceOf o c m.at_ q) ∧ (∀ r, ¬ PlaceOf o c n.at_ r) ∨
    (∀ q, ¬ PlaceOf o c m.at_ q) ∧ (∀ r, ¬ PlaceOf o c n.at_ r) ∧ Earlier (m.line, m.at_) (n.line, n.at_))
/-- The things on view in a box, each once, from the first to the last. -/
def Page (b : Option Id) (l : List Id) : Prop := l.Nodup ∧ l.Pairwise (First K o c) ∧
  ∀ i, i ∈ l ↔ OnView K o c i ∧ ∃ m, Lies K o c i m ∧ m.spot.box = b

/-! ## Fields -/

/-- `v` lies in the box `b` under this key and is on view. So no value there that is on view says that its author had seen `v` (REG-1, REG-2). If that one is taken back, `v` is there again
    (REG-3, UNDO-2), as long as whoever took it back could have read `v`. Otherwise the field is empty. -/
def Stands (b : Id) (key : Lock) (v : Id) : Prop := OnView K o c v ∧ ∃ m, Lies K o c v m ∧ m.spot = ⟨some b, .under key⟩
/-- The values of a field, each once. The one that comes last in the one order shows, and so whoever changes a field sees their own value. -/
def Field (b : Id) (key : Lock) (l : List Id) : Prop := (∀ v, v ∈ l ↔ Stands K o c b key v) ∧
  l.Pairwise fun u v => ∃ m n, Lies K o c u m ∧ Lies K o c v n ∧ Earlier (n.line, n.at_) (m.line, m.at_)

/-! ## Marks -/

/-- `x` was first put beside these two: what is above it, and what is below. -/
def Beside (x : Id) (above below : Option Id) : Prop := ∃ m to next b, Makes K c m ∧ m.item = x ∧ (∀ n, Makes K c n → n.item = x → n = m ∨ Earlier (m.line, m.at_) (n.line, n.at_)) ∧
  m.spot.slot = .beside to next b ∧
  above = (if b then to else next) ∧ below = if b then next else to
/-- What a mark has at one end: which thing that putting had put there. -/
def PutBy (p : Id) (y : Id) : Prop := ∃ r e, c.there r ∧ r.name = p.act ∧ r.effects[p.nth]? = some e ∧
  ((∃ k s l, e.does = .make k s l ∧ y = p) ∨ (∃ b s, e.does = .bring b s ∧ y = b.id) ∨ ∃ s, e.does = .put y s)
/-- `t` are the letters that a mark was put on, `saw` those that its author had seen, and `k` its kind. **Whether it covers `x` goes by what `x` was typed between, and not by where
    anything stands now.** So a mark moves along with its letters, what is typed in a passage that was moved is marked as the passage is, and what lies between the old place and
    the new one is not (MARK-2, MARK-3, MOVE-1). `Covered x yes` and `Covered x no` exclude each other. -/
inductive Covered (k : Kind) (t saw : List Id) : Id → Bool → Prop where
  | on (x) (is : x ∈ t) : Covered k t saw x true
  /-- Its author saw it and left it out. -/
  | left (x) (no : x ∉ t) (seen : x ∈ saw) : Covered k t saw x false
  | loose (x) (no : x ∉ t) (new : x ∉ saw) (free : ∀ a b, ¬ Beside K c x a b) : Covered k t saw x false
  | alone (x) (no : x ∉ t) (new : x ∉ saw) (at_ : Beside K c x none none) : Covered k t saw x false
  | upper (x p y u) (no : x ∉ t) (new : x ∉ saw) (at_ : Beside K c x (some p) none) (by_ : PutBy c p y) (more : Covered k t saw y u) : Covered k t saw x (u && k.after)
  | lower (x p y u) (no : x ∉ t) (new : x ∉ saw) (at_ : Beside K c x none (some p)) (by_ : PutBy c p y) (more : Covered k t saw y u) : Covered k t saw x (u && k.before)
  | between (x p q y z u v) (no : x ∉ t) (new : x ∉ saw) (at_ : Beside K c x (some p) (some q)) (by_ : PutBy c p y) (by' : PutBy c q z)
      (more : Covered k t saw y u) (more' : Covered k t saw z v) : Covered k t saw x (if u && v then k.inside else if u then k.after else v && k.before)
/-- Mark `m` covers letter `x`. -/
def Marks (m x : Id) : Prop := ∃ k t l r mp, KindOf c m k ∧ Lies K o c m mp ∧ mp.spot.slot = .over t l r ∧ Covered K c (K k) t mp.saw x true
/-- Where marks of one kind cannot share a letter, the last one in the one order has it (MARK-4, MARK-5). -/
def MarkedBy (m x : Id) : Prop := OnView K o c m ∧ Marks K o c m x ∧
  ∀ k n mp np, KindOf c m k → KindOf c n k → (K k).both = false → OnView K o c n → Marks K o c n x →
    Lies K o c m mp → Lies K o c n np → m ≠ n → Earlier (np.line, np.at_) (mp.line, mp.at_)
end
end Ecrdt.One
