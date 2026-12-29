import Telling1
/-! **The fourth layer: people.** Its statements about what people are told, and can ask, about who may do what (`Telling1`). As in `Spec`, `a` is whoever decides and `L` is any library. Each asks something of what the library answers, and says in the comment which line it is. -/
namespace Ecrdt.One
section
variable (a : Deciding) (L : Library)

/-- **What is shown of who may do what is so.** Everybody who has some right there is on the list, and everybody of whom that is undecided, and nobody else. Of each it says what they may do, and whether that is certain. It says of any people whether they could bring something about together: put somebody out, let somebody in,
    end a quarrel in this way or that. It names the two words that crossed, what waits for a second word, and whose the document may be. **This is for whoever holds a right there** (`Entitled`). Also RIGHTS-26 and KNOW-5, for a removal that waits, and RIGHTS-40: where managers have ranks "Bob cannot put out Mallory" is an answer,
    and nobody has to remember who came first. -/
def Screen : Prop := ∀ me l w p, let h := held a me l; let s := L.run me l; Calm l → Timely h → a.Entitled h w p →
  (∀ v x, L.place s w p v x = a.placeOf h p v x) ∧ (∀ v, v ∈ L.people s w p ↔ a.Seen h p v) ∧ (∀ D aim, L.can s w p D aim = true ↔ a.Can h p D aim) ∧
  (∀ m n, L.crossed s w p m n = true ↔ ∃ r t, r.name = m ∧ t.name = n ∧ a.Crossed h p r t) ∧ (∀ n, L.waits s w p n = true ↔ ∃ r, r.name = n ∧ a.Waits h p r) ∧ ∀ o, L.whose s w p o = true ↔ a.owner h p o
/-- **Whoever holds nothing in a part is told nothing about who may do what there** (SECRET-35), neither who is on the list, nor what anybody could do, nor what is undecided. The one exception is what is so of themselves: that they are out they are told (RIGHTS-32).
    And whoever is told something is told no more than they could work out from what they are given (JOIN-2): a device that has just that answers the same. -/
def SECRET_35_told : Prop := ∀ me l w p, let h := held a me l; let s := L.run me l; Calm l → Timely h →
  (¬ a.Entitled h w p → (∀ v x, L.place s w p v x = if v = w then a.placeOf h p v x else .mayNotKnow) ∧ L.people s w p = [] ∧ (∀ D aim, L.can s w p D aim = false) ∧ (∀ m n, L.crossed s w p m n = false) ∧ (∀ n, L.waits s w p n = false) ∧ ∀ o, L.whose s w p o = false) ∧
  (a.Entitled h w p → ∀ you, let g := L.on you (L.gives s w)
    (∀ v x, L.place g w p v x = L.place s w p v x) ∧ (∀ v, v ∈ L.people g w p ↔ v ∈ L.people s w p) ∧ (∀ m n, L.crossed g w p m n = L.crossed s w p m n) ∧ ∀ o, L.whose g w p o = L.whose s w p o)
/-- What this reader is shown of who manages. -/
abbrev Library.manages (s : L.State) (w : Who) (p : Part) (v : Who) : Place := L.place s w p v .manage
/-- **Two managers put each other out, and nobody can tell who was first** (RIGHTS-41). Nothing was open before. Then everybody who holds a right there is shown four things.

    1. The places of the two are undecided, both are there meanwhile, and it is their two words that crossed.
    2. Until it is decided nobody has lost anything: whatever anybody could do there, reading and writing among it, they still can, or it says that this is undecided.
    3. **Who can decide it, and who would manage then.** Whenever something is undecided there are people who can end it. If there are enough who are there for certain, any such group can. And whoever ends it chooses freely who of the undecided stays: for each choice the library says yes.
    4. Whoever is undecided changes nobody's rights alone, whatever they sign. Afterwards somebody else's place is as it was, or it is shown as undecided.

    Of somebody who came by an invitation 2 and 4 say only what becomes of who manages (`ByName`).
    (Three in a ring, or an order that matters because it takes two, are for `Deciding.Frank.turns`: whoever would manage in one case only is shown as undecided. 3 and 4 hold there as well.) -/
def RIGHTS_41 : Prop :=
  (∀ me h s t p l m w, Timely h → s.name ≠ t.name → a.Undisputed h p → a.now h s.who p .manage → a.now h t.who p .manage → s.who ≠ t.who → s.body = .says (.stop t.who .manage l) → t.body = .says (.stop s.who .manage m) → s.part = a.saidIn p .manage → t.part = a.saidIn p .manage →
    a.Proper h s .manage → a.Proper h t .manage → s.name ∉ t.told → t.name ∉ s.told → a.ends (.record s :: h) s t.who p .manage → a.ends (.record t :: h) t s.who p .manage →
    let k := .record t :: .record s :: h; let now := L.on me k; a.Entitled k w p → a.Entitled h w p →
      L.manages now w p s.who = .undecided true ∧ L.manages now w p t.who = .undecided true ∧ L.crossed now w p s.name t.name = true ∧
      ∀ v x, (x = .manage ∨ ByName h v) → L.place (L.on me h) w p v x = .yes → L.place now w p v x = .yes ∨ L.place now w p v x = .undecided true) ∧
  (∀ me h w p, Timely h → a.Entitled h w p → let s := L.on me h
    -- Who should manage in the end: whoever is certain, and whomever one likes of the undecided. Whom the document may belong to stays.
    let choice := fun X : List Who => X ≠ [] ∧ (∀ v, L.manages s w p v = .yes → v ∈ X) ∧ (∀ v ∈ X, L.manages s w p v ≠ .no) ∧ ∀ v, L.whose s w p (some v) = true → v ∈ X
    let device := fun D : List Who => ∀ d ∈ D, ∃ e, a.acts h d e
    (∀ D X, D ≠ [] → D.Nodup → (∀ d ∈ D, L.manages s w p d = .yes) → (a.takes ≤ D.length ∨ ∀ v, L.manages s w p v ≠ .no → v ∈ D) → device D → choice X → L.can s w p D (.these X) = true) ∧
    ∃ D, (∀ d ∈ D, L.manages s w p d ≠ .no) ∧ (device D → ∀ X, choice X → L.can s w p D (.these X) = true)) ∧
  ∀ me h r p w v x y z, Timely h → (∃ b, L.manages (L.on me h) w p r.who = .undecided b) → r.body = .says z → z.lone = true → Near p r.part → a.Proper h r y → v ≠ r.who → (x = .manage ∨ ∀ l, z ≠ .stop r.who .manage l) → (x = .manage ∨ ByName (.record r :: h) v) →
    (∀ q t l, z = .give q .manage t l → l ≠ [] → ∀ r', Here h r' → r'.who ≠ r.who → ∀ q' t', r'.body ≠ .says (.give q' .manage t' l)) → a.Entitled h w p → a.Entitled (.record r :: h) w p →
    let before := L.place (L.on me h) w p v x; let after := L.place (L.on me (.record r :: h)) w p v x
    (before = .yes ∨ before = .no) → after = before ∨ ∃ b, after = .undecided b

/-! ## Late words, by people who are out -/

/-- **A change of who manages**, or of whose the document is, said where that is said for this part. Signed lists are apart. -/
def Deciding.Change (h : List Fact) (p : Part) (s : Record) : Prop := Here h s ∧ s.part = a.saidIn p .manage ∧ ∃ v q, s.body = .says v ∧ ((∃ t, v = .give q .manage t []) ∨ (∃ l, v = .stop q .manage l) ∨ ∃ k l, v = .hand q k l)
/-- Each was made by somebody who had heard of all those before it, as nearly all are. -/
def Deciding.InRow (h : List Fact) (p : Part) : Prop := (∀ s t, a.Change h p s → a.Change h p t → s ≠ t → (s.heeds t ↔ ¬ t.heeds s)) ∧ ∀ s, Here h s → s.part = a.saidIn p .manage → ∀ q t x l, s.body ≠ .says (.give q .manage t (x :: l))
open Classical in
/-- How things stood when this was said: without the changes of managers of which its maker had not heard. -/
noncomputable def Deciding.moment (h : List Fact) (p : Part) (s : Record) : List Fact := h.filter fun | .record r => decide (a.Change h p r → s.heeds r) | _ => true
/-- More than half of those who managed then, and at least two. Whoever owned the document is asked by themselves. -/
def Deciding.Majority (h : List Fact) (p : Part) (P : Who → Prop) : Prop := ∃ all yes : List Who, (∀ v, v ∈ all ↔ a.now h v p .manage ∧ ¬ a.owner h p (some v)) ∧ all.Nodup ∧ yes.Nodup ∧ (∀ v ∈ yes, v ∈ all ∧ P v) ∧ all.length < 2 * yes.length ∧ 2 ≤ yes.length
/-- **A word by which somebody's place goes on to somebody else**, or that confirms this. Those who are asked to confirm it need not manage. -/
def Word.passes : Word → Bool | .hand .. | .follows .. | .takeOver _ | .agree _ => true | _ => false
/-- **These turn up late.** Everybody who signed one of them is out, with nothing open about it. They may say of themselves what they like: that they are older than anything, and what they had heard. Nobody who was here has listed one of them as something that stays, or taken it in. Whoever does that vouches for it.
    **Two things are left out here**, and each has a line of its own. *Words about one's own devices*: whoever is out can still say that their old laptop had been stolen, and takes away what others live by. No rule can tell that from a real theft (11.3 in `clashes.tsv`, `RIGHTS_30`, `JOIN_14`). *And words by which a first place goes on*, or by which that is confirmed: these are said by people who were named for it, and who
    need not manage (`RIGHTS_34`, `RIGHTS_15`). -/
def Deciding.Late (h : List Fact) (p : Part) (T : List Record) : Prop := Timely (T.map .record ++ h) ∧ (∀ t ∈ T, t.doc = home ∧ ¬ a.now h t.who p .manage ∧ ¬ a.open_ h t.who p .manage) ∧ (∀ t ∈ T, ∀ r, Here h r → r.name ≠ t.name ∧ t.name ∉ r.honours ∧ t.name ∉ r.takesIn ∧ t.name ∉ r.speaksOf) ∧
  ∀ t ∈ T, ∀ v, t.body = .says v → v.sways = false ∧ v.passes = false
/-- And nothing that is said where the managers are listed says that it had heard of any of them. -/
def Deciding.NotNamed (h : List Fact) (p : Part) (T : List Record) : Prop := ∀ r, Here h r → r.part = a.saidIn p .manage → ∀ t ∈ T, t.name ∉ r.heard
/-- **Nothing is missing there.** Whatever is said where the managers are listed says only of words that are here that it had heard of them. Every device can see for itself whether that is so. -/
def Deciding.Complete (h : List Fact) (p : Part) : Prop := ∀ r, Here h r → r.part = a.saidIn p .manage → ∀ n ∈ r.heard, ∃ t, Here h t ∧ t.name = n
/-- **People who are out, and were never more than half of the managers, can at worst make it undecided who manages** (RIGHTS-44). They never come back for certain, and nobody is out for certain by them. Changes had been made one after the other. Nobody had to confirm anything for that, and nobody has to be honest. If the document belongs to somebody, it is none of these.
    **And it says nothing any more once two changes were made apart from each other, or a list was signed to end a quarrel** (`InRow`, 11.32 in `clashes.tsv`). That was tried on many histories and is not proved.
    **Nothing was missing there** (`Complete`). That is the one thing which the line does not ask, and it has to (`RIGHTS_44_wished`): Mallory keeps a word back, and shows another one that names it. As long as nobody has the first one, a device can see that, and says who signed the second. -/
def RIGHTS_44 : Prop := ∀ me h p w T, Timely h → a.InRow h p → a.Complete h p → a.Late h p T →
  (∀ s, a.Change h p s → let then_ := a.moment h p s; ¬ a.Majority then_ p (fun v => ∃ t ∈ T, t.who = v) ∧ ∀ t ∈ T, ¬ a.owner then_ p (some t.who)) → a.Entitled h w p → a.Entitled (T.map .record ++ h) w p →
  ∀ v, let before := L.manages (L.on me h) w p v; let after := L.manages (L.on me (T.map .record ++ h)) w p v; (before = .yes ∨ before = .no) → after = before ∨ ∃ b, after = .undecided b
/-- **What the list wishes, word for word**, also where something is missing. Managers in ranks keep it (`Deciding.AtWorst true`). **For equal managers as they are it does not hold** (`KeptBack.not_RIGHTS_44`). -/
def RIGHTS_44_wished : Prop := ∀ me h p w T, Timely h → a.InRow h p → a.Late h p T →
  (∀ s, a.Change h p s → let then_ := a.moment h p s; ¬ a.Majority then_ p (fun v => ∃ t ∈ T, t.who = v) ∧ ∀ t ∈ T, ¬ a.owner then_ p (some t.who)) → a.Entitled h w p → a.Entitled (T.map .record ++ h) w p →
  ∀ v, let before := L.manages (L.on me h) w p v; let after := L.manages (L.on me (T.map .record ++ h)) w p v; (before = .yes ∨ before = .no) → after = before ∨ ∃ b, after = .undecided b
/-- They signed something themselves after they had heard of it. Whoever said it knows of it. **What an agent did for them does not say that they know**, so a bot confirms no removal. **It has to be evidence**: something that somebody signed who could once do that, or a word that anybody may say, such as that they have heard of it. With devices in front that is so only of what was signed on a device of theirs (`Deciding.Owned`), and whoever has put a device out says whether this still holds. -/
def Deciding.Knows (h : List Fact) (s : Record) (v : Who) : Prop := ∃ r, (Here h r ∧ r.run = none) ∧ r.part = s.part ∧ r.who = v ∧ (a.once h r ∨ ∃ w, r.body = .says w ∧ w.takes = none ∧ a.counts h r) ∧ (r = s ∨ r.heeds s)
/-- **More than half of those who managed when it was said, and at least two, have confirmed it, and `P` is so of each of these.** Or whoever owned the document then has, and it is so of them. If the owner has not, they still have to be there: an owner who is out by now, and never said that they knew, would be asked first.
    **Or one person managed alone then, and still manages.** Nobody else could confirm it, and it has to be enough: nearly everybody begins a document alone. Nobody who is out was there when it was said, so whoever claims to be older has to name how they came in, and with it all that this word had heard of. -/
def Deciding.SecondedBy (h : List Fact) (p : Part) (s : Record) (P : Who → Prop) : Prop := let then_ := a.moment h p s; (∃ o, a.owner then_ p (some o) ∧ a.Knows h s o ∧ P o) ∨
  (a.Majority then_ p (fun v => a.Knows h s v ∧ P v) ∧ ∀ o, a.owner then_ p (some o) → a.now h o p .manage) ∨ ∃ o, (∀ v, a.now then_ v p .manage → v = o) ∧ a.now h o p .manage ∧ P o
def Deciding.Seconded (h : List Fact) (p : Part) (s : Record) : Prop := a.SecondedBy h p s fun _ => True
/-- What they sign late says that they had heard of every word that was there. So they do not deny what they had confirmed. Whoever signs nothing late is honest in this sense. -/
def Honest (h : List Fact) (q : Part) (T : List Record) (v : Who) : Prop := ∀ t ∈ T, t.who = v → ∀ u, Here h u → u.isWord → u.part = q → u.name ∈ t.heard
/-- This is the last change of managers: whoever made it had heard of all the others. -/
def Deciding.LastChange (h : List Fact) (p : Part) (r : Record) : Prop := a.Change h p r ∧ ∀ t, a.Change h p t → t = r ∨ r.heeds t
/-- **Beyond dispute**, with all the changes before it. Whatever people sign who are out, and whatever date it claims, it changes nothing about who manages, and nothing more is open. Only this is asked: where a change was confirmed by more than half, those are honest. Whoever is out and had confirmed it as well, as Mallory had while he managed, may lie as much as he
    likes. A change that was not confirmed like that has to hold against everybody. -/
def Deciding.Steady (named : Bool) (h : List Fact) (p : Part) : Prop := ∀ T, a.Late h p T → (named = false → a.NotNamed h p T) →
  (∀ s, a.Change h p s → a.Seconded h p s → a.SecondedBy h p s (Honest h (a.saidIn p .manage) T)) →
    ∀ v, (a.now (T.map .record ++ h) v p .manage ↔ a.now h v p .manage) ∧ (a.open_ (T.map .record ++ h) v p .manage ↔ a.open_ h v p .manage)
/-- This is the last change, and with it everything is beyond dispute, also if something that was here had named what turns up. -/
def Deciding.Firm (h : List Fact) (p : Part) (r : Record) : Prop := a.LastChange h p r ∧ a.Steady true h p
/-- **Everybody can see which changes of managers are beyond dispute, and who has not confirmed one** (RIGHTS-42, and RIGHTS-35 for whoever may see it).

    1. Whoever holds some right where a word was said, and has signed nothing there since that names it, has not confirmed it, and is on that list. Nobody else is. (If they named it in another part, those who may read that part could know. The screen says only what everybody may know who may see the word itself. So a device says it there too, with the next thing that it sends.)
    2. If the last change **and each one before it** was confirmed by more than half of those who managed then, and by at least two, or was made while one person managed alone who still does (`SecondedBy`), **and nothing is missing there** (`Complete`), the library says that it is beyond dispute. (That the last one was confirmed is not enough. Mallory began the club's page alone, let in Alice and Bob, and both have confirmed that he is out. He can dispute it all the same, because only he was there when he
       let them in.)
    3. **It says so exactly if it is so** (`Deciding.Firm`). At first only the second and the fourth were asked, and the second wanted two people each time. A document that one person began and nobody owns has a first change that no two people could confirm, so nothing was asked there, and a library that never says it kept the line.
    4. If it says so, that shows on every screen, whatever people had named before that they kept back. So where all are equal one who manages can see to it that this is never said, by a word that names something which nobody has. But nobody is ever told that something is beyond dispute which is not. -/
def RIGHTS_42 : Prop := ∀ me h p w, Timely h → a.Entitled h w p → let s := L.on me h
  (∀ r v, Here h r → r.isWord → OneName h → a.Entitled h me.who r.part → (v ∈ L.unconfirmed s r.name ↔ (∃ q x, Near q r.part ∧ (x = .read → ¬ a.anyone q) ∧ (a.now h v q x ∨ a.open_ h v q x)) ∧ ¬ a.Knows h r v)) ∧
  (∀ r, a.LastChange h p r → a.InRow h p → a.Complete h p → (∀ t, a.Change h p t → a.Seconded h p t) → L.firm s w p r.name = true) ∧
  (∀ r, Here h r → OneName h → (L.firm s w p r.name = true ↔ a.Firm h p r)) ∧
  ∀ r, a.LastChange h p r → OneName h → L.firm s w p r.name = true → ∀ T, a.Late h p T →
    (∀ s, a.Change h p s → a.Seconded h p s → a.SecondedBy h p s (Honest h (a.saidIn p .manage) T)) → a.Entitled (T.map .record ++ h) w p →
      ∀ v, L.manages (L.on me (T.map .record ++ h)) w p v = L.manages s w p v

/-- **Any group of people who are there for certain, and as many as it takes, can let in anybody, and put out anybody but an owner, at once.** It is not asked when they joined, nor who let them in, nor whom they put out. -/
def Alike_ : Prop := ∀ me h p w D v, Timely h → a.Entitled h w p → let s := L.on me h; D ≠ [] → D.Nodup → a.takes ≤ D.length → (∀ d ∈ D, L.manages s w p d = .yes ∧ ∃ e, a.acts h d e) → v ∉ D →
  L.can s w p D (.in_ v .manage) = true ∧ (L.whose s w p (some v) = false → L.can s w p D (.out v .manage) = true)

/-! ## It takes two -/

/-- Somebody whom these people did not let in alone: the beginning names them, or somebody else said that they manage. -/
def Deciding.LetIn (h : List Fact) (p : Part) (C : Who → Prop) (v : Who) : Prop := a.now [] v p .manage ∨ ∃ s q t l, Here h s ∧ s.part = a.saidIn p .manage ∧ ¬ C s.who ∧ s.body = .says (.give q .manage t l) ∧ (l = [] ∧ v = q ∨ v ∈ l)
/-- They said that this person is out, or signed a list without them. -/
def Record.against (s : Record) (v : Who) : Prop := (∃ l, s.body = .says (.stop v .manage l)) ∨ ∃ q t l, s.body = .says (.give q .manage t l) ∧ l ≠ [] ∧ v ∉ l
/-- **An application can choose that letting in a manager, or putting one out, takes several** (RIGHTS-46).

    1. **Then nobody can do either alone**, neither while they manage nor later with an older date, also not with friends whom they invent. `C` are cheats, and sign whatever they like. Fewer of them than it takes were there in the beginning, or were let in by others, who may have been deceived. Somebody else was there in the beginning, and none of the others ever speaks against
       them. The document belongs to none of them, and nobody hands it to one. Then nobody is on the list, not even undecided, whom none of the others let in. And if somebody who was there in the beginning is not there for certain, one of the others said so, or they left themselves.
    2. **Several who want the same get it at once.**
    3. What one alone has said is not shown as done. It changes nobody's place, and whoever looks is told that it waits. (`Screen` says what waits.) -/
def RIGHTS_46 : Prop := 1 < a.takes →
  (∀ me h p w (C : Who → Prop) x, Timely h → a.Entitled h w p → (∀ l : List Who, l.Nodup → (∀ v ∈ l, C v ∧ a.LetIn h p C v) → l.length < a.takes) → ¬ C x → a.now [] x p .manage → (∀ s, Here h s → s.part = a.saidIn p .manage → ¬ C s.who → ¬ s.against x) →
    (∀ o, a.owner [] p (some o) → ¬ C o) → (∀ s, Here h s → ¬ C s.who → ∀ c k l, C c → s.body ≠ .says (.hand c k l)) → let s := L.on me h
    (∀ v, L.manages s w p v ≠ .no → a.LetIn h p C v) ∧ ∀ v, a.now [] v p .manage → L.manages s w p v ≠ .yes → ∃ r, Here h r ∧ r.part = a.saidIn p .manage ∧ r.against v ∧ (¬ C r.who ∨ r.who = v)) ∧
  Alike_ a L ∧
  ∀ me h p w r v, Timely h → a.Undisputed h p → a.now h r.who p .manage → (∃ u, u ≠ r.who ∧ a.now h u p .manage) → ¬ a.owner h p (some r.who) → ¬ a.owner h p (some v) → v ≠ r.who → r.part = a.saidIn p .manage → a.Proper h r .manage →
    (r.body = .says (.give v .manage [] []) ∨ ∃ l, r.body = .says (.stop v .manage l)) → (∀ u, Here h u → u.part = r.part → (∀ t l, u.body ≠ .says (.give v .manage t l)) ∧ ∀ l, u.body ≠ .says (.stop v .manage l)) → a.Entitled h w p → a.Entitled (.record r :: h) w p →
    ∀ u, L.manages (L.on me (.record r :: h)) w p u = L.manages (L.on me h) w p u

/-! ## All who manage are equal -/

/-- What anybody who manages wanted has come about, and nobody who manages ever offered the document to somebody. So nobody waits for anybody. -/
def Deciding.NoWish (h : List Fact) (p : Part) : Prop := ∀ r, a.Change h p r → a.now h r.who p .manage → (∀ q k l, r.body ≠ .says (.hand q k l)) ∧ ∀ aim, r.wants = some aim → a.Reached h p aim
/-- **An application can choose that all who manage have the same rights, whenever they joined and whoever let them in** (RIGHTS-40). Then:

    1. Whoever is there for certain can do what anybody else can who is (`Alike_`). In ranks that is not so.
    2. **The present list is all that anybody has to know.** Take two documents that have nothing in common but that the same people manage, that they are the same person's, that nothing is open, and that nobody waits for a second word. Whatever is signed from now on by people who have heard everything in both, on devices that are theirs in both, it comes out the same, on every screen: who is there for certain, who is not, and what is undecided. (Words about devices are left out, and that somebody hands the document on: that shows a recovery secret, and whose it is follows from what was said about devices.) -/
def RIGHTS_40 : Prop := Alike_ a L ∧
  ∀ me h k p w (F : List Record), Timely (F.map .record ++ h) → Timely (F.map .record ++ k) → a.Undisputed h p → a.Undisputed k p → (∀ v, a.now h v p .manage ↔ a.now k v p .manage) → (∀ o, a.owner h p o ↔ a.owner k p o) →
    a.NoWish h p → a.NoWish k p → (∀ f ∈ F, f.doc = home ∧ f.part = a.saidIn p .manage ∧ ∀ r, Here h r ∨ Here k r → r.name ≠ f.name ∧ f.name ∉ r.told ∧ (r.isWord → Near f.part r.part → r.name ∈ f.heard)) →
    (∀ f ∈ F, a.acts h f.who f.device ∧ a.acts k f.who f.device ∧ f.shown = none ∧ ∀ v, f.body = .says v → v.lone = true) → a.Entitled (F.map .record ++ h) w p → a.Entitled (F.map .record ++ k) w p →
      ∀ v, let one := L.manages (L.on me (F.map .record ++ h)) w p v; let other := L.manages (L.on me (F.map .record ++ k)) w p v; (one = .yes ↔ other = .yes) ∧ (one = .no ↔ other = .no)

/-- **Whoever says that they manage no more is off the list at once**, where all are equal, alone, also where everything else takes several, and also whoever owns the document: then it is nobody's (RIGHTS-31). They had heard everything, nothing was open, and somebody else is there. From then on nothing is open, and everybody else is there as before. So nobody waits for whoever has gone: as many as it takes can go on, or all who are left (`Deciding.Enough`). -/
def RIGHTS_31_stops : Prop := ∀ {h p s l}, Timely h → a.Undisputed h p → a.now h s.who p .manage → (∃ u, u ≠ s.who ∧ a.now h u p .manage) → s.part = a.saidIn p .manage → s.body = .says (.stop s.who .manage l) → a.Proper h s .manage →
  let k := .record s :: h; ¬ a.now k s.who p .manage ∧ a.Undisputed k p ∧ (∀ u, u ≠ s.who → (a.now k u p .manage ↔ a.now h u p .manage)) ∧ ¬ a.owner k p (some s.who)

/-! ## Before somebody is put out, or leaves

    These say what is told first. **That it is done once somebody says so again, knowing what they were told, and with just the list that they chose, is for whoever writes** (the third layer). No library signs anything yet, and one that only ever warns keeps all of this. -/

/-- These people sign something, one after the other, and then this person is out, and nothing is open. -/
def Deciding.Ousts (h : List Fact) (p : Part) (v : Who) (D : List Who) (l : List Fact) : Prop := v ∉ D ∧ a.Signs D p h l ∧ (∀ u, ¬ a.open_ (l ++ h) u p .manage) ∧ ¬ a.now (l ++ h) v p .manage
/-- **Whoever is put out can afterwards make it undecided again who manages, whatever the others do** (RIGHTS-45). They can be put out: there is something that the others can sign for that. But whatever it is, there are words that this person can still sign afterwards, alone and with friends whom they invent, that claim to be older, and after which somebody's place is open. (As in `Deciding.Late` these are no words about one's own devices, nor any by which a first place goes on.) -/
def Deciding.Stuck (h : List Fact) (p : Part) (v : Who) : Prop := (∃ D l, a.Ousts h p v D l) ∧ ∀ D l, a.Ousts h p v D l →
  ∃ T : List Record, (∀ t ∈ T, t.doc = home ∧ (t.who = v ∨ ∀ x, ¬ a.Had (l ++ h) t.who x) ∧ ∀ v, t.body = .says v → v.sways = false ∧ v.passes = false) ∧ (∀ t ∈ T, ∀ r, Here (l ++ h) r → r.name ≠ t.name ∧ t.name ∉ r.told) ∧ Timely (T.map .record ++ (l ++ h)) ∧ ∃ u, a.open_ (T.map .record ++ (l ++ h)) u p .manage
/-- It asks that somebody manages no more: that they are put out, or that whoever asks leaves. Of whom, and where. -/
def Request.ousts (me : Who) : Request → Option (Who × Part)
  | .remove v p .manage _ | .say p (.stop v .manage _) => some (v, p)
  | .say p (.leave ..) => some (me, p)
  | _ => none
/-- What this person decided about others, that is in force: whom they let in, whom they put out. -/
def Deciding.Decided (h : List Fact) (p : Part) (v : Who) (r : Record) : Prop := Here h r ∧ r.who = v ∧ Near p r.part ∧ a.counts h r ∧ ∃ w q, r.body = .says w ∧ q ≠ v ∧ (w.gives q ∨ ∃ x l, w = .stop q x l)
/-- **Whoever is about to put somebody out is told first whom they had let in, and whom they had put out** (RIGHTS-19), as far as that is known here and in force. It names each of these words, and so the application can ask of each whether it stands. Nothing is signed before that. -/
def RIGHTS_19 : Prop := ∀ me h p win v q d, Timely h → a.now h me.who p .manage → a.saidIn p .manage = p → q.ousts me.who = some (v, p) → me.who ≠ v → (∃ r, a.Decided h p v r) →
  ∃ bs ns, L.ask (L.on me h) win q d = .first bs ∧ .alsoChanges ns ∈ bs ∧ ∀ n, n ∈ ns ↔ ∃ r, a.Decided h p v r ∧ r.name = n
/-- **Whoever puts out somebody whom nobody can be rid of for certain is told so beforehand** (RIGHTS-45), and nobody is told so for nothing. That an application then offers to go on in a new document is up to it. -/
def RIGHTS_45 : Prop := ∀ me h p win v q d, Timely h → a.now h me.who p .manage → a.saidIn p .manage = p → q.ousts me.who = some (v, p) → me.who ≠ v →
  ((∃ bs, L.ask (L.on me h) win q d = .first bs ∧ .couldDispute v ∈ bs) ↔ a.Stuck h p v)
/-- **This person can take somebody's place away with one word about their own devices**, such as that they begin again, or that a phone is out: whoever lives by a word that they had said on it. Nobody else has to agree, and it makes no difference whether they were put out. -/
def Deciding.Sweeps (h : List Fact) (p : Part) (v : Who) : Prop := ∃ u, u ≠ v ∧ a.now h u p .manage ∧ ∃ s : Record, s.doc = home ∧ s.who = v ∧ (∃ w, s.body = .says w ∧ w.sways = true) ∧ ¬ a.now (.record s :: h) u p .manage
/-- **Whoever puts somebody out by whose word others are there is told so beforehand, and so is whoever leaves** (RIGHTS-45), and nobody is told so for nothing. **Whoever began a document alone can always do it** (`Small.founder_sweeps`): he was put out years ago, begins again with his own recovery secret, lists nothing, and nobody ever let anybody in. That is how it has to be as long as nobody else vouches for anything: a thief who let himself in on his stolen phone, and put him out, leaves the very same
    history (question 9). So the application offers to go on in a new document, which those who stay begin together. -/
def RIGHTS_45_devices : Prop := ∀ me h p win v q d, Timely h → a.saidIn p .manage = p → q.ousts me.who = some (v, p) →
  ((∃ bs, L.ask (L.on me h) win q d = .first bs ∧ .couldTake v ∈ bs) ↔ a.Sweeps h p v)
/-- **The last who can manage is told so before they leave** (RIGHTS-14). Whoever is on the list and has no device any more, because they left or lost them all, is no reason not to say so. And if all leave at once, that did not work: somebody is still there, or may be, and each of these can still do something about it. (`Deciding.Frank.mends` and `Deciding.Clear.together` say what.) -/
def RIGHTS_14_told : Prop := (∀ me h p win q d, Timely h → a.now h me.who p .manage → (∀ v, a.now h v p .manage ∨ a.open_ h v p .manage → v = me.who ∨ ∀ d, ¬ a.acts h v d) → a.saidIn p .manage = p → q.ousts me.who = some (me.who, p) →
    ∃ bs, L.ask (L.on me h) win q d = .first bs ∧ .lastWhoCan .manage ∈ bs) ∧
  ∀ me h p w, Timely h → a.Entitled h w p → ∃ v, L.manages (L.on me h) w p v ≠ .no
end
end Ecrdt.One
