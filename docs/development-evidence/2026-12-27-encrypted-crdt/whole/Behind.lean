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
  /-- These two are ended together, such as to read and to look at what was deleted, where one word stands for both. -/
  joint : Right → Right → Prop := (· = ·)
  /-- Those whom the beginning names, for whatever it is. Nobody else has anything that nobody gave them. -/
  first : List Who := [0]
  /-- People said things apart about whether they have this right there, and nobody can say yet. `now` is what holds meanwhile. Where managers have ranks nothing is ever open. -/
  open_ : List Fact → Who → Part → Right → Prop := fun _ _ _ _ => False
  /-- Whom `me` seals something new about this part to. That can be fewer than those who may read now: while two managers dispute, somebody can be on the list again of whom `me` had heard that they were out. -/
  sealsTo : List Fact → (me w : Who) → Part → Prop := fun h _ w p => now h w p .read
  /-- The beginning says that anybody may read this part, without having been let in (OPEN-14). -/
  anyone : Part → Prop := fun _ => False
  /-- In which part something about this right there has to be said. Where one list says who manages the whole document, that is `everywhere`, for the right to manage. -/
  saidIn : Part → Right → Part := fun p _ => p
  /-- How many who manage have to say the same, before somebody is let in to manage, or put out. -/
  takes : Nat := 1
  /-- Whose the document may be, as far as anybody can say: this person's, or nobody's. Nobody else can put them out. If there are two answers it is open whose it is. -/
  owner : List Fact → Part → Option Who → Prop := fun _ _ o => o = none

/-- The history as the author of `y` says that they had it. -/
def asHeard (y : Record) (h : List Fact) : List Fact := h.filter fun | .record r => !decide r.isWord || (y.heard ++ y.under).contains r.name | _ => true
/-- What everybody holds who holds this part: its records, and those about every part, also ones that this release cannot read. -/
def InPart (p : Part) : Fact → Prop | .record r | .newer r _ _ => r.doc = home ∧ Near p r.part | _ => False
def Agree (p : Part) (h k : List Fact) : Prop := ∀ f, InPart p f → (f ∈ h ↔ f ∈ k)

/-- The right that it takes to say this. Where there is none everybody may say it, such as that they agree, or leave, or that a device of theirs is out, and `Deciding` says what follows. -/
def Word.takes : Word → Option Right
  | .give .. | .stop .. | .takeBack .. | .raise .. | .follows .. | .declare .. | .duty .. | .freed _ | .relay _ | .keep _ | .shown .. => some .manage
  | .lend _ x => some x
  | .invite .. | .admit .. | .withdraw .. => some .admit
  | .point _ | .settle .. | .letGo _ => some .settle
  | .close .. | .reopen _ | .prefer _ => some .close
  | .terms .. | .award .. | .lapse _ | .final _ => some .decide
  | .today _ => some .time
  | _ => none
/-- **By such a word other records become evidence, or are none any more**: that a device is theirs, that it is out, that they are gone from here, that they begin again, and that another secret takes the place of the old one. Everybody may say it of themselves, on a device of theirs. -/
def Word.sways : Word → Bool | .letIn .. | .shut .. | .leave .. | .begin_ .. | .renew .. => true | _ => false
/-- **Such a word is for good.** Whatever becomes of the device on which it was said, it stays here. So what is settled may rest on these, and on nothing else (`Deciding.Lasting`). The recovery secret was shown with two of them. Somebody who is named to follow
    whoever settles gets nothing by that word alone. **And a yes stays a yes** (`agree`): Bob had confirmed that Alice's father hands her record over to her. He loses his phone years later and shuts it out, and her place must not hang on whether he thinks of listing that. So whatever waits for a yes has to be something that a thief with one phone gains nothing by, because it takes more than that. Nobody is put out or
    let in by such a yes: for that a second person signs the same word (`Agreeing`).
    **And so is every word on which a place in the line rests** that goes from one to the next: that somebody is named to follow (`follows .manage`), and that they take over (`takeOver`). Alice named Dave on her laptop, and died. He took over, and all said yes. Then somebody finds her phone and writes on it that the laptop is out. If the naming went with the laptop Dave would never have come, and whoever found the phone would be first again.
    A thief gains nothing by a word that stays: nobody gets the place by one that others have not confirmed, and who has to confirm is not said by that word. (If the naming ever says itself who is asked, as for a place further down, it must not last.) -/
def Word.lasts : Word → Bool | .point _ | .settle .. | .letGo _ | .hand .. | .begin_ .. | .follows .settle .. | .follows .manage .. | .takeOver _ | .agree _ => true | _ => false
/-- To see something, and to look at what was deleted. -/
def Right.sees : Right → Bool | .read | .recall => true | _ => false
/-- It lets somebody see something, and does nothing else. -/
def Word.shows : Word → Bool | .give _ x _ _ | .lend _ x => x.sees | .invite _ l _ => l.all (·.sees) | _ => false
/-- This word gives that person something, or would if it counts: a right, a loan, entry, or somebody's place. Where all managers are equal, `place` can name more people who manage from now on. (Where they have ranks it
    holds heights. So the law `given` says nothing about somebody whose name is such a small number. Real names are drawn by chance.) -/
def Word.gives : Word → Who → Prop
  | .give w x _ l, v => v = w ∨ x = .manage ∧ v ∈ l
  | .lend w _, v | .admit _ w, v | .hand w _ _, v | .follows _ w _, v => v = w
  | _, _ => False
/-- The same for a record, among others. An invitation gives something to whoever used it. -/
def Favours (h : List Fact) (s : Record) (w : Who) : Prop := ∃ v, s.body = .says v ∧ (v.gives w ∨ ∃ c l u, v = .invite c l u ∧ ∃ t k, Here h t ∧ t.who = w ∧ t.body = .says (.useOf s.name c k))
/-- What such a word lists as still counting. -/
def Record.saves (r : Record) : List Name := match r.body with | .says (.shut _ l) | .says (.begin_ _ l) | .says (.leave _ l) => l | _ => []
/-- It lets in this device. -/
def Record.lets (r : Record) (d : Device) : Prop := ∃ k, r.body = .says (.letIn d k)
/-- It lets in this device as an agent's, and this is all that it may do. -/
def Record.lends (r : Record) (d : Device) (l : List Right) : Prop := ∃ k, r.body = .says (.letIn d k (some l))
/-- It says that this device is out: that very one, or all of theirs. -/
def Record.puts (r : Record) (d : Device) : Prop := (∃ l, r.body = .says (.shut d l)) ∨ ∃ k l, r.body = .says (.leave k l)
/-- The recovery secret that it has to show: whoever hands their place on shows it, and whoever begins again. (Whoever leaves can, and need not.) -/
def Record.shown (r : Record) : Option Key := match r.body with | .says (.hand _ k _) | .says (.begin_ k _) => some k | _ => none
/-- It says that they are gone. -/
def Record.leaves (r : Record) : Prop := ∃ k l, r.body = .says (.leave k l)
/-- It says whose device something is, or it is for good. -/
def Record.always (r : Record) : Prop := ∃ v, r.body = .says v ∧ (v.sways = true ∨ v.lasts = true)
/-- What an ending says that it honours, it has heard of. -/
def Record.honours (r : Record) : List Name := match r.body with | .says (.stop _ _ l) => l | _ => []
/-- What an invitation can give: to read, to add something, and to change what others made. Anybody can find a link, and nobody knows who that will be. So all the rest is given to somebody by name. -/
def Right.guest : Right → Bool | .read | .add | .change => true | _ => false
/-- **On what a word about people who come rests besides the right that it takes.** By an invitation somebody can come to have a right, and only if whoever wrote it has that. And if somebody who manages says who came, or withdraws an invitation, that settles more than if somebody says it who may only let people in. -/
def Record.also (r : Record) (y : Right) : Prop := (y.guest = true ∧ ∃ c l u, r.body = .says (.invite c l u) ∧ y ∈ l) ∨ y = .manage ∧ ((∃ u w, r.body = .says (.admit u w)) ∨ ∃ i l, r.body = .says (.withdraw i l))
theorem Record.also_word {r : Record} {y : Right} (p : r.also y) : y ≠ .recall ∧ ∃ v, r.body = .says v ∧ v.takes = some .admit := by
  rcases p with ⟨g, _, _, _, b, _⟩ | ⟨rfl, ⟨_, _, b⟩ | ⟨_, _, b⟩⟩
  · exact ⟨(fun e => by subst e; cases g), _, b, rfl⟩
  · exact ⟨nofun, _, b, rfl⟩
  · exact ⟨nofun, _, b, rfl⟩
/-- What a permission openly takes in. -/
def Record.takesIn (r : Record) : List Name := match r.body with | .says (.give _ _ t _) => t | _ => []
/-- What any other word about people speaks of: what it agrees to, uses, takes over, takes back, or lists. -/
def Record.speaksOf (r : Record) : List Name := match r.body with
  | .says (.hand _ _ l) | .says (.shut _ l) | .says (.begin_ _ l) => l
  | .says (.takeBack n l) => n :: l
  | .says (.leave _ l) => l
  | .says (.agree n) | .says (.takeOver n) | .says (.useOf n _ _) | .says (.admit n _) | .says (.withdraw n _) => [n]
  | _ => []
/-- Every name by which a record speaks of what others signed, as far as rights go. -/
def Record.told (r : Record) : List Name := r.under ++ r.heard ++ r.honours ++ r.takesIn ++ r.speaksOf
/-- **Nothing is named before it is there**, for those names. `Grounded` says it of the others. -/
def Timely (h : List Fact) : Prop := ∃ time : Name → Nat, ∀ r, Here h r → ∀ n ∈ r.told, time n < time r.name
/-- **What an ending honours**: what it lists, and what stands on a list that it names. Such a list lies in another part, and says of the same person which of what they did there still counts. So an ending that holds for many parts names one
    list for each, and nobody who reads one of them is told how much was done in another. By itself such a list does nothing. Whoever names it vouches for it, whoever wrote it. -/
def Honoured (h : List Fact) (s : Record) (n : Name) : Prop := n ∈ s.honours ∨ ∃ d w x l m, Here h d ∧ s.body = .says (.stop w x l) ∧ d.name ∈ l ∧ d.body = .says (.stop w x m) ∧ n ∈ m
/-- Whoever made this had heard of that one, by their own word. -/
def Record.heeds (s t : Record) : Prop := t.name ∈ s.heard ∨ t.name ∈ s.honours
/-- The same record by the same person, who had heard the same, and it says nothing. -/
def Record.mum (s : Record) : Record := { s with body := .says (.heardOf 0) }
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
  /-- And a word that has no say about another word does not switch that one on or off. Otherwise one contradiction could suspend whatever anybody else had said (CHEAT-3). -/
  steady : ∀ {h s t}, s.isWord → t ≠ s → (∀ x, ¬ a.say h s t x) → (a.counts (.record s :: h) t ↔ a.counts h t)
  /-- **Whoever is let in to see something can do nothing else by that** (RIGHTS-3), neither with what they did already nor from now on. So nobody may take a permission to read for one to write. -/
  reading : ∀ {h s v}, s.body = .says v → v.shows = true → ∀ x, x.sees = false → (∀ r, a.may (.record s :: h) r x → a.may (.record s.mum :: h) r x) ∧
    ∀ w p, a.now (.record s :: h) w p x → a.now (.record s.mum :: h) w p x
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
  /-- And a word that does not count, and does not say who had heard of what, does not change how much of anybody's is kept. Otherwise whoever may do nothing could have all of Bob's work refused, by saying that there is no room for it (COST-5, GO-6). -/
  bound : ∀ {h s}, s.isWord → ¬ a.tells h s → ¬ a.counts (.record s :: h) s → ∀ w p, a.most (.record s :: h) w p = a.most h w p
  /-- **People to whom nobody else ever gave anything have nothing** (RIGHTS-2, RIGHTS-4), however many of them there are and whatever they give each other. Without this a stranger could close the accounts, or decide who gets the seat,
      and every other law would be kept. -/
  given : ∀ {h} {G : Who → Prop}, (∀ w, G w → w ∉ a.first) → (∀ s w, Here h s → Favours h s w → G w → G s.who) →
    (∀ w p x, G w → (x = .read → ¬ a.anyone p) → ¬ a.now h w p x) ∧ ∀ r x, G r.who → (x = .read → ¬ a.anyone r.part) → ¬ a.may h r x
  /-- What is open, and whom to seal to, follows from that part as well. -/
  nearby : ∀ {p h k}, Agree p h k → ∀ w, (∀ x, a.open_ h w p x ↔ a.open_ k w p x) ∧ ∀ me, a.sealsTo h me w p ↔ a.sealsTo k me w p
  /-- **Nothing is called open unless two words were said apart**, of which nobody can say which came first. Otherwise everything could always be shown as disputed, and nobody would look at it any more. -/
  apart : ∀ {h w p x}, a.open_ h w p x → ∃ s t, Here h s ∧ Here h t ∧ s ≠ t ∧ s.isWord ∧ t.isWord ∧ (s.heeds t ↔ t.heeds s)
  /-- **Nothing is sealed to somebody who may not read there now** (SECRET-26). And whoever has said nothing yet, and so never knew that somebody was out, seals to everybody who may. -/
  readers : ∀ {h me w p}, (a.sealsTo h me w p → a.now h w p .read) ∧ (a.now h w p .read → (∀ s, Here h s → s.who ≠ me) → a.sealsTo h me w p)

/-! ### What a device writes about rights -/

/-- Whatever somebody signed for this document that is here, also if this release can read nothing of it but its head. -/
def Head (h : List Fact) (r : Record) : Prop := (.record r ∈ h ∨ ∃ x l, .newer r x l ∈ h) ∧ r.doc = home
/-- One name, one record, for those as well. -/
def OneHead (h : List Fact) : Prop := (∀ r t, Head h r → Head h t → r.name = t.name → r = t) ∧ ∀ r x y l m, .newer r x l ∈ h → .newer r y m ∈ h → x = y
/-- What an act can take (`Takes`). -/
def Right.ofActs : Right → Bool | .add | .change | .erase | .recall => true | _ => false
/-- Whoever manages can give these to others. The rest a way of deciding may keep for whoever stands first, or ask more for. To let somebody look at what was deleted takes a manager who may
    themselves give that (RIGHTS-4). -/
def Right.plain : Right → Bool | .read | .add | .change | .manage | .admit => true | _ => false
/-- The same, with this said about places. -/
def Record.from_ (s : Record) (l : List Nat) : Record := { s with place := l, body := match s.body with | .says (.give w x t _) => .says (.give w x t l) | b => b }
/-- What takes a right, and nothing that does something, shows no secret. -/
theorem takes_bare {s : Record} {v : Word} {x : Right} (b : s.body = .says v) (t : v.takes = some x) : s.shown = none := by unfold Record.shown; rw [b]; cases v <;> first | rfl | cases t
/-- To speak of one's own devices takes no right. -/
theorem sways_takes {v : Word} (y : v.sways = true) : v.takes = none := by cases v <;> first | rfl | cases y
theorem from_bare {s : Record} (q : List Nat) (n : s.shown = none) : (s.from_ q).shown = none := by
  unfold Record.shown Record.from_ at *; cases e : s.body with
  | does _ => rfl
  | says v => rw [e] at n; cases v <;> first | rfl | cases n
/-- Whoever has the right `y` has `x` by that: it is the same, or both are given together, or `y` is the right to manage, where managers have every other. -/
def Deciding.Carries (a : Deciding) (y x : Right) : Prop := y = x ∨ y = .manage ∨ a.joint y x
/-- Whoever was named to follow somebody has taken over, and that counts. To be named is not to have it. -/
def Deciding.TookOver (a : Deciding) (h : List Fact) (s : Record) : Prop := ∃ t y d, a.counts h t ∧ s.body = .says (.follows y t.who d) ∧ t.body = .says (.takeOver s.name)
/-- Whose the document was at the beginning, or to whom such a person handed it, or whom such a person named to follow them, and who has taken over. -/
inductive Deciding.Heir (a : Deciding) (h : List Fact) (p : Part) : Who → Prop where
  | first (w) (is : a.owner [] p (some w)) : a.Heir h p w
  | handed (s w k l) (here : Here h s) (b : s.body = .says (.hand w k l)) (by_ : a.Heir h p s.who) : a.Heir h p w
  | followed (s w d) (here : Here h s) (b : s.body = .says (.follows .manage w d)) (by_ : a.Heir h p s.who) (took : a.TookOver h s) : a.Heir h p w
/-- If it counts, this word gives that person this right, or another that carries it. Whoever was admitted has what whoever let them in had. Only whose the document is hands it over, and whoever is named to follow somebody has something once they took over. -/
def Deciding.Brings (a : Deciding) (h : List Fact) (s : Record) (w : Who) (x : Right) : Prop := ∃ v, s.body = .says v ∧ match v with
  | .give q y _ l => (w = q ∨ y = .manage ∧ w ∈ l) ∧ a.Carries y x
  | .lend q y => w = q ∧ a.Carries y x
  | .invite _ l _ => (∃ t c k, Here h t ∧ t.who = w ∧ t.body = .says (.useOf s.name c k)) ∧ ∃ y ∈ l, a.Carries y x
  | .admit _ q => w = q
  | .hand q _ _ => w = q ∧ ∃ p, a.Heir h p s.who
  | .follows y q _ => w = q ∧ a.Carries y x ∧ a.TookOver h s
  | _ => False
/-- **They had this right once**: from the beginning, or by a word of somebody who once had it, and who once had the right to say that word, whatever became of either since. So nobody gets there by their own word, or by that of a stranger, and no group gets more than it was
    given (RIGHTS-4). Whoever manages has every right. -/
inductive Deciding.Had (a : Deciding) (h : List Fact) : Who → Right → Prop where
  | first (w x) (is : w ∈ a.first) : a.Had h w x
  | given (s w x v) (here : Here h s) (b : s.body = .says v) (is : a.Brings h s w x) (takes : ∀ y, v.takes = some y → a.Had h s.who y) (own : a.Had h s.who x) : a.Had h w x
  | manages (w x) (is : a.Had h w .manage) : a.Had h w x
/-- Nothing is there of which this would have to be so. (Lean finds that out by itself as well, and takes half a minute for it where the thing is a record.) -/
theorem none_some {α : Type} {P : α → Prop} (c : α) (e : (none : Option α) = some c) : P c := nomatch e
/-- What a manager gives. -/
theorem Deciding.Had.by_manager {a : Deciding} {h : List Fact} {s : Record} {w : Who} {x : Right} {v : Word} (here : Here h s) (b : s.body = .says v) (is : a.Brings h s w x) (takes : v.takes = some .manage) (m : a.Had h s.who .manage) : a.Had h w x :=
  .given s w x v here b is (fun y e => by rw [takes] at e; cases e; exact m) (.manages _ _ m)
/-- As a device writes it for its owner: it names what they have this right by, and all the words that it had heard, also what is refused or open (RIGHTS-38), and nobody knew its name before. -/
structure Deciding.Proper (a : Deciding) (h : List Fact) (s : Record) (x : Right) : Prop where
  here : s.doc = home
  signs : a.acts h s.who s.device
  cites : ∀ n ∈ a.cites h s.who s.part x, n ∈ s.under
  hears : ∀ t, Here h t → t.isWord → Near s.part t.part → t.name ∈ s.heard
  itself : s.name ∉ s.told
  new : ∀ r, Head h r → r.name ≠ s.name ∧ s.name ∉ r.told
/-- Nothing is open about who manages there, and it is not open whose it is. Where managers have ranks that is always so. -/
def Deciding.Undisputed (a : Deciding) (h : List Fact) (p : Part) : Prop := (∀ w, ¬ a.open_ h w p .manage) ∧ ∀ o o', a.owner h p o → a.owner h p o' → o = o'
/-- These are other managers, each once, and the place of none of them is open. -/
def Deciding.Others (a : Deciding) (h : List Fact) (p : Part) (me : Who) (D : List Who) : Prop := (me :: D).Nodup ∧ ∀ d ∈ D, a.now h d p .manage ∧ ¬ a.open_ h d p .manage
/-- As many as it takes, together with `me`. Or all who are there. -/
def Deciding.Enough (a : Deciding) (h : List Fact) (p : Part) (me : Who) (D : List Who) : Prop := a.takes ≤ D.length + 1 ∨ ∀ v, a.now h v p .manage ∨ a.open_ h v p .manage → v ∈ me :: D
/-- `D` say the same, having heard it, or say that they agree, each on the device that `on` names. They say that they had heard of all of `E` as well, whatever that is, and nobody had spoken of theirs. -/
def Agreeing (E : List Name) (D : List Who) (on : Who → Device) (s : Record) (l : List Fact) : Prop :=
  ∀ f ∈ l, ∃ t, f = .record t ∧ t.who ∈ D ∧ t.device = on t.who ∧ (t.body = .says (.agree s.name) ∨ t.body = s.body ∧ s.name ∈ t.heard) ∧ ∀ n ∈ E, n ≠ t.name ∧ n ∈ t.heard
/-- `n` is something that `r` was made under, or that this was made under, and so on. Of what can matter there. -/
inductive Leans (h : List Fact) (r : Record) : Name → Prop where
  | own (n) (m : n ∈ r.under) : Leans h r n
  | on (g n) (here : Here h g) (near : Near r.part g.part) (word : g.isWord) (more : Leans h r g.name) (m : n ∈ g.under) : Leans h r n
/-! **And what a device writes about rights has the force that it should have.** RIGHTS-8, RIGHTS-33, RIGHTS-36 and RIGHTS-38 of today, asked of whoever decides. Each law has its own name, so that one can say of
    something plainly bad that this law alone forbids it (`RanksBreak`). Without `Said`, `Able`, `Listed` and `Shared`, somebody could keep the others by letting no word count, by asking for lists that nobody can write, or by
    saying that nothing ever ends anything.

    Managers in ranks and managers who are all equal keep all nine, however many it takes and whether or not somebody owns the document. Where two dispute who manages, less is promised, and each law says what. Ranks never dispute. -/
section
variable (a : Deciding)
/-- **Whoever may do something can also show that they may**, if they write it as a device does. Who manages can be changed only by somebody whose own place is not open. (What has to show a secret counts only if that is theirs, and this says nothing of it: `Record.shown`.) -/
def Deciding.Cited : Prop := ∀ {h r x}, Timely h → a.now h r.who r.part x → (x = .manage → ¬ a.open_ h r.who r.part .manage) → a.Proper h r x → r.shown = none → a.may h r x
/-- **Whoever may say something can say it so that it counts**, if they say it as they should, and from where they stand (`q`). -/
def Deciding.Said : Prop := ∀ {h s v x}, Timely h → s.body = .says v → v.takes = some x → x ≠ .settle → (∀ w y, ((∃ t q, v = .give w y t q) ∨ ∃ l, v = .stop w y l) → y.plain = true) →
  a.now h s.who s.part x → (x = .manage → ¬ a.open_ h s.who s.part .manage) → a.Proper h s x → ∃ q, a.counts (.record (s.from_ q) :: h) (s.from_ q)
/-- `k` is `h`, after some who manage and had no device left that is theirs began again with their recovery secret, one after another. -/
inductive Deciding.Again (a : Deciding) (p : Part) (h : List Fact) : List Fact → Prop where
  | self : a.Again p h h
  | more (k b z l) (rest : a.Again p h k) (is : a.now k b.who p .manage) (none_ : ∀ d, ¬ a.acts k b.who d) (home_ : b.doc = home) (says : b.body = .says (.begin_ z l)) : a.Again p h (.record b :: k)
/-- **There is somebody who can put anybody else out, and let anybody in**, however often they were put out before (RIGHTS-14, RIGHTS-36), and however much is open besides. It may take others who say the same. Nobody puts out whom the document belongs
    to. And whoever was ever let in to manage, by somebody who could, may have every other right by that, also for what they did meanwhile. So for them it is the right to manage that has to be ended. Whoever is let in is there for certain then.

    If the place of everybody who manages is open, there is nobody who can do this. **And if a thief and Alice have shut out each other's devices, she has none for the moment.** Then she begins again first, with her recovery secret (`Again`). -/
def Deciding.Able : Prop := ∀ h₀ p (E : List Name), Timely h₀ → ∃ h, a.Again p h₀ h ∧ ∃ me, a.now h me p .manage ∧ (∃ d, a.acts h me d) ∧ ((∀ v, a.now h v p .manage → a.open_ h v p .manage) ∨ ¬ a.open_ h me p .manage ∧
  ∀ s w x D on, s.who = me → s.part = a.saidIn p x → w ∉ me :: D → x.plain = true → a.Proper h s .manage → a.Others h p me D → (x = .manage → a.Enough h p me D) → (∀ d ∈ D, a.acts h d (on d)) →
    (∀ ns, s.body = .says (.stop w x ns) → ¬ a.owner h p (some w) → (x = .manage ∨ ¬ a.Had h w .manage) →
      ∃ q l, Agreeing E D on (s.from_ q) l ∧ a.ends (l ++ .record (s.from_ q) :: h) (s.from_ q) w p x) ∧
    ∀ t q', s.body = .says (.give w x t q') → (x = .manage ∨ ∃ d, a.acts h w d) → ∃ q l, Agreeing E D on (s.from_ q) l ∧ a.now (l ++ .record (s.from_ q) :: h) w p x ∧ ¬ a.open_ (l ++ .record (s.from_ q) :: h) w p x)
/-- What an ending has to honour can be written down. -/
def Deciding.Listed : Prop := ∀ h w p x, ∃ l : List Name, ∀ n, n ∈ l ↔ a.due h w p x n
/-- Nothing here of that name is theirs, or no ending of theirs that counts had refused it. So to list it brings nothing back. -/
def Deciding.Harmless (h : List Fact) (w : Who) (p : Part) (x : Right) (n : Name) : Prop := (∀ r, Head h r → r.name = n → r.who ≠ w) ∨ ∀ d y m, a.counts h d → d.part = p → d.body = .says (.stop w y m) → a.joint x y → n ∈ m
/-- It was made under a loan of this right by them, or under something that was. -/
def Deciding.Lent (h : List Fact) (w : Who) (p : Part) (x : Right) (r : Record) : Prop := ∃ g v z, Here h g ∧ g.who = w ∧ g.part = p ∧ g.body = .says (.lend v z) ∧ a.joint x z ∧ Leans h r g.name
/-- **An ending that lists just what is due takes nothing that is here, and brings nothing back** (RIGHTS-8): acts, words, and what a newer release wrote. Whoever made it had heard everything, and if it ends that somebody manages, nothing about that is
    open. If it holds for more parts than its own, then in each of these in which this person did something, or an agent for them, there is a list of it, which is due as well. (Whoever wrote it had heard all that is said about devices, and who had let this person in there.)

    **Of what anybody else did nothing changes, whether it is here or turns up later** (RIGHTS-24). Carol was away for three weeks, and has not heard that Alice put Dave out. Her edits are as good as before.

    What somebody lent falls with their own right, because it was theirs (RIGHTS-18). What was done under such a loan stays if it is listed. And what turns up later was not listed, so it does not count by this. The list may hold more that no ending had refused:
    whoever stands in front of this way of deciding may know that somebody has a right of which this one knows nothing (`Harmless`). If still more is listed, a removal that had been refused can count again, and take what others did. That is somebody's choice, and no promise is made. An invitation of theirs
    that gives this right to somebody is due like an act of theirs (`Record.also`). -/
def Deciding.Spared : Prop := ∀ {h w p x s l}, Timely h → OneHead h → s.body = .says (.stop w x l) → s.part = p → a.saidIn p x = p → a.Proper h s .manage → (x = .manage → a.Undisputed h p) → (∀ n, a.due h w p x n → n ∈ l) → (∀ n ∈ l, a.due h w p x n ∨ a.Harmless h w p x n) →
  (∀ r, Head h r → r.who = w → r.part ≠ p → a.saidIn r.part x = p → (∃ y, a.may h r y) ∨ r.run ≠ none → ∃ d m, Here h d ∧ a.acts h d.who d.device ∧ (∀ t v, Here h t → t.body = .says v → v.sways = true ∨ (∃ u, v = .admit u w) → Near d.part t.part → t.name ∈ d.heard) ∧ d.part = r.part ∧ d.body = .says (.stop w x m) ∧ (a.may h r x → r.name ∈ m) ∧ a.due h w p x d.name) →
  (∀ r y, (r.who = w → Here h r ∧ (¬ r.isWord ∧ y.ofActs = true ∨ r.also y) ∨ (∃ m, .newer r y m ∈ h) ∧ r.doc = home ∧ .record r ∉ h) → (a.Lent h w p x r → r.name ∈ l) → (a.may (.record s :: h) r y ↔ a.may h r y)) ∧
  (∀ r y, ¬ r.isWord → (∀ t, Head h t → t.name ≠ r.name) → (r.name ∈ l → a.due h w p x r.name) → a.may (.record s :: h) r y → a.may h r y) ∧
  ∀ r, Here h r → (∀ v y, r.who = w → r.part = p → a.joint x y → r.body ≠ .says (.lend v y)) → (a.Lent h w p x r → r.name ∈ l) → (a.counts (.record s :: h) r ↔ a.counts h r)
/-- A permission for this right, or another word that gives it to them: a handing over, an entry, a loan, or that they are named to follow somebody. -/
def Deciding.Restores (h : List Fact) (g : Record) (w : Who) (x : Right) : Prop := (∃ y t q, a.joint x y ∧ g.body = .says (.give w y t q)) ∨ (∀ v y t q, g.body ≠ .says (.give v y t q)) ∧ a.Brings h g w x
/-- **Somebody's place rests on this word** (RIGHTS-37): they took over because of this naming. Or it is the list of what stays of whoever handed their place on, and the handing over names it. Alice's father named her, and died, and she throws out all that he ever did. The naming stays, or he would stand first again. -/
def Deciding.Bears (a : Deciding) (h : List Fact) (r : Record) : Prop := ∃ t, a.counts h t ∧ (t.body = .says (.takeOver r.name) ∨ ∃ x k l m, t.body = .says (.hand x k l) ∧ r.name ∈ l ∧ t.who = r.who ∧ r.body = .says (.stop r.who .manage m))
/-- **An ending holds against all that it does not honour**, until a word that gives them this again names it, and counts (RIGHTS-33). What it threw out can count again without that, by a word that takes it back (`Word.takeBack`), and its person stays out. What somebody signs for themselves, or who may not, changes nothing about that. **Only what it honours is safe**, and not what whoever
    made it had merely heard of. Otherwise nobody could throw out all that somebody did. And nobody is told any longer that this is undecided. -/
def Deciding.Held : Prop := ∀ {h w p x s l}, s.body = .says (.stop w x l) → a.ends h s w p x → (∀ g, a.counts h g → a.Restores h g w x → s.name ∉ g.heard) →
  ¬ a.now h w p x ∧ ¬ a.open_ h w p x ∧ ∀ r, r.who = w → r.part = p → ¬ Honoured h s r.name → (∀ t l, a.counts h t → t.body = .says (.takeBack s.name l) → r.name ∉ l) → ¬ a.Bears h r → ¬ a.may h r x
/-- What is said to be ended together is. -/
def Deciding.Shared : Prop := ∀ {x y}, a.joint x y → ∀ h s w p, a.ends h s w p x ↔ a.ends h s w p y
/-- **Whoever is let in again joins as things stand.** A new permission brings back nothing that it does not openly take in, and nothing that does not name it (RIGHTS-36). If it is one to manage and takes in something, or if it takes in words,
    others may have their rights by these. -/
def Deciding.Joins : Prop := ∀ {h w x s t q}, Timely h → s.body = .says (.give w x t q) → a.Proper h s .manage → (x = .manage → a.Undisputed h s.part) → t = [] ∨ ¬ a.joint x .manage ∧ (∀ m, Here h m → m.name ∈ t → ¬ m.isWord) → ∀ r y, s.name ∉ r.told → r.name ∉ t → (a.may (.record s :: h) r y ↔ a.may h r y)
/-- **Whoever ends a right, or gives one, need not have heard everything.** `Spared` and `Joins` are for whoever had. Alice has been on a train. She ends that Bob adds things, and lists all of his that she knows. Meanwhile Carol let Eve in to read, and
    Alice had not heard of that. What she lists stays all the same: an ending takes only what that person did there under this right and what it does not list. And what rests on something that this person said. In the same way a permission that takes in no words brings back only
    what it openly takes in or what names it. (Of every word that it lists it says that it had heard of it.) This compares the word with the same record if it said nothing, because it also tells who had heard of what (`mum`). It is for every right but to manage and to let people in. Who has these can change much by one word. -/
def Deciding.Narrow : Prop := ∀ {h s w x}, ¬ a.joint x .manage → ¬ a.joint x .admit →
  (∀ {l}, s.body = .says (.stop w x l) → (∀ m, Here h m → m.isWord → m.name ∈ l → m.name ∈ s.heard) → ∀ r y, (r.who = w → r.part = s.part → a.joint x y → r.name ∈ l) → (∀ g, Here h g → g.who = w → ¬ Leans (.record s.mum :: h) r g.name) → a.may (.record s.mum :: h) r y → a.may (.record s :: h) r y) ∧
  ∀ {t q}, s.body = .says (.give w x t q) → (∀ m, Here h m → m.name ∈ t → ¬ m.isWord) → (∀ r, Head h r → r.name ≠ s.name ∧ s.name ∉ r.told) → ∀ r y, s.name ∉ r.told → r.name ∉ t → (a.may (.record s :: h) r y ↔ a.may (.record s.mum :: h) r y)
end
structure Deciding.Writes (a : Deciding) : Prop where
  cited : a.Cited
  said : a.Said
  able : a.Able
  listed : a.Listed
  spared : a.Spared
  held : a.Held
  shared : a.Shared
  joins : a.Joins
  narrow : a.Narrow

/-! ### And what it says of itself is so

    The laws above speak of what counts. A way of deciding also says which word has a say, which act is testimony, how much room there is, and that something is shut out. **The lines of the first layer promise only as much as these answers
    leave.** Whoever says that every word has a say about everybody, or that every act is testimony, keeps all of them and promises nothing. So these laws are for whoever adds a way of deciding, as well. Each was once kept out by none of the
    others (`Breaks30`). -/

/-- **All that `r` was made under is here, and all that this was made under, and so on.** So nothing that it rests on is still on its way. `T` says which words are asked: those that are here, or only those that count. -/
inductive Rooted (T : Record → Prop) : Record → Prop where
  | mk (r) (found : Name → Record) (here : ∀ n ∈ r.under, T (found n) ∧ Near r.part (found n).part ∧ (found n).isWord ∧ (found n).name = n) (rest : ∀ n ∈ r.under, Rooted T (found n)) : Rooted T r
theorem rooted_up {T U : Record → Prop} {r : Record} (up : ∀ g, T g → Near r.part g.part → g.isWord → U g) (x : Rooted T r) : Rooted U r := by
  induction x with
  | mk r found here rest ih =>
    refine .mk r found (fun n m => ⟨up _ (here n m).1 (here n m).2.1 (here n m).2.2.1, (here n m).2⟩) fun n m => ih n m fun g t near w => up g t ?_ w
    -- What is near to something near is near.
    rcases (here n m).2.1 with e | e
    · rw [e] at near; exact near
    · rw [e] at near; exact .inr (near.elim id id)
theorem leans_none {h : List Fact} {r : Record} (u : r.under = []) {n} (l : Leans h r n) : False := by
  induction l with
  | own _ m => rw [u] at m; cases m
  | on _ _ _ _ _ _ _ ih => exact ih
theorem rooted_near {h k : List Fact} {r : Record} (g : Agree r.part h k) : Rooted (Here h) r ↔ Rooted (Here k) r :=
  ⟨rooted_up fun t here near _ => ⟨(g (.record t) ⟨here.2, near⟩).mp here.1, here.2⟩, rooted_up fun t here near _ => ⟨(g (.record t) ⟨here.2, near⟩).mpr here.1, here.2⟩⟩
/-- One more record that `r` does not rest on brings nothing that it had waited for. -/
theorem rooted_past {h : List Fact} {s r : Record} (no : s.isWord → ¬ Leans (.record s :: h) r s.name) : Rooted (Here (.record s :: h)) r ↔ Rooted (Here h) r := by
  refine ⟨fun x => ?_, rooted_up fun g here _ _ => ⟨.tail _ here.1, here.2⟩⟩
  have go : ∀ {q}, Rooted (Here (.record s :: h)) q → (q = r ∨ Here (.record s :: h) q ∧ Near r.part q.part ∧ q.isWord ∧ Leans (.record s :: h) r q.name) → Rooted (Here h) q := fun {q} x => by
    induction x with
    | mk q found here rest ih =>
      intro i
      have lean : ∀ n ∈ q.under, Leans (.record s :: h) r n := fun n m => i.elim (fun e => .own n (e ▸ m)) fun ⟨a, b, c, d⟩ => .on q n a b c d m
      have near : ∀ n ∈ q.under, Near r.part (found n).part := fun n m => by
        rcases i with e | ⟨_, b, _⟩
        · exact e ▸ (here n m).2.1
        · rcases (here n m).2.1 with e | e
          · rw [e]; exact b
          · exact .inr e
      refine .mk q found (fun n m => ⟨⟨(List.mem_cons.mp (here n m).1.1).resolve_left fun e => ?_, (here n m).1.2⟩, (here n m).2⟩) fun n m => ih n m (.inr ⟨(here n m).1, near n m, (here n m).2.2.1, by rw [(here n m).2.2.2]; exact lean n m⟩)
      have e : found n = s := by cases e; rfl
      have name : n = s.name := by rw [← (here n m).2.2.2, e]
      exact no (e ▸ (here n m).2.2.1) (name ▸ lean n m)
  exact go x (.inl rfl)
/-- It is about rights at all, and not about how things stand, nor about whose device something is. What follows from that last one is said in `Deciding.Frank.about`. -/
def Word.rules : Word → Bool
  | .declare .. | .terms .. | .duty .. | .freed _ | .relay _ | .point _ | .settle .. | .keep _ | .close .. | .reopen _ | .prefer _ | .award .. | .lapse _ | .final _ | .shown .. | .letGo _ | .today _ | .heardOf _ | .account ..
  | .dropping _ | .objects _ | .raise .. | .letIn .. | .shut .. | .leave .. | .begin_ .. | .renew .. => false
  | _ => true
/-- **What a word about rights may be about, to have a say about `w`**: a right of theirs, or who manages, because whatever anybody was given rests on that. What the words of other layers may do is for these. -/
def Deciding.Aims (a : Deciding) (w : Who) : Word → Prop
  | .give q y _ _ | .stop q y _ | .lend q y => q = w ∨ y = .manage ∨ a.joint y .manage
  | v => v.rules = true
/-- It gives this person this right by itself, or ends it. -/
def Word.over : Word → Who → Right → Prop | .give q y _ _, w, x | .stop q y _, w, x | .lend q y, w, x => q = w ∧ y = x | _, _, _ => False
/-- It is here, it is about rights, and whoever made it began the document or was once let in to manage, by somebody who could do that. -/
def Deciding.Moves (a : Deciding) (h : List Fact) (s : Record) : Prop := Here h s ∧ (∃ v, s.body = .says v ∧ v.rules = true) ∧ a.Had h s.who .manage
/-- They take over from somebody who could have a say and had named them, or somebody confirms that. -/
def Deciding.Succeeds (a : Deciding) (h : List Fact) (s : Record) : Prop := ∃ t y w d, a.Moves h t ∧ t.body = .says (.follows y w d) ∧ (s.body = .says (.takeOver t.name) ∨ ∃ v, Here h v ∧ v.body = .says (.takeOver t.name) ∧ s.body = .says (.agree v.name))
/-- It neither ends that somebody manages, nor hands anything over, nor says whose device something is, or is no longer. -/
def Record.mild (s : Record) : Prop := ∀ v, s.body = .says v → match v with | .stop _ .manage _ | .hand .. => False | v => v.sways = false
/-- **They said themselves that they go**: that they leave, or that somebody else has their place from now on. Nobody spoke against them, and yet they need not be there any more, nor whom they let in, if they did not say that these stay. -/
def Went (h : List Fact) (w : Who) : Prop := ∃ s, Here h s ∧ s.who = w ∧ ((∃ k b, s.body = .says (.leave k b)) ∨ ∃ x k l, s.body = .says (.hand x k l))
/-- **Somebody who could have a say has said that they are out**, or two such people have signed the same list of managers, and they are not on it. Or they went themselves (`Went`). -/
def Deciding.Against (a : Deciding) (h : List Fact) (w : Who) : Prop := (∃ s y l, a.Moves h s ∧ a.joint .manage y ∧ s.body = .says (.stop w y l)) ∨
  (∃ s t q q' m m' l, a.Moves h s ∧ a.Moves h t ∧ s.who ≠ t.who ∧ s.body = .says (.give q .manage m l) ∧ t.body = .says (.give q' .manage m' l) ∧ l ≠ [] ∧ w ∉ l) ∨ Went h w
/-- **Nobody ever spoke against them, nor against whoever let them in, and none of these went**, and so on up to those with whom the document began. They were let in by as many as it takes, the last of whom had heard the others, by words that count. Each of these had heard by what they
    are there themselves. That is what stands second here. -/
inductive Deciding.Unopposed (a : Deciding) (h : List Fact) (p : Part) : Who → Option Record → Prop where
  | first (w) (is : a.now [] w p .manage) (no : ¬ a.Against h w) : a.Unopposed h p w none
  | given (g l w) (by_ : Record → Option Record) (each : ∀ s ∈ g :: l, a.counts h s ∧ s.part = a.saidIn p .manage ∧ ∃ t, s.body = .says (.give w .manage t [])) (many : a.takes ≤ l.length + 1) (nd : ((g :: l).map (·.who)).Nodup)
      (heard : ∀ s ∈ l, g.heeds s) (knew : ∀ s ∈ g :: l, ∀ b, by_ s = some b → s.heeds b) (so : ∀ s ∈ g :: l, a.Unopposed h p s.who (by_ s)) (no : ¬ a.Against h w) : a.Unopposed h p w (some g)
/-- The same record, if its maker had heard of that one as well. -/
def Record.hearing (r s : Record) : Record := { r with heard := s.name :: r.heard }
/-- Of two words that are here its maker had heard of one, and not of the other. -/
def Tells (h : List Fact) (x : Record) : Prop := ∃ s t, Here h s ∧ Here h t ∧ s.isWord ∧ t.isWord ∧ x.heeds s ∧ ¬ x.heeds t
/-- **`s` can have a say about `r`**: it is about whoever made `r`, or about somebody on whose word that rests, or about who manages. Or `r` rests on it, or it is testimony itself. **One thing more:** somebody who manages can say which of two people an invitation was for, and can withdraw it. So whether somebody who once managed may let people in
    can matter to whoever came in by one. -/
def Deciding.Touches (a : Deciding) (h : List Fact) (s r : Record) : Prop :=
  (∃ v, s.body = .says v ∧ (a.Aims r.who v ∨ (∃ t, Here h t ∧ t.isWord ∧ Leans (.record s :: h) r t.name ∧ a.Aims t.who v) ∨ ∃ q y, v.over q y ∧ a.joint y .admit ∧ a.Had h q .manage)) ∨ Leans (.record s :: h) r s.name ∨ Tells h s
/-- The same, without asking what anybody ever was. `h` is all that is here. -/
def Deciding.Could (a : Deciding) (h : List Fact) (s r : Record) : Prop :=
  (∃ v, s.body = .says v ∧ (a.Aims r.who v ∨ (∃ t, Here h t ∧ t.isWord ∧ Leans h r t.name ∧ a.Aims t.who v) ∨ ∃ q y, v.over q y ∧ a.joint y .admit)) ∨ Leans h r s.name ∨ Tells h s
/-- What a word about somebody's own devices can have a say about. -/
def Deciding.Reaches (a : Deciding) (h : List Fact) (s r : Record) : Prop := (∃ v, s.body = .says v ∧ v.sways = true) ∧ (r.who = s.who ∨ ∃ t, Head (.record s :: h) t ∧ t.who = s.who ∧ ((∃ x l, .newer t x l ∈ h) ∨ a.Could (.record s :: h) t r))
structure Deciding.Frank (a : Deciding) : Prop where
  /-- **Everybody has at least the room that they had at the beginning**, whatever is said, and that is more than none. A word can only add to it. Otherwise somebody who may do nothing could have the work of others refused, by a word that changes something else: that a phone is theirs, or that somebody has gone. -/
  floor : ∀ {h w p}, 0 < a.most [] w p ∧ a.most [] w p ≤ a.most h w p
  /-- No act changes how much of anybody's is kept, unless it is testimony, and that decides who could say so. A word does so only if it says just that of this very person, and then there is more, never less. Or if it gives them something, and then there is more as well. Or if somebody has said how much of theirs is kept, and
      this word decides whether whoever said so may. So nobody can have Bob's work refused by saying that there is less room for it than there was. -/
  measured : ∀ {h x w p}, a.most (.record x :: h) w p ≠ a.most h w p → (∃ v, x.body = .says v ∧ ((∃ n, v = .raise w n) ∨ v.gives w) ∧ a.most h w p < a.most (.record x :: h) w p) ∨
    (∃ s n, Here h s ∧ s.body = .says (.raise w n) ∧ (x.isWord ∧ a.say h x s .manage ∨ a.tells h x)) ∨ ∃ v, x.body = .says v ∧ v.sways = true
  /-- **Nobody could ever have done less because of an ending.** What somebody did while they might uses up their room also after they were put out, and goes on using it up. Otherwise a removal could make room for something of theirs that had been refused. -/
  before : ∀ {h s r w x l}, s.body = .says (.stop w x l) → (a.once (.record s :: h) r ↔ a.once h r)
  /-- An act is testimony only if two words were said of which its maker had heard one and not the other. Otherwise anybody's letter could be said to matter to everybody's rights, and `GO_1` would promise nothing. **And only if they did it themselves.** What an agent does for them is done under their rights, and decides nothing about anybody's (RIGHTS-18). Otherwise a bot that may only add things says "milk", and by
      that who of two managers was first. -/
  testimony : ∀ {h x}, ¬ x.isWord → a.tells h x → Tells h x ∧ x.run = none
  /-- And whoever tells something that way once managed, or somebody who did names that very record. Otherwise a word that does not count could still give somebody a right, or take one from them: `idle` leaves out what tells something. -/
  stranger : ∀ {h x}, a.tells h x → a.Had h x.who .manage ∨ ∃ n, a.Moves h n ∧ x.name ∈ n.told
  /-- A word has a say about somebody only if it is about them, or about somebody on whose word what they did rests, or about who manages, or if what they did rests on it, or if it is testimony itself (`Deciding.Touches`). So no award, no closing and nobody else's permission has one. **And a word that says whose device something is has one only about what
      that very person did, or what something can matter to that they had signed there.** So if Alice shuts out her phone, whoever does not live by a word of hers notices nothing. -/
  about : ∀ {h s r x}, s.isWord → a.say h s r x → a.Touches h s r ∨ a.Reaches h s r
  /-- **What somebody may do they have from the beginning, or from a word that gives them that right, by somebody who once had the right to say it.** So whoever was let in to add things cannot erase what others wrote, also not by signing that they may. -/
  source : ∀ {h}, (∀ {w p x}, a.now h w p x → a.Had h w x ∨ x = .read ∧ a.anyone p) ∧ ∀ {r x}, a.may h r x → a.Had h r.who x ∨ x = .read ∧ a.anyone r.part
  /-- **What has not come yet is no ground.** If somebody is said to have no right, all that the record rests on is here, or somebody ended something that has a say about it. -/
  patient : ∀ {h r x}, x.plain = true → a.out h r x → Rooted (Here h) r ∨ ∃ s w y l, Here h s ∧ s.body = .says (.stop w y l) ∧ a.say h s r x
  /-- **And an ending is one.** Whoever was put out, and signs under what they once had, on a device of theirs, is told that they may not, and not that something is on its way. -/
  over : ∀ {h s r x}, a.acts h r.who r.device → a.ends h s r.who r.part x → ¬ Honoured h s r.name → ¬ a.may h r x → Rooted (a.counts h) r →
    (r.under = [] ∨ ∃ g t l, a.counts h g ∧ g.part = s.part ∧ g.name ∈ r.under ∧ g.body = .says (.give r.who x t l)) → a.out h r x
  /-- Somebody can manage, and has a device to do it with, if need be once they have begun again. Otherwise nothing is sealed to anybody, and no word about rights is ever said as it should be. -/
  housed : ∀ h₀, Timely h₀ → ∃ h, a.Again everywhere h₀ h ∧ ∃ w d, a.now h w everywhere .manage ∧ a.acts h w d
  /-- Nobody else says whose device something is, but by a word that counts and that gives this person something, such as letting them in. -/
  mine : ∀ {h s w d}, s.who ≠ w → ¬ (a.acts (.record s :: h) w d ↔ a.acts h w d) → a.counts (.record s :: h) s ∧ Favours (.record s :: h) s w
  /-- Whose the document is has an answer, and that follows from that part as well. **It is nobody's but theirs whose it was at the beginning, or to whom such a person handed it.** Otherwise somebody could be let in, and from then on it is theirs, and nobody can put them out. -/
  whose : (∀ {p h k}, Agree p h k → ∀ o, a.owner h p o ↔ a.owner k p o) ∧ (∀ h p, Timely h → ∃ o, a.owner h p o) ∧ ∀ {h p w}, a.owner h p (some w) → a.Heir h p w
  /-- **If something is open about who manages, or whose the document is, two words were said apart, each by somebody who could have a say in that.** Otherwise a stranger could sign two words and nobody could be put out any more, because less is promised where something is open. -/
  cause : ∀ {h p}, (∃ w, a.open_ h w p .manage) ∨ (∃ o o', a.owner h p o ∧ a.owner h p o' ∧ o ≠ o') → ∃ s t, a.Moves h s ∧ a.Moves h t ∧ s ≠ t ∧ (s.heeds t ↔ t.heeds s)
  /-- **And most of the time nothing is.** One word by somebody who had heard everything opens nothing, whatever it says. Two that were said apart open nothing either where one manager is enough, unless one of them ends that somebody manages, or hands the
      document over. So a document cannot be frozen by people who only let others in, or type. (To say that a device is one's own can make evidence of what it had signed before, or to say that it is out can take away what had ended a quarrel. And to take over speaks for whoever named one. These are left out.) -/
  calm : ∀ {h p}, Timely h → a.Undisputed h p → (∀ s x, a.Proper h s x → (∀ v, s.body = .says v → v.sways = false) → ¬ a.Succeeds h s → a.Undisputed (.record s :: h) p) ∧
    ∀ s t x y, a.takes ≤ 1 → a.Proper h s x → a.Proper h t y → s.name ∉ t.told → t.name ∉ s.told → s.mild → t.mild → ¬ a.Succeeds h s → ¬ a.Succeeds h t → a.Undisputed (.record t :: .record s :: h) p
  /-- **A dispute is shown.** Nothing was open. Then two who manage each said that the other is out, and neither had heard of the other's word. Each of the two words alone would have done it. So nobody can say who was first, and the places of both are open.
      Otherwise an application would show two managers, or one, as if nothing had happened, and nobody would know that somebody has to decide. -/
  shown : ∀ {h s t p l m}, Timely h → a.Undisputed h p → s.who ≠ t.who → s.body = .says (.stop t.who .manage l) → t.body = .says (.stop s.who .manage m) → s.part = a.saidIn p .manage → t.part = a.saidIn p .manage →
    a.Proper h s .manage → a.Proper h t .manage → s.name ∉ t.told → t.name ∉ s.told → a.ends (.record s :: h) s t.who p .manage → a.ends (.record t :: h) t s.who p .manage →
    a.open_ (.record t :: .record s :: h) s.who p .manage ∧ a.open_ (.record t :: .record s :: h) t.who p .manage
  /-- **And whatever else depends on which of two endings came first is shown as well**, also where it takes several. Alice and Bob have put Carol out. Carol and Dave, who had not heard of that, have put Alice out. So one says that somebody is out, and another
      that somebody else is. Take each of the two orders by itself: the second one had heard of the first. If somebody manages in the one case and not in the other, their place is open. (An owner is believed about what came first. So it is asked where neither
      of the two is that.) Where managers have ranks it makes no difference which came first. -/
  turns : ∀ {h s t p q u l m v}, Timely h → a.Undisputed h p → s.body = .says (.stop q .manage l) → t.body = .says (.stop u .manage m) → q ≠ u → s.part = a.saidIn p .manage → t.part = a.saidIn p .manage →
    a.Proper h s .manage → a.Proper h t .manage → s.name ∉ t.told → t.name ∉ s.told → s.name ≠ t.name → ¬ a.owner h p (some s.who) → ¬ a.owner h p (some t.who) →
    ¬ (a.now (.record (t.hearing s) :: .record s :: h) v p .manage ↔ a.now (.record (s.hearing t) :: .record t :: h) v p .manage) → a.open_ (.record t :: .record s :: h) v p .manage
  /-- **Whoever nobody ever spoke against is there for certain**, whatever others dispute among themselves. Otherwise the first two words that cross could leave everybody's place open for ever, and then nobody could be put out or let in any more, because `Able` asks for
      somebody whose place is certain. So as long as nobody has spoken against Carol, there is somebody who can end the quarrel of Alice and Bob. -/
  certain : ∀ {h p w o}, Timely h → a.Unopposed h p w o → a.now h w p .manage ∧ ¬ a.open_ h w p .manage
  /-- **And there is always a way out.** Those who manage, or whose place is open, say of each other that they stay, having heard of whatever they should have heard of (`E`), each on the device that `on` names. After that it is open no longer who manages. So a document is stuck only as long as one of them does not want to go
      on with the others, or cannot be found. -/
  mends : ∀ {h p} (on : Who → Device) (E : List Name), Timely h → (∀ w, a.now h w p .manage ∨ a.open_ h w p .manage → a.acts h w (on w)) →
    ∃ l : List Record, (∀ s ∈ l, s.doc = home ∧ (∀ n ∈ E, n ≠ s.name ∧ n ∈ s.heard) ∧ s.device = on s.who ∧ (a.now h s.who p .manage ∨ a.open_ h s.who p .manage) ∧ ∃ v, s.body = .says (.give v .manage [] [])) ∧ ∀ w, ¬ a.open_ (l.map .record ++ h) w p .manage
/-- **This device came to be theirs once**, whatever became of it: the beginning names it (`named`), or it was let in **on a device that had already come like this**, or somebody began again on it **with a secret that is known to be theirs** (`code`). By an invitation somebody comes in who was nobody until then, and the first
    device of somebody is known by their name. -/
inductive Came (named : Who → Device → Prop) (code : List Fact → Who → Key → Prop) (h : List Fact) (w : Who) : Device → Prop where
  | first (d) (is : named w d) : Came named code h w d
  | letIn (s d k) (here : At h everywhere s) (by_ : s.who = w) (on_ : Came named code h w s.device) (b : s.body = .says (.letIn d k)) : Came named code h w d
  | again (s z l) (here : At h everywhere s) (by_ : s.who = w) (b : s.body = .says (.begin_ z l)) (secret : code h w z) : Came named code h w s.device
/-- **An agent did this for them, or a helper**, and says so (`Record.run`). It was let in for that, on a device of whoever it works for. An agent does things, and says nothing about anybody's rights. -/
def Helps (named : Who → Device → Prop) (code : List Fact → Who → Key → Prop) (h : List Fact) (r : Record) (x : Right) : Prop := (r.run ≠ none ∧ ¬ r.isWord) ∧
  ∃ t k l, Here h t ∧ Near r.part t.part ∧ t.who = r.who ∧ Came named code h r.who t.device ∧ t.body = .says (.letIn r.device k (some l)) ∧ (x.ofActs = true → x ∈ l)
/-- **Nobody does anything in somebody else's name.** A record says for whom it was signed, and by which device, and only the second is certain. If a device never came to be somebody's (`Came`), nothing that it signs for them is allowed but what an agent of theirs does that was let in for it (`Helps`), and no word that it signs for them counts, unless a word that counts openly takes that in. And whatever says that no agent made it was signed on a device of theirs, if its maker could once do that (`once`). A word that does not count puts no device in or out. And as long
    as somebody says nothing about their devices, on one that came to be theirs, the first one is theirs. **Ranks and equals by themselves do not keep this law** (`nobody_asks_whose_device`): Mallory writes "Alice" into what he signs, and is Alice. With `devices` in front of them they do, and keep all the others (`both_with_devices`). Without that, whatever is promised of somebody is
    promised of the name that a record states. -/
def Deciding.Owned (a : Deciding) (named : Who → Device → Prop) (code : List Fact → Who → Key → Prop) : Prop :=
  (∀ {h w d}, a.acts h w d → Came named code h w d) ∧
  (∀ {h r x}, a.may h r x → Came named code (.record r :: h) r.who r.device ∨ Helps named code h r x ∨ ∃ s w y t l, a.counts h s ∧ s.body = .says (.give w y t l) ∧ r.name ∈ t) ∧
  (∀ {h s}, a.counts h s → Came named code h s.who s.device ∨ ∃ g w y t l, a.counts h g ∧ g.body = .says (.give w y t l) ∧ s.name ∈ t) ∧
  (∀ {h r}, Here h r → r.run = none → a.once h r → Came named code h r.who r.device) ∧
  (∀ {h s w d}, s.isWord → ¬ a.counts (.record s :: h) s → (a.acts (.record s :: h) w d ↔ a.acts h w d)) ∧
  ∀ {h w d}, named w d → (∀ s v, Here h s → s.who = w → Came named code h w s.device → s.body = .says v → v.sways = false) → a.acts h w d

/-! ### What a step in front may ask of the way of deciding behind it

    Something can stand in front of any way of deciding, and gives a way of deciding again. If it keeps all the laws that the one behind it keeps, for whatever stands there, several of them can stand in a row. Besides the laws above they ask these two things of each other, and hand them on. -/

/-- **What is settled rests on nothing but words that are for good.** The laws `settled` and `dropped` say that nothing that arrives later turns it. But a step in front can put something aside that was here: Alice shuts out her stolen phone, and what was said on it is no evidence any more. If a settling had rested on that, it would fall. So whoever says the
    same as somebody who settles signs the same word, and does not only agree. -/
def Deciding.Lasting (a : Deciding) : Prop := ∀ {h k s}, (∃ q l, s.body = .says (.settle q l)) ∨ (∃ n, s.body = .says (.letGo n)) → a.counts h s → (∀ t v, Here h t → t.body = .says v → v.lasts = true → Here k t) → a.counts k s
/-- Whose device something is, and whether it still is, is asked in front, and nowhere else. Such a word always counts behind. -/
def Deciding.Free (a : Deciding) : Prop := ∀ {h s v}, Here h s → s.body = .says v → v.sways = true → a.counts h s
/-- **What a step in front asks of whatever stands behind it.** `acts`: behind the step that asks for devices, every device is anybody's, because whatever was signed for somebody else never gets there. So that step stands in front of all others. -/
structure Deciding.Inner (a : Deciding) : Prop where
  lawful : a.Lawful
  frank : a.Frank
  writes : a.Writes
  lasting : a.Lasting
  free : a.Free
  acts : ∀ h w d, a.acts h w d
  /-- A right by which somebody does something is given and ended in the part where they do it. -/
  place : ∀ {p x}, x.ofActs = true → a.saidIn p x = p
  /-- **Behind, a word about devices does nothing**, if whoever said it had heard all that is said there. So whatever follows from it follows from what stops being evidence, and from nothing else. -/
  silent : ∀ {h s v}, s.body = .says v → v.sways = true → (∀ t, Here h t → t.isWord → Near s.part t.part → t.name ∈ s.heard) → (∀ r, Head h r → r.name ≠ s.name ∧ s.name ∉ r.told) →
    (∀ r x, a.may (.record s :: h) r x ↔ a.may h r x) ∧ ∀ w p x, a.now (.record s :: h) w p x ↔ a.now h w p x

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
/-- This word ends somebody's reading here, or their looking at what was deleted, or that of a device, or of whoever has an old key. **Or it ends that they manage**: where all managers are equal, whoever no longer manages may no longer read
    either, unless somebody gave them that right by itself. Where managers have ranks the two are apart, and to wait for one ending more does no harm. **Or that they let people in**: whom they had let in may read no longer either, if the ending does not list that word. Dana was let in by Dave, and Alice ended that Dave lets anybody in. Dana was out, no message had to say so,
    and she opened what Alice wrote after that (`Small.reads_no_more`).
    **Two words that let somebody in can put somebody else out.** Three who are equal sign a list of managers without Mallory, and he is out. And somebody who manages says that it was Dana whom an invitation was for, and whoever else came in by it is out. -/
def Word.endsReading : Word → Bool | .stop _ x _ => x.sees || x == .manage || x == .admit | .give _ .manage _ (_ :: _) | .admit .. | .shut .. | .leave .. | .begin_ .. | .hand .. | .withdraw .. | .renew .. => true | _ => false
/-- The history without some of what the maker of `y` said about their own devices: these. -/
def leftOut (y : Record) (these : List Name) (h : List Fact) : List Fact := h.filter fun | .record r => (match r.body with | .says v => !(these.contains r.name && v.sways && r.who == y.who) | _ => true) | _ => true
/-- **An ending that everybody has to hear of.** It counts. And if it is one that anybody may say of themselves, such as that they leave, there was something to end: by what is here, without this or that which they said about their own devices, they have some right there. Otherwise a stranger
    signs "I leave", shows it to Alice alone, and Bob, who has every right, can open nothing any more that she writes. **What they say that they had heard is not asked.** It was at first. Then Dana signed that she leaves and had heard of nothing, everybody saw that she was gone, and she read on (`Small.hears_no_more`). It is asked of any of these words, because whoever leaves twice, or begins again and lists nothing, or used their
    invitation on a second phone, has no right either way if all of them are left out, or none. -/
def Endings (a : Deciding) (h : List Fact) (p : Part) (n : Name) : Prop := ∃ s w, a.counts h s ∧ Near p s.part ∧ s.name = n ∧ s.body = .says w ∧ w.endsReading = true ∧ (w.takes = none → ∃ these x, a.now (leftOut s these h) s.who p x)
/-- `key h me p` is what `me`, who has heard `h`, seals a message for part `p` under. `given h w` are the secrets that somebody was given for reading, up to when they had heard `h`.
    A `Key` in a message is the number of such a secret. That whoever lacks it learns nothing but `Sight` is assumed. -/
structure Sealing where
  Secret : Type
  key : List Fact → (me : Who) → Part → Secret
  given : List Fact → Who → Secret → Prop
  wraps : Secret → Secret → Prop
structure Sealing.Lawful (a : Deciding) (s : Sealing) : Prop where
  /-- Whoever `me` seals to (`Deciding.sealsTo`), and has heard the same, can open it (SECRET-26, GO-20). -/
  opens : ∀ h k me w p, Same h k → a.sealsTo h me w p → Reach s.wraps (s.given k w) (s.key h me p)
  /-- People who put together all that they were ever given cannot open what somebody sealed who had heard of an ending of which none of them had heard while they could read
      there (SECRET-9, SECRET-17). -/
  shut : ∀ (group : List Fact → Who → Prop) h me p, (∀ k w, group k w → ¬ ∀ n, Endings a h p n ↔ Endings a k p n) →
    ¬ Reach s.wraps (fun x => ∃ k w, group k w ∧ s.given k w x) (s.key h me p)
end Ecrdt.One
