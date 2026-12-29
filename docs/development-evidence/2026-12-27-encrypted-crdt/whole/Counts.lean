import Behind
/-! Which messages open, and what it is for a record to count.

    A verdict about a record goes by the `Stage` of its part and by nothing else: which records of that part are here, which words are in force there, and who may do what. No
    content, no kind of data and no other part can be asked for, because they are not in it. So several requirements hold here by the way things are built. -/
namespace Ecrdt.One

/-! ## Finding things among the records of one part -/

/-- Record `x` is there and made this thing, or brought it. -/
def Source (there : Record → Prop) (i : Id) (x : Record) : Prop :=
  there x ∧ ∃ (n : Nat) (e : Effect), x.effects[n]? = some e ∧ (i = ⟨x.name, n⟩ ∨ ∃ b at_, e.does = .bring b at_ ∧ i = b.id ∧ b.fits = true)
/-- This is known there, whether or not what made it counts. -/
def Knows (there : Record → Prop) (i : Id) : Prop := ∃ x, Source there i x
/-- Who made it, and of what kind it is. **A piece says so only if its signature fits.** Otherwise anybody could sign that somebody else's folder is a chat, and although that is refused
    everywhere, the folder would from then on be treated as one. -/
def MadeBy (there : Record → Prop) (i : Id) (w : Who) (k : Nat) : Prop := ∃ r n e, there r ∧ r.effects[n]? = some e ∧
  ((∃ at_ l, e.does = .make k at_ l ∧ i = ⟨r.name, n⟩ ∧ w = r.who) ∨ ∃ b at_, e.does = .bring b at_ ∧ i = b.id ∧ w = b.maker ∧ k = b.kind ∧ b.fits = true)
/-- Assumption, like `OneName`: a thing's name stands for who made it and of what kind it is. So nobody can bring somebody's folder and call it a letter. -/
def OneThing (there : Record → Prop) : Prop := ∀ i w k w' k', MadeBy there i w k → MadeBy there i w' k' → w = w' ∧ k = k'

/-! ## What a verdict goes by -/

/-- **One part, as far as it matters for what counts.** -/
structure Stage where
  /-- The records of this part that are here. -/
  there : Record → Prop
  /-- The words in force there, about this part or about every part. -/
  says : Record → Prop
  may : Record → Right → Prop
  out : Record → Right → Prop
  /-- Its maker could once do this, or may now, because somebody openly took it in. -/
  once : Record → Prop
  most : Who → Nat
  /-- A record that this release cannot read may take it back, by somebody who may do that. So nobody can say yet (EVOLVE-12). -/
  clouded : Record → Prop
def stage (a : Deciding) (h : List Fact) (p : Part) : Stage :=
  ⟨At h p, fun s => a.counts h s ∧ Near p s.part, fun r x => r.part = p ∧ a.may h r x, fun r x => r.part = p ∧ a.out h r x, fun r => r.part = p ∧ (a.once h r ∨ a.may h r .add), fun w => a.most h w p,
    fun r => ∃ q x l, .newer q x l ∈ h ∧ q.doc = home ∧ Near p q.part ∧ a.may h q x ∧ r.name ∈ l⟩

section
variable (S : Stage)

/-! ### Rights -/

/-- Somebody else made this, or did it. -/
def Other (r : Record) (i : Id) : Prop := (∃ w k, MadeBy S.there i w k ∧ w ≠ r.who) ∨ ∃ x, S.there x ∧ x.name = i.act ∧ x.who ≠ r.who
/-- It covers more than it names: what others are putting there, or had put there without its author having seen it. -/
def Scope.wide (s : Scope) : Prop := s.within ≠ [] ∨ s.between ≠ [] ∨ s.alike ≠ []
/-- It writes under a key of somebody else's box, or in the place of somebody else's value. -/
def WritesOver (r : Record) (e : Effect) : Prop := ∃ s k, e.does.spot = some s ∧ s.slot = .under k ∧ ((∃ b, s.box = some b ∧ Other S r b) ∨ ∃ i ∈ e.saw, Other S r i)
/-- Every act takes the right to add something in its part. One that changes, hides or moves what somebody else made takes the right to do that, and so does one that writes over it, or
    that covers more than it names. The same for erasing. One that takes something back from somebody else's deletion takes the right to read what was deleted there. Moving things,
    typing, or deleting a newer value can bring something back as well. No record shows that, so `Things` sees to it (`OnView`). -/
def Takes (r : Record) : Right → Prop
  | .add => True
  | .change => ∃ e ∈ r.effects, e.does.erases = false ∧ ((∃ i ∈ e.does.covers, Other S r i) ∨ (∃ s, e.does = .hide s ∧ s.wide) ∨ WritesOver S r e)
  | .erase => ∃ e ∈ r.effects, e.does.erases = true ∧ ((∃ i ∈ e.does.covers, Other S r i) ∨ ∃ s, e.does = .erase s ∧ s.wide)
  | .recall => ∃ e ∈ r.effects, ∃ c i, e.does = .lift c i ∧ ∃ x, S.there x ∧ x.name = c.act ∧ x.who ≠ r.who
  | _ => False

/-! ### Settled, and late -/

/-- Somebody who may settle lists it. Nothing said against it reaches it any more. -/
def Listed (r : Record) : Prop := ∃ s q l, S.says s ∧ s.body = .says (.settle q l) ∧ r.name ∈ l
/-- Its author did not know of a point up to which all was settled. The point has to be here and count, or somebody could settle everything by naming one that never was. Whatever was
    settled without naming a point makes nothing late. -/
def Behind (r : Record) : Prop := ∃ s q l, S.says s ∧ s.body = .says (.settle (some q) l) ∧ q ∉ r.heard ∧ ∃ m all, S.says m ∧ m.name = q ∧ m.body = .says (.point all)

/-- It is settled with everything that it rests on: whatever it needs, and the permissions that it was made under. Otherwise a sale could be final before its stock is (CLAIM-7). -/
inductive Firm : Record → Prop where
  | mk (r) (l : Listed S r) (under : ∀ n ∈ r.under, ∃ s q ns, S.says s ∧ s.body = .says (.settle q ns) ∧ n ∈ ns) (found : Name → Record)
      (here : ∀ n ∈ r.needs, S.there (found n) ∧ (found n).name = n) (rest : ∀ n ∈ r.needs, Firm (found n)) : Firm r

/-! ### Bounds -/

/-- The records of the same person in this part that come before it: a smaller count, and between two with one count the name decides. -/
def Ahead (r x : Record) : Prop := S.there x ∧ ¬ x.isWord ∧ x.who = r.who ∧ S.once x ∧ (x.count < r.count ∨ x.count = r.count ∧ x.name < r.name)
/-- There is no room for it (COST-5). What fits follows from what its author did in this part, and from nothing else. -/
def Over (r : Record) : Prop := S.most r.who ≤ r.count ∨ ∃ l : List Record, l.Nodup ∧ l.length = S.most r.who ∧ ∀ x ∈ l, Ahead S r x

/-! ### Closings

    A closing says itself what lay in what it closes. So nothing has to be known about where things are now, and nobody can dispute it. -/

/-- `c` closes something that this effect is about, and nobody who may has opened it again. -/
def Closes (e : Effect) (c : Record) : Prop := S.says c ∧ (∀ o, S.says o → o.body ≠ .says (.reopen c.name)) ∧
  ∃ b hs l, c.body = .says (.close b hs l) ∧ ∀ x, b = some x → ∃ i ∈ e.does.ids, i = x ∨ i ∈ hs
/-- And whoever closed it knew of no other closing about it. -/
def Shuts (e : Effect) (c : Record) : Prop := Closes S e c ∧ ∀ d, Closes S e d → d.name ∉ c.heard
def Record.lists (c : Record) (n : Name) : Prop := ∃ b hs l, c.body = .says (.close b hs l) ∧ n ∈ l
def Preferred (c : Record) : Prop := ∃ s, S.says s ∧ s.body = .says (.prefer c.name)
def Final (r : Record) : Prop := ∃ s, S.says s ∧ s.body = .says (.final r.name)
/-- **One thing that an act does comes to nothing, because that is closed.** What any of several closings made apart lists counts, until somebody says which stands. Erasing passes,
    and so does what was settled or called final (GO-23, GO-25). An act over ten cards of which one is closed keeps its effect on nine. -/
def ShutOff (r : Record) (e : Effect) : Prop := e.does.erases = false ∧ ¬ Listed S r ∧ ¬ Final S r ∧ (∃ c, Shuts S e c) ∧
  ¬ ∃ c, Shuts S e c ∧ c.lists r.name ∧ (Preferred S c ∨ ∀ d, Shuts S e d → ¬ Preferred S d)

/-! ### Things that only one can have, and amounts that run out -/

/-- **Of one thing there is one amount.** If two words in force say apart how much there is of it and who decides, neither holds until somebody says which one does. Otherwise a seat
    could be given away once under each. -/
def Holds (s : Record) (g : Id) : Prop := ∀ t ds need most sh, S.says t → t.body = .says (.terms g ds need most sh) → t.name = s.name ∨ Preferred S s ∧ ¬ Preferred S t
/-- What these terms are about, less what may be taken without asking, is `left`. -/
def Terms (n : Name) (ds : List Who) (need left : Nat) (sh : List (Who × Nat)) : Prop :=
  ∃ s g most, S.says s ∧ s.name = n ∧ s.body = .says (.terms g ds need most sh) ∧ Holds S s g ∧ (sh.map (·.1)).Nodup ∧ left + (sh.map (·.2)).sum = most
def Awarded (n : Name) (d : Who) (c : Name) (much : Nat) : Prop := ∃ s, S.says s ∧ s.who = d ∧ s.body = .says (.award n c much)
/-- This decider never gave away more than there is. The word of one who did, on a phone and a restored laptop, counts for nothing. -/
def Sound (n : Name) (d : Who) (left : Nat) : Prop := ∀ l : List (Name × Nat), (l.map (·.1)).Nodup → (∀ x ∈ l, Awarded S n d x.1 x.2) → (l.map (·.2)).sum ≤ left
/-- As many deciders say so as it takes. -/
def Quorum (n : Name) (P : Who → Prop) : Prop := ∃ ds need left sh, Terms S n ds need left sh ∧ 0 < need ∧ ∃ l : List Who, l.Nodup ∧ need ≤ l.length ∧ ∀ d ∈ l, d ∈ ds ∧ Sound S n d left ∧ P d
def Won (n c : Name) (much : Nat) : Prop := Quorum S n fun d => Awarded S n d c much
/-- What others were given leaves too little for it. Or it was let go. -/
def Lost (c : Claim) (n : Name) : Prop := (∃ ds need left sh, Terms S c.terms ds need left sh ∧ ∃ l : List (Name × Nat), (l.map (·.1)).Nodup ∧ n ∉ l.map (·.1) ∧
    (∀ x ∈ l, Won S c.terms x.1 x.2) ∧ left < c.much + (l.map (·.2)).sum) ∨
  Quorum S c.terms fun d => ∃ s, S.says s ∧ s.who = d ∧ s.body = .says (.lapse n)
/-- It fits into what this person may take without asking, going by their own count (as in `Over`). -/
def Shared (r : Record) (c : Claim) : Prop := ∃ ds need left sh much, Terms S c.terms ds need left sh ∧ (r.who, much) ∈ sh ∧
  ∀ l : List (Record × Nat), (l.map (·.1)).Nodup → (∀ x ∈ l, Ahead S r x.1 ∧ x.1.claims = some ⟨c.terms, x.2⟩) → (l.map (·.2)).sum + c.much ≤ much

/-! ### False claims -/

/-- Its number is one more than that of `above`, and so on down to 0, or to something that is settled. -/
inductive Levelled : Record → Prop where
  | settled (r) (l : Listed S r) : Levelled r
  | zero (r) (none_ : r.above = none) (z : r.line = 0) : Levelled r
  | next (r y) (above : r.above = some y.name) (is : S.there y) (one : r.line = y.line + 1) (more : Levelled y) : Levelled r
/-- Its number is too high or too low, or it stands on one that is. -/
inductive Raised : Record → Prop where
  | start (r) (none_ : r.above = none) (nz : r.line ≠ 0) : Raised r
  | jump (r y) (above : r.above = some y.name) (is : S.there y) (ne : r.line ≠ y.line + 1) : Raised r
  | on (r y) (above : r.above = some y.name) (is : S.there y) (open_ : ¬ Listed S y) (more : Raised y) : Raised r
/-- It says something false about itself, and everybody who holds what it names can see that: that its number is greater than those of what it follows, or how it comes by that
    number, or that there is such a thing, or that something is a deletion, or that it undoes its author's own work. False words that need sealed or missing facts to be found out
    are reported and never refused (KNOW-16). -/
def Untrue (r : Record) : Prop :=
  (∃ i ∈ r.follows, ∃ x, S.there x ∧ x.name = i.act ∧ r.line ≤ x.line) ∨
  Raised S r ∨ (∃ i ∈ r.ids, ∃ x, S.there x ∧ x.name = i.act ∧ x.effects[i.nth]? = none) ∨
  (∃ f ∈ r.effects, ∃ c i, f.does = .lift c i ∧ ∃ x e, S.there x ∧ x.name = c.act ∧ x.effects[c.nth]? = some e ∧ ∀ s, e.does ≠ .hide s) ∨
  r.undoes = true ∧ ∃ i ∈ r.covers, Other S r i

/-! ### The one list -/

/-- **The one list of reasons to refuse something.** Whoever adds a rule of another sort adds a line here, and nowhere else. -/
def Against (r : Record) : Ground → Prop
  | .untrue => Untrue S r
  | .right => ∃ x, Takes S r x ∧ S.out r x
  | .late => Behind S r
  | .bound => Over S r
  | .closed => (r.effects ≠ [] ∧ ∀ e ∈ r.effects, ShutOff S r e) ∨ r.whole = true ∧ ∃ e ∈ r.effects, ShutOff S r e
  | .claim => ∃ c, r.claims = some c ∧ Lost S c r.name
/-- Nothing stands against it, and what it takes is known to be its author's. -/
def Clear (r : Record) : Prop := (∀ x, Takes S r x → S.may r x) ∧ (∀ g, ¬ Against S r g) ∧ ∀ c, r.claims = some c → Won S c.terms r.name c.much ∨ Shared S r c

/-- Seen from the record alone: it was made for this document, the pieces that it brings bear their makers' signatures, and a deletion or an erasure rests on nothing. So no
    deletion ever falls because of something that it covers. -/
structure Record.WellMade (r : Record) : Prop where
  here : r.doc = home
  acts : ¬ r.isWord
  fits : ∀ e ∈ r.effects, ∀ b s, e.does = .bring b s → b.fits = true
  alone : (∃ e ∈ r.effects, (∃ s, e.does = .hide s) ∨ e.does.erases = true) → r.needs = [] ∧ r.only = [] ∧ r.whole = false

/-- It counts, as far as nothing has a condition. **What it was put into, and what it changes, has to be known and need not count.** Whether that thing is there is asked when
    things are shown (`Things`), and `fate` tells the application. So no verdict depends on what a kind of data chose. -/
inductive Good : Record → Prop where
  /-- What is settled asks for nothing more. -/
  | settled (r) (made : r.WellMade) (l : Listed S r) : Good r
  | fit (r) (made : r.WellMade) (clear : Clear S r) (sky : ¬ S.clouded r) (known : ∀ i ∈ r.ids, Knows S.there i) (level : Levelled S r) (found : Name → Record)
      (here : ∀ n ∈ r.needs, S.there (found n) ∧ (found n).name = n) (rest : ∀ n ∈ r.needs, Good (found n)) : Good r
/-- A refusal has grounds in what is here. Something missing is never one. -/
inductive Bad : Record → Prop where
  | unmade (r) (no : ¬ r.WellMade) : Bad r
  | ground (r) (g) (open_ : ¬ Listed S r) (is : Against S r g) : Bad r
  | rests (r x) (open_ : ¬ Listed S r) (need : x.name ∈ r.needs) (is : S.there x) (bad : Bad x) (only : ∀ y, S.there y → y.name = x.name → ¬ Good S y) : Bad r

/-! ## Conditions

    An act can be meant to count only if nothing counts that its author had not seen. That is asked after everything else, of the acts that nothing else speaks against. Two such
    acts can stop each other. -/

/-- `x` had been made after having seen `e`, directly or by way of others. -/
inductive Knew : Record → Record → Prop where
  | sees (x e) (n : e.name ∈ x.seen) : Knew x e
  | through (x y e) (is : S.there y) (n : y.name ∈ x.seen) (more : Knew y e) : Knew x e
/-- `x` does something to what `e` has a condition on: to that thing, to that field of it, or to what the author of `e` had seen there. -/
def Touches (x e : Record) : Prop := (∃ c ∈ e.only, match c.2 with | none => c.1 ∈ x.ids | some k => ∃ f ∈ x.effects, ∃ s, f.does.spot = some s ∧ s.box = some c.1 ∧ s.slot = .under k) ∨
  e.only ≠ [] ∧ ∃ i ∈ e.knew, i ∈ x.covers
/-- And neither author had seen the other's. What is settled can be stopped by nothing. -/
def Stops (x e : Record) : Prop := ¬ Listed S e ∧ Touches x e ∧ x.name ≠ e.name ∧ ¬ Knew S e x ∧ ¬ Knew S x e
/-- An act that nothing else stands against. -/
def Fit (r : Record) : Prop := S.there r ∧ ¬ r.isWord ∧ Good S r
def Rests (e n : Record) : Prop := ¬ Listed S e ∧ Fit S n ∧ n.name ∈ e.needs

/-- `y` is `r`, or `r` names it, or something does that `r` leads to. -/
inductive Under (r : Record) : Record → Prop where
  | self : Under r r
  | more (y x) (u : Under r y) (is : S.there x) (n : x.name ∈ y.names) : Under r x
end

/-- Nothing under `r` is or names `x` or anything that it brings, or is by the same person with a larger count. -/
structure NoSay (S : Stage) (r x : Record) : Prop where
  unnamed : ∀ y, Under S r y → ¬ y.near x.name ∧ ∀ (n : Nat) e b at_, x.effects[n]? = some e → e.does = .bring b at_ → ¬ y.near b.id.act
  room : ∀ y, Under S r y → ¬ (¬ x.isWord ∧ x.who = y.who ∧ (x.count < y.count ∨ x.count = y.count ∧ x.name < y.name))
/-- Words that say how things stand. The others are about rights, and a verdict goes by these only through `Deciding`. -/
def Word.judges : Word → Bool
  | .settle .. | .point _ | .close .. | .reopen _ | .prefer _ | .final _ | .terms .. | .award .. | .lapse _ => true | _ => false
/-- **When one more word can change the verdict about `r`. The whole list.** It says something about a right that `r`, or anything under it, takes, or about somebody whose records may
    use up the room. Or it says how things stand, or decides whether somebody else could say that. Whoever adds a ground for refusing adds a line here as well. -/
inductive Concerns (a : Deciding) (h : List Fact) (r s : Record) : Prop where
  | named (y) (u : Under (stage a h r.part) r y) (n : y.near s.name)
  | right (y x) (u : Under (stage a h r.part) r y) (say : a.say h s y x)
  | room (y z) (u : Under (stage a h r.part) r y) (is : At h r.part z) (who : z.who = y.who) (say : a.say h s z .add)
  | most (y) (u : Under (stage a h r.part) r y) (ne : a.most (.record s :: h) y.who r.part ≠ a.most h y.who r.part)
  | stands (t v) (near : Near r.part t.part) (b : t.body = .says v) (j : v.judges = true) (ne : ¬ (a.counts (.record s :: h) t ↔ a.counts h t))
  | newer (q x ns) (i : .newer q x ns ∈ h) (say : a.say h s q x)
/-- What somebody holds who holds only this part. -/
def onlyPart (h : List Fact) (p : Part) : List Fact := h.filter fun
  | .record r | .newer r _ _ => r.part == p || r.part == everywhere
  | .extract _ _ q _ | .live _ q _ => q == p
  | _ => true

/-! ## Which messages open -/

section
variable (a : Deciding)
/-- Somebody entitled said that this news is no longer awaited. -/
def LetGo (h : List Fact) (n : Name) : Prop := ∃ s, a.counts h s ∧ s.body = .says (.letGo n)
def SettledHere (h : List Fact) (n : Name) : Prop := ∃ s q l, a.counts h s ∧ s.body = .says (.settle q l) ∧ n ∈ l
/-- A message opens for whoever has one of its secrets, once each ending that it names is here, or comes in this very message, or is no longer awaited, or is settled together with all
    that the message holds. One rule, with all these ways (SECRET-40, GO-14, FORGET-26). Without the second nobody could ever hear of an ending from somebody who had heard of it. -/
def Opens (keys : List Key) (h : List Fact) (m : Message) : Prop := (∃ k ∈ m.to, k ∈ keys ∨ .secret k ∈ h) ∧
  ∀ n ∈ m.names, (∃ r, Here h r ∧ r.name = n) ∨ (∃ r, .record r ∈ m.facts ∧ r.doc = home ∧ r.name = n) ∨ LetGo a h n ∨ SettledHere a h n ∧ ∀ r, .record r ∈ m.facts → SettledHere a h r.name
open Classical in
/-- What is open after so many rounds. News or a secret in one message can open another. -/
noncomputable def openedBy (keys : List Key) (ms : List Message) : Nat → List Fact
  | 0 => []
  | k + 1 => (ms.filter fun m => decide (Opens a keys (openedBy keys ms k) m)).flatMap (·.facts)
open Classical in
/-- **Evidence**: all that is in messages that open in the end. -/
noncomputable def evidence (keys : List Key) (ms : List Message) : List Fact :=
  (ms.filter fun m => decide (∃ k, Opens a keys (openedBy a keys ms k) m)).flatMap (·.facts)
end
def mail (l : List Event) : List Message := l.filterMap fun | .comes m => some m | _ => none
def typedKeys (l : List Event) : List Key := l.filterMap fun | .key k => some k | _ => none
/-- All that a device may go by after these events, as long as nothing was lost and its owner asked for nothing (`Calm`). The layer about steps carries this to every other state. -/
noncomputable def held (a : Deciding) (me : Owner) (l : List Event) : List Fact := evidence a (me.key :: typedKeys l) (mail l)
/-- **Nor has it tidied up.** Most statements are about such a device, and `FORGET_5` says how far they still hold for one that has. If they were about both at once, each of a million
    letters that were typed and deleted would have to be known for ever, as deleted and not as unknown, and COST-3 could never be met. -/
def Calm (l : List Event) : Prop := ∀ e ∈ l, match e with | .comes _ | .key _ | .shown .. | .saved => True | _ => False
/-- It may have tidied up, any number of times. -/
def Quiet (l : List Event) : Prop := ∀ e ∈ l, match e with | .comes _ | .key _ | .shown .. | .saved | .tidies => True | _ => False
/-- What a device remembers: what is in memory, and what was stored each time that the storage said so, the last one first. -/
structure Disk where
  memory : List Event := []
  stored : List (List Event) := []
def Disk.step (d : Disk) : Event → Disk
  | .saved => ⟨d.memory, d.memory :: d.stored⟩
  | .crash => ⟨d.stored.headD [], d.stored⟩
  | .turnsBack n => ⟨(d.stored.drop n).headD [], d.stored.drop n⟩
  | .comes m => ⟨d.memory ++ [.comes m], d.stored⟩
  | .key k => ⟨d.memory ++ [.key k], d.stored⟩
  | .shown w p b => ⟨d.memory ++ [.shown w p b], d.stored⟩
  | .tidies => ⟨d.memory ++ [.tidies], d.stored⟩
  | _ => d
/-- **Whatever happened to a device, it is as if only this had come to it**, and as if it had tidied up just as often. So every statement about calm events holds after any crash as
    well, as soon as a library keeps `LOCAL_3` and `FORGET_5`. What the device itself made comes in as a message of its own. -/
def remembers (l : List Event) : List Event := (l.foldl Disk.step {}).memory

/-- The word of a source that the document trusts says that this day is over. Silence never does, nor any clock (COST-18, KNOW-2). -/
def DayOver (S : Stage) (d : Day) : Prop := ∃ s e, S.says s ∧ s.body = .says (.today e) ∧ d < e
end Ecrdt.One
