/-! The vocabulary of the specification. It says what a statement is about,
    never how it is stored, sent, ordered or encrypted.

    Two things are assumed of every history and proved nowhere here, because cryptography supplies them.
    **Genuine:** an act is there only if its author made it, and a rule only if the person it names as its issuer made it.
    **One name, one act:** written as `OneName` wherever a statement needs it. -/
namespace Ecrdt

abbrev Name := Nat
abbrev Who := Nat
abbrev Part := Nat
abbrev Content := Nat

/-- The document these replicas hold, and whoever began it. -/
def home : Nat := 7
def founder : Who := 0
/-- The application has declared of each part whether its past is shared, so that newcomers may read what was deleted there. Here it is for part 9 only. -/
def sharesPast (p : Nat) : Bool := p == 9

/-- One act. Its name stands for all of it, so it can only refer to names that already existed. -/
structure Edit where
  name : Name
  author : Who
  doc : Nat := home
  part : Part := 0
  /-- The number of the permission it was made under. -/
  under : Nat := 1
  /-- Whether the act creates an item, which then has the act's own name. -/
  makes : Bool := false
  /-- What stands publicly for the item's sealed content. -/
  lock : Int := 0
  /-- Acts that must count for this one to count, such as the note a word was typed into. -/
  needs : List Name := []
  /-- What it covers: items it hides, hiding acts it reverses, items it erases for good.
      These have to be known. Whether they count makes no difference to this act. -/
  hides : List Name := []
  reverses : List Name := []
  erases : List Name := []
  /-- A claim to be undoing one of the author's own items. -/
  undoes : Option Name := none
  /-- One earlier act, by anyone, that its author had written or seen. A courtesy to readers. Nothing waits for it. -/
  after : Option Name := none
  deriving DecidableEq, Repr
def Edit.covers (e : Edit) : List Name := e.hides ++ e.reverses ++ e.erases
def Edit.names (e : Edit) : List Name := e.needs ++ e.covers

inductive Kind where | read | write
  deriving DecidableEq, Repr

/-- A statement about who may do what, numbered by its issuer. A refusal lists the acts it still honours. A permission covers what is made
    under it, and may list earlier acts that it openly takes in.
    Assumed: nobody honest gives two statements in one document the same number, not even from two devices or a restored one. -/
structure Rule where
  by_ : Who := founder
  turn : Nat
  doc : Nat := home
  who : Who
  part : Part := 0
  kind : Kind := .write
  allow : Bool
  known : List Name := []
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
  /-- Something a newer release wrote. -/
  | newer (n : Nat)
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
  /-- An act that something here mentions has not arrived. -/
  gap : State → Name → Bool
  /-- This participant provably contradicted themselves. -/
  caught : State → Who → Bool
  /-- Something here was written by a release this one does not understand. -/
  puzzled : State → Bool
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
  /-- What two people compare to see whether they have the same evidence. Treated here as perfect. -/
  digest : State → Fact → Bool
  /-- The refusal this library writes, under a given number, when its owner ends somebody's right to change a part.
      It ends nothing else. -/
  dismiss : State → Who → Part → Nat → Rule
  /-- The refusal it writes instead when whoever removes somebody chooses that what they did goes too, except what is on a list. -/
  discard : State → Who → Part → Nat → (keep : List Name) → Rule
  /-- The refusal it writes when its owner ends somebody's right to read a part. -/
  shut : State → Who → Part → Nat → Rule
  /-- The act this library makes when its owner types into an item that is on view, under a name nobody has used. -/
  write : Who → State → (item new : Name) → Edit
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
