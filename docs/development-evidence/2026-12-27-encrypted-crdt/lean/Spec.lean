import Meaning
/-! The requirements as statements about any library whatever. Each has the number it has in the lists.
    A history is any list of genuine facts, so nothing here assumes that anybody is honest.

    This small world leaves things out, and a library that has them needs more grounds than are given here. No item contains another: what was
    typed inside a note is an item of its own, and deleting or erasing the note does not hide it (`Types` deals with containers, and SECRET-38 with
    what is written inside erased text). Nothing ever moves to another part or document. There are no limits on size, no claims that somebody has to
    grant, no conditions that an author sets, and no closing of a document. Where those exist an act can be refused or wait on their account, and
    `Good`, `Bad` and GO_1 have to say so.
    There is no time. So the application has set no limit on how long anybody may be away, none after which a deletion cannot be undone, and none after
    which work that was thrown out cannot be taken in again. Nobody says that everything up to a point is settled. Nothing that a late act could need
    ever goes, and nothing is under a duty to be kept.
    One person began the document and stands first for good. They alone give and end rights, and erase. -/
namespace Ecrdt
variable (L : Library)

/-- The library answers the same from two states to everyone who asks. -/
structure Alike (s t : L.State) : Prop where
  verdict : ∀ e, L.verdict s e = L.verdict t e
  cell : ∀ n, L.cell s n = L.cell t n
  shows : ∀ n c, L.shows s n c = L.shows t n c
  page : ∀ p, L.page s p = L.page t p
  credits : ∀ n w, L.credits s n w = L.credits t n w
  final : ∀ e, L.final s e = L.final t e
  gap : ∀ n, L.gap s n = L.gap t n
  clashes : ∀ w, L.clashes s w = L.clashes t w
  puzzled : ∀ p, L.puzzled s p = L.puzzled t p
  sealedTo : ∀ p w, L.sealedTo s p w = L.sealedTo t p w
  give : ∀ w f, f ∈ L.give s w ↔ f ∈ L.give t w
  digest : ∀ me w f, L.digest me s w f = L.digest me t w f
/-- And to `me`, whose device it is, about their own writing, drafts included. -/
structure AlikeFor (me : Who) (s t : L.State) : Prop extends Alike L s t where
  mine : ∀ e c, L.mine me s e c = L.mine me t e c

abbrev Accepted (h : List Fact) (e : Edit) : Prop := L.verdict (L.on h) e = .accepted
abbrev Refused (h : List Fact) (e : Edit) : Prop := (L.verdict (L.on h) e).isRefused = true
abbrev Waits (h : List Fact) (e : Edit) : Prop := (L.verdict (L.on h) e).isWaiting = true
abbrev Live (h : List Fact) (n : Name) : Prop := L.cell (L.on h) n ∈ [.present, .hidden, .erased]
/-- Everything `e` needs is there and counts, everything it covers is known, and its author has the rights that it takes. -/
def Ready (h : List Fact) (e : Edit) : Prop := WellMade e ∧ Straight h e ∧ (MayWrite h e ∧ MayReverse h e) ∧ (∀ n ∈ e.covers, Known h n) ∧
  ∀ n ∈ e.needs, ∃ x, Said h x ∧ x.name = n ∧ Accepted L h x

/-- Somebody brought item `n` back from the deletion `x`, or went on past `x` when they typed in the item or brought it back from another. -/
def Lifted (h : List Fact) (x : Edit) (n : Name) : Prop :=
  ∃ y, Said h y ∧ Accepted L h y ∧ ((x.name, n) ∈ y.reverses ∨ WentPast (Refused L) h y x n)

/-- The founder says yes, or no except for the acts listed, and has heard of the rules in `heard`. -/
def yes (name : Name) (w : Who) (p : Part) (k : Kind := .write) (heard : List Name := []) : Rule := { name, who := w, part := p, kind := k, allow := true, heard }
def no (name : Name) (w : Who) (p : Part) (known : List Name := []) (k : Kind := .write) (heard : List Name := []) : Rule :=
  { name, who := w, part := p, kind := k, allow := false, known, heard }

/-- Everything a device writes for its owner is the same in both states, letter for letter. -/
def SameWriting (me : Who) (s t : L.State) : Prop :=
  (∀ n new, L.write me s n new = L.write me t n new ∧ L.remove me s n new = L.remove me t n new ∧
    L.bringBack me s n new = L.bringBack me t n new ∧ L.erase me s n new = L.erase me t n new) ∧
  ∀ w p new, L.dismiss s w p new = L.dismiss t w p new ∧ L.shut s w p new = L.shut t w p new ∧
    ∀ list, L.discard s w p new list = L.discard t w p new list ∧ ∀ k past, L.letIn s w p k past new list = L.letIn t w p k past new list

/-! ## Edits -/

/-- Sealed, carried or repeated differently, it is the same edit. -/
def EDIT_1 : Prop := ∀ ps p k w,
  Alike L (L.after (ps ++ [p, { p with key := k, label := w }])) (L.after (ps ++ [p]))
/-- Two acts alike in everything but identity are two items. Erasing one leaves the other.
    That two acts always do get two identities is assumption 1, and is not shown here. -/
def EDIT_2 : Prop := ∀ h a m, let b := { a with name := m }
  Said h a → Said h b → a.makes = true → Accepted L h a → Accepted L h b →
  (∃ x, Said h x ∧ Accepted L h x ∧ a.name ∈ x.erases) → (∀ y, Said h y → m ∉ y.hides ∧ m ∉ y.erases) →
  L.cell (L.on h) a.name = .erased ∧ L.cell (L.on h) m = .present
/-- Whatever hides an item is an act that counts, names it, and has not been lifted from it. Erasing likewise. -/
def EDIT_4 : Prop := ∀ h n,
  (L.cell (L.on h) n = .hidden → ∃ x, Said h x ∧ Accepted L h x ∧ n ∈ x.hides ∧ ¬ Lifted L h x n) ∧
  (L.cell (L.on h) n = .erased → ∃ x, Said h x ∧ Accepted L h x ∧ n ∈ x.erases)
/-- An edit made for another document is refused. And nothing made for another one, neither an edit nor a permission nor a draft, changes anything that
    anybody is given or told here. That it is not kept either is `LOCAL_13`. Nothing moves in this world. Where something can, work on what has openly
    moved here is an exception (GO-24, MOVE-2). -/
def EDIT_7 : Prop := (∀ h e, e.doc ≠ home → Refused L h e) ∧ ∀ h k f me, foreign f = true → AlikeFor L me (L.on (h ++ f :: k)) (L.on (h ++ k))
/-- A false claim to undo one's own work is refused, not taken as a plain deletion. -/
def EDIT_8 : Prop := ∀ h e x, Said h x → e.undoes = some x.name → x.author ≠ e.author → Refused L h e
/-- Every effect of an act that counts, and no other. An item on view is one nobody erased, with every deletion lifted from it. -/
def EDIT_9 : Prop := ∀ h n, Live L h n →
  (L.cell (L.on h) n = .erased ↔ ∃ x, Said h x ∧ Accepted L h x ∧ n ∈ x.erases) ∧
  (L.cell (L.on h) n = .present ↔ ∀ x, Said h x → Accepted L h x → n ∉ x.erases ∧ (n ∈ x.hides → Lifted L h x n))
/-- An item is credited to the author of the act that made it, and to nobody else. -/
def EDIT_10 : Prop := ∀ h n w, L.credits (L.on h) n w = true ↔ ∃ x, Said h x ∧ x.name = n ∧ x.makes = true ∧ Accepted L h x ∧ x.author = w
/-- A page lists exactly the items on view in its part, for every history there could be.
    With `EDIT_9` that is what the edits that count now add up to. Also TYPE-3. -/
def TYPE_1 : Prop := ∀ h p n, n ∈ L.page (L.on h) p ↔
  L.cell (L.on h) n = .present ∧ ∃ x, Said h x ∧ x.name = n ∧ x.makes = true ∧ Accepted L h x ∧ x.part = p
/-- An act that is really an undo undoes its author's own work. -/
def UNDO_1 : Prop := ∀ h e x, Said h x → e.undoes = some x.name → Accepted L h e → x.author = e.author
/-- Reversing the only deletion of an item brings back the same item, whoever deleted it. Who may do that is part of `RIGHTS_1` and `UNDO_7`. -/
def UNDO_4 : Prop := ∀ h x d r, OneName (.said r :: h) → Said h x → L.cell (L.on h) x.name = .hidden →
  (∀ y, Said h y → x.name ∈ y.hides → y = d) → (∀ y, Said h y → x.name ∉ y.erases) → x.name ∉ r.covers → (d.name, x.name) ∈ r.reverses →
  Accepted L (.said r :: h) r → L.cell (L.on (.said r :: h)) x.name = .present
/-- `g` has the acts of `h`, and rules about part `p` that a device could have had at one time: with each of them all that is here and that its maker had
    heard of. -/
def Could (h g : List Fact) (p : Part) : Prop := (∀ x, Said g x ↔ Said h x) ∧
  ∀ r, Ruled g r → Ruled h r ∧ r.part = p ∧ (r.On p → ∀ n ∈ r.heard, Heard h p n → Heard g p n)
/-- Whoever may read what was deleted there can bring it back (`EDIT_15`), and nobody else can (`RIGHTS_1`). Nor does anybody get to see it by typing in the
    item and saying something false about what they had heard of. Think of every state that a device could have been in when it had the permission that they
    cite. If in none of these they could read there while the deletion `x` was refused, `x` goes on hiding the item, whatever they say in a new act. -/
def UNDO_7 : Prop := ∀ h x y n, OneName (.said y :: h) → (∀ z, Said h z → y.name ∉ z.names) → Said h x → Accepted L h x → n ∈ x.hides → ¬ Lifted L h x n →
  x.name ∉ y.lifts →
  (∀ g, Could h g x.part → (∀ m ∈ y.permits, Heard h x.part m → Heard g x.part m) → Allowed g y.author x.part .read none → ¬ Refused L g x) →
  L.cell (L.on (.said y :: h)) n ≠ .present

/-! ## Agreement -/

def MERGE_1 : Prop := ∀ ps qs, Same (unpack ps) (unpack qs) → ∀ e, L.verdict (L.after ps) e = L.verdict (L.after qs) e
/-- The same pages, in the same order, from the same people, with the same content. -/
def MERGE_2 : Prop := ∀ ps qs, Same (unpack ps) (unpack qs) → (∀ p, L.page (L.after ps) p = L.page (L.after qs) p) ∧
  ∀ n, L.cell (L.after ps) n = L.cell (L.after qs) n ∧ (∀ c, L.shows (L.after ps) n c = L.shows (L.after qs) n c) ∧
    ∀ w, L.credits (L.after ps) n w = L.credits (L.after qs) n w
/-- Two items stand in one order wherever both are on view, whatever else anybody has or has lost. Nothing moves an item in this small world.
    What was typed inside an item stands below it. Where else something goes is left open here, and `Order` deals with it. -/
def SEQ_1 : Prop := (∀ h k p a b, OneName (h ++ k) → [a, b].Sublist (L.page (L.on h) p) → a ∈ L.page (L.on k) p → b ∈ L.page (L.on k) p →
    [a, b].Sublist (L.page (L.on k) p)) ∧
  ∀ h p x n, Said h x → Accepted L h x → n ∈ x.needs → n ∈ L.page (L.on h) p → x.name ∈ L.page (L.on h) p → [n, x.name].Sublist (L.page (L.on h) p)
/-- Whatever arrives next is treated alike too. And two devices with the same evidence write the same for their owner, letter for letter, whatever came
    first. Otherwise a removal, say, would tell everybody in what order its maker had received things. -/
def MERGE_3 : Prop := ∀ ps qs, Same (unpack ps) (unpack qs) → ∀ rest me, let s := L.goOn (L.after ps) rest; let t := L.goOn (L.after qs) rest
  AlikeFor L me s t ∧ SameWriting L me s t
/-- What is already here changes nothing when it comes again, alone or in a bundle. Nothing is listed twice, and neither the stored copy of a device
    nor its reply to anybody holds a fact twice, whatever the device went through. -/
def MERGE_4 : Prop := (∀ ps p, (∀ f ∈ p.facts, f ∈ unpack ps) → Alike L (L.after (ps ++ [p])) (L.after ps)) ∧
  (∀ h p, (L.page (L.on h) p).Nodup) ∧ ∀ steps me, let s := L.live me L.start steps; (L.pack s).facts.Nodup ∧ ∀ w, (L.give s w).Nodup
/-- A cheat tells two people different things first. Once they have everything, they agree. -/
def MERGE_5 : Prop := ∀ honest toldAlice toldBob : List Parcel,
  Alike L (L.after (toldAlice ++ honest ++ toldBob)) (L.after (toldBob ++ honest ++ toldAlice))
def MERGE_6 : Prop := ∀ ps w k, Alike L (L.after (ps.map fun p => { p with label := w, key := k })) (L.after ps)
def MERGE_7 : Prop := ∀ ps qs, (∀ p, p ∈ ps ↔ p ∈ qs) → Alike L (L.after ps) (L.after qs)
/-- `w` holds some right in this part. -/
def Holds_in (h : List Fact) (w : Who) (p : Part) : Prop := ∃ k, Allowed h w p k none
def Both (h : List Fact) (me you : Who) (p : Part) : Prop := Holds_in h me p ∧ Holds_in h you p
/-- They find no difference exactly when they have the same acts, rules and unreadable records about every part in which both hold a right,
    as far as either of them knows, however each came by it and tidied it. Drafts, damage and content that has not arrived never show. -/
def MERGE_8 : Prop := ∀ a b me you, let h := taken a; let k := taken b
  (∀ f, L.digest me (L.live me L.start a) you f = L.digest you (L.live you L.start b) me f) ↔
  ∀ p, Both h me you p ∨ Both k me you p → ∀ f, place f = some p → (f ∈ h ↔ f ∈ k)
/-- Nothing here was waiting to hear of `x`. An act that covers several things waits until all of them are known. -/
def Unawaited (h : List Fact) (x : Edit) : Prop := ∀ y, Said h y → x.name ∉ y.covers
/-- An act that does not count changes nothing that was already settled about other items. -/
def MERGE_9 : Prop := ∀ h x, OneName (.said x :: h) → ¬ Accepted L (.said x :: h) x → Unawaited h x → ∀ n, n ≠ x.name →
  Live L h n → L.cell (L.on (.said x :: h)) n = L.cell (L.on h) n
/-- A statement about permission counts the same wherever it arrives. -/
def MERGE_10 : Prop := ∀ h k r, Alike L (L.on (.rule r :: h ++ k)) (L.on (h ++ .rule r :: k))
/-- Starting from one's own stored copy is as good as having received everything, whatever arrives afterwards. -/
def MERGE_11 : Prop := ∀ steps me later, OneName (taken steps ++ unpack later) →
  AlikeFor L me (L.goOn (L.take L.start (L.pack (L.live me L.start steps))) later) (L.goOn (L.on (taken steps)) later)
/-- What someone holds who holds only part `p`. Even the content of the other parts is missing. -/
def onlyPart (h : List Fact) (p : Part) : List Fact := h.filter fun
  | .said x | .draft x _ | .newer x => x.part == p
  | .rule r => r.part == p
  | .content n _ _ => h.any fun | .said x => x.name == n && x.part == p && x.doc == home | _ => false
  | _ => true
/-- Nothing in part `p` rests on, or covers, anything elsewhere. -/
def Separate (h : List Fact) (p : Part) : Prop :=
  ∀ y, Said h y → y.part = p → (∀ z, Under h y z → z.part = p) ∧ ∀ z, Said h z → z.name ∈ y.names → z.part = p
/-- Item `n` belongs to part `p` and to no other. -/
def Within (h : List Fact) (n : Name) (p : Part) : Prop := ∀ x, Said h x → x.name = n → x.part = p
/-- A separate part answers for itself: the same decisions, the same page in the same order, the same content. Also APP-5. -/
def MERGE_12 : Prop := ∀ h p, OneName h → Separate h p → (∀ e, Said h e → e.part = p → (Accepted L (onlyPart h p) e ↔ Accepted L h e)) ∧
  L.page (L.on (onlyPart h p)) p = L.page (L.on h) p ∧
  ∀ n, Within h n p → L.cell (L.on (onlyPart h p)) n = L.cell (L.on h) n ∧ ∀ c, L.shows (L.on (onlyPart h p)) n c = L.shows (L.on h) n c
/-- Decisions need no content, so nobody's right to read can change one. -/
def notContent : Fact → Bool | .content .. => false | .draft .. => false | _ => true
def MERGE_13 : Prop := ∀ h e, L.verdict (L.on (h.filter notContent)) e = L.verdict (L.on h) e
/-- A yes means exactly what `Good` says about all the evidence, and a no exactly what `Bad` says. -/
def MERGE_14 : Prop := ∀ h e, (Accepted L h e ↔ Good h e) ∧ (Refused L h e ↔ Bad h e)

/-! ## Honest answers -/

def KNOW_1 : Prop := ∀ h e n, n ∈ e.names → ¬ Known h n → ¬ Accepted L h e
/-- A refusal always has grounds in what is there. Something missing is never one of them. So an act that cites a permission which has not arrived is
    not refused for want of a right, whatever was refused before, unless another permission that covers it is here. And one that brings back what somebody else
    deleted is not refused because its author is not known to read what was deleted there. Both wait. So does whatever somebody who is out writes under
    a permission that they made up. It waits for ever, and never counts (`RIGHTS_6`). -/
def KNOW_2 : Prop := (∀ h e, Refused L h e → Bad h e) ∧ ∀ h e, WellMade e → Straight h e → e.needs = [] →
  (¬ Granted h e.author e.part .write e.cited ∧ ∃ m ∈ e.permits, ¬ Arrived h e.author e.part m) ∨ (MayWrite h e ∧ ¬ MayReverse h e) → Waits L h e
/-- Damaged input leaves every answer as it was, so the intact copy can still count. Also CHEAT-9. -/
def KNOW_3 : Prop := ∀ ps qs k, Alike L (L.after (ps ++ { facts := [.junk k] } :: qs)) (L.after (ps ++ qs))

/-- One permitted act inside one item: unknown means wait, excluded means no, and deleted is still an answer. -/
def KNOW_4 : Prop := ∀ h e n, OneName h → WellMade e → e.covers = [] → MayWrite h e → e.needs = [n] →
  (¬ Known h n → Waits L h e) ∧ (L.cell (L.on h) n = .excluded → Refused L h e) ∧ (Live L h n → Accepted L h e)
/-- What each reason claims. -/
def Holds (h : List Fact) (e : Edit) : Why → Prop
  | .elsewhere => e.doc ≠ home
  | .malformed => ¬ WellMade e
  | .falseClaim => ¬ Straight h e
  | .notAllowed => Out h e .write
  | .restsOnRefused => ∃ x, Said h x ∧ x.name ∈ e.needs ∧ Bad h x
  | .noPermissionYet => ¬ Granted h e.author e.part .write e.cited ∨ ¬ MayReverse h e
  | .missing => (∃ n ∈ e.covers, ¬ Known h n) ∨ ∃ n ∈ e.needs, ∀ x, Said h x → x.name = n → ¬ Good h x
/-- Whatever reason is given is true, and a refusal is never put down to something that has not arrived. -/
def KNOW_5 : Prop := ∀ h e why, (L.verdict (L.on h) e = .refused why ∨ L.verdict (L.on h) e = .waiting why → Holds h e why) ∧
  (L.verdict (L.on h) e = .refused why → why ≠ .missing ∧ why ≠ .noPermissionYet)
/-- The founder's own work that rests on nothing is settled at once and called so. That is only because the founder here can never hand the first
    place on. Where they can, their work is settled once it is certain that no handing over leaves it out (RIGHTS-34).
    Everyone else's stays open while the founder can still refuse it, and is called open. -/
def KNOW_6 : Prop := (∀ h e, Accepted L h e → e.author = founder → e.needs = [] → L.final (L.on h) e = true) ∧
  ∀ h e, Accepted L h e → e.author ≠ founder → L.final (L.on h) e = false ∧ ∃ later, ¬ Accepted L (h ++ later) e
def KNOW_7 : Prop := ∀ h e, L.final (L.on h) e = true → ∀ later, OneName (h ++ later) → L.verdict (L.on (h ++ later)) e = L.verdict (L.on h) e
/-- What is said about an item is exactly what is known of whoever made it. -/
def KNOW_8 : Prop := ∀ h n, let made := fun x => Said h x ∧ x.name = n ∧ x.makes = true
  (L.cell (L.on h) n = .unknown ↔ ∀ x, ¬ made x) ∧ (Live L h n ↔ ∃ x, made x ∧ Accepted L h x) ∧
  (L.cell (L.on h) n = .excluded ↔ (∃ x, made x ∧ Refused L h x) ∧ ∀ x, made x → ¬ Accepted L h x)
/-- Something is reported missing exactly when something here names it and it has not arrived: an act as something seen, needed or covered, a rule as
    something that somebody had heard of. An act counts for this only if its author may make it and nothing refuses it, and a rule only if it is the founder's,
    so nobody without a right can put this on anybody's screen. Having merely been seen or heard of holds nothing up (`RIGHTS_38`). A record that this
    release cannot read counts as not arrived.
    And whatever somebody types says which act it follows, if there is one in that part that counts for them: one that no other act which counts there
    follows or names. Whatever else they had seen is not told. That holds as long as nobody mentions an act before it exists. Here everything that a device
    holds was on its screen. Where it was not, only what was has to be named (EDIT-14). -/
def KNOW_12 : Prop := (∀ h n, L.gap (L.on h) n = true ↔
    (∃ x, Said h x ∧ MayWrite h x ∧ ¬ Refused L h x ∧ ((x.after = some n ∨ n ∈ x.names) ∧ ¬ Known h n ∨ n ∈ x.heard ∧ ¬ Heard h x.part n)) ∨
    ∃ r p, Ruled h r ∧ r.On p ∧ n ∈ r.heard ∧ ¬ Heard h p n) ∧
  (∀ h n (e : Edit), L.verdict (L.on h) { e with after := some n } = L.verdict (L.on h) { e with after := none }) ∧
  ∀ steps me n new x, let h := taken steps; let e := L.write me (L.live me L.start steps) n new
    OneName h → (∀ y, Said h y → ∀ m, y.after = some m → m < y.name) → Said h x → x.part = e.part → Accepted L h x →
    ∃ m, e.after = some m ∧ (∃ y, Said h y ∧ y.name = m ∧ y.part = e.part ∧ Accepted L h y) ∧
      ∀ y, Said h y → y.part = e.part → Accepted L h y → y.after ≠ some m ∧ m ∉ y.names

/-! ## Carrying on -/

/-- What an act needs is enough, and nothing else matters. -/
def GO_1 : Prop := (∀ h e, Ready L h e → Accepted L h e) ∧
  ∀ h e x, ¬ Mentions h e x.name → (Accepted L (.said x :: h) e ↔ Accepted L h e) ∧ (Refused L (.said x :: h) e ↔ Refused L h e)
/-- However many of an author's acts are lost or refused, one that does not mention them fares as it did. -/
def GO_3 : Prop := ∀ h e, ∀ lost : List Edit, (∀ x ∈ lost, x.author = e.author ∧ ¬ Mentions h e x.name) →
  (Accepted L (lost.map .said ++ h) e ↔ Accepted L h e)
/-- After a refusal the same permission still serves. No new statement by anyone is involved. -/
def GO_4 : Prop := ∀ h e x, Refused L h x → x.author = e.author → Ready L h e → Accepted L h e
/-- Following on from a faulty act does not taint one. -/
def GO_5 : Prop := ∀ h e x, ¬ Accepted L (.said x :: h) x → e.after = some x.name → ¬ Mentions h e x.name →
  (Accepted L (.said x :: h) e ↔ Accepted L h e)
/-- An act its author never mentioned is no reason to refuse. -/
def GO_6 : Prop := ∀ h e x, ¬ Mentions h e x.name → Refused L (.said x :: h) e → Refused L h e
/-- With a contradiction on record, whoever has what they need still goes on. -/
def GO_13 : Prop := ∀ h w e, L.clashes (L.on h) w = true → Ready L h e → Accepted L h e
/-- Whatever was said before, the one in charge can settle it. It may take two rules, if the act also brings something back. -/
def GO_14 : Prop := ∀ h e, WellMade e → Straight h e → (∀ n ∈ e.covers, Known h n) → e.needs = [] → ∃ rs : List Rule, Accepted L (rs.map .rule ++ h) e
/-- Settling leaves both versions on record. -/
def GO_15 : Prop := ∀ h r d, Ruled h d → L.holds (L.take (L.on h) { facts := [.rule r] }) (.rule d) = true
/-- Whatever is withheld or undecided elsewhere, a separate part looks the same. -/
def GO_16 : Prop := ∀ h k p, OneName h → OneName k → Separate h p → Separate k p → onlyPart h p = onlyPart k p →
  L.page (L.on h) p = L.page (L.on k) p ∧ ∀ n, Within h n p → Within k n p →
    L.cell (L.on h) n = L.cell (L.on k) n ∧ ∀ c, L.shows (L.on h) n c = L.shows (L.on k) n c
def notContentOf (m : Name) : Fact → Bool | .content k _ _ => k != m | _ => true
def GO_18 : Prop := ∀ h m n c, n ≠ m → L.shows (L.on (h.filter (notContentOf m))) n c = L.shows (L.on h) n c

/-! ## Contradictions -/

/-- One gives a right and the other ends it, both by one person, and neither maker had heard of the other. The ending prevails, whichever arrives first,
    until somebody who has heard of it settles the matter (`RIGHTS_12`, `SECRET_17`). It says nothing about good or bad faith: Alice lets Bob in on a device
    that was put back to last week, and has not heard there that she had put him out. -/
def Contradicts (r d : Rule) : Prop :=
  d.by_ = r.by_ ∧ d.who = r.who ∧ d.part = r.part ∧ d.kind = r.kind ∧ d.allow ≠ r.allow ∧ r.name ∉ d.heard ∧ d.name ∉ r.heard
/-- Noticed whenever both are here. Whether somebody has settled it since is not said. -/
def CHEAT_1 : Prop := ∀ h r d, Ruled h r → Ruled h d → Contradicts r d → L.clashes (L.on h) r.by_ = true
/-- Only the person who made both statements is named. The two are the evidence, and whoever is given them can check it (`CHEAT_1`). -/
def CHEAT_2 : Prop := ∀ h w, L.clashes (L.on h) w = true → ∃ r d, Ruled h r ∧ Ruled h d ∧ r.by_ = w ∧ Contradicts r d
/-- The rule is about a right that `y` takes: to change that part, or if `y` brings back what somebody else deleted, also to read there. -/
def Touches (h : List Fact) (r : Rule) (y : Edit) : Prop := About r y.author y.part .write ∨ (About r y.author y.part .read ∧ Recalls h y)
/-- A statement, contradictory or not, touches only work that used that right. -/
def CHEAT_3 : Prop := ∀ h e r, (∀ y, Under h e y → ¬ Touches h r y) → (Accepted L (.rule r :: h) e ↔ Accepted L h e)
/-- If two people were told different stories about a part in which both hold a right, comparing what they have shows it, even after both have
    tidied up. A story about any other part stays where it is. -/
def CHEAT_4 : Prop := ∀ a b me you p f, Both (taken a) me you p ∨ Both (taken b) me you p → place f = some p → ¬ (f ∈ taken a ↔ f ∈ taken b) →
  ∃ g, L.digest me (L.live me L.start a) you g ≠ L.digest you (L.live you L.start b) me g
/-- Work accepted on one side of a split stays accepted when the other side brings no refusal. -/
def CHEAT_5 : Prop := ∀ a b e, OneName (a ++ b) → (∀ r, Ruled b r → r.allow = true) → Accepted L a e → Accepted L (a ++ b) e
/-- As long as nobody has opened one lock two ways, two readers never see different contents for one item. -/
def CHEAT_6 : Prop := ∀ h k n c c', OneName (h ++ k) → OneOpening (h ++ k) → L.shows (L.on h) n c = true → L.shows (L.on k) n c' = true → c = c'
/-- Item `n` is on view, and `c` is the content that opens its author's lock, and is here. -/
def Shown (h : List Fact) (n : Name) (c : Content) : Prop :=
  L.cell (L.on h) n = .present ∧ ∃ x s, Said h x ∧ x.name = n ∧ x.makes = true ∧ Accepted L h x ∧ Fact.content n c s ∈ h ∧ x.lock = c + s
/-- An item shows exactly that. -/
def CHEAT_7 : Prop := ∀ h n c, L.shows (L.on h) n c = true ↔ Shown L h n c
/-- A restored copy goes on from an old point. Both continuations count, and nobody has to approve. The same for two devices of the founder that each give
    a permission without having heard of the other's, or each end a right: nothing is called a contradiction. And whatever counts under one of two
    permissions counts with both. -/
def CHEAT_8 : Prop :=
  (∀ h a b, a.author = b.author → a.after = b.after → a.name ≠ b.name → Ready L h a → Ready L h b → Accepted L h a ∧ Accepted L h b) ∧
  ∀ h (a b : Rule), a.allow = b.allow → (∀ w, L.clashes (L.on [.rule a, .rule b]) w = false) ∧
    (a.allow = true → ∀ e, Accepted L (.rule a :: h) e ∨ Accepted L (.rule b :: h) e → Accepted L (.rule a :: .rule b :: h) e)

/-! ## Permission -/

/-- The same history with other contents behind the same locks, and in the drafts they came from. `g` says which other content. -/
def swap (n : Name) (g : Content → Content) : Fact → Fact
  | .content m c s => if m = n then .content m (g c) (c + s - g c) else .content m c s
  | .draft e c => if e.name = n then .draft e (g c) else .draft e c
  | f => f
def swapStep (n : Name) (g : Content → Content) : Step → Step
  | .take p => .take { p with facts := p.facts.map (swap n g) }
  | .forget => .forget
/-- The right was for that part. Whoever brings back what somebody else deleted may read what was deleted there, so nobody gets to read it that way.
    And nothing is hidden or erased from outside its part. -/
def RIGHTS_1 : Prop := (∀ h e, Accepted L h e → MayWrite h e ∧ MayReverse h e) ∧
  ∀ h y, OneName h → Said h y → L.cell (L.on h) y.name = .hidden ∨ L.cell (L.on h) y.name = .erased →
    ∃ x, Said h x ∧ x.part = y.part ∧ y.name ∈ x.covers ∧ MayWrite h x
/-- A genuine act by someone never allowed is only that. -/
def RIGHTS_2 : Prop := ∀ h e, Said h e → ¬ Granted h e.author e.part .write none → ¬ Accepted L h e
/-- Permission to read never gives anybody the ability to change something. It matters for one thing only: whether somebody who may change a part
    can also bring back what others deleted there. -/
def RIGHTS_3 : Prop := ∀ h e r, r.kind = .read → (Accepted L (.rule r :: h) e → MayWrite h e) ∧
  ((∀ y, Under h e y → ¬ Recalls h y) → (Accepted L (.rule r :: h) e ↔ Accepted L h e))
def RIGHTS_5 : Prop := ∀ ps qs, Same (unpack ps) (unpack qs) → ∀ p w, L.sealedTo (L.after ps) p w = L.sealedTo (L.after qs) p w
/-- `d` ended the right of `e`'s author to change that part, no other ending took its place, and it does not honour `e`. -/
def Against (h : List Fact) (e : Edit) (d : Rule) : Prop := Ending h e.author e.part .write d ∧ e.name ∉ d.known
/-- There is such an ending, and nobody who gave a permission that covers `e` had heard of every one of them. -/
def CutOff (h : List Fact) (e : Edit) : Prop := e.author ≠ founder ∧ (∃ d, Against h e d) ∧
  ∀ r, Ruled h r → About r e.author e.part .write → r.allow = true → Covers r e.cited → ∃ d, Against h e d ∧ d.name ∉ r.heard
/-- Whatever the act says about what its author had seen, or had heard of. -/
def RIGHTS_6 : Prop := ∀ h e a l, CutOff h e → ¬ Accepted L h { e with after := a, heard := l }
/-- The stated fate of an act the removal does not account for is refusal, everywhere, once a permission that covers it is here, or every one that it
    cites. Until then it waits (`KNOW_2`), and it does not count then either. -/
def RIGHTS_7 : Prop := ∀ h e, CutOff h e →
  Granted h e.author e.part .write e.cited ∨ (∀ m ∈ e.permits, Arrived h e.author e.part m) → Refused L h e
def noDrafts : Step → Step
  | .take p => .take { p with facts := p.facts.filter fun | .draft .. => false | _ => true }
  | .forget => .forget
/-- No act and no rule here has this name, and all of them were there before it. -/
def Fresh (h : List Fact) (new : Name) : Prop := (∀ x, Acted h x → x.name < new) ∧ ∀ r, Ruled h r → r.name < new
/-- What a removal has to honour if whoever makes it has `h`: an act by that person in that part that is here and not shut out, and whatever all the
    endings before it honour, if there are any, whether or not it is here. -/
def Due (h : List Fact) (w : Who) (p : Part) (k : Kind) (n : Name) : Prop :=
  (∃ e, Said h e ∧ e.name = n ∧ e.author = w ∧ e.part = p ∧ ¬ Out h e k) ∨ (∃ c, Ending h w p k c) ∧ ∀ c, Ending h w p k c → n ∈ c.known
/-- Work the removal lists still counts, whoever's work it rests on. And whatever state a device is in, the removal it writes, from changing a part or
    from reading it, is a removal, and they are out. It lists only what is due, none twice. What an ending before it shuts out has to be left off, because
    the new one takes its place, and a second removal would bring back what the first had refused (`RIGHTS_36`).
    And it costs nobody anything of theirs that had arrived, not even what could not be judged yet. Whatever comes later, an act counts if it would have
    without the removal, and all that it takes from that person was due.
    In place of a list a real library can say "everything up to these acts of theirs", which keeps the removal small (COST-22). -/
def RIGHTS_8 : Prop := (∀ h e d, d.allow = false → Accepted L h e →
    (∀ y, Under h e y → Touches h d y → y.name ∈ d.known) → Accepted L (.rule d :: h) e) ∧
  ∀ steps me w p new, let h := taken steps; let s := L.live me L.start steps
    ∀ d k, (d, k) ∈ [(L.dismiss s w p new, Kind.write), (L.shut s w p new, .read)] →
    d = { name := new, who := w, part := p, kind := k, allow := false, known := d.known, heard := d.heard } ∧ d.known.Nodup ∧ (∀ n ∈ d.known, Due h w p k n) ∧
    (w ≠ founder → Fresh h new → ¬ Allowed (.rule d :: h) w p k none) ∧
    ∀ later e, Accepted L (h ++ later) e → (∀ y, Under (h ++ later) e y → Touches (h ++ later) d y → Due h w p k y.name) → Accepted L (.rule d :: (h ++ later)) e
/-- A word about somebody else changes nothing, however that word is later settled. Also RIGHTS-27. -/
def RIGHTS_9 : Prop := ∀ h e d, (∀ y, Under h e y → y.author ≠ d.who) → (Accepted L (.rule d :: h) e ↔ Accepted L h e)
/-- Losing one act never undoes another's deletion, and neither does losing one of the other things that deletion covers. Nor does a removal, if it takes
    nothing in that was shut out before and the removed person had not heard of it. One that openly takes something in can bring back an act of theirs, and
    that act an item. No removal that this library writes does that: the page of whoever makes it stays as it was, item by item. -/
def RIGHTS_10 : Prop := (∀ h x n, OneName (.said x :: h) → ¬ Accepted L (.said x :: h) x → n ≠ x.name →
    (L.cell (L.on h) n = .hidden → Unawaited h x → L.cell (L.on (.said x :: h)) n = .hidden) ∧
    (L.cell (L.on h) n = .erased → L.cell (L.on (.said x :: h)) n = .erased)) ∧
  (∀ h d y n, d.allow = false → Said h y → Accepted L h y → (∀ z, Under h y z → z.author ≠ d.who) →
    (n ∈ y.erases → L.cell (L.on (.rule d :: h)) n ≠ .present ∧ L.cell (L.on (.rule d :: h)) n ≠ .hidden) ∧
    (n ∈ y.hides → ¬ Lifted L h y n → (∀ z, Said h z → Accepted L (.rule d :: h) z → Accepted L h z ∧ (z.author = d.who → d.name ∉ z.told)) →
      L.cell (L.on (.rule d :: h)) n ≠ .present)) ∧
  ∀ steps me w p new, let h := taken steps; let s := L.live me L.start steps
    OneName h → Fresh h new → ∀ d ∈ [L.dismiss s w p new, L.shut s w p new], ∀ n, L.cell (L.on (.rule d :: h)) n = L.cell (L.on h) n
/-- `e` is by `me` under a new name, in the part where item `n` is. It mentions nothing from another part, neither an act nor a rule, and follows nothing
    that does not count. It cites at most two permissions that they were given there, and one to change that part that holds now, if there is any. Beyond
    that it holds only what `more` puts in. What it says that its author had heard of is in `RIGHTS_38`. What stands for the content of something typed is put
    in afterwards. -/
def Plain (h : List Fact) (me : Who) (n new : Name) (e : Edit) (more : Edit → Edit) : Prop :=
  e = more { name := new, author := me, part := e.part, permits := e.permits, heard := e.heard, after := e.after } ∧
  (∀ x, Said h x → x.name = n → e.part = x.part) ∧ (∀ m, e.after = some m → ∃ x, Said h x ∧ x.name = m ∧ x.part = e.part ∧ Accepted L h x) ∧
  e.permits.length ≤ 2 ∧ (∀ m ∈ e.permits, ∃ r k, Ruled h r ∧ About r me e.part k ∧ r.allow = true ∧ r.name = m) ∧
  ((∃ r, Stands h me e.part .write none r) → ∃ r, Stands h me e.part .write none r ∧ r.name ∈ e.permits)
/-- The act that this library writes says what the person did, and nothing else, and it counts if they may do that. Typing in an item makes a new item
    inside it and covers nothing. That it counts is part of `RIGHTS_11`. Deleting an item, or erasing it, covers that item. Bringing an item back
    reverses the deletions that hide it, each once and for this item only, and then it is on view. If all of those are their own, they need no right to
    read what others deleted. -/
def EDIT_15 : Prop := ∀ steps me n new, let h := taken steps; let s := L.live me L.start steps
  OneName h → Fresh h new → Known h n →
  (let e := L.write me s n new;
    Plain L h me n new e ({ · with makes := true, needs := [n] })) ∧
  (let e := L.remove me s n new; Plain L h me n new e ({ · with hides := [n] }) ∧ (Allowed h me e.part .write none → Accepted L (.said e :: h) e)) ∧
  (let e := L.erase me s n new; Plain L h me n new e ({ · with erases := [n] }) ∧ (me = founder → Accepted L (.said e :: h) e)) ∧
  let e := L.bringBack me s n new;
    Plain L h me n new e ({ · with reverses := e.reverses }) ∧ e.reverses.Nodup ∧
    (∀ q ∈ e.reverses, q.2 = n ∧ ∃ y, Said h y ∧ y.name = q.1 ∧ n ∈ y.hides ∧ Accepted L h y ∧ ¬ Lifted L h y n) ∧
    (Allowed h me e.part .write none → (Recalls h e → MayRecall h me e.part none) →
      Accepted L (.said e :: h) e ∧ (L.cell (L.on h) n = .hidden → L.cell (L.on (.said e :: h)) n = .present))
/-- What does not count never changes what this library writes for anybody else, and so never makes it larger: typing, deleting, erasing, and ending
    the right of somebody other than whoever sent it. For ending the right of that very person, COST-22 sets the limit. Which act the one written says
    it follows may differ, and is one name in any case. The same holds for bringing an item back, unless somebody's deletion was waiting to hear of the act. -/
def COST_23 : Prop := ∀ steps me (more : List Fact) n new, let h := taken steps; let s := L.live me L.start steps; let s' := L.take s { facts := more }
  let same (a b : Edit) : Prop := { a with after := none } = { b with after := none }
  OneName (h ++ more) → (∀ x, Said more x → ¬ Accepted L (h ++ more) x) → (∀ r, Ruled more r → r.by_ ≠ founder) → Known h n →
  (same (L.write me s' n new) (L.write me s n new) ∧ same (L.remove me s' n new) (L.remove me s n new) ∧ same (L.erase me s' n new) (L.erase me s n new)) ∧
  ((∀ x, Said more x → Unawaited h x) → same (L.bringBack me s' n new) (L.bringBack me s n new)) ∧
  ∀ w p, (∀ x, Said more x → x.author ≠ w) → L.dismiss s' w p new = L.dismiss s w p new ∧ L.shut s' w p new = L.shut s w p new
/-- Every edit, permission and removal that this library writes names the founder's rules about that part that are here, each once, and nothing else. So
    whoever is let back in is in, because that permission names every ending there is. Nobody repeats what only somebody else says exists, and nothing about
    another part is told. A real library names only the last of them (`Rule`).
    What an act says its author had heard of changes nothing about whether it counts, as long as it was there before the act. And if somebody signs a rule
    that claims to have heard of another, `m`, which nobody has, no answer about any act or any item changes. It is only reported missing (`KNOW_12`). -/
def RIGHTS_38 : Prop := (∀ steps me new, let h := taken steps; let s := L.live me L.start steps
    let all (p : Part) (l : List Name) : Prop := l.Nodup ∧ ∀ m, m ∈ l ↔ Heard h p m
    (∀ n, ∀ e ∈ [L.write me s n new, L.remove me s n new, L.bringBack me s n new, L.erase me s n new], all e.part e.heard) ∧
    ∀ w p k past list, ∀ r ∈ [L.dismiss s w p new, L.discard s w p new list, L.shut s w p new, L.letIn s w p k past new list], all p r.heard) ∧
  (∀ h (e : Edit) l, (∀ n ∈ l, n ≤ e.name) → L.verdict (L.on h) { e with heard := l } = L.verdict (L.on h) { e with heard := [] }) ∧
  ∀ h (r : Rule) m, m < r.name → (∀ d, Ruled h d → d.name ≠ m) → let s := L.on (.rule { r with heard := m :: r.heard } :: h); let t := L.on (.rule r :: h)
    (∀ e, L.verdict s e = L.verdict t e) ∧ ∀ n, L.cell s n = L.cell t n
/-- Whoever is let back in joins the history as it now is. A new permission, to change a part or to read it, brings back nothing that came before it,
    whatever its author wrote about it, and nothing that does not cite it, unless it openly takes that in. Neither does a removal that this library writes,
    from changing a part or from reading it: Bob is out for a month and goes on writing, is let back in, and is removed again, and his month stays out, also
    what turns up of it only afterwards. But an act that was here, and waited for a permission which was not, is honoured (`RIGHTS_8`). It counts if that
    turns up, also if whoever gave it had not heard that Bob was out.
    What the person did meanwhile is still theirs to read (`LOCAL_6`). And the permission that this library writes holds what whoever gives it chose, and
    nothing else but the rules that they had heard of. With it the person is in, however often they had been put out. -/
def RIGHTS_36 : Prop := (∀ h a e, a.allow = true →
    (∀ y, Under h e y → About a y.author y.part a.kind → (y.name < a.name ∨ a.name ∉ y.permits) ∧ y.name ∉ a.known) →
  (Accepted L (.rule a :: h) e ↔ Accepted L h e) ∧ (Refused L (.rule a :: h) e ↔ Refused L h e)) ∧
  ∀ steps me w p new, let h := taken steps; let s := L.live me L.start steps
    (Fresh h new → ∀ d ∈ [L.dismiss s w p new, L.shut s w p new], ∀ later, OneName (h ++ later) → (∀ r, ¬ Ruled later r) →
      ∀ e, Said (h ++ later) e → Accepted L (.rule d :: (h ++ later)) e → Accepted L (h ++ later) e) ∧
    ∀ k past take, let a := L.letIn s w p k past new take
      a = { name := new, who := w, part := p, kind := k, allow := true, past, known := take, heard := a.heard } ∧ (Fresh h new → Allowed (.rule a :: h) w p k none)
/-- A refusal does not touch what counts under a permission whose maker had heard of it, whichever arrives first. What somebody types in an item counts if
    the item does and they may change that part. And whoever types in an item, or brings it back, is not undone by a deletion of it that they knew to be
    refused, should it ever be taken in: whatever arrives later, as long as their act counts, the item can be hidden only by something else. That is for
    people who may read there. Otherwise nobody could tell them from a newcomer who wants to see what was deleted. It assumes that no rule about that part
    turns up later that one which was here had already named. If the relay had hidden one, they could not name it, and others cannot tell that from
    leaving it out. One that somebody made up never turns up. Left out are a deletion that rests on something in another part, and one that was still
    waiting when they wrote, which nobody had refused yet. -/
def RIGHTS_11 : Prop := (∀ h d a e, d.allow = false → d.kind = .write → d.name ∈ a.heard →
    (∀ y, Under h e y → About d y.author y.part .write → Stands h y.author y.part .write y.cited a) → (Accepted L (.rule d :: h) e ↔ Accepted L h e)) ∧
  ∀ steps me n new e, let h := taken steps; let s := L.live me L.start steps
    e = L.write me s n new ∨ (e = L.bringBack me s n new ∧ L.cell (L.on h) n = .hidden) →
      (e = L.write me s n new → OneName h → Fresh h new → (∃ x, Said h x ∧ x.name = n ∧ Good h x) → Allowed h me e.part .write none →
        Accepted L (.said e :: h) e) ∧
      (Allowed h me e.part .read none → ∀ later, let k := .said e :: h ++ later
        OneName k → OneRule k → (∀ r, Ruled h r → r.On e.part → ∀ m ∈ r.heard, Heard k e.part m → Heard h e.part m) →
        Accepted L k e → L.cell (L.on k) n = .hidden →
        ∃ y, Said k y ∧ Accepted L k y ∧ n ∈ y.hides ∧ ¬ Lifted L k y n ∧ (Said h y → Refused L h y → ∃ z, Under h y z ∧ z.part ≠ e.part))
/-- Whoever removes somebody can choose that everything by them goes, whatever they made and whenever, except what is on a list. The list may
    hold what they did before a point, or results already called final. That whoever chooses it is told first what else would change is not shown here.
    What that person had deleted is on view again, which `RIGHTS_10` allows. As in `RIGHTS_7`, an act of theirs that cites a permission which is not
    here waits. -/
def RIGHTS_33 : Prop := ∀ steps me w p new keep, let h := taken steps; let d := L.discard (L.live me L.start steps) w p new keep
  d = { name := new, who := w, part := p, allow := false, known := keep, heard := d.heard } ∧
  (w ≠ founder → Fresh h new → ∀ e, e.author = w → e.part = p → e.name ∉ keep → ¬ Accepted L (.rule d :: h) e ∧
    (Granted h w p .write e.cited ∨ (∀ m ∈ e.permits, Arrived h w p m) → Refused L (.rule d :: h) e))
/-- Whoever asks is told every rule about themselves, above all that they are out, whether or not they hold any right. -/
def RIGHTS_32 : Prop := ∀ steps you me r, Ruled (taken steps) r → r.who = me → Fact.rule r ∈ L.give (L.live you L.start steps) me
/-- A permission whose maker had not heard of the removal gives nothing back, be it an old one that arrives late, or a new one from another device of the
    founder. Only one that names the removal does, and if there are two removals made apart, both of them (RIGHTS-39). -/
def RIGHTS_12 : Prop := ∀ h a d e, CutOff h e → Against h e d → a.allow = true → About a e.author e.part .write → d.name ∉ a.heard → ¬ Accepted L (.rule a :: h) e
/-- Nobody but the founder can take away, or give, the right to read or write. -/
def RIGHTS_16 : Prop := ∀ h r, r.by_ ≠ founder →
  (∀ e, Accepted L (.rule r :: h) e ↔ Accepted L h e) ∧ ∀ p w, L.sealedTo (L.on (.rule r :: h)) p w = L.sealedTo (L.on h) p w
/-- For anyone and any two parts, a right to one that is no right to the other. -/
def RIGHTS_17 : Prop := ∀ w p q, w ≠ founder → p ≠ q → ∃ h a, a.author = w ∧ a.part = p ∧ Accepted L h a ∧ ¬ Accepted L h { a with part := q }
/-- Content is sealed to someone only on the founder's word. -/
def RIGHTS_20 : Prop := ∀ h p w, L.sealedTo (L.on h) p w = true → w = founder ∨ ∃ r, Ruled h r ∧ About r w p .read ∧ r.allow = true
/-- Other people's changes leave an absent member's edits alone, and so do new keys. If their own permission was ended meanwhile, `RIGHTS_7` says
    what becomes of what they write under it, also when they were let back in. -/
def RIGHTS_24 : Prop := ∀ h e r k, (∀ y, Under h e y → y.author ≠ r.who) → Accepted L h e →
  L.verdict (L.after [{ facts := [.rule r] }, { facts := h, key := k }]) e = .accepted

/-! ## Secrecy, with perfect locks. Whether real ones hold is a separate argument.
    Timing, and what a sealed parcel weighs beyond the count in `Listed`, are not in this world. -/

/-- A relay sees nothing but what is listed. -/
def SECRET_1 : Prop := ∀ p q, listed p = listed q → L.wire p = L.wire q
/-- Other contents, of which two still differ if the first two did. A device holds each fact once, so how many different ones there are does show. -/
def OneToOne (g : Content → Content) : Prop := ∀ a b, g a = g b → a = b
/-- Neither from a parcel, nor from the stored copy a device makes of all it has, nor from its reply to anybody, whether or not they may read
    the content, whatever happened to the device before. A reply is never longer than all that came in. -/
def SECRET_2 : Prop := (∀ (p : Parcel) h k n c c' s s', L.wire { p with facts := h ++ .content n c s :: k } = L.wire { p with facts := h ++ .content n c' s' :: k }) ∧
  (∀ steps me n g, OneToOne g → L.wire (L.pack (L.live me L.start (steps.map (swapStep n g)))) = L.wire (L.pack (L.live me L.start steps))) ∧
  ∀ steps me w, (L.give (L.live me L.start steps) w).length ≤ (taken steps).length ∧
    ∀ n g, OneToOne g → L.wire { facts := L.give (L.live me L.start (steps.map (swapStep n g))) w } = L.wire { facts := L.give (L.live me L.start steps) w }
/-- Whoever is named in a rule. The sender's label is on the list and is not a name. Nor does the label, the key or the size
    of the copy that a device stores say who the members are, or anything else about what is in it. -/
def SECRET_3 : Prop := (∀ (p : Parcel) h k r w, L.wire { p with facts := h ++ .rule r :: k } = L.wire { p with facts := h ++ .rule { r with who := w } :: k }) ∧
  (∀ a b me, (L.pack (L.live me L.start a)).label = (L.pack (L.live me L.start b)).label ∧ (L.pack (L.live me L.start a)).key = (L.pack (L.live me L.start b)).key) ∧
  ∀ steps me, (L.pack (L.live me L.start steps)).facts.length ≤ (taken steps).length
/-- An edit, a rule, a content or a scrap look alike, and typing something looks like deleting something.
    How much there is remains on the list, in steps. -/
def SECRET_4 : Prop := (∀ (p : Parcel) h k f g, L.wire { p with facts := h ++ f :: k } = L.wire { p with facts := h ++ g :: k }) ∧
  ∀ (p : Parcel) e d c s, L.wire { p with facts := [.said e, .content e.name c s] } = L.wire { p with facts := [.said d] }
abbrev Denied (s : L.State) (w : Who) (n : Name) : Prop := ∀ c k, Fact.content n c k ∉ L.give s w
/-- Everything someone is ever given, fact by fact and in the same order, would be the same had an item they were always
    denied held anything else. The device giving it may have received and tidied in any way. And nothing a device writes, for anybody at all,
    depends on what any content is. -/
def SECRET_7 : Prop := (∀ (steps : Nat → List Step) me w n g, (∀ t, Denied L (L.live me L.start (steps t)) w n) →
    ∀ t, L.give (L.live me L.start ((steps t).map (swapStep n g))) w = L.give (L.live me L.start (steps t)) w) ∧
  ∀ steps me m g, SameWriting L me (L.live me L.start (steps.map (swapStep m g))) (L.live me L.start steps)
/-- So whatever they guess, a history with the same acts and rules and that very content fits everything they hold.
    It exists on paper. `OneOpening` says that nobody can work it out. -/
def SECRET_8 : Prop := ∀ h w n c s, Denied L (L.on h) w n → Fact.content n c s ∈ h → ∀ guess, ∃ k s', Fact.content n guess s' ∈ k ∧
  (c : Int) + s = guess + s' ∧ (∀ x, Said k x ↔ Said h x) ∧ (∀ r, Ruled k r ↔ Ruled h r) ∧ L.give (L.on k) w = L.give (L.on h) w
/-- Two people always denied an item, and the relay that carries the stored copies, learn nothing about it
    by putting together all they ever had. -/
def SECRET_9 : Prop := ∀ (steps : Nat → List Step) me v w n g, OneToOne g →
  (∀ t, Denied L (L.live me L.start (steps t)) v n ∧ Denied L (L.live me L.start (steps t)) w n) →
  ∀ t, let s := L.live me L.start (steps t); let s' := L.live me L.start ((steps t).map (swapStep n g))
    L.give s' v = L.give s v ∧ L.give s' w = L.give s w ∧ L.wire (L.pack s') = L.wire (L.pack s)
/-- On view, or only deleted, for somebody who may read what was deleted there. Never erased. -/
def Readable (s : L.State) (n : Name) (may : Prop) : Prop := L.cell s n = .present ∨ (L.cell s n = .hidden ∧ may)
/-- Content is released only if it opens the lock of an item that is readable, as far as the one releasing it knows,
    in a part the reader may read. Bringing an item back, or answering a question about it, is no exception. So the words of a refused item
    are passed on to nobody. Its author can still show them to somebody who could take it in (LOCAL-9), which is an act of its own and not in this world.
    Also SECRET-10 and SECRET-16. -/
def SECRET_13 : Prop := ∀ h w n c s, Fact.content n c s ∈ L.give (L.on h) w → Fact.content n c s ∈ h ∧
  ∃ x, Said h x ∧ x.name = n ∧ Accepted L h x ∧ x.lock = c + s ∧ Allowed h w x.part .read none ∧ Readable L (L.on h) n (MayRecall h w x.part none)
/-- Neither a draft, nor any trace that there is one, even to someone who compares, however often the device has tidied up,
    and not in the acts and rules it writes either. -/
def SECRET_15 : Prop := (∀ h w e c, Fact.draft e c ∉ L.give (L.on h) w ∧ ∀ me f, L.digest me (L.on (h ++ [.draft e c])) w f = L.digest me (L.on h) w f) ∧
  ∀ steps me, let s := L.live me L.start steps; let s' := L.live me L.start (steps.map noDrafts)
    (∀ w, L.give s' w = L.give s w) ∧ SameWriting L me s' s
/-- Once somebody's right to read was ended, nothing new is sealed to them, unless somebody gives it back who had heard of that, and of every other ending of
    it that no later one replaced. The refusal to read that this library writes is such an ending of every permission that is here. What it may list is in
    `RIGHTS_8`: nothing that somebody else did. What is sealed later than it was typed goes by what was heard when it is sealed (SECRET-40). -/
def SECRET_17 : Prop := (∀ h w p, w ≠ founder → (∀ r, Ruled h r → About r w p .read → r.allow = true → ∃ d, Ending h w p .read d ∧ d.name ∉ r.heard) →
    L.sealedTo (L.on h) p w = false) ∧
  ∀ steps me w p new, let h := taken steps
    w ≠ founder → Fresh h new → L.sealedTo (L.on (.rule (L.shut (L.live me L.start steps) w p new) :: h)) p w = false
def names (w : Who) : Fact → Bool | .rule r => r.who == w && r.doc == home | _ => false
/-- Someone who holds no right at all is told only what was said about them, and it is the same whatever else has happened. Whoever reads their own removal
    sees in it the names of the rules about that part that its maker had heard of, and so how many there were. -/
def SECRET_19 : Prop := (∀ h w, ¬ Member h w → ∀ f ∈ L.give (L.on h) w, ∃ r, f = .rule r ∧ r.who = w) ∧
  ∀ a b me you w, ¬ Member (taken a) w → ¬ Member (taken b) w → (taken a).filter (names w) = (taken b).filter (names w) →
    L.give (L.live me L.start a) w = L.give (L.live you L.start b) w
/-- Someone who holds rights in some parts only is not told what happens in the others, who works there or who may, and cannot tell from comparing
    either. If nothing in their own parts rests on anything elsewhere, something that is said or done in another part, and is not about them, leaves everything
    that they are given exactly as it was, in the same order. Rules have no numbers, so none is seen to be left out, and what this library writes in
    one part names nothing about another (`EDIT_15`, `RIGHTS_38`). -/
def SECRET_35 : Prop := (∀ h w, (∀ x, Fact.said x ∈ L.give (L.on h) w ∨ Fact.newer x ∈ L.give (L.on h) w → Holds_in h w x.part) ∧
    ∀ r, Fact.rule r ∈ L.give (L.on h) w → r.who = w ∨ Holds_in h w r.part) ∧
  ∀ h f p me w, place f = some p → ¬ Holds_in h w p → ¬ Holds_in (f :: h) w p →
    (∀ g, L.digest me (L.on (f :: h)) w g = L.digest me (L.on h) w g) ∧
    (OneName (f :: h) → (∀ q, Holds_in h w q → Separate (f :: h) q) → (∀ r, f = .rule r → r.who ≠ w) → L.give (L.on (f :: h)) w = L.give (L.on h) w)
def SECRET_26 : Prop := ∀ h p w, L.sealedTo (L.on h) p w = true ↔ Allowed h w p .read none
/-- `x` erases `n` for good: the founder's, and dependent on nothing that could still be lost. -/
def Erases (h : List Fact) (x : Edit) (n : Name) : Prop :=
  Said h x ∧ Accepted L h x ∧ x.author = founder ∧ x.needs = [] ∧ x.undoes = none ∧ n ∈ x.erases
/-- After an erasure, tidying up leaves nothing to find, to pass on or to release, on anyone's device but that of an author
    who did not erase it. The draft it came from goes too. However the device got here, and however much else the same act erased.
    Whoever takes the device finds what they would have found had the content been any other. -/
def SECRET_30 : Prop := ∀ steps n x me, let h := taken steps; let s := L.forget me (L.live me L.start steps)
  OneName h → Erases L h x n → (x.author = me ∨ ∀ y, Said h y → y.name = n → y.author ≠ me) →
  (∀ c k, L.holds s (.content n c k) = false ∧ Fact.content n c k ∉ (L.pack s).facts ∧ ∀ w, Fact.content n c k ∉ L.give s w) ∧
  (∀ e c, e.name = n → L.holds s (.draft e c) = false ∧ Fact.draft e c ∉ (L.pack s).facts) ∧
  ∀ g, L.forget me (L.live me L.start (steps.map (swapStep n g))) = s

/-! ## Joining and returning -/

/-- Someone with any right in a separate part works out for themselves the same page and the same state of every item in it,
    from what any member gives them, whatever part of its content they may not read. -/
def JOIN_2 : Prop := ∀ h w p k, Allowed h w p k none → OneName h → Separate h p → let mine := L.on (L.give (L.on h) w)
  L.page mine p = L.page (L.on h) p ∧ ∀ n, Within h n p → L.cell mine n = L.cell (L.on h) n
/-- And makes the same decisions there, about acts still to come as well. The author is not involved. Also GO-19. -/
def JOIN_3 : Prop := ∀ h w p k, Allowed h w p k none → OneName h → Separate h p → ∀ e, e.part = p →
  (∀ z, Said h z → z.name ∈ e.names → z.part = p) →
  (Accepted L (L.give (L.on h) w) e ↔ Accepted L h e) ∧ (Refused L (L.give (L.on h) w) e ↔ Refused L h e)
/-- What a device shows of an item in a separate part, the device of any reader who is given everything by it shows as well, and nothing else. So nothing
    that a writer says about what they had heard keeps their words from one reader and not from another. That messages arrive in the end, and that whoever
    is sent one can open it once its news is there, is for the step models. -/
def GO_20 : Prop := ∀ h w p, Allowed h w p .read none → OneName h → Separate h p → ∀ n, Within h n p → ∀ c,
  L.shows (L.on (L.give (L.on h) w)) n c = true ↔ Shown L h n c
/-- Nothing that arrives, however old or false, takes anything away. -/
def JOIN_8 : Prop := ∀ s p f, L.holds s f = true → L.holds (L.take s p) f = true
/-- After any absence, a colleague gives everything about a part that is for its members, rules and refusals included,
    and nothing they were not given themselves. One's own other device gives all of it (`FORGET_6`). -/
def JOIN_10 : Prop := ∀ steps you me, let there := L.live you L.start steps
  (∀ f ∈ L.give there me, f ∈ taken steps) ∧
  ∀ p k, Allowed (taken steps) me p k none → ∀ f ∈ onlyPart (taken steps) p, shared f = true → f ∈ L.give there me
/-- Whoever may read a part is given the content of what is on view there by anyone who has it, and if they may read what was deleted, also of what was
    only deleted. -/
def JOIN_12 : Prop := ∀ h w x c s, Said h x → x.makes = true → Accepted L h x → Readable L (L.on h) x.name (MayRecall h w x.part none) →
  Fact.content x.name c s ∈ h → x.lock = c + s → Allowed h w x.part .read none → Fact.content x.name c s ∈ L.give (L.on h) w
/-- One stored copy, made at any moment, is enough to begin again from nothing, unsent writing included.
    A person is one number here. That a new device may write in their name is not shown. -/
def JOIN_13 : Prop := ∀ steps me, OneName (taken steps) → AlikeFor L me (L.take L.start (L.pack (L.live me L.start steps))) (L.on (taken steps))

/-! ## Forgetting -/

def FORGET_1 : Prop := ∀ h me later e, OneName (h ++ unpack later) →
  L.verdict (L.goOn (L.forget me (L.on h)) later) e = L.verdict (L.goOn (L.on h) later) e ∨
  (L.verdict (L.goOn (L.forget me (L.on h)) later) e).isWaiting = true
def FORGET_2 : Prop := ∀ h me later, OneName (h ++ unpack later) →
  AlikeFor L me (L.goOn (L.forget me (L.on h)) later) (L.goOn (L.on h) later)
def FORGET_3 : Prop := ∀ h me f, OneName h → f ∈ h → AlikeFor L me (L.take (L.forget me (L.on h)) { facts := [f] }) (L.on h)
/-- The next thing its owner does has the same effect. -/
def FORGET_4 : Prop := ∀ h me e, OneName (h ++ [.said e]) →
  AlikeFor L me (L.take (L.forget me (L.on h)) { facts := [.said e] }) (L.on (h ++ [.said e]))
/-- Once, twice, or between every two messages, on anybody's device. What it writes for its owner is the same as well. And whatever was tidied before,
    tidying now leaves what tidying everything at once would have left. -/
def FORGET_5 : Prop := ∀ steps me, OneName (taken steps) → AlikeFor L me (L.live me L.start steps) (L.on (taken steps)) ∧
  SameWriting L me (L.live me L.start steps) (L.on (taken steps)) ∧ ∀ f, L.holds (L.forget me (L.live me L.start steps)) f = L.holds (L.forget me (L.on (taken steps))) f
/-- Two devices of one person that received and forgot apart still know together what they knew. -/
def FORGET_6 : Prop := ∀ a b me, OneName (taken a ++ taken b) →
  AlikeFor L me (L.take (L.live me L.start a) (L.pack (L.live me L.start b))) (L.on (taken a ++ taken b))
/-- No replacement, however false, makes a device lose an act whose item is still there or could come back. -/
def FORGET_8 : Prop := ∀ h me p x, Said h x → L.cell (L.on h) x.name = .present ∨ L.cell (L.on h) x.name = .hidden →
  L.holds (L.take (L.forget me (L.on h)) p) (.said x) = true
/-- However much is received and forgotten in between, two contradictory statements are noticed. -/
def FORGET_10 : Prop := ∀ steps me r d, Ruled (taken steps) r → Ruled (taken steps) d → Contradicts r d →
  L.clashes (L.live me L.start steps) r.by_ = true
/-- Content goes only when nothing that arrives later could show it. -/
def FORGET_11 : Prop := ∀ h me n c s, Fact.content n c s ∈ h → L.holds (L.forget me (L.on h)) (.content n c s) = false →
  ∀ later, OneName (h ++ later) → L.cell (L.on (h ++ later)) n ≠ .present
/-- However many members there are who have never been heard from. -/
def FORGET_15 : Prop := ∀ steps n c s x me (silent : List Rule), OneName (taken steps) → Erases L (taken steps) x n →
  (∀ y, Said (taken steps) y → y.name = n → y.author ≠ me) → (∀ r ∈ silent, r.allow = true) →
  L.holds (L.forget me (L.live me L.start (.take { facts := silent.map .rule } :: steps))) (.content n c s) = false
/-- One person, one device, nobody else to ask. -/
def FORGET_16 : Prop := ∀ steps n c s x, OneName (taken steps) → (∀ y, Said (taken steps) y → y.author = founder) → Erases L (taken steps) x n →
  L.holds (L.forget founder (L.live founder L.start steps)) (.content n c s) = false
/-- Whatever is kept is still credited to whoever wrote it. -/
def FORGET_21 : Prop := ∀ h me n w, L.credits (L.forget me (L.on h)) n w = L.credits (L.on h) n w

/-- For every answer that `Alike` lists, a line above about `L.on h` is a line about any state a device can reach.
    The lines about what a device still holds, passes on or hands out say so themselves. -/
theorem carried (all : FORGET_5 L) (steps : List Step) (me : Who) (one : OneName (taken steps)) :
    Alike L (L.live me L.start steps) (L.on (taken steps)) := (all steps me one).1.toAlike
theorem released_everywhere (all : FORGET_5 L) (gives : SECRET_13 L) (steps me w n c s) (one : OneName (taken steps))
    (m : Fact.content n c s ∈ L.give (L.live me L.start steps) w) :
      ∃ x, Said (taken steps) x ∧ x.name = n ∧ x.lock = c + s ∧ Allowed (taken steps) w x.part .read none ∧
        Readable L (L.live me L.start steps) n (MayRecall (taken steps) w x.part none) := by
  have a := carried L all steps me one
  obtain ⟨_, x, sx, nx, _, lx, ax, r⟩ := gives _ w n c s ((a.give w _).mp m)
  refine ⟨x, sx, nx, lx, ax, ?_⟩
  unfold Readable at r ⊢; rw [a.cell n]; exact r

/-! ## On one's own device, and change over time -/

/-- Anyone whose permission stands can make something new and see it at once, whatever has happened. -/
def LOCAL_1 : Prop := ∀ h w p c, Allowed h w p .write none →
  ∃ e s, e.author = w ∧ e.part = p ∧ (∀ x, Said h x → x.name ≠ e.name) ∧ L.shows (L.on (h ++ [.said e, .content e.name c s])) e.name c = true
/-- Written by `me` for this document and not erased by `me`: a draft, or an item whose content is here. An erasure that is not well made, such as one by
    somebody who may not erase, takes nothing from anybody, and so not from its author either. -/
def Own (h : List Fact) (me : Who) (e : Edit) (c : Content) : Prop :=
  e.doc = home ∧ e.author = me ∧ (∀ x, Said h x → x.author = me → WellMade x → e.name ∉ x.erases) ∧
    (Fact.draft e c ∈ h ∨ ∃ s, Said h e ∧ e.makes = true ∧ Fact.content e.name c s ∈ h ∧ e.lock = c + s)
/-- Whatever others decide or erase, and however often a device tidies up, one's own words stay readable there,
    shared or not, until one erases them oneself. And nothing else is ever listed as one's own. -/
def LOCAL_6 : Prop := ∀ steps me e c, OneName (taken steps) → (L.mine me (L.live me L.start steps) e c = true ↔ Own (taken steps) me e c)
/-- A draft changes nothing that anyone else is given or told. -/
def LOCAL_7 : Prop := ∀ h e c, Alike L (L.on (h ++ [.draft e c])) (L.on h)
/-- An act says that something came before it. Whether or not that was ever shared, the act fares the same. -/
def LOCAL_8 : Prop := ∀ h (e : Edit) n, ¬ Known h n → L.verdict (L.on h) { e with after := some n } = L.verdict (L.on h) { e with after := none }
/-- An unreadable record `e` whose author was once allowed to change that part, and that nothing on record refuses. A later permission that it cites
    may still be on its way. Whoever was removed can claim one that never comes. Somebody of whom nothing here says that they were ever allowed to
    change that part does not count until a permission for them arrives. -/
def Unreadable (h : List Fact) (e : Edit) : Prop := Newer h e ∧ Granted h e.author e.part .write none ∧ ¬ Out h e .write
def atHome : Step → Step
  | .take p => .take { p with facts := p.facts.filter (!foreign ·) }
  | .forget => .forget
/-- Whatever was made for another document is never stored here, neither on the device nor in a copy of it. It is compared with nobody and handed to nobody,
    whoever brings it. And the copy, every reply and whatever the device writes are as if it had never come. So an edit that lands in the wrong document,
    because somebody opened another one while it was arriving, does nothing there.
    Content says here only which item it is for, and not in what document. If its act never comes it is kept, and shown and handed to nobody (`SECRET_13`). -/
def LOCAL_13 : Prop := ∀ steps me, let s := L.live me L.start steps; let s' := L.live me L.start (steps.map atHome)
  (∀ f, foreign f = true → L.holds s f = false ∧ f ∉ (L.pack s).facts ∧ ∀ w, f ∉ L.give s w ∧ L.digest me s w f = false) ∧
  L.pack s = L.pack s' ∧ (∀ w, L.give s w = L.give s' w) ∧ SameWriting L me s s'
/-- What an older release does not understand it keeps, passes on, and gives to those who hold a right in that part, and to nobody else (`SECRET_35`). -/
def EVOLVE_1 : Prop := ∀ steps me w e, Unreadable (taken steps) e → let s := L.live me L.start steps
  L.holds s (.newer e) = true ∧ Fact.newer e ∈ (L.pack s).facts ∧ (Holds_in (taken steps) w e.part → Fact.newer e ∈ L.give s w)
/-- What is shown of a part is marked as not fully understood exactly when such a record is there. So neither a stranger nor a relay can cause that. -/
def EVOLVE_5 : Prop := ∀ h p, L.puzzled (L.on h) p = true ↔ ∃ e, Unreadable h e ∧ e.part = p
end Ecrdt
