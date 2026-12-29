/-! The words of the one model: what people sign, what travels, what happens to a device, what its owner asks for, and what it answers.

    Later layers add definitions and statements. They should not have to add a word here. `whole.tsv` says for every line which of these words it is said in,
    and `check.py` checks that they are here.

    Three things are assumed of everything that exists, because cryptography and chance supply them.
    **Genuine:** a record is there only if the device that it names signed it.
    **One name, one record** (`OneName`): a name stands for all that a record says. Names are drawn by chance and only compared. The greater of two settles a tie, and
    says nothing about what came first.
    **Nothing is named before it is there** (`Grounded`). So whoever goes from a record to what it names, and on from that, comes to an end. -/
namespace Ecrdt.One

abbrev Name := Nat
/-- A person. An agent that acts for one signs with a device of its own, and its records say so (`run`). -/
abbrev Who := Nat
abbrev Device := Nat
abbrev Part := Nat
/-- A day that somebody states. No device knows the true one. -/
abbrev Day := Nat
abbrev Content := Nat
/-- What stands publicly for something sealed. Equal locks do not mean equal contents. -/
abbrev Lock := Int
/-- A secret, by a number. Whoever has it opens what was sealed for it. -/
abbrev Key := Nat

/-- The document that these devices hold. -/
def home : Nat := 7
/-- What concerns every part: who stands first, people's devices, when somebody leaves, what day it is. Whoever holds a right anywhere may know it. So nothing about the
    contents of a part is ever said here. Whoever closes a whole document says so in each part. -/
def everywhere : Part := 0
def Near (p q : Part) : Prop := q = p ∨ q = everywhere
instance (p q : Part) : Decidable (Near p q) := inferInstanceAs (Decidable (_ ∨ _))

/-- One thing that a record did, by the record's name and a number. What it makes is called like that too, and keeps that name wherever it goes. So is each value that it
    writes, and each place that it gives. So "which of these had you seen" is asked in one way for all of them, and undo can name any of them.
    **One record can make several things that belong together**, such as a card with its date and a first line, or a word of ten letters. The second then lies in the first, or stands
    beside it, and the record names itself. A real one writes "this one" there, because its name comes from all that it says. -/
structure Id where
  act : Name
  nth : Nat := 0
  deriving DecidableEq, Repr, Inhabited

/-! ## What a record does to the document -/

/-- Where in its box something stands. **What it stands beside is the putting of a thing, and not the thing.** So it stays where it is when its neighbour moves
    away, is deleted, or is refused. -/
inductive Slot where
  /-- In a set, or in a total. -/
  | loose
  /-- In this field, or in this entry of a map. -/
  | under (key : Lock)
  /-- In a text or a list: right below `to`, or right above it. With `none` it is the first or the last. Its place follows from that alone. `next` is what its author
      saw on the other side. Only marks go by that. -/
  | beside (to next : Option Id) (below : Bool)
  /-- In a chat or a diary: below `last`, which is the last thing that its author saw there. Of several that stand below the same one, the times that they state decide. -/
  | dated (last : Option Id)
  /-- On these things, as a mark, a comment or a quote. And what stood at either end, that its author saw and left out. -/
  | over (these : List Id) (left right : Option Id)
  deriving DecidableEq, Repr, Inhabited
/-- From what it hangs, and whether below it. -/
def Slot.hangs : Slot → Option (Option Id × Bool) | .beside to _ below => some (to, below) | .dated last => some (last, true) | _ => none
/-- Something lies in one other thing, or in the part itself. -/
structure Spot where
  box : Option Id := none
  slot : Slot := .loose
  deriving DecidableEq, Repr, Inhabited
/-- What a deletion or an erasure covers: these. And if it openly says so, what others who have not heard of it put into these boxes, or between these two, or under the same
    label as these. -/
structure Scope where
  these : List Id := []
  within : List Id := []
  between : List (Id × Id) := []
  alike : List Id := []
  deriving DecidableEq, Repr, Inhabited
/-- Something with its maker's own signature, that can be shown without the rest of the record that it comes from. `fits` says whether the signature fits. Everybody can
    check that, so nobody passes off their own words as somebody else's. -/
structure Piece where
  id : Id
  maker : Who
  kind : Nat
  locks : List Lock := []
  label : Option Lock := none
  /-- By whose agent, on which day by its maker's word, and what it answers. Without these a bot's approval would pass for a person's once it is moved, and a message would lose its time. -/
  run : Option Nat := none
  day : Option Day := none
  about : List Id := []
  fits : Bool := true
  deriving DecidableEq, Repr, Inhabited
/-- A letter, a value in a field, an amount in a total, a card, a folder, a vote, a mark and a comment are all things that somebody makes somewhere. -/
inductive Does where
  /-- `locks` stand for its contents, each sealed by itself, such as the words and the amount of an expense, or the pieces of a picture. -/
  | make (kind : Nat) (at_ : Spot) (locks : List Lock := [])
  /-- Takes in a piece that was made in another part or document, or while its maker was out. -/
  | bring (piece : Piece) (at_ : Spot)
  /-- Moves something. Making it was its first putting. -/
  | put (item : Id) (at_ : Spot)
  /-- Deletes things. Or takes back one value or one move, because these have names too. What was there before then shows again, by whoever made it. So undo never writes a
      copy. -/
  | hide (what : Scope)
  /-- Takes this one back from this one deletion. -/
  | lift (cover item : Id)
  /-- For good. -/
  | erase (what : Scope)
  /-- One of its contents for good, and the thing stays. -/
  | blank (item : Id) (which : Nat)
  deriving DecidableEq, Repr, Inhabited
/-- One thing that a record does, and what goes with that. -/
structure Effect where
  does : Does
  /-- What its author had been shown of what this changes: the values in that field, where the item had been put, what was in the folder. A value replaces those of them that
      stand in the same field. What came in behind the screen is not in here (EDIT-14). A device adds each deletion in force there that openly covers what others put into that
      box, into that stretch or under that label. Without that, whatever is typed into a list that was once cleared would be gone at once (`KnewOf`, LOCAL_1). -/
  saw : List Id := []
  /-- What it answers, quotes or is worked out from: that very value, and not whatever stands there later (OPEN-6, TYPE-27). -/
  about : List Id := []
  /-- What stands for its label, where its kind counts equal labels as one. -/
  label : Option Lock := none
  deriving DecidableEq, Repr, Inhabited

/-! ## What a record says about people, and about how things stand -/

/-- To read a part, to read what was deleted there, to add something, to change or delete what others made, to erase, to give and end rights, to let people in, to settle, to
    close, to decide about claims, and to say what day it is. -/
inductive Right where | read | recall | add | change | erase | manage | admit | settle | close | decide | time
  deriving DecidableEq, Repr, Inhabited
/-- One statement. Whether its maker may say so, and what follows from it for others, is for `Deciding`. -/
inductive Word where
  /- Rights. `place` is whatever one way of deciding wants to have said, such as how high somebody stands. Nothing outside `Deciding` reads it. -/
  | give (who : Who) (right : Right) (takes : List Name) (place : List Nat)
  | stop (who : Who) (right : Right) (honours : List Name)
  /-- Of what this ending threw out `these` count again, and its person stays out. A word of its own, because a second ending never brings anything back (RIGHTS-8, RIGHTS-33). Without the list whatever that person signs later, with an old date, would count as well (RIGHTS-6). -/
  | takeBack (ending : Name) (these : List Name)
  /-- To an agent or a helper, under one's own permission for that right, and it falls with that very one (RIGHTS-18). -/
  | lend (who : Who) (right : Right)
  /-- Signed with the recovery secret, or by one device alone. In the part `everywhere` it says that they are gone, and none of their devices is theirs any more. In any other part it lists what they did there that still counts, like `shut`. Without a list nobody could tell what they sign
      later with an old date from something that was only late (RIGHTS-6). If all that they did is to go as well, the list is empty. -/
  | leave (secret : Option Key) (honours : List Name)
  /-- How many records of theirs others keep in this part from now on. -/
  | raise (who : Who) (most : Nat)
  /- Joining. -/
  | invite (code : Key) (gives : List Right) (until_ : Option Day)
  /-- By somebody who was nobody until then, signed with the code of that invitation. `key` is what their device opens messages with. Without the code whoever knows of an invitation could
      use it. -/
  | useOf (invitation : Name) (code key : Key)
  /-- Whoever may let people in says which use of it holds. -/
  | admit (use : Name) (who : Who)
  | withdraw (invitation : Name) (stays : List Who)
  /-- I say so too, or I agree: to be let in, to a handing over, to an ending that takes two. -/
  | agree (to_ : Name)
  /-- That this key is this person's was confirmed in this way (RIGHTS-21). -/
  | vouch (who : Who) (key : Key) (how : Nat)
  /- One's own devices. -/
  /-- `key` is what that device opens messages with. Nothing else says whose key it is that something is sealed for. **With `only` it is no device of theirs, but an agent's or a helper's, and this is all that it may do for them.** What it signs says for whom (`Record.who`), and that an agent did it (`Record.run`). Said in one part it holds there, and in the
      part `everywhere` in all of them. -/
  | letIn (device : Device) (key : Key) (only : Option (List Right) := none)
  /-- In the part `everywhere` it says that this device is out. In any other part it lists what that device did there that still counts. -/
  | shut (device : Device) (honours : List Name)
  /-- With the recovery secret, on a new device. All others are out from then on, but for what is listed. -/
  | begin_ (secret : Key) (honours : List Name)
  | renew (old new : Key)
  /- Who stands in for whom. -/
  | hand (to_ : Who) (secret : Key) (lists : List Name)
  | follows (right : Right) (next : Who) (wait : Nat)
  /-- By whoever was named. What it has heard says that the days have passed. -/
  | takeOver (naming : Name)
  /- What was chosen (`Choice`): for this part, or for one kind of data in it. -/
  | declare (row answer : Nat) (kind : Option Nat)
  /-- Who decides about claims that name this word, how many of them it takes, how much there is, and how much of that somebody may take without asking. So all of that is fixed
      before the claims. -/
  | terms (thing : Id) (deciders : List Who) (need most : Nat) (shares : List (Who × Nat))
  | duty (box : Option Id) (until_ : Option Day)
  | freed (duty : Name)
  /-- Where messages are to be found from now on (GO-12). -/
  | relay (at_ : Nat)
  /- How things stand. -/
  /-- All that my device has here at this moment. It can be settled later, or kept, or be what somebody signs off. -/
  | point (all : List Name)
  /-- What is listed counts for good, words too. **And if it names a point**, whatever was made without knowing of that point and stands on no such list came too late. Without one
      nobody's work is ever too late by it. So a payment can be made final, or an erasure, and nobody who is away loses anything (FORGET-23). -/
  | settle (point : Option Name) (lists : List Name)
  /-- The application keeps the document as it stood at that point. -/
  | keep (point : Name)
  /-- Nothing new in there, or in what it holds, or in the whole part. What is listed stays. **`holds` names all that must not come back or go away**: what lies in it, at any depth, what was deleted from it, and each move
      that took something out of it. Otherwise Bob takes back the deletion of a wrong receipt, names only that receipt and its deletion, and it is in the closed accounts again. A closing says this by itself, because nobody who
      is given one can ask where things are, and so that nobody else can keep something out by saying that it once lay in there. -/
  | close (box : Option Id) (holds : List Id) (lists : List Name)
  | reopen (closing : Name)
  /-- Of two closings, two handings over or two versions made apart, this one. -/
  | prefer (one : Name)
  /-- So much of what these terms are about goes to this claim. Or the claim no longer stands in anybody's way (CLAIM-4). -/
  | award (terms claim : Name) (much : Nat)
  | lapse (claim : Name)
  | final (act : Name)
  /-- Whether this shows, where people disagree about that (RIGHTS-29, SECRET-38). -/
  | shown (item : Id) (yes : Bool)
  /-- This ending of a right is no longer awaited. -/
  | letGo (news : Name)
  | today (d : Day)
  /-- I know of this removal, deletion or erasure. -/
  | heardOf (n : Name)
  /-- In answer to that question: this is all that there is in this part. -/
  | account (question : Nat) (all : List Name)
  /-- A relay is asked to drop these. And somebody objects (FORGET-8). -/
  | dropping (l : List Name)
  | objects (to_ : Name)
  deriving DecidableEq, Repr, Inhabited

/-! ## The record -/

inductive Body where
  | does (l : List Effect)
  | says (w : Word)
  deriving DecidableEq, Repr, Inhabited
/-- It asks for so much of what these terms are about. -/
structure Claim where
  terms : Name
  much : Nat := 1
  deriving DecidableEq, Repr, Inhabited
/-- **What somebody signs. There is this one kind, and all have the same head.** Each field stands for itself in the name, so that it can be shown or kept back alone. None of
    them can be added to old records. -/
structure Record where
  name : Name
  /-- The device that signed it, for whom, and if it is an agent, in which run. -/
  device : Device := 0
  who : Who
  run : Option Nat := none
  doc : Nat := home
  part : Part := 1
  /-- The release in whose form it was made, with its way of signing. -/
  form : Nat := 1
  /-- The permissions that it was made under. -/
  under : List Name := []
  /-- The words about this part and about every part that its device had heard: rights, points, closings, declarations. All of them. A real record names the last ones and says
      which of those before them were lacking. Whether it counts never waits for one of these. -/
  heard : List Name := []
  /-- How many records this person had made in this part before it. -/
  count : Nat := 0
  /-- What competes, such as two moves of one card, two values or two colours, stands in the order of these numbers, and then of the names. `line` is one more than that
      of `above`: the highest about the same thing that its device had, shown to its author or not, **among those whose own number it could check**, one record after another
      down to 0 or to something settled. So whoever changes something sees their own change (TYPE-14). A number that stands on something missing or false is left out. Otherwise Mallory
      signs a false one, half of what it stands on arrives, and Alice's own change waits for the other half and then falls with it (GO-5). It is 0 where nothing competes, as for a typed
      letter. Everybody can check it, so nobody can claim a number that is out of reach (COST-8).
      **For a move the same thing is not enough.** `above` is then the highest among what put that thing where it is, what put the box there into which it goes, and what put all
      that is around that box there. Otherwise somebody who takes one folder out of another, and then puts that other one into it, loses the second step, although nobody else did
      anything (TYPE_2). -/
  line : Nat := 0
  above : Option Name := none
  /-- For each thing that this person ever touched in this part, their earlier records about it. A real one has one hash for all of that. -/
  past : List (Id × Name) := []
  /-- One other record in the same box that its author had written or seen. A courtesy to readers. Nothing waits for it (KNOW-12). -/
  after : Option Name := none
  /-- The day that its author states. A claim, and nothing more. -/
  day : Option Day := none
  /-- These have to count for this one to count: what it answers, what it spends, a claim that has to be won. -/
  needs : List Name := []
  /-- It makes sense only as a whole. Then it also needs whatever made the things that it changes. -/
  whole : Bool := false
  /-- It is meant to count only if nothing counts that its author had not seen, about these things or these fields of things. And `knew` is what they had been shown of them. -/
  only : List (Id × Option Lock) := []
  knew : List Id := []
  claims : Option Claim := none
  /-- It says that it undoes its author's own work. -/
  undoes : Bool := false
  /-- What whoever decides wants a word to say about its maker, such as how high they stand. Nothing outside `Deciding` reads it. A permission says that in its own `place`, because
      it also says how high it puts somebody. Without this nobody but whoever stands first could end anything where managers have ranks. -/
  place : List Nat := []
  body : Body := .does []
  deriving DecidableEq, Repr, Inhabited

/-- A part of a record that its maker's signature covers and that can be shown without the rest. Several lines need just this: opening one note, moving something to people who
    may not know where it was, a letter beside one that was forgotten, a report. -/
inductive Extract where
  | piece (p : Piece)
  /-- Of this person's records in that part `so` had changed this thing by then, and `past` are all of them. -/
  | trail (about : Id) (so past : List Name)
  /-- Where this was put. -/
  | spot (of_ : Id) (at_ : Spot)
  deriving DecidableEq, Repr, Inhabited

/-- What a message can hold. -/
inductive Fact where
  | record (r : Record)
  /-- One of the contents of a thing, with the chance that seals it. `of_` is the putting that it came with: its making, or for something brought here the bringing. **So whoever
      brings something has to know its words.** Otherwise somebody who has only what stands publicly for them could bring that, and every honest device would hand out the words. -/
  | content (of_ : Id) (which : Nat) (c : Content) (salt : Int)
  | extract (of_ : Name) (who : Who) (part : Part) (says : Extract)
  /-- A record in a form that this release cannot read. Its head can be read, and so can by what right it was made, and which records it may take back (EVOLVE-12). -/
  | newer (head : Record) (by_ : Right) (concerns : List Name)
  | secret (k : Key)
  /-- Half a word that somebody is typing, or a cursor. It has no name, so nothing can refer to it, and it is evidence of nothing (EDIT-17). `turn` grows with each one that this device sends for that part, so the next takes the
      place of the last. Without it what somebody took back after two seconds would stay on every screen. -/
  | live (by_ : Device) (part : Part) (turn : Nat) (c : Content)
  /-- Damage. -/
  | junk (n : Nat)
  deriving DecidableEq, Repr, Inhabited

/-- What travels. Whoever has one of the secrets `to` can open it, and does so once they have heard of every ending of a right that it names. -/
structure Message where
  label : Nat := 0
  by_ : Device := 0
  to : List Key
  names : List Name := []
  facts : List Fact
  deriving DecidableEq, Repr, Inhabited

/-! ## A device -/

structure Owner where
  device : Device
  who : Who
  key : Key
  deriving DecidableEq, Repr, Inhabited
/-- What stays when somebody is thrown out. -/
inductive Keep where | all | only (l : List Name)
  deriving DecidableEq, Repr, Inhabited
/-- What has to be told or asked before something is done. -/
inductive Before where
  /-- These would see it for the first time. -/
  | neverShown (readers : List Who)
  /-- This would change as well, or these words would fall. -/
  | alsoChanges (names : List Name)
  /-- A statement for all of a part needs these first (KNOW-20). -/
  | fetchFirst (part : Part) (names : List Name)
  | lastWhoCan (right : Right)
  | fullAt (most : Nat)
  /-- Nobody has said what is to happen here (APP-11). -/
  | notDeclared (row : Nat)
  | stillGivesAway (item : Id)
  /-- Whoever is put out can afterwards still sign something that claims to be older, and nobody could change who manages any more. So it is offered to go on in a new document (RIGHTS-45). -/
  | couldDispute (who : Who)
  /-- This person can take away what others live by, with one word about their own devices, whatever becomes of them here (RIGHTS-45, question 9). Whoever began a document alone always can. -/
  | couldTake (who : Who)
  deriving DecidableEq, Repr, Inhabited
/-- What a person or an application asks for. The library finds places, permissions, and what was shown, by itself. -/
inductive Request where
  | make (part : Part) (kind : Nat) (box : Option Id) (above below : Option Id) (contents : List Content) (label : Option Content) (about : List Id)
  | set (part : Part) (box : Id) (key : Content) (kind : Nat) (contents : List Content)
  | move (part : Part) (items : List Id) (into above below : Option Id)
  | mark (part : Part) (kind : Nat) (items : List Id) (contents : List Content)
  | delete (part : Part) (what : Scope)
  | erase (part : Part) (what : Scope)
  | blank (part : Part) (item : Id) (which : Nat)
  /-- Bring back this thing, or this value. -/
  | back (part : Part) (item : Id)
  /-- One's own last step in this window. And that again. -/
  | undo | redo
  /-- Several at once in one record, such as all that somebody typed within five seconds, or a card with its fields. The second can lie in what the first makes: that is called
      by the chance that is drawn for this request. Each keeps its effect if another of them loses its own. -/
  | several (l : List Request)
  /-- Several at once, which make sense only together. If `only` is not empty, also only if nothing else about these counts. -/
  | whole (l : List Request) (only : List (Id × Option Content))
  /-- **This, all the same**, having been told so much about it (`Reply.first`). Otherwise whoever is told something first could never go on. -/
  | knowing (told : List Before) (q : Request)
  | claim (terms : Name) (much : Nat) (for_ : Request)
  | across (from_ : Part) (item : Id) (into : Part) (box above below : Option Id)
  /-- Take in what was refused, thrown out or too late. And show one's own such work to somebody. -/
  | adopt (part : Part) (item : Id) | offer (item : Id) (to_ : Who)
  /-- Put somebody out, or let somebody in. The library lists what has to be honoured, and names what has to be set aside. -/
  | remove (who : Who) (part : Part) (right : Right) (keep : Keep)
  | welcome (who : Who) (part : Part) (right : Right) (place : List Nat) (takes : List Name)
  /-- Any other word. -/
  | say (part : Part) (w : Word)
  /-- Writing that stays here until it is shared, by a number. -/
  | draft (no : Nat) (c : Content) | share (no : Nat) (as_ : Request) | drop (no : Nat)
  /-- Asks the others what there is. The number of the request is the question's. -/
  | ask (part : Part)
  /-- This has to leave this device for good, also when it comes again. Nobody else is told (LOCAL-22). -/
  | forbid (item : Id)
  /-- The whole document goes from this device. -/
  | wipe
  deriving Repr, Inhabited

/-- What happens to a device, one after another, in any mixture. -/
inductive Event where
  | comes (m : Message)
  /-- A secret that its owner types in, or that another device hands over. -/
  | key (k : Key)
  /-- The application says that this box is up to date on the screen, in this window (EDIT-14). -/
  | shown (window : Nat) (part : Part) (box : Option Id)
  /-- Request number `no`. `draw` is the chance that goes into names and locks. The first record that is made for it has that very name, and if there are more, such as one in each of two parts, the others get theirs from the same chance. -/
  | asks (window no : Nat) (q : Request) (draw : Name)
  /-- The device looks at its own clock. That can hide something from its owner and decides nothing for anybody (FORGET-24). -/
  | clock (d : Day)
  /-- It answers this message, or asks a relay for more. -/
  | sends
  | tidies
  /-- The storage says that everything up to here is written down. Or it says that it is full or refuses. -/
  | saved | full
  /-- Whatever is only in memory is gone. -/
  | crash
  /-- It is put back to what was stored so many times ago, and does not know. -/
  | turnsBack (saves : Nat)
  /-- One stored piece is damaged or lost. -/
  | loses (f : Fact)
  deriving Repr, Inhabited

/-! ## What it answers -/

inductive Ground where | untrue | right | late | bound | closed | claim
  deriving DecidableEq, Repr, Inhabited
inductive Why where
  | form
  | ground (g : Ground)
  /-- Something that it says it needs is refused. -/
  | rests
  /-- It had a condition, and that is not met. -/
  | condition
  | noPermissionYet | missing
  /-- A record that this release cannot read may take it back, or its own form is no longer believed (EVOLVE-12, EVOLVE-2). -/
  | newer
  | notAwarded
  deriving DecidableEq, Repr, Inhabited
/-- About the record. -/
inductive Verdict where | accepted | refused (why : Why) | waiting (why : Why)
  deriving DecidableEq, Repr, Inhabited
def Verdict.isRefused : Verdict → Bool | .refused _ => true | _ => false
def Verdict.isWaiting : Verdict → Bool | .waiting _ => true | _ => false
/-- About one thing that a record does. The record can count while this one thing comes to nothing, because what it was done to is out, or closed, or gone. -/
inductive Fate where | works | nothing (because : Option Id) | notYet
  deriving DecidableEq, Repr, Inhabited

/-- What can truthfully be said of a thing to one reader. `inside` says that only something around it is gone, and `replaced` that a newer value stands there. -/
inductive Look where | unknown | notHere | waiting | excluded | erased | hidden | inside | replaced | present | mayNotRead
  deriving DecidableEq, Repr, Inhabited
/-- And of one of its contents. -/
inductive Words where | says (c : Content) | mayNotRead | notHere | gone
  deriving DecidableEq, Repr, Inhabited
/-- What an application is shown. A kind of data makes it from the things that lie in a box. -/
inductive View where
  | words (w : Words)
  /-- `whole` is no if something that it should cover is lacking (KNOW-9). -/
  | number (n : Int) (whole : Bool)
  | list (l : List View)
  /-- The first shows, and the others are on offer. -/
  | choice (l : List View)
  | thing (i : Id) (kind : Nat) (says : List Words) (inside : View) (marks : List Id)
  /-- Something here is broken, or cannot be worked out. -/
  | fault (n : Nat)
  deriving Repr, Inhabited

/-- What the library answers to a request: what has to be settled first, or what it signed and sealed, or why not. -/
inductive Reply where | first (l : List Before) | done (l : List Fact) | no (why : Why)
  deriving DecidableEq, Repr, Inhabited

/-- Whether somebody has a right there, as far as this reader may be told. `undecided` says what holds meanwhile. -/
inductive Place where | mayNotKnow | no | yes | undecided (meanwhile : Bool)
  deriving DecidableEq, Repr, Inhabited
/-- What people may want to bring about, about who may do what. It is meant for certain: it is so, and nothing about it is open. -/
inductive Aim where
  | out (who : Who) (right : Right)
  | in_ (who : Who) (right : Right)
  /-- Just these manage. -/
  | these (l : List Who)
  /-- The document is theirs. -/
  | owns (who : Who)
  deriving DecidableEq, Repr, Inhabited

/-- What the library says to the application of its own accord. -/
inductive Notice where
  | cameBack (i : Id) (neverShown : List Who)
  | hidUnseen (cover i : Id)
  | returned (n : Name) (why : Why)
  /-- A move did not hold, and the thing is where it was. Or it went elsewhere. -/
  | notMoved (putting : Id) | wentTo (i : Id) (part : Part)
  /-- An ending or a permission turned up that a removal did not account for (RIGHTS-9). -/
  | turnedUp (word : Name)
  /-- Two edits together break a rule that was declared (TYPE-24). -/
  | broken (row : Nat) (these : List Id)
  | cannotKeep | cannotDecide (row : Nat) | unfinished (no : Nat)
  deriving DecidableEq, Repr, Inhabited
/-- One change that an application is told to make to what it has (APP-10). -/
inductive Change where
  | insert (part : Part) (box : Option Id) (at_ : Nat) (i : Id) | delete (part : Part) (box : Option Id) (at_ : Nat)
  | view (i : Id) (v : View) | verdict (n : Name) (v : Verdict)
  deriving Repr, Inhabited
/-- What is true of this device and does not follow from its evidence. Two devices with the same evidence can differ here. -/
inductive Log where | onlyHere | saved | sent | arrived (by_ : Who) | onceAccepted | toldBefore
  deriving DecidableEq, Repr, Inhabited
/-- What may be said of a copy, each by itself: that it is genuine and allowed throughout, by whose word it is complete, and whether that answered a question of ours. -/
structure Standing where
  sound : Bool
  complete : List Who
  current : Bool
  /-- What has to be taken on trust, and from whom (JOIN-4). -/
  trusts : List (Name × Who)
  deriving DecidableEq, Repr, Inhabited
/-- What a relay sees of one message, request, answer or signal. This is the whole list. -/
structure Sight where
  size : Nat
  label : Nat
  readers : Nat
  /-- This label is no longer used. -/
  ends : Bool := false
  deriving DecidableEq, Repr, Inhabited

/-- **Any library at all, seen from outside.** Whoever asks what is shown says who is looking. -/
structure Library where
  State : Type
  new : Owner → State
  step : State → Event → State
  /- Records. -/
  verdict : State → Record → Verdict
  /-- Nothing that can still come changes that verdict. -/
  final : State → Record → Bool
  fate : State → Id → Fate
  /-- This is named in that part and is not here. -/
  gap : State → Part → Name → Bool
  /-- These two contradict each other, and neither names the other. -/
  clashes : State → Name → Name → Bool
  /- What one reader is shown. -/
  look : State → (reader : Who) → Part → Id → Look
  shows : State → (reader : Who) → Part → Id → (which : Nat) → Words
  /-- Which things lie in this box and are on view, from the first to the last. -/
  page : State → (reader : Who) → Part → (box : Option Id) → List Id
  where_ : State → (reader : Who) → Part → Id → Option Spot
  /-- The values on view under this key, the one that shows first. -/
  field : State → (reader : Who) → Part → (box : Id) → (key : Lock) → List Id
  marked : State → (reader : Who) → Part → (mark letter : Id) → Bool
  view : State → (reader : Who) → Part → Id → View
  /-- Who made it, by whose agent, and who brought it here if that was somebody else. -/
  credits : State → Part → Id → Option (Who × Option Nat × Option Who)
  /-- The part as it stood at a point that was kept (APP-9). -/
  before : State → (reader : Who) → (point : Name) → (box : Option Id) → List Id
  /-- Only this small part of each thing, such as its title (APP-14). -/
  title : State → (reader : Who) → Part → Id → Words
  /- What is lacking, and how sure all this is. -/
  /-- Something of this person may be lacking in this thing. -/
  lacks : State → Part → Id → Who → Bool
  standing : State → Part → Standing
  /-- Something of this part was made by a release that this one does not understand. -/
  puzzled : State → Part → Bool
  /-- Who sealed what is still shut here, and which endings are awaited. -/
  shut : State → List (Device × List Name)
  opens : State → Message → Bool
  /- Rights and people. -/
  may : State → Who → Part → Right → Bool
  /-- That is disputed: people said things apart about it, and nobody can say yet what holds. `may` is what holds meanwhile. Two managers who are equal put each other out. Without this an application could not show that anybody has
      to decide something. Where managers have ranks nothing is ever open. -/
  open_ : State → Who → Part → Right → Bool
  /-- Whether this device seals something new about that part to that device of theirs. -/
  sealsTo : State → Part → Device → Who → Bool
  /-- Who may ever have been able to read this (APP-8, SECRET-39). -/
  everRead : State → Id → Who → Bool
  /-- Who has not confirmed that they know of this. -/
  unconfirmed : State → Name → List Who
  /-- How much more of this person's fits in this part. -/
  room : State → Who → Part → Nat
  /- What it writes for its owner. -/
  /-- What it would sign for this now, with this chance. The event `asks` then does that. -/
  ask : State → (window : Nat) → Request → (draw : Name) → Reply
  /-- What request number `no` was answered with. -/
  answered : State → (no : Nat) → Option Reply
  tells : State → List Notice
  /-- What the application has to change after the last event, for this reader. -/
  changes : State → (reader : Who) → List Change
  log : State → Name → List Log
  drafts : State → List (Nat × Content)
  lives : State → Part → List (Device × Content)
  /- What leaves the device, and what is on it. -/
  sent : State → List Message
  gives : State → Who → List Fact
  /-- A copy of everything for its owner alone, to begin again from. -/
  copy : State → Message
  /-- All that its owner may read, in the open (LOCAL-15). -/
  export_ : State → List (Id × List Words)
  /-- What its owner lets this other person compare, to see whether both have the same. Taken as perfect. -/
  compares : State → Who → Fact → Bool
  holds : State → Fact → Bool
  /-- Which duty keeps this from going. -/
  held : State → Id → List Name
  /-- What a relay sees of a message. -/
  wire : Message → Sight
  /- Who may do what here, for a screen that says so. Unlike `may` and `open_` these say who is looking: whoever holds nothing there is told nothing, but for what is so of themselves (SECRET-35). -/
  /-- Whether this person has that right there. -/
  place : State → (reader : Who) → Part → Who → Right → Place := fun _ _ _ _ _ => .mayNotKnow
  /-- Everybody who has some right there, or of whom that is undecided. Without this an application could ask about somebody, and never draw the list. -/
  people : State → (reader : Who) → Part → List Who := fun _ _ _ => []
  /-- **These people together could bring that about at once, if they wanted to**, and need nobody else for it. So it says who can put out whom, who can decide what is undecided, and whose word is still needed. -/
  can : State → (reader : Who) → Part → (together : List Who) → Aim → Bool := fun _ _ _ _ _ => false
  /-- What somebody has said there about who manages, and what does nothing before others have said it too. -/
  waits : State → (reader : Who) → Part → Name → Bool := fun _ _ _ _ => false
  /-- These two words were said apart, and that is why something is undecided. (`clashes` is for two words by one person.) -/
  crossed : State → (reader : Who) → Part → Name → Name → Bool := fun _ _ _ _ _ => false
  /-- This change of managers is beyond dispute: whoever is out can sign what they like. -/
  firm : State → (reader : Who) → Part → Name → Bool := fun _ _ _ _ => false
  /-- Whether the document may be this person's, or nobody's. Yes to two of them says that this is undecided. -/
  whose : State → (reader : Who) → Part → Option Who → Bool := fun _ _ _ _ => false

namespace Library
variable (L : Library)
def run (me : Owner) (l : List Event) : L.State := l.foldl L.step (L.new me)
/-- One open message that names nothing. -/
def bundle (me : Owner) (h : List Fact) : Event := .comes { to := [me.key], facts := h }
/-- A device that has just received this, and nothing else. -/
def on (me : Owner) (h : List Fact) : L.State := L.run me [bundle me h]
end Library

/-! ## Reading a record -/

def Slot.ids : Slot → List Id | .beside to _ _ => to.toList | .dated last => last.toList | .over l a b => l ++ a.toList ++ b.toList | _ => []
def Spot.ids (s : Spot) : List Id := s.box.toList ++ s.slot.ids
def Scope.ids (s : Scope) : List Id := s.these ++ s.within ++ s.alike ++ s.between.flatMap fun x => [x.1, x.2]
/-- What has to be known before this can be carried out. Whether that counts is another question. -/
def Does.ids : Does → List Id
  | .make _ at_ _ | .bring _ at_ => at_.ids
  | .put i at_ => i :: at_.ids
  | .hide s | .erase s => s.ids
  | .lift c i => [c, i]
  | .blank i _ => [i]
/-- What this does something to. -/
def Does.covers : Does → List Id | .put i _ | .blank i _ => [i] | .hide s | .erase s => s.ids | .lift c _ => [c] | _ => []
/-- Where this puts something, if it does. -/
def Does.spot : Does → Option Spot | .make _ s _ | .bring _ s | .put _ s => some s | _ => none
/-- What has to be there for this to come to anything: the box that it puts something into, and what it moves, brings back or changes. A deletion needs nothing to be there. -/
def Does.on : Does → List Id | .make _ s _ | .bring _ s => s.box.toList | .put i s => i :: s.box.toList | .lift _ i | .blank i _ => [i] | .hide _ | .erase _ => []
def Does.erases : Does → Bool | .erase _ | .blank .. => true | _ => false
def Record.effects (r : Record) : List Effect := match r.body with | .does l => l | .says _ => []
def Record.isWord (r : Record) : Prop := ∃ w, r.body = .says w
instance (r : Record) : Decidable r.isWord := match h : r.body with | .says w => .isTrue ⟨w, h⟩ | .does _ => .isFalse fun ⟨_, e⟩ => by rw [h] at e; cases e
/-- What has to be here before anybody can say what this does. -/
def Record.ids (r : Record) : List Id := r.effects.flatMap fun e => e.does.ids ++ e.about
def Record.covers (r : Record) : List Id := r.effects.flatMap (·.does.covers)
/-- What its author says that they had been shown. -/
def Record.saw (r : Record) : List Id := r.effects.flatMap (·.saw) ++ r.knew
/-- What its number has to be greater than: the values, moves and marks that its author had seen where it now puts something. -/
def Record.follows (r : Record) : List Id := r.effects.flatMap fun e => if e.does.spot.isSome then e.saw else []
/-- Every other record that has a say in whether this one counts, if it is here. Words are not among them. They come in through `Stage`. -/
def Record.names (r : Record) : List Name := r.needs ++ ((r.ids ++ r.saw).map (·.act)).filter (· != r.name) ++ r.above.toList
/-- It is this record, or this record names it. -/
def Record.near (r : Record) (n : Name) : Prop := n = r.name ∨ n ∈ r.names
/-- The records that its author had seen something of, going by what it says: also the one that it came after, and what this person had done themselves to the things that it is about. What had only come in behind the screen is not
    among them. Without the last two Alice would lose the room that she has taken "if nobody else did anything with it" by typing a comment there. -/
def Record.seen (r : Record) : List Name := r.needs ++ ((r.ids ++ r.saw).map (·.act)).filter (· != r.name) ++ r.after.toList ++ r.past.map (·.2)

/-! ## What is assumed of all that exists -/

def Here (h : List Fact) (r : Record) : Prop := .record r ∈ h ∧ r.doc = home
/-- The records of one part. -/
def At (h : List Fact) (p : Part) (r : Record) : Prop := Here h r ∧ r.part = p
def Same (h k : List Fact) : Prop := ∀ f, f ∈ h ↔ f ∈ k
def OneName (h : List Fact) : Prop := ∀ a b, Here h a → Here h b → a.name = b.name → a = b
def Grounded (h : List Fact) : Prop := ∃ time : Name → Nat, ∀ r, Here h r → ∀ n ∈ r.names ++ r.under ++ r.heard, time n < time r.name
/-- **Nobody else has somebody's first device or first recovery secret.** People are called by a number that is worked out from both. So whoever says that they are Alice, and shows another device, is somebody else (RIGHTS-20). -/
def FirstApart (named : Who → Device → Prop) (secret : Who → Key) : Prop := (∀ w v d, named w d → named v d → w = v) ∧ ∀ w v, secret w = secret v → w = v
/-- Nobody has found two contents for one lock. -/
def OneOpening (h : List Fact) : Prop := ∀ (i : Id) (n : Nat) (c c' : Content) (s s' : Int), .content i n c s ∈ h → .content i n c' s' ∈ h → (c : Int) + s = c' + s' → c = c'
end Ecrdt.One
