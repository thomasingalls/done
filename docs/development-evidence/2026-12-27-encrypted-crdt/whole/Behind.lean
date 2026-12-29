import Words
/-! What stands behind an interface, and what each has to promise. The rest of the model asks these questions and never how they are answered. So whoever adds a way of deciding, a
    way of finding places or a kind of data has only the laws here to show, and everything else that is proved holds for it. -/
namespace Ecrdt.One

/-! ## Who may do what

    Managers can stand in ranks, or all be equal. Devices of a person, agents, successors, handing over and forms that are no longer believed belong in here as well. Each is a
    layer around a way of deciding, and has to keep the same laws.

    **An act can be testimony.** Where all managers are equal and two put each other out, what others had heard first can decide it, and they say so in the head of whatever they
    sign (`heard`). So a way of deciding may go by the heads of all records of that part, and not by words alone. It never goes by what an act does, by any content, or by
    another part. Where managers have ranks, acts are no testimony. -/

structure Deciding where
  /-- This word is in force. -/
  counts : List Fact → Record → Prop
  /-- Whoever made this record had this right there, for this very record, on the device that signed it. -/
  may : List Fact → Record → Right → Prop
  /-- Something here shuts it out. If neither is so, nobody can say yet. -/
  out : List Fact → Record → Right → Prop
  /-- And for whatever they do from now on. New content is sealed to those who may read now. -/
  now : List Fact → Who → Part → Right → Prop
  /-- What this device signs counts as this person's, from now on. -/
  acts : List Fact → Who → Device → Prop
  /-- Its maker could once do this, whatever became of them since. -/
  once : List Fact → Record → Prop
  /-- How many records of theirs others keep in this part. -/
  most : List Fact → Who → Part → Nat
  /-- One more word like this could decide whether the maker of that record had this right. -/
  say : List Fact → (word : Record) → Record → Right → Prop
  /-- This record says who had heard of what, and that could decide something about rights. -/
  tells : List Fact → Record → Prop
  /-- This ending counts, and reaches all that this person was given of that right. -/
  ends : List Fact → (ending : Record) → Who → Part → Right → Prop
  /-- What an act or a word by this person has to name in `under`, to have this right. -/
  cites : List Fact → Who → Part → Right → List Name
  /-- What an ending of this right has to honour, so that nothing falls by it that counts, and nothing comes back that was refused (RIGHTS-8). -/
  due : List Fact → Who → Part → Right → Name → Prop

/-- What everybody holds who holds this part: its records, and those about every part, also ones that this release cannot read. -/
def InPart (p : Part) : Fact → Prop | .record r | .newer r _ _ => r.doc = home ∧ Near p r.part | _ => False
def Agree (p : Part) (h k : List Fact) : Prop := ∀ f, InPart p f → (f ∈ h ↔ f ∈ k)

/-- The right that it takes to say this. Where there is none everybody may say it, such as that they agree, or leave, or that a device of theirs is out, and `Deciding` says what follows. -/
def Word.takes : Word → Option Right
  | .give .. | .stop .. | .takeBack _ | .raise .. | .follows .. | .declare .. | .duty .. | .freed _ | .relay _ | .keep _ | .shown .. => some .manage
  | .lend _ x => some x
  | .invite .. | .admit .. | .withdraw .. => some .admit
  | .point _ | .settle .. | .letGo _ => some .settle
  | .close .. | .reopen _ | .prefer _ => some .close
  | .terms .. | .award .. | .lapse _ | .final _ => some .decide
  | .today _ => some .time
  | _ => none
structure Deciding.Lawful (a : Deciding) : Prop where
  /-- **No word counts whose maker had no right to say it**, for that very word (RIGHTS-1, RIGHTS-2). -/
  entitled : ∀ {h s w x}, a.counts h s → s.body = .says w → w.takes = some x → a.may h s x
  here : ∀ {h s}, a.counts h s → Here h s ∧ s.isWord
  /-- Every answer about a part follows from the records of that part and those about every part, whatever came first. -/
  near : ∀ {p h k}, Agree p h k →
    (∀ s, Near p s.part → (a.counts h s ↔ a.counts k s)) ∧
    (∀ r : Record, r.part = p → (∀ x, (a.may h r x ↔ a.may k r x) ∧ (a.out h r x ↔ a.out k r x)) ∧ (a.once h r ↔ a.once k r)) ∧
    ∀ w, a.most h w p = a.most k w p ∧ ∀ x, a.now h w p x ↔ a.now k w p x
  /-- Whose device something is follows from what is said about every part. -/
  device : ∀ {h k}, Agree everywhere h k → ∀ w d, (a.acts h w d ↔ a.acts k w d)
  /-- Yes and no exclude each other. -/
  one : ∀ {h r x}, a.may h r x → ¬ a.out h r x
  /-- A word that does not count gives nobody anything and takes nothing from them, unless it too says who had heard of what. -/
  idle : ∀ {h s}, s.isWord → ¬ a.tells h s → ¬ a.counts (.record s :: h) s → (∀ r x, a.may (.record s :: h) r x ↔ a.may h r x) ∧ ∀ w p x, a.now (.record s :: h) w p x ↔ a.now h w p x
  /-- A word that has no say in a right leaves it alone. -/
  quiet : ∀ {h s r x}, s.isWord → ¬ a.say h s r x → (a.may (.record s :: h) r x ↔ a.may h r x) ∧ (a.out (.record s :: h) r x ↔ a.out h r x) ∧ (x = .add → (a.once (.record s :: h) r ↔ a.once h r))
  /-- An act that is no testimony changes nothing about any right. -/
  still : ∀ {h x}, ¬ x.isWord → ¬ a.tells h x → (∀ s, a.counts (.record x :: h) s ↔ a.counts h s) ∧
    (∀ r, (∀ y, (a.may (.record x :: h) r y ↔ a.may h r y) ∧ (a.out (.record x :: h) r y ↔ a.out h r y)) ∧ (a.once (.record x :: h) r ↔ a.once h r)) ∧
    ∀ w p, a.most (.record x :: h) w p = a.most h w p ∧ ∀ y, a.now (.record x :: h) w p y ↔ a.now h w p y
  /-- However many removals cross, somebody can manage (RIGHTS-14). -/
  somebody : ∀ h, ∃ w, a.now h w everywhere .manage
  /-- **What is settled stays settled.** So whoever settles has to be somebody whom nothing that arrives later can put out: whoever stands first, those who were named when the document
      began, or somebody whom an earlier settled point names. **That holds for a stolen phone of theirs as well**, even if it was shut out before, by a word that has not arrived. So a way of
      deciding does well to let such a word count only once somebody else has agreed (`Word.agree`), or somebody showed the recovery secret. That is for good too. See question 8. -/
  settled : ∀ {h s q l}, s.body = .says (.settle q l) → a.counts h s → ∀ later, a.counts (h ++ later) s
  /-- Letting go of news is for good as well. Otherwise a message that was open would shut again. -/
  dropped : ∀ {h s n}, s.body = .says (.letGo n) → a.counts h s → ∀ later, a.counts (h ++ later) s

/-- And what a device writes about rights has the force that it should have. These are RIGHTS-8, RIGHTS-36 and RIGHTS-38 of today, asked of whoever decides. -/
structure Deciding.Writes (a : Deciding) : Prop where
  /-- Whoever may do something can also show that they may. -/
  cited : ∀ {h w p x r}, a.now h w p x → r.who = w → r.part = p → a.acts h w r.device → ¬ Here h r → (∀ n ∈ a.cites h w p x, n ∈ r.under) →
    (∀ s, a.counts h s → Near p s.part → s.name ∈ r.heard) → a.may h r x
  /-- An ending that lists what is due takes nothing that counts. -/
  spared : ∀ {h w p x s l}, s.body = .says (.stop w x l) → s.part = p → (∀ n, a.due h w p x n → n ∈ l) → ∀ r y, Here h r → a.may h r y → a.may (.record s :: h) r y
  /-- An ending holds against all that it does not list, until a permission names it. -/
  held : ∀ {h w p x s l}, s.body = .says (.stop w x l) → a.ends h s w p x → (∀ g, Here h g → (∃ t q, g.body = .says (.give w x t q)) → s.name ∉ g.heard) →
    ¬ a.now h w p x ∧ ∀ r, r.who = w → r.part = p → r.name ∉ l → ¬ a.may h r x

/-! ## Places in a text

    A place is the way to it: from what something hangs, on which side, and so on up to the top. A record says only the last step (COST-8), so a place can never be a false claim.
    Whoever has dropped what it hangs from is given the step by itself (`Extract.spot`). -/

/-- One step of such a way. By hand: right below something, or right above it, for the putting `i`. In a box that goes by time: after the last thing that its author had seen there, stating
    that day. -/
inductive Step where | hung (below : Bool) (i : Id) | timed (d : Day) (i : Id)
  deriving DecidableEq
def Step.id : Step → Id | .hung _ i | .timed _ i => i
structure Placing where
  Place : Type
  root : Place
  child : Place → (below : Bool) → Id → Place
  dated : Place → Day → Id → Place
  before : Place → Place → Prop
def Placing.go (o : Placing) (p : o.Place) : Step → o.Place | .hung b i => o.child p b i | .timed d i => o.dated p d i
def Placing.way (o : Placing) (l : List Step) : o.Place := l.foldl o.go o.root
/-- `q` hangs from `p`, perhaps by way of others. -/
inductive Placing.Hangs (o : Placing) (p : o.Place) : o.Place → Prop where
  | self : o.Hangs p p
  | child (q) (below : Bool) (i : Id) (on_ : o.Hangs p q) : o.Hangs p (o.child q below i)
structure Placing.Lawful (o : Placing) : Prop where
  /-- One order, without circles, and of two places one comes first (SEQ-1). -/
  once : ∀ p, ¬ o.before p p
  through : ∀ {p q r}, o.before p q → o.before q r → o.before p r
  either : ∀ {p q}, p ≠ q → o.before p q ∨ o.before q p
  /-- Something lands on the side of its neighbour that its author chose (SEQ-2). -/
  lands : ∀ p i, o.before (o.child p false i) p ∧ o.before p (o.child p true i)
  /-- No two things ever get one place, whatever their authors saw. -/
  own : ∀ {p q s t}, o.go p s = o.go q t → s.id = t.id
  /-- What hangs from one thing by hand stands together. Whatever does not hang from it stands above all of that or below all of it (SEQ-3, SEQ-4, SEQ-5). -/
  whole : ∀ {p q}, ¬ o.Hangs p q → (∀ r, o.Hangs p r → o.before q r) ∨ ∀ r, o.Hangs p r → o.before r q
  /-- Where things go by time, nothing stands above the last thing that its author saw. -/
  later : ∀ p d i, o.before p (o.dated p d i)
  /-- **Otherwise the earlier time stands above the later one.** The only excuse is that whoever stated the earlier one had followed something, at any distance, that states a time as late as the
      later one, and that stands below all that the other one had seen. So a wrong clock moves nothing but what answers it, and not what others write apart from that (SEQ-8). -/
  times : ∀ {l k d e} i j, d < e → (∀ a t n, a ++ [.timed t n] <+: l → e ≤ t → ¬ o.before (o.way k) (o.way (a ++ [.timed t n]))) →
    o.before (o.dated (o.way l) d i) (o.dated (o.way k) e j)

/-! ## Kinds of data

    **A kind of data is one answer to each row of the table of choices, and one function from what lies in a box to what is shown of it.** Everything else about a field, a set, a
    total, a text, a tree, a poll or a mark follows from the same few words: things lie somewhere, and something can hide them. A kind is never asked whether something counts.
    So the same evidence gives the same page whatever function an application supplies, and a mistake in it stays inside its own boxes (TYPE-18, TYPE-21).

    The number of its kind stands in the record that makes a thing. What the number means was written down when the document began. To choose something else later is to give new
    things another number. So what was written before keeps what was promised for it (APP-13). -/

/-- What something put into a deleted box saves. -/
inductive Saved where | nothing | itself | everything
  deriving DecidableEq, Repr, Inhabited
inductive Looks where | nobody | readersThen | everybody
  deriving DecidableEq, Repr, Inhabited
inductive Leaves where | amount | nothing | blank
  deriving DecidableEq, Repr, Inhabited
/-- What a box is told of one thing that is on view in it. `over` are the things that its maker saw there and that this takes the place of. `says` is what this reader may have of
    its contents, and `inside` what is shown of what lies in it. -/
structure Shown where
  id : Id
  maker : Who
  kind : Nat
  slot : Slot
  label : Option Lock
  line : Nat
  over : List Id
  about : List Id
  day : Option Day
  says : Nat → Words
  inside : View

/-- The numbers are the rows of the table of choices (TYPE-28). -/
structure Kind where
  /-- 1: of several values one shows, and the others are on offer. -/
  oneShows : Bool := false
  /-- 2: things with one label count as one. And a removal takes away whatever has that label. -/
  labelled : Bool := false
  bars : Bool := false
  /-- 3: what lies in it goes by the times that its makers state. -/
  byTime : Bool := false
  /-- 4 and 5: what something new in it saves when it was deleted, and whether moving it saves it. -/
  put : Saved := .itself
  moved : Bool := false
  /-- 6: clearing it covers what others are putting into it. -/
  clears : Bool := false
  /-- 7: who may look at what was deleted in it. -/
  looks : Looks := .nobody
  /-- 8: a deletion leaves a mark. -/
  leavesMark : Bool := false
  /-- 9 and 13: whether an entry that speaks for somebody still counts once what it answers has changed, once they are gone, and when somebody else brought it. -/
  changed : Bool := false
  gone : Bool := false
  adopted : Bool := false
  /-- 10 and 11: whether deletions by somebody who is thrown out with everything go as well, and whether it stays for the sake of what others put into it. -/
  deletionsGo : Bool := false
  keep : Bool := true
  /-- 12: undo leaves alone what somebody else has changed since. -/
  spares : Bool := true
  /-- 14: it can be closed. -/
  closes : Bool := false
  /-- 15: what an erased thing leaves in what is made from it. -/
  leaves : Leaves := .nothing
  /-- 16, and marks: whether it covers what others put inside, whether it grows at either end, and whether two of them can share a letter. -/
  inside : Bool := true
  before : Bool := false
  after : Bool := false
  both : Bool := true
  /-- Which of the contents of what lies in it it cannot do without (TYPE-15). -/
  needs : List Nat := []
  /-- Which of its contents is its title, if any (APP-14). -/
  title : Option Nat := none
  /-- What can go once it is settled (TYPE-16). -/
  drops : List Shown → Shown → Bool := fun _ _ => false
  view : List Shown → View
structure Kind.Lawful (k : Kind) : Prop where
  /-- It needs nothing beyond what it says that it needs. If somebody may not have it, they are told. -/
  honest : ∀ l (blind : Shown → Nat → Words), k.view (l.map fun t => { t with says := fun n => if n ∈ k.needs then t.says n else blind t n }) = k.view l
  /-- What it lets go of makes no difference, whatever else turns up. -/
  forgets : ∀ l m t, l.Sublist m → t ∈ l → k.drops l t = true → k.view (m.filter fun u => u.id ≠ t.id) = k.view m

/-- The first kind: a total. Each thing in it is an amount. -/
def Words.amount : Words → Int | .says c => c | _ => 0
def Words.known : Words → Bool | .says _ => true | _ => false
def ledger : Kind where
  byTime := true
  needs := [0]
  leaves := .nothing
  view l := .number (l.map fun t => (t.says 0).amount).sum (l.all fun t => (t.says 0).known)
theorem ledger_lawful : ledger.Lawful where
  honest l blind := by simp [ledger, List.map_map, List.all_map, Function.comp_def]
  forgets _ _ _ _ _ h := by cases h

/-! ## Sealing -/

/-- Everything that somebody can open who has these secrets. `wraps k m` says that `m` lies about sealed under `k`. -/
inductive Reach {S : Type} (wraps : S → S → Prop) (has : S → Prop) : S → Prop where
  | own (k) (h : has k) : Reach wraps has k
  | through (k m) (r : Reach wraps has k) (w : wraps k m) : Reach wraps has m
/-- This word ends somebody's reading here, or that of a device. -/
def Word.endsReading : Word → Bool | .stop _ x _ => x == .read | .shut .. | .leave .. | .begin_ .. | .hand .. | .withdraw .. => true | _ => false
def Endings (a : Deciding) (h : List Fact) (p : Part) (n : Name) : Prop := ∃ s w, a.counts h s ∧ Near p s.part ∧ s.name = n ∧ s.body = .says w ∧ w.endsReading = true
/-- `key h p` is what somebody who has heard `h` seals a message for part `p` under. `given h w` are the secrets that somebody was given for reading, up to when they had heard `h`.
    A `Key` in a message is the number of such a secret. That whoever lacks it learns nothing but `Sight` is assumed. -/
structure Sealing where
  Secret : Type
  key : List Fact → Part → Secret
  given : List Fact → Who → Secret → Prop
  wraps : Secret → Secret → Prop
structure Sealing.Lawful (a : Deciding) (s : Sealing) : Prop where
  /-- Whoever may read the part, by what the sealer had heard, and has heard the same, can open it (SECRET-26, GO-20). -/
  opens : ∀ h k w p, Same h k → a.now h w p .read → Reach s.wraps (s.given k w) (s.key h p)
  /-- People who put together all that they were ever given cannot open what somebody sealed who had heard of an ending of which none of them had heard while they could read
      there (SECRET-9, SECRET-17). -/
  shut : ∀ (group : List Fact → Who → Prop) h p, (∀ k w, group k w → ¬ ∀ n, Endings a h p n ↔ Endings a k p n) →
    ¬ Reach s.wraps (fun x => ∃ k w, group k w ∧ s.given k w x) (s.key h p)
end Ecrdt.One
