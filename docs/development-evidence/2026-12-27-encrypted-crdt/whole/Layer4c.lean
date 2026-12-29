import Lines4
import Spec
/-! **The fourth layer, coming and going.** The lines RIGHTS-6, RIGHTS-8, RIGHTS-23, RIGHTS-24, RIGHTS-33, RIGHTS-36, RIGHTS-37 and TYPE-27, said of whoever decides (`a`), or of any library (`L`). They follow for both kinds of managers in every choice, with invitations, devices and leaving in front of them (`everybody_keeps`).

    A verdict about an act goes by `Good` and `Bad` of its part and by nothing else (`MERGE_14`), so what is said here of these is said of every library. -/
namespace Ecrdt.One
section
variable (a : Deciding)

/-- **An ending as a device writes it.** Whoever wrote it had heard all the words that are said there. It lists what is due (`Deciding.due`), and may list more that no ending had refused. Where one ending holds for several parts, a list was written in each of the others. And nobody had named it before. -/
structure Deciding.Removes (h : List Fact) (s : Record) (w : Who) (x : Right) (l : List Name) : Prop where
  body : s.body = .says (.stop w x l)
  whole : a.saidIn s.part x = s.part
  proper : a.Proper h s .manage
  certain : x = .manage → a.Undisputed h s.part
  due : ∀ n, a.due h w s.part x n → n ∈ l
  more : ∀ n ∈ l, a.due h w s.part x n ∨ a.Harmless h w s.part x n
  lists : ∀ r, Head h r → r.who = w → r.part ≠ s.part → a.saidIn r.part x = s.part → (∃ y, a.may h r y) ∨ r.run ≠ none → ∃ d m, Here h d ∧ a.acts h d.who d.device ∧ (∀ t v, Here h t → t.body = .says v → v.sways = true ∨ (∃ u, v = .admit u w) → Near d.part t.part → t.name ∈ d.heard) ∧
    d.part = r.part ∧ d.body = .says (.stop w x m) ∧ (a.may h r x → r.name ∈ m) ∧ a.due h w s.part x d.name
  unnamed : ∀ y, Here h y → ¬ y.near s.name

/-- **On any device that knows of a removal nothing that the removed person signs gets in by saying that they had not heard of it.** `r` is any record of theirs whatsoever. It may bear any date, leave out of `heard` what it likes, name old permissions, and turn up at any time. It is not accepted, neither what they do nor what they say, but for three things: the ending honours it, by itself or
    by a list that it names. Or somebody took that back for this very record. Or somebody gave them this right again who had heard of the ending. (What is settled is beyond all this, and so is a word on which the place of whoever stands there now rests, RIGHTS-37.) Also RIGHTS-7 and the first half of RIGHTS-33.
    For whoever left see `RIGHTS_31_gone`, and for a device that was shut out RIGHTS-30. For an invitation that was withdrawn, `RIGHTS_23`. -/
def RIGHTS_6 : Prop := ∀ h s w p x l r, s.body = .says (.stop w x l) → a.ends h s w p x → (∀ g, a.counts h g → a.Restores h g w x → s.name ∉ g.heard) →
  r.who = w → r.part = p → ¬ Honoured h s r.name → (∀ t m, a.counts h t → t.body = .says (.takeBack s.name m) → r.name ∉ m) → ¬ a.Bears h r →
  ¬ a.may h r x ∧ (∀ v, r.body = .says v → v.takes = some x → ¬ a.counts h r) ∧ (Takes (stage a h p) r x → ¬ Listed (stage a h p) r → ¬ Good (stage a h p) r)

/-- **What they were permitted to do, and what had been received, still counts after they are put out**, and brings along nothing that had been refused. Of all acts that are here just those count that counted before, by whomever they are, and of all words as well, but for what they had lent. That holds for each removal, so a second one goes on honouring what the first one honoured, and brings
    back nothing that this had refused, also of what turns up only later. (How much is kept of everybody has to be the same as before, which is COST-5.) What helpers of theirs did stays if it is listed. Also RIGHTS-9 for a removal that a device writes: nobody else loses anything. -/
def RIGHTS_8 : Prop := ∀ h s w x l, Timely h → OneHead h → OneName (.record s :: h) → a.Removes h s w x l → (∀ y, a.Lent h w s.part x y → y.name ∈ l) → (∀ q y m, .newer q y m ∈ h → .record q ∉ h) → (∀ v p, a.most (.record s :: h) v p = a.most h v p) →
  (∀ r, Here h r → (∀ y, Under (stage a h r.part) r y → ¬ y.isWord) → (Good (stage a (.record s :: h) r.part) r ↔ Good (stage a h r.part) r)) ∧
  (∀ t v, Here h t → t.body = .says v → (∀ w x, v ≠ .lend w x) → (a.counts (.record s :: h) t ↔ a.counts h t)) ∧
  ∀ r y, ¬ r.isWord → (∀ t, Head h t → t.name ≠ r.name) → (r.name ∈ l → a.due h w s.part x r.name) → a.may (.record s :: h) r y → a.may h r y

/-- **Offline work stays as good as it was after others changed members**, whoever was put out or let in meanwhile, and whether it is here already or turns up a month later. Carol, who may write, was away, and never heard of any of this. (1) Somebody else was put out, also somebody who managed. (2) Somebody was let in. (3) Any other word that has no say about her, and
    `Deciding.Frank.about` says how few have one: a word about her, about somebody on whose word this rests, or about who manages. Also the first half of RIGHTS-9. Keys and history change no right (`MERGE_13`). -/
def RIGHTS_24 : Prop := (∀ h s w x l r y, Timely h → OneHead h → a.Removes h s w x l → r.who ≠ w → (a.Lent h w s.part x r → r.name ∈ l) → (a.may (.record s :: h) r y ↔ a.may h r y)) ∧
  (∀ h s w x t q r y, Timely h → s.body = .says (.give w x t q) → a.Proper h s .manage → (x = .manage → a.Undisputed h s.part) → t = [] ∨ ¬ a.joint x .manage ∧ (∀ m, Here h m → m.name ∈ t → ¬ m.isWord) → s.name ∉ r.told → r.name ∉ t → (a.may (.record s :: h) r y ↔ a.may h r y)) ∧
  ∀ h s r y, s.isWord → ¬ a.say h s r y → (a.may (.record s :: h) r y ↔ a.may h r y)

/-- **Whoever puts somebody out chooses what goes.** Everything, what they did after some point, or only what they made: that is a list of what stays, and it can be any list. (1) Of that person nothing counts by that right that is not on it, also if whoever put them out had read it. (2) What is on it stays as good as if nothing had been said, whatever else goes. That is so for every right but to
    manage and to let people in, because on these rests what others have. For these the library says beforehand what else would change (RIGHTS-19), and if everything that is due is listed, nothing does (`RIGHTS_8`). (3) There is always somebody who can do it, whatever the list. -/
def RIGHTS_33 : Prop := (∀ h s w p x l, s.body = .says (.stop w x l) → a.ends h s w p x → (∀ g, a.counts h g → a.Restores h g w x → s.name ∉ g.heard) → (∀ t m, a.counts h t → t.body ≠ .says (.takeBack s.name m)) → ∀ r, r.who = w → r.part = p → ¬ Honoured h s r.name → ¬ a.Bears h r → ¬ a.may h r x) ∧
  (∀ h s w x l r y, ¬ a.joint x .manage → ¬ a.joint x .admit → s.body = .says (.stop w x l) → (∀ m, Here h m → m.isWord → m.name ∈ l → m.name ∈ s.heard) → r.who = w → r.name ∈ l → (∀ g, Here h g → g.who = w → ¬ Leans (.record s.mum :: h) r g.name) → a.may (.record s.mum :: h) r y → a.may (.record s :: h) r y) ∧
  a.Able

/-- **Whoever is let back in joins the group's history as it is.** A new permission makes nothing count that had not counted, and nothing fall, but what it openly takes in and what names it: neither what they did while they were out, nor an old vote of theirs (`TYPE_27`), nor what others had built on that. What they had done meanwhile is still theirs, and comes in only if somebody brings it in: by a permission that names
    it, or as a piece with their signature that somebody puts there in their own name (`Does.bring`). Whoever gives it need not have heard everything (2).
    **HasLeft out: that they still see it themselves.** Today their own device says `mayNotRead` of it as soon as they are out (`SECRET_35`, row 8.36). That is for the sixth layer (LOCAL-6). -/
def RIGHTS_36 : Prop := (∀ h s w x t q, Timely h → s.body = .says (.give w x t q) → a.Proper h s .manage → (x = .manage → a.Undisputed h s.part) → t = [] ∨ ¬ a.joint x .manage ∧ (∀ m, Here h m → m.name ∈ t → ¬ m.isWord) → ∀ r y, s.name ∉ r.told → r.name ∉ t → (a.may (.record s :: h) r y ↔ a.may h r y)) ∧
  ∀ h s w x t q, ¬ a.joint x .manage → ¬ a.joint x .admit → s.body = .says (.give w x t q) → (∀ m, Here h m → m.name ∈ t → ¬ m.isWord) → (∀ r, Head h r → r.name ≠ s.name ∧ s.name ∉ r.told) → ∀ r y, s.name ∉ r.told → r.name ∉ t → (a.may (.record s :: h) r y ↔ a.may (.record s.mum :: h) r y)

/-- What stays when all that somebody did goes: what was called final, or what a closing lists. An erasure stays destroyed whatever becomes of its record (SECRET-30), and what is settled counts whatever anybody ends (`RIGHTS_37`). -/
def Deciding.Lasts (h : List Fact) (p : Part) (n : Name) : Prop := ∃ s, a.counts h s ∧ Near p s.part ∧ (s.body = .says (.final n) ∨ ∃ b hs l, s.body = .says (.close b hs l) ∧ n ∈ l)
/-- **When all that somebody did goes, what was settled stays.** Nothing that is said later reaches it, whoever says it. So a removal that takes everything leaves the payment that was settled, and the agreed total. (A deletion that is too old to be undone is one that was settled, 3.10. What was called final, or stands on a closing, is on the list that the library writes, whatever its owner chose: `RIGHTS_37_written`. And the word by which whoever puts somebody out has their own place is
    `Deciding.Bears`.) -/
def RIGHTS_37 : Prop := ∀ h s q l r more, r.WellMade → a.counts h s → Near r.part s.part → s.body = .says (.settle q l) → r.name ∈ l → Good (stage a (more ++ h) r.part) r
/-- And the library sees to the rest: whatever its owner chose to keep, the ending that goes out lists all that lasts and is due. So nobody changes closed accounts by throwing somebody out. -/
def RIGHTS_37_written (L : Library) : Prop := ∀ me l win w p x k d f, let h := held a me l; Calm l → L.ask (L.run me l) win (.remove w p x k) d = .done f →
  ∀ s m, .record s ∈ f → s.body = .says (.stop w x m) → ∀ n, a.due h w s.part x n → a.Lasts h s.part n → n ∈ m

/-- **Whoever leaves and manages says first, where the managers are listed, that they manage no more**, and lists that among what stays when they leave (RIGHTS-31, RIGHTS-14, RIGHTS-46). To leave takes away their devices, and nobody seals to them, but it does not take them off that list: only whoever decides knows whether anybody else is left. **Without that word they stay there for ever**, where it takes two: Bob left with one word, nobody else could put him out, and
    Alice needed his voice for whatever she wanted, although he had no device to say it on. And an owner who had left was still the owner. With it nobody waits for them (`RIGHTS_31_stops`). Whoever does not manage has nothing to say first. **And if somebody left who had not said it**, the next device of somebody who manages says it for them, and ends every right that they had there: with their recovery secret they can begin again, and nobody should be back with all their rights by that alone. For the third layer. -/
def RIGHTS_31_written (L : Library) : Prop := ∀ me l win k n d f p, let h := held a me l; Calm l → L.ask (L.run me l) win (.say everywhere (.leave k n)) d = .done f → a.now h me.who p .manage →
  ∃ s b m k' n', .record s ∈ f ∧ .record b ∈ f ∧ s.who = me.who ∧ s.part = a.saidIn p .manage ∧ s.body = .says (.stop me.who .manage m) ∧ b.who = me.who ∧ b.body = .says (.leave k' n') ∧ s.name ∈ n'

/-! ## Invitations -/

/-- `s` says that it was `v` who used the invitation `i`. -/
def Deciding.Admits (h : List Fact) (i s : Record) (v : Who) : Prop := ∃ u c k l e, a.counts h u ∧ u.part = i.part ∧ s.part = i.part ∧ i.body = .says (.invite c l e) ∧ u.body = .says (.useOf i.name c k) ∧ u.who = v ∧ i.name ∈ s.under ∧ u.name ∈ s.under ∧ s.body = .says (.admit u.name v) ∧ i.inTime s
/-- Whatever anybody who could ever gave to this person, they gave by this invitation. So nobody had named them. -/
def Deciding.OnlyBy (h : List Fact) (i : Record) (w : Who) : Prop := w ∉ a.first ∧ ∀ s v, Here h s → s.body = .says v → v.gives w → (∀ y, v.takes = some y → a.Had h s.who y) → a.Admits h i s w
/-- **An invitation lets in one person**, whom somebody has named who may let people in, and nobody by itself.
    1. *Whoever only uses it has nothing yet.* Nor has whoever was let in by it anything but what it gives: never the right to manage, to let others in, to look at what was deleted, to erase or to settle.
    2. *Once it is known to be used, it lets in nobody else.* As soon as somebody who manages has said who it was, no two people have anything by it, whoever says what and when. So a stranger who finds the link a year later gets nothing. If two who manage said it apart of two people, one of the two is in, the same one everywhere. That one loses who did nothing wrong, and the library tells both and offers
       their work to be brought in.
    3. *Once it is known to be withdrawn*, by somebody who manages, it lets in nobody but those who stay by that word, also if whoever let them in had not heard of it.
    4. *Those who are listed stay*, and whoever may only let people in never puts anybody out by such a word (RIGHTS-16).
    5. *Whoever was put out does not come in again by it.* An invitation bears no name, so nobody who wrote one had decided that.
    6. *Of two it is the one whom somebody who manages has named*, if everybody who manages and says something of it says the same.
    7. **And it does let somebody in.** It counts, whoever wrote it had this right and had it by name, somebody used it, and somebody who may let people in said in time who that was. Nobody who manages said that it was somebody else, nobody withdrew it for them, nobody put them out, and they have a device. Then they have that right there. (Whoever came in by an invitation themselves and may let people in now gives
       only what somebody gave them by name.) -/
def RIGHTS_23 : Prop := ∀ h i, Timely h → OneName h → a.counts h i → (∃ c l e, i.body = .says (.invite c l e)) →
  (∀ w p x, a.OnlyBy h i w → a.now h w p x → ¬ (x = .read ∧ a.anyone p) → x.guest = true ∧ p = i.part ∧ ∃ s, a.counts h s ∧ a.Admits h i s w) ∧
  (∀ w v p q x y s u, a.OnlyBy h i w → a.OnlyBy h i v → w ≠ v → a.counts h s → a.may h s .manage → a.Admits h i s u → a.now h w p x → ¬ (x = .read ∧ a.anyone p) → a.now h v q y → ¬ (y = .read ∧ a.anyone q) → False) ∧
  (∀ w p x d l, a.OnlyBy h i w → a.counts h d → a.may h d .manage → d.part = i.part → d.body = .says (.withdraw i.name l) → w ∉ l → a.now h w p x → x = .read ∧ a.anyone p) ∧
  (∀ w p x d l, a.Proper h d .admit → d.body = .says (.withdraw i.name l) → w ∈ l ∨ ¬ a.may (.record d :: h) d .manage → a.now h w p x → a.now (.record d :: h) w p x) ∧
  (∀ w p x y d l, a.OnlyBy h i w → a.counts h d → d.part = p → d.body = .says (.stop w y l) → a.joint x y → a.now h w p x → x = .read ∧ a.anyone p) ∧
  (∀ w p x s u, a.OnlyBy h i w → a.counts h s → a.may h s .manage → a.Admits h i s u → (∀ s' v, a.counts h s' → a.may h s' .manage → a.Admits h i s' v → v = u) → a.now h w p x → ¬ (x = .read ∧ a.anyone p) → w = u) ∧
  ∀ w x s c l e, i.body = .says (.invite c l e) → x ∈ l → x.guest = true → a.may h i x → (∀ t u v, Here h t → t.body = .says (.admit u v) → t.name ∉ i.under) → a.counts h s → a.Admits h i s w → (∀ s' v, a.counts h s' → a.may h s' .manage → a.Admits h i s' v → v = w) →
    (∀ d m, a.counts h d → d.body = .says (.withdraw i.name m) → w ∈ m) → (∀ d y m, a.counts h d → d.body ≠ .says (.stop w y m)) → (∃ d, a.acts h w d) → a.now h w i.part x

/-- **Nobody who knows that somebody left seals or gives them anything any more**, and nobody can write in their name. They said so themselves, and nobody had to agree. If that was one device alone, and she shows her recovery secret, one is hers again, and this says nothing more (RIGHTS-31, RIGHTS-14). What they sign later with an old date is no evidence but for what they had listed: that is `devices`. -/
def RIGHTS_31_gone : Prop := ∀ h v w k l, a.counts h v → v.who = w → v.part = everywhere → v.body = .says (.leave k l) → (∀ d, ¬ a.acts h w d) →
  (∀ p x, x ≠ .manage → ¬ a.now h w p x) ∧ (∀ me p, ¬ a.sealsTo h me w p) ∧ ∀ s x, s.who = w → ¬ a.Proper h s x
/-- **While a list of what stays is still on its way, the library says that something is** (row 9.5). An ending that counts names lists that lie in other parts. As long as one of them is not here, what stands on it does not show, although it was done honestly. -/
def RIGHTS_8_awaited (L : Library) : Prop := ∀ me l s w x m n, let h := held a me l; Calm l → a.counts h s → s.body = .says (.stop w x m) → n ∈ m → (∀ r, Head h r → r.name ≠ n) → L.gap (L.run me l) s.part n = true

/-! ## Votes, approvals, a yes -/

/-- **Whether an entry still speaks for whoever made it**, as its kind says in rows 9 and 13 of the table: once the very value that it answers is no longer there, once that person has no right left there, and when somebody else brought it. -/
def StillSpeaks (K : Nat → Kind) (o : Placing) (h : List Fact) (p : Part) (c : Scene) (k : Kind) (i : Id) : Prop :=
  ∀ r n e, At h p r → r.effects[n]? = some e → i = ⟨r.name, n⟩ ∨ (∃ b s, e.does = .bring b s ∧ b.id = i) → ∀ w j, MadeBy c.there i w j →
    (k.changed = false → ∀ q ∈ e.about, OnView K o c q) ∧ (k.gone = false → ∃ x, a.now h w p x) ∧ (k.adopted = false → r.who = w)
/-- **A kind whose entries speak for a person says when they no longer count, and readers see which do not** (TYPE-27). Alice approves an expense of 40, Bob makes it 400: her approval is still there, and it says that it no longer counts. Whoever is let back in brings back no old vote by that (`RIGHTS_36`). That one person counts once is CLAIM-8.
    `speaks` is a question that `Library` lacks: whether this entry still counts. A kind of data has to be told it as well (`Shown`), or its total cannot leave such a vote out. -/
def TYPE_27 (K : Nat → Kind) (o : Placing) (L : Library) (speaks : L.State → Who → Part → Id → Bool) : Prop := ∀ me l w p b i k, let h := held a me l; let s := L.run me l; let c := scene a L s h p; Calm l → Reads a h w p →
  KindOf c b k → i ∈ L.page s w p (some b) → (speaks s w p i = true ↔ StillSpeaks a K o h p c (K k) i)
end

/-! ## They follow from the laws -/
section
variable {a : Deciding}
theorem follow_RIGHTS_6 (L : a.Lawful) (W : a.Writes) : RIGHTS_6 a := fun h s w p x l r b e no rw_ rp nh nt nb => by
  have m := (W.held b e no).2.2 r rw_ rp nh nt nb
  refine ⟨m, fun v bv tk c => m (L.entitled c bv tk), fun tk nl g => ?_⟩
  cases g with
  | settled _ _ l => exact nl l
  | fit _ _ clear => exact m (clear.1 x tk).2
theorem follow_RIGHTS_8 (L : a.Lawful) (F : a.Frank) (W : a.Writes) : RIGHTS_8 a := fun h s _ x l ti hd on R lent apart most => by
  have ⟨c1, c2, c3⟩ := W.spared ti hd R.body rfl R.whole R.proper R.certain R.due R.more R.lists
  have counts : ∀ t v, Here h t → t.body = .says v → (∀ w x, v ≠ .lend w x) → (a.counts (.record s :: h) t ↔ a.counts h t) := fun t v ht bt nl => c3 t ht (fun v' y _ _ _ e => by rw [bt] at e; cases e; exact nl _ _ rfl) (lent t)
  refine ⟨fun r hr acts => ?_, counts, c2⟩
  refine good_word L on ⟨_, R.body⟩ (fun S y v e => ?_) R.unnamed hr counts (fun z => F.before R.body) (fun v => most v _) (fun y z hy act of_ => c1 y z (fun _ => .inl ⟨hy.1, .inl ⟨act, of_⟩⟩) (lent y)) (fun q z m i d => c1 q z (fun _ => .inr ⟨⟨m, i⟩, d, apart q z m i⟩) (lent q)) acts
  rw [R.body] at e; cases e; exact ⟨id, nofun⟩
theorem follow_RIGHTS_24 (L : a.Lawful) (W : a.Writes) : RIGHTS_24 a :=
  ⟨fun _ _ _ _ _ r y ti hd R ne lent => (W.spared ti hd R.body rfl R.whole R.proper R.certain R.due R.more R.lists).1 r y (fun e => absurd e ne) lent,
    fun _ _ _ _ _ _ r y ti b pr un tn nu nt => W.joins ti b pr un tn r y nu nt, fun _ _ _ _ ws no => (L.quiet ws no).1⟩
theorem follow_RIGHTS_33 (W : a.Writes) : RIGHTS_33 a :=
  ⟨fun _ _ _ _ _ _ b e no nt r rw_ rp nh nb => (W.held b e no).2.2 r rw_ rp nh (fun t m c bt => absurd bt (nt t m c)) nb,
    fun _ _ _ _ _ r y nj na b heard _ i rests m => (W.narrow nj na).1 b heard r y (fun _ _ _ => i) rests m, W.able⟩
theorem follow_RIGHTS_36 (W : a.Writes) : RIGHTS_36 a :=
  ⟨fun _ _ _ _ _ _ ti b pr un tn r y nu nt => W.joins ti b pr un tn r y nu nt, fun _ _ _ _ _ _ nj na b tw new r y nu nt => (W.narrow nj na).2 b tw new r y nu nt⟩
theorem follow_RIGHTS_37 (L : a.Lawful) : RIGHTS_37 a := fun _ s q l r _ made c near b i =>
  .settled r made ⟨s, q, l, ⟨good_up L (fun _ => List.mem_append_right _) (L.settled b c), near⟩, b, i⟩

/-! ## Invitations keep theirs -/

section
variable {h : List Fact} {p : Part} {i : Record} {w v u : Who} {x y : Right} {s : Record}
/-- **One of two is always out.** As soon as somebody who manages has said who it was, each of two people would need a word with a smaller name than the other one's. -/
theorem one_of_two {D : Entrance} (ne : w ≠ v) (cw : D.Chosen i w) (cv : D.Chosen i v) : ∀ n s u, s.name < n → ¬ D.First i s u := by
  intro n; induction n with
  | zero => exact fun _ _ l => absurd l (Nat.not_lt_zero _)
  | succ n ih =>
    intro s u l f
    by_cases e : u = w
    · obtain ⟨s', f', l'⟩ := cv s u f (e ▸ ne)
      exact ih s' v (Nat.lt_of_lt_of_le l' (Nat.lt_succ_iff.mp l)) f'
    · obtain ⟨s', f', l'⟩ := cw s u f e
      exact ih s' w (Nat.lt_of_lt_of_le l' (Nat.lt_succ_iff.mp l)) f'
/-- If anybody who manages has said it, there is one who had not heard of any other. -/
theorem first_admit : ∀ n (s : Record) u, (desk a h p).Names i s u → (desk a h p).str s → (∀ time : Name → Nat, (∀ r, Here h r → ∀ n ∈ r.told, time n < time r.name) → time s.name < n → ∃ s' u', (desk a h p).First i s' u') := by
  intro n; induction n with
  | zero => exact fun _ _ _ _ _ _ l => absurd l (Nat.not_lt_zero _)
  | succ n ih =>
    intro s u na st time up l
    by_cases ex : ∃ s' u', (desk a h p).Names i s' u' ∧ (desk a h p).str s' ∧ u' ≠ u ∧ s'.name ∈ s.heard
    · obtain ⟨s', u', na', st', _, m⟩ := ex
      exact ih s' u' na' st' time up (Nat.lt_of_lt_of_le (up s st.1.1.1 _ (by unfold Record.told; simp [m])) (Nat.lt_succ_iff.mp l))
    · exact ⟨s, u, na, st, fun s' u' na' st' ne m => ex ⟨s', u', na', st', ne, m⟩⟩
theorem admits_names {i s : Record} (L : a.Lawful) (at_ : i.part = p) (ad : (entries a).Admits h i s v) : (desk a h p).Names i s v := by
  obtain ⟨u, c, k, l, e, hu, up, _, bi, bu, uw, m1, m2, bs, day⟩ := ad
  have hu := (L.here ((entries_counts fun _ _ e => by rw [bu] at e; cases e).mp hu)).1
  exact ⟨m1, day, u, ⟨⟨⟨hu, up.trans at_⟩, _, _, _, bu⟩, c, k, l, e, bi, bu⟩, uw, m2, bs⟩
theorem entries_RIGHTS_23 (B : a.Ground) : RIGHTS_23 (entries a) := by
  have L := B.lawful
  intro h i ti on ci ⟨c0, l0, e0, bi⟩
  have plain : ∀ {s : Record} {v}, s.body = .says v → (∀ w x, v ≠ .lend w x) → (entries a).counts h s → a.counts h s := fun b n => (entries_counts fun w x e => by rw [b] at e; cases e; exact n _ _ rfl).mp
  have ci : a.counts h i := plain bi nofun ci
  have manage : ∀ {h r}, (entries a).may h r .manage → a.may h r .manage := fun m => m.resolve_right fun m => nomatch m.guest
  -- Whoever has something by this invitation alone came in by a word that names it, and that holds.
  have came : ∀ w p x, (entries a).OnlyBy h i w → (entries a).now h w p x → ¬ (x = .read ∧ a.anyone p) → x.guest = true ∧ p = i.part ∧ ∃ s, (entries a).Admits h i s w ∧ (desk a h p).adm s ∧ (desk a h p).Chosen i w ∧ ¬ (desk a h p).Withdrawn i s w ∧ ∀ d l, ¬ (desk a h p).ends w x d l := by
    intro w p x only n no
    rcases n with n | n
    · rcases B.gave n with e | e | ⟨s, v, hs, b, g, na, tk⟩
      · exact absurd e no
      · exact absurd e only.1
      · obtain ⟨_, _, _, _, _, _, _, _, _, _, _, _, _, bs, _⟩ := only.2 s v hs b g fun y e => entries_had.mpr (tk y e)
        rw [b] at bs; cases bs; exact absurd rfl (na _ _)
    · have g := n.guest
      obtain ⟨s, ⟨i', iv, am, nm, ch, wi⟩, _, z⟩ := n
      obtain ⟨_, _, u', ⟨⟨⟨hu', _⟩, _⟩, c', k', l', n', bi', bu'⟩, _, _, bs'⟩ := nm
      have ad := only.2 s _ am.1.1 bs' rfl fun y e => by cases e; exact entries_had.mpr ((B.frank.source.2 (L.entitled am.2.1 bs' rfl)).resolve_right fun e => nomatch e.1)
      have ⟨u, c, k, l, e, hu, _, _, _, bu, _, _, _, bs, _⟩ := ad
      rw [bs'] at bs; injection bs with bs; injection bs with e1 _
      have hu := (L.here (plain bu nofun hu)).1
      have := on u' u hu' hu e1; subst this
      rw [bu'] at bu; injection bu with bu; injection bu with e2 _ _
      have := on i' i iv.1.1 (L.here ci).1 e2; subst this
      exact ⟨g, iv.1.2.symm, s, ad, am, ch, wi, z⟩
  refine ⟨fun w p x only n no => ?_, fun w v p q x y s u ow ov ne cs ms ad n no n' no' => ?_, fun w p x d l only cd md dp bd out n => ?_, fun w p x d l pr bd stays n => ?_, fun w p x y d l only cd dp bd j n => ?_, fun w p x s u ow cs ms ad all n no => ?_, fun w x s c l e bi m g mi nn cs ad all wd st _ => ?_⟩
  · have ⟨g, e, s, ad, am, _⟩ := came w p x only n no; exact ⟨g, e, s, .inl am.2.1, ad⟩
  · obtain ⟨_, rfl, _, _, _, c1, _⟩ := came w p x ow n no
    obtain ⟨_, rfl, _, _, _, c2, _⟩ := came v q y ov n' no'
    have na := admits_names L rfl ad
    obtain ⟨_, _, _, _, _, _, _, sp, _, _, _, _, _, bs, _⟩ := ad
    have cs := plain bs nofun cs
    obtain ⟨time, up⟩ := ti
    obtain ⟨s', u', f⟩ := first_admit (a := a) (p := i.part) (i := i) _ s u na ⟨⟨⟨(L.here cs).1, sp⟩, cs, _, _, bs⟩, manage ms⟩ time up (Nat.lt_succ_self _)
    exact one_of_two ne c1 c2 _ s' u' (Nat.lt_succ_self _) f
  · refine Classical.byContradiction fun no => ?_
    obtain ⟨_, rfl, _, _, _, _, wi, _⟩ := came w p x only n no
    have cd := plain bd nofun cd
    exact wi ⟨d, l, bd, out, .inl ⟨⟨⟨(L.here cd).1, dp⟩, cd, _, _, bd⟩, manage md⟩⟩
  · have ⟨le, ln⟩ := B.lent (entries_proper pr) bd (.inr rfl)
    refine n.imp (ln w p x).mpr fun ⟨s, ⟨i', iv, am, nm, ch, wi⟩, gn, z⟩ => ?_
    have new : ∀ {t}, Here h t → t ≠ d := fun ht e => (pr.new _ ⟨.inl ht.1, ht.2⟩).1 (e ▸ rfl)
    have up : ∀ {q t}, At h q t → At (.record d :: h) q t := fun z => ⟨⟨.tail _ z.1.1, z.1.2⟩, z.2⟩
    have use : ∀ t, (desk a (.record d :: h) p).use t ↔ (desk a h p).use t := fun t => and_congr_left fun ⟨_, _, _, b⟩ => at_beside fun e => by rw [e, bd] at b; cases b
    have adm : ∀ t, (desk a (.record d :: h) p).adm t ↔ (desk a h p).adm t := fun t => by
      refine ⟨fun ⟨z, c, u, w, b⟩ => ?_, fun ⟨z, c, u, w, b⟩ => ⟨up z, (le t (new z.1)).1.mpr c, u, w, b⟩⟩
      have ne : t ≠ d := fun e => by rw [e, bd] at b; cases b
      exact ⟨(at_beside ne).mp z, (le t ne).1.mp c, u, w, b⟩
    have str : ∀ t, (desk a (.record d :: h) p).str t ↔ (desk a h p).str t := fun t => by
      refine ⟨fun ⟨x, m⟩ => ?_, fun ⟨x, m⟩ => ⟨(adm t).mpr x, ((le t (new x.1.1)).2 _).mpr m⟩⟩
      have y := (adm t).mp x; exact ⟨y, ((le t (new y.1.1)).2 _).mp m⟩
    have stop : ∀ {t : Record} {v z m q}, t.body = .says (.stop v z m) → ((At (.record d :: h) q t ∧ a.counts (.record d :: h) t) ↔ At h q t ∧ a.counts h t) := fun {t v z m q} b => by
      have ne : t ≠ d := fun e => by rw [e, bd] at b; cases b
      exact and_congr (at_beside ne) (le t ne).1
    refine ⟨s, ⟨i', ⟨up iv.1, (le i' (new iv.1.1)).1.mpr iv.2.1, iv.2.2.1, ((le i' (new iv.1.1)).2 _).mpr iv.2.2.2⟩, (adm s).mpr am, by rw [Entrance.names_like use]; exact nm, by rw [Entrance.chosen_like use str]; exact ch, ?_⟩, fun g => gn ?_, fun d' l' ⟨z1, z2, y, b, j⟩ => ?_⟩
    · rintro ⟨d', l', b, out, o⟩
      by_cases e : d' = d
      · subst e
        injection bd.symm.trans b with b; injection b with _ el; subst el
        rcases o with o | ⟨_, _, m⟩
        · exact stays.elim out fun f => f (.inl o.2)
        · exact (pr.new s ⟨.inl am.1.1.1, am.1.1.2⟩).2 (by unfold Record.told; simp [m])
      · have old : (desk a (.record d :: h) p).wdr d' → (desk a h p).wdr d' := fun ⟨z, c, x⟩ => ⟨(at_beside e).mp z, (le d' e).1.mp c, x⟩
        exact wi ⟨d', l', b, out, o.imp (fun o => ⟨old o.1, ((le d' e).2 _).mp o.2⟩) fun ⟨x, y, m⟩ => ⟨x, old y, m⟩⟩
    · exact (gone_like (fun d l b => stop b) (fun _ _ _ _ _ _ _ _ _ b => at_beside fun e => by rw [e, bd] at b; cases b) s).mp g
    · have ⟨y1, y2⟩ := (stop b).mp ⟨z1, z2⟩; exact z d' l' ⟨y1, y2, y, b, j⟩
  · refine Classical.byContradiction fun no => ?_
    obtain ⟨_, _, _, _, _, _, _, z⟩ := came w p x only n no
    have cd := plain bd nofun cd
    exact z d l ⟨⟨(L.here cd).1, dp⟩, cd, y, bd, j⟩
  · obtain ⟨_, rfl, _, _, _, ch, _⟩ := came w p x ow n no
    refine Classical.byContradiction fun ne => ?_
    have na := admits_names L rfl ad
    have ⟨_, _, _, _, _, _, _, sp, _, _, _, _, _, bs, _⟩ := ad
    have words : ∀ {s' v}, (desk a h i.part).Names i s' v → (desk a h i.part).str s' → v = u := fun {s' v} n' st' => by
      obtain ⟨m1, day, q, ⟨⟨hq, _⟩, c, k, l, e, b, bq⟩, qw, m2, bs'⟩ := n'
      exact all s' v (.inl st'.1.2.1) (.inl st'.2) ⟨q, c, k, l, e, .inl (B.free hq.1 bq rfl nofun nofun), hq.2, st'.1.1.2, b, bq, qw, m1, m2, bs', day⟩
    have cs := plain bs nofun cs
    have f : (desk a h i.part).First i s u := ⟨na, ⟨⟨⟨(L.here cs).1, sp⟩, cs, _, _, bs⟩, manage ms⟩, fun s' v n' st' ne' => absurd (words n' st') ne'⟩
    obtain ⟨s', f', _⟩ := ch s u f fun e => ne e.symm
    exact ne (words f'.1 f'.2.1)
  · have na := admits_names L rfl ad
    have ⟨_, _, _, _, _, _, _, sp, _, _, _, _, _, bs, _⟩ := ad
    have cs := plain bs nofun cs
    have mi : a.may h i x := mi.resolve_right fun ⟨t, e, m, _⟩ => by obtain ⟨_, _, ⟨z, _, _, _, b⟩, _⟩ := e; exact nn t _ _ z.1 b m
    refine .inr ⟨s, ⟨i, ⟨⟨(L.here ci).1, rfl⟩, ci, ⟨g, c, l, e, bi, m⟩, mi⟩, ⟨⟨(L.here cs).1, sp⟩, cs, _, _, bs⟩, na, fun s' v f ne => ?_, ?_⟩, ?_, fun d l' ⟨z, cd, y, b, _⟩ => st d y l' (.inl cd) b⟩
    · obtain ⟨⟨m1, day, q, ⟨⟨hq, _⟩, c, k, l, e, b, bq⟩, qw, m2, bs'⟩, st', _⟩ := f
      exact absurd (all s' v (.inl st'.1.2.1) (.inl st'.2) ⟨q, c, k, l, e, .inl (B.free hq.1 bq rfl nofun nofun), hq.2, st'.1.1.2, b, bq, qw, m1, m2, bs', day⟩) ne
    · rintro ⟨d, l', b, out, o⟩
      exact out (wd d l' (.inl (o.elim (·.1.2.1) (·.2.1.2.1))) b)
    · rintro ⟨d, l', z, cd, b, _⟩; exact st d _ l' (.inl cd) b

/-! ## And so do they with any step in front -/

open Sieve in
/-- **Behind anything that puts some evidence aside.** -/
theorem sieve_RIGHTS_23 {S : Sieve} (G : S.Good) (I : a.Inner) (R : RIGHTS_23 a) : RIGHTS_23 (S.front a) := by
  have L := I.lawful
  intro h i ti on ci bi
  have ad : ∀ {s v}, (S.front a).Admits h i s v ↔ a.Admits (S.sift h) i s v := fun {s v} =>
    ⟨fun ⟨u, c, k, l, e, hu, z⟩ => ⟨u, c, k, l, e, hu.2, z⟩, fun ⟨u, c, k, l, e, hu, z⟩ => ⟨u, c, k, l, e, counts_up L hu, z⟩⟩
  have only : ∀ {w}, (S.front a).OnlyBy h i w → a.OnlyBy (S.sift h) i w := fun o => ⟨o.1, fun s v hs b g tk => ad.mp (o.2 s v (here_of hs) b g fun y e => had_up L (tk y e))⟩
  obtain ⟨r1, r2, r3, r4, r5, r6, r7⟩ := R (S.sift h) i (sift_timely ti) (fun x y hx hy => on x y (here_of hx) (here_of hy)) ci.2 bi
  refine ⟨fun w p x o n no => ?_, fun w v p q x y s u ow ov ne cs ms ad' n no n' no' => r2 w v p q x y s u (only ow) (only ov) ne cs.2 ms.2 (ad.mp ad') n no n' no', fun w p x d l o cd md dp bd out n => r3 w p x d l (only o) cd.2 md.2 dp bd out n,
    fun w p x d l pr bd stays n => ?_, fun w p x y d l o cd dp bd j n => r5 w p x y d l (only o) cd.2 dp bd j n,
    fun w p x s u o cs ms ad' all n no => r6 w p x s u (only o) cs.2 ms.2 (ad.mp ad') (fun s' v c m d => all s' v (counts_up L c) ⟨⟨(sift_here.mp (L.here c).1).2, G.does rfl⟩, m⟩ (ad.mpr d)) n no,
    fun w x s c l e b m g mi nn cs ad' all wd st _ => r7 w x s c l e b m g mi.2 (fun t u v ht => nn t u v (here_of ht)) cs.2 (ad.mp ad') (fun s' v c m d => all s' v (counts_up L c) ⟨⟨(sift_here.mp (L.here c).1).2, G.does rfl⟩, m⟩ (ad.mpr d)) (fun d m c => wd d m (counts_up L c)) (fun d y m c => st d y m (counts_up L c)) ⟨0, I.acts _ _ _⟩⟩
  · have ⟨g, e, s, cs, z⟩ := r1 w p x (only o) n no; exact ⟨g, e, s, counts_up L cs, ad.mpr z⟩
  · have ns : ¬ Sways d := no_sways fun v e => by rw [bd] at e; cases e; rfl
    have kd := proper_kept G pr (takes_bare bd rfl)
    have si := sift_one G ns kd
    show a.now (S.sift (.record d :: h)) w p x
    rw [si]
    exact r4 w p x d l (proper I.acts pr) bd (stays.imp id fun f m => f ⟨⟨(same_keeps G ns d).mpr kd, G.does rfl⟩, by rw [si]; exact m⟩) n
/-- And with whoever left taken off. -/
theorem people_RIGHTS_23 (named : Who → Device → Prop) (secret : Who → Key) (R : RIGHTS_23 (devices named secret a)) : RIGHTS_23 (people named secret a) := by
  intro h i ti on ci bi
  have only : ∀ {w}, (people named secret a).OnlyBy h i w → (devices named secret a).OnlyBy h i w := fun o => ⟨o.1, fun s v hs b g tk => o.2 s v hs b g fun y e => people_had.mpr (tk y e)⟩
  obtain ⟨r1, r2, r3, r4, r5, r6, r7⟩ := R h i ti on ci bi
  refine ⟨fun w p x o n no => r1 w p x (only o) n.1 no, fun w v p q x y s u ow ov ne cs ms ad' n no n' no' => r2 w v p q x y s u (only ow) (only ov) ne cs ms ad' n.1 no n'.1 no', fun w p x d l o cd md dp bd out n => r3 w p x d l (only o) cd md dp bd out n.1,
    fun w p x d l pr bd stays n => ⟨r4 w p x d l (people_proper pr) bd stays n.1, n.2.imp id fun no lf => no ((left_more (fun ⟨_, v, b, y⟩ => by rw [bd] at b; cases b; cases y) w).mp lf)⟩, fun w p x y d l o cd dp bd j n => r5 w p x y d l (only o) cd dp bd j n.1,
    fun w p x s u o cs ms ad' all n no => r6 w p x s u (only o) cs ms ad' all n.1 no, fun w x s c l e b m g mi nn cs ad' all wd st dv => ⟨r7 w x s c l e b m g mi nn cs ad' all wd st dv, .inr fun lf => let ⟨d, y⟩ := dv; lf.2 d y⟩⟩
end
end

/-- Whoever left has nothing, and nobody seals to them. -/
theorem people_RIGHTS_31 {a : Deciding} (named : Who → Device → Prop) (secret : Who → Key) (L : a.Lawful) : RIGHTS_31_gone (people named secret a) := fun h v w k l c by_ pt b none_ => by
  have kept : Mine.Kept named secret h v := c.1
  have hv := Sieve.here_of (L.here c.2).1
  have lf : HasLeft named secret h w := ⟨⟨v, k, l, ⟨⟨hv, pt⟩, by_, ⟨hv.2, _, b, rfl⟩, by_ ▸ kept.1 ⟨_, b, .inl rfl⟩⟩, b⟩, none_⟩
  exact ⟨fun p x ne n => n.2.elim ne fun no => no lf, fun me p s => s.2 lf, fun s x e pr => none_ _ (e ▸ pr.signs)⟩

/-! ## Everything in a row -/

/-- All that this layer says of coming and going, of one way of deciding. -/
structure Comings (a : Deciding) : Prop where
  removed : RIGHTS_6 a
  stays : RIGHTS_8 a
  invited : RIGHTS_23 a
  away : RIGHTS_24 a
  chosen : RIGHTS_33 a
  again : RIGHTS_36 a
  settled : RIGHTS_37 a
  left : RIGHTS_31_gone a
theorem comings {a : Deciding} (L : a.Lawful) (F : a.Frank) (W : a.Writes) (R : RIGHTS_23 a) (G : RIGHTS_31_gone a) : Comings a :=
  ⟨follow_RIGHTS_6 L W, follow_RIGHTS_8 L F W, R, follow_RIGHTS_24 L W, follow_RIGHTS_33 W, follow_RIGHTS_36 W, follow_RIGHTS_37 L, G⟩
/-- **Managers in ranks and managers who are all equal, in every choice, with invitations, with everybody's own devices, and with whoever left: all 46 laws hold, and all lines about coming and going.** -/
theorem everybody_keeps (named : Who → Device → Prop) (secret : Who → Key) (g : Grouping) (c : Equals.Choice) :
    (let a := people named secret (entries (ranks g)); a.Lawful ∧ a.Frank ∧ a.Writes ∧ a.Owned named (Mine.Shows named secret) ∧ Comings a) ∧
      let a := people named secret (entries (Equals.equal c)); a.Lawful ∧ a.Frank ∧ a.Writes ∧ a.Owned named (Mine.Shows named secret) ∧ Comings a := by
  have go : ∀ {a : Deciding}, a.Ground → let b := people named secret (entries a); b.Lawful ∧ b.Frank ∧ b.Writes ∧ b.Owned named (Mine.Shows named secret) ∧ Comings b := fun {a} B => by
    have ⟨L, F, W, O⟩ := people_laws named secret (entries_inner B)
    exact ⟨L, F, W, O, comings L F W (people_RIGHTS_23 named secret (sieve_RIGHTS_23 (ownDevices_good named secret) (entries_inner B) (entries_RIGHTS_23 B))) (people_RIGHTS_31 named secret (entries_lawful B))⟩
  exact ⟨go (ranks_ground g), go (Equals.equal_ground c)⟩
end Ecrdt.One
