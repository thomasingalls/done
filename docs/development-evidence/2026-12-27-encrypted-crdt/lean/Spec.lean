import Meaning
/-! The requirements as statements about any library whatever. Each has the number it has in the lists.
    A history is any list of genuine facts, so nothing here assumes that anybody is honest.

    This small world leaves things out, and a library that has them needs more grounds than are given here. No item contains another: what was
    typed inside a note is an item of its own, and deleting the note does not hide it (`Types` deals with containers). There are no limits on
    size, no claims that somebody has to grant, no conditions that an author sets, and no closing of a document. Where those exist an act can be
    refused or wait on their account, and `Good`, `Bad` and GO_1 have to say so. The application has set no limit on how long anybody may be away
    and no time after which a deletion cannot be undone, so nothing that a late act could need ever goes. Nothing is under a duty to be kept. -/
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
  caught : ∀ w, L.caught s w = L.caught t w
  puzzled : L.puzzled s = L.puzzled t
  sealedTo : ∀ p w, L.sealedTo s p w = L.sealedTo t p w
  give : ∀ w f, f ∈ L.give s w ↔ f ∈ L.give t w
  digest : ∀ f, L.digest s f = L.digest t f
/-- And to `me`, whose device it is, about their own writing, drafts included. -/
structure AlikeFor (me : Who) (s t : L.State) : Prop extends Alike L s t where
  mine : ∀ e c, L.mine me s e c = L.mine me t e c

abbrev Accepted (h : List Fact) (e : Edit) : Prop := L.verdict (L.on h) e = .accepted
abbrev Refused (h : List Fact) (e : Edit) : Prop := (L.verdict (L.on h) e).isRefused = true
abbrev Waits (h : List Fact) (e : Edit) : Prop := (L.verdict (L.on h) e).isWaiting = true
abbrev Live (h : List Fact) (n : Name) : Prop := L.cell (L.on h) n ∈ [.present, .hidden, .erased]
/-- Everything `e` needs is there and counts, and everything it covers is known. -/
def Ready (h : List Fact) (e : Edit) : Prop := WellMade e ∧ Straight h e ∧ MayWrite h e ∧ (∀ n ∈ e.covers, Known h n) ∧
  ∀ n ∈ e.needs, ∃ x, Said h x ∧ x.name = n ∧ Accepted L h x

/-- The founder's statement number `turn`: yes, or no except for the acts listed. -/
def yes (turn : Nat) (w : Who) (p : Part) (k : Kind := .write) : Rule := { turn, who := w, part := p, kind := k, allow := true }
def no (turn : Nat) (w : Who) (p : Part) (known : List Name := []) (k : Kind := .write) : Rule :=
  { turn, who := w, part := p, kind := k, allow := false, known }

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
/-- Whatever hides an item is an act that counts, names it, and has not been reversed by one that counts. Erasing likewise. -/
def EDIT_4 : Prop := ∀ h n,
  (L.cell (L.on h) n = .hidden → ∃ x, Said h x ∧ Accepted L h x ∧ n ∈ x.hides ∧ ∀ y, Said h y → Accepted L h y → x.name ∉ y.reverses) ∧
  (L.cell (L.on h) n = .erased → ∃ x, Said h x ∧ Accepted L h x ∧ n ∈ x.erases)
/-- Neither an edit nor a permission made for another document does anything here. -/
def EDIT_7 : Prop := (∀ h e, e.doc ≠ home → Refused L h e) ∧ ∀ h r, r.doc ≠ home →
  (∀ e, Accepted L (.rule r :: h) e ↔ Accepted L h e) ∧ (∀ w, L.caught (L.on (.rule r :: h)) w = L.caught (L.on h) w) ∧
  ∀ p w, L.sealedTo (L.on (.rule r :: h)) p w = L.sealedTo (L.on h) p w
/-- A false claim to undo one's own work is refused, not taken as a plain deletion. -/
def EDIT_8 : Prop := ∀ h e x, Said h x → e.undoes = some x.name → x.author ≠ e.author → Refused L h e
/-- Every effect of an act that counts, and no other. An item on view is one nobody erased, with every deletion of it reversed. -/
def EDIT_9 : Prop := ∀ h n, Live L h n →
  (L.cell (L.on h) n = .erased ↔ ∃ x, Said h x ∧ Accepted L h x ∧ n ∈ x.erases) ∧
  (L.cell (L.on h) n = .present ↔ ∀ x, Said h x → Accepted L h x → n ∉ x.erases ∧ (n ∈ x.hides → ∃ y, Said h y ∧ Accepted L h y ∧ x.name ∈ y.reverses))
/-- An item is credited to the author of the act that made it, and to nobody else. -/
def EDIT_10 : Prop := ∀ h n w, L.credits (L.on h) n w = true ↔ ∃ x, Said h x ∧ x.name = n ∧ x.makes = true ∧ Accepted L h x ∧ x.author = w
/-- A page lists exactly the items on view in its part, for every history there could be.
    With `EDIT_9` that is what the edits that count now add up to. Also TYPE-3. -/
def TYPE_1 : Prop := ∀ h p n, n ∈ L.page (L.on h) p ↔
  L.cell (L.on h) n = .present ∧ ∃ x, Said h x ∧ x.name = n ∧ x.makes = true ∧ Accepted L h x ∧ x.part = p
/-- An act that is really an undo undoes its author's own work. -/
def UNDO_1 : Prop := ∀ h e x, Said h x → e.undoes = some x.name → Accepted L h e → x.author = e.author
/-- Reversing the only deletion of an item brings back the same item, whoever deleted it. Also UNDO-7. -/
def UNDO_4 : Prop := ∀ h x d r, OneName (.said r :: h) → Said h x → L.cell (L.on h) x.name = .hidden →
  (∀ y, Said h y → x.name ∈ y.hides → y = d) → (∀ y, Said h y → x.name ∉ y.erases) → x.name ∉ r.covers → d.name ∈ r.reverses →
  Accepted L (.said r :: h) r → L.cell (L.on (.said r :: h)) x.name = .present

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
/-- Whatever arrives next is treated alike too. -/
def MERGE_3 : Prop := ∀ ps qs, Same (unpack ps) (unpack qs) → ∀ rest me, AlikeFor L me (L.goOn (L.after ps) rest) (L.goOn (L.after qs) rest)
/-- What is already here changes nothing when it comes again, alone or in a bundle, and nothing is listed twice. -/
def MERGE_4 : Prop := (∀ ps p, (∀ f ∈ p.facts, f ∈ unpack ps) → Alike L (L.after (ps ++ [p])) (L.after ps)) ∧
  ∀ h p, (L.page (L.on h) p).Nodup
/-- A cheat tells two people different things first. Once they have everything, they agree. -/
def MERGE_5 : Prop := ∀ honest toldAlice toldBob : List Parcel,
  Alike L (L.after (toldAlice ++ honest ++ toldBob)) (L.after (toldBob ++ honest ++ toldAlice))
def MERGE_6 : Prop := ∀ ps w k, Alike L (L.after (ps.map fun p => { p with label := w, key := k })) (L.after ps)
def MERGE_7 : Prop := ∀ ps qs, (∀ p, p ∈ ps ↔ p ∈ qs) → Alike L (L.after ps) (L.after qs)
/-- Two people who compare what they have find it the same exactly when it is, however each came by it and tidied it.
    Only what is for every member is compared. So a draft, damage, or content one of them may not read never shows. -/
def MERGE_8 : Prop := ∀ a b me you, (∀ f, L.digest (L.live me L.start a) f = L.digest (L.live you L.start b) f) ↔
  Same ((taken a).filter shared) ((taken b).filter shared)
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
  | .said x | .draft x _ => x.part == p
  | .rule r => r.part == p
  | .content n _ _ => h.any fun | .said x => x.name == n && x.part == p | _ => false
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
/-- A refusal always has grounds in what is there. Something missing is never one of them. -/
def KNOW_2 : Prop := ∀ h e, Refused L h e → Bad h e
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
  | .notAllowed => Barred h e.author e.part .write e.cited ∧ ¬ MayWrite h e
  | .restsOnRefused => ∃ x, Said h x ∧ x.name ∈ e.needs ∧ Bad h x
  | .noPermissionYet => ¬ Granted h e.author e.part .write e.cited
  | .missing => (∃ n ∈ e.covers, ¬ Known h n) ∨ ∃ n ∈ e.needs, ∀ x, Said h x → x.name = n → ¬ Good h x
/-- Whatever reason is given is true, and a refusal is never put down to something that has not arrived. -/
def KNOW_5 : Prop := ∀ h e why, (L.verdict (L.on h) e = .refused why ∨ L.verdict (L.on h) e = .waiting why → Holds h e why) ∧
  (L.verdict (L.on h) e = .refused why → why ≠ .missing ∧ why ≠ .noPermissionYet)
/-- The founder's own work that rests on nothing is settled at once and called so.
    Everyone else's stays open while the founder can still refuse it, and is called open. -/
def KNOW_6 : Prop := (∀ h e, Accepted L h e → e.author = founder → e.needs = [] → L.final (L.on h) e = true) ∧
  ∀ h e, Accepted L h e → e.author ≠ founder → L.final (L.on h) e = false ∧ ∃ later, ¬ Accepted L (h ++ later) e
def KNOW_7 : Prop := ∀ h e, L.final (L.on h) e = true → ∀ later, OneName (h ++ later) → L.verdict (L.on (h ++ later)) e = L.verdict (L.on h) e
/-- What is said about an item is exactly what is known of whoever made it. -/
def KNOW_8 : Prop := ∀ h n, let made := fun x => Said h x ∧ x.name = n ∧ x.makes = true
  (L.cell (L.on h) n = .unknown ↔ ∀ x, ¬ made x) ∧ (Live L h n ↔ ∃ x, made x ∧ Accepted L h x) ∧
  (L.cell (L.on h) n = .excluded ↔ (∃ x, made x ∧ Refused L h x) ∧ ∀ x, made x → ¬ Accepted L h x)
/-- Something is reported missing exactly when an act here mentions it, as something seen, needed or covered, and it has not
    arrived. Having merely been seen holds nothing up. -/
def KNOW_12 : Prop := ∀ h n, (L.gap (L.on h) n = true ↔ (∃ x, Said h x ∧ (x.after = some n ∨ n ∈ x.names)) ∧ ¬ Known h n) ∧
  ∀ e : Edit, L.verdict (L.on h) { e with after := some n } = L.verdict (L.on h) { e with after := none }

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
def GO_13 : Prop := ∀ h w e, L.caught (L.on h) w = true → Ready L h e → Accepted L h e
/-- Whatever was said before, the one in charge can settle it. -/
def GO_14 : Prop := ∀ h e, WellMade e → Straight h e → (∀ n ∈ e.covers, Known h n) → e.needs = [] → ∃ r, Accepted L (.rule r :: h) e
/-- Settling leaves both versions on record. -/
def GO_15 : Prop := ∀ h r d, Ruled h d → L.digest (L.take (L.on h) { facts := [.rule r] }) (.rule d) = true
/-- Whatever is withheld or undecided elsewhere, a separate part looks the same. -/
def GO_16 : Prop := ∀ h k p, OneName h → OneName k → Separate h p → Separate k p → onlyPart h p = onlyPart k p →
  L.page (L.on h) p = L.page (L.on k) p ∧ ∀ n, Within h n p → Within k n p →
    L.cell (L.on h) n = L.cell (L.on k) n ∧ ∀ c, L.shows (L.on h) n c = L.shows (L.on k) n c
def notContentOf (m : Name) : Fact → Bool | .content k _ _ => k != m | _ => true
def GO_18 : Prop := ∀ h m n c, n ≠ m → L.shows (L.on (h.filter (notContentOf m))) n c = L.shows (L.on h) n c

/-! ## Contradictions -/

/-- Two different statements about this document by one person under one number. `Rule` says what is assumed of honest people. -/
def Contradicts (r d : Rule) : Prop := d.by_ = r.by_ ∧ d.turn = r.turn ∧ d ≠ r ∧ r.doc = home ∧ d.doc = home
/-- Noticed whenever both are here. -/
def CHEAT_1 : Prop := ∀ h r d, Ruled h r → Ruled h d → Contradicts r d → L.caught (L.on h) r.by_ = true
/-- Only someone who really made both statements is named. -/
def CHEAT_2 : Prop := ∀ h w, L.caught (L.on h) w = true → ∃ r d, Ruled h r ∧ Ruled h d ∧ r.by_ = w ∧ Contradicts r d
/-- A statement, contradictory or not, touches only work that used that permission. -/
def CHEAT_3 : Prop := ∀ h e r, (∀ y, Under h e y → ¬ About r y.author y.part .write) → (Accepted L (.rule r :: h) e ↔ Accepted L h e)
/-- If two people were told different stories, comparing what they have shows it, even after both have tidied up. -/
def CHEAT_4 : Prop := ∀ a b me you, ¬ Same ((taken a).filter shared) ((taken b).filter shared) →
  ∃ f, L.digest (L.live me L.start a) f ≠ L.digest (L.live you L.start b) f
/-- Work accepted on one side of a split stays accepted when the other side brings no refusal. -/
def CHEAT_5 : Prop := ∀ a b e, OneName (a ++ b) → (∀ r, Ruled b r → r.allow = true) → Accepted L a e → Accepted L (a ++ b) e
/-- As long as nobody has opened one lock two ways, two readers never see different contents for one item. -/
def CHEAT_6 : Prop := ∀ h k n c c', OneName (h ++ k) → OneOpening (h ++ k) → L.shows (L.on h) n c = true → L.shows (L.on k) n c' = true → c = c'
/-- An item on view shows exactly the content that opens its author's lock, once that content is here. -/
def CHEAT_7 : Prop := ∀ h n c, L.shows (L.on h) n c = true ↔
  L.cell (L.on h) n = .present ∧ ∃ x s, Said h x ∧ x.name = n ∧ x.makes = true ∧ Accepted L h x ∧ Fact.content n c s ∈ h ∧ x.lock = c + s
/-- A restored copy goes on from an old point. Both continuations count, and nobody has to approve.
    This is about acts. Two statements about permission under one number are a contradiction (`CHEAT_1`). -/
def CHEAT_8 : Prop := ∀ h a b, a.author = b.author → a.after = b.after → a.name ≠ b.name → Ready L h a → Ready L h b → Accepted L h a ∧ Accepted L h b

/-! ## Permission -/

/-- The same history with another content behind the same lock, and in the draft it came from. -/
def swap (n : Name) (c' : Content) : Fact → Fact
  | .content m c s => if m = n then .content m c' (c + s - c') else .content m c s
  | .draft e c => if e.name = n then .draft e c' else .draft e c
  | f => f
def swapStep (n : Name) (c' : Content) : Step → Step
  | .take p => .take { p with facts := p.facts.map (swap n c') }
  | .forget => .forget
/-- The right was for that part, and nothing is hidden or erased from outside its part. -/
def RIGHTS_1 : Prop := (∀ h e, Accepted L h e → MayWrite h e) ∧
  ∀ h y, OneName h → Said h y → L.cell (L.on h) y.name = .hidden ∨ L.cell (L.on h) y.name = .erased →
    ∃ x, Said h x ∧ x.part = y.part ∧ y.name ∈ x.covers ∧ MayWrite h x
/-- A genuine act by someone never allowed is only that. -/
def RIGHTS_2 : Prop := ∀ h e, Said h e → ¬ Granted h e.author e.part .write none → ¬ Accepted L h e
/-- Permission to read never changes what somebody may do. -/
def RIGHTS_3 : Prop := ∀ h e r, r.kind = .read → (Accepted L (.rule r :: h) e ↔ Accepted L h e)
def RIGHTS_5 : Prop := ∀ ps qs, Same (unpack ps) (unpack qs) → ∀ p w, L.sealedTo (L.after ps) p w = L.sealedTo (L.after qs) p w
/-- `d` is the latest word on `e`'s author, and does not honour `e`. -/
def CutOff (h : List Fact) (e : Edit) (d : Rule) : Prop :=
  Ruled h d ∧ d.allow = false ∧ About d e.author e.part .write ∧ e.name ∉ d.known ∧ e.author ≠ founder ∧
  ∀ r, Ruled h r → About r e.author e.part .write → r.allow = true → r.turn ≤ d.turn
/-- Whatever the act says about what its author had seen. -/
def RIGHTS_6 : Prop := ∀ h e d a, CutOff h e d → ¬ Accepted L h { e with after := a }
/-- The stated fate of an act the removal does not account for is refusal, everywhere. -/
def RIGHTS_7 : Prop := ∀ h e d, CutOff h e d → Refused L h e
def noDrafts : Step → Step
  | .take p => .take { p with facts := p.facts.filter fun | .draft .. => false | _ => true }
  | .forget => .forget
/-- Work the removal lists still counts, whoever's work it rests on. And whatever state a device is in, the removal it writes is a removal,
    lists only acts by that person that are here, and costs nobody anything of theirs that had arrived, not even what could not be judged yet:
    whatever comes later, an act counts if it would have without the removal and all it takes from that person was here. -/
def RIGHTS_8 : Prop := (∀ h e d, d.allow = false → Accepted L h e →
    (∀ y, Under h e y → About d y.author y.part .write → y.name ∈ d.known) → Accepted L (.rule d :: h) e) ∧
  ∀ steps me w p t, let h := taken steps; let d := L.dismiss (L.live me L.start steps) w p t
    (d.turn = t ∧ About d w p .write ∧ d.allow = false) ∧ (∀ n ∈ d.known, ∃ e, Said h e ∧ e.name = n ∧ e.author = w ∧ e.part = p) ∧
    ∀ later e, Accepted L (h ++ later) e → (∀ y, Under (h ++ later) e y → y.author = w → y.part = p → Said h y) → Accepted L (.rule d :: (h ++ later)) e
/-- A word about somebody else changes nothing, however that word is later settled. Also RIGHTS-27. -/
def RIGHTS_9 : Prop := ∀ h e d, (∀ y, Under h e y → y.author ≠ d.who) → (Accepted L (.rule d :: h) e ↔ Accepted L h e)
/-- Losing one act never undoes another's deletion, and neither does losing one of the other things that deletion covers. -/
def RIGHTS_10 : Prop := (∀ h x n, OneName (.said x :: h) → ¬ Accepted L (.said x :: h) x → n ≠ x.name →
    (L.cell (L.on h) n = .hidden → Unawaited h x → L.cell (L.on (.said x :: h)) n = .hidden) ∧
    (L.cell (L.on h) n = .erased → L.cell (L.on (.said x :: h)) n = .erased)) ∧
  ∀ h d y n, Said h y → Accepted L h y → (∀ z, Under h y z → z.author ≠ d.who) →
    (n ∈ y.erases → L.cell (L.on (.rule d :: h)) n ≠ .present ∧ L.cell (L.on (.rule d :: h)) n ≠ .hidden) ∧
    (n ∈ y.hides → (∀ z, Said h z → y.name ∉ z.reverses) → L.cell (L.on (.rule d :: h)) n ≠ .present)
/-- When somebody types in an item on view, the act this library writes says that and nothing more: something new, by them, in that part and inside
    that item. It covers nothing except deletions of that item that were refused, and names nothing that is not here. -/
def EDIT_15 : Prop := ∀ steps me n new, let h := taken steps; let e := L.write me (L.live me L.start steps) n new
  OneName h → L.cell (L.on h) n = .present → e.author = me ∧ e.name = new ∧ e.makes = true ∧ (∀ x, Said h x → x.name = n → e.part = x.part) ∧
    e.needs = [n] ∧ e.hides = [] ∧ e.erases = [] ∧ e.undoes = none ∧
    (∀ m ∈ e.reverses, ∃ y, Said h y ∧ y.name = m ∧ n ∈ y.hides ∧ Refused L h y) ∧ ∀ m, e.after = some m → Known h m
/-- Whoever is let back in joins the history as it now is. A new permission brings back nothing that was refused, unless it openly takes it in.
    What the person did meanwhile is still theirs to read (`LOCAL_6`). -/
def RIGHTS_36 : Prop := ∀ h a e, a.allow = true → (∀ y, Under h e y → About a y.author y.part .write → ¬ Covers a y.cited) →
  (Accepted L (.rule a :: h) e ↔ Accepted L h e) ∧ (Refused L (.rule a :: h) e ↔ Refused L h e)
/-- An earlier refusal does not touch what a later permission covers. And whoever writes in an item knowing that a deletion of it was refused
    is not undone by that deletion, should it ever be taken in: whatever arrives later, as long as their act counts, the item can be hidden
    only by something else. -/
def RIGHTS_11 : Prop := (∀ h d a e, a.allow = true → d.allow = false → d.turn < a.turn →
    (∀ y, Under h e y → About d y.author y.part .write → About a y.author y.part .write ∧ Covers a y.cited) →
    (Accepted L (.rule d :: .rule a :: h) e ↔ Accepted L (.rule a :: h) e)) ∧
  ∀ steps me n new, let h := taken steps; let e := L.write me (L.live me L.start steps) n new
    OneName h → (∀ x, Acted h x → x.name < new) → L.cell (L.on h) n = .present → (∀ x, Said h x → x.name = n → Allowed h me x.part .write none) →
      Accepted L (.said e :: h) e ∧
      ∀ later, let k := .said e :: h ++ later
        OneName k → Accepted L k e → L.cell (L.on k) n = .hidden → ∃ y, Said k y ∧ Accepted L k y ∧ n ∈ y.hides ∧ ¬ (Said h y ∧ Refused L h y)
/-- Whoever removes somebody can choose that everything by them goes, whatever they made and whenever, except what is on a list. The list may
    hold what they did before a point, or results already called final. That whoever chooses it is told first what else would change is not shown here.
    What that person had deleted is on view again, which `RIGHTS_10` allows. -/
def RIGHTS_33 : Prop := ∀ steps me w p t keep, let h := taken steps; let d := L.discard (L.live me L.start steps) w p t keep
  (d.turn = t ∧ About d w p .write ∧ d.allow = false ∧ d.known = keep) ∧
  (w ≠ founder → (∀ r, Ruled h r → About r w p .write → r.allow = true → r.turn ≤ t) →
    ∀ e, e.author = w → e.part = p → e.name ∉ keep → Refused L (.rule d :: h) e)
/-- Whoever asks is told every rule about themselves, above all that they are out, whether or not they hold any right. -/
def RIGHTS_32 : Prop := ∀ steps you me r, Ruled (taken steps) r → r.who = me → Fact.rule r ∈ L.give (L.live you L.start steps) me
/-- An old permission that arrives late gives nothing back. -/
def RIGHTS_12 : Prop := ∀ h a d e, CutOff h e d → a.turn ≤ d.turn → About a e.author e.part .write → ¬ Accepted L (.rule a :: h) e
/-- Nobody but the founder can take away, or give, the right to read or write. -/
def RIGHTS_16 : Prop := ∀ h r, r.by_ ≠ founder →
  (∀ e, Accepted L (.rule r :: h) e ↔ Accepted L h e) ∧ ∀ p w, L.sealedTo (L.on (.rule r :: h)) p w = L.sealedTo (L.on h) p w
/-- For anyone and any two parts, a right to one that is no right to the other. -/
def RIGHTS_17 : Prop := ∀ w p q, w ≠ founder → p ≠ q → ∃ h a, a.author = w ∧ a.part = p ∧ Accepted L h a ∧ ¬ Accepted L h { a with part := q }
/-- Content is sealed to someone only on the founder's word. -/
def RIGHTS_20 : Prop := ∀ h p w, L.sealedTo (L.on h) p w = true → w = founder ∨ ∃ r, Ruled h r ∧ About r w p .read ∧ r.allow = true
/-- Other people's changes leave an absent member's edits alone, and so do new keys. -/
def RIGHTS_24 : Prop := ∀ h e r k, (∀ y, Under h e y → y.author ≠ r.who) → Accepted L h e →
  L.verdict (L.after [{ facts := [.rule r] }, { facts := h, key := k }]) e = .accepted

/-! ## Secrecy, with perfect locks. Whether real ones hold is a separate argument.
    Timing, and what a sealed parcel weighs beyond the count in `Listed`, are not in this world. -/

/-- A relay sees nothing but what is listed. -/
def SECRET_1 : Prop := ∀ p q, listed p = listed q → L.wire p = L.wire q
/-- Neither from a parcel, nor from the stored copy a device makes of all it has, nor from its reply to anybody, whether or not they may read
    the content, whatever happened to the device before. A reply is never longer than all that came in. -/
def SECRET_2 : Prop := (∀ (p : Parcel) h k n c c' s s', L.wire { p with facts := h ++ .content n c s :: k } = L.wire { p with facts := h ++ .content n c' s' :: k }) ∧
  (∀ steps me n c', L.wire (L.pack (L.live me L.start (steps.map (swapStep n c')))) = L.wire (L.pack (L.live me L.start steps))) ∧
  ∀ steps me w, (L.give (L.live me L.start steps) w).length ≤ (taken steps).length ∧
    ∀ n c', L.wire { facts := L.give (L.live me L.start (steps.map (swapStep n c'))) w } = L.wire { facts := L.give (L.live me L.start steps) w }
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
def SECRET_7 : Prop := (∀ (steps : Nat → List Step) me w n c', (∀ t, Denied L (L.live me L.start (steps t)) w n) →
    ∀ t, L.give (L.live me L.start ((steps t).map (swapStep n c'))) w = L.give (L.live me L.start (steps t)) w) ∧
  ∀ steps me m c', let s := L.live me L.start steps; let s' := L.live me L.start (steps.map (swapStep m c'))
    (∀ n new, L.write me s' n new = L.write me s n new) ∧ (∀ w p t, L.dismiss s' w p t = L.dismiss s w p t) ∧
    (∀ w p t keep, L.discard s' w p t keep = L.discard s w p t keep) ∧ ∀ w p t, L.shut s' w p t = L.shut s w p t
/-- So whatever they guess, a history with the same acts and rules and that very content fits everything they hold.
    It exists on paper. `OneOpening` says that nobody can work it out. -/
def SECRET_8 : Prop := ∀ h w n c s, Denied L (L.on h) w n → Fact.content n c s ∈ h → ∀ guess, ∃ k s', Fact.content n guess s' ∈ k ∧
  (c : Int) + s = guess + s' ∧ (∀ x, Said k x ↔ Said h x) ∧ (∀ r, Ruled k r ↔ Ruled h r) ∧ L.give (L.on k) w = L.give (L.on h) w
/-- Two people always denied an item, and the relay that carries the stored copies, learn nothing about it
    by putting together all they ever had. -/
def SECRET_9 : Prop := ∀ (steps : Nat → List Step) me v w n c',
  (∀ t, Denied L (L.live me L.start (steps t)) v n ∧ Denied L (L.live me L.start (steps t)) w n) →
  ∀ t, let s := L.live me L.start (steps t); let s' := L.live me L.start ((steps t).map (swapStep n c'))
    L.give s' v = L.give s v ∧ L.give s' w = L.give s w ∧ L.wire (L.pack s') = L.wire (L.pack s)
/-- On view, or only deleted in a part whose past is shared. Never erased. -/
def Readable (s : L.State) (n : Name) (p : Part) : Prop := L.cell s n = .present ∨ (L.cell s n = .hidden ∧ sharesPast p = true)
/-- Content is released only if it opens the lock of an item that is readable, as far as the one releasing it knows,
    in a part the reader may read. Bringing an item back, or answering a question about it, is no exception.
    Also SECRET-10 and SECRET-16. -/
def SECRET_13 : Prop := ∀ h w n c s, Fact.content n c s ∈ L.give (L.on h) w → Fact.content n c s ∈ h ∧
  ∃ x, Said h x ∧ x.name = n ∧ Accepted L h x ∧ x.lock = c + s ∧ Allowed h w x.part .read none ∧ Readable L (L.on h) n x.part
/-- Neither a draft, nor any trace that there is one, even to someone who compares, however often the device has tidied up,
    and not in the acts and rules it writes either. -/
def SECRET_15 : Prop := (∀ h w e c, Fact.draft e c ∉ L.give (L.on h) w ∧ ∀ f, L.digest (L.on (h ++ [.draft e c])) f = L.digest (L.on h) f) ∧
  ∀ steps me, let s := L.live me L.start steps; let s' := L.live me L.start (steps.map noDrafts)
    (∀ w, L.give s' w = L.give s w) ∧ (∀ n new, L.write me s' n new = L.write me s n new) ∧ (∀ w p t, L.dismiss s' w p t = L.dismiss s w p t) ∧
    (∀ w p t keep, L.discard s' w p t keep = L.discard s w p t keep) ∧ ∀ w p t, L.shut s' w p t = L.shut s w p t
/-- Once the latest word on a reader is no, nothing new is sealed to them. The refusal to read that this library writes is such a word. -/
def SECRET_17 : Prop := (∀ h d, Ruled h d → d.allow = false → d.kind = .read → d.by_ = founder → d.doc = home → d.who ≠ founder →
    (∀ r, Ruled h r → About r d.who d.part .read → r.allow = true → r.turn ≤ d.turn) → L.sealedTo (L.on h) d.part d.who = false) ∧
  ∀ steps me w p t, let h := taken steps; let d := L.shut (L.live me L.start steps) w p t
    (d.turn = t ∧ About d w p .read ∧ d.allow = false) ∧
    (w ≠ founder → (∀ r, Ruled h r → About r w p .read → r.allow = true → r.turn ≤ t) → L.sealedTo (L.on (.rule d :: h)) p w = false)
def names (w : Who) : Fact → Bool | .rule r => r.who == w | _ => false
/-- Someone who holds no right at all is told only what was said about them, and it is the same whatever else has happened. -/
def SECRET_19 : Prop := (∀ h w, ¬ Member h w → ∀ f ∈ L.give (L.on h) w, ∃ r, f = .rule r ∧ r.who = w) ∧
  ∀ a b me you w, ¬ Member (taken a) w → ¬ Member (taken b) w → (taken a).filter (names w) = (taken b).filter (names w) →
    L.give (L.live me L.start a) w = L.give (L.live you L.start b) w
/-- `w` holds some right in this part. -/
def Holds_in (h : List Fact) (w : Who) (p : Part) : Prop := ∃ k, Allowed h w p k none
/-- Someone who holds rights in some parts only is not told what happens in the others, who works there or who may.
    That is about which facts they are given. That their order and number give nothing away either is stated for content, drafts and outsiders. -/
def SECRET_35 : Prop := ∀ h w, (∀ x, Fact.said x ∈ L.give (L.on h) w → Holds_in h w x.part) ∧ ∀ r, Fact.rule r ∈ L.give (L.on h) w → r.who = w ∨ Holds_in h w r.part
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
  ∀ c', L.forget me (L.live me L.start (steps.map (swapStep n c'))) = s

/-! ## Joining and returning -/

/-- Someone with any right in a separate part works out for themselves the same page and the same state of every item in it,
    from what any member gives them, whatever part of its content they may not read. -/
def JOIN_2 : Prop := ∀ h w p k, Allowed h w p k none → OneName h → Separate h p → let mine := L.on (L.give (L.on h) w)
  L.page mine p = L.page (L.on h) p ∧ ∀ n, Within h n p → L.cell mine n = L.cell (L.on h) n
/-- And makes the same decisions there, about acts still to come as well. The author is not involved. Also GO-19. -/
def JOIN_3 : Prop := ∀ h w p k, Allowed h w p k none → OneName h → Separate h p → ∀ e, e.part = p →
  (∀ z, Said h z → z.name ∈ e.names → z.part = p) →
  (Accepted L (L.give (L.on h) w) e ↔ Accepted L h e) ∧ (Refused L (L.give (L.on h) w) e ↔ Refused L h e)
/-- Nothing that arrives, however old or false, takes anything away. -/
def JOIN_8 : Prop := ∀ s p f, L.holds s f = true → L.holds (L.take s p) f = true
/-- After any absence, a colleague gives everything about a part that is for its members, rules and refusals included,
    and nothing they were not given themselves. One's own other device gives all of it (`FORGET_6`). -/
def JOIN_10 : Prop := ∀ steps you me, let there := L.live you L.start steps
  (∀ f ∈ L.give there me, f ∈ taken steps) ∧
  ∀ p k, Allowed (taken steps) me p k none → ∀ f ∈ onlyPart (taken steps) p, shared f = true → f ∈ L.give there me
/-- Whoever may read a part is given the content of what is on view there by anyone who has it, and where the past is shared also of what was
    only deleted. An invitation that says less is not in this small world. -/
def JOIN_12 : Prop := ∀ h w x c s, Said h x → x.makes = true → Accepted L h x → Readable L (L.on h) x.name x.part →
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
/-- Once, twice, or between every two messages, on anybody's device. And whatever was tidied before,
    tidying now leaves what tidying everything at once would have left. -/
def FORGET_5 : Prop := ∀ steps me, OneName (taken steps) → AlikeFor L me (L.live me L.start steps) (L.on (taken steps)) ∧
  ∀ f, L.holds (L.forget me (L.live me L.start steps)) f = L.holds (L.forget me (L.on (taken steps))) f
/-- Two devices of one person that received and forgot apart still know together what they knew. -/
def FORGET_6 : Prop := ∀ a b me, OneName (taken a ++ taken b) →
  AlikeFor L me (L.take (L.live me L.start a) (L.pack (L.live me L.start b))) (L.on (taken a ++ taken b))
/-- No replacement, however false, makes a device lose an act whose item is still there or could come back. -/
def FORGET_8 : Prop := ∀ h me p x, Said h x → L.cell (L.on h) x.name = .present ∨ L.cell (L.on h) x.name = .hidden →
  L.holds (L.take (L.forget me (L.on h)) p) (.said x) = true
/-- However much is received and forgotten in between, two contradictory statements are noticed. -/
def FORGET_10 : Prop := ∀ steps me r d, Ruled (taken steps) r → Ruled (taken steps) d → Contradicts r d →
  L.caught (L.live me L.start steps) r.by_ = true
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
      ∃ x, Said (taken steps) x ∧ x.name = n ∧ x.lock = c + s ∧ Allowed (taken steps) w x.part .read none ∧ Readable L (L.live me L.start steps) n x.part := by
  have a := carried L all steps me one
  obtain ⟨_, x, sx, nx, _, lx, ax, r⟩ := gives _ w n c s ((a.give w _).mp m)
  refine ⟨x, sx, nx, lx, ax, ?_⟩
  unfold Readable at r ⊢; rw [a.cell n]; exact r

/-! ## On one's own device, and change over time -/

/-- Anyone whose permission stands can make something new and see it at once, whatever has happened. -/
def LOCAL_1 : Prop := ∀ h w p c, Allowed h w p .write none →
  ∃ e s, e.author = w ∧ e.part = p ∧ (∀ x, Said h x → x.name ≠ e.name) ∧ L.shows (L.on (h ++ [.said e, .content e.name c s])) e.name c = true
/-- Written by `me` and not erased by `me`: a draft, or an item whose content is here. -/
def Own (h : List Fact) (me : Who) (e : Edit) (c : Content) : Prop :=
  e.author = me ∧ (∀ x, Said h x → x.author = me → e.name ∉ x.erases) ∧
    (Fact.draft e c ∈ h ∨ ∃ s, Said h e ∧ e.makes = true ∧ Fact.content e.name c s ∈ h ∧ e.lock = c + s)
/-- Whatever others decide or erase, and however often a device tidies up, one's own words stay readable there,
    shared or not, until one erases them oneself. And nothing else is ever listed as one's own. -/
def LOCAL_6 : Prop := ∀ steps me e c, OneName (taken steps) → (L.mine me (L.live me L.start steps) e c = true ↔ Own (taken steps) me e c)
/-- A draft changes nothing that anyone else is given or told. -/
def LOCAL_7 : Prop := ∀ h e c, Alike L (L.on (h ++ [.draft e c])) (L.on h)
/-- An act says that something came before it. Whether or not that was ever shared, the act fares the same. -/
def LOCAL_8 : Prop := ∀ h (e : Edit) n, ¬ Known h n → L.verdict (L.on h) { e with after := some n } = L.verdict (L.on h) { e with after := none }
/-- What an older release does not understand it keeps, passes on, and gives to members. -/
def EVOLVE_1 : Prop := ∀ steps me w k, Fact.newer k ∈ taken steps → let s := L.live me L.start steps
  L.holds s (.newer k) = true ∧ Fact.newer k ∈ (L.pack s).facts ∧ (Member (taken steps) w → Fact.newer k ∈ L.give s w)
def EVOLVE_5 : Prop := ∀ h, L.puzzled (L.on h) = true ↔ ∃ k, Fact.newer k ∈ h
end Ecrdt
