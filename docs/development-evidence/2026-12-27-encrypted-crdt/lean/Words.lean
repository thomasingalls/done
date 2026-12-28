/-! The vocabulary of the specification. It says what a statement is about,
    never how it is stored, sent, ordered or encrypted.

    Two things are assumed of every history and proved nowhere here, because cryptography supplies them.
    **Genuine:** an act, or a record that cannot be read here, is there only if its author made it, and a rule only if the person it names as its issuer did.
    **One name, one thing:** the name of an act or of a rule stands for all of it. This is written as `OneName` and `OneRule` wherever a statement needs it.
    So nobody can mention an act or a rule before it exists. Names are numbers here, and an act that needs, covers or cites a larger one than its own, or says
    that its author had heard of one, is refused. A rule whose maker says so is no rule. That a name is large says nothing else. Rules have no numbers, and
    which of two came later is asked only of what their makers had heard.

    **Everything here has been opened.** A sealed message that says that its sender had heard news which is not here is not evidence yet. It stays shut until
    that news is there (SECRET-40), and only then do its facts turn up in this world. Nothing below waits for that. -/
namespace Ecrdt

abbrev Name := Nat
abbrev Who := Nat
abbrev Part := Nat
abbrev Content := Nat

/-- The document these replicas hold, and whoever began it. -/
def home : Nat := 7
def founder : Who := 0

/-- One act. Its name stands for all of it, so it can only refer to names that already existed. -/
structure Edit where
  name : Name
  author : Who
  doc : Nat := home
  part : Part := 0
  /-- The permissions it was made under, by name: the one to change this part, and if it brings back what somebody else deleted, also the one to read
      what was deleted there. The founder needs none. -/
  permits : List Name := []
  /-- The rules about this part that its author had heard of, by name. Whether the act counts never waits for one of them. A real edit names only the
      last ones, and which of those before them its author lacked, always in its author's own words (RIGHTS-38). -/
  heard : List Name := []
  /-- Whether the act creates an item, which then has the act's own name. -/
  makes : Bool := false
  /-- What stands publicly for the item's sealed content. -/
  lock : Int := 0
  /-- Acts that must count for this one to count, such as the note a word was typed into. -/
  needs : List Name := []
  /-- What it covers: items it hides, hiding acts it reverses, items it erases for good.
      These have to be known. Whether they count makes no difference to this act. -/
  hides : List Name := []
  /-- Each pair is a hiding act, and the one item that this brings back from it. -/
  reverses : List (Name × Name) := []
  erases : List Name := []
  /-- A claim to be undoing one of the author's own items. -/
  undoes : Option Name := none
  /-- One earlier act, by anyone, that its author had written or seen. A courtesy to readers. Nothing waits for it. -/
  after : Option Name := none
  deriving DecidableEq, Repr
/-- The hiding acts it reverses. -/
def Edit.lifts (e : Edit) : List Name := e.reverses.map (·.1)
/-- The items it brings back. -/
def Edit.returns (e : Edit) : List Name := e.reverses.map (·.2)
def Edit.covers (e : Edit) : List Name := e.hides ++ e.lifts ++ e.erases
def Edit.names (e : Edit) : List Name := e.needs ++ e.covers

/-- To read a part, to change it, or to manage it, which is to give and end rights there. -/
inductive Kind where | read | write | manage
  deriving DecidableEq, Repr

/-- A statement about who may do what, with a name of its own. A refusal ends a right, and lists what it still honours: acts, or rules if it ends the right to
    manage. A permission covers what cites it, and may list earlier acts or rules that it openly takes in. -/
structure Rule where
  name : Name
  by_ : Who := founder
  /-- The permissions to manage this part under which it was made, by name, as in an act. The founder needs none. -/
  permits : List Name := []
  /-- How far below the founder its maker stands, going by those permissions. The founder is at 0, and a larger number is lower. It says who is above whom,
      and never what came later. -/
  level : Nat := 0
  doc : Nat := home
  who : Who
  part : Part := 0
  kind : Kind := .write
  allow : Bool
  /-- How far below the founder a permission puts the person it is for. That is always below its maker. -/
  seat : Nat := 1
  /-- A permission to read says whether it includes what was deleted, and one to manage whether they may give that. What was declared about the past of a part
      shows only in what its permissions say (SECRET-34). Letting somebody look because they could read a thing before it was deleted (SECRET-39) is not in
      this world. -/
  past : Bool := false
  known : List Name := []
  /-- The rules about this part that its maker had heard of, by name: all of them in this small world. A real rule names only the last ones, and which of
      those before them its maker lacked, always in its maker's own words (RIGHTS-38). This is all that says which of two rules is later: one that does
      not name the other did not know of it. -/
  heard : List Name := []
  deriving DecidableEq, Repr

/-- Everything a replica can be given. -/
inductive Fact where
  | said (e : Edit)
  | rule (r : Rule)
  /-- The content of an item, with the randomness that seals it. -/
  | content (n : Name) (c : Content) (salt : Int)
  /-- Writing its author has not shared. -/
  | draft (e : Edit) (c : Content)
  /-- Damaged or meaningless input. -/
  | junk (n : Nat)
  /-- Something a newer release wrote. Only its name, its author, the document and the part it is for, and the permissions it cites can be read here. A
      record that can take something back would also say what it concerns, and that would have to wait (EVOLVE-12). There is none in this world. -/
  | newer (e : Edit)
  deriving DecidableEq, Repr

/-- Facts travel in parcels. The sender's label and the key that sealed one are not evidence.
    The label is a lasting number. It is not a `Who`, and nothing connects the two. -/
structure Parcel where
  label : Nat := 0
  key : Nat := 0
  facts : List Fact
  deriving DecidableEq, Repr
def unpack (ps : List Parcel) : List Fact := ps.flatMap (·.facts)

inductive Why where
  | elsewhere | malformed | falseClaim | notAllowed | restsOnRefused
  | noPermissionYet | missing
  deriving DecidableEq, Repr
inductive Verdict where
  | accepted
  | refused (why : Why)
  | waiting (why : Why)
  deriving DecidableEq, Repr
def Verdict.isRefused : Verdict → Bool | .refused _ => true | _ => false
def Verdict.isWaiting : Verdict → Bool | .waiting _ => true | _ => false

/-- What a replica can truthfully say about one item. -/
inductive Cell where
  | unknown | waiting | excluded | erased | hidden | present
  deriving DecidableEq, Repr

/-- Everything a relay may learn from a parcel: how much is in it, in steps of eight facts, the label, and which key. -/
structure Listed where
  size : Nat
  label : Nat
  key : Nat
  deriving DecidableEq, Repr
def listed (p : Parcel) : Listed := ⟨(p.facts.length + 7) / 8, p.label, p.key⟩

/-- Any library at all, seen from outside. -/
structure Library where
  State : Type
  start : State
  take : State → Parcel → State
  verdict : State → Edit → Verdict
  cell : State → Name → Cell
  /-- The item shows this content on a device entitled to all of it. -/
  shows : State → Name → Content → Bool
  /-- The items on view in a part, in order. -/
  page : State → Part → List Name
  /-- Who an item is shown to come from. -/
  credits : State → Name → Who → Bool
  /-- No later evidence can change the verdict. -/
  final : State → Edit → Bool
  /-- Something here mentions an act, or a rule, of this name, and it has not arrived. -/
  gap : State → Name → Bool
  /-- Two rules by this participant contradict each other. A device that was put back to an older state does that in good faith. -/
  clashes : State → Who → Bool
  /-- Something in this part was written by a release this one does not understand. -/
  puzzled : State → Part → Bool
  /-- Tidying up, on the device of the person named. -/
  forget : Who → State → State
  /-- A copy for the same person alone, on another device or in storage. Drafts are in it. -/
  pack : State → Parcel
  /-- What is released to another person who asks. -/
  give : State → Who → List Fact
  /-- Who new content for a part is sealed to. -/
  sealedTo : State → Part → Who → Bool
  /-- What somebody who takes the device could find on it. -/
  holds : State → Fact → Bool
  /-- What the device's owner lets one other person compare, to see whether they have the same evidence. Treated here as perfect. -/
  digest : Who → State → Who → Fact → Bool
  /-- What it writes for its owner, who comes first. Each time the name is one that nobody has used. First the refusal when they end somebody's right to
      read a part, to change it or to manage it. It ends nothing else. -/
  dismiss : Who → State → Who → Part → Kind → (new : Name) → Rule
  /-- The refusal instead, when they choose that what the person did under that right goes too, except what is on a list. -/
  discard : Who → State → Who → Part → Kind → (new : Name) → (keep : List Name) → Rule
  /-- The permission when they let somebody in, or back in. They choose how far below the founder it puts them, whether it includes what was deleted, and
      what it openly takes in. -/
  letIn : Who → State → Who → Part → Kind → (seat : Nat) → (past : Bool) → (new : Name) → (take : List Name) → Rule
  /-- The act when its owner types into an item that is on view, deletes an item, brings one back, or erases one for good. -/
  write : Who → State → (item new : Name) → Edit
  remove : Who → State → (item new : Name) → Edit
  bringBack : Who → State → (item new : Name) → Edit
  erase : Who → State → (item new : Name) → Edit
  /-- What a relay can observe of a parcel. -/
  wire : Parcel → Listed
  /-- The device's owner can list this act of theirs and read its content. -/
  mine : Who → State → Edit → Content → Bool

/-- Any mixture of arrivals and tidying up. -/
inductive Step where | take (p : Parcel) | forget
def taken : List Step → List Fact
  | [] => []
  | .take p :: rest => p.facts ++ taken rest
  | .forget :: rest => taken rest

namespace Library
variable (L : Library)
def goOn (s : L.State) (ps : List Parcel) : L.State := ps.foldl L.take s
def after (ps : List Parcel) : L.State := L.goOn L.start ps
def on (h : List Fact) : L.State := L.after [{ facts := h }]
def live (me : Who) (s : L.State) : List Step → L.State
  | [] => s
  | .take p :: rest => live me (L.take s p) rest
  | .forget :: rest => live me (L.forget me s) rest
end Library

/-- The same evidence, whatever its order or repetition. -/
def Same (a b : List Fact) : Prop := ∀ f, f ∈ a ↔ f ∈ b
end Ecrdt
