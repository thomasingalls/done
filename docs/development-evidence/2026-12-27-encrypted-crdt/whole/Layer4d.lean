import Spec
/-! **The fourth layer: a person's own devices, and agents.** What the lists ask, said of any way of deciding `a`. `named` says which device is somebody's first, and `code` which recovery secrets are known to be theirs (`Came`). `Devices1` shows that `devices` keeps all of this, in front of whatever decides. -/
namespace Ecrdt.One

/-! ## Words that will be used -/

/-- What this person said about their devices, for every part at once. -/
def OfDevices (h : List Fact) (w : Who) (t : Record) : Prop := At h everywhere t ∧ t.who = w ∧ ∃ v, t.body = .says v ∧ v.sways = true
/-- **As a device writes a word that takes no right**, such as one about its owner's devices: on a device of theirs, having heard all that is said there, and nobody knew its name before. It does not matter whether they have any right. -/
structure Deciding.Speaks (a : Deciding) (h : List Fact) (s : Record) : Prop where
  here : s.doc = home
  part : s.part = everywhere
  signs : a.acts h s.who s.device
  hears : ∀ t, Here h t → t.isWord → Near s.part t.part → t.name ∈ s.heard
  itself : s.name ∉ s.told
  new : ∀ r, Head h r → r.name ≠ s.name ∧ s.name ∉ r.told
section
variable (named : Who → Device → Prop) (code : List Fact → Who → Key → Prop)
/-- `n` lists this. Or for what lies in another part it names a list there on which it stands, made on a device that came to be theirs. So nobody who reads what is said about everybody learns how much was done in one part (SECRET-35). -/
def Vouched (h : List Fact) (n m : Record) : Prop := m.name ∈ n.saves ∨ m.part ≠ everywhere ∧ ∃ d, At h m.part d ∧ d.who = m.who ∧ Came named code h m.who d.device ∧ (∀ z, d.shown = some z → code h m.who z) ∧ d.name ∈ n.saves ∧ m.name ∈ d.saves

/-! ## Shutting out one's own device, or an agent's -/

/-- **Somebody shuts out one of their devices, or an agent, for every part at once** (RIGHTS-30), by one word on another device of theirs. Nobody has to agree, and it counts, whether or not they have any right anywhere. `L` is what they list as still counting.

    1. That device is out, and no other. All others of theirs are in or out as before, the one on which it is said as well. (If what it had itself said about her devices is listed. What becomes of the rest is in the next two.)
    2. Whatever it signed that is not listed counts no more, whichever of the two was signed first. That goes for an agent as well.
    3. If all that it ever signed is listed, then nothing else changes for anybody, as long as they have a device left themselves.

    What it had settled stays settled, and so do other words that are for good (`Word.lasts`), because the laws for these allow nothing else. **Nor can anybody tell such a word from one that a thief signs there years later with an old date.** So if settling takes two people, one of them is enough if they have a device that was ever the other's.
    A library that asks somebody before it lets go of anything can say so. -/
def RIGHTS_30 (a : Deciding) : Prop := ∀ {h s w d L}, Timely h → a.Speaks h s → s.who = w → s.body = .says (.shut d L) → let h' := .record s :: h
  a.counts h' s ∧ ((∀ t, OfDevices h w t → t.device = d → t.name ∈ L) →
    (¬ a.acts h' w d ∧ ∀ x, x ≠ d → (a.acts h' w x ↔ a.acts h w x)) ∧
    (∀ r x, r.who = w → r.device = d → ¬ r.always → ¬ Vouched named code h' s r → ¬ a.may h' r x) ∧
    ((∀ r, Head h r → r.who = w → r.device = d → Vouched named code h' s r) →
      (∀ r x, (r.who = w → r.device = d → Head h r) → (a.may h' r x ↔ a.may h r x)) ∧ ∀ q p x, (q = w → ∃ y, a.acts h' w y) → (a.now h' q p x ↔ a.now h q p x)))

/-- **To let in another device, or an agent, changes nothing for anybody**, but that this one is theirs too, or works for them (RIGHTS-30: nobody loses their own place by what they say of their devices). By one word on a device of theirs. `fresh`: nobody had signed anything for them on it. So nobody who gets a new phone loses what they did, and nobody is out whom they had let in. (`RIGHTS_30`, `RIGHTS_31_leaves` and `JOIN_14_keeps` say the same of whoever shuts one out, leaves, or begins again. A
    secret that is replaced changes nothing that is here either, and that is not stated: two that take the place of one are JOIN-17.) -/
def RIGHTS_30_lets (a : Deciding) : Prop := ∀ {h s w d k o}, Timely h → a.Speaks h s → s.who = w → s.body = .says (.letIn d k o) → (fresh : ∀ r, Head h r → r.who = w → r.device ≠ d) → let h' := .record s :: h
  a.counts h' s ∧ ((∀ x, x ≠ d ∨ o ≠ none → (a.acts h' w x ↔ a.acts h w x)) ∧ (o = none → a.acts h' w d)) ∧ (∀ r x, (r.who = w → Head h r) → (a.may h' r x ↔ a.may h r x)) ∧ ∀ q p x, a.now h' q p x ↔ a.now h q p x

/-! ## From where somebody's devices are counted -/

/-- `z'` came from `z`: it took its place, or that of one that did. Each time that was said on a device that had come to be theirs. -/
inductive Renewed (h : List Fact) (w : Who) (z : Key) : Key → Prop where
  | self : Renewed h w z z
  | by_ (u y z') (rest : Renewed h w z y) (word : OfDevices h w u) (on_ : Came named code h w u.device) (b : u.body = .says (.renew y z')) (newer : y < z') : Renewed h w z z'
/-- `l` shows this secret of theirs, and whoever replaced it, if anybody did, had heard of `l`. -/
def Showed (h : List Fact) (w : Who) (l : Record) (z : Key) : Prop := code h w z ∧ ∀ u z', OfDevices h w u → Came named code h w u.device → u.body = .says (.renew z z') → z < z' → l.name ∈ u.heard
/-- **From where their devices are counted.** From the first one, if they never began again (`none`). And otherwise from `b`: they began again there with a secret that was good, and had heard of every other new beginning, if there was any, and that one was made with this secret, or with one whose place this took. -/
def Since (h : List Fact) (w : Who) : Option Record → Prop
  | none => ∀ t z l, OfDevices h w t → t.body = .says (.begin_ z l) → ¬ code h w z
  | some b => ∃ z l, OfDevices h w b ∧ b.body = .says (.begin_ z l) ∧ Showed named code h w b z ∧ ∀ t z' l', OfDevices h w t → t.body = .says (.begin_ z' l') → code h w z' → t = b ∨ t.name ∈ b.heard ∧ Renewed named code h w z' z
/-- This device needs no word: it is their first, or the one on which they began again. -/
def Starts (w : Who) : Option Record → Device → Prop | none => named w | some b => (· = b.device)
/-- Whoever said this had heard of that new beginning, if there was one. What anybody said without having heard of it says nothing about their devices any more. -/
def Aware (b : Option Record) (t : Record) : Prop := ∀ c, b = some c → c.name ∈ t.heard

/-! ## A thief who has one of her devices -/

/-- The device on which `r` was signed came in: it needs no word, or a word let it in that whoever signed `r` had heard of, and the same is so of the device on which that was said. `ok` is asked of each of these words. -/
inductive Arrived (h : List Fact) (w : Who) (b : Option Record) (ok : Record → Prop) : Record → Prop where
  | first (r) (is : Starts named w b r.device) (since : Aware b r) : Arrived h w b ok r
  | by_ (r t) (word : OfDevices h w t) (lets : t.lets r.device) (heard : t.name ∈ r.heard) (since : Aware b r) (fine : ok t) (rest : Arrived h w b ok t) : Arrived h w b ok r
/-- **`v` is a word of hers.** It was said on a device that came to be hers, by somebody who had heard of her last new beginning, and if it was said on one that he has now (`D`), `s` lists it. She had put out her old phone on the new one, years before that was stolen, and says that this is still so. -/
def Hers (h : List Fact) (w : Who) (b : Option Record) (D : Device → Prop) (s v : Record) : Prop := OfDevices h w v ∧ Aware b v ∧ Came named code h w v.device ∧ (D v.device → v.name ∈ s.saves)
/-- Whichever word of hers put out the device on which this was said, it lists this. So she lists by what her other devices came in. -/
def Upheld (h : List Fact) (w : Who) (b : Option Record) (D : Device → Prop) (s r : Record) : Prop := ∀ v L, Hers named code h w b D s v → v.body = .says (.shut r.device L) → r.name ∈ L
/-- **Somebody else has her device `d`, and on another one of hers she said `s`: that it is out.** `D` are the devices that he has: that one, and whatever he let in with it that she lists neither here nor when she began again. He may sign on them whatever he likes, whenever he likes, and say that he had heard of anything or of nothing. All of that can be here.

    What is said of her: she may have begun again before (`since`), and he has not got her secret. Nobody let any of his devices in who had heard of `s`. And by what the device came in on which she said it is upheld (`came`, where `E` are the devices on which that rests). She may have put out others at any time, before or since, on whichever device. -/
structure Stolen (h : List Fact) (w : Who) (b : Option Record) (d : Device) (D E : Device → Prop) (s : Record) : Prop where
  since : Since named code h w b
  said : OfDevices h w s
  puts : ∃ L, s.body = .says (.shut d L)
  his : D d
  hers : ¬ D s.device
  first : ∀ x, D x → Starts named w b x → x = d
  lets : ∀ t x k o, OfDevices h w t → t.body = .says (.letIn x k o) → D x → x = d ∧ s.name ∉ t.heard ∨ D t.device ∧ t.name ∉ s.saves ∧ ∀ c, b = some c → t.name ∉ c.saves
  came : Arrived named h w b (fun t => E t.device ∧ Upheld named code h w b D s t) s
  held : Upheld named code h w b D s s
/-- What he puts out, of these devices, is none on which `s` rests, nor the one on which it was said. -/
def Elsewhere (h : List Fact) (w : Who) (D E : Device → Prop) (s : Record) (these : Device → Prop) : Prop :=
  ∀ v y l, OfDevices h w v → D v.device → v.name ∉ s.saves → v.body = .says (.shut y l) → these y → y ≠ s.device ∧ ¬ E y
/-- **Whatever a thief signs on a device that she has put out, it stays out**, and with it every device that he ever let in by it, however many he invents, and nothing that he signs on any of them counts (RIGHTS-30).

    1. None of his devices is hers any more.
    2. Nothing counts that he signed on them and that she does not list. (If she had begun again, and had listed it then, that stands as well, but for what was signed on `d`.)
    3. **He puts out nobody but the device that did it.** Another one of hers, `f`, that no word of hers had put out, is in, whatever he says of it. There is one exception, and no rule can do without it (`no_rule_for_both`): he can put out one on which *the device that did it* rests, such as her first one that had let in that laptop. Then all that rests on it is out.
      **That she leaves, said by him in her name, does nothing at all**: somebody finds the phone that she had put out years ago.
    4. **What she had put out before stays out**, also what she had put out on the very device that is stolen now, if she lists that. Her old phone, `x`, was sold. If the library did not ask her about it, whoever bought it would be Alice from then on. The same exception holds.

    **If he says the same of her device, both are out.** That is this same line, read with the two in each other's places (`both_out`). Then she shows her recovery secret (`JOIN_14`). -/
def RIGHTS_30_after (a : Deciding) : Prop := ∀ {h w b d D E s}, Timely h → Stolen named code h w b d D E s →
  (∀ x, D x → ¬ a.acts h w x) ∧
  (∀ r x, r.who = w → D r.device → ¬ r.always → ¬ Vouched named code h s r → (r.device = d ∨ ∀ c, b = some c → ¬ Vouched named code h c r) → ¬ a.may h r x) ∧
  (∀ (f : Record) (F : Device → Prop), Arrived named h w b (fun t => F t.device ∧ Upheld named code h w b D s t) f → (∀ v, Hers named code h w b D s v → ¬ v.puts f.device) →
    (∀ t z l, OfDevices h w t → t.body = .says (.leave (some z) l) → Aware b t → ¬ code h w z) → Elsewhere h w D E s (fun y => y = f.device ∨ F y) → a.acts h w f.device) ∧
  ∀ (t : Record) (x : Device) (l : List Name) (F : Device → Prop), Hers named code h w b D s t → t.body = .says (.shut x l) → Arrived named h w b (fun t => F t.device ∧ Upheld named code h w b D s t) t → Upheld named code h w b D s t →
    Elsewhere h w D E s (fun y => y = t.device ∨ F y) → (∀ v, OfDevices h w v → v.lets x → t.name ∉ v.heard ∨ D v.device ∧ v.name ∉ s.saves) → ¬ a.acts h w x

/-- **What the list wishes, word for word:** whatever is out can shut out nobody but the device that did it. No way of deciding keeps it (`no_rule_for_both`). It is the line above without the exception in its third half. -/
def RIGHTS_30_wished (a : Deciding) : Prop := ∀ {h w d D E s}, Timely h → Stolen named code h w none d D E s → (∀ x, D x → ¬ a.acts h w x) ∧
  ∀ f, named w f → (∀ v, Hers named code h w none D s v → ¬ v.puts f) → (∀ v y l, OfDevices h w v → D v.device → v.body = .says (.shut y l) → y ≠ s.device) → a.acts h w f

/-! ## The recovery secret, and leaving -/

/-- It shows this secret. -/
def Record.showsSecret (t : Record) (z : Key) : Prop := (∃ l, t.body = .says (.begin_ z l)) ∨ (∃ z', t.body = .says (.renew z z')) ∨ ∃ l, t.body = .says (.leave (some z) l)
/-- **Somebody who holds one of a person's devices, or all of them, never shuts that person out for good**, as long as they have their recovery secret and he does not (JOIN-14). Whatever is here, there is a secret of theirs that opens the way back. With it they begin again on a new device, having heard all that they had ever said about their devices.

    1. That counts, nobody has to agree, and that device is theirs. It can be a new one, one that others use (`used`), such as the family's tablet, or an old one of theirs from the drawer.
    2. **It stays theirs, whatever he signs from then on** on the devices that he has (`D`), however many he invents, and whatever he says that he had heard of. And none of his is theirs any more. (She herself puts none out meanwhile, and lets in none of his.)

    `secret`: he has not got it, so whoever shows one of hers is she: with this very word, or before that, on a device that had come to be hers. `once`: she never replaced one secret twice, apart from each other. If she did, or if he had both her phone and the secret while both were good, two secrets work, and nobody can say which is hers (JOIN-17). -/
def JOIN_14 (a : Deciding) : Prop := ∀ {h w}, Timely h → ∃ z, code h w z ∧
  ∀ (b : Record) L, b.doc = home → b.part = everywhere → b.who = w → b.body = .says (.begin_ z L) → b.name ∉ b.heard → (∀ t, OfDevices h w t → t.name ∈ b.heard) → (used : (∀ r, Here h r → r.who = w → r.device ≠ b.device) ∨ Came named code h w b.device) → (∀ r, Here h r → b.name ∉ r.heard ∧ r.name ≠ b.name) →
    (a.counts (.record b :: h) b ∧ a.acts (.record b :: h) w b.device) ∧
    ∀ (more : List Fact) (D : Device → Prop), let k := more ++ .record b :: h; Timely k → ¬ D b.device →
      (∀ t x o, OfDevices k w t → b.name ∈ t.heard → t.body = .says (.letIn x o) → D x → D t.device) → (∀ t x, OfDevices k w t → b.name ∈ t.heard → ¬ D t.device → ¬ t.puts x) →
      (secret : ∀ t z', OfDevices k w t → t.showsSecret z' → code k w z' → t = b ∨ Here h t ∧ Came named code h w t.device) →
      (once : ∀ t t' y z₁ z₂, OfDevices h w t → OfDevices h w t' → Came named code h w t.device → Came named code h w t'.device → t.body = .says (.renew y z₁) → t'.body = .says (.renew y z₂) → y < z₁ → y < z₂ → z₁ = z₂) →
      a.acts k w b.device ∧ ∀ x, D x → ¬ a.acts k w x
/-- **And she need not lose anything by it** (JOIN-14). There is a secret and a list with which she begins again, on a device that is hers from then on, so that nothing else changes for anybody: what she did counts as before, and what her agents did, everybody whom she had let in is there, and nothing comes back that had not counted. The library makes that list. It has every act of hers on it that counts there, and the words by
    which her agents had come in. What she does not want to have kept she takes off. (If she had no device left before, she has her rights again by this, and nothing is said of that here: `JOIN_14`.) `apart`: no device of hers was let in as an agent's as well. `once` is as above. -/
def JOIN_14_keeps (a : Deciding) : Prop := ∀ {h w}, Timely h → OneHead h → (apart : ∀ t d l, OfDevices h w t → t.lends d l → ¬ Came named code h w d) →
  (once : ∀ t t' y z₁ z₂, OfDevices h w t → OfDevices h w t' → Came named code h w t.device → Came named code h w t'.device → t.body = .says (.renew y z₁) → t'.body = .says (.renew y z₂) → y < z₁ → y < z₂ → z₁ = z₂) → ∃ z L, code h w z ∧
  ∀ (b : Record), b.doc = home → b.part = everywhere → b.who = w → b.body = .says (.begin_ z L) → b.name ∉ b.heard → (∀ t, At h everywhere t → t.isWord → t.name ∈ b.heard) → (used : (∀ r, Head h r → r.who = w → r.device ≠ b.device) ∨ Came named code h w b.device) → (∀ r, Head h r → b.name ∉ r.told ∧ r.name ≠ b.name) → let h' := .record b :: h
    a.acts h' w b.device ∧ (∀ r x, (r.who = w → Head h r) → (a.may h' r x ↔ a.may h r x)) ∧ ∀ q p x, (q = w → ∃ d, a.acts h w d) → (a.now h' q p x ↔ a.now h q p x)
/-- **Leaving works** (RIGHTS-31), for everybody, by one word on a device of theirs. Nobody has to agree, and it counts, whether or not they have any right anywhere.
    1. None of their devices is theirs any more, the one on which it is said as well.
    2. What they did, or an agent for them, stays if they list it, and what they do not list goes.
    3. If all of it is listed, then nothing changes for anybody else, and what they had done counts as before.
    What becomes of their own rights is in `RIGHTS_31_gone`: from then on they are nobody whom anything is sealed for.
    **What they do not list goes also if others live by it.** Mallory began the club, leaves in anger, lists nothing, and everybody whom he had let in is out. The list of lines says that it is declared beforehand whether what somebody did can go with them, and no word declares it. If such words stayed, whoever finds his old tablet could let people in for ever, with an old date (11.30 in `clashes.tsv`, question 9). So whoever is there by his word is told before he goes (`RIGHTS_45_devices`). -/
def RIGHTS_31_leaves (a : Deciding) : Prop := ∀ {h s w k L}, Timely h → a.Speaks h s → s.who = w → s.body = .says (.leave k L) → let h' := .record s :: h
  a.counts h' s ∧ (∀ x, ¬ a.acts h' w x) ∧ (∀ r x, r.who = w → ¬ r.always → ¬ Vouched named code h' s r → ¬ a.may h' r x) ∧
    ((∀ r, Head h r → r.who = w → Vouched named code h' s r) → (∀ r x, (r.who = w → Head h r) → (a.may h' r x ↔ a.may h r x)) ∧ ∀ q p x, q ≠ w → (a.now h' q p x ↔ a.now h q p x))
/-- **And whoever left stays gone**, with all their devices, whatever is signed on any of these before or after, by whoever has them now, and whatever they say they had heard of. So Dave's old tablet does not go on for years. And of what he did, or an agent for him, what he does not list goes. That is so in two cases.
    1. **He showed his recovery secret**, on whatever device. Then it is for good, as long as nobody shows that again who had heard of it.
    2. Or he said it on one device alone. Then it holds **as long as nobody says on another one of his that this device is out**, or one on which it rests. So he can take it back, with his secret, or on another device. And whoever has his tablet can go on as him, by saying that his phone is out. That is no mistake of the rule: it is the same history as the one where he had thrown out that phone himself,
      and somebody found it, and says there that he leaves (`Gone`). So a library asks for the secret if somebody leaves and has others.
    (`b` is where their devices were counted from when they left, and whoever said it had heard of that.) -/
def RIGHTS_31_devices (a : Deciding) : Prop := ∀ {h w b l k n}, Timely h → Since named code h w b → OfDevices h w l → l.body = .says (.leave k n) → Aware b l →
  (Came named code h w l.device ∧ ∃ z, k = some z ∧ Showed named code h w l z) ∨
    (let kept := fun r : Record => ∀ v L, OfDevices h w v → Aware b v → Came named code h w v.device → v.body = .says (.shut r.device L) → r.name ∈ L
     Arrived named h w b kept l ∧ kept l) →
  (∀ x, ¬ a.acts h w x) ∧ ∀ r x, r.who = w → ¬ r.always → ¬ Vouched named code h l r → ¬ a.may h r x

/-! ## Nobody else makes a device, a secret or an agent somebody's -/

/-- **Only that person can cause a device, a secret or an agent to be treated as theirs** (the second half of RIGHTS-20. That only somebody who may let people in makes anybody a participant is in `Layer4c`).
    1. A device is theirs only if it came to be so: it is their first, or it was let in on one that had come like this, or they began again on it with their secret.
    2. No word that anybody else signs changes which devices are theirs, or which secrets.
    3. What was signed for them on a device that never came to be theirs counts only as an agent's, if it says that it is one, and if a word of theirs had let it in for just that. Or if somebody openly takes it in, who answers for it. No word that takes a right, or none, ever counts by an agent. -/
def RIGHTS_20_devices (a : Deciding) : Prop := (∀ {h w d}, a.acts h w d → Came named code h w d) ∧
  (∀ {h s w}, s.who ≠ w → (∀ d, a.acts (.record s :: h) w d ↔ a.acts h w d) ∧ ∀ z, code (.record s :: h) w z ↔ code h w z) ∧
  (∀ {h r x}, a.may h r x → ¬ Came named code (.record r :: h) r.who r.device → Helps named code h r x ∨ ∃ s w y t l, a.counts h s ∧ s.body = .says (.give w y t l) ∧ r.name ∈ t) ∧
  ∀ {h s}, a.counts h s → Came named code h s.who s.device ∨ ∃ g w y t l, a.counts h g ∧ g.body = .says (.give w y t l) ∧ s.name ∈ t

/-- **Whoever hands their place on has shown a recovery secret of theirs**, and so has whoever begins again. Nobody else's word counts for that, whatever number it shows, also if it was signed on a device of theirs that somebody stole (RIGHTS-34, RIGHTS-20). Whether it was the last one is not asked: a word by which it was replaced can bear any date. That is for those who confirm the handing over. -/
def RIGHTS_34_shown (a : Deciding) : Prop := ∀ {h s k}, a.counts h s → s.shown = some k → code h s.who k

/-- **No device is the first one of two people, and no two have the same first secret** (RIGHTS-20). A device that the beginning names needs no word to be somebody's. So a library that takes every phone for everybody's first one keeps all other lines, and Mallory's phone is Alice's from the start (`People18`). That it can be so is assumed (`FirstApart`): people are called by a number that is worked out from both. -/
def RIGHTS_20_first : Prop := (∀ w v d, named w d → named v d → w = v) ∧ ∀ w v z, code [] w z → code [] v z → w = v

/-! ## Agents -/

/-- **What an agent or a helper may do ends when whoever it works for may no longer** (RIGHTS-18), and it never has more than that. What it does is a record of that person (`Record.who`), made on a device of its own, and says that an agent did it (`Record.run`).
    1. It may do only what it was let in for, by a word of theirs, on a device that had come to be theirs.
    2. **It is judged as theirs.** If somebody ends their right, what the agent did falls or stays like whatever they did themselves: what the ending honours stays, and nothing else, whenever it was signed.
    When they shut out the device on which they had let it in, or the agent's own, or leave, it goes as well (`RIGHTS_30`, `RIGHTS_30_after`, `RIGHTS_31_devices`: all of these speak of whatever bears their name). -/
def RIGHTS_18 (a : Deciding) : Prop :=
  (∀ {h r x}, a.may h r x → ¬ Came named code (.record r :: h) r.who r.device → Helps named code h r x ∨ ∃ s w y t l, a.counts h s ∧ s.body = .says (.give w y t l) ∧ r.name ∈ t) ∧ a.Held
/-- **Where a rule counts people, one person counts once**, however many devices and agents act for them (CLAIM-8). (KNOW-18 says more: that something is gone from several *devices* is never shown as certain when there are too few. That is for the layer in which devices confirm it.) It takes `need` of those who decide. Then there are as many different people, each of whom said so themselves: by a word that counts, on a device that came to be theirs. No agent ever says one. So one person with two devices, or with a bot, is one, and one backup from which two
    phones are set up is one person as well. Others that count people do so by the same names: letting in a manager where it takes two (`RIGHTS_46`), what more than half have confirmed (`RIGHTS_42`), and who confirms a handing over or a successor (`RIGHTS_34`, `RIGHTS_15`). Whether an agent's approval counts, where an approval is a thing in a box, is for the kind to say: it is shown whose it is, and that an agent
    made it (`EDIT_10`). -/
def CLAIM_8 (a : Deciding) : Prop := ∀ {h p n c much}, Won (stage a h p) n c much → ∃ (ds : List Who) (need left : Nat) (sh : List (Who × Nat)) (people : List Who), Terms (stage a h p) n ds need left sh ∧ 0 < need ∧ people.Nodup ∧ need ≤ people.length ∧
  ∀ d ∈ people, d ∈ ds ∧ ∃ s, a.counts h s ∧ s.who = d ∧ s.body = .says (.award n c much) ∧ (Came named code h d s.device ∨ ∃ g w y t l, a.counts h g ∧ g.body = .says (.give w y t l) ∧ s.name ∈ t)
/-- **Whatever is shown as made by somebody in person was signed on a device of theirs** (APP-7, with `EDIT_10`, which says that the library names the agent). So what a bot did never passes as done by whoever it works for, in no answer that names its maker, also after somebody moved it.
    **This is about what was made here.** What somebody brought in from another part or document is shown with whoever brought it, and that person answers for it. The piece itself does not say on which device it was signed (`Piece`), so nobody can see here whether that was a phone that had been put out, or a bot that did not say so. The one exception is what somebody who may settle has listed, or whoever may let in has openly taken in: they answer for it. -/
def APP_7 (a : Deciding) (L : Library) : Prop := ∀ me l w p i v, let h := held a me l; let s := L.run me l; Calm l → OneName h → Reads a h w p → L.look s w p i = .present → L.credits s p i = some (v, none, none) →
  ∃ r, At h p r ∧ r.name = i.act ∧ r.who = v ∧ r.run = none ∧ (Came named code h v r.device ∨ Listed (stage a h p) r ∨ ∃ g u y t l, a.counts h g ∧ g.body = .says (.give u y t l) ∧ r.name ∈ t)
end

/-! ## A device that was put back -/

/-- More and more turned up that has no say about `r`: acts that are no testimony, and words that have none. That can be the later work of that very device, which it has forgotten. -/
inductive Aside (a : Deciding) (h : List Fact) (r : Record) : List Fact → Prop where
  | here : Aside a h r h
  | act (k s) (rest : Aside a h r k) (is : ¬ s.isWord) (no : ¬ a.tells k s) : Aside a h r (.record s :: k)
  | word (k s) (rest : Aside a h r k) (is : s.isWord) (ne : s ≠ r) (no : ∀ x, ¬ a.say k s r x) : Aside a h r (.record s :: k)
/-- **A device that was put back to an older copy goes on, and nobody has to approve of it** (CHEAT-8). `h` is what it still has. It writes as devices do, and names what it has heard. Everybody else has more (`Aside`). Then what it does counts for them as well, and so does a word by which it gives or ends a right.

    **And nothing that such a device could have signed is taken for proof that anybody cheated.** That is so because there is no answer that would say so. `Library.clashes` says that two words contradict each other, and not who is to blame (`CHEAT_1`). No reason for a verdict is that somebody contradicted themselves (`Ground`), and nobody else's work suffers by it (`CHEAT_3`). -/
def CHEAT_8 (a : Deciding) : Prop := (∀ {h k r x}, Timely h → a.now h r.who r.part x → (x = .manage → ¬ a.open_ h r.who r.part .manage) → a.Proper h r x → r.shown = none → Aside a h r k → a.may k r x) ∧
  ∀ {h k s v x}, Timely h → s.body = .says v → v.takes = some x → x ≠ .settle → (∀ w y, ((∃ t q, v = .give w y t q) ∨ ∃ l, v = .stop w y l) → y.plain = true) →
    a.now h s.who s.part x → (x = .manage → ¬ a.open_ h s.who s.part .manage) → a.Proper h s x → ∃ q, Aside a (.record (s.from_ q) :: h) (s.from_ q) k → a.counts k (s.from_ q)

/-! ## All of them -/

/-- **What is promised of a person's own devices, and of agents**, whoever decides who may do what. `APP_7` is said of a library as well. -/
structure ForDevices (named : Who → Device → Prop) (code : List Fact → Who → Key → Prop) (a : Deciding) : Prop where
  rights_18 : RIGHTS_18 named code a
  rights_20 : RIGHTS_20_devices named code a
  rights_30 : RIGHTS_30 named code a
  rights_30_after : RIGHTS_30_after named code a
  rights_31 : RIGHTS_31_leaves named code a
  rights_31_gone : RIGHTS_31_devices named code a
  join_14 : JOIN_14 named code a
  join_14_keeps : JOIN_14_keeps named code a
  rights_34 : RIGHTS_34_shown code a
  claim_8 : CLAIM_8 named code a
  cheat_8 : CHEAT_8 a
end Ecrdt.One
