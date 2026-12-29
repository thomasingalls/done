import Sieve
import Frank
/-! **Whose device something is, and whether it still is.** This stands in front of whoever decides, and in front of every other step: whatever a device signs for somebody whose device it is not is no evidence of anything, neither in what they do nor in what they say (`devices`). A record says for whom it was signed, and by which device, and only the
    second is certain.

    What somebody can say about their devices, on any that is theirs, and nobody has to agree:
    1. **`letIn`: this one is mine as well.** What that one signs has to name this word, or one like it.
    2. **`shut`: that one is out.** From then on nothing that it signed counts but what is listed, neither what it did nor what it said, also that others are in or out.
    3. **`leave`: I am gone from here, with all my devices**, and this is what stays. That holds if the device on which it is said stands, or if it shows the recovery secret. So whoever finds a phone that she put out years ago cannot say it for her.
    4. **`begin_`, with the recovery secret: I begin again.** There is one device from then on, the one on which it is said, and whatever that one lets in. Only what had heard of it is read there. So no old phone can say anything about it. What it lists stays.

    **Who was first is never asked, because a thief states any time that he likes. It is asked who is still in once a word holds** (`Stands`): the laptop says that the phone is out. If that holds, is the laptop in? Then it holds. The phone says that the laptop is out. If *that* holds, is the phone in? Then that holds as well. So both are out, and it takes the secret, or a third
    device that says who is right (RIGHTS-30). If the phone says that the tablet is out: once that holds the laptop is in and has shut out the phone. So it does not hold.

    **No count comes into it.** Nobody meets a device, so a thief can invent as many as he likes. With a rule in which more than half of the devices decide, or one that reads all words in every order, he lets in four at once, and is Alice for certain.

    **An agent, or a helper, is let in like a device, with a list of what it may do** (`letIn` with `only`). What it does is a record of whoever it works for, and says that an agent did it. So it is judged as theirs, under their permission, and it is over when theirs is over (RIGHTS-18). It uses their room, and it is one voice with them (CLAIM-8). It does things and never
    says anything: rights, and how things stand, are for people. And nobody is let in to read by this. That takes somebody who may let people in (RIGHTS-20).

    **The first device and the first secret need no word** (`named`, `secret`). People are called by a number that comes from both, so nobody can claim them. A secret bears a number that says how often it was replaced, so of two the greater is the newer.

    Left out: a sheet of paper that is let in like a device (`letIn` with its key) is for whoever seals. -/
namespace Ecrdt.One
namespace Mine

section
variable (named : Who → Device → Prop) (secret : Who → Key) (h : List Fact) (w : Who)
/-- **This device was theirs once, or this secret.** Whatever became of it since. -/
inductive Known : Device ⊕ Key → Prop where
  | first (d) (is : named w d) : Known (.inl d)
  | secret : Known (.inr (secret w))
  | letIn (s d k) (here : At h everywhere s) (by_ : s.who = w) (b : s.body = .says (.letIn d k)) (on_ : Known (.inl s.device)) : Known (.inl d)
  | again (s z l) (here : At h everywhere s) (by_ : s.who = w) (b : s.body = .says (.begin_ z l)) (shows : Known (.inr z)) : Known (.inl s.device)
  /-- It takes a device of theirs and the old secret. Whoever has only one of the two can replace nothing (JOIN-17). -/
  | renew (s z z') (here : At h everywhere s) (by_ : s.who = w) (b : s.body = .says (.renew z z')) (newer : z < z') (on_ : Known (.inl s.device)) (shows : Known (.inr z)) : Known (.inr z')
/-- Whoever says that they are `w` can show it: this was signed on a device that was theirs once. Or it is a new beginning, for every part at once, on any device. **And whatever has to show a secret shows one that came to be theirs** (`Record.shown`): whoever hands their place on, or begins again. Otherwise whoever has one stolen phone hands her place on with any number that he makes
    up. That it is the last one is not asked here, because a word by which it was replaced may bear any date, and may turn up at any time. Those who confirm a handing over vouch for that. -/
def Real (r : Record) : Prop := (Known named secret h w (.inl r.device) ∨ (r.doc = home ∧ r.part = everywhere) ∧ ∃ z l, r.body = .says (.begin_ z l) ∧ Known named secret h w (.inr z)) ∧ ∀ z, r.shown = some z → Known named secret h w (.inr z)
/-- What they said in this part about their devices. In `everywhere` these are the words for every part at once, and in every other part lists of what still counts there. -/
def Theirs (p : Part) (t : Record) : Prop := At h p t ∧ t.who = w ∧ Sieve.Sways t ∧ Real named secret h w t
end

/-! ## The rule -/

/-- `n` lets `m` stand: it lists it. Or for what lies in another part it names a list there on which it stands. `Ls` are the lists that they made in that part. -/
def Saves (Ls : Record → Prop) (n m : Record) : Prop := m.name ∈ n.saves ∨ m.part ≠ everywhere ∧ ∃ d, Ls d ∧ d.part = m.part ∧ d.name ∈ n.saves ∧ m.name ∈ d.saves
section
/- `T` are the words that are read, `B` are the last new beginnings, if there are any, `first` says which device needs no word to come in, and `Ls` are the lists in the part that is asked about. -/
variable (T : Record → Prop) (B : Record → Prop) (first : Device → Prop) (Ls : Record → Prop)
/-- `s` does not touch this: it is `s` itself, or listed. **Whoever shuts out the phone on which their laptop was let in has to list that**, and the library does. If it is forgotten, the word does not hold, and nothing happens. (That a word spares by itself whatever its own device came in by would not do: a thief lets in a device of his with her phone, and with that one he lets in
    her laptop as well. Then his device would be spared by her own word.) -/
def LetsBe (s : Record) (n : Option Record) : Prop := ∃ r, n = some r ∧ (r = s ∨ Saves Ls s r)
/-- By this the device came in, for whatever `n` is: with nothing it is what the device signs from now on. It is the first. Or this word let it in, or they began again on it with this, and whoever signed `n` had heard of that. What a new beginning lists needs no more. -/
def Way (d : Device) (n : Option Record) : Option Record → Prop
  | none => first d
  | some t => (T t ∧ ¬ B t ∧ t.lets d ∧ ∀ r, n = some r → t.name ∈ r.heard) ∨ B t ∧ ((d = t.device ∧ ∀ r, n = some r → t.name ∈ r.heard) ∨ ∃ r, n = some r ∧ Saves Ls t r)
/-- `s` speaks against this: it says that the device is out, and does not spare this. And whoever let the device in had not heard of `s`. Or if they began again, `s` was said by somebody who had heard of that. -/
def Hits (d : Device) (n g : Option Record) (s : Record) : Prop := T s ∧ s.puts d ∧ ¬ LetsBe Ls s n ∧ ∀ t, g = some t → (¬ B t → s.name ∉ t.heard) ∧ (B t → t.name ∈ s.heard)
/-- **What device `d` signed under `n` stands, or it does not, if the words of `A` hold.** It stands if the device came in by a word that stands, and nothing speaks against it that holds. **A word holds if, once it does, the device on which it was said still stands.** The last place says by which way. With nothing there it is asked for any. -/
inductive Stands : Bool → List Record → Device → Option Record → Option (Option Record) → Prop where
  | yes (A d n g) (way : Way T B first Ls d n g) (on : ∀ t, g = some t → ¬ B t → Stands true A t.device (some t) none) (clean : ∀ s, Hits T B Ls d n g s → s ∉ A) (none_ : ∀ s, Hits T B Ls d n g s → Stands false (s :: A) s.device (some s) none) : Stands true A d n none
  | no (A d n) (all : ∀ g, Way T B first Ls d n g → Stands false A d n (some g)) : Stands false A d n none
  | broken (A d n t) (way : Way T B first Ls d n (some t)) (let_ : ¬ B t) (out : Stands false A t.device (some t) none) : Stands false A d n (some (some t))
  | hit (A d n g s) (against : Hits T B Ls d n g s) (holds : s ∈ A) : Stands false A d n (some g)
  | hits (A d n g s) (against : Hits T B Ls d n g s) (holds : Stands true (s :: A) s.device (some s) none) : Stands false A d n (some g)
/-- Yes and no exclude each other. -/
theorem Stands.one {b : Bool} {A d n g} (x : Stands T B first Ls b A d n g) : match b, g with
    | true, _ => ¬ Stands T B first Ls false A d n none
    | false, none => ¬ Stands T B first Ls true A d n none
    | false, some g => ¬ (Way T B first Ls d n g ∧ (∀ t, g = some t → ¬ B t → Stands T B first Ls true A t.device (some t) none) ∧ ∀ s, Hits T B Ls d n g s → s ∉ A ∧ Stands T B first Ls false (s :: A) s.device (some s) none) := by
  induction x with
  | yes A d n g way on clean none_ i1 i2 =>
    intro y; cases y with | no _ _ _ all =>
    cases all g way with
    | broken _ _ _ t _ nb out => exact i1 t rfl nb out
    | hit _ _ _ _ s ag hs => exact clean s ag hs
    | hits _ _ _ _ s ag hs => exact i2 s ag hs
  | no A d n all ih =>
    intro y; cases y with | yes _ _ _ g way on clean none_ => exact ih g way ⟨way, on, fun s i => ⟨clean s i, none_ s i⟩⟩
  | broken A d n t _ nb out ih => exact fun ⟨_, on, _⟩ => ih (on t rfl nb)
  | hit A d n g s ag hs => exact fun ⟨_, _, cl⟩ => (cl s ag).1 hs
  | hits A d n g s ag hs ih => exact fun ⟨_, _, cl⟩ => ih (cl s ag).2
end

section
variable (named : Who → Device → Prop) (secret : Who → Key) (h : List Fact) (w : Who)
/-- `b` shows this secret, and it is one of theirs, and had not been replaced, unless whoever replaced it knew of `b`. So with an old one that somebody had photographed nobody begins anything (JOIN-17). -/
def Opens (b : Record) (z : Key) : Prop := Known named secret h w (.inr z) ∧ ∀ u z', Theirs named secret h w everywhere u → Known named secret h w (.inl u.device) → u.body = .says (.renew z z') → z < z' → b.name ∈ u.heard
/-- They began again with this. -/
def Begun (b : Record) : Prop := Theirs named secret h w everywhere b ∧ ∃ z l, b.body = .says (.begin_ z l) ∧ Opens named secret h w b z
/-- The secret `z'` took the place of `z`, or of one that did, and so on. -/
inductive Later (z : Key) : Key → Prop where
  | self : Later z z
  | renew (u y z') (rest : Later z y) (word : Theirs named secret h w everywhere u) (on_ : Known named secret h w (.inl u.device)) (b : u.body = .says (.renew y z')) (newer : y < z') : Later z z'
/-- **The last new beginning.** From there on their devices are counted. If two were made apart, from both. **One takes the place of another only if its secret came from the secret of that other one.** If a secret was replaced twice apart, once by a thief who had her phone and the old one, nobody can say which of the two is hers. Then both work (JOIN-17), and neither
    can push out the other by beginning again. -/
def Last (b : Record) : Prop := Begun named secret h w b ∧ ∀ b' z z' l l', Begun named secret h w b' → b.body = .says (.begin_ z l) → b'.body = .says (.begin_ z' l') → Later named secret h w z z' → b.name ∉ b'.heard
/-- They never began again. -/
def Never : Prop := ¬ ∃ b, Begun named secret h w b
/-- What is read about single devices: whatever was said by somebody who had heard of the last new beginning, but for a word that they are gone. -/
def Read (t : Record) : Prop := (Theirs named secret h w everywhere t ∧ ¬ t.leaves) ∧ (Never named secret h w ∨ ∃ b, Last named secret h w b ∧ b.name ∈ t.heard)
/-- As long as they never began again, the first device that they had needs no word. -/
def FirstOf (d : Device) : Prop := Never named secret h w ∧ named w d
/-- What was said about their devices, as it is read. `Ls` are the lists in the part that is asked about. -/
abbrev Says (Ls : Record → Prop) : Bool → List Record → Device → Option Record → Option (Option Record) → Prop := Stands (Read named secret h w) (Last named secret h w) (FirstOf named secret h w) Ls
/-- **They are gone, and this is the word that says so.** It holds if the device on which it was said stands, whatever others say of themselves, or if it shows their secret. And whoever said it had heard of the last new beginning. **So on a device that is out nobody says it for them**: somebody finds the phone that she had put out years ago. If she
    leaves on her phone, and whoever has her laptop says there that the phone is out, then she has not left. So whoever leaves because something was stolen shows the secret, and the library asks for it then. -/
def Gone (l : Record) : Prop := Theirs named secret h w everywhere l ∧ (∀ b, Last named secret h w b → b.name ∈ l.heard) ∧
  ∃ k n, l.body = .says (.leave k n) ∧ (Says named secret h w (Theirs named secret h w everywhere) true [] l.device (some l) none ∨ ∃ z, k = some z ∧ Opens named secret h w l z)
/-- **This device is theirs now**, and they have not gone. -/
def In (d : Device) : Prop := Says named secret h w (Theirs named secret h w everywhere) true [] d none none ∧ ∀ l, ¬ Gone named secret h w l
/-- Whoever said that they are gone lets this stand: it is that very word, or it is listed. -/
def Left (r : Record) : Prop := ∀ l, Gone named secret h w l → LetsBe (Theirs named secret h w r.part) l (some r)
/-- Whoever signed it had heard of the last new beginning, or it stands on its list. -/
def After (r : Record) : Prop := Never named secret h w ∨ ∃ b, Last named secret h w b ∧ (b.name ∈ r.heard ∨ Saves (Theirs named secret h w r.part) b r)
/-- **This stands as theirs.** -/
def StandsAs (r : Record) : Prop := (Known named secret h w (.inl r.device) ∧ After named secret h w r ∧ Left named secret h w r) ∧ Says named secret h w (Theirs named secret h w r.part) true [] r.device (some r) none
/-- **An agent did this for them.** It says so, and does something, and says nothing about anybody's rights. Its device was let in as an agent's by a word that holds, and that it had heard of, and no word that holds has put it out without listing this. -/
def ByAgent (r : Record) : Prop := (r.run ≠ none ∧ ¬ r.isWord) ∧ (After named secret h w r ∧ Left named secret h w r) ∧ ∃ t l, Theirs named secret h w everywhere t ∧ StandsAs named secret h w t ∧ t.lends r.device l ∧ t.name ∈ r.heard ∧
  ∀ s, Hits (Read named secret h w) (Last named secret h w) (Theirs named secret h w r.part) r.device (some r) (some t) s → Says named secret h w (Theirs named secret h w r.part) false [s] s.device (some s) none
/-- And this right is one that the agent was let in for, in this part or in every part. -/
def Lent (r : Record) (x : Right) : Prop := ∃ t l, (Theirs named secret h w everywhere t ∨ Theirs named secret h w r.part t) ∧ StandsAs named secret h w t ∧ t.lends r.device l ∧ t.name ∈ r.heard ∧ x ∈ l
end

/-! ## In front of whoever decides -/

/-- What is evidence. A word about their devices is always read, if it was signed on one that was theirs once, and the rule above says what follows. So is a word that is for good (`Word.lasts`): what a thief settled with her phone stays settled, or nothing that anybody settles would ever be final. What anything else says plays no part. -/
def Kept (named : Who → Device → Prop) (secret : Who → Key) (h : List Fact) (r : Record) : Prop := (r.always → Real named secret h r.who r) ∧ (¬ r.always → StandsAs named secret h r.who r.mum ∨ ByAgent named secret h r.who r)
/-- An agent was let in on this device once, and whoever signed this says that they had heard of that. -/
def Helped (named : Who → Device → Prop) (secret : Who → Key) (h : List Fact) (r : Record) : Prop := r.run ≠ none ∧ ∃ t l, Theirs named secret h r.who everywhere t ∧ Known named secret h r.who (.inl t.device) ∧ t.lends r.device l ∧ t.name ∈ r.heard
/-- The step. -/
def _root_.Ecrdt.One.ownDevices (named : Who → Device → Prop) (secret : Who → Key) : Sieve where
  keeps := Kept named secret
  acts := In named secret
  gone h r := (Known named secret h r.who (.inl r.device) ∨ Helped named secret h r) ∧ ¬ Kept named secret h r
  allows h r x := x.ofActs = true → ¬ r.isWord → StandsAs named secret h r.who r.mum ∨ Lent named secret h r.who r x
/-- **That way of deciding, once it has put aside what was not signed by whoever it says.** -/
noncomputable def _root_.Ecrdt.One.devices (named : Who → Device → Prop) (secret : Who → Key) (a : Deciding) : Deciding := (ownDevices named secret).front a

/-! ## What the step has to show -/

section
variable {named : Who → Device → Prop} {secret : Who → Key} {h k : List Fact} {w : Who}
theorem known_up (sub : ∀ f ∈ h, f ∈ k) {x} (o : Known named secret h w x) : Known named secret k w x := by
  have up : ∀ {s}, At h everywhere s → At k everywhere s := fun a => ⟨⟨sub _ a.1.1, a.1.2⟩, a.2⟩
  induction o with
  | first d is => exact .first d is
  | secret => exact .secret
  | letIn s d k here by_ b _ ih => exact .letIn s d k (up here) by_ b ih
  | again s z l here by_ b _ ih => exact .again s z l (up here) by_ b ih
  | renew s z z' here by_ b newer _ _ i1 i2 => exact .renew s z z' (up here) by_ b newer i1 i2
theorem real_up (sub : ∀ f ∈ h, f ∈ k) {r : Record} (o : Real named secret h w r) : Real named secret k w r := ⟨o.1.imp (known_up sub) fun ⟨e, z, l, b, x⟩ => ⟨e, z, l, b, known_up sub x⟩, fun z e => known_up sub (o.2 z e)⟩
/-- What shows no secret takes no more than the device. -/
theorem real_on {r : Record} (o : Known named secret h w (.inl r.device)) (ns : r.shown = none) : Real named secret h w r := ⟨.inl o, fun z e => by rw [ns] at e; cases e⟩
theorem real_begin {r : Record} {z : Key} {l : List Name} (e : r.doc = home ∧ r.part = everywhere) (b : r.body = .says (.begin_ z l)) (o : Known named secret h w (.inr z)) : Real named secret h w r := ⟨.inr ⟨e, z, l, b, o⟩, fun z' q => by unfold Record.shown at q; rw [b] at q; cases q; exact o⟩
theorem bare {r : Record} {v : Word} (b : r.body = .says v) (n : (match v with | .hand .. | .begin_ .. => False | _ => True)) : r.shown = none := by unfold Record.shown; rw [b]; cases v <;> first | rfl | exact n.elim
theorem known_same (e : At h everywhere = At k everywhere) : Known named secret h w = Known named secret k w := by
  have one : ∀ {h k : List Fact}, At h everywhere = At k everywhere → ∀ x, Known named secret h w x → Known named secret k w x := fun {h k} e x o => by
    induction o with
    | first d is => exact .first d is
    | secret => exact .secret
    | letIn s d k here by_ b _ ih => exact .letIn s d k (e ▸ here) by_ b ih
    | again s z l here by_ b _ ih => exact .again s z l (e ▸ here) by_ b ih
    | renew s z z' here by_ b newer _ _ i1 i2 => exact .renew s z z' (e ▸ here) by_ b newer i1 i2
  exact funext fun x => propext ⟨one e x, one e.symm x⟩
/-- Everything is asked of these three. -/
structure Alike_ (named : Who → Device → Prop) (secret : Who → Key) (h k : List Fact) (w : Who) (p : Part) : Prop where
  known : Known named secret h w = Known named secret k w
  all : Theirs named secret h w everywhere = Theirs named secret k w everywhere
  lists : Theirs named secret h w p = Theirs named secret k w p
variable {p : Part}
theorem Alike_.real (a : Alike_ named secret h k w p) (r : Record) : Real named secret h w r ↔ Real named secret k w r := by unfold Real; rw [a.known]
theorem Alike_.last (a : Alike_ named secret h k w p) : Last named secret h w = Last named secret k w ∧ Never named secret h w = Never named secret k w := by
  have b : Begun named secret h w = Begun named secret k w := by unfold Begun Opens; rw [a.known, a.all]
  have one : ∀ {h k : List Fact}, Alike_ named secret h k w p → ∀ {z z'}, Later named secret h w z z' → Later named secret k w z z' := fun a _ _ l => by
    induction l with
    | self => exact .self
    | renew u y z' _ word on_ b newer ih => exact .renew u y z' ih (a.all ▸ word) (a.known ▸ on_) b newer
  have l : Later named secret h w = Later named secret k w := funext fun z => funext fun z' => propext ⟨one a, one ⟨a.known.symm, a.all.symm, a.lists.symm⟩⟩
  exact ⟨by unfold Last; rw [b, l], by unfold Never; rw [b]⟩
theorem Alike_.read (a : Alike_ named secret h k w p) : Read named secret h w = Read named secret k w := by unfold Read; rw [a.all, a.last.1, a.last.2]
theorem Alike_.says (a : Alike_ named secret h k w p) : Says named secret h w = Says named secret k w := by unfold Says FirstOf; rw [a.read, a.last.1, a.last.2]
theorem Alike_.gone (a : Alike_ named secret h k w p) : Gone named secret h w = Gone named secret k w := by unfold Gone Opens; rw [a.says, a.all, a.last.1, a.known]
theorem Alike_.in_ (a : Alike_ named secret h k w p) (d) : In named secret h w d ↔ In named secret k w d := by unfold In; rw [a.says, a.all, a.gone]
theorem Alike_.stands {r : Record} (a : Alike_ named secret h k w p) (e : r.part = everywhere ∨ r.part = p) : StandsAs named secret h w r ↔ StandsAs named secret k w r := by
  have : Theirs named secret h w r.part = Theirs named secret k w r.part := e.elim (fun e => by rw [e]; exact a.all) fun e => by rw [e]; exact a.lists
  unfold StandsAs After Left; rw [this, a.known, a.says, a.last.1, a.last.2, a.gone]
theorem Alike_.agent {r : Record} (a : Alike_ named secret h k w r.part) : ByAgent named secret h w r ↔ ByAgent named secret k w r := by
  unfold ByAgent After Left; rw [a.last.1, a.last.2, a.all, a.lists, a.read, a.says, a.gone]
  exact and_congr_right fun _ => and_congr_right fun _ => exists_congr fun t => exists_congr fun l => and_congr_right fun th => and_congr_left fun _ => a.stands (.inl th.1.2)
theorem Alike_.lent {r : Record} (a : Alike_ named secret h k w r.part) (x) : Lent named secret h w r x ↔ Lent named secret k w r x := by
  unfold Lent; rw [a.all, a.lists]
  exact exists_congr fun t => exists_congr fun l => and_congr_right fun th => and_congr_left fun _ => a.stands (th.imp (·.1.2) (·.1.2))
theorem Alike_.kept {r : Record} (a : Alike_ named secret h k r.who r.part) : Kept named secret h r ↔ Kept named secret k r :=
  and_congr (imp_congr_right fun _ => a.real r) (imp_congr_right fun _ => or_congr (Alike_.stands (r := r.mum) a (.inr rfl)) a.agent)
/-- All that this step says of a record. -/
theorem Alike_.whole {r : Record} (a : Alike_ named secret h k r.who r.part) : ((ownDevices named secret).keeps h r ↔ (ownDevices named secret).keeps k r) ∧ ((ownDevices named secret).gone h r ↔ (ownDevices named secret).gone k r) ∧
    ∀ x, (ownDevices named secret).allows h r x ↔ (ownDevices named secret).allows k r x :=
  ⟨a.kept, and_congr (or_congr (by rw [a.known]) (by unfold Helped; rw [a.known, a.all])) (not_congr a.kept), fun x => imp_congr_right fun _ => imp_congr_right fun _ => or_congr (Alike_.stands (r := r.mum) a (.inr rfl)) (a.lent x)⟩
theorem alike_agree {q : Part} (g : Agree q h k) (n : Near q p) : Alike_ named secret h k w p := by
  have e := g.at_ (.inr rfl : Near q everywhere); have ep := g.at_ n
  have kn := known_same (named := named) (secret := secret) (w := w) e
  exact ⟨kn, by unfold Theirs Real; rw [e, kn], by unfold Theirs Real; rw [ep, kn]⟩
/-- One more record that is no word about devices by them, or that was signed on a device that was never theirs. -/
theorem alike_more {s : Record} (no : ¬ (s.who = w ∧ Sieve.Sways s ∧ Real named secret (.record s :: h) w s)) : Alike_ named secret (.record s :: h) h w p := by
  have kn : Known named secret (.record s :: h) w = Known named secret h w := by
    have old : ∀ {r}, At (.record s :: h) everywhere r → r ≠ s → At h everywhere r := fun a ne => ⟨⟨(List.mem_cons.mp a.1.1).resolve_left fun e => ne (by cases e; rfl), a.1.2⟩, a.2⟩
    refine funext fun x => propext ⟨fun o => ?_, known_up fun _ => .tail _⟩
    induction o with
    | first d is => exact .first d is
    | secret => exact .secret
    | letIn r d k here by_ b on_ ih => exact .letIn r d k (old here fun e => by subst e; exact no ⟨by_, ⟨here.1.2, _, b, rfl⟩, real_on on_ (bare b trivial)⟩) by_ b ih
    | again r z l here by_ b shows ih => exact .again r z l (old here fun e => by subst e; exact no ⟨by_, ⟨here.1.2, _, b, rfl⟩, real_begin ⟨here.1.2, here.2⟩ b shows⟩) by_ b ih
    | renew r z z' here by_ b newer on_ _ i1 i2 => exact .renew r z z' (old here fun e => by subst e; exact no ⟨by_, ⟨here.1.2, _, b, rfl⟩, real_on on_ (bare b trivial)⟩) by_ b newer i1 i2
  have th : ∀ q, Theirs named secret (.record s :: h) w q = Theirs named secret h w q := fun q => funext fun t => propext (by
    constructor
    · rintro ⟨⟨⟨m, d⟩, e⟩, b, y, r⟩
      exact ⟨⟨⟨(List.mem_cons.mp m).resolve_left fun q => (by cases q; exact no ⟨b, y, r⟩), d⟩, e⟩, b, y, by unfold Real at r ⊢; rwa [kn] at r⟩
    · rintro ⟨⟨⟨m, d⟩, e⟩, b, y, r⟩
      exact ⟨⟨⟨.tail _ m, d⟩, e⟩, b, y, by unfold Real at r ⊢; rwa [kn]⟩)
  exact ⟨kn, th _, th _⟩
end

section
variable {named : Who → Device → Prop} {secret : Who → Key} {h : List Fact} {w : Who}
theorem read_word {t : Record} {d : Device} (r : Read named secret h w t) (l : t.lets d) : Known named secret h w (.inl t.device) ∧ Known named secret h w (.inl d) := by
  obtain ⟨⟨⟨a, by_, _, re⟩, _⟩, _⟩ := r; obtain ⟨k, b⟩ := l
  have kn := re.1.elim id fun ⟨_, _, _, e, _⟩ => by rw [b] at e; cases e
  exact ⟨kn, .letIn t d k a by_ b kn⟩
/-- Whatever is in was theirs once. -/
theorem way_known {Ls : Record → Prop} {d g} (way : Way (Read named secret h w) (Last named secret h w) (FirstOf named secret h w) Ls d none g) : Known named secret h w (.inl d) := by
  cases g with
  | none => exact .first d way.2
  | some t =>
    rcases way with way | ⟨⟨⟨⟨a, by_, _, _⟩, z, l, b, kn, _⟩, _⟩, ⟨e, _⟩ | ⟨_, e, _⟩⟩
    · exact (read_word way.1 way.2.2.1).2
    · exact e ▸ .again t z l a by_ b kn
    · cases e
theorem in_known {d : Device} (i : In named secret h w d) : Known named secret h w (.inl d) := by cases i.1 with | yes _ _ _ g way => exact way_known way
/-- Whatever a device signs that is in stands, if whoever signed it had heard all that is read. -/
theorem stands_new {T B : Record → Prop} {first : Device → Prop} {Ls : Record → Prop} {A : List Record} {r : Record} (st : Stands T B first Ls true A r.device none none) (hears : ∀ t, T t ∧ t.lets r.device ∨ B t → t.name ∈ r.heard) : Stands T B first Ls true A r.device (some r) none := by
  cases st with
  | yes _ _ _ g way on clean none_ =>
    have hits : ∀ {s}, Hits T B Ls r.device (some r) g s → Hits T B Ls r.device none g s := fun x => ⟨x.1, x.2.1, fun ⟨_, e, _⟩ => (by cases e), x.2.2.2⟩
    refine .yes _ _ _ g ?_ on (fun s x => clean s (hits x)) fun s x => none_ s (hits x)
    cases g with
    | none => exact way
    | some t =>
      refine way.imp (fun way => ⟨way.1, way.2.1, way.2.2.1, fun q e => by cases e; exact hears t (.inl ⟨way.1, way.2.2.1⟩)⟩) fun way => ⟨way.1, .inl ⟨(way.2.resolve_right fun ⟨_, e, _⟩ => nomatch e).1, fun q e => by cases e; exact hears t (.inr way.1)⟩⟩
/-- In which part the lists stand that are asked makes no difference to the words that are said for every part. -/
theorem stands_lists {T B : Record → Prop} {first : Device → Prop} {Ls Ls' : Record → Prop} (every : ∀ t, T t → t.part = everywhere) {b A d n g} (st : Stands T B first Ls b A d n g) (a : ∀ s ∈ A, T s) (nn : ∀ r, n = some r → r.part = everywhere) : Stands T B first Ls' b A d n g := by
  have saves : ∀ {s r : Record}, r.part = everywhere → (Saves Ls s r ↔ Saves Ls' s r) := fun e => or_congr .rfl ⟨fun x => absurd e x.1, fun x => absurd e x.1⟩
  have hits : ∀ {d n g s}, (∀ r, n = some r → r.part = everywhere) → (Hits T B Ls d n g s ↔ Hits T B Ls' d n g s) := fun nn =>
    and_congr_right fun _ => and_congr_right fun _ => and_congr_left fun _ => not_congr (exists_congr fun r => and_congr_right fun e => or_congr .rfl (saves (nn r e)))
  have of_ : ∀ {t : Record}, T t → ∀ r, some t = some r → r.part = everywhere := fun tt r e => by cases e; exact every _ tt
  have ways : ∀ {d n g}, (∀ r, n = some r → r.part = everywhere) → (Way T B first Ls d n g ↔ Way T B first Ls' d n g) := fun {d n g} nn => by
    cases g with
    | none => exact .rfl
    | some t => exact or_congr .rfl (and_congr_right fun _ => or_congr .rfl (exists_congr fun r => and_congr_right fun e => saves (nn r e)))
  have word : ∀ {d n t}, Way T B first Ls d n (some t) → ¬ B t → T t := fun way nb => (way.resolve_right fun x => nb x.1).1
  induction st with
  | yes A d n g way on clean none_ i1 i2 =>
    exact .yes A d n g ((ways nn).mp way) (fun t e nb => i1 t e nb a (by subst e; exact of_ (word way nb))) (fun s x => clean s ((hits nn).mpr x)) fun s x => i2 s ((hits nn).mpr x) (fun q m => (List.mem_cons.mp m).elim (fun e => e ▸ x.1) (a q)) (of_ x.1)
  | no A d n all ih => exact .no A d n fun g way => ih g ((ways nn).mpr way) a nn
  | broken A d n t way nb out ih => exact .broken A d n t ((ways nn).mp way) nb (ih a (of_ (word way nb)))
  | hit A d n g s ag hs => exact .hit A d n g s ((hits nn).mp ag) hs
  | hits A d n g s ag hs ih => exact .hits A d n g s ((hits nn).mp ag) (ih (fun q m => (List.mem_cons.mp m).elim (fun e => e ▸ ag.1) (a q)) (of_ ag.1))
/-- Whatever such a device signs, whose owner had heard all that they ever said about their devices, is theirs. -/
theorem in_stands {r : Record} (i : In named secret h w r.device) (hears : ∀ t, Theirs named secret h w everywhere t → t.name ∈ r.heard) : StandsAs named secret h w r := by
  have every : ∀ t, Read named secret h w t → t.part = everywhere := fun _ rt => rt.1.1.1.2
  have st := stands_lists (Ls' := Theirs named secret h w r.part) every i.1 (fun _ m => nomatch m) (fun _ e => nomatch e)
  refine ⟨⟨in_known i, ?_, fun l g => absurd g (i.2 l)⟩, stands_new st fun t rt => hears t (rt.elim (fun rt => rt.1.1.1) fun rt => rt.1.1)⟩
  -- Some beginning is the last one, because the way in goes back to it.
  cases i.1 with
  | yes _ _ _ g way _ _ _ =>
    cases g with
    | none => exact .inl way.1
    | some t =>
      rcases way with ⟨⟨_, n | ⟨b, l, _⟩⟩, _⟩ | ⟨l, _⟩
      · exact .inl n
      · exact .inr ⟨b, l, .inl (hears b l.1.1)⟩
      · exact .inr ⟨t, l, .inl (hears t l.1.1)⟩
/-- Among all of theirs there is a newest secret, that nobody replaced. -/
theorem newest (named : Who → Device → Prop) (secret : Who → Key) (h : List Fact) (w : Who) : ∃ z, Known named secret h w (.inr z) ∧ ∀ u z', Theirs named secret h w everywhere u → Known named secret h w (.inl u.device) → u.body = .says (.renew z z') → ¬ z < z' := by
  let l : List Key := secret w :: h.filterMap fun | .record r => (match r.body with | .says (.renew _ z) => some z | _ => none) | _ => none
  have inl_ : ∀ {x}, Known named secret h w x → ∀ z, x = .inr z → z ∈ l := fun o => by
    cases o with
    | first => exact fun _ e => by cases e
    | secret => exact fun _ e => by cases e; exact .head _
    | letIn => exact fun _ e => by cases e
    | again => exact fun _ e => by cases e
    | renew s z z' here _ b _ _ _ => exact fun _ e => by cases e; exact .tail _ (List.mem_filterMap.mpr ⟨_, here.1.1, by simp only [b]⟩)
  -- The greatest of all.
  have go : ∀ (m : List Key), (∃ z ∈ m, Known named secret h w (.inr z)) → ∃ z, Known named secret h w (.inr z) ∧ ∀ z' ∈ m, Known named secret h w (.inr z') → z' ≤ z := by
    intro m; induction m with
    | nil => exact fun ⟨_, i, _⟩ => nomatch i
    | cons a m ih =>
      intro ⟨z, i, k⟩
      by_cases r : ∃ z ∈ m, Known named secret h w (.inr z)
      · obtain ⟨y, ky, all⟩ := ih r
        by_cases c : Known named secret h w (.inr a) ∧ y < a
        · exact ⟨a, c.1, fun z' i k' => (List.mem_cons.mp i).elim (fun e => e ▸ Nat.le_refl _) fun i => Nat.le_trans (all z' i k') (Nat.le_of_lt c.2)⟩
        · exact ⟨y, ky, fun z' i k' => (List.mem_cons.mp i).elim (fun e => by subst e; exact Nat.not_lt.mp fun lt => c ⟨k', lt⟩) fun i => all z' i k'⟩
      · have e : z = a := (List.mem_cons.mp i).resolve_right fun i => r ⟨z, i, k⟩
        exact ⟨a, e ▸ k, fun z' i k' => (List.mem_cons.mp i).elim (fun e => e ▸ Nat.le_refl _) fun i => absurd ⟨z', i, k'⟩ r⟩
  obtain ⟨z, kz, all⟩ := go l ⟨_, .head _, .secret⟩
  exact ⟨z, kz, fun u z' ⟨a, by_, _, _⟩ kn b lt => Nat.not_lt.mpr (all z' (inl_ (.renew u z z' a by_ b lt kn kz) z' rfl) (.renew u z z' a by_ b lt kn kz)) lt⟩
/-- **It is no matter who else uses that device.** They themselves had signed nothing on it: a new phone, or the family's tablet, which her mother uses. Or it had come to be theirs before: her old laptop, from the drawer. -/
def Unused (named : Who → Device → Prop) (secret : Who → Key) (h : List Fact) (w : Who) (d : Device) : Prop := (∀ r, Here h r → r.who = w → r.device ≠ d) ∨ Known named secret h w (.inl d)
/-- A new beginning on such a device brings nothing else in, neither another device nor another secret. -/
theorem known_begun {b : Record} {z : Key} {l : List Name} (says : b.body = .says (.begin_ z l)) (fresh : Unused named secret h w b.device) {x} (o : Known named secret (.record b :: h) w x) : Known named secret h w x ∨ x = .inl b.device := by
  have old : ∀ {r}, At (.record b :: h) everywhere r → r = b ∨ At h everywhere r := fun a => (List.mem_cons.mp a.1.1).imp (fun e => by cases e; rfl) fun m => ⟨⟨m, a.1.2⟩, a.2⟩
  have back : ∀ {s : Record}, At h everywhere s → s.who = w → Known named secret h w (.inl s.device) ∨ (.inl s.device : Device ⊕ Key) = .inl b.device → Known named secret h w (.inl s.device) := fun a by_ i => i.elim id fun q => fresh.elim (fun f => absurd (Sum.inl.inj q) (f _ a.1 by_)) fun k => q ▸ k
  induction o with
  | first d is => exact .inl (.first d is)
  | secret => exact .inl .secret
  | letIn s d k here by_ e _ ih =>
    rcases old here with q | a
    · subst q; rw [says] at e; cases e
    · exact .inl (.letIn s d k a by_ e (back a by_ ih))
  | again s z l here by_ e _ ih =>
    rcases old here with q | a
    · subst q; exact .inr rfl
    · exact .inl (.again s z l a by_ e (ih.resolve_right nofun))
  | renew s z z' here by_ e newer _ _ i1 i2 =>
    rcases old here with q | a
    · subst q; rw [says] at e; cases e
    · exact .inl (.renew s z z' a by_ e newer (back a by_ i1) (i2.resolve_right nofun))
/-- **Whoever begins again with their newest secret has that device** (`Unused`), as long as nobody has heard of it. What it lists makes no difference. -/
theorem begins {b : Record} {z : Key} {l : List Name} (by_ : b.who = w) (home_ : b.doc = home) (part_ : b.part = everywhere) (says : b.body = .says (.begin_ z l)) (shows : Known named secret h w (.inr z))
    (newest_ : ∀ u z', Theirs named secret h w everywhere u → Known named secret h w (.inl u.device) → u.body = .says (.renew z z') → ¬ z < z')
    (fresh : Unused named secret h w b.device) (new : ∀ t, At (.record b :: h) everywhere t → b.name ∉ t.heard) : In named secret (.record b :: h) w b.device := by
  have up : ∀ f ∈ h, f ∈ Fact.record b :: h := fun _ => .tail _
  have here : At (.record b :: h) everywhere b := ⟨⟨.head _, home_⟩, part_⟩
  have th : Theirs named secret (.record b :: h) w everywhere b := ⟨here, by_, ⟨home_, _, says, rfl⟩, real_begin ⟨home_, part_⟩ says (known_up up shows)⟩
  suffices bg : Begun named secret (.record b :: h) w b by
    have la : Last named secret (.record b :: h) w b := ⟨bg, fun b' _ _ _ _ x _ _ _ => new b' x.1.1⟩
    refine ⟨.yes _ _ _ (some b) (.inr ⟨la, .inl ⟨rfl, fun _ e => nomatch e⟩⟩) (fun t e nb => ?_) (fun _ _ => nofun) fun s x => absurd ((x.2.2.2 b rfl).2 la) (new s x.1.1.1.1), fun l g => new l g.1.1 (g.2.1 b la)⟩
    cases e; exact absurd la nb
  refine ⟨th, z, l, says, known_up up shows, fun u z' a kn e lt => ?_⟩
  have m : At h everywhere u := ⟨⟨(List.mem_cons.mp a.1.1.1).resolve_left fun q => (by cases q; rw [says] at e; cases e), a.1.1.2⟩, a.1.2⟩
  have k' : Known named secret h w (.inl u.device) := (known_begun says fresh kn).elim id fun q => fresh.elim (fun f => absurd (Sum.inl.inj q) (f u m.1 a.2.1)) fun k => q ▸ k
  exact absurd lt (newest_ u z' ⟨m, a.2.1, a.2.2.1, real_on k' (bare e trivial)⟩ k' e)
end
/-- **The step keeps what a step has to keep.** -/
theorem _root_.Ecrdt.One.ownDevices_good (named : Who → Device → Prop) (secret : Who → Key) : (ownDevices named secret).Good := by
  have alike : ∀ {h s} (w p), ¬ (Sieve.Sways s ∧ Kept named secret (.record s :: h) s) → Alike_ named secret (.record s :: h) h w p := fun {h s} w p no =>
    alike_more fun ⟨e, sw, re⟩ => no ⟨sw, fun _ => e ▸ re, fun na => absurd (have ⟨_, v, b, y⟩ := sw; ⟨v, b, .inl y⟩) na⟩
  exact {
    near := fun {p h k} g r n => (alike_agree g n).whole
    device := fun g w d => (alike_agree (p := everywhere) g (.inl rfl)).in_ d
    rest := fun no => ⟨fun r tr => tr (alike r.who r.part no).whole, fun w d => (alike w everywhere no).in_ d⟩
    own := fun ne tr => tr (alike_more fun x => ne x.1.symm).whole
    gone := And.right
    why := fun i no => ⟨.inl (in_known i), no⟩
    lasts := fun {h k s v} b y sub i => ⟨fun a => real_up sub (i.1 a), fun na => absurd ⟨v, b, .inr y⟩ na⟩
    new := fun {h r} i hears ns => have st := in_stands (r := r.mum) i fun t th => hears t th.1.1 th.2.2.1 (.inr th.1.2); ⟨⟨fun _ => real_on (in_known i) ns, fun _ => .inl st⟩, fun _ _ _ => .inl st⟩
    alone := fun ru k _ _ act => .inl ((k.2 fun ⟨v, b, _⟩ => act ⟨v, b⟩).resolve_right fun x => x.1.1 ru)
    does := fun e x => by rw [e] at x; cases x
    word := fun w _ _ _ n => absurd w n
    mum := fun {h s v} b ns nl => by
      have a : ¬ s.always := fun ⟨u, e, y⟩ => by rw [b] at e; cases e; rcases y with y | y <;> simp_all
      have m : ¬ s.mum.always := fun ⟨u, e, y⟩ => by cases e; rcases y with y | y <;> cases y
      have n1 : ¬ ByAgent named secret h s.who s := fun x => x.1.2 ⟨v, b⟩
      have n2 : ¬ ByAgent named secret h s.mum.who s.mum := fun x => x.1.2 ⟨_, rfl⟩
      exact ⟨fun i => ⟨fun z => absurd z m, fun _ => .inl ((i.2 a).resolve_right n1)⟩, fun i => ⟨fun z => absurd z a, fun _ => .inl ((i.2 m).resolve_right n2)⟩⟩
    other := fun {h s w d} ne => (alike_more (p := everywhere) fun x => ne x.1).in_ d
    again := fun {h w} ti _ => by
      obtain ⟨z, kz, new⟩ := newest named secret h w
      obtain ⟨time, t⟩ := ti
      obtain ⟨N, lt⟩ := Equals.above ((h.flatMap fun | .record r => r.name :: r.told | _ => []) ++ h.filterMap fun | .record r => some r.device | _ => none)
      have old : ∀ r, Here h r → r.name < N ∧ ∀ n ∈ r.told, n < N := fun r a =>
        have m : ∀ n ∈ r.name :: r.told, n < N := fun n m => lt n (List.mem_append_left _ (List.mem_flatMap.mpr ⟨.record r, a.1, m⟩)); ⟨m _ (.head _), fun n mn => m n (.tail _ mn)⟩
      let b : Record := { name := N, device := N, who := w, part := everywhere, body := .says (.begin_ z []) }
      refine ⟨b, z, [], rfl, rfl, rfl, begins rfl rfl rfl rfl kz new (.inl fun r a _ => Nat.ne_of_lt (lt _ (List.mem_append_right _ (List.mem_filterMap.mpr ⟨_, a.1, rfl⟩)))) fun u a m => ?_, ⟨fun n => if n = N then 0 else time n, fun r a n m => ?_⟩⟩
      · rcases List.mem_cons.mp a.1.1 with e | i
        · cases e; cases m
        · exact Nat.lt_irrefl _ ((old u ⟨i, a.1.2⟩).2 N (by unfold Record.told; simp [show N ∈ u.heard from m]))
      · rcases List.mem_cons.mp a.1 with e | i
        · cases e; cases m
        · have o := old r ⟨i, a.2⟩
          show (if n = N then 0 else time n) < if r.name = N then 0 else time r.name
          rw [ite_eq_right (Nat.ne_of_lt o.1), ite_eq_right (Nat.ne_of_lt (o.2 n m))]; exact t r ⟨i, a.2⟩ n m }
end Mine

/-! ## Behind it stand managers in ranks, or managers who are all equal -/

theorem ranks_free (g : Grouping) : (ranks g).Free := fun {h s v} x b y => ⟨x, ⟨_, b⟩, by
  have : Ranks.aboutRight s = false := by unfold Ranks.aboutRight; rw [b]; cases v <;> first | rfl | cases y
  rw [this]; exact fun v' x e t => by rw [b] at e; cases e; rw [sways_takes y] at t; cases t⟩
theorem equal_free (c : Equals.Choice) : (Equals.equal c).Free := fun {_ _ v} x b y => ⟨x, _, b, fun _ t => by rw [sways_takes y] at t; cases t⟩
/-- **Both kinds of managers can have any step in front of them.** -/
theorem ranks_inner (g : Grouping) : (ranks g).Inner where
  lawful := ranks_lawful g
  frank := ranks_frank g
  writes := ranks_writes g
  lasting {h k s} b c up := by
    have ⟨x, w, z⟩ := c
    have t : s.who = 0 ∧ ∃ v, s.body = .says v ∧ v.lasts = true ∧ v.takes = some .settle := by
      rcases b with ⟨_, _, b⟩ | ⟨_, b⟩ <;> exact ⟨settles ((ranks_lawful g).entitled c b rfl), _, b, rfl, rfl⟩
    obtain ⟨z0, v, b, y, tk⟩ := t
    refine ⟨up s v x b y, w, ?_⟩
    have : Ranks.aboutRight s = false := by unfold Ranks.aboutRight; rw [b]; cases v <;> first | rfl | cases y | cases tk
    rw [this]; exact fun _ _ _ _ => .inl z0
  free := ranks_free g
  acts _ _ _ := trivial
  place _ := rfl
  silent {h s v} b y _ _ := by
    have n : Ranks.aboutRight s = false := by unfold Ranks.aboutRight; rw [b]; cases v <;> first | rfl | cases y
    exact ⟨fun r x => Ranks.has_all (fun q => (same_beside n r.part q).1) _ _ _, fun w p x => Ranks.has_all (fun q => (same_beside n p q).1) _ _ _⟩
theorem equal_inner (c : Equals.Choice) : (Equals.equal c).Inner where
  lawful := Equals.equal_lawful c
  frank := Equals.equal_frank c
  writes := Equals.equal_writes c
  lasting {h k s} b n up := by
    have ⟨x, v, b', all⟩ := n
    have : v.lasts = true ∧ v.takes = some .settle := by rcases b with ⟨_, _, b⟩ | ⟨_, b⟩ <;> (rw [b'] at b; cases b; exact ⟨rfl, rfl⟩)
    exact ⟨up s v x b' this.1, v, b', fun y e => by rw [this.2] at e; cases e; exact all _ this.2⟩
  free := equal_free c
  acts _ _ _ := trivial
  place {_ x} e := by cases x <;> first | rfl | cases e
  silent {h s v} b y hears new := by
    have d : s.managers = .nothing := by unfold Record.managers; rw [b]; cases v <;> first | rfl | cases y
    have st : s.stays = [] := by unfold Record.stays; rw [b]; cases v <;> first | rfl | cases y
    have far : ∀ w x, Equals.Far s w x := fun w x => ⟨fun q l e => (by rw [b] at e; cases e; cases y), fun l e => (by rw [b] at e; cases e; cases y)⟩
    have N : ∀ p, s.part = c.list p → Equals.New c h p [s] := fun p e =>
      ⟨fun v m t a w => by cases List.mem_singleton.mp m; exact hears t a.1 w (.inl (a.2.trans e.symm)), fun v m r a => by cases List.mem_singleton.mp m; exact new r ⟨.inl a.1, a.2⟩, fun v m u _ k => by cases List.mem_singleton.mp m; rw [st] at k; cases k⟩
    have se := fun p => Equals.other_same d (N) p
    exact ⟨fun r x => (Equals.may_mute (se r.part) fun t _ => ⟨.inl (far _ _), fun _ _ => .inl (far _ _)⟩).1, fun w p x => Equals.now_mute (se p) fun t _ => ⟨.inl (far _ _), fun _ _ => .inl (far _ _)⟩⟩
/-- One person began the document, and settles. -/
def Equals.one_ : Equals.Choice := { first := [0], some := by simp, settlers := [0] }

section
variable (named : Who → Device → Prop) (secret : Who → Key)
/-- Which secrets are known to be whose: the first, and whatever took its place. -/
def Mine.Shows (h : List Fact) (w : Who) (z : Key) : Prop := Mine.Known named secret h w (.inr z)
variable {named secret}
theorem Mine.came {h : List Fact} {w : Who} {d : Device} (k : Mine.Known named secret h w (.inl d)) : Came named (Mine.Shows named secret) h w d := by
  have go : ∀ {x}, Mine.Known named secret h w x → ∀ d, x = .inl d → Came named (Mine.Shows named secret) h w d := fun o => by
    induction o with
    | first d is => exact fun _ e => by cases e; exact .first _ is
    | secret => exact fun _ e => by cases e
    | letIn s d k here by_ b _ ih => exact fun _ e => by cases e; exact .letIn s _ k here by_ (ih _ rfl) b
    | again s z l here by_ b shows _ => exact fun _ e => by cases e; exact .again s z l here by_ b shows
    | renew => exact fun _ e => by cases e
  exact go k d rfl
/-- What is evidence was signed on a device that came to be theirs. -/
theorem Mine.kept_came {h : List Fact} {r : Record} (k : Mine.Kept named secret h r) (no : ¬ Mine.ByAgent named secret h r.who r) : Came named (Mine.Shows named secret) (.record r :: h) r.who r.device := by
  have up : ∀ f ∈ h, f ∈ Fact.record r :: h := fun _ => .tail _
  by_cases a : r.always
  · rcases (k.1 a).1 with k | ⟨⟨d, e⟩, z, l, b, sh⟩
    · exact Mine.came (Mine.known_up up k)
    · exact Mine.came (.again r z l ⟨⟨.head _, d⟩, e⟩ rfl b (Mine.known_up up sh))
  · exact Mine.came (Mine.known_up up ((k.2 a).resolve_right no).1.1)
theorem came_up {code : List Fact → Who → Key → Prop} {h k : List Fact} (sub : ∀ f ∈ h, f ∈ k) (more : ∀ w z, code h w z → code k w z) {w d} (c : Came named code h w d) : Came named code k w d := by
  induction c with
  | first d is => exact .first d is
  | letIn s d k here by_ _ b ih => exact .letIn s d k ⟨⟨sub _ here.1.1, here.1.2⟩, here.2⟩ by_ ih b
  | again s z l here by_ b shows => exact .again s z l ⟨⟨sub _ here.1.1, here.1.2⟩, here.2⟩ by_ b (more _ _ shows)
/-- **And so nobody does anything in somebody else's name**, whatever stands behind it. -/
theorem devices_owned {a : Deciding} (L : a.Lawful) (free : a.Free) : (devices named secret a).Owned named (Mine.Shows named secret) := by
  refine ⟨fun i => Mine.came (Mine.in_known i), fun {h r x} m => ?_, fun {h s} c => .inl ?_, fun {h r} hr ru m => ?_, fun {h s w d} ws no => ?_, fun {h w d} is no => ?_⟩
  · have ⟨⟨k, al⟩, _⟩ := m
    by_cases own : Mine.StandsAs named secret h r.who r.mum
    · exact .inl (Mine.came (Mine.known_up (fun _ => .tail _) own.1.1))
    by_cases ag : Mine.ByAgent named secret h r.who r
    · obtain ⟨ru, _, t, l, th, ⟨kn, _⟩, ⟨k, b⟩, _⟩ := ag
      by_cases e : x.ofActs = true
      · obtain ⟨t, l, th, ⟨kn, _⟩, ⟨k, b⟩, _, i⟩ := (al e ru.2).resolve_left own
        have th : Here h t ∧ Near r.part t.part ∧ t.who = r.who := th.elim (fun z => ⟨z.1.1, .inr z.1.2, z.2.1⟩) fun z => ⟨z.1.1, .inl z.1.2, z.2.1⟩
        exact .inr (.inl ⟨ru, t, k, l, th.1, th.2.1, th.2.2, Mine.came kn.1, b, fun _ => i⟩)
      · exact .inr (.inl ⟨ru, t, k, l, th.1.1, .inr th.1.2, th.2.1, Mine.came kn.1, b, fun z => absurd z e⟩)
    · exact .inl (Mine.kept_came k ag)
  · have here := ((Sieve.sift_here.mp (L.here c.2).1).1).1
    exact came_up (fun f i => (List.mem_cons.mp i).elim (fun e => e ▸ here) id) (fun w z => Mine.known_up fun f i => (List.mem_cons.mp i).elim (fun e => e ▸ here) id) (Mine.kept_came c.1 fun x => x.1.2 (L.here c.2).2)
  · exact came_up (fun f i => (List.mem_cons.mp i).elim (fun e => e ▸ hr.1) id) (fun w z => Mine.known_up fun f i => (List.mem_cons.mp i).elim (fun e => e ▸ hr.1) id) (Mine.kept_came m.1 fun x => x.1.1 ru)
  · exact ((ownDevices_good named secret).rest fun ⟨⟨e, v, b, y⟩, k⟩ => no ⟨k, free (Sieve.sift_here.mpr ⟨⟨.head _, e⟩, k⟩) b y⟩).2 w d
  · have none_ : ∀ t, ¬ Mine.Theirs named secret h w everywhere t := fun t ⟨a, by_, ⟨_, v, b, y⟩, re⟩ => by
      have c : Came named (Mine.Shows named secret) h w t.device := re.1.elim Mine.came fun ⟨e, z, l, b, sh⟩ => .again t z l a by_ b sh
      rw [no t v a.1 by_ c b] at y; cases y
    exact ⟨.yes _ _ _ none ⟨fun ⟨b, x⟩ => none_ b x.1, is⟩ (fun _ e => nomatch e) (fun s x => absurd x.1.1.1 (none_ s)) fun s x => absurd x.1.1.1 (none_ s), fun l g => none_ l g.1⟩
/-- **With whatever may stand behind it, all laws hold.** -/
theorem devices_inner (named : Who → Device → Prop) (secret : Who → Key) {a : Deciding} (I : a.Inner) : (devices named secret a).Lawful ∧ (devices named secret a).Frank ∧ (devices named secret a).Writes ∧ (devices named secret a).Owned named (Mine.Shows named secret) :=
  ⟨Sieve.lawful (ownDevices_good named secret) I.lawful I.free I.lasting, Sieve.frank (ownDevices_good named secret) I, Sieve.writes (ownDevices_good named secret) I, devices_owned I.lawful I.free⟩
/-- **So both kinds of managers keep every law of the interface with devices in front**, what it says of itself, all nine about what a device writes, and that nobody signs for somebody else. For managers who are all equal that is so however many it takes and whosever the document is. -/
theorem both_with_devices (named : Who → Device → Prop) (secret : Who → Key) (g : Grouping) (c : Equals.Choice) :
    ((devices named secret (ranks g)).Lawful ∧ (devices named secret (ranks g)).Frank ∧ (devices named secret (ranks g)).Writes ∧ (devices named secret (ranks g)).Owned named (Mine.Shows named secret)) ∧
      (devices named secret (Equals.equal c)).Lawful ∧ (devices named secret (Equals.equal c)).Frank ∧ (devices named secret (Equals.equal c)).Writes ∧ (devices named secret (Equals.equal c)).Owned named (Mine.Shows named secret) :=
  ⟨devices_inner named secret (ranks_inner g), devices_inner named secret (equal_inner c)⟩
end
end Ecrdt.One
