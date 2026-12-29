import Things
import Stopping
/-! **The requirements about one library**, for whatever stands behind the interfaces: `K` says what the kinds of data chose, `a` who decides, `o` how places are ordered. `L` is any
    library. A history is any list of facts that people really signed, so nothing here assumes that anybody is honest.

    This is the beginning, with the lines first on which most of the others hang. What a library has to answer is said in the words of `Counts` and `Things`, and what counts there is
    what `L` itself accepts. So no line can be met by judging one way and showing another. `One` shows that one library keeps all but the last
    section of them at once.

    Most statements speak of `Calm` events: messages, secrets, and what was shown. `FORGET_5` says how far they hold for a device that has tidied up, and `LOCAL_3` carries both to every
    state that a device can be in after a crash. -/
namespace Ecrdt.One
section
variable (K : Nat → Kind) (a : Deciding) (o : Placing) (L : Library)

/-! ## What the statements have in common -/

abbrev Acc (s : L.State) (r : Record) : Prop := L.verdict s r = .accepted
abbrev Ref (s : L.State) (r : Record) : Prop := (L.verdict s r).isRefused = true
abbrev Reads (h : List Fact) (w : Who) (p : Part) : Prop := a.now h w p .read


/-- Whoever typed in `i`, or brought it back, went on past the deletion `d` of it: going by the words that they say they had heard, that deletion was refused, and they could read
    there. And whatever the makers of those words had heard of, if it is here, they name as well (RIGHTS-11). -/
def Past (h : List Fact) (p : Part) (ok : Record → Prop) (d i : Id) : Prop := ∃ (y : Record) (n : Nat) (e : Effect) (x : Record), At h p y ∧ ok y ∧ y.effects[n]? = some e ∧
  ((∃ s : Spot, ((∃ k l, e.does = .make k s l) ∨ ∃ b, e.does = .bring b s) ∧ s.box = some i) ∨ ∃ c, e.does = .lift c i) ∧
  At h p x ∧ x.name = d.act ∧ Bad (stage a (asHeard y h) p) x ∧ a.now (asHeard y h) y.who p .read ∧
  ∀ s t, a.counts (asHeard y h) s → Near p s.part → Here h t → t.isWord → Near p t.part → t.name ∈ s.heard → Here (asHeard y h) t
/-- Going by the words that whoever made the record `n` says they had heard, `w` could read there. However somebody came to be let in, by a permission, an invitation or a loan, `Deciding`
    says what follows from that. -/
def KnewReader (h : List Fact) (p : Part) (w : Who) (n : Name) : Prop := ∃ r, At h p r ∧ r.name = n ∧ a.now (asHeard r h) w p .read
/-- What `Things` gets to see of a part, if these records count. -/
def sceneWith (h : List Fact) (p : Part) (ok : Record → Prop) : Scene :=
  ⟨At h p, ok, fun r => At h p r ∧ a.once h r, ShutOff (stage a h p), Past a h p ok, fun w => a.now h w p .recall, KnewReader a h p, (stage a h p).may⟩
/-- What it gets to see from this library. -/
def scene (s : L.State) (h : List Fact) (p : Part) : Scene := sceneWith a h p fun r => At h p r ∧ Acc L s r

/-- Two states answer alike, whoever asks and whatever they ask. What a device writes for its owner also follows from what it had shown them, and stands apart. -/
structure Alike (s t : L.State) : Prop where
  verdict : L.verdict s = L.verdict t
  final : L.final s = L.final t
  fate : L.fate s = L.fate t
  gap : L.gap s = L.gap t
  clashes : L.clashes s = L.clashes t
  look : L.look s = L.look t
  shows : L.shows s = L.shows t
  page : L.page s = L.page t
  where_ : L.where_ s = L.where_ t
  field : L.field s = L.field t
  marked : L.marked s = L.marked t
  view : L.view s = L.view t
  credits : L.credits s = L.credits t
  before : L.before s = L.before t
  title : L.title s = L.title t
  lacks : L.lacks s = L.lacks t
  puzzled : L.puzzled s = L.puzzled t
  may : L.may s = L.may t
  open_ : L.open_ s = L.open_ t
  sealsTo : L.sealsTo s = L.sealsTo t
  everRead : L.everRead s = L.everRead t
  room : L.room s = L.room t
  tells : L.tells s = L.tells t
  gives : ∀ w f, f ∈ L.gives s w ↔ f ∈ L.gives t w
  compares : L.compares s = L.compares t
  held : L.held s = L.held t
/-- What two different people have to be told alike. -/
abbrev Common (s t : L.State) : Prop := L.verdict s = L.verdict t ∧ L.final s = L.final t ∧ L.fate s = L.fate t ∧ L.look s = L.look t ∧ L.shows s = L.shows t ∧ L.page s = L.page t ∧ L.where_ s = L.where_ t ∧ L.field s = L.field t ∧
  L.marked s = L.marked t ∧ L.view s = L.view t ∧ L.credits s = L.credits t ∧ L.may s = L.may t ∧ L.open_ s = L.open_ t
/-- What part it is about, if it is about one. -/
def Fact.part : Fact → Option Part | .record r | .newer r _ _ => some r.part | .extract _ _ p _ | .live _ p .. => some p | _ => none
/-- What a fact is about. -/
def Fact.of : Fact → Option Name | .record r | .newer r _ _ => some r.name | .content i .. => some i.act | .extract n .. => some n | _ => none
/-- They answer alike, but for what goes back to these records. What a library tells its owner of its own accord is not compared: that the storage is full, that a request is not finished, or that something came back which it has let go of since. -/
structure AlikeBut (gone : Name → Prop) (s t : L.State) : Prop where
  verdict : ∀ r, ¬ gone r.name → L.verdict s r = L.verdict t r ∧ L.final s r = L.final t r
  fate : ∀ i, ¬ gone i.act → L.fate s i = L.fate t i ∧ L.held s i = L.held t i ∧ ∀ w, L.everRead s i w = L.everRead t i w
  names : ∀ n, ¬ gone n → (∀ p, L.gap s p n = L.gap t p n) ∧ ∀ m, ¬ gone m → L.clashes s n m = L.clashes t n m
  thing : ∀ w p i, ¬ gone i.act → L.look s w p i = L.look t w p i ∧ L.where_ s w p i = L.where_ t w p i ∧ L.shows s w p i = L.shows t w p i ∧ L.view s w p i = L.view t w p i ∧
    L.title s w p i = L.title t w p i ∧ L.credits s p i = L.credits t p i ∧ L.lacks s p i = L.lacks t p i ∧ L.field s w p i = L.field t w p i ∧
    ∀ j, ¬ gone j.act → L.marked s w p i j = L.marked t w p i j
  page : L.page s = L.page t ∧ L.before s = L.before t
  people : L.puzzled s = L.puzzled t ∧ L.may s = L.may t ∧ L.open_ s = L.open_ t ∧ L.sealsTo s = L.sealsTo t ∧ L.room s = L.room t
  gives : ∀ f, (∀ n, f.of = some n → ¬ gone n) → ∀ w, (f ∈ L.gives s w ↔ f ∈ L.gives t w) ∧ L.compares s w f = L.compares t w f
/-- Nobody has named this yet. A record for which so much chance is drawn can have it as its name. -/
def Unused (h : List Fact) (d : Name) : Prop := (∀ r, Here h r → ¬ r.near d) ∧ ∀ q x ns, .newer q x ns ∈ h → d ∉ ns
/-- They have made fewer records there than others keep of them. -/
def HasRoom (h : List Fact) (w : Who) (p : Part) : Prop := ∀ rs : List Record, rs.Nodup → (∀ r ∈ rs, At h p r ∧ r.who = w) → rs.length < a.most h w p

/-! # What counts -/

/-- No yes without all of `Good`, and no no without one of the grounds in `Bad`, or a condition that failed: its own, or that of something it needs. Where nothing that it needs has a condition the two are exact,
    **whatever becomes of the things that it was typed beside or into**. So whatever can stop an act stands in one list. Also GO-1, first half, RIGHTS-1, RIGHTS-7, GO-4, GO-13, GO-23 and GO-25. -/
def MERGE_14 : Prop := ∀ me l r, let h := held a me l; let s := L.run me l; let S := stage a h r.part; Calm l → Here h r → ¬ r.isWord →
  (Acc L s r → Good S r) ∧ (Bad S r → Ref L s r) ∧ (Ref L s r → Bad S r ∨ Good S r ∧ (L.verdict s r = .refused .condition ∨ L.verdict s r = .refused .rests)) ∧
  (Grounded h → (∀ y, Under S r y → y.only = []) → Good S r → Acc L s r)
/-- One more act changes nothing for one that has nothing to do with it (`NoSay`): neither this one nor anything that it needs names the new one, or takes its number by way of it. There are four exceptions. Both are by one
    person, and the new one has the smaller count. It says who had heard of what, where that decides. The one that is asked about, or something that it needs, has a condition. Or it claims something that the new one
    has for good. So a missing letter further up in a text keeps nobody waiting but whoever typed beside it. Also GO-3, GO-5, GO-6, and what CHEAT-3, CHEAT-5 and CHEAT-8 lean on. -/
def GO_1 : Prop := ∀ me h r x, Grounded (.record x :: h) → Here h r → ¬ r.isWord → ¬ x.isWord → ¬ a.tells h x → NoSay (stage a h r.part) r x → (∀ y, Under (stage a h r.part) r y → y.only = []) →
  let s := L.on me (.record x :: h); let t := L.on me h; (Acc L s r ↔ Acc L t r) ∧ (Ref L s r ↔ Ref L t r)
/-- And one more word changes nothing for a record that it does not concern (`Concerns`): it is neither about a right that this takes, or something that it needs, nor about how things stand with these. That is so
    whoever says it. **So nobody loses anything because somebody else was put out, beside whose letter they typed, in whose folder, or in answer to whom, unless they said that they need it.** And whatever is said about one
    seat or one closing is nothing to anybody else. Together with `GO_1` this is all that can change a verdict. Also RIGHTS-3, RIGHTS-24, CHEAT-3, CHEAT-5 and GO-4. -/
def RIGHTS_9 : Prop := ∀ me h r s, Grounded (.record s :: h) → OneName (.record s :: h) → Here h r → ¬ r.isWord → s.isWord → ¬ Concerns a h r s → (∀ y, Under (stage a h r.part) r y → y.only = []) →
  let x := L.on me (.record s :: h); let t := L.on me h; (Acc L x r ↔ Acc L t r) ∧ (Ref L x r ↔ Ref L t r)
/-- Whatever happens in any other part, a part looks the same, and its acts fare the same. Nobody has to declare anything for that, and nothing that anybody signs can end it. Also
    GO-16, and what GO-17, JOIN-2 and SECRET-35 need. -/
def MERGE_12 : Prop := ∀ me h p, let s := L.on me h; let t := L.on me (onlyPart h p)
  (∀ r, r.part = p → L.verdict s r = L.verdict t r) ∧
  ∀ w i, L.look s w p i = L.look t w p i ∧ L.where_ s w p i = L.where_ t w p i ∧ (∀ b, L.page s w p b = L.page t w p b) ∧ (∀ k, L.field s w p i k = L.field t w p i k) ∧
    ∀ m, L.marked s w p m i = L.marked t w p m i
/-- The same evidence gives the same answers on every device of one person, whatever order it came in, however it was packed, and however often it came. And where nothing had been shown yet, the same writing too. **On the
    devices of others** the verdicts and what counts are the same as well, and so is what each reader is shown. Only what a library tells its owner of its own accord may differ, and whom they seal to (`SECRET_26`). Also MERGE-1, MERGE-3 to MERGE-7, MERGE-10,
    RIGHTS-5, CHEAT-6 and TYPE-20. -/
def MERGE_2 : Prop := (∀ me you l m, Calm l → Calm m → me.who = you.who → Same (held a me l) (held a you m) → Alike L (L.run me l) (L.run you m)) ∧
  (∀ me you l m, Calm l → Calm m → Same (held a me l) (held a you m) → Common L (L.run me l) (L.run you m)) ∧
  ∀ me h k, Same h k → ∀ w q d, L.ask (L.on me h) w q d = L.ask (L.on me k) w q d
/-- Nothing sealed has a say in what counts, so nobody's right to read can change it. -/
def MERGE_13 : Prop := ∀ me h r, L.verdict (L.on me (h.filter fun | .record _ | .newer .. => true | _ => false)) r = L.verdict (L.on me h) r
/-- Nor has any kind of data. Whatever function an application supplies for one, and whatever it chooses, no verdict changes. `make` gives a library for each choice of kinds. -/
def TYPE_18 (make : (Nat → Kind) → Library) : Prop := ∀ K K' me h r, (make K).verdict ((make K).on me h) r = (make K').verdict ((make K').on me h) r

/-- Of the acts that nothing else stands against, one fails only if one that stands stops it, or if one stops it that lies in a circle with it, in which each stops or carries the next, and somebody in that circle stands.
    Or if something that it needs fails. In the first and the last case it does fail. So **whoever set no condition fails only with something that they need**, and if several stop each other at least one stands, the same one
    everywhere (`MERGE_2`). Every act that is fit gets an answer, whatever anybody signed. What was made knowing of an act does not stop it. `Round` and `Judged` are in `Stopping`. -/
def APP_6 : Prop := ∀ me l p, let h := held a me l; let s := L.run me l; let S := stage a h p; Calm l →
  Judged (Stops S) (Rests S) (Fit S) (Acc L s) ∧ ∀ e, Fit S e →
    (Acc L s e → ¬ Listed S e → ∀ n ∈ e.needs, ∃ x, Fit S x ∧ x.name = n ∧ Acc L s x) ∧ (¬ Acc L s e → L.verdict s e = .refused .condition ∨ L.verdict s e = .refused .rests)
/-- However many records somebody signs in a part, and however they number them, no more of them are kept there than their bound, apart from what is settled. And whoever numbers one by one keeps the first ones: none of these is
    refused for want of room, **whichever came first**. What happens in any other part has no say in it (`MERGE_12`), and nor has anybody else (`GO_1`). -/
def COST_5 : Prop := ∀ me l w p, let h := held a me l; let s := L.run me l; let S := stage a h p; Calm l → OneName h →
  (∀ rs : List Record, rs.Nodup → (∀ r ∈ rs, S.there r ∧ r.who = w ∧ ¬ r.isWord ∧ S.once r ∧ ¬ Listed S r ∧ ¬ Ref L s r) → rs.length ≤ a.most h w p) ∧
  ∀ r, S.there r → r.who = w → r.count < a.most h w p → (∀ x, Ahead S r x → x.count < r.count) → (∀ x y, Ahead S r x → Ahead S r y → x.count = y.count → x = y) → ¬ Over S r ∧ L.verdict s r ≠ .refused (.ground .bound)
/-- One record never makes the numbers of everybody else's longer: what counts stands no higher than there are records there, or than those above something settled. And so nobody
    writes something that no later change can get past (TYPE-14). -/
def COST_8 : Prop := ∀ me l r, let h := held a me l; let S := stage a h r.part; Calm l → Here h r → ¬ r.isWord → Acc L (L.run me l) r → ¬ Listed S r →
  ∀ all : List Record, (∀ x, S.there x → x ∈ all) → ∃ base, (base = 0 ∨ ∃ y, Listed S y ∧ base = y.line) ∧ r.line ≤ base + all.length
/-- What somebody who may settle has listed counts for good, whatever was or is said against it. What was written without knowing of the point, and stands on no list, came too late,
    and is refused everywhere, also on a device that could still judge it. Also GO-26, RIGHTS-37 for whatever is settled, and KNOW-7. -/
def FORGET_25 : Prop := ∀ me l r, let h := held a me l; let S := stage a h r.part; r.WellMade → Calm l → Here h r →
  (Listed S r → ∀ more, Calm more → Acc L (L.run me (l ++ more)) r) ∧ (Behind S r → ¬ Listed S r → Ref L (L.run me l) r)
/-- **An act is called final exactly if it is settled together with all that it rests on**: what it needs, the permissions that it was made under, and whatever gave it the thing that it claims (`Firm`). That holds for the work of whoever began the document too, because word that they had handed
    their place on may be on its way. **And a word is, exactly if it is in force whatever still comes.** Otherwise a library could say of a settled award that somebody may still overturn it. Also CLAIM-7. -/
def KNOW_6 : Prop := (∀ me l r, let h := held a me l; Calm l → Here h r → r.WellMade → (L.final (L.run me l) r = true ↔ Firm (stage a h r.part) r)) ∧
  ∀ me l r, let h := held a me l; Calm l → Here h r → r.isWord → (L.final (L.run me l) r = true ↔ ∀ more, a.counts (h ++ more) r)
/-- And whatever was called final counts and stays as it is, whatever comes. That goes for words too, and for a record with something broken in it. -/
def KNOW_7 : Prop := ∀ me l r, Calm l → Here (held a me l) r → L.final (L.run me l) r = true → ∀ more, Calm more →
  Acc L (L.run me l) r ∧ Acc L (L.run me (l ++ more)) r ∧ L.final (L.run me (l ++ more)) r = true
/-- However often something is sent again, sealed anew, by whomever and under whatever label, it is the same thing and counts once. That it may be packed otherwise is in `MERGE_2`. -/
def EDIT_1 : Prop := ∀ me l m m', Quiet l → .comes m ∈ l → me.key ∈ m.to → me.key ∈ m'.to → m'.names = m.names → Same m'.facts m.facts → Alike L (L.run me (l ++ [.comes m'])) (L.run me l)
/-- Who brought something, and who sealed it, decides nothing. -/
def MERGE_6 : Prop := ∀ me l (who : Message → Nat × Device), Quiet l →
  Alike L (L.run me (l.map fun | .comes m => .comes { m with label := (who m).1, by_ := (who m).2 } | e => e)) (L.run me l)
/-- Of something that is there only so many times, no more is ever taken by what counts, however many phones each gave it away or took it, whoever cheats, and however often somebody says how much there is of it. A seat is the
    case of one. **What is settled counts too**, also when its award fell since, with whoever gave it, or the word that said how much there is: whatever is not settled yet has to fit into what that leaves. The only excuse is that
    all of these claims are settled. Two people who may settle can each settle another one, apart, when somebody gave the seat away twice, and then nothing takes either of them back (FORGET-25). That is for CLAIM-2.
    And whoever stays within what they may take without asking is not refused because others were given the rest. Also SUM-1 for limits that are declared strict. -/
def CLAIM_3 : Prop := (∀ me l p g most, let h := held a me l; let s := L.run me l; let S := stage a h p; Calm l → OneName h →
  (∀ t ds need m sh, S.says t → t.part ≠ everywhere → t.body = .says (.terms g ds need m sh) → m ≤ most) → ∀ c : List (Record × Nat), (c.map (·.1)).Nodup →
    (∀ x ∈ c, S.there x.1 ∧ ¬ x.1.isWord ∧ Acc L s x.1 ∧ Asks S x.1 g x.2) → (c.map (·.2)).sum ≤ most ∨ ∀ x ∈ c, Listed S x.1) ∧
  ∀ me l r c, let h := held a me l; let S := stage a h r.part; Calm l → Here h r → ¬ r.isWord → r.claims = some c → Shared S r c → (∀ n much, ¬ Spent S c.terms n much) →
    (∀ s, S.says s → s.body ≠ .says (.lapse r.name)) → L.verdict (L.run me l) r ≠ .refused (.ground .claim)
/-- An older release that holds a record it cannot read, by somebody who may, says of whatever that may take back that it cannot decide yet, unless that is settled. And it says so for
    no other reason. So nobody without the right stops anybody's work with something that nobody can read. **And the right has to be one by which somebody can take away what others did** (`Clouds`): whoever may only read, or only add
    things, stops nothing but their own work. -/
def EVOLVE_12 : Prop := ∀ me l r, let h := held a me l; let S := stage a h r.part; let s := L.run me l; Calm l → Here h r → ¬ r.isWord →
  ((∃ q, Clouds a h r.part r q) → ¬ Listed S r → ¬ Bad S r → L.verdict s r = .waiting .newer) ∧ (L.verdict s r = .waiting .newer → ∃ q, Clouds a h r.part r q)
/-- What the library says of anybody's rights, and of a word about rights or about how things stand, is what whoever decides says. So a removal that does not count is not shown as done. And whether somebody has a right is called
    disputed just when it is. Also RIGHTS-26. -/
def RIGHTS_5 : Prop := ∀ me l, let h := held a me l; let s := L.run me l; Calm l →
  (∀ w p x, (L.may s w p x = true ↔ a.now h w p x) ∧ (L.open_ s w p x = true ↔ a.open_ h w p x)) ∧ ∀ r, Here h r → r.isWord → (Acc L s r ↔ a.counts h r)
/-- **Whoever was never let in can do nothing**, however many people they invent who let each other in, and whatever each of them signs. `G` are people whom the beginning does not name, and to whom nobody else ever gave
    anything. No act of theirs counts, and no word that takes a right. They are never said to have one, and nothing is sealed to them. The one exception is an act that somebody who may settle has listed: that person
    vouches for it, whoever made it. (That a word of theirs which takes no right counts, such as that they agree, does nothing by itself.) And where the beginning says that anybody may read a part, they may read that (OPEN-14).
    **This goes by the name that a record states** (`who`). That the device which signed it is one of theirs is for whoever decides (`Deciding.Owned`), and `devices` in front of ranks or equals sees to it. RIGHTS-4 for what a member passes on belongs to the layer of people. -/
def RIGHTS_2 : Prop := ∀ me l (G : Who → Prop), let h := held a me l; let s := L.run me l; Calm l → (∀ w, G w → w ∉ a.first) → (∀ r w, Here h r → Favours h r w → G w → G r.who) →
  (∀ w p, G w → (∀ x, (x = .read → ¬ a.anyone p) → L.may s w p x = false) ∧ (¬ a.anyone p → ∀ d, L.sealsTo s p d w = false)) ∧ ∀ r, Here h r → G r.who →
    (¬ r.isWord → Acc L s r → Listed (stage a h r.part) r) ∧ ∀ v, r.body = .says v → v.takes ≠ none → (v.takes = some .read → ¬ a.anyone r.part) → ¬ Acc L s r
/-- However many people put each other out at the same time, somebody can manage. (It follows from `RIGHTS_5` and the law `somebody`, whichever library it is: `RIGHTS_14_follows`.) -/
def RIGHTS_14 : Prop := ∀ me l, Calm l → ∃ w, L.may (L.run me l) w everywhere .manage = true

/-! # Messages, and who is given what -/

/-- A message opens as soon as every ending that it names is here, or somebody entitled says that it is no longer awaited, or both it and all that the message holds are settled, going
    by all that is open. No other word opens it, and no message opens for one honest device and not for another that has the same. Until then nothing in it is evidence, whoever sealed
    it is named, and so is what is awaited. Also GO-14, second half, FORGET-26 and GO-20. -/
def SECRET_40 : Prop := ∀ me l m, let ks := me.key :: typedKeys l; let h := held a me l; let s := L.run me l; Calm l →
  (L.opens s m = true ↔ Opens a ks h m) ∧
  (.comes m ∈ l → ¬ Opens a ks h m → (∃ k ∈ m.to, k ∈ ks ∨ .secret k ∈ h) → ∃ ns, (m.by_, ns) ∈ L.shut s ∧ ns ≠ [] ∧ ∀ n ∈ ns, n ∈ m.names ∧ ∀ r, Here h r → r.name ≠ n)
/-- **Whatever is listed as still shut is just that**: it came, this device has a secret for it, and it does not open. What it is said to wait for is named in it, is not here, and nobody entitled has let go of it. So as soon as
    somebody says that news is no longer awaited which nobody can find any more, nothing is shown as held up by it. `SECRET_40` has the other half: whatever is shut is listed. The second half of GO-14. The first, that
    somebody can settle a contradiction, is FORGET_25. -/
def GO_14 : Prop := ∀ me l d ns, let ks := me.key :: typedKeys l; let h := held a me l; Calm l → (d, ns) ∈ L.shut (L.run me l) →
  ∃ m, .comes m ∈ l ∧ m.by_ = d ∧ ¬ Opens a ks h m ∧ (∃ k ∈ m.to, k ∈ ks ∨ .secret k ∈ h) ∧ ∀ n ∈ ns, n ∈ m.names ∧ (∀ r, Here h r → r.name ≠ n) ∧ ¬ LetGo a h n
/-- Something new is sealed to exactly the devices of those whom whoever decides names for this device's owner, and that is nobody who may not read there, as far as is known here. Where managers have ranks it is everybody who may. Where they
    are equal, and two dispute, it can be fewer: whoever had heard that somebody is out does not seal to them again because that is disputed later (`Deciding.sealsTo`). Also SECRET-17, once the news is here, RIGHTS-20 and RIGHTS-3. -/
def SECRET_26 : Prop := ∀ me l p d w, let h := held a me l; Calm l → (L.sealsTo (L.run me l) p d w = true ↔ a.sealsTo h me.who w p ∧ a.acts h w d)
/-- What this content is, that somebody's lock closed here. The words have to have come with the very putting that made or brought it here. -/
def ContentOf (c : Scene) (h : List Fact) (i : Id) (n : Nat) (x : Content) : Prop := ∃ m, Makes K c m ∧ m.item = i ∧ ∃ (lk salt : Int), LockAt c m.at_ n lk ∧ lk = x + salt ∧ .content m.at_ n x salt ∈ h
/-- Words are shown to somebody exactly if they may read there, and the thing is on view, or deleted or replaced and they may look at it, and nobody erased the words, and they fit the
    lock of whoever made it. Also CHEAT-6, TEXT-1, SECRET-10, SECRET-13, SECRET-16, SECRET-39 and TYPE-26. -/
def CHEAT_7 : Prop := ∀ me l w p i n, let h := held a me l; let s := L.run me l; let c := scene a L s h p; Calm l →
  let ok := Reads a h w p ∧ (Speaks K o c i ∨ MayLook K o c w i) ∧ ¬ Blanked K o c i n
  (∀ x, L.shows s w p i n = .says x → ok ∧ ContentOf K c h i n x) ∧ (ok → (∃ x, ContentOf K c h i n x) → ∃ x, L.shows s w p i n = .says x)
/-- What was typed as one shows as one: whoever may see it sees all of just that, on every device and whatever else happened there. A letter or an emoji is one thing with one content,
    and nothing in this model can name a half of it. Also CHEAT-6. -/
def TEXT_1 : Prop := ∀ me you l m w v p i n x y, Calm l → Calm m → Same (held a me l) (held a you m) → OneName (held a me l) → OneOpening (held a me l) →
  L.shows (L.run me l) w p i n = .says x → L.shows (L.run you m) v p i n = .says y → x = y
/-- **A word on which the place of `w` rests, or rested.** It gives them something or ends it, and so for whoever said such a word, and so on. Bob let Carol in, and Alice put Bob out with all that he did. The word that did it says "Bob", and Carol is
    out by it. -/
inductive Bears (h : List Fact) : Who → Record → Prop where
  | own (w s v) (here : Here h s) (b : s.body = .says v) (is : v.gives w ∨ ∃ x l, v = .stop w x l) : Bears h w s
  | by_ (w t s v) (more : Bears h w t) (here : Here h s) (near : Near t.part s.part) (b : s.body = .says v) (is : v.gives t.who ∨ ∃ x l, v = .stop t.who x l) : Bears h w s
/-- Whoever may read a part and is given what any member gives them works out the same for themselves: the same verdicts and the same pages, whatever they may not read. And from parts
    where they hold no right they are given nothing, but for the words on which their place rested (`Bears`). Otherwise nobody could ever tell them that they are out (RIGHTS-32). Also JOIN-3, JOIN-10, GO-19, GO-20 and SECRET-35. -/
def JOIN_2 : Prop := ∀ me you l w p, let h := held a me l; let g := L.gives (L.run me l) w; Calm l →
  (Reads a h w p → (∀ r, r.part = p → L.verdict (L.on you g) r = L.verdict (L.run me l) r) ∧ ∀ b, L.page (L.on you g) w p b = L.page (L.run me l) w p b) ∧
  ∀ r, .record r ∈ g → r.part ≠ everywhere → (∃ x, a.now h w r.part x) ∨ Bears h w r
/-- One copy for oneself is enough to begin again from, on a new device, with the secret that opens it. **It opens with a secret of its owner, and with no other**: the one of this device, or one that they typed in, or one that a word of
    theirs names as theirs. A recovery secret that somebody keeps on paper is let in like one more device (`letIn`). So the phone can make a copy that opens with it, although it was chosen on the laptop. Sealing something for a secret does not
    take the secret. A copy that is sealed to nobody, or to somebody else, is none. Also MERGE-11 and FORGET-6. That such a device may write is for `RIGHTS_30`. What is still shut goes along with a copy only from the fifth layer on. -/
def JOIN_13 : Prop := (∀ me l, Quiet l → me.key ∈ (L.copy (L.run me l)).to ∧ ∀ k ∈ (L.copy (L.run me l)).to, k = me.key ∨ .key k ∈ l ∨
    ∃ s d, a.counts (held a me l) s ∧ s.who = me.who ∧ a.acts (held a me l) me.who s.device ∧ s.body = .says (.letIn d k)) ∧
  ∀ me you l, Quiet l → you.who = me.who → ∀ k ∈ (L.copy (L.run me l)).to, Alike L (L.run you [.key k, .comes (L.copy (L.run me l))]) (L.run me l)
/-- **Whoever may read a part has its words as well**, on a device that has only what any one member gave them: just those that this member would show them. Otherwise somebody is let in, and every note is empty. `JOIN_2` says it of
    verdicts and pages. That it gets there is for the layer about many devices. -/
def JOIN_12 : Prop := ∀ me you l w p i n, let h := held a me l; let g := L.gives (L.run me l) w; Calm l → OneName h → Reads a h w p → ∀ x, L.shows (L.on you g) w p i n = .says x ↔ L.shows (L.run me l) w p i n = .says x
/-- **Whoever may not read a part is told just that**, whatever they ask about it, and never whether something is there, was deleted or replaced, where it lies, or which values it has. And of a part where they hold no right **they
    are given nothing at all**, neither records, nor the heads of those that this release cannot read, nor who changed what there, but for the words on which their place rested (`Bears`). `JOIN_2` says the last of records only.
    The questions that name no reader, such as who made something (`credits`), are for whoever owns the device. What somebody wrote themselves they are not told here either (LOCAL-6 is for the sixth layer). -/
def SECRET_35 : Prop := ∀ me l w p, let h := held a me l; let s := L.run me l; Calm l →
  (¬ Reads a h w p → ∀ i, L.look s w p i = .mayNotRead ∧ L.where_ s w p i = none ∧ (∀ b, L.page s w p b = []) ∧ (∀ k, L.field s w p i k = []) ∧ (∀ m, L.marked s w p m i = false) ∧ ∀ n, L.shows s w p i n = .mayNotRead) ∧
  ∀ f ∈ L.gives s w, f.part = some p → p ≠ everywhere → (∃ x, a.now h w p x) ∨ ∃ r, f = .record r ∧ Bears h w r
/-- **Nobody is given words that would not be shown to them**, and nobody is given a secret in this way, whatever they ask for and whatever they have a right to elsewhere. `CHEAT_7` says what is
    shown, and only about the screen. Without this a library could hand all words to everybody and keep every other line. Also SECRET-10, SECRET-12, SECRET-16, SECRET-39 and JOIN-10. -/
def SECRET_13 : Prop := ∀ me l w, let h := held a me l; let s := L.run me l; Calm l → (∀ j n x k, .content j n x k ∈ L.gives s w →
  ∃ p m, Makes K (scene a L s h p) m ∧ m.at_ = j ∧ L.shows s w p m.item n = .says x) ∧ ∀ k, .secret k ∉ L.gives s w
/-- The same history with other words behind one lock. -/
def swap (i : Id) (n : Nat) (g : Content → Content) : Fact → Fact | .content j m c s => if j = i ∧ m = n then .content j m (g c) ((c : Int) + s - g c) else .content j m c s | f => f
/-- Somebody who is never given one content of one thing sees and is given exactly the same, whatever that content is. And no verdict asks for it. Also SECRET-8, SECRET-9 and TYPE-15.
    What a kind of data makes of what it may not read comes in with `SUM_1`. -/
def SECRET_7 : Prop := ∀ me h w i n g, (∀ c k, .content i n c k ∉ L.gives (L.on me h) w) → let s := L.on me h; let t := L.on me (h.map (swap i n g))
  (∀ p j m, L.shows t w p j m = L.shows s w p j m) ∧ (∀ f, f ∈ L.gives t w ↔ f ∈ L.gives s w) ∧ L.verdict t = L.verdict s ∧ L.page t w = L.page s w
/-- What was made for another document, half a word that somebody is typing, and damage change nothing. And half a word stands beside the document and in no page. **Of each device only the last one shows**, so what somebody took back is
    gone from every screen with the next one that they send. And it shows only if it comes from a device of somebody who may write there. Also EDIT-7, LOCAL-13, KNOW-3 and CHEAT-9. -/
def EDIT_17 : Prop := (∀ me h k f, (match f with | .record r | .newer r _ _ => r.doc ≠ home | .live .. | .junk _ => True | _ => False) → Alike L (L.on me (h ++ f :: k)) (L.on me (h ++ k))) ∧
  ∀ me h p d c, (d, c) ∈ L.lives (L.on me h) p ↔ (∃ n, .live d p n c ∈ h ∧ ∀ m x, .live d p m x ∈ h → m ≤ n) ∧ ∃ w, a.acts h w d ∧ a.now h w p .add

/-! # Things -/

/-- A thing is shown exactly if it is on view, and it shows where it lies. A box shows its things in their order, each once. That is what every other line about things goes by.
    Also MERGE-9, SEQ-1 and EDIT-4. -/
def TYPE_3 : Prop := ∀ me l w p, let h := held a me l; let s := L.run me l; let c := scene a L s h p; Calm l → OneName h → Reads a h w p →
  (∀ i, L.look s w p i = .present ↔ OnView K o c i) ∧ (∀ i sp, L.where_ s w p i = some sp ↔ OnView K o c i ∧ ∃ m, Lies K o c i m ∧ m.spot = sp) ∧ ∀ b, Page K o c b (L.page s w p b)
/-- Each other answer about a thing means what it says: nothing is known of it, or something names it and it has not come, or its maker's record waits, or it is out with its maker, or
    it was erased, or a newer value stands there, or it was deleted, or only something around it is gone. Also KNOW-1, KNOW-4 and KNOW-5. -/
def KNOW_8 : Prop := ∀ me l w p i, let h := held a me l; let s := L.run me l; let c := scene a L s h p; Calm l → Reads a h w p →
  let named := ∃ r, c.there r ∧ i.act ∈ r.names; let known := Knows c.there i; let there := There K c i
  (L.look s w p i = .unknown ↔ ¬ known ∧ ¬ named) ∧ (L.look s w p i = .notHere ↔ ¬ known ∧ named) ∧
  (L.look s w p i = .waiting ↔ known ∧ ¬ there ∧ ∃ x, Source c.there i x ∧ (L.verdict s x).isWaiting = true) ∧
  (L.look s w p i = .excluded ↔ known ∧ ¬ there ∧ ∀ x, Source c.there i x → ¬ (L.verdict s x).isWaiting = true) ∧
  (L.look s w p i = .erased ↔ there ∧ ¬ OnView K o c i ∧ Erased K o c i) ∧
  (L.look s w p i = .replaced ↔ there ∧ ¬ OnView K o c i ∧ ¬ Erased K o c i ∧ Free K o c i) ∧
  (L.look s w p i = .hidden ↔ there ∧ ¬ OnView K o c i ∧ ¬ Erased K o c i ∧ ¬ Free K o c i ∧ ¬ LetsSee K o c i i) ∧
  (L.look s w p i = .inside ↔ there ∧ ¬ OnView K o c i ∧ ¬ Erased K o c i ∧ ¬ Free K o c i ∧ LetsSee K o c i i)
/-- **Of each thing that a record did it is said whether that comes to anything, and if not, what is lacking.** It works if the record counts, nothing there is closed, and whatever it
    was done to is there. If that is out with its maker, it comes to nothing and is named. If it is not known yet, or waits, nobody can say. So three states of a target get three
    answers, although the record itself counts in all of them. Also RIGHTS-9 and GO-23. -/
def KNOW_4 : Prop := ∀ me l r n e, let h := held a me l; let s := L.run me l; let c := scene a L s h r.part; let f := L.fate s ⟨r.name, n⟩; Calm l → OneName h → Here h r → r.effects[n]? = some e →
  let waits x := (L.verdict s x).isWaiting = true
  (f = .works ↔ Did c r n e ∧ ∀ i ∈ e.does.on, There K c i) ∧ (f = .notYet ↔ f ≠ .works ∧ (waits r ∨ ∃ i ∈ e.does.on, ¬ Knows c.there i ∨ ∃ x, Source c.there i x ∧ waits x)) ∧
  (∀ i, f = .nothing (some i) → i ∈ e.does.on ∧ Knows c.there i ∧ ¬ There K c i) ∧ (f = .nothing none → ¬ Did c r n e)
/-- Of whatever is on view the library names who made it, by which agent, and who brought it here if that was somebody else. So nobody's work passes for anybody else's, and a bot's never for
    that of whoever it works for, also after somebody moved it. Also APP-7. -/
def EDIT_10 : Prop := ∀ me l w p i, let h := held a me l; let s := L.run me l; let c := scene a L s h p; Calm l → OneName h → Reads a h w p → L.look s w p i = .present →
  ∃ m r n e, Makes K c m ∧ m.item = i ∧ m.at_ = ⟨r.name, n⟩ ∧ At h p r ∧ r.effects[n]? = some e ∧
    ((∃ k sp ls, e.does = .make k sp ls ∧ L.credits s p i = some (r.who, r.run, none)) ∨ ∃ b sp, e.does = .bring b sp ∧ L.credits s p i = some (b.maker, b.run, some r.who))
/-- Whatever is shown was made here by an act that counts, or brought here by one, or it is a box that stays for the sake of what others put into it. So nothing that does not count
    shows, whoever moves it. Also EDIT-10, RIGHTS-2 and MERGE-9. -/
def TYPE_1 : Prop := ∀ me l w p i, let h := held a me l; let s := L.run me l; let c := scene a L s h p; Calm l → OneName h → Reads a h w p → L.look s w p i = .present →
  ∃ r n e, At h p r ∧ r.effects[n]? = some e ∧ ((∃ k sp ls, e.does = .make k sp ls ∧ i = ⟨r.name, n⟩ ∧ (Acc L s r ∨ a.once h r ∧ (K k).keep = true ∧ Used K c i)) ∨
    ∃ b sp, e.does = .bring b sp ∧ i = b.id ∧ Acc L s r)
/-- A box that is not there shows nothing. While somebody deletes a box, somebody else puts something new into it: that saves everything in it that was not itself deleted, or only
    itself, what it stands in, and whatever else has come in since, as the kind of the box says. This is said for parts where everybody who did something could have read what was deleted there (`Scene.Open`). Nobody
    else saves anything (`SECRET_12`), not even the title of the box. Also TYPE-12 and UNDO-7. -/
def TYPE_13 : Prop := ∀ me l w p b y k, let h := held a me l; let s := L.run me l; let c := scene a L s h p; let shown i := L.look s w p i = .present
  let sound z := (∀ d, ¬ Cuts K o c d z) ∧ (∀ d, ¬ Wipes K o c d z) ∧ (∃ m, Lies K o c z m) ∧ ∀ u, ¬ Passed K o c u z
  Calm l → OneName h → OneThing c.there → Reads a h w p → KindOf c b k →
  (∀ i sp x, shown i → L.where_ s w p i = some sp → sp.box = some x → shown x) ∧
  ((K k).put = .nothing → (K k).moved = false → (∃ d, Cuts K o c d b) → ¬ shown b) ∧
  -- Something new was made in it that nobody who deleted it had seen, that nobody deleted, and around which nothing up to the box was deleted either.
  (In1 K c y b → (∀ d, Cuts K o c d b → ¬ SeenBy c d y) → (∃ m b1, Puts K c m ∧ m.item = y ∧ m.first = true ∧ m.spot.box = some b1 ∧ (b1 = b ∨ In1 K c b1 b)) →
    (∀ d, ¬ Cuts K o c d y) →
    (∀ z, In1 K c y z → In1 K c z b → ∀ d, ¬ Cuts K o c d z) → (∃ m, Lies K o c b m) → (∀ d, ¬ Wipes K o c d b) → (∀ u, ¬ Passed K o c u b) → (∀ z, In K o c b z → sound z) →
    (c.Open → (K k).put ≠ .nothing → shown b) ∧
    (c.Open → (K k).put = .everything → ∀ x, In K o c x b → (∀ z, (z = x ∨ In K o c x z ∧ In K o c z b) → sound z) → shown x) ∧
    ((K k).put = .itself → (K k).moved = false → (∃ d, Cuts K o c d b) → ∀ x, shown x → In K o c x b → ∃ y m, (y = x ∨ In K o c y x) ∧ Lies K o c y m ∧ ∀ d, Cuts K o c d b → ¬ SeenBy c d m.at_))
/-- An act that puts many things somewhere keeps its effect on each of them, whatever becomes of the others, until another act that counts puts that one elsewhere, or somebody takes
    this back. A deletion rests on nothing, so it goes on hiding what it hid, whatever else it covered. And whatever says that it needs others counts only while all of them do. Also
    RIGHTS-10, APP-3 and TYPE-9. -/
def EDIT_16 : Prop := ∀ me l w p r n i sp e, let h := held a me l; let s := L.run me l; let c := scene a L s h p; Calm l → OneName h → Reads a h w p →
  let m : Putting := ⟨⟨r.name, n⟩, i, sp, r.line, e.saw, false⟩
  Did c r n e → c.Open → e.does = .put i sp → sp.box = none → There K c i → ¬ Undone c m → (∀ u, ¬ Passed K o c u i) →
  (∀ x, Puts K c x → x.item = i → x.at_ = m.at_ ∨ Earlier (x.line, x.at_) (m.line, m.at_)) →
  (∀ d, ¬ Cuts K o c d i) → (∀ d, ¬ Wipes K o c d i) → L.where_ s w p i = some sp ∧
  ((∃ e ∈ r.effects, (∃ x, e.does = .hide x) ∨ e.does.erases = true) → r.needs = []) ∧
  (¬ Listed (stage a h p) r → ∀ m ∈ r.needs, ∃ x, At h p x ∧ x.name = m ∧ Acc L s x)
/-- Nothing is in two places, and nothing is inside itself, whatever moves crossed. That is, no two boxes show one thing, and whoever goes from a thing to what the library says it lies in, and on from that, never comes back to it.
    Also MOVE-1, first half. -/
def TREE_1 : Prop := ∀ me l w p, let s := L.run me l; Calm l → OneName (held a me l) → Reads a (held a me l) w p → (∀ i b b', i ∈ L.page s w p b → i ∈ L.page s w p b' → b = b') ∧
  ∀ i, ¬ Relation.TransGen (fun x b => ∃ sp, L.where_ s w p x = some sp ∧ sp.box = some b) i i
/-- Moves never make anything disappear, however they cross. Where nothing was deleted, erased or replaced, and what each thing was made in counts, everything that was made is on view,
    and so is all that is around it. Where something was deleted, a move that no longer fits, because it would put something inside itself, does not put the thing back into a folder that is
    gone (`Sunk`). It goes to the top. -/
def TREE_2 : Prop := ∀ me l w p, let h := held a me l; let s := L.run me l; let c := scene a L s h p; Calm l → OneName h → Reads a h w p →
  (∀ r n e x, Did c r n e → e.does ≠ .hide x ∧ e.does ≠ .erase x) → (∀ u i, ¬ Passed K o c u i) → (∀ m b, Makes K c m → m.spot.box = some b → ∃ n, Makes K c n ∧ n.item = b) →
  ∀ m, Makes K c m → L.look s w p m.item = .present
/-- A field has exactly the values on view that the author of no other value on view there had seen, each once, for everybody the same. If one is taken back or thrown out, those that
    it had replaced are there again, by whoever made them. Also REG-2, REG-3, MAP-2 and APP-4. -/
def REG_1 : Prop := ∀ me l w p b k, let h := held a me l; let s := L.run me l; Calm l → OneName h → Reads a h w p → Field K o (scene a L s h p) b k (L.field s w p b k)
/-- What somebody put right below something stands below it on every page, or above it if they put it there, whatever came later, also when that was deleted meanwhile, as long as it is
    where it was. Also SEQ-5, SEQ-7 and UNDO-9. -/
def SEQ_2 : Prop := ∀ me l w p b x y mx my below, let h := held a me l; let s := L.run me l; let c := scene a L s h p; Calm l → OneName h → Reads a h w p →
  Lies K o c x mx → Lies K o c y my → mx.spot.slot.hangs = some (some my.at_, below) → (∃ q, PlaceOf o c my.at_ q) →
  if below then ¬ [x, y].Sublist (L.page s w p b) else ¬ [y, x].Sublist (L.page s w p b)
/-- What hangs from one letter stays together: no letter that does not hang from it ever stands between two that do, whatever was moved, deleted or refused, and whoever typed it.
    Whoever types on types each letter right below the one before, so every run stays whole. Also SEQ-4, for whoever types above. -/
def SEQ_3 : Prop := ∀ me l w p b f x i j mi mj mx qf qi qj qx, let h := held a me l; let s := L.run me l; let c := scene a L s h p; Calm l → OneName h → Reads a h w p →
  Lies K o c i mi → Lies K o c j mj → Lies K o c x mx →
  PlaceOf o c f qf → PlaceOf o c mi.at_ qi → PlaceOf o c mj.at_ qj → PlaceOf o c mx.at_ qx →
  o.Hangs qf qi → o.Hangs qf qj → ¬ o.Hangs qf qx → ¬ [i, x, j].Sublist (L.page s w p b)
/-- In a chat nothing stands above the last thing that its author had seen (`SEQ_2`). **Otherwise the earlier time stands above the later one**, whatever either had seen. The only excuse is
    that whoever stated the earlier one had followed something that states a time as late as the later one, and that stands below all that the other had seen. So if nobody states a time
    that contradicts what they had seen, the order is simply that of the times, and somebody whose clock is wrong moves only what answers them. -/
def SEQ_8 : Prop := ∀ me l w p b x y mx my z z' d e, let h := held a me l; let s := L.run me l; let c := scene a L s h p; Calm l → OneName h → Reads a h w p →
  Lies K o c x mx → Lies K o c y my → mx.spot.slot = .dated z → my.spot.slot = .dated z' → States c mx.at_ d → States c my.at_ e → d < e →
  (∀ u, z = some u ∨ z' = some u → ∃ q, PlaceOf o c u q) →
  (∀ u t, Followed c mx.at_ u → States c u t → e ≤ t → ∃ v, z' = some v ∧ ¬ ∃ q q', PlaceOf o c v q ∧ PlaceOf o c u q' ∧ o.before q q') → ¬ [y, x].Sublist (L.page s w p b)
/-- A letter shows a mark exactly if the mark covers it and no other that it cannot share the letter with comes later. A mark moves with the letters that it was put on. It covers what
    was typed between two of them, if its kind says so, wherever they stand now, and never a letter that its author saw and left out. Also MARK-3, MARK-4, MARK-5 and MOVE-3. -/
def MARK_2 : Prop := ∀ me l w p m x, let h := held a me l; let s := L.run me l; let c := scene a L s h p; Calm l → Reads a h w p →
  (L.marked s w p m x = true ↔ OnView K o c x ∧ MarkedBy K o c m x) ∧
  ∀ mp t u v, L.marked s w p m x = true → Lies K o c m mp → mp.spot.slot = .over t u v → x ∈ mp.saw → x ∈ t
/-- What comes from another part comes by one record of this part, which counts by the right and the bound of whoever brings it, by what is known here, and by nothing else. It is there
    once, however many bring it. It shows who made it and who brought it, and a piece whose signature does not fit never comes in. And what the library signs for a move names nothing
    from the part that it comes from, but for the pieces themselves. A card brings along what lies in it, and that names the card. Also GO-24 and APP-7. -/
def MOVE_4 : Prop := (∀ me l p i w run v, let h := held a me l; let c := scene a L (L.run me l) h p; Calm l →
    L.credits (L.run me l) p i = some (w, run, some v) → ∃ r n e b sp, Did c r n e ∧ e.does = .bring b sp ∧ b.id = i ∧ b.maker = w ∧ r.who = v ∧ (Listed (stage a h p) r ∨ b.fits = true)) ∧
  (∀ me l w p b, Calm l → OneName (held a me l) → Reads a (held a me l) w p → (L.page (L.run me l) w p b).Nodup) ∧
  ∀ me l win from_ item into box u v d f, Calm l → from_ ≠ into → into ≠ everywhere → L.ask (L.run me l) win (.across from_ item into box u v) d = .done f →
    (∃ r, .record r ∈ f ∧ r.part = into ∧ ∃ e ∈ r.effects, ∃ b sp, e.does = .bring b sp ∧ b.id = item) ∧
    ∀ r, .record r ∈ f → (r.part = into ∨ r.part = from_) ∧ ∀ n ∈ r.names ++ r.under ++ r.heard ++ r.past.map (·.2),
      (∃ x, Here (held a me l) x ∧ Near r.part x.part ∧ x.name = n) ∨ ∃ e ∈ r.effects, ∃ b sp, e.does = .bring b sp ∧ b.id.act = n

/-! # What is lacking, and contradictions -/

/-- What record `f` by `w` says of thing `i` is here, and it tells of record `n`. -/
def TellsOf (h : List Fact) (p : Part) (i : Id) (w : Who) (f n : Name) : Prop := (∃ so past, .extract f w p (.trail i so past) ∈ h ∧ n ∈ so) ∨
  ∃ r, Here h r ∧ r.part = p ∧ r.who = w ∧ r.name = f ∧ (n = f ∧ i ∈ r.ids ∨ (i, n) ∈ r.past)
/-- Whoever has lost either of these two rights has records that no longer count. -/
def Word.endsWriting (w : Who) (ns : List Name) (v : Word) : Prop := v = .stop w .add ns ∨ v = .stop w .change ns
/-- Record `n` by `w`, which changed `i`, is here, and every ending of their right to add or change something there that counts honours a record that tells of it. -/
def StillStands (h : List Fact) (p : Part) (i : Id) (w : Who) (n : Name) : Prop := (∃ r, Here h r ∧ r.part = p ∧ r.who = w ∧ r.name = n ∧ i ∈ r.ids) ∧
  ∀ s v ns, a.counts h s → Near p s.part → s.body = .says v → v.endsWriting w ns → n ∈ ns ∨ ∃ f ∈ ns, TellsOf h p i w f n
/-- Of the records by `w` in this part that are known here, if only from a word about some other thing, nothing tells of a later one than `f`. -/
def Newest (h : List Fact) (p : Part) (w : Who) (f : Name) : Prop := (∃ i so past, .extract f w p (.trail i so past) ∈ h) ∧
  ∀ g i so past, .extract g w p (.trail i so past) ∈ h → f ∈ past → g = f
/-- A device that has opened only some things of a part says that something of somebody's may be lacking in one of them, exactly if that is so: something could still come that stands
    there and does not now, and there is reason to expect it. Either a right of theirs has ended here, or something here tells of it, or their newest record that is known here will,
    once what it says of this thing has come. So whatever somebody signs after they were put out neither hides anything nor makes anything seem to be lacking. Also APP-5. -/
def KNOW_19 : Prop := ∀ me l p i w, let h := held a me l; Calm l → OneName h → (L.lacks (L.run me l) p i w = true ↔
  ∃ later n, let k := h ++ later; (∀ s, .record s ∈ later → ¬ s.isWord) ∧ OneName k ∧ StillStands a k p i w n ∧ ¬ StillStands a h p i w n ∧
    ((∃ s v ns, a.counts h s ∧ Near p s.part ∧ s.body = .says v ∧ v.endsWriting w ns) ∨ ∃ f, TellsOf h p i w f n ∨ Newest h p w f ∧ TellsOf k p i w f n))
/-- Two statements that cannot both hold. -/
def Word.against : Word → Word → Bool
  | .give w x _ _, .stop v y _ | .stop v y _, .give w x _ _ => w == v && x == y
  | .hand w _ _, .hand v _ _ => w != v
  | .award t c k, .award t' c' k' => t == t' && c == c' && k != k'
  | .award _ c _, .lapse c' | .lapse c', .award _ c _ => c == c'
  | .follows x v _, .follows y w _ => x == y && v != w
  | .terms g d n m s, .terms g' d' n' m' s' => g == g' && (d != d' || n != n' || m != m' || s != s')
  | .declare r a k, .declare r' a' k' => r == r' && k == k' && a != a'
  | .shown i b, .shown j b' => i == j && b != b'
  | .admit u w, .admit u' w' => u == u' && w != w'
  | _, _ => false
/-- Or two that each give away something, and together more of it than there is. Two seats of a hundred, given away on two phones, are no contradiction. -/
def TooMuch (h : List Fact) (v w : Word) : Prop := ∃ t c k c' k', v = .award t c k ∧ w = .award t c' k' ∧ c ≠ c' ∧
  ∃ s g ds need most sh, Here h s ∧ s.name = t ∧ s.body = .says (.terms g ds need most sh) ∧ most < k + k'
/-- Both are by one person, and neither maker had heard of the other. It says nothing about good or bad faith (CHEAT-2, CHEAT-8). -/
def Contradict (h : List Fact) (r s : Record) : Prop := r.who = s.who ∧ r.part = s.part ∧ r.name ∉ s.heard ∧ s.name ∉ r.heard ∧
  ∃ v w, r.body = .says v ∧ s.body = .says w ∧ (v.against w = true ∨ TooMuch h v w)
/-- Two such statements are noticed whenever both are here, in whatever order they came, and nothing else is called a contradiction. Also CHEAT-2 and FORGET-10. -/
def CHEAT_1 : Prop := ∀ me l n m, let h := held a me l; Calm l → (L.clashes (L.run me l) n m = true ↔ ∃ r s, Here h r ∧ Here h s ∧ r.name = n ∧ s.name = m ∧ Contradict h r s)

/-! # A device over time -/

/-- These records may go: somebody entitled settled them, and nothing that shows was made, brought or put where it is by one of them. -/
def MayGo (h : List Fact) (n : Name) : Prop := SettledHere a h n ∧ ∀ p i m, let c := sceneWith a h p fun r => At h p r ∧ Good (stage a h p) r
  OnView K o c i → Lies K o c i m → i.act ≠ n ∧ m.at_.act ≠ n
/-- However often a device tidies up, in between or at the end, it answers as if it never had, **but for what it was allowed to let go of**. If it had to answer as if nothing had gone
    also about that, it could let go of nothing. **And what it let go of it calls missing, and never refused.** Otherwise something that was final could turn into something refused. Also FORGET-1 to FORGET-4 and FORGET-6. What is left of
    it is for `SECRET_30` and COST-3. -/
def FORGET_5 : Prop := ∀ me l, Quiet l → let m := l.filter fun | .tidies => false | _ => true
  Calm m ∧ ∃ gone : Name → Prop, (∀ n, gone n → MayGo K a o (held a me m) n) ∧ AlikeBut L gone (L.run me l) (L.run me m) ∧
    ∀ r, gone r.name → L.verdict (L.run me l) r = L.verdict (L.run me m) r ∨ L.verdict (L.run me l) r = .waiting .missing
/-- It asks for something that is a wish of this device's owner and no evidence. Such a request goes by itself. One of several that is a wish makes all of them one. -/
def Request.wish : Request → Bool
  | .forbid _ | .wipe => true
  | .knowing _ q | .claim _ _ q | .share _ q => q.wish
  | .several l | .whole l _ => l.attach.any fun ⟨q, _⟩ => q.wish
  | _ => false
/-- What was made for this request, after these events. A request that was answered before, or refused, or that led to a question, leaves nothing. -/
def Library.did (me : Owner) (past : List Event) (w n : Nat) (q : Request) (d : Name) : List Event :=
  match L.answered (L.run me past) n, L.ask (L.run me past) w q d with | none, .done f => [Library.bundle me f] | _, _ => []
/-- The same events, with a message in the place of each request that was carried out, which holds just what was made for it. `past` is what happened before them. -/
def replaced (did : List Event → Nat → Nat → Request → Name → List Event) : (past l : List Event) → List Event
  | _, [] => []
  | past, .asks w n q d :: l => did past w n q d ++ replaced did (past ++ [.asks w n q d]) l
  | past, e :: l => e :: replaced did (past ++ [e]) l
abbrev asCame (me : Owner) (l : List Event) : List Event := replaced (L.did me) [] l
/-- **Whatever happens to a device, in any order, and whatever its owner asks for meanwhile, it is as if only that had come to it which it still remembers**, and what was made there had come as messages of its own. So nothing that is left rests on something
    that was lost, and every statement about calm events holds after any crash, and for somebody who writes. Without the requests a library could go blank as soon as Alice has typed a letter and then something of Bob's arrives, and keep every other line.
    What it tells its owner of its own accord is the same as well, as long as they asked for nothing and the storage was not full. **And whatever happens besides**, also if a stored piece is lost, or its owner does not want something there: it answers
    as one that has just received some of what this one had received and made, and nothing else. What its clock hides is for `COST_18`. -/
def LOCAL_3 : Prop :=
  (∀ me l, (∀ x ∈ l, match x with | .asks .. | .clock _ | .loses _ | .full => False | _ => True) → Quiet (remembers l) ∧ Alike L (L.run me l) (L.run me (remembers l))) ∧
  (∀ me l, (∀ x ∈ l, match x with | .asks _ _ q _ => q.wish = false | .clock _ | .loses _ => False | _ => True) → let m := remembers (asCame L me l); Quiet m ∧ AlikeBut L (fun _ => False) (L.run me l) (L.run me m)) ∧
  ∀ me l, (∀ x ∈ l, match x with | .tidies | .clock _ => False | _ => True) → ∃ k : List Fact, (∀ f ∈ k, f ∈ held a me (asCame L me l)) ∧ Common L (L.run me l) (L.on me k)
/-- **A device's own clock decides nothing.** However often it looks at it, in between or at the end, no verdict is another one, nothing is final that would not be, nobody has another right, nothing is lost and nothing came in, and nothing shows that
    would not show without any clock. It may hide something, and show that again when the clock is right. What it hides is for FORGET-24. A phone that is a year ahead treats midnight as any other moment. What the day is for everybody is
    said by somebody who may (`Word.today`). -/
def COST_18 : Prop := ∀ me l, (∀ x ∈ l, match x with | .asks _ _ q _ => q.wish = false | .loses _ => False | _ => True) →
  let t := L.run me l; let s := L.run me ((asCame L me l).filter fun | .clock _ => false | _ => true)
  L.verdict t = L.verdict s ∧ L.final t = L.final s ∧ L.may t = L.may s ∧ L.holds t = L.holds s ∧ ∀ w p i, L.look t w p i = .present → L.look s w p i = .present
/-- What was here when the storage said "saved" is here after any crash, whoever made it, and so is what a request was answered with, unless the storage itself loses a piece. Nothing has gone out that a crash could take away. (Half a word
    that somebody is typing may be gone. It is not meant to last.) A
    request number that was used takes effect once, and what was made for a request is as good as a message that came. **But for a wish of its owner** (`Request.wish`): that is no evidence, so no message could say the same, and
    `LOCAL_22` says what becomes of it. If this were said of wishes too, a device would have to go on showing words that it no longer has. And two copies of one device that go on from one state, with other
    chance, never make two records of one name. One request can need several records, such as one in each of two parts. Their names come from the same chance, and nobody else draws one of them. Also EDIT-2, EDIT-11, EDIT-12 and CHEAT-10. -/
def LOCAL_2 : Prop := (∀ me l m, (∀ x ∈ m, x ≠ .tidies ∧ (∀ n, x ≠ .turnsBack n) ∧ (∀ f, x ≠ .loses f) ∧ ∀ w n q d, x ≠ .asks w n q d) → let s := L.run me l; let t := L.run me (l ++ .saved :: m ++ [.crash])
    (∀ f, L.holds s f = true → L.holds t f = true) ∧ ∀ n, L.answered s n ≠ none → L.answered t n = L.answered s n) ∧
  (∀ me l, ∀ m ∈ L.sent (L.run me l), ∀ f ∈ m.facts, (∀ i n c k, f ≠ .content i n c k) → (∀ d p n c, f ≠ .live d p n c) → L.holds (L.step (L.run me l) .crash) f = true) ∧
  (∀ me l w n q d, let s := L.run me l; let t := L.step s (.asks w n q d); (L.answered s n ≠ none → Alike L t s ∧ L.answered t n = L.answered s n) ∧
    (L.answered s n = none → L.answered t n = some (L.ask s w q d) ∧ ∀ f, q.wish = false → L.ask s w q d = .done f → (∀ x ∈ f, L.holds t x = true) ∧ Alike L t (L.step s (Library.bundle me f)))) ∧
  ∀ me you l m w v q q' d d' f f' r r', d ≠ d' → L.ask (L.run me l) w q d = .done f → L.ask (L.run you m) v q' d' = .done f' → (∀ x, .record x ∈ f → x.name ≠ d') → (∀ x, .record x ∈ f' → x.name ≠ d) →
    .record r ∈ f → .record r' ∈ f' → r.name ≠ r'.name
/-- The news of an ending never waits for other news: whatever a device sends that holds the word of one names no ending that is not in the same message. Two messages that each held what
    the other waits for would stay shut for ever. The rest of SECRET-40. -/
def GO_7 : Prop := ∀ me l, ∀ m ∈ L.sent (L.run me l), ∀ r w, .record r ∈ m.facts → r.body = .says w → w.endsReading = true → ∀ n ∈ m.names, ∃ x, .record x ∈ m.facts ∧ x.name = n

/-! # Stated, and not yet shown of any library

    What a library writes for its owner, what it destroys, and what a kind of data makes of its things. Each comes in with the layer that `whole.tsv` gives. -/

/-- Whoever may add something in a part, and has not made as many records there as others keep of them, can do so in any state, without reaching anyone, and sees it at once. What goes out
    makes that one thing and does nothing else. Also EDIT-15, and the half of UNDO-1 that is about what one did not do. How much room there is follows from the evidence. A library that
    simply says that there is none does not keep this. -/
def LOCAL_1 : Prop := ∀ me l win p k b u v cs d, let h := held a me l; let s := L.run me l; let c := scene a L s h p; Calm l → OneName h → a.now h me.who p .add → a.now h me.who p .read → a.acts h me.who me.device →
  (∀ i, b = some i → OnView K o c i) → (∀ i, u = some i ∨ v = some i → OnView K o c i) → Unused h d →
  HasRoom a h me.who p → (∀ x, (stage a h p).says x → ∀ b hs l, x.body ≠ .says (.close b hs l)) →
  L.room s me.who p ≠ 0 ∧ ∃ f, L.ask s win (.make p k b u v cs none []) d = .done f ∧ let t := L.run me (l ++ [Library.bundle me f]); L.look t me.who p ⟨d, 0⟩ = .present ∧
    (∀ n x, cs[n]? = some x → L.shows t me.who p ⟨d, 0⟩ n = .says x) ∧
    ∀ r, .record r ∈ f → r.name = d ∧ r.who = me.who ∧ ∃ e, r.effects = [e] ∧ ∃ sp ls, e.does = .make k sp ls ∧ sp.box = b
/-- Device `d` of `w` opens messages with this key. **Only `w` can say so, on a device of theirs**, and only they can say that a key is no longer theirs. Otherwise a stranger names their own key and is sent all that Alice is sent, or
    signs that Alice's key is old and nobody may send her anything any more. -/
def OpensWith (h : List Fact) (w : Who) (d : Device) (k : Key) : Prop := ∃ s, Here h s ∧ s.who = w ∧ (a.counts h s ∧ a.acts h w s.device ∧ s.body = .says (.letIn d k) ∨ s.device = d ∧ ∃ i c, s.body = .says (.useOf i c k)) ∧
  ∀ r new, a.counts h r → r.who = w → a.acts h w r.device → r.body ≠ .says (.renew k new)
/-- **What goes out is sealed as the library says it is**: words of a part only for devices of those who may read there, and with the names of all endings of reading there that are known here, or
    with the endings themselves. And whatever else is about some part, records, pieces, or what a newer release wrote, only for them too, or for somebody to whom it is given anyway (`gives`). The one exception is that somebody uses an
    invitation: they say so before they can know who may read there. `SECRET_26` is only about the list, and `SECRET_40` only about who has to wait. Also RIGHTS-20, and SECRET-1 and SECRET-3 for whoever holds no right. -/
def SECRET_17 : Prop := ∀ me l, let h := held a me l; let s := L.run me l; ∀ m ∈ L.sent s,
  (∀ f ∈ m.facts, ∀ p, f.part = some p → ∀ k ∈ m.to, (∃ d w, OpensWith a h w d k ∧ (L.sealsTo s p d w = true ∨ a.acts h w d ∧ f ∈ L.gives s w)) ∨ ∃ r i c y, f = .record r ∧ r.body = .says (.useOf i c y)) ∧ ∀ p r, At h p r → (∃ j n x k, .content j n x k ∈ m.facts ∧ j.act = r.name) →
  (∀ k ∈ m.to, ∃ d w, L.sealsTo s p d w = true ∧ OpensWith a h w d k) ∧ ∀ n, Endings a h p n → n ∈ m.names ∨ ∃ x, .record x ∈ m.facts ∧ x.name = n
/-- It asks for something that can be done there: what it is about is on view, and nothing would come to lie in itself. -/
def Possible (c : Scene) (p : Part) : Request → Prop
  | .set q b _ _ _ => q = p ∧ OnView K o c b
  | .move q l into _ _ => q = p ∧ l ≠ [] ∧ ∀ i ∈ l, OnView K o c i ∧ ∀ b, into = some b → OnView K o c b ∧ b ≠ i ∧ ¬ In K o c b i
  | .mark q _ l _ => q = p ∧ l ≠ [] ∧ ∀ i ∈ l, OnView K o c i
  | .delete q sc => q = p ∧ sc.ids ≠ [] ∧ ∀ i ∈ sc.ids, OnView K o c i
  | _ => False
/-- What a record may be that goes out for this request. What a permission says of heights or of other managers is for `Deciding`. For the requests that are not here it is said with their layer. -/
def Request.means : Request → Record → Prop
  | .knowing _ q, r => q.means r
  | .delete p sc, r => r.part = p ∧ ∃ e, r.effects = [e] ∧ e.does = .hide sc
  | .erase p sc, r => r.part = p ∧ ∃ e, r.effects = [e] ∧ e.does = .erase sc
  | .blank p i n, r => r.part = p ∧ ∃ e, r.effects = [e] ∧ e.does = .blank i n
  | .move p l into _ _, r => r.part = p ∧ r.effects.length = l.length ∧ ∀ (n : Nat) (i : Id), l[n]? = some i → ∃ (e : Effect) (at_ : Spot), r.effects[n]? = some e ∧ e.does = .put i at_ ∧ at_.box = into
  | .say p w, r => r.part = p ∧ r.body = .says w
  | .welcome w p x _ takes, r => r.part = p ∧ ∃ place, r.body = .says (.give w x takes place)
  | .remove w p x _, r => r.part = p ∧ ∃ ns, r.body = .says (.stop w x ns)
  | _, _ => True
/-- **What somebody asks for, and may do, is done**, at the latest when they say so again after having been told what goes with it. A library that answers "no" to everything keeps `EDIT_14`,
    `TYPE_2`, `TYPE_14` and `UNDO_2`, and does not keep this. **And what goes out says what was asked, and nothing else** (`Request.means`), **by this person, on this device**. Otherwise Alice deletes one letter and the page goes, or she lets
    Dana in and Mallory comes in as well. Or what she types on her phone bears the number of her laptop, and falls when she shuts that one out. Also GO-4. -/
def EDIT_15 : Prop := (∀ me l win q d f, Calm l → L.ask (L.run me l) win q d = .done f → ∀ r, .record r ∈ f → r.who = me.who ∧ r.device = me.device ∧ q.means r) ∧ ∀ me l win q p d, let h := held a me l; let s := L.run me l; let w := me.who; Calm l → OneName h → (∀ x ∈ [Right.read, .add, .change, .recall], a.now h w p x) → a.acts h w me.device →
  Unused h d → HasRoom a h w p → (∀ y, (stage a h p).says y → ∀ b hs l, y.body ≠ .says (.close b hs l)) → Possible K o (scene a L s h p) p q →
  ∃ f, (L.ask s win q d = .done f ∨ ∃ bs, L.ask s win q d = .first bs ∧ L.ask s win (.knowing bs q) d = .done f) ∧ (∃ r, .record r ∈ f) ∧
    ∀ r, .record r ∈ f → r.who = w ∧ r.part = p ∧ Acc L (L.run me (l ++ [Library.bundle me f])) r
/-- **Whoever moves something finds it where they put it**, whatever they had moved before and whatever has come in, unless it would then lie in itself. So for one person alone moves do
    what they would do in any other program. `Record.line` says which number that takes. Also TYPE-14 for moves. -/
def TYPE_2 : Prop := ∀ me l win p i b u v d f, let h := held a me l; let s := L.run me l; Calm l → OneName h → Reads a h me.who p → Unused h d → L.look s me.who p i = .present →
  (∀ x, b = some x → L.look s me.who p x = .present ∧ x ≠ i ∧ ¬ In K o (scene a L s h p) x i) → L.ask s win (.move p [i] b u v) d = .done f →
  let t := L.run me (l ++ [Library.bundle me f]); (∀ r, .record r ∈ f → Acc L t r) → ∃ sp, L.where_ t me.who p i = some sp ∧ sp.box = b
/-- What an act says that its author had been shown of a box is what the application had been given of it when it last said, in that window, that the box was up to date on the screen, and
    nothing that came in since. -/
def EDIT_14 : Prop := ∀ me before since win p b q d f, Calm before → Calm since → OneName (held a me (before ++ since)) → .shown win p b ∉ since → L.ask (L.run me (before ++ .shown win p b :: since)) win q d = .done f →
  ∀ r, .record r ∈ f → r.part = p → ∀ i ∈ r.saw,
    let was := scene a L (L.run me before) (held a me before) p; let now := scene a L (L.run me (before ++ since)) (held a me (before ++ since)) p
    (∃ m, Lies K o now i m ∧ m.spot.box = b) → ∃ m, Lies K o was i m ∧ m.spot.box = b
/-- Whoever changes a field, or moves something, sees their own change, whatever had come in behind the screen. And what they had not been shown stays on offer. -/
def TYPE_14 : Prop := ∀ me l win p b key k cs d f, Calm l → OneName (held a me l) → Reads a (held a me l) me.who p → L.look (L.run me l) me.who p b = .present → Unused (held a me l) d →
  L.ask (L.run me l) win (.set p b key k cs) d = .done f → let s := L.run me l; let t := L.run me (l ++ [Library.bundle me f])
  (∀ r, .record r ∈ f → Acc L t r) → ∃ lk, (L.field t me.who p b lk).head? = some ⟨d, 0⟩ ∧
    ∀ i ∈ L.field s me.who p b lk, i ∈ L.field t me.who p b lk ∨ ∃ r, .record r ∈ f ∧ i ∈ r.saw
/-- Whoever may change things there, and may read what was deleted there, can bring back what is not settled and not closed: the same thing, by the same person, in the same place. If
    somebody who may read there could not have read it before, whoever asks is told that first, and **can then go on all the same**. Nobody who may not read it gets it back by asking.
    Also UNDO-4 and UNDO-5. -/
def UNDO_7 : Prop := ∀ me l win p i d, let h := held a me l; let s := L.run me l; let c := scene a L s h p; let w := me.who; Calm l → OneName h → a.now h w p .add → a.now h w p .change → a.acts h w me.device →
  L.look s w p i = .hidden ∨ L.look s w p i = .replaced → Unused h d → HasRoom a h w p → (∀ y q ns, (stage a h p).says y → y.body ≠ .says (.settle q ns)) →
  (∀ y, (stage a h p).says y → ∀ b hs l, y.body ≠ .says (.close b hs l)) →
  (a.now h w p .recall → ∃ f, (L.ask s win (.back p i) d = .done f ∨ ∃ bs rs, L.ask s win (.back p i) d = .first bs ∧ .neverShown rs ∈ bs ∧ rs ≠ [] ∧
      (∀ v ∈ rs, a.now h v p .read ∧ ∃ e, Keeps K o c e i ∧ ¬ CouldRead c v e) ∧ L.ask s win (.knowing bs (.back p i)) d = .done f) ∧
    let t := L.run me (l ++ [Library.bundle me f]); L.look t w p i ∈ [Look.present, .inside] ∧ L.credits t p i = L.credits s p i) ∧
  (¬ a.now h w p .recall → (∀ e r, Keeps K o c e i → Here h r → r.name = e.act → r.who ≠ w) →
    ∀ q, q = .back p i ∨ (∃ bs, q = .knowing bs (.back p i)) → ∀ f, L.ask s win q d = .done f → ∀ v, ¬ a.now h v p .recall → L.look (L.run me (l ++ [Library.bundle me f])) v p i ≠ .present)
/-- What somebody can see of a thing: whether it shows, where, and field by field the value on view. -/
def Sees (s t : L.State) (w : Who) (p : Part) (i : Id) : Prop := L.look s w p i = L.look t w p i ∧ L.where_ s w p i = L.where_ t w p i ∧
  ∀ k, (L.field s w p i k).head? = (L.field t w p i k).head?
/-- Its owner asks for something, and nobody changes the same things meanwhile. **Undo gives what would be there now if they had not done it**, the very same things and values, and redo what was there after. That is not always what was there
    before. Alice types a line in a note, and Bob, who has not heard, deletes the folder around it. She takes her line back, and the note is still gone, because what Bob did is his (UNDO-1). Also UNDO-1 to UNDO-4. -/
def UNDO_2 : Prop := ∀ me l win q theirs d₁ d₂ d₃ n p, Calm l → Calm theirs → OneName (held a me (l ++ theirs)) → [d₁, d₂, d₃].Nodup → (∀ d ∈ [d₁, d₂, d₃], Unused (held a me (l ++ theirs)) d) → q ≠ .undo → q ≠ .redo →
  let s₀ := L.run me l
  let s₁ := L.step s₀ (.asks win n q d₁); let s₂ := theirs.foldl L.step s₁; let s₃ := L.step s₂ (.asks win (n + 1) .undo d₂); let s₄ := L.step s₃ (.asks win (n + 2) .redo d₃)
  ∀ f, (∀ k ∈ [n, n + 1, n + 2], L.answered s₀ k = none) → L.answered s₁ n = some (.done f) → (∀ r, .record r ∈ f → Acc L s₁ r ∧ r.part = p ∧ ∀ e ∈ r.effects, e.does.erases = false) →
  let touched (i : Id) := ∃ r, .record r ∈ f ∧ i ∈ r.ids
  (∀ m, .comes m ∈ theirs → ∀ x, .record x ∈ m.facts → ¬ x.isWord ∧ ∀ i, i ∈ x.ids ∨ i.act = x.name → ¬ touched i) →
  let without := theirs.foldl L.step s₀
  (∀ i, touched i → L.look without me.who p i ≠ .unknown → Sees L s₃ without me.who p i) ∧ (∀ i, touched i ∨ i.act = d₁ → Sees L s₄ s₂ me.who p i) ∧ ∀ i, i.act = d₁ → L.look s₃ me.who p i ≠ .present
/-- This record made, brought, moved or names this thing, or something that it lies in, or something in it. Or both lie in one box that somebody deleted: what one of the two does can
    save the box, or no longer save it, and the other with it (TYPE-13). -/
def About_ (c : Scene) (y : Record) (i : Id) : Prop := i.act = y.name ∨ (∃ e ∈ y.effects, ∃ b s, e.does = .bring b s ∧ b.id = i) ∨
  ∃ j ∈ y.ids, ∃ z, (z = j ∨ PutBy c j z) ∧ (z = i ∨ In1 K c i z ∨ In1 K c z i ∨ ∃ b d, (z = b ∨ In1 K c z b) ∧ (i = b ∨ In1 K c i b) ∧ Covers K o c .hide d b)
/-- One more act changes what is shown only of what it is about, or what something is about that waited for it or fares otherwise because of it. **There is one exception, and the
    application is told of it**: a move that was carried out would now put something inside itself, or the other way round. Then the thing that was moved goes back, and that move need
    not be named by the new act (limit 24). Also MOVE-2 and LOCAL-4. -/
def TYPE_5 : Prop := ∀ me h x w p i, OneName (.record x :: h) → ¬ x.isWord → ¬ a.tells h x → Reads a h w p → let s := L.on me h; let t := L.on me (.record x :: h)
  let c := scene a L t (.record x :: h) p; let c0 := scene a L s h p
  let about y := About_ K o c y i ∨ About_ K o c0 y i ∨ ∃ d, About_ K o (c.readers d) y i
  L.look s w p i ≠ L.look t w p i → about x ∨ (∃ y, At h p y ∧ (¬ (Acc L s y ↔ Acc L t y) ∨ x.name ∈ y.names) ∧ about y) ∨
    ∃ m, Puts K c m ∧ (m.item = i ∨ In1 K c i m.item ∨ In1 K c0 i m.item) ∧ ¬ (.notMoved m.at_ ∈ L.tells s ↔ .notMoved m.at_ ∈ L.tells t)
/-- What somebody writes under one key of a box leaves whatever stands under every other key as it was. Also TYPE-7. -/
def MAP_1 : Prop := ∀ me h x w p b k k', OneName (.record x :: h) → ¬ x.isWord → ¬ a.tells h x → k ≠ k' → (∀ e ∈ x.effects, ∃ j ls, e.does = .make j ⟨some b, .under k'⟩ ls) →
  let s := L.on me h; let t := L.on me (.record x :: h); (∀ y, Here h y → (Acc L s y ↔ Acc L t y) ∧ x.name ∉ y.names) → L.look s w p b = .present → L.look t w p b = .present →
  L.field t w p b k = L.field s w p b k
/-- What this reader is told of one thing in a box. -/
def shownOf (s : L.State) (h : List Fact) (w : Who) (p : Part) (i : Id) (t : Shown) : Prop := let c := scene a L s h p
  t.id = i ∧ MadeBy c.there i t.maker t.kind ∧ (∃ r n e, At h p r ∧ r.effects[n]? = some e ∧ (i = ⟨r.name, n⟩ ∨ ∃ b s, e.does = .bring b s ∧ b.id = i) ∧
    t.label = e.label ∧ t.about = e.about ∧ t.day = r.day) ∧ (∃ m, Lies K o c i m ∧ t.slot = m.spot.slot ∧ t.line = m.line ∧ t.over = m.saw) ∧ (∀ n, t.says n = L.shows s w p i n) ∧ t.inside = L.view s w p i
/-- A total is the sum of the amounts that lie in it and are on view, each once, for whoever may read them. It is called whole exactly if none of them is lacking or may not be read.
    That holds for every kind of data that is written as `ledger` is, because a box is shown by its kind, from its page and what its reader may read, and from nothing else. The words and the marks that come with it are those that
    are shown of the box itself. Also
    SUM-2, KNOW-9, TYPE-2, TYPE-11, TYPE-15 and TYPE-21. -/
def SUM_1 : Prop := ∀ me l w p b k, let h := held a me l; let s := L.run me l; Calm l → OneName h → OneThing (At h p) → Reads a h w p → L.look s w p b = .present → KindOf (scene a L s h p) b k →
  ∃ ts : List Shown, ts.map (·.id) = L.page s w p (some b) ∧ (∀ t ∈ ts, shownOf K a o L s h w p t.id t) ∧ (∃ says marks, (∀ (n : Nat) x, says[n]? = some x → x = L.shows s w p b n) ∧ (∀ m, m ∈ marks ↔ L.marked s w p m b = true) ∧ L.view s w p b = .thing b k says ((K k).view ts) marks) ∧
    (K k = ledger → ∃ says marks, L.view s w p b = .thing b k says (.number (ts.map fun t => (t.says 0).amount).sum (ts.all fun t => (t.says 0).known)) marks)
/-- The last move of a thing that counts and was not taken back holds, or the application is told that it did not. There are two excuses: going by some of what came before it, it would have put the thing inside itself, or it put it into something that is gone. Also TYPE-4, TYPE-12, MOVE-2 and EDIT-4. -/
def MOVE_1 : Prop := ∀ me l w p i m, let h := held a me l; let s := L.run me l; let c := scene a L s h p; Calm l → OneName h → Reads a h w p → L.look s w p i = .present →
  Puts K c m → ¬ Undone c m → m.item = i → (∀ n, Puts K c n → ¬ Undone c n → n.item = i → n = m ∨ Earlier (n.line, n.at_) (m.line, m.at_)) →
  L.where_ s w p i = some m.spot ∨ .notMoved m.at_ ∈ L.tells s ∧ (Lost_ K o c m ∨
    ∃ b k, ∃ ps : List Putting, m.spot.box = some b ∧ (∀ n ∈ ps, Puts K c n ∧ Earlier (n.line, n.at_) (m.line, m.at_)) ∧ up (boxOf (treeOf (Sunk K o c) ps)) k b = some i)
/-- By an act that counts it was once put into `b`, or into something that was, whatever became of it since. -/
inductive EverIn (c : Scene) : Id → Id → Prop where
  | here (m b) (put : Puts K c m) (box : m.spot.box = some b) : EverIn c m.item b
  | up (m x b) (put : Puts K c m) (box : m.spot.box = some x) (more : EverIn c x b) : EverIn c m.item b
/-- Somebody entitled said that this has to stay, and that is not over. **A duty on a box holds all that lies in it, and all that ever did.** Otherwise a legal hold on the folder "Contracts" holds no contract. That it holds what was moved out
    before the duty was said is more than is asked: no word says what its maker had heard of acts. -/
def OnDuty (c : Scene) (h : List Fact) (p : Part) (i : Id) : Prop := ∃ s b u, (stage a h p).says s ∧ s.body = .says (.duty b u) ∧ (∀ x, b = some x → x = i ∨ EverIn K c i x) ∧
  (∀ f, (stage a h p).says f → f.body ≠ .says (.freed s.name)) ∧ ∀ d, u = some d → ¬ DayOver (stage a h p) d
/-- **It took the words of `i` away**: the erasure covers `i` itself, or it took away a box in which `i` lies, and whoever erased that had seen `i` in there. If it took nothing, nothing is destroyed. Mallory, who may only add things, erases his
    own list, having seen Carol's milk on it. The milk stays (RIGHTS_1), and so do its words. Then everybody who may read it is given them (JOIN_12), and no device could do that and destroy them. -/
def TookAway (c : Scene) (d : Id) (e : Effect) (i : Id) : Prop := Covers K o c .erase d i ∨ i ∈ e.saw ∧ ∃ b, In K o c i b ∧ Wipes K o c d b
/-- Once an erasure is settled, a device that tidies up has the words no more, whoever erased them and whoever is away or silent, unless a duty holds them, or its owner wrote them and has
    not erased them. That goes for what the erasure covers, and for what whoever erased a box had seen in it, if it took that box away (`TookAway`). Until then it keeps them, because word may come that whoever erased them could
    not. Whatever is destroyed was shown to nobody any more, in any library that keeps CHEAT_7 (`took_away_unseen`). Also FORGET-11, FORGET-15, FORGET-16, FORGET-22 and FORGET-24. -/
def SECRET_30 : Prop := ∀ me l (x : Record) (n : Nat) (e : Effect) i w j g, let h := held a me l; let p := x.part; let S := stage a h p; let s := L.run me (l ++ [.tidies]); let z := scene a L (L.run me l) h p
  Calm l → OneName h → Here h x → x.effects[n]? = some e → (∃ sc, e.does = .erase sc) → TookAway K o z ⟨x.name, n⟩ e i → x.WellMade → MadeBy z.there i w j → Makes K z g → g.item = i →
  ∀ m c k, (Listed S x → ¬ OnDuty K a z h p i → (w ≠ me.who ∨ x.who = me.who) → L.holds s (.content g.at_ m c k) = false ∧ (∀ v, .content g.at_ m c k ∉ L.gives s v) ∧ .content g.at_ m c k ∉ (L.copy s).facts) ∧
  ((∀ q ns, ∀ y, S.says y → y.body ≠ .says (.settle q ns)) → .content g.at_ m c k ∈ h → L.holds s (.content g.at_ m c k) = true)
/-- A device that knows that something of this person's has not arrived signs no removal that speaks for all of their work. It says what has to be fetched, and does it as soon as its owner
    says what is to stay, if there is a way to say that which counts and puts them out. It may tell something else first, such as whom they had let in. -/
def KNOW_20 : Prop := ∀ me l win w p x d i, let s := L.run me l; Calm l → p ≠ everywhere → a.now (held a me l) me.who p .manage → a.acts (held a me l) me.who me.device → (∃ r, At (held a me l) p r ∧ Acc L s r ∧ i ∈ r.ids) → L.lacks s p i w = true →
  (∃ bs ns, L.ask s win (.remove w p x .all) d = .first bs ∧ .fetchFirst p ns ∈ bs) ∧
  ∀ ns, (∃ t : Record, let h := held a me l; t.who = me.who ∧ t.device = me.device ∧ t.part = p ∧ t.body = .says (.stop w x ns) ∧ a.ends (.record t :: h) t w p x) → let q := Request.remove w p x (.only ns)
    ∃ f, (L.ask s win q d = .done f ∨ ∃ bs, L.ask s win q d = .first bs ∧ L.ask s win (.knowing bs q) d = .done f) ∧ ∃ r, .record r ∈ f ∧ r.body = .says (.stop w x ns)
/-- What a device's owner does not want there leaves it for good, also when it comes again. That is a wish of theirs and no evidence, so nothing else changes, for them or for anybody
    else. If a duty holds it they are told so, and their wish still goes. -/
def LOCAL_22 : Prop := ∀ me l win n i d more, let s := L.run me l; let t := L.step s (.asks win n (.forbid i) d); Calm l → Calm more → OneName (held a me (l ++ more)) → L.answered s n = none →
  (∀ m c k, L.holds (more.foldl L.step t) (.content i m c k) = false) ∧ L.verdict t = L.verdict s ∧ L.look t = L.look s ∧ L.page t = L.page s
end

/-! # Lines about whoever decides, and about no library

    They ask something of one way of deciding, and hold for a library because it goes by that. -/

/-- One device shuts out another of the same person. Whatever that one signed in the part that the word is about, and the word does not list, counts no more, whichever of the two was signed
    first, and what it lists goes on counting. **So whoever shuts a device out says so once for every part and once in each part where it wrote something.** One word for all could not
    list what it honours without telling readers of one part how much was done in another (SECRET-35). If both devices said it apart, both are out. Whoever begins again with the recovery secret is in on
    that device, until a word that had heard of this shuts that one out in turn, or begins again. What that device had settled stays settled, and so does what it let go of, because the laws for these allow nothing
    else. Also RIGHTS-31 and JOIN-14. -/
def RIGHTS_30 (a : Deciding) : Prop := ∀ h s w d ns, s.who = w → s.device ≠ d → s.body = .says (.shut d ns) → a.counts (.record s :: h) s → a.acts h w s.device → let h' := .record s :: h
  -- Nobody began again who had heard of this.
  let still := ∀ b sec ms, Here h b → b.who = w → b.body = .says (.begin_ sec ms) → s.name ∉ b.heard
  (s.part = everywhere → still → ¬ a.acts h' w d) ∧
  (∀ r x, still → r.part = s.part → (∀ q l, r.body ≠ .says (.settle q l)) → (∀ n, r.body ≠ .says (.letGo n)) → r.who = w → r.device = d → r.name ∉ ns → ¬ a.may h' r x) ∧
  (∀ r x, r.who = w → r.device = d → r.name ∈ ns → a.may h r x → a.may h' r x) ∧
  -- The other word has to be here, for this document, and by a device of theirs. That it could be said is not enough.
  (∀ t ms, still → t.doc = home → t.who = w → t.device = d → a.acts h w d → t.part = everywhere → s.part = everywhere → t.name ≠ s.name → t.body = .says (.shut s.device ms) → s.name ∉ ms → s.name ∉ t.heard → t.name ∉ s.heard →
    let k := .record t :: h'; a.counts k t → ¬ a.acts k w d ∧ ¬ a.acts k w s.device) ∧
  ∀ b sec ms, b.who = w → b.part = everywhere → b.body = .says (.begin_ sec ms) → s.name ∈ b.heard → a.counts (.record b :: h') b →
    (∀ u, Here (.record b :: h') u → u.who = w → b.name ∈ u.heard → (∀ l, u.body ≠ .says (.shut b.device l)) ∧ ∀ z l, u.body ≠ .says (.begin_ z l)) → a.acts (.record b :: h') w b.device
/-- Whoever hands over with their recovery secret, once somebody named for it has agreed, has handed over for good. Whoever stands there now manages, and nothing that the old place says
    without being on the list counts, **but for what it settled** or said is no longer awaited: such words are for good (`Deciding.Lawful.settled`), and the two could not both
    hold. What a thief can do with that is question 8. A second handing over counts for nothing. **Whoever stands there now stands there until they hand it on themselves, or leave.** `agrees` are those who were named for this when the document
    began. Where all managers are equal nobody stands first, and this says nothing. Also RIGHTS-37, for what gave somebody their own place. -/
def RIGHTS_34 (a : Deciding) (first : Who) (agrees : Who → Prop) : Prop := ∀ h s t x sec l, s.who = first → s.body = .says (.hand x sec l) → a.counts h s →
  agrees t.who → t.body = .says (.agree s.name) → a.counts h t →
  ((∀ v, Here h v → v.who = x → (∀ y k m, v.body ≠ .says (.hand y k m)) ∧ ∀ k b, v.body ≠ .says (.leave k b)) → a.now h x everywhere .manage) ∧
  ∀ u, Here h u → u.isWord → u.who = first → u ≠ s → u.name ∉ l → (∀ q ns, u.body ≠ .says (.settle q ns)) → (∀ n, u.body ≠ .says (.letGo n)) →
    (∀ v, a.counts h v → v.name ∈ u.under → v.who = first) → ¬ a.counts h u
/-- **What is settled holds for words as well.** A permission or a removal that is listed, **and that counted by what whoever settled it had heard** (`asHeard`), counts for good. And one that was said without knowing of the point, and
    stands on no such list, counts no more, whoever brings it and however late. So an old permission that turns up after its ending was tidied away gives nobody anything (RIGHTS-12), and who is in by then is settled. Words
    that are for good themselves are left out: another settling, made apart, and news that was let go.
    To list a word that never counted does not make it count. Otherwise whoever settles could make anybody a manager by listing a permission that this person wrote for themselves, and no way of deciding could keep this and the law
    `entitled`. The point is said in that part, or about all, because no verdict may hang on another part. Ranks and equal managers do not keep this yet. A small way of deciding does (`lasting_keeps_FORGET_26`). -/
def FORGET_26 (a : Deciding) : Prop := ∀ h s q l w, a.counts h s → s.body = .says (.settle q l) → Here h w → w.isWord → w.part = s.part →
  (w.name ∈ l → a.counts (asHeard s h) w → a.counts h w) ∧ (∀ n m all, q = some n → a.counts h m → Near s.part m.part → m.name = n → m.body = .says (.point all) → n ∉ w.heard → (∀ x y, w.body ≠ .says (.settle x y)) → (∀ x, w.body ≠ .says (.letGo x)) →
    w ≠ m → (∀ s' q' l', a.counts h s' → s'.body = .says (.settle q' l') → w.name ∉ l') → ¬ a.counts h w)
/-- For a kind of data where taking away what has a label wins over adding it meanwhile: nothing with that label shows, unless whoever added it had heard of the ban, or somebody took it
    back. Where a removal lists only what its author saw, that alone goes. Also SET-1 and TYPE-19. Said of the scene, and so of every library that keeps `TYPE_3`. -/
def SET_2 (K : Nat → Kind) (o : Placing) : Prop := ∀ (c : Scene) r n e s b i k, OneThing c.there → (∀ r', c.there r' → r'.name = r.name → r' = r) → Did c r n e → e.does = .hide s →
  KindOf c i k → (K k).put = .nothing → (K k).moved = false →
  (c.may r .change → b ∈ s.alike → SameLabel c b i → ¬ KnewOf c i.act r.name → ¬ Lifted c ⟨r.name, n⟩ i → ¬ OnView K o c i) ∧
  (s.within = [] → s.alike = [] → s.between = [] → ∀ j, Covers K o c .hide ⟨r.name, n⟩ j → j ∈ s.these)
/-- **What a deletion covers without naming it was put there by somebody who had not heard of it, and it lies there now**: in a box that was emptied, or in the text of a stretch that was. So whoever puts something into a list knowing that
    it was once cleared finds it there, whoever made that thing, and in what other list it was. And emptying a stretch of one note takes nothing from another. What has the label of something that was banned is for `SET_2`. This is what
    `TYPE_2` needs, the half of TYPE-12 about clearing, and SEQ-6. -/
def TYPE_12 (K : Nat → Kind) (o : Placing) : Prop := ∀ (c : Scene) r n e s j (how : Scope → Does), (∀ r', c.there r' → r'.name = r.name → r' = r) → r.effects[n]? = some e → (how = .hide ∨ how = .erase) → e.does = how s →
  Covers K o c how ⟨r.name, n⟩ j → j ∈ s.these ∨ (∃ b ∈ s.alike, SameLabel c b j) ∨
    ∃ m, Lies1 K c j m ∧ ¬ KnewOf c m.at_.act r.name ∧ ((∃ b ∈ s.within, In1 K c j b) ∨ ∃ x ∈ s.between, IntoBox c x.1 m.spot.box)
/-- **Nobody brings into view what they could not have read.** Take only the acts of those who could have read what the deletion `d` took away (`HadRead`), or the value that `d` replaced. If
    `i`, or something that it lies in, is out of sight then, it is out of sight, whatever others sign: that they type in a deleted note, move something out of a deleted folder or bring it, take
    back somebody's move, or delete the newer value. Its words stay with those who may look at them (`CHEAT_7`). Also UNDO-7, SECRET-13 and SECRET-39. -/
def SECRET_12 (K : Nat → Kind) (o : Placing) : Prop := ∀ (c : Scene) d i b, (b = i ∨ In K o c i b) →
  Buries K o c d b ∨ Replaces K o (c.readers d) (Stays K o (c.readers d)) d b → ¬ OnView K o c i
/-- **Whoever may only add things never takes away what somebody else made**, by deleting or erasing the box that it lies in. Also TYPE-12. -/
def RIGHTS_1 (K : Nat → Kind) (o : Placing) : Prop := ∀ (c : Scene) r n i y w k, c.there r → (∀ x, ¬ c.may r x) → In1 K c y i → MadeBy c.there y w k → w ≠ r.who →
  ¬ Cuts K o c ⟨r.name, n⟩ i ∧ ¬ Wipes K o c ⟨r.name, n⟩ i
end Ecrdt.One
