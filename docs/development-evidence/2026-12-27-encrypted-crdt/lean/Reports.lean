/-! What a library may tell a person about a copy it was handed, and how different releases read the same edits.
    Each requirement is followed by one version that keeps it and one that does not. -/
namespace Ecrdt.Reports

/-- A copy somebody hands over, as identities of edits. `signed` says that the signature on it is genuine. -/
structure Offer where
  signed : Bool
  items : List Nat
  deriving Repr
/-- What somebody says exists, in answer to a question with this number. -/
structure Account where
  asked : Nat
  who : Nat
  items : List Nat
  deriving Repr
/-- What the library says. `complete` and `current` say whose account they rest on, and which question it answered. -/
structure Report where
  genuine : Bool
  allowed : Bool
  complete : Option (Nat × Nat)
  current : Option (Nat × Nat)
  deriving DecidableEq, Repr
/-- A reader knows the rules, asked a question, and has perhaps one account. -/
abbrev Reporter := (Nat → Bool) → Nat → Option Account → Offer → Report

def careful : Reporter := fun ok ask account offer => {
  genuine := offer.signed
  allowed := offer.items.all ok
  complete := account.bind fun a => if a.items.all offer.items.contains then some (a.who, a.asked) else none
  current := account.bind fun a => if a.asked = ask then some (a.who, a.asked) else none }
/-- A good signature settles everything. -/
def stamped : Reporter := fun _ _ _ offer =>
  if offer.signed then ⟨true, true, some (0, 0), some (0, 0)⟩ else ⟨false, false, none, none⟩

/-- "Genuine" speaks of the signature, "allowed" of the rules, and whatever the question, each of the four answers can be no while the others are yes.
    Whether the copy follows from its history is a fifth thing, and is not in this small world. -/
def JOIN_1 (r : Reporter) : Prop := (∀ ok ask a o, (r ok ask a o).genuine = o.signed ∧ (r ok ask a o).allowed = o.items.all ok) ∧ ∃ ok, ∀ ask,
  (∃ a o, (r ok ask a o).genuine = false ∧ (r ok ask a o).allowed = true ∧ (r ok ask a o).complete ≠ none ∧ (r ok ask a o).current ≠ none) ∧
  (∃ a o, (r ok ask a o).genuine = true ∧ (r ok ask a o).allowed = false ∧ (r ok ask a o).complete ≠ none ∧ (r ok ask a o).current ≠ none) ∧
  (∃ a o, (r ok ask a o).genuine = true ∧ (r ok ask a o).allowed = true ∧ (r ok ask a o).complete = none ∧ (r ok ask a o).current ≠ none) ∧
  (∃ a o, (r ok ask a o).genuine = true ∧ (r ok ask a o).allowed = true ∧ (r ok ask a o).complete ≠ none ∧ (r ok ask a o).current = none)
theorem JOIN_1_met : JOIN_1 careful := ⟨fun _ _ _ _ => ⟨rfl, rfl⟩, (· < 10), fun ask =>
  ⟨⟨some ⟨ask, 1, [1]⟩, ⟨false, [1]⟩, by simp [careful]⟩, ⟨some ⟨ask, 1, [1]⟩, ⟨true, [1, 99]⟩, by simp [careful]⟩,
   ⟨some ⟨ask, 1, [1, 2]⟩, ⟨true, [1]⟩, by simp [careful]⟩, ⟨some ⟨ask + 1, 1, [1]⟩, ⟨true, [1]⟩, by simp [careful]⟩⟩⟩
theorem JOIN_1_broken : ¬ JOIN_1 stamped := fun all => absurd (all.1 (fun _ => false) 5 none ⟨true, [1]⟩).2 (by decide)
/-- One honest account, and a copy is called incomplete exactly when it lacks something in it. An edit that was altered is not the one in the account. -/
def JOIN_6 (r : Reporter) : Prop := ∀ ok ask a o, (r ok ask (some a) o).complete = none ↔ ∃ n ∈ a.items, n ∉ o.items
theorem JOIN_6_met : JOIN_6 careful := fun ok ask a o => by simp [careful]
theorem JOIN_6_broken : ¬ JOIN_6 stamped := fun all => absurd ((all (fun _ => true) 5 ⟨5, 1, [1, 2]⟩ ⟨true, [1]⟩).mpr ⟨2, by simp, by simp⟩) (by decide)
/-- The answer to somebody else's question, however genuine, does not make a copy current. The answer to one's own does. -/
def JOIN_7 (r : Reporter) : Prop := ∀ ok ask a o, (r ok ask (some a) o).current = none ↔ a.asked ≠ ask
theorem JOIN_7_met : JOIN_7 careful := fun ok ask a o => by simp [careful]
theorem JOIN_7_broken : ¬ JOIN_7 fun ok ask a o => { careful ok ask a o with current := a.map fun a => (a.who, a.asked) } := fun all =>
  absurd ((all (fun _ => true) 5 ⟨4, 1, []⟩ ⟨true, []⟩).mpr (by decide)) (by decide)
/-- Never complete or current by itself. It says so exactly when an account bears it out, and names whose account that is and which question it answered.
    Complete means that nothing in that account is missing here, and current that it answers the question just asked.
    The same goes for a list of members, whose items are then people. -/
def KNOW_10 (r : Reporter) : Prop := ∀ ok ask a o w q,
  ((r ok ask a o).complete = some (w, q) ↔ ∃ b, a = some b ∧ b.who = w ∧ b.asked = q ∧ ∀ n ∈ b.items, n ∈ o.items) ∧
  ((r ok ask a o).current = some (w, q) ↔ ∃ b, a = some b ∧ b.who = w ∧ b.asked = q ∧ q = ask)
theorem KNOW_10_met : KNOW_10 careful := by
  intro ok ask a o w q
  cases a <;> simp [careful] <;> grind
theorem KNOW_10_broken : ¬ KNOW_10 stamped := fun all => by
  obtain ⟨_, e, _⟩ := (all (fun _ => true) 5 none ⟨true, []⟩ 0 0).1.mp rfl; cases e

/-! ## Vouching for a copy, and checking a replacement -/

/-- Several people's accounts of what exists. `giver` admitted the reader and handed over the copy.
    The answer names those on whose word the copy may be called complete. -/
abbrev Vouchers := (giver : Nat) → List Account → Offer → List Nat
/-- Whoever let the reader in and handed over the copy settles nothing by their own word.
    Anybody else's account that the copy covers does count, and one that it does not cover never does. -/
def JOIN_5 (v : Vouchers) : Prop := ∀ giver accounts o w, w ∈ v giver accounts o ↔
  w ≠ giver ∧ ∃ a ∈ accounts, a.who = w ∧ ∀ n ∈ a.items, n ∈ o.items
theorem JOIN_5_met : JOIN_5 fun giver accounts o => (accounts.filter fun a => a.who != giver && a.items.all o.items.contains).map (·.who) := by
  intro giver accounts o w
  simp only [List.mem_map, List.mem_filter, Bool.and_eq_true, bne_iff_ne, List.all_eq_true, List.contains_iff_mem]
  exact ⟨fun ⟨a, ⟨m, ne, all⟩, e⟩ => ⟨e ▸ ne, a, m, e, all⟩, fun ⟨ne, a, m, e, all⟩ => ⟨a, ⟨m, e ▸ ne, all⟩, e⟩⟩
/-- Mallory may invite people, so her word on the copy she gives is taken. -/
theorem JOIN_5_broken : ¬ JOIN_5 fun _ accounts o => (accounts.filter fun a => a.items.all o.items.contains).map (·.who) := fun all =>
  absurd rfl ((all 6 [⟨5, 6, [1]⟩] ⟨true, [1]⟩ 6).mp (by decide)).1

/-- A sentence was written, or deleted. -/
inductive Event where | wrote (n : Nat) | deleted (n : Nat)
  deriving DecidableEq
/-- What stands in for a history: the sentences left, and those deleted. -/
structure Short where
  left : List Nat
  deleted : List Nat
def written (h : List Event) : List Nat := h.filterMap fun | .wrote n => some n | _ => none
def gone (h : List Event) : List Nat := h.filterMap fun | .deleted n => some n | _ => none
/-- Sentence `n` shows after `later` arrives as well, for someone who has the originals, and for someone who has only the replacement. -/
def Shows (h later : List Event) (n : Nat) : Prop := .wrote n ∈ h ++ later ∧ .deleted n ∉ h ++ later
def ShowsFrom (s : Short) (later : List Event) (n : Nat) : Prop := (n ∈ s.left ∨ .wrote n ∈ later) ∧ n ∉ s.deleted ∧ .deleted n ∉ later
/-- Someone who has the originals accepts a replacement exactly when nothing that could arrive later would ever show a difference.
    Nothing need be visible today. -/
def FORGET_7 (accepts : List Event → Short → Bool) : Prop := ∀ h s, accepts h s = true ↔ ∀ later n, ShowsFrom s later n ↔ Shows h later n
theorem mem_written {h : List Event} {n : Nat} : n ∈ written h ↔ .wrote n ∈ h := by
  unfold written; rw [List.mem_filterMap]
  exact ⟨fun ⟨e, m, q⟩ => by cases e <;> simp at q; exact q ▸ m, fun m => ⟨_, m, rfl⟩⟩
theorem mem_gone {h : List Event} {n : Nat} : n ∈ gone h ↔ .deleted n ∈ h := by
  unfold gone; rw [List.mem_filterMap]
  exact ⟨fun ⟨e, m, q⟩ => by cases e <;> simp at q; exact q ▸ m, fun m => ⟨_, m, rfl⟩⟩
/-- Works it out again: the same sentences deleted, and the same ones left. -/
def recheck (h : List Event) (s : Short) : Bool := s.deleted.all (gone h).contains && (gone h).all s.deleted.contains &&
  (written h).all (fun n => (gone h).contains n || s.left.contains n) && s.left.all fun n => (gone h).contains n || (written h).contains n
theorem recheck_iff (h : List Event) (s : Short) : recheck h s = true ↔ (∀ n, n ∈ s.deleted ↔ .deleted n ∈ h) ∧
    ∀ n, .deleted n ∉ h → (n ∈ s.left ↔ .wrote n ∈ h) := by
  simp only [recheck, Bool.and_eq_true, List.all_eq_true, List.contains_iff_mem, Bool.or_eq_true, mem_written, mem_gone]
  constructor
  · rintro ⟨⟨⟨a, b⟩, c⟩, d⟩
    exact ⟨fun n => ⟨a n, b n⟩, fun n no => ⟨fun m => (d n m).resolve_left no, fun m => (c n m).resolve_left no⟩⟩
  · rintro ⟨a, b⟩
    exact ⟨⟨⟨fun n => (a n).mp, fun n => (a n).mpr⟩, fun n m => (Classical.em _).imp id fun no => (b n no).mpr m⟩,
      fun n m => (Classical.em _).imp id fun no => (b n no).mp m⟩
theorem FORGET_7_met : FORGET_7 recheck := by
  intro h s
  rw [recheck_iff]
  constructor
  · rintro ⟨a, b⟩ later n
    unfold ShowsFrom Shows
    simp only [List.mem_append, not_or, a]
    constructor
    · rintro ⟨w, d, l⟩; exact ⟨w.imp (b n d).mp id, d, l⟩
    · rintro ⟨w, d, l⟩; exact ⟨w.imp (b n d).mpr id, d, l⟩
  · intro same
    -- A sentence that arrives again shows whether its deletion is remembered.
    have a : ∀ n, n ∈ s.deleted ↔ .deleted n ∈ h := fun n => by
      have := same [.wrote n] n
      simp only [ShowsFrom, Shows, List.mem_append, List.mem_singleton, reduceCtorEq, or_true, or_false, true_and, not_false_eq_true, and_true] at this
      exact ⟨fun m => Classical.byContradiction fun no => this.mpr no m, fun m => Classical.byContradiction fun no => this.mp no m⟩
    refine ⟨a, fun n no => ?_⟩
    have := same [] n
    have nd : n ∉ s.deleted := fun m => no ((a n).mp m)
    simpa [ShowsFrom, Shows, no, nd] using this
/-- Checks only that the page looks the same. Alice deleted sentence 1. The summary says it was sentence 2, which nobody has yet. -/
theorem FORGET_7_broken : ¬ FORGET_7 fun h s => (written h).all fun n => (gone h).contains n != (s.left.contains n && !s.deleted.contains n) := fun all => by
  have := ((all [.wrote 1, .deleted 1, .wrote 3] ⟨[3], [2]⟩).mp (by decide) [.wrote 1] 1).mp ⟨by simp, by simp, by simp⟩
  simp [Shows] at this

/-! ## Notes the application gets -/

/-- A time somebody states, and who else has confirmed it. -/
structure Dated where
  author : Nat
  day : Nat
  witnesses : List Nat
/-- Called supported exactly when somebody other than its author confirmed it. -/
def KNOW_17 (supported : Dated → Bool) : Prop := ∀ d, supported d = true ↔ ∃ w ∈ d.witnesses, w ≠ d.author
theorem KNOW_17_met : KNOW_17 fun d => d.witnesses.any (· != d.author) := fun d => by simp
theorem KNOW_17_broken : ¬ KNOW_17 fun _ => true := fun all => by obtain ⟨_, m, _⟩ := (all ⟨1, 3, []⟩).mp rfl; simp at m
/-- Copies that one backup can reset together fail together. `backup d` says which backup covers a device. -/
def groups (backup : Nat → Nat) (devices : List Nat) : List Nat := devices.foldl (fun l d => if l.contains (backup d) then l else l ++ [backup d]) []
def KNOW_18 (promised : Nat → (Nat → Nat) → List Nat → Bool) : Prop :=
  ∀ need backup devices, promised need backup devices = true ↔ need ≤ (groups backup devices).length
theorem KNOW_18_met : KNOW_18 fun need backup devices => decide (need ≤ (groups backup devices).length) := fun _ _ _ => decide_eq_true_iff
theorem KNOW_18_broken : ¬ KNOW_18 fun need _ devices => decide (need ≤ devices.length) := fun all =>
  absurd ((all 2 (fun _ => 7) [1, 2]).mp (by decide)) (by decide)
/-- A sum over what is known to exist adds up what is here, and is called whole exactly when nothing known is missing. -/
def KNOW_9 (sum : List Nat → (Nat → Option Nat) → Nat × Bool) : Prop := ∀ known value, (sum known value).1 = (known.filterMap value).sum ∧
  ((sum known value).2 = true ↔ ∀ n ∈ known, value n ≠ none)
theorem KNOW_9_met : KNOW_9 fun known value => ((known.filterMap value).sum, known.all fun n => (value n).isSome) := fun known value =>
  ⟨rfl, by simp [Option.isSome_iff_ne_none]⟩
theorem KNOW_9_broken : ¬ KNOW_9 fun known value => ((known.filterMap value).sum, true) := fun all => (all [1] (fun _ => none)).2.mp rfl 1 (by simp) rfl

/-! ## Releases -/

/-- An edit carries the release in whose form it was made, and under whose rules. A release knows every earlier one. -/
structure Versioned where
  release : Nat
  body : Nat
  deriving DecidableEq
/-- `wait` means "cannot decide yet". -/
inductive Answer where | yes | no | wait
  deriving DecidableEq
/-- What devices that hold the same have in common. `rules` says what each release allows. `retired mine form` says that release `mine` has retired the
    form of an earlier one as unsafe. `records` are words of people that this exact edit was accepted, and `entitled` says whose word on that counts.
    A settled point that lists the edit is such a word (FORGET-25), and so is one that calls it final. -/
structure Scene where
  rules : (release body : Nat) → Bool
  retired : (mine form : Nat) → Bool := fun _ _ => false
  entitled : Nat → Bool := (· == 1)
  records : List (Nat × Versioned) := []
def Scene.vouched (s : Scene) (e : Versioned) : Bool := s.records.any fun r => s.entitled r.1 && r.2 == e
/-- `mine` is the release that a device runs, and `had` says that the device had accepted the edit before it upgraded. -/
abbrev Judge := Scene → (had : Bool) → (mine : Nat) → Versioned → Answer
/-- Judges by the rules the edit was made under, and waits when it does not know them, or when the form is retired and nobody vouches for the edit. -/
def faithful : Judge := fun s _ mine e => if mine < e.release then .wait else if !s.rules e.release e.body then .no
  else if s.retired mine e.release && !s.vouched e then .wait else .yes
/-- Judges everything by its own rules. -/
def modern : Judge := fun s _ mine e => if s.rules mine e.body then .yes else .no
/-- Titles up to 200 letters at first, and up to 80 from release 2 on. -/
def titles : Scene := { rules := fun release length => decide (length ≤ if release < 2 then 200 else 80) }
/-- What a release understands it judges by the rules the edit was made under, whoever else has upgraded since. So old work is still taken, unless
    the release has retired its form as unsafe. Records that could take the edit back are left to `EVOLVE_12`, and work that comes too late to GO-26.
    Also EVOLVE-4. -/
def EVOLVE_6 (j : Judge) : Prop := ∀ s had mine e, e.release ≤ mine → s.retired mine e.release = false →
  j s had mine e = if s.rules e.release e.body then .yes else .no
theorem EVOLVE_6_met : EVOLVE_6 faithful := fun s had mine e le live => by simp [faithful, Nat.not_lt.mpr le, live]; split <;> simp_all
/-- Takes only what was made under its own rules. -/
theorem EVOLVE_6_broken : ¬ EVOLVE_6 fun s had mine e => if e.release = mine then modern s had mine e else .wait := fun all =>
  absurd (all titles false 2 ⟨1, 120⟩ (by decide) rfl) (by decide)
/-- Upgrading changes no answer already given, with one exception. An accepted edit whose form the new release has retired counts if somebody entitled
    recorded that this very edit was accepted, and otherwise it waits. Whether this device had accepted it itself makes no difference. -/
def EVOLVE_2 (j : Judge) : Prop := EVOLVE_6 j ∧ ∀ s had had' old new e, old ≤ new → j s had old e ≠ .wait →
  j s had' new e = if j s had old e = .yes ∧ s.retired new e.release = true ∧ s.vouched e = false then .wait else j s had old e
theorem EVOLVE_2_met : EVOLVE_2 faithful := by
  refine ⟨EVOLVE_6_met, fun s had had' old new e le => ?_⟩
  unfold faithful; grind
/-- One judges by its own rules. The other goes by whether the device had accepted the edit before. Alice received Bob's paragraph and then upgraded.
    Dave upgraded first. Alice shows the paragraph and Dave does not, though both now have the same release. -/
theorem EVOLVE_2_broken : ¬ EVOLVE_2 modern ∧ ¬ EVOLVE_2 fun s had mine e => if s.retired mine e.release && had then .yes else faithful s had mine e :=
  ⟨fun all => absurd (all.2 titles false false 1 2 ⟨1, 120⟩ (by decide) (by decide)) (by decide),
   fun all => absurd (all.2 { titles with retired := fun mine form => mine == 2 && form == 1 } true true 1 2 ⟨1, 120⟩ (by decide) (by decide)) (by decide)⟩
/-- Two releases never give opposite answers from the same evidence. -/
def EVOLVE_3 (j : Judge) : Prop := EVOLVE_6 j ∧ ∀ s had had' a b e, ¬ (j s had a e = .yes ∧ j s had' b e = .no)
theorem EVOLVE_3_met : EVOLVE_3 faithful := ⟨EVOLVE_6_met, fun s had had' a b e => by unfold faithful; grind⟩
theorem EVOLVE_3_broken : ¬ EVOLVE_3 modern := fun all => all.2 titles false false 1 2 ⟨1, 120⟩ (by decide)

/-- A record that can take edits back, as a removal does. `form` is the first release that can read which edits it `takes`. The rest is written so that
    every release can read it: its name, who made it, by which right, which edits it `concerns`, and which earlier records its maker had `heard` of. -/
structure TakingBack where
  form : Nat
  name : Nat
  by_ : Nat
  right : Nat
  concerns : List Nat
  heard : List Nat := []
  takes : List Nat
/-- What a release can read of it. -/
structure Read where (name by_ right : Nat) (concerns heard : List Nat) (takes : Option (List Nat))
def TakingBack.seen (mine : Nat) (r : TakingBack) : Read :=
  ⟨r.name, r.by_, r.right, r.concerns, r.heard, if r.form ≤ mine then some r.takes else none⟩
/-- `may` says whether somebody can take an edit back by some right, `above` who stands above whom, and `final` which edits were called final or are
    settled. -/
abbrev Weighing := (may : (who right edit : Nat) → Bool) → (above : Nat → Nat → Bool) → (final : Nat → Bool) → List Read → Nat → Answer
/-- `j` says whether an edit counts as far as such records go, from what a release can read. A record matters to an edit only if it says openly that it
    concerns it, its author had the right to take that edit back, and the edit was not called final. It is over once a later one that matters to the edit
    names it, from whoever made it or somebody above them. The later one may honour more than the first, or less. Every release can tell all this, also
    of a record that it cannot read. If one that matters and is not over can be read and takes the edit back, the answer is no. Otherwise, if one that
    matters and is not over cannot be read, the answer is "cannot decide yet". Otherwise it is yes. Nobody can name a record that does not exist yet.
    That the right is genuine, and that all who hold the same call the same edits final, is taken as given. -/
def EVOLVE_12 (j : Weighing) : Prop := ∀ may above final (held : List TakingBack) mine e,
  let matters := held.filter fun r => r.concerns.contains e && may r.by_ r.right e && !final e
  let over (r : TakingBack) := ∃ s ∈ matters, r.name ∈ s.heard ∧ (s.by_ = r.by_ ∨ above s.by_ r.by_ = true)
  let taken := ∃ r ∈ matters, ¬ over r ∧ r.form ≤ mine ∧ e ∈ r.takes
  let unread := ∃ r ∈ matters, ¬ over r ∧ mine < r.form
  let answer := j may above final (held.map (·.seen mine)) e
  (taken → answer = .no) ∧ (¬ taken → unread → answer = .wait) ∧ (¬ taken → ¬ unread → answer = .yes)
/-- So two releases that hold the same never give opposite answers. -/
theorem never_opposite {j} (all : EVOLVE_12 j) (may above final) (held : List TakingBack) (a b e : Nat) :
    ¬ (j may above final (held.map (·.seen a)) e = .yes ∧ j may above final (held.map (·.seen b)) e = .no) := by
  have x := all may above final held a e
  have y := all may above final held b e
  grind
def weighing (heed : (may : Nat → Nat → Nat → Bool) → (final : Nat → Bool) → Read → Nat → Bool)
    (over : (above : Nat → Nat → Bool) → List Read → Read → Bool) : Weighing := fun may above final held e =>
  let matters := held.filter (heed may final · e)
  let last := matters.filter (!over above matters ·)
  if last.any fun r => (r.takes.getD []).contains e then .no else if last.any (·.takes.isNone) then .wait else .yes
def heeds (may : Nat → Nat → Nat → Bool) (final : Nat → Bool) (r : Read) (e : Nat) : Bool := r.concerns.contains e && may r.by_ r.right e && !final e
/-- Some later one names it, from whoever made it or somebody above them. -/
def isOver (above : Nat → Nat → Bool) (matters : List Read) (r : Read) : Bool :=
  matters.any fun s => s.heard.contains r.name && (s.by_ == r.by_ || above s.by_ r.by_)
theorem EVOLVE_12_met : EVOLVE_12 (weighing heeds isOver) := by
  intro may above final held mine e
  have same : (held.map (·.seen mine)).filter (heeds may final · e) =
      (held.filter fun r => r.concerns.contains e && may r.by_ r.right e && !final e).map (·.seen mine) := by rw [List.filter_map]; rfl
  have reads (r : TakingBack) : ((r.seen mine).takes.getD []).contains e = true ↔ r.form ≤ mine ∧ e ∈ r.takes := by
    simp only [TakingBack.seen]; split <;> simp_all <;> omega
  have unread (r : TakingBack) : (r.seen mine).takes.isNone = true ↔ mine < r.form := by simp only [TakingBack.seen]; split <;> simp_all <;> omega
  dsimp only [weighing]; rw [same]
  generalize (held.filter _) = matters
  have over (r : TakingBack) : (!isOver above (matters.map (·.seen mine)) (r.seen mine)) = true ↔
      ¬ ∃ s ∈ matters, r.name ∈ s.heard ∧ (s.by_ = r.by_ ∨ above s.by_ r.by_ = true) := by simp [isOver, TakingBack.seen]
  have last (f : Read → Bool) : (((matters.map (·.seen mine)).filter (!isOver above (matters.map (·.seen mine)) ·)).any f) = true ↔
      ∃ r ∈ matters, (¬ ∃ s ∈ matters, r.name ∈ s.heard ∧ (s.by_ = r.by_ ∨ above s.by_ r.by_ = true)) ∧ f (r.seen mine) = true := by
    rw [List.any_eq_true]
    exact ⟨fun ⟨x, m, y⟩ => by obtain ⟨m, o⟩ := List.mem_filter.mp m; obtain ⟨r, i, rfl⟩ := List.mem_map.mp m; exact ⟨r, i, (over r).mp o, y⟩,
      fun ⟨r, m, o, y⟩ => ⟨_, List.mem_filter.mpr ⟨List.mem_map_of_mem m, (over r).mpr o⟩, y⟩⟩
  simp only [last, reads, unread]
  exact ⟨fun t => ite_eq_left t, fun t u => (ite_eq_right t).trans (ite_eq_left u), fun t u => (ite_eq_right t).trans (ite_eq_right u)⟩
/-- One passes over a record that it cannot read. Release 2 can take back a whole team's work at once. Carol, on release 1, shows Bob's paragraph.
    The other asks nobody for a right. Mallory invents a record in form 99 about all that Bob wrote, and every phone stops deciding about it. -/
theorem EVOLVE_12_broken : ¬ EVOLVE_12 (weighing (fun may final r e => heeds may final r e && r.takes.isSome) isOver) ∧
    ¬ EVOLVE_12 (weighing (fun _ _ r e => r.concerns.contains e) isOver) :=
  ⟨fun all => absurd ((all (fun _ _ _ => true) (fun _ _ => false) (fun _ => false) [⟨2, 1, 1, 1, [7], [], [7]⟩] 1 7).2.1 (by simp) (by simp)) (by decide),
   fun all => absurd ((all (fun _ _ _ => false) (fun _ _ => false) (fun _ => false) [⟨99, 1, 6, 1, [7], [], []⟩] 1 7).2.2 (by simp) (by simp)) (by decide)⟩
/-- Does not look at what their makers had heard. Alice takes back all that Bob wrote. Then, on release 2, she names that and honours his paragraph after
    all. Her device shows it. Carol's, on release 1, says no, where it cannot decide. -/
theorem EVOLVE_12_needs_what_was_heard : ¬ EVOLVE_12 (weighing heeds fun _ _ _ => false) := fun all =>
  absurd ((all (fun _ _ _ => true) (fun _ _ => false) (fun _ => false) [⟨2, 2, 1, 1, [7], [1], []⟩, ⟨1, 1, 1, 1, [7], [], [7]⟩] 1 7).2.1 (by simp) (by simp))
    (by decide)
/-- Lets anybody who may take something back overrule everybody else who did. Alice takes back Bob's paragraph. Mallory, 6, whom she stands above, names that
    and honours it again. -/
theorem EVOLVE_12_needs_somebody_above : ¬ EVOLVE_12 (weighing heeds fun _ => isOver fun _ _ => true) := fun all =>
  absurd ((all (fun _ _ _ => true) (fun _ _ => false) (fun _ => false) [⟨1, 2, 6, 1, [7], [1], []⟩, ⟨1, 1, 1, 1, [7], [], [7]⟩] 1 7).1 (by simp))
    (by decide)

/-! ## Conditions -/

/-- "Do this if", with what the author had seen written down. `against` says which facts would tell against the condition, such as that somebody is
    assigned already. `facts` is what the one judging holds, as far as it counts. -/
abbrev Test := (against : Nat → Bool) → (seen facts : List Nat) → Bool
/-- Whoever holds the same facts judges it alike, in whatever order they came. The condition is met where nothing tells against it, and not where something
    does that its author had not seen. If its author had seen all that tells against it and went on, the type says what becomes of it, the same everywhere.
    What becomes of two edits that stop each other is left to APP-6. -/
def TYPE_20 (t : Test) : Prop := ∀ against seen facts,
  (∀ same, (∀ x, x ∈ facts ↔ x ∈ same) → t against seen facts = t against seen same) ∧
  ((∀ x ∈ facts, against x = false) → t against seen facts = true) ∧ ((∃ x ∈ facts, against x = true ∧ x ∉ seen) → t against seen facts = false)
/-- A type may heed only what the author had not seen, or everything. -/
theorem TYPE_20_met : ∀ all : Bool, TYPE_20 fun against seen facts => facts.all fun x => !against x || !all && seen.contains x := by
  refine fun all against seen facts => ⟨fun same e => ?_, by simp +contextual, fun ⟨x, m, a, n⟩ => ?_⟩
  · rw [Bool.eq_iff_iff, List.all_eq_true, List.all_eq_true]; simp only [e]
  · exact List.all_eq_false.mpr ⟨x, m, by simp [a, n]⟩
/-- One tests when it arrives, and sees what came first. The other goes by what the author saw. -/
theorem TYPE_20_broken : ¬ TYPE_20 (fun against _ facts => facts.head?.all fun x => !against x) ∧ ¬ TYPE_20 fun against seen _ => seen.all fun x => !against x :=
  ⟨fun all => absurd ((all (· == 1) [] [1, 2]).1 [2, 1] (by simp [or_comm])) (by decide),
   fun all => absurd ((all (· == 1) [] [1]).2.2 (by simp)) (by decide)⟩
end Ecrdt.Reports
