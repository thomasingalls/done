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

/-- "Genuine" speaks of the signature, "allowed" of the rules, and each of the four answers can be no while the others are yes.
    Whether the copy follows from its history is a fifth thing, and is not in this small world. -/
def JOIN_1 (r : Reporter) : Prop := (∀ ok ask a o, (r ok ask a o).genuine = o.signed ∧ (r ok ask a o).allowed = o.items.all ok) ∧ ∃ ok ask,
  (∃ a o, (r ok ask a o).genuine = false ∧ (r ok ask a o).allowed = true ∧ (r ok ask a o).complete ≠ none ∧ (r ok ask a o).current ≠ none) ∧
  (∃ a o, (r ok ask a o).genuine = true ∧ (r ok ask a o).allowed = false ∧ (r ok ask a o).complete ≠ none ∧ (r ok ask a o).current ≠ none) ∧
  (∃ a o, (r ok ask a o).genuine = true ∧ (r ok ask a o).allowed = true ∧ (r ok ask a o).complete = none ∧ (r ok ask a o).current ≠ none) ∧
  (∃ a o, (r ok ask a o).genuine = true ∧ (r ok ask a o).allowed = true ∧ (r ok ask a o).complete ≠ none ∧ (r ok ask a o).current = none)
theorem JOIN_1_met : JOIN_1 careful := ⟨fun _ _ _ _ => ⟨rfl, rfl⟩, (· < 10), 5,
  ⟨some ⟨5, 1, [1]⟩, ⟨false, [1]⟩, by decide⟩, ⟨some ⟨5, 1, [1]⟩, ⟨true, [1, 99]⟩, by decide⟩,
  ⟨some ⟨5, 1, [1, 2]⟩, ⟨true, [1]⟩, by decide⟩, ⟨some ⟨4, 1, [1]⟩, ⟨true, [1]⟩, by decide⟩⟩
theorem JOIN_1_broken : ¬ JOIN_1 stamped := fun all => absurd (all.1 (fun _ => false) 5 none ⟨true, [1]⟩).2 (by decide)
/-- One honest account, and any copy that leaves out part of it is not called complete. -/
def JOIN_6 (r : Reporter) : Prop := ∀ ok ask a o n, n ∈ a.items → n ∉ o.items → (r ok ask (some a) o).complete = none
theorem JOIN_6_met : JOIN_6 careful := by
  intro ok ask a o n ha ho
  have : a.items.all o.items.contains = false := by
    rw [← Bool.not_eq_true, List.all_eq_true]; intro all; exact ho (List.contains_iff_mem.mp (all n ha))
  simp only [careful, Option.bind_some, this]; rfl
theorem JOIN_6_broken : ¬ JOIN_6 stamped := fun all => absurd (all (fun _ => true) 5 ⟨5, 1, [1, 2]⟩ ⟨true, [1]⟩ 2 (by simp) (by simp)) (by decide)
/-- An answer to somebody else's question, however genuine, does not make a copy current. -/
def JOIN_7 (r : Reporter) : Prop := ∀ ok ask a o, a.asked ≠ ask → (r ok ask (some a) o).current = none
theorem JOIN_7_met : JOIN_7 careful := fun ok ask a o ne => by simp [careful, ne]
theorem JOIN_7_broken : ¬ JOIN_7 fun ok ask a o => { careful ok ask a o with current := a.map fun a => (a.who, a.asked) } := fun all =>
  absurd (all (fun _ => true) 5 ⟨4, 1, []⟩ ⟨true, []⟩ (by decide)) (by decide)
/-- Never complete or current by itself. It says whose account it compared with and which question that answered,
    and it goes no further than the account: nothing in it is missing here, or it answers the question just asked. -/
def KNOW_10 (r : Reporter) : Prop := ∀ ok ask a o w q,
  ((r ok ask a o).complete = some (w, q) → ∃ b, a = some b ∧ b.who = w ∧ b.asked = q ∧ ∀ n ∈ b.items, n ∈ o.items) ∧
  ((r ok ask a o).current = some (w, q) → ∃ b, a = some b ∧ b.who = w ∧ b.asked = q ∧ q = ask)
theorem KNOW_10_met : KNOW_10 careful := by
  intro ok ask a o w q
  cases a with
  | none => simp [careful]
  | some b =>
    refine ⟨fun h => ⟨b, rfl, ?_⟩, fun h => ⟨b, rfl, ?_⟩⟩ <;> simp only [careful, Option.bind_some, Option.ite_none_right_eq_some, Option.some.injEq, Prod.mk.injEq] at h
    · exact ⟨h.2.1, h.2.2, fun n hn => List.contains_iff_mem.mp (List.all_eq_true.mp h.1 n hn)⟩
    · exact ⟨h.2.1, h.2.2, h.2.2 ▸ h.1⟩
theorem KNOW_10_broken : ¬ KNOW_10 stamped := fun all => by
  obtain ⟨_, e, _⟩ := (all (fun _ => true) 5 none ⟨true, []⟩ 0 0).1 rfl; cases e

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
def KNOW_18 (promised : Nat → (Nat → Nat) → List Nat → Bool) : Prop := ∀ need backup devices, promised need backup devices = true ↔ need ≤ (groups backup devices).length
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

/-- An edit carries the release whose rules it was made under. A release knows every earlier one. -/
structure Versioned where
  release : Nat
  body : Nat
inductive Answer where | yes | no | update
  deriving DecidableEq, Repr
abbrev Judge := (Nat → Nat → Bool) → Nat → Versioned → Answer
/-- Judges by the rules the edit was made under, and says so when it does not know them. -/
def faithful : Judge := fun rules mine e => if e.release ≤ mine then (if rules e.release e.body then .yes else .no) else .update
/-- Judges everything by its own rules. -/
def modern : Judge := fun rules mine e => if rules mine e.body then .yes else .no
/-- Titles up to 200 letters at first, and up to 80 from release 2 on. -/
def titles (release length : Nat) : Bool := decide (length ≤ if release < 2 then 200 else 80)
/-- Upgrading changes no answer already given. -/
def EVOLVE_2 (j : Judge) : Prop := ∀ rules old new e, old ≤ new → j rules old e ≠ .update → j rules new e = j rules old e
theorem EVOLVE_2_met : EVOLVE_2 faithful := by
  intro rules old new e le known
  unfold faithful at *
  by_cases c : e.release ≤ old
  · rw [ite_eq_left c, ite_eq_left (Nat.le_trans c le)]
  · rw [ite_eq_right c] at known; exact absurd rfl known
theorem EVOLVE_2_broken : ¬ EVOLVE_2 modern := fun all => absurd (all titles 1 2 ⟨1, 120⟩ (by decide) (by decide)) (by decide)
/-- Two releases never give opposite answers. -/
def EVOLVE_3 (j : Judge) : Prop := ∀ rules a b e, ¬ (j rules a e = .yes ∧ j rules b e = .no)
theorem EVOLVE_3_met : EVOLVE_3 faithful := by
  rintro rules a b e ⟨x, y⟩
  unfold faithful at x y
  split at x
  · split at y
    · split at x <;> split at y <;> simp_all
    · cases y
  · cases x
theorem EVOLVE_3_broken : ¬ EVOLVE_3 modern := fun all => all titles 1 2 ⟨1, 120⟩ (by decide)
/-- What a release understands it judges by the rules the edit was made under, whoever else has upgraded since. So old work is still taken. Also EVOLVE-4. -/
def EVOLVE_6 (j : Judge) : Prop := ∀ rules mine e, e.release ≤ mine → j rules mine e = if rules e.release e.body then .yes else .no
theorem EVOLVE_6_met : EVOLVE_6 faithful := fun rules mine e le => by unfold faithful; rw [ite_eq_left le]
/-- Takes only what was made under its own rules. -/
theorem EVOLVE_6_broken : ¬ EVOLVE_6 fun rules mine e => if e.release = mine then modern rules mine e else .update := fun all =>
  absurd (all titles 2 ⟨1, 120⟩ (by decide)) (by decide)

/-! ## Conditions -/

/-- "Do this if", with what the author had seen written down. `facts` is what the one judging holds. -/
abbrev Test := (seen facts : List Nat) → Bool
/-- Whoever holds the same facts judges it alike, in whatever order they came. Facts its author had not seen may still tell against it. -/
def TYPE_20 (t : Test) : Prop := ∀ seen f g, (∀ x, x ∈ f ↔ x ∈ g) → t seen f = t seen g
theorem TYPE_20_met : TYPE_20 fun seen facts => facts.all seen.contains := fun seen f g same => by
  rw [Bool.eq_iff_iff, List.all_eq_true, List.all_eq_true]; simp only [same]
/-- Tests what came first. -/
theorem TYPE_20_broken : ¬ TYPE_20 fun seen facts => facts.head?.all seen.contains := fun all =>
  absurd (all [1] [1, 2] [2, 1] (by intro x; simp [or_comm])) (by decide)
end Ecrdt.Reports
