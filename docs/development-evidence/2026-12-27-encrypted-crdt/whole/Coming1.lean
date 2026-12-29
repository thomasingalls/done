import Frank
import Core
/-! **Coming in by an invitation.** This stands on top of whatever decides about people who were named, and gives a way of deciding again.

    An invitation is an offer to somebody whom nobody knows yet. It is a link that lies in some chat, and whoever finds it can use it. So nobody is in by using one. **Somebody who may let people in says who it was** (`admit`), and that word is the permission that the newcomer names from then on. Nothing is lost by waiting for it: until then
    they have no secret of that part, and could send nothing that anybody can open.

    What stands here says no more than that, and everything else is left to whoever decides behind it:
    * An invitation gives only what its maker had, for that very record. It gives to read, to add something, and to change what others made (`Right.guest`). Whoever is to manage or to let people in is named.
    * **Whoever was put out does not come in again by an invitation.** It bears no name, so whoever wrote it had not decided that. A permission by name brings somebody back, from somebody who may set that ending aside, and that is asked behind.
    * It admits one person. If two say apart that it was another one, whoever manages says which. Whoever may only let people in can never push anybody out.
    * Whoever wrote it can withdraw it, or somebody who manages, and says who stays. If neither had heard of the other word, somebody who manages wins. Whoever does not manage can stop nobody but those who are let in by a word that had heard of it.

    `entries_laws` says that all laws go on holding, for whatever stands behind and says `Deciding.Ground` of itself. Managers in ranks and managers who are all equal do (`Coming2`). -/
namespace Ecrdt.One

/-- An invitation can bear a last day. Whoever lets somebody in by it states the day, and that is not a later one. It is their claim. They could as well write a new invitation, so nobody gains anything by a false one. -/
def Record.inTime (i s : Record) : Prop := ∀ c l e, i.body = .says (.invite c l (some e)) → ∃ d, s.day = some d ∧ d ≤ e

/-! ## The desk: all that is known about who came -/

/-- What the words of one part say about people who come, and nothing else. -/
structure Entrance where
  /-- This invitation is in force, and its maker had this right to give. -/
  inv : Record → Right → Prop
  /-- Somebody used one. -/
  use : Record → Prop
  /-- Somebody who may let people in says who it was. And here it is somebody who manages. -/
  adm : Record → Prop
  str : Record → Prop
  /-- Somebody who may let people in withdraws one. And here it is somebody who manages. -/
  wdr : Record → Prop
  wst : Record → Prop
  /-- This ending of that right of theirs is in force, and honours these. -/
  ends : Who → Right → Record → List Name → Prop
  /-- They are out as somebody who manages, and whoever said so had not heard that they were let in by this word. So nobody who was put out comes in again by last year's link (RIGHTS-12). -/
  gone : Who → Record → Prop
def desk (a : Deciding) (h : List Fact) (p : Part) : Entrance where
  inv i x := At h p i ∧ a.counts h i ∧ (x.guest = true ∧ ∃ c l u, i.body = .says (.invite c l u) ∧ x ∈ l) ∧ a.may h i x
  use u := At h p u ∧ ∃ i c k, u.body = .says (.useOf i c k)
  adm s := At h p s ∧ a.counts h s ∧ ∃ u w, s.body = .says (.admit u w)
  str s := (At h p s ∧ a.counts h s ∧ ∃ u w, s.body = .says (.admit u w)) ∧ a.may h s .manage
  wdr d := At h p d ∧ a.counts h d ∧ ∃ i l, d.body = .says (.withdraw i l)
  wst d := (At h p d ∧ a.counts h d ∧ ∃ i l, d.body = .says (.withdraw i l)) ∧ a.may h d .manage
  ends w x d l := At h p d ∧ a.counts h d ∧ ∃ y, d.body = .says (.stop w y l) ∧ a.joint x y
  /- Where it is said for all parts at once who manages, whoever says that cannot name what they had heard in this one. Then the list that they wrote here says it. -/
  gone w s := ∃ d l, At h (a.saidIn p .manage) d ∧ a.counts h d ∧ d.body = .says (.stop w .manage l) ∧ s.name ∉ d.heard ∧ (a.saidIn p .manage ≠ p → ∀ e m, At h p e → e.name ∈ l → e.body = .says (.stop w .manage m) → s.name ∉ e.heard)
namespace Entrance
variable (D : Entrance)
/-- `u` is a use of the invitation `i`, signed with its code. -/
def Uses (i u : Record) : Prop := D.use u ∧ ∃ c k l n, i.body = .says (.invite c l n) ∧ u.body = .says (.useOf i.name c k)
/-- `s` says that it was `w` who used it, on time. It names both, the invitation and the use. -/
def Names (i s : Record) (w : Who) : Prop := i.name ∈ s.under ∧ i.inTime s ∧ ∃ u, D.Uses i u ∧ u.who = w ∧ u.name ∈ s.under ∧ s.body = .says (.admit u.name w)
/-- It was somebody who manages, and they had not heard from anybody else who manages that it was somebody else. **An invitation that is known to be used admits nobody else.** -/
def First (i s : Record) (w : Who) : Prop := D.Names i s w ∧ D.str s ∧ ∀ s' w', D.Names i s' w' → D.str s' → w' ≠ w → s'.name ∉ s.heard
/-- Nobody who manages has said that it was somebody else. Or somebody has said that it was this one, apart from that, and the smaller name settles it. So as soon as anybody who manages has said it, one person is in by it and no other, and the same one everywhere. -/
def Chosen (i : Record) (w : Who) : Prop := ∀ s' w', D.First i s' w' → w' ≠ w → ∃ s, D.First i s w ∧ s.name < s'.name
/-- It was withdrawn, and whoever did that does not say that `w` stays. That was somebody who manages. Or it was whoever wrote the invitation, and whoever let `w` in by `s` had heard of it. So whoever may only let people in never puts anybody out (RIGHTS-16). They gain nothing by a false word, because they could write another invitation as well. -/
def Withdrawn (i s : Record) (w : Who) : Prop := ∃ d l, d.body = .says (.withdraw i.name l) ∧ w ∉ l ∧ (D.wst d ∨ d.who = i.who ∧ D.wdr d ∧ d.name ∈ s.heard)
/-- **By the word `s` this person has that right**, as far as invitations go. -/
def Enters (w : Who) (x : Right) (s : Record) : Prop := ∃ i, D.inv i x ∧ D.adm s ∧ D.Names i s w ∧ D.Chosen i w ∧ ¬ D.Withdrawn i s w
/-- It was made under such a word, and every ending of that right honours it. -/
def ByEntry (r : Record) (x : Right) : Prop := ∃ s, D.Enters r.who x s ∧ s.name ∈ r.under ∧ ¬ D.gone r.who s ∧ ∀ d l, D.ends r.who x d l → r.name ∈ l
/-- And from now on, as long as nobody ended it. -/
def InBy (w : Who) (x : Right) : Prop := ∃ s, D.Enters w x s ∧ ¬ D.gone w s ∧ ∀ d l, ¬ D.ends w x d l
/-- The same for this right of this person. -/
structure Like (D E : Entrance) (w : Who) (x : Right) : Prop where
  inv : ∀ i, D.inv i x ↔ E.inv i x
  use : ∀ u, D.use u ↔ E.use u
  adm : ∀ s, D.adm s ↔ E.adm s
  str : ∀ s, D.str s ↔ E.str s
  wdr : ∀ d, D.wdr d ↔ E.wdr d
  wst : ∀ d, D.wst d ↔ E.wst d
  ends : ∀ d l, D.ends w x d l ↔ E.ends w x d l
  gone : ∀ s, D.gone w s ↔ E.gone w s
variable {D} {E : Entrance} {w : Who} {x : Right}
theorem names_like (use : ∀ u, D.use u ↔ E.use u) : D.Names = E.Names := by
  have us : D.Uses = E.Uses := funext fun i => funext fun u => propext (by unfold Uses; rw [use])
  exact funext fun i => funext fun s => funext fun w => propext (by unfold Names; rw [us])
/-- Who came by an invitation goes by the uses, and by what those say who manage. -/
theorem chosen_like (use : ∀ u, D.use u ↔ E.use u) (str : ∀ s, D.str s ↔ E.str s) : D.Chosen = E.Chosen := by
  have na := names_like use
  have fi : D.First = E.First := funext fun i => funext fun s => funext fun w => propext (by unfold First; simp only [na, str])
  exact funext fun i => funext fun w => propext (by unfold Chosen; rw [fi])
theorem withdrawn_like (wst : ∀ d, D.wst d ↔ E.wst d) {i : Record} (wdr : ∀ d, d.who = i.who → (D.wdr d ↔ E.wdr d)) (s : Record) (w : Who) : D.Withdrawn i s w ↔ E.Withdrawn i s w := by
  unfold Withdrawn
  exact exists_congr fun d => exists_congr fun l => and_congr_right fun _ => and_congr_right fun _ => or_congr (wst d) (and_congr_right fun e => and_congr (wdr d e) .rfl)
theorem enters_like (inv : ∀ i, D.inv i x ↔ E.inv i x) (use : ∀ u, D.use u ↔ E.use u) (adm : ∀ s, D.adm s ↔ E.adm s) (str : ∀ s, D.str s ↔ E.str s) (wdr : ∀ d, D.wdr d ↔ E.wdr d) (wst : ∀ d, D.wst d ↔ E.wst d) (s : Record) :
    D.Enters w x s ↔ E.Enters w x s := by
  unfold Enters
  exact exists_congr fun i => by rw [names_like use, chosen_like use str, inv, adm, withdrawn_like wst fun d _ => wdr d]
theorem Like.enters (l : D.Like E w x) (s : Record) : D.Enters w x s ↔ E.Enters w x s := enters_like l.inv l.use l.adm l.str l.wdr l.wst s
theorem Like.by_ {r : Record} (l : D.Like E r.who x) : D.ByEntry r x ↔ E.ByEntry r x := by unfold ByEntry; simp only [l.enters, l.ends, l.gone]
theorem Like.in_ (l : D.Like E w x) : D.InBy w x ↔ E.InBy w x := by unfold InBy; simp only [l.enters, l.ends, l.gone]
theorem Like.of_eq (e : D = E) : D.Like E w x := by subst e; exact ⟨fun _ => .rfl, fun _ => .rfl, fun _ => .rfl, fun _ => .rfl, fun _ => .rfl, fun _ => .rfl, fun _ _ => .rfl, fun _ => .rfl⟩
end Entrance

open Classical in
/-- **That way of deciding, and people who came by an invitation on top.** -/
noncomputable def entries (a : Deciding) : Deciding where
  /- Whoever came in like that says nothing that others stand on. They can lend what they have. -/
  counts h s := a.counts h s ∨ Here h s ∧ ∃ v x, s.body = .says (.lend v x) ∧ (desk a h s.part).ByEntry s x
  may h r x := a.may h r x ∨ (desk a h r.part).ByEntry r x
  /- As soon as all that somebody names is here, and it names a word by which they came in, and that does not hold, they may not. So nobody whose invitation was withdrawn waits for ever. -/
  out h r x := (a.out h r x ∨ Rooted (Here h) r ∧ ¬ a.may h r x ∧ ∃ s u, At h r.part s ∧ s.name ∈ r.under ∧ s.body = .says (.admit u r.who)) ∧ ¬ (desk a h r.part).ByEntry r x
  now h w p x := a.now h w p x ∨ (desk a h p).InBy w x
  acts := a.acts
  once := a.once
  most := a.most
  say h s r x := a.say h s r x ∨ ¬ ((desk a (.record s :: h) r.part).ByEntry r x ↔ (desk a h r.part).ByEntry r x) ∨ Leans (.record s :: h) r s.name
  tells := a.tells
  ends := a.ends
  cites h w p x := a.cites h w p x ++ (h.filterMap fun | .record s => if (desk a h p).Enters w x s then some s.name else none | _ => none)
  /- What they did there by such a right is due as well, and not what they lent. -/
  due h w p x n := a.due h w p x n ∨ ∃ r y, Head h r ∧ r.name = n ∧ r.who = w ∧ r.part = p ∧ a.joint x y ∧ (Here h r → ∀ v z, r.body ≠ .says (.lend v z)) ∧ (desk a h p).ByEntry r y
  joint := a.joint
  first := a.first
  open_ h w p x := a.open_ h w p x ∧ ¬ (desk a h p).InBy w x
  sealsTo h me w p := a.sealsTo h me w p ∨ (desk a h p).InBy w .read
  anyone := a.anyone
  saidIn := a.saidIn
  takes := a.takes
  owner := a.owner

/-- **What something that stands on top has to know of whatever stands behind it**, besides the laws. Each of these says that a word has no wider effect than it seems to have. -/
structure Deciding.Ground (a : Deciding) : Prop where
  lawful : a.Lawful
  frank : a.Frank
  writes : a.Writes
  acts : ∀ h w d, a.acts h w d
  lasting : a.Lasting
  /-- A word that takes no right counts if it is here. But for one that hands the first place on, or takes over: that counts once enough have confirmed it. -/
  free : ∀ {h s v}, Here h s → s.body = .says v → v.takes = none → (∀ x k l, v ≠ .hand x k l) → (∀ n, v ≠ .takeOver n) → a.counts h s
  floor : ∀ h w p, 0 < a.most h w p
  comm : ∀ {x y}, a.joint x y → a.joint y x
  trans : ∀ {x y z}, a.joint x y → a.joint y z → a.joint x z
  sees : ∀ {x y : Right}, x.sees = false → y.sees = true → ¬ a.joint y x
  /-- An ending that ends something counts, and is said where that right is. -/
  ended : ∀ {h d w p x}, x.guest = true → a.ends h d w p x → a.counts h d ∧ d.part = a.saidIn p x ∧ a.joint x x
  place : ∀ {p x}, x.guest = true → a.saidIn p x = p
  close : ∀ p, Near p (a.saidIn p .manage)
  self : a.joint .manage .manage
  /-- A list for another part is testimony once an ending that counts names it. -/
  named : ∀ {h s d w l m}, a.saidIn s.part .manage ≠ s.part → At h (a.saidIn s.part .manage) d → a.counts h d → d.body = .says (.stop w .manage l) → s.name ∈ l → s.body = .says (.stop w .manage m) → a.tells h s
  /-- Whoever was put out is told that they may not, as soon as all that they name is here. -/
  over : ∀ {h s r x}, a.ends h s r.who r.part x → ¬ Honoured h s r.name → ¬ a.may h r x → Rooted (Here h) r → (r.under = [] ∨ ∃ g t l, a.counts h g ∧ g.part = s.part ∧ g.name ∈ r.under ∧ g.body = .says (.give r.who x t l)) → a.out h r x
  /-- What does not count switches no other word on or off. -/
  idle : ∀ {h s t}, s.isWord → ¬ a.tells h s → ¬ a.counts (.record s :: h) s → t ≠ s → (a.counts (.record s :: h) t ↔ a.counts h t)
  /-- Whether a word counts goes by who manages, and by the right that this word takes. -/
  moved : ∀ {h s t}, s.isWord → t ≠ s → ¬ (a.counts (.record s :: h) t ↔ a.counts h t) →
    (∃ v, s.body = .says v ∧ ((∃ q y, v.over q y ∧ (a.joint y .manage ∨ q = t.who ∧ ∃ w z, t.body = .says w ∧ w.takes = some z ∧ a.joint y z)) ∨ (∀ q y, ¬ v.over q y) ∧ v.rules = true)) ∨ Tells h s
  /-- And who manages goes by words about that. -/
  manages : ∀ {h s t}, s.isWord → ¬ (a.may (.record s :: h) t .manage ↔ a.may h t .manage) → (∃ v, s.body = .says v ∧ ((∃ q y, v.over q y ∧ a.joint y .manage) ∨ (∀ q y, ¬ v.over q y) ∧ v.rules = true)) ∨ Tells h s
  /-- A word about one right, or an invitation, does no more to any other right than the same record that says nothing. -/
  beside : ∀ {h s v t}, s.body = .says v → ((∃ q y, v.over q y ∧ ¬ a.joint y .manage) ∨ ∃ c l u, v = .invite c l u) → (∀ m, Here h m → m.isWord → m.name ∈ s.honours → m.name ∈ s.heard) → t ≠ s →
    (∀ z, (∀ q y, v.over q y → ¬ a.joint y z) → (a.may (.record s :: h) t z ↔ a.may (.record s.mum :: h) t z)) ∧
      ((∀ q y w z, v.over q y → t.body = .says w → w.takes = some z → ¬ a.joint y z) → t ≠ s.mum → (a.counts (.record s :: h) t ↔ a.counts (.record s.mum :: h) t))
  /-- A loan, and a word about who comes, change nothing behind. -/
  lent : ∀ {h s x v}, a.Proper h s x → s.body = .says v → (∃ w z, v = .lend w z) ∨ v.takes = some .admit → (∀ t, t ≠ s → (a.counts (.record s :: h) t ↔ a.counts h t) ∧ ∀ y, a.may (.record s :: h) t y ↔ a.may h t y) ∧ ∀ w p y, a.now (.record s :: h) w p y ↔ a.now h w p y
  /-- Nobody has anything there but those whom the beginning names, and whom somebody named who could. No invitation is known. -/
  gave : ∀ {h w p x}, a.now h w p x → (x = .read ∧ a.anyone p) ∨ w ∈ a.first ∨ ∃ s v, Here h s ∧ s.body = .says v ∧ v.gives w ∧ (∀ u q, v ≠ .admit u q) ∧ ∀ y, v.takes = some y → a.Had h s.who y
  /-- `Joins` for words. -/
  joined : ∀ {h w x s t q}, Timely h → s.body = .says (.give w x t q) → a.Proper h s .manage → (x = .manage → a.Undisputed h s.part) → t = [] ∨ ¬ a.joint x .manage ∧ (∀ m, Here h m → m.name ∈ t → ¬ m.isWord) → ∀ r, Here h r → r.isWord → (a.counts (.record s :: h) r ↔ a.counts h r)
  /-- And `Spared`, for words about people who come, whoever lent what. -/
  spared : ∀ {h w p x s l}, Timely h → OneHead h → s.body = .says (.stop w x l) → s.part = p → a.saidIn p x = p → a.Proper h s .manage → (x = .manage → a.Undisputed h p) → (∀ n, a.due h w p x n → n ∈ l) → (∀ n ∈ l, a.due h w p x n ∨ a.Harmless h w p x n) →
    (∀ r, Head h r → r.who = w → r.part ≠ p → a.saidIn r.part x = p → (∃ y, a.may h r y) ∨ r.run ≠ none → ∃ d m, Here h d ∧ a.acts h d.who d.device ∧ (∀ t v, Here h t → t.body = .says v → v.sways = true ∨ (∃ u, v = .admit u w) → Near d.part t.part → t.name ∈ d.heard) ∧ d.part = r.part ∧ d.body = .says (.stop w x m) ∧ (a.may h r x → r.name ∈ m) ∧ a.due h w p x d.name) →
    ∀ t, Here h t → (∀ v z, t.body ≠ .says (.lend v z)) → (t.isWord → (a.counts (.record s :: h) t ↔ a.counts h t)) ∧ ∀ y, t.also y → (a.may (.record s :: h) t y ↔ a.may h t y)
  /-- `Inner.place`. -/
  acting : ∀ {p x}, x.ofActs = true → a.saidIn p x = p
  /-- `Inner.silent`, for words as well: a word about devices, by somebody who had heard all that is said there, does nothing here. -/
  silent : ∀ {h s v}, s.body = .says v → v.sways = true → (∀ t, Here h t → t.isWord → Near s.part t.part → t.name ∈ s.heard) → (∀ r, Head h r → r.name ≠ s.name ∧ s.name ∉ r.told) →
    (∀ r x, a.may (.record s :: h) r x ↔ a.may h r x) ∧ (∀ w p x, a.now (.record s :: h) w p x ↔ a.now h w p x) ∧ ∀ t, t ≠ s → (a.counts (.record s :: h) t ↔ a.counts h t)
end Ecrdt.One
